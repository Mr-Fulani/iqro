import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/prayer/prayer_repository.dart';
import '../../features/reminders/reminder_models.dart';
import '../auth/account_scope.dart';
import '../storage/local_database.dart';
import 'reminder_sounds.dart';

class ReminderSchedulingResult {
  const ReminderSchedulingResult({
    required this.permission,
    required this.exact,
    required this.scheduled,
    this.nextOccasions,
  });

  final ReminderPermission permission;
  final bool exact;
  final int scheduled;

  /// When each occasion sounds next, of the notifications the system holds
  /// after this plan (see [nextPendingOccasions]); null when it did not say.
  final Map<ReminderOccasion, DateTime>? nextOccasions;
}

class _PlannedReminderNotification {
  const _PlannedReminderNotification({
    required this.id,
    required this.rule,
    required this.scheduledDate,
    this.matchDateTimeComponents,
    this.endsPlan = false,
    this.readingPages,
  });

  final int id;
  final ReminderRule rule;
  final tz.TZDateTime scheduledDate;
  final DateTimeComponents? matchDateTimeComponents;

  /// The pages to read after this prayer, from the after-prayer plan.
  final int? readingPages;

  /// The note that the prayer reminders run out unless the app is opened.
  final bool endsPlan;
}

class _ManagedNotificationPlan {
  const _ManagedNotificationPlan({
    required this.ids,
    required this.ownerId,
    required this.generation,
    required this.inProgress,
  });

  factory _ManagedNotificationPlan.fromState(Map<String, Object?> state) {
    final owner = state['owner_id']?.toString().trim();
    final rawGeneration = (state['generation'] as num?)?.toInt() ?? 0;
    return _ManagedNotificationPlan(
      ids: ((state['ids'] as List?) ?? const <Object?>[])
          .whereType<num>()
          .map((item) => item.toInt())
          .where((id) => id >= 0 && id <= 0x7fffffff)
          .toSet(),
      ownerId: owner == null || owner.isEmpty ? null : owner,
      generation: rawGeneration < 0 ? 0 : rawGeneration,
      inProgress: state['in_progress'] == true,
    );
  }

  final Set<int> ids;
  final String? ownerId;
  final int generation;
  final bool inProgress;
}

class _ValidatedNotificationRoute {
  const _ValidatedNotificationRoute({required this.route, required this.scope});

  final String route;
  final AccountScopeSnapshot scope;
}

class NotificationGateway {
  NotificationGateway({
    required LocalDatabase database,
    FlutterLocalNotificationsPlugin? plugin,
    Future<void> Function()? initializeForTesting,
    String? launchPayloadForTesting,
    Future<void> Function(int id)? cancelForTesting,
    ReminderAdhan Function()? adhan,
  }) : _database = database,
       _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _initializeForTesting = initializeForTesting,
       _launchPayloadForTesting = launchPayloadForTesting,
       _cancelForTesting = cancelForTesting,
       _adhan = adhan ?? (() => ReminderAdhan.none);

  final LocalDatabase _database;
  final FlutterLocalNotificationsPlugin _plugin;
  final Future<void> Function()? _initializeForTesting;

  /// With [_initializeForTesting]: the notification that opened the app.
  final String? _launchPayloadForTesting;
  final Future<void> Function(int id)? _cancelForTesting;
  final ReminderAdhan Function() _adhan;
  final StreamController<String> _routeController =
      StreamController<String>.broadcast(sync: true);
  String? _initialRoute;
  AccountScopeSnapshot? _initialRouteScope;
  var _initialRouteTaken = false;
  static const _managedIdsStateKey = 'managed_notification_ids_v1';
  Future<void> _operationTail = Future<void>.value();

  Stream<String> get routeRequests => _routeController.stream;

  /// The route of the notification that opened the app. When the app asks
  /// before [initialize] has read it, the route arrives on [routeRequests].
  String? takeInitialRoute() {
    _initialRouteTaken = true;
    final value = _initialRoute;
    final scope = _initialRouteScope;
    _initialRoute = null;
    _initialRouteScope = null;
    return value != null &&
            scope != null &&
            _database.accountScope.isCurrent(scope)
        ? value
        : null;
  }

  /// The app opens without waiting for the returned future: scheduling and
  /// cancelling queue behind it.
  Future<void> initialize() {
    // Synchronous: prayer times and widgets use the zone database from the
    // first frame. The full database: phones and the city search name many
    // places by IANA links (Asia/Kuwait, Asia/Kuala_Lumpur, Europe/Amsterdam),
    // and the default one leaves the links out.
    tz_data.initializeTimeZones();
    return _serialize(_initialize);
  }

