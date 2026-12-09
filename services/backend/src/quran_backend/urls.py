from __future__ import annotations

from collections.abc import Callable
from functools import wraps
from typing import Any

from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.http import Http404, HttpRequest
from django.http.response import HttpResponseBase
from django.urls import include, path
from django.views.decorators.cache import cache_page
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView

from quran_backend.admin_localization import configure_russian_admin

configure_russian_admin()


def docs_only(view: Callable[..., HttpResponseBase]) -> Callable[..., HttpResponseBase]:
    """The schema and Swagger exist only where API_DOCS_ENABLED is on."""

    @wraps(view)
    def guarded(request: HttpRequest, *args: Any, **kwargs: Any) -> HttpResponseBase:
        if not settings.API_DOCS_ENABLED:
            raise Http404
        return view(request, *args, **kwargs)

    return guarded


urlpatterns = [
    path("admin/", admin.site.urls),
    path("", include("quran_backend.modules.share_referrals.urls")),
    path("api/v1/", include("quran_backend.modules.core.urls")),
    path("api/v1/", include("quran_backend.modules.accounts.user_urls")),
    path("api/v1/auth/", include("quran_backend.modules.accounts.urls")),
    path("api/v1/quran/", include("quran_backend.modules.quran.urls")),
    path("api/v1/quran/", include("quran_backend.modules.translations.urls")),
    path("api/v1/quran/", include("quran_backend.modules.tafsirs.urls")),
    path("api/v1/quran/", include("quran_backend.modules.tajweed.urls")),
    path("api/v1/prayer/", include("quran_backend.modules.prayer_times.urls")),
    path("api/v1/", include("quran_backend.modules.prayer_times.profile_urls")),
    path("api/v1/", include("quran_backend.modules.audio.urls")),
    path("api/v1/feedback/", include("quran_backend.modules.feedback.urls")),
    path("api/v1/dua/", include("quran_backend.modules.dua.urls")),
    path("api/v1/", include("quran_backend.modules.dua.personal_urls")),
    path("api/v1/salah/", include("quran_backend.modules.salah.urls")),
    path("api/v1/names/", include("quran_backend.modules.names.urls")),
    path("api/v1/tajweed/", include("quran_backend.modules.tajweed.course_urls")),
    path("api/v1/", include("quran_backend.modules.tajweed.personal_urls")),
    path("api/v1/site/", include("quran_backend.modules.website.urls")),
    path("api/v1/calendar/", include("quran_backend.modules.calendar.urls")),
    path("api/v1/", include("quran_backend.modules.reading.urls")),
    path("api/v1/", include("quran_backend.modules.memorization.urls")),
    path("api/v1/", include("quran_backend.modules.reminders.urls")),
    path("api/v1/", include("quran_backend.modules.announcements.urls")),
    path("api/v1/", include("quran_backend.modules.course_feedback.urls")),
    path("api/v1/", include("quran_backend.modules.courses.urls")),
    path("api/v1/", include("quran_backend.modules.courses.personal_urls")),
    path("api/v1/", include("quran_backend.modules.quizzes.urls")),
    path(
        "api/schema",
        docs_only(
            cache_page(settings.OPENAPI_SCHEMA_CACHE_SECONDS)(SpectacularAPIView.as_view())
            if settings.OPENAPI_SCHEMA_CACHE_SECONDS
            else SpectacularAPIView.as_view()
        ),
        name="openapi-schema",
    ),
    path(
        "api/docs",
        docs_only(SpectacularSwaggerView.as_view(url_name="openapi-schema")),
        name="swagger-ui",
    ),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
