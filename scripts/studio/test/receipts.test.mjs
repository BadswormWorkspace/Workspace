import assert from 'node:assert/strict';
import { mkdir, rm, symlink, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import test from 'node:test';

import { readReceipts } from '../receipts.mjs';
import { withReadFile, withTempDir } from './helpers.mjs';

/** A fal receipt as `fal_job.py submit` leaves it after a successful submission. */
const fal = (overrides = {}) => ({
  provider: 'fal.ai',
  endpoint_id: 'fal-ai/flux/dev',
  input: { prompt: 'a brass robot' },
  created_at: '2026-12-20T09:00:00+00:00',
  cwd: '/studio/nora',
  git_branch: '7-door-script',
  status: 'submitted',
  request_id: 'req-1',
  ...overrides,
});

/** A Higgsfield receipt as the skill tells the agent to write it. */
const higgsfield = (overrides = {}) => ({
  provider: 'higgsfield',
  endpoint_id: 'text2image',
  request_id: 'job-9',
  created_at: '2026-12-21T10:00:00.000Z',
  cwd: '/studio/nora',
  git_branch: '8-boss-vfx',
  ...overrides,
});

/** A receipt of a local tool, which has no request ID. */
const local = (overrides = {}) => ({
  provider: 'local',
  endpoint_id: 'comfyui/sdxl',
  created_at: '2026-12-22T22:00:00.000Z',
  cwd: '/studio/nora',
  git_branch: '9-night-props',
  ...overrides,
});

/** Write `receipt` as `<root>/<relative>`; a string is written as is, to make an unreadable receipt. */
async function put(root, relative, receipt) {
  const file = join(root, relative);
  await mkdir(dirname(file), { recursive: true });
  await writeFile(file, typeof receipt === 'string' ? receipt : JSON.stringify(receipt));
  return file;
}

test('readReceipts reads fal and higgsfield receipts with their branch', async () => {
  await withTempDir(async root => {
    const falFile = await put(root, 'output/robot/job.json', fal());
    const higgsfieldFile = await put(root, 'assets/boss/job.json', higgsfield());
    assert.deepEqual(await readReceipts(root), [
      { provider: 'higgsfield', endpoint: 'text2image', at: '2026-12-21T10:00:00.000Z', branch: '8-boss-vfx', path: higgsfieldFile },
      { provider: 'fal.ai', endpoint: 'fal-ai/flux/dev', at: '2026-12-20T09:00:00+00:00', branch: '7-door-script', path: falFile },
    ]);
  });
});

test('readReceipts ignores pending receipts and node_modules', async () => {
  await withTempDir(async root => {
    const kept = await put(root, 'output/robot/job.json', fal());
    await put(root, 'output/pending/job.json', fal({ status: 'submission_pending', request_id: undefined }));
    await put(root, 'output/pending-with-id/job.json', fal({ status: 'submission_pending' }));
    await put(root, 'output/no-id/job.json', fal({ request_id: undefined }));
    await put(root, 'output/empty-id/job.json', fal({ request_id: '' }));
    await put(root, 'node_modules/pkg/job.json', fal({ request_id: 'req-modules' }));
    await put(root, 'tools/node_modules/pkg/job.json', fal({ request_id: 'req-nested-modules' }));
    await put(root, '.git/job.json', fal({ request_id: 'req-git' }));
    await put(root, '.venv/job.json', fal({ request_id: 'req-venv' }));
    await put(root, '.venv-fal/lib/job.json', fal({ request_id: 'req-venv-named' }));
    assert.deepEqual((await readReceipts(root)).map(job => job.path), [kept]);
  });
});

test('readReceipts reads a local receipt without request_id', async () => {
  await withTempDir(async root => {
    const file = await put(root, 'night/props/job.json', local());
    assert.deepEqual(await readReceipts(root), [
      { provider: 'local', endpoint: 'comfyui/sdxl', at: '2026-12-22T22:00:00.000Z', branch: '9-night-props', path: file },
    ]);
  });
});

test('readReceipts keeps a submission whose outcome is unknown', async () => {
  await withTempDir(async root => {
    // The job may have been charged, so it stays; it has a branch but no request ID.
    const file = await put(root, 'output/robot/job.json', fal({ status: 'submission_unknown', request_id: undefined }));
    assert.deepEqual((await readReceipts(root)).map(job => job.path), [file]);
  });
});

test('readReceipts ignores a pending local receipt', async () => {
  await withTempDir(async root => {
    await put(root, 'night/props/job.json', local({ status: 'submission_pending' }));
    assert.deepEqual(await readReceipts(root), []);
  });
});

test('readReceipts gives a receipt without a branch a null branch', async () => {
  await withTempDir(async root => {
    await put(root, 'before/job.json', fal({ git_branch: undefined, cwd: undefined })); // written before receipts had a branch
    await put(root, 'outside-git/job.json', fal({ git_branch: null, request_id: 'req-2' }));
    await put(root, 'wrong-type/job.json', fal({ git_branch: 7, request_id: 'req-3' }));
    assert.deepEqual((await readReceipts(root)).map(job => job.branch), [null, null, null]);
  });
});

test('readReceipts gives a receipt without a timestamp an empty one', async () => {
  await withTempDir(async root => {
    await put(root, 'output/robot/job.json', fal({ created_at: undefined }));
    assert.deepEqual((await readReceipts(root)).map(job => job.at), ['']);
  });
});

test('readReceipts ignores a job.json that is not a generation receipt', async () => {
  await withTempDir(async root => {
    await put(root, 'a/job.json', { name: 'build', steps: [] }); // some other tool's job.json
    await put(root, 'b/job.json', fal({ provider: undefined }));
    await put(root, 'c/job.json', fal({ endpoint_id: undefined }));
    await put(root, 'd/job.json', fal({ endpoint_id: 42 }));
    await put(root, 'e/job.json', '[1, 2]');
    await put(root, 'f/job.json', 'null');
    await put(root, 'g/job.json', '{ "provider": "fal.ai", "endpoint_i'); // a write still in progress
    await put(root, 'h/job.json', '');
    await put(root, 'i/result.json', fal()); // only a file named job.json is a receipt
    await put(root, 'j/job.json.tmp', fal());
    await mkdir(join(root, 'k', 'job.json'), { recursive: true }); // a folder with that name is not a receipt either
    assert.deepEqual(await readReceipts(root), []);
  });
});

test('readReceipts finds receipts at any depth, including the worktree root', async () => {
  await withTempDir(async root => {
    const files = [
      await put(root, 'job.json', fal({ request_id: 'req-root' })),
      await put(root, 'a/b/c/d/job.json', fal({ request_id: 'req-deep' })),
    ];
    assert.deepEqual((await readReceipts(root)).map(job => job.path).sort(), [...files].sort());
  });
});

test('readReceipts does not follow a link to a folder', async t => {
  await withTempDir(async root => {
    const real = await put(root, 'real/job.json', fal());
    try {
      await symlink(join(root, 'real'), join(root, 'alias'), 'junction'); // a junction needs no privilege on Windows
      await symlink(root, join(root, 'real', 'loop'), 'junction');
    } catch (error) {
      if (error.code === 'EPERM' || error.code === 'EACCES') return t.skip('this account cannot create links');
      throw error;
    }
    assert.deepEqual((await readReceipts(root)).map(job => job.path), [real]);
  });
});

test('readReceipts lists receipts in a stable order', async () => {
  await withTempDir(async root => {
    for (const folder of ['c', 'a', 'b/z', 'b/a']) await put(root, `${folder}/job.json`, fal({ request_id: folder }));
    const paths = (await readReceipts(root)).map(job => job.path);
    assert.deepEqual(paths, [...paths].sort());
    assert.equal(paths.length, 4);
  });
});

test('readReceipts has no receipts in an empty or missing worktree', async () => {
  await withTempDir(async root => {
    assert.deepEqual(await readReceipts(root), []);
    assert.deepEqual(await readReceipts(join(root, 'missing')), []);
    const file = await put(root, 'not-a-folder', 'x');
    assert.deepEqual(await readReceipts(file), []);
  });
});

test('readReceipts skips a receipt that disappears while it is being read', async () => {
  await withTempDir(async root => {
    const vanishing = await put(root, 'a/job.json', fal({ request_id: 'req-a' }));
    const kept = await put(root, 'b/job.json', fal({ request_id: 'req-b' }));
    // The folder walk has already named a/job.json when it is deleted: remove it right before the read.
    await withReadFile(readFile => async (file, ...rest) => {
      if (file === vanishing) await rm(file);
      return readFile(file, ...rest);
    }, async () => {
      assert.deepEqual((await readReceipts(root)).map(job => job.path), [kept]);
    });
  });
});

test('readReceipts still fails when a receipt cannot be read for any other reason', async () => {
  for (const code of ['EACCES', 'EISDIR']) {
    await withTempDir(async root => {
      const unreadable = await put(root, 'a/job.json', fal({ request_id: 'req-a' }));
      await put(root, 'b/job.json', fal({ request_id: 'req-b' }));
      await withReadFile(readFile => async (file, ...rest) => {
        if (file === unreadable) throw Object.assign(new Error(`${code}: cannot read ${file}`), { code });
        return readFile(file, ...rest);
      }, async () => {
        await assert.rejects(readReceipts(root), { code });
      });
    });
  }
});
