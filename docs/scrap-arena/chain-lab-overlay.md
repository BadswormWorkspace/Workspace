# Chain Reaction Lab: the overlay, on paper

Issue #450, deliverable 2, by lena, 2027-01-01. **All of it is [Proposed]:** words
and text sketches, nothing built, no picture made. It is a fictional puzzle:
abstract nodes that pass an imaginary energy, the *flux*, in pulses. It is
separate from the game's own chains and changes nothing there.

The words, the rules and the puzzles are rex's (deliverable 1), themselves a
proposal. They are in `chain-reaction-lab-puzzles.md`, in review on #453 and
**not yet merged** into the repository's branch: this page uses them until then,
and where the two differ, that document is right. The sketches draw rex's first
puzzle, the fork.

## What the player must read

| Question | When | Answered by |
|---|---|---|
| What is linked to what, which way, and how long is it? | always | arrowheads and lengths |
| What kind of node is this? | always | its outline |
| What is it doing? | always | the mark beside it |
| What have I chosen? | before the start | selector arms, tokens, dials |
| What will happen? | puzzle 1, before the start | the preview: tick numbers |
| What happens on the next tick? | while it runs | the word `next` and the right column |
| Why did it stop? | at the end | the node and the reason, in words |
| How do I try again? | always | Reset |

## Nodes

A node has a letter. **The outline says the kind and never changes; the mark says
the state.** Colour may add to either and replaces neither.

| Kind | Outline | In the sketches |
|---|---|---|
| `source`, starts by itself at its start tick | double ring with a notch | `>S<` |
| `relay`, needs one pulse | circle | `(B)` |
| `collector`, keeps what it has | square | `[K]` |
| `meet`, needs them in the same tick | diamond | `<M>` |
| `narrow`, two in one tick jam it | narrow waist | `}N{` |
| `selector`, sends one way only | circle with an arm toward it | `{A}` |
| a **goal** is a mark on any kind | a second outline | `[[G]]` |

| State | Mark | In the sketches | Said in words |
|---|---|---|---|
| `idle` | nothing | nothing | Idle |
| `charging` | segments filled, and the count | `1/2` | Charging, 1 of 2 |
| `primed` | full, with the ticks left | `in 1` | Fires in 1 |
| `firing` | short rays, for that tick | `*` | Firing |
| `spent` | a cross | `x` | Spent |
| `jammed` | hatched, with a bar across | `!` | Jammed: two at once |

A node that changes on the next tick carries the word `next`.

A `meet` node that loses its charge goes back to idle, so it keeps a **trace**: a
broken ring and `faded, 2 of 3`, until it charges again or `Reset`.

## Links

- One line, one way, the arrowhead at the receiving end. No node on top of a
  line; where two lines cross without touching, one jumps over the other.
- **Length** is drawn as one tick mark a tick, with the figure beside it. A mark
  is short, on one side of the line and never on a bend: a full stroke across a
  slanted or bent line reads as the `×` of `spent`. The sketches write the figure.
- **A pulse on the way** is a dot at its place on the line.
- **A way a selector has not chosen** is dotted.
- **A delay token** sits on its link and is written after the length: `1+2`.
- **Closed** is a gate across the line. A command link ends on the gate it opens,
  not on a node, and is drawn thinner:

```
 >S<--1+1-->(A)            a token on a link
 >S2< start 3              the dial of a source
 (P)----3----| |---->(M)   closed
 (K)..opens...^            K fires, and the gate lifts
```

- A node that fires into a closed gate sends nothing (`pulse_blocked`). The
  right column says so, `P sent nothing to M: closed`, and a mark stays on the
  gate until `Reset`.
- At rest the lines are thin. Pointing at a node thickens those that leave it and
  those that reach it.

## The screen

Everything is chosen before the start; then the reaction runs by itself.

### 1. Setup

```
 PUZZLE 1 · SETUP                                                           Tick 0
+--------------------------------------------------------+-----------------------+
|                                                        |                       |
|  >S<--1>{A}?...1...>(B)-------1------->[[G]]0/2        | GOAL                  |
|          :                              ^ ^            | Fire G                |
|          v                              | |            |                       |
|         (C)----1--->(D)-------1---------' |            | YOUR CHOICES          |
|          1                                |            | A  ?    (B or C)      |
|          v                                |            | H  ?    (G or X)      |
|         (E)----1--->{H}?......1...........'            |                       |
|                      .                                 |                       |
|                      v                                 |                       |
|                     (X)                                |                       |
|                                                        |                       |
+--------------------------------------------------------+-----------------------+
 Choose a way for A and H                                [Start] [Reset] [Replay]
```

