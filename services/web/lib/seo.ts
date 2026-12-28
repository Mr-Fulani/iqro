import type { Metadata } from "next";
import {
  type Locale,
  type MessageKey,
  SUPPORTED_LOCALES,
} from "./i18n";
import { translate } from "./translate";
import { localizedAlternates, localizedPath } from "./routing";
import { appStoreAppId } from "./store-badge";
import { appPosterPath, SHARE_PREVIEW_SIZE } from "./share-preview";
import { fitMetaDescription, seoText, type SeoTextKey } from "./seo-descriptions";

export const SITE_NAME = "IQRO";
export const LOCAL_SITE_URL = "http://localhost:3000";
export const PUBLIC_INDEXABLE_PATHS = [
  "/",
  "/quran",
  "/dua",
  "/audio",
  "/prayer",
  "/salah",
  "/tajweed",
  "/courses",
  "/quiz",
  "/names",
  "/legal",
  "/privacy",
  "/terms",
  "/cookies",
  "/data-rights",
  "/providers",
  "/security",
  "/contacts",
  "/sources",
] as const;

const OPEN_GRAPH_LOCALES: Record<Locale, string> = {
  ru: "ru_RU",
  en: "en_US",
  ar: "ar",
  tr: "tr_TR",
};

type PageMetadataOptions = {
  titleKey: MessageKey;
  /** The section's text for search engines, or the page's own subtitle. */
  description: { seo: SeoTextKey } | { message: MessageKey };
  path: string;
  index?: boolean;
};

type ContentMetadataOptions = {
  title: string;
  description: string;
  /** Sentences added after a description too short for search engines. */
  descriptionContext?: readonly string[];
  path: string;
  index?: boolean;
  /** Languages the content exists in, for hreflang; all of them by default. */
  locales?: readonly Locale[];
  /** The picture messengers show with a link; the site card by default. */
  image?: { url: string; width: number; height: number; alt?: string };
};

export function siteUrl(): URL {
  const configuredUrl = process.env.SITE_URL?.trim() || LOCAL_SITE_URL;
  const url = new URL(configuredUrl);

  if (!(["http:", "https:"] as const).includes(url.protocol as "http:" | "https:")) {
    throw new Error("SITE_URL must use http or https");
  }
  if (url.username || url.password || url.search || url.hash || url.pathname !== "/") {
    throw new Error("SITE_URL must be an absolute origin without credentials, path, query, or hash");
  }

  return url;
}

export function absoluteSiteUrl(path = "/"): string {
  return new URL(path, siteUrl()).toString();
}

export function createRootMetadata(locale: Locale): Metadata {
  const title = translate(locale, "meta.title");
  const description = seoText(locale, "home");
  const canonical = localizedPath(locale, "/");
  // Safari's banner on iPhone, once the app is out in the App Store.
  const appStoreId = appStoreAppId(process.env.NEXT_PUBLIC_IOS_APP_STORE_URL);

  return {
    metadataBase: siteUrl(),
    applicationName: SITE_NAME,
    title: {
      default: title,
      template: `%s | ${SITE_NAME}`,
    },
    description,
    alternates: {
      canonical,
      languages: localizedAlternates("/"),
    },
    openGraph: {
      type: "website",
      url: canonical,
      siteName: SITE_NAME,
      title,
      description,
      locale: OPEN_GRAPH_LOCALES[locale],
      alternateLocale: SUPPORTED_LOCALES
        .filter((item) => item !== locale)
        .map((item) => OPEN_GRAPH_LOCALES[item]),
      images: [
        {
          url: appPosterPath(locale),
          ...SHARE_PREVIEW_SIZE,
          alt: SITE_NAME,
        },
      ],
    },
    twitter: {
      card: "summary_large_image",
      title,
      description,
      images: [appPosterPath(locale)],
    },
    other: {
      "p:domain_verify": "e7570247a1ff85e692e4650cf140775b",
    },
    manifest: "/manifest.webmanifest",
    ...(appStoreId ? { itunes: { appId: appStoreId } } : {}),
    formatDetection: {
      email: false,
      address: false,
      telephone: false,
    },
    category: "religion",
  };
}

export function createPageMetadata(
  locale: Locale,
  { titleKey, description, path, index = true }: PageMetadataOptions,
): Metadata {
  return createContentMetadata(locale, {
    title: translate(locale, titleKey),
    description: "seo" in description
      ? seoText(locale, description.seo)
      : translate(locale, description.message),
    path,
    index,
  });
}

export function createContentMetadata(
  locale: Locale,
  {
    title,
    description: ownDescription,
    descriptionContext = [],
    path,
    index = true,
    locales,
    image,
  }: ContentMetadataOptions,
): Metadata {
  const description = fitMetaDescription(ownDescription, [
    ...descriptionContext,
    seoText(locale, "tagline"),
  ]);
  const canonical = localizedPath(locale, path);
  const picture = image
    ? { url: image.url, width: image.width, height: image.height, alt: image.alt ?? title }
    : { url: appPosterPath(locale), ...SHARE_PREVIEW_SIZE, alt: SITE_NAME };

  return {
    title,
    description,
    alternates: {
      canonical,
      languages: localizedAlternates(path, locales),
    },
    robots: index
      ? { index: true, follow: true }
      : {
          index: false,
          follow: false,
          noarchive: true,
          nosnippet: true,
          noimageindex: true,
          googleBot: {
            index: false,
            follow: false,
            noimageindex: true,
          },
        },
    openGraph: index
      ? {
          type: "website",
          url: canonical,
          siteName: SITE_NAME,
          title,
          description,
          locale: OPEN_GRAPH_LOCALES[locale],
          alternateLocale: (locales ?? SUPPORTED_LOCALES)
            .filter((item) => item !== locale)
            .map((item) => OPEN_GRAPH_LOCALES[item]),
          images: [picture],
        }
      : undefined,
    twitter: index
      ? {
          card: "summary_large_image",
          title,
          description,
          images: [picture.url],
        }
      : undefined,
  };
}
