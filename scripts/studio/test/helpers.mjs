import fsPromises, { mkdtemp, realpath, rm } from 'node:fs/promises';
import { syncBuiltinESMExports } from 'node:module';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

/** Run `fn` with a fresh temporary folder (real path), removed afterwards. */
export async function withTempDir(fn) {
  const dir = await realpath(await mkdtemp(join(tmpdir(), 'studio-')));
  try {
    return await fn(dir);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

/** One JSON record per line, the way the CLIs write their transcripts. */
export const jsonl = records => `${records.map(record => JSON.stringify(record)).join('\n')}\n`;

/** Run `fn` with `target[name]` replaced by `replacement(original)`; ESM named imports of a built-in see it too. */
export async function withPatched(target, name, replacement, fn) {
  const original = target[name];
  target[name] = replacement(original);
  syncBuiltinESMExports();
  try {
    return await fn();
  } finally {
    target[name] = original;
    syncBuiltinESMExports();
  }
}

/** Run `fn` with `fs/promises.readFile` replaced by `replacement(original)`. */
export const withReadFile = (replacement, fn) => withPatched(fsPromises, 'readFile', replacement, fn);
