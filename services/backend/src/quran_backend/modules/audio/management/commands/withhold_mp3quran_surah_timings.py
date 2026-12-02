from __future__ import annotations

from typing import Any

from django.core.exceptions import ValidationError
from django.core.management.base import BaseCommand, CommandError, CommandParser
from django.utils import timezone

from quran_backend.modules.audio.models import RecitationEdition, RecitationPublicationStatus
from quran_backend.modules.audio.mp3quran_timings import withheld_surahs
from quran_backend.modules.audio.surah_timing_withholding import (
    timed_surahs,
    withhold_surah_timings,
)


class Command(BaseCommand):
    help = (
        "Republish MP3Quran readings without the ayah timings of the surahs listed in "
        "WITHHELD_SURAHS; those surahs then play whole. Dry run unless --apply."
    )

    def add_arguments(self, parser: CommandParser) -> None:
        parser.add_argument("--apply", action="store_true", help="Publish the new versions.")

    def handle(self, *args: Any, **options: Any) -> None:  # noqa: ARG002
        found = 0
        for recitation in RecitationEdition.objects.filter(
            status=RecitationPublicationStatus.PUBLISHED, listening_only=False
        ).order_by("code"):
            surahs = timed_surahs(recitation, withheld_surahs(recitation))
            if not surahs:
                continue
            found += 1
            listed = ", ".join(str(number) for number in surahs)
            if not options["apply"]:
                self.stdout.write(f"{recitation.code}: would drop timings of surahs {listed}")
                continue
            try:
                copy = withhold_surah_timings(recitation, surahs, current_time=timezone.now())
            except ValidationError as exc:
                raise CommandError(f"{recitation.code}: {' '.join(exc.messages)}") from exc
            version = copy.version if copy else recitation.version
            self.stdout.write(f"{recitation.code}: surahs {listed} untimed in {version}")
        if not found:
            self.stdout.write("No published reading has timings in withheld surahs.")
