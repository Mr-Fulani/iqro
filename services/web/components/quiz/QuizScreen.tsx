"use client";

import dynamic from "next/dynamic";
import { useState, type ReactNode } from "react";

import { useI18n } from "../../lib/i18n-context";
import { currentMistakes, type QuizMode } from "../../lib/quiz";
import type { QuizPlayInfo, QuizPlayQuestion } from "./types";
import { useQuizAttempts } from "./useQuizAttempts";

// The player downloads only when the visitor starts.
const QuizPlayer = dynamic(() => import("./QuizPlayer"), {
  ssr: false,
  loading: () => <QuizLoading />,
});

function QuizLoading() {
  const { t } = useI18n();
  return <section className="surface quiz-panel" aria-busy="true"><p className="quiz-muted">{t("common.loading")}</p></section>;
}

/** The start of a quiz: its server-drawn header, the best result and «Начать». */
export function QuizScreen({
  quiz,
  questions,
  explanations,
  header,
}: {
  quiz: QuizPlayInfo;
  questions: QuizPlayQuestion[];
  explanations: Record<string, ReactNode>;
  header: ReactNode;
}) {
  const { t, formatNumber } = useI18n();
  const attempts = useQuizAttempts(quiz.slug);
  const [mode, setMode] = useState<QuizMode | null>(null);
  const mistakes = attempts ? currentMistakes(attempts, questions.map((item) => item.key)) : [];

  if (mode) {
    return <QuizPlayer quiz={quiz} questions={questions} explanations={explanations} initialMode={mode} />;
  }

  return (
    <section className="surface quiz-panel quiz-intro" data-testid="quiz-intro">
      {header}
      {attempts?.best ? (
        <p className="quiz-card-result">
          {t("quiz.best", { correct: formatNumber(attempts.best.correct), total: formatNumber(attempts.best.total) })}
        </p>
      ) : null}
      <div className="quiz-actions">
        <button type="button" className="btn btn-primary" onClick={() => setMode("all")} disabled={!questions.length} data-testid="quiz-start">
          {t("quiz.start")}
        </button>
        {mistakes.length ? (
          <button type="button" className="btn btn-secondary" onClick={() => setMode("mistakes")} data-testid="quiz-repeat-mistakes">
            {t("quiz.repeatMistakes", { count: formatNumber(mistakes.length) })}
          </button>
        ) : null}
      </div>
    </section>
  );
}
