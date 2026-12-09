// «Викторина» (docs/courses/quiz.md): the quiz list and documents, one pass through a quiz,
// and the results kept on this device under `quiz.attempts.<slug>`, in the shape a later
// account sync sends as is. The answers are checked here: the document has the right one.

import {
  CourseDocumentError,
  isCourseSlug,
  isLessonSlug,
  isQuizSlug,
  parseNoteBlocks,
  type NoteBlock,
  type TextDirection,
} from "./thematic-courses.ts";

export const QUIZ_SCHEMA_VERSION = 1;
export const QUIZ_ATTEMPTS_EVENT = "iqro:quiz-attempts";
/** The newest attempts kept on the device; older ones are dropped. */
export const QUIZ_MAX_ATTEMPTS = 20;

export type QuizCourse = { slug: string; title: string };

export type QuizListItem = {
  slug: string;
  version: string;
  title: string;
  summary: string;
  question_count: number;
  minutes: number;
  course: QuizCourse | null;
  published_at: string;
};

export type QuizOption = { key: string; text: string; dir: TextDirection };
export type QuizLessonLink = { course: string; slug: string; title: string };

export type QuizQuestion = {
  key: string;
  kind: "single" | "true_false";
  keep_order: boolean;
  prompt: string;
  dir: TextDirection;
  options: QuizOption[];
  correct: string;
  explanation: NoteBlock[];
  source: string;
  lesson: QuizLessonLink | null;
};

export type QuizDocument = {
  quiz: {
    slug: string;
    version: string;
    language: string;
    languages: string[];
    title: string;
    summary: string;
    course: QuizCourse | null;
    published_at: string;
  };
  questions: QuizQuestion[];
};

/** A document from a newer release than this page knows: the visitor reloads to get new code. */
export type QuizDocumentResult = { outdated: false; document: QuizDocument } | { outdated: true };

