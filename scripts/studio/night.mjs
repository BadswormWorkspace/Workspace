import { randomUUID } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';

import { exists, listDir, text } from './fs.mjs';

/**
 * The night shift: local generation jobs the artist queued by day, run one at a time through ComfyUI while the GPU is free.
 * A job is a folder `<worktree>/jobs/night/<id>/` holding `request.json` and the ComfyUI API-format `workflow.json`.
 * Each call does one short step and returns, so a session that wakes up every few minutes never waits on a job:
 * `submitJob` sends the workflow and leaves `prompt.json` (the job is now running); `checkJob` asks ComfyUI once and,
 * when the run is over, downloads the outputs into `assets/` and leaves `job.json`, a local receipt the ledger reads.
 * This module only talks to a ComfyUI on this machine and never to a paid provider.
 *
 * Text that ComfyUI or `request.json` supplies is untrusted: it is stored in `job.json` (control characters collapsed,
 * capped) and never put in an error message that a caller prints. A failed job carries one fixed category (`comfyui-error`,
 * `timeout`, `invalid-request` or `download-failed`); the reason itself stays in `job.json`.
 */

export const DEFAULT_WINDOW = { start: '02:00', end: '07:00' };
export const DEFAULT_COMFY_URL = 'http://127.0.0.1:8188';

/** How long a submitted job may run before it is cancelled. */
const TIMEOUT_MS = 2 * 60 * 60 * 1000;
/** How long ComfyUI may take to answer one request. */
const REQUEST_TIMEOUT_MS = 30_000;
/** How long the download of one output may take, body included. */
const DOWNLOAD_TIMEOUT_MS = 10 * 60 * 1000;
/** The most characters of a reason that `job.json` keeps. */
const REASON_LIMIT = 2000;
const QUEUE = path.join('jobs', 'night');
/** What a job folder may be called: 1 to 64 letters, digits, dots, underscores and hyphens. */
const JOB_ID = /^[A-Za-z0-9._-]{1,64}$/;
const REQUEST = 'request.json';
const MARKER = 'prompt.json';
const RECEIPT = 'job.json';
const ASSETS = 'assets';
/** What a prompt ID from ComfyUI looks like; `prompt.json` is only believed when it holds one. */
const PROMPT_ID = /^[A-Za-z0-9_-]{1,128}$/;
/** How far ahead of the clock a `submitted_at` may be before `prompt.json` is not believed: a date far in the future would keep a job from ever timing out. */
const FUTURE_SLACK_MS = 5 * 60 * 1000;
/** The workflow of a job: a plain file of the job folder. */
const WORKFLOW_FILE = /^[\w.-]{1,100}\.json$/;
/** The longest file name written into `assets/`. */
const MAX_NAME = 100;
/** The longest extension kept when a name is cut to `MAX_NAME`. */
const MAX_EXTENSION = 16;
/** What a Windows file system treats as a device whatever its extension. */
const DEVICE_NAME = /^(con|prn|aux|nul|com\d|lpt\d)(\..*)?$/i;

const isRecord = value => typeof value === 'object' && value !== null && !Array.isArray(value);
const JSON_HEADERS = { 'content-type': 'application/json' };

/** Text from outside on one line: control and invisible characters and line breaks become a space, and it is cut at the limit. */
const clean = value => String(value).replace(/[\p{Cc}\p{Cf}\p{Zl}\p{Zp}\s]+/gu, ' ').trim().slice(0, REASON_LIMIT);

/**
 * An error whose message the night shift wrote itself, from fixed words and the addresses and paths it was given:
 * it holds nothing that ComfyUI or a request said, so a caller may print it. Any other error may carry outside text.
 */
export class NightShiftError extends Error {}

/** ComfyUI did not answer: nothing was sent, or it went away. A job it never took stays queued; one it took stays running. */
export class ComfyUnreachableError extends NightShiftError {
  constructor(url, cause) {
    super(`ComfyUI is not running at ${url}`, { cause });
    this.name = 'ComfyUnreachableError';
    this.url = url;
  }
}

