import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/design_system/iqro_widgets.dart';
import '../prayer/prayer_repository.dart';
import 'home_open_replay.dart';
import 'home_view_data.dart';

/// The day's five prayers and sunrise, in order, as on the site's sky band.
const skyStopCodes = <String>[
  'fajr',
  'sunrise',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

/// Minutes after the schedule's local midnight.
double skyMinuteOf(DateTime time) =>
    time.hour * 60 + time.minute + time.second / 60;

/// Label centres for the six stops: at their marks, pushed apart where two
/// times are close (fajr and sunrise in Mecca) so that names never overlap.
/// The same rule as the site's `spreadLabels` (lib/sky-band.ts).
List<double> spreadSkyLabels(
  List<double> marks,
  double width,
  double gap, {
  double edge = 22,
}) {
  final xs = [...marks];
  for (var index = 1; index < xs.length; index++) {
    xs[index] = math.max(xs[index], xs[index - 1] + gap);
  }
  xs[xs.length - 1] = math.min(xs.last, width - edge);
  for (var index = xs.length - 2; index >= 0; index--) {
    xs[index] = math.min(xs[index], xs[index + 1] - gap);
  }
  xs[0] = math.max(xs[0], edge);
  return xs;
}

/// The colours of the sky at one moment.
@immutable
class SkyPalette {
  const SkyPalette({
    required this.top,
    required this.middle,
    required this.horizon,
    required this.ground,
    required this.darkness,
    required this.stars,
  });

  final Color top;
  final Color middle;
  final Color horizon;
  final Color ground;

  /// 0 under a dark sky (white text), 1 under the day sky (deep ink text).
  final double darkness;
  final double stars;

  Color get ink => Color.lerp(Colors.white, const Color(0xFF08293A), darkness)!;
  Color get button => Colors.white.withValues(alpha: .18 + .37 * darkness);

  SkyPalette dimmed(double amount) => SkyPalette(
    top: Color.lerp(top, Colors.black, amount)!,
    middle: Color.lerp(middle, Colors.black, amount)!,
    horizon: Color.lerp(horizon, Colors.black, amount)!,
    ground: ground,
    darkness: darkness,
    stars: stars,
  );

  static SkyPalette lerp(SkyPalette a, SkyPalette b, double t) => SkyPalette(
    top: Color.lerp(a.top, b.top, t)!,
    middle: Color.lerp(a.middle, b.middle, t)!,
    horizon: Color.lerp(a.horizon, b.horizon, t)!,
    ground: Color.lerp(a.ground, b.ground, t)!,
    darkness: ui.lerpDouble(a.darkness, b.darkness, t)!,
    stars: ui.lerpDouble(a.stars, b.stars, t)!,
  );
}

const _night = SkyPalette(
  top: Color(0xFF060E23),
  middle: Color(0xFF101B40),
  horizon: Color(0xFF24315F),
  ground: Color(0x52000000),
  darkness: 0,
  stars: 1,
);
const _dawn = SkyPalette(
  top: Color(0xFF1E2A58),
  middle: Color(0xFF6B5A90),
  horizon: Color(0xFFF0A06C),
  ground: Color(0x4D18122E),
  darkness: 0,
  stars: .55,
);
const _day = SkyPalette(
  top: Color(0xFF3C8DCB),
  middle: Color(0xFF8CC6EA),
  horizon: Color(0xFFDCEFF8),
  ground: Color(0x85FFFFFF),
  darkness: 1,
  stars: 0,
);
const _sunset = SkyPalette(
  top: Color(0xFF3B3974),
  middle: Color(0xFFC7607A),
  horizon: Color(0xFFF6B067),
  ground: Color(0x4D301022),
  darkness: 0,
  stars: .15,
);
const _dusk = SkyPalette(
  top: Color(0xFF211D4A),
  middle: Color(0xFF5A3E73),
  horizon: Color(0xFFB0627A),
  ground: Color(0x52140A1E),
  darkness: 0,
  stars: .5,
);

/// The day's stops in minutes and the sky's colour at any minute of it.
@immutable
class SkyTimeline {
  const SkyTimeline(this.stops);

  /// Null when a time is missing or the order is broken (polar days).
  static SkyTimeline? fromSchedule(PrayerSchedule? schedule) {
    final times = schedule?.times;
    if (times == null) return null;
    final stops = <double>[];
    for (final code in skyStopCodes) {
      final time = times[code];
      if (time == null) return null;
      final minute = skyMinuteOf(time);
      if (stops.isNotEmpty && minute <= stops.last) return null;
      stops.add(minute);
    }
    return SkyTimeline(stops);
  }

  final List<double> stops;

  double get fajr => stops[0];
  double get sunrise => stops[1];
  double get maghrib => stops[4];
  double get isha => stops[5];

  /// Minutes before the last sunrise or maghrib at which the opening starts.
  static const orbitLead = 40.0;

  /// Where the opening animation starts: shortly before the last sunrise (by
  /// day) or maghrib (by night), so the sun and the moon change places on
  /// screen. After midnight that maghrib was yesterday's, a negative minute.
  double startFor(double now) {
    if (now >= sunrise && now < maghrib) return sunrise - orbitLead;
    return maghrib - orbitLead - (now < sunrise ? 1440 : 0);
  }

  /// The sun's angle on its orbit: 0 on the left horizon at sunrise, π/2
  /// overhead, π on the right horizon at maghrib, and the night half under
  /// the ground until the next sunrise.
  double orbitAngle(double minute) {
    final day = maghrib - sunrise;
    final since = (minute - sunrise) % 1440;
    return since <= day
        ? math.pi * since / day
        : math.pi + math.pi * (since - day) / (1440 - day);
  }

  /// How far under the horizon the sun's centre is at isha and at fajr: its
  /// whole disc.
  static const sunsetDepth = 12.0;

  /// Minutes over which the moon appears after isha and leaves before fajr.
  static const moonFade = 10.0;

  /// From maghrib to isha the sun is still setting at the maghrib mark: 0 on
  /// the horizon at maghrib, 1 fully gone at isha; null at any other time,
  /// when the sun follows the orbit.
  double? sunsetProgress(double minute) {
    final since = (minute - maghrib) % 1440;
    return since <= isha - maghrib ? since / (isha - maghrib) : null;
  }

  /// From fajr to sunrise the sun is rising at the sunrise mark: 0 under the
  /// horizon at fajr, 1 on the horizon at sunrise; null at any other time.
  double? sunriseProgress(double minute) {
    final since = (minute - fajr) % 1440;
    return since <= sunrise - fajr ? since / (sunrise - fajr) : null;
  }

  /// The moon belongs to the night between isha and fajr: it appears over a
  /// few minutes after isha and leaves over a few minutes before fajr. While
  /// the sun rises, by day and while the sun sets it is not drawn.
  double moonOpacity(double minute) {
    final night = (fajr - isha) % 1440;
    final since = (minute - isha) % 1440;
    if (since >= night) return 0;
    return math.min(1, math.min(since, night - since) / moonFade);
  }

  /// The dashed way of the sun is a scale of the day: it leaves as the moon
  /// appears and returns as the moon leaves, so nothing in the night sky
  /// reads as a mark of the present time.
  double arcOpacity(double minute) => 1 - moonOpacity(minute);

  /// The moon does not travel: it stands in one quiet place past the day's
  /// last stop, on a band of [width] drawn left to right. The night's only
  /// pointers of time are the gold next prayer and the countdown.
  static Offset moonPlace(double width) => Offset(width - 40, 30);

  SkyPalette paletteAt(double at) {
    final minute = at % 1440;
    // The same moments as the site (sky-band.ts), around the real sunrise
    // and sunset of the city.
    final keys = <(double, SkyPalette)>[
      (fajr - 52, _night),
      (sunrise - 61, _dawn),
      (sunrise + 59, _day),
      (maghrib - 98, _day),
      (maghrib - 33, _sunset),
      (maghrib + 52, _dusk),
      (isha + 48, _night),
    ];
    var previous = double.negativeInfinity;
    final ordered = [
      for (final (at, palette) in keys)
        (previous = math.max(previous + 1, at), palette),
    ];
    if (minute <= ordered.first.$1) return ordered.first.$2;
    for (var index = 0; index < ordered.length - 1; index++) {
      final (from, a) = ordered[index];
      final (to, b) = ordered[index + 1];
      if (minute <= to) {
        return SkyPalette.lerp(a, b, (minute - from) / (to - from));
      }
    }
    return ordered.last.$2;
  }
}

/// Home's prayer card: the sky of the day with the sun on its dashed way by
/// day and a still moon by night, and the day's prayers on the ground. On
/// every opening the sky turns from the last sunrise or maghrib to the
/// present time.
///
/// The prayer times screen shows the same card as its banner: there it is not
/// a button ([onTap] is null) and has no compass until a place is known
/// ([onQibla] is null).
class HomePrayerSkyCard extends StatefulWidget {
  const HomePrayerSkyCard({
    required this.schedule,
    required this.loading,
    required this.clock,
    required this.onTap,
    required this.onQibla,
    required this.onReminders,
    super.key,
  });

  final PrayerSchedule? schedule;
  final bool loading;
  final DateTime clock;
  final VoidCallback? onTap;
  final VoidCallback? onQibla;
  final VoidCallback onReminders;

  @override
  State<HomePrayerSkyCard> createState() => _HomePrayerSkyCardState();
}

class _HomePrayerSkyCardState extends State<HomePrayerSkyCard>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        HomeOpenReplay<HomePrayerSkyCard> {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // Slow enough to see the sun and the moon change places.
    duration: const Duration(milliseconds: 6000),
    value: 0,
  );

  // Without a schedule the sky still follows the hour, with typical times.
  static const _fallback = SkyTimeline([300, 390, 750, 930, 1080, 1170]);

  @override
  AnimationController get openController => _controller;

  @override
  bool get openReady => SkyTimeline.fromSchedule(widget.schedule) != null;

  @override
  void didUpdateWidget(HomePrayerSkyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    playWhenReady();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _name(BuildContext context, String? code) => switch (code) {
    'fajr' => context.l10n.fajr,
    'sunrise' => context.l10n.sunrise,
    'dhuhr' => context.l10n.dhuhr,
    'asr' => context.l10n.asr,
    'maghrib' => context.l10n.maghrib,
    'isha' => context.l10n.isha,
    _ => context.l10n.prayer,
  };

  @override
  Widget build(BuildContext context) {
    final timeline = SkyTimeline.fromSchedule(widget.schedule);
    final now = skyMinuteOf(widget.clock);
    final next = nextPrayerOccurrence(widget.schedule, widget.clock);
    final minutes = next == null
        ? 0
        : next.time.difference(widget.clock).inMinutes.clamp(0, 2880);
    final countdown =
        '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';
    final title = widget.loading
        ? context.l10n.loading
        : next == null
        ? context.l10n.prayer
        : '${_name(context, next.code)} ${DateFormat.Hm().format(next.time)}';
    final subtitle = widget.loading
        ? ''
        : next == null
        ? context.l10n.prayerUnavailable
        : context.l10n.homePrayerIn(countdown);
    final times = widget.schedule?.times ?? const <String, DateTime>{};
    final labels = [for (final code in skyStopCodes) _name(context, code)];
    final clocks = [
      for (final code in skyStopCodes)
        times[code] == null ? '—' : DateFormat.Hm().format(times[code]!),
    ];
    final nextIndex = next == null ? -1 : skyStopCodes.indexOf(next.code);
    final tomorrow = timeline != null && now > timeline.isha;
    final dim = Theme.of(context).brightness == Brightness.dark ? .14 : 0.0;
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    final large = scaler.scale(16) > 20;
    final labelScale = scaler.scale(1).clamp(1.0, 1.5);
    final groundHeight = 16 + 26 * labelScale;
    final summary = [
      title,
      subtitle,
      for (var index = 0; index < labels.length; index++)
        '${labels[index]} ${clocks[index]}',
    ].where((part) => part.isNotEmpty).join(', ');

    return Semantics(
      key: const ValueKey('home-prayer'),
      button: widget.onTap != null,
      label: summary,
      onTap: widget.onTap,
      // The sky repaints every frame of the opening; its own layer keeps the
      // rest of Home (cards, shadows, pictures) from repainting with it.
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final drawn = timeline ?? _fallback;
            final start = drawn.startFor(now);
            // While the schedule loads the orbit waits where the opening will
            // start.
            final t = timeline == null
                ? (widget.loading ? 0.0 : 1.0)
                : Curves.easeInOutCubic.transform(_controller.value);
            final minute = start + (now - start) * t;
            final palette = drawn.paletteAt(minute).dimmed(dim);
            final ink = palette.ink;
            return ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.top,
                      palette.middle,
                      palette.horizon,
                      palette.horizon,
                    ],
                    stops: const [0, .42, .7, 1],
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: widget.onTap,
                    excludeFromSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            16,
                            12,
                            10,
                            0,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ExcludeSemantics(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.l10n.nextPrayer,
                                        style: text.bodySmall?.copyWith(
                                          color: ink.withValues(alpha: .85),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        title,
                                        style: text.titleLarge?.copyWith(
                                          color: ink,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      // Kept while loading, so the card does
                                      // not grow when the schedule arrives.
                                      Text(
                                        subtitle.isEmpty ? ' ' : subtitle,
                                        style: text.bodySmall?.copyWith(
                                          color: ink.withValues(alpha: .92),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (widget.onQibla != null) ...[
                                _SkyButton(
                                  key: const ValueKey('home-prayer-qibla'),
                                  icon: Icons.explore_outlined,
                                  tooltip: context.l10n.qibla,
                                  palette: palette,
                                  onPressed: widget.onQibla!,
                                ),
                                const SizedBox(width: 6),
                              ],
                              _SkyButton(
                                key: const ValueKey('home-prayer-reminders'),
                                icon: Icons.notifications_none_rounded,
                                tooltip: context.l10n.reminders,
                                palette: palette,
                                onPressed: widget.onReminders,
                              ),
                            ],
                          ),
                        ),
                        ExcludeSemantics(
                          child: SizedBox(
                            height: 82 + groundHeight,
                            child: CustomPaint(
                              painter: SkyPainter(
                                timeline: drawn,
                                minute: minute,
                                palette: palette,
                                showSun: timeline != null,
                                labels: timeline == null ? const [] : labels,
                                clocks: clocks,
                                nextIndex: nextIndex,
                                allPassed: tomorrow && minute > drawn.isha,
                                groundHeight: groundHeight,
                                labelScale: labelScale.toDouble(),
                                evenly: large,
                                rtl:
                                    Directionality.of(context) ==
                                    TextDirection.rtl,
                                labelStyle:
                                    text.labelSmall ?? const TextStyle(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SkyButton extends StatelessWidget {
  const _SkyButton({
    required this.icon,
    required this.tooltip,
    required this.palette,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final SkyPalette palette;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: palette.button,
      foregroundColor: palette.ink,
      minimumSize: const Size(44, 44),
    ),
    icon: Icon(icon, size: 22),
  );
}

// Star positions on a 361-wide band, as on the site.
const _stars = <(double, double, double)>[
  (22, 14, 1.2),
  (58, 30, .9),
  (96, 10, 1),
  (132, 40, .8),
  (170, 18, 1.3),
  (214, 34, .9),
  (250, 12, 1),
  (292, 28, 1.1),
  (330, 16, .8),
  (118, 62, .7),
  (196, 58, .8),
  (46, 54, .9),
  (270, 52, .7),
  (344, 48, 1),
];

/// Draws the arc, the sun or the moon, the ground and the day's prayers.
class SkyPainter extends CustomPainter {
  const SkyPainter({
    required this.timeline,
    required this.minute,
    required this.palette,
    required this.showSun,
    required this.labels,
    required this.clocks,
    required this.nextIndex,
    required this.allPassed,
    required this.groundHeight,
    required this.labelScale,
    required this.evenly,
    required this.rtl,
    required this.labelStyle,
  });

  final SkyTimeline timeline;
  final double minute;
  final SkyPalette palette;
  final bool showSun;
  final List<String> labels;
  final List<String> clocks;
  final int nextIndex;
  final bool allPassed;
  final double groundHeight;
  final double labelScale;

  /// Large text: the stops are evenly spaced so that labels never overlap,
  /// and sunrise keeps only its mark.
  final bool evenly;
  final bool rtl;

  /// The theme's label font, so that every script has its glyphs.
  final TextStyle labelStyle;

  static const _gold = Color(0xFFF4C24E);
  static const _pad = 28.0;

  double _x(double m, double width) {
    final stops = timeline.stops;
    final span = width - 2 * _pad;
    if (!evenly) {
      return _pad + (m - stops[0]) / (stops[5] - stops[0]) * span;
    }
    var index = 0;
    while (index < 4 && m > stops[index + 1]) {
      index++;
    }
    final f = ((m - stops[index]) / (stops[index + 1] - stops[index])).clamp(
      0.0,
      1.0,
    );
    return _pad + (index + f) * span / 5;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final horizon = size.height - groundHeight;
    final ink = palette.ink;
    final scaleX = width / 361;
    canvas.save();
    if (rtl) {
      canvas.translate(width, 0);
      canvas.scale(-1, 1);
    }
    final moonOpacity = timeline.moonOpacity(minute);
    final moon = SkyTimeline.moonPlace(width);
    // Stars; none under the moon.
    if (palette.stars > .01) {
      for (final (x, y, r) in _stars) {
        if (y > horizon - 6) continue;
        if (moonOpacity > 0 && (Offset(x * scaleX, y) - moon).distance < 16) {
          continue;
        }
        canvas.drawCircle(
          Offset(x * scaleX, y),
          r,
          Paint()
            ..color = Colors.white.withValues(
              alpha: (palette.stars * (.45 + r / 3)).clamp(0, 1),
            ),
        );
      }
    }
    final x0 = _x(timeline.sunrise, width);
    final x1 = _x(timeline.maghrib, width);
    final cx = (x0 + x1) / 2;
    final rx = (x1 - x0) / 2;
    final ry = math.min(60.0, horizon - 14);
    final oval = Rect.fromCenter(
      center: Offset(cx, horizon),
      width: rx * 2,
      height: ry * 2,
    );
    // Dashed path of the sun, by day only.
    final arcOpacity = timeline.arcOpacity(minute);
    if (arcOpacity > 0) {
      final arc = Path()..addArc(oval, math.pi, math.pi);
      final dash = Paint()
        ..color = ink.withValues(alpha: .38 * arcOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      for (final metric in arc.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 8) {
          canvas.drawPath(metric.extractPath(d, d + 3), dash);
        }
      }
    }
    final angle = timeline.orbitAngle(minute);
    // From maghrib to isha the sun is still setting at the maghrib mark and
    // from fajr to sunrise it is rising at the sunrise mark; between isha and
    // fajr there is no sun, and the moon has the night.
    final sunset = timeline.sunsetProgress(minute);
    final sunrise = timeline.sunriseProgress(minute);
    final Offset sun;
    final double sunOpacity;
    if (sunset != null) {
      sun = Offset(x1, horizon + SkyTimeline.sunsetDepth * sunset);
      sunOpacity = math.min(1, (1 - sunset) * 4);
    } else if (sunrise != null) {
      sun = Offset(x0, horizon + SkyTimeline.sunsetDepth * (1 - sunrise));
      sunOpacity = math.min(1, sunrise * 4);
    } else {
      sun = Offset(cx - rx * math.cos(angle), horizon - ry * math.sin(angle));
      sunOpacity = angle <= math.pi ? 1 : 0;
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, width, horizon));
    if (moonOpacity > 0) {
      canvas.saveLayer(
        Rect.fromCircle(center: moon, radius: 24),
        Paint()..color = Colors.white.withValues(alpha: moonOpacity),
      );
      canvas.drawCircle(
        moon,
        24,
        Paint()
          ..shader = ui.Gradient.radial(moon, 24, [
            const Color(0xFFFFF6DA).withValues(alpha: .35),
            const Color(0x00FFF6DA),
          ]),
      );
      final crescent = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moon, radius: 11)),
        Path()..addOval(
          Rect.fromCircle(center: moon + const Offset(5, -4), radius: 9.5),
        ),
      );
      canvas.drawPath(crescent, Paint()..color = const Color(0xFFF3E7C4));
      canvas.restore();
    }
    // By day the sun's way since sunrise is drawn in gold.
    if (showSun && angle > 0 && angle < math.pi) {
      canvas.drawPath(
        Path()..addArc(oval, math.pi, angle),
        Paint()
          ..color = _gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
    if (sun.dy < horizon + 12 && sunOpacity > 0) {
      canvas.saveLayer(
        Rect.fromCircle(center: sun, radius: 30),
        Paint()..color = Colors.white.withValues(alpha: sunOpacity),
      );
      canvas.drawCircle(
        sun,
        30,
        Paint()
          ..shader = ui.Gradient.radial(
            sun,
            30,
            [
              const Color(0xFFFFF4C8).withValues(alpha: .95),
              const Color(0xFFFFE08A).withValues(alpha: .45),
              const Color(0x00FFE08A),
            ],
            const [0, .35, 1],
          ),
      );
      canvas.drawCircle(sun, 10.5, Paint()..color = const Color(0xFFFFD55E));
      canvas.drawCircle(
        sun,
        10.5,
        Paint()
          ..color = const Color(0xFFFFF3C4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.restore();
    }
    canvas.restore();
    // Ground under the horizon.
    canvas.drawRect(
      Rect.fromLTWH(0, horizon, width, groundHeight),
      Paint()..color = palette.ground,
    );
    canvas.drawLine(
      Offset(0, horizon),
      Offset(width, horizon),
      Paint()
        ..color = ink.withValues(alpha: .35)
        ..strokeWidth = 1,
    );
    canvas.restore();

    // Marks and labels, drawn unmirrored at their mirrored places.
    if (labels.length != 6) return;
    final labelXs = spreadSkyLabels(
      [for (final stop in timeline.stops) _x(stop, width)],
      width,
      46 * labelScale,
    );
    for (var index = 0; index < 6; index++) {
      final stop = timeline.stops[index];
      final lx = _x(stop, width);
      final x = rtl ? width - lx : lx;
      final labelX = rtl ? width - labelXs[index] : labelXs[index];
      final next = index == nextIndex;
      final sunrise = index == 1;
      final passed = allPassed ? index != 0 : minute >= stop;
      final opacity = next ? 1.0 : (passed ? .6 : .9);
      final mark = Offset(x, horizon);
      if (next) {
        canvas.drawCircle(mark, 6.5, Paint()..color = _gold);
        canvas.drawCircle(
          mark,
          6.5,
          Paint()
            ..color = ink.withValues(alpha: .5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      } else {
        final radius = sunrise ? 2.6 : 3.6;
        canvas.drawCircle(
          mark,
          radius,
          Paint()
            ..color = ink.withValues(alpha: opacity)
            ..style = passed ? PaintingStyle.fill : PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
      }
      if (evenly && sunrise) continue;
      final color = next && palette.darkness < .5
          ? const Color(0xFFFFD98A)
          : ink.withValues(alpha: opacity);
      _label(
        canvas,
        labels[index],
        Offset(labelX, horizon + 6),
        10.5 * labelScale,
        next ? FontWeight.w700 : FontWeight.w400,
        color,
      );
      _label(
        canvas,
        clocks[index],
        Offset(labelX, horizon + 6 + 13 * labelScale),
        12.5 * labelScale,
        next ? FontWeight.w700 : FontWeight.w600,
        color,
        numeric: true,
      );
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset top,
    double size,
    FontWeight weight,
    Color color, {
    bool numeric = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: labelStyle.copyWith(
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: 1.1,
          letterSpacing: 0,
          fontFeatures: numeric ? const [FontFeature.tabularFigures()] : null,
        ),
      ),
      textDirection: numeric
          ? TextDirection.ltr
          : (rtl ? TextDirection.rtl : TextDirection.ltr),
      maxLines: 1,
    )..layout();
    painter.paint(canvas, Offset(top.dx - painter.width / 2, top.dy));
    painter.dispose();
  }

  @override
  bool shouldRepaint(SkyPainter old) =>
      old.minute != minute ||
      old.palette != palette ||
      old.labels != labels ||
      old.clocks != clocks ||
      old.nextIndex != nextIndex ||
      old.allPassed != allPassed ||
      old.rtl != rtl ||
      old.evenly != evenly ||
      old.groundHeight != groundHeight;
}
