from __future__ import annotations

import json
import uuid
from datetime import datetime, timedelta
from typing import Any

import pytest
from django.core.cache import cache
from django.core.exceptions import ImproperlyConfigured
from django.db import connection
from django.test import override_settings
from django.test.utils import CaptureQueriesContext
from django.urls import reverse
from django.utils import timezone
from rest_framework.exceptions import ValidationError
from rest_framework.test import APIClient

from quran_backend.modules.accounts.merge import merge_guest_into_account
from quran_backend.modules.accounts.models import (
    AuthIdentity,
    IdentityProvider,
    User,
    UserStatus,
)
from quran_backend.modules.audio.models import (
    AudioCodec,
    AudioContentType,
    AudioPlaybackPosition,
    AudioRendition,
    AudioRenditionQuality,
    AudioTimingVersion,
    AudioTrack,
    AudioTrackScope,
    AyahAudioSegment,
    RecitationEdition,
    RecitationPublicationStatus,
    Reciter,
)
from quran_backend.modules.audio.variant_resolver import (
    AudioAyahNotAvailableError,
    AudioVariantDelivery,
    AudioVariantResolver,
    AudioVariantRoleNotSupportedError,
    AudioVariantTimingMode,
)
from quran_backend.modules.memorization.services import set_memorization_plan
from quran_backend.modules.quran.models import (
    Ayah,
    PublicationStatus,
    QuranEdition,
    QuranEditionVersion,
    RevelationType,
    Surah,
)
from quran_backend.settings.base import validate_https_base_url


@pytest.mark.parametrize(
    "value",
    [
        "http://cdn.example.test/audio",
        "https://",
        "https://user:secret@cdn.example.test/audio",
        "https://cdn.example.test/audio?token=secret",
        "https://cdn.example.test/audio#fragment",
    ],
)
def test_production_audio_base_url_requires_a_clean_https_origin(value: str) -> None:
    with pytest.raises(ImproperlyConfigured):
        validate_https_base_url("PUBLIC_AUDIO_BASE_URL", value)

    assert (
        validate_https_base_url(
            "PUBLIC_AUDIO_BASE_URL",
            "https://cdn.example.test/quran-audio/",
        )
        == "https://cdn.example.test/quran-audio/"
    )


@pytest.fixture
def published_audio_dataset(quran_dataset: dict[str, Any]) -> dict[str, Any]:
    reciter = Reciter.objects.create(
        code="test-reciter",
        name_ar="قارئ الاختبار",
        name_en="Test Reciter",
        name_ru="Тестовый чтец",
        name_tr="Test Okuyucu",
        biography_ar="سيرة تجريبية",
        biography_en="Synthetic biography.",
        biography_ru="Тестовая биография.",
        biography_tr="Test biyografisi.",
        country_code="SA",
        portrait_object_key="audio/reciters/test-reciter.webp",
    )
    recitation = _create_recitation(
        reciter,
        quran_dataset["version"],
        code="test-recitation",
        version="1.0.0",
    )
    timing_version = AudioTimingVersion.objects.create(
        recitation_edition=recitation,
        version="1.0.0",
        source_name="Verified synthetic timings",
        source_version="2026-08-09",
        source_checksum_sha256="e" * 64,
        verified_at=timezone.now(),
    )
    track = _create_track(recitation, timing_version=timing_version)
    standard_rendition = track.renditions.get()
    economy_rendition = AudioRendition.objects.create(
        track=track,
        quality=AudioRenditionQuality.ECONOMY,
        codec=AudioCodec.OPUS,
        content_type=AudioContentType.OGG,
        bitrate_kbps=48,
        size_bytes=72_000,
        checksum_sha256="a" * 64,
        object_key="audio/test-recitation/1.0.0/surah-001-economy.opus",
        origin_etag=f'"origin-{"a" * 64}"',
        etag=f'"{"a" * 64}"',
        cdn_contract_verified_at=timezone.now(),
    )
    high_rendition = AudioRendition.objects.create(
        track=track,
        quality=AudioRenditionQuality.HIGH,
        codec=AudioCodec.MP3,
        content_type=AudioContentType.MPEG,
        bitrate_kbps=256,
        size_bytes=384_000,
        checksum_sha256="f" * 64,
        object_key="audio/test-recitation/1.0.0/surah-001-high.mp3",
        origin_etag=f'"origin-{"f" * 64}"',
        etag=f'"{"f" * 64}"',
        cdn_contract_verified_at=timezone.now(),
    )
    _complete_surah_catalog(recitation)
    first_segment = AyahAudioSegment.objects.create(
        track=track,
        ayah=quran_dataset["first_ayah"],
        start_ms=0,
        end_ms=5_000,
    )
    second_segment = AyahAudioSegment.objects.create(
        track=track,
        ayah=quran_dataset["second_ayah"],
        start_ms=5_000,
        end_ms=10_000,
    )
    _publish(recitation)
    return {
        "reciter": reciter,
        "recitation": recitation,
        "timing_version": timing_version,
        "track": track,
        "rendition": standard_rendition,
        "economy_rendition": economy_rendition,
        "high_rendition": high_rendition,
        "first_segment": first_segment,
        "second_segment": second_segment,
    }


def _create_recitation(
    reciter: Reciter,
    quran_version: QuranEditionVersion,
    *,
    code: str,
    version: str,
) -> RecitationEdition:
    return RecitationEdition.objects.create(
        code=code,
        version=version,
        reciter=reciter,
        quran_edition_version=quran_version,
        source_name="Approved synthetic audio source",
        source_url="https://example.test/sources/audio",
        source_version="2026-08-09",
        source_checksum_sha256="c" * 64,
        rights_holder="Test rights holder",
        license_name="Test worldwide distribution licence",
        license_url="https://example.test/licenses/audio",
        license_spdx_id="CC0-1.0",
        license_attribution="Synthetic test audio.",
    )


