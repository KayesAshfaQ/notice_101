# Notice 101

Notice 101: a calm, scannable school notice board built with Flutter, MVVM, Equatable, and handwritten Riverpod 3.

> Looking for the full architectural deep dive (rebuild isolation, state vs. ViewModel file split, concurrency guards, and testing strategy)? See [docs/architecture.md](docs/architecture.md).

## Features

- **Filterable notice feed**: Switch between All, Unread, Exams, Classes, and General notices via `NoticesFilterBar`.
- **In-place expansion**: Tap any notice card to expand or collapse its body without navigating away. Unread cards opened on the **Unread** filter remain pinned in place until collapsed, the filter changes, or the feed refreshes.
- **Optimistic read state & rollback**: Opening an unread notice or tapping **Mark all read** updates the list and unread badge immediately, persists via `SharedPreferences`, and rolls back with a **Retry** snackbar if saving fails.
- **Swipe to toggle read/unread**: Swipe any card to flip its read state with an **Undo** snackbar.
- **Attachments**: Notices with a `link` render an attachment chip that opens an attachment bottom sheet to inspect and copy the URL.
- **Localization & theming**: Supports English (`en`) and Bangla (`bn`, including localized Bangla digits) via `easy_localization`, plus System, Light, and Dark appearance modes persisted across restarts.
- **Resilient loading & offline states**: Pulsing skeleton placeholder while loading, pull-to-refresh without blanking existing content, empty/caught-up views, and an error view with manual retry.

## Architecture

`notice_101` uses a flat **MVVM** (Model–View–ViewModel) architecture tailored for a single-screen Flutter + Riverpod 3 app with **zero codegen**: handwritten Riverpod 3 providers (`Provider`, `NotifierProvider`, `AsyncNotifierProvider`), `Equatable` models/state, and a single `NoticesViewModel` managing the complete notices screen.

```mermaid
flowchart TD
    subgraph Views["Views (lib/src/features/notices/views/)"]
        NS["NoticesScreen & Widgets"]
        SS["SettingsSheet"]
    end

    subgraph ViewModels["ViewModels (lib/src/features/notices/viewmodels/)"]
        NVM["NoticesViewModel (AsyncNotifier.autoDispose&lt;NoticesState&gt;)"]
        TVM["ThemeViewModel (Notifier&lt;ThemeMode&gt;)"]
    end

    subgraph Repositories["Repositories (lib/src/features/notices/repositories/)"]
        NR["NoticesRepository (interface)"]
        LNR["LocalNoticesRepository (JSON + SharedPreferences + Connectivity)"]
    end

    subgraph Models["Models (lib/src/features/notices/models/)"]
        NM["Notice & NoticeFeed (Equatable), NoticeCategory, NoticeFilter"]
    end

    subgraph Shared["Shared Core (lib/src/core/)"]
        EX["AppException (Offline / Load / Save)"]
        CC["ConnectivityChecker"]
        SP["sharedPreferencesProvider"]
        TH["AppTheme & AppSpacing / AppColors"]
    end

    NS --> NVM
    NS -.ref.listen feedback.- NVM
    NVM --> NR
    NR -.implements.- LNR
    LNR --> CC
    LNR --> SP
    LNR --> EX
    LNR --> NM
    NVM --> NM
    SS --> TVM
    TVM --> SP
    NS --> TH
```

### MVVM Layer Summary

