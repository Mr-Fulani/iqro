import { devices, expect, type Locator, Page, test as base } from "@playwright/test";
import { swipe, unroll } from "./swipe";
import { createHash } from "node:crypto";
import { readFile } from "node:fs/promises";
import {
  alternateReciter,
  alternateRecitation,
  alternateTracks,
  paginated,
  recitation,
  recitationsMatching,
  reciter,
  reciterPeopleCount,
  reciters,
  surahPlayback,
  tracks,
  tracksFor,
} from "./fixtures/audio";
import { syntheticHeadingFont } from "./truetype-fixture";

const test = base.extend<{ nativeMedia: boolean }>({ nativeMedia: [false, { option: true }] });

const edition = {
  id: "00000000-0000-7000-8000-000000000001",
  code: "madani-hafs",
  name_ar: "مصحف المدينة",
  name_en: "Madani Mushaf",
  name_ru: "Мединский мусхаф",
  riwayah: "Hafs 'an Asim",
  source_name: "Test fixture",
  source_url: "https://example.test/quran",
  license_name: "Test fixture",
  license_url: "https://example.test/license",
  active_version: {
    id: "00000000-0000-7000-8000-000000000002",
    version: "1.0.0",
    checksum_sha256: "a".repeat(64),
    page_count: 604,
    surah_count: 114,
    juz_count: 30,
    hizb_count: 60,
    rub_el_hizb_count: 240,
    published_at: "2026-08-23T00:00:00Z",
  },
};

const surah = {
  id: "00000000-0000-7000-8000-000000000006",
  number: 6,
  name_ar: "الأنعام",
  name_en: "Al-An'am",
  name_ru: "Аль-Анам",
  revelation_type: "meccan",
  ayah_count: 165,
  first_page: 128,
};

const surahOne = {
  id: "00000000-0000-7000-8000-000000000001",
  number: 1,
  name_ar: "الفاتحة",
  name_en: "Al-Fatihah",
  name_ru: "Аль-Фатиха",
  revelation_type: "meccan",
  ayah_count: 7,
  first_page: 1,
};

const ayahs = [1, 2].map((number) => ({
  id: `00000000-0000-7000-8200-${String(number).padStart(12, "0")}`,
  edition_code: "madani-hafs",
  content_version: "1.0.0",
  surah_number: 6,
  number,
  text_uthmani: number === 1 ? "ٱلْحَمْدُ لِلَّهِ" : "هُوَ ٱلَّذِى خَلَقَكُم",
  juz_number: 7,
  hizb_number: 13,
  rub_el_hizb_number: 49,
  pages: [128],
}));

const translationEditions = [
  {
    source_id: 20,
    slug: "en-sahih-international",
    language_code: "en",
    language_name: "english",
    name: "Saheeh International",
    author_name: "Saheeh International",
    active_version: {
      sync_sequence: 1408,
      schema_version: "1",
      checksum_sha256: "e".repeat(64),
      ayah_count: 6236,
      published_at: "2026-08-28T00:00:00Z",
    },
    source: {
      name: "Quran.Foundation Content API",
      url: "https://api-docs.quran.foundation/docs/content_apis_versioned/4.0.0/translations/",
      license_name: "Quran.Foundation Developer Terms",
      license_url: "https://api-docs.quran.foundation/legal/developer-terms/",
      attribution: "Quran data provided by Quran Foundation.",
    },
  },
  {
    source_id: 45,
    slug: "quran.ru.kuliev",
    language_code: "ru",
    language_name: "russian",
    name: "Elmir Kuliev",
    author_name: "Elmir Kuliev",
    active_version: {
      sync_sequence: 1408,
      schema_version: "1",
      checksum_sha256: "d".repeat(64),
      ayah_count: 6236,
      published_at: "2026-08-28T00:00:00Z",
    },
    source: {
      name: "Quran.Foundation Content API",
      url: "https://api-docs.quran.foundation/docs/content_apis_versioned/4.0.0/translations/",
      license_name: "Quran.Foundation Developer Terms",
      license_url: "https://api-docs.quran.foundation/legal/developer-terms/",
      attribution: "Quran data provided by Quran Foundation.",
    },
  },
  {
    source_id: 78,
    slug: "ru-ministry-of-awqaf",
    language_code: "ru",
    language_name: "russian",
    name: "Ministry of Awqaf, Egypt",
    author_name: "Ministry of Awqaf, Egypt",
    active_version: {
      sync_sequence: 1408,
      schema_version: "1",
      checksum_sha256: "c".repeat(64),
      ayah_count: 6236,
      published_at: "2026-08-28T00:00:00Z",
    },
    source: {
      name: "Quran.Foundation Content API",
      url: "https://api-docs.quran.foundation/docs/content_apis_versioned/4.0.0/translations/",
      license_name: "Quran.Foundation Developer Terms",
      license_url: "https://api-docs.quran.foundation/legal/developer-terms/",
      attribution: "Quran data provided by Quran Foundation.",
    },
  },
  {
    source_id: 79,
    slug: "ru-abu-adel",
    language_code: "ru",
    language_name: "russian",
    name: "Abu Adel",
    author_name: "Abu Adel",
    active_version: {
      sync_sequence: 1408,
      schema_version: "1",
      checksum_sha256: "b".repeat(64),
      ayah_count: 6236,
      published_at: "2026-08-28T00:00:00Z",
    },
    source: {
      name: "Quran.Foundation Content API",
      url: "https://api-docs.quran.foundation/docs/content_apis_versioned/4.0.0/translations/",
      license_name: "Quran.Foundation Developer Terms",
      license_url: "https://api-docs.quran.foundation/legal/developer-terms/",
      attribution: "Quran data provided by Quran Foundation.",
    },
  },
];

const tafsirEditions = [
  {
    source_id: 16,
    slug: "ar-tafsir-muyassar",
    language_code: "ar",
    language_name: "arabic",
    name: "Tafsir Muyassar",
    author_name: "المیسر",
  },
  {
    source_id: 169,
    slug: "en-tafisr-ibn-kathir",
    language_code: "en",
    language_name: "english",
    name: "Ibn Kathir (Abridged)",
    author_name: "Hafiz Ibn Kathir",
  },
  {
    source_id: 170,
    slug: "ru-tafseer-al-saddi",
    language_code: "ru",
    language_name: "russian",
    name: "Al-Sa'di",
    author_name: "Saddi",
  },
].map((edition) => ({
  ...edition,
  active_version: {
    sync_sequence: 1408,
    schema_version: "1",
    checksum_sha256: "a".repeat(64),
    record_count: 6236,
    covered_ayah_count: 6236,
    published_at: "2026-08-28T00:00:00Z",
  },
  source: {
    name: "Quran.Foundation Content API",
    url: "https://api-docs.quran.foundation/docs/content_apis_versioned/4.0.0/tafsirs/",
    license_name: "Quran.Foundation Developer Terms",
    license_url: "https://api-docs.quran.foundation/legal/developer-terms/",
    attribution: "Quran data provided by Quran Foundation.",
  },
}));

const translatedAyahs = [
  { verse_key: "6:1", surah_number: 6, ayah_number: 1, text: "Хвала Аллаху", foot_notes: [] },
  { verse_key: "6:2", surah_number: 6, ayah_number: 2, text: "Он сотворил вас", foot_notes: [] },
];

const englishTranslatedAyahs = [
  {
    verse_key: "6:1",
    surah_number: 6,
    ayah_number: 1,
    text: "In the name of Allāh, [1] the Entirely Merciful, the Especially Merciful. [2]",
    foot_notes: [
      { id: 1, text: "Allāh is the proper name belonging only to the Almighty God." },
      { id: 2, text: "Ar-Raḥmān and ar-Raḥeem are names derived from mercy." },
    ],
  },
  {
    verse_key: "6:2",
    surah_number: 6,
    ayah_number: 2,
    text: "He created you.",
    foot_notes: [],
  },
];

function divisions(count: number) {
  return Array.from({ length: count }, (_, index) => ({
    id: `00000000-0000-7000-8400-${String(index + 1).padStart(12, "0")}`,
    number: index + 1,
    start_ayah: { id: ayahs[0].id, surah: 6, number: 1 },
    end_ayah: { id: ayahs[1].id, surah: 6, number: 2 },
    start_page: 128,
    end_page: 128,
  }));
}

const juz = divisions(30);
const hizb = divisions(60);
hizb[12] = {
  ...hizb[12],
  start_ayah: { id: ayahs[1].id, surah: 6, number: 2 },
  start_page: 129,
  end_page: 129,
};
const rubElHizb = divisions(240).map((division) => ({
  ...division,
  hizb_number: Math.floor((division.number - 1) / 4) + 1,
  quarter_number: ((division.number - 1) % 4) + 1,
}));

const foundationMushafs = [
  {
    source_id: 1,
    name: "QCF V2",
    default_font_name: "v2",
    rendering: {
      available: true,
      mode: "page-font",
      font_format: "woff2",
      font_url_template: "https://verses.quran.foundation/fonts/quran/hafs/v2/woff2/p{page}.woff2",
    },
  },
  {
    source_id: 5,
    name: "KFGQPC HAFS",
    default_font_name: "qpc-hafs",
    rendering: {
      available: true,
      mode: "unicode-font",
      font_format: "woff2",
      font_url: "https://verses.quran.foundation/fonts/quran/hafs/uthmanic_hafs/UthmanicHafs1Ver18.woff2",
    },
  },
  {
    source_id: 19,
    name: "QCF V4 Tajweed",
    default_font_name: "v4-tajweed",
    rendering: {
      available: true,
      mode: "page-font",
      font_format: "woff2",
      font_url_template: "https://verses.quran.foundation/fonts/quran/hafs/v4/colrv1/woff2/p{page}.woff2",
      color_format: "COLRv1",
    },
  },
].map((mushaf) => ({
  ...mushaf,
  rendering: { ...mushaf.rendering, version: 2 },
  description: `${mushaf.name} fixture`,
  qirat_name: "Hafs",
  pages_count: 604,
  lines_per_page: 15,
  mapping_mode: "reference",
  schema_version: "1",
  sync_sequence: 1,
  source_checksum_sha256: "c".repeat(64),
  last_synced_at: "2026-08-25T00:00:00Z",
  source: {
    name: "Quran.Foundation Content API",
    url: "https://api-docs.quran.foundation/docs/content_apis_versioned/4.0.0/resources-sync/",
    attribution: "Quran data provided by Quran Foundation.",
  },
}));

function foundationPage(sourceId: number, pageNumber: number) {
  const mushaf = foundationMushafs.find((item) => item.source_id === sourceId)!;
  const isUnicode = sourceId === 5;
  const fontUrl = sourceId === 1
    ? `https://verses.quran.foundation/fonts/quran/hafs/v2/woff2/p${pageNumber}.woff2`
    : sourceId === 19
      ? `https://verses.quran.foundation/fonts/quran/hafs/v4/colrv1/woff2/p${pageNumber}.woff2`
      : mushaf.rendering.font_url;
  return {
    mushaf_id: sourceId,
    qirat_name: "Hafs",
    font_name: mushaf.default_font_name,
    rendering: { ...mushaf.rendering, font_url: fontUrl },
    page_number: pageNumber,
    pages_count: 604,
    lines_per_page: 15,
    source_checksum_sha256: mushaf.source_checksum_sha256,
    verse_mapping: { "6": pageNumber === 129 ? "2" : "1-2" },
    first_verse_id: pageNumber === 129 ? 2 : 1,
    last_verse_id: 2,
    first_word_id: 1,
    last_word_id: 6,
    verses_count: pageNumber === 129 ? 1 : 2,
    words: [
      [1, 1, 3, 1, isUnicode ? "ٱلْحَمْدُ" : "ﱁ", "word"],
      [2, 1, 3, 2, isUnicode ? "لِلَّهِ" : "ﱂ", "end"],
      [3, 2, 3, 3, isUnicode ? "هُوَ" : "ﱃ", "word"],
      // A continued ayah can wrap position_in_line while position_in_page remains canonical.
      [4, 2, 4, 4, isUnicode ? "ٱلَّذِى" : "ﱄ", "word"],
      [5, 2, 4, 1, isUnicode ? "خَلَقَكُم" : "ﱅ", "word"],
      [6, 2, 4, 2, isUnicode ? "٢" : "ﱆ", "end"],
    ].filter((word) => pageNumber !== 129 || word[1] === 2)
    .map(([id, verseId, lineNumber, positionInLine, text, charType]) => ({
      id,
      word_id: id,
      verse_id: verseId,
      page_number: pageNumber,
      line_number: lineNumber,
      position_in_line: positionInLine,
      position_in_page: id,
      position_in_verse: positionInLine,
      char_type_id: null,
      char_type_name: charType,
      text,
      css_class: "",
      css_style: "",
    })),
  };
}

async function installApiMocks(page: Page, nativeMedia = false) {
  const testFont = await readFile(
    new URL("../node_modules/next/dist/next-devtools/server/font/geist-latin.woff2", import.meta.url),
  );
  await page.addInitScript((nativeMedia) => {
    const mediaSessionHandlers: Record<string, ((details?: { seekOffset?: number }) => void) | null> = {};
    Object.defineProperty(window, "__mediaSessionHandlers", {
      configurable: true,
      value: mediaSessionHandlers,
    });
    Object.defineProperty(window, "MediaMetadata", {
      configurable: true,
      value: class MediaMetadataMock {
        title?: string;
        artist?: string;
        album?: string;

        constructor(init: { title?: string; artist?: string; album?: string }) {
          Object.assign(this, init);
        }
      },
    });
    Object.defineProperty(navigator, "mediaSession", {
      configurable: true,
      value: {
        metadata: null,
        playbackState: "none",
        setActionHandler(action: string, handler: ((details?: { seekOffset?: number }) => void) | null) {
          mediaSessionHandlers[action] = handler;
        },
        setPositionState() {},
      },
    });
    if (nativeMedia) return;
    Object.defineProperty(HTMLMediaElement.prototype, "play", {
      configurable: true,
      value(this: HTMLMediaElement) {
        this.dispatchEvent(new Event("play"));
        return Promise.resolve();
      },
    });
    Object.defineProperty(HTMLMediaElement.prototype, "pause", {
      configurable: true,
      value(this: HTMLMediaElement) {
        this.dispatchEvent(new Event("pause"));
      },
    });
    Object.defineProperty(HTMLMediaElement.prototype, "load", {
      configurable: true,
      value(this: HTMLMediaElement) {
        queueMicrotask(() => this.dispatchEvent(new Event("loadedmetadata")));
      },
    });
    // Setting src still runs the browser's own loading on the empty mocked files;
    // its reset and decode error are not part of the stubbed playback above.
    for (const type of ["emptied", "error"]) {
      window.addEventListener(type, (event) => {
        if (event.target instanceof HTMLMediaElement) event.stopImmediatePropagation();
      }, true);
    }
  }, nativeMedia);

  await page.route("https://audio.example.test/**", (route) =>
    route.fulfill({ status: 200, contentType: "audio/mpeg", body: "" }),
  );
  await page.route("https://verses.quran.foundation/fonts/**", (route) =>
    route.fulfill({ status: 200, contentType: "font/woff2", body: testFont }),
  );
  await page.route("**/api/v1/**", async (route) => {
    const url = new URL(route.request().url());
    const path = url.pathname;

    const recitationPath = /^\/api\/v1\/recitations\/([^/]+)\/(tracks|surahs\/(\d+))$/.exec(path);
    const playback = recitationPath?.[3] ? surahPlayback(recitationPath[1], Number(recitationPath[3])) : undefined;

    if (path === "/api/v1/reciters") {
      await route.fulfill({ json: paginated(reciters) });
    } else if (path === "/api/v1/recitations") {
      await route.fulfill({ json: paginated(recitationsMatching(url.searchParams)) });
    } else if (recitationPath?.[2] === "tracks") {
      await route.fulfill({ json: paginated(tracksFor(recitationPath[1])) });
    } else if (playback) {
      await route.fulfill({ json: playback });
    } else if (path === `/api/v1/recitations/${recitation.id}/ayahs/6/2`) {
      await route.fulfill({
        json: {
          track: tracks[5],
          segment: {
            ayah_id: ayahs[1].id,
            surah_number: 6,
            ayah_number: 2,
            start_ms: 1_000,
            end_ms: 2_000,
          },
        },
      });
    } else if (path === "/api/v1/quran/translations") {
      const language = url.searchParams.get("language");
      await route.fulfill({
        json: translationEditions.filter((edition) => edition.language_code === language),
      });
    } else if (path === "/api/v1/quran/tafsirs") {
      const language = url.searchParams.get("language");
      await route.fulfill({
        json: tafsirEditions.filter((edition) => edition.language_code === language),
      });
    } else if (path === "/api/v1/quran/translations/45/surahs/6") {
      await route.fulfill({ json: translatedAyahs });
    } else if (path === "/api/v1/quran/translations/20/surahs/6") {
      await route.fulfill({ json: englishTranslatedAyahs });
    } else if (path === "/api/v1/quran/editions") {
      await route.fulfill({ json: [edition] });
    } else if (path === "/api/v1/quran/foundation/mushafs") {
      await route.fulfill({ json: foundationMushafs });
    } else if (/^\/api\/v1\/quran\/foundation\/mushafs\/\d+\/page-index$/.test(path)) {
      await route.fulfill({ json: {
        mushaf_id: Number(path.split("/")[6]), pages_count: 604,
        source_checksum_sha256: "c".repeat(64),
        verse_pages: { "1:1": [1], "6:1": [128], "6:2": [128, 129], "7:1": [151] },
      } });
    } else if (/^\/api\/v1\/quran\/editions\/madani-hafs\/ayahs\/\d+\/\d+$/.test(path)) {
      const surahNumber = Number(path.split("/")[7]);
      const ayahNumber = Number(path.split("/")[8]);
      await route.fulfill({ json: { ...ayahs[Math.min(ayahNumber - 1, ayahs.length - 1)],
        surah_number: surahNumber, number: ayahNumber,
        pages: [surahNumber === 1 ? 1 : surahNumber === 7 ? 151 : 128],
      } });
    } else if (/^\/api\/v1\/quran\/foundation\/mushafs\/\d+\/pages\/\d+$/.test(path)) {
      const parts = path.split("/");
      const sourceId = Number(parts[6]);
      const pageNumber = Number(parts[8]);
      await route.fulfill({ json: foundationPage(sourceId, pageNumber) });
    } else if (path === "/api/v1/quran/editions/madani-hafs/surahs") {
      await route.fulfill({ json: [surahOne, surah] });
    } else if (path === "/api/v1/quran/editions/madani-hafs/surahs/6/ayahs") {
      await route.fulfill({ json: ayahs });
    } else if (path === "/api/v1/quran/editions/madani-hafs/surahs/1/ayahs") {
      await route.fulfill({
        json: [{ ...ayahs[0], id: "00000000-0000-7000-8200-000000000001", surah_number: 1, pages: [1] }],
      });
    } else if (path === "/api/v1/quran/editions/madani-hafs/juz") {
      await route.fulfill({ json: juz });
    } else if (path === "/api/v1/quran/editions/madani-hafs/hizb") {
      await route.fulfill({ json: hizb });
    } else if (path === "/api/v1/quran/editions/madani-hafs/rub-el-hizb") {
      await route.fulfill({ json: rubElHizb });
    } else {
      await route.fulfill({
        status: 404,
        contentType: "application/problem+json",
        json: { detail: `Unhandled test endpoint: ${path}` },
      });
    }
  });
}

test.beforeEach(async ({ page, nativeMedia }) => {
  await installApiMocks(page, nativeMedia);
});

