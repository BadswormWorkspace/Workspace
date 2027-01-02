// Says whether a real shape came into Unreal as it is, and whether the game draws it right.
//
//   node tools/check-model.mjs source <model.glb> <assets.manifest> <its path in the manifest>
//   node tools/check-model.mjs imported <model.glb> <imported.json>
//   node tools/check-model.mjs shown <model.glb> <imported.json> <folder with models/ and boxes/>
//
// The .glb is only read. imported.json is what import-model.py found in Unreal after the
// import; model.json, in each folder, is what the game drew before and after the same hit.
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { parseGlb, readAccessor } from './read-kit.mjs';

/** In centimetres: far less than can be seen, far more than the numbers are rounded by. */
const NEAR = 0.05;
const CELL = /^cell_(\d+)_(\d+)_(\d+)$/;
const CELL_SIZE = 0.5;
const TURNS = [0, 90, 180, 270];

/** As the trial turns the game's metres into Unreal's centimetres: ahead is -z there and x here. */
const toUnreal = ([x, y, z]) => [-z * 100, x * 100, y * 100];
const around = (degrees) => ((degrees % 360) + 360) % 360;
const sorted = (list) => [...(list ?? [])].sort();
const same = (a, b) => JSON.stringify(sorted(a)) === JSON.stringify(sorted(b));
const near = (a, b, by) => a?.length === 3 && a.every((n, axis) => Math.abs(n - b[axis]) <= by);

/** What the file holds: for each cell its points, once each, and the names of its materials. */
export function readSource(file) {
  const glb = parseGlb(file);
  const cells = new Map();
  for (const node of glb.json.nodes) {
    if (node.mesh === undefined) continue;
    if (!CELL.test(node.name ?? '')) throw new Error(`${node.name} is not named as a cell`);
    const points = new Map();
    const materials = new Set();
    for (const primitive of glb.json.meshes[node.mesh].primitives) {
      for (const point of readAccessor(glb, primitive.attributes.POSITION, 3)) points.set(point.join(), point);
      materials.add(glb.json.materials[primitive.material].name);
    }
    cells.set(node.name, { points: [...points.values()], materials: sorted(materials) });
  }
  if (!cells.size) throw new Error('no cells in it');
  return cells;
}

/** Turned about the vertical, as Unreal's yaw does. */
function turned([x, y, z], degrees) {
  return { 0: [x, y, z], 90: [-y, x, z], 180: [-x, -y, z], 270: [y, -x, z] }[degrees];
}

/** Each point of one has one of the other's at its place, both ways. */
function samePoints(a, b) {
  const all = (some, others) => some.every((point) => others.some((other) => near(point, other, NEAR)));
  return a.length > 0 && b.length > 0 && all(a, b) && all(b, a);
}

/** The turns after which every piece is the source's own, or the source's seen in a mirror. */
function turnsThatFit(pairs, mirrored) {
  const wanted = pairs.map(({ from }) => from.points.map(toUnreal).map(([x, y, z]) => [x, mirrored ? -y : y, z]));
  return TURNS.filter((turn) => pairs.every(({ mesh }, i) => samePoints(mesh.points.map((point) => turned(point, turn)), wanted[i])));
}

/** What is wrong with what Unreal has, and the turn that makes its pieces look ahead. */
export function checkImported(source, imported) {
  const failures = [];
  const pairs = [];
  for (const [name, from] of source) {
    const found = imported.meshes.filter((mesh) => mesh.name === name);
    if (found.length !== 1) {
      failures.push(found.length ? `${name} is there ${found.length} times` : `${name} is missing`);
      continue;
    }
    pairs.push({ mesh: found[0], from });
    if (!same(found[0].slots, from.materials)) failures.push(`${name} has the materials ${sorted(found[0].slots).join(', ')}: ${from.materials.join(', ')} wanted`);
  }
  for (const { name } of imported.meshes) if (!source.has(name)) failures.push(`${name} is not in the source`);
  for (const other of imported.others) failures.push(`${other} came in too`);

  const fits = pairs.length ? turnsThatFit(pairs, false) : [];
  const mirrored = pairs.length ? turnsThatFit(pairs, true) : [];
  if (fits.length && mirrored.length) failures.push('the pieces look the same in a mirror: whether they are mirrored cannot be told');
  else if (fits.length > 1) failures.push(`the pieces fit turned by ${fits.join(' and by ')}: which is ahead cannot be told`);
  else if (mirrored.length) failures.push('the pieces are mirrored');
  else if (!fits.length) failures.push('no turn about the vertical puts the points of every piece where the source has them');
  return { failures, turn: failures.length ? null : fits[0] };
}