  Future<void> _initialize() async {
    try {
      final zone = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(zone));
    } on Object {
      tz.setLocalLocation(tz.UTC);
    }
    String? launchPayload;
    int? launchNotificationId;
    final initializeOverride = _initializeForTesting;
    if (initializeOverride != null) {
      await initializeOverride();
      launchPayload = _launchPayloadForTesting;
    } else {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('iqro_status_icon'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          unawaited(
            _acceptNotificationPayload(
              response.payload,
              notificationId: response.id,
              initial: false,
            ),
          );
        },
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        launchPayload = launch?.notificationResponse?.payload;
        launchNotificationId = launch?.notificationResponse?.id;
      }
    }
    final currentScope = _database.accountScope.current;
    final managedPlan = await _managedPlan();
    if (managedPlan != null) {
      if (managedPlan.inProgress ||
          (managedPlan.ids.isNotEmpty &&
              managedPlan.ownerId != currentScope?.userId)) {
        // A process can stop after an auth handoff but before the foreground
        // controller cancels the former owner's OS notifications. The owner
        // stamp makes cold-start cleanup deterministic.
        final failed = await _cancelIds(managedPlan.ids);
        await _writeManagedPlan(
          failed,
          ownerId: failed.isEmpty ? null : managedPlan.ownerId,
          generation: managedPlan.generation + 1,
          inProgress: failed.isNotEmpty,
        );
      }
    } else if (currentScope != null) {
      try {
        final legacyPlan = await _database.readState(
          'reminder_notification_plan',
          accountScope: currentScope,
        );
        final ids = (legacyPlan?['ids'] as List?)?.whereType<num>().toList();
        if (ids != null && ids.isNotEmpty) {
          await _writeManagedPlan(
            ids.map((item) => item.toInt()).toSet(),
            ownerId: currentScope.userId,
            generation: 1,
            inProgress: false,
          );
        }
      } on Object {
        // Legacy adoption is best effort and must not make offline startup fail.
      }
    }
    if (launchPayload != null) {
      await _acceptNotificationPayload(
        launchPayload,
        notificationId: launchNotificationId,
        // The app may already be open and have asked for the route.
        initial: !_initialRouteTaken,
      );
    }
  }

  Future<ReminderPermission> permissionStatus() async {
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await android?.areNotificationsEnabled();
      return enabled == true
          ? ReminderPermission.granted
          : ReminderPermission.denied;
    }
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final options = await ios?.checkPermissions();
      return options?.isEnabled == true
          ? ReminderPermission.granted
          : ReminderPermission.denied;
    }
    return ReminderPermission.denied;
  }

  /// Onboarding passes [exactAlarms] false: it explains the alarm setting on
  /// its own step before sending the user there.
  Future<ReminderPermission> requestPermission({
    bool exactAlarms = true,
  }) async {
    bool? granted;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      granted = await android?.requestNotificationsPermission();
      if (exactAlarms &&
          granted == true &&
          await android?.canScheduleExactNotifications() != true) {
        await android?.requestExactAlarmsPermission();
      }
    } else if (Platform.isIOS) {
      granted = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
    return granted == true
        ? ReminderPermission.granted
        : ReminderPermission.denied;
  }

  /// Android 12+ may withhold exact alarms; other platforms always deliver
  /// on time.
  Future<bool> canScheduleExactReminders() async {
    if (!Platform.isAndroid) return true;
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.canScheduleExactNotifications() ??
        true;
  }

  /// Opens the system "Alarms & reminders" page and reports the result after
  /// the user comes back.
  Future<bool> requestExactReminders() async {
    if (!Platform.isAndroid) return true;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();
    return canScheduleExactReminders();
  }

  Future<ReminderSchedulingResult> reschedule({
    required List<ReminderRule> rules,
    required PrayerRepository prayerRepository,
    required String locale,
    required AccountScopeSnapshot accountScope,
    Map<String, int>? afterPrayerPages,
  }) => _serialize(
    () => _reschedule(
      rules: rules,
      prayerRepository: prayerRepository,
      locale: locale,
      accountScope: accountScope,
      afterPrayerPages: afterPrayerPages,
    ),
  );

  Future<ReminderSchedulingResult> _reschedule({
    required List<ReminderRule> rules,
    required PrayerRepository prayerRepository,
    required String locale,
    required AccountScopeSnapshot accountScope,
    Map<String, int>? afterPrayerPages,
  }) async {
    final scope = accountScope;
    _database.ensureCurrent(scope);
    final permission = await permissionStatus();
    _database.ensureCurrent(scope);
    if (permission != ReminderPermission.granted) {
      await _cancelManagedNotifications(accountScope: scope);
      return ReminderSchedulingResult(
        permission: permission,
        exact: false,
        scheduled: 0,
      );
    }

    var exact = true;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      exact = await android?.canScheduleExactNotifications() ?? false;
    }
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final copy = ReminderNotificationCopy.forLocale(locale);
    final selectedAdhan = _adhan();
    final candidates = <_PlannedReminderNotification>[];

    for (final rule in rules.where(
      (item) =>
          item.active &&
          item.isEnabled &&
          !reminderFollowsPrayerTimes(item.type),
    )) {
      final location = _locationFor(rule);
      // iOS keeps 64 pending requests at most: a rule for every day takes
      // one daily request there instead of seven weekly ones.
      if (Platform.isIOS && reminderRunsEveryDay(rule.weekdaysMask)) {
        final time = rule.schedule.timeParts;
        candidates.add(
          _PlannedReminderNotification(
            id: reminderNotificationId(rule.id, 'daily'),
            rule: rule,
            scheduledDate: nextDailyOccurrence(
              location: location,
              hour: time.hour,
              minute: time.minute,
            ),
            matchDateTimeComponents: DateTimeComponents.time,
          ),
        );
        continue;
      }
      for (var weekday = 1; weekday <= 7; weekday++) {
        if (!reminderRunsOnWeekday(rule.weekdaysMask, weekday)) continue;
        final id = reminderNotificationId(rule.id, 'weekday:$weekday');
        final time = rule.schedule.timeParts;
        candidates.add(
          _PlannedReminderNotification(
            id: id,
            rule: rule,
            scheduledDate: nextWeeklyOccurrence(
              location: location,
              weekday: weekday,
              hour: time.hour,
              minute: time.minute,
            ),
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          ),
        );
      }
    }

    final prayerRules = rules
        .where(
          (item) =>
              item.active && item.isEnabled && item.type == ReminderType.prayer,
        )
        .toList(growable: false);
    final occasionRules = rules
        .where(
          (item) =>
              item.active &&
              item.isEnabled &&
              item.type == ReminderType.occasion &&
              item.schedule.occasion != null,
        )
        .toList(growable: false);
    final anchored = prayerRules.isNotEmpty || occasionRules.isNotEmpty;
    if (anchored) {
      final schedules = await prayerRepository.calculateHorizon(
        days: prayerSchedulingHorizonDays,
        accountScope: scope,
      );
      _database.ensureCurrent(scope);
      for (final rule in prayerRules) {
        for (final schedule in schedules) {
          if (!reminderRunsOnWeekday(
            rule.weekdaysMask,
            schedule.date.weekday,
          )) {
            continue;
          }
          final prayerEvent = rule.schedule.prayerEvent ?? 'fajr';
          final prayerTime = schedule.times[prayerEvent];
          if (prayerTime == null) continue;
          final location = _safeLocation(schedule.timezone);
          final utcInstant = schedule.timesUtc[prayerEvent];
          final scheduledDate =
              (utcInstant == null
                      ? tz.TZDateTime(
                          location,
                          prayerTime.year,
                          prayerTime.month,
                          prayerTime.day,
                          prayerTime.hour,
                          prayerTime.minute,
                        )
                      : tz.TZDateTime.from(utcInstant, location))
                  .add(Duration(minutes: rule.schedule.prayerOffsetMinutes));
          if (!scheduledDate.isAfter(tz.TZDateTime.now(location))) continue;
          final occurrence =
              '${schedule.date.year}-${schedule.date.month}-${schedule.date.day}:$prayerEvent';
          final id = reminderNotificationId(rule.id, occurrence);
          final pages = afterPrayerPages?[prayerEvent] ?? 0;
          candidates.add(
            _PlannedReminderNotification(
              id: id,
              rule: rule,
              scheduledDate: scheduledDate,
              // Only the call at the prayer time names the reading after it.
              readingPages: rule.schedule.prayerOffsetMinutes == 0 && pages > 0
                  ? pages
                  : null,
            ),
          );
        }
      }
      for (final rule in occasionRules) {
        final occasion = rule.schedule.occasion!;
        for (final schedule in schedules) {
          final location = _safeLocation(schedule.timezone);
          final now = tz.TZDateTime.now(location);
          for (final instant in occasionInstants(
            occasion,
            date: schedule.date,
            timesUtc: schedule.timesUtc,
          )) {
            final scheduledDate = tz.TZDateTime.from(instant, location);
            if (!scheduledDate.isAfter(now)) continue;
            candidates.add(
              _PlannedReminderNotification(
                id: reminderNotificationId(
                  rule.id,
                  '${occasion.value}:${instant.toUtc().toIso8601String()}',
                ),
                rule: rule,
                scheduledDate: scheduledDate,
              ),
            );
          }
        }
      }
    }

    candidates.sort(
      (left, right) =>
          left.scheduledDate.toUtc().compareTo(right.scheduledDate.toUtc()),
    );
    final selected = <_PlannedReminderNotification>[
      ...limitPendingNotificationPlan(
        candidates,
        isIOS: Platform.isIOS,
        repeats: (item) => item.matchDateTimeComponents != null,
        reserved: anchored ? 1 : 0,
      ),
    ];
    // Prayer notifications are planned ahead only so far, and the plan is
    // renewed when the app opens: without it they would stop unnoticed.
    final lastPrayer = selected
        .where((item) => reminderFollowsPrayerTimes(item.rule.type))
        .lastOrNull;
    if (lastPrayer != null) {
      final location = lastPrayer.scheduledDate.location;
      selected.add(
        _PlannedReminderNotification(
          id: prayerPlanEndNotificationId,
          rule: lastPrayer.rule,
          scheduledDate: prayerPlanEndNoticeTime(
            lastPrayer.scheduledDate,
            now: tz.TZDateTime.now(location),
            planned: selected.map((item) => item.scheduledDate),
          ),
          endsPlan: true,
        ),
      );
    }
    final vibrationSound =
        Platform.isIOS &&
            selected.any((item) => item.rule.signal == ReminderSignal.vibration)
        ? await installReminderVibrationSound()
        : null;
    final salawatSound =
        Platform.isIOS &&
            selected.any(
              (item) =>
                  item.rule.schedule.occasion == ReminderOccasion.fridaySalawat,
            )
        ? await installReminderSound(salawatReminderSound)
        : null;
    _database.ensureCurrent(scope);
    final plannedIds = selected.map((item) => item.id).toSet();
    final previousPlan =
        await _managedPlan() ??
        const _ManagedNotificationPlan(
          ids: <int>{},
          ownerId: null,
          generation: 0,
          inProgress: false,
        );
    _database.ensureCurrent(scope);
    final previous = previousPlan.ids;
    final generation = previousPlan.generation + 1;
    // Record every ID that may exist before mutating the OS schedule. If the
    // process stops mid-plan, the next cancellation still knows all IDs.
    await _writeManagedPlan(
      <int>{...previous, ...plannedIds},
      ownerId: scope.userId,
      generation: generation,
      inProgress: true,
    );
    _database.ensureCurrent(scope);
    final failedStaleIds = <int>{};
    for (final staleId in previous.difference(plannedIds)) {
      _database.ensureCurrent(scope);
      failedStaleIds.addAll(
        await _cancelIds(<int>{staleId}, accountScope: scope),
      );
    }
    for (final item in selected) {
      _database.ensureCurrent(scope);
      if (item.endsPlan) {
        // Rescheduling keeps a delivered note on screen; cancelling also
        // takes it from the lock screen and the notification list.
        await _cancelIds(<int>{item.id}, accountScope: scope);
        _database.ensureCurrent(scope);
      }
      await _plugin.zonedSchedule(
        id: item.id,
        title: item.endsPlan ? copy.planEndTitle : copy.titleFor(item.rule),
        body: item.endsPlan
            ? copy.planEndBody
            : copy.bodyFor(item.rule, readingPages: item.readingPages),
        scheduledDate: item.scheduledDate,
        // The note rings, vibrates or stays silent as the prayers do, never
        // with the adhan and never Time Sensitive.
        notificationDetails:
            !item.endsPlan &&
                item.rule.schedule.occasion == ReminderOccasion.fridaySalawat
            ? salawatNotificationDetails(sound: salawatSound)
            : reminderNotificationDetails(
                item.rule.signal,
                item.endsPlan
                    ? ReminderAdhan.none
                    : item.rule.adhanFor(selectedAdhan),
                vibrationSound: vibrationSound,
                timeSensitive: !item.endsPlan && isPrayerCall(item.rule),
              ),
        androidScheduleMode: mode,
        matchDateTimeComponents: item.matchDateTimeComponents,
        payload: _payloadFor(
          item.rule,
          ownerId: scope.userId,
          generation: generation,
          route: item.readingPages != null ? '/after-prayer' : null,
        ),
      );
    }
    _database.ensureCurrent(scope);
    final incompleteIds = <int>{...plannedIds, ...failedStaleIds};
    await _writeManagedPlan(
      incompleteIds,
      ownerId: scope.userId,
      generation: generation,
      inProgress: failedStaleIds.isNotEmpty,
    );
    _database.ensureCurrent(scope);
    await _database.writeState('reminder_notification_plan', <String, Object?>{
      'ids': plannedIds.toList(growable: false),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'prayer_horizon_days': anchored ? prayerSchedulingHorizonDays : 0,
      'candidate_count': candidates.length,
      'capacity_limit': Platform.isIOS ? iosPendingNotificationLimit : null,
      'timezone': tz.local.name,
    }, accountScope: scope);
    Map<ReminderOccasion, DateTime>? nextOccasions;
    try {
      final pending = await _plugin.pendingNotificationRequests();
      nextOccasions = nextPendingOccasions(
        <({int id, ReminderOccasion occasion, DateTime time})>[
          for (final item in selected)
            if (!item.endsPlan && item.rule.schedule.occasion != null)
              (
                id: item.id,
                occasion: item.rule.schedule.occasion!,
                time: item.scheduledDate,
              ),
        ],
        pendingIds: pending.map((request) => request.id).toSet(),
      );
    } on Object {
      // The screen then shows no time rather than a guessed one.
    }
    return ReminderSchedulingResult(
      permission: permission,
      exact: exact,
      scheduled: plannedIds.length,
      nextOccasions: nextOccasions,
    );
  }

  Future<void> cancelAllManaged() => _serialize(_cancelManagedNotifications);

  Future<void> _cancelManagedNotifications({
    AccountScopeSnapshot? accountScope,
  }) async {
    if (accountScope != null) _database.ensureCurrent(accountScope);
    final plan = await _managedPlan();
    if (accountScope != null) _database.ensureCurrent(accountScope);
    final generation = (plan?.generation ?? 0) + 1;
    if (plan != null && plan.ids.isNotEmpty) {
      // Cancellation is also a two-phase OS mutation. A crash between IDs
      // must leave a recoverable union rather than a falsely completed plan.
      await _writeManagedPlan(
        plan.ids,
        ownerId: plan.ownerId,
        generation: generation,
        inProgress: true,
      );
      if (accountScope != null) _database.ensureCurrent(accountScope);
    }
    final failed = await _cancelIds(
      plan?.ids ?? const <int>{},
      accountScope: accountScope,
    );
    if (accountScope != null) _database.ensureCurrent(accountScope);
    await _writeManagedPlan(
      failed,
      ownerId: failed.isEmpty ? null : plan?.ownerId,
      generation: generation,
      inProgress: failed.isNotEmpty,
    );
    if (accountScope != null) _database.ensureCurrent(accountScope);
  }

  Future<Set<int>> _cancelIds(
    Set<int> ids, {
    AccountScopeSnapshot? accountScope,
  }) async {
    final failed = <int>{};
    for (final id in ids) {
      if (accountScope != null) _database.ensureCurrent(accountScope);
      try {
        final cancelOverride = _cancelForTesting;
        if (cancelOverride == null) {
          await _plugin.cancel(id: id);
        } else {
          await cancelOverride(id);
        }
      } on Object {
        failed.add(id);
      }
    }
    return failed;
  }

  Future<_ManagedNotificationPlan?> _managedPlan() async {
    final state = await _database.readDeviceState(_managedIdsStateKey);
    return state == null ? null : _ManagedNotificationPlan.fromState(state);
  }

  Future<void> _writeManagedPlan(
    Set<int> ids, {
    required String? ownerId,
    required int generation,
    required bool inProgress,
  }) => _database.writeDeviceState(_managedIdsStateKey, <String, Object?>{
    'ids': ids.toList(growable: false),
    'owner_id': ownerId,
    'generation': generation,
    'in_progress': inProgress,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  });

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _operationTail.then((_) => operation());
    _operationTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  tz.Location _locationFor(ReminderRule rule) =>
      rule.timezoneMode == ReminderTimezoneMode.fixed &&
          rule.timezoneName != null
      ? _safeLocation(rule.timezoneName!)
      : tz.local;

  tz.Location _safeLocation(String value) {
    try {
      return tz.getLocation(value);
    } on Object {
      return tz.local;
    }
  }

  String _routeFor(ReminderRule rule) => switch (rule.type) {
    ReminderType.prayer => '/prayer',
    ReminderType.quranReading => '/app?tab=1',
    ReminderType.quranReview =>
      '/reader/${rule.reviewTarget?.start.surah ?? 1}?ayah=${rule.reviewTarget?.start.ayah ?? 1}',
    ReminderType.occasion => switch (rule.schedule.occasion) {
      ReminderOccasion.fridayKahf => '/reader/18?ayah=1',
      _ => '/dua',
    },
  };

  String _payloadFor(
    ReminderRule rule, {
    required String ownerId,
    required int generation,
    String? route,
  }) => jsonEncode(<String, Object?>{
    'version': 1,
    'owner_id': ownerId,
    'generation': generation,
    'route': route ?? _routeFor(rule),
  });

  @visibleForTesting
  Future<void> acceptNotificationPayloadForTesting(
    String? payload, {
    int? notificationId,
    bool initial = false,
  }) => _acceptNotificationPayload(
    payload,
    notificationId: notificationId,
    initial: initial,
  );

  Future<void> _acceptNotificationPayload(
    String? payload, {
    required int? notificationId,
    required bool initial,
  }) async {
    final validated = await _validatedRoute(
      payload,
      notificationId: notificationId,
    );
    if (validated == null) return;
    try {
      _database.ensureCurrent(validated.scope);
    } on AccountScopeChanged {
      return;
    }
    if (initial) {
      _initialRoute = validated.route;
      _initialRouteScope = validated.scope;
    } else {
      _routeController.add(validated.route);
    }
  }

  Future<_ValidatedNotificationRoute?> _validatedRoute(
    String? payload, {
    required int? notificationId,
  }) async {
    if (payload == null) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map || decoded['version'] != 1) return null;
      final ownerId = decoded['owner_id']?.toString();
      final generation = (decoded['generation'] as num?)?.toInt();
      final route = decoded['route']?.toString();
      if (ownerId == null ||
          ownerId.isEmpty ||
          generation == null ||
          generation < 1 ||
          route == null ||
          !route.startsWith('/') ||
          route.startsWith('//')) {
        return null;
      }
      final scope = _database.accountScope.current;
      if (scope == null || scope.userId != ownerId) return null;
      final plan = await _managedPlan();
      _database.ensureCurrent(scope);
      if (plan == null ||
          plan.inProgress ||
          plan.ownerId != ownerId ||
          plan.generation != generation ||
          (notificationId != null && !plan.ids.contains(notificationId))) {
        return null;
      }
      return _ValidatedNotificationRoute(route: route, scope: scope);
    } on Object {
      return null;
    }
  }
}

