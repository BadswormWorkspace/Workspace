import { readFile } from 'node:fs/promises';

/** The token classes a model is priced for, in USD per million tokens. */
const RATE_KEYS = ['input', 'cacheRead', 'cacheWrite5m', 'cacheWrite1h', 'output'];
/** The classes that make up a prompt. Output is billed but is not part of the prompt's length. */
const PROMPT_KEYS = ['input', 'cacheRead', 'cacheWrite5m', 'cacheWrite1h'];
const PER_MILLION = 1e6;

const isRecord = value => typeof value === 'object' && value !== null && !Array.isArray(value);
const isAmount = value => Number.isFinite(value) && value >= 0;
const isPositive = value => Number.isFinite(value) && value > 0;

/** `table[key]` when `table` has it as its own entry; a model or endpoint named like `constructor` is not one. */
const own = (table, key) => (typeof key === 'string' && Object.hasOwn(table, key) ? table[key] : undefined);

/** `value` as a table of entries; a section the file leaves out is empty. */
function section(value, name, fail) {
  if (value === undefined) return {};
  if (!isRecord(value)) fail(`"${name}" must be an object`);
  return value;
}

function checkRates(rates, label, fail) {
  for (const key of RATE_KEYS) {
    if (!isAmount(rates[key])) fail(`${label}.${key} must be USD per million tokens, a number of 0 or more`);
  }
}

function checkModel(entry, model, fail) {
  const label = `models["${model}"]`;
  if (!isRecord(entry)) fail(`${label} must be an object`);
  checkRates(entry, label, fail);
  const { longContext } = entry;
  if (longContext === undefined) return;
  const tier = `${label}.longContext`;
  if (!isRecord(longContext)) fail(`${tier} must be an object`);
  if (!isPositive(longContext.aboveTokens)) fail(`${tier}.aboveTokens must be a positive number of prompt tokens`);
  checkRates(longContext, tier, fail);
}

/** The price list in `prices`, with the sections it leaves out empty; throws on anything a cost could not be computed from. */
function validated(prices, file) {
  const fail = message => {
    throw new Error(`${file}: ${message}`);
  };
  if (!isRecord(prices)) fail('expected a JSON object');
  if (typeof prices.checked !== 'string' || prices.checked === '') fail('"checked" must be the date the prices were checked');
  if (!isPositive(prices.usdToEur)) fail('"usdToEur" must be a positive number');
  const models = section(prices.models, 'models', fail);
  const generation = section(prices.generation, 'generation', fail);
  for (const [model, entry] of Object.entries(models)) checkModel(entry, model, fail);
  for (const [key, entry] of Object.entries(generation)) {
    if (!isRecord(entry) || !isAmount(entry.perJob)) fail(`generation["${key}"].perJob must be USD per job, a number of 0 or more`);
  }
  return { ...prices, models, generation };
}

/**
 * The price list in `file`: `checked` (the date the prices were verified), `usdToEur`,
 * `models` (USD per million tokens per token class, with an optional `longContext` tier) and
 * `generation` (USD per job, keyed `<provider>/<endpoint>` or `<provider>/*`).
 * Throws when the file is missing, is not JSON, or has no `checked` or no positive `usdToEur`.
 */
export async function loadPrices(file) {
  const content = await readFile(file, 'utf8');
  let prices;
  try {
    prices = JSON.parse(content);
  } catch (error) {
    throw new Error(`${file}: not valid JSON (${error.message})`);
  }
  return validated(prices, file);
}

/**
 * The estimated cost of one usage in EUR: each token class at its USD rate per million tokens, times `usdToEur`.
 * A usage whose prompt (everything but output) is longer than the model's `longContext.aboveTokens`
 * is priced at the long-context rates throughout, the way a provider bills one long request.
 * `null` when the model is unknown or absent: such a usage is unpriced, never free.
 */
export function priceUsage(usage, prices) {
  const entry = own(prices.models, usage.model);
  if (entry === undefined) return null;
  const { tokens } = usage;
  const promptTokens = PROMPT_KEYS.reduce((sum, key) => sum + tokens[key], 0);
  const rates = entry.longContext !== undefined && promptTokens > entry.longContext.aboveTokens ? entry.longContext : entry;
  const usd = RATE_KEYS.reduce((sum, key) => sum + (tokens[key] * rates[key]) / PER_MILLION, 0);
  return usd * prices.usdToEur;
}

/**
 * The estimated cost of one generation job in EUR: the price of its own endpoint, else the provider's `<provider>/*`.
 * `null` when neither is listed: such a job is unpriced, never free.
 */
export function priceJob(job, prices) {
  const entry = own(prices.generation, `${job.provider}/${job.endpoint}`) ?? own(prices.generation, `${job.provider}/*`);
  return entry === undefined ? null : entry.perJob * prices.usdToEur;
}
