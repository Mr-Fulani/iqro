import type { Surah } from "./api.ts";

/** An ayah a search found; the ranges are [start, end) of the found words. */
export type QuranSearchResult = {
  verse_key: string;
  surah_number: number;
  ayah_number: number;
  page: number | null;
  text_uthmani: string;
  arabic_highlights: [number, number][];
  translation: string | null;
  translation_highlights: [number, number][];
};

export type QuranSearchResponse = {
  mode: "arabic" | "translation";
  count: number;
  page: number;
  page_size: number;
  has_next: boolean;
  translation: { source_id: number; name: string; language_code: string } | null;
  results: QuranSearchResult[];
};

const REFERENCE = /^\s*(\d{1,3})\s*[:.\s,/-]\s*(\d{1,3})\s*$/u;
const NUMBER = /^\s*(\d{1,3})\s*$/u;

const plain = (value: string) => value
  .toLowerCase()
  .replace(/ё/gu, "е")
  .replace(/[ً-ٰٟ]/gu, "")
  .replace(/[آأإٱ]/gu, "ا")
  .replace(/[^\p{L}\p{N}]/gu, "");

/**
 * Whether the query has a word long enough to search the text for: two
 * letters. Numbers alone name a place and are not searched for. Port of
 * quran_search.dart.
 */
export function quranSearchLongEnough(query: string): boolean {
  return query.split(/\s+/u).some((word) => [...plain(word).replace(/[^\p{L}]/gu, "")].length >= 2);
}

/** The ayah a query like «2:255» or «2 255» names, when there is one. */
export function quranSearchReference(query: string, surahs: Surah[]): { surah: Surah; ayah: number } | null {
  const match = REFERENCE.exec(query);
  if (!match) return null;
  const surah = surahs.find((item) => item.number === Number(match[1]));
  const ayah = Number(match[2]);
  return surah && ayah >= 1 && ayah <= surah.ayah_count ? { surah, ayah } : null;
}

/** Surahs a query names: by number, or by a part of the name in any language. */
export function quranSearchSurahs(query: string, surahs: Surah[], limit = 4): Surah[] {
  const number = NUMBER.exec(query)?.[1];
  if (number) return surahs.filter((surah) => surah.number === Number(number));
  const needle = plain(query);
  if ([...needle].length < 3) return [];
  return surahs
    .filter((surah) => [surah.name_ar, surah.name_en, surah.name_ru].some((name) => plain(name).includes(needle)))
    .slice(0, limit);
}

/** The text in parts, the found words marked; stray ranges are left unmarked. */
export function quranSearchParts(text: string, ranges: [number, number][]): { text: string; marked: boolean }[] {
  const parts: { text: string; marked: boolean }[] = [];
  let position = 0;
  for (const [start, end] of ranges) {
    if (start < position || end <= start || end > text.length) continue;
    if (start > position) parts.push({ text: text.slice(position, start), marked: false });
    parts.push({ text: text.slice(start, end), marked: true });
    position = end;
  }
  if (position < text.length) parts.push({ text: text.slice(position), marked: false });
  return parts;
}
