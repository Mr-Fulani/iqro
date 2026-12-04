from __future__ import annotations

import base64
import json
import uuid
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from itertools import pairwise
from typing import Any
from unittest.mock import Mock

import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat
from django.test import override_settings
from django.urls import reverse
from django.utils import timezone
from rest_framework.test import APIClient

from quran_backend.modules.accounts.models import Device, DevicePlatform, User
from quran_backend.modules.prayer_times.models import PrayerMethodConfig, PrayerProfile
from quran_backend.modules.reminders.models import (
    ReminderOccasion,
    ReminderRule,
    ReminderType,
    WebPushSchedule,
    WebPushSubscription,
)
from quran_backend.modules.reminders.push import (
    claim_due_web_push_schedules,
    deliver_claimed_web_push_schedule,
    next_local_occurrence,
    occasion_instants,
)
from quran_backend.modules.reminders.selectors import REMINDER_FEATURES_HEADER

FEATURES = {"HTTP_X_IQRO_REMINDER_FEATURES": "occasion"}


def _client(user: User) -> APIClient:
    client = APIClient()
    client.force_authenticate(user=user)
    return client


def _occasion_payload(occasion: str, **overrides: Any) -> dict[str, Any]:
    payload: dict[str, Any] = {
        "id": str(uuid.uuid7()),
        "base_revision": 0,
        "client_updated_at": timezone.now().isoformat(),
        "reminder_type": "occasion",
        "schedule": {"kind": "occasion", "occasion": occasion},
    }
    payload.update(overrides)
    return payload


def _times(**values: str) -> dict[str, Any]:
    return {name: {"utc": value} for name, value in values.items()}


def test_header_name_matches_the_clients() -> None:
    assert REMINDER_FEATURES_HEADER == "X-IQRO-Reminder-Features"


@pytest.mark.django_db
def test_occasion_reminder_round_trips_for_clients_that_know_it() -> None:
    client = _client(User.objects.create_user())
    url = reverse("reminders:reminder-list")

    created = client.post(url, _occasion_payload("friday_salawat"), format="json", **FEATURES)
    snapshot = client.get(url, **FEATURES).json()

    assert created.status_code == 201, created.content
    assert created.json()["schedule"] == {"kind": "occasion", "occasion": "friday_salawat"}
    assert [item["schedule"] for item in snapshot["reminders"]] == [
        {"kind": "occasion", "occasion": "friday_salawat"}
    ]
    assert snapshot["count"] == 1


@pytest.mark.django_db
def test_older_clients_never_see_occasion_reminders() -> None:
    """An older app would read one as a daily reading reminder at 08:00."""

    client = _client(User.objects.create_user())
    url = reverse("reminders:reminder-list")
    client.post(url, _occasion_payload("friday_kahf"), format="json", **FEATURES)

    snapshot = client.get(url).json()
    pulled = client.get(reverse("reading:sync-pull"), {"cursor": 0}).json()
    resync = client.get(reverse("reading:sync-pull"), {"full_resync": "true"}).json()
    pulled_new = client.get(reverse("reading:sync-pull"), {"cursor": 0}, **FEATURES).json()
    resync_new = client.get(
        reverse("reading:sync-pull"), {"full_resync": "true"}, **FEATURES
    ).json()

    assert snapshot["reminders"] == []
    assert snapshot["count"] == 0
    assert [change["entity_type"] for change in pulled["changes"]] == []
    assert pulled["next_cursor"] == pulled_new["next_cursor"]
    assert resync["entities"] == []
    assert [change["entity"]["reminder_type"] for change in pulled_new["changes"]] == ["occasion"]
    assert [entity["reminder_type"] for entity in resync_new["entities"]] == ["occasion"]


@pytest.mark.django_db
@pytest.mark.parametrize(
    "overrides",
    [
        {"schedule": {"kind": "local_time", "local_time": "08:00:00"}},
        {"schedule": {"kind": "occasion", "occasion": "white_days"}},
        {"weekdays_mask": 16},
    ],
)
def test_occasion_reminder_shape_is_validated(overrides: dict[str, Any]) -> None:
    client = _client(User.objects.create_user())

    response = client.post(
        reverse("reminders:reminder-list"),
        _occasion_payload("friday_kahf", **overrides),
        format="json",
        **FEATURES,
    )

    assert response.status_code == 400


@pytest.mark.django_db
def test_other_reminders_cannot_carry_an_occasion_schedule() -> None:
    client = _client(User.objects.create_user())

    response = client.post(
        reverse("reminders:reminder-list"),
        _occasion_payload("friday_kahf", reminder_type="prayer"),
        format="json",
        **FEATURES,
    )

    assert response.status_code == 400


