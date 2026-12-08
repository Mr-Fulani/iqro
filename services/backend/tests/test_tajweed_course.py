# ruff: noqa: RUF001
from __future__ import annotations

import copy
import json
from pathlib import Path
from typing import Any
from unittest.mock import patch

import pytest
from django.contrib.auth.models import Permission
from django.test import Client, override_settings
from django.urls import reverse
from rest_framework.test import APIClient

from quran_backend.modules.accounts.models import User
from quran_backend.modules.tajweed.course import (
    TajweedCourseError,
    compile_course_document,
    load_course_snapshot,
    missing_texts,
    validate_course_snapshot,
)
from quran_backend.modules.tajweed.course_basics import LESSONS as BASICS_LESSONS
from quran_backend.modules.tajweed.course_basics import LETTERS as BASICS_LETTERS
from quran_backend.modules.tajweed.course_basics import (
    basics_lesson,
    basics_section,
    letter_forms,
    with_basics,
)
from quran_backend.modules.tajweed.course_markers import occurrences, parse_course_words
from quran_backend.modules.tajweed.course_publication import (
    copy_tajweed_course,
    import_tajweed_course,
    publish_tajweed_course,
    sign_tajweed_course,
)
from quran_backend.modules.tajweed.course_simple import (
    CHAPTERS,
    CLEAR_COLOR,
    CLEAR_FAMILY,
    LESSON_TEXTS,
    lesson_simple,
    target_rule,
    with_beginner_view,
)
from quran_backend.modules.tajweed.markup import parse_tajweed_verse
from quran_backend.modules.tajweed.models import (
    TAJWEED_COURSE_LANGUAGES,
    TajweedCourse,
    TajweedCourseDocument,
    TajweedCourseProgress,
    TajweedCourseStatus,
    TajweedCourseVersion,
)
from quran_backend.modules.tajweed.progress import merge_lessons
from quran_backend.modules.tajweed.quran_foundation_sync import (
    VerseWords,
    sync_quran_foundation_tajweed,
)
from quran_backend.modules.tajweed.rules import RULES_BY_CODE
from quran_backend.modules.tajweed.simple import (
    FAMILIES_BY_CODE,
    RULE_COUNTS,
    RULE_FAMILY,
    SIMPLE_TEXTS,
)
from quran_backend.modules.website.models import AllowedLinkSite
from tests.test_tajweed import FakeTajweedClient

# Real Quran.Foundation `text_uthmani_tajweed` rows.
MARKUP = {
    "1:7": (
        "صِر<tajweed class=madda_normal>َٲ</tajweed>طَ <tajweed class=ham_wasl>ٱ</tajweed>"
        "لَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ <tajweed class=ham_wasl>ٱ</tajweed>لْمَغْضُوبِ "
        "عَلَيْهِمْ وَلَا <tajweed class=ham_wasl>ٱ</tajweed><tajweed class=laam_shamsiyah>ل"
        "</tajweed>ضّ<tajweed class=madda_necessary>َا</tajweed>ٓلّ"
        "<tajweed class=madda_permissible>ِي</tajweed>نَ <span class=end>٧</span>"
    ),
    "2:2": (
        "ذ<tajweed class=madda_normal>َٲ</tajweed>لِكَ <tajweed class=ham_wasl>ٱ</tajweed>لْكِتَ"
        "<tajweed class=madda_normal>ـٰ</tajweed>بُ لَا رَيْبَ‌ۛ فِيهِ‌ۛ هُ"
        "<tajweed class=idgham_wo_ghunnah>دًى ل</tajweed>ِّلْمُتَّق"
        "<tajweed class=madda_permissible>ِي</tajweed>نَ <span class=end>٢</span>"
    ),
    "106:4": (
        "ٱلَّذ<tajweed class=madda_obligatory>ِىٓ</tajweed> أَ<tajweed class=qalaqah>طْ</tajweed>"
        "عَمَه<tajweed class=idgham_shafawi>ُم م</tajweed>ِّ<tajweed class=ikhafa>ن ج</tajweed>ُو"
        "<tajweed class=idgham_ghunnah>عٍ و</tajweed>َءَامَنَه<tajweed class=idgham_shafawi>ُم م"
        "</tajweed>ِّنْ خ<tajweed class=madda_permissible>َو</tajweed>ْفِۭ <span class=end>٤</span>"
    ),
    "108:1": (
        "إِ<tajweed class=ghunnah>نّ</tajweed><tajweed class=madda_obligatory>َآ</tajweed> "
        "أَعْطَيْنَ<tajweed class=madda_normal>ـٰ</tajweed>كَ <tajweed class=ham_wasl>ٱ</tajweed>"
        "لْكَوْثَرَ <span class=end>١</span>"
    ),
    "109:1": (
        "قُلْ يَ<tajweed class=madda_obligatory>ـٰٓ</tajweed>أَيُّهَا <tajweed class=ham_wasl>ٱ"
        "</tajweed>لْكَ<tajweed class=madda_normal>ـٰ</tajweed>فِر"
        "<tajweed class=madda_permissible>ُو</tajweed>نَ <span class=end>١</span>"
    ),
    "110:1": (
        "إِذَا ج<tajweed class=madda_obligatory>َا</tajweed>ٓءَ نَصْرُ <tajweed class=ham_wasl>ٱ"
        "</tajweed>للَّهِ وَ<tajweed class=ham_wasl>ٱ</tajweed>لْفَتْحُ <span class=end>١</span>"
    ),
    "112:1": (
        "قُلْ هُوَ <tajweed class=ham_wasl>ٱ</tajweed>للَّهُ أَحَ<tajweed class=qalaqah>د"
        "</tajweed>ٌ <span class=end>١</span>"
    ),
    "112:4": (
        "وَلَمْ يَك<tajweed class=idgham_wo_ghunnah>ُن ل</tajweed>َّهُ"
        "<tajweed class=madda_normal>ۥ</tajweed> كُفُوًا أَحَ<tajweed class=qalaqah>د</tajweed>ُۢ "
        "<span class=end>٤</span>"
    ),
}
PAGES = {"1:7": 1, "2:2": 2, "106:4": 602, "108:1": 602, "109:1": 603, "110:1": 603}


