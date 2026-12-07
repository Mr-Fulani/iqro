import { expect, test, type Page } from "@playwright/test";

// The Quran's search (components/QuranSearchPage.tsx). The mock API finds two
// ayahs of al-Fatiha, one a page, for «الله» and for «милос…»; «сбой» fails.

async function noHorizontalScroll(page: Page) {
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
}

test("the Quran tab leads to the search, which finds ayahs by a translated word", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/ru/surahs");
  await page.getByTestId("surahs-search").click();
  await expect(page).toHaveURL(/\/ru\/quran\/search$/);
  await expect(page.getByRole("heading", { level: 1, name: "Поиск по Корану" })).toBeVisible();
  await expect(page.getByText("Напишите слово по-арабски")).toBeVisible();

  const search = page.getByRole("searchbox", { name: "Поиск по Корану" });
  await search.fill("я");
  await expect(page.getByText("Введите минимум 2 символа для поиска")).toBeVisible();

  await search.fill("милость");
  await expect(page).toHaveURL(/q=/);
  const first = page.getByTestId("quran-search-result-1:1");
  await expect(first).toBeVisible();
  await expect(page.getByText("Найдено аятов: 2")).toBeVisible();
  await expect(first).toContainText("Аль-Фатиха · 1:1");
  await expect(first.locator(".quran-search-translation mark")).toHaveText(["Милостивого", "Милосердного"]);
  await expect(first.locator(".quran-search-arabic")).toHaveAttribute("dir", "rtl");
  await expect(first).toHaveAttribute("href", "/ru/quran?surah=1&ayah=1");

  await page.getByTestId("quran-search-more").click();
  await expect(page.getByTestId("quran-search-result-1:3")).toBeVisible();
  await expect(page.getByTestId("quran-search-more")).toHaveCount(0);
  await noHorizontalScroll(page);

  await search.fill("ничегонет");
  await expect(page.getByText("Ничего не найдено.")).toBeVisible();

  await search.fill("сбой");
  await expect(page.getByText("Поиск работает через интернет.")).toBeVisible();
  await expect(page.getByRole("button", { name: "Повторить" })).toBeVisible();
});

test("a reference and a surah name open the place without a search", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/ru/quran/search");
  const search = page.getByRole("searchbox", { name: "Поиск по Корану" });

  await search.fill("1:5");
  const reference = page.getByTestId("quran-search-reference");
  await expect(reference).toContainText("Аль-Фатиха · Аят 5");
  await expect(reference).toHaveAttribute("href", "/ru/quran?surah=1&ayah=5");
  await expect(page.getByTestId("quran-search-results")).toHaveCount(0);

  await search.fill("1:9");
  await expect(page.getByTestId("quran-search-reference")).toHaveCount(0);

  await search.fill("фатиха");
  await expect(page.getByTestId("quran-search-surah-1")).toHaveAttribute("href", "/ru/quran?surah=1&ayah=1");
});

test("Arabic search marks whole words and fits a 320 px right-to-left screen", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/ar/quran/search?q=" + encodeURIComponent("الله"));

  await expect(page.locator("html")).toHaveAttribute("dir", "rtl");
  const first = page.getByTestId("quran-search-result-1:1");
  await expect(first).toBeVisible();
  await expect(page.getByRole("searchbox")).toHaveValue("الله");
  await expect(first.locator(".quran-search-arabic mark")).toHaveText("ٱللَّهِ");
  await expect(first.locator(".quran-search-translation")).toHaveCount(0);
  await noHorizontalScroll(page);
  const card = await first.boundingBox();
  expect(card && card.x >= 0 && card.x + card.width <= 320).toBe(true);
});

test("the desktop reader links to the search", async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto("/ru/quran");
  await page.getByTestId("quran-search-link").click();
  await expect(page).toHaveURL(/\/ru\/quran\/search$/);
  await expect(page.getByRole("searchbox", { name: "Поиск по Корану" })).toBeFocused();
  await noHorizontalScroll(page);
});
