"use client";

import Link from "next/link";
import { useCallback, useEffect, useRef, useState, type ReactNode } from "react";

import { useI18n } from "../../lib/i18n-context";
import {
  buildAttempt,
  checkAnswer,
  currentMistakes,
  orderOptions,
  readQuizAttempts,
  recordAttempt,
  scoreAnswers,
  sessionQuestions,
  writeQuizAttempts,
  type QuizAnswer,
  type QuizMode,
  type QuizOption,
} from "../../lib/quiz";
import { localizedPath } from "../../lib/routing";
import type { QuizPlayInfo, QuizPlayQuestion } from "./types";

type Run = {
  mode: QuizMode;
  startedAt: Date;
  items: { question: QuizPlayQuestion; options: QuizOption[] }[];
};

type Finished = { answers: QuizAnswer[]; mistakes: number };

function newRun(quiz: QuizPlayInfo, questions: QuizPlayQuestion[], mode: QuizMode): Run {
  const keys = questions.map((item) => item.key);
  const mistakes = mode === "mistakes" ? currentMistakes(readQuizAttempts(quiz.slug), keys) : [];
  return {
    mode,
    startedAt: new Date(),
    // Options are shuffled anew on each attempt, unless the author fixed their order.
    items: sessionQuestions(questions, mode, mistakes).map((question) => ({ question, options: orderOptions(question) })),
  };
}

function LessonLink({ lesson }: { lesson: NonNullable<QuizPlayQuestion["lesson"]> }) {
  const { locale, t } = useI18n();
  return (
    <Link className="quiz-lesson-link" href={localizedPath(locale, `/courses/${lesson.course}/${lesson.slug}`)} data-testid="quiz-lesson-link">
      {t("quiz.moreInLesson", { title: lesson.title })} <span className="quiz-arrow" aria-hidden="true">→</span>
    </Link>
  );
}