def _words(verse_key: str) -> tuple[Any, ...]:
    words = parse_course_words(verse_key, MARKUP[verse_key], [])
    assert words is not None
    return words


def _found(verse_key: str, target: str) -> list[dict[str, Any]]:
    return [occurrence.as_dict() for occurrence in occurrences(_words(verse_key), target)]


def _texts(verse_key: str, target: str) -> list[str]:
    words = _words(verse_key)
    return [
        " ".join(words[part.position - 1].text[part.start : part.end] for part in occurrence.parts)
        for occurrence in occurrences(words, target)
    ]


# Targets -----------------------------------------------------------------


def test_quran_foundation_classes_are_places_and_a_joined_rule_is_one_place() -> None:
    assert _found("112:4", "idgham_wo_ghunnah") == [
        {"parts": [{"position": 2, "start": 3, "end": 5}, {"position": 3, "start": 0, "end": 1}]}
    ]
    assert _found("112:4", "madda_normal") == [
        {"parts": [{"position": 3, "start": 5, "end": 6}], "variant": "silah_sughra"}
    ]
    assert _found("112:4", "qalaqah")[0]["variant"] == "stop"


def test_izhar_is_noon_with_sukun_or_tanween_before_a_throat_letter() -> None:
    # «أَنْعَمْتَ»: noon and ʿayn in one word; «كُفُوًا أَحَدٌۢ»: tanween before hamza.
    assert _texts("1:7", "izhar") == ["نْعَ"]
    assert _texts("112:4", "izhar") == ["وً أَ"]
    assert _texts("106:4", "izhar") == ["نْ خَ"]
    assert _found("112:4", "izhar")[0]["parts"] == [
        {"position": 4, "start": 4, "end": 6},
        {"position": 5, "start": 0, "end": 2},
    ]
    # Idgham and ikhfa noons carry no sukun: they are QF classes, not izhar.
    assert _texts("2:2", "izhar") == []


def test_izhar_shafawi_and_lam_qamariyah_read_the_sukun() -> None:
    # «أَنْعَمْتَ», «عَلَيْهِمْ غَيْرِ», «عَلَيْهِمْ وَلَا»: before waw too (no idgham into it).
    assert _texts("1:7", "izhar_shafawi") == ["مْتَ", "مْ غَ", "مْ وَ"]
    assert _texts("108:1", "laam_qamariyah") == ["لْ"]
    assert _texts("1:7", "laam_qamariyah") == ["لْ"]
    # The article before a sun letter is QF laam_shamsiyah, never qamariyah.
    assert _found("1:7", "laam_shamsiyah")
    assert len(_found("1:7", "laam_qamariyah")) == 1


def test_obligatory_madd_is_split_by_where_the_hamza_is() -> None:
    assert _texts("110:1", "madd_muttasil") == ["َا"]
    assert _texts("110:1", "madd_munfasil") == []
    assert _texts("108:1", "madd_munfasil") == ["َآ"]
    # «يَـٰٓأَيُّهَا»: the vocative is written into the word, the madd is still separated.
    assert _texts("109:1", "madd_munfasil") == ["ـٰٓ"]
    assert _texts("106:4", "madd_munfasil") == ["ِىٓ"]


def test_an_ayah_that_no_longer_matches_its_stored_words_is_left_out() -> None:
    stored = [{"position": 2, "text": "يَكُن", "rules": [{"code": "ikhafa", "start": 0, "end": 1}]}]
    assert parse_course_words("112:4", MARKUP["112:4"], stored) is None
    assert parse_course_words("112:4", "<broken", []) is None


# Snapshot ----------------------------------------------------------------


def _snapshot() -> dict[str, Any]:
    return copy.deepcopy(load_course_snapshot())


