import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

import {
  buildAttempt,
  checkAnswer,
  currentMistakes,
  emptyQuizAttempts,
  groupQuizzesByCourse,
  localDate,
  orderOptions,
  parseQuizAttempts,
  parseQuizDocument,
  parseQuizList,
  pluralForm,
  QUIZ_MAX_ATTEMPTS,
  quizAttemptsStorageKey,
  readQuizAttempts,
  recordAttempt,
  scoreAnswers,
  sessionQuestions,
  uuidV4,
  writeQuizAttempts,
  type QuizAnswer,
  type QuizAttempt,
  type QuizDocument,
} from "./quiz.ts";

function example(name: string): Record<string, unknown> {
  return JSON.parse(readFileSync(new URL(`../../../docs/courses/${name}`, import.meta.url), "utf8"));
}

function exampleDocument(): QuizDocument {
  const result = parseQuizDocument(example("quiz-document.example.json"));
  assert.equal(result.outdated, false);
  return (result as { document: QuizDocument }).document;
}

const KEYS = exampleDocument().questions.map((question) => question.key);
const [Q1, Q2, Q3] = KEYS as [string, string, string];

function attempt(mode: "all" | "mistakes", answers: QuizAnswer[], id: string, finished = "2027-01-15T18:04:10.000Z"): QuizAttempt {
  return buildAttempt({
    id,
    release: "1",
    mode,
    startedAt: new Date("2027-01-15T18:03:20.000Z"),
    finishedAt: new Date(finished),
    answers,
  });
}

const right = (question: string): QuizAnswer => ({ question, option: "x", correct: true });
const wrong = (question: string): QuizAnswer => ({ question, option: "y", correct: false });

test("the quiz list example parses; unknown fields are ignored", () => {
  const value = example("quiz-list.example.json");
  (value.quizzes as Record<string, unknown>[])[0]!.future_field = 1;
  const quizzes = parseQuizList(value);
  assert.equal(quizzes.length, 2);
  assert.deepEqual(quizzes[0]!.course, { slug: "ramadan", title: "Рамадан" });
  assert.equal(quizzes[1]!.course, null);
  assert.equal(quizzes[0]!.question_count, 3);
  assert.equal("future_field" in quizzes[0]!, false);
});

test("the list refuses a bad slug or count", () => {
  const value = example("quiz-list.example.json");
  (value.quizzes as Record<string, unknown>[])[0]!.slug = "Bad Slug";
  assert.throws(() => parseQuizList(value), /slug/);
  const counted = example("quiz-list.example.json");
  (counted.quizzes as Record<string, unknown>[])[0]!.question_count = -1;
  assert.throws(() => parseQuizList(counted), /count/);
});

test("the document example parses with explanations, sources and lesson links", () => {
  const document = exampleDocument();
  assert.equal(document.quiz.slug, "ramadan-1");
  assert.equal(document.questions.length, 3);
  const [first, second, third] = document.questions;
  assert.equal(first!.kind, "single");
  assert.equal(first!.explanation[0]!.type, "paragraph");
  assert.deepEqual(first!.lesson, { course: "ramadan", slug: "smysl-posta", title: "Смысл поста" });
  assert.equal(second!.kind, "true_false");
  assert.equal(second!.keep_order, true);
  assert.deepEqual(third!.explanation, []);
  assert.equal(third!.lesson, null);
});

test("a newer schema asks for a reload; an older or missing one is an error", () => {
  assert.deepEqual(parseQuizDocument({ ...example("quiz-document.example.json"), schema_version: 2 }), { outdated: true });
  assert.throws(() => parseQuizDocument({ ...example("quiz-document.example.json"), schema_version: 0 }), /schema_version/);
  assert.throws(() => parseQuizDocument({ ...example("quiz-document.example.json"), schema_version: undefined }));
});

test("the document refuses broken questions", () => {
  const broken = (change: (question: Record<string, unknown>) => void, pattern: RegExp) => {
    const value = example("quiz-document.example.json");
    change((value.questions as Record<string, unknown>[])[0]!);
    assert.throws(() => parseQuizDocument(value), pattern);
  };
  broken((question) => { question.kind = "multiple"; }, /kind/);
  broken((question) => { question.correct = "nope"; }, /correct/);
  broken((question) => { question.options = [(question.options as unknown[])[0]]; }, /2 to 6/);
  broken((question) => { question.dir = "up"; }, /ltr or rtl/);
  broken((question) => { question.lesson = { course: "ramadan", slug: "Bad", title: "x" }; }, /lesson/);
  broken((question) => { question.explanation = [{ type: "table", dir: "ltr" }]; }, /unknown/);
});

