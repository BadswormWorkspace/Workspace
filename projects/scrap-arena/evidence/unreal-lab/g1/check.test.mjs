// Tests of check.mjs, the checker of the Unreal laboratory's gate G1 (#370).
// Every run is made here, in a temporary folder; nothing needs Unreal.
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { checkRun } from "./check.mjs";

const HEADER = "frame,time_s,phase,body,x_m,y_m,z_m,speed_mps";
const FPS = 60;

/** A good drive: 2 s still, 5 s at 2 m/s², then 10 m/s² of braking, 6 s in all. */
function driveFrames() {
  const rows = [];
  let x = 0;
  let speed = 0;
  for (let frame = 0; frame < 13 * FPS; frame += 1) {
    const seconds = frame / FPS;
    const phase = seconds < 2 ? "settle" : seconds < 7 ? "go" : "brake";
    if (phase === "go") speed += 2 / FPS;
    if (phase === "brake") speed = Math.max(0, speed - 10 / FPS);
    x += speed / FPS;
    rows.push({ frame, time_s: seconds, phase, body: "v0", x_m: x, y_m: 0, z_m: 1, speed_mps: speed });
  }
  return rows;
}

/** A good removal: a hull at 5 m/s and a lost wheel rolling beside it. */
function removeFrames() {
  const rows = [];
  for (let frame = 300; frame < 400; frame += 1) {
    const common = { frame, time_s: frame / FPS, phase: "limp", y_m: 0 };
    rows.push({ ...common, body: "v0", x_m: frame / 12, z_m: 1, speed_mps: 5 });
    rows.push({ ...common, body: "v0.w0", x_m: frame / 12, z_m: 0.75, speed_mps: 4 });
  }
  return rows;
}

const consecutive = (count) => Array.from({ length: count }, (_, i) => 300 + i);

const RESULTS = {
  drive: { scenario: "drive", mass_kg: 320, finished: true, removed_components: 0, removed_modules: 0, removal_frames: [] },
  remove: { scenario: "remove", mass_kg: 320, finished: true, removed_components: 50, removed_modules: 100, removal_frames: consecutive(50) },
  burst: { scenario: "burst", mass_kg: 320, finished: true, removed_components: 5, removed_modules: 10, removal_frames: [300, 300, 300, 300, 300] },
};

function check(t, scenario, { result = {}, frames = (rows) => rows, log = "LogInit: started\n", without } = {}) {
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), "g1-check-"));
  t.after(() => fs.rmSync(folder, { recursive: true, force: true }));
  const rows = frames(scenario === "drive" ? driveFrames() : removeFrames());
  const columns = HEADER.split(",");
  fs.writeFileSync(path.join(folder, "result.json"), JSON.stringify({ ...RESULTS[scenario], ...result }));
  fs.writeFileSync(path.join(folder, "frames.csv"), [HEADER, ...rows.map((row) => columns.map((name) => row[name]).join(","))].join("\r\n") + "\r\n");
  fs.writeFileSync(path.join(folder, "game.log"), log);
  if (without) fs.rmSync(path.join(folder, without));
  return checkRun(folder);
}

function assertFails(outcome, pattern) {
  assert.equal(outcome.passed, false);
  assert.match(outcome.failures.join("\n"), pattern);
}

const changeRow = (match, change) => (rows) => {
  const row = rows.find(match);
  Object.assign(row, change(row));
  return rows;
};

test("good drive passes", (t) => {
  const outcome = check(t, "drive");
  assert.deepEqual(outcome.failures, []);
  assert.equal(outcome.passed, true);
  assert.ok(Math.abs(outcome.figures.distance_m - 25) < 0.5);
  assert.ok(Math.abs(outcome.figures.seconds_to_stop - 1) < 0.1);
  assert.ok(Math.abs(outcome.figures.top_speed_mps - 10) < 0.1);
});

test("good removal passes", (t) => {
  const outcome = check(t, "remove");
  assert.deepEqual(outcome.failures, []);
  assert.equal(outcome.passed, true);
  assert.equal(outcome.figures.fastest_body.speed_mps, 5);
});

for (const name of ["result.json", "frames.csv", "game.log"]) {
  test(`missing file fails: ${name}`, (t) => {
    assertFails(check(t, "drive", { without: name }), new RegExp(name.replace(".", "\\.")));
  });
}