/// The reminder that calls to the prayer at its time with a sound: the
/// adhan of Makkah or Madinah or the standard sound. Reminders before the
/// prayer, vibrating or silent ones and Quran reminders are not.
bool isPrayerCall(ReminderRule rule) =>
    rule.type == ReminderType.prayer &&
    rule.signal == ReminderSignal.sound &&
    rule.schedule.prayerOffsetMinutes == 0;

/// Reminders planned from the day's prayer times, renewed with them.
bool reminderFollowsPrayerTimes(ReminderType type) =>
    type == ReminderType.prayer || type == ReminderType.occasion;

/// When an [occasion] sounds on [date], from that day's prayer times; none
/// on other days. The same rule as the site's (`occasion_instants`).
List<DateTime> occasionInstants(
  ReminderOccasion occasion, {
  required DateTime date,
  required Map<String, DateTime> timesUtc,
}) {
  if (date.weekday != DateTime.friday) return const <DateTime>[];
  const hour = Duration(hours: 1);
  final fajr = timesUtc['fajr'];
  final sunrise = timesUtc['sunrise'];
  final maghrib = timesUtc['maghrib'];
  switch (occasion) {
    case ReminderOccasion.fridayKahf:
      return sunrise == null
          ? const <DateTime>[]
          : <DateTime>[sunrise.add(hour)];
    case ReminderOccasion.fridayLastHour:
      return maghrib == null
          ? const <DateTime>[]
          : <DateTime>[maghrib.subtract(hour)];
    case ReminderOccasion.fridaySalawat:
      if (fajr == null || maghrib == null) return const <DateTime>[];
      // Every hour after Fajr, the last one before Maghrib.
      return <DateTime>[
        for (
          var instant = fajr.add(hour);
          instant.isBefore(maghrib);
          instant = instant.add(hour)
        )
          instant,
      ];
  }
}