/** Where the middle of a piece goes, in the machine's own centimetres. Ahead is -z, as in the game. */
export function placeOf(name, at, [aside, , back] = [0, 0, -1]) {
  const [x, y, z] = CELL.exec(name).slice(1).map(Number);
  const cell = [-x * back - z * aside, y, x * aside - z * back];
  return toUnreal(cell.map((n, axis) => (n + at[axis] + 0.5) * CELL_SIZE));
}

/** What is wrong in the two runs with the same hit: one with the real pieces, one with plain boxes. */
export function checkShown(source, turn, at, models, boxes) {
  const failures = [];
  for (const [name, run] of [['models', models], ['boxes', boxes]]) {
    if (!run.finished) failures.push(`${name}: not played to its end`);
    if (!same((run.before?.cubes ?? []).map((cube) => `cell_${cube}`), source.keys())) failures.push(`${name}: before the hit it does not have every cube`);
    if (!run.after?.cubes?.length || same(run.after.cubes, run.before?.cubes)) failures.push(`${name}: the hit took no cube, or all of them`);
  }
  if (!(models.shells > 0) || models.shells !== boxes.shells) failures.push(`not the same hit: ${models.shells} shells with models, ${boxes.shells} with boxes`);
  if (!same(models.after?.cubes, boxes.after?.cubes)) failures.push('after the hit not the same cubes stand as with boxes');
  for (const [when, now] of [['before', models.before], ['after', models.after]]) {
    if (!now || !same(now.drawn?.map((each) => each.model), now.cubes?.map((cube) => `cell_${cube}`))) failures.push(`${when} the hit the pieces drawn are not those of the cubes that stand`);
    for (const { model, at_cm: place, yaw } of now?.drawn ?? []) {
      if (!source.has(model)) continue;
      const wanted = placeOf(model, at);
      if (!near(place, wanted, NEAR)) failures.push(`${when} the hit ${model} is at ${place?.join(', ')}: ${wanted.join(', ')} wanted`);
      if (!(Math.abs(around(yaw - turn + 180) - 180) <= NEAR)) failures.push(`${when} the hit ${model} is turned by ${yaw}: ${turn} wanted`);
    }
  }
  for (const when of ['before', 'after']) {
    if (models[when]?.boxes !== false) failures.push(`${when} the hit the boxes are seen over the models`);
    if (boxes[when]?.boxes !== true) failures.push(`${when} the hit no boxes are seen where only they should be`);
  }
  if (!boxes.before?.drawn || !boxes.after?.drawn || boxes.before.drawn.length || boxes.after.drawn.length) failures.push('boxes: drawn with models');
  return failures;
}

/** Whether the file is the one assets.manifest names. */
export function checkManifest(file, manifest, path) {
  const line = manifest.split(/\r?\n/).map((each) => each.split('\t')).find((each) => each[2] === path);
  if (!line) return [`${path} is not in assets.manifest`];
  const is = createHash('sha256').update(file).digest('hex') === line[0] && file.length === Number(line[1]);
  return is ? [] : [`${path} is not the file assets.manifest names`];
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [what, model, second, third] = process.argv.slice(2);
  const read = (path) => JSON.parse(readFileSync(path, 'utf8'));
  let failures;
  if (what === 'source' && third) {
    const file = readFileSync(model);
    failures = checkManifest(file, readFileSync(second, 'utf8'), third);
    if (!failures.length) console.log(`${readSource(file).size} pieces in the source`);
  } else if (what === 'imported' && second) {
    const answer = checkImported(readSource(readFileSync(model)), read(second));
    failures = answer.failures;
    if (!failures.length) console.log(`turn: ${answer.turn}`);
  } else if (what === 'shown' && third) {
    const source = readSource(readFileSync(model));
    const { failures: wrong, turn } = checkImported(source, read(second));
    const [models, boxes] = ['models', 'boxes'].map((name) => read(join(third, name, 'model.json')));
    failures = [...wrong, ...checkShown(source, turn, models.at, models, boxes)];
  } else {
    console.error('give: source <glb> <manifest> <path>, imported <glb> <json> or shown <glb> <json> <folder>');
    process.exit(2);
  }
  for (const failure of failures) console.log(`FAIL ${failure}`);
  console.log(failures.length ? 'not right' : 'right');
  process.exit(failures.length ? 1 : 0);
}
