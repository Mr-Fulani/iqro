// The prayer screen marks the usual method of the place, asks a user from an
// earlier version once before changing the method, and replans reminders when
// the method changes.
//
// With a folder, the screens are also saved as pictures for docs/guides:
//
//   flutter test test/features/prayer_method_suggestion_test.dart \
//     --dart-define=SCREENSHOT_DIR=/tmp/shots
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/audio/audio_controller.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/calendar/hijri_calendar_service.dart';
import 'package:iqro_mobile/features/prayer/prayer_repository.dart';
import 'package:iqro_mobile/features/prayer/prayer_screen.dart';
import 'package:iqro_mobile/features/prayer/prayer_widget_service.dart';
import 'package:iqro_mobile/features/reminders/reminder_controller.dart';
import 'package:iqro_mobile/features/reminders/reminder_models.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

import 'announcement_test_data.dart';
import 'onboarding_test_support.dart';

const _directory = String.fromEnvironment('SCREENSHOT_DIR');
final _boundary = GlobalKey();

final _methods = <PrayerMethod>[
  testPrayerMethod(
    'diyanet',
    'Diyanet (Türkiye)',
    names: const <String, String>{'ru': 'Диянет (Турция)'},
  ),
  testPrayerMethod(
    'egyptian',
    'Egyptian General Authority of Survey',
    names: const <String, String>{
      'ru': 'Египетское главное управление геодезии',
    },
  ),
  testPrayerMethod(
    'muslim-world-league',
    'Muslim World League',
    names: const <String, String>{'ru': 'Всемирная исламская лига'},
  ),
  // DUMK brings its Hanafi Asr and its high-latitude rule along.
  PrayerMethod.fromJson(const <String, Object?>{
    'id': 'kazakhstan',
    'code': 'kazakhstan',
    'available': true,
    'name': <String, Object?>{
      'en': 'DUMK (Kazakhstan)',
      'ru': 'ДУМК (Казахстан)',
    },
    'high_latitude_rules': <String, Object?>{
      'default': 'twilight_angle',
      'supported': <String>['middle_of_night', 'twilight_angle'],
    },
  }, asrMethod: 'hanafi'),
];

const _astana = PrayerLocation(
  latitude: 51.1333,
  longitude: 71.4333,
  timezone: 'Asia/Almaty',
  cityId: 'astana',
);

// Astana on 5 December 2026, as the two methods calculate it.
PrayerSchedule _astanaSchedule(String method) {
  final dumk = method == 'kazakhstan';
  DateTime at(String league, String ours) {
    final value = dumk ? ours : league;
    return DateTime(
      2026,
      12,
      5,
      int.parse(value.substring(0, 2)),
      int.parse(value.substring(3)),
    );
  }

  return PrayerSchedule(
    date: DateTime(2026, 12, 5),
    timezone: 'Asia/Almaty',
    times: <String, DateTime>{
      'fajr': at('06:00', '06:19'),
      'sunrise': at('08:01', '07:57'),
      'dhuhr': at('12:05', '12:09'),
      'asr': at('13:51', '14:26'),
      'maghrib': at('16:08', '16:12'),
      'isha': at('18:03', '17:50'),
    },
    timesUtc: const <String, DateTime>{},
    methodName: method,
    warnings: const <String>[],
  );
}

const _istanbul = PrayerLocation(
  latitude: 41.0082,
  longitude: 28.9784,
  timezone: 'Europe/Istanbul',
  cityId: 'istanbul',
);

PrayerSchedule _schedule(String method) => PrayerSchedule(
  date: DateTime(2026, 12, 5),
  timezone: 'Europe/Istanbul',
  times: <String, DateTime>{
    'fajr': DateTime(2026, 12, 5, 6, 35),
    'sunrise': DateTime(2026, 12, 5, 8, method == 'diyanet' ? 6 : 13),
    'dhuhr': DateTime(
      2026,
      12,
      5,
      method == 'diyanet' ? 13 : 12,
      method == 'diyanet' ? 0 : 56,
    ),
    'asr': DateTime(2026, 12, 5, 15, method == 'diyanet' ? 21 : 17),
    'maghrib': DateTime(2026, 12, 5, 17, method == 'diyanet' ? 43 : 36),
    'isha': DateTime(2026, 12, 5, 19, 9),
  },
  timesUtc: const <String, DateTime>{},
  methodName: method,
  warnings: const <String>[],
);