/// The earliest of the [planned] times of each occasion that the system
/// really holds: its notification is among [pendingIds]. The notifications
/// screen shows it, so that a reminder which is on but was not planned, or
/// which the system dropped, can be seen before its day.
Map<ReminderOccasion, DateTime> nextPendingOccasions(
  Iterable<({int id, ReminderOccasion occasion, DateTime time})> planned, {
  required Set<int> pendingIds,
}) {
  final next = <ReminderOccasion, DateTime>{};
  for (final item in planned) {
    if (!pendingIds.contains(item.id)) continue;
    final known = next[item.occasion];
    if (known == null || item.time.isBefore(known)) {
      next[item.occasion] = item.time;
    }
  }
  return next;
}

/// The hourly Friday salawat: a short recording and a short vibration, on
/// a channel of its own (Android fixes a channel's sound). [sound] is the
/// recording installed for iOS (see [installReminderSound]).
@visibleForTesting
NotificationDetails salawatNotificationDetails({String? sound}) =>
    NotificationDetails(
      android: AndroidNotificationDetails(
        'iqro_reminders_salawat',
        'IQRO Friday salawat',
        channelDescription: 'A short salawat every hour on Friday',
        icon: 'iqro_status_icon',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('salawat_short'),
        enableVibration: true,
        vibrationPattern: Int64List.fromList(<int>[0, 250]),
        visibility: NotificationVisibility.public,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: sound,
      ),
    );

