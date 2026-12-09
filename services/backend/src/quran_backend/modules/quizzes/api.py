# Operator-facing text is intentionally Russian.
# ruff: noqa: RUF001
"""Public read-only API of the «Викторина» section (docs/courses/quiz.md, «API»).

A quiz is visible on a language only while it is not hidden and its live
release has a document on that language. Its course and the lessons of its
questions are named only while they are published on that language.
"""

from __future__ import annotations

from typing import Any

from django.db.models import F, QuerySet
from drf_spectacular.utils import OpenApiResponse, extend_schema
from rest_framework import serializers
from rest_framework.exceptions import NotFound
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from quran_backend.modules.core.public_api import PublicReadOnlyViewMixin
from quran_backend.modules.courses.api import (
    BAD_LANGUAGE,
    LANGUAGE_PARAMETER,
    CourseNoteBlockSerializer,
    course_language,
    visible_documents,
)
from quran_backend.modules.quizzes.models import QUIZ_LANGUAGES, QuizDocument, QuizReleaseStatus

NOT_FOUND = "Такой викторины нет."


class QuizCourseSerializer(serializers.Serializer[Any]):
    slug = serializers.SlugField()
    title = serializers.CharField()


class QuizCardSerializer(serializers.Serializer[Any]):
    slug = serializers.SlugField()
    version = serializers.CharField()
    title = serializers.CharField()
    summary = serializers.CharField(allow_blank=True)
    question_count = serializers.IntegerField()
    minutes = serializers.IntegerField()
    course = QuizCourseSerializer(allow_null=True)
    published_at = serializers.DateTimeField()


class QuizListSerializer(serializers.Serializer[Any]):
    language = serializers.ChoiceField(choices=QUIZ_LANGUAGES)
    quizzes = QuizCardSerializer(many=True)


class QuizOptionSerializer(serializers.Serializer[Any]):
    key = serializers.CharField()
    text = serializers.CharField()
    dir = serializers.ChoiceField(choices=["ltr", "rtl"])


class QuizLessonSerializer(serializers.Serializer[Any]):
    course = serializers.SlugField()
    slug = serializers.SlugField()
    title = serializers.CharField()


class QuizQuestionSerializer(serializers.Serializer[Any]):
    key = serializers.CharField(help_text="Постоянный ключ вопроса (UUID).")
    kind = serializers.ChoiceField(choices=["single", "true_false"])
    keep_order = serializers.BooleanField()
    prompt = serializers.CharField()
    dir = serializers.ChoiceField(choices=["ltr", "rtl"])
    options = QuizOptionSerializer(many=True)
    correct = serializers.CharField(help_text="key верного варианта.")
    explanation = CourseNoteBlockSerializer(many=True)
    source = serializers.CharField()  # type: ignore[assignment]
    lesson = QuizLessonSerializer(
        allow_null=True, help_text="Тема для «Подробнее в теме», только опубликованная."
    )


class QuizHeaderSerializer(serializers.Serializer[Any]):
    slug = serializers.SlugField()
    version = serializers.CharField()
    language = serializers.ChoiceField(choices=QUIZ_LANGUAGES)
    languages = serializers.ListField(child=serializers.ChoiceField(choices=QUIZ_LANGUAGES))
    title = serializers.CharField()
    summary = serializers.CharField(allow_blank=True)
    course = QuizCourseSerializer(allow_null=True)
    published_at = serializers.DateTimeField()
    checksum_sha256 = serializers.CharField()


class QuizDocumentSerializer(serializers.Serializer[Any]):
    schema_version = serializers.IntegerField()
    quiz = QuizHeaderSerializer()
    questions = QuizQuestionSerializer(many=True)


def visible_quizzes(language: str) -> QuerySet[QuizDocument]:
    return QuizDocument.objects.filter(
        language=language,
        release__status=QuizReleaseStatus.PUBLISHED,
        release__quiz__live_release=F("release"),
        release__quiz__hidden_at__isnull=True,
    ).select_related("release", "release__quiz")


class PublishedCourses:
    """The courses visible on one language: their titles and lesson titles, read once."""

    def __init__(self, language: str) -> None:
        self.language = language
        self._titles: dict[str, str] | None = None
        self._lessons: dict[str, dict[str, str]] = {}

    def course(self, slug: str) -> dict[str, str] | None:
        if self._titles is None:
            self._titles = {
                document.release.course.slug: document.card["title"]
                for document in visible_documents(self.language).defer("payload")
            }
        if not slug or slug not in self._titles:
            return None
        return {"slug": slug, "title": self._titles[slug]}

    def lesson(self, course: str, slug: str) -> dict[str, str] | None:
        if not slug or self.course(course) is None:
            return None
        if course not in self._lessons:
            document = visible_documents(self.language).filter(release__course__slug=course).first()
            lessons = document.payload["lessons"] if document else []
            self._lessons[course] = {lesson["slug"]: lesson["title"] for lesson in lessons}
        title = self._lessons[course].get(slug)
        return {"course": course, "slug": slug, "title": title} if title else None


def _published_at(document: QuizDocument) -> str:
    published_at = document.release.published_at
    assert published_at is not None  # a published release always has the date
    return published_at.isoformat()


def public_card(document: QuizDocument, courses: PublishedCourses) -> dict[str, Any]:
    card = dict(document.card)
    course_slug = card.pop("course_slug")
    return {
        **card,
        "course": courses.course(course_slug),
        "published_at": _published_at(document),
    }


def public_document(document: QuizDocument, courses: PublishedCourses) -> dict[str, Any]:
    payload = document.payload
    quiz = dict(payload["quiz"])
    course_slug = quiz.pop("course_slug")
    questions = []
    for question in payload["questions"]:
        item = dict(question)
        lesson_slug = item.pop("lesson_slug")
        item["lesson"] = courses.lesson(course_slug, lesson_slug)
        questions.append(item)
    return {
        **payload,
        "quiz": {
            **quiz,
            "course": courses.course(course_slug),
            "published_at": _published_at(document),
            "checksum_sha256": document.checksum_sha256,
        },
        "questions": questions,
    }


class QuizListView(PublicReadOnlyViewMixin, APIView):
    @extend_schema(
        tags=["quizzes"],
        operation_id="quizzes_list",
        parameters=[LANGUAGE_PARAMETER],
        responses={200: QuizListSerializer, 400: BAD_LANGUAGE},
        description="Видимые викторины с выпуском на этом языке, по порядку раздела.",
    )
    def get(self, request: Request) -> Response:
        language = course_language(request)
        courses = PublishedCourses(language)
        documents = sorted(
            visible_quizzes(language).defer("payload"),
            key=lambda document: (document.release.quiz.position, document.card["title"]),
        )
        return Response(
            {
                "language": language,
                "quizzes": [public_card(document, courses) for document in documents],
            }
        )


class QuizDocumentView(PublicReadOnlyViewMixin, APIView):
    @extend_schema(
        tags=["quizzes"],
        operation_id="quizzes_document",
        parameters=[LANGUAGE_PARAMETER],
        responses={
            200: QuizDocumentSerializer,
            400: BAD_LANGUAGE,
            404: OpenApiResponse(
                description=f"«{NOT_FOUND}» Викторины нет, она скрыта или нет выпуска на языке."
            ),
        },
        description="Документ опубликованного выпуска викторины на этом языке.",
    )
    def get(self, request: Request, slug: str) -> Response:
        language = course_language(request)
        document = visible_quizzes(language).filter(release__quiz__slug=slug).first()
        if document is None:
            raise NotFound(NOT_FOUND)
        return Response(public_document(document, PublishedCourses(language)))