test("retired visual preference selects source 5 without requesting old artwork", async ({ page }) => {
  const retiredRequests: string[] = [];
  page.on("request", (request) => {
    if (/\/quran\/editions\/[^/]+\/pages\//.test(request.url())) retiredRequests.push(request.url());
  });
  await page.addInitScript(() => localStorage.setItem("iqro_quran_mushaf_variant_v1", "image"));
  await page.goto("/ru/quran?surah=6");
  await expect(page.getByLabel("Вариант Мусхафа")).toHaveValue("5");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  await expect(page.locator('.mushaf-image, option[value="image"]')).toHaveCount(0);
  expect(retiredRequests).toEqual([]);
});

test("empty source catalog explains missing data and keeps canonical text accessible", async ({ page }) => {
  await page.route("**/api/v1/quran/foundation/mushafs", (route) => route.fulfill({json: []}));
  await page.goto("/ru/quran?surah=6");
  await expect(page.getByRole("status").filter({hasText: "Мусхафы ещё не загружены"})).toBeVisible();
  await expect(page.locator(".qf-mushaf-view, .mushaf-image")).toHaveCount(0);
  await page.getByRole("button", {name: "Тафсир", exact: true}).click();
  await expect(page.locator(".ayah-card")).toHaveCount(2);
});

test("canonical text stays accessible while the source page is still loading", async ({ page }) => {
  let releasePage!: () => void;
  const pendingPage = new Promise<void>((resolve) => { releasePage = resolve; });
  const pageUrl = "**/api/v1/quran/foundation/mushafs/5/pages/128";
  await page.route(pageUrl, async (route) => {
    await pendingPage;
    await route.fallback();
  });
  try {
    await page.goto("/ru/quran?surah=6");
    await expect(page.getByLabel("Вариант Мусхафа")).toHaveValue("5");
    const loadingMessage = page.getByText("Загрузка страницы выбранного Мусхафа…", { exact: true });
    // The outgoing initial page can still contain the unavailable-state element.
    // Assert the requested loading state rather than their shared styling class.
    await expect(loadingMessage).toHaveCount(1);
    await expect(loadingMessage).toBeVisible();
    const textMode = page.getByRole("button", { name: "Тафсир", exact: true });
    await expect(textMode).toBeEnabled();
    await textMode.click();
    await expect(page.locator(".ayah-card")).toHaveCount(2);
    const response = page.waitForResponse((item) => item.url().endsWith("/foundation/mushafs/5/pages/128"));
    releasePage();
    await response;
    await expect(page.locator(".ayah-card")).toHaveCount(2);
    await expect(page.locator(".qf-mushaf-view")).toHaveCount(0);
  } finally {
    releasePage();
  }
});

test("reading position synchronizes desktop fields and prepares the selected ayah without refetching", async ({ page }) => {
  let timingRequests = 0;
  page.on("request", (request) => { if (request.url().endsWith(`/recitations/${recitation.id}/surahs/6`)) timingRequests++; });
  await page.goto("/ru/quran?surah=1&page=128");
  const layout = page.locator(".quran-page-layout").filter({ visible: true });
  const audio = layout.locator("audio");
  await expect(layout.locator("#surah-navigation")).toHaveValue("6");
  await layout.locator('[data-ayah-key="6:2"]').last().click();
  await expect(layout.locator("#ayah-navigation")).toHaveValue("2");
  await expect(layout.locator("#juz-navigation")).toHaveValue("7");
  await expect(layout.locator("#hizb-navigation")).toHaveValue("13");
  await expect(layout.locator(".segmented-audio-summary strong")).toHaveText("Аят 6:2");
  await expect(audio).toHaveAttribute("src", tracks[5].asset.url);
  await expect(audio).toHaveJSProperty("currentTime", 1);
  await expect(layout.locator('select[id^="range-start-"]')).toHaveValue("2");
  await expect(layout.locator('select[id^="range-end-"]')).toHaveValue("2");
  await layout.locator('[data-ayah-key="6:1"]').click();
  await expect(audio).toHaveJSProperty("currentTime", 0);
  await layout.locator('[data-ayah-key="6:2"]').last().click();
  await expect(audio).toHaveJSProperty("currentTime", 1);
  expect(timingRequests).toBe(1);
  await expect(layout.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
});

test("reading position survives text and Mushaf switches without a selected ayah", async ({ page }) => {
  await page.goto("/ru/quran?page=129");
  const layout = page.locator(".quran-page-layout").filter({ visible: true });
  await expect(layout.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
  await expect(layout.locator("#surah-navigation")).toHaveValue("6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(page.locator("#quran-ayah-6-2")).toBeInViewport();
  await expect(layout.locator("#ayah-navigation")).toHaveValue("2");
  await page.getByRole("button", { name: /^Мусхаф/ }).click();
  await expect(layout.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
  await expect(layout.locator('[data-ayah-key="6:2"]').last()).toHaveClass(/is-selected/);
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await layout.locator("#ayah-navigation").selectOption("1");
  await page.getByRole("button", { name: /^Мусхаф/ }).click();
  await expect(layout.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  await expect(layout.locator('[data-ayah-key="6:1"]')).toHaveClass(/is-selected/);
});

test("an interrupted old play promise cannot report an error over the new selection", async ({ page }) => {
  await page.goto("/ru/quran?surah=6");
  const layout = page.locator(".quran-page-layout").filter({ visible: true });
  await layout.locator('[data-ayah-key="6:2"]').last().click();
  await page.evaluate(() => {
    let first = true;
    Object.defineProperty(HTMLMediaElement.prototype, "play", { configurable: true, value(this: HTMLMediaElement) {
      this.dispatchEvent(new Event("play"));
      if (!first) return Promise.resolve();
      first = false;
      return new Promise<void>((_resolve, reject) => {
        (window as unknown as { rejectOldPlay: () => void }).rejectOldPlay = () => reject(new DOMException("Interrupted by pause", "AbortError"));
      });
    } });
  });
  await layout.getByRole("button", { name: "▶ Аят 6:2", exact: true }).click();
  await layout.locator('[data-ayah-key="6:1"]').click();
  await layout.getByRole("button", { name: "▶ Аят 6:1", exact: true }).click();
  await page.evaluate(() => (window as unknown as { rejectOldPlay: () => void }).rejectOldPlay());
  await expect(layout.locator(".alert-error")).toHaveCount(0);
  await expect(layout.locator(".segmented-audio-summary .status-chip")).toHaveClass(/ok/);
  await expect(layout.locator("audio")).toHaveJSProperty("currentTime", 0);
});

test.describe("rotation recovery and native media", () => {
  test.use({ viewport: devices["Pixel 7"].viewport, userAgent: devices["Pixel 7"].userAgent,
    deviceScaleFactor: devices["Pixel 7"].deviceScaleFactor, isMobile: true, hasTouch: true, nativeMedia: true });

  test("rotation restores portrait sheet, glyphs and settings dimensions", async ({ page }) => {
    await page.addInitScript(() => localStorage.setItem("iqro_quran_mushaf_variant_v1", "1"));
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const sheet = layout.locator(".qf-mushaf-sheet");
    const line = sheet.locator(".qf-mushaf-line").first();
    await expect(layout.locator(".qf-mushaf-view")).toHaveAttribute("data-font-status", "ready");
    const before = await sheet.boundingBox();
    const fontBefore = await line.evaluate((element) => getComputedStyle(element).fontSize);
    const portrait = page.viewportSize()!;
    for (let turn = 0; turn < 2; turn++) {
      await page.setViewportSize({ width: portrait.height, height: portrait.width });
      await expect(layout).toHaveAttribute("data-reader-orientation", "landscape");
      await expect.poll(async () => (await sheet.boundingBox())!.width).toBeCloseTo(portrait.height, 0);
      await page.setViewportSize(portrait);
      await expect(layout).toHaveAttribute("data-reader-orientation", "portrait");
      await expect.poll(async () => (await sheet.boundingBox())!.width).toBeCloseTo(before!.width, 0);
      await expect(line).toHaveCSS("font-size", fontBefore);
    }
    await page.getByRole("button", { name: "Настройки чтения", exact: true }).click();
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(portrait.width);
    await expect(page.locator(".mobile-navigation")).toBeVisible();
    await expect(layout).toHaveCSS("text-size-adjust", "100%");
  });

  test("native media starts a prepared ayah on the first landscape tap and stays usable after rotation", async ({ page }) => {
    // A real, decodable WAV exercises play/seek promises; only the catalogue is mocked.
    const samples = 8_000 * 4;
    const wav = Buffer.alloc(44 + samples * 2);
    wav.write("RIFF", 0); wav.writeUInt32LE(wav.length - 8, 4); wav.write("WAVEfmt ", 8);
    wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
    wav.writeUInt32LE(8_000, 24); wav.writeUInt32LE(16_000, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
    wav.write("data", 36); wav.writeUInt32LE(samples * 2, 40);
    await page.route("https://audio.example.test/**", (route) => {
      const range = /bytes=(\d+)-(\d*)/.exec(route.request().headers().range ?? "");
      const start = range ? Number(range[1]) : 0;
      const end = range?.[2] ? Math.min(Number(range[2]), wav.length - 1) : wav.length - 1;
      return route.fulfill({ status: range ? 206 : 200, contentType: "audio/wav",
        headers: { "Accept-Ranges": "bytes", ...(range ? { "Content-Range": `bytes ${start}-${end}/${wav.length}` } : {}) },
        body: wav.subarray(start, end + 1) });
    });
    await page.setViewportSize({ width: 839, height: 393 });
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const audio = layout.locator("audio");
    const actions = page.getByRole("toolbar");
    await expect.poll(() => audio.evaluate((element) => (element as HTMLAudioElement).readyState)).toBeGreaterThanOrEqual(1);
    await layout.locator('[data-ayah-key="6:2"]').first().tap();
    await expect(audio).toHaveJSProperty("currentTime", 1);
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2", exact: true }).tap();
    await expect.poll(() => audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBeGreaterThan(1.08);
    await expect(audio).toHaveJSProperty("paused", false);
    await page.setViewportSize({ width: 393, height: 839 });
    await expect(layout).toHaveAttribute("data-reader-orientation", "portrait");
    await expect(layout.locator(".alert-error")).toHaveCount(0);
    await expect.poll(() => audio.evaluate((element) => (element as HTMLAudioElement).paused)).toBe(true);
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2", exact: true }).tap();
    await expect(audio).toHaveJSProperty("paused", false);
    await expect(layout.locator(".alert-error")).toHaveCount(0);
  });
});

test("reader shows a saved semantic translation in text and Mushaf modes", async ({ page }) => {
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();

  const translationToggle = page.locator("#translation-enabled").filter({ visible: true });
  await expect(translationToggle).toBeChecked();
  const translationSelect = page.getByLabel("Перевод и автор");
  await expect(translationSelect).toHaveValue("45");
  await expect(translationSelect.locator("option")).toHaveCount(3);
  await expect(translationSelect.locator('option[value="20"]')).toHaveCount(0);
  const tafsirSelect = page.getByLabel("Тафсир и автор");
  await expect(tafsirSelect).toHaveValue("170");
  await expect(tafsirSelect.locator("option")).toHaveCount(1);
  await expect(page.getByText("Хвала Аллаху", { exact: true })).toBeVisible();
  await expect(page.getByText("Он сотворил вас", { exact: true })).toBeVisible();

  await translationToggle.uncheck();
  await expect(page.getByText("Хвала Аллаху", { exact: true })).toHaveCount(0);
  await translationToggle.check();
  await page.getByRole("button", { name: /Мусхаф/ }).click();

  const translationPanel = page.locator(".mushaf-translation-panel");
  await expect(translationPanel.getByText("Хвала Аллаху", { exact: true })).toBeVisible();
  await expect(translationPanel.getByText("Он сотворил вас", { exact: true })).toBeVisible();
  await expect(translationPanel).toHaveAttribute("translate", "no");

  await page.setViewportSize({ width: 320, height: 760 });
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
    await page.evaluate(() => document.documentElement.clientWidth),
  );
});

test("the tafsir is shown without switching it on, and the reader's own off is kept", async ({ page }) => {
  const rows = [1, 2].map((number) => ({
    verse_key: `6:${number}`,
    surah_number: 6,
    ayah_number: number,
    start_verse_key: `6:${number}`,
    end_verse_key: `6:${number}`,
    start_surah_number: 6,
    start_ayah_number: number,
    end_surah_number: 6,
    end_ayah_number: number,
    group_verses_count: 1,
    text: `Объяснение аята ${number}`,
  }));
  await page.route("**/api/v1/quran/tafsirs/170/surahs/6", (route) => route.fulfill({ json: rows }));
  // A browser that kept "off" from the time when nobody had the tafsir on.
  await page.goto("/ru");
  await page.evaluate(() => window.localStorage.setItem(
    "iqro_quran_reader_preference_v1:ru",
    JSON.stringify({ translationEnabled: true, translationSourceId: 45, tafsirEnabled: false, tafsirSourceId: 170 }),
  ));
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();

  const toggle = page.locator("#tafsir-enabled").filter({ visible: true });
  await expect(toggle).toBeChecked();
  const first = page.locator("#quran-ayah-6-1");
  await expect(first.getByText("Объяснение аята 1", { exact: true })).toBeVisible();
  await expect(first.getByText("Хвала Аллаху", { exact: true })).toBeVisible();

  // The Mushaf stays as it was: its tafsir panel is for a reader who switched the tafsir on.
  await page.getByRole("button", { name: /Мусхаф/ }).click();
  await expect(page.locator(".mushaf-translation-panel").first()).toBeVisible();
  await expect(page.locator(".mushaf-tafsir-panel")).toHaveCount(0);
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();

  await toggle.uncheck();
  await expect(page.getByText("Объяснение аята 1", { exact: true })).toHaveCount(0);
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(page.locator("#quran-ayah-6-1").getByText("Хвала Аллаху", { exact: true })).toBeVisible();
  await expect(toggle).not.toBeChecked();
  await expect(page.getByText("Объяснение аята 1", { exact: true })).toHaveCount(0);
});

test("a tafsir written for a group of ayahs is shown once, under its first ayah", async ({ page }) => {
  const group = [1, 2].map((number) => ({
    verse_key: `6:${number}`,
    surah_number: 6,
    ayah_number: number,
    start_verse_key: "6:1",
    end_verse_key: "6:2",
    start_surah_number: 6,
    start_ayah_number: 1,
    end_surah_number: 6,
    end_ayah_number: 2,
    group_verses_count: 2,
    text: "Общее объяснение двух аятов",
  }));
  await page.route("**/api/v1/quran/tafsirs/170/surahs/6", (route) => route.fulfill({ json: group }));
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await page.locator("#tafsir-enabled").filter({ visible: true }).check();

  const first = page.locator("#quran-ayah-6-1");
  const second = page.locator("#quran-ayah-6-2");
  await expect(first.getByRole("button", { name: "Открыть Тафсир" })).toBeEnabled();
  await expect(second.getByText("Тафсир аятов 1–2 — см. аят 1", { exact: true })).toBeVisible();
  await expect(second.getByRole("button", { name: "Открыть Тафсир" })).toHaveCount(0);

  await second.getByRole("button", { name: "К аяту 1", exact: true }).click();
  await expect(first.getByText("Общее объяснение двух аятов", { exact: true })).toBeVisible();
  await expect(page.getByText("Общее объяснение двух аятов", { exact: true })).toHaveCount(1);
  await expect(first.getByText("Объяснение аятов 6:1–6:2", { exact: true })).toBeVisible();
});

test("English reader keeps English translations and footnotes isolated", async ({ page }) => {
  await page.goto("/en/quran?surah=6");
  await page.getByRole("button", { name: "Tafsir", exact: true }).click();

  const translationSelect = page.getByLabel("Translation and author");
  await expect(translationSelect).toHaveValue("20");
  await expect(translationSelect.locator("option")).toHaveCount(1);
  await expect(translationSelect.locator('option[value="45"]')).toHaveCount(0);
  const firstAyah = page.locator(".ayah-card").first();
  await expect(
    firstAyah.getByText(
      "In the name of Allāh, [1] the Entirely Merciful, the Especially Merciful. [2]",
      { exact: true },
    ),
  ).toBeVisible();
  await firstAyah.getByText("Translator notes (2)", { exact: true }).click();
  await expect(
    firstAyah.getByText("Allāh is the proper name belonging only to the Almighty God.", {
      exact: true,
    }),
  ).toBeVisible();
});

test("arabic reader does not select an English translation automatically", async ({ page }) => {
  await page.goto("/ar/quran?surah=6");

  const translationToggle = page.locator("#translation-enabled").filter({ visible: true });
  const translationSelect = page.locator("#translation-edition").filter({ visible: true });
  await expect(translationToggle).not.toBeChecked();
  await expect(translationToggle).toBeDisabled();
  await expect(translationSelect).toHaveValue("");
  await expect(translationSelect).toBeDisabled();
  await expect(
    page
      .getByText(
        "النص العربي هو الأصل. الشرح العربي متاح بشكل مستقل في قسم التفسير، لذلك لا نختار ترجمة إنجليزية تلقائيًا.",
        { exact: true },
      )
      .filter({ visible: true }),
  ).toBeVisible();

  const tafsirSelect = page.getByLabel("التفسير والمؤلف");
  await expect(tafsirSelect).toHaveValue("16");
  await expect(tafsirSelect.locator("option")).toHaveCount(1);
  await expect(tafsirSelect.locator('option[value="169"]')).toHaveCount(0);
});

test("catalog loads all 114 surahs and starts the first track on one click", async ({ page }) => {
  await page.goto("/audio");

  await expect(page.getByRole("heading", { name: "Популярные чтецы" })).toBeVisible();
  await expect(page.getByRole("heading", { name: "Расширенный аудиоплеер" })).toHaveCount(0);
  const reciterCards = page.getByTestId("audio-reciter");
  await expect(reciterCards).toHaveCount(reciterPeopleCount);
  await expect(reciterCards.first()).toHaveAttribute("aria-pressed", "true");
  await expect(reciterCards.first().getByTestId("reciter-avatar")).toBeVisible();
  const player = page.getByTestId("global-audio-player");
  await expect(player.getByText("Сейчас в плеере", { exact: true })).toHaveCount(0);
  await expect(player.getByText("Расширенный аудиоплеер", { exact: true })).toHaveCount(0);
  await expect(player.getByLabel("Быстрая смена чтеца")).toHaveValue(reciter.id);
  expect((await player.boundingBox())!.height).toBeLessThan(130);
  await expect(player.getByRole("button", { name: "Развернуть плеер", exact: true })).toBeVisible();
  await expect(player.getByLabel("Режим повтора")).toBeHidden();

  await player.getByRole("button", { name: "Развернуть плеер", exact: true }).click();
  await expect(page.getByLabel("Режим повтора")).toBeVisible();
  await expect(page.getByLabel("Режим повтора")).toBeDisabled();
  await expect(page.getByLabel("Скорость")).toBeVisible();
  await expect(page.getByLabel("Таймер сна")).toBeVisible();
  await expect(page.getByRole("button", { name: "▶ Воспроизвести диапазон" })).toBeDisabled();
  await player.getByRole("button", { name: "Свернуть плеер", exact: true }).click();

  await expect(page.getByText("Найдено треков: 114")).toBeVisible();
  // The Mushaf calligraphy replaces the text once the heading font loads.
  const firstRow = page.locator(".track-row").first();
  await expect(
    firstRow
      .getByText("الفاتحة", { exact: true })
      .or(firstRow.getByRole("img", { name: "الفاتحة", exact: true })),
  ).toBeVisible();
  const listenButtons = page.getByRole("button", { name: "Слушать отсюда", exact: true });
  await expect(listenButtons).toHaveCount(114);

  await listenButtons.first().click();

  await expect(player.locator(".audio-player-bar")).toBeVisible();
  await expect(player.locator(".audio-player-bar audio")).toHaveAttribute(
    "src",
    tracks[0].asset.url,
  );
  await expect(page.getByRole("button", { name: "▶ Играет", exact: true })).toBeVisible();

  expect((await player.boundingBox())!.height).toBeLessThan(130);
  await expect(player.getByRole("button", { name: "Развернуть плеер", exact: true })).toBeVisible();
  await expect(player.getByRole("link", { name: "Открыть аудио", exact: true })).toHaveCount(0);

  await player.getByRole("button", { name: "Развернуть плеер", exact: true }).click();
  await expect(player.getByLabel("Режим повтора")).toBeVisible();
  expect((await player.boundingBox())!.height).toBeGreaterThan(200);
});

test("switching the reciter stops the old source and prepares the same surah for the new voice", async ({ page }) => {
  await page.goto("/audio");
  await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();

  const player = page.getByTestId("global-audio-player");
  const audio = player.locator("audio");
  await expect(audio).toHaveAttribute("src", tracks[0].asset.url);
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();

  await page.locator("#audio-reciter-select").selectOption(alternateReciter.id);

  await expect(player.getByLabel("Быстрая смена чтеца")).toHaveValue(alternateReciter.id);
  await expect(audio).toHaveAttribute("src", alternateTracks[0].asset.url);
  await expect(player.getByText("Готово к воспроизведению", { exact: true })).toBeVisible();
  await expect(player.locator(".segmented-audio-summary .kpi-desc")).toContainText(
    "Махмуд Халиль Аль-Хусари",
  );

  await audio.evaluate((element) => void (element as HTMLAudioElement).play());
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();

  await player.getByLabel("Быстрая смена чтеца").selectOption(reciter.id);
  await expect(page.locator("#audio-reciter-select")).toHaveValue(reciter.id);
  await expect(audio).toHaveAttribute("src", tracks[0].asset.url);
  await expect(player.getByText("Готово к воспроизведению", { exact: true })).toBeVisible();
});

test("audio keeps playing on ordinary navigation and pauses when opening Quran", async ({ page }) => {
  await page.goto("/audio");
  await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();

  const player = page.getByTestId("global-audio-player");
  const audio = player.locator("audio");
  await expect(player).toBeVisible();
  await expect(page.getByLabel("Режим повтора")).toBeHidden();
  const compactAudioPagePlayerBox = await player.boundingBox();
  expect(compactAudioPagePlayerBox).not.toBeNull();
  expect(compactAudioPagePlayerBox!.height).toBeLessThan(130);
  await expect(page.getByText("Воспроизводится", { exact: true })).toBeVisible();
  await audio.evaluate((element) => {
    (element as HTMLAudioElement).currentTime = 12.5;
  });

  await page.locator('.brand-link[href="/ru"]').click();

  await expect(page).toHaveURL("/ru");
  await expect(player).toBeVisible();
  const compactPlayerBox = await player.boundingBox();
  expect(compactPlayerBox).not.toBeNull();
  expect(compactPlayerBox!.height).toBeLessThan(130);
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();
  await expect(audio).toHaveAttribute("src", tracks[0].asset.url);
  expect(await audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(12.5);

  await page.locator('.app-menu a[href="/ru/quran"]').click();
  await expect(page).toHaveURL("/ru/quran");
  await expect(player.getByText("Пауза при переходе · позиция сохранена", { exact: true })).toBeVisible();
  expect(await audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(12.5);

  await audio.evaluate((element) => void (element as HTMLAudioElement).play());
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();
  await page.locator('.brand-link[href="/ru"]').click();
  await expect(page).toHaveURL("/ru");
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();

  await player.getByRole("button", { name: "Развернуть плеер", exact: true }).click();
  await expect(player.getByLabel("Режим повтора")).toBeVisible();
  expect((await player.boundingBox())!.height).toBeGreaterThan(200);
  await expect(player.getByRole("link", { name: "Открыть аудио", exact: true })).toHaveCount(0);

  await player.getByRole("button", { name: "Свернуть плеер", exact: true }).click();
  await expect.poll(async () => (await player.boundingBox())!.height).toBeLessThan(130);
  await expect(player.getByRole("link", { name: "Открыть аудио", exact: true })).toBeVisible();

  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();
});

test("global recitation and Dua audio take turns without overlapping", async ({ page }) => {
  // Keep the Dua media request pending: an empty or aborted body makes Chromium
  // fire a trusted media error right after the mocked play(), which resets the
  // Dua button and races the assertions below.
  await page.route("**/audio/ar/1.mp3", () => {});
  await page.goto("/audio");
  await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();

  const player = page.getByTestId("global-audio-player");
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();
  await page.locator('.app-menu a[href="/ru/dua"]').click();
  await expect(page).toHaveURL("/ru/dua");
  await expect(player.getByText("Пауза при переходе · позиция сохранена", { exact: true })).toBeVisible();

  await page.locator(".dua-topic-card").click();
  await expect(page).toHaveURL("/ru/dua/topics/sleep");
  // The topic lists its chapters; a chapter reads as cards with their audio.
  await page.locator(".dua-chapter-row").first().click();
  await expect(page).toHaveURL("/ru/dua/hisn-al-muslim/categories/waking-up");
  const duaAudio = page.locator("audio.dua-audio");
  const duaButton = page.locator(".dua-action-play").first();
  await duaButton.click();
  await expect(duaAudio).toHaveAttribute(
    "src",
    "https://www.hisnmuslim.com/audio/ar/1.mp3",
  );
  await duaAudio.evaluate((element) => void (element as HTMLAudioElement).play());
  await expect(duaButton).toHaveAccessibleName("Приостановить аудио");
  await expect(player.getByText("Воспроизводится", { exact: true })).toHaveCount(0);

  const globalAudio = player.locator("audio");
  await globalAudio.evaluate((element) => void (element as HTMLAudioElement).play());
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();
  await expect(duaButton).toHaveAccessibleName("Прослушать ду’а");

  await duaButton.click();
  await expect(duaButton).toHaveAccessibleName("Приостановить аудио");
  await expect(player.getByText("Воспроизводится", { exact: true })).toHaveCount(0);
});

test("a course lesson video and the recitation take turns", async ({ page }) => {
  await page.goto("/audio");
  await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();
  const player = page.getByTestId("global-audio-player");
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();

  // Courses are not a reading section: the recitation goes on until the video starts.
  await page.locator('.app-menu a[href="/ru/courses"]').click();
  await page.locator('.courses-grid a[href="/ru/courses/ramadan"]').click();
  await page.locator('.course-lesson-card[href="/ru/courses/ramadan/namerenie"]').click();
  await expect(page).toHaveURL("/ru/courses/ramadan/namerenie");
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();

  const lessonVideo = page.getByTestId("lesson-video");
  await lessonVideo.getByRole("button").click();
  const video = lessonVideo.locator("video");
  await video.evaluate((element) => {
    element.addEventListener("pause", () => element.setAttribute("data-paused-by-test", "true"));
    void (element as HTMLVideoElement).play();
  });
  await expect(player.getByText("Воспроизводится", { exact: true })).toHaveCount(0);

  await player.locator("audio").evaluate((element) => void (element as HTMLAudioElement).play());
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();
  await expect(video).toHaveAttribute("data-paused-by-test", "true");
});

test("expanded player sound bars sway while the recitation plays and fade out otherwise", async ({ page }) => {
  await page.goto("/audio");
  await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();

  const player = page.getByTestId("global-audio-player");
  const audio = player.locator("audio");
  await expect(player.getByText("Воспроизводится", { exact: true })).toBeVisible();
  // The bars belong to the expanded player only.
  await expect(player.getByTestId("player-equalizer")).toHaveCount(0);

  await player.getByRole("button", { name: "Развернуть плеер", exact: true }).click();
  const equalizer = player.getByTestId("player-equalizer");
  const playStates = () => equalizer.evaluate((element) =>
    [...new Set(element.getAnimations({ subtree: true }).map((animation) => animation.playState))]);
  await expect.poll(() => equalizer.evaluate((element) => element.getAnimations({ subtree: true }).length))
    .toBe(9);
  await expect(equalizer).toHaveCSS("opacity", "1");
  await expect.poll(playStates).toEqual(["running"]);

  // As in the app: a 400 ms fade on pause, then the sway stops.
  await audio.evaluate((element) => (element as HTMLAudioElement).pause());
  await expect(equalizer).toHaveCSS("transition-duration", "0.4s");
  await expect(equalizer).toHaveCSS("opacity", "0");
  await expect.poll(playStates).toEqual(["paused"]);

  await audio.evaluate((element) => void (element as HTMLAudioElement).play());
  await expect(equalizer).toHaveCSS("opacity", "1");
  await expect.poll(playStates).toEqual(["running"]);
  await audio.evaluate((element) => element.dispatchEvent(new Event("waiting")));
  await expect(equalizer).toHaveCSS("opacity", "0");
  await expect.poll(playStates).toEqual(["paused"]);
  await audio.evaluate((element) => element.dispatchEvent(new Event("playing")));
  await expect(equalizer).toHaveCSS("opacity", "1");
  await expect.poll(playStates).toEqual(["running"]);

  await player.getByRole("button", { name: "Свернуть плеер", exact: true }).click();
  await expect(player.getByTestId("player-equalizer")).toHaveCount(0);
});

test.describe("sound bars with native media", () => {
  test.use({ nativeMedia: true });

  test("sound bars fade out when the next surah's file fails to load", async ({ page }) => {
    // The first surah is a real, decodable WAV; the second one is missing. Switching
    // calls load(), which drops the pending pause event, and the broken file never plays.
    const samples = 8_000 * 30;
    const wav = Buffer.alloc(44 + samples * 2);
    wav.write("RIFF", 0); wav.writeUInt32LE(wav.length - 8, 4); wav.write("WAVEfmt ", 8);
    wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
    wav.writeUInt32LE(8_000, 24); wav.writeUInt32LE(16_000, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
    wav.write("data", 36); wav.writeUInt32LE(samples * 2, 40);
    await page.route("https://audio.example.test/**", (route) => {
      if (route.request().url() === tracks[1].asset.url) return route.fulfill({ status: 404, body: "" });
      const range = /bytes=(\d+)-(\d*)/.exec(route.request().headers().range ?? "");
      const start = range ? Number(range[1]) : 0;
      const end = range?.[2] ? Math.min(Number(range[2]), wav.length - 1) : wav.length - 1;
      return route.fulfill({ status: range ? 206 : 200, contentType: "audio/wav",
        headers: { "Accept-Ranges": "bytes", ...(range ? { "Content-Range": `bytes ${start}-${end}/${wav.length}` } : {}) },
        body: wav.subarray(start, end + 1) });
    });
    await page.goto("/audio");
    await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();

    const player = page.getByTestId("global-audio-player");
    const audio = player.locator("audio");
    await expect.poll(() => audio.evaluate((element) => (element as HTMLAudioElement).paused)).toBe(false);
    await player.getByRole("button", { name: "Развернуть плеер", exact: true }).click();
    const equalizer = player.getByTestId("player-equalizer");
    const playStates = () => equalizer.evaluate((element) =>
      [...new Set(element.getAnimations({ subtree: true }).map((animation) => animation.playState))]);
    await expect(equalizer).toHaveCSS("opacity", "1");
    await expect.poll(playStates).toEqual(["running"]);

    // The expanded player covers the list, so the click goes to the button directly.
    await page.locator(".track-row").nth(1).getByRole("button", { name: "Слушать отсюда", exact: true })
      .dispatchEvent("click");
    await expect(audio).toHaveAttribute("src", tracks[1].asset.url);
    await expect.poll(() => audio.evaluate((element) => (element as HTMLAudioElement).error?.code)).toBe(4);
    await expect(audio).toHaveJSProperty("paused", true);
    await expect(equalizer).toHaveCSS("opacity", "0");
    await expect.poll(playStates).toEqual(["paused"]);
  });
});

test("persistent player is the app's mini player on phones and tablets and the dock on desktop", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 812 });
  await page.goto("/audio");
  await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();

  const bar = page.getByTestId("mobile-audio-player");
  const audio = bar.locator("audio");
  await expect(bar).toBeVisible();
  await expect(page.getByTestId("global-audio-player")).toHaveCount(0);
  await expect(audio).toHaveAttribute("src", tracks[0].asset.url);
  await unroll(bar);
  await expect(bar.getByRole("button", { name: "Поставить на паузу", exact: true })).toBeVisible();
  expect((await bar.boundingBox())!.height).toBe(66);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
    await page.evaluate(() => document.documentElement.clientWidth),
  );
  await audio.evaluate((element) => {
    (element as HTMLAudioElement).currentTime = 12.5;
  });

  await page.locator('.brand-link[href="/ru"]').click();
  await expect(page).toHaveURL("/ru");
  await expect(bar).toBeVisible();
  expect((await bar.boundingBox())!.y + 66)
    .toBeLessThanOrEqual((await page.locator(".mobile-navigation").boundingBox())!.y - 5);
  expect(await audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(12.5);

  // Tablets show the bottom navigation, so they get the bar as well.
  await page.setViewportSize({ width: 768, height: 1024 });
  await expect(bar).toBeVisible();
  expect((await bar.boundingBox())!.height).toBe(66);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(768);

  // The desktop dock takes over around the same <audio> element.
  await page.setViewportSize({ width: 900, height: 900 });
  const dock = page.getByTestId("global-audio-player");
  await expect(dock).toBeVisible();
  await expect(bar).toHaveCount(0);
  const dockAudio = dock.locator("audio");
  await expect(dockAudio).toHaveAttribute("src", tracks[0].asset.url);
  expect(await dockAudio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(12.5);
  const settingsButton = dock.getByRole("button", { name: "Повтор, диапазон и таймер", exact: true });
  const audioLink = dock.getByRole("link", { name: "Открыть аудио", exact: true });
  await expect(audioLink).toBeVisible();
  expect((await settingsButton.boundingBox())!.width).toBeGreaterThan(100);
  expect(Math.abs((await settingsButton.boundingBox())!.y - (await dockAudio.boundingBox())!.y)).toBeLessThan(12);
});

test("reader defaults to Mushaf, selects every fragment and starts ayah playback", async ({ page }) => {
  await page.goto("/quran?surah=6");
  await expect(page.getByRole("button", { name: /Мусхаф/ })).toHaveClass(/btn-primary/);

  const recitationSelect = page.getByLabel("Чтец Quran.Foundation");
  await expect(recitationSelect.locator("option")).toHaveCount(2);
  const ayahRegions = page.getByRole("button", { name: "Аят 6:2", exact: true });
  await expect(ayahRegions).toHaveCount(2);

  await ayahRegions.first().click();
  await expect(ayahRegions.first()).toHaveClass(/is-selected/);
  await expect(ayahRegions.nth(1)).toHaveClass(/is-selected/);

  await page.getByRole("button", { name: "▶ Аят 6:2", exact: true }).click();

  await expect(page.locator('[data-ayah-key="6:2"].is-playing')).toHaveCount(2);
  await expect(ayahRegions.first()).toHaveClass(/is-playing/);
  await expect(ayahRegions.nth(1)).toHaveClass(/is-playing/);
  await expect(page.locator(".mushaf-audio-now-playing audio[src]")).toHaveAttribute(
    "src",
    tracks[5].asset.url,
  );
  await expect(page.getByText(/Махер аль-Муайкли · Муратталь · аят 6:2/)).toBeVisible();
  await expect(page.getByText("Воспроизводится", { exact: true })).toBeVisible();
});

test.describe("a real audio file in the desktop Mushaf", () => {
  test.use({ nativeMedia: true });

  test("a finished ayah stops once and leaves the audio element at rest", async ({ page }) => {
    // Four seconds of silence: the ayah ends at 1 s, long before the file does.
    const samples = 8_000 * 4;
    const wav = Buffer.alloc(44 + samples * 2);
    wav.write("RIFF", 0); wav.writeUInt32LE(wav.length - 8, 4); wav.write("WAVEfmt ", 8);
    wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
    wav.writeUInt32LE(8_000, 24); wav.writeUInt32LE(16_000, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
    wav.write("data", 36); wav.writeUInt32LE(samples * 2, 40);
    await page.route("https://audio.example.test/**", (route) => {
      const range = /bytes=(\d+)-(\d*)/.exec(route.request().headers().range ?? "");
      const start = range ? Number(range[1]) : 0;
      const end = range?.[2] ? Math.min(Number(range[2]), wav.length - 1) : wav.length - 1;
      return route.fulfill({ status: range ? 206 : 200, contentType: "audio/wav",
        headers: { "Accept-Ranges": "bytes", ...(range ? { "Content-Range": `bytes ${start}-${end}/${wav.length}` } : {}) },
        body: wav.subarray(start, end + 1) });
    });
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const audio = layout.locator("audio");
    const ayah = layout.locator('[data-ayah-key="6:1"]').first();
    await ayah.click();
    await layout.getByRole("button", { name: "▶ Аят 6:1", exact: true }).click();
    await expect(ayah).toHaveClass(/is-playing/);

    await expect(ayah).not.toHaveClass(/is-playing/);
    await expect(audio).toHaveJSProperty("paused", true);
    await expect(audio).toHaveJSProperty("currentTime", 1);
    await expect(audio).toHaveJSProperty("seeking", false);
    // The seek that parks the sound at the ayah's end may still report itself; nothing seeks after it.
    const seeks = await audio.evaluate((element) => new Promise<number>((resolve) => {
      let count = 0;
      element.addEventListener("seeked", () => { count += 1; });
      setTimeout(() => resolve(count), 500);
    }));
    expect(seeks).toBeLessThanOrEqual(1);

    // The browser's own play button, on the audio element, reads the ayah again.
    await audio.evaluate((element) => (element as HTMLAudioElement).play());
    await expect(ayah).toHaveClass(/is-playing/);
    const resumedAt = await audio.evaluate((element) => (element as HTMLAudioElement).currentTime);
    expect(resumedAt).toBeLessThan(1);
    await expect(ayah).not.toHaveClass(/is-playing/);
    await expect(audio).toHaveJSProperty("currentTime", 1);
  });
});

test("Quran review deep link opens and highlights its first ayah", async ({ page }) => {
  await page.goto("/quran?surah=6&ayah=2");

  await expect(page.getByRole("button", { name: /Мусхаф/ })).toHaveClass(/btn-primary/);
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  const linkedAyah = page.getByRole("button", { name: "Аят 6:2", exact: true });
  await expect(linkedAyah).toHaveCount(2);
  await expect(linkedAyah.first()).toHaveClass(/is-selected/);
  await expect(linkedAyah.last()).toHaveClass(/is-selected/);
});

test("Mushaf page labels are Arabic, readable and clear of the lines", async ({ page }) => {
  const sheet = page.locator(".qf-mushaf-sheet");
  const header = sheet.locator(".qf-mushaf-page-header");
  const pageNumber = sheet.locator(".qf-mushaf-page-number");
  for (const viewport of [{ width: 1280, height: 720 }, { width: 375, height: 812 }]) {
    await page.setViewportSize(viewport);
    await page.goto("/ru/quran?surah=6");

    await expect(header).toHaveText("سورة الأنعامالجزء ١");
    await expect(pageNumber).toHaveText("١٢٨");
    for (const label of [header, pageNumber]) {
      const size = await label.evaluate((element) => parseFloat(getComputedStyle(element).fontSize));
      expect(size).toBeGreaterThanOrEqual(16);
      expect(size).toBeLessThanOrEqual(24);
    }
    // Text boxes, not the margin bands that hold them.
    const textBoxes = (labels: Locator) => labels.evaluateAll((elements) => elements.map((element) => {
      const range = document.createRange();
      range.selectNodeContents(element);
      const { left, top, bottom } = range.getBoundingClientRect();
      return { left, top, bottom };
    }));
    const [surah, juzLabel] = await textBoxes(header.locator("span"));
    const [number] = await textBoxes(pageNumber);
    // The surah sits on the right, as the Mushaf reads; both labels keep their distance.
    expect(surah.left).toBeGreaterThan(juzLabel.left);
    const lines = await sheet.locator(".qf-mushaf-line").evaluateAll((rows) =>
      rows.map((row) => row.getBoundingClientRect()).filter((row) => row.height > 0));
    expect(Math.min(...lines.map((row) => row.top)) - Math.max(surah.bottom, juzLabel.bottom)).toBeGreaterThanOrEqual(8);
    expect(number.top - Math.max(...lines.map((row) => row.bottom))).toBeGreaterThanOrEqual(8);
  }
});

test("legacy Quran bookmark deep link opens its saved Mushaf page", async ({ page }) => {
  await page.goto("/quran?page=128");

  await expect(page.getByRole("button", { name: /Мусхаф/ })).toHaveClass(/btn-primary/);
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
});

test("displayed source page saves canonical position before server debounce and restores it", async ({ page }) => {
  const storageKey = "iqro_quran_reading_position_v1:madani-hafs";
  await page.route("**/api/v1/quran/foundation/mushafs/5/pages/151", (route) =>
    route.fulfill({ json: { ...foundationPage(5, 151), verse_mapping: { "7": "1" },
      words: foundationPage(5, 151).words.filter((word) => word.verse_id === 1) } }),
  );
  await page.clock.install({ time: new Date("2026-08-28T08:00:00Z") });
  await page.goto("/ru/quran?surah=6");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  await page.clock.pauseAt(new Date("2026-08-28T09:00:00Z"));
  const pageJump = page.getByRole("spinbutton", { name: /Страница Мусхафа/ });
  await pageJump.fill("151");
  await pageJump.press("Enter");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "151");
  await expect.poll(() => page.evaluate((key) => JSON.parse(localStorage.getItem(key) || "null"), storageKey))
    .toMatchObject({ pageNumber: 151, surahNumber: 7, ayahNumber: 1 });
  await page.clock.resume();
  await page.goto("/ru");
  await page.goto("/ru/quran");
  await expect(pageJump).toHaveValue("151");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "151");
});

test("a turned Mushaf page that starts a quarter announces it and tints its ayah", async ({ page }) => {
  // The half of hizb 14 starts at 7:1, on page 151; the page it opens on starts none.
  await page.route("**/api/v1/quran/editions/madani-hafs/rub-el-hizb", (route) => route.fulfill({ json: [{
    ...rubElHizb[54],
    start_ayah: { id: ayahs[0].id, surah: 7, number: 1 },
    start_page: 151,
    end_page: 152,
  }] }));
  await page.route("**/api/v1/quran/foundation/mushafs/5/pages/151", (route) =>
    route.fulfill({ json: { ...foundationPage(5, 151), verse_mapping: { "7": "1" },
      words: foundationPage(5, 151).words.filter((word) => word.verse_id === 1) } }),
  );
  await page.goto("/ru/quran?surah=6");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  const mark = page.getByTestId("quran-quarter-mark");
  await expect(mark).toHaveCount(0);

  const pageJump = page.getByRole("spinbutton", { name: /Страница Мусхафа/ });
  await pageJump.fill("151");
  await pageJump.press("Enter");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "151");
  await expect(page.getByRole("status").filter({ hasText: "½ Хизб 14" })).toBeVisible();
  await expect(mark.locator("img")).toHaveAttribute("src", "/iqro-wax-seal-128.webp");
  await expect(page.locator(".qf-mushaf-ayah-fragment.is-marked")).not.toHaveCount(0);
  // The pill and the tint go by themselves and never take a tap.
  expect(await mark.evaluate((element) => getComputedStyle(element.parentElement!).pointerEvents)).toBe("none");
  await expect(mark).toHaveCount(0, { timeout: 5_000 });
  await expect(page.locator(".qf-mushaf-ayah-fragment.is-marked")).toHaveCount(0);

  // Leaving the page and coming back announces the quarter again.
  await pageJump.fill("128");
  await pageJump.press("Enter");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  await expect(mark).toHaveCount(0);
  await pageJump.fill("151");
  await pageJump.press("Enter");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "151");
  await expect(page.getByRole("status").filter({ hasText: "½ Хизб 14" })).toBeVisible();
  // Over the text, a fifth of the window up. The region, not the pill,
  // which slides in and out.
  const bottom = await mark.evaluate((element) => element.parentElement!.getBoundingClientRect().bottom);
  const height = page.viewportSize()!.height;
  expect(height - bottom).toBeGreaterThanOrEqual(height * 0.2 - 1);
});

test("after-prayer reader resumes the Mushaf and saves the actual page count once", async ({ page }) => {
  let checkInPayload: Record<string, unknown> | null = null;
  const automaticSessionPayloads: Record<string, unknown>[] = [];
  const session = {
    token_type: "Bearer",
    access_token: "after-prayer-access-token",
    expires_in: 900,
    access_expires_at: "2026-08-28T12:15:00Z",
    user: {
      id: "00000000-0000-7000-8000-000000000611",
      status: "active",
      preferred_locale: "ru",
      email: "reader@example.com",
      deletion_requested_at: null,
      deletion_scheduled_for: null,
    },
    device: {
      id: "00000000-0000-7000-8000-000000000612",
      platform: "web",
      locale: "ru",
      app_version: "1.0.0",
      bootstrap_generation: 1,
    },
  };
  const position = {
    id: "00000000-0000-7000-8000-000000000613",
    edition_code: "madani-hafs",
    page_number: 128,
    ayah: { id: ayahs[0].id, surah_number: 6, ayah_number: 1 },
    progress_percent: "21.19",
    revision: 3,
    last_read_at: "2026-08-28T09:00:00Z",
    client_updated_at: "2026-08-28T09:00:00Z",
  };

  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ json: session }));
  await page.route("**/api/v1/me/reading-position/madani-hafs", async (route) => {
    if (route.request().method() === "GET") {
      return route.fulfill({ json: position });
    }
    const payload = route.request().postDataJSON() as Record<string, unknown>;
    return route.fulfill({ json: { ...position, ...payload, revision: 4 } });
  });
  await page.route("**/api/v1/me/prayer-reading-check-ins", (route) => {
    checkInPayload = route.request().postDataJSON() as Record<string, unknown>;
    return route.fulfill({
      status: 201,
      json: {
        id: checkInPayload.id,
        prayer: checkInPayload.prayer,
        local_date: checkInPayload.local_date,
        timezone_name: checkInPayload.timezone_name,
        pages: checkInPayload.amount,
        metric: checkInPayload.metric, amount: String(checkInPayload.amount),
        reading_session_id: checkInPayload.session_id,
        revision: 1,
        client_updated_at: checkInPayload.client_updated_at,
        device_id: session.device.id,
        created_at: "2026-08-28T09:10:00Z",
        updated_at: "2026-08-28T09:10:00Z",
      },
    });
  });
  await page.route("**/api/v1/me/reading-sessions/automatic", (route) => {
    automaticSessionPayloads.push(route.request().postDataJSON() as Record<string, unknown>);
    return route.fulfill({ status: 201, json: {} });
  });

  await page.clock.install({ time: new Date("2026-08-28T09:00:00Z") });
  await page.clock.pauseAt(new Date("2026-08-28T09:00:01Z"));
  await page.goto(
    "/quran?surah=6&mode=after-prayer&prayer=fajr&prayer_date=2026-08-28"
      + "&prayer_timezone=Europe%2FIstanbul&prayer_target=2&prayer_credited=0",
  );

  const guided = page.getByTestId("prayer-reading-session");
  await expect(guided.getByRole("heading", { name: "После намаза Фаджр" })).toBeVisible();
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  await expect(guided.getByLabel("Прочитано — стр.")).toHaveValue("1");
  await expect(guided.getByTestId("prayer-reading-active-time")).toContainText("0:00");
  await page.clock.runFor(60_000);
  await expect(guided.getByTestId("prayer-reading-active-time")).toContainText("1:00");
  expect(automaticSessionPayloads).toHaveLength(0);
  await guided.getByLabel("Прочитано — стр.").fill("3");
  await guided.getByRole("button", { name: "Завершить и сохранить" }).click();

  await expect(guided.getByText("Сохранено: 3 стр. после намаза Фаджр.")).toBeVisible();
  expect(checkInPayload).toMatchObject({
    prayer: "fajr",
    local_date: "2026-08-28",
    timezone_name: "Europe/Istanbul",
    metric: "pages", amount: 3,
  });
  expect(automaticSessionPayloads).toHaveLength(0);
  await page.clock.runFor(60_000);
  expect(automaticSessionPayloads).toHaveLength(0);

  await page.setViewportSize({ width: 320, height: 760 });
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
    await page.evaluate(() => document.documentElement.clientWidth),
  );
});

test("mushaf switcher renders all supported Quran.Foundation font variants", async ({ page }) => {
  await page.goto("/quran?surah=6");
  await page.getByRole("button", { name: /Мусхаф/ }).click();

  const variant = page.getByLabel("Вариант Мусхафа");
  await expect(variant.locator("option")).toHaveCount(3);
  await expect(variant.locator("option")).toHaveText([
    "QCF V2 · Hafs",
    "KFGQPC HAFS · Hafs",
    "QCF V4 Tajweed · Hafs",
  ]);

  for (const sourceId of ["1", "5", "19"]) {
    await variant.selectOption(sourceId);
    const view = page.locator(`.qf-mushaf-view[data-mushaf-id="${sourceId}"]`);
    await expect(view).toHaveAttribute("data-page-number", "128");
    await expect(view).toHaveAttribute("data-font-status", "ready");
    const sheet = view.locator(".qf-mushaf-sheet");
    await expect(sheet).toHaveAttribute("dir", "rtl");
    await expect(sheet).toHaveAttribute("lang", "ar");
    await expect(sheet).toHaveAttribute("translate", "no");
    await expect(sheet.locator(".qf-mushaf-line")).toHaveCount(2);
    await expect(sheet.locator('.qf-mushaf-line[data-line-number="3"]'))
      .toHaveAttribute("data-display-line-number", "3");
    await expect(sheet.locator('.qf-mushaf-line[data-line-number="4"]'))
      .toHaveAttribute("data-display-line-number", "4");
    await expect(view.getByText("سُورَةُ الأنعام", { exact: true })).toBeVisible();
    await expect(view.getByText("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ", { exact: true })).toBeVisible();
    const secondAyahWords = view.getByRole("button", { name: "Аят 6:2", exact: true });
    await expect(secondAyahWords).toHaveCount(2);
    await secondAyahWords.first().click();
    await expect(secondAyahWords.first()).toHaveClass(/is-selected/);
    await expect(secondAyahWords.last()).toHaveClass(/is-selected/);
    if (sourceId === "5") {
      await expect(sheet.locator('.qf-mushaf-line[data-line-number="4"] .qf-mushaf-word'))
        .toHaveText(["ٱلَّذِى", "خَلَقَكُم", "٢"]);
    }
  }

  await page.reload();
  const restoredVariant = page.getByLabel("Вариант Мусхафа");
  await expect(restoredVariant).toHaveValue("19");
  await page.getByRole("button", { name: /Мусхаф/ }).click();
  await expect(page.locator('.qf-mushaf-view[data-mushaf-id="19"]')).toHaveAttribute(
    "data-page-number",
    "128",
  );

  await restoredVariant.selectOption("5");
  await page.reload();
  await expect(page.getByLabel("Вариант Мусхафа")).toHaveValue("5");
  await page.getByRole("button", { name: /Мусхаф/ }).click();
  await expect(page.locator(".qf-mushaf-view")).toBeVisible();
});

const tajweedTexts = (ru: string, en: string) => ({ ru, en, ar: en, tr: en });
const tajweedReference = {
  version: "test",
  review_status: "pending_teacher_review",
  languages: ["ru", "en", "ar", "tr"],
  families: [
    { code: "madd", color: "#FF7B00", name: tajweedTexts("Удлинения", "Lengthening"), summary: tajweedTexts("тянуть звук", "hold the sound") },
    { code: "qalqalah", color: "#2FADFF", name: tajweedTexts("Отскок", "Bounce"), summary: tajweedTexts("буква с лёгким эхом", "a light echo") },
    { code: "silent", color: "#A3A5A5", name: tajweedTexts("Не читается", "Not pronounced"), summary: tajweedTexts("букву пропускаем", "skip the letter") },
  ],
  rules: [
    {
      code: "idgham_wo_ghunnah",
      arabic_name: "الإدغام بغير غنة",
      color: "#A3A5A5",
      family: "silent",
      counts: [],
      simple_name: tajweedTexts("Нун не читается", "Noon is not read"),
      simple_how: tajweedTexts("Пропустите нун.", "Skip the noon."),
      name: tajweedTexts("Идгам без гунны", "Idgham without ghunnah"),
      why: tajweedTexts("Нун с сукуном перед ل или ر.", "A noon with sukun before ل or ر."),
      how: tajweedTexts("Сразу читайте удвоенную ل.", "Go straight to a doubled ل."),
      variants: [],
    },
    {
      code: "qalaqah",
      arabic_name: "القلقلة",
      color: "#2FADFF",
      family: "qalqalah",
      counts: [],
      simple_name: tajweedTexts("Отскок", "Bounce"),
      simple_how: tajweedTexts("Произнесите с отскоком.", "Say it with a bounce."),
      name: tajweedTexts("Калькаля", "Qalqalah"),
      why: tajweedTexts("Буква калькали с сукуном.", "A qalqalah letter with sukun."),
      how: tajweedTexts("Лёгкий отскок.", "A light bounce."),
      variants: [{
        code: "stop",
        simple_name: tajweedTexts("Отскок при остановке", "Bounce at a stop"),
        simple_how: tajweedTexts("При остановке — отчётливый отскок.", "A clear bounce at a stop."),
        name: tajweedTexts("при остановке", "when stopping"),
        why: tajweedTexts("Буква в конце слова.", "The letter ends the word."),
        how: tajweedTexts("Отскок отчётливее.", "A clearer bounce."),
      }],
    },
    {
      code: "madda_normal",
      arabic_name: "المد الطبيعي",
      color: "#CE9E00",
      family: "madd",
      counts: [2],
      simple_name: tajweedTexts("Короткое удлинение", "Short lengthening"),
      simple_how: tajweedTexts("Тяните на 2 счёта.", "Hold for 2 counts."),
      name: tajweedTexts("Мадд табии", "Natural madd"),
      why: tajweedTexts("Буква мадда.", "A madd letter."),
      how: tajweedTexts("2 хараката.", "2 counts."),
      variants: [{
        code: "silah_sughra",
        simple_name: tajweedTexts("Короткое удлинение в окончании", "Short lengthening of the ending"),
        simple_how: tajweedTexts("Читаете дальше — тяните на 2 счёта.", "Reading on, hold for 2 counts."),
        name: tajweedTexts("Мадд силя сугра", "Minor silah"),
        why: tajweedTexts("Хаъ местоимения между огласованными буквами.", "The pronoun ha."),
        how: tajweedTexts("2 хараката при слитном чтении.", "2 counts when reading on."),
      }],
    },
  ],
};

// 112:4 markup on the fixture page: the idgham runs from word 3 into word 4.
const tajweedPage128 = {
  page_number: 128,
  rules: ["idgham_wo_ghunnah", "qalaqah", "madda_normal"],
  ayahs: [
    {
      verse_key: "6:1", surah_number: 6, ayah_number: 1, page_number: 128, rules: ["qalaqah"],
      words: [{ position: 1, text: "أَحَدُۢ", rules: [{ code: "qalaqah", start: 4, end: 5, variant: "stop" }] }],
    },
    {
      verse_key: "6:2", surah_number: 6, ayah_number: 2, page_number: 128,
      rules: ["idgham_wo_ghunnah", "madda_normal"],
      words: [
        { position: 3, text: "يَكُن", rules: [{ code: "idgham_wo_ghunnah", start: 3, end: 5, joins_next: true }] },
        {
          position: 4,
          text: "لَّهُۥ",
          rules: [
            { code: "idgham_wo_ghunnah", start: 0, end: 1, joins_previous: true },
            { code: "madda_normal", start: 5, end: 6, variant: "silah_sughra" },
          ],
        },
      ],
    },
  ],
  source: foundationMushafs[2].source,
};

async function installTajweedMocks(page: Page) {
  await page.addInitScript(() => localStorage.setItem("iqro_quran_mushaf_variant_v1", "19"));
  await page.route("**/api/v1/quran/tajweed/**", (route) => {
    const path = new URL(route.request().url()).pathname;
    if (path === "/api/v1/quran/tajweed/rules") return route.fulfill({ json: tajweedReference });
    if (path === "/api/v1/quran/tajweed/pages/128") return route.fulfill({ json: tajweedPage128 });
    // Once imported, every Mushaf page has markup; a 404 would mean none is imported.
    const pageNumber = Number(path.split("/").at(-1));
    return route.fulfill({ json: { ...tajweedPage128, page_number: pageNumber, rules: [], ayahs: [] } });
  });
  await page.route(`**/api/v1/recitations/${recitation.id}/ayahs/6/2`, (route) => route.fulfill({
    json: {
      track: tracks[5],
      segment: {
        ayah_id: ayahs[1].id,
        surah_number: 6,
        ayah_number: 2,
        start_ms: 1_000,
        end_ms: 2_000,
        words: [[3, 1_000, 1_400], [4, 1_400, 1_900]],
      },
    },
  }));
}

test("tajweed Mushaf explains a tapped word, its letters and its sound", async ({ page }) => {
  await installTajweedMocks(page);
  await page.goto("/ru/quran?surah=6");
  const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
  await expect(view).toHaveAttribute("data-font-status", "ready");
  const legend = page.getByTestId("tajweed-legend");
  // A section per family with its plain line; a chip names its rule plainly and counts its places.
  await expect(legend.getByRole("heading")).toHaveText([
    "Удлинения — тянуть звук", "Отскок — буква с лёгким эхом", "Не читается — букву пропускаем",
  ]);
  await expect(legend.locator(".tajweed-chip-name")).toHaveText(["Короткое удлинение", "Отскок", "Нун не читается"]);
  await expect(legend.locator(".tajweed-chip-count")).toHaveText(["1", "1", "1"]);
  await expect(legend.getByRole("radio", { name: "Простые" })).toBeChecked();

  await view.locator('.qf-mushaf-word.has-tajweed[data-word-position="3"]').click();
  await expect(view.getByRole("button", { name: "Аят 6:2", exact: true }).first()).toHaveClass(/is-selected/);
  const card = page.getByRole("dialog", { name: "В этом слове 1 правило" });
  await expect(card).toBeVisible();
  const idgham = card.locator('.tajweed-rule[data-rule="idgham_wo_ghunnah"]');
  // How to read comes first and large; the family is named; the term is small print below.
  await expect(idgham.locator(".tajweed-rule-family")).toHaveText("Не читается");
  const how = idgham.getByText("Пропустите нун.");
  const term = idgham.getByRole("heading", { name: "Идгам без гунны · الإدغام بغير غنة" });
  await expect(how).toBeVisible();
  expect((await how.boundingBox())!.y).toBeLessThan((await term.boundingBox())!.y);
  expect(await how.evaluate((element) => parseFloat(getComputedStyle(element).fontSize)))
    .toBeGreaterThan(await term.evaluate((element) => parseFloat(getComputedStyle(element).fontSize)));
  // The card is tinted with the colour the letters have in the Mushaf.
  expect(await idgham.evaluate((element) => getComputedStyle(element).getPropertyValue("--tajweed-color"))).toBe("#A3A5A5");
  // Only lengthenings have duration dots.
  await expect(idgham.locator(".tajweed-counts")).toHaveCount(0);
  // The reason is folded until asked for.
  const why = idgham.getByRole("button", { name: "Почему здесь" });
  await expect(why).toHaveAttribute("aria-expanded", "false");
  await expect(idgham.locator(".tajweed-letters")).toHaveCount(0);
  await why.click();
  await expect(why).toHaveAttribute("aria-expanded", "true");
  // Zero-width joiners keep the coloured letters connected; the words are unchanged.
  expect((await idgham.locator(".tajweed-letters").textContent())?.replaceAll("\u200d", "")).toBe("يَكُن لَّهُۥ");
  await expect(idgham.getByText("Нун с сукуном перед ل или ر.")).toBeVisible();
  await expect(idgham.getByText("Как читать — подробно")).toBeVisible();
  await expect(idgham.getByText("Сразу читайте удвоенную ل.")).toBeVisible();
  await expect(card.getByText("Пояснения проходят проверку у преподавателя таджвида.")).toBeVisible();
  // Listening and «Select from here» come before the explanations.
  const actions = card.locator(".tajweed-word-actions");
  expect((await actions.boundingBox())!.y).toBeLessThan((await idgham.boundingBox())!.y);
  await expect(actions.getByTestId("tajweed-select-from")).toHaveText("Выделить отсюда");

  const slow = card.getByRole("button", { name: "Медленнее, 0,75×" });
  await slow.click();
  await expect(slow).toHaveAttribute("aria-pressed", "true");
  await card.getByRole("button", { name: "Прослушать фрагмент" }).click();
  await expect(card.getByRole("button", { name: "Остановить" })).toBeVisible();
  expect(await card.locator("audio").evaluate((audio: HTMLAudioElement) => ({
    rate: audio.playbackRate,
    start: audio.currentTime,
    src: audio.getAttribute("src"),
  }))).toEqual({ rate: 0.75, start: 1, src: tracks[5].asset.url });

  await page.keyboard.press("Escape");
  await expect(card).toHaveCount(0);
  await expect(view.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"]').first()).toBeFocused();

  // The second word shows the same idgham and its own silah: a card each.
  await view.locator('.qf-mushaf-word.has-tajweed[data-word-position="4"]').click();
  const twoRules = page.getByRole("dialog", { name: "В этом слове 2 правила" });
  const madd = twoRules.locator('.tajweed-rule[data-rule="madda_normal"]');
  await expect(madd.getByRole("heading", { name: "Мадд табии · Мадд силя сугра" })).toBeVisible();
  await expect(madd.getByText("Читаете дальше — тяните на 2 счёта.")).toBeVisible();
  // A lengthening shows its counts as dots: two of six filled.
  await expect(madd.getByRole("img", { name: "Счётов: 2" })).toBeVisible();
  await expect(madd.locator('.tajweed-counts i[data-dot="full"]')).toHaveCount(2);
  await expect(madd.locator(".tajweed-counts i")).toHaveCount(6);
  await twoRules.locator('.tajweed-rule[data-rule="idgham_wo_ghunnah"]').getByRole("button", { name: "Почему здесь" }).click();
  expect((await twoRules.locator('.tajweed-rule[data-rule="idgham_wo_ghunnah"] .tajweed-letters').textContent())
    ?.replaceAll("\u200d", "")).toBe("يَكُن لَّهُۥ");
  await page.keyboard.press("Escape");

  await legend.getByRole("button", { name: "Отскок" }).click();
  const ruleCard = page.getByRole("dialog", { name: "Отскок" });
  await expect(ruleCard.getByText("Произнесите с отскоком.")).toBeVisible();
  await expect(ruleCard.getByText("Где на этой странице")).toBeVisible();
  await ruleCard.getByRole("button", { name: "Когда действует" }).click();
  await expect(ruleCard.getByText("Буква калькали с сукуном.")).toBeVisible();
  await ruleCard.getByRole("button", { name: /6:1/ }).click();
  const wordCard = page.getByRole("dialog", { name: "В этом слове 1 правило" });
  await expect(wordCard.getByRole("heading", { name: "Калькаля · при остановке" })).toBeVisible();
  await expect(wordCard.getByText("При остановке — отчётливый отскок.")).toBeVisible();
  await wordCard.getByRole("button", { name: "Почему здесь" }).click();
  await expect(wordCard.getByText("Буква в конце слова.")).toBeVisible();

  // «Термины» renames the chips and turns the card over; the choice is remembered.
  await wordCard.getByRole("radio", { name: "Термины" }).click();
  const qalqalah = wordCard.locator('.tajweed-rule[data-rule="qalaqah"]');
  expect((await qalqalah.locator(".tajweed-rule-name").boundingBox())!.y)
    .toBeLessThan((await qalqalah.getByText("При остановке — отчётливый отскок.").boundingBox())!.y);
  await expect(legend.locator(".tajweed-chip-name")).toHaveText(["Мадд табии", "Калькаля", "Идгам без гунны"]);
  expect(await page.evaluate(() => localStorage.getItem("iqro_tajweed_names_v1"))).toBe("terms");
  // No voice has word timings for 6:1: the button stays, disabled, and says why.
  await expect(wordCard.getByTestId("tajweed-listen")).toBeDisabled();
  await expect(wordCard.getByTestId("tajweed-audio-unavailable")).toBeVisible();
  // A tap on the shade around the card closes it.
  await page.mouse.click(4, 4);
  await expect(wordCard).toHaveCount(0);

  // Every coloured word of the page has its listen button, for a rule inside
  // one word (qalqala, madd) and one across two (idgham).
  const coloured = view.locator(".qf-mushaf-word.has-tajweed");
  const anyCard = page.getByTestId("tajweed-card");
  for (let index = 0; index < await coloured.count(); index += 1) {
    await coloured.nth(index).click();
    await expect(anyCard.getByTestId("tajweed-listen")).toBeVisible();
    await expect(anyCard.locator('[data-testid="tajweed-listen"]:enabled, [data-testid="tajweed-audio-unavailable"]').first()).toBeVisible();
    await page.keyboard.press("Escape");
    await expect(anyCard).toHaveCount(0);
  }

  // «Select from here» closes the card and selects its word.
  await view.locator('.qf-mushaf-word.has-tajweed[data-word-position="3"]').click();
  await card.getByTestId("tajweed-select-from").click();
  await expect(card).toHaveCount(0);
  await expect(page.getByTestId("word-range-title")).toHaveText("6:2, слово 3");
});

test("word selection plays the selected words of the Mushaf and of the text", async ({ page }) => {
  await installTajweedMocks(page);
  await page.goto("/ru/quran?surah=6");
  const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
  await expect(view).toHaveAttribute("data-font-status", "ready");

  // A double click selects one word, Shift+click extends the selection to another.
  await view.locator('[data-word-key="6:2:3"]').dblclick();
  const bar = page.getByTestId("word-range-bar");
  await expect(bar.getByTestId("word-range-title")).toHaveText("6:2, слово 3");
  await expect(bar.getByTestId("word-range-play")).toHaveAccessibleName("Прослушать слово");
  await expect(bar.getByTestId("word-range-play")).toHaveText(/Слово/);
  await view.locator('[data-word-key="6:2:4"]').click({ modifiers: ["Shift"] });
  await expect(bar.getByTestId("word-range-title")).toHaveText("6:2, слово 3 — 6:2, слово 4");
  await expect(view.locator(".is-word-selected")).toHaveCount(2);
  await expect(view.locator('[data-word-key="6:2:3"] .word-range-handle.is-start')).toHaveCount(1);
  await expect(view.locator('[data-word-key="6:2:4"] .word-range-handle.is-end')).toHaveCount(1);

  await bar.getByTestId("word-range-play").click();
  // The clip starts with the first word, in the surah track.
  expect(await bar.locator("audio").evaluate((audio: HTMLAudioElement) => ({
    start: audio.currentTime,
    src: audio.getAttribute("src"),
  }))).toEqual({ start: 1, src: tracks[5].asset.url });
  // One button goes 1× → 3× → ∞.
  await bar.getByTestId("word-range-repeat").click();
  await expect(bar.getByTestId("word-range-repeat")).toHaveAccessibleName("Повтор: 3 раза");
  await expect(bar.getByTestId("word-range-repeat")).toHaveText("3×");

  // «⋯» opens the first ayah's actions; the words stay selected.
  await bar.getByTestId("word-range-more").click();
  await expect(page.getByTestId("mushaf-ayah-actions")).toContainText("Аят 6:2");
  await expect(view.locator(".is-word-selected")).toHaveCount(2);

  // Escape clears it, as a click beside it does.
  await page.keyboard.press("Escape");
  await expect(bar).toHaveCount(0);
  await expect(view.locator(".is-word-selected")).toHaveCount(0);

  // A reciter without the words' timings says why nothing plays.
  await view.locator('[data-word-key="6:1:1"]').dblclick();
  await expect(bar.getByTestId("word-range-unavailable")).toBeVisible();
  await expect(bar.getByTestId("word-range-play")).toBeDisabled();
  await page.keyboard.press("Escape");

  await page.getByRole("button", { name: "Тафсир", exact: true }).first().click();
  const text = page.locator(".quran-content-surface");
  await text.locator('.quran-word[data-word-key="6:2:1"]').dblclick();
  await text.locator('.quran-word[data-word-key="6:2:3"]').click({ modifiers: ["Shift"] });
  await expect(bar.getByTestId("word-range-title")).toHaveText("6:2, слово 1 — 6:2, слово 3");
  await expect(bar).toContainText("Слов: 3");
});

test("words the chosen reciter has no timings of play in the teaching al-Husary", async ({ page }) => {
  await installTajweedMocks(page);
  // The catalog also holds al-Husary's Muallim; only it has the words of 6:2.
  const teaching = { ...alternateRecitation, id: "00000000-0000-7000-8000-000000001012", code: "qf-12-muallim-01a15bc65dc9", style: "muallim" };
  await page.route("**/api/v1/recitations?**", (route) => route.fulfill({
    json: paginated([...recitationsMatching(new URL(route.request().url()).searchParams), teaching]),
  }));
  await page.route(`**/api/v1/recitations/${recitation.id}/ayahs/6/2`, (route) => route.fulfill({
    json: { track: tracks[5], segment: { ayah_id: ayahs[1].id, surah_number: 6, ayah_number: 2, start_ms: 1_000, end_ms: 2_000, words: [] } },
  }));
  await page.route(`**/api/v1/recitations/${teaching.id}/ayahs/6/2`, (route) => route.fulfill({
    json: {
      track: alternateTracks[5],
      segment: { ayah_id: ayahs[1].id, surah_number: 6, ayah_number: 2, start_ms: 3_000, end_ms: 5_000, words: [[3, 3_000, 3_600], [4, 3_600, 4_400]] },
    },
  }));
  // The visitor picked the reciter without word timings for the Mushaf.
  await page.addInitScript(({ recitationId, reciterId }) => localStorage.setItem(
    "quran_reciter_preference_v2:mushaf",
    JSON.stringify({ personKey: "chosen", reciterId, recitationId, style: "murattal" }),
  ), { recitationId: recitation.id, reciterId: recitation.reciter.id });
  await page.goto("/ru/quran?surah=6");
  const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
  await expect(view).toHaveAttribute("data-font-status", "ready");

  await view.locator('[data-word-key="6:2:3"]').dblclick();
  await view.locator('[data-word-key="6:2:4"]').click({ modifiers: ["Shift"] });
  const bar = page.getByTestId("word-range-bar");
  await expect(bar.getByTestId("word-range-play")).toBeEnabled();
  await expect(bar.getByTestId("word-range-unavailable")).toHaveCount(0);
  await bar.getByTestId("word-range-play").click();
  // Whose voice it is shows while it sounds.
  await expect(bar.getByTestId("word-range-teaching-voice")).toHaveText(
    /^Голос: .+, учебное чтение\. У выбранного чтеца нет разметки по словам\.$/,
  );
  // The clip is the teaching voice's surah track, from its first word.
  expect(await bar.locator("audio").evaluate((audio: HTMLAudioElement) => ({
    start: audio.currentTime,
    src: audio.getAttribute("src"),
  }))).toEqual({ start: 3, src: alternateTracks[5].asset.url });
});

test("where al-Husary's Muallim has no word timings his Murattal plays the words", async ({ page }) => {
  await installTajweedMocks(page);
  const teaching = { ...alternateRecitation, id: "00000000-0000-7000-8000-000000001012", code: "qf-12-muallim-01a15bc65dc9", style: "muallim" };
  await page.route("**/api/v1/recitations?**", (route) => route.fulfill({
    json: paginated([...recitationsMatching(new URL(route.request().url()).searchParams), teaching]),
  }));
  // The Muallim repeats words in 6:2, so it has no word timings there; his Murattal (qf-6) has them.
  await page.route(`**/api/v1/recitations/${teaching.id}/ayahs/6/2`, (route) => route.fulfill({
    json: { track: tracks[5], segment: { ayah_id: ayahs[1].id, surah_number: 6, ayah_number: 2, start_ms: 1_000, end_ms: 2_000, words: [] } },
  }));
  await page.route(`**/api/v1/recitations/${alternateRecitation.id}/ayahs/6/2`, (route) => route.fulfill({
    json: {
      track: alternateTracks[5],
      segment: { ayah_id: ayahs[1].id, surah_number: 6, ayah_number: 2, start_ms: 3_000, end_ms: 5_000, words: [[3, 3_000, 3_600], [4, 3_600, 4_400]] },
    },
  }));
  await page.addInitScript(({ recitationId, reciterId }) => localStorage.setItem(
    "quran_reciter_preference_v2:mushaf",
    JSON.stringify({ personKey: "chosen", reciterId, recitationId, style: "muallim" }),
  ), { recitationId: teaching.id, reciterId: teaching.reciter.id });
  await page.goto("/ru/quran?surah=6");
  const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
  await expect(view).toHaveAttribute("data-font-status", "ready");

  await view.locator('[data-word-key="6:2:3"]').dblclick();
  const bar = page.getByTestId("word-range-bar");
  await bar.getByTestId("word-range-play").click();
  await expect(bar.getByTestId("word-range-teaching-voice")).toHaveText(
    /^Голос: .+ · Муратталь\. У выбранного чтеца здесь нет разметки по словам\.$/,
  );
  expect(await bar.locator("audio").evaluate((audio: HTMLAudioElement) => ({
    start: audio.currentTime,
    src: audio.getAttribute("src"),
  }))).toEqual({ start: 3, src: alternateTracks[5].asset.url });
});

test.describe("text opened from the Mushaf", () => {
  test.use({ viewport: devices["Pixel 7"].viewport, userAgent: devices["Pixel 7"].userAgent,
    deviceScaleFactor: devices["Pixel 7"].deviceScaleFactor, isMobile: true, hasTouch: true });

  async function openTextAt(page: Page) {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    await view.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"]').first().click();
    await page.getByRole("toolbar").getByTestId("reader-open-text").click();
    const target = page.locator("#quran-ayah-6-2");
    await expect(target).toHaveClass(/is-navigation-target/);
    await expect.poll(async () => Math.round((await target.boundingBox())!.y)).not.toBeNaN();
    await page.waitForTimeout(300);
    return target;
  }
  // A translation arriving late makes the card above the ayah taller.
  const growCardAbove = (page: Page) => page.locator("#quran-ayah-6-1").evaluate((card) => {
    card.style.paddingBottom = "400px";
  });

  test("the ayah stays in view while the cards above it grow", async ({ page }) => {
    const target = await openTextAt(page);
    const before = (await target.boundingBox())!.y;
    await growCardAbove(page);
    await expect.poll(async () => Math.round((await target.boundingBox())!.y - before)).toBe(0);
  });

  test("a scroll the hold did not make lets go of the ayah", async ({ page }) => {
    const target = await openTextAt(page);
    // The page itself scrolls elsewhere — to a word for a selection, to an
    // ayah that starts playing — or the reader drags the scrollbar.
    // Measured in the same task as the scroll, before any frame can undo it.
    const scrolled = await target.evaluate((element) => {
      window.scrollBy({ top: -300, behavior: "instant" });
      return element.getBoundingClientRect().top;
    });
    await page.waitForTimeout(300);
    expect(Math.abs(await target.evaluate((element) => element.getBoundingClientRect().top) - scrolled)).toBeLessThan(2);
  });

  test("a reader who scrolls is left where they scrolled, not pulled back", async ({ page }) => {
    const target = await openTextAt(page);
    const anchor = (await target.boundingBox())!.y;
    // A finger scrolls the text on: the reader takes over.
    const session = await page.context().newCDPSession(page);
    await session.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: 200, y: 600 }] });
    for (let step = 1; step <= 12; step += 1) {
      await session.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x: 200, y: 600 - step * 25 }] });
      await page.waitForTimeout(16);
    }
    await session.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await session.detach();
    await page.waitForTimeout(600);
    const scrolled = (await target.boundingBox())!.y;
    expect(anchor - scrolled).toBeGreaterThan(100);
    await growCardAbove(page);
    await page.waitForTimeout(300);
    expect(Math.abs((await target.boundingBox())!.y - anchor)).toBeGreaterThan(100);
  });
});

