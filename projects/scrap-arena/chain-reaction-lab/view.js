// The page: draws the board from a copy of the core's state and its events, and
// passes the player's choices on (lena's page, #452). It decides nothing of the
// puzzle: with this file gone, the rules and their tests stay as they are.
(() => {
  const { checkChoices, start, step, state, own } = globalThis.ChainLab
  const { journal, next, ending, traces, preview } = globalThis.ChainLabReading
  const PUZZLES = globalThis.ChainLabPuzzles
  const TICK_MS = 1000
  const R = 27

  const ui = {
    index: 0,
    choices: PUZZLES.map(() => ({ ways: {}, tokens: {}, starts: {} })),
    last: PUZZLES.map(() => null), // the choices of the last run, for Replay
    run: null,
    shown: null, // the choices the run was started with
    again: false, // the run is a replay
    fresh: [], // the events of the tick just played
    timer: null,
    held: null, // the token in the player's hand, by its place in the tray
    looking: false, // pointing at Start
  }
  const $ = (id) => document.getElementById(id)
  const entry = () => PUZZLES[ui.index]
  const chosen = () => ui.choices[ui.index]
  const and = (list, last = 'and') => list.join(', ').replace(/, ([^,]*)$/, ` ${last} $1`)
  const nodeOf = (id) => entry().puzzle.nodes.find((n) => n.id === id)
  const name = (link) => `${link.from} to ${link.to}`

  // --- What the player does.

  function pause() {
    clearInterval(ui.timer)
    ui.timer = null
  }

  function tick() {
    ui.fresh = step(ui.run)
    if (ui.run.phase !== 'running') pause()
    render()
  }

  function begin(choices, again = false) {
    pause()
    ui.again = again
    ui.shown = structuredClone(choices)
    ui.last[ui.index] = ui.shown
    ui.run = start(entry().puzzle, ui.shown)
    ui.looking = false
    ui.held = null
    ui.timer = setInterval(tick, TICK_MS)
    tick()
  }

  function reset() {
    pause()
    Object.assign(ui, { run: null, shown: null, again: false, fresh: [], looking: false })
    render()
  }

  function pressNode(id) {
    if (ui.run) return
    const { puzzle } = entry()
    const choices = chosen()
    if (nodeOf(id).kind === 'selector') {
      const ways = puzzle.links.filter((l) => l.from === id).map((l) => l.id)
      choices.ways[id] = ways[(ways.indexOf(own(choices.ways, id)) + 1) % ways.length]
    } else if (Object.hasOwn(puzzle.dials ?? {}, id)) {
      choices.starts[id] = ((own(choices.starts, id) ?? 0) + 1) % (puzzle.dials[id] + 1)
    }
    render()
  }

  /** The tokens of the tray: how many ticks, and the link each lies on. */
  function tray(choices) {
    const placed = Object.entries(choices.tokens)
    return (entry().puzzle.tokens ?? []).map((ticks) => {
      const at = placed.findIndex(([, t]) => t === ticks)
      return { ticks, link: at < 0 ? null : placed.splice(at, 1)[0][0] }
    })
  }

  function pressLink(id) {
    if (ui.run) return
    const { tokens } = chosen()
    if (Object.hasOwn(tokens, id)) delete tokens[id]
    else {
      // The one in the hand, or the only kind there is left.
      const free = tray(chosen()).filter((t) => !t.link)
      const token = ui.held === null ? free[0] : tray(chosen())[ui.held]
      if (token && !token.link) tokens[id] = token.ticks
    }
    ui.held = null
    render()
  }

  // --- Drawing. A link is a line through points; places on it go from 0 to 1.

  function lineOf(link) {
    const { nodes, corners } = entry().board
    const points = [nodes[link.from], ...(own(corners, link.id) ?? []), nodes[link.to]].map((p) => [...p])
    const shorten = (a, b, by) => {
      const far = Math.hypot(b[0] - a[0], b[1] - a[1])
      a[0] += ((b[0] - a[0]) * by) / far
      a[1] += ((b[1] - a[1]) * by) / far
    }
    shorten(points[0], points[1], R + 4)
    shorten(points.at(-1), points.at(-2), edge(nodeOf(link.to), points.at(-1), points.at(-2)) + 12)
    return points
  }

  /** How far a node's outline reaches from its middle, on the side a link comes from. */
  function edge({ kind, goal }, [x, y], from) {
    const far = Math.hypot(from[0] - x, from[1] - y)
    const [dx, dy] = [Math.abs(from[0] - x) / far, Math.abs(from[1] - y) / far]
    const r = R + (goal ? 9 : 0)
    if (kind === 'meet') return (r + 5) / (dx + dy)
    return kind === 'collector' || kind === 'narrow' ? r / Math.max(dx, dy) : r
  }

  function placeOn(points, share) {
    const parts = points.slice(1).map((p, i) => Math.hypot(p[0] - points[i][0], p[1] - points[i][1]))
    let left = share * parts.reduce((a, b) => a + b, 0)
    for (const [i, part] of parts.entries()) {
      if (left <= part || i === parts.length - 1) {
        const [a, b] = [points[i], points[i + 1]]
        const dir = [(b[0] - a[0]) / part, (b[1] - a[1]) / part]
        return { x: a[0] + dir[0] * left, y: a[1] + dir[1] * left, dir }
      }
      left -= part
    }
  }

  /** Where the marks of a link's length go: evenly, but never on a bend. */
  function marksOn(points, ticks) {
    const clear = (at) => points.slice(1, -1).every(([x, y]) => Math.hypot(at.x - x, at.y - y) > 16)
    return Array.from({ length: ticks }, (_, k) => {
      let at = placeOn(points, (k + 0.5) / ticks)
      for (let by = 0.01; !clear(at); by += 0.01) at = placeOn(points, (k + 0.5) / ticks - by)
      return at
    })
  }

  /** A short stroke across the line at a place of it. */
  const across = ({ x, y, dir }, half, css, along = 0) => {
    const [px, py] = [x + dir[0] * along, y + dir[1] * along]
    return `<line class="${css}" x1="${px - dir[1] * half}" y1="${py + dir[0] * half}" x2="${px + dir[1] * half}" y2="${py - dir[0] * half}"/>`
  }

  function drawLink(link, seen, choices, trace) {
    const points = lineOf(link)
    const path = points.map((p) => p.join(',')).join(' ')
    const token = own(choices.tokens, link.id)
    const ticks = link.length + (token ?? 0)
    const end = points.at(-1)
    const { dir } = placeOn(points, 1)
    const head = [[10, 0], [-3, 7], [-3, -7]].map(([a, b]) => `${end[0] + dir[0] * a - dir[1] * b},${end[1] + dir[1] * a + dir[0] * b}`).join(' ')
    const open = seen ? seen.open[link.id] : !link.closed
    const unchosen = nodeOf(link.from).kind === 'selector' && own(choices.ways, link.from) !== link.id
    const label = placeOn(points, link.closed ? 0.26 : 0.5)
    // Beside the line, above it where it can be.
    const turn = label.dir[0] < -0.01 ? -1 : 1
    const off = 20 + (token ? 20 * Math.abs(label.dir[1]) : 0)
    const side = [label.dir[1] * turn * off, -label.dir[0] * turn * off]
    let out = `<polyline class="under" points="${path}"/><polyline class="wire" points="${path}"/><polygon class="head" points="${head}"/>`
    // On one side only, away from the figure: a stroke right across looked like the cross of `spent` (lena).
    for (const at of marksOn(points, ticks)) {
      const to = at.dir[0] < -0.01 ? 11 : -11
      out += `<line class="tick" x1="${at.x}" y1="${at.y}" x2="${at.x + at.dir[1] * to}" y2="${at.y - at.dir[0] * to}"/>`
    }
    if (link.closed) {
      const gate = placeOn(points, 0.5)
      if (open) out += `<g transform="translate(${-gate.dir[1] * -22} ${gate.dir[0] * -22})">${across(gate, 9, 'gate', -5)}${across(gate, 9, 'gate', 5)}</g>`
      else out += across(gate, 16, 'gate', -5) + across(gate, 16, 'gate', 5)
      out += `<text class="mark" x="${gate.x}" y="${gate.y + 34}">${open ? 'open' : 'closed'}${trace.blocked.includes(link.id) ? `, ${link.from} sent nothing` : ''}</text>`
    }
    out += `<text class="length" x="${label.x + side[0] - (token ? 16 : 0)}" y="${label.y + side[1]}">${link.length}</text>`
    if (token) out += `<rect class="token" x="${label.x + side[0] - 6}" y="${label.y + side[1] - 12}" width="32" height="24" rx="12"/><text class="token-text" x="${label.x + side[0] + 10}" y="${label.y + side[1]}">+${token}</text>`
    for (const p of seen?.pulses ?? []) {
      if (p.link !== link.id) continue
      const at = placeOn(points, (seen.tick - p.sent) / (p.due - p.sent))
      out += `<circle class="pulse" cx="${at.x}" cy="${at.y}" r="9"/>`
    }
    const takes = !ui.run && (entry().puzzle.tokens ?? []).length > 0
    const says = `Link ${name(link)}, ${ticks} tick${ticks === 1 ? '' : 's'}${link.closed ? (open ? ', open' : ', closed') : ''}${token ? `, with a token of ${token}` : ''}`
    return `<g class="link ${unchosen ? 'unchosen' : ''} ${takes ? 'press' : ''}" data-link="${link.id}" data-from="${link.from}" data-to="${link.to}"
      ${takes ? 'role="button" tabindex="0"' : 'role="img"'} aria-label="${says}">${out}<polyline class="hit" points="${path}"/></g>`
  }

  /** The outline of a kind, `grow` larger. It never changes with the state. */
  function outline(kind, css, grow = 0) {
    const r = R + grow
    if (kind === 'collector') return `<rect class="${css}" x="${-r + 2}" y="${-r + 2}" width="${2 * r - 4}" height="${2 * r - 4}"/>`
    if (kind === 'meet') return `<polygon class="${css}" points="0,${-r - 5} ${r + 5},0 0,${r + 5} ${-r - 5},0"/>`
    if (kind === 'narrow') return `<path class="${css}" d="M${-r},${-r} H${r} Q${r * 0.25},0 ${r},${r} H${-r} Q${-r * 0.25},0 ${-r},${-r} Z"/>`
    return `<circle class="${css}" r="${r}"/>`
  }

  /** Whether the place over a node is taken: by a link from above, or by the words under a node close above it. */
  function takenAbove({ id }) {
    const { nodes } = entry().board
    const [x, y] = nodes[id]
    const near = Object.values(nodes).some(([a, b]) => Math.abs(a - x) < 2 * R && b < y && y - b < 5 * R)
    return near || entry().puzzle.links.some((l) => {
      const end = l.to === id ? lineOf(l).at(-1) : l.from === id ? lineOf(l)[0] : null
      return end && Math.abs(end[0] - x) < R / 2 && end[1] < y
    })
  }

  function drawNode(node, seen, choices, trace, told, looked, ended) {
    const [x, y] = entry().board.nodes[node.id]
    const at = seen?.nodes[node.id] ?? { state: 'idle', got: 0, left: 0 }
    const firing = ui.fresh.some((e) => e.event === 'node_fired' && e.id === node.id)
    const mark = firing ? 'firing' : at.state
    const dial = Object.hasOwn(entry().puzzle.dials ?? {}, node.id)
    const press = !ui.run && (node.kind === 'selector' || dial)
    const need = node.need ?? 1
    const faded = own(trace.faded, node.id)
    let out = (node.goal ? outline(node.kind, 'goal', 7) : '') + outline(node.kind, 'outline')
    if (node.kind === 'source') out += `<circle class="stroke" r="${R - 7}"/><line class="stroke" x1="${R - 7}" y1="0" x2="${R}" y2="0"/>`
    if (node.kind === 'selector') {
      const way = entry().puzzle.links.find((l) => l.id === own(choices.ways, node.id))
      if (way) {
        const p = lineOf(way)[0]
        const far = Math.hypot(p[0] - x, p[1] - y)
        const [dx, dy] = [(p[0] - x) / far, (p[1] - y) / far]
        out += `<line class="gate" x1="${dx * 15}" y1="${dy * 15}" x2="${dx * (R + 6)}" y2="${dy * (R + 6)}"/>`
      } else out += `<text class="mark letter" x="${R + 10}" y="${-R + 2}">?</text>`
    }
    out += `<rect class="ring" x="${-R - 14}" y="${-R - 14}" width="${2 * R + 28}" height="${2 * R + 28}" rx="8"/>`
    if (faded) out += `<circle class="trace" r="${R + 20}"/>`
    if (mark === 'spent') out += `<path class="stroke" d="M${R - 4},${-R - 8} l12,12 m0,-12 l-12,12"/>`
    if (mark === 'jammed') out += `<path class="stroke" d="M-20,-8 L-8,-20 M8,20 L20,8 M-20,-18 L-18,-20 M18,20 L20,18"/><line class="gate" x1="${-R - 9}" y1="0" x2="-13" y2="0"/><line class="gate" x1="13" y1="0" x2="${R + 9}" y2="0"/>`
    if (mark === 'firing') {
      for (let k = 0; k < 8; k++) {
        const a = (k * Math.PI) / 4 + Math.PI / 8
        out += `<line class="ray" x1="${Math.cos(a) * (R + 12)}" y1="${Math.sin(a) * (R + 12)}" x2="${Math.cos(a) * (R + 21)}" y2="${Math.sin(a) * (R + 21)}"/>`
      }
    }
    if (need > 1 && mark !== 'jammed') {
      for (let k = 0; k < need; k++) out += `<line class="segment ${k < at.got ? 'full' : ''}" x1="${-22 + (44 / need) * k + 2}" y1="${R + 17}" x2="${-22 + (44 / need) * (k + 1) - 2}" y2="${R + 17}"/>`
    }
    out += `<text class="letter" y="1">${node.id}</text>`
    const words = []
    if (need > 1 && !faded && ['idle', 'charging', 'primed'].includes(mark)) words.push(`${at.got}/${need}`)
    if (mark === 'primed') words.push(`in ${at.left + 1}`)
    if (mark === 'jammed') words.push('jammed')
    if (faded) words.push(`faded, ${faded.replace('/', ' of ')}`)
    if (dial && !seen) words.push(`start ${own(choices.starts, node.id) ?? 0}`)
    if (words.length) out += `<text class="mark" y="${need > 1 ? R + 36 : R + 22}">${words.join(' · ')}</text>`
    const ahead = told?.nodes.includes(node.id) ? 'next' : looked && own(looked.marks, node.id)
    if (ahead) out += takenAbove(node) ? `<text class="mark next beside" x="${-R + 7}" y="${-R - 6}">${ahead}</text>` : `<text class="mark next" y="${-R - 23}">${ahead}</text>`
    const way = node.kind === 'selector' ? entry().puzzle.links.find((l) => l.id === own(choices.ways, node.id)) : null
    const says = [`${node.id}, ${node.kind}${node.goal ? ', goal' : ''}`, mark, ...words,
      ...(node.kind === 'selector' ? [way ? `sends to ${way.to}` : 'no way chosen'] : []), ...(told?.nodes.includes(node.id) ? ['changes next'] : [])].join(', ')
    return `<g transform="translate(${x} ${y})" class="node ${mark} ${press ? 'press' : ''} ${ended?.node === node.id ? 'ended' : ''}" data-node="${node.id}"
      ${press ? 'role="button" tabindex="0"' : 'role="img" tabindex="-1"'} aria-label="${says}">${out}</g>`
  }

  function drawControl({ from, opens }) {
    const { nodes } = entry().board
    const gate = placeOn(lineOf(entry().puzzle.links.find((l) => l.id === opens)), 0.5)
    const [x, y] = nodes[from]
    const points = [[x + R + 4, y], [gate.x, y], [gate.x, gate.y - 38]].map((p) => p.join(',')).join(' ')
    return `<polyline class="under" points="${points}"/><polyline class="control" points="${points}"/><text class="length" x="${gate.x + 32}" y="${gate.y - 66}">opens</text>`
  }

  // --- The page, drawn whole each time from `ui`.

  const list = (rows) => `<ol>${rows.map(({ tick: t, said, now }) => `<li class="${now ? 'now' : ''}"><span>${t}</span><span>${said.join('<br>')}</span></li>`).join('')}</ol>`

  /** How each kind of choice is made, for the kinds this puzzle has. */
  function presses({ nodes, tokens = [], dials = {} }) {
    const selectors = nodes.filter((n) => n.kind === 'selector').map((n) => n.id)
    return [
      ...(selectors.length ? [`Press ${and(selectors, 'or')}: each press turns it to its next way`] : []),
      ...(tokens.length ? ['A delay makes a link longer: press it, then the link. Press that link again to take it back'] : []),
      ...Object.entries(dials).map(([id, most]) => `Press ${id}: it starts one tick later, and after ${most} at 0 again`),
    ]
  }

  function side(seen, told, looked) {
    const { puzzle } = entry()
    if (looked) return `<h2>If you start</h2>${list(looked.journal)}<p>${looked.ending.said}</p>`
    if (seen) {
      const rows = journal(ui.run.events, puzzle).map((row) => ({ ...row, now: row.tick === seen.tick }))
      return `<h2>Order</h2>${list(rows)}` + (told ? `<h2>Next, tick ${told.tick}</h2><ul>${(told.said.length ? told.said : ['Nothing changes']).map((s) => `<li>${s}</li>`).join('')}</ul>` : '')
    }
    const choices = chosen()
    const rows = [
      ...puzzle.nodes.filter((n) => n.kind === 'selector').map((n) => {
        const ways = puzzle.links.filter((l) => l.from === n.id)
        const way = ways.find((l) => l.id === own(choices.ways, n.id))
        return way ? `${n.id} sends to ${way.to}` : `${n.id} has no way yet: ${ways.map((l) => l.to).join(' or ')}`
      }),
      ...tray(choices).map((t) => `Delay +${t.ticks} ${t.link ? `on ${name(puzzle.links.find((l) => l.id === t.link))}` : 'not placed'}`),
      ...Object.keys(puzzle.dials ?? {}).map((id) => `${id} starts in tick ${own(choices.starts, id) ?? 0}`),
    ]
    return `<h2>Goal</h2><p>Fire ${and(puzzle.nodes.filter((n) => n.goal).map((n) => n.id))}</p><h2>Your choices</h2><ul>${rows.map((r) => `<li>${r}</li>`).join('')}</ul><h2>To change them</h2>${presses(puzzle).map((r) => `<p>${r}</p>`).join('')}`
  }

  function line(seen, looked, ended, missing) {
    if (ended) return ended.said
    if (seen) {
      const fired = ui.fresh.filter((e) => e.event === 'node_fired').map((e) => e.id)
      return fired.length ? `Now ${and(fired)}` : 'Nothing fires in this tick'
    }
    if (ui.held !== null) {
      const { ticks } = tray(chosen())[ui.held]
      return `Now press a link: it gets ${ticks} tick${ticks === 1 ? '' : 's'} longer`
    }
    if (looked) return `If you start: ${looked.ending.said}`
    const open = entry().puzzle.nodes.filter((n) => n.kind === 'selector' && !own(chosen().ways, n.id)).map((n) => n.id)
    if (open.length) return `Press ${and(open)} to choose ${open.length === 1 ? 'its way' : 'their ways'}`
    if (missing.length) return missing.join('; ')
    return 'Ready to start'
  }

  /** Only what changed: a button replaced between press and release would lose the press. */
  const drawn = {}
  let handing = false
  function put(id, html) {
    if (drawn[id] === html) return
    drawn[id] = html
    $(id).innerHTML = html
  }

  function render() {
    const place = document.activeElement?.closest('[data-key], [data-node], [data-link]')
    const focus = place?.dataset
    const { puzzle, title, idea, preview: shows } = entry()
    const seen = ui.run && state(ui.run)
    const choices = ui.shown ?? chosen()
    const missing = checkChoices(puzzle, chosen())
    const looked = !ui.run && ui.looking && shows && !missing.length ? preview(puzzle, chosen()) : null
    const told = ui.run && next(ui.run, puzzle)
    const ended = ui.run && ending(ui.run, puzzle)
    const trace = traces(ui.run?.events ?? [])
    const phase = !ui.run ? (looked ? 'Setup, preview' : 'Setup') : ui.run.phase !== 'running' ? ui.run.phase : ui.timer ? 'running' : 'paused'

    put('puzzles', PUZZLES.map((p, i) => `<button data-key="puzzle${i}" aria-current="${i === ui.index}">${i + 1}. ${p.title}</button>`).join(''))
    put('title', `<span>${title}: ${idea.toLowerCase()} <b>${phase[0].toUpperCase()}${phase.slice(1)}${ui.again ? ', a replay of the last run with its choices' : ''}</b></span><span>Tick ${seen?.tick ?? 0}</span>`)
    put('board', `<svg viewBox="0 0 900 580" role="group">${puzzle.links.map((l) => drawLink(l, seen, choices, trace)).join('')}${(puzzle.controls ?? []).map(drawControl).join('')}${puzzle.nodes.map((n) => drawNode(n, seen, choices, trace, told, looked, ended)).join('')}</svg>`)
    put('side', side(seen, told, looked))
    const said = (ui.again ? 'Replay: ' : '') + line(seen, looked, ended, missing)
    if ($('line').textContent !== said) $('line').textContent = said

    const button = (key, text, on) => `<button data-key="${key}" aria-disabled="${!on}">${text}</button>`
    put('tokens', ui.run ? '' : tray(chosen()).map((t, i) => (t.link ? '' : `<button data-key="token${i}" aria-pressed="${ui.held === i}">Delay +${t.ticks}</button>`)).join(''))
    put('buttons', !ui.run
      ? button('start', 'Start', !missing.length) + button('reset', 'Reset', false) + button('replay', 'Replay', ui.last[ui.index])
      : ended ? button('reset', 'Reset', true) + button('replay', 'Replay', true)
        : button('pause', ui.timer ? 'Pause' : 'Go on', true) + button('step', 'Step', true) + button('reset', 'Reset', true))

    // What was pointed at by keyboard stays so; after Start that is Pause, after Reset it is Start.
    // A place that was not drawn again is left alone, also on a button that is off.
    if (!focus || place.isConnected) return
    const again = { start: 'pause', pause: 'reset', step: 'reset', replay: 'pause', reset: 'start' }
    const find = (key) => key && document.querySelector(`[data-key="${key}"]:not([aria-disabled="true"])`)
    const target = focus.node ? document.querySelector(`[data-node="${focus.node}"]`)
      : focus.link ? document.querySelector(`[data-link="${focus.link}"]`)
        : find(focus.key) ?? find(again[focus.key])
    at.focusin = null
    handing = true
    target?.focus({ preventScroll: true })
    handing = false
  }

  function press(target) {
    const at = target.closest('[data-key], [data-node], [data-link]')
    if (!at || at.getAttribute('aria-disabled') === 'true') return
    const { key, node, link } = at.dataset
    if (node) pressNode(node)
    else if (link) pressLink(link)
    else if (key.startsWith('puzzle')) {
      reset()
      ui.index = Number(key.slice(6))
      ui.held = null
      render()
    } else if (key.startsWith('token')) {
      const i = Number(key.slice(5))
      ui.held = ui.held === i ? null : i
      render()
    } else if (key === 'start') begin(chosen())
    else if (key === 'replay') begin(ui.last[ui.index], true)
    else if (key === 'reset') reset()
    else if (key === 'step') {
      pause()
      tick()
    } else if (key === 'pause') {
      if (ui.timer) pause()
      else ui.timer = setInterval(tick, TICK_MS)
      render()
    }
  }

  function look(on) {
    if (ui.looking === on || ui.run) return
    ui.looking = on
    render()
  }

  function near(target) {
    const id = target?.closest?.('[data-node]')?.dataset.node
    for (const link of document.querySelectorAll('.link')) link.classList.toggle('near', Boolean(id) && (link.dataset.from === id || link.dataset.to === id))
  }

  document.addEventListener('click', (e) => press(e.target))
  const onStart = (target) => Boolean(target?.closest?.('[data-key="start"]'))
  // The mouse and the keyboard each point on their own. Drawing again gives the
  // keyboard its place back, and nobody pointed at anything by that.
  const at = { pointerover: null, focusin: null }
  for (const event of Object.keys(at)) {
    document.addEventListener(event, (e) => {
      if (handing) return
      at[event] = e.target
      near(e.target)
      look(onStart(at.pointerover) || onStart(at.focusin))
    })
  }
  document.addEventListener('keydown', (e) => {
    if (e.ctrlKey || e.altKey || e.metaKey) return
    // A key held down is one press: on Start the next ones would fall on Pause.
    if (e.repeat && (e.key === 'Enter' || e.key === ' ')) {
      e.preventDefault()
      return
    }
    if ((e.key === 'Enter' || e.key === ' ') && e.target.closest?.('svg')) {
      e.preventDefault()
      press(e.target)
      return
    }
    if (!/^[a-z]$/i.test(e.key)) return
    const ids = entry().puzzle.nodes.map((n) => n.id).filter((id) => id[0].toLowerCase() === e.key.toLowerCase())
    if (!ids.length) return
    const now = ids.indexOf(document.activeElement?.dataset?.node)
    document.querySelector(`[data-node="${ids[(now + 1) % ids.length]}"]`).focus()
  })

  render()
})()
