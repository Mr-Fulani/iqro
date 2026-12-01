import assert from "node:assert/strict";
import test from "node:test";

import { appDownloadTarget, downloadLocale } from "./app-download.ts";

const PLAY = "https://play.google.com/store/apps/details?id=forum.iqro.app";
const APP_STORE = "https://apps.apple.com/app/id6840308908";
const ANDROID = "Mozilla/5.0 (Linux; Android 14; 23078RKD5C) AppleWebKit/537.36 Chrome/131.0 Mobile Safari/537.36";
const IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 Version/18.1 Mobile/15E148 Safari/604.1";
const IPAD = "Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148";
const MAC = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 Version/18.1 Safari/605.1.15";
const WINDOWS = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0 Safari/537.36";

function target(userAgent: string | null, overrides: Partial<Parameters<typeof appDownloadTarget>[0]> = {}) {
  return appDownloadTarget({
    userAgent,
    acceptLanguage: null,
    localeCookie: undefined,
    playStoreUrl: PLAY,
    appStoreUrl: APP_STORE,
    ...overrides,
  });
}

test("an Android phone goes to Google Play", () => {
  assert.equal(target(ANDROID), PLAY);
});

test("an iPhone or iPad goes to the App Store of the visitor's language country", () => {
  assert.equal(target(IPHONE), "https://apps.apple.com/ru/app/id6840308908");
  assert.equal(target(IPAD, { acceptLanguage: "en-US,en;q=0.9" }), "https://apps.apple.com/gb/app/id6840308908");
  assert.equal(target(IPHONE, { acceptLanguage: "ar-SA" }), "https://apps.apple.com/sa/app/id6840308908");
  assert.equal(target(IPHONE, { localeCookie: "tr", acceptLanguage: "ru" }), "https://apps.apple.com/tr/app/id6840308908");
});

test("a computer gets the home page block with both store badges", () => {
  assert.equal(target(WINDOWS), "/ru#app");
  assert.equal(target(MAC, { acceptLanguage: "en" }), "/en#app");
  assert.equal(target(null, { localeCookie: "ar" }), "/ar#app");
});

test("a store whose URL is not set falls back to the site", () => {
  assert.equal(target(ANDROID, { playStoreUrl: " " }), "/ru#app");
  assert.equal(target(IPHONE, { appStoreUrl: undefined }), "/ru#app");
});

test("the language follows the saved choice, then the browser, then Russian", () => {
  assert.equal(downloadLocale("tr", "en"), "tr");
  assert.equal(downloadLocale("xx", "de-DE,ar;q=0.8"), "ar");
  assert.equal(downloadLocale(undefined, "de"), "ru");
  assert.equal(downloadLocale(undefined, null), "ru");
});
