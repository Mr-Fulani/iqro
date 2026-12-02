"use client";

import type { ReactNode } from "react";
import { useI18n } from "../lib/i18n-context";
import { localizedPath } from "../lib/routing";
import { IntentPrefetchLink } from "./IntentPrefetchLink";

const ICONS = {
  profile: <><circle cx="12" cy="8" r="4" /><path d="M4 21v-2a8 8 0 0 1 16 0v2" /></>,
  share: <><path d="M12 15V3m0 0L8 7m4-4 4 4" /><path d="M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7" /></>,
  settings: <><circle cx="12" cy="12" r="3" /><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.9 2.9l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.9-2.9l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.9-2.9l.1.1a1.7 1.7 0 0 0 1.8.3h.1a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.9 2.9l-.1.1a1.7 1.7 0 0 0-.3 1.8v.1a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1Z" /></>,
  privacy: <><path d="M12 3 5 6v5c0 4.5 2.9 8.3 7 10 4.1-1.7 7-5.5 7-10V6Z" /><path d="M12 10v4m0-7v.5" /></>,
  cookies: <><circle cx="12" cy="12" r="9" /><path d="M9 9h.01M15 11h.01M10 15h.01M14.5 15.5h.01" /></>,
  sources: <><path d="M6 3h9l4 4v14H6Z" /><path d="M9 11h7M9 15h7M9 7h3" /></>,
  contact: <><path d="M4 5h16v11H8l-4 4Z" /><path d="M8 9h8M8 12h5" /></>,
  follow: <><path d="M4 11a9 9 0 0 1 9 9" /><path d="M4 4a16 16 0 0 1 16 16" /><circle cx="5" cy="19" r="1" /></>,
  rate: <path d="m12 3 2.8 5.7 6.2.9-4.5 4.4 1.1 6.2L12 17.3 6.4 20.2l1.1-6.2L3 9.6l6.2-.9Z" />,
  notifications: <><path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9" /><path d="M10.3 21a1.9 1.9 0 0 0 3.4 0" /></>,
} as const;

/**
 * One row of a card on the phone's More and Settings screens, like the app's list
 * tile: a link, or with `onClick` a button that opens a sheet on the same screen.
 */
export function MoreRow({
  href,
  onClick,
  icon,
  title,
  subtitle,
  trailing,
  testId,
}: {
  icon: keyof typeof ICONS | ReactNode;
  title: string;
  subtitle?: string;
  trailing?: ReactNode;
  testId?: string;
} & ({ href: string; onClick?: never } | { href?: never; onClick: () => void })) {
  const { locale } = useI18n();
  const content = (
    <>
      <span className="more-row-icon" aria-hidden="true">
        {typeof icon === "string" && icon in ICONS ? (
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
            {ICONS[icon as keyof typeof ICONS]}
          </svg>
        ) : icon}
      </span>
      <span className="more-row-copy">
        <strong>{title}</strong>
        {subtitle && <small>{subtitle}</small>}
      </span>
      {trailing}
      <span className="more-row-chevron" aria-hidden="true">›</span>
    </>
  );
  if (onClick) {
    return (
      <button type="button" className="more-row" onClick={onClick} aria-haspopup="dialog" data-testid={testId}>
        {content}
      </button>
    );
  }
  return (
    <IntentPrefetchLink href={localizedPath(locale, href)} className="more-row" data-testid={testId}>
      {content}
    </IntentPrefetchLink>
  );
}
