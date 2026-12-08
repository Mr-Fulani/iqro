from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from django.core.management.base import BaseCommand, CommandError, CommandParser

from quran_backend.modules.courses.course_import import CourseImportError, import_course_draft
from quran_backend.modules.courses.quiz_draft import QuizDraftError, check_quiz_draft


def _read(path: str) -> object:
    return json.loads(Path(path).read_text(encoding="utf-8"))


class Command(BaseCommand):
    help = (
        "Создаёт черновик тематического курса из JSON (docs/courses/import.md). "
        "Выпуск, подпись и публикацию делает владелец в админке."
    )

    def add_arguments(self, parser: CommandParser) -> None:
        parser.add_argument("file", help="JSON курса в формате iqro-course-draft/1.")
        parser.add_argument(
            "--quizzes", help="JSON вопросов в формате iqro-quiz-draft/1: только проверить."
        )
        parser.add_argument(
            "--check", action="store_true", help="Только проверить, ничего не создавать."
        )

    def handle(self, *_args: Any, **options: Any) -> None:
        try:
            draft = _read(options["file"])
            result = import_course_draft(draft, dry_run=options["check"])
            questions = (
                check_quiz_draft(_read(options["quizzes"]), course_lessons=result.lesson_slugs)
                if options["quizzes"]
                else 0
            )
        except (OSError, ValueError, CourseImportError, QuizDraftError) as error:
            raise CommandError(str(error)) from error
        verb = "Проверен" if options["check"] else "Создан черновик"
        self.stdout.write(
            self.style.SUCCESS(
                f"{verb} курс «{result.course.slug}»: глав {result.chapters}, тем {result.lessons}"
                + (f", вопросов викторин {questions}" if options["quizzes"] else "")
                + "."
            )
        )
        for language, problems in result.readiness.items():
            if problems:
                self.stdout.write(f"{language}: до выпуска не хватает — {len(problems)}:")
                for problem in problems[:10]:
                    self.stdout.write(f"  - {problem.text}")
            else:
                self.stdout.write(f"{language}: готов к выпуску.")
