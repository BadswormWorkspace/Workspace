// The page itself, opened from disk in a browser nobody sees. Not part of
// `node --test`: it needs the repository's `npm ci`.
//   node projects/scrap-arena/chain-reaction-lab/test/page.check.mjs [folder for pictures]
import assert from 'node:assert/strict'
import path from 'node:path'
import { launchBrowser } from '../../../../desktop/service/test/browser.mjs'

const pictures = process.argv[2]
const url = new URL('../index.html', import.meta.url).href
const browser = await launchBrowser()
const page = await browser.newPage({ viewport: { width: 1600, height: 900 } })
page.setDefaultTimeout(5000)
const trouble = []
page.on('pageerror', (e) => trouble.push(String(e)))
page.on('console', (m) => m.type() === 'error' && trouble.push(m.text()))
page.on('request', (r) => r.url().startsWith('file:') || trouble.push(`asked for ${r.url()}`))

const key = (name) => page.locator(`[data-key="${name}"]`)
const node = (id) => page.locator(`[data-node="${id}"]`)
const link = (id) => page.locator(`[data-link="${id}"]`)
const read = (id) => page.locator(`#${id}`).innerText()
const tick = async () => Number((await read('title')).match(/Tick (\d+)/)[1])
const shot = (name) => pictures && page.screenshot({ path: path.join(pictures, `${name}.png`) })
const done = (what) => console.log(`ok  ${what}`)

/** Starts, holds, and goes tick by tick up to `last`. Returns all the page said. */
async function stepThrough(last = Infinity, by = 'start') {
  await key(by).click()
  await key('pause').click()
  const said = []
  for (;;) {
    said.push([await read('title'), await read('side'), await read('line'), await page.locator('#board').innerHTML()].join('\n'))
    if ((await tick()) >= last || !(await key('step').count())) return said
    await key('step').click()
  }
}

try {
  await page.goto(url)
  await shot('1-fork')
  assert.equal(await read('line'), 'Press A and H to choose their ways')
  await key('start').click({ force: true })
  assert.match(await read('title'), /Setup/, 'it does not start with a way missing')
  done('opens from disk; does not start before the ways are chosen, and says which')

  await node('A').click()
  await node('H').click()
  await key('start').hover()
  const told = (await read('side')).split('\n').filter(Boolean)
  await shot('2-fork-preview')
  assert.equal(told.at(-1), 'Stalled at tick 6: G needs 2 pulses, has 1')
  const straight = await stepThrough()
  const ran = (await read('side')).split('\n').filter(Boolean)
  assert.deepEqual(ran.slice(1), told.slice(1, -1), 'the run does what the preview said')
  assert.equal(await read('line'), told.at(-1))
  done('the preview of the first puzzle is the run, tick for tick')

  await key('reset').click()
  assert.equal(await tick(), 0)
  assert.match(await read('side'), /A sends to B\nH sends to G/)
  assert.deepEqual(await stepThrough(), straight)
  done('after Reset: tick 0, same choices, and the same run on every tick')

  await key('reset').click()
  await node('A').click()
  const right = await stepThrough(7)
  await shot('3-fork-tick-7')
  await key('reset').click()
  const again = await stepThrough()
  assert.deepEqual(again.slice(0, right.length), right)
  assert.equal(await read('line'), 'Solved at tick 11')
  await shot('4-fork-solved')
  const replayed = await stepThrough(Infinity, 'replay')
  assert.ok(replayed.every((said) => said.includes(', a replay of the last run with its choices') && said.includes('\nReplay: ')), 'it says on every tick that it is a replay')
  const plain = (said) => said.replace(', a replay of the last run with its choices', '').replace('\nReplay: ', '\n')
  assert.deepEqual(replayed.map(plain), again)
  done('a run left at tick 7 leaves nothing behind; Replay shows the same run')

  await key('reset').click()
  const before = Date.now()
  await key('start').click()
  await page.getByText('Solved at tick 11', { exact: true }).waitFor({ timeout: 20000 })
  const seconds = (Date.now() - before) / 1000
  assert.equal(await read('side'), again.at(-1).split('\n').slice(2, -2).join('\n').trim())
  assert.ok(seconds > 10 && seconds < 14, `${seconds} s`)
  done(`left to run by itself it ends the same, in ${seconds.toFixed(1)} s for 11 ticks`)

  await key('puzzle1').click()
  await stepThrough(6)
  await shot('5-single-file-jam')
  await key('reset').click()
  for (const id of ['S-A', 'A-B']) {
    await page.locator('#tokens button').first().click()
    await link(id).locator('.hit').click({ force: true })
  }
  assert.match(await read('side'), /Delay \+1 on S to A\nDelay \+1 on A to B/)
  await shot('6-single-file-tokens')
  await stepThrough()
  assert.equal(await read('line'), 'Solved at tick 9')
  await key('reset').click()
  await link('S-A').locator('.hit').click({ force: true })
  assert.match(await read('side'), /Delay \+1 on A to B\nDelay \+1 not placed/)
  done('the second puzzle: tokens by mouse, placed and taken back')

  await key('puzzle2').click()
  await page.evaluate(() => document.activeElement.blur())
  const keys = async (...list) => { for (const k of list) await page.keyboard.press(k) }
  await keys('s', 's', 'Enter', 'Enter', 'Enter')
  assert.match(await read('side'), /S2 starts in tick 3/)
  await link('P-M').focus()
  await keys('Enter')
  await stepThrough(11)
  assert.equal(await read('line'), 'Stalled at tick 11: M needs 3 pulses in one tick, got 2 at most')
  assert.match(await read('side'), /P sent nothing to M: closed/)
  await shot('7-door-stalled')
  await key('reset').click()
  await link('P-M').focus()
  await keys('Enter')
  await link('S2-P').focus()
  await keys('Enter')
  await shot('8-door-setup')
  await key('start').focus()
  await keys('Enter', 'Enter') // Start, then Pause, which takes its place
  await key('step').focus()
  for (let t = await tick(); t < 12; t++) await keys('Enter')
  assert.equal(await read('line'), 'Solved at tick 12')
  await shot('9-door-solved')
  done('the third puzzle by keyboard alone')

  await page.setViewportSize({ width: 390, height: 844 })
  await shot('10-narrow')
  assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), 'the page does not scroll sideways')
  done('at 390 px only the board scrolls sideways')

  assert.deepEqual(trouble, [])
  done('no error, and nothing asked for outside the folder')
} finally {
  await browser.close()
}
