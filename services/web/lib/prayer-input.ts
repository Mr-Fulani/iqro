// Input rules shared by the prayer form and the month engine. They mirror the
// backend serializers: a real date in 1900–2100 and whole-minute adjustments in ±120.

export const PRAYER_ADJUSTMENT_LIMIT = 120;

export function isValidPrayerDate(value: string): boolean {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
  if (!match) return false;
  const [year, month, day] = [Number(match[1]), Number(match[2]), Number(match[3])];
  const date = new Date(Date.UTC(year, month - 1, day));
  return (
    year >= 1900 &&
    year <= 2100 &&
    date.getUTCFullYear() === year &&
    date.getUTCMonth() === month - 1 &&
    date.getUTCDate() === day
  );
}

export function isValidPrayerAdjustment(value: unknown): value is number {
  return (
    typeof value === "number" &&
    Number.isInteger(value) &&
    Math.abs(value) <= PRAYER_ADJUSTMENT_LIMIT
  );
}

// The method used where the catalog names none for the country, as in the app.
// It was everyone's starting method before the country table existed.
export const DEFAULT_PRAYER_METHOD_CODE = "muslim-world-league";

// The catalog's table: the usual method of a country, and the countries of timezones.
export type PrayerRegionalDefaults = {
  fallback: string;
  countries: Record<string, string>;
  // The Asr rule that comes with a method; a method not listed uses the standard one.
  asr_methods?: Record<string, string>;
  timezones: Record<string, string>;
};

// Where the times are calculated for: a city's country when the place came from
// the city search, otherwise its timezone tells the country.
export type PrayerPlace = { countryCode?: string | null; timezone?: string | null };

export function recommendedPrayerMethodCode(
  defaults: PrayerRegionalDefaults | null | undefined,
  place: PrayerPlace | null | undefined,
): string {
  const country =
    place?.countryCode?.toUpperCase() ||
    (place?.timezone ? defaults?.timezones?.[place.timezone] : undefined);
  return (
    (country && defaults?.countries?.[country]) ||
    defaults?.fallback ||
    DEFAULT_PRAYER_METHOD_CODE
  );
}

// The method a visitor who never chose one starts with: the usual one of the place.
export function defaultPrayerMethod<T extends { code: string; available: boolean }>(
  methods: readonly T[],
  defaults?: PrayerRegionalDefaults | null,
  place?: PrayerPlace | null,
): T | undefined {
  const available = methods.filter((method) => method.available);
  const recommended = recommendedPrayerMethodCode(defaults, place);
  return (
    available.find((method) => method.code === recommended) ||
    available.find((method) => method.code === DEFAULT_PRAYER_METHOD_CODE) ||
    available[0] ||
    methods[0]
  );
}

// A visitor from before the country table holds the old starting method, chosen
// or not: they are asked once instead of having their times moved.
export function shouldSuggestPrayerMethod(input: {
  selectedCode: string | undefined;
  recommendedCode: string | undefined;
  followsPlace: boolean;
  dismissedCode?: string | null;
}): boolean {
  return (
    !input.followsPlace &&
    input.selectedCode === DEFAULT_PRAYER_METHOD_CODE &&
    Boolean(input.recommendedCode) &&
    input.recommendedCode !== input.selectedCode &&
    input.dismissedCode !== input.recommendedCode
  );
}

export type PrayerAsrMethod = "standard" | "hanafi";

const DEFAULT_HIGH_LATITUDE_RULE = "middle_of_night";

// The settings a method brings along: its high-latitude rule and the Asr rule of
// its authority. A setting still at the starting value of the method being left
// moves to the starting value of the new one; a setting changed by hand stays.
export function prayerSettingsForMethod<Rule extends string>(
  current: { asrMethod: PrayerAsrMethod; highLatitudeRule: Rule },
  previous: PrayerMethodDefaultsSource | null | undefined,
  next: PrayerMethodDefaultsSource,
  defaults: PrayerRegionalDefaults | null | undefined,
): { asrMethod: PrayerAsrMethod; highLatitudeRule: Rule } {
  const asrOf = (method: PrayerMethodDefaultsSource | null | undefined): PrayerAsrMethod =>
    method && defaults?.asr_methods?.[method.code] === "hanafi" ? "hanafi" : "standard";
  const ruleOf = (method: PrayerMethodDefaultsSource | null | undefined) =>
    method?.high_latitude_rules?.default || DEFAULT_HIGH_LATITUDE_RULE;
  const supported = next.high_latitude_rules?.supported;
  const nextRule = ruleOf(next) as Rule;
  return {
    asrMethod: current.asrMethod === asrOf(previous) ? asrOf(next) : current.asrMethod,
    highLatitudeRule:
      current.highLatitudeRule === ruleOf(previous) ||
      (supported && !supported.includes(current.highLatitudeRule))
        ? nextRule
        : current.highLatitudeRule,
  };
}

type PrayerMethodDefaultsSource = {
  code: string;
  high_latitude_rules?: { default?: string; supported?: string[] };
};
