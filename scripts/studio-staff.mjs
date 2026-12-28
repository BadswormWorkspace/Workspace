import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

import { COUNTED_CLIS } from './studio/ledger.mjs';
import { repoRoot, resolveStudioDir, samePath } from './studio/paths.mjs';
import { fire, hire } from './studio/staff.mjs';

/**
 * The studio staff commands: `hire` creates an employee's desk, roster row, GitHub label and worktree;
 * `fire` dismisses an employee, keeping the desk, the record and the reason in `alumni/`.
 * Neither commits: the change is committed in the studio checkout, which both say at the end.
 */

const USAGE = [
  `Usage: node scripts/studio-staff.mjs [--studio <dir>] hire --name <name> --role <role> --cli <${[...COUNTED_CLIS].join('|')}> --model <model> [--base <ref>] [--predecessor <name>]`,
  '       node scripts/studio-staff.mjs [--studio <dir>] fire --name <name> --reason "<why>" [--abandon]',
].join('\n');
/** What a worktree starts from when `--base` is not given: the commit the primary checkout is on. */
const DEFAULT_BASE = 'HEAD';
const OPTIONS = {
  hire: { required: ['name', 'role', 'cli', 'model'], optional: ['base', 'predecessor'] },
  fire: { required: ['name', 'reason'], optional: ['abandon'] },
};

/** A mistake in the command line: reported with the usage. */
class UsageError extends Error {}

/** The command in `argv`: `{ studio, command: 'hire'|'fire', values }`, where `values` holds only the flags that command takes. */
function parseCommand(argv) {
  let parsed;
  try {
    parsed = parseArgs({
      args: argv,
      allowPositionals: true,
      options: {
        studio: { type: 'string' },
        name: { type: 'string' },
        role: { type: 'string' },
        cli: { type: 'string' },
        model: { type: 'string' },
        base: { type: 'string' },
        predecessor: { type: 'string' },
        reason: { type: 'string' },
        abandon: { type: 'boolean' },
      },
    });
  } catch (error) {
    throw new UsageError(error.message);
  }
  const { values, positionals } = parsed;
  const [command, ...extra] = positionals;
  if (command === undefined) throw new UsageError('Choose hire or fire.');
  if (!Object.hasOwn(OPTIONS, command)) throw new UsageError(`Unknown command: ${command}`);
  if (extra.length > 0) throw new UsageError(`Unexpected argument: ${extra[0]}`);

  const { required, optional } = OPTIONS[command];
  for (const flag of required) {
    if (values[flag] === undefined) throw new UsageError(`${command} needs --${flag}.`);
  }
  if (command === 'hire' && !COUNTED_CLIS.has(values.cli)) {
    throw new UsageError(`--cli must be one of ${[...COUNTED_CLIS].join(', ')}, the CLIs whose tokens the ledger counts; got: ${values.cli}`);
  }
  const allowed = new Set(['studio', ...required, ...optional]);
  for (const flag of Object.keys(values)) {
    if (!allowed.has(flag)) throw new UsageError(`--${flag} does not go with ${command}.`);
  }
  const { studio, ...rest } = values;
  return { studio, command, values: rest };
}

async function run({ studio, command, values }, deps) {
  const root = deps.root ?? await repoRoot(process.cwd());
  const studioDir = await resolveStudioDir({ studio: studio === undefined ? undefined : path.resolve(studio), root });
  if (command === 'hire') {
    await hire({ studioDir, root, ...values, base: values.base ?? DEFAULT_BASE }, deps);
  } else {
    const canonicalStudioDir = deps.canonicalStudioDir ?? await resolveStudioDir({ root });
    await fire({ studioDir, root, ...values, abandon: values.abandon === true, canonicalStudioDir }, deps);
  }
}

/**
 * Run the command in `argv` and return the exit code: 0 on success, 1 with the reason on stderr otherwise.
 * `deps` replaces what touches the outside world: `git`, `gh`, `today`, the ledger readers
 * (`readClaudeUsage`, `readCodexUsage`, `readReceipts`), the repository `root` and the `stdout` and `stderr` to write to.
 */
export async function main(argv, deps = {}) {
  const { stderr = process.stderr } = deps;
  try {
    await run(parseCommand(argv), deps);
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
