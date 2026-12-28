import assert from 'node:assert/strict';
import { mkdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

import { DEFAULT_ACCEPTED_BASES, readAcceptedBases } from '../config.mjs';
import { withTempDir } from './helpers.mjs';

const configIn = async (dir, content) => {
  await mkdir(dir, { recursive: true });
  await writeFile(path.join(dir, 'config.json'), typeof content === 'string' ? content : JSON.stringify(content));
  return dir;
};

test('without a config file, or without the key, main is the only accepted base', () =>
  withTempDir(async dir => {
    assert.deepEqual(await readAcceptedBases(path.join(dir, 'nowhere')), ['main']);
    assert.deepEqual(await readAcceptedBases(await configIn(path.join(dir, 'a'), { board: { entity: 'x', archive: 'y.md' } })), ['main']);
    assert.deepEqual(await readAcceptedBases(await configIn(path.join(dir, 'b'), [])), ['main'], 'a config that is no object has no key');
  }));

test('the configured parent branches are the accepted bases', () =>
  withTempDir(async dir => {
    const studio = await configIn(dir, { acceptedBases: ['main', 'concept/scrap-arena'] });
    assert.deepEqual(await readAcceptedBases(studio), ['main', 'concept/scrap-arena']);
    assert.deepEqual(await readAcceptedBases(await configIn(path.join(dir, 'only'), { acceptedBases: ['concept/scrap-arena'] })), ['concept/scrap-arena'], 'main is accepted only while listed');
  }));

test('the default list is not shared with the caller', async () => {
  const bases = await readAcceptedBases(path.join('no', 'such', 'studio'));
  bases.push('tmp');
  assert.deepEqual([...DEFAULT_ACCEPTED_BASES], ['main']);
  assert.deepEqual(await readAcceptedBases(path.join('no', 'such', 'studio')), ['main']);
});

test('a config that is not JSON or names no usable list is refused, never read as main', () =>
  withTempDir(async dir => {
    await assert.rejects(readAcceptedBases(await configIn(path.join(dir, 'json'), '{ nope')), /config\.json is not valid JSON/);
    const bad = [[], 'main', null, { main: true }, ['main', 7], ['main', ''], [' main'], ['main '], [null]];
    for (const [at, acceptedBases] of bad.entries()) {
      await assert.rejects(readAcceptedBases(await configIn(path.join(dir, `bad${at}`), { acceptedBases })), /acceptedBases must be a list of branch names/, JSON.stringify(acceptedBases));
    }
  }));

test('the shipped studio config accepts main', async () => {
  const shipped = fileURLToPath(new URL('../../../studio', import.meta.url));
  assert.ok((await readAcceptedBases(shipped)).includes('main'));
});
