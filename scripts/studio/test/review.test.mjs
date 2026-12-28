import assert from 'node:assert/strict';
import test from 'node:test';

import { buildLedger, lockRecord } from '../ledger.mjs';
import { buildReview } from '../review.mjs';

const RATES = { input: 4, cacheRead: 0.5, cacheWrite5m: 5, cacheWrite1h: 8, output: 20 };
const MILLION = 1_000_000;
const ESTIMATE = 'Costs are estimates from list prices; on a subscription plan they are not what you pay.';
const MEMORY_LIMIT = 12 * 1024;

/** `usdToEur` 0.5 and whole-million token counts keep every sum exact: a million `model-a` input tokens cost 2 EUR, output 10 EUR. */
const prices = {
  checked: '2026-12-27',
  usdToEur: 0.5,
  models: { 'model-a': RATES },
  generation: { 'fal/model-x': { perJob: 1 } },
};

const employee = (name, role, overrides = {}) => ({
  name,
  role,
  cli: 'claude',
  model: 'model-a',
  hired: '2026-12-01',
  worktree: `.claude/worktrees/${name}`,
  predecessor: null,
  ...overrides,
});

const closedIssue = (number, size, overrides = {}) => ({
  number,
  title: `Issue ${number}`,
  url: `https://github.com/owner/repo/issues/${number}`,
  state: 'CLOSED',
  stateReason: 'COMPLETED',
  closedAt: '2026-12-22T08:00:00Z',
  size,
  game: 'mr-mak',
  ...overrides,
});

const pull = (number, state) => ({
  number: 100 + number,
  headRefName: `${number}-work`,
  baseRefName: 'main',
  state,
  mergedAt: state === 'MERGED' ? '2026-12-21T10:00:00Z' : null,
  comments: [],
  url: `https://github.com/owner/repo/pull/${100 + number}`,
});

const usage = (branch, tokens = {}, overrides = {}) => ({
  at: '2026-12-20T09:00:00.000Z',
  model: 'model-a',
  branch,
  tokens: { input: 0, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: 0, ...tokens },
  ...overrides,
});

const job = (branch, overrides = {}) => ({
  provider: 'fal',
  endpoint: 'model-x',
  at: '2026-12-20T09:00:00+00:00',
  branch,
  path: '/studio/job.json',
  ...overrides,
});

/**
 * The ledger of `name` for `role`, ranked unless `ranked: false`. `work` lists `{ number, size, million?, outcome? }`:
 * one issue with its pull request (merged unless `outcome` says otherwise) and `million` million input tokens spent on it.
 */
function ledgerOf(name, role, { ranked = true, work = [], usage: extraUsage = [], jobs = [], since, ...rest } = {}) {
  const issues = work.map(({ number, size, closedAt }) => closedIssue(number, size, closedAt ? { closedAt } : {}));
  const pulls = work.map(({ number, outcome = 'MERGED' }) => pull(number, outcome));
  const spent = work.map(({ number, million = 0 }) => usage(`${number}-work`, { input: million * MILLION }));
  return buildLedger({
    employee: employee(name, role, rest.employee),
    ranked,
    usage: [...spent, ...extraUsage],
    jobs,
    issues,
    pulls,
    prices,
    since,
  });
}

const review = (ledgers, overrides = {}) =>
  buildReview({ ledgers, predecessors: {}, memoryBytes: {}, prices, since: null, ...overrides });

const names = employees => employees.map(entry => entry.name);

test('ranks only within a role', () => {
  const result = review([
    ledgerOf('nora', 'gameplay-programmer', { work: [{ number: 1, size: 'M', million: 2 }] }), // 4 EUR / 2 points = 2
    ledgerOf('omar', 'gameplay-programmer', { work: [{ number: 2, size: 'M', million: 1 }] }), // 2 EUR / 2 points = 1
    ledgerOf('ines', 'gameplay-programmer', { work: [{ number: 3, size: 'M', million: 3, outcome: 'CLOSED' }] }), // rejected: no efficiency
    ledgerOf('ada', 'artist', { work: [{ number: 4, size: 'S', million: 5 }] }), // 10 EUR / 1 point = 10
    ledgerOf('quinn', 'qa', { ranked: false, work: [{ number: 5, size: 'S', million: 1 }] }),
  ]);

  assert.deepEqual(Object.keys(result.ranked), ['artist', 'gameplay-programmer']);
  const programmers = result.ranked['gameplay-programmer'];
  // best first, the one with no efficiency last, and the artist's 10 never enters the programmers' median
  assert.deepEqual(names(programmers.employees), ['omar', 'nora', 'ines']);
  assert.deepEqual(programmers.employees.map(entry => entry.efficiency), [1, 2, null]);
  assert.equal(programmers.median, 1.5);
  assert.equal(result.ranked.artist.median, 10);
  assert.deepEqual(names(result.ranked.artist.employees), ['ada']);
});

