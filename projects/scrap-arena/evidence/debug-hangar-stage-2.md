# Debug hangar stage 2 evidence: design stats

Date: 2026-12-27. Machine: Windows 11 Pro. Engine: Godot 4.8.stable.official.6b1d9928d,
headless. Source revision: `1e32781` plus the changes of this stage, committed
as the commit that holds this file.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`. Nothing in this task is visible in the
game, so there are no captures. Every result is an agent check; none is the
owner's acceptance.

## What the stage adds

Task 2 of `docs/scrap-arena/debug-hangar-plan.md`:

- `RobotBody.locomotion_of(modules)` (static, `scripts/robots/robot_body.gd`):
  what `_update_mobility` computed, as a dictionary: `mobility`, `top_speed`,
  `acceleration`, `handling`, `turn_rate_degrees` and, beyond the plan's keys,
  `has_locomotion`. `_update_mobility` now calls it, so the game's numbers and
  the stats share one source.
  - `has_locomotion` is there because a body keeps the speeds of its last
    locomotion module when it loses it (`# kept when the last one is lost`),
    while `locomotion_of` of a design with no locomotion has to answer
    something: the body's starting values. Without the flag `_update_mobility`
    would overwrite the kept speeds with the starting ones.
  - The starting values are now the constants `DEFAULT_TOP_SPEED`,
    `DEFAULT_ACCELERATION`, `DEFAULT_HANDLING` and
    `DEFAULT_TURN_RATE_DEGREES` (9.0, 40.0, `FREE`, 60.0, the numbers the
    fields held), which the fields start from and `locomotion_of` answers.
- `WheelMotion.center_of_mass_of(modules)` (static, `scripts/robots/wheel_motion.gd`):
  the game's centre of mass, cube by cube (the cell middle of each standing
  cube weighed by its type's cube mass, the zero vector without mass), taken
  out of `WheelMotion.center_of_mass(robot)`, which calls it and keeps its
  fallback to the robot's bounds. The first version of this stage worked `com`
  out as the mean of the modules' footprint middles, which disagreed with the
  game's (the vehicle's z differed by 0.169 m, see "Follow-up after the
  review"); the stats now share the game's.
- `DesignStats.of(design)` (`scripts/debug_hangar/design_stats.gd`): `mass`,
  `top_speed` and `acceleration` (each at the mobility), `com`
  (`WheelMotion.center_of_mass_of` of the modules), `com_height` and
  `firepower`. It builds the modules with `DesignRules.modules_of`, drops
  the nulls, runs `BonusRules.apply` on them and creates no node. It does not
  change the design.
- Firepower is the sum over weapons of `module.damage() / module.fire_interval()`,
  both called with no argument, as `RobotBody.fire_weapons_at` does when the
  player fires. The fire-control interval is applied inside
  `RobotModule.fire_interval()` (`BonusRules.FIRE_CONTROL_INTERVAL`, when the
  module holds the `FIRE_CONTROL` bit), not by the caller; the pairing bonus is
  inside `RobotModule.damage()`. `DesignStats` therefore passes nothing.

## Step 2: the test written first fails

The test is `tests/test_debug_hangar_stats.gd`. Before any implementation:

```
godot --headless --path . -s res://tests/test_debug_hangar_stats.gd
```

The first lines of the output, and the errors of the run counted by their
text (the parser reports a batch of errors, not only the first):

```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

SCRIPT ERROR: Parse Error: Identifier "DesignStats" not declared in the current scope.
   at: GDScript::reload (res://tests/test_debug_hangar_stats.gd:47)
SCRIPT ERROR: Parse Error: Cannot infer the type of "stats" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/test_debug_hangar_stats.gd:47)
...
```

| Parse error | Times |
|---|---|
| `Identifier "DesignStats" not declared in the current scope.` | 20 |
| `Static function "locomotion_of()" not found in base "RobotBody".` | 4 |
| `Cannot find member "DEFAULT_TOP_SPEED" in base "RobotBody".` | 2 |
| `Cannot find member "DEFAULT_ACCELERATION"`, `"DEFAULT_HANDLING"` or `"DEFAULT_TURN_RATE_DEGREES"` in base `"RobotBody"` | 1 each |

Exit code 1. Expected: the script does not load, because `DesignStats`,
`RobotBody.locomotion_of` and the `DEFAULT_` constants do not exist yet.

## Step 4: the new test passes

After `godot --headless --path . --import` (the global class cache learns
`DesignStats`), and with the follow-up after the review below in place:

```
godot --headless --path . -s res://tests/test_debug_hangar_stats.gd
```

