import assert from 'node:assert/strict';
import { writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

import { loadPrices, priceJob, priceUsage } from '../prices.mjs';
import { withTempDir } from './helpers.mjs';

const shipped = resolve(dirname(fileURLToPath(import.meta.url)), '../../../studio/prices.json');

const RATES = { input: 4, cacheRead: 0.5, cacheWrite5m: 5, cacheWrite1h: 8, output: 20 };
const LONG_RATES = { input: 8, cacheRead: 1, cacheWrite5m: 10, cacheWrite1h: 16, output: 40 };
const MILLION = 1_000_000;

/** A small price list; `usdToEur` 0.5 and whole-million token counts keep the sums exact in binary. */
const prices = (overrides = {}) => ({
  checked: '2026-12-27',
  usdToEur: 0.5,
  models: { 'model-a': RATES },
  generation: {},
  ...overrides,
});

/** A usage of `model-a` with no tokens except those given. */
const usage = (tokens = {}, model = 'model-a') => ({
  at: '2026-12-20T09:00:00.000Z',
  model,
  branch: '7-door-script',
  tokens: { input: 0, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0, output: 0, ...tokens },
});

const job = (provider, endpoint) => ({ provider, endpoint, at: '2026-12-20T09:00:00.000Z', branch: '7-door-script', path: '/studio/nora/job.json' });

/** A price list with a long-context tier above 3 million prompt tokens. */
const withLongTier = () => prices({ models: { 'model-a': { ...RATES, longContext: { aboveTokens: 3 * MILLION, ...LONG_RATES } } } });

/** Money that went through a division by a million: equal to within floating-point noise. */
function assertEur(actual, expected) {
  assert.ok(actual !== null && Math.abs(actual - expected) < 1e-9, `expected ${expected} EUR, got ${actual}`);
}

test('prices a usage per token class', () => {
  const tokens = { input: MILLION, cacheRead: 2 * MILLION, cacheWrite5m: 500_000, cacheWrite1h: 250_000, output: 100_000 };
  // USD: 4 + 2 × 0.5 + 0.5 × 5 + 0.25 × 8 + 0.1 × 20 = 11.5, times 0.5 EUR per USD.
  assert.equal(priceUsage(usage(tokens), prices()), 5.75);
});

test('a usage with no tokens costs nothing', () => {
  assert.equal(priceUsage(usage(), prices()), 0);
});

test('an unknown model is unpriced, not free', () => {
  assert.equal(priceUsage(usage({ input: MILLION }, 'model-b'), prices()), null);
});

test('a null model is unpriced', () => {
  assert.equal(priceUsage(usage({ input: MILLION }, null), prices()), null);
});

test('a model named like an object member is unpriced', () => {
  for (const model of ['constructor', 'toString', '__proto__']) {
    assert.equal(priceUsage(usage({ input: MILLION }, model), prices()), null, model);
  }
});

test('a usage above the long-context threshold uses the long rates', () => {
  // 3 million prompt tokens across the four classes plus one more input token; the output is billed at the long rate too.
  const tokens = { input: MILLION + 1, cacheRead: MILLION, cacheWrite5m: 500_000, cacheWrite1h: 500_000, output: 100_000 };
  // USD: 1.000001 × 8 + 1 × 1 + 0.5 × 10 + 0.5 × 16 + 0.1 × 40 = 26.000008, times 0.5.
  assertEur(priceUsage(usage(tokens), withLongTier()), 13.000004);
});

test('a usage exactly at the long-context threshold uses the normal rates', () => {
  const tokens = { input: MILLION, cacheRead: MILLION, cacheWrite5m: 500_000, cacheWrite1h: 500_000, output: 100_000 };
  // USD: 4 + 0.5 + 2.5 + 4 + 2 = 13, times 0.5.
  assert.equal(priceUsage(usage(tokens), withLongTier()), 6.5);
});

test('output tokens do not count towards the long-context threshold', () => {
  const tokens = { input: MILLION, output: 5 * MILLION };
  // USD: 4 + 5 × 20 = 104, times 0.5.
  assert.equal(priceUsage(usage(tokens), withLongTier()), 52);
});

test('a model without a long-context tier keeps its rates however long the prompt', () => {
  assert.equal(priceUsage(usage({ input: 10 * MILLION }), prices()), 20);
});

test('prices a generation job from its endpoint', () => {
  const list = prices({ generation: { 'fal.ai/fal-ai/flux/dev': { perJob: 0.5 }, 'fal.ai/*': { perJob: 1 } } });
  assert.equal(priceJob(job('fal.ai', 'fal-ai/flux/dev'), list), 0.25);
});

test('a job on an endpoint without its own price falls back to the provider wildcard', () => {
  const list = prices({ generation: { 'fal.ai/fal-ai/flux/dev': { perJob: 0.5 }, 'fal.ai/*': { perJob: 1 } } });
  assert.equal(priceJob(job('fal.ai', 'fal-ai/other'), list), 0.5);
});

test('an unknown endpoint is unpriced', () => {
  const list = prices({ generation: { 'fal.ai/fal-ai/flux/dev': { perJob: 0.5 }, 'local/*': { perJob: 0 } } });
  assert.equal(priceJob(job('fal.ai', 'fal-ai/other'), list), null);
  assert.equal(priceJob(job('higgsfield', 'text2image'), list), null);
});

test('a local job matches local/* and costs 0', () => {
  const list = prices({ generation: { 'local/*': { perJob: 0 } } });
  assert.equal(priceJob(job('local', 'comfyui/sdxl'), list), 0);
});

/** Run `fn` with the path of a price list file holding `content`. */
function withPriceFile(content, fn) {
  return withTempDir(async dir => {
    const file = join(dir, 'prices.json');
    await writeFile(file, typeof content === 'string' ? content : JSON.stringify(content));
    return fn(file);
  });
}

test('loadPrices reads a price list', async () => {
  const list = prices({ generation: { 'local/*': { perJob: 0 } } });
  await withPriceFile(list, async file => assert.deepEqual(await loadPrices(file), list));
});

test('loadPrices reads the shipped price list, long-context tier included', async () => {
  const loaded = await loadPrices(shipped);
  assert.ok(loaded.models['claude-haiku-5-5'].longContext, 'Haiku 5.5 is priced by prompt length');
  assert.equal(priceJob(job('local', 'comfyui/sdxl'), loaded), 0);
});

test('loadPrices throws when checked is missing', async () => {
  const { checked, ...rest } = prices();
  await withPriceFile(rest, file => assert.rejects(loadPrices(file), /checked/));
});

test('loadPrices throws when usdToEur is missing or not positive', async () => {
  const { usdToEur, ...rest } = prices();
  await withPriceFile(rest, file => assert.rejects(loadPrices(file), /usdToEur/));
  for (const bad of [0, -1, '0.9', null]) {
    await withPriceFile(prices({ usdToEur: bad }), file => assert.rejects(loadPrices(file), /usdToEur/, String(bad)));
  }
});

test('loadPrices throws on a price file that is not JSON', async () => {
  await withPriceFile('{ "checked": ', file => assert.rejects(loadPrices(file), /prices\.json/));
});

test('loadPrices throws on a model rate that is missing or not a non-negative number', async () => {
  const { output, ...incomplete } = RATES;
  await withPriceFile(prices({ models: { 'model-a': incomplete } }), file => assert.rejects(loadPrices(file), /model-a.*output/));
  for (const bad of [-1, '4', null]) {
    await withPriceFile(prices({ models: { 'model-a': { ...RATES, input: bad } } }), file => assert.rejects(loadPrices(file), /model-a.*input/, String(bad)));
  }
});

test('loadPrices throws on a malformed long-context tier', async () => {
  const tier = { aboveTokens: 100_000, ...LONG_RATES };
  const { cacheRead, ...noCacheRead } = tier;
  const cases = [
    [{ ...tier, aboveTokens: 0 }, /aboveTokens/],
    [{ ...tier, aboveTokens: '100000' }, /aboveTokens/],
    [{ ...tier, output: -1 }, /longContext.*output/],
    [noCacheRead, /longContext.*cacheRead/],
    ['yes', /longContext/],
  ];
  for (const [longContext, message] of cases) {
    await withPriceFile(prices({ models: { 'model-a': { ...RATES, longContext } } }), file => assert.rejects(loadPrices(file), message));
  }
});

test('loadPrices throws on a generation price that is not a non-negative number', async () => {
  for (const perJob of [-1, '1', undefined]) {
    await withPriceFile(prices({ generation: { 'fal.ai/*': { perJob } } }), file => assert.rejects(loadPrices(file), /fal\.ai\/\*.*perJob/, String(perJob)));
  }
});
