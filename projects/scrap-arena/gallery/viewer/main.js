// The gallery's pages, drawn from list.js. The address after # says which one is open.
// Each computer builds list.js and the files it names, so it can be missing.
const listed = await new Promise(resolve => document.head.append(
  Object.assign(document.createElement('script'), { src: './list.js', onload: () => resolve(true), onerror: () => resolve(false) })));
const { assets, vehicles, planned } = listed ? window.GALLERY : { assets: [], vehicles: [], planned: [] };
const view = document.getElementById('view');
const byPath = new Map(assets.flatMap(asset => [[asset.path, asset], ...(asset.before ? [[asset.before.path, asset]] : [])]));
const TYPES = { image: 'Images', video: 'Video', sound: 'Sound', model: '3D models' };
const STATUS = { approved: 'Approved', waiting: 'Waiting for the owner', old: 'Old study' };
const PAGE = 48;
const filter = { type: '', subject: '', status: '' };
let references = {}, shown = PAGE, close3D = () => {};

function el(tag, props = {}, ...children) {
  const node = document.createElement(tag);
  for (const [key, value] of Object.entries(props)) {
    if (value === undefined || value === false) continue;
    if (key.startsWith('on')) node.addEventListener(key.slice(2), value);
    else if (key in node && key !== 'list') node[key] = value;
    else node.setAttribute(key, value);
  }
  node.append(...children.flat().filter(child => child !== undefined && child !== null && child !== false));
  return node;
}
const url = src => src.split('/').map(encodeURIComponent).join('/');
const badge = status => el('span', { className: `badge ${status}` }, STATUS[status]);
const missing = text => el('p', { className: 'missing' }, el('strong', {}, 'Missing. '), text);
const nameOf = id => vehicles.find(vehicle => vehicle.id === id)?.name;
const three = () => import('./scene.js');

function picture(src, alt, caption) {
  return el('figure', {}, el('img', { loading: 'lazy', decoding: 'async', alt, src: url(src) }), caption && el('figcaption', {}, caption));
}

const thumbnails = new IntersectionObserver(entries => {
  for (const entry of entries) if (entry.isIntersecting) {
    thumbnails.unobserve(entry.target);
    three().then(scene => scene.thumbnail(entry.target, url(entry.target.dataset.src))).catch(error => console.error(error));
  }
}, { rootMargin: '200px' });

function media(asset) {
  const alt = [asset.title, nameOf(asset.vehicle), asset.note].filter(Boolean).join('. ');
  if (asset.before) return [picture(asset.before.src, `Before: ${alt}`, 'Before'), picture(asset.src, `After: ${alt}`, 'After')];
  if (asset.type === 'image') return picture(asset.src, alt);
  if (asset.type === 'video') return el('video', { controls: true, preload: 'metadata', playsInline: true, src: url(asset.src), 'aria-label': asset.title });
  if (asset.type === 'sound') return el('audio', { controls: true, preload: 'none', src: url(asset.src), 'aria-label': asset.title });
  const canvas = el('canvas', { width: 480, height: 300, role: 'img', 'aria-label': `3D model: ${asset.title}`, onclick: () => openModel(asset) });
  canvas.dataset.src = asset.src;
  thumbnails.observe(canvas);
  return canvas;
}

function card(asset, { note, chosen } = {}) {
  return el('article', { className: `asset${asset.before ? ' pair' : ''}${chosen ? ' chosen' : ''}` },
    el('div', { className: 'media' }, media(asset)),
    el('div', { className: 'words' },
      el('h3', {}, asset.title),
      el('div', {}, badge(asset.status), el('span', { className: 'date' }, asset.date)),
      chosen && el('p', {}, el('strong', {}, 'Chosen')),
      el('p', {}, note || asset.note),
      asset.type === 'model' && el('button', { type: 'button', onclick: () => openModel(asset) }, 'Open in 3D'),
      asset.vehicle && !location.hash.startsWith('#/vehicle/') && el('a', { href: `#/vehicle/${asset.vehicle}` }, nameOf(asset.vehicle)),
      el('code', {}, asset.path)));
}
const grid = (list, options) => el('div', { className: 'grid' }, list.map(asset => card(asset, options)));

/** A 3D view in a box of the page. Returns what ends it. */
async function show3D(box, model, controls) {
  const status = el('p', { role: 'status' }, 'Loading the model…');
  box.append(status);
  try {
    const scene = await three();
    if (!box.isConnected) return () => {};
    const viewer = scene.createViewer(box);
    await viewer.show(model);
    status.remove();
    controls?.(viewer);
    return () => viewer.dispose();
  } catch (error) {
    status.textContent = `The model cannot be shown: ${error.message}`;
    console.error(error);
    return () => {};
  }
}

