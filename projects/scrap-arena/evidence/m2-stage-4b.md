# M2 stage 4b evidence: the prototype machines become test fixtures

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on.
Source revision: `5deaf1d` plus the changes of this stage; the commit that adds
this file is the build the results below describe.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a folder outside the
repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not opened the game or the M1 bench
since the move.

## What the stage changes

Task 4b of `<card>/m2-plan.md`, design goal 9 (`<card>/m2-design.md`): the
robots made only of plain cubes leave the game entirely. They stay only as
test fixtures, and the M1 arena becomes a test bench.

- **Moved with `git mv`** to `tests/fixtures/prototypes/`, keeping the layout
  of `data/`:
  - `data/robots/{player_starter,strider,target_dummy,warlord}.tres` to
    `robots/`;
  - `data/enemies/{gunner,walker,warlord}.tres` to `enemies/`; each one's
    `design` now points at the fixture design;
  - `data/modules/{armor,cannon,frame,head,heavy_core,leg,strider_leg,torso,waist}.tres`
    to `modules/`: the module types in `data/modules/` that none of
    `vehicle.tres`, `tank.tres` or `tank_leader.tres` uses (the controller's
    ruling 2).
- **What stays as game content:** `data/robots/` holds `tank.tres`,
  `tank_leader.tres` and `vehicle.tres`; `data/enemies/` holds
  `siege_tank.tres` and `tank_leader.tres`; `data/modules/` holds the core and
  the vehicle's and the tank's types, each with a model but the core. The kit
  and mount-bench types (`data/structures/`, `data/mount_bench/`) are not
  module types for this rule and stay where they were.
- **`tests/fixtures/prototypes/README.md`** says they are test fixtures, not
  game content, what each folder holds, who uses them and how a test
  registers their module types.
- **The M1 bench is kept in place and marked** (the controller's ruling 3,
  the smaller change): `scenes/arena.tscn` gains an `editor_description`
  saying it is the M1 test bench, not part of the game, and `M1Level`'s doc
  says so too. `M1Level` now holds the bench's prototype paths, moved from
  `Arena`: `PLAYER_DESIGNS`, `DESIGN_LABELS`, `DUMMY_DESIGN`, `WAVE_1` and
  `FINAL_WAVE`. Its `build` first calls `M1Level.register_prototypes()`, which
  adds `tests/fixtures/prototypes/modules/` to the catalog for that run.
- **`Arena`** no longer names a prototype: the hint reads its labels from
  `ArenaLayout.design_labels`, and the dummy its design from
  `ArenaLayout.dummy_design`, both new and set by each level (the district
  sets labels for its two designs and no dummy). Its places (`DUMMY_SPAWN`,
  `ENEMY_SPAWNS`, the view spots) stay, as M1 checks read them.
- **`ModuleCatalog`** gains `register_folder(dir)`, which loads every type in
  a folder as the data folder is loaded (the same folder again changes
  nothing), and `has_type(id)`, a lookup without `get_type`'s error. The game
  registers nothing: only the M1 bench, the mount bench and the tests do.
- **The mount bench** (the controller's ruling 1): `cannon` is
  prototype-only, so it moved, and `MountBay.register_types` now registers
  `data/mount_bench/` through `register_folder` and the cannon from
  `tests/fixtures/prototypes/modules/cannon.tres`: the same file, the same
  type at the same mass. `evidence/mount-bench.md` says so, and its open list
  now has the hinge-gravity load.
- **DevRunOptions.** The workshop scenarios put a cannon and an armour plate
  in the inventory, prototype modules, so they now need them in the catalog
  (`SCENARIO_MODULES`, checked with `ModuleCatalog.has_type`) and quit with
  code 2 elsewhere, as the scenarios that need the house, the dummy or a
  prototype enemy already did. `--design=N` is clamped to
  `M1Level.PLAYER_DESIGNS.size()`, as it was to `Arena.PLAYER_DESIGNS.size()`.
  It names no file under `tests/`.
- **`PlayerRobot.DESIGN_PATH`**, the design of a player robot given none, is
  now the vehicle, the game's first design, where it was the starter.
- **`Building` no longer preloads the house's piece types** (a fix found by
  this stage, below): `PILLAR`, `FLOOR` and `WALL` are now `PILLAR_PATH`,
  `FLOOR_PATH` and `WALL_PATH`, loaded by `build_house` when it is given no
  types, which is the only way it is called (by `M1Level`). The house is
  built of the same types.

