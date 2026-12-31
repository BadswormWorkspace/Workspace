# Proving City Encounters Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Three playable graybox yards (overpass, old-town square, depot tower), each verified by a headless test, scripted runs and native captures.

**Architecture:** `EncounterYard extends Arena` overrides `_build_level()` and builds floor, perimeter and layout; each yard is a subclass with its own scene, opened by scene path. No shared file changes: the yards call the existing static helpers of `DistrictLevel` and `DistrictBuildings`.

**Tech Stack:** Godot 4.8 (GDScript), today's kit pieces, headless tests run by `tests/run_tests.mjs`.

**Spec:** [proving-city-encounters-design.md](proving-city-encounters-design.md)

## Global Constraints

- No new game rule, no new kit piece, no new enemy, **no change to shared code**: only new files. A yard that needs a change becomes an issue for ilan-gameplay-programmer.
- One wave per yard, no leader, no dummy. Enemies: `res://data/enemies/siege_tank.tres`.
- Flat floor, concrete perimeter walls, the district's sky, light and cel look.
- North is -Z. The player starts in the south facing north with the vehicle; key 2 gives the tank.
- Each yard: at least three ways to win; a way that fails its measure is changed or removed and the change goes to the owner.
- Driving up and shooting head-on must not be the fastest way.
- Repository text in English; the repository is public: **no image, video or other asset file is committed**, only scripts and records.
- Files of a new `class_name` or scene are committed with their `.uid` files.

**Paths** are relative to `projects/scrap-arena/game/` unless they start with `projects/` or `docs/`.

**Commands** (Git Bash, from `projects/scrap-arena/game/`):

```bash
export GODOT="$LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe"
"$GODOT" --headless --path . --import          # after adding a class_name
node tests/run_tests.mjs test_yard_overpass    # one test; prints "1 of 1 test files passed"
```

## Review Focus

1. The player presses 2: the yard reloads with the tank, which starts clear of every wall (`_check_common`, tasks 1 to 3).
2. A second wave after the yard is wrecked (Enter, workshop, Enter): every enemy still finds room to appear (`_check_common` with the wrecking callable).
3. Nothing falls by itself in the seconds after loading (`_check_common`).
4. A 4 m opening (one broken panel) does not let the 4 m siege tank out of the square (task 2).
5. Both enemies of the depot appear at once, neither inside a container or the tower (`_check_common`).

---

### Task 1: The yard base and the overpass

**Files:**
- Create: `scripts/levels/yards/encounter_yard.gd`, `scripts/levels/yards/overpass_yard.gd`, `scenes/yards/overpass.tscn`
- Test: `tests/yard_checks.gd` (shared helper, not a test by itself), `tests/test_yard_overpass.gd`

**Interfaces:**
- Produces, `encounter_yard.gd`:
  - `class_name EncounterYard extends Arena`
  - `func _build_level() -> void` — `DistrictLevel.build_environment(self)`, asphalt floor and four walls sized by `yard_size()`, `_build_yard()`, then `layout`: bounds from `yard_size()`, `player_designs`/`design_labels` from `DistrictLevel`, `waves = [wave()]`, `has_dummy = false`, `player_spawn`, `enemy_spawns` from the virtuals, `enemy_view_spot = player_spawn()`, `enemy_behind_view_spot = Vector3.ZERO`
  - virtuals: `yard_size() -> Vector2`, `player_spawn() -> Vector3`, `enemy_spawns() -> Array[Vector3]`, `wave() -> Array[String]` (default: one siege tank), `_build_yard() -> void` (sets `layout_building: Building`, which `_build_level` gives to `layout.largest_building`)
  - `func solid(node_name: String, size: Vector3, center: Vector3) -> void` — a concrete static box, unbreakable
