import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

import { repoRoot, resolveStudioDir, samePath } from './studio/paths.mjs';
import { collectStatus, formatStatus, writeStatus } from './studio/status.mjs';

/**
 * Rewrite the Studio card's "Now" tab (`status` in `studio/config.json`, the Studio card's `now.md` by default) with what
 * each employee is doing. `--print` writes the Markdown to stdout instead. It only reads GitHub, the worktrees, the
 * transcripts' modification times, the night queue and the board. A Windows scheduled task runs it every 10 minutes.
 */

const USAGE = 'Usage: node scripts/studio-status.mjs [--studio <dir>] [--print]';

/**
 * Run with `argv` and return the exit code: 0 on success, 1 with the reason on stderr otherwise.
 * `deps` replaces what touches the outside world: `root`, `studioDir`, `home`, `now`, `git`, `gh`, `stdout`, `stderr`.
 */
export async function main(argv, deps = {}) {
  const { stdout = process.stdout, stderr = process.stderr } = deps;
  let values;
  try {
    ({ values } = parseArgs({ args: argv, options: { studio: { type: 'string' }, print: { type: 'boolean' } }, strict: true, allowPositionals: false }));
  } catch (error) {
    stderr.write(`${error.message}\n${USAGE}\n`);
    return 1;
  }
  try {
    const root = deps.root ?? await repoRoot(process.cwd());
    const studioDir = deps.studioDir ?? await resolveStudioDir({ studio: values.studio, root });
    const options = { root, studioDir, home: deps.home, now: deps.now, git: deps.git, gh: deps.gh };
    for (const key of Object.keys(options)) if (options[key] === undefined) delete options[key];
    if (values.print) stdout.write(formatStatus(await collectStatus(options)));
    else stdout.write(`Updated ${await writeStatus(options)}\n`);
    return 0;
  } catch (error) {
    stderr.write(`${error?.message ?? String(error)}\n`);
    return 1;
  }
}

if (process.argv[1] !== undefined && samePath(process.argv[1], fileURLToPath(import.meta.url))) {
  process.exitCode = await main(process.argv.slice(2));
}
