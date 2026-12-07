"""Release 2026.4: the ten methods of 2026.3, Kazakhstan (DUMK) and Russia (DUM RF).

A published release is immutable, so new methods need a new release. As in 0006
and 0008, the configurations move into it with their ids, and 2026.3 keeps copies
with the same checksums, so its manifest stays valid. The app, the site, profiles
and Web Push reminders keep the ids they hold.

Neither authority states its angles: both publish timetables, and the parameters
are the ones that reproduce those timetables (docs/prayer-regional-defaults.md).

Kazakhstan: Fajr 15°, Isha 15°, sunrise -4, Dhuhr, Asr and Maghrib +4 minutes,
and no earlier Fajr or later Isha than a quarter of the night (the twilight-angle
rule). The timetable of DUMK adds 3 minutes south of about 48° N and 5 minutes
north of it; one catalog method carries one set of minutes, so it is 4, and every
day of 2026 and 2027 in six cities stays within 2 minutes. DUMK counts Asr the
Hanafi way: the catalog says so beside the method (regional_defaults.asr_methods).

Russia: Fajr 18°, Isha 15°, sunrise -5, Dhuhr and Maghrib +5 minutes, and the
twilight-angle rule with Isha no later than 0.30 of the night
(regional_defaults.METHOD_ISHA_TWILIGHT_PORTIONS). Against the monthly tables DUM
RF publishes for Moscow it stays within 2 minutes, except Isha in May and July:
the tables move it between 0.25 and 0.30 of the night month by month, and 0.30 is
the value that is never earlier than the table (exact in June).
"""

from __future__ import annotations

import hashlib
import json
import uuid
from decimal import Decimal

from django.db import migrations
from django.utils import timezone

PREVIOUS_VERSION = "2026.3"
RELEASE_VERSION = "2026.4"
NAMESPACE = uuid.UUID("d6bf47f2-dd2b-5a82-9b0e-e3db5f147d89")
NOT_COPIED = {"id", "release", "created_at", "updated_at"}
HIGH_LATITUDE_RULE = "twilight_angle"

METHODS = (
    {
        "code": "kazakhstan",
        "fajr_angle": "15.00",
        "isha_angle": "15.00",
        "adjustments": {"fajr": 0, "sunrise": -4, "dhuhr": 4, "asr": 4, "maghrib": 4, "isha": 0},
        "name_ar": "الإدارة الدينية لمسلمي كازاخستان",
        "name_en": "DUMK (Kazakhstan)",
        "name_ru": "ДУМК (Казахстан)",
        "name_tr": "Kazakistan Müslümanları Dinî İdaresi",  # noqa: RUF001
        "description_ar": "طريقة الإدارة الدينية لمسلمي كازاخستان، وفق جدول المواقيت الذي تنشره.",
        "description_en": (
            "The method of the Spiritual Administration of Muslims of Kazakhstan, "
            "fitted to the timetable it publishes."
        ),
        "description_ru": (
            "Метод Духовного управления мусульман Казахстана — по расписанию, "
            "которое оно публикует."
        ),
        "authority_name": "Қазақстан мұсылмандары діни басқармасы",
        "authority_url": "https://namaz.muftyat.kz/",
        "source_name": "DUMK prayer timetable for 2026",
        "source_url": "https://api.muftyat.kz/prayer-times/2026/51.133333/71.433333",
        "source_version": "2026",
        # Of the Astana timetable as read on 2026-12-07.
        "source_checksum": "f0eed9f7ba80250aef9e9128ea5e3983af90e8db846dfb9591605daf8171fc39",
    },
    {
        "code": "russia",
        "fajr_angle": "18.00",
        "isha_angle": "15.00",
        "adjustments": {"fajr": 0, "sunrise": -5, "dhuhr": 5, "asr": 0, "maghrib": 5, "isha": 0},
        "name_ar": "الإدارة الدينية لمسلمي روسيا الاتحادية",
        "name_en": "DUM RF (Russia)",
        "name_ru": "ДУМ РФ (Россия)",
        "name_tr": "Rusya Federasyonu Müslümanları Dinî İdaresi",  # noqa: RUF001
        "description_ar": (
            "طريقة الإدارة الدينية لمسلمي روسيا الاتحادية، وفق جداول المواقيت التي تنشرها لموسكو."
        ),
        "description_en": (
            "The method of the Spiritual Administration of Muslims of the Russian "
            "Federation, fitted to the timetables it publishes for Moscow."
        ),
        "description_ru": (
            "Метод Духовного управления мусульман Российской Федерации — по таблицам, "
            "которые оно публикует для Москвы."
        ),
        "authority_name": "Духовное управление мусульман Российской Федерации",
        "authority_url": "https://dumrf.ru/",
        "source_name": "DUM RF monthly prayer timetables for Moscow, 2026",
        "source_url": "https://dumrf.ru/img/namaz/12.jpg",
        "source_version": "2026",
        # Of the December 2026 table as read on 2026-12-07.
        "source_checksum": "4e3c00c027e3e6025906f1c6e19998b037123dc58027ce3a76ce2bc68108c2dd",
    },
)


