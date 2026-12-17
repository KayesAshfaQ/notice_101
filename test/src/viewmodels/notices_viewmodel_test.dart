import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/src/features/notices/models/notice.dart';
import 'package:notice_101/src/features/notices/repositories/notices_repository.dart';
import 'package:notice_101/src/features/notices/viewmodels/notices_state.dart';
import 'package:notice_101/src/features/notices/viewmodels/notices_viewmodel.dart';

import '../repositories/fake_notices_repository.dart';

void main() {
  late FakeNoticesRepository repo;
  late ProviderContainer container;

  Future<void> start() async {
    container = ProviderContainer.test(
      retry: (retryCount, error) => null,
      overrides: [noticesRepositoryProvider.overrideWithValue(repo)],
    );
    // Keep the auto-dispose providers alive, like the screen does.
    container.listen(noticesViewModelProvider, (_, _) {});
    container.listen(unreadCountProvider, (_, _) {});
    container.listen(visibleNoticesProvider, (_, _) {});
    await container.read(noticesViewModelProvider.future);
  }

  NoticesViewModel viewModel() =>
      container.read(noticesViewModelProvider.notifier);

  NoticesState currentState() =>
      container.read(noticesViewModelProvider).requireValue;

  Notice notice(String id) =>
      currentState().feed.notices.firstWhere((n) => n.id == id);

  setUp(() => repo = FakeNoticesRepository());

  test('opening an unread notice marks it read at once', () async {
    await start();
    repo.saveGate = Completer<void>(); // keep the save pending
    expect(container.read(unreadCountProvider), 2);

    viewModel().onNoticeTap('n1');

    // Optimistic: no waiting for the save.
    expect(notice('n1').isRead, isTrue);
    expect(container.read(unreadCountProvider), 1);
    expect(currentState().expandedIds, {'n1'});

    repo.saveGate!.complete();
    await Future<void>.delayed(Duration.zero);
    expect(notice('n1').isRead, isTrue);
    expect(currentState().feedback, isNull);
  });

  test('a failed save rolls back and asks to retry', () async {
    await start();
    repo.failSave = true;

    viewModel().onNoticeTap('n1');
    expect(notice('n1').isRead, isTrue); // optimistic first
    await Future<void>.delayed(Duration.zero);

    expect(notice('n1').isRead, isFalse); // rolled back
    expect(container.read(unreadCountProvider), 2);
    final event = currentState().feedback;
    expect(event, isA<SaveFailed>());
    expect((event! as SaveFailed).id, 'n1');

    // Retry from the snackbar works once saving works again.
    repo.failSave = false;
    expect(await viewModel().setRead('n1', true), isTrue);
    expect(notice('n1').isRead, isTrue);
  });

  test('double taps never save twice', () async {
    await start();
    repo.saveGate = Completer<void>();

    final first = viewModel().setRead('n1', true);
    final second = viewModel().setRead('n1', true);
    viewModel().onNoticeTap('n1'); // opens the card, no second save

    repo.saveGate!.complete();
    expect(await first, isTrue);
    expect(await second, isFalse);
    expect(repo.markReadCalls, 1);
  });

  test('mark all read is optimistic and guarded against double taps', () async {
    await start();
    repo.saveGate = Completer<void>();

    final first = viewModel().markAllRead();
    final second = viewModel().markAllRead();
    expect(container.read(unreadCountProvider), 0);

    repo.saveGate!.complete();
    await Future.wait([first, second]);
    expect(repo.markAllCalls, 1);
  });

  test('mark all read rolls back only what it changed', () async {
    await start();
    repo.failSave = true;

    await viewModel().markAllRead();

    expect(notice('n1').isRead, isFalse);
    expect(notice('n2').isRead, isFalse);
    expect(notice('n3').isRead, isTrue); // was already read, stays read
    expect(currentState().feedback, isA<MarkAllFailed>());
  });

  test('on the Unread filter an opened card stays until closed', () async {
    await start();
    viewModel().selectFilter(NoticeFilter.unread);
    List<String> ids() =>
        container.read(visibleNoticesProvider).map((n) => n.id).toList();
    expect(ids(), ['n1', 'n2']);

    viewModel().onNoticeTap('n1');
    await Future<void>.delayed(Duration.zero);
    expect(ids(), ['n1', 'n2']); // read now, but still visible while open

    viewModel().onNoticeTap('n1'); // close it
    expect(ids(), ['n2']);
  });

  test(
    'switching filter drops pinned cards and category filters work',
    () async {
      await start();
      viewModel().selectFilter(NoticeFilter.unread);
      viewModel().onNoticeTap('n1');
      await Future<void>.delayed(Duration.zero);

      viewModel().selectFilter(NoticeFilter.exams);
      expect(container.read(visibleNoticesProvider).map((n) => n.id), ['n2']);

      viewModel().selectFilter(NoticeFilter.unread);
      expect(container.read(visibleNoticesProvider).map((n) => n.id), ['n2']);
    },
  );

  test('swipe toggles read state and offers undo', () async {
    await start();

    await viewModel().toggleBySwipe('n1');
    expect(notice('n1').isRead, isTrue);
    var event = currentState().feedback! as ReadChanged;
    expect((event.id, event.isRead), ('n1', true));

    await viewModel().toggleBySwipe('n3'); // read -> unread
    expect(notice('n3').isRead, isFalse);
    event = currentState().feedback! as ReadChanged;
    expect((event.id, event.isRead), ('n3', false));

    // Undo = set it back.
    await viewModel().setRead('n3', true);
    expect(notice('n3').isRead, isTrue);
  });

  test('a failed first load becomes an error, and reload recovers', () async {
    repo.failNextLoad = true;
    container = ProviderContainer.test(
      retry: (retryCount, error) => null,
      overrides: [noticesRepositoryProvider.overrideWithValue(repo)],
    );
    container.listen(noticesViewModelProvider, (_, _) {});
    await expectLater(
      container.read(noticesViewModelProvider.future),
      throwsA(anything),
    );
    expect(container.read(noticesViewModelProvider).hasError, isTrue);

    await viewModel().reload();
    expect(container.read(noticesViewModelProvider).hasValue, isTrue);
  });

  test('refresh keeps the list if it fails and reports it', () async {
    await start();
    repo.failNextLoad = true;

    await viewModel().refresh();

    expect(container.read(noticesViewModelProvider).hasValue, isTrue);
    expect(currentState().feedback, isA<RefreshFailed>());
  });

  test(
    'consecutive identical feedback events both notify without clear()',
    () async {
      await start();
      final events = <NoticeEvent>[];
      container.listen(
        noticesViewModelProvider.select((s) => s.value?.feedback),
        (_, next) {
          if (next != null) {
            events.add(next);
          }
        },
      );

      repo.failNextLoad = true;
      await viewModel().refresh();
      repo.failNextLoad = true;
      await viewModel().refresh();

      expect(events, [isA<RefreshFailed>(), isA<RefreshFailed>()]);
    },
  );

  test('markAllRead clears pinned cards on the Unread filter', () async {
    await start();
    viewModel().selectFilter(NoticeFilter.unread);
    viewModel().onNoticeTap('n1');
    await Future<void>.delayed(Duration.zero);
    expect(currentState().pinnedIds, {'n1'});

    await viewModel().markAllRead();

    expect(currentState().pinnedIds, isEmpty);
    expect(container.read(visibleNoticesProvider), isEmpty);
  });

  test('refresh is skipped while a save is in flight', () async {
    await start();
    final fetchesBefore = repo.fetchCalls;
    repo.saveGate = Completer<void>();

    final saveFuture = viewModel().setRead('n1', true);
    await viewModel().refresh();

    expect(repo.fetchCalls, fetchesBefore);

    repo.saveGate!.complete();
    await saveFuture;
  });

  test(
    'failed save started before reload does not roll back reloaded state',
    () async {
      await start();
      repo.saveGate = Completer<void>();
      repo.failSave = true;

      final staleSave = viewModel().setRead('n1', true);
      // Reload brings fresh notices while staleSave is in flight.
      repo.notices = [
        fakeNotice('n1', category: NoticeCategory.classes, isRead: true),
        fakeNotice('n2', category: NoticeCategory.exams),
      ];
      await viewModel().reload();

      repo.saveGate!.complete();
      await staleSave;

      expect(notice('n1').isRead, isTrue);
      expect(currentState().feedback, isNull);
    },
  );

  test(
    'expanding or collapsing a card on All does not recompute visibleNoticesProvider',
    () async {
      await start();
      var visibleRebuilds = 0;
      container.listen(visibleNoticesProvider, (_, _) {
        visibleRebuilds++;
      });

      // Tap an already-read card so only expandedIds changes (isRead stays true).
      viewModel().onNoticeTap('n3');
      viewModel().onNoticeTap('n3');

      expect(visibleRebuilds, 0);
    },
  );
}
