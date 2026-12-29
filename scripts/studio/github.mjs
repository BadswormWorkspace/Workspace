import { execFile } from 'node:child_process';

import { DEFAULT_ACCEPTED_BASES } from './config.mjs';
import { text } from './fs.mjs';

/** Most output `gh` may print before it is stopped: a thousand pull requests with their comments is far past Node's 1 MiB default. */
const MAX_OUTPUT = 128 * 1024 * 1024;
const LIMIT = '1000';
const ISSUE_FIELDS = 'number,title,labels,state,stateReason,closedAt,url';
const PULL_FIELDS = 'number,headRefName,baseRefName,state,mergedAt,comments,url';

const SIZES = new Set(['S', 'M', 'L']);
const CLOSED = 'CLOSED';
const MERGED = 'MERGED';
/** A verdict QA leaves in a pull request comment, on a line of its own; the word must end there (`QA: approvedish` is no verdict). */
const QA_VERDICT = /^qa:\s*(approved|changes requested)\b/gim;

/**
 * What `gh <args>` prints, parsed as JSON. `gh` is run without a shell, so no argument is ever split or expanded.
 * A non-zero exit rejects with the error `gh` printed.
 */
export function runGh(args) {
  const command = `gh ${args.slice(0, 2).join(' ')}`;
  return new Promise((resolve, reject) => {
    execFile('gh', args, { encoding: 'utf8', maxBuffer: MAX_OUTPUT, windowsHide: true }, (error, stdout, stderr) => {
      if (error) {
        reject(new Error(`${command} failed: ${text(stderr)?.trim() || error.message}`, { cause: error }));
        return;
      }
      try {
        resolve(JSON.parse(stdout));
      } catch {
        reject(new Error(`${command} printed output that is not JSON`));
      }
    });
  });
}

/** The issue a branch named `<issue-number>-<slug>` belongs to; `null` for any other branch, or none. */
export function issueNumber(branch) {
  const match = /^(\d+)-/.exec(text(branch) ?? '');
  return match === null ? null : Number(match[1]);
}

/** `gh`'s answer as a list; anything else means `gh` did not do what was asked. */
function asList(answer, command) {
  if (!Array.isArray(answer)) throw new Error(`${command} did not return a list`);
  return answer;
}

/** The values of the labels that start with `prefix`, in label order, with the prefix cut off. */
function labelValues(labels, prefix) {
  const values = [];
  for (const label of Array.isArray(labels) ? labels : []) {
    const name = text(label?.name);
    if (name?.startsWith(prefix)) values.push(name.slice(prefix.length));
  }
  return values;
}

function toIssue(raw) {
  return {
    number: raw.number,
    title: text(raw.title) ?? '',
    url: text(raw.url),
    state: text(raw.state),
    stateReason: text(raw.stateReason) || null, // gh prints "" for an issue that is not closed
    closedAt: text(raw.closedAt),
    size: labelValues(raw.labels, 'size:').find(value => SIZES.has(value)) ?? null,
    game: labelValues(raw.labels, 'game:').find(value => value !== '') ?? null,
  };
}

/**
 * Every issue labelled `staff:<name>`, open or closed: `{ number, title, url, state, stateReason, closedAt, size, game }`.
 * `state` and `stateReason` are as `gh` prints them (`OPEN` or `CLOSED`, `COMPLETED` or `NOT_PLANNED`).
 * `size` is `S`, `M` or `L` from a `size:` label and `game` the slug of a `game:` label; each is `null` without its label.
 */
export async function fetchIssues(name, gh = runGh) {
  const answer = await gh(['issue', 'list', '--label', `staff:${name}`, '--state', 'all', '--limit', LIMIT, '--json', ISSUE_FIELDS]);
  return asList(answer, 'gh issue list').map(toIssue);
}

/** Every pull request of the repository, open, closed or merged, as `gh` prints it. */
export async function fetchPulls(gh = runGh) {
  const answer = await gh(['pr', 'list', '--state', 'all', '--limit', LIMIT, '--json', PULL_FIELDS]);
  return asList(answer, 'gh pr list');
}

const isMerged = pull => pull.state === MERGED || text(pull.mergedAt) !== null;
/**
 * Whether the owner's merge decided `pull`: it was merged, and into one of the `bases` the owner named as parents.
 * A merge anywhere else, into another issue branch or a scratch branch, can be done by the session itself and is no acceptance;
 * a pull request whose base is missing or unknown is not accepted either.
 */
const isAccepted = (pull, bases) => isMerged(pull) && bases.includes(text(pull.baseRefName));
const isClosedUnmerged = pull => pull.state === CLOSED && !isMerged(pull);

/** The verdict a comment ends with, lower-cased; `null` when it has none. */
function verdictOf(body) {
  const verdicts = [...(text(body) ?? '').matchAll(QA_VERDICT)];
  return verdicts.length === 0 ? null : verdicts.at(-1)[1].toLowerCase();
}

/** The latest QA verdict on `pulls`; of two posted at the same moment, the one met last wins. */
export function latestVerdict(pulls) {
  let latest = null;
  for (const pull of pulls) {
    for (const comment of Array.isArray(pull.comments) ? pull.comments : []) {
      const verdict = verdictOf(comment?.body);
      if (verdict === null) continue;
      const at = text(comment.createdAt) ?? '';
      if (latest === null || at >= latest.at) latest = { at, verdict };
    }
  }
  return latest?.verdict ?? null;
}

/**
 * What became of `issue`, judged by the pull requests whose branch starts with its number:
 * `accepted` when one was merged into one of `acceptedBases` (the branches the owner named, `["main"]` by default), else
 * `rejected` when the issue is closed, else `rework` when an attempt was closed unmerged, else `open`. `attempts` is the number of those pull requests;
 * `qa` is the latest `QA: approved` or `QA: changes requested` comment on them, `null` without one.
 */
export function issueOutcome(issue, pulls, acceptedBases = DEFAULT_ACCEPTED_BASES) {
  const own = pulls.filter(pull => issueNumber(pull.headRefName) === issue.number);
  const attempts = own.length;
  const qa = latestVerdict(own);
  if (own.some(pull => isAccepted(pull, acceptedBases))) return { outcome: 'accepted', attempts, qa };
  if (issue.state === CLOSED) return { outcome: 'rejected', attempts, qa };
  if (own.some(isClosedUnmerged)) return { outcome: 'rework', attempts, qa };
  return { outcome: 'open', attempts, qa };
}
