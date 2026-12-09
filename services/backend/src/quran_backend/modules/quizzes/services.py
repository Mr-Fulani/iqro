# Operator-facing text is intentionally Russian.
# ruff: noqa: RUF001
"""Release cycle of a quiz: prepare → (return) → sign → publish → hide / roll back.

The same steps and rules as a course (courses/services.py, plan.md 6.4), with
the quiz's own permissions, strict-review setting and cache event.
"""

from __future__ import annotations

from typing import Any

from django.conf import settings
from django.contrib.admin.models import ADDITION, CHANGE, LogEntry
from django.contrib.contenttypes.models import ContentType
from django.core.exceptions import PermissionDenied
from django.db import transaction
from django.db.models import Max
from django.utils import timezone

from quran_backend.modules.alerts.services import quiz_release_event
from quran_backend.modules.core.content_revalidation import enqueue_quiz_change
from quran_backend.modules.courses.document import MAX_DOCUMENT_BYTES, canonical_json, checksum
from quran_backend.modules.quizzes.document import (
    build_document,
    build_snapshot,
    catalog_card,
    readiness,
)
from quran_backend.modules.quizzes.models import (
    QUIZ_LANGUAGES,
    Quiz,
    QuizDocument,
    QuizQuestion,
    QuizRelease,
    QuizReleaseStatus,
)

MAX_REVIEW_NOTE = 2000
MAX_REASON = 300


class QuizReleaseError(Exception):
    def __init__(self, problems: list[str]) -> None:
        super().__init__("; ".join(problems))
        self.problems = problems


def can_sign(user: Any) -> bool:
    return bool(user.has_perm("quizzes.sign_quiz"))


def can_publish(user: Any) -> bool:
    return bool(user.has_perm("quizzes.publish_quiz"))


def _require(allowed: bool) -> None:
    if not allowed:
        raise PermissionDenied


def _locked_quiz(quiz_id: Any) -> Quiz:
    return Quiz.objects.select_for_update().get(pk=quiz_id)


def _locked_release(release: QuizRelease) -> QuizRelease:
    return QuizRelease.objects.select_for_update().select_related("quiz").get(pk=release.pk)


@transaction.atomic
def prepare_release(
    quiz: Quiz, user: Any, *, languages: list[str], change_note: str
) -> QuizRelease:
    """Freezes the quiz as release N «на проверке» with a document per language."""
    _require(user.has_perm("quizzes.change_quiz"))
    quiz = _locked_quiz(quiz.pk)
    problems: list[str] = []
    in_review = quiz.releases.filter(status=QuizReleaseStatus.IN_REVIEW).first()
    if in_review is not None:
        problems.append(
            f"Выпуск {in_review.number} уже на проверке. Отзовите его или дождитесь подписи."
        )
    change_note = change_note.strip()
    if not change_note:
        problems.append("Напишите, что изменилось.")
    elif len(change_note) > 500:
        problems.append("«Что изменилось» — не больше 500 знаков.")
    chosen = [language for language in QUIZ_LANGUAGES if language in set(languages)]
    if not chosen:
        problems.append("Отметьте хотя бы один язык.")
    snapshot = build_snapshot(quiz)
    missing = readiness(snapshot)
    problems += [
        f"{language}: {problem.text}" for language in chosen for problem in missing[language]
    ]
    digest = checksum(snapshot)
    live = quiz.live_release
    if live is not None and live.checksum_sha256 == digest and sorted(live.languages) == chosen:
        problems.append(f"Нет изменений с выпуска {live.number}, который на сайте.")
    if problems:
        raise QuizReleaseError(problems)
    number = (quiz.releases.aggregate(last=Max("number"))["last"] or 0) + 1
    release = QuizRelease.objects.create(
        quiz=quiz,
        number=number,
        based_on=live,
        languages=chosen,
        snapshot=snapshot,
        checksum_sha256=digest,
        change_note=change_note,
        submitted_by=user,
        submitted_at=timezone.now(),
    )
    for language in chosen:
        payload = build_document(
            snapshot, language=language, version=release.version, languages=chosen
        )
        encoded = canonical_json(payload)
        if len(encoded) > MAX_DOCUMENT_BYTES:
            raise QuizReleaseError([f"{language}: документ больше 2 МиБ. Разделите викторину."])
        QuizDocument.objects.create(
            release=release,
            language=language,
            payload=payload,
            card=catalog_card(payload),
            checksum_sha256=checksum(payload),
            bytes=len(encoded),
        )
    quiz_release_event(release, "in_review", user, change_note)
    return release


