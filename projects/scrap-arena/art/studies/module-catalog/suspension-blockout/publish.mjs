import {build} from 'vite';import {readFile,writeFile,mkdir,cp} from 'node:fs/promises';import path from 'node:path';import {fileURLToPath} from 'node:url';
const here=path.dirname(fileURLToPath(import.meta.url)),repo=path.resolve(here,'../../../../../..'),out=path.join(repo,'workspace/2026-12-25_scrap-arena/suspension-bench');
if(JSON.parse(await readFile(path.join(here,'verification.json'),'utf8')).result!=='pass')throw Error('Verification required');
await build({configFile:false,root:path.join(here,'viewer'),base:'./',publicDir:false,build:{outDir:out,emptyOutDir:false,chunkSizeWarningLimit:900}});
await mkdir(path.join(out,'models'),{recursive:true});await mkdir(path.join(out,'licenses'),{recursive:true});
for(const ext of ['blend','glb','json'])await cp(path.join(here,'models/C46.'+ext),path.join(out,'models/C46.'+ext));
await cp(path.join(here,'verification.json'),path.join(out,'models/verification.json'));await cp(path.join(repo,'node_modules/three/LICENSE'),path.join(out,'licenses/three.txt'));
const file=path.join(out,'index.html');await writeFile(file,(await readFile(file,'utf8')).replace('</head>','<link rel="stylesheet" href="../../_shared/report.css"><script defer src="../../_shared/report.js"></script></head>'));