def _create_track(
    recitation: RecitationEdition,
    *,
    timing_version: AudioTimingVersion | None = None,
    object_key: str = "audio/test-recitation/1.0.0/surah-001.mp3",
) -> AudioTrack:
    track = AudioTrack.objects.create(
        recitation_edition=recitation,
        timing_version=timing_version,
        scope=AudioTrackScope.SURAH,
        surah_number=1,
        duration_ms=12_000,
    )
    AudioRendition.objects.create(
        track=track,
        quality=AudioRenditionQuality.STANDARD,
        is_default=True,
        codec=AudioCodec.MP3,
        content_type=AudioContentType.MPEG,
        bitrate_kbps=128,
        size_bytes=192_000,
        checksum_sha256="d" * 64,
        object_key=object_key,
        origin_etag=f'"origin-{"d" * 64}"',
        etag=f'"{"d" * 64}"',
        cdn_contract_verified_at=timezone.now(),
    )
    return track


def _complete_surah_catalog(recitation: RecitationEdition) -> None:
    tracks = AudioTrack.objects.bulk_create(
        [
            AudioTrack(
                recitation_edition=recitation,
                scope=AudioTrackScope.SURAH,
                surah_number=surah_number,
                duration_ms=12_000,
            )
            for surah_number in range(2, 115)
        ]
    )
    AudioRendition.objects.bulk_create(
        [
            AudioRendition(
                track=track,
                quality=AudioRenditionQuality.STANDARD,
                is_default=True,
                codec=AudioCodec.MP3,
                content_type=AudioContentType.MPEG,
                bitrate_kbps=128,
                size_bytes=192_000,
                checksum_sha256=f"{track.surah_number:064x}",
                object_key=(
                    f"audio/{recitation.code}/{recitation.version}/"
                    f"surah-{track.surah_number:03d}.mp3"
                ),
                origin_etag=f'"origin-{track.surah_number:064x}"',
                etag=f'"{track.surah_number:064x}"',
                cdn_contract_verified_at=timezone.now(),
            )
            for track in tracks
        ]
    )


def _publish(
    recitation: RecitationEdition,
    *,
    stream_allowed: bool = True,
    offline_download_allowed: bool = True,
) -> None:
    recitation.stream_allowed = stream_allowed
    recitation.offline_download_allowed = offline_download_allowed
    recitation.publish()
    recitation.save()


def _create_second_public_recitation(
    quran_dataset: dict[str, Any],
    *,
    reciter: Reciter | None = None,
    code: str = "second-recitation",
    version: str = "2.0.0",
) -> RecitationEdition:
    if reciter is None:
        reciter = Reciter.objects.create(
            code="second-reciter",
            name_ar="القارئ الثاني",
            name_en="Second Reciter",
            name_ru="Второй чтец",
            country_code="EG",
        )
    recitation = _create_recitation(
        reciter,
        quran_dataset["version"],
        code=code,
        version=version,
    )
    _create_track(
        recitation,
        object_key=f"audio/{code}/{version}/surah-001.mp3",
    )
    _complete_surah_catalog(recitation)
    _publish(recitation)
    return recitation


def _create_incomplete_timed_recitation(
    quran_dataset: dict[str, Any],
) -> RecitationEdition:
    reciter = Reciter.objects.create(
        code="incomplete-timed-reciter",
        name_ar="قارئ بتوقيت ناقص",
        name_en="Incomplete Timed Reciter",
        name_ru="Чтец без полных таймингов",
    )
    recitation = _create_recitation(
        reciter,
        quran_dataset["version"],
        code="incomplete-timed-recitation",
        version="1.0.0",
    )
    timing_version = AudioTimingVersion.objects.create(
        recitation_edition=recitation,
        version="1.0.0",
        source_name="Incomplete synthetic timings",
        source_version="2026-08-09",
        source_checksum_sha256="e" * 64,
        verified_at=timezone.now(),
    )
    track = _create_track(
        recitation,
        timing_version=timing_version,
        object_key="audio/incomplete-timed-recitation/1.0.0/surah-001.mp3",
    )
    _complete_surah_catalog(recitation)
    AyahAudioSegment.objects.create(
        track=track,
        ayah=quran_dataset["first_ayah"],
        start_ms=0,
        end_ms=5_000,
    )
    _publish(recitation)
    return recitation


def _playback_position_payload(
    track: AudioTrack,
    *,
    base_revision: int = 0,
    position_ms: int = 4_000,
    client_updated_at: datetime | None = None,
) -> dict[str, object]:
    return {
        "base_revision": base_revision,
        "track_id": str(track.id),
        "position_ms": position_ms,
        "speed": "1.25",
        "repeat_enabled": True,
        "range_start_ayah": 1,
        "range_end_ayah": 2,
        "client_updated_at": (client_updated_at or timezone.now()).isoformat(),
    }


