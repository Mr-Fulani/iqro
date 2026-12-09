import { expect, test } from "@playwright/test";

const siteUrl =
  process.env.PLAYWRIGHT_BASE_URL ||
  `http://127.0.0.1:${process.env.PLAYWRIGHT_WEB_PORT || (process.env.PLAYWRIGHT_PRODUCTION === "1" ? 3101 : 3100)}`;

// These tests intentionally cold-compile many dynamic App Router segments. Running them
// serially avoids Turbopack development artifacts being read while another worker rewrites them.
test.describe.configure({ mode: "serial", timeout: 60_000 });

test.beforeEach(async ({ page }) => {
  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ status: 401 }));
  await page.route("**/api/v1/**", (route) =>
    route.fulfill({ status: 404, json: { detail: "Not available in the SEO contract test." } }),
  );
});

test("public Quran page exposes page-specific canonical and social metadata", async ({ page }) => {
  await page.goto("/ru/quran");

  await expect(page).toHaveTitle("Читать Коран — Мединский Мусхаф Хафс | IQRO");
  await expect(page.locator('meta[name="description"]')).toHaveAttribute(
    "content",
    /Читайте 114 сур Священного Корана/,
  );
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}/ru/quran`,
  );
  await expect(page.locator('link[rel="alternate"][hreflang="en"]')).toHaveAttribute(
    "href",
    `${siteUrl}/en/quran`,
  );
  await expect(page.locator('link[rel="alternate"][hreflang="ar"]')).toHaveAttribute(
    "href",
    `${siteUrl}/ar/quran`,
  );
  await expect(page.locator('link[rel="alternate"][hreflang="x-default"]')).toHaveAttribute(
    "href",
    `${siteUrl}/ru/quran`,
  );
  await expect(page.locator('meta[name="robots"]')).toHaveAttribute("content", /index, follow/);
  await expect(page.locator('meta[property="og:title"]')).toHaveAttribute(
    "content",
    "Читать Коран — Мединский Мусхаф Хафс",
  );
  await expect(page.locator('meta[name="twitter:card"]')).toHaveAttribute(
    "content",
    "summary_large_image",
  );
});

test("social links with UTM tags open the page and stay out of canonical", async ({ page }) => {
  const tags = "utm_source=instagram&utm_medium=social&utm_campaign=profile";

  // A profile link without a locale: the redirect must carry the tags to the page.
  await page.goto(`/quran?${tags}`);
  await expect(page).toHaveURL(`${siteUrl}/ru/quran?${tags}`);
  await expect(page).toHaveTitle("Читать Коран — Мединский Мусхаф Хафс | IQRO");
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}/ru/quran`,
  );
  await expect(page.locator('meta[property="og:url"]')).toHaveAttribute(
    "content",
    `${siteUrl}/ru/quran`,
  );
  for (const link of await page.locator(".footer-social .social-link").all()) {
    await expect(link).not.toHaveAttribute("href", /utm_/);
  }
});

