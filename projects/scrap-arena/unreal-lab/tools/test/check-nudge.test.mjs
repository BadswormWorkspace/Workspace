import assert from 'node:assert/strict';
import { test } from 'node:test';
import { SUPPORTS } from '../check-demolition.mjs';
import { NUDGES, USUAL_SHELLS, checkNudges } from '../check-nudge.mjs';

/** The floor and what falls with it, the floor among them. */
const FELL = ['Bay0Floor', ...Array.from({ length: 13 }, (_, i) => `Bay0Piece${i}`)];
const run = (nudge, change = () => {}) => {
  const made = {
    scenario: 'demolition', finished: true, failed: '', nudge_mm_s: nudge, nudged: nudge ? 14 : 0,
    cuts: SUPPORTS.map((support, i) => ({ support, shots: USUAL_SHELLS[i], down: true })),
    falls: [{ floor: 'Bay0Floor', at_s: 12.3, fell: FELL, soon_at_m: [-40 + nudge * 0.0005, 3.2, -35] }, { floor: 'Bay1Floor', at_s: 67.35 }],
    drops: [{ floor: 'Bay0Floor', floor_drop_m: 3.64 }, { floor: 'Bay1Floor', floor_drop_m: 3.78 }],
  };
  change(made);
  return made;
};
/** All eight, each wrong whose nudge is named. */
const all = (...wrong) => NUDGES.map((nudge) => run(nudge, (made) => { if (wrong.includes(nudge)) made.drops[0].floor_drop_m = 1.73; }));

test('the plan: two without a push, and three sizes each way', () => {
  assert.deepEqual([...NUDGES].sort((a, b) => a - b), [-1, -0.1, -0.01, 0, 0, 0.01, 0.1, 1]);
});

test('all right: the fall does not change with pushes this small', () => {
  const answer = checkNudges(all());
  assert.equal(answer.outcome, 'not sensitive');
  assert.deepEqual(answer.failures, []);
});

test('one wrong with a push is enough, and the smallest push that did it is named', () => {
  assert.equal(checkNudges(all(0.1)).outcome, 'sensitive');
  assert.equal(checkNudges(all(1, -0.1)).smallest_mm_s, 0.1);
  assert.equal(checkNudges(all(1, -0.1)).only_largest, false);
  assert.equal(checkNudges(all(-1)).only_largest, true);
});

test('a run without a push that is wrong: not concluded, whatever the others did', () => {
  const runs = all(0.1);
  runs[NUDGES.indexOf(0)].cuts[1].shots = 7;
  const answer = checkNudges(runs);
  assert.equal(answer.outcome, 'not concluded');
  assert.match(answer.failures.join(), /without a push/);
});

test('one shell more or less is right, two are not; 3.5 m is right, less is not', () => {
  const only = (change) => checkNudges(NUDGES.map((nudge) => run(nudge, nudge === 1 ? change : undefined))).outcome;
  assert.equal(only((made) => { made.cuts[11].shots = 2; }), 'not sensitive');
  assert.equal(only((made) => { made.cuts[11].shots = 5; }), 'sensitive');
  assert.equal(only((made) => { made.drops[1].floor_drop_m = 3.5; }), 'not sensitive');
  assert.equal(only((made) => { made.drops[1].floor_drop_m = 3.49; }), 'sensitive');
});

test('what was not played as planned is not concluded', () => {
  const broken = (change) => { const runs = all(); change(runs); return checkNudges(runs); };
  const at = NUDGES.indexOf(0.01);
  assert.equal(broken((runs) => runs.pop()).outcome, 'not concluded');
  // The push never reached a piece, or reached one without being asked to.
  assert.match(broken((runs) => { runs[at].nudged = 0; }).failures.join(), /0.01 mm\/s: no piece was pushed/);
  assert.equal(broken((runs) => { runs[NUDGES.indexOf(0)].nudged = 3; }).outcome, 'not concluded');
  // Not as many pieces as in the other runs.
  assert.match(broken((runs) => { runs[at].nudged = 2; }).failures.join(), /not the same number of pieces/);
  assert.equal(broken((runs) => { delete runs[at].nudge_mm_s; }).outcome, 'not concluded');
  assert.equal(broken((runs) => { runs[at].finished = false; }).outcome, 'not concluded');
  assert.equal(broken((runs) => { runs[at].scenario = 'ground-gone'; }).outcome, 'not concluded');
  // Until the push all is the same: if not, something else changed.
  assert.match(broken((runs) => { runs[at].falls[0].at_s = 11.3; }).failures.join(), /before the push/);
  assert.match(broken((runs) => { runs[at].cuts[0].shots = 5; }).failures.join(), /before the push/);
});

test('every piece that falls with the floor gets the push, not only some', () => {
  // The same too few in every run: comparing the runs alone would not show it.
  const runs = all();
  for (const each of runs) if (each.nudge_mm_s) each.nudged = 5;
  const answer = checkNudges(runs);
  assert.equal(answer.outcome, 'not concluded');
  assert.match(answer.failures.join(), /0.01 mm\/s: 5 pieces were pushed, 14 fell with the floor/);
  delete runs[1].falls[0].fell;
  assert.match(checkNudges(runs).failures.join(), /undefined fell with the floor/);
});

test('a push that moved nothing is not taken for a fall that does not change', () => {
  const runs = all();
  runs[NUDGES.indexOf(0.01)].falls[0].soon_at_m = [...runs[0].falls[0].soon_at_m];
  const answer = checkNudges(runs);
  assert.equal(answer.outcome, 'not concluded');
  assert.match(answer.failures.join(), /0.01 mm\/s: the floor was where it is without a push/);
  delete runs[NUDGES.indexOf(0.01)].falls[0].soon_at_m;
  assert.match(checkNudges(runs).failures.join(), /0.01 mm\/s: it does not say where the floor was/);
});

test('a support that was not cut is not right', () => {
  const runs = all();
  runs[NUDGES.indexOf(1)].cuts[5].down = false;
  assert.equal(checkNudges(runs).outcome, 'sensitive');
});
