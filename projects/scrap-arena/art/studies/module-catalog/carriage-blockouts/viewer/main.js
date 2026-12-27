import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const $ = id => document.getElementById(id);
const viewport = $('viewport');
const scene = new THREE.Scene();
scene.background = new THREE.Color(0x17222b);
const camera = new THREE.PerspectiveCamera(42,1,.01,100);
const renderer = new THREE.WebGLRenderer({antialias:true, preserveDrawingBuffer:true});
renderer.setPixelRatio(Math.min(devicePixelRatio,2));
renderer.shadowMap.enabled=true;
renderer.shadowMap.type=THREE.PCFShadowMap;
viewport.append(renderer.domElement);
renderer.domElement.setAttribute('aria-label','Interactive assembly model');
const controls = new OrbitControls(camera,renderer.domElement);
controls.target.set(0,.58,-.05);controls.enableDamping=true;controls.minDistance=1.1;controls.maxDistance=7;
scene.add(new THREE.HemisphereLight(0xdce9ff,0x596573,3));
const key=new THREE.DirectionalLight(0xffead1,4);key.position.set(1.5,4,-2);key.castShadow=true;
key.shadow.mapSize.set(2048,2048);key.shadow.camera.left=-3;key.shadow.camera.right=3;key.shadow.camera.top=3;key.shadow.camera.bottom=-3;key.shadow.normalBias=.012;scene.add(key);
const fill=new THREE.DirectionalLight(0xd4e7ff,2);fill.position.set(-3,2,2);scene.add(fill);
const ground=new THREE.Mesh(new THREE.PlaneGeometry(10,10),new THREE.MeshStandardMaterial({color:0x1d2b35,roughness:.9}));
ground.rotation.x=-Math.PI/2;ground.position.y=-.008;ground.receiveShadow=true;scene.add(ground);
const grid=new THREE.GridHelper(6,12,0x74818a,0x354956);grid.position.y=-.005;scene.add(grid);
const loader=new GLTFLoader();
const cache=new Map();let active,selection='C04',playing=false,phase=0,request=0,selectedMesh;
let last=performance.now();
const ray=new THREE.Raycaster(),pointer=new THREE.Vector2();let down;

