// The app's banner over shared pages: «IQRO в приложении» with a link to the
// store. Android goes to Google Play, an iPhone to the App Store, a computer
// gets both store badges. Closed, it stays away until the browser tab closes:
// the next shared link opened later offers the app again.

export type AppBannerPlatform = "android" | "ios";

/** sessionStorage: set when the banner was closed in this tab. */
export const APP_BANNER_CLOSED_KEY = "iqro_app_banner_closed_v2";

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
