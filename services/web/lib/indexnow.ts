import config from "./indexnow.json" with { type: "json" };
import type { ContentChange } from "./content-revalidation";
import { SUPPORTED_LOCALES } from "./i18n.ts";

/**
 * IndexNow tells Bing, Yandex and others which pages changed. The key is public
 * by design: search engines read it from `/<key>.txt` to check the site is ours.
 */
export const INDEXNOW_HOST = config.host;
export const INDEXNOW_KEY = config.key;
export const INDEXNOW_KEY_PATH = `/${config.key}.txt`;

const SURAH_COUNT = 114;
const MAX_URLS_PER_REQUEST = 10_000;

/** Pages, without the language prefix, whose content a published change touches. */
export function indexNowPathsForChange(change: ContentChange): string[] {
  switch (change.type) {
    case "site.social_profiles.changed":
      return [];
    case "site.announcements.changed":
      return ["/"];
    case "quran.edition.changed": {
      const edition = `/quran/${encodeURIComponent(change.edition)}`;
      return [
        "/quran",
        edition,
        ...Array.from({ length: SURAH_COUNT }, (_, index) => `${edition}/surah/${index + 1}`),
      ];
    }
    case "dua.collection.changed":
      return ["/dua", `/dua/${change.collection}`];
    case "salah.course.changed":
      return ["/salah"];
    case "names.collection.changed":
      return ["/names", "/courses"];
    case "tajweed.course.changed":
      return ["/tajweed"];
    case "courses.catalog.changed":
      return ["/courses"];
    case "courses.course.changed":
      return ["/courses", `/courses/${change.course}`];
    case "quizzes.quiz.changed":
      return ["/quiz", `/quiz/${change.quiz}`];
    case "audio.reciter.changed":
      return ["/audio", "/audio/reciters", `/audio/reciters/${change.reciter_id}`];
    case "audio.recitation.changed":
      return [
        "/audio",
        "/audio/reciters",
        `/audio/reciters/${change.reciter_id}`,
        `/audio/recitations/${change.recitation_id}`,
      ];
  }
}

export function indexNowUrls(paths: readonly string[], origin: string): string[] {
  return paths.flatMap((path) =>
    SUPPORTED_LOCALES.map((locale) =>
      new URL(path === "/" ? `/${locale}` : `/${locale}${path}`, origin).toString(),
    ),
  );
}

/**
 * Sends changed pages to IndexNow. Only the production site does: the key
 * proves ownership of that host alone. Never throws: a missed ping only
 * means search engines find the change on their next regular visit.
 */
export async function submitToIndexNow(
  paths: readonly string[],
  siteOrigin: URL,
  send: typeof fetch = fetch,
): Promise<number> {
  if (siteOrigin.host !== INDEXNOW_HOST || paths.length === 0) return 0;
  const urlList = indexNowUrls(paths, siteOrigin.origin).slice(0, MAX_URLS_PER_REQUEST);
  try {
    const response = await send(config.endpoint, {
      method: "POST",
      headers: { "Content-Type": "application/json; charset=utf-8" },
      body: JSON.stringify({
        host: INDEXNOW_HOST,
        key: INDEXNOW_KEY,
        keyLocation: new URL(INDEXNOW_KEY_PATH, siteOrigin.origin).toString(),
        urlList,
      }),
      signal: AbortSignal.timeout(10_000),
    });
    if (!response.ok) {
      console.error(`IndexNow rejected ${urlList.length} URLs: HTTP ${response.status}`);
      return 0;
    }
    return urlList.length;
  } catch (error) {
    console.error("IndexNow is unavailable", error);
    return 0;
  }
}