function viewButtons(viewer) {
  const turn = el('button', { type: 'button', 'aria-pressed': 'false', onclick: () => turn.setAttribute('aria-pressed', String(viewer.turn())) }, 'Turn');
  return [...['Three-quarter', 'Front', 'Side', 'Top'].map(name => el('button', { type: 'button', onclick: () => viewer.look(name) }, name)), turn];
}

async function openModel(asset) {
  const box = el('div', { className: 'viewport' }), buttons = el('div', { className: 'buttons' });
  let end = () => {};
  const dialog = el('dialog', { className: 'model', 'aria-label': asset.title, onclose: () => { end(); dialog.remove(); } },
    el('header', {}, el('h2', {}, asset.title), el('button', { type: 'button', onclick: () => dialog.close() }, 'Close')), box, buttons);
  document.body.append(dialog);
  dialog.showModal();
  end = await show3D(box, { parts: [{ src: url(asset.src) }] }, viewer => buttons.append(...viewButtons(viewer),
    el('a', { href: url(asset.src), download: asset.path.split('/').pop() }, 'Download')));
  if (!dialog.open) end();
}

function choice(label, key, options) {
  const select = el('select', { onchange: () => { filter[key] = select.value; shown = PAGE; drawAssets(); } },
    el('option', { value: '' }, 'All'), options.map(([value, text]) => el('option', { value, selected: filter[key] === value }, text)));
  return el('label', {}, label, select);
}

function drawAssets() {
  const list = assets.filter(asset => Object.entries(filter).every(([key, value]) => !value || asset[key] === value));
  const results = el('div', {}, grid(list.slice(0, shown)),
    list.length > shown && el('div', { className: 'more' }, el('button', { type: 'button', onclick: () => { shown += PAGE; drawAssets(); } }, 'Show more')));
  view.querySelector('#results').replaceChildren(results);
  view.querySelector('#found').textContent = list.length ? `Showing ${Math.min(shown, list.length)} of ${list.length}, newest first.` : 'No asset matches these filters.';
  for (const button of view.querySelectorAll('[data-type]')) button.setAttribute('aria-pressed', String(button.dataset.type === filter.type));
}

function assetsPage() {
  const type = (value, text) => {
    const button = el('button', { type: 'button', onclick: () => { filter.type = value; shown = PAGE; drawAssets(); } }, text);
    button.dataset.type = value;
    return button;
  };
  const subjects = [...new Set(assets.map(asset => asset.subject))].sort();
  view.replaceChildren(
    el('div', { className: 'filters', role: 'group', 'aria-label': 'Type' }, type('', 'All types'), Object.entries(TYPES).map(([value, text]) => type(value, text))),
    el('div', { className: 'filters' }, choice('Subject', 'subject', subjects.map(subject => [subject, subject])), choice('Status', 'status', Object.entries(STATUS))),
    el('p', { className: 'meta', id: 'found', role: 'status' }), el('div', { id: 'results' }));
  drawAssets();
}

const stages = vehicle => [['Reference', references[vehicle.id]], ['Sketches', vehicle.sketches.length], ['3D model', vehicle.modules.length],
  ['Three finishes', vehicle.finishes.length], ['Turntable', vehicle.turntable.length], ['Audio', vehicle.sounds.length]];

/** The picture that stands for a vehicle in the list. */
function cover(vehicle) {
  const own = assets.filter(asset => asset.vehicle === vehicle.id && asset.type === 'image');
  return byPath.get(vehicle.finishes[1]?.still) || own.find(asset => asset.status === 'approved' && /three_quarter/.test(asset.path))
    || own.find(asset => asset.status === 'approved') || own.find(asset => /tank\.png$|three_quarter/.test(asset.path)) || own[0];
}

function vehiclesPage() {
  view.replaceChildren(
    el('div', { className: 'grid' }, vehicles.map(vehicle => {
      const face = cover(vehicle);
      return el('article', { className: 'asset' },
        el('div', { className: 'media' }, face && picture(face.src, vehicle.name)),
        el('div', { className: 'words' }, el('h3', {}, el('a', { href: `#/vehicle/${vehicle.id}` }, vehicle.name)),
          el('div', {}, badge(vehicle.status.state), el('span', { className: 'date' }, vehicle.status.date)),
          el('p', {}, vehicle.about),
          el('ul', { className: 'stages', 'aria-label': 'Stages' }, stages(vehicle).map(([name, has]) =>
            el('li', { className: has ? '' : 'none' }, name + (has ? '' : name === 'Reference' ? ': not on this computer' : ': missing'))))));
    })),
    el('h2', {}, 'Asked for, not modelled yet'),
    el('p', {}, 'From the owner’s sheet of vehicles: ', planned.flatMap((item, index) => [index ? ', ' : '',
      el('a', { href: `https://github.com/BadswormWorkspace/Workspace/issues/${item.issue}`, target: '_blank', rel: 'noreferrer' }, `${item.name} (#${item.issue})`)]), '.'));
}

