/**
 * IQRO - Typed API Client
 * Compatible with Django backend specification and DRF serializers.
 */

import type { QuranSearchResponse } from "./quran-search";
import {
  applyRemoteAyahAnnotations,
  discardEntityOperation,
  enqueueSyncOperation,
  getAyahAnnotations,
  getPendingSyncCount,
  getPendingSyncOperations,
  getReadingPositionId,
  getSyncCursor,
  hasQueuedSyncOperation,
  isAyahAnnotationCacheSeeded,
  markAyahAnnotationCacheSeeded,
  markSyncOperationsInFlight,
  rebaseOutboxFromSnapshot,
  rekeyLocalAyahAnnotation,
  rememberReadingPositionId,
  removeLocalAyahAnnotation,
  removeSyncOperations,
  replaceAyahAnnotationsFromSnapshot,
  replaceSyncOperation,
  retargetQueuedOperations,
  setSyncCursor,
  storeLocalAyahAnnotation,
} from "./sync-state";
import { normalizeAyahHighlightColor } from "./ayah-annotations";
import { Locale, MessageKey, Messages } from "./i18n";
import { collectCursorPages } from "./cursor-pagination";
import type { PrayerRegionalDefaults } from "./prayer-input";

// Backend max_page_size: audio catalogs 100, bookmarks 200.
const AUDIO_CATALOG_PAGE_SIZE = 100;
const BOOKMARKS_PAGE_SIZE = 200;

export type RequestState<T = unknown> = {
  loading?: boolean;
  data?: T;
  error?: string;
};

export const SOCIAL_PLATFORM_CODES = [
  "telegram",
  "youtube",
  "instagram",
  "vk",
  "tiktok",
  "x",
  "facebook",
  "threads",
  "whatsapp",
  "discord",
  "linkedin",
  "pinterest",
  "odnoklassniki",
  "dzen",
  "rutube",
  "github",
  "reddit",
  "twitch",
  "snapchat",
  "bluesky",
] as const;

export type SocialPlatformCode = (typeof SOCIAL_PLATFORM_CODES)[number];

export type SocialProfile = {
  platform: SocialPlatformCode;
  platform_name: string;
  display_name: string;
  url: string;
  sort_order: number;
  include_in_seo: boolean;
};

export const ACCOUNT_LIFECYCLE_NOTICE_KEY = "quran_platform_account_lifecycle_notice_v1";

// ---------------------------------------------------------------------------
// Authentication Types
// ---------------------------------------------------------------------------
export type DevicePlatform = "web" | "ios" | "android" | "telegram";
export type SupportedLocale = Locale;

export type GuestBootstrapRequest = {
  locale: SupportedLocale;
  app_version: string;
};

export type UserSummary = {
  id: string;
  status: "guest" | "active" | "pending_deletion" | "suspended" | "deleted";
  preferred_locale: SupportedLocale;
  email: string | null;
  deletion_requested_at: string | null;
  deletion_scheduled_for: string | null;
};

export type DeviceSummary = {
  id: string;
  platform: DevicePlatform;
  locale: SupportedLocale;
  app_version: string;
  bootstrap_generation: number;
};

export type DeviceInventory = {
  id: string;
  platform: DevicePlatform;
  locale: SupportedLocale;
  app_version: string;
  created_at: string;
  last_seen_at: string;
  last_session_used_at: string | null;
  active_session_count: number;
  is_current: boolean;
};

export type CurrentSessionSummary = {
  user: UserSummary;
  device: DeviceSummary;
};

export type AuthTokens = {
  token_type: string;
  access_token: string;
  expires_in: number;
  access_expires_at: string;
};

export type GuestBootstrapResponse = AuthTokens & {
  user: UserSummary;
  device: DeviceSummary;
};

export type InstallIdentity = {
  installation_id: string;
  installation_credential: string;
};

export type EmailChallenge = {
  challenge_id: string;
  expires_in: number;
  expires_at: string;
};

export type EmailVerificationResponse = GuestBootstrapResponse & {
  merged_guest: boolean;
  replayed: boolean;
};

export type GoogleSignInConfig = {
  enabled: boolean;
  client_id: string | null;
};

// ---------------------------------------------------------------------------
// Share & Referral Types
// ---------------------------------------------------------------------------
export type ShareCampaignConfig = {
  key: string;
  config_version: number;
  updated_at: string;
  locale: SupportedLocale;
  title: string;
  message: string;
  cta_label: string;
  canonical_download_url: string;
  ios_url: string;
  android_url: string;
  referral_enabled: boolean;
};

export type ShareConfigResponse = {
  available: boolean;
  fallback_reason: string | null;
  requested_locale: string;
  used_fallback: boolean;
  campaign: ShareCampaignConfig | null;
};

export type ReferralLink = {
  campaign_key: string;
  code: string;
  short_url: string;
  is_enabled: boolean;
  created_at: string;
};

export type ReferralSummary = {
  campaign_key: string;
  invited: number;
  qualified: number;
  reward_balance: number;
  pending_reward: number;
};

export type ShareEventInput = {
  campaignKey: string;
  referralCode?: string;
  action: "open-system-share" | "copy-link" | "copy-code";
  result: "shared" | "copied" | "dismissed" | "unavailable";
};

// ---------------------------------------------------------------------------
// Quran Catalog & Mushaf Types
// ---------------------------------------------------------------------------
export type QuranEditionVersion = {
  id: string;
  version: string;
  checksum_sha256: string;
  page_count: number;
  surah_count: number;
  juz_count: number;
  hizb_count: number;
  rub_el_hizb_count: number;
  published_at: string;
};

export type QuranEdition = {
  id: string;
  code: string;
  name_ar: string;
  name_en: string;
  name_ru: string;
  riwayah: string;
  source_name: string;
  source_url: string;
  license_name: string;
  license_url: string;
  active_version?: QuranEditionVersion;
};

export type Surah = {
  id: string;
  number: number;
  name_ar: string;
  name_en: string;
  name_ru: string;
  revelation_type: "meccan" | "medinan" | string;
  ayah_count: number;
  first_page: number | null;
};

export type Ayah = {
  id: string;
  edition_code: string;
  content_version: string;
  surah_number: number;
  number: number;
  text_uthmani: string;
  juz_number: number;
  hizb_number: number | null;
  rub_el_hizb_number: number | null;
  pages: number[];
};

export type QuranTranslationEdition = {
  source_id: number;
  slug: string;
  language_code: string;
  language_name: string;
  name: string;
  author_name: string;
  active_version: {
    sync_sequence: number;
    schema_version: string;
    checksum_sha256: string;
    ayah_count: number;
    published_at: string;
  };
  source: {
    name: string;
    url: string;
    license_name: string;
    license_url: string;
    attribution: string;
  };
};

export type AyahTranslation = {
  verse_key: string;
  surah_number: number;
  ayah_number: number;
  text: string;
  foot_notes: Array<string | { id?: number | string; text?: string; [key: string]: unknown }> |
    Record<string, unknown>;
};

export type QuranTafsirEdition = {
  source_id: number;
  slug: string;
  language_code: string;
  language_name: string;
  name: string;
  author_name: string;
  active_version: {
    sync_sequence: number;
    schema_version: string;
    checksum_sha256: string;
    record_count: number;
    covered_ayah_count: number;
    published_at: string;
  };
  source: QuranTranslationEdition["source"];
};

export type AyahTafsir = {
  verse_key: string;
  surah_number: number;
  ayah_number: number;
  start_verse_key: string;
  end_verse_key: string;
  start_surah_number: number;
  start_ayah_number: number;
  end_surah_number: number;
  end_ayah_number: number;
  group_verses_count: number;
  text: string;
};

// ---------------------------------------------------------------------------
// Dua Catalog Types
// ---------------------------------------------------------------------------
export type DuaSourceEdition = {
  language_code: SupportedLocale;
  provider: string;
  source_item_id: string;
  title: string;
  author: string;
  translator: string;
  reviewer: string;
  source_url: string;
  rights_url: string;
  source_version: string;
};

export type DuaCollection = {
  id: string;
  slug: string;
  version: string;
  schema_version: number;
  category_count: number;
  entry_count: number;
  published_at: string;
  source: DuaSourceEdition | null;
};

export type DuaCategory = {
  id: string;
  collection: string;
  collection_title: string;
  collection_version: string;
  source_number: number;
  slug: string;
  title: string;
  entry_count: number;
};

export type DuaEvidence = {
  kind: "hadith" | "quran" | "source_note";
  provider: string;
  source_name: string;
  source_reference: string;
  source_url: string;
  grade: string;
  external_id: string;
  verification_status: "source_only" | "editorially_verified";
};

export type DuaAudioAsset = {
  id: string;
  language_code: string;
  provider: string;
  reader_name: string;
  reader_name_ar: string;
  url: string;
  source_url: string;
  rights_url: string;
  source_version: string;
};

export type DuaEntry = {
  id: string;
  source_number: number;
  slug: string;
  collection: string;
  collection_version: string;
  category: {
    source_number: number;
    slug: string;
    title: string;
  };
  arabic_text: string;
  repetitions: number;
  repetition_label: string;
  translation: {
    language_code: SupportedLocale;
    meaning_text: string;
    transliteration: string;
    /** Commentary the source printed in brackets; absent before the API had it. */
    note?: string;
  } | null;
  /** The morning and evening adhkar cards' own reading, by time of day. */
  time_variants?: Partial<Record<DuaTimeOfDay, DuaTimeVariant>>;
  evidence: DuaEvidence[];
  source: DuaSourceEdition | null;
  audio: DuaAudioAsset[];
};

export type DuaTimeOfDay = "morning" | "evening";

export type DuaTimeVariant = {
  arabic_text: string;
  meaning_text: string;
  transliteration: string;
  note?: string;
};

export type DuaFavorite = {
  id: string | null;
  collection: string;
  source_number: number;
  is_favorite: boolean;
  created_at: string | null;
  entry?: DuaEntry | null;
};

export type QuranReaderPreference = {
  id: string | null;
  locale: SupportedLocale;
  translation_enabled: boolean;
  translation_source_id: number | null;
  tafsir_enabled: boolean;
  tafsir_source_id: number | null;
  revision: number;
  client_updated_at: string | null;
  device_id: string | null;
  created_at: string | null;
  updated_at: string | null;
};

export type QuranFoundationMushafRendering =
  | {
      available: true;
      mode: "page-font";
      font_format: "woff2" | string;
      font_url_template: string;
      font_url?: string;
      color_format?: string;
    }
  | {
      available: true;
      mode: "unicode-font";
      font_format: "woff2" | string;
      font_url: string;
    }
  | {
      available: true;
      mode: "word-images";
      image_base_url: string;
      image_version: string;
      font_url?: undefined;
    }
  | {
      available: false;
      mode: string;
      reason: string;
    };

export type QuranFoundationMushaf = {
  source_id: number;
  name: string;
  description: string;
  qirat_name: string;
  pages_count: number;
  lines_per_page: number;
  default_font_name: string;
  mapping_mode: string;
  schema_version: string;
  sync_sequence: number;
  source_checksum_sha256: string;
  last_synced_at: string;
  rendering: QuranFoundationMushafRendering;
  source: {
    name: string;
    url: string;
    attribution: string;
  };
};

export type QuranFoundationMushafWord = {
  id: number;
  word_id: number | null;
  verse_id: number | null;
  page_number: number;
  line_number: number;
  position_in_line: number;
  position_in_page: number;
  position_in_verse: number | null;
  char_type_id: number | null;
  char_type_name: string;
  text: string;
  css_class: string;
  css_style: string;
  verse_key?: string | null;
  image_url?: string;
  text_runs?: { text: string; rule?: string; color?: string }[];
};

export type QuranFoundationMushafPage = {
  mushaf_id: number;
  qirat_name: string;
  font_name: string;
  rendering: QuranFoundationMushafRendering;
  layout?: {
    version: 1;
    name: string;
    source_url: string;
    source_sha256: string;
    decoration_font_url: string;
    lines_per_page: number;
    lines: {
      line_number: number;
      line_type: "ayah" | "surah_name" | "basmallah";
      is_centered: boolean;
      surah_number: number | null;
    }[];
  } | null;
  /** Printed headings from the source's surah-header font, by surah number. */
  surah_header?: {
    font_url: string;
    font_sha256: string;
    glyph_ids: Record<string, number>;
  } | null;
  page_number: number;
  pages_count?: number;
  lines_per_page?: number;
  source_checksum_sha256?: string;
  verse_keys?: string[];
  verse_mapping: Record<string, string>;
  first_verse_id: number | null;
  last_verse_id: number | null;
  first_word_id: number | null;
  last_word_id: number | null;
  verses_count: number;
  words: QuranFoundationMushafWord[];
};

