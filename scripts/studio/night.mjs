import { randomUUID } from 'node:crypto';
import { access, mkdir, readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';

import { listDir, text } from './fs.mjs';

/**
 * The night shift: local generation jobs the artist queued by day, run one by one through ComfyUI while the GPU is free.
 * A job is a folder `<worktree>/jobs/night/<id>/` holding `request.json` and the ComfyUI API-format `workflow.json`.
 * Running it leaves `job.json` (a local receipt the ledger reads) and the outputs in `assets/`.
 * This module only talks to a ComfyUI on this machine and never to a paid provider.
 */

export const DEFAULT_WINDOW = { start: '02:00', end: '07:00' };
export const DEFAULT_COMFY_URL = 'http://127.0.0.1:8188';

const POLL_MS = 5000;
const TIMEOUT_MS = 2 * 60 * 60 * 1000;
const HOUR_MS = 60 * 60 * 1000;
const QUEUE = path.join('jobs', 'night');
const REQUEST = 'request.json';
const RECEIPT = 'job.json';
const ASSETS = 'assets';
/** What a Windows file system treats as a device whatever its extension. */
const DEVICE_NAME = /^(con|prn|aux|nul|com\d|lpt\d)(\..*)?$/i;

const exists = file => access(file).then(() => true, () => false);
const isRecord = value => typeof value === 'object' && value !== null && !Array.isArray(value);

/** ComfyUI did not answer: nothing was sent, or it went away. A job it never took stays queued. */
export class ComfyUnreachableError extends Error {
  constructor(url, cause) {
    super(`ComfyUI is not running at ${url}`, { cause });
    this.name = 'ComfyUnreachableError';
    this.url = url;
  }
}

// --- The window ---

/** Minutes after midnight for `HH:MM` (24-hour). */
function minutesOf(time) {
  const match = /^([01]\d|2[0-3]):([0-5]\d)$/.exec(time);
  if (match === null) throw new Error(`A time of day must be HH:MM (24-hour), got: ${time}`);
  return Number(match[1]) * 60 + Number(match[2]);
}

/** The window as minutes after midnight; a start after the end is a window that wraps past midnight. */
function resolveWindow({ start = DEFAULT_WINDOW.start, end = DEFAULT_WINDOW.end } = {}) {
  const from = minutesOf(start);
  const to = minutesOf(end);
  if (from === to) throw new Error(`The window starts and ends at the same time (${start}); that is no window.`);
  return { from, to };
}

/** `{ start, end }` from `HH:MM-HH:MM`. */
export function parseWindow(value) {
  const parts = value.split('-');
  if (parts.length !== 2) throw new Error(`The window must be HH:MM-HH:MM, got: ${value}`);
  const [start, end] = parts;
  resolveWindow({ start, end });
  return { start, end };
}

/** Whether `date`, in local time, is inside the window: its start is included, its end is not. */
export function inWindow(date, window = {}) {
  const { from, to } = resolveWindow(window);
  const now = date.getHours() * 60 + date.getMinutes();
  return from < to ? now >= from && now < to : now >= from || now < to;
}

/** The first moment after `date`, in local time, when the window opens. */
export function nextWindowStart(date, window = {}) {
  const { from } = resolveWindow(window);
  const opens = day => new Date(date.getFullYear(), date.getMonth(), date.getDate() + day, Math.floor(from / 60), from % 60);
  const today = opens(0);
  return today > date ? today : opens(1);
}

// --- The queue ---

/** When the job in `folder` was queued; `null` when it has no `request.json` yet, `Infinity` when its queue time is unreadable. */
async function queuedAt(folder) {
  let content;
  try {
    content = await readFile(path.join(folder, REQUEST), 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT' || error.code === 'ENOTDIR') return null;
    throw error;
  }
  let time;
  try {
    time = Date.parse(text(JSON.parse(content)?.queued_at) ?? '');
  } catch {
    time = Number.NaN;
  }
  return Number.isNaN(time) ? Infinity : time; // runJob fails such a job, where the morning review can see it
}

/**
 * The folder of the oldest job that has no `job.json` yet, across the worktrees' `jobs/night/` folders; `null` when none.
 * A folder without `request.json` is a job still being prepared and is left alone.
 */
export async function nextJob(worktrees) {
  let oldest = null;
  for (const worktree of worktrees) {
    const queueDir = path.join(worktree, QUEUE);
    for (const entry of await listDir(queueDir)) {
      if (!entry.isDirectory()) continue;
      const folder = path.join(queueDir, entry.name);
      if (await exists(path.join(folder, RECEIPT))) continue;
      const time = await queuedAt(folder);
      if (time === null) continue;
      if (oldest === null || time < oldest.time || (time === oldest.time && folder < oldest.folder)) oldest = { time, folder };
    }
  }
  return oldest?.folder ?? null;
}

// --- Talking to ComfyUI ---

/** The ComfyUI address without a trailing slash; anything that is not a loopback address is refused. */
function loopbackBase(url) {
  let parsed = null;
  try {
    parsed = new URL(url);
  } catch {
    // reported below with the rest
  }
  const local = parsed !== null
    && (parsed.protocol === 'http:' || parsed.protocol === 'https:')
    && (parsed.hostname === 'localhost' || parsed.hostname === '[::1]' || /^127(\.\d{1,3}){3}$/.test(parsed.hostname));
  if (!local) throw new Error(`Refusing the ComfyUI address ${url}: the night shift only talks to a loopback address (localhost, 127.x.x.x, [::1]).`);
  return `${parsed.origin}${parsed.pathname.replace(/\/+$/, '')}`;
}

/** A request to ComfyUI that never follows a redirect off the local server; a failure to connect is a ComfyUnreachableError. */
function connection(base, doFetch) {
  return async (route, init = {}) => {
    try {
      return await doFetch(`${base}${route}`, { redirect: 'error', ...init });
    } catch (cause) {
      throw new ComfyUnreachableError(base, cause);
    }
  };
}

/** What a refused request said, in one line. */
async function refusalOf(response, what) {
  let detail = '';
  try {
    const raw = await response.text();
    try {
      const body = JSON.parse(raw);
      detail = text(body?.error?.message) ?? text(body?.error) ?? raw;
    } catch {
      detail = raw;
    }
  } catch {
    // the status alone has to do
  }
  detail = detail.trim().replace(/\s+/g, ' ').slice(0, 300);
  return `${what} (HTTP ${response.status})${detail === '' ? '' : `: ${detail}`}`;
}

/** The reason ComfyUI gave for a failed run, from its `execution_error` message. */
function executionError(status) {
  for (const message of Array.isArray(status.messages) ? status.messages : []) {
    if (Array.isArray(message) && message[0] === 'execution_error' && isRecord(message[1])) {
      const reason = text(message[1].exception_message)?.trim();
      if (reason) return `ComfyUI could not run the workflow: ${text(message[1].node_type) ? `${message[1].node_type}: ` : ''}${reason}`;
    }
  }
  return 'ComfyUI reported an error and gave no reason';
}

/** The prompt ID ComfyUI gave the workflow. */
async function submit(call, workflow, clientId) {
  const response = await call('/prompt', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ prompt: workflow, client_id: clientId }),
  });
  if (!response.ok) throw new Error(await refusalOf(response, 'ComfyUI refused the workflow'));
  const promptId = text((await response.json())?.prompt_id);
  if (!promptId) throw new Error('ComfyUI took the workflow but gave no prompt ID');
  return promptId;
}

