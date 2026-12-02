// "Occasion" reminders: the Friday ones IQRO times itself from that day's prayer
// times (Al-Kahf, the last hour before Maghrib, hourly salawat). One rule per
// occasion; a switch turns that rule on or off. Pure functions, tested with node --test.

import type { Reminder, ReminderOccasion, ReminderSchedule, ReminderTimezone } from "./api.ts";

export const REMINDER_OCCASIONS: readonly ReminderOccasion[] = [
  "friday_kahf",
  "friday_last_hour",
  "friday_salawat",
];

/** The occasion a live rule stands for, or null for any other rule. */
export function reminderOccasion(reminder: Reminder): ReminderOccasion | null {
  if (reminder.deleted_at !== null || reminder.reminder_type !== "occasion") return null;
  return reminder.schedule?.kind === "occasion" ? reminder.schedule.occasion : null;
}

/** Whether a rule for this occasion is on. */
export function isOccasionEnabled(reminders: Reminder[], occasion: ReminderOccasion): boolean {
  return reminders.some((reminder) => reminder.is_enabled && reminderOccasion(reminder) === occasion);
}

export type OccasionChange =
  | {
      action: "create";
      data: {
        reminder_type: "occasion";
        schedule: ReminderSchedule;
        weekdays_mask: number;
        timezone: ReminderTimezone;
        signal: Reminder["signal"];
        is_enabled: boolean;
      };
    }
  | { action: "update"; id: string; data: { base_revision: number; is_enabled: boolean } };

/**
 * What to send to turn an occasion on or off: turning on reuses the occasion's
 * rule or creates the one rule; turning off switches off every rule that is on.
 */
export function occasionChanges(
  reminders: Reminder[],
  occasion: ReminderOccasion,
  enabled: boolean,
): OccasionChange[] {
  const matching = reminders.filter((reminder) => reminderOccasion(reminder) === occasion);
  if (!enabled) {
    return matching
      .filter((reminder) => reminder.is_enabled)
      .map((reminder) => ({
        action: "update",
        id: reminder.id,
        data: { base_revision: reminder.revision, is_enabled: false },
      }));
  }
  if (matching.some((reminder) => reminder.is_enabled)) return [];
  const existing = matching[0];
  if (existing) {
    return [{ action: "update", id: existing.id, data: { base_revision: existing.revision, is_enabled: true } }];
  }
  return [
    {
      action: "create",
      data: {
        reminder_type: "occasion",
        schedule: { kind: "occasion", occasion },
        weekdays_mask: 127,
        timezone: { mode: "device_local" },
        signal: "sound",
        is_enabled: true,
      },
    },
  ];
}
