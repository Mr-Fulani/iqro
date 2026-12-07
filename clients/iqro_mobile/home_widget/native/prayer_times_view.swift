// Installed by tool/generate_prayer_widget.dart. Edit the template in home_widget/native.
//
// Left: the time of the current prayer on the sky of that part of the day.
// Middle: its name, the "now" mark and the system countdown to the next event
// (the next prayer or the sunrise). Right: the day's timetable, current row marked.
struct PrayerTimesHomeWidgetEntryView: View {
  var entry: Provider.Entry
  @Environment(\.colorScheme) private var colorScheme
  private var data: PrayerTimesData { entry.data }
  private var palette: PrayerWidgetPalette { PrayerWidgetPalette.of(colorScheme) }
  private var target: Date? {
    guard let raw = data.nextEpoch, let millis = Double(raw) else { return nil }
    return Date(timeIntervalSince1970: millis / 1000)
  }
  private var rtl: Bool { data.locale == "ar" }
  private var scene: PrayerSkyScene { PrayerSkyScene.of(data.period) }

  var body: some View {
    GeometryReader { geometry in
      let gap: CGFloat = geometry.size.width < 310 ? 7 : 9
      let clockWidth = geometry.size.width * 0.255
      // A narrow widget (iPhone SE) gives the timetable a little more of its width.
      let scheduleWidth = geometry.size.width * (geometry.size.width < 310 ? 0.435 : 0.41)
      if target == nil {
        VStack(alignment: .leading, spacing: 10) {
          Image(systemName: "sun.max.fill").font(.system(size: 25))
            .foregroundColor(palette.timer)
          Text(data.dateLocation?.isEmpty == false ? data.dateLocation! : setupMessage)
            .font(.system(size: 15, weight: .medium)).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      } else {
        HStack(spacing: gap) {
          ZStack {
            PrayerClockSky(scene: scene)
            VStack(spacing: 0) {
              Text(data.nextHour ?? "—")
              Text(data.nextMinute ?? "—")
            }
            .font(.system(size: geometry.size.height * 0.45, weight: .light).monospacedDigit()).minimumScaleFactor(0.65).lineLimit(1)
            .foregroundColor(scene.ink)
            .shadow(color: Color.black.opacity(scene.darkInk ? 0 : 0.35), radius: 2, y: 1)
            .padding(.vertical, 2)
            .environment(\.layoutDirection, .leftToRight)
          }
          .frame(width: clockWidth)
          .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("\(data.nextHour ?? ""):\(data.nextMinute ?? "")")

          VStack(spacing: 0) {
            Text(data.nextName ?? "")
              .font(.system(size: 22, weight: .regular))
              .lineLimit(1).minimumScaleFactor(0.55)
            Spacer(minLength: 3)
            status
            Spacer(minLength: 3)
            Text(data.nextLabel ?? "")
              .font(.system(size: 14)).foregroundColor(palette.muted)
              .lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 3)
            countdown
              .font(.system(size: 22, weight: .bold).monospacedDigit())
              .foregroundColor(palette.timer)
              .lineLimit(1).minimumScaleFactor(0.55)
              .environment(\.layoutDirection, .leftToRight)
          }
          .padding(.vertical, 4)
          .frame(maxWidth: .infinity)
          Rectangle().fill(palette.line).frame(width: 1)
          VStack(spacing: 0) {
            prayerRow("fajr", data.fajrLabel, data.fajrTime)
            prayerRow("sunrise", data.sunriseLabel, data.sunriseTime)
            prayerRow("dhuhr", data.dhuhrLabel, data.dhuhrTime)
            prayerRow("asr", data.asrLabel, data.asrTime)
            prayerRow("maghrib", data.maghribLabel, data.maghribTime)
            prayerRow("isha", data.ishaLabel, data.ishaTime)
          }.frame(width: scheduleWidth)
        }
      }
    }
    .foregroundColor(palette.text)
    .environment(\.locale, Locale(identifier: data.locale ?? "ru"))
    .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
    .applyContainerBackground(palette.surface)
    .widgetURL(URL(string: "iqro://open/prayer?homeWidget"))
  }

