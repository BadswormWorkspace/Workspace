import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { mkdir, mkdtemp, readdir, readFile, rm, symlink, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { classify } from '../rules.mjs';
import { add, inventory, readManifest, restore, saveRefs, storePath, verify, writeManifest } from '../store.mjs';

const git = (root, ...args) => execFileSync('git', ['-C', root, ...args], { encoding: 'utf8' });

async function put(root, relative, content) {
  await mkdir(path.dirname(path.join(root, relative)), { recursive: true });
  await writeFile(path.join(root, relative), content);
}

const text = (root, relative) => readFile(path.join(root, relative), 'utf8');

async function repository(t) {
  const base = await mkdtemp(path.join(os.tmpdir(), 'asset-store-'));
  t.after(() => rm(base, { recursive: true, force: true }));
  const root = path.join(base, 'repo');
  const store = path.join(base, 'store');
  await mkdir(root);
  git(root, 'init', '-q');
  git(root, 'config', 'user.email', 'test@example.invalid');
  git(root, 'config', 'user.name', 'test');
  git(root, 'config', 'core.autocrlf', 'false');
  return { base, root, store };
}

const MODEL = 'projects/scrap-arena/game/data/models/a.glb';
const SOUND = 'projects/scrap-arena/game/data/audio/library/boom.wav';
const CAPTURE = 'workspace/card/captures/stage-1.png';

test('a removed asset comes back as the manifest names it', async (t) => {
  const { root, store } = await repository(t);
  await put(root, MODEL, 'model one');
  await put(root, SOUND, 'boom');
  await put(root, CAPTURE, 'capture');
  git(root, 'add', MODEL, CAPTURE);
  await add(root, store);
  assert.deepEqual((await readManifest(root)).map((entry) => entry.path), [SOUND, MODEL]);
  await rm(path.join(root, MODEL));
  await rm(path.join(root, SOUND));
  const result = await restore(root, store);
  assert.deepEqual(result.restored.sort(), [SOUND, MODEL]);
  assert.equal(await text(root, MODEL), 'model one');
  assert.deepEqual(await verify(root, store), []);
});

test('work the store does not hold is never overwritten unasked', async (t) => {
  const { root, store } = await repository(t);
  await put(root, MODEL, 'model one');
  await add(root, store, { named: [MODEL] });
  await put(root, MODEL, 'unsaved work');
  const kept = await restore(root, store);
  assert.deepEqual(kept.kept, [MODEL]);
  assert.equal(await text(root, MODEL), 'unsaved work');
  const forced = await restore(root, store, { force: true });
  assert.deepEqual(forced.updated, [MODEL]);
  assert.equal(await text(root, MODEL), 'model one');
  assert.equal(await readFile(path.join(store, 'files', MODEL), 'utf8'), 'model one');
  const entries = await readManifest(root);
  await writeManifest(root, [{ ...entries[0], sha256: (await add(root, store, { from: root, named: [MODEL], record: false }))[0].sha256 }]);
  await put(root, MODEL, 'unsaved work');
  assert.deepEqual((await restore(root, store)).updated, [MODEL], 'a forced-over content is in the store');
});

test('a checkout takes its own version of a path', async (t) => {
  const { root, store } = await repository(t);
  await put(root, MODEL, 'old');
  await add(root, store, { named: [MODEL] });
  const old = await readManifest(root);
  await put(root, MODEL, 'new');
  await add(root, store, { named: [MODEL] });
  await writeManifest(root, old);
  assert.deepEqual((await restore(root, store)).updated, [MODEL]);
  assert.equal(await text(root, MODEL), 'old');
});

test('a content the store lacks is told, and the manifest cannot leave the checkout', async (t) => {
  const { root, store } = await repository(t);
  await writeManifest(root, [{ sha256: 'a'.repeat(64), size: 1, path: MODEL }]);
  assert.deepEqual((await restore(root, store)).absent, [MODEL]);
  assert.deepEqual(await verify(root, store), [MODEL]);
  assert.equal(existsSync(path.join(root, MODEL)), false);
  await writeManifest(root, [{ sha256: 'a'.repeat(64), size: 1, path: '../outside.glb' }]);
  await assert.rejects(restore(root, store), /not a repository path/);
});

test('a manifest writes no file of Git and nothing but assets', async (t) => {
  const { root, store } = await repository(t);
  await put(root, MODEL, 'content');
  const [held] = await add(root, store, { named: [MODEL], record: false });
  for (const bad of ['.git/hooks/a.glb', '.GIT/a.glb', 'a/.git./a.glb', 'git~1/a.glb', 'a/.. /a.glb', 'scripts/a.mjs', '.git/hooks/pre-commit']) {
    await writeManifest(root, [{ ...held, path: bad }]);
    await assert.rejects(restore(root, store), /not a repository path|bad line/, bad);
    assert.equal(existsSync(path.join(root, bad)), false, bad);
  }
});

test('nothing is restored through a link', async (t) => {
  const { base, root, store } = await repository(t);
  const outside = path.join(base, 'outside');
  await mkdir(outside);
  await put(root, 'first.glb', 'first');
  await put(root, MODEL, 'content');
  await add(root, store, { named: ['first.glb', MODEL] });
  await rm(path.join(root, 'first.glb'));
  await rm(path.join(root, 'projects'), { recursive: true });
  await symlink(outside, path.join(root, 'projects'), 'junction');
  await assert.rejects(restore(root, store), /a link in the checkout/);
  assert.deepEqual(await readdir(outside), []);
  assert.equal(existsSync(path.join(root, 'first.glb')), false, 'checked before anything is written');
});

test('the refs give the inventory and every content of each removed asset', async (t) => {
  const { root, store } = await repository(t);
  await put(root, MODEL, 'first');
  await put(root, CAPTURE, 'capture');
  git(root, 'add', '.');
  git(root, 'commit', '-qm', 'one');
  git(root, 'branch', 'other');
  await put(root, MODEL, 'second');
  git(root, 'commit', '-qam', 'two');
  const found = inventory(root, ['other', 'HEAD']);
  assert.deepEqual(found.map((asset) => [asset.path, asset.cls, asset.blobs.size]), [[MODEL, 'remove', 2], [CAPTURE, 'keep', 1]]);
  assert.equal(await saveRefs(root, store, ['other', 'HEAD']), 2);
  assert.equal(await readFile(path.join(store, 'files', MODEL), 'utf8'), 'second');
  assert.equal(existsSync(path.join(store, 'files', CAPTURE)), false);
});

test('a folder gives its removed assets only, a file named is taken as it is', async (t) => {
  const { root, store } = await repository(t);
  const render = 'workspace/card/captures/coupe-l1-scrap-front.png';
  await put(root, CAPTURE, 'capture');
  await put(root, render, 'render');
  assert.deepEqual((await add(root, store, { named: ['workspace/card/captures'], record: false })).map((entry) => entry.path), [render]);
  assert.deepEqual((await add(root, store, { named: [CAPTURE], record: false })).map((entry) => entry.path), [CAPTURE]);
});

test('every worktree finds the same store', async (t) => {
  const { base, root } = await repository(t);
  git(root, 'commit', '-qm', 'empty', '--allow-empty');
  const tree = path.join(root, '.claude', 'worktrees', 'x');
  git(root, 'worktree', 'add', '-q', '--detach', tree);
  const expected = path.join(path.dirname(path.resolve(base, 'repo')), 'badsworm-assets');
  assert.equal(path.basename(storePath(tree, {})), 'badsworm-assets');
  assert.equal(path.basename(path.dirname(storePath(tree, {}))), path.basename(path.dirname(expected)));
  assert.equal(storePath(tree, { BADSWORM_ASSETS: base }), path.resolve(base));
});

test('captures of the game are kept and renders among them are not', () => {
  for (const name of ['stage-1-overview.png', 'm2-stage-5-glass-clip.mp4', 'cubes-stage-2-scale.png', '93-bounce-tower.png', 'mount-bench-step.mp4']) {
    assert.equal(classify(`workspace/card/captures/${name}`).cls, 'keep', name);
  }
  for (const name of ['coupe-l1-scrap-front.png', 'fang-model-rear_right.png', 'm04-before-front.png', 't05-hull-detail-front.png', 'm2-bases-2-overlay.png', 'buggy-silhouettes.png', 'buggy-sketches-a3-free.png']) {
    assert.equal(classify(`workspace/card/captures/${name}`).cls, 'remove', name);
  }
});

test('Git ignores what the rules remove and nothing they keep', () => {
  const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');
  const samples = [
    MODEL, 'x/y.blend', 'projects/scrap-arena/game/data/audio/impact/a.wav', 'projects/scrap-arena/art/studies/a.png',
    'projects/scrap-arena/import/a.jpg', 'projects/scrap-arena/evidence/variants-a/a.jpg', 'projects/scrap-arena/evidence/rubble/a.jpg',
    'projects/scrap-arena/evidence/faction-boards/a.jpg', 'workspace/card/media/review/a.png', 'workspace/card/references/a.png',
    'workspace/card/candidates/a.svg', 'workspace/card/gallery/files/a.png', 'workspace/card/captures/coupe-l1-scrap-front.png',
    'workspace/card/captures/m2-bases-2-top.png', CAPTURE, 'workspace/card/captures/100-impact.mp4', 'docs/assets/a.png',
    'projects/scrap-arena/evidence/playtest-142/a.jpg', 'public/assets/a.svg', 'src-tauri/icons/a.png',
  ];
  const ignored = samples.filter((sample) => {
    try { execFileSync('git', ['-C', root, 'check-ignore', '--no-index', '-q', sample]); return true; } catch { return false; }
  });
  assert.deepEqual(ignored, samples.filter((sample) => classify(sample).cls === 'remove'));
});
