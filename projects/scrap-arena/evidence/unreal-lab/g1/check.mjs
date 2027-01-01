// Reads the files of one run of the Unreal laboratory's gate G1 (#370) and says
// whether it passed. Needs no Unreal. The program in project/ writes them.
//
//   node check.mjs <folder of the run> [mass asked for]
//   exit code 0 passed, 1 failed
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

// The limits are first values, set in docs/scrap-arena/unreal-lab-g1-plan.md
// before any run. They do not move to make a run pass.
const MIN_DISTANCE_M = 10;
const MAX_DRIFT_SHARE = 0.05;
const STOP_SPEED = 0.1;
const STOP_SECONDS = 5;
const REST_SPEED = 0.05;
const REMOVALS = 50;
const MODULES_PER_WHEEL = 2;
const THROWN_SPEED = 25;
const THROWN_HEIGHT_M = 3;
const STEP_SECONDS = 1 / 60;

/** How many frames the program plays, by scenario, from frame 0. */
const SCENARIO_FRAMES = { drive: 780, remove: 650, burst: 601 };
const FILES = ["result.json", "frames.csv", "game.log"];
const NUMBERS = ["frame", "time_s", "x_m", "y_m", "z_m", "speed_mps"];
const BAD_LOG = /Ensure condition failed|Assertion failed|Fatal error|Unhandled Exception/i;

export function checkRun(folder, mass) {
  const failures = [];
  const figures = {};
  const missing = FILES.filter((name) => !fs.existsSync(path.join(folder, name)));
  if (missing.length) {
    return { passed: false, failures: missing.map((name) => `${name} is missing`), figures };
  }
  const read = (name) => fs.readFileSync(path.join(folder, name), "utf8");

  const result = readResult(read("result.json"));
  if (!result) return { passed: false, failures: ["result.json cannot be read"], figures };
  if (result.finished !== true) failures.push("the run did not finish");
  const length = SCENARIO_FRAMES[result.scenario];
  if (!length) failures.push(`unknown scenario: ${result.scenario}`);
  if (mass !== undefined && result.mass_kg !== mass) failures.push(`mass: ${result.mass_kg}, ${mass} asked for`);

  const badLines = read("game.log").split(/\r?\n/).filter((line) => BAD_LOG.test(line));
  if (badLines.length) failures.push(`the log has ${badLines.length} error lines, the first: ${badLines[0].trim()}`);

  const rows = readFrames(read("frames.csv"));
  if (!rows.length) failures.push("frames.csv has no frames");
  const broken = rows.find((row) => NUMBERS.some((name) => !Number.isFinite(row[name])));
  if (broken) failures.push(`frame ${broken.frame}, ${broken.body}: a value is not a number`);

  if (rows.length && !broken) {
    Object.assign(figures, extremes(rows));
    checkFrames(rows, length, failures);
    if (result.scenario === "drive") checkDrive(rows, figures, failures);
    if (result.scenario === "remove") checkRemoval(result, rows, figures, failures);
  }
  return { passed: failures.length === 0, failures, figures };
}

