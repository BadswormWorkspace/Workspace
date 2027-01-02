import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { exportPieces, parseTable } from '../export-pieces.mjs';
import { layOut, LETTERS } from '../read-kit.mjs';

const numbers = (names) => names.map((name, i) => `const ${name} := ${i + 1}.0`).join('\n');
const game = {
  'scripts/structures/piece_type.gd': '@export var density := 8.0\nconst CUBE_HEALTH := {&"brick": 15.0, &"steel": 40.0, &"sheet_metal": 16.0}\nconst IMPACT_MULTIPLIER := {&"brick": 2.0}\n',
  'scripts/structures/support_graph.gd': numbers(['EPSILON']),
  'scripts/structures/cube_hits.gd': numbers(['TIE']),
  'scripts/structures/building_piece.gd': numbers(['JOINT']),
  'scripts/structures/piece_view.gd': numbers(['CRACK_MIN_SIDE', 'MAX_CRACKS']),
  'scripts/structures/building.gd': numbers(['CRUMBLE_CUBES', 'BREAKS_PER_STEP', 'MAX_BROKEN_FALLING']),
  'scripts/structures/falling_piece.gd': numbers(['CRUSH_PER_MASS_SPEED', 'MIN_CRUSH_SPEED', 'MAX_CRUSH', 'STRIKE_COOLDOWN', 'REST_SPEED', 'REST_SECONDS', 'MAX_FALL_SECONDS',
    'MAX_FREEZE_SPEED', 'REST_PROBE', 'SMALL_DEBRIS', 'LANDING_MIN_SPEED', 'LANDING_WINDOW', 'LANDING_PER_MASS_SPEED', 'MAX_REBOUND']),
  'scripts/chains/explosion.gd': numbers(['SHIELD_SHARE', 'BRICK_SHARE', 'TOUCH']),
  'scripts/robots/robot_body.gd': numbers(['FRAGMENT_SPEED']),
  'scripts/robots/cube_fragment.gd': numbers(['MAX_ALIVE']),
};
const piece = (more) => `[gd_resource type="Resource"]\n\n[resource]\nid = "roof"\nsurface = &"steel"\nsize = Vector3(1, 0.5, 0.5)\n${more}\n`;
const kit = { roof: { grid: [2, 1, 1], layers: [['s#']] } };
const exported = (more, cubes = kit) => exportPieces((path) => { const text = game[path] ?? (path === 'data/structures/roof.tres' ? piece(more) : null); assert.ok(text, path); return text; }, cubes, 'abc1234');

test('steel is sheet metal only where the piece says so', () => {
  assert.match(exported('sheet_metal = true'), /\.Id = "roof", \.Grid = \{ 2, 1, 1 \}, \.Density = 8\.0, \.Cubes =\n\t\t"mm"/);
  assert.match(exported('density = 2.5'), /\.Density = 2\.5, \.Cubes =\n\t\t"ss"/);
});

test('a material strikes as the game says, and once where it says nothing', () => {
  const text = exported('');
  assert.match(text, /\{ 'b', 15\.0, 2\.0 \}/);
  assert.match(text, /\{ 's', 40\.0, 1\.0 \}/);
  assert.match(text, /constexpr double CrackMinSide = 1\.0;/);
});

test('it stops when the cubes do not fill the piece', () => {
  assert.throws(() => exported('', { roof: { grid: [3, 1, 1], layers: [['s##']] } }), /roof is/);
  assert.throws(() => exported('', { roof: { grid: [2, 1, 1], layers: [['s']] } }), /1 cells/);
  assert.throws(() => parseTable('const OTHER := 1', 'CUBE_HEALTH'), /CUBE_HEALTH/);
});

test('the cubes of the kit are as many as the landing table counts', () => {
  const real = JSON.parse(readFileSync(new URL('../../kit-cubes.json', import.meta.url), 'utf8'));
  const count = (id) => real[id].layers.flat().join('').replaceAll('.', '').length;
  const wanted = { window_wall: 72, brick_wall: 72, floor_slab: 400, concrete_wall: 72, concrete_pillar: 36, steel_beam: 20, corrugated_roof: 200 };
  for (const [id, cubes] of Object.entries(wanted)) assert.equal(count(id), cubes, id);
  assert.equal(real.window_wall.layers.flat().join('').split(LETTERS.glass).length - 1, 12);
});

test('cubes are laid out along x, then z, then up, with a dot where there is none', () => {
  const cubes = new Map([['0,0,0', 'c'], ['1,0,1', 'b'], ['0,1,0', 'g']]);
  assert.deepEqual(layOut(cubes), { grid: [2, 2, 2], layers: [['c.', '.b'], ['g.', '..']] });
});
