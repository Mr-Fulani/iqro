// The Quran review reminders live on the memorization screen, not on the
// reminders screen behind the Plan tab. Only the place changed: a reminder
// saved before the move is read from the same storage and stays on.
//
// Screenshots for the pull request, on the Redmi Note 7 size:
//
//   flutter test test/features/review_reminders_place_test.dart \
//     --dart-define=SCREENSHOT_DIR=/tmp/shots
//
// Without SCREENSHOT_DIR the screenshot tests are skipped.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/features/plan/plan_repository.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/audio/audio_controller.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/notifications/notification_gateway.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/storage/preferences_store.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/audio/audio_models.dart';
import 'package:iqro_mobile/features/memorization/memorization_repository.dart';
import 'package:iqro_mobile/features/memorization/memorization_screen.dart';
import 'package:iqro_mobile/features/prayer/prayer_repository.dart';
import 'package:iqro_mobile/features/quran/quran_models.dart';
import 'package:iqro_mobile/features/reminders/reminder_controller.dart';
import 'package:iqro_mobile/features/reminders/reminder_models.dart';
import 'package:iqro_mobile/features/reminders/reminder_repository.dart';
import 'package:iqro_mobile/features/reminders/reminders_screen.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

import 'announcement_test_data.dart' show FakeSessionController, testSession;

const _directory = String.fromEnvironment('SCREENSHOT_DIR');
const _size = Size(1080, 2340); // Redmi Note 7
const _pixelRatio = 2.75;
final _boundary = GlobalKey();
final _ru = lookupAppLocalizations(const Locale('ru'));

/// A review reminder exactly as the app stored it before the move.
const _storedReview = <String, Object?>{
  'id': '01900000-0000-7000-8000-000000000001',
  'reminder_type': 'quran_review',
  'schedule': <String, Object?>{'kind': 'local_time', 'local_time': '20:15:00'},
  'review_target': <String, Object?>{
    'start': <String, Object?>{'id': 'a', 'surah_number': 2, 'ayah_number': 1},
    'end': <String, Object?>{'id': 'b', 'surah_number': 2, 'ayah_number': 5},
  },
  'weekdays_mask': 127,
  'timezone': <String, Object?>{'mode': 'device_local'},
  'signal': 'sound',
  'is_enabled': true,
  'revision': 4,
  'client_updated_at': '2026-11-20T10:00:00Z',
};

const _reviewLine = '20:15 · 2:1–2:5';

