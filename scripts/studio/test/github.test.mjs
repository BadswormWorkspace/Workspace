import assert from 'node:assert/strict';
import childProcess from 'node:child_process';
import test from 'node:test';

import { fetchIssues, fetchPulls, issueNumber, issueOutcome, runGh } from '../github.mjs';
import { withPatched } from './helpers.mjs';

const ISSUE_FIELDS = 'number,title,labels,state,stateReason,closedAt,url';
const PULL_FIELDS = 'number,headRefName,baseRefName,state,mergedAt,comments,url';

/** A label as `gh --json labels` prints it. */
const label = name => ({ id: `LA_${name}`, name, description: '', color: 'ededed' });

/** An issue as `gh issue list --json` prints it: an open one unless overridden. */
const rawIssue = (overrides = {}) => ({
  number: 7,
  title: 'Door script',
  url: 'https://github.com/owner/repo/issues/7',
  state: 'OPEN',
  stateReason: '',
  closedAt: null,
  labels: [label('staff:nora')],
  ...overrides,
});

/** A comment as `gh pr list --json comments` prints it. */
const comment = (body, createdAt) => ({ id: `IC_${createdAt}`, author: { login: 'qa-bot' }, body, createdAt });

/** A pull request as `gh pr list --json` prints it: an open one from the branch of issue 7 into `main` unless overridden. */
const rawPull = (overrides = {}) => ({
  number: 70,
  headRefName: '7-door-script',
  baseRefName: 'main',
  state: 'OPEN',
  mergedAt: null,
  comments: [],
  url: 'https://github.com/owner/repo/pull/70',
  ...overrides,
});

const merged = (overrides = {}) => rawPull({ state: 'MERGED', mergedAt: '2026-12-21T10:00:00Z', ...overrides });
const closedUnmerged = (overrides = {}) => rawPull({ state: 'CLOSED', ...overrides });

/** A `gh` that records its calls and answers each with `answer`. */
function fakeGh(answer) {
  const calls = [];
  const gh = async args => {
    calls.push(args);
    return answer;
  };
  return { gh, calls };
}

const issue = (overrides = {}) => ({
  number: 7,
  title: 'Door script',
  url: 'https://github.com/owner/repo/issues/7',
  state: 'OPEN',
  stateReason: null,
  closedAt: null,
  size: null,
  game: null,
  ...overrides,
});

test('issueNumber reads the number an issue branch starts with', () => {
  assert.equal(issueNumber('7-door-script'), 7);
  assert.equal(issueNumber('1234-boss-vfx'), 1234);
  assert.equal(issueNumber('007-door-script'), 7);
});

test('issueNumber is null for a branch that is not an issue branch', () => {
  for (const branch of [null, undefined, '', 'main', '7', 'door-7-script', 'feature/7-door-script', '-7-door']) {
    assert.equal(issueNumber(branch), null, String(branch));
  }
});

test('fetchIssues asks gh for every issue of the employee', async () => {
  const { gh, calls } = fakeGh([]);
  assert.deepEqual(await fetchIssues('nora', gh), []);
  assert.deepEqual(calls, [['issue', 'list', '--label', 'staff:nora', '--state', 'all', '--limit', '1000', '--json', ISSUE_FIELDS]]);
});

test('fetchIssues turns each gh issue into an Issue', async () => {
  const closed = rawIssue({
    number: 9,
    title: 'Boss VFX',
    url: 'https://github.com/owner/repo/issues/9',
    state: 'CLOSED',
    stateReason: 'NOT_PLANNED',
    closedAt: '2026-12-22T08:00:00Z',
    labels: [label('staff:nora'), label('size:M'), label('game:door-quest')],
  });
  const { gh } = fakeGh([rawIssue(), closed]);
  assert.deepEqual(await fetchIssues('nora', gh), [
    { number: 7, title: 'Door script', url: 'https://github.com/owner/repo/issues/7', state: 'OPEN', stateReason: null, closedAt: null, size: null, game: null },
    { number: 9, title: 'Boss VFX', url: 'https://github.com/owner/repo/issues/9', state: 'CLOSED', stateReason: 'NOT_PLANNED', closedAt: '2026-12-22T08:00:00Z', size: 'M', game: 'door-quest' },
  ]);
});

