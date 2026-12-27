import { mkdir, readFile, stat, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

import { readClaudeUsage } from './studio/claude.mjs';
import { readCodexUsage } from './studio/codex.mjs';
import { fetchIssues, fetchPulls, runGh } from './studio/github.mjs';
import { buildLedger, formatRecord } from './studio/ledger.mjs';
import { repoRoot, resolveStudioDir, samePath } from './studio/paths.mjs';
import { loadPrices } from './studio/prices.mjs';
import { readReceipts } from './studio/receipts.mjs';
import { buildReview } from './studio/review.mjs';
import { EMPLOYEE_NAME, parseRoster, readRole } from './studio/roster.mjs';

/**
 * The studio ledger: reads what each employee used and what became of their issues, then either rewrites
 * their `record.md` (`--issue`, `--all`) or prints the review data for the owner (`--review`).
 * It reads transcripts and receipts and never changes or sends them; it writes only `record.md` files and `--out`.
 */

const USAGE = 'Usage: node scripts/studio-ledger.mjs [--studio <dir>] (--issue <n> | --all | --review [--since YYYY-MM-DD] [--out <file>])';
const DAY = /^\d{4}-\d{2}-\d{2}$/;

/** A mistake in the command line: reported with the usage. */
class UsageError extends Error {}

function isDay(value) {
  const time = DAY.test(value) ? Date.parse(`${value}T00:00:00Z`) : Number.NaN;
  return !Number.isNaN(time) && new Date(time).toISOString().slice(0, 10) === value; // 2026-02-30 would roll over to March
}

/** The command in `argv`: `{ studio, mode: 'issue'|'all'|'review', issue, since, out }`. */
function parseCommand(argv) {
  let parsed;
  try {
    parsed = parseArgs({
      args: argv,
      allowPositionals: true,
      options: {
        studio: { type: 'string' },
        issue: { type: 'string' },
        all: { type: 'boolean' },
        review: { type: 'boolean' },
        since: { type: 'string' },
        out: { type: 'string' },
      },
    });
  } catch (error) {
    throw new UsageError(error.message);
  }
  const { values, positionals } = parsed;
  if (positionals.length > 0) throw new UsageError(`Unexpected argument: ${positionals[0]}`);
  const modes = [values.issue !== undefined && 'issue', values.all && 'all', values.review && 'review'].filter(Boolean);
  if (modes.length !== 1) throw new UsageError('Choose exactly one of --issue, --all and --review.');
  const [mode] = modes;
  if (mode === 'issue' && !/^[1-9]\d*$/.test(values.issue)) throw new UsageError(`--issue needs an issue number, got: ${values.issue}`);
  if (mode !== 'review' && (values.since !== undefined || values.out !== undefined)) throw new UsageError('--since and --out go with --review.');
  if (values.since !== undefined && !isDay(values.since)) throw new UsageError(`--since needs a date as YYYY-MM-DD, got: ${values.since}`);
  return { studio: values.studio, mode, issue: mode === 'issue' ? Number(values.issue) : null, since: values.since ?? null, out: values.out };
}

/** The employees of `<studio>/roster.md`; an empty roster, or a name that could point outside the studio folder, is an error. */
async function readRoster(studioDir) {
  const file = path.join(studioDir, 'roster.md');
  let markdown;
  try {
    markdown = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') throw new Error(`No roster at ${file}.`);
    throw error;
  }
  const employees = parseRoster(markdown);
  if (employees.length === 0) throw new Error('The roster has no employees.');
  for (const { name, predecessor } of employees) {
    for (const value of [name, predecessor]) {
      if (value !== null && !EMPLOYEE_NAME.test(value)) throw new Error(`Roster name is not a valid employee name: ${value}`);
    }
  }
  return employees;
}

/** The readers of transcripts and receipts: those in `deps` (`readClaudeUsage`, `readCodexUsage`, `readReceipts`), else the real ones. */
export function readersFrom(deps) {
  return { claude: deps.readClaudeUsage ?? readClaudeUsage, codex: deps.readCodexUsage ?? readCodexUsage, receipts: deps.readReceipts ?? readReceipts };
}

/** Token usage from the transcripts of the employee's own CLI; the sessions of any other CLI cannot be read. */
async function readUsage(employee, worktree, { claude, codex }) {
  if (employee.cli === 'claude') return claude({ worktree });
  if (employee.cli === 'codex') return codex({ worktree });
  return [];
}

/** The ledger of one employee; usage and receipts come from its own worktree, never from the repository root. */
export async function ledgerOf(employee, { studioDir, root, prices, pulls, issues, readers, since }) {
  const worktree = path.resolve(root, employee.worktree);
  const { ranked } = await readRole(studioDir, employee.role);
  return buildLedger({
    employee,
    ranked,
    usage: await readUsage(employee, worktree, readers),
    jobs: await readers.receipts(worktree),
    issues,
    pulls,
    prices,
    since,
  });
}

/** The size of a file in bytes; a file that is not there is 0. */
async function sizeOf(file) {
  try {
    const info = await stat(file);
    return info.isFile() ? info.size : 0;
  } catch (error) {
    if (error.code === 'ENOENT' || error.code === 'ENOTDIR') return 0;
    throw error;
  }
}

/** A dismissed employee's `record.lock`; `null` when it is missing or cannot be read. */
async function readLock(studioDir, name) {
  try {
    return JSON.parse(await readFile(path.join(studioDir, 'alumni', name, 'record.lock'), 'utf8'));
  } catch {
    return null;
  }
}

async function writeRecords(ledgers, studioDir, stdout) {
  for (const ledger of ledgers) {
    const file = path.join(studioDir, 'staff', ledger.employee.name, 'record.md');
    await mkdir(path.dirname(file), { recursive: true });
    await writeFile(file, formatRecord(ledger));
    stdout.write(`Wrote ${file}\n`);
  }
}

async function writeReview(review, out, stdout) {
  const json = `${JSON.stringify(review, null, 2)}\n`;
  if (out === undefined) {
    stdout.write(json);
    return;
  }
  const file = path.resolve(out);
  await mkdir(path.dirname(file), { recursive: true });
  await writeFile(file, json);
  stdout.write(`Wrote ${file}\n`);
}

async function run(command, deps, stdout) {
  const gh = deps.runGh ?? runGh;
  const readers = readersFrom(deps);
  const root = deps.root ?? await repoRoot(process.cwd());
  const studioDir = await resolveStudioDir({ studio: command.studio === undefined ? undefined : path.resolve(command.studio), root });

  const employees = await readRoster(studioDir);
  const prices = await loadPrices(path.join(studioDir, 'prices.json'));
  const [pulls, ...issueLists] = await Promise.all([fetchPulls(gh), ...employees.map(employee => fetchIssues(employee.name, gh))]);
  const issuesOf = new Map(employees.map((employee, at) => [employee.name, issueLists[at]]));

  const targets = command.mode === 'issue'
    ? employees.filter(employee => issuesOf.get(employee.name).some(issue => issue.number === command.issue))
    : employees;
  if (targets.length === 0) throw new Error(`No employee has issue #${command.issue}.`);

  // every ledger is built before anything is written, so a failure leaves the studio as it was
  const ledgers = [];
  for (const employee of targets) {
    ledgers.push(await ledgerOf(employee, { studioDir, root, prices, pulls, issues: issuesOf.get(employee.name), readers, since: command.since }));
  }

  if (command.mode !== 'review') {
    await writeRecords(ledgers, studioDir, stdout);
    return;
  }
  const predecessors = {};
  const memoryBytes = {};
  for (const { name, predecessor } of employees) {
    memoryBytes[name] = await sizeOf(path.join(studioDir, 'staff', name, 'memory.md'));
    if (predecessor !== null) predecessors[predecessor] = await readLock(studioDir, predecessor);
  }
  await writeReview(buildReview({ ledgers, predecessors, memoryBytes, prices, since: command.since }), command.out, stdout);
}

/**
 * Run the command in `argv` and return the exit code: 0 on success, 1 with the reason on stderr otherwise.
 * `deps` replaces what touches the outside world: `readClaudeUsage`, `readCodexUsage`, `readReceipts`, `runGh`,
 * the repository `root` and the `stdout` and `stderr` to write to.
 */
export async function main(argv, deps = {}) {
  const { stdout = process.stdout, stderr = process.stderr } = deps;
  try {
    await run(parseCommand(argv), deps, stdout);
    return 0;
  } catch (error) {
    const message = error?.message ?? String(error);
    stderr.write(error instanceof UsageError ? `${message}\n${USAGE}\n` : `${message}\n`);
    return 1;
  }
}

if (process.argv[1] !== undefined && samePath(process.argv[1], fileURLToPath(import.meta.url))) {
  process.exitCode = await main(process.argv.slice(2));
}
