import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/src/app.dart';
import 'package:notice_101/src/features/notices/models/notice.dart';
import 'package:notice_101/src/features/notices/repositories/notices_repository.dart';
import 'package:notice_101/src/features/notices/views/notices/widgets/notices_filter_bar.dart';
import 'package:notice_101/src/core/utils/shared_preferences_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../repositories/fake_notices_repository.dart';

/// Reads the translation files straight from disk. Loading through the asset
/// bundle stalls after the first widget test.
class _DiskLoader extends AssetLoader {
  const _DiskLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    final file = File('$path/${locale.languageCode}.json');
    return Future.value(
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
    );
  }
}

Future<void> pumpApp(
  WidgetTester tester,
  FakeNoticesRepository repo, {
  Locale locale = const Locale('en'),
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('bn')],
      fallbackLocale: const Locale('en'),
      startLocale: locale,
      saveLocale: false,
      assetLoader: const _DiskLoader(),
      path: 'assets/i18n',
      child: ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          noticesRepositoryProvider.overrideWithValue(repo),
        ],
        child: const App(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    await EasyLocalization.ensureInitialized();
    EasyLocalization.logger.enableBuildModes = [];
  });

  testWidgets('shows a skeleton while loading, then the notices', (
    tester,
  ) async {
    final repo = FakeNoticesRepository(fetchDelay: const Duration(seconds: 5));
    await pumpApp(tester, repo);

    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const ValueKey('notices-skeleton')), findsOneWidget);
    expect(find.text('Title n1'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const ValueKey('notices-skeleton')), findsNothing);
    expect(find.text('Title n1'), findsOneWidget);
    expect(find.text('Notices'), findsOneWidget);
  });

  testWidgets('unread cards say New, read cards do not', (tester) async {
    await pumpApp(tester, FakeNoticesRepository());

    expect(find.text('New'), findsNWidgets(2));
    expect(find.text('Title n3'), findsOneWidget);
  });

  testWidgets('tapping opens the card in place and the badge counts down', (
    tester,
  ) async {
    await pumpApp(tester, FakeNoticesRepository());
    expect(find.text('Body n1'), findsNothing);
    expect(find.text('2'), findsOneWidget); // badge

    await tester.tap(find.text('Title n1'));
    await tester.pump();

    expect(find.text('Body n1'), findsOneWidget); // expanded in place
    expect(find.text('New'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // badge counted down at once
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a failed save rolls back with a friendly Retry snackbar', (
    tester,
  ) async {
    final repo = FakeNoticesRepository()..failSave = true;
    await pumpApp(tester, repo);

    await tester.tap(find.text('Title n1'));
    await tester.pump(); // optimistic
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text("Couldn't mark as read"), findsOneWidget);
    expect(find.text('RETRY'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing); // no raw error
    expect(find.textContaining('Failure'), findsNothing); // no raw error
    expect(find.text('New'), findsNWidgets(2)); // unread again
    expect(find.text('2'), findsOneWidget);

    repo.failSave = false;
    await tester.tap(find.text('RETRY'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('New'), findsOneWidget);
  });

  testWidgets('Mark all read clears every unread notice', (tester) async {
    await pumpApp(tester, FakeNoticesRepository());

    await tester.tap(find.text('Mark all read'));
    await tester.pump();

    expect(find.text('New'), findsNothing);
  });

  testWidgets('Unread filter shows the caught up view', (tester) async {
    final repo = FakeNoticesRepository(
      notices: [fakeNotice('n1', isRead: true), fakeNotice('n2', isRead: true)],
    );
    await pumpApp(tester, repo);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Unread'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text("You're all caught up"), findsOneWidget);
  });

  testWidgets('category chips narrow the list', (tester) async {
    await pumpApp(tester, FakeNoticesRepository());

    await tester.tap(find.widgetWithText(ChoiceChip, 'Exams'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Title n2'), findsOneWidget);
    expect(find.text('Title n1'), findsNothing);
  });

  testWidgets('empty feed shows the empty view', (tester) async {
    await pumpApp(tester, FakeNoticesRepository(notices: []));

    expect(find.text('No notices yet'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Unread'), findsNothing);
  });

  testWidgets('load failure shows the error view and Retry recovers', (
    tester,
  ) async {
    final repo = FakeNoticesRepository()..failNextLoad = true;
    await pumpApp(tester, repo);

    expect(find.text("Couldn't load notices"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Title n1'), findsOneWidget);
    expect(find.text("Couldn't load notices"), findsNothing);
  });

  testWidgets('notices with a link show an attachment chip when opened', (
    tester,
  ) async {
    final repo = FakeNoticesRepository(
      notices: [
        fakeNotice('n1', link: 'https://school.example.edu/files/routine.pdf'),
      ],
    );
    await pumpApp(tester, repo);

    await tester.tap(find.text('Title n1'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.widgetWithText(ActionChip, 'routine.pdf'), findsOneWidget);
  });

  testWidgets('works in Bangla', (tester) async {
    await pumpApp(tester, FakeNoticesRepository(), locale: const Locale('bn'));

    expect(find.text('নোটিস'), findsOneWidget);
    expect(find.text('শিরোনাম n1'), findsOneWidget);
    expect(find.text('নতুন'), findsNWidgets(2));
  });

  testWidgets('category chips stay on one line and scroll horizontally', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester, FakeNoticesRepository());

    final scrollFinder = find.descendant(
      of: find.byType(NoticesFilterBar),
      matching: find.byType(SingleChildScrollView),
    );
    expect(scrollFinder, findsOneWidget);
    final scrollView = tester.widget<SingleChildScrollView>(scrollFinder);
    expect(scrollView.scrollDirection, Axis.horizontal);

    final chips = find.byType(ChoiceChip);
    expect(chips, findsNWidgets(NoticeFilter.values.length));
    final firstDy = tester.getCenter(chips.first).dy;
    for (var i = 1; i < NoticeFilter.values.length; i++) {
      expect(tester.getCenter(chips.at(i)).dy, firstDy);
    }

    final generalChip = find.widgetWithText(ChoiceChip, 'General');
    expect(tester.getTopRight(generalChip).dx, greaterThan(500));
    await tester.ensureVisible(generalChip);
    await tester.pumpAndSettle();
    await tester.tap(generalChip);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Title n3'), findsOneWidget);
    expect(find.text('Title n1'), findsNothing);
    expect(find.text('Title n2'), findsNothing);
  });

  testWidgets('settings sheet switches theme and language and closes', (
    tester,
  ) async {
    await pumpApp(tester, FakeNoticesRepository());

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('বাংলা'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Dark'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(find.text('সেটিংস'), findsOneWidget);
    expect(find.text('ভাষা'), findsOneWidget);
    expect(find.text('থিম'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('ভাষা'), findsNothing);
  });

  test('filters match the chips', () {
    expect(NoticeFilter.values.map((f) => f.name), [
      'all',
      'unread',
      'exams',
      'classes',
      'general',
    ]);
  });
}
