import type { Metadata } from "next";
import { notFound } from "next/navigation";
import LoginPage from "../../../components/LoginPage";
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
    titleKey: "authForm.loginTitle",
    description: { message: "authForm.description" },
    path: "/login",
    index: false,
  });
}

export default LoginPage;
