enum ReminderType { prayer, quranReading, quranReview, occasion }

/// A day the Sunnah marks. The day's prayer times fix when it sounds; a new
/// occasion (white days, fasts) is one more value here and in
/// [occasionInstants], plus its row on the notifications screen.
enum ReminderOccasion {
  /// Friday, an hour after sunrise.
  fridayKahf('friday_kahf'),

  /// Friday, an hour before Maghrib: the hour when du'a is answered.
  fridayLastHour('friday_last_hour'),

  /// Friday, every hour after Fajr until Maghrib: a short salawat.
  fridaySalawat('friday_salawat');

  const ReminderOccasion(this.value);

  final String value;

  static ReminderOccasion? fromValue(Object? value) =>
      values.where((item) => item.value == value).firstOrNull;
}

enum ReminderSignal { sound, vibration, silent }

/// The call a prayer reminder plays on this device; [none] is the system sound.
enum ReminderAdhan { makkah, madinah, none }

enum ReminderTimezoneMode { deviceLocal, fixed }

enum ReminderPermission { unknown, denied, granted }

class ReminderSchedule {
  const ReminderSchedule._({
    required this.kind,
    this.prayerEvent,
    this.prayerOffsetMinutes = 0,
    this.localTime,
    this.occasion,
  });

  const ReminderSchedule.prayer({
    required String prayerEvent,
    int prayerOffsetMinutes = 0,
  }) : this._(
         kind: 'prayer',
         prayerEvent: prayerEvent,
         prayerOffsetMinutes: prayerOffsetMinutes,
       );

  const ReminderSchedule.localTime(String localTime)
    : this._(kind: 'local_time', localTime: localTime);

  const ReminderSchedule.occasion(ReminderOccasion occasion)
    : this._(kind: 'occasion', occasion: occasion);

  factory ReminderSchedule.fromJson(Map<String, Object?> json) {
    final occasion = ReminderOccasion.fromValue(json['occasion']);
    if (json['kind'] == 'occasion' && occasion != null) {
      return ReminderSchedule.occasion(occasion);
    }
    if (json['kind'] == 'prayer') {
      return ReminderSchedule.prayer(
        prayerEvent: json['prayer_event']?.toString() ?? 'fajr',
        prayerOffsetMinutes:
            (json['prayer_offset_minutes'] as num?)?.toInt() ?? 0,
      );
    }
    return ReminderSchedule.localTime(
      json['local_time']?.toString() ?? '08:00:00',
    );
  }

  final String kind;
  final String? prayerEvent;
  final int prayerOffsetMinutes;
  final String? localTime;
  final ReminderOccasion? occasion;

  Map<String, Object?> toJson() => switch (kind) {
    'prayer' => <String, Object?>{
      'kind': kind,
      'prayer_event': prayerEvent,
      'prayer_offset_minutes': prayerOffsetMinutes,
    },
    'occasion' => <String, Object?>{'kind': kind, 'occasion': occasion?.value},
    _ => <String, Object?>{'kind': kind, 'local_time': localTime},
  };

  ({int hour, int minute}) get timeParts {
    final parts = (localTime ?? '08:00').split(':');
    return (
      hour: int.tryParse(parts.first) ?? 8,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0,
    );
  }
}

class ReminderAyah {
  const ReminderAyah({
    required this.id,
    required this.surah,
    required this.ayah,
  });

  factory ReminderAyah.fromJson(Map<String, Object?> json) => ReminderAyah(
    id: json['id']?.toString() ?? '',
    surah: (json['surah_number'] as num?)?.toInt() ?? 1,
    ayah: (json['ayah_number'] as num?)?.toInt() ?? 1,
  );

  final String id;
  final int surah;
  final int ayah;
}

class ReminderReviewTarget {
  const ReminderReviewTarget({required this.start, required this.end});

  factory ReminderReviewTarget.fromJson(Map<String, Object?> json) {
    final start = json['start'] is Map
        ? Map<String, Object?>.from(json['start']! as Map)
        : const <String, Object?>{};
    final end = json['end'] is Map
        ? Map<String, Object?>.from(json['end']! as Map)
        : const <String, Object?>{};
    return ReminderReviewTarget(
      start: ReminderAyah.fromJson(start),
      end: ReminderAyah.fromJson(end),
    );
  }

  final ReminderAyah start;
  final ReminderAyah end;

