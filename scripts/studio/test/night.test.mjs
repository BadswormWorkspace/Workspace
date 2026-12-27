import assert from 'node:assert/strict';
import { access, mkdir, readdir, readFile, rm, writeFile } from 'node:fs/promises';
import path from 'node:path';
import test from 'node:test';

import { main } from '../../studio-night.mjs';
import { ComfyUnreachableError, inWindow, nextJob, nextWindowStart, runJob } from '../night.mjs';
import { readReceipts } from '../receipts.mjs';
import { formatRoster } from '../roster.mjs';
import { withTempDir } from './helpers.mjs';

const PROMPT_ID = 'prompt-1';
const WORKFLOW = { 3: { class_type: 'KSampler', inputs: { seed: 7 } }, 9: { class_type: 'SaveImage', inputs: { filename_prefix: 'boss' } } };
const PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 1, 2, 3]);
const SUCCESS = { status_str: 'success', completed: true, messages: [] };
const SAVED = { 9: { images: [{ filename: 'boss_00001_.png', subfolder: 'night', type: 'output' }] } };

/** A local date, so a window is read in the machine's own time zone. */
const at = (hour, minute = 0, day = 28) => new Date(2026, 11, day, hour, minute);

const json = (body, status = 200) => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });

/**
 * A ComfyUI that answers the way the server does: `/prompt` returns a prompt ID, `/history/<id>` is empty for
 * `polls` requests and then holds the entry, `/view` returns the bytes in `files` (keyed `<subfolder>/<filename>`).
 */
function fakeComfy({ polls = 1, status = SUCCESS, outputs = SAVED, files = { 'night/boss_00001_.png': PNG }, reject = null } = {}) {
  const calls = [];
  let history = 0;
  const fetch = async (url, init = {}) => {
    const { origin, pathname, searchParams } = new URL(url);
    calls.push({ method: init.method ?? 'GET', origin, pathname, query: Object.fromEntries(searchParams), body: init.body ? JSON.parse(init.body) : null, init });
    if (pathname === '/prompt') return reject ?? json({ prompt_id: PROMPT_ID, number: 1, node_errors: {} });
    if (pathname === `/history/${PROMPT_ID}`) {
      history += 1;
      return json(history > polls ? { [PROMPT_ID]: { status, outputs } } : {});
    }
    if (pathname === '/view') {
      const bytes = files[`${searchParams.get('subfolder')}/${searchParams.get('filename')}`];
      return bytes === undefined ? new Response('missing', { status: 404 }) : new Response(bytes);
    }
    return new Response('not found', { status: 404 });
  };
  return { fetch, calls };
}

/** A sleep that returns at once and remembers how long it was asked to wait. */
function fakeSleep() {
  const waited = [];
  return { sleep: async ms => { waited.push(ms); }, waited };
}

/** Queue a job the way the artist does: the workflow first, `request.json` last. */
async function queue(worktree, id, { queuedAt = '2026-12-27T10:00:00.000Z', request = {}, workflow = WORKFLOW } = {}) {
  const folder = path.join(worktree, 'jobs', 'night', id);
  await mkdir(folder, { recursive: true });
  await writeFile(path.join(folder, 'workflow.json'), JSON.stringify(workflow));
  await writeFile(
    path.join(folder, 'request.json'),
    JSON.stringify({ tool: 'comfyui', model: 'flux-schnell', workflow: 'workflow.json', queued_at: queuedAt, cwd: worktree, git_branch: '12-boss-vfx', employee: 'nora', ...request }),
  );
  return folder;
}

const exists = file => access(file).then(() => true, () => false);
const readJob = async folder => JSON.parse(await readFile(path.join(folder, 'job.json'), 'utf8'));

/** A repository root with a roster of the given employees, each with an empty worktree folder. */
async function makeRoot(dir, names) {
  const studio = path.join(dir, 'studio');
  await mkdir(studio, { recursive: true });
  const employees = names.map(name => ({ name, role: 'artist', cli: 'claude', model: 'model-a', hired: '2026-12-01', worktree: `.claude/worktrees/${name}`, predecessor: null }));
  await writeFile(path.join(studio, 'roster.md'), formatRoster(employees));
  const worktrees = names.map(name => path.join(dir, '.claude', 'worktrees', name));
  for (const worktree of worktrees) await mkdir(worktree, { recursive: true });
  return { studio, worktrees };
}

