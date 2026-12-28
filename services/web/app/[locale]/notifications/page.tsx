import type { Metadata } from "next";
import { notFound } from "next/navigation";
import NotificationsPage from "../../../components/NotificationsPage";
import { isLocale } from "../../../lib/i18n";
import { createPageMetadata } from "../../../lib/seo";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ locale: string }>;
}): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) notFound();
  return createPageMetadata(locale, {
    titleKey: "notifications.title",
    description: { message: "notifications.subtitle" },
    path: "/notifications",
    index: false,
  });
}

export default NotificationsPage;
