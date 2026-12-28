"use client";

import Link from "next/link";
import { useEffect, useRef, useState, type ReactNode } from "react";

import { trackEvent } from "../lib/analytics";
import { trackCourseEvent } from "../lib/course-feedback";
import { useI18n } from "../lib/i18n-context";
import { localizedPath } from "../lib/routing";
import {
  BASICS_STEPS,
  readTajweedProgress,
  recordTajweedStep,
  tajweedStepFromLocation,
  writeTajweedProgress,
} from "../lib/tajweed-course";
import { usePageLoaded } from "../lib/use-page-loaded";
import { useTajweedProgressSync } from "../lib/use-tajweed-progress";
import { useLessonOpened } from "./courses/useLessonOpened";
import { StepNav } from "./StepNav";
import { useStepNavigation } from "./useStepNavigation";

const STEPS: readonly string[] = BASICS_STEPS;
const TITLES = {
  intro: "tajweedCourse.stepExplanation",
  table: "tajweedCourse.stepTable",
  how: "tajweedCourse.stepPractise",
} as const satisfies Record<(typeof BASICS_STEPS)[number], string>;
const stepTitle = (step: string) => TITLES[step as keyof typeof TITLES];

/**
 * A lesson of «Alphabet and sounds» (docs/tajweed/course.md): the explanation,
 * its tables and how to practise. No examples from the Quran: these lessons
 * come before the rules. Progress, steps in the address and «Lesson completed»
 * work as in the other lessons of the course.
 */
