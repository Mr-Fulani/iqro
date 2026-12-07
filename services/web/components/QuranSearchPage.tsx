"use client";

import { useEffect, useRef, useState } from "react";
import { api, Surah } from "../lib/api";
import { useI18n } from "../lib/i18n-context";
import { DEFAULT_TRANSLATION_BY_LOCALE, surahName } from "../lib/quran-content";
import {
  quranSearchLongEnough,
  quranSearchParts,
  quranSearchReference,
  quranSearchSurahs,
  type QuranSearchResponse,
  type QuranSearchResult,
} from "../lib/quran-search";
import { localizedPath } from "../lib/routing";
import { DuaSearchIcon } from "./DuaIcons";
import { IntentPrefetchLink } from "./IntentPrefetchLink";

type SearchState =
  | { status: "idle" }
  | { status: "loading" }
  | { status: "error" }
  | { status: "done"; count: number; page: number; hasNext: boolean; results: QuranSearchResult[] };

/** The translation the reader shows in this language, when one was chosen there. */
function chosenTranslation(locale: string): number | null {
  try {
    const raw = window.localStorage.getItem(`iqro_quran_reader_preference_v1:${locale}`);
    const sourceId = raw ? (JSON.parse(raw) as { translationSourceId?: unknown }).translationSourceId : null;
    if (Number.isSafeInteger(sourceId)) return sourceId as number;
  } catch {
    // The language's usual translation then.
  }
  return DEFAULT_TRANSLATION_BY_LOCALE[locale] ?? null;
}

/**
 * Ayahs that hold the words: Arabic letters search the text, anything else
 * the translation. Kept here and not in the shared API client, whose script
 * every page loads.
 */
function searchQuran(edition: string, params: {
  q: string;
  language: string;
  translation: number | null;
  page?: number;
}): Promise<QuranSearchResponse> {
  const query = new URLSearchParams({ q: params.q, language: params.language });
  if (params.translation) query.set("translation", String(params.translation));
  if (params.page && params.page > 1) query.set("page", String(params.page));
  return api.request<QuranSearchResponse>(
    `/api/v1/quran/editions/${encodeURIComponent(edition)}/search?${query}`,
  );
}

function Marked({ text, ranges }: { text: string; ranges: [number, number][] }) {
  return (
    <>
      {quranSearchParts(text, ranges).map((part, index) =>
        part.marked ? <mark key={index}>{part.text}</mark> : part.text)}
    </>
  );
}

/**
 * Search of the Quran's text and of the reader's translation, like the app's
 * (clients/iqro_mobile/lib/features/quran/quran_search_screen.dart). A number
 * like «2:255» and the name of a surah lead straight to the place.
 */