test.describe("word selection on a phone", () => {
  test.use({ viewport: devices["Pixel 7"].viewport, userAgent: devices["Pixel 7"].userAgent,
    deviceScaleFactor: devices["Pixel 7"].deviceScaleFactor, isMobile: true, hasTouch: true });

  test("holding a word and moving the finger selects words and turns no page", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    const from = await view.locator('[data-word-key="6:2:3"]').boundingBox();
    const to = await view.locator('[data-word-key="6:2:1"]').boundingBox();
    const session = await page.context().newCDPSession(page);
    const point = (box: NonNullable<typeof from>) => [{ x: box.x + box.width / 2, y: box.y + box.height / 2 }];
    await session.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: point(from!) });
    // 0.3 s selects the word at once; no menu opens.
    await page.waitForTimeout(400);
    await expect(page.getByTestId("word-range-title")).toHaveText("6:2, слово 3");
    await session.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: point(to!) });
    // A loupe shows the word under the finger.
    await expect(page.locator(".word-range-loupe [data-word-key='6:2:1']")).toHaveCount(1);
    await session.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await expect(page.locator(".word-range-loupe")).toHaveCount(0);

    const bar = page.getByTestId("word-range-bar");
    await expect(bar.getByTestId("word-range-title")).toHaveText("6:2, слово 1 — 6:2, слово 3");
    await expect(page).toHaveURL(/surah=6/);
    await expect(view.locator(".qf-mushaf-page-number")).toHaveText("١٢٨");
  });

  // A finger moves in many small steps; one jump hides a gesture that a real
  // move loses to the page swipe or the scroll.
  async function finger(page: Page, from: { x: number; y: number }, to: { x: number; y: number }, holdMs = 0) {
    const session = await page.context().newCDPSession(page);
    await session.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [from] });
    if (holdMs) await page.waitForTimeout(holdMs);
    for (let step = 1; step <= 12; step += 1) {
      const point = { x: from.x + (to.x - from.x) * step / 12, y: from.y + (to.y - from.y) * step / 12 };
      await session.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [point] });
      await page.waitForTimeout(16);
    }
    await session.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await session.detach();
  }
  const centre = async (locator: Locator) => {
    const box = (await locator.boundingBox())!;
    return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
  };
  // The knob hangs under the handle's line; the touch target is around it.
  const knob = async (locator: Locator) => {
    const box = (await locator.boundingBox())!;
    return { x: box.x + box.width / 2, y: box.y + box.height + 8 };
  };
  // Pulls a handle by its knob until the knob sits under `word`, as a finger does.
  const pullHandle = async (page: Page, handle: Locator, word: Locator) => {
    const from = await knob(handle);
    const line = (await handle.boundingBox())!;
    const target = await centre(word);
    await finger(page, from, { x: target.x, y: target.y + from.y - (line.y + line.height / 2) });
  };

  test("the bar stands beside the selected words, never on them", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    const bar = page.getByTestId("word-range-bar");
    const clear = async (word: Locator) => {
      const [wordBox, barBox] = await Promise.all([word.boundingBox(), bar.boundingBox()]);
      return wordBox!.y + wordBox!.height <= barBox!.y || barBox!.y + barBox!.height <= wordBox!.y;
    };
    // The last word of the Mushaf page, at the bottom of the full-screen reader.
    const low = view.locator("[data-word-key]").last();
    await finger(page, await centre(low), await centre(low), 400);
    await expect(bar).toBeVisible();
    await expect.poll(() => clear(low)).toBe(true);
    await bar.getByTestId("word-range-clear").click();

    await page.getByRole("toolbar").getByRole("button", { name: "Настройки чтения", exact: true }).click();
    await page.getByRole("button", { name: "Тафсир", exact: true }).click();
    const word = page.locator('.quran-content-surface .quran-word[data-word-key="6:2:3"]');
    // The word sits at the bottom of the screen, where the bar will be.
    await word.evaluate((element) => element.scrollIntoView({ block: "end" }));
    await word.dblclick();
    await expect(bar).toBeVisible();
    await expect.poll(() => clear(word)).toBe(true);
  });

  test("the full-screen Mushaf opens the text of the same ayah", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    await view.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"]').first().click();
    await page.getByRole("toolbar").getByTestId("reader-open-text").click();
    const text = page.locator(".quran-content-surface");
    await expect(text.locator('.quran-word[data-word-key="6:2:1"]')).toBeVisible();
    await expect(page.locator("#quran-ayah-6-2")).toHaveClass(/is-navigation-target/);
    await expect(page.locator(".is-reader-immersive")).toHaveCount(0);
  });

  test("a swipe left on the text turns in its Mushaf page at the same ayah", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    await page.getByRole("toolbar").getByTestId("reader-open-text").click();
    const words = page.locator("#quran-ayah-6-2 .quran-arabic-text");
    await expect(words).toBeVisible();
    await words.scrollIntoViewIfNeeded();
    const box = (await words.boundingBox())!;
    const width = page.viewportSize()!.width;
    const y = box.y + box.height / 2;
    await finger(page, { x: width * 0.75, y }, { x: width * 0.25, y });
    await expect(page.locator(".mushaf-page-turn.is-from-text")).toHaveCount(1);
    await expect(view.getByRole("button", { name: "Аят 6:2", exact: true }).first()).toHaveClass(/is-selected/);
    // The sheet keeps its class once the swipe's moment is over: it turns no second time.
    await page.waitForTimeout(2500);
    await expect(page.locator(".mushaf-page-turn.is-from-text")).toHaveCount(1);
  });

  test("an ayah number, or «⋯» on the bar, opens the ayah's actions over the full-screen Mushaf", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    const actions = page.getByTestId("mushaf-ayah-actions");
    // The phone reader has the app's chrome: the surah and the bookmark on top,
    // the text, the page with its juz and the explicit hide button below.
    const top = page.locator(".reader-top");
    await expect(top).toContainText("6. Аль-Анам");
    await expect(top).toContainText("Мусхаф");
    await expect(top.getByRole("button", { name: "Выйти из читалки" })).toBeVisible();
    await expect(top.getByTestId("reader-bookmark")).toHaveAttribute("aria-pressed", "false");
    await expect(top.getByRole("button", { name: "Настройки чтения" })).toBeVisible();
    const row = page.locator(".reader-actions .reader-action-buttons");
    await expect(row.getByTestId("reader-open-text")).toHaveText("Тафсир");
    // The page scrubber: the page, seven marks around it, right to left like the book.
    const scrubber = row.getByTestId("reader-scrubber");
    await expect(scrubber).toContainText("Страница 128");
    await expect(scrubber.getByRole("button")).toHaveCount(7);
    await expect(scrubber.locator('[aria-current="page"]')).toHaveAttribute("aria-label", "Страница 128");
    const marks = await scrubber.getByRole("button").evaluateAll((buttons) => buttons
      .map((button) => ({ label: button.getAttribute("aria-label"), left: button.getBoundingClientRect().left }))
      .sort((a, b) => a.left - b.left)
      .map((button) => button.label));
    expect(marks[0]).toBe("Страница 131");
    expect(marks[6]).toBe("Страница 125");
    await expect(row.getByRole("button", { name: "Свернуть меню читалки" })).toBeVisible();
    await view.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"] .qf-mushaf-word.is-ayah-end').click();
    await expect(actions).toBeVisible();
    await expect(actions).toContainText("Аят 6:2");
    await expect(top).toContainText("Аят 6:2");
    // One menu, in the app's order: listen and the bookmark, the breakdown and
    // learning, repeat, the note, copy, sharing.
    await expect(actions.getByRole("button")).toHaveCount(11);
    const order = await actions.getByRole("button").evaluateAll((buttons) => buttons
      .map((button) => ({ text: (button.textContent ?? "").replace(/\s+/g, " ").trim(), box: button.getBoundingClientRect() }))
      .sort((a, b) => a.box.top - b.box.top || a.box.left - b.box.left)
      .map((button) => button.text));
    expect(order).toEqual([
      "Слушать", "Избранное", "Разбор таджвида", "Выучить", "Повторять выбранный аят",
      "✎ Заметка и выделение", "Копировать аят", "Поделиться", "Закладки", "Выберите Мусхаф", "✕",
    ]);
    const box = (await actions.boundingBox())!;
    expect(box.y).toBeGreaterThanOrEqual(0);
    expect(box.y + box.height).toBeLessThanOrEqual(page.viewportSize()!.height);
    // Copy puts the ayah's Arabic text on the clipboard and says so.
    await page.context().grantPermissions(["clipboard-read", "clipboard-write"]);
    await actions.getByTestId("ayah-menu-copy").click();
    await expect(actions.getByTestId("ayah-menu-copy")).toHaveText("Аят скопирован");
    expect((await page.evaluate(() => navigator.clipboard.readText())).length).toBeGreaterThan(5);
    await actions.getByRole("button", { name: "Закрыть" }).click();
    await expect(actions).toBeHidden();

    await finger(page, await centre(view.locator('[data-word-key="6:2:3"]')),
      await centre(view.locator('[data-word-key="6:2:3"]')), 400);
    await page.getByTestId("word-range-more").click();
    await expect(actions).toBeVisible();
    await expect(actions).toContainText("Аят 6:2");
  });

  test("the ayah menu holds the reader's tools: the zoom, the bookmarks and the Mushaf choice", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const sheet = page.locator(".mushaf-page-transition").filter({ visible: true }).first();
    const width = () => sheet.evaluate((element) => element.getBoundingClientRect().width);
    const fitted = await width();
    await view.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"] .qf-mushaf-word.is-ayah-end').click();
    const tools = page.getByTestId("ayah-menu-reader");
    await expect(tools).toBeVisible();

    // The zoom: the sheet doubles and pans; 100% fits it again.
    await tools.getByTestId("reader-zoom").fill("200");
    await expect(tools.locator("output")).toHaveText("200%");
    await expect(layout).toHaveAttribute("data-reader-zoomed", "true");
    await expect.poll(width).toBeGreaterThan(fitted * 1.9);
    await tools.getByTestId("reader-zoom").fill("100");
    await expect(layout).not.toHaveAttribute("data-reader-zoomed", "true");
    await expect.poll(width).toBeLessThan(fitted * 1.05);

    // The bookmarks open as a list; nothing saved yet says how to save.
    await tools.getByRole("button", { name: "Закладки" }).click();
    const bookmarks = page.getByTestId("reader-bookmarks");
    await expect(bookmarks.getByRole("heading", { name: "Закладки" })).toBeVisible();
    await bookmarks.getByRole("button", { name: "Закрыть" }).click();
    await expect(bookmarks).toHaveCount(0);

    await expect(tools.getByRole("link", { name: "Заметки" })).toHaveAttribute("href", "/ru/notes");
    // The Mushaf is chosen in the reading settings.
    await tools.getByRole("button", { name: "Выберите Мусхаф" }).click();
    await expect(page.locator("#mushaf-variant")).toBeVisible();
    await expect(layout).not.toHaveClass(/is-reader-immersive/);
  });

  test("the page scrubber under the phone Mushaf opens a tapped page", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    const scrubber = page.getByTestId("reader-scrubber");
    await expect(scrubber).toContainText("Страница 128");
    await scrubber.getByRole("button", { name: "Страница 129" }).click();
    await expect(page.locator(".mushaf-page-turn .qf-mushaf-view").first()).toHaveAttribute("data-page-number", "129");
    await expect(scrubber).toContainText("Страница 129");
    await scrubber.getByRole("button", { name: "Страница 128" }).click();
    await expect(scrubber).toContainText("Страница 128");
    // The turned page leaves; the open one stays alone.
    await expect(view).toHaveCount(1);
    await expect(view).toHaveAttribute("data-page-number", "128");
  });

  test("a finger grows the selection, then pulls its handles, in the Mushaf and the text", async ({ page }) => {
    await installTajweedMocks(page);
    await page.goto("/ru/quran?surah=6");
    const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
    await expect(view).toHaveAttribute("data-font-status", "ready");
    const bar = page.getByTestId("word-range-bar");

    await finger(page, await centre(view.locator('[data-word-key="6:2:3"]')),
      await centre(view.locator('[data-word-key="6:2:4"]')), 700);
    await expect(bar.getByTestId("word-range-title")).toHaveText("6:2, слово 3 — 6:2, слово 4");

    // The start handle, pulled by its knob from line 3 down to a word of line 4.
    const start = view.locator('[data-word-key="6:2:3"] .word-range-handle.is-start');
    await pullHandle(page, start, view.locator('[data-word-key="6:2:1"]'));
    await expect(bar.getByTestId("word-range-title")).toHaveText("6:2, слово 1 — 6:2, слово 4");
    await expect(view.locator(".qf-mushaf-page-number")).toHaveText("١٢٨");

    await bar.getByRole("button", { name: "Снять выделение" }).click();

    await page.getByRole("toolbar").getByRole("button", { name: "Настройки чтения", exact: true }).click();
    await page.getByRole("button", { name: "Тафсир", exact: true }).click();
    const text = page.locator(".quran-content-surface");
    await expect(text.locator('.quran-word[data-word-key="6:2:1"]')).toBeVisible();
    await text.locator('.quran-word[data-word-key="6:1:1"]').evaluate((word) => word.scrollIntoView({ block: "center" }));
    // From the first ayah into the second, then the end handle back by one word.
    await finger(page, await centre(text.locator('.quran-word[data-word-key="6:1:1"]')),
      await centre(text.locator('.quran-word[data-word-key="6:2:2"]')), 700);
    await expect(bar.getByTestId("word-range-title")).toHaveText("6:1, слово 1 — 6:2, слово 2");
    // The handle is brought to the middle of the screen first.
    await text.locator('.quran-word[data-word-key="6:2:2"]').evaluate((word) => word.scrollIntoView({ block: "center" }));
    const scrolled = await page.evaluate(() => window.scrollY);
    const textEnd = text.locator('.quran-word[data-word-key="6:2:2"] .word-range-handle.is-end');
    await pullHandle(page, textEnd, text.locator('.quran-word[data-word-key="6:2:3"]'));
    await expect(bar.getByTestId("word-range-title")).toHaveText("6:1, слово 1 — 6:2, слово 3");
    expect(await page.evaluate(() => window.scrollY)).toBe(scrolled);
  });
});