/** Localized texts keyed by interface language (ru, en, ar, tr). */
export type TajweedTexts = Record<string, string>;

export type TajweedRuleVariant = {
  code: string;
  name: TajweedTexts;
  why: TajweedTexts;
  how: TajweedTexts;
  /** The name and the «how to read» line in plain words. */
  simple_name?: TajweedTexts;
  simple_how?: TajweedTexts;
};

export type TajweedRule = TajweedRuleVariant & {
  arabic_name: string;
  /** Colour of the rule in the QCF V4 tajweed Mushaf palette. */
  color: string;
  /** The code of the rule's family. */
  family?: string;
  /** The counts a lengthening is held for: [2], [4, 5], [2, 4, 6]. */
  counts?: number[];
  variants: TajweedRuleVariant[];
};

/** What the reader does with the letters: lengthen, sound through the nose, bounce, skip. */
export type TajweedFamily = {
  code: string;
  color: string;
  name: TajweedTexts;
  /** One plain line of a legend section. */
  summary: TajweedTexts;
};

export type TajweedReference = {
  version: string;
  review_status: "pending_teacher_review" | string;
  languages: string[];
  families?: TajweedFamily[];
  rules: TajweedRule[];
};

/** A rule inside one word: `start`/`end` are offsets into the word text. */
export type TajweedFragment = {
  code: string;
  start: number;
  end: number;
  joins_previous?: boolean;
  joins_next?: boolean;
  variant?: string;
};

export type TajweedWord = {
  /** Quran.Foundation `position_in_verse`, the same word as the QCF V4 glyph. */
  position: number;
  text: string;
  rules: TajweedFragment[];
};

export type TajweedAyah = {
  verse_key: string;
  surah_number: number;
  ayah_number: number;
  page_number: number;
  rules: string[];
  /** Only the words that carry rules. */
  words: TajweedWord[];
};

export type TajweedPage = {
  page_number: number;
  rules: string[];
  ayahs: TajweedAyah[];
  source: { name: string; url: string; attribution: string };
};

export type QuranDivision = {
  id: string;
  number: number;
  start_ayah: { id: string; surah: number; number: number };
  end_ayah: { id: string; surah: number; number: number };
  start_page: number;
  end_page: number;
};

export type Juz = QuranDivision;
export type Hizb = QuranDivision;
export type RubElHizb = QuranDivision & {
  hizb_number: number;
  quarter_number: number;
};

// ---------------------------------------------------------------------------
// Audio Types
// ---------------------------------------------------------------------------
export type Reciter = {
  id: string;
  slug: string;
  name_ar: string;
  name_en: string;
  name_ru: string;
  name_tr?: string;
  country_code: string;
  biography_ar?: string;
  biography_en?: string;
  biography_ru?: string;
  biography_tr?: string;
  /** The 640 px portrait copy for the player artwork; the original until it is generated. */
  portrait_url?: string | null;
  /** The 320 px copy for avatars in lists and cards. */
  portrait_thumbnail_url?: string | null;
  /** Also plays in the Mushaf and Memorization, not only in the audio player. */
  full_support?: boolean;
};

export type Recitation = {
  id: string;
  code: string;
  version: string;
  style: string;
  reciter: Reciter;
  quran_edition: {
    id: string;
    code: string;
    content_version: string;
    riwayah: string;
  };
  source: {
    name: string;
    url: string;
    version: string;
    checksum_sha256: string;
  };
  license: {
    rights_holder: string;
    name: string;
    url: string;
    spdx_id: string;
    attribution: string;
  };
  rights: { stream: boolean; offline_download: boolean };
  coverage: {
    track_count: number;
    surah_count: number;
    expected_ayahs: number;
    timed_ayahs: number;
    complete: boolean;
    timings_complete: boolean;
    /** The surahs a recitation holds; listening-only recordings may be partial. */
    surah_numbers?: number[];
    /** Surahs that play whole: the source timed another recording of them. */
    untimed_surah_numbers?: number[];
  };
  timings: { available: boolean; segment_count: number; complete: boolean };
  capabilities: {
    listen: boolean;
    ayah_playback: boolean;
    memorization: boolean;
    offline: boolean;
  };
  /** The recording the Mushaf, Memorization and the courses play until the visitor picks one. */
  teaching_default?: boolean;
  published_at: string;
};

export type AudioAsset = {
  url: string;
  content_type: string;
  codec: "mp3" | "opus" | "aac" | "flac" | string;
  bitrate_kbps: number;
  bytes: number;
  sha256: string | null;
  etag: string | null;
  range_supported: boolean;
  immutable: boolean;
};

export type AudioRendition = {
  id: string;
  quality: "economy" | "standard" | "high";
  is_default: boolean;
  asset: AudioAsset;
};

export type AudioTrack = {
  id: string;
  recitation_id: string;
  scope: "surah" | "juz" | "ayah" | string;
  surah_number: number | null;
  juz_number: number | null;
  duration_ms: number;
  offline_download_allowed: boolean;
  asset: AudioAsset;
  renditions: AudioRendition[];
};

export type AyahAudioSegment = {
  ayah_id: string;
  surah_number: number;
  ayah_number: number;
  start_ms: number;
  end_ms: number;
  /** Word timings `[position, start_ms, end_ms]`; only in single-ayah playback. */
  words?: [number, number, number][];
};

export type SurahPlayback = {
  track: AudioTrack;
  segments: AyahAudioSegment[];
};

// ---------------------------------------------------------------------------
// Prayer Times Types
// ---------------------------------------------------------------------------
export type PrayerMethod = {
  id: string;
  code: string;
  available: boolean;
  name: { ar: string; en: string; ru: string; tr?: string };
  description: { ar: string; en: string; ru: string };
  checksum_sha256: string;
  parameters?: {
    fajr_angle: string | number;
    isha: {
      type?: string;
      angle: string | number | null;
      interval_minutes: number | null;
      twilight_portion?: string | number | null;
    };
    method_adjustments?: Partial<PrayerAdjustments>;
  };
  high_latitude_rules?: { default?: string; supported?: string[] };
};

export type PrayerMethodsResponse = {
  catalog_version: string;
  configuration_schema_version: number;
  algorithm?: { id: string; version: string; upstream?: string };
  checksum_sha256: string;
  methods: PrayerMethod[];
  regional_defaults?: PrayerRegionalDefaults;
};

export type PrayerTimeEvent = {
  local: string;
  utc: string;
  utc_offset_seconds: number;
};

export type PrayerTimesResult = {
  fajr: PrayerTimeEvent;
  sunrise: PrayerTimeEvent;
  dhuhr: PrayerTimeEvent;
  asr: PrayerTimeEvent;
  maghrib: PrayerTimeEvent;
  isha: PrayerTimeEvent;
  qiyam?: PrayerTimeEvent;
};

export type PrayerCalculationRequest = {
  date: string;
  timezone: string;
  location: {
    latitude: string | number;
    longitude: string | number;
  };
  method_config_id: string;
  method_checksum_sha256?: string;
  asr_method?: "standard" | "hanafi";
  high_latitude_rule?: string;
  polar_resolution?: string;
  adjustments?: {
    fajr?: number;
    sunrise?: number;
    dhuhr?: number;
    asr?: number;
    maghrib?: number;
    isha?: number;
  };
};

export type PrayerCity = {
  id: number;
  name: string;
  country_code: string;
  latitude: string;
  longitude: string;
  timezone: string;
};

export type PrayerCalculationResponse = {
  date: string;
  timezone: string;
  method: { id: string; code: string; catalog_version?: string; checksum_sha256?: string; name?: { ar: string; en: string; ru: string } };
  times?: PrayerTimesResult;
  prayer_times?: PrayerTimesResult;
};

export type PrayerAdjustments = {
  fajr: number;
  sunrise: number;
  dhuhr: number;
  asr: number;
  maghrib: number;
  isha: number;
};

export type PrayerProfile = {
  id: string;
  method_config: {
    id: string;
    code: string;
    catalog_version: string;
    checksum_sha256: string;
  };
  method_available: boolean;
  asr_method: "standard" | "hanafi";
  high_latitude_rule: "middle_of_night" | "seventh_of_night" | "twilight_angle";
  polar_resolution: "unresolved" | "aqrab_balad" | "aqrab_yaum";
  adjustments: PrayerAdjustments;
  timezone_mode: "device_local" | "fixed";
  fixed_timezone: string | null;
  revision: number;
  client_updated_at: string;
  device_id: string | null;
  created_at: string;
  updated_at: string;
};

// ---------------------------------------------------------------------------
// Reading, Bookmarks & Sync Types
// ---------------------------------------------------------------------------
export type ReadingPosition = {
  id?: string;
  edition_code: string;
  page_number: number;
  ayah: {
    id: string;
    surah_number: number;
    ayah_number: number;
  } | null;
  intra_page_anchor?: {
    line_number?: number;
    x_ratio?: number;
    y_ratio?: number;
  };
  progress_percent: string;
  revision: number;
  last_read_at: string;
  client_updated_at: string;
};

export type ReadingGoalMetric = "minutes" | "pages" | "ayahs";

export type ReadingGoal = {
  id: string;
  metric: ReadingGoalMetric;
  target_amount: string;
  timezone_name: string;
  started_on: string;
  ended_on: string | null;
  status: "active" | "archived";
  revision: number;
  client_updated_at: string;
  device_id: string | null;
  created_at: string;
  updated_at: string;
};

export type GoalProgress = {
  goal_id: string;
  local_date: string;
  metric: ReadingGoalMetric;
  target_amount: string;
  achieved_amount: string;
  remaining_amount: string;
  is_completed: boolean;
  completed_at: string | null;
};

export type ReadingStreak = {
  current_count: number;
  longest_count: number;
  last_qualifying_date: string | null;
};

export type ReadingToday = {
  local_date: string;
  timezone_name: string;
  continue_reading: ReadingPosition | null;
  goal: ReadingGoal | null;
  progress: GoalProgress | null;
  streak: ReadingStreak;
};

export type PrayerReadingPrayer = "fajr" | "dhuhr" | "asr" | "maghrib" | "isha";

export type PrayerReadingPlan = {
  id: string;
  pages_per_prayer: number;
  notifications_enabled: boolean;
  timezone_name: string;
  revision: number;
  client_updated_at: string;
  device_id: string | null;
  created_at: string;
  updated_at: string;
};

export type PrayerReadingCheckIn = {
  metric: ReadingGoalMetric;
  amount: string;
  id: string;
  prayer: PrayerReadingPrayer;
  local_date: string;
  timezone_name: string;
  pages: number;
  reading_session_id: string | null;
  revision: number;
  client_updated_at: string;
  device_id: string | null;
  created_at: string;
  updated_at: string;
};

export type PrayerReadingDay = {
  goal: ReadingGoal | null;
  targets: Record<PrayerReadingPrayer, string>;
  achieved_amount: string;
  target_amount: string;
  remaining_amount: string;
  local_date: string;
  timezone_name: string;
  plan: PrayerReadingPlan | null;
  check_ins: PrayerReadingCheckIn[];
  achieved_pages: number;
  target_pages: number;
  remaining_pages: number;
};

export type ReadingSession = {
  id: string;
  goal_id: string | null;
  source: "automatic" | "manual";
  status: "active" | "completed" | "discarded";
  timezone_name: string;
  local_date: string;
  started_at: string | null;
  ended_at: string | null;
  active_seconds: number;
  credited_pages: number;
  credited_ayahs: number;
  manual_metric: ReadingGoalMetric | null;
  manual_amount: string | null;
  revision: number;
  client_updated_at: string;
  device_id: string | null;
  deleted_at: string | null;
  created_at: string;
  updated_at: string;
};

export type ReadingPlannerDayState =
  | "no_goal"
  | "pending"
  | "missed"
  | "partial"
  | "completed";

export type ReadingPlannerGoal = {
  id: string;
  metric: ReadingGoalMetric;
  target_amount: string;
  achieved_amount: string;
  remaining_amount: string;
};

export type ReadingPlannerDay = {
  local_date: string;
  state: ReadingPlannerDayState;
  has_reading: boolean;
  goal: ReadingPlannerGoal | null;
  prayer_check_ins: PrayerReadingCheckIn[];
  prayer_pages: number;
  prayer_count: number;
  automatic_sessions: number;
  automatic_active_seconds: number;
  automatic_pages: number;
  automatic_ayahs: number;
};

