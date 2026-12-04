import assert from "node:assert/strict";
import test from "node:test";
import sharp from "sharp";

import {
  appPosterPath,
  escapeMarkup,
  fitArabic,
  previewAyahEnd,
  previewAyahReference,
  renderAppPoster,
  renderSharePreview,
  SHARE_PREVIEW_VERSION,
  sharePreviewPath,
} from "./share-preview.ts";

test("the preview names the ayah as the share picture does", () => {
  assert.equal(previewAyahEnd(286), "﴿٢٨٦﴾");
  assert.equal(previewAyahReference("Аль-А‘ля", 87, 1, "ru"), "Аль-А‘ля · 87:1");
  assert.equal(previewAyahReference("الأعلى", 87, 1, "ar"), "الأعلى · ٨٧:١");
  assert.equal(escapeMarkup(`<b> & "x"`), "&lt;b&gt; &amp; &quot;x&quot;");
  assert.equal(
    sharePreviewPath("ru", "quran", "madani-hafs", 87, 1),
    `/share-preview/ru/quran/madani-hafs/87/1?v=${SHARE_PREVIEW_VERSION}`,
  );
  // 2: the first ayah of a surah lost its basmala, so the old cards renew.
  assert.ok(SHARE_PREVIEW_VERSION >= 2);
});

test("a short ayah keeps its full size; a very long one ends in an ellipsis", async () => {
  const short = await fitArabic("سَبِّحِ ٱسْمَ رَبِّكَ ٱلْأَعْلَى", previewAyahEnd(1));
  assert.equal(short.size, 64);
  assert.equal(short.words, 4);
  const long = await fitArabic(Array.from({ length: 160 }, () => "وَٱسْتَشْهِدُوا۟").join(" "), previewAyahEnd(282));
  assert.ok(long.words > 10 && long.words < 160, `${long.words} words`);
  assert.equal(long.size, 36);
  assert.ok(long.height <= 250);
});

test("the preview is a 1200 × 630 JPEG well under the chat apps' limit", async () => {
  const picture = await renderSharePreview({
    arabic: "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ",
    arabicEnd: previewAyahEnd(5),
    reference: "Аль-Фатиха · 1:5",
  });
  const { format, width, height } = await sharp(picture).metadata();
  assert.deepEqual({ format, width, height }, { format: "jpeg", width: 1200, height: 630 });
  assert.ok(picture.length < 300_000);
});

test("the IQRO poster is a 1200 × 630 JPEG in every site language", async () => {
  for (const locale of ["ru", "en", "ar", "tr"] as const) {
    const picture = await renderAppPoster(locale);
    const { format, width, height } = await sharp(picture).metadata();
    assert.deepEqual({ format, width, height }, { format: "jpeg", width: 1200, height: 630 }, locale);
    assert.ok(picture.length < 300_000, `${locale}: ${picture.length} bytes`);
  }
  assert.equal(appPosterPath("tr"), `/share-preview/tr/app?v=${SHARE_PREVIEW_VERSION}`);
});
