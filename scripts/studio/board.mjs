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
/** The authors that are not employees: the owner, and the night shift's morning report. */
const OUTSIDE_AUTHORS = ['owner', 'night-shift'];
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

/** An author is a name on the roster, `owner` or `night-shift`. */
async function checkAuthor(studioDir, author) {
  const known = typeof author === 'string' && EMPLOYEE_NAME.test(author)
    && (OUTSIDE_AUTHORS.includes(author) || (await readRoster(studioDir)).some(employee => employee.name === author));
  if (!known) throw new Error(`Author ${JSON.stringify(author)} is not on the roster. Use a name from studio/roster.md, owner or night-shift.`);
}

/** The title and body to store: control characters stripped, the title on one line, and both within their limits. */
function checkText({ author, title, body }) {
  if (typeof title !== 'string') throw new Error('Title must be text.');
  if (typeof body !== 'string') throw new Error('Body must be text.');
  const oneLine = cleaned(title).replace(/\s+/g, ' ').trim();
  if (oneLine === '') throw new Error('A post needs a title.');
  const prefix = `[${author}] `;
  if (title.length > TITLE_MAX || prefix.length + oneLine.length > TITLE_MAX) {
    throw new Error(`Title is too long: after the "${prefix.trim()}" prefix it may have ${TITLE_MAX - prefix.length} characters at most.`);
  }
  const text = cleaned(body);
  if (text.length > BODY_MAX) throw new Error(`Body is ${text.length} characters; the limit is ${BODY_MAX}.`);
  return { title: `${prefix}${oneLine}`, body: text };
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

/** The IDs in an archive: its headings, which start in the first column. Quoted bodies cannot make one. */
const archivedIds = archive => [...archive.matchAll(/^## (\S+)$/gm)].map(match => match[1]);

/** One archived entry. The body is quoted line by line, so nothing in it can pass for a heading. */
function archiveSection(entry, day) {
  const quote = lines => lines.map(line => (line === '' ? '>' : `> ${line}`));
  const other = Object.fromEntries(KEPT_FIELDS.filter(field => entry[field] !== undefined).map(field => [field, entry[field]]));
  const lines = quote((entry.body ?? '').split('\n'));
  if (Object.keys(other).length > 0) lines.push('>', ...quote([`Other fields: ${JSON.stringify(other)}`]));
  return `\n## ${entry.id}\n\n**${entry.title.replace(/\s+/g, ' ')}** (status: ${entry.status}, archived ${day})\n\n${lines.join('\n')}\n`;
}

/** Add `entries` to the archive at `file`, after the ones it holds; an entry that is already there is not added twice. */
async function appendToArchive(file, entries, day) {
  await mkdir(path.dirname(file), { recursive: true });
  await rewrite(file, existing => {
    const held = new Set(archivedIds(existing));
    const fresh = entries.filter(entry => !held.has(entry.id));
    if (fresh.length === 0) return null;
    const head = existing === '' ? ARCHIVE_HEADER : existing.replace(/\n*$/, '\n');
    return head + fresh.map(entry => archiveSection(entry, day)).join('');
  }, { missingOk: true });
}

/**
 * Add a post to the board card as `author` and return its ID: `{ id }`, plus `warning` when the post is in but the
 * card's date in `workspace.json` could not be refreshed. The entry is `{ id: '<YYYYMMDD>-<author>-<n>', title:
 * '[<author>] <title>', body, status }`; `n` is one more than the highest one that author used that day, in the card or
 * in the archive, so that an ID is never used twice. When the card would pass its entry limit or its size limit, the
 * oldest `done` entries move to the archive first; with none to move, the post fails and nothing is written.
 * `config` defaults to `<studioDir>/config.json`, `now` to the current time.
 */
export async function post({ root, studioDir, config, author, title, body, status = 'review', now = new Date() }) {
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
    const tooBig = () => kept.length + 1 > CARD_MAX_ITEMS || Buffer.byteLength(serialize(source, candidate())) > CARD_MAX_BYTES;
    while (tooBig()) {
      const at = kept.findIndex(item => item?.status === 'done');
      if (at < 0) throw new Error(FULL);
      moved.push(...kept.splice(at, 1));
    }
    const next = validateCard(candidate());
    if (moved.length > 0) await appendToArchive(archive, moved, day);
    return serialize(source, next);
  });

  try {
    await touchBoard(root, settings, day);
  } catch (error) {
    return { id, warning: `The post ${id} is on the card, but its date in workspace.json could not be refreshed: ${error.message}` };
  }
  return { id };
}

/** Give the entry `id` a new `status`, and return `{ id, status }`. Fails, writing nothing, for an unknown status or entry. */
export async function setStatus({ root, studioDir, config, id, status, now = new Date() }) {
  checkStatus(status);
  const settings = await settingsFor({ config, studioDir });
  const file = await boardPath(root, settings);
  await rewrite(file, source => {
    const document = parseCard(source, file);
    const entry = Array.isArray(document.items) ? document.items.find(item => item?.id === id) : undefined;
    if (!entry) throw new Error(`No board entry ${id}`);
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
