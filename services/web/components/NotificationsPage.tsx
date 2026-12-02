"use client";

import { useCallback, useEffect, useState } from "react";
import { api, PrayerReadingDay } from "../lib/api";
import { useAuth } from "../lib/auth-context";
import { useI18n } from "../lib/i18n-context";
import { localizedPath } from "../lib/routing";
import { IntentPrefetchLink } from "./IntentPrefetchLink";
import { PrayerReadingNotificationRow, savePrayerReadingNotifications } from "./PrayerReadingPlanCard";
import { ReminderManager } from "./ReminderManager";

/** The after-prayer reading switch of the reading plan, or a pointer to the plan. */
function PrayerReadingNotifications() {
  const { session, isLoading } = useAuth();
  const { locale, t } = useI18n();
  const [day, setDay] = useState<PrayerReadingDay | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [timezoneName] = useState(() => Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC");

  const loadDay = useCallback(async () => {
    try {
      setDay(await api.getPrayerReadingDay(timezoneName));
      setError(null);
    } catch (reason) {
      setError(api.normalizeError(reason));
    }
  }, [timezoneName]);

  useEffect(() => {
    if (!isLoading && session) void loadDay();
  }, [isLoading, session, loadDay]);

  const toggle = async () => {
    if (!day?.goal) return;
    setBusy(true);
    try {
      await savePrayerReadingNotifications(day, !day.plan?.notifications_enabled);
      await loadDay();
    } catch (reason) {
      setError(api.normalizeError(reason));
    } finally {
      setBusy(false);
    }
  };

  if (!session) return null;
  return (
    <div className="surface" data-testid="notifications-reading">
      {error && <div className="alert alert-error" role="alert">{error}</div>}
      {day?.goal ? (
        <PrayerReadingNotificationRow day={day} busy={busy} onToggle={() => void toggle()} />
      ) : day ? (
        <div className="notifications-hint">
          <p className="kpi-desc">{t("notifications.readingNoPlan")}</p>
          <IntentPrefetchLink className="btn btn-secondary btn-sm" href={localizedPath(locale, "/planner")}>
            {t("notifications.openPlanner")}
          </IntentPrefetchLink>
        </div>
      ) : (
        !error && <p className="kpi-desc">{t("common.loading")}</p>
      )}
    </div>
  );
}

/**
 * Everything IQRO reminds of in one place, like the app's notifications screen:
 * prayer times, reading after prayer, Friday, salawat and review.
 */
export default function NotificationsPage() {
  const { t } = useI18n();
  return (
    <div className="more-page notifications-page" data-testid="notifications-page">
      <header className="more-head">
        <h1>{t("notifications.title")}</h1>
        <p>{t("notifications.subtitle")}</p>
      </header>

      <h2 className="more-section-title">{t("notifications.prayerTitle")}</h2>
      <ReminderManager variant="prayer" embedded />

      <h2 className="more-section-title">{t("notifications.readingTitle")}</h2>
      <PrayerReadingNotifications />

      <ReminderManager variant="occasion" embedded />

      <h2 className="more-section-title">{t("notifications.reviewTitle")}</h2>
      <ReminderManager variant="review" embedded />
    </div>
  );
}
