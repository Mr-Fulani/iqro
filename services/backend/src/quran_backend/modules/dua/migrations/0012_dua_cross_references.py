import json
from pathlib import Path

from django.db import migrations
from django.db.models import Q


def inline_referenced_translations(apps, schema_editor):  # noqa: ARG001
    """Show the translation where the book only pointed to another du'a.

    The Russian edition prints the meaning of the Ayat al-Kursi and of the three
    last surahs once (entries 71 and 70) and writes «the translation is given in
    du'a №71» where they come again: the morning and evening adhkar and the
    words before sleep. A card shows one du'a, so the reader found no meaning
    there. The data file repeats the text of entries 70 and 71 as they stand.

    A row is changed only while it still holds the reference, so a later edit
    in the admin is kept.
    """

    snapshot_path = Path(__file__).resolve().parents[1] / "data" / "dua_cross_references_v1.json"
    snapshot = json.loads(snapshot_path.read_text(encoding="utf-8"))
    translation_model = apps.get_model("dua", "DuaEntryTranslation")
    for item in snapshot["entries"]:
        translation_model.objects.filter(
            Q(meaning_text__contains=item["reference"]) | Q(note__contains=item["reference"]),
            language_code=item["language"],
            entry__source_number=item["source_number"],
            entry__collection_version__collection__slug=snapshot["collection"],
            entry__collection_version__version=snapshot["version"],
        ).update(meaning_text=item["meaning_text"], note=item["note"])


class Migration(migrations.Migration):
    dependencies = [
        ("dua", "0011_dua_chapter_headings_fix"),
    ]

    operations = [
        migrations.RunPython(inline_referenced_translations, migrations.RunPython.noop),
    ]
