// Writes the numbers of the Scrap Arena rules as C++ data, read from the game's
// own files at one commit, so that none is typed twice (issue #398).
//
//   node tools/export-rules.mjs           writes GameData.h
//   node tools/export-rules.mjs --check   fails when GameData.h is out of date
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

export const GAME_COMMIT = '285d703';
const here = dirname(fileURLToPath(import.meta.url));
const target = join(here, '../project/Source/ScrapTrial/Rules/GameData.h');

/** One value as Godot writes it in a .tres file. Resources it points to are null. */
export function parseValue(text) {
  let at = 0;
  const fail = (why) => { throw new Error(`${why} at "${text.slice(at, at + 30)}"`); };
  const space = () => { while (/\s/.test(text[at] ?? '')) at++; };
  const take = (mark) => {
    space();
    if (at >= text.length) fail(`the value has no end, ${mark} expected`);
    if (text[at] !== mark) fail(`${mark} expected`);
    at++;
  };
  const list = (close, item) => {
    const found = [];
    for (space(); text[at] !== close; space()) {
      if (at >= text.length) fail('the value has no end');
      if (found.length) take(',');
      space();
      if (text[at] === close) break;
      found.push(item());
    }
    at++;
    return found;
  };
  const value = () => {
    space();
    const rest = text.slice(at);
    const string = /^&?"((?:[^"\\]|\\.)*)"/.exec(rest);
    if (string) { at += string[0].length; return string[1].replace(/\\(.)/g, '$1'); }
    const number = /^-?\d+(?:\.\d+)?(?:e[+-]?\d+)?/.exec(rest);
    if (number) { at += number[0].length; return Number(number[0]); }
    if (rest[0] === '[') { at++; return list(']', value); }
    if (rest[0] === '{') {
      at++;
      return Object.fromEntries(list('}', () => { const key = value(); take(':'); return [key, value()]; }));
    }
    const word = /^(true|false|null)\b/.exec(rest);
    if (word) { at += word[0].length; return JSON.parse(word[0]); }
    const array = /^Array\[\w+\]\(/.exec(rest);
    if (array) { at += array[0].length; const found = value(); take(')'); return found; }
    const call = /^(Vector2i?|Vector3i?|Color|ExtResource|SubResource)\(/.exec(rest);
    if (!call) fail('unknown value');
    at += call[0].length;
    const found = list(')', value);
    return call[1].endsWith('Resource') ? null : found;
  };
  const found = value();
  space();
  if (at < text.length) fail('more text after the value');
  return found;
}

/** The properties of the [resource] section of a .tres file. */
export function parseResource(text) {
  const body = text.replace(/\r/g, '').split(/^\[resource\]\n/m)[1];
  if (body === undefined) throw new Error('no [resource] section');
  const starts = [...body.matchAll(/^(\w+) = /gm)];
  return Object.fromEntries(starts.map((start, i) => [start[1],
    parseValue(body.slice(start.index + start[0].length, starts[i + 1]?.index))]));
}

const numberOf = (text) => {
  const degrees = /^deg_to_rad\((-?[\d.]+)\)$/.exec(text);
  const number = degrees ? Number(degrees[1]) * Math.PI / 180 : Number(text);
  return text !== '' && Number.isFinite(number) ? number : undefined;
};

/** The named constants of a GDScript file. */
export function parseConstants(text, names) {
  return Object.fromEntries(names.map((name) => {
    const line = new RegExp(`^const ${name}\\s*(?::\\s*\\w+\\s*)?:?=\\s*(.+?)\\s*$`, 'm').exec(text);
    const number = line && numberOf(line[1]);
    if (number === null || number === undefined) throw new Error(`no number for the constant ${name}`);
    return [name, number];
  }));
}

/** The values a module has when its file does not say. */
export function parseDefaults(text, names) {
  return Object.fromEntries(names.map((name) => {
    const line = new RegExp(`^@export\\S*(?:\\(.*\\))? ?(?:.*\\) )?var ${name}\\s*:?=\\s*(.+?)\\s*$`, 'm').exec(text);
    const number = line && numberOf(line[1]);
    if (number === null || number === undefined) throw new Error(`no default for ${name}`);
    return [name, number];
  }));
}