- Produces, `yard_checks.gd` (`extends SceneTree`; tests do `extends "yard_checks.gd"` and override `_run()`):
  - `_yard(scene: String, design := "vehicle", enemies := true) -> Arena` — sets `Arena.player_design_path`, `Arena.enemies_enabled`, `Arena.enemies_hold_fire = true`, adds the scene, waits 10 physics frames
  - `_frames(count: int)`, `_expect(condition: bool, description: String)`, `_done(label: String)` (prints `<label>: PASS` or `<n> FAILED`, quits 0 or 1)
  - `_health(robot: RobotBody) -> float` — sum of its cubes' health
  - `_stage(enemy: EnemyRobot, at: Vector3, yaw: float)` — position, heading, zero velocity, `reset_physics_interpolation()`
  - `_reachable(arena: Arena, from: Vector3, to: Vector3, width: float) -> bool` — breadth-first search over a 0.5 m grid inside `arena.layout.bounds`; a cell is free when a box `width x 3.0 x width` with its bottom at 0.1 overlaps nothing on `Layers.WORLD | Layers.PROPS | Layers.ON_ROBOTS`
  - `_check_common(scene: String, enemy_count: int, wreck: Callable)` — the four checks below

```gdscript
# _check_common, assertions
_expect(fallen.is_empty() and pieces_after == pieces_before, "nothing falls in the first 3 s")        # every Building child
_expect(arena.get_enemies().size() == enemy_count, "its enemies appear (%d)" % arena.get_enemies().size())
# with the tank design: a box of the tank's size (4.0 x 3.0 x 7.5) at the player's start overlaps nothing but the player
_expect(clear, "the tank starts clear of the walls")
# after wreck.call(arena) and 6 s: arena.jump_to_wave(2), 5 s
_expect(arena.get_enemies().size() == enemy_count, "a second wave finds room in the wrecked yard")
```

**Overpass values** (`yard_size` 60 x 80; `player_spawn` (0, 0.05, 30); `enemy_spawns` [(0, 0.05, -28)]):

| Building | Pieces |
|---|---|
| `Overpass` | `concrete_pillar` `PillarNW`, `PillarNE`, `PillarSW`, `PillarSE` at x ±4.5, z ∓4.5 (south is +z); `floor_slab` `Deck` centred on (0, 4.75, 0) |
| `ContainersWest0..2`, `ContainersEast0..2` | stacks of two containers along z at x -7.75 and 7.75, centred on z -8, 4, 16 |

- [ ] **Step 1: Write `tests/yard_checks.gd` and the failing test `tests/test_yard_overpass.gd`**

```gdscript
const SCENE := "res://scenes/yards/overpass.tscn"

# wreck: break PillarSW and PillarSE of "Overpass"
await _check_common(SCENE, 1, wreck)

# the tank stops under the deck: player at (0, 0.05, 26), 15 s
_expect(absf(tank.global_position.z) <= 5.0 and absf(tank.global_position.x) <= 5.0,
	"the tank stops under the deck (%s)" % tank.global_position)

# the deck is a weapon: tank staged at (0, 0.05, 0), player at (0, 0.05, 22), break the south pillars, 6 s
_expect(overpass.find_piece("Deck") == null, "two south pillars cut, the deck falls")
_expect(_health(tank) < before, "it strikes the tank under it (%.0f of %.0f)" % [before - _health(tank), before])

# the side lane: no enemies
_expect(_reachable(arena, Vector3(0, 0, 30), Vector3(-6, 0, -18), 3.0), "the vehicle gets round by the west")
# a ray on Layers.WORLD from (-16, 1.75, 0) to (0, 1.5, 0) hits something
_expect(hidden, "the containers hide the approach")

# among the pillars
_expect(_reachable(arena, Vector3(0, 0, 30), Vector3(0, 0, 0), 3.0), "the vehicle drives in under the deck")
```

