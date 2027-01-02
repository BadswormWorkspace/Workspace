import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { test } from 'node:test';
import { checkImported, checkManifest, checkShown, placeOf, readSource } from '../check-model.mjs';

/** A .glb with one mesh for each cell: its points, and the names of its materials. */
function makeGlb(cells) {
  const json = { nodes: [], meshes: [], materials: [], accessors: [], bufferViews: [] };
  const numbers = [];
  for (const [name, { points, materials }] of Object.entries(cells)) {
    const primitives = materials.map((material) => {
      if (!json.materials.some((each) => each.name === material)) json.materials.push({ name: material });
      json.bufferViews.push({ buffer: 0, byteOffset: numbers.length * 4, byteLength: points.length * 12 });
      json.accessors.push({ bufferView: json.bufferViews.length - 1, componentType: 5126, count: points.length, type: 'VEC3' });
      numbers.push(...points.flat());
      return { attributes: { POSITION: json.accessors.length - 1 }, material: json.materials.findIndex((each) => each.name === material) };
    });
    json.nodes.push({ name, mesh: json.meshes.length });
    json.meshes.push({ name: `part.${name}`, primitives });
  }
  let text = JSON.stringify(json);
  text += ' '.repeat((4 - (text.length % 4)) % 4);
  const file = Buffer.alloc(20 + text.length + 8 + numbers.length * 4);
  file.write('glTF', 0, 'latin1');
  file.writeUInt32LE(text.length, 12);
  file.write(text, 20);
  numbers.forEach((number, i) => file.writeFloatLE(number, 28 + text.length + i * 4));
  return file;
}
// No side is like another, so a mirrored one cannot be turned into it.
const LOPSIDED = [[0.1, 0, 0], [0.25, 0.1, 0], [0, 0.2, -0.23], [-0.05, -0.1, 0.25]];
const CELLS = { cell_0_0_0: { points: LOPSIDED, materials: ['steel', 'cut'] }, cell_1_0_5: { points: LOPSIDED.map(([x, y, z]) => [-x, y, z]), materials: ['paint', 'cut'] } };
const source = () => readSource(makeGlb(CELLS));
/** What Unreal says it has, when it turns each point like this. */
const dump = (turned) => ({
  meshes: Object.entries(CELLS).map(([name, { points, materials }]) => ({ name, points: points.map(turned), slots: [...materials], materials: [...materials] })),
  others: [],
});
const usual = ([x, y, z]) => [x * 100, z * 100, y * 100];

test('the source: its cells, their points once each and their materials', () => {
  const cells = source();
  assert.deepEqual([...cells.keys()], ['cell_0_0_0', 'cell_1_0_5']);
  assert.equal(cells.get('cell_0_0_0').points.length, 4);
  assert.deepEqual(cells.get('cell_1_0_5').materials, ['cut', 'paint']);
  assert.throws(() => readSource(makeGlb({ Cube: { points: LOPSIDED, materials: ['steel'] } })), /Cube/);
});

test('the turn that puts it right is measured', () => {
  assert.deepEqual(checkImported(source(), dump(usual)), { failures: [], turn: 90 });
  // Already as the trial has it: ahead is -z in the game and x in Unreal.
  assert.deepEqual(checkImported(source(), dump(([x, y, z]) => [-z * 100, x * 100, y * 100])), { failures: [], turn: 0 });
});

test('mirrored, in metres or lying down is not right', () => {
  assert.match(checkImported(source(), dump(([x, y, z]) => [-x * 100, z * 100, y * 100])).failures.join(), /mirrored/);
  assert.match(checkImported(source(), dump(([x, y, z]) => [x, z, y])).failures.join(), /no turn/);
  assert.match(checkImported(source(), dump(([x, y, z]) => [x * 100, y * 100, z * 100])).failures.join(), /no turn|mirrored/);
  const all = checkImported(source(), dump(([x, y, z]) => [x, z, y]));
  assert.equal(all.turn, null);
});

test('a shape that looks the same mirrored cannot tell, and does not pass', () => {
  const same = { cell_0_0_0: { points: [[0.1, 0, 0.1], [-0.1, 0, 0.1], [0.1, 0, -0.1], [-0.1, 0, -0.1]], materials: ['steel'] } };
  const has = { meshes: [{ name: 'cell_0_0_0', points: same.cell_0_0_0.points.map(usual), slots: ['steel'], materials: ['steel'] }], others: [] };
  assert.match(checkImported(readSource(makeGlb(same)), has).failures.join(), /cannot be told/);
});

