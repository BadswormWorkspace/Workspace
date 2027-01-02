import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { checkTurns, judge, readDesigns } from '../check-machines.mjs';

const DESIGNS = readDesigns(readFileSync(new URL('../../project/Source/ScrapTrial/Rules/GameData.h', import.meta.url), 'utf8'));
const TURN = 90;

// A turn is x, y, z, w; the second of two is done first.
const about = (axis, degrees) => [0, 1, 2].map((each) => (each === axis ? Math.sin((degrees * Math.PI) / 360) : 0)).concat(Math.cos((degrees * Math.PI) / 360));
const both = ([ax, ay, az, aw], [bx, by, bz, bw]) => [aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz];
const turned = ([x, y, z, w], point) => both(both([x, y, z, w], [...point, 0]), [-x, -y, -z, w]).slice(0, 3);
const plus = (a, b) => a.map((each, axis) => each + b[axis]);
const minus = (a, b) => a.map((each, axis) => each - b[axis]);
const inWorld = (pose, at, turn) => [...plus(pose.slice(0, 3), turned(pose.slice(3), at)), ...both(pose.slice(3), turn)];

const TANK_AT = [200, 800, 0, ...about(2, -130)];
const CAR_AT = [400, -1000, 0, ...about(2, 90)];

/** One part as the game notes it; its boxes are turned together about their middle. */
function part({ id, from, facing, cubes }, pose, real, turn = [0, 0, 0, 1], whole = cubes) {
  const middle = whole.reduce((sum, cube) => plus(sum, cube.place), [0, 0, 0]).map((each) => each / whole.length);
  const places = cubes.map(({ place }) => inWorld(pose, plus(middle, turned(turn, minus(place, middle))), turn));
  const ahead = (Math.atan2(facing[0], -facing[2]) * 180) / Math.PI;
  const shapes = real && id !== 'core';
  return {
    part: id, from, facing, cubes: cubes.map(({ name }) => name), boxes_seen: !shapes, boxes: places,
    pieces: shapes ? cubes.map(({ name }, i) => ({ model: `/Game/Models/${id}/cell_${name}.cell_${name}`, at: [...places[i].slice(0, 3), ...both(places[i].slice(3), about(2, ahead + TURN))], scale: [1, 1, 1] })) : [],
  };
}
const machine = (design, pose, real) => ({ pose, parts: design.map((one) => part(one, pose, real)) });

function moment(frame, metres, steer, real) {
  const pose = [400 + metres, -1000 + metres * 90, 0, ...about(2, 90 + metres)];
  const wheels = DESIGNS.vehicle.filter(({ id }) => id === 'wheel');
  return { frame, metres, pose, parts: wheels.map((one) => part(one, pose, real, both(about(2, one.from[2] === -5 || one.from[2] === -3 ? -steer : 0), about(1, (metres / 0.75) * (180 / Math.PI))))) };
}

function loosen(ids, design, frame, rests, real, fragment = false) {
  const pose = [200 + frame * 5, 800, Math.max(0, 50 - frame), ...both(about(2, -130), about(0, frame))];
  const parts = design.filter(({ id }) => ids.includes(id)).map((one) => {
    const { part: id, facing, cubes, boxes_seen, boxes, pieces } = part(one, pose, real);
    return { part: id, facing, cubes, bodies: structuredClone(boxes), boxes_seen, boxes, pieces };
  });
  return { frame, at_rest: rests, piece: { fragment, parts } };
}

const TARGETS = [['vehicle', 'wheel'], ['vehicle', 'vehicle_cabin'], ['vehicle', 'vehicle_chassis'], ['tank', 'glacis'], ['tank', 'track'], ['tank', 'turret_ring']];

