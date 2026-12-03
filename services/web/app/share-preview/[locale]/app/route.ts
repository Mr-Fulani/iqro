import { isLocale } from "@/lib/i18n";
import { cachedPicture, renderAppPoster, sharePreviewResponse } from "@/lib/share-preview";

// The IQRO poster in chats: the «Поделиться IQRO» link (/download leads chat
// apps to the home page) and every page without a picture of its own.
export const revalidate = 86_400;

export function generateStaticParams() {
  return [];
}

export async function GET(_request: Request, { params }: { params: Promise<{ locale: string }> }) {
  const { locale } = await params;
  if (!isLocale(locale)) return new Response("Not found", { status: 404 });
  return sharePreviewResponse(await cachedPicture(`app:${locale}`, () => renderAppPoster(locale)));
}