/// How a reminder sounds. [vibrationSound] is the silent sound a vibrating
/// reminder needs on iOS (see [reminderVibrationSound]); without it that
/// reminder is silent there. A [timeSensitive] one comes through a Focus,
/// such as Sleep for Fajr, on iOS 15 and later; without the app's Time
/// Sensitive entitlement iOS delivers it as an ordinary one.
@visibleForTesting
NotificationDetails reminderNotificationDetails(
  ReminderSignal signal,
  ReminderAdhan adhan, {
  String? vibrationSound,
  bool timeSensitive = false,
}) {
  final silent = signal == ReminderSignal.silent;
  final vibrate = signal != ReminderSignal.silent;
  final sound = signal == ReminderSignal.sound;
  final called = adhan != ReminderAdhan.none;
  final iosVibration = signal == ReminderSignal.vibration
      ? vibrationSound
      : null;
  return NotificationDetails(
    android: AndroidNotificationDetails(
      // Android fixes a channel's sound when it is created, so each adhan
      // needs a channel of its own.
      called
          ? 'iqro_reminders_adhan_${adhan.name}'
          : 'iqro_reminders_${signal.name}',
      switch ((signal, adhan)) {
        (_, ReminderAdhan.makkah) => 'IQRO adhan of Makkah',
        (_, ReminderAdhan.madinah) => 'IQRO adhan of Madinah',
        (ReminderSignal.sound, _) => 'IQRO reminders with sound',
        (ReminderSignal.vibration, _) => 'IQRO vibrating reminders',
        (ReminderSignal.silent, _) => 'IQRO silent reminders',
      },
      channelDescription: 'Prayer and Quran reminders',
      icon: 'iqro_status_icon',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      playSound: sound,
      sound: called
          ? RawResourceAndroidNotificationSound('adhan_${adhan.name}')
          : null,
      enableVibration: vibrate,
      silent: silent,
      visibility: NotificationVisibility.public,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: sound || iosVibration != null,
      sound: called ? 'adhan_${adhan.name}.caf' : iosVibration,
      interruptionLevel: timeSensitive ? InterruptionLevel.timeSensitive : null,
    ),
  );
}

