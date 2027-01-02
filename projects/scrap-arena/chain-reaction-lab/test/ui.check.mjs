// The page's controls, one by one, in a browser nobody sees: keys, Reset,
// preview, one colour only, and ids that look alike. Time is driven by the
// test, so nothing waits. Needs the repository's `npm ci`.
//   node --test projects/scrap-arena/chain-reaction-lab/test/ui.check.mjs
import assert from 'node:assert/strict'
import { after, before, test } from 'node:test'
import { launchBrowser } from '../../../../desktop/service/test/browser.mjs'

const url = new URL('../index.html', import.meta.url).href
let browser
before(async () => { browser = await launchBrowser() })
after(() => browser?.close())

/** A new page at the first puzzle, or at one of our own. Fails on any error of the page. */
async function open(t, own) {
  const page = await browser.newPage({ viewport: { width: 1600, height: 900 } })
  page.setDefaultTimeout(4000)
  const trouble = []
  page.on('pageerror', (e) => trouble.push(String(e)))
  t.after(async () => {
    await page.close()
    assert.deepEqual(trouble, [])
  })
  await page.clock.install()
  if (own) {
    await page.route('**/puzzles.js', (route) => route.fulfill({
      contentType: 'text/javascript',
      body: `globalThis.ChainLabPuzzles = [${JSON.stringify({ id: 'own', title: 'Own', idea: 'Ours.', preview: true, ...own })}]`,
    }))
  }
  await page.goto(url)
  const at = (selector) => page.locator(selector)
  return {
    page,
    key: (name) => at(`[data-key="${name}"]`),
    node: (id) => at(`[data-node="${id}"]`),
    link: (id) => at(`[data-link="${id}"]`),
    side: () => at('#side').innerText(),
    line: () => at('#line').innerText(),
    title: () => at('#title').innerText(),
    tick: async () => Number((await at('#title').innerText()).match(/Tick (\d+)/)[1]),
    press: async (...keys) => { for (const k of keys) await page.keyboard.press(k) },
    seconds: (n) => page.clock.runFor(n * 1000),
    focused: () => page.evaluate(() => Object.values(document.activeElement.dataset ?? {})[0] ?? null),
  }
}
/** The ways of the first puzzle. Each press goes to the next one. */
async function choose(p, a, h) {
  for (const [id, way] of [['A', a], ['H', h]]) {
    while (!(await p.side()).includes(`${id} sends to ${way}`)) await p.node(id).click()
  }
  await p.page.mouse.move(2, 2)
}

// --- Keys.

test('keys: a letter points at its node, and again at the next one with that letter', async (t) => {
  const p = await open(t)
  await p.key('puzzle2').click()
  await p.press('s')
  assert.equal(await p.focused(), 'S1')
  await p.press('S')
  assert.equal(await p.focused(), 'S2')
  await p.press('s')
  assert.equal(await p.focused(), 'S1')
  await p.press('z')
  assert.equal(await p.focused(), 'S1', 'a letter with no node changes nothing')
  await p.press('Control+m')
  assert.equal(await p.focused(), 'S1', 'nor does a shortcut of the browser')
})

test('keys: Enter and Space press a node, and Space does not scroll', async (t) => {
  const p = await open(t)
  await p.page.setViewportSize({ width: 1600, height: 500 })
  await p.press('a', 'Enter')
  assert.match(await p.side(), /A sends to B/)
  const before = await p.page.evaluate(() => scrollY)
  await p.press('Space')
  assert.match(await p.side(), /A sends to C/)
  assert.equal(await p.page.evaluate(() => scrollY), before)
  assert.equal(await p.focused(), 'A', 'the place is kept after a press')
})

test('keys: one that is held down is one press', async (t) => {
  const p = await open(t)
  await p.press('a')
  for (let i = 0; i < 2; i++) await p.page.keyboard.down('Enter')
  await p.page.keyboard.up('Enter')
  assert.match(await p.side(), /A sends to B/, 'a second press would be C')
  await p.press('h', 'Enter')
  await p.key('start').focus()
  for (let i = 0; i < 2; i++) await p.page.keyboard.down('Enter')
  await p.page.keyboard.up('Enter')
  assert.match(await p.title(), /Running/, 'holding Enter on Start does not pause it again')
})

test('keys: the place is kept while ticks go by, and a node cannot be changed by then', async (t) => {
  const p = await open(t)
  await choose(p, 'C', 'G')
  await p.key('start').click()
  await p.press('h')
  await p.seconds(3)
  assert.equal(await p.tick(), 3)
  assert.equal(await p.focused(), 'H')
  await p.press('Enter')
  await p.key('reset').click()
  assert.match(await p.side(), /H sends to G/)
})

