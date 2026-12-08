# Operator-facing text is intentionally Russian.
# ruff: noqa: RUF001
"""Quiz questions written in git before the «Quiz» section exists.

The `quizzes` module (docs/courses/plan.md, 6.3 and 6.6; stage 3) is not built
yet. Questions for a course are written now in this format and checked
against the rules of 6.3, so they import as they are once the module is
there (docs/courses/import.md, «Вопросы викторины»).
"""

from __future__ import annotations

import re
from collections.abc import Mapping
from typing import Any

from quran_backend.modules.courses.models import COURSE_LANGUAGES

FORMAT = "iqro-quiz-draft/1"
KINDS = ("single", "true_false")
RESERVED_SLUGS = frozenset({"new", "preview", "events"})
SLUG = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
MIN_OPTIONS, MAX_OPTIONS = 2, 6

QUIZ_FIELDS = {"title": 120, "summary": 300}
QUESTION_FIELDS = {"prompt": 300, "explanation": 1500, "source": 300}
OPTION_FIELDS = {"text": 160}
# A religious text needs its source (6.3): every question has a prompt and a source in ru.
REQUIRED = {"title", "prompt", "source", "text"}


class QuizDraftError(ValueError):
    def __init__(self, problems: list[str]) -> None:
        self.problems = problems
        super().__init__("\n".join(problems))


def _slug(value: object, *, blank: bool = False) -> bool:
    if blank and value in ("", None):
        return True
    return isinstance(value, str) and len(value) <= 64 and SLUG.match(value) is not None


def _texts(item: Mapping[str, Any], fields: Mapping[str, int], where: str) -> list[str]:
    problems = []
    for field, maximum in fields.items():
        raw = item.get(field, {})
        if not isinstance(raw, Mapping):
            problems.append(f"{where}: {field} — объект с текстами по языкам.")
            continue
        unknown = set(raw) - set(COURSE_LANGUAGES)
        if unknown:
            problems.append(f"{where}: {field} — неизвестные языки {', '.join(sorted(unknown))}.")
        for language, text in raw.items():
            if not isinstance(text, str):
                problems.append(f"{where}: {field} [{language}] — не строка.")
            elif len(text) > maximum:
                problems.append(f"{where}: {field} [{language}] длиннее {maximum} знаков.")
        if field in REQUIRED and not str(raw.get("ru") or "").strip():
            problems.append(f"{where}: нет {field} [ru].")
    return problems


def _options(options: object, where: str) -> list[str]:
    if not isinstance(options, list) or not MIN_OPTIONS <= len(options) <= MAX_OPTIONS:
        return [f"{where}: options — от {MIN_OPTIONS} до {MAX_OPTIONS} вариантов."]
    problems: list[str] = []
    correct = 0
    for number, option in enumerate(options, start=1):
        at = f"{where}, вариант {number}"
        if not isinstance(option, Mapping):
            problems.append(f"{at}: не объект.")
            continue
        problems += _texts(option, OPTION_FIELDS, at)
        if not isinstance(option.get("correct", False), bool):
            problems.append(f"{at}: correct — true или false.")
        correct += option.get("correct") is True
    if correct != 1:
        problems.append(f"{where}: верный вариант должен быть ровно один (сейчас {correct}).")
    return problems


def _question(question: object, where: str, lessons: set[str] | None) -> list[str]:
    if not isinstance(question, Mapping):
        return [f"{where}: не объект."]
    problems = _texts(question, QUESTION_FIELDS, where)
    kind = question.get("kind")
    if kind not in KINDS:
        problems.append(f"{where}: kind — single или true_false.")
    if not isinstance(question.get("keep_order", False), bool):
        problems.append(f"{where}: keep_order — true или false.")
    lesson = question.get("lesson_slug", "")
    if not _slug(lesson, blank=True):
        problems.append(f"{where}: lesson_slug — slug темы курса или пусто.")
    elif lessons is not None and lesson and lesson not in lessons:
        problems.append(f"{where}: темы «{lesson}» нет в курсе.")
    if kind == "true_false":
        # «Верно» / «Неверно» come from the interface dictionary (6.3): only the answer here.
        if not isinstance(question.get("answer"), bool):
            problems.append(f"{where}: answer — true (верно) или false (неверно).")
        if "options" in question:
            problems.append(f"{where}: у true_false нет options, только answer.")
    elif kind == "single":
        problems += _options(question.get("options"), where)
    return problems


def check_quiz_draft(data: object, *, course_lessons: set[str] | None = None) -> int:
    """The number of questions, or QuizDraftError with every problem.

    `course_lessons` — slugs of the course's lessons, to check `lesson_slug`.
    """
    if not isinstance(data, Mapping):
        raise QuizDraftError(["Файл должен быть JSON-объектом."])
    problems: list[str] = []
    if data.get("format") != FORMAT:
        problems.append(f"format должен быть {FORMAT!r}.")
    quizzes = data.get("quizzes")
    if not isinstance(quizzes, list) or not quizzes:
        raise QuizDraftError([*problems, "quizzes: список викторин, хотя бы одна."])
    slugs: set[str] = set()
    count = 0
    for number, quiz in enumerate(quizzes, start=1):
        where = f"Викторина {number}"
        if not isinstance(quiz, Mapping):
            problems.append(f"{where}: не объект.")
            continue
        slug = quiz.get("slug")
        if not _slug(slug) or slug in RESERVED_SLUGS:
            problems.append(
                f"{where}: slug — латинские буквы, цифры и дефисы; не new/preview/events."
            )
        elif slug in slugs:
            problems.append(f"{where}: slug «{slug}» повторяется.")
        else:
            slugs.add(str(slug))
        if not _slug(quiz.get("course_slug", ""), blank=True):
            problems.append(f"{where}: course_slug — slug курса или пусто.")
        problems += _texts(quiz, QUIZ_FIELDS, where)
        questions = quiz.get("questions")
        if not isinstance(questions, list) or not questions:
            problems.append(f"{where}: нет вопросов.")
            continue
        for index, question in enumerate(questions, start=1):
            problems += _question(question, f"{where}, вопрос {index}", course_lessons)
        count += len(questions)
    if problems:
        raise QuizDraftError(problems)
    return count
