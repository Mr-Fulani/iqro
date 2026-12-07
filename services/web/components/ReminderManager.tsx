"use client";

import Link from "next/link";
import { FormEvent, Fragment, useEffect, useMemo, useState } from "react";
import {
  api,
  Ayah,
  MemorizationPlan,
  Reminder,
  ReminderOccasion,
  ReminderTimezone,
  Surah,
  WebPushSubscriptionInput,
  WebPushStatus,
} from "../lib/api";
import { useAuth } from "../lib/auth-context";
import { useI18n } from "../lib/i18n-context";
import { MessageKey } from "../lib/i18n";
import {
  loadPrayerLocationPreference,
  savePrayerLocationPreference,
} from "../lib/prayer-location";
import { missingDefaultReminders, reminderDefaultsKey } from "../lib/reminder-defaults";
import { isOccasionEnabled, occasionChanges } from "../lib/reminder-occasions";

const WEEKDAYS = [
  [1, "reminder.weekday.mon"],
  [2, "reminder.weekday.tue"],
  [4, "reminder.weekday.wed"],
  [8, "reminder.weekday.thu"],
  [16, "reminder.weekday.fri"],
  [32, "reminder.weekday.sat"],
  [64, "reminder.weekday.sun"],
] as const;

const PRAYER_LABELS: Record<string, MessageKey> = {
  fajr: "prayer.fajr",
  dhuhr: "prayer.dhuhr",
  asr: "prayer.asr",
  maghrib: "prayer.maghrib",
  isha: "prayer.isha",
};

type PrayerEvent = "fajr" | "dhuhr" | "asr" | "maghrib" | "isha";
type ReminderManagerVariant = "prayer" | "review" | "occasion";

// The Friday occasions in the groups the notifications page shows them in.
const OCCASION_GROUPS: Array<{
  title: MessageKey;
  description: MessageKey;
  items: Array<{ occasion: ReminderOccasion; title: MessageKey; hint: MessageKey }>;
}> = [
  {
    title: "notifications.fridayTitle",
    description: "notifications.fridayDescription",
    items: [
      { occasion: "friday_kahf", title: "notifications.kahfTitle", hint: "notifications.kahfHint" },
      { occasion: "friday_last_hour", title: "notifications.lastHourTitle", hint: "notifications.lastHourHint" },
    ],
  },
  {
    title: "notifications.salawatTitle",
    description: "notifications.salawatDescription",
    items: [{ occasion: "friday_salawat", title: "notifications.salawatSwitch", hint: "notifications.salawatHint" }],
  },
];

// Another ReminderManager on the same page (the notifications page shows several)
// hears when this one connects or disconnects the browser's notifications.
const WEB_PUSH_STATUS_EVENT = "iqro-web-push-status-changed";

function announceWebPushStatus(status: WebPushStatus) {
  window.dispatchEvent(new CustomEvent<WebPushStatus>(WEB_PUSH_STATUS_EVENT, { detail: status }));
}

// The rules changed outside this ReminderManager's own switches: every one reads them again.
const REMINDERS_CHANGED_EVENT = "iqro-reminders-changed";

/**
 * Every notification is on until the reader switches it off: once the browser
 * has agreed to notifications, the account gets the rules it has none for.
 */
async function createDefaultReminders(userId: string | undefined): Promise<void> {
  if (!userId) return;
  const key = reminderDefaultsKey(userId);
  try {
    if (window.localStorage.getItem(key) !== null) return;
  } catch {
    // Without browser storage nothing says they were made: do not make them twice.
    return;
  }
  const missing = missingDefaultReminders((await api.getReminders()).reminders);
  for (const reminder of missing) await api.createReminder(reminder);
  window.localStorage.setItem(key, "1");
  if (missing.length) window.dispatchEvent(new Event(REMINDERS_CHANGED_EVENT));
}

const PRAYER_EVENTS = Object.entries(PRAYER_LABELS) as Array<[PrayerEvent, MessageKey]>;

const REMINDER_TYPE_LABELS: Record<Reminder["reminder_type"], MessageKey> = {
  prayer: "reminder.type.prayer",
  quran_reading: "reminder.type.reading",
  quran_review: "reminder.type.review",
  occasion: "reminder.type.occasion",
};

/**
 * The reminder rules of one kind. `embedded` leaves out the heading for a page
 * that titles the block itself, and the browser-notifications panel unless this
 * is the prayer block (the notifications page shows that panel once, on top).
 */