def _identifier(kind: str, value: str) -> uuid.UUID:
    return uuid.uuid5(NAMESPACE, f"{kind}:{value}")


def _checksum(payload: dict[str, object]) -> str:
    serialized = json.dumps(
        payload,
        ensure_ascii=True,
        separators=(",", ":"),
        sort_keys=True,
    ).encode()
    return hashlib.sha256(serialized).hexdigest()


def _manifest_checksum(release, configurations) -> str:
    return _checksum(
        {
            "algorithm": release.algorithm,
            "algorithm_version": release.algorithm_version,
            "configuration_schema_version": release.configuration_schema_version,
            "methods": [
                {
                    "checksum_sha256": configuration.checksum_sha256,
                    "code": configuration.method.code,
                }
                for configuration in configurations
            ],
            "timezone_database_version": release.timezone_database_version,
            "version": release.version,
        }
    )


def _configuration_checksum(method: dict, schema_version: int) -> str:
    return _checksum(
        {
            "adjustments": method["adjustments"],
            "default_high_latitude_rule": HIGH_LATITUDE_RULE,
            "default_polar_resolution": "unresolved",
            "fajr_angle": method["fajr_angle"],
            "isha_angle": method["isha_angle"],
            "isha_interval_minutes": None,
            "method": method["code"],
            "ramadan_isha_interval_minutes": None,
            "schema_version": schema_version,
            "source": {
                "checksum_sha256": method["source_checksum"],
                "name": method["source_name"],
                "url": method["source_url"],
                "version": method["source_version"],
            },
            "supported_high_latitude_rules": [
                "middle_of_night",
                "seventh_of_night",
                "twilight_angle",
            ],
            "supported_polar_resolutions": ["aqrab_balad", "aqrab_yaum", "unresolved"],
        }
    )


def _configurations(config_model, release) -> list:
    return list(
        config_model.objects.filter(release=release)
        .select_related("method")
        .order_by("method__code", "id")
    )


