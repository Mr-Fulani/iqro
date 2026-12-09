# Operator-facing text is intentionally Russian.
# ruff: noqa: RUF001
"""A course draft from a JSON file in git: the course and its lessons, chapter by chapter.

A big course (fasting, for one) is easier to write as one file than lesson by
lesson in the admin. The file only creates the draft: the owner reads it in
the admin, prepares a release, signs and publishes it as with any course
(docs/courses/import.md). An existing course is never overwritten.
"""

from __future__ import annotations

import re
from collections.abc import Mapping
from dataclasses import dataclass
from typing import Any

from django.core.exceptions import ValidationError
from django.db import transaction

from quran_backend.modules.courses.document import Problem, build_snapshot, readiness
from quran_backend.modules.courses.models import (
    COURSE_LANGUAGES,
    MAX_NOTES_CHARS,
    MAX_SOURCES_CHARS,
    Course,
    CourseChapter,
    CourseLesson,
    validate_course_slug,
)

FORMAT = "iqro-course-draft/1"
SLUG_PATTERN = r"^[a-z0-9]+(?:-[a-z0-9]+)*$"

# Field: the most characters a language may have (the admin's limits).
COURSE_FIELDS = {"title": 120, "summary": 400, "source": 300}
CHAPTER_FIELDS = {"title": 120}
LESSON_FIELDS = {
    "title": 120,
    "summary": 300,
    "notes": MAX_NOTES_CHARS,
    "sources": MAX_SOURCES_CHARS,
}
REQUIRED = {"title"}


class CourseImportError(ValueError):
    """Every problem of the file at once, so it is fixed in one pass."""

    def __init__(self, problems: list[str]) -> None:
        self.problems = problems
        super().__init__("\n".join(problems))


@dataclass(frozen=True, slots=True)
class ImportResult:
    course: Course
    chapters: int
    lessons: int
    lesson_slugs: set[str]
    # What each language still lacks before a release, as the admin counts it.
    readiness: dict[str, list[Problem]]


def _slug(value: object) -> bool:
    return isinstance(value, str) and len(value) <= 64 and re.match(SLUG_PATTERN, value) is not None


def _texts(
    value: object, fields: Mapping[str, int], where: str, problems: list[str]
) -> dict[str, dict[str, str]]:
    """`{field: {language: text}}` with every language filled ("" when absent)."""
    texts: dict[str, dict[str, str]] = {}
    item = value if isinstance(value, Mapping) else {}
    for field, maximum in fields.items():
        raw = item.get(field, {})
        if not isinstance(raw, Mapping):
            problems.append(f"{where}: {field} — объект с текстами по языкам.")
            raw = {}
        unknown = set(raw) - set(COURSE_LANGUAGES)
        if unknown:
            problems.append(f"{where}: {field} — неизвестные языки {', '.join(sorted(unknown))}.")
        texts[field] = {}
        for language in COURSE_LANGUAGES:
            text = raw.get(language, "")
            if not isinstance(text, str):
                problems.append(f"{where}: {field} [{language}] — не строка.")
                text = ""
            if len(text) > maximum:
                problems.append(f"{where}: {field} [{language}] длиннее {maximum} знаков.")
            texts[field][language] = text
        # Russian first (owner's decision 1): a field that is required is written in ru.
        if field in REQUIRED and not texts[field]["ru"].strip():
            problems.append(f"{where}: нет {field} [ru].")
    return texts


def _lesson(lesson: object, where: str, seen: set[str], problems: list[str]) -> dict[str, Any]:
    if not isinstance(lesson, Mapping):
        problems.append(f"{where}: не объект.")
        lesson = {}
    slug = lesson.get("slug")
    if not _slug(slug):
        problems.append(f"{where}: slug — латинские буквы, цифры и дефисы.")
    elif slug in seen:
        problems.append(f"{where}: slug «{slug}» уже есть в курсе.")
    else:
        seen.add(str(slug))
    minutes = lesson.get("minutes")
    if minutes is not None and (
        not isinstance(minutes, int) or isinstance(minutes, bool) or not 1 <= minutes <= 300
    ):
        problems.append(f"{where}: minutes — целое от 1 до 300 или нет поля.")
    return {"slug": slug, "minutes": minutes, **_texts(lesson, LESSON_FIELDS, where, problems)}


