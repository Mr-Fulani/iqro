from __future__ import annotations

import re
from copy import deepcopy
from typing import Any, cast
from urllib.parse import parse_qs, urlparse

import pytest
from django.contrib import admin
from django.contrib.postgres.indexes import GinIndex
from django.core.cache import caches
from django.core.exceptions import ValidationError
from django.test import RequestFactory
from django.urls import reverse
from django.utils import timezone
from rest_framework.request import Request
from rest_framework.test import APIClient, APIRequestFactory

from quran_backend.modules.accounts.models import User
from quran_backend.modules.core.privacy import PRIVATE_NO_STORE_CACHE_CONTROL
from quran_backend.modules.dua.importer import (
    DuaSnapshotError,
    bundled_full_snapshot_path,
    bundled_quran_supplications_snapshot_path,
    bundled_starter_snapshot_path,
    import_dua_snapshot,
    load_dua_snapshot,
    validate_dua_snapshot,
)
from quran_backend.modules.dua.models import (
    DuaAudioAsset,
    DuaCategory,
    DuaCategoryTranslation,
    DuaCollection,
    DuaCollectionVersion,
    DuaEntry,
    DuaEntryTimeVariant,
    DuaEntryTranslation,
    DuaEvidence,
    DuaFavorite,
    DuaPublicationStatus,
    DuaSourceEdition,
)
from quran_backend.modules.dua.pagination import DuaEntryCursorPagination
from quran_backend.modules.dua.selectors import published_dua_entries_for_keys
from quran_backend.modules.dua.throttling import DuaSearchRateThrottle


@pytest.mark.django_db
def test_seeded_dua_catalog_is_public_and_localized(api_client: APIClient) -> None:
    catalog = api_client.get("/api/v1/dua/collections?language=ru")
    categories = api_client.get("/api/v1/dua/categories?language=ru")
    entries = api_client.get("/api/v1/dua/entries?language=ru")

    assert catalog.status_code == 200
    assert catalog.json()[0]["slug"] == "hisn-al-muslim"
    assert catalog.json()[0]["version"] == "hisn-full-2026-08-28"
    assert catalog.json()[0]["category_count"] == 132
    assert catalog.json()[0]["entry_count"] == 267
    assert catalog.json()[0]["source"]["title"] == "Молитвы из Корана и Сунны"
    assert catalog["Cache-Control"].startswith("public")
    assert catalog["ETag"].startswith('W/"')

    assert categories.status_code == 200
    assert categories.json()[0]["collection"] == "hisn-al-muslim"
    assert categories.json()[0]["collection_title"] == "Молитвы из Корана и Сунны"
    assert categories.json()[0]["title"] == "Слова поминания при пробуждении ото сна"
    assert categories.json()[0]["entry_count"] == 4

    assert entries.status_code == 200
    first = entries.json()["results"][0]
    assert first["source_number"] == 1
    assert first["translation"]["language_code"] == "ru"
    assert first["translation"]["transliteration"].startswith("Аль-хамду")
    assert first["source"]["source_url"] == "https://islamhouse.com/ru/books/888254"
    assert first["evidence"][0]["verification_status"] == "source_only"
    assert first["audio"] == [
        {
            "id": str(
                DuaAudioAsset.objects.get(
                    collection_version__collection__slug="hisn-al-muslim",
                    source_number=1,
                ).id
            ),
            "language_code": "ar",
            "provider": "hisnmuslim",
            "reader_name": "Hamad Al-Duraihem",
            "reader_name_ar": "حمد الدريهم",
            "url": "https://www.hisnmuslim.com/audio/ar/1.mp3",
            "delivery_mode": "external",
            "content_type": "audio/mpeg",
            "size_bytes": 0,
            "checksum_sha256": "",
            "source_url": "https://hisnmuslim.com/",
            "rights_url": "",
            "rights_basis": "source_documented",
            "source_version": "hisnmuslim-audio-2026-08-29",
        }
    ]

    repeated_entry = DuaEntry.objects.get(
        collection_version__collection__active_version__isnull=False,
        collection_version__version="hisn-full-2026-08-28",
        source_number=106,
    )
    repeated = api_client.get(f"/api/v1/dua/entries/{repeated_entry.pk}?language=ru")
    assert repeated.status_code == 200
    assert repeated.json()["repetitions"] == 33
    assert repeated.json()["repetition_label"] == "33 · 33 · 34"

    cached = api_client.get(
        "/api/v1/dua/collections?language=ru",
        HTTP_IF_NONE_MATCH=catalog["ETag"],
    )
    assert cached.status_code == 304


def _hisn_entry(api_client: APIClient, source_number: int, language: str) -> dict[str, Any]:
    response = api_client.get(
        "/api/v1/dua/entries/resolve",
        {"collection": "hisn-al-muslim", "source_number": str(source_number), "language": language},
    )
    assert response.status_code == 200
    return cast(dict[str, Any], response.json())


