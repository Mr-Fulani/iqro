// Every notification is on until the reader switches it off. A browser has to
// agree to notifications first; once it has, the account gets the rule of each
// prayer and each Friday occasion that it has none for. A rule that exists
// (on, off or deleted) is the reader's own choice and is left as it is.
// The app does the same (`missingDefaultReminders` in reminder_models.dart).
// Pure functions, tested with node --test.

import type { Reminder, ReminderSchedule, ReminderTimezone } from "./api.ts";
import { REMINDER_OCCASIONS } from "./reminder-occasions.ts";

const PRAYER_EVENTS = ["fajr", "dhuhr", "asr", "maghrib", "isha"] as const;

export type DefaultReminder = {
  reminder_type: "prayer" | "occasion";
  schedule: ReminderSchedule;
  weekdays_mask: number;
  timezone: ReminderTimezone;
  signal: Reminder["signal"];
  is_enabled: boolean;
};

/** Where the browser keeps that an account's defaults were made here. */
export function reminderDefaultsKey(userId: string): string {
  return `iqro_reminder_defaults_v1:${userId}`;
}

/** The rules to create: `reminders` is the account's full list, deleted ones too. */
export function missingDefaultReminders(reminders: Reminder[]): DefaultReminder[] {
  const prayers = new Set<string>();
  const occasions = new Set<string>();
  for (const reminder of reminders) {
    if (reminder.schedule?.kind === "prayer") prayers.add(reminder.schedule.prayer_event);
    if (reminder.schedule?.kind === "occasion") occasions.add(reminder.schedule.occasion);
  }
  const rule = (reminder_type: DefaultReminder["reminder_type"], schedule: ReminderSchedule): DefaultReminder => ({
    reminder_type,
    schedule,
    weekdays_mask: 127,
    timezone: { mode: "device_local" },
    signal: "sound",
    is_enabled: true,
  });
  return [
    ...PRAYER_EVENTS.filter((event) => !prayers.has(event)).map((event) =>
      rule("prayer", { kind: "prayer", prayer_event: event, prayer_offset_minutes: 0 }),
    ),
    ...REMINDER_OCCASIONS.filter((occasion) => !occasions.has(occasion)).map((occasion) =>
      rule("occasion", { kind: "occasion", occasion }),
    ),
  ];
}
