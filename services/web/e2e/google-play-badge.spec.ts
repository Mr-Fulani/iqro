import { expect, test } from "@playwright/test";

// playwright.config.ts sets NEXT_PUBLIC_ANDROID_PLAY_STORE_URL; the switched-off
// state is covered by lib/store-badge.test.ts.
const STORE_URL = "https://play.google.com/store/apps/details?id=forum.iqro.app";
const LABELS = {
  ru: "Доступно в Google Play",
  en: "Get it on Google Play",
  ar: "احصل عليه من Google Play",
  tr: "Google Play'den alın",
};

for (const [locale, label] of Object.entries(LABELS)) {
  test(`Google Play badge on the home page and in the footer: ${locale}`, async ({ page }) => {
    test.slow(); // two pages
    // Every page has the badge in its footer; the home page in its app card as well.
    for (const path of [`/${locale}/dua`, `/${locale}`]) {
      await page.goto(path);
      await expect(page.getByTestId("google-play-badge")).toHaveCount(path === `/${locale}` ? 2 : 1);
      const badges = page.locator(".footer-app-stores").getByTestId("google-play-badge");
      await expect(badges).toHaveAttribute("href", STORE_URL);
      await expect(badges).toHaveAttribute("target", "_blank");
      await expect(badges).toHaveAttribute("rel", /noopener/);
      const image = badges.getByRole("img", { name: label });
      await expect(image).toHaveAttribute("src", `/images/store/google-play-${locale}.webp`);
    }
    const homeBadge = page.getByTestId("home-app-card").getByTestId("google-play-badge");
    await homeBadge.scrollIntoViewIfNeeded();
    await expect(homeBadge.getByRole("img")).toHaveJSProperty("complete", true);
    expect(await homeBadge.getByRole("img").evaluate((img: HTMLImageElement) => img.naturalWidth)).toBeGreaterThan(0);
  });
}

test("Google Play badge stays in the page flow on a phone", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/ru");
  const card = page.getByTestId("home-app-card");
  await card.scrollIntoViewIfNeeded();
  await expect(card).toBeVisible();
  expect(await card.evaluate((element) => getComputedStyle(element).position)).toBe("static");
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
});

test("the stores' badges stand under the description in the footer, on a phone too", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  for (const locale of Object.keys(LABELS)) {
    await page.goto(`/${locale}`);
    // On a phone the footer opens under «Об IQRO и полезные ссылки», as on every page.
    const footer = page.locator(".mobile-footer-details");
    // The server sends it open; the page folds it on a phone once it has loaded.
    await expect(footer).not.toHaveAttribute("open", "");
    await footer.locator("summary").click();
    await expect(footer).toHaveAttribute("open", "");
    const row = page.locator(".footer-brand .footer-app-stores");
    await row.scrollIntoViewIfNeeded();
    await expect(row.getByTestId("app-store-badge")).toBeVisible();
    await expect(row.getByTestId("google-play-badge")).toBeVisible();
    await expect(row.getByTestId("google-play-badge")).toHaveAttribute("href", STORE_URL);
    // Right under the line about IQRO, not under the social links.
    expect(await page.evaluate(() => {
      const text = document.querySelector(".footer-brand p")!.getBoundingClientRect();
      const stores = document.querySelector(".footer-brand .footer-app-stores")!.getBoundingClientRect();
      return stores.top >= text.bottom && stores.top - text.bottom < 48;
    })).toBe(true);
  }
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
});