@transaction.atomic
def withdraw_from_review(release: QuizRelease, user: Any) -> QuizRelease:
    release = _locked_release(release)
    _require(release.submitted_by_id == user.pk or can_sign(user))
    _expect(release, QuizReleaseStatus.IN_REVIEW, "Отозвать можно только выпуск на проверке.")
    release.status = QuizReleaseStatus.RETURNED
    release.save(update_fields=["status", "updated_at"])
    return release


@transaction.atomic
def return_for_rework(release: QuizRelease, user: Any, *, comment: str) -> QuizRelease:
    _require(can_sign(user))
    release = _locked_release(release)
    _expect(release, QuizReleaseStatus.IN_REVIEW, "Вернуть можно только выпуск на проверке.")
    comment = comment.strip()
    if not comment:
        raise QuizReleaseError(["Напишите, что исправить."])
    if len(comment) > MAX_REVIEW_NOTE:
        raise QuizReleaseError([f"Комментарий — не больше {MAX_REVIEW_NOTE} знаков."])
    release.status = QuizReleaseStatus.RETURNED
    release.review_note = comment
    release.save(update_fields=["status", "review_note", "updated_at"])
    return release


@transaction.atomic
def sign_release(release: QuizRelease, user: Any, *, note: str = "") -> QuizRelease:
    _require(can_sign(user))
    release = _locked_release(release)
    _expect(release, QuizReleaseStatus.IN_REVIEW, "Подписать можно только выпуск на проверке.")
    if settings.QUIZZES_STRICT_REVIEW and user.pk in release_authors(release):
        raise QuizReleaseError(
            ["Строгий режим: подписывает не тот, кто готовил выпуск или правил его вопросы."]
        )
    if len(note.strip()) > MAX_REVIEW_NOTE:
        raise QuizReleaseError([f"Примечание — не больше {MAX_REVIEW_NOTE} знаков."])
    release.status = QuizReleaseStatus.SIGNED
    release.reviewed_by = user
    release.reviewed_at = timezone.now()
    release.review_note = note.strip()
    release.save(
        update_fields=["status", "reviewed_by", "reviewed_at", "review_note", "updated_at"]
    )
    return release


@transaction.atomic
def publish_release(release: QuizRelease, user: Any) -> QuizRelease:
    """Signed → on the site; the previous live release is superseded."""
    _require(can_publish(user))
    release = _locked_release(release)
    quiz = _locked_quiz(release.quiz_id)
    _expect(release, QuizReleaseStatus.SIGNED, "Опубликовать можно только подписанный выпуск.")
    live = quiz.live_release
    if live is not None and live.number > release.number:
        raise QuizReleaseError(
            [f"На сайте более новый выпуск {live.number}. Подготовьте новый выпуск."]
        )
    now = timezone.now()
    if live is not None:
        _end(live, QuizReleaseStatus.SUPERSEDED, user, now, f"Заменён выпуском {release.number}.")
    release.status = QuizReleaseStatus.PUBLISHED
    release.published_by = user
    release.published_at = now
    release.save(update_fields=["status", "published_by", "published_at", "updated_at"])
    _go_live(quiz, release)
    quiz_release_event(release, "published", user)
    return release


@transaction.atomic
def hide_quiz(quiz: Quiz, user: Any, *, reason: str) -> Quiz:
    _require(can_publish(user))
    quiz = _locked_quiz(quiz.pk)
    if quiz.live_release is None:
        raise QuizReleaseError(["Викторины ещё нет на сайте."])
    if quiz.hidden_at is not None:
        raise QuizReleaseError(["Викторина уже скрыта."])
    quiz.hidden_reason = _reason(reason)
    quiz.hidden_at = timezone.now()
    quiz.save(update_fields=["hidden_at", "hidden_reason", "updated_at"])
    enqueue_quiz_change(action="withdrawn", quiz=quiz.slug, version=quiz.live_release.version)
    quiz_release_event(quiz.live_release, "hidden", user, quiz.hidden_reason)
    return quiz


