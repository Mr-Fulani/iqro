import json
from pathlib import Path

from django.db import migrations


def remove_glued_chapter_headings(apps, schema_editor):  # noqa: ARG001
    """Cut the next chapter's heading off the meanings it was glued to.

    The source-text parser kept a heading line that had lowercase words in it
    (a transliteration in brackets) as the end of the previous entry: chapter
    85 showed the heading of chapter 86 under its own du'a. The Turkish table
    of contents lost chapter 22 and split chapter 47 in two, so titles 22-47
    sat one chapter too early.

    A row is changed only while it still holds the parsed text, so a later edit
    in the admin is kept.
    """

    snapshot_path = (
        Path(__file__).resolve().parents[1] / "data" / "dua_chapter_headings_fix_v1.json"
    )
    snapshot = json.loads(snapshot_path.read_text(encoding="utf-8"))
    version_filter = {
        "collection_version__collection__slug": snapshot["collection"],
        "collection_version__version": snapshot["version"],
    }
    translation_model = apps.get_model("dua", "DuaEntryTranslation")
    category_translation_model = apps.get_model("dua", "DuaCategoryTranslation")

    for item in snapshot["entries"]:
        rows = translation_model.objects.filter(
            language_code=item["language"],
            entry__source_number=item["source_number"],
            **{f"entry__{key}": value for key, value in version_filter.items()},
        )
        heading = item["heading"]
        for row in rows:
            text = row.meaning_text.rstrip()
            if text.endswith(heading):
                row.meaning_text = text[: -len(heading)].rstrip()
                row.save(update_fields=("meaning_text", "updated_at"))

    for item in snapshot["category_titles"]:
        category_translation_model.objects.filter(
            language_code=item["language"],
            category__source_number=item["source_number"],
            title=item["from"],
            **{f"category__{key}": value for key, value in version_filter.items()},
        ).update(title=item["to"])


class Migration(migrations.Migration):
    dependencies = [
        ("dua", "0010_dua_text_without_brackets"),
    ]

    operations = [
        migrations.RunPython(remove_glued_chapter_headings, migrations.RunPython.noop),
    ]
