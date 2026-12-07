from django.db import migrations

from quran_backend.modules.quran.search_text import arabic_search_text, ayah_own_text


def fill_search_text(apps, schema_editor):  # noqa: ARG001
    """Rebuild the search form of every ayah (about 6 thousand rows a version)."""
    Ayah = apps.get_model("quran", "Ayah")
    batch = []
    rows = Ayah.objects.only("id", "number", "text_uthmani", "surah__number").select_related(
        "surah"
    )
    for ayah in rows.iterator(chunk_size=1_000):
        ayah.text_search = arabic_search_text(
            ayah_own_text(ayah.surah.number, ayah.number, ayah.text_uthmani)
        )
        batch.append(ayah)
        if len(batch) == 1_000:
            Ayah.objects.bulk_update(batch, ["text_search"])
            batch = []
    if batch:
        Ayah.objects.bulk_update(batch, ["text_search"])


class Migration(migrations.Migration):
    dependencies = [
        ("quran", "0007_canonical_page_mapping"),
    ]

    operations = [
        migrations.RunPython(fill_search_text, migrations.RunPython.noop),
    ]