```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

PASS  the stats are ["acceleration", "com", "com_height", "firepower", "mass", "top_speed"] (found: ["acceleration", "com", "com_height", "firepower", "mass", "top_speed"])
PASS  mass, speeds, centre of mass, its height and firepower are floats and a Vector3
PASS  Vehicle: mass is the sum of its modules' masses (320.000, body 320.000)
PASS  Vehicle: top speed is the body's at its mobility (14.000, body 14.000)
PASS  Vehicle: acceleration is the body's at its mobility (7.000, body 7.000)
PASS  Vehicle: the centre of mass is the game's, cube by cube ((0.0, 1.589844, -0.067969), body (0.0, 1.589844, -0.067969)), its height the y of it
PASS  Vehicle: firepower is what its weapons deal each second after the bonuses (50.000, body 50.000)
PASS  Tank: mass is the sum of its modules' masses (389.500, body 389.500)
PASS  Tank: top speed is the body's at its mobility (7.000, body 7.000)
PASS  Tank: acceleration is the body's at its mobility (12.000, body 12.000)
PASS  Tank: the centre of mass is the game's, cube by cube ((0.0, 1.354621, -0.175546), body (0.0, 1.354621, -0.175546)), its height the y of it
PASS  Tank: firepower is what its weapons deal each second after the bonuses (30.000, body 30.000)
PASS  Tank leader: mass is the sum of its modules' masses (389.500, body 389.500)
PASS  Tank leader: top speed is the body's at its mobility (7.000, body 7.000)
PASS  Tank leader: acceleration is the body's at its mobility (12.000, body 12.000)
PASS  Tank leader: the centre of mass is the game's, cube by cube ((0.0, 1.354621, -0.175546), body (0.0, 1.354621, -0.175546)), its height the y of it
PASS  Tank leader: firepower is what its weapons deal each second after the bonuses (42.000, body 42.000)
PASS  Strider: mass is the sum of its modules' masses (209.000, body 209.000)
PASS  Strider: top speed is the body's at its mobility (9.000, body 9.000)
PASS  Strider: acceleration is the body's at its mobility (40.000, body 40.000)
PASS  Strider: the centre of mass is the game's, cube by cube ((0.0, 3.165072, -0.488038), body (0.0, 3.165072, -0.488038)), its height the y of it
PASS  Strider: firepower is what its weapons deal each second after the bonuses (125.000, body 125.000)
PASS  Warlord: mass is the sum of its modules' masses (422.000, body 422.000)
PASS  Warlord: top speed is the body's at its mobility (5.630, body 5.630)
PASS  Warlord: acceleration is the body's at its mobility (25.024, body 25.024)
PASS  Warlord: the centre of mass is the game's, cube by cube ((-0.206161, 3.822867, -0.434834), body (-0.206161, 3.822867, -0.434834)), its height the y of it
PASS  Warlord: firepower is what its weapons deal each second after the bonuses (187.500, body 187.500)
PASS  Starter: mass is the sum of its modules' masses (146.000, body 146.000)
PASS  Starter: top speed is the body's at its mobility (9.000, body 9.000)
PASS  Starter: acceleration is the body's at its mobility (40.000, body 40.000)
PASS  Starter: the centre of mass is the game's, cube by cube ((0.0, 1.280822, -0.191781), body (0.0, 1.280822, -0.191781)), its height the y of it
PASS  Starter: firepower is what its weapons deal each second after the bonuses (100.000, body 100.000)
PASS  the vehicle weighs 320 kg and reaches 14.0 m/s (320.000 kg, 14.000 m/s)
PASS  the tank reaches 7.0 m/s (7.000 m/s)
PASS  a second gun on the first deals 1.2 times its damage as a pair (120.000, 50.000 for one)
PASS  the strider's cannons, in a fire-control circuit, fire every 0.80 of their interval (125.000 damage per second, by hand 125.000)
PASS  a core with a ram beside it weighs 8 x 1.25 + 12 x 1.75 kg (31.000)
PASS  its centre of mass is where its cubes weigh against each other ((1.854839, 0.5, 0.330645), by hand (1.854839, 0.5, 0.330645))
PASS  its centre of mass height is the y of that (0.500)
PASS  a module with a cube gone has its centre of mass among the cubes left, not in the middle of its footprint
PASS  without modules the centre of mass is the zero vector
PASS  the vehicle without its gun deals no damage, and the gun mounts back on it (0.000)
PASS  adding the gun raises the mass (312.500 to 320.000)
PASS  adding the gun raises the firepower (0.000 to 50.000)
PASS  adding the gun lowers the top speed or keeps it (14.000 to 14.000)
PASS  adding the gun moves the centre of mass ((0.0, 1.55, -0.0456) to (0.0, 1.589844, -0.067969))
PASS  a track comes off the tank, leaving every other module linked to the core
PASS  adding the cannon to a tank on one track makes it heavier, deadlier and slower (332.500 to 347.500 kg, 0.000 to 30.000 damage per second, 6.316 to 6.043 m/s)
PASS  the ram mounts against the core at both heights
PASS  the ram a cell higher raises the centre of mass height by 0.339 m (found 0.339 m)
PASS  the gun at level 3 deals 1.4 times the damage each second (50.000 to 70.000)
PASS  a tank's track at level 3 makes it faster (6.043 to 7.000 m/s)
PASS  a design without modules has all stats at zero ({ "mass": 0.0, "top_speed": 0.0, "acceleration": 0.0, "com": (0.0, 0.0, 0.0), "com_height": 0.0, "firepower": 0.0 })
PASS  a core alone weighs 8 x 1.25 kg and does not move or shoot ({ "mass": 10.0, "top_speed": 0.0, "acceleration": 0.0, "com": (0.5, 0.5, 0.5), "com_height": 0.5, "firepower": 0.0 })
PASS  a module entered over another one adds nothing to the stats
PASS  the design's entries are the same after the stats are worked out
PASS  the vehicle's resource is the same after the stats are worked out
PASS  the stats leave the node count as it was (1 nodes, 0 orphans)
PASS  locomotion_of answers with ["acceleration", "handling", "has_locomotion", "mobility", "top_speed", "turn_rate_degrees"] (found: ["acceleration", "handling", "has_locomotion", "mobility", "top_speed", "turn_rate_degrees"])
PASS  without a locomotion module it has no mobility and the body's starting values ({ "mobility": 0.0, "top_speed": 9.0, "acceleration": 40.0, "handling": 0, "turn_rate_degrees": 60.0, "has_locomotion": false })
PASS  those are what a body that has not been built holds
PASS  a level 3 wheel on a core is more thrust than mass: mobility is 1 at most (1.000)
PASS  the strongest locomotion module sets the speeds, the thrust of all of them over the mass sets the mobility (0.621, by hand 0.621)
PASS  a locomotion module that gives no thrust gives no mobility, and still names the speeds
PASS  a vehicle that lost its wheels has no mobility and keeps their speeds (14.0 m/s, mobility 0.00)
debug hangar stats: PASS
```

