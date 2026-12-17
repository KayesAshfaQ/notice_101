# Notice 101 Architecture Guide (MVVM)

This document is the deep-dive architectural reference for **Notice 101**. For a quick overview and setup commands, see [README.md](../README.md).

---

## 1. Overview & Why MVVM

`notice_101` is a single-screen school notice board built with Flutter, **MVVM (Model–View–ViewModel)**, **Equatable**, and **handwritten Riverpod 3** (100% zero codegen — no `build_runner`, `freezed`, or `riverpod_generator`).

### Why MVVM over Clean Architecture

Clean Architecture separates applications into `domain/` (Entities, UseCases, Repository interfaces), `data/` (DTOs, DataSources, Mappers, Repository implementations), and `presentation/` (Controllers/BLoCs, ViewModels, Views). For a single-screen notice board whose only operations are reading notices and persisting read flags:

- There is no multi-source aggregation or cross-repository domain orchestration that warrants UseCase classes.
- DTOs and entity mappers would duplicate the fields of `Notice` and `NoticeFeed` verbatim.
- Deep per-feature `data/domain/presentation` nesting adds navigation overhead without improving decoupling.

Flattening into four explicit MVVM layers — `models/`, `repositories/`, `viewmodels/`, and `views/` — keeps the codebase concise while preserving strict separation of concerns, dependency inversion through `NoticesRepository`, and full unit/widget testability.

---

## 2. Architecture Diagram

```mermaid
flowchart TD
    subgraph Views["Views (lib/src/features/notices/views/)"]
        APP["App (lib/src/app.dart)"]
        NS["NoticesScreen"]
        NH["NoticesHeader"]
        NFB["NoticesFilterBar"]
        NC["NoticeCard"]
        ATT["showAttachmentSheet"]
        NEV["NoticesEmptyView / NoticesErrorView / NoticesSkeleton"]
        SS["SettingsSheet"]
    end

    subgraph ViewModels["ViewModels (lib/src/features/notices/viewmodels/)"]
        NVM["NoticesViewModel\n(AsyncNotifier.autoDispose<NoticesState>)"]
        NST["NoticesState (Equatable) + NoticeEvent"]
        DER["Derived Selectors\n(unreadCountProvider, visibleNoticesProvider)"]
        TVM["ThemeViewModel\n(Notifier<ThemeMode>)"]
    end

    subgraph Repositories["Repositories (lib/src/features/notices/repositories/)"]
        NR["NoticesRepository (interface)"]
        LNR["LocalNoticesRepository"]
    end

    subgraph Models["Models (lib/src/features/notices/models/)"]
        NM["Notice & NoticeFeed (Equatable)\nNoticeCategory, NoticeFilter"]
    end

    subgraph Shared["Shared Core (lib/src/core/)"]
        EX["AppException\n(Offline / NoticesLoad / NoticesSave)"]
        CC["ConnectivityChecker"]
        SP["sharedPreferencesProvider"]
        TH["AppTheme, AppSpacing, AppColors"]
        TA["timeAgo() & localizeDigits()"]
    end

    APP --> NS
    APP --> TVM
    APP --> TH
    NS --> NVM
    NS -.ref.listen feedback.- NVM
    NS --> NEV
    NH --> DER
    NH --> NVM
    NH --> SS
    NFB --> NVM
    NC --> NVM
    NC --> ATT
    NC --> TA
    SS --> TVM
    DER --> NVM
    NVM --> NST
    NVM --> NR
    NR -.implements.- LNR
    LNR --> CC
    LNR --> SP
    LNR --> EX
    LNR --> NM
    NST --> NM
    TVM --> SP
```

---

## 3. Layer-by-Layer Guide

### 3.1 Models (`lib/src/features/notices/models/`)

Source: [`lib/src/features/notices/models/notice.dart`](../lib/src/features/notices/models/notice.dart)

Pure Dart domain types with zero Flutter UI dependencies:

- **`NoticeCategory`**: `classes`, `exams`, `general`, with `NoticeCategory.fromName(String)` falling back to `NoticeCategory.general`.
- **`NoticeFilter`**: `all`, `unread`, `exams`, `classes`, `general`.
- **`Notice extends Equatable`**: Immutable notice entry (`id`, `category`, `titleEn`, `titleBn`, `bodyEn`, `bodyBn`, `publishedAt`, `isRead`, `link`) with `Notice.fromJson`, `copyWith({bool? isRead})`, `title(String languageCode)`, `body(String languageCode)`, `hasLink`, and `stringify => true`.
- **`NoticeFeed extends Equatable`**: Bundles `serverTime` (used as the reference clock for relative timestamps) and an unmodifiable `notices` list (`stringify => true`).

