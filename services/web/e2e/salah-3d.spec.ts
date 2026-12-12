import { expect, type Locator, test, type Page } from "@playwright/test";

// The pose illustrations are stills of the schematic 3D scene, which takes their place once
// it can run (docs/salah/salah-3d.md).

test.beforeEach(async ({ page }) => {
  await page.route("**/api/web-auth/refresh", (route) => route.fulfill({ status: 401 }));
  await page.route(/\.(mp3|m4a)(\?|$)/, (route) => route.fulfill({ status: 404 }));
});

async function openLesson(page: Page, path: string) {
  await page.goto(path);
  await expect(page.getByTestId("salah-player")).toHaveAttribute("aria-busy", "false");
}

/** Notes whether any script the page has fetched so far carries three.js. */
function watchThree(page: Page) {
  const seen = { three: false };
  page.on("response", async (response) => {
    if (response.request().resourceType() !== "script") return;
    const body = await response.text().catch(() => "");
    if (body.includes("THREE.WebGLRenderer")) seen.three = true;
  });
  return seen;
}

const currentStep = (page: Page) => page.locator(".salah-step:not([hidden])");
// The first scene of a run waits for the three.js chunk (compiled on demand by `next dev`).
const SCENE_TIMEOUT = { timeout: 30_000 };
// Any first action on the page starts the scene.
const act = (page: Page) => page.mouse.move(5, 5);
// A turned camera glides back; software WebGL on a busy machine draws slowly.
const SETTLE_TIMEOUT = { timeout: 30_000 };

/** Whether the scene draws anything new between two looks a moment apart. */
async function moving(canvas: Locator) {
  const before = await canvas.screenshot();
  await canvas.page().waitForTimeout(400);
  return !before.equals(await canvas.screenshot());
}

test("the scene replaces the still once the visitor acts and follows the steps", async ({ page }) => {
  const loaded = watchThree(page);
  await openLesson(page, "/ru/salah/fajr");
  const step = currentStep(page);
  await expect(step.locator("figcaption")).toHaveText("Схематичная 3D-иллюстрация");
  await expect(step.locator("img")).toHaveAttribute("alt", "Стоящий мужчина поднимает руки до плеч");
  await expect(page.getByRole("group", { name: "Иллюстрация шага" })).toHaveCount(0);
  await page.waitForLoadState("networkidle");
  // The page loads with the still only.
  expect(loaded.three).toBe(false);
  await expect(page.locator("canvas")).toHaveCount(0);

  await act(page);
  const canvas = step.locator("[data-testid='salah-3d'] canvas");
  await expect(canvas).toBeVisible(SCENE_TIMEOUT);
  expect(loaded.three).toBe(true);
  // The still underneath keeps describing the step.
  await expect(step.locator("img")).toHaveAttribute("alt", "Стоящий мужчина поднимает руки до плеч");
  await expect(canvas).toHaveAttribute("aria-hidden", "true");

  // One canvas moves along with the step.
  await page.getByRole("button", { name: "Далее" }).click();
  await expect(step).toHaveAttribute("data-step", "fajr.r1.fatiha");
  await expect(step.locator("[data-testid='salah-3d'] canvas")).toBeVisible();
  await expect(page.locator("canvas")).toHaveCount(1);
});

test("a step opens in its pose and holds it; only the visitor turns the figure", async ({ page }) => {
  test.slow();
  await openLesson(page, "/ru/salah/fajr#fajr.r2.tashahhud");
  await act(page);
  const step = currentStep(page);
  const canvas = step.locator("[data-testid='salah-3d'] canvas");
  await expect(canvas).toBeVisible(SCENE_TIMEOUT);
  // The tools are the three camera buttons: no play, replay or speed.
  await expect(step.locator(".salah-3d-tools button")).toHaveCount(3, SCENE_TIMEOUT);
  // No movement into the pose: the figure is still from the start.
  await expect.poll(() => moving(canvas), SETTLE_TIMEOUT).toBe(false);
  expect(await moving(canvas)).toBe(false);
  // A camera button turns the figure; it settles again.
  await step.getByRole("button", { name: "Повернуть вправо" }).click();
  expect(await moving(canvas)).toBe(true);
  await expect.poll(() => moving(canvas), SETTLE_TIMEOUT).toBe(false);
  await step.getByRole("button", { name: "Сбросить ракурс" }).click();
  await expect.poll(() => moving(canvas), SETTLE_TIMEOUT).toBe(false);

  // The next step shows its own pose, as still.
  await page.getByRole("button", { name: "Далее" }).click();
  await expect(step).toHaveAttribute("data-step", /^fajr\.r2\./);
  await expect(page.locator("canvas")).toHaveCount(1);
  await expect.poll(() => moving(page.locator("canvas")), SETTLE_TIMEOUT).toBe(false);
});

test("without WebGL the still stays and three.js is never fetched", async ({ page }) => {
  await page.addInitScript(() => {
    const getContext = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function (this: HTMLCanvasElement, type: string, ...rest: unknown[]) {
      if (type.startsWith("webgl")) return null;
      return getContext.call(this, type as "2d", ...(rest as []));
    } as typeof getContext;
  });
  const loaded = watchThree(page);
  await openLesson(page, "/ru/salah/fajr");
  await act(page);
  await page.getByRole("button", { name: "Далее" }).click();
  const step = currentStep(page);
  await expect(step).toHaveAttribute("data-step", "fajr.r1.fatiha");
  await expect(step.locator("img")).toBeVisible();
  await expect(step.locator("figcaption")).toHaveText("Схематичная 3D-иллюстрация");
  await expect(page.locator("canvas")).toHaveCount(0);
  await page.waitForLoadState("networkidle");
  expect(loaded.three).toBe(false);
});

test("a failed scene download leaves the still", async ({ page }) => {
  await openLesson(page, "/ru/salah/fajr");
  await page.waitForLoadState("networkidle");
  await page.route(/\.js(\?|$)/, (route) => route.abort());
  await act(page);
  const step = currentStep(page);
  await expect(step.locator("img")).toBeVisible();
  await expect(step.getByRole("button", { name: "Повернуть вправо" })).toHaveCount(0);
  await expect(page.locator("canvas")).toHaveCount(0);
});

test("reduced motion still shows the scene, and a picture without a scene stays a picture", async ({ page }) => {
  // The scene holds the pose still, so it shows whatever the system setting, as in the app.
  await page.emulateMedia({ reducedMotion: "reduce" });
  await openLesson(page, "/ru/salah/fajr#fajr.r2.tashahhud");
  await act(page);
  const canvas = currentStep(page).locator("[data-testid='salah-3d'] canvas");
  await expect(canvas).toBeVisible(SCENE_TIMEOUT);

  await openLesson(page, "/ru/salah/wudu#wudu.face");
  await act(page);
  await expect(currentStep(page)).toHaveAttribute("data-step", "wudu.face");
  await expect(currentStep(page).locator("img")).toBeVisible();
  await expect(currentStep(page).locator("figcaption")).toHaveCount(0);
  await expect(page.locator("canvas")).toHaveCount(0);
});

test("the Arabic page labels the scene and its tools in Arabic", async ({ page }) => {
  test.slow();
  await openLesson(page, "/ar/salah/fajr");
  const step = currentStep(page);
  await expect(step.locator("figcaption")).toContainText("رسم توضيحي تخطيطي ثلاثي الأبعاد");
  await act(page);
  await expect(step.getByRole("button", { name: "تدوير إلى اليمين" })).toBeVisible(SCENE_TIMEOUT);
  await expect(step.getByRole("button", { name: "إعادة زاوية العرض" })).toBeVisible();
});
