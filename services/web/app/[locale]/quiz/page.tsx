import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";

import { DuaThematicIcon } from "@/components/DuaThematicIcon";
import { QuizCard } from "@/components/quiz/QuizCard";
import { isLocale, type Locale } from "@/lib/i18n";
import { getPublishedQuizzes, PublicContentNotFoundError } from "@/lib/public-content";
import { groupQuizzesByCourse, type QuizListItem } from "@/lib/quiz";
import { createPageMetadata } from "@/lib/seo";
import { translate } from "@/lib/translate";
import "../courses/courses.css";
import "./quiz.css";

type RouteParams = { locale: string };

function localeParam(value: string): Locale {
  if (!isLocale(value)) notFound();
  return value;
}

/** The published quizzes; without the API the section shows its empty state. */
async function publishedQuizzes(locale: Locale): Promise<QuizListItem[]> {
  try {
    return await getPublishedQuizzes(locale);
  } catch (error) {
    if (!(error instanceof PublicContentNotFoundError)) console.error("Quizzes are temporarily unavailable", error);
    return [];
  }
}

export async function generateMetadata({ params }: { params: Promise<RouteParams> }): Promise<Metadata> {
  const locale = localeParam((await params).locale);
  return createPageMetadata(locale, { titleKey: "quiz.title", descriptionKey: "quiz.description", path: "/quiz" });
}

export default async function QuizCatalogPage({ params }: { params: Promise<RouteParams> }) {
  // Only the locale parametrises this page, so `next build` would prerender it without a
  // backend. Render it per request instead; the list still comes from the tagged fetch cache.
  await connection();
  const locale = localeParam((await params).locale);
  const groups = groupQuizzesByCourse(await publishedQuizzes(locale));
  const titled = groups.some((group) => group.course);

  return (
    <div className="courses-page quiz-page">
      <header className="surface courses-hero">
        <p className="eyebrow">{translate(locale, "quiz.eyebrow")}</p>
        <h1>{translate(locale, "quiz.title")}</h1>
        <p>{translate(locale, "quiz.description")}</p>
      </header>

      {groups.map((group, index) => (
        <section key={group.course?.slug ?? ""} aria-labelledby={`quiz-group-${index}`} data-testid="quiz-group">
          <h2 id={`quiz-group-${index}`} className={`courses-section-title${titled ? "" : " sr-only"}`}>
            {group.course?.title ?? (titled ? translate(locale, "quiz.others") : translate(locale, "quiz.title"))}
          </h2>
          <ul className="quiz-grid">
            {group.quizzes.map((quiz) => (
              <li key={quiz.slug}><QuizCard locale={locale} quiz={quiz} /></li>
            ))}
          </ul>
        </section>
      ))}

      {groups.length === 0 ? (
        <section className="surface courses-empty" data-testid="quiz-empty">
          <DuaThematicIcon topic="quiz" />
          <h2>{translate(locale, "quiz.empty")}</h2>
          <p>{translate(locale, "quiz.emptyHint")}</p>
        </section>
      ) : null}
    </div>
  );
}
