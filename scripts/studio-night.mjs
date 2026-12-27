import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

import { DEFAULT_COMFY_URL, DEFAULT_WINDOW, inWindow, nextJob, nextWindowStart, parseWindow, runJob } from './studio/night.mjs';
import { repoRoot, resolveStudioDir, samePath } from './studio/paths.mjs';
import { parseRoster } from './studio/roster.mjs';

/**
 * The night shift command: run the next queued local generation job through ComfyUI, if the time is inside the window.
 * One job per run. The session started with `/loop` (see `studio/night-shift.md`) calls it again until the queue is empty.
 * Outside the window it does nothing and does not contact ComfyUI.
 */

const USAGE = 'Usage: node scripts/studio-night.mjs [--studio <dir>] [--window HH:MM-HH:MM]';

/** A mistake in the command line: reported with the usage. */
class UsageError extends Error {}

/** The command in `argv`: `{ studio, window }`; the window is `02:00-07:00` unless given. */
function parseCommand(argv) {
  let parsed;
  try {
    parsed = parseArgs({ args: argv, allowPositionals: true, options: { studio: { type: 'string' }, window: { type: 'string' } } });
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
  return { studio: values.studio, window };
}

/** The employees of `<studio>/roster.md`; an empty roster is fine, a missing one is not. */
async function readRoster(studioDir) {
  const file = path.join(studioDir, 'roster.md');
  let markdown;
  try {
    markdown = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') throw new Error(`No roster at ${file}.`);
    throw error;
  }
  return parseRoster(markdown);
}

async function run({ studio, window }, deps, stdout) {
  const at = (deps.now ?? (() => new Date()))();
  if (!inWindow(at, window)) {
    stdout.write(`outside window, next start ${nextWindowStart(at, window).toISOString()}\n`);
    return;
  }
  const root = deps.root ?? await repoRoot(process.cwd());
  const studioDir = await resolveStudioDir({ studio: studio === undefined ? undefined : path.resolve(studio), root });
  const worktrees = (await readRoster(studioDir)).map(employee => path.resolve(root, employee.worktree));

  const folder = await nextJob(worktrees);
  if (folder === null) {
    stdout.write('queue empty\n');
    return;
  }
  const job = await runJob(folder, { url: DEFAULT_COMFY_URL, ...deps.comfy });
  stdout.write(`job ${job.status}: ${folder}\n`);
  if (job.status === 'failed') stdout.write(`reason: ${job.error}\n`);
}

/**
 * Run the command in `argv` and return the exit code: 0 when it ran a job (whatever came of it), found the queue
 * empty or the window closed; 1 with the reason on stderr when it could not work, for instance when ComfyUI is not running.
 * `deps` replaces what touches the outside world: `now()`, the repository `root`, `comfy` (see `runJob`) and the
 * `stdout` and `stderr` to write to.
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
