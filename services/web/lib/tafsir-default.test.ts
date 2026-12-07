import assert from "node:assert/strict";
import test from "node:test";

import { resolveTafsirEnabled, tafsirDefaultKey } from "./tafsir-default.ts";

test("a new reader sees the tafsir without switching anything on", () => {
  assert.equal(resolveTafsirEnabled({ available: true, defaultApplied: false, kept: undefined }), true);
  assert.equal(resolveTafsirEnabled({ available: true, defaultApplied: true, kept: undefined }), true);
});

test("an 'off' kept before the tafsir became the default is turned on once", () => {
  assert.equal(resolveTafsirEnabled({ available: true, defaultApplied: false, kept: false }), true);
});

test("after that the reader's own 'off' stays off", () => {
  assert.equal(resolveTafsirEnabled({ available: true, defaultApplied: true, kept: false }), false);
  assert.equal(resolveTafsirEnabled({ available: true, defaultApplied: true, kept: true }), true);
});

test("a language without a tafsir shows none, whatever is kept", () => {
  assert.equal(resolveTafsirEnabled({ available: false, defaultApplied: false, kept: true }), false);
  assert.equal(resolveTafsirEnabled({ available: false, defaultApplied: true, kept: undefined }), false);
});

test("the default is remembered for each language apart", () => {
  assert.notEqual(tafsirDefaultKey("ru"), tafsirDefaultKey("en"));
});
