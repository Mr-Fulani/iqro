"""Chapter timestamps must fit the audio file they are played against.

Yasser ad-Dosari (QF 174): the Content API served timestamps of an older recording,
up to 8 s longer than the linked files, so ayah 3:17 started mid-ayah and ran into 3:18.
"""

from __future__ import annotations

import io
import json
import urllib.error
from datetime import UTC, datetime
from typing import Any

import pytest
from django.core.management import call_command

from quran_backend.modules.audio import quran_com_timings
from quran_backend.modules.audio.models import AudioTimingVersion, QuranFoundationSyncState
from quran_backend.modules.audio.mp3_duration import id3_tag_length, mp3_duration_ms
from quran_backend.modules.audio.quran_com_timings import (
    QURAN_COM_TIMING_SOURCE_NAME,
    QuranComTimingsSource,
)
from quran_backend.modules.audio.quran_foundation import (
    ENVIRONMENTS,
    QuranFoundationClient,
    QuranFoundationError,
)
from quran_backend.modules.audio.quran_foundation_importer import (
    QuranFoundationTimelineMismatchError,
    import_quran_foundation_recitation,
    prepare_quran_foundation_recitation,
)
from quran_backend.modules.audio.quran_foundation_sync import refresh_quran_foundation_audio
from tests.test_quran_foundation_audio import FakeQuranFoundationClient
from tests.test_quran_foundation_sync import SyncOnlyClient, _complete_qf_recitation

# MPEG-1 Layer III, 96 kbps, 48 kHz, joint stereo, no CRC.
FRAME_HEADER = bytes([0xFF, 0xFB, 0x74, 0x44])
# MPEG-2 Layer III, 64 kbps, 24 kHz, mono.
MONO_MPEG2_HEADER = bytes([0xFF, 0xF3, 0x84, 0xC4])


def _frame_with_tag(tag: bytes, frames: int, *, header: bytes = FRAME_HEADER) -> bytes:
    side_info = 32 if header is FRAME_HEADER else 9
    return header + bytes(side_info) + tag + bytes([0, 0, 0, 1]) + frames.to_bytes(4, "big")


def test_info_header_gives_the_exact_length() -> None:
    # Dosari 3.mp3: an "Info" frame count, 4370.112 s as ffprobe reports.
    frames = bytes(211) + _frame_with_tag(b"Info", 182_088)

    assert mp3_duration_ms(frames, audio_offset=0, size_bytes=52_441_843) == 4_370_112


def test_xing_header_on_a_mono_mpeg2_file() -> None:
    frames = _frame_with_tag(b"Xing", 1_000, header=MONO_MPEG2_HEADER)

    assert mp3_duration_ms(frames, audio_offset=0, size_bytes=10**6) == 24_000


def test_vbri_header_gives_the_frame_count() -> None:
    frames = FRAME_HEADER + bytes(32) + b"VBRI" + bytes(10) + (500).to_bytes(4, "big")

    assert mp3_duration_ms(frames, audio_offset=0, size_bytes=10**6) == 12_000


def test_constant_bitrate_file_without_a_header_counts_bytes_after_the_tag() -> None:
    frames = FRAME_HEADER + bytes(500)

    # (1_210_000 - 10_000) bytes at 96 kbps.
    assert mp3_duration_ms(frames, audio_offset=10_000, size_bytes=1_210_000) == 100_000


def test_bytes_without_an_mpeg_frame_have_no_length() -> None:
    assert mp3_duration_ms(b"not an mp3 file", audio_offset=0, size_bytes=15) is None


def test_id3_tag_length_includes_header_and_footer() -> None:
    # Syncsafe 0x00 0x06 0x78 0x3A = 113_722 bytes, as on a Bandar Baleela file.
    assert id3_tag_length(b"ID3\x03\x00\x00\x00\x06x:") == 113_732
    assert id3_tag_length(b"ID3\x04\x00\x10\x00\x00\x00\x0a") == 30
    assert id3_tag_length(FRAME_HEADER + bytes(6)) == 0


class FakeRangeResponse:
    def __init__(self, data: bytes, *, status: int = 206) -> None:
        self._data = data
        self.status = status

    def __enter__(self) -> FakeRangeResponse:
        return self

    def __exit__(self, *args: object) -> None:
        return None

    def geturl(self) -> str:
        return "https://download.quranicaudio.com/qdc/yasser_ad-dussary/mp3/3.mp3"

    def read(self, length: int) -> bytes:
        return self._data[:length]


