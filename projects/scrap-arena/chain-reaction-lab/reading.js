// What the overlay says of a run, in words: what happened, what happens next,
// and why it ended (lena's page, docs/scrap-arena/chain-lab-overlay.md, #450).
// It only reads the core's events and never decides anything.
globalThis.ChainLabReading = (() => {
  const { copy, step, play } = globalThis.ChainLab
  const of = (count) => count.replace('/', ' of ')

  /** An event in words, or null for one the overlay shows only on the board. */
  function words({ event, id, count }, puzzle) {
    const link = () => puzzle.links.find((l) => l.id === id)
    switch (event) {
      case 'node_fired': return `${id} fires`
      case 'node_charged': return `${id} ${of(count)}`
      case 'node_faded': return `${id} faded, ${of(count)}`
      case 'node_jammed': return `${id} jams: two or more at once`
      case 'pulse_blocked': return `${link().from} sent nothing to ${link().to}: closed`
      case 'pulse_wasted': return `${link().to} ignored a pulse from ${link().from}`
      case 'link_opened': return `${link().from} to ${link().to} opens`
      default: return null
    }
  }

  /** What happened, tick by tick. Ticks with nothing to say are left out. */
  function journal(events, puzzle) {
    const ticks = new Map()
    for (const event of events) {
      const said = words(event, puzzle)
      if (said) ticks.set(event.tick, [...(ticks.get(event.tick) ?? []), said])
    }
    return [...ticks].map(([tick, said]) => ({ tick, said }))
  }

  /** The next tick, played on a copy: the nodes it changes, and how. Null when the run is over. */
  function next(run, puzzle) {
    if (run.phase !== 'running') return null
    const events = step(copy(run))
    return {
      tick: run.next,
      nodes: [...new Set(events.filter((e) => e.event.startsWith('node_')).map((e) => e.id))].sort(),
      said: events.map((e) => (e.event === 'node_primed' ? `${e.id} primed` : words(e, puzzle))).filter(Boolean),
    }
  }

  /** Why the run ended, and the node to look at. Null while it runs. */
  function ending(run, puzzle) {
    if (run.phase === 'running') return null
    const tick = run.next - 1
    if (run.phase === 'solved') return { node: null, said: `Solved at tick ${tick}` }
    const missing = puzzle.nodes.filter((n) => n.goal && run.nodes.get(n.id).state !== 'spent')
    const node = missing.find((n) => run.nodes.get(n.id).state === 'jammed') ?? missing[0]
    const at = run.nodes.get(node.id)
    const need = node.need ?? 1
    const pulses = `${need} pulse${need === 1 ? '' : 's'}`
    const most = Math.max(0, ...run.events.filter((e) => e.event === 'node_faded' && e.id === node.id).map((e) => parseInt(e.count, 10)))
    // The run may go on after a jam, so the jam has a tick of its own.
    const jam = run.events.find((e) => e.event === 'node_jammed' && e.id === node.id)
    const why = jam ? `jammed at tick ${jam.tick}, two or more pulses in one tick`
      : node.kind === 'meet' ? `needs ${pulses} in one tick, got ${most} at most`
        : `needs ${pulses}, has ${at.got}`
    return { node: node.id, said: `Stalled at tick ${tick}: ${node.id} ${why}` }
  }

  /** What no state keeps: the last charge that faded at a node, and the closed gates a node fired into. */
  function traces(events) {
    const faded = {}
    const blocked = []
    for (const { event, id, count } of events) {
      if (event === 'node_faded') faded[id] = count
      if (event === 'node_primed') delete faded[id]
      if (event === 'pulse_blocked') blocked.push(id)
    }
    return { faded, blocked }
  }

  /** The whole run worked out ahead: for each node the tick in which it fires, or last changes. */
  function preview(puzzle, choices) {
    const run = play(puzzle, choices)
    const marks = {}
    for (const { tick, event, id } of run.events) {
      if (['node_fired', 'node_charged', 'node_faded', 'node_jammed'].includes(event)) marks[id] = tick
    }
    return { marks, journal: journal(run.events, puzzle), ending: ending(run, puzzle) }
  }

  return { journal, next, ending, traces, preview }
})()
