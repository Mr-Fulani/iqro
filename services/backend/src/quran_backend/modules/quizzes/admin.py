# Operator-facing text is intentionally Russian.
# ruff: noqa: RUF001
"""Admin of «Викторина»: quizzes, their questions and options, and the release cycle.

The release steps are the courses' ones (plan.md 6.4) with the quiz's own
permissions; every action checks the right in quizzes/services.py.
"""

from __future__ import annotations

from collections.abc import Callable, Sequence
from typing import Any, ClassVar, cast

from django import forms
from django.contrib import admin, messages
from django.contrib.admin.utils import unquote
from django.core.exceptions import PermissionDenied
from django.db.models import QuerySet
from django.forms.models import BaseInlineFormSet
from django.http import (
    Http404,
    HttpRequest,
    HttpResponse,
    HttpResponseNotAllowed,
    HttpResponseRedirect,
)
from django.template.response import TemplateResponse
from django.urls import path, reverse

from quran_backend.modules.courses.admin import RevisionForm
from quran_backend.modules.courses.document import LANGUAGE_NAMES, checksum, editor_languages
from quran_backend.modules.courses.models import Course
from quran_backend.modules.quizzes.document import (
    build_snapshot,
    changes,
    readiness,
    untranslated,
    warnings,
)
from quran_backend.modules.quizzes.models import (
    MAX_OPTIONS,
    MIN_OPTIONS,
    QUIZ_LANGUAGES,
    Quiz,
    QuizDocument,
    QuizOption,
    QuizQuestion,
    QuizQuestionKind,
    QuizRelease,
    QuizReleaseStatus,
)
from quran_backend.modules.quizzes.services import (
    QuizReleaseError,
    can_publish,
    can_sign,
    hide_quiz,
    prepare_release,
    publish_release,
    return_for_rework,
    roll_back,
    show_quiz,
    sign_release,
    withdraw_from_review,
)

# Set only by the release actions: a form opened earlier must not reset them.
RELEASE_FIELDS = {"live_release", "hidden_at", "hidden_reason", "created_by"}
EXPLANATION_HELP = "Только **жирный** и арабские вставки. Пусто — можно, но лучше пояснить."
ANSWER_CHOICES = [("", "—"), ("true", "Верно"), ("false", "Неверно")]


def _texts(fields: tuple[str, ...]) -> tuple[str, ...]:
    return tuple(f"{field}_{language}" for language in editor_languages() for field in fields)


class QuizAdminForm(RevisionForm):
    conflict_subject = "викторину"

    class Meta:
        model = Quiz
        fields = ("slug", "position", "course_slug", *_texts(("title", "summary")), "revision")
        widgets: ClassVar[dict[str, Any]] = {
            f"summary_{language}": forms.Textarea(attrs={"rows": 2}) for language in QUIZ_LANGUAGES
        }

    def clean_course_slug(self) -> str:
        slug = str(self.cleaned_data.get("course_slug") or "")
        if slug and not Course.objects.filter(slug=slug).exists():
            raise forms.ValidationError(f"Курса «{slug}» нет. Проверьте адрес курса.")
        return slug


class QuizQuestionInline(admin.TabularInline):  # type: ignore[type-arg]
    model = QuizQuestion
    fields = ("position", "prompt_ru", "kind", "ready")
    readonly_fields = ("prompt_ru", "kind", "ready")
    ordering = ("position", "created_at")
    show_change_link = True
    extra = 0
    can_delete = False
    verbose_name = "вопрос"
    verbose_name_plural = "Вопросы (новый вопрос — кнопка «Добавить вопрос» выше)"

    def has_add_permission(self, _request: HttpRequest, _obj: Any = None) -> bool:
        return False

    @admin.display(description="Готов")
    def ready(self, obj: QuizQuestion) -> str:
        texts = ("prompt", "source")
        return " · ".join(
            language.upper() + (" ✓" if all(obj.text(field, language) for field in texts) else " —")
            for language in editor_languages()
        )


