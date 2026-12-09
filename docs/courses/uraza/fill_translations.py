# Fills the empty ar/en/tr texts of an existing course draft and its quizzes from the draft JSON.
# stdin: {"course": <iqro-course-draft/1>, "quizzes": <iqro-quiz-draft/1>}. Nothing already written is changed.
# Without APPLY=1 in the environment it only checks and rolls back.
import json, os, sys
from django.db import transaction
from quran_backend.modules.courses.models import Course
from quran_backend.modules.courses.document import build_snapshot, readiness
from quran_backend.modules.quizzes.models import Quiz

APPLY = os.environ.get("APPLY") == "1"
LANGS = ("ar", "en", "tr")
data = json.load(sys.stdin)
draft, quizzes = data["course"], data["quizzes"]
stats = {"filled": 0, "kept": 0}


def fill(obj, field, texts):
    for lang in LANGS:
        new = texts.get(lang, "")
        if not new:
            continue
        name = f"{field}_{lang}"
        if getattr(obj, name):
            stats["kept"] += 1
        else:
            setattr(obj, name, new)
            stats["filled"] += 1


with transaction.atomic():
    course = Course.objects.get(slug=draft["course"]["slug"])
    assert course.live_release_id is None, "курс уже опубликован — не трогаю"
    for f in ("title", "summary", "source"):
        fill(course, f, draft["course"][f])
    course.full_clean(); course.save()
    chapters = list(course.chapters.order_by("position"))
    assert len(chapters) == len(draft["chapters"]), "число глав не совпадает"
    for chapter, item in zip(chapters, draft["chapters"]):
        fill(chapter, "title", item["title"])
        chapter.full_clean(); chapter.save()
        for lesson_item in item["lessons"]:
            lesson = course.lessons.get(slug=lesson_item["slug"])
            for f in ("title", "summary", "notes", "sources"):
                fill(lesson, f, lesson_item[f])
            lesson.full_clean(); lesson.save()
    for quiz_item in quizzes["quizzes"]:
        quiz = Quiz.objects.get(slug=quiz_item["slug"])
        assert quiz.live_release_id is None, f"викторина {quiz.slug} уже опубликована"
        fill(quiz, "title", quiz_item["title"]); fill(quiz, "summary", quiz_item["summary"])
        quiz.full_clean(); quiz.save()
        questions = list(quiz.questions.order_by("position"))
        assert len(questions) == len(quiz_item["questions"]), f"{quiz.slug}: число вопросов не совпадает"
        for question, q_item in zip(questions, quiz_item["questions"]):
            assert question.prompt_ru == q_item["prompt"]["ru"], f"{quiz.slug}: порядок вопросов изменён"
            for f in ("prompt", "explanation", "source"):
                fill(question, f, q_item[f])
            question.full_clean(); question.save()
            options = list(question.options.order_by("position"))
            assert len(options) == len(q_item.get("options", [])), f"{quiz.slug}: число ответов не совпадает"
            for option, o_item in zip(options, q_item.get("options", [])):
                fill(option, "text", o_item["text"]); option.full_clean(); option.save()
    for lang, problems in readiness(build_snapshot(course)).items():
        print(lang, "готов к выпуску" if not problems else f"не хватает {len(problems)}: {problems[0].text}")
    print(("Записано" if APPLY else "Проверено (ничего не записано)"), stats)
    if not APPLY:
        transaction.set_rollback(True)
