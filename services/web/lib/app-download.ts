import { SUPPORTED_LOCALES, type Locale } from "./i18n.ts";
import { appStoreLink } from "./store-badge.ts";

export type AppDownloadRequest = {
  userAgent: string | null;
  acceptLanguage: string | null;
  localeCookie: string | undefined;
  playStoreUrl: string | undefined;
  appStoreUrl: string | undefined;
};

function isLocale(value: string | undefined): value is Locale {
  return SUPPORTED_LOCALES.includes(value as Locale);
}

/** The site language the visitor chose before, else the first one their browser asks for. */
export function downloadLocale(localeCookie: string | undefined, acceptLanguage: string | null): Locale {
  if (isLocale(localeCookie)) return localeCookie;
  for (const item of (acceptLanguage ?? "").split(",")) {
    const language = item.trim().split(";")[0]?.toLowerCase().split("-")[0];
    if (isLocale(language)) return language;
  }
  return "ru";
}

/**
 * Where the shared "install IQRO" link sends a visitor: an Android phone to Google Play,
 * an iPhone or iPad to the App Store, anything else (a computer) to the home page's
 * block with both store badges. A store whose URL is not set falls back to that block.
 */
export function appDownloadTarget(request: AppDownloadRequest): string {
  const userAgent = request.userAgent ?? "";
  const locale = downloadLocale(request.localeCookie, request.acceptLanguage);
  const playStoreUrl = request.playStoreUrl?.trim();
  if (/android/i.test(userAgent) && playStoreUrl) return playStoreUrl;
  if (/iphone|ipad|ipod/i.test(userAgent)) {
    const appStoreUrl = appStoreLink(locale, request.appStoreUrl);
    if (appStoreUrl) return appStoreUrl;
  }
  return `/${locale}#app`;
}
