// Says whether the building falls otherwise when its pieces get a tiny push to one side:
//   node tools/check-nudge.mjs <folder> ...        the eight runs of run.ps1 -Stage nudge
// Prints { passed, outcome, failures, figures }. It passed when it could be concluded: what
// the outcome is does not count. The sizes of the push and the limits were written before the
// code and before any run, in a comment on pull request #471, and do not change after one.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { SUPPORTS } from './check-demolition.mjs';

/** In mm/s, over 0 to the east, in the order they are played. */
export const NUDGES = [0, 0.01, -0.1, 1, -0.01, 0.1, -1, 0];
/** What window 4's building took on each support, and how near to that is right. */
export const USUAL_SHELLS = [4, 13, 6, 4, 9, 5, 4, 3, 6, 4, 3, 3];
const SHELLS_OFF = 1;
const DROP = 3.5;
const FLOORS = ['Bay0Floor', 'Bay1Floor'];

/** Why this fall is not window 4's; empty when it is. */
function whyWrong(run) {
  const why = [];
  SUPPORTS.forEach((support, i) => {
    const cut = run.cuts?.[i];
    if (cut?.support !== support || cut.down !== true || !(Math.abs(cut.shots - USUAL_SHELLS[i]) <= SHELLS_OFF)) why.push(`${support} took ${cut?.shots} shells, ${USUAL_SHELLS[i]} usual`);
  });
  for (const floor of FLOORS) {
    const drop = run.drops?.find((each) => each.floor === floor)?.floor_drop_m;
    if (!(drop >= DROP)) why.push(`${floor} came down ${drop} m, ${DROP} wanted`);
  }
  return why;
}

export function checkNudges(runs) {
  const failures = [];
  const sorted = (values) => JSON.stringify([...values].sort((a, b) => a - b));
  const given = runs.map((run) => run.nudge_mm_s);
  if (sorted(given) !== sorted(NUDGES)) failures.push(`pushes of ${given.join(', ')} mm/s, planned ${NUDGES.join(', ')}`);
  // Half a second after it let go. A push that never reached the physics leaves it where it was.
  const place = (run) => run.falls?.[0]?.soon_at_m;
  const plain = runs.filter((run) => run.nudge_mm_s === 0).map((run) => JSON.stringify(place(run)));
  for (const run of runs) {
    const name = `${run.nudge_mm_s} mm/s`;
    if (run.scenario !== 'demolition' || run.finished !== true) failures.push(`${name}: not a demolition played to its end: ${run.failed || run.scenario}`);
    if (run.nudge_mm_s && !(run.nudged > 0)) failures.push(`${name}: no piece was pushed`);
    // The plan: all that the first fall sets loose, the floor too.
    else if (run.nudge_mm_s && run.nudged !== run.falls?.[0]?.fell?.length) failures.push(`${name}: ${run.nudged} pieces were pushed, ${run.falls?.[0]?.fell?.length} fell with the floor`);
    if (!Array.isArray(place(run))) failures.push(`${name}: it does not say where the floor was soon after`);
    else if (run.nudge_mm_s && plain.includes(JSON.stringify(place(run)))) failures.push(`${name}: the floor was where it is without a push, so the push did not reach it`);
    if (!run.nudge_mm_s && run.nudged !== 0) failures.push(`${name}: ${run.nudged} pieces were pushed`);
  }
  if (new Set(runs.filter((run) => run.nudge_mm_s).map((run) => run.nudged)).size > 1) failures.push('not the same number of pieces was pushed in every run');
  if (new Set(runs.map((run) => `${run.cuts?.[0]?.shots} ${run.falls?.[0]?.at_s}`)).size > 1) failures.push('the runs were not the same before the push');
  const figures = runs.map((run) => ({ nudge_mm_s: run.nudge_mm_s, nudged: run.nudged, soon_at_m: place(run), shells: run.cuts?.map((cut) => cut.shots).join(' '), drops_m: run.drops?.map((drop) => drop.floor_drop_m), wrong: whyWrong(run) }));
  if (figures.some((each) => each.nudge_mm_s === 0 && each.wrong.length)) failures.push('a run without a push is not as in window 4');
  if (failures.length) return { passed: false, outcome: 'not concluded', failures, figures };
  const did = figures.filter((each) => each.wrong.length).map((each) => Math.abs(each.nudge_mm_s));
  if (!did.length) return { passed: true, outcome: 'not sensitive', failures, figures };
  const smallest = Math.min(...did);
  return { passed: true, outcome: 'sensitive', smallest_mm_s: smallest, only_largest: smallest === Math.max(...NUDGES), failures, figures };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  let answer;
  try {
    answer = checkNudges(process.argv.slice(2).map((folder) => JSON.parse(readFileSync(join(folder, 'demolition.json'), 'utf8'))));
  } catch (error) {
    answer = { passed: false, outcome: 'not concluded', failures: [error.message] };
  }
  console.log(JSON.stringify(answer));
  process.exitCode = answer.passed ? 0 : 1;
}
