// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Placeholder SwiftUI widget.
//
// App Group ID used here: group.forum.iqro.app.widgets

import SwiftUI
import WidgetKit

struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> PrayerTimesHomeWidgetEntry {
    PrayerTimesHomeWidgetEntry(date: Date(), data: PrayerTimesData.fromUserDefaults(nil))
  }

  func getSnapshot(in context: Context, completion: @escaping (PrayerTimesHomeWidgetEntry) -> Void) {
    let prefs = UserDefaults(suiteName: "group.forum.iqro.app.widgets")
    let data = PrayerTimesData.fromUserDefaults(prefs)

    completion(PrayerTimesHomeWidgetEntry(date: Date(), data: data))

  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    let prefs = UserDefaults(suiteName: "group.forum.iqro.app.widgets")
    let timedEntries = PrayerTimesData.loadTimedEntries(prefs)
    let now = Date()
    var entries: [PrayerTimesHomeWidgetEntry] = [
      PrayerTimesHomeWidgetEntry(
        date: now,
        data: PrayerTimesData.fromUserDefaults(prefs, at: now, timedEntries: timedEntries)
      )
    ]
    for timedEntry in timedEntries where timedEntry.date > now {
      entries.append(
        PrayerTimesHomeWidgetEntry(
          date: timedEntry.date,
          data: PrayerTimesData.fromUserDefaults(prefs, at: timedEntry.date, timedEntries: timedEntries)
        )
      )
    }
    completion(Timeline(entries: entries, policy: .atEnd))

  }
}

struct PrayerTimesHomeWidgetEntry: TimelineEntry {
  let date: Date
  let data: PrayerTimesData
}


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

struct PrayerTimesHomeWidget: Widget {
  let kind: String = "PrayerTimesHomeWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: Provider()) { entry in
      PrayerTimesHomeWidgetEntryView(entry: entry)
    }
    .configurationDisplayName(NSLocalizedString("home_widget_prayer_times_label", comment: ""))
    .description(NSLocalizedString("home_widget_prayer_times_description", comment: ""))
    .supportedFamilies([.systemMedium])
  }
}

extension View {
  @ViewBuilder
  func applyContainerBackground<T: View>(_ backgroundView: T) -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      self.containerBackground(for: .widget) { backgroundView }
    } else {
      self.background(backgroundView)
    }
  }
}

struct PrayerTimesData {
  let title: String?
  let locale: String?
  let fajrLabel: String?
  let sunriseLabel: String?
  let dhuhrLabel: String?
  let asrLabel: String?
  let maghribLabel: String?
  let ishaLabel: String?
  let dateLocation: String?
  let nextLabel: String?
  let nextPrayer: String?
  let status: String?
  let nextName: String?
  let nextHour: String?
  let nextMinute: String?
  let nextEpoch: String?
  let period: String?
  let fajrTime: String?
  let sunriseTime: String?
  let dhuhrTime: String?
  let asrTime: String?
  let maghribTime: String?
  let ishaTime: String?

  static let paramPrefix = "home_widget.PrayerTimes"

  static func fromUserDefaults(
    _ defaults: UserDefaults?,
    at date: Date = Date(),
    timedEntries: [(date: Date, values: [String: Any])]? = nil
  ) -> PrayerTimesData {
    let timedValues = PrayerTimesSchedule.activeValues(timedEntries ?? loadTimedEntries(defaults), at: date)
    return PrayerTimesData(
      title: (defaults?.string(forKey: "\(paramPrefix).title") ?? "IQRO"),
      locale: (defaults?.string(forKey: "\(paramPrefix).locale") ?? "ru"),
      fajrLabel: defaults?.string(forKey: "\(paramPrefix).fajrLabel"),
      sunriseLabel: defaults?.string(forKey: "\(paramPrefix).sunriseLabel"),
      dhuhrLabel: defaults?.string(forKey: "\(paramPrefix).dhuhrLabel"),
      asrLabel: defaults?.string(forKey: "\(paramPrefix).asrLabel"),
      maghribLabel: defaults?.string(forKey: "\(paramPrefix).maghribLabel"),
      ishaLabel: defaults?.string(forKey: "\(paramPrefix).ishaLabel"),
      dateLocation: (timedValues["dateLocation"] as? String) ?? "",
      nextLabel: (timedValues["nextLabel"] as? String) ?? "",
      nextPrayer: (timedValues["nextPrayer"] as? String) ?? "",
      status: (timedValues["status"] as? String) ?? "",
      nextName: (timedValues["nextName"] as? String) ?? "",
      nextHour: (timedValues["nextHour"] as? String) ?? "—",
      nextMinute: (timedValues["nextMinute"] as? String) ?? "—",
      nextEpoch: (timedValues["nextEpoch"] as? String) ?? "",
      period: (timedValues["period"] as? String) ?? "day",
      fajrTime: (timedValues["fajrTime"] as? String) ?? "—",
      sunriseTime: (timedValues["sunriseTime"] as? String) ?? "—",
      dhuhrTime: (timedValues["dhuhrTime"] as? String) ?? "—",
      asrTime: (timedValues["asrTime"] as? String) ?? "—",
      maghribTime: (timedValues["maghribTime"] as? String) ?? "—",
      ishaTime: (timedValues["ishaTime"] as? String) ?? "—",
    )
  }

