// Checks what the first scene played by itself left in first-scene.json (ScrapFirstRun.h):
//   node tools/check-first-scene.mjs <folder> <formula|forces>
// Prints { passed, failures, figures }; exit code 0 only when it passed. What it waits for is in
// docs/scrap-arena/unreal-first-scene-data.md (#533) and GameData.h.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const PICKUP_RADIUS = 2.5;
const NOTICE_SECONDS = 3;
// A frame or two, and where the vehicle settles on its wheels.
const LATE = 0.1;
const SETTLES = 0.2;
// Up and round, in degrees: behind the player's left shoulder (ScrapGameMode.cpp).
const SUN = [-42, 35];
// The gunner's seat, in metres (docs/scrap-arena/first-person-design.md): how much the crosshair's
// point may move when the view changes, and the eye over the machine and to the left.
const SAME_POINT = 0.1;
const SEAT_FROM_AXIS = 1;
const SEAT_OFF = 0.1;

export function checkFirstScene(run, way) {
  const failures = [];
  const expect = (ok, why) => { if (!ok) failures.push(why); };
  if (run.finished !== true) return [`it stopped at ${run.failed || 'no step it names'}`];
  expect(run.scenario === 'first-scene', `this is ${run.scenario}, not the first scene`);
  expect(run.drive === way, `it drove by ${run.drive}, not by ${way}`);
  expect(run.start?.step === 'cut' && run.start.why === 'nothing' && run.start.tank_cubes > 0 && run.start.loose === 0, `at the start: ${JSON.stringify(run.start)}`);
  expect(SUN.every((wanted, at) => Math.abs(run.sun?.[at] - wanted) < 1), `the sun points to ${run.sun}, not to ${SUN}`);
  expect(run.seat?.in === true && run.seat.out === true, `into the gunner's seat and back: ${JSON.stringify(run.seat)}`);
  for (const [name, when] of [['moved_m', 'into the seat'], ['back_moved_m', 'back']]) {
    expect(run.seat?.[name] < SAME_POINT, `going ${when} moved the crosshair's point by ${run.seat?.[name]} m, ${SAME_POINT} at most`);
  }
  for (const [name, where] of [['over_top_m', 'over the machine'], ['aside_m', 'to the left']]) {
    expect(Math.abs(run.seat?.[name] - SEAT_FROM_AXIS) <= SEAT_OFF, `the eye is ${run.seat?.[name]} m ${where}, ${SEAT_FROM_AXIS} wanted`);
  }
  expect(run.too_near?.reach === 'low' && run.too_near.shots === 0, `the ground in front of it is not out of reach: ${JSON.stringify(run.too_near)}`);
  expect(run.cut?.step === 'collect' && run.cut.shells > 0, `fired at the ring: ${JSON.stringify(run.cut)}`);
  expect(run.collected?.step === 'done', `the turret was not collected: ${JSON.stringify(run.collected)}`);
  expect(run.collected?.away_m <= PICKUP_RADIUS + 0.01, `collected from ${run.collected?.away_m} m, ${PICKUP_RADIUS} at most`);
  expect(run.collected?.enter_at_once === false, 'Enter played again at once, over the notice');
  expect(run.done?.after_s >= NOTICE_SECONDS - 0.02 && run.done.after_s <= NOTICE_SECONDS + LATE, `it could be played again after ${run.done?.after_s} s, ${NOTICE_SECONDS} wanted`);
  expect(run.done?.enter === true, 'Enter did not play again after the turret was collected');
  expect(run.core?.step === 'failed' && run.core.why === 'core_first' && run.core.shells > 0, `fired at the core: ${JSON.stringify(run.core)}`);
  expect(run.failed_enter === true, 'Enter did not play again after the core went');
  for (const name of ['again_1', 'again_2']) {
    const now = run[name];
    if (!now) { failures.push(`${name}: not noted`); continue; }
    expect(now.step === 'cut' && now.why === 'nothing', `${name}: in ${now.step}, because of ${now.why}`);
    expect(now.tank_cubes === run.start?.tank_cubes, `${name}: the tank has ${now.tank_cubes} cubes, ${run.start?.tank_cubes} at the start`);
    expect(now.loose === 0, `${name}: ${now.loose} loose pieces are left`);
    expect(now.from_start_m <= SETTLES, `${name}: the vehicle is ${now.from_start_m} m from its start`);
  }
  const names = (run.events ?? []).map(([name]) => name);
  const first = names.slice(0, names.indexOf('restarted'));
  const second = names.slice(first.length + 1);
  const inOrder = (all, wanted) => wanted.every((name, at) => all.includes(name) && (at === 0 || all.indexOf(wanted[at - 1]) < all.indexOf(name)));
  expect(inOrder(first, ['shot_fired', 'shell_landed', 'cubes_broken', 'tank_core_gone', 'turret_off']) && !first.includes('turret_collected'), `the events until the core went: ${first}`);
  expect(inOrder(second, ['shot_fired', 'shell_landed', 'cubes_broken', 'turret_off', 'turret_collected', 'restarted']) && !second.includes('tank_core_gone'), `the events until it was collected: ${second}`);
  return failures;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [folder, way] = process.argv.slice(2);
  let answer;
  try {
    const run = JSON.parse(readFileSync(join(folder, 'first-scene.json'), 'utf8'));
    const failures = checkFirstScene(run, way);
    answer = { passed: failures.length === 0, failures, figures: run };
  } catch (error) {
    answer = { passed: false, failures: [error.message] };
  }
  console.log(JSON.stringify(answer));
  process.exitCode = answer.passed ? 0 : 1;
}
