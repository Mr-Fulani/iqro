import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/network/api_error_text.dart';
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
        title: context.l10n.reminders,
        subtitle: context.l10n.remindersSubtitle,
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
