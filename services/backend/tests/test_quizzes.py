# Russian content and messages are intentional.
# ruff: noqa: RUF001
from __future__ import annotations

import copy
import json
import uuid
from datetime import UTC, datetime
from io import StringIO
from pathlib import Path
from typing import Any

import pytest
from django.contrib.auth.models import Permission
from django.core.exceptions import PermissionDenied
from django.core.management import call_command
from django.test import Client, override_settings
from rest_framework.test import APIClient

from quran_backend.modules.accounts.models import User
from quran_backend.modules.core.tasks import notify_web_content_change_task
from quran_backend.modules.courses.models import Course, CourseLesson, CourseRelease
from quran_backend.modules.courses.services import hide_course
from quran_backend.modules.courses.services import prepare_release as prepare_course
from quran_backend.modules.courses.services import publish_release as publish_course
from quran_backend.modules.courses.services import sign_release as sign_course
from quran_backend.modules.quizzes.document import build_snapshot, changes, readiness
from quran_backend.modules.quizzes.models import (
    Quiz,
    QuizDocument,
    QuizOption,
    QuizQuestion,
    QuizRelease,
    QuizReleaseStatus,
)
from quran_backend.modules.quizzes.services import (
    QuizReleaseError,
    hide_quiz,
    prepare_release,
    publish_release,
    roll_back,
    show_quiz,
    sign_release,
)

DOCS = Path(__file__).resolve().parents[3] / "docs" / "courses"
PUBLISHED_AT = datetime(2027, 1, 12, 10, 0, tzinfo=UTC)
SECOND_AT = datetime(2027, 1, 14, 10, 0, tzinfo=UTC)


def _example(name: str) -> dict[str, Any]:
    return json.loads((DOCS / name).read_text(encoding="utf-8"))


def _user(email: str, *codenames: str, superuser: bool = False) -> User:
    user = User.objects.create_user(
        email=email, status="active", is_staff=True, is_superuser=superuser
    )
    user.user_permissions.set(Permission.objects.filter(codename__in=codenames))
    return User.objects.get(pk=user.pk)


@pytest.fixture
def owner(db: None) -> User:
    return _user("quiz-owner@example.test", superuser=True)


def _course(owner: User, *, publish: bool = True) -> Course:
    course = Course.objects.create(slug="ramadan", title_ru="Рамадан", summary_ru="Пост")
    for slug, title in (("smysl-posta", "Смысл поста"), ("namerenie", "Намерение")):
        CourseLesson.objects.create(course=course, slug=slug, title_ru=title, notes_ru="Текст")
    if publish:
        release = prepare_course(course, owner, languages=["ru"], change_note="1")
        sign_course(release, owner)
        publish_course(release, owner)
    return course


def _key(value: str) -> uuid.UUID:
    return uuid.UUID(value)


def _example_quiz() -> Quiz:
    """The quiz of quiz-document.example.json, with the same keys."""
    document = _example("quiz-document.example.json")
    head = document["quiz"]
    quiz = Quiz.objects.create(
        slug=head["slug"],
        course_slug="ramadan",
        position=1,
        title_ru=head["title"],
        summary_ru=head["summary"],
    )
    lessons = {"smysl-posta", "namerenie"}
    for position, item in enumerate(document["questions"], start=1):
        explanation = " ".join(
            "".join(
                f"**{segment['text']}**" if segment.get("bold") else segment["text"]
                for line in block["lines"]
                for segment in line
            )
            for block in item["explanation"]
        )
        question = QuizQuestion.objects.create(
            id=_key(item["key"]),
            quiz=quiz,
            position=position,
            kind=item["kind"],
            keep_order=item["keep_order"],
            answer=(item["correct"] == "true") if item["kind"] == "true_false" else None,
            # The third question names a lesson the course does not publish (see below).
            lesson_slug=item["lesson"]["slug"] if item["lesson"] else "",
            prompt_ru=item["prompt"],
            explanation_ru=explanation,
            source_ru=item["source"],
        )
        assert not question.lesson_slug or question.lesson_slug in lessons
        if item["kind"] == "single":
            for index, option in enumerate(item["options"], start=1):
                QuizOption.objects.create(
                    id=_key(option["key"]),
                    question=question,
                    position=index,
                    is_correct=option["key"] == item["correct"],
                    text_ru=option["text"],
                )
    return quiz


def release_quiz(quiz: Quiz, user: User, note: str = "Первый выпуск") -> QuizRelease:
    release = prepare_release(quiz, user, languages=["ru"], change_note=note)
    sign_release(release, user)
    return publish_release(release, user)


