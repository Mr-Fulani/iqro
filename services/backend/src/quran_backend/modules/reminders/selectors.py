from __future__ import annotations

import uuid

from django.db.models import QuerySet
from rest_framework.request import Request

from quran_backend.modules.accounts.models import User
from quran_backend.modules.reminders.exceptions import ReminderNotFoundError
from quran_backend.modules.reminders.models import OCCASION_FEATURE, ReminderRule, ReminderType

# A client lists the reminder kinds it understands; see OCCASION_FEATURE.
REMINDER_FEATURES_HEADER = "X-IQRO-Reminder-Features"


def accepts_occasions(request: Request) -> bool:
    features = request.headers.get(REMINDER_FEATURES_HEADER, "")
    return OCCASION_FEATURE in {item.strip() for item in features.split(",")}


def visible_reminders(
    queryset: QuerySet[ReminderRule],
    *,
    include_occasions: bool,
) -> QuerySet[ReminderRule]:
    return queryset if include_occasions else queryset.exclude(reminder_type=ReminderType.OCCASION)


def reminder_queryset(*, for_update: bool = False) -> QuerySet[ReminderRule]:
    queryset = ReminderRule.objects.select_related(
        "device",
        "start_ayah__surah",
        "end_ayah__surah",
    )
    # Lock only ReminderRule. Nullable select_related joins otherwise make
    # PostgreSQL reject FOR UPDATE against the nullable side of an outer join.
    return queryset.select_for_update(of=("self",)) if for_update else queryset


def list_reminders(user: User) -> QuerySet[ReminderRule]:
    """Return the bounded authoritative set, including tombstones."""

    return reminder_queryset().filter(user=user).order_by("created_at", "id")


def get_reminder(user: User, reminder_id: uuid.UUID) -> ReminderRule:
    reminder = reminder_queryset().filter(user=user, id=reminder_id).first()
    if reminder is None:
        raise ReminderNotFoundError
    return reminder
