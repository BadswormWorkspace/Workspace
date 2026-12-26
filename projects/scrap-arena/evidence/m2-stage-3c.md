# M2 stage 3c evidence: only detailed machines in the district

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on.
Source revision: `c7fa763` plus the changes of this stage; the commit that adds
this file is the build the results below describe.

Commands run from `projects/scrap-arena/game/` (the captures from the same
folder, with an absolute path), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a folder outside the
repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not played the district with the new keys,
the enemies or the leader yet.

## What the stage adds

Design goal 9 (`<card>/m2-design.md`): the robots built only of plain cubes
leave the district, which is the real game. The M1 arena keeps all of them.

- **In the district:**
  - key 1 starts a run with the vehicle, the default, and key 2 with the tank;
    keys 3 and 4 do nothing there;
  - wave 1 is three siege tanks, and the final wave is the leader and one siege
    tank;
  - there is no dummy, and the HUD hint reads `1 vehicle, 2 tank`.
- **`data/robots/tank_leader.tres`:** `tank.tres`'s nine modules, each with
  `"level": 3`, named "Tank leader".
- **`data/enemies/tank_leader.tres`:** `siege_tank.tres` with only `id`
  (`tank_leader`), `display_name` ("Leader tank"), `design` (the file above),
  `tint` (the Warlord's `Color(0.95, 0.38, 0.3, 1)`), `leader = true` and
  `shots_per_weapon = 2` changed. A check compares every other exported field
  with the siege tank's.
- **`ArenaLayout`** gains `player_designs: Array[String]` (the first is the
  default), `waves: Array` (each an `Array[String]` of enemy-type paths; the
  last is the final wave) and `has_dummy`. `M1Level` sets
  `Arena.PLAYER_DESIGNS`, `[Arena.WAVE_1, Arena.FINAL_WAVE]` and `true`;
  `DistrictLevel` sets the vehicle and the tank, its own `WAVE_1` and
  `FINAL_WAVE`, and `false`. `Arena.PLAYER_DESIGNS`, `WAVE_1` and `FINAL_WAVE`
  stay what they were: they are the M1 level's.
- **`Arena`:**
  - `player_design_path` starts empty. A path set by a check or by `--design`
    is used as it is; with none the level's first design is.
  - `choose_design(index)` does nothing for a key the level has no design for.
  - `run_waves` is the level's waves, set by each arena as it builds its level,
    unless a check assigns others; assigning an empty array goes back to the
    level's. It is a static property with a getter and setter, because
    `test_stage6` reads `Arena.run_waves == [WAVE_1, FINAL_WAVE]` before any
    arena exists and `test_stage5` assigns `[WAVE_1]`; neither may change.
  - The dummy spawns only when the layout has one, and the status line has no
    dummy part without one.
  - The hint is built from the layout's designs with one short label each
    (`Arena.DESIGN_LABELS`), so M1's text is the same as before.
- **Dev run scenarios** (`scripts/dev_run_options.gd`):
  - `enemy-leader` stages the final wave's leader, whichever it is, as
    `enemy-warlord` stages the Warlord (in the M1 arena they are the same);
  - `wave` puts the wave's enemies in a row in front of the robot;
  - the scenarios that silence the dummy do nothing when there is none;
  - what the district lacks makes a mode quit with code 2, like the house does:
    the pillar, dummy, joint, house and collapse scenarios, `--bench-collapse`,
    the modules and vehicles autoplay sessions, and the scenarios that stage a
    gunner, a walker or the Warlord;
  - `--design=N` picks what key N picks in the arena that runs.

### Choices and one addition beyond the brief

- **The core is the one module without a model.** The brief's check says every
  module of every robot in the district has `type.model != null`. The vehicle
  and the tank both have a `core` (`data/modules/core.tres`, 8 cubes), which has
  no model and never has had: `test_m2_stage3` already calls it "the generic one
  every design shares". Taken literally the check fails for both machines the
  brief puts in the district. The check as written here says every module has a
  model except the core, and prints which module types lack one (`{ &"core":
  18 }`), so a second one would fail it.
- **`DesignRules.entry_of` fixed, outside the files the brief lists.** The
  "through a run" check goes through the workshop, and for the tank the engine
  printed `module 'turret' ... has no joint at (-2, 3, -2) to mount on` (and the
  same for the heavy cannon), in the workshop's preview and again when the robot
  took the field. Cause: `entry_of` saved a mounted module's joint by the
  joint's origin cell, and the tank's turret ring has no cube at its origin
  (its corners are rounded), so the mount was not found and the turret and the
  heavy cannon came out unmounted. It predates this stage (the M1 checks that use the workshop,
  `test_stage5` and `test_stage6`, play the starter) but key 2 now puts the tank in the district, where
  a run goes through the workshop. The fix saves a cell the joint fills
  (`footprint[0]`); a mount is found by the cell everywhere (`find_module_at`,
  `modules_of`), so nothing else reads it as an origin. One of the new checks
  covers it, and it fails without the fix (see "The checks can fail"). It is one
  hunk, easy to revert if the owner would rather have it separately.
- **The leader fires its two shots in the same tick.** `siege_tank.tres` has
  `shot_spacing = 0.0`, and the brief changes only `shots_per_weapon`, so the
  leader's burst of two leaves together and flies as one double shell. The
  Warlord has 0.3 s between its rounds. See Open.
- **The leader keeps the siege tank's colour** (`color = Color(1, 0.55, 0.1)`) for its
  telegraph, shots and HUD label, as the Warlord's cyan is not among the fields
  the brief changes.
- **The district keeps `DUMMY_SPAWN`.** `layout.dummy_spawn` is still set there
  and is unused; `test_m2_stage1` checks the room at every spawn it names.

## M2 test changes

No M1 test changed (`git diff` over `tests/test_stage*.gd` and
`check_physics_engine.gd` is empty). The M2 tests keep the starter as the
explicit fixture of their district arenas (`Arena.player_design_path =
STARTER_DESIGN` is used as it is). What changed, and why:

- **`test_m2_stage1.gd`:**
  - `_arena` and `_take_robots_off_their_layers` skip the dummy when there is
    none (the district's);
  - the wave-size checks read `layout.waves[0].size()`, the district's wave 1,
    in place of `Arena.WAVE_1`, which is M1's;
  - the design-key check reads the design key 2 should choose from
    `layout.player_designs[1]` (the tank in the district, the strider in M1)
    instead of `Arena.PLAYER_DESIGNS[1]`, and reads it before the key is pressed,
    because pressing it frees the arena. My first version read it after and
    ended the check with a `SCRIPT ERROR` while the suite still printed `PASS`
    and exited 0; every output below was searched for `SCRIPT ERROR`, `ERROR:`
    and `WARNING:` for that reason.
- **`test_m2_stage2.gd`:** `_district_with` skips the dummy; `_check_through_a_run`
  presses the district's key 1 (`choose_design(0)`), where it pressed key 4
  (`choose_design(3)`) and key 4 now does nothing there. Its starting arena is
  the starter fixture, so the press still changes the design. The check of the
  key binding (`keys[3] == KEY_4`, `Arena.PLAYER_DESIGNS[3]` is the vehicle) is
  unchanged: it is M1's.
- **`test_m2_stage3.gd` and `test_m2_stage3b.gd`:** `_arena` and `_district_with`
  skip the dummy. The M1 siege tank check of `test_m2_stage3b` is untouched.

## Agent checks

**RED.** `tests/test_m2_stage3c.gd` written first, before any of the code or
data (the first lines of the output, abridged: the `at:` and backtrace lines of
the first four errors are left out):

```text
> godot --headless --path . -s res://tests/test_m2_stage3c.gd
ERROR: Cannot open file 'res://data/robots/tank_leader.tres'.
ERROR: Failed loading resource: res://data/robots/tank_leader.tres.
FAIL  the leader's design is the tank's 9 modules, each at level 3
ERROR: Cannot open file 'res://data/enemies/tank_leader.tres'.
ERROR: Failed loading resource: res://data/enemies/tank_leader.tres.
FAIL  the leader type is a leader with two shots a weapon, the Warlord's tint and its own design (tint none)
FAIL  every other field of the leader type is the siege tank's (different: none)
ERROR: Resource file not found: res:// (expected type: unknown)
   at: _load (core/io/resource_loader.cpp:325)
   GDScript backtrace (most recent call first):
       [0] _ready (res://scripts/arena.gd:198)
       [1] _arena (res://tests/test_m2_stage3c.gd:322)
exit code 139
```

The district arena then crashed the engine: with `player_design_path` empty
the arena of that time loaded `""` and used the null that came back.

**GREEN.** Exit code 0, no error or warning:

```text
> godot --headless --path . -s res://tests/test_m2_stage3c.gd
PASS  the leader's design is the tank's 9 modules, each at level 3
PASS  the leader type is a leader with two shots a weapon, the Warlord's tint and its own design (tint (0.95, 0.38, 0.3, 1.0))
PASS  every other field of the leader type is the siege tank's (different: none)
PASS  the district's keys choose the vehicle and the tank (["res://data/robots/vehicle.tres", "res://data/robots/tank.tres"])
PASS  with no design set it starts the vehicle (res://data/robots/vehicle.tres)
PASS  a design a check sets is used as it is, the starter too (res://data/robots/player_starter.tres)
PASS  and the tank (res://data/robots/tank.tres)
PASS  key 2 restarts the district with the tank (res://data/robots/tank.tres)
PASS  key 1 restarts it with the vehicle (res://data/robots/vehicle.tres)
PASS  R restarts the run with the design chosen, the tank (res://data/robots/tank.tres)
PASS  key 3 does nothing in the district: the same run goes on with the tank
PASS  key 4 does nothing in the district: the same run goes on with the tank
PASS  the district has no dummy, with enemies off: none stands and the status line has no dummy (Vehicle | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 10 intact, 0 working, 0 damaged)
PASS  its hint names only the vehicle and the tank (WASD move | Mouse aim | Left click fire | 1 vehicle, 2 tank | R restart | Esc release mouse)
PASS  the district has no dummy, with enemies on: none stands and the status line has no dummy (Vehicle | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 10 intact, 0 working, 0 damaged   |   Wave 1: enemies 3/3 / Salvage: 0 modules, scrap 0   |   Bonuses: none)
PASS  its hint names only the vehicle and the tank (WASD move | Mouse aim | Left click fire | 1 vehicle, 2 tank | R restart | Esc release mouse)
PASS  the district's run is wave 1 of three siege tanks, then a final wave of the leader and a siege tank, and it is the run's ([["res://data/enemies/siege_tank.tres", "res://data/enemies/siege_tank.tres", "res://data/enemies/siege_tank.tres"], ["res://data/enemies/tank_leader.tres", "res://data/enemies/siege_tank.tres"]])
PASS  with enemies on, wave 1 brings three siege tanks ([&"siege_tank", &"siege_tank", &"siege_tank"])
PASS  the final wave brings the leader and a siege tank ([&"tank_leader", &"siege_tank"])
PASS  every module of the leader is at level 3 and the siege tank's are at level 1 (leader { 3: 9 })
PASS  it wears the Warlord's tint, fires two shots a weapon and has a stronger core than the siege tank's (120 against 80)
PASS  waves a check sets are the run's, in the district too (["res://data/enemies/gunner.tres", "res://data/enemies/walker.tres", "res://data/enemies/siege_tank.tres"])
PASS  an empty setting goes back to the level's waves (["res://data/enemies/siege_tank.tres", "res://data/enemies/siege_tank.tres", "res://data/enemies/siege_tank.tres"])
PASS  no robot of the district is drawn as plain cubes but its core: 18 robots, 165 modules, with no model: { &"core": 18 }
PASS  the vehicle's and the tank's guns are still on their turrets after the workshop (loose: none)
PASS  scenes/arena.tscn starts the starter by default (res://data/robots/player_starter.tres)
PASS  it keeps its four designs, the starter, the strider, the tank and the vehicle
PASS  its run is wave 1 and the final wave as ever, after the district's ([["res://data/enemies/gunner.tres", "res://data/enemies/walker.tres", "res://data/enemies/siege_tank.tres"], ["res://data/enemies/warlord.tres", "res://data/enemies/gunner.tres"]])
PASS  it spawns its dummy
PASS  its hint is as it was (WASD move | Mouse aim | Left click fire | 1 starter, 2 robot, 3 tank, 4 vehicle | R restart | Esc release mouse)
PASS  keys 1 to 4 each start their design, the dummy too (wrong: none)
m2 stage 3c: PASS
```

What the checks do, where it is not in their names:

- **Keys** are pressed as a player does: an `InputEventAction` of
  `choose_design_N` through `Input.parse_input_event`, so they go through the
  arena's `RestartKeys` node and the scene reload, and each result is the arena
  that runs five physics frames later. Keys 3 and 4 are checked to leave the
  same arena running (no reload) and `Arena.player_design_path` as it was.
- **Waves** run in the district with enemies on, their attacks off. The leader's
  level is read from its modules (`RobotModule.level`), nine modules at 3; the
  siege tank next to it has them at 1. Its core is 120 against the siege
  tank's 80.
- **No cubes** looks at the player's robot, wave 1, the final wave and the
  player's robot again after the workshop (`open_workshop()` then `finish()`),
  for the vehicle and for the tank as the player: every robot's modules, and
  the module types with no model are counted. The result is the core and
  nothing else.
- **M1** is built after the district in the same process, which checks that the
  waves one level sets are not left behind for the next.

**The checks can fail.** Each of these breaks one change on purpose, runs the
final test and puts the change back:

- **`has_dummy = true` in the district:** 3 checks fail: both no-dummy checks
  (`Dummy weapons 4` in the status line) and the no-cubes one, which lists the
  dummy's `leg`, `frame`, `armor` and `cannon` among the module types with no
  model.
- **The district's two designs swapped:** 9 fail: the keys, the default, key 1
  and 2, R, keys 3 and 4 (the design they keep is the other one) and both hints.
- **`entry_of` back to the origin cell:** 1 fails, `loose: ["heavy_cannon of the
  Tank"]`, with the two `has no joint ... to mount on` warnings in the output.
- **`run_waves` ignoring what a check sets:** 1 fails, the one that sets
  `[WAVE_1]`.
- **The hint text fixed to M1's:** 2 fail, the district's hint with enemies off
  and on.
- **The leader's modules at level 2 in place of 3:** 2 fail, the data check and
  the one on the leader in the final wave.

**Every other suite, exit code 0 each, no `SCRIPT ERROR`, error or warning in
any output but the one named, run on the final tree** (the import first:
`godot --headless --path . --editor --quit`, exit 0, no warning):

- `tests/test_m2_stage1.gd` (22 checks, `m2 stage 1: PASS`)
- `tests/test_m2_stage2.gd` (24, `m2 stage 2: PASS`)
- `tests/test_m2_stage3.gd` (19, `m2 stage 3: PASS`)
- `tests/test_m2_stage3b.gd` (20, `m2 stage 3b: PASS`), with its M1 siege tank
  track check unchanged
- `tests/test_stage1.gd` (10), `test_stage2.gd` (26), `test_stage2b.gd` (16),
  `test_stage2c.gd` (26), `test_stage2d.gd` (13), `test_stage3.gd` (19),
  `test_stage4.gd` (31), `test_stage5.gd` (47), `test_stage6.gd` (29), each
  ending `stage N: PASS`
- `tests/check_physics_engine.gd`, exit 0. Its output is the one warning it
  exists to provoke (`Pin joint bias is not supported when using Jolt
  Physics`, the same line as in `stage-0.md`).

### The dev modes in the district

Run from `projects/scrap-arena/game/` with `--headless`, in the district (the
main scene), each after `--`; the message is the first line printed.

| Mode | Exit | Message |
|---|---|---|
| `--capture=<scratch>/x.png --scenario=dummy` (and `house`) | 2 | `needs the M1 arena's house and pillar; run it in res://scenes/arena.tscn` |
| `--bench-collapse` | 2 | the same |
| `--autoplay=<scratch>/a` (modules) and `--autoplay-session=vehicles` | 2 | `needs the M1 arena's dummy; run it in res://scenes/arena.tscn` |
| `--scenario=enemy-warlord`, `enemy-gunner`, `enemy-walker`, `salvage`, `victory`, `threat-behind` | 2 | `needs the warlord` (or the gunner, the walker), `which the arena's waves do not bring; run it in res://scenes/arena.tscn` |

`--design=N`, measured with a scratch script that builds each scene and prints
the design the player got (gone now):

| Scene | none | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| district | vehicle | vehicle | tank | vehicle | vehicle |
| M1 (`scenes/arena.tscn`) | starter | starter | strider | tank | vehicle |

The scenarios that still run in the district (`enemy-tank`,
`vehicle-wheel-off`, `enemy-leader`, `wave`) and in M1 (`enemy-warlord`,
`enemy-leader`, `dummy`) ran with exit 0 and no error or warning; the M1
warlord capture shows the starter, the graybox look, the Warlord's cyan lines
and the dummy's weapons in the status line, as in stage 6.

## Native captures

```text
> godot --path . --resolution 1600x900 -- --capture=<card>/captures/m2-stage-3c-wave-1.png --scenario=wave
> godot --path . --resolution 1600x900 -- --capture=<card>/captures/m2-stage-3c-leader.png --scenario=enemy-leader
```

The district is the project's main scene, so the vehicle is the player's robot
in both with no `--design`. Each run exits with code 0 and prints no error or
warning. Run again on the final tree, each image came out the same as the one
looked at. Seen in the captures:

- **`m2-stage-3c-wave-1.png`:** the vehicle seen from behind in the yard, and
  three siege tanks in a row 22 m ahead of it, facing it, tan with the orange
  stripe, small against the workshop, a light pole and the water tower behind
  them. The hint line at the top reads `1 vehicle, 2 tank`; the status line
  ends `Wave 1: enemies 3/3` and has no dummy part; `Wave 1` is in the middle of
  the screen. The enemies are placed in the row by the scenario, with their
  attacks off.
- **`m2-stage-3c-leader.png`:** the vehicle in the foreground from its front
  right, and the leader tank on the right, 22 m away, in a salmon red where the
  siege tanks are tan, with an orange telegraph line from its cannon to the
  vehicle. At the top the leader's label `LEADER TANK | Core 120/120 | Weapons 1`
  in orange; the status line ends `Final wave: enemies 1/2` (the scenario
  removed the second siege tank); the middle of the screen says `Final wave:
  destroy the Leader tank`. The leader is the same model and size as a siege
  tank, as the design says (a bigger leader waits for a model of its own).

## Findings

- **The tank went through the workshop with its turret unmounted** before the
  `entry_of` fix, as above. Seen only because the new check goes through the
  workshop with the tank.
- **A `SCRIPT ERROR` in a check can still end in `PASS` and exit 0.** An error
  in a check that has awaited ends that coroutine; the suite goes on and
  prints its summary. `test_m2_stage1` did it with my first edit, and I found
  it by searching the output, not from the exit code.
- **Three siege tanks share one projectile system** (`Arena._projectiles_for`
  keeps one per enemy type id), which is the siege tank's colour and size
  either way, so nothing needed changing for a wave of one type three times.
- **The leader may spawn a moment late in the capture scenario.** When the
  scenario jumps to the final wave, the old wave's enemies are still in their
  spots for that frame, so the new enemies wait for room (`SPOT_RETRY_SECONDS`).
  The first version of `enemy-leader` read `arena.leader` at once and failed
  with a null; `_run_enemy_scenario` now waits until the whole wave stands
  before it picks one (it does the same for `enemy-warlord`, which was lucky in
  M1).

## Open after this stage

- **Not played by the owner.** To look at in the game: whether wave 1 of three
  identical siege tanks feels like a run, whether the vehicle as the default and
  the tank on key 2 is the order wanted, and whether the HUD hint is clear.
- **The leader** is a siege tank with every module at level 3, the Warlord's
  red tint and a double shot: 120 core health against 80, the same size and
  model. Whether that is enough of a final enemy is the owner's call, and so is
  its orange label and telegraph (the Warlord's are cyan); both are one field in
  `data/enemies/tank_leader.tres`. Its two shots leave in the same tick (see
  above); a `shot_spacing` above 0 would separate them.
- **The core as the exception** to "no cubes": it is a plain gold cube inside
  the hull. If the owner wants no plain cube at all, the core needs a model.
- **Autoplay sessions and benches** were not run in the district: the modules and
  vehicles sessions need the M1 arena now (they say so), and the enemies, waves
  and run sessions would play the vehicle against siege tanks there, as they
  play the starter in M1.
- **The M1 captures and evidence** of earlier stages that name `--design=4` for
  the district are still right as history: the vehicle is the district's default
  now, and the flag is ignored there.