/** The whole scene gone right: the first shell at each target takes nothing, the second one cube. */
function play(real) {
  const now = { tank: [...DESIGNS.tank], vehicle: [...DESIGNS.vehicle] };
  const look = () => ({ tank: machine(now.tank, TANK_AT, real), vehicle: machine(now.vehicle, CAR_AT, real) });
  const run = { scenario: 'machines', failed: '', finished: true, stand: look(), drive: [], shells: [], loose: [], turret: [], stand_ms: [20, 10, 30], drive_ms: [10, 12] };
  [[0, 0], [0.5, 10], [1.5, 20], [2.5, -20], [3, 0]].forEach(([metres, steer], i) => run.drive.push(moment(i * 30, metres, steer, real)));
  for (const [of, target] of TARGETS) {
    run.shells.push({ target, of, shell: 1, met: of, machines: look() });
    const hit = now[of].findIndex(({ id }) => id === target);
    now[of] = now[of].map((one, i) => (i === hit ? { ...one, cubes: one.cubes.slice(1) } : one));
    run.loose.push(loosen([target], [{ ...DESIGNS[of].find(({ id }) => id === target), cubes: DESIGNS[of].find(({ id }) => id === target).cubes.slice(0, 1) }], 3, false, real, true).piece);
    if (target === 'turret_ring') now.tank = now.tank.filter(({ id }) => !['turret_ring', 'turret', 'heavy_cannon'].includes(id));
    run.shells.push({ target, of, shell: 2, met: of, machines: look() });
  }
  run.turret = [0, 30, 60, 71].map((frame) => loosen(['turret', 'heavy_cannon'], DESIGNS.tank, frame, frame === 71, real));
  return run;
}
const right = { 'boxes-1': play(false), models: play(true), 'boxes-2': play(false) };
/** The same three runs, after a change to them, judged. */
function after(change) {
  const runs = structuredClone(right);
  change(runs);
  return judge({ designs: DESIGNS, turn: TURN, runs });
}
function says(change, number, outcome, why) {
  const answer = after(change)[number - 1];
  assert.equal(answer.outcome, outcome, answer.why.join('; '));
  assert.match(answer.why.join('; '), why);
}
const find = (parts, id, nth = 0) => parts.filter(({ part: each }) => each === id)[nth];

test('the two machines, from the exported rules', () => {
  const count = (design, all) => design.filter(({ id }) => all || id !== 'core').reduce((sum, { cubes }) => sum + cubes.length, 0);
  // What the plan counted: every cube but the core's becomes a piece.
  assert.equal(count(DESIGNS.tank) + count(DESIGNS.vehicle), 608);
  assert.ok(DESIGNS.vehicle.some(({ id }) => id === 'heavy_cannon') && !DESIGNS.vehicle.some(({ id }) => id === 'vehicle_gun'));
  // The right front wheel faces backwards: its cube 0_0_1 is in the machine's cell 2, 0, -4.
  const wheel = DESIGNS.vehicle.filter(({ id }) => id === 'wheel')[2];
  assert.deepEqual([wheel.from, wheel.facing], [[2, 0, -3], [0, 0, 1]]);
  assert.deepEqual(wheel.cubes[0], { name: '0_0_1', place: [175, 125, 25] });
});

test('one turn for all the parts', () => {
  assert.deepEqual(checkTurns({ wheel: 90, hull: 90 }), { failures: [], turn: 90 });
  assert.match(checkTurns({ wheel: 90, hull: 0 }).failures.join(), /wheel 90.*hull 0/);
  assert.equal(checkTurns({ wheel: 90, hull: 0 }).turn, null);
  assert.notDeepEqual(checkTurns({}).failures, []);
});

test('all gone right: the four hold', () => {
  assert.deepEqual(after(() => {}).map(({ outcome, why }) => [outcome, why]), Array(4).fill(['holds', []]));
});

test('1: a piece out of its place', () => {
  says(({ models }) => { find(models.stand.tank.parts, 'hull').pieces[3].at[2] += 0.06; }, 1, 'does not hold', /tank hull.*0\.06/);
  // Its box moved with it: its place is worked out without the boxes.
  says(({ models }) => { const hull = find(models.stand.tank.parts, 'hull'); hull.pieces[3].at[0] += 50; hull.boxes[3][0] += 50; }, 1, 'does not hold', /hull/);
  says(({ models }) => { const one = find(models.stand.vehicle.parts, 'wheel', 2).pieces[0]; one.at = [...one.at.slice(0, 3), ...both(one.at.slice(3), about(2, 180))]; }, 1, 'does not hold', /vehicle wheel.*180/);
  says(({ models }) => { find(models.stand.tank.parts, 'turret').pieces[0].scale = [1, -1, 1]; }, 1, 'does not hold', /turret.*size/);
  says(({ models }) => { find(models.stand.tank.parts, 'turret').pieces.pop(); }, 1, 'does not hold', /turret/);
  says(({ models }) => { models.stand.tank.parts.splice(1, 1); }, 1, 'does not hold', /track/);
  // Two cubes that changed place with each other.
  says(({ models }) => { const { pieces } = find(models.stand.tank.parts, 'glacis'); [pieces[0].at, pieces[1].at] = [pieces[1].at, pieces[0].at]; }, 1, 'does not hold', /glacis/);
});