def test_the_course_in_git_is_complete_and_covers_every_quran_foundation_class() -> None:
    snapshot = _snapshot()
    validate_course_snapshot(snapshot)
    assert missing_texts(snapshot) == {"ar": 0, "en": 0, "ru": 0, "tr": 0}
    targets = {lesson["target"] for lesson in snapshot["lessons"]}
    assert {"izhar", "izhar_shafawi", "laam_qamariyah", "madd_muttasil", "madd_munfasil"} < targets
    assert {
        "ikhafa",
        "idgham_ghunnah",
        "idgham_wo_ghunnah",
        "iqlab",
        "ikhafa_shafawi",
        "idgham_shafawi",
        "ghunnah",
        "qalaqah",
        "madda_necessary",
        "madda_permissible",
        "madda_normal",
        "idgham_mutajanisayn",
        "idgham_mutaqaribayn",
        "ham_wasl",
        "laam_shamsiyah",
        "slnt",
    } < targets
    assert snapshot["course"]["review_status"] == "pending_teacher_review"


def test_snapshot_problems_are_reported_together() -> None:
    snapshot = _snapshot()
    snapshot["lessons"][0]["target"] = "tafkhim"
    snapshot["lessons"][1]["title"]["tr"] = ""
    snapshot["lessons"][2]["examples"] = ["115:1"]
    snapshot["sections"][0]["lessons"].append(snapshot["lessons"][3]["slug"])
    with pytest.raises(TajweedCourseError) as error:
        validate_course_snapshot(snapshot)
    text = str(error.value)
    assert "неизвестная цель 'tafkhim'" in text
    assert "[tr]: нет текста" in text
    assert "examples" in text
    assert "ровно в одном разделе" in text
    # A draft may miss a translation, not structure.
    snapshot = _snapshot()
    snapshot["lessons"][1]["title"]["tr"] = ""
    validate_course_snapshot(snapshot, complete=False)


# Publication and public API ------------------------------------------------


def _sync_markup(keys: list[str]) -> None:
    verses = [{"verse_key": key, "text_uthmani_tajweed": MARKUP[key]} for key in keys]
    verse_words = {
        key: VerseWords(
            page_number=PAGES.get(key, 604),
            words=tuple(word.text for word in parse_tajweed_verse(key, MARKUP[key])),
        )
        for key in keys
    }
    sync_quran_foundation_tajweed(
        client=FakeTajweedClient(verses), verse_words=verse_words, mushaf_checksum="m" * 64
    )


@pytest.fixture
def owner(db: None) -> User:
    return User.objects.create_superuser(email="owner@example.com", password="pw-123456789")


@pytest.fixture
def published(owner: User) -> Any:
    with patch(
        "quran_backend.modules.tajweed.course_publication.enqueue_tajweed_content_change"
    ) as notify:
        version = import_tajweed_course(_snapshot())
        sign_tajweed_course(version, owner)
        publish_tajweed_course(version)
    notify.assert_called_once_with(action="activated", course="tajweed", version=version.version)
    version.refresh_from_db()
    return version


@pytest.mark.django_db
def test_import_compiles_a_document_per_language_and_reimport_is_a_no_op() -> None:
    version = import_tajweed_course(_snapshot())
    assert import_tajweed_course(_snapshot()) == version
    assert sorted(version.documents.values_list("language", flat=True)) == ["ar", "en", "ru", "tr"]
    document = TajweedCourseDocument.objects.get(version=version, language="ru").payload
    assert document["course"]["title"] == "Таджвид"
    assert document["course"]["review_status"] == "pending_teacher_review"
    lessons = {lesson["slug"]: lesson for lesson in document["lessons"]}
    assert lessons["idgham-without-ghunnah"]["target"] == "idgham_wo_ghunnah"
    assert document["targets"]["idgham_wo_ghunnah"] == {
        "name": "Идгам без гунны",
        "arabic_name": "الإدغام بغير غنة",
        "color": "#A3A5A5",
        "rule": "idgham_wo_ghunnah",
    }
    assert document["targets"]["madd_munfasil"]["rule"] == "madda_obligatory"
    assert [lesson["slug"] for lesson in document["lessons"]] == [
        slug for section in document["sections"] for slug in section["lessons"]
    ]
    changed = _snapshot()
    changed["course"]["summary"]["ru"] = "Другое"
    with pytest.raises(TajweedCourseError, match=r"Поднимите course\.version"):
        import_tajweed_course(changed)


def _izhar(snapshot: dict[str, Any]) -> dict[str, Any]:
    return next(lesson for lesson in snapshot["lessons"] if lesson["slug"] == "izhar")


@pytest.mark.django_db
def test_explanations_get_blocks_with_notes_and_links_and_stay_plain_for_old_clients() -> None:
    snapshot = _snapshot()
    explanation = _izhar(snapshot)["explanation"]
    explanation["ru"] = (
        "Нун читается ясно[!Без гунны.].\n\nСм. [аль-Фатиха](/quran/1) и [урок](/tajweed/izhar)."
    )
    version = import_tajweed_course(snapshot)
    lesson = _izhar(version.documents.get(language="ru").payload)
    assert lesson["explanation"] == "Нун читается ясно.\n\nСм. аль-Фатиха и урок."
    assert lesson["explanation_blocks"][0]["lines"] == [
        [
            {"text": "Нун читается ясно"},
            {"text": "", "note": {"kind": "warning", "text": [{"text": "Без гунны."}]}},
            {"text": "."},
        ]
    ]
    assert lesson["explanation_blocks"][1]["lines"][0][1] == {
        "text": "аль-Фатиха",
        "link": {"href": "/quran/1", "kind": "internal"},
    }
    arabic = _izhar(version.documents.get(language="ar").payload)
    assert arabic["how_blocks"][0]["dir"] == "rtl"
    assert arabic["how"] == _izhar(snapshot)["how"]["ar"]