Future<void> _loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT']!;
  final material = '$sdk/bin/cache/artifacts/material_fonts';
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final file in files) {
      final bytes = File(file).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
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

Future<void> _capture(WidgetTester tester, String name) async {
  if (_directory.isEmpty) return;
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(
      pixelRatio: tester.view.devicePixelRatio,
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  File('$_directory/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!);
}

Future<void> _pump(
  WidgetTester tester,
  _Repository repository,
  _Reminders reminders,
) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  tester.view.padding = const FakeViewPadding(top: 66);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ProviderScope(
        overrides: [
          sessionProvider.overrideWith(
            (ref) => FakeSessionController(testSession(status: 'guest')),
          ),
          localDatabaseProvider.overrideWithValue(_Database()),
          audioControllerProvider.overrideWith((ref) => _IdleAudio()),
          prayerRepositoryProvider.overrideWithValue(repository),
          prayerMethodsProvider.overrideWith((ref) async => _methods),
          prayerWidgetServiceProvider.overrideWithValue(_Widget()),
          reminderProvider.overrideWith((ref) => reminders),
          calendarClockProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 12, 5, 12, 20)),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqroTheme.light(),
          home: const PrayerScreen(),
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    if (_directory.isNotEmpty) await _loadFonts();
  });

  testWidgets('a user from an earlier version is asked, and «Switch» moves '
      'the method and replans reminders', (tester) async {
    final repository = _Repository(code: 'muslim-world-league');
    final reminders = _Reminders();
    await _pump(tester, repository, reminders);
    final l10n = AppLocalizations.of(tester.element(find.byType(PrayerScreen)));

    final card = find.byKey(const Key('prayer-method-suggestion'));
    await tester.scrollUntilVisible(card, 200);
    expect(
      find.text(
        l10n.prayerMethodSuggestion(
          'Диянет (Турция)',
          'Всемирная исламская лига',
        ),
      ),
      findsOneWidget,
    );
    // Nothing moved on its own.
    expect(repository.saved, isEmpty);
    expect(reminders.replans, 0);
    await _capture(tester, 'app-1-suggestion');

    await tester.tap(find.byKey(const Key('prayer-method-suggestion-accept')));
    await tester.pumpAndSettle();

    expect(repository.saved, [('diyanet', true)]);
    expect(reminders.replans, 1);
    expect(card, findsNothing);
    expect(find.text(l10n.prayerMethodAuto), findsOneWidget);
    await _capture(tester, 'app-2-switched');
  });

  testWidgets('in Kazakhstan «Switch» moves to DUMK with its Hanafi Asr and '
      'its high-latitude rule', (tester) async {
    final repository = _Repository(
      code: 'muslim-world-league',
      usualCode: 'kazakhstan',
    );
    final reminders = _Reminders();
    await _pump(tester, repository, reminders);
    final l10n = AppLocalizations.of(tester.element(find.byType(PrayerScreen)));

    final card = find.byKey(const Key('prayer-method-suggestion'));
    await tester.scrollUntilVisible(card, 200);
    expect(
      find.text(
        l10n.prayerMethodSuggestion(
          'ДУМК (Казахстан)',
          'Всемирная исламская лига',
        ),
      ),
      findsOneWidget,
    );
    expect(repository.saved, isEmpty);
    await _capture(tester, 'app-kz-1-suggestion');

    await tester.tap(find.byKey(const Key('prayer-method-suggestion-accept')));
    await tester.pumpAndSettle();

    expect(repository.saved, [('kazakhstan', true)]);
    expect(repository.savedPreferences?.asrMethod, 'hanafi');
    expect(repository.savedPreferences?.highLatitudeRule, 'twilight_angle');
    expect(reminders.replans, 1);
    expect(card, findsNothing);
    await _capture(tester, 'app-kz-2-switched');
  });

  testWidgets('«Keep mine» changes nothing and is not asked again', (
    tester,
  ) async {
    final repository = _Repository(code: 'muslim-world-league');
    final reminders = _Reminders();
    await _pump(tester, repository, reminders);
    final card = find.byKey(const Key('prayer-method-suggestion'));
    await tester.scrollUntilVisible(card, 200);

    await tester.tap(find.byKey(const Key('prayer-method-suggestion-keep')));
    await tester.pumpAndSettle();

    expect(card, findsNothing);
    expect(repository.saved, isEmpty);
    expect(reminders.replans, 0);
    expect(repository.dismissed, 'diyanet');

    // The screen opens again: still no question.
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, repository, reminders);
    expect(card, findsNothing);
  });

  testWidgets('a method chosen by hand is not questioned, and the list marks '
      'the usual one', (tester) async {
    final repository = _Repository(code: 'egyptian');
    final reminders = _Reminders();
    await _pump(tester, repository, reminders);
    final l10n = AppLocalizations.of(tester.element(find.byType(PrayerScreen)));

    expect(find.byKey(const Key('prayer-method-suggestion')), findsNothing);

    final field = find.byType(DropdownButtonFormField<String>);
    await tester.scrollUntilVisible(field, 200);
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(
      find.text(l10n.prayerMethodRecommended('Диянет (Турция)')),
      findsWidgets,
    );
    await _capture(tester, 'app-3-list');

    // Picking a method by hand saves it as a choice.
    await tester.tap(
      find.text(l10n.prayerMethodRecommended('Диянет (Турция)')).last,
    );
    await tester.pumpAndSettle();
    expect(repository.saved, [('diyanet', false)]);
    expect(reminders.replans, 1);
    expect(find.text(l10n.prayerMethodAuto), findsNothing);
  });
}

