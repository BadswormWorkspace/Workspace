// rex's three puzzles (docs/scrap-arena/chain-reaction-lab-puzzles.md, #453).
// `puzzle` is all the core gets. `board` is only for drawing: where each node
// stands, and the corners a link turns at.
globalThis.ChainLabPuzzles = (() => {
  const link = (from, to, length, closed = false) => ({ id: `${from}-${to}`, from, to, length, closed })
  const relays = (...ids) => ids.map((id) => ({ id, kind: 'relay' }))

  return [
    {
      id: 'fork',
      title: 'The fork',
      idea: 'Choose the way.',
      preview: true,
      puzzle: {
        nodes: [
          { id: 'S', kind: 'source' },
          { id: 'A', kind: 'selector' },
          { id: 'H', kind: 'selector' },
          ...relays('B', 'C', 'D', 'E', 'X'),
          { id: 'G', kind: 'collector', need: 2, goal: true },
        ],
        links: [
          link('S', 'A', 1), link('A', 'B', 1), link('A', 'C', 1), link('B', 'G', 1), link('C', 'D', 1),
          link('C', 'E', 1), link('D', 'G', 1), link('E', 'H', 1), link('H', 'G', 1), link('H', 'X', 1),
        ],
      },
      board: {
        nodes: { S: [80, 90], A: [260, 90], B: [450, 90], G: [800, 235], C: [260, 235], D: [450, 235], E: [260, 380], H: [450, 380], X: [450, 510] },
        corners: { 'B-G': [[640, 90]], 'H-G': [[640, 380]] },
      },
    },
    {
      id: 'single-file',
      title: 'Single file',
      idea: 'Keep them apart.',
      preview: false,
      puzzle: {
        nodes: [
          { id: 'S', kind: 'source' },
          ...relays('A', 'B', 'C'),
          { id: 'N', kind: 'narrow', need: 3, goal: true },
          { id: 'M', kind: 'narrow', need: 2, goal: true },
        ],
        links: [
          link('S', 'A', 1), link('A', 'N', 3), link('A', 'B', 1), link('B', 'N', 1),
          link('S', 'C', 3), link('C', 'N', 1), link('B', 'M', 1), link('C', 'M', 2),
        ],
        tokens: [1, 1],
      },
      board: {
        nodes: { S: [80, 290], A: [270, 110], B: [620, 110], C: [620, 470], N: [430, 290], M: [820, 290] },
        corners: { 'S-C': [[270, 470]] },
      },
    },
    {
      id: 'door',
      title: 'Meet at the door',
      idea: 'Be there together.',
      preview: false,
      puzzle: {
        nodes: [
          { id: 'S1', kind: 'source' },
          { id: 'S2', kind: 'source' },
          ...relays('J', 'K', 'A', 'B', 'P', 'Q'),
          { id: 'M', kind: 'meet', need: 3, goal: true },
        ],
        links: [
          link('S1', 'J', 2), link('J', 'K', 2), link('S1', 'A', 2), link('A', 'B', 1), link('B', 'M', 5),
          link('S2', 'P', 1), link('P', 'M', 3, true), link('S2', 'Q', 2), link('Q', 'M', 4),
        ],
        controls: [{ from: 'K', opens: 'P-M' }],
        tokens: [2],
        dials: { S2: 9 },
      },
      board: {
        nodes: { S1: [80, 180], J: [260, 80], K: [430, 80], A: [260, 180], B: [430, 180], S2: [80, 400], P: [270, 320], Q: [270, 480], M: [810, 320] },
        corners: { 'B-M': [[640, 180]], 'Q-M': [[640, 480]] },
      },
    },
  ]
})()
