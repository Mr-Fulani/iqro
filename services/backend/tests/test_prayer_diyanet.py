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
from quran_backend.modules.prayer_times.regional_defaults import (
    COUNTRY_METHOD_CODES,
    FALLBACK_METHOD_CODE,
    timezone_countries,
)

FIXTURE = json.loads(
    (Path(__file__).parent / "fixtures/prayer_times/diyanet_2026.json").read_text()
)
REGIONAL_DEFAULTS_DOC = Path(__file__).parents[1] / "docs/prayer-regional-defaults.md"
PREVIOUS_MIGRATION = "0007_prayermethod_name_tr"
RELEASE_MIGRATION = "0008_release_diyanet"
PRAYERS = ("fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha")


def _minutes(value: str) -> int:
    hours, minutes = value.split(":")
    return int(hours) * 60 + int(minutes)


@pytest.fixture
def diyanet(db: None) -> PrayerMethodConfig:
    return PrayerMethodConfig.objects.select_related("release", "method").get(
        method__code="diyanet",
        release__version="2026.4",
    )


@pytest.mark.django_db
def test_catalog_lists_diyanet_with_names_in_four_languages(diyanet: PrayerMethodConfig) -> None:
    payload = APIClient().get(reverse("prayer_times:methods")).json()

    method = next(item for item in payload["methods"] if item["code"] == "diyanet")
    assert method["id"] == str(diyanet.id)
    assert method["name"] == {
        "ar": "رئاسة الشؤون الدينية التركية (ديانت)",
        "en": "Diyanet (Türkiye)",
        "ru": "Диянет (Турция)",
        "tr": "Diyanet İşleri Başkanlığı",  # noqa: RUF001
    }
    assert method["parameters"] == {
        "fajr_angle": "18.00",
        "isha": {
            "type": "angle",
            "angle": "17.00",
            "interval_minutes": None,
            "ramadan_interval_minutes": None,
            "twilight_portion": None,
        },
        "method_adjustments": {
            "fajr": 0,
            "sunrise": -7,
            "dhuhr": 5,
            "asr": 4,
            "maghrib": 7,
            "isha": 0,
        },
    }
    assert diyanet.checksum_sha256 == diyanet.calculate_checksum()
    assert all(item["name"]["tr"] for item in payload["methods"])


@pytest.mark.django_db
@pytest.mark.parametrize("city", FIXTURE["cities"], ids=lambda city: city["id"])
def test_diyanet_matches_the_other_engines_and_the_published_timetable(
    diyanet: PrayerMethodConfig,
    city: dict[str, Any],
    settings: Any,
) -> None:
    settings.QURAN_PRAYER_CALCULATE_RATE = "1000/minute"
    client = APIClient()
    for day in city["days"]:
        response = client.post(
            reverse("prayer_times:calculate"),
            {
                "date": day["date"],
                "timezone": FIXTURE["timezone"],
                "location": {
                    "latitude": f"{city['latitude']:.6f}",
                    "longitude": f"{city['longitude']:.6f}",
                },
                "method_config_id": str(diyanet.id),
                "method_checksum_sha256": diyanet.checksum_sha256,
                "asr_method": "standard",
            },
            format="json",
        )
        assert response.status_code == 200, response.content
        times = response.json()["times"]
        calculated = [times[prayer]["local"][11:16] for prayer in PRAYERS]
        assert calculated == day["calculated"], day["date"]
        for ours, published in zip(calculated, day["published"], strict=True):
            assert abs(_minutes(ours) - _minutes(published)) <= FIXTURE["tolerance_minutes"]


