import assert from "node:assert/strict";
import test from "node:test";

import {
  arcOpacity,
  countdown,
  minutesInZone,
  moonOpacity,
  moonPlace,
  nextStop,
  orbitAngle,
  orbitStart,
  skyPalette,
  skyTimeline,
  skyX,
  spreadLabels,
  sunriseProgress,
  sunsetProgress,
  wallMinutes,
} from "./sky-band.ts";

const times = {
  fajr: { local: "2026-11-06T05:52:00+03:00" },
  sunrise: { local: "2026-11-06T07:41:00+03:00" },
  dhuhr: { local: "2026-11-06T12:15:00+03:00" },
  asr: { local: "2026-11-06T14:18:00+03:00" },
  maghrib: { local: "2026-11-06T16:38:00+03:00" },
  isha: { local: "2026-11-06T18:22:00+03:00" },
};

test("the timeline reads the city's wall clock", () => {
  assert.equal(wallMinutes("2026-11-06T05:52:30+03:00"), 352.5);
  assert.deepEqual(skyTimeline(times), [352, 461, 735, 858, 998, 1102]);
  assert.equal(skyTimeline({ ...times, isha: undefined }), null);
  assert.equal(skyTimeline({ ...times, asr: { local: "2026-11-06T11:00:00+03:00" } }), null);
});

test("the next prayer skips sunrise and wraps to tomorrow's fajr", () => {
  const timeline = skyTimeline(times)!;
  assert.deepEqual(nextStop(timeline, 400), { index: 2, tomorrow: false });
  assert.deepEqual(nextStop(timeline, 788), { index: 3, tomorrow: false });
  assert.deepEqual(nextStop(timeline, 1300), { index: 0, tomorrow: true });
  assert.equal(countdown(timeline, 788), "1:10");
  assert.equal(countdown(timeline, 1300), "8:12");
});

test("the sky is night, dawn, day and sunset at the right moments", () => {
  const timeline = skyTimeline(times)!;
  assert.equal(skyPalette(timeline, 100).top, "rgb(6, 14, 35)");
  assert.equal(skyPalette(timeline, 400).horizon, "rgb(240, 160, 108)");
  assert.equal(skyPalette(timeline, 788).darkness, 1);
  assert.equal(skyPalette(timeline, 965).middle, "rgb(199, 96, 122)");
  assert.equal(skyPalette(timeline, 1300).stars, 1);
});

test("the sun keeps one orbit through the day and the night", () => {
  const timeline = skyTimeline(times)!;
  assert.equal(orbitAngle(timeline, 461), 0);
  assert.equal(orbitAngle(timeline, (461 + 998) / 2), Math.PI / 2);
  assert.equal(orbitAngle(timeline, 998), Math.PI);
  // The middle of the night, between maghrib and the next sunrise, is the sun's lowest point under the ground.
  const midnight = 998 + (1440 - (998 - 461)) / 2;
  assert.ok(Math.abs(orbitAngle(timeline, midnight) - 1.5 * Math.PI) < 1e-9);
  assert.ok(Math.abs(orbitAngle(timeline, midnight - 1440) - 1.5 * Math.PI) < 1e-9);
  assert.ok(orbitAngle(timeline, 460) > 1.99 * Math.PI);
});

test("from maghrib to isha the sun sets and the moon waits for isha", () => {
  const timeline = skyTimeline(times)!;
  // Maghrib 998, isha 1102: the sun sinks at the maghrib mark, no moon.
  assert.equal(sunsetProgress(timeline, 998), 0);
  assert.equal(sunsetProgress(timeline, 1050), 0.5);
  assert.equal(sunsetProgress(timeline, 1102), 1);
  for (const minute of [998, 1050, 1102]) assert.equal(moonOpacity(timeline, minute), 0);
  // After isha the sun is back on its orbit under the ground and the moon appears.
  assert.equal(sunsetProgress(timeline, 1103), null);
  assert.equal(moonOpacity(timeline, 1107), 0.5);
  assert.equal(moonOpacity(timeline, 1112), 1);
  // The deep night is the moon's, also past midnight.
  for (const minute of [1300, 120, 300]) {
    assert.equal(sunsetProgress(timeline, minute), null);
    assert.equal(moonOpacity(timeline, minute), 1);
  }
  // By day the sun is on its orbit and there is no moon: its tip does not
  // show at the sunrise mark before maghrib.
  for (const minute of [462, 700, 788, 970, 997]) {
    assert.equal(sunsetProgress(timeline, minute), null);
    assert.equal(sunriseProgress(timeline, minute), null);
    assert.equal(moonOpacity(timeline, minute), 0);
  }
  // Yesterday's evening in the opening animation.
  assert.equal(sunsetProgress(timeline, 1050 - 1440), 0.5);
  assert.equal(moonOpacity(timeline, 1050 - 1440), 0);
});

