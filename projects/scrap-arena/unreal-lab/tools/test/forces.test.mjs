import assert from 'node:assert/strict';
import { test } from 'node:test';
import { byForces, whose } from '../check.mjs';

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
const level = { off_ground_m: 0, lean_deg: 0 };
const fails = (run, reference, s, result = level) => byForces(run, reference, s, result).failures.join('; ');

test('whole, it keeps to the speed, the time and the distance to stop', () => {
  const phases = [go(14), brake(22), rest(0)];
  const s = scenario('whole', '', phases);
  const game = drive(phases);
  assert.equal(fails(game, game, s), '');
  assert.match(fails(drive([go(12), brake(22), rest(0)]), game, s), /go\.top_mps/);
  assert.match(fails(drive([go(14), brake(15), rest(0)]), game, s), /brake\.stop_m/);
  assert.match(fails(drive([go(14), brake(22), rest(0.06)]), game, s), /still/);
  assert.match(fails(game, game, s, { off_ground_m: 0.3, lean_deg: 0 }), /ground/);
  assert.match(fails(game, game, s, { off_ground_m: 0, lean_deg: 40 }), /leans/);
  assert.match(fails(game, game, s, { off_ground_m: 0 }), /leans/);
  assert.match(fails(game.slice(0, -1), game, s), /frames/);
});
test('a turn that is too wide fails', () => {
  const s = scenario('turn', '', [go(14), ['left', 120]]);
  const turn = (rate) => drive([go(14), ['left', 120, () => 14, rate]]);
  assert.equal(fails(turn(0.5), turn(0.52), s), '');
  assert.match(fails(turn(0.4), turn(0.52), s), /left\.turned_deg/);
});
test('a turn driven at a fifth of the speed fails', () => {
  const s = scenario('turn', '', [go(14), ['left', 120]]);
  const turn = (v) => drive([go(14), ['left', 120, () => v, 0.52]]);
  assert.match(fails(turn(2.8), turn(14), s), /left\.moved_m/);
});
test('losing a side at speed, it may not stop dead and spin', () => {
  const after = (v) => drive([go(14), ['after', 6, () => 14, 0.5], ['after', 114, () => v, 0.5]]);
  const s = scenario('lost-moving', 'left', [go(14), ['after', 120]]);
  assert.equal(fails(after(8), after(8), s), '');
  assert.match(fails(after(0), after(8), s), /after: it goes only/);
});
test('without one side it also drives back, and does not tip over', () => {
  const s = scenario('lost-left', 'left', [go(8), ['back', 120]]);
  const run = (v) => drive([go(8, 0.3), ['back', 120, () => v, -0.2]]);
  assert.equal(fails(run(-3), run(-3), s, { off_ground_m: -0.22, lean_deg: 10 }), '');
  assert.match(fails(run(0), run(-3), s), /back: it goes only/);
  assert.match(fails(run(-3), run(-3), s, { off_ground_m: 9, lean_deg: 10 }), /ground/);
  assert.match(fails(run(-3), run(-3), s, { off_ground_m: 0, lean_deg: 90 }), /leans/);
});
test('the result must be of the run that was asked for', () => {
  const result = { finished: true, scenario: 'whole', drive: 'forces' };
  assert.deepEqual(whose(result, 'whole', 'forces'), []);
  assert.equal(whose(result, 'whole', 'formula').length, 1);
  assert.equal(whose(result, 'turn', 'forces').length, 1);
  assert.equal(whose({ ...result, finished: false }, 'whole', 'forces').length, 1);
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