void main() {
  setUpAll(() async {
    if (_directory.isNotEmpty) await _loadFonts();
  });

  testWidgets('a reminder saved before the move is on the memorization screen, '
      'still on, at the same time, and nothing is written or replanned', (
    tester,
  ) async {
    final reminders = _Reminders();
    final notifications = _Notifications();
    await _pump(
      tester,
      const MemorizationScreen(),
      reminders: reminders,
      notifications: notifications,
    );

    await tester.scrollUntilVisible(
      find.text(_reviewLine),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(_ru.quranReviewReminders), findsOneWidget);
    expect(find.text(_ru.addReminder), findsOneWidget);
    final toggle = tester.widget<Switch>(
      find.descendant(
        of: find.ancestor(
          of: find.text(_reviewLine),
          matching: find.byType(Row),
        ),
        matching: find.byType(Switch),
      ),
    );
    expect(toggle.value, isTrue);
    expect(reminders.writes, 0);
    expect(notifications.plans, 0);
    await _leave(tester);
  });

  testWidgets('the notifications screen gathers every reminder', (
    tester,
  ) async {
    await _pump(
      tester,
      const RemindersScreen(),
      reminders: _Reminders(),
      notifications: _Notifications(),
    );

    expect(find.text(_ru.notificationsTitle), findsOneWidget);
    expect(find.text(_ru.prayerReminders), findsOneWidget);
    for (final title in <String>[
      _ru.afterPrayerReadingSection,
      _ru.fridaySection,
      _ru.salawatSection,
      _ru.quranReviewReminders,
    ]) {
      await tester.scrollUntilVisible(find.text(title), 200);
      expect(find.text(title), findsOneWidget);
    }
    expect(find.byKey(const Key('occasion-friday_kahf')), findsOneWidget);
    expect(find.byKey(const Key('occasion-friday_salawat')), findsOneWidget);
  });

  test('the stored rule keeps its id, time and state', () {
    final rule = ReminderRule.fromJson(_storedReview);
    expect(rule.id, _storedReview['id']);
    expect(rule.type, ReminderType.quranReview);
    expect(rule.isEnabled, isTrue);
    expect(rule.schedule.localTime, '20:15:00');
    expect(rule.typeValue, 'quran_review');
  });

  group('screenshots', () {
    testWidgets('reminders screen', (tester) async {
      await _pump(
        tester,
        const RemindersScreen(),
        reminders: _Reminders(),
        notifications: _Notifications(),
        screenshot: true,
      );
      await _capture(tester, 'reminders');
    }, skip: _directory.isEmpty);

    testWidgets('memorization screen', (tester) async {
      await _pump(
        tester,
        const MemorizationScreen(),
        reminders: _Reminders(),
        notifications: _Notifications(),
        screenshot: true,
      );
      await _capture(tester, 'memorization-top');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await _capture(tester, 'memorization-bottom');
      await _leave(tester);
    }, skip: _directory.isEmpty);
  });
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required _Reminders reminders,
  required _Notifications notifications,
  bool screenshot = false,
}) async {
  if (screenshot) {
    tester.view.physicalSize = _size;
    tester.view.devicePixelRatio = _pixelRatio;
    addTearDown(tester.view.reset);
  }
  final database = _Database();
  final scope = database.accountScope.current!;
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ProviderScope(
        overrides: <Override>[
          sessionProvider.overrideWith(
            (ref) => FakeSessionController(
              testSession(status: 'guest', userId: scope.userId),
            ),
          ),
          localDatabaseProvider.overrideWithValue(database),
          planProvider.overrideWith((ref) => _NoPlan()),
          appPreferencesProvider.overrideWith((ref) => _Preferences()),
          audioControllerProvider.overrideWith((ref) => _IdleAudio()),
          prayerRepositoryProvider.overrideWithValue(_Prayer()),
          memorizationProvider.overrideWith((ref) => _Memorization()),
          memorizationRecitationsProvider.overrideWith(
            (ref) async => const <Recitation>[],
          ),
          ayahsProvider.overrideWith(
            (ref, surah) async => <QuranAyah>[
              for (var number = 1; number <= 5; number++)
                QuranAyah(
                  id: 'ayah-2-$number',
                  surahNumber: 2,
                  number: number,
                  textUthmani: 'الٓمٓ',
                  pages: const <int>[2],
                ),
            ],
          ),
          quranCatalogProvider.overrideWith(
            (ref) async => const QuranCatalog(
              surahs: <Surah>[
                Surah(
                  id: 'surah-2',
                  number: 2,
                  nameAr: 'البقرة',
                  nameEn: 'Al-Baqarah',
                  nameRu: 'Аль-Бакара',
                  ayahCount: 286,
                  revelationType: 'medinan',
                ),
              ],
              fromCache: false,
            ),
          ),
          reminderProvider.overrideWith(
            (ref) => ReminderController(
              repository: reminders,
              notifications: notifications,
              prayerRepository: _Prayer(),
              database: database,
              accountScope: scope,
              locale: () => 'ru',
            ),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: IqroTheme.light(),
          home: const SizedBox(),
        ),
      ),
    ),
  );
  // The screen is opened and left as in the app: the memorization screen
  // hands the audio back when the user goes back.
  unawaited(
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => screen)),
  );
  await tester.pumpAndSettle();
}

