from __future__ import annotations

import uuid
from collections.abc import Iterable

from django.conf import settings
from django.core.cache import cache
from django.db.models import (
    Case,
    Count,
    Exists,
    F,
    IntegerField,
    OuterRef,
    Prefetch,
    Q,
    QuerySet,
    Subquery,
    Sum,
    When,
)

from quran_backend.modules.audio.models import (
    AudioCatalogSettings,
    AudioRendition,
    AudioTimingVersion,
    AudioTrack,
    AudioTrackScope,
    AyahAudioSegment,
    PlayerBackground,
    QuranFoundationAyahRecitation,
    QuranFoundationAyahRecitationChapter,
    RecitationEdition,
    RecitationPublicationStatus,
    Reciter,
)
from quran_backend.modules.quran.models import PublicationStatus, Surah


def public_recitation_base() -> QuerySet[RecitationEdition]:
    """Cheap visibility predicate shared by catalog and playback selectors."""

    complete_surah_catalog = (
        AudioTrack.objects.filter(
            recitation_edition_id=OuterRef("pk"),
            scope=AudioTrackScope.SURAH,
            renditions__is_default=True,
        )
        .values("recitation_edition_id")
        .annotate(surah_count=Count("surah_number", distinct=True))
        .filter(surah_count=114)
    )
    any_surah = AudioTrack.objects.filter(
        recitation_edition_id=OuterRef("pk"),
        scope=AudioTrackScope.SURAH,
        renditions__is_default=True,
    )
    return (
        RecitationEdition.objects.alias(
            has_complete_surah_catalog=Exists(complete_surah_catalog),
            has_any_surah=Exists(any_surah),
        )
        .filter(
            status=RecitationPublicationStatus.PUBLISHED,
            stream_allowed=True,
            reciter__is_active=True,
            quran_edition_version__status=PublicationStatus.PUBLISHED,
        )
        .filter(
            # Listening-only audio plays whole surahs and never maps onto ayahs,
            # so it may be partial and outlives a newer Quran text version.
            Q(listening_only=True, has_any_surah=True)
            | Q(
                listening_only=False,
                has_complete_surah_catalog=True,
                quran_edition_version__edition__active_version_id=F("quran_edition_version_id"),
            )
        )
        .select_related("reciter", "quran_edition_version__edition")
        .order_by("code", "version", "id")
    )


def public_recitations() -> QuerySet[RecitationEdition]:
    """Return visible recitations with catalog summary annotations."""

    expected_ayah_count = (
        Surah.objects.filter(
            edition_version_id=OuterRef("quran_edition_version_id"),
        )
        .values("edition_version_id")
        .annotate(total=Sum("ayah_count"))
        .values("total")[:1]
    )
    catalog_segment_scope = _segment_scope_matches_track(
        track_lookup="tracks__",
        ayah_lookup="tracks__segments__ayah__",
    )
    return (
        public_recitation_base()
        .annotate(
            track_count=Count("tracks", distinct=True),
            surah_track_count=Count(
                "tracks",
                filter=Q(tracks__scope=AudioTrackScope.SURAH),
                distinct=True,
            ),
            timing_segment_count=Count(
                "tracks__segments",
                filter=Q(
                    tracks__timing_version__verified_at__isnull=False,
                    tracks__timing_version__recitation_edition_id=F("id"),
                    tracks__segments__ayah__surah__edition_version_id=F("quran_edition_version_id"),
                    tracks__segments__end_ms__lte=F("tracks__duration_ms"),
                )
                & catalog_segment_scope,
                distinct=True,
            ),
            expected_ayah_count=Subquery(expected_ayah_count),
            timed_ayah_count=Count(
                "tracks__segments__ayah",
                filter=Q(
                    tracks__timing_version__verified_at__isnull=False,
                    tracks__timing_version__recitation_edition_id=F("id"),
                    tracks__segments__ayah__surah__edition_version_id=F("quran_edition_version_id"),
                    tracks__segments__end_ms__lte=F("tracks__duration_ms"),
                )
                & catalog_segment_scope,
                distinct=True,
            ),
        )
        .order_by("code", "version", "id")
    )


RECITATION_SUMMARY_FIELDS = (
    "track_count",
    "surah_track_count",
    "timing_segment_count",
    "expected_ayah_count",
    "timed_ayah_count",
)
RECITATION_SUMMARY_CACHE_KEY = "audio:public-recitation-summaries:v3"
# Matches the public API's max-age, so cached summaries are never staler than
# what clients and the gateway edge cache already serve.
RECITATION_SUMMARY_TTL_SECONDS = 300

RecitationSummary = dict[str, int | list[int]]


