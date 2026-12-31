# The ammunition plan tried on the code (issue #198)

2026-12-31, development machine, Windows 11, Godot 4.8, headless. Source:
`16b466e` of `concept/scrap-arena`. No file of the game was changed. The two
scripts are in `ammunition-plan-198/`; they run from
`projects/scrap-arena/game/`. Every number below is the outcome of this pass.

The plan (`docs/scrap-arena/ammunition-plan.md`) was read against the code, and
against the damage kinds and chains plans as corrected in #170 and #177. Those
two are not built, so what the plan takes from them was compared with their
text only.

## What a wave takes from the stocks

`ammo_bot.gd` is the bot of [`opening-145.md`](opening-145.md) on the game's
own waves (one siege tank, two, the leader and one), counting the shots its
guns fire. Nothing limits them, and no gun is changed.

```
<godot-4.8-console-exe> --headless --fixed-fps 60 --path . \
  -s <absolute path>/evidence/ammunition-plan-198/ammo_bot.gd -- \
  policy=circle|dodge design=vehicle|tank aim=core|sweep seed=<n> limit=400
```

The vehicle has the `vehicle_gun`, the tank the `heavy_cannon`. Shots fired in
each wave; "lost" is a wave the bot died in, "stopped" one still open at the
400 s limit.

| Design | Aim | Policy, seed | Wave 1 | Wave 2 | Final wave |
|---|---|---|---|---|---|
| vehicle | core | circle | 32 | 175 | 302, won |
| vehicle | core | dodge | 39 | 145 | 57, won |
| vehicle | sweep | circle, 1 | 266 | 124, lost | |
| vehicle | sweep | circle, 2 | 188 | 108, lost | |
| vehicle | sweep | circle, 3 | 747 | 138, lost | |
| vehicle | sweep | dodge, 1 | 1847, stopped | | |
| vehicle | sweep | dodge, 2 | 1847, stopped | | |
| vehicle | sweep | dodge, 3 | 325, lost | | |
| tank | core | circle | 11 | 34 | 34, won |
| tank | core | dodge | 11 | 33 | 36, won |
| tank | sweep | circle, 1 | 64 | 88 | 24, lost |
| tank | sweep | circle, 2 | 47 | 48, lost | |
| tank | sweep | circle, 3 | 65 | 169, stopped | |
| tank | sweep | dodge, 1 | 43 | 46, lost | |
| tank | sweep | dodge, 2 | 84 | 44, lost | |
| tank | sweep | dodge, 3 | 36 | 74 | 39, lost |

- **The plan's 24 solid shot were too few for perfect aim:** both runs that
  aimed at the core used more in waves 2 and 3. The 300 rounds were passed
  once, by 2.
- **So the stocks are now 480 rounds and 60 solid shot** (D1). The most the
  core aim used is 302 and 36, which leaves 37% and 40%.
- **A player who sweeps will still run dry** in some waves, with any stock
  worth counting. The plan had no way out for a tank with nothing left, which
  has no ram. It has one now (D15).

**Limits.** It is a bot, not a person. It holds FIRE as long as an enemy
lives, also at one behind a building, so it wastes more than a person who lets
go. It never misses where it aims, collects nothing, and buys nothing. The
three runs stopped at 400 s were left with one enemy that had lost its gun.
Such an enemy will ram once #183 is merged, which ends that wait.

## What a shell does

```
<godot-4.8-console-exe> --headless --path . \
  -s <absolute path>/evidence/ammunition-plan-198/shell_probe.gd
```

The hit is the game's `take_hit` with 22.5. The blast is worked out by the
chains plan's rules (22.5 at the centre, none at 2 m, halved by each standing
cube on the line, twice as much on brick) and applied to the real cubes. It is
not a build of either plan. Shots 1.75 m up, at a cube's centre and 0.2 m from
it both ways ("corner").

| Piece | One shell, centre and corner |
|---|---|
| `brick_wall` | 7 cubes gone, 1.5 m wide and high, in both |
| `concrete_wall` | 1 cube gone in both |
| `steel_column` | cut in both |

Shots to cut a column, each aimed where the last one was until nothing is left
on its line, then 0.5 m to its side:

| Column | Shells | Solid shot |
|---|---|---|
| `steel_column` | 1 in both | 1 in both |
| `concrete_pillar` | 3 in both | 3 at the centre, 4 at the corner |
| `water_tower_leg` | 4 in both | 4 in both |

D10's three cases hold. `weapons-and-damage-design.md`, section 5, expected a
column two cubes thick to take more shells than solid shot. It does not.

**On a robot** (the tank's design, hit from the front, the back and the side at
1 m). The chains plan finds the point a robot is hit at with a ray from the
blast's centre to the robot's. From a centre on the hull, that ray meets a face
0.50, 0.50 and 1.00 m further in, where 16.9, 16.9 and 11.2 of 22.5 are left.
The plan now gives the robot struck the whole blast, at the point of impact
(D10).

## What was corrected in the plan

| Where | Was | Is |
|---|---|---|
| D1, tasks 2, 5, 6 | 300 rounds, 24 solid shot | 480 and 60, as measured above |
| D6 | every destroyed enemy drops a box | not the last of a wave, whose box the free refill makes worth nothing, nor the leader, whose end wins the run |
| D10, Task 4 | the blast on the robot struck was left to the chains plan's ray | taken at the point of impact |
| D12, Task 6 | orange and red tracers, orange crate marker | violet: orange is an enemy's warning and shells, red an enemy type's default |
| D13 | "The game has no audio yet" | sounds are in since #100: the dry click is wired by name and silent until it has files |
| D15 | | new: a box for a robot with every gun empty |
| Task 3 | | the debug hangar clears the special types' systems too: `_clear_yard` clears `arena.projectiles` alone |
| Task 4 | "the chains plan's blast scene" | `ImpactEffects.blast`, in the game since #100, with its size and shake scaled |
| Task 5 | | the storage tank's radius (11 m since #177); markers go when the run ends |
| Assumptions | A1 to A7 | A1, A4 and A5 as the two plans now write them; A8; the open pull requests that change the same files |

## What was checked and holds

- C and the mouse wheel are free in a fight: only `workshop.gd` reads the
  wheel (D3).
- `RobotBody.fire_weapons_at` is the one place the player's guns fire, and
  spawns before it sets the cooldown, so a shot that did not leave is not spent
  (Review Focus 2). Enemies spawn their own shots in `enemy_robot.gd` (D2).
- The two guns are still the only weapons in `data/modules/`, at 0.2 s and
  1.5 s, and 10 and 45 damage (D1).
- `Arena._close_workshop`, `_spawn_player`, `_start_wave`, `open_workshop`,
  `_build_hud`, `_set_fight_hud`, `PICKUP_RADIUS` and `PICKUP_HEIGHT` are as
  the tasks name them. `restart` loads the scene again, so a stock the `Arena`
  makes starts new (Review Focus 5).
- `_check_each_weapon_cuts_a_column` takes damage, interval and speed for each
  weapon, so the loop over types passes `damage * damage_share` (A2, Task 4).
