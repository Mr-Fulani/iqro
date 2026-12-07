from __future__ import annotations

from typing import Any

import pytest
from django.core.cache import caches
from django.test import override_settings
from django.utils import timezone
from rest_framework.test import APIClient

from quran_backend.modules.quran.models import Ayah, Surah
from quran_backend.modules.quran.search_text import (
    arabic_highlights,
    arabic_query_tokens,
    arabic_search_text,
    arabic_word_forms,
    ayah_own_text,
    is_arabic_query,
    translation_highlights,
    translation_query_tokens,
    translation_search_text,
)
from quran_backend.modules.quran.search_throttling import QuranSearchRateThrottle
from quran_backend.modules.translations.models import (
    AyahTranslation,
    TranslationEdition,
    TranslationEditionVersion,
    TranslationPublicationStatus,
)

URL = "/api/v1/quran/editions/madani-hafs/search"
BASMALA = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"


@pytest.mark.parametrize(
    ("typed", "written"),
    [
        ("الرحمن", "ٱلرَّحْمَٰنِ"),
        ("الرحمان", "ٱلرَّحْمَٰنِ"),
        ("الكتاب", "ٱلْكِتَٰبُ"),
        ("العالمين", "ٱلْعَٰلَمِينَ"),
        ("السماوات", "ٱلسَّمَٰوَٰتِ"),
        ("السموات", "ٱلسَّمَٰوَٰتِ"),
        ("الصلاة", "ٱلصَّلَوٰةَ"),
        ("الزكاه", "ٱلزَّكَوٰةَ"),
        ("موسى", "مُوسَىٰ"),
        ("موسي", "مُوسَىٰٓ"),
        ("التوراة", "ٱلتَّوْرَىٰةَ"),
        ("هداهم", "هَدَىٰهُمْ"),
        ("الليل", "وَٱلَّيْلِ"),
        ("اللاتي", "وَٱلَّٰتِى"),
        ("شيئا", "شَيْـًٔا"),
        ("يسألونك", "يَسْـَٔلُونَكَ"),
        ("مسؤولا", "مَسْـُٔولًا"),
        ("الأفئدة", "ٱلْأَفْـِٔدَةِ"),
        ("الآن", "ٱلْـَٰٔنَ"),
        ("الآخرة", "ٱلْءَاخِرَةِ"),
        ("آمنوا", "ءَامَنُوا۟"),
        ("إبراهيم", "إِبْرَٰهِـۧمَ"),
        ("ابراهيم", "إِبْرَٰهِـۧمَ"),
        ("النبيين", "ٱلنَّبِيِّـۧنَ"),
        ("إسرائيل", "إِسْرَٰٓءِيلَ"),
        ("رؤوف", "لَرَءُوفٌ"),
        ("رءوف", "لَرَءُوفٌ"),
        ("به", "بِهِۦ"),
        ("داود", "دَاوُۥدَ"),
        ("داوود", "دَاوُۥدَ"),
        ("هؤلاء", "هَٰٓؤُلَآءِ"),
        ("أولئك", "أُو۟لَٰٓئِكَ"),
        ("الملائكة", "ٱلْمَلَٰٓئِكَةُ"),
        ("القرآن", "ٱلْقُرْءَانُ"),
        ("رحمة", "رَحْمَةً"),
        ("شيء", "شَىْءٍ"),
        # Vowelled, with a tatweel and from a Persian keyboard.
        ("ٱلرَّحْمَٰنِ", "ٱلرَّحْمَٰنِ"),
        ("الـرحـمن", "ٱلرَّحْمَٰنِ"),
        ("کتاب", "ٱلْكِتَٰبُ"),
    ],
)
def test_arabic_typed_on_a_keyboard_finds_the_mushaf_spelling(typed: str, written: str) -> None:
    (token,) = arabic_query_tokens(typed)
    assert any(token in form for form in arabic_word_forms(written))


@pytest.mark.parametrize(
    ("typed", "written"),
    [("الرحيم", "ٱلرَّحْمَٰنِ"), ("كاتب", "ٱلْكِتَٰبُ"), ("قال", "قُلْ"), ("عالم", "عَلِيمٌ")],
)
def test_arabic_search_does_not_blur_different_words(typed: str, written: str) -> None:
    (token,) = arabic_query_tokens(typed)
    assert not any(token in form for form in arabic_word_forms(written))