Using `Equatable` eliminates manual `operator ==` / `hashCode` / `listEquals` boilerplate and gives Riverpod reliable value-equality checks across rebuild selectors.

---

### 3.2 Repositories (`lib/src/features/notices/repositories/`)

Source: [`lib/src/features/notices/repositories/notices_repository.dart`](../lib/src/features/notices/repositories/notices_repository.dart)

- **`NoticesRepository`** (abstract interface):
  - `Future<NoticeFeed> fetchNotices()`
  - `Future<void> setRead(String id, bool isRead)`
  - `Future<void> markAllRead()`
- **`LocalNoticesRepository`**:
  - Loads bundled JSON from `assets/data/notices.json` (sorted newest-first by `publishedAt`).
  - Merges and persists read overrides in `SharedPreferences` under key `read_flags_v1`, so read states survive app restarts.
  - Deduplicates concurrent initial `_reload()` calls via an in-flight `_loadFuture`, while still re-reading fresh JSON on subsequent `fetchNotices()` calls (e.g., pull-to-refresh).
  - Enforces `ConnectivityChecker.isOnline()` before both reads and writes, throwing `OfflineException` when offline.
  - Maps all unexpected failures to typed [`AppException`](../lib/src/core/exceptions/app_exception.dart) subclasses (`NoticesLoadException`, `NoticesSaveException`), ensuring raw platform errors never reach the UI.
- **`noticesRepositoryProvider`**: Wires `LocalNoticesRepository` with `sharedPreferencesProvider`, `connectivityCheckerProvider`, and `rootBundle.loadString('assets/data/notices.json')`.

---

### 3.3 ViewModels & State (`lib/src/features/notices/viewmodels/`)

The notices screen is managed by **one ViewModel (`NoticesViewModel`)** and **one immutable state class (`NoticesState`)**, split across two files by responsibility:

- [`lib/src/features/notices/viewmodels/notices_state.dart`](../lib/src/features/notices/viewmodels/notices_state.dart) — *What the screen holds and derives*:
  - `NoticesState extends Equatable`: holds `feed`, `filter`, `expandedIds`, `pinnedIds`, `feedback`, and computed `unreadCount`.
  - `NoticeEvent` sealed hierarchy (`SaveFailed`, `MarkAllFailed`, `RefreshFailed`, `ReadChanged`).
  - Derived selector providers: `unreadCountProvider` and `visibleNoticesProvider`.
- [`lib/src/features/notices/viewmodels/notices_viewmodel.dart`](../lib/src/features/notices/viewmodels/notices_viewmodel.dart) — *How the screen reacts and mutates*:
  - `NoticesViewModel extends AsyncNotifier<NoticesState>` exposed via `noticesViewModelProvider` (`.autoDispose`).

#### Why two files (`notices_state.dart` + `notices_viewmodel.dart`) for one ViewModel?

Splitting state definitions from ViewModel behavior is **not** a multi-controller anti-pattern: there is still only **one notifier (`NoticesViewModel`)** owning all notices-screen state and actions. Keeping the state model, event classes, and derived selectors in `notices_state.dart` prevents `notices_viewmodel.dart` from bloating, makes multi-field transitions (like tap-to-expand + pin + optimistic read, or rollback + feedback emission) **atomic** inside one `AsyncData(...)` update, and lets widgets import `notices_state.dart` or `notices_viewmodel.dart` cleanly.

#### Rebuild Isolation (`.select(...)` & `ref.listen`)

Even though all notices state lives inside one `NoticesState`, widgets never rebuild unnecessarily because every consumer subscribes to its narrowest slice:

| Consumer | Subscription | Rebuilds / Fires When | Does **Not** Rebuild When |
| :--- | :--- | :--- | :--- |
| `NoticesScreen` | `noticesViewModelProvider.select((s) => s.whenData((v) => v.feed))` | Loading/error status or `feed` changes | `filter`, `expandedIds`, `pinnedIds`, or `feedback` change |
| `NoticesScreen` (snackbar) | `ref.listen(noticesViewModelProvider.select((s) => s.value?.feedback), ...)` | A new `NoticeEvent` instance is emitted | Unrelated fields change while keeping the same `feedback` reference |
| `NoticesHeader` | `unreadCountProvider` (`s.value?.unreadCount ?? 0`) | Unread notice count changes | Cards expand/collapse or filter chips change |
| `NoticesFilterBar` | `noticesViewModelProvider.select((s) => s.value?.filter ?? NoticeFilter.all)` | Active `NoticeFilter` chip changes | Notices are read, expanded, or refreshed |
| `NoticeCard` | `noticesViewModelProvider.select((s) => s.value?.expandedIds.contains(notice.id) ?? false)` | *That specific card's* expanded state changes (or parent passes updated `Notice`) | Any *other* card expands/collapses |
| `visibleNoticesProvider` | Watches `feed.notices`, `filter`, and (only when `filter == NoticeFilter.unread`) `pinnedIds` | Visible list order or membership changes | Cards expand/collapse on `All` / category filters |

#### `Equatable` vs. Identity-Compared `NoticeEvent`

- `Notice`, `NoticeFeed`, and `NoticesState` extend **`Equatable`** so Riverpod's `.select(...)` compares immutable values structurally.
- `NoticeEvent` subclasses (`SaveFailed`, `MarkAllFailed`, `RefreshFailed`, `ReadChanged`) intentionally **do not** extend `Equatable` and have **non-`const` constructors**. They rely on default Dart object-identity equality so:
  1. Two consecutive identical errors (e.g., two `RefreshFailed()` events in a row) are distinct instances (`e1 != e2`), so `ref.listen` fires both times without needing a synchronous `clearFeedback()` round-trip.
  2. Unrelated `copyWith(...)` updates that retain the existing `feedback` reference remain `identical(prev, next)`, so the snackbar does **not** re-fire when the user subsequently expands a card or switches filters.

#### Separate App-Global `ThemeViewModel`

[`lib/src/features/notices/viewmodels/theme_viewmodel.dart`](../lib/src/features/notices/viewmodels/theme_viewmodel.dart) defines `ThemeViewModel extends Notifier<ThemeMode>` (`themeViewModelProvider`). It remains separate from `NoticesViewModel` because `ThemeMode` is app-global state read by `MaterialApp` in [`lib/src/app.dart`](../lib/src/app.dart) and persisted in `SharedPreferences` under `theme_mode`, independent of the notices screen lifecycle.

---

### 3.4 Views (`lib/src/features/notices/views/` & `lib/src/app.dart`)

- [`lib/src/app.dart`](../lib/src/app.dart): Root `App` widget configuring `MaterialApp` with `AppTheme.light`, `AppTheme.dark`, `themeViewModelProvider`, `EasyLocalization`, and `NoticesScreen` as `home`.
- [`lib/src/features/notices/views/notices/notices_screen.dart`](../lib/src/features/notices/views/notices/notices_screen.dart): Main scaffold listening for `NoticeEvent` snackbars and switching between `NoticesSkeleton`, `NoticesErrorView`, and `_NoticeList` wrapped in `RefreshIndicator`.
- **Notices Widgets (`lib/src/features/notices/views/notices/widgets/`)**:
  - [`notices_header.dart`](../lib/src/features/notices/views/notices/widgets/notices_header.dart): Title, animated unread count badge (`_UnreadBadge`), **Mark all read** button, and Settings button.
  - [`notices_filter_bar.dart`](../lib/src/features/notices/views/notices/widgets/notices_filter_bar.dart): `ChoiceChip` bar for `NoticeFilter.values`.
  - [`notice_card.dart`](../lib/src/features/notices/views/notices/widgets/notice_card.dart): Swipeable (`Dismissible`), expandable (`AnimatedSize`) card with unread typography/border styling, category tile, localized timestamp, and attachment `ActionChip`.
  - [`attachment_sheet.dart`](../lib/src/features/notices/views/notices/widgets/attachment_sheet.dart): `attachmentName()` helper and `showAttachmentSheet()` modal bottom sheet to preview and copy attachment URLs.
  - [`notices_empty_view.dart`](../lib/src/features/notices/views/notices/widgets/notices_empty_view.dart): Empty states for `noNotices`, `caughtUp`, and `noneInCategory`.
  - [`notices_error_view.dart`](../lib/src/features/notices/views/notices/widgets/notices_error_view.dart): Localized error state with manual Retry button (never exposes raw exception text).
  - [`notices_skeleton.dart`](../lib/src/features/notices/views/notices/widgets/notices_skeleton.dart): Pulsing 5-row loading placeholder.