@pytest.mark.django_db
def test_signing_refuses_broken_markup_and_links_to_unknown_sites(owner: User) -> None:
    snapshot = _snapshot()
    _izhar(snapshot)["how"]["en"] = "Read it clearly.\nSee [this](https://sunnah.com/x) and [!]"
    version = import_tajweed_course(snapshot)
    with pytest.raises(TajweedCourseError) as error:
        sign_tajweed_course(version, owner)
    assert error.value.problems == [
        "Урок «izhar»: как читать [en], строка 2: пустая пометка «[!]»: напишите текст подсказки",
        "Урок «izhar»: как читать [en], строка 2: сайта sunnah.com нет в «Разрешённых сайтах "
        "для ссылок» (раздел «Сайт и приглашения»)",
    ]
    version.refresh_from_db()
    assert not version.is_signed


@pytest.mark.django_db
def test_the_editor_previews_the_markup_and_lists_the_links(client: Any, owner: User) -> None:
    AllowedLinkSite.objects.create(domain="sunnah.com")
    snapshot = _snapshot()
    _izhar(snapshot)["explanation"]["ru"] = (
        "Ясно[?Без гунны.] — [хадис](https://sunnah.com/x) [x](/foo)"
    )
    version = import_tajweed_course(snapshot)
    client.force_login(owner)
    editor = reverse("admin:tajweed_tajweedcourseversion_editor", args=[version.pk])
    page = client.get(editor, {"node": "lesson:izhar"}).content.decode()
    assert "слово[!текст]" in page
    assert "Как увидят ученики" in page
    assert 'class="cv-mark is-help"' in page
    assert "строка 1: «/foo» — не адрес ссылки" in page
    course = client.get(editor, {"node": "course"}).content.decode()
    assert "Ссылки в версии" in course
    assert "Урок «izhar»: объяснение правила (ru), строка 1" in course
    assert "<code>https://sunnah.com/x</code>" in course


@pytest.mark.django_db
def test_only_a_signed_draft_is_published_and_the_previous_version_is_withdrawn(
    owner: User,
) -> None:
    first = import_tajweed_course(_snapshot())
    with pytest.raises(TajweedCourseError, match="подписать"):
        publish_tajweed_course(first)
    sign_tajweed_course(first, owner)
    publish_tajweed_course(first)
    second = copy_tajweed_course(first, "2026-11-01")
    sign_tajweed_course(second, owner)
    publish_tajweed_course(second)
    first.refresh_from_db()
    second.refresh_from_db()
    assert first.status == TajweedCourseStatus.WITHDRAWN
    assert second.status == TajweedCourseStatus.PUBLISHED
    assert TajweedCourse.objects.get(slug="tajweed").active_version == second
    with pytest.raises(TajweedCourseError, match="только черновик"):
        publish_tajweed_course(second)


def test_course_list_and_document_show_only_the_published_version(
    api_client: APIClient, published: Any
) -> None:
    courses = api_client.get("/api/v1/tajweed/courses").json()
    assert [(course["slug"], course["version"]) for course in courses] == [
        ("tajweed", published.version)
    ]
    response = api_client.get("/api/v1/tajweed/courses/tajweed?language=ar")
    assert response.status_code == 200
    assert response["Cache-Control"].startswith("public")
    assert response.json()["course"]["language"] == "ar"
    assert response.json()["course"]["published_at"]
    assert api_client.get("/api/v1/tajweed/courses/tajweed?language=fr").status_code == 400
    assert api_client.get("/api/v1/tajweed/courses/other").status_code == 404


@pytest.mark.django_db
def test_an_unpublished_course_is_not_served(api_client: APIClient) -> None:
    import_tajweed_course(_snapshot())
    assert api_client.get("/api/v1/tajweed/courses").json() == []
    assert api_client.get("/api/v1/tajweed/courses/tajweed").status_code == 404


@override_settings(QURAN_QF_ENV="production")
def test_examples_come_from_the_markup_well_known_and_short_first(
    api_client: APIClient, published: Any
) -> None:
    _sync_markup(list(MARKUP))
    url = "/api/v1/tajweed/courses/tajweed/lessons/izhar/examples"
    first = api_client.get(url, {"limit": 2}).json()
    assert first["lesson"] == "izhar"
    assert first["target"] == "izhar"
    # Juz ʿAmma and al-Fatiha first, shortest first; 2:2 has no izhar.
    assert [example["verse_key"] for example in first["examples"]] == ["112:4", "106:4"]
    assert first["next_offset"] == 2
    example = first["examples"][0]
    assert example["words"][1] == {"position": 2, "text": "يَكُن"}
    assert example["page_number"] == 604
    assert example["occurrences"] == [
        {"parts": [{"position": 4, "start": 4, "end": 6}, {"position": 5, "start": 0, "end": 2}]}
    ]
    rest = api_client.get(url, {"offset": 2, "limit": 2}).json()
    assert [example["verse_key"] for example in rest["examples"]] == ["1:7"]
    assert rest["next_offset"] is None
    assert api_client.get(url, {"limit": 9}).status_code == 400
    missing = "/api/v1/tajweed/courses/tajweed/lessons/nope/examples"
    assert api_client.get(missing).status_code == 404


