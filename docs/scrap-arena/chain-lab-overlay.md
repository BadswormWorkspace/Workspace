# Chain Reaction Lab: the overlay, on paper

Issue #450, deliverable 2, by lena, 2027-01-01. **All of it is [Proposed]:** words
and text sketches, nothing built, no picture made. It is a fictional puzzle:
abstract nodes that pass an imaginary energy, the *flux*, in pulses. It is
separate from the game's own chains and changes nothing there.

The words for nodes, links and states are rex's (deliverable 1, first version, a
proposal): if the puzzles change them, this page follows. The example graph is
not one of the puzzles: it is something to draw on.

## What the player must read

| Question | When | Answered by |
|---|---|---|
| What is linked to what, which way, and how long is it? | always | arrowheads and tick marks |
| What kind of node is this? | always | its outline |
| What is it doing? | always | the mark inside or beside it |
| What happens if I touch this source? | before acting | the preview: tick numbers |
| What happens on the next tick? | while it runs | the word `next` and the ORDER list |
| Why did it stop? | at the end | the node and the reason, in words |
| How do I try again? | always | Reset |

## Nodes

A node has a letter. **The outline says the kind and never changes; the mark says
the state.** Colour may add to either and replaces neither.

| Kind | Outline | In the sketches |
|---|---|---|
| source, touched by the player | double ring with a notch | `>A<` |
| relay, one pulse is enough | circle | `(B)` |
| collector, keeps pulses until it has enough | square | `[K]` |
| meet, needs them in the same tick | diamond | `<D>` |
| narrow, one pulse a tick | narrow waist | `}N{` |
| selector, sends to one output | circle with an arm toward it | `{C}` |
| goal | double square | `[[G]]` |

| State | Mark | In the sketches | Said in words |
|---|---|---|---|
| idle | empty | nothing | Idle |
| charging | as many segments filled as pulses, and the count | `1/2` | Charging, 1 of 2 |
| primed | full, with the ticks left | `in 2` | Fires in 2 |
| firing | short rays around it, for that tick | `*` | Firing |
| spent | a cross | `x` | Spent |
| jammed | hatched, with a bar across | `!` | Jammed |

A node that changes on the next tick carries the word `next`.

## Links

- One line, one way, the arrowhead at the receiving end. No node on top of a
  line; where two lines cross without touching, one jumps over the other.
- **Length** is shown by as many tick marks as ticks, with the figure above four.
  The sketches write the figure.
- **A pulse on the way** is a dot at its place on the line, one tick mark a tick.
- **Closed** is a gate across the line. A command link ends on the gate it opens,
  not on a node, and is drawn thinner:

```
 (F) ----1----| |-----> (H)        closed
 (K) ..opens...^                   fires, and the gate lifts
```

- **An output a selector has not chosen** is dotted.
- At rest the lines are thin. Pointing at a node thickens those that leave it and
  those that reach it.

## The screen

### 1. Setup

```
 PUZZLE 1 · SETUP                                                          Tick 0
+--------------------------------------------------------+----------------------+
|                                                        | GOAL                 |
|  >A< --1--> (B) -------2-------> <D>0/2 --1--> [[G]]   | Light G              |
|   |                              ^ ^                   |                      |
|   1                              | |                   | C SENDS TO           |
|   v                              | |                   | > D    (E)           |
|  {C} --------------1-------------' |                   |                      |
|   :                                |                   | ORDER                |
|   :..1..> (E) --------1------------'                   | Nothing yet          |
|                                                        |                      |
+--------------------------------------------------------+----------------------+
 Point at a source                                               [Reset] [Replay]
```

- The player prepares: one press on a selector moves its arm to the next output.
  The right column says where it sends.
- **One press on a source touches it,** and the run starts. By keyboard: a node's
  letter points at it, Enter presses. A button with nothing to do looks off.

### 2. The preview

Pointing at a source shows what touching it would do. Nothing has happened:
states stay as they are, and each node gets the ticks at which something reaches
it. The flux is deterministic, so the preview is the run itself, worked out
ahead (to agree with ilan).

