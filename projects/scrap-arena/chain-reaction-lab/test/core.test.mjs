import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'
import '../core.js'
import '../puzzles.js'

const { check, checkChoices, start, step, copy, state, play, text } = globalThis.ChainLab
const PUZZLES = globalThis.ChainLabPuzzles
const entry = (id) => PUZZLES.find((p) => p.id === id)
// Written by hand from the rules, before the core existed.
const expected = (id) => readFileSync(new URL(`./expected/${id}.txt`, import.meta.url), 'utf8').replaceAll('\r', '').trim()

const SOLUTIONS = {
  fork: { ways: { A: 'A-C', H: 'H-G' } },
  'single-file': { tokens: { 'S-A': 1, 'A-B': 1 } },
  door: { starts: { S2: 3 }, tokens: { 'S2-P': 2 } },
}

const node = (id, kind, more = {}) => ({ id, kind, ...more })
const link = (from, to, length = 1, more = {}) => ({ id: `${from}-${to}`, from, to, length, ...more })
/** S feeds each of `links`; G is a goal. */
const small = (nodes, links, more = {}) => ({ nodes: [node('S', 'source'), ...nodes], links, ...more })
const lines = (puzzle, choices) => text(play(puzzle, choices).events).split('\n')

for (const [id, choices] of Object.entries(SOLUTIONS)) {
  test(`${id}: the solution gives the list written by hand`, () => {
    assert.equal(text(play(entry(id).puzzle, choices).events), expected(id))
  })
}

/** Every choice a player has in a puzzle, as rex's page says. */
function everyChoice({ nodes, links, tokens = [], dials = {} }) {
  let all = [{ ways: {}, tokens: {}, starts: {} }]
  for (const { id } of nodes.filter((n) => n.kind === 'selector')) {
    all = all.flatMap((c) => links.filter((l) => l.from === id).map((l) => ({ ...c, ways: { ...c.ways, [id]: l.id } })))
  }
  for (const [id, last] of Object.entries(dials)) {
    all = all.flatMap((c) => Array.from({ length: last + 1 }, (_, t) => ({ ...c, starts: { ...c.starts, [id]: t } })))
  }
  for (const ticks of tokens) {
    all = all.flatMap((c) => [c, ...links.filter((l) => !(l.id in c.tokens)).map((l) => ({ ...c, tokens: { ...c.tokens, [l.id]: ticks } }))])
  }
  const key = (c) => JSON.stringify([c.ways, c.starts, Object.entries(c.tokens).sort()])
  return [...new Map(all.map((c) => [key(c), c])).values()]
}

test('of every choice a player has, one solves each puzzle', () => {
  for (const { id, puzzle } of PUZZLES) {
    const solved = everyChoice(puzzle).filter((c) => play(puzzle, c).phase === 'solved')
    assert.equal(solved.length, 1, id)
    assert.equal(text(play(puzzle, solved[0]).events), expected(id))
  }
})

test('untouched, the first puzzle asks for its ways and the others run and stall', () => {
  for (const { id, puzzle } of PUZZLES) assert.deepEqual(check(puzzle), [], id)
  assert.deepEqual(checkChoices(entry('fork').puzzle, {}), ['A has no way chosen', 'H has no way chosen'])
  assert.equal(play(entry('single-file').puzzle, {}).phase, 'stalled')
  assert.equal(play(entry('door').puzzle, {}).phase, 'stalled')
})

test('a way a selector was not set to is not a blocked pulse', () => {
  const p = small([node('A', 'selector'), node('G', 'relay', { goal: true }), node('X', 'relay')],
    [link('S', 'A'), link('A', 'G'), link('A', 'X', 1, { closed: true })])
  assert.ok(!lines(p, { ways: { A: 'A-G' } }).some((l) => l.includes('blocked')))
  assert.ok(lines(p, { ways: { A: 'A-X' } }).includes('3 pulse_blocked A-X'))
})

test('a meet with too few pulses fades and can still be met later', () => {
  const p = small([node('M', 'meet', { need: 2, goal: true }), node('A', 'relay')],
    [link('S', 'A'), link('S', 'M', 1), link('A', 'M', 3), { ...link('A', 'M', 3), id: 'A-M2' }])
  assert.ok(lines(p).includes('2 node_faded M 1/2'))
  assert.equal(play(p).phase, 'solved')
})

test('a narrow jams on two in a tick, even when they would complete it, and then uses nothing', () => {
  const p = small([node('N', 'narrow', { need: 2, goal: true })],
    [link('S', 'N'), { ...link('S', 'N'), id: 'S-N2' }, { ...link('S', 'N', 3), id: 'S-N3' }])
  const got = lines(p)
  assert.ok(got.includes('2 node_jammed N'))
  assert.deepEqual(got.slice(-3), ['4 pulse_arrived S-N3', '4 pulse_wasted S-N3', '4 puzzle_stalled'])
})

test('more pulses than needed complete a collector', () => {
  const p = small([node('G', 'collector', { need: 2, goal: true })],
    ['a', 'b', 'c'].map((id) => ({ ...link('S', 'G'), id })))
  assert.equal(play(p).phase, 'solved')
})

