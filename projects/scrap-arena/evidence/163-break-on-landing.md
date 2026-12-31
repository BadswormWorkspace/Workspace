# A hard landing breaks the part (#163)

Date: 2026-12-31, Godot 4.8, headless, on the commit of
`163-break-on-landing` that brings this note. It builds D9a and D9b of
`docs/scrap-arena/landing-damage-design.md`, on top of #162.

## What changed

- **The landing.** A falling part keeps the speeds of its last steps. When it
  has lost 5 m/s or more within 0.1 s, and stops losing speed or the 0.1 s end,
  it asks its building to break it, once a fall (`FallingPiece._watch_landing`).
- **The break.** All its glass goes, then the cracks the damage pays for
  (`PieceView.cracks`). The cubes go through the same path as a shot that cuts a
  part (`Building.batch`).
- **The queue.** Parts wait across all buildings, the heaviest first, and one
  breaks in a physics step (`Building._break_landed`). One with nothing to break
  leaves the step to the next. One at rest, or held on a
  robot, by its turn gets no crack. Nor does any with 300 falling.
- **The time limit of a fall** (`FallingPiece.MAX_FALL_SECONDS`, 10 s, counted by
  each part from its own start) no longer freezes a part faster than 0.5 m/s. It
  first slows down, for 10 s more at most.
- **Its parts** take over the strike times and the note that they have landed.
- **Brick's weakness to impacts** is a constant for now
  (`PieceType.IMPACT_MULTIPLIER`), until the damage kinds plan is built.
- **The bench** also prints the most falling parts at once, and the most of them
  and of fragments together.

Three things differ from the design as it was, and it now says so: one part a
step instead of 3 ms, the part held on a robot (nora-game-designer agreed), and
the order in which the numbers come down if the frame time is over (their
proposal).

## What breaks

`game/tests/test_landing_break.gd` compares each piece and speed of
`landing-break-check.md` with the game: the panes, the cracks and the size of
every part are the same.

**Two runs.** Four pieces that fall 9 m leave the same parts, cube by cube,
twice. The tower, brought down in three processes at once, left its 244 parts in
the same places with as many cubes each. With the 3 ms budget of the design's
first version it did not: which parts still fell by their turn depended on the
machine. A collapse can still differ where robots move in it, or with the order
the engine holds the bodies in, as before.

## Measurement 3: the damage of a collapse

As in `162-no-landing-bounce.md`: the same places, 24 runs of each version, and
"before" is that note's, before the limit on the bounce.

| What the robot loses: mean (least to most) | Before #162 | Now | |
| --- | --- | --- | --- |
| Tank at the edge, north | 203 (201 to 205) | 257 (201 to 337) | 127 % |
| Tank 3 m under the edge, the four sides summed | 730 (629 to 786) | 630 (618 to 650) | 86 % |
| of which north | 306 (207 to 364) | 201 (199 to 207) | 66 % |
| Vehicle 3 m under the edge, the four sides summed | 167 (18 to 330) | 173 (18 to 484) | 104 % |

All the parts' damage goes from 1383 (1069 to 1603) to 1287 (1048 to 1683), 93 %.

The one place under the design's 80 % is the one nora-game-designer accepted for
#162. They also accepted that a tank at the edge loses more, on the figures of
the first version (264, 130 %). The robot stands still.

## Measurement 4: the bounce

`game/tests/trace_collapse_bounce.gd`. A part that breaks has its centre of mass
elsewhere at once, so the tool now leaves that jump out of the climb.

| Highest climb | Before #162 | With #162 | Now |
| --- | --- | --- | --- |
| Workshop | 0.39 m | 0.07 m | 0.07 m |
| Tower | 2.84 m | 0.52 m | 0.73 to 0.87 m |

The tower's range is over 15 runs of the first version and those of this one,
which alone gives 0.84 m.

**No part goes up faster than 0.3 m/s.** The tower climbs more all the same, and
slowly. As it lands its parts sink into each other: the pillars at the top come
0.52 m lower than a stiff stack would, then rise back. With #162 alone they stop
at the stiff stack's height. Now, in the run traced, they end 0.22 m over it. My
reading, not checked further: they lie on slabs that have broken and tilt.

**The tower takes longer to come to rest.** Its last part moves until 13.0 s
after the start, against 3.8 s with #162 alone and 9.1 s before it. 244 parts
fall in all, against 94; the design worked out 247.