def test_friday_instants_follow_that_days_prayers() -> None:
    times = _times(
        fajr="2026-12-04T05:30:00Z",
        sunrise="2026-12-04T07:10:00Z",
        maghrib="2026-12-04T13:40:00Z",
    )

    assert occasion_instants(ReminderOccasion.FRIDAY_KAHF, times) == [
        datetime(2026, 12, 4, 8, 10, tzinfo=UTC)
    ]
    assert occasion_instants(ReminderOccasion.FRIDAY_LAST_HOUR, times) == [
        datetime(2026, 12, 4, 12, 40, tzinfo=UTC)
    ]
    salawat = occasion_instants(ReminderOccasion.FRIDAY_SALAWAT, times)
    assert salawat[0] == datetime(2026, 12, 4, 6, 30, tzinfo=UTC)
    assert salawat[-1] == datetime(2026, 12, 4, 13, 30, tzinfo=UTC)
    assert all(later - earlier == timedelta(hours=1) for earlier, later in pairwise(salawat))
    assert len(salawat) == 8


def _b64url(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).rstrip(b"=").decode("ascii")


def _web_subscription(user: User) -> WebPushSubscription:
    device = Device.objects.create(
        user=user,
        platform=DevicePlatform.WEB,
        installation_id_hash=uuid.uuid4().hex * 2,
    )
    PrayerProfile.objects.create(
        user=user,
        method_config=PrayerMethodConfig.objects.get(
            method__code="muslim-world-league",
            release__version="2026.3",
        ),
        asr_method="standard",
        high_latitude_rule="middle_of_night",
        polar_resolution="unresolved",
        timezone_mode="device_local",
        client_updated_at=timezone.now(),
    )
    return WebPushSubscription.objects.create(
        device=device,
        endpoint="https://push.example.test/subscriptions/secret-capability",
        p256dh=_b64url(
            ec.derive_private_key(1, ec.SECP256R1())
            .public_key()
            .public_bytes(Encoding.X962, PublicFormat.UncompressedPoint)
        ),
        auth=_b64url(b"a" * 16),
        timezone_name="Europe/Istanbul",
        locale="ru",
        prayer_latitude=Decimal("41.008200"),
        prayer_longitude=Decimal("28.978400"),
    )


@pytest.mark.django_db
@override_settings(
    WEB_PUSH_ENABLED=True,
    WEB_PUSH_VAPID_PUBLIC_KEY="public-test-key",
    WEB_PUSH_VAPID_PRIVATE_KEY="private-test-key",
    WEB_PUSH_VAPID_SUBJECT="mailto:test@example.com",
    WEB_PUSH_ALLOWED_ENDPOINT_HOST_SUFFIXES=["push.example.test"],
)
def test_occasion_web_push_waits_for_friday_and_names_the_occasion(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    user = User.objects.create_user()
    subscription = _web_subscription(user)
    rule = ReminderRule.objects.create(
        user=user,
        reminder_type=ReminderType.OCCASION,
        occasion=ReminderOccasion.FRIDAY_LAST_HOUR,
        client_updated_at=timezone.now(),
    )
    # Monday, 30 November 2026.
    after = datetime(2026, 11, 30, 9, 0, tzinfo=UTC)

    occurrence = next_local_occurrence(rule, subscription, after=after)

    assert occurrence is not None
    assert occurrence.astimezone(subscription_zone()).date() == date(2026, 12, 4)
    # An hour before Maghrib, which in Istanbul in December is near 16:40.
    local = occurrence.astimezone(subscription_zone())
    assert 15 <= local.hour <= 16

    WebPushSchedule.objects.create(
        subscription=subscription,
        reminder=rule,
        occurrence_at=occurrence,
        next_attempt_at=occurrence,
    )
    captured: dict[str, Any] = {}

    def fake_webpush(**kwargs: Any) -> Mock:
        captured.update(kwargs)
        return Mock(status_code=201)

    monkeypatch.setattr("quran_backend.modules.reminders.push.webpush", fake_webpush)
    claimed = claim_due_web_push_schedules(now=occurrence + timedelta(seconds=1))
    assert claimed, "the schedule was not claimed"
    # Delivery reads the clock itself: after the real 4 December 2026 the
    # occurrence would count as expired. The clock stands at that Friday.
    monkeypatch.setattr(
        "quran_backend.modules.reminders.push.timezone.now",
        lambda: occurrence + timedelta(seconds=1),
    )
    result = deliver_claimed_web_push_schedule(
        schedule_id=claimed[0].schedule_id,
        claim_token=claimed[0].claim_token,
    )

    assert result == "delivered", result
    payload = json.loads(captured["data"])
    assert payload["title"] == "Последний час пятницы"
    assert payload["url"] == "/ru/dua"


def subscription_zone() -> Any:
    from zoneinfo import ZoneInfo  # noqa: PLC0415

    return ZoneInfo("Europe/Istanbul")
