import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/account_scope.dart';
import '../../core/network/api_exception.dart';
import '../../core/notifications/notification_gateway.dart';
import '../../core/storage/local_database.dart';
import '../prayer/prayer_repository.dart';
import 'reminder_models.dart';
import 'reminder_repository.dart';

class ReminderController extends StateNotifier<ReminderState> {
  ReminderController({
    required ReminderRepository repository,
    required NotificationGateway notifications,
    required PrayerRepository prayerRepository,
    required LocalDatabase database,
    required AccountScopeSnapshot? accountScope,
    required String Function() locale,
    Future<Map<String, int>?> Function(AccountScopeSnapshot scope)?
    afterPrayerPages,
    Future<void> Function(AccountScopeSnapshot scope)? afterPrayerDefault,
  }) : _repository = repository,
       _afterPrayerPages = afterPrayerPages,
       _afterPrayerDefault = afterPrayerDefault,
       _notifications = notifications,
       _prayerRepository = prayerRepository,
       _database = database,
       _accountScope = accountScope,
       _locale = locale,
       super(const ReminderState()) {
    // The app renews the plan itself after Home's opening animation
    // (`IqroApp._requestMaintenance`), so the first load does not.
    if (accountScope != null) unawaited(reload(renew: false));
  }

  final ReminderRepository _repository;
  final NotificationGateway _notifications;
  final PrayerRepository _prayerRepository;
  final LocalDatabase _database;
  final AccountScopeSnapshot? _accountScope;
  final String Function() _locale;
  final Future<Map<String, int>?> Function(AccountScopeSnapshot scope)?
  _afterPrayerPages;

  /// Turns the reading after the prayer on for an account that never chose.
  final Future<void> Function(AccountScopeSnapshot scope)? _afterPrayerDefault;

  /// The defaults being made now: two loads at once must not make them twice.
  Future<bool>? _defaults;

  /// Set once the stored rules are in [state]. A plan made before that would
  /// read an empty list and cancel every reminder, so it reads them itself.
  var _localRulesLoaded = false;

  /// What the last plan was made from, null before the first one.
  Set<String>? _plannedRules;

  /// Reads the rules; [renew] also reschedules the OS notifications.
  Future<void> reload({bool renew = true}) async {
    final scope = _accountScope;
    if (scope == null) return;
    try {
      final local = await _repository.localRules(accountScope: scope);
      final permission = await _notifications.permissionStatus();
      _database.ensureCurrent(scope);
      state = state.copyWith(
        rules: local,
        permission: permission,
        loading: local.isEmpty,
        clearError: true,
      );
      _localRulesLoaded = true;
      final result = await _repository.refresh(accountScope: scope);
      _database.ensureCurrent(scope);
      var rules = result.rules;
      // Only with the server's own list in hand: offline, rules it already
      // has would be made a second time.
      if (!result.offline && await (_defaults ??= _makeDefaults(scope))) {
        rules = await _repository.localRules(accountScope: scope);
      }
      _database.ensureCurrent(scope);
      state = state.copyWith(
        rules: rules,
        permission: permission,
        loading: false,
        offline: result.offline,
        clearError: true,
      );
      // The app may have planned from the stored rules while the server was
      // answering. A rule switched on elsewhere shows as on from here, so
      // its notifications are planned now and not at the next opening.
      final planned = _plannedRules;
      final outdated = planned != null && !setEquals(planned, _planKey(rules));
      if (renew || outdated) await replan();
    } on AccountScopeChanged {
      // This controller belongs to the disposed account generation.
    } on Object catch (error) {
      if (_database.accountScope.isCurrent(scope)) {
        state = state.copyWith(loading: false, error: error);
      }
    }
  }

  /// Every notification is on until the reader switches it off. A failure
  /// leaves the rest for the next load.
  Future<bool> _makeDefaults(AccountScopeSnapshot scope) async {
    try {
      final made = await _repository.ensureDefaults(accountScope: scope);
      await _afterPrayerDefault?.call(scope);
      return made;
    } on AccountScopeChanged {
      rethrow;
    } on Object {
      return true;
    } finally {
      _defaults = null;
    }
  }