export default function QuranSearchPage({ edition, initialSurahs }: { edition: string; initialSurahs: Surah[] }) {
  const { locale, t, formatNumber } = useI18n();
  const [surahs, setSurahs] = useState(initialSurahs);
  const [query, setQuery] = useState("");
  const [submitted, setSubmitted] = useState("");
  const [attempt, setAttempt] = useState(0);
  const [search, setSearch] = useState<SearchState>({ status: "idle" });
  const [loadingMore, setLoadingMore] = useState(false);
  const [textView, setTextView] = useState(false);
  const request = useRef(0);

  useEffect(() => {
    // The query lives in the address, so «Back» from the reader returns to it.
    const initial = new URLSearchParams(window.location.search).get("q")?.trim() ?? "";
    if (initial) {
      setQuery(initial);
      if (quranSearchLongEnough(initial)) setSubmitted(initial);
    }
    try {
      setTextView(window.localStorage.getItem("iqro_quran_tab_view_v1") === "text");
    } catch {
      // The Mushaf then.
    }
    if (!initialSurahs.length) api.getSurahs(edition).then(setSurahs).catch(() => {});
  }, [edition, initialSurahs.length]);

  const trimmed = query.trim();
  // Typing waits a moment before it asks the server.
  useEffect(() => {
    if (!quranSearchLongEnough(trimmed)) {
      setSubmitted("");
      return;
    }
    const timer = window.setTimeout(() => setSubmitted(trimmed), 400);
    return () => window.clearTimeout(timer);
  }, [trimmed]);

  useEffect(() => {
    const current = ++request.current;
    if (!submitted) {
      setSearch({ status: "idle" });
      return;
    }
    setSearch({ status: "loading" });
    searchQuran(edition, { q: submitted, language: locale, translation: chosenTranslation(locale) })
      .then((found) => {
        if (current !== request.current) return;
        setSearch({ status: "done", count: found.count, page: 1, hasNext: found.has_next, results: found.results });
      })
      .catch(() => {
        if (current === request.current) setSearch({ status: "error" });
      });
  }, [attempt, edition, locale, submitted]);

  const onQueryChange = (value: string) => {
    setQuery(value);
    const url = new URL(window.location.href);
    if (value.trim()) url.searchParams.set("q", value.trim());
    else url.searchParams.delete("q");
    window.history.replaceState(window.history.state, "", url);
  };

  const more = () => {
    if (search.status !== "done" || loadingMore) return;
    const current = request.current;
    setLoadingMore(true);
    searchQuran(edition, {
      q: submitted,
      language: locale,
      translation: chosenTranslation(locale),
      page: search.page + 1,
    })
      .then((found) => {
        if (current !== request.current) return;
        setSearch({
          status: "done",
          count: found.count,
          page: search.page + 1,
          hasNext: found.has_next,
          results: [...search.results, ...found.results],
        });
      })
      .catch(() => {
        if (current === request.current) setSearch({ status: "error" });
      })
      .finally(() => setLoadingMore(false));
  };

  const ayahHref = (surah: number, ayah: number) =>
    localizedPath(locale, `/quran?surah=${surah}&ayah=${ayah}${textView ? "&view=text" : ""}`);
  const nameOf = (number: number) => {
    const surah = surahs.find((item) => item.number === number);
    return surah ? surahName(surah, locale) : t("common.surah", { surah: formatNumber(number) });
  };

  const reference = quranSearchReference(trimmed, surahs);
  const named = reference ? [] : quranSearchSurahs(trimmed, surahs);
  const jumps = (reference || named.length > 0) && (
    <div className="quran-search-jumps" data-testid="quran-search-jumps">
      {reference && (
        <IntentPrefetchLink
          href={ayahHref(reference.surah.number, reference.ayah)}
          className="more-card quran-search-jump"
          data-testid="quran-search-reference"
        >
          <strong>
            {surahName(reference.surah, locale)} · {t("common.ayah", { ayah: formatNumber(reference.ayah) })}
          </strong>
          <small>{reference.surah.number}:{reference.ayah}</small>
        </IntentPrefetchLink>
      )}
      {named.map((surah) => (
        <IntentPrefetchLink
          key={surah.number}
          href={ayahHref(surah.number, 1)}
          className="more-card quran-search-jump"
          data-testid={`quran-search-surah-${surah.number}`}
        >
          <strong>{formatNumber(surah.number)}. {surahName(surah, locale)}</strong>
          <small>{t("surahs.surah")}</small>
        </IntentPrefetchLink>
      ))}
    </div>
  );

  let body;
  if (!trimmed) {
    body = <p className="quran-search-note">{t("quranSearch.intro")}</p>;
  } else if (!quranSearchLongEnough(trimmed)) {
    body = jumps || <p className="quran-search-note">{t("dua.searchMinCharacters")}</p>;
  } else if (search.status === "error") {
    body = (
      <>
        {jumps}
        <div className="quran-search-note" role="alert">
          <p>{t("quranSearch.offline")}</p>
          <button type="button" className="btn btn-secondary" onClick={() => setAttempt((value) => value + 1)}>
            {t("dua.retry")}
          </button>
        </div>
      </>
    );
  } else if (search.status !== "done" || submitted !== trimmed) {
    body = (
      <>
        {jumps}
        <p className="quran-search-note" role="status">{t("common.loading")}</p>
      </>
    );
  } else if (search.results.length === 0) {
    body = jumps || <p className="quran-search-note" role="status">{t("quranSearch.empty")}</p>;
  } else {
    body = (
      <>
        {jumps}
        <p className="quran-search-count" role="status">
          {t("quranSearch.count", { count: formatNumber(search.count) })}
        </p>
        <ol className="quran-search-results" data-testid="quran-search-results">
          {search.results.map((result) => (
            <li key={result.verse_key}>
              <IntentPrefetchLink
                href={ayahHref(result.surah_number, result.ayah_number)}
                className="more-card quran-search-result"
                data-testid={`quran-search-result-${result.verse_key}`}
              >
                <span className="quran-search-result-title">
                  {nameOf(result.surah_number)} · {result.surah_number}:{result.ayah_number}
                </span>
                <span className="quran-arabic-text quran-search-arabic" lang="ar" dir="rtl">
                  <Marked text={result.text_uthmani} ranges={result.arabic_highlights} />
                </span>
                {result.translation && (
                  <span className="quran-search-translation">
                    <Marked text={result.translation} ranges={result.translation_highlights} />
                  </span>
                )}
              </IntentPrefetchLink>
            </li>
          ))}
        </ol>
        {search.hasNext && (
          <button
            type="button"
            className="btn btn-secondary quran-search-more"
            disabled={loadingMore}
            onClick={more}
            data-testid="quran-search-more"
          >
            {loadingMore ? t("common.loading") : t("quranSearch.more")}
          </button>
        )}
      </>
    );
  }

  return (
    <div className="more-page quran-search-page">
      <header className="more-head">
        <h1>{t("quranSearch.title")}</h1>
      </header>
      <label className="dua-search quran-search-field">
        <DuaSearchIcon />
        <span className="sr-only">{t("quranSearch.title")}</span>
        <input
          className="dua-search-input"
          type="search"
          value={query}
          onChange={(event) => onQueryChange(event.target.value)}
          placeholder={t("quranSearch.hint")}
          maxLength={100}
          enterKeyHint="search"
          autoFocus
        />
      </label>
      {body}
    </div>
  );
}