// The media stubs above never leave `paused`; these tests follow it through play and pause.
async function trackPausedMedia(page: Page) {
  await page.evaluate(() => {
    const playing = new WeakSet<HTMLMediaElement>();
    const play = HTMLMediaElement.prototype.play;
    const pause = HTMLMediaElement.prototype.pause;
    Object.defineProperty(HTMLMediaElement.prototype, "paused", {
      configurable: true,
      get(this: HTMLMediaElement) { return !playing.has(this); },
    });
    HTMLMediaElement.prototype.play = function (this: HTMLMediaElement) {
      playing.add(this);
      return play.call(this);
    };
    HTMLMediaElement.prototype.pause = function (this: HTMLMediaElement) {
      playing.delete(this);
      pause.call(this);
    };
  });
}

async function openBreakdown(page: Page, path: string, name: RegExp) {
  await installTajweedMocks(page);
  await page.goto(path);
  const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
  await expect(view).toHaveAttribute("data-font-status", "ready");
  await trackPausedMedia(page);
  // The ayah number selects the ayah; its menu offers the breakdown.
  await view.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"] .qf-mushaf-word.is-ayah-end').click();
  const open = page.getByTestId("tajweed-breakdown-open");
  await open.click();
  const breakdown = page.getByRole("dialog", { name });
  await expect(breakdown).toBeVisible();
  return { open, breakdown };
}

test("tajweed breakdown walks an ayah rule by rule and sums it up", async ({ page }) => {
  const { open, breakdown } = await openBreakdown(page, "/ru/quran?surah=6", /^Разбор таджвида/);
  await expect(open).toHaveAccessibleName("Разбор таджвида: Аят 6:2");
  const counter = breakdown.getByTestId("tajweed-step-counter");
  const lit = breakdown.locator(".tajweed-breakdown-word.is-step");

  // Step 1: the idgham joins two words, lit together in the ayah.
  await expect(counter).toHaveText("1 из 2: Идгам без гунны");
  await expect(counter).toHaveAttribute("aria-live", "polite");
  await expect(lit).toHaveCount(2);
  await expect(lit.nth(0)).toHaveAttribute("data-word-position", "3");
  await expect(lit.nth(1)).toHaveAttribute("data-word-position", "4");
  const step = breakdown.locator(".tajweed-step");
  await expect(step.getByRole("heading", { name: "Идгам без гунны" })).toBeVisible();
  expect((await breakdown.locator(".tajweed-step-word .tajweed-letters").textContent())?.replaceAll("\u200d", ""))
    .toBe("يَكُن لَّهُۥ");
  await expect(step.getByText("Пропустите нун.")).toBeVisible();
  await step.getByRole("button", { name: "Почему здесь" }).click();
  await expect(step.getByText("Нун с сукуном перед ل или ر.")).toBeVisible();
  await expect(step.getByText("Сразу читайте удвоенную ل.")).toBeVisible();
  await expect(breakdown.getByRole("button", { name: "Назад" })).toBeDisabled();

  // The fragment plays both words of the rule, slowed down when asked.
  await breakdown.getByRole("button", { name: "Медленнее, 0,75×" }).click();
  await breakdown.getByRole("button", { name: "Прослушать фрагмент" }).click();
  await expect(breakdown.getByRole("button", { name: "Остановить" })).toBeVisible();
  const fragment = breakdown.locator(".tajweed-audio audio");
  expect(await fragment.evaluate((audio: HTMLAudioElement) => ({
    rate: audio.playbackRate,
    start: audio.currentTime,
    paused: audio.paused,
  }))).toEqual({ rate: 0.75, start: 1, paused: false });

  // The next step stops the sound and starts its own from the beginning.
  await page.keyboard.press("ArrowRight");
  await expect(counter).toHaveText("2 из 2: Мадд табии");
  expect(await fragment.evaluate((audio: HTMLAudioElement) => audio.paused)).toBe(true);
  await expect(breakdown.getByRole("button", { name: "Прослушать фрагмент" })).toBeVisible();
  await expect(step.getByRole("heading", { name: "Мадд табии · Мадд силя сугра" })).toBeVisible();
  await expect(lit).toHaveCount(1);
  await expect(lit).toHaveAttribute("data-word-position", "4");
  await expect(breakdown.getByRole("button", { name: "Медленнее, 0,75×" })).toHaveAttribute("aria-pressed", "true");

  // The whole ayah lights the word being recited.
  await breakdown.getByRole("button", { name: "Прослушать весь аят" }).click();
  const ayahAudio = breakdown.getByTestId("tajweed-ayah-audio");
  expect(await ayahAudio.evaluate((audio: HTMLAudioElement) => [audio.currentTime, audio.paused])).toEqual([1, false]);
  await ayahAudio.evaluate((audio: HTMLAudioElement) => { audio.currentTime = 1.5; });
  await expect(breakdown.locator(".tajweed-breakdown-word.is-reading")).toHaveAttribute("data-word-position", "4");
  await ayahAudio.evaluate((audio: HTMLAudioElement) => { audio.currentTime = 2; });
  await expect(breakdown.getByRole("button", { name: "Прослушать весь аят" })).toBeVisible();
  await expect(breakdown.locator(".tajweed-breakdown-word.is-reading")).toHaveCount(0);

  // The summary lists the rules met; each opens its card, whose places lead back to their steps.
  await breakdown.getByRole("button", { name: "Итог" }).click();
  await expect(counter).toHaveText("Итог");
  const summary = breakdown.getByTestId("tajweed-summary");
  await expect(summary.getByRole("button")).toHaveText(["Нун не читается", "Короткое удлинение", "Начать сначала"]);
  await summary.getByRole("button", { name: "Нун не читается" }).click();
  await expect(breakdown.getByText("Когда действует")).toBeVisible();
  await expect(breakdown.getByText("Где в этом аяте")).toBeVisible();
  await breakdown.getByRole("button", { name: /Шаг 1/ }).click();
  await expect(counter).toHaveText("1 из 2: Идгам без гунны");

  await page.keyboard.press("Escape");
  await expect(breakdown).toHaveCount(0);
  await expect(open).toBeFocused();
});

test("tajweed breakdown in Arabic turns steps with the left arrow", async ({ page }) => {
  const { breakdown } = await openBreakdown(page, "/ar/quran?surah=6", /^شرح التجويد/);
  await expect(breakdown).toHaveAttribute("dir", "rtl");
  const counter = breakdown.getByTestId("tajweed-step-counter");
  const first = await counter.textContent();
  await page.keyboard.press("ArrowLeft");
  await expect(counter).not.toHaveText(first ?? "");
  await expect(breakdown.locator(".tajweed-step")).toHaveAttribute("data-step", "2");
  await page.keyboard.press("ArrowRight");
  await expect(breakdown.locator(".tajweed-step")).toHaveAttribute("data-step", "1");
  await expect(breakdown.getByRole("button", { name: "التالي" })).toBeVisible();
});

test("tajweed breakdown on a phone keeps the step of a long ayah in view", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 812 });
  await installTajweedMocks(page);
  // 6:2 grows to 90 words, as long as 2:282: far wider than the phone.
  const longAyah = 90;
  await page.route("**/api/v1/quran/foundation/mushafs/19/pages/128", (route) => {
    const fixture = foundationPage(19, 128);
    const [first, last] = [fixture.words[0], fixture.words.at(-1)!];
    const words = Array.from({ length: longAyah + 1 }, (_, index) => ({
      ...last,
      id: index + 3,
      word_id: index + 3,
      verse_id: 2,
      line_number: 3 + Math.floor(index / 9),
      position_in_line: (index % 9) + 1,
      position_in_page: index + 3,
      position_in_verse: index + 1,
      char_type_name: index === longAyah ? "end" : "word",
      text: "ﱃ",
    }));
    return route.fulfill({ json: { ...fixture, last_word_id: longAyah + 3, words: [first, fixture.words[1], ...words] } });
  });
  // An idgham joins words 3 and 4; then a madd in the middle and a qalqalah near the end.
  await page.route("**/api/v1/quran/tajweed/pages/128", (route) => route.fulfill({
    json: {
      ...tajweedPage128,
      ayahs: [tajweedPage128.ayahs[0], {
        ...tajweedPage128.ayahs[1],
        words: [
          ...tajweedPage128.ayahs[1].words,
          { position: 45, text: "قَالُوا", rules: [{ code: "madda_normal", start: 3, end: 4 }] },
          { position: 88, text: "أَحَدُۢ", rules: [{ code: "qalaqah", start: 4, end: 5, variant: "stop" }] },
        ],
      }],
    },
  }));
  await page.route(`**/api/v1/recitations/${recitation.id}/ayahs/6/2`, (route) => route.fulfill({
    json: {
      track: tracks[5],
      segment: {
        ayah_id: ayahs[1].id, surah_number: 6, ayah_number: 2, start_ms: 1_000, end_ms: 10_000,
        words: [[3, 1_000, 1_400], [4, 1_400, 1_900], [88, 9_000, 9_500]],
      },
    },
  }));
  await page.goto("/ru/quran?surah=6");
  const view = page.locator('.qf-mushaf-view[data-mushaf-id="19"]');
  await expect(view).toHaveAttribute("data-font-status", "ready");
  await trackPausedMedia(page);
  await view.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"] .qf-mushaf-word.is-ayah-end').click();
  // The ayah's menu opens over the chips: closed, the breakdown opens from them.
  await page.locator(".mushaf-ayah-actions-close").click();
  await page.getByTestId("tajweed-breakdown-open-reader").click();
  const breakdown = page.getByRole("dialog", { name: /^Разбор таджвида/ });
  const counter = breakdown.getByTestId("tajweed-step-counter");
  const ayahBox = breakdown.locator(".tajweed-breakdown-ayah");
  const lit = breakdown.locator(".tajweed-breakdown-word.is-step");

  // The ayah wraps in its box instead of running off the side of the sheet.
  expect(await ayahBox.evaluate((box) => box.scrollWidth <= box.clientWidth)).toBe(true);
  expect(await ayahBox.evaluate((box) => box.scrollHeight > box.clientHeight)).toBe(true);
  const expectInBox = (word: ReturnType<typeof breakdown.locator>) => expect.poll(async () => {
    const [box, rect] = await Promise.all([ayahBox.boundingBox(), word.boundingBox()]);
    return Boolean(box && rect && rect.y >= box.y - 1 && rect.y + rect.height <= box.y + box.height + 1
      && rect.x >= box.x - 1 && rect.x + rect.width <= box.x + box.width + 1);
  }).toBe(true);
  const expectStep = async (text: string, positions: string[]) => {
    await expect(counter).toHaveText(text);
    await expect(lit).toHaveCount(positions.length);
    for (const [index, position] of positions.entries()) {
      await expect(lit.nth(index)).toHaveAttribute("data-word-position", position);
      await expectInBox(lit.nth(index));
    }
  };

  await expectStep("1 из 4: Идгам без гунны", ["3", "4"]);
  const next = breakdown.getByRole("button", { name: "Далее" });
  await next.click();
  await expectStep("2 из 4: Мадд табии", ["4"]);
  await next.click();
  await expectStep("3 из 4: Мадд табии", ["45"]);
  await next.click();
  await expectStep("4 из 4: Калькаля", ["88"]);
  await breakdown.getByRole("button", { name: "Назад" }).click();
  await expectStep("3 из 4: Мадд табии", ["45"]);
  await breakdown.getByRole("button", { name: "Назад" }).click();
  await expectStep("2 из 4: Мадд табии", ["4"]);

  // While the whole ayah plays, the box follows the reciter's word.
  await breakdown.getByRole("button", { name: "Прослушать весь аят" }).click();
  await breakdown.getByTestId("tajweed-ayah-audio").evaluate((audio: HTMLAudioElement) => { audio.currentTime = 9.2; });
  const reading = breakdown.locator(".tajweed-breakdown-word.is-reading");
  await expect(reading).toHaveAttribute("data-word-position", "88");
  await expectInBox(reading);
});