@pytest.mark.django_db
def test_morning_and_evening_cards_get_their_own_reading_without_the_other_time(
    api_client: APIClient,
) -> None:
    """Chapter 27 keeps the book's notes; each adhkar card gets a reading without them."""

    # The book's own card reads the morning text; the evening wording is its note.
    source = _hisn_entry(api_client, 77, "ru")
    assert "вечер" not in source["translation"]["meaning_text"]
    assert "Вечером:" in source["translation"]["note"]
    assert "وإذا أمسى" not in source["arabic_text"]
    assert "وإذا أمسى" in _hisn_entry(api_client, 77, "ar")["translation"]["note"]

    morning = source["time_variants"]["morning"]
    evening = source["time_variants"]["evening"]
    assert "вечер" not in morning["meaning_text"]
    assert "в эту ночь" not in morning["meaning_text"]
    assert "утр" not in evening["meaning_text"]
    assert evening["meaning_text"].startswith("Мы дожили до вечера")
    assert "أمسى" not in morning["arabic_text"]
    assert "[" not in morning["arabic_text"]
    assert "[" not in evening["arabic_text"]
    assert evening["transliteration"].startswith("Амсайна")

    english = _hisn_entry(api_client, 89, "en")["time_variants"]
    assert "evening" not in english["morning"]["meaning_text"]
    assert "morning" not in english["evening"]["meaning_text"]
    assert english["evening"]["transliteration"].startswith("Amsayna")

    turkish = _hisn_entry(api_client, 90, "tr")["time_variants"]
    assert turkish["morning"]["meaning_text"].endswith("sabahlad\u0131k.")
    assert turkish["evening"]["meaning_text"].endswith("ak\u015famlad\u0131k.")

    # Arabic shows the du'a itself as its meaning.
    arabic = _hisn_entry(api_client, 78, "ar")["time_variants"]["evening"]
    assert arabic["meaning_text"] == arabic["arabic_text"]
    assert "الْمَصِيرُ" in arabic["arabic_text"]

    # Only a Russian note changes: the other languages keep the book's text.
    russian_only = _hisn_entry(api_client, 86, "ru")["time_variants"]
    assert russian_only["morning"]["note"].endswith("по три раза утром.")
    assert russian_only["evening"]["note"].endswith("по три раза вечером.")
    english_86 = _hisn_entry(api_client, 86, "en")
    assert english_86["time_variants"]["morning"] == {
        "arabic_text": english_86["arabic_text"],
        "meaning_text": english_86["translation"]["meaning_text"],
        "transliteration": english_86["translation"]["transliteration"],
        "note": english_86["translation"]["note"],
    }

    # A morning-only entry has only a morning reading; others have none.
    assert set(_hisn_entry(api_client, 93, "ru")["time_variants"]) == {"morning"}
    assert _hisn_entry(api_client, 79, "ru")["time_variants"] == {}
    assert _hisn_entry(api_client, 1, "ru")["time_variants"] == {}


@pytest.mark.django_db
def test_no_morning_or_evening_reading_mentions_the_other_time(api_client: APIClient) -> None:
    other_time = {
        "morning": ("вечер", "в эту ночь", "evening", "night", "akşam", "أمسى", "أمسي"),
        "evening": ("утр", "этот день", "morning", "this day", "sabahla", "أصبح"),
    }
    # The du'a 78 itself says «by You we reach the morning and the evening».
    own_words = {78}
    for language in ("ru", "en", "tr", "ar"):
        for source_number in range(75, 99):
            if source_number in own_words:
                continue
            variants = _hisn_entry(api_client, source_number, language)["time_variants"]
            for time_of_day, variant in variants.items():
                text = " ".join(variant.values())
                plain = re.sub("[\u064b-\u065f\u0670]", "", text)
                for word in other_time[time_of_day]:
                    assert word not in plain.lower(), (source_number, language, time_of_day, word)


@pytest.mark.django_db
def test_published_dua_texts_have_no_brackets() -> None:
    """The cards show the du'a, its transliteration, meaning and note without brackets.

    The ornamental Quran brackets around verses stay: they mark the quotation.
    """

    brackets = re.compile(r"[()\[\]{}]")
    published = {"collection_version__status": DuaPublicationStatus.PUBLISHED}
    for entry in DuaEntry.objects.filter(**published):
        assert not brackets.search(entry.arabic_text), entry
    entry_published = {f"entry__{key}": value for key, value in published.items()}
    for row in [
        *DuaEntryTranslation.objects.filter(**entry_published),
        *DuaEntryTimeVariant.objects.filter(**entry_published),
    ]:
        for field in ("arabic_text", "meaning_text", "transliteration", "note"):
            assert not brackets.search(getattr(row, field, "")), (row, field)


def _letters(text: str) -> str:
    return re.sub(r"[\W\d_]+", " ", text).strip().lower()


# «86. СЛОВА МОЛЬБЫ …», «107. O ПОЛЬЗЕ …» (the book writes a Latin O there).
_NUMBERED_HEADING = re.compile(r"(?:^|\s)\d{1,3}\.\s+[\"«]?[A-ZА-ЯЁ]+\s+[A-ZА-ЯЁ,]{3,}")  # noqa: RUF001
# «… YAPILAN DUÂ:», «… FAZÎLETİ2:», «TEŞEHHÜDDE — TAHIYYATTA — YAPILAN DUÂ:».
_TRAILING_CAPS_HEADING = re.compile(
    r"(?:[A-ZА-ЯЁÇĞİÖŞÜÂÎÛ][A-ZА-ЯЁÇĞİÖŞÜÂÎÛ'’\"/-]*[\s,—]+){2,}"  # noqa: RUF001
    r"[A-ZА-ЯЁÇĞİÖŞÜÂÎÛ'’\"]+\d?:$"  # noqa: RUF001
)


@pytest.mark.django_db
def test_no_dua_text_carries_the_heading_of_another_chapter() -> None:
    """A chapter's heading is its title, never the tail of a du'a in another chapter."""

    published = {"collection_version__status": DuaPublicationStatus.PUBLISHED}
    titles: dict[tuple[str, str], dict[int, str]] = {}
    for title_row in DuaCategoryTranslation.objects.filter(
        **{f"category__{key}": value for key, value in published.items()},
    ).select_related("category__collection_version__collection"):
        key = (title_row.category.collection_version.collection.slug, title_row.language_code)
        titles.setdefault(key, {})[title_row.category.source_number] = _letters(title_row.title)

    entry_published = {f"entry__{key}": value for key, value in published.items()}
    related = ("entry__category", "entry__collection_version__collection")
    rows = [
        *DuaEntryTranslation.objects.filter(**entry_published).select_related(*related),
        *DuaEntryTimeVariant.objects.filter(**entry_published).select_related(*related),
    ]
    assert rows
    for row in rows:
        collection = row.entry.collection_version.collection.slug
        own = row.entry.category.source_number
        for field in ("meaning_text", "transliteration", "note"):
            text = getattr(row, field)
            where = (collection, row.entry.source_number, row.language_code, field)
            assert not _NUMBERED_HEADING.search(text), where
            assert not _TRAILING_CAPS_HEADING.search(text.rstrip()), where
            plain = _letters(text)
            for number, title in titles.get((collection, row.language_code), {}).items():
                if number != own and len(title) >= 12:
                    assert title not in plain, (*where, number)


