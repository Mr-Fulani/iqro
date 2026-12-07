from __future__ import annotations

from typing import Any, NoReturn

from drf_spectacular.utils import OpenApiResponse, extend_schema
from rest_framework import serializers, status
from rest_framework.exceptions import ValidationError
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from quran_backend.modules.core.privacy import PRIVATE_NO_STORE_CACHE_CONTROL
from quran_backend.modules.core.public_api import PublicReadOnlyViewMixin
from quran_backend.modules.quran.search import QueryTooShortError, search_quran
from quran_backend.modules.quran.search_throttling import (
    QuranSearchRateLimitExceeded,
    QuranSearchRateThrottle,
)

MAX_PAGE = 500


class QuranSearchQuerySerializer(serializers.Serializer[Any]):
    q = serializers.CharField(
        max_length=100,
        help_text=(
            "Words to find. Arabic letters search the Quran's text whatever its vowel "
            "marks and spelling of alif, hamza and ta marbuta; anything else searches "
            "the translation from the start of a word, ignoring case and diacritics."
        ),
    )
    language = serializers.RegexField(
        r"^[a-z]{2}$",
        required=False,
        default="",
        help_text="Interface language: picks the translation when none is given.",
    )
    translation = serializers.IntegerField(
        required=False,
        min_value=1,
        help_text="Source id of the translation to search and to show.",
    )
    page = serializers.IntegerField(required=False, default=1, min_value=1, max_value=MAX_PAGE)
    page_size = serializers.IntegerField(required=False, default=20, min_value=1, max_value=50)


class QuranSearchTranslationSerializer(serializers.Serializer[Any]):
    source_id = serializers.IntegerField()
    name = serializers.CharField()
    language_code = serializers.CharField()


class QuranSearchResultSerializer(serializers.Serializer[Any]):
    verse_key = serializers.CharField()
    surah_number = serializers.IntegerField()
    ayah_number = serializers.IntegerField()
    page = serializers.IntegerField(allow_null=True)
    text_uthmani = serializers.CharField(
        help_text="The ayah without the basmala written before most first ayahs."
    )
    arabic_highlights = serializers.ListField(
        child=serializers.ListField(child=serializers.IntegerField(), min_length=2, max_length=2),
        help_text="[start, end) of the found words in text_uthmani, in UTF-16 units.",
    )
    translation = serializers.CharField(allow_null=True)
    translation_highlights = serializers.ListField(
        child=serializers.ListField(child=serializers.IntegerField(), min_length=2, max_length=2),
        help_text="[start, end) of the found words in translation, in UTF-16 units.",
    )


class QuranSearchResponseSerializer(serializers.Serializer[Any]):
    mode = serializers.ChoiceField(choices=["arabic", "translation"])
    count = serializers.IntegerField()
    page = serializers.IntegerField()
    page_size = serializers.IntegerField()
    has_next = serializers.BooleanField()
    translation = QuranSearchTranslationSerializer(allow_null=True)
    results = QuranSearchResultSerializer(many=True)


@extend_schema(tags=["quran"])
class QuranSearchView(PublicReadOnlyViewMixin, APIView):
    throttle_classes = (QuranSearchRateThrottle,)

    @extend_schema(
        parameters=[QuranSearchQuerySerializer],
        responses={
            status.HTTP_200_OK: QuranSearchResponseSerializer,
            status.HTTP_400_BAD_REQUEST: OpenApiResponse(
                description="Query validation failed, or no word has two letters."
            ),
            status.HTTP_429_TOO_MANY_REQUESTS: OpenApiResponse(
                description="Quran search rate limit exceeded."
            ),
        },
    )
    def get(self, request: Request, edition: str) -> Response:
        query = QuranSearchQuerySerializer(data=request.query_params)
        query.is_valid(raise_exception=True)
        page = query.validated_data["page"]
        page_size = query.validated_data["page_size"]
        try:
            found = search_quran(
                query=query.validated_data["q"],
                edition_code=edition,
                language=query.validated_data["language"],
                translation_source_id=query.validated_data.get("translation"),
                offset=(page - 1) * page_size,
                limit=page_size,
            )
        except QueryTooShortError:
            raise ValidationError(
                {"q": "Type at least two letters of a word."}, code="query_too_short"
            ) from None
        translation = found.translation
        return Response(
            {
                "mode": found.mode,
                "count": found.count,
                "page": page,
                "page_size": page_size,
                "has_next": page * page_size < found.count,
                "translation": translation
                and {
                    "source_id": translation.source_id,
                    "name": translation.name,
                    "language_code": translation.language_code,
                },
                "results": found.results,
            }
        )

    def throttled(self, request: Request, wait: float | None) -> NoReturn:  # noqa: ARG002
        raise QuranSearchRateLimitExceeded(wait=wait)

    def finalize_response(
        self,
        request: Request,
        response: Response,
        *args: Any,
        **kwargs: Any,
    ) -> Response:
        response = super().finalize_response(request, response, *args, **kwargs)
        if response.status_code == status.HTTP_429_TOO_MANY_REQUESTS:
            response["Cache-Control"] = PRIVATE_NO_STORE_CACHE_CONTROL
            response["Pragma"] = "no-cache"
            response["Expires"] = "0"
        return response
