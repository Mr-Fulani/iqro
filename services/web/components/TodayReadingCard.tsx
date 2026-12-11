"use client";

import Link from "next/link";
import { FormEvent, useCallback, useEffect, useRef, useState } from "react";
import {
  api,
  ReadingGoalMetric,
  ReadingPlanner,
  ReadingToday,
  Surah,
} from "../lib/api";
import { useAuth } from "../lib/auth-context";
import { useI18n } from "../lib/i18n-context";
import { PALM_HISTORY_DAYS, palmGrowthFor, palmPlanFrom, palmStageImage } from "../lib/palm-growth";
import { localizedPath } from "../lib/routing";
import { readLocalReadingPosition } from "../lib/reading-position-storage";
import { useHydrated } from "../lib/use-hydrated";
import { IntentPrefetchLink } from "./IntentPrefetchLink";
import { PalmGrowthCard } from "./PalmGrowthCard";
import { PlanMark } from "./PlanMark";
import { useOpenReplay } from "../lib/use-open-replay";

const DEFAULT_TARGETS: Record<ReadingGoalMetric, number> = {
  minutes: 5,
  pages: 2,
  ayahs: 5,
};

function browserTimezone(): string {
  try {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
  } catch {
    return "UTC";
  }
}

// Marks the card's own refresh signal so it does not reload itself twice.
const PROGRESS_CHANGED_BY_CARD = "today-reading";

export function todayInTimezone(timezoneName: string): string {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: timezoneName,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(new Date());
  const value = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  return `${value.year}-${value.month}-${value.day}`;
}

const HOME_EDITION = "madani-hafs";

/**
 * `home`: on a phone the home page shows the app's compact card instead —
 * the reading to continue with the day's goal under it (mobile.css swaps
 * the two); `surahs` names the surah without another request when it can.
 */
