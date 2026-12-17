import 'dart:async';

import 'package:notice_101/src/core/exceptions/app_exception.dart';
import 'package:notice_101/src/features/notices/models/notice.dart';
import 'package:notice_101/src/features/notices/repositories/notices_repository.dart';

Notice fakeNotice(
  String id, {
  NoticeCategory category = NoticeCategory.general,
  bool isRead = false,
  String? link,
  int hoursAgo = 1,
}) => Notice(
  id: id,
  category: category,
  titleEn: 'Title $id',
  titleBn: 'শিরোনাম $id',
  bodyEn: 'Body $id',
  bodyBn: 'বিবরণ $id',
  publishedAt: DateTime.parse('2026-12-16T12:00:00+06:00')
      .subtract(Duration(hours: hoursAgo)),
  isRead: isRead,
  link: link,
);

/// An in-memory repository used in tests to override `noticesRepositoryProvider`.
class FakeNoticesRepository implements NoticesRepository {
  FakeNoticesRepository({
    List<Notice>? notices,
    this.fetchDelay = Duration.zero,
  }) : notices = notices ?? defaultNotices();

  static List<Notice> defaultNotices() => [
    fakeNotice('n1', category: NoticeCategory.classes, hoursAgo: 1),
    fakeNotice('n2', category: NoticeCategory.exams, hoursAgo: 2),
    fakeNotice('n3', isRead: true, hoursAgo: 3),
  ];

  List<Notice> notices;
  Duration fetchDelay;

  /// When true, the next `fetchNotices()` throws `NoticesLoadException`.
  bool failNextLoad = false;

  /// When true, `setRead()` and `markAllRead()` throw `NoticesSaveException`.
  bool failSave = false;

  /// While set, fetches wait for it. Lets a test inspect loading/reload races.
  Completer<void>? fetchGate;

  /// While set, saves wait for it. Lets a test inspect the optimistic state.
  Completer<void>? saveGate;

  int fetchCalls = 0;
  int markReadCalls = 0;
  int markUnreadCalls = 0;
  int markAllCalls = 0;

  @override
  Future<NoticeFeed> fetchNotices() async {
    fetchCalls++;
    if (fetchDelay > Duration.zero) await Future<void>.delayed(fetchDelay);
    await fetchGate?.future;
    if (failNextLoad) {
      failNextLoad = false;
      throw const NoticesLoadException();
    }
    return NoticeFeed(
      serverTime: DateTime.parse('2026-12-16T12:00:00+06:00'),
      notices: List.of(notices),
    );
  }

  @override
  Future<void> setRead(String id, bool isRead) async {
    if (isRead) {
      markReadCalls++;
    } else {
      markUnreadCalls++;
    }
    await saveGate?.future;
    if (failSave) throw const NoticesSaveException();
    notices = [
      for (final n in notices) n.id == id ? n.copyWith(isRead: isRead) : n,
    ];
  }

  @override
  Future<void> markAllRead() async {
    markAllCalls++;
    await saveGate?.future;
    if (failSave) throw const NoticesSaveException();
    notices = [for (final n in notices) n.copyWith(isRead: true)];
  }
}