def publish_release(apps, _schema_editor) -> None:
    method_model = apps.get_model("prayer_times", "PrayerMethod")
    release_model = apps.get_model("prayer_times", "PrayerConfigRelease")
    config_model = apps.get_model("prayer_times", "PrayerMethodConfig")

    previous = release_model.objects.filter(version=PREVIOUS_VERSION).first()
    if previous is None:
        # No reference data to extend, as in a flushed test database.
        return
    if previous.status != "published" or not previous.is_default:
        msg = f"Release {PREVIOUS_VERSION} must be the published default."
        raise RuntimeError(msg)
    release = release_model.objects.create(
        id=_identifier("release", RELEASE_VERSION),
        version=RELEASE_VERSION,
        configuration_schema_version=previous.configuration_schema_version,
        algorithm=previous.algorithm,
        algorithm_version=previous.algorithm_version,
        timezone_database_version=previous.timezone_database_version,
        release_notes=(
            f"The methods of {PREVIOUS_VERSION} with the same ids, Kazakhstan (DUMK) and "
            "Russia (DUM RF): both fitted to the timetables the authorities publish."
        ),
    )
    fields = [
        field.attname
        for field in config_model._meta.concrete_fields
        if field.name not in NOT_COPIED
    ]
    now = timezone.now()
    for configuration in _configurations(config_model, previous):
        config_model.objects.filter(pk=configuration.pk).update(release=release, updated_at=now)
        config_model.objects.create(
            # Not "config": Diyanet's own configuration already holds that id of 2026.3.
            id=_identifier("config-copy", f"{PREVIOUS_VERSION}:{configuration.method.code}"),
            release=previous,
            **{field: getattr(configuration, field) for field in fields},
        )
    if _manifest_checksum(previous, _configurations(config_model, previous)) != (
        previous.manifest_checksum_sha256
    ):
        msg = f"The copies changed the manifest of {PREVIOUS_VERSION}."
        raise RuntimeError(msg)

    for item in METHODS:
        method = method_model.objects.create(
            id=_identifier("method", item["code"]),
            code=item["code"],
            **{
                field: item[field]
                for field in (
                    "name_ar",
                    "name_en",
                    "name_ru",
                    "name_tr",
                    "description_ar",
                    "description_en",
                    "description_ru",
                    "authority_name",
                    "authority_url",
                )
            },
        )
        config_model.objects.create(
            id=_identifier("config", f"{RELEASE_VERSION}:{item['code']}"),
            release=release,
            method=method,
            fajr_angle=Decimal(item["fajr_angle"]),
            isha_angle=Decimal(item["isha_angle"]),
            isha_interval_minutes=None,
            ramadan_isha_interval_minutes=None,
            **{
                f"{prayer}_adjustment_minutes": minutes
                for prayer, minutes in item["adjustments"].items()
            },
            supports_middle_of_night=True,
            supports_seventh_of_night=True,
            supports_twilight_angle=True,
            default_high_latitude_rule=HIGH_LATITUDE_RULE,
            supports_polar_unresolved=True,
            supports_polar_aqrab_balad=True,
            supports_polar_aqrab_yaum=True,
            default_polar_resolution="unresolved",
            source_name=item["source_name"],
            source_url=item["source_url"],
            source_version=item["source_version"],
            source_checksum_sha256=item["source_checksum"],
            checksum_sha256=_configuration_checksum(item, release.configuration_schema_version),
        )
    # The previous default goes first: only one published release may be the default.
    release_model.objects.filter(pk=previous.pk).update(is_default=False, updated_at=now)
    release_model.objects.filter(pk=release.pk).update(
        status="published",
        is_default=True,
        manifest_checksum_sha256=_manifest_checksum(
            release, _configurations(config_model, release)
        ),
        published_at=now,
        updated_at=now,
    )


def restore_previous_release(apps, _schema_editor) -> None:
    method_model = apps.get_model("prayer_times", "PrayerMethod")
    release_model = apps.get_model("prayer_times", "PrayerConfigRelease")
    config_model = apps.get_model("prayer_times", "PrayerMethodConfig")
    profile_model = apps.get_model("prayer_times", "PrayerProfile")
    database = config_model.objects.db

    release = release_model.objects.filter(version=RELEASE_VERSION).first()
    if release is None:
        return
    previous = release_model.objects.get(version=PREVIOUS_VERSION)
    now = timezone.now()
    # Rows go without the deletion collector, as in 0008. The database still refuses
    # to delete a configuration that a profile uses.
    codes = [item["code"] for item in METHODS]
    added = config_model.objects.filter(release=release, method__code__in=codes)
    if profile_model.objects.filter(method_config_id__in=added.values("pk")).exists():
        msg = "Profiles use the new methods: the release cannot be taken back."
        raise RuntimeError(msg)
    added._raw_delete(database)
    method_model.objects.filter(code__in=codes)._raw_delete(database)
    for configuration in _configurations(config_model, release):
        # Nothing refers to the copy: clients only ever saw the moved id.
        config_model.objects.filter(
            release=previous, method_id=configuration.method_id
        )._raw_delete(database)
        config_model.objects.filter(pk=configuration.pk).update(release=previous, updated_at=now)
    release_model.objects.filter(pk=release.pk).update(is_default=False, updated_at=now)
    release_model.objects.filter(pk=previous.pk).update(is_default=True, updated_at=now)
    release_model.objects.filter(pk=release.pk).delete()


class Migration(migrations.Migration):
    dependencies = [("prayer_times", "0008_release_diyanet")]

    operations = [migrations.RunPython(publish_release, restore_previous_release)]
