# Operator-facing text is intentionally Russian.
# ruff: noqa: RUF001
"""A quiz's snapshot, its readiness per language and the documents clients get.

The stored document keeps the course and lesson slugs; the API turns them
into `course` and `lesson` only while that course and lesson are published on
the document's language (docs/courses/quiz.md).
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Any

from quran_backend.modules.core.editorial.markup import direction, parse_notes
from quran_backend.modules.courses.document import checksum, editor_languages
from quran_backend.modules.courses.models import Course
from quran_backend.modules.quizzes.models import (
    MAX_EXPLANATION_CHARS,
    MAX_OPTIONS,
    MIN_OPTIONS,
    QUIZ_LANGUAGES,
    Quiz,
    QuizQuestionKind,
)

SCHEMA_VERSION = 1
QUIZ_TEXTS = ("title", "summary")
QUESTION_TEXTS = ("prompt", "explanation", "source")
# «Верно» / «Неверно» of a true/false question on each language.
TRUE_FALSE = {
    "ru": ("Верно", "Неверно"),
    "en": ("True", "False"),
    "ar": ("صحيح", "خطأ"),
    "tr": ("Doğru", "Yanlış"),
}
SECONDS_PER_QUESTION = 30


def build_snapshot(quiz: Quiz) -> dict[str, Any]:
    """The quiz as it is now in the admin, every language."""
    questions = []
    for question in quiz.questions.order_by("position", "created_at").prefetch_related("options"):
        item: dict[str, Any] = {
            "id": str(question.pk),
            "kind": question.kind,
            "keep_order": question.keep_order,
            "answer": question.answer,
            "lesson_slug": question.lesson_slug,
            "options": [
                {
                    "id": str(option.pk),
                    "correct": option.is_correct,
                    "text": {
                        language: option.text("text", language) for language in QUIZ_LANGUAGES
                    },
                }
                for option in question.options.all()
            ]
            if question.kind == QuizQuestionKind.SINGLE
            else [],
        }
        for field in QUESTION_TEXTS:
            item[field] = {language: question.text(field, language) for language in QUIZ_LANGUAGES}
        item["checksum"] = checksum(item)
        questions.append(item)
    return {
        "quiz": {
            "slug": quiz.slug,
            "course_slug": quiz.course_slug,
            **{
                field: {language: quiz.text(field, language) for language in QUIZ_LANGUAGES}
                for field in QUIZ_TEXTS
            },
        },
        "questions": questions,
    }


@dataclass(frozen=True, slots=True)
class Problem:
    """What a language lacks; `question` is the question id to link to, or "" for the quiz."""

    text: str
    question: str = ""


def structure_problems(question: dict[str, Any]) -> list[str]:
    """Rules of 6.3 that do not depend on the language."""
    if question["kind"] == QuizQuestionKind.TRUE_FALSE:
        return [] if question["answer"] is not None else ["не выбран верный ответ"]
    problems = []
    options = question["options"]
    if not MIN_OPTIONS <= len(options) <= MAX_OPTIONS:
        problems.append(f"нужно от {MIN_OPTIONS} до {MAX_OPTIONS} вариантов")
    correct = sum(option["correct"] for option in options)
    if correct != 1:
        problems.append(f"верный вариант должен быть ровно один (сейчас {correct})")
    return problems


def course_lessons(course_slug: str) -> set[str] | None:
    """The lesson slugs of the course in the admin now, or None when there is no such course."""
    course = Course.objects.filter(slug=course_slug).first()
    if course is None:
        return None
    return set(course.lessons.values_list("slug", flat=True))


def question_problems(
    question: dict[str, Any], language: str, *, course_slug: str, lessons: set[str] | None
) -> list[str]:
    """What one question lacks on one language."""
    problems = structure_problems(question)
    if not question["prompt"][language].strip():
        problems.append("нет текста вопроса")
    if not question["source"][language].strip():
        problems.append("нет источника")
    if len(question["explanation"][language]) > MAX_EXPLANATION_CHARS:
        problems.append(f"пояснение длиннее {MAX_EXPLANATION_CHARS} знаков")
    if any(not option["text"][language].strip() for option in question["options"]):
        problems.append("не у всех вариантов есть текст")
    slug = question["lesson_slug"]
    if slug and not course_slug:
        problems.append("тема указана, а курс викторины — нет")
    elif slug and lessons is not None and slug not in lessons:
        problems.append(f"темы «{slug}» нет в курсе")
    return problems


def readiness(snapshot: dict[str, Any]) -> dict[str, list[Problem]]:
    """Problems per language; a language without problems may be released."""
    quiz = snapshot["quiz"]
    questions = snapshot["questions"]
    course_slug = quiz["course_slug"]
    lessons = course_lessons(course_slug) if course_slug else set()
    result: dict[str, list[Problem]] = {}
    for language in QUIZ_LANGUAGES:
        problems = []
        if not quiz["title"][language].strip():
            problems.append(Problem("Нет названия викторины."))
        if lessons is None:
            problems.append(Problem(f"Курса «{course_slug}» нет: исправьте адрес курса."))
        if not questions:
            problems.append(Problem("В викторине нет ни одного вопроса."))
        for number, question in enumerate(questions, start=1):
            problems += [
                Problem(f"Вопрос {number}: {text}.", question["id"])
                for text in question_problems(
                    question, language, course_slug=course_slug, lessons=lessons
                )
            ]
        result[language] = problems
    return result


def warnings(snapshot: dict[str, Any], language: str) -> list[Problem]:
    """Not blocking: a question without an explanation (6.3)."""
    return [
        Problem(f"Вопрос {number}: нет пояснения после ответа.", question["id"])
        for number, question in enumerate(snapshot["questions"], start=1)
        if not question["explanation"][language].strip()
    ]


def untranslated(snapshot: dict[str, Any], language: str) -> bool:
    texts = [snapshot["quiz"][field][language] for field in QUIZ_TEXTS]
    for question in snapshot["questions"]:
        texts += [question[field][language] for field in QUESTION_TEXTS]
        texts += [option["text"][language] for option in question["options"]]
    return not any(text.strip() for text in texts)


def ready_languages(snapshot: dict[str, Any]) -> list[str]:
    return [language for language, problems in readiness(snapshot).items() if not problems]


def _options(question: dict[str, Any], language: str) -> tuple[list[dict[str, str]], str]:
    if question["kind"] == QuizQuestionKind.TRUE_FALSE:
        yes, no = TRUE_FALSE[language]
        options = [
            {"key": "true", "text": yes, "dir": direction([yes])},
            {"key": "false", "text": no, "dir": direction([no])},
        ]
        return options, "true" if question["answer"] else "false"
    options = []
    correct = ""
    for option in question["options"]:
        text = option["text"][language].strip()
        options.append({"key": option["id"], "text": text, "dir": direction([text])})
        if option["correct"]:
            correct = option["id"]
    return options, correct


def build_document(
    snapshot: dict[str, Any], *, language: str, version: str, languages: list[str]
) -> dict[str, Any]:
    """The stored document of one language.

    `quiz.course_slug` and each question's `lesson_slug` stay as slugs; the API
    replaces them with `course` and `lesson` (`public_document`).
    """
    quiz = snapshot["quiz"]
    questions = []
    for question in snapshot["questions"]:
        options, correct = _options(question, language)
        prompt = question["prompt"][language].strip()
        questions.append(
            {
                "key": question["id"],
                "kind": question["kind"],
                "keep_order": question["keep_order"]
                or question["kind"] == QuizQuestionKind.TRUE_FALSE,
                "prompt": prompt,
                "dir": direction([prompt]),
                "options": options,
                "correct": correct,
                "explanation": parse_notes(question["explanation"][language]),
                "source": question["source"][language].strip(),
                "lesson_slug": question["lesson_slug"],
            }
        )
    return {
        "schema_version": SCHEMA_VERSION,
        "quiz": {
            "slug": quiz["slug"],
            "version": version,
            "language": language,
            "languages": sorted(languages),
            "title": quiz["title"][language].strip(),
            "summary": quiz["summary"][language].strip(),
            "course_slug": quiz["course_slug"],
        },
        "questions": questions,
    }


def catalog_card(document: dict[str, Any]) -> dict[str, Any]:
    """The list entry on the document's language, without `course` and `published_at`."""
    quiz = document["quiz"]
    count = len(document["questions"])
    return {
        "slug": quiz["slug"],
        "version": quiz["version"],
        "title": quiz["title"],
        "summary": quiz["summary"],
        "question_count": count,
        "minutes": max(1, math.ceil(count * SECONDS_PER_QUESTION / 60)),
        "course_slug": quiz["course_slug"],
    }