/** Whatever answers at the ComfyUI address sent the runner somewhere else; the night shift follows no redirect. */
export class ComfyRedirectError extends NightShiftError {
  constructor(url, cause) {
    super(`The server at ${url} answered with a redirect, which the night shift never follows`, { cause });
    this.name = 'ComfyRedirectError';
    this.url = url;
  }
}

/** ComfyUI answered with an HTTP error, or with something that is not JSON. Only the status number is kept. */
class ComfyAnswerError extends NightShiftError {}

/** A job that cannot go on: recorded in its `job.json` under `category`, never rerun. Its message is kept, not printed. */
class JobFailure extends Error {
  constructor(category, message, { cancelled = false } = {}) {
    super(message);
    this.category = category;
    this.cancelled = cancelled;
  }
}

// --- The window ---

/** Minutes after midnight for `HH:MM` (24-hour). */
function minutesOf(time) {
  const match = /^([01]\d|2[0-3]):([0-5]\d)$/.exec(time);
  if (match === null) throw new Error(`A time of day must be HH:MM (24-hour), got: ${clean(time)}`);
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
  if (parts.length !== 2) throw new Error(`The window must be HH:MM-HH:MM, got: ${clean(value)}`);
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

/**
 * Every folder under the worktrees' `jobs/night/` whose name is a job ID. Any other folder is not a job:
 * it is never submitted, checked or printed, so a name cannot carry text to whoever reads the output.
 */
async function* jobFolders(worktrees) {
  for (const worktree of worktrees) {
    const queueDir = path.join(worktree, QUEUE);
    for (const entry of await listDir(queueDir)) {
      if (entry.isDirectory() && JOB_ID.test(entry.name)) yield path.join(queueDir, entry.name);
    }
  }
}

/** The text of `file` in `folder`; `null` when it is not there. */
async function readOptional(folder, name) {
  try {
    return await readFile(path.join(folder, name), 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT' || error.code === 'ENOTDIR') return null;
    throw error;
  }
}

/** When the job in `folder` was queued; `null` when it has no `request.json` yet, `Infinity` when its queue time is unreadable. */
async function queuedAt(folder) {
  let content;
  try {
    content = await readOptional(folder, REQUEST);
  } catch {
    return Infinity; // a request.json that cannot be read at all is failed by submitJob, not left to stop the queue
  }
  if (content === null) return null;
  let time;
  try {
    time = Date.parse(text(JSON.parse(content)?.queued_at) ?? '');
  } catch {
    time = Number.NaN;
  }
  return Number.isNaN(time) ? Infinity : time; // submitJob fails such a job, where the morning review can see it
}

/** The oldest of `{ time, folder }` entries, ties broken by path; `null` for none. */
const oldest = entries => entries.reduce((best, entry) => (best === null || entry.time < best.time || (entry.time === best.time && entry.folder < best.folder) ? entry : best), null);

/**
 * The folder of the oldest job that was never submitted, across the worktrees' `jobs/night/` folders; `null` when none.
 * A folder with a `prompt.json` is running and one with a `job.json` is done. A folder without `request.json`
 * is a job still being prepared and is left alone.
 */
export async function nextJob(worktrees) {
  const waiting = [];
  for await (const folder of jobFolders(worktrees)) {
    if (await exists(path.join(folder, RECEIPT)) || await exists(path.join(folder, MARKER))) continue;
    const time = await queuedAt(folder);
    if (time !== null) waiting.push({ time, folder });
  }
  return oldest(waiting)?.folder ?? null;
}

/**
 * The submitted job: `{ promptId, submittedAt }` from `prompt.json`; `null` when there is none.
 * `promptId` is `null` when the file cannot be read, is not JSON, or does not hold a prompt ID and a time.
 */
async function readMarker(folder) {
  let content;
  try {
    content = await readOptional(folder, MARKER);
  } catch {
    return { promptId: null, submittedAt: Number.NaN };
  }
  if (content === null) return null;
  try {
    const marker = JSON.parse(content);
    const promptId = text(marker?.prompt_id);
    const submittedAt = Date.parse(text(marker?.submitted_at) ?? '');
    if (promptId !== null && PROMPT_ID.test(promptId) && !Number.isNaN(submittedAt)) return { promptId, submittedAt };
  } catch {
    // reported below with the rest
  }
  return { promptId: null, submittedAt: Number.NaN };
}

/**
 * The folder of the job that is running (it has a `prompt.json` and no `job.json`), the longest-running first; `null` when none.
 * A `prompt.json` that cannot be read counts as the longest running, so `checkJob` can close it.
 */
export async function runningJob(worktrees) {
  const running = [];
  for await (const folder of jobFolders(worktrees)) {
    if (await exists(path.join(folder, RECEIPT))) continue;
    const marker = await readMarker(folder);
    if (marker !== null) running.push({ time: Number.isNaN(marker.submittedAt) ? -Infinity : marker.submittedAt, folder });
  }
  return oldest(running)?.folder ?? null;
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
  if (!local) throw new NightShiftError(`Refusing the ComfyUI address ${clean(url)}: the night shift only talks to a loopback address (localhost, 127.x.x.x, [::1]).`);
  return `${parsed.origin}${parsed.pathname.replace(/\/+$/, '')}`;
}

/**
 * A request to ComfyUI. It never follows a redirect off the local server, and gives up after 30 s, or after 10 minutes
 * for the download of an output. A failure is a `ComfyRedirectError` when a redirect was refused, else a `ComfyUnreachableError`.
 */
function connection(base, doFetch) {
  return async (route, init = {}) => {
    const signal = AbortSignal.timeout(route.startsWith('/view?') ? DOWNLOAD_TIMEOUT_MS : REQUEST_TIMEOUT_MS);
    try {
      return await doFetch(`${base}${route}`, { redirect: 'error', signal, ...init });
    } catch (cause) {
      if (/redirect/i.test(String(cause?.cause?.message ?? ''))) throw new ComfyRedirectError(base, cause);
      throw new ComfyUnreachableError(base, cause);
    }
  };
}

/** The address, the connection and the settings of one call; `comfy` is what a caller passes in. */
function configure(comfy) {
  const { url = DEFAULT_COMFY_URL, fetch: doFetch = globalThis.fetch, now = Date.now, clientId = randomUUID() } = comfy;
  const base = loopbackBase(url);
  return { call: connection(base, doFetch), now, clientId };
}

/** The JSON body of a response; `null` when it is not JSON. */
async function bodyOf(response) {
  try {
    return await response.json();
  } catch {
    return null;
  }
}

/** The first message ComfyUI gives for a node of the workflow, from the `node_errors` of a refusal. */
function nodeErrorOf(body) {
  for (const node of Object.values(isRecord(body?.node_errors) ? body.node_errors : {})) {
    const error = (Array.isArray(node?.errors) ? node.errors : []).find(item => isRecord(item) && text(item.message));
    if (error === undefined) continue;
    return `${text(node.class_type) ? `${node.class_type}: ` : ''}${error.message}${text(error.details) ? ` (${error.details})` : ''}`;
  }
  return null;
}

/** What a refused request said, in one line. */
async function refusalOf(response, what) {
  let raw = '';
  try {
    raw = await response.text();
  } catch {
    // the status alone has to do
  }
  let body = null;
  try {
    body = JSON.parse(raw);
  } catch {
    // not JSON: the text itself is the detail
  }
  const parts = [body === null ? raw.slice(0, REASON_LIMIT) : (text(body?.error?.message) ?? text(body?.error)), nodeErrorOf(body)].filter(Boolean);
  return `${what} (HTTP ${response.status})${parts.length === 0 ? '' : `: ${parts.join('; ')}`}`;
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
  const response = await call('/prompt', { method: 'POST', headers: JSON_HEADERS, body: JSON.stringify({ prompt: workflow, client_id: clientId }) });
  if (!response.ok) throw new JobFailure('comfyui-error', await refusalOf(response, 'ComfyUI refused the workflow'));
  const promptId = text((await bodyOf(response))?.prompt_id);
  if (!promptId) throw new JobFailure('comfyui-error', 'ComfyUI took the workflow but gave no prompt ID');
  return promptId;
}

/** The history entry of the prompt, which ComfyUI adds only when the run is over; `null` until then. */
async function readHistory(call, promptId) {
  const response = await call(`/history/${encodeURIComponent(promptId)}`);
  // fixed words only: what ComfyUI says here would reach the screen of whoever runs the command
  if (!response.ok) throw new ComfyAnswerError(`ComfyUI answered HTTP ${response.status} when asked about the job`);
  const body = await bodyOf(response);
  if (!isRecord(body)) throw new ComfyAnswerError('ComfyUI sent an answer about the job that cannot be read');
  const entry = Object.hasOwn(body, promptId) ? body[promptId] : undefined;
  return isRecord(entry) ? entry : null;
}

/** Stop the prompt, and only that prompt: interrupt it if it is running, take it off the queue if it is waiting. Best effort. */
async function cancel(call, promptId) {
  try {
    const response = await call('/queue');
    if (!response.ok) return;
    const queue = await bodyOf(response);
    const holds = list => Array.isArray(list) && list.some(item => Array.isArray(item) && item[1] === promptId);
    if (holds(queue?.queue_running)) {
      await call('/interrupt', { method: 'POST', headers: JSON_HEADERS, body: JSON.stringify({ prompt_id: promptId }) });
    } else if (holds(queue?.queue_pending)) {
      await call('/queue', { method: 'POST', headers: JSON_HEADERS, body: JSON.stringify({ delete: [promptId] }) });
    }
  } catch {
    // the job is given up whether or not ComfyUI heard it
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

/** `name` cut to `MAX_NAME` characters, its extension kept. */
function shorten(name) {
  if (name.length <= MAX_NAME) return name;
  const dot = name.lastIndexOf('.');
  const extension = dot > 0 && name.length - dot <= MAX_EXTENSION ? name.slice(dot) : '';
  return `${name.slice(0, MAX_NAME - extension.length)}${extension}`;
}

/** `name` cut to 100 characters with its extension kept, and without the dots and spaces a file system drops from the end of a name. */
const fit = name => shorten(name).replace(/[. ]+$/, '');

/**
 * A file name safe to write into `assets/`: the last path segment only, without characters or names the file system
 * treats specially, at most 100 characters with its extension kept, and not one already used.
 * The name is cut and trimmed first, and only the name that is left is checked: an empty one becomes `output` and
 * a device name (`nul`, `con.png`) gets a `_` in front, so no cut can turn a name that passed into one that must not.
 */
function safeName(filename, taken) {
  let name = fit(filename.split(/[\\/]/).pop().replace(/[<>:"|?*\u0000-\u001f]/g, '_'));
  if (name === '') name = 'output';
  if (DEVICE_NAME.test(name)) name = fit(`_${name}`);
  let candidate = name;
  for (let copy = 2; taken.has(candidate.toLowerCase()); copy += 1) candidate = fit(`${copy}-${name}`);
  taken.add(candidate.toLowerCase());
  return candidate;
}

/** The code of a file system error, for a message that holds no other text. */
const codeOf = error => (/^[A-Z0-9]+$/.test(error?.code) ? error.code : 'error');

/** Download each saved file into `<folder>/assets/`, adding it to `outputs` once it is written. A file written before is written again. */
async function downloadAll(call, folder, files, outputs) {
  const taken = new Set();
  for (const { filename, subfolder } of files) {
    const response = await call(`/view?${new URLSearchParams({ filename, subfolder, type: 'output' })}`);
    if (!response.ok) throw new JobFailure('download-failed', `ComfyUI could not serve ${filename} (HTTP ${response.status})`);
    let bytes;
    try {
      bytes = Buffer.from(await response.arrayBuffer());
    } catch {
      throw new JobFailure('download-failed', `${filename} could not be read from ComfyUI to the end`);
    }
    const name = safeName(filename, taken);
    try {
      await mkdir(path.join(folder, ASSETS), { recursive: true });
      await writeFile(path.join(folder, ASSETS, name), bytes);
    } catch (error) {
      throw new JobFailure('download-failed', `${ASSETS}/${name} could not be written (${codeOf(error)})`);
    }
    outputs.push(`${ASSETS}/${name}`);
  }
}

// --- The job ---

async function readJson(folder, name) {
  let content;
  try {
    content = await readOptional(folder, name);
  } catch (error) {
    throw new JobFailure('invalid-request', `${name} cannot be read (${codeOf(error)})`);
  }
  if (content === null) throw new JobFailure('invalid-request', `${name} is missing`);
  try {
    return JSON.parse(content);
  } catch {
    throw new JobFailure('invalid-request', `${name} is not valid JSON`);
  }
}

/** `request.json`, checked: a ComfyUI job that names its model and its workflow file. */
async function readRequest(folder) {
  const request = await readJson(folder, REQUEST);
  if (!isRecord(request)) throw new JobFailure('invalid-request', `${REQUEST} must be a JSON object`);
  if (request.tool !== 'comfyui') throw new JobFailure('invalid-request', `The night shift runs only ComfyUI jobs, got tool: ${JSON.stringify(request.tool)}`);
  if (!text(request.model)) throw new JobFailure('invalid-request', `${REQUEST} must name the model the workflow uses`);
  return request;
}

/** The workflow the request names, which must be a file of the job folder in ComfyUI's API format. */
async function readWorkflow(folder, request) {
  const name = text(request.workflow);
  if (!name || !WORKFLOW_FILE.test(name) || DEVICE_NAME.test(name)) {
    throw new JobFailure('invalid-request', `${REQUEST} must name its workflow as a .json file in the job folder, got: ${JSON.stringify(request.workflow)}`);
  }
  const workflow = await readJson(folder, name);
  if (!isRecord(workflow) || Array.isArray(workflow.nodes)) throw new JobFailure('invalid-request', `${name} is not in ComfyUI's API format: export it with "Save (API Format)"`);
  return workflow;
}

/** The fields of `request.json` a receipt keeps. A receipt is written whatever became of the request, so a request that cannot be read gives none. */
async function describe(folder) {
  try {
    const request = JSON.parse(await readOptional(folder, REQUEST));
    if (isRecord(request)) return { cwd: text(request.cwd) && clean(request.cwd), branch: text(request.git_branch) && clean(request.git_branch), model: text(request.model) && clean(request.model) };
  } catch {
    // an unreadable request has nothing to keep
  }
  return { cwd: null, branch: null, model: null };
}

/**
 * Write `job.json`: the receipt of a job that is over. `failure` is the `JobFailure` that ended it, `null` when it was downloaded.
 * `cwd` and `git_branch` are those the job was queued from, not where the night shift runs, so the ledger attributes it to the right issue.
 */
async function writeReceipt(folder, { described, promptId, createdAt, outputs, failure }) {
  const job = {
    provider: 'local',
    endpoint_id: `comfyui/${described.model || 'unknown'}`,
    request_id: promptId,
    created_at: new Date(createdAt).toISOString(),
    cwd: described.cwd || null,
    git_branch: described.branch || null,
    status: failure === null ? 'downloaded' : 'failed',
    outputs,
  };
  if (failure !== null) {
    job.error = clean(failure.message);
    job.category = failure.category;
    if (failure.cancelled) job.cancelled = true;
  }
  await writeFile(path.join(folder, RECEIPT), `${JSON.stringify(job, null, 2)}\n`, { flag: 'wx' });
  return job;
}

/**
 * Send the job in `folder` to ComfyUI and leave `prompt.json` (`{ prompt_id, submitted_at, client_id }`): from then on the job is running.
 * Returns `{ state: 'submitted', folder }`. If ComfyUI takes the workflow but `prompt.json` cannot be written, the run
 * is cancelled by prompt ID (best effort) and the error is thrown. A job that cannot be sent (its request is unusable,
 * ComfyUI refuses the workflow, or it answers with a prompt ID this runner does not accept, in which case that run is
 * cancelled too) is recorded as failed and never rerun: `{ state: 'failed', folder, job }`. A ComfyUI that is not
 * running throws a `ComfyUnreachableError` and leaves the job queued. A folder that was already submitted is refused.
 * `comfy`: `url` (a loopback address), `fetch`, `now()` and `clientId`; the last two exist for tests.
 */
export async function submitJob(folder, comfy = {}) {
  const { call, now, clientId } = configure(comfy);
  if (await exists(path.join(folder, RECEIPT)) || await exists(path.join(folder, MARKER))) throw new NightShiftError(`${folder} was already submitted; a job is never submitted twice.`);
  const described = await describe(folder);
  const at = now();
  try {
    const workflow = await readWorkflow(folder, await readRequest(folder));
    const promptId = await submit(call, workflow, clientId);
    if (!PROMPT_ID.test(promptId)) {
      // a run this runner could never follow: stop it rather than leave it on the GPU
      await cancel(call, promptId);
      throw new JobFailure('comfyui-error', 'ComfyUI took the workflow under a prompt ID that is not accepted, and the run was cancelled');
    }
    const marker = { prompt_id: promptId, submitted_at: new Date(at).toISOString(), client_id: clientId };
    try {
      await writeFile(path.join(folder, MARKER), `${JSON.stringify(marker, null, 2)}\n`, { flag: 'wx' });
    } catch (error) {
      await cancel(call, promptId); // the run would go on with nobody to follow it, and the next run would submit the job again
      throw error;
    }
    return { state: 'submitted', folder };
  } catch (error) {
    if (!(error instanceof JobFailure)) throw error;
    return { state: 'failed', folder, job: await writeReceipt(folder, { described, promptId: null, createdAt: at, outputs: [], failure: error }) };
  }
}

/**
 * Ask ComfyUI once about the job in `folder`, which has a `prompt.json` and no `job.json`.
 * - still running: `{ state: 'running', folder }`;
 * - over: its outputs are downloaded into `assets/`, `job.json` is written, `{ state: 'downloaded'|'failed', folder, job }`;
 * - not over 2 h after it was submitted: it is cancelled by prompt ID, and recorded as failed with `cancelled: true`;
 *   this also holds when ComfyUI answers with an HTTP error or something unreadable, so a job cannot outlive its time that way;
 * - a `prompt.json` that cannot be read, holds no valid prompt ID, or dates the submission more than 5 minutes ahead of
 *   the clock is not believed: the job is recorded as failed (`invalid-request`) and nothing is asked of ComfyUI.
 * A ComfyUI that is not running throws and leaves the job running, as does one that answers with an error before the
 * job's time is up, so the next call tries again.
 * `comfy`: as for `submitJob`.
 */
export async function checkJob(folder, comfy = {}) {
  const { call, now } = configure(comfy);
  if (await exists(path.join(folder, RECEIPT))) throw new NightShiftError(`${folder} already has a job.json; there is nothing left to check.`);
  const marker = await readMarker(folder);
  if (marker === null) throw new NightShiftError(`${folder} has no prompt.json: it was never submitted.`);
  const described = await describe(folder);
  const outputs = [];
  const current = now();
  // a prompt.json is believed only when it holds a prompt ID and a time that is not far ahead of the clock
  const believed = marker.promptId !== null && marker.submittedAt <= current + FUTURE_SLACK_MS;
  const promptId = believed ? marker.promptId : null;
  const createdAt = believed ? marker.submittedAt : current;
  try {
    if (!believed) throw new JobFailure('invalid-request', 'prompt.json cannot be read or is not to be trusted, so the run cannot be followed');
    const expired = current - marker.submittedAt > TIMEOUT_MS;
    let entry = null;
    try {
      entry = await readHistory(call, promptId);
    } catch (error) {
      // a job past its time is given up even when ComfyUI cannot say how it stands; a ComfyUI that is not running is retried
      if (!expired || !(error instanceof ComfyAnswerError)) throw error;
    }
    if (entry === null) {
      if (!expired) return { state: 'running', folder };
      await cancel(call, promptId);
      throw new JobFailure('timeout', 'The job was not done 2 h after it was submitted and was cancelled', { cancelled: true });
    }
    if (entry.status?.status_str === 'error') throw new JobFailure('comfyui-error', executionError(entry.status));
    const files = savedFiles(entry.outputs);
    if (files.length === 0) throw new JobFailure('comfyui-error', 'ComfyUI finished with no saved output (only Save nodes count; previews are skipped)');
    await downloadAll(call, folder, files, outputs);
    return { state: 'downloaded', folder, job: await writeReceipt(folder, { described, promptId, createdAt, outputs, failure: null }) };
  } catch (error) {
    if (!(error instanceof JobFailure)) throw error;
    return { state: 'failed', folder, job: await writeReceipt(folder, { described, promptId, createdAt, outputs, failure: error }) };
  }
}
