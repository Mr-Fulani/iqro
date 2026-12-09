"use client";

import { useMemo, useSyncExternalStore } from "react";

import { parseQuizAttempts, QUIZ_ATTEMPTS_EVENT, quizAttemptsStorageKey, type QuizAttempts } from "../../lib/quiz";

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange);
  window.addEventListener(QUIZ_ATTEMPTS_EVENT, onChange);
  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(QUIZ_ATTEMPTS_EVENT, onChange);
  };
}

/** The results of a quiz on this device; `null` in server HTML and during hydration. */
export function useQuizAttempts(slug: string): QuizAttempts | null {
  const raw = useSyncExternalStore(
    subscribe,
    () => {
      try {
        return window.localStorage.getItem(quizAttemptsStorageKey(slug)) ?? "";
      } catch {
        return "";
      }
    },
    () => null,
  );
  return useMemo(() => (raw === null ? null : parseQuizAttempts(raw, slug)), [raw, slug]);
}