export function TodayReadingCard({ home = false, surahs }: { home?: boolean; surahs?: Surah[] }) {
  const { session, isLoading: authLoading, loginGuest } = useAuth();
  const { formatNumber, locale, t } = useI18n();
  const [today, setToday] = useState<ReadingToday | null>(null);
  const [palmHistory, setPalmHistory] = useState<ReadingPlanner | null>(null);
  const [loading, setLoading] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [editingGoal, setEditingGoal] = useState(false);
  const [manualOpen, setManualOpen] = useState(false);
  const [metric, setMetric] = useState<ReadingGoalMetric>("minutes");
  const [target, setTarget] = useState(String(DEFAULT_TARGETS.minutes));
  const [manualAmount, setManualAmount] = useState("1");

  const [timezoneName] = useState(() => browserTimezone());
  // Only the latest request for the current account may update the card.
  const todayRequest = useRef(0);
  const palmRequest = useRef(0);

  // A sign-out or another account must not keep the previous reader's data.
  const sessionUserId = session?.user.id ?? null;
  const [dataUserId, setDataUserId] = useState(sessionUserId);
  if (dataUserId !== sessionUserId) {
    setDataUserId(sessionUserId);
    if (dataUserId !== null) {
      setToday(null);
      setPalmHistory(null);
      setError(null);
      setEditingGoal(false);
      setManualOpen(false);
      setMetric("minutes");
      setTarget(String(DEFAULT_TARGETS.minutes));
    }
  }

  const loadPalmHistory = useCallback(async (userId: string) => {
    const request = ++palmRequest.current;
    let planner: ReadingPlanner | null = null;
    try {
      planner = await api.getReadingPlanner(timezoneName, PALM_HISTORY_DAYS);
    } catch {
      // The palm counts the same planner window as the app. Without it the
      // palm stays hidden instead of showing a smaller one.
    }
    if (request === palmRequest.current && api.getSession()?.user.id === userId) {
      setPalmHistory(planner);
    }
  }, [timezoneName]);

  const loadToday = useCallback(async () => {
    const userId = api.getSession()?.user.id;
    if (!userId) return;
    const request = ++todayRequest.current;
    const isLatest = () => request === todayRequest.current;
    const isCurrent = () => isLatest() && api.getSession()?.user.id === userId;
    // The palm's history loads on its own, so a slow planner never holds back
    // today's progress.
    void loadPalmHistory(userId);
    setLoading(true);
    setError(null);
    try {
      const result = await api.getReadingToday(timezoneName);
      if (!isCurrent()) return;
      setToday(result);
      if (result.goal) {
        setMetric(result.goal.metric);
        setTarget(String(Number(result.goal.target_amount)));
      }
    } catch (err) {
      if (isCurrent()) setError(api.normalizeError(err));
    } finally {
      if (isLatest()) setLoading(false);
    }
  }, [loadPalmHistory, timezoneName]);

  useEffect(() => {
    if (!authLoading && session) void loadToday();
  }, [authLoading, loadToday, session]);

  useEffect(() => {
    const refresh = (event: Event) => {
      if ((event as CustomEvent<{ source?: string }>).detail?.source === PROGRESS_CHANGED_BY_CARD) return;
      void loadToday();
    };
    window.addEventListener("quran-reading-progress-changed", refresh);
    return () => window.removeEventListener("quran-reading-progress-changed", refresh);
  }, [loadToday]);

  // Like the app's home-screen widget, a card left open past midnight starts
  // the new day by itself instead of keeping yesterday's progress.
  const shownDate = today?.local_date;
  const shownTimezone = today?.timezone_name;
  useEffect(() => {
    if (!shownDate || !shownTimezone) return;
    const checkDate = () => {
      if (document.visibilityState === "visible" && todayInTimezone(shownTimezone) !== shownDate) {
        void loadToday();
      }
    };
    const timer = window.setInterval(checkDate, 60_000);
    document.addEventListener("visibilitychange", checkDate);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener("visibilitychange", checkDate);
    };
  }, [loadToday, shownDate, shownTimezone]);

  const ensureGuestSession = async (): Promise<boolean> => {
    if (api.getSession()) return true;
    return Boolean(await loginGuest());
  };

  const saveGoal = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const numericTarget = Number(target);
    if (!Number.isFinite(numericTarget) || numericTarget <= 0) return;
    if (
      today?.goal &&
      (today.goal.metric !== metric || Number(today.goal.target_amount) !== numericTarget) &&
      !window.confirm(t("reading.goalReplaceConfirm"))
    ) {
      return;
    }

    setBusy(true);
    setError(null);
    try {
      if (!(await ensureGuestSession())) throw new Error(t("reading.sessionUnavailable"));
      await api.setReadingGoal({
        metric,
        target_amount: numericTarget,
        timezone_name: timezoneName,
        base_revision: today?.goal?.revision || 0,
      });
      setEditingGoal(false);
      await loadToday();
      window.dispatchEvent(
        new CustomEvent("quran-reading-progress-changed", { detail: { source: PROGRESS_CHANGED_BY_CARD } }),
      );
    } catch (err) {
      setError(api.normalizeError(err));
    } finally {
      setBusy(false);
    }
  };

  const addManualReading = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const numericAmount = Number(manualAmount);
    if (!today?.goal || !Number.isFinite(numericAmount) || numericAmount <= 0) return;

    setBusy(true);
    setError(null);
    try {
      await api.createManualReadingSession({
        metric: today.goal.metric,
        amount: numericAmount,
        timezone_name: today.timezone_name,
        local_date: todayInTimezone(today.timezone_name),
      });
      setManualOpen(false);
      setManualAmount("1");
      await loadToday();
      window.dispatchEvent(
        new CustomEvent("quran-reading-progress-changed", { detail: { source: PROGRESS_CHANGED_BY_CARD } }),
      );
    } catch (err) {
      setError(api.normalizeError(err));
    } finally {
      setBusy(false);
    }
  };

  const updateMetric = (nextMetric: ReadingGoalMetric) => {
    setMetric(nextMetric);
    if (!today?.goal || nextMetric !== today.goal.metric) {
      setTarget(String(DEFAULT_TARGETS[nextMetric]));
    }
  };

  // Back on the page after a while, the mark travels the bar again.
  const replay = useOpenReplay();
  const progress = today?.progress;
  const achieved = Number(progress?.achieved_amount || 0);
  const goalTarget = Number(progress?.target_amount || today?.goal?.target_amount || 0);
  const percent = goalTarget > 0 ? Math.min(100, Math.round((achieved / goalTarget) * 100)) : 0;
  const unitKey = `reading.unit.${today?.goal?.metric || metric}` as const;
  const continueHref = today?.continue_reading?.ayah
    ? localizedPath(
        locale,
        `/quran?surah=${today.continue_reading.ayah.surah_number}&ayah=${today.continue_reading.ayah.ayah_number}`,
      )
    : localizedPath(locale, "/quran");
  const showGoalForm = !today?.goal || editingGoal;
  const palm = today && palmHistory ? palmGrowthFor(palmPlanFrom(today, palmHistory)) : null;

  // The compact card: the account's position, else this device's, else the start.
  const hydrated = useHydrated();
  const localPlace = home && hydrated && !today?.continue_reading ? readLocalReadingPosition(HOME_EDITION) : null;
  const place = {
    surah: today?.continue_reading?.ayah?.surah_number ?? localPlace?.surahNumber ?? 1,
    ayah: today?.continue_reading?.ayah?.ayah_number ?? localPlace?.ayahNumber ?? 1,
    page: today?.continue_reading?.page_number ?? localPlace?.pageNumber ?? 1,
  };
  const [allSurahs, setAllSurahs] = useState<Surah[]>([]);
  const placeSurah = [...(surahs ?? []), ...allSurahs].find((surah) => surah.number === place.surah);
  const needsSurahName = home && hydrated && !placeSurah;
  useEffect(() => {
    if (!needsSurahName) return;
    let active = true;
    api.getSurahs(HOME_EDITION).then((result) => {
      if (active) setAllSurahs(result);
    }).catch(() => {});
    return () => {
      active = false;
    };
  }, [needsSurahName]);
  const placeHref = today?.continue_reading?.ayah || !localPlace
    ? continueHref
    : localizedPath(locale, `/quran?surah=${place.surah}&ayah=${place.ayah}`);
  const placeName = placeSurah
    ? locale === "ar" ? placeSurah.name_ar : locale === "ru" ? placeSurah.name_ru : placeSurah.name_en
    : t("common.surah", { surah: formatNumber(place.surah) });
  const amount = (value: number) => formatNumber(value, { maximumFractionDigits: 2 });

  return (
    <>
    {home && (
      <section className="surface home-reading" data-testid="home-reading">
        <div className="home-reading-top">
          {/* eslint-disable-next-line @next/next/no-img-element -- the header's small seal, already cached. */}
          <img src="/iqro-wax-seal-128.webp" alt="" width={36} height={36} />
          <div className="home-reading-copy">
            {/* One block of text: the largest of the phone's first screen, and it is in the HTML. */}
            <span>{t("reading.continue")}</span>
            <br />
            <strong>{placeName}</strong>
            <br />
            <span>{t("common.ayah", { ayah: formatNumber(place.ayah) })} · {t("common.page", { page: formatNumber(place.page) })}</span>
          </div>
          <IntentPrefetchLink href={placeHref} className="btn btn-primary" data-testid="home-reading-read">
            {t("home.read")}
          </IntentPrefetchLink>
        </div>
        <IntentPrefetchLink href={localizedPath(locale, "/planner")} className="home-reading-plan" data-testid="home-plan">
          <span className="home-reading-plan-main">
            <span className="home-reading-plan-head">
              <strong>{t("home.dailyGoal")}</strong>
              <span>
                {today?.goal
                  ? `${amount(achieved)} / ${amount(goalTarget)} ${t(unitKey)}${progress?.is_completed ? ` · ${t("home.completed")}` : ""}`
                  : (authLoading || loading) ? t("common.loading") : t("reading.createGoal")}
              </span>
            </span>
            {today?.goal && (
              <span className="home-reading-plan-rail">
                <span className="today-progress-walk" key={replay}>
                  <PlanMark percent={percent} />
                  <span
                    className="today-progress-track"
                    role="progressbar"
                    aria-valuemin={0}
                    aria-valuemax={100}
                    aria-valuenow={percent}
                    aria-label={t("home.dailyGoal")}
                  >
                    <span style={{ width: `${percent}%` }} />
                  </span>
                </span>
                {palm && (
                  // eslint-disable-next-line @next/next/no-img-element -- the smallest static palm, shown at 34px.
                  <img className="home-reading-palm" src={palmStageImage(palm.stage).src} alt="" width={34} height={34} loading="lazy" />
                )}
              </span>
            )}
          </span>
          <span className="home-reading-chevron" aria-hidden="true">›</span>
        </IntentPrefetchLink>
      </section>
    )}
    <section
      id="reading-goal"
      className={home ? "surface today-reading today-reading-full" : "surface today-reading"}
      data-testid="today-reading"
    >
      <div className="surface-head today-reading-head">
        <div>
          <p className="eyebrow">{t("reading.todayEyebrow")}</p>
          <h2 className="surface-title">{t("reading.todayTitle")}</h2>
          <p className="surface-subtitle">{t("reading.todayDescription")}</p>
        </div>
        {today?.goal && !showGoalForm && (
          <button type="button" className="btn btn-outline-primary btn-sm" onClick={() => setEditingGoal(true)}>
            {t("reading.changeGoal")}
          </button>
        )}
      </div>

      {(authLoading || loading) && !today ? (
        <p className="today-reading-loading" aria-live="polite">{t("common.loading")}</p>
      ) : (
        <div className={palm ? "today-reading-layout has-palm" : "today-reading-layout"}>
          {palm && <PalmGrowthCard growth={palm} />}
          <div className="today-reading-main">
            {error && (
              <div className="alert alert-error" role="alert">
                <span>{error || t("reading.personalUnavailable")}</span>
                <button type="button" className="btn btn-secondary btn-sm" onClick={() => void loadToday()}>
                  {t("common.refresh")}
                </button>
              </div>
            )}

            {showGoalForm ? (
              <form className="today-goal-form" onSubmit={saveGoal}>
                <div className="form-group">
                  <label className="form-label" htmlFor="reading-goal-metric">{t("reading.goalMetric")}</label>
                  <select
                    id="reading-goal-metric"
                    value={metric}
                    onChange={(event) => updateMetric(event.target.value as ReadingGoalMetric)}
                    disabled={busy}
                  >
                    <option value="minutes">{t("reading.metric.minutes")}</option>
                    <option value="pages">{t("reading.metric.pages")}</option>
                    <option value="ayahs">{t("reading.metric.ayahs")}</option>
                  </select>
                </div>
                <div className="form-group">
                  <label className="form-label" htmlFor="reading-goal-target">{t("reading.dailyTarget")}</label>
                  <input
                    id="reading-goal-target"
                    type="number"
                    min={metric === "minutes" ? "0.25" : "1"}
                    max={metric === "minutes" ? "1440" : metric === "pages" ? "604" : "6236"}
                    step={metric === "minutes" ? "0.25" : "1"}
                    value={target}
                    onChange={(event) => setTarget(event.target.value)}
                    required
                    disabled={busy}
                  />
                </div>
                <div className="today-reading-actions">
                  <button type="submit" className="btn btn-primary" disabled={busy}>
                    {busy ? t("common.saving") : today?.goal ? t("reading.saveGoal") : t("reading.createGoal")}
                  </button>
                  {today?.goal && (
                    <button type="button" className="btn btn-secondary" onClick={() => setEditingGoal(false)} disabled={busy}>
                      {t("common.cancel")}
                    </button>
                  )}
                </div>
                {!session && <p className="kpi-desc">{t("reading.guestGoalHint")}</p>}
              </form>
            ) : today?.goal ? (
              <div className="today-reading-body">
                <div className="today-progress-column">
                  <div className="today-progress-copy">
                    <strong>
                      {progress?.is_completed ? t("reading.goalCompleted") : t("reading.goalProgress")}
                    </strong>
                    <span>
                      {formatNumber(achieved, { maximumFractionDigits: 2 })} / {formatNumber(goalTarget, { maximumFractionDigits: 2 })} {t(unitKey)}
                    </span>
                  </div>
                  <div className="today-progress-walk" key={replay}>
                    <PlanMark percent={percent} />
                    <div
                      className="today-progress-track"
                      role="progressbar"
                      aria-valuemin={0}
                      aria-valuemax={100}
                      aria-valuenow={percent}
                      aria-label={t("reading.goalProgress")}
                    >
                      <span style={{ width: `${percent}%` }} />
                    </div>
                  </div>
                  <p className="kpi-desc">
                    {progress?.is_completed
                      ? t("reading.completedCalm")
                      : t("reading.remaining", {
                          amount: formatNumber(Number(progress?.remaining_amount || goalTarget), { maximumFractionDigits: 2 }),
                          unit: t(unitKey),
                        })}
                  </p>
                </div>

                <div className="today-streak" aria-label={t("reading.streak") }>
                  <span aria-hidden="true">🌱</span>
                  <strong>{formatNumber(today.streak.current_count)}</strong>
                  <small>{t("reading.streakDays")}</small>
                </div>

                <div className="today-reading-actions">
                  <Link href={continueHref} className="btn btn-primary">
                    {today.continue_reading ? t("reading.continue") : t("reading.startReading")}
                  </Link>
                  <button type="button" className="btn btn-secondary" onClick={() => setManualOpen((open) => !open)}>
                    {t("reading.addManual")}
                  </button>
                </div>
              </div>
            ) : null}

            {manualOpen && today?.goal && (
              <form className="today-manual-form" onSubmit={addManualReading}>
                <div className="form-group">
                  <label className="form-label" htmlFor="manual-reading-amount">
                    {t("reading.manualAmount", { unit: t(unitKey) })}
                  </label>
                  <input
                    id="manual-reading-amount"
                    type="number"
                    min={today.goal.metric === "minutes" ? "0.25" : "1"}
                    max={today.goal.metric === "minutes" ? "1440" : today.goal.metric === "pages" ? "604" : "6236"}
                    step={today.goal.metric === "minutes" ? "0.25" : "1"}
                    value={manualAmount}
                    onChange={(event) => setManualAmount(event.target.value)}
                    required
                    autoFocus
                    disabled={busy}
                  />
                </div>
                <div className="today-reading-actions">
                  <button type="submit" className="btn btn-primary" disabled={busy}>
                    {busy ? t("common.saving") : t("reading.addToToday")}
                  </button>
                  <button type="button" className="btn btn-secondary" onClick={() => setManualOpen(false)} disabled={busy}>
                    {t("common.cancel")}
                  </button>
                </div>
                <p className="kpi-desc">{t("reading.manualHint")}</p>
              </form>
            )}
          </div>
        </div>
      )}
    </section>
    </>
  );
}
