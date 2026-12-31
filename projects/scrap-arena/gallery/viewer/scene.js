// The 3D views: a model file, or a vehicle put together from its modules as the game does.
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const loader = new GLTFLoader();
const VIEWS = { 'Three-quarter': [-0.75, 0.55, -1], Front: [0, 0.15, -1], Side: [-1, 0.15, 0], Top: [0, 1, -0.001] };

function stage() {
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x17222b);
  scene.add(new THREE.HemisphereLight(0xdce9ff, 0x596573, 2.6));
  const key = new THREE.DirectionalLight(0xffead1, 3.4);
  key.position.set(-3, 6, -4);
  const fill = new THREE.DirectionalLight(0xd4e7ff, 1.4);
  fill.position.set(4, 2, 3);
  scene.add(key, fill);
  return scene;
}

/** As RobotModule.facing_basis: a module faces -Z, turned to where the design points it. */
function facing([x, y, z]) {
  if (y) return new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(1, 0, 0), y > 0 ? Math.PI / 2 : -Math.PI / 2);
  return new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), Math.atan2(-x, -z));
}

/** Loads a model: whole files, or a vehicle's modules, whose cubes stand by their names. */
async function load({ parts, cellSize }) {
  const group = new THREE.Group(), files = new Map();
  for (const part of parts) if (!files.has(part.src)) files.set(part.src, loader.loadAsync(part.src));
  for (const part of parts) {
    const model = (await files.get(part.src)).scene.clone(true);
    if (part.cell) {
      const turned = facing(part.facing);
      model.traverse(node => {
        // The game's shader draws front faces only. Here the back of a cut face would
        // flicker through the skin 0.1 mm above it.
        for (const material of [node.material].flat().filter(Boolean)) material.side = THREE.FrontSide;
        const cell = /^cell_(-?\d+)_(-?\d+)_(-?\d+)$/.exec(node.name);
        if (!cell) return;
        const at = new THREE.Vector3(...cell.slice(1).map(Number)).applyQuaternion(turned).add(new THREE.Vector3(...part.cell)).addScalar(0.5);
        node.position.copy(at.multiplyScalar(cellSize));
        node.quaternion.copy(turned);
      });
    }
    group.add(model);
  }
  const box = new THREE.Box3().setFromObject(group), size = box.getSize(new THREE.Vector3()), middle = box.getCenter(new THREE.Vector3());
  return { group, box, middle, radius: size.length() / 2 || 1 };
}

/** Keeps the near plane close to the model, so that depth tells 0.1 mm apart: a cut face from the skin. */
function fit(camera, model) {
  const away = camera.position.distanceTo(model.middle);
  camera.near = Math.max(away - model.radius * 1.2, model.radius / 50);
  camera.far = away + model.radius * 12;
  camera.updateProjectionMatrix();
}

function look(camera, model, name) {
  const away = new THREE.Vector3(...VIEWS[name]).normalize();
  const angle = Math.min(camera.fov * Math.PI / 360, Math.atan(Math.tan(camera.fov * Math.PI / 360) * camera.aspect));
  camera.position.copy(model.middle).addScaledVector(away, model.radius / Math.sin(angle) * 0.92);
  camera.lookAt(model.middle);
  fit(camera, model);
}

function free(object) {
  object.traverse(node => { node.geometry?.dispose(); for (const material of [node.material].flat().filter(Boolean)) material.dispose(); });
}

export function createViewer(box) {
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.domElement.setAttribute('aria-label', '3D model. Drag to turn it, scroll or pinch to come closer.');
  box.prepend(renderer.domElement);
  const scene = stage(), camera = new THREE.PerspectiveCamera(36, 1, 0.01, 200), controls = new OrbitControls(camera, renderer.domElement);
  controls.enableDamping = true;
  controls.autoRotateSpeed = 2.4;
  let model, stopped = false;
  const materials = new Map();
  const resize = () => {
    if (!box.clientWidth) return;
    renderer.setSize(box.clientWidth, box.clientHeight, false);
    camera.aspect = box.clientWidth / box.clientHeight;
    camera.updateProjectionMatrix();
  };
  const watcher = new ResizeObserver(resize);
  watcher.observe(box);
  resize();
  renderer.setAnimationLoop(() => {
    controls.update();
    if (model) fit(camera, model);
    renderer.render(scene, camera);
  });
  return {
    async show(what) {
      model = await load(what);
      if (stopped) { free(model.group); return; }
      scene.add(model.group);
      const floor = new THREE.GridHelper(Math.ceil(model.radius * 4), Math.ceil(model.radius * 4), 0x74818a, 0x354956);
      floor.position.set(model.middle.x, model.box.min.y - 0.002, model.middle.z);
      scene.add(floor);
      model.group.traverse(node => {
        for (const material of [node.material].flat().filter(Boolean)) materials.set(material, material.color?.clone());
      });
      this.look('Three-quarter');
    },
    look(name) { controls.target.copy(model.middle); look(camera, model, name); controls.update(); },
    turn() { controls.autoRotate = !controls.autoRotate; return controls.autoRotate; },
    /** Paints the materials a finish names; none gives back the model's own colours. */
    paint(colours) {
      for (const [material, own] of materials) {
        const colour = colours?.[material.name];
        if (colour) material.color.setRGB(...colour, THREE.SRGBColorSpace); else if (own) material.color.copy(own);
      }
    },
    dispose() {
      stopped = true;
      renderer.setAnimationLoop(null); watcher.disconnect(); controls.dispose();
      free(scene); renderer.dispose(); renderer.forceContextLoss(); renderer.domElement.remove();
    },
  };
}

// One renderer draws every thumbnail, one at a time: a browser allows few of them.
let small, queue = Promise.resolve();
export function thumbnail(canvas, src) {
  queue = queue.then(async () => {
    if (!canvas.isConnected) return;
    small ||= new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
    small.setSize(canvas.width, canvas.height, false);
    const scene = stage(), camera = new THREE.PerspectiveCamera(36, canvas.width / canvas.height, 0.01, 200);
    const model = await load({ parts: [{ src }] });
    scene.add(model.group);
    look(camera, model, 'Three-quarter');
    small.render(scene, camera);
    canvas.getContext('2d').drawImage(small.domElement, 0, 0, canvas.width, canvas.height);
    free(scene);
  }).catch(error => console.error(src, error));
  return queue;
}
