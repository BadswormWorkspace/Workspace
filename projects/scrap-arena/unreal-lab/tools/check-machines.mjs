// Judges the four criteria of the plan with both machines and their real shapes (issue #495),
// docs/scrap-arena/unreal-two-machines-plan.md: each holds, does not hold or is not concluded.
//
//   node tools/check-machines.mjs source <models> <assets.manifest>
//   node tools/check-machines.mjs imported <models> <imported>
//   node tools/check-machines.mjs shown <models> <imported> <results>
//
// <models> is the folder with the game's .glb files, which are only read. <imported> has what
// import-model.py found in Unreal, a <part>.json for each. <results> has boxes-1/, models/ and
// boxes-2/, each with the machines.json that ScrapMachineScene.cpp leaves. What the machines
// are made of is read here from the exported rules, not from what the game says.
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { checkImported, checkManifest, placeOf, readSource } from './check-model.mjs';

/** Every part with a shape, and the folder it is in. The core has none. */
export const PARTS = {
  tank: ['track', 'hull', 'glacis', 'engine_deck', 'turret_ring', 'turret', 'heavy_cannon'],
  vehicle: ['wheel', 'vehicle_chassis', 'vehicle_ram', 'vehicle_cabin', 'vehicle_turret', 'vehicle_gun'],
};
const BARE = 'core';
/** As Rules/TwoMachines.cpp fires at them. */
const TARGETS = [['vehicle', 'wheel'], ['vehicle', 'vehicle_cabin'], ['vehicle', 'vehicle_chassis'], ['tank', 'glacis'], ['tank', 'track'], ['tank', 'turret_ring']];
const RUNS = ['boxes-1', 'models', 'boxes-2'];

const NEAR = 0.05; // cm
const ALIKE = 0.05; // degrees
const RADIUS = 0.75; // m
const ROLLED_BY = 1; // degrees
const LEAST_ROLL = 90;
const LEAST_STEER = 5;
const LEAST_WAY = 100; // cm
const FRAMES_BETWEEN = 30;

const DEGREES = 180 / Math.PI;
const plus = (a, b) => a.map((n, axis) => n + b[axis]);
const minus = (a, b) => a.map((n, axis) => n - b[axis]);
const far = (a, b) => Math.hypot(...minus(a, b));
/** Turns are x, y, z, w; of two, the second is done first. */
const after = ([ax, ay, az, aw], [bx, by, bz, bw]) => [
  aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz];
const back = ([x, y, z, w]) => [-x, -y, -z, w];
const turned = (turn, point) => after(after(turn, [...point, 0]), back(turn)).slice(0, 3);
const level = (degrees) => [0, 0, Math.sin(degrees / DEGREES / 2), Math.cos(degrees / DEGREES / 2)];
/** Degrees between two turns. */
const between = (a, b) => {
  const [x, y, z, w] = after(back(a), b);
  return 2 * Math.atan2(Math.hypot(x, y, z), Math.abs(w)) * DEGREES;
};
/** The short way round. */
const short = (degrees) => degrees - 360 * Math.round(degrees / 360);
const place = (at) => at.slice(0, 3);
const turn = (at) => at.slice(3);
/** Something given in a machine's own space, in the world. */
const within = (pose, [x, y, z, ...own]) => [...plus(place(pose), turned(turn(pose), [x, y, z])), ...after(turn(pose), own)];
const inside = (pose, at) => [...turned(back(turn(pose)), minus(place(at), place(pose))), ...after(back(turn(pose)), turn(at))];
/** How far a part is turned in its machine. Ahead is -z in the rules. */
const ahead = ([x, , z]) => Math.atan2(x, -z) * DEGREES;
const round = (n) => Number(n.toFixed(3));
const said = (list) => [...new Set(list)];
const same = (a, b) => JSON.stringify([...a].sort()) === JSON.stringify([...b].sort());
const keyOf = ({ part, id, from }) => `${part ?? id} at ${from.join(', ')}`;