def _published(quiz: Quiz, user: User, when: datetime = PUBLISHED_AT) -> QuizRelease:
    release = release_quiz(quiz, user)
    QuizRelease.objects.filter(pk=release.pk).update(published_at=when)
    return release


# Contract -----------------------------------------------------------------


@pytest.mark.django_db
def test_quiz_document_matches_the_contract_example(owner: User, api_client: APIClient) -> None:
    course = _course(owner)
    # The lesson title in the example is the published one.
    CourseLesson.objects.filter(course=course, slug="namerenie").update(title_ru="Намерение")
    _published(_example_quiz(), owner)

    response = api_client.get("/api/v1/quizzes/ramadan-1?language=ru")

    assert response.status_code == 200
    assert response["Cache-Control"] == "public, max-age=300, stale-while-revalidate=86400"
    body = response.json()
    expected = copy.deepcopy(_example("quiz-document.example.json"))
    expected["quiz"]["checksum_sha256"] = QuizDocument.objects.get().checksum_sha256
    assert body == expected
    cached = api_client.get("/api/v1/quizzes/ramadan-1", HTTP_IF_NONE_MATCH=response["ETag"])
    assert cached.status_code == 304


@pytest.mark.django_db
def test_quiz_list_matches_the_contract_example(owner: User, api_client: APIClient) -> None:
    _course(owner)
    _published(_example_quiz(), owner)
    other = Quiz.objects.create(
        slug="adab-chteniya", position=2, title_ru="Этикет чтения Корана", summary_ru="Черновик"
    )
    question = QuizQuestion.objects.create(
        quiz=other, kind="true_false", answer=True, prompt_ru="Утверждение", source_ru="Источник"
    )
    _published(other, owner)
    other.summary_ru = "Вопросы без курса."
    other.save()
    QuizQuestion.objects.filter(pk=question.pk).update(prompt_ru="Утверждение 2")
    _published(other, owner, SECOND_AT)
    # A draft never shows.
    Quiz.objects.create(slug="draft", title_ru="Черновик")

    response = api_client.get("/api/v1/quizzes?language=ru")

    assert response.status_code == 200
    assert response.json() == _example("quiz-list.example.json")


@pytest.mark.django_db
def test_course_and_lesson_are_named_only_while_published(
    owner: User, api_client: APIClient
) -> None:
    course = _course(owner, publish=False)
    _published(_example_quiz(), owner)

    # The course has no release yet: no card, no links.
    body = api_client.get("/api/v1/quizzes/ramadan-1").json()
    assert body["quiz"]["course"] is None
    assert [question["lesson"] for question in body["questions"]] == [None, None, None]
    assert api_client.get("/api/v1/quizzes").json()["quizzes"][0]["course"] is None

    release = prepare_course(course, owner, languages=["ru"], change_note="1")
    sign_course(release, owner)
    publish_course(release, owner)
    body = api_client.get("/api/v1/quizzes/ramadan-1").json()
    assert body["questions"][0]["lesson"] == {
        "course": "ramadan",
        "slug": "smysl-posta",
        "title": "Смысл поста",
    }

    hide_course(course, owner, reason="Проверка")
    body = api_client.get("/api/v1/quizzes/ramadan-1").json()
    assert body["quiz"]["course"] is None
    assert body["questions"][0]["lesson"] is None


@pytest.mark.django_db
def test_unknown_hidden_or_other_language_quiz_is_not_found(
    owner: User, api_client: APIClient
) -> None:
    _course(owner)
    quiz = _example_quiz()
    assert api_client.get("/api/v1/quizzes/ramadan-1").status_code == 404
    _published(quiz, owner)
    assert api_client.get("/api/v1/quizzes/ramadan-1?language=en").status_code == 404
    assert api_client.get("/api/v1/quizzes/ramadan-1?language=xx").status_code == 400
    hide_quiz(quiz, owner, reason="Ошибка в вопросе")
    response = api_client.get("/api/v1/quizzes/ramadan-1")
    assert response.status_code == 404
    assert response.json()["detail"] == "Такой викторины нет."
    assert api_client.get("/api/v1/quizzes").json()["quizzes"] == []
    show_quiz(quiz, owner)
    assert api_client.get("/api/v1/quizzes/ramadan-1").status_code == 200


# Rules of a question (plan.md 6.3) -----------------------------------------


