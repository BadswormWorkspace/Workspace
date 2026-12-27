import assert from 'node:assert/strict';
import fsPromises, { mkdir, mkdtemp, realpath, rm, writeFile } from 'node:fs/promises';
import { syncBuiltinESMExports } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

import { codexUsage, isInside, readCodexUsage } from '../codex.mjs';

const fixtures = resolve(dirname(fileURLToPath(import.meta.url)), 'fixtures', 'codex');
const WORKTREE = '/studio/nora';

/** The first record of a Codex rollout, as the CLI writes it, with only the fields the ledger reads. */
function sessionMeta({ cwd = WORKTREE, git = { branch: '7-door-script' } } = {}) {
  const payload = { id: 'fixture', cwd };
  if (git !== null) payload.git = git; // null: a session outside any repository
  return { timestamp: '2026-12-20T09:00:00.000Z', type: 'session_meta', payload };
}

function turnContext(model) {
  return { timestamp: '2026-12-20T09:00:01.000Z', type: 'turn_context', payload: { cwd: WORKTREE, model } };
}

/** A `token_count` event carrying the cumulative totals of the session so far. */
function tokenCount(usage, timestamp = '2026-12-20T09:00:10.000Z') {
  const total = { input_tokens: 0, cached_input_tokens: 0, output_tokens: 0, reasoning_output_tokens: 0, ...usage };
  total.total_tokens ??= total.input_tokens + total.output_tokens;
  return { timestamp, type: 'event_msg', payload: { type: 'token_count', info: { total_token_usage: total } } };
}

const sum = tokens => Object.values(tokens).reduce((all, value) => all + value, 0);

