import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/network/api_error_text.dart';
import '../../core/platform/notification_settings.dart';
import '../plan/plan_repository.dart';
import '../../core/theme/iqro_theme.dart';
import 'reminder_models.dart';
import 'review_reminders_section.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  static const _prayerEvents = <String>[
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reminderProvider);
    return Scaffold(
      appBar: IqroTopBar(
        title: context.l10n.notificationsTitle,
        subtitle: context.l10n.notificationsSubtitle,
      ),
      body: RefreshIndicator(
        onRefresh: ref.read(reminderProvider.notifier).reload,
        child: IqroPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (state.permission != ReminderPermission.granted)
                ReminderPermissionBanner(saving: state.saving)
              else if (!state.exactScheduling)
                IqroStatusBanner(
                  icon: Icons.schedule_outlined,
                  title: context.l10n.reminders,
                  message: context.l10n.approximateDelivery,
                  color: context.iqroColors.sand,
                ),
              if (state.offline) ...<Widget>[
                const SizedBox(height: 10),
                IqroStatusBanner(
                  icon: Icons.cloud_off_outlined,
                  title: context.l10n.offline,
                  message: context.l10n.offlineUsingCache,
                ),
              ],
              const SizedBox(height: 22),
              IqroSectionHeader(title: context.l10n.prayerReminders),
              const SizedBox(height: 10),
              FutureBuilder(
                future: ref.read(prayerRepositoryProvider).storedLocation(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done ||
                      snapshot.data != null) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: IqroStatusBanner(
                      icon: Icons.location_searching,
                      title: context.l10n.prayerUnavailable,
                      message: context.l10n.prayerReminderSetup,
                      actionLabel: context.l10n.prayer,
                      onAction: () => context.push('/prayer'),
                    ),
                  );
                },
              ),
              IqroCard(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Column(
                  children: <Widget>[
                    for (
                      var index = 0;
                      index < _prayerEvents.length;
                      index++
                    ) ...<Widget>[
                      _PrayerReminderTile(
                        event: _prayerEvents[index],
                        rule: _prayerRule(state.rules, _prayerEvents[index]),
                        enabled: !state.saving,
                      ),
                      if (index != _prayerEvents.length - 1)
                        const Divider(height: 1),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const _AdhanPicker(),
              if (state.error != null) ...<Widget>[
                const SizedBox(height: 10),
                IqroStatusBanner(
                  icon: Icons.error_outline,
                  title: context.l10n.networkError,
                  message: apiErrorText(
                    context.l10n,
                    state.error!,
                    fallback: context.l10n.apiErrorUnknown,
                  ),
                  actionLabel: context.l10n.retry,
                  onAction: ref.read(reminderProvider.notifier).reload,
                ),
              ],
              const SizedBox(height: 22),
              IqroSectionHeader(title: context.l10n.afterPrayerReadingSection),
              const SizedBox(height: 10),
              const _AfterPrayerReadingCard(),
              for (final group in occasionGroups) ...<Widget>[
                const SizedBox(height: 22),
                IqroSectionHeader(title: group.title(context)),
                const SizedBox(height: 10),
                IqroCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  child: Column(
                    children: <Widget>[
                      for (
                        var index = 0;
                        index < group.occasions.length;
                        index++
                      ) ...<Widget>[
                        if (index > 0) const Divider(height: 1),
                        _OccasionTile(
                          occasion: group.occasions[index],
                          rule: occasionRule(
                            state.rules,
                            group.occasions[index],
                          ),
                          enabled: !state.saving,
                          // Without the permission nothing is planned, and
                          // the banner above says so.
                          next: state.permission == ReminderPermission.granted
                              ? state.nextOccasions
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const ReviewRemindersSection(permissionBanner: false),
              const SizedBox(height: 22),
              IqroCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                child: IqroListTile(
                  key: const Key('notifications-phone-settings'),
                  icon: Icons.settings_outlined,
                  title: context.l10n.phoneNotificationSettings,
                  subtitle: context.l10n.phoneNotificationSettingsHint,
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => unawaited(NotificationSettings.open()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ReminderRule? _prayerRule(List<ReminderRule> rules, String event) => rules
      .where(
        (item) =>
            item.type == ReminderType.prayer &&
            item.schedule.prayerEvent == event,
      )
      .firstOrNull;
}

class _AdhanPicker extends ConsumerWidget {
  const _AdhanPicker();

  Future<void> _select(WidgetRef ref, ReminderAdhan adhan) async {
    final reminders = ref.read(reminderProvider.notifier);
    await ref.read(appPreferencesProvider.notifier).setReminderAdhan(adhan);
    // Notifications already planned keep the sound they were scheduled with.
    await reminders.replan();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      appPreferencesProvider.select((value) => value.reminderAdhan),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(context.l10n.adhan, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ReminderAdhan>(
            segments: <ButtonSegment<ReminderAdhan>>[
              ButtonSegment<ReminderAdhan>(
                value: ReminderAdhan.makkah,
                label: Text(context.l10n.adhanMakkah),
              ),
              ButtonSegment<ReminderAdhan>(
                value: ReminderAdhan.madinah,
                label: Text(context.l10n.adhanMadinah),
              ),
              ButtonSegment<ReminderAdhan>(
                value: ReminderAdhan.none,
                label: Text(context.l10n.adhanSystemSound),
              ),
            ],
            selected: <ReminderAdhan>{selected},
            showSelectedIcon: false,
            onSelectionChanged: (value) => _select(ref, value.first),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.l10n.adhanHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _PrayerReminderTile extends ConsumerWidget {
  const _PrayerReminderTile({
    required this.event,
    required this.rule,
    required this.enabled,
  });

  final String event;
  final ReminderRule? rule;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = _prayerName(context, event);
    final database = ref.watch(localDatabaseProvider);
    final accountScope = database.accountScope.current;
    final controller = ref.watch(reminderProvider.notifier);
    return SwitchListTile.adaptive(
      secondary: Icon(Icons.mosque_outlined, color: context.iqroColors.gold),
      title: Text(title),
      subtitle: rule == null
          ? null
          : Text(reminderDaysSummary(context, rule!.weekdaysMask)),
      value: rule?.isEnabled == true,
      onChanged: enabled
          ? (value) async {
              final scope = accountScope;
              if (scope == null || !database.accountScope.isCurrent(scope)) {
                return;
              }
              try {
                await controller.togglePrayer(event, value);
              } on Object {
                if (context.mounted && database.accountScope.isCurrent(scope)) {
                  showReminderError(context);
                }
              }
            }
          : null,
    );
  }
}

String _prayerName(BuildContext context, String event) => switch (event) {
  'fajr' => context.l10n.fajr,
  'dhuhr' => context.l10n.dhuhr,
  'asr' => context.l10n.asr,
  'maghrib' => context.l10n.maghrib,
  _ => context.l10n.isha,
};

/// The occasion reminders, grouped as the screen shows them. A new occasion
/// (white days, fasts) is one entry here, with its words in [_OccasionTile].
class OccasionGroup {
  const OccasionGroup(this.title, this.occasions);

  final String Function(BuildContext context) title;
  final List<ReminderOccasion> occasions;
}

final occasionGroups = <OccasionGroup>[
  OccasionGroup(
    (context) => context.l10n.fridaySection,
    const <ReminderOccasion>[
      ReminderOccasion.fridayKahf,
      ReminderOccasion.fridayLastHour,
    ],
  ),
  OccasionGroup(
    (context) => context.l10n.salawatSection,
    const <ReminderOccasion>[ReminderOccasion.fridaySalawat],
  ),
];

class _OccasionTile extends ConsumerWidget {
  const _OccasionTile({
    required this.occasion,
    required this.rule,
    required this.enabled,
    required this.next,
  });

  final ReminderOccasion occasion;
  final ReminderRule? rule;
  final bool enabled;

  /// The next time of each occasion that the system holds, once known.
  final Map<ReminderOccasion, DateTime>? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final (icon, title, hint) = switch (occasion) {
      ReminderOccasion.fridayKahf => (
        Icons.menu_book_outlined,
        l10n.occasionFridayKahf,
        l10n.occasionFridayKahfHint,
      ),
      ReminderOccasion.fridayLastHour => (
        Icons.front_hand_outlined,
        l10n.occasionFridayLastHour,
        l10n.occasionFridayLastHourHint,
      ),
      ReminderOccasion.fridaySalawat => (
        Icons.auto_awesome_outlined,
        l10n.occasionFridaySalawat,
        l10n.occasionFridaySalawatHint,
      ),
    };
    final database = ref.watch(localDatabaseProvider);
    final controller = ref.watch(reminderProvider.notifier);
    return SwitchListTile.adaptive(
      key: Key('occasion-${occasion.value}'),
      secondary: Icon(icon, color: context.iqroColors.gold),
      title: Text(title),
      subtitle: Text(
        rule?.isEnabled == true && next != null
            ? '$hint\n${_nextLine(context, next![occasion])}'
            : hint,
      ),
      value: rule?.isEnabled == true,
      onChanged: enabled
          ? (value) async {
              final scope = database.accountScope.current;
              if (scope == null) return;
              try {
                await controller.toggleOccasion(occasion, value);
              } on Object {
                if (context.mounted && database.accountScope.isCurrent(scope)) {
                  showReminderError(context);
                }
              }
            }
          : null,
    );
  }
}

String _nextLine(BuildContext context, DateTime? time) => time == null
    ? context.l10n.occasionNextNone
    : context.l10n.occasionNextAt(
        DateFormat.MMMEd(
          Localizations.localeOf(context).toLanguageTag(),
        ).add_Hm().format(time.toLocal()),
      );

/// The after-prayer plan's switch, shared with the site: the prayer
/// reminders then name the pages to read after the prayer.
class _AfterPrayerReadingCard extends ConsumerStatefulWidget {
  const _AfterPrayerReadingCard();

  @override
  ConsumerState<_AfterPrayerReadingCard> createState() =>
      _AfterPrayerReadingCardState();
}

class _AfterPrayerReadingCardState
    extends ConsumerState<_AfterPrayerReadingCard> {
  var _saving = false;

  Future<void> _set(bool enabled) async {
    final database = ref.read(localDatabaseProvider);
    final scope = database.accountScope.current;
    if (scope == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(planProvider.notifier).setPrayerPlanNotifications(enabled);
      await ref.read(reminderProvider.notifier).replan();
    } on Object {
      if (mounted && database.accountScope.isCurrent(scope)) {
        showReminderError(context);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(planProvider).valueOrNull;
    final pagesGoal =
        plan?.metric != ReadingGoalMetric.minutes &&
        plan?.metric != ReadingGoalMetric.ayahs;
    return IqroCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: SwitchListTile.adaptive(
        key: const Key('notifications-after-prayer'),
        secondary: Icon(
          Icons.menu_book_outlined,
          color: context.iqroColors.gold,
        ),
        title: Text(context.l10n.afterPrayerReadingSwitch),
        subtitle: Text(
          pagesGoal
              ? context.l10n.afterPrayerReadingHint
              : '${context.l10n.afterPrayerReadingHint} '
                    '${context.l10n.afterPrayerReadingPagesOnly}',
        ),
        value: plan?.prayerPlanNotifications == true,
        onChanged: plan == null || plan.fromCache || _saving ? null : _set,
      ),
    );
  }
}
