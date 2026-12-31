# The chains plan tried on the code (issue #177)

2026-12-31, development machine, Windows 11, Godot 4.8, headless. Source:
`8a6e9e3` of `concept/scrap-arena`. No file of the game was changed. The two
scripts are in `chains-plan-177/`; each runs from `projects/scrap-arena/game/`
as `<godot-4.8-console-exe> --headless --path . -s <script>`.

They compute the plan's blast by its own rules: D1 (each standing cube on the
line halves the damage), D2 (distance to the cube's centre), D8 and D10
(impacts, x2 on brick). The tank's own cubes do not shield. A line is walked
in steps of 0.02 m. Nothing explodes in the game yet, so this is arithmetic on
the real pieces, not a play test.

## A storage tank's blast in the district

`tank_blast.gd`, for each of the district's storage tanks. The centre is the
middle of the tank's standing cubes (D5), 3.78 m up. The tank is 6 m wide, so
its side is 3 m from that centre.

| Tank | Nearest other piece, from the centre | Cubes destroyed, radius 8 and damage 60 | Radius 11 and damage 80 |
|---|---|---|---|
| `TankW0` | 7.63 m, a fence panel | none | none |
| `TankE0` | 11.19 m, a fence panel | none | none |
| `TankE1` | 11.52 m, a container | none | none |

So until Task 7 moves things, a tank's blast breaks nothing in the district,
whichever of the two is used.

## A tank's blast on a wall beside it

`probe.gd`: one kit piece standing 1, 2 and 3 m from the tank's side. Cubes
destroyed:

| Piece | Gap | Radius 8, damage 60 | Radius 11, damage 80 |
|---|---|---|---|
| `brick_wall`, 72 cubes | 1 m | 64 | 72 |
| | 2 m | 56 | 72 |
| | 3 m | 52 | 72 |
| `concrete_wall`, 72 cubes | 1 m | 34 | 72 |
| | 2 m | 0 | 72 |
| | 3 m | 0 | 72 |
| `container`, 402 cubes | 1 m | 0 | 20 |
| | 2 m | 0 | 3 |
| | 3 m | 0 | 0 |

## How long a tank takes to set off by gunfire

Worked out, not measured. A storage tank has 840 cubes: 708 of steel (health
40) and 132 of concrete (25). The vehicle's gun deals 10 every 0.2 s
(`vehicle_gun.tres`, `ModuleType.damage`), the heavy cannon 45 every 1.5 s
(`heavy_cannon.tres`). Shots are normal on both materials.

The time runs from the first shot to the last. A weapon at rest fires at once
(`RobotModule.cooldown` starts at 0, and `RobotBody.fire_weapons_at` sets it
after each shot), so n shots take n - 1 intervals: 16 cannon shots take
15 x 1.5 = 22.5 s.

| The fuse starts below | Cubes to destroy | Health, at least | Gun | Cannon |
|---|---|---|---|---|
| half of the cubes (0.5) | 421 | 14860 | 1486 shots, 297 s | 331 shots, 495 s |
| 0.98 | 17 steel | 680 | 68 shots, 13.4 s | 16 shots, 22.5 s |
| 0.99 | 9 steel | 360 | 36 shots, 7.0 s | 8 shots, 10.5 s |

The first row takes every concrete cube first, the cheapest way.

## Test pieces of any size

The plan's tests need boxes that are not in the kit: a drum of 1 x 1 x 1 m, a
column, a wall three cubes thick. `pillar`, which the plan named as a source,
has no cubes. `probe.gd` makes a `PieceType` of any size in code
(`cube_box`), with a `cube_model` packed from cube meshes named `cell_i_j_k`.
A 1 x 3 x 1 m one, of a material the game does not have yet (rubber, with
`cube_health` set):

- has 24 cubes, the material named, the health given and one collider;
- cut through at its fourth row, splits, and the upper part falls with 8 cubes
  and the same `origin_id`, and settles;
- once settled, is not in `Building.get_falling()`.