test("account routes are explicitly excluded from indexing", async ({ page }) => {
  await page.goto("/ru/login");

  await expect(page).toHaveTitle("Вход в аккаунт | IQRO");
  await expect(page.locator('meta[name="robots"]')).toHaveAttribute("content", /noindex/);
  await expect(page.locator('meta[name="robots"]')).toHaveAttribute("content", /nofollow/);
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}/ru/login`,
  );
});

test("unknown routes return the localized 404 surface and stay out of the index", async ({ page }) => {
  const response = await page.goto("/ru/this-page-does-not-exist");
  expect(response?.status()).toBe(404);
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("Страница не найдена");
  await expect(page.locator('meta[name="robots"]')).toHaveAttribute("content", /noindex/);
  await expect(page.getByRole("link", { name: "Вернуться на главную" })).toHaveAttribute(
    "href",
    "/ru",
  );
});

test("locale-prefixed routes drive language, direction, and localized navigation", async ({ page }) => {
  await page.goto("/ar/quran");

  await expect(page.locator("html")).toHaveAttribute("lang", "ar");
  await expect(page.locator("html")).toHaveAttribute("dir", "rtl");
  await expect(page).toHaveTitle("قراءة القرآن — مصحف المدينة برواية حفص | IQRO");
  await expect(page.locator('.app-menu a[href="/ar/audio"]')).toBeVisible();

  const unsupported = await page.request.get("/de/quran");
  expect(unsupported.status()).toBe(404);
});

test("robots and sitemap publish only the current public route set", async ({ request }) => {
  const robotsResponse = await request.get("/robots.txt");
  expect(robotsResponse.ok()).toBe(true);
  const robots = await robotsResponse.text();
  expect(robots).toContain("Disallow: /api/");
  expect(robots).toContain("Disallow: /profile");
  expect(robots).toContain("Disallow: /ru/profile");
  expect(robots).toContain(`Sitemap: ${siteUrl}/sitemap.xml`);
  expect(robots).toContain(`Sitemap: ${siteUrl}/sitemaps/quran/sitemap.xml`);
  expect(robots).toContain(`Sitemap: ${siteUrl}/sitemaps/audio/sitemap.xml`);
  expect(robots).toContain(`Sitemap: ${siteUrl}/sitemaps/courses/sitemap.xml`);

  const sitemapResponse = await request.get("/sitemap.xml");
  expect(sitemapResponse.ok()).toBe(true);
  const sitemap = await sitemapResponse.text();
  for (const locale of ["ru", "en", "ar", "tr"]) {
    for (const path of [
      "",
      "/quran",
      "/dua",
      "/audio",
      "/prayer",
      "/salah",
      "/tajweed",
      "/courses",
      "/quiz",
      "/names",
      "/legal",
      "/privacy",
      "/terms",
      "/cookies",
      "/data-rights",
      "/providers",
      "/security",
      "/contacts",
      "/sources",
    ]) {
      expect(sitemap).toContain(`<loc>${siteUrl}/${locale}${path}</loc>`);
    }
  }
  expect(sitemap).not.toContain("/login");
  expect(sitemap).not.toContain("/register");
  expect(sitemap).not.toContain("/profile");
});

test("llms.txt describes the site for AI crawlers without account routes", async ({ request }) => {
  const response = await request.get("/llms.txt");
  expect(response.status()).toBe(200);
  expect(response.headers()["content-type"]).toContain("text/plain");
  const text = await response.text();
  expect(text.startsWith("# IQRO\n")).toBe(true);
  expect(text).toContain("https://play.google.com/store/apps/details?id=forum.iqro.app");
  for (const path of ["/login", "/register", "/profile", "/notes", "/api/", "/admin/"]) {
    expect(text).not.toContain(path);
  }
});

test("courses sitemap lists a course and its lessons only on its languages", async ({ request }) => {
  const response = await request.get("/sitemaps/courses/sitemap.xml");
  expect(response.ok()).toBe(true);
  const sitemap = await response.text();
  expect(sitemap).toContain(`<loc>${siteUrl}/ru/courses/ramadan</loc>`);
  expect(sitemap).toContain(`<loc>${siteUrl}/ar/courses/ramadan/namerenie</loc>`);
  expect(sitemap).not.toContain(`${siteUrl}/tr/courses/ramadan`);
});

test("published surah and ayah routes render indexable Quran text on the server", async ({ page, request }) => {
  const editionResponse = await request.get("/ru/quran/madani-hafs");
  expect(editionResponse.ok()).toBe(true);
  const editionHtml = await editionResponse.text();
  expect(editionHtml).toContain("Суры Корана — Мединский мусхаф");
  expect(editionHtml).toContain("/ru/quran/madani-hafs/surah/1");

  const surahPath = "/ru/quran/madani-hafs/surah/1";
  const serverResponse = await request.get(surahPath);
  expect(serverResponse.ok()).toBe(true);
  const html = await serverResponse.text();
  expect(html).toContain("Сура 1: Аль-Фатиха");
  expect(html).toContain("بِسْمِ اللَّهِ");
  expect(html).toContain("/ru/quran/madani-hafs/surah/1/ayah/1");

  await page.goto(surahPath);
  await expect(page).toHaveTitle("Сура 1: Аль-Фатиха | IQRO");
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("Сура 1: Аль-Фатиха");
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}${surahPath}`,
  );
  expect(
    (await page.locator('script[type="application/ld+json"]').allTextContents()).join("\n"),
  ).toContain("BreadcrumbList");

  // The server HTML holds the ayah itself; in the browser the reader takes
  // its place (e2e/ayah-share-landing.spec.ts).
  const ayahHtml = await (await request.get(`${surahPath}/ayah/1`)).text();
  expect(ayahHtml).toContain("seo-single-ayah");
  expect(ayahHtml).toContain("Сура 1, аят 1: Аль-Фатиха");
  expect(ayahHtml).toContain("بِسْمِ اللَّهِ");
  await page.goto(`${surahPath}/ayah/1`);
  await expect(page).toHaveTitle("Сура 1, аят 1: Аль-Фатиха | IQRO");
});

