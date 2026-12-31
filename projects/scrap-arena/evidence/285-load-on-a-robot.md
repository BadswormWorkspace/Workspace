# A load on a robot (#285)

Date: 2026-12-31. Godot 4.8, headless. Branch `285-load-on-a-robot`, from
`ae32957`. Not looked at on screen.

## The defect

The issue: brought down on a siege tank, the depot's water tank stays on it, is
carried along, and the tank sits 0.2 m low.

The water tank was not the cause. The fall tears off the tank's own turret,
which lies on the hull, under the load. What comes off a robot (`Debris`) was a
loose prop, and a robot's own moves stop against loose props. So the load
pressed the turret into the hull, the tank's move gave way downwards, into the
floor, and then stopped against the turret.

The load is not needed: the turret alone, lying on the hull, was enough to press
the tank into the floor and slow it.

## The change

- While it lies on a live robot, what came off a robot is on `Layers.ON_ROBOTS`,
  as a fallen piece of a building already is: the robot's moves pass it. Off the
  robot for 0.25 s, it is a loose prop again (`debris.gd`).
- While it lies there its friction is 0.05 instead of 1, so it slides off, with
  what lies on it, as the robot drives away. The value is measured: from 0.1 up
  the turret stayed on the tank in some runs.

It holds for every robot, the player's included.

## Checks

`tests/test_m2_stage7_support.gd`, a siege tank in the open with its turret ring
destroyed. It then drives at the player for 5 s; without anything on it, it
covers about 22 m.

| | Before (3 runs) | After (3 runs) |
|---|---|---|
| Turret alone: pressed into the floor | 0.07 to 0.17 m | 0.00 m |
| Turret alone: drives | 5.2 to 6.1 m | 22.2 m |
| Turret alone: left behind by | 1.4 to 3.5 m | 18.5 to 23.0 m |
| 490 kg on the turret: pressed into the floor | 0.30 to 0.45 m | 0.00 m |
| 490 kg on the turret: drives | 4.3 to 5.6 m | 22.2 to 22.3 m |
| 490 kg on the turret: load left behind by | 0.8 to 2.1 m | 6.2 to 21.4 m |

The file passed in every run of the final code, eight in a row and these three.

The check also wants the turret and the load left over 5 m behind, and the
turret a loose prop again. With the load on it the turret may take longer than
the 5 s to slide off: then it must still be on the tank. Kept on the robots'
layer for good, the turret fails the check.

The whole suite passes, 52 files of 52.

## The issue's own scenario

The depot yard is on PR #264; it was borrowed for the runs and is not in this
branch. Tank under the tower, two legs cut:

- **Free to act**, three runs each: before, 11.7 s after the cut the tank was
  still under the tower, within 1.7 m of where it stood. After, it was out, about
  16 m away, on the floor all along, with the water tank left on the ground
  behind it, and then it charged the player.
- **`blow.gd`, as in the issue**: the tank stays on the floor and the water tank
  falls off it, but the script still prints a short drive (1.6 m; before, 1.0 to
  1.4 m). It is not the load: at the end the tank touches only the floor. The
  script makes enemies hold their fire, which also turns off their search for a
  way round, and the tank stands among the legs and the rubble.
- The damage the fall does is the same: 1388 of 5280.

## Not changed

A piece of a building that lies straight on a robot's hull, with nothing torn
off under it, is still carried if it lies flat, as since M2 stage 7. It neither
presses the robot down nor slows it.
