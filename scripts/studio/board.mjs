import { randomBytes } from 'node:crypto';
import { mkdir, open, readFile, rename, unlink } from 'node:fs/promises';
import path from 'node:path';

import { CARD_MAX_BYTES, CARD_MAX_ITEMS, cardStatuses, localCardPath, validateCard } from '../../desktop/service/card-schema.mjs';
import { isInside, samePath } from './paths.mjs';
import { EMPLOYEE_NAME, readRoster } from './roster.mjs';

/**
 * The leadership board: the entries of the Gallery card "Workspace - Company". The studio's leads and the owner talk
 * through them; GitHub issues stay the tracker for measured work. The card is the one the Mr. Mak app shows, in the
 * primary checkout's `workspace/` folder, so every write here keeps to the formats the app reads and writes: the card
 * as `mrmak-card` JSON that `validateCard` accepts, and `workspace.json` with only the entity's `updated` changed.
 */

/** What a title (with its author prefix) and a body may hold: the card format allows 200 and 40,000 characters. */
const TITLE_MAX = 200;
const BODY_MAX = 20_000;
/**
 * The one author that is not an employee: the night shift's morning report. The owner is never an author: the owner
 * answers by editing the card in the app, so a post that claims to come from the owner is a forgery.
 */
const NIGHT_SHIFT = 'night-shift';
const CARD_FILE = 'content.card.json';
const ARCHIVE_HEADER = '# Board archive\n\nEntries moved off the card "Workspace - Company" when it filled up, newest last.\n';
/** The fields of an entry that an archive keeps besides its ID, title, status and body; the card format allows no others. */
const KEPT_FIELDS = ['image', 'alt', 'prompt', 'url', 'linkLabel'];
/** How often a write starts again from a fresh read because another writer got in first. */
const ATTEMPTS = 6;
const FULL = 'Board is full and has no done entries';

/** Control characters other than the tab and the newline. */
const CONTROL = /[\u0000-\u0008\u000b-\u001f\u007f-\u009f]/g;
const cleaned = value => value.replace(CONTROL, '');
/**
 * Every kind of line break as `\n`: CRLF, a lone CR, and the Unicode line and paragraph separators. JavaScript's
 * multiline `^`, Markdown renderers and editors do not agree on what ends a line, so the archive allows only `\n`.
 */
const lineFeeds = value => value.replace(/\r\n|[\r\u2028\u2029]/g, '\n');

const two = value => String(value).padStart(2, '0');
/** The day as the owner's calendar has it, as YYYY-MM-DD: the form Mr. Mak writes in `updated`. */
const localDay = (date = new Date()) => `${date.getFullYear()}-${two(date.getMonth() + 1)}-${two(date.getDate())}`;

const sleep = milliseconds => new Promise(resolve => setTimeout(resolve, milliseconds));

/** `file` as text, or `null` when it is not there. */
async function readIfThere(file) {
  try {
    return await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') return null;
    throw error;
  }
}

/** `value` as JSON text in the layout of `source`: its indentation, line endings and final newline. */
function serialize(source, value) {
  const indent = /^([ \t]+)"/m.exec(source)?.[1] ?? '  ';
  const eol = source.includes('\r\n') ? '\r\n' : '\n';
  const body = JSON.stringify(value, null, indent).replaceAll('\n', eol);
  return /\n$/.test(source) || source === '' ? body + eol : body;
}

/**
 * Put `data` in place of `file` through a temporary file in the same folder and a rename, but only while the file
 * still holds `expected` (`null`: still missing). Returns false when another writer changed it first. The app writes
 * these files too, and a rename that Windows refuses for a moment (a reader or an indexer) is tried again.
 */
async function replaceIfUnchanged(file, expected, data) {
  const temp = `${file}.${randomBytes(5).toString('hex')}.tmp`;
  try {
    const handle = await open(temp, 'w', 0o600);
    try {
      await handle.writeFile(data);
      await handle.sync();
    } finally {
      await handle.close();
    }
    for (let attempt = 0; ; attempt += 1) {
      if (await readIfThere(file) !== expected) return false;
      try {
        await rename(temp, file);
        return true;
      } catch (error) {
        if (!['EPERM', 'EACCES', 'EBUSY'].includes(error.code) || attempt >= 5) throw error;
        await sleep(50 * 2 ** attempt);
      }
    }
  } finally {
    await unlink(temp).catch(() => {});
  }
}