| After the start | Parts not settled | Over 0.1 m/s | Median of those | Fastest |
| --- | --- | --- | --- | --- |
| 2 s | 230 | 176 | 0.33 m/s | 2.97 m/s |
| 4 s | 76 | 67 | 0.58 m/s | 7.58 m/s |
| 8 s | 39 | 31 | 3.40 m/s | 25.19 m/s |
| 12 s | 1 | 1 | 10.75 m/s | 10.75 m/s |

The fast ones slide off the heap and fall to the ground. The time limit used to
freeze such a part in the air: six in one run, one of them at 22.5 m/s. Now it
stops 11 parts, none in the air, the fastest at 0.34 m/s.

## What one break costs

On the machine of the other notes, headless, all three cracks open:

| Piece | One break |
| --- | --- |
| Concrete floor slab | 7.4 to 8.0 ms |
| Window wall | 2.6 to 2.9 ms |
| Brick wall | 1.9 to 2.4 ms |
| Concrete pillar, one crack | 0.9 to 1.1 ms |

One part breaks in a step, so a slab is the dearest step. About 1 ms of it goes to each body split off, and 1.4 to 2.1 ms to
draw each part anew and give it its colliders.

## Checks

- `test_landing_break.gd` fails with each of these taken out: the strike times
  handed on, the landing's note, its clearing on waking, the rule for a part at
  rest, the heaviest first, the limit of 300, the 5 m/s, the speed under which the
  time limit may freeze a part.
- `test_landing_rebound.gd`: the tower's limit is 1 m now, and no part of it may
  go up faster than 0.3 m/s. Its robot that drives
  along a wall no longer starts inside it.
- `test_cubes_falling.gd`, `test_m2_stage4.gd` and `test_m2_stage7_support.gd`
  took a landing to leave a slab whole; they now follow its parts.
- The headless suite: every file exits 0 but `test_stage3.gd`, which failed
  once and passed 36 times after. It is not this change: without it the same
  check failed once in 30 runs, on the same pillar of the M1 house, whose pieces
  have no cubes and do not break.

## The tower, seen

`163-tower-before-after.mp4` (normal speed, no sound) and
`163-tower-before-after.png` (3 s after the break, and at rest), in the Scrap
Arena card's `captures/`: the bench's tower of ten storeys loses its ground
storey, on `985f42c` without this rule on the left, with it on the right.

- Without it the tower comes down one storey, stands, and loses two wall panels.
- With it all the glass goes and the upper half of one corner comes down in
  pieces, from about 3 to 10 s after the break. **Most of the tower still
  stands:** the lower storeys lose their glass and keep their walls and pillars.
- No part is seen rising, or stopped in the air. No falling body went up
  faster than 0.5 m/s.

nora-game-designer accepts it with no number changed. The owner, shown the clip
in nora-game-designer's chat on 2026-12-31 and asked whether this is enough or
the tower should come down more: "basta cosi." (that is enough). They judged the
clip, not a building brought down in play. Both are in the comments of PR #185.

## Frame time

### On the gate's build: three runs, all under the limit

`fdc0909` is this rule on `0a2c1aa`, the build the scale gate of #65 was
recorded on, where the tower falls. Its script and its three runs were set
before the first one started; all three count. Reference PC, 1600x900,
2026-12-31, started 13:10:10, 13:11:13 and 13:12:14, with
`evidence/cubes-stage-2/gate_runs.ps1`. Frame times in ms, p95 and longest:

| Run | Load | Drive | Collapse | Dig | Burst | Falling parts at most, with fragments | Other programs, mean CPU |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 10.15 s | 13.667, 31.406 | 12.859, 26.444 | 8.245, 13.117 | 11.036, 25.738 | 206, 366 | 19.9 % |
| 2 | 9.12 s | 10.939, 43.670 | **15.130**, 29.341 | 8.487, 13.362 | 6.756, 16.513 | 206, 366 | 18.1 % |
| 3 | 8.41 s | 9.903, 83.191 | 9.512, 22.665 | 6.981, 12.791 | 6.562, 16.791 | 153, 313 | 10.0 % |

The worst collapse leaves 1.6 ms under the 16.7. Without the rule, on `22edafc`
a few minutes later, the collapse's p95 was 8.7 to 8.9 ms with 102 parts at most.
Runs 1 and 2 had both more parts falling and more other work on the PC, so these
three do not say how much each accounts for.

