import { execFile } from 'node:child_process';
import { readFile, rename, rm, stat, writeFile } from 'node:fs/promises';
import { homedir } from 'node:os';
import path from 'node:path';
import { promisify } from 'node:util';

import { list } from './board.mjs';
import { exists, listDir, text } from './fs.mjs';
import { issueNumber, latestVerdict, runGh } from './github.mjs';
import { claudeProjectDir } from './paths.mjs';
import { readRoster } from './roster.mjs';

/**
 * The Studio card's "Now" tab: what each employee is doing, from data that already exists. It only reads: GitHub
 * issues and pull requests, each worktree's branch and commits, the modification times of Claude Code transcripts (never
 * their content), the night queue and the leadership board. It writes one Markdown file of the Studio card.
 */

const run = promisify(execFile);

/** A transcript written this recently means the employee's session is working now. */
const ACTIVE_MS = 10 * 60_000;
/** How many open board entries the tab lists, newest first. */
const BOARD_ENTRIES = 3;
const LIMIT = '1000';
const JOB_ID = /^[A-Za-z0-9._-]{1,64}$/;
const STATUS_FILE = /^[A-Za-z0-9._-]{1,100}\.md$/;
const CARD_FOLDER = /^[A-Za-z0-9._-]{1,200}$/;
const DEFAULT_STATUS = { entity: 'studio', file: 'now.md' };

/** `git -C <worktree> <args>`'s output; rejects when git fails. */
const runGit = async (worktree, args) => (await run('git', ['-C', worktree, ...args], { encoding: 'utf8', windowsHide: true })).stdout;

/** The Studio card and file the tab is written to: `status` in `<studioDir>/config.json`, the Studio card's `now.md` by default. */
export async function readStatusConfig(studioDir) {
  const file = path.join(studioDir, 'config.json');
  let config;
  try {
    config = JSON.parse(await readFile(file, 'utf8'));
  } catch (error) {
    throw new Error(`${file} cannot be read as JSON: ${error.message}`, { cause: error });
  }
  if (config?.status === undefined) return { ...DEFAULT_STATUS };
  const { entity, file: name } = config.status ?? {};
  if (typeof entity !== 'string' || entity === '') throw new Error(`${file}: status.entity must name a Workspace card.`);
  if (typeof name !== 'string' || !STATUS_FILE.test(name)) throw new Error(`${file}: status.file must be a Markdown file name such as now.md, with no folder.`);
  return { entity, file: name };
}

/** Where the tab is written: `<root>/workspace/<the card's folder>/<file>`. */
export async function statusPath(root, status) {
  const registry = JSON.parse(await readFile(path.join(root, 'workspace', 'workspace.json'), 'utf8'));
  const entity = (Array.isArray(registry?.entities) ? registry.entities : []).find(item => item?.id === status.entity);
  if (!entity) throw new Error(`Studio card ${status.entity} not found in workspace.json`);
  const folder = text(entity.folder);
  if (folder === null || !CARD_FOLDER.test(folder) || folder === '.' || folder === '..') throw new Error(`Studio card ${status.entity} has an unusable folder in workspace.json`);
  return path.join(root, 'workspace', folder, status.file);
}

/** Queued and running jobs in `<worktree>/jobs/night/`, counted the way the night shift reads them. */
export async function nightJobs(worktree) {
  let queued = 0;
  let running = 0;
  const queueDir = path.join(worktree, 'jobs', 'night');
  for (const entry of await listDir(queueDir)) {
    if (!entry.isDirectory() || !JOB_ID.test(entry.name)) continue;
    const folder = path.join(queueDir, entry.name);
    if (await exists(path.join(folder, 'job.json'))) continue;
    if (await exists(path.join(folder, 'prompt.json'))) running += 1;
    else if (await exists(path.join(folder, 'request.json'))) queued += 1;
  }
  return { queued, running };
}

/** When a Claude Code session in `worktree` last wrote its transcript; `null` when none did. */
async function lastTranscriptWrite(home, worktree) {
  const dir = claudeProjectDir(home, worktree);
  let latest = null;
  for (const entry of await listDir(dir)) {
    if (!entry.isFile() || !entry.name.endsWith('.jsonl')) continue;
    const { mtime } = await stat(path.join(dir, entry.name));
    if (latest === null || mtime > latest) latest = mtime;
  }
  return latest;
}

