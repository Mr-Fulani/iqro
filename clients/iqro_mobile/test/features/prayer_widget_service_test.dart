import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:iqro_mobile/features/prayer/prayer_repository.dart';
import 'package:iqro_mobile/features/prayer/prayer_widget_service.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(() async {
    tz_data.initializeTimeZones();
    await initializeDateFormatting();
  });

  test('builds eight days of native transitions from one prayer source', () {
    final zone = tz.getLocation('Europe/Berlin');
    final schedules = List<PrayerSchedule>.generate(
      prayerWidgetVisibleDays + 1,
      (index) => _schedule(DateTime(2026, 3, 28 + index), zone),
    );

    final timeline = buildPrayerWidgetTimeline(
      schedules: schedules,
      locationName: 'Berlin',
      copy: PrayerWidgetCopy.forLocale('en'),
      now: DateTime.utc(2026, 3, 28, 2),
    );

    // Midnight, the five prayers and the sunrise of every day.
    expect(timeline, hasLength(prayerWidgetVisibleDays * 7));
    final firstMidnight = tz.TZDateTime(zone, 2026, 3, 29);
    final secondMidnight = tz.TZDateTime(zone, 2026, 3, 30);
    expect(
      secondMidnight.toUtc().difference(firstMidnight.toUtc()),
      const Duration(hours: 23),
      reason: 'DST-aware midnight timestamps must be retained',
    );
    final firstScheduleMidnight = tz.TZDateTime(zone, 2026, 3, 28);
    expect(timeline[firstScheduleMidnight]!.nextPrayer, 'Fajr 05:00');
    expect(timeline[firstScheduleMidnight]!.dateLocation, contains('Berlin'));

    final afterFajr = _entryAt(timeline, schedules.first.timesUtc['fajr']!);
    expect(afterFajr.nextPrayer, 'Sunrise 06:36');

    final afterIsha = _entryAt(timeline, schedules.first.timesUtc['isha']!);
    expect(afterIsha.nextPrayer, 'Fajr 05:00');
    expect(afterIsha.fajrTime, '05:00');
    expect(afterIsha.sunriseTime, '06:36');
    expect(afterIsha.nextName, 'Isha');
    expect(afterIsha.nextHour, '21');
    expect(afterIsha.nextMinute, '00');
    expect(afterIsha.nextLabel, 'until Fajr');
    expect(afterIsha.status, 'now');
    expect(
      afterIsha.nextEpoch,
      schedules[1].timesUtc['fajr']!.millisecondsSinceEpoch.toString(),
    );
    expect(
      afterFajr.nextEpoch,
      schedules.first.timesUtc['sunrise']!.millisecondsSinceEpoch.toString(),
    );
  });

  test('every published entry counts down to a prayer that has not begun', () {
    final zone = tz.getLocation('Europe/Istanbul');
    final schedules = List<PrayerSchedule>.generate(
      prayerWidgetVisibleDays + 1,
      (index) => _schedule(DateTime(2026, 10, 14 + index), zone),
    );
    final timeline = buildPrayerWidgetTimeline(
      schedules: schedules,
      locationName: 'İstanbul',
      copy: PrayerWidgetCopy.forLocale('ru'),
      now: DateTime.utc(2026, 10, 14),
    );

    for (final entry in timeline.entries) {
      final target = int.parse(entry.value.nextEpoch);
      expect(
        target,
        greaterThan(entry.key.millisecondsSinceEpoch),
        reason: 'entry starting at ${entry.key} must not count down',
      );
    }
  });

  test(
    'partial horizon keeps valid days without indexing beyond available data',
    () {
      final zone = tz.getLocation('Europe/Istanbul');
      final schedules = [
        _schedule(DateTime(2026, 9, 13), zone),
        _schedule(DateTime(2026, 9, 14), zone),
      ];
      final timeline = buildPrayerWidgetTimeline(
        schedules: schedules,
        locationName: 'İstanbul',
        copy: PrayerWidgetCopy.forLocale('tr'),
        now: DateTime.utc(2026, 9, 13),
      );
      expect(timeline, hasLength(7));
      expect(timeline.values.first.nextLabel, 'İmsaka kadar');
      final beforeIsha = _entryAt(
        timeline,
        schedules.first.timesUtc['maghrib']!,
      );
      expect(beforeIsha.period, 'maghrib');
      expect(beforeIsha.nextName, 'Akşam');
      expect(beforeIsha.nextLabel, 'Yatsıya kadar');
    },
  );

  test('counts down to the sunrise after Fajr and to Dhuhr after it', () {
    final zone = tz.getLocation('Europe/Moscow');
    final schedules = [
      _schedule(DateTime(2026, 12, 7), zone),
      _schedule(DateTime(2026, 12, 8), zone),
    ];
    final timeline = buildPrayerWidgetTimeline(
      schedules: schedules,
      locationName: 'Москва',
      copy: PrayerWidgetCopy.forLocale('ru'),
      now: DateTime.utc(2026, 12, 7),
    );
    final today = schedules.first.timesUtc;

    final fajr = _entryAt(timeline, today['fajr']!);
    expect(
      (fajr.nextName, fajr.nextHour, fajr.nextMinute),
      ('Фаджр', '05', '00'),
    );
    expect((fajr.status, fajr.nextLabel), ('сейчас', 'до Восхода'));
    expect(fajr.period, 'fajr');
    expect(fajr.nextEpoch, today['sunrise']!.millisecondsSinceEpoch.toString());

    // No prayer is current between sunrise and Dhuhr: the tile shows the
    // sunrise as passed and the countdown runs to Dhuhr.
    final sunrise = _entryAt(timeline, today['sunrise']!);
    expect(
      (sunrise.nextName, sunrise.nextHour, sunrise.nextMinute),
      ('Восход', '06', '36'),
    );
    expect((sunrise.status, sunrise.nextLabel), ('прошёл', 'до Зухра'));
    expect(sunrise.period, 'sunrise');
    expect(
      sunrise.nextEpoch,
      today['dhuhr']!.millisecondsSinceEpoch.toString(),
    );

    final dhuhr = _entryAt(timeline, today['dhuhr']!);
    expect((dhuhr.nextName, dhuhr.status), ('Зухр', 'сейчас'));
    expect(dhuhr.nextLabel, 'до Асра');
  });

  test('after midnight the tile keeps last night\'s Isha', () {
    final zone = tz.getLocation('Europe/Moscow');
    final yesterday = _schedule(DateTime(2026, 12, 6), zone, isha: (20, 58));
    final schedules = [
      _schedule(DateTime(2026, 12, 7), zone),
      _schedule(DateTime(2026, 12, 8), zone, isha: (21, 2)),
      _schedule(DateTime(2026, 12, 9), zone),
      _schedule(DateTime(2026, 12, 10), zone),
    ];
    final timeline = buildPrayerWidgetTimeline(
      schedules: schedules,
      yesterday: yesterday,
      locationName: 'Москва',
      copy: PrayerWidgetCopy.forLocale('ru'),
      now: DateTime.utc(2026, 12, 7),
    );

    final firstNight = timeline[tz.TZDateTime(zone, 2026, 12, 7)]!;
    expect(
      (firstNight.nextName, firstNight.nextHour, firstNight.nextMinute),
      ('Иша', '20', '58'),
    );
    expect((firstNight.status, firstNight.nextLabel), ('сейчас', 'до Фаджра'));
    expect(firstNight.period, 'isha');
    // The timetable is already the new day's.
    expect(firstNight.ishaTime, '21:00');
    expect(
      firstNight.nextEpoch,
      schedules.first.timesUtc['fajr']!.millisecondsSinceEpoch.toString(),
    );

    final thirdNight = timeline[tz.TZDateTime(zone, 2026, 12, 9)]!;
    expect((thirdNight.nextHour, thirdNight.nextMinute), ('21', '02'));
  });

  test('every language names the status and all six countdown targets', () {
    for (final locale in ['ru', 'en', 'ar', 'tr']) {
      final copy = PrayerWidgetCopy.forLocale(locale);
      expect(copy.now, isNotEmpty);
      expect(copy.passed, isNotEmpty);
      expect(copy.until.keys, prayerWidgetEventCodes);
      for (final code in prayerWidgetEventCodes) {
        expect(copy.until[code], isNotEmpty);
        expect(copy.prayerName(code), isNotEmpty);
      }
    }
    expect(PrayerWidgetCopy.forLocale('ar').until['sunrise'], 'حتى الشروق');
  });

  test('returns a privacy-safe placeholder instead of stale account data', () {
    final now = DateTime.utc(2026, 8, 9, 12);
    final copy = PrayerWidgetCopy.forLocale('ru');
    final timeline = buildPrayerWidgetTimeline(
      schedules: const <PrayerSchedule>[],
      locationName: copy.currentLocation,
      copy: copy,
      now: now,
    );

    expect(timeline, hasLength(1));
    final entry = timeline.values.single;
    expect(entry.dateLocation, contains('IQRO'));
    expect(entry.nextPrayer, isEmpty);
    expect(entry.nextEpoch, isEmpty);
    expect(entry.sunriseTime, '—');
    expect(entry.fajrTime, '—');
  });

  test('widget copy follows every supported app locale', () {
    expect(PrayerWidgetCopy.forLocale('ru').staticData.fajrLabel, 'Фаджр');
    expect(PrayerWidgetCopy.forLocale('en').staticData.fajrLabel, 'Fajr');
    expect(PrayerWidgetCopy.forLocale('ar').staticData.fajrLabel, 'الفجر');
    expect(PrayerWidgetCopy.forLocale('tr').staticData.fajrLabel, 'İmsak');
    expect(PrayerWidgetCopy.forLocale('de').locale, 'en');
    expect(PrayerWidgetCopy.forLocale('ar-SA').staticData.locale, 'ar');
    expect(
      PrayerWidgetCopy.forLocale('tr_TR').staticData.sunriseLabel,
      'Güneş',
    );
    expect(
      PrayerWidgetCopy.forLocale('ru-RU').staticData.sunriseLabel,
      'Восход',
    );
    expect(PrayerWidgetCopy.forLocale('ar').staticData.sunriseLabel, 'الشروق');
  });
}

PrayerWidgetTimelineEntry _entryAt(
  Map<DateTime, PrayerWidgetTimelineEntry> timeline,
  DateTime instant,
) => timeline.entries
    .firstWhere((entry) => entry.key.isAtSameMomentAs(instant))
    .value;

PrayerSchedule _schedule(
  DateTime date,
  tz.Location zone, {
  (int, int) isha = (21, 0),
}) {
  final wallClock = <String, (int, int)>{
    'fajr': (5, 0),
    'sunrise': (6, 36),
    'dhuhr': (12, 30),
    'asr': (16, 15),
    'maghrib': (19, 20),
    'isha': isha,
  };
  final times = <String, DateTime>{};
  final timesUtc = <String, DateTime>{};
  for (final item in wallClock.entries) {
    final local = tz.TZDateTime(
      zone,
      date.year,
      date.month,
      date.day,
      item.value.$1,
      item.value.$2,
    );
    times[item.key] = DateTime(
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
    );
    timesUtc[item.key] = local.toUtc();
  }
  return PrayerSchedule(
    date: DateTime(date.year, date.month, date.day),
    timezone: zone.name,
    times: times,
    timesUtc: timesUtc,
    methodName: 'test',
    warnings: const <String>[],
  );
}