@override_settings(QURAN_QF_ENV="production")
def test_a_lesson_s_own_ayahs_come_first(api_client: APIClient, published: Any) -> None:
    _sync_markup(list(MARKUP))
    snapshot = copy.deepcopy(published.snapshot)
    lesson = next(item for item in snapshot["lessons"] if item["target"] == "madd_munfasil")
    lesson["examples"] = ["2:2", "106:4"]  # 2:2 has no separated madd: skipped
    published.snapshot = snapshot
    published.save(update_fields=["snapshot"])
    url = f"/api/v1/tajweed/courses/tajweed/lessons/{lesson['slug']}/examples"
    keys = [example["verse_key"] for example in api_client.get(url).json()["examples"]]
    assert keys == ["106:4", "108:1", "109:1"]


def test_examples_need_published_markup(api_client: APIClient, published: Any) -> None:
    assert published.status == TajweedCourseStatus.PUBLISHED
    url = "/api/v1/tajweed/courses/tajweed/lessons/izhar/examples"
    assert api_client.get(url).status_code == 404


# Progress -----------------------------------------------------------------


def _entry(status: str, step: str, at: str) -> dict[str, str]:
    return {"status": status, "step_slug": step, "content_version": "v1", "updated_at": at}


def test_merge_keeps_a_passed_lesson_passed_and_takes_the_later_record() -> None:
    stored = {
        "izhar": _entry("completed", "find", "2026-10-20T10:00:00.000Z"),
        "iqlab": _entry("in_progress", "how", "2026-10-21T10:00:00.000Z"),
    }
    incoming = {
        "izhar": _entry("in_progress", "example-2", "2026-10-22T10:00:00.000Z"),
        "iqlab": _entry("in_progress", "intro", "2026-10-20T10:00:00.000Z"),
        "ikhfa": _entry("in_progress", "intro", "2026-10-22T09:00:00.000Z"),
    }
    merged = merge_lessons(stored, incoming)
    assert merged["izhar"] == _entry("completed", "example-2", "2026-10-22T10:00:00.000Z")
    assert merged["iqlab"] == stored["iqlab"]
    assert merged["ikhfa"] == incoming["ikhfa"]
    assert merge_lessons(incoming, stored) == merged


@pytest.mark.django_db
def test_progress_is_private_and_merged_on_every_write(api_client: APIClient) -> None:
    url = reverse("tajweed-progress", args=["tajweed"])
    assert api_client.get(url).status_code in {401, 403}
    user = User.objects.create_user(timezone="UTC")
    api_client.force_authenticate(user)
    assert api_client.get(url).json() == {"course": "tajweed", "lessons": {}}
    first = api_client.put(
        url,
        {"lessons": {"izhar": _entry("completed", "find", "2026-10-22T10:00:00+03:00")}},
        format="json",
    )
    assert first.status_code == 200
    assert first["Cache-Control"].startswith("private")
    assert first.json()["lessons"]["izhar"]["updated_at"] == "2026-10-22T07:00:00.000Z"
    second = api_client.put(
        url,
        {"lessons": {"izhar": _entry("in_progress", "intro", "2026-10-22T08:00:00.000Z")}},
        format="json",
    ).json()
    assert second["lessons"]["izhar"]["status"] == "completed"
    assert second["lessons"]["izhar"]["step_slug"] == "intro"
    assert api_client.get(url).json() == second
    for bad in (
        {"lessons": []},
        {"lessons": {"Izhar!": _entry("completed", "find", "2026-10-22T08:00:00Z")}},
        {"lessons": {"izhar": _entry("passed", "find", "2026-10-22T08:00:00Z")}},
        {"lessons": {"izhar": _entry("completed", "find", "yesterday")}},
        {"lessons": {"izhar": _entry("completed", "find", "2026-10-22T08:00:00")}},
    ):
        assert api_client.put(url, bad, format="json").status_code == 400


@pytest.mark.django_db
def test_guest_progress_moves_to_the_account_and_is_deleted_with_it() -> None:
    from quran_backend.modules.accounts.merge import _merge_tajweed_progress  # noqa: PLC0415

    guest = User.objects.create_user(timezone="UTC")
    account = User.objects.create_user(timezone="UTC")
    TajweedCourseProgress.objects.create(
        user=guest,
        course="tajweed",
        lessons={"izhar": _entry("completed", "find", "2026-10-20T10:00:00.000Z")},
    )
    TajweedCourseProgress.objects.create(
        user=guest,
        course="other",
        lessons={"a": _entry("in_progress", "intro", "2026-10-20T10:00:00.000Z")},
    )
    TajweedCourseProgress.objects.create(
        user=account,
        course="tajweed",
        lessons={"izhar": _entry("in_progress", "how", "2026-10-21T10:00:00.000Z")},
    )
    counts: dict[str, int] = {}
    _merge_tajweed_progress(source=guest, target=account, counts=counts)
    assert counts == {"tajweed_progress": 2, "tajweed_practice_sessions": 0}
    assert not TajweedCourseProgress.objects.filter(user=guest).exists()
    merged = TajweedCourseProgress.objects.get(user=account, course="tajweed").lessons
    assert merged["izhar"]["status"] == "completed"
    assert TajweedCourseProgress.objects.filter(user=account).count() == 2


