// The tafsir is shown until the reader switches it off. Before this rule the
// reader kept "off" for everyone who had never touched the switch, in the
// browser and in the account alike, so a kept "off" says nothing. The first
// visit under the rule therefore turns the tafsir on once for each language
// (the browser remembers that it did); from then on the kept choice decides.
// Pure functions, tested with node --test.

const TAFSIR_DEFAULT_KEY_PREFIX = "iqro_quran_tafsir_default_v1";

export function tafsirDefaultKey(locale: string): string {
  return `${TAFSIR_DEFAULT_KEY_PREFIX}:${locale}`;
}

/**
 * Where the browser keeps that the reader switched the tafsir on themself.
 * Only then does the Mushaf show its tafsir panel: the tafsir that is on for
 * everyone belongs to the text, and the Mushaf stays as it was.
 */
export const MUSHAF_TAFSIR_KEY = "iqro_quran_mushaf_tafsir_v1";

/**
 * Whether the reader opens with the tafsir shown.
 * `available`: the language has a tafsir to show (Turkish has none).
 * `defaultApplied`: this browser has turned it on once already.
 * `kept`: the choice kept for the reader, if any.
 */
export function resolveTafsirEnabled(input: {
  available: boolean;
  defaultApplied: boolean;
  kept: boolean | null | undefined;
}): boolean {
  if (!input.available) return false;
  if (!input.defaultApplied) return true;
  return input.kept ?? true;
}
