"use client";

import { useEffect, useState } from "react";
import { useI18n } from "../lib/i18n-context";
import {
  APP_BANNER_DISMISSED_KEY,
  appBannerDismissed,
  appBannerPlatform,
  appBannerStoreUrl,
  type AppBannerPlatform,
} from "../lib/app-banner";
import { appStoreLink } from "../lib/store-badge";

/**
 * «IQRO в приложении» at the top of a shared ayah or du'a on a phone: a strip
 * in the page's flow, so it covers no text. Computers, and an iPhone before
 * the App Store link is set, get nothing. Closed, it stays away for 14 days.
 */
export function AppBanner() {
  const { locale, t } = useI18n();
  const [banner, setBanner] = useState<{ platform: AppBannerPlatform; href: string } | null>(null);

  // The device is known only in the browser; the server HTML has no banner.
  useEffect(() => {
    const platform = appBannerPlatform(navigator.userAgent, navigator.maxTouchPoints);
    const href = appBannerStoreUrl(platform, {
      playStoreUrl: process.env.NEXT_PUBLIC_ANDROID_PLAY_STORE_URL,
      appStoreUrl: appStoreLink(locale, process.env.NEXT_PUBLIC_IOS_APP_STORE_URL) ?? undefined,
    });
    if (!platform || !href) return;
    let stored: string | null = null;
    try {
      stored = window.localStorage.getItem(APP_BANNER_DISMISSED_KEY);
    } catch {
      // Storage may be blocked: the banner then shows on every visit.
    }
    if (appBannerDismissed(stored, Date.now())) return;
    setBanner({ platform, href });
  }, [locale]);

  if (!banner) return null;

  const close = () => {
    try {
      window.localStorage.setItem(APP_BANNER_DISMISSED_KEY, String(Date.now()));
    } catch {
      // Closed for this visit only.
    }
    setBanner(null);
  };

  return (
    <aside className="app-banner" aria-label={t("appBanner.title")} data-testid="app-banner">
      <button
        type="button"
        className="app-banner-close"
        onClick={close}
        aria-label={t("common.close")}
        data-testid="app-banner-close"
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true">
          <path d="M6 6l12 12M18 6 6 18" />
        </svg>
      </button>
      {/* eslint-disable-next-line @next/next/no-img-element -- a 40 px icon */}
      <img className="app-banner-icon" src="/iqro-app-icon.png" alt="" width={40} height={40} />
      <span className="app-banner-text">
        <strong>{t("appBanner.title")}</strong>
        <span>{t(banner.platform === "android" ? "appBanner.googlePlay" : "appBanner.appStore")}</span>
      </span>
      <a
        className="btn btn-primary btn-sm app-banner-action"
        href={banner.href}
        target="_blank"
        rel="noopener noreferrer"
        data-testid="app-banner-store"
      >
        {t("appBanner.download")}
      </a>
    </aside>
  );
}