const iosPendingNotificationLimit = 64;

/// iOS keeps only the [iosPendingNotificationLimit] nearest pending
/// notifications of an app. A weekly reminder repeats and so takes one place
/// for good: those come first. [reserved] places stay free (for the note that
/// the prayer reminders run out), and the one-off notifications, the prayers,
/// fill the rest in time order: about 12 days of five prayers. Android keeps
/// them all.
List<T> limitPendingNotificationPlan<T>(
  List<T> chronologicallyOrdered, {
  required bool isIOS,
  bool Function(T item)? repeats,
  int reserved = 0,
}) {
  if (!isIOS) return List<T>.unmodifiable(chronologicallyOrdered);
  bool repeating(T item) => repeats?.call(item) ?? false;
  var repeatingRoom = iosPendingNotificationLimit;
  final repeatingCount = chronologicallyOrdered.where(repeating).length;
  var room =
      iosPendingNotificationLimit -
      reserved -
      (repeatingCount < repeatingRoom ? repeatingCount : repeatingRoom);
  final kept = <T>[];
  for (final item in chronologicallyOrdered) {
    if (repeating(item)) {
      if (repeatingRoom > 0) {
        kept.add(item);
        repeatingRoom -= 1;
      }
    } else if (room > 0) {
      kept.add(item);
      room -= 1;
    }
  }
  return List<T>.unmodifiable(kept);
}

/// Days of prayer times the reminders are planned for. On iOS the pending
/// limit ends the plan sooner (see [limitPendingNotificationPlan]).
const prayerSchedulingHorizonDays = 32;

