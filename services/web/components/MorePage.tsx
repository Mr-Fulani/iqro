"use client";

import { useState } from "react";
import { forAudience, isFinished } from "../lib/announcements";
import type { SocialProfile } from "../lib/api";
import { useAuth } from "../lib/auth-context";
import { useI18n } from "../lib/i18n-context";
import { localizedPath } from "../lib/routing";
import { useActiveAnnouncements, useAnnouncementState } from "./announcements/announcement-store";
import { AnnouncementIcon } from "./announcements/AnnouncementParts";
import { DuaThematicIcon } from "./DuaThematicIcon";
import { IntentPrefetchLink } from "./IntentPrefetchLink";
import { MoreRow } from "./MoreRow";
import { RateAppSheet, rateLinks, SocialProfilesSheet } from "./MoreSheets";

// The same tools, order, illustrations and tints as the app's More screen
// (clients/iqro_mobile/lib/features/more/more_screen.dart).
const TOOLS = [
  { href: "/calendar", art: "hijri-calendar", label: "more.hijriCalendar", tone: "sand" },
  { href: "/prayer", art: "prayer", label: "more.prayerTimes", tone: "sand" },
  { href: "/courses", art: "courses", label: "nav.courses", tone: "sand" },
  { href: "/quiz", art: "quiz", label: "nav.quiz", tone: "mint" },
  { href: "/memorization", art: "memorization", label: "nav.memorization", tone: "lavender" },
  { href: "/dua", art: "dua", label: "nav.dua", tone: "mint" },
  { href: "/profile#favorites", art: "favorites", label: "profile.favoritesTitle", tone: "soft" },
  { href: "/notes", art: "notes", label: "notes.title", tone: "soft" },
  { href: "/names", art: "quran", label: "nav.namesOfAllah", tone: "soft" },
] as const;

/** The phone's More tab as a screen, like the app's. */
export default function MorePage({ socialProfiles = [] }: { socialProfiles?: SocialProfile[] }) {
  const { locale, t } = useI18n();
  const [sheet, setSheet] = useState<"social" | "rate" | null>(null);
  const rate = rateLinks(locale);
  const canRate = Boolean(rate.googlePlay || rate.appStore);
  const { session } = useAuth();
  const announcementState = useAnnouncementState();
  const unreadNews = forAudience(useActiveAnnouncements(locale), session?.user.status === "active").some(
    (item) => !isFinished(item, announcementState),
  );
  return (
    <div className="more-page">
      <header className="more-head">
        <h1>{t("nav.more")}</h1>
        <p>{t("more.subtitle")}</p>
      </header>

      <div className="more-card">
        <MoreRow
          href="/news"
          icon={<AnnouncementIcon name="sparkle" size={22} />}
          title={t("news.title")}
          subtitle={t("news.description")}
          trailing={unreadNews ? <span className="more-row-new" role="img" aria-label={t("news.unread")} /> : null}
          testId="more-news"
        />
      </div>

      <div className="more-tools" data-testid="more-tools">
        {TOOLS.map((tool) => (
          <IntentPrefetchLink
            key={tool.href}
            href={localizedPath(locale, tool.href)}
            className={`more-tool more-tool-${tool.tone}`}
          >
            <span className="more-tool-art"><DuaThematicIcon topic={tool.art} /></span>
            <strong>{t(tool.label)}</strong>
            <span className="more-tool-arrow" aria-hidden="true">→</span>
          </IntentPrefetchLink>
        ))}
      </div>

      <h2 className="more-section-title">{t("more.contactSection")}</h2>
      <div className="more-card more-card-accent">
        <MoreRow
          href="/contacts"
          icon="contact"
          title={t("more.contactUs")}
          subtitle={t("more.contactUsHint")}
          testId="more-contact"
        />
      </div>
      <div className="more-card">
        <MoreRow
          onClick={() => setSheet("social")}
          icon="follow"
          title={t("more.follow")}
          subtitle={t("more.followHint")}
          testId="more-follow"
        />
        {canRate && (
          <MoreRow
            onClick={() => setSheet("rate")}
            icon="rate"
            title={t("more.rate")}
            subtitle={t("more.rateHint")}
            testId="more-rate"
          />
        )}
        <MoreRow href="/profile#share-app" icon="share" title={t("more.share")} subtitle={t("more.shareHint")} />
      </div>

      <h2 className="more-section-title">{t("more.appSection")}</h2>
      <div className="more-card">
        <MoreRow
          href="/notifications"
          icon="notifications"
          title={t("more.notifications")}
          subtitle={t("more.notificationsHint")}
          testId="more-notifications"
        />
        <MoreRow
          href="/settings"
          icon="settings"
          title={t("home.settings")}
          subtitle={t("settings.language")}
          testId="more-settings"
        />
        <MoreRow href="/profile" icon="profile" title={t("more.profile")} subtitle={t("more.profileHint")} />
      </div>

      <div className="more-soon">
        <span>
          <strong>{t("more.books")}</strong>
          <small>{t("more.soon")}</small>
        </span>
        <span className="more-soon-chip">{t("more.soon")}</span>
      </div>

      {sheet === "social" && <SocialProfilesSheet profiles={socialProfiles} onClose={() => setSheet(null)} />}
      {sheet === "rate" && <RateAppSheet onClose={() => setSheet(null)} />}
    </div>
  );
}
