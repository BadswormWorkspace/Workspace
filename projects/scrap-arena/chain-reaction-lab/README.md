# Chain Reaction Lab: the prototype

Issue #450, deliverable 6. **A prototype, not part of the game.** Three puzzles of abstract nodes that
pass each other *flux*, an imaginary energy. Nothing in it stands for a real substance, device or
building. It shares nothing with the garage or with the game's own chain reactions (#9, #177).

**To play:** open `index.html` from disk in a browser. No server, no network, nothing to install.

| File | What it is |
|---|---|
| `core.js` | the rules: a puzzle and the player's choices in, a list of events out. Knows nothing of the page |
| `reading.js` | the same events in words: what happened, what is next, why it ended |
| `puzzles.js` | rex's three puzzles, as data, and where each node is drawn |
| `view.js`, `view.css`, `index.html` | the page, from lena's overlay. It decides nothing of the puzzle |
| `test/expected/*.txt` | for each puzzle, the list of its solution, written by hand from the rules before the core existed. Meant to check a C++ core too, one day |

Where the rules come from, in `docs/scrap-arena/`: `chain-reaction-lab-puzzles.md` (rex, #453),
`chain-lab-overlay.md` (lena, #452) and `chain-reaction-lab-architecture.md` (#454).

## Checks

From the repository's root. CI does not run them.

    node --test projects/scrap-arena/chain-reaction-lab/test/*.test.mjs
    node projects/scrap-arena/chain-reaction-lab/test/page.check.mjs
    node --test projects/scrap-arena/chain-reaction-lab/test/ui.check.mjs

The first needs only Node. It holds the hand-written lists, every choice a player has, broken puzzles, and
2,000 random graphs for repeatability, reset and preview. The second plays the page in a hidden browser
and needs the repository's `npm ci`; add a folder to keep its pictures. The third tries the controls one by
one in the same browser, with the time driven by the test: keys, Reset, preview, what the screen says, words of
the board that lie on each other or on an arrow, one colour only, and ids that look alike. That shapes differ in one colour is counted in pixels; whether a reader tells them
apart is not.

## First values and calls of the prototype

- A tick lasts one second (lena's first value). The third puzzle's dial goes from 0 to 9.
- With more than one kind of token in a tray, pressing a link without choosing one places the first.
- There is no `puzzle_reset` event: a reset throws the run away, list included, and the page knows
  that it asked for it.
- When more pulses than needed arrive together, the extra ones have no `pulse_wasted`: they came in the
  same tick, and none of them is the extra one.
- Two ids that differ only by capitals are refused: Unreal's names do not tell them apart (dante, #454).
- A key held down is one press.
- Colors are placeholders. There is no sound. Both are teo's (deliverable 4).

## Not done

- No person has tried whether the puzzles are clear or fun, and lena's checks with a reader are not made.
- On a phone the board scrolls sideways inside its frame. It was not made for a phone.