### A load-order cycle, there since M2 stage 4

With the M1 bench's constants now in `M1Level` and the tests calling
`M1Level.register_prototypes()` first, `test_stage2`, `test_stage2b` and
`test_stage2d` failed or printed errors before any check:

```text
ERROR: res://data/structures/floor.tres:6 - Parse Error: [ext_resource] referenced non-existent resource at: res://scripts/structures/piece_type.gd.
ERROR: Failed loading resource: res://data/structures/floor.tres.
SCRIPT ERROR: Parse Error: Could not preload resource file "res://data/structures/floor.tres".
   at: GDScript::reload (res://scripts/structures/building.gd:18)
ERROR: Failed to load script "res://scripts/structures/piece_type.gd" with error "Compilation failed".
SCRIPT ERROR: Invalid call. Nonexistent function 'new' in base 'GDScript'.
   at: M1Level.build (res://scripts/levels/m1_level.gd:111)
```

The cause is a cycle in the M2 stage 4 kit: `PieceType`'s script reaches
`FallingPiece` (`hull_of`), which reaches `BuildingPiece`, which reaches
`Building`, whose constants preloaded `pillar.tres`, `floor.tres` and
`wall.tres`, three resources of `PieceType`'s script. When the first script to
load reaches `PieceType` before `Building` (through `M1Level`, `Arena`,
`DistrictLevel`), those preloads run while `PieceType` is still loading, and
fail. A script that names only `DistrictLevel` or only `M1Level` showed it at
`5deaf1d`, before any change of this stage (a copy of that revision, imported
in `<scratch>`):

```text
== DistrictLevel at 5deaf1d
ERROR: res://data/structures/pillar.tres:6 - Parse Error: [ext_resource] referenced non-existent resource at: res://scripts/structures/piece_type.gd.
== M1Level at 5deaf1d
ERROR: res://data/structures/floor.tres:6 - Parse Error: [ext_resource] referenced non-existent resource at: res://scripts/structures/piece_type.gd.
```

It did not show before: the tests, scenes and tools all loaded `Arena` or
`Building` before `PieceType`. Loading the three types when the house is
built removes the only hard step of the cycle; afterwards the same scripts
load cleanly, whichever comes first (`M1Level`, `DistrictLevel`, `PieceType`,
`Building`).

### Choices and additions beyond the brief

- **`Arena` still knows the bench by name.** `level = "m1"` stays the
  default and builds `M1Level`, and `Arena.run_waves` is the bench's waves
  until a level is built (`_level_waves = [M1Level.WAVE_1,
  M1Level.FINAL_WAVE]`). `test_stage6` reads `Arena.run_waves` before it
  builds an arena, so the default stays what it was. The district sets
  `level = "district"` and replaces the waves in `_ready` before any wave
  starts; `M1Level`'s constants are strings, so nothing of the fixtures is
  loaded. The new test checks this at run time rather than in the text.
- **The "no path in" check also looks for uids.** Besides `res://tests/`, it
  looks in every text file under `scenes/`, `data/` and `scripts/` for the uid
  of every file under `tests/` (a script's `.uid`, a resource's or scene's
  first line). The files allowed to name `tests/` are the M1 bench
  (`scenes/arena.tscn`, `scripts/levels/m1_level.gd`), the mount bench
  (`scenes/mount_bench.tscn`, `scripts/mount_bench/`, `data/mount_bench/`,
  ruling 1) and DevRunOptions (`scripts/dev_run_options.gd`), as the brief
  names. Of those, only `m1_level.gd` and `mount_bay.gd` do.