test("tajweed chips sit under the sheet in the phone reader and go with its controls", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await installTajweedMocks(page);
  await page.goto("/ru/quran?surah=6");
  await expect(page.locator('.qf-mushaf-view[data-mushaf-id="19"]')).toHaveAttribute("data-font-status", "ready");
  // A development server hydrates the reader before it turns immersive; production opens it directly.
  const enterReader = page.getByRole("button", { name: "Открыть читалку" });
  if (await enterReader.isVisible()) await enterReader.click();
  const legend = page.getByTestId("tajweed-legend");
  // The chips come with the reader controls, right under the sheet, as in the app.
  await expect(legend).toBeVisible();
  await expectLegendUnderSheet(page);
  // Reading with the controls folded shows the page alone.
  await page.getByRole("button", { name: "Свернуть меню читалки" }).click();
  await expect(legend).toBeHidden();
  await page.getByRole("button", { name: "Меню читалки" }).click();
  await expect(legend).toBeVisible();
  await legend.getByRole("button", { name: "Короткое удлинение" }).click();
  const card = page.getByRole("dialog", { name: "Короткое удлинение" });
  await expect(card).toBeVisible();
  const box = await card.boundingBox();
  expect(box?.width).toBe(390);
  expect(Math.round((box?.y ?? 0) + (box?.height ?? 0))).toBe(844);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(390);
});

// More rules than a phone row holds, so the legend has to scroll.
const extraRules = [
  ["ikhafa", "Ихфа", "#09B000"],
  ["ghunnah", "Гунна", "#09B000"],
  ["ham_wasl", "Хамзату-ль-васль", "#9FA5A5"],
  ["laam_shamsiyah", "Лям шамсия", "#9FA5A5"],
].map(([code, name, color]) => ({
  code, arabic_name: name, color, name: tajweedTexts(name, name), why: tajweedTexts("—", "—"),
  how: tajweedTexts("—", "—"), variants: [],
}));

async function openPhoneReader(page: Page, path: string) {
  await installTajweedMocks(page);
  await page.route("**/api/v1/quran/tajweed/rules", (route) => route.fulfill({
    json: { ...tajweedReference, rules: [...tajweedReference.rules, ...extraRules] },
  }));
  await page.route("**/api/v1/quran/tajweed/pages/128", (route) => route.fulfill({
    json: { ...tajweedPage128, rules: [...tajweedPage128.rules, ...extraRules.map((rule) => rule.code)] },
  }));
  await page.goto(path);
  await expect(page.locator('.qf-mushaf-view[data-mushaf-id="19"]')).toHaveAttribute("data-font-status", "ready");
  // A development server hydrates the reader before it turns immersive; production opens it directly.
  const enterReader = page.locator(".reader-launch").filter({ visible: true });
  if (await enterReader.count()) await enterReader.click();
}

/** Folds the reader controls; the chips go with them. */
async function foldReaderMenu(page: Page) {
  await page.locator(".reader-actions:not(.is-folded) .reader-action-buttons > button:last-child").click();
}

/**
 * The legend follows the sheet in the reader's scroller and never covers it:
 * scrolled to its end, it stays clear of the reader bar below.
 */
async function expectLegendUnderSheet(page: Page) {
  const boxes = () => page.evaluate(() => {
    const box = (selector: string) => {
      const rect = document.querySelector(selector)!.getBoundingClientRect();
      return { top: rect.top, bottom: rect.bottom, left: rect.left, right: rect.right };
    };
    const stage = document.querySelector(".is-reader-immersive .mushaf-page-container")!;
    return {
      sheet: box(".is-reader-immersive .qf-mushaf-sheet"),
      legend: box(".is-reader-immersive .mushaf-tajweed-legend"),
      bar: box(".reader-actions"),
      stageTop: stage.getBoundingClientRect().top + parseFloat(getComputedStyle(stage).paddingTop),
      width: window.innerWidth,
      height: window.innerHeight,
    };
  });
  let { sheet, legend } = await boxes();
  expect(legend.top).toBeGreaterThanOrEqual(sheet.bottom - 1);
  expect(legend.top - sheet.bottom).toBeLessThan(16);
  await page.locator(".is-reader-immersive .mushaf-page-container")
    .evaluate((element) => element.scrollTo({ top: element.scrollHeight, behavior: "instant" }));
  const end = await boxes();
  ({ sheet, legend } = end);
  expect(legend.top).toBeGreaterThanOrEqual(sheet.bottom - 1);
  // The bar keeps a gap above the chips: its shadow never falls on them.
  expect(legend.bottom).toBeLessThanOrEqual(end.bar.top - 7);
  expect(legend.left).toBeGreaterThanOrEqual(0);
  expect(legend.right).toBeLessThanOrEqual(end.width);
  // No empty band under the chips: a portrait page and its chips are centred above the reader bar.
  expect(end.bar.top - legend.bottom).toBeLessThanOrEqual(Math.max(16, sheet.top - end.stageTop) + 8 + 1);
}

/** Every box stays inside the screen; nothing scrolls the page sideways. */
async function expectInsideScreen(page: Page, selector: string) {
  const boxes = await page.locator(selector).evaluateAll((elements) => elements.map((element) => {
    const rect = element.getBoundingClientRect();
    return { left: Math.round(rect.left), right: Math.round(rect.right), width: window.innerWidth };
  }));
  expect(boxes.length).toBeGreaterThan(0);
  for (const box of boxes) {
    expect(box.left).toBeGreaterThanOrEqual(0);
    expect(box.right).toBeLessThanOrEqual(box.width);
  }
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
}

/** A real touch drag, so the sheet sees touch pointer events. */
async function swipeDown(page: Page, x: number, y: number, distance: number) {
  const client = await page.context().newCDPSession(page);
  await client.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
  for (let step = 1; step <= 6; step += 1) {
    await client.send("Input.dispatchTouchEvent", {
      type: "touchMove", touchPoints: [{ x, y: y + (distance * step) / 6 }],
    });
  }
  await client.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
}

const phones: [number, number, string][] = [[360, 740, "ar"], [390, 844, "ru"], [412, 915, "ru"]];
for (const [width, height, locale] of phones) {
  test.describe(`tajweed on a ${width}×${height} phone (${locale})`, () => {
    test.use({ viewport: { width, height }, isMobile: true, hasTouch: true });

    test("the legend sits under the sheet, scrolls inside the screen and hides while reading", async ({ page }) => {
      await openPhoneReader(page, `/${locale}/quran?surah=6`);
      const legend = page.getByTestId("tajweed-legend");
      await expect(legend).toBeVisible();
      await expectLegendUnderSheet(page);
      const list = legend.locator(".tajweed-legend-list");
      await expectInsideScreen(page, ".mushaf-tajweed-legend .tajweed-legend-list");
      const hidden = await list.evaluate((element) => element.scrollWidth - element.clientWidth);
      if (hidden > 1) {
        // The row fades where chips are hidden, and every chip can be scrolled to.
        await list.evaluate((element) => element.scrollTo({ left: 0 }));
        await expect(list).toHaveAttribute("data-overflow", "end");
        expect(await list.evaluate((element) => getComputedStyle(element).maskImage)).toContain("gradient");
        await list.evaluate((element) => element.scrollTo({
          left: getComputedStyle(element).direction === "rtl" ? -element.scrollWidth : element.scrollWidth,
        }));
        await expect(list).toHaveAttribute("data-overflow", "start");
        await expectInsideScreen(page, ".mushaf-tajweed-legend .tajweed-chip[data-rule='laam_shamsiyah']");
      }

      await legend.getByRole("button", { name: "Лям шамсия" }).click();
      const card = page.getByTestId("tajweed-card");
      await expect(card).toBeVisible();
      await expectInsideScreen(page, "[data-testid='tajweed-card']");
      // A swipe down from the handle closes the sheet, as in the app.
      const handle = await card.getByTestId("tajweed-sheet-handle").boundingBox();
      await swipeDown(page, handle!.x + 40, handle!.y + handle!.height / 2, 200);
      await expect(card).toHaveCount(0);

      // Reading with the controls folded: no chips over or under the page.
      await foldReaderMenu(page);
      await expect(legend).toBeHidden();
      expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
    });
  });
}

// The chips and the reader bar come and go together with a tap on the page.
// Portrait keeps the chips under the sheet and the bar clear of them, the
// browser's own bars included; landscape shows no chips, as in the app.
const overlapPhones = [
  { width: 390, height: 844, locale: "ru" }, { width: 412, height: 915, locale: "ar" },
  { width: 390, height: 664, locale: "ar" }, { width: 412, height: 780, locale: "ru" },
  { width: 844, height: 390, locale: "ru" }, { width: 915, height: 412, locale: "ar" },
] as const;
for (const { width, height, locale } of overlapPhones) {
  test.describe(`tajweed chips and the reader bar on a ${width}×${height} phone (${locale})`, () => {
    test.use({ viewport: { width, height }, isMobile: true, hasTouch: true });

    test("never overlap, folded or shown, after quick taps on the page", async ({ page }) => {
      await openPhoneReader(page, `/${locale}/quran?surah=6&page=128`);
      const landscape = width > height;
      const stage = page.locator(".is-reader-immersive .mushaf-page-container");
      const bar = page.locator(".reader-actions");
      const legend = page.getByTestId("tajweed-legend");
      await stage.locator('[data-ayah-key="6:2"]').last().click();
      // Measured as painted: two frames after the tap's render.
      const rects = () => page.evaluate(async () => {
        await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
        const rect = (selector: string) => {
          const element = document.querySelector(selector);
          if (!element?.getClientRects().length) return null;
          const { top, bottom, left, right } = element.getBoundingClientRect();
          return { top, bottom, left, right };
        };
        return { legend: rect(".is-reader-immersive .mushaf-tajweed-legend"), bar: rect(".reader-actions") };
      });
      const expectApart = async () => {
        const { legend: chips, bar: overlay } = await rects();
        expect(overlay).not.toBeNull();
        if (landscape) {
          expect(chips).toBeNull();
          return;
        }
        if (!chips) return;
        const crosses = chips.top < overlay!.bottom && overlay!.top < chips.bottom
          && chips.left < overlay!.right && overlay!.left < chips.right;
        expect(crosses).toBe(false);
        expect(chips.bottom).toBeLessThanOrEqual(overlay!.top - 7);
      };

      if (landscape) await expect(legend).toBeHidden();
      else await expect(legend).toBeVisible();
      await expectApart();
      for (const pause of [0, 30, 90, 180]) {
        await stage.tap({ position: { x: 6, y: 6 } });
        await page.waitForTimeout(pause);
        await stage.tap({ position: { x: 6, y: 6 } });
        await expect(bar).not.toHaveClass(/is-folded/);
        await expectApart();
        await stage.tap({ position: { x: 6, y: 6 } });
        await expect(bar).toHaveClass(/is-folded/);
        await expect(legend).toBeHidden();
        await expectApart();
        // The bar folds whole: the round menu button, not an empty panel.
        const folded = (await rects()).bar!;
        expect(folded.right - folded.left).toBeLessThanOrEqual(56);
        expect(folded.bottom - folded.top).toBeLessThanOrEqual(56);
        await stage.tap({ position: { x: 6, y: 6 } });
        await expect(bar).not.toHaveClass(/is-folded/);
        if (landscape) await expect(legend).toBeHidden();
        else await expect(legend).toBeVisible();
        await expectApart();
      }
    });
  });
}

test.describe("tajweed breakdown on a narrow phone", () => {
  test.use({ viewport: { width: 360, height: 740 }, isMobile: true, hasTouch: true });

  test("fits the screen in Arabic and keeps its buttons in reach", async ({ page }) => {
    await openPhoneReader(page, "/ar/quran?surah=6");
    await page.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"] .qf-mushaf-word.is-ayah-end')
      .filter({ visible: true }).first().click();
    // The ayah's menu opens over the chips: closed, the breakdown opens from them.
    await page.locator(".mushaf-ayah-actions-close").click();
    await page.getByTestId("tajweed-breakdown-open-reader").click();
    const breakdown = page.getByTestId("tajweed-breakdown");
    await expect(breakdown).toBeVisible();
    await expectInsideScreen(page, "[data-testid='tajweed-breakdown'], .tajweed-breakdown-ayah, .tajweed-step-nav");
    const next = breakdown.locator(".tajweed-step-nav .btn-primary");
    await expect(next).toBeInViewport();
    await page.keyboard.press("Escape");
    await expect(breakdown).toHaveCount(0);
  });
});

test("source surah headings are filled from the pinned QUL heading font", async ({ page }) => {
  const font = syntheticHeadingFont();
  const checksum = createHash("sha256").update(font).digest("hex");
  const fontUrl = "https://static-cdn.tarteel.ai/qul/fonts/surah-names/surah-header/QCF_SurahHeader_COLOR-Regular.ttf";
  await page.route(fontUrl, (route) => route.fulfill({
    body: Buffer.from(font),
    contentType: "font/ttf",
    headers: { "access-control-allow-origin": "*" },
  }));
  const serve = async (sha256: string) => {
    await page.route("**/api/v1/quran/foundation/mushafs/5/pages/128", (route) => route.fulfill({ json: {
      ...foundationPage(5, 128),
      surah_header: { font_url: fontUrl, font_sha256: sha256, glyph_ids: { "6": 1 } },
    } }));
    await page.goto("/quran?surah=6");
    return page.locator(".qf-mushaf-view").filter({ visible: true }).locator(".qf-mushaf-chapter-title");
  };

  const heading = await serve(checksum);
  await expect(heading).toHaveClass(/has-source-header/);
  await expect(heading).toHaveAttribute("role", "img");
  await expect(heading).toHaveAttribute("aria-label", "سُورَةُ الأنعام");
  await expect(heading.locator("svg")).toHaveAttribute("viewBox", "0 -100 200 100");
  await expect(heading.locator("path")).toHaveAttribute("d", "M0 0L200 0Q200 -100 0 -100L0 0Z");
  await expect(heading).toHaveCSS("border-image-source", "none");

  // A changed file never maps glyph ids to surahs: the plain text title remains.
  await page.unroute("**/api/v1/quran/foundation/mushafs/5/pages/128");
  const fallback = await serve("0".repeat(64));
  await expect(fallback).toHaveText("سُورَةُ الأنعام");
  await expect(fallback).toBeVisible();
  await expect(fallback).not.toHaveClass(/has-source-header|is-header-loading/);
  await expect(fallback.locator("svg")).toHaveCount(0);
  await expect(fallback).toHaveCSS("border-image-source", "none");
});

test("Quran favorite uses an animated bookmark and toggles the saved ayah", async ({ page }) => {
  const session = {
    token_type: "Bearer",
    access_token: "quran-favorite-access-token",
    expires_in: 900,
    access_expires_at: "2026-08-29T10:15:00Z",
    user: {
      id: "00000000-0000-7000-8000-000000000701",
      status: "active",
      preferred_locale: "ru",
      email: "reader@example.com",
    },
    device: {
      id: "00000000-0000-7000-8000-000000000702",
      platform: "web",
      locale: "ru",
      app_version: "1.0.0",
      bootstrap_generation: 1,
    },
  };
  let savedBookmark: Record<string, unknown> | null = null;
  let deleteRequested = false;

  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ json: session }));
  await page.route("**/api/v1/me/bookmarks**", async (route) => {
    const request = route.request();
    const url = new URL(request.url());
    if (url.pathname === "/api/v1/me/bookmarks" && request.method() === "GET") {
      return route.fulfill({
        json: { next: null, previous: null, results: savedBookmark ? [savedBookmark] : [] },
      });
    }
    if (url.pathname === "/api/v1/me/bookmarks" && request.method() === "POST") {
      savedBookmark = {
        id: "00000000-0000-7000-8000-000000000703",
        edition_code: "madani-hafs",
        page_number: 128,
        ayah: {
          id: ayahs[0].id,
          surah_number: 6,
          ayah_number: 1,
          surah_name_ar: surah.name_ar,
          surah_name_en: surah.name_en,
          surah_name_ru: surah.name_ru,
        },
        label: "Сура 6:1 (стр. 128)",
        color_key: "emerald",
        note: "",
        revision: 1,
        deleted_at: null,
      };
      return route.fulfill({ status: 201, json: savedBookmark });
    }
    if (request.method() === "DELETE") {
      deleteRequested = true;
      const deleted = { ...savedBookmark, revision: 2, deleted_at: "2026-08-29T10:00:00Z" };
      savedBookmark = null;
      return route.fulfill({ json: deleted });
    }
    return route.fallback();
  });

  await page.goto("/quran?surah=6");
  const addFavorite = page.getByRole("button", { name: "Добавить в закладки" }).first();
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(addFavorite.locator(".favorite-bookmark-icon")).toBeVisible();
  await expect(addFavorite).toHaveAttribute("aria-pressed", "false");

  await addFavorite.click();
  const removeFavorite = page.getByRole("button", { name: "Удалить из закладок" }).first();
  await expect(removeFavorite).toHaveAttribute("aria-pressed", "true");
  await expect(removeFavorite).toHaveClass(/is-saved/);
  await expect(removeFavorite).toHaveClass(/is-animating/);

  await removeFavorite.click();
  await expect(page.getByRole("button", { name: "Добавить в закладки" }).first()).toHaveAttribute(
    "aria-pressed",
    "false",
  );
  expect(deleteRequested).toBe(true);
});

function annotationSession(userId: string) {
  return {
    token_type: "Bearer",
    access_token: "ayah-annotation-access-token",
    expires_in: 900,
    access_expires_at: "2026-10-20T10:15:00Z",
    user: { id: userId, status: "active", preferred_locale: "ru", email: "reader@example.com" },
    device: {
      id: "00000000-0000-7000-8000-000000000722",
      platform: "web",
      locale: "ru",
      app_version: "1.0.0",
      bootstrap_generation: 1,
    },
  };
}

test("ayah notes and highlights sync with the app in Mushaf, text and notes views", async ({ page }) => {
  await page.route("**/api/web-auth/refresh", (route) =>
    route.fulfill({ json: annotationSession("00000000-0000-7000-8000-000000000721") }));
  const fromApp = {
    id: "01992d87-6c00-7000-8000-000000000731",
    entity_type: "ayah_annotation",
    edition_code: "madani-hafs",
    page_number: 128,
    ayah: {
      id: ayahs[1].id,
      surah_number: 6,
      ayah_number: 2,
      surah_name_ar: surah.name_ar,
      surah_name_en: surah.name_en,
      surah_name_ru: surah.name_ru,
    },
    color_key: "pink",
    note: "Из приложения",
    client_updated_at: "2026-10-19T10:00:00Z",
    revision: 3,
    deleted_at: null,
    device_id: null,
    created_at: "2026-10-19T10:00:00Z",
    updated_at: "2026-10-19T10:00:00Z",
  };
  const pushed: Record<string, unknown>[] = [];
  let pulls = 0;
  await page.route("**/api/v1/sync/**", async (route) => {
    const url = new URL(route.request().url());
    if (url.pathname === "/api/v1/sync/pull") {
      pulls += 1;
      return route.fulfill({
        json: pulls === 1
          ? {
              mode: "incremental",
              changes: [{
                cursor: 5,
                entity_type: "ayah_annotation",
                entity_id: fromApp.id,
                action: "upsert",
                revision: 3,
                entity: fromApp,
                server_updated_at: fromApp.updated_at,
              }],
              next_cursor: 5,
              has_more: false,
            }
          : { mode: "incremental", changes: [], next_cursor: 5, has_more: false },
      });
    }
    const { operations } = route.request().postDataJSON() as { operations: Record<string, unknown>[] };
    pushed.push(...operations);
    return route.fulfill({
      json: {
        results: operations.map((operation) => {
          const payload = operation.payload as Record<string, unknown>;
          return {
            operation_id: operation.operation_id,
            outcome: "accepted",
            replayed: false,
            entity: operation.action === "delete"
              ? { ...fromApp, revision: 4, deleted_at: "2026-10-20T10:01:00Z" }
              : {
                  ...fromApp,
                  id: operation.entity_id,
                  ayah: { ...fromApp.ayah, id: ayahs[0].id, ayah_number: payload.ayah_number },
                  color_key: payload.color_key,
                  note: payload.note,
                  revision: 1,
                  updated_at: "2026-10-20T10:00:00Z",
                },
            cursor: 6,
          };
        }),
        cursor: 6,
      },
    });
  });

  await page.goto("/ru/quran?surah=6");
  const fragment = (key: string) => page.locator(`.qf-mushaf-ayah-fragment[data-ayah-key="${key}"]`).first();
  await expect(fragment("6:2")).toHaveAttribute("data-highlight", "pink");

  await fragment("6:1").click();
  await page.locator(".mushaf-ayah-actions").getByRole("button", { name: /Заметка и выделение/ }).click();
  const dialog = page.getByRole("dialog", { name: "Аят 6:1" });
  await dialog.getByText("Голубой", { exact: true }).click();
  await dialog.getByLabel("Ваша заметка").fill("Заметка с сайта");
  await dialog.getByRole("button", { name: "Сохранить" }).click();
  await expect(dialog).toBeHidden();
  await expect(page.getByText("Заметка сохранена")).toBeVisible();
  await expect(fragment("6:1")).toHaveAttribute("data-highlight", "blue");
  expect(pushed[0]).toMatchObject({
    entity_type: "ayah_annotation",
    action: "upsert",
    base_revision: 0,
    payload: {
      edition_code: "madani-hafs",
      surah_number: 6,
      ayah_number: 1,
      page_number: 128,
      color_key: "blue",
      note: "Заметка с сайта",
    },
  });

  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(page.locator("#quran-ayah-6-2")).toHaveAttribute("data-highlight", "pink");
  await page.getByRole("button", { name: "Заметка и выделение: Аят 6:2" }).click();
  const appDialog = page.getByRole("dialog", { name: "Аят 6:2" });
  await expect(appDialog.getByLabel("Ваша заметка")).toHaveValue("Из приложения");
  await appDialog.getByRole("button", { name: "Убрать выделение" }).click();
  await expect(appDialog.getByText("Заметка к этому аяту тоже будет удалена.")).toBeVisible();
  await appDialog.getByRole("button", { name: "Удалить" }).click();
  await expect(appDialog).toBeHidden();
  await expect(page.locator("#quran-ayah-6-2")).not.toHaveAttribute("data-highlight", /.+/);
  expect(pushed.at(-1)).toMatchObject({
    entity_type: "ayah_annotation",
    entity_id: fromApp.id,
    action: "delete",
    base_revision: 3,
  });

  await page.goto("/ru/notes");
  const notes = page.locator(".notes-item");
  await expect(notes).toHaveCount(1);
  await expect(notes).toContainText("Заметка с сайта");
  await expect(notes).toHaveAttribute("href", "/ru/quran?surah=6&ayah=1");
});

test("a note from the app that arrives while the dialog is open is kept, not overwritten", async ({ page }) => {
  await page.route("**/api/web-auth/refresh", (route) =>
    route.fulfill({ json: annotationSession("00000000-0000-7000-8000-000000000751") }));
  const fromApp = {
    id: "01992d87-6c00-7000-8000-000000000752",
    entity_type: "ayah_annotation",
    edition_code: "madani-hafs",
    page_number: 128,
    ayah: { id: ayahs[0].id, surah_number: 6, ayah_number: 1 },
    color_key: "pink",
    note: "Из приложения",
    client_updated_at: "2026-10-19T10:00:00Z",
    revision: 3,
    deleted_at: null,
    device_id: null,
    created_at: "2026-10-19T10:00:00Z",
    updated_at: "2026-10-19T10:00:00Z",
  };
  let releasePull!: () => void;
  const pullReleased = new Promise<void>((resolve) => { releasePull = resolve; });
  let pulls = 0;
  const pushed: Record<string, unknown>[] = [];
  await page.route("**/api/v1/sync/**", async (route) => {
    const url = new URL(route.request().url());
    if (url.pathname === "/api/v1/sync/pull") {
      pulls += 1;
      if (pulls === 1) await pullReleased;
      return route.fulfill({
        json: {
          mode: "incremental",
          changes: pulls === 1
            ? [{
                cursor: 5,
                entity_type: "ayah_annotation",
                entity_id: fromApp.id,
                action: "upsert",
                revision: 3,
                entity: fromApp,
                server_updated_at: fromApp.updated_at,
              }]
            : [],
          next_cursor: 5,
          has_more: false,
        },
      });
    }
    const { operations } = route.request().postDataJSON() as { operations: Record<string, unknown>[] };
    pushed.push(...operations);
    return route.fulfill({
      json: {
        results: operations.map((operation) => ({
          operation_id: operation.operation_id,
          outcome: "accepted",
          replayed: false,
          entity: { ...fromApp, ...(operation.payload as object), revision: 4, ayah: fromApp.ayah },
          cursor: 6,
        })),
        cursor: 6,
      },
    });
  });

  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  const opener = page.getByRole("button", { name: /^Заметка и выделение: Аят 6:1/ });
  await opener.click();
  const dialog = page.getByRole("dialog", { name: "Аят 6:1" });
  const save = dialog.getByRole("button", { name: "Загрузка…" });
  await expect(save).toBeDisabled();
  await expect(dialog.getByLabel("Ваша заметка")).toHaveValue("");

  releasePull();
  await expect(dialog.getByLabel("Ваша заметка")).toHaveValue("Из приложения");
  await expect(dialog.getByRole("radio", { name: "Розовый" })).toBeChecked();
  await dialog.getByText("Жёлтый", { exact: true }).click();
  await dialog.getByRole("button", { name: "Сохранить" }).click();
  await expect(dialog).toBeHidden();
  await expect(opener).toBeFocused();
  await expect(opener).toHaveAccessibleName("Заметка и выделение: Аят 6:1 · Выделено: Жёлтый, есть заметка");
  expect(pushed).toEqual([
    expect.objectContaining({
      entity_type: "ayah_annotation",
      entity_id: fromApp.id,
      action: "upsert",
      base_revision: 3,
      payload: expect.objectContaining({ color_key: "yellow", note: "Из приложения" }),
    }),
  ]);
});

test("a server error after the note is queued reports it as saved for a later sync", async ({ page }) => {
  await page.route("**/api/web-auth/refresh", (route) =>
    route.fulfill({ json: annotationSession("00000000-0000-7000-8000-000000000761") }));
  await page.route("**/api/v1/sync/**", (route) => {
    const url = new URL(route.request().url());
    if (url.pathname === "/api/v1/sync/pull") {
      return route.fulfill({ json: { mode: "incremental", changes: [], next_cursor: 0, has_more: false } });
    }
    return route.fulfill({ status: 503, json: { detail: "Service unavailable." } });
  });

  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await page.getByRole("button", { name: /^Заметка и выделение: Аят 6:1/ }).click();
  const dialog = page.getByRole("dialog", { name: "Аят 6:1" });
  await dialog.getByLabel("Ваша заметка").fill("Сохранить позже");
  await dialog.getByRole("button", { name: "Сохранить" }).click();
  await expect(dialog).toBeHidden();
  await expect(page.getByText("Сохранено на устройстве. Синхронизация завершится позже.")).toBeVisible();
  await expect(page.locator("#quran-ayah-6-1")).toHaveAttribute("data-highlight", "lime");
});

test("an ayah note saved offline stays highlighted and waits in the outbox", async ({ page }) => {
  const userId = "00000000-0000-7000-8000-000000000741";
  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ json: annotationSession(userId) }));
  await page.route("**/api/v1/sync/**", (route) => route.abort("internetdisconnected"));

  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await page.getByRole("button", { name: "Заметка и выделение: Аят 6:1" }).click();
  const dialog = page.getByRole("dialog", { name: "Аят 6:1" });
  await dialog.getByLabel("Ваша заметка").fill("Без сети");
  await dialog.getByRole("button", { name: "Сохранить" }).click();
  await expect(page.getByText(/Сеть недоступна. Изменение сохранено/)).toBeVisible();
  await expect(page.locator("#quran-ayah-6-1")).toHaveAttribute("data-highlight", "lime");
  const state = await page.evaluate(
    (key) => JSON.parse(localStorage.getItem(key) || "{}"),
    `quran_platform_sync_v1:${userId}`,
  );
  expect(state.outbox).toEqual([
    expect.objectContaining({
      entity_type: "ayah_annotation",
      action: "upsert",
      base_revision: 0,
      payload: expect.objectContaining({ surah_number: 6, ayah_number: 1, note: "Без сети" }),
    }),
  ]);
});

