"""The method a new user starts with, by the country of the chosen place.

The catalog publishes this table, and the site and the app read it from there:
one copy, so the three never disagree. A client knows the country from the city
it took from the city search, or else from the IANA timezone of the place, so
the table also carries the timezones of the listed countries.

The sources of every row are in docs/prayer-regional-defaults.md. A row is a
default only: the user's own choice always wins.
"""

from __future__ import annotations

import importlib.resources
from decimal import Decimal
from functools import lru_cache
from typing import Any, Final

FALLBACK_METHOD_CODE: Final = "muslim-world-league"

COUNTRY_METHOD_CODES: Final[dict[str, str]] = {
    "TR": "diyanet",
    "SA": "umm-al-qura",
    "EG": "egyptian",
    "PK": "karachi",
    "IN": "karachi",
    "BD": "karachi",
    "AF": "karachi",
    "AE": "dubai",
    "KW": "kuwait",
    "QA": "qatar",
    "US": "north-america",
    "CA": "north-america",
    "GB": "moonsighting-committee",
    "KZ": "kazakhstan",
    "RU": "russia",
}

# The Asr rule that comes with a method, where its authority does not use the
# standard one. It is a starting value like the method itself: a client applies
# it when the method changes and the user has not set Asr by hand.
METHOD_ASR_METHODS: Final[dict[str, str]] = {"kazakhstan": "hanafi"}


# Under the twilight-angle rule Isha is no later than isha_angle / 60 of the night
# after sunset. Where an authority sets the summer Isha apart from its angle, the
# method carries that part of the night here, and the catalog publishes it as
# parameters.isha.twilight_portion. DUM RF: 15° and, in summer, between 0.25 and
# 0.30 of the night month by month; 0.30 is never earlier than its tables.
METHOD_ISHA_TWILIGHT_PORTIONS: Final[dict[str, Decimal]] = {"russia": Decimal("0.30")}


def _tzdata_lines(name: str) -> list[str]:
    resource = importlib.resources.files("tzdata.zoneinfo").joinpath(name)
    return resource.read_text(encoding="utf-8").splitlines()


@lru_cache(maxsize=1)
def timezone_countries() -> dict[str, str]:
    """IANA timezone name → ISO country, for the countries of the table.

    `zone.tab` of the pinned tzdata names one country per timezone. Older names
    that phones and browsers still report (Asia/Calcutta, Asia/Istanbul,
    US/Eastern) are links in `tzdata.zi` and take the country of their target.
    """

    countries: dict[str, str] = {}
    for line in _tzdata_lines("zone.tab"):
        if line.startswith("#"):
            continue
        fields = line.split("\t")
        if len(fields) >= 3:
            countries[fields[2].strip()] = fields[0]
    for line in _tzdata_lines("tzdata.zi"):
        fields = line.split()
        if len(fields) == 3 and fields[0] == "L" and fields[1] in countries:
            countries.setdefault(fields[2], countries[fields[1]])
    return {
        name: country
        for name, country in sorted(countries.items())
        if country in COUNTRY_METHOD_CODES
    }


def regional_defaults_snapshot(available_codes: set[str]) -> dict[str, Any]:
    """The table as the catalog publishes it, without methods the catalog lacks."""

    countries = {
        country: code
        for country, code in sorted(COUNTRY_METHOD_CODES.items())
        if code in available_codes
    }
    return {
        "fallback": FALLBACK_METHOD_CODE,
        "countries": countries,
        "asr_methods": {
            code: asr for code, asr in sorted(METHOD_ASR_METHODS.items()) if code in available_codes
        },
        "timezones": {
            name: country for name, country in timezone_countries().items() if country in countries
        },
    }
