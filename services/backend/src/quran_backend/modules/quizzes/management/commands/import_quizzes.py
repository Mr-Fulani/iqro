from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from django.core.management.base import BaseCommand, CommandError, CommandParser

from quran_backend.modules.courses.models import Course
from quran_backend.modules.courses.quiz_draft import QuizDraftError
from quran_backend.modules.quizzes.quiz_import import import_quiz_drafts


class Command(BaseCommand):
    help = (
        "Создаёт черновики викторин из JSON iqro-quiz-draft/1 (docs/courses/import.md). "
        "Выпуск, подпись и публикацию делает владелец в админке."
    )

    def add_arguments(self, parser: CommandParser) -> None:
        parser.add_argument("file", help="JSON вопросов в формате iqro-quiz-draft/1.")
        parser.add_argument(
            "--check", action="store_true", help="Только проверить, ничего не создавать."
        )

    def handle(self, *_args: Any, **options: Any) -> None:
        try:
            data = json.loads(Path(options["file"]).read_text(encoding="utf-8"))
            # Lessons are checked against the course when it is already in the admin.
            slugs = {quiz.get("course_slug") for quiz in data.get("quizzes", [])} - {None, ""}
            lessons = None
            if len(slugs) == 1:
                course = Course.objects.filter(slug=next(iter(slugs))).first()
                if course is not None:
                    lessons = set(course.lessons.values_list("slug", flat=True))
            quizzes = import_quiz_drafts(data, course_lessons=lessons, dry_run=options["check"])
        except (OSError, ValueError, AttributeError, QuizDraftError) as error:
            raise CommandError(str(error)) from error
        verb = "Проверено" if options["check"] else "Созданы черновики"
        questions = sum(quiz.questions.count() for quiz in quizzes) if not options["check"] else 0
        self.stdout.write(
            self.style.SUCCESS(
                f"{verb}: викторин {len(quizzes)}"
                + (f", вопросов {questions}" if questions else "")
                + "."
            )
        )
