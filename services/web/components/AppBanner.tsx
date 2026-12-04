"use client";

import { useEffect, useState } from "react";
import { useI18n } from "../lib/i18n-context";
import {
  APP_BANNER_CLOSED_KEY,
  appBannerPlatform,
  appBannerStoreUrl,
  type AppBannerPlatform,
} from "../lib/app-banner";
import { appStoreLink, googlePlayBadge } from "../lib/store-badge";
import { AppStoreBadge } from "./AppStoreBadge";
import { GooglePlayBadge } from "./GooglePlayBadge";

type Banner =
  | { platform: AppBannerPlatform; href: string }
  // A computer: both store badges.
  | { platform: null; href: null };

/**
 * «IQRO в приложении» at the top of a shared ayah, du'a or course: a strip in
 * the page's flow, so it covers no text. A phone gets its own store, a
 * computer both store badges. Closed, it stays away for this visit only.
 */
export function AppBanner() {
  const { locale, t } = useI18n();
  const [banner, setBanner] = useState<Banner | null>(null);

  // The device is known only in the browser; the server HTML has no banner.
  useEffect(() => {
    try {
      if (window.sessionStorage.getItem(APP_BANNER_CLOSED_KEY)) return;
    } catch {
      // Storage may be blocked: the banner then shows on every page.
    }
    const platform = appBannerPlatform(navigator.userAgent, navigator.maxTouchPoints);
    if (!platform) {
      // Nothing to offer while no store link is set.
      if (googlePlayBadge(locale, process.env.NEXT_PUBLIC_ANDROID_PLAY_STORE_URL)
        || appStoreLink(locale, process.env.NEXT_PUBLIC_IOS_APP_STORE_URL)) {
        setBanner({ platform: null, href: null });
      }
      return;
    }
    const href = appBannerStoreUrl(platform, {
      playStoreUrl: process.env.NEXT_PUBLIC_ANDROID_PLAY_STORE_URL,
      appStoreUrl: appStoreLink(locale, process.env.NEXT_PUBLIC_IOS_APP_STORE_URL) ?? undefined,
    });
    if (href) setBanner({ platform, href });
  }, [locale]);

  if (!banner) return null;

  const close = () => {
    try {
      window.sessionStorage.setItem(APP_BANNER_CLOSED_KEY, "1");
    } catch {
      // Closed on this page only.
    }
    setBanner(null);
  };

  return (
    <aside
      className={`app-banner${banner.platform ? "" : " app-banner-desktop"}`}
      aria-label={t("appBanner.title")}
      data-testid="app-banner"
    >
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
        <span>
          {t(
            banner.platform === "android"
              ? "appBanner.googlePlay"
              : banner.platform === "ios"
                ? "appBanner.appStore"
                : "appBanner.computer",
          )}
        </span>
      </span>
      {banner.href ? (
        <a
          className="btn btn-primary btn-sm app-banner-action"
          href={banner.href}
          target="_blank"
          rel="noopener noreferrer"
          data-testid="app-banner-store"
        >
          {t("appBanner.download")}
        </a>
      ) : (
        <span className="app-banner-badges">
          {/* Apple asks for its badge first beside other stores' badges. */}
          <AppStoreBadge />
          <GooglePlayBadge />
        </span>
      )}
    </aside>
  );
}