test("unfinished run fails", (t) => {
  assertFails(check(t, "drive", { result: { finished: false } }), /finish/);
  assertFails(check(t, "drive", { result: { finished: undefined } }), /finish/);
});

test("frames of the wrong length fail", (t) => {
  // A Shipping program ignores -FPS and steps by a thirtieth of a second.
  const half = (rows) => rows.map((row) => ({ ...row, time_s: row.time_s * 2 }));
  assertFails(check(t, "drive", { frames: half }), /step/);
  assertFails(check(t, "remove", { frames: half }), /step/);
});

test("unknown scenario fails", (t) => {
  assertFails(check(t, "drive", { result: { scenario: "fly" } }), /scenario/);
});

test("run with no frames fails", (t) => {
  assertFails(check(t, "remove", { frames: () => [] }), /no frames/);
});

for (const value of ["nan", "-nan(ind)", "inf", ""]) {
  test(`non-finite value fails: "${value}"`, (t) => {
    assertFails(check(t, "remove", { frames: changeRow((row) => row.frame === 350, () => ({ x_m: value })) }), /not a number/);
  });
}

for (const line of ["Ensure condition failed", "Assertion failed", "Fatal error", "Unhandled Exception"]) {
  test(`assertion in the log fails: ${line}`, (t) => {
    assertFails(check(t, "drive", { log: `LogInit: started\nLogOutputDevice: Error: ${line}: x [File:y]\n` }), /log/);
  });
}

test("drifting fails", (t) => {
  const drift = (share) => (rows) => rows.map((row) => ({ ...row, y_m: -row.x_m * share }));
  assertFails(check(t, "drive", { frames: drift(0.06) }), /drift/);
  assert.equal(check(t, "drive", { frames: drift(0.03) }).passed, true);
});

test("standing still fails", (t) => {
  assertFails(check(t, "drive", { frames: (rows) => rows.map((row) => ({ ...row, x_m: row.x_m / 25 })) }), /distance/);
});

test("driving backwards fails", (t) => {
  assertFails(check(t, "drive", { frames: (rows) => rows.map((row) => ({ ...row, x_m: -row.x_m })) }), /distance/);
});

test("not stopping fails", (t) => {
  const rolling = (row) => (row.phase === "brake" ? { ...row, speed_mps: Math.max(0.5, row.speed_mps) } : row);
  assertFails(check(t, "drive", { frames: (rows) => rows.map(rolling) }), /stop/);
});

test("run without braking fails", (t) => {
  assertFails(check(t, "drive", { frames: (rows) => rows.filter((row) => row.phase !== "brake") }), /stop/);
});

test("trembling at rest fails", (t) => {
  const tremble = (row) => (row.time_s >= 12 && row.frame % 2 ? { ...row, speed_mps: 0.08 } : row);
  assertFails(check(t, "drive", { frames: (rows) => rows.map(tremble) }), /rest/);
});

test("too few removals fail", (t) => {
  assertFails(check(t, "remove", { result: { removed_components: 49, removed_modules: 98, removal_frames: consecutive(49) } }), /removals/);
});

test("removals not on consecutive frames fail", (t) => {
  const shared = consecutive(50);
  shared[10] = shared[9];
  assertFails(check(t, "remove", { result: { removal_frames: shared } }), /consecutive/);
  const gap = consecutive(50).map((frame, i) => (i > 20 ? frame + 1 : frame));
  assertFails(check(t, "remove", { result: { removal_frames: gap } }), /consecutive/);
});

test("modules left behind fail", (t) => {
  assertFails(check(t, "remove", { result: { removed_modules: 99 } }), /modules/);
});

test("thrown body fails", (t) => {
  const wheel = (row) => row.frame === 350 && row.body === "v0.w0";
  assertFails(check(t, "remove", { frames: changeRow(wheel, () => ({ speed_mps: 26 })) }), /thrown/);
  assertFails(check(t, "remove", { frames: changeRow(wheel, (row) => ({ z_m: row.z_m + 3.1 })) }), /thrown/);
});

test("burst reports only", (t) => {
  const fast = changeRow((row) => row.frame === 350, () => ({ speed_mps: 90 }));
  const outcome = check(t, "burst", { frames: fast });
  assert.equal(outcome.passed, true);
  assert.equal(outcome.figures.fastest_body.speed_mps, 90);
  assertFails(check(t, "burst", { log: "Ensure condition failed: TransformIndex\n" }), /log/);
});
