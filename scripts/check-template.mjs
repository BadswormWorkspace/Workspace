// Distribution checks: starter content, media closure, local skills and safe defaults.
import assert from 'node:assert/strict';
import { readFile, readdir, stat } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { validateCard } from '../desktop/service/card-schema.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = relative => readFile(path.join(root, relative), 'utf8');
const { entities } = JSON.parse(await read('workspace/workspace.json'));
const samples = entities.filter(e => e.sample === true);
// The starter-distribution invariants describe the template's own sample cards.
// A personal Workspace that removed them keeps every other check in this file.
const starter = samples.length > 0;
if (starter) {
  assert.equal(samples.length, 4, 'The template must retain exactly four sample cards.');
  assert.deepEqual(samples.filter(e => e.pinned).map(e => e.title), ['My Dream Game']);
  assert.ok(samples.every(e => e.status === 'active'));
  assert.deepEqual(samples.map(e => e.category).sort(), ['dev', 'image-gen', 'project', 'research']);
}
// Models, sounds and art are kept outside Git (docs/asset-store/README.md): a
// checkout that was not restored, such as CI's, has their paths in the manifest.
const manifest = await read('assets.manifest').catch(error => { if (error.code === 'ENOENT') return ''; throw error; });
const stored = new Set(manifest.split(/\r?\n/).filter(line => line && !line.startsWith('#')).map(line => path.join(root, line.split('\t')[2])));
const present = async target => stored.has(target) || (await stat(target)).isFile();
const images = new Set(), videos = new Set(), arachneImages = new Set();
for (const entity of entities) {
  if (entity.defaultStep !== undefined) assert.ok(Number.isInteger(entity.defaultStep) && entity.defaultStep >= 0 && entity.defaultStep < entity.steps.length);
  for (const step of entity.steps) {
    const file = path.join('workspace', entity.folder, step.path);
    const content = await read(file);
    assert.ok(content.trim(), `${file} is empty`);
    assert.doesNotMatch(content, /[\u0400-\u04ff]/u, `${file}: authored sample content must be English`);
    if (step.viewer === 'card') {
      assert.ok(file.endsWith('.card.json'));
      const card = validateCard(JSON.parse(content));
      for (const item of card.items) if (item.image) {
        const target = path.resolve(root, path.dirname(file), item.image);
        assert.ok(target.startsWith(path.resolve(root, path.dirname(file)) + path.sep));
        assert.ok(await present(target), `${file}: missing ${item.image}`);
        images.add(target);
      }
    }
    if (!file.endsWith('.html')) continue;
    assert.match(content, /data-mak-report="document"/);
    assert.match(content, /_shared\/report\.js/);
    for (const match of content.matchAll(/\b(?:src|href)="([^"#]+)"/g)) {
      if (/^(?:https?:|data:)/.test(match[1])) continue;
      const target = path.resolve(root, path.dirname(file), decodeURIComponent(match[1].split(/[?#]/)[0]));
      assert.ok(target.startsWith(root + path.sep), 'Asset reference must stay inside the template');
      assert.ok(await present(target), `${file}: missing ${match[1]}`);
      if (/\.(webp|png)$/.test(target)) images.add(target);
      if (entity.id === 'arachne-character' && /\.webp$/.test(target)) arachneImages.add(target);
      if (/\.mp4$/.test(target)) videos.add(target);
    }
    if (entity.id === 'arachne-character') {
      assert.doesNotMatch(content, /lychee|leech|youtube|Discord|\bpoll\b|publication/i);
      assert.match(content, /<summary>Prompts<\/summary>/, 'Keep the saved generation prompts accessible.');
    }
  }
}
if (starter) {
  assert.equal(arachneImages.size, 158, 'All Arachne images must be reachable from the tabs.');
  assert.equal(videos.size, 8, 'Keep all eight motion studies.');
}
const skillNames = (await readdir(path.join(root, '.agents/skills'), { withFileTypes: true })).filter(e => e.isDirectory()).map(e => e.name);
assert.equal(skillNames.length, 20);
for (const name of ['game-vfx-workflow', 'game-ui-workflow', 'game-animation-integration', 'game-level-design', 'game-audio-workflow', 'gameplay-visual-review']) {
  assert.ok(skillNames.includes(name), `Missing game production workflow: ${name}`);
}
for (const name of skillNames) {
  const skill = await read(`.agents/skills/${name}/SKILL.md`);
  assert.match(skill, /^---\r?\nname:/);
  const entry = await read(`.claude/skills/${name}/SKILL.md`);
  assert.equal(entry, skill, 'Claude must receive the full maintained skill.');
  assert.doesNotMatch(skill, /[A-Z]:[\\/]Users[\\/]/i, 'Shared skills must not contain a local account path.');
}
assert.deepEqual(JSON.parse(await read('.mcp.json')), { mcpServers: {} });
assert.doesNotMatch(await read('.env.example'), /^\w+=(?!\s*$)\S+/m, 'The example env must contain no assigned values.');
assert.match(await read('src/desktop/client.ts'), /defaultBypass: false/);
assert.match(await read('desktop/service/server.mjs'), /defaultBypass: false/);
assert.match(await read('desktop/service/sessions.mjs'), /bypass: options\.bypass === true/);
assert.match(await read('desktop/service/sessions.mjs'), /pinned = false, bypass = false/);
const readme = await read('README.md');
assert.match(readme, /Mr\. Mak is small\.\s+<img src="docs\/assets\/mr-mak\.png"[^>]+>\s*$/);
await stat(path.join(root, 'docs/assets/mr-mak.png'));
console.log(`Template passed: ${starter ? 'four sample cards, one pin' : `${entities.length} personal cards, no samples`}, ${images.size} images, ${videos.size} videos, ${skillNames.length} shared skills, empty connections and account placeholders.`);
