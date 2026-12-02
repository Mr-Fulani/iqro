"""Publish a recitation again without the ayah timings of some surahs.

MP3Quran measured some surahs of a reading on another recording than the file it
serves (December 2026: Hasan Saleh 23, 24, 42-44 and more). Those timings start ayahs
mid-ayah. No other source exists, so the surah keeps its audio and loses its ayah
timeline: clients play it whole and offer ayah playback and memorization only in
the timed surahs. Published rows are immutable, so this appends a new version
(same code, tracks, files and remaining timings) and withdraws the old one, like a
Quran.Foundation refresh.
"""

from __future__ import annotations

import uuid
from collections.abc import Iterable
from datetime import datetime

from django.core.exceptions import ValidationError
from django.db import transaction
from django.db.models import F

from quran_backend.modules.audio.catalog_republication import _fields
from quran_backend.modules.audio.models import (
    AudioRendition,
    AudioTimingVersion,
    AudioTrack,
    AudioTrackScope,
    AyahAudioSegment,
    RecitationEdition,
    RecitationPublicationStatus,
)
from quran_backend.modules.audio.selectors import forget_recitation_summaries
from quran_backend.modules.core.content_revalidation import enqueue_audio_content_change


def hand_over_memorization_plans(
    old: RecitationEdition,
    new: RecitationEdition,
    *,
    current_time: datetime,
) -> int:
    """Move plans to the new version so installed apps do not ask for a reciter again.

    The revision bump makes devices fetch the plan again. A plan whose range is no
    longer timed in the new version keeps working: its surah plays whole.
    """
    return old.memorization_plans.update(
        recitation=new,
        revision=F("revision") + 1,
        updated_at=current_time,
    )


def timed_surahs(recitation: RecitationEdition, surahs: Iterable[int]) -> list[int]:
    """The given surahs that still have ayah timings in this recitation."""
    numbers = AudioTrack.objects.filter(
        recitation_edition=recitation,
        scope=AudioTrackScope.SURAH,
        surah_number__in=list(surahs),
        timing_version__isnull=False,
    ).values_list("surah_number", flat=True)
    return sorted(number for number in numbers if number is not None)


@transaction.atomic
def withhold_surah_timings(
    recitation: RecitationEdition,
    surahs: Iterable[int],
    *,
    current_time: datetime,
) -> RecitationEdition | None:
    """Publish a copy without the timings of `surahs`; None when nothing is left to remove."""
    original = RecitationEdition.objects.select_for_update().get(pk=recitation.pk)
    if original.status != RecitationPublicationStatus.PUBLISHED:
        raise ValidationError("Only a published recitation can lose surah timings.")
    withheld = set(timed_surahs(original, surahs))
    if not withheld:
        return None
    tracks = list(original.tracks.order_by("id"))
    if AudioRendition.objects.filter(track__in=tracks, object_key__isnull=False).exists():
        # Object keys are unique per rendition; copying them needs a media-reuse design.
        raise ValidationError("Managed audio files cannot be republished this way.")
    if not any(
        track.timing_version_id is not None and track.surah_number not in withheld
        for track in tracks
    ):
        raise ValidationError("At least one surah must keep its ayah timings.")

    copy = RecitationEdition(
        **_fields(original, "version", "status", "published_at"),
        version=f"{current_time:%Y.%m.%d-%H%M%S}-untimed",
    )
    copy.save()
    timing_map: dict[uuid.UUID, uuid.UUID] = {}
    for timing in original.timing_versions.filter(
        pk__in={t.timing_version_id for t in tracks if t.surah_number not in withheld}
    ):
        cloned = AudioTimingVersion(
            **_fields(timing, "recitation_edition"), recitation_edition=copy
        )
        cloned.save()
        timing_map[timing.pk] = cloned.pk
    copies = [
        AudioTrack(
            **_fields(track, "recitation_edition", "timing_version"),
            recitation_edition=copy,
            timing_version_id=(
                None
                if track.surah_number in withheld or track.timing_version_id is None
                else timing_map[track.timing_version_id]
            ),
        )
        for track in tracks
    ]
    AudioTrack.objects.bulk_create(copies, batch_size=200)
    track_map = {old.pk: new.pk for old, new in zip(tracks, copies, strict=True)}
    AudioRendition.objects.bulk_create(
        [
            AudioRendition(**_fields(rendition, "track"), track_id=track_map[rendition.track_id])
            for rendition in AudioRendition.objects.filter(track__in=tracks)
        ],
        batch_size=200,
    )
    AyahAudioSegment.objects.bulk_create(
        [
            AyahAudioSegment(**_fields(segment, "track"), track_id=track_map[segment.track_id])
            for segment in AyahAudioSegment.objects.filter(track__in=tracks)
            .exclude(track__surah_number__in=withheld)
            .order_by("id")
        ],
        batch_size=1000,
    )
    # The normal publication gate re-checks files, rights and every copied timeline.
    copy.publish()
    copy.save()
    original.withdraw()
    original.save(update_fields=["status", "updated_at"])
    hand_over_memorization_plans(original, copy, current_time=current_time)

    def announce() -> None:
        forget_recitation_summaries()
        enqueue_audio_content_change(
            action="withdrawn",
            recitation_id=original.id,
            reciter_id=original.reciter_id,
            version=original.version,
        )
        enqueue_audio_content_change(
            action="published",
            recitation_id=copy.id,
            reciter_id=copy.reciter_id,
            version=copy.version,
        )

    transaction.on_commit(announce)
    return copy