/** The finished history entry of the prompt: `/history` stays empty until the run is over. */
async function waitForEntry(call, promptId, { pollMs, timeoutMs, sleep, now }) {
  const deadline = now() + timeoutMs;
  for (;;) {
    const response = await call(`/history/${encodeURIComponent(promptId)}`);
    if (!response.ok) throw new Error(await refusalOf(response, 'ComfyUI could not report on the job'));
    const entry = (await response.json())?.[promptId];
    if (isRecord(entry)) {
      if (entry.status?.status_str === 'error') throw new Error(executionError(entry.status));
      return entry;
    }
    if (now() >= deadline) {
      const limit = timeoutMs % HOUR_MS === 0 ? `${timeoutMs / HOUR_MS} h` : `${Math.round(timeoutMs / 60000)} min`;
      throw new Error(`The job timed out after ${limit} and was given up`);
    }
    await sleep(pollMs);
  }
}

// --- Outputs ---

/** Every file the workflow saved: the entries of any output list that name a file, previews (type `temp`) left out. */
function savedFiles(outputs) {
  const files = [];
  for (const node of Object.values(isRecord(outputs) ? outputs : {})) {
    if (!isRecord(node)) continue;
    for (const list of Object.values(node)) {
      if (!Array.isArray(list)) continue;
      for (const item of list) {
        if (!isRecord(item) || typeof item.filename !== 'string' || item.filename === '') continue;
        if ((item.type ?? 'output') !== 'output') continue;
        files.push({ filename: item.filename, subfolder: text(item.subfolder) ?? '' });
      }
    }
  }
  return files;
}