test('every piece by its name, each with its own points', () => {
  const missing = dump(usual);
  missing.meshes.pop();
  missing.others = ['StaticMesh /Game/Models/part/everything'];
  assert.match(checkImported(source(), missing).failures.join('; '), /cell_1_0_5 is missing.*everything/);
  const swapped = dump(usual);
  [swapped.meshes[0].points, swapped.meshes[1].points] = [swapped.meshes[1].points, swapped.meshes[0].points];
  assert.notDeepEqual(checkImported(source(), swapped).failures, []);
  const short = dump(usual);
  short.meshes[0].points.pop();
  assert.notDeepEqual(checkImported(source(), short).failures, []);
  const moved = dump(usual);
  for (const mesh of moved.meshes) mesh.points = mesh.points.map(([x, y, z]) => [x + 25, y, z]);
  assert.notDeepEqual(checkImported(source(), moved).failures, []);
});

test('the materials keep their names', () => {
  const renamed = dump(usual);
  renamed.meshes[0].slots = ['Material_0', 'cut'];
  assert.match(checkImported(source(), renamed).failures.join(), /cell_0_0_0 has the materials Material_0, cut: cut, steel wanted/);
});

// The tank's cannon is at (-1, 4, -9), facing ahead.
const AT = [-1, 4, -9];
const drawn = (names, turn = 90) => names.map((name) => ({ model: name, at_cm: placeOf(name, AT), yaw: turn }));
const shown = (after = ['1_0_5'], turn = 90) => ({
  finished: true, shells: 2,
  before: { boxes: false, cubes: ['0_0_0', '1_0_5'], drawn: drawn(['cell_0_0_0', 'cell_1_0_5'], turn) },
  after: { boxes: false, cubes: after, drawn: drawn(after.map((cube) => `cell_${cube}`), turn) },
});
const boxes = (after = ['1_0_5']) => ({ finished: true, shells: 2, before: { boxes: true, cubes: ['0_0_0', '1_0_5'], drawn: [] }, after: { boxes: true, cubes: after, drawn: [] } });
const show = (models, plain = boxes(), turn = 90) => checkShown(source(), turn, AT, models, plain);

test('where a piece goes, from its name alone', () => assert.deepEqual(placeOf('cell_1_0_5', AT), [175, 25, 225]));

test('where it goes in a part that faces another way', () => {
  // The vehicle's right front wheel, backwards: its cube is in the machine's cell 2, 0, -4.
  assert.deepEqual(placeOf('cell_0_0_1', [2, 0, -3], [0, 0, 1]), [175, 125, 25]);
  // Facing to the right, what is behind is to the left, and what is to the right is behind: cell -5, 0, 1.
  assert.deepEqual(placeOf('cell_1_0_5', [0, 0, 0], [1, 0, 0]), [-75, -225, 25]);
});

test('shown right: each piece at its place, and a hit takes the same cubes as from boxes', () => assert.deepEqual(show(shown()), []));

test('what is shown wrong is said', () => {
  const broken = (change, plain) => { const run = shown(); change(run); return show(run, plain).join('; '); };
  assert.match(broken((run) => { run.finished = false; }), /not played to its end/);
  assert.match(broken((run) => { run.before.drawn.pop(); }), /before the hit/);
  assert.match(broken((run) => { run.before.drawn[0].at_cm = [0, 0, 0]; }), /cell_0_0_0 is at 0, 0, 0/);
  assert.match(broken((run) => { run.before.drawn[0].yaw = 0; }), /turned by 0/);
  assert.match(broken((run) => { run.after.drawn = run.before.drawn; }), /after the hit/);
  assert.match(broken(() => {}, boxes(['0_0_0'])), /not the same cubes/);
  assert.match(show(shown(['0_0_0', '1_0_5']), boxes(['0_0_0', '1_0_5'])).join(), /took no cube/);
  assert.match(broken((run) => { run.after.boxes = true; }), /after the hit the boxes are seen over the models/);
  assert.match(broken(() => {}, { ...boxes(), before: { ...boxes().before, boxes: false } }), /before the hit no boxes are seen/);
  // The same cubes, but after more shells: not the same hit.
  assert.match(broken(() => {}, { ...boxes(), shells: 3 }), /2 shells with models, 3 with boxes/);
  assert.match(broken((run) => { delete run.shells; }, { ...boxes(), shells: undefined }), /undefined shells with models/);
  assert.match(broken((run) => { run.shells = 0; }, { ...boxes(), shells: 0 }), /0 shells with models/);
  // Boxes that were not boxes prove nothing.
  assert.match(show(shown(), shown()).join(), /drawn with models/);
  assert.notDeepEqual(show({}, {}), []);
});

test('a turn all the way round is no turn', () => assert.deepEqual(show(shown(['1_0_5'], -270)), []));

test('only the file the manifest names', () => {
  const file = makeGlb(CELLS);
  const line = `${createHash('sha256').update(file).digest('hex')}\t${file.length}\tmodels/part.glb`;
  assert.deepEqual(checkManifest(file, `# a comment\n${line}\n`, 'models/part.glb'), []);
  assert.match(checkManifest(file, line, 'models/other.glb').join(), /not in assets.manifest/);
  assert.match(checkManifest(Buffer.from('else'), line, 'models/part.glb').join(), /not the file/);
});
