from __future__ import annotations

from typing import Any

from django.core.management.base import BaseCommand, CommandError, CommandParser
from django.utils import timezone

from quran_backend.modules.audio.quran_com_timings import (
    QURAN_COM_TIMING_SOURCE_NAME,
    QuranComTimingsSource,
)
from quran_backend.modules.audio.quran_foundation import (
    QuranFoundationClient,
    QuranFoundationError,
)
from quran_backend.modules.audio.quran_foundation_sync import (
    latest_complete_qf_recitations,
    refresh_recitation_version,
)


class Command(BaseCommand):
    help = (
        "Publish a new version of a Quran.Foundation recitation with chapter timestamps "
        "from quran.com, after checking every surah against its audio file."
    )

    def add_arguments(self, parser: CommandParser) -> None:
        parser.add_argument(
            "--reciter-id",
            action="append",
            type=int,
            dest="reciter_ids",
            required=True,
            help="Quran.Foundation chapter-reciter ID (174 Yasser ad-Dosari, 158 Ali Jaber).",
        )

    def handle(self, *args: Any, **options: Any) -> None:  # noqa: ARG002
        try:
            client = QuranFoundationClient.from_environment()
            environment = client.environment.name
            published = dict(latest_complete_qf_recitations(environment))
            source = QuranComTimingsSource(client)
            for reciter_id in options["reciter_ids"]:
                recitation = published.get(reciter_id)
                if recitation is None:
                    raise QuranFoundationError(
                        f"No complete published Quran.Foundation recitation for {reciter_id}."
                    )
                changed = refresh_recitation_version(
                    source,
                    source_id=reciter_id,
                    recitation=recitation,
                    current_time=timezone.now(),
                    environment=environment,
                    timing_source_name=QURAN_COM_TIMING_SOURCE_NAME,
                )
                self.stdout.write(
                    f"{recitation.code}: "
                    + ("new version published" if changed else "timings already current")
                )
        except QuranFoundationError as exc:
            raise CommandError(str(exc)) from exc
