import Link from "next/link";

import { DuaThematicIcon } from "@/components/DuaThematicIcon";
import { localeTag, type Locale } from "@/lib/i18n";
import { pluralForm, type QuizListItem } from "@/lib/quiz";
import { localizedPath } from "@/lib/routing";
import { translate } from "@/lib/translate";
import { QuizCardResult } from "./QuizCardResult";

/** «6 вопросов · 3 мин». */
export function quizMeta(locale: Locale, quiz: Pick<QuizListItem, "question_count" | "minutes">): string {
  const format = new Intl.NumberFormat(localeTag(locale));
  return [
    translate(locale, `quiz.questions.${pluralForm(localeTag(locale), quiz.question_count)}`, {
      count: format.format(quiz.question_count),
    }),
    translate(locale, "common.minutes", { count: format.format(quiz.minutes) }),
  ].join(" · ");
}

/** A quiz in the catalog and on the course's «Проверить себя» card. */
export function QuizCard({ locale, quiz, compact = false }: { locale: Locale; quiz: QuizListItem; compact?: boolean }) {
  return (
    <Link href={localizedPath(locale, `/quiz/${quiz.slug}`)} className={`quiz-card${compact ? " is-compact" : ""}`} data-testid="quiz-card">
      <span className="quiz-card-art"><DuaThematicIcon topic="quiz" /></span>
      <span className="quiz-card-body">
        <span className="quiz-card-title">{quiz.title}</span>
        {!compact && quiz.summary ? <span className="quiz-card-summary">{quiz.summary}</span> : null}
        <span className="courses-card-meta">{quizMeta(locale, quiz)}</span>
        <QuizCardResult slug={quiz.slug} />
      </span>
    </Link>
  );
}

/** «Проверить себя» on the course page and after its last lesson; nothing without quizzes. */
export function QuizCheckCard({ locale, courseSlug, quizzes }: { locale: Locale; courseSlug: string; quizzes: QuizListItem[] }) {
  const own = quizzes.filter((quiz) => quiz.course?.slug === courseSlug);
  if (!own.length) return null;
  return (
    <section className="surface quiz-check" aria-labelledby="quiz-check-title" data-testid="quiz-check">
      <h2 id="quiz-check-title">{translate(locale, "quiz.checkYourself")}</h2>
      <ul className="quiz-check-list">
        {own.map((quiz) => (
          <li key={quiz.slug}><QuizCard locale={locale} quiz={quiz} compact /></li>
        ))}
      </ul>
    </section>
  );
}