@admin.register(Quiz)
class QuizAdmin(admin.ModelAdmin):  # type: ignore[type-arg]
    form = QuizAdminForm
    inlines = (QuizQuestionInline,)
    list_display = ("__str__", "slug", "course_slug", "position", "question_count", "site_state")
    list_filter = ("course_slug",)
    search_fields = ("slug", "title_ru")
    prepopulated_fields: ClassVar[dict[str, Sequence[str]]] = {"slug": ("title_ru",)}
    change_form_template = "admin/quizzes/quiz/change_form.html"

    def get_fieldsets(self, _request: HttpRequest, _obj: Quiz | None = None) -> Any:
        return [
            (None, {"fields": ("slug", "position", "course_slug", "revision")}),
            *(
                (
                    f"Тексты: {LANGUAGE_NAMES[language]}",
                    {
                        "fields": (f"title_{language}", f"summary_{language}"),
                        "classes": () if language == "ru" else ("collapse",),
                    },
                )
                for language in editor_languages()
            ),
        ]

    def get_readonly_fields(self, request: HttpRequest, obj: Quiz | None = None) -> Any:
        fields = list(super().get_readonly_fields(request, obj))
        if obj is not None and obj.releases.exists():
            fields.append("slug")
        return fields

    def get_prepopulated_fields(
        self, request: HttpRequest, obj: Quiz | None = None
    ) -> dict[str, Sequence[str]]:
        if obj is not None and obj.releases.exists():
            return {}
        return super().get_prepopulated_fields(request, obj)

    def has_delete_permission(self, request: HttpRequest, obj: Quiz | None = None) -> bool:
        if obj is not None and obj.releases.exists():
            return False
        return super().has_delete_permission(request, obj)

    def save_model(self, request: HttpRequest, obj: Quiz, _form: Any, change: bool) -> None:
        if not change:
            obj.created_by = cast(Any, request.user)
            obj.save()
            return
        obj.save(
            update_fields=[
                field.name
                for field in Quiz._meta.concrete_fields
                if not field.primary_key and field.name not in RELEASE_FIELDS
            ]
        )

    def get_queryset(self, request: HttpRequest) -> QuerySet[Quiz]:
        return super().get_queryset(request).select_related("live_release")

    @admin.display(description="Вопросов")
    def question_count(self, obj: Quiz) -> int:
        return obj.questions.count()

    @admin.display(description="На сайте")
    def site_state(self, obj: Quiz) -> str:
        if obj.live_release_id is None:
            return "нет"
        live = cast(QuizRelease, obj.live_release)
        if obj.hidden_at is not None:
            return f"скрыта (выпуск {live.number})"
        return f"выпуск {live.number}"

    def change_view(
        self,
        request: HttpRequest,
        object_id: str,
        form_url: str = "",
        extra_context: dict[str, Any] | None = None,
    ) -> HttpResponse:
        quiz = self.get_object(request, unquote(object_id))
        context = dict(extra_context or {})
        if quiz is not None:
            context["quiz_panel"] = quiz_panel(request, quiz)
        return super().change_view(request, object_id, form_url, context)

    def get_urls(self) -> list[Any]:
        view = self.admin_site.admin_view
        return [
            path("<path:object_id>/submit/", view(self.prepare_view), name="quizzes_quiz_submit"),
            path("<path:object_id>/hide/", view(self.hide_view), name="quizzes_quiz_hide"),
            path("<path:object_id>/show/", view(self.show_view), name="quizzes_quiz_show"),
            path(
                "<path:object_id>/rollback/<uuid:release_id>/",
                view(self.rollback_view),
                name="quizzes_quiz_rollback",
            ),
            *super().get_urls(),
        ]

    def _quiz(self, request: HttpRequest, object_id: str) -> Quiz:
        quiz = cast(Quiz | None, self.get_object(request, unquote(object_id)))
        if quiz is None:
            raise Http404
        if not self.has_view_permission(request, quiz):
            raise PermissionDenied
        return quiz

    def _back(self, quiz: Quiz) -> HttpResponseRedirect:
        return HttpResponseRedirect(reverse("admin:quizzes_quiz_change", args=[quiz.pk]))

    def prepare_view(self, request: HttpRequest, object_id: str) -> HttpResponse:
        quiz = self._quiz(request, object_id)
        if not request.user.has_perm("quizzes.change_quiz"):
            raise PermissionDenied
        snapshot = build_snapshot(quiz)
        missing = readiness(snapshot)
        live = quiz.live_release
        chosen = list(live.languages) if live else ["ru"]
        note = ""
        errors: list[str] = []
        if request.method == "POST":
            chosen = request.POST.getlist("languages")
            note = str(request.POST.get("change_note", ""))
            try:
                release = prepare_release(quiz, request.user, languages=chosen, change_note=note)
            except QuizReleaseError as error:
                errors = error.problems
            else:
                self.log_change(
                    request,
                    quiz,
                    f"Подготовлен выпуск {release.number} ({', '.join(release.languages)}): "
                    f"{release.change_note}",
                )
                messages.success(
                    request,
                    f"Выпуск {release.number} на проверке. Правки можно продолжать: "
                    "они войдут в следующий выпуск.",
                )
                return self._back(quiz)
        return TemplateResponse(
            request,
            "admin/quizzes/quiz/prepare.html",
            {
                **self.admin_site.each_context(request),
                "opts": self.model._meta,
                "original": quiz,
                "title": f"Подготовить выпуск викторины «{quiz}»",
                "languages": [
                    {
                        "code": language,
                        "label": LANGUAGE_NAMES[language],
                        "ready": not missing[language],
                        "problems": missing[language],
                        "untranslated": untranslated(snapshot, language),
                        "checked": language in chosen and not missing[language],
                    }
                    for language in editor_languages()
                ],
                "changes": changes(live.snapshot if live else None, snapshot),
                "live": live,
                "change_note": note,
                "errors": errors,
            },
            status=400 if errors else 200,
        )

    def hide_view(self, request: HttpRequest, object_id: str) -> HttpResponse:
        return self._action(
            request,
            object_id,
            lambda quiz: hide_quiz(quiz, request.user, reason=str(request.POST.get("reason", ""))),
            lambda quiz: (
                f"Викторина скрыта с сайта: {quiz.hidden_reason}",
                "Викторина скрыта: на сайте и в приложении она пропадёт в течение минуты.",
            ),
        )

    def show_view(self, request: HttpRequest, object_id: str) -> HttpResponse:
        return self._action(
            request,
            object_id,
            lambda quiz: show_quiz(quiz, request.user),
            lambda _: ("Викторина возвращена на сайт.", "Викторина снова на сайте."),
        )

    def rollback_view(self, request: HttpRequest, object_id: str, release_id: Any) -> HttpResponse:
        quiz = self._quiz(request, object_id)
        target = QuizRelease.objects.filter(pk=release_id, quiz=quiz).first()
        if target is None:
            raise Http404
        previous = quiz.live_release
        faulty = request.POST.get("faulty") == "on"
        return self._action(
            request,
            object_id,
            lambda quiz: roll_back(
                quiz,
                target,
                request.user,
                reason=str(request.POST.get("reason", "")),
                faulty=faulty,
            ),
            lambda _: (
                f"Возвращён выпуск {target.number} вместо выпуска "
                f"{previous.number if previous else '—'}"
                f"{' (отозван как ошибочный)' if faulty else ''}: "
                f"{request.POST.get('reason', '')}",
                f"На сайте снова выпуск {target.number}.",
            ),
        )

    def _action(
        self,
        request: HttpRequest,
        object_id: str,
        operation: Callable[[Quiz], object],
        describe: Callable[[Quiz], tuple[str, str]],
    ) -> HttpResponse:
        if request.method != "POST":
            return HttpResponseNotAllowed(["POST"])
        quiz = self._quiz(request, object_id)
        try:
            operation(quiz)
        except QuizReleaseError as error:
            for problem in error.problems:
                messages.error(request, problem)
        else:
            quiz.refresh_from_db()
            log, shown = describe(quiz)
            self.log_change(request, quiz, log)
            messages.success(request, shown)
        return self._back(quiz)


