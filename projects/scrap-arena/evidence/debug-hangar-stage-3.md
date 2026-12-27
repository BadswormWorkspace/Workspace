# Debug hangar stage 3 evidence: robot controls

Date: 2026-12-27. Machine: Windows 11 Pro. Engine: Godot 4.8.stable.official.6b1d9928d,
headless. Source revision: `0d901db` plus the changes of this stage, committed
as the commit that holds this file.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`. Nothing in this task is visible in the
game, so there are no captures. Every result is an agent check; none is the
owner's acceptance.

## What the stage adds

Task 3 of `docs/scrap-arena/debug-hangar-plan.md`:

- `RobotControls` (`scripts/robots/robot_controls.gd`, `class_name`,
  `RefCounted`): `move` (`Vector2`, the
  `Input.get_vector(MOVE_LEFT, MOVE_RIGHT, MOVE_FORWARD, MOVE_BACK)`
  convention, `(0, -1)` forward), `fire`, `aim_point` and `aiming`.
- `PlayerRobot.controls` (`scripts/player_robot.gd`), `null` by default. In
  `_physics_process`, when it is set:
  - the move vector is `controls.move`, its length limited to 1
    (`limit_length(1.0)`) as keys give at most, not `Input.get_vector`;
  - the view yaw is the robot's own `rotation.y`, not `camera_rig.yaw` (that
    reaches `_drive_free`, the only drive that uses a view yaw: wheels and
    tracks move along the hull);
  - aiming is `controls.aiming`, not `camera_rig.is_aim_active()`;
  - firing is `controls.fire`, not `Input.is_action_pressed(FIRE)`; as with
    the player's key, it counts only while aiming;
  - the aim point is `controls.aim_point`, not `camera_rig.get_aim_point`
    (`_aim_point`, which the rotating joints turn towards as well).
  With `controls` null the code takes the branches it took before.

### What else in `PlayerRobot` reads `Input` or `camera_rig`

Searched with `grep -n "Input\.\|camera_rig\|InputActions" scripts/player_robot.gd`
and, for the base classes, `grep -rn "Input\|InputActions\|camera" scripts/robots/*.gd`:

| Where | Reads | Now |
|---|---|---|
| `_physics_process` | `Input.get_vector` (move) | `controls.move`, length at most 1, when set |
| `_physics_process` | `camera_rig.yaw` (view yaw) | own `rotation.y` when set |
| `_physics_process` | `camera_rig.is_aim_active()` | `controls.aiming` when set |
| `_physics_process` | `Input.is_action_pressed(FIRE)` | `controls.fire` when set |
| `_aim_point()` | `camera_rig.get_aim_point` | `controls.aim_point` when set |
| `fire_once()` | `camera_rig` (guard), `_aim_point()` | left as it was, see below |

- `PlayerRobot` has no `_input` or `_unhandled_input`, and nothing in
  `scripts/robots/` reads `Input`, an action or a camera: `_drive_free`,
  `_drive_tracks`, `_drive_car` and `_ram` take everything from their
  arguments.
- `fire_once()` (called only by `dev_run_options.gd` captures) reads no key. It
  fires every covering weapon once at `_aim_point()` and is guarded by
  `if camera_rig:`. With controls set it now fires at `controls.aim_point`; with
  controls set and no `camera_rig` it does nothing, as before. Left unchanged:
  it cannot make a controlled robot react to the player's keys.
- Other readers of the same actions are not `PlayerRobot`: `CameraRig`
  (`RELEASE_MOUSE`, `Input.mouse_mode`), `Workshop` (`get_axis` of the move
  actions for its camera), `Arena._unhandled_input` (restart, continue,
  choose a design) and the autoplay scripts. They are the editor-side readers
  the plan expects to share the global `Input` with a controlled robot.

## Step 2: the test written first fails

The test is `tests/test_debug_hangar_controls.gd`, in the district with
enemies off, on the vehicle (wheels), the tank (tracks) and the strider (legs).
Before any implementation:

```
godot --headless --path . -s res://tests/test_debug_hangar_controls.gd
```

```
SCRIPT ERROR: Parse Error: Identifier "RobotControls" not declared in the current scope.
   at: GDScript::reload (res://tests/test_debug_hangar_controls.gd:66)
SCRIPT ERROR: Parse Error: Cannot infer the type of "controls" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/test_debug_hangar_controls.gd:66)
...
ERROR: Failed to load script "res://tests/test_debug_hangar_controls.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

Exit code 1: the script does not load, `RobotControls` does not exist.

To see the checks fail for the behaviour and not only for the missing name,
`RobotControls` and the `controls` field were added with `_physics_process`
untouched, and the same command run again (after
`godot --headless --path . --import`, so that the global class cache knows
`RobotControls`):

```
PASS  a player robot has no controls (<null>) and new controls are still: move (0.0, 0.0), fire false, aiming false, aim point (0.0, 0.0, 0.0)
FAIL  with move (0, -1) for 1 s the vehicle goes -0.00 m along its heading (more than 2.0), 0.00 m aside, and fires 0 shots
PASS  the arena's player robot has no controls
PASS  with controls null and W held for 1 s the vehicle goes 3.56 m along its heading (more than 2.0), 0.00 m aside
FAIL  with W and A held for 1 s a vehicle with controls (move zero) stays put (3.534 m, 0.32951 rad turned) where without them it goes 3.53 m and turns 0.330 rad
FAIL  with W and A held for 1 s a tank with controls (move zero) stays put (3.883 m, 0.74048 rad turned) where without them it goes 3.88 m and turns 0.740 rad
FAIL  with W and A held for 1 s a strider with controls (move zero) stays put (6.850 m, 0.78513 rad turned) where without them it goes 6.85 m and turns 0.785 rad
FAIL  with the camera a quarter turn off and move (0, -1) for 1 s, a controlled walker goes -0.00 m along its heading and 0.00 m aside, and turns 0.000 rad
PASS  without controls the same walker, W held, goes the camera's way: -8.06 m aside and 0.00 m along its start heading
FAIL  with FIRE held, the camera's aim on and looking back, and the controls not aiming, the vehicle fires 1 shots and its turret stays at 1.5184 rad
FAIL  aiming at a point 30 m to its right with FIRE held but fire false, the vehicle's turret turns to it (3.00 rad) and fires 4 shots
FAIL  aiming 30 m ahead with fire true, FIRE released and the camera looking back, shots_fired grows by 0 in 1 s and the turret faces ahead (3.005 rad)
PASS  with controls null and FIRE held, the vehicle fires 0 shots while the camera's aim is off and 5 in 1 s once it is on
debug hangar controls: FAIL (8 failed)
```

Exit code 1. The robot with controls went nowhere on `move`, and was moved,
turned, aimed and fired by the keys and the camera it should ignore. The four
checks of the unchanged behaviour (controls null) pass, as they should.

## Step 4: the new test passes

```
godot --headless --path . -s res://tests/test_debug_hangar_controls.gd
```

```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

PASS  a player robot has no controls (<null>) and new controls are still: move (0.0, 0.0), fire false, aiming false, aim point (0.0, 0.0, 0.0)
PASS  with move (0, -1) for 1 s the vehicle goes 3.56 m along its heading (more than 2.0), 0.00 m aside, and fires 0 shots
PASS  the arena's player robot has no controls
PASS  with controls null and W held for 1 s the vehicle goes 3.56 m along its heading (more than 2.0), 0.00 m aside
PASS  with W and A held for 1 s a vehicle with controls (move zero) stays put (0.000 m, 0.00000 rad turned) where without them it goes 3.53 m and turns 0.330 rad
PASS  with W and A held for 1 s a tank with controls (move zero) stays put (0.000 m, 0.00000 rad turned) where without them it goes 3.88 m and turns 0.740 rad
PASS  with W and A held for 1 s a strider with controls (move zero) stays put (0.000 m, 0.00000 rad turned) where without them it goes 6.85 m and turns 0.785 rad
PASS  with the camera a quarter turn off and move (0, -1) for 1 s, a controlled walker goes 8.06 m along its heading and 0.00 m aside, and turns 0.000 rad
PASS  without controls the same walker, W held, goes the camera's way: -8.06 m aside and 0.00 m along its start heading
PASS  the diagonal (1, -1) under controls takes the walker 6.72 m in 1 s (it turned 0.40 rad as it went), no further than W and D held, 6.85 m
PASS  with FIRE held, the camera's aim on and looking back, and the controls not aiming, the vehicle fires 0 shots and its turret stays at 0.0000 rad
PASS  aiming at a point 30 m to its right with FIRE held but fire false, the vehicle's turret turns to it (-1.56 rad) and fires 0 shots
PASS  aiming 30 m ahead with fire true, FIRE released and the camera looking back, shots_fired grows by 5 in 1 s and the turret faces ahead (0.000 rad)
PASS  with fire true and aiming false the vehicle fires 0 shots in 1 s; once aiming is true as well it fires 5 in 1 s
PASS  with controls null and FIRE held, the vehicle fires 0 shots while the camera's aim is off and 5 in 1 s once it is on
debug hangar controls: PASS
```

Exit code 0.

Reading the checks:

- "Forward" is measured along the heading the robot had when the second
  began (the displacement projected on the start `-Z` of its basis), not along
  where it ends up.
- A wheeled robot turns only while it moves, so the "keys are ignored" check
  holds W with A on each kind of robot. Each design is run twice, with controls
  (move zero) and without, so that the stillness is shown to be the controls'
  doing: the same keys move the same robot 3.5 m (vehicle), 3.9 m (tank) and
  6.9 m (strider) and turn it 0.33, 0.74 and 0.79 rad.
- The aim checks put the camera a half turn from the robot's heading with its
  aim on, and hold FIRE. A robot still reading them would turn its turret
  round (1.52 rad after one second in the run above) and fire.

### The checks catch what they are meant to

Each change was made to `scripts/player_robot.gd` for one run and then undone
(the file restored from a copy; `git diff --stat` and `diff` against the copy
showed it back as it is committed):

- the view yaw taken from the camera rig even with controls
  (`camera_rig.yaw if camera_rig else rotation.y`): 1 check fails, the walker's:
  `... goes 0.00 m along its heading and -8.06 m aside, and turns 1.570 rad`.
- the aim point taken from the camera rig even with controls
  (the `if controls: return controls.aim_point` removed from `_aim_point`):
  2 checks fail, the turret following the camera: `1.57 rad` to the other
  side at the aim to the right, `3.005 rad` (turned right round) at the aim
  ahead.
- the key also firing a controlled robot (`controls.fire or
  Input.is_action_pressed(FIRE)`): 1 check fails,
  `... turret turns to it (-1.56 rad) and fires 3 shots`.

## Step 4: every existing test passes

Every `tests/test_*.gd`, each run as

```
godot --headless --path . -s res://tests/<file>.gd
```

(the loop is `for f in tests/test_*.gd`, and `tests/fixtures` holds no
test). The exit code and the closing line of each:

```
test_debug_hangar_controls exit=0 | debug hangar controls: PASS
test_debug_hangar_rules exit=0 | debug hangar rules: PASS
test_debug_hangar_stats exit=0 | debug hangar stats: PASS
test_m2_stage1 exit=0 | m2 stage 1: PASS
test_m2_stage2 exit=0 | m2 stage 2: PASS
test_m2_stage3 exit=0 | m2 stage 3: PASS
test_m2_stage3b exit=0 | m2 stage 3b: PASS
test_m2_stage3c exit=0 | m2 stage 3c: PASS
test_m2_stage4 exit=0 | m2 stage 4: PASS
test_m2_stage4b exit=0 | m2 stage 4b: PASS
test_m2_stage5 exit=0 | m2 stage 5: PASS
test_m2_stage6 exit=0 | m2 stage 6: PASS
test_mount_bench exit=0 | mount bench: PASS
test_stage1 exit=0 | stage 1: PASS
test_stage2 exit=0 | stage 2: PASS
test_stage2b exit=0 | stage 2b: PASS
test_stage2c exit=0 | stage 2c: PASS
test_stage2d exit=0 | stage 2d: PASS
test_stage3 exit=0 | stage 3: PASS
test_stage4 exit=0 | stage 4: PASS
test_stage5 exit=0 | stage 5: PASS
test_stage6 exit=0 | stage 6: PASS
```

No `FAIL` line in any output. The only `ERROR` lines are the two
`Unknown module type 'no_such_module'` that `test_debug_hangar_rules.gd` provokes on
purpose (it checks that an unknown module is refused).

## Follow-up after the review

The review asked for four changes, made in a second commit. The controls test
was run again (exit code 0, closing line `debug hangar controls: PASS`, output
in Step 4 above); the other tests were not rerun for it, since with `controls`
null the changed lines compute what they computed before.

- **Scripted input gives no more than keys.** `PlayerRobot` reads
  `controls.move.limit_length(1.0)`, and `RobotControls.move` says so: a
  diagonal `(1, -1)`, of length 1.41, would otherwise ask `drive` for 1.41
  times the speed W and D together ask, whose `Input.get_vector` has length 1. New check:
  with `move = (1, -1)` under controls the walker walks 6.72 m in one second
  (the path over the ground, since a controlled walker curves, 0.40 rad in that
  second), no further than W and D held on the same walker, 6.85 m.
- **The walker's turn is measured against its start yaw**, not against 0
  (`_check_the_view_is_its_heading`).
- **Fire without aiming fires nothing.** New check: `fire = true`, `aiming =
  false`, the aim point ahead, the camera's aim on and looking ahead, FIRE not
  held: 0 shots in one second; with `aiming = true` as well, 5 in one second.
- **What controls mean for a robot on free (legged) handling**, read from
  `_drive_free` and seen in the diagonal check. Under controls the view is the
  robot's own heading, so the move vector is relative to where it faces:
  without a joint it never turns (its heading is its view); with a rotating
  joint (the strider's waist) it turns to face where it walks, and since the
  walk direction is relative to that heading a strafe curves into a spiral.
  Wheels and tracks are unaffected: they steer and turn on `move.x` as they
  do on A and D. Only the car base, the vehicle, is used by the debug hangar
  for now.

Checks that catch them, each change made to `scripts/player_robot.gd` for one
run and then undone (the file diffed against its copy, and shown restored):

- `controls.move` not limited: 1 check fails, the diagonal's:
  `... takes the walker 7.15 m in 1 s ..., no further than W and D held, 6.85 m`
  (the check allows 2% over the keys' path; the unlimited walker is 4% over
  it in the one second the check watches).
- `_is_aiming` answering `controls.aiming or controls.fire`: 1 check fails:
  `with fire true and aiming false the vehicle fires 5 shots in 1 s`.