test("from fajr to sunrise the sun rises and the moon has left before fajr", () => {
  const timeline = skyTimeline(times)!;
  // Fajr 352, sunrise 461: the sun comes up at the sunrise mark, no moon.
  assert.equal(sunriseProgress(timeline, 352), 0);
  assert.equal(sunriseProgress(timeline, 406.5), 0.5);
  assert.equal(sunriseProgress(timeline, 461), 1);
  for (const minute of [352, 406.5, 461]) assert.equal(moonOpacity(timeline, minute), 0);
  // Before fajr there is no sun yet and the moon leaves over ten minutes.
  assert.equal(sunriseProgress(timeline, 351), null);
  assert.equal(moonOpacity(timeline, 342), 1);
  assert.equal(moonOpacity(timeline, 347), 0.5);
  // After sunrise the sun is on its orbit; at night and in the evening it does not rise.
  for (const minute of [462, 788, 1050, 1300, 120]) assert.equal(sunriseProgress(timeline, minute), null);
  assert.equal(sunriseProgress(timeline, 406.5 + 1440), 0.5);
});

test("by night the moon stands still and the sun's way is not drawn", () => {
  const timeline = skyTimeline(times)!;
  // Fajr 352, sunrise 461, maghrib 998, isha 1102. The moon's place depends
  // on the width of the band only, never on the minute: it stands past the
  // day's last stop and does not travel over the prayers of the day.
  assert.deepEqual(moonPlace(361), { x: 321, y: 30 });
  assert.deepEqual(moonPlace(288), { x: 248, y: 30 });
  // After isha, at midnight and shortly before fajr: the moon, no arc.
  for (const minute of [1112, 1300, 1409, 0, 120, 342]) {
    assert.equal(moonOpacity(timeline, minute), 1, String(minute));
    assert.equal(arcOpacity(timeline, minute), 0, String(minute));
  }
  // After fajr, by day and after maghrib: the arc, no moon.
  for (const minute of [352, 406.5, 461, 788, 998, 1050, 1102]) {
    assert.equal(moonOpacity(timeline, minute), 0, String(minute));
    assert.equal(arcOpacity(timeline, minute), 1, String(minute));
  }
  // The two change over the same ten minutes, without a jump.
  assert.equal(arcOpacity(timeline, 1107), 0.5);
  assert.equal(arcOpacity(timeline, 347), 0.5);
});

test("the opening starts before the last sunrise or maghrib", () => {
  const timeline = skyTimeline(times)!;
  assert.equal(orbitStart(timeline, 788), 421);
  assert.equal(orbitStart(timeline, 1170), 958);
  assert.equal(orbitStart(timeline, 120), 958 - 1440);
  assert.equal(orbitStart(timeline, 461), 421);
  assert.equal(orbitStart(timeline, 998), 958);
});

test("the sky colours wrap around midnight", () => {
  const timeline = skyTimeline(times)!;
  assert.deepEqual(skyPalette(timeline, 958 - 1440), skyPalette(timeline, 958));
});

test("the stops spread over the band", () => {
  const timeline = skyTimeline(times)!;
  assert.equal(skyX(timeline, 352, 361), 28);
  assert.equal(skyX(timeline, 1102, 361), 333);
  assert.equal(skyX(timeline, 461, 361, true), 28 + 305 / 5);
});

test("the clock is read in the schedule's time zone", () => {
  const moment = new Date("2026-11-06T10:08:00Z");
  assert.equal(minutesInZone("Europe/Moscow", moment), 13 * 60 + 8);
  assert.equal(minutesInZone("Asia/Tashkent", moment), 15 * 60 + 8);
});

test("close times keep their marks but spread their labels", () => {
  const spread = spreadLabels([28, 60, 180, 240, 300, 330], 361, 46);
  assert.deepEqual(spread, [28, 74, 180, 240, 293, 339]);
  for (let index = 1; index < spread.length; index++) assert.ok(spread[index] - spread[index - 1] >= 46 - 1e-9);
});
