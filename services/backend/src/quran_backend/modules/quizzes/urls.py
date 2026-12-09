from __future__ import annotations

from django.urls import path

from quran_backend.modules.quizzes.api import QuizDocumentView, QuizListView

app_name = "quizzes"

urlpatterns = [
    path("quizzes", QuizListView.as_view(), name="list"),
    path("quizzes/<slug:slug>", QuizDocumentView.as_view(), name="detail"),
]
