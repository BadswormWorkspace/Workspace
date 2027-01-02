// The page's controls, one by one, in a browser nobody sees: keys, Reset,
// preview, what the screen says, one colour only, and ids that look alike. Time
// is driven by the test, so nothing waits. Needs the repository's `npm ci`.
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
  assert.equal(await p.line(), 'Replay: Stalled at tick 6: G needs 2 pulses, has 1')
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
  assert.match(await p.side(), /Delay \+1 on S to A\nDelay \+1 not placed/)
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

// --- What the screen says to somebody who sees it for the first time.

test('words: before the start it says what to press, for all that can be pressed', async (t) => {
  const p = await open(t)
  assert.equal(await p.line(), 'Press A and H to choose their ways')
  assert.match(await p.side(), /Press A or H: each press turns it to its next way/)
  await p.node('A').click()
  assert.equal(await p.line(), 'Press H to choose its way')
  await p.key('puzzle1').click()
  assert.match(await p.side(), /A delay makes a link longer: press it, then the link/)
  await p.key('puzzle2').click()
  assert.match(await p.side(), /Press S2: it starts one tick later, and after 9 at 0 again/)
  assert.match(await p.side(), /A delay makes a link longer/)
  await p.key('start').click()
  assert.doesNotMatch(await p.side(), /Press|press/, 'nothing of that can be pressed while it runs')
})

test('words: a token says that it is a delay, before and after it is pressed', async (t) => {
  const p = await open(t)
  for (const [puzzle, ticks, longer] of [['puzzle1', 1, '1 tick'], ['puzzle2', 2, '2 ticks']]) {
    await p.key(puzzle).click()
    assert.equal(await p.key('token0').innerText(), `Delay +${ticks}`)
    await p.key('token0').click()
    assert.equal(await p.line(), `Now press a link: it gets ${longer} longer`)
  }
})

test('words: a jam is told with its own tick, also when the run ends later', async (t) => {
  const p = await open(t)
  await p.key('puzzle1').click()
  await p.key('start').click()
  await p.seconds(20)
  assert.match(await p.side(), /\n6\n(.{3,}\n)*N jams/)
  assert.equal(await p.line(), 'Stalled at tick 8: N jammed at tick 6, two or more pulses in one tick')
})

test('words: a replay says so from its first tick to its end, and only a replay does', async (t) => {
  const p = await open(t)
  await p.key('puzzle2').click()
  for (let i = 0; i < 3; i++) await p.node('S2').click()
  await p.link('S2-P').press('Enter')
  const told = async () => [/, a replay of the last run with its choices/.test(await p.title()), (await p.line()).startsWith('Replay: ')]
  await p.key('start').click()
  assert.deepEqual(await told(), [false, false])
  await p.seconds(20)
  assert.equal(await p.line(), 'Solved at tick 12')
  await p.key('reset').click()
  await p.node('S2').click()
  await p.key('replay').click()
  assert.deepEqual(await told(), [true, true], 'running')
  await p.key('pause').click()
  assert.deepEqual(await told(), [true, true], 'paused')
  await p.key('pause').click()
  await p.seconds(20)
  assert.deepEqual(await told(), [true, true], 'ended')
  assert.equal(await p.line(), 'Replay: Solved at tick 12')
  await p.key('reset').click()
  assert.deepEqual(await told(), [false, false], 'after Reset')
  assert.match(await p.side(), /S2 starts in tick 4/)
  await p.key('start').click()
  assert.deepEqual(await told(), [false, false], 'the next run is not a replay')
  await p.key('reset').click()
  await p.key('replay').click()
  await p.key('puzzle0').click()
  assert.deepEqual(await told(), [false, false], 'nor is another puzzle')
})