/**
 * Change `file` with `update(source)`, which returns the new text, or `null` for no change. If the file changes between
 * the read and the replacement, `update` is called again with the new text. A missing file is an error unless `missingOk`
 * (then `update` gets an empty text).
 */
async function rewrite(file, update, { missingOk = false } = {}) {
  for (let attempt = 0; attempt < ATTEMPTS; attempt += 1) {
    const source = missingOk ? await readIfThere(file) : await readFile(file, 'utf8');
    const next = await update(source ?? '');
    if (next === null || await replaceIfUnchanged(file, source, next)) return;
  }
  throw new Error(`${path.basename(file)} keeps changing; try again.`);
}

/** The board settings in `<studioDir>/config.json`: `{ board: { entity, archive } }`. */
export async function readConfig(studioDir) {
  const file = path.join(studioDir, 'config.json');
  const source = await readIfThere(file);
  if (source === null) throw new Error(`No studio config at ${file}.`);
  let config;
  try {
    config = JSON.parse(source);
  } catch {
    throw new Error(`${file} is not valid JSON.`);
  }
  const { entity, archive } = config?.board ?? {};
  if (typeof entity !== 'string' || entity === '' || typeof archive !== 'string' || archive === '') {
    throw new Error(`${file} needs board.entity and board.archive as text.`);
  }
  if (!archivePath(studioDir, { board: { archive } })) throw new Error(`${file}: board.archive must be a file inside the studio folder.`);
  return { board: { entity, archive } };
}

/** Where the archive is: `board.archive` inside `studioDir`; `null` when it names a place outside it. */
function archivePath(studioDir, config) {
  const file = path.resolve(studioDir, config.board.archive);
  return path.isAbsolute(config.board.archive) || samePath(file, studioDir) || !isInside(file, studioDir) ? null : file;
}

/** The settings to use: the `config` given, else the studio's own. */
async function settingsFor({ config, studioDir }) {
  if (config !== undefined) return config;
  if (studioDir === undefined) throw new Error('The board needs a config or a studio folder.');
  return readConfig(studioDir);
}

const registryFile = root => path.join(root, 'workspace', 'workspace.json');

async function readRegistry(root) {
  const file = registryFile(root);
  const source = await readIfThere(file);
  if (source === null) throw new Error(`No workspace registry at ${file}.`);
  const registry = JSON.parse(source);
  if (!Array.isArray(registry?.entities)) throw new Error('Workspace registry is not ready.');
  return registry;
}

const missingCard = config => new Error(`Board card ${config.board.entity} not found in workspace.json`);

/** The card file of the board in the primary checkout `root`: `<root>/workspace/<folder>/content.card.json`. */
export async function boardPath(root, config) {
  const entity = (await readRegistry(root)).entities.find(item => item?.id === config.board.entity);
  if (!entity) throw missingCard(config);
  if (!localCardPath(entity.folder)) throw new Error(`Board card ${config.board.entity} has an unusable folder in workspace.json`);
  return path.join(root, 'workspace', entity.folder, CARD_FILE);
}

/** The card in `source`, as the editor would load it; `file` names it in a message. */
function parseCard(source, file) {
  let document;
  try {
    document = JSON.parse(source);
  } catch {
    throw new Error(`The board card ${file} is not valid JSON.`);
  }
  return document;
}

/**
 * Record that the board card changed today: only the entity's `updated` changes. The registry is written even when the
 * date already says today, because the app watches `workspace.json` and that write is what tells it the card changed.
 */
async function touchBoard(root, config, day) {
  await rewrite(registryFile(root), source => {
    const registry = JSON.parse(source);
    const entity = registry.entities.find(item => item?.id === config.board.entity);
    if (!entity) throw missingCard(config);
    entity.updated = day;
    return serialize(source, registry);
  });
}

