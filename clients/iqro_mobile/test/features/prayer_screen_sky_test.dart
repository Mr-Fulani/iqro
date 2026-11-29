// The prayer times screen shows Home's sky of prayers as its banner.
//
// The behaviour is checked on every run. With a folder, the same screen is
// also saved as pictures for the pull request and docs/guides:
//
//   flutter test test/features/prayer_screen_sky_test.dart \
//     --dart-define=SCREENSHOT_DIR=/tmp/shots
//
// Real fonts come from the Flutter SDK (Roboto, Material icons) and macOS
// (Georgia for `serif`, SF Arabic).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/audio/audio_controller.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/calendar/hijri_calendar_service.dart';
import 'package:iqro_mobile/features/home/home_sky_card.dart';
import 'package:iqro_mobile/features/prayer/prayer_repository.dart';
import 'package:iqro_mobile/features/prayer/prayer_screen.dart';
import 'package:iqro_mobile/features/prayer/qibla_compass_sheet.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

import 'announcement_test_data.dart';

const _directory = String.fromEnvironment('SCREENSHOT_DIR');
const _phone = Size(1080, 2340); // Redmi Note 7
const _pixelRatio = 2.75;
final _boundary = GlobalKey();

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
  await family('SF Arabic', ['/System/Library/Fonts/SFArabic.ttf']);
}

final _schedule = PrayerSchedule(
  date: DateTime(2026, 11, 6),
  timezone: 'Europe/Moscow',
  times: {
    'fajr': DateTime(2026, 11, 6, 5, 52),
    'sunrise': DateTime(2026, 11, 6, 7, 41),
    'dhuhr': DateTime(2026, 11, 6, 12, 15),
    'asr': DateTime(2026, 11, 6, 14, 18),
    'maghrib': DateTime(2026, 11, 6, 16, 38),
    'isha': DateTime(2026, 11, 6, 18, 22),
  },
  timesUtc: const {},
  methodName: 'test',
  warnings: const [],
);

const _moscow = PrayerLocation(
  latitude: 55.7558,
  longitude: 37.6173,
  timezone: 'Europe/Moscow',
  cityName: 'Москва',
);

/// Pumps the screen; [located] false is a first visit: no city, no schedule.
Future<GoRouter> _pump(
  WidgetTester tester, {
  bool located = true,
  bool dark = false,
  Locale locale = const Locale('ru'),
  DateTime? clock,
  Size size = _phone,
  double pixelRatio = _pixelRatio,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.padding = const FakeViewPadding(top: 66);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/prayer',
    routes: <RouteBase>[
      GoRoute(
        path: '/prayer',
        builder: (context, state) => const PrayerScreen(),
      ),
      GoRoute(
        path: '/reminders',
        builder: (context, state) => const Scaffold(body: Text('reminders')),
      ),
    ],
  );
  addTearDown(router.dispose);
  final database = _Database();
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ProviderScope(
        overrides: [
          sessionProvider.overrideWith(
            (ref) => FakeSessionController(testSession(status: 'guest')),
          ),
          localDatabaseProvider.overrideWithValue(database),
          audioControllerProvider.overrideWith((ref) => _IdleAudio()),
          prayerRepositoryProvider.overrideWithValue(
            _Repository(
              schedule: located ? _schedule : null,
              location: located ? _moscow : null,
            ),
          ),
          prayerMethodsProvider.overrideWith((ref) async => []),
          calendarClockProvider.overrideWith(
            (ref) => Stream.value(clock ?? DateTime(2026, 11, 6, 13, 8)),
          ),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: IqroTheme.light(),
          darkTheme: IqroTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: router,
          locale: locale,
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
  return router;
}

Future<void> _capture(WidgetTester tester, String name) async {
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
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    if (_directory.isNotEmpty) await _loadFonts();
  });

  testWidgets('the banner is the sky of prayers from Home', (tester) async {
    final router = await _pump(tester);
    final card = find.byType(HomePrayerSkyCard);
    expect(card, findsOneWidget);
    // The next prayer with its time, and how long is left.
    expect(
      find.descendant(of: card, matching: find.text('Аср 14:18')),
      findsOneWidget,
    );
    final l10n = AppLocalizations.of(tester.element(card));
    expect(
      find.descendant(of: card, matching: find.text(l10n.homePrayerIn('1:10'))),
      findsOneWidget,
    );

    // Home's card opens this screen; here it must not open it again.
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.matches, hasLength(1));
    expect(
      tester.getSemantics(find.byKey(const ValueKey('home-prayer'))),
      isNot(isSemantics(isButton: true)),
    );

    await tester.tap(find.byKey(const ValueKey('home-prayer-qibla')));
    await tester.pumpAndSettle();
    expect(find.byType(QiblaCompassSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(QiblaCompassSheet))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('home-prayer-reminders')));
    await tester.pumpAndSettle();
    expect(find.text('reminders'), findsOneWidget);
  });

  testWidgets('without a city the banner says so and offers no compass', (
    tester,
  ) async {
    await _pump(tester, located: false);
    final card = find.byType(HomePrayerSkyCard);
    expect(card, findsOneWidget);
    final l10n = AppLocalizations.of(tester.element(card));
    expect(
      find.descendant(of: card, matching: find.text(l10n.prayerUnavailable)),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('home-prayer-qibla')), findsNothing);
    expect(find.byKey(const ValueKey('home-prayer-reminders')), findsOneWidget);
  });

  group('pictures', () {
    testWidgets('day, light', (tester) async {
      await _pump(tester);
      await _capture(tester, 'prayer-day-light');
    });
    testWidgets('evening, dark', (tester) async {
      await _pump(tester, dark: true, clock: DateTime(2026, 11, 6, 16, 5));
      await _capture(tester, 'prayer-evening-dark');
    });
    testWidgets('night, dark', (tester) async {
      await _pump(tester, dark: true, clock: DateTime(2026, 11, 6, 21, 40));
      await _capture(tester, 'prayer-night-dark');
    });
    testWidgets('no city, light and dark', (tester) async {
      await _pump(tester, located: false);
      await _capture(tester, 'prayer-no-city-light');
      await _pump(tester, located: false, dark: true);
      await _capture(tester, 'prayer-no-city-dark');
    });
    testWidgets('a narrow phone', (tester) async {
      await _pump(tester, size: const Size(640, 1136), pixelRatio: 2);
      await _capture(tester, 'prayer-narrow');
    });
    testWidgets('a wide phone', (tester) async {
      await _pump(tester, size: const Size(1290, 2796), pixelRatio: 3);
      await _capture(tester, 'prayer-wide');
    });
    testWidgets('landscape', (tester) async {
      await _pump(tester, size: const Size(2340, 1080));
      await _capture(tester, 'prayer-landscape');
    });
    testWidgets('Arabic', (tester) async {
      await _pump(tester, locale: const Locale('ar'));
      await _capture(tester, 'prayer-ar');
    });
  }, skip: _directory.isEmpty);
}

class _Repository implements PrayerRepository {
  _Repository({required this.schedule, required this.location});

  final PrayerSchedule? schedule;
  final PrayerLocation? location;

  @override
  Future<PrayerSchedule?> cachedToday({
    AccountScopeSnapshot? accountScope,
  }) async => schedule;

  @override
  Future<String?> selectedMethodCode({
    AccountScopeSnapshot? accountScope,
  }) async => null;

  @override
  Future<PrayerLocation?> storedLocation({
    AccountScopeSnapshot? accountScope,
  }) async => location;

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