/** What each machine is built of: its parts, and for each cube its name and its place, in Unreal's centimetres. */
export function readDesigns(rules) {
  const numbers = (text) => text.match(/-?\d+/g).map(Number);
  const types = new Map([...rules.matchAll(/\.Id = "(\w+)"[\s\S]*?\.Cubes = \{ (.*) \},/g)].map(([, id, cubes]) => [id, [...cubes.matchAll(/\{([^{}]+)\}/g)].map(([, cube]) => numbers(cube))]));
  const design = (name) => [...new RegExp(`${name} = \\{([\\s\\S]*?)\\n\\};`).exec(rules)[1].matchAll(/\.Type = "(\w+)", \.At = \{([^}]+)\}, \.Facing = \{([^}]+)\}/g)].map(([, named, at, facing]) => {
    // The vehicle of the scene has the cannon, as VehicleDesign(true) gives it.
    const id = named === 'vehicle_gun' ? 'heavy_cannon' : named;
    const from = numbers(at);
    return { id, from, facing: numbers(facing), cubes: types.get(id).map((cube) => ({ name: cube.join('_'), place: placeOf(`cell_${cube.join('_')}`, from, numbers(facing)) })) };
  });
  return { tank: design('Tank'), vehicle: design('Vehicle') };
}

/** The one turn of every part, from the turn of each. */
export function checkTurns(turns) {
  const all = [...new Set(Object.values(turns))];
  if (all.length === 1) return { failures: [], turn: all[0] };
  return { failures: [`not one turn for all the parts: ${Object.entries(turns).map((each) => each.join(' ')).join(', ')}`], turn: null };
}

/** What is wrong broke the criterion; only without that, what is missing leaves it open. */
function decide(wrong, missing) {
  if (wrong.length) return { outcome: 'does not hold', why: said(wrong) };
  return missing.length ? { outcome: 'not concluded', why: said(missing) } : { outcome: 'holds', why: [] };
}

/** What is wrong with which pieces are drawn for a part: those of its cubes, and nothing over them. */
function checkDrawn(one, label) {
  if (one.part === BARE) return [];
  const wrong = [];
  if (one.boxes_seen !== false) wrong.push(`${label} is seen as boxes`);
  const wanted = one.cubes.map((cube) => `/Game/Models/${one.part}/cell_${cube}.cell_${cube}`);
  if (!same(one.pieces.map(({ model }) => model), wanted)) wrong.push(`${label}: the pieces drawn are not those of its ${one.cubes.length} cubes`);
  return wrong;
}

/** The pieces of a part by the name of their cube. */
const byCube = (one) => new Map(one.pieces.map((piece) => [/cell_(\w+)$/.exec(piece.model)?.[1], piece]));

/** What is wrong with a piece that should be there, turned so. */
function checkPiece(piece, wanted, label, what) {
  if (!piece) return [`${label} has no piece`];
  const off = far(place(piece.at), place(wanted));
  const more = between(turn(piece.at), turn(wanted));
  const wrong = [];
  if (!(off <= NEAR)) wrong.push(`${label} is ${round(off)} cm off ${what}`);
  if (!(more <= ALIKE)) wrong.push(`${label} is turned ${round(more)} degrees away from ${what}`);
  if (!piece.scale.every((size) => Math.abs(size - 1) < 1e-4)) wrong.push(`${label} is not in its own size: ${piece.scale.join(', ')}`);
  return wrong;
}

/** Each piece of a part on its box. The boxes are in the order of its cubes. */
function checkOnBoxes(one, turnOfAll, label) {
  if (one.part === BARE) return [];
  const wrong = checkDrawn(one, label);
  if (one.boxes.length !== one.cubes.length) wrong.push(`${label}: ${one.boxes.length} boxes for ${one.cubes.length} cubes`);
  const pieces = byCube(one);
  const own = level(ahead(one.facing) + turnOfAll);
  one.cubes.forEach((cube, i) => {
    const box = one.boxes[i];
    if (box) wrong.push(...checkPiece(pieces.get(cube), [...place(box), ...after(turn(box), own)], `${label}, cell_${cube}`, 'its box'));
  });
  return wrong;
}

function judgePlaces(designs, turnOfAll, run, imported) {
  const wrong = [...imported];
  for (const of of run.stand ? ['tank', 'vehicle'] : []) {
    const { pose, parts } = run.stand[of];
    const wanted = designs[of].map(keyOf);
    for (const one of parts) if (!wanted.includes(keyOf(one))) wrong.push(`${of} ${keyOf(one)} is not in the rules`);
    for (const part of designs[of]) {
      const label = `${of} ${keyOf(part)}`;
      const one = parts.find((each) => keyOf(each) === keyOf(part));
      if (!one) { wrong.push(`${label} is not drawn`); continue; }
      if (!same(one.cubes, part.cubes.map(({ name }) => name))) wrong.push(`${label} does not have the cubes the rules give it`);
      if (part.id === BARE) continue;
      wrong.push(...checkDrawn(one, label));
      const pieces = byCube(one);
      const own = level(ahead(part.facing) + turnOfAll);
      for (const { name, place: at } of part.cubes) wrong.push(...checkPiece(pieces.get(name), within(pose, [...at, ...own]), `${label}, cell_${name}`, 'its place'));
    }
  }
  return decide(wrong, run.stand ? [] : ['the machines were not noted while they stand']);
}

