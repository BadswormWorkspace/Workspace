import assert from 'node:assert/strict';
import { test } from 'node:test';
import { byForces } from '../check.mjs';

const dt = 1 / 60;
function drive(phases) {
  const frames = [];
  let x = 0, z = 0, yaw = 0;
  for (const [phase, count, speed, turn = 0] of phases) {
    for (let i = 0; i < count; i++) {
      yaw += turn * dt;
      const v = speed((i + 1) * dt);
      x -= Math.sin(yaw) * v * dt;
      z -= Math.cos(yaw) * v * dt;
      frames.push({ frame: frames.length, phase, x, z, yaw });
    }
  }
  return frames;
}
const scenario = (name, lose, phases) => ({ name, lose, phases: phases.map(([p, frames]) => ({ name: p, frames })) });
const go = (top, turn = 0) => ['go', 180, (t) => Math.min(7 * t, top), turn];
const brake = (rate) => ['brake', 60, (t) => Math.max(14 - rate * t, 0)];
const rest = (v) => ['rest', 720, () => v];
const level = { off_ground_m: 0 };
const fails = (run, reference, s, result = level) => byForces(run, reference, s, result).failures.join('; ');

test('whole, it keeps to the speed, the time and the distance to stop', () => {
  const phases = [go(14), brake(22), rest(0)];
  const s = scenario('whole', '', phases);
  const game = drive(phases);
  assert.equal(fails(game, game, s), '');
  assert.match(fails(drive([go(12), brake(22), rest(0)]), game, s), /go\.top_mps/);
  assert.match(fails(drive([go(14), brake(15), rest(0)]), game, s), /brake\.stop_m/);
  assert.match(fails(drive([go(14), brake(22), rest(0.06)]), game, s), /still/);
  assert.match(fails(game, game, s, { off_ground_m: 0.3 }), /ground/);
  assert.match(fails(game.slice(0, -1), game, s), /frames/);
});
test('a turn that is too wide fails', () => {
  const s = scenario('turn', '', [go(14), ['left', 120]]);
  const turn = (rate) => drive([go(14), ['left', 120, () => 14, rate]]);
  assert.equal(fails(turn(0.5), turn(0.52), s), '');
  assert.match(fails(turn(0.4), turn(0.52), s), /left\.turned_deg/);
});
test('without one side it pulls to that side', () => {
  const s = scenario('lost-left', 'left', [go(8)]);
  const run = (rate) => drive([go(8, rate)]);
  assert.equal(fails(run(0.3), run(0.3), s), '');
  assert.match(fails(run(-0.3), run(0.3), s), /pull/);
  assert.match(fails(run(0.01), run(0.3), s), /pull/);
  assert.equal(fails(run(-0.3), run(-0.3), { ...s, lose: 'right' }), '');
  assert.match(fails(drive([go(2, 0.3)]), run(0.3), s), /m\/s/);
});
test('held the other way it can be steered', () => {
  const s = scenario('lost-held', 'left', [go(4)]);
  const run = (rate) => drive([go(4, rate)]);
  assert.equal(fails(run(-0.1), run(-0.05), s), '');
  assert.match(fails(run(0.1), run(-0.05), s), /steer/);
});
test('without any wheel it does not drive', () => {
  const s = scenario('lost-all', 'all', [['go', 120], ['rest', 600]]);
  const still = drive([['go', 120, () => 0], rest(0).with(1, 600)]);
  assert.equal(fails(still, still, s), '');
  assert.match(fails(drive([['go', 120, () => 1], rest(0).with(1, 600)]), still, s), /without wheels/);
});
