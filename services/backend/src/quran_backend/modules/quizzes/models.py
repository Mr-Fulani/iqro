# Operator-facing text is intentionally Russian.
"""«Викторина»: questions to check oneself, written in the admin, released like courses.

A quiz lives on its own; it may name a course by slug (no foreign key: the two
have separate life cycles). Students get the published release of a quiz, an
immutable snapshot with a document per language (docs/courses/quiz.md,
docs/courses/plan.md 6.3).
"""

from __future__ import annotations

from django.conf import settings
from django.core.exceptions import ValidationError
from django.core.validators import MaxLengthValidator
from django.db import models

from quran_backend.modules.audio.validators import validate_sha256
from quran_backend.modules.core.models import BaseModel
from quran_backend.modules.courses.models import COURSE_LANGUAGES, CourseReleaseStatus

QUIZ_LANGUAGES = COURSE_LANGUAGES
RESERVED_SLUGS = frozenset({"new", "preview", "events"})
MAX_EXPLANATION_CHARS = 1500
MIN_OPTIONS, MAX_OPTIONS = 2, 6

# The release statuses and their labels are the courses' ones.
QuizReleaseStatus = CourseReleaseStatus


def validate_quiz_slug(value: str) -> None:
    if value in RESERVED_SLUGS:
        raise ValidationError(f"Адрес «{value}» занят разделом сайта. Выберите другой.")


class Quiz(BaseModel):
    slug = models.SlugField(max_length=64, unique=True, validators=[validate_quiz_slug])
    position = models.PositiveSmallIntegerField(
        default=100, help_text="Меньшее число выводится в разделе раньше."
    )
    course_slug = models.SlugField(
        max_length=64,
        blank=True,
        help_text="Адрес курса, если викторина к нему относится: тогда на странице курса "
        "появится «Проверить себя».",
    )
    title_ru = models.CharField(max_length=120, blank=True)
    title_en = models.CharField(max_length=120, blank=True)
    title_ar = models.CharField(max_length=120, blank=True)
    title_tr = models.CharField(max_length=120, blank=True)
    summary_ru = models.CharField(max_length=300, blank=True)
    summary_en = models.CharField(max_length=300, blank=True)
    summary_ar = models.CharField(max_length=300, blank=True)
    summary_tr = models.CharField(max_length=300, blank=True)
    live_release = models.ForeignKey(
        "QuizRelease",
        null=True,
        blank=True,
        on_delete=models.PROTECT,
        related_name="+",
        editable=False,
    )
    hidden_at = models.DateTimeField(null=True, blank=True, editable=False)
    hidden_reason = models.CharField(max_length=300, blank=True, editable=False)
    revision = models.PositiveIntegerField(default=1)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="+",
        editable=False,
    )

    class Meta:
        db_table = "quiz"
        ordering = ("position", "title_ru")
        permissions = [
            ("sign_quiz", "Может подписывать религиозную проверку викторин"),
            ("publish_quiz", "Может публиковать, скрывать и откатывать викторины"),
        ]

    def __str__(self) -> str:
        return self.title_ru or self.slug

    def text(self, field: str, language: str) -> str:
        return str(getattr(self, f"{field}_{language}"))


class QuizQuestionKind(models.TextChoices):
    SINGLE = "single", "Один верный ответ"
    TRUE_FALSE = "true_false", "Верно или неверно"


class QuizQuestion(BaseModel):
    """A question; its UUID is the key clients keep mistakes by, the same in every release."""

    quiz = models.ForeignKey(Quiz, on_delete=models.CASCADE, related_name="questions")
    position = models.PositiveSmallIntegerField(
        default=0, blank=True, help_text="Пусто — в конец викторины."
    )
    kind = models.CharField(
        max_length=16, choices=QuizQuestionKind.choices, default=QuizQuestionKind.SINGLE
    )
    keep_order = models.BooleanField(
        default=False,
        help_text="Например, для варианта «Всё перечисленное».",
    )
    # «Верно или неверно» has no options of its own: the interface labels them.
    answer = models.BooleanField(
        null=True,
        blank=True,
        help_text="Только для «Верно или неверно»: какой ответ верный.",
    )
    lesson_slug = models.SlugField(
        max_length=64,
        blank=True,
        help_text="Тема курса для ссылки «Подробнее в теме» после ошибки.",
    )
    prompt_ru = models.CharField(max_length=300, blank=True)
    prompt_en = models.CharField(max_length=300, blank=True)
    prompt_ar = models.CharField(max_length=300, blank=True)
    prompt_tr = models.CharField(max_length=300, blank=True)
    explanation_ru = models.TextField(
        blank=True, validators=[MaxLengthValidator(MAX_EXPLANATION_CHARS)]
    )
    explanation_en = models.TextField(
        blank=True, validators=[MaxLengthValidator(MAX_EXPLANATION_CHARS)]
    )
    explanation_ar = models.TextField(
        blank=True, validators=[MaxLengthValidator(MAX_EXPLANATION_CHARS)]
    )
    explanation_tr = models.TextField(
        blank=True, validators=[MaxLengthValidator(MAX_EXPLANATION_CHARS)]
    )
    source_ru = models.CharField(max_length=300, blank=True)
    source_en = models.CharField(max_length=300, blank=True)
    source_ar = models.CharField(max_length=300, blank=True)
    source_tr = models.CharField(max_length=300, blank=True)
    revision = models.PositiveIntegerField(default=1)
    updated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="+",
        editable=False,
    )

    class Meta:
        db_table = "quiz_question"
        ordering = ("position", "created_at")

    def __str__(self) -> str:
        return self.prompt_ru or str(self.pk)

    def save(self, *args: object, **kwargs: object) -> None:
        if not self.position:
            last = QuizQuestion.objects.filter(quiz_id=self.quiz_id).aggregate(
                last=models.Max("position")
            )["last"]
            self.position = (last or 0) + 1
        super().save(*args, **kwargs)  # type: ignore[arg-type]

    def text(self, field: str, language: str) -> str:
        return str(getattr(self, f"{field}_{language}"))


