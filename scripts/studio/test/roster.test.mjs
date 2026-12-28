import assert from 'node:assert/strict';
import { execFile } from 'node:child_process';
import { access, mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';
import test from 'node:test';

import { claudeProjectDir, isInside, repoRoot, resolveStudioDir, samePath } from '../paths.mjs';
import { formatRoster, parseRoster, readRole, readRoster } from '../roster.mjs';
import { withTempDir } from './helpers.mjs';

const run = promisify(execFile);
const repo = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');

const HEADER = '| name | role | cli | model | hired | worktree | predecessor |';
const SEPARATOR = '| --- | --- | --- | --- | --- | --- | --- |';

const NORA = {
  name: 'nora',
  role: 'gameplay-programmer',
  cli: 'claude',
  model: 'claude-sonnet-5-5',
  hired: '2026-12-27',
  worktree: '.claude/worktrees/nora',
  predecessor: null,
};
const MARCO = { ...NORA, name: 'marco', role: 'artist', cli: 'codex', model: 'gpt-5.5', predecessor: 'nora' };

const exists = path => access(path).then(() => true, () => false);

test('samePath ignores case and separators on win32', () => {
  assert.equal(samePath('D:\\R\\ws\\.claude\\worktrees\\nora', 'd:/R/ws/.claude/worktrees/nora/', 'win32'), true);
  assert.equal(samePath('/a/B', '/a/b', 'linux'), false);
  assert.equal(samePath('D:\\R\\ws', 'D:\\R\\other', 'win32'), false);
  assert.equal(samePath('/a/b/', '/a/b', 'linux'), true);
});

test('isInside is true for the folder itself and what lies below it', () => {
  assert.equal(isInside('/studio/nora', '/studio/nora', 'linux'), true);
  assert.equal(isInside('/studio/nora/', '/studio/nora', 'linux'), true);
  assert.equal(isInside('/studio/nora/src/game', '/studio/nora', 'linux'), true);
  assert.equal(isInside('/studio/nora/..cache', '/studio/nora', 'linux'), true);
});

test('isInside is false for the parent, siblings and a sibling that shares a prefix', () => {
  assert.equal(isInside('/studio', '/studio/nora', 'linux'), false);
  assert.equal(isInside('/studio/marco', '/studio/nora', 'linux'), false);
  assert.equal(isInside('/studio/nora2', '/studio/nora', 'linux'), false);
  assert.equal(isInside('/studio/nora2/src', '/studio/nora', 'linux'), false);
  assert.equal(isInside('D:\\studio\\nora2', 'D:\\studio\\nora', 'win32'), false);
});

test('isInside compares case on posix, and ignores case and slash direction on win32', () => {
  assert.equal(isInside('/studio/Nora/src', '/studio/nora', 'linux'), false);
  assert.equal(isInside('D:\\Studio\\Nora\\Src', 'd:/studio/nora', 'win32'), true);
  assert.equal(isInside('d:/studio/nora/src', 'D:\\Studio\\Nora', 'win32'), true);
  assert.equal(isInside('E:\\studio\\nora\\src', 'D:\\studio\\nora', 'win32'), false);
});

test('claudeProjectDir encodes like Claude Code', () => {
  const dir = claudeProjectDir('H', 'D:\\Repositories\\badsworm-workspace\\.claude\\worktrees\\nora');
  assert.ok(dir.endsWith('D--Repositories-badsworm-workspace--claude-worktrees-nora'), dir);
  assert.ok(samePath(dirname(dir), join('H', 'projects')), dir);
});

test('repoRoot returns the checkout that owns the git directory', async () => {
  await withTempDir(async dir => {
    await run('git', ['init', '--quiet'], { cwd: dir });
    await mkdir(join(dir, 'sub'));
    assert.ok(samePath(await repoRoot(dir), dir));
    assert.ok(samePath(await repoRoot(join(dir, 'sub')), dir));
  });
  assert.ok(await exists(join(await repoRoot(repo), '.git')), 'a linked worktree must resolve to the primary checkout');
});

test('resolveStudioDir prefers the explicit path, then the studio worktree, then the repository folder', async () => {
  await withTempDir(async root => {
    assert.equal(await resolveStudioDir({ studio: '/explicit', root }), '/explicit');
    assert.ok(samePath(await resolveStudioDir({ root }), join(root, 'studio')));
    const worktreeStudio = join(root, '.claude', 'worktrees', 'studio', 'studio');
    await mkdir(worktreeStudio, { recursive: true });
    assert.ok(samePath(await resolveStudioDir({ root }), worktreeStudio));
    assert.equal(await resolveStudioDir({ studio: '/explicit', root }), '/explicit');
  });
});

test('parseRoster reads rows and maps "-" to null', () => {
  const markdown = [
    'Active employees.',
    '',
    HEADER,
    SEPARATOR,
    '| nora | gameplay-programmer | claude | claude-sonnet-5-5 | 2026-12-27 | .claude/worktrees/nora | - |',
    '| marco | artist | codex | gpt-5.5 | 2026-12-27 | .claude/worktrees/nora | nora |',
    '',
  ].join('\n');
  assert.deepEqual(parseRoster(markdown), [NORA, MARCO]);
});

test('parseRoster accepts CRLF line endings', () => {
  const crlf = [HEADER, SEPARATOR, '| nora | gameplay-programmer | claude | claude-sonnet-5-5 | 2026-12-27 | .claude/worktrees/nora | - |'].join('\r\n');
  assert.deepEqual(parseRoster(crlf), [NORA]);
});

test('the shipped roster starts with the intro, header and separator, and may hold employees', async () => {
  const real = (await readFile(join(repo, 'studio', 'roster.md'), 'utf8')).replace(/\r\n/g, '\n');
  const employees = parseRoster(real);
  assert.ok(Array.isArray(employees));
  assert.deepEqual(parseRoster(formatRoster(employees)), employees, 'the shipped rows must survive a format round trip');
  const start = `${real.split('\n').slice(0, 4).join('\n')}\n`;
  assert.equal(formatRoster([]), start, 'formatRoster must write the intro, header and separator the studio ships');
});

test('formatRoster round-trips', () => {
  assert.deepEqual(parseRoster(formatRoster([NORA, MARCO])), [NORA, MARCO]);
  assert.deepEqual(parseRoster(formatRoster([])), []);
  const text = formatRoster([NORA]);
  assert.ok(text.includes(`${HEADER}\n${SEPARATOR}\n`), text);
  assert.ok(text.includes('| - |'), 'a missing predecessor is written as "-"');
  assert.ok(text.endsWith('\n'));
});

test('formatRoster refuses a value that would break the table', () => {
  assert.throws(() => formatRoster([{ ...NORA, model: 'a|b' }]), /model/);
  assert.throws(() => formatRoster([{ ...NORA, name: 'no\nra' }]), /name/);
});

test('formatRoster refuses an incomplete employee', () => {
  for (const column of ['name', 'role', 'cli', 'model', 'hired', 'worktree']) {
    for (const missing of [undefined, null, '', '  ']) {
      assert.throws(
        () => formatRoster([{ ...NORA, [column]: missing }]),
        new RegExp(`Roster ${column} is required`),
        `${column}: ${JSON.stringify(missing)}`,
      );
    }
    const { [column]: _omitted, ...without } = NORA;
    assert.throws(() => formatRoster([without]), new RegExp(`Roster ${column} is required`));
  }
  assert.equal(parseRoster(formatRoster([{ ...NORA, predecessor: undefined }]))[0].predecessor, null);
});

test('parseRoster rejects a wrong header', () => {
  const wrong = ['| name | role | cli | model | hired | worktree |', '| --- | --- | --- | --- | --- | --- |'].join('\n');
  assert.throws(() => parseRoster(wrong), /Roster header/);
  assert.throws(() => parseRoster('No table here.\n'), /Roster header/);
});

test('parseRoster rejects a row with the wrong number of cells', () => {
  const markdown = [HEADER, SEPARATOR, '| nora | gameplay-programmer |'].join('\n');
  assert.throws(() => parseRoster(markdown), /Roster row/);
});

test('readRoster reads the roster of a studio folder, an empty one included', async () => {
  await withTempDir(async studio => {
    await writeFile(join(studio, 'roster.md'), formatRoster([NORA, MARCO]));
    assert.deepEqual(await readRoster(studio), [NORA, MARCO]);
    await writeFile(join(studio, 'roster.md'), formatRoster([]));
    assert.deepEqual(await readRoster(studio), []);
  });
});

test('readRoster names the file it did not find, and passes other errors on', async () => {
  await withTempDir(async studio => {
    await assert.rejects(readRoster(studio), error => error.message === `No roster at ${join(studio, 'roster.md')}.`);
    await mkdir(join(studio, 'roster.md'));
    await assert.rejects(readRoster(studio), error => error.code === 'EISDIR');
    await rm(join(studio, 'roster.md'), { recursive: true });
    await writeFile(join(studio, 'roster.md'), '| name | role |\n');
    await assert.rejects(readRoster(studio), /Roster header must be/);
  });
});

test('readRole reads ranked from front matter', async () => {
  await withTempDir(async studio => {
    await mkdir(join(studio, 'roles'));
    await writeFile(join(studio, 'roles', 'artist.md'), '---\nrole: artist\nranked: true\n---\n\n# Artist\n');
    await writeFile(join(studio, 'roles', 'producer.md'), '---\r\nrole: producer\r\nranked: false\r\n---\r\n\r\n# Producer\r\n');
    const artist = await readRole(studio, 'artist');
    assert.deepEqual({ role: artist.role, ranked: artist.ranked }, { role: 'artist', ranked: true });
    assert.ok(artist.text.includes('# Artist'));
    const producer = await readRole(studio, 'producer');
    assert.deepEqual({ role: producer.role, ranked: producer.ranked }, { role: 'producer', ranked: false });
  });
});

test('readRole reads the real role templates', async () => {
  const studio = join(repo, 'studio');
  assert.equal((await readRole(studio, 'artist')).ranked, true);
  assert.equal((await readRole(studio, 'qa')).ranked, false);
});

test('readRole throws on an unknown role', async () => {
  await withTempDir(async studio => {
    await mkdir(join(studio, 'roles'));
    await assert.rejects(readRole(studio, 'wizard'), /^Error: Unknown role: wizard$/);
    await assert.rejects(readRole(studio, '../roster'), /Unknown role: \.\.\/roster/);
  });
});

test('readRole rejects a template whose front matter is not valid', async () => {
  await withTempDir(async studio => {
    await mkdir(join(studio, 'roles'));
    await writeFile(join(studio, 'roles', 'nofront.md'), '# No front matter\n');
    await writeFile(join(studio, 'roles', 'badflag.md'), '---\nrole: badflag\nranked: maybe\n---\n');
    await assert.rejects(readRole(studio, 'nofront'), /front matter/);
    await assert.rejects(readRole(studio, 'badflag'), /ranked/);
  });
});