  fileprivate static func loadTimedEntries(_ defaults: UserDefaults?) -> [(date: Date, values: [String: Any])] {
    guard let path = defaults?.string(forKey: "\(paramPrefix).timedData") else { return [] }
    guard FileManager.default.fileExists(atPath: path) else { return [] }
    do {
      let raw = try Data(contentsOf: URL(fileURLWithPath: path))
      guard let json = try JSONSerialization.jsonObject(with: raw) as? [String: Any] else { return [] }
      var entries: [(date: Date, values: [String: Any])] = []
      for (key, value) in json {
        guard let millis = Double(key), let values = value as? [String: Any] else { continue }
        entries.append((date: Date(timeIntervalSince1970: millis / 1000), values: values))
      }
      entries.sort { $0.date < $1.date }
      return entries
    } catch {
      return []
    }
  }

  fileprivate static func activeTimedValues(_ entries: [(date: Date, values: [String: Any])], at date: Date) -> [String: Any] {
    var values: [String: Any] = [:]
    for entry in entries {
      if entry.date > date { break }
      values = entry.values
    }
    return values
  }
}

// Reading plan shares the existing WidgetKit extension and App Group.
private struct ReadingPlanData {
  let values: [String: Any]
  var locale: String { values["locale"] as? String ?? "ru" }
  func text(_ key: String) -> String { values[key] as? String ?? "—" }
  var validUntil: Date { Date(timeIntervalSince1970: ((values["validUntil"] as? NSNumber)?.doubleValue ?? 0) / 1000) }
  func isCurrent(at date: Date) -> Bool { values["isCurrent"] as? Bool == true && validUntil > date }
  var rows: [[String: String]] { values["rows"] as? [[String: String]] ?? [] }
  var progress: Double { min(100, max(0, (values["progress"] as? NSNumber)?.doubleValue ?? 0)) / 100 }
  // Selects the photograph of the palm stage behind the daily figures.
  var palmStage: Int { min(5, max(0, (values["palmStage"] as? NSNumber)?.intValue ?? 0)) }
  var emptyLabel: String { values["emptyLabel"] as? String ?? NSLocalizedString("home_widget_reading_plan_open", comment: "") }
  // After the published day ends the widget starts the next one itself (the
  // same goal, nothing read yet) instead of waiting for the app to be opened.
  func shown(at date: Date) -> ReadingPlanData {
    guard values["isCurrent"] as? Bool == true, validUntil <= date,
      let nextDay = values["nextDay"] as? [String: Any]
    else { return self }
    var merged = values.merging(nextDay) { _, next in next }
    merged["validUntil"] = Date.distantFuture.timeIntervalSince1970 * 1000
    return ReadingPlanData(values: merged)
  }
  static func load() -> ReadingPlanData {
    let prefs = UserDefaults(suiteName: "group.forum.iqro.app.widgets")
    guard let raw = prefs?.string(forKey: "home_widget.ReadingPlan.snapshot"),
      let data = raw.data(using: .utf8),
      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return ReadingPlanData(values: [:]) }
    return ReadingPlanData(values: json)
  }
}

private struct ReadingPlanEntry: TimelineEntry {
  let date: Date
  let data: ReadingPlanData
}

private struct ReadingPlanProvider: TimelineProvider {
  func placeholder(in context: Context) -> ReadingPlanEntry {
    ReadingPlanEntry(date: Date(), data: ReadingPlanData(values: [:]))
  }
  func getSnapshot(in context: Context, completion: @escaping (ReadingPlanEntry) -> Void) {
    let now = Date()
    completion(ReadingPlanEntry(date: now, data: ReadingPlanData.load().shown(at: now)))
  }
  func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingPlanEntry>) -> Void) {
    let data = ReadingPlanData.load()
    let now = Date()
    var entries = [ReadingPlanEntry(date: now, data: data.shown(at: now))]
    if data.validUntil > now {
      entries.append(ReadingPlanEntry(date: data.validUntil, data: data.shown(at: data.validUntil)))
    }
    completion(Timeline(entries: entries, policy: .after(max(now, data.validUntil).addingTimeInterval(21600))))
  }
}

