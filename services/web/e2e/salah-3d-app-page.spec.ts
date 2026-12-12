import { expect, test, type Page } from "@playwright/test";

// The app's offline page (clients/iqro_mobile/assets/salah3d) in Chromium, the engine of
// Android's WebView, with a stand-in for the app's SalahBridge channel.
const appPage = new URL("../../../clients/iqro_mobile/assets/salah3d/index.html", import.meta.url).href;

async function openWithBridge(page: Page) {
  await page.addInitScript(() => {
    const messages: unknown[] = [];
    Object.assign(window, {
      bridgeMessages: messages,
      SalahBridge: { postMessage: (text: string) => messages.push(JSON.parse(text)) },
    });
  });
  await page.goto(appPage);
}

const messages = (page: Page) => page.evaluate(() => (window as unknown as { bridgeMessages: { type: string }[] }).bridgeMessages);

test("the app page boots the scene through the bridge and follows commands", async ({ page }) => {
  await page.setViewportSize({ width: 360, height: 360 });
  await openWithBridge(page);
  // three.min.js and the scene are parsed from disk; give a busy machine some room.
  await expect.poll(async () => (await messages(page)).map((message) => message.type), { timeout: 20_000 }).toEqual(["LOADED"]);

  await page.evaluate(() => (window as unknown as { salah: { show: (step: string, view: string) => void } }).salah.show("ruku", "full"));
  await expect
    .poll(async () => (await messages(page)).find((message) => message.type === "READY"), { timeout: 20_000 })
    .toMatchObject({ version: "0.1.0" });
  await expect(page.locator("canvas#salah")).toHaveAttribute("aria-hidden", "true");

  // Commands from the app never throw, before or after dispose.
  await page.evaluate(() => {
    const salah = (window as unknown as { salah: Record<string, (value?: unknown) => void> }).salah;
    salah.turn(0.5);
    salah.resetCamera();
    salah.show("tashahhud");
    salah.dispose();
    salah.turn(0.5);
    salah.resetCamera();
  });
  expect((await messages(page)).filter((message) => message.type === "ERROR")).toEqual([]);
});

test("without WebGL the app page says so and mounts nothing", async ({ page }) => {
  await page.addInitScript(() => {
    HTMLCanvasElement.prototype.getContext = () => null;
  });
  await openWithBridge(page);
  await expect.poll(() => messages(page), { timeout: 20_000 }).toEqual([{ type: "ERROR", code: "NO_WEBGL" }]);
});

test("the app page opens each step in its pose and holds it; only a turn moves it", async ({ page }) => {
  test.slow();
  await page.setViewportSize({ width: 360, height: 360 });
  await openWithBridge(page);
  await expect.poll(async () => (await messages(page)).map((message) => message.type), { timeout: 20_000 }).toEqual(["LOADED"]);
  type Salah = { show: (step: string, view?: string) => void; turn: (angle: number) => void };
  const canvas = page.locator("canvas#salah");
  const moving = async () => {
    const before = await canvas.screenshot();
    await page.waitForTimeout(400);
    return !before.equals(await canvas.screenshot());
  };

  await page.evaluate(() => (window as unknown as { salah: Salah }).salah.show("takbir", "full"));
  await expect.poll(async () => (await messages(page)).some((message) => message.type === "READY"), { timeout: 20_000 }).toBe(true);
  // The pose is there from the first frame: nothing moves into it.
  expect(await moving()).toBe(false);
  // The next step is its pose at once, as still.
  await page.evaluate(() => (window as unknown as { salah: Salah }).salah.show("ruku"));
  await expect.poll(moving, { timeout: 30_000 }).toBe(false);
  // A turn moves the figure, then it settles.
  await page.evaluate(() => (window as unknown as { salah: Salah }).salah.turn(0.8));
  expect(await moving()).toBe(true);
  await expect.poll(moving, { timeout: 30_000 }).toBe(false);
  const types = (await messages(page)).map((message) => message.type);
  expect(types).not.toContain("ENDED");
  expect(types).not.toContain("ERROR");
});