def test_arabic_search_text_and_whole_word_highlights() -> None:
    text = "ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ"
    assert arabic_search_text(text) == "الله لا اله الاه الا هو الحي القيوم"
    tokens = arabic_query_tokens("الحي   القيوم  و")
    assert tokens == ["الحي", "القيوم"]
    assert [text[start:end] for start, end in arabic_highlights(text, tokens)] == [
        "ٱلْحَىُّ",
        "ٱلْقَيُّومُ",
    ]
    assert is_arabic_query("سورة 2")
    assert not is_arabic_query("милость 2")


def test_basmala_before_a_first_ayah_is_not_part_of_it() -> None:
    assert ayah_own_text(92, 1, f"{BASMALA} وَٱلَّيْلِ إِذَا يَغْشَىٰ") == "وَٱلَّيْلِ إِذَا يَغْشَىٰ"
    assert ayah_own_text(1, 1, BASMALA) == BASMALA
    assert ayah_own_text(9, 1, "بَرَآءَةٌ مِّنَ ٱللَّهِ") == "بَرَآءَةٌ مِّنَ ٱللَّهِ"
    assert ayah_own_text(2, 2, "ذَٰلِكَ ٱلْكِتَٰبُ") == "ذَٰلِكَ ٱلْكِتَٰبُ"


def test_translation_search_form_ignores_case_diacritics_and_apostrophes() -> None:
    assert translation_search_text("Ещё — «Ёж», Мой-то!") == " еще еж мой то"
    assert translation_search_text("Kur'an’ı İndirdik, çünkü") == " kurani indirdik cunku"
    assert translation_query_tokens("  ЕЩЁ я Kur'an ") == ["еще", "kuran"]
    text = "Милостивому, 😀 Милосердному! Помилуй."
    marked = translation_highlights(text, ["милос"])
    # Offsets count UTF-16 units, as Dart and JavaScript do.
    utf16 = text.encode("utf-16-le")
    assert [utf16[start * 2 : end * 2].decode("utf-16-le") for start, end in marked] == [
        "Милостивому",
        "Милосердному",
    ]


@pytest.fixture
def search_dataset(quran_dataset: dict[str, Any]) -> dict[str, Any]:
    version = quran_dataset["version"]
    fatiha = quran_dataset["surah"]
    night = Surah.objects.create(
        edition_version=version,
        number=92,
        name_ar="الليل",
        name_en="Al-Layl",
        name_ru="Аль-Лейл",
        revelation_type="meccan",
        ayah_count=2,
    )
    texts = {
        (fatiha, 3): "ٱلرَّحْمَٰنِ ٱلرَّحِيمِ",
        (night, 1): f"{BASMALA} وَٱلَّيْلِ إِذَا يَغْشَىٰ",
        (night, 2): "وَٱلنَّهَارِ إِذَا تَجَلَّىٰ",
    }
    for (surah, number), text in texts.items():
        Ayah.objects.create(
            surah=surah,
            number=number,
            text_uthmani=text,
            text_search=arabic_search_text(ayah_own_text(surah.number, number, text)),
            juz_number=1,
        )
    edition = TranslationEdition.objects.create(
        environment="prelive",
        source_id=45,
        slug="kuliev",
        language_code="ru",
        language_name="Russian",
        name="Эльмир Кулиев",
        author_name="Эльмир Кулиев",
        source_name="Quran.Foundation",
        source_url="https://quran.foundation",
        license_name="Test",
        license_url="https://example.com",
        attribution="Test",
    )
    translation_version = TranslationEditionVersion.objects.create(
        edition=edition,
        sync_sequence=1,
        schema_version="1",
        checksum_sha256="c" * 64,
        status=TranslationPublicationStatus.PUBLISHED,
        ayah_count=3,
        published_at=timezone.now(),
    )
    edition.active_version = translation_version
    edition.save(update_fields=["active_version"])
    meanings = {
        (1, 3): "Милостивому, Милосердному,",
        (92, 1): "Клянусь ночью, когда она покрывает землю!",
        (92, 2): "Клянусь днём, когда он проясняется! Ещё милость.",
    }
    for index, ((surah_number, ayah_number), text) in enumerate(meanings.items(), start=1):
        AyahTranslation.objects.create(
            edition_version=translation_version,
            source_id=index,
            verse_key=f"{surah_number}:{ayah_number}",
            surah_number=surah_number,
            ayah_number=ayah_number,
            text=text,
            text_search=translation_search_text(text),
            source_text=text,
        )
    return quran_dataset