test('keys: everything that can be pressed is reached with Tab, in the order of the page', async (t) => {
  const p = await open(t)
  await p.key('puzzle2').click()
  await p.page.locator('h1').click() // Tab goes on from there
  const wanted = await p.page.evaluate(() => [...document.querySelectorAll('button, [role="button"]')].map((e) => Object.values(e.dataset)[0]))
  const seen = []
  for (let i = 0; i < wanted.length; i++) {
    await p.press('Tab')
    seen.push(await p.focused())
  }
  assert.deepEqual(seen, wanted)
  assert.ok(seen.includes('S2') && seen.includes('P-M') && seen.includes('token0'))
})

// --- Reset.

test('reset: from running, paused, solved and stalled it goes to tick 0, and nothing runs on', async (t) => {
  const p = await open(t)
  // The browser writes the spaces in a class again when one is switched on or off.
  const board = async () => (await p.page.locator('#board').innerHTML()).replace(/class="([^"]*)"/g, (_, names) => `class="${names.split(/\s+/).filter(Boolean).join(' ')}"`)
  const fresh = async () => [await p.title(), await p.side(), await board()]
  for (const [way, seconds, hold] of [['C', 4, false], ['C', 4, true], ['C', 20, false], ['B', 20, false]]) {
    await choose(p, way, 'G')
    await p.page.evaluate(() => document.activeElement.blur())
    const before = await fresh()
    await p.key('start').click()
    await p.seconds(seconds)
    if (hold) await p.key('pause').click()
    assert.ok((await p.tick()) >= 4)
    await p.key('reset').click()
    await p.page.mouse.move(2, 2)
    await p.seconds(5)
    assert.deepEqual(await fresh(), before, `${way}, ${seconds} s`)
  }
})

test('reset: after a replay it gives back the choices made since, not those of the replay', async (t) => {
  const p = await open(t)
  await choose(p, 'B', 'G')
  await p.key('start').click()
  await p.seconds(20)
  await p.key('reset').click()
  await choose(p, 'C', 'X')
  await p.key('replay').click()
  await p.seconds(20)
  assert.equal(await p.line(), 'Stalled at tick 6: G needs 2 pulses, has 1')
  await p.key('reset').click()
  await p.page.mouse.move(2, 2)
  assert.match(await p.side(), /A sends to C\nH sends to X/)
})

test('reset: another puzzle stops the run, and each puzzle keeps its own choices', async (t) => {
  const p = await open(t)
  await choose(p, 'C', 'G')
  await p.key('start').click()
  await p.seconds(3)
  await p.key('puzzle1').click()
  await p.seconds(5)
  assert.match(await p.title(), /Single file.*Setup/)
  assert.equal(await p.tick(), 0)
  await p.key('token0').click()
  await p.link('S-A').press('Enter')
  await p.key('puzzle0').click()
  assert.match(await p.side(), /A sends to C\nH sends to G/)
  await p.key('puzzle1').click()
  assert.match(await p.side(), /\+1 on S to A\n\+1 not placed/)
})

test('time: a second is a tick, however often it is paused', async (t) => {
  const p = await open(t)
  await choose(p, 'C', 'G')
  await p.key('start').click()
  for (let i = 0; i < 6; i++) await p.key('pause').click() // ends as it began, running
  await p.seconds(3)
  assert.equal(await p.tick(), 3)
  await p.key('pause').click()
  await p.seconds(5)
  assert.equal(await p.tick(), 3)
  await p.key('step').click()
  await p.seconds(5)
  assert.equal(await p.tick(), 4, 'a step moves one tick and stops')
})

// --- Preview.

test('preview: for every choice it says what the run then does, and changes nothing', async (t) => {
  const p = await open(t)
  for (const a of ['B', 'C']) {
    for (const h of ['G', 'X']) {
      await choose(p, a, h)
      const setup = await p.side()
      await p.key('start').hover()
      const told = (await p.side()).split('\n').filter(Boolean)
      assert.equal(told[0], 'If you start')
      assert.match(await p.title(), /preview[\s\S]*Tick 0/)
      await p.page.mouse.move(2, 2)
      assert.equal(await p.side(), setup, 'the choices are back when the mouse leaves')
      await p.key('start').click()
      await p.seconds(20)
      const ran = (await p.side()).split('\n').filter(Boolean)
      assert.deepEqual([...ran.slice(1), await p.line()], told.slice(1), `${a}, ${h}`)
      await p.key('reset').click()
    }
  }
})

