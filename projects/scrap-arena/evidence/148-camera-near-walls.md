# The camera beside a wall (#148)

Date: 2026-12-31, Godot 4.8, on `4a65e83` of `concept/scrap-arena`.

## What was wrong

Reproduced beside the stack of two containers in the west of the district,
with the vehicle and the tank. There were two causes:

1. **A wall behind.** The spring arm shortens towards its pivot, which is as
   high as the robot's top and over it. The camera ended up to 0.3 m from the
   pivot, among the robot's parts.
2. **A wall beside.** The arm starts 1.8 m to the robot's right. With the robot
   against a wall on that side, it started in the wall, and a cast that starts
   in a body does not see it: the camera went through the container.

A container on its own is 2.5 m high, lower than the pivot, and shortens the
arm only for a view that is level or looks up.

## What changed, in `camera_rig.gd`

- The shoulder draws in as far as a wall beside the robot asks.
- When the shortened arm ends within 2 m of the box round the robot, the camera
  rises over it, by 3 m at most, looking the same way. A ceiling stops it.
- It rises less the higher the view looks above level, and not at all from 25
  degrees up. Without this limit the vehicle under the water tower could not
  fire at what is over it (`test_aim_and_recapture.gd`).

In the open the camera is where it was.

## To know when playing

- Where it rises, the robot is low in the view or mostly out of it, and the
  crosshair falls on a farther point of the ground for the same view angle.
- Turning by a wall, the arm still shortens at once, as before.

The 2 m and the 3 m are first values, to be judged by playing.

## Checks

- `game/tests/test_camera_near_walls.gd`: vehicle and tank, three distances
  from the stack, four headings, views all round, level and 20 degrees down.
  The camera is never through a wall, and never nearer than 1.4 m to the robot.
  Before the change the least distance was 0. It also checks the open and a
  ceiling.
- The headless suite: every file exits 0.
- Cost by a wall, headless: 0.10 ms a physics step for the vehicle and 0.12 ms
  for the tank. The frame time in the game was not measured.
- Captures looked at: `148-camera-near-walls.png`, before and after, in
  `workspace/2026-12-25_scrap-arena/captures/`.
