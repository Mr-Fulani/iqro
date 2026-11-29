import { duaShareTitle } from "@/lib/dua-share";
import { isLocale } from "@/lib/i18n";
import {
  getPublishedDuaEntryByReference,
  isDuaCollectionSlug,
  PublicContentNotFoundError,
} from "@/lib/public-content";
import { cachedSharePreview, sharePreviewResponse } from "@/lib/share-preview";

// The picture of a shared du'a in chats (og:image of its page).
export const revalidate = 86_400;

export function generateStaticParams() {
  return [];
}

type RouteParams = { locale: string; collection: string; sourceNumber: string };

export async function GET(_request: Request, { params }: { params: Promise<RouteParams> }) {
  const { locale, collection, sourceNumber: numberParam } = await params;
  const sourceNumber = Number(numberParam);
  if (
    !isLocale(locale)
    || !isDuaCollectionSlug(collection)
    || !Number.isSafeInteger(sourceNumber) || sourceNumber < 1 || sourceNumber > 32_767
  ) {
    return new Response("Not found", { status: 404 });
  }
  try {
    const picture = await cachedSharePreview(`dua:${locale}:${collection}:${sourceNumber}`, async () => {
      const entry = await getPublishedDuaEntryByReference(locale, collection, sourceNumber);
      return { arabic: entry.arabic_text, arabicEnd: "", reference: duaShareTitle(entry, locale) };
    });
    return sharePreviewResponse(picture);
  } catch (error) {
    if (error instanceof PublicContentNotFoundError) return new Response("Not found", { status: 404 });
    throw error;
  }
}
