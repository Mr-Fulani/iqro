import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import test from "node:test";

import {
  INDEXNOW_HOST,
  INDEXNOW_KEY,
  INDEXNOW_KEY_PATH,
  indexNowPathsForChange,
  indexNowUrls,
  submitToIndexNow,
} from "./indexnow.ts";

const SITE = new URL("https://iqro.forum");

test("the key file the site serves holds the configured key", () => {
  assert.match(INDEXNOW_KEY, /^[A-Za-z0-9-]{8,128}$/);
  const file = new URL(`../public${INDEXNOW_KEY_PATH}`, import.meta.url);
  assert.ok(existsSync(file));
  assert.equal(readFileSync(file, "utf8"), INDEXNOW_KEY);
});

test("a published change maps to the pages that show it", () => {
  assert.deepEqual(
    indexNowPathsForChange({
      type: "courses.course.changed",
      action: "activated",
      course: "fasting",
      version: "1",
    }),
    ["/courses", "/courses/fasting"],
  );
  const quran = indexNowPathsForChange({
    type: "quran.edition.changed",
    action: "published",
    edition: "quran-uthmani",
    version: "1",
  });
  assert.equal(quran.length, 116);
  assert.equal(quran.at(-1), "/quran/quran-uthmani/surah/114");
  assert.deepEqual(
    indexNowPathsForChange({ type: "site.social_profiles.changed", action: "updated" }),
    [],
  );
});

test("every language of a page is submitted", () => {
  assert.deepEqual(indexNowUrls(["/", "/dua"], SITE.origin), [
    "https://iqro.forum/ru",
    "https://iqro.forum/en",
    "https://iqro.forum/ar",
    "https://iqro.forum/tr",
    "https://iqro.forum/ru/dua",
    "https://iqro.forum/en/dua",
    "https://iqro.forum/ar/dua",
    "https://iqro.forum/tr/dua",
  ]);
});

test("the ping carries host, key, key location and urls", async () => {
  const calls: Array<{ url: string; body: Record<string, unknown> }> = [];
  const send = (async (url: string | URL | Request, init?: RequestInit) => {
    calls.push({ url: String(url), body: JSON.parse(String(init?.body)) });
    return new Response(null, { status: 202 });
  }) as typeof fetch;

  assert.equal(await submitToIndexNow(["/names"], SITE, send), 4);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].url, "https://api.indexnow.org/indexnow");
  assert.equal(calls[0].body.host, INDEXNOW_HOST);
  assert.equal(calls[0].body.key, INDEXNOW_KEY);
  assert.equal(calls[0].body.keyLocation, `https://iqro.forum${INDEXNOW_KEY_PATH}`);
  assert.deepEqual((calls[0].body.urlList as string[])[0], "https://iqro.forum/ru/names");
});

test("only the production site pings, and a failure never throws", async () => {
  let called = 0;
  const send = (async () => {
    called += 1;
    throw new Error("offline");
  }) as typeof fetch;

  assert.equal(await submitToIndexNow(["/names"], new URL("http://localhost:3000"), send), 0);
  assert.equal(await submitToIndexNow(["/names"], new URL("https://staging.iqro.forum"), send), 0);
  assert.equal(await submitToIndexNow([], SITE, send), 0);
  assert.equal(called, 0);

  const error = console.error;
  console.error = () => {};
  try {
    assert.equal(await submitToIndexNow(["/names"], SITE, send), 0);
    const rejected = (async () => new Response(null, { status: 403 })) as typeof fetch;
    assert.equal(await submitToIndexNow(["/names"], SITE, rejected), 0);
  } finally {
    console.error = error;
  }
  assert.equal(called, 1);
});