**The Claude sessions were open.** The owner chose that on 2026-12-31, in the
programmer's chat (ilan-gameplay-programmer), when asked to close them and start
the runs: "avvia pure tu, a me da problemi. claude non occupa cosi tanto,
abbiamo 64 gb di ram, poche macchine da gaming lo hanno" (start them yourself,
it gives me trouble; Claude does not take that much, we have 64 GB of RAM, few
gaming machines do). The video queue was stopped.

### On this branch, after its merge from concept: which runs count

Written before any of them. The gate for this rule is three runs of the scale
bench on the head this paragraph is committed in, made one after the other with
`gate_runs.ps1`, no other Godot or Blender running and the video queue stopped.
**All three count, whatever they give, and none is made again.** Every phase's
p95 must be under 16.7 ms and the load under 20 s. If a p95 is over, `MAX_CRACKS`
goes to 2, as the design says. The runs on `fdc0909` above stay in the record
either way.

**The three runs, on `c5e20c9`: every limit holds.** Reference PC, 1600x900,
2026-12-31, started 13:43:09, 13:44:09 and 13:45:07, the Claude sessions open and
the video queue stopped. Each exited with 0 and no error in its log. Frame times
in ms, p95 and longest:

| Run | Load | Drive | Collapse | Dig | Burst | Falling parts at most, with fragments | Other programs, mean CPU |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 10.32 s | **10.738**, 75.514 | 9.481, 25.644 | 7.919, 12.450 | 6.591, 29.801 | 153, 313 | 12.9 % |
| 2 | 8.21 s | 10.329, 16.991 | 9.601, 24.042 | 6.963, 13.372 | 6.508, 15.971 | 174, 334 | 11.8 % |
| 3 | 8.34 s | 10.369, 17.582 | 9.823, 29.928 | 7.939, 13.290 | 6.614, 18.604 | 181, 341 | 13.8 % |

`MAX_CRACKS` stays as it is. The script had waited about 11 minutes for another
session's Godot to end, and started once the PC was quiet. The commit that adds
this table changes this note only.

### On the laptop: no slower with the rule

pip-playtester's runs of 2026-12-31 (#197), Ryzen 7 4800H and GTX 1650 Ti, three
of each, on the builds of the first table above and without the rule:

| Build | Collapse p95 | Falling parts at most |
| --- | --- | --- |
| `0a2c1aa`, without the rule | 35.02, 35.19, 35.59 ms | 102, 102, 102 |
| `fdc0909`, with it | 35.21, 35.33, 35.30 ms | 206, 191, 200 |

The laptop is over 16.7 ms either way. By the owner's choice its numbers do not
count for the gate.

### The first runs, before the bench measured a collapse

`godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`, on
2026-12-31.

**The bench on `concept/scrap-arena` does not measure a collapse.** In its 1 km
city the tower has no piece on the ground, so none breaks: nothing falls, and
the p95 of about 7.8 ms it gives, with or without this rule, means nothing. A
piece moved after it enters the tree is met at the origin by the ground query of
the pieces built later in the frame. `31-final-fixes` (PR #63) has the fix. The
runs below are of two copies with that one fix, not committed here. None of them
counts.

| Run | Rule | Collapse p50 | Collapse p95 | Slowest | Most loose bodies | Dig p50 | CPU in use before the start |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | yes | 10.3 ms | 20.1 ms | 125 ms | 392 | 7.7 ms | 46% |
| 2 | no | 7.3 ms | 9.9 ms | 34 ms | not counted | 6.1 ms | 54% |
| 3 | yes | 7.1 ms | 10.7 ms | 24 ms | 393 | 5.9 ms | 13% |
| 4 | no | 16.3 ms | 17.3 ms | 38 ms | not counted | 14.3 ms | 26% |
| 5 | yes | 16.7 ms | 22.8 ms | 151 ms | 390 | 14.2 ms | 80% |

Loose bodies are falling parts and fragments, 233 of them parts.

The dig breaks no falling part, so the rule does nothing in it: where it is slow,
the machine was busy. It is about 6 ms in runs 2 and 3, slower in run 1, and more
than twice that in runs 4 and 5, beside a program that started during run 4 and
took about six cores. What slowed run 1 is not known. So only runs 2 and 3
compare, and they say the rule may well fit under 16.7 ms. One run is not the
three the design asks for.

## Not done

- The merged head on the laptop: only `fdc0909` was run there.
