import assert from "node:assert/strict";
import test from "node:test";
import type { Surah } from "./api.ts";
import {
  quranSearchLongEnough,
  quranSearchParts,
  quranSearchReference,
  quranSearchSurahs,
} from "./quran-search.ts";

const surah = (number: number, name_ar: string, name_en: string, name_ru: string, ayah_count: number) =>
  ({ number, name_ar, name_en, name_ru, ayah_count }) as Surah;
const surahs = [
  surah(1, "الفاتحة", "Al-Fatihah", "Аль-Фатиха", 7),
  surah(2, "البقرة", "Al-Baqarah", "Аль-Бакара", 286),
];

test("a reference names an ayah that exists", () => {
  assert.equal(quranSearchReference("2:255", surahs)?.ayah, 255);
  assert.equal(quranSearchReference(" 2 255 ", surahs)?.surah.number, 2);
  assert.equal(quranSearchReference("2.7", surahs)?.ayah, 7);
  assert.equal(quranSearchReference("2:287", surahs), null);
  assert.equal(quranSearchReference("115:1", surahs), null);
  assert.equal(quranSearchReference("милость", surahs), null);
});

test("a surah is found by its number or a part of its name", () => {
  assert.deepEqual(quranSearchSurahs("бакара", surahs).map((item) => item.number), [2]);
  assert.deepEqual(quranSearchSurahs("BAQAR", surahs).map((item) => item.number), [2]);
  assert.deepEqual(quranSearchSurahs("البقر", surahs).map((item) => item.number), [2]);
  assert.deepEqual(quranSearchSurahs("1", surahs).map((item) => item.number), [1]);
  assert.deepEqual(quranSearchSurahs("ал", surahs), []);
});

test("a query needs a word of two letters", () => {
  assert.equal(quranSearchLongEnough("و"), false);
  assert.equal(quranSearchLongEnough(" я  "), false);
  assert.equal(quranSearchLongEnough("رَ"), false);
  assert.equal(quranSearchLongEnough("2:255"), false);
  assert.equal(quranSearchLongEnough("رب"), true);
  assert.equal(quranSearchLongEnough("я он"), true);
});

test("found words are marked and stray ranges are ignored", () => {
  assert.deepEqual(quranSearchParts("one two three", [[4, 7], [5, 6], [20, 30]]), [
    { text: "one ", marked: false },
    { text: "two", marked: true },
    { text: " three", marked: false },
  ]);
  assert.deepEqual(quranSearchParts("ٱللَّهُ", [[0, 7]]), [{ text: "ٱللَّهُ", marked: true }]);
});