export class QuizDocumentError extends Error {
  constructor(message: string) {
    super(`Invalid quiz document: ${message}`);
    this.name = "QuizDocumentError";
  }
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function text(value: unknown, where: string): string {
  if (typeof value !== "string") throw new QuizDocumentError(`${where} is not a string`);
  return value;
}

function key(value: unknown, where: string): string {
  const result = text(value, where);
  if (!result) throw new QuizDocumentError(`${where} is empty`);
  return result;
}

function count(value: unknown, where: string): number {
  if (typeof value !== "number" || !Number.isInteger(value) || value < 0) {
    throw new QuizDocumentError(`${where} is not a count`);
  }
  return value;
}

function list(value: unknown, where: string): unknown[] {
  if (!Array.isArray(value)) throw new QuizDocumentError(`${where} is not a list`);
  return value;
}

function direction(value: unknown, where: string): TextDirection {
  if (value !== "ltr" && value !== "rtl") throw new QuizDocumentError(`${where} is not ltr or rtl`);
  return value;
}

function quizSlug(value: unknown, where: string): string {
  const result = text(value, where);
  if (!isQuizSlug(result)) throw new QuizDocumentError(`${where} is not a slug`);
  return result;
}

function course(value: unknown, where: string): QuizCourse | null {
  if (value === null || value === undefined) return null;
  if (!isRecord(value)) throw new QuizDocumentError(`${where} is not an object`);
  const slug = text(value.slug, `${where}.slug`);
  if (!isCourseSlug(slug)) throw new QuizDocumentError(`${where}.slug is not a slug`);
  return { slug, title: text(value.title, `${where}.title`) };
}

function lesson(value: unknown, where: string): QuizLessonLink | null {
  if (value === null || value === undefined) return null;
  if (!isRecord(value)) throw new QuizDocumentError(`${where} is not an object`);
  const courseSlug = text(value.course, `${where}.course`);
  const slug = text(value.slug, `${where}.slug`);
  if (!isCourseSlug(courseSlug) || !isLessonSlug(slug)) throw new QuizDocumentError(`${where} is not a lesson`);
  return { course: courseSlug, slug, title: text(value.title, `${where}.title`) };
}

/** `GET /api/v1/quizzes`; fields this site does not know are ignored. */
export function parseQuizList(value: unknown): QuizListItem[] {
  if (!isRecord(value)) throw new QuizDocumentError("quiz list is not an object");
  return list(value.quizzes, "quizzes").map((item, index): QuizListItem => {
    const at = `quizzes[${index}]`;
    if (!isRecord(item)) throw new QuizDocumentError(`${at} is not an object`);
    return {
      slug: quizSlug(item.slug, `${at}.slug`),
      version: text(item.version, `${at}.version`),
      title: text(item.title, `${at}.title`),
      summary: text(item.summary, `${at}.summary`),
      question_count: count(item.question_count, `${at}.question_count`),
      minutes: count(item.minutes, `${at}.minutes`),
      course: course(item.course, `${at}.course`),
      published_at: text(item.published_at, `${at}.published_at`),
    };
  });
}

function question(value: unknown, at: string): QuizQuestion {
  if (!isRecord(value)) throw new QuizDocumentError(`${at} is not an object`);
  const kind = value.kind;
  if (kind !== "single" && kind !== "true_false") throw new QuizDocumentError(`${at}.kind is unknown`);
  const options = list(value.options, `${at}.options`).map((option, index): QuizOption => {
    const on = `${at}.options[${index}]`;
    if (!isRecord(option)) throw new QuizDocumentError(`${on} is not an object`);
    return { key: key(option.key, `${on}.key`), text: text(option.text, `${on}.text`), dir: direction(option.dir, `${on}.dir`) };
  });
  const keys = new Set(options.map((option) => option.key));
  if (keys.size !== options.length) throw new QuizDocumentError(`${at}.options repeat a key`);
  if (kind === "single" && (options.length < 2 || options.length > 6)) {
    throw new QuizDocumentError(`${at}.options must have 2 to 6 items`);
  }
  if (kind === "true_false" && (options.length !== 2 || !keys.has("true") || !keys.has("false"))) {
    throw new QuizDocumentError(`${at}.options must be true and false`);
  }
  const correct = key(value.correct, `${at}.correct`);
  if (!keys.has(correct)) throw new QuizDocumentError(`${at}.correct is not an option`);
  if (typeof value.keep_order !== "boolean") throw new QuizDocumentError(`${at}.keep_order is not a boolean`);
  let explanation: NoteBlock[];
  try {
    explanation = parseNoteBlocks(value.explanation, `${at}.explanation`);
  } catch (error) {
    if (error instanceof CourseDocumentError) throw new QuizDocumentError(error.detail);
    throw error;
  }
  return {
    key: key(value.key, `${at}.key`),
    kind,
    // «Верно» stays before «Неверно».
    keep_order: kind === "true_false" ? true : value.keep_order,
    prompt: text(value.prompt, `${at}.prompt`),
    dir: direction(value.dir, `${at}.dir`),
    options,
    correct,
    explanation,
    source: text(value.source, `${at}.source`),
    lesson: lesson(value.lesson, `${at}.lesson`),
  };
}

/** `GET /api/v1/quizzes/{slug}`; fields this site does not know are ignored. */
export function parseQuizDocument(value: unknown): QuizDocumentResult {
  if (!isRecord(value)) throw new QuizDocumentError("not an object");
  const version = value.schema_version;
  if (typeof version === "number" && Number.isInteger(version) && version > QUIZ_SCHEMA_VERSION) {
    return { outdated: true };
  }
  if (version !== QUIZ_SCHEMA_VERSION) throw new QuizDocumentError(`unsupported schema_version ${String(version)}`);
  const quiz = value.quiz;
  if (!isRecord(quiz)) throw new QuizDocumentError("quiz is missing");
  const questions = list(value.questions, "questions").map((item, index) => question(item, `questions[${index}]`));
  if (new Set(questions.map((item) => item.key)).size !== questions.length) {
    throw new QuizDocumentError("questions repeat a key");
  }
  return {
    outdated: false,
    document: {
      quiz: {
        slug: quizSlug(quiz.slug, "quiz.slug"),
        version: text(quiz.version, "quiz.version"),
        language: text(quiz.language, "quiz.language"),
        languages: list(quiz.languages, "quiz.languages").filter((item): item is string => typeof item === "string"),
        title: text(quiz.title, "quiz.title"),
        summary: text(quiz.summary, "quiz.summary"),
        course: course(quiz.course, "quiz.course"),
        published_at: text(quiz.published_at, "quiz.published_at"),
      },
      questions,
    },
  };
}

/** The catalog: one group per course in list order, then the quizzes without a course. */
export function groupQuizzesByCourse(quizzes: QuizListItem[]): { course: QuizCourse | null; quizzes: QuizListItem[] }[] {
  const groups: { course: QuizCourse | null; quizzes: QuizListItem[] }[] = [];
  const bySlug = new Map<string, QuizListItem[]>();
  for (const quiz of quizzes) {
    if (!quiz.course) continue;
    let items = bySlug.get(quiz.course.slug);
    if (!items) {
      items = [];
      bySlug.set(quiz.course.slug, items);
      groups.push({ course: quiz.course, quizzes: items });
    }
    items.push(quiz);
  }
  const others = quizzes.filter((quiz) => !quiz.course);
  if (others.length) groups.push({ course: null, quizzes: others });
  return groups;
}

/** The message of «N вопросов» for the locale's plural form of `count`. */
export function pluralForm(locale: string, count: number): "one" | "two" | "few" | "many" | "other" {
  const form = new Intl.PluralRules(locale).select(count);
  return form === "zero" ? "other" : form;
}

// One pass ---------------------------------------------------------------------

export type QuizMode = "all" | "mistakes";
export type QuizAnswer = { question: string; option: string; correct: boolean };

export type QuizAttempt = {
  id: string;
  release: string;
  mode: QuizMode;
  local_date: string;
  started_at: string;
  finished_at: string;
  answers: QuizAnswer[];
};

export type QuizScore = { correct: number; total: number; release: string; finished_at: string };

export type QuizAttempts = {
  schema: 1;
  quiz: string;
  best: QuizScore | null;
  last: QuizScore | null;
  mistakes: string[];
  attempts: QuizAttempt[];
};

/** The options in the order of this attempt: shuffled unless the author fixed it. */
export function orderOptions(question: Pick<QuizQuestion, "options" | "keep_order">, random: () => number = Math.random): QuizOption[] {
  const options = [...question.options];
  if (question.keep_order) return options;
  for (let index = options.length - 1; index > 0; index -= 1) {
    const other = Math.floor(random() * (index + 1));
    [options[index], options[other]] = [options[other]!, options[index]!];
  }
  return options;
}

/** The questions of a pass, in the author's order: all of them, or the stored mistakes. */
export function sessionQuestions<Q extends { key: string }>(questions: Q[], mode: QuizMode, mistakes: readonly string[]): Q[] {
  if (mode === "all") return questions;
  const wrong = new Set(mistakes);
  return questions.filter((item) => wrong.has(item.key));
}

export function checkAnswer(question: Pick<QuizQuestion, "key" | "correct">, option: string): QuizAnswer {
  return { question: question.key, option, correct: option === question.correct };
}

export function scoreAnswers(answers: readonly QuizAnswer[]): { correct: number; total: number } {
  return { correct: answers.filter((answer) => answer.correct).length, total: answers.length };
}

/** A client UUID v4 for the attempt: a repeated sync with the same id changes nothing. */
export function uuidV4(bytes: Uint8Array = globalThis.crypto.getRandomValues(new Uint8Array(16))): string {
  const b = Uint8Array.from(bytes.subarray(0, 16));
  b[6] = (b[6]! & 0x0f) | 0x40;
  b[8] = (b[8]! & 0x3f) | 0x80;
  const hex = Array.from(b, (byte) => byte.toString(16).padStart(2, "0")).join("");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

/** The visitor's calendar date of a moment, YYYY-MM-DD. */
export function localDate(moment: Date): string {
  const pad = (value: number) => String(value).padStart(2, "0");
  return `${moment.getFullYear()}-${pad(moment.getMonth() + 1)}-${pad(moment.getDate())}`;
}

export function buildAttempt({
  release,
  mode,
  startedAt,
  finishedAt,
  answers,
  id = uuidV4(),
}: {
  release: string;
  mode: QuizMode;
  startedAt: Date;
  finishedAt: Date;
  answers: QuizAnswer[];
  id?: string;
}): QuizAttempt {
  return {
    id,
    release,
    mode,
    local_date: localDate(finishedAt),
    started_at: startedAt.toISOString(),
    finished_at: finishedAt.toISOString(),
    answers,
  };
}

// Results on the device ----------------------------------------------------------

export function quizAttemptsStorageKey(slug: string): string {
  return `quiz.attempts.${slug}`;
}

export function emptyQuizAttempts(slug: string): QuizAttempts {
  return { schema: 1, quiz: slug, best: null, last: null, mistakes: [], attempts: [] };
}

function score(value: unknown): QuizScore | null {
  if (!isRecord(value)) return null;
  const { correct, total, release, finished_at: finishedAt } = value;
  if (typeof correct !== "number" || !Number.isInteger(correct) || correct < 0) return null;
  if (typeof total !== "number" || !Number.isInteger(total) || total < 1 || correct > total) return null;
  if (typeof release !== "string" || typeof finishedAt !== "string") return null;
  return { correct, total, release, finished_at: finishedAt };
}

function attempt(value: unknown): QuizAttempt | null {
  if (!isRecord(value)) return null;
  const { id, release, mode, local_date: date, started_at: startedAt, finished_at: finishedAt, answers } = value;
  if (typeof id !== "string" || typeof release !== "string" || (mode !== "all" && mode !== "mistakes")) return null;
  if (typeof date !== "string" || typeof startedAt !== "string" || typeof finishedAt !== "string") return null;
  if (!Array.isArray(answers)) return null;
  const parsed: QuizAnswer[] = [];
  for (const answer of answers) {
    if (!isRecord(answer)) return null;
    if (typeof answer.question !== "string" || typeof answer.option !== "string" || typeof answer.correct !== "boolean") return null;
    parsed.push({ question: answer.question, option: answer.option, correct: answer.correct });
  }
  return { id, release, mode, local_date: date, started_at: startedAt, finished_at: finishedAt, answers: parsed };
}

/** The stored results; a damaged value reads as none. */
export function parseQuizAttempts(raw: string | null, slug: string): QuizAttempts {
  const empty = emptyQuizAttempts(slug);
  if (!raw) return empty;
  let parsed: unknown;
  try {
    parsed = JSON.parse(raw);
  } catch {
    return empty;
  }
  if (!isRecord(parsed) || parsed.schema !== 1 || parsed.quiz !== slug) return empty;
  if (!Array.isArray(parsed.mistakes) || !Array.isArray(parsed.attempts)) return empty;
  const attempts: QuizAttempt[] = [];
  for (const item of parsed.attempts) {
    const value = attempt(item);
    if (!value) return empty;
    attempts.push(value);
  }
  if (!parsed.mistakes.every((item) => typeof item === "string")) return empty;
  return {
    schema: 1,
    quiz: slug,
    best: score(parsed.best),
    last: score(parsed.last),
    mistakes: [...new Set(parsed.mistakes as string[])],
    attempts: attempts.slice(-QUIZ_MAX_ATTEMPTS),
  };
}

/** The mistakes that are still questions of this release, in the author's order. */
export function currentMistakes(attempts: QuizAttempts, questionKeys: readonly string[]): string[] {
  const wrong = new Set(attempts.mistakes);
  return questionKeys.filter((item) => wrong.has(item));
}

/**
 * The results after a finished attempt. «Best» is the full attempt with the larger share of
 * right answers, the later one on a tie; «last» is any attempt. A right answer takes the
 * question out of the mistakes, a wrong one keeps or adds it. A question gone from the
 * release (not in `questionKeys`) drops out of the mistakes.
 */
export function recordAttempt(
  stored: QuizAttempts,
  attempt: QuizAttempt,
  questionKeys: readonly string[],
): QuizAttempts {
  const { correct, total } = scoreAnswers(attempt.answers);
  const result: QuizScore | null = total
    ? { correct, total, release: attempt.release, finished_at: attempt.finished_at }
    : null;
  let best = stored.best;
  if (result && attempt.mode === "all" && (!best || correct * best.total >= best.correct * total)) best = result;
  const wrong = new Set(stored.mistakes);
  for (const answer of attempt.answers) {
    if (answer.correct) wrong.delete(answer.question);
    else wrong.add(answer.question);
  }
  return {
    schema: 1,
    quiz: stored.quiz,
    best,
    last: result ?? stored.last,
    mistakes: questionKeys.filter((item) => wrong.has(item)),
    attempts: [...stored.attempts.filter((item) => item.id !== attempt.id), attempt].slice(-QUIZ_MAX_ATTEMPTS),
  };
}

type QuizStorage = Pick<Storage, "getItem" | "setItem">;

function browserStorage(): QuizStorage | null {
  try {
    return typeof window !== "undefined" ? window.localStorage : null;
  } catch {
    return null;
  }
}

export function readQuizAttempts(slug: string, storage: Pick<Storage, "getItem"> | null = browserStorage()): QuizAttempts {
  try {
    return parseQuizAttempts(storage?.getItem(quizAttemptsStorageKey(slug)) ?? null, slug);
  } catch {
    return emptyQuizAttempts(slug);
  }
}

/** Saves the results; they stay best-effort when storage is blocked or full. */
export function writeQuizAttempts(attempts: QuizAttempts, storage: QuizStorage | null = browserStorage()): void {
  if (!storage) return;
  try {
    storage.setItem(quizAttemptsStorageKey(attempts.quiz), JSON.stringify(attempts));
  } catch {
    return;
  }
  if (typeof window !== "undefined") window.dispatchEvent(new Event(QUIZ_ATTEMPTS_EVENT));
}