const shellOf = ({ shell, target }) => `shell ${shell} at the ${target}`;
const partsOf = (machines) => ['tank', 'vehicle'].flatMap((of) => machines[of].parts.map((one) => ({ ...one, name: `${of} ${keyOf(one)}` })));

/** Where two runs part: the first shell, and what differs after it. Nothing when they do not. */
function parting(a, b) {
  for (let i = 0; i < Math.max(a.shells.length, b.shells.length); i += 1) {
    const [one, other] = [a.shells[i], b.shells[i]];
    if (!one || !other) return `${shellOf(one ?? other)} was fired in one run only`;
    if (shellOf(one) !== shellOf(other)) return `${shellOf(one)} in one run, ${shellOf(other)} in the other`;
    const [now, then] = [partsOf(one.machines), partsOf(other.machines)];
    for (const name of said([...now, ...then].map((each) => each.name))) {
      const [left, right] = [now, then].map((all) => all.find((each) => each.name === name)?.cubes ?? []);
      if (!same(left, right)) return `after ${shellOf(one)} not the same cubes of ${name}`;
    }
  }
  return null;
}

/** At which shell of its own a target has first lost a cube. */
function losesAt(designs, run, of, target) {
  const count = (parts, each) => parts.filter((one) => keyOf(one).startsWith(`${target} at `)).reduce((sum, one) => sum + each(one), 0);
  const whole = count(designs[of], ({ cubes }) => cubes.length);
  return run.shells.find((each) => each.of === of && each.target === target && count(each.machines[of].parts, ({ cubes }) => cubes.length) < whole)?.shell ?? null;
}

function judgeCubes(designs, runs) {
  const open = [];
  for (const name of RUNS) {
    for (const each of runs[name].shells) if (each.met !== each.of) open.push(`${name}: ${shellOf(each)} met ${each.met}, not the ${each.of}`);
    if (name !== 'models' && [runs[name].stand, ...runs[name].shells.map(({ machines }) => machines)].some((each) => each && partsOf(each).some((one) => one.pieces.length || one.boxes_seen !== true))) open.push(`${name} was played with real shapes, not with boxes`);
  }
  if (RUNS.every((name) => !runs[name].shells.length)) open.push('no shell was fired');
  const apart = parting(runs['boxes-1'], runs['boxes-2']);
  if (apart) open.push(`the two runs with boxes do not agree: ${apart}`);
  // First of all whether the runs can be compared.
  if (open.length) return decide([], open);

  const wrong = [];
  const differs = parting(runs['boxes-1'], runs.models);
  if (differs) wrong.push(`not as with boxes: ${differs}`);
  for (const [of, target] of TARGETS) {
    const at = RUNS.map((name) => losesAt(designs, runs[name], of, target));
    RUNS.forEach((name, i) => { if (at[i] === null) wrong.push(`${name}: the ${target} lost no cube`); });
    if (new Set(at).size > 1) wrong.push(`the ${target} does not lose its first cube at the same shell: ${at.join(', ')}`);
  }
  for (const each of runs.models.shells) for (const one of partsOf(each.machines)) wrong.push(...checkDrawn(one, `after ${shellOf(each)}, ${one.name}`));
  return decide(wrong, []);
}