/** A file name safe to write into `assets/`: the last path segment only, without characters or names the file system treats specially, and not one already used. */
function safeName(filename, taken) {
  let name = filename.split(/[\\/]/).pop().replace(/[<>:"|?*\u0000-\u001f]/g, '_').replace(/[. ]+$/, '');
  if (name === '') name = 'output';
  if (DEVICE_NAME.test(name)) name = `_${name}`;
  let candidate = name;
  for (let copy = 2; taken.has(candidate.toLowerCase()); copy += 1) candidate = `${copy}-${name}`;
  taken.add(candidate.toLowerCase());
  return candidate;
}

/** Download each saved file into `<folder>/assets/`, adding it to `outputs` once it is written. */
async function downloadAll(call, folder, files, outputs) {
  const taken = new Set();
  for (const { filename, subfolder } of files) {
    const response = await call(`/view?${new URLSearchParams({ filename, subfolder, type: 'output' })}`);
    if (!response.ok) throw new Error(`ComfyUI could not serve ${filename} (HTTP ${response.status})`);
    const bytes = Buffer.from(await response.arrayBuffer());
    const name = safeName(filename, taken);
    await mkdir(path.join(folder, ASSETS), { recursive: true });
    await writeFile(path.join(folder, ASSETS, name), bytes);
    outputs.push(`${ASSETS}/${name}`);
  }
}

// --- The job ---

async function readJson(file, label) {
  let content;
  try {
    content = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') throw new Error(`${label} is missing`);
    throw error;
  }
  try {
    return JSON.parse(content);
  } catch {
    throw new Error(`${label} is not valid JSON`);
  }
}

/** The workflow the request names, which must be a file of the job folder in ComfyUI's API format. */
async function readWorkflow(folder, request) {
  const name = text(request.workflow);
  if (!name || /[\\/]/.test(name) || !name.endsWith('.json')) throw new Error(`request.json must name its workflow as a .json file in the job folder, got: ${JSON.stringify(request.workflow)}`);
  const workflow = await readJson(path.join(folder, name), name);
  if (!isRecord(workflow) || Array.isArray(workflow.nodes)) throw new Error(`${name} is not in ComfyUI's API format: export it with "Save (API Format)"`);
  return workflow;
}

/**
 * Run the job in `folder` through ComfyUI and write its `job.json`: submit the workflow, poll until the run is over
 * (or `timeoutMs`, 2 h), download the saved outputs into `assets/`. A job that fails is recorded as `failed` and is
 * never run again, whatever the reason; only a ComfyUI that is not running at all leaves the job queued, by throwing
 * a `ComfyUnreachableError`. A folder that already has a `job.json` is refused.
 * `comfy`: `url` (a loopback address), `fetch`, `pollMs`, `timeoutMs`, `sleep(ms)`, `now()` and `clientId`; the last
 * four exist for tests.
 */
export async function runJob(folder, comfy = {}) {
  const {
    url = DEFAULT_COMFY_URL,
    fetch: doFetch = globalThis.fetch,
    pollMs = POLL_MS,
    timeoutMs = TIMEOUT_MS,
    sleep = ms => new Promise(resolve => setTimeout(resolve, ms)),
    now = Date.now,
    clientId = randomUUID(),
  } = comfy;
  const base = loopbackBase(url);
  const receiptFile = path.join(folder, RECEIPT);
  if (await exists(receiptFile)) throw new Error(`${folder} already has a job.json; a job is never run twice.`);

  const job = {
    provider: 'local',
    endpoint_id: 'comfyui/unknown',
    request_id: null,
    created_at: new Date(now()).toISOString(),
    cwd: null,
    git_branch: null,
    status: 'failed',
    outputs: [],
  };
  try {
    const request = await readJson(path.join(folder, REQUEST), REQUEST);
    if (!isRecord(request)) throw new Error(`${REQUEST} must be a JSON object`);
    // the receipt belongs to the worktree and branch the job was queued from, not to wherever the night shift runs
    job.cwd = text(request.cwd);
    job.git_branch = text(request.git_branch) || null;
    const model = text(request.model);
    if (model) job.endpoint_id = `comfyui/${model}`;
    if (request.tool !== 'comfyui') throw new Error(`The night shift runs only ComfyUI jobs, got tool: ${JSON.stringify(request.tool)}`);
    if (!model) throw new Error(`${REQUEST} must name the model the workflow uses`);
    const workflow = await readWorkflow(folder, request);

    const call = connection(base, doFetch);
    job.request_id = await submit(call, workflow, clientId);
    const entry = await waitForEntry(call, job.request_id, { pollMs, timeoutMs, sleep, now });
    const files = savedFiles(entry.outputs);
    if (files.length === 0) throw new Error('ComfyUI finished with no saved output (only Save nodes count; previews are skipped)');
    await downloadAll(call, folder, files, job.outputs);
    job.status = 'downloaded';
  } catch (error) {
    if (error instanceof ComfyUnreachableError && job.request_id === null) throw error; // it never took the job: try again later
    job.status = 'failed';
    job.error = error instanceof ComfyUnreachableError ? `ComfyUI stopped answering at ${base}` : (error?.message ?? String(error));
  }
  await writeFile(receiptFile, `${JSON.stringify(job, null, 2)}\n`, { flag: 'wx' });
  return job;
}
