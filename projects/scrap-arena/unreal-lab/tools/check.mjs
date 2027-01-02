// Measures one scripted run and compares it with the same run in the Godot game.
//   node tools/check.mjs <run folder> <reference folder> <scenario> <formula or forces>
// result.json says how the vehicle was driven. By the game's formula every figure
// must be the game's; by forces, those the trial promised (byForces).
// A scenario with a wall has no twin in Godot: it must stop at it and slide along.
// Each folder holds frames.csv as both games write it, in the game's axes: x to
// the right, z backwards, metres; yaw in radians, positive to the left.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HZ = 60;
// Fixed before the first run. The larger of the share and the least counts.
const SHARE = 0.1;
const LEAST = { mps: 0.1, s: 0.05, m: 0.1, deg: 1 };
const STILL_MPS = 0.05;
const STILL_FRAMES = 600;
/** As in ScrapGameMode.cpp: a wall 1 m thick, its middle ahead of the start, turned to the right. */
export const WALL = { ahead_m: 20, turn_deg: 30 };
const WALL_MARGIN = { through: 0.02, looseThrough: 0.15, near: 0.1, off: 0.25, looseOff: 1, slide: 1, gain: 0.15 };
const COLUMNS = 'frame,phase,x_m,z_m,yaw_rad';

export function parseFrames(text) {
  const [head, ...rows] = text.trim().split(/\r?\n/);
  if (head !== COLUMNS) throw new Error(`the columns are not ${COLUMNS}`);
  return rows.map((row) => {
    const [frame, phase, x, z, yaw] = row.split(',');
    return { frame: Number(frame), phase, x: Number(x), z: Number(z), yaw: Number(yaw) };
  });
}

const turn = (from, to) => Math.atan2(Math.sin(to - from), Math.cos(to - from));
const round = (value) => Math.round(value * 1000) / 1000;

/** What the vehicle did in each phase. The speed comes from two positions. */
export function figures(frames) {
  const moves = frames.map((now, i) => {
    const last = frames[i - 1] ?? now;
    const dx = now.x - last.x, dz = now.z - last.z;
    return { phase: now.phase, dx, dz, m: Math.hypot(dx, dz), turned: turn(last.yaw, now.yaw) };
  });
  const result = {};
  for (const phase of new Set(frames.map((f) => f.phase))) {
    const first = moves.findIndex((m) => m.phase === phase);
    const own = moves.filter((m) => m.phase === phase);
    const top = Math.max(...own.map((m) => m.m)) * HZ;
    const found = { top_mps: top, moved_m: own.reduce((sum, m) => sum + m.m, 0), turned_deg: own.reduce((sum, m) => sum + m.turned, 0) * 180 / Math.PI };
    if (phase === 'go') found.to_top_s = (own.findIndex((m) => m.m * HZ >= top * 0.95) + 1) / HZ;
    if (phase === 'brake') {
      // Until it stands or begins to go back.
      const before = moves[first - 1];
      const end = own.findIndex((m) => m.m * HZ < STILL_MPS || m.dx * before.dx + m.dz * before.dz <= 0);
      found.stop_m = end < 0 ? Infinity : own.slice(0, end).reduce((sum, m) => sum + m.m, 0);
    }
    if (phase === 'rest') found.drift_mps = Math.max(...own.slice(-STILL_FRAMES).map((m) => m.m)) * HZ;
    result[phase] = Object.fromEntries(Object.entries(found).map(([name, value]) => [name, round(value)]));
  }
  return result;
}

/** What is wrong with the frames themselves: a run that stopped half way is no run. */
function gaps(frames, scenario) {
  const expected = scenario.phases.flatMap((p) => Array(p.frames).fill(p.name));
  if (frames.length !== expected.length) return [`${frames.length} frames of ${expected.length}`];
  const numbered = frames.findIndex((f, i) => f.frame !== i || ![f.x, f.z, f.yaw].every(Number.isFinite));
  if (numbered >= 0) return [`frame ${numbered} is missing or has no number`];
  const wrong = frames.findIndex((f, i) => f.phase !== expected[i]);
  return wrong >= 0 ? [`frame ${wrong} is in phase ${frames[wrong].phase}, not ${expected[wrong]}`] : [];
}