class QuizOption(BaseModel):
    question = models.ForeignKey(QuizQuestion, on_delete=models.CASCADE, related_name="options")
    position = models.PositiveSmallIntegerField(default=0, blank=True)
    is_correct = models.BooleanField(default=False)
    text_ru = models.CharField(max_length=160, blank=True)
    text_en = models.CharField(max_length=160, blank=True)
    text_ar = models.CharField(max_length=160, blank=True)
    text_tr = models.CharField(max_length=160, blank=True)

    class Meta:
        db_table = "quiz_option"
        ordering = ("position", "created_at")

    def __str__(self) -> str:
        return self.text_ru or str(self.pk)

    def text(self, field: str, language: str) -> str:
        return str(getattr(self, f"{field}_{language}"))


class QuizRelease(BaseModel):
    """An immutable release of a quiz; the admin only shows it and runs its review actions."""

    quiz = models.ForeignKey(Quiz, on_delete=models.PROTECT, related_name="releases")
    number = models.PositiveIntegerField()
    status = models.CharField(
        max_length=16, choices=QuizReleaseStatus.choices, default=QuizReleaseStatus.IN_REVIEW
    )
    based_on = models.ForeignKey(
        "self", null=True, blank=True, on_delete=models.PROTECT, related_name="+"
    )
    languages = models.JSONField(default=list)
    snapshot = models.JSONField(default=dict)
    checksum_sha256 = models.CharField(max_length=64, validators=[validate_sha256])
    change_note = models.CharField(max_length=500)
    submitted_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, null=True, on_delete=models.SET_NULL, related_name="+"
    )
    submitted_at = models.DateTimeField()
    reviewed_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.PROTECT,
        related_name="+",
    )
    reviewed_at = models.DateTimeField(null=True, blank=True)
    review_note = models.TextField(blank=True, validators=[MaxLengthValidator(2000)])
    published_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.PROTECT,
        related_name="+",
    )
    published_at = models.DateTimeField(null=True, blank=True)
    ended_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="+",
    )
    ended_at = models.DateTimeField(null=True, blank=True)
    end_reason = models.CharField(max_length=300, blank=True)

    class Meta:
        db_table = "quiz_release"
        ordering = ("quiz", "-number")
        constraints = [
            models.UniqueConstraint(fields=("quiz", "number"), name="quiz_release_unique_number"),
            models.UniqueConstraint(
                fields=("quiz",),
                condition=models.Q(status=QuizReleaseStatus.IN_REVIEW),
                name="quiz_release_one_in_review",
            ),
            models.CheckConstraint(
                condition=~models.Q(
                    status__in=(
                        QuizReleaseStatus.SIGNED,
                        QuizReleaseStatus.PUBLISHED,
                        QuizReleaseStatus.SUPERSEDED,
                    )
                )
                | models.Q(reviewed_by__isnull=False, reviewed_at__isnull=False),
                name="quiz_release_signed_has_reviewer",
            ),
            models.CheckConstraint(
                condition=~models.Q(
                    status__in=(QuizReleaseStatus.PUBLISHED, QuizReleaseStatus.SUPERSEDED)
                )
                | models.Q(published_at__isnull=False),
                name="quiz_release_published_has_date",
            ),
        ]

    def __str__(self) -> str:
        return f"{self.quiz} · выпуск {self.number}"

    @property
    def version(self) -> str:
        return str(self.number)


class QuizDocument(BaseModel):
    """What clients get on one language, built when the release is prepared.

    The course card of the quiz and the lessons of its questions are checked
    on the way out: a link is shown only while the lesson is published.
    """

    release = models.ForeignKey(QuizRelease, on_delete=models.CASCADE, related_name="documents")
    language = models.CharField(max_length=2, choices=[(code, code) for code in QUIZ_LANGUAGES])
    payload = models.JSONField()
    card = models.JSONField()
    checksum_sha256 = models.CharField(max_length=64, validators=[validate_sha256])
    bytes = models.PositiveIntegerField()

    class Meta:
        db_table = "quiz_document"
        ordering = ("release", "language")
        constraints = [
            models.UniqueConstraint(
                fields=("release", "language"), name="quiz_document_unique_language"
            ),
        ]

    def __str__(self) -> str:
        return f"{self.release} · {self.language}"