- **Settings (`lib/src/features/notices/views/settings/`)**:
  - [`settings_sheet.dart`](../lib/src/features/notices/views/settings/settings_sheet.dart): Bottom sheet with `SegmentedButton` controls for Language (`en` / `bn`) and Appearance (`system` / `light` / `dark`).

---

### 3.5 Shared Core (`lib/src/core/`)

- [`lib/src/core/exceptions/app_exception.dart`](../lib/src/core/exceptions/app_exception.dart): `sealed class AppException` (`OfflineException`, `NoticesLoadException`, `NoticesSaveException`).
- [`lib/src/core/theme/app_theme.dart`](../lib/src/core/theme/app_theme.dart), [`lib/src/core/theme/app_colors.dart`](../lib/src/core/theme/app_colors.dart), and [`lib/src/core/theme/app_spacing.dart`](../lib/src/core/theme/app_spacing.dart): Material 3 light/dark `ThemeData` plus `AppSpacing` and `AppColors` `ThemeExtension`s accessed via `context.spacing` and `context.appColors`.
- [`lib/src/core/utils/connectivity_checker.dart`](../lib/src/core/utils/connectivity_checker.dart): `ConnectivityChecker` (`connectivityCheckerProvider`) wrapping `connectivity_plus`.
- [`lib/src/core/utils/shared_preferences_provider.dart`](../lib/src/core/utils/shared_preferences_provider.dart): Overridden at app startup in [`lib/main.dart`](../lib/main.dart) and in tests.
- [`lib/src/core/utils/time_ago.dart`](../lib/src/core/utils/time_ago.dart): `localizeDigits()` (Bangla numerals `০`–`৯` when `locale.languageCode == 'bn'`) and `timeAgo()` relative to `serverTime`.

---

## 4. State & Data Flow Workflows

### 4.1 Initial Load, Retry & Pull-to-Refresh

- `main()` initializes `EasyLocalization` and `SharedPreferences`, injects `sharedPreferencesProvider`, and disables Riverpod 3 automatic retries (`retry: (retryCount, error) => null`) so failures show `NoticesErrorView` immediately.
- **`reload()`** (Error view **Retry**): Preserves the previously selected `filter`, enters `AsyncLoading()`, increments `_generation`, and replaces state with a clean `NoticesState(feed: feed, filter: previousFilter)` on success (clearing `expandedIds`, `pinnedIds`, and `feedback`).
- **`refresh()`** (Pull-to-refresh): Keeps the current list on screen while fetching. On success, updates `feed` while preserving `filter` and `expandedIds` and clearing `pinnedIds`. On failure, if `state.hasValue`, emits `RefreshFailed()` rather than replacing the list with `AsyncError`.

### 4.2 Tap-to-Expand, Unread Pinning & Optimistic Save

```mermaid
sequenceDiagram
    participant U as User / NoticeCard
    participant VM as NoticesViewModel
    participant NR as LocalNoticesRepository

    U->>VM: onNoticeTap(id)
    VM->>VM: Toggle expandedIds (+ add to pinnedIds if unread & filter == unread)
    opt Notice is unread
        VM->>VM: Optimistically set isRead = true
        VM->>NR: setRead(id, true)
        alt Save fails
            NR-->>VM: throws AppException
            VM->>VM: Roll back isRead = false & set feedback = SaveFailed
            VM-->>U: ref.listen shows Retry snackbar
        end
    end
```

- Opening an unread notice under `NoticeFilter.unread` adds its ID to `pinnedIds` so it does not vanish from under the student's finger while being read. It disappears when collapsed, when switching chips (`selectFilter`), on `markAllRead()`, or on `refresh()`.

### 4.3 Swipe-to-Toggle & Mark All Read

- **Swipe (`toggleBySwipe`)**: `Dismissible.confirmDismiss` always returns `false` and invokes `setRead(id, !notice.isRead, announce: true)`. On success, `ReadChanged(id, isRead)` triggers an **Undo** snackbar calling `setRead(id, !isRead)`.
- **Mark all read (`markAllRead`)**: Atomically clears `pinnedIds`, collects only currently unread notice IDs, sets them read optimistically, and calls `_repo.markAllRead()`. If saving fails, only the IDs modified by that call are rolled back to `isRead: false` and `MarkAllFailed()` triggers a **Retry** snackbar.

### 4.4 Concurrency & Staleness Guards

`NoticesViewModel` prevents race conditions using five internal guards:

