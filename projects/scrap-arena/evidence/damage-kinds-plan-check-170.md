# The damage kinds plan tried on the code (issue #170)

2026-12-31, development machine, Windows 11, Godot 4.8
(`4.8.stable.official.6b1d9928d`), headless. Source: `35e70cf` of
`concept/scrap-arena`. `<scratch>` is a copy of `projects/scrap-arena/game`
outside the repository; the game itself was not changed.

## Method

1. The whole suite was run on `35e70cf`. Every test passed.
2. `damage-kinds-plan-170/kinds.patch` was applied to `<scratch>` (`patch -p1`
   from its root). It is the least of the plan that deals damage by kind: D1's
   table for the kit's materials, D2's funnel, D3's argument, and impacts for
   the ram and the crush. It is a trial, not the build. Its `off` switch makes
   every multiplier 1, for the comparison below.
3. The whole suite was run again, as it is, on `<scratch>`.
4. `damage-kinds-plan-170/probe_brick.gd` measured a ram and a crush on a
   brick wall, with the kinds and without.

## The suite with the kinds in

Two tests fail, both because they write a `take_hit` with three arguments:

| Test | What fails |
|---|---|
| `test_stage2c.gd` | `CountingRobot`, a `RobotBody`, overrides `take_hit`: "The function signature doesn't match the parent" |
| `test_fire_signal.gd` | `Target` has a `take_hit` of its own: "Expected 3 argument(s)" |

`test_fire_signal.gd` also overrides `ProjectileSystem.spawn` with four
arguments. The trial did not change `spawn`; the plan's D4 does, so that
override breaks in the same way.

Of the checks that stage a ram or a crush on brick, none fails:

| Check | Without the kinds | With them |
|---|---|---|
| `test_cubes_falling.gd`, a slab falling 4 m on a brick wall | 20 cubes gone | 28 cubes gone |
| `test_m2_stage6.gd`, the vehicle rams a brick wall at 14 m/s | health share 0.935 | 0.935 |

The second does not move because the ram strikes the wall's corner, low down,
where two brick cubes stand on two concrete ones. Without the kinds the blow
of 56 destroys three of the four and the last, cut off, crumbles. With them it
destroys the same three and damages the last, which crumbles too.

## Brick walls are not all brick

`PieceType.cube_material` over the cubes of `brick_wall` and `window_wall`:
the lowest and the highest row, 8 cubes each, are concrete. Some cubes also
show a face of another surface than their material. In `brick_wall`, all 16
concrete cubes have a brick face.

## A ram and a crush on a brick wall

The ram is the vehicle's at 12 m/s, staged as `test_cubes_falling.gd` stages
its own, at x = 1.5 m of a wall 4 m wide. The crush is a `floor_slab` dropped
from 4 m. "Hard" is a copy of the wall whose cubes have 100000 health, so none
goes and all the damage lands on the cubes struck; for the crush its top row,
the concrete one, was removed first.

| Hit | Damage dealt | Health lost, no kinds | Health lost, kinds |
|---|---|---|---|
| ram, hard wall | 47.8 | 47.8 | 95.7 |
| ram, wall as built | 47.8 | 47.8 (2 brick cubes gone) | 80.0 (2 brick, 2 concrete gone) |
| crush, hard wall without its top row | 300 | 300 | 600 |
| crush, wall as built | 300 | 300 (12 brick, 4 concrete gone) | 450 (20 brick, 6 concrete gone) |

On the hard walls the damage is exactly twice. On a wall as built it is less,
since part of the hit goes to concrete.
