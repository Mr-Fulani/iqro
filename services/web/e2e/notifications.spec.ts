import { expect, Page, test } from "@playwright/test";

const activeSession = {
  token_type: "Bearer",
  access_token: "active-access-token",
  expires_in: 900,
  access_expires_at: "2026-08-23T18:15:00Z",
  user: {
    id: "00000000-0000-7000-8000-000000000102",
    status: "active",
    preferred_locale: "ru",
    email: "reader@example.com",
  },
  device: {
    id: "00000000-0000-7000-8000-000000000201",
    platform: "web",
    locale: "ru",
    app_version: "1.0.0",
    bootstrap_generation: 1,
  },
};

const webPushStatus = {
  available: true,
  enabled: true,
  vapid_public_key: "AQID",
  timezone_name: "Europe/Istanbul",
  locale: "ru",
  prayer_location_configured: true,
  prayer_profile_configured: true,
  supported_reminder_types: ["prayer", "quran_review", "occasion"],
};

async function installConnectedBrowser(page: Page) {
  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ json: activeSession }));
  await page.addInitScript(() => {
    const subscription = {
      endpoint: "https://fcm.googleapis.com/fcm/send/occasion-test",
      expirationTime: null,
      toJSON: () => ({
        endpoint: "https://fcm.googleapis.com/fcm/send/occasion-test",
        keys: { p256dh: "test-p256dh", auth: "test-auth" },
      }),
    };
    Object.defineProperty(window, "Notification", {
      configurable: true,
      value: { permission: "granted", requestPermission: async () => "granted" },
    });
    Object.defineProperty(window, "PushManager", { configurable: true, value: function PushManager() {} });
    Object.defineProperty(navigator, "serviceWorker", {
      configurable: true,
      value: {
        getRegistration: async () => ({ pushManager: { getSubscription: async () => subscription } }),
      },
    });
  });
}

test("More shows contact, follow, rate and the app's rows like the app", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/ru/more");
  const screen = page.locator(".more-page");

  await expect(screen.getByTestId("more-contact")).toHaveAttribute("href", "/ru/contacts");
  await expect(screen.getByTestId("more-notifications")).toHaveAttribute("href", "/ru/notifications");

  await screen.getByTestId("more-follow").click();
  const social = page.getByRole("dialog", { name: "Мы в соцсетях" });
  await expect(social).toBeVisible();
  const telegram = social.getByRole("link", { name: "Telegram: @iqro_forum" });
  await expect(telegram).toHaveAttribute("href", "https://t.me/iqro_forum");
  await expect(telegram).toHaveAttribute("target", "_blank");
  await expect(telegram).toHaveAttribute("rel", /noopener noreferrer/);
  await page.keyboard.press("Escape");
  await expect(social).toBeHidden();

  await screen.getByTestId("more-rate").click();
  const rate = page.getByRole("dialog", { name: "Оценить IQRO" });
  await expect(rate.getByTestId("google-play-badge")).toHaveAttribute(
    "href",
    "https://play.google.com/store/apps/details?id=forum.iqro.app&showAllReviews=true",
  );
  await expect(rate.getByTestId("app-store-badge")).toHaveAttribute(
    "href",
    "https://apps.apple.com/ru/app/id6740000000?action=write-review",
  );
  await rate.getByRole("button", { name: "Закрыть" }).click();
  await expect(rate).toBeHidden();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
});