export function TajweedBasicsLesson({
  courseSlug,
  courseVersion,
  lessonSlug,
  title,
  chapter = null,
  reviewPending,
  nextLesson,
  explanation,
  tables,
  how,
  sources,
}: {
  courseSlug: string;
  courseVersion: string;
  lessonSlug: string;
  title: string;
  chapter?: { title: string; color: string; lessons: string[] } | null;
  reviewPending: boolean;
  nextLesson: { slug: string; title: string } | null;
  /** Drawn on the server: CourseNotes, the tables, CourseLessonSources. */
  explanation: ReactNode;
  tables: ReactNode;
  how: ReactNode;
  sources?: ReactNode;
}) {
  const { direction, formatNumber, locale, t } = useI18n();
  const { index, setIndex, go, onKeyDown } = useStepNavigation(STEPS.length, direction);
  const [ready, setReady] = useState(false);
  const [completed, setCompleted] = useState(false);
  const arabicFont = usePageLoaded();
  const sync = useTajweedProgressSync(courseSlug);
  const opened = useRef(false);
  useLessonOpened(courseSlug, lessonSlug);
  const slug = STEPS[index]!;
  const isLast = index === STEPS.length - 1;

  // Open on the linked step, else where the visitor left off.
  useEffect(() => {
    if (opened.current) return;
    opened.current = true;
    const saved = readTajweedProgress(courseSlug).lessons[lessonSlug];
    const linked = tajweedStepFromLocation(window.location.hash, window.location.search);
    const wanted = linked ?? (saved && saved.status !== "completed" ? saved.step_slug : null);
    setCompleted(saved?.status === "completed");
    const at = wanted ? STEPS.indexOf(wanted) : -1;
    if (at > 0) setIndex(at);
    setReady(true);
  }, [courseSlug, lessonSlug, setIndex]);

  useEffect(() => {
    if (!ready) return;
    const hash = `#${slug}`;
    if (window.location.hash !== hash && (index > 0 || window.location.hash)) {
      window.history.replaceState(null, "", `${window.location.pathname}${window.location.search}${hash}`);
    }
    writeTajweedProgress(recordTajweedStep(readTajweedProgress(courseSlug), lessonSlug, slug, courseVersion), courseSlug);
  }, [courseSlug, courseVersion, index, lessonSlug, ready, slug]);

  useEffect(() => {
    const listener = (event: KeyboardEvent) => { onKeyDown(event); };
    document.addEventListener("keydown", listener);
    return () => document.removeEventListener("keydown", listener);
  }, [onKeyDown]);

  const finish = () => {
    const progress = readTajweedProgress(courseSlug);
    if (progress.lessons[lessonSlug]?.status !== "completed") {
      trackCourseEvent({ course: courseSlug, lesson: lessonSlug, event: "lesson_completed" });
    }
    writeTajweedProgress(recordTajweedStep(progress, lessonSlug, slug, courseVersion, { completed: true }), courseSlug);
    setCompleted(true);
    trackEvent("lesson_complete", { course: courseSlug, lesson: lessonSlug });
    void sync();
  };

  const chapterCount = (item: { title: string; lessons: string[] }) => {
    const saved = readTajweedProgress(courseSlug).lessons;
    const done = item.lessons.filter((lesson) => saved[lesson]?.status === "completed").length;
    return t("tajweedCourse.chapterOf", {
      chapter: item.title,
      completed: formatNumber(done),
      total: formatNumber(item.lessons.length),
    });
  };

  const content: Record<string, ReactNode> = { intro: explanation, table: tables, how };

  return (
    <section
      className={`surface tajweed-lesson tajweed-basics${arabicFont ? " has-arabic-font" : ""}`}
      aria-label={title}
      aria-busy={!ready}
      data-testid="tajweed-lesson"
    >
      <div className="tajweed-lesson-status">
        {chapter ? (
          <p className="tajweed-lesson-chapter" data-testid="tajweed-lesson-chapter">
            <span className="tajweed-dot" style={{ background: chapter.color }} aria-hidden="true" />
            {chapter.title}
          </p>
        ) : null}
        <p aria-live="polite" data-testid="tajweed-lesson-counter">
          {t("tajweedCourse.stepOf", { current: formatNumber(index + 1), total: formatNumber(STEPS.length) })}
          <span className="sr-only">: {t(stepTitle(slug))}</span>
        </p>
        <span className="tajweed-breakdown-progress" aria-hidden="true">
          <span style={{ inlineSize: `${((index + 1) / STEPS.length) * 100}%` }} />
        </span>
      </div>

      <ol className="tajweed-lesson-steps">
        {STEPS.map((step, stepIndex) => (
          <li key={step} hidden={stepIndex !== index} className="tajweed-lesson-step" data-step={step}>
            <h2>{t(stepTitle(step))}</h2>
            {content[step]}
            {stepIndex === STEPS.length - 1 ? sources : null}
          </li>
        ))}
      </ol>

      <StepNav
        className="tajweed-lesson-nav"
        backLabel={t("tajweedCourse.previous")}
        nextLabel={isLast ? t("tajweedCourse.finish") : t("tajweedCourse.next")}
        onBack={() => go(-1)}
        onNext={isLast ? finish : () => go(1)}
        isFirst={index === 0}
        isLast={isLast}
      />
      <p className="tajweed-keyboard-hint">{t("tajweed.keyboardHint")}</p>

      {completed && isLast ? (
        <div className="tajweed-lesson-completed" role="status">
          <strong>{t("tajweedCourse.lessonCompleted")}</strong>
          {chapter ? <p data-testid="tajweed-course-chapter-count">{chapterCount(chapter)}</p> : null}
          <div>
            {nextLesson ? (
              <Link className="btn btn-primary" href={localizedPath(locale, `/tajweed/${nextLesson.slug}`)}>
                {t("tajweedCourse.nextLesson", { title: nextLesson.title })}
              </Link>
            ) : null}
            <Link className="btn btn-secondary" href={localizedPath(locale, "/tajweed")}>
              {t("tajweedCourse.allLessons")}
            </Link>
            <button type="button" className="btn btn-secondary" onClick={() => setIndex(0)}>
              {t("tajweedCourse.restart")}
            </button>
          </div>
        </div>
      ) : null}

      {reviewPending ? <p className="tajweed-review-note">{t("tajweed.reviewNote")}</p> : null}
    </section>
  );
}

/** The tables of a basics lesson, drawn on the server. */
export function TajweedBasicsTables({
  tables,
}: {
  tables: { title: string; columns: { label: string; arabic: boolean }[]; groups: { title: string; rows: string[][] }[] }[];
}) {
  return tables.map((table, tableIndex) => (
    <div className="tajweed-basics-table-wrap" key={tableIndex}>
      {table.title ? <h3>{table.title}</h3> : null}
      <table className="tajweed-basics-table" data-testid="tajweed-basics-table">
        <thead>
          <tr>
            {table.columns.map((column, columnIndex) => <th key={columnIndex} scope="col">{column.label}</th>)}
          </tr>
        </thead>
        {table.groups.map((group, groupIndex) => (
          <tbody key={groupIndex}>
            {group.title ? (
              <tr className="tajweed-basics-group">
                <th colSpan={table.columns.length} scope="colgroup">{group.title}</th>
              </tr>
            ) : null}
            {group.rows.map((row, rowIndex) => (
              <tr key={rowIndex}>
                {row.map((cell, cellIndex) => (table.columns[cellIndex]!.arabic ? (
                  <td key={cellIndex} className="tajweed-basics-arabic" lang="ar" dir="rtl" translate="no">{cell}</td>
                ) : (
                  <td key={cellIndex}>{cell}</td>
                )))}
              </tr>
            ))}
          </tbody>
        ))}
      </table>
    </div>
  ));
}
