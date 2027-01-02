import assert from 'node:assert/strict';
import { test } from 'node:test';
import { checkCrowd } from '../check-crowd.mjs';

const place = { driven_m: 200, hits: 5, lost: 1, seen_percent: 99.5, farthest_m: 74, lowest_m: -0.05, highest_m: 0.4 };
const good = (count = 16) => ({ scenario: 'crowd', count, finished: true, vehicles: Array.from({ length: count }, () => ({ ...place })) });
const failing = (change, why) => {
  const run = good();
  change(run);
  assert.match(checkCrowd(run).join('; '), why);
};

test('a good minute passes', () => assert.deepEqual(checkCrowd(good()), []));

test('each limit is held, and says which vehicle', () => {
  failing((run) => { run.vehicles[1].driven_m = 29; }, /vehicle 2 drove 29 m, 30 wanted/);
  failing((run) => { run.vehicles[0].hits = 0; }, /vehicle 1 was never hit/);
  failing((run) => { run.vehicles[15].seen_percent = 90; }, /vehicle 16 was in sight for 90% of the time, 95 wanted/);
  failing((run) => { run.vehicles[2].farthest_m = 81; }, /vehicle 3 was 81 m from the camera, 80 at most/);
  failing((run) => { run.vehicles[2].lowest_m = -0.6; }, /vehicle 3 went into the ground/);
  failing((run) => { run.vehicles[2].highest_m = 3.1; }, /vehicle 3 went up to 3.1 m/);
});

test('near and in sight is asked of sixteen, not of more', () => {
  const run = good(32);
  run.vehicles[2].farthest_m = 112;
  run.vehicles[2].seen_percent = 80;
  assert.deepEqual(checkCrowd(run), []);
});

test('a number that is missing is no pass', () => {
  for (const name of Object.keys(place).filter((each) => each !== 'lost')) failing((run) => { delete run.vehicles[4][name]; }, /vehicle 5/);
  failing((run) => { run.vehicles.pop(); }, /15 vehicles, not 16/);
  failing((run) => { run.scenario = 'demolition'; }, /not the crowd/);
  failing((run) => { run.finished = false; }, /did not play to its end/);
  assert.notDeepEqual(checkCrowd({}), []);
});