@pytest.mark.django_db
def test_chapter_85_and_86_each_keep_their_own_du_a(api_client: APIClient) -> None:
    expiation = _hisn_entry(api_client, 196, "ru")
    assert expiation["category"]["source_number"] == 85
    assert expiation["translation"]["meaning_text"].endswith(
        "прошу Тебя о прощении и приношу тебе своё покаяние!"  # noqa: RUF001
    )
    assert _hisn_entry(api_client, 196, "tr")["translation"]["meaning_text"].endswith(
        "sana tevbe ederim."
    )
    reply = _hisn_entry(api_client, 197, "ru")
    assert reply["category"]["source_number"] == 86
    assert reply["translation"]["meaning_text"] == "И тебя!"
    assert reply["arabic_text"] == "وَلَكَ"


@pytest.mark.django_db
def test_turkish_chapter_titles_sit_on_their_own_chapters(api_client: APIClient) -> None:
    response = api_client.get(
        "/api/v1/dua/categories", {"collection": "hisn-al-muslim", "language": "tr"}
    )
    assert response.status_code == 200
    titles = {item["source_number"]: item["title"] for item in response.json()}
    assert titles[21] == "TİLÂVET SECDESİNDE YAPILAN DUÂ"
    assert titles[22] == "TEŞEHHÜDDE (TAHIYYATTA) YAPILAN DUÂ"
    assert titles[23] == "TEŞEHHÜDDEN SONRA OKUNAN SALAVÂT"
    assert titles[26] == "İSTİHÂRE DUÂSI"
    assert titles[27] == "SABAH VE AKŞAM YAPILAN DUÂLAR"
    assert titles[47].startswith("ÇOCUĞU OLAN KİMSEYİ TEBRİK")
    assert titles[48] == "ÇOCUKLARIN KORUNMASI İÇİN YAPILAN DUÂ"
    assert len(set(titles.values())) == len(titles)


@pytest.mark.django_db
def test_bracketed_commentary_becomes_a_note_and_the_count_stays_with_the_counter(
    api_client: APIClient,
) -> None:
    russian = _hisn_entry(api_client, 92, "ru")
    assert russian["repetitions"] == 10
    assert not russian["arabic_text"].startswith("((")
    assert russian["translation"]["meaning_text"].endswith("Он всё может.")
    # The counter shows ten; the note keeps what it can't: once when lazy.
    assert "один раз" in russian["translation"]["note"]
    assert "عندَ الكَسَلِ" in _hisn_entry(api_client, 92, "ar")["translation"]["note"]
    # A count-only remark is gone, with nothing left for a note.
    seven = _hisn_entry(api_client, 83, "ru")
    assert seven["repetitions"] == 7
    assert seven["translation"]["note"] == ""
    assert "سَبْعَ" not in seven["arabic_text"]
    # The Ayat al-Kursi keeps its Quran brackets.
    assert "\ufd3f" in _hisn_entry(api_client, 75, "ru")["arabic_text"]


@pytest.mark.django_db
def test_a_card_carries_its_translation_instead_of_pointing_to_another_du_a(
    api_client: APIClient,
) -> None:
    """A card shows one du'a: «the translation is given in du'a №71» left it without one."""

    published = {"entry__collection_version__status": DuaPublicationStatus.PUBLISHED}
    for row in [
        *DuaEntryTranslation.objects.filter(**published),
        *DuaEntryTimeVariant.objects.filter(**published),
    ]:
        for field in ("meaning_text", "note"):
            assert "Перевод приведен" not in getattr(row, field), (row, field)

    # The Ayat al-Kursi of the adhkar reads as it does after the prayer (entry 71).
    after_prayer = _hisn_entry(api_client, 71, "ru")["translation"]
    ayah = after_prayer["meaning_text"].split('"аят Аль-Курси": ')[1]
    assert ayah.startswith("Аллах - нет бога, кроме Него")  # noqa: RUF001
    footnote = after_prayer["note"].split("\n")[0]
    for source_number in (75, 100):
        translation = _hisn_entry(api_client, source_number, "ru")["translation"]
        assert translation["meaning_text"] == f'Читать аят "Аль-Курси": {ayah}'
        assert translation["note"].split("\n")[:2] == ['Сура "Корова", аят 255.', footnote]  # noqa: RUF001
    assert "перед сном" in _hisn_entry(api_client, 100, "ru")["translation"]["note"]

    # The three surahs read as they do after the prayer (entry 70), three times.
    after_prayer = _hisn_entry(api_client, 70, "ru")["translation"]
    surahs = after_prayer["meaning_text"].split("по три раза: ")[1]
    three = _hisn_entry(api_client, 76, "ru")
    assert three["repetitions"] == 3
    assert three["translation"]["meaning_text"].endswith(f"суры: {surahs}")
    assert three["translation"]["note"] == after_prayer["note"]


@pytest.mark.django_db
def test_dua_audio_catalog_covers_every_published_entry() -> None:
    assets = DuaAudioAsset.objects.filter(
        collection__slug="hisn-al-muslim",
        is_active=True,
    )

    assert assets.count() == 267
    assert list(assets.values_list("source_number", flat=True)) == list(range(1, 268))
    assert assets.get(source_number=153).external_url.endswith("/153.mp3")


