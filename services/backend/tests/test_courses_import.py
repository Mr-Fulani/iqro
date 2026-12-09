# ruff: noqa: RUF001
from __future__ import annotations

import copy
import json
from io import StringIO
from pathlib import Path
from typing import Any

import pytest
from django.core.management import CommandError, call_command

from quran_backend.modules.courses.course_import import CourseImportError, import_course_draft
from quran_backend.modules.courses.models import Course, CourseLesson
from quran_backend.modules.courses.quiz_draft import QuizDraftError, check_quiz_draft

DOCS = Path(__file__).resolve().parents[3] / "docs" / "courses"
COURSE_FILE = DOCS / "course-import.example.json"
QUIZ_FILE = DOCS / "quiz-import.example.json"


def _example(path: Path) -> dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


@pytest.mark.django_db
def test_the_example_becomes_a_draft_with_lessons_in_chapter_order() -> None:
    result = import_course_draft(_example(COURSE_FILE))
    assert (result.chapters, result.lessons) == (2, 3)
    course = Course.objects.get(slug="primer-kursa")
    assert course.title_ru == "Пример курса"
    assert course.live_release is None
    lessons = list(course.lessons.order_by("position"))
    assert [lesson.slug for lesson in lessons] == ["tema-1", "tema-2", "tema-3"]
    chapters = list(course.chapters.all())
    assert [chapter.title_ru for chapter in chapters] == [
        chapter["title"]["ru"] for chapter in _example(COURSE_FILE)["chapters"]
    ]
    assert [lesson.chapter_id for lesson in lessons] == [chapters[0].pk] * 2 + [chapters[1].pk]
    assert lessons[0].minutes == 3
    assert lessons[1].minutes is None
    assert lessons[0].sources_ru == "Источник 1\nИсточник 2"
    # Russian is written; the other languages wait for translation, as in the admin.
    assert result.readiness["ru"] == []
    assert result.readiness["en"]


@pytest.mark.django_db
def test_a_file_with_one_chapter_makes_a_course_without_chapters() -> None:
    data = _example(COURSE_FILE)
    data["chapters"] = [{"title": {"ru": "Все темы"}, "lessons": [*data["chapters"][0]["lessons"]]}]
    import_course_draft(data)
    course = Course.objects.get(slug="primer-kursa")
    assert not course.chapters.exists()
    assert not course.lessons.filter(chapter__isnull=False).exists()


@pytest.mark.django_db
def test_a_check_creates_nothing_and_an_existing_course_is_never_overwritten() -> None:
    import_course_draft(_example(COURSE_FILE), dry_run=True)
    assert not Course.objects.exists()
    import_course_draft(_example(COURSE_FILE))
    with pytest.raises(CourseImportError, match="уже есть"):
        import_course_draft(_example(COURSE_FILE))
    assert CourseLesson.objects.count() == 3


def test_every_problem_of_a_course_file_is_named_at_once() -> None:
    data = copy.deepcopy(_example(COURSE_FILE))
    data["course"]["slug"] = "tajweed"
    data["chapters"][0]["lessons"][1]["slug"] = "tema-1"
    data["chapters"][1]["lessons"][0]["title"] = {"ru": "", "xx": "?"}
    data["chapters"][1]["lessons"][0]["notes"] = {"ru": "a" * 20_001}
    data["chapters"].append({"title": {"ru": "Пустая"}, "lessons": []})
    with pytest.raises(CourseImportError) as error:
        import_course_draft(data)
    text = str(error.value)
    for expected in (
        "занят разделом сайта",
        "slug «tema-1» уже есть",
        "неизвестные языки xx",
        "нет title [ru]",
        "длиннее 20000 знаков",
        "Глава 3: нет тем",
    ):
        assert expected in text


def test_the_quiz_example_follows_the_quiz_rules() -> None:
    assert check_quiz_draft(_example(QUIZ_FILE), course_lessons={"tema-1", "tema-2"}) == 2
    data = copy.deepcopy(_example(QUIZ_FILE))
    single, true_false = data["quizzes"][0]["questions"]
    single["options"][1]["correct"] = True
    single["source"] = {}
    true_false["options"] = []
    del true_false["answer"]
    data["quizzes"][0]["slug"] = "preview"
    with pytest.raises(QuizDraftError) as error:
        check_quiz_draft(data, course_lessons={"tema-1"})
    text = str(error.value)
    for expected in (
        "ровно один (сейчас 2)",
        "нет source [ru]",
        "у true_false нет options",
        "answer — true",
        "темы «tema-2» нет в курсе",
        "не new/preview/events",
    ):
        assert expected in text


@pytest.mark.django_db
def test_the_command_checks_or_creates_and_reports_what_each_language_lacks() -> None:
    out = StringIO()
    call_command(
        "import_course", str(COURSE_FILE), "--quizzes", str(QUIZ_FILE), "--check", stdout=out
    )
    assert "Проверен курс «primer-kursa»: глав 2, тем 3, вопросов викторин 2." in out.getvalue()
    assert "ru: готов к выпуску." in out.getvalue()
    assert not Course.objects.exists()
    call_command("import_course", str(COURSE_FILE), stdout=StringIO())
    assert Course.objects.filter(slug="primer-kursa").exists()
    with pytest.raises(CommandError, match="уже есть"):
        call_command("import_course", str(COURSE_FILE), stdout=StringIO())


@pytest.mark.django_db
def test_the_uraza_course_and_its_quizzes_import_cleanly_in_every_language() -> None:
    course = _example(DOCS / "uraza" / "course.json")
    result = import_course_draft(course, dry_run=True)
    assert (result.chapters, result.lessons) == (11, 34)
    # Every language is complete and its notes markup and links pass the release check.
    assert result.readiness == {language: [] for language in ("ar", "en", "ru", "tr")}
    questions = check_quiz_draft(
        _example(DOCS / "uraza" / "quizzes.json"), course_lessons=result.lesson_slugs
    )
    assert questions == 62