- **A selector** points nowhere until the player chooses: a `?`, and all its
  ways dotted (rex). One press moves its arm to the next way, and the right
  column says where each one sends. `Start` stays off until every selector has a
  way, and the line under the board names the ones that are missing.
- **A delay token:** press the token, then the link. Press it on the link to take
  it back. **A dial:** press it for the next start tick.
- **`Start`** runs the reaction. By keyboard: a node's letter points at it, Enter
  presses. A button with nothing to do looks off.

### 2. The preview, in the first puzzle

Pointing at `Start` shows the whole chain with the choices as they are, here
`A` to `B` and `H` to `G`. Nothing
has happened: states stay as they are, and each node gets the tick in which it
fires or charges.

```
 PUZZLE 1 · SETUP, PREVIEW                                                  Tick 0
+--------------------------------------------------------+-----------------------+
|  1       3           5                  6              | IF YOU START          |
|  >S<--1>{A}----1--->(B)-------1------->[[G]]1/2        | 1  S fires            |
|          :                              ^ ^            | 3  A fires            |
|          v                              | |            | 5  B fires            |
|         (C)----1--->(D)-------1---------' |            | 6  G 1 of 2           |
|          1                                |            |                       |
|          v                                |            | Stalled: G needs      |
|         (E)----1--->{H}-------1-----------'            | 2 pulses, gets 1      |
|                      .                                 |                       |
|                      v                                 |                       |
|                     (X)                                |                       |
|                                                        |                       |
+--------------------------------------------------------+-----------------------+
 Nothing has happened yet                                 [Start] [Reset] [Replay]
```

- It shows the failure too, and names it: here the straight way brings one pulse
  of two.
- The flux is deterministic, so the preview is the run itself, worked out ahead
  (to agree with ilan).
- **In the other puzzles there is no preview before the start** (rex): only the
  next tick, while the reaction runs.

### 3. The run

`A` now sends to `C`, `H` to `G`.

```
 PUZZLE 1 · RUNNING                                                         Tick 7
+--------------------------------------------------------+-----------------------+
|                                                        | ORDER                 |
|  >S<x-1>{A}x...1...>(B)-------1------->[[G]]0/2 next   | 1  S       done       |
|          1                              ^ ^            | 3  A       done       |
|          v                              | |            | 5  C       done       |
|         (C)x---1--->(D)*------1----o----' |            | 7  D, E    now        |
|          1                                |            |                       |
|          v          next                  |            | NEXT, TICK 8          |
|         (E)*---1-o->{H}-------1-----------'            | G  1 of 2             |
|                      .                                 | H  primed             |
|                      v                                 |                       |
|                     (X)                                |                       |
|                                                        |                       |
+--------------------------------------------------------+-----------------------+
 Now D, E                                                   [Pause] [Step] [Reset]
```

- A tick lasts one second (first value). `Pause` holds the run, `Step` moves one
  tick and stops. The player never needs speed to read it.
- What happens in the same tick changes together.

### How it ends

One line under the board, and the node it speaks of is outlined.

- `Solved at tick 11`
- `Stalled at tick 6: G needs 2 pulses, has 1`
- `Stalled: N is jammed, two pulses in one tick`

A run that stalls always names a node and a reason. The right column keeps what
leaves no state behind: a charge that faded, and a pulse that reached a node
which could not use it (`pulse_wasted`).

## Reset and repeat

- `Reset` is always there, takes one press, asks nothing, goes back to setup and
  **keeps the player's choices** (rex).
- The same choices give the same run, tick for tick.
- `Replay` shows the last run again without changing the puzzle.

## Reading

- Text at least 16 px at 900 lines, in English as the game's HUD, on a dark
  backing.
- Nothing is told by colour, sound or movement alone: outlines, marks, tick
  numbers and the right column say it all on a still picture. Sound is muted at
  start.
- No more than three changes of brightness a second.
- First value, to try: at most twelve nodes on a screen. Above that the numbers
  and the lines crowd.
- Colours, glow and sounds are teo's directions (deliverable 4). The overlay has
  to work in one colour.

## What the others must settle

| Question | Who |
|---|---|
| One computation for preview and run, and the events the overlay reads | ilan |

## Checks, for quinn

None has been made.

- [ ] From one still picture a reader says which nodes change on the next tick.
- [ ] The same answers come from a picture without colour, with sound off.
- [ ] In puzzle 1 the run does what the preview numbered, tick for tick.
- [ ] After `Reset` the puzzle is at tick 0 with the same choices, and `Start`
      gives the same run.
- [ ] A reader who sees a stalled run says which node stopped it and why.
- [ ] A reader follows a run using only the right column.
- [ ] A reader tells the kinds apart, the goal mark, and the six states.
