// The rules of the Chain Reaction Lab: abstract nodes that pass each other
// flux, an imaginary energy. It knows nothing of the page, of time or of
// pictures. A puzzle and the player's choices go in, a list of events comes out,
// and the same input always gives the same list (issue #450).
//
// A plain script and not a module, so that the page opens from disk.
globalThis.ChainLab = (() => {
  const KINDS = ['source', 'relay', 'collector', 'meet', 'narrow', 'selector']
  const COUNTING = ['collector', 'meet', 'narrow']
  const MOST = 1000

  const whole = (value, least) => Number.isInteger(value) && value >= least && value <= MOST
  // By the code of the characters: the computer's language must not matter.
  const byId = (a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0)
  /** What is written under a key, and nothing for a key like `constructor` that every object answers to. */
  const own = (thing, key) => (thing && Object.hasOwn(thing, key) ? thing[key] : undefined)
  const unknown = (thing, known, what) =>
    Object.keys(thing).filter((key) => !known.includes(key)).map((key) => `${what} has an unknown field, ${key}`)

  /** What is wrong with a puzzle, in words. Empty when it can be played. */
  function check(puzzle) {
    const { nodes = [], links = [], controls = [], tokens = [], dials = {} } = puzzle
    const wrong = unknown(puzzle, ['nodes', 'links', 'controls', 'tokens', 'dials'], 'the puzzle')
    const ids = new Map() // by their small letters: Unreal's names do not tell `a` from `A`
    for (const { id } of [...nodes, ...links]) {
      if (typeof id !== 'string' || !/^[A-Za-z0-9-]+$/.test(id)) wrong.push(`${id}: an id is made of plain letters, figures and hyphens`)
      const small = String(id).toLowerCase()
      const other = ids.get(small)
      if (other === id) wrong.push(`${id} is there twice`)
      else if (other !== undefined) wrong.push(`${id} and ${other} differ only by capitals`)
      ids.set(small, id)
    }
    const nodeOf = new Map(nodes.map((n) => [n.id, n]))
    const linkOf = new Map(links.map((l) => [l.id, l]))
    for (const n of nodes) {
      wrong.push(...unknown(n, ['id', 'kind', 'goal', 'hold', 'need'], n.id))
      if (!KINDS.includes(n.kind)) wrong.push(`${n.id} is of no known kind, ${n.kind}`)
      if (n.hold !== undefined && !whole(n.hold, 1)) wrong.push(`${n.id}: hold is a whole number from 1 to ${MOST}`)
      if (COUNTING.includes(n.kind) ? !whole(n.need, 1) : n.need !== undefined) {
        wrong.push(`${n.id}: need is a whole number from 1 to ${MOST}, for ${COUNTING.join(', ')} only`)
      }
      if (n.kind === 'selector' && !links.some((l) => l.from === n.id)) wrong.push(`${n.id} is a selector with no way out`)
    }
    for (const l of links) {
      wrong.push(...unknown(l, ['id', 'from', 'to', 'length', 'closed'], l.id))
      for (const end of [l.from, l.to]) if (!nodeOf.has(end)) wrong.push(`${l.id}: ${end}, no such node`)
      if (nodeOf.get(l.to)?.kind === 'source') wrong.push(`${l.id} goes into a source`)
      if (!whole(l.length, 1)) wrong.push(`${l.id}: length is a whole number from 1 to ${MOST}`)
    }
    for (const c of controls) {
      wrong.push(...unknown(c, ['from', 'opens'], 'a control'))
      if (!nodeOf.has(c.from)) wrong.push(`a control starts from ${c.from}, no such node`)
      if (!linkOf.has(c.opens)) wrong.push(`a control opens ${c.opens}, no such link`)
      else if (!linkOf.get(c.opens).closed) wrong.push(`a control opens ${c.opens}, which is not closed`)
    }
    if (!tokens.every((ticks) => whole(ticks, 1))) wrong.push(`a token is a whole number from 1 to ${MOST}`)
    for (const [id, last] of Object.entries(dials)) {
      if (nodeOf.get(id)?.kind !== 'source' || !whole(last, 0)) wrong.push(`${id}: a dial is for a source, with its last tick`)
    }
    if (!nodes.some((n) => n.kind === 'source')) wrong.push('there is no source')
    if (!nodes.some((n) => n.goal)) wrong.push('there is no goal')
    return wrong
  }

  /** What is wrong with the player's choices, in words. Empty when it can start. */
  function checkChoices(puzzle, choices = {}) {
    const { nodes, links, tokens = [], dials = {} } = puzzle
    const { ways = {}, tokens: placed = {}, starts = {} } = choices
    const wrong = unknown(choices, ['ways', 'tokens', 'starts'], 'the choices')
    const selectors = nodes.filter((n) => n.kind === 'selector').map((n) => n.id).sort()
    for (const id of selectors) if (!Object.hasOwn(ways, id)) wrong.push(`${id} has no way chosen`)
    for (const [id, way] of Object.entries(ways)) {
      if (!selectors.includes(id)) wrong.push(`${id} is not a selector`)
      else if (!links.some((l) => l.id === way && l.from === id)) wrong.push(`${id} cannot send on ${way}`)
    }
    const left = [...tokens]
    for (const [id, ticks] of Object.entries(placed)) {
      if (!links.some((l) => l.id === id)) wrong.push(`a token on ${id}, no such link`)
      const at = left.indexOf(ticks)
      if (at < 0) wrong.push(`${id}: the puzzle gives no token of ${ticks} for it`)
      else left.splice(at, 1)
    }
    for (const [id, tick] of Object.entries(starts)) {
      if (!Object.hasOwn(dials, id)) wrong.push(`${id} has no dial`)
      else if (!whole(tick, 0) || tick > dials[id]) wrong.push(`${id} starts in a tick from 0 to ${dials[id]}`)
    }
    return wrong
  }

  /** A new run, before its tick 0. Throws when the puzzle or the choices are wrong. */
  function start(puzzle, choices = {}) {
    const wrong = check(puzzle)
    if (!wrong.length) wrong.push(...checkChoices(puzzle, choices))
    if (wrong.length) throw new Error(wrong.join('; '))
    const plan = {
      nodes: puzzle.nodes.map((n) => ({
        id: n.id, kind: n.kind, goal: Boolean(n.goal), hold: n.hold ?? 1, need: n.need ?? 1,
        way: own(choices.ways, n.id), start: own(choices.starts, n.id) ?? 0,
        opens: (puzzle.controls ?? []).filter((c) => c.from === n.id).map((c) => c.opens),
      })).sort(byId),
      links: puzzle.links.map((l) => ({ id: l.id, from: l.from, to: l.to, ticks: l.length + (own(choices.tokens, l.id) ?? 0) })).sort(byId),
    }
    return {
      plan, // never written to, so copies share it
      next: 0,
      phase: 'running',
      nodes: new Map(plan.nodes.map((n) => [n.id, { state: 'idle', got: 0, left: 0 }])),
      pulses: [],
      open: new Map(puzzle.links.map((l) => [l.id, !l.closed])),
      events: [],
    }
  }

  /** Plays one tick and returns its events. Nothing in it depends on the order of the data. */
  function step(run) {
    if (run.phase !== 'running') return []
    const { nodes, links } = run.plan
    const tick = run.next++
    const events = []
    const tell = (event, id, count) => events.push({ tick, event, ...(id && { id }), ...(count && { count }) })
    const waits = (at) => at.state === 'idle' || at.state === 'charging'
    const prime = (node, at) => {
      Object.assign(at, { state: 'primed', left: node.hold })
      tell('node_primed', node.id)
    }

    // 1. The sources that start in this tick.
    for (const node of nodes) {
      if (node.kind !== 'source' || node.start !== tick) continue
      tell('source_started', node.id)
      prime(node, run.nodes.get(node.id))
    }

    // 2. The pulses that arrive, added up for each node.
    const arrived = new Map()
    for (const link of links) {
      if (!run.pulses.some((p) => p.link === link.id && p.due === tick)) continue
      tell('pulse_arrived', link.id)
      if (waits(run.nodes.get(link.to))) arrived.set(link.to, (arrived.get(link.to) ?? 0) + 1)
      else tell('pulse_wasted', link.id)
    }
    run.pulses = run.pulses.filter((p) => p.due !== tick)

    // 3. Each node changes once, with its whole sum.
    for (const node of nodes) {
      const sum = arrived.get(node.id)
      if (!sum) continue
      const at = run.nodes.get(node.id)
      if (node.kind === 'narrow' && sum > 1) {
        at.state = 'jammed'
        tell('node_jammed', node.id)
      } else if (node.kind === 'meet' && sum < node.need) {
        tell('node_faded', node.id, `${sum}/${node.need}`)
      } else {
        at.got += sum
        if (at.got >= node.need) prime(node, at)
        else {
          at.state = 'charging'
          tell('node_charged', node.id, `${at.got}/${node.need}`)
        }
      }
    }

    // 4. The nodes that had nothing left to wait for fire; the others count down.
    const opened = new Set()
    for (const node of nodes) {
      const at = run.nodes.get(node.id)
      if (at.state !== 'primed') continue
      if (at.left > 0) {
        at.left--
        continue
      }
      at.state = 'spent'
      tell('node_fired', node.id)
      for (const link of links) {
        if (link.from !== node.id || (node.kind === 'selector' && node.way !== link.id)) continue
        if (run.open.get(link.id)) {
          run.pulses.push({ link: link.id, sent: tick, due: tick + link.ticks })
          tell('pulse_sent', link.id)
        } else tell('pulse_blocked', link.id)
      }
      for (const id of node.opens) opened.add(id)
    }

    // 5. The links they open, for the pulses that leave from the next tick on.
    for (const { id } of links) {
      if (!opened.has(id) || run.open.get(id)) continue
      run.open.set(id, true)
      tell('link_opened', id)
    }

    // 6. The end.
    if (nodes.every((n) => !n.goal || run.nodes.get(n.id).state === 'spent')) run.phase = 'solved'
    else if (!run.pulses.length && ![...run.nodes.values()].some((at) => at.state === 'primed') &&
      !nodes.some((n) => n.kind === 'source' && n.start > tick)) run.phase = 'stalled'
    if (run.phase !== 'running') tell(`puzzle_${run.phase}`)

    run.events.push(...events)
    return events
  }

  /** The same run, to be played ahead without touching this one. */
  function copy(run) {
    const { plan, ...rest } = run
    return { plan, ...structuredClone(rest) }
  }

  /** What a view may read: a copy, so that writing to it changes nothing. */
  function state(run) {
    return structuredClone({
      tick: Math.max(run.next - 1, 0),
      phase: run.phase,
      nodes: Object.fromEntries(run.nodes),
      pulses: run.pulses,
      open: Object.fromEntries(run.open),
    })
  }

  /** A whole run. It always ends: a node fires once, so a link is used once. */
  function play(puzzle, choices) {
    const run = start(puzzle, choices)
    while (run.phase === 'running') step(run)
    return run
  }

  const text = (events) => events.map(({ tick, event, id, count }) => [tick, event, id, count].filter((v) => v !== undefined).join(' ')).join('\n')

  return { check, checkChoices, start, step, copy, state, play, text, own }
})()
