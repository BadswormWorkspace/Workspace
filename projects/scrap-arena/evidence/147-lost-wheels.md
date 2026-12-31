# A vehicle that lost wheels (#147)

Date: 2026-12-30, Godot 4.8, on `244acee` of `concept/scrap-arena`. The values
are nora-game-designer's first ones, to be judged by playing.

## What changed

- **With a wheel or more left**, the drawn body leans to the corners that have
  none, by 0.25 m at most at a corner of the hull. It follows as fast as the
  suspension does (`WheelMotion.FOLLOW`).
- **Corners that keep their wheel drop too**, by 0.135 m at most, measured on
  the chassis for every set of lost wheels. The body is drawn stiff: held at
  three corners it could not lean at all. With one wheel lost, the two corners
  beside it drop by about half as much as it does and the far one stays. With
  two lost on a diagonal, all four drop alike, by about 0.125 m. This is less
  than the suspension's travel (`WheelMotion.TRAVEL`, 0.15 m), and the wheels
  themselves stay on the ground.
- **Only the drawing leans.** Colliders, aim, the point shots leave from, speed
  and steering are as before. So a shot can strike up to half a cube from where
  the body is seen.
- **In the workshop** the model leans too, whole, so what is pointed at is what
  is seen. The debug hangar's editor keeps designs level.

Captures: `147-lost-wheels.png` (in a fight, from the front left and from ahead)
and `147-lost-wheels-workshop.png`, in
`workspace/2026-12-25_scrap-arena/captures/`.

## With no wheel left

It already lay on the ground in a fight: with the wheels' colliders gone, the
whole robot falls 0.5 m, and at mobility 0 it does not drive. Nothing is drawn
lower there, or it would sink into the ground. Two things were wrong after the
workshop and are corrected:

- The robot built again without wheels turned on the spot when steered. Now a
  player's robot with no thrust does not turn. This holds for one on legs that
  lost them too.
- The workshop kept the lowered height as the place to stand. It now takes the
  height of the robot's lowest cube. This is done for every robot, and changes
  nothing for one whose lowest cube is at row 0, as in every design in
  `data/robots/`.

## Not here

Getting a lost wheel back. It is a choice for the owner, in an issue of its own.

## Checks

- `game/tests/test_lost_wheels.gd`: the lean for every set of lost wheels, its
  limit, colliders and muzzle unchanged, a part that comes off a leaning body,
  no wheels, the workshop and the editor.
- The headless suite: every file exits 0.
- Frame time not measured.