```
 PUZZLE 1 · SETUP, PREVIEW                                                 Tick 0
+--------------------------------------------------------+----------------------+
|                                                        | IF YOU TOUCH A       |
|  >A<0 --1--> (B)1 ------2------> <D>2,3 -1--> [[G]]    | 0  A fires           |
|   |                              ^ ^                   | 1  B, C fire         |
|   1                              | |                   | 2  D 1 of 2, lost    |
|   v                              | |                   | 3  D 1 of 2, lost    |
|  {C}1 -------------1-------------' |                   |                      |
|   :                                |                   | Stalled: G stays     |
|   :..1..> (E) --------1------------'                   | unlit                |
|                                                        |                      |
+--------------------------------------------------------+----------------------+
 Nothing has happened yet                                        [Reset] [Replay]
```

- **The preview shows the failure too,** and names it: here D gets one pulse at
  tick 2 and one at tick 3, and a meet node keeps neither.
- The player then moves C to E. The list reads `D 2 of 2` at tick 3 and
  `G lights at tick 4`.

### 3. The run

C now sends to E.

```
 PUZZLE 1 · RUNNING                                                        Tick 2
+--------------------------------------------------------+----------------------+
|                                                        | ORDER                |
|  >A<x --1--> (B)x ---2---o---> <D>0/2 next -1-> [[G]]  | 0  A       done      |
|   |                              ^ ^                   | 1  B, C    done      |
|   1                              : |                   | 2  E       now       |
|   v                              : |                   | 3  D       next      |
|  {C}x ...........1...............' |                   | 4  G                 |
|   |                                o                   |                      |
|   '--1--> (E)* --------1-----------'                   | C SENDS TO           |
|                                                        |  D    >(E)           |
+--------------------------------------------------------+----------------------+
 Now E · next D                                            [Pause] [Step] [Reset]
```

- A tick lasts one second (first value). `Pause` holds the run, `Step` moves one
  tick and stops. The player never needs speed to read it.
- What happens in the same tick changes together.

### How it ends

One line under the board, and the node it speaks of is outlined.

- `Solved at tick 4`
- `Stalled at tick 3: D needs 2 pulses in the same tick`
- `Stalled at tick 3: N is jammed, two pulses at once`

A run that stalls always names a node and a reason. The ORDER list keeps what
leaves no trace on the board: a meet node that lost its charge, and a pulse that
a spent node ignored.

## Reset and repeat

- `Reset` is always there, takes one press, asks nothing and goes back to tick 0.
- The same setup and the same touch give the same run, tick for tick.
- `Replay` shows the last run again without changing the puzzle.

## Reading

- Text at least 16 px at 900 lines, in English as the game's HUD, on a dark
  backing.
- Nothing is told by colour, sound or movement alone: outlines, marks, tick
  numbers and the ORDER list say it all on a still picture. Sound is muted at
  start.
- No more than three changes of brightness a second.
- First value, to try: at most twelve nodes on a screen. Above that the numbers
  and the lines crowd.
- Colours, glow and sounds are teo's directions (deliverable 4). The overlay has
  to work in one colour.

## What the others must settle

| Question | Who |
|---|---|
| Can a source be touched while a run goes on? Then the preview is needed then too | rex |
| Does `Reset` keep the selectors as the player set them? Advised: yes, one thing is changed and tried again | rex |
| A pulse at a closed gate: does it wait or is it lost? The overlay must show which | rex |
| Does a relay fire in the tick it receives, as drawn here, or on the next? | rex |
| **How far the preview reaches:** the whole run, or only the next tick. The whole run reads best; it may also solve a puzzle by pointing. To start: the whole run in the first puzzle | rex, then a trial with the owner |
| One computation for preview and run | ilan |

## Checks, for quinn

None has been made.

- [ ] From one still picture a reader says which nodes change on the next tick.
- [ ] The same answers come from a picture without colour, with sound off.
- [ ] The run does what the preview numbered, tick for tick.
- [ ] After `Reset` the puzzle is at tick 0, and the same setup and touch give the
      same run.
- [ ] A reader who sees a stalled run says which node stopped it and why.
- [ ] A reader follows a run using only the ORDER list.
- [ ] A reader tells the seven kinds apart, and the six states.
