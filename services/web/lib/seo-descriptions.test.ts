import assert from "node:assert/strict";
import test from "node:test";

import { SUPPORTED_LOCALES } from "./i18n.ts";
import {
  fitMetaDescription,
  META_DESCRIPTION_MAX,
  META_DESCRIPTION_MIN,
  SEO_TEXTS,
  seoText,
  type SeoTextKey,
} from "./seo-descriptions.ts";

const SECTIONS: SeoTextKey[] = [
  "home", "quran", "dua", "audio", "prayer", "salah", "tajweed", "courses", "quiz", "names",
  "reciters",
];

test("section descriptions fit what search engines show, in every language", () => {
  for (const locale of SUPPORTED_LOCALES) {
    for (const key of SECTIONS) {
      const { length } = SEO_TEXTS[locale][key];
      assert.ok(
        length >= META_DESCRIPTION_MIN && length <= META_DESCRIPTION_MAX,
        `${locale}.${key} is ${length} characters`,
      );
    }
  }
});

test("every language has every text, with the same variables", () => {
  const variables = (text: string) => (text.match(/\{[a-z]+\}/g) ?? []).sort().join();
  for (const locale of SUPPORTED_LOCALES) {
    assert.deepEqual(Object.keys(SEO_TEXTS[locale]).sort(), Object.keys(SEO_TEXTS.ru).sort());
    for (const key of Object.keys(SEO_TEXTS.ru) as SeoTextKey[]) {
      assert.ok(SEO_TEXTS[locale][key].trim(), `${locale}.${key}`);
      assert.equal(variables(SEO_TEXTS[locale][key]), variables(SEO_TEXTS.ru[key]), `${locale}.${key}`);
    }
  }
});

test("a short summary gains context until it is long enough", () => {
  const result = fitMetaDescription("Портит ли грех уразу", [
    seoText("ru", "lessonContext", { course: "Ураза" }),
    seoText("ru", "tagline"),
  ]);
  assert.ok(result.startsWith("Портит ли грех уразу. Урок курса «Ураза» на IQRO:"));
  assert.ok(result.length >= META_DESCRIPTION_MIN && result.length <= META_DESCRIPTION_MAX, result);
});

test("a text that is long enough is left alone", () => {
  const text = SEO_TEXTS.en.quran;
  assert.equal(fitMetaDescription(`  ${text}  `, ["More.", "Even more."]), text);
  assert.equal(fitMetaDescription("Short", [null, undefined, " "]), "Short");
});

test("a long text is cut at a sentence, or at a word with an ellipsis", () => {
  const sentences = `${"a".repeat(125)}. ${"b".repeat(60)}.`;
  assert.equal(fitMetaDescription(sentences), `${"a".repeat(125)}.`);

  const words = Array.from({ length: 40 }, () => "слово").join(" ");
  const cut = fitMetaDescription(words);
  assert.ok(cut.length <= META_DESCRIPTION_MAX);
  assert.ok(cut.endsWith("слово…"));
});

test("real page summaries of every kind end up in range", () => {
  const cases: Array<[string, string[]]> = [
    ["Читайте суру 114 «Ан-Нас»: 6 аятов, опубликованное издание Коран · Хафс.", [seoText("ru", "quranContext")]],
    ["Listen to published Quran recitations by Zaki Daghistani. Complete recordings available: 1.", [seoText("en", "audioContext")]],
    ["Как связаться с оператором, поддержкой и командой безопасности.", []],
    ["أسئلة قصيرة", [seoText("ar", "quizContext")]],
    ["Namazın şartları.", [seoText("tr", "salahLessonContext")]],
  ];
  for (const [text, context] of cases) {
    const locale = /[а-я]/i.test(text) ? "ru" : /[\u0600-\u06ff]/.test(text) ? "ar" : /ı|ş/.test(text) ? "tr" : "en";
    const result = fitMetaDescription(text, [...context, seoText(locale, "tagline")]);
    assert.ok(result.length >= META_DESCRIPTION_MIN && result.length <= META_DESCRIPTION_MAX, `${result.length}: ${result}`);
  }
});