function vehiclePage(vehicle) {
  const used = new Set([...vehicle.sketches.map(sketch => sketch.path), ...vehicle.finishes.map(finish => finish.still)]);
  const others = assets.filter(asset => asset.vehicle === vehicle.id && asset.type !== 'sound' && !used.has(asset.path) && !vehicle.turntable.includes(asset.path));
  const section = (title, ...content) => [el('h2', {}, title), ...content];
  const box = el('div', { className: 'viewport' }), finishes = el('div', { className: 'buttons group', role: 'group', 'aria-label': 'Finish' }),
    looks = el('div', { className: 'buttons group' });
  const reference = references[vehicle.id];
  view.replaceChildren(
    el('p', {}, el('a', { href: '#/vehicles' }, '← All vehicles')),
    el('h2', {}, vehicle.name), el('p', {}, vehicle.about),
    ...section('1. Reference', reference ? el('div', { className: 'grid' }, el('article', { className: 'asset' }, el('div', { className: 'media' }, picture(reference, `The owner's reference for ${vehicle.name}`)),
      el('div', { className: 'words' }, el('p', {}, 'The owner’s image. It is on this computer only: it is not in the repository.'))))
      : el('p', { className: 'missing' }, el('strong', {}, 'Not on this computer. '), 'The owner’s reference images are not in the repository. If there is one for this vehicle, build.mjs --references brings it here.')),
    ...section('2. Sketches', vehicle.sketches.length ? el('div', { className: 'grid' }, vehicle.sketches.map(sketch => card(byPath.get(sketch.path), sketch)))
      : missing('No sketch of this vehicle is in the repository.')),
    ...section('3. 3D model and finishes', box, finishes, looks,
      vehicle.finishes.length ? el('div', { className: 'grid' }, vehicle.finishes.map(finish => card(byPath.get(finish.still))))
        : missing('This vehicle has no scrap, industrial and painted finishes yet.')),
    ...section('4. Turntable video', vehicle.turntable.length ? grid(vehicle.turntable.map(path => byPath.get(path))) : missing('No turntable video has been made.')),
    ...section('5. Audio', vehicle.sounds.length ? grid(vehicle.sounds.map(path => byPath.get(path))) : missing('This vehicle has no sound of its own yet.')),
    ...section('6. Status', el('p', {}, badge(vehicle.status.state), el('span', { className: 'date' }, vehicle.status.date)),
      el('p', {}, vehicle.status.text, ' ', el('code', {}, vehicle.status.evidence))),
    ...Object.entries({ approved: 'Other renders and captures', waiting: 'Waiting for the owner', old: 'Earlier versions' }).flatMap(([status, title]) => {
      const list = others.filter(asset => asset.status === status);
      if (!list.length) return [];
      const details = el('details', { ontoggle: () => { if (details.open && details.children.length === 1) details.append(grid(list)); } }, el('summary', {}, title));
      return [details];
    }));
  const parts = vehicle.modules.map(module => ({ ...module, src: url(module.src) }));
  show3D(box, { parts, cellSize: vehicle.cellSize }, viewer => {
    const options = [['As modelled', null], ...vehicle.finishes.map(finish => [finish.name.replace(/^l(\d)-?/, 'L$1 ').trim(), finish.colours])];
    finishes.append(...options.map(([name, colours], index) => {
      const button = el('button', { type: 'button', 'aria-pressed': String(!index), onclick: () => {
        viewer.paint(colours);
        for (const other of finishes.children) other.setAttribute('aria-pressed', String(other === button));
      } }, name);
      return button;
    }));
    looks.append(...viewButtons(viewer));
  }).then(end => { if (box.isConnected) close3D = end; else end(); });
}

function route() {
  close3D(); close3D = () => {};
  if (!listed) {
    view.replaceChildren(el('p', { className: 'missing' }, el('strong', {}, 'The gallery is not built on this computer. '),
      'The assets are not on GitHub. From the repository root, run ', el('code', {}, 'npm run assets -- restore'), ' and then ',
      el('code', {}, 'node projects/scrap-arena/gallery/build.mjs'), '.'));
    return;
  }
  const [, page, id] = location.hash.split('/');
  const vehicle = page === 'vehicle' && vehicles.find(candidate => candidate.id === id);
  for (const link of document.querySelectorAll('.tabs a')) {
    if ((link.hash === '#/vehicles') === (page === 'vehicles' || !!vehicle)) link.setAttribute('aria-current', 'page'); else link.removeAttribute('aria-current');
  }
  if (vehicle) vehiclePage(vehicle); else if (page === 'vehicles') vehiclesPage(); else assetsPage();
}

window.addEventListener('hashchange', () => { route(); scrollTo(0, 0); });
// Only a computer that has the owner's reference images has this file.
const local = el('script', { src: './local/references.js', onload: () => { references = window.GALLERY_REFERENCES || {}; route(); }, onerror: route });
document.head.append(local);