/** The output of one `main` run. */
async function runCli(argv, deps) {
  let out = '';
  let err = '';
  const code = await main(argv, { ...deps, stdout: { write: text => { out += text; } }, stderr: { write: text => { err += text; } } });
  return { code, out, err };
}

test('inWindow is true at 02:00 and false at 07:00 and 01:59', () => {
  assert.equal(inWindow(at(2, 0)), true);
  assert.equal(inWindow(at(6, 59)), true);
  assert.equal(inWindow(at(7, 0)), false);
  assert.equal(inWindow(at(1, 59)), false);
  assert.equal(inWindow(at(12, 0)), false);
});

test('inWindow reads a window that wraps past midnight', () => {
  const night = { start: '23:00', end: '05:00' };
  for (const [hour, minute, expected] of [[22, 59, false], [23, 0, true], [23, 59, true], [0, 0, true], [4, 59, true], [5, 0, false], [12, 0, false]]) {
    assert.equal(inWindow(at(hour, minute), night), expected, `${hour}:${minute}`);
  }
  assert.equal(inWindow(at(0, 30), { start: '22:00', end: '00:00' }), false, 'a window that ends at midnight stops there');
  assert.equal(inWindow(at(23, 30), { start: '22:00', end: '00:00' }), true);
});

test('inWindow rejects a window it cannot read', () => {
  assert.throws(() => inWindow(at(3), { start: '2:00', end: '07:00' }), /HH:MM/);
  assert.throws(() => inWindow(at(3), { start: '02:00', end: '25:00' }), /HH:MM/);
  assert.throws(() => inWindow(at(3), { start: '02:00', end: '02:00' }), /same/);
});

test('nextWindowStart is the next time the window opens', () => {
  assert.deepEqual(nextWindowStart(at(12, 0)), at(2, 0, 29), 'afternoon: tomorrow');
  assert.deepEqual(nextWindowStart(at(1, 0)), at(2, 0, 28), 'before the window: today');
  assert.deepEqual(nextWindowStart(at(7, 0)), at(2, 0, 29), 'at the end: tomorrow');
  assert.deepEqual(nextWindowStart(at(3, 0)), at(2, 0, 29), 'inside: the next opening, not this one');
  assert.deepEqual(nextWindowStart(at(12, 0), { start: '23:00', end: '05:00' }), at(23, 0, 28));
  assert.deepEqual(nextWindowStart(at(5, 0), { start: '23:00', end: '05:00' }), at(23, 0, 28));
});

test('nextJob picks the oldest unrun job across worktrees', async () => {
  await withTempDir(async dir => {
    const nora = path.join(dir, 'nora');
    const ivo = path.join(dir, 'ivo');
    const missing = path.join(dir, 'nobody');
    await queue(nora, 'late', { queuedAt: '2026-12-27T20:00:00.000Z' });
    const oldest = await queue(ivo, 'early', { queuedAt: '2026-12-26T09:00:00.000Z' });
    await queue(nora, 'middle', { queuedAt: '2026-12-27T08:00:00.000Z' });
    const done = await queue(ivo, 'already-run', { queuedAt: '2026-12-01T00:00:00.000Z' });
    await writeFile(path.join(done, 'job.json'), '{}');
    await mkdir(path.join(nora, 'jobs', 'night', 'half-written'), { recursive: true }); // no request.json yet

    assert.equal(await nextJob([nora, ivo, missing]), oldest);
    await writeFile(path.join(oldest, 'job.json'), '{}');
    assert.equal(await nextJob([nora, ivo, missing]), path.join(nora, 'jobs', 'night', 'middle'));
  });
});

test('nextJob is null when nothing is queued', async () => {
  await withTempDir(async dir => {
    assert.equal(await nextJob([]), null);
    assert.equal(await nextJob([path.join(dir, 'nobody')]), null);
  });
});

test('nextJob puts a job with an unreadable queue time last, where its failure will be visible', async () => {
  await withTempDir(async dir => {
    const broken = await queue(dir, 'broken', { queuedAt: 'yesterday-ish' });
    const fine = await queue(dir, 'fine', { queuedAt: '2026-12-27T10:00:00.000Z' });
    assert.equal(await nextJob([dir]), fine);
    await writeFile(path.join(fine, 'job.json'), '{}');
    assert.equal(await nextJob([dir]), broken);
  });
});

