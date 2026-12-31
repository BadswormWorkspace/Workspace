// Exercise browser-only preview with the real predev setup, including a failed lazy import.
// No desktop service, CLI sessions, or user profile is opened.
import { createServer } from 'vite';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { launchBrowser } from '../desktop/service/test/browser.mjs';
import { localDay } from '../desktop/service/workspace.mjs';

// Card images load lazily, so one below the window has not started loading
// when the card opens, and one in view may still be loading. Bring each into
// view and wait for it to finish, then require a decoded image: one that fails
// to load, or never finishes, still fails the check.
async function expectCardImagesLoad(page) {
  for (const image of await page.locator('.card-entry-image img').all()) {
    await image.waitFor();
    await image.scrollIntoViewIfNeeded();
    await image.evaluate(node => node.complete || new Promise(resolve => {
      node.addEventListener('load', resolve, { once: true });
      node.addEventListener('error', resolve, { once: true });
      setTimeout(resolve, 15000);
    }));
    assert.ok(await image.evaluate(node => node.complete && node.naturalWidth > 0), 'Card image should load in browser preview');
  }
}

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
// Setup.ps1 -Mode Preview runs npm run dev, which creates this public junction.
// Omitting it hides CSS module failures caused by Vite's public-file middleware.
await import('./ensure-workspace-link.mjs');
const { entities: owned } = JSON.parse(await readFile(path.join(root, 'workspace/workspace.json')));
// The owner's Workspace may hold any cards, or none. One fixture card, served
// only to this browser, keeps the report, Markdown, theme and recovery checks
// independent of the cards the owner keeps. Nothing is written to workspace/.
const fixture = { id: 'preview-fixture', title: 'Preview fixture', type: 'group', category: 'dev', status: 'active', created: localDay(), folder: '_preview-fixture', defaultStep: 0, steps: [{ name: 'Fixture report', path: 'report.html' }, { name: 'Fixture notes', path: 'notes.md' }] };
// Models, sounds and art are kept outside Git (docs/asset-store/README.md). In a
// checkout that was not restored, such as CI's, a step that shows one cannot
// render: it is left out of what is served here. A restored checkout has them all.
const manifest = await readFile(path.join(root, 'assets.manifest'), 'utf8').catch(error => { if (error.code === 'ENOENT') return ''; throw error; });
const absent = new Set(manifest.split(/\r?\n/).filter(line => line && !line.startsWith('#')).map(line => path.join(root, line.split('\t')[2])).filter(file => !existsSync(file)));
async function showsAbsentAsset(entity, step) {
  const file = path.join(root, 'workspace', entity.folder, step.path);
  const names = (await readFile(file, 'utf8')).match(/[\w%./-]+\.(?:png|jpe?g|webp|gif|svg|mp4|webm|glb|gltf|wav|ogg|mp3)\b/gi) ?? [];
  return names.some(name => absent.has(path.resolve(path.dirname(file), decodeURIComponent(name))));
}
let skipped = 0;
const shown = [];
for (const entity of owned) {
  const steps = [];
  for (const step of entity.steps) if (await showsAbsentAsset(entity, step)) skipped++; else steps.push(step);
  if (steps.length === entity.steps.length) shown.push(entity);
  else if (steps.length) shown.push({ ...entity, steps, defaultStep: undefined });
}
const entities = [...shown, fixture];
const fixtureFiles = {
  'report.html': ['text/html', '<!doctype html>\n<html lang="en" data-mak-report="document"><head><meta charset="utf-8"><title>Preview fixture</title><link rel="stylesheet" href="../_shared/report.css"><script defer src="../_shared/report.js"></script></head><body><main class="container"><h1>Preview fixture</h1><p>Served only to the preview check.</p></main></body></html>'],
  'notes.md': ['text/plain', '# Preview fixture notes\n\nServed only to the preview check.'],
};
async function serveFixture(target) {
  await target.route('**/workspace/workspace.json', route => route.fulfill({ contentType: 'application/json', body: JSON.stringify({ entities }) }));
  await target.route(`**/workspace/${fixture.folder}/*`, route => {
    const file = fixtureFiles[new URL(route.request().url()).pathname.split('/').pop()];
    return file ? route.fulfill({ contentType: file[0], body: file[1] }) : route.fallback();
  });
}
const fixtureCard = target => target.locator(`.entity-card[data-entity="${fixture.id}"]`);
const server = await createServer({ root, server: { host: '127.0.0.1', port: 0, open: false, watch: null, hmr: false } });
let browser, current = '';
try {
  await server.listen();
  const url = server.resolvedUrls.local[0];
  browser = await launchBrowser();
  const page = await browser.newPage();
  // A report shares this page's main thread. Without a GPU, as on the CI
  // runners, each shader a WebGL report compiles blocks that thread, on a slow
  // runner for over 15 seconds, and no wait can be answered until it ends.
  page.setDefaultTimeout(60000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  await serveFixture(page);
  await page.goto(url);
  let steps = 0;
  for (const entity of entities) {
    await page.locator(`.entity-card[data-entity="${entity.id}"]`).click();
    await page.getByRole('tab', { name: entity.steps[entity.defaultStep ?? entity.steps.length - 1].name, exact: true }).waitFor();
    for (const [index, step] of entity.steps.entries()) {
      current = `${entity.id}: ${step.path}`;
      await page.locator('.step-tab').nth(index).click();
      if (/\.html$/i.test(step.path)) {
        await page.locator('.report-document[aria-busy=false]').waitFor();
        await page.frameLocator('iframe.report-frame').locator('h1:visible').first().waitFor();
        if (entity.id === 'my-dream-game') {
          for (const id of ['intro', 'character', 'locations', 'development']) {
            const frame = page.frameLocator('iframe.report-frame');
            await frame.locator(`[data-page="${id}"]`).click();
            await frame.locator(`#${id}:visible`).waitFor();
          }
        }
      } else if (step.viewer === 'card') {
        await page.locator('.card-content h1').waitFor();
        assert.match(await page.locator('.card-readonly').textContent(), /desktop app/);
        assert.equal(await page.getByRole('button', { name: 'Edit', exact: true }).count(), 0);
        await expectCardImagesLoad(page);
      } else {
        await page.locator('.mak-markdown h1').waitFor();
      }
      steps++;
    }
    await page.getByRole('button', { name: 'Workspace', exact: true }).click();
    await page.locator('.entity-card').first().waitFor();
  }
  assert.deepEqual(errors, []);
  current = '';

  // A card longer than the window: its lower images are lazy and off screen
  // when it opens, as in a review card with many captures.
  const cardEntity = entities.find(entity => entity.steps.some(step => step.viewer === 'card'));
  const cardIndex = cardEntity.steps.findIndex(step => step.viewer === 'card');
  const cardPath = `/workspace/${cardEntity.folder}/${cardEntity.steps[cardIndex].path}`;
  // Card images must be PNG, JPEG, WebP or GIF (desktop/service/card-schema.mjs): a 1 x 1 PNG.
  const pixel = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=', 'base64');
  await page.route('**/lazy-check-*.png', route => route.fulfill({ contentType: 'image/png', body: pixel }));
  await page.route(new URL(cardPath, url).href, route => route.fulfill({
    contentType: 'application/json',
    body: JSON.stringify({
      format: 'mrmak-card', version: 1, template: 'research', title: 'Long card', summary: 'Images below the fold.',
      items: Array.from({ length: 12 }, (_, i) => ({ id: `shot-${i}`, title: `Shot ${i}`, body: 'A capture.', image: `lazy-check-${i}.png` })),
    }),
  }));
  await page.goto(`${url}#/${cardEntity.id}/${cardIndex}`);
  await page.locator('.card-content h1').waitFor();
  const lowest = await page.locator('.card-entry-image img').last().evaluate(node => node.getBoundingClientRect().top - innerHeight);
  assert.ok(lowest > 0, 'The long card should have an image below the window');
  await expectCardImagesLoad(page);
  await page.unroute(new URL(cardPath, url).href);
  assert.deepEqual(errors, []);

  // Exercise Markdown images as well as links against a root-relative document.
  const mdEntity = entities.find(entity => entity.steps.some(step => /\.md$/i.test(step.path)));
  const mdIndex = mdEntity.steps.findIndex(step => /\.md$/i.test(step.path));
  const mdPath = `/workspace/${mdEntity.folder}/${mdEntity.steps[mdIndex].path}`;
  await page.route(new URL('../reference.png', new URL(mdPath, url)).href, route => route.fulfill({
    contentType: 'image/svg+xml',
    body: '<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80"><rect width="80" height="80" fill="pink"/></svg>',
  }));
  await page.route(new URL(mdPath, url).href, route => route.fulfill({
    contentType: 'text/plain',
    body: '# Relative references\n\n[Local file](../notes.md)\n\n[External](https://example.com/)\n\n![Reference](../reference.png)',
  }));
  await page.goto(`${url}#/${mdEntity.id}/${mdIndex}`);
  await page.locator('.mak-markdown h1').waitFor();
  assert.equal(await page.getByRole('link', { name: 'Local file', exact: true }).getAttribute('href'), new URL('../notes.md', new URL(mdPath, url)).href);
  assert.equal(await page.getByRole('link', { name: 'External', exact: true }).getAttribute('href'), 'https://example.com/');
  assert.equal(await page.getByRole('img', { name: 'Reference', exact: true }).getAttribute('src'), new URL('../reference.png', new URL(mdPath, url)).href);
  // The shared stylesheet must still style the app's image dialog after bundling.
  await page.getByRole('img', { name: 'Reference', exact: true }).click();
  const dialog = page.getByRole('dialog', { name: 'Image preview', exact: true });
  await dialog.waitFor();
  assert.equal(await dialog.evaluate(node => getComputedStyle(node).backgroundColor), 'rgb(35, 35, 41)');
  assert.equal(await dialog.evaluate(node => getComputedStyle(node).display), 'flex');
  await dialog.getByRole('button', { name: 'Close', exact: true }).click();
  await dialog.waitFor({ state: 'hidden' });
  assert.deepEqual(errors, []);

  // Browser-only Settings use local storage and style embedded reports too.
  await page.getByRole('button', { name: 'Workspace settings', exact: true }).click();
  await page.getByLabel('Workspace theme', { exact: true }).selectOption('light');
  await page.getByRole('button', { name: 'Workspace settings', exact: true }).click();
  assert.equal(await page.locator('html').getAttribute('data-workspace-theme'), 'light');
  assert.equal(await page.locator('.mak-markdown h1').evaluate(node => getComputedStyle(node).color), 'rgb(17, 21, 33)');
  await page.getByRole('img', { name: 'Reference', exact: true }).click();
  await dialog.waitFor();
  assert.equal(await dialog.evaluate(node => getComputedStyle(node).backgroundColor), 'rgb(232, 235, 241)');
  await dialog.getByRole('button', { name: 'Close', exact: true }).click();
  await page.goto(`${url}#/${fixture.id}/0`);
  await page.locator('.report-document[aria-busy=false]').waitFor();
  const report = page.frameLocator('iframe.report-frame');
  assert.equal(await report.locator('html').getAttribute('data-mrmak-theme'), 'light');
  assert.equal(await report.locator('body').evaluate(node => getComputedStyle(node).backgroundColor), 'rgb(255, 255, 255)');
  await page.reload();
  await page.locator('.report-document[aria-busy=false]').waitFor();
  assert.equal(await page.locator('html').getAttribute('data-workspace-theme'), 'light');
  assert.deepEqual(errors, []);

  // A blocked module used to unmount the entire React tree. Keep navigation,
  // show the actual error, and let a reload recover once the block is gone.
  const failed = await browser.newPage();
  failed.setDefaultTimeout(15000);
  await serveFixture(failed);
  await failed.route('**/src/components/ReportViewer.tsx*', route => route.abort('failed'));
  await failed.goto(url);
  await fixtureCard(failed).click();
  await failed.getByRole('alert').waitFor();
  assert.equal(await failed.getByRole('button', { name: 'Workspace', exact: true }).count(), 1);
  await failed.getByRole('button', { name: 'Back to Workspace', exact: true }).click();
  await fixtureCard(failed).waitFor();
  await fixtureCard(failed).click();
  await failed.getByRole('alert').waitFor();
  await failed.unroute('**/src/components/ReportViewer.tsx*');
  await failed.getByRole('button', { name: 'Reload page', exact: true }).click();
  await failed.locator('.report-document[aria-busy=false]').waitFor();
  assert.equal(await failed.getByRole('alert').count(), 0);
  console.log(`Browser preview passed: ${shown.length} Workspace cards plus one fixture, ${steps} steps and failed-module recovery${skipped ? `; ${skipped} steps left out, their assets are not restored` : ''}.`);
} catch (error) {
  if (current) console.error(`Failed in step ${current}`);
  throw error;
} finally {
  await browser?.close();
  await server.close();
}
