import assert from 'node:assert/strict';
import { test } from 'node:test';
import { SUPPORTS, checkDemolition, checkTimes, compareDemolitions } from '../check-demolition.mjs';

const cut = (support) => ({ support, shots: 14, down: true, floor_stands: false });
const fall = (floor, leans) => ({ floor, fell: [floor, 'Bay0RoofFront'], leans, lean_deg: 9, rests: true, rest_s: 6.1, timed_out: 0 });
const drop = (floor) => ({ floor, floor_drop_m: 4.1, roof_drop_m: 3.8 });
const good = () => ({
  scenario: 'demolition', failed: '', finished: true, fell_untouched: 0, lowest_m: 0.24, most_loose: 60, upstairs_standing: 0, ground_standing_percent: 30,
  cuts: SUPPORTS.map(cut),
  falls: [fall('Bay0Floor', 'front'), fall('Bay1Floor', 'right')],
  drops: [drop('Bay0Floor'), drop('Bay1Floor')],
  frames: { count: 2000, within_percent: 99.1, p95_ms: 9, worst_ms: 31 }, falling_frames: { count: 700, within_percent: 97, p95_ms: 12, worst_ms: 31 },
});
const failing = (change, pattern) => {
  const run = good();
  change(run);
  assert.match(checkDemolition(run).join('; '), pattern);
};

test('a building that falls as it should passes', () => assert.deepEqual(checkDemolition(good()), []));

test('a run that stops says why, and an empty one does not pass', () => {
  failing((run) => { run.finished = false; run.failed = 'a support was not cut'; }, /stopped: a support/);
  assert.notDeepEqual(checkDemolition({}), []);
  assert.notDeepEqual(checkDemolition({ ...good(), cuts: [], falls: [] }), []);
});

test('every support is shot at, in order, and both floors fall', () => {
  failing((run) => { run.fell_untouched = 2; }, /before the first shell/);
  failing((run) => { run.cuts.pop(); }, /cut:/);
  failing((run) => { run.falls.pop(); }, /fell: Bay0Floor$/);
  failing((run) => { run.falls[0].leans = 'flat'; }, /flat/);
  failing((run) => { run.upstairs_standing = 1; }, /still stand above/);
});

test('the control cuts nothing, may fall flat, and has to come down as far', () => {
  const control = () => ({ ...good(), scenario: 'ground-gone', cuts: [], falls: [fall('Bay0Floor', 'flat'), fall('Bay1Floor', 'flat')], ground_standing_percent: 0 });
  assert.deepEqual(checkDemolition(control()), []);
  assert.match(checkDemolition({ ...control(), drops: [{ ...drop('Bay0Floor'), floor_drop_m: 1 }, drop('Bay1Floor')] }).join(), /Bay0Floor came down 1 m/);
  assert.match(checkDemolition({ ...control(), cuts: [cut('Bay0GroundPillarFrontRight')] }).join(), /cut:/);
  assert.match(checkDemolition({ ...good(), scenario: 'round' }).join(), /not the demolition/);
});

test('a building that only sags did not come down', () => {
  // Window 4: about 0.25 m at the middle of the floor, and the roof still up.
  failing((run) => { run.drops[0].floor_drop_m = 0.25; }, /Bay0Floor came down 0.25 m, 3 wanted/);
  failing((run) => { run.drops[1].roof_drop_m = 0.4; }, /roof over Bay1Floor came down 0.4 m, 3 wanted/);
  failing((run) => { run.ground_standing_percent = 80; }, /80% of the ground storey's cubes still stand, 50 at most/);
});

test('a run that does not say how far it came down does not pass', () => {
  failing((run) => { delete run.drops[0].floor_drop_m; }, /Bay0Floor came down undefined m/);
  failing((run) => { delete run.drops[0].roof_drop_m; }, /roof over Bay0Floor came down undefined m/);
  failing((run) => { delete run.drops; }, /Bay1Floor came down undefined m/);
  failing((run) => { delete run.ground_standing_percent; }, /undefined% of the ground storey/);
});

test('all lies still in time, above the ground', () => {
  failing((run) => { run.falls[1].rest_s = 10.5; }, /10.5 s/);
  failing((run) => { run.falls[1].rests = false; }, /at rest/);
  failing((run) => { run.falls[0].timed_out = 1; }, /time limit/);
  failing((run) => { run.lowest_m = 0.1; }, /into the ground/);
  failing((run) => { delete run.lowest_m; }, /into the ground/);
});

test('three runs agree on shells, pieces and side', () => {
  assert.deepEqual(compareDemolitions([good(), good(), good()]), []);
  const other = good();
  other.cuts[0].shots = 4;
  assert.match(compareDemolitions([good(), other]).join(), /shells/);
  const way = good();
  way.falls[1].leans = 'front';
  assert.match(compareDemolitions([good(), good(), way]).join(), /side/);
  const more = good();
  more.falls[0].fell.push('Bay1RoofBack');
  assert.match(compareDemolitions([good(), more]).join(), /pieces/);
  const order = good();
  order.falls[0].fell.reverse();
  assert.deepEqual(compareDemolitions([good(), order]), []);
});

test('95 frames in 100 are in time, and a run without frames does not pass', () => {
  assert.deepEqual(checkTimes(good()), []);
  assert.match(checkTimes({ ...good(), frames: { count: 100, within_percent: 94.9, worst_ms: 80 } }).join(), /94.9%.*80 ms/);
  assert.match(checkTimes({ ...good(), falling_frames: { count: 0 } }).join(), /no frame/);
  assert.match(checkTimes({}).join(), /no frame/);
});