def _recitation_summaries(ids: list[uuid.UUID] | None = None) -> dict[str, RecitationSummary]:
    recitations = public_recitations()
    if ids is not None:
        recitations = recitations.filter(id__in=ids)
    summaries: dict[str, RecitationSummary] = {
        str(row["id"]): {field: int(row[field] or 0) for field in RECITATION_SUMMARY_FIELDS}
        for row in recitations.values("id", *RECITATION_SUMMARY_FIELDS)
    }
    surah_numbers: dict[str, list[int]] = {key: [] for key in summaries}
    untimed: dict[str, list[int]] = {key: [] for key in summaries}
    playable = AudioTrack.objects.filter(
        recitation_edition_id__in=[uuid.UUID(key) for key in summaries],
        scope=AudioTrackScope.SURAH,
        renditions__is_default=True,
    ).order_by("surah_number")
    for recitation_id, surah_number, timing_recitation_id, verified_at in playable.values_list(
        "recitation_edition_id",
        "surah_number",
        "timing_version__recitation_edition_id",
        "timing_version__verified_at",
    ):
        if surah_number is None:
            continue
        surah_numbers[str(recitation_id)].append(surah_number)
        if timing_recitation_id != recitation_id or verified_at is None:
            untimed[str(recitation_id)].append(surah_number)
    for key, summary in summaries.items():
        summary["surah_numbers"] = surah_numbers[key]
        summary["untimed_surah_numbers"] = untimed[key]
    return summaries


def ayah_roles_available(*, listening_only: bool, timed_ayahs: int) -> bool:
    """Ayah playback and memorization: offered while any surah has ayah timings.

    Surahs without timings (MP3Quran timed another recording) play whole; clients
    read them from `coverage.untimed_surah_numbers`.
    """
    return not listening_only and timed_ayahs > 0


def forget_recitation_summaries() -> None:
    """Drop cached summaries once a published recitation gains surahs."""
    cache.delete(RECITATION_SUMMARY_CACHE_KEY)


def attach_recitation_summaries(recitations: Iterable[RecitationEdition]) -> None:
    """Set the catalog summary attributes that public_recitations() annotates.

    The annotations aggregate over every track and segment (about a second on
    a realistic catalog), so all public summaries are computed in one query and
    cached; recitations missing from the cache, such as one just published, are
    computed on the spot and added.
    """
    items = list(recitations)
    if not items:
        return
    summaries: dict[str, RecitationSummary] | None = cache.get(RECITATION_SUMMARY_CACHE_KEY)
    if summaries is None:
        summaries = _recitation_summaries()
        cache.set(RECITATION_SUMMARY_CACHE_KEY, summaries, RECITATION_SUMMARY_TTL_SECONDS)
    missing = [item.id for item in items if str(item.id) not in summaries]
    if missing:
        summaries = {**summaries, **_recitation_summaries(missing)}
        cache.set(RECITATION_SUMMARY_CACHE_KEY, summaries, RECITATION_SUMMARY_TTL_SECONDS)
    for item in items:
        for field, value in summaries.get(str(item.id), {}).items():
            setattr(item, field, value)


def timed_recitation_candidates() -> QuerySet[RecitationEdition]:
    """Public recitations with verified ayah timings: the ones that may teach."""

    verified_timings = AudioTimingVersion.objects.filter(
        recitation_edition_id=OuterRef("pk"),
        verified_at__isnull=False,
    )
    return (
        public_recitation_base()
        .filter(listening_only=False)
        .alias(has_verified_timings=Exists(verified_timings))
        .filter(has_verified_timings=True)
    )


def teaching_recitation() -> RecitationEdition | None:
    """The recitation the Mushaf, Memorization and the courses play by default.

    The admin's choice wins while it is public and timed; otherwise the newest
    published version with the configured code; otherwise nothing, and clients
    keep their own fallback rules.
    """

    candidates = timed_recitation_candidates()
    chosen_id = AudioCatalogSettings.objects.values_list(
        "teaching_recitation_id", flat=True
    ).first()
    if chosen_id is not None:
        chosen = candidates.filter(id=chosen_id).first()
        if chosen is not None:
            return chosen
    code = settings.QURAN_TEACHING_RECITATION_CODE
    if not code:
        return None
    return candidates.filter(code=code).order_by("-published_at", "-version", "-id").first()


def full_reciter_ids() -> set[uuid.UUID]:
    """Reciters with a recording that also plays in the Mushaf and Memorization."""
    recitations = list(
        public_recitation_base()
        .filter(listening_only=False)
        .select_related(None)
        .only("id", "reciter_id", "listening_only")
    )
    attach_recitation_summaries(recitations)
    return {
        item.reciter_id
        for item in recitations
        if ayah_roles_available(
            listening_only=item.listening_only,
            timed_ayahs=int(getattr(item, "timed_ayah_count", 0) or 0),
        )
    }


def public_reciters() -> QuerySet[Reciter]:
    public_recitation = public_recitation_base().filter(reciter_id=OuterRef("pk"))
    return (
        Reciter.objects.alias(has_public_recitation=Exists(public_recitation))
        .filter(is_active=True, has_public_recitation=True)
        .order_by("name_en", "code", "id")
    )


# The picker is a short curated strip; bound the payload regardless of admin data.
MAX_PUBLIC_PLAYER_BACKGROUNDS = 24