@pytest.mark.django_db
def test_arabic_search_returns_ayahs_with_translation_and_highlights(
    api_client: APIClient,
    search_dataset: dict[str, Any],
) -> None:
    response = api_client.get(URL, {"q": "الرحمن", "language": "ru"})

    assert response.status_code == 200
    body = response.json()
    assert body["mode"] == "arabic"
    assert body["count"] == 1
    assert body["has_next"] is False
    assert body["translation"] == {"source_id": 45, "name": "Эльмир Кулиев", "language_code": "ru"}
    (result,) = body["results"]
    assert result["verse_key"] == "1:3"
    assert result["text_uthmani"] == "ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
    assert result["arabic_highlights"] == [[0, 12]]
    assert result["translation"] == "Милостивому, Милосердному,"
    assert result["translation_highlights"] == []
    assert response["Cache-Control"].startswith("public")


@pytest.mark.django_db
def test_arabic_search_skips_the_basmala_written_before_a_first_ayah(
    api_client: APIClient,
    search_dataset: dict[str, Any],
) -> None:
    basmala = api_client.get(URL, {"q": "بسم الله"}).json()
    night = api_client.get(URL, {"q": "الليل اذا"}).json()

    assert [item["verse_key"] for item in basmala["results"]] == ["1:1"]
    assert basmala["translation"] is None
    (result,) = night["results"]
    assert result["verse_key"] == "92:1"
    assert result["text_uthmani"] == "وَٱلَّيْلِ إِذَا يَغْشَىٰ"
    assert result["arabic_highlights"] == [[0, 10], [11, 16]]
    assert result["translation"] is None


@pytest.mark.django_db
def test_translation_search_matches_word_starts_without_case_or_yo(
    api_client: APIClient,
    search_dataset: dict[str, Any],
) -> None:
    prefix = api_client.get(URL, {"q": "МИЛОС", "language": "ru"}).json()
    yo = api_client.get(URL, {"q": "еще клянусь", "translation": 45}).json()
    inside = api_client.get(URL, {"q": "лостив", "language": "ru"}).json()

    assert prefix["mode"] == "translation"
    assert [item["verse_key"] for item in prefix["results"]] == ["1:3", "92:2"]
    first = prefix["results"][0]
    assert first["translation_highlights"] == [[0, 11], [13, 25]]
    assert first["text_uthmani"] == "ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
    assert first["arabic_highlights"] == []
    assert [item["verse_key"] for item in yo["results"]] == ["92:2"]
    assert inside["count"] == 0
    assert inside["results"] == []


@pytest.mark.django_db
def test_translation_search_without_a_translation_finds_nothing(
    api_client: APIClient,
    search_dataset: dict[str, Any],
) -> None:
    body = api_client.get(URL, {"q": "mercy", "language": "ar"}).json()

    assert body == {
        "mode": "translation",
        "count": 0,
        "page": 1,
        "page_size": 20,
        "has_next": False,
        "translation": None,
        "results": [],
    }


@pytest.mark.django_db
def test_search_pages_and_validates_the_query(
    api_client: APIClient,
    search_dataset: dict[str, Any],
) -> None:
    first = api_client.get(URL, {"q": "клянусь", "language": "ru", "page_size": 1}).json()
    second = api_client.get(
        URL, {"q": "клянусь", "language": "ru", "page_size": 1, "page": 2}
    ).json()
    short = api_client.get(URL, {"q": "و"})
    missing = api_client.get(URL)
    long = api_client.get(URL, {"q": "а" * 101})
    huge_page = api_client.get(URL, {"q": "клянусь", "page_size": 51})

    assert (first["count"], first["has_next"], first["results"][0]["verse_key"]) == (
        2,
        True,
        "92:1",
    )
    assert (second["has_next"], second["results"][0]["verse_key"]) == (False, "92:2")
    assert short.status_code == 400
    assert "q" in str(short.json())
    assert missing.status_code == 400
    assert long.status_code == 400
    assert huge_page.status_code == 400


@pytest.mark.django_db
@override_settings(SECRET_KEY="quran-search-throttle-test")
def test_search_is_rate_limited_with_a_private_answer(
    search_dataset: dict[str, Any],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    caches["throttling"].clear()
    monkeypatch.setattr(QuranSearchRateThrottle, "get_rate", lambda _self: "1/minute")
    # A fixed window resets on the minute; pin the clock mid-window.
    monkeypatch.setattr(QuranSearchRateThrottle, "timer", lambda _self: 1_800_000_030.0)
    client = APIClient()

    first = client.get(URL, {"q": "الله"})
    limited = client.get(URL, {"q": "الرحمن"})

    assert first.status_code == 200
    assert limited.status_code == 429
    assert limited.json()["code"] == "quran_search_rate_limited"
    assert "no-store" in limited["Cache-Control"]
