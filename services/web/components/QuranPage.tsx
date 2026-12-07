"use client";

import {
  Fragment,
  Suspense,
  lazy,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from "react";
import dynamic from "next/dynamic";
import { useSearchParams } from "next/navigation";
import {
  MushafAudioPlayer,
  type AyahPlaybackTrigger,
} from "./MushafAudioPlayer";
import { useMushafPages } from "./useMushafPages";
import { mushafScriptWordContent, mushafScriptWordStyle, useMushafScript } from "./useMushafScript";
import {
  MUSHAF_VARIANT_PREFERENCE_KEY, mushafPageEnds, readerDigits, readMushafVariantPreference, selectedMushaf,
} from "../lib/mushaf-script";
import { useTajweed } from "./useTajweed";
import { TajweedLegend } from "./TajweedLegend";
import { MushafPageTurn } from "./MushafPageTurn";
import { IntentPrefetchLink } from "./IntentPrefetchLink";
import { MushafGestureSurface } from "./MushafGestureSurface";
import { ReaderBookmarksDialog } from "./ReaderBookmarksDialog";
import { ayahGlyphs, QuranFoundationMushafPageView } from "./QuranFoundationMushafPage";
import {
  PrayerReadingSessionBar,
  type PrayerReadingSessionConfig,
} from "./PrayerReadingSessionBar";
import { ReadingActivityTracker } from "./ReadingActivityTracker";
import { FavoriteBookmarkIcon } from "./FavoriteBookmarkIcon";
import { ShareIcon } from "./ShareIcon";
import type { AyahShareTarget } from "./AyahShareDialog";
import { wordRangeShare } from "../lib/word-range-share";
import { MUSHAF_TAFSIR_KEY, resolveTafsirEnabled, tafsirDefaultKey } from "../lib/tafsir-default";
import { tafsirGroupStart } from "../lib/tafsir-groups";
import { ShareDialogBoundary } from "./ShareDialogBoundary";
import { MushafReaderLayout, MushafReaderPanel, MushafReaderSettings } from "./MushafReaderLayout";
import type {
  AudioPlayerControlRequest,
  AudioPlaybackSettings,
} from "./SegmentedAudioPlayer";
import {
  api,
  ApiError,
  Ayah,
  OfflineMutationQueuedError,
  type AyahAnnotation,
  type Bookmark,
  type AyahTafsir,
  Hizb,
  Juz,
  QuranDivision,
  QuranEdition,
  QuranFoundationMushaf,
  QuranTranslationEdition,
  type QuranTafsirEdition,
  RubElHizb,
  Surah,
  type AyahTranslation,
  type PrayerReadingPrayer,
  type Recitation,
} from "../lib/api";
import { reciterName } from "../lib/audio-content";
import { recitationStyleLabel, wordTimingFallbackRecitations } from "../lib/reciter-catalog";
import { indexAyahBookmarks } from "../lib/ayah-bookmarks";
import {
  indexAyahAnnotations,
  normalizeAyahHighlightColor,
  type AyahHighlightColorKey,
} from "../lib/ayah-annotations";
import { SYNC_STATE_EVENT } from "../lib/sync-state";
import { useAuth } from "../lib/auth-context";
import { contentShareText, shareTextOnly } from "../lib/content-share";
import { useI18n } from "../lib/i18n-context";
import type { PublishedQuranReaderPreview } from "../lib/public-content";
import { DEFAULT_TRANSLATION_BY_LOCALE, editionName as localizedEditionName, quranAyahPath, quranEditionPath, quranSurahPath, surahName as localizedSurahName } from "../lib/quran-content";
import { localizedPath } from "../lib/routing";
import { trackEvent } from "../lib/analytics";
import { isTajweedMushaf, tajweedWordIndex, type TajweedSelection } from "../lib/tajweed";
import {
  ayahDisplayText,
  ayahTextParts,
  sameWord,
  wordKey,
  wordRangeContains,
  wordRangeCount,
  type QuranWord,
  type QuranWordRange,
} from "../lib/word-range";
import { holdInView } from "../lib/hold-in-view";
import { WordRangeHandles, useWordSelection } from "./WordSelection";
import { QuranPlainText } from "./QuranPlainText";
import { QuranQuarterMark } from "./QuranQuarterMark";
import { quarterMarkMessage, quarterStartingIn, quarterStartKey } from "../lib/quran-marks";
import { LAST_SURAH, NextSurahCard, QuranEnd, usePullToNext } from "./NextSurah";
import {
  ReaderSwipeHint,
  ReaderSwipeReveal,
  markReaderSwipeHintLearned,
  useReaderSwipe,
  useReaderSwipeHint,
  type ReaderSwipeDirection,
} from "./ReaderSwipe";

// Loaded on first use so the reader's initial bundle stays within its budget.
const AyahAnnotationDialog = dynamic(() => import("./AyahAnnotationDialog"), { ssr: false });
const MemorizeAyahDialog = dynamic(() => import("./MemorizeAyahDialog"), { ssr: false });
const TajweedCard = dynamic(() => import("./TajweedCard"), { ssr: false });
const TajweedBreakdown = dynamic(() => import("./TajweedBreakdown"), { ssr: false });
const WordRangeBar = dynamic(() => import("./WordRangeBar"), { ssr: false });
const NO_AYAH_KEYS: string[] = [];
// The share dialog is loaded again after a failed load, as React.lazy keeps it.
const loadAyahShareDialog = () => lazy(() => import("./AyahShareDialog"));
let AyahShareDialog = loadAyahShareDialog();
function reloadAyahShareDialog() {
  AyahShareDialog = loadAyahShareDialog();
}

const arabicNumber = new Intl.NumberFormat("ar-EG");

// The end-of-ayah sign with Arabic-Indic digits, ﴿١٢﴾, as the app draws it.
function ayahEndMarker(ayahNumber: number): string {
  return `\uFD3F${arabicNumber.format(ayahNumber)}\uFD3E`;
}

function positiveInteger(value: string | null): number | null {
  if (value === null || !/^\d+$/.test(value)) return null;
  const parsed = Number(value);
  return Number.isSafeInteger(parsed) && parsed > 0 ? parsed : null;
}

const PRAYER_READING_PRAYERS = new Set<PrayerReadingPrayer>([
  "fajr",
  "dhuhr",
  "asr",
  "maghrib",
  "isha",
]);

/** How long a reached quarter's pill and ayah tint stay, fade included. */
const QUARTER_MARK_MS = 2500;
const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

const TRANSLATION_PREFERENCE_KEY_PREFIX = "iqro_quran_translation_v2";
const READER_PREFERENCE_KEY_PREFIX = "iqro_quran_reader_preference_v1";
const DEFAULT_TAFSIR_BY_LOCALE: Record<string, number | null> = {
  ar: 16,
  en: 169,
  ru: 170,
  tr: null,
};

import {
  readLocalReadingPosition,
  writeLocalReadingPosition,
} from "../lib/reading-position-storage";

type TranslationPreference = {
  enabled: boolean;
  sourceId: number | null;
};

type ReaderPreference = {
  translationEnabled: boolean;
  translationSourceId: number | null;
  tafsirEnabled: boolean;
  tafsirSourceId: number | null;
};

type ReadingPlaceCandidate = {
  editionCode: string;
  pageNumber: number;
  surahNumber?: number;
  ayahNumber?: number;
  requestId: number;
  sourceId?: number;
};

function translationPreferenceKey(locale: string): string {
  return `${TRANSLATION_PREFERENCE_KEY_PREFIX}:${locale}`;
}

function readLegacyTranslationPreference(locale: string): TranslationPreference | null {
  try {
    const raw = window.localStorage.getItem(translationPreferenceKey(locale));
    if (!raw) return null;
    const parsed = JSON.parse(raw) as Partial<TranslationPreference>;
    if (typeof parsed.enabled !== "boolean") return null;
    if (parsed.sourceId !== null && !Number.isSafeInteger(parsed.sourceId)) return null;
    return { enabled: parsed.enabled, sourceId: parsed.sourceId ?? null };
  } catch {
    return null;
  }
}

function readerPreferenceKey(locale: string): string {
  return `${READER_PREFERENCE_KEY_PREFIX}:${locale}`;
}

function writeMushafVariantPreference(sourceId: number | null): void {
  try {
    window.localStorage.setItem(
      MUSHAF_VARIANT_PREFERENCE_KEY,
      sourceId === null ? "auto" : String(sourceId),
    );
  } catch {
    // Reading remains available when browser storage is blocked.
  }
}

function readReaderPreference(locale: string): ReaderPreference | null {
  try {
    const raw = window.localStorage.getItem(readerPreferenceKey(locale));
    if (!raw) return null;
    const parsed = JSON.parse(raw) as Partial<ReaderPreference>;
    if (
      typeof parsed.translationEnabled !== "boolean"
      || typeof parsed.tafsirEnabled !== "boolean"
      || (parsed.translationSourceId !== null && !Number.isSafeInteger(parsed.translationSourceId))
      || (parsed.tafsirSourceId !== null && !Number.isSafeInteger(parsed.tafsirSourceId))
    ) {
      return null;
    }
    return {
      translationEnabled: parsed.translationEnabled,
      translationSourceId: parsed.translationSourceId ?? null,
      tafsirEnabled: parsed.tafsirEnabled,
      tafsirSourceId: parsed.tafsirSourceId ?? null,
    };
  } catch {
    return null;
  }
}

function writeReaderPreference(locale: string, preference: ReaderPreference): void {
  try {
    window.localStorage.setItem(readerPreferenceKey(locale), JSON.stringify(preference));
  } catch {
    // Server persistence remains authoritative when browser storage is unavailable.
  }
}

function preferenceFingerprint(preference: ReaderPreference): string {
  return JSON.stringify(preference);
}

function tafsirForVerse(
  tafsirs: AyahTafsir[],
  surahNumber: number,
  ayahNumber: number,
): AyahTafsir | undefined {
  const verseKey = `${surahNumber}:${ayahNumber}`;
  const exact = tafsirs.find((tafsir) => tafsir.verse_key === verseKey);
  if (exact) return exact;
  return tafsirs.find(
    (tafsir) =>
      tafsir.start_surah_number === surahNumber
      && tafsir.end_surah_number === surahNumber
      && tafsir.start_ayah_number <= ayahNumber
      && tafsir.end_ayah_number >= ayahNumber,
  );
}

function translationFootnoteTexts(footNotes: AyahTranslation["foot_notes"]): string[] {
  const candidates = Array.isArray(footNotes) ? footNotes : Object.values(footNotes);
  return candidates.flatMap((note) => {
    if (typeof note === "string") return note.trim() ? [note.trim()] : [];
    if (!note || typeof note !== "object" || !("text" in note)) return [];
    const text = note.text;
    return typeof text === "string" && text.trim() ? [text.trim()] : [];
  });
}

function TranslationFootnotes({ footNotes }: { footNotes: AyahTranslation["foot_notes"] }) {
  const { t } = useI18n();
  const notes = translationFootnoteTexts(footNotes);
  if (notes.length === 0) return null;

  return (
    <details className="translation-footnotes">
      <summary>
        {t("quran.translationFootnotes")} <span>({notes.length})</span>
      </summary>
      <ol>
        {notes.map((note, index) => (
          <li key={`${index}-${note.slice(0, 32)}`}>
            <span>[{index + 1}]</span>
            <p>{note}</p>
          </li>
        ))}
      </ol>
    </details>
  );
}

function expandVerseMapping(mapping: Record<string, string>): string[] {
  const keys: string[] = [];
  for (const [surah, ranges] of Object.entries(mapping)) {
    for (const range of ranges.split(",")) {
      const match = range.trim().match(/^(\d+)(?:-(\d+))?$/);
      if (!match) continue;
      const start = Number(match[1]);
      const end = Number(match[2] || match[1]);
      for (let ayah = start; ayah <= end; ayah += 1) keys.push(`${surah}:${ayah}`);
    }
  }
  return keys;
}

function divisionAtAyah(divisions: QuranDivision[], ayahKey: string | null): number | "" {
  if (!ayahKey) return "";
  const [surah, ayah] = ayahKey.split(":").map(Number);
  const position = surah * 1000 + ayah;
  return divisions.find((division) => position >= division.start_ayah.surah * 1000 + division.start_ayah.number
    && position <= division.end_ayah.surah * 1000 + division.end_ayah.number)?.number ?? "";
}

/** The ayah an address like /quran/madani-hafs/surah/87/ayah/1 opens at. */
export type QuranReaderLink = { surah: number; ayah: number };

function QuranContent({ link }: { link?: QuranReaderLink }) {
  const searchParams = useSearchParams();
  // A query of its own (a bookmark, a notification) wins over the address.
  const pathLink = link && !searchParams.get("surah") && !searchParams.get("page") ? link : null;
  const rawSurahParam = pathLink?.surah ?? positiveInteger(searchParams.get("surah"));
  const deepLinkSurah = rawSurahParam || 1;
  const deepLinkAyah = pathLink?.ayah ?? positiveInteger(searchParams.get("ayah"));
  const deepLinkKey = deepLinkAyah === null ? null : `${deepLinkSurah}:${deepLinkAyah}`;
  const deepLinkPageCandidate = positiveInteger(searchParams.get("page"));
  const deepLinkPage = deepLinkPageCandidate !== null && deepLinkPageCandidate <= 604
    ? deepLinkPageCandidate
    : null;
  const hasExplicitDeepLink = Boolean(rawSurahParam || deepLinkAyah || deepLinkPageCandidate);
  // The phone's Quran tab opens the reader in the mode chosen there.
  // A shared ayah opens in the text, with its translation, tafsir and audio.
  const textLink = searchParams.get("view") === "text" || (pathLink !== null && searchParams.get("view") !== "mushaf");

  // Server and first browser render must agree. Restore browser state after hydration.
  const [initialLocalPosition, setInitialLocalPosition] =
    useState<ReturnType<typeof readLocalReadingPosition>>(null);
  const [localPositionReady, setLocalPositionReady] = useState(false);

  const prayerReadingConfig = useMemo<PrayerReadingSessionConfig | null>(() => {
    if (searchParams.get("mode") !== "after-prayer") return null;
    const prayer = searchParams.get("prayer") as PrayerReadingPrayer | null;
    const localDate = searchParams.get("prayer_date");
    const timezoneName = searchParams.get("prayer_timezone");
    const metricValue = searchParams.get("prayer_metric") || "pages";
    const metric = metricValue === "minutes" || metricValue === "ayahs" ? metricValue : "pages";
    const targetPages = Number(searchParams.get("prayer_target"));
    const creditedPages = Number(searchParams.get("prayer_credited") || 0);
    const checkInId = searchParams.get("check_in_id");
    const checkInRevision = positiveInteger(searchParams.get("check_in_revision"));
    const hasValidExistingCheckIn = checkInId !== null || checkInRevision !== null
      ? Boolean(checkInId && UUID_PATTERN.test(checkInId) && checkInRevision)
      : true;
    if (
      prayer === null
      || !PRAYER_READING_PRAYERS.has(prayer)
      || localDate === null
      || !/^\d{4}-\d{2}-\d{2}$/.test(localDate)
      || timezoneName === null
      || timezoneName.length > 64
      || !["pages", "minutes", "ayahs"].includes(metricValue)
      || !Number.isFinite(targetPages) || targetPages <= 0
      || !Number.isFinite(creditedPages) || creditedPages < 0
      || targetPages > (metric === "minutes" ? 1440 : metric === "ayahs" ? 6236 : 604)
      || creditedPages > (metric === "minutes" ? 1440 : metric === "ayahs" ? 6236 : 604)
      || (metric !== "minutes" && (!Number.isInteger(targetPages) || !Number.isInteger(creditedPages)))
      || !hasValidExistingCheckIn
    ) {
      return null;
    }
    return {
      prayer,
      localDate,
      timezoneName,
      targetPages,
      creditedPages,
      metric,
      checkInId,
      checkInRevision,
    };
  }, [searchParams]);

  const { isLoggedIn, isLoading: authLoading, loginGuest, session } = useAuth();
  const { formatNumber, locale, t } = useI18n();
  const [editions, setEditions] = useState<QuranEdition[]>([]);
  const [selectedEdition, setSelectedEdition] = useState<string>("madani-hafs");
  const [surahs, setSurahs] = useState<Surah[]>([]);
  const [selectedSurah, setSelectedSurah] = useState<number>(
    rawSurahParam || 1,
  );
  const [ayahs, setAyahs] = useState<Ayah[]>([]);
  const reportedSurahs = useRef(new Set<number>());

  // «surah_open» once per surah and visit, after it has stayed the current one
  // for a few seconds: the restored reading position and paging past a surah
  // do not count.
  useEffect(() => {
    if (reportedSurahs.current.has(selectedSurah)) return;
    const timer = setTimeout(() => {
      reportedSurahs.current.add(selectedSurah);
      trackEvent("surah_open", { surah: selectedSurah });
    }, 3_000);
    return () => clearTimeout(timer);
  }, [selectedSurah]);
  const [translationEditions, setTranslationEditions] = useState<QuranTranslationEdition[]>([]);
  const [selectedTranslationId, setSelectedTranslationId] = useState<number | null>(null);
  const [translationEnabled, setTranslationEnabled] = useState(false);
  const [translationPreferenceReady, setTranslationPreferenceReady] = useState(false);
  const [translationsByVerse, setTranslationsByVerse] = useState<
    Record<string, AyahTranslation>
  >({});
  const [translationLoading, setTranslationLoading] = useState(false);
  const [translationError, setTranslationError] = useState(false);
  const [tafsirEditions, setTafsirEditions] = useState<QuranTafsirEdition[]>([]);
  const [selectedTafsirId, setSelectedTafsirId] = useState<number | null>(null);
  const [tafsirEnabled, setTafsirEnabled] = useState(false);
  // The Mushaf shows its tafsir panel only to a reader who switched the tafsir on.
  const [mushafTafsir, setMushafTafsir] = useState(false);
  const [tafsirRecords, setTafsirRecords] = useState<AyahTafsir[]>([]);
  const [tafsirLoading, setTafsirLoading] = useState(false);
  const [tafsirError, setTafsirError] = useState(false);
  const [expandedTafsirVerse, setExpandedTafsirVerse] = useState<string | null>(null);
  const [preferenceSyncError, setPreferenceSyncError] = useState(false);
  const readerPreferenceLocale = useRef<string | null>(null);
  const readerPreferenceRevisions = useRef<Record<string, number>>({});
  const readerPreferenceFingerprints = useRef<Record<string, string>>({});
  const readerPreferenceSaveChain = useRef<Promise<void>>(Promise.resolve());
  const [juz, setJuz] = useState<Juz[]>([]);
  const [hizb, setHizb] = useState<Hizb[]>([]);
  const [rubElHizb, setRubElHizb] = useState<RubElHizb[]>([]);
  // A new rub al-hizb quarter the reader reached: a pill with its name and a
  // tint on its first ayah, for a moment. It is announced again each time the
  // reader comes back to it, but not while it stays in view.
  const [quarterMark, setQuarterMark] = useState<RubElHizb | null>(null);
  const lastQuarterMark = useRef<number | null>(null);
  const quarterMarkTimer = useRef<number | undefined>(undefined);
  const quarterMarkPage = useRef<number | null>(null);
  const reachQuarter = useCallback((quarter: RubElHizb | null, announce: boolean) => {
    if (!quarter) {
      lastQuarterMark.current = null;
      return;
    }
    if (quarter.number === lastQuarterMark.current) return;
    lastQuarterMark.current = quarter.number;
    if (!announce) return;
    window.clearTimeout(quarterMarkTimer.current);
    setQuarterMark(quarter);
    quarterMarkTimer.current = window.setTimeout(() => setQuarterMark(null), QUARTER_MARK_MS);
  }, []);
  useEffect(() => () => window.clearTimeout(quarterMarkTimer.current), []);
  // The plain text reports the ayahs whose start a scroll left in view.
  const reachPlainQuarter = useCallback((verseKeys: string[]) => {
    reachQuarter(quarterStartingIn(rubElHizbRef.current, verseKeys), true);
  }, [reachQuarter]);
  // Read by the text's scroll listener, which must not restart when they load.
  const rubElHizbRef = useRef<RubElHizb[]>([]);
  useEffect(() => { rubElHizbRef.current = rubElHizb; }, [rubElHizb]);
  const [currentPage, setCurrentPage] = useState<number>(
    deepLinkPage || 1,
  );
  const [viewMode, setViewMode] = useState<"text" | "mushaf">(textLink ? "text" : "mushaf");
  const [foundationMushafs, setFoundationMushafs] = useState<QuranFoundationMushaf[]>([]);
  const [selectedFoundationMushafId, setSelectedFoundationMushafId] = useState<number | null>(null);
  const [selectedMushafAyah, setSelectedMushafAyah] = useState<string | null>(null);
  const [playingMushafAyah, setPlayingMushafAyah] = useState<string | null>(null);
  const [mushafRecitationId, setMushafRecitationId] = useState("");
  const [mushafRecitations, setMushafRecitations] = useState<Recitation[]>([]);
  const [wordRange, setWordRange] = useState<{ range: QuranWordRange; count: number } | null>(null);
  const [playingWord, setPlayingWord] = useState<QuranWord | null>(null);
  const [wordArea, setWordArea] = useState<HTMLElement | null>(null);
  // The surah as plain Arabic text, opened by a swipe at this ayah.
  const [plainTextAyah, setPlainTextAyah] = useState<number | null>(null);
  // Counts the jumps made in the plain text: each opens it anew at its ayah.
  const [plainTextJumps, setPlainTextJumps] = useState(0);
  const [plainWordArea, setPlainWordArea] = useState<HTMLElement | null>(null);
  const [textSurface, setTextSurface] = useState<HTMLElement | null>(null);
  const [mushafFromText, setMushafFromText] = useState(false);
  const [tajweedSelection, setTajweedSelection] = useState<TajweedSelection | null>(null);
  const [breakdownAyah, setBreakdownAyah] = useState<string | null>(null);
  const [isAudioPlaying, setIsAudioPlaying] = useState(false);
  const [isImmersiveReader, setIsImmersiveReader] = useState(false);
  const [playAyahRequest, setPlayAyahRequest] = useState<AyahPlaybackTrigger | null>(null);
  const [playerControlRequest, setPlayerControlRequest] = useState<AudioPlayerControlRequest | null>(null);
  const [audioSettings, setAudioSettings] = useState<AudioPlaybackSettings>({
    repeatMode: "off",
    playbackRate: 1,
  });
  const pendingNavigationPage = useRef<number | null>(null);
  const initializedAyahEdition = useRef<string | null>(null);
  const textReadingAyah = useRef<string | null>(null);
  const handledDeepLink = useRef<string | null>(null);
  const handledPageDeepLink = useRef<number | null>(null);
  const pendingTextAyah = useRef<string | null>(null);
  const releaseTextAyah = useRef<() => void>(() => {});
  const pendingMushafAyah = useRef<string | null>(null);
  const lastMushafLocation = useRef<{ sourceId: number | null; ayah: string | null; page: number } | null>(null);
  const handledPrayerReadingStart = useRef(false);
  const ayahPlaybackRequestId = useRef(0);
  const playerControlRequestId = useRef(0);
  const selectedFoundationMushaf = useMemo(
    () => foundationMushafs.find((mushaf) => mushaf.source_id === selectedFoundationMushafId) || null,
    [foundationMushafs, selectedFoundationMushafId],
  );
  const mushafPageCount = selectedFoundationMushaf?.pages_count || 604;
  const [foundationIndex, setFoundationIndex] = useState<{
    sourceId: number; versePages: Record<string, number[]>;
  } | null>(null);
  const [foundationIndexError, setFoundationIndexError] = useState(false);
  const versePages = foundationIndex?.sourceId === selectedFoundationMushafId
    ? foundationIndex.versePages : null;
  const sourcePageFor = useCallback((key: string, fallback: number) =>
    versePages?.[key]?.includes(fallback) ? fallback : versePages?.[key]?.[0]
      ?? Math.min(mushafPageCount, fallback), [versePages, mushafPageCount]);
  useEffect(() => {
    if (!selectedFoundationMushaf) return;
    let cancelled = false;
    const source = selectedFoundationMushaf;
    setFoundationIndexError(false);
    void api.getQuranFoundationMushafIndex(source.source_id).then((index) => {
      if (cancelled) return;
      if (index.source_checksum_sha256 !== source.source_checksum_sha256) throw new Error("Mushaf index version changed");
      setFoundationIndex({ sourceId: source.source_id, versePages: index.verse_pages });
      const reference = pendingMushafAyah.current;
      if (reference && index.verse_pages[reference]?.length) setCurrentPage((page) =>
        index.verse_pages[reference].includes(page) ? page : index.verse_pages[reference][0]);
      else setCurrentPage((page) => Math.min(page, index.pages_count));
    }).catch(() => { if (!cancelled) { setFoundationIndex(null); setFoundationIndexError(true); } });
    return () => { cancelled = true; };
  }, [selectedFoundationMushaf]);
  const { foundationPage: foundationMushafPage, loading: pageLoading, error: pageError } = useMushafPages(
    selectedFoundationMushaf, currentPage,
    viewMode === "mushaf" && localPositionReady,
  );
  const foundationPageLoading = pageLoading;
  // Only the page on screen: the current page passes through transient values
  // while the page index resolves.
  const tajweed = useTajweed(
    foundationMushafPage ? [foundationMushafPage.page_number] : [],
    viewMode === "mushaf" && Boolean(selectedFoundationMushaf && isTajweedMushaf(selectedFoundationMushaf)),
  );
  const tajweedPage = tajweed?.pages.find((page) => page.page_number === foundationMushafPage?.page_number) ?? null;
  const tajweedWords = useMemo(
    () => tajweedPage ? new Set(tajweedWordIndex(tajweedPage.ayahs).keys()) : undefined,
    [tajweedPage],
  );
  const handleSelectTajweedWord = useCallback((verseKey: string, position: number) => {
    setTajweedSelection({ kind: "word", verseKey, position });
  }, []);
  const selectedTranslation = useMemo(
    () =>
      translationEditions.find((edition) => edition.source_id === selectedTranslationId) || null,
    [selectedTranslationId, translationEditions],
  );
  const selectedTafsir = useMemo(
    () => tafsirEditions.find((edition) => edition.source_id === selectedTafsirId) || null,
    [selectedTafsirId, tafsirEditions],
  );
  const mushafVerseKeys = useMemo(() => {
    if (foundationMushafPage) return foundationMushafPage.verse_keys ?? expandVerseMapping(foundationMushafPage.verse_mapping);
    if (viewMode === "mushaf") return [];
    return ayahs
      .filter((ayah) => ayah.pages.includes(currentPage))
      .map((ayah) => `${ayah.surah_number}:${ayah.number}`);
  }, [ayahs, currentPage, foundationMushafPage, viewMode]);
  const currentAyahKey = viewMode === "mushaf"
    ? (selectedMushafAyah && mushafVerseKeys.includes(selectedMushafAyah) ? selectedMushafAyah : mushafVerseKeys[0] ?? null)
    : selectedMushafAyah?.startsWith(`${selectedSurah}:`) ? selectedMushafAyah : `${selectedSurah}:1`;
  const currentAyah = ayahs.find((ayah) => `${ayah.surah_number}:${ayah.number}` === currentAyahKey);
  // A turned Mushaf page that starts a quarter announces it; the page the
  // reader opened on does not.
  useEffect(() => {
    if (viewMode !== "mushaf") {
      quarterMarkPage.current = null;
      return;
    }
    if (!foundationMushafPage || rubElHizb.length === 0) return;
    const page = foundationMushafPage.page_number;
    if (quarterMarkPage.current === page) return;
    const turned = quarterMarkPage.current !== null;
    quarterMarkPage.current = page;
    reachQuarter(quarterStartingIn(rubElHizb, mushafVerseKeys), turned);
  }, [foundationMushafPage, mushafVerseKeys, reachQuarter, rubElHizb, viewMode]);
  const markedQuarterKey = quarterMark ? quarterStartKey(quarterMark) : null;
  const quarterMarkLabel = quarterMark
    ? (() => {
      const message = quarterMarkMessage(quarterMark);
      return t(message.key, message.variables);
    })()
    : null;
  const [resolvedCanonicalPage, setResolvedCanonicalPage] = useState<{ key: string; page: number } | null>(null);
  const canonicalPage = viewMode === "text" ? currentPage :
    (currentAyah?.pages.includes(currentPage) ? currentPage : currentAyah?.pages[0])
    ?? (resolvedCanonicalPage?.key === currentAyahKey ? resolvedCanonicalPage.page : null);
  useEffect(() => {
    if (viewMode !== "mushaf" || !currentAyahKey || currentAyah?.pages.length) return;
    let cancelled = false;
    const [surah, ayah] = currentAyahKey.split(":").map(Number);
    void api.getAyah(selectedEdition, surah, ayah).then((value) => {
      if (!cancelled && value.pages.length) setResolvedCanonicalPage({ key: currentAyahKey, page: value.pages[0] });
    }).catch(() => undefined);
    return () => { cancelled = true; };
  }, [currentAyahKey, currentAyah, selectedEdition, viewMode]);

  // A restored position or a layout change may precede the source index.
  // Resolve by verse when both are ready, never reuse a different layout's page.
  useEffect(() => {
    const target = pendingMushafAyah.current;
    if (viewMode === "mushaf" && target && versePages?.[target]?.length) {
      setCurrentPage((page) => versePages[target].includes(page) ? page : versePages[target][0]);
      pendingNavigationPage.current = null;
      if (selectedMushafAyah !== target) pendingMushafAyah.current = null;
    }
  }, [versePages, selectedMushafAyah, viewMode, currentPage]);

  // Page data establishes the reading position; loading a surah must not navigate.
  useEffect(() => {
    if (viewMode !== "mushaf" || !currentAyahKey || initializedAyahEdition.current !== selectedEdition) return;
    if (deepLinkKey && handledDeepLink.current !== deepLinkKey) return;
    if (pendingNavigationPage.current !== null || (pendingMushafAyah.current && pendingMushafAyah.current !== currentAyahKey)) return;
    setSelectedSurah(Number(currentAyahKey.split(":")[0]));
  }, [ayahs, currentAyahKey, deepLinkKey, selectedEdition, viewMode]);
  const requiredTranslationSurahs = useMemo(() => {
    if (viewMode === "text") return [selectedSurah];
    const pageSurahs = mushafVerseKeys.map((key) => Number(key.split(":")[0]));
    return [...new Set(pageSurahs.length ? pageSurahs : [selectedSurah])].filter(Number.isSafeInteger);
  }, [mushafVerseKeys, selectedSurah, viewMode]);
  const translationSurahKey = requiredTranslationSurahs.join(",");
  const mushafTranslations = useMemo(
    () => mushafVerseKeys.map((key) => translationsByVerse[key]).filter(Boolean),
    [mushafVerseKeys, translationsByVerse],
  );
  const tafsirsByVerse = useMemo(() => {
    const entries = [
      ...ayahs.map((ayah) => `${ayah.surah_number}:${ayah.number}`),
      ...mushafVerseKeys,
    ].map((key) => {
      const [surahNumber, ayahNumber] = key.split(":").map(Number);
      return [key, tafsirForVerse(tafsirRecords, surahNumber, ayahNumber)] as const;
    });
    return Object.fromEntries(entries.filter((entry) => entry[1] !== undefined)) as Record<
      string,
      AyahTafsir
    >;
  }, [ayahs, mushafVerseKeys, tafsirRecords]);
  const selectedMushafTafsir = selectedMushafAyah
    ? tafsirsByVerse[selectedMushafAyah]
    : undefined;
  const [prayerReadingReady, setPrayerReadingReady] = useState(
    prayerReadingConfig === null,
  );
  const [prayerReadingActiveSeconds, setPrayerReadingActiveSeconds] = useState(0);
  const [prayerReadingFinished, setPrayerReadingFinished] = useState(false);
  const [pageTurnDirection, setPageTurnDirection] = useState<"next" | "previous">("next");
  const previousPage = useRef(currentPage);
  const mushafReader = useRef<HTMLElement | null>(null);
  const [loading, setLoading] = useState<boolean>(true);
  const [feedbackMessage, setFeedbackMessage] = useState<{ text: string; type: "ok" | "err" } | null>(null);
  const [readingPlaceCandidate, setReadingPlaceCandidate] = useState<ReadingPlaceCandidate | null>(null);
  const readingPlaceRequestId = useRef(0);
  const readingPlaceSaveChain = useRef<Promise<void>>(Promise.resolve());
  const textScrollIntent = useRef(false);
  const [savedAyahBookmarks, setSavedAyahBookmarks] = useState<Record<string, Bookmark>>({});
  const [bookmarkStateReady, setBookmarkStateReady] = useState(false);
  const [bookmarkBusyKeys, setBookmarkBusyKeys] = useState<Set<string>>(new Set());
  const [bookmarkAnimationKey, setBookmarkAnimationKey] = useState<string | null>(null);
  const [annotations, setAnnotations] = useState<AyahAnnotation[]>([]);
  const [annotationAyahKey, setAnnotationAyahKey] = useState<string | null>(null);
  const [memorizeAyahKey, setMemorizeAyahKey] = useState<string | null>(null);
  const [shareTarget, setShareTarget] = useState<AyahShareTarget | null>(null);
  const [annotationsReady, setAnnotationsReady] = useState(false);

  const queueReadingPlace = useCallback((candidate: Omit<ReadingPlaceCandidate, "editionCode" | "requestId">) => {
    if (viewMode !== "mushaf" && candidate.sourceId === undefined) {
      writeLocalReadingPosition(selectedEdition, candidate);
    }
    readingPlaceRequestId.current += 1;
    setReadingPlaceCandidate({
      ...candidate,
      sourceId: candidate.sourceId ?? (viewMode === "mushaf" ? selectedFoundationMushafId ?? undefined : undefined),
      editionCode: selectedEdition,
      requestId: readingPlaceRequestId.current,
    });
  }, [selectedEdition, viewMode, selectedFoundationMushafId]);

  // Save a displayed page locally as soon as its canonical verse is known.
  // Authentication and the debounced server write must not delay navigation safety.
  useEffect(() => {
    if (viewMode !== "mushaf" || canonicalPage === null || !currentAyahKey
      || readingPlaceCandidate?.pageNumber !== currentPage
      || readingPlaceCandidate.editionCode !== selectedEdition
      || readingPlaceCandidate.sourceId !== selectedFoundationMushafId) return;
    const [surahNumber, ayahNumber] = currentAyahKey.split(":").map(Number);
    writeLocalReadingPosition(selectedEdition, { pageNumber: canonicalPage, surahNumber, ayahNumber });
  }, [canonicalPage, currentAyahKey, currentPage, readingPlaceCandidate, selectedEdition, selectedFoundationMushafId, viewMode]);

  useEffect(() => {
    if (authLoading || readingPlaceCandidate === null) return;
    const candidate = { ...readingPlaceCandidate };
    const timeout = window.setTimeout(() => {
      const persistReadingPlace = async () => {
        // Reading progress belongs to the canonical Quran. Physical page
        // numbers in the 548/610-page layouts must never overwrite it.
        if (candidate.sourceId !== undefined) {
          if (candidate.surahNumber === undefined || candidate.ayahNumber === undefined) {
            const page = await api.getQuranFoundationMushafPage(candidate.sourceId, candidate.pageNumber);
            const key = page.verse_keys?.[0] ?? expandVerseMapping(page.verse_mapping)[0];
            if (!key) return;
            [candidate.surahNumber, candidate.ayahNumber] = key.split(":").map(Number);
          }
          const ayah = await api.getAyah(candidate.editionCode, candidate.surahNumber, candidate.ayahNumber);
          if (!ayah.pages.length) return;
          candidate.pageNumber = ayah.pages[0];
          if (candidate.requestId === readingPlaceRequestId.current) writeLocalReadingPosition(candidate.editionCode, candidate);
        }
        if (!api.getSession() && !(await loginGuest())) return;
        const currentRevision = async () => {
          try {
            return (await api.getReadingPosition(candidate.editionCode)).revision;
          } catch (error) {
            if (error instanceof ApiError && error.status === 404) return 0;
            throw error;
          }
        };
        const save = (baseRevision: number) => api.saveReadingPosition(candidate.editionCode, {
          page_number: candidate.pageNumber,
          ...(candidate.surahNumber !== undefined && candidate.ayahNumber !== undefined
            ? {
                surah_number: candidate.surahNumber,
                ayah_number: candidate.ayahNumber,
              }
            : {}),
          progress_percent: ((candidate.pageNumber / 604) * 100).toFixed(2),
          base_revision: baseRevision,
        });

        let baseRevision = await currentRevision();
        try {
          await save(baseRevision);
        } catch (error) {
          if (!(error instanceof ApiError) || error.code !== "sync_revision_conflict") throw error;
          baseRevision = await currentRevision();
          await save(baseRevision);
        }
      };

      readingPlaceSaveChain.current = readingPlaceSaveChain.current
        .catch(() => undefined)
        .then(persistReadingPlace)
        .catch(() => undefined);
    }, 1200);

    return () => window.clearTimeout(timeout);
  }, [authLoading, loginGuest, readingPlaceCandidate]);

  useEffect(() => {
    const local = hasExplicitDeepLink || prayerReadingConfig
      ? null : readLocalReadingPosition(selectedEdition);
    setInitialLocalPosition(local);
    if (local) {
      pendingNavigationPage.current = local.pageNumber;
      setCurrentPage(local.pageNumber);
      if (local.surahNumber) setSelectedSurah(local.surahNumber);
      if (local.surahNumber && local.ayahNumber) {
        pendingMushafAyah.current = `${local.surahNumber}:${local.ayahNumber}`;
        setSelectedMushafAyah(`${local.surahNumber}:${local.ayahNumber}`);
      }
    }
    setLocalPositionReady(true);
  }, [hasExplicitDeepLink, prayerReadingConfig, selectedEdition]);

  // Load Editions
  useEffect(() => {
    api
      .getEditions()
      .then((res) => {
        setEditions(res);
        if (res.length > 0) {
          const defaultEd = res.find((e) => e.code === "madani-hafs") || res[0];
          setSelectedEdition(defaultEd.code);
        }
      })
      .catch((err) => {
        setFeedbackMessage({ text: api.normalizeError(err), type: "err" });
      });
  }, []);

  useEffect(() => {
    if (authLoading) return;
    let cancelled = false;
    readerPreferenceLocale.current = null;
    setTranslationPreferenceReady(false);
    const preferencePromise = session
      ? api.getQuranReaderPreference(locale)
      : Promise.resolve(null);
    Promise.all([api.getTranslations(locale), api.getTafsirs(locale), preferencePromise])
      .then(([translationCatalog, tafsirCatalog, serverPreference]) => {
        if (cancelled) return;
        setTranslationEditions(translationCatalog);
        setTafsirEditions(tafsirCatalog);
        const localPreference = readReaderPreference(locale);
        const legacyTranslation = readLegacyTranslationPreference(locale);
        const hasServerPreference = Boolean(serverPreference && serverPreference.revision > 0);
        const requestedTranslationId = hasServerPreference
          ? serverPreference?.translation_source_id ?? null
          : localPreference?.translationSourceId
            ?? legacyTranslation?.sourceId
            ?? DEFAULT_TRANSLATION_BY_LOCALE[locale]
            ?? null;
        const requestedTafsirId = hasServerPreference
          ? serverPreference?.tafsir_source_id ?? null
          : localPreference?.tafsirSourceId
            ?? DEFAULT_TAFSIR_BY_LOCALE[locale]
            ?? null;
        const translationFallback = locale === "ar"
          ? undefined
          : translationCatalog.find((edition) => edition.language_code === locale);
        const translationId = translationCatalog.find(
          (edition) => edition.source_id === requestedTranslationId,
        )?.source_id ?? translationFallback?.source_id ?? null;
        const tafsirId = tafsirCatalog.find(
          (edition) => edition.source_id === requestedTafsirId,
        )?.source_id ?? null;
        const keptTafsir = hasServerPreference
          ? serverPreference?.tafsir_enabled
          : localPreference?.tafsirEnabled;
        let tafsirDefaultApplied = false;
        let tafsirInMushaf = false;
        try {
          tafsirDefaultApplied = window.localStorage.getItem(tafsirDefaultKey(locale)) !== null;
          // "On" kept from before the tafsir became the default was the reader's own.
          tafsirInMushaf = window.localStorage.getItem(MUSHAF_TAFSIR_KEY) === "1"
            || (!tafsirDefaultApplied && keptTafsir === true);
          if (tafsirInMushaf) window.localStorage.setItem(MUSHAF_TAFSIR_KEY, "1");
        } catch {
          // Browser storage is blocked: see below.
        }
        setMushafTafsir(tafsirInMushaf);
        const resolved: ReaderPreference = {
          translationEnabled: Boolean(
            translationId
            && (hasServerPreference
              ? serverPreference?.translation_enabled
              : localPreference?.translationEnabled
                ?? legacyTranslation?.enabled
                ?? locale !== "ar"),
          ),
          translationSourceId: translationId,
          tafsirEnabled: resolveTafsirEnabled({
            available: tafsirId !== null,
            defaultApplied: tafsirDefaultApplied,
            kept: keptTafsir,
          }),
          tafsirSourceId: tafsirId,
        };
        if (tafsirId !== null && !tafsirDefaultApplied) {
          try {
            window.localStorage.setItem(tafsirDefaultKey(locale), "1");
          } catch {
            // Without browser storage the tafsir opens shown on every visit.
          }
        }
        setSelectedTranslationId(resolved.translationSourceId);
        setTranslationEnabled(resolved.translationEnabled);
        setSelectedTafsirId(resolved.tafsirSourceId);
        setTafsirEnabled(resolved.tafsirEnabled);
        setTranslationError(false);
        setTafsirError(false);
        setPreferenceSyncError(false);
        const preferenceKey = `${session?.user.id ?? "local"}:${locale}`;
        readerPreferenceRevisions.current[preferenceKey] = serverPreference?.revision ?? 0;
        readerPreferenceFingerprints.current[preferenceKey] = hasServerPreference
          ? preferenceFingerprint(resolved)
          : "";
        readerPreferenceLocale.current = locale;
        setTranslationPreferenceReady(true);
      })
      .catch(() => {
        if (cancelled) return;
        setTranslationEditions([]);
        setTafsirEditions([]);
        setSelectedTranslationId(null);
        setSelectedTafsirId(null);
        setTranslationEnabled(false);
        setTafsirEnabled(false);
        setTranslationError(true);
        setTafsirError(true);
        readerPreferenceLocale.current = null;
      });
    return () => {
      cancelled = true;
    };
  }, [authLoading, locale, session]);

  useEffect(() => {
    if (!translationPreferenceReady || readerPreferenceLocale.current !== locale) return;
    const desired: ReaderPreference = {
      translationEnabled: translationEnabled && selectedTranslationId !== null,
      translationSourceId: selectedTranslationId,
      tafsirEnabled: tafsirEnabled && selectedTafsirId !== null,
      tafsirSourceId: selectedTafsirId,
    };
    writeReaderPreference(locale, desired);
    if (!session) return;
    const preferenceKey = `${session.user.id}:${locale}`;
    const fingerprint = preferenceFingerprint(desired);
    if (readerPreferenceFingerprints.current[preferenceKey] === fingerprint) return;

    const timer = window.setTimeout(() => {
      const persist = async () => {
        const body = {
          base_revision: readerPreferenceRevisions.current[preferenceKey] ?? 0,
          translation_enabled: desired.translationEnabled,
          translation_source_id: desired.translationSourceId,
          tafsir_enabled: desired.tafsirEnabled,
          tafsir_source_id: desired.tafsirSourceId,
          client_updated_at: new Date().toISOString(),
        };
        try {
          const saved = await api.putQuranReaderPreference(locale, body);
          readerPreferenceRevisions.current[preferenceKey] = saved.revision;
        } catch (error) {
          if (
            !(error instanceof ApiError)
            || error.code !== "quran_reader_preference_revision_conflict"
          ) {
            throw error;
          }
          const latest = await api.getQuranReaderPreference(locale);
          const saved = await api.putQuranReaderPreference(locale, {
            ...body,
            base_revision: latest.revision,
          });
          readerPreferenceRevisions.current[preferenceKey] = saved.revision;
        }
        readerPreferenceFingerprints.current[preferenceKey] = fingerprint;
        if (readerPreferenceLocale.current === locale) setPreferenceSyncError(false);
      };
      readerPreferenceSaveChain.current = readerPreferenceSaveChain.current
        .catch(() => undefined)
        .then(persist)
        .catch(() => {
          if (readerPreferenceLocale.current === locale) setPreferenceSyncError(true);
        });
    }, 300);
    return () => window.clearTimeout(timer);
  }, [
    locale,
    selectedTafsirId,
    selectedTranslationId,
    session,
    tafsirEnabled,
    translationEnabled,
    translationPreferenceReady,
  ]);

  useEffect(() => {
    if (!translationEnabled || selectedTranslationId === null) {
      setTranslationsByVerse({});
      setTranslationLoading(false);
      if (selectedTranslationId !== null) setTranslationError(false);
      return;
    }
    let cancelled = false;
    setTranslationLoading(true);
    setTranslationError(false);
    Promise.all(
      requiredTranslationSurahs.map((surah) =>
        api.getSurahTranslation(selectedTranslationId, surah),
      ),
    )
      .then((surahTranslations) => {
        if (cancelled) return;
        const byVerse = Object.fromEntries(
          surahTranslations.flat().map((translation) => [translation.verse_key, translation]),
        );
        setTranslationsByVerse(byVerse);
        setTranslationLoading(false);
      })
      .catch(() => {
        if (cancelled) return;
        setTranslationsByVerse({});
        setTranslationLoading(false);
        setTranslationError(true);
      });
    return () => {
      cancelled = true;
    };
    // translationSurahKey is a stable dependency for the computed surah list.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedTranslationId, translationEnabled, translationSurahKey]);

  useEffect(() => {
    setExpandedTafsirVerse(null);
    if (!tafsirEnabled || selectedTafsirId === null) {
      setTafsirRecords([]);
      setTafsirLoading(false);
      if (selectedTafsirId !== null) setTafsirError(false);
      return;
    }
    let cancelled = false;
    setTafsirLoading(true);
    setTafsirError(false);
    Promise.all(
      requiredTranslationSurahs.map((surah) => api.getSurahTafsir(selectedTafsirId, surah)),
    )
      .then((surahTafsirs) => {
        if (cancelled) return;
        const unique = new Map(
          surahTafsirs.flat().map((tafsir) => [tafsir.verse_key, tafsir]),
        );
        setTafsirRecords([...unique.values()]);
        setTafsirLoading(false);
      })
      .catch(() => {
        if (cancelled) return;
        setTafsirRecords([]);
        setTafsirLoading(false);
        setTafsirError(true);
      });
    return () => {
      cancelled = true;
    };
    // translationSurahKey is shared by translation and Tafsir page requirements.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedTafsirId, tafsirEnabled, translationSurahKey]);

  // Display variants are independent from the published Quran text edition.
  useEffect(() => {
    api
      .getQuranFoundationMushafs()
      .then((mushafs) => {
        const renderable = mushafs.filter(
          (mushaf) =>
            mushaf.rendering.available &&
            ["page-font", "unicode-font", "word-images"].includes(mushaf.rendering.mode),
        );
        setFoundationMushafs(renderable);
        const preferredSourceId = readMushafVariantPreference();
        const resolvedSourceId = selectedMushaf(renderable, preferredSourceId)?.source_id ?? null;
        setSelectedFoundationMushafId(resolvedSourceId);
        if (preferredSourceId !== null && resolvedSourceId === null) {
          writeMushafVariantPreference(null);
        }
      })
      .catch(() => {
        setFoundationMushafs([]);
        setSelectedFoundationMushafId(null);
      });
  }, []);

  useEffect(() => {
    if (authLoading) return;
    if (!session) {
      setSavedAyahBookmarks({});
      setBookmarkStateReady(true);
      return;
    }
    setBookmarkStateReady(false);
    let cancelled = false;
    void api
      .getAllBookmarks()
      .then((bookmarks) => {
        if (cancelled) return;
        setSavedAyahBookmarks(indexAyahBookmarks(bookmarks));
        setBookmarkStateReady(true);
      })
      .catch(() => {
        // The public Quran reader remains usable if personal state is unavailable.
        if (!cancelled) setBookmarkStateReady(true);
      });
    return () => {
      cancelled = true;
    };
  }, [authLoading, session]);

  // Annotations live in the synced local cache: show it at once, then sync so
  // changes made in the app arrive, and flush queued changes when back online.
  const sessionUserId = session?.user.id ?? null;
  useEffect(() => {
    if (authLoading || !sessionUserId) {
      setAnnotations([]);
      setAnnotationsReady(!authLoading);
      return;
    }
    let cancelled = false;
    const refresh = (event?: Event) => {
      const userId = (event as CustomEvent<{ userId?: string }> | undefined)?.detail?.userId;
      if (!userId || userId === sessionUserId) setAnnotations(api.getAyahAnnotations());
    };
    const sync = () => api.syncNow().catch(() => undefined);
    refresh();
    setAnnotationsReady(false);
    void sync().then(() => {
      if (!cancelled) setAnnotationsReady(true);
    });
    window.addEventListener(SYNC_STATE_EVENT, refresh);
    const syncOnline = () => void sync();
    window.addEventListener("online", syncOnline);
    return () => {
      cancelled = true;
      window.removeEventListener(SYNC_STATE_EVENT, refresh);
      window.removeEventListener("online", syncOnline);
    };
  }, [authLoading, sessionUserId]);

  const ayahAnnotations = useMemo(
    () => indexAyahAnnotations(annotations, selectedEdition),
    [annotations, selectedEdition],
  );
  const ayahHighlightColors = useMemo(
    () => Object.fromEntries(
      Object.entries(ayahAnnotations).map(([key, annotation]) => [key, annotation.color_key]),
    ),
    [ayahAnnotations],
  );
  // Spoken state of a highlighted ayah, so the highlight is not conveyed by color alone.
  const ayahAnnotationLabels = useMemo(
    () => Object.fromEntries(
      Object.entries(ayahAnnotations).map(([key, annotation]) => {
        const color = t(`annotation.color.${normalizeAyahHighlightColor(annotation.color_key)}`);
        const highlighted = t("annotation.highlighted", { color });
        return [key, annotation.note.trim() ? `${highlighted}, ${t("annotation.hasNote")}` : highlighted];
      }),
    ),
    [ayahAnnotations, t],
  );

  // Load Surahs when edition changes
  useEffect(() => {
    if (!selectedEdition) return;
    setLoading(true);
    Promise.all([
      api.getSurahs(selectedEdition),
      api.getJuzList(selectedEdition),
      api.getHizbList(selectedEdition),
      api.getRubElHizbList(selectedEdition),
    ])
      .then(([surahList, juzList, hizbList, rubList]) => {
        setSurahs(surahList);
        setJuz(juzList);
        setHizb(hizbList);
        setRubElHizb(rubList);
        setLoading(false);
      })
      .catch((err) => {
        setLoading(false);
        setFeedbackMessage({ text: api.normalizeError(err), type: "err" });
      });
  }, [selectedEdition]);

  // Load Ayahs when surah changes
  useEffect(() => {
    if (!selectedEdition || !selectedSurah || !localPositionReady) return;
    let cancelled = false;
    setLoading(true);
    api
      .getAyahs(selectedEdition, selectedSurah)
      .then((res) => {
        if (cancelled) return;
        setAyahs(res);
        setLoading(false);
        if (pendingNavigationPage.current !== null) {
          setCurrentPage(pendingNavigationPage.current);
          pendingNavigationPage.current = null;
        } else if (
          initializedAyahEdition.current !== selectedEdition
          && deepLinkPage === null
          && initialLocalPosition === null
          && res[0]?.pages.length
        ) {
          pendingMushafAyah.current = `${selectedSurah}:${res[0].number}`;
          setCurrentPage(res[0].pages[0]);
        }
        initializedAyahEdition.current = selectedEdition;
      })
      .catch((err) => {
        if (cancelled) return;
        setLoading(false);
        setFeedbackMessage({ text: api.normalizeError(err), type: "err" });
      });
    return () => { cancelled = true; };
  }, [deepLinkPage, initialLocalPosition, localPositionReady, selectedEdition, selectedSurah]);

  // Notification links include the first ayah of a review range. Wait until
  // that surah's ayahs are loaded, then open its Mushaf page and highlight it.
  useEffect(() => {
    if (deepLinkKey === null || deepLinkAyah === null || handledDeepLink.current === deepLinkKey) {
      return;
    }
    if (!textLink) setViewMode("mushaf");
    if (selectedSurah !== deepLinkSurah) {
      setSelectedSurah(deepLinkSurah);
      return;
    }
    const linkedAyah = ayahs.find(
      (ayah) => ayah.surah_number === deepLinkSurah && ayah.number === deepLinkAyah,
    );
    if (!linkedAyah?.pages.length) return;
    setSelectedMushafAyah(deepLinkKey);
    pendingMushafAyah.current = deepLinkKey;
    if (textLink) pendingTextAyah.current = deepLinkKey;
    setCurrentPage(sourcePageFor(deepLinkKey, linkedAyah.pages[0]));
    handledDeepLink.current = deepLinkKey;
  }, [ayahs, deepLinkAyah, deepLinkKey, deepLinkSurah, selectedSurah, sourcePageFor, textLink]);

  // Legacy bookmarks may point to a Mushaf page without an ayah reference.
  // Apply the page after the initial surah request, which otherwise resets the
  // reader to that surah's first page.
  useEffect(() => {
    if (
      deepLinkAyah !== null
      || deepLinkPage === null
      || handledPageDeepLink.current === deepLinkPage
    ) {
      return;
    }
    if (!textLink) setViewMode("mushaf");
    pendingMushafAyah.current = null;
    setSelectedMushafAyah(null);
    setCurrentPage(Math.min(deepLinkPage, mushafPageCount));
    handledPageDeepLink.current = deepLinkPage;
  }, [deepLinkAyah, deepLinkPage, mushafPageCount, textLink]);

  useEffect(() => {
    if (
      prayerReadingConfig === null
      || handledPrayerReadingStart.current
      || authLoading
      || !selectedEdition
    ) {
      return;
    }
    handledPrayerReadingStart.current = true;
    setViewMode("mushaf");
    if (!session) {
      setPrayerReadingReady(true);
      return;
    }
    api.getReadingPosition(selectedEdition)
      .then((position) => {
        const positionSurah = position.ayah?.surah_number || selectedSurah;
        const target = position.ayah ? `${positionSurah}:${position.ayah.ayah_number}` : null;
        if (target) {
          pendingMushafAyah.current = target;
          setSelectedMushafAyah(target);
        }
        const page = target ? sourcePageFor(target, position.page_number) : position.page_number;
        setCurrentPage(page);
        if (positionSurah === selectedSurah) {
          return;
        }
        pendingNavigationPage.current = page;
        setSelectedSurah(positionSurah);
      })
      .catch(() => {
        // A new reader starts from the first available Mushaf page.
      })
      .finally(() => {
        setPrayerReadingReady(true);
      });
  }, [authLoading, prayerReadingConfig, selectedEdition, selectedSurah, session, sourcePageFor]);

  const handledInitialPositionSync = useRef(false);

  // Restore saved server reading position for normal reading when opening the reader without deep links.
  useEffect(() => {
    if (
      hasExplicitDeepLink
      || prayerReadingConfig !== null
      || !localPositionReady
      || handledInitialPositionSync.current
      || authLoading
      || !selectedEdition
    ) {
      return;
    }
    handledInitialPositionSync.current = true;
    if (!session) return;

    let cancelled = false;
    api.getReadingPosition(selectedEdition)
      .then((position) => {
        if (cancelled || !position.page_number) return;
        const positionSurah = position.ayah?.surah_number;
        const positionAyah = position.ayah?.ayah_number;
        const serverUpdatedAt = position.last_read_at ? new Date(position.last_read_at).getTime() : 0;
        const local = readLocalReadingPosition(selectedEdition);
        const localUpdatedAt = local?.updatedAt ? new Date(local.updatedAt).getTime() : 0;

        if (local && localUpdatedAt > serverUpdatedAt) {
          return;
        }

        writeLocalReadingPosition(selectedEdition, {
          pageNumber: position.page_number,
          surahNumber: positionSurah,
          ayahNumber: positionAyah,
        });

        setCurrentPage(position.page_number);
        if (positionSurah && positionAyah) {
          pendingMushafAyah.current = `${positionSurah}:${positionAyah}`;
          setSelectedMushafAyah(`${positionSurah}:${positionAyah}`);
        }
        if (positionSurah && positionSurah !== selectedSurah) {
          pendingNavigationPage.current = position.page_number;
          setSelectedSurah(positionSurah);
        }
      })
      .catch(() => {
        // Fall back to local position if server state is unavailable.
      });

    return () => {
      cancelled = true;
    };
  }, [authLoading, hasExplicitDeepLink, localPositionReady, prayerReadingConfig, selectedEdition, selectedSurah, session]);

  // Load Mushaf page when page changes and in mushaf mode
  useEffect(() => {
    if (currentPage !== previousPage.current) {
      setPageTurnDirection(currentPage > previousPage.current ? "next" : "previous");
      previousPage.current = currentPage;
    }
  }, [currentPage]);

  useEffect(() => {
    if (viewMode !== "mushaf") return;
    const timeout = window.setTimeout(() => {
      mushafReader.current?.scrollIntoView({
        behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches
          ? "auto"
          : "smooth",
        block: "start",
      });
    }, 80);
    return () => window.clearTimeout(timeout);
  }, [viewMode]);

  useEffect(() => {
    const ayahKey = pendingMushafAyah.current;
    if (
      viewMode !== "mushaf"
      || !ayahKey
      || ayahKey !== selectedMushafAyah
      || foundationPageLoading
    ) {
      return;
    }
    const target = mushafReader.current?.querySelector(`[data-ayah-key="${ayahKey}"]`);
    if (!target) return;
    pendingMushafAyah.current = null;
    const timeout = window.setTimeout(() => {
      target.scrollIntoView({
        behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches
          ? "auto"
          : "smooth",
        block: "center",
      });
    }, 80);
    return () => window.clearTimeout(timeout);
  }, [
    foundationMushafPage,
    foundationPageLoading,
    selectedMushafAyah,
    viewMode,
  ]);

  useEffect(() => {
    if (pageError && selectedFoundationMushafId !== null) {
      setFeedbackMessage({ text: api.normalizeError(pageError), type: "err" });
    }
  }, [pageError, selectedFoundationMushafId]);

  const currentSurahObj = surahs.find((s) => s.number === selectedSurah);
  // The phone reader's top bar bookmarks the selected ayah, else the place the page shows.
  const readerBookmarkKey = selectedMushafAyah ?? currentAyahKey;
  const readerBookmark = readerBookmarkKey && Number(readerBookmarkKey.split(":")[0]) === selectedSurah
    ? {
        saved: Boolean(savedAyahBookmarks[readerBookmarkKey]),
        disabled: !bookmarkStateReady || bookmarkBusyKeys.has(readerBookmarkKey),
        label: savedAyahBookmarks[readerBookmarkKey] ? t("quran.bookmarkRemoveTitle") : t("quran.bookmarkTitle"),
        onToggle: () => void handleToggleBookmark(Number(readerBookmarkKey.split(":")[1])),
      }
    : undefined;
  const editionName = (edition: QuranEdition) =>
    locale === "ar" ? edition.name_ar : locale === "ru" ? edition.name_ru : edition.name_en;
  const surahName = (surah: Surah) =>
    locale === "ar" ? surah.name_ar : locale === "ru" ? surah.name_ru : surah.name_en;
  // The reader's play button reads the open page once its ayahs are known.
  const readerPageAyahKeys = viewMode === "mushaf" && !foundationPageLoading
    && foundationMushafPage?.page_number === currentPage ? mushafVerseKeys : NO_AYAH_KEYS;
  const mushafSurahName = useCallback((number: number) => {
    const surah = surahs.find((item) => item.number === number);
    return surah ? (locale === "ar" ? surah.name_ar : locale === "ru" ? surah.name_ru : surah.name_en) : "";
  }, [locale, surahs]);

  const handleActiveAyahChange = useCallback((ayahKey: string | null) => {
    setPlayingMushafAyah(ayahKey);
    if (isImmersiveReader) return;
    if (!ayahKey) return;
    const [surahNumber, ayahNumber] = ayahKey.split(":").map(Number);
    if (surahNumber !== selectedSurah) return;
    const activeAyah = ayahs.find((ayah) => ayah.number === ayahNumber);
    const nextPage = activeAyah ? sourcePageFor(ayahKey, activeAyah.pages[0]) : undefined;
    if (viewMode === "mushaf" && nextPage && !mushafVerseKeys.includes(ayahKey)) {
      setCurrentPage((page) => nextPage === page ? page : nextPage);
    }
  }, [ayahs, isImmersiveReader, mushafVerseKeys, selectedSurah, viewMode, sourcePageFor]);

  const navigateToDivision = useCallback((division: QuranDivision) => {
    const targetSurah = division.start_ayah.surah;
    const targetAyah = division.start_ayah.number;
    const targetPage = sourcePageFor(`${targetSurah}:${targetAyah}`, division.start_page);
    queueReadingPlace({
      pageNumber: targetPage,
      sourceId: selectedFoundationMushafId ?? undefined,
      surahNumber: targetSurah,
      ayahNumber: targetAyah,
    });
    pendingMushafAyah.current = `${targetSurah}:${targetAyah}`;
    setViewMode("mushaf");
    setSelectedMushafAyah(`${targetSurah}:${targetAyah}`);
    if (targetSurah === selectedSurah) {
      setCurrentPage(targetPage);
      return;
    }
    pendingNavigationPage.current = targetPage;
    setSelectedSurah(targetSurah);
  }, [queueReadingPlace, selectedSurah, sourcePageFor, selectedFoundationMushafId]);

  const navigateToAyah = useCallback((ayahNumber: number) => {
    const ayah = ayahs.find((item) => item.number === ayahNumber);
    if (!ayah) return;
    const ayahKey = `${selectedSurah}:${ayahNumber}`;
    textReadingAyah.current = ayahKey;
    pendingTextAyah.current = viewMode === "text" ? ayahKey : null;
    pendingMushafAyah.current = viewMode === "mushaf" ? ayahKey : null;
    setSelectedMushafAyah(ayahKey);
    if (ayah.pages.length > 0) {
      setCurrentPage(viewMode === "mushaf" ? sourcePageFor(ayahKey, ayah.pages[0]) : ayah.pages[0]);
      queueReadingPlace({
        pageNumber: ayah.pages[0],
        surahNumber: selectedSurah,
        ayahNumber,
      });
    }
  }, [ayahs, queueReadingPlace, selectedSurah, viewMode, sourcePageFor]);

  useEffect(() => {
    const ayahKey = pendingTextAyah.current;
    if (viewMode !== "text" || !ayahKey || ayahKey !== selectedMushafAyah) return;
    // Another surah's cards take the new surah's ids for a render while its
    // own ayahs load: wait for them.
    if (!ayahs.some((ayah) => `${ayah.surah_number}:${ayah.number}` === ayahKey)) return;
    const target = document.getElementById(`quran-ayah-${ayahKey.replace(":", "-")}`);
    if (!target) return;
    pendingTextAyah.current = null;
    window.requestAnimationFrame(() => {
      target.scrollIntoView({ behavior: "instant", block: "center" });
      // The cards above it grow as their translations arrive: the ayah stays
      // where it was put until the reader scrolls on their own.
      releaseTextAyah.current();
      releaseTextAyah.current = holdInView(target);
    });
  }, [ayahs, selectedMushafAyah, viewMode]);
  useEffect(() => () => releaseTextAyah.current(), []);

  useEffect(() => {
    if (viewMode !== "text" || ayahs.length === 0) return;
    let scrollTimeout: number | undefined;
    const markScrollIntent = (event: Event) => {
      if (event.target instanceof Element && event.target.closest("button, a, input, select, summary")) return;
      textScrollIntent.current = true;
    };
    const rememberVisibleAyah = () => {
      if (!textScrollIntent.current) return;
      window.clearTimeout(scrollTimeout);
      scrollTimeout = window.setTimeout(() => {
        const visibleAyah = ayahs
          .map((ayah) => {
            const element = document.getElementById(
              `quran-ayah-${ayah.surah_number}-${ayah.number}`,
            );
            if (!element) return null;
            const rect = element.getBoundingClientRect();
            if (rect.bottom <= 0 || rect.top >= window.innerHeight) return null;
            return {
              ayah,
              distance: Math.abs((rect.top + rect.bottom) / 2 - window.innerHeight / 2),
            };
          })
          .filter((candidate): candidate is { ayah: Ayah; distance: number } => Boolean(candidate))
          .sort((left, right) => left.distance - right.distance)[0]?.ayah;
        // A quarter whose first ayah the reader scrolled into view.
        reachQuarter(quarterStartingIn(rubElHizbRef.current, ayahs
          .filter((ayah) => {
            const rect = document.getElementById(`quran-ayah-${ayah.surah_number}-${ayah.number}`)?.getBoundingClientRect();
            return rect !== undefined && rect.bottom > 0 && rect.top < window.innerHeight;
          })
          .map((ayah) => `${ayah.surah_number}:${ayah.number}`)), true);
        const pageNumber = visibleAyah?.pages[0];
        if (!visibleAyah || pageNumber === undefined) return;
        textReadingAyah.current = `${visibleAyah.surah_number}:${visibleAyah.number}`;
        setCurrentPage(pageNumber);
        queueReadingPlace({
          pageNumber,
          surahNumber: visibleAyah.surah_number,
          ayahNumber: visibleAyah.number,
        });
      }, 350);
    };

    window.addEventListener("wheel", markScrollIntent, { passive: true });
    window.addEventListener("touchstart", markScrollIntent, { passive: true });
    window.addEventListener("pointerdown", markScrollIntent, { passive: true });
    window.addEventListener("keydown", markScrollIntent);
    window.addEventListener("scroll", rememberVisibleAyah, { passive: true });
    return () => {
      window.clearTimeout(scrollTimeout);
      window.removeEventListener("wheel", markScrollIntent);
      window.removeEventListener("touchstart", markScrollIntent);
      window.removeEventListener("pointerdown", markScrollIntent);
      window.removeEventListener("keydown", markScrollIntent);
      window.removeEventListener("scroll", rememberVisibleAyah);
    };
  }, [ayahs, queueReadingPlace, reachQuarter, viewMode]);

  const selectWords = useCallback((range: QuranWordRange) => {
    // The highest position on the page or in the surah stands for a whole ayah.
    const wordsInAyah = (ayah: number) => {
      if (viewMode === "text") {
        const text = ayahs.find((item) => item.number === ayah)?.text_uthmani ?? "";
        return ayahTextParts(range.start.surah, ayah, text).reduce((sum, part) => sum + (part.words?.length ?? 0), 0);
      }
      return Math.max(0, ...(foundationMushafPage?.words ?? [])
        .filter((word) => word.verse_key === `${range.start.surah}:${ayah}` && word.char_type_name === "word")
        .map((word) => word.position_in_verse ?? 0));
    };
    setWordRange({ range, count: wordRangeCount(range, wordsInAyah) });
    // The first click of a double click opened the tajweed card of a coloured word.
    setTajweedSelection(null);
  }, [ayahs, foundationMushafPage, viewMode]);
  const clearWords = useCallback(() => {
    setWordRange(null);
    setPlayingWord(null);
  }, []);
  // The text is written as the selected Mushaf writes it, at its page ends.
  const ayahScript = useMushafScript(
    selectedFoundationMushaf, versePages, selectedSurah, ayahs.length,
    viewMode === "text" && plainTextAyah === null ? wordArea : null,
  );
  const textPageEnds = useMemo(
    () => mushafPageEnds(ayahs.map((ayah) => versePages?.[`${selectedSurah}:${ayah.number}`]?.[0] ?? ayah.pages[0])),
    [ayahs, selectedSurah, versePages],
  );
  useWordSelection(plainTextAyah === null ? wordArea : plainWordArea, wordRange?.range ?? null, selectWords, clearWords);
  // Words the chosen reciter has no timings of play in the teaching voice.
  const wordTimingFallback = useMemo(() => wordTimingFallbackRecitations(mushafRecitations).map((voice) => {
    const name = reciterName(voice.reciter, locale);
    const teaching = voice.code.startsWith("qf-12-muallim") || voice.teaching_default === true;
    return {
      id: voice.id,
      name,
      note: teaching
        ? t("wordRange.teachingVoice", { reciter: name })
        : t("wordRange.otherVoice", { reciter: name, style: recitationStyleLabel(voice.style, t) }),
    };
  }), [locale, mushafRecitations, t]);
  // Another surah or view starts without a selection.
  useEffect(() => { clearWords(); }, [clearWords, selectedSurah, viewMode]);

  const handleSelectMushafAyah = useCallback((ayahKey: string) => {
    setSelectedMushafAyah(ayahKey);
    const [surahNumber, ayahNumber] = ayahKey.split(":").map(Number);
    if (!Number.isSafeInteger(surahNumber) || !Number.isSafeInteger(ayahNumber)) return;
    setSelectedSurah(surahNumber);
    textReadingAyah.current = ayahKey;
    const knownAyah = ayahs.find(
      (ayah) => ayah.surah_number === surahNumber && ayah.number === ayahNumber,
    );
    queueReadingPlace({
      pageNumber: knownAyah?.pages.find((page) => page === currentPage)
        ?? knownAyah?.pages[0]
        ?? currentPage,
      surahNumber,
      ayahNumber,
    });
  }, [ayahs, currentPage, queueReadingPlace]);

  // The text of the place the Mushaf shows.
  const openText = () => {
    const target = currentAyahKey;
    lastMushafLocation.current = { sourceId: selectedFoundationMushafId, ayah: target, page: currentPage };
    pendingTextAyah.current = target;
    textReadingAyah.current = target;
    textScrollIntent.current = false;
    setSelectedMushafAyah(target);
    if (target) setSelectedSurah(Number(target.split(":")[0]));
    if (canonicalPage !== null) setCurrentPage(canonicalPage);
    setViewMode("text");
  };

  // A surah from its first ayah: from the list, or the end of the one before.
  const openSurah = (targetSurah: number) => {
    const targetAyahKey = `${targetSurah}:1`;
    textReadingAyah.current = targetAyahKey;
    const canonicalPage = surahs.find((item) => item.number === targetSurah)?.first_page;
    const targetPage = canonicalPage == null ? undefined : viewMode === "mushaf" ? sourcePageFor(targetAyahKey, canonicalPage) : canonicalPage;
    pendingTextAyah.current = viewMode === "text" ? targetAyahKey : null;
    pendingMushafAyah.current = viewMode === "mushaf" ? targetAyahKey : null;
    setSelectedMushafAyah(targetAyahKey);
    if (targetPage) {
      setCurrentPage(targetPage);
      queueReadingPlace({
        pageNumber: targetPage,
        surahNumber: targetSurah,
        ayahNumber: 1,
      });
    }
    setSelectedSurah(targetSurah);
  };

  // The end of a surah: the next one rises in from its first ayah, in the
  // cards or in the plain text, whichever is open.
  const [nextSurahEntering, setNextSurahEntering] = useState(false);
  const openNextSurah = () => {
    if (selectedSurah >= LAST_SURAH || wordRange) return;
    clearWords();
    setNextSurahEntering(true);
    if (plainTextAyah !== null) setPlainTextAyah(1);
    openSurah(selectedSurah + 1);
    // Its start comes to the top below (nothing above its first ayah grows,
    // so no hold, which would fight the rise).
    pendingTextAyah.current = null;
    if (plainTextAyah === null) {
      // At once: a smooth scroll would still be on its way when the short
      // «loading» page cuts it off, leaving the reader at the new surah's end.
      window.requestAnimationFrame(() => textSurface?.scrollIntoView({ block: "start", behavior: "instant" }));
    }
  };
  // It rises in once its own ayahs are there, not while they load.
  const nextSurahRising = nextSurahEntering && !loading && ayahs[0]?.surah_number === selectedSurah;
  useEffect(() => {
    if (!nextSurahRising) return;
    if (plainTextAyah === null && textSurface) {
      // Where the text starts on the page without the rise, which already
      // moves it down: offsets leave transforms out.
      let top = -(parseFloat(getComputedStyle(textSurface).scrollMarginTop) || 0)
        - (parseFloat(getComputedStyle(document.documentElement).scrollPaddingTop) || 0);
      for (let element: HTMLElement | null = textSurface; element; element = element.offsetParent as HTMLElement | null) {
        top += element.offsetTop;
      }
      window.scrollTo({ top, behavior: "instant" });
    }
    const timer = window.setTimeout(() => setNextSurahEntering(false), 700);
    return () => window.clearTimeout(timer);
  }, [nextSurahRising, plainTextAyah, textSurface]);
  const nextPull = usePullToNext(null, {
    enabled: viewMode === "text" && plainTextAyah === null && !wordRange && selectedSurah < LAST_SURAH,
    onNext: openNextSurah,
  });

  // The jump menu of the plain text: it opens anew at the place chosen, in
  // this surah or in another one.
  const jumpPlainText = (targetSurah: number, ayahNumber: number) => {
    clearWords();
    setPlainTextJumps((count) => count + 1);
    setPlainTextAyah(ayahNumber);
    if (targetSurah === selectedSurah) return;
    openSurah(targetSurah);
    // The cards come to the ayah when the plain text is left.
    pendingTextAyah.current = null;
  };

  // The Mushaf page of the ayah: from the switch, or turned in by a swipe.
  const openMushaf = (target: string | null, swiped = false) => {
    const previous = lastMushafLocation.current;
    if (previous?.sourceId === selectedFoundationMushafId && previous?.ayah === target) {
      setCurrentPage(previous.page);
    }
    pendingMushafAyah.current = target;
    setSelectedMushafAyah(target);
    textScrollIntent.current = false;
    setMushafFromText(swiped);
    setViewMode("mushaf");
  };
  useEffect(() => {
    if (!mushafFromText) return;
    const timer = window.setTimeout(() => setMushafFromText(false), 2000);
    return () => window.clearTimeout(timer);
  }, [mushafFromText]);

  // Back from the plain text: its top ayah comes to the top of the cards.
  const leavePlainText = useCallback((ayahNumber: number) => {
    setPlainTextAyah(null);
    const key = `${selectedSurah}:${ayahNumber}`;
    textReadingAyah.current = key;
    setSelectedMushafAyah(key);
    const ayah = ayahs.find((item) => item.number === ayahNumber);
    queueReadingPlace({ pageNumber: ayah?.pages[0] ?? currentPage, surahNumber: selectedSurah, ayahNumber });
    window.requestAnimationFrame(() => {
      document.getElementById(`quran-ayah-${selectedSurah}-${ayahNumber}`)?.scrollIntoView({ block: "start" });
    });
  }, [ayahs, currentPage, queueReadingPlace, selectedSurah]);

  // A swipe across the text on a phone or a tablet: to the right the plain
  // Arabic text, to the left the Mushaf, at the ayah under the finger.
  const textSwipe = useReaderSwipe(textSurface, {
    enabled: viewMode === "text" && !wordRange && plainTextAyah === null,
    right: true,
    left: true,
    onSwipe: (direction: ReaderSwipeDirection, target) => {
      markReaderSwipeHintLearned();
      const card = target instanceof Element ? target.closest<HTMLElement>("article.ayah-card") : null;
      const fromCard = card?.id.match(/^quran-ayah-(\d+)-(\d+)$/);
      const key = fromCard ? `${fromCard[1]}:${fromCard[2]}` : textReadingAyah.current ?? selectedMushafAyah ?? `${selectedSurah}:1`;
      if (direction === "left") {
        openMushaf(key, true);
        return;
      }
      clearWords();
      setPlainTextAyah(Number(key.split(":")[1]) || 1);
    },
  });
  // A moment after the text first opens, a hand shows that it can be swiped.
  const swipeHint = useReaderSwipeHint(textSurface, viewMode === "text" && !wordRange && plainTextAyah === null && ayahs.length > 0);
  const textShift = textSwipe || (swipeHint?.offset ?? 0);

  // The ayah's menu, from an ayah number or «⋯» on the selection bar: the
  // actions under the Mushaf, a sheet over the full-screen reader, the card's
  // own buttons in the text.
  const [ayahMenu, setAyahMenu] = useState<string | null>(null);
  const openAyahMenu = useCallback((ayahKey: string) => {
    if (viewMode === "text") {
      const [surahNumber, ayahNumber] = ayahKey.split(":");
      const card = document.getElementById(`quran-ayah-${surahNumber}-${ayahNumber}`);
      card?.scrollIntoView({ block: "nearest" });
      card?.querySelector<HTMLElement>(".ayah-action-buttons button")?.focus({ preventScroll: true });
      return;
    }
    handleSelectMushafAyah(ayahKey);
    setAyahMenu(ayahKey);
    window.requestAnimationFrame(() => {
      const actions = document.querySelector<HTMLElement>(".mushaf-ayah-actions");
      actions?.scrollIntoView({ block: "nearest" });
      actions?.querySelector<HTMLElement>("button")?.focus({ preventScroll: true });
    });
  }, [handleSelectMushafAyah, setAyahMenu, viewMode]);

  const handlePlayAyah = useCallback((ayahNumber: number) => {
    const ayahKey = `${selectedSurah}:${ayahNumber}`;
    const ayah = ayahs.find((item) => item.number === ayahNumber);
    ayahPlaybackRequestId.current += 1;
    setSelectedMushafAyah(ayahKey);
    queueReadingPlace({
      pageNumber: ayah?.pages[0] ?? currentPage,
      surahNumber: selectedSurah,
      ayahNumber,
    });
    setPlayAyahRequest({
      requestId: ayahPlaybackRequestId.current,
      ayahKey,
    });
  }, [ayahs, currentPage, queueReadingPlace, selectedSurah]);

  const sendPlayerControl = useCallback((action: AudioPlayerControlRequest["action"]) => {
    playerControlRequestId.current += 1;
    setPlayerControlRequest({
      requestId: playerControlRequestId.current,
      action,
    });
  }, []);

  const handleToggleAyahPlayback = useCallback((ayahNumber: number) => {
    const ayahKey = `${selectedSurah}:${ayahNumber}`;
    if (playingMushafAyah === ayahKey) {
      sendPlayerControl("toggle-playback");
      return;
    }
    handlePlayAyah(ayahNumber);
  }, [handlePlayAyah, playingMushafAyah, selectedSurah, sendPlayerControl]);

  const handleToggleAyahRepeat = useCallback((ayahNumber: number) => {
    const ayahKey = `${selectedSurah}:${ayahNumber}`;
    if (playingMushafAyah !== ayahKey) {
      handlePlayAyah(ayahNumber);
      if (audioSettings.repeatMode !== "ayah") {
        sendPlayerControl("toggle-ayah-repeat");
      }
      return;
    }
    sendPlayerControl("toggle-ayah-repeat");
  }, [
    audioSettings.repeatMode,
    handlePlayAyah,
    playingMushafAyah,
    selectedSurah,
    sendPlayerControl,
  ]);

  const turnMushafPage = useCallback((direction: "next" | "previous") => {
    const nextPage = direction === "next"
      ? Math.min(mushafPageCount, currentPage + 1)
      : Math.max(1, currentPage - 1);
    setPageTurnDirection(direction);
    pendingMushafAyah.current = null;
    pendingNavigationPage.current = null;
    setSelectedMushafAyah(null);
    setCurrentPage(nextPage);
    queueReadingPlace({ pageNumber: nextPage });
  }, [currentPage, mushafPageCount, queueReadingPlace]);

  // The phone reader's page scrubber opens a page by its number.
  const jumpToMushafPage = useCallback((page: number) => {
    const nextPage = Math.min(mushafPageCount, Math.max(1, page));
    setPageTurnDirection(nextPage >= currentPage ? "next" : "previous");
    pendingMushafAyah.current = null;
    pendingNavigationPage.current = null;
    setSelectedMushafAyah(null);
    setCurrentPage(nextPage);
    queueReadingPlace({ pageNumber: nextPage });
  }, [currentPage, mushafPageCount, queueReadingPlace]);

  const annotationTarget = (ayahKey: string) => {
    const [surahNumber, ayahNumber] = ayahKey.split(":").map(Number);
    const ayah = ayahs.find(
      (item) => item.surah_number === surahNumber && item.number === ayahNumber,
    );
    return {
      edition_code: selectedEdition,
      surah_number: surahNumber,
      ayah_number: ayahNumber,
      page_number: ayah?.pages.find((page) => page === currentPage) ?? ayah?.pages[0] ?? null,
    };
  };

  const showAnnotationFeedback = (text: string) => {
    setFeedbackMessage({ text, type: "ok" });
    window.setTimeout(() => setFeedbackMessage(null), 4000);
  };

  const handleSaveAnnotation = async (
    ayahKey: string,
    colorKey: AyahHighlightColorKey,
    note: string,
  ): Promise<string | null> => {
    if (!api.getSession() && !(await loginGuest())) return t("annotation.loginError");
    const previousNote = ayahAnnotations[ayahKey]?.note.trim() ?? "";
    const success = note.trim()
      ? t("annotation.noteSaved")
      : previousNote ? t("annotation.noteRemoved") : t("annotation.highlightSaved");
    try {
      await api.saveAyahAnnotation({ ...annotationTarget(ayahKey), color_key: colorKey, note });
      showAnnotationFeedback(success);
      return null;
    } catch (err) {
      if (err instanceof OfflineMutationQueuedError) {
        showAnnotationFeedback(err.message);
        return null;
      }
      return api.normalizeError(err);
    }
  };

  const handleRemoveAnnotation = async (ayahKey: string): Promise<string | null> => {
    try {
      await api.deleteAyahAnnotation(annotationTarget(ayahKey));
      showAnnotationFeedback(t("annotation.highlightRemoved"));
      return null;
    } catch (err) {
      if (err instanceof OfflineMutationQueuedError) {
        showAnnotationFeedback(err.message);
        return null;
      }
      return api.normalizeError(err);
    }
  };

  const openAyahShare = (ayahKey: string) => {
    const [surahNumber, ayahNumber] = ayahKey.split(":").map(Number);
    const surah = surahs.find((item) => item.number === surahNumber);
    const ayah = ayahs.find(
      (item) => item.surah_number === surahNumber && item.number === ayahNumber,
    );
    setShareTarget({
      ayahKey,
      edition: selectedEdition,
      title: `${surah ? localizedSurahName(surah, locale) : t("common.surah", { surah: surahNumber })} · ${ayahKey}`,
      url: new URL(
        localizedPath(locale, quranAyahPath(selectedEdition, surahNumber, ayahNumber)),
        window.location.origin,
      ).href,
      arabic: ayah?.text_uthmani,
      translationId: selectedTranslationId,
      // While another translation loads, the old text is still shown; the
      // dialog then fetches the selected one.
      translation: translationLoading ? undefined : translationsByVerse[ayahKey]?.text,
    });
  };

  // The selected words: a part of an ayah goes without a meaning, whole ayahs with theirs.
  const openWordRangeShare = (range: QuranWordRange) => {
    const surahNumber = range.start.surah;
    const surah = surahs.find((item) => item.number === surahNumber);
    const surahAyahs = ayahs.filter((item) => item.surah_number === surahNumber);
    const content = wordRangeShare({
      range,
      surahName: surah ? localizedSurahName(surah, locale) : t("common.surah", { surah: surahNumber }),
      ayahs: surahAyahs,
      partOf: (reference, several) => t(several ? "contentShare.fromAyahs" : "contentShare.fromAyah", { reference }),
      plainFont: "",
      translations: new Map(translationLoading ? [] : surahAyahs
        .map((item) => [item.number, translationsByVerse[`${surahNumber}:${item.number}`]?.text ?? ""] as const)),
    });
    setShareTarget({
      ayahKey: `${surahNumber}:${range.start.ayah}`,
      edition: selectedEdition,
      title: content.title,
      url: new URL(
        localizedPath(locale, quranAyahPath(selectedEdition, surahNumber, range.start.ayah)),
        window.location.origin,
      ).href,
      arabic: content.arabic,
      translationId: null,
      translation: content.translation,
      part: { range, ayahs: surahAyahs },
    });
  };

  // Without the dialog's code the ayah still goes, as the text the reader has
  // and the link.
  const shareAyahWithoutPicture = async (target: AyahShareTarget) => {
    reloadAyahShareDialog();
    setShareTarget(null);
    const result = await shareTextOnly(target.title, contentShareText(
      { arabic: target.arabic ?? "", translation: target.translation ?? "" },
      t("contentShare.readInIqro"),
      target.url,
    ));
    if (result === "shared" || result === "copied") {
      trackEvent("share", { content_type: "ayah", method: result === "shared" ? "native" : "copy_text" });
    }
    if (result === "copied") showAnnotationFeedback(t("contentShare.textCopied"));
    if (result === "failed") setFeedbackMessage({ text: t("contentShare.shareError"), type: "err" });
  };

  // The phone reader's own tools from the ayah menu, as in the app: the page
  // zoom (back to 100% on another page), the bookmarks and the Mushaf choice.
  const [readerZoom, setReaderZoom] = useState(1);
  const [zoomedPage, setZoomedPage] = useState(currentPage);
  if (zoomedPage !== currentPage) {
    setZoomedPage(currentPage);
    setReaderZoom(1);
  }
  const [readerBookmarksOpen, setReaderBookmarksOpen] = useState(false);
  const [readerSettingsRequest, setReaderSettingsRequest] = useState(0);

  // The phone's ayah menu copies the ayah's Arabic text, as the app's does.
  const [copiedAyah, setCopiedAyah] = useState<{ key: string; ok: boolean } | null>(null);
  const copyAyah = async (ayahKey: string) => {
    const [surahNumber, ayahNumber] = ayahKey.split(":").map(Number);
    let ok = true;
    try {
      const known = ayahs.find((item) => item.surah_number === surahNumber && item.number === ayahNumber);
      const text = known?.text_uthmani ?? (await api.getAyah(selectedEdition, surahNumber, ayahNumber)).text_uthmani;
      await navigator.clipboard.writeText(ayahDisplayText(surahNumber, ayahNumber, text));
    } catch {
      ok = false;
    }
    setCopiedAyah({ key: ayahKey, ok });
    window.setTimeout(() => setCopiedAyah((current) => current?.key === ayahKey ? null : current), 1800);
  };

  const openMemorizeAyah = async (ayahKey: string) => {
    if (!isLoggedIn && !(await loginGuest())) {
      setFeedbackMessage({ text: t("reading.sessionUnavailable"), type: "err" });
      return;
    }
    setMemorizeAyahKey(ayahKey);
  };

  const handleToggleBookmark = async (ayahNumber: number) => {
    const ayahKey = `${selectedSurah}:${ayahNumber}`;
    if (!bookmarkStateReady || bookmarkBusyKeys.has(ayahKey)) return;
    if (!isLoggedIn) {
      const res = await loginGuest();
      if (!res) {
        setFeedbackMessage({ text: t("quran.bookmarkLoginError"), type: "err" });
        return;
      }
    }

    setBookmarkBusyKeys((current) => new Set(current).add(ayahKey));
    try {
      const existing = savedAyahBookmarks[ayahKey];
      if (existing) {
        await api.deleteBookmark(existing.id, existing.revision);
        setSavedAyahBookmarks((current) => {
          const next = { ...current };
          delete next[ayahKey];
          return next;
        });
        setFeedbackMessage({ text: t("quran.bookmarkRemoved"), type: "ok" });
      } else {
        const bookmarkedAyah = await api.getAyah(selectedEdition, selectedSurah, ayahNumber);
        const bookmarkPage = bookmarkedAyah.pages[0];
        if (!bookmarkPage) throw new Error("Missing canonical ayah page");
        const created = await api.createBookmark({
          edition_code: selectedEdition,
          page_number: bookmarkPage,
          surah_number: selectedSurah,
          ayah_number: ayahNumber,
          label: t("quran.bookmarkLabel", {
            surah: selectedSurah,
            ayah: ayahNumber,
            page: bookmarkPage,
          }),
          color_key: "emerald",
        });
        setSavedAyahBookmarks((current) => ({ ...current, [ayahKey]: created }));
        setBookmarkAnimationKey(ayahKey);
        window.setTimeout(() => {
          setBookmarkAnimationKey((current) => current === ayahKey ? null : current);
        }, 900);
        setFeedbackMessage({ text: t("quran.bookmarkAdded"), type: "ok" });
      }
      setTimeout(() => setFeedbackMessage(null), 4000);
    } catch (err) {
      setFeedbackMessage({ text: api.normalizeError(err), type: "err" });
    } finally {
      setBookmarkBusyKeys((current) => {
        const next = new Set(current);
        next.delete(ayahKey);
        return next;
      });
    }
  };

  // In the full-screen reader the chips sit right under the sheet, inside its
  // scroller, as under the page in the app; elsewhere they follow the page.
  const tajweedLegend = tajweed && tajweedPage ? (
    <div className="mushaf-tajweed-legend">
      {/* The full-screen reader hides the ayah menu; the breakdown rides with the chips. */}
      {selectedMushafAyah && tajweedPage.ayahs.some((ayah) => ayah.verse_key === selectedMushafAyah && ayah.words.length > 0) && (
        <button
          className="btn btn-primary btn-sm mushaf-tajweed-breakdown"
          type="button"
          onClick={() => setBreakdownAyah(selectedMushafAyah)}
          aria-haspopup="dialog"
          data-testid="tajweed-breakdown-open-reader"
        >
          {t("tajweed.breakdown")} · {selectedMushafAyah}
        </button>
      )}
      <TajweedLegend
        reference={tajweed.reference}
        codes={tajweedPage.rules}
        ayahs={tajweedPage.ayahs}
        title={t("tajweed.legendPage")}
        onSelectRule={(code) => setTajweedSelection({ kind: "rule", code })}
      />
    </div>
  ) : null;

  return (
    <MushafReaderLayout
      active={viewMode === "mushaf"}
      page={currentPage}
      count={mushafPageCount}
      pageRatio={900 / 1481.4}
      hasNotes={translationEnabled || (tafsirEnabled && mushafTafsir)}
      hasSession={prayerReadingConfig !== null}
      onImmersiveChange={setIsImmersiveReader}
      onOpenText={localPositionReady ? openText : undefined}
      title={currentSurahObj
        ? `${formatNumber(currentSurahObj.number)}. ${localizedSurahName(currentSurahObj, locale)}`
        : t("common.surah", { surah: formatNumber(selectedSurah) })}
      subtitle={selectedMushafAyah ? t("common.ayah", { ayah: selectedMushafAyah }) : t("surahs.mushafMode")}
      juz={divisionAtAyah(juz, currentAyahKey)}
      bookmark={readerBookmark}
      onJumpPage={jumpToMushafPage}
      zoom={readerZoom}
      settingsRequest={readerSettingsRequest}
    >
      <MushafReaderPanel name="session" label={t("quran.readerSession")}>
        {prayerReadingConfig === null ? (
          <ReadingActivityTracker currentPage={canonicalPage ?? 1} viewMode={viewMode} creditPageProgress={canonicalPage !== null} />
        ) : prayerReadingReady ? (
          <>
            {!prayerReadingFinished && (
              <ReadingActivityTracker
                currentPage={canonicalPage ?? 1}
                viewMode={viewMode}
                creditPageProgress={false}
                persistActivity={false}
                timezoneName={prayerReadingConfig.timezoneName}
                onActiveSecondsChange={setPrayerReadingActiveSeconds}
              />
            )}
            <PrayerReadingSessionBar
              config={prayerReadingConfig}
              currentPage={canonicalPage}
              edition={selectedEdition}
              surah={selectedSurah}
              activeSeconds={prayerReadingActiveSeconds}
              onFinished={() => setPrayerReadingFinished(true)}
            />
          </>
        ) : (
          <section className="surface prayer-reading-session" aria-live="polite">
            {t("common.loading")}
          </section>
        )}
      </MushafReaderPanel>
      {/* Control Bar */}
      <MushafReaderPanel name="settings" label={t("quran.readerSettings")} className="surface quran-control-surface">
        <div className="surface-head" style={{ marginBottom: 16 }}>
          <div>
            <p className="eyebrow">{t("quran.eyebrow")}</p>
            <h1 className="surface-title">
              {currentSurahObj ? `${currentSurahObj.number}. ${surahName(currentSurahObj)} (${currentSurahObj.name_ar})` : t("nav.quran")}
            </h1>
            {currentSurahObj && (
              <p className="surface-subtitle">
                {t("quran.ayahsMeta", {
                  count: currentSurahObj.ayah_count,
                  revelation: currentSurahObj.revelation_type === "meccan" ? t("home.meccan") : t("home.medinan"),
                  page: currentPage,
                })}
              </p>
            )}
          </div>

          <div className="quran-mode-switch">
            <button
              className={`btn ${viewMode === "text" ? "btn-primary" : "btn-secondary"}`}
              disabled={!localPositionReady}
              onClick={openText}
            >
              {t("quran.textView")}
            </button>
            <button
              className={`btn ${viewMode === "mushaf" ? "btn-primary" : "btn-secondary"}`}
              onClick={() => openMushaf(textReadingAyah.current ?? selectedMushafAyah)}
            >
              {t("quran.mushafView", { page: currentPage })}
            </button>
          </div>
          {/* Beside the switch, not in it: the switch is two segments on a phone. */}
          <IntentPrefetchLink
            className="btn btn-secondary"
            href={localizedPath(locale, "/quran/search")}
            data-testid="quran-search-link"
          >
            {t("quranSearch.title")}
          </IntentPrefetchLink>
        </div>

        {feedbackMessage && (
          <div className={`alert ${feedbackMessage.type === "ok" ? "alert-success" : "alert-error"}`} style={{ marginBottom: 16 }}>
            {feedbackMessage.text}
          </div>
        )}

        <MushafReaderSettings>
          <div className="form-row quran-primary-controls">
            <div className="form-group">
              <label className="form-label" htmlFor="quran-edition">{t("quran.edition")}</label>
              <select
                id="quran-edition"
                value={selectedEdition}
                onChange={(e) => setSelectedEdition(e.target.value)}
                disabled={editions.length === 0}
              >
                {editions.map((ed) => (
                  <option key={ed.id} value={ed.code}>
                    {editionName(ed)} ({ed.riwayah})
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="mushaf-variant">
                {t("quran.mushafVariant")}
              </label>
              <select
                id="mushaf-variant"
                value={selectedFoundationMushafId === null ? "" : String(selectedFoundationMushafId)}
                disabled={foundationMushafs.length === 0}
                onChange={(event) => {
                  const value = event.target.value;
                  const sourceId = Number(value);
                  pendingMushafAyah.current = currentAyahKey;
                  setSelectedFoundationMushafId(sourceId);
                  writeMushafVariantPreference(sourceId);
                  setSelectedMushafAyah(currentAyahKey);
                  setCurrentPage((page) => Math.min(page, foundationMushafs.find((mushaf) => mushaf.source_id === sourceId)?.pages_count ?? 604));
                }}
              >
                {foundationMushafs.length === 0 && <option value="">{t("quran.mushafUnavailable")}</option>}
                {foundationMushafs.map((mushaf) => (
                  <option value={mushaf.source_id} key={mushaf.source_id}>
                    {mushaf.name} · {mushaf.qirat_name}
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="surah-navigation">
                {t("quran.surahSelect")}
              </label>
              <select
                id="surah-navigation"
                value={selectedSurah}
                onChange={(event) => openSurah(Number(event.target.value))}
                disabled={surahs.length === 0}
              >
                {surahs.map((s) => (
                  <option key={s.id} value={s.number}>
                    {s.number}. {surahName(s)} — {s.name_ar} ({t("quran.ayahsShort", { count: s.ayah_count })})
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group quran-page-jump">
              <label className="form-label" htmlFor="mushaf-page-jump">{t("quran.mushafPage")}</label>
              <div style={{ display: "flex", gap: 8 }}>
                <button
                  className="btn btn-secondary btn-sm"
                  onClick={() => turnMushafPage("previous")}
                  disabled={currentPage <= 1}
                >
                  ◀ {t("common.back")}
                </button>
                <input
                  id="mushaf-page-jump"
                  type="number"
                  min={1}
                  max={mushafPageCount}
                  value={currentPage}
                  onChange={(e) => {
                    const nextPage = Math.min(
                      mushafPageCount,
                      Math.max(1, Number(e.target.value)),
                    );
                    pendingMushafAyah.current = null;
                    pendingNavigationPage.current = null;
                    setSelectedMushafAyah(null);
                    setCurrentPage(nextPage);
                    queueReadingPlace({ pageNumber: nextPage });
                  }}
                  style={{ textAlign: "center", fontWeight: 700 }}
                />
                <button
                  className="btn btn-secondary btn-sm"
                  onClick={() => turnMushafPage("next")}
                  disabled={currentPage >= mushafPageCount}
                >
                  {t("common.next")} ▶
                </button>
              </div>
            </div>
          </div>

          <div className="translation-settings" style={{ marginTop: 14 }}>
            <label className="translation-toggle" htmlFor="translation-enabled">
              <input
                id="translation-enabled"
                type="checkbox"
                checked={translationEnabled}
                onChange={(event) => setTranslationEnabled(event.target.checked)}
                disabled={translationEditions.length === 0}
              />
              <span>
                <strong>{t("quran.translationToggle")}</strong>
                <small>{t("quran.translationHelp")}</small>
              </span>
            </label>
            <div className="translation-edition-control">
              <label className="form-label" htmlFor="translation-edition">
                {t("quran.translationEdition")}
              </label>
              <select
                id="translation-edition"
                value={selectedTranslationId ?? ""}
                onChange={(event) => {
                  const sourceId = Number(event.target.value);
                  setSelectedTranslationId(
                    Number.isSafeInteger(sourceId) && sourceId > 0 ? sourceId : null,
                  );
                }}
                disabled={!translationEnabled || translationEditions.length === 0}
              >
                {translationEditions.length === 0 ? (
                  <option value="">{t("quran.translationUnavailable")}</option>
                ) : selectedTranslationId === null ? (
                  <option value="">{t("quran.translationChoose")}</option>
                ) : null}
                {translationEditions.map((edition) => (
                  <option key={edition.source_id} value={edition.source_id}>
                    {edition.name} · {edition.author_name}
                  </option>
                ))}
              </select>
            </div>
            {translationEnabled && selectedTranslation && (
              <p className="translation-source-note">
                {selectedTranslation.name} · {selectedTranslation.author_name}.{" "}
                <a href={selectedTranslation.source.url} target="_blank" rel="noreferrer">
                  {selectedTranslation.source.attribution}
                </a>
              </p>
            )}
            {locale === "ar" && translationEditions.length === 0 && (
              <p className="translation-context-note">
                {t("quran.translationArabicTafsirNotice")}
              </p>
            )}
            {translationError && (
              <p className="translation-error" role="status">
                {t("quran.translationError")}
              </p>
            )}
          </div>

          <div className="translation-settings tafsir-settings" style={{ marginTop: 12 }}>
            <label className="translation-toggle" htmlFor="tafsir-enabled">
              <input
                id="tafsir-enabled"
                type="checkbox"
                checked={tafsirEnabled}
                onChange={(event) => {
                  setTafsirEnabled(event.target.checked);
                  setMushafTafsir(event.target.checked);
                  try {
                    if (event.target.checked) window.localStorage.setItem(MUSHAF_TAFSIR_KEY, "1");
                    else window.localStorage.removeItem(MUSHAF_TAFSIR_KEY);
                  } catch {
                    // The choice then lasts for this visit only.
                  }
                }}
                disabled={tafsirEditions.length === 0 || selectedTafsirId === null}
              />
              <span>
                <strong>{t("quran.tafsirToggle")}</strong>
                <small>{t("quran.tafsirHelp")}</small>
              </span>
            </label>
            <div className="translation-edition-control">
              <label className="form-label" htmlFor="tafsir-edition">
                {t("quran.tafsirEdition")}
              </label>
              <select
                id="tafsir-edition"
                value={selectedTafsirId ?? ""}
                onChange={(event) => {
                  const sourceId = Number(event.target.value);
                  setSelectedTafsirId(
                    Number.isSafeInteger(sourceId) && sourceId > 0 ? sourceId : null,
                  );
                }}
                disabled={tafsirEditions.length === 0}
              >
                {tafsirEditions.length === 0 ? (
                  <option value="">{t("quran.tafsirUnavailable")}</option>
                ) : selectedTafsirId === null ? (
                  <option value="">{t("quran.tafsirChoose")}</option>
                ) : null}
                {tafsirEditions.map((edition) => (
                  <option key={edition.source_id} value={edition.source_id}>
                    {edition.name} · {edition.author_name}
                  </option>
                ))}
              </select>
            </div>
            {selectedTafsir && (
              <p className="translation-source-note">
                {selectedTafsir.name} · {selectedTafsir.author_name}.{" "}
                <a href={selectedTafsir.source.url} target="_blank" rel="noreferrer">
                  {selectedTafsir.source.attribution}
                </a>
              </p>
            )}
            {locale === "tr" && !tafsirEditions.some((edition) => edition.language_code === "tr") && (
              <p className="translation-context-note">{t("quran.tafsirTurkishUnavailable")}</p>
            )}
            {tafsirError && (
              <p className="translation-error" role="status">
                {t("quran.tafsirError")}
              </p>
            )}
            {preferenceSyncError && (
              <p className="translation-context-note" role="status">
                {t("quran.preferenceSyncError")}
              </p>
            )}
          </div>

          <div className="form-row" style={{ marginTop: 14 }}>
            <div className="form-group">
              <label className="form-label" htmlFor="juz-navigation">{t("quran.juz")}</label>
              <select
                id="juz-navigation"
                value={currentAyah?.juz_number ?? divisionAtAyah(juz, currentAyahKey)}
                onChange={(event) => {
                  const division = juz.find((item) => item.number === Number(event.target.value));
                  if (division) navigateToDivision(division);
                }}
                disabled={juz.length === 0}
              >
                <option value="">{t("quran.goJuz")}</option>
                {juz.map((item) => (
                  <option key={item.id} value={item.number}>
                    {t("quran.divisionOption", { number: item.number, surah: item.start_ayah.surah, ayah: item.start_ayah.number, page: item.start_page })}
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="hizb-navigation">{t("quran.hizb")}</label>
              <select
                id="hizb-navigation"
                value={currentAyah?.hizb_number ?? divisionAtAyah(hizb, currentAyahKey)}
                onChange={(event) => {
                  const division = hizb.find((item) => item.number === Number(event.target.value));
                  if (division) navigateToDivision(division);
                }}
                disabled={hizb.length === 0}
              >
                <option value="">{t("quran.goHizb")}</option>
                {hizb.map((item) => (
                  <option key={item.id} value={item.number}>
                    {t("quran.divisionOption", { number: item.number, surah: item.start_ayah.surah, ayah: item.start_ayah.number, page: item.start_page })}
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="rub-navigation">{t("quran.rub")}</label>
              <select
                id="rub-navigation"
                value={currentAyah?.rub_el_hizb_number ?? divisionAtAyah(rubElHizb, currentAyahKey)}
                onChange={(event) => {
                  const division = rubElHizb.find(
                    (item) => item.number === Number(event.target.value),
                  );
                  if (division) navigateToDivision(division);
                }}
                disabled={rubElHizb.length === 0}
              >
                <option value="">{t("quran.goRub")}</option>
                {rubElHizb.map((item) => (
                  <option key={item.id} value={item.number}>
                    {t("quran.rubOption", { number: item.number, hizb: item.hizb_number, quarter: item.quarter_number, surah: item.start_ayah.surah, ayah: item.start_ayah.number })}
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="ayah-navigation">
                {t("quran.surahAyah", { count: currentSurahObj?.ayah_count || "—" })}
              </label>
              <select
                id="ayah-navigation"
                value={currentAyahKey?.split(":")[1] ?? ""}
                onChange={(event) => navigateToAyah(Number(event.target.value))}
                disabled={ayahs.length === 0}
              >
                <option value="">{t("quran.goAyah")}</option>
                {ayahs.map((ayah) => (
                  <option key={ayah.id} value={ayah.number}>
                    {t("quran.ayahOption", { surah: selectedSurah, ayah: ayah.number, pages: ayah.pages.join(", ") })}
                  </option>
                ))}
              </select>
            </div>
          </div>
        </MushafReaderSettings>
        {selectedFoundationMushaf && (
          <p className="reader-source-note">
            {selectedFoundationMushaf.source.attribution}{" "}
            <a href={selectedFoundationMushaf.source.url} target="_blank" rel="noreferrer">{selectedFoundationMushaf.source.name}</a>
          </p>
        )}
      </MushafReaderPanel>

      <MushafReaderPanel name="audio" label={t("audio.playerTitle")} className="surface quran-audio-surface">
        <MushafAudioPlayer
          editionCode={selectedEdition}
          selectedSurah={selectedSurah}
          selectedAyahKey={selectedMushafAyah}
          readerPageKey={viewMode === "mushaf" ? `${selectedEdition}:${selectedFoundationMushafId ?? "unavailable"}:${currentPage}` : undefined}
          readerAyahKey={selectedMushafAyah && mushafVerseKeys.includes(selectedMushafAyah)
            && !foundationPageLoading
            && foundationMushafPage?.page_number === currentPage
            ? selectedMushafAyah : null}
          playAyahRequest={playAyahRequest}
          controlRequest={playerControlRequest}
          onActiveAyahChange={handleActiveAyahChange}
          onPlayingChange={setIsAudioPlaying}
          onSettingsChange={setAudioSettings}
          onRecitationChange={setMushafRecitationId}
          onRecitationsChange={setMushafRecitations}
          surahName={mushafSurahName}
          pageAyahKeys={readerPageAyahKeys}
          pageNumber={viewMode === "mushaf" ? currentPage : undefined}
        />
      </MushafReaderPanel>

      {/* Content Area */}
      {viewMode === "text" ? (
        <>
        <ReaderSwipeHint hint={swipeHint} caption={t("quran.swipeHint")} />
        <ReaderSwipeReveal
          offset={textShift}
          right={{ icon: <span className="reader-swipe-glyph" aria-hidden="true">ع</span>, label: t("quran.plainText") }}
          left={{ icon: <span aria-hidden="true">📖</span>, label: t("quran.plainTextMushaf") }}
        />
        <section
          ref={setTextSurface}
          className={`surface quran-content-surface reader-swipe-surface${nextSurahRising ? " is-next-surah" : ""}`}
          style={{ transform: textShift ? `translateX(${textShift}px)` : undefined }}
        >
          {/* Bismillah Header */}
          {selectedSurah !== 1 && selectedSurah !== 9 && (
            <div style={{ textAlign: "center", padding: "16px 0 24px", borderBottom: "1px solid var(--border)" }}>
              <span className="quran-arabic-text" style={{ fontSize: 32, color: "var(--primary)" }}>
                بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ
              </span>
            </div>
          )}

          {loading ? (
            <div style={{ padding: 32, textAlign: "center", color: "var(--text-muted)" }}>
              {t("quran.loadingAyahs")}
            </div>
          ) : ayahs.length > 0 ? (
            <>
            <div ref={setWordArea} style={{ display: "flex", flexDirection: "column", gap: 16, marginTop: 16 }}>
              {ayahs.map((ayah, ayahIndex) => {
                const ayahKey = `${selectedSurah}:${ayah.number}`;
                const pageEnd = textPageEnds[ayahIndex];
                const isAyahActive = playingMushafAyah === ayahKey;
                const isAyahPlaying = isAyahActive && isAudioPlaying;
                const isAyahRepeating = isAyahActive && audioSettings.repeatMode === "ayah";
                const savedBookmark = savedAyahBookmarks[ayahKey];
                const annotation = ayahAnnotations[ayahKey];
                const bookmarkBusy = bookmarkBusyKeys.has(ayahKey);
                const bookmarkAnimating = bookmarkAnimationKey === ayahKey;
                const ayahTafsir = tafsirsByVerse[ayahKey];
                const isTafsirExpanded = expandedTafsirVerse === ayahKey;
                const tafsirStartAyah = tafsirGroupStart(
                  selectedSurah,
                  ayah.number,
                  ayahTafsir,
                  tafsirsByVerse,
                );
                const script = ayahScript(ayah.number, ayahTextParts(selectedSurah, ayah.number, ayah.text_uthmani)
                  .reduce((sum, part) => sum + (part.words?.length ?? 0), 0));
                const playbackActionLabel = isAyahPlaying
                  ? t("player.pausePlayback")
                  : isAyahActive
                    ? t("player.continue")
                    : t("player.play");
                return (
                  <Fragment key={ayah.id}>
                  {pageEnd !== null && (
                    <div className="reader-page-end" data-testid="reader-page-end">
                      <span>{t("common.page", { page: readerDigits(locale, pageEnd) })}</span>
                    </div>
                  )}
                  <article
                    data-script-ayah={ayah.number}
                    id={`quran-ayah-${selectedSurah}-${ayah.number}`}
                    className={`ayah-card${playingMushafAyah === ayahKey ? " is-audio-active" : ""}${selectedMushafAyah === ayahKey ? " is-navigation-target" : ""}${markedQuarterKey === ayahKey ? " is-marked" : ""}`}
                    data-highlight={annotation?.color_key}
                  >
                    <div className="ayah-header">
                      <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                        <span className="ayah-badge">{ayah.number}</span>
                        <span className="kpi-desc">
                          {t("quran.ayahMeta", { ayah: ayah.number, juz: ayah.juz_number })}
                        </span>
                      </div>

                      <div className="ayah-actions">
                        <div className="ayah-action-buttons">
                          <button
                            className={`btn btn-sm ayah-icon-button ayah-play-button${isAyahPlaying ? " is-active" : ""}`}
                            type="button"
                            onClick={() => handleToggleAyahPlayback(ayah.number)}
                            aria-label={`${playbackActionLabel}: ${t("common.ayah", { ayah: ayahKey })}`}
                            title={playbackActionLabel}
                          >
                            <span aria-hidden="true">{isAyahPlaying ? "⏸" : "▶"}</span>
                          </button>
                          <button
                            className={`btn btn-sm ayah-icon-button${isAyahRepeating ? " is-active" : ""}`}
                            type="button"
                            onClick={() => handleToggleAyahRepeat(ayah.number)}
                            aria-pressed={isAyahRepeating}
                            aria-label={isAyahRepeating
                              ? `${t("player.repeatAria")}: ${t("player.repeatOff")}`
                              : `${t("player.repeatAyah")}: ${t("common.ayah", { ayah: ayahKey })}`}
                            title={isAyahRepeating
                              ? `${t("player.repeatAria")}: ${t("player.repeatOff")}`
                              : `${t("player.repeatAyah")}: ${t("common.ayah", { ayah: ayahKey })}`}
                          >
                            <span aria-hidden="true">🔁</span>
                          </button>
                          <button
                            className={`btn btn-sm ayah-icon-button ayah-speed-button${audioSettings.playbackRate !== 1 ? " is-active" : ""}`}
                            type="button"
                            onClick={() => sendPlayerControl("cycle-speed")}
                            aria-label={`${t("player.speedAria")}: ${formatNumber(audioSettings.playbackRate)}×`}
                            title={`${t("player.speedAria")}: ${formatNumber(audioSettings.playbackRate)}×`}
                          >
                            {formatNumber(audioSettings.playbackRate)}×
                          </button>
                          <button
                            className={`btn btn-sm ayah-icon-button quran-favorite-button${savedBookmark ? " is-saved" : ""}${bookmarkAnimating ? " is-animating" : ""}`}
                            type="button"
                            onClick={() => void handleToggleBookmark(ayah.number)}
                            aria-label={savedBookmark
                              ? t("quran.bookmarkRemoveTitle")
                              : t("quran.bookmarkTitle")}
                            title={savedBookmark
                              ? t("quran.bookmarkRemoveTitle")
                              : t("quran.bookmarkTitle")}
                            aria-pressed={Boolean(savedBookmark)}
                            aria-busy={bookmarkBusy || !bookmarkStateReady}
                            disabled={bookmarkBusy || !bookmarkStateReady}
                          >
                            <FavoriteBookmarkIcon active={Boolean(savedBookmark)} />
                          </button>
                          <button
                            className={`btn btn-sm ayah-icon-button${annotation ? " is-active" : ""}`}
                            type="button"
                            onClick={() => setAnnotationAyahKey(ayahKey)}
                            aria-label={`${t("annotation.action")}: ${t("common.ayah", { ayah: ayahKey })}${annotation ? ` · ${ayahAnnotationLabels[ayahKey]}` : ""}`}
                            title={t("annotation.action")}
                            aria-haspopup="dialog"
                          >
                            <span aria-hidden="true">✎</span>
                          </button>
                          {/* Phones only, as in the app's ayah menu. */}
                          <button
                            className={`btn btn-sm ayah-icon-button ayah-copy-button${copiedAyah?.key === ayahKey ? " is-active" : ""}`}
                            type="button"
                            onClick={() => void copyAyah(ayahKey)}
                            aria-label={copiedAyah?.key === ayahKey
                              ? t(copiedAyah.ok ? "quran.ayahCopied" : "quran.ayahCopyFailed")
                              : `${t("quran.ayahCopy")}: ${t("common.ayah", { ayah: ayahKey })}`}
                            title={t("quran.ayahCopy")}
                            data-testid="ayah-copy"
                          >
                            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                              {copiedAyah?.key === ayahKey && copiedAyah.ok
                                ? <path d="m5 13 4 4L19 7" />
                                : <><rect x="9" y="9" width="11" height="11" rx="2" /><path d="M5 15V6a2 2 0 0 1 2-2h9" /></>}
                            </svg>
                          </button>
                          <button
                            className="btn btn-sm ayah-icon-button"
                            type="button"
                            onClick={() => openAyahShare(ayahKey)}
                            aria-label={`${t("ayahShare.action")}: ${t("common.ayah", { ayah: ayahKey })}`}
                            title={t("ayahShare.action")}
                            aria-haspopup="dialog"
                          >
                            <ShareIcon />
                          </button>
                        </div>
                      </div>
                    </div>

                    {/* A no-break space keeps the marker with the last word. The
                        header already gives the number to screen readers. */}
                    <p className="quran-arabic-text">
                      {ayahTextParts(selectedSurah, ayah.number, ayah.text_uthmani).map((part, partIndex, parts) => {
                        // The basmala stands above the surah, not in its first ayah.
                        if (!part.words) return null;
                        const first = 1 + parts.slice(0, partIndex).reduce((sum, item) => sum + (item.words?.length ?? 0), 0);
                        return part.words.map((text, index) => {
                          const glyph = script?.words[first + index - 1];
                          const word = { surah: selectedSurah, ayah: ayah.number, position: first + index };
                          const selected = wordRangeContains(wordRange?.range, word);
                          return (
                            <span key={`${partIndex}-${index}`}>
                              {index > 0 && " "}
                              <span
                                className={`quran-word${selected ? " is-word-selected" : ""}${selected && sameWord(word, playingWord) ? " is-word-playing" : ""}`}
                                data-word-key={wordKey(word)}
                                style={glyph && mushafScriptWordStyle(glyph)}
                              >
                                <WordRangeHandles range={wordRange?.range ?? null} word={word} />
                                {glyph ? mushafScriptWordContent(glyph) : text}
                              </span>
                            </span>
                          );
                        });
                      })}
                      {"\u00A0"}
                      <span className="ayah-end-marker" aria-hidden="true" style={script?.end ? mushafScriptWordStyle(script.end) : undefined}>
                        {script?.end ? mushafScriptWordContent(script.end) : ayahEndMarker(ayah.number)}
                      </span>
                    </p>
                    {translationEnabled && (
                      <div className="ayah-translation notranslate" translate="no">
                        {translationLoading ? (
                          <span className="ayah-translation-status">
                            {t("quran.translationLoading")}
                          </span>
                        ) : translationsByVerse[ayahKey] ? (
                          <>
                            <p>{translationsByVerse[ayahKey].text}</p>
                            <TranslationFootnotes
                              footNotes={translationsByVerse[ayahKey].foot_notes}
                            />
                          </>
                        ) : null}
                      </div>
                    )}
                    {tafsirEnabled && ayahTafsir && tafsirStartAyah !== null && (
                      <div className="ayah-tafsir notranslate" translate="no">
                        <div className="ayah-tafsir-toolbar" data-testid="tafsir-shared-note">
                          <div>
                            <strong>{t("quran.tafsirToggle")}</strong>
                            <span>
                              {t("quran.tafsirSharedNote", {
                                from: tafsirStartAyah,
                                to: ayahTafsir.end_ayah_number,
                                ayah: tafsirStartAyah,
                              })}
                            </span>
                          </div>
                          <button
                            className="btn btn-secondary btn-sm"
                            type="button"
                            onClick={() => {
                              setExpandedTafsirVerse(`${selectedSurah}:${tafsirStartAyah}`);
                              document
                                .getElementById(`quran-ayah-${selectedSurah}-${tafsirStartAyah}`)
                                ?.scrollIntoView({ behavior: "smooth", block: "start" });
                            }}
                          >
                            {t("quran.tafsirGoToAyah", { ayah: tafsirStartAyah })}
                          </button>
                        </div>
                      </div>
                    )}
                    {tafsirEnabled && tafsirStartAyah === null && ayahTafsir && (
                      <div className="ayah-tafsir notranslate" translate="no">
                        <div className="ayah-tafsir-toolbar">
                          <div>
                            <strong>{t("quran.tafsirToggle")}</strong>
                            <span>{selectedTafsir?.name}</span>
                          </div>
                          <button
                            className="btn btn-secondary btn-sm"
                            type="button"
                            onClick={() => setExpandedTafsirVerse(
                              isTafsirExpanded ? null : ayahKey,
                            )}
                            disabled={tafsirLoading || !ayahTafsir}
                            aria-expanded={isTafsirExpanded}
                          >
                            {tafsirLoading
                              ? t("quran.tafsirLoading")
                              : isTafsirExpanded
                                ? t("quran.tafsirClose")
                                : t("quran.tafsirOpen")}
                          </button>
                        </div>
                        {ayahTafsir && (
                          <div
                            className={`ayah-tafsir-content ${isTafsirExpanded ? "" : "is-collapsed"}`}
                            data-testid="ayah-tafsir-text"
                          >
                            <span>
                              {ayahTafsir.group_verses_count > 1
                                ? t("quran.tafsirRange", {
                                    from: ayahTafsir.start_verse_key,
                                    to: ayahTafsir.end_verse_key,
                                  })
                                : t("quran.tafsirForAyah", { ayah: ayahTafsir.verse_key })}
                            </span>
                            <p>{ayahTafsir.text}</p>
                          </div>
                        )}
                      </div>
                    )}
                  </article>
                  </Fragment>
                );
              })}
            </div>
            <div className="surah-end">
              {selectedSurah >= LAST_SURAH ? (
                <QuranEnd surah={currentSurahObj} listHref={localizedPath(locale, quranEditionPath(selectedEdition))} />
              ) : (
                <NextSurahCard
                  number={selectedSurah + 1}
                  surah={surahs.find((item) => item.number === selectedSurah + 1)}
                  progress={nextPull}
                  onOpen={openNextSurah}
                  disabled={Boolean(wordRange)}
                />
              )}
            </div>
            </>
          ) : (
            <div style={{ padding: 32, textAlign: "center", color: "var(--text-muted)" }}>
              {t("quran.noAyahs")}
            </div>
          )}
        </section>
        </>
      ) : (
        /* Mushaf Page View */
        <section
          className="surface quran-content-surface mushaf-reader-surface"
          ref={mushafReader}
        >
          <div className="mushaf-reader-toolbar" aria-label={t("quran.mushafPage")}>
            <button
              className="mushaf-reader-toolbar-button"
              type="button"
              onClick={() => turnMushafPage("previous")}
              disabled={currentPage <= 1}
              aria-label={t("quran.previousPage", { page: currentPage - 1 })}
            >
              ‹
            </button>
            <div className="mushaf-reader-toolbar-status">
              <strong>{t("quran.pageOf", { page: currentPage, count: mushafPageCount })}</strong>
              <span>{t("quran.swipePages")}</span>
            </div>
            <button
              className="mushaf-reader-toolbar-button"
              type="button"
              onClick={() => turnMushafPage("next")}
              disabled={currentPage >= mushafPageCount}
              aria-label={t("quran.nextPage", { page: currentPage + 1 })}
            >
              ›
            </button>
          </div>
          <div className="mushaf-page-stage">
            <MushafGestureSurface
              onTurnPage={turnMushafPage}
              label={t("quran.madaniPage", { page: currentPage })}
            >
              {selectedFoundationMushaf ? (
                pageError || foundationIndexError ? (
                  <div className="alert alert-error" role="alert">
                    {t("quran.mushafUnavailable")}
                    <button type="button" className="btn btn-secondary" onClick={() => window.location.reload()}>{t("errorPage.retry")}</button>
                  </div>
                ) : foundationPageLoading || !versePages ? (
                  <div className="qf-mushaf-page-loading">{t("quran.qfPageLoading")}</div>
                ) : foundationMushafPage ? (
                  <MushafPageTurn
                    direction={pageTurnDirection}
                    fromText={mushafFromText}
                    pageId={`${selectedFoundationMushaf.source_id}-${foundationMushafPage.page_number}`}
                    key={selectedFoundationMushaf.source_id}
                  >
                    <div ref={setWordArea} className="word-range-area">
                    <QuranFoundationMushafPageView
                      mushaf={selectedFoundationMushaf}
                      page={foundationMushafPage}
                      surahs={surahs}
                      selectedAyahKey={selectedMushafAyah}
                      playingAyahKey={playingMushafAyah}
                      markedAyahKey={markedQuarterKey}
                      highlightColors={ayahHighlightColors}
                      annotationLabels={ayahAnnotationLabels}
                      onSelectAyah={handleSelectMushafAyah}
                      onOpenAyah={openAyahMenu}
                      tajweedWords={tajweedWords}
                      onSelectTajweedWord={handleSelectTajweedWord}
                      juz={divisionAtAyah(juz, mushafVerseKeys[0] ?? null) || null}
                      wordRange={wordRange?.range ?? null}
                      playingWord={playingWord}
                    />
                    </div>
                  </MushafPageTurn>
                ) : null
              ) : (
                <p role="status" className="qf-mushaf-page-loading">{t("quran.mushafUnavailable")}</p>
              )}
              {isImmersiveReader && tajweedLegend}
              {/* The full-screen reader hides the ayah menu; Learn stays under the sheet. */}
              {isImmersiveReader && selectedMushafAyah && mushafVerseKeys.includes(selectedMushafAyah) && (
                <div className="mushaf-reader-learn">
                  <button
                    className="btn btn-secondary btn-sm"
                    type="button"
                    onClick={() => void openMemorizeAyah(selectedMushafAyah)}
                    aria-haspopup="dialog"
                    data-testid="mushaf-memorize-ayah-reader"
                  >
                    {t("memorization.list.learn")} · {selectedMushafAyah}
                  </button>
                </div>
              )}
            </MushafGestureSurface>
            {/* Next lies to the left as in a printed Mushaf, in every interface language. */}
            {(["next", "previous"] as const).map((direction) => {
              const label = direction === "next"
                ? t("quran.nextPage", { page: currentPage + 1 })
                : t("quran.previousPage", { page: currentPage - 1 });
              return (
                <div className={`mushaf-page-arrow-rail is-${direction}`} key={direction}>
                  <button
                    className="mushaf-page-arrow"
                    type="button"
                    onClick={() => turnMushafPage(direction)}
                    disabled={direction === "next" ? currentPage >= mushafPageCount : currentPage <= 1}
                    aria-label={label}
                    title={label}
                  >
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                      <path d={direction === "next" ? "m15 6-6 6 6 6" : "m9 6 6 6-6 6"} />
                    </svg>
                  </button>
                </div>
              );
            })}
          </div>

          {selectedMushafAyah && mushafVerseKeys.includes(selectedMushafAyah) && (
            <div
              className={`mushaf-ayah-actions${ayahMenu === selectedMushafAyah ? " is-open" : ""}`}
              data-testid="mushaf-ayah-actions"
            >
              <span>{t("common.ayah", { ayah: selectedMushafAyah })}</span>
              {/* Over the phone's full-screen reader the sheet is the app's ayah
                  menu: listening, the bookmark, repeat and copy join the rest. */}
              {ayahMenu === selectedMushafAyah && isImmersiveReader && (() => {
                const ayahNumber = Number(selectedMushafAyah.split(":")[1]);
                const active = playingMushafAyah === selectedMushafAyah;
                const repeating = active && audioSettings.repeatMode === "ayah";
                const saved = Boolean(savedAyahBookmarks[selectedMushafAyah]);
                const copied = copiedAyah?.key === selectedMushafAyah ? copiedAyah : null;
                return (
                  <>
                    <button
                      className="btn btn-primary btn-sm ayah-menu-listen"
                      type="button"
                      onClick={() => handleToggleAyahPlayback(ayahNumber)}
                      data-testid="ayah-menu-listen"
                    >
                      {active && isAudioPlaying ? t("quran.ayahPause") : t("quran.ayahListen")}
                    </button>
                    <button
                      className={`btn btn-secondary btn-sm ayah-menu-bookmark${saved ? " is-active" : ""}`}
                      type="button"
                      onClick={() => void handleToggleBookmark(ayahNumber)}
                      aria-pressed={saved}
                      aria-label={saved ? t("quran.bookmarkRemoveTitle") : t("quran.bookmarkTitle")}
                      disabled={!bookmarkStateReady || bookmarkBusyKeys.has(selectedMushafAyah)}
                      data-testid="ayah-menu-bookmark"
                    >
                      <FavoriteBookmarkIcon active={saved} /> {t("profile.favoritesTitle")}
                    </button>
                    <button
                      className={`btn btn-secondary btn-sm ayah-menu-repeat${repeating ? " is-active" : ""}`}
                      type="button"
                      onClick={() => handleToggleAyahRepeat(ayahNumber)}
                      aria-pressed={repeating}
                      data-testid="ayah-menu-repeat"
                    >
                      {t("quran.ayahRepeat")}
                    </button>
                    <button
                      className="btn btn-secondary btn-sm ayah-menu-copy"
                      type="button"
                      onClick={() => void copyAyah(selectedMushafAyah)}
                      aria-live="polite"
                      data-testid="ayah-menu-copy"
                    >
                      {copied ? t(copied.ok ? "quran.ayahCopied" : "quran.ayahCopyFailed") : t("quran.ayahCopy")}
                    </button>
                  </>
                );
              })()}
              {tajweedPage?.ayahs.some((ayah) => ayah.verse_key === selectedMushafAyah && ayah.words.length > 0) && (
                <button
                  className="btn btn-secondary btn-sm"
                  type="button"
                  onClick={() => setBreakdownAyah(selectedMushafAyah)}
                  aria-haspopup="dialog"
                  aria-label={`${t("tajweed.breakdown")}: ${t("common.ayah", { ayah: selectedMushafAyah })}`}
                  data-testid="tajweed-breakdown-open"
                >
                  {t("tajweed.breakdown")}
                </button>
              )}
              <button
                className={`btn btn-secondary btn-sm${ayahAnnotations[selectedMushafAyah] ? " is-active" : ""}`}
                type="button"
                onClick={() => setAnnotationAyahKey(selectedMushafAyah)}
                aria-haspopup="dialog"
                aria-label={ayahAnnotationLabels[selectedMushafAyah]
                  ? `${t("annotation.action")} · ${ayahAnnotationLabels[selectedMushafAyah]}`
                  : undefined}
              >
                <span aria-hidden="true">✎ </span>{t("annotation.action")}
              </button>
              <button
                className="btn btn-secondary btn-sm"
                type="button"
                onClick={() => void openMemorizeAyah(selectedMushafAyah)}
                aria-haspopup="dialog"
                data-testid="mushaf-memorize-ayah"
              >
                {t("memorization.list.learn")}
              </button>
              <button
                className="btn btn-secondary btn-sm"
                type="button"
                onClick={() => openAyahShare(selectedMushafAyah)}
                aria-haspopup="dialog"
                aria-label={`${t("ayahShare.action")}: ${t("common.ayah", { ayah: selectedMushafAyah })}`}
              >
                <ShareIcon /> {t("contentShare.share")}
              </button>
              {ayahMenu === selectedMushafAyah && isImmersiveReader && (
                <div className="ayah-menu-reader" data-testid="ayah-menu-reader">
                  <label className="ayah-menu-zoom">
                    <span>{t("quran.readerZoom")}</span>
                    <input
                      type="range"
                      min={100}
                      max={300}
                      step={10}
                      value={Math.round(readerZoom * 100)}
                      onChange={(event) => setReaderZoom(Number(event.target.value) / 100)}
                      data-testid="reader-zoom"
                    />
                    <output>{formatNumber(Math.round(readerZoom * 100))}%</output>
                  </label>
                  <button className="btn btn-secondary btn-sm" type="button" onClick={() => setReaderBookmarksOpen(true)} aria-haspopup="dialog">
                    {t("quran.readerBookmarks")}
                  </button>
                  <button
                    className="btn btn-secondary btn-sm"
                    type="button"
                    onClick={() => {
                      setAyahMenu(null);
                      setReaderSettingsRequest((count) => count + 1);
                    }}
                  >
                    {t("quran.readerChooseMushaf")}
                  </button>
                  <IntentPrefetchLink className="btn btn-secondary btn-sm" href={localizedPath(locale, "/notes")}>
                    {t("notes.title")}
                  </IntentPrefetchLink>
                </div>
              )}
              {ayahMenu === selectedMushafAyah && isImmersiveReader && (
                <button
                  className="btn btn-secondary btn-sm mushaf-ayah-actions-close"
                  type="button"
                  onClick={() => setAyahMenu(null)}
                  aria-label={t("common.close")}
                >
                  ✕
                </button>
              )}
            </div>
          )}

          {!isImmersiveReader && tajweedLegend}

          <div className="mushaf-page-navigation">
            <span className="mushaf-page-navigation-status">
              {t("quran.pageOf", { page: currentPage, count: mushafPageCount })}
            </span>
          </div>
          <MushafReaderPanel name="notes" label={t("quran.readerNotes")}>
            {translationEnabled && (
              <aside
                className="mushaf-translation-panel notranslate"
                translate="no"
                aria-label={t("quran.translationToggle")}
              >
                <div className="mushaf-translation-heading">
                  <div>
                    <span className="eyebrow">{t("quran.translationToggle")}</span>
                    <strong>{selectedTranslation?.name}</strong>
                  </div>
                  <span>{t("quran.translationPage", { page: currentPage })}</span>
                </div>
                {translationLoading ? (
                  <p className="ayah-translation-status">{t("quran.translationLoading")}</p>
                ) : mushafTranslations.length > 0 ? (
                  <div className="mushaf-translation-list">
                    {mushafTranslations.map((translation) => (
                      <article key={translation.verse_key}>
                        <span>{translation.verse_key}</span>
                        <div>
                          <p>{translation.text}</p>
                          <TranslationFootnotes footNotes={translation.foot_notes} />
                        </div>
                      </article>
                    ))}
                  </div>
                ) : (
                  <p className="ayah-translation-status">
                    {t("quran.translationPageUnavailable")}
                  </p>
                )}
              </aside>
            )}
            {tafsirEnabled && mushafTafsir && (
              <aside
                className="mushaf-translation-panel mushaf-tafsir-panel notranslate"
                translate="no"
                aria-label={t("quran.tafsirToggle")}
              >
                <div className="mushaf-translation-heading">
                  <div>
                    <span className="eyebrow">{t("quran.tafsirToggle")}</span>
                    <strong>{selectedTafsir?.name}</strong>
                  </div>
                  {selectedMushafAyah && <span>{selectedMushafAyah}</span>}
                </div>
                {tafsirLoading ? (
                  <p className="ayah-translation-status">{t("quran.tafsirLoading")}</p>
                ) : !selectedMushafAyah ? (
                  <p className="ayah-translation-status">{t("quran.tafsirSelectAyah")}</p>
                ) : selectedMushafTafsir ? (
                  <div className="ayah-tafsir-content">
                    <span>
                      {selectedMushafTafsir.group_verses_count > 1
                        ? t("quran.tafsirRange", {
                            from: selectedMushafTafsir.start_verse_key,
                            to: selectedMushafTafsir.end_verse_key,
                          })
                        : t("quran.tafsirForAyah", { ayah: selectedMushafTafsir.verse_key })}
                    </span>
                    <p>{selectedMushafTafsir.text}</p>
                  </div>
                ) : (
                  <p className="ayah-translation-status">{t("quran.tafsirAyahUnavailable")}</p>
                )}
              </aside>
            )}
          </MushafReaderPanel>
        </section>
      )}
      {annotationAyahKey && (
        <AyahAnnotationDialog
          key={annotationAyahKey}
          ayahKey={annotationAyahKey}
          annotation={ayahAnnotations[annotationAyahKey]}
          ready={annotationsReady}
          onSave={(colorKey, note) => handleSaveAnnotation(annotationAyahKey, colorKey, note)}
          onRemove={() => handleRemoveAnnotation(annotationAyahKey)}
          onClose={() => setAnnotationAyahKey(null)}
        />
      )}
      {memorizeAyahKey && (() => {
        const [surahNumber, ayahNumber] = memorizeAyahKey.split(":").map(Number);
        return (
          <MemorizeAyahDialog
            key={memorizeAyahKey}
            surah={surahNumber}
            ayah={ayahNumber}
            onClose={() => setMemorizeAyahKey(null)}
          />
        );
      })()}
      {tajweedSelection && tajweed && tajweedPage && (
        <TajweedCard
          reference={tajweed.reference}
          ayahs={tajweedPage.ayahs}
          selection={tajweedSelection}
          scope="page"
          recitationId={mushafRecitationId || null}
          fallbackVoices={wordTimingFallback}
          onSelectWord={(verseKey, position) => {
            const [surah, ayah] = verseKey.split(":").map(Number);
            selectWords({ start: { surah, ayah, position }, end: { surah, ayah, position } });
          }}
          onSelect={setTajweedSelection}
          onClose={() => setTajweedSelection(null)}
        />
      )}
      {breakdownAyah && tajweed && tajweedPage && selectedFoundationMushaf && foundationMushafPage
        && tajweedPage.ayahs.some((ayah) => ayah.verse_key === breakdownAyah) && (
        <TajweedBreakdown
          reference={tajweed.reference}
          ayah={tajweedPage.ayahs.find((ayah) => ayah.verse_key === breakdownAyah)!}
          words={ayahGlyphs(selectedFoundationMushaf, foundationMushafPage, breakdownAyah)}
          recitationId={mushafRecitationId || null}
          onClose={() => setBreakdownAyah(null)}
        />
      )}
      {shareTarget && (
        <ShareDialogBoundary key={shareTarget.ayahKey} onFailure={() => void shareAyahWithoutPicture(shareTarget)}>
          <AyahShareDialog target={shareTarget} onClose={() => setShareTarget(null)} />
        </ShareDialogBoundary>
      )}
      {readerBookmarksOpen && (
        <ReaderBookmarksDialog
          onClose={() => setReaderBookmarksOpen(false)}
          onOpen={(bookmark) => {
            if (!bookmark.ayah) return;
            setAyahMenu(null);
            navigateToDivision({
              start_ayah: { surah: bookmark.ayah.surah_number, number: bookmark.ayah.ayah_number },
              start_page: bookmark.page_number ?? currentPage,
            } as QuranDivision);
          }}
        />
      )}
      {plainTextAyah !== null && viewMode === "text" && (
        <QuranPlainText
          key={`${selectedSurah}:${plainTextJumps}`}
          surah={selectedSurah}
          title={currentSurahObj
            ? `${formatNumber(currentSurahObj.number)}. ${localizedSurahName(currentSurahObj, locale)}`
            : t("common.surah", { surah: formatNumber(selectedSurah) })}
          surahs={surahs}
          juz={juz}
          hizb={hizb}
          rubElHizb={rubElHizb}
          onJump={jumpPlainText}
          surahName={currentSurahObj?.name_ar}
          // A surah's own ayahs: the next one's arrive a moment after it opens.
          ayahs={ayahs.filter((ayah) => ayah.surah_number === selectedSurah)}
          startAyah={plainTextAyah}
          range={wordRange?.range ?? null}
          playingWord={playingWord}
          wordArea={setPlainWordArea}
          mushaf={selectedFoundationMushaf}
          versePages={versePages}
          onLeave={leavePlainText}
          onSettle={reachPlainQuarter}
          markedAyah={quarterMark?.start_ayah.surah === selectedSurah ? quarterMark.start_ayah.number : null}
          thisSurah={currentSurahObj}
          nextSurah={surahs.find((item) => item.number === selectedSurah + 1)}
          listHref={localizedPath(locale, quranEditionPath(selectedEdition))}
          onNextSurah={openNextSurah}
          entering={nextSurahRising}
        />
      )}
      {wordRange && (
        <WordRangeBar
          range={wordRange.range}
          wordCount={wordRange.count}
          recitationId={mushafRecitationId || null}
          reciterName={(() => {
            const chosen = mushafRecitations.find((item) => item.id === mushafRecitationId);
            return chosen ? reciterName(chosen.reciter, locale) : undefined;
          })()}
          fallbackVoices={wordTimingFallback}
          onClear={clearWords}
          onMore={() => {
            const ayahKey = `${wordRange.range.start.surah}:${wordRange.range.start.ayah}`;
            if (plainTextAyah === null) {
              openAyahMenu(ayahKey);
              return;
            }
            // The ayah's buttons are on its card, under the plain text.
            leavePlainText(wordRange.range.start.ayah);
            window.requestAnimationFrame(() => openAyahMenu(ayahKey));
          }}
          onShare={() => openWordRangeShare(wordRange.range)}
          onPlayingWord={setPlayingWord}
        />
      )}
      {/* Inside the reader layout, so it also shows in full screen. */}
      <QuranQuarterMark label={quarterMarkLabel} />
    </MushafReaderLayout>
  );
}

// The reader reads the query string and the saved position, so it renders in
// the browser only. Until it mounts, the server HTML shows the canonical text of
// the first Mushaf page and links to every surah.
function QuranReaderPreview({ preview }: { preview?: PublishedQuranReaderPreview | null }) {
  const { locale, t } = useI18n();
  if (!preview) return <div className="quran-reader-boot">{t("quran.loading")}</div>;
  const { edition, surahs, firstPageAyahs } = preview;
  const firstSurah = surahs.find((surah) => surah.number === firstPageAyahs[0]?.surah_number);
  return (
    <div className="quran-reader-boot quran-reader-preview" aria-busy="true">
      <p className="eyebrow">{t("quran.eyebrow")}</p>
      <h1 className="surface-title">
        {firstSurah
          ? `${firstSurah.number}. ${localizedSurahName(firstSurah, locale)} (${firstSurah.name_ar})`
          : t("nav.quran")}
      </h1>
      <p className="surface-subtitle">
        {localizedEditionName(edition, locale)} · {t("quran.loading")}
      </p>
      {firstPageAyahs.length > 0 && (
        <p className="quran-arabic-text quran-reader-preview-page" lang="ar" dir="rtl">
          {firstPageAyahs
            .map((ayah) => `${ayahDisplayText(ayah.surah_number, ayah.number, ayah.text_uthmani)} ${ayahEndMarker(ayah.number)}`)
            .join(" ")}
        </p>
      )}
      <nav className="quran-reader-preview-surahs" aria-label={t("home.surahCatalog")}>
        {surahs.map((surah) => (
          <a key={surah.id} href={localizedPath(locale, quranSurahPath(edition.code, surah.number))}>
            {surah.number}. {localizedSurahName(surah, locale)}
          </a>
        ))}
      </nav>
    </div>
  );
}

export default function QuranPage({
  preview,
  link,
  fallback,
}: {
  preview?: PublishedQuranReaderPreview | null;
  link?: QuranReaderLink;
  /** Server HTML until the reader mounts; the first Mushaf page by default. */
  fallback?: ReactNode;
}) {
  return (
    <Suspense fallback={fallback ?? <QuranReaderPreview preview={preview} />}>
      <QuranContent link={link} />
    </Suspense>
  );
}