@pytest.mark.django_db
def test_dua_favorites_are_account_scoped_idempotent_and_removable(
    api_client: APIClient,
) -> None:
    user = User.objects.create_user()
    other_user = User.objects.create_user()
    detail_url = reverse(
        "dua-personal:favorite-detail",
        kwargs={"collection_slug": "hisn-al-muslim", "source_number": 1},
    )
    list_url = reverse("dua-personal:favorite-list")

    assert api_client.get(list_url).status_code == 401
    api_client.force_authenticate(user=user)
    created = api_client.put(detail_url, {"is_favorite": True}, format="json")
    repeated = api_client.put(detail_url, {"is_favorite": True}, format="json")
    listed = api_client.get(list_url)
    expanded = api_client.get(f"{list_url}?include=entry&language=ru")

    assert created.status_code == 200
    assert created.json()["is_favorite"] is True
    assert repeated.status_code == 200
    assert repeated.json()["id"] == created.json()["id"]
    assert listed.status_code == 200
    assert listed["Cache-Control"] == "private, no-store, max-age=0"
    assert listed.json()["results"] == [created.json()]
    expanded_favorite = expanded.json()["results"][0]
    assert expanded.status_code == 200
    assert expanded_favorite["collection"] == "hisn-al-muslim"
    assert expanded_favorite["entry"]["source_number"] == 1
    assert expanded_favorite["entry"]["category"]["title"] == (
        "Слова поминания при пробуждении ото сна"
    )
    assert expanded_favorite["entry"]["translation"]["language_code"] == "ru"
    assert expanded_favorite["entry"]["audio"][0]["url"].endswith("/1.mp3")
    assert DuaFavorite.objects.filter(user=user).count() == 1
    assert DuaFavorite.objects.filter(user=other_user).count() == 0

    invalid_include = api_client.get(f"{list_url}?include=everything")
    invalid_language = api_client.get(f"{list_url}?include=entry&language=de")
    assert invalid_include.status_code == 400
    assert invalid_language.status_code == 400

    removed = api_client.put(detail_url, {"is_favorite": False}, format="json")

    assert removed.status_code == 200
    assert removed.json()["is_favorite"] is False
    assert removed.json()["id"] is None
    assert DuaFavorite.objects.filter(user=user).count() == 0


@pytest.mark.django_db
def test_dua_favorite_rejects_unknown_published_entry(api_client: APIClient) -> None:
    api_client.force_authenticate(user=User.objects.create_user())
    response = api_client.put(
        reverse(
            "dua-personal:favorite-detail",
            kwargs={"collection_slug": "hisn-al-muslim", "source_number": 999},
        ),
        {"is_favorite": True},
        format="json",
    )

    assert response.status_code == 404
    assert response.content_type == "application/problem+json"


@pytest.mark.django_db
def test_withdrawn_dua_favorite_lists_without_entry_and_remains_removable(
    api_client: APIClient,
) -> None:
    user = User.objects.create_user()
    other_user = User.objects.create_user()
    collection = DuaCollection.objects.get(slug="hisn-al-muslim")
    assert collection.active_version is not None
    detail_url = reverse(
        "dua-personal:favorite-detail",
        kwargs={"collection_slug": collection.slug, "source_number": 267},
    )
    list_url = reverse("dua-personal:favorite-list")

    api_client.force_authenticate(user=user)
    created = api_client.put(detail_url, {"is_favorite": True}, format="json")
    DuaFavorite.objects.create(
        user=other_user,
        collection=collection,
        source_number=267,
    )
    collection.active_version.status = DuaPublicationStatus.WITHDRAWN
    collection.active_version.save(update_fields=("status", "updated_at"))
    collection.active_version = None
    collection.save(update_fields=("active_version", "updated_at"))

    expanded = api_client.get(f"{list_url}?include=entry&language=en")
    removed = api_client.put(detail_url, {"is_favorite": False}, format="json")
    repeated = api_client.put(detail_url, {"is_favorite": False}, format="json")
    unavailable_add = api_client.put(detail_url, {"is_favorite": True}, format="json")

    assert created.status_code == 200
    assert expanded.status_code == 200
    assert expanded["Cache-Control"] == PRIVATE_NO_STORE_CACHE_CONTROL
    assert expanded.json()["results"] == [{**created.json(), "entry": None}]
    assert removed.status_code == 200
    assert removed.json()["is_favorite"] is False
    assert repeated.status_code == 200
    assert repeated.json()["is_favorite"] is False
    assert unavailable_add.status_code == 404
    assert not DuaFavorite.objects.filter(user=user).exists()
    assert DuaFavorite.objects.filter(user=other_user).exists()


@pytest.mark.django_db
def test_favorite_entry_expansion_uses_exact_collection_number_pairs(
    api_client: APIClient,
) -> None:
    snapshot = deepcopy(load_dua_snapshot(bundled_starter_snapshot_path()))
    snapshot["collection"]["slug"] = "second-dua-collection"
    snapshot["version"] = "second-dua-v1"
    import_dua_snapshot(snapshot, publish=True)

    keys = {("hisn-al-muslim", 1), ("second-dua-collection", 9)}
    selected = published_dua_entries_for_keys("en", keys)
    assert {
        (entry.collection_version.collection.slug, entry.source_number) for entry in selected
    } == keys

    user = User.objects.create_user()
    for collection_slug, source_number in keys:
        DuaFavorite.objects.create(
            user=user,
            collection=DuaCollection.objects.get(slug=collection_slug),
            source_number=source_number,
        )
    api_client.force_authenticate(user=user)
    response = api_client.get("/api/v1/me/dua-favorites?include=entry&language=en")

    assert response.status_code == 200
    assert {
        (item["entry"]["collection"], item["entry"]["source_number"])
        for item in response.json()["results"]
    } == keys


@pytest.mark.django_db
def test_dua_entries_support_locale_category_search_and_detail(api_client: APIClient) -> None:
    filtered = api_client.get("/api/v1/dua/entries?language=tr&category=leaving-home&q=tevekkül")

    assert filtered.status_code == 200
    assert len(filtered.json()["results"]) == 1
    item = filtered.json()["results"][0]
    assert item["slug"] == "leaving-home-trust"
    assert item["category"]["title"] == "Evden çıkarken yapılan dua"  # noqa: RUF001
    assert item["translation"]["language_code"] == "tr"
    assert item["translation"]["transliteration"] == ""

    detail = api_client.get(f"/api/v1/dua/entries/{item['id']}?language=en")
    assert detail.status_code == 200
    assert detail.json()["translation"]["meaning_text"].startswith("In the name of Allah")
    assert detail.json()["source"]["language_code"] == "en"