@transaction.atomic
def show_quiz(quiz: Quiz, user: Any) -> Quiz:
    _require(can_publish(user))
    quiz = _locked_quiz(quiz.pk)
    if quiz.live_release is None or quiz.hidden_at is None:
        raise QuizReleaseError(["Викторина не скрыта."])
    quiz.hidden_at = None
    quiz.hidden_reason = ""
    quiz.save(update_fields=["hidden_at", "hidden_reason", "updated_at"])
    enqueue_quiz_change(action="activated", quiz=quiz.slug, version=quiz.live_release.version)
    quiz_release_event(quiz.live_release, "shown", user)
    return quiz


@transaction.atomic
def roll_back(
    quiz: Quiz, target: QuizRelease, user: Any, *, reason: str, faulty: bool = False
) -> QuizRelease:
    """Puts a superseded release back; the current one is superseded or withdrawn for good."""
    _require(can_publish(user))
    quiz = _locked_quiz(quiz.pk)
    target = _locked_release(target)
    if target.quiz_id != quiz.pk:
        raise QuizReleaseError(["Это выпуск другой викторины."])
    if target.status != QuizReleaseStatus.SUPERSEDED:
        raise QuizReleaseError(
            ["Вернуть можно только заменённый выпуск. Ошибочный выпуск не возвращается никогда."]
        )
    reason = _reason(reason)
    live = quiz.live_release
    if live is None:
        raise QuizReleaseError(["Викторины нет на сайте."])
    status = QuizReleaseStatus.WITHDRAWN if faulty else QuizReleaseStatus.SUPERSEDED
    _end(live, status, user, timezone.now(), reason)
    target.status = QuizReleaseStatus.PUBLISHED
    target.ended_by = None
    target.ended_at = None
    target.end_reason = ""
    target.save(update_fields=["status", "ended_by", "ended_at", "end_reason", "updated_at"])
    _go_live(quiz, target)
    quiz_release_event(target, "rolled_back", user, reason)
    return target


def release_authors(release: QuizRelease) -> set[Any]:
    """Who prepared the release or edited the quiz or its changed questions since the last one."""
    authors = {release.submitted_by_id}
    previous = {
        question["id"]: question["checksum"]
        for question in (release.based_on.snapshot["questions"] if release.based_on else [])
    }
    changed = [
        question["id"]
        for question in release.snapshot["questions"]
        if previous.get(question["id"]) != question["checksum"]
    ]
    edits = LogEntry.objects.filter(
        action_flag__in=(ADDITION, CHANGE),
        action_time__lte=release.submitted_at,
        change_message__startswith="[",
    )
    if release.based_on is not None:
        edits = edits.filter(action_time__gt=release.based_on.submitted_at)
    quiz_type = ContentType.objects.get_for_model(Quiz)
    question_type = ContentType.objects.get_for_model(QuizQuestion)
    authors |= set(
        edits.filter(content_type=quiz_type, object_id=str(release.quiz_id)).values_list(
            "user_id", flat=True
        )
    )
    authors |= set(
        edits.filter(content_type=question_type, object_id__in=changed).values_list(
            "user_id", flat=True
        )
    )
    return authors


def _expect(release: QuizRelease, status: str, message: str) -> None:
    if release.status != status:
        raise QuizReleaseError([message])


def _reason(reason: str) -> str:
    reason = reason.strip()
    if not reason:
        raise QuizReleaseError(["Укажите причину."])
    if len(reason) > MAX_REASON:
        raise QuizReleaseError([f"Причина — не больше {MAX_REASON} знаков."])
    return reason


def _end(release: QuizRelease, status: str, user: Any, when: Any, reason: str) -> None:
    release.status = status
    release.ended_by = user
    release.ended_at = when
    release.end_reason = reason
    release.save(update_fields=["status", "ended_by", "ended_at", "end_reason", "updated_at"])


def _go_live(quiz: Quiz, release: QuizRelease) -> None:
    quiz.live_release = release
    quiz.hidden_at = None
    quiz.hidden_reason = ""
    quiz.save(update_fields=["live_release", "hidden_at", "hidden_reason", "updated_at"])
    enqueue_quiz_change(action="activated", quiz=quiz.slug, version=release.version)
