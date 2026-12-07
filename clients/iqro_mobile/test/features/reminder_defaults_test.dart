import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/network/api_client.dart';
import 'package:iqro_mobile/core/notifications/notification_gateway.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/features/prayer/prayer_repository.dart';
import 'package:iqro_mobile/features/reminders/reminder_controller.dart';
import 'package:iqro_mobile/features/reminders/reminder_models.dart';
import 'package:iqro_mobile/features/reminders/reminder_repository.dart';

// Every notification is on until the reader switches it off. The rules are
// account data: one that exists, on or off, is the reader's own.
void main() {
  const prayers = <String>['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  const occasions = <String>[
    'friday_kahf',
    'friday_last_hour',
    'friday_salawat',
  ];

  test('a new install gets every prayer and every occasion, once', () async {
    final database = _Database();
    final api = _Server();
    final repository = ReminderRepository(api: api, database: database);

    expect(await repository.ensureDefaults(), isTrue);

    expect(api.made, <String>[...prayers, ...occasions]);
    final rules = await repository.localRules();
    expect(rules, hasLength(8));
    expect(rules.every((rule) => rule.isEnabled), isTrue);
    expect(rules.every((rule) => rule.signal == ReminderSignal.sound), isTrue);

    // The reader then switches one off and opens the app again.
    final asr = rules.firstWhere((rule) => rule.schedule.prayerEvent == 'asr');
    await database.upsertReminder(asr.copyWith(isEnabled: false).toLocalJson());
    expect(await repository.ensureDefaults(), isFalse);
    expect(api.made, hasLength(8));
  });

  test('an update with untouched settings keeps the prayers switched on at '
      'the first launch and adds what was never chosen', () async {
    final database = _Database();
    for (final event in prayers) {
      await database.upsertReminder(_prayer(event, enabled: true));
    }
    final api = _Server();
    final repository = ReminderRepository(api: api, database: database);

    expect(await repository.ensureDefaults(), isTrue);

    expect(api.made, occasions);
    final rules = await repository.localRules();
    expect(rules, hasLength(8));
    expect(rules.every((rule) => rule.isEnabled), isTrue);
  });

  test('an update leaves a notification the reader switched off, and one '
      'deleted, as they are', () async {
    final database = _Database();
    await database.upsertReminder(_prayer('dhuhr', enabled: false));
    await database.upsertReminder(
      _occasion(ReminderOccasion.fridaySalawat, enabled: false),
    );
    await database.upsertReminder(
      _occasion(ReminderOccasion.fridayKahf, enabled: true, deleted: true),
    );
    final api = _Server();
    final repository = ReminderRepository(api: api, database: database);

    await repository.ensureDefaults();

    expect(api.made, <String>[
      'fajr',
      'asr',
      'maghrib',
      'isha',
      'friday_last_hour',
    ]);
    final rules = await repository.localRules();
    final dhuhr = rules.where((rule) => rule.schedule.prayerEvent == 'dhuhr');
    expect(dhuhr.single.isEnabled, isFalse);
    expect(
      occasionRule(rules, ReminderOccasion.fridaySalawat)!.isEnabled,
      isFalse,
    );
    expect(occasionRule(rules, ReminderOccasion.fridayKahf), isNull);
  });

  test('a reminder before the prayer counts as that prayer chosen', () {
    final missing = missingDefaultReminders(<Map<String, Object?>>[
      <String, Object?>{
        ..._prayer('fajr', enabled: false),
        'schedule': <String, Object?>{
          'kind': 'prayer',
          'prayer_event': 'fajr',
          'prayer_offset_minutes': -15,
        },
      },
    ]);
    expect(
      missing.map((item) => item.prayerEvent ?? item.occasion!.value),
      <String>['dhuhr', 'asr', 'maghrib', 'isha', ...occasions],
    );
  });

  test('nothing is made without the server: its rules may not be here yet, '
      'and are made at the next opening with it', () async {
    final database = _Database();
    final api = _Server()..offline = true;
    final notifications = _Notifications(database);
    ReminderController open() => ReminderController(
      repository: _Reminders(api, database),
      notifications: notifications,
      prayerRepository: _UnusedPrayerRepository(),
      database: database,
      accountScope: database.accountScope.current,
      locale: () => 'ru',
    );

    final offline = open();
    await pumpEventQueue();
    expect(api.made, isEmpty);
    expect(offline.state.rules, isEmpty);
    offline.dispose();

    api.offline = false;
    var afterPrayer = 0;
    final online = ReminderController(
      repository: _Reminders(api, database),
      notifications: notifications,
      prayerRepository: _UnusedPrayerRepository(),
      database: database,
      accountScope: database.accountScope.current,
      locale: () => 'ru',
      afterPrayerDefault: (scope) async => afterPrayer++,
    );
    addTearDown(online.dispose);
    // The onboarding reloads while the first load is still running.
    await Future.wait(<Future<void>>[online.reload(), online.reload()]);

    expect(api.made, <String>[...prayers, ...occasions]);
    expect(online.state.rules, hasLength(8));
    expect(notifications.planned.last, hasLength(8));
    expect(afterPrayer, greaterThan(0));
  });
}

