import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

import { checkPostingAs, list, post, setStatus } from './studio/board.mjs';
import { repoRoot, resolveStudioDir, samePath } from './studio/paths.mjs';

/**
 * The leadership board commands: `post` adds an entry to the Gallery card "Workspace - Company", `status` moves one of the
 * author's own entries to another status and `list` prints entries. The leads and the owner talk through the board;
 * measured work stays in GitHub issues. The card lives in the primary checkout's `workspace/`, whichever worktree the
 * command runs in.
 */

const USAGE = [
  'Usage: node scripts/studio-board.mjs post --as <name> --title "<title>" --body "<Markdown>" [--status idea|in-progress|review|done]',
  '       node scripts/studio-board.mjs status --as <name> --id <id> --to idea|in-progress|review|done',
  '       node scripts/studio-board.mjs [--studio <dir>] list [--status idea|in-progress|review|done]',
  'post and status read the roster only from the studio folder of the primary checkout: --studio is refused for them unless it names that folder.',
  'A value that starts with "-", such as a Markdown list, is written with an equals sign: --body="- first".',
  'list without --status prints the posts that are not done.',
].join('\n');
const OPTIONS = {
  post: { required: ['as', 'title', 'body'], optional: ['status'] },
  status: { required: ['as', 'id', 'to'], optional: [] },
  list: { required: [], optional: ['status'] },
};

/** A mistake in the command line: reported with the usage. */
class UsageError extends Error {}

/** The command in `argv`: `{ studio, command, values }`, where `values` holds only the flags that command takes. */
function parseCommand(argv) {
  let parsed;
  try {
    parsed = parseArgs({
      args: argv,
      allowPositionals: true,
      options: {
        studio: { type: 'string' },
        as: { type: 'string' },
        title: { type: 'string' },
        body: { type: 'string' },
        status: { type: 'string' },
        id: { type: 'string' },
        to: { type: 'string' },
      },
    });
  } catch (error) {
    throw new UsageError(error.message);
  }
  const { values, positionals } = parsed;
  const [command, ...extra] = positionals;
  if (command === undefined) throw new UsageError('Choose post, status or list.');
  if (!Object.hasOwn(OPTIONS, command)) throw new UsageError(`Unknown command: ${command}`);
  if (extra.length > 0) throw new UsageError(`Unexpected argument: ${extra[0]}`);

  const { required, optional } = OPTIONS[command];
  for (const flag of required) {
    if (values[flag] === undefined) throw new UsageError(`${command} needs --${flag}.`);
  }
  const allowed = new Set(['studio', ...required, ...optional]);
  for (const flag of Object.keys(values)) {
    if (!allowed.has(flag)) throw new UsageError(`--${flag} does not go with ${command}.`);
  }
  const { studio, ...rest } = values;
  return { studio, command, values: rest };
}

/** An entry as printed: a header line with its ID, status and title, then its body indented, so that no body line reads as a header. */
function describe({ id, title, body, status }) {
  const clean = value => value.replace(/[\u0000-\u0008\u000b-\u001f\u007f-\u009f]/g, '');
  const text = clean(body).trimEnd();
  const lines = text === '' ? [] : text.split('\n');
  return [`${id} [${status ?? '-'}] ${clean(title).replace(/\s+/g, ' ')}`, ...lines.map(line => `  ${line}`)].join('\n');
}

async function run({ studio, command, values }, deps) {
  const { stdout = process.stdout, stderr = process.stderr } = deps;
  const cwd = deps.cwd ?? process.cwd();
  const root = deps.root ?? await repoRoot(cwd);
  const canonical = deps.studioDir ?? await resolveStudioDir({ root });
  let studioDir = canonical;
  if (command === 'list') {
    if (studio !== undefined) studioDir = path.resolve(studio);
  } else if (studio !== undefined && !samePath(path.resolve(studio), canonical)) {
    // The roster decides who may post and where each employee works, so it comes only from the canonical studio folder.
    throw new Error(`${command} reads the roster only from ${canonical}, so --studio ${path.resolve(studio)} is refused.`);
  }
  const now = (deps.now ?? (() => new Date()))();
  if (command === 'post') {
    await checkPostingAs({ root, studioDir, author: values.as, cwd });
    const { id, warning } = await post({ root, studioDir, author: values.as, title: values.title, body: values.body, status: values.status, now });
    stdout.write(`posted ${id}\n`);
    if (warning) stderr.write(`${warning}\n`);
  } else if (command === 'status') {
    await checkPostingAs({ root, studioDir, author: values.as, cwd });
    const { id, status } = await setStatus({ root, studioDir, author: values.as, id: values.id, status: values.to, now });
    stdout.write(`${id} is now ${status}\n`);
  } else {
    const entries = (await list({ root, studioDir, status: values.status })).filter(entry => values.status !== undefined || entry.status !== 'done');
    stdout.write(entries.length === 0 ? 'No posts.\n' : `${entries.map(describe).join('\n\n')}\n`);
  }
}

/**
 * Run the command in `argv` and return the exit code: 0 on success, 1 with the reason on stderr otherwise.
 * `post` and `status` refuse `--as <name>` unless the command runs from that employee's own worktree (for `night-shift`:
 * from the studio checkout, outside every employee's worktree), see `checkPostingAs`; `status` also refuses a post that
 * is not that author's (the owner changes statuses in the app).
 * `post` and `status` read the roster and the place of the studio checkout only from the canonical studio folder
 * (`resolveStudioDir`); `--studio` is refused for them unless it names that folder, so a session cannot bring a roster of
 * its own. `list` takes any `--studio`.
 * `deps` replaces what touches the outside world: `now()`, the primary checkout's `root`, the canonical studio folder
 * `studioDir`, the working directory `cwd` and the `stdout` and `stderr` to write to.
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
