import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notice.dart';
import 'notices_viewmodel.dart';

/// Complete presentation state for the notices screen: loaded feed, active
/// filter chip, expanded cards, unread cards pinned open on the Unread filter,
/// and the latest one-shot snackbar feedback event.
class NoticesState extends Equatable {
  const NoticesState({
    required this.feed,
    this.filter = NoticeFilter.all,
    this.expandedIds = const <String>{},
    this.pinnedIds = const <String>{},
    this.feedback,
  });

  final NoticeFeed feed;
  final NoticeFilter filter;
  final Set<String> expandedIds;
  final Set<String> pinnedIds;
  final NoticeEvent? feedback;

  int get unreadCount => feed.notices.where((n) => !n.isRead).length;

  NoticesState copyWith({
    NoticeFeed? feed,
    NoticeFilter? filter,
    Set<String>? expandedIds,
    Set<String>? pinnedIds,
    NoticeEvent? feedback,
    bool clearFeedback = false,
  }) => NoticesState(
    feed: feed ?? this.feed,
    filter: filter ?? this.filter,
    expandedIds: expandedIds ?? this.expandedIds,
    pinnedIds: pinnedIds ?? this.pinnedIds,
    feedback: clearFeedback ? null : (feedback ?? this.feedback),
  );

  @override
  List<Object?> get props => [feed, filter, expandedIds, pinnedIds, feedback];
}

/// One-shot things the screen should tell the student about, shown as snackbars.
///
/// Subclasses are intentionally non-`const` (identity equality, NOT `Equatable`)
/// so consecutive identical events (e.g. two refresh failures in a row) both
/// notify `ref.listen` without needing a synchronous `clearFeedback()`, while
/// unrelated state updates carrying the same `feedback` instance do not
/// re-trigger the snackbar.
sealed class NoticeEvent {
  NoticeEvent();
}

/// A save failed and was rolled back. Retry sets the notice to [toRead] again.
final class SaveFailed extends NoticeEvent {
  SaveFailed({required this.id, required this.toRead});
  final String id;
  final bool toRead;
}

final class MarkAllFailed extends NoticeEvent {
  MarkAllFailed();
}

final class RefreshFailed extends NoticeEvent {
  RefreshFailed();
}

/// A swipe worked. Undo sets the notice back to `!isRead`.
final class ReadChanged extends NoticeEvent {
  ReadChanged({required this.id, required this.isRead});
  final String id;
  final bool isRead;
}

/// Number shown in the badge. Counts down as soon as a notice is opened.
final unreadCountProvider = Provider.autoDispose<int>((ref) {
  return ref.watch(
    noticesViewModelProvider.select((s) => s.value?.unreadCount ?? 0),
  );
});

/// The list the screen shows: all notices, narrowed by the selected chip.
final visibleNoticesProvider = Provider.autoDispose<List<Notice>>((ref) {
  final notices = ref.watch(
    noticesViewModelProvider.select((s) => s.value?.feed.notices),
  );
  if (notices == null) return const [];

  final filter = ref.watch(
    noticesViewModelProvider.select(
      (s) => s.value?.filter ?? NoticeFilter.all,
    ),
  );
  final pinnedIds = filter == NoticeFilter.unread
      ? ref.watch(
          noticesViewModelProvider.select(
            (s) => s.value?.pinnedIds ?? const <String>{},
          ),
        )
      : const <String>{};

  return switch (filter) {
    NoticeFilter.all => notices,
    NoticeFilter.unread =>
      notices.where((n) => !n.isRead || pinnedIds.contains(n.id)).toList(),
    NoticeFilter.exams =>
      notices.where((n) => n.category == NoticeCategory.exams).toList(),
    NoticeFilter.classes =>
      notices.where((n) => n.category == NoticeCategory.classes).toList(),
    NoticeFilter.general =>
      notices.where((n) => n.category == NoticeCategory.general).toList(),
  };
});
