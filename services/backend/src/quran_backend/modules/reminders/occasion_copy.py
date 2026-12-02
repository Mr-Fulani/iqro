# ruff: noqa: RUF001 - Cyrillic, Arabic and Turkish letters are intended.
"""Notification words of the occasion reminders, in the site's languages."""

from __future__ import annotations

from quran_backend.modules.reminders.models import ReminderOccasion

# The same words as the app's notifications (reminder_notification_copy.dart).
OCCASION_MESSAGES: dict[str, dict[str, tuple[str, str]]] = {
    "ru": {
        ReminderOccasion.FRIDAY_KAHF: (
            "Сура «Аль-Кахф»",
            "Пятница — время прочитать суру «Аль-Кахф».",
        ),
        ReminderOccasion.FRIDAY_LAST_HOUR: (
            "Последний час пятницы",
            "До Магриба час — время, когда дуа принимается.",
        ),
        ReminderOccasion.FRIDAY_SALAWAT: (
            "Салават Пророку ﷺ",
            "Аллахумма салли ‘аля Мухаммад.",
        ),
    },
    "en": {
        ReminderOccasion.FRIDAY_KAHF: (
            "Surah al-Kahf",
            "It is Friday: time to read Surah al-Kahf.",
        ),
        ReminderOccasion.FRIDAY_LAST_HOUR: (
            "The last hour of Friday",
            "An hour before Maghrib: a time when du‘a is answered.",
        ),
        ReminderOccasion.FRIDAY_SALAWAT: (
            "Salawat upon the Prophet ﷺ",
            "Allahumma salli ‘ala Muhammad.",
        ),
    },
    "ar": {
        ReminderOccasion.FRIDAY_KAHF: ("سورة الكهف", "إنه يوم الجمعة: وقت قراءة سورة الكهف."),
        ReminderOccasion.FRIDAY_LAST_HOUR: (
            "آخر ساعة من الجمعة",
            "ساعة قبل المغرب: وقت ترجى فيه إجابة الدعاء.",
        ),
        ReminderOccasion.FRIDAY_SALAWAT: ("الصلاة على النبي ﷺ", "اللهم صل على محمد."),
    },
    "tr": {
        ReminderOccasion.FRIDAY_KAHF: ("Kehf Suresi", "Bugün cuma: Kehf Suresi'ni okuma vakti."),
        ReminderOccasion.FRIDAY_LAST_HOUR: (
            "Cumanın son saati",
            "Akşamdan bir saat önce: duaların kabul edildiği vakit.",
        ),
        ReminderOccasion.FRIDAY_SALAWAT: (
            "Peygamberimize ﷺ salavat",
            "Allahümme salli ala Muhammed.",
        ),
    },
}
