import type { AyahTafsir } from "./api";

/**
 * A tafsir source writes one explanation for a group of ayahs (75:16-19) and
 * the API repeats it under every ayah of the group. The explanation is shown
 * once, under the group's first ayah; the other ayahs of the group point there.
 *
 * Returns the first ayah of the group when [record], the explanation found for
 * [surah]:[ayah], is already shown under that ayah of the same surah, else null
 * (the explanation is shown here in full).
 */
export function tafsirGroupStart(
  surah: number,
  ayah: number,
  record: AyahTafsir | undefined,
  byVerse: Record<string, AyahTafsir>,
): number | null {
  if (!record || record.group_verses_count <= 1) return null;
  // A group that crosses a surah boundary is shown in full on both sides.
  if (record.start_surah_number !== surah || record.end_surah_number !== surah) return null;
  if (record.start_ayah_number >= ayah) return null;
  const first = byVerse[`${surah}:${record.start_ayah_number}`];
  if (
    !first
    || first.start_verse_key !== record.start_verse_key
    || first.end_verse_key !== record.end_verse_key
    || first.text !== record.text
  ) {
    return null;
  }
  return record.start_ayah_number;
}
