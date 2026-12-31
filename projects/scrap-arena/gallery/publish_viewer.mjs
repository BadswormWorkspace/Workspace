// Builds the gallery's page into the card, with three.js in it. Needed only after a change in
// viewer/; it uses the repository's own packages (npm install):
//
//   node projects/scrap-arena/gallery/publish_viewer.mjs
import { build } from 'vite';
import { cp, mkdir, readFile, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.resolve(here, '../../../workspace/2026-12-25_scrap-arena/gallery');
await build({
  configFile: false, root: path.join(here, 'viewer'), base: './', publicDir: false,
  build: {
    outDir: out, emptyOutDir: false, minify: true, modulePreload: false, chunkSizeWarningLimit: 900,
    rollupOptions: { output: { entryFileNames: 'assets/gallery.js', chunkFileNames: 'assets/[name].js' } },
  },
});
const three = path.resolve(path.dirname(createRequire(import.meta.url).resolve('three')), '..');
await mkdir(path.join(out, 'licenses'), { recursive: true });
await cp(path.join(three, 'LICENSE'), path.join(out, 'licenses/three.txt'));
const page = path.join(out, 'index.html');
const shared = `<link rel="stylesheet" href="../../_shared/report.css">
<script defer src="../../_shared/report.js"></script>
<script defer src="./list.js"></script>
`;
const html = (await readFile(page, 'utf8')).replaceAll('\r\n', '\n').replace(/<!--.*?-->\n/, '');
await writeFile(page, html.replace(/ *<script type="module"/, script => shared + script.trim()));
