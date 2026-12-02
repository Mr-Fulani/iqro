import type { Locale } from "./i18n";

// Google's own badge files (play.google.com/intl/en_us/badges), one per site
// language, with the transparent margin trimmed; the clear space the brand
// rules ask for (a quarter of the badge height) is added in CSS.
const BADGE_SIZES: Record<Locale, { width: number; height: number }> = {
  ru: { width: 646, height: 192 },
  en: { width: 564, height: 168 },
  ar: { width: 564, height: 168 },
  tr: { width: 646, height: 192 },
};

// Apple's own black "Download on the App Store" badges (toolbox.marketingtools.apple.com),
// one per site language and unchanged; the clear space is added in CSS as for Google's.
const APP_STORE_BADGE_WIDTHS: Record<Locale, number> = { ru: 120, en: 120, ar: 120, tr: 151 };

export type StoreBadge = { href: string; src: string; width: number; height: number };

/** The badge to show, or null while the store page is not public (no URL set). */
export function googlePlayBadge(locale: Locale, storeUrl: string | undefined): StoreBadge | null {
  const href = storeUrl?.trim();
  if (!href) return null;
  return { href, src: `/images/store/google-play-${locale}.webp`, ...BADGE_SIZES[locale] };
}

// The App Store country each site language links to. A link without a country opens
// the US store on a computer, and IQRO is not sold in the US, so the page is "not found".
// On an iPhone the App Store app still opens the visitor's own country.
const APP_STORE_COUNTRIES: Record<Locale, string> = { ru: "ru", en: "gb", ar: "sa", tr: "tr" };

/** The App Store page in the country of the site language, or null while no URL is set. */
export function appStoreLink(locale: Locale, storeUrl: string | undefined): string | null {
  const url = storeUrl?.trim();
  if (!url) return null;
  const id = appStoreAppId(url);
  return id ? `https://apps.apple.com/${APP_STORE_COUNTRIES[locale]}/app/id${id}` : url;
}

/** The App Store badge, or null until the app is out in the App Store (no URL set). */
export function appStoreBadge(locale: Locale, storeUrl: string | undefined): StoreBadge | null {
  const href = appStoreLink(locale, storeUrl);
  if (!href) return null;
  return { href, src: `/images/store/app-store-${locale}.svg`, width: APP_STORE_BADGE_WIDTHS[locale], height: 40 };
}

/** The app's number from its App Store page (…/id1234567890) for Safari's app banner. */
export function appStoreAppId(storeUrl: string | undefined): string | null {
  return storeUrl?.trim().match(/^https:\/\/apps\.apple\.com\/(?:[^?#]*\/)?id(\d+)(?:[/?#]|$)/)?.[1] ?? null;
}

/** The app's reviews on Google Play (the «Оценить IQRO» row), or null while no URL is set. */
export function googlePlayReviewLink(storeUrl: string | undefined): string | null {
  const href = storeUrl?.trim();
  if (!href) return null;
  try {
    const url = new URL(href);
    url.searchParams.set("showAllReviews", "true");
    return url.toString();
  } catch {
    return href;
  }
}

/** The App Store's "write a review" page in the site language's country, or null while no URL is set. */
export function appStoreReviewLink(locale: Locale, storeUrl: string | undefined): string | null {
  const id = appStoreAppId(storeUrl);
  if (id) return `https://apps.apple.com/${APP_STORE_COUNTRIES[locale]}/app/id${id}?action=write-review`;
  return appStoreLink(locale, storeUrl);
}
