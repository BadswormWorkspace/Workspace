// Writes kit-cubes.json: which cells of each building piece have a cube, and of what.
// The game reads that from its models, which are not in Git: so this needs a folder
// that has them, and what it writes lets everything else do without.
//
//   node tools/read-kit.mjs <folder with the *_cubes.glb>
//
// The rule is piece_type.gd's: a cube is made of the surface that covers the most of
// it, cut faces left out; of its piece's own where all its faces are cut.
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

export const PIECES = ['brick_wall', 'concrete_pillar', 'concrete_wall', 'corrugated_roof', 'floor_slab', 'steel_beam', 'window_wall'];
/** One letter for each material; '#' is the piece's own, '.' is no cube. */
export const LETTERS = { glass: 'g', wood: 'w', brick: 'b', concrete: 'c', steel: 's', asphalt: 'a' };

const WIDTHS = { 5121: 'readUInt8', 5123: 'readUInt16LE', 5125: 'readUInt32LE', 5126: 'readFloatLE' };
const BYTES = { 5121: 1, 5123: 2, 5125: 4, 5126: 4 };

/** The two parts of a .glb: what it holds, and its numbers. */
export function parseGlb(file) {
  if (file.toString('latin1', 0, 4) !== 'glTF') throw new Error('not a .glb');
  const length = file.readUInt32LE(12);
  const json = JSON.parse(file.toString('utf8', 20, 20 + length));
  return { json, numbers: file.subarray(20 + length + 8) };
}

export function readAccessor({ json, numbers }, index, width) {
  const accessor = json.accessors[index];
  const view = json.bufferViews[accessor.bufferView];
  const size = BYTES[accessor.componentType];
  const stride = view.byteStride ?? size * width;
  const start = (view.byteOffset ?? 0) + (accessor.byteOffset ?? 0);
  return Array.from({ length: accessor.count }, (_, i) => Array.from({ length: width },
    (_, k) => numbers[WIDTHS[accessor.componentType]](start + i * stride + k * size)));
}

function areaOf(glb, primitive) {
  const points = readAccessor(glb, primitive.attributes.POSITION, 3);
  const order = primitive.indices === undefined ? points.map((_, i) => i) : readAccessor(glb, primitive.indices, 1).map(([i]) => i);
  let area = 0;
  for (let i = 0; i + 2 < order.length; i += 3) {
    const [a, b, c] = [points[order[i]], points[order[i + 1]], points[order[i + 2]]];
    const u = b.map((n, k) => n - a[k]);
    const v = c.map((n, k) => n - a[k]);
    area += Math.hypot(u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]) / 2;
  }
  return area;
}

/** The letter of each cube by its cell, 'x,y,z'. */
export function readCubes(glb) {
  const cubes = new Map();
  for (const node of glb.json.nodes) {
    const cell = /^cell_(\d+)_(\d+)_(\d+)$/.exec(node.name ?? '');
    if (!cell || node.mesh === undefined) continue;
    const areas = {};
    for (const primitive of glb.json.meshes[node.mesh].primitives) {
      const name = glb.json.materials?.[primitive.material]?.name ?? '#';
      if (name !== 'cut') areas[name] = (areas[name] ?? 0) + areaOf(glb, primitive);
    }
    const [largest] = Object.entries(areas).sort((a, b) => b[1] - a[1])[0] ?? ['#'];
    const letter = largest === '#' ? '#' : LETTERS[largest];
    if (!letter) throw new Error(`cube ${cell[0]} is of ${largest}, which has no letter`);
    cubes.set(cell.slice(1).map(Number).join(','), letter);
  }
  if (!cubes.size) throw new Error('no cubes in it');
  return cubes;
}

/** A row along x for each z, all those of the lowest layer first: the order the game reads cubes in. */
export function layOut(cubes) {
  const cells = [...cubes.keys()].map((key) => key.split(',').map(Number));
  const grid = [0, 1, 2].map((axis) => Math.max(...cells.map((cell) => cell[axis])) + 1);
  const layers = Array.from({ length: grid[1] }, (_, y) => Array.from({ length: grid[2] },
    (_, z) => Array.from({ length: grid[0] }, (_, x) => cubes.get(`${x},${y},${z}`) ?? '.').join('')));
  return { grid, layers };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const folder = process.argv[2];
  if (!folder) { console.error('give the folder with the *_cubes.glb'); process.exit(2); }
  const pieces = PIECES.map((id) => [id, layOut(readCubes(parseGlb(readFileSync(join(folder, `${id}_cubes.glb`)))))]);
  const text = `{\n${pieces.map(([id, { grid, layers }]) => `  ${JSON.stringify(id)}: { "grid": ${JSON.stringify(grid)}, "layers": [\n`
    + `${layers.map((rows) => `    ${JSON.stringify(rows)}`).join(',\n')} ] }`).join(',\n')}\n}\n`;
  writeFileSync(join(dirname(fileURLToPath(import.meta.url)), '../kit-cubes.json'), text);
  console.log(pieces.map(([id, { grid, layers }]) => `${id} ${grid.join('x')}: ${[...layers.flat().join('').matchAll(/[^.]/g)].length} cubes`).join('\n'));
}