  /// "now" on the accent plate; between sunrise and Dhuhr no prayer is
  /// current, so the sunrise is marked as passed, without the plate.
  @ViewBuilder private var status: some View {
    let text = data.status ?? ""
    if data.period == "sunrise" {
      Text(text).font(.system(size: 13).italic()).foregroundColor(palette.muted)
        .lineLimit(1).minimumScaleFactor(0.6)
    } else if !text.isEmpty {
      Text(text).font(.system(size: 13, weight: .bold)).foregroundColor(palette.onAccent)
        .lineLimit(1).minimumScaleFactor(0.6)
        .padding(.horizontal, 12).padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.accent))
    }
  }

  @ViewBuilder private var countdown: some View {
    if let target = target, target > entry.date {
      if #available(iOSApplicationExtension 16.0, macOS 13.0, *) {
        Text(timerInterval: entry.date...target, countsDown: true)
          .multilineTextAlignment(.center)
      } else {
        Text(target, style: .timer).multilineTextAlignment(.center)
      }
    } else { Text("—") }
  }

  private var setupMessage: String {
    switch data.locale {
    case "ar": return "افتح IQRO واختر موقعك"
    case "tr": return "IQRO'yu açın ve konumunuzu seçin"
    case "en": return "Open IQRO and choose your location"
    default: return "Откройте IQRO и выберите местоположение"
    }
  }

  private func prayerRow(_ code: String, _ name: String?, _ time: String?) -> some View {
    let current = code == data.period
    let sunrise = code == "sunrise"
    let font = Font.system(size: 14, weight: current ? .bold : .regular)
    return HStack(spacing: 3) {
      Text(name ?? "—")
        .font(sunrise ? font.italic() : font)
        .lineLimit(1).minimumScaleFactor(0.65)
      Spacer(minLength: 2)
      Text(time ?? "—").font(sunrise ? font.monospacedDigit().italic() : font.monospacedDigit())
        .lineLimit(1).minimumScaleFactor(0.8)
        .environment(\.layoutDirection, .leftToRight)
    }
    .foregroundColor(sunrise && !current ? palette.muted : palette.text)
    .padding(.horizontal, 6)
    .frame(maxHeight: .infinity)
    .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
      .fill(current ? palette.accent : Color.clear))
    .accessibilityElement(children: .combine)
  }
}

/// The app's own colours (lib/core/theme/iqro_theme.dart): surface, onSurface,
/// outline, primaryContainer with its text, and secondary. The same values as
/// Android's res/values[-night]/home_widget_prayer_colors.xml.
struct PrayerWidgetPalette {
  let surface: Color
  let line: Color
  let text: Color
  let muted: Color
  let accent: Color
  let onAccent: Color
  let timer: Color

  static func of(_ scheme: ColorScheme) -> PrayerWidgetPalette {
    scheme == .dark
      ? PrayerWidgetPalette(
        surface: Color(hex: 0x10221D), line: Color(hex: 0x30443D), text: Color(hex: 0xF2F2EA),
        muted: Color(hex: 0xA3B1AB), accent: Color(hex: 0x0C5847), onAccent: Color(hex: 0xC4F4E4),
        timer: Color(hex: 0xE7C27D))
      : PrayerWidgetPalette(
        surface: Color(hex: 0xFFFDF8), line: Color(hex: 0xDCD8CE), text: Color(hex: 0x17201D),
        muted: Color(hex: 0x5F6B66), accent: Color(hex: 0xD9EEE7), onAccent: Color(hex: 0x063E33),
        timer: Color(hex: 0x8A5F17))
  }
}

