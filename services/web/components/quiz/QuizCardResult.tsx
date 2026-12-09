"use client";

import { useI18n } from "../../lib/i18n-context";
import { useQuizAttempts } from "./useQuizAttempts";

/** «Лучший результат: 5 из 6 · Ошибок: 2» on a quiz card, once there is one. */
export function QuizCardResult({ slug }: { slug: string }) {
  const { t, formatNumber } = useI18n();
  const attempts = useQuizAttempts(slug);
  if (!attempts?.best && !attempts?.mistakes.length) return null;
  const parts: string[] = [];
  if (attempts.best) {
    parts.push(t("quiz.best", { correct: formatNumber(attempts.best.correct), total: formatNumber(attempts.best.total) }));
  }
  if (attempts.mistakes.length) parts.push(t("quiz.mistakes", { count: formatNumber(attempts.mistakes.length) }));
  return <span className="quiz-card-result" data-testid="quiz-card-result">{parts.join(" · ")}</span>;
}