function checkStatus(status) {
  if (!cardStatuses.includes(status)) throw new Error(`Unknown status: ${JSON.stringify(status)}. Use ${cardStatuses.join(', ')}.`);
}

/**
 * An author is a name on the roster or `night-shift`; never `owner`, whatever the roster says: the owner answers by editing
 * the card in the app, and a post or a status change under the owner's name would be a forgery.
 */
async function checkAuthor(studioDir, author) {
  if (author === 'owner') throw new Error('The owner is never an author of a board post: the owner answers by editing the card in the app.');
  const known = typeof author === 'string' && EMPLOYEE_NAME.test(author)
    && (author === NIGHT_SHIFT || (await readRoster(studioDir)).some(employee => employee.name === author));
  if (!known) throw new Error(`Author ${JSON.stringify(author)} is not on the roster. Use a name from studio/roster.md or night-shift.`);
}

/**
 * Refuse `author` unless `cwd` is where that author works, so that one session cannot post under another's name by
 * mistake or on purpose: an employee works in their own roster worktree (resolved against `root`), and the night shift
 * in the studio checkout but in no employee's worktree. An author that is not on the roster is left to `post`, which
 * refuses it. This is the CLI's check, not `post`'s, and it is a guard, not authentication: any session can change
 * directory, so a board label still proves nothing about who wrote the post.
 */
export async function checkPostingAs({ root, studioDir, author, cwd }) {
  const worktrees = (await readRoster(studioDir)).map(employee => ({ name: employee.name, dir: path.resolve(root, employee.worktree) }));
  let mine;
  if (author === NIGHT_SHIFT) {
    mine = isInside(path.resolve(cwd), path.dirname(path.resolve(studioDir))) && !worktrees.some(worktree => isInside(path.resolve(cwd), worktree.dir));
  } else {
    const own = worktrees.find(worktree => worktree.name === author);
    if (own === undefined) return;
    mine = isInside(path.resolve(cwd), own.dir);
  }
  if (!mine) throw new Error('You can post only as yourself.');
}

/** The title and body to store: control characters stripped, the title on one line, and both within their limits. */
function checkText({ author, title, body }) {
  if (typeof title !== 'string') throw new Error('Title must be text.');
  if (typeof body !== 'string') throw new Error('Body must be text.');
  const oneLine = cleaned(lineFeeds(title)).replace(/\s+/g, ' ').trim();
  if (oneLine === '') throw new Error('A post needs a title.');
  const prefix = `[${author}] `;
  if (title.length > TITLE_MAX || prefix.length + oneLine.length > TITLE_MAX) {
    throw new Error(`Title is too long: after the "${prefix.trim()}" prefix it may have ${TITLE_MAX - prefix.length} characters at most.`);
  }
  const text = cleaned(lineFeeds(body));
  if (text.length > BODY_MAX) throw new Error(`Body is ${text.length} characters; the limit is ${BODY_MAX}.`);
  return { title: `${prefix}${oneLine}`, body: text };
}

/** Whether `entry` is a post of `author`: its ID is `<YYYYMMDD>-<author>-<n>` and its title starts with `[<author>] `. */
function isAuthorsEntry(entry, author) {
  return typeof entry.id === 'string' && new RegExp(`^\\d{8}-${author}-\\d+$`).test(entry.id)
    && typeof entry.title === 'string' && entry.title.startsWith(`[${author}] `);
}

/** The number for the next ID of `author` on `stamp`: one more than the highest one used, in `ids` (card and archive). */
function nextNumber(ids, stamp, author) {
  const prefix = `${stamp}-${author}-`;
  let highest = 0;
  for (const id of ids) {
    const rest = typeof id === 'string' && id.startsWith(prefix) ? id.slice(prefix.length) : '';
    if (/^\d{1,9}$/.test(rest)) highest = Math.max(highest, Number(rest));
  }
  return highest + 1;
}

/**
 * A heading of the archive, alone on its line: an entry's ID (the card format's own ID pattern) after `## `, and
 * ` (revision <k>)` after it for a later version of the same entry. The first version has no revision.
 */