async function withTempDir(fn) {
  const dir = await realpath(await mkdtemp(join(tmpdir(), 'studio-codex-')));
  try {
    return await fn(dir);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

const jsonl = records => `${records.map(record => JSON.stringify(record)).join('\n')}\n`;

test('codexUsage maps a token count to a usage', () => {
  const [usage, ...rest] = codexUsage([
    sessionMeta(),
    turnContext('gpt-5.5'),
    tokenCount({ input_tokens: 100, cached_input_tokens: 60, cache_write_input_tokens: 5, output_tokens: 20 }, '2026-12-20T09:30:00.000Z'),
  ], WORKTREE);
  assert.equal(rest.length, 0);
  assert.deepEqual(usage, {
    at: '2026-12-20T09:30:00.000Z',
    model: 'gpt-5.5',
    branch: '7-door-script',
    tokens: { input: 40, cacheRead: 60, cacheWrite5m: 5, cacheWrite1h: 0, output: 20 },
  });
});

test('codexUsage counts deltas once when totals repeat', () => {
  const usages = codexUsage([
    sessionMeta(),
    turnContext('gpt-5.5'),
    tokenCount({ input_tokens: 80, output_tokens: 20 }),
    tokenCount({ input_tokens: 80, output_tokens: 20 }),
    tokenCount({ input_tokens: 128, output_tokens: 32 }),
  ], WORKTREE);
  assert.equal(usages.length, 2);
  assert.equal(usages.reduce((all, usage) => all + sum(usage.tokens), 0), 160);
});

test('codexUsage counts the new total after a restart', () => {
  const usages = codexUsage([
    sessionMeta(),
    turnContext('gpt-5.5'),
    tokenCount({ input_tokens: 400, output_tokens: 100 }),
    tokenCount({ input_tokens: 30, output_tokens: 10 }),
  ], WORKTREE);
  assert.deepEqual(usages.map(usage => sum(usage.tokens)), [500, 40]);
});

test('codexUsage does not double count reasoning or cached input', () => {
  const [usage, ...rest] = codexUsage([
    sessionMeta(),
    turnContext('gpt-5.5'),
    tokenCount({ input_tokens: 100, cached_input_tokens: 80, output_tokens: 20, reasoning_output_tokens: 5 }),
  ], WORKTREE);
  assert.equal(rest.length, 0);
  assert.deepEqual(usage.tokens, { input: 20, cacheRead: 80, cacheWrite5m: 0, cacheWrite1h: 0, output: 20 });
});

test('codexUsage takes the delta of each counter from the previous total', () => {
  const usages = codexUsage([
    sessionMeta(),
    turnContext('gpt-5.5'),
    tokenCount({ input_tokens: 100, cached_input_tokens: 80, cache_write_input_tokens: 10, output_tokens: 20 }),
    tokenCount({ input_tokens: 250, cached_input_tokens: 130, cache_write_input_tokens: 14, output_tokens: 26 }),
  ], WORKTREE);
  assert.deepEqual(usages[1].tokens, { input: 100, cacheRead: 50, cacheWrite5m: 4, cacheWrite1h: 0, output: 6 });
});

test('codexUsage uses the branch from session_meta and the latest model', () => {
  const usages = codexUsage([
    sessionMeta({ git: { branch: '12-door-script' } }),
    turnContext('gpt-5.5'),
    tokenCount({ input_tokens: 10, output_tokens: 1 }),
    turnContext('gpt-5.5-mini'),
    tokenCount({ input_tokens: 30, output_tokens: 3 }),
    tokenCount({ input_tokens: 60, output_tokens: 6 }),
  ], WORKTREE);
  assert.deepEqual(usages.map(usage => [usage.model, usage.branch]), [
    ['gpt-5.5', '12-door-script'],
    ['gpt-5.5-mini', '12-door-script'],
    ['gpt-5.5-mini', '12-door-script'],
  ]);
});

test('codexUsage keeps an unknown branch and model as null', () => {
  const [usage] = codexUsage([sessionMeta({ git: null }), tokenCount({ input_tokens: 10, output_tokens: 1 })], WORKTREE);
  assert.equal(usage.branch, null);
  assert.equal(usage.model, null);
  const [detached] = codexUsage([sessionMeta({ git: { branch: null } }), tokenCount({ output_tokens: 1 })], WORKTREE);
  assert.equal(detached.branch, null);
});

test('codexUsage keeps the latest known model when a turn does not name one', () => {
  const usages = codexUsage([
    sessionMeta(),
    turnContext('gpt-5.5'),
    turnContext(undefined),
    tokenCount({ output_tokens: 1 }),
  ], WORKTREE);
  assert.equal(usages[0].model, 'gpt-5.5');
});

test('codexUsage skips other worktrees', () => {
  for (const cwd of ['/studio/marco', '/studio', '/studio/nora2', '/studio/nora-old/src']) {
    const records = [sessionMeta({ cwd }), turnContext('gpt-5.5'), tokenCount({ input_tokens: 10, output_tokens: 1 })];
    assert.deepEqual(codexUsage(records, WORKTREE), [], cwd);
  }
});

test('codexUsage counts a session started in the worktree or inside it', () => {
  for (const cwd of [WORKTREE, `${WORKTREE}/`, '/studio/nora/src/game']) {
    const records = [sessionMeta({ cwd }), turnContext('gpt-5.5'), tokenCount({ input_tokens: 10, output_tokens: 1 })];
    assert.equal(codexUsage(records, WORKTREE).length, 1, cwd);
  }
});

test('codexUsage skips a rollout without a usable session_meta', () => {
  const body = [turnContext('gpt-5.5'), tokenCount({ input_tokens: 10, output_tokens: 1 })];
  assert.deepEqual(codexUsage(body, WORKTREE), []);
  assert.deepEqual(codexUsage([sessionMeta({ cwd: null }), ...body], WORKTREE), []);
  assert.deepEqual(codexUsage([{ type: 'session_meta' }, ...body], WORKTREE), []);
  assert.deepEqual(codexUsage([], WORKTREE), []);
});

test('codexUsage ignores events that carry no totals, other records and nulls', () => {
  const records = [
    sessionMeta(),
    turnContext('gpt-5.5'),
    { timestamp: '2026-12-20T09:00:02.000Z', type: 'event_msg', payload: { type: 'token_count', info: null } },
    { timestamp: '2026-12-20T09:00:03.000Z', type: 'event_msg', payload: { type: 'token_count', info: {} } },
    { timestamp: '2026-12-20T09:00:04.000Z', type: 'event_msg', payload: { type: 'token_count' } },
    { timestamp: '2026-12-20T09:00:05.000Z', type: 'event_msg', payload: { type: 'agent_message', info: { total_token_usage: { input_tokens: 999 } } } },
    { timestamp: '2026-12-20T09:00:06.000Z', type: 'response_item', payload: { type: 'token_count' } },
    null,
    tokenCount({ input_tokens: 10, output_tokens: 1 }),
  ];
  assert.deepEqual(codexUsage(records, WORKTREE).map(usage => sum(usage.tokens)), [11]);
});

test('codexUsage keeps a record without a timestamp, with an empty time', () => {
  const event = tokenCount({ output_tokens: 7 });
  delete event.timestamp;
  assert.deepEqual(codexUsage([sessionMeta(), event], WORKTREE).map(usage => [usage.at, usage.tokens.output]), [['', 7]]);
});

test('codexUsage never reports a negative or fractional count', () => {
  const usages = codexUsage([
    sessionMeta(),
    tokenCount({ input_tokens: 100, cached_input_tokens: 10, output_tokens: 50 }),
    // The cached counter moves faster than the input counter: the uncached part must not go below zero.
    tokenCount({ input_tokens: 110, cached_input_tokens: 40, output_tokens: 50.9, total_tokens: 161 }),
  ], WORKTREE);
  assert.deepEqual(usages[1].tokens, { input: 0, cacheRead: 30, cacheWrite5m: 0, cacheWrite1h: 0, output: 0 });
  const [junk] = codexUsage([sessionMeta(), tokenCount({ input_tokens: 'many', cached_input_tokens: -3, output_tokens: 4 })], WORKTREE);
  assert.deepEqual(junk.tokens, { input: 0, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: 4 });
});

test('isInside is true for the folder itself and what lies below it', () => {
  assert.equal(isInside('/studio/nora', '/studio/nora', 'posix'), true);
  assert.equal(isInside('/studio/nora/', '/studio/nora', 'posix'), true);
  assert.equal(isInside('/studio/nora/src/game', '/studio/nora', 'posix'), true);
  assert.equal(isInside('/studio/nora/..cache', '/studio/nora', 'posix'), true);
});

test('isInside is false for the parent, siblings and a sibling that shares a prefix', () => {
  assert.equal(isInside('/studio', '/studio/nora', 'posix'), false);
  assert.equal(isInside('/studio/marco', '/studio/nora', 'posix'), false);
  assert.equal(isInside('/studio/nora2', '/studio/nora', 'posix'), false);
  assert.equal(isInside('/studio/nora2/src', '/studio/nora', 'posix'), false);
  assert.equal(isInside('D:\\studio\\nora2', 'D:\\studio\\nora', 'win32'), false);
});

test('isInside compares case on posix, and ignores case and slash direction on win32', () => {
  assert.equal(isInside('/studio/Nora/src', '/studio/nora', 'posix'), false);
  assert.equal(isInside('D:\\Studio\\Nora\\Src', 'd:/studio/nora', 'win32'), true);
  assert.equal(isInside('d:/studio/nora/src', 'D:\\Studio\\Nora', 'win32'), true);
  assert.equal(isInside('E:\\studio\\nora\\src', 'D:\\studio\\nora', 'win32'), false);
});

test('readCodexUsage reads rollouts in the worktree, skipping other worktrees, torn lines and other files', async () => {
  const usages = await readCodexUsage({ home: fixtures, worktree: WORKTREE });
  assert.deepEqual(
    usages.map(usage => [usage.at, usage.model, usage.branch, usage.tokens]),
    [
      ['2026-12-20T09:00:10.000Z', 'gpt-5.5', '12-door-script', { input: 200, cacheRead: 800, cacheWrite5m: 0, cacheWrite1h: 0, output: 100 }],
      ['2026-12-20T09:00:20.000Z', 'gpt-5.5-mini', '12-door-script', { input: 300, cacheRead: 200, cacheWrite5m: 0, cacheWrite1h: 0, output: 50 }],
      ['2026-12-21T10:00:10.000Z', 'gpt-5.5', null, { input: 60, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: 7 }],
    ],
  );
});

test('readCodexUsage returns nothing when there are no sessions', async () => {
  await withTempDir(async home => {
    assert.deepEqual(await readCodexUsage({ home, worktree: WORKTREE }), []);
    await writeFile(join(home, 'sessions'), 'not a folder');
    assert.deepEqual(await readCodexUsage({ home, worktree: WORKTREE }), []);
  });
});

/** Run `fn` with `fs/promises.readFile` replaced by `replacement(original)`; the ESM named import sees it too. */
async function withReadFile(replacement, fn) {
  const original = fsPromises.readFile;
  fsPromises.readFile = replacement(original);
  syncBuiltinESMExports();
  try {
    return await fn();
  } finally {
    fsPromises.readFile = original;
    syncBuiltinESMExports();
  }
}

/** A sessions folder with two rollouts, so a failing read of the first leaves the second to count. */
async function homeWithTwoRollouts(home) {
  const day = join(home, 'sessions', '2026', '12', '20');
  await mkdir(day, { recursive: true });
  const first = join(day, 'rollout-2026-12-20T09-00-00-a.jsonl');
  await writeFile(first, jsonl([sessionMeta(), tokenCount({ output_tokens: 50 })]));
  await writeFile(join(day, 'rollout-2026-12-20T10-00-00-b.jsonl'), jsonl([sessionMeta(), tokenCount({ output_tokens: 5 })]));
  return first;
}

test('readCodexUsage skips a rollout that disappears while it is being read', async () => {
  await withTempDir(async home => {
    const vanishing = await homeWithTwoRollouts(home);
    // The folder listing has already named the first rollout when it is deleted: remove it right before the read.
    await withReadFile(readFile => async (file, ...rest) => {
      if (file === vanishing) await rm(file);
      return readFile(file, ...rest);
    }, async () => {
      const usages = await readCodexUsage({ home, worktree: WORKTREE });
      assert.deepEqual(usages.map(usage => usage.tokens.output), [5]);
    });
  });
});

test('readCodexUsage still fails when a rollout cannot be read for any other reason', async () => {
  for (const code of ['EACCES', 'EISDIR']) {
    await withTempDir(async home => {
      const unreadable = await homeWithTwoRollouts(home);
      await withReadFile(readFile => async (file, ...rest) => {
        if (file === unreadable) throw Object.assign(new Error(`${code}: cannot read ${file}`), { code });
        return readFile(file, ...rest);
      }, async () => {
        await assert.rejects(readCodexUsage({ home, worktree: WORKTREE }), { code });
      });
    });
  }
});

test('readCodexUsage defaults to CODEX_HOME', async () => {
  const saved = process.env.CODEX_HOME;
  process.env.CODEX_HOME = fixtures;
  try {
    assert.equal((await readCodexUsage({ worktree: WORKTREE })).length, 3);
  } finally {
    if (saved === undefined) delete process.env.CODEX_HOME;
    else process.env.CODEX_HOME = saved;
  }
});