// Each sign of the board, by its class or its word, and what "How to read it" calls it.
const SIGNS = {
  '.goal': 'A second outline', '.segment': 'Segments', '.ray': 'Rays', '.spent .stroke': 'A cross', '.jammed .stroke': 'Hatching',
  '.trace': 'A dashed ring', '.ended': 'A thick outline', '.pulse': 'A dot', '.tick': 'Short marks', '.unchosen': 'A dotted link',
  '.gate': 'Two bars', '.control': 'A dashed line', '.token': '+1',
}
const WORDS = [[/^\?$/, '?'], [/^next$/, 'next'], [/^\d+$/, 'A number over a node'], [/\d\/\d/, '1/2'], [/^in \d|· in \d/, 'in 1'], [/^start \d/, 'start 0'],
  [/^jammed$/, 'jammed'], [/^faded/, 'faded'], [/^closed/, 'closed'], [/^open/, 'open']]

test('words: "How to read it" has every sign that the three puzzles show', async (t) => {
  const p = await open(t)
  const [signs, words] = [new Set(), new Set()]
  const look = async () => {
    const now = await p.page.evaluate((all) => [all.filter((s) => document.querySelector(`#board ${s}`)), [...document.querySelectorAll('#board text.mark')].map((e) => e.textContent)], Object.keys(SIGNS))
    now[0].forEach((s) => signs.add(s))
    now[1].forEach((w) => words.add(w))
  }
  const run = async () => {
    await look()
    await p.key('start').hover()
    await look()
    await p.key('start').click()
    for (let i = 0; i < 16; i++) {
      await look()
      await p.seconds(1)
    }
    await look()
    await p.key('reset').click()
  }
  await look()
  await choose(p, 'B', 'G')
  await run()
  await p.key('puzzle1').click()
  await p.key('start').hover()
  await run()
  await p.link('S-A').press('Enter')
  await run()
  await p.key('puzzle2').click()
  await run()

  assert.deepEqual(Object.keys(SIGNS).filter((s) => !signs.has(s)), [], 'the play shows every sign of the list')
  await p.page.locator('summary').click()
  const named = await p.page.locator('details b').allInnerTexts()
  for (const sign of Object.values(SIGNS)) assert.ok(named.includes(sign), `${sign} is not explained`)
  assert.ok(named.includes('primed'), 'a word of the column Next')
  for (const word of words) {
    const [, as] = WORDS.find(([like]) => like.test(word)) ?? []
    assert.ok(as && named.includes(as), `"${word}" is on the board and is not explained`)
  }
  for (const [like, as] of WORDS) assert.ok([...words].some((w) => like.test(w)), `the play never shows ${as}`)
})

// --- Words that stay clear of each other, and a preview that is announced (lena's check, #506).

/** Every word of the board that lies on another one, on a delay or on the head of an arrow, now. Runs in the page. */
function collisions() {
  const owner = (e) => e.closest('[data-node]')?.dataset.node ?? e.closest('[data-link]')?.dataset.link ?? 'board'
  const scale = document.querySelector('#board svg').getScreenCTM().a
  const box = (e, wider, taller) => {
    const r = e.getBoundingClientRect()
    return { left: r.left - wider * scale, right: r.right + wider * scale, top: r.top - taller * scale, bottom: r.bottom + taller * scale }
  }
  // The box of a text is taller than its letters: 5 units above and below hold nothing.
  const texts = [...document.querySelectorAll('#board text')].map((e) => ({ of: owner(e), says: `"${e.textContent}" of ${owner(e)}`, ...box(e, 0, -5) }))
  // A word has a dark edge of 3 units, which would hide the tip of an arrow.
  const heads = [...document.querySelectorAll('#board .head')].map((e) => ({ says: `the arrow of ${owner(e)}`, ...box(e, 3, 3) }))
  const tokens = [...document.querySelectorAll('#board rect.token')].map((e) => ({ of: owner(e), says: `the delay of ${owner(e)}`, ...box(e, 0, 0) }))
  const meet = (a, b) => a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom
  return texts.flatMap((a, i) => [...texts.slice(i + 1), ...heads, ...tokens.filter((b) => b.of !== a.of)].filter((b) => meet(a, b)).map((b) => `${a.says} on ${b.says}`))
}

