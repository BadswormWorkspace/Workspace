import assert from 'node:assert/strict';
import { mkdir, readFile, utimes, writeFile } from 'node:fs/promises';
import path from 'node:path';
import test from 'node:test';

import { claudeProjectDir } from '../paths.mjs';
import { collectStatus, employeeState, formatStatus, nightJobs, readStatusConfig, statusPath, writeStatus } from '../status.mjs';
import { withTempDir } from './helpers.mjs';

const NOW = new Date(2026, 11, 28, 10, 40);
const minutesAgo = minutes => new Date(NOW.getTime() - minutes * 60_000);

test('employeeState: a recent transcript write means in chat now, whatever the pull request says', () => {
  const state = employeeState({ branch: '12-ramming', issues: [{ number: 12, title: 'Ramming damage' }], pull: { number: 15 }, verdict: null, lastChat: minutesAgo(3), now: NOW });
  assert.deepEqual(state, { focus: '#12 Ramming damage → PR #15', state: 'in chat now' });
});

test('employeeState: the pull request decides the state of an employee who is not in chat', () => {
  const base = { branch: '12-ramming', issues: [{ number: 12, title: 'Ramming damage' }], lastChat: minutesAgo(30), now: NOW };
  assert.equal(employeeState({ ...base, pull: { number: 15 }, verdict: null }).state, 'waiting for QA');
  assert.equal(employeeState({ ...base, pull: { number: 15, isDraft: true }, verdict: null }).state, 'draft pull request');
  assert.equal(employeeState({ ...base, pull: { number: 15 }, verdict: 'changes requested' }).state, 'changes requested');
  assert.equal(employeeState({ ...base, pull: { number: 15 }, verdict: 'approved' }).state, "waiting for the owner's merge");
  assert.equal(employeeState({ ...base, pull: null, verdict: null }).state, 'on its branch, no pull request yet');
});

test('employeeState: without an issue branch the focus is the first open issue, else nothing', () => {
  const issues = [{ number: 3, title: 'Proving city' }, { number: 4, title: 'Speeds' }];
  assert.deepEqual(employeeState({ branch: null, issues, pull: null, verdict: null, lastChat: null, now: NOW }), { focus: '#3 Proving city (+1 more open)', state: 'idle' });
  assert.deepEqual(employeeState({ branch: null, issues: [], pull: null, verdict: null, lastChat: null, now: NOW }), { focus: '—', state: 'idle' });
  // a branch whose issue is closed or not labelled for this employee still names its number
  assert.equal(employeeState({ branch: '9-old', issues: [], pull: null, verdict: null, lastChat: null, now: NOW }).focus, '#9');
});