@pytest.mark.django_db
@override_settings(PUBLIC_AUDIO_BASE_URL="https://cdn.example.test/quran-audio/")
def test_audio_playback_position_is_private_versioned_and_idempotent(
    published_audio_dataset: dict[str, Any],
) -> None:
    url = reverse("audio:playback-position")
    unauthenticated = APIClient().get(url)
    user = User.objects.create_user()
    client = APIClient()
    client.force_authenticate(user=user)
    initial = client.get(url)
    payload = _playback_position_payload(published_audio_dataset["track"])
    created = client.put(url, payload, format="json")
    replayed = client.put(url, payload, format="json")
    changed = client.put(
        url,
        {
            **_playback_position_payload(
                published_audio_dataset["track"],
                base_revision=1,
                position_ms=7_000,
            ),
            "range_start_ayah": None,
            "range_end_ayah": None,
        },
        format="json",
    )
    stale = client.put(
        url,
        _playback_position_payload(
            published_audio_dataset["track"],
            base_revision=1,
            position_ms=8_000,
        ),
        format="json",
    )

    assert unauthenticated.status_code == 401
    assert initial.status_code == 200
    assert initial.json() == {"position": None}
    assert initial["Cache-Control"] == "private, no-store, max-age=0"
    assert created.status_code == 200
    assert created.json()["position"]["revision"] == 1
    assert created.json()["position"]["position_ms"] == 4_000
    assert created.json()["position"]["speed"] == 1.25
    assert created.json()["position"]["reciter"]["name_en"] == "Test Reciter"
    assert created.json()["position"]["surah_names"] == {
        "ar": "الفاتحة",
        "en": "Al-Fatihah",
        "ru": "Аль-Фатиха",
        "tr": "Al-Fatihah",
    }
    assert replayed.status_code == 200
    assert replayed.json()["position"]["revision"] == 1
    assert changed.status_code == 200
    assert changed.json()["position"]["revision"] == 2
    assert changed.json()["position"]["position_ms"] == 7_000
    assert stale.status_code == 409
    assert stale.json()["code"] == "audio_playback_position_revision_conflict"


@pytest.mark.django_db
def test_audio_playback_position_validates_track_duration_and_timed_range(
    published_audio_dataset: dict[str, Any],
) -> None:
    user = User.objects.create_user()
    client = APIClient()
    client.force_authenticate(user=user)
    url = reverse("audio:playback-position")

    too_far = client.put(
        url,
        _playback_position_payload(
            published_audio_dataset["track"],
            position_ms=12_001,
        ),
        format="json",
    )
    missing_boundary = client.put(
        url,
        {
            **_playback_position_payload(published_audio_dataset["track"]),
            "range_end_ayah": None,
        },
        format="json",
    )
    unknown_boundary = client.put(
        url,
        {
            **_playback_position_payload(published_audio_dataset["track"]),
            "range_end_ayah": 3,
        },
        format="json",
    )

    assert too_far.status_code == 400
    assert "position_ms" in too_far.json()["field_errors"]
    assert missing_boundary.status_code == 400
    assert "range_end_ayah" in missing_boundary.json()["field_errors"]
    assert unknown_boundary.status_code == 400
    assert "range_start_ayah" in unknown_boundary.json()["field_errors"]


@pytest.mark.django_db
def test_guest_merge_keeps_newest_audio_playback_position(
    published_audio_dataset: dict[str, Any],
) -> None:
    now = timezone.now()
    guest = User.objects.create_user(status=UserStatus.GUEST)
    target = User.objects.create_user(email="audio@example.com", status=UserStatus.ACTIVE)
    identity = AuthIdentity.objects.create(
        user=target,
        provider=IdentityProvider.EMAIL,
        provider_subject="audio@example.com",
        email_at_provider="audio@example.com",
        email_verified=True,
    )
    track = published_audio_dataset["track"]
    AudioPlaybackPosition.objects.create(
        user=target,
        track=track,
        position_ms=1_000,
        client_updated_at=now - timedelta(hours=1),
        revision=4,
    )
    AudioPlaybackPosition.objects.create(
        user=guest,
        track=track,
        position_ms=9_000,
        speed="1.50",
        client_updated_at=now,
        revision=2,
    )

    result = merge_guest_into_account(
        source_user=guest,
        target_user=target,
        trigger_identity=identity,
        idempotency_key=uuid.uuid4(),
    )

    position = AudioPlaybackPosition.objects.get(user=target)
    assert result.moved_counts["audio_playback_positions"] == 1
    assert position.position_ms == 9_000
    assert float(position.speed) == 1.5
    assert position.revision == 5
    assert not AudioPlaybackPosition.objects.filter(user=guest).exists()


@pytest.mark.django_db
@override_settings(PUBLIC_AUDIO_BASE_URL="https://cdn.example.test/quran-audio/")
def test_anonymous_clients_can_read_audio_catalog_and_details(
    published_audio_dataset: dict[str, Any],
) -> None:
    client = APIClient()
    reciter = published_audio_dataset["reciter"]
    recitation = published_audio_dataset["recitation"]

    reciter_list = client.get(reverse("audio:reciter-list"))
    reciter_detail = client.get(reverse("audio:reciter-detail", kwargs={"reciter_id": reciter.id}))
    recitation_list = client.get(reverse("audio:recitation-list"))
    recitation_detail = client.get(
        reverse("audio:recitation-detail", kwargs={"recitation_id": recitation.id})
    )
    track_list = client.get(reverse("audio:track-list", kwargs={"recitation_id": recitation.id}))

    assert reciter_list.status_code == 200
    assert reciter_list.json()["results"][0]["id"] == str(reciter.id)
    assert reciter_list.json()["results"][0]["name_tr"] == "Test Okuyucu"
    assert reciter_list.json()["results"][0]["full_support"] is True
    assert reciter_list.json()["results"][0]["portrait_url"] == (
        "https://cdn.example.test/quran-audio/audio/reciters/test-reciter.webp"
    )
    # Until its copies are generated, the original serves avatars too.
    assert reciter_list.json()["results"][0]["portrait_thumbnail_url"] == (
        "https://cdn.example.test/quran-audio/audio/reciters/test-reciter.webp"
    )
    assert reciter_detail.status_code == 200
    assert reciter_detail.json()["slug"] == "test-reciter"
    assert reciter_detail.json()["name_tr"] == "Test Okuyucu"
    assert reciter_detail.json()["full_support"] is True
    assert reciter_detail.json()["biography_tr"] == "Test biyografisi."
    assert recitation_list.status_code == 200
    assert recitation_list.json()["results"][0]["id"] == str(recitation.id)
    assert recitation_list.json()["results"][0]["reciter"]["portrait_url"] == (
        "https://cdn.example.test/quran-audio/audio/reciters/test-reciter.webp"
    )
    assert recitation_detail.status_code == 200
    assert recitation_detail.json()["style"] == "murattal"
    assert recitation_detail.json()["source"]["url"] == ("https://example.test/sources/audio")
    assert recitation_detail.json()["license"]["url"] == ("https://example.test/licenses/audio")
    assert recitation_detail.json()["coverage"] == {
        "track_count": 114,
        "surah_count": 114,
        "expected_ayahs": 2,
        "timed_ayahs": 2,
        "complete": True,
        "timings_complete": True,
        "surah_numbers": list(range(1, 115)),
        # The test edition holds ayahs of surah 1 only; the other tracks carry no timings.
        "untimed_surah_numbers": list(range(2, 115)),
    }
    assert recitation_detail.json()["timings"] == {
        "available": True,
        "segment_count": 2,
        "complete": True,
    }
    assert recitation_detail.json()["capabilities"] == {
        "listen": True,
        "ayah_playback": True,
        "memorization": True,
        "offline": True,
    }
    assert track_list.status_code == 200
    assert track_list.json()["results"][0]["id"] == str(published_audio_dataset["track"].id)


