import assert from "node:assert/strict";
import test from "node:test";

import {
  APP_BANNER_QUIET_MS,
  appBannerDismissed,
  appBannerPlatform,
  appBannerStoreUrl,
} from "./app-banner.ts";

const play = "https://play.google.com/store/apps/details?id=forum.iqro.app";
const appStore = "https://apps.apple.com/app/iqro/id6740000000";

test("the banner knows phones and tablets, not computers", () => {
  assert.equal(appBannerPlatform("Mozilla/5.0 (Linux; Android 14; 23124RN87G) Mobile Safari/537.36"), "android");
  assert.equal(appBannerPlatform("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) Mobile/15E148"), "ios");
  assert.equal(appBannerPlatform("Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X)"), "ios");
  // iPadOS with the desktop site, and a Mac.
  assert.equal(appBannerPlatform("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Safari/605.1.15", 5), "ios");
  assert.equal(appBannerPlatform("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Safari/605.1.15", 0), null);
  assert.equal(appBannerPlatform("Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/131.0"), null);
});

test("Android links to Google Play; an iPhone only once the App Store link is set", () => {
  assert.equal(appBannerStoreUrl("android", { playStoreUrl: play }), play);
  assert.equal(appBannerStoreUrl("ios", { playStoreUrl: play }), null);
  assert.equal(appBannerStoreUrl("ios", { playStoreUrl: play, appStoreUrl: " " }), null);
  assert.equal(appBannerStoreUrl("ios", { playStoreUrl: play, appStoreUrl: appStore }), appStore);
  assert.equal(appBannerStoreUrl(null, { playStoreUrl: play, appStoreUrl: appStore }), null);
  assert.equal(appBannerStoreUrl("android", {}), null);
});

test("a closed banner stays away for 14 days", () => {
  const now = Date.UTC(2026, 10, 29);
  assert.equal(appBannerDismissed(null, now), false);
  assert.equal(appBannerDismissed("not a time", now), false);
  assert.equal(appBannerDismissed(String(now - 1000), now), true);
  assert.equal(appBannerDismissed(String(now - APP_BANNER_QUIET_MS + 1), now), true);
  assert.equal(appBannerDismissed(String(now - APP_BANNER_QUIET_MS), now), false);
  // A clock set back does not hide it for good.
  assert.equal(appBannerDismissed(String(now + 60_000), now), false);
});