def quiz_panel(request: HttpRequest, quiz: Quiz) -> dict[str, Any]:
    """The state above the quiz form: site, review, readiness and changes."""
    user = request.user
    snapshot = build_snapshot(quiz)
    live = quiz.live_release
    releases = list(quiz.releases.select_related("reviewed_by", "submitted_by"))
    pending = next(
        (
            release
            for release in releases
            if release.status in {QuizReleaseStatus.IN_REVIEW, QuizReleaseStatus.SIGNED}
        ),
        None,
    )
    latest = releases[0] if releases else None
    returned = latest if latest and latest.status == QuizReleaseStatus.RETURNED else None
    change_url = reverse("admin:quizzes_quiz_change", args=[quiz.pk])
    missing = readiness(snapshot)
    draft_checksum = checksum(snapshot)
    if pending is not None and pending.checksum_sha256 == draft_checksum:
        next_number = pending.number
    else:
        next_number = (latest.number if latest else 0) + 1

    def url(problem: Any) -> str:
        if problem.question:
            return reverse("admin:quizzes_quizquestion_change", args=[problem.question])
        return change_url

    return {
        "live": live,
        "hidden": quiz.hidden_at is not None,
        "pending": pending,
        "pending_url": reverse("admin:quizzes_quizrelease_change", args=[pending.pk])
        if pending
        else "",
        "pending_outdated": pending is not None and pending.checksum_sha256 != draft_checksum,
        "returned": returned,
        "next_number": next_number,
        "changes": changes(live.snapshot if live else None, snapshot),
        "unchanged": live is not None and live.checksum_sha256 == draft_checksum,
        "languages": [
            {
                "label": LANGUAGE_NAMES[language],
                "code": language,
                "untranslated": untranslated(snapshot, language),
                "problems": [
                    {"text": problem.text, "url": url(problem)} for problem in missing[language]
                ],
                "warnings": [
                    {"text": problem.text, "url": url(problem)}
                    for problem in warnings(snapshot, language)
                ],
            }
            for language in editor_languages()
        ],
        "releases": releases,
        "can_prepare": user.has_perm("quizzes.change_quiz") and pending is None,
        "can_publish": can_publish(user),
        "add_question_url": reverse("admin:quizzes_quizquestion_add") + f"?quiz={quiz.pk}",
        "submit_url": reverse("admin:quizzes_quiz_submit", args=[quiz.pk]),
        "hide_url": reverse("admin:quizzes_quiz_hide", args=[quiz.pk]),
        "show_url": reverse("admin:quizzes_quiz_show", args=[quiz.pk]),
    }