private struct ReadingPlanView: View {
  let entry: ReadingPlanEntry
  @Environment(\.colorScheme) private var colorScheme
  private var data: ReadingPlanData { entry.data }
  // The card in the colours of the prayer times widget; the figures on the
  // palm photograph stay white, with the progress bar in the photograph's gold.
  private var palette: PrayerWidgetPalette { PrayerWidgetPalette.of(colorScheme) }
  private let gold = Color(red: 0.92, green: 0.78, blue: 0.46)
  var body: some View {
    GeometryReader { geo in
      if data.isCurrent(at: entry.date) {
        HStack(spacing: 10) {
          ZStack {
            // The palm stage's photograph, darker below for the white figures.
            Image("reading_plan_palm_bg_\(data.palmStage)").resizable().scaledToFill()
              .frame(width: geo.size.width * 0.255, height: geo.size.height)
              .clipped()
              .accessibilityLabel(Text(data.text("palmLabel")))
            LinearGradient(
              colors: [Color.black.opacity(0.25), Color.black.opacity(0.7)],
              startPoint: .top, endPoint: .bottom
            ).accessibilityHidden(true)
            VStack(spacing: 3) {
              Text(data.text("achieved"))
                .font(.system(size: 48, weight: .light).monospacedDigit())
                .lineLimit(1).minimumScaleFactor(0.45).layoutPriority(-1)
              Text(data.text("targetLine")).font(.system(size: 17).monospacedDigit())
                .lineLimit(1).minimumScaleFactor(0.7)
                .environment(\.layoutDirection, .leftToRight)
              Text(data.text("unit")).font(.system(size: 11))
                .lineLimit(1).minimumScaleFactor(0.7)
              GeometryReader { bar in
                ZStack(alignment: .leading) {
                  Capsule().fill(gold.opacity(0.22))
                  Capsule().fill(gold).frame(width: bar.size.width * data.progress)
                }
              }.frame(height: 3).padding(.top, 5)
            }.padding(8).foregroundColor(.white).shadow(color: .black.opacity(0.5), radius: 3)
          }.frame(width: geo.size.width * 0.255)
            .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
          VStack(spacing: 3) {
            Text(data.text("title")).font(.system(size: 21))
              .lineLimit(2).minimumScaleFactor(0.65).multilineTextAlignment(.center)
            Spacer(minLength: 4)
            Text(data.text("remainingLabel")).font(.system(size: 13))
              .foregroundColor(palette.muted)
              .lineLimit(1).minimumScaleFactor(0.7)
            Text(data.text("remaining"))
              .font(.system(size: 28, weight: .bold).monospacedDigit())
              .foregroundColor(palette.timer)
              .lineLimit(1).minimumScaleFactor(0.5)
            Text(data.text("unit")).font(.system(size: 11))
              .foregroundColor(palette.muted)
              .lineLimit(1).minimumScaleFactor(0.7)
          }.frame(maxWidth: .infinity)
          Rectangle().fill(palette.line).frame(width: 1)
          Link(destination: URL(string: "iqro://open/after-prayer?homeWidget")!) {
            VStack(spacing: 3) {
              Text(data.text("afterPrayerLabel")).font(.system(size: 12))
                .foregroundColor(palette.muted)
                .lineLimit(1).minimumScaleFactor(0.65)
                .frame(maxWidth: .infinity, alignment: .leading)
              ForEach(Array(data.rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 3) {
                  Text(row["label"] ?? "—").lineLimit(1).minimumScaleFactor(0.7)
                  Spacer(minLength: 2)
                  Text(row["value"] ?? "—").foregroundColor(palette.timer)
                    .font(.system(size: 14).monospacedDigit())
                    .lineLimit(1).minimumScaleFactor(0.7)
                }.font(.system(size: 14)).frame(maxHeight: .infinity)
              }
              Text(data.text("pageUnit")).font(.system(size: 10))
                .foregroundColor(palette.muted)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
          }.buttonStyle(.plain).frame(width: geo.size.width * 0.35)
        }
      } else {
        VStack(alignment: .leading, spacing: 10) {
          Image(systemName: "book.fill").font(.system(size: 26)).foregroundColor(palette.timer)
          Text(data.emptyLabel).font(.system(size: 16))
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      }
    }
    .foregroundColor(palette.text)
    .environment(\.locale, Locale(identifier: data.locale))
    .environment(\.layoutDirection, data.locale == "ar" ? .rightToLeft : .leftToRight)
    .applyContainerBackground(palette.surface)
    .widgetURL(URL(string: "iqro://open/plan?homeWidget"))
  }
}

struct ReadingPlanHomeWidget: Widget {
  let kind = "ReadingPlanHomeWidget"
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ReadingPlanProvider()) { entry in
      ReadingPlanView(entry: entry)
    }
    .configurationDisplayName(NSLocalizedString("home_widget_reading_plan_label", comment: ""))
    .description(NSLocalizedString("home_widget_reading_plan_description", comment: ""))
    .supportedFamilies([.systemMedium])
  }
}
