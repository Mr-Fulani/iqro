import type { Metadata } from "next";
import { notFound } from "next/navigation";
import MorePage from "../../../components/MorePage";
import { isLocale } from "../../../lib/i18n";
import { getPublishedSocialProfilesOrEmpty } from "../../../lib/public-content";
import { createPageMetadata } from "../../../lib/seo";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ locale: string }>;
}): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) notFound();
  return createPageMetadata(locale, {
    titleKey: "nav.more",
    description: { message: "more.subtitle" },
    path: "/more",
    index: false,
  });
}

// The «Подпишитесь» sheet lists the same profiles as the footer (cached per request).
export default async function Page() {
  return <MorePage socialProfiles={await getPublishedSocialProfilesOrEmpty()} />;
}