private extension Color {
  init(hex: UInt32) {
    self.init(
      red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
}

/// The tile's sky for the event shown on it, in the colours of Home's sky
/// (lib/features/home/home_sky_card.dart). Mirrors Android's prayer_sky_*.xml.
struct PrayerSkyScene {
  let sky: [UInt32]
  /// Centre and radius of the sun in the 90 × 140 design box; nil at night.
  let sun: (x: CGFloat, y: CGFloat, radius: CGFloat)?
  let sunColor: UInt32
  let glowColor: UInt32
  let stars: Double
  let moon: Bool
  let hill: UInt32
  let hillOpacity: (far: Double, near: Double)
  let darkInk: Bool

  var ink: Color { darkInk ? Color(hex: 0x08293A) : .white }

  /// "day" and "night" come from data stored by the earlier design.
  static func of(_ period: String?) -> PrayerSkyScene {
    switch period {
    case "fajr":
      return PrayerSkyScene(sky: [0x1E2A58, 0x6B5A90, 0xF0A06C], sun: (45, 112, 18), sunColor: 0xF7B27A,
        glowColor: 0xFFD9A0, stars: 0.55, moon: false, hill: 0x18122E, hillOpacity: (0.45, 0.8), darkInk: false)
    case "sunrise":
      return PrayerSkyScene(sky: [0x3C8DCB, 0xA9D3EC, 0xF8DDB0], sun: (30, 84, 17), sunColor: 0xFFD45A,
        glowColor: 0xFFF3C4, stars: 0, moon: false, hill: 0xFFFFFF, hillOpacity: (0.45, 0.7), darkInk: true)
    case "asr":
      return PrayerSkyScene(sky: [0x3C8DCB, 0x8CC6EA, 0xF3E6C8], sun: (63, 66, 17), sunColor: 0xFFD45A,
        glowColor: 0xFFF3C4, stars: 0, moon: false, hill: 0xFFFFFF, hillOpacity: (0.45, 0.7), darkInk: true)
    case "maghrib":
      return PrayerSkyScene(sky: [0x3B3974, 0xC7607A, 0xF6B067], sun: (45, 106, 20), sunColor: 0xF58A4B,
        glowColor: 0xFFD9A0, stars: 0.15, moon: false, hill: 0x301022, hillOpacity: (0.45, 0.8), darkInk: false)
    case "isha", "night":
      return PrayerSkyScene(sky: [0x060E23, 0x101B40, 0x24315F], sun: nil, sunColor: 0, glowColor: 0,
        stars: 1, moon: true, hill: 0x000000, hillOpacity: (0.3, 0.5), darkInk: false)
    default:
      return PrayerSkyScene(sky: [0x3C8DCB, 0x8CC6EA, 0xDCEFF8], sun: (45, 34, 17), sunColor: 0xFFD45A,
        glowColor: 0xFFF3C4, stars: 0, moon: false, hill: 0xFFFFFF, hillOpacity: (0.45, 0.7), darkInk: true)
    }
  }
}

private struct PrayerClockSky: View {
  let scene: PrayerSkyScene
  private static let stars: [(CGFloat, CGFloat, CGFloat)] = [
    (16, 18, 1.2), (34, 9, 0.9), (70, 14, 1.1), (79, 40, 0.9), (12, 52, 0.9), (52, 28, 0.8), (26, 36, 0.8),
  ]

  var body: some View {
    GeometryReader { geo in
      let sx = geo.size.width / 90
      let sy = geo.size.height / 140
      ZStack {
        LinearGradient(
          gradient: Gradient(stops: [
            .init(color: Color(hex: scene.sky[0]), location: 0),
            .init(color: Color(hex: scene.sky[1]), location: 0.55),
            .init(color: Color(hex: scene.sky[2]), location: 1),
          ]), startPoint: .top, endPoint: .bottom)
        if scene.stars > 0 {
          Path { path in
            for (x, y, r) in Self.stars {
              path.addEllipse(in: CGRect(x: (x - r) * sx, y: y * sy - r * sx, width: 2 * r * sx, height: 2 * r * sx))
            }
          }.fill(Color.white.opacity(scene.stars))
        }
        if let sun = scene.sun {
          disc(sun.x, sun.y, sun.radius * 1.45, sx, sy).fill(Color(hex: scene.glowColor).opacity(0.28))
          disc(sun.x, sun.y, sun.radius, sx, sy).fill(Color(hex: scene.sunColor))
        }
        if scene.moon {
          disc(52, 34, 24, sx, sy).fill(Color(hex: 0xE8EAF0).opacity(0.10))
          Path { path in
            path.move(to: CGPoint(x: 58 * sx, y: 34 * sy - 16 * sx))
            path.addArc(center: CGPoint(x: 58 * sx, y: 34 * sy), radius: 16 * sx,
              startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
            path.addArc(center: CGPoint(x: 70 * sx, y: 34 * sy), radius: 20 * sx,
              startAngle: .degrees(126.87), endAngle: .degrees(233.13), clockwise: false)
            path.closeSubpath()
          }.fill(Color(hex: 0xE8EAF0))
        }
        hill([(-10, 112), (14, 126), (42, 104), (69, 82), (103, 88)], sx, sy)
          .fill(Color(hex: scene.hill).opacity(scene.hillOpacity.far))
        hill([(-10, 100), (21, 88), (53, 116), (71, 132), (103, 112)], sx, sy)
          .fill(Color(hex: scene.hill).opacity(scene.hillOpacity.near))
      }.clipped()
    }.accessibilityHidden(true)
  }

  private func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ sx: CGFloat, _ sy: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: (x - r) * sx, y: y * sy - r * sx, width: 2 * r * sx, height: 2 * r * sx))
  }

  /// Two quadratic curves over the ground, as in the Android vector.
  private func hill(_ p: [(CGFloat, CGFloat)], _ sx: CGFloat, _ sy: CGFloat) -> Path {
    func point(_ index: Int) -> CGPoint { CGPoint(x: p[index].0 * sx, y: p[index].1 * sy) }
    return Path { path in
      path.move(to: point(0))
      path.addQuadCurve(to: point(2), control: point(1))
      path.addQuadCurve(to: point(4), control: point(3))
      path.addLine(to: CGPoint(x: 103 * sx, y: 145 * sy))
      path.addLine(to: CGPoint(x: -10 * sx, y: 145 * sy))
      path.closeSubpath()
    }
  }
}

/// Mirrors PrayerTimesWidgetSchedule.kt: shows the entry for the next prayer that
/// has not begun yet, so a late or exhausted timeline never counts down to a past one.
/// After Isha this is still today's entry, aiming at tomorrow's Fajr.
enum PrayerTimesSchedule {
  static func activeValues(_ entries: [(date: Date, values: [String: Any])], at date: Date) -> [String: Any] {
    func target(_ values: [String: Any]) -> Date? {
      guard let raw = values["nextEpoch"] as? String, let millis = Double(raw) else { return nil }
      return Date(timeIntervalSince1970: millis / 1000)
    }
    guard let next = entries.compactMap({ target($0.values) }).filter({ $0 > date }).min() else {
      return entries.last(where: { $0.date <= date })?.values ?? [:]
    }
    let candidates = entries.filter { target($0.values) == next }
    return (candidates.last(where: { $0.date <= date }) ?? candidates.first)?.values ?? [:]
  }
}
