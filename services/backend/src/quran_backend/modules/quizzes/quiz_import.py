# Operator-facing text is intentionally Russian.
"""Quiz drafts from a JSON file in git (`iqro-quiz-draft/1`, docs/courses/import.md).

The file only creates drafts: the owner reads them in the admin, prepares a
release, signs and publishes it. An existing quiz is never overwritten.
"""

from __future__ import annotations

from collections.abc import Mapping
from typing import Any

from django.db import transaction

from quran_backend.modules.courses.quiz_draft import QuizDraftError, check_quiz_draft
from quran_backend.modules.quizzes.models import (
    QUIZ_LANGUAGES,
    Quiz,
    QuizOption,
    QuizQuestion,
    QuizQuestionKind,
)


def _set_texts(target: Any, item: Mapping[str, Any], fields: tuple[str, ...]) -> None:
    for field in fields:
        texts = item.get(field, {})
        for language in QUIZ_LANGUAGES:
            setattr(target, f"{field}_{language}", str(texts.get(language, "")))


def import_quiz_drafts(
    data: object, *, course_lessons: set[str] | None = None, dry_run: bool = False
) -> list[Quiz]:
    """Creates every quiz of the file with its questions; nothing when `dry_run`."""
    check_quiz_draft(data, course_lessons=course_lessons)
    assert isinstance(data, Mapping)
    slugs = [quiz["slug"] for quiz in data["quizzes"]]
    existing = sorted(Quiz.objects.filter(slug__in=slugs).values_list("slug", flat=True))
    if existing:
        raise QuizDraftError(
            [
                f"Викторина «{slug}» уже есть. Импорт не перезаписывает викторины: "
                "правьте их в админке."
                for slug in existing
            ]
        )
    created = []
    with transaction.atomic():
        for position, draft in enumerate(data["quizzes"], start=1):
            quiz = Quiz(
                slug=draft["slug"], course_slug=draft.get("course_slug") or "", position=position
            )
            _set_texts(quiz, draft, ("title", "summary"))
            quiz.full_clean()
            quiz.save()
            for number, item in enumerate(draft["questions"], start=1):
                kind = item["kind"]
                question = QuizQuestion(
                    quiz=quiz,
                    position=number,
                    kind=kind,
                    keep_order=bool(item.get("keep_order", False)),
                    answer=item["answer"] if kind == QuizQuestionKind.TRUE_FALSE else None,
                    lesson_slug=item.get("lesson_slug") or "",
                )
                _set_texts(question, item, ("prompt", "explanation", "source"))
                question.full_clean()
                question.save()
                for index, option in enumerate(item.get("options", []), start=1):
                    row = QuizOption(
                        question=question, position=index, is_correct=option.get("correct") is True
                    )
                    _set_texts(row, option, ("text",))
                    row.full_clean()
                    row.save()
            created.append(quiz)
        if dry_run:
            transaction.set_rollback(True)
    return created
