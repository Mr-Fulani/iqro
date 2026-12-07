from __future__ import annotations

from decimal import Decimal
from typing import Any

import pytest
from django.db import connection
from django.test.utils import CaptureQueriesContext
from django.urls import reverse
from rest_framework.test import APIClient

from quran_backend.modules.quran.models import (
    Ayah,
    AyahPageMapping,
    AyahPageRegion,
    MushafPage,
    QuranEdition,
    Surah,
)


@pytest.mark.django_db
def test_edition_list_exposes_only_active_published_version(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    response = api_client.get(reverse("quran:edition-list"))

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["code"] == "madani-hafs"
    assert payload[0]["active_version"]["version"] == "1.0.0"
    assert "status" not in payload[0]["active_version"]


@pytest.mark.django_db
def test_draft_edition_is_not_public(api_client: APIClient) -> None:
    QuranEdition.objects.create(
        code="draft",
        name_ar="مسودة",
        name_en="Draft",
        name_ru="Черновик",
        riwayah="Hafs 'an Asim",
        source_name="Test",
        license_name="Test",
    )

    response = api_client.get(reverse("quran:edition-detail", kwargs={"edition": "draft"}))

    assert response.status_code == 404
    assert response.content_type == "application/problem+json"


@pytest.mark.django_db
def test_surah_list_contains_first_page(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    response = api_client.get(reverse("quran:surah-list", kwargs={"edition": "madani-hafs"}))

    assert response.status_code == 200
    assert response.json()[0]["first_page"] == 1


@pytest.mark.django_db
def test_ayah_detail_contains_stable_reference(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    response = api_client.get(
        reverse(
            "quran:ayah-detail",
            kwargs={"edition": "madani-hafs", "surah": 1, "ayah": 1},
        )
    )

    assert response.status_code == 200
    assert response.json() == {
        "id": str(quran_dataset["first_ayah"].id),
        "edition_code": "madani-hafs",
        "content_version": "1.0.0",
        "surah_number": 1,
        "number": 1,
        "text_uthmani": "بِسْمِ اللَّهِ",
        "juz_number": 1,
        "hizb_number": 1,
        "rub_el_hizb_number": 1,
        "pages": [1],
    }


@pytest.mark.django_db
def test_ayah_pages_do_not_repeat_for_multiline_regions(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    AyahPageRegion.objects.create(
        page=quran_dataset["page"],
        ayah=quran_dataset["first_ayah"],
        reading_order=2,
        polygon=[[0.1, 0.3], [0.9, 0.3], [0.9, 0.4], [0.1, 0.4]],
        x=Decimal("0.1"),
        y=Decimal("0.3"),
        width=Decimal("0.8"),
        height=Decimal("0.1"),
    )

    response = api_client.get(
        reverse(
            "quran:ayah-detail",
            kwargs={"edition": "madani-hafs", "surah": 1, "ayah": 1},
        )
    )

    assert response.status_code == 200
    assert response.json()["pages"] == [1]


@pytest.mark.django_db
def test_ayah_list_page_numbers_do_not_query_per_ayah(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    url = reverse("quran:ayah-list", kwargs={"edition": "madani-hafs", "surah": 1})
    with CaptureQueriesContext(connection) as baseline:
        assert api_client.get(url).status_code == 200

    first_ayah = quran_dataset["first_ayah"]
    second_page = MushafPage.objects.create(
        edition_version=quran_dataset["page"].edition_version,
        number=2,
        image_width=1024,
        image_height=1536,
        checksum_sha256="c" * 64,
    )
    extra_ayahs = [
        Ayah.objects.create(
            surah=first_ayah.surah,
            number=number,
            text_uthmani="ٱلرَّحْمَٰنِ",
            text_search="الرحمن",
            juz_number=1,
            hizb_number=1,
            rub_el_hizb_number=1,
        )
        for number in range(3, 8)
    ]
    AyahPageMapping.objects.bulk_create(
        [AyahPageMapping(page=second_page, ayah=ayah) for ayah in extra_ayahs]
        + [AyahPageMapping(page=second_page, ayah=first_ayah)]
    )

    with CaptureQueriesContext(connection) as expanded:
        response = api_client.get(url)

    assert response.status_code == 200
    pages = {item["number"]: item["pages"] for item in response.json()}
    assert pages[1] == [1, 2]
    assert pages[2] == [1]
    assert pages[7] == [2]
    assert len(expanded) == len(baseline)


@pytest.mark.django_db
def test_edition_ayah_list_is_the_whole_text_in_reading_order(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    first_surah = quran_dataset["first_ayah"].surah
    second_surah = Surah.objects.create(
        edition_version=first_surah.edition_version,
        number=2,
        name_ar="البقرة",
        name_en="Al-Baqarah",
        name_ru="Аль-Бакара",
        revelation_type=first_surah.revelation_type,
        ayah_count=1,
    )
    Ayah.objects.create(
        surah=second_surah,
        number=1,
        text_uthmani="الٓمٓ",
        text_search="الم",
        juz_number=1,
        hizb_number=1,
        rub_el_hizb_number=1,
    )
    url = reverse("quran:edition-ayah-list", kwargs={"edition": "madani-hafs"})
    with CaptureQueriesContext(connection) as baseline:
        response = api_client.get(url)

    assert response.status_code == 200
    rows = response.json()
    assert [(row["surah_number"], row["number"]) for row in rows] == [(1, 1), (1, 2), (2, 1)]
    # Each surah's rows are what its own address answers: the app stores them as such.
    for surah in (1, 2):
        per_surah = api_client.get(
            reverse("quran:ayah-list", kwargs={"edition": "madani-hafs", "surah": surah})
        ).json()
        assert [row for row in rows if row["surah_number"] == surah] == per_surah
    assert response["ETag"]

    Ayah.objects.create(
        surah=second_surah,
        number=2,
        text_uthmani="ذَٰلِكَ",
        text_search="ذلك",
        juz_number=1,
        hizb_number=1,
        rub_el_hizb_number=1,
    )
    with CaptureQueriesContext(connection) as expanded:
        assert len(api_client.get(url).json()) == 4
    assert len(expanded) == len(baseline)


@pytest.mark.django_db
def test_edition_ayah_list_never_exposes_a_draft(api_client: APIClient) -> None:
    QuranEdition.objects.create(
        code="draft",
        name_ar="مسودة",
        name_en="Draft",
        name_ru="Черновик",
        riwayah="Hafs 'an Asim",
        source_name="Test",
        license_name="Test",
    )

    response = api_client.get(reverse("quran:edition-ayah-list", kwargs={"edition": "draft"}))

    assert response.status_code == 200
    assert response.json() == []


@pytest.mark.django_db
@pytest.mark.parametrize("suffix", ["pages/1", "offline-manifest"])
def test_retired_page_endpoints_never_expose_legacy_artwork(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
    suffix: str,
) -> None:
    response = api_client.get(f"/api/v1/quran/editions/madani-hafs/{suffix}")
    assert response.status_code == 410
    assert response.json()["code"] == "mushaf_endpoint_retired"
    assert "assets" not in response.json()
    assert "regions" not in response.json()


@pytest.mark.django_db
def test_quran_api_supports_conditional_etag(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
) -> None:
    url = reverse("quran:edition-list")
    first_response = api_client.get(url)

    second_response = api_client.get(url, headers={"If-None-Match": first_response.headers["ETag"]})

    assert second_response.status_code == 304
    assert second_response.headers["ETag"] == first_response.headers["ETag"]
    assert second_response.headers["Cache-Control"].startswith("public")


@pytest.mark.django_db
@pytest.mark.parametrize(
    ("route_name", "expected"),
    [
        ("quran:juz-list", {"number": 1}),
        ("quran:hizb-list", {"number": 1}),
        (
            "quran:rub-el-hizb-list",
            {"number": 1, "hizb_number": 1, "quarter_number": 1},
        ),
    ],
)
def test_division_navigation_exposes_canonical_boundaries_and_pages(
    api_client: APIClient,
    quran_dataset: dict[str, Any],
    route_name: str,
    expected: dict[str, int],
) -> None:
    response = api_client.get(reverse(route_name, kwargs={"edition": "madani-hafs"}))

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    for key, value in expected.items():
        assert payload[0][key] == value
    assert payload[0]["start_ayah"] == {
        "id": str(quran_dataset["first_ayah"].id),
        "surah": 1,
        "number": 1,
    }
    assert payload[0]["end_ayah"] == {
        "id": str(quran_dataset["second_ayah"].id),
        "surah": 1,
        "number": 2,
    }
    assert payload[0]["start_page"] == 1
    assert payload[0]["end_page"] == 1
