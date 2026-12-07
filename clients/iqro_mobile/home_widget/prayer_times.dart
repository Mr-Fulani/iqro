import 'package:home_widget_generator/home_widget_generator.dart';

// Data contract. Run dart run tool/generate_prayer_widget.dart to regenerate
// the bridge and install the native views with live system countdowns.
@HomeWidget(
  name: 'Время намаза',
  description: 'Текущий намаз, время до следующего и расписание дня',
  dartOutput: 'lib/core/widgets/prayer_times.home_widget.dart',
  widgetUrl: 'iqro://open/prayer',
  localization: HomeWidgetLocalization(
    defaultLocale: 'ru',
    supportedLocales: ['ru', 'en', 'ar', 'tr'],
    name: {'en': 'Prayer times', 'ar': 'أوقات الصلاة', 'tr': 'Namaz vakitleri'},
    description: {
      'en': 'Current prayer, time left until the next and the day\'s timetable',
      'ar': 'الصلاة الحالية والوقت المتبقي حتى التالية ومواقيت اليوم',
      'tr': 'Şimdiki vakit, sonrakine kalan süre ve günün vakitleri',
    },
  ),
  android: HomeWidgetAndroidConfiguration(
    // The receiver keeps this package when the build adds an application id
    // suffix (forum.iqro.app.test), so the bridge names it in full.
    packageName: 'forum.iqro.app',
    // 4×2 cells on launchers before Android 12 (70 × cells − 30 dp); newer
    // ones read targetCellWidth/Height. 140 dp made the widget 3 rows tall.
    minWidth: 250,
    minHeight: 110,
    minResizeWidth: 250,
    minResizeHeight: 110,
    targetCellWidth: 4,
    targetCellHeight: 2,
    resizeMode: HWAndroidResizeMode.horizontalAndVertical,
    updatePeriodMillis: 21600000,
    backgroundColor: HWColor.fixed(0xFF090909),
  ),
  iOS: HomeWidgetIOSConfiguration(
    groupId: 'group.forum.iqro.app.widgets',
    supportedFamilies: [HWWidgetFamily.systemMedium],
    backgroundColor: HWColor.fixed(0xFF090909),
  ),
  widget: HWDataOnly([
    HWString('title', defaultValue: 'IQRO'),
    HWString('locale', defaultValue: 'ru'),
    HWString('fajrLabel'),
    HWString('sunriseLabel'),
    HWString('dhuhrLabel'),
    HWString('asrLabel'),
    HWString('maghribLabel'),
    HWString('ishaLabel'),
    HWTimedData(HWString('dateLocation', defaultValue: '')),
    HWTimedData(HWString('nextLabel', defaultValue: '')),
    HWTimedData(HWString('nextPrayer', defaultValue: '')),
    HWTimedData(HWString('status', defaultValue: '')),
    HWTimedData(HWString('nextName', defaultValue: '')),
    HWTimedData(HWString('nextHour', defaultValue: '—')),
    HWTimedData(HWString('nextMinute', defaultValue: '—')),
    HWTimedData(HWString('nextEpoch', defaultValue: '')),
    HWTimedData(HWString('period', defaultValue: 'day')),
    HWTimedData(HWString('fajrTime', defaultValue: '—')),
    HWTimedData(HWString('sunriseTime', defaultValue: '—')),
    HWTimedData(HWString('dhuhrTime', defaultValue: '—')),
    HWTimedData(HWString('asrTime', defaultValue: '—')),
    HWTimedData(HWString('maghribTime', defaultValue: '—')),
    HWTimedData(HWString('ishaTime', defaultValue: '—')),
  ]),
)
class PrayerTimes {}