export function ReminderManager({
  variant,
  embedded = false,
}: {
  variant: ReminderManagerVariant;
  embedded?: boolean;
}) {
  const { session, isLoggedIn } = useAuth();
  const { formatNumber, locale, t } = useI18n();
  const [reminders, setReminders] = useState<Reminder[]>([]);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [editing, setEditing] = useState<Reminder | null>(null);
  const [webPushStatus, setWebPushStatus] = useState<WebPushStatus | null>(null);
  const [webPushSupported, setWebPushSupported] = useState<boolean | null>(null);
  const [webPushConnected, setWebPushConnected] = useState<boolean | null>(null);
  const [webPushSaving, setWebPushSaving] = useState(false);
  const [prayerLocationSaving, setPrayerLocationSaving] = useState(false);
  const [webPushNotice, setWebPushNotice] = useState<{
    kind: "error" | "success";
    message: string;
  } | null>(null);

  const reminderType = "quran_review" as const;
  const [localTime, setLocalTime] = useState("07:30");
  const [weekdaysMask, setWeekdaysMask] = useState(127);
  const [timezoneMode, setTimezoneMode] = useState<ReminderTimezone["mode"]>("device_local");
  const [fixedTimezone, setFixedTimezone] = useState("Europe/Istanbul");
  const [signal, setSignal] = useState<Reminder["signal"]>("sound");
  const [savingPrayerEvent, setSavingPrayerEvent] = useState<PrayerEvent | null>(null);
  const [savingOccasion, setSavingOccasion] = useState<ReminderOccasion | null>(null);

  const [surahs, setSurahs] = useState<Surah[]>([]);
  const [reviewSurah, setReviewSurah] = useState(1);
  const [reviewAyahs, setReviewAyahs] = useState<Ayah[]>([]);
  const [reviewStartId, setReviewStartId] = useState("");
  const [reviewEndId, setReviewEndId] = useState("");
  const [memorizationPlan, setMemorizationPlan] = useState<MemorizationPlan | null>(null);

  const activeReminders = useMemo(
    () =>
      reminders.filter(
        (reminder) =>
          reminder.deleted_at === null && reminder.reminder_type !== "quran_reading",
      ),
    [reminders],
  );
  const prayerReminders = useMemo(
    () => activeReminders.filter((reminder) => reminder.reminder_type === "prayer"),
    [activeReminders],
  );
  const quranReminders = useMemo(
    () => activeReminders.filter((reminder) => reminder.reminder_type === "quran_review"),
    [activeReminders],
  );
  const occasionReminders = useMemo(
    () => activeReminders.filter((reminder) => reminder.reminder_type === "occasion"),
    [activeReminders],
  );
  const enabledReminderCount = useMemo(
    () =>
      (variant === "prayer"
        ? prayerReminders
        : variant === "occasion"
        ? occasionReminders
        : quranReminders
      ).filter((reminder) => reminder.is_enabled).length,
    [occasionReminders, prayerReminders, quranReminders, variant],
  );
  const prayerDeliveryReady = Boolean(
    webPushConnected &&
      webPushStatus?.prayer_profile_configured &&
      webPushStatus.prayer_location_configured,
  );

  useEffect(() => {
    setWebPushSupported(
      "Notification" in window &&
        "serviceWorker" in navigator &&
        "PushManager" in window,
    );
  }, []);

  useEffect(() => {
    if (!isLoggedIn) {
      setReminders([]);
      setWebPushStatus(null);
      setWebPushConnected(null);
      return;
    }
    let active = true;
    setLoading(true);
    api
      .getReminders()
      .then((snapshot) => {
        if (active) setReminders(snapshot.reminders);
      })
      .catch((reason) => {
        if (active) setError(api.normalizeError(reason));
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [isLoggedIn]);

  useEffect(() => {
    if (!isLoggedIn) return;
    const reload = () => {
      api.getReminders().then((snapshot) => setReminders(snapshot.reminders)).catch(() => {});
    };
    window.addEventListener(REMINDERS_CHANGED_EVENT, reload);
    return () => window.removeEventListener(REMINDERS_CHANGED_EVENT, reload);
  }, [isLoggedIn]);

  useEffect(() => {
    if (!isLoggedIn) return;
    let active = true;
    api
      .getWebPushStatus()
      .then((status) => {
        if (active) setWebPushStatus(status);
      })
      .catch((reason) => {
        if (active) {
          setWebPushNotice({ kind: "error", message: api.normalizeError(reason) });
        }
      });
    return () => {
      active = false;
    };
  }, [isLoggedIn]);

  useEffect(() => {
    const update = (event: Event) => setWebPushStatus((event as CustomEvent<WebPushStatus>).detail);
    window.addEventListener(WEB_PUSH_STATUS_EVENT, update);
    return () => window.removeEventListener(WEB_PUSH_STATUS_EVENT, update);
  }, []);

  useEffect(() => {
    if (!webPushStatus?.enabled || !webPushSupported) {
      setWebPushConnected(false);
      return;
    }
    if (Notification.permission !== "granted") {
      setWebPushConnected(false);
      return;
    }
    const timezoneName = browserTimezone();
    let active = true;
    setWebPushConnected(null);
    navigator.serviceWorker
      .getRegistration("/")
      .then((registration) => registration?.pushManager.getSubscription())
      .then((subscription) => {
        if (!active) return undefined;
        setWebPushConnected(Boolean(subscription));
        const prayerLocation = storedPrayerLocation(session?.user.id);
        const needsPrayerLocationSync = Boolean(
          prayerLocation && !webPushStatus.prayer_location_configured,
        );
        if (
          !subscription ||
          (webPushStatus.timezone_name === timezoneName &&
            webPushStatus.locale === locale &&
            !needsPrayerLocationSync)
        ) {
          return undefined;
        }
        return api.enableWebPush(
          serializePushSubscription(
            subscription,
            locale,
            t("reminder.webPushInvalidSubscription"),
            prayerLocation,
          ),
        );
      })
      .then((status) => {
        if (active && status) setWebPushStatus(status);
      })
      .catch((reason) => {
        if (active) {
          setWebPushConnected(false);
          setWebPushNotice({ kind: "error", message: api.normalizeError(reason) });
        }
      });
    return () => {
      active = false;
    };
  }, [locale, session?.user.id, t, webPushStatus, webPushSupported]);

  useEffect(() => {
    if (variant !== "review" || surahs.length > 0) return;
    api.getSurahs("madani-hafs").then(setSurahs).catch((reason) => {
      setError(api.normalizeError(reason));
    });
  }, [surahs.length, variant]);

  useEffect(() => {
    if (variant !== "review" || !isLoggedIn) {
      setMemorizationPlan(null);
      return;
    }
    let active = true;
    api.getMemorizationDashboard(browserTimezone(), 7)
      .then((dashboard) => {
        if (active) setMemorizationPlan(dashboard.plan);
      })
      .catch(() => {
        if (active) setMemorizationPlan(null);
      });
    return () => {
      active = false;
    };
  }, [isLoggedIn, variant]);

  useEffect(() => {
    if (!memorizationPlan || editing) return;
    setReviewSurah(memorizationPlan.start_ayah.surah_number);
    setReviewStartId(memorizationPlan.start_ayah.id);
    setReviewEndId(memorizationPlan.end_ayah.id);
  }, [editing, memorizationPlan]);

  useEffect(() => {
    if (variant !== "review") return;
    let active = true;
    api
      .getAyahs("madani-hafs", reviewSurah)
      .then((ayahs) => {
        if (!active) return;
        setReviewAyahs(ayahs);
        setReviewStartId((current) =>
          ayahs.some((ayah) => ayah.id === current) ? current : ayahs[0]?.id || "",
        );
        setReviewEndId((current) =>
          ayahs.some((ayah) => ayah.id === current) ? current : ayahs.at(-1)?.id || "",
        );
      })
      .catch((reason) => {
        if (active) setError(api.normalizeError(reason));
      });
    return () => {
      active = false;
    };
  }, [reviewSurah, variant]);

  const resetForm = () => {
    setEditing(null);
    setLocalTime("07:30");
    setWeekdaysMask(127);
    setTimezoneMode("device_local");
    setFixedTimezone("Europe/Istanbul");
    setSignal("sound");
    setReviewSurah(1);
    setReviewStartId("");
    setReviewEndId("");
  };

  const beginEdit = (reminder: Reminder) => {
    if (
      !reminder.schedule ||
      reminder.schedule.kind !== "local_time" ||
      reminder.reminder_type !== "quran_review"
    ) return;
    setEditing(reminder);
    setLocalTime(reminder.schedule.local_time.slice(0, 5));
    setWeekdaysMask(reminder.weekdays_mask);
    setTimezoneMode(reminder.timezone.mode);
    if (reminder.timezone.mode === "fixed") setFixedTimezone(reminder.timezone.name);
    setSignal(reminder.signal);
    if (reminder.review_target) {
      setReviewSurah(reminder.review_target.start.surah_number);
      setReviewStartId(reminder.review_target.start.id);
      setReviewEndId(reminder.review_target.end.id);
    }
    setError(null);
    setSuccess(null);
  };

  const useCurrentMemorizationPlan = () => {
    if (!memorizationPlan) return;
    setReviewSurah(memorizationPlan.start_ayah.surah_number);
    setReviewStartId(memorizationPlan.start_ayah.id);
    setReviewEndId(memorizationPlan.end_ayah.id);
  };

  const saveReminder = async (event: FormEvent) => {
    event.preventDefault();
    if (weekdaysMask === 0) {
      setError(t("reminder.chooseWeekday"));
      return;
    }
    if (reminderType === "quran_review" && (!reviewStartId || !reviewEndId)) {
      setError(t("reminder.chooseRange"));
      return;
    }
    setSaving(true);
    setError(null);
    setSuccess(null);
    const schedule = { kind: "local_time", local_time: `${localTime}:00` } as const;
    const timezone: ReminderTimezone =
      timezoneMode === "fixed"
        ? { mode: "fixed", name: fixedTimezone }
        : { mode: "device_local" };
    const reviewTarget =
      reminderType === "quran_review"
        ? { start_ayah_id: reviewStartId, end_ayah_id: reviewEndId }
        : undefined;
    try {
      const saved = editing
        ? await api.updateReminder(editing.id, {
            base_revision: editing.revision,
            reminder_type: reminderType,
            schedule,
            review_target: reviewTarget || null,
            weekdays_mask: weekdaysMask,
            timezone,
            signal,
            is_enabled: editing.is_enabled,
          })
        : await api.createReminder({
            reminder_type: reminderType,
            schedule,
            ...(reviewTarget ? { review_target: reviewTarget } : {}),
            weekdays_mask: weekdaysMask,
            timezone,
            signal,
            is_enabled: true,
          });
      setReminders((previous) => {
        const withoutSaved = previous.filter((item) => item.id !== saved.id);
        return [saved, ...withoutSaved];
      });
      setSuccess(editing ? t("reminder.updated") : t("reminder.created"));
      resetForm();
    } catch (reason) {
      setError(api.normalizeError(reason));
    } finally {
      setSaving(false);
    }
  };

  const toggleReminder = async (reminder: Reminder) => {
    setError(null);
    try {
      const updated = await api.updateReminder(reminder.id, {
        base_revision: reminder.revision,
        is_enabled: !reminder.is_enabled,
      });
      setReminders((previous) =>
        previous.map((item) => (item.id === updated.id ? updated : item)),
      );
    } catch (reason) {
      setError(api.normalizeError(reason));
    }
  };

  const setPrayerReminderEnabled = async (prayerEvent: PrayerEvent, enabled: boolean) => {
    setSavingPrayerEvent(prayerEvent);
    setError(null);
    setSuccess(null);
    try {
      if (enabled && !(await ensurePrayerDeliveryReady())) return;
      const matching = prayerReminders.filter(
        (reminder) =>
          reminder.schedule?.kind === "prayer" &&
          reminder.schedule.prayer_event === prayerEvent,
      );
      if (enabled) {
        const existing = matching[0];
        const updated = existing
          ? await api.updateReminder(existing.id, {
              base_revision: existing.revision,
              schedule: {
                kind: "prayer",
                prayer_event: prayerEvent,
                prayer_offset_minutes: 0,
              },
              weekdays_mask: 127,
              timezone: { mode: "device_local" },
              signal: "sound",
              is_enabled: true,
            })
          : await api.createReminder({
              reminder_type: "prayer",
              schedule: {
                kind: "prayer",
                prayer_event: prayerEvent,
                prayer_offset_minutes: 0,
              },
              weekdays_mask: 127,
              timezone: { mode: "device_local" },
              signal: "sound",
              is_enabled: true,
            });
        setReminders((previous) => replaceReminder(previous, updated));
      } else {
        const enabledRules = matching.filter((reminder) => reminder.is_enabled);
        const updatedRules = await Promise.all(
          enabledRules.map((reminder) =>
            api.updateReminder(reminder.id, {
              base_revision: reminder.revision,
              is_enabled: false,
            }),
          ),
        );
        setReminders((previous) =>
          updatedRules.reduce(replaceReminder, previous),
        );
      }
      setSuccess(
        t(enabled ? "reminder.prayerEnabled" : "reminder.prayerDisabled", {
          prayer: t(PRAYER_LABELS[prayerEvent]),
        }),
      );
    } catch (reason) {
      setError(api.normalizeError(reason));
    } finally {
      setSavingPrayerEvent(null);
    }
  };

  const setOccasionEnabled = async (occasion: ReminderOccasion, enabled: boolean) => {
    setSavingOccasion(occasion);
    setError(null);
    setSuccess(null);
    try {
      // Occasions are timed from the day's prayer times, so they need the same setup.
      if (enabled && !(await ensurePrayerDeliveryReady())) return;
      const saved = await Promise.all(
        occasionChanges(occasionReminders, occasion, enabled).map((change) =>
          change.action === "create"
            ? api.createReminder(change.data)
            : api.updateReminder(change.id, change.data),
        ),
      );
      setReminders((previous) => saved.reduce(replaceReminder, previous));
    } catch (reason) {
      setError(api.normalizeError(reason));
    } finally {
      setSavingOccasion(null);
    }
  };

  const ensurePrayerDeliveryReady = async (forceLocationRefresh = false): Promise<boolean> => {
    if (!webPushConnected) {
      setError(t("reminder.prayerNeedsNotifications"));
      return false;
    }
    if (!webPushStatus?.prayer_profile_configured) {
      setError(t("reminder.prayerNeedsProfile"));
      return false;
    }
    if (webPushStatus.prayer_location_configured && !forceLocationRefresh) return true;
    if (!("geolocation" in navigator)) {
      setError(t("reminder.prayerLocationUnsupported"));
      return false;
    }

    setPrayerLocationSaving(true);
    try {
      const savedLocation = loadPrayerLocationPreference(session?.user.id);
      const position = savedLocation ? null : await currentPosition();
      const latitude = savedLocation?.latitude ?? position?.coords.latitude.toFixed(4);
      const longitude = savedLocation?.longitude ?? position?.coords.longitude.toFixed(4);
      if (!latitude || !longitude) {
        setError(t("reminder.prayerLocationUnsupported"));
        return false;
      }
      if (!savedLocation) {
        savePrayerLocationPreference(session?.user.id, {
          latitude,
          longitude,
          timezone: browserTimezone(),
        });
      }
      const registration = await navigator.serviceWorker.getRegistration("/");
      const subscription = await registration?.pushManager.getSubscription();
      if (!subscription) {
        setError(t("reminder.prayerNeedsNotifications"));
        return false;
      }
      const status = await api.enableWebPush(
        serializePushSubscription(
          subscription,
          locale,
          t("reminder.webPushInvalidSubscription"),
          {
            latitude: Number(latitude),
            longitude: Number(longitude),
          },
        ),
      );
      setWebPushStatus(status);
      setWebPushConnected(true);
      announceWebPushStatus(status);
      setSuccess(t("reminder.prayerLocationSaved"));
      return true;
    } catch (reason) {
      setError(
        isGeolocationError(reason)
          ? t("reminder.prayerLocationDenied")
          : api.normalizeError(reason),
      );
      return false;
    } finally {
      setPrayerLocationSaving(false);
    }
  };

  const removeReminder = async (reminder: Reminder) => {
    setError(null);
    try {
      const deleted = await api.deleteReminder(reminder.id, reminder.revision);
      setReminders((previous) =>
        previous.map((item) => (item.id === deleted.id ? deleted : item)),
      );
      if (editing?.id === reminder.id) resetForm();
      setSuccess(t("reminder.deleted"));
    } catch (reason) {
      setError(api.normalizeError(reason));
    }
  };

  const toggleWeekday = (bit: number) => {
    setWeekdaysMask((current) => (current & bit ? current & ~bit : current | bit));
  };

  const enableWebPush = async () => {
    if (!webPushStatus?.available || !webPushStatus.vapid_public_key) {
      setWebPushNotice({ kind: "error", message: t("reminder.webPushUnavailable") });
      return;
    }
    if (!webPushSupported) {
      setWebPushNotice({ kind: "error", message: t("reminder.webPushUnsupported") });
      return;
    }

    setWebPushSaving(true);
    setWebPushNotice(null);
    let createdSubscription: PushSubscription | null = null;
    try {
      const permission = await Notification.requestPermission();
      if (permission !== "granted") {
        setWebPushNotice({ kind: "error", message: t("reminder.webPushBlocked") });
        return;
      }

      const installingRegistration = await navigator.serviceWorker.register("/push-sw.js", {
        scope: "/",
      });
      const registration = installingRegistration.active
        ? installingRegistration
        : await navigator.serviceWorker.ready;
      let subscription = await registration.pushManager.getSubscription();
      if (!subscription) {
        subscription = await registration.pushManager.subscribe({
          userVisibleOnly: true,
          applicationServerKey: urlBase64ToUint8Array(webPushStatus.vapid_public_key),
        });
        createdSubscription = subscription;
      }
      const status = await api.enableWebPush(
        serializePushSubscription(
          subscription,
          locale,
          t("reminder.webPushInvalidSubscription"),
          storedPrayerLocation(session?.user.id),
        ),
      );
      setWebPushStatus(status);
      setWebPushConnected(true);
      announceWebPushStatus(status);
      setWebPushNotice({ kind: "success", message: t("reminder.webPushEnabled") });
      // The notice above stands whether or not the default rules could be made now.
      await createDefaultReminders(session?.user.id).catch(() => {});
    } catch (reason) {
      if (createdSubscription) await createdSubscription.unsubscribe().catch(() => false);
      setWebPushNotice({
        kind: "error",
        message:
          reason instanceof DOMException && reason.name === "NotAllowedError"
            ? t("reminder.webPushBlocked")
            : api.normalizeError(reason),
      });
    } finally {
      setWebPushSaving(false);
    }
  };

  const disableWebPush = async () => {
    setWebPushSaving(true);
    setWebPushNotice(null);
    try {
      await api.disableWebPush();
      if (webPushStatus) {
        const disabled = { ...webPushStatus, enabled: false, timezone_name: null, locale: null };
        setWebPushStatus(disabled);
        announceWebPushStatus(disabled);
      }
      setWebPushConnected(false);
      const registration = await navigator.serviceWorker.getRegistration("/");
      const subscription = await registration?.pushManager.getSubscription();
      await subscription?.unsubscribe().catch(() => false);
      setWebPushNotice({ kind: "success", message: t("reminder.webPushDisabled") });
    } catch (reason) {
      setWebPushNotice({ kind: "error", message: api.normalizeError(reason) });
    } finally {
      setWebPushSaving(false);
    }
  };

  if (!isLoggedIn) return null;

  const showWebPushPanel = !embedded || variant === "prayer";
  const webPushPanel = (
      <div
        style={{
          padding: 16,
          background: "var(--bg-subtle)",
          borderRadius: "var(--radius-md)",
          marginBottom: 18,
        }}
      >
        <div className="surface-head" style={{ marginBottom: 8 }}>
          <div>
            <h4 className="surface-title">{t("reminder.webPushTitle")}</h4>
            <p className="surface-subtitle">{t("reminder.webPushDescription")}</p>
          </div>
          <span className={`status-chip ${webPushConnected ? "ok" : ""}`}>
            {webPushConnected === null
              ? t("reminder.webPushChecking")
              : webPushConnected
              ? t("reminder.webPushOn")
              : t("reminder.webPushOff")}
          </span>
        </div>
        {webPushNotice && (
          <div
            className={`alert ${
              webPushNotice.kind === "error" ? "alert-error" : "alert-success"
            }`}
            style={{ marginBottom: 10 }}
          >
            {webPushNotice.message}
          </div>
        )}
        {webPushSupported === false ? (
          <p className="kpi-desc">{t("reminder.webPushUnsupported")}</p>
        ) : webPushStatus?.available === false ? (
          <p className="kpi-desc">{t("reminder.webPushUnavailable")}</p>
        ) : webPushConnected ? (
          <div>
            <button
              className="btn btn-secondary btn-sm"
              type="button"
              disabled={webPushSaving}
              onClick={() => void disableWebPush()}
            >
              {t("reminder.webPushDisable")}
            </button>
          </div>
        ) : webPushConnected === null ? (
          <button className="btn btn-secondary btn-sm" type="button" disabled>
            {t("reminder.webPushChecking")}
          </button>
        ) : (
          <button
            className="btn btn-primary btn-sm"
            type="button"
            disabled={webPushSaving || webPushStatus === null}
            onClick={() => void enableWebPush()}
          >
            {webPushSaving ? t("common.saving") : t("reminder.webPushEnable")}
          </button>
        )}
      </div>
  );
  const alerts = (
    <>
      {error && <div className="alert alert-error" style={{ marginBottom: 12 }}>{error}</div>}
      {success && <div className="alert alert-success" style={{ marginBottom: 12 }}>{success}</div>}
    </>
  );

  if (variant === "occasion") {
    return (
      <>
        {OCCASION_GROUPS.map((group, index) => (
          <Fragment key={group.title}>
            <h2 className="more-section-title">{t(group.title)}</h2>
            <div className="surface" data-testid={`occasion-group-${index}`}>
              {index === 0 && alerts}
              {index === 0 && showWebPushPanel && webPushPanel}
              <p className="surface-subtitle" style={{ marginBottom: 8 }}>{t(group.description)}</p>
              <div className="prayer-reminder-list">
                {group.items.map((item) => {
                  const enabled = isOccasionEnabled(occasionReminders, item.occasion);
                  return (
                    <div className="prayer-reminder-row" key={item.occasion}>
                      <div>
                        <strong>{t(item.title)}</strong>
                        <p className="kpi-desc">{t(item.hint)}</p>
                      </div>
                      <button
                        aria-checked={enabled}
                        aria-label={t(item.title)}
                        className={`reminder-switch ${
                          enabled ? (prayerDeliveryReady ? "is-on" : "is-pending") : ""
                        }`}
                        disabled={savingOccasion !== null || loading}
                        onClick={() => void setOccasionEnabled(item.occasion, !enabled)}
                        role="switch"
                        type="button"
                        data-testid={`occasion-${item.occasion}`}
                      >
                        <span aria-hidden="true" />
                        <span className="sr-only">
                          {savingOccasion === item.occasion
                            ? t("common.saving")
                            : t(enabled ? "reminder.disable" : "reminder.enable")}
                        </span>
                      </button>
                    </div>
                  );
                })}
              </div>
            </div>
          </Fragment>
        ))}
      </>
    );
  }

  return (
    <section className="surface" id={variant === "prayer" ? "prayer-reminders" : undefined}>
      {!embedded && (
        <div className="surface-head">
          <div>
            <h3 className="surface-title">
              {t(variant === "prayer" ? "reminder.prayerCenterTitle" : "reminder.title")}
            </h3>
            <p className="surface-subtitle">
              {t(
                variant === "prayer"
                  ? "reminder.prayerCenterDescription"
                  : "reminder.description",
              )}
            </p>
          </div>
          <span className="status-chip">{t("reminder.activeCount", { count: enabledReminderCount })}</span>
        </div>
      )}

      {alerts}

      {showWebPushPanel && webPushPanel}

      {variant === "prayer" && (
      <div className="prayer-reminder-panel">
        <div className="prayer-location-status">
          <p className="kpi-desc">
            {!webPushConnected
              ? t("reminder.prayerNeedsNotifications")
              : !webPushStatus?.prayer_profile_configured
              ? t("reminder.prayerNeedsProfile")
              : webPushStatus.prayer_location_configured
              ? t("reminder.prayerLocationReady")
              : t("reminder.prayerLocationPrompt")}
          </p>
          {webPushConnected && !webPushStatus?.prayer_profile_configured && (
            <Link className="btn btn-secondary btn-sm" href={`/${locale}/prayer`}>
              {t("reminder.openPrayerSettings")}
            </Link>
          )}
          {webPushConnected && webPushStatus?.prayer_profile_configured && (
            <div className="prayer-location-actions">
              <Link className="btn btn-secondary btn-sm" href={`/${locale}/prayer`}>
                {t("reminder.openPrayerSettings")}
              </Link>
              <button
                className="btn btn-secondary btn-sm"
                disabled={prayerLocationSaving || savingPrayerEvent !== null}
                onClick={() => void ensurePrayerDeliveryReady(true)}
                type="button"
              >
                {prayerLocationSaving
                  ? t("common.saving")
                  : webPushStatus.prayer_location_configured
                  ? t("reminder.refreshPrayerLocation")
                  : t("reminder.configurePrayerLocation")}
              </button>
            </div>
          )}
        </div>
        <div className="prayer-reminder-list">
          {PRAYER_EVENTS.map(([prayerEvent, label]) => {
            const enabled = prayerReminders.some(
              (reminder) =>
                reminder.is_enabled &&
                reminder.schedule?.kind === "prayer" &&
                reminder.schedule.prayer_event === prayerEvent,
            );
            const busy = savingPrayerEvent === prayerEvent;
            return (
              <div className="prayer-reminder-row" key={prayerEvent}>
                <div>
                  <strong>{t(label)}</strong>
                  <p className="kpi-desc">
                    {t(
                      enabled
                        ? prayerDeliveryReady
                          ? "reminder.prayerEveryDayOn"
                          : "reminder.prayerSavedWaiting"
                        : "reminder.prayerOff",
                    )}
                  </p>
                </div>
                <button
                  aria-checked={enabled}
                  aria-label={t("reminder.prayerToggleLabel", {
                    prayer: t(label),
                    status: t(enabled ? "reminder.enabled" : "reminder.disabled"),
                  })}
                  className={`reminder-switch ${
                    enabled ? (prayerDeliveryReady ? "is-on" : "is-pending") : ""
                  }`}
                  disabled={savingPrayerEvent !== null}
                  onClick={() => void setPrayerReminderEnabled(prayerEvent, !enabled)}
                  role="switch"
                  type="button"
                >
                  <span aria-hidden="true" />
                  <span className="sr-only">{busy ? t("common.saving") : t(enabled ? "reminder.disable" : "reminder.enable")}</span>
                </button>
              </div>
            );
          })}
        </div>
      </div>
      )}

      {variant === "review" && (
        <>
      <form
        onSubmit={(event) => void saveReminder(event)}
        style={{
          padding: 16,
          background: "var(--bg-subtle)",
          borderRadius: "var(--radius-md)",
          display: "flex",
          flexDirection: "column",
          gap: 12,
          marginBottom: 18,
        }}
      >
        <div>
          <h4 className="surface-title">{t("reminder.quranTitle")}</h4>
          <p className="surface-subtitle">{t("reminder.quranDescription")}</p>
        </div>
        <div className="reminder-memorization-link">
          {memorizationPlan ? (
            <>
              <p className="kpi-desc">
                {t("reminder.currentMemorizationRange", {
                  surah: formatNumber(memorizationPlan.start_ayah.surah_number),
                  start: formatNumber(memorizationPlan.start_ayah.ayah_number),
                  end: formatNumber(memorizationPlan.end_ayah.ayah_number),
                })}
              </p>
              <button className="btn btn-secondary btn-sm" type="button" onClick={useCurrentMemorizationPlan}>
                {t("reminder.useMemorizationPlan")}
              </button>
            </>
          ) : (
            <Link className="btn btn-secondary btn-sm" href={`/${locale}/memorization`}>
              {t("reminder.openMemorization")}
            </Link>
          )}
        </div>
        <div className="form-row">
          <div className="form-group">
            <label className="form-label" htmlFor="reminder-time">{t("reminder.localTime")}</label>
            <input
              id="reminder-time"
              type="time"
              value={localTime}
              onChange={(event) => setLocalTime(event.target.value)}
            />
          </div>

          <div className="form-group">
            <label className="form-label" htmlFor="reminder-signal">{t("reminder.signal")}</label>
            <select
              id="reminder-signal"
              value={signal}
              onChange={(event) => setSignal(event.target.value as Reminder["signal"])}
            >
              <option value="sound">{t("reminder.sound")}</option>
              <option value="vibration">{t("reminder.vibration")}</option>
              <option value="silent">{t("reminder.silent")}</option>
            </select>
          </div>
        </div>

        <div className="form-row">
            <div className="form-group">
              <label className="form-label" htmlFor="review-surah">{t("reminder.surah")}</label>
              <select
                id="review-surah"
                value={reviewSurah}
                onChange={(event) => setReviewSurah(Number(event.target.value))}
              >
                {surahs.map((surah) => (
                  <option key={surah.id} value={surah.number}>
                    {surah.number}. {locale === "ar" ? surah.name_ar : locale === "ru" ? surah.name_ru : surah.name_en}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-group">
              <label className="form-label" htmlFor="review-start">{t("reminder.startAyah")}</label>
              <select
                id="review-start"
                value={reviewStartId}
                onChange={(event) => setReviewStartId(event.target.value)}
              >
                {reviewAyahs.map((ayah) => (
                  <option key={ayah.id} value={ayah.id}>{ayah.number}</option>
                ))}
              </select>
            </div>
            <div className="form-group">
              <label className="form-label" htmlFor="review-end">{t("reminder.endAyah")}</label>
              <select
                id="review-end"
                value={reviewEndId}
                onChange={(event) => setReviewEndId(event.target.value)}
              >
                {reviewAyahs.map((ayah) => (
                  <option key={ayah.id} value={ayah.id}>{ayah.number}</option>
                ))}
              </select>
            </div>
        </div>

        <div className="form-group">
          <label className="form-label" htmlFor="reminder-repeat">{t("reminder.repeat")}</label>
          <select
            id="reminder-repeat"
            value={weekdaysMask === 127 ? "every_day" : "custom"}
            onChange={(event) =>
              setWeekdaysMask(event.target.value === "every_day" ? 127 : 31)
            }
          >
            <option value="every_day">{t("reminder.everyDay")}</option>
            <option value="custom">{t("reminder.selectedDays")}</option>
          </select>
          {weekdaysMask !== 127 && (
            <div className="reminder-weekdays">
              {WEEKDAYS.map(([bit, label]) => (
                <label key={bit}>
                  <input
                    type="checkbox"
                    checked={Boolean(weekdaysMask & bit)}
                    onChange={() => toggleWeekday(bit)}
                  />
                  {t(label)}
                </label>
              ))}
            </div>
          )}
        </div>

        <div className="form-row">
          <div className="form-group">
            <label className="form-label" htmlFor="reminder-timezone-mode">{t("reminder.timezone")}</label>
            <select
              id="reminder-timezone-mode"
              value={timezoneMode}
              onChange={(event) =>
                setTimezoneMode(event.target.value as ReminderTimezone["mode"])
              }
            >
              <option value="device_local">{t("reminder.deviceTimezone")}</option>
              <option value="fixed">{t("reminder.fixed")}</option>
            </select>
          </div>
          {timezoneMode === "fixed" && (
            <div className="form-group">
              <label className="form-label" htmlFor="reminder-fixed-timezone">{t("reminder.ianaTimezone")}</label>
              <input
                id="reminder-fixed-timezone"
                value={fixedTimezone}
                onChange={(event) => setFixedTimezone(event.target.value)}
              />
            </div>
          )}
        </div>

        <div style={{ display: "flex", gap: 8 }}>
          <button className="btn btn-primary btn-sm" disabled={saving}>
            {saving ? t("common.saving") : editing ? t("reminder.saveChanges") : t("reminder.create")}
          </button>
          {editing && (
            <button className="btn btn-secondary btn-sm" type="button" onClick={resetForm}>
              {t("common.cancel")}
            </button>
          )}
        </div>
      </form>

      {loading ? (
        <p className="kpi-desc">{t("reminder.loading")}</p>
      ) : quranReminders.length === 0 ? (
        <p className="kpi-desc">{t("reminder.quranNone")}</p>
      ) : (
        <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
          {quranReminders.map((reminder) => (
            <div className="track-row" key={reminder.id}>
              <div>
                <strong>{t(REMINDER_TYPE_LABELS[reminder.reminder_type])}</strong>
                <p className="kpi-desc">{formatSchedule(reminder, t)}</p>
              </div>
              <div style={{ display: "flex", gap: 8, alignItems: "center", flexWrap: "wrap" }}>
                <span
                  className={`status-chip ${
                    reminderStatus(reminder, webPushStatus, webPushConnected) === "enabled"
                      ? "ok"
                      : ""
                  }`}
                >
                  {t(
                    reminderStatusMessage(reminder, webPushStatus, webPushConnected),
                  )}
                </span>
                <button
                  className="btn btn-secondary btn-sm"
                  type="button"
                  onClick={() => void toggleReminder(reminder)}
                >
                  {reminder.is_enabled ? t("reminder.disable") : t("reminder.enable")}
                </button>
                <button className="btn btn-secondary btn-sm" type="button" onClick={() => beginEdit(reminder)}>
                  {t("common.edit")}
                </button>
                <button className="btn btn-danger btn-sm" type="button" onClick={() => void removeReminder(reminder)}>
                  {t("common.delete")}
                </button>
              </div>
            </div>
          ))}
        </div>
      )}
        </>
      )}
    </section>
  );
}

type Translate = ReturnType<typeof useI18n>["t"];

function replaceReminder(reminders: Reminder[], updated: Reminder): Reminder[] {
  return [updated, ...reminders.filter((reminder) => reminder.id !== updated.id)];
}

function formatSchedule(reminder: Reminder, t: Translate): string {
  if (!reminder.schedule) return t("reminder.removed");
  const schedule =
    reminder.schedule.kind === "prayer"
      ? `${t(PRAYER_LABELS[reminder.schedule.prayer_event])} ${formatOffset(reminder.schedule.prayer_offset_minutes, t)}`
      : reminder.schedule.kind === "local_time"
      ? reminder.schedule.local_time.slice(0, 5)
      : t(REMINDER_TYPE_LABELS.occasion);
  const timezone =
    reminder.timezone.mode === "fixed" ? reminder.timezone.name : t("reminder.deviceTimezone");
  const review = reminder.review_target
    ? ` · ${reminder.review_target.start.surah_number}:${reminder.review_target.start.ayah_number}–${reminder.review_target.end.surah_number}:${reminder.review_target.end.ayah_number}`
    : "";
  return `${schedule}${review} · ${formatWeekdays(reminder.weekdays_mask, t)} · ${timezone}`;
}

function formatWeekdays(weekdaysMask: number, t: Translate): string {
  if (weekdaysMask === 127) return t("reminder.everyDay");
  return WEEKDAYS.filter(([bit]) => Boolean(weekdaysMask & bit))
    .map(([, label]) => t(label))
    .join(", ");
}

type ReminderStatus = "enabled" | "disabled" | "checking" | "not_connected";

function reminderStatus(
  reminder: Reminder,
  webPushStatus: WebPushStatus | null,
  webPushConnected: boolean | null,
): ReminderStatus {
  if (!reminder.is_enabled) return "disabled";
  if (
    reminder.reminder_type !== "quran_reading" &&
    reminder.reminder_type !== "quran_review"
  ) {
    return "enabled";
  }
  if (webPushStatus === null || webPushConnected === null) return "checking";
  if (!webPushStatus.supported_reminder_types.includes(reminder.reminder_type)) {
    return "not_connected";
  }
  return webPushConnected ? "enabled" : "not_connected";
}

function reminderStatusMessage(
  reminder: Reminder,
  webPushStatus: WebPushStatus | null,
  webPushConnected: boolean | null,
): MessageKey {
  const status = reminderStatus(reminder, webPushStatus, webPushConnected);
  if (status === "disabled") return "reminder.disabled";
  if (status === "checking") return "reminder.webPushChecking";
  if (status === "not_connected") return "reminder.notificationsNotConnected";
  return "reminder.enabled";
}

function formatOffset(minutes: number, t: Translate): string {
  if (minutes === 0) return t("reminder.exact");
  return minutes > 0
    ? t("reminder.after", { minutes })
    : t("reminder.before", { minutes: Math.abs(minutes) });
}

function urlBase64ToUint8Array(value: string): Uint8Array<ArrayBuffer> {
  const padding = "=".repeat((4 - (value.length % 4)) % 4);
  const base64 = (value + padding).replace(/-/g, "+").replace(/_/g, "/");
  const decoded = window.atob(base64);
  const bytes = new Uint8Array(new ArrayBuffer(decoded.length));
  for (let index = 0; index < decoded.length; index += 1) {
    bytes[index] = decoded.charCodeAt(index);
  }
  return bytes;
}

function browserTimezone(): string {
  return Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
}

function serializePushSubscription(
  subscription: PushSubscription,
  locale: WebPushSubscriptionInput["locale"],
  invalidMessage: string,
  prayerLocation?: WebPushSubscriptionInput["prayer_location"],
): WebPushSubscriptionInput {
  const serialized = subscription.toJSON();
  if (!serialized.keys?.p256dh || !serialized.keys.auth) {
    throw new Error(invalidMessage);
  }
  return {
    endpoint: subscription.endpoint,
    keys: {
      p256dh: serialized.keys.p256dh,
      auth: serialized.keys.auth,
    },
    expiration_time:
      subscription.expirationTime === null
        ? null
        : new Date(subscription.expirationTime).toISOString(),
    timezone_name: browserTimezone(),
    locale,
    ...(prayerLocation ? { prayer_location: prayerLocation } : {}),
  };
}

function storedPrayerLocation(
  userId?: string | null,
): WebPushSubscriptionInput["prayer_location"] | undefined {
  const saved = loadPrayerLocationPreference(userId);
  if (!saved) return undefined;
  return {
    latitude: Number(saved.latitude),
    longitude: Number(saved.longitude),
  };
}

function currentPosition(): Promise<GeolocationPosition> {
  return new Promise((resolve, reject) => {
    navigator.geolocation.getCurrentPosition(resolve, reject, {
      enableHighAccuracy: false,
      maximumAge: 5 * 60 * 1000,
      timeout: 15_000,
    });
  });
}

function isGeolocationError(reason: unknown): reason is GeolocationPositionError {
  return Boolean(
    reason &&
      typeof reason === "object" &&
      "code" in reason &&
      typeof (reason as { code?: unknown }).code === "number",
  );
}
