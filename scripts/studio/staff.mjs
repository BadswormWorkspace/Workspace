import { execFile } from 'node:child_process';
import { access, mkdir, readFile, realpath, rename, rm, writeFile } from 'node:fs/promises';
import path from 'node:path';

import { ledgerOf, readersFrom } from '../studio-ledger.mjs';
import { fetchIssues, fetchPulls } from './github.mjs';
import { lockRecord, summaryLine } from './ledger.mjs';
import { isInside, samePath } from './paths.mjs';
import { loadPrices } from './prices.mjs';
import { EMPLOYEE_NAME, formatRoster, parseRoster, readRole } from './roster.mjs';

/**
 * Hiring and firing: the commands that create an employee's desk, roster row, GitHub label and worktree,
 * and that dismiss an employee while keeping the evidence. Neither commits: the producer commits the
 * change in the studio checkout, which is what both print at the end.
 *
 * `deps` replaces what touches the outside world: `git(args)` and `gh(args)`, which run the command and return
 * what it printed as text, `today()`, the day as YYYY-MM-DD, the `stdout` to write to, and for `fire` also the
 * ledger readers (`readClaudeUsage`, `readCodexUsage`, `readReceipts`).
 */

/** Most output `git` or `gh` may print before it is stopped. */
const MAX_OUTPUT = 128 * 1024 * 1024;
/** How many lines of what a refusal found are shown. */
const PREVIEW_LINES = 10;

/** A command runner: `run(args)` is what `file` prints on stdout. `file` runs without a shell, so no argument is ever split or expanded. */
function runner(file) {
  return args => new Promise((resolve, reject) => {
    execFile(file, args, { encoding: 'utf8', maxBuffer: MAX_OUTPUT, windowsHide: true }, (error, stdout, stderr) => {
      if (error) {
        const words = args[0] === '-C' ? args.slice(2, 4) : args.slice(0, 2);
        reject(new Error(`${file} ${words.join(' ')} failed: ${(typeof stderr === 'string' && stderr.trim()) || error.message}`, { cause: error }));
        return;
      }
      resolve(stdout);
    });
  });
}

const runGit = runner('git');
const runGhText = runner('gh');

/** Today as the owner's calendar has it, as YYYY-MM-DD. */
function localDay() {
  const now = new Date();
  const two = value => String(value).padStart(2, '0');
  return `${now.getFullYear()}-${two(now.getMonth() + 1)}-${two(now.getDate())}`;
}

const exists = file => access(file).then(() => true, () => false);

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

function requireName(name) {
  if (typeof name !== 'string' || !EMPLOYEE_NAME.test(name)) {
    throw new Error(`${JSON.stringify(name)} is not a valid employee name: use 2 to 32 lower-case letters, digits or "-", starting with a letter.`);
  }
}

/** A name the studio keeps for itself: `.claude/worktrees/studio` is the studio checkout, which no employee may own. */
const RESERVED_NAMES = new Set(['studio']);

/** The worktree of an employee as the roster stores it: relative to the repository root, with forward slashes. */
const worktreeOf = name => `.claude/worktrees/${name}`;

/** A name is free when no current employee, desk or alumnus has it. */
async function requireFreeName(name, studioDir, employees) {
  if (employees.some(employee => employee.name === name)) throw new Error(`${name} is already a current employee: the roster has that name.`);
  if (await exists(path.join(studioDir, 'staff', name))) throw new Error(`${name} already has a desk in ${path.join(studioDir, 'staff')}.`);
  if (await exists(path.join(studioDir, 'alumni', name))) throw new Error(`${name} is an alumnus (${path.join(studioDir, 'alumni', name)}): a name is never reused.`);
}

/** The warning a replacement's `role.md` carries about the employee it replaces. */
const predecessorSection = predecessor => `
## Predecessor

You replace ${predecessor}, who was dismissed. Read
[the dismissal](../../alumni/${predecessor}/dismissal.md) and
[the record](../../alumni/${predecessor}/record.lock) before you start, and do
not repeat what led to it. Its \`memory.md\` was not passed on.
`;

/**
 * Hire an employee: validate everything, then create the GitHub label and the worktree (detached at `base`),
 * then the desk (`role.md` from the template, an empty `memory.md`) and the roster row.
 * A replacement (`predecessor`, an alumnus) gets a link to the predecessor's dismissal and record, never its memory.
 */
