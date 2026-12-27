import {build} from 'vite';
import {cp,mkdir,readFile,writeFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import path from 'node:path';

const here=path.dirname(fileURLToPath(import.meta.url));
const repo=path.resolve(here,'../../../../../..');
const out=path.join(repo,'workspace/2026-12-25_scrap-arena/carriage-bench');
const manifest=JSON.parse(await readFile(path.join(here,'models/manifest.json'),'utf8'));
if(manifest.some(m=>m.checks.result!=='pass'))throw Error('Unresolved geometry checks');
await build({configFile:false,root:path.join(here,'viewer'),base:'./',publicDir:false,
  build:{outDir:out,emptyOutDir:false,minify:true,chunkSizeWarningLimit:900}});
await mkdir(path.join(out,'models'),{recursive:true});
await mkdir(path.join(out,'licenses'),{recursive:true});
await cp(path.join(repo,'node_modules/three/LICENSE'),path.join(out,'licenses/three.txt'));
for(const id of ['C04','C09'])for(const ext of ['glb','blend','json'])
  await cp(path.join(here,'models',id+'.'+ext),path.join(out,'models',id+'.'+ext));
const file=path.join(out,'index.html');let html=await readFile(file,'utf8');
html=html.replace('</head>','<link rel="stylesheet" href="../../_shared/report.css"><script defer src="../../_shared/report.js"></script></head>');
await writeFile(file,html);
console.log('Published carriage-bench/index.html with local GLBs, editable sources and manifests.');