test("text mode ends ayahs with the app's marker and shares an ayah picture through Web Share", async ({ page }) => {
  await page.addInitScript(() => {
    const target = window as unknown as { sharedAyah?: unknown };
    Object.defineProperty(navigator, "canShare", {
      configurable: true,
      value: (data: ShareData) => Boolean(data.files?.length),
    });
    Object.defineProperty(navigator, "share", {
      configurable: true,
      async value(data: ShareData) {
        const file = data.files?.[0];
        const picture = file ? await createImageBitmap(file) : null;
        target.sharedAyah = {
          title: data.title,
          text: data.text,
          file: file && { name: file.name, type: file.type, width: picture?.width, height: picture?.height },
        };
      },
    });
  });
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(page.locator("#quran-ayah-6-2 .ayah-end-marker")).toHaveText("﴿٢﴾");
  await expect(page.locator("#quran-ayah-6-2 .quran-arabic-text"))
    .toHaveJSProperty("textContent", `${ayahs[1].text_uthmani}\u00A0\uFD3F\u0662\uFD3E`);

  // The reader hides the translation; the picture still carries it, as in the app.
  await expect(page.getByText("Хвала Аллаху", { exact: true })).toBeVisible();
  await page.locator("#translation-enabled").filter({ visible: true }).uncheck();
  await expect(page.getByText("Хвала Аллаху", { exact: true })).toHaveCount(0);
  await page.getByRole("button", { name: "Поделиться аятом: Аят 6:1" }).click();
  const dialog = page.getByRole("dialog", { name: "Поделиться аятом" });
  await expect(dialog.getByText("Аль-Анам · 6:1")).toBeVisible();
  const picture = dialog.getByRole("img", { name: "Картинка аята 6:1" });
  await expect(picture).toBeVisible();
  // A story by default; a post on dark blue silk when picked, and next time too.
  await expect(picture).toHaveJSProperty("naturalHeight", 1920);
  await dialog.getByRole("button", { name: "Пост", exact: true }).click();
  await dialog.getByRole("button", { name: "Тёмно-синий" }).click();
  await expect(picture).toHaveJSProperty("naturalHeight", 1350);
  expect(await page.evaluate(() => window.localStorage.getItem("iqro_share_card_style_v1"))).toBe("post:midnight");
  await dialog.getByRole("button", { name: "Поделиться", exact: true }).click();

  const link = new URL("/ru/quran/madani-hafs/surah/6/ayah/1", page.url()).href;
  await expect.poll(() => page.evaluate(() => (window as unknown as { sharedAyah?: unknown }).sharedAyah))
    .toEqual({
      title: "Аль-Анам · 6:1",
      text: `${ayahs[0].text_uthmani}\n\n«Хвала Аллаху»\n\nЧитать в IQRO: ${link}`,
      file: { name: "iqro-6-1.jpg", type: "image/jpeg", width: 1080, height: 1350 },
    });
  await dialog.getByRole("button", { name: "Закрыть" }).click();
  await expect(dialog).toBeHidden();
});

test("without Web Share the Mushaf ayah picture downloads and the link is copied", async ({ page }) => {
  await page.addInitScript(() => {
    const target = window as unknown as { copiedLink?: string };
    Object.defineProperty(navigator, "share", { configurable: true, value: undefined });
    Object.defineProperty(navigator, "clipboard", {
      configurable: true,
      value: { writeText: async (text: string) => { target.copiedLink = text; } },
    });
  });
  await page.goto("/ru/quran?surah=6");
  await page.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"]').first().click();
  await page.locator(".mushaf-ayah-actions").getByRole("button", { name: "Поделиться аятом: Аят 6:2" }).click();
  const dialog = page.getByRole("dialog", { name: "Поделиться аятом" });
  await expect(dialog.getByRole("img", { name: "Картинка аята 6:2" })).toBeVisible();
  await expect(dialog.getByRole("button", { name: "Поделиться", exact: true })).toHaveCount(0);

  const [download] = await Promise.all([
    page.waitForEvent("download"),
    dialog.getByRole("button", { name: "Скачать картинку" }).click(),
  ]);
  expect(download.suggestedFilename()).toBe("iqro-6-2.jpg");
  expect([...(await readFile(await download.path())).subarray(0, 3)]).toEqual([0xff, 0xd8, 0xff]);

  await dialog.getByRole("button", { name: "Скопировать ссылку" }).click();
  await expect(dialog.getByRole("status").filter({ hasText: "Ссылка скопирована" })).toBeVisible();
  expect(await page.evaluate(() => (window as unknown as { copiedLink?: string }).copiedLink))
    .toBe(new URL("/ru/quran/madani-hafs/surah/6/ayah/2", page.url()).href);
});

async function captureWebShare(page: Page) {
  await page.addInitScript(() => {
    const target = window as unknown as { sharedAyah?: unknown };
    Object.defineProperty(navigator, "share", {
      configurable: true,
      async value(data: ShareData) {
        target.sharedAyah = { title: data.title, text: data.text, files: data.files?.length ?? 0 };
      },
    });
  });
  return () => page.evaluate(() => (window as unknown as { sharedAyah?: unknown }).sharedAyah);
}

test("sharing while another translation loads uses that translation, without the translator's name", async ({ page }) => {
  const shared = await captureWebShare(page);
  let release = () => {};
  const arrived = new Promise<void>((resolve) => { release = resolve; });
  await page.route("**/api/v1/quran/translations/79/surahs/6", async (route) => {
    await arrived;
    await route.fulfill({ json: translatedAyahs.map((verse) => ({ ...verse, text: `${verse.text} (Абу Адель)` })) });
  });
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(page.getByText("Хвала Аллаху", { exact: true })).toBeVisible();
  await page.getByLabel("Перевод и автор").selectOption("79");
  await page.getByRole("button", { name: "Поделиться аятом: Аят 6:1" }).click();
  release();
  const dialog = page.getByRole("dialog", { name: "Поделиться аятом" });
  await expect(dialog.getByRole("img", { name: "Картинка аята 6:1" })).toBeVisible();
  await dialog.getByRole("button", { name: "Поделиться", exact: true }).click();
  await expect.poll(shared).toMatchObject({
    text: expect.stringContaining("«Хвала Аллаху (Абу Адель)»\n\nЧитать в IQRO: "),
  });
});

test("an ayah whose text cannot load is still shared as a link", async ({ page }) => {
  const shared = await captureWebShare(page);
  // As offline: the surah's text never arrives and the single ayah fails.
  await page.route("**/api/v1/quran/editions/madani-hafs/surahs/6/ayahs", () => undefined);
  await page.route("**/api/v1/quran/editions/madani-hafs/ayahs/6/2", (route) =>
    route.fulfill({ status: 503, contentType: "application/problem+json", json: { detail: "Offline" } }));
  await page.goto("/ru/quran?surah=6");
  await page.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"]').first().click();
  await page.locator(".mushaf-ayah-actions").getByRole("button", { name: "Поделиться аятом: Аят 6:2" }).click();
  const dialog = page.getByRole("dialog", { name: "Поделиться аятом" });
  await expect(dialog.getByRole("alert")).toHaveText("Не удалось подготовить картинку. Ссылкой поделиться можно.");
  await dialog.getByRole("button", { name: "Поделиться", exact: true }).click();
  const link = new URL("/ru/quran/madani-hafs/surah/6/ayah/2", page.url()).href;
  await expect.poll(shared).toEqual({
    title: "Аль-Анам · 6:2",
    text: `Аль-Анам · 6:2\n\nЧитать в IQRO: ${link}`,
    files: 0,
  });
});

// Records what the share card writes on its canvas, with the font of each run.
// The Arabic is drawn in relief, three times over: only its face, lit by a
// gradient, is the text a reader sees; its side and light edge are left out.
async function recordCardText(page: Page) {
  const { relief: { side, light } } = JSON.parse(
    await readFile(new URL("../lib/share-card-layout.json", import.meta.url), "utf8"),
  ) as { relief: { side: string; light: string } };
  await page.addInitScript(() => {
    const target = window as unknown as { cardText: { text: string; font: string; fill: string }[] };
    target.cardText = [];
    const fillText = CanvasRenderingContext2D.prototype.fillText;
    CanvasRenderingContext2D.prototype.fillText = function (this: CanvasRenderingContext2D, text, ...rest) {
      const fill = typeof this.fillStyle === "string" ? this.fillStyle : "gradient";
      target.cardText.push({ text, font: this.font, fill });
      return fillText.call(this, text, ...rest);
    };
  });
  return async () => {
    const runs = await page.evaluate(() =>
      (window as unknown as { cardText: { text: string; font: string; fill: string }[] }).cardText);
    const relief = [side, light].map((colour) => colour.toLowerCase());
    return runs.filter((run) => !relief.includes(run.fill.toLowerCase()));
  };
}

test("an ayah picture has the glyphs of the selected Mushaf from every page it spans and no translator's name", async ({ page }) => {
  const cardText = await recordCardText(page);
  // 6:2 begins on page 128 of the Mushaf and ends on page 129.
  for (const [pageNumber, ids] of [[128, [1, 2, 3, 4]], [129, [5, 6]]] as const) {
    await page.route(`**/api/v1/quran/foundation/mushafs/5/pages/${pageNumber}`, (route) => {
      const data = foundationPage(5, pageNumber);
      route.fulfill({ json: { ...data, words: foundationPage(5, 128).words
        .filter((word) => (ids as readonly number[]).includes(Number(word.id)))
        .map((word) => ({ ...word, page_number: pageNumber })) } });
    });
  }
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await page.getByRole("button", { name: "Поделиться аятом: Аят 6:2" }).click();
  await expect(page.getByRole("dialog", { name: "Поделиться аятом" })
    .getByRole("img", { name: "Картинка аята 6:2" })).toBeVisible();

  const runs = await cardText();
  // Word by word in the Mushaf's font, the ayah's end sign last.
  expect(runs.filter((run) => run.font.includes("qf-mushaf-5")).map((run) => run.text))
    .toEqual(foundationPage(5, 128).words.filter((word) => Number(word.id) > 2).map((word) => word.text));
  expect(runs.map((run) => run.text)).toContain("Аль-Анам · 6:2");
  expect(runs.map((run) => run.text)).toContain("iqro.forum");
  expect(runs.some((run) => /Elmir Kuliev/.test(run.text))).toBe(false);
});

test("an ayah picture is drawn in the plain script, unchanged, when the Mushaf's pages are late", async ({ page }) => {
  const cardText = await recordCardText(page);
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await page.route("**/api/v1/quran/foundation/mushafs/5/pages/*", async (route) => {
    await new Promise((resolve) => setTimeout(resolve, 6000));
    await route.fallback();
  });
  await page.getByRole("button", { name: "Поделиться аятом: Аят 6:1" }).click();
  const picture = page.getByRole("dialog", { name: "Поделиться аятом" })
    .getByRole("img", { name: "Картинка аята 6:1" });
  await expect(picture).toBeVisible({ timeout: 10_000 });
  const arabic = (await cardText()).filter((run) => run.font.includes("IQRO Share Arabic") && !run.font.includes("Serif"));
  // The ayah's own words, then its end sign.
  expect(arabic.map((run) => run.text).join(" ")).toBe(`${ayahs[0].text_uthmani} \u06dd١`);
});

test("selected words are shared as a part of the ayah: its words alone, no meaning, no end sign", async ({ page }) => {
  const cardText = await recordCardText(page);
  const shared = await captureWebShare(page);
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  const text = page.locator(".quran-content-surface");
  // The first word of 6:2, then with Shift the second: two of its three words.
  await text.locator('.quran-word[data-word-key="6:2:1"]').dblclick();
  await text.locator('.quran-word[data-word-key="6:2:2"]').click({ modifiers: ["Shift"] });
  await page.getByTestId("word-range-bar").getByTestId("word-range-share").click();
  const dialog = page.getByRole("dialog", { name: "Поделиться аятом" });
  await expect(dialog.getByText("Аль-Анам · из аята 6:2")).toBeVisible();
  await expect(dialog.getByRole("img", { name: "Картинка аята 6:2" })).toBeVisible();

  const words = foundationPage(5, 128).words.filter((word) => [3, 4].includes(Number(word.id))).map((word) => word.text);
  const runs = (await cardText()).map((run) => run.text);
  expect(runs.slice(0, 2)).toEqual(words);
  expect(runs).toContain("Аль-Анам · из аята 6:2");
  // Neither the third word, nor the ayah's end sign, nor a meaning of the whole ayah.
  expect(runs).toHaveLength(4);

  await dialog.getByRole("button", { name: "Поделиться", exact: true }).click();
  const link = new URL("/ru/quran/madani-hafs/surah/6/ayah/2", page.url()).href;
  await expect.poll(shared).toMatchObject({
    title: "Аль-Анам · из аята 6:2",
    text: `${ayahs[1].text_uthmani.split(" ").slice(0, 2).join(" ")}\n\nЧитать в IQRO: ${link}`,
  });
});

test("without the share dialog's code an ayah still goes as text, and the next press loads it", async ({ page }) => {
  const pageErrors: string[] = [];
  page.on("pageerror", (error) => pageErrors.push(error.message));
  const shared = await captureWebShare(page);
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(page.getByText("Хвала Аллаху", { exact: true })).toBeVisible();

  await page.route("**/_next/static/chunks/**", (route) => route.abort());
  await page.getByRole("button", { name: "Поделиться аятом: Аят 6:1" }).click();
  const link = new URL("/ru/quran/madani-hafs/surah/6/ayah/1", page.url()).href;
  await expect.poll(shared).toEqual({
    title: "Аль-Анам · 6:1",
    text: `${ayahs[0].text_uthmani}\n\n«Хвала Аллаху»\n\nЧитать в IQRO: ${link}`,
    files: 0,
  });
  await expect(page.getByRole("dialog")).toHaveCount(0);
  await expect(page.locator("#quran-ayah-6-1")).toBeVisible();

  await page.unroute("**/_next/static/chunks/**");
  await page.getByRole("button", { name: "Поделиться аятом: Аят 6:1" }).click();
  await expect(page.getByRole("dialog", { name: "Поделиться аятом" })
    .getByRole("img", { name: "Картинка аята 6:1" })).toBeVisible();
  expect(pageErrors).toEqual([]);
});

test("an ayah picture that cannot be drawn is reported and the link still copies", async ({ page }) => {
  await page.addInitScript(() => {
    const target = window as unknown as { copiedLink?: string };
    HTMLCanvasElement.prototype.toBlob = function (callback: BlobCallback) { callback(null); };
    Object.defineProperty(navigator, "clipboard", {
      configurable: true,
      value: { writeText: async (text: string) => { target.copiedLink = text; } },
    });
  });
  await page.goto("/ru/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await page.getByRole("button", { name: "Поделиться аятом: Аят 6:2" }).click();
  const dialog = page.getByRole("dialog", { name: "Поделиться аятом" });
  await expect(dialog.getByRole("alert")).toHaveText("Не удалось подготовить картинку. Ссылкой поделиться можно.");
  await expect(dialog.getByRole("img")).toHaveCount(0);
  await expect(dialog.getByRole("button", { name: "Скачать картинку" })).toHaveCount(0);
  await dialog.getByRole("button", { name: "Скопировать ссылку" }).click();
  await expect(dialog.getByRole("status").filter({ hasText: "Ссылка скопирована" })).toBeVisible();
  expect(await page.evaluate(() => (window as unknown as { copiedLink?: string }).copiedLink))
    .toBe(new URL("/ru/quran/madani-hafs/surah/6/ayah/2", page.url()).href);
});

test("reading place is remembered automatically and retries a revision conflict", async ({ page }) => {
  const session = {
    token_type: "Bearer",
    access_token: "reading-place-access-token",
    expires_in: 900,
    access_expires_at: "2026-08-29T10:15:00Z",
    user: {
      id: "00000000-0000-7000-8000-000000000711",
      status: "active",
      preferred_locale: "ru",
      email: "reader@example.com",
    },
    device: {
      id: "00000000-0000-7000-8000-000000000712",
      platform: "web",
      locale: "ru",
      app_version: "1.0.0",
      bootstrap_generation: 1,
    },
  };
  let revision = 4;
  const putPayloads: Record<string, unknown>[] = [];
  const readingPosition = () => ({
    id: "00000000-0000-7000-8000-000000000713",
    edition_code: "madani-hafs",
    page_number: 128,
    ayah: {
      id: ayahs[0].id,
      surah_number: 6,
      ayah_number: 1,
    },
    progress_percent: "21.19",
    revision,
    last_read_at: "2026-08-29T09:00:00Z",
    client_updated_at: "2026-08-29T09:00:00Z",
  });

  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ json: session }));
  await page.route("**/api/v1/me/reading-position/madani-hafs", async (route) => {
    if (route.request().method() === "GET") {
      return route.fulfill({ json: readingPosition() });
    }
    const payload = route.request().postDataJSON() as Record<string, unknown>;
    putPayloads.push(payload);
    if (putPayloads.length === 1) {
      expect(payload.base_revision).toBe(4);
      revision = 5;
      return route.fulfill({
        status: 409,
        contentType: "application/problem+json",
        json: {
          status: 409,
          code: "sync_revision_conflict",
          detail: "Sync conflict: revision_mismatch.",
        },
      });
    }
    expect(payload.base_revision).toBe(5);
    revision = 6;
    return route.fulfill({ json: {
      ...readingPosition(),
      page_number: Number(payload.page_number),
      ayah: {
        id: ayahs[1].id,
        surah_number: Number(payload.surah_number),
        ayah_number: Number(payload.ayah_number),
      },
    } });
  });

  await page.goto("/quran?surah=6");
  await expect(page.getByRole("button", { name: "📍 Запомнить место" })).toHaveCount(0);
  await page.waitForTimeout(1500);
  expect(putPayloads).toHaveLength(0);

  await page.getByLabel(/Аят суры/).selectOption("2");
  await expect.poll(() => putPayloads.length, { timeout: 7000 }).toBe(2);
  expect(putPayloads[1]).toMatchObject({
    page_number: 128,
    surah_number: 6,
    ayah_number: 2,
    base_revision: 5,
  });
});

test("text Quran exposes the shared reciter controls and plays each ayah", async ({ page }) => {
  await page.goto("/quran?surah=6");
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();

  const recitationSelect = page.getByLabel("Чтец Quran.Foundation");
  await expect(recitationSelect).toBeVisible();
  await expect(recitationSelect.locator("option")).toHaveCount(2);

  const firstAyah = page.locator(".ayah-card").first();
  const secondAyah = page.locator(".ayah-card").nth(1);
  const playButton = firstAyah.getByRole("button", { name: "Воспроизвести: Аят 6:1" });
  const repeatButton = firstAyah.getByRole("button", { name: "Повтор аята: Аят 6:1" });
  const speedButton = firstAyah.getByRole("button", { name: "Скорость: 1×" });
  await expect(playButton).toHaveText("▶");
  await expect(playButton).not.toHaveClass(/is-active/);
  await expect(repeatButton).toHaveText("🔁");
  await expect(repeatButton).not.toHaveClass(/is-active/);
  await expect(speedButton).toHaveText("1×");
  await expect(speedButton).not.toHaveClass(/is-active/);
  await expect(firstAyah.getByRole("button", { name: "Отметить как прочитанное" })).toHaveCount(0);
  await expect(
    firstAyah.getByRole("button", { name: "Добавить в закладки" }).locator(".favorite-bookmark-icon"),
  ).toBeVisible();

  await speedButton.click();
  const advancedPlayer = page.getByRole("region", { name: "Расширенный аудиоплеер" });
  await expect(advancedPlayer.getByLabel("Скорость", { exact: true }))
    .toHaveValue("1.25");
  const fasterButton = firstAyah.getByRole("button", { name: "Скорость: 1,25×" });
  await expect(fasterButton).toHaveText("1,25×");
  await expect(fasterButton).toHaveClass(/is-active/);

  await playButton.click();
  const audio = page.locator(".mushaf-audio-now-playing audio[src]");
  await expect(audio).toHaveAttribute("src", tracks[5].asset.url);
  await expect(firstAyah).toHaveClass(/is-audio-active/);
  await expect(page.getByText(/Махер аль-Муайкли · Муратталь · аят 6:1/)).toBeVisible();
  const pauseButton = firstAyah.getByRole("button", { name: "Поставить на паузу: Аят 6:1" });
  await expect(pauseButton).toHaveText("⏸");
  await expect(pauseButton).toHaveClass(/is-active/);

  await pauseButton.click();
  await expect(page.getByText("Пауза · позиция сохранена", { exact: true })).toBeVisible();
  const continueButton = firstAyah.getByRole("button", { name: "Продолжить: Аят 6:1" });
  await expect(continueButton).toHaveText("▶");
  await continueButton.click();
  await expect(page.getByText("Воспроизводится", { exact: true })).toBeVisible();

  await repeatButton.click();
  await expect(advancedPlayer.getByLabel("Режим повтора", { exact: true })).toHaveValue("ayah");
  const activeRepeatButton = firstAyah.getByRole("button", { name: "Режим повтора: Без повтора" });
  await expect(activeRepeatButton).toHaveAttribute("aria-pressed", "true");
  await expect(activeRepeatButton).toHaveClass(/is-active/);

  await secondAyah.getByRole("button", { name: "Повтор аята: Аят 6:2" }).click();
  await expect(secondAyah).toHaveClass(/is-audio-active/);
  await expect(secondAyah.getByRole("button", { name: "Режим повтора: Без повтора" })).toHaveAttribute("aria-pressed", "true");
  await expect(firstAyah.getByRole("button", { name: "Повтор аята: Аят 6:1" })).toHaveAttribute("aria-pressed", "false");
  await expect(page.getByText(/Махер аль-Муайкли · Муратталь · аят 6:2/)).toBeVisible();

  await secondAyah.getByRole("button", { name: "Режим повтора: Без повтора" }).click();
  await expect(page.getByLabel("Режим повтора", { exact: true })).toHaveValue("off");
  await page.getByLabel("Скорость", { exact: true }).selectOption("1.5");
  await expect(firstAyah.getByRole("button", { name: "Скорость: 1,5×" })).toBeVisible();
});

test("advanced player handles ranges, repeat, learning pauses, speed and sleep", async ({ page }) => {
  await page.goto("/quran?surah=6");
  await page.getByRole("button", { name: /Мусхаф/ }).click();

  await expect(page.getByLabel("Начало диапазона аятов").locator("option")).toHaveCount(2);
  await page.getByLabel("Начало диапазона аятов").selectOption("1");
  await page.getByLabel("Конец диапазона аятов").selectOption("2");
  await page.getByLabel("Скорость").selectOption("1.5");
  await page.getByLabel("Пауза между аятами").selectOption("500");
  await page.getByRole("button", { name: "▶ Воспроизвести диапазон" }).click();

  const audio = page.locator(".mushaf-audio-now-playing audio[src]");
  await expect(page.getByText("Диапазон 6:1–6:2", { exact: true })).toBeVisible();
  await expect(audio).toHaveJSProperty("playbackRate", 1.5);

  await audio.evaluate((element) => {
    const media = element as HTMLAudioElement;
    media.currentTime = 0.97;
    media.dispatchEvent(new Event("timeupdate"));
  });
  await expect(page.getByText("Пауза между аятами · 0,5 с", { exact: true })).toBeVisible();
  await page.waitForTimeout(550);
  expect(await audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(1);

  await page.getByLabel("Пауза между аятами").selectOption("0");
  await page.getByLabel("Режим повтора").selectOption("selection");
  await audio.evaluate((element) => {
    const media = element as HTMLAudioElement;
    media.currentTime = 1.97;
    media.dispatchEvent(new Event("timeupdate"));
  });
  await expect.poll(() => audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(0);

  const ayahRegions = page.getByRole("button", { name: "Аят 6:2", exact: true });
  await ayahRegions.first().click();
  await page.getByRole("button", { name: "▶ Аят 6:2", exact: true }).click();
  await page.getByLabel("Режим повтора").selectOption("ayah");
  await audio.evaluate((element) => {
    const media = element as HTMLAudioElement;
    media.currentTime = 1.97;
    media.dispatchEvent(new Event("timeupdate"));
  });
  await expect.poll(() => audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(1);

  await page.getByLabel("Таймер сна").selectOption("ayah");
  await audio.evaluate((element) => {
    const media = element as HTMLAudioElement;
    media.currentTime = 1.97;
    media.dispatchEvent(new Event("timeupdate"));
  });
  await expect(page.getByText("Таймер сна остановил воспроизведение после аята", { exact: true })).toBeVisible();
});

test("player preserves the cursor after interruption and registers Media Session controls", async ({ page }) => {
  await page.goto("/quran?surah=6");
  await page.getByRole("button", { name: /Мусхаф/ }).click();
  const ayahRegions = page.getByRole("button", { name: "Аят 6:2", exact: true });
  await ayahRegions.first().click();
  await page.getByRole("button", { name: "▶ Аят 6:2", exact: true }).click();

  const audio = page.locator(".mushaf-audio-now-playing audio[src]");
  await audio.evaluate((element) => element.dispatchEvent(new Event("waiting")));
  await expect(page.getByText("Буферизация · позиция сохранена", { exact: true })).toBeVisible();
  await audio.evaluate((element) => element.dispatchEvent(new Event("playing")));
  await expect(page.getByText("Воспроизводится", { exact: true })).toBeVisible();
  await audio.evaluate((element) => {
    const media = element as HTMLAudioElement;
    media.currentTime = 1.4;
    media.dispatchEvent(new Event("pause"));
  });
  await expect(page.getByText("Пауза · позиция сохранена", { exact: true })).toBeVisible();
  await audio.evaluate((element) => void (element as HTMLAudioElement).play());
  expect(await audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(1.4);
  await expect(page.getByText("Воспроизводится", { exact: true })).toBeVisible();

  const mediaSession = await page.evaluate(() => {
    const handlers = (window as typeof window & {
      __mediaSessionHandlers: Record<string, unknown>;
    }).__mediaSessionHandlers;
    return {
      title: navigator.mediaSession.metadata?.title,
      actions: Object.entries(handlers)
        .filter(([, handler]) => typeof handler === "function")
        .map(([action]) => action)
        .sort(),
    };
  });
  expect(mediaSession.title).toBe("Аят 6:2");
  expect(mediaSession.actions).toEqual([
    "nexttrack",
    "pause",
    "play",
    "previoustrack",
    "seekbackward",
    "seekforward",
    "stop",
  ]);
});

test("minute sleep timer stops playback without losing the current position", async ({ page }) => {
  await page.goto("/audio");
  await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();
  await page.getByTestId("global-audio-player")
    .getByRole("button", { name: "Развернуть плеер", exact: true })
    .click();
  const audio = page.locator(".audio-player-bar audio");
  await audio.evaluate((element) => {
    (element as HTMLAudioElement).currentTime = 0.4;
  });

  await page.clock.install();
  await page.getByLabel("Таймер сна").selectOption("5");
  await expect(page.getByText("Осталось 5:00", { exact: true })).toBeVisible();
  await page.clock.fastForward("05:00");
  await expect(page.getByText(/Таймер сна остановил воспроизведение/)).toBeVisible();
  expect(await audio.evaluate((element) => (element as HTMLAudioElement).currentTime)).toBe(0.4);
});

for (const viewport of [
  { name: "mobile", width: 375, height: 812 },
  { name: "tablet", width: 768, height: 1024 },
  { name: "desktop", width: 1440, height: 1000 },
]) {
  test(`source page remains visible and ayahs selectable on ${viewport.name}`, async ({ page }) => {
    await page.setViewportSize({ width: viewport.width, height: viewport.height });
    await page.goto("/ru/quran?surah=6");

    const sheet = page.locator(".qf-mushaf-sheet").filter({ visible: true }).last();
    await expect(sheet).toBeVisible();
    const box = await sheet.boundingBox();
    expect(box?.width).toBeGreaterThan(0);
    expect(box!.width).toBeLessThanOrEqual(viewport.width);
    const fragments = page.getByRole("button", { name: "Аят 6:2", exact: true });
    await expect(fragments).toHaveCount(2);
    await fragments.last().click();
    await expect(fragments.first()).toHaveClass(/is-selected/);
    await expect(fragments.last()).toHaveClass(/is-selected/);
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
      await page.evaluate(() => document.documentElement.clientWidth),
    );
  });
}

test("Mushaf opens by default as a full-width mobile reader with RTL swipe navigation", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 760 });
  await page.goto("/quran?surah=6");

  const layout = page.locator(".quran-page-layout").filter({ visible: true });
  await expect(layout).toHaveClass(/is-reader-immersive/);
  const reader = layout.locator(".mushaf-reader-surface");
  const stage = reader.locator(".mushaf-page-container");
  const image = reader.locator(".mushaf-page-turn .qf-mushaf-view");
  await expect(image).toHaveAttribute("data-page-number", "128");
  await expect(reader).toBeInViewport();
  await expect(page.locator(".mobile-navigation")).toBeHidden();
  await expect(reader).toHaveCSS("padding-left", "0px");
  await expect(reader).toHaveCSS("padding-right", "0px");
  await expect(reader.locator(".mushaf-reader-toolbar")).toBeHidden();
  await expect(reader.locator(".mushaf-reader-toolbar-button").filter({ visible: true })).toHaveCount(0);
  await expect(reader.locator(".mushaf-page-navigation")).toBeHidden();

  const readerBox = await reader.boundingBox();
  expect(readerBox).not.toBeNull();
  expect(readerBox!.x).toBeLessThanOrEqual(1);
  expect(readerBox!.width).toBeGreaterThanOrEqual(319);
  expect(readerBox!.y).toBe(0);
  expect(readerBox!.height).toBe(760);
  expect(await reader.evaluate((element) => getComputedStyle(element).order)).toBe("2");
  expect(
    await layout.locator(".quran-audio-surface").evaluate((element) => getComputedStyle(element).order),
  ).toBe("3");

  await stage.dispatchEvent("pointerdown", {
    pointerId: 1,
    pointerType: "touch",
    isPrimary: true,
    clientX: 70,
    clientY: 360,
  });
  await stage.dispatchEvent("pointerup", {
    pointerId: 1,
    pointerType: "touch",
    isPrimary: true,
    clientX: 250,
    clientY: 365,
  });
  await expect(image).toHaveAttribute("data-page-number", "129");
  await expect(reader.locator(".mushaf-page-turn")).toHaveAttribute("data-page-turn", "next");

  await stage.dispatchEvent("pointerdown", {
    pointerId: 2,
    pointerType: "touch",
    isPrimary: true,
    clientX: 250,
    clientY: 360,
  });
  await stage.dispatchEvent("pointerup", {
    pointerId: 2,
    pointerType: "touch",
    isPrimary: true,
    clientX: 70,
    clientY: 365,
  });
  await expect(image).toHaveAttribute("data-page-number", "128");
  await expect(reader.locator(".mushaf-page-turn")).toHaveAttribute("data-page-turn", "previous");
  await page.getByRole("toolbar").getByRole("button", { name: "Настройки чтения", exact: true }).click();
  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await expect(page.locator(".mobile-navigation")).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
    await page.evaluate(() => document.documentElement.clientWidth),
  );
});