| Layer | Directory | Key Files | Responsibilities |
| :--- | :--- | :--- | :--- |
| **Models** | `lib/src/features/notices/models/` | [`notice.dart`](lib/src/features/notices/models/notice.dart) | Pure Dart `Equatable` data models (`Notice`, `NoticeFeed`), enums (`NoticeCategory`, `NoticeFilter`), JSON parsing, and localization helpers. |
| **Repositories** | `lib/src/features/notices/repositories/` | [`notices_repository.dart`](lib/src/features/notices/repositories/notices_repository.dart) | `NoticesRepository` contract and `LocalNoticesRepository` (bundled JSON loading, `SharedPreferences` read flags, connectivity checks, `AppException` mapping). |
| **ViewModels** | `lib/src/features/notices/viewmodels/` | [`notices_viewmodel.dart`](lib/src/features/notices/viewmodels/notices_viewmodel.dart), [`notices_state.dart`](lib/src/features/notices/viewmodels/notices_state.dart), [`theme_viewmodel.dart`](lib/src/features/notices/viewmodels/theme_viewmodel.dart) | `notices_state.dart` defines immutable `Equatable` `NoticesState`, identity-compared `NoticeEvent`s, and derived selectors (`unreadCountProvider`, `visibleNoticesProvider`); `notices_viewmodel.dart` owns the single `NoticesViewModel` (`AsyncNotifier<NoticesState>`) driving all screen mutations and concurrency guards; `theme_viewmodel.dart` manages app-wide `ThemeMode`. |
| **Views** | `lib/src/features/notices/views/` | [`notices_screen.dart`](lib/src/features/notices/views/notices/notices_screen.dart), `widgets/*`, [`settings_sheet.dart`](lib/src/features/notices/views/settings/settings_sheet.dart) | Stateless/Consumer widgets subscribing to narrow slices of state via `.select(...)` and showing snackbars via `ref.listen`. |
| **Shared Core** | `lib/src/core/` | [`app_exception.dart`](lib/src/core/exceptions/app_exception.dart), [`app_colors.dart`](lib/src/core/theme/app_colors.dart), [`app_spacing.dart`](lib/src/core/theme/app_spacing.dart), [`app_theme.dart`](lib/src/core/theme/app_theme.dart), [`connectivity_checker.dart`](lib/src/core/utils/connectivity_checker.dart), [`shared_preferences_provider.dart`](lib/src/core/utils/shared_preferences_provider.dart), [`time_ago.dart`](lib/src/core/utils/time_ago.dart) | Typed failure hierarchy, Material 3 themes & design tokens, connectivity wrapper, DI root override, and localized relative-time formatting. |

### Project Structure

```text
assets/
├── data/
│   └── notices.json                    # Bundled sample notices + server_time
└── i18n/
    ├── bn.json                         # Bangla translations
    └── en.json                         # English translations

docs/
└── architecture.md                     # Detailed MVVM architecture & workflow reference

lib/
├── main.dart                           # Bootstraps EasyLocalization, SharedPreferences, ProviderScope
└── src/
    ├── app.dart                        # MaterialApp wired to themeViewModelProvider & NoticesScreen
    ├── core/
    │   ├── exceptions/
    │   │   └── app_exception.dart      # Sealed AppException (Offline, NoticesLoad, NoticesSave)
    │   ├── theme/
    │   │   ├── app_colors.dart         # AppColors ThemeExtension (context.appColors)
    │   │   ├── app_spacing.dart        # AppSpacing ThemeExtension (context.spacing)
    │   │   └── app_theme.dart          # Light & dark Material 3 ThemeData
    │   └── utils/
    │       ├── connectivity_checker.dart       # ConnectivityChecker (isOnline)
    │       ├── shared_preferences_provider.dart # Overridden in main() and widget tests
    │       └── time_ago.dart           # localizeDigits() and relative timeAgo() formatting
    └── features/
        └── notices/
            ├── models/
            │   └── notice.dart                 # Equatable Notice, NoticeFeed + NoticeCategory, NoticeFilter
            ├── repositories/
            │   └── notices_repository.dart     # NoticesRepository interface + LocalNoticesRepository
            ├── viewmodels/
            │   ├── notices_state.dart          # Equatable NoticesState, NoticeEvent, derived selectors
            │   ├── notices_viewmodel.dart      # Single AsyncNotifier<NoticesState> for the notices screen
            │   └── theme_viewmodel.dart        # Notifier<ThemeMode> persisted in SharedPreferences
            └── views/
                ├── notices/
                │   ├── notices_screen.dart     # Main screen, snackbar listener, pull-to-refresh list
                │   └── widgets/
                │       ├── attachment_sheet.dart   # Attachment filename helper & copy-link bottom sheet
                │       ├── notice_card.dart        # Expandable, swipeable notice card
                │       ├── notices_empty_view.dart # Empty feed / caught-up / empty-category views
                │       ├── notices_error_view.dart # Friendly load error view with Retry button
                │       ├── notices_filter_bar.dart # All / Unread / Exams / Classes / General chips
                │       ├── notices_header.dart     # Title, unread badge, Mark all read, Settings trigger
                │       └── notices_skeleton.dart   # Pulsing placeholder rows shown while loading
                └── settings/
                    └── settings_sheet.dart     # Language & Appearance bottom sheet

test/
└── src/
    ├── models/
    │   └── notice_test.dart            # Equatable equality, copyWith, and JSON parsing tests
    ├── repositories/
    │   ├── fake_notices_repository.dart    # In-memory NoticesRepository fake with saveGate
    │   └── local_notices_repository_test.dart
    ├── viewmodels/
    │   └── notices_viewmodel_test.dart # Unit tests using ProviderContainer.test
    └── views/
        └── notices/
            └── notices_screen_test.dart    # Widget tests (English, Bangla, error/empty/optimistic)
```

