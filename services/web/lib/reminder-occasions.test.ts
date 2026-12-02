import assert from "node:assert/strict";
import test from "node:test";

import type { Reminder } from "./api.ts";
import { isOccasionEnabled, occasionChanges, reminderOccasion } from "./reminder-occasions.ts";

function rule(overrides: Partial<Reminder>): Reminder {
  return {
    id: "r1",
    reminder_type: "occasion",
    schedule: { kind: "occasion", occasion: "friday_kahf" },
    review_target: null,
    weekdays_mask: 127,
    timezone: { mode: "device_local" },
    delivery_mode: "local",
    signal: "sound",
    is_enabled: true,
    revision: 3,
    client_updated_at: "2026-12-01T00:00:00Z",
    device_id: null,
    deleted_at: null,
    created_at: "2026-12-01T00:00:00Z",
    updated_at: "2026-12-01T00:00:00Z",
    ...overrides,
  };
}

test("only live occasion rules count as an occasion", () => {
  assert.equal(reminderOccasion(rule({})), "friday_kahf");
  assert.equal(reminderOccasion(rule({ deleted_at: "2026-12-01T00:00:00Z" })), null);
  assert.equal(
    reminderOccasion(rule({
      reminder_type: "prayer",
      schedule: { kind: "prayer", prayer_event: "fajr", prayer_offset_minutes: 0 },
    })),
    null,
  );
});

test("an occasion is on when one of its rules is on", () => {
  const reminders = [rule({ is_enabled: false }), rule({ id: "r2", schedule: { kind: "occasion", occasion: "friday_salawat" } })];
  assert.equal(isOccasionEnabled(reminders, "friday_kahf"), false);
  assert.equal(isOccasionEnabled(reminders, "friday_salawat"), true);
  assert.equal(isOccasionEnabled(reminders, "friday_last_hour"), false);
});

test("turning on without a rule creates the one rule for the occasion", () => {
  assert.deepEqual(occasionChanges([], "friday_last_hour", true), [
    {
      action: "create",
      data: {
        reminder_type: "occasion",
        schedule: { kind: "occasion", occasion: "friday_last_hour" },
        weekdays_mask: 127,
        timezone: { mode: "device_local" },
        signal: "sound",
        is_enabled: true,
      },
    },
  ]);
});

test("turning on reuses the switched-off rule, and a deleted rule does not count", () => {
  assert.deepEqual(occasionChanges([rule({ is_enabled: false })], "friday_kahf", true), [
    { action: "update", id: "r1", data: { base_revision: 3, is_enabled: true } },
  ]);
  assert.equal(
    occasionChanges([rule({ deleted_at: "2026-12-01T00:00:00Z", is_enabled: false })], "friday_kahf", true)[0]?.action,
    "create",
  );
  assert.deepEqual(occasionChanges([rule({})], "friday_kahf", true), []);
});

test("turning off switches off every rule that is on", () => {
  const reminders = [rule({}), rule({ id: "r2", revision: 1 }), rule({ id: "r3", is_enabled: false })];
  assert.deepEqual(occasionChanges(reminders, "friday_kahf", false), [
    { action: "update", id: "r1", data: { base_revision: 3, is_enabled: false } },
    { action: "update", id: "r2", data: { base_revision: 1, is_enabled: false } },
  ]);
});