@pytest.mark.django_db
def test_catalog_publishes_the_default_method_of_each_country(
    diyanet: PrayerMethodConfig,
) -> None:
    payload = APIClient().get(reverse("prayer_times:methods")).json()

    defaults = payload["regional_defaults"]
    codes = {item["code"] for item in payload["methods"]}
    assert defaults["fallback"] == FALLBACK_METHOD_CODE == "muslim-world-league"
    assert defaults["countries"] == dict(sorted(COUNTRY_METHOD_CODES.items()))
    assert defaults["countries"]["TR"] == "diyanet"
    assert set(defaults["countries"].values()) <= codes
    assert FALLBACK_METHOD_CODE not in defaults["countries"].values()
    assert set(defaults["timezones"].values()) == set(defaults["countries"])
    # Names phones and browsers report, old ones included.
    for name, country in {
        "Europe/Istanbul": "TR",
        "Asia/Istanbul": "TR",
        "Asia/Riyadh": "SA",
        "Asia/Kuwait": "KW",
        "Asia/Kolkata": "IN",
        "Asia/Calcutta": "IN",
        "America/New_York": "US",
        "US/Eastern": "US",
        "Europe/London": "GB",
    }.items():
        assert defaults["timezones"][name] == country
    assert "Europe/Berlin" not in defaults["timezones"]


def test_every_country_default_has_a_documented_source() -> None:
    documented = {
        cells[1]: cells[2].strip("`")
        for cells in (
            [cell.strip() for cell in line.split("|")]
            for line in REGIONAL_DEFAULTS_DOC.read_text().splitlines()
            if line.startswith("| ")
        )
        if len(cells) >= 5 and len(cells[1]) == 2 and cells[1].isupper() and cells[4]
    }
    assert documented == COUNTRY_METHOD_CODES
    assert set(timezone_countries().values()) == set(COUNTRY_METHOD_CODES)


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
def test_release_2026_3_adds_diyanet_and_keeps_the_ids_clients_hold() -> None:
    executor = _migrate(PREVIOUS_MIGRATION)
    old_apps = executor.loader.project_state(_targets(executor, PREVIOUS_MIGRATION)).apps
    if not old_apps.get_model("prayer_times", "PrayerConfigRelease").objects.exists():
        # Earlier transactional tests flush the rows the data migrations seeded.
        for name, function in (
            ("0002_reference_release", "seed_reference_release"),
            ("0006_release_tzdb_2026e", "publish_release"),
            ("0007_prayermethod_name_tr", "fill_turkish_names"),
        ):
            module = importlib.import_module(
                f"quran_backend.modules.prayer_times.migrations.{name}"
            )
            getattr(module, function)(old_apps, None)
    held = {
        item.method.code: (str(item.id), item.checksum_sha256)
        for item in old_apps.get_model("prayer_times", "PrayerMethodConfig")
        .objects.filter(release__version="2026.2")
        .select_related("method")
    }
    assert len(held) == 9
    user = old_apps.get_model("accounts", "User").objects.create()
    profile = old_apps.get_model("prayer_times", "PrayerProfile").objects.create(
        user=user,
        method_config_id=held["dubai"][0],
        high_latitude_rule="middle_of_night",
        polar_resolution="unresolved",
        revision=3,
        client_updated_at=datetime(2026, 12, 5, 8, tzinfo=UTC),
    )

    _migrate(RELEASE_MIGRATION)

    release = PrayerConfigRelease.objects.get(
        status=PrayerConfigReleaseStatus.PUBLISHED,
        is_default=True,
    )
    assert (release.version, release.timezone_database_version) == ("2026.3", "2026.5")
    now_held = _held(release)
    assert now_held.pop("diyanet")
    assert now_held == held
    release.full_clean()
    assert release.manifest_checksum_sha256 == release.calculate_manifest_checksum()
    for configuration in release.method_configurations.all():
        assert configuration.checksum_sha256 == configuration.calculate_checksum()
    previous = PrayerConfigRelease.objects.get(version="2026.2")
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
    assert (str(unchanged.method_config_id), unchanged.revision) == (held["dubai"][0], 3)

    _migrate(PREVIOUS_MIGRATION)

    assert not PrayerConfigRelease.objects.filter(version="2026.3").exists()
    assert not PrayerMethodConfig.objects.filter(method__code="diyanet").exists()
    restored = PrayerConfigRelease.objects.get(version="2026.2")
    assert (restored.status, restored.is_default) == (PrayerConfigReleaseStatus.PUBLISHED, True)
    assert _held(restored) == held
    assert PrayerProfile.objects.get(pk=profile.pk).revision == 3
