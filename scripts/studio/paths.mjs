import { execFile } from 'node:child_process';
import { access } from 'node:fs/promises';
import path from 'node:path';
import { promisify } from 'node:util';

const run = promisify(execFile);

/** Compare two paths the way the platform's file system does. */
export function samePath(a, b, platform = process.platform) {
  const flavour = platform === 'win32' ? path.win32 : path.posix;
  return normalise(a, flavour, platform) === normalise(b, flavour, platform);
}

/** Whether `child` is `parent` or lies below it, compared the way the platform's file system does. */
export function isInside(child, parent, platform = process.platform) {
  if (samePath(child, parent, platform)) return true;
  const flavour = platform === 'win32' ? path.win32 : path.posix;
  const relative = flavour.relative(parent, child);
  // `..cache` is a folder name; only `..` as a whole segment leaves the parent. A different drive comes back absolute.
  return relative !== '' && relative !== '..' && !relative.startsWith(`..${flavour.sep}`) && !flavour.isAbsolute(relative);
}

function normalise(value, flavour, platform) {
  const resolved = flavour.resolve(value);
  const root = flavour.parse(resolved).root;
  const trimmed = resolved.length > root.length ? resolved.replace(/[\\/]+$/, '') : resolved;
  return platform === 'win32' ? trimmed.toLowerCase() : trimmed;
}

/** The folder where Claude Code keeps the transcripts of `cwd`. */
export function claudeProjectDir(home, cwd) {
  return path.join(home, 'projects', cwd.replace(/[^A-Za-z0-9]/g, '-'));
}

/** The primary checkout that owns the git directory, also from a linked worktree. */
export async function repoRoot(cwd) {
  const { stdout } = await run('git', ['rev-parse', '--path-format=absolute', '--git-common-dir'], { cwd });
  return path.resolve(path.dirname(stdout.trim()));
}

/** The studio folder: an explicit one, the studio worktree when it exists, else the repository's own. */
export async function resolveStudioDir({ studio, root }) {
  if (studio) return studio;
  const worktreeStudio = path.join(root, '.claude', 'worktrees', 'studio', 'studio');
  const present = await access(worktreeStudio).then(() => true, () => false);
  return present ? worktreeStudio : path.join(root, 'studio');
}
