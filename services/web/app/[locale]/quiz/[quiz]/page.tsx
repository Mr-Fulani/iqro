import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import type { ReactNode } from "react";

import { CourseNotes } from "@/components/courses/CourseNotes";
import { quizMeta } from "@/components/quiz/QuizCard";
import { QuizScreen } from "@/components/quiz/QuizScreen";
import { isLocale, type Locale } from "@/lib/i18n";
import { getPublishedQuiz, PublicContentNotFoundError } from "@/lib/public-content";
import { isQuizSlug } from "@/lib/thematic-courses";
import { localizedPath } from "@/lib/routing";
import { createContentMetadata } from "@/lib/seo";
import { seoText } from "@/lib/seo-descriptions";
import { translate } from "@/lib/translate";
import "@/components/courses/course-notes.css";
import "../../courses/courses.css";
import "../quiz.css";

export const revalidate = 3_600;

// Published content is not prerendered at build time; each path is rendered on
// its first request and then served through ISR.
export function generateStaticParams() {
  return [];
}

type RouteParams = { locale: string; quiz: string };

function parseParams(params: RouteParams): { locale: Locale; quiz: string } {
  if (!isLocale(params.locale) || !isQuizSlug(params.quiz)) notFound();
  return { locale: params.locale, quiz: params.quiz };
}

async function publishedQuiz(route: { locale: Locale; quiz: string }) {
  try {
    return await getPublishedQuiz(route.locale, route.quiz);
  } catch (error) {
    if (error instanceof PublicContentNotFoundError) notFound();
    throw error;
  }
}

export async function generateMetadata({ params }: { params: Promise<RouteParams> }): Promise<Metadata> {
  const route = parseParams(await params);
  const result = await publishedQuiz(route);
  if (result.outdated) {
    return createContentMetadata(route.locale, {
      title: translate(route.locale, "quiz.outdatedTitle"),
      description: translate(route.locale, "quiz.outdatedText"),
      path: `/quiz/${route.quiz}`,
      index: false,
    });
  }
  const { quiz } = result.document;
  return createContentMetadata(route.locale, {
    title: quiz.title,
    description: quiz.summary || seoText(route.locale, "quiz"),
    descriptionContext: [seoText(route.locale, "quizContext")],
    path: `/quiz/${quiz.slug}`,
    locales: quiz.languages.filter(isLocale),
  });
}

export default async function QuizPage({ params }: { params: Promise<RouteParams> }) {
  const route = parseParams(await params);
  const result = await publishedQuiz(route);
  const { locale } = route;
  if (result.outdated) {
    return (
      <div className="courses-page">
        <section className="surface courses-empty" data-testid="quiz-outdated">
          <h1>{translate(locale, "quiz.outdatedTitle")}</h1>
          <p>{translate(locale, "quiz.outdatedText")}</p>
          <a href={localizedPath(locale, `/quiz/${route.quiz}`)} className="btn btn-primary">{translate(locale, "courses.reload")}</a>
        </section>
      </div>
    );
  }
  const { quiz, questions } = result.document;
  // The explanations are drawn here, with the notes of the courses: the player gets ready HTML.
  const explanations: Record<string, ReactNode> = {};
  questions.forEach((question, index) => {
    if (question.explanation.length) {
      explanations[question.key] = <CourseNotes blocks={question.explanation} locale={locale} id={`quiz-${index}`} />;
    }
  });

  return (
    <div className="courses-page quiz-page">
      <nav className="breadcrumbs" aria-label={translate(locale, "quiz.breadcrumbs")}>
        <ol>
          <li><Link href={localizedPath(locale, "/quiz")}>{translate(locale, "quiz.title")}</Link></li>
          <li aria-current="page">{quiz.title}</li>
        </ol>
      </nav>

      <QuizScreen
        quiz={{ slug: quiz.slug, version: quiz.version, title: quiz.title, course: quiz.course }}
        questions={questions.map((question) => ({ ...question, explanation: undefined }))}
        explanations={explanations}
        header={
          <header className="quiz-intro-header">
            <p className="eyebrow">{translate(locale, "quiz.title")}</p>
            <h1>{quiz.title}</h1>
            {quiz.summary ? <p>{quiz.summary}</p> : null}
            <p className="courses-card-meta">{quizMeta(locale, { question_count: questions.length, minutes: Math.max(1, Math.ceil(questions.length / 2)) })}</p>
            {quiz.course ? (
              <p>
                <Link href={localizedPath(locale, `/courses/${quiz.course.slug}`)}>
                  {translate(locale, "quiz.course", { title: quiz.course.title })}
                </Link>
              </p>
            ) : null}
          </header>
        }
      />
    </div>
  );
}