function judgeWheels(designs, turnOfAll, run) {
  const wrong = [];
  const missing = [];
  const wheels = designs.vehicle.filter(({ id }) => id === 'wheel').map((part) => {
    const middle = part.cubes.reduce((sum, cube) => plus(sum, cube.place), [0, 0, 0]).map((n) => n / part.cubes.length);
    return { part, middle, steers: [], roll: null };
  });
  // Ahead is x in Unreal.
  const front = [...wheels].sort((a, b) => b.middle[0] - a.middle[0]).slice(0, 2);
  let before = null;
  for (const { frame, metres, pose, parts } of run.drive) {
    for (const wheel of wheels) {
      const label = `moment ${frame}, ${front.includes(wheel) ? 'front' : 'back'} ${keyOf(wheel.part)}`;
      const one = parts.find((each) => keyOf(each) === keyOf(wheel.part));
      if (!one?.boxes.length || !same(one.cubes, wheel.part.cubes.map(({ name }) => name))) { wrong.push(`${label} does not have all its cubes`); wheel.roll = null; continue; }
      wrong.push(...checkOnBoxes(one, turnOfAll, label));
      const boxes = one.boxes.map((box) => inside(pose, box));
      const own = turn(boxes[0]);
      one.cubes.forEach((cube, i) => {
        const at = plus(wheel.middle, turned(own, minus(wheel.part.cubes.find(({ name }) => name === cube).place, wheel.middle)));
        if (!(far(place(boxes[i]), at) <= NEAR) || !(between(turn(boxes[i]), own) <= ALIKE)) wrong.push(`${label}: its boxes do not turn together about its axle`);
      });
      const axle = turned(own, [0, 1, 0]);
      if (!(Math.abs(Math.asin(axle[2])) * DEGREES <= ALIKE)) wrong.push(`${label}: its axle is not level`);
      const yaw = Math.atan2(-axle[0], axle[1]) * DEGREES;
      const [, y, , w] = after(back(level(yaw)), own);
      const roll = 2 * Math.atan2(y, w) * DEGREES;
      wheel.steers.push(yaw);
      if (!front.includes(wheel) && !(Math.abs(yaw) <= ALIKE)) wrong.push(`${label} is steered by ${round(yaw)} degrees`);
      if (before !== null && wheel.roll !== null) {
        const wanted = ((metres - before) / RADIUS) * DEGREES;
        const off = short(roll - wheel.roll - wanted);
        if (!(Math.abs(off) <= ROLLED_BY)) wrong.push(`${label} has not rolled by the vehicle's metres: ${round(off)} degrees away`);
      }
      wheel.roll = roll;
    }
    before = metres;
  }
  const all = run.drive.length ? ((run.drive.at(-1).metres - run.drive[0].metres) / RADIUS) * DEGREES : 0;
  if (!(Math.abs(all) >= LEAST_ROLL)) missing.push(`the wheels were noted rolling by ${round(all)} degrees, not ${LEAST_ROLL} degrees`);
  for (const { part, steers } of front) {
    if (!(Math.max(...steers) >= LEAST_STEER && Math.min(...steers) <= -LEAST_STEER)) missing.push(`the front ${keyOf(part)} was not noted steered by ${LEAST_STEER} degrees to both sides`);
  }
  return decide(wrong, missing);
}

/** A loose piece: each real shape on its box, and each box on the body that moves it. */
function checkLoose({ parts }, turnOfAll, label) {
  return parts.flatMap((one) => {
    const named = `${label}, ${one.part}`;
    const wrong = checkOnBoxes(one, turnOfAll, named);
    one.cubes.forEach((cube, i) => {
      const [box, body] = [one.boxes[i], one.bodies[i]];
      if (!box || !body || !(far(place(box), place(body)) <= NEAR) || !(between(turn(box), turn(body)) <= ALIKE)) wrong.push(`${named}, cell_${cube}: its box does not move with the loose body`);
    });
    return wrong;
  });
}

function judgeLoose(turnOfAll, run) {
  const wrong = [];
  const missing = [];
  const holds = ({ parts }) => parts.map(({ part, cubes }) => `${part}: ${[...cubes].sort().join(' ')}`);
  const [first] = run.turret;
  for (const { frame, piece } of run.turret) {
    wrong.push(...checkLoose(piece, turnOfAll, `frame ${frame} after the turret came off`));
    if (!same(holds(piece), holds(first.piece))) wrong.push(`frame ${frame} after the turret came off: not the cubes it came off with`);
  }
  if (!first) missing.push('no turret that came off was noted');
  else {
    const last = run.turret.at(-1);
    for (let frame = 0; frame <= last.frame; frame += FRAMES_BETWEEN) if (!run.turret.some((each) => each.frame === frame)) missing.push(`the loose turret was not noted at frame ${frame}`);
    if (!last.at_rest) missing.push('the loose turret was not noted at rest');
    else {
      const way = far(place(last.piece.parts[0].bodies[0]), place(first.piece.parts[0].bodies[0]));
      if (!(way >= LEAST_WAY)) wrong.push(`the loose turret moved ${round(way)} cm, not 1 m`);
    }
  }
  const single = run.loose.filter(({ fragment }) => fragment);
  for (const piece of single) wrong.push(...checkLoose(piece, turnOfAll, 'a single cube that broke off'));
  if (!single.length) missing.push('no single cube that broke off was noted');
  return decide(wrong, missing);
}