const KINDS = ['Structure', 'Core', 'Locomotion', 'Weapon', 'Joint'];
const HANDLINGS = ['Free', 'Tracks', 'Car'];
const vector = (at) => `{ ${at.map(real).join(', ')} }`;
const real = (number) => (Number.isInteger(number) ? `${number}.0` : String(number));
const quote = (text) => JSON.stringify(text);
const cell = (at) => `{ ${at.join(', ')} }`;
const cells = (all) => (all.length ? `{ ${all.map(cell).join(', ')} }` : '{}');

/** The header. read gives a file of the game by its path from the game's folder. */
export function exportHeader(read, scenarios, commit) {
  const design = parseResource(read('data/robots/vehicle.tres'));
  const tank = parseResource(read('data/robots/tank.tres'));
  const defaults = parseDefaults(read('scripts/robots/module_type.gd'),
    ['working_threshold', 'damaged_threshold', 'thrust', 'top_speed', 'acceleration', 'wheel_radius', 'joint_turn_rate_degrees',
      'fire_interval', 'projectile_speed', 'damage', 'blast_share', 'blast_radius', 'blast_push', 'arc_degrees', 'min_pitch_degrees', 'max_pitch_degrees']);
  const types = [...new Set([...design.modules, ...tank.modules].map((m) => m.type).concat('heavy_cannon'))].map((id) => {
    const type = { kind: 0, handling: 0, blocked_faces: [], section_axes: [0, 0, 0], shields_neighbours: false, muzzle_cube: [0, 0, 0], muzzle_offset: [0, 0, 0], ...defaults, ...parseResource(read(`data/modules/${id}.tres`)) };
    for (const needed of ['id', 'display_name', 'cubes', 'cube_health', 'cube_mass', 'color']) {
      if (type[needed] === undefined) throw new Error(`${id} has no ${needed}`);
    }
    return `\t{ .Id = ${quote(type.id)}, .Name = ${quote(type.display_name)}, .Is = Kind::${KINDS[type.kind]},\n`
      + `\t  .Cubes = ${cells(type.cubes)},\n`
      + `\t  .CubeHealth = ${real(type.cube_health)}, .CubeMass = ${real(type.cube_mass)}, .Color = { ${type.color.slice(0, 3).map(real).join(', ')} },\n`
      + `\t  .BlockedFaces = ${cells(type.blocked_faces)},\n`
      + `\t  .WorkingFrom = ${real(type.working_threshold)}, .StoppedFrom = ${real(type.damaged_threshold)},\n`
      + `\t  .Thrust = ${real(type.thrust)}, .Drives = Handling::${HANDLINGS[type.handling]}, .TopSpeed = ${real(type.top_speed)}, .Acceleration = ${real(type.acceleration)},\n`
      + `\t  .WheelRadius = ${real(type.wheel_radius)}, .SectionAxes = ${cell(type.section_axes)},\n`
      + `\t  .bShields = ${type.shields_neighbours}, .TurnRate = ${real(type.joint_turn_rate_degrees)}, .MuzzleCube = ${cell(type.muzzle_cube)}, .MuzzleOffset = ${vector(type.muzzle_offset)},\n`
      + `\t  .FireInterval = ${real(type.fire_interval)}, .ShotSpeed = ${real(type.projectile_speed)}, .Damage = ${real(type.damage)}, .BlastShare = ${real(type.blast_share)}, .BlastRadius = ${real(type.blast_radius)}, .BlastPush = ${real(type.blast_push)},\n`
      + `\t  .Arc = ${real(type.arc_degrees)}, .LowestPitch = ${real(type.min_pitch_degrees)}, .HighestPitch = ${real(type.max_pitch_degrees)} },`;
  });
  const place = (m) => {
    const facing = m.facing ?? [0, 0, -1];
    if (facing[1] !== 0) throw new Error(`${m.type}: a part facing up or down is not in the trial, facing ${facing}`);
    return `\t{ .Type = ${quote(m.type)}, .At = ${cell(m.cell)}, .Facing = ${cell(facing)}, .bMounted = ${Boolean(m.mount)}, .Mount = ${cell(m.mount ?? [0, 0, 0])} },`;
  };
  const plays = scenarios.scenarios.map((s) => `\t{ .Name = ${quote(s.name)}, .bCannon = ${s.cannon}, .Lose = ${quote(s.lose)}, .LoseAt = ${s.lose_at}, .bWall = ${Boolean(s.wall)},\n`
    + `\t  .Phases = { ${s.phases.map((p) => `{ ${quote(p.name)}, ${p.frames}, ${real(p.throttle)}, ${real(p.steer)} }`).join(', ')} } },`);

  const volleys = (scenarios.shots ?? []).map((s) => `\t{ .Name = ${quote(s.name)}, .bTank = ${s.machine === 'tank'}, .Damage = ${real(s.damage)}, .Times = ${s.times}, .Direction = ${vector(s.direction)},\n`
    + `\t  .At = { ${s.at.map(vector).join(', ')} } },`);

  const car = parseConstants(read('scripts/robots/car_handling.gd'),
    ['MAX_STEER', 'MIN_STEER', 'STEER_RATE', 'REVERSE_SHARE', 'BRAKE', 'DRAG', 'GRIP', 'MIN_WHEELBASE']);
  const pull = parseConstants(read('scripts/robots/side_pull.gd'), ['TRACKS_SHARE', 'WHEELS_SHARE', 'MIDDLE']);
  const size = parseConstants(read('scripts/robots/robot_module.gd'), ['CELL_SIZE', 'MUZZLE_REACH']);
  const hole = parseConstants(read('scripts/robots/hole_rule.gd'), ['PROBE', 'DEPTH_WEIGHT', 'REACH']);
  const salvage = {
    ...parseConstants(read('scripts/robots/bonus_rules.gd'), ['SHIELDED_DAMAGE']),
    ...parseConstants(read('scripts/workshop/inventory.gd'), ['SCRAP_PER_CUBE']),
    ...parseConstants(read('scripts/arena.gd'), ['PICKUP_RADIUS', 'PICKUP_HEIGHT']),
    ...parseConstants(read('scripts/projectile_system.gd'), ['LIFETIME']),
    ...parseDefaults(read('scripts/projectile_system.gd'), ['impulse_per_speed']),
  };
  const camel = (name) => name.toLowerCase().replace(/(?:^|_)(\w)/g, (_, letter) => letter.toUpperCase());
  const constants = Object.entries({ ...car, ...pull, ...size, ...hole, ...salvage }).map(([name, number]) => `constexpr double ${camel(name)} = ${real(number)};`);

  return `// Written by tools/export-rules.mjs from the Scrap Arena game at ${commit}
// and from scenarios.json. Do not edit: run the script again.
#pragma once

#include "Types.h"

namespace Scrap::Data
{
constexpr const char* GameCommit = ${quote(commit)};
constexpr int Hertz = ${scenarios.hz};

// Angles in radians, lengths in metres, times in seconds.
${constants.join('\n')}

inline const std::vector<PartType> Types = {
${types.join('\n')}
};

inline const std::vector<Placement> Vehicle = {
${design.modules.map(place).join('\n')}
};

inline const std::vector<Placement> Tank = {
${tank.modules.map(place).join('\n')}
};

inline const std::vector<Scenario> Scenarios = {
${plays.join('\n')}
};

inline const std::vector<Volley> Volleys = {
${volleys.join('\n')}
};
}
`;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const read = (path) => execFileSync('git', ['show', `${GAME_COMMIT}:projects/scrap-arena/game/${path}`], { cwd: here, encoding: 'utf8', maxBuffer: 1 << 24 });
  const text = exportHeader(read, JSON.parse(readFileSync(join(here, '../scenarios.json'), 'utf8')), GAME_COMMIT);
  if (process.argv.includes('--check')) {
    let there = '';
    try { there = readFileSync(target, 'utf8').replace(/\r/g, ''); } catch { /* missing: reported below */ }
    if (there !== text) { console.error('GameData.h is not what the game and scenarios.json give: run tools/export-rules.mjs'); process.exit(1); }
    console.log(`GameData.h is up to date with ${GAME_COMMIT}`);
  } else {
    writeFileSync(target, text);
    console.log(`written from ${GAME_COMMIT}: ${target}`);
  }
}