test('the median of a role skips employees with no efficiency, and is null when none has one', () => {
  const odd = review([
    ledgerOf('a', 'artist', { work: [{ number: 1, size: 'S', million: 1 }] }), // 2
    ledgerOf('b', 'artist', { work: [{ number: 2, size: 'S', million: 5 }] }), // 10
    ledgerOf('c', 'artist', { work: [{ number: 3, size: 'S', million: 2 }] }), // 4
    ledgerOf('d', 'artist'),
  ]);
  assert.equal(odd.ranked.artist.median, 4);
  const none = review([ledgerOf('d', 'artist'), ledgerOf('e', 'game-designer', { work: [{ number: 4, size: 'S', million: 1 }] })]);
  assert.equal(none.ranked.artist.median, null);
  assert.equal(none.ranked['game-designer'].median, 2);
});

test('an employee entry carries points, unattributed cost, tokens and the lower bound', () => {
  const ledger = ledgerOf('nora', 'gameplay-programmer', {
    work: [{ number: 1, size: 'L', million: 1 }, { number: 2, size: 'S', million: 1, outcome: 'CLOSED' }],
    usage: [usage('main', { output: MILLION })],
    jobs: [job('main', { endpoint: 'unlisted' })],
  });
  const [entry] = review([ledger]).ranked['gameplay-programmer'].employees;
  assert.deepEqual(entry, {
    name: 'nora',
    efficiency: (2 + 2 + 10) / 4,
    acceptedPoints: 4,
    rejectedPoints: 1,
    unattributedEur: 10,
    tokens: { input: 2 * MILLION, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: MILLION },
    lowerBound: true,
    predecessor: null,
  });
});

test('partner, producer, qa and playtester appear only as unranked with cost and tokens', () => {
  const result = review([
    ledgerOf('paula', 'partner', { ranked: false, usage: [usage('main', { input: MILLION })] }),
    ledgerOf('pia', 'producer', { ranked: false, usage: [usage('main', { output: MILLION })] }),
    ledgerOf('quinn', 'qa', { ranked: false, work: [{ number: 5, size: 'S', million: 1 }], employee: { cli: 'kimi' } }),
    ledgerOf('tess', 'playtester', { ranked: false }),
    ledgerOf('nora', 'gameplay-programmer', { work: [{ number: 1, size: 'M', million: 1 }] }),
  ]);

  assert.deepEqual(Object.keys(result.ranked), ['gameplay-programmer']);
  assert.deepEqual(result.unranked, [
    { name: 'paula', role: 'partner', eur: 2, tokens: { input: MILLION, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: 0 }, lowerBound: false },
    { name: 'pia', role: 'producer', eur: 10, tokens: { input: 0, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: MILLION }, lowerBound: false },
    { name: 'quinn', role: 'qa', eur: 2, tokens: { input: MILLION, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: 0 }, lowerBound: true },
    { name: 'tess', role: 'playtester', eur: 0, tokens: { input: 0, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: 0 }, lowerBound: false },
  ]);
  for (const entry of result.ranked['gameplay-programmer'].employees) assert.notEqual(entry.name, 'quinn');
});

test('notes name each unpriced model', () => {
  const result = review([
    ledgerOf('nora', 'gameplay-programmer', {
      work: [{ number: 1, size: 'M', million: 1 }],
      usage: [usage('1-work', { input: 1 }, { model: 'model-z' }), usage('main', { input: 1 }, { model: 'model-b' })],
    }),
    ledgerOf('omar', 'gameplay-programmer', { usage: [usage('main', { input: 1 }, { model: 'model-z' })] }), // named once, not per employee
    ledgerOf('quinn', 'qa', { ranked: false, usage: [usage('main', { input: 1 }, { model: 'model-q' })] }), // unranked work counts too
  ]);
  assert.equal(result.notes[0], ESTIMATE);
  const about = model => result.notes.filter(note => note.includes(`Model ${model} `));
  assert.equal(about('model-b').length, 1);
  assert.equal(about('model-z').length, 1);
  assert.equal(about('model-q').length, 1);
  assert.equal(about('model-a').length, 0, 'a priced model is not noted');
  assert.match(about('model-z')[0], /no price/);
});

