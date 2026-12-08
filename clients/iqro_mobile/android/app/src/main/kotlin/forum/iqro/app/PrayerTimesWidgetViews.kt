package forum.iqro.app

import android.content.Context
import android.graphics.Typeface
import android.os.SystemClock
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StyleSpan
import android.view.View
import android.widget.RemoteViews
import androidx.compose.ui.unit.DpSize

/** Uses the host's Chronometer so countdown ticks don't wake the Flutter app. */
internal object PrayerTimesWidgetViews {
    /**
     * The tile's picture: the sky, the sun or the moon in one of three places
     * ([sunSlot]: 0 top, 1 middle, 2 bottom), the ground, and the colour of
     * the digits over it.
     */
    internal data class Sky(
        val drawable: Int, val sun: Int, val sunSlot: Int, val hills: Int, val ink: Int)

    private const val INK_ON_DARK_SKY = 0xFFFFFFFF.toInt()
    private const val INK_ON_DAY_SKY = 0xFF08293A.toInt()

    /**
     * [period] is the event on the tile. "day" and "night" come from data
     * stored by the earlier design, which had those two pictures only.
     */
    internal fun sky(period: String?): Sky = when (period) {
        "fajr" -> Sky(R.drawable.prayer_sky_fajr, R.drawable.prayer_sun_fajr, 2,
            R.drawable.prayer_hills_dawn, INK_ON_DARK_SKY)
        "sunrise" -> Sky(R.drawable.prayer_sky_sunrise, R.drawable.prayer_sun_sunrise, 2,
            R.drawable.prayer_hills_day, INK_ON_DAY_SKY)
        "asr" -> Sky(R.drawable.prayer_sky_asr, R.drawable.prayer_sun_asr, 1,
            R.drawable.prayer_hills_day, INK_ON_DAY_SKY)
        "maghrib" -> Sky(R.drawable.prayer_sky_maghrib, R.drawable.prayer_sun_maghrib, 2,
            R.drawable.prayer_hills_sunset, INK_ON_DARK_SKY)
        "isha", "night" -> Sky(R.drawable.prayer_sky_isha, R.drawable.prayer_sun_isha, 0,
            R.drawable.prayer_hills_night, INK_ON_DARK_SKY)
        else -> Sky(R.drawable.prayer_sky_dhuhr, R.drawable.prayer_sun_dhuhr, 0,
            R.drawable.prayer_hills_day, INK_ON_DAY_SKY)
    }

    private val codes = listOf("fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha")

    fun create(context: Context, data: PrayerTimesData, size: DpSize): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.prayer_times_widget)
        HomeWidgetCard.fit(context, views, R.id.prayer_widget_frame, size)
        val rtl = data.locale == "ar"
        views.setInt(R.id.prayer_widget_root, "setLayoutDirection",
            if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
        val labels = listOf(data.fajrLabel, data.sunriseLabel, data.dhuhrLabel,
            data.asrLabel, data.maghribLabel, data.ishaLabel)
        val times = listOf(data.fajrTime, data.sunriseTime, data.dhuhrTime,
            data.asrTime, data.maghribTime, data.ishaTime)
        val rowIds = listOf(R.id.fajr_row, R.id.sunrise_row, R.id.dhuhr_row,
            R.id.asr_row, R.id.maghrib_row, R.id.isha_row)
        val nameIds = listOf(R.id.fajr_name, R.id.sunrise_name, R.id.dhuhr_name,
            R.id.asr_name, R.id.maghrib_name, R.id.isha_name)
        val timeIds = listOf(R.id.fajr_time, R.id.sunrise_time, R.id.dhuhr_time,
            R.id.asr_time, R.id.maghrib_time, R.id.isha_time)
        codes.forEachIndexed { index, code ->
            // The colours stay the launcher's (light or dark); the current row
            // gets the accent plate and bold text.
            val current = code == data.period
            views.setInt(rowIds[index], "setBackgroundResource",
                if (current) R.drawable.prayer_widget_now else 0)
            views.setTextViewText(nameIds[index], emphasised(labels[index] ?: "—", current))
            views.setTextViewText(timeIds[index], emphasised(times[index] ?: "—", current))
        }
        val sky = sky(data.period)
        views.setInt(R.id.prayer_clock, "setBackgroundResource", sky.drawable)
        listOf(R.id.prayer_sun_top, R.id.prayer_sun_middle, R.id.prayer_sun_bottom)
            .forEachIndexed { slot, id ->
                views.setViewVisibility(id, if (slot == sky.sunSlot) View.VISIBLE else View.GONE)
                if (slot == sky.sunSlot) views.setImageViewResource(id, sky.sun)
            }
        views.setImageViewResource(R.id.prayer_hills, sky.hills)
        views.setTextViewText(R.id.next_hour, data.nextHour ?: "—")
        views.setTextViewText(R.id.next_minute, data.nextMinute ?: "—")
        views.setTextColor(R.id.next_hour, sky.ink)
        views.setTextColor(R.id.next_minute, sky.ink)
        views.setTextViewText(R.id.next_name, data.nextName ?: "")
        // Between sunrise and Dhuhr no prayer is current: the sunrise is shown
        // as passed, without the accent plate.
        val passed = data.period == "sunrise"
        val status = data.status.orEmpty()
        views.setTextViewText(R.id.status_now, status)
        views.setTextViewText(R.id.status_passed, status)
        views.setViewVisibility(R.id.status_now,
            if (!passed && status.isNotEmpty()) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.status_passed, if (passed) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.countdown_label, data.nextLabel ?: "")
        val target = data.nextEpoch?.toLongOrNull()
        val hasSchedule = target != null
        views.setViewVisibility(R.id.prayer_content, if (hasSchedule) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.prayer_empty, if (hasSchedule) View.GONE else View.VISIBLE)
        val setupMessage = when (data.locale) {
            "ar" -> "افتح IQRO واختر موقعك"
            "tr" -> "IQRO'yu açın ve konumunuzu seçin"
            "en" -> "Open IQRO and choose your location"
            else -> "Откройте IQRO и выберите местоположение"
        }
        views.setTextViewText(R.id.prayer_empty, data.dateLocation?.takeIf { it.isNotEmpty() } ?: setupMessage)
        val remaining = PrayerTimesWidgetSchedule.remainingMillis(target, System.currentTimeMillis())
        views.setBoolean(R.id.prayer_countdown, "setCountDown", true)
        views.setChronometer(R.id.prayer_countdown, SystemClock.elapsedRealtime() + remaining,
            null, hasSchedule && remaining > 0L)
        return views
    }

    private fun emphasised(text: String, bold: Boolean): CharSequence =
        if (!bold) text else SpannableString(text).apply {
            setSpan(StyleSpan(Typeface.BOLD), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
}