### Key Architectural Decisions

- **MVVM over Clean Architecture**: For a single-screen notice board, flat `models/`, `repositories/`, `viewmodels/`, and `views/` layers avoid unnecessary use-case, DTO, and mapper boilerplate while preserving clean separation of concerns and testability.
- **Single screen ViewModel (`NoticesViewModel`)**: One `AsyncNotifier.autoDispose<NoticesState>` owns the notice feed, filter selection, expanded/pinned card IDs, concurrency/generation guards, optimistic mutations, and snackbar feedback events, making multi-field transitions (like expand + pin or rollback + snackbar) atomic.
- **State vs. ViewModel file split**: `notices_state.dart` defines *what* the screen holds (`NoticesState`, `NoticeEvent`, `unreadCountProvider`, `visibleNoticesProvider`), while `notices_viewmodel.dart` defines *how* it changes (`NoticesViewModel`), keeping the single ViewModel focused on behavior without creating a second controller.
- **Selective rebuilds via `.select(...)`**: Widgets and derived providers subscribe only to the exact slices of `NoticesState` they render (e.g., expanding a card on `All` only rebuilds that card and never recomputes `visibleNoticesProvider`).
- **Separate app-global `ThemeViewModel`**: Theme mode lives in `ThemeViewModel` because it is consumed at the `MaterialApp` root (`App`), outside the notices screen.
- **Equatable models & identity-compared events**: `Notice`, `NoticeFeed`, and `NoticesState` extend `Equatable` for concise value equality, while `NoticeEvent` subclasses remain non-`const` with default identity equality so consecutive identical errors (e.g., two `RefreshFailed()` events in a row) both trigger `ref.listen`.
- **Repository interface & connectivity boundary**: `NoticesRepository` exposes `fetchNotices()`, `setRead(id, isRead)`, and `markAllRead()`, implemented by `LocalNoticesRepository`. `ConnectivityChecker.isOnline()` is enforced before both fetches and writes, and failures leave the repository as typed `AppException` subclasses (`OfflineException`, `NoticesLoadException`, `NoticesSaveException`).

## Core Workflows

### 1. Initial Load, Retry & Pull-to-Refresh
1. `main()` initializes `EasyLocalization` and `SharedPreferences`, overrides `sharedPreferencesProvider`, and disables Riverpod 3 automatic retries (`retry: (retryCount, error) => null`) so errors surface immediately with a manual Retry action.
2. `NoticesScreen` watches `noticesViewModelProvider.select((s) => s.whenData((v) => v.feed))`, rendering:
   - `NoticesSkeleton` while loading
   - `NoticesErrorView` on initial load failure (`Retry` calls `reload()`, which preserves the selected filter, resets to `AsyncLoading()`, and clears `expandedIds`/`pinnedIds`/`feedback`)
   - `_NoticeList` wrapped in `RefreshIndicator` when data is available