function view(name){
  const positions={perspective:[2,1.9,-2.8],rear:[-2,1.8,2.5],front:[0,.8,-3.3],side:[3.3,.8,0],top:[0,3.8,.001]};
  camera.position.fromArray(positions[name]);controls.target.set(0,.58,-.05);controls.update();
}
function move(q){
  if(!active)return;
  const {manifest,moving,spring,rest}=active;
  moving.position.copy(rest).addScaledVector(new THREE.Vector3(...manifest.axis),q);
  if(spring) spring.morphTargetInfluences[spring.morphTargetDictionary.Compressed]=q/.15;
  $('travel').value=q;$('travel-value').textContent=q.toFixed(3)+' m';
  $('spring').textContent=manifest.spring?'External spring length: '+(.27-q).toFixed(3)+' m':'Payload follows the carriage.';
  active.q=q;scene.updateMatrixWorld(true);
}
function play(value){playing=value;$('play').setAttribute('aria-pressed',String(value));$('play').textContent=value?'Pause':(selection==='C09'?'Cycle recoil':'Cycle travel');}
function clearSelection(){if(selectedMesh){selectedMesh.material.emissive.setHex(0);selectedMesh=null;}}
async function select(id){
  const revision=++request;play(false);clearSelection();selection=id;
  $('loading').textContent='Loading '+id+'…';$('loading').hidden=false;
  for(const name of ['c04','c09'])$(name).setAttribute('aria-pressed',String(name===id.toLowerCase()));
  try{
    if(!cache.has(id)){
      const response=await fetch('./models/'+id+'.json');if(!response.ok)throw Error('Manifest '+response.status);
      const manifest=await response.json();const gltf=await loader.loadAsync('./models/'+id+'.glb');
      const model=gltf.scene;model.name=id;
      model.traverse(o=>{if(o.isMesh){o.castShadow=true;o.receiveShadow=true;o.material=o.material.clone();}});
      const moving=model.getObjectByName(manifest.moving_body);
      if(!moving)throw Error('Missing moving body');
      const spring=model.getObjectByName('J23_return_spring');
      if(manifest.spring && spring?.morphTargetDictionary?.Compressed===undefined)throw Error('Missing spring morph');
      const sweepBox=new THREE.Box3().setFromObject(moving);
      const helpers=new THREE.Group();
      for(const port of manifest.ports){const owner=model.getObjectByName(port.owner);if(!owner)throw Error('Missing port owner '+port.owner);
        const arrow=new THREE.ArrowHelper(new THREE.Vector3(...port.normal),new THREE.Vector3(...port.position),.18,0x6fe3c2,.04,.025);
        owner.add(arrow);arrow.userData.portHelper=true;helpers.userData.arrows??=[];helpers.userData.arrows.push(arrow);}
      const lo=sweepBox.clone().translate(new THREE.Vector3(...manifest.axis).multiplyScalar(manifest.limits_m[0]));
      const hi=sweepBox.clone().translate(new THREE.Vector3(...manifest.axis).multiplyScalar(manifest.limits_m[1]));
      lo.union(hi);const sweep=new THREE.Box3Helper(lo,0x72d8c0);sweep.visible=false;model.add(sweep);
      // Helpers are excluded from the material-selection and geometry-check reports.
      cache.set(id,{model,manifest,moving,spring,rest:moving.position.clone(),helpers,sweep,q:0});scene.add(model);model.visible=false;
    }
    if(revision!==request)return;
    if(active)active.model.visible=false;
    active=cache.get(id);active.model.visible=true;
    const m=active.manifest;
    $('title').textContent=id==='C04'?'C04 · Disc traverse':'C09 · Recoil platform';
    $('travel').min=m.limits_m[0];$('travel').max=m.limits_m[1];
    $('motion').textContent='Translation along '+(id==='C04'?'+X':'+Z (rearward)');
    $('range').textContent=m.limits_m.map(v=>v.toFixed(2)).join(' to ')+' m';
    $('chain').textContent=id==='C04'?'Chassis → J22 fixed guide → moving carriage → J03 bracket → W04 frame':'Chassis → J23 fixed guide → moving carriage → J03 bracket → W09 frame. Return spring spans fixed guide and carriage.';
    $('result').textContent=m.checks.result==='pass'?m.checks.rigid_pairs+' rigid pairs clear; minimum separating margin '+(m.checks.minimum_separation_m*1000).toFixed(1)+' mm.':'Blocked: '+m.checks.failures.length+' clearance conflicts.';
    $('part').textContent='Click a visible part in the 3D view.';
    for(const extension of ['glb','blend'])$(extension).href='./models/'+id+'.'+extension;
    $('manifest').href='./models/'+id+'.json';
    helpers();move(0);play(false);view(id==='C09'?'rear':'perspective');$('loading').hidden=true;
  }catch(error){if(revision===request)$('loading').textContent='Unable to load model: '+error.message;console.error(error);}
}
function helpers(){if(!active)return;for(const arrow of active.helpers.userData.arrows)arrow.visible=$('ports').checked;active.sweep.visible=$('sweep').checked;}
$('c04').onclick=()=>select('C04');$('c09').onclick=()=>select('C09');
$('travel').oninput=e=>{play(false);move(Number(e.target.value));};
$('play').onclick=()=>{phase=0;play(!playing);};
$('reset').onclick=()=>{play(false);move(0);clearSelection();$('part').textContent='Click a visible part in the 3D view.';view('perspective');};
$('ports').onchange=helpers;$('sweep').onchange=helpers;
document.querySelectorAll('[data-view]').forEach(button=>button.onclick=()=>view(button.dataset.view));
renderer.domElement.addEventListener('pointerdown',e=>{down=[e.clientX,e.clientY];});
renderer.domElement.addEventListener('pointerup',e=>{
  if(!active||!down||Math.hypot(e.clientX-down[0],e.clientY-down[1])>5)return;
  const rect=renderer.domElement.getBoundingClientRect();pointer.set((e.clientX-rect.left)/rect.width*2-1,-(e.clientY-rect.top)/rect.height*2+1);
  ray.setFromCamera(pointer,camera);const hit=ray.intersectObject(active.model,true).find(h=>h.object.isMesh&&h.object.userData.category);
  clearSelection();if(hit){selectedMesh=hit.object;selectedMesh.material.emissive.setHex(0x243b38);$('part').textContent=selectedMesh.name+' · owner: '+selectedMesh.userData.body;}
});
new ResizeObserver(()=>{const w=viewport.clientWidth,h=viewport.clientHeight;renderer.setSize(w,h);camera.aspect=w/h;camera.updateProjectionMatrix();}).observe(viewport);
document.addEventListener('visibilitychange',()=>{last=performance.now();if(document.hidden)play(false);});
function frame(now){requestAnimationFrame(frame);const dt=Math.min((now-last)/1000,.05);last=now;
  if(playing&&active){phase+=dt;const q=selection==='C04'?.25*Math.sin(phase*Math.PI/2):.075*(1-Math.cos(phase*Math.PI));move(q);}
  controls.update();renderer.render(scene,camera);
}
// Read-only inspection hook for reproducible browser verification.
window.carriageBench={snapshot:()=>active?{id:selection,q:active.q,body:active.moving.position.toArray(),spring:active.spring?.morphTargetInfluences[0]??null,meshCount:active.model.getObjectsByProperty('isMesh',true).length,checks:active.manifest.checks.result}:null};
view('perspective');requestAnimationFrame(frame);select('C04');
