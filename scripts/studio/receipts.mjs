import { readFile } from 'node:fs/promises';
import path from 'node:path';

import { listDir, text } from './fs.mjs';

/** The file every generation job leaves beside its output: fal.ai, Higgsfield and local tools alike. */
const RECEIPT = 'job.json';
/** A receipt written before the provider answered: nothing was sent yet, or the helper stopped before it knew. */
const PENDING = 'submission_pending';
/** The provider's answer was lost: the job may have been charged, and its request ID was never saved. */
const UNKNOWN = 'submission_unknown';
/** A local tool needs no request ID: it costs no money, only machine time. */
const LOCAL = 'local';

/** Folders that hold other people's files, not this worktree's receipts. */
const skipped = name => name === '.git' || name === 'node_modules' || name.startsWith('.venv');

/** Every `job.json` below `dir`, collected into `found`. A symbolic link is not followed, so a loop cannot trap the walk. */
async function collectReceipts(dir, found) {
  for (const entry of await listDir(dir)) {
    if (entry.isDirectory()) {
      if (!skipped(entry.name)) await collectReceipts(path.join(dir, entry.name), found);
    } else if (entry.isFile() && entry.name === RECEIPT) {
      found.push(path.join(dir, entry.name));
    }
  }
  return found;
}

/** Every `job.json` below `worktree`, in path order, found the way the ledger finds them. */
export async function receiptFiles(worktree) {
  return (await collectReceipts(worktree, [])).sort();
}

/** The receipt in `file`; `null` when it is gone, still being written, or not valid JSON. */
async function readReceipt(file) {
  let content;
  try {
    content = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') return null; // removed after the folder was listed
    throw error;
  }
  try {
    return JSON.parse(content);
  } catch {
    return null; // blank, or a file the helper was still writing
  }
}

/** The job a receipt records, or `null` when it is no generation receipt or no job was charged for sure. */
function toJob(receipt, file) {
  if (typeof receipt !== 'object' || receipt === null) return null;
  const provider = text(receipt.provider);
  const endpoint = text(receipt.endpoint_id);
  if (!provider || !endpoint) return null; // some other tool's job.json
  if (receipt.status === PENDING) return null;
  // Without a request ID no job was charged for sure, unless the outcome is unknown: that one may have been.
  if (provider !== LOCAL && receipt.status !== UNKNOWN && !text(receipt.request_id)) return null;
  return {
    provider,
    endpoint,
    at: text(receipt.created_at) ?? '',
    branch: text(receipt.git_branch) || null,
    path: file,
  };
}

/**
 * The generation jobs recorded by the receipts under `worktree`, in path order.
 * A receipt is a `job.json` that names a provider and an endpoint; where it sits does not matter,
 * because everything an employee creates for an issue is written inside its own worktree.
 * `branch` is the branch the job was started on, `null` when the receipt has none.
 */
export async function readReceipts(worktree) {
  const jobs = [];
  for (const file of await receiptFiles(worktree)) {
    const job = toJob(await readReceipt(file), file);
    if (job !== null) jobs.push(job);
  }
  return jobs;
}
