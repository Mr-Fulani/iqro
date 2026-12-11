import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/audio/audio_controller.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/storage/preferences_store.dart';
import 'package:iqro_mobile/features/plan/plan_repository.dart';
import 'package:iqro_mobile/features/plan/plan_screen.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('prayer counter saves + and - and blocks overlapping taps', (
    tester,
  ) async {
    final database = _FakeLocalDatabase();
    final scope = await database.captureAccount();
    final remote = _FakePlanRemote();
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localDatabaseProvider.overrideWithValue(database),
          audioControllerProvider.overrideWith((ref) => _IdleAudio()),
          activeAccountScopeKeyProvider.overrideWithValue(
            accountScopeKey(scope),
          ),
          planProvider.overrideWith(
            (ref) => PlanController(
              repository,
              database: database,
              accountScope: scope,
              preferredTarget: 6,
              preferredMetric: ReadingGoalMetric.pages,
            ),
          ),
        ],
        child: MaterialApp(
          theme: IqroTheme.light(),
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AfterPrayerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final plus = find
        .widgetWithIcon(IconButton, Icons.add_circle_outline)
        .first;
    final minus = find
        .widgetWithIcon(IconButton, Icons.remove_circle_outline)
        .first;
    remote.writeGate = Completer<void>();
    await tester.tap(plus);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<IconButton>(plus).onPressed, isNull);
    await tester.tap(plus);
    remote.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(remote.checkInCreates, 1);
    expect(remote.prayerCheckIn?['pages'], 1);
    expect(find.text('1'), findsOneWidget);
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(remote.prayerCheckIn?['pages'], 2);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(minus);
    await tester.pumpAndSettle();
    expect(remote.prayerCheckIn?['pages'], 1);
    expect(find.text('1'), findsOneWidget);
    await tester.tap(minus);
    await tester.pumpAndSettle();
    expect(remote.prayerCheckIn, isNull);
    expect(tester.widget<IconButton>(minus).onPressed, isNull);
    expect(find.text('0'), findsNWidgets(5));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AfterPrayerScreen)),
    );
    remote.offline = true;
    await container.read(planProvider.notifier).reload();
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(plus).onPressed, isNull);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(AfterPrayerScreen)),
    );
    expect(find.text(l10n.planUnavailable), findsOneWidget);
    remote.offline = false;
    await tester.tap(find.text(l10n.retry));
    await tester.pumpAndSettle();
    expect(find.text(l10n.planUnavailable), findsNothing);
    expect(tester.widget<IconButton>(plus).onPressed, isNotNull);
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'prayer check-in uses its own timezone and date across midnight',
    () async {
      final remote = _FakePlanRemote()
        ..prayerTimezone = 'America/New_York'
        ..prayerDate = '2026-08-28'
        ..prayerPlan = {'revision': 1, 'pages_per_prayer': 2};
      final repository = PlanRepository(
        _FakeLocalDatabase(),
        remote: remote,
        timezoneLoader: () async => 'Europe/Istanbul',
      );
      final plan = await repository.setPrayerAmount('fajr', 1);
      expect(remote.savedPrayerCheckIn?['timezone_name'], 'America/New_York');
      expect(remote.savedPrayerCheckIn?['local_date'], '2026-08-28');
      expect(plan.localDate, '2026-08-29');
      expect(plan.timezoneName, 'Europe/Istanbul');
      final restored = DailyPlan.fromJson(
        plan.copyWith(fromCache: true).toJson(),
      );
      expect(restored.prayerTimezoneName, 'America/New_York');
      expect(restored.prayerLocalDate, '2026-08-28');
    },
  );

  test(
    'offline prayer changes do not mutate from a stale cached revision',
    () async {
      final remote = _FakePlanRemote();
      final repository = PlanRepository(
        _FakeLocalDatabase(),
        remote: remote,
        timezoneLoader: () async => 'UTC',
      );
      await repository.load();
      remote.offline = true;
      await expectLater(
        repository.setPrayerAmount('fajr', 1),
        throwsStateError,
      );
      expect(remote.savedPrayerPlan, isNull);
      expect(remote.savedPrayerCheckIn, isNull);
    },
  );
  test(
    'server dashboard is authoritative and has a private offline cache',
    () async {
      final database = _FakeLocalDatabase();
      final remote = _FakePlanRemote(
        metric: ReadingGoalMetric.minutes,
        target: 10,
        achieved: 4,
      );
      final repository = PlanRepository(
        database,
        remote: remote,
        timezoneLoader: () async => 'Europe/Istanbul',
      );

      final online = await repository.load(
        preferredMetric: ReadingGoalMetric.pages,
        preferredTarget: 6,
      );
      remote.offline = true;
      final cached = await repository.load();

      expect(remote.requestedTimezone, 'Europe/Istanbul');
      expect(online.metric, ReadingGoalMetric.minutes);
      expect(online.target, 10);
      expect(online.achieved, 4);
      expect(online.streak, 3);
      expect(online.history, hasLength(1));
      expect(cached.fromCache, isTrue);
      expect(cached.metric, ReadingGoalMetric.minutes);
    },
  );

  test(
    'goal edit and manual reading use revisioned backend payloads',
    () async {
      final remote = _FakePlanRemote();
      final repository = PlanRepository(
        _FakeLocalDatabase(),
        remote: remote,
        timezoneLoader: () async => 'Europe/Istanbul',
      );
      final current = await repository.load(
        preferredMetric: ReadingGoalMetric.pages,
        preferredTarget: 6,
      );

      final edited = await repository.setGoal(
        ReadingGoalMetric.ayahs,
        12,
        baseRevision: current.goalRevision,
      );
      final progressed = await repository.addReading(
        5,
        metric: ReadingGoalMetric.ayahs,
      );

      expect(remote.savedGoal?['metric'], 'ayahs');
      expect(remote.savedGoal?['target_amount'], 12);
      expect(remote.savedGoal?['base_revision'], current.goalRevision);
      expect(remote.savedGoal?['timezone_name'], 'Europe/Istanbul');
      expect(edited.metric, ReadingGoalMetric.ayahs);
      expect(remote.savedManual?['metric'], 'ayahs');
      expect(remote.savedManual?['amount'], 5);
      expect(remote.savedManual?['id'], isNotEmpty);
      expect(progressed.achieved, 5);
    },
  );

  test('after-prayer stepper creates a backend plan and check-in', () async {
    final remote = _FakePlanRemote(target: 10);
    final repository = PlanRepository(
      _FakeLocalDatabase(),
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    await repository.load(
      preferredMetric: ReadingGoalMetric.pages,
      preferredTarget: 10,
    );

    final updated = await repository.setPrayerAmount('fajr', 2);

    expect(remote.savedPrayerPlan?['pages_per_prayer'], 2);
    expect(remote.savedPrayerPlan?['base_revision'], 0);
    expect(remote.savedPrayerCheckIn?['prayer'], 'fajr');
    expect(remote.savedPrayerCheckIn?['pages'], 2);
    expect(remote.savedPrayerCheckIn?['session_id'], isNotEmpty);
    expect(updated.prayerPages['fajr'], 2);
  });

  group('after-prayer plan rolls over to the next day', () {
    const portions = <String, Object?>{
      'fajr': '2.00',
      'dhuhr': '1.00',
      'asr': '1.00',
      'maghrib': '1.00',
      'isha': '1.00',
    };

    test('the portion stays and the marks start empty', () async {
      final remote = _FakePlanRemote(target: 6)
        ..prayerPlan = {'revision': 1, 'pages_per_prayer': 2}
        ..prayerTargets = portions;
      final repository = PlanRepository(
        _FakeLocalDatabase(),
        remote: remote,
        timezoneLoader: () async => 'UTC',
      );
      final today = await repository.setPrayerAmount('fajr', 2);
      expect(today.prayerTargets['fajr'], 2);
      expect(today.prayerCheckIns['fajr']?.amount, 2);

      // Midnight: the server's day moves on, yesterday's marks stay there.
      remote
        ..prayerDate = '2026-08-30'
        ..prayerCheckIn = null
        ..savedPrayerPlan = null
        ..savedGoal = null;
      final tomorrow = await repository.load();

      expect(tomorrow.prayerLocalDate, '2026-08-30');
      expect(tomorrow.prayerTargets, today.prayerTargets);
      expect(tomorrow.prayerCheckIns, isEmpty);
      expect(tomorrow.prayerPages.values, everyElement(0));
      // Nothing is set up again: no plan or goal is written on a new day.
      expect(remote.savedPrayerPlan, isNull);
      expect(remote.savedGoal, isNull);

      final marked = await repository.setPrayerAmount(
        'fajr',
        tomorrow.prayerTargets['fajr']!,
      );
      expect(remote.savedPrayerCheckIn?['local_date'], '2026-08-30');
      expect(remote.savedPrayerCheckIn?['pages'], 2);
      expect(marked.prayerCheckIns['fajr']?.amount, 2);
    });

    test('a copy saved yesterday keeps the portion, not the marks', () async {
      final remote = _FakePlanRemote(target: 6)
        ..prayerPlan = {'revision': 1, 'pages_per_prayer': 2}
        ..prayerTargets = portions;
      final database = _FakeLocalDatabase();
      final repository = PlanRepository(
        database,
        remote: remote,
        timezoneLoader: () async => 'UTC',
      );
      await repository.setPrayerAmount('fajr', 2);
      final saved = database.cached!;
      database.cached = CachedValue(
        value: saved.value,
        updatedAt: saved.updatedAt.subtract(const Duration(days: 1)),
        expiresAt: saved.expiresAt,
      );

      final shown = await repository.cached();

      expect(shown?.prayerTargets['fajr'], 2);
      expect(shown?.prayerCheckIns, isEmpty);
      expect(shown?.prayerPages.values, everyElement(0));
    });

    test('an ayah goal is marked in ayahs, as on the site', () async {
      final remote = _FakePlanRemote(metric: ReadingGoalMetric.ayahs)
        ..prayerPlan = {'revision': 1, 'pages_per_prayer': 1}
        ..prayerTargets = const <String, Object?>{
          'fajr': '4.00',
          'dhuhr': '4.00',
          'asr': '4.00',
          'maghrib': '4.00',
          'isha': '4.00',
        };
      final repository = PlanRepository(
        _FakeLocalDatabase(),
        remote: remote,
        timezoneLoader: () async => 'UTC',
      );
      final plan = await repository.load();

      final marked = await repository.setPrayerAmount(
        'asr',
        plan.prayerTargets['asr']!,
      );

      expect(remote.savedPrayerCheckIn?['metric'], 'ayahs');
      expect(remote.savedPrayerCheckIn?['amount'], 4);
      expect(remote.savedPrayerCheckIn?.containsKey('pages'), isFalse);
      expect(marked.prayerCheckIns['asr']?.metric, ReadingGoalMetric.ayahs);
      expect(marked.prayerCheckIns['asr']?.amount, 4);
    });

    testWidgets('one tap marks the portion again on the next day', (
      tester,
    ) async {
      final database = _FakeLocalDatabase();
      final scope = await database.captureAccount();
      final remote = _FakePlanRemote(target: 6)
        ..prayerPlan = {'revision': 1, 'pages_per_prayer': 2}
        ..prayerTargets = portions;
      final repository = PlanRepository(
        database,
        remote: remote,
        timezoneLoader: () async => 'UTC',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localDatabaseProvider.overrideWithValue(database),
            audioControllerProvider.overrideWith((ref) => _IdleAudio()),
            activeAccountScopeKeyProvider.overrideWithValue(
              accountScopeKey(scope),
            ),
            planProvider.overrideWith(
              (ref) => PlanController(
                repository,
                database: database,
                accountScope: scope,
                preferredTarget: 6,
                preferredMetric: ReadingGoalMetric.pages,
              ),
            ),
          ],
          child: MaterialApp(
            theme: IqroTheme.light(),
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AfterPrayerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(AfterPrayerScreen)),
      );
      final mark = find.text(l10n.planPrayerMark);
      expect(mark, findsNWidgets(5));
      expect(
        find.text(l10n.planPrayerPortion(l10n.planPages(2))),
        findsOneWidget,
      );

      await tester.tap(mark.first);
      await tester.pumpAndSettle();
      expect(remote.savedPrayerCheckIn?['prayer'], 'fajr');
      expect(remote.savedPrayerCheckIn?['pages'], 2);
      expect(remote.savedPrayerCheckIn?['local_date'], '2026-08-29');
      expect(find.text(l10n.planPrayerMark), findsNWidgets(4));
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      // The next morning the same portion waits, with nothing to set up.
      remote
        ..prayerDate = '2026-08-30'
        ..prayerCheckIn = null;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AfterPrayerScreen)),
      );
      await container.read(planProvider.notifier).reload();
      await tester.pumpAndSettle();
      expect(find.text(l10n.planPrayerMark), findsNWidgets(5));
      expect(
        find.text(l10n.planPrayerPortion(l10n.planPages(2))),
        findsOneWidget,
      );
      await tester.tap(find.text(l10n.planPrayerMark).first);
      await tester.pumpAndSettle();
      expect(remote.savedPrayerCheckIn?['local_date'], '2026-08-30');
      expect(remote.savedPrayerCheckIn?['pages'], 2);
      expect(tester.takeException(), isNull);
    });
  });

  test('history grouping keeps prayer check-ins out of manual records', () {
    final day = ReadingHistoryDay(
      localDate: DateTime.utc(2026, 9, 21),
      state: 'completed',
      hasReading: true,
      metric: ReadingGoalMetric.pages,
      target: 1,
      achieved: 2,
      automaticSeconds: 120,
      automaticPages: 1,
      automaticAyahs: 4,
      prayerPages: 1,
      prayerCount: 1,
      automaticSessions: 1,
      prayerCheckIns: const <PrayerReadingCheckIn>[
        PrayerReadingCheckIn(
          id: 'check-in-1',
          prayer: 'fajr',
          pages: 1,
          revision: 1,
          readingSessionId: 'prayer-session-1',
        ),
      ],
    );
    final plan = DailyPlan(
      metric: ReadingGoalMetric.pages,
      target: 1,
      achieved: 2,
      prayerPages: const <String, int>{
        'fajr': 1,
        'dhuhr': 0,
        'asr': 0,
        'maghrib': 0,
        'isha': 0,
      },
      streak: 1,
      localDate: '2026-09-21',
      history: <ReadingHistoryDay>[day],
      sessions: <ReadingSession>[
        const ReadingSession(
          id: 'prayer-session-1',
          source: 'manual',
          status: 'completed',
          timezoneName: 'UTC',
          localDate: '2026-09-21',
          activeSeconds: 0,
          creditedPages: 0,
          creditedAyahs: 0,
          manualMetric: ReadingGoalMetric.pages,
          manualAmount: 1,
          revision: 1,
        ),
        const ReadingSession(
          id: 'manual-session-1',
          source: 'manual',
          status: 'completed',
          timezoneName: 'UTC',
          localDate: '2026-09-21',
          activeSeconds: 0,
          creditedPages: 0,
          creditedAyahs: 0,
          manualMetric: ReadingGoalMetric.pages,
          manualAmount: 1,
          revision: 1,
        ),
      ],
    );

    expect(plan.daysForRange(30), hasLength(1));
    final groups = plan.historyGroupsForRange(30);

    expect(groups, hasLength(1));
    expect(groups.single.automaticSessions, 1);
    expect(groups.single.manualSessions.map((item) => item.id), <String>[
      'manual-session-1',
    ]);
  });

  test(
    'automatic session counts active time and only sequential progress',
    () async {
      final remote = _FakePlanRemote();
      final database = _FakeLocalDatabase();
      var now = DateTime.utc(2026, 8, 29, 10);
      final repository = PlanRepository(
        database,
        remote: remote,
        timezoneLoader: () async => 'Europe/Istanbul',
      );
      final session = repository.startReadingSession(
        accountScope: await database.captureAccount(),
        clock: () => now,
      );

      session.observe(page: 1, surah: 1, ayah: 1);
      session.observe(page: 300, surah: 50, ayah: 1);
      session.observe(page: 301, surah: 50, ayah: 4);
      now = now.add(const Duration(seconds: 30));
      session.pause();
      now = now.add(const Duration(minutes: 2));
      session.resume();
      now = now.add(const Duration(seconds: 40));
      await session.finish();
      await session.finish();

      expect(remote.automaticPayloads, hasLength(1));
      expect(remote.automaticPayloads.single['active_seconds'], 70);
      expect(remote.automaticPayloads.single['credited_pages'], 1);
      expect(remote.automaticPayloads.single['credited_ayahs'], 3);
      expect(
        remote.automaticPayloads.single['timezone_name'],
        'Europe/Istanbul',
      );
    },
  );

  test('failed automatic session is delivered on the next refresh', () async {
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote()..offline = true;
    var now = DateTime.utc(2026, 8, 29, 10);
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    final session = repository.startReadingSession(
      accountScope: await database.captureAccount(),
      clock: () => now,
    );
    session.observe(page: 1, surah: 1, ayah: 1);
    session.observe(page: 2, surah: 2, ayah: 1);
    now = now.add(const Duration(seconds: 10));

    await session.finish();
    expect(
      (database.states['reading:pending-automatic-sessions']?['items'] as List),
      hasLength(1),
    );

    remote.offline = false;
    await repository.load();

    expect(remote.automaticPayloads, hasLength(1));
    expect(
      (database.states['reading:pending-automatic-sessions']?['items'] as List),
      isEmpty,
    );
  });

  test('reading offline moves today\'s plan at once', () async {
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote()..offline = true;
    var now = DateTime.now().toUtc();
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    final session = repository.startReadingSession(
      accountScope: await database.captureAccount(),
      clock: () => now,
    );
    session.observe(page: 1, surah: 1, ayah: 1);
    session.observe(page: 2, surah: 2, ayah: 1);
    session.observe(page: 3, surah: 2, ayah: 6);
    now = now.add(const Duration(seconds: 10));
    final updated = repository.updates.first;

    await session.finish();

    await updated.timeout(const Duration(seconds: 1));
    final plan = await repository.load(preferredTarget: 5);
    expect(plan.achieved, 2);
    expect(plan.fromCache, isTrue);
  });

  test('without a server account the reader still counts', () async {
    final database = _FakeLocalDatabase(<String, Map<String, Object?>>{
      'reading:pending-automatic-sessions': <String, Object?>{
        'items': <Object?>[
          <String, Object?>{
            'id': 'old',
            'ended_at': DateTime.now()
                .toUtc()
                .subtract(const Duration(days: 10))
                .toIso8601String(),
            'credited_pages': 9,
          },
        ],
      },
    });
    var now = DateTime.now().toUtc();
    final repository = PlanRepository(database);
    final session = repository.startReadingSession(
      accountScope: await database.captureAccount(),
      clock: () => now,
    );
    session.observe(page: 10, surah: 2, ayah: 60);
    session.observe(page: 11, surah: 2, ayah: 62);
    now = now.add(const Duration(seconds: 10));

    await session.finish();

    final plan = await repository.load(preferredTarget: 5);
    expect(plan.achieved, 1);
    // Nothing flushes this queue, so old days are dropped.
    final items =
        database.states['reading:pending-automatic-sessions']!['items']!
            as List;
    expect(items.map((item) => (item as Map)['id']), isNot(contains('old')));
  });

  test('opening and closing a reader does not create fake progress', () async {
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote();
    var now = DateTime.utc(2026, 8, 29, 10);
    final session =
        PlanRepository(
          database,
          remote: remote,
          timezoneLoader: () async => 'UTC',
        ).startReadingSession(
          accountScope: await database.captureAccount(),
          clock: () => now,
        );
    session.observe(page: 20, surah: 2, ayah: 15);
    now = now.add(const Duration(seconds: 10));

    await session.finish();

    expect(remote.automaticPayloads, isEmpty);
    expect(database.states['reading:pending-automatic-sessions'], isNull);
  });

  test('new daily plan uses onboarding target with zero progress', () async {
    final database = _FakeLocalDatabase();
    final plan = await PlanRepository(database).load(preferredTarget: 1);

    expect(plan.target, 1);
    expect(plan.achieved, 0);
    expect(plan.streak, 0);
    expect(plan.prayerPages.values, everyElement(0));
  });

  test('stored daily plan is aligned with the current pages target', () async {
    final database = _FakeLocalDatabase(<String, Map<String, Object?>>{
      'daily_plan': const DailyPlan.initial(target: 6).toJson(),
    });
    final repository = PlanRepository(database);

    final plan = await repository.load(preferredTarget: 1);

    expect(plan.target, 1);
    expect(database.states['daily_plan']?['target'], 1);
  });

  test(
    'onboarding initializes a clean plan and removes stale progress',
    () async {
      final database = _FakeLocalDatabase(<String, Map<String, Object?>>{
        'daily_plan': <String, Object?>{
          ...const DailyPlan.initial(target: 6).toJson(),
          'achieved': 5,
        },
      });
      final repository = PlanRepository(database);

      final plan = await repository.initialize(target: 1);

      expect(plan.target, 1);
      expect(plan.achieved, 0);
      expect(plan.prayerPages.values, everyElement(0));
      expect(database.states['daily_plan']?['achieved'], 0);
    },
  );

  test('no server goal is created before onboarding gives a target', () async {
    final remote = _FakePlanRemote()..hasGoal = false;
    final repository = PlanRepository(
      _FakeLocalDatabase(),
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );

    await repository.load();

    expect(remote.savedGoal, isNull);
    expect(remote.hasGoal, isFalse);
  });

  test('the plan is not given a default goal until onboarding ends', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final store = PreferencesStore(await SharedPreferences.getInstance());
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote()..hasGoal = false;
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    final container = ProviderContainer(
      overrides: [
        preferencesStoreProvider.overrideWithValue(store),
        localDatabaseProvider.overrideWithValue(database),
        planRepositoryProvider.overrideWithValue(repository),
        activeAccountScopeKeyProvider.overrideWithValue(
          accountScopeKey(await database.captureAccount()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(planProvider.notifier).reload();
    expect(remote.savedGoal, isNull);

    await container
        .read(appPreferencesProvider.notifier)
        .completeOnboarding(
          locale: 'ru',
          goal: 'read',
          unit: DailyUnit.pages,
          target: 3,
        );
    await container.read(planProvider.notifier).reload();

    expect(remote.hasGoal, isTrue);
    expect(remote.target, 3);
  });

  test('onboarding target replaces a goal the server already has', () async {
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote()..goalRevision = 4;
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    await repository.load(preferredTarget: 6);

    final plan = await repository.initialize(
      target: 2,
      metric: ReadingGoalMetric.minutes,
    );

    expect(remote.savedGoal?['base_revision'], 4);
    expect(remote.target, 2);
    expect(remote.metric, ReadingGoalMetric.minutes);
    expect(plan.target, 2);
    expect(plan.fromCache, isFalse);
    expect(database.states['reading:pending-goal'], isNull);
  });

  test(
    'onboarding target that failed to send goes with the next load',
    () async {
      final database = _FakeLocalDatabase();
      final remote = _FakePlanRemote()..goalWritesFail = true;
      final repository = PlanRepository(
        database,
        remote: remote,
        timezoneLoader: () async => 'UTC',
      );

      final offline = await repository.initialize(target: 2);
      expect(offline.target, 2);
      expect(offline.fromCache, isTrue);
      expect(remote.target, 6);

      remote.goalWritesFail = false;
      final plan = await repository.load(preferredTarget: 2);

      expect(remote.target, 2);
      expect(plan.target, 2);
      expect(database.states['reading:pending-goal'], isNull);
    },
  );

  test('a goal write that lost a race is checked again, not lost', () async {
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote()..hasGoal = false;
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );

    // The plan screen's load and onboarding both send the same new goal.
    final plans = await Future.wait(<Future<DailyPlan>>[
      repository.load(preferredTarget: 4),
      repository.initialize(target: 4),
    ]);

    expect(remote.target, 4);
    expect(plans.map((plan) => plan.target), everyElement(4));
    expect(plans.map((plan) => plan.fromCache), everyElement(isFalse));
    expect(database.states['reading:pending-goal'], isNull);
  });

  test('a goal set by hand drops a waiting onboarding target', () async {
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote()..goalWritesFail = true;
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    await repository.initialize(target: 2);
    remote.goalWritesFail = false;

    await repository.setGoal(ReadingGoalMetric.pages, 9, baseRevision: 1);
    final plan = await repository.load(preferredTarget: 9);

    expect(plan.target, 9);
    expect(remote.target, 9);
  });

  test(
    'an action captured by A cannot update the plan after switching to B',
    () async {
      final database = _FakeLocalDatabase(<String, Map<String, Object?>>{
        'daily_plan': const DailyPlan.initial(target: 6).toJson(),
      });
      final repository = PlanRepository(database);
      final scopeA = await database.captureAccount();
      database.accountScope.activate('owner-b');

      await expectLater(
        repository.addPages(2, accountScope: scopeA),
        throwsA(isA<AccountScopeChanged>()),
      );

      expect(database.states['daily_plan']?['achieved'], 0);
    },
  );

  test('the plan asks the server in one round trip', () async {
    final remote = _FakePlanRemote()..readGate = Completer<void>();
    final repository = PlanRepository(
      _FakeLocalDatabase(),
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );

    final loading = repository.load();
    await pumpEventQueue();
    // today, planner, prayer day and manual records all wait together.
    expect(remote.reads, 4);
    remote.readGate!.complete();
    expect((await loading).target, 6);
    expect(remote.reads, 4);
  });

  test('the saved plan shows at once while the server answers', () async {
    final database = _FakeLocalDatabase();
    final scope = await database.captureAccount();
    final remote = _FakePlanRemote(achieved: 2);
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    await repository.load();
    remote
      ..achieved = 5
      ..readGate = Completer<void>();

    final controller = PlanController(
      repository,
      database: database,
      accountScope: scope,
      preferredTarget: 6,
      preferredMetric: ReadingGoalMetric.pages,
    );
    addTearDown(controller.dispose);
    await pumpEventQueue();
    expect(controller.state.value?.achieved, 2);
    expect(controller.state.value?.fromCache, isFalse);

    remote.readGate!.complete();
    await pumpEventQueue();
    expect(controller.state.value?.achieved, 5);
  });

  test('a plan saved yesterday keeps the goal but not its reading', () async {
    final database = _FakeLocalDatabase();
    final remote = _FakePlanRemote(target: 10, achieved: 7);
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    await repository.load();
    final saved = database.cached!;
    database.cached = CachedValue(
      value: saved.value,
      updatedAt: saved.updatedAt.subtract(const Duration(days: 1)),
      expiresAt: saved.expiresAt,
    );

    final cached = await repository.cached();

    expect(cached?.target, 10);
    expect(cached?.achieved, 0);
  });

  test('preference changes and new reading keep the plan on screen', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final database = _FakeLocalDatabase();
    final scope = await database.captureAccount();
    final remote = _FakePlanRemote(achieved: 1);
    final repository = PlanRepository(
      database,
      remote: remote,
      timezoneLoader: () async => 'UTC',
    );
    final updates = StreamController<int>.broadcast();
    addTearDown(updates.close);
    final preferences = AppPreferencesController(
      PreferencesStore(await SharedPreferences.getInstance()),
      repository,
    );
    final container = ProviderContainer(
      overrides: <Override>[
        localDatabaseProvider.overrideWithValue(database),
        planRepositoryProvider.overrideWithValue(repository),
        planUpdatesProvider.overrideWith((ref) => updates.stream),
        activeAccountScopeKeyProvider.overrideWithValue(accountScopeKey(scope)),
        appPreferencesProvider.overrideWith((ref) => preferences),
      ],
    );
    addTearDown(container.dispose);
    final states = <AsyncValue<DailyPlan>>[];
    container.listen(planProvider, (_, next) => states.add(next));
    await pumpEventQueue();
    final controller = container.read(planProvider.notifier);
    expect(container.read(planProvider).value?.achieved, 1);

    await preferences.setTheme(ThemeMode.dark);
    await pumpEventQueue();
    expect(container.read(planProvider.notifier), same(controller));

    remote.achieved = 3;
    updates.add(1);
    await pumpEventQueue();
    expect(container.read(planProvider.notifier), same(controller));
    expect(container.read(planProvider).value?.achieved, 3);
    expect(states.where((state) => !state.hasValue), isEmpty);
  });
}

