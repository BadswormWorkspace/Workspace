// Builds the Scrap Arena asset gallery's list from the files of the checkout: those in Git and
// those assets.manifest names, which the asset store restores (docs/asset-store/README.md).
//
//   node projects/scrap-arena/gallery/build.mjs            writes the list and the copies
//   node projects/scrap-arena/gallery/build.mjs --check    exits 1 if they are out of date
//   node projects/scrap-arena/gallery/build.mjs --references <folder>
//                                       also copies the owner's reference images, for this
//                                       computer only: Git ignores where they go
//
// It lists every image, video, sound and 3D model of the project and of its card.
// gallery.json says what each one is and what the owner has decided about it; a file no
// rule matches is listed as waiting for the owner's judgement, and named on the way. A video
// with sound is listed only if gallery.json says where its sound comes from.
//
// Workspace lets a page read its own card's folder only, so files that live elsewhere are
// copied into the card. No model, sound or art goes on GitHub (#230): Git ignores the copies
// and the list, and each checkout builds its own.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cp, mkdir, readFile, readdir, rm, stat, writeFile } from 'node:fs/promises';
import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { MANIFEST, readManifest } from '../../../scripts/asset-store/store.mjs';

export const PROJECT = 'projects/scrap-arena/';
export const CARD = 'workspace/2026-12-25_scrap-arena/';
const GALLERY = CARD + 'gallery/';
const COPIES = GALLERY + 'files/';
const LOCAL = GALLERY + 'local/';
// Sounds whose files may not be published or given to others (audio/README.md, "Files, sources
// and licences"): never listed nor copied, whatever Git tracks and gallery.json says. By the end
// of the folder's path, so that they stay out when the folder moves.
const PRIVATE = [/(^|\/)audio\/library\//, /(^|\/)audio\/tank\/e\//];
const TYPES = {
  image: ['.png', '.jpg', '.jpeg', '.webp', '.gif'],
  video: ['.mp4', '.webm'],
  sound: ['.wav', '.ogg', '.mp3'],
  model: ['.glb'],
};
export const STATUSES = ['approved', 'waiting', 'old'];
const FACETS = ['before', 'after'];

export const isPrivate = file => PRIVATE.some(pattern => pattern.test(file));
export const typeOf = file => Object.keys(TYPES).find(type => TYPES[type].includes(path.posix.extname(file).toLowerCase()));
/** How a rule names a file: card:captures/x.png or project:evidence/x.jpg. */
export const shortPath = file => file.startsWith(CARD) ? 'card:' + file.slice(CARD.length) : 'project:' + file.slice(PROJECT.length);
/** Where the page finds a file, from the gallery's own folder. */
export const pagePath = file => file.startsWith(CARD) ? '../' + file.slice(CARD.length) : 'files/' + file.slice(PROJECT.length);

/** Whether a video has an audio track: a sound handler in an MP4, an audio codec in a WebM. */
export const hasSound = bytes => /hdlr[\s\S]{8}soun|A_(OPUS|VORBIS|AAC|MPEG|PCM|FLAC)/.test(bytes.toString('latin1'));

/** The name of the file in words, without what its rule already says. */
export function titleOf(file) {
  const words = path.posix.basename(file).replace(/\.\w+$/, '').replace(/[-_]+/g, ' ').trim();
  return words[0].toUpperCase() + words.slice(1);
}

/** The FINISHES table of a build script: each finish's colours by material, in sRGB from 0 to 1. */
export function readFinishes(source) {
  const table = /^FINISHES = (\{[\s\S]*?^\})/m.exec(source);
  if (!table) throw new Error('No FINISHES table');
  const json = table[1].replace(/#.*$/gm, '').replaceAll('(', '[').replaceAll(')', ']').replace(/,(\s*[\]}])/g, '$1');
  return Object.entries(JSON.parse(json)).map(([name, [colours]]) => ({ name, colours }));
}

/**
 * The assets, newest first. files: [{ file, blob, date, sound }], as projectFiles gives them:
 * blob names the content; sound marks a video with an audio track. soundFrom says
 * where such a video's sound comes from, by short path; one it does not name is left out and
 * returned in unheard. A file with the same content as another is listed once,
 * where the card has it if it does; same says which listed file stands for it. A before and an after of the same view are one asset.
 */
export function listAssets(files, rules, soundFrom = {}) {
  const seen = new Map(), same = new Map(), unmatched = [], unheard = [];
  for (const entry of [...files].sort((a, b) => Number(b.file.startsWith(CARD)) - Number(a.file.startsWith(CARD)) || (a.file < b.file ? -1 : 1))) {
    const type = typeOf(entry.file);
    if (!type || entry.file.startsWith(GALLERY) || isPrivate(entry.file)) continue;
    const short = shortPath(entry.file);
    const rule = rules.find(candidate => new RegExp(candidate.match).test(short));
    if (rule?.skip) continue;
    if (entry.sound && !soundFrom[short]) { unheard.push(entry.file); continue; }
    if (seen.has(entry.blob)) { same.set(entry.file, seen.get(entry.blob).path); continue; }
    if (!rule) unmatched.push(entry.file);
    const { match, skip, ...said } = rule || { subject: 'Not sorted yet', status: 'waiting' };
    if (!STATUSES.includes(said.status)) throw new Error(`${match}: status must be one of ${STATUSES.join(', ')}`);
    seen.set(entry.blob, { type, title: titleOf(entry.file), ...said, date: entry.date, path: entry.file, src: pagePath(entry.file) });
  }
  const assets = [...seen.values()];
  const facet = asset => FACETS.find(name => new RegExp(`(^|-)${name}(?=[-.])`).test(path.posix.basename(asset.path)));
  const key = asset => path.posix.dirname(asset.path) + '/' + path.posix.basename(asset.path).replace(/(^|-)(before|after)(?=[-.])/, '$1*');
  const befores = new Map(assets.filter(asset => asset.type === 'image' && facet(asset) === 'before').map(asset => [key(asset), asset]));
  const paired = new Set();
  for (const after of assets) {
    const before = after.type === 'image' && facet(after) === 'after' && befores.get(key(after));
    if (!before) continue;
    after.before = { path: before.path, src: before.src };
    paired.add(before);
  }
  return {
    unmatched, unheard, same,
    assets: assets.filter(asset => !paired.has(asset)).sort((a, b) => a.date === b.date ? (a.path < b.path ? -1 : 1) : a.date < b.date ? 1 : -1),
  };
}

/** A vehicle's page: what each stage of its design has, or nothing where it is missing. */
export function vehiclePage(vehicle, assets, layout, finishes, same = new Map()) {
  const find = named => {
    const file = same.get(named) || named;
    const asset = assets.find(candidate => candidate.path === file || candidate.before?.path === file);
    if (!asset) throw new Error(`${vehicle.id}: ${file} is not an asset of the gallery`);
    return file;
  };
  const own = assets.filter(asset => asset.vehicle === vehicle.id);
  const stillOf = name => vehicle.stills?.replace('{finish}', name);
  const modelled = layout.design.filter(module => layout.types[module.type]?.model);
  return {
    id: vehicle.id, name: vehicle.name, about: vehicle.about, status: vehicle.status,
    sketches: (vehicle.sketches || []).map(sketch => ({ ...sketch, path: find(sketch.path) })),
    modules: modelled.map(module => ({
      src: pagePath(layout.types[module.type].model.replace('res://', PROJECT + 'game/')),
      cell: module.cell, facing: module.facing,
    })),
    cellSize: layout.cell_size,
    finishes: finishes.map(finish => ({ ...finish, still: stillOf(finish.name) && find(stillOf(finish.name)) })),
    turntable: own.filter(asset => asset.type === 'video' && /turntable/.test(asset.path)).map(asset => asset.path),
    sounds: own.filter(asset => asset.type === 'sound').map(asset => asset.path),
  };
}

const git = (repo, ...args) => execFileSync('git', ['-C', repo, '-c', 'core.quotePath=false', ...args], { encoding: 'utf8', maxBuffer: 256 * 1024 * 1024 });

/**
 * When each asset the manifest names got the content it has there, from the manifest's own
 * history (git log -p, newest first). first marks a path that had no other content in it before.
 */
export function manifestDates(log) {
  const dates = new Map();
  let date = '';
  for (const line of log.split(/\r?\n/)) {
    if (line.startsWith('@@')) continue;
    if (line.startsWith('@')) { date = line.slice(1); continue; }
    const [, hash, file] = /^\+([0-9a-f]{64})\t\d+\t(.+)$/.exec(line) || [];
    if (!file) continue;
    const known = dates.get(file);
    if (!known) dates.set(file, { hash, date, first: true });
    else if (known.hash !== hash) known.first = false;
    else if (known.first) known.date = date; // The same content, recorded earlier.
  }
  return dates;
}

/**
 * The media of the project and its card, in Git or named by the manifest, with the date their
 * content last changed. An asset that left Git with its content unchanged keeps the date it
 * had there; one not committed yet has today's. Throws if one is not on this computer.
 */
export async function projectFiles(repo) {
  const dates = new Map();
  let date = '';
  // Not the commits that delete a file: that is how an asset moves to the store.
  for (const line of git(repo, 'log', '--diff-filter=d', '--format=@%cs', '--name-only', '--', PROJECT, CARD).split('\n')) {
    if (line.startsWith('@')) date = line.slice(1);
    else if (line && !dates.has(line)) dates.set(line, date);
  }
  const stored = manifestDates(git(repo, 'log', '-p', '-U0', '--format=@%cs', '--', MANIFEST));
  const today = new Date().toISOString().slice(0, 10);
  const dateOf = file => {
    const entry = stored.get(file);
    return entry && (!entry.first || !dates.has(file)) ? entry.date : dates.get(file) || today;
  };
  const tracked = git(repo, 'ls-files', '--', PROJECT, CARD).split('\n');
  const named = (await readManifest(repo)).map(entry => entry.path).filter(file => file.startsWith(PROJECT) || file.startsWith(CARD));
  const files = [...new Set([...tracked, ...named])].filter(file => typeOf(file) && !file.startsWith(GALLERY) && !isPrivate(file));
  const lost = files.filter(file => !existsSync(path.join(repo, file)));
  if (lost.length) throw new Error(`Not on this computer; run "npm run assets -- restore" first:\n  ${lost.join('\n  ')}`);
  return files.map(file => {
    const bytes = readFileSync(path.join(repo, file));
    const entry = { file, blob: createHash('sha256').update(bytes).digest('hex'), date: dateOf(file) };
    return typeOf(file) === 'video' ? { ...entry, sound: hasSound(bytes) } : entry;
  });
}

/** The gallery's data, one asset a line, so that two branches that add assets merge easily. */
export function render(data) {
  const lines = list => '[\n' + list.map(item => JSON.stringify(item)).join(',\n') + '\n]';
  return `// Written by ${PROJECT}gallery/build.mjs. Do not edit: change gallery.json there and run it again.\n`
    + `window.GALLERY = {\n"planned": ${JSON.stringify(data.planned)},\n"vehicles": ${lines(data.vehicles)},\n"assets": ${lines(data.assets)}\n};\n`;
}

async function below(folder) {
  if (!existsSync(folder)) return [];
  return (await readdir(folder, { withFileTypes: true, recursive: true })).filter(entry => entry.isFile())
    .map(entry => path.join(entry.parentPath, entry.name));
}

export async function build(repo, { check = false } = {}) {
  const text = file => readFile(path.join(repo, file), 'utf8');
  const config = JSON.parse(await text(PROJECT + 'gallery/gallery.json'));
  const { assets, unmatched, unheard, same: doubles } = listAssets(await projectFiles(repo), config.rules, config.soundFrom);
  const vehicles = [];
  for (const vehicle of config.vehicles) {
    const layout = JSON.parse(await text(PROJECT + vehicle.layout));
    vehicles.push(vehiclePage(vehicle, assets, layout, vehicle.finishes ? readFinishes(await text(PROJECT + vehicle.finishes)) : [], doubles));
  }
  const problems = [];
  const list = render({ planned: config.planned, vehicles, assets });
  const listFile = path.join(repo, GALLERY + 'list.js');
  const same = existsSync(listFile) && (await readFile(listFile, 'utf8')).replaceAll('\r\n', '\n') === list;
  if (!same) problems.push(GALLERY + 'list.js');

  const wanted = new Map();
  for (const asset of [...assets, ...assets.filter(asset => asset.before).map(asset => asset.before)]) {
    if (asset.src.startsWith('files/')) wanted.set(path.join(repo, GALLERY, asset.src), path.join(repo, asset.path));
  }
  // A vehicle's modules are not assets of their own.
  for (const module of vehicles.flatMap(vehicle => vehicle.modules)) {
    wanted.set(path.join(repo, GALLERY, module.src), path.join(repo, PROJECT, module.src.slice('files/'.length)));
  }
  const stale = [];
  for (const [copy, source] of wanted) {
    const fresh = existsSync(copy) && (await stat(copy)).size === (await stat(source)).size && (await readFile(copy)).equals(await readFile(source));
    if (!fresh) stale.push([copy, source]);
  }
  const orphans = (await below(path.join(repo, COPIES))).filter(file => !wanted.has(file));
  const name = file => path.relative(repo, file).replaceAll('\\', '/');
  problems.push(...stale.map(([copy]) => name(copy)), ...orphans.map(file => name(file) + ' (no longer listed)'));
  if (!check) {
    await mkdir(path.dirname(listFile), { recursive: true });
    if (!same) await writeFile(listFile, list);
    for (const [copy, source] of stale) { await mkdir(path.dirname(copy), { recursive: true }); await cp(source, copy); }
    for (const file of orphans) await rm(file);
  }
  return { assets, vehicles, unmatched, unheard, problems };
}

/**
 * Copies the owner's reference images where only this computer's page finds them. The
 * folder's references.json names them: { "<vehicle id>": "<file>" }.
 */
export async function copyReferences(repo, folder, vehicles) {
  git(repo, 'check-ignore', '-q', LOCAL + 'references.js'); // Throws unless Git ignores it.
  const named = JSON.parse(await readFile(path.join(folder, 'references.json'), 'utf8'));
  const references = {};
  await mkdir(path.join(repo, LOCAL), { recursive: true });
  for (const [id, file] of Object.entries(named)) {
    if (!vehicles.some(vehicle => vehicle.id === id)) throw new Error(`references.json: no vehicle ${id}`);
    const copy = id + path.extname(file).toLowerCase();
    await cp(path.join(folder, path.basename(file)), path.join(repo, LOCAL, copy));
    references[id] = 'local/' + copy;
  }
  await writeFile(path.join(repo, LOCAL, 'references.js'), `window.GALLERY_REFERENCES = ${JSON.stringify(references)};\n`);
  return Object.keys(references);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');
  const check = process.argv.includes('--check');
  const { assets, vehicles, unmatched, unheard, problems } = await build(repo, { check });
  for (const file of unmatched) console.log(`No rule in gallery.json: ${file}`);
  for (const file of unheard) console.log(`Left out, soundFrom in gallery.json does not say where its sound comes from: ${file}`);
  for (const problem of problems) console.log(`${check ? 'Out of date' : 'Updated'}: ${problem}`);
  const at = process.argv.indexOf('--references');
  if (at > 0) console.log('References on this computer: ' + (await copyReferences(repo, path.resolve(process.argv[at + 1]), vehicles)).join(', '));
  console.log(`${assets.length} assets, ${vehicles.length} vehicles`);
  if (check && problems.length) process.exitCode = 1;
}