test('formatStatus: one row per employee, outside text cannot break the table or inject HTML', () => {
  const markdown = formatStatus({
    now: NOW,
    employees: [
      { name: 'ilan-gameplay-programmer', focus: '#12 Ramming | <b>damage</b>\nsecond line', state: 'waiting for QA', lastActivity: minutesAgo(65) },
      { name: 'pip-playtester', focus: '—', state: 'idle', lastActivity: null },
      { name: 'otto-producer', focus: '—', state: 'idle', lastActivity: new Date(2026, 11, 27, 18, 2) },
    ],
    night: [{ name: 'mira-artist', queued: 2, running: 1 }],
    board: [{ title: '[vera-partner] Approved (revised)', status: 'in-progress' }],
    problems: [],
  });
  assert.match(markdown, /^# Now\n/);
  assert.match(markdown, /Updated 2026-12-28 10:40/);
  assert.match(markdown, /\| ilan-gameplay-programmer \| \\#12 Ramming \\\| &lt;b&gt;damage&lt;\/b&gt; second line \| waiting for QA \| today 09:35 \|/);
  assert.match(markdown, /\| pip-playtester \| — \| idle \| — \|/);
  assert.match(markdown, /\| otto-producer \| — \| idle \| 2026-12-27 18:02 \|/);
  assert.match(markdown, /mira-artist: 2 queued, 1 running/);
  assert.match(markdown, /\\\[vera-partner\\\] Approved \\\(revised\\\) \(in-progress\)/);
});

test('formatStatus: links, images, bare URLs and backslashes in outside text stay plain text', () => {
  const row = focus => formatStatus({ now: NOW, employees: [{ name: 'x', focus, state: 'idle', lastActivity: null }], night: [], board: [], problems: [] })
    .split('\n').find(line => line.startsWith('| x |'));
  const J = '\u2060';
  assert.equal(row('[x](https://e.example)'), `| x | \\[x\\]\\(https:${J}//e.example\\) | idle | — |`);
  assert.equal(row('![x](https://e.example/p.png)'), `| x | \\!\\[x\\]\\(https:${J}//e.example/p.png\\) | idle | — |`);
  assert.equal(row('see www.e.example'), `| x | see www${J}.e.example | idle | — |`);
  assert.equal(row('mail a@e.example'), `| x | mail a@${J}e.example | idle | — |`);
  // what GFM turns into a link even after entities are decoded never appears whole
  for (const text of ['http://e.example', 'HTTPS://e.example', 'see WWW.e.example', '_www.e.example', '__www.e.example', '(www.e.example', 'a@e.example', 'x&#58;//y']) {
    const out = row(text).replace(/&#(\d+);/g, (_, code) => String.fromCharCode(Number(code)));
    assert.doesNotMatch(out, /:\/\/|www\.|@[^\u2060]/i, text);
  }
  // a backslash before a pipe cannot turn the escaped pipe back into a column break
  assert.equal(row('a\\|b'), '| x | a\\\\\\|b | idle | — |');
  assert.equal(row('a\\|b').split(/(?<!\\)\|/).length, row('plain').split(/(?<!\\)\|/).length);
});

test('formatStatus: says so when nothing is queued for the night or open on the board, and lists problems', () => {
  const markdown = formatStatus({ now: NOW, employees: [], night: [], board: [], problems: ['GitHub could not be read.'] });
  assert.match(markdown, /No jobs queued or running\./);
  assert.match(markdown, /No open entries\./);
  assert.match(markdown, /GitHub could not be read\./);
});

test('nightJobs counts queued and running jobs, and ignores finished ones, folders being prepared and bad names', () =>
  withTempDir(async dir => {
    const job = async (id, files) => {
      await mkdir(path.join(dir, 'jobs', 'night', id), { recursive: true });
      for (const file of files) await writeFile(path.join(dir, 'jobs', 'night', id, file), '{}');
    };
    await job('a', ['workflow.json', 'request.json']);
    await job('b', ['workflow.json', 'request.json', 'prompt.json']);
    await job('c', ['workflow.json', 'request.json', 'prompt.json', 'job.json']);
    await job('d', ['workflow.json']);
    await job('bad name', ['request.json']);
    assert.deepEqual(await nightJobs(dir), { queued: 1, running: 1 });
    assert.deepEqual(await nightJobs(path.join(dir, 'missing')), { queued: 0, running: 0 });
  }));

const ROSTER = `| name | role | cli | model | hired | worktree | predecessor |
| --- | --- | --- | --- | --- | --- | --- |
| ilan-gameplay-programmer | gameplay-programmer | claude | claude-opus-5-5 | 2026-12-28 | .claude/worktrees/ilan-gameplay-programmer | - |
| mira-artist | artist | claude | claude-sonnet-5-5 | 2026-12-28 | .claude/worktrees/mira-artist | - |
`;

async function makeStudio(dir) {
  const studioDir = path.join(dir, 'studio');
  await mkdir(studioDir, { recursive: true });
  await writeFile(path.join(studioDir, 'roster.md'), ROSTER);
  await writeFile(path.join(studioDir, 'config.json'), JSON.stringify({ board: { entity: 'board', archive: 'board-archive.md' }, status: { entity: 'studio', file: 'now.md' } }));
  await mkdir(path.join(dir, 'workspace', '2026-12-27_board'), { recursive: true });
  await mkdir(path.join(dir, 'workspace', '2026-12-28_studio'), { recursive: true });
  await writeFile(path.join(dir, 'workspace', 'workspace.json'), JSON.stringify({ entities: [
    { id: 'board', folder: '2026-12-27_board' },
    { id: 'studio', folder: '2026-12-28_studio' },
  ] }));
  await writeFile(path.join(dir, 'workspace', '2026-12-27_board', 'content.card.json'), JSON.stringify({
    format: 'mrmak-card', version: 1, template: 'gallery', title: 'Board', summary: '',
    items: [
      { id: 'one', title: '[vera-partner] Old', body: '', status: 'done' },
      { id: 'two', title: '[vera-partner] Current', body: '', status: 'in-progress' },
    ],
  }));
  for (const name of ['ilan-gameplay-programmer', 'mira-artist']) await mkdir(path.join(dir, '.claude', 'worktrees', name), { recursive: true });
  return studioDir;
}

const fakeGit = branches => async (worktree, args) => {
  const name = path.basename(worktree);
  if (args[0] === 'symbolic-ref') {
    if (branches[name] === undefined) throw new Error('detached');
    return `${branches[name]}\n`;
  }
  if (args[0] === 'log') return '2026-12-28T09:00:00+01:00\n';
  throw new Error(`unexpected git ${args.join(' ')}`);
};

test('collectStatus joins the roster, worktrees, GitHub, transcripts, night queue and board', () =>
  withTempDir(async dir => {
    const studioDir = await makeStudio(dir);
    const home = path.join(dir, 'home');
    const ilan = path.join(dir, '.claude', 'worktrees', 'ilan-gameplay-programmer');
    const transcripts = claudeProjectDir(home, ilan);
    await mkdir(transcripts, { recursive: true });
    await writeFile(path.join(transcripts, 's.jsonl'), '{}\n');
    await utimes(path.join(transcripts, 's.jsonl'), minutesAgo(2), minutesAgo(2));
    await mkdir(path.join(dir, '.claude', 'worktrees', 'mira-artist', 'jobs', 'night', 'r07'), { recursive: true });
    await writeFile(path.join(dir, '.claude', 'worktrees', 'mira-artist', 'jobs', 'night', 'r07', 'request.json'), '{}');

    const gh = async args => {
      if (args[0] === 'issue') return [
        { number: 12, title: 'Ramming damage', url: 'u', labels: [{ name: 'staff:ilan-gameplay-programmer' }] },
        { number: 9, title: 'R07 concept', url: 'u', labels: [{ name: 'staff:mira-artist' }] },
      ];
      return [{ number: 15, headRefName: '12-ramming', url: 'u', isDraft: false, comments: [] }];
    };
    const model = await collectStatus({ root: dir, studioDir, home, now: NOW, git: fakeGit({ 'ilan-gameplay-programmer': '12-ramming' }), gh });

    assert.deepEqual(model.employees.map(({ name, focus, state }) => ({ name, focus, state })), [
      { name: 'ilan-gameplay-programmer', focus: '#12 Ramming damage → PR #15', state: 'in chat now' },
      { name: 'mira-artist', focus: '#9 R07 concept', state: 'idle' },
    ]);
    assert.deepEqual(model.employees[0].lastActivity, minutesAgo(2));
    assert.equal(model.employees[1].lastActivity, null, 'a detached worktree has no commit of its own');
    assert.deepEqual(model.night, [{ name: 'mira-artist', queued: 1, running: 0 }]);
    assert.deepEqual(model.board, [{ title: '[vera-partner] Current', status: 'in-progress' }]);
    assert.deepEqual(model.problems, []);
  }));

test('collectStatus ignores pull requests from forks and QA verdicts from strangers', () =>
  withTempDir(async dir => {
    const studioDir = await makeStudio(dir);
    const issues = [{ number: 12, title: 'Ramming damage', url: 'u', labels: [{ name: 'staff:ilan-gameplay-programmer' }] }];
    const stateWith = async pulls => (await collectStatus({ root: dir, studioDir, home: path.join(dir, 'home'), now: NOW,
      git: fakeGit({ 'ilan-gameplay-programmer': '12-ramming' }), gh: async args => (args[0] === 'issue' ? issues : pulls) })).employees[0];

    const fork = { number: 20, headRefName: '12-ramming', isCrossRepository: true, isDraft: false, comments: [] };
    assert.deepEqual(await stateWith([fork]).then(({ focus, state }) => ({ focus, state })), { focus: '#12 Ramming damage', state: 'on its branch, no pull request yet' });

    const own = (association, body = 'qa: approved') => ({ number: 15, headRefName: '12-ramming', isCrossRepository: false, isDraft: false,
      comments: [{ body, createdAt: '2026-12-28T09:00:00Z', authorAssociation: association }] });
    assert.equal((await stateWith([own('NONE')])).state, 'waiting for QA');
    assert.equal((await stateWith([own('CONTRIBUTOR')])).state, 'waiting for QA');
    assert.equal((await stateWith([own('OWNER')])).state, "waiting for the owner's merge");
    assert.equal((await stateWith([own('COLLABORATOR', 'qa: changes requested')])).state, 'changes requested');
  }));

test('collectStatus still lists everyone when GitHub fails or a worktree is missing', () =>
  withTempDir(async dir => {
    const studioDir = await makeStudio(dir);
    await import('node:fs/promises').then(fs => fs.rm(path.join(dir, '.claude', 'worktrees', 'mira-artist'), { recursive: true }));
    const gh = async () => { throw new Error('gh issue list failed: offline'); };
    const model = await collectStatus({ root: dir, studioDir, home: path.join(dir, 'home'), now: NOW, git: fakeGit({}), gh });

    assert.deepEqual(model.employees.map(({ name, state }) => ({ name, state })), [
      { name: 'ilan-gameplay-programmer', state: 'idle' },
      { name: 'mira-artist', state: 'worktree missing' },
    ]);
    assert.deepEqual(model.problems, ['GitHub could not be read, so issues and pull requests are missing.']);
  }));

test('readStatusConfig defaults to the Studio card and refuses a file or card folder that leaves it', () =>
  withTempDir(async dir => {
    await writeFile(path.join(dir, 'config.json'), JSON.stringify({ board: { entity: 'b', archive: 'a.md' } }));
    assert.deepEqual(await readStatusConfig(dir), { entity: 'studio', file: 'now.md' });
    for (const file of ['../now.md', 'now.txt', 'sub/now.md', '']) {
      await writeFile(path.join(dir, 'config.json'), JSON.stringify({ status: { entity: 'studio', file } }));
      await assert.rejects(readStatusConfig(dir), /status\.file/);
    }
    await mkdir(path.join(dir, 'workspace'), { recursive: true });
    await writeFile(path.join(dir, 'workspace', 'workspace.json'), JSON.stringify({ entities: [{ id: 'studio', folder: '../outside' }] }));
    await assert.rejects(statusPath(dir, { entity: 'studio', file: 'now.md' }), /unusable folder/);
    await assert.rejects(statusPath(dir, { entity: 'nope', file: 'now.md' }), /not found/);
  }));

test('writeStatus writes the card file and leaves no temporary file behind', () =>
  withTempDir(async dir => {
    const studioDir = await makeStudio(dir);
    const file = await writeStatus({ root: dir, studioDir, home: path.join(dir, 'home'), now: NOW, git: fakeGit({}), gh: async () => [] });
    assert.equal(file, path.join(dir, 'workspace', '2026-12-28_studio', 'now.md'));
    const markdown = await readFile(file, 'utf8');
    assert.match(markdown, /\| ilan-gameplay-programmer \| — \| idle \| — \|/);
    const { readdir } = await import('node:fs/promises');
    assert.deepEqual((await readdir(path.dirname(file))).sort(), ['now.md']);
  }));

test('main --print writes the tab to stdout and a bad flag exits 1 with the usage', () =>
  withTempDir(async dir => {
    const { main } = await import('../../studio-status.mjs');
    const studioDir = await makeStudio(dir);
    let out = '';
    let err = '';
    const io = { stdout: { write: text => { out += text; } }, stderr: { write: text => { err += text; } } };
    const code = await main(['--print'], { ...io, root: dir, studioDir, home: path.join(dir, 'home'), now: NOW, git: fakeGit({}), gh: async () => [] });
    assert.equal(code, 0);
    assert.match(out, /^# Now\n/);
    assert.equal(await main(['--bogus'], io), 1);
    assert.match(err, /Usage: node scripts\/studio-status\.mjs/);
  }));
