from django.db import migrations, models

from quran_backend.modules.quran.search_text import translation_search_text


def fill_search_text(apps, schema_editor):  # noqa: ARG001
    """Build the search form of every translated ayah (about 6 thousand rows a translation)."""
    AyahTranslation = apps.get_model("translations", "AyahTranslation")
    batch = []
    for row in AyahTranslation.objects.only("id", "text").iterator(chunk_size=1_000):
        row.text_search = translation_search_text(row.text)
        batch.append(row)
        if len(batch) == 1_000:
            AyahTranslation.objects.bulk_update(batch, ["text_search"])
            batch = []
    if batch:
        AyahTranslation.objects.bulk_update(batch, ["text_search"])


class Migration(migrations.Migration):
    dependencies = [
        ("translations", "0001_initial"),
    ]

    operations = [
        migrations.AddField(
            model_name="ayahtranslation",
            name="text_search",
            field=models.TextField(blank=True, editable=False),
        ),
        migrations.RunPython(fill_search_text, migrations.RunPython.noop),
    ]
