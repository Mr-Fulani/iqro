"""Chapter timestamps from quran.com for reciters whose Content API timings are stale.

In December 2026 the Quran.Foundation Content API still served timestamps of an older
recording for some chapter reciters (Yasser ad-Dosari, Ali Jaber), while quran.com's
public API had timestamps that fit the files both APIs link to. The audio URL, file
and reciter metadata still come from the Content API; only the timestamps are swapped.
"""

from __future__ import annotations

import json
import time
import urllib.error
import urllib.request
from typing import Any

from quran_backend.modules.audio.quran_foundation import (
    USER_AGENT,
    QuranFoundationClient,
    QuranFoundationError,
)

QURAN_COM_API_BASE_URL = "https://api.quran.com/api/v4"
QURAN_COM_TIMING_SOURCE_NAME = "Quran.com chapter audio timestamps"
_RETRY_STATUSES = {403, 429, 503}


class QuranComTimingsSource:
    """A Quran.Foundation audio source whose chapter timestamps come from quran.com."""

    def __init__(
        self,
        client: QuranFoundationClient,
        *,
        retry_delay_seconds: float = 5.0,
        attempts: int = 4,
    ) -> None:
        self._client = client
        self._retry_delay_seconds = retry_delay_seconds
        self._attempts = attempts

    def list_chapter_reciters(self, *, language: str = "en") -> list[dict[str, Any]]:
        return self._client.list_chapter_reciters(language=language)

    def get_external_audio_size(self, url: str) -> int:
        return self._client.get_external_audio_size(url)

    def get_external_audio_duration_ms(self, url: str, *, size_bytes: int) -> int:
        return self._client.get_external_audio_duration_ms(url, size_bytes=size_bytes)

    def get_chapter_audio(self, reciter_id: int, chapter_number: int) -> dict[str, Any]:
        audio_file = dict(self._client.get_chapter_audio(reciter_id, chapter_number))
        public = self._public_chapter_audio(reciter_id, chapter_number)
        if (
            public.get("audio_url") != audio_file.get("audio_url")
            or int(public.get("chapter_id", 0)) != chapter_number
        ):
            raise QuranFoundationError(
                f"quran.com links another audio file for reciter {reciter_id}, "
                f"chapter {chapter_number}."
            )
        timestamps = public.get("timestamps")
        if isinstance(timestamps, list):
            # Ali Jaber 19:1 starts at -170 ms: the file has no audio before 0.
            timestamps = [
                {**row, "timestamp_from": max(0, row["timestamp_from"])}
                if isinstance(row, dict)
                and isinstance(row.get("timestamp_from"), int | float)
                and row["timestamp_from"] < 0
                else row
                for row in timestamps
            ]
        audio_file["timestamps"] = timestamps
        return audio_file

    def _public_chapter_audio(self, reciter_id: int, chapter_number: int) -> dict[str, Any]:
        url = (
            f"{QURAN_COM_API_BASE_URL}/chapter_recitations/{reciter_id}/{chapter_number}"
            "?segments=true"
        )
        request = urllib.request.Request(  # noqa: S310 - fixed quran.com HTTPS origin
            url,
            headers={"Accept": "application/json", "User-Agent": USER_AGENT},
        )
        for attempt in range(1, self._attempts + 1):
            try:
                with urllib.request.urlopen(  # noqa: S310 - fixed quran.com HTTPS origin
                    request,
                    timeout=self._client.timeout_seconds,
                ) as response:
                    payload = json.load(response)
                break
            except urllib.error.HTTPError as exc:
                # quran.com answers bursts with 403/429; a pause lets the next try through.
                if exc.code not in _RETRY_STATUSES or attempt == self._attempts:
                    raise QuranFoundationError(
                        f"quran.com request failed with HTTP {exc.code}."
                    ) from exc
            except (OSError, TimeoutError, json.JSONDecodeError) as exc:
                raise QuranFoundationError("quran.com request failed.") from exc
            time.sleep(self._retry_delay_seconds * attempt)
        audio_file = payload.get("audio_file") if isinstance(payload, dict) else None
        if not isinstance(audio_file, dict):
            raise QuranFoundationError(
                f"quran.com returned invalid audio metadata for chapter {chapter_number}."
            )
        return audio_file
