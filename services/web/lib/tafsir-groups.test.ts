import assert from "node:assert/strict";
import test from "node:test";

import type { AyahTafsir } from "./api.ts";
import ar from "./messages/ar.ts";
import en from "./messages/en.ts";
import ru from "./messages/ru.ts";
import tr from "./messages/tr.ts";
import { tafsirGroupStart } from "./tafsir-groups.ts";

function record(
  ayah: number,
  start: [number, number],
  end: [number, number],
  text = "shared",
): AyahTafsir {
  return {
    verse_key: `75:${ayah}`,
    surah_number: 75,
    ayah_number: ayah,
    start_verse_key: `${start[0]}:${start[1]}`,
    end_verse_key: `${end[0]}:${end[1]}`,
    start_surah_number: start[0],
    start_ayah_number: start[1],
    end_surah_number: end[0],
    end_ayah_number: end[1],
    group_verses_count: start[0] === end[0] ? end[1] - start[1] + 1 : 2,
    text,
  };
}

const group = Object.fromEntries(
  [16, 17, 18, 19].map((ayah) => [`75:${ayah}`, record(ayah, [75, 16], [75, 19])]),
);

test("the first ayah of a group shows the explanation, the rest point to it", () => {
  assert.equal(tafsirGroupStart(75, 16, group["75:16"], group), null);
  assert.equal(tafsirGroupStart(75, 17, group["75:17"], group), 16);
  assert.equal(tafsirGroupStart(75, 19, group["75:19"], group), 16);
});

test("a group kept on its last ayah (Tazkirul Quran) still opens under the first one", () => {
  // The API sends one row, 75:19, covering 16-19; the reader finds it for every ayah of the range.
  const last = record(19, [75, 16], [75, 19]);
  const found = Object.fromEntries([16, 17, 18, 19].map((ayah) => [`75:${ayah}`, last]));
  assert.equal(tafsirGroupStart(75, 16, last, found), null);
  assert.equal(tafsirGroupStart(75, 17, last, found), 16);
  assert.equal(tafsirGroupStart(75, 19, last, found), 16);
});

test("a single-ayah explanation is always shown in full", () => {
  const single = { "75:20": record(20, [75, 20], [75, 20], "own") };
  assert.equal(tafsirGroupStart(75, 20, single["75:20"], single), null);
});

test("a group begun in the previous surah is shown in full", () => {
  const overrun = { "76:1": record(1, [75, 40], [76, 1]) };
  assert.equal(tafsirGroupStart(76, 1, overrun["76:1"], overrun), null);
});

test("without a matching first ayah the explanation stays where it is", () => {
  const missing = { "75:17": group["75:17"] };
  assert.equal(tafsirGroupStart(75, 17, group["75:17"], missing), null);
  const other = { ...group, "75:16": record(16, [75, 16], [75, 19], "different") };
  assert.equal(tafsirGroupStart(75, 17, group["75:17"], other), null);
});

test("every language has the pointer to the group's first ayah", () => {
  for (const messages of [ar, en, ru, tr]) {
    for (const key of ["quran.tafsirSharedNote", "quran.tafsirGoToAyah"] as const) {
      assert.ok(messages[key], key);
      assert.ok(messages[key].includes("{ayah}"), key);
    }
    assert.ok(messages["quran.tafsirSharedNote"].includes("{from}"));
    assert.ok(messages["quran.tafsirSharedNote"].includes("{to}"));
  }
});
