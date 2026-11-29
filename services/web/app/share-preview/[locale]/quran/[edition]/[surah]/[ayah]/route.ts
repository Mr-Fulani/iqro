import { isLocale } from "@/lib/i18n";
import {
  getPublishedAyah,
  getPublishedSurah,
  isEditionCode,
  PublicContentNotFoundError,
} from "@/lib/public-content";
import { surahName } from "@/lib/quran-content";
import { ayahDisplayText } from "@/lib/word-range";
import {
  cachedSharePreview,
  previewAyahEnd,
  previewAyahReference,
  sharePreviewResponse,
} from "@/lib/share-preview";

// The picture of a shared ayah in chats (og:image of its page). Rendered on
// the first request, then kept like the page itself.
export const revalidate = 86_400;

export function generateStaticParams() {
  return [];
}

type RouteParams = { locale: string; edition: string; surah: string; ayah: string };

export async function GET(_request: Request, { params }: { params: Promise<RouteParams> }) {
  const { locale, edition, surah: surahParam, ayah: ayahParam } = await params;
  const surah = Number(surahParam);
  const ayah = Number(ayahParam);
  if (
    !isLocale(locale)
    || !isEditionCode(edition)
    || !Number.isInteger(surah) || surah < 1 || surah > 114
    || !Number.isInteger(ayah) || ayah < 1 || ayah > 286
  ) {
    return new Response("Not found", { status: 404 });
  }
  try {
    const picture = await cachedSharePreview(`ayah:${locale}:${edition}:${surah}:${ayah}`, async () => {
      const [published, verse] = await Promise.all([
        getPublishedSurah(edition, surah),
        getPublishedAyah(edition, surah, ayah),
      ]);
      return {
        arabic: ayahDisplayText(surah, ayah, verse.text_uthmani),
        arabicEnd: previewAyahEnd(ayah),
        reference: previewAyahReference(surahName(published, locale), surah, ayah, locale),
      };
    });
    return sharePreviewResponse(picture);
  } catch (error) {
    if (error instanceof PublicContentNotFoundError) return new Response("Not found", { status: 404 });
    throw error;
  }
}
