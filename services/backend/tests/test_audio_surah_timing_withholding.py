"""Surahs MP3Quran timed on another recording play whole; the rest keep ayah playback."""

from __future__ import annotations

from datetime import UTC, datetime
from io import StringIO
from typing import Any

import pytest
from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.management import CommandError, call_command
from django.urls import reverse

from quran_backend.modules.audio import mp3quran_timings
from quran_backend.modules.audio.models import RecitationEdition
from quran_backend.modules.audio.mp3quran_timings import (
    import_mp3quran_timings,
    prepare_mp3quran_timings,
)
from quran_backend.modules.memorization.models import MemorizationPlan
from tests.test_audio_mp3quran_timings import (
    FOLDER,
    FakeMp3Quran,
    _clear_cache,  # noqa: F401 -- autouse fixture
    _recitation,
    full_quran,  # noqa: F401 -- fixture
)


def _withhold(monkeypatch: Any, *surahs: int) -> None:
    monkeypatch.setitem(mp3quran_timings.WITHHELD_SURAHS, FOLDER, frozenset(surahs))


def _detail(api_client: Any, recitation: RecitationEdition) -> dict[str, Any]:
    cache.clear()
    return api_client.get(reverse("audio:recitation-detail", args=[recitation.pk])).json()


def _segments(api_client: Any, recitation: RecitationEdition, surah: int) -> list[Any]:
    url = reverse("audio:surah-playback", args=[recitation.pk, surah])
    return api_client.get(url).json()["segments"]


@pytest.mark.django_db
def test_withheld_surahs_are_never_timed_and_the_rest_play_ayahs(
    api_client: Any,
    full_quran: dict[str, Any],  # noqa: F811
    monkeypatch: Any,
) -> None:
    _withhold(monkeypatch, 2)
    idris = _recitation(full_quran, external=True)

    import_mp3quran_timings(prepare_mp3quran_timings(idris, FakeMp3Quran()))

    detail = _detail(api_client, idris)
    assert detail["coverage"]["untimed_surah_numbers"] == [2]
    assert detail["coverage"]["timings_complete"] is False
    assert detail["capabilities"]["ayah_playback"] is True
    assert detail["capabilities"]["memorization"] is True
    assert _segments(api_client, idris, 2) == []
    assert len(_segments(api_client, idris, 1)) == 7


@pytest.mark.django_db
def test_command_republishes_a_reading_without_withheld_timings(
    api_client: Any,
    full_quran: dict[str, Any],  # noqa: F811
    monkeypatch: Any,
) -> None:
    idris = _recitation(full_quran, external=True)
    import_mp3quran_timings(prepare_mp3quran_timings(idris, FakeMp3Quran()))
    plan = MemorizationPlan.objects.create(
        user=get_user_model().objects.create_user(email="hafiz@example.com"),
        start_ayah=full_quran["first_ayah"],
        end_ayah=full_quran["second_ayah"],
        recitation=idris,
        timezone_name="UTC",
        client_updated_at=datetime(2026, 12, 1, tzinfo=UTC),
    )
    _withhold(monkeypatch, 2, 36)

    dry_run = StringIO()
    call_command("withhold_mp3quran_surah_timings", stdout=dry_run)
    assert "idris-abkar-murattal: would drop timings of surahs 2, 36" in dry_run.getvalue()
    assert RecitationEdition.objects.get(pk=idris.pk).status == "published"

    out = StringIO()
    call_command("withhold_mp3quran_surah_timings", "--apply", stdout=out)

    idris.refresh_from_db()
    assert idris.status == "withdrawn"
    copy = RecitationEdition.objects.get(code=idris.code, status="published")
    assert copy.version.endswith("-untimed")
    assert f"surahs 2, 36 untimed in {copy.version}" in out.getvalue()
    assert copy.tracks.count() == 114
    assert _segments(api_client, copy, 2) == []
    assert _segments(api_client, copy, 36) == []
    assert len(_segments(api_client, copy, 1)) == 7
    detail = _detail(api_client, copy)
    assert detail["coverage"]["untimed_surah_numbers"] == [2, 36]
    assert detail["capabilities"]["ayah_playback"] is True
    plan.refresh_from_db()
    assert (plan.recitation_id, plan.revision) == (copy.id, 2)

    again = StringIO()
    call_command("withhold_mp3quran_surah_timings", "--apply", stdout=again)
    assert "No published reading has timings in withheld surahs." in again.getvalue()


@pytest.mark.django_db
def test_command_refuses_readings_stored_in_our_bucket(
    full_quran: dict[str, Any],  # noqa: F811
    monkeypatch: Any,
) -> None:
    idris = _recitation(full_quran)
    import_mp3quran_timings(prepare_mp3quran_timings(idris, FakeMp3Quran()))
    _withhold(monkeypatch, 2)

    with pytest.raises(CommandError, match="Managed audio files"):
        call_command("withhold_mp3quran_surah_timings", "--apply", stdout=StringIO())

    idris.refresh_from_db()
    assert idris.status == "published"
