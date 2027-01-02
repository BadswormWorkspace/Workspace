import assert from 'node:assert/strict';
import { test } from 'node:test';
import { exportHeader, parseConstants, parseResource, parseValue } from '../export-rules.mjs';

test('reads every kind of value the game files hold', () => {
  assert.equal(parseValue('-12.5'), -12.5);
  assert.equal(parseValue('1e-05'), 1e-5);
  assert.equal(parseValue('true'), true);
  assert.equal(parseValue('&"wheel"'), 'wheel');
  assert.equal(parseValue('"a, (b) \\"c\\""'), 'a, (b) "c"');
  assert.deepEqual(parseValue('Vector3i(0, -1, 2)'), [0, -1, 2]);
  assert.deepEqual(parseValue('Color(0.9, 0.7, 0.2, 1)'), [0.9, 0.7, 0.2, 1]);
  assert.deepEqual(parseValue('Array[Vector3i]([Vector3i(0, 0, 0), Vector3i(1, 0, 0)])'), [[0, 0, 0], [1, 0, 0]]);
  assert.deepEqual(parseValue('Array[Dictionary]([\n{"type": &"gun", "mount": Vector3i(0, 5, 0)}\n])'), [{ type: 'gun', mount: [0, 5, 0] }]);
  assert.equal(parseValue('ExtResource("1_module")'), null);
});

test('stops at a value it does not know, or that goes on after its end', () => {
  assert.throws(() => parseValue('Basis(1, 2)'), /Basis/);
  assert.throws(() => parseValue('3 4'), /after/);
  assert.throws(() => parseValue('[1, 2'), /end/);
});

test('reads the properties of the resource only, also over several lines', () => {
  const text = '[gd_resource type="Resource" format=3]\n\n[ext_resource type="Script" path="x" id="1"]\n\n[resource]\nscript = ExtResource("1")\nid = &"core"\ncubes = Array[Vector3i]([Vector3i(0, 0, 0),\nVector3i(1, 0, 0)])\ncube_mass = 1.25\n';
  assert.deepEqual(parseResource(text), { script: null, id: 'core', cubes: [[0, 0, 0], [1, 0, 0]], cube_mass: 1.25 });
});

test('reads constants in numbers and in degrees', () => {
  const text = '## const NOT := 1\nconst MAX_STEER := deg_to_rad(90.0)\nconst GRIP := 6.0\nconst REACH: float = 1.5\nconst UP := Vector3i(0, 1, 0)\n';
  const found = parseConstants(text, ['MAX_STEER', 'GRIP', 'REACH']);
  assert.ok(Math.abs(found.MAX_STEER - Math.PI / 2) < 1e-12);
  assert.equal(found.GRIP, 6);
  assert.equal(found.REACH, 1.5);
  assert.throws(() => parseConstants(text, ['BRAKE']), /BRAKE/);
  assert.throws(() => parseConstants(text, ['UP']), /UP/);
});