export type ReadingPlanner = {
  local_date: string;
  timezone_name: string;
  days: ReadingPlannerDay[];
};

export type MemorizationAssessment = "difficult" | "repeat" | "memorized";

export type MemorizationAyah = {
  id: string;
  surah_number: number;
  ayah_number: number;
  text_uthmani: string;
};

export type MemorizationPlan = {
  id: string;
  edition_code: string;
  content_version: string;
  start_ayah: MemorizationAyah;
  end_ayah: MemorizationAyah;
  recitation_id: string | null;
  reciter: Pick<Reciter, "id" | "name_ar" | "name_en" | "name_ru" | "name_tr"> | null;
  daily_repetitions: number;
  pause_seconds: number;
  timezone_name: string;
  revision: number;
  client_updated_at: string;
  device_id: string | null;
  created_at: string;
  updated_at: string;
};

export type MemorizationSession = {
  id: string;
  plan_id: string;
  start_ayah: MemorizationAyah;
  end_ayah: MemorizationAyah;
  daily_target_repetitions: number;
  completed_repetitions: number;
  assessment: MemorizationAssessment;
  duration_seconds: number;
  timezone_name: string;
  local_date: string;
  client_updated_at: string;
  device_id: string | null;
  created_at: string;
};

export type MemorizationItemStatus = "active" | "queued" | "memorized";

export type MemorizationItem = {
  id: string;
  status: MemorizationItemStatus;
  position: number;
  source: "mushaf" | "manual";
  start_ayah: MemorizationAyah;
  end_ayah: MemorizationAyah;
  ayah_count: number;
  memorized_at: string | null;
  created_at: string;
};

export type MemorizationList = {
  revision: number;
  items: MemorizationItem[];
  memorized_ayah_count: number;
};

/** A Mushaf selection; it may cross into the next surah. */
export type MemorizationSelection = {
  start_surah: number;
  start_ayah: number;
  end_surah: number;
  end_ayah: number;
};

export type MemorizationSelectionPreview = {
  state: "empty" | "duplicate" | "extendable" | "choose";
  revision: number;
  item: MemorizationItem | null;
  extend_to: { surah_number: number; start_ayah_number: number; end_ayah_number: number } | null;
};

export type MemorizationItemMutation = MemorizationList & {
  result: "started" | "queued" | "merged" | "now" | "extended" | "duplicate" | "memorized" | "removed";
  item: MemorizationItem | null;
  next: MemorizationItem | null;
  plan: MemorizationPlan | null;
};

export type MemorizationDashboard = MemorizationList & {
  timezone_name: string;
  plan: MemorizationPlan | null;
  today: {
    local_date: string;
    completed_repetitions: number;
    target_repetitions: number;
    remaining_repetitions: number;
    is_completed: boolean;
    last_assessment: MemorizationAssessment | null;
    sessions: MemorizationSession[];
  };
  recent_days: Array<{
    local_date: string;
    completed_repetitions: number;
    session_count: number;
    last_assessment: MemorizationAssessment;
  }>;
};

export type Bookmark = {
  id: string;
  edition_code: string;
  page_number: number | null;
  ayah: {
    id: string;
    surah_number: number;
    ayah_number: number;
    surah_name_ar?: string;
    surah_name_en?: string;
    surah_name_ru?: string;
  } | null;
  label: string;
  color_key: string;
  note?: string;
  revision: number;
  created_at?: string;
  updated_at?: string;
  deleted_at: string | null;
};

/** Highlight and note of one ayah; any annotation is highlighted (app parity). */
export type AyahAnnotation = {
  id: string;
  edition_code: string;
  page_number: number | null;
  ayah: Bookmark["ayah"];
  color_key: string;
  note: string;
  client_updated_at: string;
  revision: number;
  deleted_at: string | null;
  created_at?: string;
  updated_at?: string;
};

export type PaginatedResponse<T> = {
  next: string | null;
  previous: string | null;
  results: T[];
};

export type SyncEntityType = "reading_position" | "bookmark" | "ayah_annotation" | "reminder";
export type SyncAction = "upsert" | "delete";

export type SyncEntity =
  | (ReadingPosition & { id: string; entity_type: "reading_position" })
  | (Bookmark & { entity_type: "bookmark" })
  | (AyahAnnotation & { entity_type: "ayah_annotation" })
  | (Reminder & { entity_type: "reminder" });

export type SyncOperation = {
  operation_id: string;
  entity_type: SyncEntityType;
  entity_id: string;
  action: SyncAction;
  base_revision: number;
  client_updated_at: string;
  payload: Record<string, unknown>;
};

export type SyncOperationResult = {
  operation_id: string;
  outcome: "accepted" | "conflict";
  replayed: boolean;
  conflict_reason?: string;
  entity: SyncEntity | null;
  cursor: number;
};

export type SyncPushResponse = {
  results: SyncOperationResult[];
  cursor: number;
};

export type SyncChange = {
  cursor: number;
  entity_type: SyncEntityType;
  entity_id: string;
  action: SyncAction;
  revision: number;
  entity: SyncEntity;
  server_updated_at: string;
};

export type SyncIncrementalResponse = {
  mode: "incremental";
  changes: SyncChange[];
  next_cursor: number;
  has_more: boolean;
};

export type SyncFullResyncResponse = {
  mode: "full_resync";
  entities: SyncEntity[];
  snapshot_cursor: number;
  next_page_token: string | null;
  has_more: boolean;
};

export type SyncPullResponse = SyncIncrementalResponse | SyncFullResyncResponse;

export type SyncRunResult = {
  pushed: number;
  conflicts: number;
  changes: number;
  full_resync: boolean;
  snapshot_entities: number;
  cursor: number;
  pending: number;
};

export type ReminderSchedule =
  | {
      kind: "prayer";
      prayer_event: "fajr" | "dhuhr" | "asr" | "maghrib" | "isha";
      prayer_offset_minutes: number;
    }
  | { kind: "local_time"; local_time: string }
  | { kind: "occasion"; occasion: ReminderOccasion };

/** Days IQRO reminds of on its own schedule (from that day's prayer times). */
export type ReminderOccasion = "friday_kahf" | "friday_last_hour" | "friday_salawat";

// The server sends "occasion" reminders only to a client that names the feature,
// because older apps would misread them.
const REMINDER_FEATURE_HEADERS = { "X-IQRO-Reminder-Features": "occasion" } as const;

export type ReminderTimezone =
  | { mode: "device_local" }
  | { mode: "fixed"; name: string };

export type Reminder = {
  id: string;
  reminder_type: "prayer" | "quran_reading" | "quran_review" | "occasion";
  schedule: ReminderSchedule | null;
  review_target: {
    start: { id: string; surah_number: number; ayah_number: number };
    end: { id: string; surah_number: number; ayah_number: number };
  } | null;
  weekdays_mask: number;
  timezone: ReminderTimezone;
  delivery_mode: "local";
  signal: "silent" | "vibration" | "sound";
  is_enabled: boolean;
  revision: number;
  client_updated_at: string;
  device_id: string | null;
  deleted_at: string | null;
  created_at: string;
  updated_at: string;
};

export type ReminderSnapshot = {
  mode: "full_snapshot";
  authoritative: boolean;
  generated_at: string;
  count: number;
  reminders: Reminder[];
};

export type WebPushStatus = {
  available: boolean;
  enabled: boolean;
  vapid_public_key: string;
  timezone_name: string | null;
  locale: SupportedLocale | null;
  prayer_location_configured: boolean;
  prayer_profile_configured: boolean;
  supported_reminder_types: Array<"prayer" | "quran_reading" | "quran_review" | "occasion">;
};

export type WebPushSubscriptionInput = {
  endpoint: string;
  keys: {
    p256dh: string;
    auth: string;
  };
  expiration_time: string | null;
  timezone_name: string;
  locale: SupportedLocale;
  prayer_location?: {
    latitude: number;
    longitude: number;
  };
};

export type FeedbackTicket = {
  public_id: string;
  category: string;
  status:
    | "new"
    | "triaged"
    | "in_progress"
    | "waiting_for_user"
    | "resolved"
    | "rejected"
    | "duplicate"
    | "closed";
  subject: string;
  priority: "normal" | "high" | "critical";
  locale: SupportedLocale;
  channel: DevicePlatform;
  sla_response_due_at: string | null;
  first_response_at: string | null;
  created_at: string;
  updated_at: string;
};

export type CourseRatingResult = { stars: number; comment: string; updated_at: string };

export type FeedbackMessage = {
  id: string;
  client_message_id: string;
  author_type: "reporter" | "operator" | "system";
  body: string;
  created_at: string;
};

export type FeedbackTicketDetail = FeedbackTicket & {
  client_request_id: string;
  contact_email: string | null;
  team: string;
  resolved_at: string | null;
  closed_at: string | null;
  reopened_at: string | null;
  reopen_count: number;
  context: {
    edition_code: string;
    content_version: string;
    surah_number: number | null;
    ayah_number: number | null;
    page_number: number | null;
    reciter_id: string;
    recitation_id: string;
    audio_track_id: string;
    playback_ms: number | null;
    course_slug?: string;
    lesson_slug?: string;
    slide_number?: number | null;
    ad_campaign_id: string;
    ad_creative_id: string;
    route: string;
    app_version: string;
    app_build: string;
    client_platform: string;
    os_version: string;
  };
  messages: FeedbackMessage[];
};

