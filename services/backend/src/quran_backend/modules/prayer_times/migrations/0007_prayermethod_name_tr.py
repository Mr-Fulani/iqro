"""Turkish names of the calculation methods.

The app and the site are in four languages, and the catalog had the method names
in three. A name is not part of a configuration checksum, so the release and the
ids clients hold stay as they are.
"""

from __future__ import annotations

from django.db import migrations, models

NAMES_TR = {
    "muslim-world-league": "Dünya İslam Birliği",
    "egyptian": "Mısır Genel Ölçme Kurumu",  # noqa: RUF001
    "karachi": "Karaçi İslami İlimler Üniversitesi",
    "umm-al-qura": "Ümmü'l-Kurâ Üniversitesi, Mekke",
    "dubai": "Dubai",
    "moonsighting-committee": "Hilal Gözlem Komitesi",
    "north-america": "ISNA / Kuzey Amerika",
    "kuwait": "Kuveyt",
    "qatar": "Katar",
}


def fill_turkish_names(apps, _schema_editor) -> None:
    method_model = apps.get_model("prayer_times", "PrayerMethod")
    for code, name in NAMES_TR.items():
        method_model.objects.filter(code=code, name_tr="").update(name_tr=name)


class Migration(migrations.Migration):
    dependencies = [("prayer_times", "0006_release_tzdb_2026e")]

    operations = [
        migrations.AddField(
            model_name="prayermethod",
            name="name_tr",
            field=models.CharField(blank=True, default="", max_length=255),
        ),
        migrations.RunPython(fill_turkish_names, migrations.RunPython.noop),
    ]