test('runJob writes a local receipt and assets', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const comfy = fakeComfy();
    const { sleep, waited } = fakeSleep();
    const before = Date.now();

    const job = await runJob(folder, { fetch: comfy.fetch, sleep });

    assert.deepEqual(
      { ...job, created_at: undefined },
      {
        provider: 'local',
        endpoint_id: 'comfyui/flux-schnell',
        request_id: PROMPT_ID,
        created_at: undefined,
        cwd: dir,
        git_branch: '12-boss-vfx',
        status: 'downloaded',
        outputs: ['assets/boss_00001_.png'],
      },
    );
    assert.ok(Date.parse(job.created_at) >= before - 1000 && Date.parse(job.created_at) <= Date.now());
    assert.deepEqual(await readJob(folder), job, 'job.json holds the returned job');
    assert.deepEqual(await readFile(path.join(folder, 'assets', 'boss_00001_.png')), PNG);

    const [submit, firstPoll, secondPoll, download] = comfy.calls;
    assert.equal(comfy.calls.length, 4);
    assert.equal(submit.origin, 'http://127.0.0.1:8188', 'the default ComfyUI address');
    assert.deepEqual([submit.method, submit.pathname], ['POST', '/prompt']);
    assert.deepEqual(submit.body.prompt, WORKFLOW);
    assert.match(submit.body.client_id, /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/);
    assert.deepEqual([firstPoll.pathname, secondPoll.pathname], [`/history/${PROMPT_ID}`, `/history/${PROMPT_ID}`]);
    assert.deepEqual(waited, [5000], 'one wait between the two polls, 5 s by default');
    assert.deepEqual(download.query, { filename: 'boss_00001_.png', subfolder: 'night', type: 'output' });
    assert.ok(comfy.calls.every(call => call.init.redirect === 'error'), 'a redirect never leads the runner off the local server');
    assert.equal(await nextJob([dir]), null, 'a run job is not picked again');
  });
});

test('readReceipts reads a receipt written by runJob', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const job = await runJob(folder, { fetch: fakeComfy().fetch, sleep: fakeSleep().sleep });
    assert.deepEqual(await readReceipts(dir), [
      { provider: 'local', endpoint: 'comfyui/flux-schnell', at: job.created_at, branch: '12-boss-vfx', path: path.join(folder, 'job.json') },
    ]);
  });
});

test('a failed prompt writes status failed and is not rerun', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const failure = { status_str: 'error', completed: false, messages: [['execution_start', {}], ['execution_error', { node_type: 'KSampler', exception_message: 'CUDA out of memory\n' }]] };
    const comfy = fakeComfy({ status: failure, outputs: {} });

    const job = await runJob(folder, { fetch: comfy.fetch, sleep: fakeSleep().sleep });

    assert.equal(job.status, 'failed');
    assert.equal(job.request_id, PROMPT_ID);
    assert.deepEqual(job.outputs, []);
    assert.match(job.error, /KSampler: CUDA out of memory/);
    assert.equal((await readJob(folder)).status, 'failed');
    assert.equal(await nextJob([dir]), null);

    const calls = comfy.calls.length;
    await assert.rejects(runJob(folder, { fetch: comfy.fetch, sleep: fakeSleep().sleep }), /already has a job\.json/);
    assert.equal(comfy.calls.length, calls, 'a folder with a job.json never reaches ComfyUI again');
  });
});

test('a workflow ComfyUI refuses fails the job with the reason', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const refusal = json({ error: { type: 'prompt_outputs_failed_validation', message: 'Prompt outputs failed validation' }, node_errors: {} }, 400);
    const job = await runJob(folder, { fetch: fakeComfy({ reject: refusal }).fetch, sleep: fakeSleep().sleep });
    assert.equal(job.status, 'failed');
    assert.equal(job.request_id, null);
    assert.match(job.error, /HTTP 400.*Prompt outputs failed validation/);
    assert.equal(await nextJob([dir]), null);
  });
});

test('a job that outlasts two hours fails with a timeout', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const comfy = fakeComfy({ polls: Infinity });
    let clock = Date.parse('2026-12-28T02:00:00Z');
    const sleep = async ms => { clock += ms; };

    const job = await runJob(folder, { fetch: comfy.fetch, sleep, now: () => clock });

    assert.equal(job.status, 'failed');
    assert.equal(job.request_id, PROMPT_ID);
    assert.match(job.error, /timed out after 2 h/);
    assert.equal(clock - Date.parse('2026-12-28T02:00:00Z'), 2 * 60 * 60 * 1000, 'it waited exactly the limit');
    assert.equal((await readJob(folder)).status, 'failed');
  });
});