Map<String, Object?> _prayer(String event, {required bool enabled}) =>
    ReminderRule(
      id: 'prayer-$event',
      type: ReminderType.prayer,
      schedule: ReminderSchedule.prayer(prayerEvent: event),
      weekdaysMask: 127,
      timezoneMode: ReminderTimezoneMode.deviceLocal,
      signal: ReminderSignal.sound,
      isEnabled: enabled,
      revision: 1,
      clientUpdatedAt: DateTime.utc(2026, 11, 1),
    ).toLocalJson();

Map<String, Object?> _occasion(
  ReminderOccasion occasion, {
  required bool enabled,
  bool deleted = false,
}) => ReminderRule(
  id: 'occasion-${occasion.value}',
  type: ReminderType.occasion,
  schedule: ReminderSchedule.occasion(occasion),
  weekdaysMask: 127,
  timezoneMode: ReminderTimezoneMode.deviceLocal,
  signal: ReminderSignal.sound,
  isEnabled: enabled,
  revision: 2,
  clientUpdatedAt: DateTime.utc(2026, 11, 1),
  deletedAt: deleted ? DateTime.utc(2026, 11, 2) : null,
).toLocalJson();

/// The phone's own storage of rules and of device state, in memory.
class _Database implements LocalDatabase {
  @override
  final accountScope = AccountScope.forTesting('reader');

  final reminders = <String, Map<String, Object?>>{};
  final state = <String, Map<String, Object?>>{};

  @override
  Future<AccountScopeSnapshot> captureAccount() async => accountScope.current!;

  @override
  void ensureCurrent(AccountScopeSnapshot scope) {}

  @override
  Future<List<Map<String, Object?>>> readReminders({
    AccountScopeSnapshot? accountScope,
  }) async => reminders.values.toList(growable: false);

  @override
  Future<void> upsertReminder(
    Map<String, Object?> reminder, {
    AccountScopeSnapshot? accountScope,
  }) async => reminders[reminder['id']! as String] = reminder;

  @override
  Future<Map<String, Object?>?> readState(
    String key, {
    AccountScopeSnapshot? accountScope,
  }) async => state[key];

  @override
  Future<void> writeState(
    String key,
    Map<String, Object?> value, {
    AccountScopeSnapshot? accountScope,
  }) async => state[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Saves what it is sent and answers as the server does.
class _Server implements ApiClient {
  final made = <String>[];
  var offline = false;

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    bool public = false,
    AccountScopeSnapshot? accountScope,
  }) async {
    final body = Map<String, Object?>.from(data! as Map);
    final schedule = Map<String, Object?>.from(body['schedule']! as Map);
    made.add((schedule['prayer_event'] ?? schedule['occasion'])! as String);
    return <String, Object?>{...body, 'revision': 1};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The server's list is what the phone holds, or the phone is offline.
class _Reminders extends ReminderRepository {
  _Reminders(this._server, LocalDatabase database)
    : super(api: _server, database: database);

  final _Server _server;

  @override
  Future<({bool offline, List<ReminderRule> rules})> refresh({
    AccountScopeSnapshot? accountScope,
  }) async => (rules: await localRules(), offline: _server.offline);
}

class _Notifications extends NotificationGateway {
  _Notifications(LocalDatabase database) : super(database: database);

  final planned = <List<ReminderRule>>[];

  @override
  Future<ReminderPermission> permissionStatus() async =>
      ReminderPermission.granted;

  @override
  Future<ReminderSchedulingResult> reschedule({
    required List<ReminderRule> rules,
    required PrayerRepository prayerRepository,
    required String locale,
    required AccountScopeSnapshot accountScope,
    Map<String, int>? afterPrayerPages,
  }) async {
    planned.add(rules);
    return ReminderSchedulingResult(
      permission: ReminderPermission.granted,
      exact: true,
      scheduled: rules.length,
    );
  }
}

class _UnusedPrayerRepository implements PrayerRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