- [ ] **Step 2: Run it and see it fail** — `node tests/run_tests.mjs test_yard_overpass`; expected: `FAIL` (the scene does not exist).
- [ ] **Step 3: Implement `encounter_yard.gd`, `overpass_yard.gd` and `overpass.tscn`** (a `Node3D` named `Arena` with the script, as `scenes/district.tscn`). Pillars and slab go through `DistrictLevel._building` and `DistrictBuildings._placed`; containers through `DistrictLevel._containers`.
- [ ] **Step 4: Import and run** — expected: `1 of 1 test files passed`. A failure of "stops under the deck" or "strikes the tank" is a measure of the design: find the cause, move places if that answers it, and if it does not, stop and tell the owner.
- [ ] **Step 5: Open it once by hand** — `"$GODOT" --path . res://scenes/yards/overpass.tscn`; it loads, drives, R reloads the same yard.
- [ ] **Step 6: Commit** — `Add the overpass yard for Scrap Arena (#218)`.

### Task 2: The old-town square

**Files:**
- Create: `scripts/levels/yards/square_yard.gd`, `scenes/yards/square.tscn`
- Test: `tests/test_yard_square.gd`

**Interfaces:**
- Consumes: `EncounterYard` and `yard_checks.gd` of task 1.
- Produces: buildings `WestHouse` (pieces named as `DistrictBuildings._add_walls` names them: `WallRight0` is the window, `WallRight1` the brick panel beside it) and `EastRun` (`Pillar0..2`, `Panel0` at the north, `Panel1`).

**Square values** (`yard_size` 56 x 60; `player_spawn` (0, 0.05, 26); `enemy_spawns` [(0, 0.05, -12), (0, 0.05, -8)]). Solid walls are 4.5 high; the square's inside is x -9..9, z -19..-1.

| Element | Place |
|---|---|
| North side | solid, x -9..9, at z -19.5..-19 |
| South side | solid, x -9..-1.75 and 1.75..9, at z -1..-0.5 |
| Alley | solid walls 0.5 thick with inner faces at x ±1.75, z -1..12 |
| Screen before the alley | solid, x -5..5, centred on z 20 |
| `WestHouse` | north west corner (-19, 0, -15): four pillars, `floor_slab` roof; `Right` [window_wall, brick_wall], `Back` and `Left` two brick_walls, south open |
| West side, rest | solid at x -10..-9, z -19..-15 and -5..-1 |
| `EastRun` | pillars at x 9.5, z -15, -10, -5; brick_wall panels at z -12.5 and -7.5 |
| East side, rest | solid at x 9..10, z -19..-15.5 and -4.5..-1 |

- [ ] **Step 1: Write the failing test**

```gdscript
const SCENE := "res://scenes/yards/square.tscn"
const OUTSIDE := Vector3(14, 0, 14)
const INSIDE := Vector3(0, 0, -10)

# wreck: break Panel0 of "EastRun" and WallRight0 of "WestHouse"
await _check_common(SCENE, 1, wreck)

# geometry, no enemies
_expect(_reachable(arena, OUTSIDE, INSIDE, 3.0), "the vehicle gets into the square")
_expect(not _reachable(arena, INSIDE, OUTSIDE, 4.0), "no way out of it is wide enough for a siege tank")

# the alley, driven: player at (0, 0.05, 16) facing north, controls.move = (0, -1), 6 s
_expect(arena.player.global_position.z < -3.0, "the vehicle drives through the alley (%s)" % arena.player.global_position)

# the window: tank staged at (0, 0.05, -12), player at (-14, 0.05, -12) facing east (yaw -PI/2),
# controls aim at tank.get_core_global() and fire, at most 10 s
_expect(_reachable(arena, OUTSIDE, Vector3(-14, 0, -10), 3.0), "the vehicle enters the house from the south")
_expect(_health(tank) < before, "it hits the tank through the window")

# the breach
_expect(not _vehicle_passes_east(arena), "the east run is closed")   # box 3x3x3 every 0.5 m from x 14 to 6 at z -12.5
# break Panel0 of "EastRun", 6 s
_expect(_vehicle_passes_east(arena), "a broken panel lets the vehicle through")
# and the tank does not get out after the player: enemies on, tank staged at (-4, 0.05, -12.5) facing east,
# player at (26, 0.05, -12.5) (30 m, so it comes), Panel0 broken, 20 s. A 4.0 grid search would not do:
# the pieces are narrowed by their joint, so the gap is a little over 4 m.
_expect(tank.global_position.x < 9.5, "one broken panel does not let the tank out (%s)" % tank.global_position)
```