- **The run of the main scene checks more than robots' designs.** Every robot
  that enters the tree (by `SceneTree.node_added`) must have a design from
  `data/robots/` or one made in play (the workshop's), only module types from
  `data/modules/`, and, for an enemy, a type from `data/enemies/`; every piece
  of salvage must hold only module types from `data/modules/`; so must the
  workshop's entries; no dummy may appear; after the run no fixture file is
  in the resource cache and the catalog holds no type from outside
  `data/modules/`. Keys 1 to 4 are pressed in the main scene first.
- **The fixtures' contents are checked too:** the four designs, the three
  enemy types, built on fixture designs, and exactly the module types the
  fixture designs use that the game's do not.
- **`test_mount_bench` checks both folders** for its "today's rules" check,
  so it covers the same types as before the move (the waist, a joint, among
  them).

## The M1 tests: ruling 4, and three extensions past it

**The letter of ruling 4.** The owner's decision for Task 4b, in the plan's
Global Constraints and given to this task as the controller's ruling 4: an M1
test may change only its paths to the prototype machines, now test fixtures,
and where it reads a constant from. Its intent, in the plan's words: "What
they check stays the same."

**Within the letter**, the M1 tests changed in two ways:

- **Paths.** Each constant that named a moved file now names its fixture
  path, and `test_stage4` loads the gunner type from the fixtures.
- **Where a constant is read from.** `Arena.WAVE_1`, `Arena.FINAL_WAVE` and
  `Arena.PLAYER_DESIGNS` are now `M1Level.WAVE_1`, `M1Level.FINAL_WAVE` and
  `M1Level.PLAYER_DESIGNS`.

**Beyond the letter**, three kinds of change, each forced by the move. None
changes what a check checks, its expected values or its message:

1. **The registration call.** `M1Level.register_prototypes()`, with a
   two-line comment, at the top of `_run` in the M1 tests that build a
   prototype robot or module outside the M1 bench: `test_stage2.gd:25`,
   `test_stage2b.gd:29`, `test_stage2c.gd:46`, `test_stage2d.gd:27`,
   `test_stage5.gd:25` and `test_stage6.gd:24`. `test_stage1`, `test_stage3`
   and `test_stage4` build prototypes only on the bench, which registers
   them itself, so they have no call.
   - *Reason:* the prototypes' module types are no longer in the game's
     catalog, which loads only `data/modules/`, and a design finds its module
     types there by id.
   - *Without it,* a run of `test_stage6` with the call taken out (put back
     straight after) failed four checks with 29 `ERROR: Unknown module type`
     lines (`armor`, `cannon`, `frame`, `head`, `heavy_core`, `leg`,
     `strider_leg`, `torso`, `waist`):

     ```text
     FAIL  the Warlord builds all 15 modules around a heavy core
     FAIL  it is larger than every enemy of wave 1, with more modules and a core more than twice as strong: 0 m3, 0 modules, core 0 (Gunner 1 m3, 1 modules, core 80, Walker 1 m3, 1 modules, core 80, Siege tank 90 m3, 9 modules, core 80)
     FAIL  it carries three weapons: []
     FAIL  the fight's HUD is hidden behind it
     stage 6: FAIL (4 failed)
     ```

2. **The explicit design in `test_stage2b`.** `test_stage2b.gd:208` sets
   `player.design = load(PLAYER_DESIGN)`, the test's own starter path
   (`test_stage2b.gd:9`), before the status check adds its `PlayerRobot`.
   - *Reason:* that robot had no design and took the starter from
     `PlayerRobot.DESIGN_PATH`. The default can no longer name a fixture,
     and is now the vehicle.
   - The check still expects the starter's seven modules.

3. **The `String` sort in `test_stage6`.** `test_stage6.gd:136-137` sorts the
   final wave's type ids as `String`, with `test_stage2`'s comment ("Sorted
   as String: StringName ordering is not alphabetical."), where it called
   `types.sort()`.
   - *Reason:* Godot 4.8 orders `StringName`s by pointer, so the order
     depends on what was loaded before. A probe that makes "gunner" before
     "warlord" sorts `[&"warlord", &"gunner"]`. The check passed only while
     the two names happened to sort that way. Loading the fixtures' module
     types first changed the order, and the check failed with the right
     enemies:

     ```text
     FAIL  Enter starts the final wave: the Warlord and a gunner, after the player ([&"warlord", &"gunner"])
     ```

   - The expected list `[&"gunner", &"warlord"]` and the message are
     unchanged. At `5deaf1d` the suite passed, in the copy described above.

**Ratified, not the owner's decision.** The controller ratified all three in
fix round 1 of this task, under the owner's intent ("what they check stays
the same"):

- the module types are no longer in the game's catalog;
- the design is no longer a default;
- the `StringName` sort order depends on pointers and load order.

The owner will be told of the three at Task 7.

The M1 tests, by kind of change ("within" is ruling 4's letter, "beyond" the
ratified extensions):

| Test | Paths (within) | Constants now read from `M1Level` (within) | Beyond |
|---|---|---|---|
| `test_stage1` | none | none | none (unchanged) |
| `test_stage2` | `DUMMY_DESIGN`, `PLAYER_DESIGN` | none | registration (:25) |
| `test_stage2b` | `DUMMY_DESIGN`, `PLAYER_DESIGN` | none | registration (:29), explicit design (:208) |
| `test_stage2c` | `STARTER_DESIGN`, `STRIDER_DESIGN`, `DUMMY_DESIGN` | `PLAYER_DESIGNS` | registration (:46) |
| `test_stage2d` | `STARTER_DESIGN`, `STRIDER_DESIGN`, `DUMMY_DESIGN` | none | registration (:27) |
| `test_stage3` | `STARTER_DESIGN` | none | none |
| `test_stage4` | `STARTER_DESIGN`, `DUMMY_DESIGN`, the gunner type | none | none |
| `test_stage5` | `STARTER_DESIGN`, `STRIDER_DESIGN` | `WAVE_1` | registration (:25) |
| `test_stage6` | `STARTER_DESIGN`, `WARLORD_DESIGN`, `WARLORD_TYPE` | `WAVE_1`, `FINAL_WAVE` | registration (:24), `String` sort (:136-137) |
| `check_physics_engine` | none | none | none (unchanged) |

Ruling 4 governs the M1 tests. The M2 tests, this milestone's own, changed in
the same ways:

| Test | Paths | Constants now read from `M1Level` | Registers the fixtures |
|---|---|---|---|
| `test_m2_stage1` | `STARTER_DESIGN` | none | yes |
| `test_m2_stage2` | `STARTER_DESIGN` | `PLAYER_DESIGNS` | yes |
| `test_m2_stage3` | `STARTER_DESIGN` | none | yes |
| `test_m2_stage3b` | `STARTER_DESIGN` | none | yes |
| `test_m2_stage3c` | `STARTER_DESIGN`, `STRIDER_DESIGN`, `WARLORD_TYPE` | `WAVE_1`, `FINAL_WAVE`, `PLAYER_DESIGNS` | yes |
| `test_m2_stage4` | `STARTER_DESIGN` | none | yes |
| `test_mount_bench` | its "today's rules" check reads the fixtures' `modules/` too | none | no: `MountBay.register_types` adds the cannon |

The M2 tests that staged the starter in the district keep it as an explicit
fixture, as Task 3c allowed. No test's checks changed: every M1 suite prints
the same checks, each `PASS`, with the same counts as in
`evidence/m2-stage-4.md`.

## Agent checks

**RED.** `tests/test_m2_stage4b.gd` written first, before any file moved, and
run on `5deaf1d` (exit code 1):

```text
> godot --headless --path . -s res://tests/test_m2_stage4b.gd
FAIL  data/robots holds only the vehicle, the tank and the leader tank (["player_starter.tres", "strider.tres", "tank.tres", "tank_leader.tres", "target_dummy.tres", "vehicle.tres", "warlord.tres"])
FAIL  data/enemies holds only the siege tank and the leader tank (["gunner.tres", "siege_tank.tres", "tank_leader.tres", "walker.tres", "warlord.tres"])
FAIL  every module type of data/modules is used by the vehicle, the tank or the leader, the core among them (23 types; unused: ["armor", "cannon", "frame", "head", "heavy_core", "leg", "strider_leg", "torso", "waist"])
FAIL  every one but the core has a model (without: ["armor", "cannon", "frame", "head", "heavy_core", "leg", "strider_leg", "torso", "waist"])
FAIL  tests/fixtures/prototypes holds the starter, the strider, the dummy and the Warlord, and the gunner, walker and Warlord enemy types ([]; [])
FAIL  and the module types only they use ()
FAIL  its README says they are test fixtures, not game content
FAIL  the M1 bench starts the starter by default, all its modules built (res://data/robots/player_starter.tres)
FAIL  its four keys choose the starter and the strider from the fixtures, the tank and the vehicle, as its hint says (WASD move | Mouse aim | Left click fire | 1 starter, 2 robot, 3 tank, 4 vehicle | R restart | Esc release mouse)
FAIL  its waves bring fixture enemies, as a run's ([["res://data/enemies/gunner.tres", "res://data/enemies/walker.tres", "res://data/enemies/siege_tank.tres"], ["res://data/enemies/warlord.tres", "res://data/enemies/gunner.tres"]])
FAIL  its dummy stands, the fixture dummy (res://data/robots/target_dummy.tres)
m2 stage 4b: FAIL (11 failed)
```

The other eight checks passed (the run of the main scene, "no path in", the
fixture enemies' designs, which there were none of, and the bench's keys).
The output also had five `ERROR: Couldn't open directory at path
"res://tests/fixtures/prototypes..."` lines, from the missing folder. The
test was first run the same way in the working tree before the move, with
the same 11 failures; that first version waited only five frames after a
key, too short for the district to reload, so it recorded every key as the
vehicle. It now waits for the scene to change, up to a second. The block
above is the final test on a copy of `5deaf1d` (extracted with `git
archive` into `<scratch>` and imported).

**GREEN.** Exit code 0 on the final tree, no error or warning:

```text
> godot --headless --path . -s res://tests/test_m2_stage4b.gd
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
PASS  the main scene is the game's: res://scenes/district.tscn
PASS  its keys choose only designs in data/robots, its waves only enemy types in data/enemies, and it has no dummy (keys: 1 vehicle.tres, 2 tank.tres, 3 tank.tres, 4 tank.tres; outside: [])
PASS  a whole run of the main scene: wave 1 cleared, its salvage taken to the workshop (engine_deck, glacis, heavy_cannon, hull, track, turret, turret_ring), the final wave's leader destroyed
PASS  through it no robot, enemy type, piece of salvage or workshop entry comes from outside the game's data: 20 robots, 10 pieces of salvage (outside: none)
PASS  and the game loaded no fixture and added no module type to the catalog (loaded: []; added: [])
PASS  data/robots holds only the vehicle, the tank and the leader tank (["tank.tres", "tank_leader.tres", "vehicle.tres"])
PASS  data/enemies holds only the siege tank and the leader tank (["siege_tank.tres", "tank_leader.tres"])
PASS  every module type of data/modules is used by the vehicle, the tank or the leader, the core among them (14 types; unused: none)
PASS  every one but the core has a model (without: none)
PASS  tests/fixtures/prototypes holds the starter, the strider, the dummy and the Warlord, and the gunner, walker and Warlord enemy types (["player_starter.tres", "strider.tres", "target_dummy.tres", "warlord.tres"]; ["gunner.tres", "walker.tres", "warlord.tres"])
PASS  and the module types only they use (armor, cannon, frame, head, heavy_core, leg, strider_leg, torso, waist)
PASS  each of those enemy types is built on a fixture design (other: none)
PASS  its README says they are test fixtures, not game content
PASS  no file under scenes/, data/ or scripts/ names a file under tests/ but the M1 bench, the mount bench and DevRunOptions: 209 files read, 19 test uids looked for (naming: none; allowed and naming: scripts/levels/m1_level.gd, scripts/mount_bench/mount_bay.gd)
PASS  the M1 bench starts the starter by default, all its modules built (res://tests/fixtures/prototypes/robots/player_starter.tres)
PASS  its four keys choose the starter and the strider from the fixtures, the tank and the vehicle, as its hint says (WASD move | Mouse aim | Left click fire | 1 starter, 2 robot, 3 tank, 4 vehicle | R restart | Esc release mouse)
PASS  its waves bring fixture enemies, as a run's ([["res://tests/fixtures/prototypes/enemies/gunner.tres", "res://tests/fixtures/prototypes/enemies/walker.tres", "res://data/enemies/siege_tank.tres"], ["res://tests/fixtures/prototypes/enemies/warlord.tres", "res://tests/fixtures/prototypes/enemies/gunner.tres"]])
PASS  its dummy stands, the fixture dummy (res://tests/fixtures/prototypes/robots/target_dummy.tres)
PASS  keys 1 to 4 each start their design on the bench, the dummy too (wrong: none)
m2 stage 4b: PASS
```

What the checks do, where it is not in their names:

- **The run of the main scene** comes first, before the test loads any
  fixture. It loads `application/run/main_scene` with no design set, presses
  keys 1 to 4 and then 1, as a player does (keys 3 and 4 do nothing in the
  district, so they keep the tank), then plays a whole run with the enemies
  on: it waits for wave 1, stops the enemies' attacks so the player lives,
  destroys their cores, collects every piece of salvage, opens the workshop,
  closes it, and destroys the final wave and its leader, until the run is won.
  Every robot and piece of salvage that enters the tree is looked at as it
  comes (see "Choices and additions" above).
- **No path in** reads every text file under `scenes/`, `data/` and
  `scripts/` (scripts, scenes, resources, shaders, `.import`, `.uid`, `.cfg`
  and `.md` files; models and images are not read).

**The checks can fail.** Before the move, all the game-data, fixture and
bench checks failed (RED above). The run of the main scene and "no path in"
passed before the move, as they should: until this stage nothing under
`tests/` existed for the game to name, and the district already brought no
prototype (Task 3c).

**Every other suite, exit code 0 each, no `SCRIPT ERROR`, error or warning in
any output but the one named, run on the final tree** (the import first:
`godot --headless --path . --editor --quit`, exit 0, no error or warning):

- `tests/test_m2_stage1.gd` (22 checks, `m2 stage 1: PASS`)
- `tests/test_m2_stage2.gd` (24, `m2 stage 2: PASS`)
- `tests/test_m2_stage3.gd` (19, `m2 stage 3: PASS`)
- `tests/test_m2_stage3b.gd` (20, `m2 stage 3b: PASS`)
- `tests/test_m2_stage3c.gd` (31, `m2 stage 3c: PASS`)
- `tests/test_m2_stage4.gd` (24, `m2 stage 4: PASS`)
- `tests/test_mount_bench.gd` (16, `mount bench: PASS`), the same check lines
  as in `evidence/mount-bench.md`
- `tests/test_stage1.gd` (10), `test_stage2.gd` (26), `test_stage2b.gd` (16),
  `test_stage2c.gd` (26), `test_stage2d.gd` (13), `test_stage3.gd` (19),
  `test_stage4.gd` (31), `test_stage5.gd` (47), `test_stage6.gd` (29), each
  ending `stage N: PASS`: the same counts as in `evidence/m2-stage-4.md`
- `tests/check_physics_engine.gd`, exit 0, printing only the Jolt pin joint
  warning it exists to provoke (`Pin joint bias is not supported when using
  Jolt Physics`).

`test_m2_stage4` printed the same checks as in `evidence/m2-stage-4.md`; two
of its numbers vary from run to run, at `5deaf1d` as on this build. Five runs
on the `5deaf1d` copy: the workshop at rest 7.8, 7.2, 5.0, 6.7 and 6.2 s after
the break, and 37, 37, 37, 42 and 37 settled fragments on `WORLD`. Three runs
on this build: 6.7, 6.2 and 7.5 s, and 42, 37 and 42 fragments. The check
passes either way.

### The dev modes

Run from `projects/scrap-arena/game/`, each after `--`; the message is the
first line printed. In the district, headless:

| Mode | Exit | Message |
|---|---|---|
| `--capture=<scratch>/x.png --scenario=workshop` (and `workshop-refused`) | 2 | `--scenario=workshop needs the prototype modules [&"cannon", &"armor"], which only the M1 bench has; run it in res://scenes/arena.tscn` |
| `--scenario=enemy-gunner`, `enemy-gunner-one-cannon`, `enemy-walker`, `enemy-warlord`, `threat-behind`, `salvage`, `victory` | 2 | `needs the gunner` (or the walker, the warlord), `which the arena's waves do not bring; run it in res://scenes/arena.tscn`, as before |
| `--scenario=dummy`, `pillar`, `joint`, `house`, `collapse` | 2 | `needs the M1 arena's house and pillar; run it in res://scenes/arena.tscn`, as before |
| `--autoplay=<scratch>/a` (modules) and `--autoplay-session=vehicles` | 2 | `needs the M1 arena's dummy; run it in res://scenes/arena.tscn`, as before |
| `--bench-collapse` (the workshop's, since M2 stage 4) | 0 | `bench: workshop collapse, ...` |
| `--quit-after 1800` (no `--`) | 0 | nothing |

Rendered at 1600 x 900, exit code 0 and no error or warning each:

- in the district: `--scenario=enemy-tank`, `enemy-leader`, `wave`, `defeat`,
  `overview`, and a capture with `--design=2`;
- on the M1 bench (`res://scenes/arena.tscn` before `--`): `--scenario=`
  `workshop`, `workshop-refused`, `enemy-gunner`, `enemy-gunner-one-cannon`,
  `enemy-walker`, `enemy-warlord`, `threat-behind`, `salvage`, `victory`,
  `defeat`, `wave`, `dummy`, `pillar`, `joint`, `house`, `collapse`,
  `overview`, `aerial`, and a capture with `--design=3`.

### The autoplay sessions on the M1 bench (fix round 1)

Added in the task's first fix round, since the review found they had not run;
`autoplay_waves.gd:167` picks `&"cannon"`, now a fixture type, first. Each
command is rendered at 1600 x 900, with `<scratch>/<folder>` made before the
run (the sessions save captures there and do not make the folder):

```text
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --autoplay=<scratch>/modules
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --autoplay=<scratch>/vehicles --autoplay-session=vehicles --design=3
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --autoplay=<scratch>/waves --autoplay-session=waves
```

Each run exits with code 0, prints no error or warning, and saves its
captures (9, 9 and 10). The key lines of the log, as printed:

```text
modules (second run on this build):
[  1.97 s] approach done at 10.9 m from the dummy
[  2.64 s] shooting armor at (0, 4, 0) until working: done after 0.3 s and 4 player shots, 31 of 32 cubes left
[  5.54 s] shooting frame at (-2, 2, 0) until destroyed: done after 2.5 s and 24 player shots, 0 of 24 cubes left
[  7.19 s] shooting cannon at (0, 2, -2) until destroyed: done after 1.0 s and 10 player shots, 0 of 16 cubes left
[ 16.56 s] 5 s circling to its side: 10 dummy shots, player at -165 degrees from its front
[ 19.61 s] dummy destroyed
[ 22.84 s] new dummy: true | dummy 10 modules, 4 weapons
[ 23.74 s] after standing in its fire: 0 of 7 modules left | Core destroyed - press R to restart
[  0.45 s] after restart: player complete, dummy present | Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 7 intact, 0 working, 0 damaged | dummy 10 modules, 4 weapons
[  0.63 s] autoplay finished
vehicles:
[  2.91 s] 1.5 s of W with the camera turned away: moved 8.5 m, 100% of it along the hull, at 7.0 m/s
[  7.59 s] dummy destroyed
[ 11.03 s] 8 s of fire at the dummy: 5 heavy shells | dummy 10 modules, 4 weapons
[  2.50 s] 2 s walking right, aiming at the dummy: legs -93 degrees from the view, torso +88 from the legs
[  0.46 s] after pressing 1: Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 7 intact, 0 working, 0 damaged
[  0.60 s] autoplay finished
waves:
[ 58.97 s] wave 1 cleared after 58 s: Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 6 intact, 1 working, 0 damaged | enemies: none
[ 59.14 s] salvage on the floor: 7 pieces | 2 cannon, 2 frame, 1 head, 2 strider_leg, 1 torso, 1 waist | scrap 0
[ 85.97 s] workshop: 7 modules on the robot | 1 armor, 2 cannon, 1 engine_deck, 3 frame, 1 glacis, 1 head, 1 heavy_cannon, 1 hull, 2 leg, 2 strider_leg, 1 torso, 2 track, 1 turret, 1 turret_ring, 1 waist | scrap 5
[ 86.87 s] left click: Mounted Cannon L1
[ 87.67 s] the cannon collected in wave 1 fired in wave 2
[102.25 s] wave 2 won after 15 s: Starter | Core 80/80 | Weapons 3 | Mobility 100% | Modules: 5 intact, 2 working, 1 damaged | enemies: Gunner 5 modules at 18 m
[102.26 s] autoplay finished
```

- **The cannon at `autoplay_waves.gd:167`** is found on the bench: the
  bench registered the fixture types, the gunners' salvage brought cannons,
  and the session mounted one that fired in wave 2. The capture
  `08-workshop-mounted.png` shows the starter with a third cannon and an
  inventory of the fixture and siege tank types. Nothing in the session
  needed a change.
- **The modules session against `5deaf1d`.** It ran twice on a copy of
  `5deaf1d` and twice on this build, in turn:

  | Run | Dummy destroyed | Shots at its core | New dummy | Starter destroyed |
  |---|---|---|---|---|
  | `5deaf1d`, 1 | 20.54 s | 38 | true | 28.96 s, standing in its fire |
  | `5deaf1d`, 2 | 22.34 s | 54 | true | 30.77 s, standing in its fire |
  | this build, 1 | 20.70 s | 38 | true | 29.10 s, standing in its fire |
  | this build, 2 | 19.61 s | 28 | true | 23.73 s, standing in its fire |

  The steps before match to the shot (4, 24 and 10 player shots), and the
  vehicles session matches its stage 3 lines (8.5 m at 7.0 m/s, 5 heavy
  shells).
- **A first attempt** of the three sessions ran without the capture folders:
  every capture failed (`ERROR: Can't save PNG at path ...`, `capture ...:
  error 7`), and the modules session went another way from 19 s, the
  starter's core destroyed before the dummy's (`shooting core at (0, 2, 0)
  until destroyed: NOT REACHED after 15.0 s and 28 player shots`, `new
  dummy: false`). The vehicles and waves sessions finished; the waves
  session cleared wave 1 after 23 s and again mounted a collected cannon
  that fired in wave 2. With the folders made, both modules runs on this
  build went as at `5deaf1d`. A capture
  that fails returns at once, which shifts the session's timing; the
  sessions also read the real mouse (`evidence/stage-7.md`).
- **The waves session in the district** (`--autoplay-session=waves`, no
  scene named) ran in that first attempt: exit 0, the vehicle lost wave 1
  after 19 s to three siege tanks (`wave 1 lost after 19 s`), before any
  workshop; no error but the failed captures.

Seen in three of those captures (in `<scratch>`, not kept):

- **The bench's workshop:** the starter with a green ghost on its top face,
  the panel saying the final wave comes next, led by the Warlord, and an
  inventory of `1 x Armor plate L1` and `1 x Cannon L1`: the fixture types,
  on the bench.
- **The bench's Warlord:** the hint `1 starter, 2 robot, 3 tank, 4 vehicle`,
  the status line with `Dummy weapons 4` and `Final wave: enemies 1/2`, the
  Warlord's cyan label `WARLORD | Core 800/800 | Weapons 3` and its three
  cyan telegraph lines to the starter, as in stage 6.
- **The district with `--design=2`:** the tank from behind in the yard, the
  hint `1 vehicle, 2 tank`, the status line `Tank | Core 80/80 | Weapons 1 |
  Mobility 100% | Modules: 9 intact, 0 working, 0 damaged` with no dummy part.

## Benches

The M1 benches, run on the M1 bench as in M1 (`evidence/stage-7.md`), now by
naming its scene: rendered at 1600 x 900, vsync off, three times each, in turn,
on the final game code (only the evidence changed after them). Each run exits
with code 0 and prints no error or warning.

**A full collapse of the M1 house**, the measure M1 names:

```text
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --bench-collapse
```

| Run | Frames | Mean | p50 | p95 | Max | All at rest after |
|---|---|---|---|---|---|---|
| 1 | 4676 | 1.020 ms | 0.886 ms | 1.863 ms | 9.883 ms | 4.77 s |
| 2 | 3558 | 1.343 ms | 1.225 ms | 2.368 ms | 8.236 ms | 4.77 s |
| 3 | 4612 | 1.583 ms | 1.480 ms | 2.911 ms | 6.477 ms | 7.28 s |

The house comes down as in M1: at most 16 pieces falling at once, none
standing at the end, all at rest after 4.77, 4.77 and 7.28 s, the same three
times as in stage 7. The slowest frame of runs 1 and 2 came 0.48 and 0.47 s
after the break, when the floors strike the dummy, as in stage 7.

**The projectile bench**, 500 projectiles and 12,000 frames after 120 frames
of warm-up:

```text
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --bench=500 --bench-frames=12000
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --bench=500 --bench-frames=12000 --enemies
```

| Run | Without enemies | With the enemies |
|---|---|---|
| 1 | 1.125 ms (p95 2.293, max 4.371) | 1.873 ms (p95 3.563, max 6.874) |
| 2 | 1.003 ms (p95 1.865, max 4.154) | 1.998 ms (p95 3.411, max 7.266) |
| 3 | 1.118 ms (p95 2.026, max 4.184) | 2.485 ms (p95 4.218, max 8.823) |

With the enemies, all three of wave 1 were alive at the end of each run, after
14 to 19 attacks and 63 to 88 shots over 22.5 to 29.8 s measured. The target,
p95 under 16.7 ms, is met in every run. The frame times are lower than stage
7's, which ran with Docker loading the machine, so they are not a comparison
between builds; this stage changes where the bench reads its machines from,
not what it runs.

## Open after this stage

- **Not seen by the owner.** The game and the M1 bench should play as before;
  nobody but the agent has opened them since the move.
- **`StringName` sorting.** `test_mount_bench` compares two sorted
  `StringName` lists with a literal (`pieces == [&"bench_arm", &"cannon"]`
  and the held modules); they pass, but by the same luck as `test_stage6`'s
  did, and may flip when the load order changes. `Inventory.entries` sorts
  its keys too, so the workshop's list order may differ from one build to
  the next. Neither was changed here.
- **`Arena` still names the M1 bench** (`level = "m1"` by default, and the
  bench's waves until a level is built). Nothing the game opens reaches it,
  and the run of the main scene checks that; moving the default to the
  district would change what `test_stage6` reads before it builds an arena.
- **The prototypes' module types are found by id** through the one catalog,
  so a fixture type and a game type cannot share an id; `register_folder`
  reports a clash as an error, and none exists today.