@pytest.mark.django_db
def test_readiness_names_every_rule_of_a_question(owner: User) -> None:
    _course(owner)
    quiz = Quiz.objects.create(slug="q", course_slug="ramadan", title_ru="Q")
    single = QuizQuestion.objects.create(
        quiz=quiz, kind="single", prompt_ru="Два верных?", source_ru="", lesson_slug="net-temy"
    )
    for text in ("A", "B"):
        QuizOption.objects.create(question=single, is_correct=True, text_ru=text)
    QuizQuestion.objects.create(quiz=quiz, kind="true_false", prompt_ru="Да?", source_ru="S")

    problems = [problem.text for problem in readiness(build_snapshot(quiz))["ru"]]

    assert "Вопрос 1: верный вариант должен быть ровно один (сейчас 2)." in problems
    assert "Вопрос 1: нет источника." in problems
    assert "Вопрос 1: темы «net-temy» нет в курсе." in problems
    assert "Вопрос 2: не выбран верный ответ." in problems
    with pytest.raises(QuizReleaseError):
        prepare_release(quiz, owner, languages=["ru"], change_note="1")


@pytest.mark.django_db
def test_true_false_labels_follow_the_language(owner: User) -> None:
    quiz = Quiz.objects.create(slug="q", title_ru="Q", title_ar="س")
    QuizQuestion.objects.create(
        quiz=quiz,
        kind="true_false",
        answer=False,
        prompt_ru="Утверждение",
        prompt_ar="عبارة",
        source_ru="S",
        source_ar="م",
    )
    release = prepare_release(quiz, owner, languages=["ru", "ar"], change_note="1")
    arabic = QuizDocument.objects.get(release=release, language="ar").payload["questions"][0]
    assert [option["text"] for option in arabic["options"]] == ["صحيح", "خطأ"]
    assert arabic["dir"] == "rtl"
    assert arabic["correct"] == "false"
    assert arabic["keep_order"] is True


# Release cycle ---------------------------------------------------------------


@pytest.mark.django_db
def test_rights_are_checked_by_the_services(owner: User) -> None:
    _course(owner, publish=False)
    quiz = _example_quiz()
    viewer = _user("viewer@example.test", "view_quiz")
    with pytest.raises(PermissionDenied):
        prepare_release(quiz, viewer, languages=["ru"], change_note="1")
    release = prepare_release(quiz, owner, languages=["ru"], change_note="1")
    with pytest.raises(PermissionDenied):
        sign_release(release, viewer)
    reviewer = _user("reviewer@example.test", "sign_quiz")
    sign_release(release, reviewer)
    with pytest.raises(PermissionDenied):
        publish_release(release, reviewer)
    publisher = _user("publisher@example.test", "publish_quiz")
    publish_release(release, publisher)
    assert Quiz.objects.get().live_release == release