# Admin --------------------------------------------------------------------


@pytest.mark.django_db
def test_the_admin_edits_a_draft_signs_it_and_publishes(client: Any, owner: User) -> None:
    version = import_tajweed_course(_snapshot())
    client.force_login(owner)
    editor = reverse("admin:tajweed_tajweedcourseversion_editor", args=[version.pk])
    page = client.get(editor, {"node": "lesson:izhar"})
    assert page.status_code == 200
    assert "Объяснение правила" in page.content.decode()
    data = {
        "node": "lesson:izhar",
        "minutes": "6",
        "letters": "ء ه ع ح غ خ",
        "examples": "106:4, 112:4",
    }
    lesson = next(item for item in version.snapshot["lessons"] if item["slug"] == "izhar")
    for field in ("title", "summary", "explanation", "how"):
        for language, text in lesson[field].items():
            data[f"{field}__{language}"] = text
    data["title__ru"] = "Изхар (ясное чтение)"
    assert client.post(f"{editor}?node=lesson:izhar", data).status_code == 302
    version.refresh_from_db()
    lesson = next(item for item in version.snapshot["lessons"] if item["slug"] == "izhar")
    assert lesson["title"]["ru"] == "Изхар (ясное чтение)"
    assert lesson["minutes"] == 6
    assert lesson["examples"] == ["106:4", "112:4"]
    ru = version.documents.get(language="ru").payload
    assert next(item for item in ru["lessons"] if item["slug"] == "izhar")["title"] == (
        "Изхар (ясное чтение)"
    )
    refused = client.post(f"{editor}?node=lesson:izhar", {**data, "examples": "999:1"})
    assert refused.status_code == 400
    assert "Не сохранено" in refused.content.decode()

    review = reverse("admin:tajweed_tajweedcourseversion_review", args=[version.pk])
    with patch("quran_backend.modules.tajweed.course_publication.enqueue_tajweed_content_change"):
        client.post(review, {"action": "sign"})
        version.refresh_from_db()
        assert version.is_signed
        assert client.post(f"{editor}?node=lesson:izhar", data).status_code == 403
        client.post(review, {"action": "publish"})
    version.refresh_from_db()
    assert version.status == TajweedCourseStatus.PUBLISHED

    download = client.get(reverse("admin:tajweed_tajweedcourseversion_snapshot", args=[version.pk]))
    assert json.loads(download.content) == version.snapshot
    new_draft = reverse("admin:tajweed_tajweedcourseversion_new_draft", args=[version.pk])
    assert client.get(new_draft).status_code == 200
    assert client.post(new_draft, {"version": version.version}).status_code == 400
    assert client.post(new_draft, {"version": "2026-12-01"}).status_code == 302
    assert version.course.versions.filter(version="2026-12-01", status="draft").exists()
    change = reverse("admin:tajweed_tajweedcourseversion_change", args=[version.pk])
    assert "Создать черновик из этой версии" in client.get(change).content.decode()


VERSIONS = "/admin/tajweed/tajweedcourseversion/"
DOCUMENTS = "/admin/tajweed/tajweedcoursedocument/"
LIST_ACTIONS = ("sign_versions", "publish_versions", "recompile_versions")
NOTIFY = "quran_backend.modules.tajweed.course_publication.enqueue_tajweed_content_change"
COMPILE = "quran_backend.modules.tajweed.course_admin.compile_course_version"


def _staff(*codenames: str) -> Client:
    user = User.objects.create_user(
        email=f"staff-{'-'.join(codenames)}@example.com", status="active", is_staff=True
    )
    user.user_permissions.set(Permission.objects.filter(codename__in=codenames))
    client = Client()
    client.force_login(user)
    return client


def _action(client: Client, action: str, version: TajweedCourseVersion) -> Any:
    """The action as the version list sends it, for one selected version."""
    with patch(NOTIFY):
        return client.post(
            VERSIONS, {"action": action, "index": 0, "_selected_action": [version.pk]}
        )


@pytest.mark.django_db
def test_list_actions_need_the_change_permission() -> None:
    version = import_tajweed_course(_snapshot())
    reader = _staff("view_tajweedcourseversion")
    page = reader.get(VERSIONS).content.decode()
    assert not any(f'value="{action}"' in page for action in LIST_ACTIONS)
    with patch(COMPILE) as recompile:
        for action in LIST_ACTIONS:
            _action(reader, action, version)
    recompile.assert_not_called()
    version.refresh_from_db()
    assert not version.is_signed

    editor = _staff("view_tajweedcourseversion", "change_tajweedcourseversion")
    page = editor.get(VERSIONS).content.decode()
    assert all(f'value="{action}"' in page for action in LIST_ACTIONS)
    with patch(COMPILE) as recompile:
        _action(editor, "recompile_versions", version)
    recompile.assert_called_once()
    assert _action(editor, "sign_versions", version).status_code == 302
    version.refresh_from_db()
    assert version.reviewed_by == User.objects.get(
        email="staff-view_tajweedcourseversion-change_tajweedcourseversion@example.com"
    )
    _action(editor, "publish_versions", version)
    version.refresh_from_db()
    assert version.status == TajweedCourseStatus.PUBLISHED