  /// The OS permission belongs to the device, not to an account: onboarding
  /// on a fresh install asks before the guest account exists.
  Future<ReminderPermission> requestPermission({
    bool exactAlarms = true,
  }) async {
    final scope = _accountScope;
    try {
      final permission = await _notifications.requestPermission(
        exactAlarms: exactAlarms,
      );
      if (scope != null) _database.ensureCurrent(scope);
      if (!mounted) return permission;
      state = state.copyWith(permission: permission, clearError: true);
      if (scope != null && permission == ReminderPermission.granted) {
        await replan();
      }
      return permission;
    } on AccountScopeChanged {
      // The permission sheet may outlive the account-bound controller.
      return _notifications.permissionStatus();
    } on Object catch (error) {
      if (mounted &&
          (scope == null || _database.accountScope.isCurrent(scope))) {
        state = state.copyWith(error: error);
      }
      return state.permission;
    }
  }

  Future<void> replan() async {
    final scope = _requireScope();
    try {
      final rules = _localRulesLoaded
          ? state.rules
          : await _repository.localRules(accountScope: scope);
      _database.ensureCurrent(scope);
      _plannedRules = _planKey(rules);
      Map<String, int>? afterPrayerPages;
      try {
        afterPrayerPages = await _afterPrayerPages?.call(scope);
      } on Object {
        // Without the plan the prayers are still called, without the reading.
        afterPrayerPages = null;
      }
      _database.ensureCurrent(scope);
      final result = await _notifications.reschedule(
        rules: rules,
        prayerRepository: _prayerRepository,
        locale: _locale(),
        accountScope: scope,
        afterPrayerPages: afterPrayerPages,
      );
      _database.ensureCurrent(scope);
      state = state.copyWith(
        permission: result.permission,
        exactScheduling: result.exact,
        nextOccasions: result.nextOccasions,
      );
    } on ApiException catch (error) {
      if (!error.isOffline && _database.accountScope.isCurrent(scope)) {
        state = state.copyWith(error: error);
      }
    } on AccountScopeChanged {
      // A new provider instance owns the active account.
    } on Object catch (error) {
      if (_database.accountScope.isCurrent(scope)) {
        state = state.copyWith(error: error);
      }
    }
  }

  Future<void> create({
    required ReminderType type,
    required ReminderSchedule schedule,
    required int weekdaysMask,
    required ReminderSignal signal,
    required ReminderTimezoneMode timezoneMode,
    String? timezoneName,
    ReminderReviewTarget? reviewTarget,
  }) async {
    await _mutate((scope) async {
      final rule = await _repository.create(
        type: type,
        schedule: schedule,
        weekdaysMask: weekdaysMask,
        signal: signal,
        timezoneMode: timezoneMode,
        timezoneName: timezoneName,
        reviewTarget: reviewTarget,
        accountScope: scope,
      );
      return <ReminderRule>[...state.rules, rule];
    });
  }

  Future<void> update(ReminderRule rule) async {
    await _mutate((scope) async {
      final result = await _repository.update(rule, accountScope: scope);
      return state.rules
          .map((item) => item.id == result.id ? result : item)
          .toList(growable: false);
    });
  }

  Future<void> toggle(ReminderRule rule, bool enabled) =>
      update(rule.copyWith(isEnabled: enabled));

  Future<void> delete(ReminderRule rule) async {
    await _mutate((scope) async {
      await _repository.deleteRule(rule, accountScope: scope);
      return state.rules
          .where((item) => item.id != rule.id)
          .toList(growable: false);
    });
  }

  Future<void> togglePrayer(String event, bool enabled) async {
    final existing = state.rules
        .where(
          (item) =>
              item.type == ReminderType.prayer &&
              item.schedule.prayerEvent == event,
        )
        .firstOrNull;
    if (existing != null) return toggle(existing, enabled);
    if (!enabled) return;
    await create(
      type: ReminderType.prayer,
      schedule: ReminderSchedule.prayer(prayerEvent: event),
      weekdaysMask: 127,
      signal: ReminderSignal.sound,
      timezoneMode: ReminderTimezoneMode.deviceLocal,
    );
  }

