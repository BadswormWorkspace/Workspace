import assert from 'node:assert/strict';
import fsPromises, { mkdir, mkdtemp, realpath, rm, writeFile } from 'node:fs/promises';
import { syncBuiltinESMExports } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

import { claudeUsage, readClaudeUsage } from '../claude.mjs';
import { claudeProjectDir } from '../paths.mjs';

const fixtures = resolve(dirname(fileURLToPath(import.meta.url)), 'fixtures', 'claude');
const WORKTREE = '/studio/nora';

/** A Claude Code assistant record as the CLI writes it, with only the fields the ledger reads. */
function assistant({ id = 'msg_1', cwd = WORKTREE, model = 'claude-sonnet-5-5', usage, ...rest } = {}) {
  return {
    type: 'assistant',
    cwd,
    gitBranch: '7-door-script',
    timestamp: '2026-12-20T09:00:00.000Z',
    isSidechain: false,
    message: {
      id,
      model,
      usage: {
        input_tokens: 1,
        cache_creation_input_tokens: 0,
        cache_read_input_tokens: 0,
        output_tokens: 1,
        ...usage,
      },
    },
    ...rest,
  };
}

async function withTempDir(fn) {
  const dir = await realpath(await mkdtemp(join(tmpdir(), 'studio-claude-')));
  try {
    return await fn(dir);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

const jsonl = records => `${records.map(record => JSON.stringify(record)).join('\n')}\n`;

test('claudeUsage maps a record to a usage', () => {
  const [usage, ...rest] = claudeUsage([
    assistant({
      timestamp: '2026-12-20T09:30:00.000Z',
      usage: {
        input_tokens: 11,
        cache_read_input_tokens: 22,
        cache_creation_input_tokens: 5,
        output_tokens: 44,
        cache_creation: { ephemeral_5m_input_tokens: 5, ephemeral_1h_input_tokens: 0 },
      },
    }),
  ]);
  assert.equal(rest.length, 0);
  assert.deepEqual(usage, {
    at: '2026-12-20T09:30:00.000Z',
    model: 'claude-sonnet-5-5',
    branch: '7-door-script',
    tokens: { input: 11, cacheRead: 22, cacheWrite5m: 5, cacheWrite1h: 0, output: 44 },
  });
});

test('claudeUsage dedupes repeated message ids', () => {
  const blocks = [10, 10, 40].map(output => assistant({ id: 'msg_dup', usage: { output_tokens: output } }));
  const usages = claudeUsage([...blocks, assistant({ id: 'msg_other', usage: { output_tokens: 3 } })]);
  assert.deepEqual(usages.map(usage => usage.tokens.output), [40, 3]);
});

test('claudeUsage keeps the largest block wherever it appears', () => {
  const blocks = [40, 10, 10].map(output => assistant({ id: 'msg_dup', usage: { output_tokens: output } }));
  assert.deepEqual(claudeUsage(blocks).map(usage => usage.tokens.output), [40]);
});

test('claudeUsage counts every record that has no message id', () => {
  const records = [4, 6].map(output => assistant({ id: null, usage: { output_tokens: output } }));
  assert.deepEqual(claudeUsage(records).map(usage => usage.tokens.output), [4, 6]);
});

test('claudeUsage splits cache writes by ttl', () => {
  const [usage] = claudeUsage([
    assistant({
      usage: {
        cache_creation_input_tokens: 10,
        cache_creation: { ephemeral_5m_input_tokens: 3, ephemeral_1h_input_tokens: 7 },
      },
    }),
  ]);
  assert.equal(usage.tokens.cacheWrite5m, 3);
  assert.equal(usage.tokens.cacheWrite1h, 7);
});

test('claudeUsage puts all cache writes in the 5 minute bucket when the ttl split is missing', () => {
  const [usage] = claudeUsage([assistant({ usage: { cache_creation_input_tokens: 12 } })]);
  assert.equal(usage.tokens.cacheWrite5m, 12);
  assert.equal(usage.tokens.cacheWrite1h, 0);
});

test('claudeUsage counts records whose cwd moved inside or outside the worktree', () => {
  const records = [
    assistant({ id: 'msg_root' }),
    assistant({ id: 'msg_inside', cwd: '/studio/nora/src/game' }),
    assistant({ id: 'msg_outside', cwd: '/studio/marco' }),
    assistant({ id: 'msg_parent', cwd: '/studio' }),
    assistant({ id: 'msg_no_cwd', cwd: null }),
  ];
  assert.deepEqual(claudeUsage(records).map(usage => usage.tokens.output), [1, 1, 1, 1, 1]);
});

test('claudeUsage ignores synthetic messages, other record types and records without usage', () => {
  const records = [
    assistant({ id: 'msg_real' }),
    assistant({ id: 'msg_synthetic', model: '<synthetic>' }),
    { ...assistant({ id: 'msg_user' }), type: 'user' },
    { type: 'assistant', cwd: WORKTREE, message: { id: 'msg_no_usage', model: 'claude-sonnet-5-5' } },
    { type: 'assistant', cwd: WORKTREE, message: { id: 'msg_null_usage', model: 'claude-sonnet-5-5', usage: null } },
    null,
  ];
  assert.deepEqual(claudeUsage(records).map(usage => usage.model), ['claude-sonnet-5-5']);
});

test('claudeUsage keeps a record without a timestamp, with an empty time', () => {
  const record = assistant({ usage: { output_tokens: 7 } });
  delete record.timestamp;
  assert.deepEqual(claudeUsage([record]).map(usage => [usage.at, usage.tokens.output]), [['', 7]]);
});

test('claudeUsage counts sidechain records', () => {
  const records = [assistant({ id: 'msg_side', isSidechain: true, usage: { output_tokens: 9 } })];
  assert.deepEqual(claudeUsage(records).map(usage => usage.tokens.output), [9]);
});

test('claudeUsage keeps unknown model, branch and counts as null and zero', () => {
  const record = assistant({ usage: { input_tokens: -5, output_tokens: 'many' } });
  delete record.gitBranch;
  delete record.message.model;
  const [usage] = claudeUsage([record]);
  assert.equal(usage.model, null);
  assert.equal(usage.branch, null);
  assert.equal(usage.tokens.input, 0);
  assert.equal(usage.tokens.output, 0);
  assert.equal(usage.tokens.cacheRead, 0);
});

test('readClaudeUsage reads subagent transcripts and skips torn lines and meta files', async () => {
  const usages = await readClaudeUsage({ home: fixtures, worktree: WORKTREE });
  assert.deepEqual(
    usages.map(usage => [usage.model, usage.branch, usage.tokens]),
    [
      ['claude-sonnet-5-5', '12-door-script', { input: 100, cacheRead: 2000, cacheWrite5m: 200, cacheWrite1h: 100, output: 30 }],
      ['claude-haiku-5-5', '12-door-script', { input: 10, cacheRead: 40, cacheWrite5m: 0, cacheWrite1h: 0, output: 8 }],
    ],
  );
});

test('readClaudeUsage returns nothing when the project folder does not exist', async () => {
  await withTempDir(async home => {
    assert.deepEqual(await readClaudeUsage({ home, worktree: WORKTREE }), []);
    await writeFile(join(home, 'projects'), 'not a folder');
    assert.deepEqual(await readClaudeUsage({ home, worktree: WORKTREE }), []);
  });
});

test('readClaudeUsage counts a message once when a resumed session copies it', async () => {
  await withTempDir(async home => {
    const project = claudeProjectDir(home, WORKTREE);
    await mkdir(join(project, 's2', 'subagents'), { recursive: true });
    const original = assistant({ id: 'msg_shared', usage: { output_tokens: 20 } });
    await writeFile(join(project, 's1.jsonl'), jsonl([original]));
    await writeFile(join(project, 's2.jsonl'), jsonl([original, assistant({ id: 'msg_new', usage: { output_tokens: 2 } })]));
    await writeFile(join(project, 's2', 'subagents', 'agent-x.jsonl'), jsonl([original]));
    const usages = await readClaudeUsage({ home, worktree: WORKTREE });
    assert.deepEqual(usages.map(usage => usage.tokens.output), [20, 2]);
  });
});

test('readClaudeUsage attributes the whole project folder, wherever each record says it ran', async () => {
  await withTempDir(async home => {
    const project = claudeProjectDir(home, WORKTREE);
    await mkdir(project, { recursive: true });
    await writeFile(join(project, 's1.jsonl'), jsonl([
      assistant({ id: 'msg_root' }),
      assistant({ id: 'msg_inside', cwd: '/studio/nora/src' }),
      assistant({ id: 'msg_outside', cwd: '/studio/marco' }),
    ]));
    assert.equal((await readClaudeUsage({ home, worktree: WORKTREE })).length, 3);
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

/** A project folder with two transcripts, so a failing read of s1.jsonl leaves s2.jsonl to count. */
async function projectWithTwoTranscripts(home) {
  const project = claudeProjectDir(home, WORKTREE);
  await mkdir(project, { recursive: true });
  const first = join(project, 's1.jsonl');
  await writeFile(first, jsonl([assistant({ id: 'msg_first', usage: { output_tokens: 50 } })]));
  await writeFile(join(project, 's2.jsonl'), jsonl([assistant({ id: 'msg_second', usage: { output_tokens: 5 } })]));
  return first;
}

test('readClaudeUsage skips a transcript that disappears while it is being read', async () => {
  await withTempDir(async home => {
    const vanishing = await projectWithTwoTranscripts(home);
    // The folder listing has already named s1.jsonl when it is deleted: remove it right before the read.
    await withReadFile(readFile => async (file, ...rest) => {
      if (file === vanishing) await rm(file);
      return readFile(file, ...rest);
    }, async () => {
      const usages = await readClaudeUsage({ home, worktree: WORKTREE });
      assert.deepEqual(usages.map(usage => usage.tokens.output), [5]);
    });
  });
});

test('readClaudeUsage still fails when a transcript cannot be read for any other reason', async () => {
  for (const code of ['EACCES', 'EISDIR']) {
    await withTempDir(async home => {
      const unreadable = await projectWithTwoTranscripts(home);
      await withReadFile(readFile => async (file, ...rest) => {
        if (file === unreadable) throw Object.assign(new Error(`${code}: cannot read ${file}`), { code });
        return readFile(file, ...rest);
      }, async () => {
        await assert.rejects(readClaudeUsage({ home, worktree: WORKTREE }), { code });
      });
    });
  }
});

test('readClaudeUsage defaults to CLAUDE_CONFIG_DIR', async () => {
  const saved = process.env.CLAUDE_CONFIG_DIR;
  process.env.CLAUDE_CONFIG_DIR = fixtures;
  try {
    assert.equal((await readClaudeUsage({ worktree: WORKTREE })).length, 2);
  } finally {
    if (saved === undefined) delete process.env.CLAUDE_CONFIG_DIR;
    else process.env.CLAUDE_CONFIG_DIR = saved;
  }
});
