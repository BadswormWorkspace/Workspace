// What may take the short path of the checks, and that anything else never does.
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { mkdir, mkdtemp, rename, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { after, test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { isDocument, readChanges, scopeOf } from '../classify-changes.mjs';

const script = fileURLToPath(new URL('../classify-changes.mjs', import.meta.url));
const file = (name, mode = '100644') => ({ path: name, before: '100644', after: mode });
const pull = { event: 'pull_request', base: 'concept/scrap-arena', merges: true };
const scope = (...changes) => scopeOf(pull, changes).scope;

test('Markdown under docs/ and projects/ is a document', () => {
  for (const name of ['docs/a.md', 'docs/scrap-arena/plan.md', 'projects/scrap-arena/direction.md', 'docs/più note.md']) assert.equal(isDocument(name), true, name);
});

test('anything else is not, unknown paths included', () => {
  for (const name of [
    'README.md', 'AGENTS.md', 'CLAUDE.md', 'studio/roster.md', 'processes/workspace-authoring.md', 'knowledge/a.md', 'context/goals.md',
    'workspace/card/plan.md', 'src/notes.md', 'new-folder/a.md', 'docs', 'docs/a.MD', 'docs/a.mdx', 'docs/a.md.mjs', 'docs/a.png', 'docs/a.json',
    'docs/a.html', 'projects/scrap-arena/audio/cut.py', 'projects/scrap-arena/game/project.godot', 'assets.manifest', 'package.json',
    '.github/workflows/checks.yml', '.github/pull_request_template.md', '.agents/skills/plan/SKILL.md', '.claude/skills/plan/SKILL.md',
    'scripts/ci/classify-changes.mjs', 'docs/CLAUDE.md', 'projects/x/AGENTS.md', 'projects/x/agents.md', 'projects/x/GEMINI.md', 'docs/SKILL.md',
    'docs/.hidden/a.md', 'projects/x/.claude/commands/a.md', 'docs/../src/a.md', 'docs\\a.md', '/docs/a.md', '', undefined,
  ]) assert.equal(isDocument(name), false, String(name));
});

test('documents only take the short path, and one other file takes the full run', () => {
  assert.equal(scope(file('docs/a.md'), file('projects/x/b.md')), 'documents');
  assert.equal(scope(file('docs/a.md'), file('src/main.tsx')), 'full');
  assert.equal(scope(file('docs/a.md'), file('.github/workflows/checks.yml')), 'full');
  assert.equal(scope(file('docs/a.md'), file('something/new.md')), 'full');
});

test('no change at all takes the full run', () => assert.equal(scope(), 'full'));

test('a link, a submodule or an executable takes the full run, before or after the change', () => {
  for (const mode of ['120000', '160000', '100755', '']) {
    assert.equal(scope({ path: 'docs/a.md', before: '100644', after: mode }), 'full', mode);
    assert.equal(scope({ path: 'docs/a.md', before: mode, after: '100644' }), 'full', mode);
  }
  assert.equal(scope({ path: 'docs/a.md', before: '000000', after: '100644' }), 'documents');
  assert.equal(scope({ path: 'docs/a.md', before: '100644', after: '000000' }), 'documents');
});

test('only a pull request towards an integration branch may take the short path', () => {
  const changes = [file('docs/a.md')];
  for (const base of ['main', 'studio', 'concept/scrap-arena']) assert.equal(scopeOf({ ...pull, base }, changes).scope, 'documents', base);
  for (const base of ['450-lab', 'concept', 'concept/', 'my/concept/a', 'mainly', '', undefined]) assert.equal(scopeOf({ ...pull, base }, changes).scope, 'full', String(base));
  for (const event of ['push', 'workflow_dispatch', 'merge_group', 'pull_request_target', '', undefined]) assert.equal(scopeOf({ ...pull, event }, changes).scope, 'full', String(event));
  assert.equal(scopeOf({ ...pull, merges: false }, changes).scope, 'full');
});

test('what Git lists is read whole, or refused', () => {
  const line = (status, name, before = '100644', now = '100644') => `:${before} ${now} ${'a'.repeat(40)} ${'b'.repeat(40)} ${status}\0${name}\0`;
  assert.deepEqual(readChanges(line('M', 'docs/a b.md') + line('A', 'docs/new\nline.md', '000000')), [
    { path: 'docs/a b.md', before: '100644', after: '100644' }, { path: 'docs/new\nline.md', before: '000000', after: '100644' },
  ]);
  assert.deepEqual(readChanges(''), []);
  for (const bad of ['docs/a.md\0', line('R100', 'docs/a.md'), line('M', 'docs/a.md').slice(0, -1), ':100644 100644 a b M\0']) assert.throws(() => readChanges(bad), undefined, JSON.stringify(bad));
});

// The same, on a real repository with the merge commit GitHub checks out.
const made = [];
after(() => Promise.all(made.map(root => rm(root, { recursive: true, force: true }))));
async function repository(change) {
  const root = await mkdtemp(path.join(tmpdir(), 'classify-'));
  made.push(root);
  const git = (...args) => execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', '-c', 'commit.gpgsign=false', ...args], { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] }).trim();
  const put = async (name, text) => { await mkdir(path.dirname(path.join(root, name)), { recursive: true }); await writeFile(path.join(root, name), text); };
  git('init', '-q', '-b', 'base');
  await put('docs/a.md', '# A\n\nSome words that stay the same.\n'); await put('src/a.ts', 'export const a = 1;\n'); await put('notes/a.md', '# Notes\n\nOther words that stay the same.\n');
  git('add', '-A'); git('commit', '-qm', 'base'); git('checkout', '-qb', 'work');
  await change({ put, move: async (from, to) => { await mkdir(path.dirname(path.join(root, to)), { recursive: true }); await rename(path.join(root, from), path.join(root, to)); } });
  git('add', '-A'); git('commit', '-qm', 'work', '--allow-empty');
  const head = git('rev-parse', 'HEAD');
  // The base goes on meanwhile, with code: that is not the pull request's change.
  git('checkout', '-q', 'base'); await put('lib/b.ts', 'export const b = 2;\n'); git('add', '-A'); git('commit', '-qm', 'more');
  git('merge', '-q', '--no-ff', '-m', 'merge', 'work');
  return { root, git, head };
}
async function run({ root, head }, { event = 'pull_request', payload, base = 'concept/scrap-arena' } = {}) {
  const eventFile = path.join(root, '.git', 'event.json');
  await writeFile(eventFile, payload ?? JSON.stringify({ pull_request: { head: { sha: head }, base: { ref: base } } }));
  const result = spawnSync(process.execPath, [script], { cwd: root, encoding: 'utf8', env: { ...process.env, GITHUB_EVENT_NAME: event, GITHUB_EVENT_PATH: eventFile } });
  assert.equal(result.status, 0, result.stderr);
  return result.stdout;
}

test('a pull request that changes documents only, while its base moved on', async () => {
  const repo = await repository(({ put }) => put('docs/a.md', '# A\n\nNew words.\n'));
  assert.equal(await run(repo), 'scope=documents\n');
  assert.equal(await run(repo, { event: 'push' }), 'scope=full\n');
  assert.equal(await run(repo, { base: '450-lab' }), 'scope=full\n');
});

test('documents with code, and a workflow', async () => {
  assert.equal(await run(await repository(async ({ put }) => { await put('docs/a.md', '# B\n'); await put('src/a.ts', 'export const a = 3;\n'); })), 'scope=full\n');
  assert.equal(await run(await repository(({ put }) => put('.github/workflows/checks.yml', 'name: Checks\n'))), 'scope=full\n');
});

test('a renamed file counts with its old name and its new one', async () => {
  assert.equal(await run(await repository(({ move }) => move('docs/a.md', 'docs/b.md'))), 'scope=documents\n');
  assert.equal(await run(await repository(({ move }) => move('src/a.ts', 'docs/a-code.md'))), 'scope=full\n');
  assert.equal(await run(await repository(({ move }) => move('notes/a.md', 'docs/notes.md'))), 'scope=full\n');
  assert.equal(await run(await repository(({ move }) => move('docs/a.md', 'src/a.md'))), 'scope=full\n');
});

test('whatever cannot be read takes the full run, and says so without failing', async () => {
  const repo = await repository(({ put }) => put('docs/a.md', '# C\n'));
  assert.equal(await run(repo, { payload: 'not json' }), 'scope=full\n');
  assert.equal(await run(repo, { payload: '{}' }), 'scope=full\n');
  assert.equal(await run({ ...repo, head: '0'.repeat(40) }), 'scope=full\n');
  repo.git('checkout', '-q', repo.head);
  assert.equal(await run(repo), 'scope=full\n');
});
