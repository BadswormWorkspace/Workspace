# The camera by a deck just above the robot (#282)

Date: 2026-12-31, Godot 4.8, on `ae32957` of `concept/scrap-arena`. The yards
are those of PR #264 at `aa2dd5f`, borrowed for the runs and not part of this
change. Everything here ran without a window: nobody has looked at it on screen
yet.

## What was wrong

Reproduced in the overpass yard: the vehicle stops 1.7 m past the deck, and the
camera stays at a height of about 4.9 m, inside the slab (4.5 to 5.0 m).

The camera rises over the robot from the end of its arm, as far as a cast
upwards says is free (#148). That end was the arm's own, one step old. Once the
view has turned, it can lie a few centimetres inside the slab, and a cast that
starts inside a body does not see it: it answered that the whole rise, 1.5 m,
was free. On the next step the end was clear of the slab, and the answer was 0.
The two answers took turns, and the camera hung halfway, in the concrete. From
in there the crosshair met the slab's next cubes, so the aim, which moves with
the camera, never settled.

## What changed, in `camera_rig.gd`

- The arm is cast again for the view as it is now, and the cast upwards starts
  from there, 0.1 m short of what the arm meets.
- A camera that is already higher than that comes down over several frames, as
  before, but no longer through the slab: what would come within 0.3 m of the
  camera (`LENS_RADIUS`) brings it down at once.

How far the camera rises by a wall, and when, is as #148 left it.

## Before and after

Scripted runs of PR #264 (`encounters-218/runs.gd`), one run each:

| Run | Before | After |
| --- | --- | --- |
| Overpass, head-on, seed 1 | loss after 40.1 s | win in 6.9 s |
| Overpass, head-on, seed 2 | win in 8.1 s | win in 7.0 s |
| Overpass, head-on, seed 3 | win in 7.7 s | win in 7.2 s |
| Overpass, bringing the deck down, seed 1 | win in 17.3 s | win in 17.3 s |

In the west house of the square yard, the issue's second place: four spots, eight
headings, the view moving between 5 and 45 degrees down, 4480 steps.

| | Before | After |
| --- | --- | --- |
| Steps with the camera in a wall | 696 | 0 |
| Steps with the aim point within 1 m of the camera | 307 | 0 |
| Steps where the camera moves over 0.2 m up or down | 306 | 25 |
| Steps where it moves over 0.4 m | 8 | 10 |
| The largest such move | 1.11 m | 1.11 m |

The ten moves over 0.4 m, each traced to its cause:

- **Eight are the same before and after**, the largest of 1.11 m among them. The
  arm meets the roof, or leaves it, and changes length at once, as #148 noted
  for turning by a wall.
- **Two are new, of 0.82 and 0.85 m.** The camera stands risen in front of the
  roof's edge, and the view comes up until the edge is over the arm. Before, the
  camera went down through the concrete; now it passes in front of the edge, and
  covers the last part in one step. A smaller `LENS_RADIUS` makes that gentler,
  but the camera then grazes a deck the vehicle backs under.

How these moves look on screen has not been judged: that is for the owner.

Cost of the step that keeps the camera off walls, headless: from 1.6 to 2.9 µs in
the open, from 52 to 61 µs in the house.

## Checks

`game/tests/test_camera_near_walls.gd` has four new checks, by the kit's own
slab on its pillars. All four fail on the old code:

- the camera never enters the deck while the view moves up and down;
- a player who keeps the crosshair on a target ahead has it there;
- the camera never enters the deck while the vehicle backs under it;
- by the deck's edge the camera comes down without entering it, and by less than
  0.7 m in one step.

They run at the game's own rate, one step for each drawn frame. The rest of the
file runs eight steps a frame, and at that rate the blocked aim does not show.

The whole headless suite passes: 52 of 52 test files.
