import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/src/core/exceptions/app_exception.dart';
import 'package:notice_101/src/features/notices/repositories/notices_repository.dart';
import 'package:notice_101/src/core/utils/connectivity_checker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Connectivity extends ConnectivityChecker {
  _Connectivity(this.online);
  bool online;

  @override
  Future<bool> isOnline() async => online;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late _Connectivity connectivity;

  /// A fresh repository over the same saved prefs, like an app launch.
  NoticesRepository launch({Future<String> Function()? loadJson}) {
    return LocalNoticesRepository(
      prefs: prefs,
      connectivity: connectivity,
      loadJson: loadJson ?? () => File('assets/data/notices.json').readAsString(),
      loadDelay: Duration.zero,
      saveDelay: Duration.zero,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    connectivity = _Connectivity(true);
  });

  test('fetchNotices returns all 12 notices, newest first', () async {
    final feed = await launch().fetchNotices();

    expect(feed.notices, hasLength(12));
    expect(
      feed.notices.first.publishedAt.isAfter(feed.notices.last.publishedAt),
      isTrue,
    );
    expect(feed.serverTime, DateTime.parse('2026-12-16T12:00:00+06:00'));
  });

  test('setRead(id, true) updates state and survives an app restart', () async {
    final repo = launch();
    await repo.setRead('n_001', true);

    final sameSession = await repo.fetchNotices();
    expect(sameSession.notices.firstWhere((n) => n.id == 'n_001').isRead, true);

    final afterRestart = await launch().fetchNotices();
    expect(
      afterRestart.notices.firstWhere((n) => n.id == 'n_001').isRead,
      true,
    );
  });

  test('setRead(id, false) works too (swipe and undo)', () async {
    final repo = launch();
    await repo.setRead('n_002', false); // starts read in the JSON

    final feed = await repo.fetchNotices();
    expect(feed.notices.firstWhere((n) => n.id == 'n_002').isRead, false);
  });

  test('markAllRead clears all unread notices and is idempotent', () async {
    final repo = launch();

    await repo.markAllRead();
    final first = await repo.fetchNotices();
    expect(first.notices.every((n) => n.isRead), isTrue);

    await repo.markAllRead();
    final second = await repo.fetchNotices();
    expect(second.notices.every((n) => n.isRead), isTrue);
  });

  test('concurrent initial loads deduplicate without duplicating notices', () async {
    final gate = Completer<void>();
    var loadCalls = 0;
    final repo = launch(
      loadJson: () async {
        loadCalls++;
        await gate.future;
        return File('assets/data/notices.json').readAsString();
      },
    );

    final f1 = repo.fetchNotices();
    final f2 = repo.fetchNotices();
    final write = repo.setRead('n_001', true);
    await Future<void>.delayed(Duration.zero);
    gate.complete();

    final results = await Future.wait([f1, f2]);
    await write;

    expect(loadCalls, 1);
    expect(results[0].notices, hasLength(12));
    expect(results[1].notices, hasLength(12));
    expect(
      (await repo.fetchNotices()).notices
          .firstWhere((n) => n.id == 'n_001')
          .isRead,
      isTrue,
    );
  });

  test('subsequent fetchNotices re-reads fresh JSON for pull-to-refresh', () async {
    var payload = File('assets/data/notices.json').readAsStringSync();
    final repo = launch(loadJson: () async => payload);

    final initial = await repo.fetchNotices();
    expect(initial.notices, hasLength(12));

    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    final list = List<Map<String, dynamic>>.from(
      decoded['notices'] as List<dynamic>,
    );
    list.add({
      'id': 'n_999',
      'category': 'general',
      'title_en': 'Fresh notice',
      'title_bn': 'নতুন নোটিস',
      'body_en': 'Added after initial load',
      'body_bn': 'পরে যোগ করা হয়েছে',
      'published_at': '2026-12-16T11:55:00+06:00',
      'is_read': false,
    });
    decoded['notices'] = list;
    payload = jsonEncode(decoded);

    final refreshed = await repo.fetchNotices();
    expect(refreshed.notices, hasLength(13));
    expect(refreshed.notices.first.id, 'n_999');
  });

  test('recovers on retry after a failed initial JSON load', () async {
    var shouldFail = true;
    final repo = launch(
      loadJson: () async {
        if (shouldFail) return '{invalid json';
        return File('assets/data/notices.json').readAsString();
      },
    );

    await expectLater(
      repo.fetchNotices(),
      throwsA(isA<NoticesLoadException>()),
    );

    shouldFail = false;
    final feed = await repo.fetchNotices();
    expect(feed.notices, hasLength(12));
  });

  test('offline fetch throws OfflineException, then recovers online', () async {
    final repo = launch();
    connectivity.online = false;
    await expectLater(repo.fetchNotices(), throwsA(isA<OfflineException>()));

    connectivity.online = true;
    expect((await repo.fetchNotices()).notices, hasLength(12));
  });

  test('offline writes throw OfflineException without changing state', () async {
    final repo = launch();
    connectivity.online = false;

    await expectLater(
      repo.setRead('n_001', true),
      throwsA(isA<OfflineException>()),
    );
    await expectLater(
      repo.setRead('n_002', false),
      throwsA(isA<OfflineException>()),
    );
    await expectLater(
      repo.markAllRead(),
      throwsA(isA<OfflineException>()),
    );

    connectivity.online = true;
    final feed = await repo.fetchNotices();
    expect(feed.notices.firstWhere((n) => n.id == 'n_001').isRead, false);
    expect(feed.notices.firstWhere((n) => n.id == 'n_002').isRead, true);
  });

  test('corrupt JSON maps to NoticesLoadException', () async {
    final repo = launch(loadJson: () async => '{invalid json');
    await expectLater(
      repo.fetchNotices(),
      throwsA(isA<NoticesLoadException>()),
    );
  });

  test('saving an unknown notice id maps to NoticesSaveException', () async {
    final repo = launch();
    await expectLater(
      repo.setRead('missing_id', true),
      throwsA(isA<NoticesSaveException>()),
    );
  });
}
