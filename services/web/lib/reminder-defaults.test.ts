import assert from "node:assert/strict";
import test from "node:test";

import type { Reminder } from "./api.ts";
import { missingDefaultReminders, reminderDefaultsKey } from "./reminder-defaults.ts";

function rule(overrides: Partial<Reminder>): Reminder {
  return {
    id: "r1",
    reminder_type: "prayer",
    schedule: { kind: "prayer", prayer_event: "fajr", prayer_offset_minutes: 0 },
    review_target: null,
    weekdays_mask: 127,
    timezone: { mode: "device_local" },
    delivery_mode: "local",
    signal: "sound",
    is_enabled: true,
    revision: 1,
    client_updated_at: "2026-12-01T00:00:00Z",
    device_id: null,
    deleted_at: null,
    created_at: "2026-12-01T00:00:00Z",
    updated_at: "2026-12-01T00:00:00Z",
    ...overrides,
  };
}

const names = (reminders: Reminder[]) =>
  missingDefaultReminders(reminders).map((item) =>
    item.schedule.kind === "prayer" ? item.schedule.prayer_event
      : item.schedule.kind === "occasion" ? item.schedule.occasion : "",
  );

test("an account without rules gets the five prayers and the three Friday occasions, sounding", () => {
  const missing = missingDefaultReminders([]);
  assert.deepEqual(names([]), [
    "fajr", "dhuhr", "asr", "maghrib", "isha", "friday_kahf", "friday_last_hour", "friday_salawat",
  ]);
  assert.ok(missing.every((item) => item.is_enabled && item.signal === "sound" && item.weekdays_mask === 127));
});

test("rules that exist are not made again", () => {
  const prayers = (["fajr", "dhuhr", "asr", "maghrib", "isha"] as const).map((prayer_event) =>
    rule({ id: prayer_event, schedule: { kind: "prayer", prayer_event, prayer_offset_minutes: 0 } }),
  );
  assert.deepEqual(names(prayers), ["friday_kahf", "friday_last_hour", "friday_salawat"]);
});

test("a notification the reader switched off or deleted is left as it is", () => {
  assert.deepEqual(
    names([
      rule({ id: "a", is_enabled: false, schedule: { kind: "prayer", prayer_event: "dhuhr", prayer_offset_minutes: 0 } }),
      rule({
        id: "b", reminder_type: "occasion", is_enabled: false,
        schedule: { kind: "occasion", occasion: "friday_salawat" },
      }),
      rule({
        id: "c", reminder_type: "occasion", deleted_at: "2026-12-02T00:00:00Z",
        schedule: { kind: "occasion", occasion: "friday_kahf" },
      }),
    ]),
    ["fajr", "asr", "maghrib", "isha", "friday_last_hour"],
  );
});

test("the defaults are remembered for each account apart", () => {
  assert.notEqual(reminderDefaultsKey("a"), reminderDefaultsKey("b"));
});