  Map<String, Object?> toRequestJson() => <String, Object?>{
    'start_ayah_id': start.id,
    'end_ayah_id': end.id,
  };
}

class ReminderRule {
  const ReminderRule({
    required this.id,
    required this.type,
    required this.schedule,
    required this.weekdaysMask,
    required this.timezoneMode,
    required this.signal,
    required this.isEnabled,
    required this.revision,
    required this.clientUpdatedAt,
    this.timezoneName,
    this.reviewTarget,
    this.deletedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory ReminderRule.fromJson(Map<String, Object?> json) {
    final rawSchedule = json['schedule'] is Map
        ? Map<String, Object?>.from(json['schedule']! as Map)
        : const <String, Object?>{'kind': 'local_time'};
    final rawTimezone = json['timezone'] is Map
        ? Map<String, Object?>.from(json['timezone']! as Map)
        : const <String, Object?>{'mode': 'device_local'};
    final rawTarget = json['review_target'];
    return ReminderRule(
      id: json['id']?.toString() ?? '',
      type: switch (json['reminder_type']?.toString()) {
        'prayer' => ReminderType.prayer,
        'quran_review' => ReminderType.quranReview,
        'occasion' => ReminderType.occasion,
        _ => ReminderType.quranReading,
      },
      schedule: ReminderSchedule.fromJson(rawSchedule),
      weekdaysMask: (json['weekdays_mask'] as num?)?.toInt() ?? 127,
      timezoneMode: rawTimezone['mode'] == 'fixed'
          ? ReminderTimezoneMode.fixed
          : ReminderTimezoneMode.deviceLocal,
      timezoneName: rawTimezone['name']?.toString(),
      signal: switch (json['signal']?.toString()) {
        'silent' => ReminderSignal.silent,
        'vibration' => ReminderSignal.vibration,
        _ => ReminderSignal.sound,
      },
      isEnabled: json['is_enabled'] != false,
      revision: (json['revision'] as num?)?.toInt() ?? 0,
      clientUpdatedAt:
          DateTime.tryParse(json['client_updated_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      reviewTarget: rawTarget is Map
          ? ReminderReviewTarget.fromJson(Map<String, Object?>.from(rawTarget))
          : null,
      deletedAt: DateTime.tryParse(json['deleted_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  final String id;
  final ReminderType type;
  final ReminderSchedule schedule;
  final ReminderReviewTarget? reviewTarget;
  final int weekdaysMask;
  final ReminderTimezoneMode timezoneMode;
  final String? timezoneName;
  final ReminderSignal signal;
  final bool isEnabled;
  final int revision;
  final DateTime clientUpdatedAt;
  final DateTime? deletedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get active => deletedAt == null;

  /// Only a sounding reminder at the prayer time itself calls the adhan.
  ReminderAdhan adhanFor(ReminderAdhan selected) =>
      type == ReminderType.prayer &&
          signal == ReminderSignal.sound &&
          schedule.prayerOffsetMinutes == 0
      ? selected
      : ReminderAdhan.none;

  String get typeValue => switch (type) {
    ReminderType.prayer => 'prayer',
    ReminderType.quranReading => 'quran_reading',
    ReminderType.quranReview => 'quran_review',
    ReminderType.occasion => 'occasion',
  };

  Map<String, Object?> get functionalJson => <String, Object?>{
    'reminder_type': typeValue,
    'schedule': schedule.toJson(),
    if (reviewTarget != null) 'review_target': reviewTarget!.toRequestJson(),
    'weekdays_mask': weekdaysMask,
    'timezone': <String, Object?>{
      'mode': timezoneMode == ReminderTimezoneMode.fixed
          ? 'fixed'
          : 'device_local',
      if (timezoneMode == ReminderTimezoneMode.fixed) 'name': timezoneName,
    },
    'signal': signal.name,
    'is_enabled': isEnabled,
  };

  Map<String, Object?> toLocalJson() => <String, Object?>{
    'id': id,
    ...functionalJson,
    'revision': revision,
    'client_updated_at': clientUpdatedAt.toUtc().toIso8601String(),
    'delivery_mode': 'local',
    'device_id': null,
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
    'created_at': createdAt?.toUtc().toIso8601String(),
    'updated_at': (updatedAt ?? clientUpdatedAt).toUtc().toIso8601String(),
    if (reviewTarget != null)
      'review_target': <String, Object?>{
        'start': <String, Object?>{
          'id': reviewTarget!.start.id,
          'surah_number': reviewTarget!.start.surah,
          'ayah_number': reviewTarget!.start.ayah,
        },
        'end': <String, Object?>{
          'id': reviewTarget!.end.id,
          'surah_number': reviewTarget!.end.surah,
          'ayah_number': reviewTarget!.end.ayah,
        },
      },
  };

  ReminderRule copyWith({
    ReminderSchedule? schedule,
    ReminderReviewTarget? reviewTarget,
    int? weekdaysMask,
    ReminderTimezoneMode? timezoneMode,
    String? timezoneName,
    ReminderSignal? signal,
    bool? isEnabled,
    int? revision,
    DateTime? clientUpdatedAt,
    DateTime? deletedAt,
  }) => ReminderRule(
    id: id,
    type: type,
    schedule: schedule ?? this.schedule,
    reviewTarget: reviewTarget ?? this.reviewTarget,
    weekdaysMask: weekdaysMask ?? this.weekdaysMask,
    timezoneMode: timezoneMode ?? this.timezoneMode,
    timezoneName: timezoneName ?? this.timezoneName,
    signal: signal ?? this.signal,
    isEnabled: isEnabled ?? this.isEnabled,
    revision: revision ?? this.revision,
    clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
    deletedAt: deletedAt ?? this.deletedAt,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc(),
  );
}

class ReminderState {
  const ReminderState({
    this.rules = const <ReminderRule>[],
    this.permission = ReminderPermission.unknown,
    this.loading = true,
    this.saving = false,
    this.offline = false,
    this.exactScheduling = true,
    this.nextOccasions,
    this.error,
  });

  final List<ReminderRule> rules;
  final ReminderPermission permission;
  final bool loading;
  final bool saving;
  final bool offline;
  final bool exactScheduling;

  /// When each occasion sounds next, as the system holds it after the last
  /// plan; null until a plan has said.
  final Map<ReminderOccasion, DateTime>? nextOccasions;
  final Object? error;

  ReminderState copyWith({
    List<ReminderRule>? rules,
    ReminderPermission? permission,
    bool? loading,
    bool? saving,
    bool? offline,
    bool? exactScheduling,
    Map<ReminderOccasion, DateTime>? nextOccasions,
    Object? error,
    bool clearError = false,
  }) => ReminderState(
    rules: rules ?? this.rules,
    permission: permission ?? this.permission,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    offline: offline ?? this.offline,
    exactScheduling: exactScheduling ?? this.exactScheduling,
    nextOccasions: nextOccasions ?? this.nextOccasions,
    error: clearError ? null : error ?? this.error,
  );
}

/// The prayers a reminder is made for without the reader asking.
const defaultPrayerReminderEvents = <String>[
  'fajr',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

/// The notifications of [defaultPrayerReminderEvents] and of every
/// [ReminderOccasion] that [stored] has no rule for. [stored] is the rows as
/// the phone keeps them, deleted ones too: a rule that exists, switched off
/// or deleted, is the reader's own choice and is left as it is.
List<ReminderSchedule> missingDefaultReminders(
  Iterable<Map<String, Object?>> stored,
) {
  final prayers = <String>{};
  final occasions = <ReminderOccasion>{};
  for (final row in stored) {
    final rule = ReminderRule.fromJson(row);
    if (rule.type == ReminderType.prayer) {
      prayers.add(rule.schedule.prayerEvent ?? '');
    } else if (rule.type == ReminderType.occasion &&
        rule.schedule.occasion != null) {
      occasions.add(rule.schedule.occasion!);
    }
  }
  return <ReminderSchedule>[
    for (final event in defaultPrayerReminderEvents)
      if (!prayers.contains(event)) ReminderSchedule.prayer(prayerEvent: event),
    for (final occasion in ReminderOccasion.values)
      if (!occasions.contains(occasion)) ReminderSchedule.occasion(occasion),
  ];
}

bool reminderRunsOnWeekday(int mask, int weekday) =>
    mask & (1 << (weekday - 1)) != 0;

/// The rule of [occasion] among [rules], if it was ever switched on.
ReminderRule? occasionRule(
  List<ReminderRule> rules,
  ReminderOccasion occasion,
) => rules
    .where(
      (item) =>
          item.active &&
          item.type == ReminderType.occasion &&
          item.schedule.occasion == occasion,
    )
    .firstOrNull;
