from __future__ import annotations

import argparse
from collections import defaultdict
from typing import Any

from django.core.management.base import BaseCommand, CommandError, CommandParser
from django.utils import timezone

from quran_backend.modules.audio.mp3quran_surah_pairs import Mp3QuranSurahPairs
from quran_backend.modules.audio.mp3quran_timings import Mp3QuranTimingError
from quran_backend.modules.audio.quran_com_timings import (
    QURAN_COM_TIMING_SOURCE_NAME,
    QuranComTimingsSource,
)
from quran_backend.modules.audio.quran_foundation import (
    QuranFoundationClient,
    QuranFoundationError,
)
from quran_backend.modules.audio.quran_foundation_importer import (
    QF_TIMING_SOURCE_NAME,
    QuranFoundationAudioSource,
)
from quran_backend.modules.audio.quran_foundation_sync import (
    latest_complete_qf_recitations,
    refresh_recitation_version,
)


def _surah_pair(value: str) -> tuple[int, list[int], int]:
    try:
        reciter, surah_list, read = value.split(":")
        surahs = [int(part) for part in surah_list.split(",")]
        reciter_id, read_id = int(reciter), int(read)
    except ValueError as exc:
        raise argparse.ArgumentTypeError(
            "expected RECITER:SURAH[,SURAH...]:READ, e.g. 3:3,4:54"
        ) from exc
    if not all(1 <= surah <= 114 for surah in surahs):
        raise argparse.ArgumentTypeError("surah must be between 1 and 114")
    return reciter_id, surahs, read_id


class Command(BaseCommand):
    help = (
        "Publish a new version of a Quran.Foundation recitation with corrected timestamps, "
        "after checking every surah against its audio file."
    )

    def add_arguments(self, parser: CommandParser) -> None:
        parser.add_argument(
            "--reciter-id",
            action="append",
            type=int,
            dest="reciter_ids",
            default=[],
            help="Take all timestamps from quran.com (174 Yasser ad-Dosari, 158 Ali Jaber).",
        )
        parser.add_argument(
            "--mp3quran-surah",
            action="append",
            type=_surah_pair,
            dest="surah_pairs",
            default=[],
            metavar="RECITER:SURAH[,SURAH...]:READ",
            help="Replace these surahs with the files and timings of MP3Quran reading READ.",
        )

    def handle(self, *args: Any, **options: Any) -> None:  # noqa: ARG002
        pairs: dict[int, dict[int, int]] = defaultdict(dict)
        for reciter_id, surahs, read_id in options["surah_pairs"]:
            for surah in surahs:
                pairs[reciter_id][surah] = read_id
        quran_com = set(options["reciter_ids"])
        if not quran_com and not pairs:
            raise CommandError("Give --reciter-id or --mp3quran-surah.")
        try:
            client = QuranFoundationClient.from_environment()
            environment = client.environment.name
            published = dict(latest_complete_qf_recitations(environment))
            for reciter_id in sorted(quran_com | set(pairs)):
                recitation = published.get(reciter_id)
                if recitation is None:
                    raise QuranFoundationError(
                        f"No complete published Quran.Foundation recitation for {reciter_id}."
                    )
                source: QuranFoundationAudioSource = client
                names = [QF_TIMING_SOURCE_NAME]
                if reciter_id in quran_com:
                    source = QuranComTimingsSource(client)
                    names = [QURAN_COM_TIMING_SOURCE_NAME]
                if reciter_id in pairs:
                    source = Mp3QuranSurahPairs(source, pairs[reciter_id])
                    numbers = sorted(pairs[reciter_id])
                    surahs = (
                        "surahs " + ", ".join(str(number) for number in numbers)
                        if len(numbers) <= 20
                        else f"{len(numbers)} surahs"
                    )
                    names.append(f"MP3Quran ayat_timing for {surahs}")
                changed = refresh_recitation_version(
                    source,
                    source_id=reciter_id,
                    recitation=recitation,
                    current_time=timezone.now(),
                    environment=environment,
                    timing_source_name="; ".join(names)[:255],
                )
                self.stdout.write(
                    f"{recitation.code}: "
                    + ("new version published" if changed else "timings already current")
                )
        except (QuranFoundationError, Mp3QuranTimingError) as exc:
            raise CommandError(str(exc)) from exc
