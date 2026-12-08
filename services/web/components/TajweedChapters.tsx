"use client";

import Link from "next/link";
import { useState, type CSSProperties } from "react";

import { summarizeCourseProgress, type LessonOutline } from "../lib/course-progress";
import { useI18n } from "../lib/i18n-context";
import { localizedPath } from "../lib/routing";
import { inkOn } from "../lib/tajweed-course";
import { useTajweedProgress } from "../lib/use-tajweed-progress";

export type TajweedChapter = {
  slug: string;
  title: string;
  summary: string;
  /** What the reader does in most of its lessons, in the colour the Mushaf gives it. */
  color: string;
  /** The letter the chapter is about. */
  glyph: string;
  lessons: (LessonOutline & {
    title: string;
    /** The rule in plain words, as on its card in the Mushaf; the term without plain texts. */
    name: string;
    /** The colour of the rule's letters. */
    color: string;
    minutes: number;
  })[];
};

/**
 * The chapters of the course home (docs/tajweed/course.md, «Главная курса»): each a tinted
 * card with its letter, one plain line and a counter. The chapter of the current lesson is
 * open and shows its lessons as a path: done, current, ahead. Any lesson can be opened.
 */
export function TajweedChapters({ chapters }: { chapters: TajweedChapter[] }) {
  const { formatNumber, locale, t } = useI18n();
  const progress = useTajweedProgress();
  // Chapters the visitor opened or closed; the others follow the current lesson.
  const [toggled, setToggled] = useState<Record<string, boolean>>({});
  const saved = progress?.lessons ?? {};
  const started = Object.keys(saved).length > 0;
  const current = summarizeCourseProgress(chapters.flatMap((chapter) => chapter.lessons), { lessons: saved }).continueLesson;

  return (
    <section className="tajweed-chapters" aria-label={t("tajweedCourse.chapters")}>
      {chapters.map((chapter) => {
        const done = chapter.lessons.filter((lesson) => saved[lesson.slug]?.status === "completed").length;
        const total = chapter.lessons.length;
        const hasCurrent = chapter.lessons.some((lesson) => lesson.slug === current?.slug);
        const open = toggled[chapter.slug] ?? hasCurrent;
        const numbers = { completed: formatNumber(done), total: formatNumber(total) };
        return (
          <details
            key={chapter.slug}
            className="tajweed-chapter"
            style={{ "--tajweed-color": chapter.color, "--tajweed-ink": inkOn(chapter.color) } as CSSProperties}
            open={open}
            onToggle={(event) => {
              const now = event.currentTarget.open;
              if (now !== open) setToggled((value) => ({ ...value, [chapter.slug]: now }));
            }}
            data-testid={`tajweed-chapter-${chapter.slug}`}
          >
            <summary>
              <span className="tajweed-chapter-glyph" lang="ar" dir="rtl" aria-hidden="true">{chapter.glyph}</span>
              <h2>
                {chapter.title}
                <small>{chapter.summary}</small>
              </h2>
              <span
                className={`tajweed-chapter-count${done === total ? " is-done" : ""}`}
                aria-label={t("tajweedCourse.chapterProgress", numbers)}
              >
                {t("tajweedCourse.chapterCount", numbers)}
              </span>
            </summary>
            <ol className="tajweed-path">
              {chapter.lessons.map((lesson, index) => {
                const status = saved[lesson.slug]?.status;
                const isCurrent = lesson.slug === current?.slug;
                const hash = isCurrent && current?.stepSlug ? `#${current.stepSlug}` : "";
                const label = status === "completed"
                  ? t("tajweedCourse.statusCompleted")
                  : status === "in_progress" ? t("tajweedCourse.statusInProgress") : undefined;
                return (
                  <li key={lesson.slug}>
                    <Link
                      href={localizedPath(locale, `/tajweed/${lesson.slug}${hash}`)}
                      className="tajweed-path-row"
                      data-status={isCurrent ? "current" : status ?? "ahead"}
                    >
                      <span className="tajweed-path-mark" role="img" aria-label={label ?? formatNumber(index + 1)}>
                        {status === "completed" ? "✓" : formatNumber(index + 1)}
                      </span>
                      <span className="tajweed-path-copy">
                        <strong>{lesson.title}</strong>
                        <small>
                          <i className="tajweed-dot" style={{ background: lesson.color }} aria-hidden="true" />
                          {lesson.name ? <>{lesson.name}{" · "}</> : null}
                          {t("common.minutes", { count: formatNumber(lesson.minutes) })}
                          {status === "in_progress" && !isCurrent ? ` · ${label}` : ""}
                        </small>
                        {isCurrent ? (
                          <span className="btn btn-primary btn-sm">
                            {started ? t("tajweedCourse.continue") : t("tajweedCourse.lessonOpen")}
                          </span>
                        ) : null}
                      </span>
                    </Link>
                  </li>
                );
              })}
            </ol>
          </details>
        );
      })}
    </section>
  );
}
