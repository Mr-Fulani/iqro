from __future__ import annotations

import importlib
import json
from collections.abc import Iterator
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

import pytest
from django.db import connection
from django.db.migrations.executor import MigrationExecutor
from django.urls import reverse
from rest_framework.test import APIClient

from quran_backend.modules.prayer_times.models import (
    PrayerConfigRelease,
    PrayerConfigReleaseStatus,
    PrayerMethodConfig,
    PrayerProfile,
)
from quran_backend.modules.prayer_times.regional_defaults import METHOD_ASR_METHODS

FIXTURES = Path(__file__).parent / "fixtures/prayer_times"
DUMK = json.loads((FIXTURES / "dumk_2026.json").read_text())
DUMRF = json.loads((FIXTURES / "dumrf_2026.json").read_text())
PREVIOUS_MIGRATION = "0008_release_diyanet"
RELEASE_MIGRATION = "0009_release_kazakhstan_russia"
PRAYERS = ("fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha")
CASES = [
    pytest.param(fixture, city, id=city["id"])
    for fixture in (DUMK, DUMRF)
    for city in fixture["cities"]
]


def _minutes(value: str) -> int:
    hours, minutes = value.split(":")
    return int(hours) * 60 + int(minutes)


def _configuration(code: str) -> PrayerMethodConfig:
    return PrayerMethodConfig.objects.select_related("release", "method").get(
        method__code=code,
        release__version="2026.4",
    )


@pytest.mark.django_db
def test_catalog_lists_kazakhstan_and_russia_with_names_in_four_languages() -> None:
    payload = APIClient().get(reverse("prayer_times:methods")).json()

    methods = {item["code"]: item for item in payload["methods"]}
    assert methods["kazakhstan"]["name"] == {
        "ar": "الإدارة الدينية لمسلمي كازاخستان",
        "en": "DUMK (Kazakhstan)",
        "ru": "ДУМК (Казахстан)",
        "tr": "Kazakistan Müslümanları Dinî İdaresi",  # noqa: RUF001
    }
    assert methods["russia"]["name"] == {
        "ar": "الإدارة الدينية لمسلمي روسيا الاتحادية",
        "en": "DUM RF (Russia)",
        "ru": "ДУМ РФ (Россия)",
        "tr": "Rusya Federasyonu Müslümanları Dinî İdaresi",  # noqa: RUF001
    }
    for fixture in (DUMK, DUMRF):
        expected = fixture["method"]
        method = methods[expected["code"]]
        configuration = _configuration(expected["code"])
        assert method["id"] == str(configuration.id)
        assert method["parameters"] == {
            "fajr_angle": f"{expected['fajr_angle']:.2f}",
            "isha": {
                "type": "angle",
                "angle": f"{expected['isha_angle']:.2f}",
                "interval_minutes": None,
                "ramadan_interval_minutes": None,
                "twilight_portion": (
                    f"{expected['isha_twilight_portion']:.2f}"
                    if "isha_twilight_portion" in expected
                    else None
                ),
            },
            "method_adjustments": {
                prayer: expected["adjustments"].get(prayer, 0) for prayer in PRAYERS
            },
        }
        # Without it Fajr and Isha of a northern summer sit at the middle of the night.
        assert method["high_latitude_rules"]["default"] == fixture["high_latitude_rule"]
        assert configuration.checksum_sha256 == configuration.calculate_checksum()


@pytest.mark.django_db
@pytest.mark.parametrize(("fixture", "city"), CASES)
def test_method_matches_the_other_engines_and_the_published_timetable(
    fixture: dict[str, Any],
    city: dict[str, Any],
    settings: Any,
) -> None:
    settings.QURAN_PRAYER_CALCULATE_RATE = "1000/minute"
    configuration = _configuration(fixture["method"]["code"])
    client = APIClient()
    for day in city["days"]:
        response = client.post(
            reverse("prayer_times:calculate"),
            {
                "date": day["date"],
                "timezone": fixture["timezone"],
                "location": {
                    "latitude": f"{city['latitude']:.6f}",
                    "longitude": f"{city['longitude']:.6f}",
                },
                "method_config_id": str(configuration.id),
                "method_checksum_sha256": configuration.checksum_sha256,
                "asr_method": fixture["asr_method"],
            },
            format="json",
        )
        assert response.status_code == 200, response.content
        body = response.json()
        # The rule of the method applies when the request names none.
        assert body["high_latitude_rule"] == fixture["high_latitude_rule"]
        calculated = [body["times"][prayer]["local"][11:16] for prayer in PRAYERS]
        assert calculated == day["calculated"], day["date"]
        for prayer, ours, published in zip(PRAYERS, calculated, day["published"], strict=True):
            tolerance = fixture["tolerance_minutes"]
            if prayer == "isha":
                tolerance = day.get("isha_tolerance_minutes", tolerance)
            assert abs(_minutes(ours) - _minutes(published)) <= tolerance, (day["date"], prayer)


def test_only_the_summer_isha_of_moscow_leaves_the_tolerance_and_is_never_early() -> None:
    days = DUMRF["cities"][0]["days"]
    loose = [day["date"] for day in days if "isha_tolerance_minutes" in day]
    assert loose
    assert all("2026-04-30" <= date <= "2026-08-01" for date in loose)
    # 0.30 of the night: exact in June, later than the table at the edges of the
    # season, and never earlier than it by more than the usual tolerance.
    for day in days:
        late = _minutes(day["calculated"][5]) - _minutes(day["published"][5])
        assert late >= -DUMRF["tolerance_minutes"], day["date"]
        if "2026-06-01" <= day["date"] <= "2026-06-30":
            assert abs(late) <= 1, day["date"]
    assert not any("isha_tolerance_minutes" in day for c in DUMK["cities"] for day in c["days"])