test("published Dua catalog renders topic cards on the server", async ({ request }) => {
  const response = await request.get("/ru/dua");

  expect(response.ok()).toBe(true);
  const html = await response.text();
  expect(html).toContain("Сон и пробуждение");
  expect(html).not.toContain("الْحَمْدُ للَّهِ");
  expect(html).toContain('href="/ru/dua/topics/sleep"');
});

test("published Dua topic route is localized, indexable, and server rendered", async ({ page, request }) => {
  const topicPath = "/ru/dua/hisn-al-muslim/categories/waking-up";
  const response = await request.get(topicPath);

  expect(response.ok()).toBe(true);
  const html = await response.text();
  expect(html).toContain("Слова поминания при пробуждении ото сна");
  // The chapter renders its du'a, each linking to its own page: no sitemap
  // lists them, so crawlers reach them through these links.
  expect(html).toContain('<p class="dua-arabic-line">');
  expect(html).toContain("Al-Bukhari 6314; Muslim 2711.");
  expect(html).toContain('href="/ru/dua/hisn-al-muslim/1"');
  expect(html).toContain('"@type":"BreadcrumbList"');

  await page.goto(topicPath);
  await expect(page).toHaveTitle("Слова поминания при пробуждении ото сна | IQRO");
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}${topicPath}`,
  );
  await expect(page.locator('link[rel="alternate"][hreflang="en"]')).toHaveAttribute(
    "href",
    `${siteUrl}/en/dua/hisn-al-muslim/categories/waking-up`,
  );
  await expect(page.locator('meta[name="robots"]')).toHaveAttribute("content", /index, follow/);
  await expect(page.locator(".dua-card")).toHaveCount(1);
  expect((await request.get("/ru/dua/not-a-published-topic")).status()).toBe(404);
});

test("published Dua canonical entry route resolves the active collection version", async ({ page }) => {
  const entryPath = "/ru/dua/hisn-al-muslim/1";

  await page.goto(entryPath);
  await expect(page).toHaveTitle(/Слова поминания при пробуждении ото сна/);
  await expect(page.locator(".dua-arabic")).toContainText("الْحَمْدُ للَّهِ");
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}${entryPath}`,
  );
});

test("published reciter and recitation routes render the licensed audio catalog on the server", async ({ page, request }) => {
  const reciterId = "00000000-0000-7000-8000-000000000159";
  const recitationId = "00000000-0000-7000-8000-000000000701";
  const catalogResponse = await request.get("/ru/audio/reciters");
  expect(catalogResponse.ok()).toBe(true);
  const catalogHtml = await catalogResponse.text();
  expect(catalogHtml).toContain("Опубликованные чтецы Корана");
  expect(catalogHtml).toContain(`/ru/audio/reciters/${reciterId}`);

  await page.goto(`/ru/audio/reciters/${reciterId}`);
  await expect(page).toHaveTitle("Чтец Махер аль-Муайкли — декламации Корана | IQRO");
  await expect(page.getByRole("heading", { level: 1 })).toContainText("Махер аль-Муайкли");
  await expect(page.getByRole("link", { name: /MURATTAL/ })).toHaveAttribute(
    "href",
    `/ru/audio/recitations/${recitationId}`,
  );

  const turkishReciterResponse = await request.get(`/tr/audio/reciters/${reciterId}`);
  expect(turkishReciterResponse.ok()).toBe(true);
  const turkishReciterHtml = await turkishReciterResponse.text();
  expect(turkishReciterHtml).toContain("Mahir el-Muaykli");
  expect(turkishReciterHtml).toContain("Suudi Arabistanlı Kur'an okuyucusu ve imamdır.");

  const recitationResponse = await request.get(`/ru/audio/recitations/${recitationId}`);
  expect(recitationResponse.ok()).toBe(true);
  const recitationHtml = await recitationResponse.text();
  expect(recitationHtml).toContain("Test streaming license");
  expect(recitationHtml).toContain("Сура 114");
  expect(recitationHtml).not.toContain("audio.example.test");
  expect(recitationHtml).toContain('"@type":"AudioObject"');
  expect(recitationHtml).toContain('"license":"https://example.test/licenses/audio"');
});