export async function hire({ studioDir, root, name, role, cli, model, base, predecessor = null }, deps = {}) {
  const { git = runGit, gh = runGhText, today = localDay, stdout = process.stdout } = deps;
  requireName(name);
  if (RESERVED_NAMES.has(name)) throw new Error(`${name} is a reserved name: ${worktreeOf(name)} is the studio checkout.`);
  if (predecessor !== null) requireName(predecessor);
  if (typeof base !== 'string' || base.trim() === '' || base.startsWith('-')) throw new Error(`The base must be a branch or commit to start the worktree from, got: ${JSON.stringify(base)}`);

  const template = await readRole(studioDir, role);
  const employees = await readRoster(studioDir);
  await requireFreeName(name, studioDir, employees);
  if (predecessor !== null && !(await exists(path.join(studioDir, 'alumni', predecessor, 'dismissal.md')))) {
    throw new Error(`${predecessor} is not in the alumni: ${path.join(studioDir, 'alumni', predecessor, 'dismissal.md')} does not exist.`);
  }
  const row = { name, role, cli, model, hired: today(), worktree: worktreeOf(name), predecessor };
  const roster = formatRoster([...employees, row]); // refuses a missing or unwritable value before anything is created

  const desk = path.join(studioDir, 'staff', name);
  const worktree = path.resolve(root, row.worktree);
  if (await exists(worktree)) throw new Error(`${worktree} already exists: remove or rename that folder, or choose another name.`);
  await gh(['label', 'create', `staff:${name}`, '--force']);
  await git(['-C', root, 'worktree', 'add', '--detach', row.worktree, base]);
  try {
    await mkdir(desk, { recursive: true });
    await writeFile(path.join(desk, 'role.md'), predecessor === null ? template.text : `${template.text.replace(/\s*$/, '\n')}${predecessorSection(predecessor)}`);
    await writeFile(path.join(desk, 'memory.md'), '');
    await writeFile(path.join(studioDir, 'roster.md'), roster);
  } catch (error) {
    // a hire is all or nothing; a clean-up that fails must not hide why the hire did
    await git(['-C', root, 'worktree', 'remove', '--force', worktree]).catch(() => {});
    await rm(desk, { recursive: true, force: true }).catch(() => {});
    throw error;
  }

  stdout.write(`Hired ${name} as ${role} (${cli}, ${model}).\n`);
  stdout.write(`Desk: ${desk}\nWorktree: ${worktree} (detached at ${base})\nLabel: staff:${name}\n`);
  stdout.write(`Commit the change in the studio checkout: ${studioDir}\n`);
}

/** The first lines of `lines`, indented, with a note when more were left out. */
function preview(lines) {
  const all = lines.trim().split(/\r?\n/);
  const shown = all.slice(0, PREVIEW_LINES).map(line => `  ${line}`);
  if (all.length > PREVIEW_LINES) shown.push('  …');
  return shown.join('\n');
}

/**
 * Whether `worktree` is a git worktree of its own: git, asked from inside it, names it as the top of its working tree.
 * A folder with no `.git` of its own is answered by the repository above it, and `git worktree remove` or a status
 * run there would concern that repository, not this folder.
 */
async function isWorktree(worktree, git) {
  let top;
  try {
    top = (await git(['-C', worktree, 'rev-parse', '--show-toplevel'])).trim();
  } catch {
    return false;
  }
  if (top === '') return false;
  if (samePath(top, worktree)) return true;
  const real = file => realpath(file).catch(() => null); // a link or a short Windows name may spell the same folder differently
  const [there, here] = await Promise.all([real(top), real(worktree)]);
  return there !== null && here !== null && samePath(there, here);
}

/** The lines `git` printed, without blanks. */
const linesOf = printed => printed.split(/\r?\n/).map(line => line.trim()).filter(line => line !== '');

/**
 * Throw unless the worktree can be removed without losing work: nothing uncommitted, and no commit that no remote has in
 * the current checkout (a branch or a detached HEAD) or on a local branch named for one of the employee's `issues`
 * (`<issue-number>-<slug>`). Branches that belong to nobody here, such as the primary checkout's, are none of its business.
 */
async function requireNothingToLose(name, worktree, git, issues) {
  const found = [];
  const uncommitted = await git(['-C', worktree, 'status', '--porcelain']);
  if (uncommitted.trim() !== '') found.push(`uncommitted changes:\n${preview(uncommitted)}`);
  const current = await git(['-C', worktree, 'log', 'HEAD', '--not', '--remotes', '--oneline']);
  if (current.trim() !== '') found.push(`commits that no remote has, in the current checkout:\n${preview(current)}`);
  if (issues.length > 0) {
    const patterns = issues.map(issue => `refs/heads/${issue.number}-*`);
    // the full ref names the branch for certain: a file called like it would make `log <branch>` ambiguous
    for (const ref of linesOf(await git(['-C', worktree, 'for-each-ref', '--format=%(refname)', ...patterns]))) {
      const commits = await git(['-C', worktree, 'log', ref, '--not', '--remotes', '--oneline']);
      if (commits.trim() !== '') found.push(`commits that no remote has, on the branch ${ref.replace(/^refs\/heads\//, '')}:\n${preview(commits)}`);
    }
  }
  if (found.length > 0) {
    throw new Error(`Cannot dismiss ${name}: the worktree ${worktree} has ${found.join('\nand ')}\nPush or commit them, or run again with --abandon to discard them.`);
  }
}

/** What `gh` prints for `args` as JSON, the way `fetchIssues` and `fetchPulls` expect it. */
const asJson = gh => async args => {
  const printed = await gh(args);
  try {
    return JSON.parse(printed);
  } catch {
    throw new Error(`gh ${args.slice(0, 2).join(' ')} printed output that is not JSON`);
  }
};

