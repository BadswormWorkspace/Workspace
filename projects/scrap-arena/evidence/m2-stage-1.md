# M2 stage 1 evidence: two arenas, and the district blocked out

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Source revision: `770a386`
plus the changes of this stage; the commit that adds this file is the build the
results below describe.

Commands run from `projects/scrap-arena/game/` (the captures from
`projects/scrap-arena/`, as `game`), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe` and `<card>` for
`workspace/2026-12-25_scrap-arena`.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not played the district yet.

## What the stage adds

- **`ArenaLayout`** (`scripts/levels/arena_layout.gd`): where the player, the
  dummy and the enemies start, the two spots checks stage an enemy from, and
  the drivable `bounds`.
- **`M1Level`** (`scripts/levels/m1_level.gd`): the M1 environment and level
  code, moved out of `scripts/arena.gd` and unchanged in what it builds. Its
  layout is the `Arena` constants the M1 checks name.
- **`DistrictLevel`** (`scripts/levels/district_level.gd`): the district,
  blocked out. It has the M1 sky and sun until the light and materials stage.
- **`Arena.level`** (`m1` or `district`) and **`Arena.layout`**. The arena
  starts the player, the dummy and the enemies from the layout. `restart()`
  reloads the scene that is running, so a run in the district restarts in the
  district. `house` and `pillar` exist only in `m1`.
- **`scenes/district.tscn`**, now `application/run/main_scene`.
  `scenes/arena.tscn` still opens the M1 arena.
- **Dev run options** (`scripts/dev_run_options.gd`): the projectile bench and
  the overview capture follow the layout; `--bench-collapse` and the pillar,
  dummy, joint, house and collapse scenarios print an error and quit with code
  2 in the district; a new `--scenario=aerial` hangs the camera over the south
  edge to show a whole level. `Graybox.floor_grid` now draws the 5 m lines for
  both levels.

### The district's layout

North is -Z, the way the player faces. All numbers are metres.

| Place | Where |
|---|---|
| Floor and perimeter | 100 wide (x) and 90 deep (z), four 4 m walls |
| Yard | 44 x 44 of asphalt in the middle, nothing standing in the middle 40 x 40 |
| Player spawn | (0, 30), south of the yard, with two light poles behind it |
| Enemy spawns | (-16, -24), (16, -24) and (0, -24), on the apron north of the yard |
| Dummy spawn | (0, -36.5), under the catwalk |
| Enemy view spots | (0, 18), with the yard ahead of it; (0, -8), with 30 m of yard behind it |
| Workshop | the M1 house (`Building.build_house`) at the north edge, open front to the yard |
| Second building | four wall pieces and a roof piece, as high as the workshop's upper floor |
| Catwalk | a deck 16 m long between the two, at the height of the workshop's upper floor, 5.2 m above the floor underneath |
| Water tower | north east, a tank on four legs |
| Props | containers (some stacked) along the west and east sides and behind the player, tanks, fences, barriers and light poles |

## Agent checks

**RED.** The new test written first, before any code:

```text
> godot --headless --path . -s res://tests/test_m2_stage1.gd
SCRIPT ERROR: Parse Error: Cannot infer the type of "layout" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/test_m2_stage1.gd:64)
   ... (the same for "bounds", "x" and "z" of the layout checks)
ERROR: Failed to load script "res://tests/test_m2_stage1.gd" with error "Parse error".
exit code 1
```

Expected: `Arena` had no `level` or `layout`, and there was no district scene.

**GREEN.** After the implementation, exit code 0:

```text
> godot --headless --path . -s res://tests/test_m2_stage1.gd
PASS  the main scene is the district: res://scenes/district.tscn
PASS  scenes/arena.tscn opens the M1 arena, with its house and its pillar (level m1)
PASS  scenes/district.tscn opens the district, without the house and the pillar (level district)
PASS  the M1 layout returns the constants the M1 checks name
PASS  every M1 spawn lies in the M1 bounds and has room for a dummy (problems: none)
PASS  the district names a spawn for each enemy of wave 1 (3)
PASS  the player starts at the district's spawn
PASS  every spawn of the district lies in its bounds and has room for a dummy (problems: none)
PASS  the player spawns on one side and the enemies on the other, at least 40 m apart
PASS  the middle of the district is open for 40 x 40 m
PASS  the perimeter is closed: no gap in the walls (gaps: none)
PASS  the district has a workshop and a second building, made of pieces
PASS  a catwalk spans the gap between the two buildings, above the head of a robot
PASS  the district has a water tower
PASS  the district has containers, barriers, tanks, light poles and fences (missing: none)
PASS  breaking the two front pillars of a bay brings the floor above down: 8 falling
PASS  with enemies on, wave 1 brings its three enemies within 10 s, inside the district (after 0.0 s)
PASS  they stand on the floor a second later
PASS  restarting a run in the district starts it again in the district
PASS  choosing a design in the district keeps the district
PASS  restarting a run in the m1 starts it again in the m1
PASS  choosing a design in the m1 keeps the m1
m2 stage 1: PASS
```

`_has_room` is asked of the player, dummy and enemy spawns and of both view
spots, with the room a dummy needs (`Arena.DUMMY_ROOM`), on the district
layout as ruled; the robots standing at the spawns are taken off their layers
first so they do not fill the room being asked about. Wave 1's enemies appear
at once, in the first physics frame, because their spots are free.

**The checks can fail.** Run against a district changed on purpose, then
restored:

- one wall removed and a container put in the yard: `FAIL the middle of the
  district is open for 40 x 40 m` and `FAIL the perimeter is closed: no gap in
  the walls (gaps: z -45 at x -50, ...)`;
- the dummy spawn moved inside the workshop's closed bay and the player spawn
  moved past the wall: `FAIL every spawn of the district lies in its bounds and
  has room for a dummy (problems: player (0.0, 0.05, 50.0) outside the bounds,
  ..., dummy (-6.0, 0.05, -36.5) has no room)`.

**Every earlier suite, unchanged, exit code 0 each:**

- `tests/test_stage1.gd` (10 checks, `stage 1: PASS`)
- `tests/test_stage2.gd` (26, `stage 2: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`)
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage3.gd` (19, `stage 3: PASS`)
- `tests/test_stage4.gd` (31, `stage 4: PASS`)
- `tests/test_stage5.gd` (47, `stage 5: PASS`)
- `tests/test_stage6.gd` (29, `stage 6: PASS`)