test("root layout publishes WebSite structured data", async ({ request }) => {
  const response = await request.get("/ru");
  expect(response.ok()).toBe(true);
  const html = await response.text();
  expect(html).toContain('"@type":"WebSite"');
  expect(html).toContain(`"@id":"${siteUrl}/#website"`);
  expect(html).toContain('"@type":"Organization"');
  expect(html).toContain(`"@id":"${siteUrl}/#organization"`);
  expect(html).toContain('"sameAs":["https://t.me/iqro_forum"]');
});

test("footer renders only published social profiles as safe external links", async ({ page }) => {
  await page.goto("/ru");

  const socialBlock = page.locator(".footer-social");
  await expect(socialBlock.getByText("Мы в социальных сетях")).toBeVisible();
  const telegram = socialBlock.getByRole("link", { name: "Telegram: @iqro_forum" });
  await expect(telegram).toHaveAttribute("href", "https://t.me/iqro_forum");
  await expect(telegram).toHaveAttribute("target", "_blank");
  await expect(telegram).toHaveAttribute("rel", "me noopener noreferrer");
  const youtube = socialBlock.getByRole("link", { name: "YouTube: IQRO" });
  await expect(youtube).toHaveAttribute("rel", "noopener noreferrer");
  await expect(socialBlock.locator(".social-link")).toHaveCount(2);
});

test("social profile grid stays inside a narrow RTL viewport", async ({ page }) => {
  await page.setViewportSize({ width: 360, height: 740 });
  await page.goto("/ar");

  await expect(page.locator("html")).toHaveAttribute("dir", "rtl");
  const geometry = await page.locator(".footer-social").evaluate((element) => {
    const box = element.getBoundingClientRect();
    return {
      left: box.left,
      right: box.right,
      viewport: document.documentElement.clientWidth,
      documentWidth: document.documentElement.scrollWidth,
    };
  });
  expect(geometry.left).toBeGreaterThanOrEqual(0);
  expect(geometry.right).toBeLessThanOrEqual(geometry.viewport);
  expect(geometry.documentWidth).toBe(geometry.viewport);
  await expect(page.locator(".footer-social .social-link")).toHaveCount(2);
});

test("public responses include the defense-in-depth security policy", async ({ request }) => {
  const response = await request.get("/ru");
  expect(response.ok()).toBe(true);
  const headers = response.headers();
  const contentSecurityPolicy = headers["content-security-policy"];
  expect(contentSecurityPolicy).toContain("default-src 'self'");
  expect(contentSecurityPolicy).toContain("frame-ancestors 'none'");
  expect(contentSecurityPolicy).toContain("font-src 'self' data: https://verses.quran.foundation");
  expect(contentSecurityPolicy).toContain("img-src 'self' blob: data: https:");
  expect(contentSecurityPolicy).toContain("media-src 'self' blob: https:");
  if (process.env.PLAYWRIGHT_PRODUCTION === "1") {
    expect(contentSecurityPolicy).not.toContain("img-src 'self' blob: data: https: http:");
    expect(contentSecurityPolicy).not.toContain("media-src 'self' blob: https: http:");
  } else {
    expect(contentSecurityPolicy).toContain("img-src 'self' blob: data: https: http:");
    expect(contentSecurityPolicy).toContain("media-src 'self' blob: https: http:");
  }
  expect(headers["permissions-policy"]).toContain("geolocation=(self)");
  expect(headers["referrer-policy"]).toBe("strict-origin-when-cross-origin");
  expect(headers["strict-transport-security"]).toBe("max-age=31536000; includeSubDomains");
  expect(headers["x-content-type-options"]).toBe("nosniff");
  expect(headers["x-frame-options"]).toBe("DENY");
  expect(headers["x-powered-by"]).toBeUndefined();
});