Future<void> _leave(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator)).pop();
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  File('$_directory/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!);
}

Future<void> _loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT']!;
  final material = '$sdk/bin/cache/artifacts/material_fonts';
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final file in files) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
      );
    }
    await loader.load();
  }

  await family('Roboto', <String>[
    for (final weight in ['Regular', 'Medium', 'Bold'])
      '$material/Roboto-$weight.ttf',
  ]);
  await family('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  await family('serif', <String>[
    '/System/Library/Fonts/Supplemental/Georgia.ttf',
    '/System/Library/Fonts/Supplemental/Georgia Bold.ttf',
  ]);
}

Map<String, Object?> _ayah(int ayah) => <String, Object?>{
  'id': 'ayah-2-$ayah',
  'surah_number': 2,
  'ayah_number': ayah,
  'text_uthmani': 'text',
};

final _dashboard = MemorizationDashboard.fromJson(<String, Object?>{
  'timezone_name': 'Europe/Istanbul',
  'plan': <String, Object?>{
    'id': 'plan-1',
    'edition_code': 'madani-hafs',
    'content_version': '2026.1',
    'start_ayah': _ayah(1),
    'end_ayah': _ayah(5),
    'recitation_id': null,
    'reciter': null,
    'daily_repetitions': 5,
    'pause_seconds': 2,
    'timezone_name': 'Europe/Istanbul',
    'revision': 3,
  },
  'today': <String, Object?>{
    'local_date': '2026-10-27',
    'completed_repetitions': 0,
    'target_repetitions': 5,
    'remaining_repetitions': 5,
    'is_completed': false,
    'last_assessment': null,
    'sessions': const <Object?>[],
  },
  'recent_days': const <Object?>[],
  'revision': 3,
  'items': const <Object?>[],
  'memorized_ayah_count': 0,
});

class _Memorization extends StateNotifier<AsyncValue<MemorizationDashboard>>
    implements MemorizationController {
  _Memorization() : super(AsyncData(_dashboard));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preferences extends StateNotifier<AppPreferences>
    implements AppPreferencesController {
  _Preferences() : super(const AppPreferences.defaults());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IdleAudio extends StateNotifier<IqroAudioState>
    implements AudioController {
  _IdleAudio() : super(const IqroAudioState());

  @override
  Future<void> restoreAudioAfterMemorization() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Notifications are allowed; every plan or cancel is counted.
class _Notifications implements NotificationGateway {
  var plans = 0;

  @override
  Future<ReminderPermission> permissionStatus() async =>
      ReminderPermission.granted;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    plans++;
    return super.noSuchMethod(invocation);
  }
}

/// The stored reminders; every write is counted.
class _Reminders implements ReminderRepository {
  var writes = 0;
  final _rules = <ReminderRule>[ReminderRule.fromJson(_storedReview)];

  @override
  Future<List<ReminderRule>> localRules({
    AccountScopeSnapshot? accountScope,
  }) async => _rules;

  @override
  Future<({List<ReminderRule> rules, bool offline})> refresh({
    AccountScopeSnapshot? accountScope,
  }) async => (rules: _rules, offline: false);

  // The defaults have been made on this phone before.
  @override
  Future<bool> ensureDefaults({AccountScopeSnapshot? accountScope}) async =>
      false;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    writes++;
    return super.noSuchMethod(invocation);
  }
}

class _Prayer implements PrayerRepository {
  @override
  Future<PrayerLocation?> storedLocation({
    AccountScopeSnapshot? accountScope,
  }) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Database implements LocalDatabase {
  @override
  final accountScope = AccountScope.forTesting('reminders');

  @override
  void ensureCurrent(AccountScopeSnapshot scope) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// No reading plan here: the after-prayer switch stays off.
class _NoPlan extends StateNotifier<AsyncValue<DailyPlan>>
    implements PlanController {
  _NoPlan() : super(AsyncError(StateError('offline'), StackTrace.empty));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