@pytest.mark.django_db
def test_a_signed_draft_is_not_signed_again(client: Any, owner: User) -> None:
    version = import_tajweed_course(_snapshot())
    client.force_login(owner)
    _action(client, "sign_versions", version)
    version.refresh_from_db()
    signed_at = version.reviewed_at

    _action(
        _staff("view_tajweedcourseversion", "change_tajweedcourseversion"), "sign_versions", version
    )
    version.refresh_from_db()
    assert version.reviewed_by == owner
    assert version.reviewed_at == signed_at


@pytest.mark.django_db
def test_a_draft_is_deleted_only_with_the_delete_permission() -> None:
    version = import_tajweed_course(_snapshot())
    delete = reverse("admin:tajweed_tajweedcourseversion_delete", args=[version.pk])
    # The documents' delete permission alone does not delete their version.
    reader = _staff("view_tajweedcourseversion", "delete_tajweedcoursedocument")
    assert 'value="delete_selected"' not in reader.get(VERSIONS).content.decode()
    assert reader.post(delete, {"post": "yes"}).status_code == 403
    assert TajweedCourseVersion.objects.filter(pk=version.pk).exists()

    remover = _staff(
        "view_tajweedcourseversion", "delete_tajweedcourseversion", "delete_tajweedcoursedocument"
    )
    assert remover.post(delete, {"post": "yes"}).status_code == 302
    assert not TajweedCourseVersion.objects.filter(pk=version.pk).exists()


def test_documents_of_a_published_or_withdrawn_version_are_not_deleted(
    client: Any, owner: User, published: Any
) -> None:
    draft = copy_tajweed_course(published, "2026-11-01")
    client.force_login(owner)
    document = draft.documents.get(language="ru")
    delete = reverse("admin:tajweed_tajweedcoursedocument_delete", args=[document.pk])
    assert client.get(delete).status_code == 200

    _action(client, "sign_versions", draft)
    _action(client, "publish_versions", draft)
    published.refresh_from_db()
    assert published.status == TajweedCourseStatus.WITHDRAWN
    for version in (draft, published):
        document = version.documents.get(language="ru")
        delete = reverse("admin:tajweed_tajweedcoursedocument_delete", args=[document.pk])
        assert client.post(delete, {"post": "yes"}).status_code == 403
        selected = {"action": "delete_selected", "_selected_action": [document.pk], "post": "yes"}
        assert client.post(DOCUMENTS, selected).status_code == 403
        assert version.documents.count() == len(TAJWEED_COURSE_LANGUAGES)


# --- Chapters and plain texts for beginners (course_simple.py) ---


def test_every_chapter_and_lesson_of_the_course_has_beginner_texts() -> None:
    snapshot = load_course_snapshot()
    assert {section["slug"] for section in snapshot["sections"]} == set(CHAPTERS)
    assert {lesson["target"] for lesson in snapshot["lessons"]} == set(LESSON_TEXTS)
    for chapter in CHAPTERS.values():
        assert set(chapter.summary) == set(TAJWEED_COURSE_LANGUAGES)
        assert all(text.strip() for text in chapter.summary.values())
        assert chapter.glyph.strip()
    for target in LESSON_TEXTS:
        for language in TAJWEED_COURSE_LANGUAGES:
            simple = lesson_simple(target, language)
            assert simple is not None
            assert all(simple[field].strip() for field in ("name", "do", "when", "listen"))


def test_a_lesson_on_a_mushaf_rule_says_what_its_mushaf_card_says() -> None:
    for target, texts in LESSON_TEXTS.items():
        rule = target_rule(target)
        simple = lesson_simple(target, "ru")
        assert simple is not None
        if rule is None:
            # «Clear reading» has no colour in the Mushaf: its own words and family.
            assert texts.name
            assert texts.do
            assert simple["family"] == CLEAR_FAMILY
            continue
        # One wording per rule: the «what to do» line is the card's «how to read».
        assert texts.do is None
        assert simple["do"] == SIMPLE_TEXTS[rule].how["ru"]
        assert simple["family"] == RULE_FAMILY[rule]
        assert simple["counts"] == list(RULE_COUNTS.get(rule, ()))
        if target == rule:
            assert texts.name is None
            assert simple["name"] == SIMPLE_TEXTS[rule].name["ru"]


def test_chapter_colours_mean_what_they_mean_in_the_mushaf() -> None:
    mushaf = {rule.color for rule in RULES_BY_CODE.values()}
    assert CLEAR_COLOR not in mushaf
    document = with_beginner_view(
        compile_course_document(load_course_snapshot(), language="ru", course_meta={})
    )
    lessons = {lesson["slug"]: lesson for lesson in document["lessons"]}
    for section in document["sections"]:
        families = [lessons[slug]["simple"]["family"] for slug in section["lessons"]]
        chapter = CHAPTERS[section["slug"]]
        # The chapter takes the colour of what most of its lessons do.
        assert families.count(chapter.family) * 2 >= len(families)
        expected = (
            CLEAR_COLOR
            if chapter.family == CLEAR_FAMILY
            else FAMILIES_BY_CODE[chapter.family].color
        )
        assert section["color"] == expected


