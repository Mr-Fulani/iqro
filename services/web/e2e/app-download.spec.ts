import { expect, test } from "@playwright/test";

// The link the app and the site share (app/download/route.ts). playwright.config.ts
// sets both store URLs; lib/app-download.test.ts covers the switched-off stores.
const DEVICES = [
  {
    name: "Android",
    userAgent: "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 Chrome/131.0 Mobile Safari/537.36",
    location: "https://play.google.com/store/apps/details?id=forum.iqro.app",
  },
  {
    name: "iPhone",
    userAgent: "Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148",
    location: "https://apps.apple.com/gb/app/id6740000000",
  },
  {
    name: "computer",
    userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0 Safari/537.36",
    location: "/en#app",
  },
];

for (const device of DEVICES) {
  test(`/download sends ${device.name} to the right place`, async ({ request }) => {
    const response = await request.get("/download", {
      maxRedirects: 0,
      headers: { "User-Agent": device.userAgent, "Accept-Language": "en-GB,en;q=0.9" },
    });
    expect(response.status()).toBe(302);
    expect(response.headers().location).toBe(device.location);
    expect(response.headers()["cache-control"]).toContain("no-store");
  });
}

test("a computer lands on the home block with both store badges", async ({ page }) => {
  await page.goto("/download");
  await expect(page).toHaveURL(/\/ru#app$/);
  const card = page.locator("#app");
  await expect(card.getByTestId("app-store-badge")).toBeVisible();
  await expect(card.getByTestId("google-play-badge")).toBeVisible();
});