Each prints no error or warning. `tests/check_physics_engine.gd` prints only
the Jolt pin joint warning, as in stage 7. Both scenes boot headless:
`godot --headless --path . --quit-after 1800` (the district) and
`godot --headless --path . res://scenes/arena.tscn --quit-after 1800` (M1)
each exit with code 0 and print nothing but the engine banner.

## In the real game

**A whole run in the district.** The scripted full run of the earlier stages,
`godot --path . --resolution 1600x900 -- --autoplay=<scratch> --autoplay-session=run`,
ran in the district (the main scene) and exited with code 0, printing no error:
wave 1 cleared, the workshop opened and a collected cannon mounted, the final
wave brought the Warlord and a gunner, the Warlord was destroyed, the end
screen said Victory, and Enter started a new run at wave 1 in the district (its
enemies stood 53 to 56 m from the player at the start of each run, against 20 to
30 m from M1's spawns).

**Benches.** After the stage, in turn:

```text
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --bench-collapse
frame time ms (2036 frames): mean 2.349 | p50 2.093 | p95 4.226 | max 18.815
house: 0 pieces standing at end | most falling at once: 16 | all settled 4.77 s after the pillars broke
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --bench=500 --bench-frames=1200
frame time ms (1200 frames): mean 2.149 | p50 1.884 | p95 3.888 | max 16.797
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=1200
frame time ms (1200 frames): mean 2.110 | p50 1.868 | p95 3.751 | max 5.990
```

The M1 collapse still takes 4.77 s to settle, as in stage 7. The last bench is
the district: 500 projectiles in flight across the whole district, no enemies.
These are single runs on a machine in ordinary use, not a comparison. The
district has not been measured in a fight or with a collapse; the stage's
target is p95 under 16.7 ms.

**The district's refusals.** In the district, each of `--scenario=house`,
`collapse`, `pillar`, `dummy`, `joint` and `--bench-collapse` printed
`needs the M1 arena's house and pillar; run it in res://scenes/arena.tscn` and
exited with code 2.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/m2-stage-1-district-aerial.png --scenario=aerial
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/m2-stage-1-district-overview.png
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/m2-stage-1-district-gunner.png --scenario=enemy-gunner
> godot --path game --resolution 1600x900 res://scenes/arena.tscn -- --capture=<card>/captures/m2-stage-1-m1-overview.png
> godot --path game --resolution 1600x900 res://scenes/arena.tscn -- --capture=<card>/captures/m2-stage-1-m1-aerial.png --scenario=aerial
```

Each run exits with code 0 and prints no error. Seen in the captures:

- **`m2-stage-1-district-aerial.png`:** the whole district from the south. The
  dark asphalt yard fills the middle, with the player's robot below it, two light
  poles behind the robot and concrete barriers across the way in. To the
  north the beige two-storey workshop frame stands on the left, the blue-grey
  second building on the right, and between them a catwalk at the upper floor
  level with the orange dummy under it. The water tower stands in the north
  east. Containers (red, blue, green, ochre, some stacked), pale tanks, blue
  fences and light poles fill the west and east sides; the perimeter walls
  close all four sides.
- **`m2-stage-1-district-overview.png`:** the view the player has at the
  start, turned 20 degrees: the yard ahead, barriers and containers to the
  left, the workshop, catwalk, second building and water tower on the horizon.
- **`m2-stage-1-district-gunner.png`:** the gunner 16 m ahead in the yard, two
  red aim lines to the robot, the buildings behind it. The enemy staging of the
  earlier stages works from the district's view spot.
- **`m2-stage-1-m1-overview.png`:** the M1 arena as it was: the tall pillar,
  the row of crates, the house with the dummy under it.
- **`m2-stage-1-m1-aerial.png`:** the same arena from above, showing the house,
  the pillar, three cover boxes and the crates unchanged.

## Findings

- **A second M1 arena in one process pushes its player up.** The first arena of
  a process starts the player at `(0, 0.05, 0)`. Each later one, created after
  the first was freed, pushes it to about `(0.6, 1.4, -2.0)` in the first
  physics frame, and it settles there. The same happens on `770a386`, so the
  stage did not cause it. Not traced to a cause. It does not touch the new
  test, which asks about layouts, not where the robot stands in M1, but a check
  that compares a robot's position to the M1 spawn after another arena has been
  freed will see it.

## Open after this stage

- **Placeholders.** The workshop is the M1 house, the second building is four
  walls and a roof, and the catwalk, water tower, containers, tanks, fences,
  barriers and light poles are plain boxes. Stages 3, 4 and 6 replace them. The
  catwalk is a static deck held by nothing and cannot fall yet.
- **The look.** The district has the M1 sky, sun and flat colours.
- **Not measured.** Frame time in a fight or a collapse in the district.
- **Not reviewed by the owner.** The size (100 x 90), the yard (44 x 44) and
  where things stand are the agent's choices.
