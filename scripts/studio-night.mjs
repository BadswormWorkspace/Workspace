import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

import { DEFAULT_COMFY_URL, DEFAULT_WINDOW, NightShiftError, checkJob, inWindow, nextJob, nextWindowStart, parseWindow, runningJob, submitJob } from './studio/night.mjs';
import { repoRoot, resolveStudioDir, samePath } from './studio/paths.mjs';
import { readRoster } from './studio/roster.mjs';

/**
 * The night shift command: one short step of the local generation queue, so that the session started with `/loop`
 * (see `studio/night-shift.md`) never waits on a job. In order:
 * 1. a job that is running (it has a `prompt.json` and no `job.json`) is checked once, inside the window or not;
 * 2. else, outside the window, nothing is submitted;
 * 3. else the oldest queued job is submitted.
 * What it prints is a fixed word, a job folder and, for a failure, a fixed category and the receipt's path. What ComfyUI
 * or a request said stays in the job's `job.json` and is never printed. An error it did not expect is reported in fixed
 * words too, since its message may hold outside text; `--debug` prints the message.
 */

const USAGE = 'Usage: node scripts/studio-night.mjs [--studio <dir>] [--window HH:MM-HH:MM] [--debug]';

/** A mistake in the command line: reported with the usage. */
class UsageError extends Error {}

/** The roster could not be read: its message names a file and what is wrong with it, and is the owner's own text. */
class RosterError extends Error {}

/** The command in `argv`: `{ studio, window, debug }`; the window is `02:00-07:00` unless given. */
function parseCommand(argv) {
  let parsed;
  try {
    parsed = parseArgs({ args: argv, allowPositionals: true, options: { studio: { type: 'string' }, window: { type: 'string' }, debug: { type: 'boolean' } } });
  } catch (error) {
    throw new UsageError(error.message);
  }
  const { values, positionals } = parsed;
  if (positionals.length > 0) throw new UsageError(`Unexpected argument: ${positionals[0]}`);
  let window = DEFAULT_WINDOW;
  if (values.window !== undefined) {
    try {
      window = parseWindow(values.window);
    } catch (error) {
      throw new UsageError(error.message);
    }
  }
  return { studio: values.studio, window, debug: values.debug === true };
}

/** Print what a step did: `<state> <folder>`, and for a failed job its category and the receipt that holds the reason. */
function report({ state, folder, job }, stdout) {
  stdout.write(`${state} ${folder}\n`);
  if (state === 'failed') stdout.write(`category: ${job.category}\nreceipt: ${path.join(folder, 'job.json')}\n`);
}

/** The employees of the roster; a roster that cannot be read is a `RosterError`. */
async function employeesOf(studioDir) {
  try {
    return await readRoster(studioDir);
  } catch (error) {
    throw new RosterError(error?.message ?? String(error), { cause: error });
  }
}

/** `progress.folder` is the job folder a step is working on, for the report of an error nobody expected. */
async function run({ studio, window }, deps, stdout, progress) {
  const clock = deps.now ?? (() => new Date());
  const at = clock();
  const root = deps.root ?? await repoRoot(process.cwd());
  const studioDir = await resolveStudioDir({ studio: studio === undefined ? undefined : path.resolve(studio), root });
  const worktrees = (await employeesOf(studioDir)).map(employee => path.resolve(root, employee.worktree));
  const comfy = { url: DEFAULT_COMFY_URL, now: () => clock().getTime(), ...deps.comfy };

  const running = await runningJob(worktrees);
  if (running !== null) {
    progress.folder = running;
    report(await checkJob(running, comfy), stdout);
    return;
  }
  if (!inWindow(at, window)) {
    stdout.write(`outside window, next start ${nextWindowStart(at, window).toISOString()}\n`);
    return;
  }
  const folder = await nextJob(worktrees);
  if (folder === null) {
    stdout.write('queue empty\n');
    return;
  }
  progress.folder = folder;
  report(await submitJob(folder, comfy), stdout);
}

/**
 * What goes to stderr for `error`. A mistake in the command line gets the usage, and an error the night shift worded
 * itself (ComfyUI not running, a refused address, a missing roster) its message. Any other error may carry text from
 * ComfyUI, a request or the file system, so it gets fixed words, unless `debug` asks for the message.
 */
function describeError(error, { debug, folder }) {
  const message = error?.message ?? String(error);
  if (error instanceof UsageError) return `${message}\n${USAGE}\n`;
  if (error instanceof NightShiftError || error instanceof RosterError || debug) return `${message}\n`;
  return folder === null ? 'night shift error: rerun with --debug\n' : `night shift error: see ${path.join(folder, 'job.json')} or rerun with --debug\n`;
}

/**
 * Run the command in `argv` and return the exit code: 0 for a step that was taken, whatever came of the job, and for
 * a closed window or an empty queue; 1 with the reason on stderr when it could not work, for instance when ComfyUI is
 * not running (a job being checked stays running, a job to be submitted stays queued).
 * `deps` replaces what touches the outside world: `now()`, the repository `root`, `comfy` (see `submitJob`) and the
 * `stdout` and `stderr` to write to.
 */
export async function main(argv, deps = {}) {
  const { stdout = process.stdout, stderr = process.stderr } = deps;
  const progress = { folder: null };
  let debug = false;
  try {
    const command = parseCommand(argv);
    debug = command.debug;
    await run(command, deps, stdout, progress);
    return 0;
  } catch (error) {
    stderr.write(describeError(error, { debug, folder: progress.folder }));
    return 1;
  }
}

if (process.argv[1] !== undefined && samePath(process.argv[1], fileURLToPath(import.meta.url))) {
  process.exitCode = await main(process.argv.slice(2));
}