@pytest.mark.django_db
def test_catalog_makes_them_the_default_of_their_countries() -> None:
    defaults = APIClient().get(reverse("prayer_times:methods")).json()["regional_defaults"]

    assert defaults["countries"]["KZ"] == "kazakhstan"
    assert defaults["countries"]["RU"] == "russia"
    # DUMK counts Asr the Hanafi way; the method brings it along.
    assert defaults["asr_methods"] == METHOD_ASR_METHODS == {"kazakhstan": "hanafi"}
    for name, country in {
        "Asia/Almaty": "KZ",
        "Asia/Qyzylorda": "KZ",
        "Asia/Aqtau": "KZ",
        "Europe/Moscow": "RU",
        "Europe/Kaliningrad": "RU",
        "Asia/Yekaterinburg": "RU",
        "Asia/Vladivostok": "RU",
        "W-SU": "RU",
    }.items():
        assert defaults["timezones"][name] == country


def _targets(executor: MigrationExecutor, migration: str) -> list[tuple[str, str]]:
    return [
        *((app, name) for app, name in executor.loader.graph.leaf_nodes() if app != "prayer_times"),
        ("prayer_times", migration),
    ]


def _migrate(migration: str) -> MigrationExecutor:
    executor = MigrationExecutor(connection)
    executor.migrate(_targets(executor, migration))
    return MigrationExecutor(connection)


def _held(release: PrayerConfigRelease) -> dict[str, tuple[str, str]]:
    return {
        item.method.code: (str(item.id), item.checksum_sha256)
        for item in release.method_configurations.select_related("method")
    }


@pytest.fixture
def back_to_latest() -> Iterator[None]:
    yield
    # Later transactional tests expect every app at its latest migration.
    executor = MigrationExecutor(connection)
    executor.migrate(executor.loader.graph.leaf_nodes())


@pytest.mark.django_db(transaction=True)
@pytest.mark.usefixtures("back_to_latest")
def test_release_2026_4_adds_both_methods_and_keeps_the_ids_clients_hold() -> None:
    executor = _migrate(PREVIOUS_MIGRATION)
    old_apps = executor.loader.project_state(_targets(executor, PREVIOUS_MIGRATION)).apps
    if not old_apps.get_model("prayer_times", "PrayerConfigRelease").objects.exists():
        # Earlier transactional tests flush the rows the data migrations seeded.
        for name, function in (
            ("0002_reference_release", "seed_reference_release"),
            ("0006_release_tzdb_2026e", "publish_release"),
            ("0007_prayermethod_name_tr", "fill_turkish_names"),
            ("0008_release_diyanet", "publish_release"),
        ):
            module = importlib.import_module(
                f"quran_backend.modules.prayer_times.migrations.{name}"
            )
            getattr(module, function)(old_apps, None)
    held = {
        item.method.code: (str(item.id), item.checksum_sha256)
        for item in old_apps.get_model("prayer_times", "PrayerMethodConfig")
        .objects.filter(release__version="2026.3")
        .select_related("method")
    }
    assert len(held) == 10
    user = old_apps.get_model("accounts", "User").objects.create()
    profile = old_apps.get_model("prayer_times", "PrayerProfile").objects.create(
        user=user,
        method_config_id=held["diyanet"][0],
        high_latitude_rule="middle_of_night",
        polar_resolution="unresolved",
        revision=3,
        client_updated_at=datetime(2026, 12, 7, 8, tzinfo=UTC),
    )

    _migrate(RELEASE_MIGRATION)

    release = PrayerConfigRelease.objects.get(
        status=PrayerConfigReleaseStatus.PUBLISHED,
        is_default=True,
    )
    assert (release.version, release.timezone_database_version) == ("2026.4", "2026.5")
    now_held = _held(release)
    assert now_held.pop("kazakhstan")
    assert now_held.pop("russia")
    assert now_held == held
    release.full_clean()
    assert release.manifest_checksum_sha256 == release.calculate_manifest_checksum()
    for configuration in release.method_configurations.all():
        assert configuration.checksum_sha256 == configuration.calculate_checksum()
    previous = PrayerConfigRelease.objects.get(version="2026.3")
    assert (previous.status, previous.is_default) == (PrayerConfigReleaseStatus.PUBLISHED, False)
    copies = _held(previous)
    assert {code: checksum for code, (_, checksum) in copies.items()} == {
        code: checksum for code, (_, checksum) in held.items()
    }
    assert not {item_id for item_id, _ in copies.values()} & {
        item_id for item_id, _ in held.values()
    }
    previous.full_clean()
    unchanged = PrayerProfile.objects.get(pk=profile.pk)
    assert (str(unchanged.method_config_id), unchanged.revision) == (held["diyanet"][0], 3)

    _migrate(PREVIOUS_MIGRATION)

    assert not PrayerConfigRelease.objects.filter(version="2026.4").exists()
    assert not PrayerMethodConfig.objects.filter(method__code__in=("kazakhstan", "russia")).exists()
    restored = PrayerConfigRelease.objects.get(version="2026.3")
    assert (restored.status, restored.is_default) == (PrayerConfigReleaseStatus.PUBLISHED, True)
    assert _held(restored) == held
    assert PrayerProfile.objects.get(pk=profile.pk).revision == 3
