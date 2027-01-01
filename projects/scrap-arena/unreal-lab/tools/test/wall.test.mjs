import assert from 'node:assert/strict';
import { test } from 'node:test';
import { againstWall, standing, WALL } from '../check.mjs';

// A box 2 m wide and 4 m long, driven straight ahead from the start.
const hull = { low: [-1, -2], high: [1, 2] };
const angle = (WALL.turn_deg * Math.PI) / 180;
// Where its middle is when its nearest corner touches, straight ahead.
const touch = (WALL.ahead_m * Math.cos(angle) - 0.5 - Math.sin(angle) - 2 * Math.cos(angle)) / Math.cos(angle);
const path = (past, slide) =>
  Array.from({ length: 240 }, (_, i) => {
    const s = Math.min((i * 14) / 60, touch + past);
    const along = s < touch ? 0 : ((i * 14) / 60 - touch) * slide;
    return { frame: i, phase: i < 60 ? 'settle' : 'go', x: -along * Math.cos(angle), z: -(s + along * Math.sin(angle)), yaw: 0 };
  });

test('it touches the wall and slides along it', () => {
  assert.deepEqual(againstWall(path(0, 0.3), hull).failures, []);
});
test('a corner through the wall fails', () => {
  assert.match(againstWall(path(0.3, 0.3), hull).failures.join(), /through/);
});
test('stopping against it without sliding fails', () => {
  assert.match(againstWall(path(0, 0), hull).failures.join(), /slide/);
});
test('with its nose flat on the wall it need not slide', () => {
  assert.deepEqual(againstWall(path(0, 0), hull, false, false).failures, []);
});
test('being thrown off it fails', () => {
  const thrown = path(0, 0.3).map((f, i, all) => (i > 200 ? { ...f, z: f.z + 0.6 } : f));
  assert.match(againstWall(thrown, hull).failures.join(), /off the wall/);
});
test('gaining speed from the wall fails, unless it is a loose body', () => {
  const kicked = path(0, 0.3);
  for (let i = 201; i < 240; i++) kicked[i] = { ...kicked[i], x: kicked[i].x - ((i - 200) * 0.3) / 60 };
  assert.match(againstWall(kicked, hull).failures.join(), /gains/);
  assert.doesNotMatch(againstWall(kicked, hull, true).failures.join(), /gains/);
});
test('it must stand on its lowest cube at the end', () => {
  assert.deepEqual(standing({ off_ground_m: 0.001 }), []);
  assert.equal(standing({ off_ground_m: 0.5 }).length, 1);
  assert.equal(standing({}).length, 1);
});
test('never reaching it fails', () => {
  assert.match(againstWall(path(-1, 0.3).map((f) => ({ ...f, x: 0, z: f.z / 2 })), hull).failures.join(), /reach/);
});
