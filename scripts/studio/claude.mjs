import { readdir, readFile } from 'node:fs/promises';
import { homedir } from 'node:os';
import path from 'node:path';

import { claudeProjectDir } from './paths.mjs';

/** Claude Code's own placeholder messages; they cost nothing. */
const SYNTHETIC_MODEL = '<synthetic>';

const count = value => (Number.isFinite(value) && value > 0 ? Math.trunc(value) : 0);
const text = value => (typeof value === 'string' ? value : null);

function countable(record) {
  return record?.type === 'assistant'
    && typeof record.message?.usage === 'object'
    && record.message.usage !== null
    && record.message.model !== SYNTHETIC_MODEL;
}

function toUsage(record) {
  const { message } = record;
  const { usage } = message;
  const split = usage.cache_creation;
  const hasSplit = typeof split === 'object' && split !== null;
  return {
    at: text(record.timestamp) ?? '',
    model: text(message.model),
    branch: text(record.gitBranch),
    tokens: {
      input: count(usage.input_tokens),
      cacheRead: count(usage.cache_read_input_tokens),
      cacheWrite5m: count(hasSplit ? split.ephemeral_5m_input_tokens : usage.cache_creation_input_tokens),
      cacheWrite1h: hasSplit ? count(split.ephemeral_1h_input_tokens) : 0,
      output: count(usage.output_tokens),
    },
  };
}

/**
 * Token usage of the assistant messages in `records`, whatever each record's `cwd`.
 * Which employee a record belongs to is decided by the project folder it was read from,
 * not by the folder the session was in when the record was written (a `cd` moves that).
 * The CLI writes one record per content block and repeats the message id on each,
 * so a message is counted once, from the record with the largest output.
 */
export function claudeUsage(records) {
  const usages = [];
  const byMessage = new Map();
  for (const record of records) {
    if (!countable(record)) continue;
    const usage = toUsage(record);
    const id = text(record.message.id);
    const seen = id === null || id === '' ? undefined : byMessage.get(id);
    if (seen === undefined) {
      if (id) byMessage.set(id, usages.length);
      usages.push(usage);
    } else if (usage.tokens.output > usages[seen].tokens.output) {
      usages[seen] = usage;
    }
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

const isTranscript = entry => entry.isFile() && entry.name.endsWith('.jsonl');

/** Session transcripts and the transcripts of their subagents; `*.meta.json` siblings are not transcripts. */
async function transcriptFiles(projectDir) {
  const entries = await listDir(projectDir);
  const files = entries.filter(isTranscript).map(entry => path.join(projectDir, entry.name));
  for (const folder of entries.filter(entry => entry.isDirectory())) {
    const subagents = path.join(projectDir, folder.name, 'subagents');
    for (const entry of await listDir(subagents)) {
      if (isTranscript(entry)) files.push(path.join(subagents, entry.name));
    }
  }
  return files.sort();
}

/** The assistant records of one transcript; only those carry usage, and the rest is most of the file. */
async function readAssistantRecords(file) {
  let content;
  try {
    content = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') return []; // the CLI or a clean-up removed it after the folder was listed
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
    if (record?.type === 'assistant') records.push(record);
  }
  return records;
}

/**
 * Read the token usage of every Claude Code session started in `worktree`: all the records
 * of its project folder, whatever the `cwd` they carry.
 * Records are pooled before counting: a resumed session repeats the messages of its parent.
 */
export async function readClaudeUsage({ home = process.env.CLAUDE_CONFIG_DIR || path.join(homedir(), '.claude'), worktree }) {
  const records = [];
  for (const file of await transcriptFiles(claudeProjectDir(home, worktree))) {
    for (const record of await readAssistantRecords(file)) records.push(record);
  }
  return claudeUsage(records, worktree);
}
