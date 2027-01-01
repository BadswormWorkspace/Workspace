import assert from 'node:assert/strict'
import { test } from 'node:test'
import '../core.js'
import '../puzzles.js'
import '../reading.js'

const { start, step, play, text } = globalThis.ChainLab
const { journal, next, ending, traces, preview } = globalThis.ChainLabReading
const puzzle = (id) => globalThis.ChainLabPuzzles.find((p) => p.id === id).puzzle
const FORK = { ways: { A: 'A-C', H: 'H-G' } }
const STRAIGHT = { ways: { A: 'A-B', H: 'H-G' } }

test('the preview of the straight way is the one drawn on the overlay page', () => {
  const seen = preview(puzzle('fork'), STRAIGHT)
  assert.deepEqual(seen.journal, [
    { tick: 1, said: ['S fires'] }, { tick: 3, said: ['A fires'] }, { tick: 5, said: ['B fires'] }, { tick: 6, said: ['G 1 of 2'] },
  ])
  assert.deepEqual(seen.marks, { S: 1, A: 3, B: 5, G: 6 })
  assert.deepEqual(seen.ending, { node: 'G', said: 'Stalled at tick 6: G needs 2 pulses, has 1' })
})

test('the next tick is told exactly, and looking does not play it', () => {
  const run = start(puzzle('fork'), FORK)
  for (let tick = 0; tick <= 7; tick++) step(run)
  const before = text(run.events)
  assert.deepEqual(next(run, puzzle('fork')), { tick: 8, nodes: ['G', 'H'], said: ['G 1 of 2', 'H primed'] })
  assert.equal(text(run.events), before)
  step(run)
  assert.deepEqual(next(run, puzzle('fork')).nodes, ['H'])
})

test('the next tick tells what happens to the gate too', () => {
  const p = puzzle('door')
  const run = start(p, { starts: { S2: 3 }, tokens: { 'P-M': 2 } })
  while (run.next < 6) step(run)
  assert.deepEqual(next(run, p).said, ['K primed', 'Q primed', 'B fires', 'P fires', 'P sent nothing to M: closed'])
  step(run)
  assert.deepEqual(next(run, p), { tick: 7, nodes: ['K', 'Q'], said: ['K fires', 'Q fires', 'P to M opens'] })
})

test('at every tick of every puzzle, what was told is what happens', () => {
  for (const [id, choices] of [['fork', FORK], ['fork', STRAIGHT], ['single-file', {}], ['door', { starts: { S2: 3 } }]]) {
    const run = start(puzzle(id), choices)
    while (run.phase === 'running') {
      const told = next(run, puzzle(id))
      const nodes = [...new Set(step(run).filter((e) => e.event.startsWith('node_')).map((e) => e.id))].sort()
      assert.deepEqual(told.nodes, nodes, `${id}, tick ${told.tick}`)
    }
    assert.equal(next(run), null)
  }
})

test('every ending says why', () => {
  const said = (id, choices) => ending(play(puzzle(id), choices), puzzle(id)).said
  assert.equal(said('fork', FORK), 'Solved at tick 11')
  assert.equal(said('fork', { ways: { A: 'A-C', H: 'H-X' } }), 'Stalled at tick 11: G needs 2 pulses, has 1')
  assert.equal(said('single-file', {}), 'Stalled at tick 8: N jammed at tick 6, two or more pulses in one tick')
  assert.equal(said('door', { starts: { S2: 3 }, tokens: { 'P-M': 2 } }), 'Stalled at tick 11: M needs 3 pulses in one tick, got 2 at most')
  assert.equal(ending(start(puzzle('fork'), FORK), puzzle('fork')), null)
})

test('what leaves no state behind is kept: a charge that faded, a gate that held, a pulse ignored', () => {
  const door = play(puzzle('door'), { starts: { S2: 3 }, tokens: { 'P-M': 2 } })
  assert.deepEqual(traces(door.events), { faded: { M: '2/3' }, blocked: ['P-M'] })
  assert.ok(journal(door.events, puzzle('door')).some((t) => t.tick === 6 && t.said.includes('P sent nothing to M: closed')))
  assert.ok(journal(door.events, puzzle('door')).some((t) => t.said.includes('M faded, 2 of 3')))

  const small = { nodes: [{ id: 'S', kind: 'source' }, { id: 'N', kind: 'narrow', need: 2, goal: true }],
    links: ['a', 'b', 'c'].map((id) => ({ id, from: 'S', to: 'N', length: id === 'c' ? 3 : 1 })) }
  assert.deepEqual(journal(play(small).events, small).slice(-2), [
    { tick: 2, said: ['N jams: two or more at once'] }, { tick: 4, said: ['N ignored a pulse from S'] }])
})

test('a faded charge is forgotten once the node is complete', () => {
  const p = { nodes: [{ id: 'S', kind: 'source' }, { id: 'M', kind: 'meet', need: 2, goal: true }],
    links: [['a', 1], ['b', 4], ['c', 4]].map(([id, length]) => ({ id, from: 'S', to: 'M', length })) }
  const run = start(p)
  for (let tick = 0; tick <= 2; tick++) step(run)
  assert.deepEqual(traces(run.events).faded, { M: '1/2' })
  while (run.phase === 'running') step(run)
  assert.deepEqual(traces(run.events).faded, {})
})