@pytest.mark.django_db
def test_recitation_list_uses_stable_cursor_pagination(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
    published_audio_dataset: dict[str, Any],
) -> None:
    second = _create_second_public_recitation(quran_dataset)
    first_response = api_client.get(reverse("audio:recitation-list"), {"page_size": 1})

    assert first_response.status_code == 200
    first_payload = first_response.json()
    assert len(first_payload["results"]) == 1
    assert first_payload["next"] is not None

    second_response = api_client.get(first_payload["next"])

    assert second_response.status_code == 200
    second_payload = second_response.json()
    assert len(second_payload["results"]) == 1
    assert second_payload["next"] is None
    assert {
        first_payload["results"][0]["id"],
        second_payload["results"][0]["id"],
    } == {
        str(published_audio_dataset["recitation"].id),
        str(second.id),
    }


@pytest.mark.django_db
def test_audio_catalog_filters_recitations_and_tracks(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
    published_audio_dataset: dict[str, Any],
) -> None:
    reciter = published_audio_dataset["reciter"]
    recitation = published_audio_dataset["recitation"]
    _create_second_public_recitation(quran_dataset)

    by_reciter = api_client.get(
        reverse("audio:recitation-list"),
        {"reciter_id": str(reciter.id)},
    )
    by_quran_edition = api_client.get(
        reverse("audio:recitation-list"),
        {"quran_edition": "madani-hafs"},
    )
    missing_quran_edition = api_client.get(
        reverse("audio:recitation-list"),
        {"quran_edition": "unknown-edition"},
    )
    by_style = api_client.get(
        reverse("audio:recitation-list"),
        {"style": "murattal"},
    )
    missing_style = api_client.get(
        reverse("audio:recitation-list"),
        {"style": "mujawwad"},
    )
    surah_tracks = api_client.get(
        reverse("audio:track-list", kwargs={"recitation_id": recitation.id}),
        {"scope": AudioTrackScope.SURAH},
    )
    full_tracks = api_client.get(
        reverse("audio:track-list", kwargs={"recitation_id": recitation.id}),
        {"scope": AudioTrackScope.FULL},
    )

    assert [item["id"] for item in by_reciter.json()["results"]] == [str(recitation.id)]
    assert len(by_quran_edition.json()["results"]) == 2
    assert missing_quran_edition.json()["results"] == []
    assert len(by_style.json()["results"]) == 2
    assert missing_style.json()["results"] == []
    assert surah_tracks.json()["results"]
    assert {item["scope"] for item in surah_tracks.json()["results"]} == {"surah"}
    assert full_tracks.json()["results"] == []