@pytest.mark.django_db
def test_dua_search_never_matches_a_translation_from_another_locale(
    api_client: APIClient,
) -> None:
    collection = DuaCollection.objects.get(slug="hisn-al-muslim")
    entry = DuaEntry.objects.get(
        collection_version=collection.active_version,
        source_number=1,
    )
    english_meaning = "englishmeaningneedleonly"
    english_category = "englishcategoryneedleonly"
    russian_meaning = "русскийтексттолькоэтойлокали"
    russian_category = "русскаякатегориятолькоэтойлокали"
    DuaEntryTranslation.objects.filter(entry=entry, language_code="en").update(
        meaning_text=english_meaning
    )
    DuaEntryTranslation.objects.filter(entry=entry, language_code="ru").update(
        meaning_text=russian_meaning
    )
    DuaCategoryTranslation.objects.filter(category=entry.category, language_code="en").update(
        title=english_category
    )
    DuaCategoryTranslation.objects.filter(category=entry.category, language_code="ru").update(
        title=russian_category
    )

    english_meaning_result = api_client.get(
        "/api/v1/dua/entries",
        {"language": "ru", "q": english_meaning},
    )
    english_category_result = api_client.get(
        "/api/v1/dua/entries",
        {"language": "ru", "q": english_category},
    )
    russian_meaning_result = api_client.get(
        "/api/v1/dua/entries",
        {"language": "ru", "q": russian_meaning},
    )
    russian_category_result = api_client.get(
        "/api/v1/dua/entries",
        {"language": "ru", "q": russian_category},
    )

    assert english_meaning_result.status_code == 200
    assert english_meaning_result.json()["results"] == []
    assert english_category_result.status_code == 200
    assert english_category_result.json()["results"] == []
    assert russian_meaning_result.status_code == 200
    assert [item["id"] for item in russian_meaning_result.json()["results"]] == [str(entry.id)]
    assert russian_category_result.status_code == 200
    assert str(entry.id) in {item["id"] for item in russian_category_result.json()["results"]}


@pytest.mark.django_db
def test_dua_search_rejects_single_character_query(api_client: APIClient) -> None:
    response = api_client.get(
        "/api/v1/dua/entries",
        {"language": "ru", "q": "x"},
    )

    assert response.status_code == 400
    assert "q" in response.json()["field_errors"]


