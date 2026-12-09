# Импорт черновика курса и вопросов викторины из JSON

Большой курс (например «Пост») удобнее написать одним файлом, чем тему за темой в админке.
Файл создаёт **только черновик**: владелец читает его в админке, готовит выпуск, подписывает и
публикует, как любой курс ([README.md](README.md), [plan.md](plan.md) 6.4).

```bash
cd services/backend
uv run python manage.py import_course путь/к/курсу.json --check                       # только проверить
uv run python manage.py import_course путь/к/курсу.json --quizzes путь/к/вопросам.json --check
uv run python manage.py import_course путь/к/курсу.json                               # создать черновик
```

- Курс с таким `slug` уже есть — импорт отказывает. Импорт никогда не перезаписывает правки из админки.
- Все ошибки файла выводятся сразу, списком.
- После импорта команда пишет по каждому языку, чего не хватает до выпуска (как счётчик в админке).
- `--quizzes` создаёт и черновики викторин курса (раздел «Викторина», [quiz.md](quiz.md)); с `--check` —
  только проверяет. Курс и викторины создаются вместе или не создаются вовсе.
- Викторины без курса или к уже созданному курсу: `uv run python manage.py import_quizzes вопросы.json [--check]`.
  Викторина с таким `slug` уже есть — импорт отказывает.

Код: `modules/courses/course_import.py`, `modules/courses/quiz_draft.py`, `modules/quizzes/quiz_import.py`,
команды `import_course` и `import_quizzes`, тесты `tests/test_courses_import.py`, `tests/test_quizzes.py`.

## Курс: `iqro-course-draft/1`

Пример-заглушка: [course-import.example.json](course-import.example.json).

```text
{
  "format": "iqro-course-draft/1",
  "course":   {"slug", "title": T, "summary": T, "source": T},
  "chapters": [{"title": T, "lessons": [Lesson, …]}, …]
}
Lesson = {"slug", "minutes"?, "title": T, "summary": T, "notes": T, "sources": T}
T      = {"ru": "…", "en"?: "…", "ar"?: "…", "tr"?: "…"}    // язык можно не указывать
```

| Поле | До знаков | Обязательно |
|---|---|---|
| `course.title` | 120 | ru |
| `course.summary` | 400 | для выпуска |
| `course.source` («Автор и источники») | 300 | нет |
| `chapters[].title` | 120 | ru |
| `lessons[].title` | 120 | ru |
| `lessons[].summary` | 300 | нет |
| `lessons[].notes` (конспект) | 20 000 | для выпуска |
| `lessons[].sources` (по одному на строку) | 2 000 | нет |

- `slug` — латинские буквы, цифры и дефисы; slug темы уникален во всём курсе. Запрещённые slug курса — как в админке.
- `minutes` — целое 1–300; без поля время считается само (видео + конспект, 180 слов в минуту).
- `notes` пишется разметкой конспекта ([README.md](README.md), «Конспект»): `## `, списки, `! `, `**жирный**`,
  `слово[?пояснение]`, ссылки. Ошибки разметки и ссылок команда показывает в отчёте по языкам.
- Видео, слайды, баннеры и обложка добавляются в админке после импорта.

**Главы.** Импорт сохраняет главы (блок «Главы» в админке курса, поле «Глава» у темы), а сайт и
приложение показывают темы по главам ([quiz.md](quiz.md), «Главы курса»). Файл с одной главой даёт
курс без глав: темы одним списком.

## Вопросы викторины: `iqro-quiz-draft/1`

Пример-заглушка: [quiz-import.example.json](quiz-import.example.json). Правила — [plan.md](plan.md) 6.3.

```text
{
  "format": "iqro-quiz-draft/1",
  "quizzes": [{"slug", "course_slug"?, "title": T, "summary": T, "questions": [Question, …]}]
}
Question (один верный) = {"kind": "single", "keep_order"?: bool, "lesson_slug"?,
                          "prompt": T, "options": [{"text": T, "correct"?: true}, …],
                          "explanation": T, "source": T}
Question (верно/неверно) = {"kind": "true_false", "lesson_slug"?, "prompt": T,
                            "answer": true | false, "explanation": T, "source": T}
```

- Викторина по главе — отдельная запись в `quizzes` (тесты по темам в конце курса).
- `single`: 2–6 вариантов, ровно один `correct: true`; `keep_order: true` — не перемешивать (для «Всё перечисленное»).
- `true_false`: только `answer`; подписи «Верно» / «Неверно» даёт интерфейс.
- `prompt` до 300 знаков, `explanation` до 1500 (только жирный и арабские вставки), `source` до 300 и
  **обязателен** (религиозный текст), вариант до 160.
- `lesson_slug` — тема курса для ссылки «Подробнее в теме»; с `--quizzes` проверяется, что тема есть в файле курса.
- slug викторины не может быть `new`, `preview`, `events`.
