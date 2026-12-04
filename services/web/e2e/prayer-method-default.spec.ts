import { expect, Page, test } from "@playwright/test";

// With a folder, the page is also saved as pictures for docs/guides:
//   PRAYER_METHOD_SHOTS=/tmp/shots npx playwright test e2e/prayer-method-default.spec.ts
const shots = process.env.PRAYER_METHOD_SHOTS;

function method(index: number, code: string, ru: string) {
  return {
    id: `01992d87-6c00-7000-8000-00000000070${index}`,
    code,
    available: true,
    name: { ar: ru, en: code, ru, tr: code },
    description: { ar: "", en: "", ru: "" },
    parameters: {
      fajr_angle: "18.00",
      isha: { type: "angle", angle: "17.00", interval_minutes: null, ramadan_interval_minutes: null },
      method_adjustments: { fajr: 0, sunrise: 0, dhuhr: 0, asr: 0, maghrib: 0, isha: 0 },
    },
    high_latitude_rules: { supported: ["middle_of_night"], default: "middle_of_night" },
    polar_resolutions: { supported: ["unresolved"], default: "unresolved" },
    checksum_sha256: String(index).repeat(64),
  };
}

const diyanet = method(1, "diyanet", "Диянет (Турция)");
const league = method(2, "muslim-world-league", "Всемирная исламская лига");
const ummAlQura = method(3, "umm-al-qura", "Университет Умм аль-Кура, Мекка");
const methods = [diyanet, league, ummAlQura];

async function mockPrayerApi(page: Page) {
  const calculations: Array<Record<string, unknown>> = [];
  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ status: 401 }));
  await page.route("**/api/v1/**", async (route) => {
    const request = route.request();
    const url = new URL(request.url());
    if (url.pathname === "/api/v1/prayer/methods") {
      return route.fulfill({
        json: {
          catalog_version: "2026.3",
          configuration_schema_version: 1,
          algorithm: { id: "adhan-js-python-adapter", version: "4.4.4-quran.1-adhanpy.1.0.5", upstream: "adhan" },
          timezone_database_version: "2026.5",
          checksum_sha256: "b".repeat(64),
          methods,
          regional_defaults: {
            fallback: "muslim-world-league",
            countries: { TR: "diyanet", SA: "umm-al-qura" },
            timezones: { "Europe/Istanbul": "TR", "Asia/Riyadh": "SA" },
          },
        },
      });
    }
    if (url.pathname === "/api/v1/prayer/calculate") {
      const calculation = request.postDataJSON() as Record<string, unknown>;
      calculations.push(calculation);
      const used = methods.find((item) => item.id === calculation.method_config_id)!;
      return route.fulfill({
        json: {
          date: calculation.date,
          timezone: calculation.timezone,
          method: { id: used.id, code: used.code, name: used.name },
          times: {},
        },
      });
    }
    return route.fulfill({ status: 404, json: { detail: `Unhandled ${url.pathname}` } });
  });
  return calculations;
}

test("a new visitor gets the usual method of the place, until one is chosen by hand", async ({ page }) => {
  const calculations = await mockPrayerApi(page);
  await page.goto("/ru/prayer");
  const select = page.getByLabel("Метод расчёта");
  const note = page.getByTestId("prayer-method-note");

  // Makkah is the starting place.
  await expect(select).toHaveValue(ummAlQura.id);
  await expect(note).toHaveText(/подобран по стране/);
  await expect(select.locator("option", { hasText: "рекомендуется для этого места" })).toHaveText(
    /Умм аль-Кура/,
  );
  await expect(page.getByTestId("prayer-method-suggestion")).toHaveCount(0);

  await page.getByLabel("Быстрый выбор города").selectOption({ label: "Стамбул (Турция)" });
  await expect(select).toHaveValue(diyanet.id);
  await expect.poll(() => calculations.at(-1)?.method_config_id).toBe(diyanet.id);
  if (shots) await page.screenshot({ path: `${shots}/site-1-auto.png` });

  // A country outside the table: the Muslim World League.
  await page.getByLabel("Быстрый выбор города").selectOption({ label: "Москва (Россия)" });
  await expect(select).toHaveValue(league.id);

  // Chosen by hand: the method stays wherever the place moves.
  await select.selectOption(ummAlQura.id);
  await expect(note).toHaveText("");
  await page.getByLabel("Быстрый выбор города").selectOption({ label: "Стамбул (Турция)" });
  await expect(select).toHaveValue(ummAlQura.id);
  await expect(select.locator("option", { hasText: "рекомендуется для этого места" })).toHaveText(
    /Диянет/,
  );
  await expect(page.getByTestId("prayer-method-suggestion")).toHaveCount(0);
});

test("a visitor from before the country table is asked once and never moved", async ({ page }) => {
  const calculations = await mockPrayerApi(page);
  // What the page stored before the country table: a place and the old starting method.
  await page.addInitScript(
    ([key, value]) => {
      if (!window.localStorage.getItem(key)) window.localStorage.setItem(key, value);
    },
    [
      "quran_prayer_location_v1:anonymous",
      JSON.stringify({
        latitude: "41.0082",
        longitude: "28.9784",
        timezone: "Europe/Istanbul",
        method_config_id: league.id,
        asr_method: "standard",
        updated_at: "2026-11-01T00:00:00.000Z",
      }),
    ],
  );
  await page.goto("/ru/prayer");
  const select = page.getByLabel("Метод расчёта");
  const suggestion = page.getByTestId("prayer-method-suggestion");

  await expect(select).toHaveValue(league.id);
  await expect(suggestion).toContainText(
    "Для этого места обычно используют метод «Диянет (Турция)». Сейчас выбран «Всемирная исламская лига».",
  );
  await expect.poll(() => calculations.length).toBeGreaterThan(0);
  expect(calculations.every((item) => item.method_config_id === league.id)).toBe(true);
  if (shots) await page.screenshot({ path: `${shots}/site-2-suggestion.png` });

  // «Keep»: nothing changes, and the question does not come back.
  await page.getByTestId("prayer-method-suggestion-keep").click();
  await expect(suggestion).toHaveCount(0);
  await expect(select).toHaveValue(league.id);
  await page.reload();
  await expect(select).toHaveValue(league.id);
  await expect(page.getByTestId("prayer-qibla")).toBeVisible();
  await expect(suggestion).toHaveCount(0);
});

test("accepting the suggestion switches to the usual method", async ({ page }) => {
  const calculations = await mockPrayerApi(page);
  await page.addInitScript(
    ([key, value]) => {
      if (!window.localStorage.getItem(key)) window.localStorage.setItem(key, value);
    },
    [
      "quran_prayer_location_v1:anonymous",
      JSON.stringify({
        latitude: "41.0082",
        longitude: "28.9784",
        timezone: "Europe/Istanbul",
        method_config_id: league.id,
        updated_at: "2026-11-01T00:00:00.000Z",
      }),
    ],
  );
  await page.goto("/ru/prayer");
  const select = page.getByLabel("Метод расчёта");

  await page.getByTestId("prayer-method-suggestion-accept").click();

  await expect(select).toHaveValue(diyanet.id);
  await expect(page.getByTestId("prayer-method-suggestion")).toHaveCount(0);
  await expect.poll(() => calculations.at(-1)?.method_config_id).toBe(diyanet.id);
  // From now on the method follows the place.
  await page.getByLabel("Быстрый выбор города").selectOption({ label: "Мекка (Саудовская Аравия)" });
  await expect(select).toHaveValue(ummAlQura.id);
});