def changes(old: dict[str, Any] | None, new: dict[str, Any]) -> list[str]:
    """Human-readable differences between two snapshots, in quiz order."""
    if old is None:
        return []
    found: list[str] = []
    labels = {"title": "изменено название", "summary": "изменено описание"}
    for field in QUIZ_TEXTS:
        languages = _changed_languages(old["quiz"][field], new["quiz"][field])
        if languages:
            found.append(f"Викторина: {labels[field]} ({languages})")
    if old["quiz"]["course_slug"] != new["quiz"]["course_slug"]:
        found.append("Викторина: изменён курс")
    before = {question["id"]: question for question in old["questions"]}
    new_ids = [question["id"] for question in new["questions"]]
    question_labels = {
        "prompt": "изменён текст",
        "explanation": "изменено пояснение",
        "source": "изменён источник",
    }
    for number, question in enumerate(new["questions"], start=1):
        previous = before.get(question["id"])
        name = f"Вопрос {number}"
        if previous is None:
            found.append(f"{name}: новый вопрос «{question['prompt']['ru']}»")
            continue
        if previous["checksum"] == question["checksum"]:
            continue
        parts = [
            f"{label} ({languages})"
            for field, label in question_labels.items()
            if (languages := _changed_languages(previous[field], question[field]))
        ]
        if previous["options"] != question["options"] or previous["answer"] != question["answer"]:
            parts.append("изменены варианты или верный ответ")
        if previous["kind"] != question["kind"]:
            parts.append("изменён тип вопроса")
        if previous["keep_order"] != question["keep_order"]:
            parts.append("изменено перемешивание")
        if previous["lesson_slug"] != question["lesson_slug"]:
            parts.append("изменена тема курса")
        found.append(f"{name}: {'; '.join(parts)}")
    found.extend(
        f"Удалён вопрос «{question['prompt']['ru']}»"
        for question in old["questions"]
        if question["id"] not in new_ids
    )
    kept = [question["id"] for question in old["questions"] if question["id"] in new_ids]
    if kept != [question_id for question_id in new_ids if question_id in before]:
        found.append("Изменён порядок вопросов")
    return found


def _changed_languages(old: dict[str, str], new: dict[str, str]) -> str:
    return ", ".join(
        language for language in editor_languages() if old.get(language) != new.get(language)
    )