class _Repository implements PrayerRepository {
  _Repository({required this.code, this.usualCode = 'diyanet'});

  String code;
  final String usualCode;
  PrayerPreferences? savedPreferences;

  bool get _inKazakhstan => usualCode == 'kazakhstan';

  PrayerSchedule _times(String method) =>
      _inKazakhstan ? _astanaSchedule(method) : _schedule(method);

  var followsPlace = false;
  String? dismissed;
  final saved = <(String, bool?)>[];

  PrayerMethod get _method => _methods.firstWhere((item) => item.code == code);

  @override
  Future<PrayerSchedule?> cachedToday({
    AccountScopeSnapshot? accountScope,
  }) async => _times(code);

  @override
  Future<String?> selectedMethodCode({
    AccountScopeSnapshot? accountScope,
  }) async => code;

  @override
  Future<PrayerLocation?> storedLocation({
    AccountScopeSnapshot? accountScope,
  }) async => _inKazakhstan ? _astana : _istanbul;

  @override
  Future<PrayerProfileSelection> loadProfile({
    required List<PrayerMethod> methods,
    AccountScopeSnapshot? accountScope,
  }) async => PrayerProfileSelection(
    method: _method,
    preferences: PrayerPreferences.defaultsFor(_method),
    offline: false,
  );

  @override
  Future<PrayerMethodChoice> methodChoice({
    AccountScopeSnapshot? accountScope,
  }) async => PrayerMethodChoice(
    code: code,
    followsPlace: followsPlace,
    dismissedSuggestion: dismissed,
  );

  @override
  Future<PrayerMethod> usualMethod({
    required List<PrayerMethod> methods,
    PrayerLocation? location,
    AccountScopeSnapshot? accountScope,
  }) async => methods.firstWhere((item) => item.code == usualCode);

  @override
  Future<void> dismissMethodSuggestion(
    String suggestedCode, {
    AccountScopeSnapshot? accountScope,
  }) async {
    dismissed = suggestedCode;
  }

  @override
  Future<PrayerProfileSelection> saveProfile({
    required PrayerMethod method,
    required PrayerPreferences preferences,
    bool? followsPlace,
    AccountScopeSnapshot? accountScope,
  }) async {
    saved.add((method.code, followsPlace));
    savedPreferences = preferences;
    code = method.code;
    if (followsPlace != null) this.followsPlace = followsPlace;
    return PrayerProfileSelection(
      method: method,
      preferences: preferences,
      offline: false,
    );
  }

  @override
  Future<PrayerSchedule?> calculateForStoredLocation({
    required PrayerMethod method,
    AccountScopeSnapshot? accountScope,
  }) async => _times(method.code);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Reminders extends StateNotifier<ReminderState>
    implements ReminderController {
  _Reminders() : super(const ReminderState(loading: false));

  var replans = 0;

  @override
  Future<void> replan() async => replans++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Widget implements PrayerWidgetService {
  @override
  Future<PrayerWidgetUpdateResult> update({
    required String locale,
    AccountScopeSnapshot? accountScope,
  }) async =>
      const PrayerWidgetUpdateResult(hasSchedule: true, timelineEntries: 0);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IdleAudio extends StateNotifier<IqroAudioState>
    implements AudioController {
  _IdleAudio() : super(const IqroAudioState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Database implements LocalDatabase {
  @override
  final accountScope = AccountScope.forTesting('user-1');

  @override
  void ensureCurrent(AccountScopeSnapshot scope) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
