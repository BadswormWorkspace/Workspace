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

## The suite

At a fixed 60 frames a second every file passes, 52 of 52, with no script error.

As `run_tests.mjs` runs it, in real time, three files failed now and then:
`test_stage6`, `test_aimed_enemy` and `test_debug_hangar_scene`. They wait a
number of physics ticks for something the game does once a frame, and on a busy
PC two ticks fall in one frame. With the CPU loaded by other work, 8 rounds each:

| | With this change | Without it |
| --- | --- | --- |
| Real time | `test_aimed_enemy` failed 6 times, `test_debug_hangar_scene` once | `test_aimed_enemy` failed 5 times |
| `--fixed-fps 60` | none failed | none failed |

`test_stage6` did not fail in these rounds. The runner is issue #244.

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

**The three runs, on `e840e7d`: every limit holds, and nothing got slower.**
Reference PC, 1600x900, 2026-12-31, started 14:33:00, 14:33:59 and 14:34:57, the
Claude sessions open. Each exited with 0 and no error in its log. Frame times in
ms, p95 and longest:

| Run | Load | Drive | Collapse | Dig | Burst | Other programs, mean CPU |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 8.70 s | 10.003, 16.398 | 10.201, 29.201 | 7.210, 12.931 | 6.750, 16.383 | 15.3 % |
| 2 | 8.28 s | **10.805**, 88.321 | 9.458, 22.622 | 6.849, 14.013 | 6.498, 15.840 | 12.1 % |
| 3 | 8.29 s | 9.864, 79.081 | 9.412, 26.274 | 7.820, 13.738 | 6.387, 16.423 | 11.4 % |
| Before this change, three runs | 8.21 to 10.32 s | 10.329 to 10.738 | 9.481 to 9.823 | 6.963 to 7.939 | 6.508 to 6.614 | 11.8 to 13.8 % |

The commit that adds this table changes no code.