def public_player_backgrounds() -> QuerySet[PlayerBackground]:
    return (
        PlayerBackground.objects.filter(is_active=True)
        .exclude(image_object_key="")
        .order_by("sort_order", "created_at", "id")[:MAX_PUBLIC_PLAYER_BACKGROUNDS]
    )


def public_quran_foundation_ayah_recitations(
    environment: str,
) -> QuerySet[QuranFoundationAyahRecitation]:
    return (
        QuranFoundationAyahRecitation.objects.filter(
            environment=environment,
            is_available=True,
            quran_edition_version__status=PublicationStatus.PUBLISHED,
            quran_edition_version__edition__active_version_id=F("quran_edition_version_id"),
        )
        .select_related("quran_edition_version__edition")
        .annotate(
            chapter_count=Count("chapters", distinct=True),
            cached_audio_file_count=Sum("chapters__ayah_count"),
        )
        .filter(chapter_count=114, cached_audio_file_count=F("audio_file_count"))
        .order_by("source_id")
    )


def public_quran_foundation_ayah_chapters(
    environment: str,
    source_id: int,
) -> QuerySet[QuranFoundationAyahRecitationChapter]:
    public_recitations = public_quran_foundation_ayah_recitations(environment).filter(
        source_id=source_id
    )
    return (
        QuranFoundationAyahRecitationChapter.objects.filter(
            recitation__in=public_recitations,
        )
        .select_related("recitation__quran_edition_version__edition")
        .order_by("chapter_number")
    )


def public_tracks(recitation_id: uuid.UUID) -> QuerySet[AudioTrack]:
    return (
        AudioTrack.objects.filter(
            recitation_edition__in=public_recitation_base(),
            recitation_edition_id=recitation_id,
            renditions__is_default=True,
        )
        .select_related(
            "recitation_edition",
            "recitation_edition__reciter",
            "recitation_edition__quran_edition_version__edition",
            "timing_version",
        )
        .prefetch_related(
            Prefetch(
                "renditions",
                queryset=ordered_renditions(),
                to_attr="public_renditions",
            )
        )
        .order_by("scope", "surah_number", "juz_number", "id")
    )


def ordered_renditions() -> QuerySet[AudioRendition]:
    quality_order = Case(
        When(quality="economy", then=0),
        When(quality="standard", then=1),
        When(quality="high", then=2),
        default=99,
        output_field=IntegerField(),
    )
    return AudioRendition.objects.order_by(quality_order, "id")


def public_surah_tracks(recitation_id: uuid.UUID, surah_number: int) -> QuerySet[AudioTrack]:
    return (
        public_tracks(recitation_id)
        .filter(
            scope=AudioTrackScope.SURAH,
            surah_number=surah_number,
        )
        .prefetch_related(
            Prefetch(
                "segments",
                queryset=verified_audio_segments().select_related("ayah__surah"),
                to_attr="verified_segments",
            )
        )
    )


def verified_audio_segments() -> QuerySet[AyahAudioSegment]:
    """Ayah timings the public API may hand out.

    Listening-only audio never maps onto ayahs, so its timings stay in the
    database but leave through no public path: surah and ayah playback,
    variants, offline packages, memorization and salah all read them here.
    """
    return (
        AyahAudioSegment.objects.filter(
            track__recitation_edition__listening_only=False,
            track__timing_version__verified_at__isnull=False,
            track__timing_version__recitation_edition_id=F("track__recitation_edition_id"),
            ayah__surah__edition_version_id=F(
                "track__recitation_edition__quran_edition_version_id"
            ),
            end_ms__lte=F("track__duration_ms"),
        )
        .filter(
            _segment_scope_matches_track(
                track_lookup="track__",
                ayah_lookup="ayah__",
            )
        )
        # Word timings are only served for one ayah at a time.
        .defer("word_segments")
        .order_by("start_ms", "id")
    )


def _segment_scope_matches_track(*, track_lookup: str, ayah_lookup: str) -> Q:
    return (
        Q(
            **{
                f"{track_lookup}scope": AudioTrackScope.SURAH,
                f"{ayah_lookup}surah__number": F(f"{track_lookup}surah_number"),
            }
        )
        | Q(
            **{
                f"{track_lookup}scope": AudioTrackScope.JUZ,
                f"{ayah_lookup}juz_number": F(f"{track_lookup}juz_number"),
            }
        )
        | Q(**{f"{track_lookup}scope": AudioTrackScope.FULL})
    )


def public_ayah_segments(
    recitation_id: uuid.UUID,
    surah_number: int,
    ayah_number: int,
) -> QuerySet[AyahAudioSegment]:
    return (
        verified_audio_segments()
        .defer(None)
        .filter(
            track__in=public_surah_tracks(recitation_id, surah_number),
            ayah__surah__number=surah_number,
            ayah__number=ayah_number,
        )
        .select_related(
            "ayah__surah__edition_version",
            "track__timing_version",
            "track__recitation_edition__quran_edition_version__edition",
        )
        .prefetch_related(
            Prefetch(
                "track__renditions",
                queryset=ordered_renditions(),
                to_attr="public_renditions",
            )
        )
        .order_by("start_ms", "id")
    )
