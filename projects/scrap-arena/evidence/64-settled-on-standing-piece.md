# Parts settled on a standing piece (#64)

Date: 2026-12-31. Godot 4.8, headless. Branch `64-settled-on-standing-piece`.

## The defect

A part that has settled is frozen in place. When what holds it loses cubes, it
must wake and come to rest anew. Only fallen pieces told the parts resting on
them; a standing piece told nobody. So a part settled on a standing piece hung
in the air once that piece was dug.

The same happened in two more cases that the issue does not name, from the same
cause:

- the standing piece breaks;
- the standing piece falls, because what held it up went or a vehicle knocked it
  over.

## The change

A standing piece now wakes the settled parts resting on it when it loses cubes,
breaks or falls (`building.gd`, `_wake_what_rests_on`). The parts resting on
those wake too, as before. What a piece does when dug does not change.

`FallingPiece.wake_what_rests_on` takes any bodies, standing or fallen, and goes
once over the settled parts for each layer of the heap. A collapse asks once for
all the pieces it lets fall.

As with fallen pieces, a dig far from what lies on a piece wakes it too: it falls
no distance and settles again.

## The test

`test_cubes_falling.gd`, `_check_a_part_settled_on_a_standing_piece`: a floor
slab settles on a standing one, which is then destroyed, dug from one side, or
left without its pillar.

| The standing slab | Before: wakes, lowest cube at | After: wakes, lowest cube at |
| --- | --- | --- |
| is destroyed | no, 0.500 m | yes, -0.012 m |
| is dug from one side | no, 0.500 m | yes, 0.001 m |
| loses its pillar | no, 5.000 m | yes, 0.479 m, on the slab that fell |

## Cost of the check

With nothing to wake, in microseconds a call, with other tests running on the PC:

| Settled parts | One piece asks | A collapse of 100 pieces asks |
| --- | --- | --- |
| 100 | 25 | 38 |
| 300 | 77 | 98 |
| 600 | 183 | 188 |

## Not covered

**The ground.** A part settled on ground that is dug still hangs: `GroundGrid`
tells nobody. In the game nothing digs the ground yet, only the scale bench does.
It has to be done with whatever makes shots dig it.

## Frame time: which runs count

Written before any of them. The change runs after every hit, so the issue asks
for the scale bench again. Three runs on the head this paragraph is committed in,
one after the other with `gate_runs.ps1`, no other Godot or Blender running and
the video queue stopped. **All three count, whatever they give, and none is made
again.** Every phase's p95 must be under 16.7 ms and the load under 20 s. They
are compared with the three on `c5e20c9`, the build before this change, in
`163-break-on-landing.md`.