- [ ] **Step 2: Run it and see it fail** — `node tests/run_tests.mjs test_yard_square`; expected: `FAIL`.
- [ ] **Step 3: Implement `square_yard.gd` and `square.tscn`** — house and run through `DistrictBuildings._placed` and `_add_walls`, solid walls through `solid`.
- [ ] **Step 4: Import and run** — expected: pass. If "a broken panel lets the vehicle through" fails, the design says what happens: the third way becomes a shot through the breach, the test asserts that shot instead, and the owner is told.
- [ ] **Step 5: Commit** — `Add the old-town square yard for Scrap Arena (#218)`.

### Task 3: The depot tower

**Files:**
- Create: `scripts/levels/yards/depot_yard.gd`, `scenes/yards/depot.tscn`
- Test: `tests/test_yard_depot.gd`

**Interfaces:**
- Consumes: task 1.
- Produces: building `Tower`, `DistrictBuildings.water_tower()` with every centre moved by `-WATER_TOWER_BASE`: `Leg0` (+3, +3), `Leg1` (-3, +3), `Leg2` (+3, -3), `Leg3` (-3, -3), `Tank`, `Roof`.

**Depot values** (`yard_size` 60 x 60; `player_spawn` (0, 0.05, 26); `enemy_spawns` [(-12, 0.05, -24), (12, 0.05, -24)]; `wave` two siege tanks). Containers, stacks of two: along x centred on (±12, 10.25), along z centred on (±18.25, -6).

- [ ] **Step 1: Write the failing test**

```gdscript
const SCENE := "res://scenes/yards/depot.tscn"

# wreck: break Leg0 and Leg2 of "Tower"
await _check_common(SCENE, 2, wreck)

# the tower is a blow: one tank staged at (14, 0.05, 0), player at (14, 0.05, 22), the other enemy freed;
# break Leg0 and Leg2 (the east side), 8 s
_expect(tower.find_piece("Tank") == null, "two legs of one side cut, the tower falls")
_expect(middle_of_fallen.x > 6.0, "it falls towards the cut side (%s)" % middle_of_fallen)   # bodies of pieces_fell
_expect(_health(tank) < before, "it strikes the tank there (%.0f)" % (before - _health(tank)))

# cover, no enemies: a ray on Layers.WORLD from (12, 1.5, 14) to (12, 1.5, -24) hits something
_expect(hidden, "a container stack breaks the enemy's line")
_expect(_reachable(arena, Vector3(0, 0, 26), Vector3(0, 0, -20), 4.0), "the tower and stacks leave room to move")
```

- [ ] **Step 2: Run it and see it fail** — `node tests/run_tests.mjs test_yard_depot`; expected: `FAIL`.
- [ ] **Step 3: Implement `depot_yard.gd` and `depot.tscn`.**
- [ ] **Step 4: Import and run** — expected: pass. Which way the tower falls is unmeasured: if it is not towards the cut side, record where it goes, set the test and the staging to that, and put it in the record of task 4.
- [ ] **Step 5: Commit** — `Add the depot tower yard for Scrap Arena (#218)`.

### Task 4: Scripted runs and measures

**Files:**
- Create: `projects/scrap-arena/evidence/encounters-218/runs.gd`, `projects/scrap-arena/evidence/encounters-218.md`
- Modify (only if a yard is re-tuned): the yard scripts and tests of tasks 1 to 3

**Interfaces:**
- Consumes: the three scenes. Starts from `projects/scrap-arena/evidence/playtest-142/bot.gd` (actions pressed with `Input.action_press`, aim by turning the camera).
- Produces: arguments `yard=<overpass|square|depot> way=<name> seed=<n>`; one last line `RUN yard=… way=… seed=… result=<win|loss|timeout> t=<seconds> core=<player core> enemies=<left>`; limit 240 s; win is `arena.phase == Arena.Phase.CLEARED`.