test.describe("Mushaf touch gestures over ayahs", () => {
  test.use({ hasTouch: true, viewport: { width: 390, height: 844 } });

  for (const variant of [
    { value: "5", view: ".qf-mushaf-view" },
  ]) {
    test(`swipes turn ${variant.value} pages while taps still select ayahs`, async ({ page }) => {
      await page.emulateMedia({ reducedMotion: "reduce" });
      await page.goto("/ru/quran?surah=6");
      await page.getByRole("toolbar").getByRole("button", { name: "Настройки чтения", exact: true }).click();
      await page.getByLabel("Вариант Мусхафа").selectOption(variant.value);
      await page.getByRole("button", { name: "Открыть читалку", exact: true }).click();

      const stage = page.locator(".mushaf-page-container").filter({ visible: true });
      const view = stage.locator(variant.view);
      const ayah = stage.locator('[data-ayah-key="6:2"]').last();
      await expect(view).toHaveAttribute("data-page-number", "128");
      const touch = await page.context().newCDPSession(page);
      const swipeAyah = async (dx: number, dy = 0) => {
        await ayah.evaluate((element) => element.scrollIntoView({ block: "center", behavior: "instant" }));
        const box = (await ayah.boundingBox())!;
        const x = box.x + box.width / 2;
        const y = box.y + box.height / 2;
        await touch.send("Input.dispatchTouchEvent", {
          type: "touchStart", touchPoints: [{ x, y }],
        });
        for (let step = 1; step <= 4; step += 1) {
          await touch.send("Input.dispatchTouchEvent", {
            type: "touchMove", touchPoints: [{ x: x + dx * step / 4, y: y + dy * step / 4 }],
          });
        }
        await touch.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
      };

      await swipeAyah(72);
      await expect(view).toHaveAttribute("data-page-number", "129");
      await expect(stage.locator("[data-ayah-key].is-selected")).toHaveCount(0);
      await swipeAyah(-72);
      await expect(view).toHaveAttribute("data-page-number", "128");
      await expect(stage.locator("[data-ayah-key].is-selected")).toHaveCount(0);
      await swipeAyah(8, 72);
      await expect(view).toHaveAttribute("data-page-number", "128");
      await ayah.tap();
      await expect(ayah).toHaveClass(/is-selected/);
      await touch.detach();
    });

    test(`${variant.value} reader retains page and selection across rotation and overlay controls`, async ({ page }) => {
      test.setTimeout(60_000);
      await page.emulateMedia({ reducedMotion: "reduce" });
      await page.goto("/ru/quran?surah=6");
      const layout = page.locator(".quran-page-layout").filter({ visible: true });
      const actions = page.getByRole("toolbar");
      await actions.getByRole("button", { name: "Настройки чтения", exact: true }).click();
      await page.getByLabel("Вариант Мусхафа").selectOption(variant.value);
      await page.getByRole("button", { name: "Открыть читалку", exact: true }).click();
      const stage = layout.locator(".mushaf-page-container");
      const view = stage.locator(variant.view);
      const sheet = stage.locator(".qf-mushaf-sheet");
      const ayah = stage.locator('[data-ayah-key="6:2"]').last();
      await expect(view).toHaveAttribute("data-page-number", "128");
      await ayah.tap();
      await expect(ayah).toHaveClass(/is-selected/);
      const portrait = (await sheet.boundingBox())!;
      expect(portrait.width).toBeCloseTo(390, 0);
      expect(portrait.y).toBeGreaterThanOrEqual(0);
      expect(portrait.y + portrait.height).toBeLessThanOrEqual(844);

      await page.setViewportSize({ width: 844, height: 390 });
      await expect(layout).toHaveClass(/is-reader-immersive/);
      await expect(layout).toHaveAttribute("data-reader-orientation", "landscape");
      await expect(stage).toHaveCSS("height", "390px");
      const landscape = (await sheet.boundingBox())!;
      expect(landscape.width).toBeCloseTo(844, 0);
      expect(landscape.height / landscape.width).toBeCloseTo(portrait.height / portrait.width, 2);
      expect(landscape.height).toBeGreaterThan(390);
      await stage.evaluate((element) => { element.scrollTop = 300; });
      await expect(stage).toHaveJSProperty("scrollTop", 300);
      await expect(view).toHaveAttribute("data-page-number", "128");
      await expect(ayah).toHaveClass(/is-selected/);

      const notes = actions.getByRole("button", { name: "Перевод и тафсир", exact: true });
      await notes.click();
      const dialog = page.getByRole("dialog");
      await expect(dialog).toBeVisible();
      const panelBox = (await dialog.boundingBox())!;
      expect(panelBox.y).toBe(0);
      expect(panelBox.height).toBe(390);
      expect(panelBox.x).toBeGreaterThanOrEqual(0);
      expect(panelBox.x + panelBox.width).toBeLessThanOrEqual(844);
      const close = dialog.getByRole("button", { name: "Закрыть", exact: true });
      await expect(close).toBeFocused();
      const closeBox = await close.boundingBox();
      await dialog.locator(".reader-panel-body").evaluate((element) => { element.scrollTop = element.scrollHeight; });
      expect(await close.boundingBox()).toEqual(closeBox);
      await page.keyboard.press("Shift+Tab");
      expect(await dialog.evaluate((element) => element.contains(document.activeElement))).toBe(true);
      await expect(stage).toHaveJSProperty("inert", true);
      await page.keyboard.press("Escape");
      await expect(notes).toBeFocused();
      await page.setViewportSize({ width: 390, height: 700 });
      await expect(layout).toHaveAttribute("data-reader-orientation", "portrait");
      await expect(stage).toHaveCSS("height", "700px");
      await expect(stage).toHaveJSProperty("scrollTop", 0);
      await expect(view).toHaveAttribute("data-page-number", "128");
      await expect(ayah).toHaveClass(/is-selected/);
      await actions.getByRole("button", { name: "Перевод и тафсир", exact: true }).click();
      await expect(page.getByRole("dialog").getByText("Хвала Аллаху", { exact: true })).toBeVisible();
      await page.keyboard.press("Escape");
      await stage.tap({ position: { x: 5, y: 5 } });
      await expect(actions.getByRole("button")).toHaveCount(1);
      await actions.getByRole("button", { name: "Меню читалки", exact: true }).click();
      await actions.getByRole("button", { name: "Выйти из читалки", exact: true }).click();
      await expect(layout).not.toHaveClass(/is-reader-immersive/);
      await expect(page.locator(".app-header")).toBeVisible();
      await page.getByRole("button", { name: "Открыть читалку", exact: true }).click();
      await expect(layout).toHaveClass(/is-reader-immersive/);
      await expect(view).toHaveAttribute("data-page-number", "128");
      await expect(ayah).toHaveClass(/is-selected/);
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
    });
  }
});

test("quran navigation exposes juz, hizb, rub and exact ayah jumps", async ({ page }) => {
  await page.setViewportSize({ width: 900, height: 600 });
  const nextSurah = {
    ...surah,
    id: "00000000-0000-7000-8000-000000000007",
    number: 7,
    name_ar: "الأعراف",
    name_en: "Al-A'raf",
    name_ru: "Аль-Араф",
    ayah_count: 1,
    first_page: 151,
  };
  const nextSurahAyah = {
    ...ayahs[0],
    id: "00000000-0000-7000-8200-000000000007",
    surah_number: 7,
    text_uthmani: "المص",
    pages: [151],
  };
  await page.route("**/api/v1/quran/editions/madani-hafs/surahs", (route) =>
    route.fulfill({ json: [surah, nextSurah] }),
  );
  await page.route("**/api/v1/quran/editions/madani-hafs/surahs/7/ayahs", (route) =>
    route.fulfill({ json: [nextSurahAyah] }),
  );
  await page.route("**/api/v1/quran/foundation/mushafs/5/pages/151", (route) =>
    route.fulfill({json: {...foundationPage(5, 151), verse_mapping: {"7": "1"},
      words: foundationPage(5, 151).words.filter((word) => word.verse_id === 1)}}),
  );
  await page.goto("/quran?surah=6");

  await expect(page.getByLabel("Джуз (1-30)").locator("option")).toHaveCount(31);
  await expect(page.getByLabel("Хизб (1-60)").locator("option")).toHaveCount(61);
  await expect(page.getByLabel("Руб аль-хизб (1-240)").locator("option")).toHaveCount(241);
  await expect(page.getByLabel(/Аят суры/).locator("option")).toHaveCount(3);

  await page.getByRole("button", { name: "Тафсир", exact: true }).click();
  await page.getByLabel("Выбор суры (1–114)").selectOption("7");
  await expect(page.getByRole("button", { name: "Тафсир", exact: true })).toHaveClass(/btn-primary/);
  await expect(page.locator(".qf-mushaf-view")).toHaveCount(0);
  await expect(page.locator("#quran-ayah-7-1")).toHaveClass(/is-navigation-target/);
  await expect(page.locator("#quran-ayah-7-1 .quran-arabic-text")).toContainText("المص");

  await page.getByLabel("Выбор суры (1–114)").selectOption("6");
  await expect(page.getByLabel(/Аят суры/).locator("option")).toHaveCount(3);
  await page.getByLabel(/Аят суры/).selectOption("2");
  await expect(page.getByRole("button", { name: "Тафсир", exact: true })).toHaveClass(/btn-primary/);
  await expect(page.locator(".qf-mushaf-view")).toHaveCount(0);
  await expect(page.locator("#quran-ayah-6-2")).toHaveClass(/is-navigation-target/);
  await expect(page.locator("#quran-ayah-6-2 .quran-arabic-text")).toContainText(
    "هُوَ ٱلَّذِى خَلَقَكُم",
  );
  await expect.poll(() => page.locator("#quran-ayah-6-2").evaluate((element) => {
    const rect = element.getBoundingClientRect();
    return rect.top < window.innerHeight && rect.bottom > 0;
  })).toBe(true);

  await page.getByRole("button", { name: /Мусхаф/ }).click();
  await page.getByLabel("Выбор суры (1–114)").selectOption("7");
  await expect(page.getByRole("button", { name: /Мусхаф/ })).toHaveClass(/btn-primary/);
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "151");
  const selectedMushafAyah = page.getByRole("button", { name: "Аят 7:1", exact: true });
  await expect(selectedMushafAyah).toHaveClass(/is-selected/);
  await expect(selectedMushafAyah).toHaveAttribute("aria-pressed", "true");
  await expect.poll(() => selectedMushafAyah.evaluate((element) => {
    const rect = element.getBoundingClientRect();
    return rect.top < window.innerHeight && rect.bottom > 0;
  })).toBe(true);

  await page.getByLabel("Выбор суры (1–114)").selectOption("6");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  await expect(page.locator('[data-ayah-key="6:1"].is-selected')).toHaveCount(1);
  await page.getByLabel(/Аят суры/).selectOption("2");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
  await expect(page.locator('[data-ayah-key="6:2"].is-selected')).toHaveCount(2);

  await page.getByLabel("Хизб (1-60)").selectOption("13");
  await expect(page.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
  await expect(page.locator('[data-ayah-key="6:2"].is-selected')).toHaveCount(2);
});


test.describe("Selected ayah controls in the mobile reader", () => {
  test.use({ viewport: { width: 390, height: 844 } });

  async function turnPage(page: Page) {
    const stage = page.locator(".mushaf-page-container").filter({ visible: true });
    await stage.dispatchEvent("pointerdown", { pointerId: 9, pointerType: "touch", isPrimary: true, clientX: 70, clientY: 360 });
    await stage.dispatchEvent("pointerup", { pointerId: 9, pointerType: "touch", isPrimary: true, clientX: 250, clientY: 360 });
    await expect(stage.locator(".mushaf-page-turn .qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
  }

  test("plays only the selected ayah, pauses on selection and page changes, and retains audio settings", async ({ page }) => {
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const actions = page.getByRole("toolbar");
    const audio = layout.locator(".mushaf-audio-now-playing audio");
    await expect(actions.getByRole("button", { name: "Читать страницу" })).toBeEnabled();
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2", exact: true }).click();
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await expect(audio).toHaveAttribute("src", tracks[5].asset.url);
    await expect(audio).toHaveJSProperty("currentTime", 1);
    await audio.evaluate((element) => { (element as HTMLAudioElement).currentTime = 1.4; });
    await actions.getByRole("button", { name: "Пауза — аят 6:2" }).click();
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await expect(audio).toHaveJSProperty("currentTime", 1.4);
    await audio.evaluate((element) => { (element as HTMLAudioElement).currentTime = 1.98; element.dispatchEvent(new Event("timeupdate")); });
    await expect(actions.getByRole("button", { name: "Воспроизвести аят 6:2" })).toBeVisible();
    await expect(audio).toHaveJSProperty("currentTime", 2);
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await layout.locator('[data-ayah-key="6:1"]').click();
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("paused");
    await expect(layout.locator(".is-playing[data-ayah-key]")).toHaveCount(0);
    await actions.getByRole("button", { name: "Воспроизвести аят 6:1" }).click();
    await expect(audio).toHaveJSProperty("currentTime", 0);
    await turnPage(page);
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("paused");
    await expect(actions.getByRole("button", { name: "Читать страницу" })).toBeEnabled();
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await expect(layout.locator(".mushaf-page-turn .qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
    await actions.getByRole("button", { name: "Настройки чтения", exact: true }).click();
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("paused");
    await layout.locator(".reader-settings-navigation").getByRole("button", { name: "Аудио", exact: true }).click();
    const audioPanel = layout.locator(".reader-panel-audio");
    await audioPanel.getByRole("button", { name: "Повтор, диапазон и таймер", exact: true }).click();
    await audioPanel.getByLabel("Скорость").selectOption("1.5");
    await page.getByRole("button", { name: "Открыть читалку", exact: true }).click();
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await expect(audio).toHaveJSProperty("playbackRate", 1.5);
    await expect(layout.locator(".mushaf-page-turn .qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
  });

  test("the reader's player has no skip buttons, changes the Mushaf reciter by name and folds by a swipe", async ({ page }) => {
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const actions = page.getByRole("toolbar");
    const audio = layout.locator(".mushaf-audio-now-playing audio");
    const player = layout.locator(".reader-selected-audio");
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await expect(player).toContainText("Аят 6:2");
    await expect(actions.getByRole("button", { name: /сура|аят$/i })).toHaveCount(0);
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2", exact: true }).click();
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await expect(audio).toHaveAttribute("src", tracks[5].asset.url);

    // The reciter's name opens the timed reciters, by name, with a search.
    await actions.getByRole("button", { name: `Чтец Мусхафа: ${reciter.name_ru}. Выбрать другого` }).click();
    const sheet = page.getByRole("dialog", { name: "Чтец Мусхафа" });
    await expect(sheet.getByRole("listitem")).toHaveText([new RegExp(reciter.name_ru), new RegExp(alternateReciter.name_ru)]);
    await expect(sheet.getByRole("button", { name: new RegExp(reciter.name_ru) })).toHaveAttribute("aria-pressed", "true");
    await sheet.getByRole("searchbox", { name: "Найти чтеца" }).fill("хусари");
    await expect(sheet.getByRole("listitem")).toHaveText([new RegExp(alternateReciter.name_ru)]);
    await sheet.getByRole("button", { name: new RegExp(alternateReciter.name_ru) }).click();
    await expect(sheet).toHaveCount(0);
    // The ayah that sounded starts again in the new voice.
    await expect(audio).toHaveAttribute("src", alternateTracks[5].asset.url);
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await expect(actions.getByRole("button", { name: `Чтец Мусхафа: ${alternateReciter.name_ru}. Выбрать другого` })).toBeVisible();
    await expect.poll(() => page.evaluate(() => localStorage.getItem("quran_reciter_preference_v2:mushaf")))
      .toContain(alternateRecitation.id);

    // A swipe folds the player into a round button that plays or pauses the
    // ayah and brings the player back.
    await swipe(page, player.locator(".reader-selected-audio-copy strong"), 60);
    const fab = layout.locator(".reader-selected-audio.is-folded .reader-ayah-fab");
    await expect(fab).toBeVisible();
    await expect(fab).toHaveAccessibleName(/аят 6:2$/);
    await expect(layout.locator(".reader-portrait-button")).toHaveCount(0);
    await fab.click();
    await expect(layout.locator(".reader-selected-audio.is-folded")).toHaveCount(0);
    await expect(layout.locator(".reader-portrait-button")).toBeVisible();
  });

  test("the play button reads the open page; speed and ayah repeat sit under the title; a page turn stops and folds the player", async ({ page }) => {
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const actions = page.getByRole("toolbar");
    const audio = layout.locator(".mushaf-audio-now-playing audio");
    const player = layout.locator(".reader-selected-audio");
    await expect(player).toContainText("Страница 128");
    // No ayah selected: the whole page, from its first ayah.
    await actions.getByRole("button", { name: "Читать страницу", exact: true }).click();
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:1" })).toBeVisible();
    await expect(audio).toHaveAttribute("src", tracks[5].asset.url);
    await expect(audio).toHaveJSProperty("currentTime", 0);
    await audio.evaluate((element) => { (element as HTMLAudioElement).currentTime = 1.2; element.dispatchEvent(new Event("timeupdate")); });
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await expect(player.locator("strong")).toContainText("Аят 6:2");

    // The Audio player's speeds, one step per press.
    const speed = actions.getByTestId("reader-speed");
    await expect(speed).toHaveText("1×");
    await speed.click();
    await expect(speed).toHaveText("1,25×");
    await expect(audio).toHaveJSProperty("playbackRate", 1.25);

    // Repeat holds the ayah that sounds.
    const repeat = actions.getByTestId("reader-repeat");
    await repeat.click();
    await expect(repeat).toHaveAttribute("aria-pressed", "true");
    await audio.evaluate((element) => { (element as HTMLAudioElement).currentTime = 1.98; element.dispatchEvent(new Event("timeupdate")); });
    await expect(audio).toHaveJSProperty("currentTime", 1);
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();

    // The sound never leaves its page.
    await turnPage(page);
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("paused");
    await expect(layout.locator(".reader-selected-audio.is-folded")).toBeVisible();
    await expect(layout.locator(".reader-ayah-fab")).toHaveAccessibleName("Читать страницу");
  });

  test("synchronizes a page deep link with the selected ayah and surah settings", async ({ page }) => {
    await page.goto("/ru/quran?surah=1&page=128");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const actions = page.getByRole("toolbar");
    await expect(layout.locator("#surah-navigation")).toHaveValue("6");
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await expect(layout.locator("audio")).toHaveAttribute("src", tracks[5].asset.url);
    await expect(layout.locator("audio")).toHaveJSProperty("currentTime", 1);
    await expect(layout.locator(".mushaf-page-turn .qf-mushaf-view")).toHaveAttribute("data-page-number", "128");
    await expect(layout.locator("#surah-navigation")).toHaveValue("6");
  });

  test("a delayed timing preparation stays paused after the reader moves to another page", async ({ page }) => {
    let release!: () => void;
    const held = new Promise<void>((resolve) => { release = resolve; });
    let requested = false;
    await page.route(`**/api/v1/recitations/${recitation.id}/surahs/6`, async (route) => {
      requested = true;
      await held;
      await route.fallback();
    });
    await page.goto("/ru/quran?surah=1&page=128");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await expect(page.getByRole("toolbar").getByRole("button", { name: "Воспроизвести аят 6:2" })).toBeDisabled();
    await expect.poll(() => requested).toBe(true);
    await turnPage(page);
    const response = page.waitForResponse(`**/api/v1/recitations/${recitation.id}/surahs/6`);
    release();
    await response;
    await expect(page.getByRole("toolbar").getByRole("button", { name: "Читать страницу" })).toBeEnabled();
    await expect(layout.locator("audio")).toHaveAttribute("src", tracks[5].asset.url);
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).not.toBe("playing");
  });

  test("system playback controls follow the selection even with the reader toolbar folded", async ({ page }) => {
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const actions = page.getByRole("toolbar");
    const systemAction = (name: string) => page.evaluate((action) => {
      const handlers = (window as unknown as { __mediaSessionHandlers: Record<string, (() => void) | null> }).__mediaSessionHandlers;
      handlers[action]?.();
    }, name);
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await turnPage(page);
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("paused");
    // Play on the lock screen reads the page that is open now, as its button does.
    await systemAction("play");
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("playing");
    await systemAction("pause");
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("paused");
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await layout.locator(".mushaf-page-container").click({ position: { x: 5, y: 5 } });
    await expect(actions).toHaveClass(/is-folded/);
    await systemAction("play");
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("playing");
    await actions.getByRole("button", { name: "Меню читалки", exact: true }).click();
    await expect(actions.getByRole("button", { name: "Пауза — аят 6:2" })).toBeVisible();
    await expect(layout.locator(".mushaf-page-turn .qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
  });

  test("late media metadata cannot restart playback after page navigation", async ({ page }) => {
    await page.goto("/ru/quran?surah=1&page=128");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    await expect(layout.locator("audio")).toHaveAttribute("src", tracks[5].asset.url);
    await page.evaluate(() => {
      Object.defineProperty(HTMLMediaElement.prototype, "load", { configurable: true, value() {} });
    });
    await layout.locator("#mushaf-recitation").selectOption(alternateRecitation.id, { force: true });
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    await page.getByRole("toolbar").getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await expect(layout.locator("audio")).toHaveAttribute("src", alternateTracks[5].asset.url);
    await turnPage(page);
    await layout.locator("audio").dispatchEvent("loadedmetadata");
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).not.toBe("playing");
    await expect(page.getByRole("toolbar").getByRole("button", { name: "Читать страницу" })).toBeEnabled();
    await expect(layout.locator(".mushaf-page-turn .qf-mushaf-view")).toHaveAttribute("data-page-number", "129");
  });

  test("a surah the reciter has no ayah timings for plays whole and says so", async ({ page }) => {
    await page.route(`**/api/v1/recitations/${recitation.id}/surahs/6`, (route) => route.fulfill({ json: { track: tracks[5], segments: [] } }));
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    await layout.locator('[data-ayah-key="6:2"]').last().click();
    const actions = page.getByRole("toolbar");
    await actions.getByRole("button", { name: "Воспроизвести аят 6:2" }).click();
    await expect(actions.getByText("У этого чтеца в этой суре нет разметки аятов — играет вся сура.")).toBeVisible();
    await expect(actions.getByText(/Не удалось воспроизвести аят/)).toHaveCount(0);
    await expect.poll(() => page.evaluate(() => navigator.mediaSession.playbackState)).toBe("playing");
  });
});

test.describe("Mushaf preloading and responsive gestures", () => {
  test.use({ hasTouch: true, viewport: { width: 390, height: 844 } });

  for (const variant of ["1", "5"]) {
    test(`${variant} preloads two pages in both directions and turns without another page request`, async ({ page }) => {
      await page.addInitScript((value) => localStorage.setItem("iqro_quran_mushaf_variant_v1", value), variant);
      const pageRequests = new Map<number, number>();
      const pattern = `**/api/v1/quran/foundation/mushafs/${variant}/pages/*`;
      await page.route(pattern, async (route) => {
        const number = Number(new URL(route.request().url()).pathname.split("/").at(-1));
        pageRequests.set(number, (pageRequests.get(number) || 0) + 1);
        return route.fallback();
      });
      await page.goto("/ru/quran?surah=6&page=128");
      const layout = page.locator(".quran-page-layout").filter({ visible: true });
      const stage = layout.locator(".mushaf-page-container");
      const view = stage.locator(".mushaf-page-turn .qf-mushaf-view");
      await expect(view).toHaveAttribute("data-page-number", "128");
      await expect.poll(() => [...pageRequests.keys()].sort((a, b) => a - b)).toEqual([126, 127, 128, 129, 130]);
        await expect.poll(() => page.evaluate((id) => [...document.fonts].filter((face) => face.status === "loaded" && face.family.startsWith(`qf-mushaf-${id}`)).length, variant)).toBe(variant === "1" ? 5 : 1);
      // A second HTTP request for a warm page would fail rather than mask a cache miss.
      await page.route(pattern, async (route) => {
        const number = Number(new URL(route.request().url()).pathname.split("/").at(-1));
        if (number >= 128 && number <= 130) {
          pageRequests.set(number, (pageRequests.get(number) || 0) + 1);
          return route.fulfill({ status: 503, json: { detail: "Warm navigation must not fetch again" } });
        }
        await route.fallback();
      });
      for (const number of [129, 130, 129, 128]) {
        const current = Number(await view.getAttribute("data-page-number"));
        const dx = number > current ? 32 : -32;
        await stage.dispatchEvent("pointerdown", { pointerId: 91, pointerType: "touch", isPrimary: true, clientX: 180, clientY: 300 });
        await stage.dispatchEvent("pointerup", { pointerId: 91, pointerType: "touch", isPrimary: true, clientX: 180 + dx, clientY: 300 });
        await expect(view).toHaveAttribute("data-page-number", String(number));
        await expect(view).toHaveAttribute("data-font-status", "ready");
        await expect(stage.locator(".qf-mushaf-page-loading, .qf-mushaf-font-loading")).toHaveCount(0);
        expect(pageRequests.get(number)).toBe(1);
      }
    });
  }

  test("landscape settings can collapse and reader controls have an explicit hide action", async ({ page }) => {
    await page.goto("/ru/quran?surah=6");
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    await page.getByRole("toolbar").getByRole("button", { name: "Настройки чтения", exact: true }).click();
    const settings = layout.locator(".quran-reader-settings");
    await settings.locator("summary").click();
    await page.setViewportSize({ width: 844, height: 390 });
    await expect(settings.locator("summary")).toBeVisible();
    await expect(settings).toHaveJSProperty("open", false);
    await expect(settings.locator("#mushaf-variant")).toBeHidden();
    await settings.locator("summary").click();
    await expect(settings.locator("#mushaf-variant")).toBeVisible();
    await settings.locator("summary").click();
    await page.getByRole("button", { name: "Открыть читалку", exact: true }).click();
    const actions = page.getByRole("toolbar");
    await actions.getByRole("button", { name: "Свернуть меню читалки", exact: true }).click();
    await expect(actions.getByRole("button")).toHaveCount(1);
    await expect(settings).toBeHidden();
    await page.setViewportSize({ width: 390, height: 844 });
    await expect(actions.getByRole("button")).toHaveCount(1);
    await actions.getByRole("button", { name: "Меню читалки", exact: true }).click();
    await expect(actions.getByRole("button", { name: "Настройки чтения", exact: true })).toBeVisible();
  });

  test("short touch flicks respond in landscape while vertical and two-finger gestures do not turn pages", async ({ page }) => {
    await page.emulateMedia({ reducedMotion: "reduce" });
    await page.goto("/ru/quran?surah=6&page=128");
    await page.setViewportSize({ width: 844, height: 390 });
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    const stage = layout.locator(".mushaf-page-container");
    const view = stage.locator(".mushaf-page-turn .qf-mushaf-view");
    const touch = await page.context().newCDPSession(page);
    const region = stage.locator('[data-ayah-key="6:2"]').last();
    await region.scrollIntoViewIfNeeded();
    const box = (await region.boundingBox())!;
    const x = box.x + box.width / 2;
    const y = Math.min(180, box.y + box.height / 2);
    await touch.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
    await touch.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x: x + 24, y }] });
    await expect(stage).toHaveAttribute("data-dragging", "true");
    await expect(view).toHaveAttribute("data-page-number", "128");
    await touch.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await expect(view).toHaveAttribute("data-page-number", "129");
    await expect(stage.locator("[data-ayah-key].is-selected")).toHaveCount(0);
    await touch.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: 300, y: 150 }] });
    await touch.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x: 306, y: 70 }] });
    await touch.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await expect(view).toHaveAttribute("data-page-number", "129");
    await touch.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: 250, y: 100, id: 1 }, { x: 350, y: 100, id: 2 }] });
    await touch.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x: 310, y: 100, id: 1 }, { x: 410, y: 100, id: 2 }] });
    await touch.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await expect(view).toHaveAttribute("data-page-number", "129");
    await touch.detach();
  });
});

test.describe("Visible Mushaf page transitions", () => {
  test.use({ hasTouch: true });

  for (const variant of ["1", "5"]) {
    for (const landscape of [false, true]) {
      test(`${variant} slides both sheets in ${landscape ? "landscape" : "portrait"} and accepts an interrupted reverse swipe`, async ({ page }, testInfo) => {
        await page.setViewportSize(landscape ? { width: 844, height: 390 } : { width: 390, height: 844 });
        await page.emulateMedia({ reducedMotion: "no-preference" });
        await page.addInitScript((value) => localStorage.setItem("iqro_quran_mushaf_variant_v1", value), variant);
        const prefetched = page.waitForResponse((response) => response.url().includes(`/foundation/mushafs/${variant}/pages/129`));
        await page.goto("/ru/quran?surah=6&page=128");
        await prefetched;
        const stage = page.locator(".mushaf-page-container").filter({ visible: true });
        const current = stage.locator(".mushaf-page-turn");
        const outgoing = stage.locator(".mushaf-page-outgoing");
        const viewSelector = ".qf-mushaf-view";
        await expect(current.locator(viewSelector)).toHaveAttribute("data-page-number", "128");
        await expect(current).toHaveCSS("animation-name", "none");
        {
          await expect.poll(() => page.evaluate((id) => [...document.fonts].some((font) =>
            font.status === "loaded" && font.family === (id === "1" ? "qf-mushaf-1-page-129" : "qf-mushaf-5")), variant)).toBe(true);
        }

        // Pause the CSS timeline at a visible point before taking measurements.
        await page.addStyleTag({ content: ".mushaf-page-transition[data-turning] > * { animation-play-state: paused !important; }" });
        const swipe = async (dx: number) => {
          await stage.dispatchEvent("pointerdown", { pointerId: 31, pointerType: "touch", isPrimary: true, clientX: 180, clientY: 160 });
          await stage.dispatchEvent("pointerup", { pointerId: 31, pointerType: "touch", isPrimary: true, clientX: 180 + dx, clientY: 160 });
        };
        await swipe(48);
        await expect(current.locator(viewSelector)).toHaveAttribute("data-page-number", "129");
        await expect(outgoing.locator(viewSelector)).toHaveAttribute("data-page-number", "128");
        await expect(outgoing).toHaveJSProperty("inert", true);
        await expect(outgoing).toHaveAttribute("aria-hidden", "true");
        const measure = async () => stage.evaluate((element) => {
          const live = element.querySelector<HTMLElement>(".mushaf-page-turn")!;
          const old = element.querySelector<HTMLElement>(".mushaf-page-outgoing")!;
          for (const sheet of [live, old]) for (const animation of sheet.getAnimations()) animation.currentTime = 100;
          return {
            liveX: new DOMMatrix(getComputedStyle(live).transform).m41,
            oldX: new DOMMatrix(getComputedStyle(old).transform).m41,
            width: live.getBoundingClientRect().width,
          };
        });
        const next = await measure();
        expect(next.liveX).toBeLessThan(-next.width * .1);
        expect(next.oldX).toBeGreaterThan(next.width * .1);
        expect(next.oldX - next.liveX).toBeCloseTo(next.width, 0);
        // Do not wait for this transition: a reverse swipe must replace it now.
        await swipe(-48);
        await expect(current.locator(viewSelector)).toHaveAttribute("data-page-number", "128");
        await expect(outgoing.locator(viewSelector)).toHaveAttribute("data-page-number", "129");
        const previous = await measure();
        expect(previous.liveX).toBeGreaterThan(previous.width * .1);
        expect(previous.oldX).toBeLessThan(-previous.width * .1);
        if (variant === "5") await page.screenshot({ path: testInfo.outputPath("page-turn-midpoint.png") });
        await current.evaluate((element) => { for (const animation of element.getAnimations()) animation.finish(); });
        await expect(outgoing).toHaveCount(0);
        await expect(current).toHaveCSS("transform", "none");
        await current.locator('[data-ayah-key="6:2"]').last().tap();
        await expect(current.locator('[data-ayah-key="6:2"].is-selected')).not.toHaveCount(0);
        await expect(current).toHaveCSS("animation-name", "none");
        expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(landscape ? 844 : 390);

        await page.emulateMedia({ reducedMotion: "reduce" });
        await swipe(48);
        await expect(current.locator(viewSelector)).toHaveAttribute("data-page-number", "129");
        await expect(outgoing).toHaveCount(0);
        await expect(current).toHaveCSS("animation-name", "none");
      });
    }
  }
});