test("a true/false question always keeps its order", () => {
  const value = example("quiz-document.example.json");
  (value.questions as Record<string, unknown>[])[1]!.keep_order = false;
  const result = parseQuizDocument(value);
  assert.equal(result.outdated, false);
  if (!result.outdated) assert.equal(result.document.questions[1]!.keep_order, true);
});

test("options are shuffled unless keep_order", () => {
  const [first, , third] = exampleDocument().questions;
  // random() = 0 moves every option: the result differs from the author's order.
  const shuffled = orderOptions(first!, () => 0).map((option) => option.key);
  assert.notDeepEqual(shuffled, first!.options.map((option) => option.key));
  assert.deepEqual([...shuffled].sort(), first!.options.map((option) => option.key).sort());
  assert.deepEqual(orderOptions(third!, () => 0), third!.options);
  // The question itself is not changed.
  assert.equal(first!.options[0]!.text, "Удержание");
});

test("answers are checked against the document and counted", () => {
  const [first] = exampleDocument().questions;
  assert.equal(checkAnswer(first!, first!.correct).correct, true);
  assert.equal(checkAnswer(first!, first!.options[1]!.key).correct, false);
  assert.deepEqual(scoreAnswers([right(Q1), wrong(Q2), right(Q3)]), { correct: 2, total: 3 });
});

test("a mistakes pass has only the stored mistakes, in the author's order", () => {
  const { questions } = exampleDocument();
  assert.equal(sessionQuestions(questions, "all", []).length, 3);
  assert.deepEqual(sessionQuestions(questions, "mistakes", [Q3, Q1, "gone"]).map((item) => item.key), [Q1, Q3]);
});

test("the catalog groups quizzes by course, then the others", () => {
  const groups = groupQuizzesByCourse(parseQuizList(example("quiz-list.example.json")));
  assert.deepEqual(groups.map((group) => group.course?.slug ?? null), ["ramadan", null]);
});

test("question counts take the language's plural form", () => {
  assert.equal(pluralForm("ru-RU", 1), "one");
  assert.equal(pluralForm("ru-RU", 3), "few");
  assert.equal(pluralForm("ru-RU", 6), "many");
  assert.equal(pluralForm("ar", 2), "two");
  assert.equal(pluralForm("ar", 0), "other");
});

