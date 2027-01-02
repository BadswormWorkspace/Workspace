import assert from 'node:assert/strict';
import path from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { readManifest } from '../../../../scripts/asset-store/store.mjs';
import { CARD, PROJECT, hasSound, isPrivate, listAssets, manifestDates, pagePath, readFinishes, render, titleOf, typeOf, vehiclePage } from '../build.mjs';

const file = (path, blob = path, date = '2026-12-30') => ({ file: path, blob, date });
const all = [{ match: '.', subject: 'Any', status: 'approved', note: 'Fine.' }];
const paths = list => list.assets.map(asset => asset.path);

test('lists media only, newest first, and never the gallery itself', () => {
  const list = listAssets([
    file(CARD + 'captures/old.png', 'a', '2026-12-26'), file(CARD + 'captures/new.mp4', 'b', '2026-12-31'),
    file(CARD + 'overview.md'), file(CARD + 'gallery/files/copy.png', 'c'),
  ], all);
  assert.deepEqual(paths(list), [CARD + 'captures/new.mp4', CARD + 'captures/old.png']);
  assert.deepEqual(list.assets.map(asset => asset.type), ['video', 'image']);
});

test('never lists a sound that may not be published, even a tracked one', () => {
  const sounds = [
    'game/data/audio/library/bought.wav', 'audio/library/engine.wav', 'assets/audio/library/moved.wav', 'audio/tank/e/blast_1.wav',
    'game/data/audio/impact/made.wav', 'audio/tank/b/shot_1.wav',
  ].map(name => file(PROJECT + name));
  assert.deepEqual(paths(listAssets(sounds, all)).sort(), [PROJECT + 'audio/tank/b/shot_1.wav', PROJECT + 'game/data/audio/impact/made.wav']);
});

test('every sound of the manifest is private or from a folder known to be free', async () => {
  // Free by audio/README.md, "Files, sources and licences". A new or moved folder fails here until someone reads its licence.
  const free = ['audio/sources', 'audio/tank/b', 'game/data/audio/cannon', 'game/data/audio/impact'].map(folder => PROJECT + folder);
  const sounds = (await readManifest(fileURLToPath(new URL('../../../../', import.meta.url)))).map(entry => entry.path).filter(name => typeOf(name) === 'sound');
  assert.ok(sounds.length);
  assert.deepEqual(sounds.filter(name => !isPrivate(name) && !free.includes(path.posix.dirname(name))), []);
});

test('a video with sound is listed only if its own sound is accounted for', () => {
  const videos = [{ ...file(CARD + 'captures/said.mp4'), sound: true }, { ...file(CARD + 'captures/not-said.mp4'), sound: true }, file(CARD + 'captures/silent.mp4')];
  const list = listAssets(videos, all, { 'card:captures/said.mp4': 'Synthesised.' });
  assert.deepEqual(paths(list), [CARD + 'captures/said.mp4', CARD + 'captures/silent.mp4']);
  assert.deepEqual(list.unheard, [CARD + 'captures/not-said.mp4']);
});

test('finds the audio track of a video', () => {
  const handler = kind => Buffer.from(`\0\0\0\x21hdlr\0\0\0\0\0\0\0\0${kind}\0\0`, 'latin1');
  assert.equal(hasSound(Buffer.concat([handler('vide'), handler('soun')])), true);
  assert.equal(hasSound(handler('vide')), false);
  assert.equal(hasSound(Buffer.from('V_VP9 A_OPUS')), true);
});

test('lists the same content once, where the card has it', () => {
  const list = listAssets([file(PROJECT + 'evidence/a.png', 'same'), file(CARD + 'captures/b.png', 'same')], all);
  assert.deepEqual(paths(list), [CARD + 'captures/b.png']);
  assert.equal(list.same.get(PROJECT + 'evidence/a.png'), CARD + 'captures/b.png');
});

test('a file no rule matches waits for the owner and is named', () => {
  const list = listAssets([file(CARD + 'captures/x.png')], []);
  assert.equal(list.assets[0].status, 'waiting');
  assert.deepEqual(list.unmatched, [CARD + 'captures/x.png']);
});