def _chapter(chapter: object, where: str, seen: set[str], problems: list[str]) -> dict[str, Any]:
    if not isinstance(chapter, Mapping):
        problems.append(f"{where}: не объект.")
        chapter = {}
    texts = _texts(chapter, CHAPTER_FIELDS, where, problems)
    lessons = chapter.get("lessons")
    if not isinstance(lessons, list) or not lessons:
        problems.append(f"{where}: нет тем (lessons).")
        lessons = []
    return {
        **texts,
        "lessons": [
            _lesson(lesson, f"{where}, тема {number}", seen, problems)
            for number, lesson in enumerate(lessons, start=1)
        ],
    }


def parse_course_draft(data: object) -> dict[str, Any]:
    """The file checked and normalised, or CourseImportError with every problem."""
    problems: list[str] = []
    if not isinstance(data, Mapping):
        raise CourseImportError(["Файл должен быть JSON-объектом."])
    if data.get("format") != FORMAT:
        problems.append(f"format должен быть {FORMAT!r}.")
    course = data.get("course")
    if not isinstance(course, Mapping):
        raise CourseImportError([*problems, "Нет раздела course."])
    slug = course.get("slug")
    if not _slug(slug):
        problems.append("course.slug: латинские буквы, цифры и дефисы, до 64 знаков.")
    else:
        try:
            validate_course_slug(str(slug))
        except ValidationError as error:
            problems += [str(message) for message in error.messages]
    course_texts = _texts(course, COURSE_FIELDS, "Курс", problems)

    chapters = data.get("chapters")
    if not isinstance(chapters, list) or not chapters:
        problems.append("chapters: список глав, хотя бы одна.")
        chapters = []
    seen: set[str] = set()
    parsed_chapters = [
        _chapter(chapter, f"Глава {number}", seen, problems)
        for number, chapter in enumerate(chapters, start=1)
    ]
    if problems:
        raise CourseImportError(problems)
    return {
        "course": {"slug": slug, **course_texts},
        "chapters": parsed_chapters,
    }


def import_course_draft(data: object, *, dry_run: bool = False) -> ImportResult:
    """Creates the course, its chapters and lessons in the file's order; nothing when `dry_run`.

    A file with a single chapter makes a course without chapters: one list of
    lessons, as a course written in the admin (docs/courses/import.md).
    """
    draft = parse_course_draft(data)
    slug = draft["course"]["slug"]
    if Course.objects.filter(slug=slug).exists():
        raise CourseImportError(
            [f"Курс «{slug}» уже есть. Импорт не перезаписывает курс: правьте его в админке."]
        )
    with transaction.atomic():
        course = Course(slug=slug)
        for field in COURSE_FIELDS:
            for language in COURSE_LANGUAGES:
                setattr(course, f"{field}_{language}", draft["course"][field][language])
        course.full_clean()
        course.save()
        position = 0
        grouped = len(draft["chapters"]) > 1
        for number, chapter in enumerate(draft["chapters"], start=1):
            group = None
            if grouped:
                group = CourseChapter(course=course, position=number)
                for language in COURSE_LANGUAGES:
                    setattr(group, f"title_{language}", chapter["title"][language])
                group.full_clean()
                group.save()
            for lesson in chapter["lessons"]:
                position += 1
                item = CourseLesson(
                    course=course,
                    chapter=group,
                    slug=lesson["slug"],
                    position=position,
                    minutes=lesson["minutes"],
                )
                for field in LESSON_FIELDS:
                    for language in COURSE_LANGUAGES:
                        setattr(item, f"{field}_{language}", lesson[field][language])
                item.full_clean()
                item.save()
        result = ImportResult(
            course=course,
            chapters=len(draft["chapters"]),
            lessons=position,
            lesson_slugs={
                lesson["slug"] for chapter in draft["chapters"] for lesson in chapter["lessons"]
            },
            readiness=readiness(build_snapshot(course)),
        )
        if dry_run:
            transaction.set_rollback(True)
    return result