class QuizQuestionForm(RevisionForm):
    conflict_subject = "вопрос"

    answer = forms.TypedChoiceField(
        label="Верный ответ",
        choices=ANSWER_CHOICES,
        required=False,
        coerce=lambda value: value == "true",
        empty_value=None,
        help_text="Только для «Верно или неверно».",
    )
    lesson_slug = forms.ChoiceField(
        label="Тема курса",
        required=False,
        help_text="Ссылка «Подробнее в теме» после ошибки. Список — темы курса викторины.",
    )

    class Meta:
        model = QuizQuestion
        fields = (
            "quiz",
            "position",
            "kind",
            "keep_order",
            "answer",
            "lesson_slug",
            *_texts(("prompt", "explanation", "source")),
            "revision",
        )
        widgets: ClassVar[dict[str, Any]] = {
            **{
                f"explanation_{language}": forms.Textarea(attrs={"rows": 4})
                for language in QUIZ_LANGUAGES
            },
            **{
                f"prompt_{language}": forms.Textarea(attrs={"rows": 2})
                for language in QUIZ_LANGUAGES
            },
        }

    def __init__(self, *args: Any, **kwargs: Any) -> None:
        super().__init__(*args, **kwargs)
        if self.instance.pk is not None and self.instance.answer is not None:
            self.initial["answer"] = "true" if self.instance.answer else "false"
        quiz_id = self.instance.quiz_id or self.initial.get("quiz")
        quiz = Quiz.objects.filter(pk=quiz_id).first() if quiz_id else None
        choices = [("", "— без ссылки —")]
        course = Course.objects.filter(slug=quiz.course_slug).first() if quiz else None
        if course is not None:
            choices += [
                (lesson.slug, f"{number}. {lesson.title_ru or lesson.slug}")
                for number, lesson in enumerate(
                    course.lessons.order_by("position", "created_at"), start=1
                )
            ]
        current = self.instance.lesson_slug
        if current and current not in {value for value, _ in choices}:
            choices.append((current, f"{current} (нет в курсе)"))
        cast(forms.ChoiceField, self.fields["lesson_slug"]).choices = choices
        for language in QUIZ_LANGUAGES:
            if f"explanation_{language}" in self.fields:
                self.fields[f"explanation_{language}"].help_text = EXPLANATION_HELP

    def clean(self) -> dict[str, Any]:
        cleaned = super().clean()
        if (
            cleaned.get("kind") == QuizQuestionKind.TRUE_FALSE
            and cleaned.get("answer") is None
            and "answer" not in self.errors
        ):
            self.add_error("answer", "Выберите, верно утверждение или нет.")
        if cleaned.get("kind") == QuizQuestionKind.SINGLE:
            cleaned["answer"] = None
        return cleaned