test('a link serves the nodes that fire from the tick after it opens', () => {
  // K fires in tick 3 and opens P-G. P fires in the tick 2 + the length of S-P.
  const door = (length) => small([node('K', 'relay'), node('P', 'relay'), node('G', 'relay', { goal: true })],
    [link('S', 'K'), link('S', 'P', length), link('P', 'G', 1, { closed: true })], { controls: [{ from: 'K', opens: 'P-G' }] })
  const same = lines(door(1))
  assert.ok(same.includes('3 link_opened P-G') && same.includes('3 pulse_blocked P-G'))
  assert.equal(play(door(1)).phase, 'stalled')
  assert.equal(play(door(2)).phase, 'solved')
})

test('hold is the number of ticks from complete to firing', () => {
  const p = small([node('G', 'relay', { goal: true, hold: 4 })], [link('S', 'G')])
  assert.ok(lines(p).includes('2 node_primed G') && lines(p).includes('6 node_fired G'))
})

test('a run is solved at the end of the tick in which the last goal fires, and stops', () => {
  const p = small([node('G', 'relay', { goal: true }), node('X', 'relay')], [link('S', 'G'), link('S', 'X', 9)])
  const run = play(p)
  assert.equal(run.phase, 'solved')
  assert.equal(state(run).tick, 3)
  assert.deepEqual(step(run), [])
  assert.equal(state(run).tick, 3)
})

test('a run does not stall while a source has still to start', () => {
  const p = { nodes: [node('S', 'source'), node('Z', 'source'), node('G', 'relay', { goal: true })], links: [link('Z', 'G')], dials: { Z: 9 } }
  assert.equal(play(p, { starts: { Z: 9 } }).phase, 'solved')
})

test('ids that are also words of the language are ids like any other', () => {
  const plain = { nodes: [node('a', 'source'), node('b', 'selector'), node('c', 'relay', { goal: true })], links: [link('a', 'b'), link('b', 'c')] }
  const named = { nodes: [node('constructor', 'source'), node('toString', 'selector'), node('valueOf', 'relay', { goal: true })],
    links: [{ ...link('constructor', 'toString'), id: 'hasOwnProperty' }, link('toString', 'valueOf')] }
  const told = (p, ways) => play(p, { ways, tokens: {}, starts: {} }).events.map((e) => `${e.tick} ${e.event}`)
  assert.deepEqual(told(named, { toString: 'toString-valueOf' }), told(plain, { b: 'b-c' }))
  assert.deepEqual(checkChoices(named, {}), ['toString has no way chosen'])
})

test('a broken puzzle is refused, with the reason', () => {
  const G = node('G', 'relay', { goal: true })
  const cases = [
    [small([G, node('G', 'relay')], [link('S', 'G')]), /G.*twice/],
    [small([G, node('g', 'relay')], [link('S', 'G')]), /g.*G.*capitals/],
    [small([G], [link('S', 'G'), { ...link('S', 'G'), id: 's-g' }]), /s-g.*S-G.*capitals/],
    [small([G], [link('S', 'Q')]), /Q.*no such node/],
    [small([G], [link('S', 'G', 0)]), /length/],
    [small([G], [link('S', 'G', 1.5)]), /length/],
    [small([G], [link('S', 'G', 1001)]), /length/],
    [small([node('G', 'relay', { goal: true, hold: 0 })], [link('S', 'G')]), /hold/],
    [small([node('G', 'collector', { goal: true })], [link('S', 'G')]), /need/],
    [small([node('G', 'relay', { goal: true, need: 2 })], [link('S', 'G')]), /need/],
    [small([node('G', 'wizard', { goal: true })], [link('S', 'G')]), /wizard/],
    [small([node('G', 'relay', { goal: true, color: 'red' })], [link('S', 'G')]), /color/],
    [small([node('G', 'relay')], [link('S', 'G')]), /no goal/],
    [{ nodes: [G], links: [] }, /no source/],
    [small([G], [link('S', 'G'), link('G', 'S')]), /into a source/],
    [small([G, node('A', 'selector')], [link('S', 'G'), link('S', 'A')]), /A.*no way/],
    [small([G], [link('S', 'G')], { controls: [{ from: 'S', opens: 'S-G' }] }), /not closed/],
    [small([G], [link('S', 'G')], { controls: [{ from: 'S', opens: 'nope' }] }), /nope.*no such link/],
    [small([G], [link('S', 'G')], { dials: { G: 3 } }), /dial/],
    [small([G], [link('S', 'G')], { tokens: [0] }), /token/],
    [small([node('è', 'relay', { goal: true })], []), /letters/],
  ]
  for (const [puzzle, why] of cases) {
    assert.match(check(puzzle).join('; '), why)
    assert.throws(() => start(puzzle), why)
  }
})

