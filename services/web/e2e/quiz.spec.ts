import { expect, test } from "@playwright/test";

const attemptsKey = "quiz.attempts.ramadan-1";

test.beforeEach(async ({ page }) => {
  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ status: 401 }));
});

test("catalog → quiz → a wrong answer → result → repeat the mistakes", async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto("/ru/quiz");
  await expect(page.getByRole("heading", { level: 1, name: "Викторина" })).toBeVisible();
  // Grouped by course, then «Другие».
  await expect(page.getByTestId("quiz-group").locator("h2")).toHaveText(["Рамадан", "Другие"]);
  await expect(page.locator(".app-menu").getByRole("link", { name: "Викторина" })).toHaveAttribute("href", "/ru/quiz");

  await page.getByTestId("quiz-card").filter({ hasText: "смысл и намерение" }).click();
  await expect(page).toHaveURL(/\/ru\/quiz\/ramadan-1$/);
  await expect(page.getByTestId("quiz-intro")).toContainText("3 вопроса");
  await expect(page.getByTestId("quiz-repeat-mistakes")).toHaveCount(0);
  await page.getByTestId("quiz-start").click();

  // Question 1: the wrong answer by its key.
  const question = page.getByTestId("quiz-question");
  await expect(question).toContainText("Вопрос 1 из 3");
  const wrongIndex = await question.getByTestId("quiz-option").evaluateAll((options) =>
    options.findIndex((option) => !option.textContent?.includes("Удержание")));
  await page.keyboard.press(String(wrongIndex + 1));
  const feedback = page.getByTestId("quiz-feedback");
  await expect(feedback).toContainText("Неверно");
  await expect(feedback).toContainText("удержание");
  await expect(feedback).toContainText("Источник: «Булуг аль-марам», Книга уразы, № 1755");
  await expect(feedback.getByTestId("quiz-lesson-link")).toHaveAttribute("href", "/ru/courses/ramadan/smysl-posta");
  await expect(question.locator(".quiz-option.is-correct")).toContainText("Удержание");
  await expect(question.locator(".quiz-option.is-wrong")).toHaveCount(1);
  await expect(question.getByTestId("quiz-option").first()).toBeDisabled();
  await page.keyboard.press("Enter");

  // Question 2 (true/false keeps its order): the right answer is «Неверно».
  await expect(question).toContainText("Вопрос 2 из 3");
  await expect(question.getByTestId("quiz-option")).toHaveText(["1Верно", "2Неверно"]);
  await question.getByRole("button", { name: "Неверно" }).click();
  await expect(feedback).toContainText("Верно!");
  await expect(feedback.getByTestId("quiz-lesson-link")).toHaveCount(0);
  await page.getByTestId("quiz-next").click();

  // Question 3 keeps the author's order too.
  await expect(question).toContainText("Вопрос 3 из 3");
  await question.getByRole("button", { name: "Всё перечисленное" }).click();
  await expect(page.getByTestId("quiz-next")).toHaveText("Результат");
  await page.getByTestId("quiz-next").click();

  const result = page.getByTestId("quiz-result");
  await expect(page.getByTestId("quiz-score")).toHaveText("2 из 3");
  await expect(result).toContainText("Что значит слово «сыям» в арабском языке?");
  await expect(result.getByRole("link", { name: "Вернуться к курсу" })).toHaveAttribute("href", "/ru/courses/ramadan");
  const stored = await page.evaluate((key) => JSON.parse(window.localStorage.getItem(key) || "null"), attemptsKey);
  expect(stored.best).toMatchObject({ correct: 2, total: 3, release: "1" });
  expect(stored.mistakes).toEqual(["0193a1b2-0000-7000-8000-000000000001"]);
  expect(stored.attempts).toHaveLength(1);
  expect(stored.attempts[0].id).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);

  // Repeat the mistakes: only the first question, answered right this time.
  await result.getByTestId("quiz-repeat-mistakes").click();
  await expect(question).toContainText("Повторение ошибок · Вопрос 1 из 1");
  await question.getByRole("button", { name: "Удержание" }).click();
  await page.getByTestId("quiz-next").click();
  await expect(page.getByTestId("quiz-score")).toHaveText("1 из 1");
  await expect(result.getByTestId("quiz-repeat-mistakes")).toHaveCount(0);
  const after = await page.evaluate((key) => JSON.parse(window.localStorage.getItem(key) || "null"), attemptsKey);
  expect(after.mistakes).toEqual([]);
  expect(after.best).toMatchObject({ correct: 2, total: 3 });
  expect(after.last).toMatchObject({ correct: 1, total: 1 });

  // The catalog card shows the best result.
  await page.goto("/ru/quiz");
  await expect(page.getByTestId("quiz-card").first().getByTestId("quiz-card-result")).toHaveText("Лучший результат: 2 из 3");
});

test("the course shows its chapters and «Проверить себя»; the last lesson too", async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto("/ru/courses/ramadan");
  await expect(page.getByTestId("course-chapter").locator("h3")).toHaveText([
    "Глава 1 · Смысл и намерение",
    "Глава 2 · Ночи Рамадана",
  ]);
  await expect(page.locator(".course-lesson-number")).toHaveText(["1", "2", "3"]);
  const check = page.getByTestId("quiz-check");
  await expect(check.getByRole("heading", { name: "Проверить себя" })).toBeVisible();
  await expect(check.getByTestId("quiz-card")).toHaveCount(1);
  await expect(check.getByTestId("quiz-card")).toHaveAttribute("href", "/ru/quiz/ramadan-1");

  await page.goto("/ru/courses/ramadan/taraviikh");
  await expect(page.getByTestId("course-outline-chapter")).toHaveCount(2);
  await expect(page.getByTestId("quiz-check")).toBeVisible();
  await page.goto("/ru/courses/ramadan/namerenie");
  await expect(page.getByTestId("quiz-check")).toHaveCount(0);
});

test("a quiz in Arabic runs right to left", async ({ page }) => {
  await page.goto("/ar/quiz/ramadan-1");
  await expect(page.locator("html")).toHaveAttribute("dir", "rtl");
  await page.getByTestId("quiz-start").click();
  await expect(page.locator(".quiz-prompt")).toHaveAttribute("dir", "rtl");
  await expect(page.getByTestId("quiz-question")).toContainText("السؤال");
});

test("a quiz from a newer format asks for a reload; an unknown one is 404", async ({ page }) => {
  await page.goto("/ru/quiz/future-format");
  await expect(page.getByTestId("quiz-outdated")).toBeVisible();
  const missing = await page.goto("/ru/quiz/no-such-quiz");
  expect(missing?.status()).toBe(404);
});

test("phones reach the quiz from «Ещё»", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/ru/more");
  await expect(page.getByTestId("more-tools").getByRole("link", { name: "Викторина" })).toHaveAttribute("href", "/ru/quiz");
});