test('a job that finishes with nothing saved is a failure, not an empty success', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const preview = { 9: { images: [{ filename: 'preview.png', subfolder: '', type: 'temp' }] } };
    const job = await runJob(folder, { fetch: fakeComfy({ outputs: preview }).fetch, sleep: fakeSleep().sleep });
    assert.equal(job.status, 'failed');
    assert.match(job.error, /no saved output/);
  });
});

test('an output ComfyUI cannot serve fails the job and keeps what was downloaded', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const outputs = { 9: { images: [{ filename: 'a.png', subfolder: '', type: 'output' }, { filename: 'b.png', subfolder: '', type: 'output' }] } };
    const job = await runJob(folder, { fetch: fakeComfy({ outputs, files: { '/a.png': PNG } }).fetch, sleep: fakeSleep().sleep });
    assert.equal(job.status, 'failed');
    assert.deepEqual(job.outputs, ['assets/a.png']);
    assert.match(job.error, /b\.png/);
  });
});

test('every kind of saved output is downloaded, previews are not', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'clip');
    const outputs = {
      4: { images: [{ filename: 'frame.png', subfolder: '', type: 'output' }, { filename: 'scratch.png', subfolder: '', type: 'temp' }] },
      7: { gifs: [{ filename: 'clip.mp4', subfolder: 'vid', type: 'output' }], animated: [true], text: ['a note'] },
    };
    const files = { '/frame.png': PNG, 'vid/clip.mp4': Buffer.from('video') };
    const job = await runJob(folder, { fetch: fakeComfy({ outputs, files }).fetch, sleep: fakeSleep().sleep });
    assert.equal(job.status, 'downloaded');
    assert.deepEqual(job.outputs, ['assets/frame.png', 'assets/clip.mp4']);
  });
});

test('output names are reduced to a safe file name inside assets', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const names = ['../../evil.png', '..\\..\\evil2.png', '/abs/evil3.png', 'C:\\Windows\\evil4.png', 'sub/CON.png', 'same.png', 'other/same.png', '..', 'bad<name>?.png'];
    const outputs = { 9: { images: names.map(filename => ({ filename, subfolder: '', type: 'output' })) } };
    const files = Object.fromEntries(names.map((name, index) => [`/${name}`, Buffer.from(`file-${index}`)]));
    const comfy = fakeComfy({ outputs, files });

    const job = await runJob(folder, { fetch: comfy.fetch, sleep: fakeSleep().sleep });

    assert.equal(job.status, 'downloaded');
    assert.deepEqual(job.outputs, [
      'assets/evil.png', 'assets/evil2.png', 'assets/evil3.png', 'assets/evil4.png', 'assets/_CON.png', 'assets/same.png', 'assets/2-same.png', 'assets/output', 'assets/bad_name__.png',
    ]);
    assert.deepEqual((await readdir(folder)).sort(), ['assets', 'job.json', 'request.json', 'workflow.json']);
    assert.deepEqual((await readdir(path.join(folder, 'assets'))).sort(), job.outputs.map(output => output.slice('assets/'.length)).sort());
    assert.deepEqual(comfy.calls.filter(call => call.pathname === '/view').map(call => call.query.filename), names, 'ComfyUI is asked for the names it gave');
    assert.equal(await exists(path.join(dir, 'evil.png')), false);
    assert.equal(await exists(path.join(dir, 'jobs', 'evil.png')), false);
  });
});

test('runJob refuses a ComfyUI address that is not on this machine', async () => {
  await withTempDir(async dir => {
    const comfy = fakeComfy();
    for (const url of ['http://192.168.1.5:8188', 'http://example.com', 'http://127.0.0.1.example.com:8188', 'http://localhost.example.com:8188', 'http://0.0.0.0:8188', 'ftp://127.0.0.1', 'not a url']) {
      const folder = await queue(dir, `refused-${url.replace(/\W+/g, '-')}`);
      await assert.rejects(runJob(folder, { url, fetch: comfy.fetch, sleep: fakeSleep().sleep }), /loopback/, url);
      assert.equal(await exists(path.join(folder, 'job.json')), false, `${url} leaves the job queued`);
    }
    assert.deepEqual(comfy.calls, []);
  });
});

