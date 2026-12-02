"""Replace single surahs of a Quran.Foundation recitation with an MP3Quran file and timings.

QF links some surahs to a file whose timestamps belong to another recording, and quran.com
has the same data (December 2026: as-Sudais 4, Abdul Basit murattal 2, al-Ajmy 74,
ash-Shatri 10/17/59). MP3Quran has the same reciter's recording of that surah with timings
made for that very file, so the pair (file + timings) is taken together.
"""

from __future__ import annotations

from collections.abc import Mapping
from typing import Any

from quran_backend.modules.audio.mp3quran_timings import (
    MP3QURAN_AUDIO_HOST,
    Mp3QuranClient,
    Mp3QuranSource,
)
from quran_backend.modules.audio.quran_foundation import QuranFoundationError
from quran_backend.modules.audio.quran_foundation_importer import QuranFoundationAudioSource

HAFS_ARABIC = "حفص"


class Mp3QuranSurahPairs:
    """An audio source whose listed surahs come from MP3Quran readings (surah → read id)."""

    def __init__(
        self,
        base: QuranFoundationAudioSource,
        pairs: Mapping[int, int],
        *,
        mp3quran: Mp3QuranSource | None = None,
    ) -> None:
        self._base = base
        self._pairs = dict(pairs)
        self._mp3quran = mp3quran or Mp3QuranClient()
        self._folders: dict[int, str] | None = None

    def list_chapter_reciters(self, *, language: str = "en") -> list[dict[str, Any]]:
        return self._base.list_chapter_reciters(language=language)

    def get_external_audio_size(self, url: str) -> int:
        return self._base.get_external_audio_size(url)

    def get_external_audio_duration_ms(self, url: str, *, size_bytes: int) -> int:
        return self._base.get_external_audio_duration_ms(url, size_bytes=size_bytes)

    def get_chapter_audio(self, reciter_id: int, chapter_number: int) -> dict[str, Any]:
        read_id = self._pairs.get(chapter_number)
        if read_id is None:
            return self._base.get_chapter_audio(reciter_id, chapter_number)
        timestamps = []
        for row in self._mp3quran.surah_timings(read_id, chapter_number):
            # MP3Quran gives the basmala its own "ayah 0"; it plays with ayah 1.
            if row.get("ayah") in (0, "0"):
                continue
            try:
                timestamps.append(
                    {
                        "verse_key": f"{chapter_number}:{int(row['ayah'])}",
                        "timestamp_from": round(float(row["start_time"])),
                        "timestamp_to": round(float(row["end_time"])),
                    }
                )
            except (KeyError, TypeError, ValueError) as exc:
                raise QuranFoundationError(
                    f"MP3Quran read {read_id} has an invalid timing row in surah {chapter_number}."
                ) from exc
        return {
            "chapter_id": chapter_number,
            "format": "mp3",
            "audio_url": f"{self._folder(read_id)}{chapter_number:03d}.mp3",
            "timestamps": timestamps,
        }

    def _folder(self, read_id: int) -> str:
        if self._folders is None:
            self._folders = {}
            for row in self._mp3quran.timing_reads():
                if HAFS_ARABIC not in str(row.get("rewaya", "")):
                    continue
                folder = str(row.get("folder_url", "")).replace("http://", "https://", 1)
                if folder.startswith(f"https://{MP3QURAN_AUDIO_HOST}/") and folder.endswith("/"):
                    self._folders[int(row["id"])] = folder
        found = self._folders.get(read_id)
        if found is None:
            raise QuranFoundationError(f"MP3Quran has no Hafs timing read {read_id}.")
        return found