const HEADING = /^## ([A-Za-z0-9][A-Za-z0-9_-]{0,79})(?: \(revision ([2-9]|[1-9]\d{1,3})\))?$/;

/**
 * The sections of an archive, as `{ id, revision, body }`: a heading and the text under it, up to the next heading, with
 * the blank lines around it dropped. The archive is split on `\n` only, and each line is tested whole, so a line break
 * of another kind inside a quoted body can neither start a heading nor hide one. A `\r` before the `\n` (a file saved
 * with Windows line endings) is not part of the line.
 */
function archiveSections(archive) {
  const sections = [];
  for (const raw of archive.split('\n')) {
    const line = raw.replace(/\r$/, '');
    const heading = HEADING.exec(line);
    if (heading) sections.push({ id: heading[1], revision: Number(heading[2] ?? 1), lines: [] });
    else sections.at(-1)?.lines.push(line);
  }
  return sections.map(({ id, revision, lines }) => ({ id, revision, body: lines.join('\n').trim() }));
}

/** The IDs in an archive, one for each of its sections. */
const archivedIds = archive => archiveSections(archive).map(section => section.id);

/** What an archive holds under the heading of `entry`: its title and status, then its body quoted line by line, so that nothing in it can pass for a heading. */
function archiveBody(entry) {
  const quote = text => lineFeeds(text).split('\n').map(line => (line === '' ? '>' : `> ${line}`));
  const other = Object.fromEntries(KEPT_FIELDS.filter(field => entry[field] !== undefined).map(field => [field, entry[field]]));
  const lines = quote(entry.body ?? '');
  if (Object.keys(other).length > 0) lines.push('>', ...quote(`Other fields: ${JSON.stringify(other)}`));
  return `**${entry.title.replace(/\s+/g, ' ')}** (status: ${entry.status})\n\n${lines.join('\n')}`.trim();
}

/**
 * Add `entries` to the archive at `file`, after the ones it holds, then read the file back and check that it holds the
 * exact section of every one of them. An entry whose section is already there is not added again. An entry whose ID is
 * there with other content (the owner restored it to the card, edited it, and it is archived again) is added as a new
 * version under `## <id> (revision <k>)`, with `k` one more than the highest revision of that ID, so that the edit is not
 * lost and a number is never reused. It throws if a section is missing afterwards, so that the caller never takes an
 * entry off the card without the archive holding it.
 */
async function appendToArchive(file, entries) {
  await mkdir(path.dirname(file), { recursive: true });
  await rewrite(file, existing => {
    const sections = archiveSections(existing);
    const fresh = [];
    for (const entry of entries) {
      const body = archiveBody(entry);
      const versions = sections.filter(section => section.id === entry.id);
      if (versions.some(section => section.body === body)) continue;
      const revision = Math.max(0, ...versions.map(section => section.revision)) + 1;
      fresh.push(`\n## ${entry.id}${revision > 1 ? ` (revision ${revision})` : ''}\n\n${body}\n`);
    }
    if (fresh.length === 0) return null;
    return (existing === '' ? ARCHIVE_HEADER : existing.replace(/\n*$/, '\n')) + fresh.join('');
  }, { missingOk: true });
  const sections = archiveSections(await readIfThere(file) ?? '');
  const missing = entries.find(entry => !sections.some(section => section.id === entry.id && section.body === archiveBody(entry)));
  if (missing) throw new Error(`The archive does not hold ${missing.id} as it is on the card, so the card was left as it was.`);
}

/**
 * Add a post to the board card as `author` and return its ID: `{ id }`, plus `warning` when the post is in but the
 * card's date in `workspace.json` could not be refreshed. The entry is `{ id: '<YYYYMMDD>-<author>-<n>', title:
 * '[<author>] <title>', body, status }`; `n` is one more than the highest one that author used that day, in the card or
 * in the archive, so that an ID is never used twice. When the card would pass its entry limit or its size limit, the
 * oldest `done` entries move to the archive; with none to move, the post fails and nothing is written.
 * The order is what keeps an entry from being lost: the archive is written first and read back, and only then is the
 * card replaced. A failure in between (the card changed meanwhile, the rename failed) can leave an entry in both
 * places, and a retry does not add it to the archive twice, but an entry can never be in neither.
 * `config` defaults to `<studioDir>/config.json`, `now` to the current time.
 */