test('a choice the puzzle does not offer is refused, with the reason', () => {
  const cases = [
    ['fork', {}, /A has no way/],
    ['fork', { ways: { A: 'H-G', H: 'H-G' } }, /A.*H-G/],
    ['fork', { ways: { A: 'A-B', H: 'H-G', B: 'B-G' } }, /B.*not a selector/],
    ['fork', { ways: { A: 'A-B', H: 'H-G' }, tokens: { 'S-A': 1 } }, /token/],
    ['single-file', { tokens: { 'S-A': 2 } }, /token/],
    ['single-file', { tokens: { 'S-A': 1, 'A-B': 1, 'B-N': 1 } }, /token/],
    ['single-file', { tokens: { nope: 1 } }, /nope/],
    ['door', { starts: { S1: 1 } }, /S1.*dial/],
    ['door', { starts: { S2: 10 } }, /S2/],
    ['door', { start: { S2: 1 } }, /start/],
  ]
  for (const [id, choices, why] of cases) {
    assert.match(checkChoices(entry(id).puzzle, choices).join('; '), why)
    assert.throws(() => start(entry(id).puzzle, choices), why)
  }
})

// --- Repeatability, on random graphs. The numbers are always the same ones.

let seed = 20270101
const random = (n) => (seed = (seed * 1103515245 + 12345) % 2147483648) % n
function shuffled(list) {
  const out = [...list]
  for (let i = out.length - 1; i > 0; i--) {
    const j = random(i + 1)
    ;[out[i], out[j]] = [out[j], out[i]]
  }
  return out
}
const shuffledKeys = (object) => Object.fromEntries(shuffled(Object.entries(object)))

function randomCase() {
  const count = 4 + random(8)
  const kinds = ['relay', 'collector', 'meet', 'narrow', 'selector']
  const nodes = Array.from({ length: count }, (_, i) => {
    const kind = i < 2 ? 'source' : kinds[random(kinds.length)]
    return { id: `n${i}`, kind, hold: 1 + random(3), goal: i === 2, ...(['collector', 'meet', 'narrow'].includes(kind) && { need: 1 + random(3) }) }
  })
  const links = Array.from({ length: count * 2 }, (_, i) => ({
    id: `l${i}`, from: `n${i < count ? i : random(count)}`, to: `n${2 + random(count - 2)}`, length: 1 + random(4), closed: random(5) === 0,
  }))
  const closed = links.filter((l) => l.closed)
  const controls = closed.map((l) => ({ from: `n${random(count)}`, opens: l.id }))
  const ways = Object.fromEntries(nodes.filter((n) => n.kind === 'selector').map((n) => [n.id, links.find((l) => l.from === n.id).id]))
  const puzzle = { nodes, links, controls, tokens: [1, 2], dials: { n0: 5, n1: 5 } }
  const choices = { ways, tokens: { [links[0].id]: 2, [links[1].id]: 1 }, starts: { n0: random(6), n1: random(6) } }
  return { puzzle, choices }
}

test('2000 random graphs: order of the data, reset, preview and replay give the same list', () => {
  const seen = new Set()
  for (let k = 0; k < 2000; k++) {
    const { puzzle, choices } = randomCase()
    const before = JSON.stringify([puzzle, choices])
    const whole = play(puzzle, choices)
    const list = text(whole.events)

    const other = { nodes: shuffled(puzzle.nodes), links: shuffled(puzzle.links), controls: shuffled(puzzle.controls), tokens: [2, 1], dials: shuffledKeys(puzzle.dials) }
    const otherChoices = { starts: shuffledKeys(choices.starts), tokens: shuffledKeys(choices.tokens), ways: shuffledKeys(choices.ways) }
    assert.equal(text(play(other, otherChoices).events), list, 'order of the data')

    const abandoned = start(puzzle, choices)
    for (let i = random(6); i >= 0; i--) step(abandoned)
    assert.equal(text(play(puzzle, choices).events), list, 'a new run after one left halfway')

    const live = start(puzzle, choices)
    const collected = []
    while (live.phase === 'running') {
      const ahead = copy(live)
      for (let i = 0; i < 4; i++) step(ahead)
      collected.push(...step(live))
    }
    assert.equal(text(collected), list, 'tick by tick, with a preview at every tick')
    assert.equal(text(live.events), list)

    const limit = Math.max(...Object.values(choices.starts)) + puzzle.nodes.reduce((sum, n) => sum + n.hold, 0) +
      puzzle.links.reduce((sum, l) => sum + l.length + (choices.tokens[l.id] ?? 0), 0)
    assert.ok(state(whole).tick <= limit, 'the longest run')
    assert.equal(JSON.stringify([puzzle, choices]), before, 'puzzle and choices are not written to')
    seen.add(whole.phase)
    for (const { event } of whole.events) seen.add(event)
  }
  // The graphs have to reach every event, or the test says little.
  for (const name of ['solved', 'stalled', 'node_charged', 'node_faded', 'node_jammed', 'link_opened', 'pulse_wasted', 'pulse_blocked']) assert.ok(seen.has(name), name)
})

test('a copy of the state cannot change the run', () => {
  const run = start(entry('fork').puzzle, SOLUTIONS.fork)
  step(run); step(run)
  const seen = state(run)
  seen.nodes.S.state = 'jammed'
  seen.pulses.length = 0
  seen.open['S-A'] = false
  while (run.phase === 'running') step(run)
  assert.equal(text(run.events), expected('fork'))
})