test('clear: no word lies on another one, on a delay or on an arrow, in the setup, the preview and every tick', async (t) => {
  const p = await open(t)
  await p.page.addScriptTag({ content: `globalThis.collisions = ${collisions}` })
  const { found, looks } = await p.page.evaluate(() => {
    const at = (selector) => document.querySelector(selector)
    const press = (selector) => at(selector).dispatchEvent(new MouseEvent('click', { bubbles: true }))
    const point = (selector) => at(selector).dispatchEvent(new PointerEvent('pointerover', { bubbles: true }))
    const found = new Set()
    let looks = 0
    const look = (where) => {
      looks++
      for (const said of globalThis.collisions()) found.add(`${where}: ${said}`)
    }
    /** The setup, the preview if there is one, and the run, tick by tick. */
    const play = (puzzle) => {
      look(`${puzzle}, setup`)
      point('[data-key="start"]')
      look(`${puzzle}, pointing at Start`)
      point('h1')
      press('[data-key="start"]')
      press('[data-key="pause"]')
      for (;;) {
        look(`${puzzle}, ${at('#title').textContent.match(/Tick \d+/)[0]}`)
        if (!at('[data-key="step"]')) break
        press('[data-key="step"]')
      }
      press('[data-key="reset"]')
    }
    const links = () => [...document.querySelectorAll('[data-link]')].map((e) => `[data-link="${e.dataset.link}"]`)

    look('puzzle 1, no way chosen')
    press('[data-node="A"]')
    press('[data-node="H"]')
    for (const node of ['A', 'H', 'A', 'H']) {
      play('puzzle 1')
      press(`[data-node="${node}"]`)
    }
    // Two equal delays, on every pair of links.
    press('[data-key="puzzle1"]')
    play('puzzle 2')
    for (const [i, a] of links().entries()) {
      press(a)
      play('puzzle 2')
      for (const b of links().slice(i + 1)) {
        press(b)
        play('puzzle 2')
        press(b)
      }
      press(a)
    }
    // Every start of S2, with the delay on no link and on each.
    press('[data-key="puzzle2"]')
    for (let start = 0; start < 10; start++) {
      play('puzzle 3')
      for (const a of links()) {
        press(a)
        play('puzzle 3')
        press(a)
      }
      press('[data-node="S2"]')
    }
    return { found: [...found], looks }
  })
  assert.ok(looks > 1000, `${looks} looks`)
  assert.deepEqual(found, [])
})

test('announced: pointing at Start says in the line how the run would end', async (t) => {
  const p = await open(t)
  await choose(p, 'B', 'G')
  assert.equal(await p.line(), 'Ready to start')
  await p.key('reset').focus()
  await p.press('Shift+Tab')
  assert.equal(await p.focused(), 'start')
  assert.equal(await p.line(), 'If you start: Stalled at tick 6: G needs 2 pulses, has 1')
  // What the browser hands to a screen reader: the line is a live region, and holds the ending.
  const devtools = await p.page.context().newCDPSession(p.page)
  const { nodes } = await devtools.send('Accessibility.getFullAXTree')
  const live = nodes.filter((n) => n.properties?.some((q) => q.name === 'live' && q.value.value === 'polite') && n.role?.value === 'status')
  assert.equal(live.length, 1)
  const inside = (id) => { const n = nodes.find((m) => m.nodeId === id); return [n.name?.value ?? '', ...n.childIds.flatMap(inside)] }
  assert.ok(inside(live[0].nodeId).includes('If you start: Stalled at tick 6: G needs 2 pulses, has 1'))
  await p.press('Shift+Tab')
  assert.equal(await p.line(), 'Ready to start')
  await choose(p, 'C', 'G')
  await p.key('start').hover()
  assert.equal(await p.line(), 'If you start: Solved at tick 11')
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
