import { devices, expect, test } from "@playwright/test";
import sharp from "sharp";

// A shared ayah link (the app's «Поделиться») opens the whole surah in the
// site's reader at that ayah; phones get the app's banner; chats get a picture
// of the ayah. playwright.config.ts sets both store URLs.
const AYAH_PATH = "/ru/quran/madani-hafs/surah/1/ayah/5";
const PLAY_URL = "https://play.google.com/store/apps/details?id=forum.iqro.app";
// The Russian page links to the Russian App Store (lib/store-badge.ts).
const APP_STORE_URL = "https://apps.apple.com/ru/app/id6740000000";

// A describe group cannot switch the browser; the phone's size and user agent are enough.
function withoutBrowserType<T extends { defaultBrowserType?: string }>(device: T): Omit<T, "defaultBrowserType"> {
  const copy = { ...device };
  delete copy.defaultBrowserType;
  return copy;
}

test("a shared ayah opens the surah in the reader at that ayah", async ({ page }) => {
  await page.goto(AYAH_PATH);
  await expect(page).toHaveTitle("Сура 1, аят 5: Аль-Фатиха | IQRO");
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute("href", /\/ru\/quran\/madani-hafs\/surah\/1\/ayah\/5$/);
  const ayah = page.locator("#quran-ayah-1-5");
  await expect(ayah).toHaveClass(/is-navigation-target/);
  await expect(ayah).toBeInViewport();
  // The rest of the surah is there, in the text view, with the site's header.
  await expect(page.locator("#quran-ayah-1-1")).toHaveCount(1);
  await expect(page.locator("#quran-ayah-1-7")).toHaveCount(1);
  await expect(page.locator(".quran-mode-switch .btn").first()).toHaveClass(/btn-primary/);
  await expect(page.locator(".app-header")).toBeVisible();
  await expect(ayah.locator(".ayah-play-button")).toBeVisible();
  // A computer gets both store badges and no single «Скачать» button.
  const banner = page.getByTestId("app-banner");
  await expect(banner).toBeVisible();
  await expect(banner.getByTestId("google-play-badge")).toHaveAttribute("href", PLAY_URL);
  await expect(banner.getByTestId("app-banner-store")).toHaveCount(0);
});

test("chats show the ayah and the du'a as a picture", async ({ page, request }) => {
  for (const path of [AYAH_PATH, "/ru/dua/hisn-al-muslim/1"]) {
    await page.goto(path);
    const image = await page.locator('meta[property="og:image"]').getAttribute("content");
    expect(image).toMatch(/\/share-preview\/ru\/(quran\/madani-hafs\/1\/5|dua\/hisn-al-muslim\/1)\?v=\d+$/);
    await expect(page.locator('meta[name="twitter:image"]')).toHaveAttribute("content", image!);
    await expect(page.locator('meta[property="og:image:width"]')).toHaveAttribute("content", "1200");
    const response = await request.get(new URL(image!).pathname + new URL(image!).search);
    expect(response.ok()).toBe(true);
    expect(response.headers()["content-type"]).toBe("image/jpeg");
    expect(response.headers()["cache-control"]).toContain("max-age=");
    const body = await response.body();
    expect(body.length).toBeLessThan(300_000);
    const { width, height } = await sharp(body).metadata();
    expect({ width, height }).toEqual({ width: 1200, height: 630 });
  }
  expect((await request.get("/share-preview/ru/quran/madani-hafs/115/1")).status()).toBe(404);
});

test.describe("on an Android phone", () => {
  test.use(withoutBrowserType(devices["Pixel 7"]));

  test("the app's banner links to Google Play and stays closed for the visit", async ({ page, context }) => {
    await page.goto(AYAH_PATH);
    const banner = page.getByTestId("app-banner");
    await expect(banner).toBeVisible();
    await expect(banner).toContainText("IQRO в приложении");
    await expect(banner.getByTestId("app-banner-store")).toHaveAttribute("href", PLAY_URL);
    // It stays at the top of the screen over the ayah the reader scrolled to,
    // and covers none of it.
    await expect(page.locator("#quran-ayah-1-5")).toBeInViewport();
    const [bannerBox, ayahBox] = await Promise.all([
      banner.boundingBox(),
      page.locator("#quran-ayah-1-5 .quran-arabic-text").boundingBox(),
    ]);
    expect(bannerBox!.y).toBeGreaterThanOrEqual(0);
    expect(bannerBox!.y + bannerBox!.height).toBeLessThanOrEqual(ayahBox!.y);

    await banner.getByTestId("app-banner-close").click();
    await expect(banner).toHaveCount(0);
    await page.goto("/ru/dua/hisn-al-muslim/1");
    await expect(page.locator(".dua-page")).toBeVisible();
    await expect(page.getByTestId("app-banner")).toHaveCount(0);

    // A shared link opened later (a new tab) offers the app again.
    const later = await context.newPage();
    await later.goto("/ru/dua/hisn-al-muslim/1");
    await expect(later.getByTestId("app-banner-store")).toHaveAttribute("href", PLAY_URL);
  });
});

test.describe("on an iPhone", () => {
  // Safari's engine is not needed: the banner reads the device from its user agent.
  test.use(withoutBrowserType(devices["iPhone 14"]));

  test("the banner links to the App Store once its link is set", async ({ page }) => {
    await page.goto("/ru/dua/hisn-al-muslim/1");
    await expect(page.getByTestId("app-banner-store")).toHaveAttribute("href", APP_STORE_URL);
  });
});