@pytest.mark.django_db
@override_settings(WEB_CONTENT_REVALIDATION_URL="http://web:3000/api/internal/content-revalidation")
def test_quiz_changes_send_events_after_commit(
    owner: User,
    django_capture_on_commit_callbacks: Any,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    queued: list[dict[str, str]] = []
    monkeypatch.setattr(notify_web_content_change_task, "delay", queued.append)
    _course(owner, publish=False)
    quiz = _example_quiz()
    with django_capture_on_commit_callbacks(execute=True):
        first = release_quiz(quiz, owner)
    with django_capture_on_commit_callbacks(execute=True):
        hide_quiz(quiz, owner, reason="Проверка")
    with django_capture_on_commit_callbacks(execute=True):
        show_quiz(quiz, owner)
    QuizQuestion.objects.filter(quiz=quiz, position=1).update(prompt_ru="Новый текст?")
    with django_capture_on_commit_callbacks(execute=True):
        release_quiz(quiz, owner, "Вопрос 1")
    with django_capture_on_commit_callbacks(execute=True):
        roll_back(quiz, first, owner, reason="Назад", faulty=True)

    event = {"type": "quizzes.quiz.changed", "quiz": "ramadan-1"}
    assert queued == [
        {**event, "action": "activated", "version": "1"},
        {**event, "action": "withdrawn", "version": "1"},
        {**event, "action": "activated", "version": "1"},
        {**event, "action": "activated", "version": "2"},
        {**event, "action": "activated", "version": "1"},
    ]
    assert QuizRelease.objects.get(number=2).status == QuizReleaseStatus.WITHDRAWN
    with pytest.raises(QuizReleaseError):
        roll_back(quiz, QuizRelease.objects.get(number=2), owner, reason="Нельзя")


@pytest.mark.django_db
def test_changes_list_what_the_reviewer_should_read(owner: User) -> None:
    quiz = _example_quiz()
    before = build_snapshot(quiz)
    first, second, third = quiz.questions.order_by("position")
    first.source_ru = "Другой источник"
    first.save()
    second.answer = True
    second.save()
    third.delete()
    QuizQuestion.objects.create(quiz=quiz, kind="true_false", answer=True, prompt_ru="Новый")
    found = changes(before, build_snapshot(quiz))
    assert found == [
        "Вопрос 1: изменён источник (ru)",
        "Вопрос 2: изменены варианты или верный ответ",
        "Вопрос 3: новый вопрос «Новый»",
        "Удалён вопрос «Что из этого нарушает пост?»",
    ]


# Import ----------------------------------------------------------------------


@pytest.mark.django_db
def test_the_uraza_course_and_quizzes_import_publish_and_link(
    owner: User, api_client: APIClient
) -> None:
    out = StringIO()
    call_command(
        "import_course",
        str(DOCS / "uraza" / "course.json"),
        "--quizzes",
        str(DOCS / "uraza" / "quizzes.json"),
        stdout=out,
    )
    assert "глав 11, тем 34, вопросов викторин 62" in out.getvalue()
    course = Course.objects.get(slug="uraza")
    assert course.chapters.count() == 11
    assert Quiz.objects.count() == 11
    assert QuizQuestion.objects.count() == 62

    release = prepare_course(course, owner, languages=["ru"], change_note="1")
    sign_course(release, owner)
    publish_course(release, owner)
    for quiz in Quiz.objects.all():
        assert readiness(build_snapshot(quiz)) == {lang: [] for lang in ("ar", "en", "ru", "tr")}
        release_quiz(quiz, owner)

    listed = api_client.get("/api/v1/quizzes").json()["quizzes"]
    assert [quiz["slug"] for quiz in listed] == [f"uraza-{number}" for number in range(1, 12)]
    assert sum(quiz["question_count"] for quiz in listed) == 62
    assert {quiz["course"]["slug"] for quiz in listed} == {"uraza"}
    document = api_client.get("/api/v1/quizzes/uraza-1").json()
    assert all(question["lesson"] for question in document["questions"])
    course_document = api_client.get("/api/v1/courses/uraza").json()
    assert len(course_document["chapters"]) == 11
    assert course_document["chapters"][0] == {
        "title": "Основы уразы",
        "lessons": ["chto-takoe-uraza", "obyazatelnost-ramadana"],
    }
    assert CourseRelease.objects.get(course=course).languages == ["ru"]


@pytest.mark.django_db
def test_a_quiz_import_never_overwrites_and_a_check_creates_nothing() -> None:
    path = str(DOCS / "quiz-import.example.json")
    call_command("import_quizzes", path, "--check", stdout=StringIO())
    assert not Quiz.objects.exists()
    call_command("import_quizzes", path, stdout=StringIO())
    question = QuizQuestion.objects.get(kind="true_false")
    assert question.answer is False
    assert not question.options.exists()
    with pytest.raises(Exception, match="уже есть"):
        call_command("import_quizzes", path, stdout=StringIO())


# Admin -----------------------------------------------------------------------


@pytest.mark.django_db
def test_admin_pages_open_and_refuse_a_question_without_one_correct_option(owner: User) -> None:
    _course(owner, publish=False)
    quiz = _example_quiz()
    client = Client()
    client.force_login(owner)
    assert client.get(f"/admin/quizzes/quiz/{quiz.pk}/change/").status_code == 200
    assert client.get(f"/admin/quizzes/quiz/{quiz.pk}/submit/").status_code == 200
    add = client.get(f"/admin/quizzes/quizquestion/add/?quiz={quiz.pk}")
    assert add.status_code == 200
    # «Тема курса» lists the lessons of the quiz's course.
    assert '<option value="smysl-posta">1. Смысл поста</option>' in add.content.decode()

    data = {
        "quiz": str(quiz.pk),
        "position": "",
        "kind": "single",
        "answer": "",
        "lesson_slug": "",
        "prompt_ru": "Вопрос?",
        "source_ru": "Источник",
        "revision": "1",
        "options-TOTAL_FORMS": "2",
        "options-INITIAL_FORMS": "0",
        "options-MIN_NUM_FORMS": "0",
        "options-MAX_NUM_FORMS": "1000",
        "options-0-text_ru": "A",
        "options-0-is_correct": "on",
        "options-1-text_ru": "B",
        "options-1-is_correct": "on",
    }
    refused = client.post("/admin/quizzes/quizquestion/add/", data)
    assert refused.status_code == 200
    assert "ровно у одного варианта (сейчас 2)" in refused.content.decode()
    del data["options-1-is_correct"]
    saved = client.post("/admin/quizzes/quizquestion/add/", data)
    assert saved.status_code == 302
    assert quiz.questions.count() == 4

    release = prepare_release(quiz, owner, languages=["ru"], change_note="1")
    page = client.get(f"/admin/quizzes/quizrelease/{release.pk}/change/").content.decode()
    assert "Подписать" in page
    assert "Удержание ✓" in page