def test_client_reads_the_length_after_a_large_id3_tag(monkeypatch: Any) -> None:
    tag = b"ID3\x03\x00\x00\x00\x00\x08\x00"  # 1_024-byte tag after the 10-byte header
    ranges: list[str] = []

    def fake_urlopen(request: Any, timeout: float) -> FakeRangeResponse:
        ranges.append(request.get_header("Range"))
        if request.get_header("Range") == "bytes=0-9":
            return FakeRangeResponse(tag)
        return FakeRangeResponse(_frame_with_tag(b"Info", 182_088))

    monkeypatch.setattr("urllib.request.urlopen", fake_urlopen)
    client = QuranFoundationClient(
        client_id="id",
        client_secret="secret",
        environment=ENVIRONMENTS["production"],
    )

    duration = client.get_external_audio_duration_ms(
        "https://download.quranicaudio.com/qdc/yasser_ad-dussary/mp3/3.mp3",
        size_bytes=52_441_843,
    )

    assert duration == 4_370_112
    assert ranges == ["bytes=0-9", "bytes=1034-17417"]


def test_client_refuses_audio_hosts_outside_the_allow_list() -> None:
    client = QuranFoundationClient(
        client_id="id",
        client_secret="secret",
        environment=ENVIRONMENTS["production"],
    )

    with pytest.raises(QuranFoundationError, match="unapproved audio origin"):
        client.get_external_audio_duration_ms("https://example.com/3.mp3", size_bytes=10)


class FileLengthClient(FakeQuranFoundationClient):
    def __init__(self, file_duration_ms: int) -> None:
        self.file_duration_ms = file_duration_ms

    def get_external_audio_duration_ms(self, _url: str, *, size_bytes: int) -> int:  # noqa: ARG002
        return self.file_duration_ms


def _prepare(client: FakeQuranFoundationClient, quran_dataset: dict[str, Any]) -> Any:
    return prepare_quran_foundation_recitation(
        client,
        reciter_id=7,
        surah_numbers=[1],
        quran_version=quran_dataset["version"],
    )


@pytest.mark.django_db
def test_timestamps_of_a_longer_recording_are_refused(quran_dataset: dict[str, Any]) -> None:
    # The fake timeline ends at 10 s; a 6.9 s file is the stale Dosari pattern.
    with pytest.raises(QuranFoundationTimelineMismatchError, match="Surah 1 timestamps"):
        _prepare(FileLengthClient(6_900), quran_dataset)


@pytest.mark.django_db
def test_a_file_far_longer_than_its_timestamps_is_refused(
    quran_dataset: dict[str, Any],
) -> None:
    # Ali Jaber surah 3 got another reciter's timeline, 536 s shorter than the file.
    with pytest.raises(QuranFoundationTimelineMismatchError):
        _prepare(FileLengthClient(10_000 + 120_001), quran_dataset)


@pytest.mark.django_db
@pytest.mark.parametrize("file_duration_ms", [7_000, 10_000, 130_000])
def test_padding_and_an_untimed_tail_are_accepted(
    quran_dataset: dict[str, Any],
    file_duration_ms: int,
) -> None:
    prepared = _prepare(FileLengthClient(file_duration_ms), quran_dataset)

    assert prepared.tracks[0].segments[-1].end_ms == 10_000


class PublicTimingsResponse(FakeRangeResponse):
    def __init__(self, payload: dict[str, Any]) -> None:
        super().__init__(json.dumps(payload).encode(), status=200)

    def read(self, _length: int = -1) -> bytes:
        return self._data


def _public_payload(audio_url: str) -> dict[str, Any]:
    return {
        "audio_file": {
            "chapter_id": 1,
            "audio_url": audio_url,
            "timestamps": [
                {"verse_key": "1:1", "timestamp_from": 20, "timestamp_to": 4_600},
                {"verse_key": "1:2", "timestamp_from": 4_650, "timestamp_to": 9_400},
            ],
        }
    }


@pytest.mark.django_db
def test_quran_com_timestamps_replace_stale_ones_for_the_same_file(
    quran_dataset: dict[str, Any],
    monkeypatch: Any,
) -> None:
    urls: list[str] = []

    def fake_urlopen(request: Any, timeout: float) -> PublicTimingsResponse:
        urls.append(request.full_url)
        return PublicTimingsResponse(
            _public_payload("https://download.quranicaudio.com/qdc/test/murattal/1.mp3")
        )

    monkeypatch.setattr("urllib.request.urlopen", fake_urlopen)
    client = FileLengthClient(9_500)
    client.timeout_seconds = 5  # type: ignore[attr-defined]
    source = QuranComTimingsSource(client)  # type: ignore[arg-type]

    prepared = prepare_quran_foundation_recitation(
        source,
        reciter_id=7,
        surah_numbers=[1],
        quran_version=quran_dataset["version"],
        timing_source_name=QURAN_COM_TIMING_SOURCE_NAME,
    )
    result = import_quran_foundation_recitation(
        prepared,
        quran_version=quran_dataset["version"],
        content_version="2026.12.02-production",
        environment_name="production",
        publish=True,
    )

    assert urls == ["https://api.quran.com/api/v4/chapter_recitations/7/1?segments=true"]
    assert [(s.start_ms, s.end_ms) for s in prepared.tracks[0].segments] == [
        (20, 4_600),
        (4_650, 9_400),
    ]
    timing = AudioTimingVersion.objects.get(recitation_edition=result.recitation)
    assert timing.source_name == "Quran.com chapter audio timestamps"