export async function post({ root, studioDir, config, author, title, body, status = 'review', now = new Date() }) {
  if (studioDir === undefined) throw new Error('post needs studioDir, the studio folder that holds the roster and the archive.');
  const settings = await settingsFor({ config, studioDir });
  await checkAuthor(studioDir, author);
  checkStatus(status);
  const text = checkText({ author, title, body });
  const day = localDay(now);
  const stamp = day.replaceAll('-', '');
  const file = await boardPath(root, settings);
  const archive = archivePath(studioDir, settings);
  if (archive === null) throw new Error('board.archive must be a file inside the studio folder.');

  let id;
  await rewrite(file, async source => {
    const document = validateCard(parseCard(source, file));
    const existing = document.items;
    id = `${stamp}-${author}-${nextNumber([...existing.map(item => item?.id), ...archivedIds(await readIfThere(archive) ?? '')], stamp, author)}`;
    const entry = { id, title: text.title, body: text.body, status };
    const kept = [...existing];
    const moved = [];
    const candidate = () => ({ ...document, items: [...kept, entry] });
    // The app refuses a card over its byte limit, measured on its own two-space JSON; the file written must fit as well.
    const tooBig = () => kept.length + 1 > CARD_MAX_ITEMS
      || Buffer.byteLength(`${JSON.stringify(candidate(), null, 2)}\n`) > CARD_MAX_BYTES
      || Buffer.byteLength(serialize(source, candidate())) > CARD_MAX_BYTES;
    while (tooBig()) {
      const at = kept.findIndex(item => item?.status === 'done');
      if (at < 0) throw new Error(FULL);
      moved.push(...kept.splice(at, 1));
    }
    const next = validateCard(candidate());
    if (moved.length > 0) await appendToArchive(archive, moved); // before the card is replaced, never after
    return serialize(source, next);
  });

  try {
    await touchBoard(root, settings, day);
  } catch (error) {
    return { id, warning: `The post ${id} is on the card, but its date in workspace.json could not be refreshed: ${error.message}` };
  }
  return { id };
}

/**
 * Give the entry `id` a new `status`, and return `{ id, status }`. Only the author of a post may do it: `author` must be on
 * the roster or `night-shift`, and the entry's ID (`<YYYYMMDD>-<author>-<n>`) and its title prefix (`[<author>] `) must
 * both be that author's. The owner's entries, made in the app, carry neither, and the owner changes their status in the
 * app. Fails, writing nothing, for an unknown status, an entry that is not there and an entry that is not the author's.
 * Like `post`, the CLI also checks where the command runs (`checkPostingAs`).
 */
export async function setStatus({ root, studioDir, config, author, id, status, now = new Date() }) {
  checkStatus(status);
  if (studioDir === undefined) throw new Error('setStatus needs studioDir, the studio folder that holds the roster.');
  const settings = await settingsFor({ config, studioDir });
  await checkAuthor(studioDir, author);
  const file = await boardPath(root, settings);
  await rewrite(file, source => {
    const document = parseCard(source, file);
    const entry = Array.isArray(document.items) ? document.items.find(item => item?.id === id) : undefined;
    if (!entry) throw new Error(`No board entry ${id}`);
    if (!isAuthorsEntry(entry, author)) throw new Error('You can change the status only of your own posts.');
    entry.status = status;
    return serialize(source, validateCard(document));
  });
  await touchBoard(root, settings, localDay(now));
  return { id, status };
}

/** The entries of the card as `{ id, title, body, status }`: all of them, or only those with `status`. */
export async function list({ root, studioDir, config, status }) {
  if (status !== undefined) checkStatus(status);
  const file = await boardPath(root, await settingsFor({ config, studioDir }));
  return validateCard(parseCard(await readFile(file, 'utf8'), file)).items
    .filter(item => status === undefined || item.status === status)
    .map(item => ({ id: item.id, title: item.title, body: item.body ?? '', status: item.status }));
}
