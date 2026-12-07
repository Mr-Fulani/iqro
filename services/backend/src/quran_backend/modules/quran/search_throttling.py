from __future__ import annotations

import hashlib
import hmac
from typing import Any

from django.conf import settings
from rest_framework.exceptions import Throttled
from rest_framework.request import Request

from quran_backend.modules.core.throttling import AtomicFixedWindowRateThrottle


class QuranSearchRateLimitExceeded(Throttled):
    default_detail = "Quran search rate limit exceeded. Retry later."
    default_code = "quran_search_rate_limited"


class QuranSearchRateThrottle(AtomicFixedWindowRateThrottle):
    """Bound public text search without retaining its IP or query as cache data."""

    scope = "quran_search"

    def get_cache_key(self, request: Request, view: Any) -> str | None:  # noqa: ARG002
        digest = hmac.new(
            str(settings.SECRET_KEY).encode(),
            f"quran-search\x00{self.get_ident(request)}".encode(),
            hashlib.sha256,
        ).hexdigest()
        return self.cache_format % {"scope": self.scope, "ident": digest}
