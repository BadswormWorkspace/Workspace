import { readdir, readFile } from 'node:fs/promises';
import { homedir } from 'node:os';
import path from 'node:path';

import { samePath } from './paths.mjs';

const count = value => (Number.isFinite(value) && value > 0 ? Math.trunc(value) : 0);
const text = value => (typeof value === 'string' ? value : null);

/** Whether `child` is `parent` or lies below it, comparing paths the way the platform's file system does. */
export function isInside(child, parent, platform = process.platform) {
  if (samePath(child, parent, platform)) return true;
  const flavour = platform === 'win32' ? path.win32 : path.posix;
  const relative = flavour.relative(parent, child);
  // `..cache` is a folder name; only `..` as a whole segment leaves the parent. A different drive comes back absolute.
  return relative !== '' && relative !== '..' && !relative.startsWith(`..${flavour.sep}`) && !flavour.isAbsolute(relative);
}

/** The cumulative counters of a `token_count` event, or `null` when the event carries none (`info: null`). */
function totalsOf(record) {
  if (record?.type !== 'event_msg' || record.payload?.type !== 'token_count') return null;
  const total = record.payload.info?.total_token_usage;
  if (typeof total !== 'object' || total === null) return null;
  return {
    input: count(total.input_tokens),
    cached: count(total.cached_input_tokens),
    cacheWrite: count(total.cache_write_input_tokens),
    output: count(total.output_tokens),
    total: count(total.total_tokens),
  };
}

/** What `totals` added to `previous`; a total that went down means the counters restarted, so all of `totals` is new. */
function delta(totals, previous) {
  if (previous === null || totals.total < previous.total) return totals;
  return {
    input: count(totals.input - previous.input),
    cached: count(totals.cached - previous.cached),
    cacheWrite: count(totals.cacheWrite - previous.cacheWrite),
    output: count(totals.output - previous.output),
  };
}

/**
 * Token usage of one Codex rollout, if its session was started in `worktree` or inside it
 * (a `cd` moves the session, not the employee it belongs to).
 * A `token_count` event holds the totals of the session so far, so each usage is the change since the previous event.
 * Codex counts cached input inside `input_tokens` and reasoning inside `output_tokens`; both are taken out or left in accordingly.
 * The branch is the one the session started on: employees use one session per issue.
 */
export function codexUsage(records, worktree) {
  const meta = records.find(record => record?.type === 'session_meta');
  const cwd = text(meta?.payload?.cwd);
  if (cwd === null || !isInside(cwd, worktree)) return [];
  const branch = text(meta.payload.git?.branch);

  const usages = [];
  let model = null;
  let previous = null;
  for (const record of records) {
    if (record?.type === 'turn_context') {
      model = text(record.payload?.model) ?? model;
      continue;
    }
    const totals = totalsOf(record);
    if (totals === null) continue;
    const added = delta(totals, previous);
    previous = totals;
    const tokens = {
      input: count(added.input - added.cached),
      cacheRead: added.cached,
      cacheWrite5m: added.cacheWrite,
      cacheWrite1h: 0,
      output: added.output,
    };
    if (Object.values(tokens).every(value => value === 0)) continue;
    usages.push({ at: text(record.timestamp) ?? '', model, branch, tokens });
  }
  return usages;
}

async function listDir(dir) {
  try {
    return await readdir(dir, { withFileTypes: true });
  } catch (error) {
    if (error.code === 'ENOENT' || error.code === 'ENOTDIR') return [];
    throw error;
  }
}

const isRollout = entry => entry.isFile() && entry.name.startsWith('rollout-') && entry.name.endsWith('.jsonl');

/** Every rollout under `dir`; Codex files them by date, `YYYY/MM/DD`. */
async function rolloutFiles(dir) {
  const files = [];
  for (const entry of await listDir(dir)) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) files.push(...await rolloutFiles(full));
    else if (isRollout(entry)) files.push(full);
  }
  return files.sort();
}

/** The records of one rollout that can matter to the ledger; the rest is most of the file. */
async function readRolloutRecords(file) {
  let content;
  try {
    content = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') return []; // Codex or a clean-up removed it after the folder was listed
    throw error;
  }
  const records = [];
  for (const line of content.split('\n')) {
    let record;
    try {
      record = JSON.parse(line);
    } catch {
      continue; // blank, or a line the CLI was still writing
    }
    if (record?.type === 'session_meta' || record?.type === 'turn_context' || totalsOf(record) !== null) records.push(record);
  }
  return records;
}

/**
 * Read the token usage of every Codex session started in `worktree` or inside it.
 * Each rollout is counted on its own: its totals start from zero, and a rollout belongs to one worktree.
 */
export async function readCodexUsage({ home = process.env.CODEX_HOME || path.join(homedir(), '.codex'), worktree }) {
  const usages = [];
  for (const file of await rolloutFiles(path.join(home, 'sessions'))) {
    usages.push(...codexUsage(await readRolloutRecords(file), worktree));
  }
  return usages;
}
