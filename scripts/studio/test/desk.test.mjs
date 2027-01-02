import assert from 'node:assert/strict';
import { execFile } from 'node:child_process';
import { readFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';
import test from 'node:test';

const run = promisify(execFile);
const repo = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');
const read = relative => readFile(join(repo, relative), 'utf8');

const ROLES = ['partner', 'producer', 'game-designer', 'gameplay-programmer', 'artist', 'audio-vfx', 'qa', 'playtester'];
const UNRANKED = new Set(['partner', 'producer', 'qa', 'playtester']);
const SECTIONS = ['Mission', 'Scope', 'Limits', 'Skills', 'Definition of done'];
const ROSTER_HEADER = '| name | role | cli | model | hired | worktree | predecessor |';

function frontMatter(text) {
  const match = /^---\r?\n([\s\S]*?)\r?\n---\r?\n/.exec(text);
  assert.ok(match, 'missing front matter');
  return Object.fromEntries(match[1].split(/\r?\n/).map(line => {
    const at = line.indexOf(':');
    assert.ok(at > 0, `front matter line without a key: ${line}`);
    return [line.slice(0, at).trim(), line.slice(at + 1).trim()];
  }));
}

test('every role template has front matter and the five sections', async () => {
  for (const role of ROLES) {
    const text = await read(`studio/roles/${role}.md`);
    const meta = frontMatter(text);
    assert.deepEqual(Object.keys(meta).sort(), ['ranked', 'role'], `${role}: unexpected front matter keys`);
    assert.equal(meta.role, role);
    assert.equal(meta.ranked, UNRANKED.has(role) ? 'false' : 'true', `${role}: wrong ranked flag`);
    const headings = text.split(/\r?\n/).filter(line => line.startsWith('## ')).map(line => line.slice(3).trim());
    for (const section of SECTIONS) assert.ok(headings.includes(section), `${role}: missing section ## ${section}`);
  }
});

test('roster starts with the exact header followed by the separator row', async () => {
  const lines = (await read('studio/roster.md')).split(/\r?\n/);
  const table = lines.filter(line => line.startsWith('|'));
  assert.equal(table[0], ROSTER_HEADER);
  assert.match(table[1], /^\|(?:\s*:?-+:?\s*\|){7}$/, 'the header must be followed by the separator row');
});

test('prices.json parses with checked date, usdToEur > 0 and the models used by the CLIs', async () => {
  const prices = JSON.parse(await read('studio/prices.json'));
  assert.match(prices.checked, /^\d{4}-\d{2}-\d{2}$/);
  assert.ok(Number.isFinite(Date.parse(prices.checked)), 'checked must be a real date');
  assert.ok(typeof prices.usdToEur === 'number' && prices.usdToEur > 0);
  for (const model of ['claude-opus-5-6', 'claude-sonnet-5-6', 'claude-opus-5-5', 'claude-sonnet-5-5', 'claude-haiku-5-5']) {
    assert.ok(prices.models[model], `missing price for ${model}`);
  }
  const rateKeys = ['cacheRead', 'cacheWrite1h', 'cacheWrite5m', 'input', 'output'];
  const checkRates = (label, rates) => {
    assert.deepEqual(Object.keys(rates).sort(), rateKeys, `${label}: wrong price keys`);
    for (const [kind, value] of Object.entries(rates)) {
      assert.ok(typeof value === 'number' && value > 0, `${label}.${kind} must be a positive USD per million tokens`);
    }
  };
  for (const [model, { longContext, ...rates }] of Object.entries(prices.models)) {
    checkRates(model, rates);
    if (longContext === undefined) continue;
    const { aboveTokens, ...longRates } = longContext;
    assert.ok(Number.isInteger(aboveTokens) && aboveTokens > 0, `${model}.longContext.aboveTokens must be a positive number of prompt tokens`);
    checkRates(`${model}.longContext`, longRates);
  }
  assert.deepEqual(prices.generation['local/*'], { perJob: 0 });
});

test('AGENTS.md has the studio start-up rule', async () => {
  const agents = await read('AGENTS.md');
  assert.match(agents, /You are <name>/);
  assert.match(agents, /studio\/README\.md/);
  assert.match(agents, /studio\/staff\/<name>\/memory\.md/);
  assert.match(agents, /^`studio\/`: agent staff, roles and the ledger\.$/m);
});

test('record.md is ignored', async () => {
  await run('git', ['check-ignore', '--quiet', 'studio/staff/nora/record.md'], { cwd: repo });
  await assert.rejects(
    run('git', ['check-ignore', '--quiet', 'studio/staff/nora/memory.md'], { cwd: repo }),
    error => error.code === 1,
    'only record.md may be ignored on a desk',
  );
});