class _FakeLocalDatabase implements LocalDatabase {
  _FakeLocalDatabase([Map<String, Map<String, Object?>>? values])
    : states = values ?? <String, Map<String, Object?>>{};

  final Map<String, Map<String, Object?>> states;
  CachedValue? cached;

  @override
  final AccountScope accountScope = AccountScope.forTesting('test-owner');

  @override
  Future<AccountScopeSnapshot> captureAccount() => accountScope.capture();

  @override
  void ensureCurrent(AccountScopeSnapshot scope) =>
      accountScope.ensureCurrent(scope);

  @override
  Future<Map<String, Object?>?> readState(
    String key, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (accountScope != null) ensureCurrent(accountScope);
    return states[key];
  }

  @override
  Future<void> writeState(
    String key,
    Map<String, Object?> value, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (accountScope != null) ensureCurrent(accountScope);
    states[key] = value;
  }

  @override
  Future<void> deleteState(
    String key, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (accountScope != null) ensureCurrent(accountScope);
    states.remove(key);
  }

  @override
  Future<CachedValue?> readAccountCache(
    String key, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (accountScope != null) ensureCurrent(accountScope);
    return cached;
  }

  @override
  Future<void> writeAccountCache(
    String key,
    Object? value, {
    String? etag,
    Duration maxAge = const Duration(minutes: 5),
    AccountScopeSnapshot? accountScope,
  }) async {
    if (accountScope != null) ensureCurrent(accountScope);
    final now = DateTime.now().toUtc();
    cached = CachedValue(
      value: value,
      updatedAt: now,
      etag: etag,
      expiresAt: now.add(maxAge),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePlanRemote implements PlanRemoteGateway {
  _FakePlanRemote({
    this.metric = ReadingGoalMetric.pages,
    this.target = 6,
    this.achieved = 0,
  });

  ReadingGoalMetric metric;
  int target;
  int achieved;
  int goalRevision = 1;
  bool hasGoal = true;
  bool offline = false;
  bool goalWritesFail = false;
  String? prayerTimezone;
  String prayerDate = '2026-08-29';
  Completer<void>? writeGate;
  Completer<void>? readGate;
  int reads = 0;
  int checkInCreates = 0;
  String? requestedTimezone;
  Map<String, Object?>? savedGoal;
  Map<String, Object?>? savedManual;
  Map<String, Object?>? savedPrayerPlan;
  Map<String, Object?>? savedPrayerCheckIn;
  Map<String, Object?>? prayerPlan;
  Map<String, Object?>? prayerCheckIn;

  /// The goal's share per prayer, as the server sends it (null: not sent).
  Map<String, Object?>? prayerTargets;
  final List<Map<String, Object?>> automaticPayloads = <Map<String, Object?>>[];

  Future<void> _check(String timezoneName) async {
    requestedTimezone = timezoneName;
    reads++;
    await readGate?.future;
    if (offline) throw StateError('offline');
  }

  @override
  Future<Object?> today(
    String timezoneName, {
    AccountScopeSnapshot? accountScope,
  }) async {
    await _check(timezoneName);
    return <String, Object?>{
      'local_date': '2026-08-29',
      'timezone_name': timezoneName,
      'continue_reading': null,
      'goal': !hasGoal
          ? null
          : <String, Object?>{
              'id': 'goal-1',
              'metric': metric.wireValue,
              'target_amount': '$target.00',
              'revision': goalRevision,
            },
      'progress': <String, Object?>{
        'achieved_amount': '$achieved.00',
        'remaining_amount': '${(target - achieved).clamp(0, target)}.00',
        'is_completed': achieved >= target,
      },
      'streak': const <String, Object?>{'current_count': 3, 'longest_count': 8},
    };
  }

  @override
  Future<Object?> planner(
    String timezoneName, {
    AccountScopeSnapshot? accountScope,
  }) async {
    await _check(timezoneName);
    return <String, Object?>{
      'local_date': '2026-08-29',
      'timezone_name': timezoneName,
      'days': <Object?>[
        <String, Object?>{
          'local_date': '2026-08-29',
          'state': achieved >= target ? 'completed' : 'partial',
          'has_reading': achieved > 0,
          'goal': <String, Object?>{
            'metric': metric.wireValue,
            'target_amount': '$target.00',
            'achieved_amount': '$achieved.00',
          },
          'automatic_active_seconds': 120,
          'automatic_pages': 1,
          'automatic_ayahs': 4,
          'prayer_pages': prayerCheckIn?['pages'] ?? 0,
        },
      ],
    };
  }

  @override
  Future<Object?> sessions({
    int limit = 100,
    AccountScopeSnapshot? accountScope,
  }) async {
    reads++;
    await readGate?.future;
    if (offline) throw StateError('offline');
    return const <String, Object?>{'results': <Object?>[]};
  }

  @override
  Future<Object?> prayerDay(
    String timezoneName, {
    AccountScopeSnapshot? accountScope,
  }) async {
    await _check(timezoneName);
    return <String, Object?>{
      'local_date': prayerDate,
      'timezone_name': prayerTimezone ?? timezoneName,
      'plan': prayerPlan,
      'targets': ?prayerTargets,
      'check_ins': <Object?>[?prayerCheckIn],
    };
  }

  @override
  Future<Object?> updateManualSession(
    String id,
    Map<String, Object?> payload, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (offline) throw StateError('offline');
    return <String, Object?>{'id': id, ...payload};
  }

  @override
  Future<void> deleteManualSession(
    String id,
    int revision,
    DateTime updatedAt, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (offline) throw StateError('offline');
  }

  @override
  Future<Object?> setGoal(
    Map<String, Object?> payload, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (offline || goalWritesFail) throw StateError('offline');
    // Like the server: a write based on a stale revision is refused.
    if (payload['base_revision'] != (hasGoal ? goalRevision : 0)) {
      throw StateError('revision conflict');
    }
    savedGoal = payload;
    metric = ReadingGoalMetric.fromWire(payload['metric']);
    target = (payload['target_amount'] as num).toInt();
    goalRevision = hasGoal ? goalRevision + 1 : 1;
    hasGoal = true;
    achieved = 0;
    return <String, Object?>{'revision': goalRevision};
  }

  @override
  Future<Object?> recordManual(
    Map<String, Object?> payload, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (offline) throw StateError('offline');
    savedManual = payload;
    if (payload['metric'] == metric.wireValue) {
      achieved += (payload['amount'] as num).toInt();
    }
    return <String, Object?>{'id': payload['id']};
  }

  @override
  Future<Object?> recordAutomatic(
    Map<String, Object?> payload, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (offline) throw StateError('offline');
    automaticPayloads.add(payload);
    return <String, Object?>{'id': payload['id']};
  }

  @override
  Future<Object?> setPrayerPlan(
    Map<String, Object?> payload, {
    AccountScopeSnapshot? accountScope,
  }) async {
    savedPrayerPlan = payload;
    prayerPlan = <String, Object?>{
      'id': 'prayer-plan-1',
      'pages_per_prayer': payload['pages_per_prayer'],
      'revision': 1,
    };
    return prayerPlan;
  }

  @override
  Future<Object?> createPrayerCheckIn(
    Map<String, Object?> payload, {
    AccountScopeSnapshot? accountScope,
  }) async {
    await writeGate?.future;
    checkInCreates++;
    if (prayerTimezone != null && payload['timezone_name'] != prayerTimezone) {
      throw StateError('Timezone must match the active prayer reading plan.');
    }
    savedPrayerCheckIn = payload;
    prayerCheckIn = <String, Object?>{
      'id': payload['id'],
      'prayer': payload['prayer'],
      'pages': payload['pages'] ?? 0,
      'metric': payload['metric'] ?? 'pages',
      'amount': '${payload['amount'] ?? payload['pages']}',
      'local_date': payload['local_date'],
      'revision': 1,
    };
    achieved += ((payload['amount'] ?? payload['pages']) as num).toInt();
    return prayerCheckIn;
  }

  @override
  Future<Object?> updatePrayerCheckIn(
    String id,
    Map<String, Object?> payload, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (payload['base_revision'] != prayerCheckIn?['revision']) {
      throw StateError('Prayer check-in revision conflict');
    }
    prayerCheckIn = <String, Object?>{
      'id': id,
      'prayer': prayerCheckIn?['prayer'],
      'pages': payload['pages'] ?? 0,
      'metric': payload['metric'] ?? 'pages',
      'amount': '${payload['amount'] ?? payload['pages']}',
      'revision': (payload['base_revision'] as int) + 1,
    };
    return prayerCheckIn;
  }

  @override
  Future<void> deletePrayerCheckIn(
    String id,
    int revision,
    DateTime updatedAt, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (revision != prayerCheckIn?['revision']) {
      throw StateError('Prayer check-in revision conflict');
    }
    prayerCheckIn = null;
  }
}

class _IdleAudio extends StateNotifier<IqroAudioState>
    implements AudioController {
  _IdleAudio() : super(const IqroAudioState());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