test("the notifications page switches the Friday occasions with the feature header", async ({ page }) => {
  await installConnectedBrowser(page);
  const creates: Array<Record<string, unknown>> = [];
  const patches: Array<Record<string, unknown>> = [];
  const featureHeaders: Array<string | undefined> = [];
  const reminders: Array<Record<string, unknown>> = [
    {
      // Another kind of rule must not show up among the occasions.
      id: "01992d87-6c00-7000-8000-000000000901",
      reminder_type: "prayer",
      schedule: { kind: "prayer", prayer_event: "fajr", prayer_offset_minutes: 0 },
      review_target: null,
      weekdays_mask: 127,
      timezone: { mode: "device_local" },
      delivery_mode: "local",
      signal: "sound",
      is_enabled: true,
      revision: 1,
      client_updated_at: "2026-08-23T16:00:00Z",
      device_id: null,
      deleted_at: null,
      created_at: "2026-08-23T16:00:00Z",
      updated_at: "2026-08-23T16:00:00Z",
    },
  ];

  await page.route("**/api/v1/**", async (route) => {
    const request = route.request();
    const url = new URL(request.url());
    if (url.pathname.startsWith("/api/v1/me/reminders")) {
      featureHeaders.push(request.headers()["x-iqro-reminder-features"]);
    }
    if (url.pathname === "/api/v1/me/web-push") return route.fulfill({ json: webPushStatus });
    if (url.pathname === "/api/v1/me/prayer-reading-plan") {
      return route.fulfill({
        json: {
          goal: null, targets: {}, achieved_amount: "0", target_amount: "0", remaining_amount: "0",
          local_date: "2026-08-23", timezone_name: "Europe/Istanbul", plan: null, check_ins: [],
          achieved_pages: 0, target_pages: 0, remaining_pages: 0,
        },
      });
    }
    if (url.pathname === "/api/v1/me/reminders" && request.method() === "GET") {
      return route.fulfill({
        json: {
          mode: "full_snapshot", authoritative: true, generated_at: "2026-08-23T16:00:00Z",
          count: reminders.length, reminders,
        },
      });
    }
    if (url.pathname === "/api/v1/me/reminders" && request.method() === "POST") {
      const payload = request.postDataJSON() as Record<string, unknown>;
      creates.push(payload);
      const saved = {
        ...reminders[0], ...payload, review_target: null, delivery_mode: "local", revision: 1, deleted_at: null,
      };
      return route.fulfill({ status: 201, json: saved });
    }
    if (url.pathname.startsWith("/api/v1/me/reminders/") && request.method() === "PATCH") {
      const payload = request.postDataJSON() as Record<string, unknown>;
      patches.push(payload);
      const id = url.pathname.split("/").at(-1);
      const created = creates.find((item) => item.id === id) || {};
      return route.fulfill({
        json: { ...reminders[0], ...created, ...payload, id, review_target: null, revision: 2 },
      });
    }
    if (url.pathname === "/api/v1/quran/editions/madani-hafs/surahs") return route.fulfill({ json: [] });
    return route.fulfill({ status: 404, json: { detail: `Unhandled ${url.pathname}` } });
  });

  await page.goto("/ru/notifications");
  await expect(page.getByRole("heading", { name: "Уведомления", level: 1 })).toBeVisible();
  for (const title of ["Время намаза", "Чтение после намаза", "Пятница", "Салават Пророку ﷺ", "Повторение заученного"]) {
    await expect(page.getByRole("heading", { name: title, level: 2 })).toBeVisible();
  }
  // One browser-notifications panel for the whole page.
  await expect(page.getByRole("button", { name: "Отключить уведомления" })).toHaveCount(1);
  await expect(page.getByRole("link", { name: "Открыть план чтения" })).toHaveAttribute("href", "/ru/planner");

  const kahf = page.getByTestId("occasion-friday_kahf");
  await expect(kahf).toHaveAttribute("aria-checked", "false");
  await expect(page.getByTestId("occasion-friday_salawat")).toHaveAttribute("aria-checked", "false");
  await kahf.click();
  await expect(kahf).toHaveAttribute("aria-checked", "true");
  expect(creates[0]).toMatchObject({
    reminder_type: "occasion",
    schedule: { kind: "occasion", occasion: "friday_kahf" },
    weekdays_mask: 127,
    timezone: { mode: "device_local" },
    is_enabled: true,
  });
  await kahf.click();
  await expect(kahf).toHaveAttribute("aria-checked", "false");
  expect(patches[0]).toMatchObject({ base_revision: 1, is_enabled: false });
  // The Fajr rule stays a prayer switch.
  await expect(page.getByRole("switch", { name: /^Фаджр:/ })).toHaveAttribute("aria-checked", "true");
  expect(featureHeaders.length).toBeGreaterThan(0);
  expect(featureHeaders.every((value) => value === "occasion")).toBe(true);
});