/// The note that the prayer reminders run out.
final prayerPlanEndNotificationId = reminderNotificationId(
  'iqro-prayer-plan',
  'end',
);

/// A day before the last planned prayer notification, so that a day of
/// reminders is still left when the note comes; after the last one when the
/// plan is shorter than that. Never in the ten minutes before one of the
/// [planned] notifications nor the two after it: Android plays one sound at
/// a time, and in Doze Android 6-11 hold an app's next alarm for nine
/// minutes after one, so a note just before an adhan would delay it.
tz.TZDateTime prayerPlanEndNoticeTime(
  tz.TZDateTime lastPrayer, {
  required tz.TZDateTime now,
  Iterable<tz.TZDateTime> planned = const <tz.TZDateTime>[],
}) {
  const step = Duration(minutes: 2);
  bool crowded(tz.TZDateTime notice) => planned.any((time) {
    final ahead = time.difference(notice);
    return ahead > const Duration(minutes: -2) &&
        ahead < const Duration(minutes: 10);
  });
  final dayBefore = lastPrayer.subtract(const Duration(days: 1));
  var notice = dayBefore.isAfter(now) ? dayBefore : lastPrayer.add(step);
  for (var moves = 0; moves < 60 && crowded(notice); moves += 1) {
    notice = notice.add(step);
  }
  return notice;
}

int reminderNotificationId(String ruleId, String occurrence) {
  final bytes = sha256.convert(utf8.encode('$ruleId|$occurrence')).bytes;
  return ((bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3]) &
      0x7fffffff;
}

bool reminderRunsEveryDay(int weekdaysMask) => <int>[
  for (var weekday = 1; weekday <= 7; weekday++) weekday,
].every((weekday) => reminderRunsOnWeekday(weekdaysMask, weekday));

/// The next time of day after now, keeping the wall-clock time across DST.
/// The repeating request takes its hour and minute from this date, so a
/// day on which the time falls in the gap of the spring change is skipped.
tz.TZDateTime nextDailyOccurrence({
  required tz.Location location,
  required int hour,
  required int minute,
  tz.TZDateTime? now,
}) {
  final current = now ?? tz.TZDateTime.now(location);
  tz.TZDateTime on(int day) => tz.TZDateTime(
    location,
    current.year,
    current.month,
    current.day + day,
    hour,
    minute,
  );
  for (var day = 0; day < 3; day += 1) {
    final candidate = on(day);
    if (candidate.isAfter(current) &&
        candidate.hour == hour &&
        candidate.minute == minute) {
      return candidate;
    }
  }
  return on(1);
}

tz.TZDateTime nextWeeklyOccurrence({
  required tz.Location location,
  required int weekday,
  required int hour,
  required int minute,
  tz.TZDateTime? now,
}) {
  final current = now ?? tz.TZDateTime.now(location);
  final delta = (weekday - current.weekday + 7) % 7;
  var candidate = tz.TZDateTime(
    location,
    current.year,
    current.month,
    current.day + delta,
    hour,
    minute,
  );
  if (!candidate.isAfter(current)) {
    candidate = candidate.add(const Duration(days: 7));
  }
  return candidate;
}

class ReminderNotificationCopy {
  const ReminderNotificationCopy(this.locale);

  factory ReminderNotificationCopy.forLocale(String locale) =>
      ReminderNotificationCopy(
        const <String>{'ru', 'ar', 'tr'}.contains(locale) ? locale : 'en',
      );

  final String locale;

  String titleFor(ReminderRule rule) {
    final occasion = rule.schedule.occasion;
    if (rule.type == ReminderType.occasion && occasion != null) {
      return occasionCopy(occasion).title;
    }
    return _typeTitle(rule);
  }

  String _typeTitle(ReminderRule rule) => switch ((locale, rule.type)) {
    ('ru', ReminderType.prayer) => 'Время намаза',
    ('ru', ReminderType.quranReview) => 'Повторение Корана',
    ('ru', _) => 'Время чтения Корана',
    ('ar', ReminderType.prayer) => 'وقت الصلاة',
    ('ar', ReminderType.quranReview) => 'مراجعة القرآن',
    ('ar', _) => 'وقت قراءة القرآن',
    ('tr', ReminderType.prayer) => 'Namaz vakti',
    ('tr', ReminderType.quranReview) => 'Kur’an tekrarı',
    ('tr', _) => 'Kur’an okuma zamanı',
    (_, ReminderType.prayer) => 'Prayer time',
    (_, ReminderType.quranReview) => 'Quran review',
    _ => 'Time to read the Quran',
  };