def test_quran_com_timestamps_for_another_file_are_refused(monkeypatch: Any) -> None:
    monkeypatch.setattr(
        "urllib.request.urlopen",
        lambda *_args, **_kwargs: PublicTimingsResponse(
            _public_payload("https://download.quranicaudio.com/qdc/other/murattal/1.mp3")
        ),
    )
    client = FakeQuranFoundationClient()
    client.timeout_seconds = 5  # type: ignore[attr-defined]

    with pytest.raises(QuranFoundationError, match="another audio file"):
        QuranComTimingsSource(client).get_chapter_audio(7, 1)  # type: ignore[arg-type]


def test_quran_com_rate_limit_is_retried(monkeypatch: Any) -> None:
    answers: list[Any] = [
        urllib.error.HTTPError("https://api.quran.com", 403, "Forbidden", {}, None),  # type: ignore[arg-type]
        PublicTimingsResponse(
            _public_payload("https://download.quranicaudio.com/qdc/test/murattal/1.mp3")
        ),
    ]

    def fake_urlopen(request: Any, timeout: float) -> Any:
        answer = answers.pop(0)
        if isinstance(answer, Exception):
            raise answer
        return answer

    monkeypatch.setattr("urllib.request.urlopen", fake_urlopen)
    monkeypatch.setattr(quran_com_timings.time, "sleep", lambda _seconds: None)
    client = FakeQuranFoundationClient()
    client.timeout_seconds = 5  # type: ignore[attr-defined]

    audio = QuranComTimingsSource(client).get_chapter_audio(7, 1)  # type: ignore[arg-type]

    assert audio["timestamps"][0]["timestamp_from"] == 20
    assert answers == []


@pytest.mark.django_db
def test_refresh_keeps_the_published_version_when_qf_timestamps_do_not_fit(
    quran_dataset: dict[str, Any],
    monkeypatch: Any,
) -> None:
    recitation = _complete_qf_recitation(quran_dataset, source_id=174, name="Yasser ad-Dussary")

    def stale_timings(*args: Any, **kwargs: Any) -> bool:
        raise QuranFoundationTimelineMismatchError("Surah 2 timestamps do not match its audio file")

    monkeypatch.setattr(
        "quran_backend.modules.audio.quran_foundation_sync.refresh_recitation_version",
        stale_timings,
    )
    now = datetime(2026, 12, 2, 12, tzinfo=UTC)

    result = refresh_quran_foundation_audio(
        client=SyncOnlyClient(),  # type: ignore[arg-type]
        force=True,
        now=now,
    )

    recitation.refresh_from_db()
    assert recitation.status == "published"
    assert (result.checked, result.changed, result.failures) == (1, 0, 0)
    state = QuranFoundationSyncState.objects.get(source_reciter_id=174)
    assert state.last_error_code == "timeline_mismatch"
    assert state.last_success_at == now


@pytest.mark.django_db
def test_retime_command_publishes_quran_com_timestamps(
    quran_dataset: dict[str, Any],
    monkeypatch: Any,
) -> None:
    recitation = _complete_qf_recitation(quran_dataset, source_id=174, name="Yasser ad-Dussary")
    calls: list[dict[str, Any]] = []

    def fake_refresh(source: Any, **kwargs: Any) -> bool:
        calls.append({"source": source, **kwargs})
        return True

    fake_client = SyncOnlyClient()
    monkeypatch.setattr(
        QuranFoundationClient,
        "from_environment",
        classmethod(lambda _cls: fake_client),
    )
    monkeypatch.setattr(
        "quran_backend.modules.audio.management.commands."
        "retime_quran_foundation_recitation.refresh_recitation_version",
        fake_refresh,
    )
    out = io.StringIO()

    call_command("retime_quran_foundation_recitation", "--reciter-id", "174", stdout=out)

    assert len(calls) == 1
    assert isinstance(calls[0]["source"], QuranComTimingsSource)
    assert calls[0]["source_id"] == 174
    assert calls[0]["recitation"] == recitation
    assert calls[0]["timing_source_name"] == QURAN_COM_TIMING_SOURCE_NAME
    assert "qf-174-murattal: new version published" in out.getvalue()


@pytest.mark.django_db
def test_retime_command_needs_a_published_recitation(monkeypatch: Any) -> None:
    monkeypatch.setattr(
        QuranFoundationClient,
        "from_environment",
        classmethod(lambda _cls: SyncOnlyClient()),
    )

    with pytest.raises(Exception, match="No complete published"):
        call_command("retime_quran_foundation_recitation", "--reciter-id", "158")