const issueLabel = (number, issues) => {
  const issue = issues.find(item => item.number === number);
  return issue === undefined ? `#${number}` : `#${number} ${issue.title}`;
};

/**
 * What one employee is doing: `{ focus, state }`. The focus is the issue of the worktree's branch (with its open pull
 * request), else the first open issue, else `—`. The state is `in chat now` when the session wrote in the last
 * 10 minutes; otherwise it follows the pull request and its latest QA verdict, then the branch.
 */
export function employeeState({ branch, issues, pull, verdict, lastChat, now }) {
  const number = issueNumber(branch);
  let focus = '—';
  if (number !== null) focus = issueLabel(number, issues) + (pull ? ` → PR #${pull.number}` : '');
  else if (issues.length > 0) focus = issueLabel(issues[0].number, issues) + (issues.length > 1 ? ` (+${issues.length - 1} more open)` : '');

  let state = 'idle';
  if (lastChat !== null && now.getTime() - lastChat.getTime() <= ACTIVE_MS) state = 'in chat now';
  else if (pull) {
    if (verdict === 'changes requested') state = 'changes requested';
    else if (verdict === 'approved') state = "waiting for the owner's merge";
    else state = pull.isDraft ? 'draft pull request' : 'waiting for QA';
  } else if (number !== null) state = 'on its branch, no pull request yet';
  return { focus, state };
}

/** The current branch of `worktree`; `null` when detached or unreadable. */
async function branchOf(git, worktree) {
  try {
    return (await git(worktree, ['symbolic-ref', '--quiet', '--short', 'HEAD'])).trim() || null;
  } catch {
    return null;
  }
}

/** The time of the worktree's last commit; `null` when it cannot be read. */
async function lastCommit(git, worktree) {
  try {
    const time = new Date((await git(worktree, ['log', '-1', '--format=%cI'])).trim());
    return Number.isNaN(time.getTime()) ? null : time;
  } catch {
    return null;
  }
}

/** Who may leave a QA verdict that the tab believes: the repository's owner, members and collaborators, never a stranger. */
const TRUSTED = new Set(['OWNER', 'MEMBER', 'COLLABORATOR']);
const trustedComments = pull => ({ ...pull, comments: (Array.isArray(pull.comments) ? pull.comments : []).filter(comment => TRUSTED.has(comment?.authorAssociation)) });

const latestOf = (...times) => times.filter(time => time !== null).reduce((best, time) => (best === null || time > best ? time : best), null);
const staffOf = issue => (Array.isArray(issue?.labels) ? issue.labels : []).map(label => text(label?.name)).filter(name => name?.startsWith('staff:')).map(name => name.slice('staff:'.length));

/**
 * Everything the tab shows: `{ now, employees, night, board, problems }`. Each employee is `{ name, focus, state,
 * lastActivity }`; `lastActivity` is the latest of the last transcript write and, on an issue branch, the last commit.
 * A source that cannot be read becomes a line in `problems`; the rest is still shown.
 */