  /// One switch per occasion: the first switch on makes its rule.
  Future<void> toggleOccasion(ReminderOccasion occasion, bool enabled) async {
    final existing = occasionRule(state.rules, occasion);
    if (existing != null) return toggle(existing, enabled);
    if (!enabled) return;
    await create(
      type: ReminderType.occasion,
      schedule: ReminderSchedule.occasion(occasion),
      weekdaysMask: 127,
      signal: ReminderSignal.sound,
      timezoneMode: ReminderTimezoneMode.deviceLocal,
    );
  }

  /// Turns the prayer reminders for [events] on and returns once they are
  /// saved; their notifications are planned in the background, once. A plan
  /// reschedules every notification (on Android 32 days of every prayer):
  /// one per reminder kept onboarding waiting about 19 s on a Redmi Note 7.
  Future<void> enablePrayers(List<String> events) async {
    await _mutate(planInBackground: true, (scope) async {
      final current = state.rules;
      final results = await Future.wait(<Future<ReminderRule?>>[
        for (final event in events) _enablePrayer(current, event, scope),
      ]);
      final changed = <String, ReminderRule>{
        for (final rule in results.nonNulls) rule.id: rule,
      };
      return <ReminderRule>[
        for (final rule in current) changed.remove(rule.id) ?? rule,
        ...changed.values,
      ];
    });
  }

  /// Switches the prayer reminders for [events] off: the reader's own "no",
  /// which the defaults then leave alone.
  Future<void> disablePrayers(List<String> events) async {
    await _mutate(planInBackground: true, (scope) async {
      final changed = <String, ReminderRule>{};
      for (final rule in state.rules) {
        if (rule.type == ReminderType.prayer &&
            rule.isEnabled &&
            events.contains(rule.schedule.prayerEvent)) {
          changed[rule.id] = await _repository.update(
            rule.copyWith(isEnabled: false),
            accountScope: scope,
          );
        }
      }
      return <ReminderRule>[
        for (final rule in state.rules) changed[rule.id] ?? rule,
      ];
    });
  }

  Future<ReminderRule?> _enablePrayer(
    List<ReminderRule> rules,
    String event,
    AccountScopeSnapshot scope,
  ) async {
    final existing = rules
        .where(
          (item) =>
              item.type == ReminderType.prayer &&
              item.schedule.prayerEvent == event,
        )
        .firstOrNull;
    if (existing == null) {
      return _repository.create(
        type: ReminderType.prayer,
        schedule: ReminderSchedule.prayer(prayerEvent: event),
        weekdaysMask: 127,
        signal: ReminderSignal.sound,
        timezoneMode: ReminderTimezoneMode.deviceLocal,
        accountScope: scope,
      );
    }
    if (existing.isEnabled) return null;
    return _repository.update(
      existing.copyWith(isEnabled: true),
      accountScope: scope,
    );
  }

  Future<void> _mutate(
    Future<List<ReminderRule>> Function(AccountScopeSnapshot) operation, {
    bool planInBackground = false,
  }) async {
    final scope = _requireScope();
    state = state.copyWith(saving: true, clearError: true);
    try {
      final rules = await operation(scope);
      _database.ensureCurrent(scope);
      state = state.copyWith(rules: rules, saving: false);
      if (planInBackground) {
        // replan() keeps its own errors in the state.
        unawaited(replan().catchError((Object _) {}));
      } else {
        await replan();
      }
    } on AccountScopeChanged {
      // Never publish or re-plan work started by the previous account.
    } on Object catch (error) {
      if (_database.accountScope.isCurrent(scope)) {
        state = state.copyWith(saving: false, error: error);
      }
      rethrow;
    }
  }

  /// Everything of [rules] a plan depends on.
  static Set<String> _planKey(List<ReminderRule> rules) => <String>{
    for (final rule in rules.where((item) => item.active))
      jsonEncode(<Object?>[rule.id, rule.functionalJson]),
  };

  AccountScopeSnapshot _requireScope() =>
      _accountScope ?? (throw const AccountScopeChanged());
}