test('preview: by keyboard too; not with a way missing; only in the first puzzle', async (t) => {
  const p = await open(t)
  await p.key('start').focus()
  assert.match(await p.side(), /Your choices/, 'a way is missing')
  await choose(p, 'B', 'G')
  await p.key('reset').focus()
  await p.key('start').focus()
  assert.match(await p.side(), /If you start/)
  await p.press('Shift+Tab')
  assert.match(await p.side(), /Your choices/)
  for (const other of ['puzzle1', 'puzzle2']) {
    await p.key(other).click()
    await p.key('start').hover()
    assert.match(await p.side(), /Your choices/, other)
  }
})

// --- One colour only. The same node in each state, and each kind, as pictures.

// The board at its own size, so that two nodes alike give the same picture wherever they stand.
const ONE_COLOUR = `:root { --line: #ecebe6; --dim: #ecebe6; --ink: #ecebe6; --flux: #ecebe6 }
  .board svg { width: 900px; height: 580px; max-height: none }`
/** The square round a node. */
async function picture(p, id) {
  const box = await p.node(id).locator('.outline').boundingBox()
  const [x, y] = [box.x + box.width / 2, box.y + box.height / 2]
  return (await p.page.screenshot({ clip: { x: Math.round(x) - 70, y: Math.round(y) - 70, width: 140, height: 140 } })).toString('base64')
}
/** How many of the pixels of two pictures differ. */
const differ = (p, a, b) => p.page.evaluate(async ([one, two]) => {
  const read = async (data) => {
    const image = new Image()
    image.src = `data:image/png;base64,${data}`
    await image.decode()
    const canvas = Object.assign(document.createElement('canvas'), { width: 140, height: 140 })
    const context = canvas.getContext('2d')
    context.drawImage(image, 0, 0)
    return context.getImageData(0, 0, 140, 140).data
  }
  const [first, second] = [await read(one), await read(two)]
  let count = 0
  for (let i = 0; i < first.length; i += 4) if (Math.abs(first[i] - second[i]) > 60) count++
  return count
}, [a, b])
async function allDiffer(p, pictures) {
  const names = Object.keys(pictures)
  for (const [i, a] of names.entries()) {
    for (const b of names.slice(i + 1)) {
      const count = await differ(p, pictures[a], pictures[b])
      assert.ok(count > 30, `${a} and ${b} look alike: ${count} pixels differ`)
    }
  }
}

test('one colour: the six states and a faded charge are all told apart', async (t) => {
  const node = (id, kind, more) => ({ id, kind, ...more })
  const link = (from, to, length, n = '') => ({ id: `${from}-${to}${n}`, from, to, length })
  const p = await open(t, {
    puzzle: {
      nodes: [node('S', 'source'), node('N', 'narrow', { need: 2 }), node('J', 'narrow', { need: 2 }), node('M', 'meet', { need: 2 }), node('G', 'relay', { goal: true })],
      links: [link('S', 'N', 1), link('S', 'N', 3, 'b'), link('S', 'J', 1), link('S', 'J', 1, 'b'), link('S', 'M', 1), link('S', 'G', 9)],
    },
    board: { nodes: { S: [80, 480], N: [250, 130], J: [450, 130], M: [650, 130], G: [820, 480] }, corners: {} },
  })
  await p.page.addStyleTag({ content: `${ONE_COLOUR} .link, .next { visibility: hidden }` })
  const shots = { idle: await picture(p, 'N') }
  const idleMeet = await picture(p, 'M')
  await p.key('start').click()
  await p.key('pause').click()
  await p.page.evaluate(() => document.activeElement.blur())
  const step = async () => p.page.evaluate(() => document.querySelector('[data-key="step"]').click())
  const until = async (tick) => { while ((await p.tick()) < tick) await step() }
  await until(2)
  shots.charging = await picture(p, 'N')
  // J stands elsewhere on the board: its letter is the same size, and hidden in both below.
  const faded = await picture(p, 'M')
  await until(4)
  shots.primed = await picture(p, 'N')
  await until(5)
  shots.firing = await picture(p, 'N')
  await until(6)
  shots.spent = await picture(p, 'N')
  await p.page.evaluate(() => { document.querySelector('[data-node="J"] .letter').textContent = 'N' })
  shots.jammed = await picture(p, 'J')
  await allDiffer(p, shots)
  await allDiffer(p, { idle: idleMeet, faded })
})

