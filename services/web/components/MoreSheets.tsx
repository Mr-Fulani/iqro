"use client";

import { type ReactNode, useEffect, useId, useRef } from "react";
import type { SocialProfile } from "../lib/api";
import { useI18n } from "../lib/i18n-context";
import { appStoreReviewLink, googlePlayReviewLink } from "../lib/store-badge";
import { AppStoreBadge } from "./AppStoreBadge";
import { GooglePlayBadge } from "./GooglePlayBadge";
import { SocialLinks } from "./social/SocialLinks";

/**
 * A sheet opened from the More screen: a bottom sheet on a phone, a dialog on a
 * wide screen (the dua source sheet's look). The native modal dialog keeps focus
 * inside and closes on Escape; a tap on the shade closes it too, as in the app.
 */
function MoreSheet({
  title,
  text,
  onClose,
  testId,
  children,
}: {
  title: string;
  text: string;
  onClose: () => void;
  testId: string;
  children: ReactNode;
}) {
  const { t } = useI18n();
  const dialog = useRef<HTMLDialogElement | null>(null);
  const titleId = useId();

  useEffect(() => {
    const element = dialog.current;
    if (element && !element.open) element.showModal();
  }, []);

  return (
    <dialog
      ref={dialog}
      className="dua-sheet more-sheet"
      aria-labelledby={titleId}
      onClose={onClose}
      onClick={(event) => {
        if (event.target === event.currentTarget) dialog.current?.close();
      }}
      data-testid={testId}
    >
      <div className="dua-sheet-head">
        <span className="dua-sheet-handle" aria-hidden="true" />
        <button
          type="button"
          className="dua-sheet-close"
          onClick={() => dialog.current?.close()}
          aria-label={t("common.close")}
        >
          ×
        </button>
      </div>
      <h2 id={titleId} className="more-sheet-title">{title}</h2>
      <p className="more-sheet-text">{text}</p>
      {children}
    </dialog>
  );
}

/** «Мы в соцсетях»: every IQRO profile the admin published. */
export function SocialProfilesSheet({ profiles, onClose }: { profiles: SocialProfile[]; onClose: () => void }) {
  const { t } = useI18n();
  return (
    <MoreSheet title={t("more.socialTitle")} text={t("more.socialText")} onClose={onClose} testId="more-social-sheet">
      {profiles.length > 0 ? (
        <SocialLinks profiles={profiles} ariaLabel={t("more.socialTitle")} className="more-sheet-social" />
      ) : (
        <p className="kpi-desc">{t("more.socialEmpty")}</p>
      )}
    </MoreSheet>
  );
}

/** The stores' review pages, for whichever stores IQRO is out in. */
export function rateLinks(locale: Parameters<typeof appStoreReviewLink>[0]) {
  return {
    googlePlay: googlePlayReviewLink(process.env.NEXT_PUBLIC_ANDROID_PLAY_STORE_URL),
    appStore: appStoreReviewLink(locale, process.env.NEXT_PUBLIC_IOS_APP_STORE_URL),
  };
}

/** «Оценить IQRO»: the store badges, each opening that store's reviews. */
export function RateAppSheet({ onClose }: { onClose: () => void }) {
  const { locale, t } = useI18n();
  const links = rateLinks(locale);
  return (
    <MoreSheet title={t("more.rate")} text={t("more.rateText")} onClose={onClose} testId="more-rate-sheet">
      <div className="more-sheet-stores">
        <GooglePlayBadge href={links.googlePlay} />
        <AppStoreBadge href={links.appStore} />
      </div>
    </MoreSheet>
  );
}