test("legal and contact pages are localized, canonical, and linked from the footer", async ({ page, request }) => {
  const privacyResponse = await request.get("/tr/privacy");
  expect(privacyResponse.ok()).toBe(true);
  const privacyHtml = await privacyResponse.text();
  expect(privacyHtml).toContain("Gizlilik Politikası");
  expect(privacyHtml).toContain("İşlediğimiz veriler");

  await page.goto("/ru/contacts");
  await expect(page).toHaveTitle("Контакты и обратная связь | IQRO");
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}/ru/contacts`,
  );
  await expect(page.getByRole("link", { name: "Открыть кабинет и feedback" })).toHaveAttribute(
    "href",
    "/ru/profile#feedback",
  );
  await expect(page.locator('.app-footer a[href="/ru/privacy"]')).toBeVisible();
  await expect(page.locator('.app-footer a[href="/ru/dua"]')).toHaveText("Ду’а");
  await expect(page.locator('.app-footer a[href="/ru/data-rights"]')).toBeVisible();
  await expect(page.locator('.app-footer a[href="/ru/security"]')).toBeVisible();
  await expect(page.locator('.app-footer a[href="/ru/sources"]')).toBeVisible();
  await expect(page.locator(".footer-brand")).toContainText("IQRO — Коран, аудио чтецов");
  await expect(page.locator(".footer-bottom")).toContainText(
    "© 2026 IQRO — Исламский форум",
  );
});

test("localized legal suite exposes working deletion and provider disclosures", async ({ page, request }) => {
  const languages = [
    ["ru", "Права пользователя и удаление данных"],
    ["en", "Data rights and account deletion"],
    ["ar", "حقوق البيانات وحذف الحساب"],
    ["tr", "Veri hakları ve hesap silme"],
  ] as const;

  for (const [locale, heading] of languages) {
    const response = await request.get(`/${locale}/data-rights`);
    expect(response.ok()).toBe(true);
    expect(await response.text()).toContain(heading);
  }

  await page.goto("/ru/data-rights");
  await expect(page).toHaveTitle("Права пользователя и удаление данных | IQRO");
  await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
    "href",
    `${siteUrl}/ru/data-rights`,
  );
  await expect(page.getByRole("link", { name: "Открыть удаление аккаунта в профиле" })).toHaveAttribute(
    "href",
    "/ru/profile#danger-zone-title",
  );

  const providers = await request.get("/en/providers");
  expect(providers.ok()).toBe(true);
  const providersHtml = await providers.text();
  expect(providersHtml).toContain("Hetzner Cloud");
  expect(providersHtml).toContain("Cloudflare");
  expect(providersHtml).toContain("Quran.Foundation");
});

test("sources page renders published provenance without exposing media URLs", async ({ request }) => {
  const response = await request.get("/ru/sources");
  expect(response.ok()).toBe(true);
  const html = await response.text();
  expect(html).toContain("Approved test source");
  expect(html).toContain("Test streaming license");
  expect(html).toContain("Test rights holder");
  expect(html).not.toContain("audio.example.test");
});

test("content revalidation accepts only authenticated allowlisted events", async ({ request }) => {
  const endpoint = "/api/internal/content-revalidation";
  const event = {
    type: "quran.edition.changed",
    action: "activated",
    edition: "madani-hafs",
    version: "1.0.0",
  };

  expect((await request.post(endpoint, { data: event })).status()).toBe(404);
  expect((await request.post(endpoint, {
    data: { ...event, arbitrary_tag: "everything" },
    headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
  })).status()).toBe(422);
  const accepted = await request.post(endpoint, {
    data: event,
    headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
  });
  expect(accepted.ok()).toBe(true);
  expect(await accepted.json()).toEqual({ accepted: true, type: event.type });

  const socialEvent = {
    type: "site.social_profiles.changed",
    action: "updated",
  };
  const acceptedSocial = await request.post(endpoint, {
    data: socialEvent,
    headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
  });
  expect(acceptedSocial.ok()).toBe(true);
  expect(await acceptedSocial.json()).toEqual({ accepted: true, type: socialEvent.type });

  const reciterEvent = {
    type: "audio.reciter.changed",
    action: "updated",
    reciter_id: "00000000-0000-7000-8000-000000000159",
  };
  const acceptedReciter = await request.post(endpoint, {
    data: reciterEvent,
    headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
  });
  expect(acceptedReciter.ok()).toBe(true);
  expect(await acceptedReciter.json()).toEqual({ accepted: true, type: reciterEvent.type });

  const duaEvent = {
    type: "dua.collection.changed",
    action: "updated",
    collection: "hisn-al-muslim",
    version: "hisn-full-2026-08-28",
  };
  const acceptedDua = await request.post(endpoint, {
    data: duaEvent,
    headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
  });
  expect(acceptedDua.ok()).toBe(true);
  expect(await acceptedDua.json()).toEqual({ accepted: true, type: duaEvent.type });

  const namesEvent = {
    type: "names.collection.changed",
    action: "activated",
    collection: "asma-al-husna",
    version: "2026-11-12",
  };
  const acceptedNames = await request.post(endpoint, {
    data: namesEvent,
    headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
  });
  expect(acceptedNames.ok()).toBe(true);
  expect(await acceptedNames.json()).toEqual({ accepted: true, type: namesEvent.type });
  for (const invalid of [
    { ...namesEvent, action: "deleted" },
    { ...namesEvent, collection: "../names" },
    { ...namesEvent, version: "" },
    { type: namesEvent.type, action: "activated", collection: "asma-al-husna" },
  ]) {
    expect((await request.post(endpoint, {
      data: invalid,
      headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
    })).status()).toBe(422);
  }

  const salahEvent = {
    type: "salah.course.changed",
    action: "published",
    course: "hanbali-umdah",
    version: "2026-10-18",
  };
  const acceptedSalah = await request.post(endpoint, {
    data: salahEvent,
    headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
  });
  expect(acceptedSalah.ok()).toBe(true);
  expect(await acceptedSalah.json()).toEqual({ accepted: true, type: salahEvent.type });
  for (const invalid of [
    { ...salahEvent, action: "deleted" },
    { ...salahEvent, course: "../hanbali" },
    { ...salahEvent, version: "" },
    { type: salahEvent.type, action: "published", course: "hanbali-umdah" },
  ]) {
    expect((await request.post(endpoint, {
      data: invalid,
      headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
    })).status()).toBe(422);
  }

  const courseEvent = {
    type: "courses.course.changed",
    action: "activated",
    course: "ramadan",
    version: "2",
  };
  const quizEvent = {
    type: "quizzes.quiz.changed",
    action: "withdrawn",
    quiz: "ramadan-basics",
    version: "1",
  };
  const catalogEvent = { type: "courses.catalog.changed", action: "updated" };
  for (const event of [courseEvent, { ...courseEvent, action: "withdrawn" }, catalogEvent, quizEvent]) {
    const accepted = await request.post(endpoint, {
      data: event,
      headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
    });
    expect(accepted.ok()).toBe(true);
    expect(await accepted.json()).toEqual({ accepted: true, type: event.type });
  }
  for (const invalid of [
    { ...courseEvent, action: "published" },
    { ...courseEvent, course: "salah" },
    { ...courseEvent, course: "Ramadan" },
    { ...courseEvent, course: "../ramadan" },
    { ...courseEvent, version: "" },
    { ...courseEvent, quiz: "ramadan-basics" },
    { type: courseEvent.type, action: "activated", course: "ramadan" },
    { ...catalogEvent, action: "activated" },
    { ...catalogEvent, course: "salah" },
    { ...quizEvent, action: "deleted" },
    { ...quizEvent, quiz: "quiz" },
    { ...quizEvent, version: "1/2" },
    { type: quizEvent.type, action: "withdrawn", course: "ramadan-basics", version: "1" },
  ]) {
    expect((await request.post(endpoint, {
      data: invalid,
      headers: { Authorization: "Bearer test-only-content-revalidation-secret-0001" },
    })).status()).toBe(422);
  }
});

test("versioned Quran sitemap contains only routes from the published API catalog", async ({ request }) => {
  const indexResponse = await request.get("/sitemaps/quran/sitemap.xml");
  expect(indexResponse.ok()).toBe(true);
  const index = await indexResponse.text();
  expect(index).toContain(
    `${siteUrl}/sitemaps/quran/madani-hafs/1.0.0/sitemap.xml`,
  );
  expect(index).not.toContain("draft");

  const contentResponse = await request.get(
    "/sitemaps/quran/madani-hafs/1.0.0/sitemap.xml",
  );
  expect(contentResponse.ok()).toBe(true);
  const content = await contentResponse.text();
  expect(content).toContain(
    `<loc>${siteUrl}/ru/quran/madani-hafs/surah/1</loc>`,
  );
  expect(content).toContain(
    `<loc>${siteUrl}/ar/quran/madani-hafs/surah/1/ayah/2</loc>`,
  );
  expect(content).not.toContain("draft");

  const staleVersion = await request.get(
    "/sitemaps/quran/madani-hafs/0.9.0/sitemap.xml",
  );
  expect(staleVersion.status()).toBe(404);
  const draftPage = await request.get("/ru/quran/draft/surah/1");
  expect(draftPage.status()).toBe(404);
});

test("versioned audio sitemap contains only the current streamable recitation", async ({ request }) => {
  const recitationId = "00000000-0000-7000-8000-000000000701";
  const indexResponse = await request.get("/sitemaps/audio/sitemap.xml");
  expect(indexResponse.ok()).toBe(true);
  const index = await indexResponse.text();
  expect(index).toContain(
    `${siteUrl}/sitemaps/audio/${recitationId}/1.0.0/sitemap.xml`,
  );

  const contentResponse = await request.get(
    `/sitemaps/audio/${recitationId}/1.0.0/sitemap.xml`,
  );
  expect(contentResponse.ok()).toBe(true);
  const content = await contentResponse.text();
  expect(content).toContain(
    `<loc>${siteUrl}/ru/audio/recitations/${recitationId}</loc>`,
  );
  expect(content).toContain(
    `<loc>${siteUrl}/ar/audio/reciters/00000000-0000-7000-8000-000000000159</loc>`,
  );

  const staleVersion = await request.get(
    `/sitemaps/audio/${recitationId}/0.9.0/sitemap.xml`,
  );
  expect(staleVersion.status()).toBe(404);
});

test("web manifest and generated share assets are available", async ({ request }) => {
  const manifestResponse = await request.get("/manifest.webmanifest");
  expect(manifestResponse.ok()).toBe(true);
  expect(await manifestResponse.json()).toMatchObject({
    name: "IQRO",
    short_name: "IQRO",
    display: "standalone",
    theme_color: "#065f46",
  });

  const iconResponse = await request.get("/icon");
  expect(iconResponse.ok()).toBe(true);
  expect(iconResponse.headers()["content-type"]).toContain("image/png");

  // The IQRO poster: chat apps show it for /download and the home page.
  const shareResponse = await request.get("/share-preview/ru/app?v=2");
  expect(shareResponse.ok()).toBe(true);
  expect(shareResponse.headers()["content-type"]).toBe("image/jpeg");
  expect(shareResponse.headers()["cache-control"]).toContain("max-age=86400");
  expect((await shareResponse.body()).length).toBeLessThan(300_000);
  expect((await request.get("/share-preview/xx/app")).status()).toBe(404);
});

test("the home page and /download show the IQRO poster in chats", async ({ page, request }) => {
  await page.goto("/ru");
  const image = await page.locator('meta[property="og:image"]').getAttribute("content");
  expect(image).toMatch(/\/share-preview\/ru\/app\?v=\d+$/);
  await expect(page.locator('meta[property="og:image:width"]')).toHaveAttribute("content", "1200");
  await expect(page.locator('meta[property="og:image:height"]')).toHaveAttribute("content", "630");

  // WhatsApp and Telegram fetch the link without a phone's user agent: they land on the home page.
  const download = await request.get("/download", {
    headers: { "User-Agent": "WhatsApp/2.24.1 A", "Accept-Language": "ru" },
    maxRedirects: 0,
  });
  expect(download.status()).toBe(302);
  expect(download.headers().location).toBe("/ru#app");
});