export async function collectStatus({ root, studioDir, home = process.env.CLAUDE_CONFIG_DIR || path.join(homedir(), '.claude'), now = new Date(), git = runGit, gh = runGh }) {
  const problems = [];
  const roster = await readRoster(studioDir);

  let openIssues = [];
  let openPulls = [];
  try {
    [openIssues, openPulls] = await Promise.all([
      gh(['issue', 'list', '--state', 'open', '--limit', LIMIT, '--json', 'number,title,url,labels']),
      gh(['pr', 'list', '--state', 'open', '--limit', LIMIT, '--json', 'number,headRefName,url,isDraft,isCrossRepository,comments']),
    ]);
    if (!Array.isArray(openIssues) || !Array.isArray(openPulls)) throw new Error('gh did not return lists');
  } catch {
    openIssues = [];
    openPulls = [];
    problems.push('GitHub could not be read, so issues and pull requests are missing.');
  }

  const employees = [];
  const night = [];
  for (const employee of roster) {
    const worktree = path.resolve(root, employee.worktree);
    const issues = openIssues
      .filter(issue => staffOf(issue).includes(employee.name))
      .map(issue => ({ number: issue.number, title: (text(issue.title) ?? '').trim() }))
      .sort((a, b) => a.number - b.number);
    if (!(await exists(worktree))) {
      employees.push({ name: employee.name, ...employeeState({ branch: null, issues, pull: null, verdict: null, lastChat: null, now }), state: 'worktree missing', lastActivity: null });
      continue;
    }
    const branch = await branchOf(git, worktree);
    // A pull request from a fork can carry any branch name: only this repository's own branches match a worktree.
    const pull = branch === null ? null : openPulls.find(item => item?.headRefName === branch && item?.isCrossRepository !== true) ?? null;
    const lastChat = await lastTranscriptWrite(home, worktree);
    const commit = issueNumber(branch) === null ? null : await lastCommit(git, worktree);
    employees.push({
      name: employee.name,
      ...employeeState({ branch, issues, pull, verdict: pull ? latestVerdict([trustedComments(pull)]) : null, lastChat, now }),
      lastActivity: latestOf(lastChat, commit),
    });
    const jobs = await nightJobs(worktree);
    if (jobs.queued > 0 || jobs.running > 0) night.push({ name: employee.name, ...jobs });
  }

  let board = [];
  try {
    board = (await list({ root, studioDir })).filter(entry => entry.status !== 'done').slice(-BOARD_ENTRIES).reverse()
      .map(({ title, status }) => ({ title, status }));
  } catch {
    problems.push('The leadership board could not be read.');
  }
  return { now, employees, night, board, problems };
}

const pad = value => String(value).padStart(2, '0');
const day = date => `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
const clock = date => `${pad(date.getHours())}:${pad(date.getMinutes())}`;
/** `today HH:MM` for a time of the same local day as `now`, else `YYYY-MM-DD HH:MM`; `—` for none. */
const when = (time, now) => (time === null ? '—' : day(time) === day(now) ? `today ${clock(time)}` : `${day(time)} ${clock(time)}`);

/** Outside text made safe for one Markdown table cell or line: one line, no HTML, no column breaks, a bounded length. */
function cell(value) {
  const flat = String(value).replace(/\s+/g, ' ').trim();
  const short = flat.length > 120 ? `${flat.slice(0, 119)}…` : flat;
  return short
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/[\\`*_{}[\]()#+!|~]/g, '\\$&') // backslash first in the class, so an escape cannot be undone
    // No GFM autolinks: they are found in the decoded text, so an entity would not stop them. A word joiner (U+2060)
    // inside "://", after "www" and after "@" survives decoding and breaks every autolink literal.
    .replace(/:\/\//g, ':\u2060//')
    .replace(/\bwww\./gi, match => `${match.slice(0, 3)}\u2060.`)
    .replace(/@/g, '@\u2060');
}

/** The tab as Markdown. */
export function formatStatus({ now, employees, night, board, problems }) {
  const lines = ['# Now', '', `Updated ${day(now)} ${clock(now)}. Refreshed every 10 minutes by \`npm run studio:status\`.`, ''];
  if (problems.length > 0) lines.push(...problems.map(problem => `> ${cell(problem)}`), '');
  lines.push('| Who | On what | State | Last activity |', '| --- | --- | --- | --- |');
  for (const employee of employees) lines.push(`| ${cell(employee.name)} | ${cell(employee.focus)} | ${cell(employee.state)} | ${when(employee.lastActivity, now)} |`);
  lines.push('', '## Night shift', '');
  if (night.length === 0) lines.push('No jobs queued or running.');
  else lines.push(...night.map(entry => `- ${cell(entry.name)}: ${entry.queued} queued, ${entry.running} running`));
  lines.push('', '## Leadership board', '');
  if (board.length === 0) lines.push('No open entries.');
  else lines.push(...board.map(entry => `- ${cell(entry.title)} (${cell(entry.status)})`));
  lines.push('', 'The full board is the Workspace - Company card.', '');
  return lines.join('\n');
}

/** Collect, format and write the tab with a temporary file and a rename; returns the file written. */
export async function writeStatus(options) {
  const file = await statusPath(options.root, await readStatusConfig(options.studioDir));
  const markdown = formatStatus(await collectStatus(options));
  const temporary = `${file}.${process.pid}.tmp`;
  try {
    await writeFile(temporary, markdown);
    await rename(temporary, file);
  } catch (error) {
    await rm(temporary, { force: true });
    throw error;
  }
  return file;
}