test.describe("Landscape gestures through browser hit testing", () => {
  const android = devices["Pixel 7 landscape"];
  test.use({
    viewport: android.viewport,
    deviceScaleFactor: android.deviceScaleFactor,
    userAgent: android.userAgent,
    isMobile: true,
    hasTouch: true,
  });

  for (const variant of ["5"]) {
    for (const input of ["mouse", "touch"]) {
      test(`${input} drags across ${variant} ayahs turn both ways without selecting`, async ({ page }) => {
        await page.emulateMedia({ reducedMotion: "no-preference" });
        await page.addInitScript((value) => localStorage.setItem("iqro_quran_mushaf_variant_v1", value), variant);
        await page.goto("/ru/quran?surah=6&page=128");
        const stage = page.locator(".mushaf-page-container").filter({ visible: true });
        const current = stage.locator(".mushaf-page-turn");
        const view = current.locator(".qf-mushaf-view");
        await expect(view).toHaveAttribute("data-page-number", "128");
        await page.getByRole("button", { name: "Свернуть меню читалки", exact: true }).click();
        const touch = await page.context().newCDPSession(page);
        const startOnAyah = async () => {
          const ayah = current.locator('[data-ayah-key="6:2"]').last();
          await ayah.evaluate((element) => element.scrollIntoView({ block: "center", behavior: "instant" }));
          const box = (await ayah.boundingBox())!;
          const point = { x: box.x + box.width / 2, y: box.y + box.height / 2 };
          expect(await page.evaluate(({ x, y }) => document.elementFromPoint(x, y)?.closest("[data-ayah-key]")?.getAttribute("data-ayah-key"), point)).toBe("6:2");
          return point;
        };
        const drag = async (dx: number, dy: number, steps = 8, origin?: { x: number; y: number }) => {
          const { x, y } = origin ?? await startOnAyah();
          if (input === "mouse") {
            await page.mouse.move(x, y);
            await page.mouse.down();
          } else {
            await touch.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
          }
          for (let step = 1; step <= steps; step += 1) {
            const point = { x: x + dx * step / steps, y: y + dy * step / steps };
            if (input === "mouse") await page.mouse.move(point.x, point.y);
            else await touch.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [point] });
            await page.waitForTimeout(20);
          }
          if (input === "mouse") await page.mouse.up();
          else await touch.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
        };
        for (const [dx, number] of [[120, 129], [-120, 128], [75, 129], [-75, 128]]) {
          await drag(dx, 20);
          await expect(view).toHaveAttribute("data-page-number", String(number));
          await expect(current.locator("[data-ayah-key].is-selected")).toHaveCount(0);
          await expect(stage.locator(".mushaf-page-outgoing")).toHaveCount(0);
          expect(await page.evaluate(() => window.getSelection()?.toString())).toBe("");
        }
        // Keep the finger at the same screen position and reverse while the
        // first animation is still moving. Do not move a locator into view.
        const origin = await startOnAyah();
        await drag(72, 0, 3, origin);
        await expect(view).toHaveAttribute("data-page-number", "129");
        await drag(-72, 0, 3, origin);
        await expect(view).toHaveAttribute("data-page-number", "128");
        await expect(stage.locator(".mushaf-page-outgoing")).toHaveCount(0);
        await expect(current.locator("[data-ayah-key].is-selected")).toHaveCount(0);
        // A slow movement too short to turn must not fall through into an ayah click.
        await drag(20, 0, 16);
        await expect(view).toHaveAttribute("data-page-number", "128");
        await expect(current.locator("[data-ayah-key].is-selected")).toHaveCount(0);
        if (input === "touch") {
          const scrollBefore = await stage.evaluate((element) => element.scrollTop);
          await drag(6, -80);
          await expect.poll(() => stage.evaluate((element) => element.scrollTop)).toBeGreaterThan(scrollBefore);
          await expect(view).toHaveAttribute("data-page-number", "128");
          await expect(current.locator("[data-ayah-key].is-selected")).toHaveCount(0);
          // A tap during inertial scrolling stops the scroll instead of selecting.
          // Wait for the viewport to settle before testing a fresh ayah tap.
          await expect.poll(async () => {
            const top = await stage.evaluate((element) => element.scrollTop);
            await page.waitForTimeout(150);
            return stage.evaluate((element, previous) => element.scrollTop === previous, top);
          }).toBe(true);
        }
        const point = await startOnAyah();
        if (input === "mouse") await page.mouse.click(point.x, point.y);
        else await page.touchscreen.tap(point.x, point.y);
        await expect(current.locator('[data-ayah-key="6:2"].is-selected')).not.toHaveCount(0);
        await touch.detach();
      });
    }
  }

  test("touch completion survives a cancelled pointer stream and suppresses compatibility clicks", async ({ page }) => {
    await page.goto("/ru/quran?surah=6&page=128");
    const stage = page.locator(".mushaf-page-container").filter({ visible: true });
    const view = stage.locator(".mushaf-page-turn .qf-mushaf-view");
    await expect(view).toHaveAttribute("data-page-number", "128");
    const ayah = stage.locator('.mushaf-page-turn [data-ayah-key="6:2"]').last();
    await ayah.evaluate((target) => {
      // Event-order regression, separate from the native input tests above:
      // mobile browsers may end the pointer stream before touchend arrives.
      const point = (x: number) => ({ identifier: 42, target, clientX: x, clientY: 150 });
      const emitTouch = (type: string, x: number, ended = false) => {
        // WebKit exposes native Touch objects but no public Touch constructor.
        const event = new Event(type, { bubbles: true, cancelable: true });
        Object.defineProperties(event, {
          touches: { value: ended ? [] : [point(x)] },
          changedTouches: { value: [point(x)] },
        });
        target.dispatchEvent(event);
      };
      target.dispatchEvent(new PointerEvent("pointerdown", { bubbles: true, pointerId: 42, pointerType: "touch", isPrimary: true, clientX: 200, clientY: 150 }));
      emitTouch("touchstart", 200);
      target.dispatchEvent(new PointerEvent("pointercancel", { bubbles: true, pointerId: 42, pointerType: "touch", isPrimary: true }));
      emitTouch("touchmove", 320);
      emitTouch("touchend", 320, true);
    });
    await expect(view).toHaveAttribute("data-page-number", "129");
    for (const detail of [0, 1, 0, 1]) {
      await ayah.dispatchEvent("click", { detail });
      await expect(stage.locator(".mushaf-page-turn [data-ayah-key].is-selected")).toHaveCount(0);
    }
    await ayah.focus();
    await page.keyboard.press("Enter");
    await expect(ayah).toHaveClass(/is-selected/);
    await stage.press("ArrowLeft");
    await expect(view).toHaveAttribute("data-page-number", "128");
    await ayah.tap();
    await expect(ayah).toHaveClass(/is-selected/);
  });
});

test("explicit page jump cancels the pending verse after changing layout", async ({ page }) => {
  await page.goto("/ru/quran?surah=6&page=128");
  await expect(page.locator('.qf-mushaf-view[data-mushaf-id="5"]')).toBeVisible();
  await page.locator('[data-ayah-key="6:2"]').last().click();
  await page.locator("#mushaf-variant").selectOption("1");
  await page.locator("#mushaf-page-jump").fill("1");
  await expect(page.locator('.qf-mushaf-view[data-mushaf-id="1"]')).toHaveAttribute("data-page-number", "1");
  await expect(page.locator("#mushaf-page-jump")).toHaveValue("1");
});

test.describe("Landscape Mushaf bottom space", () => {
  test.use({ isMobile: true, hasTouch: true });

  // Below the last line: the sheet's own margin, the tajweed chips that follow
  // the sheet while the controls show, then only the reader bar and a small gap.
  const expectFittedBottom = async (page: Page) => {
    const stage = page.locator(".mushaf-page-container").filter({ visible: true });
    await expect(stage.locator(".qf-mushaf-line").last()).toBeVisible();
    await expect.poll(() => stage.evaluate((element) => {
      element.scrollTop = element.scrollHeight;
      const end = element.getBoundingClientRect().bottom;
      const sheet = element.querySelector(".qf-mushaf-sheet")!.getBoundingClientRect();
      const overlays = [...document.querySelectorAll(".reader-actions")]
        .filter((overlay) => overlay.getClientRects().length > 0)
        .map((overlay) => end - overlay.getBoundingClientRect().top);
      const reserve = Math.max(0, ...overlays);
      const legend = element.querySelector(".mushaf-tajweed-legend");
      const content = legend?.getClientRects().length ? legend.getBoundingClientRect().bottom : sheet.bottom;
      const spareBelowLastLine = Math.round(end - content - reserve);
      return {
        clearOfOverlays: end - content >= reserve,
        spareBelowLastLine,
        withinGap: spareBelowLastLine >= 0 && spareBelowLastLine <= 16,
        horizontalScroll: element.scrollWidth - element.clientWidth
          + document.documentElement.scrollWidth - document.documentElement.clientWidth,
      };
    })).toMatchObject({ clearOfOverlays: true, withinGap: true, horizontalScroll: 0 });
  };

  const expectBothControlStates = async (page: Page) => {
    const layout = page.locator(".quran-page-layout").filter({ visible: true });
    await expect(layout).toHaveAttribute("data-reader-orientation", "landscape");
    await expect(layout).toHaveClass(/is-reader-immersive/);
    await expectFittedBottom(page);
    await layout.locator(".mushaf-page-container").tap({ position: { x: 5, y: 5 } });
    await expect(layout.locator(".reader-actions")).toHaveClass(/is-folded/);
    await expectFittedBottom(page);
    await expect(layout.locator(".mushaf-page-arrow")).toHaveCount(2);
    for (const arrow of await layout.locator(".mushaf-page-arrow").all()) await expect(arrow).toBeHidden();
  };

  for (const viewport of [{ width: 740, height: 360 }, { width: 844, height: 390 }, { width: 915, height: 412 }]) {
    test(`${viewport.width}x${viewport.height} leaves no empty band below the page`, async ({ page }) => {
      await page.setViewportSize(viewport);
      await page.goto("/ru/quran?surah=6&page=128");
      await expectBothControlStates(page);
    });
  }

  test("a landscape tajweed page shows no chips, as in the app", async ({ page }) => {
    await installTajweedMocks(page);
    await page.setViewportSize({ width: 844, height: 390 });
    await page.goto("/ru/quran?surah=6&page=128");
    await expect(page.locator('.qf-mushaf-view[data-mushaf-id="19"]')).toHaveAttribute("data-font-status", "ready");
    const legend = page.getByTestId("tajweed-legend");
    await expect(legend).toBeHidden();
    await expectBothControlStates(page);
    await expect(legend).toBeHidden();
  });

  test("a portrait reader turned to landscape fits a 16-line RTL page", async ({ page }) => {
    await page.route("**/api/v1/quran/foundation/mushafs", (route) =>
      route.fulfill({ json: foundationMushafs.map((mushaf) => ({ ...mushaf, lines_per_page: 16 })) }));
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto("/ar/quran?surah=6&page=128");
    const stage = page.locator(".mushaf-page-container").filter({ visible: true });
    await expect(stage.locator(".qf-mushaf-sheet")).toHaveAttribute("style", /repeat\(16,/);
    await page.setViewportSize({ width: 844, height: 390 });
    await expectBothControlStates(page);
  });

  // Android reports a landscape camera cutout on one side only.
  for (const { locale, width, height, cutout } of [
    { locale: "ru", width: 844, height: 390, cutout: "left" },
    { locale: "ru", width: 851, height: 393, cutout: "left" },
    { locale: "ru", width: 915, height: 412, cutout: "right" },
    { locale: "ar", width: 844, height: 390, cutout: "right" },
  ] as const) {
    test(`${locale} ${width}x${height} centres the page beside a ${cutout} camera cutout`, async ({ page }) => {
      await page.setViewportSize({ width: height, height: width });
      await page.goto(`/${locale}/quran?surah=6&page=128`);
      const stage = page.locator(".mushaf-page-container").filter({ visible: true });
      await expect(stage.locator(".qf-mushaf-line").last()).toBeVisible();
      await page.setViewportSize({ width, height });
      const cdp = await page.context().newCDPSession(page);
      await cdp.send("Emulation.setSafeAreaInsetsOverride", { insets: { top: 0, bottom: 0, left: 0, right: 0, [cutout]: 34 } });
      await expect(page.locator(".quran-page-layout").filter({ visible: true })).toHaveAttribute("data-reader-orientation", "landscape");

      const layout = () => stage.evaluate((element) => {
        element.scrollTop = 0;
        const sheet = element.querySelector(".qf-mushaf-sheet")!.getBoundingClientRect();
        const bar = document.querySelector(".reader-actions")!.getBoundingClientRect();
        return {
          sheetMargins: [Math.round(sheet.left), Math.round(innerWidth - sheet.right)],
          barMargins: [Math.round(bar.left), Math.round(innerWidth - bar.right)],
          sheetTop: Math.round(sheet.top),
          scrolls: element.scrollHeight > element.clientHeight,
          pageWidth: document.documentElement.scrollWidth,
        };
      });
      await expect.poll(async () => {
        const { sheetMargins: [left, right] } = await layout();
        return Math.abs(left - right) <= 2 && Math.min(left, right) >= 34;
      }).toBe(true);
      const { barMargins, sheetTop, scrolls, pageWidth } = await layout();
      expect(Math.abs(barMargins[0] - barMargins[1])).toBeLessThanOrEqual(2);
      // A tall landscape page starts at the top and scrolls; it is never left off screen.
      expect(sheetTop).toBe(0);
      expect(scrolls).toBe(true);
      expect(pageWidth).toBe(width);
      await expectFittedBottom(page);
      await cdp.detach();
    });
  }
});

test.describe("Desktop Mushaf page arrows", () => {
  for (const { locale, next, previous } of [
    { locale: "ru", next: "Следующая страница", previous: "Предыдущая страница" },
    { locale: "ar", next: "الصفحة التالية", previous: "الصفحة السابقة" },
  ]) {
    test(`${locale} turns pages with small arrows beside the sheet, next on the left`, async ({ page }) => {
      await page.setViewportSize({ width: 1280, height: 800 });
      await page.goto(`/${locale}/quran?surah=6&page=128`);
      const surface = page.locator(".mushaf-reader-surface");
      const view = surface.locator(".qf-mushaf-view");
      await expect(view).toHaveAttribute("data-page-number", "128");
      await expect(surface.locator(".mushaf-page-navigation button")).toHaveCount(0);
      await expect(surface.locator(".mushaf-page-navigation-status")).toBeVisible();

      const nextArrow = surface.getByRole("button", { name: `${next} (129)`, exact: true });
      const previousArrow = surface.getByRole("button", { name: `${previous} (127)`, exact: true });
      // The page scrolls itself to the Mushaf after it loads; the sticky arrows
      // reach the middle of the screen once that scroll ends.
      const centres = () => Promise.all([nextArrow, previousArrow].map(async (arrow) => {
        const box = (await arrow.boundingBox())!;
        return Math.round(box.y + box.height / 2);
      }));
      await expect.poll(centres, { timeout: 5_000 }).toEqual([400, 400]);
      const sheet = (await surface.locator(".qf-mushaf-sheet").boundingBox())!;
      const nextBox = (await nextArrow.boundingBox())!;
      const previousBox = (await previousArrow.boundingBox())!;
      // In the margins, mirrored by the Mushaf rather than by the interface direction.
      expect(nextBox.x + nextBox.width).toBeLessThanOrEqual(sheet.x);
      expect(previousBox.x).toBeGreaterThanOrEqual(sheet.x + sheet.width);
      for (const box of [nextBox, previousBox]) {
        expect(box.width).toBeGreaterThanOrEqual(44);
        expect(box.height).toBeGreaterThanOrEqual(44);
      }
      expect(await nextArrow.evaluate((element) => Number(getComputedStyle(element).opacity))).toBeLessThan(1);

      await nextArrow.click();
      await expect(view).toHaveAttribute("data-page-number", "129");
      await page.keyboard.press("Tab");
      const back = surface.getByRole("button", { name: `${previous} (128)`, exact: true });
      await expect(back).toBeFocused();
      expect(await back.evaluate((element) => element.matches(":focus-visible"))).toBe(true);
      await expect(back).toHaveCSS("outline-style", "solid");
      await page.keyboard.press("Enter");
      await expect(view).toHaveAttribute("data-page-number", "128");

      await surface.locator(".mushaf-page-container").focus();
      await page.keyboard.press("ArrowRight");
      await expect(view).toHaveAttribute("data-page-number", "129");
      await page.keyboard.press("ArrowLeft");
      await expect(view).toHaveAttribute("data-page-number", "128");
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(1280);
    });
  }

  test("the first page hides the arrow toward the previous page", async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/ru/quran?surah=1&page=1");
    const surface = page.locator(".mushaf-reader-surface");
    await expect(surface.locator(".qf-mushaf-view")).toHaveAttribute("data-page-number", "1");
    await expect(surface.getByRole("button", { name: "Следующая страница (2)", exact: true })).toBeVisible();
    await expect(surface.locator(".mushaf-page-arrow-rail.is-previous button")).toBeDisabled();
    await expect(surface.locator(".mushaf-page-arrow-rail.is-previous button")).toBeHidden();
  });
});

// The site's phone player stays on the Mushaf page outside the full-screen
// reader. Rolled up, its own box is the round button: quick swipes, taps on the
// page and the reader hiding it mid-roll never leave the bar's body behind.
for (const viewport of [{ width: 390, height: 844 }, { width: 412, height: 915 }]) {
  test.describe(`phone player on the Mushaf page at ${viewport.width}×${viewport.height}`, () => {
    test.use({ viewport, isMobile: true, hasTouch: true });

    test("rolls up whole into the round button, however quickly it is swiped", async ({ page }) => {
      test.setTimeout(120_000);
      await page.goto("/ru/audio");
      await page.getByRole("button", { name: "Слушать отсюда", exact: true }).first().click();
      const bar = page.getByTestId("mobile-audio-player");
      await expect(bar.locator("audio")).toHaveAttribute("src", /\S/);
      // The Quran tab is the list of surahs; the saved place opens the reader.
      await page.locator(".mobile-navigation a[href='/ru/surahs']").first().click();
      await page.getByTestId("surahs-continue").click();
      await expect(page).toHaveURL(/\/ru\/quran/);
      // Hidden under the full-screen reader, back once the reader is left.
      const exit = page.getByRole("button", { name: "Выйти из читалки" });
      await expect(exit).toBeVisible();
      await expect(bar).toBeHidden();
      await exit.click();
      await expect(bar).toBeVisible();

      const roundButton = bar.getByRole("button", { name: "Показать панель плеера", exact: true });
      const pageSurface = page.locator(".mushaf-page-container").filter({ visible: true });
      const box = async (locator: typeof bar) => (await locator.boundingBox())!;
      const settledBox = async () => {
        await expect(bar).toHaveClass(/is-(collapsed|bar)(\s|$)/);
        await expect.poll(() => bar.evaluate((element) => element.getAnimations().length)).toBe(0);
        return box(bar);
      };
      const expectRolledUp = async () => {
        await expect(bar).toHaveClass(/is-collapsed/);
        const body = await settledBox();
        const button = await box(roundButton);
        for (const key of ["x", "y", "width", "height"] as const) {
          expect(Math.abs(body[key] - button[key])).toBeLessThanOrEqual(1);
        }
        expect(body.width).toBe(60);
        expect(Math.round(body.x + body.width)).toBe(viewport.width - 10);
      };
      const expectBar = async () => {
        await expect(bar).toHaveClass(/is-bar/);
        const body = await settledBox();
        expect(body.width).toBe(viewport.width - 20);
        expect(body.height).toBe(66);
        await expect(bar.locator(".mobile-player-sheet-body")).not.toHaveAttribute("inert", "");
      };

      // The bar folded when the Quran page opened; a tap brings it back.
      await expectRolledUp();
      await roundButton.tap();
      await expectBar();

      for (const pause of [0, 40, 120, 250]) {
        // A tap back while it still rolls, then a swipe rolls it up again.
        await swipe(page, bar.locator(".mobile-player-titles"), 60);
        await page.waitForTimeout(pause);
        await roundButton.tap();
        await page.waitForTimeout(pause);
        await swipe(page, bar.locator(".mobile-player-titles"), 60);
        await expectRolledUp();
        // A tap on the page while it unrolls.
        await roundButton.tap();
        await page.waitForTimeout(pause);
        await pageSurface.tap({ position: { x: 20, y: 20 } });
        await expectBar();
        // A tap on the page while it rolls up.
        await swipe(page, bar.locator(".mobile-player-titles"), 60);
        await page.waitForTimeout(pause);
        await pageSurface.tap({ position: { x: 20, y: 20 } });
        await expectRolledUp();
        await roundButton.tap();
        await expectBar();
      }

      // The full-screen reader hides the bar mid-roll: no animation ends there,
      // and the bar is the round button on the way back all the same.
      await swipe(page, bar.locator(".mobile-player-titles"), 60);
      await page.getByRole("button", { name: "Открыть читалку" }).tap();
      await expect(bar).toBeHidden();
      await page.waitForTimeout(800);
      await exit.tap();
      await expectRolledUp();
      await roundButton.tap();
      await page.getByRole("button", { name: "Открыть читалку" }).tap();
      await page.waitForTimeout(800);
      await exit.tap();
      await expectBar();
    });
  });
}

test("the desktop reader keeps its tajweed chips in landscape", async ({ page }) => {
  await installTajweedMocks(page);
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.goto("/ru/quran?surah=6&page=128");
  await expect(page.locator('.qf-mushaf-view[data-mushaf-id="19"]')).toHaveAttribute("data-font-status", "ready");
  const layout = page.locator(".quran-page-layout");
  await expect(layout).toHaveAttribute("data-reader-orientation", "landscape");
  await expect(layout).not.toHaveClass(/is-reader-immersive/);
  await expect(page.getByTestId("tajweed-legend")).toBeVisible();
});

function memorizationItem(id: string, status: string, surahNumber: number, start: number, end: number) {
  const ayah = (number: number) => ({
    id: `00000000-0000-7000-8000-${String(surahNumber * 1000 + number).padStart(12, "0")}`,
    surah_number: surahNumber,
    ayah_number: number,
    text_uthmani: "text",
  });
  return {
    id,
    status,
    position: 0,
    source: "mushaf",
    start_ayah: ayah(start),
    end_ayah: ayah(end),
    ayah_count: end - start + 1,
    memorized_at: null,
    created_at: "2026-10-27T10:00:00Z",
  };
}

async function installMemorizeMocks(page: Page, preview: Record<string, unknown>, result: string) {
  await page.route("**/api/web-auth/refresh", (route) =>
    route.fulfill({ json: annotationSession("00000000-0000-7000-8000-000000000781") }));
  const added: Record<string, unknown>[] = [];
  await page.route("**/api/v1/me/memorization-items**", async (route) => {
    if (route.request().method() === "GET") return route.fulfill({ json: preview });
    const body = route.request().postDataJSON() as Record<string, unknown>;
    added.push(body);
    return route.fulfill({
      status: 201,
      json: {
        result,
        item: memorizationItem("00000000-0000-7000-8000-000000000782", "queued", 6, 2, 2),
        next: null,
        plan: null,
        revision: 8,
        items: [],
        memorized_ayah_count: 0,
      },
    });
  });
  return added;
}

async function openMemorize(page: Page, { phone = false } = {}) {
  await page.goto("/ru/quran?surah=6");
  if (phone) {
    // A development server hydrates the reader before it turns immersive; production opens it directly.
    const enterReader = page.locator(".reader-launch").filter({ visible: true });
    if (await enterReader.count()) await enterReader.click();
  }
  await page.locator('.qf-mushaf-ayah-fragment[data-ayah-key="6:2"]').filter({ visible: true }).first().click();
  await (phone
    ? page.getByTestId("mushaf-memorize-ayah-reader").filter({ visible: true })
    : page.locator(".mushaf-ayah-actions").getByTestId("mushaf-memorize-ayah")).click();
  return page.getByTestId("memorize-ayah-dialog");
}

const activeOneToOne = memorizationItem("00000000-0000-7000-8000-000000000783", "active", 6, 1, 1);

test("Learn from the Mushaf queues the ayah by default and keeps the reader open", async ({ page }) => {
  const added = await installMemorizeMocks(page, {
    state: "choose",
    revision: 7,
    item: memorizationItem("00000000-0000-7000-8000-000000000784", "active", 2, 1, 5),
    extend_to: null,
  }, "queued");

  const dialog = await openMemorize(page);
  await expect(dialog.getByRole("heading", { name: "Выучить 6:2" })).toBeVisible();
  await expect(dialog.getByText("Сейчас вы учите 2:1–5.")).toBeVisible();
  await expect(dialog.getByRole("button", { name: "Добавить в очередь" })).toHaveClass(/btn-primary/);
  await dialog.getByRole("button", { name: "Добавить в очередь" }).click();

  await expect(dialog.getByText("Добавлено в очередь заучивания.")).toBeVisible();
  await expect(page).toHaveURL(/\/ru\/quran/);
  expect(added).toEqual([expect.objectContaining({
    start_surah: 6,
    start_ayah: 2,
    end_surah: 6,
    end_ayah: 2,
    mode: "queue",
    source: "mushaf",
    base_revision: 7,
  })]);
});

test("Learn with an empty list starts the ayah and opens memorization", async ({ page }) => {
  const added = await installMemorizeMocks(page, {
    state: "empty", revision: 0, item: null, extend_to: null,
  }, "started");

  await openMemorize(page);

  await expect(page).toHaveURL(/\/ru\/memorization$/);
  expect(added).toEqual([expect.objectContaining({ mode: "now", base_revision: 0, start_ayah: 2, end_ayah: 2 })]);
});

test("Learn on an ayah already in the list points to it instead of adding", async ({ page }) => {
  const added = await installMemorizeMocks(page, {
    state: "duplicate",
    revision: 4,
    item: memorizationItem("00000000-0000-7000-8000-000000000785", "queued", 6, 1, 3),
    extend_to: null,
  }, "duplicate");

  const dialog = await openMemorize(page);
  await expect(dialog.getByText("Уже в списке: 6:1–3.")).toBeVisible();
  await expect(dialog.getByRole("link", { name: "Открыть" })).toHaveAttribute("href", "/ru/memorization");
  await expect(dialog.getByRole("button", { name: "Добавить в очередь" })).toHaveCount(0);
  expect(added).toEqual([]);
});

test("Learn right after the current range offers to extend it", async ({ page }) => {
  const added = await installMemorizeMocks(page, {
    state: "extendable",
    revision: 5,
    item: activeOneToOne,
    extend_to: { surah_number: 6, start_ayah_number: 1, end_ayah_number: 2 },
  }, "extended");

  const dialog = await openMemorize(page);
  await expect(dialog.getByRole("button", { name: "Отдельно в очередь" })).toBeVisible();
  await dialog.getByRole("button", { name: "Расширить до 6:1–2" }).click();

  await expect(page).toHaveURL(/\/ru\/memorization$/);
  expect(added[0]).toMatchObject({ mode: "extend", base_revision: 5 });
});

test.describe("Learn on a phone", () => {
  test.use({ viewport: devices["Pixel 7"].viewport, userAgent: devices["Pixel 7"].userAgent,
    deviceScaleFactor: devices["Pixel 7"].deviceScaleFactor, isMobile: true, hasTouch: true });

  test("the choice opens as a bottom panel", async ({ page }, testInfo) => {
    await installMemorizeMocks(page, {
      state: "choose",
      revision: 7,
      item: memorizationItem("00000000-0000-7000-8000-000000000786", "active", 2, 1, 5),
      extend_to: null,
    }, "queued");

    const dialog = await openMemorize(page, { phone: true });
    await expect(dialog.getByRole("button", { name: "Учить сейчас" })).toBeVisible();
    const box = (await dialog.boundingBox())!;
    expect(Math.round(box.y + box.height)).toBe(page.viewportSize()!.height);
    expect(Math.round(box.width)).toBe(page.viewportSize()!.width);
    await page.screenshot({ path: testInfo.outputPath("web-memorize-sheet-phone-ru.png") });

    await dialog.getByRole("button", { name: "Закрыть" }).click();
    await expect(dialog).toBeHidden();
    await expect(page.getByTestId("mushaf-memorize-ayah-reader").filter({ visible: true })).toHaveText("Выучить · 6:2");
    await page.screenshot({ path: testInfo.outputPath("web-memorize-reader-phone-ru.png") });
  });
});