test('size and game come from labels', async () => {
  const labelled = (...names) => rawIssue({ labels: names.map(label) });
  const { gh } = fakeGh([
    labelled('staff:nora', 'size:S', 'game:door-quest'),
    labelled('staff:nora', 'size:M'),
    labelled('staff:nora', 'size:L', 'game:night-props', 'bug'),
    labelled('staff:nora'),
    labelled('staff:nora', 'size:XL', 'size:', 'game:'),
    labelled('staff:nora', 'size:XL', 'size:L'),
  ]);
  const found = (await fetchIssues('nora', gh)).map(({ size, game }) => ({ size, game }));
  assert.deepEqual(found, [
    { size: 'S', game: 'door-quest' },
    { size: 'M', game: null },
    { size: 'L', game: 'night-props' },
    { size: null, game: null },
    { size: null, game: null },
    { size: 'L', game: null },
  ]);
});

test('fetchIssues passes on the failure of gh', async () => {
  const gh = async () => {
    throw new Error('gh issue list failed: HTTP 401');
  };
  await assert.rejects(fetchIssues('nora', gh), /HTTP 401/);
});

test('fetchIssues refuses an answer that is not a list', async () => {
  await assert.rejects(fetchIssues('nora', async () => ({ message: 'oops' })), /list/);
});

test('fetchPulls asks gh for every pull request', async () => {
  const pulls = [rawPull(), merged({ number: 71, headRefName: '8-boss-vfx' })];
  const { gh, calls } = fakeGh(pulls);
  assert.deepEqual(await fetchPulls(gh), pulls);
  assert.deepEqual(calls, [['pr', 'list', '--state', 'all', '--limit', '1000', '--json', PULL_FIELDS]]);
});

test('fetchPulls refuses an answer that is not a list', async () => {
  await assert.rejects(fetchPulls(async () => null), /list/);
});

test('an issue with a merged pull request is accepted', () => {
  const result = issueOutcome(issue({ state: 'CLOSED', stateReason: 'COMPLETED' }), [merged()]);
  assert.deepEqual(result, { outcome: 'accepted', attempts: 1, qa: null });
});

test('a merged pull request accepts an issue that is still open', () => {
  assert.equal(issueOutcome(issue(), [merged()]).outcome, 'accepted');
});

test('an issue is accepted when the merged pull request follows a rejected attempt', () => {
  const pulls = [closedUnmerged({ number: 70 }), merged({ number: 72, headRefName: '7-door-script-again' })];
  assert.deepEqual(issueOutcome(issue({ state: 'CLOSED' }), pulls), { outcome: 'accepted', attempts: 2, qa: null });
});

test('a pull request merged into an accepted base is accepted', () => {
  assert.deepEqual(issueOutcome(issue(), [merged({ baseRefName: 'main' })]), { outcome: 'accepted', attempts: 1, qa: null });
  assert.deepEqual(issueOutcome(issue(), [merged({ baseRefName: 'main' })], ['main']).outcome, 'accepted');
});

test('a merge anywhere but into an accepted base is no acceptance', () => {
  const noBase = merged();
  delete noBase.baseRefName;
  const elsewhere = [
    merged({ baseRefName: 'tmp' }),
    merged({ baseRefName: '8-boss-vfx' }), // another issue branch
    merged({ baseRefName: '7-door-script-wip' }),
    merged({ baseRefName: 'feature/7-door-script' }),
    merged({ baseRefName: 'Main' }), // branch names are case-sensitive
    merged({ baseRefName: '' }),
    merged({ baseRefName: null }),
    merged({ baseRefName: 42 }),
    noBase,
  ];
  for (const pull of elsewhere) {
    assert.deepEqual(issueOutcome(issue(), [pull]), { outcome: 'open', attempts: 1, qa: null }, String(pull.baseRefName));
    assert.equal(issueOutcome(issue({ state: 'CLOSED' }), [pull]).outcome, 'rejected', String(pull.baseRefName));
  }
  const bydate = rawPull({ state: 'CLOSED', mergedAt: '2026-12-21T10:00:00Z', baseRefName: 'tmp' });
  assert.equal(issueOutcome(issue(), [bydate]).outcome, 'open', 'a merge date does not make it an acceptance either');
});

