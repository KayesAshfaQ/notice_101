import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notice.dart';
import '../repositories/notices_repository.dart';
import 'notices_state.dart';

/// Owns all state and actions for the notices screen.
///
/// Changes are optimistic: the UI updates first, then the save runs. If the
/// save fails the change is rolled back and a friendly snackbar offers Retry.
class NoticesViewModel extends AsyncNotifier<NoticesState> {
  /// Ids with a save in flight. Blocks double taps on the same notice.
  final _saving = <String>{};
  bool _markingAll = false;
  bool _reloading = false;
  bool _refreshing = false;
  int _generation = 0;

  NoticesRepository get _repo => ref.read(noticesRepositoryProvider);

  @override
  Future<NoticesState> build() async {
    final feed = await ref.watch(noticesRepositoryProvider).fetchNotices();
    return NoticesState(feed: feed);
  }

  /// Retry button: full reload with the skeleton showing.
  Future<void> reload() async {
    if (_reloading) return;
    _reloading = true;
    _generation++;
    final previousFilter = state.value?.filter ?? NoticeFilter.all;
    state = const AsyncLoading();
    try {
      final result = await AsyncValue.guard(() async {
        final feed = await _repo.fetchNotices();
        return NoticesState(feed: feed, filter: previousFilter);
      });
      if (!ref.mounted) return;
      state = result;
    } finally {
      _reloading = false;
    }
  }

  /// Pull to refresh: the current list stays visible while loading.
  Future<void> refresh() async {
    if (_refreshing || _reloading || _saving.isNotEmpty || _markingAll) return;
    _refreshing = true;
    final gen = ++_generation;
    try {
      final feed = await _repo.fetchNotices();
      if (!ref.mounted || _generation != gen) return;
      final current = state.value;
      state = AsyncData(
        current == null
            ? NoticesState(feed: feed)
            : current.copyWith(feed: feed, pinnedIds: const <String>{}),
      );
    } on Object catch (error, stack) {
      if (!ref.mounted || _generation != gen) return;
      if (state.hasValue) {
        _emit(RefreshFailed());
      } else {
        state = AsyncError(error, stack);
      }
    } finally {
      _refreshing = false;
    }
  }

  /// Selects a filter chip and clears the grace window for opened unread cards.
  void selectFilter(NoticeFilter filter) {
    final current = state.value;
    if (current == null || current.filter == filter) return;
    state = AsyncData(
      current.copyWith(filter: filter, pinnedIds: const <String>{}),
    );
  }

  /// Tap on a card: open or close it in place. Opening an unread notice marks
  /// it read straight away.
  void onNoticeTap(String id) {
    final current = state.value;
    final notice = _find(id);
    if (current == null || notice == null) return;

    final opening = !current.expandedIds.contains(id);
    if (!opening) {
      state = AsyncData(
        current.copyWith(
          expandedIds: {...current.expandedIds}..remove(id),
          pinnedIds: current.pinnedIds.contains(id)
              ? ({...current.pinnedIds}..remove(id))
              : current.pinnedIds,
        ),
      );
      return;
    }

    final shouldPin = !notice.isRead && current.filter == NoticeFilter.unread;
    state = AsyncData(
      current.copyWith(
        expandedIds: {...current.expandedIds, id},
        pinnedIds: shouldPin
            ? {...current.pinnedIds, id}
            : current.pinnedIds,
      ),
    );

    if (!notice.isRead) {
      unawaited(setRead(id, true));
    }
  }

  /// Swipe: flip the state and offer Undo.
  Future<void> toggleBySwipe(String id) async {
    final notice = _find(id);
    if (notice == null) return;
    await setRead(id, !notice.isRead, announce: true);
  }

  /// Optimistically sets one notice read or unread. Returns false when it was
  /// ignored (already in that state, or a save is already running) or failed.
  Future<bool> setRead(String id, bool isRead, {bool announce = false}) async {
    final notice = _find(id);
    if (notice == null || notice.isRead == isRead) return false;
    if (_reloading || _markingAll || !_saving.add(id)) return false;

    final gen = _generation;
    _setFlags([id], isRead);
    try {
      await _repo.setRead(id, isRead);
      if (ref.mounted && _generation == gen && announce) {
        _emit(ReadChanged(id: id, isRead: isRead));
      }
      return true;
    } on Object {
      if (ref.mounted && _generation == gen) {
        _setFlags([id], !isRead, feedback: SaveFailed(id: id, toRead: isRead));
      }
      return false;
    } finally {
      _saving.remove(id);
    }
  }

  /// "Mark all read": rolls back only the notices it changed if the save fails.
  Future<void> markAllRead() async {
    final current = state.value;
    if (current == null || _reloading || _markingAll || _saving.isNotEmpty) {
      return;
    }
    final unreadIds = [
      for (final n in current.feed.notices)
        if (!n.isRead) n.id,
    ];
    if (unreadIds.isEmpty) return;

    final gen = _generation;
    _markingAll = true;
    _setFlags(unreadIds, true, clearPinned: true);
    try {
      await _repo.markAllRead();
    } on Object {
      if (ref.mounted && _generation == gen) {
        _setFlags(unreadIds, false, feedback: MarkAllFailed());
      }
    } finally {
      _markingAll = false;
    }
  }

  // ---- helpers ----

  Notice? _find(String id) {
    final notices = state.value?.feed.notices;
    if (notices == null) return null;
    for (final n in notices) {
      if (n.id == id) return n;
    }
    return null;
  }

  void _setFlags(
    Iterable<String> ids,
    bool isRead, {
    NoticeEvent? feedback,
    bool clearPinned = false,
  }) {
    final current = state.value;
    if (current == null) return;
    final target = ids.toSet();
    state = AsyncData(
      current.copyWith(
        feed: current.feed.copyWith(
          notices: [
            for (final n in current.feed.notices)
              target.contains(n.id) ? n.copyWith(isRead: isRead) : n,
          ],
        ),
        pinnedIds: clearPinned ? const <String>{} : null,
        feedback: feedback,
      ),
    );
  }

  void _emit(NoticeEvent event) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(feedback: event));
  }
}

final noticesViewModelProvider =
    AsyncNotifierProvider.autoDispose<NoticesViewModel, NoticesState>(
      NoticesViewModel.new,
    );