test('notes name each unpriced endpoint, each unknown cli and model-less usage', () => {
  const result = review([
    ledgerOf('nora', 'artist', {
      jobs: [job('main', { endpoint: 'zeta' }), job('main', { provider: 'higgsfield', endpoint: 'alpha' }), job('main')],
      usage: [usage('main', { input: 1 }, { model: null })],
    }),
    ledgerOf('ada', 'artist', { jobs: [job('main', { endpoint: 'zeta' })], employee: { cli: 'kimi' } }),
    ledgerOf('omar', 'artist', { employee: { cli: 'kimi' } }),
    ledgerOf('lou', 'artist', { employee: { cli: 'opencode' } }),
    ledgerOf('cleo', 'artist', { employee: { cli: 'codex' } }),
  ]);
  const notes = result.notes.join('\n');
  assert.equal(result.notes.filter(note => note.includes('fal/zeta')).length, 1);
  assert.equal(result.notes.filter(note => note.includes('higgsfield/alpha')).length, 1);
  assert.equal(result.notes.some(note => note.includes('fal/model-x')), false, 'a priced endpoint is not noted');
  const kimi = result.notes.filter(note => note.includes('kimi'));
  assert.equal(kimi.length, 1);
  assert.match(kimi[0], /ada, omar/);
  assert.equal(result.notes.filter(note => note.includes('opencode')).length, 1);
  assert.equal(notes.includes('codex'), false, 'a CLI whose usage is read is not noted');
  assert.equal(result.notes.filter(note => /no model name/i.test(note)).length, 1);
});

test('a clean review has only the estimate note', () => {
  const result = review([ledgerOf('nora', 'gameplay-programmer', { work: [{ number: 1, size: 'M', million: 1 }] })]);
  assert.deepEqual(result.notes, [ESTIMATE]);
});

test('notes say what a period left out because its time is unknown', () => {
  const result = review(
    [ledgerOf('nora', 'artist', { since: '2026-12-01', usage: [usage('main', { input: 1 }, { at: '' })], jobs: [job('main', { at: 'later' })] })],
    { since: '2026-12-01' },
  );
  assert.equal(result.notes.filter(note => /time is unknown/.test(note)).length, 1);
  assert.match(result.notes.find(note => /time is unknown/.test(note)), /1 usage record and 1 generation job/);
});

test('flags memory over 12 KiB', () => {
  const ledgers = ['nora', 'omar', 'ada', 'lou', 'quinn'].map((name, at) => ledgerOf(name, at === 4 ? 'qa' : 'artist', { ranked: at !== 4 }));
  const result = review(ledgers, {
    memoryBytes: { nora: MEMORY_LIMIT, omar: MEMORY_LIMIT + 1, ada: 0, quinn: 5 * MEMORY_LIMIT },
  });
  assert.equal(MEMORY_LIMIT, 12288);
  assert.deepEqual(result.memoryOverLimit, ['omar', 'quinn']); // exactly 12 KiB is within the limit; lou has no size at all
  assert.deepEqual(review([ledgerOf('nora', 'artist')]).memoryOverLimit, []);
});

test('reads predecessor efficiency from record.lock', () => {
  const former = ledgerOf('gus', 'gameplay-programmer', { work: [{ number: 1, size: 'M', million: 3 }] }); // 6 EUR / 2 points = 3
  const lock = JSON.parse(JSON.stringify(lockRecord(former, new Date('2026-12-26T10:00:00Z'))));
  const result = review(
    [
      ledgerOf('nora', 'gameplay-programmer', { work: [{ number: 2, size: 'M', million: 1 }], employee: { predecessor: 'gus' } }),
      ledgerOf('omar', 'gameplay-programmer', { work: [{ number: 3, size: 'M', million: 1 }] }),
    ],
    { predecessors: { gus: lock } },
  );
  const [nora, omar] = result.ranked['gameplay-programmer'].employees; // equal efficiency: by name
  assert.deepEqual([nora.name, omar.name], ['nora', 'omar']);
  assert.deepEqual(nora.predecessor, { name: 'gus', efficiency: 3 });
  assert.equal(omar.predecessor, null);
  assert.deepEqual(result.notes, [ESTIMATE]);
});

