"""Release 2026.3: the nine methods of 2026.2 and Diyanet (Türkiye).

A published release is immutable, so a new method needs a new release. As in
0006, the nine configurations move into it with their ids, and 2026.2 keeps
copies with the same checksums, so its manifest stays valid. The app, the site,
profiles and Web Push reminders keep the ids they hold.

Diyanet is the `Turkey` preset of the same pinned Adhan JS 4.4.4 file the other
methods come from: Fajr 18°, Isha 17°, sunrise -7, Dhuhr +5, Asr +4 and Maghrib
+7 minutes. Against the 2026 timetable Diyanet publishes for Istanbul, Ankara and
Erzurum it stays within 2 minutes on every day (docs/prayer-regional-defaults.md).
"""

from __future__ import annotations

import hashlib
import json
import uuid
from decimal import Decimal

from django.db import migrations
from django.utils import timezone

PREVIOUS_VERSION = "2026.2"
RELEASE_VERSION = "2026.3"
NAMESPACE = uuid.UUID("d6bf47f2-dd2b-5a82-9b0e-e3db5f147d89")
NOT_COPIED = {"id", "release", "created_at", "updated_at"}

METHOD_CODE = "diyanet"
FAJR_ANGLE = "18.00"
ISHA_ANGLE = "17.00"
ADJUSTMENTS = {"fajr": 0, "sunrise": -7, "dhuhr": 5, "asr": 4, "maghrib": 7, "isha": 0}
SOURCE_NAME = "Batoul Apps Adhan JS calculation preset"
SOURCE_URL = "https://unpkg.com/adhan@4.4.4/lib/esm/CalculationMethod.js"
SOURCE_VERSION = "4.4.4"
SOURCE_CHECKSUM = "b6da8fa129d7474c8c558a9de2254c08a86b9bb2c0edaee183a8fa6be5edcdbc"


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


def _configuration_checksum(schema_version: int) -> str:
    return _checksum(
        {
            "adjustments": ADJUSTMENTS,
            "default_high_latitude_rule": "middle_of_night",
            "default_polar_resolution": "unresolved",
            "fajr_angle": FAJR_ANGLE,
            "isha_angle": ISHA_ANGLE,
            "isha_interval_minutes": None,
            "method": METHOD_CODE,
            "ramadan_isha_interval_minutes": None,
            "schema_version": schema_version,
            "source": {
                "checksum_sha256": SOURCE_CHECKSUM,
                "name": SOURCE_NAME,
                "url": SOURCE_URL,
                "version": SOURCE_VERSION,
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
            f"The methods of {PREVIOUS_VERSION} with the same ids, and Diyanet (Türkiye): "
            "the Turkey preset of Adhan JS 4.4.4, checked against the timetable Diyanet "
            "publishes for 2026."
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
            id=_identifier("config", f"{PREVIOUS_VERSION}:{configuration.method.code}"),
            release=previous,
            **{field: getattr(configuration, field) for field in fields},
        )
    if _manifest_checksum(previous, _configurations(config_model, previous)) != (
        previous.manifest_checksum_sha256
    ):
        msg = f"The copies changed the manifest of {PREVIOUS_VERSION}."
        raise RuntimeError(msg)

    method = method_model.objects.create(
        id=_identifier("method", METHOD_CODE),
        code=METHOD_CODE,
        name_ar="رئاسة الشؤون الدينية التركية (ديانت)",
        name_en="Diyanet (Türkiye)",
        name_ru="Диянет (Турция)",
        name_tr="Diyanet İşleri Başkanlığı",  # noqa: RUF001
        description_ar="طريقة رئاسة الشؤون الدينية في تركيا، من إعدادات مكتبة Adhan JS.",
        description_en=(
            "The method of the Presidency of Religious Affairs of Türkiye, "
            "as the Adhan JS Turkey preset."
        ),
        description_ru=(
            "Метод Управления по делам религии Турции — пресет Turkey из документации Adhan JS."
        ),
        authority_name="Diyanet İşleri Başkanlığı",  # noqa: RUF001
        authority_url="https://namazvakitleri.diyanet.gov.tr/",
    )
    config_model.objects.create(
        id=_identifier("config", f"{RELEASE_VERSION}:{METHOD_CODE}"),
        release=release,
        method=method,
        fajr_angle=Decimal(FAJR_ANGLE),
        isha_angle=Decimal(ISHA_ANGLE),
        isha_interval_minutes=None,
        ramadan_isha_interval_minutes=None,
        **{f"{prayer}_adjustment_minutes": minutes for prayer, minutes in ADJUSTMENTS.items()},
        supports_middle_of_night=True,
        supports_seventh_of_night=True,
        supports_twilight_angle=True,
        default_high_latitude_rule="middle_of_night",
        supports_polar_unresolved=True,
        supports_polar_aqrab_balad=True,
        supports_polar_aqrab_yaum=True,
        default_polar_resolution="unresolved",
        source_name=SOURCE_NAME,
        source_url=SOURCE_URL,
        source_version=SOURCE_VERSION,
        source_checksum_sha256=SOURCE_CHECKSUM,
        checksum_sha256=_configuration_checksum(release.configuration_schema_version),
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
    # Rows go without the deletion collector: after 0007 changed the method model it
    # compares models of two migration states and refuses the query. The database
    # still refuses to delete a configuration that a profile uses.
    diyanet = config_model.objects.filter(release=release, method__code=METHOD_CODE)
    if profile_model.objects.filter(method_config_id__in=diyanet.values("pk")).exists():
        msg = "Profiles use Diyanet: the release cannot be taken back."
        raise RuntimeError(msg)
    diyanet._raw_delete(database)
    method_model.objects.filter(code=METHOD_CODE)._raw_delete(database)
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
    dependencies = [("prayer_times", "0007_prayermethod_name_tr")]

    operations = [migrations.RunPython(publish_release, restore_previous_release)]
