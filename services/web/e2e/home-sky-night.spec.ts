// The home page's sky by night: the moon stands still past the day's last
// stop and the dashed way of the sun is not drawn, so nothing in the sky reads
// as "now" on the scale of the day's prayers. The rule itself is covered by
// lib/sky-band.test.ts.
//
// With a folder, the same views are saved as pictures for docs/guides/home-sky:
//
//   SCREENSHOT_DIR=/tmp/shots npx playwright test e2e/home-sky-night.spec.ts
import { expect, test, type Page } from "@playwright/test";

const directory = process.env.SCREENSHOT_DIR;
const methodId = "01992d87-6c00-7000-8000-000000000601";

// Moscow, 6 November 2026: fajr 05:52, sunrise 07:41, maghrib 16:38, isha 18:22.
async function openHome(page: Page, locale: string, clock: string, viewport: { width: number; height: number }) {
  await page.setViewportSize(viewport);
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.clock.setFixedTime(new Date(`2026-11-06T${clock}:00+03:00`));
  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ status: 401 }));
  await page.route("**/api/v1/prayer/methods", (route) =>
    route.fulfill({
      json: {
        catalog_version: "2026.1",
        configuration_schema_version: 1,
        checksum_sha256: "b".repeat(64),
        methods: [
          {
            id: methodId,
            code: "muslim-world-league",
            available: true,
            name: { ar: "", en: "MWL", ru: "Всемирная исламская лига" },
            description: { ar: "", en: "", ru: "" },
            checksum_sha256: "a".repeat(64),
          },
        ],
      },
    }),
  );
  await page.route("**/api/v1/prayer/calculate", (route) =>
    route.fulfill({
      json: {
        date: "2026-11-06",
        timezone: "Europe/Moscow",
        method: { id: methodId, code: "muslim-world-league" },
        times: {
          fajr: { local: "2026-11-06T05:52:00+03:00" },
          sunrise: { local: "2026-11-06T07:41:00+03:00" },
          dhuhr: { local: "2026-11-06T12:15:00+03:00" },
          asr: { local: "2026-11-06T14:18:00+03:00" },
          maghrib: { local: "2026-11-06T16:38:00+03:00" },
          isha: { local: "2026-11-06T18:22:00+03:00" },
        },
      },
    }),
  );
  await page.goto(`/${locale}`);
  const sky = page.getByTestId("home-sky");
  await expect(sky.getByText("18:22", { exact: true })).toBeVisible();
  return sky;
}

const phone = { width: 390, height: 844 };
const narrow = { width: 320, height: 760 };
const desktop = { width: 1280, height: 900 };

for (const [name, locale, clock, viewport] of [
  ["phone-ru", "ru", "21:40", phone],
  ["phone-midnight-ru", "ru", "00:30", phone],
  ["phone-ar", "ar", "21:40", phone],
  ["narrow-ru", "ru", "21:40", narrow],
  ["desktop-ru", "ru", "21:40", desktop],
  ["desktop-ar", "ar", "21:40", desktop],
] as const) {
  test(`night sky, ${name}: a still moon, no way of the sun`, async ({ page }) => {
    const sky = await openHome(page, locale, clock, viewport);
    if (directory) await sky.screenshot({ path: `${directory}/site-night-${name}.png` });
    const moon = sky.getByTestId("home-sky-moon");
    await expect(moon).toBeVisible();
    await expect(sky.getByTestId("home-sky-arc")).toHaveCount(0);

    // The moon stands at the end of the band (the start, in Arabic), clear of
    // the title and of the two buttons above it.
    const band = (await sky.locator(".home-sky-art").boundingBox())!;
    const disc = (await moon.locator("circle").nth(1).boundingBox())!;
    const centre = disc.x + disc.width / 2 - band.x;
    expect(Math.abs(centre - (locale === "ar" ? 40 : band.width - 40))).toBeLessThan(2);
    for (const other of [".home-sky-copy", ".home-sky-button >> nth=0", ".home-sky-button >> nth=1"]) {
      const box = (await sky.locator(other).boundingBox())!;
      expect(box.y + box.height, other).toBeLessThanOrEqual(disc.y);
    }
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(viewport.width);
  });
}

for (const [name, clock] of [
  ["after fajr", "06:46"],
  ["day", "13:08"],
  ["after maghrib", "17:30"],
] as const) {
  test(`${name}: the way of the sun, no moon`, async ({ page }) => {
    const sky = await openHome(page, "ru", clock, phone);
    await expect(sky.getByTestId("home-sky-arc")).toHaveCount(1);
    await expect(sky.getByTestId("home-sky-moon")).toHaveCount(0);
    if (directory) await sky.screenshot({ path: `${directory}/site-${name.replace(" ", "-")}-phone-ru.png` });
  });
}
