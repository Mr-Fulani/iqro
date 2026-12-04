export type PrayerLocationPreference = {
  latitude: string;
  longitude: string;
  timezone: string;
  method_config_id?: string;
  asr_method?: "standard" | "hanafi";
  // The country of a place taken from the city search.
  country_code?: string;
  // True while the method is the usual one of the place and follows it.
  method_auto?: boolean;
  // The suggested method the visitor declined; it is not offered again.
  method_hint_dismissed?: string;
  updated_at: string;
};

type PrayerLocationExtras = Partial<
  Pick<
    PrayerLocationPreference,
    "method_config_id" | "asr_method" | "country_code" | "method_auto" | "method_hint_dismissed"
  >
>;

export const DEFAULT_PRAYER_LOCATION = {
  latitude: "21.4225",
  longitude: "39.8262",
  timezone: "Asia/Riyadh",
} as const;

const STORAGE_PREFIX = "quran_prayer_location_v1";

function storageKey(userId?: string | null): string {
  return `${STORAGE_PREFIX}:${userId || "anonymous"}`;
}

function normalizePreference(
  value: Pick<PrayerLocationPreference, "latitude" | "longitude" | "timezone"> &
    PrayerLocationExtras,
): PrayerLocationPreference | null {
  const latitude = Number(value.latitude);
  const longitude = Number(value.longitude);
  const timezone = value.timezone.trim();
  if (
    !Number.isFinite(latitude) ||
    latitude < -90 ||
    latitude > 90 ||
    !Number.isFinite(longitude) ||
    longitude < -180 ||
    longitude > 180 ||
    !timezone ||
    timezone.length > 64
  ) {
    return null;
  }
  return {
    latitude: String(value.latitude).trim(),
    longitude: String(value.longitude).trim(),
    timezone,
    ...(typeof value.method_config_id === "string" && value.method_config_id.trim()
      ? { method_config_id: value.method_config_id.trim() }
      : {}),
    ...(value.asr_method === "standard" || value.asr_method === "hanafi"
      ? { asr_method: value.asr_method }
      : {}),
    ...(typeof value.country_code === "string" && /^[A-Za-z]{2}$/.test(value.country_code)
      ? { country_code: value.country_code.toUpperCase() }
      : {}),
    ...(typeof value.method_auto === "boolean" ? { method_auto: value.method_auto } : {}),
    ...(typeof value.method_hint_dismissed === "string" && value.method_hint_dismissed
      ? { method_hint_dismissed: value.method_hint_dismissed.slice(0, 64) }
      : {}),
    updated_at: new Date().toISOString(),
  };
}

export function loadPrayerLocationPreference(
  userId?: string | null,
): PrayerLocationPreference | null {
  if (typeof window === "undefined") return null;
  try {
    const raw = window.localStorage.getItem(storageKey(userId));
    if (!raw) return null;
    const parsed = JSON.parse(raw) as Partial<PrayerLocationPreference>;
    if (
      typeof parsed.latitude !== "string" ||
      typeof parsed.longitude !== "string" ||
      typeof parsed.timezone !== "string"
    ) {
      return null;
    }
    return normalizePreference({
      latitude: parsed.latitude,
      longitude: parsed.longitude,
      timezone: parsed.timezone,
      method_config_id: parsed.method_config_id,
      asr_method: parsed.asr_method,
      country_code: parsed.country_code,
      method_auto: parsed.method_auto,
      method_hint_dismissed: parsed.method_hint_dismissed,
    });
  } catch {
    return null;
  }
}

export function savePrayerLocationPreference(
  userId: string | null | undefined,
  value: Pick<PrayerLocationPreference, "latitude" | "longitude" | "timezone"> &
    PrayerLocationExtras,
): PrayerLocationPreference | null {
  const existing = loadPrayerLocationPreference(userId);
  const normalized = normalizePreference({
    ...existing,
    ...value,
  });
  if (!normalized || typeof window === "undefined") return normalized;
  try {
    window.localStorage.setItem(storageKey(userId), JSON.stringify(normalized));
  } catch {
    // A blocked or full browser storage must not prevent prayer calculation.
  }
  return normalized;
}

export function clearPrayerLocationPreference(userId?: string | null): void {
  if (typeof window === "undefined") return;
  try {
    window.localStorage.removeItem(storageKey(userId));
  } catch {
    // Ignore unavailable browser storage during sign-out cleanup.
  }
}

export function dateInTimezone(timezoneName: string, value = new Date()): string {
  try {
    const parts = new Intl.DateTimeFormat("en-CA", {
      timeZone: timezoneName,
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).formatToParts(value);
    const dateParts = Object.fromEntries(parts.map((part) => [part.type, part.value]));
    return `${dateParts.year}-${dateParts.month}-${dateParts.day}`;
  } catch {
    return value.toISOString().slice(0, 10);
  }
}
