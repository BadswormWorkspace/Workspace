// Says whether a run of the checks may take the short path: `scope=documents`
// only for a pull request that is known to change nothing but documents, and
// `scope=full` for everything else, whatever cannot be read included.
// checks.yml runs it on the merge commit GitHub makes of the pull request.
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

/** Long-lived branches. Against any other base the diff may hide code that is not checked yet. */
const INTEGRATION = /^(?:main|studio|concept\/.+)$/;
/** Markdown that tells agents what to do is configuration. */
const INSTRUCTIONS = new Set(['agents.md', 'claude.md', 'gemini.md', 'skill.md']);
/** An ordinary file, or none: Git's modes before an addition and after a deletion. */
const PLAIN = new Set(['100644', '000000']);

/** Markdown under docs/ or projects/. No check of the full run reads these files. */
export function isDocument(name) {
  if (typeof name !== 'string' || name.includes('\\')) return false;
  const parts = name.split('/');
  return ['docs', 'projects'].includes(parts[0]) && parts.length > 1 && !parts.some(part => part === '' || part.startsWith('.'))
    && name.endsWith('.md') && !INSTRUCTIONS.has(parts.at(-1).toLowerCase());
}

/** Reads `git diff --raw -z --no-renames`. A rename is a deletion and an addition there, so both names count. */
export function readChanges(raw) {
  if (raw === '') return [];
  const fields = raw.split('\0');
  if (fields.pop() !== '' || fields.length % 2) throw new Error('the list of changes is cut short');
  const changes = [];
  for (let i = 0; i < fields.length; i += 2) {
    const [, before, after] = /^:(\d{6}) (\d{6}) [0-9a-f]+ [0-9a-f]+ [ADMTU]$/.exec(fields[i]) ?? [];
    if (!before || !fields[i + 1]) throw new Error(`not a change: ${JSON.stringify(fields[i])}`);
    changes.push({ path: fields[i + 1], before, after });
  }
  return changes;
}

/** `merges`: whether the commit checked out is the merge of this pull request's head. */
export function scopeOf({ event, base, merges }, changes) {
  const full = reason => ({ scope: 'full', reason });
  if (event !== 'pull_request') return full(`the event is ${event || 'unknown'}`);
  if (!INTEGRATION.test(base ?? '')) return full(`the base is ${base || 'unknown'}`);
  if (!merges) return full('the commit is not the merge of this pull request');
  if (!changes.length) return full('no change was found');
  const other = changes.find(change => !isDocument(change.path) || !PLAIN.has(change.before) || !PLAIN.has(change.after));
  return other ? full(`not a document: ${JSON.stringify(other.path)}`) : { scope: 'documents', reason: 'documents only' };
}

function classify() {
  const git = (...args) => execFileSync('git', args, { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'pipe'] });
  const event = process.env.GITHUB_EVENT_NAME;
  if (event !== 'pull_request') return scopeOf({ event }, []);
  const { pull_request: { head, base } } = JSON.parse(readFileSync(process.env.GITHUB_EVENT_PATH, 'utf8'));
  const parents = git('rev-list', '--parents', '-n', '1', 'HEAD').trim().split(' ').slice(1);
  const merges = parents.length === 2 && parents[1] === head.sha;
  // Against the base's side of the merge: what this pull request would change there.
  const changes = merges ? readChanges(git('diff', '--raw', '-z', '--no-renames', '--no-abbrev', parents[0], 'HEAD')) : [];
  return scopeOf({ event, base: base.ref, merges }, changes);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  let result;
  try { result = classify(); } catch (error) { result = { scope: 'full', reason: `it could not be worked out: ${error.message}` }; }
  console.error(`Checks: ${result.scope}, ${result.reason}`);
  console.log(`scope=${result.scope}`);
}