test('runJob talks to any loopback address', async () => {
  await withTempDir(async dir => {
    for (const [url, origin] of [['http://localhost:8189', 'http://localhost:8189'], ['http://[::1]:8188/', 'http://[::1]:8188'], ['http://127.0.0.2:9000', 'http://127.0.0.2:9000']]) {
      const comfy = fakeComfy();
      const folder = await queue(dir, `ok-${origin.replace(/\W+/g, '-')}`);
      const job = await runJob(folder, { url, fetch: comfy.fetch, sleep: fakeSleep().sleep });
      assert.equal(job.status, 'downloaded', url);
      assert.ok(comfy.calls.every(call => call.origin === origin), url);
    }
  });
});

test('runJob leaves the job queued when ComfyUI is not running', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const fetch = async () => { throw new TypeError('fetch failed'); };
    await assert.rejects(runJob(folder, { fetch, sleep: fakeSleep().sleep }), error => {
      assert.ok(error instanceof ComfyUnreachableError);
      assert.equal(error.message, 'ComfyUI is not running at http://127.0.0.1:8188');
      return true;
    });
    assert.equal(await exists(path.join(folder, 'job.json')), false);
    assert.equal(await nextJob([dir]), folder);
  });
});

test('a ComfyUI that stops answering after it took the job fails the job', async () => {
  await withTempDir(async dir => {
    const folder = await queue(dir, 'boss');
    const comfy = fakeComfy();
    const fetch = async (url, init) => {
      if (new URL(url).pathname.startsWith('/history/')) throw new TypeError('fetch failed');
      return comfy.fetch(url, init);
    };
    const job = await runJob(folder, { fetch, sleep: fakeSleep().sleep });
    assert.equal(job.status, 'failed');
    assert.equal(job.request_id, PROMPT_ID);
    assert.match(job.error, /stopped answering/);
    assert.equal(await nextJob([dir]), null);
  });
});

test('a job with an unusable request fails visibly without contacting ComfyUI', async () => {
  await withTempDir(async dir => {
    const comfy = fakeComfy();
    const noWorkflow = await queue(dir, 'no-workflow');
    await rm(path.join(noWorkflow, 'workflow.json'));
    const editorFormat = await queue(dir, 'editor-format', { workflow: { nodes: [], links: [] } });
    const otherTool = await queue(dir, 'other-tool', { request: { tool: 'fal' } });
    const noModel = await queue(dir, 'no-model', { request: { model: undefined } });
    const outside = await queue(dir, 'outside', { request: { workflow: '../elsewhere.json' } });
    const garbled = await queue(dir, 'garbled');
    await writeFile(path.join(garbled, 'request.json'), '{ not json');

    const expected = [[noWorkflow, /workflow\.json/], [editorFormat, /API format/], [otherTool, /fal/], [noModel, /model/], [outside, /workflow/], [garbled, /request\.json/]];
    for (const [folder, reason] of expected) {
      const job = await runJob(folder, { fetch: comfy.fetch, sleep: fakeSleep().sleep });
      assert.equal(job.status, 'failed', folder);
      assert.match(job.error, reason, folder);
      assert.equal(job.provider, 'local');
      assert.equal(await exists(path.join(folder, 'job.json')), true);
    }
    assert.deepEqual(comfy.calls, []);
    assert.equal((await readJob(otherTool)).git_branch, '12-boss-vfx', 'the receipt keeps the branch the job was queued on');
  });
});

test('the CLI exits 0 outside the window without contacting ComfyUI', async () => {
  const comfy = fakeComfy();
  const { code, out, err } = await runCli(['--window', '02:00-07:00'], { now: () => at(12, 0), comfy: { fetch: comfy.fetch } });
  assert.equal(code, 0);
  assert.equal(out, `outside window, next start ${at(2, 0, 29).toISOString()}\n`);
  assert.equal(err, '');
  assert.deepEqual(comfy.calls, []);
});

test('the CLI uses the default window of 02:00 to 07:00', async () => {
  const outside = await runCli([], { now: () => at(7, 0), comfy: { fetch: fakeComfy().fetch } });
  assert.equal(outside.out, `outside window, next start ${at(2, 0, 29).toISOString()}\n`);
});