test('the first rule that matches wins, and a skipped file is not listed', () => {
  const rules = [{ match: '^project:evidence/shots/', skip: 'Not an asset.' }, { match: '^project:', subject: 'First', status: 'old', note: '' }, ...all];
  const list = listAssets([file(PROJECT + 'evidence/shots/a.png'), file(PROJECT + 'evidence/b.png')], rules);
  assert.deepEqual(list.assets.map(asset => [asset.path, asset.subject]), [[PROJECT + 'evidence/b.png', 'First']]);
  assert.throws(() => listAssets([file(CARD + 'a.png')], [{ match: '.', status: 'good' }]), /status must be/);
});

test('a before and an after of one view are one asset', () => {
  const list = listAssets(['r07-before-side.png', 'r07-after-side.png', 'r07-after-front.png'].map(name => file(CARD + 'captures/' + name)), all);
  assert.deepEqual(list.assets.map(asset => [asset.src, asset.before?.src]),
    [['../captures/r07-after-front.png', undefined], ['../captures/r07-after-side.png', '../captures/r07-before-side.png']]);
});

test('names and page paths come from the file', () => {
  assert.equal(titleOf(CARD + 'captures/r07-after-side.png'), 'R07 after side');
  assert.equal(pagePath(PROJECT + 'game/data/audio/impact/a.wav'), 'files/game/data/audio/impact/a.wav');
});

test('reads the finishes a build script names', () => {
  const source = 'X = 1\nFINISHES = {\n    "l1": (\n        {"paint": (0.5, 0.1, 0.1),  # red\n         "steel": (0.2, 0.2, 0.2)}, 0.7),\n}\nY = {}\n';
  assert.deepEqual(readFinishes(source), [{ name: 'l1', colours: { paint: [0.5, 0.1, 0.1], steel: [0.2, 0.2, 0.2] } }]);
  assert.throws(() => readFinishes('nothing'), /FINISHES/);
});

test('a vehicle without a stage says so, and one that names a lost file fails', () => {
  const layout = { cell_size: 0.5, types: { core: {}, hull: { model: 'res://data/models/x/hull.glb' } },
    design: [{ type: 'core', cell: [0, 0, 0], facing: [0, 0, -1] }, { type: 'hull', cell: [0, 1, 0], facing: [0, 0, -1] }] };
  const { assets } = listAssets([file(CARD + 'captures/turntable-x.mp4')], [{ ...all[0], vehicle: 'x' }]);
  const page = vehiclePage({ id: 'x', name: 'X' }, assets, layout, []);
  assert.deepEqual([page.sketches, page.finishes, page.sounds], [[], [], []]);
  assert.deepEqual(page.turntable, [CARD + 'captures/turntable-x.mp4']);
  assert.deepEqual(page.modules, [{ src: 'files/game/data/models/x/hull.glb', cell: [0, 1, 0], facing: [0, 0, -1] }]);
  assert.throws(() => vehiclePage({ id: 'x', sketches: [{ path: 'lost.png' }] }, assets, layout, []), /lost\.png/);
});

test('an asset of the store has the date its content changed', () => {
  const line = (sign, hash, name) => `${sign}${hash.repeat(64)}\t10\t${name}`;
  const dates = manifestDates(['@2026-12-31', '', '@@ -1 +1 @@', line('-', 'a', 'x.glb'), line('+', 'b', 'x.glb'),
    '@2026-12-30', '', '@@ -0,0 +1,2 @@', line('+', 'a', 'x.glb'), line('+', 'c', 'y y.wav')].join('\n'));
  assert.deepEqual(dates.get('x.glb'), { hash: 'b'.repeat(64), date: '2026-12-31', first: false });
  assert.deepEqual(dates.get('y y.wav'), { hash: 'c'.repeat(64), date: '2026-12-30', first: true });
});

test('the list is a script with one asset a line', () => {
  const text = render({ planned: [], vehicles: [], assets: [{ path: 'a' }, { path: 'b' }] });
  assert.match(text, /^\{"path":"a"\},\n\{"path":"b"\}$/m);
  const window = {};
  new Function('window', text)(window);
  assert.equal(window.GALLERY.assets.length, 2);
});