  /// The words of an occasion, the same as the site's
  /// (services/backend/.../reminders/occasion_copy.py).
  ({String title, String body}) occasionCopy(ReminderOccasion occasion) =>
      switch ((locale, occasion)) {
        ('ru', ReminderOccasion.fridayKahf) => (
          title: 'Сура «Аль-Кахф»',
          body: 'Пятница — время прочитать суру «Аль-Кахф».',
        ),
        ('ru', ReminderOccasion.fridayLastHour) => (
          title: 'Последний час пятницы',
          body: 'До Магриба час — время, когда дуа принимается.',
        ),
        ('ru', ReminderOccasion.fridaySalawat) => (
          title: 'Салават Пророку ﷺ',
          body: 'Аллахумма салли ‘аля Мухаммад.',
        ),
        ('ar', ReminderOccasion.fridayKahf) => (
          title: 'سورة الكهف',
          body: 'إنه يوم الجمعة: وقت قراءة سورة الكهف.',
        ),
        ('ar', ReminderOccasion.fridayLastHour) => (
          title: 'آخر ساعة من الجمعة',
          body: 'ساعة قبل المغرب: وقت ترجى فيه إجابة الدعاء.',
        ),
        ('ar', ReminderOccasion.fridaySalawat) => (
          title: 'الصلاة على النبي ﷺ',
          body: 'اللهم صل على محمد.',
        ),
        ('tr', ReminderOccasion.fridayKahf) => (
          title: 'Kehf Suresi',
          body: "Bugün cuma: Kehf Suresi'ni okuma vakti.",
        ),
        ('tr', ReminderOccasion.fridayLastHour) => (
          title: 'Cumanın son saati',
          body: 'Akşamdan bir saat önce: duaların kabul edildiği vakit.',
        ),
        ('tr', ReminderOccasion.fridaySalawat) => (
          title: 'Peygamberimize ﷺ salavat',
          body: 'Allahümme salli ala Muhammed.',
        ),
        (_, ReminderOccasion.fridayKahf) => (
          title: 'Surah al-Kahf',
          body: 'It is Friday: time to read Surah al-Kahf.',
        ),
        (_, ReminderOccasion.fridayLastHour) => (
          title: 'The last hour of Friday',
          body: 'An hour before Maghrib: a time when du‘a is answered.',
        ),
        (_, ReminderOccasion.fridaySalawat) => (
          title: 'Salawat upon the Prophet ﷺ',
          body: 'Allahumma salli ‘ala Muhammad.',
        ),
      };

  /// [readingPages] adds the reading after the prayer from the plan, in the
  /// words of the site's prayer notification.
  String bodyFor(ReminderRule rule, {int? readingPages}) {
    final occasion = rule.schedule.occasion;
    if (rule.type == ReminderType.occasion && occasion != null) {
      return occasionCopy(occasion).body;
    }
    if (rule.type == ReminderType.prayer) {
      final name = _prayerName(rule.schedule.prayerEvent ?? 'fajr');
      final called = switch (locale) {
        'ru' => 'Наступило время молитвы: $name',
        'ar' => 'حان وقت صلاة $name',
        'tr' => '$name namazının vakti geldi',
        _ => 'It is time for $name prayer',
      };
      if (readingPages == null) return called;
      return switch (locale) {
        'ru' => '$called. После намаза — $readingPages стр. Корана по плану.',
        'ar' => '$called. بعدها اقرأ $readingPages صفحات من القرآن وفق خطتك.',
        'tr' =>
          '$called. Sonrasında planınızdaki $readingPages Kur’an sayfasını okuyun.',
        _ =>
          '$called. Afterwards, read $readingPages Quran pages from your plan.',
      };
    }
    final target = rule.reviewTarget;
    if (target != null) {
      final range =
          '${target.start.surah}:${target.start.ayah}–${target.end.surah}:${target.end.ayah}';
      return switch (locale) {
        'ru' => 'Пора повторить аяты $range',
        'ar' => 'حان وقت مراجعة الآيات $range',
        'tr' => '$range ayetlerini tekrar etme zamanı',
        _ => 'Time to review verses $range',
      };
    }
    return switch (locale) {
      'ru' => 'Небольшое чтение поддержит ежедневную привычку',
      'ar' => 'قراءة قصيرة تحافظ على عادتك اليومية',
      'tr' => 'Kısa bir okuma günlük alışkanlığını korur',
      _ => 'A short reading keeps your daily habit going',
    };
  }

  String get planEndTitle => switch (locale) {
    'ru' => 'Напоминания о намазе заканчиваются',
    'ar' => 'تذكيرات الصلاة على وشك الانتهاء',
    'tr' => 'Namaz hatırlatıcıları bitmek üzere',
    _ => 'Prayer reminders are running out',
  };

  String get planEndBody => switch (locale) {
    'ru' => 'Откройте IQRO, чтобы они приходили дальше.',
    'ar' => 'افتح IQRO لتستمر التذكيرات.',
    'tr' => 'Devam etmeleri için IQRO’yu açın.',
    _ => 'Open IQRO to keep them coming.',
  };

  String _prayerName(String code) {
    const names = <String, Map<String, String>>{
      'ru': <String, String>{
        'fajr': 'Фаджр',
        'dhuhr': 'Зухр',
        'asr': 'Аср',
        'maghrib': 'Магриб',
        'isha': 'Иша',
      },
      'ar': <String, String>{
        'fajr': 'الفجر',
        'dhuhr': 'الظهر',
        'asr': 'العصر',
        'maghrib': 'المغرب',
        'isha': 'العشاء',
      },
      'tr': <String, String>{
        'fajr': 'Sabah',
        'dhuhr': 'Öğle',
        'asr': 'İkindi',
        'maghrib': 'Akşam',
        'isha': 'Yatsı',
      },
      'en': <String, String>{
        'fajr': 'Fajr',
        'dhuhr': 'Dhuhr',
        'asr': 'Asr',
        'maghrib': 'Maghrib',
        'isha': 'Isha',
      },
    };
    return names[locale]?[code] ?? names['en']![code] ?? code;
  }
}
