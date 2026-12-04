# ruff: noqa: RUF001
"""The «Поделиться IQRO» message says what IQRO is — first the reading trainer — instead of «спокойный способ».

The app-invite campaign was filled in production with the app's former texts,
so its message spoke to the sender («Поделитесь…») although it goes to the
receiver. Only a copy still holding the former text changes: anything edited in
the admin since stays as it is. The app (shareBody) and the site
(profile.shareFallbackMessage, more.shareHint) carry the same new texts.
"""

from django.db import migrations
from django.db.models import F
from django.utils import timezone

FORMER = {
    "ru": "Поделитесь спокойным способом читать и слушать Коран.",
    "en": "Share a calm way to read and listen to the Quran.",
    "ar": "شارك طريقة هادئة لقراءة القرآن والاستماع إليه.",
    "tr": "Kur'an'ı okumak ve dinlemek için huzurlu bir yolu paylaşın.",
}

PLAIN = {
    "ru": "IQRO — тренажёр чтения Корана: читайте вслух, приложение проверяет. А ещё аудио, время намаза, ду’а и курсы.",
    "en": "IQRO — a Quran reading trainer: read aloud and the app checks your reading. Plus audio, prayer times, duas and courses.",
    "ar": "إقرأ — مدرّب لتلاوة القرآن: اقرأ بصوتك والتطبيق يتحقق من تلاوتك. ومعه التلاوات الصوتية ومواقيت الصلاة والأدعية والدورات.",
    "tr": "IQRO — Kur'an okuma eğitmeni: sesli okuyun, uygulama okumanızı kontrol etsin. Ayrıca sesli tilavet, namaz vakitleri, dualar ve kurslar.",
}


def _swap(apps, source, target):
    copy_model = apps.get_model("share_referrals", "ShareCampaignCopy")
    campaign_model = apps.get_model("share_referrals", "ShareCampaign")
    changed = set()
    for locale, text in source.items():
        copies = copy_model.objects.filter(locale=locale, message=text)
        changed.update(copies.values_list("campaign_id", flat=True))
        copies.update(message=target[locale], updated_at=timezone.now())
    # The apps keep the campaign by its version: a new one makes them fetch the text again.
    campaign_model.objects.filter(pk__in=changed).update(
        config_version=F("config_version") + 1,
        updated_at=timezone.now(),
    )


def forwards(apps, _schema_editor):
    _swap(apps, FORMER, PLAIN)


def backwards(apps, _schema_editor):
    _swap(apps, PLAIN, FORMER)


class Migration(migrations.Migration):
    dependencies = [
        ("share_referrals", "0002_alter_referralattribution_source_and_more"),
    ]

    operations = [migrations.RunPython(forwards, backwards)]