test('a predecessor with no readable record.lock has no efficiency, and the review says so', () => {
  const noPoints = JSON.parse(JSON.stringify(lockRecord(ledgerOf('gus', 'artist'))));
  const cases = {
    missing: {},
    unreadable: { gus: null },
    'not a lock': { gus: { generatedAt: 'x' } },
  };
  for (const [label, predecessors] of Object.entries(cases)) {
    const result = review([ledgerOf('nora', 'artist', { employee: { predecessor: 'gus' } })], { predecessors });
    assert.deepEqual(result.ranked.artist.employees[0].predecessor, { name: 'gus', efficiency: null }, label);
    assert.equal(result.notes.filter(note => note.includes('record.lock') && note.includes('gus')).length, 1, label);
  }
  // a lock that is readable but whose employee had no accepted points is not a data problem: its efficiency is null
  const result = review([ledgerOf('nora', 'artist', { employee: { predecessor: 'gus' } })], { predecessors: { gus: noPoints } });
  assert.deepEqual(result.ranked.artist.employees[0].predecessor, { name: 'gus', efficiency: null });
  assert.deepEqual(result.notes, [ESTIMATE]);
});

test('the worst issues are the five accepted ones that cost most per point', () => {
  const work = [
    { number: 1, size: 'S', million: 1 }, // 2 EUR / 1
    { number: 2, size: 'S', million: 9 }, // 18 / 1
    { number: 3, size: 'M', million: 8 }, // 16 / 2 = 8
    { number: 4, size: 'L', million: 12 }, // 24 / 4 = 6
    { number: 5, size: 'S', million: 2 }, // 4
    { number: 6, size: 'M', million: 5 }, // 10 / 2 = 5
    { number: 7, size: 'S', million: 6 }, // 12 / 1 = 12
    { number: 8, size: 'S', million: 20, outcome: 'CLOSED' }, // rejected: not an accepted row
    { number: 9, size: null, million: 20 }, // accepted but unsized: no points to divide by
  ];
  const result = review([
    ledgerOf('nora', 'gameplay-programmer', { work }),
    ledgerOf('quinn', 'qa', { ranked: false, work: [{ number: 10, size: 'S', million: 30 }] }), // unranked work is not ranked
  ]);
  assert.deepEqual(result.worstIssues.map(entry => entry.number), [2, 7, 3, 4, 6]);
  const [worst] = result.worstIssues;
  assert.equal(worst.employee, 'nora');
  assert.equal(worst.eurPerPoint, 18);
  assert.equal(worst.url, 'https://github.com/owner/repo/issues/2');
  assert.equal(worst.cost.eur, 18);
  assert.equal(worst.outcome, 'accepted');
});

test('a period ranks only the issues accepted in it', () => {
  const since = '2026-12-15T00:00:00Z';
  const result = review(
    [
      ledgerOf('nora', 'gameplay-programmer', {
        since,
        work: [
          { number: 1, size: 'S', million: 1, closedAt: '2026-12-10T08:00:00Z' }, // accepted before the period, worked on in it
          { number: 2, size: 'S', million: 2, closedAt: '2026-12-20T08:00:00Z' },
        ],
      }),
    ],
    { since },
  );
  assert.equal(result.since, since);
  // usage of the fixtures is dated 2026-12-20, inside the period
  assert.deepEqual(result.worstIssues.map(entry => entry.number), [2]);
});

test('the sizes the producer set are listed for every employee, sized issues only', () => {
  const result = review([
    ledgerOf('nora', 'gameplay-programmer', { work: [{ number: 12, size: 'L' }, { number: 3, size: 'S' }, { number: 4, size: null }] }),
    ledgerOf('quinn', 'qa', { ranked: false, work: [{ number: 7, size: 'M' }] }),
  ]);
  assert.deepEqual(result.sizes, [
    { number: 3, size: 'S', employee: 'nora' },
    { number: 7, size: 'M', employee: 'quinn' },
    { number: 12, size: 'L', employee: 'nora' },
  ]);
});

test('the review carries the period and the price list date, and no recommendation', () => {
  const result = review([], { since: '2026-12-01' });
  assert.equal(result.since, '2026-12-01');
  assert.equal(result.priceListChecked, '2026-12-27');
  assert.deepEqual(result.ranked, {});
  assert.deepEqual(result.unranked, []);
  assert.deepEqual(result.worstIssues, []);
  assert.deepEqual(result.sizes, []);
  assert.deepEqual(result.memoryOverLimit, []);
  assert.deepEqual(result.notes, [ESTIMATE]);
  assert.equal(review([]).since, null);
  assert.deepEqual(Object.keys(result).sort(), ['memoryOverLimit', 'notes', 'priceListChecked', 'ranked', 'since', 'sizes', 'unranked', 'worstIssues']);
});