test('a configured game parent branch is accepted, and main only while it is listed', () => {
  const intoGame = merged({ baseRefName: 'concept/scrap-arena' });
  assert.equal(issueOutcome(issue(), [intoGame], ['main', 'concept/scrap-arena']).outcome, 'accepted');
  assert.equal(issueOutcome(issue(), [intoGame]).outcome, 'open', 'the default list is main alone');
  assert.equal(issueOutcome(issue(), [merged({ baseRefName: 'main' })], ['concept/scrap-arena']).outcome, 'open');
  assert.equal(issueOutcome(issue(), [merged({ baseRefName: 'tmp' })], []).outcome, 'open', 'an empty list accepts nothing');
});

test('a merge into a parent branch accepts the issue, even after a merge elsewhere', () => {
  const pulls = [merged({ number: 71, baseRefName: '8-boss-vfx' }), merged({ number: 72, baseRefName: 'door-quest' })];
  assert.equal(issueOutcome(issue(), pulls).outcome, 'open');
  assert.equal(issueOutcome(issue(), pulls, ['door-quest']).outcome, 'accepted');
});

test('a pull request counts as merged by its merge date as well as by its state', () => {
  const pull = rawPull({ state: 'CLOSED', mergedAt: '2026-12-21T10:00:00Z' });
  assert.equal(issueOutcome(issue({ state: 'CLOSED' }), [pull]).outcome, 'accepted');
});

test('a closed issue with no merged pull request is rejected', () => {
  const closed = issue({ state: 'CLOSED', stateReason: 'NOT_PLANNED' });
  assert.deepEqual(issueOutcome(closed, [closedUnmerged()]), { outcome: 'rejected', attempts: 1, qa: null });
  assert.deepEqual(issueOutcome(closed, []), { outcome: 'rejected', attempts: 0, qa: null });
});

test('an open issue with a pull request closed unmerged is rework', () => {
  assert.deepEqual(issueOutcome(issue(), [closedUnmerged()]), { outcome: 'rework', attempts: 1, qa: null });
});

test('an open issue is rework even while a new attempt is open', () => {
  const pulls = [closedUnmerged({ number: 70 }), rawPull({ number: 72, headRefName: '7-door-script-again' })];
  assert.deepEqual(issueOutcome(issue(), pulls), { outcome: 'rework', attempts: 2, qa: null });
});

test('an open issue with no pull request, or only an open one, is open', () => {
  assert.deepEqual(issueOutcome(issue(), []), { outcome: 'open', attempts: 0, qa: null });
  assert.deepEqual(issueOutcome(issue(), [rawPull()]), { outcome: 'open', attempts: 1, qa: null });
});

test('only the pull requests on the issue branch belong to the issue', () => {
  const others = [
    merged({ number: 80, headRefName: '8-boss-vfx' }),
    merged({ number: 81, headRefName: '70-door-script' }),
    merged({ number: 82, headRefName: 'main' }),
    merged({ number: 83, headRefName: null }),
    merged({ number: 84, headRefName: 'feature/7-door-script' }),
  ];
  assert.deepEqual(issueOutcome(issue(), others), { outcome: 'open', attempts: 0, qa: null });
});

test('attempts counts every PR of the issue', () => {
  const pulls = [
    closedUnmerged({ number: 70 }),
    closedUnmerged({ number: 71, headRefName: '7-door-script-v2' }),
    rawPull({ number: 72, headRefName: '7-door-script-v3' }),
    merged({ number: 80, headRefName: '8-boss-vfx' }),
  ];
  assert.equal(issueOutcome(issue(), pulls).attempts, 3);
});

test('qa takes the latest verdict', () => {
  const pulls = [
    rawPull({
      comments: [
        comment('QA: changes requested\nThe door clips through the wall.', '2026-12-20T09:00:00Z'),
        comment('Pushed a fix.', '2026-12-20T10:00:00Z'),
        comment('QA: approved', '2026-12-20T11:00:00Z'),
      ],
    }),
  ];
  assert.equal(issueOutcome(issue(), pulls).qa, 'approved');
  const reversed = [rawPull({ comments: [comment('QA: approved', '2026-12-20T09:00:00Z'), comment('QA: changes requested', '2026-12-20T11:00:00Z')] })];
  assert.equal(issueOutcome(issue(), reversed).qa, 'changes requested');
});