test('one colour: the kinds, the goal mark and the arm of a selector are told apart', async (t) => {
  const kinds = ['source', 'relay', 'collector', 'meet', 'narrow', 'selector']
  const nodes = kinds.map((kind, i) => ({ id: `K${i}`, kind, ...(['collector', 'meet', 'narrow'].includes(kind) && { need: 1 }) }))
  const p = await open(t, {
    puzzle: { nodes: [...nodes, { id: 'R', kind: 'relay' }, { id: 'G', kind: 'relay', goal: true }], links: [{ id: 'K5-G', from: 'K5', to: 'G', length: 1 }] },
    board: { nodes: { ...Object.fromEntries(nodes.map((n, i) => [n.id, [100 + (i % 3) * 200, 120 + Math.floor(i / 3) * 200]])), R: [750, 120], G: [750, 320] }, corners: {} },
  })
  await p.page.addStyleTag({ content: `${ONE_COLOUR} svg text { visibility: hidden } .link { visibility: hidden }` })
  const shots = {}
  for (const [i, kind] of kinds.entries()) {
    if (kind !== 'selector') shots[kind] = await picture(p, `K${i}`)
  }
  shots['relay that is a goal'] = await picture(p, 'G')
  // A selector is told from a relay by its "?" and then by its arm.
  await p.page.addStyleTag({ content: 'svg text.mark { visibility: visible }' })
  shots['selector, no way yet'] = await picture(p, 'K5')
  await p.press('k', 'k', 'k', 'k', 'k', 'k', 'Enter')
  await p.page.evaluate(() => document.activeElement.blur())
  shots['selector, set'] = await picture(p, 'K5')
  assert.equal(await differ(p, shots.relay, await picture(p, 'R')), 0, 'two relays are the same picture')
  await allDiffer(p, shots)
})

test('one colour: a closed gate and an open one are told apart', async (t) => {
  const p = await open(t)
  await p.page.addStyleTag({ content: `${ONE_COLOUR} svg text, .node, .pulse { visibility: hidden }` })
  await p.key('puzzle2').click()
  const gate = async () => {
    const box = await p.link('P-M').locator('.wire').boundingBox()
    const clip = { x: Math.round(box.x + box.width / 2) - 70, y: Math.round(box.y + box.height / 2) - 70, width: 140, height: 140 }
    return (await p.page.screenshot({ clip })).toString('base64')
  }
  const closed = await gate()
  await p.key('start').click()
  await p.seconds(20)
  await p.page.mouse.move(2, 2)
  assert.match(await p.side(), /P to M opens/)
  await allDiffer(p, { closed, open: await gate() })
})

test('contrast: words and lines at least 4.5 to 1, on both backgrounds', async (t) => {
  const p = await open(t)
  const light = await p.page.evaluate(() => Object.fromEntries(['ground', 'panel', 'dim', 'ink', 'flux'].map((name) => {
    const hex = getComputedStyle(document.documentElement).getPropertyValue(`--${name}`).trim()
    const [r, g, b] = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255).map((c) => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4))
    return [name, 0.2126 * r + 0.7152 * g + 0.0722 * b]
  })))
  for (const back of ['ground', 'panel']) {
    for (const front of ['dim', 'ink', 'flux']) {
      const ratio = (light[front] + 0.05) / (light[back] + 0.05)
      assert.ok(ratio >= 4.5, `${front} on ${back}: ${ratio.toFixed(1)}`)
    }
  }
})

// --- Ids that look alike.

test('ids: S, S1, S10 and a node named like a word of the language are each themselves', async (t) => {
  const ids = ['S', 'S1', 'S10', 'constructor']
  const p = await open(t, {
    puzzle: {
      nodes: [...ids.map((id) => ({ id, kind: 'source' })), { id: 'toString', kind: 'meet', need: 2 }, { id: 'G', kind: 'collector', need: 4, goal: true }],
      links: [...ids.map((id) => ({ id: `${id}-G`, from: id, to: 'G', length: 1 })), { id: 'valueOf', from: 'S', to: 'toString', length: 1 }],
      tokens: [2],
      dials: { S1: 3, S10: 3 },
    },
    board: { nodes: { S: [80, 80], S1: [80, 200], S10: [80, 320], constructor: [80, 440], toString: [450, 80], G: [700, 300] }, corners: {} },
  })
  await p.press('s')
  assert.equal(await p.focused(), 'S')
  await p.press('s', 's', 'Enter')
  assert.equal(await p.focused(), 'S10')
  assert.match(await p.side(), /S1 starts in tick 0\nS10 starts in tick 1/)
  await p.link('S1-G').press('Enter')
  assert.match(await p.side(), /\+2 on S1 to G/)
  await p.key('start').click()
  await p.seconds(20)
  // S and constructor arrive at 2, S10 at 3, S1 with its token at 4.
  assert.equal(await p.line(), 'Solved at tick 5')
  assert.match(await p.side(), /1\nS fires\nS1 fires\nconstructor fires\n2\nG 2 of 4\ntoString faded, 1 of 2\nS10 fires\n3\nG 3 of 4\n5\nG fires/)
})
