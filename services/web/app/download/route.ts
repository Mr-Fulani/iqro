import type { NextRequest } from "next/server";

import { appDownloadTarget } from "@/lib/app-download";

// The answer depends on the visitor's device, so it is never cached.
export const dynamic = "force-dynamic";

/** The link the app and the site share: it opens the store that fits the receiver's device. */
export function GET(request: NextRequest) {
  const target = appDownloadTarget({
    userAgent: request.headers.get("user-agent"),
    acceptLanguage: request.headers.get("accept-language"),
    localeCookie: request.cookies.get("quran_locale_v1")?.value,
    playStoreUrl: process.env.NEXT_PUBLIC_ANDROID_PLAY_STORE_URL,
    appStoreUrl: process.env.NEXT_PUBLIC_IOS_APP_STORE_URL,
  });
  return new Response(null, {
    status: 302,
    headers: {
      // A site path stays relative: behind the gateway the request origin is internal.
      Location: target,
      "Cache-Control": "private, no-store, max-age=0",
      Vary: "User-Agent, Accept-Language, Cookie",
    },
  });
}