test('the CLI runs one job inside the window and prints its folder and status', async () => {
  await withTempDir(async dir => {
    const { studio, worktrees: [nora, ivo] } = await makeRoot(dir, ['nora', 'ivo']);
    const first = await queue(ivo, 'first', { queuedAt: '2026-12-26T09:00:00.000Z' });
    const second = await queue(nora, 'second', { queuedAt: '2026-12-27T09:00:00.000Z' });
    const comfy = fakeComfy();

    const run = await runCli(['--studio', studio], { root: dir, now: () => at(3, 0), comfy: { fetch: comfy.fetch, sleep: fakeSleep().sleep } });
    assert.equal(run.code, 0);
    assert.equal(run.out, `job downloaded: ${first}\n`);
    assert.equal((await readJob(first)).status, 'downloaded');
    assert.equal(await exists(path.join(second, 'job.json')), false, 'one job per run');

    const again = await runCli(['--studio', studio], { root: dir, now: () => at(3, 5), comfy: { fetch: fakeComfy().fetch, sleep: fakeSleep().sleep } });
    assert.equal(again.out, `job downloaded: ${second}\n`);

    const empty = await runCli(['--studio', studio], { root: dir, now: () => at(3, 10), comfy: { fetch: comfy.fetch } });
    assert.equal(empty.code, 0);
    assert.equal(empty.out, 'queue empty\n');
  });
});

test('the CLI reports a failed job and still exits 0 so the loop goes on', async () => {
  await withTempDir(async dir => {
    const { studio, worktrees: [nora] } = await makeRoot(dir, ['nora']);
    const folder = await queue(nora, 'boss');
    const failure = { status_str: 'error', completed: false, messages: [['execution_error', { exception_message: 'out of memory' }]] };

    const run = await runCli(['--studio', studio], { root: dir, now: () => at(3, 0), comfy: { fetch: fakeComfy({ status: failure, outputs: {} }).fetch, sleep: fakeSleep().sleep } });

    assert.equal(run.code, 0);
    assert.match(run.out, new RegExp(`^job failed: ${folder.replace(/\\/g, '\\\\')}\\nreason: .*out of memory`));
  });
});

test('the CLI exits 1 saying ComfyUI is not running, and keeps the job queued', async () => {
  await withTempDir(async dir => {
    const { studio, worktrees: [nora] } = await makeRoot(dir, ['nora']);
    const folder = await queue(nora, 'boss');
    const fetch = async () => { throw new TypeError('fetch failed'); };

    const run = await runCli(['--studio', studio], { root: dir, now: () => at(3, 0), comfy: { fetch } });

    assert.equal(run.code, 1);
    assert.equal(run.err, 'ComfyUI is not running at http://127.0.0.1:8188\n');
    assert.equal(run.out, '');
    assert.equal(await exists(path.join(folder, 'job.json')), false);
  });
});

test('the CLI says the queue is empty without contacting ComfyUI', async () => {
  await withTempDir(async dir => {
    const { studio } = await makeRoot(dir, ['nora']);
    const comfy = fakeComfy();
    const run = await runCli(['--studio', studio], { root: dir, now: () => at(3, 0), comfy: { fetch: comfy.fetch } });
    assert.deepEqual([run.code, run.out], [0, 'queue empty\n']);
    assert.deepEqual(comfy.calls, []);
  });
});

test('the CLI refuses a non-loopback ComfyUI address', async () => {
  await withTempDir(async dir => {
    const { studio, worktrees: [nora] } = await makeRoot(dir, ['nora']);
    await queue(nora, 'boss');
    const comfy = fakeComfy();
    const run = await runCli(['--studio', studio], { root: dir, now: () => at(3, 0), comfy: { url: 'http://10.0.0.5:8188', fetch: comfy.fetch } });
    assert.equal(run.code, 1);
    assert.match(run.err, /loopback/);
    assert.deepEqual(comfy.calls, []);
  });
});

test('the CLI reports a missing roster and a window it cannot read', async () => {
  await withTempDir(async dir => {
    const missing = await runCli(['--studio', path.join(dir, 'studio')], { root: dir, now: () => at(3, 0), comfy: { fetch: fakeComfy().fetch } });
    assert.equal(missing.code, 1);
    assert.match(missing.err, /No roster at/);

    for (const argv of [['--window', 'night'], ['--window', '02:00-02:00'], ['--window', '2:00-7:00'], ['extra']]) {
      const run = await runCli(argv, { now: () => at(3, 0), comfy: { fetch: fakeComfy().fetch } });
      assert.equal(run.code, 1, argv.join(' '));
      assert.match(run.err, /Usage: node scripts\/studio-night\.mjs/, argv.join(' '));
    }
  });
});