test('1: only the core stays boxes', () => {
  says(({ models }) => { Object.assign(find(models.stand.tank.parts, 'hull'), { boxes_seen: true, pieces: [] }); }, 1, 'does not hold', /hull.*boxes/);
  says(({ models }) => { find(models.stand.tank.parts, 'hull').boxes_seen = true; }, 1, 'does not hold', /hull.*boxes/);
  says(({ models }) => { models.stand = null; }, 1, 'not concluded', /stand/);
  const broken = judge({ designs: DESIGNS, turn: TURN, runs: right, imported: ['wheel: the pieces are mirrored'] })[0];
  assert.deepEqual(broken, { outcome: 'does not hold', why: ['wheel: the pieces are mirrored'] });
});

const lose = (run, shell, of, id) => { for (const { machines } of run.shells.slice(shell)) { const one = find(machines[of].parts, id); one.cubes.pop(); one.boxes.pop(); one.pieces.pop(); } };

test('2: not the same cubes as with boxes', () => {
  says(({ models }) => lose(models, 3, 'vehicle', 'vehicle_ram'), 2, 'does not hold', /shell 2 at the vehicle_cabin.*vehicle_ram/);
  // A cube less at the first shell, in the real shapes' run only.
  says(({ models }) => lose(models, 0, 'vehicle', 'vehicle_chassis'), 2, 'does not hold', /wheel/);
  // One shell more.
  says(({ models }) => { models.shells.splice(6, 0, structuredClone(models.shells[6])); models.shells[7].shell = 2; models.shells[8].shell = 3; }, 2, 'does not hold', /glacis/);
});

test('2: every target loses a cube', () => {
  const miss = (run) => { const before = run.shells[5].machines; for (const i of [6, 7]) run.shells[i].machines = structuredClone(before); for (const i of [8, 9, 10, 11]) { const at = run.shells[i].machines.tank.parts.findIndex(({ part: id }) => id === 'glacis'); run.shells[i].machines.tank.parts[at] = structuredClone(find(before.tank.parts, 'glacis')); } };
  says((runs) => Object.values(runs).forEach(miss), 2, 'does not hold', /glacis.*no cube/);
  says((runs) => Object.values(runs).forEach((run) => { run.shells = run.shells.slice(0, 10); }), 2, 'does not hold', /turret_ring.*no cube/);
});

test('2: the pieces are those of the cubes that stand', () => {
  says(({ models }) => { find(models.shells[7].machines.tank.parts, 'glacis').pieces.push(find(models.stand.tank.parts, 'glacis').pieces[0]); }, 2, 'does not hold', /shell 2 at the glacis.*pieces/);
  says(({ models }) => { find(models.shells[11].machines.tank.parts, 'hull').pieces[0].model = '/Game/Models/wheel/cell_0_0_0.cell_0_0_0'; }, 2, 'does not hold', /hull/);
});

test('2: not concluded', () => {
  says((runs) => lose(runs['boxes-2'], 7, 'tank', 'hull'), 2, 'not concluded', /boxes.*shell 2 at the glacis/);
  // Said before anything else, also when the real shapes differ too.
  says((runs) => { lose(runs['boxes-2'], 7, 'tank', 'hull'); lose(runs.models, 3, 'vehicle', 'vehicle_ram'); }, 2, 'not concluded', /glacis/);
  says((runs) => { runs['boxes-2'].shells.pop(); }, 2, 'not concluded', /shell 2 at the turret_ring/);
  for (const name of Object.keys(right)) says((runs) => { runs[name].shells[10].met = 'a loose piece'; }, 2, 'not concluded', new RegExp(`${name}.*turret_ring.*a loose piece`));
  says((runs) => { runs['boxes-1'] = play(true); }, 2, 'not concluded', /boxes-1.*real shapes/);
  says((runs) => { delete runs['boxes-2']; }, 2, 'not concluded', /boxes-2/);
  says((runs) => Object.values(runs).forEach((run) => { run.shells = []; }), 2, 'not concluded', /no shell/);
});