| Guard | Purpose |
| :--- | :--- |
| `_saving` (`Set<String>`) | Blocks duplicate concurrent `setRead()` calls on the same notice ID (double-tap protection). |
| `_markingAll` (`bool`) | Blocks concurrent `markAllRead()`, single-item `setRead()`, and `refresh()` while mark-all is in flight. |
| `_reloading` (`bool`) | Blocks duplicate `reload()` calls and prevents `setRead()`, `markAllRead()`, and `refresh()` during full reload. |
| `_refreshing` (`bool`) | Blocks duplicate pull-to-refresh requests; `refresh()` also bails out if `_saving.isNotEmpty`. |
| `_generation` (`int`) | Incremented on `reload()` and `refresh()`; stale in-flight saves from an earlier generation never overwrite or roll back newly loaded state, and `ref.mounted` prevents updates after disposal. |

---

## 5. Complete File Structure

```text
assets/
├── data/
│   └── notices.json
└── i18n/
    ├── bn.json
    └── en.json

docs/
└── architecture.md

lib/
├── main.dart
└── src/
    ├── app.dart
    ├── core/
    │   ├── exceptions/
    │   │   └── app_exception.dart
    │   ├── theme/
    │   │   ├── app_colors.dart
    │   │   ├── app_spacing.dart
    │   │   └── app_theme.dart
    │   └── utils/
    │       ├── connectivity_checker.dart
    │       ├── shared_preferences_provider.dart
    │       └── time_ago.dart
    └── features/
        └── notices/
            ├── models/
            │   └── notice.dart
            ├── repositories/
            │   └── notices_repository.dart
            ├── viewmodels/
            │   ├── notices_state.dart
            │   ├── notices_viewmodel.dart
            │   └── theme_viewmodel.dart
            └── views/
                ├── notices/
                │   ├── notices_screen.dart
                │   └── widgets/
                │       ├── attachment_sheet.dart
                │       ├── notice_card.dart
                │       ├── notices_empty_view.dart
                │       ├── notices_error_view.dart
                │       ├── notices_filter_bar.dart
                │       ├── notices_header.dart
                │       └── notices_skeleton.dart
                └── settings/
                    └── settings_sheet.dart

test/
└── src/
    ├── models/
    │   └── notice_test.dart
    ├── repositories/
    │   ├── fake_notices_repository.dart
    │   └── local_notices_repository_test.dart
    ├── viewmodels/
    │   └── notices_viewmodel_test.dart
    └── views/
        └── notices/
            └── notices_screen_test.dart
```

---

## 6. Testing Architecture

Tests mirror `lib/src/` under `test/src/` (45 tests total):

- **Models ([`test/src/models/notice_test.dart`](../test/src/models/notice_test.dart))**: Verifies `Equatable` equality and `hashCode` across every field of `Notice` and `NoticeFeed` (including list ordering/elements), `copyWith`, `Notice.fromJson`, and `title()` / `body()` / `hasLink`.
- **Repository ([`test/src/repositories/local_notices_repository_test.dart`](../test/src/repositories/local_notices_repository_test.dart))**: Tests JSON parsing, newest-first sorting, concurrent load deduplication, fresh reload on `fetchNotices()`, persistence across restarts via `SharedPreferences`, `setRead` / `markAllRead`, offline `OfflineException` guards, corrupt JSON recovery, and unknown ID mapping to `NoticesSaveException`.
- **ViewModel & State ([`test/src/viewmodels/notices_viewmodel_test.dart`](../test/src/viewmodels/notices_viewmodel_test.dart))**: Uses `ProviderContainer.test` with [`FakeNoticesRepository`](../test/src/repositories/fake_notices_repository.dart) (`Completer`-based `fetchGate` / `saveGate`) to verify optimistic updates, rollback + retry, double-tap protection, `Unread` filter pinning/unpinning, swipe + undo, reload/refresh failure recovery, generation staleness isolation, consecutive identical `RefreshFailed()` notifications, and zero `visibleNoticesProvider` recomputations on card expand/collapse under `All`.
- **Widget & Localization ([`test/src/views/notices/notices_screen_test.dart`](../test/src/views/notices/notices_screen_test.dart))**: Pumps `App` inside `ProviderScope` + `EasyLocalization` (with a disk `_DiskLoader`) to verify skeleton loading, card expansion, badge countdown, error/empty/caught-up views, attachment chips, Retry snackbar without leaking raw exception strings, and Bangla (`bn`) rendering.