/** One pass through a quiz and its result; a pass left unfinished is not saved. */
export default function QuizPlayer({
  quiz,
  questions,
  explanations,
  initialMode,
}: {
  quiz: QuizPlayInfo;
  questions: QuizPlayQuestion[];
  explanations: Record<string, ReactNode>;
  initialMode: QuizMode;
}) {
  const { locale, t, formatNumber } = useI18n();
  const [run, setRun] = useState<Run>(() => newRun(quiz, questions, initialMode));
  const [index, setIndex] = useState(0);
  const [answers, setAnswers] = useState<QuizAnswer[]>([]);
  const [finished, setFinished] = useState<Finished | null>(null);
  const nextRef = useRef<HTMLButtonElement>(null);
  const headingRef = useRef<HTMLHeadingElement>(null);

  const item = run.items[index];
  const answer = answers[index] ?? null;
  const last = index === run.items.length - 1;

  const start = useCallback((mode: QuizMode) => {
    setRun(newRun(quiz, questions, mode));
    setIndex(0);
    setAnswers([]);
    setFinished(null);
  }, [quiz, questions]);

  const choose = useCallback((option: string) => {
    if (!item || answer) return;
    setAnswers((current) => [...current, checkAnswer(item.question, option)]);
  }, [answer, item]);

  const next = useCallback(() => {
    if (!answer) return;
    if (!last) {
      setIndex((current) => current + 1);
      return;
    }
    const attempt = buildAttempt({ release: quiz.version, mode: run.mode, startedAt: run.startedAt, finishedAt: new Date(), answers });
    const keys = questions.map((question) => question.key);
    const stored = recordAttempt(readQuizAttempts(quiz.slug), attempt, keys);
    writeQuizAttempts(stored);
    setFinished({ answers, mistakes: stored.mistakes.length });
  }, [answer, answers, last, questions, quiz.slug, quiz.version, run]);

  // After an answer the way on takes the focus: Enter or Space goes on.
  useEffect(() => {
    if (answer) nextRef.current?.focus();
  }, [answer]);

  // A new question or the result is read out from its heading.
  useEffect(() => {
    headingRef.current?.focus();
  }, [index, finished, run]);

  // Keys 1–6 choose an option, Enter goes on.
  useEffect(() => {
    if (finished) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.altKey || event.ctrlKey || event.metaKey || event.defaultPrevented) return;
      const target = event.target as HTMLElement | null;
      if (target?.closest("input, textarea, select, [contenteditable=true]")) return;
      if (event.key === "Enter") {
        // A focused button or link handles Enter itself.
        if (target?.closest("button, a")) return;
        if (answer) {
          event.preventDefault();
          next();
        }
        return;
      }
      const number = Number(event.key);
      if (!item || answer || !Number.isInteger(number) || number < 1 || number > Math.min(6, item.options.length)) return;
      event.preventDefault();
      choose(item.options[number - 1]!.key);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [answer, choose, finished, item, next]);

  if (finished) {
    const { correct, total } = scoreAnswers(finished.answers);
    const wrong = run.items.filter((entry, position) => finished.answers[position] && !finished.answers[position]!.correct);
    return (
      <section className="surface quiz-panel quiz-result" data-testid="quiz-result">
        <p className="eyebrow">{t("quiz.result")}</p>
        <h2 ref={headingRef} tabIndex={-1} className="quiz-score" data-testid="quiz-score">
          {t("quiz.score", { correct: formatNumber(correct), total: formatNumber(total) })}
        </h2>
        <p className="quiz-muted">{t("quiz.saved")}</p>
        {wrong.length ? (
          <div className="quiz-result-mistakes">
            <h3>{t("quiz.mistakesTitle")}</h3>
            <ul>
              {wrong.map(({ question }) => (
                <li key={question.key}>
                  <span dir={question.dir}>{question.prompt}</span>
                  {question.lesson ? <LessonLink lesson={question.lesson} /> : null}
                </li>
              ))}
            </ul>
          </div>
        ) : (
          <p>{t("quiz.allCorrect")}</p>
        )}
        <div className="quiz-actions">
          {finished.mistakes ? (
            <button type="button" className="btn btn-primary" onClick={() => start("mistakes")} data-testid="quiz-repeat-mistakes">
              {t("quiz.repeatMistakes", { count: formatNumber(finished.mistakes) })}
            </button>
          ) : null}
          <button type="button" className={`btn ${finished.mistakes ? "btn-secondary" : "btn-primary"}`} onClick={() => start("all")} data-testid="quiz-again">
            {t("quiz.again")}
          </button>
          <Link href={localizedPath(locale, "/quiz")} className="btn btn-secondary">{t("quiz.all")}</Link>
          {quiz.course ? (
            <Link href={localizedPath(locale, `/courses/${quiz.course.slug}`)} className="btn btn-secondary">{t("quiz.backToCourse")}</Link>
          ) : null}
        </div>
      </section>
    );
  }

  if (!item) return null;
  const { question, options } = item;

  return (
    <section className="surface quiz-panel quiz-question" data-testid="quiz-question">
      <p className="eyebrow">
        {run.mode === "mistakes" ? `${t("quiz.mistakesMode")} · ` : null}
        {t("quiz.questionOf", { number: formatNumber(index + 1), total: formatNumber(run.items.length) })}
      </p>
      <div className="quiz-progress" aria-hidden="true">
        <span style={{ inlineSize: `${((index + (answer ? 1 : 0)) / run.items.length) * 100}%` }} />
      </div>
      <h2 ref={headingRef} tabIndex={-1} className="quiz-prompt" dir={question.dir}>{question.prompt}</h2>
      <ol className="quiz-options" aria-label={t("quiz.options")}>
        {options.map((option, position) => {
          const state = !answer
            ? ""
            : option.key === question.correct
              ? " is-correct"
              : option.key === answer.option
                ? " is-wrong"
                : " is-muted";
          return (
            <li key={option.key}>
              <button
                type="button"
                className={`quiz-option${state}`}
                onClick={() => choose(option.key)}
                disabled={Boolean(answer)}
                aria-pressed={answer ? option.key === answer.option : undefined}
                data-testid="quiz-option"
              >
                <span className="quiz-option-key" aria-hidden="true">{formatNumber(position + 1)}</span>
                <span className="quiz-option-text" dir={option.dir}>{option.text}</span>
              </button>
            </li>
          );
        })}
      </ol>
      {!answer ? (
        <p className="quiz-keys-hint">{t("quiz.keysHint", { count: formatNumber(Math.min(6, options.length)) })}</p>
      ) : null}
      <div className="quiz-feedback" aria-live="polite">
        {answer ? (
          <div className={`quiz-verdict ${answer.correct ? "is-correct" : "is-wrong"}`} data-testid="quiz-feedback">
            <p className="quiz-verdict-title">{answer.correct ? t("quiz.correct") : t("quiz.wrong")}</p>
            {explanations[question.key] ? <div className="quiz-explanation">{explanations[question.key]}</div> : null}
            {question.source ? <p className="quiz-source">{t("quiz.source", { source: question.source })}</p> : null}
            {!answer.correct && question.lesson ? <LessonLink lesson={question.lesson} /> : null}
          </div>
        ) : null}
      </div>
      {answer ? (
        <div className="quiz-actions">
          <button ref={nextRef} type="button" className="btn btn-primary" onClick={next} data-testid="quiz-next">
            {last ? t("quiz.result") : t("quiz.next")}
          </button>
        </div>
      ) : null}
    </section>
  );
}