// ---------------------------------------------------------------------------
// UUIDv7 and Security Utilities
// ---------------------------------------------------------------------------
export function generateUuidV7(): string {
  const bytes = new Uint8Array(16);
  if (typeof crypto !== "undefined" && crypto.getRandomValues) {
    crypto.getRandomValues(bytes);
  } else {
    for (let i = 0; i < 16; i += 1) bytes[i] = Math.floor(Math.random() * 256);
  }

  const timestamp = Date.now();
  // 48-bit timestamp (ms) in big-endian
  bytes[0] = (timestamp / 0x10000000000) & 0xff;
  bytes[1] = (timestamp / 0x100000000) & 0xff;
  bytes[2] = (timestamp / 0x1000000) & 0xff;
  bytes[3] = (timestamp / 0x10000) & 0xff;
  bytes[4] = (timestamp / 0x100) & 0xff;
  bytes[5] = timestamp & 0xff;

  // Version 7 in top 4 bits of byte 6
  bytes[6] = 0x70 | (bytes[6] & 0x0f);
  // Variant 1 in top 2 bits of byte 8
  bytes[8] = 0x80 | (bytes[8] & 0x3f);

  const hex = Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join("");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20, 32)}`;
}

// ---------------------------------------------------------------------------
// Storage Keys
// ---------------------------------------------------------------------------
const STORAGE_IDENTITY = "quran_platform_identity_v1";
const STORAGE_SESSION = "quran_platform_session_v1";

const API_ERROR_MESSAGES: Record<string, MessageKey> = {
  email_challenge_invalid: "error.emailInvalid",
  email_challenge_expired: "error.emailExpired",
  email_delivery_failed: "error.emailDelivery",
  google_token_invalid: "error.googleFailed",
  google_email_unverified: "error.googleEmailUnverified",
  google_sign_in_disabled: "error.googleUnavailable",
  google_sign_in_unavailable: "error.googleUnavailable",
  auth_rate_limited: "error.rateLimited",
  installation_identity_missing: "error.installationMissing",
  account_link_unavailable: "error.linkUnavailable",
  identity_already_linked: "error.identityLinked",
  account_reauthentication_required: "error.reauthRequired",
  account_lifecycle_unavailable: "error.lifecycleUnavailable",
  current_device_revoke_conflict: "error.currentDevice",
  device_not_found: "error.deviceNotFound",
  sync_cursor_expired: "error.cursorExpired",
  reading_goal_revision_conflict: "reading.goalConflict",
  reading_session_revision_conflict: "reading.sessionConflict",
  reading_session_conflict: "reading.sessionConflict",
  reading_rate_limited: "error.rateLimited",
};

export class ApiError extends Error {
  public readonly status: number;
  public readonly code: string | null;
  public readonly payload: unknown;

  constructor(message: string, status: number, payload: unknown) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.payload = payload;
    this.code =
      payload && typeof payload === "object" && typeof (payload as { code?: unknown }).code === "string"
        ? String((payload as { code: string }).code)
        : null;
  }
}

export class OfflineMutationQueuedError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "OfflineMutationQueuedError";
  }
}

export function loadLegacyStoredIdentity(): InstallIdentity | null {
  if (typeof window === "undefined") return null;
  try {
    const raw = localStorage.getItem(STORAGE_IDENTITY);
    if (raw) {
      const parsed = JSON.parse(raw) as InstallIdentity;
      if (parsed.installation_id && parsed.installation_credential?.length >= 43) {
        return parsed;
      }
    }
  } catch {
    // Ignore storage parse errors
  }
  return null;
}

export function clearLegacyStoredAuth(): void {
  if (typeof window === "undefined") return;
  try {
    localStorage.removeItem(STORAGE_SESSION);
    localStorage.removeItem(STORAGE_IDENTITY);
  } catch {
    // Ignore storage errors
  }
}

// ---------------------------------------------------------------------------
// Core API Client Class
// ---------------------------------------------------------------------------
export class ApiClient {
  private base: string;
  private session: GuestBootstrapResponse | null = null;
  private refreshingPromise: Promise<string | null> | null = null;
  private locale: SupportedLocale = "ru";
  // The current locale's strings, handed over by I18nProvider once they load.
  private messages: Messages | null = null;

  constructor() {
    this.base = "";
  }

  public setBase(url: string) {
    this.base = url.replace(/\/$/, "");
  }

  public getBase(): string {
    return this.base;
  }

  public setLocale(locale: SupportedLocale): void {
    this.locale = locale;
  }

  public getLocale(): SupportedLocale {
    return this.locale;
  }

  public setMessages(messages: Messages): void {
    this.messages = messages;
  }

  private message(key: MessageKey): string {
    return this.messages?.[key] ?? key;
  }

  public setSession(session: GuestBootstrapResponse | null) {
    this.session = session;
  }

  public getSession(): GuestBootstrapResponse | null {
    return this.session;
  }

  private queueMutationAfterNetworkFailure(error: unknown, operation: SyncOperation): never {
    if (error instanceof ApiError) throw error;
    const userId = this.session?.user.id;
    if (!userId) throw error;
    enqueueSyncOperation(userId, operation);
    throw new OfflineMutationQueuedError(this.message("error.offlineQueued"));
  }

  private clearQueuedEntity(entityType: SyncEntityType, entityId: string): void {
    const userId = this.session?.user.id;
    if (userId) discardEntityOperation(userId, entityType, entityId);
  }

  public normalizeError(err: unknown): string {
    if (typeof err === "string") return err;
    if (err instanceof Error) return err.message;
    if (err && typeof err === "object") {
      const obj = err as Record<string, unknown>;
      if (typeof obj.detail === "string") return obj.detail;
      if (typeof obj.message === "string") return obj.message;
      if (Array.isArray(obj.non_field_errors)) return obj.non_field_errors.join(", ");
      const firstVal = Object.values(obj)[0];
      if (Array.isArray(firstVal)) return firstVal.join(", ");
      if (typeof firstVal === "string") return firstVal;
    }
    return this.message("error.unknown");
  }

  public async request<T>(path: string, options: RequestInit = {}): Promise<T> {
    const url = path.startsWith("http") ? path : `${this.base}${path.startsWith("/") ? "" : "/"}${path}`;
    const headers = new Headers();
    headers.set("Content-Type", "application/json");
    headers.set("X-Request-ID", generateUuidV7());

    if (options.headers) {
      new Headers(options.headers).forEach((value, key) => {
        headers.set(key, value);
      });
    }

    if (this.session?.access_token) {
      headers.set("Authorization", `Bearer ${this.session.access_token}`);
    }

    const method = (options.method || "GET").toUpperCase();
    const fetchOptions: RequestInit = {
      ...options,
      headers,
      ...(method === "GET" ? { cache: options.cache || "no-cache" } : {}),
    };
    let activeFetchOptions = fetchOptions;
    let response = await fetch(url, activeFetchOptions);

    if (method === "GET" && response.status === 304) {
      activeFetchOptions = { ...fetchOptions, cache: "no-store" };
      response = await fetch(url, activeFetchOptions);
    }

    // Refresh is handled by the same-origin BFF; the refresh credential is HttpOnly.
    if (response.status === 401 && this.session?.access_token && !path.includes("/auth/")) {
      const newToken = await this.performTokenRefresh();
      if (newToken) {
        headers.set("Authorization", `Bearer ${newToken}`);
        response = await fetch(url, activeFetchOptions);
      }
    }

    return this.parseResponse<T>(response);
  }

  private async parseResponse<T>(response: Response): Promise<T> {
    if (response.status === 204) {
      return {} as T;
    }

    const text = await response.text();
    let payload: unknown = null;
    if (text) {
      try {
        payload = JSON.parse(text);
      } catch {
        payload = text;
      }
    }

    if (!response.ok) {
      let message = `HTTP ${response.status}`;
      if (payload && typeof payload === "object") {
        const p = payload as Record<string, unknown>;
        const localizedMessage =
          typeof p.code === "string" ? API_ERROR_MESSAGES[p.code] : undefined;
        if (localizedMessage) message = this.message(localizedMessage);
        else if (p.detail) message = String(p.detail);
        else if (p.non_field_errors && Array.isArray(p.non_field_errors)) {
          message = p.non_field_errors.join(", ");
        } else {
          const firstKey = Object.keys(p)[0];
          if (firstKey) {
            const val = p[firstKey];
            message = `${firstKey}: ${Array.isArray(val) ? val.join(", ") : String(val)}`;
          }
        }
      }
      throw new ApiError(message, response.status, payload);
    }

    return payload as T;
  }

  private async webAuthRequest<T>(path: string, options: RequestInit = {}): Promise<T> {
    const headers = new Headers(options.headers);
    headers.set("Content-Type", "application/json");
    headers.set("X-Request-ID", generateUuidV7());
    if (this.session?.access_token) {
      headers.set("Authorization", `Bearer ${this.session.access_token}`);
    }
    const response = await fetch(`/api/web-auth${path}`, {
      ...options,
      headers,
      cache: "no-store",
    });
    return this.parseResponse<T>(response);
  }

  private async performTokenRefresh(): Promise<string | null> {
    if (this.refreshingPromise) {
      return this.refreshingPromise;
    }
    this.refreshingPromise = (async () => {
      try {
        const session = await this.webAuthRequest<Partial<GuestBootstrapResponse>>("/refresh", {
          method: "POST",
        });
        // 204: no session cookie to restore.
        if (!session.access_token) {
          this.setSession(null);
          return null;
        }
        this.setSession(session as GuestBootstrapResponse);
        return session.access_token;
      } catch {
        this.setSession(null);
        return null;
      } finally {
        this.refreshingPromise = null;
      }
    })();
    return this.refreshingPromise;
  }

  // -------------------------------------------------------------------------
  // Health
  // -------------------------------------------------------------------------
  public async getHealthLive(): Promise<{ status: string }> {
    return this.request<{ status: string }>("/api/v1/health/live");
  }

  public async getHealthReady(): Promise<{ status: string; checks?: Record<string, unknown> }> {
    return this.request<{ status: string; checks?: Record<string, unknown> }>("/api/v1/health/ready");
  }

  // -------------------------------------------------------------------------
  // Auth
  // -------------------------------------------------------------------------
  public async restoreSession(): Promise<GuestBootstrapResponse | null> {
    const token = await this.performTokenRefresh();
    return token ? this.session : null;
  }

  public async adoptLegacyInstallation(identity: InstallIdentity): Promise<void> {
    await this.webAuthRequest<void>("/installation", {
      method: "POST",
      body: JSON.stringify(identity),
    });
  }

  public async bootstrapGuest(locale: SupportedLocale = this.locale): Promise<GuestBootstrapResponse> {
    const payload: GuestBootstrapRequest = {
      locale,
      app_version: "1.0.0",
    };
    const response = await this.webAuthRequest<GuestBootstrapResponse>("/guest", {
      method: "POST",
      body: JSON.stringify(payload),
    });
    this.setSession(response);
    return response;
  }

  public async logout(): Promise<void> {
    try {
      await this.webAuthRequest<void>("/logout", { method: "POST" });
    } finally {
      this.setSession(null);
    }
  }

  public async logoutAll(): Promise<void> {
    await this.webAuthRequest<void>("/logout-all", { method: "POST" });
    this.setSession(null);
  }

  public async getDevices(): Promise<DeviceInventory[]> {
    return this.request<DeviceInventory[]>("/api/v1/me/devices");
  }

  public async updateSessionLocale(locale: SupportedLocale): Promise<GuestBootstrapResponse | null> {
    this.locale = locale;
    const current = this.session;
    if (!current) return null;
    const summary = await this.request<CurrentSessionSummary>("/api/v1/me", {
      method: "PATCH",
      body: JSON.stringify({ locale }),
    });
    const next = { ...current, ...summary };
    this.setSession(next);
    return next;
  }

  public async revokeDevice(deviceId: string): Promise<void> {
    await this.request<void>(`/api/v1/me/devices/${deviceId}`, { method: "DELETE" });
  }

  public async requestAccountDeletion(challengeId: string): Promise<GuestBootstrapResponse> {
    const current = this.session;
    if (!current) throw new Error(this.message("error.sessionMissing"));
    const summary = await this.request<CurrentSessionSummary>("/api/v1/me/deletion-request", {
      method: "POST",
      body: JSON.stringify({ reauth_challenge_id: challengeId }),
    });
    const next = { ...current, ...summary };
    this.setSession(next);
    return next;
  }

  public async cancelAccountDeletion(challengeId: string): Promise<GuestBootstrapResponse> {
    const current = this.session;
    if (!current) throw new Error(this.message("error.sessionMissing"));
    const summary = await this.request<CurrentSessionSummary>("/api/v1/me/deletion-cancel", {
      method: "POST",
      body: JSON.stringify({ reauth_challenge_id: challengeId }),
    });
    const next = { ...current, ...summary };
    this.setSession(next);
    return next;
  }

  public async startEmailChallenge(email: string): Promise<EmailChallenge> {
    return this.webAuthRequest<EmailChallenge>("/email/start", {
      method: "POST",
      // The code email is written in the language of the page that asked for it.
      body: JSON.stringify({ email, locale: this.locale }),
    });
  }

  public async verifyEmailChallenge(input: {
    challenge_id: string;
    code: string;
    idempotency_key: string;
  }): Promise<EmailVerificationResponse> {
    const session = await this.webAuthRequest<EmailVerificationResponse>("/email/verify", {
      method: "POST",
      body: JSON.stringify(input),
    });
    this.setSession(session);
    return session;
  }

  public async getGoogleSignInConfig(): Promise<GoogleSignInConfig> {
    return this.request<GoogleSignInConfig>("/api/v1/auth/google/config");
  }

  public async signInWithGoogle(idToken: string): Promise<EmailVerificationResponse> {
    const session = await this.webAuthRequest<EmailVerificationResponse>("/google", {
      method: "POST",
      body: JSON.stringify({ id_token: idToken }),
    });
    this.setSession(session);
    return session;
  }

  // -------------------------------------------------------------------------
  // Quran Catalog
  // -------------------------------------------------------------------------
  public async getEditions(): Promise<QuranEdition[]> {
    return this.request<QuranEdition[]>("/api/v1/quran/editions");
  }

  public async getEdition(edition: string): Promise<QuranEdition> {
    return this.request<QuranEdition>(`/api/v1/quran/editions/${edition}`);
  }

  public async getSurahs(edition: string): Promise<Surah[]> {
    return this.request<Surah[]>(`/api/v1/quran/editions/${edition}/surahs`);
  }

  public async getSurah(edition: string, surahNumber: number): Promise<Surah> {
    return this.request<Surah>(`/api/v1/quran/editions/${edition}/surahs/${surahNumber}`);
  }

  public async getAyahs(edition: string, surahNumber: number): Promise<Ayah[]> {
    return this.request<Ayah[]>(`/api/v1/quran/editions/${edition}/surahs/${surahNumber}/ayahs`);
  }

  public async getAyah(edition: string, surahNumber: number, ayahNumber: number): Promise<Ayah> {
    return this.request<Ayah>(`/api/v1/quran/editions/${edition}/ayahs/${surahNumber}/${ayahNumber}`);
  }

  public async getTranslations(language?: string): Promise<QuranTranslationEdition[]> {
    const query = language ? `?language=${encodeURIComponent(language)}` : "";
    return this.request<QuranTranslationEdition[]>(`/api/v1/quran/translations${query}`);
  }

  public async getSurahTranslation(
    translationId: number,
    surahNumber: number,
  ): Promise<AyahTranslation[]> {
    return this.request<AyahTranslation[]>(
      `/api/v1/quran/translations/${translationId}/surahs/${surahNumber}`,
    );
  }

  public async getTafsirs(language?: string): Promise<QuranTafsirEdition[]> {
    const query = language ? `?language=${encodeURIComponent(language)}` : "";
    return this.request<QuranTafsirEdition[]>(`/api/v1/quran/tafsirs${query}`);
  }

  public async getSurahTafsir(
    tafsirId: number,
    surahNumber: number,
  ): Promise<AyahTafsir[]> {
    return this.request<AyahTafsir[]>(
      `/api/v1/quran/tafsirs/${tafsirId}/surahs/${surahNumber}`,
    );
  }

  public async getDuaCollections(language: SupportedLocale): Promise<DuaCollection[]> {
    return this.request<DuaCollection[]>(
      `/api/v1/dua/collections?language=${encodeURIComponent(language)}`,
    );
  }

  public async getDuaCategories(language: SupportedLocale): Promise<DuaCategory[]> {
    return this.request<DuaCategory[]>(
      `/api/v1/dua/categories?language=${encodeURIComponent(language)}`,
    );
  }

  public async resolveDuaEntry(
    collection: string,
    sourceNumber: number,
    language: SupportedLocale,
  ): Promise<DuaEntry> {
    const query = new URLSearchParams({
      collection,
      source_number: String(sourceNumber),
      language,
    });
    return this.request<DuaEntry>(`/api/v1/dua/entries/resolve?${query}`);
  }

  public async getDuaEntries(params: {
    language: SupportedLocale;
    category?: string;
    q?: string;
    cursor?: string;
    page_size?: number;
  }): Promise<PaginatedResponse<DuaEntry>> {
    const query = new URLSearchParams({ language: params.language });
    if (params.category) query.set("category", params.category);
    if (params.q) query.set("q", params.q);
    if (params.cursor) query.set("cursor", params.cursor);
    if (params.page_size) query.set("page_size", String(params.page_size));
    return this.request<PaginatedResponse<DuaEntry>>(`/api/v1/dua/entries?${query}`);
  }

  /** Ayahs that hold the words: Arabic letters search the text, anything else the translation. */
  public async searchQuran(edition: string, params: {
    q: string;
    language: SupportedLocale;
    translation?: number | null;
    page?: number;
  }): Promise<QuranSearchResponse> {
    const query = new URLSearchParams({ q: params.q, language: params.language });
    if (params.translation) query.set("translation", String(params.translation));
    if (params.page && params.page > 1) query.set("page", String(params.page));
    return this.request<QuranSearchResponse>(
      `/api/v1/quran/editions/${encodeURIComponent(edition)}/search?${query}`,
    );
  }

  public async getDuaEntry(id: string, language: SupportedLocale): Promise<DuaEntry> {
    return this.request<DuaEntry>(
      `/api/v1/dua/entries/${encodeURIComponent(id)}?language=${encodeURIComponent(language)}`,
    );
  }

  public async getDuaFavorites(
    language?: SupportedLocale,
    includeEntry = false,
  ): Promise<{ results: DuaFavorite[] }> {
    const query = new URLSearchParams();
    if (language) query.set("language", language);
    if (includeEntry) query.set("include", "entry");
    const suffix = query.size ? `?${query.toString()}` : "";
    return this.request<{ results: DuaFavorite[] }>(`/api/v1/me/dua-favorites${suffix}`, {
      cache: "no-store",
    });
  }

  public async setDuaFavorite(
    collection: string,
    sourceNumber: number,
    isFavorite: boolean,
  ): Promise<DuaFavorite> {
    return this.request<DuaFavorite>(
      `/api/v1/me/dua-favorites/${encodeURIComponent(collection)}/${sourceNumber}`,
      {
        method: "PUT",
        body: JSON.stringify({ is_favorite: isFavorite }),
      },
    );
  }

  public async getQuranReaderPreference(
    locale: SupportedLocale,
  ): Promise<QuranReaderPreference> {
    return this.request<QuranReaderPreference>(
      `/api/v1/me/quran-reader-preferences/${locale}`,
    );
  }

  public async putQuranReaderPreference(
    locale: SupportedLocale,
    data: {
      base_revision: number;
      translation_enabled: boolean;
      translation_source_id: number | null;
      tafsir_enabled: boolean;
      tafsir_source_id: number | null;
      client_updated_at: string;
    },
  ): Promise<QuranReaderPreference> {
    return this.request<QuranReaderPreference>(
      `/api/v1/me/quran-reader-preferences/${locale}`,
      { method: "PUT", body: JSON.stringify(data) },
    );
  }

  public async getQuranFoundationMushafs(): Promise<QuranFoundationMushaf[]> {
    return this.request<QuranFoundationMushaf[]>("/api/v1/quran/foundation/mushafs");
  }

  public async getQuranFoundationMushafIndex(mushafId: number): Promise<{
    mushaf_id: number; pages_count: number; source_checksum_sha256: string;
    verse_pages: Record<string, number[]>;
  }> {
    return this.request(`/api/v1/quran/foundation/mushafs/${mushafId}/page-index`);
  }

  public async getQuranFoundationMushafPage(
    mushafId: number,
    pageNumber: number,
  ): Promise<QuranFoundationMushafPage> {
    return this.request<QuranFoundationMushafPage>(
      `/api/v1/quran/foundation/mushafs/${mushafId}/pages/${pageNumber}`,
    );
  }

  public async getTajweedRules(): Promise<TajweedReference> {
    return this.request<TajweedReference>("/api/v1/quran/tajweed/rules");
  }

  public async getTajweedPage(pageNumber: number): Promise<TajweedPage> {
    return this.request<TajweedPage>(`/api/v1/quran/tajweed/pages/${pageNumber}`);
  }

  public async getTajweedLessonExamples(
    course: string,
    lesson: string,
    offset: number,
    limit: number,
  ): Promise<unknown> {
    return this.request<unknown>(
      `/api/v1/tajweed/courses/${encodeURIComponent(course)}/lessons/${encodeURIComponent(lesson)}`
        + `/examples?offset=${offset}&limit=${limit}`,
    );
  }

  public async getTajweedPractice(
    course: string,
    query: { lessons: string[]; count: number; seed: number; review: string[] },
  ): Promise<unknown> {
    const params = new URLSearchParams({
      lessons: query.lessons.join(","),
      count: String(query.count),
      seed: String(query.seed),
    });
    if (query.review.length) params.set("review", query.review.join(","));
    return this.request<unknown>(`/api/v1/tajweed/courses/${encodeURIComponent(course)}/practice?${params}`);
  }

  public async getTajweedPracticeState(course: string): Promise<unknown> {
    return this.request<unknown>(`/api/v1/me/tajweed/practice/${encodeURIComponent(course)}`, { cache: "no-store" });
  }

  /** Stores a finished practice session once; the answer is the practice state after it. */
  public async saveTajweedPracticeSession(session: object): Promise<unknown> {
    return this.request<unknown>("/api/v1/me/tajweed/practice-sessions", {
      method: "POST",
      body: JSON.stringify(session),
      cache: "no-store",
    });
  }

  /** Merges the local lesson progress with the account's; the answer is the merged progress. */
  public async mergeTajweedProgress(course: string, progress: { lessons: object }): Promise<unknown> {
    return this.request<unknown>(`/api/v1/me/tajweed/progress/${encodeURIComponent(course)}`, {
      method: "PUT",
      body: JSON.stringify({ lessons: progress.lessons }),
      cache: "no-store",
    });
  }

  /** The same for the prayer course (`salah`), a thematic course (`courses`) and the Names (`names`); an account only. */
  public async mergeCourseProgress(
    kind: "salah" | "courses" | "names",
    course: string,
    progress: { lessons: object },
  ): Promise<unknown> {
    return this.request<unknown>(`/api/v1/me/courses/progress/${kind}/${encodeURIComponent(course)}`, {
      method: "PUT",
      body: JSON.stringify({ lessons: progress.lessons }),
      cache: "no-store",
    });
  }

  public async getJuzList(edition: string): Promise<Juz[]> {
    return this.request<Juz[]>(`/api/v1/quran/editions/${edition}/juz`);
  }

  public async getHizbList(edition: string): Promise<Hizb[]> {
    return this.request<Hizb[]>(`/api/v1/quran/editions/${edition}/hizb`);
  }

  public async getRubElHizbList(edition: string): Promise<RubElHizb[]> {
    return this.request<RubElHizb[]>(`/api/v1/quran/editions/${edition}/rub-el-hizb`);
  }

  // -------------------------------------------------------------------------
  // Audio Catalog & Playback
  // -------------------------------------------------------------------------
  public async getReciters(cursor?: string, pageSize?: number): Promise<PaginatedResponse<Reciter>> {
    const params = new URLSearchParams();
    if (cursor) params.set("cursor", cursor);
    if (pageSize) params.set("page_size", String(pageSize));
    const qs = params.toString() ? `?${params.toString()}` : "";
    return this.request<PaginatedResponse<Reciter>>(`/api/v1/reciters${qs}`);
  }

  public async getReciter(reciterId: string): Promise<Reciter> {
    return this.request<Reciter>(`/api/v1/reciters/${reciterId}`);
  }

  public async getAllReciters(): Promise<Reciter[]> {
    return collectCursorPages((cursor) => this.getReciters(cursor, AUDIO_CATALOG_PAGE_SIZE));
  }

  public async getRecitations(params: { reciter_id?: string; quran_edition?: string; style?: string; cursor?: string; page_size?: number } = {}): Promise<PaginatedResponse<Recitation>> {
    const query = new URLSearchParams();
    if (params.reciter_id) query.set("reciter_id", params.reciter_id);
    if (params.quran_edition) query.set("quran_edition", params.quran_edition);
    if (params.style) query.set("style", params.style);
    if (params.cursor) query.set("cursor", params.cursor);
    if (params.page_size) query.set("page_size", String(params.page_size));
    const qs = query.toString() ? `?${query.toString()}` : "";
    return this.request<PaginatedResponse<Recitation>>(`/api/v1/recitations${qs}`);
  }

  public async getAllRecitations(
    params: { reciter_id?: string; quran_edition?: string; style?: string } = {},
  ): Promise<Recitation[]> {
    return collectCursorPages((cursor) =>
      this.getRecitations({ ...params, cursor, page_size: AUDIO_CATALOG_PAGE_SIZE }),
    );
  }

  public async getTracks(recitationId: string, params: { scope?: string; cursor?: string; page_size?: number } = {}): Promise<PaginatedResponse<AudioTrack>> {
    const query = new URLSearchParams();
    if (params.scope) query.set("scope", params.scope);
    if (params.cursor) query.set("cursor", params.cursor);
    if (params.page_size) query.set("page_size", String(params.page_size));
    const qs = query.toString() ? `?${query.toString()}` : "";
    return this.request<PaginatedResponse<AudioTrack>>(`/api/v1/recitations/${recitationId}/tracks${qs}`);
  }

  public async getSurahPlayback(recitationId: string, surahNumber: number): Promise<SurahPlayback> {
    return this.request<SurahPlayback>(`/api/v1/recitations/${recitationId}/surahs/${surahNumber}`);
  }

  public async getAyahPlayback(recitationId: string, surahNumber: number, ayahNumber: number): Promise<{ track: AudioTrack; segment: AyahAudioSegment }> {
    return this.request<{ track: AudioTrack; segment: AyahAudioSegment }>(`/api/v1/recitations/${recitationId}/ayahs/${surahNumber}/${ayahNumber}`);
  }

  // -------------------------------------------------------------------------
  // Prayer Times
  // -------------------------------------------------------------------------
  public async getPrayerMethods(): Promise<PrayerMethodsResponse> {
    return this.request<PrayerMethodsResponse>("/api/v1/prayer/methods");
  }

  /** Cities whose name starts with the query, largest first (our GeoNames copy). */
  public async searchPrayerCities(query: string, locale: string): Promise<PrayerCity[]> {
    const params = new URLSearchParams({ q: query, locale });
    const response = await this.request<{ results: PrayerCity[] }>(`/api/v1/prayer/cities?${params.toString()}`);
    return response.results;
  }

  public async calculatePrayer(payload: PrayerCalculationRequest): Promise<PrayerCalculationResponse> {
    return this.request<PrayerCalculationResponse>("/api/v1/prayer/calculate", {
      method: "POST",
      body: JSON.stringify(payload),
    });
  }

  public async getPrayerProfile(): Promise<PrayerProfile> {
    return this.request<PrayerProfile>("/api/v1/me/prayer-profile");
  }

  public async savePrayerProfile(data: {
    base_revision: number;
    method_config_id: string;
    method_checksum_sha256: string;
    asr_method: "standard" | "hanafi";
    high_latitude_rule: PrayerProfile["high_latitude_rule"];
    polar_resolution: PrayerProfile["polar_resolution"];
    adjustments: PrayerAdjustments;
    timezone_mode: PrayerProfile["timezone_mode"];
    fixed_timezone?: string;
  }): Promise<PrayerProfile> {
    return this.request<PrayerProfile>("/api/v1/me/prayer-profile", {
      method: "PUT",
      body: JSON.stringify({ ...data, client_updated_at: new Date().toISOString() }),
    });
  }

  // -------------------------------------------------------------------------
  // Reading Habit, Position, Bookmarks & Sync
  // -------------------------------------------------------------------------
  public async getReadingToday(timezoneName?: string): Promise<ReadingToday> {
    const params = new URLSearchParams();
    if (timezoneName) params.set("timezone_name", timezoneName);
    const query = params.size ? `?${params.toString()}` : "";
    return this.request<ReadingToday>(`/api/v1/me/today${query}`, { cache: "no-store" });
  }

  public async setReadingGoal(data: {
    metric: ReadingGoalMetric;
    target_amount: number | string;
    timezone_name: string;
    base_revision: number;
  }): Promise<ReadingGoal> {
    return this.request<ReadingGoal>("/api/v1/me/reading-goal", {
      method: "PUT",
      body: JSON.stringify({
        ...data,
        client_updated_at: new Date().toISOString(),
      }),
    });
  }

  public async getPrayerReadingDay(timezoneName?: string): Promise<PrayerReadingDay> {
    const params = new URLSearchParams();
    if (timezoneName) params.set("timezone_name", timezoneName);
    const query = params.size ? `?${params.toString()}` : "";
    return this.request<PrayerReadingDay>(`/api/v1/me/prayer-reading-plan${query}`, {
      cache: "no-store",
    });
  }

  public async setPrayerReadingPlan(data: {
    pages_per_prayer: number;
    notifications_enabled: boolean;
    timezone_name: string;
    base_revision: number;
  }): Promise<PrayerReadingPlan> {
    return this.request<PrayerReadingPlan>("/api/v1/me/prayer-reading-plan", {
      method: "PUT",
      body: JSON.stringify({ ...data, client_updated_at: new Date().toISOString() }),
    });
  }

  public async createPrayerReadingCheckIn(data: {
    prayer: PrayerReadingPrayer;
    local_date: string;
    timezone_name: string;
    pages?: number;
    metric?: ReadingGoalMetric;
    amount?: number;
  }): Promise<PrayerReadingCheckIn> {
    return this.request<PrayerReadingCheckIn>("/api/v1/me/prayer-reading-check-ins", {
      method: "POST",
      body: JSON.stringify({
        id: generateUuidV7(),
        session_id: generateUuidV7(),
        ...data,
        client_updated_at: new Date().toISOString(),
      }),
    });
  }

  public async updatePrayerReadingCheckIn(
    checkInId: string,
    data: { pages?: number; metric?: ReadingGoalMetric; amount?: number; base_revision: number },
  ): Promise<PrayerReadingCheckIn> {
    return this.request<PrayerReadingCheckIn>(
      `/api/v1/me/prayer-reading-check-ins/${encodeURIComponent(checkInId)}`,
      {
        method: "PATCH",
        body: JSON.stringify({ ...data, client_updated_at: new Date().toISOString() }),
      },
    );
  }

  public async deletePrayerReadingCheckIn(
    checkInId: string,
    baseRevision: number,
  ): Promise<void> {
    const params = new URLSearchParams({
      base_revision: String(baseRevision),
      client_updated_at: new Date().toISOString(),
    });
    await this.request<void>(
      `/api/v1/me/prayer-reading-check-ins/${encodeURIComponent(checkInId)}?${params.toString()}`,
      { method: "DELETE" },
    );
  }

  public async createManualReadingSession(data: {
    metric: ReadingGoalMetric;
    amount: number | string;
    timezone_name: string;
    local_date: string;
  }): Promise<ReadingSession> {
    const now = new Date().toISOString();
    return this.request<ReadingSession>("/api/v1/me/reading-sessions/manual", {
      method: "POST",
      body: JSON.stringify({
        id: generateUuidV7(),
        ...data,
        client_updated_at: now,
      }),
    });
  }

  public async createAutomaticReadingSession(data: {
    id: string;
    timezone_name: string;
    started_at: string;
    ended_at: string;
    active_seconds: number;
    credited_pages?: number;
    credited_ayahs?: number;
    client_updated_at: string;
  }): Promise<ReadingSession> {
    return this.request<ReadingSession>("/api/v1/me/reading-sessions/automatic", {
      method: "POST",
      body: JSON.stringify({
        credited_pages: 0,
        credited_ayahs: 0,
        ...data,
      }),
    });
  }

  public async getReadingPlanner(
    timezoneName: string,
    days = 30,
  ): Promise<ReadingPlanner> {
    const params = new URLSearchParams({
      timezone_name: timezoneName,
      days: String(days),
    });
    return this.request<ReadingPlanner>(`/api/v1/me/reading-planner?${params.toString()}`);
  }

  public async getMemorizationDashboard(
    timezoneName: string,
    recentDays = 14,
  ): Promise<MemorizationDashboard> {
    const params = new URLSearchParams({
      timezone_name: timezoneName,
      recent_days: String(recentDays),
    });
    return this.request<MemorizationDashboard>(
      `/api/v1/me/memorization?${params.toString()}`,
      { cache: "no-store" },
    );
  }

  public async saveMemorizationPlan(data: {
    start_ayah_id: string;
    end_ayah_id: string;
    recitation_id: string | null;
    daily_repetitions: number;
    pause_seconds: number;
    timezone_name: string;
    base_revision: number;
  }): Promise<MemorizationPlan> {
    return this.request<MemorizationPlan>("/api/v1/me/memorization", {
      method: "PUT",
      body: JSON.stringify({ ...data, client_updated_at: new Date().toISOString() }),
    });
  }

  public async createMemorizationSession(data: {
    id?: string;
    plan_id: string;
    completed_repetitions: number;
    assessment: MemorizationAssessment;
    duration_seconds: number;
    timezone_name: string;
    local_date: string;
  }): Promise<MemorizationSession> {
    return this.request<MemorizationSession>("/api/v1/me/memorization-sessions", {
      method: "POST",
      body: JSON.stringify({
        ...data,
        id: data.id || generateUuidV7(),
        client_updated_at: new Date().toISOString(),
      }),
    });
  }

  public async previewMemorizationSelection(
    selection: MemorizationSelection,
  ): Promise<MemorizationSelectionPreview> {
    const params = new URLSearchParams(
      Object.entries(selection).map(([key, value]) => [key, String(value)]),
    );
    return this.request<MemorizationSelectionPreview>(
      `/api/v1/me/memorization-items/preview?${params.toString()}`,
      { cache: "no-store" },
    );
  }

  public async addMemorizationSelection(data: MemorizationSelection & {
    mode: "queue" | "now" | "extend";
    timezone_name: string;
    base_revision: number;
    recitation_id?: string | null;
  }): Promise<MemorizationItemMutation> {
    return this.request<MemorizationItemMutation>("/api/v1/me/memorization-items", {
      method: "POST",
      body: JSON.stringify({
        ...data,
        source: "mushaf",
        client_updated_at: new Date().toISOString(),
      }),
    });
  }

  public async updateMemorizationItem(
    itemId: string,
    data: { status: "active" | "memorized"; base_revision: number },
  ): Promise<MemorizationItemMutation> {
    return this.request<MemorizationItemMutation>(
      `/api/v1/me/memorization-items/${encodeURIComponent(itemId)}`,
      {
        method: "PATCH",
        body: JSON.stringify({ ...data, client_updated_at: new Date().toISOString() }),
      },
    );
  }

  public async removeMemorizationItem(
    itemId: string,
    baseRevision: number,
  ): Promise<MemorizationItemMutation> {
    const params = new URLSearchParams({ base_revision: String(baseRevision) });
    return this.request<MemorizationItemMutation>(
      `/api/v1/me/memorization-items/${encodeURIComponent(itemId)}?${params.toString()}`,
      { method: "DELETE" },
    );
  }

  public async resetTodayMemorizationProgress(timezoneName: string): Promise<void> {
    const params = new URLSearchParams({ timezone_name: timezoneName });
    await this.request<void>(
      `/api/v1/me/memorization-sessions?${params.toString()}`,
      { method: "DELETE" },
    );
  }

  public async getReadingSessions(
    limit = 100,
    source?: ReadingSession["source"],
  ): Promise<{ results: ReadingSession[] }> {
    const params = new URLSearchParams({ limit: String(limit) });
    if (source) params.set("source", source);
    return this.request<{ results: ReadingSession[] }>(
      `/api/v1/me/reading-sessions?${params.toString()}`,
    );
  }

  public async updateManualReadingSession(
    sessionId: string,
    data: {
      metric: ReadingGoalMetric;
      amount: number | string;
      timezone_name: string;
      local_date: string;
      base_revision: number;
    },
  ): Promise<ReadingSession> {
    return this.request<ReadingSession>(
      `/api/v1/me/reading-sessions/${encodeURIComponent(sessionId)}`,
      {
        method: "PATCH",
        body: JSON.stringify({ ...data, client_updated_at: new Date().toISOString() }),
      },
    );
  }

  public async deleteManualReadingSession(
    sessionId: string,
    baseRevision: number,
  ): Promise<ReadingSession> {
    const params = new URLSearchParams({
      base_revision: String(baseRevision),
      client_updated_at: new Date().toISOString(),
    });
    return this.request<ReadingSession>(
      `/api/v1/me/reading-sessions/${encodeURIComponent(sessionId)}?${params.toString()}`,
      { method: "DELETE" },
    );
  }

  public async getReadingPosition(edition: string): Promise<ReadingPosition> {
    const position = await this.request<ReadingPosition>(`/api/v1/me/reading-position/${edition}`);
    const userId = this.session?.user.id;
    if (userId && position.id) rememberReadingPositionId(userId, edition, position.id);
    return position;
  }

  public async saveReadingPosition(
    edition: string,
    data: {
      page_number: number;
      surah_number?: number;
      ayah_number?: number;
      intra_page_anchor?: { line_number?: number; x_ratio?: number; y_ratio?: number };
      progress_percent?: number | string;
      base_revision: number;
    },
  ): Promise<ReadingPosition> {
    const now = new Date().toISOString();
    const progressVal =
      typeof data.progress_percent === "number"
        ? data.progress_percent.toFixed(2)
        : data.progress_percent || "0.00";

    const body: Record<string, unknown> = {
      edition_code: edition,
      page_number: data.page_number,
      progress_percent: progressVal,
      last_read_at: now,
      client_updated_at: now,
      base_revision: data.base_revision,
    };

    if (data.surah_number && data.ayah_number) {
      body.surah_number = data.surah_number;
      body.ayah_number = data.ayah_number;
    }

    if (data.intra_page_anchor) {
      body.intra_page_anchor = data.intra_page_anchor;
    }

    const userId = this.session?.user.id;
    let entityId = userId ? getReadingPositionId(userId, edition) : null;
    let baseRevision = data.base_revision;
    if (!entityId) {
      try {
        const current = await this.getReadingPosition(edition);
        entityId = current.id || null;
        baseRevision = current.revision;
        body.base_revision = current.revision;
      } catch (error) {
        if (error instanceof ApiError && error.status !== 404) throw error;
      }
    }
    entityId ||= generateUuidV7();
    const operation: SyncOperation = {
      operation_id: generateUuidV7(),
      entity_type: "reading_position",
      entity_id: entityId,
      action: "upsert",
      base_revision: baseRevision,
      client_updated_at: now,
      payload: Object.fromEntries(
        Object.entries(body).filter(([key]) => key !== "base_revision" && key !== "client_updated_at"),
      ),
    };

    try {
      const saved = await this.request<ReadingPosition>(`/api/v1/me/reading-position/${edition}`, {
        method: "PUT",
        body: JSON.stringify(body),
      });
      this.clearQueuedEntity("reading_position", entityId);
      if (userId && saved.id) rememberReadingPositionId(userId, edition, saved.id);
      return saved;
    } catch (error) {
      return this.queueMutationAfterNetworkFailure(error, operation);
    }
  }

  public async getBookmarks(cursor?: string, pageSize = 50): Promise<PaginatedResponse<Bookmark>> {
    const params = new URLSearchParams({ page_size: String(pageSize) });
    if (cursor) params.set("cursor", cursor);
    return this.request<PaginatedResponse<Bookmark>>(`/api/v1/me/bookmarks?${params.toString()}`);
  }

  public async getAllBookmarks(): Promise<Bookmark[]> {
    return collectCursorPages((cursor) => this.getBookmarks(cursor, BOOKMARKS_PAGE_SIZE));
  }

  public async getBookmark(bookmarkId: string): Promise<Bookmark> {
    return this.request<Bookmark>(`/api/v1/me/bookmarks/${bookmarkId}`);
  }

  public async createBookmark(data: {
    edition_code: string;
    page_number?: number;
    surah_number?: number;
    ayah_number?: number;
    label?: string;
    color_key?: string;
    note?: string;
  }): Promise<Bookmark> {
    const now = new Date().toISOString();
    const entityId = generateUuidV7();
    const body: Record<string, unknown> = {
      id: entityId,
      edition_code: data.edition_code,
      label: data.label || this.message("api.defaultBookmark"),
      color_key: data.color_key || "teal",
      client_updated_at: now,
    };

    if (data.page_number) body.page_number = data.page_number;
    if (data.surah_number && data.ayah_number) {
      body.surah_number = data.surah_number;
      body.ayah_number = data.ayah_number;
    }
    if (data.note) body.note = data.note;

    const operation: SyncOperation = {
      operation_id: generateUuidV7(),
      entity_type: "bookmark",
      entity_id: entityId,
      action: "upsert",
      base_revision: 0,
      client_updated_at: now,
      payload: Object.fromEntries(
        Object.entries(body).filter(([key]) => key !== "id" && key !== "client_updated_at"),
      ),
    };
    try {
      const bookmark = await this.request<Bookmark>("/api/v1/me/bookmarks", {
        method: "POST",
        body: JSON.stringify(body),
      });
      this.clearQueuedEntity("bookmark", entityId);
      return bookmark;
    } catch (error) {
      return this.queueMutationAfterNetworkFailure(error, operation);
    }
  }

  public async updateBookmark(
    bookmarkId: string,
    data: {
      label?: string;
      color_key?: string;
      note?: string;
      base_revision: number;
    },
  ): Promise<Bookmark> {
    const now = new Date().toISOString();
    const { base_revision: baseRevision, ...payload } = data;
    const operation: SyncOperation = {
      operation_id: generateUuidV7(),
      entity_type: "bookmark",
      entity_id: bookmarkId,
      action: "upsert",
      base_revision: baseRevision,
      client_updated_at: now,
      payload,
    };
    try {
      const bookmark = await this.request<Bookmark>(`/api/v1/me/bookmarks/${bookmarkId}`, {
        method: "PATCH",
        body: JSON.stringify({ ...data, client_updated_at: now }),
      });
      this.clearQueuedEntity("bookmark", bookmarkId);
      return bookmark;
    } catch (error) {
      return this.queueMutationAfterNetworkFailure(error, operation);
    }
  }

  public async deleteBookmark(bookmarkId: string, baseRevision = 1): Promise<Bookmark> {
    const now = new Date().toISOString();
    const params = new URLSearchParams({
      base_revision: String(baseRevision),
      client_updated_at: now,
    });
    const operation: SyncOperation = {
      operation_id: generateUuidV7(),
      entity_type: "bookmark",
      entity_id: bookmarkId,
      action: "delete",
      base_revision: baseRevision,
      client_updated_at: now,
      payload: {},
    };
    try {
      const bookmark = await this.request<Bookmark>(`/api/v1/me/bookmarks/${bookmarkId}?${params}`, {
        method: "DELETE",
      });
      this.clearQueuedEntity("bookmark", bookmarkId);
      return bookmark;
    } catch (error) {
      return this.queueMutationAfterNetworkFailure(error, operation);
    }
  }

  public async syncPush(operations: SyncOperation[]): Promise<SyncPushResponse> {
    return this.request<SyncPushResponse>("/api/v1/sync/push", {
      method: "POST",
      headers: REMINDER_FEATURE_HEADERS,
      body: JSON.stringify({ operations }),
    });
  }

  public async syncPull(options: {
    cursor?: number;
    limit?: number;
    full_resync?: boolean;
    page_token?: string;
  } = {}): Promise<SyncPullResponse> {
    const params = new URLSearchParams({ limit: String(options.limit || 100) });
    if (options.full_resync) params.set("full_resync", "true");
    else if (options.cursor !== undefined) params.set("cursor", String(options.cursor));
    if (options.page_token) params.set("page_token", options.page_token);
    return this.request<SyncPullResponse>(`/api/v1/sync/pull?${params.toString()}`, {
      headers: REMINDER_FEATURE_HEADERS,
    });
  }

  public getPendingSyncCount(): number {
    const userId = this.session?.user.id;
    return userId ? getPendingSyncCount(userId) : 0;
  }

  public getAyahAnnotations(): AyahAnnotation[] {
    const userId = this.session?.user.id;
    return userId ? getAyahAnnotations(userId) : [];
  }

  /**
   * Annotations have no REST endpoint: the change is stored locally, queued in
   * the outbox and pushed at once. Without a network it stays queued and
   * OfflineMutationQueuedError is thrown, as for the other offline mutations.
   */
  public async saveAyahAnnotation(data: {
    edition_code: string;
    surah_number: number;
    ayah_number: number;
    page_number?: number | null;
    color_key: string;
    note: string;
  }): Promise<AyahAnnotation> {
    const userId = this.session?.user.id;
    if (!userId) throw new Error(this.message("error.syncSession"));
    // A sync under way may still be bringing this ayah's annotation from
    // another device; reading the cache before it ends would fork the record.
    await this.settleSync();
    const now = new Date().toISOString();
    const existing = this.liveAyahAnnotations(userId, data)[0];
    const colorKey = normalizeAyahHighlightColor(data.color_key);
    const note = data.note.trim();
    const pageNumber = data.page_number ?? existing?.page_number ?? null;
    const annotation: AyahAnnotation = {
      id: existing?.id ?? generateUuidV7(),
      edition_code: data.edition_code,
      page_number: pageNumber,
      ayah: existing?.ayah ?? {
        id: "",
        surah_number: data.surah_number,
        ayah_number: data.ayah_number,
      },
      color_key: colorKey,
      note,
      client_updated_at: now,
      revision: existing?.revision ?? 0,
      deleted_at: null,
      created_at: existing?.created_at ?? now,
      updated_at: now,
    };
    enqueueSyncOperation(userId, {
      operation_id: generateUuidV7(),
      entity_type: "ayah_annotation",
      entity_id: annotation.id,
      action: "upsert",
      base_revision: annotation.revision,
      client_updated_at: now,
      payload: {
        edition_code: data.edition_code,
        surah_number: data.surah_number,
        ayah_number: data.ayah_number,
        ...(pageNumber ? { page_number: pageNumber } : {}),
        color_key: colorKey,
        note,
      },
    });
    storeLocalAyahAnnotation(userId, annotation);
    await this.syncQueuedChange([annotation.id]);
    return annotation;
  }

  /** Removes the highlight together with its note, as the app does. */
  public async deleteAyahAnnotation(data: {
    edition_code: string;
    surah_number: number;
    ayah_number: number;
  }): Promise<void> {
    const userId = this.session?.user.id;
    if (!userId) throw new Error(this.message("error.syncSession"));
    await this.settleSync();
    const annotations = this.liveAyahAnnotations(userId, data);
    if (annotations.length === 0) return;
    const now = new Date().toISOString();
    for (const annotation of annotations) {
      enqueueSyncOperation(userId, {
        operation_id: generateUuidV7(),
        entity_type: "ayah_annotation",
        entity_id: annotation.id,
        action: "delete",
        base_revision: annotation.revision,
        client_updated_at: now,
        payload: {},
      });
      removeLocalAyahAnnotation(userId, annotation.id);
    }
    await this.syncQueuedChange(annotations.map((annotation) => annotation.id));
  }

  private liveAyahAnnotations(
    userId: string,
    target: { edition_code: string; surah_number: number; ayah_number: number },
  ): AyahAnnotation[] {
    return getAyahAnnotations(userId)
      .filter(
        (annotation) =>
          !annotation.deleted_at &&
          annotation.edition_code === target.edition_code &&
          annotation.ayah?.surah_number === target.surah_number &&
          annotation.ayah?.ayah_number === target.ayah_number,
      )
      .sort((left, right) => (right.updated_at || "").localeCompare(left.updated_at || ""));
  }

  /**
   * The change is already stored and queued, so a failed sync never means a
   * failed save: it is reported as waiting, or not at all once it was pushed
   * and only a later step (such as the pull) failed.
   */
  private async syncQueuedChange(entityIds: string[]): Promise<void> {
    try {
      await this.syncNow();
    } catch (error) {
      const userId = this.session?.user.id;
      const queued = Boolean(userId) && entityIds.some(
        (entityId) => hasQueuedSyncOperation(userId!, "ayah_annotation", entityId),
      );
      if (!queued) return;
      // fetch() rejects with a TypeError when the network is unreachable.
      throw new OfflineMutationQueuedError(
        this.message(error instanceof TypeError ? "error.offlineQueued" : "annotation.savedSyncLater"),
      );
    }
  }

  private async settleSync(): Promise<void> {
    await this.syncQueue.catch(() => undefined);
  }

  // Runs one sync at a time: the reader, the notes page and a save can all
  // start one, and each caller gets a run that began after its own changes.
  private syncQueue: Promise<unknown> = Promise.resolve();

  public syncNow(limit = 100): Promise<SyncRunResult> {
    const run = this.syncQueue.catch(() => undefined).then(() => this.runSync(limit));
    this.syncQueue = run;
    return run;
  }

  private async runSync(limit: number): Promise<SyncRunResult> {
    const userId = this.session?.user.id;
    if (!userId) throw new Error(this.message("error.syncSession"));

    let pushed = 0;
    let conflicts = 0;
    let changes = 0;
    let fullResync = false;
    let snapshotEntities = 0;

    const flushOutbox = async () => {
      const attempts = new Map<string, number>();
      for (let cycle = 0; cycle < 20; cycle += 1) {
        const operations = getPendingSyncOperations(userId).slice(0, 100);
        if (operations.length === 0) return;
        const operationIds = operations.map((operation) => operation.operation_id);
        markSyncOperationsInFlight(operationIds, true);
        let response: SyncPushResponse;
        try {
          response = await this.syncPush(operations);
        } finally {
          markSyncOperationsInFlight(operationIds, false);
        }
        const terminalIds: string[] = [];
        const serverEntities: SyncEntity[] = [];
        // Intents queued while this batch was in flight follow its outcome.
        const retargets: Array<[SyncEntityType, string, string, number]> = [];
        let rebased = false;

        for (const result of response.results) {
          const operation = operations.find(
            (candidate) => candidate.operation_id === result.operation_id,
          );
          if (!operation) continue;
          if (result.outcome === "accepted") {
            terminalIds.push(operation.operation_id);
            if (result.entity) {
              serverEntities.push(result.entity);
              retargets.push([
                operation.entity_type,
                operation.entity_id,
                result.entity.id,
                result.entity.revision,
              ]);
            }
            pushed += 1;
            if (result.entity?.entity_type === "reading_position") {
              rememberReadingPositionId(
                userId,
                result.entity.edition_code,
                result.entity.id,
              );
            }
            continue;
          }

          const attempt = (attempts.get(operation.operation_id) || 0) + 1;
          const current = result.entity;
          const canRebase =
            attempt <= 3 &&
            Boolean(current) &&
            ["revision_mismatch", "entity_identity_mismatch"].includes(
              result.conflict_reason || "",
            );
          const canRemap =
            attempt <= 3 &&
            operation.base_revision === 0 &&
            ["entity_id_unavailable", "entity_id_not_reusable"].includes(
              result.conflict_reason || "",
            );

          if (canRebase && current) {
            const replacement: SyncOperation = {
              ...operation,
              operation_id: generateUuidV7(),
              entity_id: current.id,
              base_revision: current.revision,
              client_updated_at: new Date().toISOString(),
            };
            replaceSyncOperation(userId, operation.operation_id, replacement);
            if (operation.entity_type === "ayah_annotation") {
              rekeyLocalAyahAnnotation(userId, operation.entity_id, current.id, current.revision);
            }
            retargets.push([operation.entity_type, operation.entity_id, current.id, current.revision]);
            attempts.set(replacement.operation_id, attempt);
            rebased = true;
          } else if (canRemap) {
            const replacement: SyncOperation = {
              ...operation,
              operation_id: generateUuidV7(),
              entity_id: generateUuidV7(),
              client_updated_at: new Date().toISOString(),
            };
            replaceSyncOperation(userId, operation.operation_id, replacement);
            if (operation.entity_type === "ayah_annotation") {
              rekeyLocalAyahAnnotation(userId, operation.entity_id, replacement.entity_id, 0);
            }
            retargets.push([operation.entity_type, operation.entity_id, replacement.entity_id, 0]);
            attempts.set(replacement.operation_id, attempt);
            rebased = true;
          } else {
            terminalIds.push(operation.operation_id);
            conflicts += 1;
            // The server keeps its copy; without one the local intent is dropped.
            if (current) serverEntities.push(current);
            else if (operation.entity_type === "ayah_annotation") {
              removeLocalAyahAnnotation(userId, operation.entity_id);
            }
          }
        }

        removeSyncOperations(userId, terminalIds);
        for (const [entityType, fromId, toId, revision] of retargets) {
          retargetQueuedOperations(userId, entityType, fromId, toId, revision);
        }
        applyRemoteAyahAnnotations(userId, serverEntities);
        if (!rebased && terminalIds.length === 0) return;
      }
      throw new Error(this.message("error.syncQueue"));
    };

    const pullIncremental = async () => {
      let cursor = getSyncCursor(userId);
      while (true) {
        const response = await this.syncPull({ cursor, limit });
        if (response.mode !== "incremental") {
          throw new Error(this.message("error.syncMode"));
        }
        changes += response.changes.length;
        applyRemoteAyahAnnotations(
          userId,
          response.changes.map((change) => change.entity),
        );
        cursor = response.next_cursor;
        setSyncCursor(userId, cursor);
        if (!response.has_more) return cursor;
      }
    };

    const collectFullSnapshot = async () => {
      for (let restart = 0; restart < 2; restart += 1) {
        let pageToken: string | undefined;
        let snapshotCursor = 0;
        const entities: SyncEntity[] = [];
        try {
          for (let page = 0; page < 1000; page += 1) {
            const response = await this.syncPull({
              full_resync: true,
              limit,
              ...(pageToken ? { page_token: pageToken } : {}),
            });
            if (response.mode !== "full_resync") {
              throw new Error(this.message("error.snapshotMissing"));
            }
            if (page === 0) snapshotCursor = response.snapshot_cursor;
            else if (snapshotCursor !== response.snapshot_cursor) {
              throw new Error(this.message("error.snapshotCursor"));
            }
            entities.push(...response.entities);
            pageToken = response.next_page_token || undefined;
            if (!response.has_more) {
              rebaseOutboxFromSnapshot(userId, entities);
              replaceAyahAnnotationsFromSnapshot(userId, entities);
              setSyncCursor(userId, snapshotCursor);
              snapshotEntities = entities.length;
              return;
            }
            if (!pageToken) {
              throw new Error(this.message("error.snapshotToken"));
            }
          }
        } catch (error) {
          const tokenInvalid =
            error instanceof ApiError && error.code === "full_resync_token_invalid";
          if (tokenInvalid && restart === 0) continue;
          throw error;
        }
      }
      throw new Error(this.message("error.snapshotLimit"));
    };

    await flushOutbox();
    // A cursor saved before the web cached annotations has already passed the
    // older ones; one snapshot fills the cache. A cursor of 0 pulls them anyway.
    if (!isAyahAnnotationCacheSeeded(userId) && getSyncCursor(userId) > 0) {
      fullResync = true;
      await collectFullSnapshot();
      await flushOutbox();
    }
    try {
      await pullIncremental();
    } catch (error) {
      if (!(error instanceof ApiError) || error.status !== 410 || error.code !== "sync_cursor_expired") {
        throw error;
      }
      fullResync = true;
      await collectFullSnapshot();
      await flushOutbox();
      await pullIncremental();
    }
    markAyahAnnotationCacheSeeded(userId);

    return {
      pushed,
      conflicts,
      changes,
      full_resync: fullResync,
      snapshot_entities: snapshotEntities,
      cursor: getSyncCursor(userId),
      pending: getPendingSyncCount(userId),
    };
  }

  // -------------------------------------------------------------------------
  // Local reminder rules
  // -------------------------------------------------------------------------
  public async getReminders(): Promise<ReminderSnapshot> {
    return this.request<ReminderSnapshot>("/api/v1/me/reminders", { headers: REMINDER_FEATURE_HEADERS });
  }

  public async getWebPushStatus(): Promise<WebPushStatus> {
    return this.request<WebPushStatus>("/api/v1/me/web-push");
  }

  public async enableWebPush(
    data: WebPushSubscriptionInput,
  ): Promise<WebPushStatus> {
    return this.request<WebPushStatus>("/api/v1/me/web-push", {
      method: "PUT",
      body: JSON.stringify(data),
    });
  }

  public async disableWebPush(): Promise<void> {
    await this.request<void>("/api/v1/me/web-push", { method: "DELETE" });
  }

  public async getReminder(reminderId: string): Promise<Reminder> {
    return this.request<Reminder>(`/api/v1/me/reminders/${reminderId}`, { headers: REMINDER_FEATURE_HEADERS });
  }

  public async createReminder(data: {
    reminder_type: Reminder["reminder_type"];
    schedule: ReminderSchedule;
    review_target?: { start_ayah_id: string; end_ayah_id: string };
    weekdays_mask: number;
    timezone: ReminderTimezone;
    signal: Reminder["signal"];
    is_enabled: boolean;
  }): Promise<Reminder> {
    const entityId = generateUuidV7();
    const now = new Date().toISOString();
    const operation: SyncOperation = {
      operation_id: generateUuidV7(),
      entity_type: "reminder",
      entity_id: entityId,
      action: "upsert",
      base_revision: 0,
      client_updated_at: now,
      payload: { ...data },
    };
    try {
      const reminder = await this.request<Reminder>("/api/v1/me/reminders", {
        method: "POST",
        headers: REMINDER_FEATURE_HEADERS,
        body: JSON.stringify({
          ...data,
          id: entityId,
          base_revision: 0,
          client_updated_at: now,
        }),
      });
      this.clearQueuedEntity("reminder", entityId);
      return reminder;
    } catch (error) {
      return this.queueMutationAfterNetworkFailure(error, operation);
    }
  }

  public async updateReminder(
    reminderId: string,
    data: Partial<{
      reminder_type: Reminder["reminder_type"];
      schedule: ReminderSchedule;
      review_target: { start_ayah_id: string; end_ayah_id: string } | null;
      weekdays_mask: number;
      timezone: ReminderTimezone;
      signal: Reminder["signal"];
      is_enabled: boolean;
    }> & { base_revision: number },
  ): Promise<Reminder> {
    const now = new Date().toISOString();
    const { base_revision: baseRevision, ...payload } = data;
    const operation: SyncOperation = {
      operation_id: generateUuidV7(),
      entity_type: "reminder",
      entity_id: reminderId,
      action: "upsert",
      base_revision: baseRevision,
      client_updated_at: now,
      payload,
    };
    try {
      const reminder = await this.request<Reminder>(`/api/v1/me/reminders/${reminderId}`, {
        method: "PATCH",
        headers: REMINDER_FEATURE_HEADERS,
        body: JSON.stringify({ ...data, client_updated_at: now }),
      });
      this.clearQueuedEntity("reminder", reminderId);
      return reminder;
    } catch (error) {
      return this.queueMutationAfterNetworkFailure(error, operation);
    }
  }

  public async deleteReminder(reminderId: string, baseRevision: number): Promise<Reminder> {
    const now = new Date().toISOString();
    const operation: SyncOperation = {
      operation_id: generateUuidV7(),
      entity_type: "reminder",
      entity_id: reminderId,
      action: "delete",
      base_revision: baseRevision,
      client_updated_at: now,
      payload: {},
    };
    try {
      const reminder = await this.request<Reminder>(`/api/v1/me/reminders/${reminderId}`, {
        method: "DELETE",
        headers: REMINDER_FEATURE_HEADERS,
        body: JSON.stringify({
          base_revision: baseRevision,
          client_updated_at: now,
        }),
      });
      this.clearQueuedEntity("reminder", reminderId);
      return reminder;
    } catch (error) {
      return this.queueMutationAfterNetworkFailure(error, operation);
    }
  }

  // -------------------------------------------------------------------------
  // Feedback
  // -------------------------------------------------------------------------
  public async getFeedbackTickets(cursor?: string): Promise<PaginatedResponse<FeedbackTicket>> {
    const params = new URLSearchParams({ page_size: "25" });
    if (cursor) params.set("cursor", cursor);
    return this.request<PaginatedResponse<FeedbackTicket>>(
      `/api/v1/feedback/tickets?${params}`,
    );
  }

  public async createFeedbackTicket(payload: {
    category: string;
    subject: string;
    message: string;
    locale?: SupportedLocale;
    contact_email?: string;
    context?: {
      route?: string;
      app_version?: string;
      client_platform?: DevicePlatform;
      // A thematic course lesson (docs/courses/README.md, «Замечания»).
      course_slug?: string;
      lesson_slug?: string;
      content_version?: string;
      playback_ms?: number;
      slide_number?: number;
    };
  }): Promise<FeedbackTicketDetail> {
    const { context, locale, contact_email: contactEmail, ...ticket } = payload;
    return this.request<FeedbackTicketDetail>("/api/v1/feedback/tickets", {
      method: "POST",
      body: JSON.stringify({
        ...ticket,
        ...(contactEmail ? { contact_email: contactEmail } : {}),
        client_request_id: generateUuidV7(),
        client_message_id: generateUuidV7(),
        locale: locale || this.locale,
        context: {
          ...context,
          route: context?.route || "/profile",
          app_version: context?.app_version || "1.0.0",
          client_platform: context?.client_platform || "web",
        },
      }),
    });
  }

  /** One rating per installation or account; a new one replaces it (docs/courses/README.md). */
  public async rateCourse(
    courseSlug: string,
    rating: { stars: number; comment: string; language: string },
  ): Promise<CourseRatingResult> {
    return this.request<CourseRatingResult>(`/api/v1/courses/${encodeURIComponent(courseSlug)}/rating`, {
      method: "PUT",
      body: JSON.stringify({ ...rating, platform: "web" }),
    });
  }

  public async getFeedbackTicket(publicId: string): Promise<FeedbackTicketDetail> {
    return this.request<FeedbackTicketDetail>(`/api/v1/feedback/tickets/${publicId}`);
  }

  public async sendFeedbackMessage(
    publicId: string,
    message: string,
  ): Promise<FeedbackTicketDetail> {
    return this.request<FeedbackTicketDetail>(`/api/v1/feedback/tickets/${publicId}/messages`, {
      method: "POST",
      body: JSON.stringify({ client_message_id: generateUuidV7(), body: message }),
    });
  }

  public async closeFeedbackTicket(
    publicId: string,
    reason?: string,
  ): Promise<FeedbackTicketDetail> {
    return this.request<FeedbackTicketDetail>(`/api/v1/feedback/tickets/${publicId}/close`, {
      method: "POST",
      body: JSON.stringify({ reason: reason || this.message("api.closedByUser") }),
    });
  }

  public async reopenFeedbackTicket(
    publicId: string,
    reason?: string,
  ): Promise<FeedbackTicketDetail> {
    return this.request<FeedbackTicketDetail>(`/api/v1/feedback/tickets/${publicId}/reopen`, {
      method: "POST",
      body: JSON.stringify({ reason: reason || this.message("api.reopenedByUser") }),
    });
  }

  // -------------------------------------------------------------------------
  // Share & Referrals
  // -------------------------------------------------------------------------
  public async getShareConfig(locale: SupportedLocale = this.locale): Promise<ShareConfigResponse> {
    const params = new URLSearchParams({ locale });
    return this.request<ShareConfigResponse>(`/api/v1/share/config?${params}`);
  }

  public async getOrCreateReferralLink(campaignKey: string): Promise<ReferralLink> {
    return this.request<ReferralLink>("/api/v1/me/referrals/links", {
      method: "POST",
      body: JSON.stringify({ campaign_key: campaignKey }),
    });
  }

  public async getReferralSummary(campaignKey: string): Promise<ReferralSummary> {
    const params = new URLSearchParams({ campaign: campaignKey });
    return this.request<ReferralSummary>(`/api/v1/me/referrals/summary?${params}`);
  }

  public async trackShareEvent(input: ShareEventInput): Promise<void> {
    await this.request("/api/v1/share/events", {
      method: "POST",
      body: JSON.stringify({
        eventId: generateUuidV7(),
        campaignId: input.campaignKey,
        referral_code: input.referralCode || "",
        action: input.action,
        result: input.result,
        occurredAt: new Date().toISOString(),
      }),
    });
  }
}

export const api = new ApiClient();
