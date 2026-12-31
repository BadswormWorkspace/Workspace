#!/usr/bin/env node
// The project's assets, kept on the PC outside Git (#231). docs/asset-store/README.md
// says how it is used.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync } from 'node:fs';
import { lstat, mkdir, readFile, readdir, rename, rm, stat, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { ASSET_FILE, EXTRA_DIRS, classify } from './rules.mjs';

export const MANIFEST = 'assets.manifest';
const BASES = ['origin/concept/scrap-arena', 'origin/main'];
const HASH = /^[0-9a-f]{64}$/;

const sha256 = (data) => createHash('sha256').update(data).digest('hex');

function git(root, args, options = {}) {
  return execFileSync('git', ['-C', root, ...args], { maxBuffer: 1 << 30, ...options });
}

const lines = (root, args) => git(root, args, { encoding: 'utf8' }).split(args.includes('-z') ? '\0' : /\r?\n/).filter(Boolean);

export function repositoryRoot(from = process.cwd()) {
  return path.resolve(lines(from, ['rev-parse', '--show-toplevel'])[0]);
}

// BADSWORM_ASSETS, or badsworm-assets beside the main checkout: every worktree
// finds the same store.
export function storePath(root, env = process.env) {
  if (env.BADSWORM_ASSETS) return path.resolve(env.BADSWORM_ASSETS);
  const common = lines(root, ['rev-parse', '--path-format=absolute', '--git-common-dir'])[0];
  return path.resolve(common, '..', '..', 'badsworm-assets');
}

// A repository path that cannot leave the folder it is joined to, nor reach
// Git's own files. Windows drops a name's trailing dots and spaces, and also
// calls .git by its short name.
function safe(relative) {
  const parts = relative.split('/');
  const bad = (part) => !part || /[ .]$/.test(part) || /^(\.git|git~\d+)$/i.test(part);
  if (!relative || relative.includes('\\') || relative.includes(':') || parts.some(bad)) {
    throw new Error(`not a repository path: ${relative}`);
  }
  return relative;
}

async function read(file) {
  try {
    return await readFile(file);
  } catch (error) {
    if (error.code === 'ENOENT') return null;
    throw error;
  }
}

// Written beside its place and renamed, so a stopped run leaves no half file.
async function place(file, data) {
  await mkdir(path.dirname(file), { recursive: true });
  const part = `${file}.part-${process.pid}`;
  try {
    // A link left under this name must not be written through.
    await rm(part, { force: true });
    await writeFile(part, data, { flag: 'wx' });
    await rename(part, file);
  } finally {
    await rm(part, { force: true });
  }
}

const versionPath = (store, hash) => path.join(store, 'versions', hash.slice(0, 2), hash);

// Keeps a content under its hash, and as the latest version of its path.
export async function keep(store, relative, data) {
  const hash = sha256(data);
  const version = versionPath(store, hash);
  const held = await read(version);
  if (!held || sha256(held) !== hash) {
    await place(version, data);
    if (sha256(await readFile(version)) !== hash) throw new Error(`the store did not keep ${relative} as it is`);
  }
  const latest = path.join(store, 'files', safe(relative));
  const current = await read(latest);
  if (!current || sha256(current) !== hash) await place(latest, data);
  return { path: relative, sha256: hash, size: data.length };
}

export async function readManifest(root) {
  const text = await read(path.join(root, MANIFEST));
  if (!text) return [];
  return text.toString('utf8').split(/\r?\n/).filter((line) => line && !line.startsWith('#')).map((line) => {
    const [hash, size, relative] = line.split('\t');
    // Assets only: a manifest that came with a branch writes no other file.
    if (!HASH.test(hash) || !/^\d+$/.test(size) || !relative || !ASSET_FILE.test(relative)) throw new Error(`${MANIFEST}: bad line: ${line}`);
    return { sha256: hash, size: Number(size), path: safe(relative) };
  });
}

export async function writeManifest(root, entries) {
  const sorted = [...entries].sort((a, b) => (a.path < b.path ? -1 : a.path > b.path ? 1 : 0));
  await place(path.join(root, MANIFEST), [
    '# The assets this checkout needs from the store: sha256, bytes, path.',
    '# Written by `npm run assets -- add`; restored by `npm run assets -- restore`.',
    ...sorted.map((entry) => `${entry.sha256}\t${entry.size}\t${entry.path}`),
    '',
  ].join('\n'));
}

// The files of a path: itself, or those under it. A folder Godot writes beside
// sources is not an asset.
async function filesUnder(base, relative) {
  const full = path.join(base, relative);
  const info = await stat(full);
  if (info.isFile()) return [relative];
  const found = [];
  for (const entry of await readdir(full, { withFileTypes: true })) {
    if (entry.name === '.godot' || entry.name === 'node_modules') continue;
    found.push(...await filesUnder(base, `${relative}/${entry.name}`));
  }
  return found;
}

const removed = (file) => ASSET_FILE.test(file) && classify(file).cls === 'remove';

// The assets named, or else every `remove` asset of the checkout: the tracked
// ones and those of the folders Git already ignores. A file named is taken
// whatever its class; a folder named gives its `remove` assets only.
async function sources(root, from, named) {
  if (named.length) {
    const found = [];
    for (const name of named) {
      const relative = safe(name.replace(/\\/g, '/').replace(/\/+$/, ''));
      const under = await filesUnder(from, relative);
      found.push(...under.filter((file) => (file === relative ? ASSET_FILE.test(file) : removed(file))));
    }
    return found;
  }
  const found = lines(from, ['ls-files', '-z']).filter((file) => ASSET_FILE.test(file) && classify(file).cls === 'remove');
  for (const folder of EXTRA_DIRS) {
    if (existsSync(path.join(from, folder))) found.push(...(await filesUnder(from, folder)).filter((file) => ASSET_FILE.test(file)));
  }
  // Removed from Git, a file is only in the manifest.
  for (const entry of await readManifest(root)) if (existsSync(path.join(from, entry.path))) found.push(entry.path);
  return [...new Set(found)];
}

// Keeps files of a checkout in the store; with record, in the manifest too.
export async function add(root, store, { from = root, named = [], record = true } = {}) {
  const manifest = new Map((await readManifest(root)).map((entry) => [entry.path, entry]));
  const saved = [];
  for (const relative of await sources(root, from, named)) {
    const data = await read(path.join(from, relative));
    if (!data) continue;
    const entry = await keep(store, relative, data);
    saved.push(entry);
    manifest.set(relative, entry);
  }
  if (record) await writeManifest(root, manifest.values());
  return saved;
}

// A link on the way, or in the file's place, would take the write out of the
// checkout.
async function refuseLinks(root, relative) {
  let at = root;
  for (const part of relative.split('/')) {
    at = path.join(at, part);
    let info;
    try {
      info = await lstat(at);
    } catch (error) {
      if (error.code === 'ENOENT') return;
      throw error;
    }
    if (info.isSymbolicLink()) throw new Error(`a link in the checkout, nothing restored: ${path.relative(root, at)}`);
  }
}

// Fills a checkout from the store. A local file whose content the store does
// not hold is someone's work: it is kept, unless force, which saves it first.
export async function restore(root, store, { force = false } = {}) {
  const result = { restored: [], updated: [], same: [], kept: [], absent: [] };
  const entries = await readManifest(root);
  for (const entry of entries) await refuseLinks(root, entry.path);
  for (const entry of entries) {
    const target = path.join(root, entry.path);
    const local = await read(target);
    if (local && sha256(local) === entry.sha256) { result.same.push(entry.path); continue; }
    const version = versionPath(store, entry.sha256);
    const wanted = await read(version);
    if (!wanted || sha256(wanted) !== entry.sha256) { result.absent.push(entry.path); continue; }
    if (local) {
      const known = await read(versionPath(store, sha256(local)));
      if (!known) {
        if (!force) { result.kept.push(entry.path); continue; }
        await keep(store, entry.path, local);
      }
      // keep() above made this the latest: the manifest's version is again.
      await keep(store, entry.path, wanted);
    }
    await place(target, wanted);
    (local ? result.updated : result.restored).push(entry.path);
  }
  return result;
}

// The manifest's entries the store lacks or holds damaged.
export async function verify(root, store) {
  const bad = [];
  for (const entry of await readManifest(root)) {
    const data = await read(versionPath(store, entry.sha256));
    if (!data || sha256(data) !== entry.sha256) bad.push(entry.path);
  }
  return bad;
}

// The refs that may hold assets: the bases, and every branch merged in neither.
export function assetRefs(root) {
  const bases = BASES.filter((ref) => {
    try { git(root, ['rev-parse', '-q', '--verify', ref], { stdio: 'pipe' }); return true; } catch { return false; }
  });
  if (!bases.length) return ['HEAD'];
  const branches = lines(root, ['for-each-ref', '--format=%(refname:short)', ...bases.map((ref) => `--no-merged=${ref}`), 'refs/heads', 'refs/remotes/origin']);
  return [...branches.filter((ref) => ref !== 'origin' && !ref.endsWith('/HEAD')), ...bases.reverse()];
}

// Every asset of the refs: its class, the refs that have it and its contents.
export function inventory(root, refs = assetRefs(root)) {
  const assets = new Map();
  for (const ref of refs) {
    for (const line of lines(root, ['ls-tree', '-r', '-z', ref])) {
      const tab = line.indexOf('\t');
      const relative = line.slice(tab + 1);
      if (!ASSET_FILE.test(relative)) continue;
      const blob = line.slice(0, tab).split(' ')[2];
      const asset = assets.get(relative) ?? { path: relative, ...classify(relative), refs: [], blobs: new Set() };
      asset.refs.push(ref);
      asset.blobs.add(blob);
      assets.set(relative, asset);
    }
  }
  return [...assets.values()].sort((a, b) => (a.path < b.path ? -1 : 1));
}

// Keeps every content of every `remove` asset of the refs, from Git's objects,
// so no worktree need have them. The bases come last: files/ holds theirs.
export async function saveRefs(root, store, refs = assetRefs(root)) {
  // Each content of each path once, in the order of the last ref that has it.
  const wanted = new Map();
  for (const ref of refs) {
    for (const line of lines(root, ['ls-tree', '-r', '-z', ref])) {
      const tab = line.indexOf('\t');
      const relative = line.slice(tab + 1);
      if (!removed(relative)) continue;
      const blob = line.slice(0, tab).split(' ')[2];
      const key = `${blob} ${relative}`;
      wanted.delete(key);
      wanted.set(key, { blob, path: relative });
    }
  }
  const files = [...wanted.values()];
  if (!files.length) return 0;
  const out = git(root, ['cat-file', '--batch'], { input: files.map((file) => `${file.blob}\n`).join('') });
  let at = 0;
  for (const file of files) {
    const end = out.indexOf(10, at);
    const size = Number(out.subarray(at, end).toString().split(' ')[2]);
    await keep(store, file.path, out.subarray(end + 1, end + 1 + size));
    at = end + size + 2;
  }
  return files.length;
}

const short = (ref) => ref.replace(/^origin\//, '').replace(/^concept\/scrap-arena$/, 'concept');

export function inventoryText(assets) {
  return [
    ['class', 'reason', 'versions', 'on', 'path'].join('\t'),
    ...assets.map((asset) => {
      const names = [...new Set(asset.refs.map(short))];
      const based = names.filter((name) => name === 'concept' || name === 'main');
      return [asset.cls, asset.reason, asset.blobs.size, (based.length ? based : names).sort().join(','), asset.path].join('\t');
    }),
    '',
  ].join('\n');
}

const USAGE = `usage: npm run assets -- <command>
  restore [--force]            fill this checkout from the store, by ${MANIFEST}
  add [--from <dir>] [path..]  keep files in the store and record them in ${MANIFEST}
  save [--from <dir>] [path..] keep them in the store only
  save --refs                  keep every content of every ref, from Git
  verify                       check that the store holds what ${MANIFEST} names
  inventory [file]             class every asset of the branches`;

function options(args) {
  const rest = [];
  const found = { force: false, refs: false, from: undefined };
  for (let i = 0; i < args.length; i += 1) {
    if (args[i] === '--force') found.force = true;
    else if (args[i] === '--refs') found.refs = true;
    else if (args[i] === '--from' && args[i + 1]) found.from = path.resolve(args[++i]);
    else if (args[i].startsWith('--')) throw new Error(`unknown option ${args[i]}\n${USAGE}`);
    else rest.push(args[i]);
  }
  return { ...found, rest };
}

export async function main(argv) {
  const [command, ...args] = argv;
  const { force, refs, from, rest } = options(args);
  const root = repositoryRoot();
  const store = storePath(root);
  if (command === 'restore') {
    const result = await restore(root, store, { force });
    for (const file of result.updated) console.log(`updated (the store holds what was there): ${file}`);
    for (const file of result.kept) console.log(`kept, not in the store (add it, or restore --force): ${file}`);
    for (const file of result.absent) console.log(`absent from the store: ${file}`);
    console.log(`restored ${result.restored.length}, updated ${result.updated.length}, already there ${result.same.length}, kept ${result.kept.length}, absent ${result.absent.length}, from ${store}`);
    return result.kept.length || result.absent.length ? 1 : 0;
  }
  if (command === 'add' || (command === 'save' && !refs)) {
    const saved = await add(root, store, { from: from ?? root, named: rest, record: command === 'add' });
    console.log(`${saved.length} files in ${store}${command === 'add' ? `, recorded in ${MANIFEST}` : ''}`);
    return 0;
  }
  if (command === 'save') {
    console.log(`${await saveRefs(root, store)} files of the branches in ${store}`);
    return 0;
  }
  if (command === 'verify') {
    const bad = await verify(root, store);
    for (const file of bad) console.log(`absent or damaged: ${file}`);
    console.log(`${(await readManifest(root)).length} in ${MANIFEST}, ${bad.length} absent or damaged in ${store}`);
    return bad.length ? 1 : 0;
  }
  if (command === 'inventory') {
    const assets = inventory(root);
    if (rest[0]) await writeFile(rest[0], inventoryText(assets));
    else process.stdout.write(inventoryText(assets));
    return 0;
  }
  console.log(USAGE);
  return command ? 2 : 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main(process.argv.slice(2)).then(
    (code) => { process.exitCode = code; },
    (error) => { console.error(error.message); process.exitCode = 1; },
  );
}