**Ways** (each a list of steps: drive to a point, shoot a named piece, shoot the enemy's `core` or `cannon`; after its steps it shoots the nearest enemy's core until the run ends):

| Yard | `headon` | Others |
|---|---|---|
| overpass | drive to 20 m of the tank, shoot | `drop`: (0, 26), wait for the tank under the deck, `PillarSW`, `PillarSE`. `flank`: (-16, 28), (-16, -16), (-6, -16). `duel`: (-4, 12), cannon |
| square | stand at the alley's south mouth, shoot | `window`: (-14, 0), (-14, -12). `breach`: (14, -12), `Panel0`, (6, -12), then circle |
| depot | drive to 20 m of the nearest tank, shoot | `tower`: (0, 20), wait for a tank within 6 m of the landing place, `Leg0`, `Leg2`. `cover`: behind a stack, one tank at a time. `disarm`: cannon |

- [ ] **Step 1: Write `runs.gd`.**
- [ ] **Step 2: Run every way with seeds 1, 2, 3** — `"$GODOT" --headless --fixed-fps 60 --path . -s "$(cygpath -m ../evidence/encounters-218/runs.gd)" -- yard=overpass way=drop seed=1`; expected: one `RUN` line each, no `SCRIPT ERROR`.
- [ ] **Step 3: Judge.** A way holds when it wins at least two seeds. One that does not: read the log, correct the bot if the bot is at fault, otherwise move places in the yard, otherwise change or drop the way and tell the owner. A yard where `headon` has the lowest median time is re-tuned and measured again.
- [ ] **Step 4: Write `encounters-218.md`**: the commit measured, the commands, a table of the runs, and each "to measure" of the spec with its number (tank under the deck; what the slab destroys and how much sooner the fight ends; the player's losses while cutting; salvage under the slab; machines' sizes: vehicle 3.0 x 3.5 x 6.5, tank 4.0 x 3.0 x 7.5; time to open a shooting hole; the breach; which way the tower falls, what it destroys, whether an enemy shot finishes a leg). A measure the bot cannot take is listed as not measured, with why.
- [ ] **Step 5: Run the three tests again and commit** — `Measure the three encounter yards (#218)`.

### Task 5: Captures, checks and handoff

**Files:**
- Create: `tests/capture_yards.gd` (not part of the suite, as `capture_collapse_and_blast.gd`)
- Modify: `projects/scrap-arena/evidence/encounters-218.md`, `docs/scrap-arena/proving-city-encounters-design.md` (a "Built" note with the scene paths and what changed from the values above)

**Interfaces:**
- `capture_yards.gd -- yard=<name> out=<absolute folder>`: saves `<yard>-standing.png`, `<yard>-fallen.png` (after the wreck of its test) and, for the square, `square-breach.png`.

- [ ] **Step 1: Write `capture_yards.gd`** and run it for each yard with a window, into the scratchpad (`"$GODOT" --path . --resolution 1280x720 -s res://tests/capture_yards.gd -- yard=overpass out=<folder>`).
- [ ] **Step 2: Judge every image** with the `gameplay-visual-review` skill: the places read, nothing floats or interpenetrates, the camera is not swallowed by the alley or the deck. Show the owner the images; describe them in the record, **commit none**.
- [ ] **Step 3: Run the whole suite** — `node tests/run_tests.mjs`; expected: every file passes. A failure in a file this branch does not touch is checked on `concept/scrap-arena` before it is called old.
- [ ] **Step 4: Review the branch** with a fresh reviewer (`superpowers:requesting-code-review`) and fix what it finds.
- [ ] **Step 5: Commit, push, open the PR** to `concept/scrap-arena` (`git config branch.218-proving-city-encounters.parent`); do not merge it.
- [ ] **Step 6: Update issue #218** (tick the boxes the evidence supports), ask pip-playtester to play the three yards (message in Italian), and update `studio/staff/rex/memory.md` in the studio checkout with the owner's corrections, if any.