3. Pull-to-refresh calls `NoticesViewModel.refresh()`, keeping the existing list on screen while fetching. If refresh fails when data is already loaded, it emits `RefreshFailed()` rather than replacing the list with `AsyncError`.

### 2. Tap-to-Expand, Pinning & Optimistic Save
```mermaid
sequenceDiagram
    participant U as User / NoticeCard
    participant VM as NoticesViewModel
    participant NR as LocalNoticesRepository

    U->>VM: onNoticeTap(id)
    VM->>VM: Toggle expandedIds (+ pin if unread & filter == unread)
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
- Concurrent taps on the same notice are ignored via `_saving` (`Set<String>`), and single-item updates are blocked while `_markingAll` or `_reloading` is in flight.
- When an unread notice is opened under `NoticeFilter.unread`, its ID is added to `NoticesState.pinnedIds` so it stays visible while the student reads it, disappearing as soon as the card is collapsed, the filter changes, **Mark all read** runs, or the feed refreshes.

### 3. Swipe-to-Toggle & Undo
- Swiping any `NoticeCard` triggers `Dismissible.confirmDismiss`, which returns `false` (keeping the card in place) and calls `NoticesViewModel.toggleBySwipe(id)`.
- `setRead(id, !notice.isRead, announce: true)` optimistically updates the state, persists via `NoticesRepository.setRead`, and sets `feedback: ReadChanged(id, isRead)`. `NoticesScreen` displays a snackbar whose **Undo** button calls `setRead(id, !isRead)`.

### 4. Mark All Read
- `NoticesHeader` triggers `NoticesViewModel.markAllRead()`, which atomically clears `pinnedIds`, collects only currently unread IDs, marks them read optimistically, and calls `NoticesRepository.markAllRead()`.
- If saving fails, only the IDs modified by that operation are rolled back to `isRead: false` and `MarkAllFailed()` is emitted with a **Retry** action.

### 5. Filtering, Derived Counts & Settings
- Selecting a chip in `NoticesFilterBar` calls `NoticesViewModel.selectFilter(filter)`, updating `filter` and clearing `pinnedIds` in one state update.
- `unreadCountProvider` and `visibleNoticesProvider` derive the header badge count and filtered list reactively using `.select(...)`.
- `SettingsSheet` updates app language via `context.setLocale(...)` (`en` / `bn`) and appearance via `ThemeViewModel.select(...)`, which saves the chosen `ThemeMode` to `SharedPreferences`.

## Testing

Tests mirror `lib/src/` under `test/src/`:
- **Models** ([notice_test.dart](test/src/models/notice_test.dart)): Verifies `Equatable` equality, `hashCode`, `copyWith`, `Notice.fromJson`, and `NoticeFeed` list equality.
- **Repository** ([local_notices_repository_test.dart](test/src/repositories/local_notices_repository_test.dart)): Verifies JSON parsing, newest-first sorting, concurrent load deduplication, fresh reload on `fetchNotices()`, restart persistence across fresh `LocalNoticesRepository` instances, `setRead`/`markAllRead`, offline fetch/write `OfflineException` guards, corrupt JSON handling + recovery, and unknown ID errors.
- **ViewModel & state** ([notices_viewmodel_test.dart](test/src/viewmodels/notices_viewmodel_test.dart)): Uses `ProviderContainer.test` and [fake_notices_repository.dart](test/src/repositories/fake_notices_repository.dart) (with `Completer` save gates) to verify optimistic updates, rollback on failure, double-tap protection, `Unread` pinning/unpinning, swipe + undo, reload/refresh failure recovery, concurrency/generation guards, selective `visibleNoticesProvider` recomputation, and consecutive feedback notifications.
- **Widget & i18n** ([notices_screen_test.dart](test/src/views/notices/notices_screen_test.dart)): Verifies skeleton loading, card expansion, badge countdown, error/empty/caught-up views, attachment chips, Retry snackbar without leaking raw exception text, and Bangla localization.

## Commands

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```