export function compare(run, reference, scenario) {
  const failures = [...gaps(run, scenario), ...gaps(reference, scenario).map((why) => `reference: ${why}`)];
  if (failures.length) return { passed: false, failures };
  const ours = figures(run), game = figures(reference);
  for (const [phase, wanted] of Object.entries(game)) {
    for (const [name, value] of Object.entries(wanted)) {
      if (name === 'drift_mps') continue;
      const limit = Math.max(Math.abs(value) * SHARE, LEAST[name.split('_').at(-1)]);
      const got = ours[phase][name];
      if (!(Math.abs(got - value) <= limit)) failures.push(`${phase}.${name} is ${got}, Godot ${value}`);
    }
    if (ours[phase].drift_mps >= STILL_MPS) failures.push(`${phase}: not still, ${ours[phase].drift_mps} m/s`);
  }
  return { passed: failures.length === 0, failures, figures: ours, reference: game };
}

/** Whether it stops at the wall and slides along it; with its nose flat on it, it only stops, and some scenarios drive away again. A loose body may bounce a little. The hull is its box, [x, z] in metres. */
export function againstWall(frames, hull, { loose = false, slides = true, leaves = false } = {}) {
  const angle = WALL.turn_deg * Math.PI / 180;
  const face = WALL.ahead_m * Math.cos(angle) - 0.5;
  const corners = [hull.low, hull.high].flatMap(([x]) => [hull.low, hull.high].map(([, z]) => [x, z]));
  // How far its nearest corner has come, straight towards the wall.
  const reach = frames.map(({ x, z, yaw }) => Math.max(...corners.map(([cx, cz]) => {
    const ex = x + cx * Math.cos(yaw) + cz * Math.sin(yaw), ez = z - cx * Math.sin(yaw) + cz * Math.cos(yaw);
    return ex * Math.sin(angle) - ez * Math.cos(angle);
  })));
  const nearest = Math.max(...reach);
  const at = frames.filter((_, i) => reach[i] > face - WALL_MARGIN.near);
  const slid = at.length ? Math.hypot(at.at(-1).x - at[0].x, at.at(-1).z - at[0].z) : 0;
  const first = reach.findIndex((r) => r > face - WALL_MARGIN.near);
  // It drives at the wall to the end, so once there it stays there.
  const off = first < 0 ? 0 : face - Math.min(...reach.slice(first));
  // Its engine gives 7 m/s^2, 0.12 m/s in a frame. More comes from the wall.
  const speeds = frames.slice(1).map((f, i) => Math.hypot(f.x - frames[i].x, f.z - frames[i].z) * 60);
  const gain = Math.max(0, ...speeds.slice(1).map((v, i) => v - speeds[i]));
  const failures = [];
  if (!loose && gain > WALL_MARGIN.gain) failures.push(`it gains ${round(gain)} m/s in a frame from the wall`);
  if (!leaves && off > (loose ? WALL_MARGIN.looseOff : WALL_MARGIN.off)) failures.push(`it is thrown ${round(off)} m off the wall`);
  if (!(nearest <= face + (loose ? WALL_MARGIN.looseThrough : WALL_MARGIN.through))) failures.push(`it goes ${round(nearest - face)} m through the wall`);
  // By forces it turns round its rear wheels, as the formula does not, and may pass beside it.
  if (!at.length && !(loose && leaves)) failures.push('it does not reach the wall');
  else if (!loose && !leaves && slides && slid < WALL_MARGIN.slide) failures.push(`it does not slide along the wall: ${round(slid)} m`);
  return { passed: failures.length === 0, failures, figures: { short_of_wall_m: round(face - nearest), slid_m: round(slid), off_m: round(off), gain_mps: round(gain) } };
}

// By forces. Whole, the figures of criteria 2 and 5 within SHARE of the game's. With a
// side gone these are only a floor: passing does not mean that it pulls as the game does.
// docs/scrap-arena/unreal-trial-window-2.md says which limits came before the first run
// in Unreal and which after it.
const PROMISED = { go: ['top_mps', 'to_top_s'], brake: ['stop_m'], left: ['turned_deg', 'moved_m'], right: ['turned_deg', 'moved_m'] };
const FORCES = { pull_deg: 15, steer_deg: 3, moved_m: 3, least_speed: 0.5, skid_m: 0.5, height_m: 0.05, sunk_m: 0.3, lean_deg: 15 };

