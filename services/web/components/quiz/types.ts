import type { QuizCourse, QuizQuestion } from "../../lib/quiz";

/** A question as the player gets it: the explanation comes already drawn by the server. */
export type QuizPlayQuestion = Omit<QuizQuestion, "explanation">;

export type QuizPlayInfo = { slug: string; version: string; title: string; course: QuizCourse | null };
