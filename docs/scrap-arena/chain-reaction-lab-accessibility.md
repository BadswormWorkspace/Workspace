# Chain Reaction Lab: an accessibility check of the prototype

Issue #450. Checked by lena on 2027-01-02 at `e4d014aa` (#504, on top of #458 and #480; not merged when
checked), from a copy served on the same machine, in the Chromium of the test tool. Nothing in the
prototype was changed. The captures are not kept in the repository.

## Result

The three puzzles can be lost and solved by keyboard alone, and in grey every state I saw is still told
apart by a shape or a word. Two collisions of text and one gap for a screen reader are worth correcting.
Nothing else I met stops a player who sees the page.

## Passed

| Check | Found |
|---|---|
| Keyboard | All three solved with Tab, Shift+Tab, Enter, Space and node letters; Pause and Step too. Focus was not lost: after Start it is on Pause, at the end on Reset |
| Visible focus | A frame on buttons and on nodes |
| Grey | Idle, firing, fired, jammed, faded, next, closed and open gate, unchosen way, preview numbers: each has its own shape or word |
| Text contrast | 7:1 or more for every text colour on its ground |
| Size at 1600×900 | Board text 16.6 px or more, the rest 16 px or more |
| Narrow window | At 800×450 and 320×640 the page does not scroll sideways; the board scrolls on its own |
| Text spacing | Wider spacing (WCAG 1.4.12) gave no overlap on the first screen of puzzle 3 |

## To correct

| # | What | Where | Proposed |
|---|---|---|---|
| 1 | Two words are printed on each other and neither reads well: `in 1` under J and `next` over A | Puzzle 3, tick 3 | move one of the two, or put a node's words beside it |
| 2 | The preview numbers over C and E sit on the arrowhead of the link from above | Puzzle 1, pointing at Start | put the number beside the node where a link arrives from above |
| 3 | The preview is not announced: `If you start` is not a live region and the line says `Nothing has happened yet` | Puzzle 1, focus on Start | say the ending in the line, which is announced |

Number 3 comes from the code and the accessibility tree. No screen reader was tried.

## Smaller

- **Delays by keyboard are a long way round.** The links come before the delay buttons in the Tab order.
  In puzzle 2, from its button at the top: ten Tab to the first delay, eight Shift+Tab back to its link. Enter on a
  link with nothing taken places the first free delay, which is shorter, but the page does not say so.
- **Below 900 lines the board's text shrinks** to 14.1 px (1366×657, 1280×720). The 16 px rule of the
  project is stated at 900 lines, where it holds.
- **A focused link** is shown by a thicker line only, much like the links of a focused node.
- **Faint outlines:** the empty charge segments and the dashed border of a button that is off are at
  1.6:1. The figure (`0/3`) and the dimmer text say the same.
- **One-letter keys work anywhere on the page.** They only move the focus; WCAG 2.1.4 still asks for a
  way to turn such keys off, which matters to somebody dictating.

## Not checked

A screen reader, a person who has not seen the puzzles (so criteria R1 and R2 on #450 stay unverified),
Firefox, touch and forced colours.