test('qa takes the latest verdict across the pull requests of the issue, whatever their order', () => {
  const pulls = [
    rawPull({ number: 72, headRefName: '7-door-script-v2', comments: [comment('QA: approved', '2026-12-22T09:00:00Z')] }),
    closedUnmerged({ number: 70, comments: [comment('QA: changes requested', '2026-12-20T09:00:00Z')] }),
  ];
  assert.equal(issueOutcome(issue(), pulls).qa, 'approved');
});

test('qa reads the verdict on a line of its own, whatever its case', () => {
  const body = 'Checked the door in game.\nqa: Changes Requested\nSee the clip attached.';
  const pulls = [rawPull({ comments: [comment(body, '2026-12-20T09:00:00Z')] })];
  assert.equal(issueOutcome(issue(), pulls).qa, 'changes requested');
});

test('qa uses the last verdict of a comment that has several', () => {
  const pulls = [rawPull({ comments: [comment('QA: changes requested\nFixed since.\nQA: approved', '2026-12-20T09:00:00Z')] })];
  assert.equal(issueOutcome(issue(), pulls).qa, 'approved');
});

test('qa ignores comments that are no verdict and the comments of other issues', () => {
  const pulls = [
    rawPull({
      comments: [
        comment('Looks fine, I think QA: approved is next.', '2026-12-20T09:00:00Z'),
        comment('QA: maybe', '2026-12-20T10:00:00Z'),
        comment(null, '2026-12-20T11:00:00Z'),
      ],
    }),
    merged({ number: 80, headRefName: '8-boss-vfx', comments: [comment('QA: approved', '2026-12-25T09:00:00Z')] }),
  ];
  assert.equal(issueOutcome(issue(), pulls).qa, null);
});

test('qa reads a verdict only as a whole word', () => {
  const verdictOf = body => issueOutcome(issue(), [rawPull({ comments: [comment(body, '2026-12-20T09:00:00Z')] })]).qa;
  for (const body of ['QA: approvedish', 'QA: approvedly', 'QA: approved2', 'QA: approved_by_nobody', 'QA: changes requestedly', 'QA: unapproved', 'QA: disapproved']) {
    assert.equal(verdictOf(body), null, body);
  }
  for (const body of ['QA: approved', 'QA: approved.', 'QA: approved - door verified', 'QA: changes requested!']) {
    assert.notEqual(verdictOf(body), null, body);
  }
});

test('a pull request without a comment list has no verdict', () => {
  const { comments, ...bare } = rawPull();
  assert.equal(issueOutcome(issue(), [bare]).qa, null);
});

/** Run `runGh(args)` with `gh` replaced by this Node binary, so the real `execFile` runs without GitHub. */
function runGhAsNode(args, calls = []) {
  const asNode = original => (file, argv, options, callback) => {
    calls.push({ file, options });
    return original(process.execPath, argv, options, callback);
  };
  return withPatched(childProcess, 'execFile', asNode, () => runGh(args));
}

test('runGh runs gh without a shell and parses its JSON', async () => {
  const calls = [];
  const answer = await runGhAsNode(['-e', 'process.stdout.write(JSON.stringify([{ number: 7 }]))'], calls);
  assert.deepEqual(answer, [{ number: 7 }]);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].file, 'gh');
  assert.ok(!calls[0].options.shell, 'arguments must not go through a shell');
});

test('runGh passes each argument as it is, even one a shell would split', async () => {
  const answer = await runGhAsNode(['-e', 'process.stdout.write(JSON.stringify(process.argv.slice(1)))', 'staff:nora; echo $HOME', 'two words']);
  assert.deepEqual(answer, ['staff:nora; echo $HOME', 'two words']);
});

test('runGh reads output larger than the default buffer', async () => {
  const answer = await runGhAsNode(['-e', 'process.stdout.write(JSON.stringify("x".repeat(3 * 1024 * 1024)))']);
  assert.equal(answer.length, 3 * 1024 * 1024);
});

test('runGh throws with the stderr of gh when it exits non-zero', async () => {
  const script = 'console.error("GraphQL: Could not resolve to a Repository"); process.exit(1)';
  await assert.rejects(runGhAsNode(['-e', script]), /Could not resolve to a Repository/);
});

test('runGh throws when gh prints something that is not JSON', async () => {
  await assert.rejects(runGhAsNode(['-e', 'process.stdout.write("not json")']), /not JSON/);
});
