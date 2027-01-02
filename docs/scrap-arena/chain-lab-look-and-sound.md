# Chain Reaction Lab: look and sound, on paper

Issue #450, deliverable 4, by teo-audio-vfx with astra, 2027-01-01.
**All of it is [Proposed].** Words only: no picture, no sound and nothing built.
A fictional puzzle of abstract nodes that pass an imaginary energy, the *flux*.

The states, events and puzzles are rex's
(`chain-reaction-lab-puzzles.md`, #453), and the shapes, marks and screen are
lena's (`chain-lab-overlay.md`, #452). Neither is merged yet; where this page
differs from them, they are right.

## The idea: a chime of glass and light

The flux is a bead of light that runs along a line. A node is a piece of glass
that fills, rings and goes dark. No flame, burst, fuse or hot metal, and no
sound that imitates a real trigger: the lab stays a puzzle, and does not look or
sound like the game's own chains.

Flat shapes on a plain page. The game's photorealistic finish is for its
renders, not for this.

## Colour

| Used for | Colour | On the background |
|---|---|---|
| background | `#1c222b`, dark slate | |
| lines, outlines | `#9aa4b2`, grey | 6.3 : 1 |
| flux: beads and filled glass | `#5fd0c5`, teal | 8.6 : 1 |
| text, marks, rays | `#f2f4f7`, near white | 14.5 : 1 |
| a spent node | `#6b7280`, ash | 3.3 : 1 |

- **One colour for the flux.** A state changes how much light there is and its
  shape, never the hue.
- No red, yellow, orange or amber: in the game they are the enemy, the player
  and the warnings.
- The teal is measured against the colours the game reserves, with `worst()` of
  `projects/scrap-arena/art/bible/check_effects.py`: its nearest are the green
  of a salvaged module (11.4) and the red of an enemy shot (11.8), over the
  floor of 8.
- **The node's letter sits on a slate disc** at the centre of the glass, the
  same in every state: near white on filled teal would be 1.7 : 1. A mark that
  falls on lit glass is drawn slate (8.6 : 1).
- Teal and grey are close in brightness. A bead is told from its line by being a
  thick round dot, not by colour.

## States

The shape of the node and its mark are lena's; this adds the light.

| State | Light | Sound |
|---|---|---|
| `idle` | empty glass, outline only | none |
| `charging` | one slice fills for each pulse held | the node's note, short and quiet |
| `primed` | full and still, with the ticks left; no blinking | the same note, a little louder |
| `firing` | full, with short rays from its edge onto the background, for that tick only; the number is gone | the node's note, rung in full |
| `spent` | empty and ash, with the cross | none |
| `jammed` | half the glass dark, with lena's hatching and bar; not red | the node's note, choked: no ring |

`primed` and `firing` are told apart by the rays and the number, not by
brightness, which a picture without colour would lose.

## The puzzle's states

The word and the line of text are lena's; this adds the light and the sound.
What is heard is the sound of the event that leads into the state, once.

| State | Seen | Heard |
|---|---|---|
| `setup` | `SETUP` over the board; the board still, beads nowhere; what can be chosen is outlined in near white | none; a soft click when `reset` brings it back |
| `running` | `RUNNING` and the tick's number, which counts up | a soft tick each tick |
| `solved` | `Solved at tick N` under the board; every goal has its second ring filled | the goals' notes as one chord |
| `stalled` | `Stalled at tick N` with the node and the reason; that node outlined, all still | one low note |

## Events

| Event | Seen | Heard |
|---|---|---|
| `source_started` | the inner ring of the source lights | its note |
| `pulse_sent` | the bead leaves the node | none: the firing node has rung |
| `pulse_arrived` | the bead enters the glass and is gone | none: the state it causes is heard |
| `pulse_blocked` | no bead; the mark stays on the gate | a dull tap |
| `pulse_wasted` | the bead stops at the rim and fades | a very quiet breath |
| `node_charged`, `node_primed`, `node_fired`, `node_jammed` | as the states above | as the states above |
| `node_faded` | the slices drain and the broken ring stays | its note, falling away |
| `link_opened` | the gate lifts and stays lifted | two short rising notes |
| `puzzle_solved` | every goal shows its second ring filled | the goals' notes as one chord |
| `puzzle_stalled` | everything holds still; the named node is outlined | one low note |
| `puzzle_reset` | all back at once, with no run backwards | a soft click |

## Anticipation

The player is told what comes next by what is seen, never by sound alone.

- **The bead shows the way and the wait:** it sits on its line, one notch a
  tick, so the tick of arrival can be counted.
- **A node that changes on the next tick** has lena's word `next`, which says it
  all on a still picture. A ring may close around it during the tick, thinner
  than an outline and apart from the node, so that it is not taken for the
  second outline of a goal or of a source.
- **A soft tick** marks each tick while it runs, so a step is heard as a step.

## Movement

- What happens in one tick changes together.
- A bead moves to its next notch and rests there. With reduced motion asked for,
  it jumps.
- No more than three changes of brightness a second, and no flash of the whole
  screen.

## Sound

- **Muted at start, and nothing is lost without it.** No note carries a fact
  that the screen does not show.
- **A note for each node,** fixed in its puzzle, from a five-note scale: any
  notes that ring in the same tick then make a chord, not a clash. Order is
  heard, but is not asked for.
- **One tick, one chord.** The sounds of a tick start together, at most six; the
  rest are left out.
- Short: under 0.6 s, so that a tick is over before the next. The chord of
  `puzzle_solved` may last 1.5 s.
- When they are made, they are computed by a script: no recording, no library,
  no download and no generation.

## Checks, for quinn

None has been made.

- [ ] On a picture without colour a reader names the six states, and tells
      `primed` from `firing`.
- [ ] With sound off a reader gives the same answers as with sound on.
- [ ] Brightness changes no more than three times a second, measured on a
      recording of the screen.
- [ ] A reader says which nodes change on the next tick from one still picture.
- [ ] A charge that fades and a pulse that is blocked are both noticed.

## Not checked, and for the others

- Nothing was drawn or heard. The colours are measured as numbers only, and no
  person has tried them.
- lena: the closing ring beside the word `next`, and ash for a spent node.
- ilan: whether these events are all the page can read.
