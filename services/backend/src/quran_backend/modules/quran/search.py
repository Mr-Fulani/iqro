"""Search of the published Quran text and of one published translation."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any

from django.conf import settings
from django.db.models import F, Min, Q

from quran_backend.modules.quran.models import Ayah, PublicationStatus
from quran_backend.modules.quran.search_text import (
    arabic_highlights,
    arabic_query_tokens,
    ayah_own_text,
    is_arabic_query,
    translation_highlights,
    translation_query_tokens,
)
from quran_backend.modules.translations.models import AyahTranslation, TranslationEdition
from quran_backend.modules.translations.selectors import published_translation_editions


class QueryTooShortError(Exception):
    """No word of the query is long enough to search for."""


@dataclass(frozen=True)
class QuranSearchPage:
    mode: str
    count: int
    translation: TranslationEdition | None
    results: list[dict[str, Any]]


def _translation_edition(source_id: int | None, language: str) -> TranslationEdition | None:
    editions = published_translation_editions(settings.QURAN_QF_ENV)
    if source_id is not None:
        return editions.filter(source_id=source_id).first()
    return editions.filter(language_code=language).first() if language else None


def _published_ayahs(edition_code: str) -> Any:
    return Ayah.objects.filter(
        surah__edition_version__edition__code=edition_code,
        surah__edition_version__edition__active_version_id=F("surah__edition_version_id"),
        surah__edition_version__status=PublicationStatus.PUBLISHED,
    )


def search_quran(  # noqa: PLR0913
    *,
    query: str,
    edition_code: str,
    language: str,
    translation_source_id: int | None,
    offset: int,
    limit: int,
) -> QuranSearchPage:
    """Ayahs that hold every word of [query], in the order of the Mushaf.

    Arabic letters search the Quran's own text, anywhere in a word; anything
    else searches the translation, from the start of a word.
    """
    arabic = is_arabic_query(query)
    tokens = arabic_query_tokens(query) if arabic else translation_query_tokens(query)
    if not tokens:
        raise QueryTooShortError
    translation = _translation_edition(translation_source_id, language)
    ayahs = _published_ayahs(edition_code)
    meanings: dict[tuple[int, int], str] = {}
    if arabic:
        matched = ayahs
        for token in tokens:
            matched = matched.filter(text_search__contains=token)
        count = matched.count()
        keys = list(
            matched.order_by("surah__number", "number").values_list("surah__number", "number")[
                offset : offset + limit
            ]
        )
    else:
        if translation is None or translation.active_version_id is None:
            return QuranSearchPage("translation", 0, translation, [])
        found = AyahTranslation.objects.filter(edition_version_id=translation.active_version_id)
        for token in tokens:
            found = found.filter(text_search__contains=f" {token}")
        count = found.count()
        rows = list(
            found.order_by("surah_number", "ayah_number").values_list(
                "surah_number", "ayah_number", "text"
            )[offset : offset + limit]
        )
        keys = [(surah, ayah) for surah, ayah, _text in rows]
        meanings = {(surah, ayah): text for surah, ayah, text in rows}
    if not keys:
        return QuranSearchPage("arabic" if arabic else "translation", count, translation, [])

    wanted = Q()
    for surah, ayah in keys:
        wanted |= Q(surah__number=surah, number=ayah)
    texts = {
        (surah, ayah): (text, page)
        for surah, ayah, text, page in ayahs.filter(wanted)
        .annotate(first_page=Min("page_mappings__page__number"))
        .values_list("surah__number", "number", "text_uthmani", "first_page")
    }
    if arabic and translation is not None and translation.active_version_id is not None:
        meanings = {
            (surah, ayah): text
            for surah, ayah, text in AyahTranslation.objects.filter(
                edition_version_id=translation.active_version_id,
                verse_key__in=[f"{surah}:{ayah}" for surah, ayah in keys],
            ).values_list("surah_number", "ayah_number", "text")
        }
    results: list[dict[str, Any]] = []
    for surah, ayah in keys:
        if (surah, ayah) not in texts:
            continue  # a translated ayah the published text does not have
        text, page = texts[(surah, ayah)]
        own_text = ayah_own_text(surah, ayah, text)
        meaning = meanings.get((surah, ayah))
        results.append(
            {
                "verse_key": f"{surah}:{ayah}",
                "surah_number": surah,
                "ayah_number": ayah,
                "page": page,
                "text_uthmani": own_text,
                "arabic_highlights": arabic_highlights(own_text, tokens) if arabic else [],
                "translation": meaning,
                "translation_highlights": (
                    translation_highlights(meaning, tokens) if meaning and not arabic else []
                ),
            }
        )
    return QuranSearchPage("arabic" if arabic else "translation", count, translation, results)
