// The app's banner over shared pages on phones: «IQRO в приложении» with a
// link to the store. Android goes to Google Play; an iPhone gets the banner
// only once the app is in the App Store. Closed, it stays away for 14 days.

export type AppBannerPlatform = "android" | "ios";

export const APP_BANNER_DISMISSED_KEY = "iqro_app_banner_dismissed_v1";
export const APP_BANNER_QUIET_MS = 14 * 24 * 60 * 60 * 1000;

/** A phone or tablet with an app store, or null (a computer). */
export function appBannerPlatform(userAgent: string, maxTouchPoints = 0): AppBannerPlatform | null {
  if (/Android/i.test(userAgent)) return "android";
  if (/iPhone|iPad|iPod/i.test(userAgent)) return "ios";
  // iPadOS asks for the desktop site and says «Macintosh»; it has a touch screen.
  if (/Macintosh/i.test(userAgent) && maxTouchPoints > 1) return "ios";
  return null;
}

/** The store page for the platform, or null while the app is not there. */
export function appBannerStoreUrl(
  platform: AppBannerPlatform | null,
  { playStoreUrl, appStoreUrl }: { playStoreUrl?: string; appStoreUrl?: string },
): string | null {
  const url = platform === "android" ? playStoreUrl : platform === "ios" ? appStoreUrl : undefined;
  return url?.trim() || null;
}

/** True while a close of the banner, kept as its time, is under 14 days old. */
export function appBannerDismissed(stored: string | null, now: number): boolean {
  const closedAt = Number(stored);
  if (!stored || !Number.isFinite(closedAt)) return false;
  return now >= closedAt && now - closedAt < APP_BANNER_QUIET_MS;
}
