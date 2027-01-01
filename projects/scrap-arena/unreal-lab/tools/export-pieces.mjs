// Writes the numbers of the buildings as C++ data: the rules from the game's own files at
// one commit, the cubes of each piece from kit-cubes.json (read-kit.mjs).
//
//   node tools/export-pieces.mjs           writes PieceData.h
//   node tools/export-pieces.mjs --check   fails when PieceData.h is out of date
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { GAME_COMMIT, parseConstants, parseDefaults, parseResource, parseValue } from './export-rules.mjs';
import { LETTERS } from './read-kit.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const target = join(here, '../project/Source/ScrapTrial/Rules/PieceData.h');

/** In the game sheet metal is steel of a piece that says so: here it has its own letter. */
const SHEET_METAL = 'm';
const real = (number) => (Number.isInteger(number) ? `${number}.0` : String(number));

/** A constant that is a table from material to number. */
export function parseTable(text, name) {
  const line = new RegExp(`^const ${name} := (\\{.*\\})\\s*$`, 'm').exec(text);
  if (!line) throw new Error(`no table ${name}`);
  return parseValue(line[1]);
}

export function exportPieces(read, kit, commit) {
  const source = read('scripts/structures/piece_type.gd');
  const { density } = parseDefaults(source, ['density']);
  const letters = { ...LETTERS, sheet_metal: SHEET_METAL };
  const health = parseTable(source, 'CUBE_HEALTH');
  const impact = parseTable(source, 'IMPACT_MULTIPLIER');
  const materials = Object.entries(health).map(([name, number]) => {
    if (!letters[name]) throw new Error(`${name} has no letter`);
    return `\t{ '${letters[name]}', ${real(number)}, ${real(impact[name] ?? 1)} },`;
  });

  const pieces = Object.entries(kit).map(([id, { grid, layers }]) => {
    const type = { density, sheet_metal: false, ...parseResource(read(`data/structures/${id}.tres`)) };
    if (type.size.some((side, axis) => side !== grid[axis] * 0.5)) throw new Error(`${id} is ${type.size} m, and its cubes make ${grid.map((n) => n * 0.5)}`);
    const own = letters[type.surface];
    const rows = layers.flat().join('').replaceAll('#', own).replaceAll(LETTERS.steel, type.sheet_metal ? SHEET_METAL : LETTERS.steel);
    if (rows.length !== grid[0] * grid[1] * grid[2]) throw new Error(`${id} has ${rows.length} cells, not ${grid}`);
    // So long a text in one line would be hard to read: a layer on each.
    const layer = grid[0] * grid[2];
    const text = Array.from({ length: grid[1] }, (_, y) => `\n\t\t${JSON.stringify(rows.slice(y * layer, (y + 1) * layer))}`).join('');
    return `\t{ .Id = ${JSON.stringify(type.id)}, .Grid = { ${grid.join(', ')} }, .Density = ${real(type.density)}, .Cubes =${text} },`;
  });

  const from = (path, names) => parseConstants(read(path), names);
  const camel = (name) => name.toLowerCase().replace(/(?:^|_)(\w)/g, (_, letter) => letter.toUpperCase());
  const constants = Object.entries({
    ...from('scripts/structures/support_graph.gd', ['EPSILON']),
    ...from('scripts/structures/cube_hits.gd', ['TIE']),
    ...from('scripts/structures/building_piece.gd', ['JOINT']),
    ...from('scripts/structures/piece_view.gd', ['CRACK_MIN_SIDE', 'MAX_CRACKS']),
    ...from('scripts/structures/building.gd', ['CRUMBLE_CUBES', 'BREAKS_PER_STEP', 'MAX_BROKEN_FALLING']),
    ...from('scripts/structures/falling_piece.gd', ['CRUSH_PER_MASS_SPEED', 'MIN_CRUSH_SPEED', 'MAX_CRUSH', 'STRIKE_COOLDOWN', 'REST_SPEED', 'REST_SECONDS',
      'MAX_FALL_SECONDS', 'MAX_FREEZE_SPEED', 'REST_PROBE', 'SMALL_DEBRIS', 'LANDING_MIN_SPEED', 'LANDING_WINDOW', 'LANDING_PER_MASS_SPEED', 'MAX_REBOUND']),
    ...from('scripts/chains/explosion.gd', ['SHIELD_SHARE', 'BRICK_SHARE', 'TOUCH']),
    ...from('scripts/robots/robot_body.gd', ['FRAGMENT_SPEED']),
    ...from('scripts/robots/cube_fragment.gd', ['MAX_ALIVE']),
  }).map(([name, number]) => `constexpr double ${camel(name)} = ${real(number)};`);

  return `// Written by tools/export-pieces.mjs from the Scrap Arena game at ${commit}
// and from kit-cubes.json. Do not edit: run the script again.
#pragma once

#include "Pieces.h"

namespace Scrap::Data
{
// Lengths in metres, times in seconds, speeds in metres a second.
${constants.join('\n')}

/** Its letter in a piece's cubes, the health of a cube, and how much harder a blast or a landing strikes it. */
inline const std::vector<Material> Materials = {
${materials.join('\n')}
};

// The cubes of a piece: a letter for each cell, along x, then z, then y. '.' is none.
inline const std::vector<PieceType> Pieces = {
${pieces.join('\n')}
};
}
`;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const read = (path) => execFileSync('git', ['show', `${GAME_COMMIT}:projects/scrap-arena/game/${path}`], { cwd: here, encoding: 'utf8', maxBuffer: 1 << 24 });
  const text = exportPieces(read, JSON.parse(readFileSync(join(here, '../kit-cubes.json'), 'utf8')), GAME_COMMIT);
  if (process.argv.includes('--check')) {
    let there = '';
    try { there = readFileSync(target, 'utf8').replace(/\r/g, ''); } catch { /* missing: reported below */ }
    if (there !== text) { console.error('PieceData.h is not what the game and kit-cubes.json give: run tools/export-pieces.mjs'); process.exit(1); }
    console.log(`PieceData.h is up to date with ${GAME_COMMIT}`);
  } else {
    writeFileSync(target, text);
    console.log(`written from ${GAME_COMMIT}: ${target}`);
  }
}