def test_the_served_document_has_chapters_and_the_stored_one_does_not(
    api_client: APIClient, published: Any
) -> None:
    document = api_client.get("/api/v1/tajweed/courses/tajweed?language=tr").json()
    section = document["sections"][0]
    assert section["color"] == "#09B000"
    assert section["glyph"] == "نْ"
    assert section["summary"] == CHAPTERS["noon-sakinah"].summary["tr"]
    by_slug = {lesson["slug"]: lesson for lesson in document["lessons"]}
    assert by_slug["izhar"]["simple"]["family"] == "clear"
    assert by_slug["ikhfa"]["simple"]["do"] == SIMPLE_TEXTS["ikhafa"].how["tr"]
    assert by_slug["madd-connected"]["simple"]["counts"] == [4, 5]
    assert by_slug["qalqalah"]["simple"]["counts"] == []
    stored = TajweedCourseDocument.objects.get(version=published, language="tr").payload
    assert "color" not in stored["sections"][0]
    assert all("simple" not in lesson for lesson in stored["lessons"])


def test_a_section_or_target_without_texts_is_served_as_it_is() -> None:
    document = {
        "course": {"language": "ru"},
        "sections": [{"slug": "new-section", "title": "…", "lessons": ["new"]}],
        "lessons": [{"slug": "new", "target": "unknown"}],
    }
    assert with_beginner_view(document) == document


# --- «Alphabet and sounds» (course_basics.py) ---


def test_the_alphabet_chapter_is_complete_in_every_language() -> None:
    assert len(BASICS_LETTERS) == 28
    assert {letter for letter, _name, joins in BASICS_LETTERS if not joins} == set("ادذرزو")
    for language in TAJWEED_COURSE_LANGUAGES:
        section = basics_section(language)
        assert section["title"].strip()
        assert section["summary"].strip()
        for lesson in BASICS_LESSONS:
            served = basics_lesson(lesson, language)
            assert served["kind"] == "basics"
            assert served["target"] == ""
            for field in ("title", "summary", "explanation", "how"):
                assert served[field].strip(), (lesson.slug, language, field)
            assert served["explanation_blocks"]
            assert served["sources"]
            for table in served["tables"]:
                width = len(table["columns"])
                assert all(column["label"].strip() for column in table["columns"])
                for group in table["groups"]:
                    assert group["rows"]
                    for row in group["rows"]:
                        assert len(row) == width
                        assert all(cell.strip() for cell in row)


def test_letter_forms_use_a_tatweel_and_six_letters_do_not_join_the_next() -> None:
    assert letter_forms("ب", joins=True) == ("ب", "بـ", "ـبـ", "ـب")
    assert letter_forms("د", joins=False) == ("د", "د", "ـد", "ـد")


def test_the_alphabet_chapter_is_served_first_only_when_asked_for(
    api_client: APIClient, published: Any
) -> None:
    plain = api_client.get("/api/v1/tajweed/courses/tajweed?language=ru").json()
    assert all(lesson.get("kind") is None for lesson in plain["lessons"])
    assert plain["sections"][0]["slug"] == "noon-sakinah"

    document = api_client.get("/api/v1/tajweed/courses/tajweed?language=ru&basics=1").json()
    section = document["sections"][0]
    assert section["slug"] == "alphabet"
    assert section["title"] == "Алфавит и звуки"
    assert section["lessons"] == [lesson.slug for lesson in BASICS_LESSONS]
    assert [lesson["slug"] for lesson in document["lessons"][: len(BASICS_LESSONS)]] == (
        section["lessons"]
    )
    # The rest of the course is untouched, chapters and plain texts included.
    assert document["sections"][1:] == plain["sections"]
    assert document["lessons"][len(BASICS_LESSONS) :] == plain["lessons"]
    letters = document["lessons"][0]["tables"][0]
    assert letters["groups"][0]["rows"][1] == ["Ба", "ب", "بـ", "ـبـ", "ـب"]
    # A lesson without a target has no examples.
    response = api_client.get("/api/v1/tajweed/courses/tajweed/lessons/letters/examples")
    assert response.status_code == 404


def test_a_version_with_its_own_alphabet_lessons_keeps_them() -> None:
    document = {
        "course": {"language": "ru"},
        "sections": [{"slug": "alphabet", "title": "…", "lessons": ["letters"]}],
        "lessons": [{"slug": "letters", "target": "izhar"}],
    }
    assert with_basics(document) == document


def test_the_basics_contract_example_is_what_the_server_sends() -> None:
    path = Path(__file__).resolve().parents[3] / "docs" / "tajweed" / "course-basics.example.json"
    example = json.loads(path.read_text(encoding="utf-8"))
    assert example == {
        "section": basics_section("ru"),
        "lessons": [basics_lesson(lesson, "ru") for lesson in BASICS_LESSONS],
    }
