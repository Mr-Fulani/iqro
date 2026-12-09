from __future__ import annotations

import logging
from collections.abc import Mapping
from functools import partial

from django.conf import settings
from django.db import transaction

from quran_backend.modules.core.tasks import notify_web_content_change_task

logger = logging.getLogger(__name__)


def enqueue_content_revalidation(event: Mapping[str, str]) -> None:
    """Publish an idempotent cache event only after the database transaction commits."""

    if not settings.WEB_CONTENT_REVALIDATION_URL:
        logger.info(
            "Web content revalidation is disabled",
            extra={"event": "web_content_revalidation_disabled", "content_type": event["type"]},
        )
        return
    payload = dict(event)
    transaction.on_commit(partial(notify_web_content_change_task.delay, payload))


def enqueue_quran_content_change(
    *,
    action: str,
    edition: str,
    version: str,
) -> None:
    enqueue_content_revalidation(
        {
            "type": "quran.edition.changed",
            "action": action,
            "edition": edition,
            "version": version,
        }
    )


def enqueue_audio_content_change(
    *,
    action: str,
    recitation_id: object,
    reciter_id: object,
    version: str,
) -> None:
    enqueue_content_revalidation(
        {
            "type": "audio.recitation.changed",
            "action": action,
            "recitation_id": str(recitation_id),
            "reciter_id": str(reciter_id),
            "version": version,
        }
    )


def enqueue_reciter_content_change(*, action: str, reciter_id: object) -> None:
    enqueue_content_revalidation(
        {
            "type": "audio.reciter.changed",
            "action": action,
            "reciter_id": str(reciter_id),
        }
    )


def enqueue_dua_content_change(
    *,
    action: str,
    collection: str,
    version: str,
) -> None:
    enqueue_content_revalidation(
        {
            "type": "dua.collection.changed",
            "action": action,
            "collection": collection,
            "version": version,
        }
    )


def enqueue_salah_content_change(*, action: str, course: str, version: str) -> None:
    enqueue_content_revalidation(
        {
            "type": "salah.course.changed",
            "action": action,
            "course": course,
            "version": version,
        }
    )


def enqueue_tajweed_content_change(*, action: str, course: str, version: str) -> None:
    enqueue_content_revalidation(
        {
            "type": "tajweed.course.changed",
            "action": action,
            "course": course,
            "version": version,
        }
    )


def enqueue_names_content_change(*, action: str, collection: str, version: str) -> None:
    enqueue_content_revalidation(
        {
            "type": "names.collection.changed",
            "action": action,
            "collection": collection,
            "version": version,
        }
    )


def enqueue_course_change(*, action: str, course: str, version: str) -> None:
    """A thematic course: `activated` (published, shown again, rolled back) or `withdrawn`."""
    enqueue_content_revalidation(
        {
            "type": "courses.course.changed",
            "action": action,
            "course": course,
            "version": version,
        }
    )


def enqueue_quiz_change(*, action: str, quiz: str, version: str) -> None:
    """A quiz: `activated` (published, shown again, rolled back) or `withdrawn`."""
    enqueue_content_revalidation(
        {
            "type": "quizzes.quiz.changed",
            "action": action,
            "quiz": quiz,
            "version": version,
        }
    )


def enqueue_courses_catalog_change(*, action: str) -> None:
    """The catalog cards changed outside a course release: `updated` (a built-in course cover)."""
    enqueue_content_revalidation({"type": "courses.catalog.changed", "action": action})


def enqueue_social_profiles_change(*, action: str) -> None:
    enqueue_content_revalidation(
        {
            "type": "site.social_profiles.changed",
            "action": action,
        }
    )


def enqueue_announcements_change(*, action: str) -> None:
    enqueue_content_revalidation(
        {
            "type": "site.announcements.changed",
            "action": action,
        }
    )