Exit code 0, no `ERROR` or `WARNING` line (the test provokes no engine error).

Reading the checks:

- `mass`, `top_speed`, `acceleration`, `com`, `com_height` and `firepower` of
  each design are compared with what a `RobotBody` built from it reports (the
  body is added to the tree for the check and freed); `com` with
  `WheelMotion.center_of_mass(body)`. Designs: the vehicle,
  the tank and its leader, and three prototype machines from
  `tests/fixtures/prototypes/` (the strider, whose cannons are in a
  fire-control circuit, the warlord and the starter, whose armour shields).
- The centre of mass of a core with a ram beside it is also worked out by hand,
  cube by cube, from the module types (8 cubes of 1.25 kg, 12 of 1.75 kg, cell
  0.5 m); a ram with a cube gone has it among the cubes left, not in the middle
  of its footprint.
- Literal anchors for the shipped designs: the vehicle weighs 320 kg and
  reaches 14.0 m/s, the tank reaches 7.0 m/s.
- Adding the vehicle's gun: mass 312.5 to 320.0 kg, firepower 0 to 50, top
  speed 14.0 to 14.0 (it keeps: the four wheels have thrust to spare, mobility
  is capped at 1). On a tank with one track, which has none to spare, adding
  the cannon lowers the top speed, 6.316 to 6.043 m/s.
- The bonuses are in the firepower: two guns that touch deal 1.2 times the
  damage each (120 for two, 50 for one), and the strider's cannons wait 0.8 of
  their interval (125, by hand 125).
- The node count (`Performance.OBJECT_NODE_COUNT`), the orphan node count and
  the root's children are the same after three calls.

### The checks catch what they are meant to

Measured on the first version of the test, two changes, each made to the source for one run and then undone (the source
was restored from a copy and the test passes again):

- `_update_mobility` assigning the speeds even without a locomotion module
  (`if true:` for `if locomotion["has_locomotion"]:`): 1 check fails,
  `a vehicle that lost its wheels has no mobility and keeps their speeds (9.0 m/s, mobility 0.00)`.
- `DesignStats.of` without `BonusRules.apply(modules)`: 4 checks fail, the
  strider's and the warlord's firepower against the body (100 against 125, 130
  against 187.5), the pair (100 for two guns) and the fire-control circuit
  (100 against 125 by hand).

## Step 4: every test in `tests/`

Each `tests/test_*.gd`, run alone with
`godot --headless --path . -s res://tests/<file>.gd`, in order, from a script
that records the exit code and counts the `PASS` and `FAIL` lines, on the
state after the follow-up below (the first full run, before it, gave exit 0
and no `FAIL` line for each of them too):