const game = {
  'scripts/robots/car_handling.gd': ['MAX_STEER', 'MIN_STEER', 'STEER_RATE', 'REVERSE_SHARE', 'BRAKE', 'DRAG', 'GRIP', 'MIN_WHEELBASE'].map((name, i) => `const ${name} := ${i + 1}.0`).join('\n'),
  'scripts/robots/side_pull.gd': 'const TRACKS_SHARE := 0.5\nconst WHEELS_SHARE := 0.25\nconst MIDDLE := 0.25',
  'scripts/robots/robot_module.gd': 'const CELL_SIZE := 0.5\nconst MUZZLE_REACH := 0.35',
  'scripts/robots/hole_rule.gd': 'const PROBE := 0.05\nconst DEPTH_WEIGHT := 0.5\nconst REACH := 1.5',
  'scripts/robots/bonus_rules.gd': 'const SHIELDED_DAMAGE := 0.75',
  'scripts/workshop/inventory.gd': 'const SCRAP_PER_CUBE := 0.5',
  'scripts/arena.gd': 'const PICKUP_RADIUS := 2.5\nconst PICKUP_HEIGHT := 3.0',
  'scripts/projectile_system.gd': 'const LIFETIME := 3.0\n@export var impulse_per_speed := 0.15',
  'scripts/robots/module_type.gd': '@export_range(0.0, 1.0) var working_threshold := 0.6\n@export_range(0.0, 1.0) var damaged_threshold := 0.25\n@export var thrust := 0.0\n@export var top_speed := 9.0\n@export var acceleration := 40.0\n@export var wheel_radius := 0.0\n@export var joint_turn_rate_degrees := 90.0\n@export var fire_interval := 0.5\n@export var projectile_speed := 60.0\n@export var damage := 10.0\n@export_range(0.0, 1.0) var blast_share := 0.0\n@export var blast_radius := 0.0\n@export var blast_push := 0.0\n@export_range(0.0, 360.0) var arc_degrees := 360.0\n@export_range(-90.0, 90.0) var min_pitch_degrees := -90.0\n@export_range(-90.0, 90.0) var max_pitch_degrees := 90.0',
  'data/robots/vehicle.tres': '[resource]\nmodules = Array[Dictionary]([\n{"type": &"gun", "cell": Vector3i(-1, 6, -5), "facing": Vector3i(0, 0, -1), "mount": Vector3i(0, 5, 0)}\n])',
  'data/robots/tank.tres': '[resource]\nmodules = Array[Dictionary]([\n{"type": &"heavy_cannon", "cell": Vector3i(0, 7, -2)}\n])',
  'data/modules/gun.tres': '[resource]\nid = &"gun"\ndisplay_name = "Gun"\nkind = 3\ncubes = Array[Vector3i]([Vector3i(0, 0, 0)])\ncube_health = 60.0\ncube_mass = 0.625\ncolor = Color(0.85, 0.3, 0.25, 1)\nblocked_faces = Array[Vector3i]([Vector3i(0, 0, -1)])\nmuzzle_cube = Vector3i(0, 0, -1)\nmuzzle_offset = Vector3(0, 0, -0.25)\ndamage = 12.0\narc_degrees = 120.0\nshields_neighbours = true',
  'data/modules/heavy_cannon.tres': '[resource]\nid = &"heavy_cannon"\ndisplay_name = "Heavy cannon"\nkind = 3\ncubes = Array[Vector3i]([Vector3i(0, 0, 0)])\ncube_health = 60.0\ncube_mass = 10.0\ncolor = Color(0.7, 0.2, 0.2, 1)',
};
const scenarios = { hz: 60, scenarios: [{ name: 'one', cannon: true, lose: 'left', lose_at: 30, wall: true, phases: [{ name: 'go', frames: 90, throttle: 0.5, steer: -1 }] }],
  shots: [{ name: 'ring', machine: 'tank', damage: 45, times: 3, direction: [0, 0, -1], at: [[0, 1.5, 2]] }] };
const read = (path) => { if (!(path in game)) throw new Error(`no ${path}`); return game[path]; };

test('writes the parts, the vehicle, the constants and the scenarios', () => {
  const text = exportHeader(read, scenarios, 'abc1234');
  assert.match(text, /abc1234/);
  assert.match(text, /\.Id = "gun", \.Name = "Gun", \.Is = Kind::Weapon/);
  assert.match(text, /\.BlockedFaces = \{ \{ 0, 0, -1 \} \}/);
  assert.match(text, /\.WorkingFrom = 0\.6, \.StoppedFrom = 0\.25/);
  assert.match(text, /\.Type = "gun", \.At = \{ -1, 6, -5 \}, \.Facing = \{ 0, 0, -1 \}, \.bMounted = true, \.Mount = \{ 0, 5, 0 \}/);
  assert.match(text, /constexpr double Brake = 5\.0;/);
  assert.match(text, /\.Name = "one", \.bCannon = true, \.Lose = "left", \.LoseAt = 30, \.bWall = true/);
  assert.match(text, /\{ "go", 90, 0\.5, -1\.0 \}/);
  assert.match(text, /\.bShields = true, \.TurnRate = 90\.0, \.MuzzleCube = \{ 0, 0, -1 \}, \.MuzzleOffset = \{ 0\.0, 0\.0, -0\.25 \}/);
  assert.match(text, /\.Damage = 12\.0, \.BlastShare = 0\.0/);
  assert.match(text, /\.Arc = 120\.0, \.LowestPitch = -90\.0, \.HighestPitch = 90\.0/);
  assert.match(text, /Tank = \{\n\t\{ \.Type = "heavy_cannon", \.At = \{ 0, 7, -2 \}/);
  assert.match(text, /\.Name = "ring", \.bTank = true, \.Damage = 45\.0, \.Times = 3, \.Direction = \{ 0\.0, 0\.0, -1\.0 \}/);
  assert.match(text, /constexpr double ShieldedDamage = 0\.75;/);
  assert.match(text, /constexpr double ImpulsePerSpeed = 0\.15;/);
});

test('refuses a part it cannot place and a file that is missing', () => {
  const up = { ...game, 'data/robots/vehicle.tres': game['data/robots/vehicle.tres'].replace('"facing": Vector3i(0, 0, -1)', '"facing": Vector3i(0, 1, 0)') };
  assert.throws(() => exportHeader((path) => up[path], scenarios, 'x'), /facing/);
  const { 'data/modules/gun.tres': gone, ...less } = game;
  assert.throws(() => exportHeader((path) => { if (!(path in less)) throw new Error(`no ${path}`); return less[path]; }, scenarios, 'x'), /gun/);
});
