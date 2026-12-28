import { createReadStream } from 'node:fs';
import { homedir } from 'node:os';
import path from 'node:path';
import { createInterface } from 'node:readline';

import { count, listDir, text } from './fs.mjs';
import { isInside } from './paths.mjs';

/**
 * Whether `record` opens a session started in `worktree` or inside it (a `cd` moves the session, not the employee).
 * The cwd must be absolute: a relative one would be resolved against this process's folder and could match by accident.
 */
function startedIn(record, worktree) {
  if (record?.type !== 'session_meta') return false;
  const cwd = text(record.payload?.cwd);
  return cwd !== null && path.isAbsolute(cwd) && isInside(cwd, worktree);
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
 * Token usage of one Codex rollout, if its session was started in `worktree` or inside it.
 * A rollout opens with its `session_meta`; a rollout that does not belongs to no one.
 * A `token_count` event holds the totals of the session so far, so each usage is the change since the previous event.
 * Codex counts cached input inside `input_tokens` and reasoning inside `output_tokens`; both are taken out or left in accordingly.
 * The branch is the one the session started on: employees use one session per issue.
 */
export function codexUsage(records, worktree) {
  if (!startedIn(records[0], worktree)) return [];
  const branch = text(records[0].payload.git?.branch);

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

/**
 * The records of one rollout that can matter to the ledger, or none when it was not started in `worktree`.
 * The file is streamed, never held whole: rollouts are large, and most of them belong to someone else,
 * which the first record already tells. The records kept are few and small.
 */
async function readRolloutRecords(file, worktree) {
  const stream = createReadStream(file, { encoding: 'utf8' });
  const lines = createInterface({ input: stream, crlfDelay: Infinity });
  const records = [];
  try {
    for await (const line of lines) {
      let record;
      try {
        record = JSON.parse(line);
      } catch {
        continue; // blank, or a line the CLI was still writing
      }
      if (records.length === 0) {
        if (!startedIn(record, worktree)) return [];
        records.push(record);
      } else if (record?.type === 'turn_context' || totalsOf(record) !== null) {
        records.push(record);
      }
    }
  } catch (error) {
    if (error.code === 'ENOENT') return []; // Codex or a clean-up removed it after the folder was listed
    throw error;
  } finally {
    lines.close();
    stream.destroy();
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
    usages.push(...codexUsage(await readRolloutRecords(file, worktree), worktree));
  }
  return usages;
}