/** The result, or null when it is not one: the program writes nan as it is. */
function readResult(text) {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

function readFrames(text) {
  const [header, ...lines] = text.split(/\r?\n/).filter(Boolean);
  const columns = (header ?? "").split(",");
  return lines.map((line) => {
    const cells = line.split(",");
    const row = Object.fromEntries(columns.map((name, i) => [name, cells[i]]));
    // Number("") is 0, so an empty cell is turned into NaN by hand.
    for (const name of NUMBERS) row[name] = row[name]?.trim() ? Number(row[name]) : NaN;
    return row;
  });
}

/** Every frame of the scenario is there, each as long as it must be. */
function checkFrames(rows, length, failures) {
  const times = new Map(rows.map((row) => [row.frame, row.time_s]));
  const frames = [...times.keys()];
  if (length && (frames.length !== length || frames.some((frame, i) => frame !== i))) {
    failures.push(`frames: ${frames.length}, from ${frames[0]} to ${frames.at(-1)}; ${length} needed, one after the other from 0`);
  }
  // Runs compare only when a frame is as long in all of them.
  for (let i = 1; i < frames.length; i += 1) {
    const step = (times.get(frames[i]) - times.get(frames[i - 1])) / (frames[i] - frames[i - 1]);
    if (Math.abs(step - STEP_SECONDS) > STEP_SECONDS / 100) {
      failures.push(`step: ${step.toFixed(4)} s at frame ${frames[i]}, ${STEP_SECONDS.toFixed(4)} needed`);
      return;
    }
  }
}

/** The fastest body, and the one that rose most above its own first frame. */
function extremes(rows) {
  const firstHeight = new Map();
  let fastest = rows[0];
  let highest = { body: rows[0].body, frame: rows[0].frame, rise_m: 0 };
  for (const row of rows) {
    if (!firstHeight.has(row.body)) firstHeight.set(row.body, row.z_m);
    if (Math.abs(row.speed_mps) > Math.abs(fastest.speed_mps)) fastest = row;
    const rise = row.z_m - firstHeight.get(row.body);
    if (rise > highest.rise_m) highest = { body: row.body, frame: row.frame, rise_m: rise };
  }
  return {
    top_speed_mps: Math.abs(fastest.speed_mps),
    fastest_body: { body: fastest.body, frame: fastest.frame, speed_mps: Math.abs(fastest.speed_mps) },
    highest_body: highest,
  };
}

function checkDrive(rows, figures, failures) {
  const go = rows.filter((row) => row.phase === "go");
  const brake = rows.filter((row) => row.phase === "brake");

  const distance = go.length ? go.at(-1).x_m - go[0].x_m : 0;
  figures.distance_m = distance;
  if (distance < MIN_DISTANCE_M) failures.push(`distance: ${distance.toFixed(2)} m, at least ${MIN_DISTANCE_M} needed`);

  const side = Math.max(0, ...[...go, ...brake].map((row) => Math.abs(row.y_m - rows[0].y_m)));
  figures.drift_share = distance > 0 ? side / distance : null;
  if (distance > 0 && figures.drift_share > MAX_DRIFT_SHARE) {
    failures.push(`drift: ${(figures.drift_share * 100).toFixed(1)}% of the distance, at most ${MAX_DRIFT_SHARE * 100}%`);
  }

  const stopped = brake.find((row) => Math.abs(row.speed_mps) < STOP_SPEED);
  figures.seconds_to_stop = stopped ? stopped.time_s - brake[0].time_s : null;
  if (figures.seconds_to_stop === null || figures.seconds_to_stop > STOP_SECONDS) {
    failures.push(`stop: ${figures.seconds_to_stop?.toFixed(2) ?? "never"}, at most ${STOP_SECONDS} s`);
  }

  const end = rows.at(-1).time_s;
  figures.rest_speed_mps = Math.max(...rows.filter((row) => row.time_s > end - 1).map((row) => Math.abs(row.speed_mps)));
  if (figures.rest_speed_mps > REST_SPEED) {
    failures.push(`rest: ${figures.rest_speed_mps.toFixed(3)} m/s in the last second, at most ${REST_SPEED}`);
  }
}

function checkRemoval(result, rows, figures, failures) {
  const frames = result.removal_frames ?? [];
  if (result.removed_components !== REMOVALS || frames.length !== REMOVALS) {
    failures.push(`removals: ${result.removed_components}, on ${frames.length} recorded frames, ${REMOVALS} needed`);
  }
  if (frames.some((frame, i) => i > 0 && frame !== frames[i - 1] + 1)) {
    failures.push("the removals are not on consecutive frames");
  }
  const modules = REMOVALS * MODULES_PER_WHEEL;
  if (result.removed_modules !== modules) failures.push(`modules: ${result.removed_modules} removed, ${modules} expected`);

  // A wheel has no speed on its first frame: the second is the one it leaves on.
  const wheels = new Map();
  for (const row of rows.filter((row) => row.body.includes(".w"))) {
    wheels.set(row.body, [...(wheels.get(row.body) ?? []), Math.abs(row.speed_mps)]);
  }
  if (wheels.size !== REMOVALS) failures.push(`wheels: ${wheels.size} watched after leaving, ${REMOVALS} needed`);
  const speeds = [...wheels.values()];
  figures.release_top_mps = Math.max(0, ...speeds.map((one) => one[1] ?? 0));
  figures.after_release_top_mps = Math.max(0, ...speeds.flatMap((one) => one.slice(2)));

  const { fastest_body: fastest, highest_body: highest } = figures;
  if (fastest.speed_mps > THROWN_SPEED) failures.push(`thrown: ${fastest.body} at ${fastest.speed_mps.toFixed(1)} m/s, frame ${fastest.frame}`);
  if (highest.rise_m > THROWN_HEIGHT_M) failures.push(`thrown: ${highest.body} rose ${highest.rise_m.toFixed(1)} m, frame ${highest.frame}`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  if (!process.argv[2]) {
    console.error("usage: node check.mjs <folder of the run> [mass asked for]");
    process.exit(1);
  }
  const outcome = checkRun(process.argv[2], process.argv[3] && Number(process.argv[3]));
  console.log(JSON.stringify(outcome, null, 2));
  process.exit(outcome.passed ? 0 : 1);
}
