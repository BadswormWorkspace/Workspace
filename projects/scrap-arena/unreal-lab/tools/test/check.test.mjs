import assert from 'node:assert/strict';
import { test } from 'node:test';
import { compare, figures, parseFrames } from '../check.mjs';

const dt = 1 / 60;
// Drives by plain sums: [phase, frames, speed(t in s), turn rate]. Game axes: ahead is -z.
function drive(phases) {
  const frames = [];
  let x = 0, z = 0, yaw = 0;
  for (const [phase, count, speed, turn = 0] of phases) {
    for (let i = 0; i < count; i++) {
      yaw += turn * dt;
      const v = speed((i + 1) * dt);
      x += -Math.sin(yaw) * v * dt;
      z += -Math.cos(yaw) * v * dt;
      frames.push({ frame: frames.length, phase, x, z, yaw });
    }
  }
  return frames;
}
const settle = ['settle', 60, () => 0];
const go = ['go', 180, (t) => Math.min(7 * t, 14)];
const brake = ['brake', 60, (t) => Math.max(14 - 22 * t, -2)];
const rest = (v = 0) => ['rest', 720, () => v];
const scenario = { name: 'whole', phases: [{ name: 'settle', frames: 60 }, { name: 'go', frames: 180 }, { name: 'brake', frames: 60 }, { name: 'rest', frames: 720 }] };
const whole = drive([settle, go, brake, rest()]);

test('measures the top speed, the time to it and the distance to stop', () => {
  const f = figures(whole);
  assert.ok(Math.abs(f.go.top_mps - 14) < 0.01);
  assert.ok(Math.abs(f.go.to_top_s - 1.9) < 0.05, `${f.go.to_top_s}`); // to 95% of it
  assert.ok(Math.abs(f.brake.stop_m - 4.45) < 0.2, `${f.brake.stop_m}`);
  assert.equal(f.rest.drift_mps, 0);
});

test('a turn to the left is positive, across half a turn too', () => {
  const f = figures(drive([settle, ['left', 180, () => 5, 1.5]]));
  assert.ok(Math.abs(f.left.turned_deg - 4.5 * 180 / Math.PI) < 0.01);
  const wrapped = drive([['left', 180, () => 5, 1.5]]).map((r) => ({ ...r, yaw: Math.atan2(Math.sin(r.yaw), Math.cos(r.yaw)) }));
  assert.ok(Math.abs(figures(wrapped).left.turned_deg - 4.5 * 180 / Math.PI) < 1.5);
});

test('the same drive passes', () => {
  assert.deepEqual(compare(whole, whole, scenario).failures, []);
});

test('a slower vehicle, a longer stop and a wrong turn fail', () => {
  const slow = drive([settle, ['go', 180, (t) => Math.min(7 * t, 12)], brake, rest()]);
  assert.ok(compare(slow, whole, scenario).failures.some((f) => f.startsWith('go.top_mps')));
  const long = drive([settle, go, ['brake', 60, (t) => Math.max(14 - 15 * t, -1)], rest()]);
  assert.ok(compare(long, whole, scenario).failures.some((f) => f.startsWith('brake.stop_m')));
  const bent = drive([settle, [...go, 0.05], brake, rest()]);
  assert.ok(compare(bent, whole, scenario).failures.some((f) => f.startsWith('go.turned_deg')));
});

test('still means under 0.05 m/s in the last ten seconds, whatever Godot does', () => {
  const creeping = drive([settle, go, brake, rest(0.06)]);
  assert.ok(compare(creeping, creeping, scenario).failures.some((f) => f.includes('still')));
  assert.deepEqual(compare(drive([settle, go, brake, rest(0.04)]), drive([settle, go, brake, rest(0.04)]), scenario).failures, []);
});

test('a single jump counts as movement', () => {
  const jumped = whole.map((r) => (r.frame > 900 ? { ...r, x: r.x + 0.01 } : r));
  assert.ok(compare(jumped, whole, scenario).failures.some((f) => f.includes('still')));
});

test('a run cut short, out of order or without numbers fails', () => {
  assert.ok(compare(whole.slice(0, -1), whole, scenario).failures.some((f) => f.includes('frames')));
  assert.ok(compare([], whole, scenario).failures.some((f) => f.includes('frames')));
  assert.ok(compare(whole, whole.slice(0, 50), scenario).failures.some((f) => f.includes('reference')));
  const mixed = whole.map((r) => (r.frame === 70 ? { ...r, phase: 'brake' } : r));
  assert.ok(compare(mixed, whole, scenario).failures.some((f) => f.includes('phase')));
  const broken = whole.map((r) => (r.frame === 70 ? { ...r, x: NaN } : r));
  assert.ok(compare(broken, whole, scenario).failures.some((f) => f.includes('number')));
});

test('reads the file both games write', () => {
  assert.deepEqual(parseFrames('frame,phase,x_m,z_m,yaw_rad\r\n0,go,1.5,-2,0.1\r\n'), [{ frame: 0, phase: 'go', x: 1.5, z: -2, yaw: 0.1 }]);
  assert.throws(() => parseFrames('frame,phase\n0,go\n'), /columns/);
});
