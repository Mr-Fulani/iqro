import type { TajweedFamily, TajweedReference, TajweedRule } from "./api";
import { localizedText, presentRules } from "./tajweed.ts";

/* Tajweed for beginners: plain names, families, duration dots and the names choice. */

/** How rules are named on chips and cards: in plain words or by their terms. */
export type TajweedNames = "simple" | "terms";

/**
 * A rule's name for a chip or a card title: plain words, or the term (with its
 * variant). Plain names missing from the reference fall back to the term.
 */
export function ruleLabel(
  reference: TajweedReference,
  code: string,
  locale: string,
  names: TajweedNames,
  variantCode = "",
): string {
  const rule = reference.rules.find((item) => item.code === code);
  if (!rule) return "";
  const variant = rule.variants.find((item) => item.code === variantCode);
  if (names === "simple") {
    const simple = localizedText((variant ?? rule).simple_name ?? {}, locale);
    if (simple) return simple;
  }
  const name = localizedText(rule.name, locale);
  return variant ? `${name} · ${localizedText(variant.name, locale)}` : name;
}

/**
 * The rules of the given codes as legend sections: family by family, and last
 * the rules without a known family.
 */
export function legendSections(
  reference: TajweedReference,
  codes: readonly string[],
): { family: TajweedFamily | null; rules: TajweedRule[] }[] {
  const rules = presentRules(reference, codes);
  const families = reference.families ?? [];
  const known = new Set(families.map((family) => family.code));
  return [
    ...families.map((family) => ({
      family: family as TajweedFamily | null,
      rules: rules.filter((rule) => rule.family === family.code),
    })),
    { family: null, rules: rules.filter((rule) => !rule.family || !known.has(rule.family)) },
  ].filter((section) => section.rules.length > 0);
}

/** «2», «4–5», «2 · 4 · 6»: the counts of a lengthening next to its dots. */
export function countsLabel(counts: readonly number[]): string {
  return counts.length === 2 && counts[1] === counts[0] + 1 ? `${counts[0]}–${counts[1]}` : counts.join(" · ");
}

/** Six duration dots: filled for the counts always held, half for the counts that may be. */
export function countDots(counts: readonly number[]): ("full" | "half" | "empty")[] {
  const first = counts[0] ?? 0;
  const last = counts.at(-1) ?? 0;
  return Array.from({ length: 6 }, (_, index) => (index < first ? "full" : index < last ? "half" : "empty"));
}

/** The message of «N rules in this word» for the locale's plural form of `count`. */
export function wordRulesKey(locale: string, count: number): "one" | "two" | "few" | "many" | "other" {
  const form = new Intl.PluralRules(locale).select(count);
  return form === "zero" ? "other" : form;
}

const NAMES_KEY = "iqro_tajweed_names_v1";
const NAMES_EVENT = "iqro:tajweed-names";

/** The reader's choice of plain names or terms; plain until they choose. */
export function readTajweedNames(): TajweedNames {
  try {
    return window.localStorage.getItem(NAMES_KEY) === "terms" ? "terms" : "simple";
  } catch {
    return "simple";
  }
}

export function writeTajweedNames(names: TajweedNames): void {
  try {
    window.localStorage.setItem(NAMES_KEY, names);
  } catch {
    // Without storage the choice lasts until the page is left.
  }
  window.dispatchEvent(new CustomEvent(NAMES_EVENT, { detail: names }));
}

/** Calls back when the choice changes, here or in another tab. */
export function subscribeTajweedNames(onChange: () => void): () => void {
  window.addEventListener(NAMES_EVENT, onChange);
  window.addEventListener("storage", onChange);
  return () => {
    window.removeEventListener(NAMES_EVENT, onChange);
    window.removeEventListener("storage", onChange);
  };
}
