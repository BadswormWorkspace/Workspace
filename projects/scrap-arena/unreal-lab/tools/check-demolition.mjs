// Checks what the building that falls by itself left in demolition.json (ScrapDemolition.h):
//   node tools/check-demolition.mjs <folder> ...          each run, and that they agree
//   node tools/check-demolition.mjs --timed <folder>      the run, and how long its frames took
// The control, where the whole ground storey goes at once, is judged by the same limits.
// Prints { passed, failures, figures }; exit code 0 only when it passed. The limits are
// criteria 7 and 8 of docs/scrap-arena/unreal-trial-proposal.md.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const REST_SECONDS = 10;
const WITHIN_PERCENT = 95;
// The middle of a cube that lies flat is 0.25 m up, and of one on a corner higher. The
// physics lets bodies sink a little into each other.
const LOWEST = 0.2;
// Written after window 4, whose building sagged by about 0.25 m and passed, and before any
// new run. The ground storey is 4.5 m high: two thirds of it, as the average over the cubes
// of a floor and over those of the roof above it. A floor that only tips forwards, its back
// still up, cannot reach it.
const DROP = 3;
const GROUND_STANDING = 50; // percent of the cubes the ground storey was built with
// In the order of PlanDemolition: each is shot away down to about a metre from the ground.
export const SUPPORTS = [
  ...['PillarFrontRight', 'PillarFrontLeft', 'PillarBackLeft', 'PillarBackRight'].map((name) => `Bay0Ground${name}`),
  ...['PillarFrontLeft', 'PillarFrontRight', 'WallRight1', 'WallRight0', 'PillarBackRight', 'WallBack1', 'WallBack0', 'PillarBackLeft'].map((name) => `Bay1Ground${name}`),
];
const FLOORS = ['Bay0Floor', 'Bay1Floor'];

export function checkDemolition(run) {
  const failures = [];
  const expect = (ok, why) => { if (!ok) failures.push(why); };
  const control = run.scenario === 'ground-gone';
  expect(control || run.scenario === 'demolition', `this is ${run.scenario}, not the demolition`);
  if (run.finished !== true) failures.push(`it stopped: ${run.failed || 'it does not say why'}`);
  expect(run.fell_untouched === 0, `${run.fell_untouched} pieces fell before the first shell`);
  const cuts = run.cuts ?? [];
  const falls = run.falls ?? [];
  const wanted = control ? [] : SUPPORTS;
  expect(cuts.length === wanted.length && wanted.every((support, i) => cuts[i].support === support), `cut: ${cuts.map((cut) => cut.support)}`);
  expect(falls.length === FLOORS.length && FLOORS.every((floor, i) => falls[i].floor === floor), `fell: ${falls.map((fall) => fall.floor)}`);
  for (const fall of falls) {
    expect(fall.rests === true && fall.rest_s <= REST_SECONDS, `${fall.floor} was at rest after ${fall.rest_s} s, ${REST_SECONDS} wanted`);
    expect(fall.timed_out === 0, `${fall.timed_out} pieces of ${fall.floor} were stopped by the time limit, not at rest`);
    expect(control || fall.leans !== 'flat', `${fall.floor} fell flat, not towards what was cut`);
  }
  expect(run.lowest_m >= LOWEST, `a cube went into the ground: its middle ${run.lowest_m} m up`);
  expect(run.upstairs_standing === 0, `${run.upstairs_standing} pieces still stand above`);
  for (const floor of FLOORS) {
    const drop = run.drops?.find((each) => each.floor === floor);
    expect(drop?.floor_drop_m >= DROP, `${floor} came down ${drop?.floor_drop_m} m, ${DROP} wanted`);
    expect(drop?.roof_drop_m >= DROP, `the roof over ${floor} came down ${drop?.roof_drop_m} m, ${DROP} wanted`);
  }
  expect(run.ground_standing_percent <= GROUND_STANDING, `${run.ground_standing_percent}% of the ground storey's cubes still stand, ${GROUND_STANDING} at most`);
  return failures;
}

/** The same supports with as many shells, and the same pieces falling the same way. */
export function compareDemolitions(runs) {
  const failures = [];
  const what = {
    shells: (run) => run.cuts?.map((cut) => `${cut.support} ${cut.shots} ${cut.down}`),
    'pieces that fell': (run) => run.falls?.map((fall) => [...fall.fell].sort()),
    'side that fell first': (run) => run.falls?.map((fall) => fall.leans),
  };
  for (const [name, of] of Object.entries(what)) {
    const seen = new Set(runs.map((run) => JSON.stringify(of(run))));
    if (seen.size > 1) failures.push(`${name} not the same in every run: ${[...seen].join(' / ')}`);
  }
  return failures;
}

export function checkTimes(run) {
  const { count, within_percent: within, worst_ms: worst } = run.frames ?? {};
  if (!(count > 0) || !(run.falling_frames?.count > 0)) return ['no frame was timed'];
  return within >= WITHIN_PERCENT ? [] : [`${within}% of the frames within a sixtieth of a second, ${WITHIN_PERCENT} wanted; the worst took ${worst} ms`];
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const timed = process.argv[2] === '--timed';
  const folders = process.argv.slice(timed ? 3 : 2);
  let answer;
  try {
    if (!folders.length) throw new Error('no run to check');
    const runs = folders.map((folder) => JSON.parse(readFileSync(join(folder, 'demolition.json'), 'utf8')));
    const failures = runs.flatMap((run, i) => [...checkDemolition(run), ...(timed ? checkTimes(run) : [])].map((why) => (runs.length > 1 ? `run ${i + 1}: ${why}` : why)));
    failures.push(...compareDemolitions(runs));
    answer = { passed: failures.length === 0, failures, figures: runs.length === 1 ? runs[0] : runs };
  } catch (error) {
    answer = { passed: false, failures: [error.message] };
  }
  console.log(JSON.stringify(answer));
  process.exitCode = answer.passed ? 0 : 1;
}
