# The core of the enemy the player aims at (#144)

Date: 2026-12-31, Godot 4.8, headless, on `144-enemy-core-readout-build`. It
builds `docs/scrap-arena/enemy-core-readout-design.md`.

## What changed

- `game/scripts/aimed_enemy.gd` draws a hollow white ring over the core of the
  enemy the player aims at, and a line with its name, core and weapons at the
  top of the screen. Both stay for 2 s after the crosshair leaves it.
- The ring is over the core cube enemies' own aim uses
  (`RobotBody.get_core_global`), so it moves when that cube is destroyed. It
  fills in for 0.1 s when the core loses health.
- With the leader alive its line stays and the other goes under it. Aiming at
  the leader gives it the ring and no second line.

Where the design left room:

- While the crosshair is on an enemy the ring shows, even if its core itself is
  behind a corner. Once the crosshair has left, ring and line hide while a
  structure stands between the camera and the core.
- A falling or lying piece in front of the enemy takes the aim, as it takes the
  shot, but does not hide the ring of an enemy already aimed at.

At 720 lines the ring is 15 pixels wide 10 m from the player, and at its least,
10, at 25 and 45 m.

## Checks

- `game/tests/test_aimed_enemy.gd`, at 1280 by 720: the ring is on the core and
  moves with the cube under it, a hit on the core fills it and one on the armour
  does not, both go 2 s after the crosshair leaves, a wall hides them, a wreck
  has neither, and the two lines do not overlap.
- The headless suite: every file exits 0.
- Frame time not measured. It adds one physics ray a tick, and a second one
  while the aimed enemy is no longer under the crosshair.

## Captures

`144-core-ring.png`, in the Scrap Arena card's `captures/`: the tank from the
front (above) and from the side, at 10, 25 and 45 m, cut from the middle of a
1280 by 720 window and drawn at twice the size. The ring is found in all six,
also at its least size and beside the crosshair. nora-game-designer accepted
them; the least of 10 pixels stays.

## Not done yet

- Someone who was not told about the core clears the first wave: the owner or
  pip judges it.
