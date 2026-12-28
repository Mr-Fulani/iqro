import type { Metadata } from "next";
import { notFound } from "next/navigation";
import QuranSearchPage from "../../../../components/QuranSearchPage";
import type { Surah } from "../../../../lib/api";
import { isLocale } from "../../../../lib/i18n";
import { getPublishedEditions, getPublishedSurahs } from "../../../../lib/public-content";
import { createPageMetadata } from "../../../../lib/seo";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ locale: string }>;
}): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) notFound();
  return createPageMetadata(locale, {
    titleKey: "quranSearch.title",
    description: { message: "quranSearch.intro" },
    path: "/quran/search",
    index: false,
  });
}

export default async function LocalizedQuranSearchPage({
  params,
}: {
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  if (!isLocale(locale)) notFound();
  let edition = "madani-hafs";
  let surahs: Surah[] = [];
  try {
    const editions = await getPublishedEditions();
    if (editions[0]) edition = editions[0].code;
    surahs = await getPublishedSurahs(edition);
  } catch (error) {
    console.error("The surah list server rendering is temporarily unavailable", error);
  }
  return <QuranSearchPage edition={edition} initialSurahs={surahs} />;
}