test('3: each piece on its box, and the boxes together', () => {
  says(({ models }) => { models.drive[2].parts[1].pieces[2].at[0] += 0.06; }, 3, 'does not hold', /moment 60.*wheel/);
  says(({ models }) => { const one = models.drive[2].parts[1]; one.pieces[2].at = [...one.pieces[2].at.slice(0, 3), ...both(one.pieces[2].at.slice(3), about(2, 0.1))]; }, 3, 'does not hold', /wheel/);
  says(({ models }) => { const one = models.drive[2].parts[1]; one.boxes[2][0] += 1; one.pieces[2].at[0] += 1; }, 3, 'does not hold', /together/);
  says(({ models }) => { Object.assign(models.drive[2].parts[3], { boxes_seen: true, pieces: [] }); }, 3, 'does not hold', /wheel/);
  says(({ models }) => { models.drive[2].parts.pop(); }, 3, 'does not hold', /wheel/);
});

test('3: the roll is the vehicle\'s metres', () => {
  says(({ models }) => { models.drive[2].metres += 0.02; }, 3, 'does not hold', /moment 60.*rolled/);
  // Backwards, the wheels would turn the other way.
  says(({ models }) => models.drive.forEach((each) => { each.metres *= -1; }), 3, 'does not hold', /rolled/);
  says(({ models }) => { models.drive = models.drive.slice(0, 2); }, 3, 'not concluded', /90 degrees/);
  says(({ models }) => { models.drive = []; }, 3, 'not concluded', /./);
  // Whole turns are left out.
  says(({ models }) => { for (const each of models.drive.slice(2)) each.metres += 2 * Math.PI * 0.75; }, 3, 'holds', /^$/);
});

test('3: the front wheels steer both ways, the back ones never', () => {
  says(({ models }) => { models.drive[3] = moment(90, 2.5, 20, true); }, 3, 'not concluded', /both sides/);
  says(({ models }) => { models.drive[3] = moment(90, 2.5, -4.9, true); }, 3, 'not concluded', /both sides/);
  says(({ models }) => { [models.drive[2].parts[1], models.drive[2].parts[0]].forEach((one) => { one.from = [one.from[0], 0, one.from[2] === 2 ? -5 : 2]; }); }, 3, 'does not hold', /./);
  says(({ models }) => {
    const { metres, pose } = models.drive[2];
    const back = DESIGNS.vehicle.filter(({ id }) => id === 'wheel')[1];
    models.drive[2].parts[1] = part(back, pose, true, both(about(2, 0.1), about(1, (metres / 0.75) * (180 / Math.PI))));
  }, 3, 'does not hold', /back/);
});

test('4: the loose turret keeps its shapes, on the bodies that move it', () => {
  const falls = (change) => ({ models }) => change(find(models.turret[1].piece.parts, 'turret'));
  says(falls((one) => { one.pieces[0].at[1] += 0.06; }), 4, 'does not hold', /turret/);
  says(falls((one) => { one.boxes[0][1] += 1; one.pieces[0].at[1] += 1; }), 4, 'does not hold', /loose body/);
  says(falls((one) => { one.pieces.pop(); }), 4, 'does not hold', /turret/);
  says(falls((one) => { one.pieces.push(one.pieces[0]); }), 4, 'does not hold', /turret/);
  says(falls((one) => { Object.assign(one, { boxes_seen: true, pieces: [] }); }), 4, 'does not hold', /turret/);
  // A cube less from one moment to the next.
  says(falls((one) => { one.cubes.pop(); one.boxes.pop(); one.bodies.pop(); one.pieces.pop(); }), 4, 'does not hold', /cubes/);
  says(({ models }) => { models.turret = [models.turret[0], { ...structuredClone(models.turret[0]), frame: 9, at_rest: true }]; }, 4, 'does not hold', /1 m/);
});

test('4: every moment asked for', () => {
  says(({ models }) => { models.turret.pop(); }, 4, 'not concluded', /rest/);
  says(({ models }) => { models.turret.shift(); }, 4, 'not concluded', /frame 0/);
  says(({ models }) => { models.turret.splice(1, 1); }, 4, 'not concluded', /frame 30/);
  says(({ models }) => { models.turret = []; }, 4, 'not concluded', /came off/);
  says(({ models }) => { models.loose = []; }, 4, 'not concluded', /single cube/);
  says(({ models }) => { models.loose[2].parts[0].pieces[0].at[0] += 1; }, 4, 'does not hold', /single cube/);
});

test('without the run with the real shapes nothing is concluded', () => {
  assert.deepEqual(after((runs) => { delete runs.models; }).map(({ outcome }) => outcome), Array(4).fill('not concluded'));
});