function dismissal({ employee, reason, day, ledger }) {
  return [
    `# Dismissal of ${employee.name}`,
    '',
    `- Date: ${day}`,
    `- Role: ${employee.role} (${employee.cli}, ${employee.model})`,
    `- Hired: ${employee.hired}`,
    `- Summary: ${summaryLine(ledger)}`,
    '',
    '## Reason',
    '',
    reason,
    '',
    'The record as it stood on that day is kept in [record.lock](record.lock).',
    '',
  ].join('\n');
}

/**
 * Dismiss an employee and keep the evidence. Everything that can fail on the outside (the issues, the worktree checks,
 * the ledger, the open issues) is done before anything is changed. Then the desk moves unchanged to `alumni/<name>/`, with
 * `record.lock` (the ledger at that time) and `dismissal.md`, the roster row goes, and last the worktree is removed.
 * Unless `abandon`, uncommitted changes or commits no remote has, in the worktree's checkout or on a branch of the
 * employee's issues, refuse the dismissal. Nothing lets it remove the studio checkout: it refuses when the studio folder
 * lies inside the worktree, and it removes a folder only when git itself says that folder is a worktree.
 */
export async function fire({ studioDir, root, name, reason, abandon = false }, deps = {}) {
  const { git = runGit, gh = runGhText, today = localDay, stdout = process.stdout } = deps;
  const why = typeof reason === 'string' ? reason.trim() : '';
  if (why === '') throw new Error('A dismissal needs a reason: say why the employee is dismissed.');
  requireName(name);

  const employees = await readRoster(studioDir);
  const employee = employees.find(candidate => candidate.name === name);
  if (employee === undefined) throw new Error(`${name} is not on the roster.`);
  const desk = path.join(studioDir, 'staff', name);
  const alumnus = path.join(studioDir, 'alumni', name);
  if (!(await exists(desk))) throw new Error(`${name} has no desk: ${desk} does not exist.`);
  if (await exists(alumnus)) throw new Error(`${name} is already an alumnus: ${alumnus} exists.`);
  const worktree = path.resolve(root, employee.worktree);
  if (!samePath(worktree, path.resolve(root, worktreeOf(name)))) {
    throw new Error(`The roster gives ${name} the worktree ${employee.worktree}; only ${worktreeOf(name)} is removed with an employee.`);
  }
  if (isInside(path.resolve(studioDir), worktree)) {
    throw new Error(`The studio folder ${studioDir} lies inside the worktree ${worktree} of ${name}: dismissing ${name} would remove the studio checkout.`);
  }
  const roster = formatRoster(employees.filter(candidate => candidate !== employee));

  const json = asJson(gh);
  const [pulls, issues, prices] = await Promise.all([fetchPulls(json), fetchIssues(name, json), loadPrices(path.join(studioDir, 'prices.json'))]);
  const present = await exists(worktree);
  let removable = false; // there is a worktree, and git agrees that it is one
  if (!present) {
    stdout.write(`The worktree ${worktree} is already gone: skipping the checks and the removal.\n`);
  } else if (await isWorktree(worktree, git)) {
    removable = true;
    if (!abandon) await requireNothingToLose(name, worktree, git, issues);
  } else if (abandon) {
    stdout.write(`${worktree} is not a git worktree: skipping the checks and the removal. Remove the folder by hand if it should go.\n`);
  } else {
    throw new Error(`Cannot dismiss ${name}: ${worktree} is not a git worktree, so nothing there can be checked or removed.\nLook at the folder, or run again with --abandon to dismiss ${name} and leave it where it is.`);
  }
  const ledger = await ledgerOf(employee, { studioDir, root, prices, pulls, issues, readers: readersFrom(deps) });
  const open = (await gh(['issue', 'list', '--label', `staff:${name}`, '--state', 'open'])).trim();

  await mkdir(path.dirname(alumnus), { recursive: true });
  await rename(desk, alumnus);
  await writeFile(path.join(alumnus, 'record.lock'), `${JSON.stringify(lockRecord(ledger), null, 2)}\n`);
  await rm(path.join(alumnus, 'record.md'), { force: true }); // generated, and only Git-ignored under staff/
  await writeFile(path.join(alumnus, 'dismissal.md'), dismissal({ employee, reason: why, day: today(), ledger }));
  await writeFile(path.join(studioDir, 'roster.md'), roster);

  if (removable) {
    const removal = ['-C', root, 'worktree', 'remove', ...(abandon ? ['--force'] : []), worktree];
    try {
      await git(removal);
    } catch (error) {
      throw new Error(`${name} is dismissed (desk moved, roster row removed) but the worktree was not removed: ${error.message}\nRemove it with: git ${removal.join(' ')}\nThen commit the change in the studio checkout: ${studioDir}`, { cause: error });
    }
  }

  stdout.write(`Dismissed ${name}. The desk is now ${alumnus}.\n`);
  stdout.write(open === '' ? `No open issues are labelled staff:${name}.\n` : `Open issues labelled staff:${name}, to reassign:\n${open}\n`);
  stdout.write(`Commit the change in the studio checkout: ${studioDir}\n`);
}
