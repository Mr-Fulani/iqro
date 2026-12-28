import type { Metadata } from "next";
import { notFound } from "next/navigation";
import RegisterPage from "../../../components/RegisterPage";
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
    titleKey: "authForm.registerTitle",
    description: { message: "authForm.description" },
    path: "/register",
    index: false,
  });
}

export default RegisterPage;