class QuizOptionFormSet(BaseInlineFormSet):  # type: ignore[type-arg]
    """2 to 6 options with exactly one correct; «Верно или неверно» has none of its own."""

    def clean(self) -> None:
        super().clean()
        if any(self.errors):
            return
        kept = [
            form
            for form in self.forms
            if form.cleaned_data
            and not form.cleaned_data.get("DELETE")
            and (form.instance.pk is not None or form.has_changed())
        ]
        question = cast(QuizQuestion, self.instance)
        if question.kind == QuizQuestionKind.TRUE_FALSE:
            if kept:
                raise forms.ValidationError(
                    "У вопроса «Верно или неверно» нет своих вариантов: удалите их "
                    "и выберите верный ответ выше."
                )
            return
        if not MIN_OPTIONS <= len(kept) <= MAX_OPTIONS:
            raise forms.ValidationError(f"Нужно от {MIN_OPTIONS} до {MAX_OPTIONS} вариантов.")
        correct = sum(bool(form.cleaned_data.get("is_correct")) for form in kept)
        if correct != 1:
            raise forms.ValidationError(
                f"Отметьте «Верный» ровно у одного варианта (сейчас {correct})."
            )


class QuizOptionInline(admin.TabularInline):  # type: ignore[type-arg]
    model = QuizOption
    formset = QuizOptionFormSet
    fields = ("position", "is_correct", *(f"text_{language}" for language in editor_languages()))
    ordering = ("position", "created_at")
    extra = 0
    verbose_name = "вариант ответа"
    verbose_name_plural = "Варианты ответа (для «Один верный ответ»: 2–6, ровно один верный)"

    def get_extra(self, request: HttpRequest, obj: Any = None, **kwargs: Any) -> int:  # noqa: ARG002
        # A new question opens with four empty options.
        return 4 if obj is None else 0


@admin.register(QuizQuestion)
class QuizQuestionAdmin(admin.ModelAdmin):  # type: ignore[type-arg]
    form = QuizQuestionForm
    inlines = (QuizOptionInline,)
    list_display = ("__str__", "quiz", "position", "kind")
    list_filter = ("quiz",)
    search_fields = ("prompt_ru",)

    def get_fieldsets(self, _request: HttpRequest, _obj: QuizQuestion | None = None) -> Any:
        return [
            (
                None,
                {
                    "fields": (
                        "quiz",
                        "position",
                        "kind",
                        "answer",
                        "keep_order",
                        "lesson_slug",
                        "revision",
                    )
                },
            ),
            *(
                (
                    f"Тексты: {LANGUAGE_NAMES[language]}",
                    {
                        "fields": tuple(
                            f"{field}_{language}" for field in ("prompt", "explanation", "source")
                        ),
                        "classes": () if language == "ru" else ("collapse",),
                    },
                )
                for language in editor_languages()
            ),
        ]

    def get_readonly_fields(self, _request: HttpRequest, obj: QuizQuestion | None = None) -> Any:
        return ("quiz",) if obj is not None else ()

    def get_model_perms(self, _request: HttpRequest) -> dict[str, bool]:
        # Questions are reached from their quiz; the index lists quizzes only.
        return {}

    def save_model(self, request: HttpRequest, obj: QuizQuestion, form: Any, change: bool) -> None:
        obj.updated_by = cast(Any, request.user)
        super().save_model(request, obj, form, change)

    def response_post_save_add(
        self, _request: HttpRequest, obj: QuizQuestion
    ) -> HttpResponseRedirect:
        return HttpResponseRedirect(reverse("admin:quizzes_quiz_change", args=[obj.quiz_id]))

    def response_post_save_change(
        self, _request: HttpRequest, obj: QuizQuestion
    ) -> HttpResponseRedirect:
        return HttpResponseRedirect(reverse("admin:quizzes_quiz_change", args=[obj.quiz_id]))