@pytest.mark.django_db
def test_dua_search_throttle_hashes_ip_skips_browse_and_returns_private_429(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    throttle_cache = caches["throttling"]
    throttle_cache.clear()
    monkeypatch.setattr(DuaSearchRateThrottle, "get_rate", lambda _self: "1/minute")
    # A fixed window resets on the minute; pin the clock mid-window so both
    # searches always share it.
    monkeypatch.setattr(DuaSearchRateThrottle, "timer", lambda _self: 1_800_000_030.0)
    remote_address = "203.0.113.91"
    request = Request(
        APIRequestFactory().get(
            "/api/v1/dua/entries",
            {"language": "en", "q": "sleep"},
            REMOTE_ADDR=remote_address,
        )
    )
    key = DuaSearchRateThrottle().get_cache_key(request, object())
    assert key is not None
    assert remote_address not in key
    assert "sleep" not in key
    assert re.fullmatch(r"throttle_dua_search_[0-9a-f]{64}", key)

    client = APIClient(REMOTE_ADDR=remote_address)
    browse_first = client.get("/api/v1/dua/entries?language=en&page_size=1")
    browse_second = client.get("/api/v1/dua/entries?language=en&page_size=1")
    first_search = client.get("/api/v1/dua/entries?language=en&q=sleep&page_size=1")
    limited = client.get("/api/v1/dua/entries?language=en&q=morning&page_size=1")

    assert browse_first.status_code == 200
    assert browse_second.status_code == 200
    assert first_search.status_code == 200
    assert limited.status_code == 429
    assert limited["Cache-Control"] == PRIVATE_NO_STORE_CACHE_CONTROL
    assert limited["Pragma"] == "no-cache"
    assert limited.json()["code"] == "dua_search_rate_limited"
    assert int(limited["Retry-After"]) >= 1
    throttle_cache.clear()


@pytest.mark.django_db
def test_dua_category_count_includes_only_entries_available_in_locale(
    api_client: APIClient,
) -> None:
    collection = DuaCollection.objects.get(slug="hisn-al-muslim")
    category = DuaCategory.objects.get(
        collection_version=collection.active_version,
        source_number=1,
    )
    total_entries = category.entries.count()
    entry_without_russian = category.entries.order_by("source_number").first()
    assert entry_without_russian is not None
    DuaEntryTranslation.objects.filter(
        entry=entry_without_russian,
        language_code="ru",
    ).delete()

    russian = api_client.get(
        "/api/v1/dua/categories",
        {"language": "ru", "collection": "hisn-al-muslim"},
    )
    english = api_client.get(
        "/api/v1/dua/categories",
        {"language": "en", "collection": "hisn-al-muslim"},
    )

    assert russian.status_code == 200
    russian_category = next(item for item in russian.json() if item["id"] == str(category.id))
    assert russian_category["entry_count"] == total_entries - 1
    assert english.status_code == 200
    english_category = next(item for item in english.json() if item["id"] == str(category.id))
    assert english_category["entry_count"] == total_entries

    DuaCategoryTranslation.objects.filter(category=category, language_code="ru").delete()
    missing_category_locale = api_client.get(
        "/api/v1/dua/categories",
        {"language": "ru", "collection": "hisn-al-muslim"},
    )
    assert str(category.id) not in {item["id"] for item in missing_category_locale.json()}


@pytest.mark.django_db
def test_dua_cursor_uses_unique_position_without_offset(api_client: APIClient) -> None:
    response = api_client.get(
        "/api/v1/dua/entries",
        {"language": "en", "page_size": 1},
    )

    assert response.status_code == 200
    payload = response.json()
    assert payload["next"] is not None
    cursor_token = parse_qs(urlparse(payload["next"]).query)["cursor"][0]
    cursor_request = Request(APIRequestFactory().get("/", {"cursor": cursor_token}))
    cursor = DuaEntryCursorPagination().decode_cursor(cursor_request)
    assert cursor.offset == 0
    assert cursor.position == payload["results"][0]["id"]


def test_dua_search_fields_declare_postgresql_trigram_indexes() -> None:
    indexes = {
        index.name: index
        for model in (DuaEntry, DuaEntryTranslation, DuaCategoryTranslation)
        for index in model._meta.indexes
        if isinstance(index, GinIndex)
    }

    assert {
        name: (tuple(index.fields), tuple(index.opclasses)) for name, index in indexes.items()
    } == {
        "dua_entry_arabic_trgm_gin": (("arabic_text",), ("gin_trgm_ops",)),
        "dua_entry_meaning_trgm_gin": (("meaning_text",), ("gin_trgm_ops",)),
        "dua_entry_translit_trgm_gin": (("transliteration",), ("gin_trgm_ops",)),
        "dua_category_title_trgm_gin": (("title",), ("gin_trgm_ops",)),
    }


@pytest.mark.django_db
def test_dua_collection_filter_disambiguates_duplicate_category_slugs(
    api_client: APIClient,
) -> None:
    def create_collection(
        collection_slug: str,
        version_name: str,
        entry_slug: str,
        meaning: str,
    ) -> tuple[DuaCategory, DuaEntry]:
        collection = DuaCollection.objects.create(slug=collection_slug)
        version = DuaCollectionVersion.objects.create(
            collection=collection,
            version=version_name,
            checksum_sha256=collection_slug.ljust(64, "a"),
            status=DuaPublicationStatus.PUBLISHED,
            category_count=1,
            entry_count=1,
            published_at=timezone.now(),
        )
        collection.active_version = version
        collection.save(update_fields=("active_version", "updated_at"))
        category = DuaCategory.objects.create(
            collection_version=version,
            source_number=1,
            slug="shared-mobile-category",
            sort_order=1,
        )
        DuaCategoryTranslation.objects.create(
            category=category,
            language_code="en",
            title=f"Category from {collection_slug}",
        )
        entry = DuaEntry.objects.create(
            collection_version=version,
            category=category,
            source_number=1,
            slug=entry_slug,
            arabic_text="دعاء",
            repetitions=1,
            sort_order=1,
        )
        DuaEntryTranslation.objects.create(
            entry=entry,
            language_code="en",
            meaning_text=meaning,
        )
        return category, entry

    first_category, first_entry = create_collection(
        "mobile-first",
        "first-v1",
        "first-entry",
        "First collection meaning",
    )
    _, second_entry = create_collection(
        "mobile-second",
        "second-v1",
        "second-entry",
        "Second collection meaning",
    )

    categories = api_client.get("/api/v1/dua/categories?language=en&collection=mobile-first")
    scoped = api_client.get(
        "/api/v1/dua/entries?language=en&collection=mobile-first&category=shared-mobile-category"
    )
    category_only = api_client.get(
        "/api/v1/dua/entries?language=en&category=shared-mobile-category&page_size=100"
    )

    assert categories.status_code == 200
    assert categories.json() == [
        {
            "id": str(first_category.id),
            "collection": "mobile-first",
            "collection_title": "mobile-first",
            "collection_version": "first-v1",
            "source_number": 1,
            "slug": "shared-mobile-category",
            "title": "Category from mobile-first",
            "entry_count": 1,
        }
    ]
    assert scoped.status_code == 200
    assert [item["id"] for item in scoped.json()["results"]] == [str(first_entry.id)]
    assert scoped.json()["results"][0]["collection"] == "mobile-first"
    assert category_only.status_code == 200
    assert {item["id"] for item in category_only.json()["results"]} == {
        str(first_entry.id),
        str(second_entry.id),
    }


@pytest.mark.django_db
@pytest.mark.parametrize(
    ("path", "field"),
    [
        ("/api/v1/dua/categories?language=en&collection=not%20a%20slug", "collection"),
        (f"/api/v1/dua/entries?language=en&collection={'a' * 101}", "collection"),
    ],
)
def test_dua_collection_filter_rejects_invalid_slug(
    api_client: APIClient,
    path: str,
    field: str,
) -> None:
    response = api_client.get(path)

    assert response.status_code == 400
    assert field in response.json()["field_errors"]


@pytest.mark.django_db
def test_dua_api_rejects_unsupported_language_and_hides_drafts(api_client: APIClient) -> None:
    collection = DuaCollection.objects.create(slug="editorial-draft")
    DuaCollectionVersion.objects.create(
        collection=collection,
        version="draft-1",
        checksum_sha256="f" * 64,
    )

    invalid = api_client.get("/api/v1/dua/entries?language=de")
    catalog = api_client.get("/api/v1/dua/collections?language=en")

    assert invalid.status_code == 400
    assert "language" in invalid.json()["field_errors"]
    assert [item["slug"] for item in catalog.json()] == [
        "hisn-al-muslim",
        "supplications-from-quran",
    ]


@pytest.mark.django_db
def test_dua_admin_freezes_published_catalog_and_allows_new_draft_version() -> None:
    operator = User.objects.create_superuser("dua-admin@example.test")
    request = RequestFactory().get("/admin/dua/")
    request.user = operator
    collection = DuaCollection.objects.get(slug="hisn-al-muslim")
    version = collection.active_version
    assert version is not None
    category = DuaCategory.objects.filter(collection_version=version).first()
    entry = DuaEntry.objects.filter(collection_version=version).first()
    source = DuaSourceEdition.objects.filter(collection_version=version).first()
    audio = DuaAudioAsset.objects.filter(collection=collection, is_active=True).first()
    assert category is not None
    assert entry is not None
    assert source is not None
    assert audio is not None
    category_translation = DuaCategoryTranslation.objects.filter(category=category).first()
    entry_translation = DuaEntryTranslation.objects.filter(entry=entry).first()
    evidence = DuaEvidence.objects.filter(entry=entry).first()
    time_variant = DuaEntryTimeVariant.objects.filter(entry__collection_version=version).first()
    assert category_translation is not None
    assert entry_translation is not None
    assert evidence is not None
    assert time_variant is not None

    published_objects = (
        collection,
        version,
        source,
        category,
        category_translation,
        entry,
        entry_translation,
        evidence,
        time_variant,
    )
    for obj in published_objects:
        model_admin = admin.site._registry[type(obj)]
        readonly = set(model_admin.get_readonly_fields(request, obj))
        assert {field.name for field in obj._meta.fields} <= readonly
        assert model_admin.has_delete_permission(request, obj) is False
        assert "delete_selected" not in model_admin.get_actions(request)

    audio_admin = admin.site._registry[DuaAudioAsset]
    audio_readonly = set(audio_admin.get_readonly_fields(request, audio))
    assert {field.name for field in audio._meta.fields} - {"is_active"} <= audio_readonly
    assert "is_active" not in audio_readonly
    assert audio_admin.has_delete_permission(request, audio) is False
    assert "delete_selected" not in audio_admin.get_actions(request)

    draft_version = DuaCollectionVersion.objects.create(
        collection=collection,
        version="next-admin-draft",
        checksum_sha256="a" * 64,
    )
    draft_category = DuaCategory.objects.create(
        collection_version=draft_version,
        source_number=1,
        slug="draft-category",
        sort_order=1,
    )
    draft_entry = DuaEntry.objects.create(
        collection_version=draft_version,
        category=draft_category,
        source_number=1,
        slug="draft-entry",
        arabic_text="دعاء",
        sort_order=1,
    )
    version_admin = admin.site._registry[DuaCollectionVersion]
    category_admin = admin.site._registry[DuaCategory]

    assert "version" not in version_admin.get_readonly_fields(request, draft_version)
    assert "status" in version_admin.get_readonly_fields(request, draft_version)
    assert version_admin.has_delete_permission(request, draft_version) is True
    assert "slug" not in category_admin.get_readonly_fields(request, draft_category)
    assert category_admin.has_delete_permission(request, draft_category) is True
    assert "active_version" in admin.site._registry[DuaCollection].get_readonly_fields(
        request, collection
    )

    draft_parent_choices = (
        (DuaSourceEdition, "collection_version", draft_version.id, version.id),
        (DuaCategory, "collection_version", draft_version.id, version.id),
        (DuaEntry, "collection_version", draft_version.id, version.id),
        (DuaCategoryTranslation, "category", draft_category.id, category.id),
        (DuaEntryTranslation, "entry", draft_entry.id, entry.id),
        (DuaEvidence, "entry", draft_entry.id, entry.id),
        (DuaEntryTimeVariant, "entry", draft_entry.id, entry.id),
    )
    for model, parent_field, draft_parent_id, published_parent_id in draft_parent_choices:
        form = admin.site._registry[model].get_form(request)
        allowed_parent_ids = set(
            form.base_fields[parent_field].queryset.values_list("id", flat=True)
        )
        assert draft_parent_id in allowed_parent_ids
        assert published_parent_id not in allowed_parent_ids


@pytest.mark.django_db
def test_dua_snapshot_import_is_idempotent_and_checksum_protected() -> None:
    snapshot = load_dua_snapshot(bundled_full_snapshot_path())

    result = import_dua_snapshot(snapshot, publish=True)

    assert result.created is False
    assert result.published is True
    assert result.category_count == 132
    assert result.entry_count == 267
    assert result.audio_count == 267

    modified = deepcopy(snapshot)
    modified["sources"][0]["title"] = "Changed after publication"
    with pytest.raises(DuaSnapshotError, match="different checksum"):
        import_dua_snapshot(modified, publish=True)


@pytest.mark.django_db
def test_dua_snapshot_import_publishes_new_version_and_resolves_canonical_entry(
    api_client: APIClient,
) -> None:
    collection = DuaCollection.objects.get(slug="hisn-al-muslim")
    old_entry = DuaEntry.objects.get(
        collection_version=collection.active_version,
        source_number=1,
    )
    snapshot = load_dua_snapshot(bundled_starter_snapshot_path())
    snapshot["version"] = "hisn-starter-test-v2"

    result = import_dua_snapshot(snapshot, publish=True)

    collection.refresh_from_db()
    previous = DuaCollectionVersion.objects.get(version="hisn-full-2026-08-28")
    assert result.created is True
    assert result.published is True
    assert collection.active_version is not None
    assert collection.active_version.version == "hisn-starter-test-v2"
    assert previous.status == DuaPublicationStatus.WITHDRAWN
    assert DuaEntry.objects.filter(collection_version=collection.active_version).count() == 10

    old_detail = api_client.get(f"/api/v1/dua/entries/{old_entry.id}?language=en")
    resolved = api_client.get(
        "/api/v1/dua/entries/resolve",
        {"language": "en", "collection": "hisn-al-muslim", "source_number": 1},
    )
    assert old_detail.status_code == 404
    assert resolved.status_code == 200
    assert resolved.json()["id"] != str(old_entry.id)
    assert resolved.json()["collection"] == "hisn-al-muslim"
    assert resolved.json()["collection_version"] == "hisn-starter-test-v2"
    assert resolved.json()["source_number"] == 1
    assert resolved.json()["audio"] == []


@pytest.mark.django_db
@pytest.mark.parametrize(
    "query",
    [
        {},
        {"collection": "not a slug", "source_number": 1},
        {"collection": "hisn-al-muslim", "source_number": 0},
        {"collection": "hisn-al-muslim", "source_number": 32768},
    ],
)
def test_dua_canonical_resolver_validates_identity(
    api_client: APIClient,
    query: dict[str, object],
) -> None:
    response = api_client.get("/api/v1/dua/entries/resolve", query)

    assert response.status_code == 400


@pytest.mark.django_db
def test_dua_canonical_resolver_hides_unknown_identity(api_client: APIClient) -> None:
    response = api_client.get(
        "/api/v1/dua/entries/resolve",
        {"language": "en", "collection": "hisn-al-muslim", "source_number": 32767},
    )

    assert response.status_code == 404
    assert response.json()["code"] == "not_found"


def test_dua_snapshot_requires_all_supported_languages() -> None:
    snapshot = load_dua_snapshot(bundled_full_snapshot_path())
    snapshot["entries"][0]["translations"] = snapshot["entries"][0]["translations"][:-1]

    with pytest.raises(DuaSnapshotError, match="missing translations: tr"):
        validate_dua_snapshot(snapshot)


def test_full_dua_snapshot_has_complete_numbering_and_locales() -> None:
    snapshot = load_dua_snapshot(bundled_full_snapshot_path())

    assert snapshot["version"] == "hisn-full-2026-08-28"
    assert [item["source_number"] for item in snapshot["categories"]] == list(range(1, 133))
    assert [item["source_number"] for item in snapshot["entries"]] == list(range(1, 268))
    assert all(
        {translation["language"] for translation in item["translations"]}
        == {"ar", "en", "ru", "tr"}
        for item in [*snapshot["categories"], *snapshot["entries"]]
    )
    assert snapshot["entries"][105]["repetition_label"] == "33 · 33 · 34"
    validate_dua_snapshot(snapshot)


@pytest.mark.django_db
@pytest.mark.parametrize("language", ["ar", "en", "ru", "tr"])
def test_seeded_quran_supplications_are_complete_localized_and_version_scoped(
    api_client: APIClient,
    language: str,
) -> None:
    catalog = api_client.get(f"/api/v1/dua/collections?language={language}")
    categories = api_client.get(
        f"/api/v1/dua/categories?language={language}&collection=supplications-from-quran"
    )
    entries = api_client.get(
        f"/api/v1/dua/entries?language={language}&collection=supplications-from-quran&page_size=100"
    )

    assert catalog.status_code == 200
    collection = next(item for item in catalog.json() if item["slug"] == "supplications-from-quran")
    assert collection["version"] == "jmapps-bd4eef1"
    assert collection["category_count"] == 1
    assert collection["entry_count"] == 54
    assert collection["source"]["author"] == ""
    assert collection["source"]["rights_url"] == ""
    assert collection["source"]["rights_basis"] == "iqro_owner_attested"
    assert categories.status_code == 200
    assert len(categories.json()) == 1
    assert categories.json()[0]["entry_count"] == 54
    assert entries.status_code == 200
    assert len(entries.json()["results"]) == 54

    first = entries.json()["results"][0]
    assert first["source_number"] == 1
    assert first["translation"]["language_code"] == language
    assert first["evidence"] == [
        {
            "kind": "quran",
            "provider": "JMApps",
            "source_name": "Supplications from the Quran",
            "source_reference": "2:126",
            "source_url": (
                "https://github.com/JMApps/supplications_from_quran/blob/"
                "bd4eef191bed5ac8ee64bb65dfd51477acc8206b/"
                "assets/databases/main_supplications.db"
            ),
            "grade": "",
            "external_id": "1",
            "verification_status": "source_only",
        }
    ]
    assert len(first["audio"]) == 1
    assert first["audio"][0]["delivery_mode"] == "external"
    assert first["audio"][0]["reader_name"] == ""
    assert first["audio"][0]["rights_basis"] == "iqro_owner_attested"
    assert first["audio"][0]["source_version"] == ("bd4eef191bed5ac8ee64bb65dfd51477acc8206b")
    assert first["audio"][0]["url"].endswith(
        "/bd4eef191bed5ac8ee64bb65dfd51477acc8206b/assets/audios/a_1.mp3"
    )


@pytest.mark.django_db
def test_quran_supplications_snapshot_import_is_idempotent() -> None:
    snapshot = load_dua_snapshot(bundled_quran_supplications_snapshot_path())

    first = import_dua_snapshot(snapshot, publish=True)
    second = import_dua_snapshot(snapshot, publish=True)

    assert first.created is False
    assert second.created is False
    assert second.published is True
    assert second.category_count == 1
    assert second.entry_count == 54
    assert second.audio_count == 54
    version = DuaCollectionVersion.objects.get(
        collection__slug="supplications-from-quran",
        version="jmapps-bd4eef1",
    )
    assert DuaAudioAsset.objects.filter(collection_version=version).count() == 54
    assert not DuaAudioAsset.objects.filter(
        collection_version__collection__slug="hisn-al-muslim",
        source_version="bd4eef191bed5ac8ee64bb65dfd51477acc8206b",
    ).exists()


def test_dua_snapshot_requires_explicit_basis_for_blank_rights_url() -> None:
    snapshot = deepcopy(load_dua_snapshot(bundled_quran_supplications_snapshot_path()))
    snapshot["sources"][0]["rights_basis"] = "source_documented"

    with pytest.raises(DuaSnapshotError, match="blank source rights_url"):
        validate_dua_snapshot(snapshot)

    snapshot = deepcopy(load_dua_snapshot(bundled_quran_supplications_snapshot_path()))
    snapshot["audio"][0]["rights_basis"] = "source_documented"
    with pytest.raises(DuaSnapshotError, match="blank audio rights_url"):
        validate_dua_snapshot(snapshot)


@pytest.mark.django_db
def test_unverified_managed_dua_audio_cannot_be_activated_or_exposed(
    api_client: APIClient,
) -> None:
    collection = DuaCollection.objects.get(slug="hisn-al-muslim")
    version = collection.active_version
    assert version is not None
    asset = DuaAudioAsset(
        collection_version=version,
        source_number=1,
        language_code="ar",
        provider="iqro",
        object_key="dua/test/unverified.mp3",
        content_type="audio/mpeg",
        checksum_sha256="a" * 64,
        source_url="https://example.test/source",
        rights_url="https://example.test/rights",
        source_version="test-v1",
        sort_order=2,
        is_active=False,
    )
    asset.save()
    asset.is_active = True

    with pytest.raises(ValidationError, match="stays private"):
        asset.save()

    response = api_client.get(
        "/api/v1/dua/entries/resolve",
        {"language": "en", "collection": "hisn-al-muslim", "source_number": 1},
    )
    assert response.status_code == 200
    assert all(item["delivery_mode"] == "external" for item in response.json()["audio"])
