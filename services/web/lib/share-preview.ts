// The link preview of a shared ayah or du'a (og:image, 1200 × 630): the share
// picture's silk and frame (public/share-card/preview-emerald.jpg, made by
// docs/share-card/tools/build_assets.py), the Arabic, the reference between two
// rules, and the IQRO seal with iqro.forum in the lower right corner.
//
// Drawn on the server with sharp: its Pango and HarfBuzz shape the Arabic, so
// the letters join as in the reader. The fonts are the share picture's own.

import { mkdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import sharp, { type OverlayOptions } from "sharp";
import type { Locale } from "./i18n.ts";

export const SHARE_PREVIEW_SIZE = { width: 1200, height: 630 } as const;
/**
 * Raise to make chat apps fetch the pictures again after a change of design
 * or text (2: the first ayah of a surah without the basmala).
 */
export const SHARE_PREVIEW_VERSION = 2;

const INK = "#F2E5CB";
const ARABIC_FAMILY = "Amiri Quran";
const TEXT_FAMILY = "PT Serif";
// The text keeps clear of the frame and of the seal in the lower right corner.
const ARABIC_BOX = { width: 760, height: 250 };
const ARABIC_SIZE = { max: 64, min: 36 };
const REFERENCE = { size: 32, min: 22, width: 640, rule: 90, ruleGap: 18, gap: 22 };
const SEAL = { size: 76, centreX: 1028, top: 392 };
const SIGNATURE_SIZE = 18;
const CENTRE = { x: 600, y: 300 };

const shareCardDirectory = () => path.join(process.cwd(), "public", "share-card");

let fontsReady = false;

// Pango finds fonts through fontconfig. The server image has no fonts and no
// fontconfig setup of its own: point it at the share picture's two fonts.
function prepareFonts() {
  if (fontsReady) return;
  const directory = path.join(tmpdir(), "iqro-share-preview-fonts");
  mkdirSync(path.join(directory, "cache"), { recursive: true });
  const config = path.join(directory, "fonts.conf");
  writeFileSync(
    config,
    `<?xml version="1.0"?>\n<!DOCTYPE fontconfig SYSTEM "fonts.dtd">\n<fontconfig>\n`
      + `  <dir>${escapeMarkup(shareCardDirectory())}</dir>\n`
      + `  <cachedir>${escapeMarkup(path.join(directory, "cache"))}</cachedir>\n</fontconfig>\n`,
  );
  process.env.FONTCONFIG_FILE = config;
  fontsReady = true;
}

export function escapeMarkup(text: string): string {
  return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

const arabicDigits = new Intl.NumberFormat("ar-EG", { useGrouping: false });

/**
 * The ayah's number between ornate brackets, as the site's reader draws it.
 * The app's «۝٢٨٦» is not used: Pango splits the text at the format character
 * ۝, and the font then cannot draw the number inside it.
 */
export function previewAyahEnd(ayah: number): string {
  return `﴿${arabicDigits.format(ayah)}﴾`;
}

/** «Аль-А‘ля · 87:1»; Arabic pages write the numbers in Arabic digits. */
export function previewAyahReference(surahName: string, surah: number, ayah: number, locale: Locale): string {
  const numbers = locale === "ar"
    ? `${arabicDigits.format(surah)}:${arabicDigits.format(ayah)}`
    : `${surah}:${ayah}`;
  return `${surahName} · ${numbers}`;
}

type Rendered = { data: Buffer; width: number; height: number; size: number };

async function renderText(
  text: string,
  { family, size, width, height, alpha = 1 }: {
    family: string;
    size: number;
    width: number;
    height?: number;
    alpha?: number;
  },
): Promise<Rendered> {
  prepareFonts();
  const opacity = alpha < 1 ? ` alpha="${Math.round(alpha * 100)}%"` : "";
  const { data, info } = await sharp({
    text: {
      text: `<span foreground="${INK}"${opacity}>${escapeMarkup(text)}</span>`,
      font: `${family} ${size}`,
      width,
      ...(height ? { height } : { dpi: 72 }),
      align: "centre",
      justify: false,
      // Pango sets the direction from the text: Arabic runs right to left.
      rgba: true,
      wrap: "word",
    },
  }).png().toBuffer({ resolveWithObject: true });
  // With a height, the text is fitted into the box and the dpi tells the size.
  const autofit = (info as { textAutofitDpi?: number }).textAutofitDpi ?? 72;
  return {
    data,
    width: info.width,
    height: info.height,
    size: height ? (size * autofit) / 72 : size,
  };
}

/**
 * The Arabic as large as fits the box, down to the smallest size; a text
 * still too long then ends in an ellipsis after as many words as fit.
 */
export async function fitArabic(arabic: string, end: string): Promise<Rendered & { words: number }> {
  const words = arabic.trim().split(/\s+/).filter(Boolean);
  const full = [...words, end].filter(Boolean).join(" ");
  const options = { family: ARABIC_FAMILY, width: ARABIC_BOX.width };
  const natural = await renderText(full, { ...options, size: ARABIC_SIZE.max });
  if (natural.height <= ARABIC_BOX.height) return { ...natural, words: words.length };
  const fitted = await renderText(full, { ...options, size: ARABIC_SIZE.max, height: ARABIC_BOX.height });
  if (fitted.size >= ARABIC_SIZE.min) return { ...fitted, words: words.length };

  let low = 1;
  let high = words.length - 1;
  let best: Rendered | null = null;
  let bestCount = 1;
  while (low <= high) {
    const count = Math.floor((low + high) / 2);
    const attempt = await renderText(`${words.slice(0, count).join(" ")} …`, { ...options, size: ARABIC_SIZE.min });
    if (attempt.height <= ARABIC_BOX.height) {
      best = attempt;
      bestCount = count;
      low = count + 1;
    } else {
      high = count - 1;
    }
  }
  best ??= await renderText(`${words[0]} …`, { ...options, size: ARABIC_SIZE.min, height: ARABIC_BOX.height });
  return { ...best, words: bestCount };
}

/** One line, smaller if needed; a reference longer still ends in an ellipsis. */
async function fitLine(text: string, family: string): Promise<Rendered> {
  let size = REFERENCE.size;
  let line = text;
  for (;;) {
    const rendered = await renderText(line, { family, size, width: 4_000 });
    if (rendered.width <= REFERENCE.width) return rendered;
    if (size > REFERENCE.min) {
      size = Math.max(REFERENCE.min, Math.floor((size * REFERENCE.width) / rendered.width));
      continue;
    }
    const shorter = line.replace(/\s*…$/, "").split(/\s+/).slice(0, -1).join(" ");
    if (!shorter) return rendered;
    line = `${shorter} …`;
  }
}

// The share picture's shadow: black at half strength, a little down and right.
async function shadowOf(layer: Rendered): Promise<Buffer> {
  const alpha = await sharp(layer.data).extractChannel(3).linear(0.5, 0).blur(2).raw().toBuffer();
  return sharp({ create: { width: layer.width, height: layer.height, channels: 3, background: "#000" } })
    .joinChannel(alpha, { raw: { width: layer.width, height: layer.height, channels: 1 } })
    .png()
    .toBuffer();
}

let background: Promise<Buffer> | null = null;
let seal: Promise<Buffer> | null = null;

function rules(width: number, y: number, referenceWidth: number): Buffer | null {
  const half = referenceWidth / 2 + REFERENCE.ruleGap;
  // The rules stop short of the seal; a reference too wide for them goes without.
  const rule = Math.min(REFERENCE.rule, SEAL.centreX - SEAL.size / 2 - 12 - (width / 2 + half));
  if (rule < 32) return null;
  const line = (from: number, to: number) => {
    const middle = (from + to) / 2;
    return `<path d="M${from} ${y} Q${middle} ${y - 1.6} ${to} ${y} Q${middle} ${y + 1.6} ${from} ${y} Z" fill="${INK}"/>`;
  };
  return Buffer.from(
    `<svg xmlns="http://www.w3.org/2000/svg" width="${SHARE_PREVIEW_SIZE.width}" height="${SHARE_PREVIEW_SIZE.height}">`
      + line(width / 2 - half - rule, width / 2 - half)
      + line(width / 2 + half, width / 2 + half + rule)
      + "</svg>",
  );
}

export type SharePreviewContent = {
  arabic: string;
  /** The ayah's end sign after the last word, or nothing (a du'a). */
  arabicEnd: string;
  reference: string;
};

/** The preview picture as JPEG: chat apps skip large pictures, and this one stays well under 300 KB. */
export async function renderSharePreview({ arabic, arabicEnd, reference }: SharePreviewContent): Promise<Buffer> {
  background ??= sharp(path.join(shareCardDirectory(), "preview-emerald.jpg")).toBuffer();
  seal ??= sharp(path.join(process.cwd(), "public", "iqro-wax-seal-128.webp"))
    .resize(SEAL.size, SEAL.size, { fit: "contain", background: { r: 0, g: 0, b: 0, alpha: 0 } })
    .png()
    .toBuffer();
  const referenceFamily = /\p{Script=Arabic}/u.test(reference) ? ARABIC_FAMILY : TEXT_FAMILY;
  const [text, referenceLine, signature] = await Promise.all([
    fitArabic(arabic, arabicEnd),
    reference.trim() ? fitLine(reference.trim(), referenceFamily) : Promise.resolve(null),
    renderText("iqro.forum", { family: TEXT_FAMILY, size: SIGNATURE_SIZE, width: 300, alpha: 0.75 }),
  ]);

  const referenceHeight = referenceLine ? REFERENCE.gap + referenceLine.height : 0;
  const top = Math.round(CENTRE.y - (text.height + referenceHeight) / 2);
  const layers: OverlayOptions[] = [];
  const place = async (layer: Rendered, left: number, y: number) => {
    layers.push({ input: await shadowOf(layer), left: left + 2, top: y + 3 });
    layers.push({ input: layer.data, left, top: y });
  };
  await place(text, Math.round(CENTRE.x - text.width / 2), top);
  if (referenceLine) {
    const y = top + text.height + REFERENCE.gap;
    const lines = rules(SHARE_PREVIEW_SIZE.width, Math.round(y + referenceLine.height / 2), referenceLine.width);
    if (lines) layers.push({ input: lines });
    await place(referenceLine, Math.round(CENTRE.x - referenceLine.width / 2), y);
  }
  layers.push({ input: await seal, left: SEAL.centreX - SEAL.size / 2, top: SEAL.top });
  await place(signature, Math.round(SEAL.centreX - signature.width / 2), SEAL.top + SEAL.size + 2);

  return sharp(await background)
    .composite(layers)
    .jpeg({ quality: 84, mozjpeg: true })
    .toBuffer();
}

const memory = new Map<string, Promise<Buffer>>();

/** Renders once per key and process; the page cache keeps the response too. */
export function cachedSharePreview(key: string, content: () => Promise<SharePreviewContent>): Promise<Buffer> {
  return cachedPicture(key, () => content().then(renderSharePreview));
}

export function cachedPicture(key: string, render: () => Promise<Buffer>): Promise<Buffer> {
  const known = memory.get(key);
  if (known) {
    memory.delete(key);
    memory.set(key, known);
    return known;
  }
  const picture = render();
  memory.set(key, picture);
  picture.catch(() => memory.delete(key));
  while (memory.size > 64) memory.delete(memory.keys().next().value!);
  return picture;
}

export function sharePreviewResponse(picture: Buffer): Response {
  return new Response(new Uint8Array(picture), {
    headers: {
      "Content-Type": "image/jpeg",
      "Cache-Control": "public, max-age=86400, stale-while-revalidate=604800",
    },
  });
}

/** The IQRO poster's address: the og:image of every page without its own picture. */
export function appPosterPath(locale: Locale): string {
  return `/share-preview/${locale}/app?v=${SHARE_PREVIEW_VERSION}`;
}

/** The preview's address for a page's og:image. */
export function sharePreviewPath(locale: Locale, kind: "quran" | "dua", ...parts: (string | number)[]): string {
  return `/share-preview/${locale}/${kind}/${parts.map((part) => encodeURIComponent(String(part))).join("/")}?v=${SHARE_PREVIEW_VERSION}`;
}

// The app's own preview: the link «Поделиться IQRO» (/download) and every page
// without a picture of its own. Everything stands on the middle line, so the
// square thumbnail some chats cut from the centre still shows the seal.
// The reading trainer comes first: it is what IQRO is about.
const APP_POSTER_TAGLINE: Record<Locale, string> = {
  ru: "Тренажёр чтения Корана: читайте вслух — приложение проверит",
  en: "Quran reading trainer: read aloud and the app checks you",
  ar: "مدرّب تلاوة القرآن: اقرأ بصوتك والتطبيق يتحقق منها",
  tr: "Kur'an okuma eğitmeni: sesli okuyun, uygulama kontrol etsin",
};
const APP_POSTER_MORE: Record<Locale, string> = {
  ru: "А ещё аудио, время намаза, ду’а и курсы",
  en: "Plus audio, prayer times, duas and courses",
  ar: "ومعه التلاوات الصوتية ومواقيت الصلاة والأدعية والدورات",
  tr: "Ayrıca sesli tilavet, namaz vakitleri, dualar ve kurslar",
};
const APP_POSTER_STORES = "Google Play · App Store · iqro.forum";

export type AppPosterVariant = "seal" | "frame";

const APP_POSTER_LAYOUT: Record<AppPosterVariant, {
  seal: number; middle: number; name: number; tagline: number; taglineWidth: number; more: number; gap: number; stores: number;
}> = {
  // The Play Store banner's look: the seal large on plain emerald.
  seal: { seal: 190, middle: 315, name: 76, tagline: 34, taglineWidth: 960, more: 26, gap: 12, stores: 21 },
  // The du'a and ayah previews' silk and frame, so all IQRO links look alike.
  frame: { seal: 136, middle: 312, name: 58, tagline: 28, taglineWidth: 880, more: 23, gap: 9, stores: 18 },
};

function plainEmerald(): Promise<Buffer> {
  const { width, height } = SHARE_PREVIEW_SIZE;
  return sharp(Buffer.from(
    `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}">`
      + `<defs><radialGradient id="g" cx="50%" cy="42%" r="75%">`
      + `<stop offset="0" stop-color="#0f6a50"/><stop offset="1" stop-color="#053428"/></radialGradient></defs>`
      + `<rect width="100%" height="100%" fill="url(#g)"/></svg>`,
  )).png().toBuffer();
}

/** The IQRO poster in the page's language, as JPEG 1200 × 630. */
export async function renderAppPoster(locale: Locale, variant: AppPosterVariant = "frame"): Promise<Buffer> {
  const layout = APP_POSTER_LAYOUT[variant];
  const taglineFamily = locale === "ar" ? ARABIC_FAMILY : TEXT_FAMILY;
  const [backdrop, stamp, name, tagline, more, stores] = await Promise.all([
    variant === "frame"
      ? sharp(path.join(shareCardDirectory(), "preview-emerald.jpg")).toBuffer()
      : plainEmerald(),
    sharp(path.join(process.cwd(), "public", "iqro-wax-seal.png"))
      .resize(layout.seal, layout.seal, { fit: "contain", background: { r: 0, g: 0, b: 0, alpha: 0 } })
      .png()
      .toBuffer(),
    renderText("IQRO", { family: TEXT_FAMILY, size: layout.name, width: 800 }),
    renderText(APP_POSTER_TAGLINE[locale], { family: taglineFamily, size: layout.tagline, width: layout.taglineWidth }),
    renderText(APP_POSTER_MORE[locale], { family: taglineFamily, size: layout.more, width: layout.taglineWidth, alpha: 0.88 }),
    renderText(APP_POSTER_STORES, { family: TEXT_FAMILY, size: layout.stores, width: 900, alpha: 0.75 }),
  ]);
  // The seal, the name, the two lines and the stores, as one block on the middle.
  const blockHeight = layout.seal + layout.gap - 6 + name.height + layout.gap + tagline.height
    + layout.gap * 0.6 + more.height + layout.gap * 1.6 + stores.height;
  const sealTop = Math.round(layout.middle - blockHeight / 2);
  const layers: OverlayOptions[] = [
    { input: stamp, left: Math.round(CENTRE.x - layout.seal / 2), top: sealTop },
  ];
  const place = async (layer: Rendered, y: number) => {
    const left = Math.round(CENTRE.x - layer.width / 2);
    layers.push({ input: await shadowOf(layer), left: left + 2, top: y + 3 });
    layers.push({ input: layer.data, left, top: y });
    return y + layer.height;
  };
  let y = sealTop + layout.seal + layout.gap - 6;
  y = await place(name, y) + layout.gap;
  y = await place(tagline, y) + layout.gap * 0.6;
  y = await place(more, Math.round(y)) + layout.gap * 1.6;
  await place(stores, Math.round(y));
  return sharp(backdrop)
    .composite(layers)
    .jpeg({ quality: 86, mozjpeg: true })
    .toBuffer();
}
