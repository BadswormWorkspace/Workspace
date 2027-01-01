// Checks what the round played by itself left in round.json (ScrapRound.h):
//   node tools/check-round.mjs <folder> <formula|forces>
// Prints { passed, failures, figures }; exit code 0 only when it passed. The
// figures wanted are the game's: GameData.h gives the same to rules-test.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// The turret has no slot on the vehicle: its worth is scrap.
const TURRET_SCRAP = 33;
// What the tank still gives once turret and cannon are off.
const WRECK_SCRAP = 63;
// It hangs at 2.25 m, on a ring of 0.5 m: without it, it comes down on the hull or
// further. So much at least is a fall.
const RESTS_BELOW = 1.85;
const near = (got, wanted, within) => Math.abs(got - wanted) <= within;

export function checkRound(round, way) {
  const failures = [];
  const expect = (ok, why) => { if (!ok) failures.push(why); };
  expect(round.scenario === 'round', `this is ${round.scenario}, not the round`);
  expect(round.drive === way, `it drove by ${round.drive}, not by ${way}`);
  if (round.finished !== true) return [...failures, `it stopped at ${round.failed || 'no step it names'}`];
  expect(round.fell?.includes('turret') && round.fell.includes('heavy_cannon'), `turret and cannon fell not together: ${round.fell}`);
  expect(round.rests_at_m <= RESTS_BELOW, `what fell rests ${round.rests_at_m} m up`);
  expect(round.deepest_m >= 0, `a loose piece went below the ground, to ${round.deepest_m} m`);
  expect(round.cannons === 1, `${round.cannons} cannons collected`);
  expect(round.scrap >= TURRET_SCRAP, `${round.scrap} scrap for the turret, ${TURRET_SCRAP} wanted`);
  expect(round.mounted === true, 'the cannon was not mounted');
  expect(near(round.before?.kg, 320, 0.01) && near(round.after?.kg, 432.5, 0.01), `from ${round.before?.kg} to ${round.after?.kg} kg, 320 and 432.5 wanted`);
  expect(near(round.before?.top_mps, 14, 0.01) && near(round.after?.top_mps, 11.65, 0.01), `from ${round.before?.top_mps} to ${round.after?.top_mps} m/s, 14 and 11.65 wanted`);
  expect(round.guns === 1, `${round.guns} light guns given back`);
  expect(round.cannons_left === 0, 'the cannon is mounted and still in store: it is there twice');
  expect(round.wreck?.parts.length === 0, `the killed tank leaves parts: ${round.wreck?.parts}`);
  expect(round.wreck?.scrap > 0 && round.wreck.scrap <= WRECK_SCRAP, `the wreck gives ${round.wreck?.scrap} scrap, at most ${WRECK_SCRAP} wanted`);
  return failures;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [folder, way] = process.argv.slice(2);
  let answer;
  try {
    const round = JSON.parse(readFileSync(join(folder, 'round.json'), 'utf8'));
    const failures = checkRound(round, way);
    answer = { passed: failures.length === 0, failures, figures: round };
  } catch (error) {
    answer = { passed: false, failures: [error.message] };
  }
  console.log(JSON.stringify(answer));
  process.exitCode = answer.passed ? 0 : 1;
}