test("attempt ids are UUID v4 and the date is the visitor's", () => {
  const id = uuidV4(new Uint8Array(16).fill(255));
  assert.match(id, /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  assert.match(uuidV4(), /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  assert.equal(localDate(new Date(2027, 0, 5, 23, 30)), "2027-01-05");
  const built = attempt("all", [right(Q1)], "6f1c1f62-8a35-4d6b-9e4c-2b0a8e6f3a11");
  assert.equal(built.started_at, "2027-01-15T18:03:20.000Z");
  assert.equal(built.local_date, localDate(new Date("2027-01-15T18:04:10.000Z")));
});

test("the attempts example reads back as stored", () => {
  const raw = JSON.stringify(example("quiz-attempts.example.json"));
  const stored = parseQuizAttempts(raw, "ramadan-1");
  assert.deepEqual(stored, example("quiz-attempts.example.json"));
});

test("a damaged value reads as empty", () => {
  const empty = emptyQuizAttempts("ramadan-1");
  assert.deepEqual(parseQuizAttempts(null, "ramadan-1"), empty);
  assert.deepEqual(parseQuizAttempts("{not json", "ramadan-1"), empty);
  assert.deepEqual(parseQuizAttempts("[]", "ramadan-1"), empty);
  assert.deepEqual(parseQuizAttempts(JSON.stringify({ ...example("quiz-attempts.example.json"), schema: 2 }), "ramadan-1"), empty);
  // Another quiz's value under this key.
  assert.deepEqual(parseQuizAttempts(JSON.stringify(example("quiz-attempts.example.json")), "other"), emptyQuizAttempts("other"));
  const badAttempt = example("quiz-attempts.example.json");
  (badAttempt.attempts as Record<string, unknown>[])[0]!.mode = "speed";
  assert.deepEqual(parseQuizAttempts(JSON.stringify(badAttempt), "ramadan-1"), empty);
  assert.deepEqual(parseQuizAttempts(JSON.stringify({ ...example("quiz-attempts.example.json"), mistakes: [1] }), "ramadan-1"), empty);
});

test("a full attempt sets best, last and mistakes", () => {
  const stored = recordAttempt(emptyQuizAttempts("ramadan-1"), attempt("all", [right(Q1), wrong(Q2), right(Q3)], "a1"), KEYS);
  assert.deepEqual(stored.best, { correct: 2, total: 3, release: "1", finished_at: "2027-01-15T18:04:10.000Z" });
  assert.deepEqual(stored.last, stored.best);
  assert.deepEqual(stored.mistakes, [Q2]);
  assert.equal(stored.attempts.length, 1);
});

test("best keeps the larger share and takes the later one on a tie", () => {
  let stored = recordAttempt(emptyQuizAttempts("ramadan-1"), attempt("all", [right(Q1), right(Q2), wrong(Q3)], "a1", "2027-01-15T10:00:00.000Z"), KEYS);
  stored = recordAttempt(stored, attempt("all", [wrong(Q1), wrong(Q2), right(Q3)], "a2", "2027-01-15T11:00:00.000Z"), KEYS);
  assert.equal(stored.best!.finished_at, "2027-01-15T10:00:00.000Z");
  assert.equal(stored.last!.correct, 1);
  stored = recordAttempt(stored, attempt("all", [right(Q1), wrong(Q2), right(Q3)], "a3", "2027-01-15T12:00:00.000Z"), KEYS);
  assert.equal(stored.best!.finished_at, "2027-01-15T12:00:00.000Z");
});

test("a mistakes pass does not change best; a right answer leaves the mistakes", () => {
  let stored = recordAttempt(emptyQuizAttempts("ramadan-1"), attempt("all", [wrong(Q1), wrong(Q2), right(Q3)], "a1"), KEYS);
  const best = stored.best;
  stored = recordAttempt(stored, attempt("mistakes", [right(Q1), wrong(Q2)], "a2", "2027-01-15T19:00:00.000Z"), KEYS);
  assert.deepEqual(stored.best, best);
  assert.deepEqual(stored.last, { correct: 1, total: 2, release: "1", finished_at: "2027-01-15T19:00:00.000Z" });
  assert.deepEqual(stored.mistakes, [Q2]);
});

test("a question gone from the release drops out of the mistakes", () => {
  const stored = { ...emptyQuizAttempts("ramadan-1"), mistakes: ["gone", Q3] };
  assert.deepEqual(currentMistakes(stored, KEYS), [Q3]);
  const next = recordAttempt(stored, attempt("mistakes", [wrong(Q3)], "a1"), KEYS);
  assert.deepEqual(next.mistakes, [Q3]);
});

test("only the last 20 attempts are kept; the same id is stored once", () => {
  let stored = emptyQuizAttempts("ramadan-1");
  for (let index = 0; index < QUIZ_MAX_ATTEMPTS + 5; index += 1) {
    stored = recordAttempt(stored, attempt("all", [right(Q1), right(Q2), right(Q3)], `id-${index}`), KEYS);
  }
  assert.equal(stored.attempts.length, QUIZ_MAX_ATTEMPTS);
  assert.equal(stored.attempts[0]!.id, "id-5");
  const again = recordAttempt(stored, stored.attempts.at(-1)!, KEYS);
  assert.equal(again.attempts.filter((item) => item.id === "id-24").length, 1);
});

test("results are written and read under quiz.attempts.<slug>", () => {
  const values = new Map<string, string>();
  const storage = { getItem: (key: string) => values.get(key) ?? null, setItem: (key: string, value: string) => void values.set(key, value) };
  const stored = recordAttempt(emptyQuizAttempts("ramadan-1"), attempt("all", [right(Q1)], "a1"), KEYS);
  writeQuizAttempts(stored, storage);
  assert.equal(quizAttemptsStorageKey("ramadan-1"), "quiz.attempts.ramadan-1");
  assert.ok(values.has("quiz.attempts.ramadan-1"));
  assert.deepEqual(readQuizAttempts("ramadan-1", storage), stored);
  const blocked = { getItem: () => { throw new Error("blocked"); } };
  assert.deepEqual(readQuizAttempts("ramadan-1", blocked), emptyQuizAttempts("ramadan-1"));
});