| Test | Exit code | PASS lines | FAIL lines |
|---|---|---|---|
| `test_debug_hangar_rules.gd` | 0 | 16 | 0 |
| `test_debug_hangar_stats.gd` | 0 | 65 | 0 |
| `test_m2_stage1.gd` | 0 | 22 | 0 |
| `test_m2_stage2.gd` | 0 | 24 | 0 |
| `test_m2_stage3.gd` | 0 | 19 | 0 |
| `test_m2_stage3b.gd` | 0 | 20 | 0 |
| `test_m2_stage3c.gd` | 0 | 31 | 0 |
| `test_m2_stage4.gd` | 0 | 24 | 0 |
| `test_m2_stage4b.gd` | 0 | 19 | 0 |
| `test_m2_stage5.gd` | 0 | 18 | 0 |
| `test_m2_stage6.gd` | 0 | 16 | 0 |
| `test_mount_bench.gd` | 0 | 16 | 0 |
| `test_stage1.gd` | 0 | 10 | 0 |
| `test_stage2.gd` | 0 | 26 | 0 |
| `test_stage2b.gd` | 0 | 16 | 0 |
| `test_stage2c.gd` | 0 | 26 | 0 |
| `test_stage2d.gd` | 0 | 13 | 0 |
| `test_stage3.gd` | 0 | 19 | 0 |
| `test_stage4.gd` | 0 | 31 | 0 |
| `test_stage5.gd` | 0 | 47 | 0 |
| `test_stage6.gd` | 0 | 29 | 0 |

`tests/check_physics_engine.gd` is not a test (it is not named `test_*.gd`) and
was not run. Every existing test is unchanged.

## What is not covered

- `DesignStats.of` keeps every module `DesignRules.modules_of` returns, as the
  plan says. `RobotBody.build` also leaves out a module that does not link to
  the core. For a design the editor produces (every edit is checked for the
  link) the two agree; for a hand-written design with a loose module they would
  not.

## Follow-up after the review: the centre of mass of the game

The review's ruling: the stats must not disagree with what the game does. The
game's centre of mass is `WheelMotion.center_of_mass(robot)`, cube by cube; the
first `DesignStats.of` took the mean of the modules' footprint middles.

Changes:

- `WheelMotion.center_of_mass_of(modules)` (static), the same cube-weighted
  arithmetic, the zero vector for no mass; `WheelMotion.center_of_mass(robot)`
  calls it when some module has mass, and keeps its fallback to
  `robot.get_bounds().get_center()` otherwise.
- `DesignStats.of` takes `com` from it; its doc comment says that a module not
  linked to the core is kept (a `RobotBody` drops it) and that the editor's
  designs are always linked.
- The test compares `com` with `WheelMotion.center_of_mass(body)` of a built
  body for the six designs, works the core-and-ram case out per cube, checks a
  ram with a cube gone, and pins literal anchors: the vehicle weighs 320 kg and
  reaches 14.0 m/s, the tank reaches 7.0 m/s.
- The plan's Task 2 interfaces name the `has_locomotion` key and say that `com`
  is the cube-weighted centre shared with `WheelMotion`.

The updated test against the `DesignStats.of` of the first commit (before the
change to `design_stats.gd`; the file was put back to the committed version for
this one run and then restored): exit code 1, five `FAIL` lines, the stats
first, the body's after, in the test's order of printing:

```
FAIL  Vehicle: the centre of mass is the game's, cube by cube ((0.0, 1.639063, -0.236719), body (0.0, 1.589844, -0.067969)), its height the y of it
FAIL  Tank: the centre of mass is the game's, cube by cube ((0.0, 1.309371, -0.184852), body (0.0, 1.354621, -0.175546)), its height the y of it
FAIL  Tank leader: the centre of mass is the game's, cube by cube ((0.0, 1.309371, -0.184852), body (0.0, 1.354621, -0.175546)), its height the y of it
FAIL  Strider: the centre of mass is the game's, cube by cube ((0.0, 3.232057, -0.555024), body (0.0, 3.165072, -0.488038)), its height the y of it
FAIL  Warlord: the centre of mass is the game's, cube by cube ((-0.206161, 3.856043, -0.468009), body (-0.206161, 3.822867, -0.434834)), its height the y of it
```

The vehicle's z, for one, was -0.237 against the game's -0.068: 0.169 m apart.
With the change:

```
godot --headless --path . -s res://tests/test_debug_hangar_stats.gd
```

Exit code 0, 65 `PASS` lines, no `FAIL`, no `ERROR` or `WARNING` line (the
output is in "Step 4: the new test passes" above). The tests that use
`WheelMotion`, run alone: `test_m2_stage2.gd` (24 `PASS`), `test_m2_stage3b.gd`
(20 `PASS`) and `test_m2_stage6.gd` (16 `PASS`) exit 0 with no `FAIL`, and so
does every other test in the table above.
