import type { ShareCardGlyph } from "./share-card.ts";

/** What an ayah or a du'a shares besides its title, as the app's ContentShare. */
export type ContentShareText = {
  arabic: string;
  /** The picture's Arabic word by word in the fonts of the selected Mushaf, an ayah's end sign with its last word. */
  arabicUnits?: Promise<ShareCardGlyph[][] | null>;
  /** The end sign of an ayah drawn from `arabic`, «۝٢٨٦»: the picture has it, the message does not. */
  arabicEnd?: string;
  /** The line under the meaning on the picture: «Аль-Бакара · 2:286», or the du'a's source. */
  cardReference?: string;
  translation: string;
};

/**
 * The message of the app (contentShareText): the Arabic, the meaning in
 * quotes and the link. No title or source: a WhatsApp status prints the whole
 * text under the picture, and the picture already names the source.
 */
export function contentShareText(
  { arabic, translation }: ContentShareText,
  readInIqro: string,
  url: string,
): string {
  return [
    arabic.trim(),
    translation.trim() && `«${translation.trim()}»`,
    `${readInIqro}: ${url}`,
  ].filter(Boolean).join("\n\n");
}

/**
 * Sends the message without its picture, for when the share dialog cannot
 * load: Web Share where the browser has it, the clipboard elsewhere.
 */
export async function shareTextOnly(
  title: string,
  text: string,
): Promise<"shared" | "copied" | "cancelled" | "failed"> {
  try {
    if (typeof navigator.share === "function") {
      await navigator.share({ title, text });
      return "shared";
    }
    await navigator.clipboard.writeText(text);
    return "copied";
  } catch (error) {
    return error instanceof DOMException && error.name === "AbortError" ? "cancelled" : "failed";
  }
}