/** The four criteria, in the plan's order. Runs are by name; imported is what is wrong with the import. */
export function judge({ designs, turn: turnOfAll, runs, imported = [] }) {
  const absent = RUNS.filter((name) => !runs[name]).map((name) => `the run ${name} left nothing`);
  const open = () => decide([], ['the run models left nothing']);
  return [
    runs.models ? judgePlaces(designs, turnOfAll, runs.models, imported) : decide(imported, ['the run models left nothing']),
    absent.length ? decide([], absent) : judgeCubes(designs, runs),
    runs.models ? judgeWheels(designs, turnOfAll, runs.models) : open(),
    runs.models ? judgeLoose(turnOfAll, runs.models) : open(),
  ];
}

/** Half of the frames are no longer than the first of these, and all but one in a hundred than the second. */
export function frameTimes(all) {
  const sorted = [...all].sort((a, b) => a - b);
  const at = (share) => sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * share))] ?? null;
  return { frames: sorted.length, half_ms: at(0.5), most_ms: at(0.99), longest_ms: sorted.at(-1) ?? null };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [what, models, second, third] = process.argv.slice(2);
  const json = (path) => JSON.parse(readFileSync(path, 'utf8'));
  const files = Object.entries(PARTS).flatMap(([folder, parts]) => parts.map((part) => ({ part, folder, glb: join(models ?? '', folder, `${part}.glb`) })));
  const readImport = () => {
    const failures = [];
    const turns = {};
    for (const { part, glb } of files) {
      const found = join(second, `${part}.json`);
      const answer = existsSync(found) ? checkImported(readSource(readFileSync(glb)), json(found)) : { failures: ['did not come in'] };
      failures.push(...answer.failures.map((each) => `${part}: ${each}`));
      if (!answer.failures.length) turns[part] = answer.turn;
    }
    const one = checkTurns(turns);
    return { failures: [...failures, ...(failures.length ? [] : one.failures)], turn: one.turn };
  };
  if (what === 'source' && second) {
    const manifest = readFileSync(second, 'utf8');
    const failures = files.flatMap(({ part, folder, glb }) => checkManifest(readFileSync(glb), manifest, `projects/scrap-arena/game/data/models/${folder}/${part}.glb`));
    for (const failure of failures) console.log(`FAIL ${failure}`);
    console.log(failures.length ? 'not right' : `right: ${files.length} parts`);
    process.exit(failures.length ? 1 : 0);
  } else if (what === 'imported' && second) {
    const { failures, turn: found } = readImport();
    for (const failure of failures) console.log(`FAIL ${failure}`);
    console.log(failures.length ? 'not right' : `turn: ${found}`);
    process.exit(failures.length ? 1 : 0);
  } else if (what === 'shown' && third) {
    const runs = Object.fromEntries(RUNS.map((name) => [name, join(third, name, 'machines.json')]).filter(([, path]) => existsSync(path)).map(([name, path]) => [name, json(path)]));
    const { failures, turn: found } = readImport();
    const designs = readDesigns(readFileSync(new URL('../project/Source/ScrapTrial/Rules/GameData.h', import.meta.url), 'utf8'));
    const criteria = judge({ designs, turn: found, runs, imported: failures });
    const remarks = Object.entries(runs).flatMap(([name, { failed, loose }]) => [
      ...(failed ? [`${name} stopped: ${failed}`] : []),
      ...loose.filter(({ fragment }) => !fragment).map(({ parts }) => `${name}: also came off, and no criterion looks at it: ${parts.map(({ part, cubes }) => `${part}, ${cubes.length} cubes`).join('; ')}`),
    ]);
    const frames = Object.fromEntries(Object.entries(runs).map(([name, { stand_ms, drive_ms }]) => [name, { stand: frameTimes(stand_ms), drive: frameTimes(drive_ms) }]));
    console.log(JSON.stringify({ passed: criteria.every(({ outcome }) => outcome === 'holds'), criteria, remarks, frames }, null, 1));
  } else {
    console.error('give: source <models> <manifest>, imported <models> <imported> or shown <models> <imported> <results>');
    process.exit(2);
  }
}