export function byForces(run, reference, scenario, result) {
  const failures = [...gaps(run, scenario), ...gaps(reference, scenario).map((why) => `reference: ${why}`)];
  if (failures.length) return { passed: false, failures };
  const ours = figures(run), game = figures(reference);
  const side = { left: 1, right: -1 }[scenario.lose];
  const goes = (phase) => {
    const got = ours[phase]?.moved_m, wanted = game[phase]?.moved_m;
    if (wanted !== undefined && !(got >= wanted * FORCES.least_speed)) failures.push(`${phase}: it goes only ${got} m, Godot ${wanted}`);
  };
  if (!(result.lean_deg <= FORCES.lean_deg)) failures.push(`it leans ${result.lean_deg} degrees`);
  // Without one side's wheels it stands lower, on its hull.
  const low = side ? -FORCES.sunk_m : -FORCES.height_m;
  if (!(result.off_ground_m >= low && result.off_ground_m <= FORCES.height_m)) failures.push(`it ends ${result.off_ground_m} m off the ground`);
  if (!scenario.lose) {
    for (const [phase, names] of Object.entries(PROMISED)) {
      for (const name of names) {
        const value = game[phase]?.[name], got = ours[phase]?.[name];
        if (value === undefined) continue;
        const limit = Math.max(Math.abs(value) * SHARE, LEAST[name.split('_').at(-1)]);
        if (!(Math.abs(got - value) <= limit)) failures.push(`${phase}.${name} is ${got}, Godot ${value}`);
      }
    }
  } else if (scenario.lose === 'all') {
    if (!(ours.go.moved_m <= FORCES.skid_m)) failures.push(`without wheels it goes ${ours.go.moved_m} m`);
  } else if (scenario.name === 'lost-held') {
    if (!(ours.go.turned_deg * side <= -FORCES.steer_deg)) failures.push(`it cannot be steered away: ${ours.go.turned_deg} degrees`);
    if (!(ours.go.moved_m >= FORCES.moved_m)) failures.push(`it goes only ${ours.go.moved_m} m`);
  } else {
    const phase = ours.after ? 'after' : 'go';
    if (!(ours[phase].turned_deg * side >= FORCES.pull_deg)) failures.push(`${phase}: it does not pull to the ${scenario.lose}: ${ours[phase].turned_deg} degrees`);
    goes(phase);
    goes('back');
    const top = ours[phase].top_mps, wanted = game[phase].top_mps;
    if (!(top >= wanted * FORCES.least_speed && top <= wanted * (1 + SHARE))) failures.push(`${phase}: ${top} m/s, Godot ${wanted}`);
  }
  if (ours.rest && !(ours.rest.drift_mps < STILL_MPS)) failures.push(`rest: not still, ${ours.rest.drift_mps} m/s`);
  return { passed: failures.length === 0, failures, figures: ours, reference: game };
}

/** Whether the result is of the run that was asked for, and that one finished. */
export function whose(result, name, way) {
  const failures = [];
  if (result.finished !== true || result.scenario !== name) failures.push('result.json does not say that it finished');
  if (result.drive !== way) failures.push(`it drove by ${result.drive}, not by ${way}`);
  return failures;
}

/** What is wrong with the height it ends at: its lowest cube stands on the ground. */
export function standing(result) {
  return Math.abs(result.off_ground_m) <= 0.01 ? [] : [`it ends ${result.off_ground_m} m off the ground`];
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [runFolder, referenceFolder, name, way] = process.argv.slice(2);
  let answer;
  try {
    const all = JSON.parse(readFileSync(join(dirname(fileURLToPath(import.meta.url)), '../scenarios.json'), 'utf8'));
    const scenario = all.scenarios.find((s) => s.name === name);
    if (!scenario) throw new Error(`no scenario ${name}`);
    const load = (folder) => parseFrames(readFileSync(join(folder, 'frames.csv'), 'utf8'));
    const result = JSON.parse(readFileSync(join(runFolder, 'result.json'), 'utf8'));
    const run = load(runFolder);
    if (scenario.wall) {
      const missing = gaps(run, scenario);
      answer = missing.length ? { passed: false, failures: missing } : againstWall(run, result.hull_m, { loose: result.drive === 'forces', slides: scenario.slides, leaves: scenario.leaves });
    } else if (result.drive === 'forces') answer = byForces(run, load(referenceFolder), scenario, result);
    else answer = compare(run, load(referenceFolder), scenario);
    answer.failures.push(...whose(result, name, way));
    if (result.drive !== 'forces') answer.failures.push(...standing(result));
    answer.passed = answer.failures.length === 0;
  } catch (error) {
    answer = { passed: false, failures: [error.message] };
  }
  console.log(JSON.stringify(answer));
  process.exitCode = answer.passed ? 0 : 1;
}