@pytest.mark.django_db
def test_untimed_recitation_remains_listenable_but_is_not_timed(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    untimed = _create_second_public_recitation(
        quran_dataset,
        code="untimed-catalog-recitation",
        version="1.0.0",
    )

    response = api_client.get(reverse("audio:recitation-list"))
    payload = next(item for item in response.json()["results"] if item["id"] == str(untimed.id))

    assert payload["coverage"]["expected_ayahs"] == 2
    assert payload["coverage"]["timed_ayahs"] == 0
    assert payload["coverage"]["timings_complete"] is False
    assert payload["timings"] == {
        "available": False,
        "segment_count": 0,
        "complete": False,
    }
    assert payload["capabilities"] == {
        "listen": True,
        "ayah_playback": False,
        "memorization": False,
        "offline": True,
    }
    reciters = api_client.get(reverse("audio:reciter-list")).json()["results"]
    reciter = next(item for item in reciters if item["id"] == str(untimed.reciter_id))
    assert reciter["full_support"] is False


@pytest.mark.django_db
def test_memorization_recitation_must_match_edition_and_timing_range(
    quran_dataset: dict[str, Any],
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation_id = published_audio_dataset["recitation"].id
    now = timezone.now()

    other_edition = QuranEdition.objects.create(
        code="other-memorization-edition",
        name_ar="مصحف آخر",
        name_en="Other Quran edition",
        name_ru="Другой Коран",
        riwayah="Hafs 'an Asim",
        source_name="Other test source",
        license_name="Test license",
    )
    other_version = QuranEditionVersion.objects.create(
        edition=other_edition,
        version="1.0.0",
        checksum_sha256="f" * 64,
        status=PublicationStatus.PUBLISHED,
        page_count=604,
        surah_count=114,
        juz_count=30,
        published_at=now,
    )
    other_edition.active_version = other_version
    other_edition.save(update_fields=["active_version", "updated_at"])
    other_surah = Surah.objects.create(
        edition_version=other_version,
        number=1,
        name_ar="الفاتحة",
        name_en="Al-Fatihah",
        name_ru="Аль-Фатиха",
        revelation_type=RevelationType.MECCAN,
        ayah_count=2,
    )
    other_first = Ayah.objects.create(
        surah=other_surah,
        number=1,
        text_uthmani="بِسْمِ اللَّهِ",
        text_search="بسم الله",
        juz_number=1,
        hizb_number=1,
        rub_el_hizb_number=1,
    )
    other_second = Ayah.objects.create(
        surah=other_surah,
        number=2,
        text_uthmani="الْحَمْدُ لِلَّهِ",
        text_search="الحمد لله",
        juz_number=1,
        hizb_number=1,
        rub_el_hizb_number=1,
    )
    user = User.objects.create_user()

    with pytest.raises(ValidationError, match="public recitation"):
        set_memorization_plan(
            user=user,
            start_ayah_id=other_first.id,
            end_ayah_id=other_second.id,
            recitation_id=recitation_id,
            daily_repetitions=5,
            pause_seconds=2,
            timezone_name="UTC",
            base_revision=0,
            client_updated_at=now,
        )

    incomplete = _create_incomplete_timed_recitation(quran_dataset)
    with pytest.raises(ValidationError, match="verified timings"):
        set_memorization_plan(
            user=User.objects.create_user(),
            start_ayah_id=quran_dataset["first_ayah"].id,
            end_ayah_id=quran_dataset["second_ayah"].id,
            recitation_id=incomplete.id,
            daily_repetitions=5,
            pause_seconds=2,
            timezone_name="UTC",
            base_revision=0,
            client_updated_at=now,
        )


@pytest.mark.django_db
@override_settings(PUBLIC_AUDIO_BASE_URL="https://cdn.example.test/quran-audio/")
def test_track_response_exposes_cdn_asset_contract_without_storage_fields(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    reciter = published_audio_dataset["reciter"]
    recitation = published_audio_dataset["recitation"]
    response = api_client.get(reverse("audio:track-list", kwargs={"recitation_id": recitation.id}))
    reciter_response = api_client.get(
        reverse("audio:reciter-detail", kwargs={"reciter_id": reciter.id})
    )

    assert response.status_code == 200
    track = response.json()["results"][0]
    assert track["asset"] == {
        "url": ("https://cdn.example.test/quran-audio/audio/test-recitation/1.0.0/surah-001.mp3"),
        "content_type": "audio/mpeg",
        "codec": "mp3",
        "bitrate_kbps": 128,
        "bytes": 192_000,
        "sha256": "d" * 64,
        "etag": f'"{"d" * 64}"',
        "range_supported": True,
        "immutable": True,
    }
    assert [item["quality"] for item in track["renditions"]] == [
        "economy",
        "standard",
        "high",
    ]
    assert [item["is_default"] for item in track["renditions"]] == [False, True, False]
    assert track["renditions"][1] == {
        "id": str(published_audio_dataset["rendition"].id),
        "quality": "standard",
        "is_default": True,
        "asset": track["asset"],
    }
    assert track["renditions"][0]["asset"]["bitrate_kbps"] == 48
    assert track["renditions"][2]["asset"]["bitrate_kbps"] == 256
    assert track["offline_download_allowed"] is True
    assert reciter_response.json()["portrait_url"] == (
        "https://cdn.example.test/quran-audio/audio/reciters/test-reciter.webp"
    )

    serialized = json.dumps(
        {"track": track, "reciter": reciter_response.json()},
        sort_keys=True,
    )
    assert '"object_key"' not in serialized
    assert '"portrait_object_key"' not in serialized


@pytest.mark.django_db
@override_settings(PUBLIC_AUDIO_BASE_URL="https://cdn.example.test/quran-audio/")
def test_offline_audio_manifest_is_complete_verified_and_cacheable(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    url = reverse("audio:offline-manifest", kwargs={"recitation_id": recitation.id})

    response = api_client.get(url)

    assert response.status_code == 200
    manifest = response.json()
    assert manifest["schema_version"] == 1
    assert manifest["package_type"] == "surah_audio"
    assert manifest["quality"] == "default"
    assert manifest["available_qualities"] == ["standard"]
    assert manifest["listening_only"] is False
    assert manifest["surah_numbers"] == list(range(1, 115))
    assert manifest["track_count"] == 114
    assert len(manifest["tracks"]) == 114
    assert manifest["total_bytes"] == 114 * 192_000
    assert len(manifest["package_checksum_sha256"]) == 64
    first = manifest["tracks"][0]
    assert first["surah_number"] == 1
    assert first["asset"]["file_name"] == "surah-001.mp3"
    assert first["asset"]["sha256"] == "d" * 64
    assert first["timing"]["source_checksum_sha256"] == "e" * 64
    assert [segment["ayah_number"] for segment in first["segments"]] == [1, 2]
    assert "object_key" not in json.dumps(manifest)

    cached = api_client.get(url, HTTP_IF_NONE_MATCH=response["ETag"])
    assert cached.status_code == 304

    unavailable_quality = api_client.get(url, {"quality": "high"})
    assert unavailable_quality.status_code == 404


@pytest.mark.django_db
@override_settings(PUBLIC_AUDIO_BASE_URL="https://cdn.example.test/quran-audio/")
def test_reciter_portrait_urls_prefer_the_smaller_copies(
    published_audio_dataset: dict[str, Any],
) -> None:
    reciter = published_audio_dataset["reciter"]
    Reciter.objects.filter(pk=reciter.pk).update(
        portrait_display_object_key="audio/reciters/test-reciter-640.webp",
        portrait_thumbnail_object_key="audio/reciters/test-reciter-320.webp",
    )
    client = APIClient()

    listed = client.get(reverse("audio:reciter-list")).json()["results"][0]
    detail = client.get(reverse("audio:reciter-detail", kwargs={"reciter_id": reciter.id})).json()

    for payload in (listed, detail):
        assert payload["portrait_url"] == (
            "https://cdn.example.test/quran-audio/audio/reciters/test-reciter-640.webp"
        )
        assert payload["portrait_thumbnail_url"] == (
            "https://cdn.example.test/quran-audio/audio/reciters/test-reciter-320.webp"
        )

    Reciter.objects.filter(pk=reciter.pk).update(portrait_object_key="")
    listed = client.get(reverse("audio:reciter-list")).json()["results"][0]
    assert listed["portrait_url"] is None
    assert listed["portrait_thumbnail_url"] is None


@pytest.mark.django_db
def test_offline_audio_manifest_enforces_licensing_and_integrity(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    url = reverse("audio:offline-manifest", kwargs={"recitation_id": recitation.id})

    RecitationEdition.objects.filter(pk=recitation.pk).update(offline_download_allowed=False)
    assert api_client.get(url).status_code == 403

    RecitationEdition.objects.filter(pk=recitation.pk).update(offline_download_allowed=True)
    AudioRendition.objects.filter(pk=published_audio_dataset["rendition"].pk).update(
        checksum_sha256=""
    )
    assert api_client.get(url).status_code == 404


@pytest.mark.django_db
def test_track_contains_verified_timing_version(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    timing_version = published_audio_dataset["timing_version"]
    response = api_client.get(reverse("audio:track-list", kwargs={"recitation_id": recitation.id}))

    assert response.status_code == 200
    timing = response.json()["results"][0]["timing_version"]
    assert timing["id"] == str(timing_version.id)
    assert timing["version"] == "1.0.0"
    assert timing["source_name"] == "Verified synthetic timings"
    assert timing["source_version"] == "2026-08-09"
    assert timing["source_checksum_sha256"] == "e" * 64
    assert timing["verified_at"] is not None


@pytest.mark.django_db
def test_external_track_exposes_non_immutable_streaming_asset(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    rendition = published_audio_dataset["rendition"]
    AudioRendition.objects.filter(pk=rendition.pk).update(
        object_key=None,
        external_url="https://download.quranicaudio.com/qdc/test/1.mp3",
        checksum_sha256="",
        etag="",
    )

    response = api_client.get(
        reverse(
            "audio:track-list",
            kwargs={"recitation_id": published_audio_dataset["recitation"].id},
        )
    )

    assert response.status_code == 200
    asset = response.json()["results"][0]["asset"]
    assert asset == {
        "url": "https://download.quranicaudio.com/qdc/test/1.mp3",
        "content_type": "audio/mpeg",
        "codec": "mp3",
        "bitrate_kbps": 128,
        "bytes": 192_000,
        "sha256": None,
        "etag": None,
        "range_supported": False,
        "immutable": False,
    }


@pytest.mark.django_db
@override_settings(PUBLIC_AUDIO_BASE_URL="https://cdn.example.test/quran-audio/")
def test_audio_variant_resolver_normalizes_timed_managed_and_external_delivery(
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    resolver = AudioVariantResolver()

    variant = resolver.resolve(str(recitation.id))
    assert variant.id == str(recitation.id)
    assert variant.timing_mode is AudioVariantTimingMode.TIMED
    assert variant.delivery is AudioVariantDelivery.MANAGED
    assert variant.coverage.timings_complete is True
    assert variant.capabilities.memorization is True

    track = resolver.resolve_track(str(recitation.id), surah_number=1)
    assert track.delivery is AudioVariantDelivery.MANAGED
    assert track.url == (
        "https://cdn.example.test/quran-audio/audio/test-recitation/1.0.0/surah-001.mp3"
    )
    assert len(track.ayahs) == 2

    ayah = resolver.resolve_ayah(str(recitation.id), surah_number=1, ayah_number=2)
    assert ayah.delivery is AudioVariantDelivery.MANAGED
    assert ayah.start_ms == 5_000
    assert ayah.end_ms == 10_000

    AudioRendition.objects.filter(pk=published_audio_dataset["rendition"].pk).update(
        object_key=None,
        external_url="https://download.quranicaudio.com/qdc/test/1.mp3",
        checksum_sha256="",
        etag="",
    )
    mixed = resolver.resolve(str(recitation.id))
    assert mixed.delivery is AudioVariantDelivery.MIXED
    assert resolver.resolve_track(str(recitation.id), surah_number=1).delivery is (
        AudioVariantDelivery.EXTERNAL
    )


@pytest.mark.django_db
@override_settings(PUBLIC_AUDIO_BASE_URL="https://cdn.example.test/quran-audio/")
def test_generic_audio_variant_endpoints_use_the_same_resolver(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    track_response = api_client.get(
        reverse(
            "audio:variant-track",
            kwargs={"variant_id": str(recitation.id), "surah": 1},
        )
    )
    ayah_response = api_client.get(
        reverse(
            "audio:variant-ayah",
            kwargs={
                "variant_id": str(recitation.id),
                "surah": 1,
                "ayah": 2,
            },
        )
    )

    assert track_response.status_code == 200
    assert track_response.json()["variant"]["id"] == str(recitation.id)
    assert track_response.json()["track"]["ayahs"][1]["end_ms"] == 10_000
    assert ayah_response.status_code == 200
    assert ayah_response.json()["audio"]["start_ms"] == 5_000
    assert ayah_response.json()["variant"]["capabilities"]["ayah_playback"] is True


@pytest.mark.django_db
def test_audio_variant_resolver_keeps_untimed_and_partial_variants_out_of_ayah_roles(
    quran_dataset: dict[str, Any],
) -> None:
    untimed = _create_second_public_recitation(
        quran_dataset,
        code="resolver-untimed-recitation",
        version="1.0.0",
    )
    resolver = AudioVariantResolver()
    untimed_variant = resolver.resolve(str(untimed.id))
    assert untimed_variant.timing_mode is AudioVariantTimingMode.UNTIMED
    assert untimed_variant.capabilities.listen is True
    assert untimed_variant.capabilities.ayah_playback is False
    assert resolver.resolve_track(str(untimed.id), surah_number=1).ayahs == ()
    with pytest.raises(AudioVariantRoleNotSupportedError):
        resolver.resolve_ayah(str(untimed.id), surah_number=1, ayah_number=1)

    partial = _create_recitation(
        Reciter.objects.create(
            code="resolver-partial-reciter",
            name_ar="قارئ جزئي",
            name_en="Partial Reciter",
            name_ru="Частичный чтец",
        ),
        quran_dataset["version"],
        code="resolver-partial-recitation",
        version="1.0.0",
    )
    _create_track(
        partial,
        object_key="audio/resolver-partial/1.0.0/surah-001.mp3",
    )
    _publish(partial)

    non_public_resolver = AudioVariantResolver(public_only=False)
    partial_variant = non_public_resolver.resolve(str(partial.id))
    assert partial_variant.coverage.partial is True
    assert partial_variant.capabilities.listen is True
    assert partial_variant.capabilities.ayah_playback is False
    with pytest.raises(AudioAyahNotAvailableError):
        non_public_resolver.resolve_ayah(
            str(partial.id),
            surah_number=1,
            ayah_number=1,
            role=None,
        )


@pytest.mark.django_db
def test_surah_and_ayah_playback_payloads_are_timeline_ready(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    track = published_audio_dataset["track"]
    surah_response = api_client.get(
        reverse(
            "audio:surah-playback",
            kwargs={"recitation_id": recitation.id, "surah": 1},
        )
    )
    ayah_response = api_client.get(
        reverse(
            "audio:ayah-playback",
            kwargs={"recitation_id": recitation.id, "surah": 1, "ayah": 2},
        )
    )

    assert surah_response.status_code == 200
    surah_payload = surah_response.json()
    assert surah_payload["track"]["id"] == str(track.id)
    assert surah_payload["segments"] == [
        {
            "ayah_id": str(quran_dataset["first_ayah"].id),
            "surah_number": 1,
            "ayah_number": 1,
            "start_ms": 0,
            "end_ms": 5_000,
        },
        {
            "ayah_id": str(quran_dataset["second_ayah"].id),
            "surah_number": 1,
            "ayah_number": 2,
            "start_ms": 5_000,
            "end_ms": 10_000,
        },
    ]

    assert ayah_response.status_code == 200
    ayah_payload = ayah_response.json()
    assert ayah_payload["track"]["id"] == str(track.id)
    assert ayah_payload["segment"] == {**surah_payload["segments"][1], "words": []}


@pytest.mark.django_db
def test_word_timings_are_served_for_one_ayah_only(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    AyahAudioSegment.objects.filter(ayah__number=2).update(
        word_segments=[[1, 5_000, 6_200], [2, 6_200, 9_900]]
    )

    with CaptureQueriesContext(connection) as queries:
        surah_response = api_client.get(
            reverse("audio:surah-playback", kwargs={"recitation_id": recitation.id, "surah": 1})
        )
    ayah_response = api_client.get(
        reverse(
            "audio:ayah-playback",
            kwargs={"recitation_id": recitation.id, "surah": 1, "ayah": 2},
        )
    )

    assert "words" not in surah_response.json()["segments"][1]
    assert not any("word_segments" in query["sql"] for query in queries.captured_queries)
    assert ayah_response.json()["segment"]["words"] == [[1, 5_000, 6_200], [2, 6_200, 9_900]]


@pytest.mark.django_db
def test_audio_api_supports_conditional_etag(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    url = reverse(
        "audio:surah-playback",
        kwargs={"recitation_id": recitation.id, "surah": 1},
    )
    first_response = api_client.get(url)
    assert first_response.headers["ETag"].startswith('W/"')

    second_response = api_client.get(
        url,
        headers={"If-None-Match": first_response.headers["ETag"]},
    )

    assert second_response.status_code == 304
    assert second_response.headers["ETag"] == first_response.headers["ETag"]
    assert second_response.headers["Cache-Control"].startswith("public")

    strong_form = first_response.headers["ETag"].removeprefix("W/")
    list_response = api_client.get(
        url,
        headers={"If-None-Match": f'"not-current", {strong_form}'},
    )
    wildcard_response = api_client.get(url, headers={"If-None-Match": "*"})

    assert list_response.status_code == 304
    assert wildcard_response.status_code == 304


@pytest.mark.django_db
@pytest.mark.parametrize(
    "hidden_state",
    [
        "draft",
        "withdrawn",
        "inactive_reciter",
        "non_streaming",
        "withdrawn_quran_version",
        "inactive_quran_version",
        "incomplete_recitation",
        "missing_default_rendition",
        "empty_recitation",
    ],
)
def test_non_public_recitations_and_reciters_are_hidden(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
    published_audio_dataset: dict[str, Any],
    hidden_state: str,
) -> None:
    reciter = published_audio_dataset["reciter"]
    recitation = published_audio_dataset["recitation"]
    if hidden_state == "draft":
        RecitationEdition.objects.filter(pk=recitation.id).update(
            status=RecitationPublicationStatus.DRAFT,
            published_at=None,
        )
    elif hidden_state == "withdrawn":
        RecitationEdition.objects.filter(pk=recitation.id).update(
            status=RecitationPublicationStatus.WITHDRAWN
        )
    elif hidden_state == "inactive_reciter":
        Reciter.objects.filter(pk=reciter.id).update(is_active=False)
    elif hidden_state == "non_streaming":
        RecitationEdition.objects.filter(pk=recitation.id).update(stream_allowed=False)
    elif hidden_state == "withdrawn_quran_version":
        QuranEditionVersion.objects.filter(pk=quran_dataset["version"].id).update(
            status=PublicationStatus.WITHDRAWN
        )
    elif hidden_state == "inactive_quran_version":
        inactive_version = QuranEditionVersion.objects.create(
            edition=quran_dataset["edition"],
            version="2.0.0",
            checksum_sha256="f" * 64,
            status=PublicationStatus.PUBLISHED,
            page_count=604,
            surah_count=114,
            juz_count=30,
            published_at=timezone.now(),
        )
        QuranEdition.objects.filter(pk=quran_dataset["edition"].id).update(
            active_version=inactive_version
        )
    elif hidden_state == "incomplete_recitation":
        AudioTrack.objects.filter(
            recitation_edition=recitation,
            surah_number__gt=1,
        ).delete()
    elif hidden_state == "missing_default_rendition":
        AudioRendition.objects.filter(
            track=published_audio_dataset["track"],
            is_default=True,
        ).delete()
    else:
        AudioTrack.objects.filter(recitation_edition=recitation).delete()

    recitation_list = api_client.get(reverse("audio:recitation-list"))
    recitation_detail = api_client.get(
        reverse("audio:recitation-detail", kwargs={"recitation_id": recitation.id})
    )
    reciter_list = api_client.get(reverse("audio:reciter-list"))
    reciter_detail = api_client.get(
        reverse("audio:reciter-detail", kwargs={"reciter_id": reciter.id})
    )

    assert recitation_list.json()["results"] == []
    assert recitation_detail.status_code == 404
    assert recitation_detail.content_type == "application/problem+json"
    assert reciter_list.json()["results"] == []
    assert reciter_detail.status_code == 404


@pytest.mark.django_db
def test_invalid_audio_catalog_filters_return_problem_details(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    invalid_reciter = api_client.get(
        reverse("audio:recitation-list"),
        {"reciter_id": "not-a-uuid"},
    )
    invalid_scope = api_client.get(
        reverse("audio:track-list", kwargs={"recitation_id": recitation.id}),
        {"scope": "podcast"},
    )
    invalid_page_size = api_client.get(
        reverse("audio:reciter-list"),
        {"page_size": 101},
    )

    for response in (invalid_reciter, invalid_scope, invalid_page_size):
        assert response.status_code == 400
        assert response.content_type == "application/problem+json"
        assert response.json()["detail"] == "Request validation failed."
        assert response.json()["field_errors"]


@pytest.mark.django_db
def test_track_list_returns_404_for_an_unknown_or_hidden_recitation(
    api_client: APIClient,
    published_audio_dataset: dict[str, Any],
) -> None:
    recitation = published_audio_dataset["recitation"]
    RecitationEdition.objects.filter(pk=recitation.id).update(
        status=RecitationPublicationStatus.WITHDRAWN
    )

    hidden = api_client.get(reverse("audio:track-list", kwargs={"recitation_id": recitation.id}))
    unknown = api_client.get(
        reverse(
            "audio:track-list",
            kwargs={"recitation_id": "00000000-0000-7000-8000-000000000000"},
        )
    )

    assert hidden.status_code == 404
    assert unknown.status_code == 404
    assert hidden.content_type == unknown.content_type == "application/problem+json"


@pytest.mark.django_db
def test_ayah_playback_returns_404_when_verified_timing_is_missing(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    reciter = Reciter.objects.create(
        code="untimed-reciter",
        name_ar="قارئ بلا توقيت",
        name_en="Untimed Reciter",
        name_ru="Чтец без таймингов",
    )
    recitation = _create_recitation(
        reciter,
        quran_dataset["version"],
        code="untimed-recitation",
        version="1.0.0",
    )
    _create_track(
        recitation,
        object_key="audio/untimed/1.0.0/surah-001.mp3",
    )
    _complete_surah_catalog(recitation)
    _publish(recitation)

    response = api_client.get(
        reverse(
            "audio:ayah-playback",
            kwargs={"recitation_id": recitation.id, "surah": 1, "ayah": 1},
        )
    )

    assert response.status_code == 404
    assert response.content_type == "application/problem+json"
    assert response.json()["detail"] == "Verified audio timing is not available for this ayah."


@pytest.mark.django_db
def test_recitation_list_is_free_of_serializer_n_plus_one_queries(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
    published_audio_dataset: dict[str, Any],
) -> None:
    _create_second_public_recitation(
        quran_dataset,
        reciter=published_audio_dataset["reciter"],
        code="query-count-recitation",
        version="2.0.0",
    )

    cache.clear()
    with CaptureQueriesContext(connection) as cold:
        response = api_client.get(reverse("audio:recitation-list"))
    with CaptureQueriesContext(connection) as warm:
        cached = api_client.get(reverse("audio:recitation-list"))

    assert response.status_code == 200
    assert len(response.json()["results"]) == 2
    # The page itself, one query for every public recitation's summary, one
    # for the surahs each of them holds, and two for the teaching reciter: the
    # admin's choice and the recitation it names.
    assert len(cold) == 5
    # Summaries come from the cache: the page and the teaching reciter are queried.
    assert len(warm) == 3
    assert cached.json() == response.json()