@admin.register(QuizRelease)
class QuizReleaseAdmin(admin.ModelAdmin):  # type: ignore[type-arg]
    list_display = (
        "__str__",
        "status",
        "language_list",
        "submitted_by",
        "submitted_at",
        "reviewed_by",
        "published_at",
    )
    list_filter = ("status", "quiz")
    change_form_template = "admin/quizzes/quizrelease/change_form.html"
    fields = (
        "quiz",
        "number",
        "status",
        "language_list",
        "change_note",
        "based_on",
        "submitted_by",
        "submitted_at",
        "reviewed_by",
        "reviewed_at",
        "review_note",
        "published_by",
        "published_at",
        "ended_by",
        "ended_at",
        "end_reason",
        "checksum_sha256",
    )
    readonly_fields = fields

    def has_add_permission(self, _request: HttpRequest) -> bool:
        return False

    def has_change_permission(self, _request: HttpRequest, _obj: Any = None) -> bool:
        return False

    def has_delete_permission(self, _request: HttpRequest, _obj: Any = None) -> bool:
        return False

    @admin.display(description="Языки")
    def language_list(self, obj: QuizRelease) -> str:
        return ", ".join(obj.languages)

    def get_urls(self) -> list[Any]:
        view = self.admin_site.admin_view
        return [
            path(
                "<path:object_id>/review/<str:operation>/",
                view(self.review_view),
                name="quizzes_quizrelease_review",
            ),
            *super().get_urls(),
        ]

    def change_view(
        self,
        request: HttpRequest,
        object_id: str,
        form_url: str = "",
        extra_context: dict[str, Any] | None = None,
    ) -> HttpResponse:
        release = self.get_object(request, unquote(object_id))
        context = dict(extra_context or {})
        if release is not None:
            context["review"] = review_panel(request, release)
        return super().change_view(request, object_id, form_url, context)

    def review_view(self, request: HttpRequest, object_id: str, operation: str) -> HttpResponse:
        if request.method != "POST":
            return HttpResponseNotAllowed(["POST"])
        release = cast(QuizRelease | None, self.get_object(request, unquote(object_id)))
        if release is None:
            raise Http404
        if not self.has_view_permission(request, release):
            raise PermissionDenied
        user = request.user
        text = str(request.POST.get("text", ""))
        live = release.quiz.live_release
        replaced = f" вместо выпуска {live.number}" if live else ""
        operations: dict[str, tuple[Callable[[], object], str, str]] = {
            "withdraw": (
                lambda: withdraw_from_review(release, user),
                f"Выпуск {release.number} отозван с проверки.",
                "Выпуск отозван с проверки. Поправьте викторину и подготовьте выпуск заново.",
            ),
            "return": (
                lambda: return_for_rework(release, user, comment=text),
                f"Выпуск {release.number} возвращён на доработку: {text}",
                "Выпуск возвращён на доработку. Комментарий виден на странице викторины.",
            ),
            "sign": (
                lambda: sign_release(release, user, note=text),
                f"Выпуск {release.number} подписан. {text}".strip(),
                "Выпуск подписан. Теперь его можно опубликовать.",
            ),
            "publish": (
                lambda: publish_release(release, user),
                f"Опубликован выпуск {release.number}{replaced}.",
                "Викторина опубликована: на сайте она появится в течение минуты, "
                "в приложении — при следующем открытии раздела.",
            ),
        }
        if operation not in operations:
            raise Http404
        run, log, shown = operations[operation]
        try:
            run()
        except QuizReleaseError as error:
            for problem in error.problems:
                messages.error(request, problem)
            return HttpResponseRedirect(
                reverse("admin:quizzes_quizrelease_change", args=[release.pk])
            )
        self.log_change(request, release, log)
        self.log_change(request, release.quiz, log)
        messages.success(request, shown)
        return HttpResponseRedirect(reverse("admin:quizzes_quiz_change", args=[release.quiz_id]))


def review_panel(request: HttpRequest, release: QuizRelease) -> dict[str, Any]:
    """What the reviewer checks: the changes and every question as students will get it."""
    user = request.user
    based_on = release.based_on
    documents = {
        document.language: document.payload
        for document in QuizDocument.objects.filter(release=release)
    }
    in_review = release.status == QuizReleaseStatus.IN_REVIEW

    def url(operation: str) -> str:
        return reverse("admin:quizzes_quizrelease_review", args=[release.pk, operation])

    return {
        "quiz_url": reverse("admin:quizzes_quiz_change", args=[release.quiz_id]),
        "first": based_on is None,
        "changes": changes(based_on.snapshot if based_on else None, release.snapshot),
        "documents": [
            {"code": language, "label": LANGUAGE_NAMES[language], "payload": documents[language]}
            for language in editor_languages()
            if language in documents
        ],
        "can_review": in_review and can_sign(user),
        "can_withdraw": in_review and (release.submitted_by_id == user.pk or can_sign(user)),
        "can_publish": release.status == QuizReleaseStatus.SIGNED and can_publish(user),
        "urls": {name: url(name) for name in ("sign", "return", "withdraw", "publish")},
    }
