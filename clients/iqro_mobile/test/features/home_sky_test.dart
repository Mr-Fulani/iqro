import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/home/home_sky_card.dart';
import 'package:iqro_mobile/features/prayer/prayer_repository.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

// The cases mirror services/web/lib/sky-band.test.ts, so the sun and the
// sky stand alike on the site and in the app.
PrayerSchedule _schedule(Map<String, (int, int)> times) => PrayerSchedule(
  date: DateTime(2026, 11, 6),
  timezone: 'Europe/Moscow',
  times: {
    for (final MapEntry(:key, :value) in times.entries)
      key: DateTime(2026, 11, 6, value.$1, value.$2),
  },
  timesUtc: const {},
  methodName: 'test',
  warnings: const [],
);

final _moscow = _schedule({
  'fajr': (5, 52),
  'sunrise': (7, 41),
  'dhuhr': (12, 15),
  'asr': (14, 18),
  'maghrib': (16, 38),
  'isha': (18, 22),
});

void main() {
  test('the timeline reads the city wall clock in order', () {
    expect(SkyTimeline.fromSchedule(_moscow)!.stops, [
      352,
      461,
      735,
      858,
      998,
      1102,
    ]);
    expect(SkyTimeline.fromSchedule(null), isNull);
    expect(
      SkyTimeline.fromSchedule(
        _schedule({'fajr': (5, 52), 'sunrise': (7, 41)}),
      ),
      isNull,
    );
  });

  test('the sky is night, dawn, day and sunset at the right moments', () {
    final timeline = SkyTimeline.fromSchedule(_moscow)!;
    expect(timeline.paletteAt(100).top, const Color(0xFF060E23));
    expect(timeline.paletteAt(400).horizon, const Color(0xFFF0A06C));
    expect(timeline.paletteAt(788).darkness, 1);
    expect(timeline.paletteAt(965).middle, const Color(0xFFC7607A));
    expect(timeline.paletteAt(1300).stars, 1);
  });

  test('the sun keeps one orbit through the day and the night', () {
    final timeline = SkyTimeline.fromSchedule(_moscow)!;
    expect(timeline.orbitAngle(461), 0);
    expect(timeline.orbitAngle((461 + 998) / 2), closeTo(math.pi / 2, 1e-9));
    expect(timeline.orbitAngle(998), closeTo(math.pi, 1e-9));
    // The middle of the night, between maghrib and the next sunrise, is the
    // sun's lowest point under the ground.
    const midnight = 998 + (1440 - (998 - 461)) / 2;
    expect(timeline.orbitAngle(midnight), closeTo(1.5 * math.pi, 1e-9));
    expect(timeline.orbitAngle(midnight - 1440), closeTo(1.5 * math.pi, 1e-9));
    expect(timeline.orbitAngle(460), greaterThan(1.99 * math.pi));
  });

  test('from maghrib to isha the sun sets and the moon waits for isha', () {
    final timeline = SkyTimeline.fromSchedule(_moscow)!;
    // Maghrib 998, isha 1102: the sun sinks at the maghrib mark, no moon.
    expect(timeline.sunsetProgress(998), 0);
    expect(timeline.sunsetProgress(1050), 0.5);
    expect(timeline.sunsetProgress(1102), 1);
    for (final minute in [998.0, 1050.0, 1102.0]) {
      expect(timeline.moonOpacity(minute), 0);
    }
    // After isha the sun is back on its orbit under the ground and the moon
    // appears.
    expect(timeline.sunsetProgress(1103), isNull);
    expect(timeline.moonOpacity(1107), 0.5);
    expect(timeline.moonOpacity(1112), 1);
    // The day and the deep night are as before, also past midnight and for
    // yesterday's evening in the opening animation.
    for (final minute in [1300.0, 120.0, 300.0]) {
      expect(timeline.sunsetProgress(minute), isNull);
      expect(timeline.moonOpacity(minute), 1);
    }
    // By day the sun is on its orbit and there is no moon: its tip does not
    // show at the sunrise mark before maghrib.
    for (final minute in [462.0, 700.0, 788.0, 970.0, 997.0]) {
      expect(timeline.sunsetProgress(minute), isNull);
      expect(timeline.sunriseProgress(minute), isNull);
      expect(timeline.moonOpacity(minute), 0);
    }
    expect(timeline.sunsetProgress(1050 - 1440), 0.5);
    expect(timeline.moonOpacity(1050 - 1440), 0);
  });

  test('from fajr to sunrise the sun rises and the moon has left', () {
    final timeline = SkyTimeline.fromSchedule(_moscow)!;
    // Fajr 352, sunrise 461: the sun comes up at the sunrise mark, no moon.
    expect(timeline.sunriseProgress(352), 0);
    expect(timeline.sunriseProgress(406.5), 0.5);
    expect(timeline.sunriseProgress(461), 1);
    for (final minute in [352.0, 406.5, 461.0]) {
      expect(timeline.moonOpacity(minute), 0);
    }
    // Before fajr there is no sun yet and the moon leaves over ten minutes.
    expect(timeline.sunriseProgress(351), isNull);
    expect(timeline.moonOpacity(342), 1);
    expect(timeline.moonOpacity(347), 0.5);
    // After sunrise the sun is on its orbit; at night and in the evening it
    // does not rise.
    for (final minute in [462.0, 788.0, 1050.0, 1300.0, 120.0]) {
      expect(timeline.sunriseProgress(minute), isNull);
    }
    expect(timeline.sunriseProgress(406.5 + 1440), 0.5);
  });

  test('by night the moon stands still and the sun\'s way is not drawn', () {
    final timeline = SkyTimeline.fromSchedule(_moscow)!;
    // Fajr 352, sunrise 461, maghrib 998, isha 1102. The moon's place depends
    // on the width of the band only, never on the minute: it stands past the
    // day's last stop and does not travel over the prayers of the day.
    expect(SkyTimeline.moonPlace(361), const Offset(321, 30));
    expect(SkyTimeline.moonPlace(288), const Offset(248, 30));
    // After isha, at midnight and shortly before fajr: the moon, no arc.
    for (final minute in [1112.0, 1300.0, 1409.0, 0.0, 120.0, 342.0]) {
      expect(timeline.moonOpacity(minute), 1, reason: '$minute');
      expect(timeline.arcOpacity(minute), 0, reason: '$minute');
    }
    // After fajr, by day and after maghrib: the arc, no moon.
    for (final minute in [352.0, 406.5, 461.0, 788.0, 998.0, 1050.0, 1102.0]) {
      expect(timeline.moonOpacity(minute), 0, reason: '$minute');
      expect(timeline.arcOpacity(minute), 1, reason: '$minute');
    }
    // The two change over the same ten minutes, without a jump.
    expect(timeline.arcOpacity(1107), 0.5);
    expect(timeline.arcOpacity(347), 0.5);
  });

  test('the opening starts before the last sunrise or maghrib', () {
    final timeline = SkyTimeline.fromSchedule(_moscow)!;
    expect(timeline.startFor(788), 421);
    expect(timeline.startFor(1170), 958);
    expect(timeline.startFor(120), 958 - 1440);
    expect(timeline.startFor(461), 421);
    expect(timeline.startFor(998), 958);
  });

  test('the sky colours wrap around midnight', () {
    final timeline = SkyTimeline.fromSchedule(_moscow)!;
    final yesterday = timeline.paletteAt(958 - 1440);
    final today = timeline.paletteAt(958);
    expect(yesterday.top, today.top);
    expect(yesterday.middle, today.middle);
    expect(yesterday.horizon, today.horizon);
    expect(yesterday.darkness, today.darkness);
  });

  test('close times keep their marks but spread their labels', () {
    final spread = spreadSkyLabels([28, 60, 180, 240, 300, 330], 361, 46);
    expect(spread, [28, 74, 180, 240, 293, 339]);
  });

  testWidgets('the card keeps its height when the schedule arrives', (
    tester,
  ) async {
    Future<double> heightOf({required bool loading}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: IqroTheme.light(),
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: ListView(
              children: [
                HomePrayerSkyCard(
                  key: ValueKey(loading),
                  schedule: loading ? null : _moscow,
                  loading: loading,
                  clock: DateTime(2026, 11, 6, 10),
                  onTap: () {},
                  onQibla: () {},
                  onReminders: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
          .getSize(
            find
                .descendant(
                  of: find.byType(HomePrayerSkyCard),
                  matching: find.byType(ClipRRect),
                )
                .first,
          )
          .height;
    }

    final loading = await heightOf(loading: true);
    expect(await heightOf(loading: false), loading);
  });
}
