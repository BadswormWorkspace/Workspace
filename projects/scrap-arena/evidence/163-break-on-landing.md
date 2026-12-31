# A hard landing breaks the part (#163)

Date: 2026-12-31, Godot 4.8, headless, on the commit of
`163-break-on-landing` that brings this note. It builds D9a and D9b of
`docs/scrap-arena/landing-damage-design.md`, on top of #162.

**Not measured yet: the frame time.** The design does not accept this rule
without it (measurement 1).

## What changed

- **The landing.** A falling part keeps the speeds of its last steps. When it
  has lost 5 m/s or more within 0.1 s, and stops losing speed or the 0.1 s end,
  it asks its building to break it, once a fall (`FallingPiece._watch_landing`).
- **The break.** All its glass goes, then the cracks the damage pays for
  (`PieceView.cracks`). The cubes go through the same path as a shot that cuts a
  part (`Building.batch`).
- **The queue.** Parts wait across all buildings, the heaviest first, for 3 ms
  a physics step (`Building._break_landed`). One at rest, or held on a robot, by
  its turn gets no crack. Nor does any with 300 falling.
- **Its parts** take over the strike times and the note that they have landed.
- **Brick's weakness to impacts** is a constant for now
  (`PieceType.IMPACT_MULTIPLIER`), until the damage kinds plan is built.
- **The bench** also prints the most falling parts at once, and the most of them
  and of fragments together.

One choice where the design left room: it names only the part that has settled,
and I gave the same rule to one held on a robot, which is at rest too.

## What breaks

`game/tests/test_landing_break.gd` compares each piece and speed of
`landing-break-check.md` with the game: the panes, the cracks and the size of
every part are the same.

**Two runs.** Four pieces that fall 9 m leave the same parts, cube by cube,
twice. A whole building does not promise that: the 3 ms are read from the clock,
so which step a part breaks in depends on the machine. Which cracks a part opens
does not.

## Measurement 3: the damage of a collapse

As in `162-no-landing-bounce.md`: the same places, 24 runs of each version, and
"before" is that note's, before the limit on the bounce.

| What the robot loses: mean (least to most) | Before #162 | Now | |
| --- | --- | --- | --- |
| Tank at the edge, north | 203 (201 to 205) | 264 (201 to 363) | 130 % |
| Tank 3 m under the edge, the four sides summed | 730 (629 to 786) | 629 (618 to 643) | 86 % |
| of which north | 306 (207 to 364) | 200 (199 to 207) | 65 % |
| Vehicle 3 m under the edge, the four sides summed | 167 (18 to 330) | 167 (18 to 330) | 100 % |

All the parts' damage goes from 1383 (1069 to 1603) to 1284 (1071 to 1512), 93 %.

The one place under the design's 80 % is the one nora-game-designer accepted for
#162. The robot stands still.

## Measurement 4: the bounce

`game/tests/trace_collapse_bounce.gd`. A part that breaks has its centre of mass
elsewhere at once, so the tool now leaves that jump out of the climb.

| Highest climb | Before #162 | With #162 | Now |
| --- | --- | --- | --- |
| Workshop | 0.39 m | 0.07 m | 0.05 m |
| Tower, 15 runs | 2.84 m | 0.52 m | 0.74 to 0.87 m |

**No part goes up faster than 0.3 m/s.** The tower climbs more all the same, and
slowly. As it lands its parts sink into each other: the pillars at the top come
0.52 m lower than a stiff stack would, then rise back. With #162 alone they stop
at the stiff stack's height. Now, in the run traced, they end 0.22 m over it. My
reading, not checked further: they lie on slabs that have broken and tilt.

**The tower takes longer to come to rest.** Its last part moves 9.3 to 11.9 s
after the start, against 3.8 s with #162 alone. A part that still falls after
10 s is stopped by `FallingPiece.MAX_FALL_SECONDS`, as before. 244 parts fall in
all, against 94; the design worked out 247.

## What one break costs

On the machine of the other notes, headless, all three cracks open:

| Piece | One break |
| --- | --- |
| Concrete floor slab | 7.4 to 8.0 ms |
| Window wall | 2.6 to 2.9 ms |
| Brick wall | 1.9 to 2.4 ms |
| Concrete pillar, one crack | 0.9 to 1.1 ms |

A slab takes over twice the budget of a step by itself, since the part under way
is finished. About 1 ms of it goes to each body split off, and 1.4 to 2.1 ms to
draw each part anew and give it its colliders.

## Checks

- `test_landing_break.gd` fails with each of these taken out: the strike times
  handed on, the landing's note, its clearing on waking, the rule for a part at
  rest, the heaviest first, the limit of 300, the 5 m/s.
- `test_landing_rebound.gd`: the tower's limit is 1 m now. Its robot that drives
  along a wall no longer starts inside it.
- `test_cubes_falling.gd`, `test_m2_stage4.gd` and `test_m2_stage7_support.gd`
  took a landing to leave a slab whole; they now follow its parts.
- The headless suite: every file exits 0.

## Not done

- Measurement 1, the p95 of the tower's collapse in three runs of the scale
  bench, and measurement 2, the most loose bodies in them.
- Captures of the tower before and after.
- The owner's human check: whether a tall building now breaks as they expect.
