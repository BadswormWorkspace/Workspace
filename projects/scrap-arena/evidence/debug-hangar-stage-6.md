# Debug hangar stage 6 evidence: the preview loop

Date: 2026-12-27. Machine: Windows 11 Pro, 12th Gen Intel Core i7-12700K (20
threads), NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d,
Vulkan 1.4 Forward+ (bench, captures), headless (tests). Source revision:
`e65c0bb` plus the changes of this stage, committed as the commit that holds
this file.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`. Every result is an agent check; none is
the owner's acceptance.

## What the stage adds

Task 6 of `docs/scrap-arena/debug-hangar-plan.md` (paths as renamed by the
controller: `scripts/debug_hangar/debug_hangar.gd`, class `DebugHangar`), with
the controller's rulings from the Task 5 review and its addendum:

- `PreviewLoop` (`scripts/debug_hangar/preview_loop.gd`, `RefCounted`):
  `controls`, `restart()`, `step(delta) -> bool`, `current()`, `length()` and
  `STEPS`, each `{"name", "seconds", "move", "fire"}`:

  | step | seconds | move | fire |
  |---|---|---|---|
  | sprint | 3.2 | (0, -1), full throttle | no |
  | turn | 2.2 | (1, 0), full lock right, coasting | no |
  | brake | 0.35 | (0, 1), S | no |
  | fire | 3.0 | none, standing | yes, aiming |

  8.75 s in all. On the vehicle: the sprint takes the ramp at top speed
  (14 m/s), leaves its north edge about 1.6 m up and lands past it; the turn
  swings it about 100 degrees right, round the barrier, towards the east end of
  the north fence; the brake stops it; it then fires at the nearest target. The
  hangar sets `aim_point` each tick of the fire step to the middle of the
  standing target piece nearest the copy across the floor
  (`DebugHangar.nearest_target()`), which is the light pole in the north-east
  corner; the copy's turret turns to it and the gun breaks it.
- `DebugHangar`: `loop`; `_physics_process` steps it while not `testing` and
  calls `respawn_copy()` when it ends. `respawn_copy()` (also on
  `design_changed`, `start_test`, `end_test`) frees every `Debris`,
  `CubeFragment`, `FallingPiece` and `SalvageMarker` child of the arena and the
  yard's targets, builds the targets again whole, clears the player's
  `ProjectileSystem` (its packed arrays of live shots, `clear()`) and the
  impact effects (`ImpactEffects.clear()`, new: every burst ends), then builds
  the copy and restarts the loop, giving the copy `loop.controls` (null in a
  test). The hangar's walls are not rebuilt on a loop start; `end_test()`
  builds them again whole first (`_rebuild_hangar()`, controller's addendum),
  since R no longer restarts the hangar. Rebuilt buildings have their pieces'
  transforms pushed to the physics server at once (`force_update_transform`):
  without it the new pieces stood at the origin for the physics until the next
  flush, next to the yard start, and pushed a copy spawned in the same tick
  (seen as a copy shoved 0.7 m sideways and 1.7 m up; the edit-in-the-air check
  now looks one tick after the edit).
- `DebugHangarLevel`: `build_targets(arena) -> Array[Building]` (public, the
  former `_build_targets`, each target in `TARGETS_GROUP`) and
  `build_hangar(arena) -> Building`.
- `Arena`: `RestartKeys` does nothing when there is a `DebugHangar` (R and the
  design keys would reload the scene and lose the edits; M1 and the district
  unchanged); in the hangar the fight hint reads `WASD drive | Mouse aim | Left
  click fire | T back to the editor | Esc release mouse`, and a destroyed copy's
  status line says `press T for the editor` instead of R.
- `ModuleView`: a model piece's surface arrays are read once per mesh and
  kept (`_surfaces_of`). With a renderer, `Mesh.surface_get_arrays` fetches
  the arrays back from the rendering server; building the vehicle read 669 of
  them for its chassis alone, about 150 ms, and every robot build read them
  again. Measured in a window at 1600 x 900: building the copy took about
  450 ms before, about 55 ms after (a probe script, deleted). Without this,
  every loop start and every edit froze the editor for about half a second to
  a second; headless the read is cheap, so no test saw it.
- `tests/test_debug_hangar_scene.gd` (Task 5's): three checks described the
  idle copy that the loop replaces; they now check the loop's controls instead
  (the copy holds `hangar.loop.controls`; W held in the editor never reaches
  them; after `end_test` the new copy holds them). The unused
  `STAY_TOLERANCE` went with them. Nothing else in it changed.
- Not in the suite: `tests/bench_debug_hangar_loop.gd` (the bench below) and
  `tests/capture_debug_hangar_loop.gd` (the captures).
- `projects/scrap-arena/evidence/debug-hangar-stage-5.md`: its Step 4 block is
  now the raw output (rerun at `e65c0bb`), with the expected start lines and
  save warnings, said to be expected.

## Step 2: the test written first fails

`tests/test_debug_hangar_loop.gd` written before `DebugHangar` ran the loop
(only `PreviewLoop` existed). Raw output, the engine's C++ backtrace frames
(`no debug info` lines) left out; it ends in a crash because R, not yet
ignored, reloaded the scene and freed the arena the check was holding:

```
godot --headless --path . -s res://tests/test_debug_hangar_loop.gd
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

PASS  the loop's steps are sprint, turn, brake, fire ([&"sprint", &"turn", &"brake", &"fire"])
PASS  sprint is full throttle, the turn full lock, the brake backwards, the last step stands and fires
PASS  the loop lasts 8.8 s, at most 15
PASS  step answers true after 8.82 s, and restart starts the sprint again
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
SCRIPT ERROR: Invalid access to property or key 'loop' on a base object of type 'Node (DebugHangar)'.
   at: _check_a_full_loop (res://tests/test_debug_hangar_loop.gd:95)
   GDScript backtrace (most recent call first):
       [0] _check_a_full_loop (res://tests/test_debug_hangar_loop.gd:95)
       [1] _hangar (res://tests/test_debug_hangar_loop.gd:355)
       [2] _physics_frames (res://tests/test_debug_hangar_loop.gd:381)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
PASS  A held for 1 s while the loop runs turns the editor's camera (12.60 m)
SCRIPT ERROR: Invalid access to property or key 'loop' on a base object of type 'Node (DebugHangar)'.
   at: _check_the_editor_keys (res://tests/test_debug_hangar_loop.gd:129)
   GDScript backtrace (most recent call first):
       [0] _check_the_editor_keys (res://tests/test_debug_hangar_loop.gd:129)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
FAIL  the copy is in the air off the ramp with what it left about it ({ "fragments": 9, "debris": 1, "projectiles": 1, "effects": 1 })
FAIL  one frame after a module is mounted, nothing of the old copy is left ({ "fragments": 9, "debris": 0, "projectiles": 1, "effects": 1 })
FAIL  the new copy has the new module (11 of 11) and starts the loop from the start
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
WARNING: [Physics interpolation] Interpolated Camera3D triggered from outside physics process: "/root/@Node3D@612/DebugHangar/Workshop/WorkshopCamera" (possibly benign).
   at: _notification (scene/3d/camera_3d.cpp:222)
FAIL  the loop breaks a target ({ "pieces": 17, "worn": 0 } of { "pieces": 17, "worn": 0 })
PASS  after the loop starts again every target is whole ({ "pieces": 17, "worn": 0 })
WARNING: [Physics interpolation] Interpolated Camera3D triggered from outside physics process: "/root/@Node3D@612/DebugHangar/Workshop/WorkshopCamera" (possibly benign).
   at: _notification (scene/3d/camera_3d.cpp:222)
FAIL  a target broken 8.77 s into the loop is whole after start_test, the yard clear ({ "pieces": 17, "worn": 0 }, then { "pieces": 17, "worn": 0 })
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
PASS  the copy carries every add-on that fits at level 3 (mounted glacis, heavy_cannon, vehicle_ram, vehicle_turret, turret, vehicle_gun, turret_ring; add-on levels [3, 3, 3, 3, 3, 3, 3, 3, 3, 3])
WARNING: [Physics interpolation] Interpolated Camera3D triggered from outside physics process: "/root/@Node3D@876/DebugHangar/Workshop/WorkshopCamera" (possibly benign).
   at: _notification (scene/3d/camera_3d.cpp:222)
FAIL  two loops of the heavy design start again on time (10.80 s, 10.80 s)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
ERROR: Parameter "current_scene" is null.
   at: reload_current_scene (scene/main/scene_tree.cpp:1765)
   GDScript backtrace (most recent call first):
       [0] restart (res://scripts/arena.gd:302)
       [1] choose_design (res://scripts/arena.gd:311)
       [2] _unhandled_input (res://scripts/arena.gd:177)
ERROR: Parameter "current_scene" is null.
   at: reload_current_scene (scene/main/scene_tree.cpp:1765)
   GDScript backtrace (most recent call first):
       [0] restart (res://scripts/arena.gd:302)
       [1] choose_design (res://scripts/arena.gd:311)
       [2] _unhandled_input (res://scripts/arena.gd:177)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
FAIL  while editing: R and the design keys (restart, choose_design_1, choose_design_2, choose_design_3, choose_design_4) leave the hangar running with the edits

================================================================
CrashHandlerException: Program crashed with signal 11
Engine version: Godot Engine v4.8.stable.official (6b1d9928daae3867beddb1110a99468b4b09cf34)
Dumping the backtrace. Please include this when reporting the bug on: https://github.com/godotengine/godot/issues
Load address: 7ff56fdc0000

-- END OF C++ BACKTRACE --
================================================================
GDScript backtrace (most recent call first):
    [0] _check_restart_keys_are_ignored (res://tests/test_debug_hangar_loop.gd:251)
    [1] _physics_frames (res://tests/test_debug_hangar_loop.gd:381)
-- END OF GDSCRIPT BACKTRACE --
================================================================
exit 139
```

## Step 4: the new test passes

Raw output:

```
godot --headless --path . -s res://tests/test_debug_hangar_loop.gd
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

PASS  the loop's steps are sprint, turn, brake, fire ([&"sprint", &"turn", &"brake", &"fire"])
PASS  sprint is full throttle, the turn full lock, the brake backwards, the last step stands and fires
PASS  the loop lasts 8.8 s, at most 15
PASS  step answers true after 8.77 s, and restart starts the sprint again
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
PASS  while editing the copy is driven by the preview loop's controls
PASS  a full loop takes the copy 48.4 m from the start (more than 10)
PASS  it reaches 1.67 m up on the ramp (more than 0.5)
PASS  it fires at the targets (9 shots)
PASS  the loop starts again 8.77 s after it began (loop 8.75 s, within 0.1 s)
PASS  with a new copy at the yard start, driven by the loop ((0.0, 0.05, 3.0))
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
PASS  A held for 1 s while the loop runs turns the editor's camera (11.87 m)
PASS  and not the copy, which sprints straight on (turned 0.0000 rad)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
PASS  the copy is in the air off the ramp with what it left about it ({ "fragments": 9, "debris": 1, "projectiles": 1, "effects": 1 })
PASS  one frame after a module is mounted, nothing of the old copy is left ({ "fragments": 0, "debris": 0, "projectiles": 0, "effects": 0 })
PASS  the new copy has the new module (11 of 11) and starts the loop from the start (0.00 m from the start a tick later, loop at 0.00 s)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
WARNING: [Physics interpolation] Interpolated Camera3D triggered from outside physics process: "/root/Arena/DebugHangar/Workshop/WorkshopCamera" (possibly benign).
   at: _notification (scene/3d/camera_3d.cpp:222)
PASS  the loop breaks a target ({ "pieces": 16, "worn": 0 } of { "pieces": 17, "worn": 0 })
PASS  after the loop starts again every target is whole ({ "pieces": 17, "worn": 0 })
PASS  a target broken 7.57 s into the loop is whole after start_test, the yard clear ({ "pieces": 16, "worn": 0 }, then { "pieces": 17, "worn": 0 })
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
WARNING: [Physics interpolation] Interpolated Camera3D triggered from outside physics process: "/root/Arena/DebugHangar/Workshop/WorkshopCamera" (possibly benign).
   at: _notification (scene/3d/camera_3d.cpp:222)
PASS  a hangar wall broken in a test is whole after end_test ({ "pieces": 22, "worn": 0, "falling": 14 }, then { "pieces": 23, "worn": 0, "falling": 0 }, of { "pieces": 23, "worn": 0, "falling": 0 })
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
PASS  the copy carries every add-on that fits at level 3 (mounted glacis, heavy_cannon, vehicle_ram, vehicle_turret, turret, vehicle_gun, turret_ring; add-on levels [3, 3, 3, 3, 3, 3, 3, 3, 3, 3])
WARNING: [Physics interpolation] Interpolated Camera3D triggered from outside physics process: "/root/Arena/DebugHangar/Workshop/WorkshopCamera" (possibly benign).
   at: _notification (scene/3d/camera_3d.cpp:222)
PASS  two loops of the heavy design start again on time (8.77 s, 8.77 s)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_loop_missing.tres on Enter
PASS  while editing: R and the design keys (restart, choose_design_1, choose_design_2, choose_design_3, choose_design_4) leave the hangar running with the edits
PASS  in a test: R and the design keys (restart, choose_design_1, choose_design_2, choose_design_3, choose_design_4) leave the hangar running with the edits
PASS  the test's HUD says T goes back to the editor and offers no restart (WASD drive | Mouse aim | Left click fire | T back to the editor | Esc release mouse)
debug hangar loop: PASS
exit 0
```

Expected lines besides the checks: each hangar the checks start prints its
start line (`Debug hangar: editing …`). The `[Physics interpolation]
Interpolated Camera3D triggered from outside physics process` warning comes
from the workshop's orbit camera, which Task 4's `Workshop` places in
`_process`; Godot calls it possibly benign, and it appears in the checks that
run long enough with the editor open. Not changed here.

The check of a broken target follows the loop up to the first target it breaks
(the north-east light pole, about 7.6 s in) and starts the test there. The
hangar-wall check breaks `FrontWest` in a test (14 pieces fall), ends the test,
and finds every one of the hangar's pieces standing and none falling.

## The full suite

Every `tests/test_*.gd`, one after the other, headless, once before the commit:

```
test_debug_hangar_controls exit=0 pass=15 fail=0 script_errors=0
test_debug_hangar_editor exit=0 pass=58 fail=0 script_errors=0
test_debug_hangar_loop exit=0 pass=24 fail=0 script_errors=0
test_debug_hangar_rules exit=0 pass=16 fail=0 script_errors=0
test_debug_hangar_scene exit=0 pass=32 fail=0 script_errors=0
test_debug_hangar_stats exit=0 pass=65 fail=0 script_errors=0
test_m2_stage1 exit=0 pass=22 fail=0 script_errors=0
test_m2_stage2 exit=0 pass=24 fail=0 script_errors=0
test_m2_stage3 exit=0 pass=19 fail=0 script_errors=0
test_m2_stage3b exit=0 pass=20 fail=0 script_errors=0
test_m2_stage3c exit=0 pass=30 fail=0 script_errors=1
test_m2_stage4 exit=0 pass=24 fail=0 script_errors=0
test_m2_stage4b exit=0 pass=19 fail=0 script_errors=0
test_m2_stage5 exit=0 pass=18 fail=0 script_errors=0
test_m2_stage6 exit=0 pass=16 fail=0 script_errors=0
test_mount_bench exit=0 pass=16 fail=0 script_errors=0
test_stage1 exit=0 pass=10 fail=0 script_errors=0
test_stage2 exit=0 pass=26 fail=0 script_errors=0
test_stage2b exit=0 pass=16 fail=0 script_errors=0
test_stage2c exit=0 pass=26 fail=0 script_errors=0
test_stage2d exit=0 pass=13 fail=0 script_errors=0
test_stage3 exit=0 pass=19 fail=0 script_errors=0
test_stage4 exit=0 pass=31 fail=0 script_errors=0
test_stage5 exit=0 pass=47 fail=0 script_errors=0
test_stage6 exit=0 pass=29 fail=0 script_errors=0
```

`test_m2_stage3c` passed (exit 0, no FAIL) but printed one `SCRIPT ERROR`
(`Invalid access to property or key 'player' on a base object of type 'Nil'`
at `test_m2_stage3c.gd:262`): its key checks wait five physics frames for a
scene reload and read `current_scene`, which was still null. In an earlier
full run of this stage the same wait missed in its district key check (one
FAIL). Another session was running Godot benches on this machine during part
of those runs. Run alone four times with no other Godot process running:
no FAIL and no SCRIPT ERROR each time. Its keys go through `RestartKeys`, whose
only change is the early return when the arena has a `DebugHangar`, which
neither M1 nor the district has.

## Step 5: frame time while editing with the loop running

`tests/bench_debug_hangar_loop.gd` runs the real hangar scene in a window and
measures as `DevRunOptions`' benches do: vsync off, the time between rendered
frames after 120 warm-up frames, mean, p50, p95 and max (`DevRunOptions._stats`).
For 45 s: edits 3 s apart, three in a row (a turret gun mounted on top, then
taken off, alternately: each builds the copy again and restarts the loop),
then 12 s without edits, in which a loop runs to its end and restarts by
itself; all along the editor's ghost is shown over the vehicle.

`tasklist` showed no other Godot process before and after the run.

```
godot --path . --resolution 1600x900 -s res://tests/bench_debug_hangar_loop.gd
bench: debug hangar, editing with the preview loop running, 120 warm-up frames, 45 s measured, edits 3 s apart, 3 in a row, then 12 s without
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
frame time ms (7689 frames): mean 5.853 | p50 5.483 | p95 8.279 | max 128.423
edits: 9 | new copies (edits and loop ends): 11
slowest frames: 128.4 ms at 9.13 s, 98.4 ms at 21.11 s, 97.7 ms at 39.10 s, 92.9 ms at 42.10 s, 89.2 ms at 24.09 s
```

p95 8.279 ms, under 16.7 ms. The slowest frames are the edits: each builds two
robots in one frame (the workshop's and the copy), about 90 to 130 ms. Loop
restarts, one robot build, are not among the five slowest. Before the
`ModuleView` change, frames of about 1,000 ms were seen at every edit; that
run was made with another session's Godot running and its raw output was not
kept, so the observation is only indicative and no p95 is claimed for it.
The final review fixes below measure the frames around each edit and each
loop end, before and after the change they make.

## Step 6: captures of the loop through the door

Native, in a window at 1600 x 900 (the game's renderer, the workshop's own
camera, panel and markers, in the real scene), by
`tests/capture_debug_hangar_loop.gd`:

```
godot --path . --resolution 1600x900 -s res://tests/capture_debug_hangar_loop.gd -- <worktree>/workspace/2026-12-25_scrap-arena/captures
```

The orbit camera is turned behind the vehicle, low, as in the stage 5 door
capture; the editor points at nothing before each capture.

- `workspace/2026-12-25_scrap-arena/captures/debug-hangar-stage-6-ramp.png`
  (2.33 s into the loop, copy at (0.0, 1.58, -15.4)): through the door, the
  copy at the top of the ramp, seen from behind, the pale ramp slab under it,
  the barriers and the north fence beyond in the haze.
- `debug-hangar-stage-6-turn.png` (4.43 s, copy at (4.2, 0.0, -41.3)): the copy
  small, far up the yard, side on as it turns right in front of the north
  fence.
- `debug-hangar-stage-6-fire.png` (7.63 s, copy at (12.4, 0.0, -43.8)): the
  copy at the right edge of the door, its turret towards the north-east light
  pole; pale puffs of a dust and shard burst at the pole, where the shots hit.
- `debug-hangar-stage-6-after-edit.png` (a turret gun mounted on top, 0.62 s
  of the new loop): the editor's vehicle with the second gun (panel: `Mounted
  Turret gun L1`, firepower 120.0 dmg/s), and through the door the new copy
  with it too, back at the start of the straight.

## Observations and open points

- The loop is seen small through the door from the editor's default and door
  framings: the turn and the fire happen 50 m or more from the camera, in the
  haze. The sprint and the ramp read well; the fire reads by its burst.
- The editor's weapon arc fans (Task 4's markers, 6 m) reach through the door
  and lie over the yard view; with the second gun mounted there are two.
- An edit freezes one frame for about 90 to 130 ms (two robot builds). It is
  well under the p95 constraint but visible as a hitch.
- The loop is made for a car, as the spec says; another base would need its
  own steps.


## Final review fixes

The fixes of the final whole-branch review (one wave, every item), on top of
`cc96b5c`, committed with this section. Commands from
`projects/scrap-arena/game/`, `godot` as above. Before every bench and before
the full suite `tasklist` showed no Godot process; it showed none after each
either, except where said.

### 1. A weapon's fan on a joint that turns

`EditorMarkers._fan` drew the arc in the design pose and ignored the joint the
weapon sits on. Now a weapon mounted on a joint that turns about the vertical
(a rotor, or a hinge whose axis is vertical; never a plate) gets its arc
widened by twice the joint's `yaw_limit_degrees`, a full circle at most
(`EditorMarkers._yaw_reach_degrees`). The vehicle's gun is on
`vehicle_turret`, a rotor with the default 180 degrees, so its fan is a full
circle. `tests/test_debug_hangar_editor.gd`: `_check_the_arc_markers` now
expects the vehicle's turret gun to be a full circle (360 degrees, measured
rim point to rim point by the new `_fan_span`), and the new
`_check_an_arc_on_a_joint` builds three designs with `EditorMarkers` alone:
a turret gun on the hull keeps its own 120 degrees and lies inside its arc,
one on a test rotor turning 30 degrees each way spans 180, one on a test
hinge about a level axis keeps 120.

RED, with the check written and `editor_markers.gd` as at `cc96b5c`
(`godot --headless --path . -s res://tests/test_debug_hangar_editor.gd`, exit 1, the arc lines):

```
PASS  the vehicle has one gun and one fan (1 guns, 1 fans)
PASS  the fan starts at the gun's muzzle, (1.334305, 3.25, -4.43474) through the place (at (1.334305, 3.25, -4.43474))
FAIL  the fan is flat (true) and, the gun on the roof turret (vehicle_turret), a full circle: it fires all round (120.0 degrees)
PASS  the fan is translucent, unshaded and casts no shadow
PASS  a turret gun on the hull has a fan of 120 degrees (120.0)
PASS  and its fan lies inside the gun's own arc
FAIL  a turret gun on a 30 degree rotor has a fan of 180 degrees (120.0)
PASS  a turret gun on a hinge has a fan of 120 degrees (120.0)
PASS  the fan of a weapon facing up is a full circle round its muzzle (37 rim points)
debug hangar editor: FAIL (2 failed)
```

GREEN after the change (full-suite run, the same lines):

```
PASS  the vehicle has one gun and one fan (1 guns, 1 fans)
PASS  the fan starts at the gun's muzzle, (1.334305, 3.25, -4.43474) through the place (at (1.334305, 3.25, -4.43474))
PASS  the fan is flat (true) and, the gun on the roof turret (vehicle_turret), a full circle: it fires all round (360.0 degrees)
PASS  the fan is translucent, unshaded and casts no shadow
PASS  a turret gun on the hull has a fan of 120 degrees (120.0)
PASS  and its fan lies inside the gun's own arc
PASS  a turret gun on a 30 degree rotor has a fan of 180 degrees (180.0)
PASS  a turret gun on a hinge has a fan of 120 degrees (120.0)
PASS  the weapon that cannot be aimed level has no fan, the one facing up has one (1 fans)
PASS  the fan of a weapon facing up is a full circle round its muzzle (37 rim points)
debug hangar editor: PASS
```

Native capture, `tests/capture_debug_hangar_editor.gd` (its own file names,
copied under new ones): `workspace/2026-12-25_scrap-arena/captures/debug-hangar-stage-6-final-editor.png`
shows the vehicle with the turret gun's fan a full disc round the turret, 6 m
across the floor; `debug-hangar-stage-6-final-arcs-above.png`, from above with
a heavy cannon mounted, shows the disc and, inside it, the cannon's own fan.
The disc washes over the whole model from above (see the open points).

### 2. The unmeasured "before" claim

The Step 5 paragraph claimed p95 8.279 ms for a run before the `ModuleView`
change, with no raw output, the same as the after-run to the thousandth. The
claim is removed: the paragraph now keeps only the ~1,000 ms observation,
marked as indicative and without raw output. No bench was re-run for it; item
3 below measures before and after its own change with raw output.

### 3. Stutter hidden by the p95

**(a) Measure.** `tests/bench_debug_hangar_loop.gd` now times the interval
between rendered frames (`RenderingServer.frame_post_draw`, so an edit in one
frame and a copy built in the next fall in different intervals), and records
each edit and each start of the loop again as an event: for each it prints
the frame before, the event's frame (marked `*`) and the two after, and their
worst, then the worst per kind. A loop start up to 3 frames after an edit is
labelled the edit's copy; with the old code the copy is built inside the
edit's frame, so its row repeats the edit's frame as the one before. Same
schedule as Step 5 (45 s, edits 3 s apart, 3 in a row, then 12 s).

A first "before" run was discarded: another session started a Godot bench
(`--bench=500 --bench-frames=12000 --enemies`, at 16:07:09) during it, and
its slowest frames fell away from any event.

Before, `debug_hangar.gd` as at `cc96b5c` (only that file restored, for this
run, then put back; never committed):

```
godot --path . --resolution 1600x900 -s res://tests/bench_debug_hangar_loop.gd
bench: debug hangar, editing with the preview loop running, 120 warm-up frames, 45 s measured, edits 3 s apart, 3 in a row, then 12 s without
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
frame time ms (6352 frames, between rendered frames): mean 7.084 | p50 6.412 | p95 10.735 | max 133.817
edits: 9 | loop starts (edits and loop ends): 10
slowest frames: 133.8 ms at 24.13 s, 133.2 ms at 39.13 s, 121.9 ms at 25.24 s, 102.6 ms at 9.10 s, 94.8 ms at 42.10 s
events (frame times in ms, from 1 before to 2 after, * the event's frame):
  edit                           at   3.09 s: 6.5 *89.2 14.0 6.5 | max 89.2
  edit's copy (built again)      at   3.10 s: 89.2 *14.0 6.5 6.0 | max 89.2
  edit                           at   6.08 s: 6.4 *86.7 13.4 7.4 | max 86.7
  edit's copy (built again)      at   6.10 s: 86.7 *13.4 7.4 5.4 | max 86.7
  edit                           at   9.10 s: 5.0 *102.6 17.2 7.2 | max 102.6
  edit's copy (built again)      at   9.12 s: 102.6 *17.2 7.2 5.6 | max 102.6
  loop end (built again)         at  17.81 s: 6.5 *50.7 9.6 5.4 | max 50.7
  edit                           at  21.09 s: 5.8 *83.1 12.4 6.3 | max 83.1
  edit's copy (built again)      at  21.10 s: 83.1 *12.4 6.3 7.5 | max 83.1
  edit                           at  24.13 s: 5.9 *133.8 23.0 10.2 | max 133.8
  edit's copy (built again)      at  24.16 s: 133.8 *23.0 10.2 10.0 | max 133.8
  edit                           at  27.08 s: 5.5 *82.8 14.6 6.7 | max 82.8
  edit's copy (built again)      at  27.10 s: 82.8 *14.6 6.7 5.3 | max 82.8
  loop end (built again)         at  35.85 s: 36.7 *65.9 15.9 10.4 | max 65.9
  edit                           at  39.13 s: 6.4 *133.2 27.7 12.3 | max 133.2
  edit's copy (built again)      at  39.16 s: 133.2 *27.7 12.3 8.2 | max 133.2
  edit                           at  42.10 s: 6.9 *94.8 15.5 6.4 | max 94.8
  edit's copy (built again)      at  42.11 s: 94.8 *15.5 6.4 6.4 | max 94.8
  edit                           at  45.00 s: 6.2 | max 6.2
worst frame around a edit: 133.8 ms
worst frame around a edit's copy: 133.8 ms
worst frame around a loop end: 65.9 ms
```

**(b) Reduce.** `DebugHangar`:

- At the loop's end a copy that is whole (`RobotBody.is_whole`: alive, every
  module of the design there, every cube at full health, no joint given way)
  is put back, not built again: `put_back_copy` calls the new
  `PlayerRobot.put_back(DebugHangarLevel.COPY_START)` (transform, velocity,
  car handling and wheel motion state, ram clock, knocked-over pieces'
  exceptions, shot count, joints' yaw, wheels' spin and steer, cooldowns,
  each module's view placed again, physics interpolation reset), then clears
  the yard and rebuilds the targets as before (`_clear_yard`, shared with
  `respawn_copy`) and restarts the loop. Any other copy is built again. A
  worn cube counts as not whole: it is painted worn, and a copy put back
  with it would carry it into the next loop.
- An edit no longer builds the copy at once: it notes the frame
  (`Engine.get_process_frames()`), and `_build_edited_copy`, connected to the
  tree's `physics_frame` (so it runs at the start of a tick, before the
  nodes' physics), builds it in the first tick of a later frame. The
  workshop's own robot is built in the edit's frame, the copy in the next.
- `restarts` counts every start of the loop again with a copy at the start;
  checks and the bench read it.

Checks (`tests/test_debug_hangar_loop.gd`): new `_check_a_whole_copy_is_reset`
(a copy moved, turned, moving, its turret turned 1.2 rad, a target worn and a
shot in flight, then the loop taken to its end: the same instance, at the
start, turret at 0, loop from the sprint, no shot left, targets whole) and
`_check_a_damaged_copy_is_built_again` (a module lost; a cube at half health:
a new instance, whole, at the start). Review Focus 1 now waits for the copy
to be built (at most a few physics frames) and checks it was not built in the
edit's frame; Review Focus 5 waits the same way after its edit; `_follow_loop`
detects the restart by `restarts`, since a put-back copy is the same robot.

RED, the checks written and `debug_hangar.gd` as at `cc96b5c` (`restarts`
read through a fallback of -1 for this run only; `godot --headless --path . -s res://tests/test_debug_hangar_loop.gd`,
exit 1; the script errors are `_follow_loop` reading the copy the old code
freed). The damaged-copy checks pass here, as they should: the old code
builds every copy again. The edit-frame check fails on both counts with the
old code (the copy is built inside `place_selected`, so the old one is gone
straight after it), the "10 physics frames" coming from the -1 fallback:

```
SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'previously freed'.
SCRIPT ERROR: Invalid access to property or key 'distance' on a base object of type 'Dictionary'.
FAIL  a whole copy at the loop's end is the same robot after it (false), with all its modules (10)
SCRIPT ERROR: Invalid type in function '_from_start' in base 'GDScript'. The Object-derived class of argument 1 (previously freed) is not a subclass of the expected argument class.
PASS  a copy with a module lost at the loop's end (9 modules) is built again, whole (10 of 10) at the start
PASS  a copy with a cube worn at the loop's end (10 modules) is built again, whole (10 of 10) at the start
FAIL  the copy is not built again in the edit's frame (frame 1882) but in a later one, 10 physics frames on (frame 1893)
FAIL  the new copy has the new module (11 of 11) and starts the loop from the start (0.11 m from the start, loop at 0.17 s)
SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'previously freed'.
SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'previously freed'.
SCRIPT ERROR: Invalid access to property or key 'seconds' on a base object of type 'Dictionary'.
debug hangar loop: FAIL (3 failed)
```

GREEN (full-suite run, the lines of the changed and new checks):

```
PASS  with a copy at the yard start, driven by the loop ((0.0, 0.001562, 2.998055), put back)
PASS  a whole copy at the loop's end is the same robot after it (true), with all its modules (10)
PASS  put back at the yard start (0.00 m from it), facing as it starts, at rest (0.12 m/s) and its turret as designed (0.00 rad)
PASS  and the loop starts again from the sprint (0.00 s), no shot left and every target whole ({ "pieces": 17, "worn": 0 })
PASS  a copy with a module lost at the loop's end (9 modules) is built again, whole (10 of 10) at the start
PASS  a copy with a cube worn at the loop's end (10 modules) is built again, whole (10 of 10) at the start
PASS  the copy is not built again in the edit's frame (frame 1840) but in a later one, 1 physics frames on (frame 1841)
PASS  once the copy is built again, nothing of the old copy is left ({ "fragments": 0, "debris": 0, "projectiles": 0, "effects": 0 })
PASS  the new copy has the new module (11 of 11) and starts the loop from the start (0.00 m from the start, loop at 0.00 s)
PASS  the copy carries every add-on that fits at level 3 (mounted glacis, heavy_cannon, vehicle_ram, vehicle_turret, turret, vehicle_gun, turret_ring; add-on levels [3, 3, 3, 3, 3, 3, 3, 3, 3, 3])
PASS  two loops of the heavy design start again on time (8.77 s, 8.77 s)
debug hangar loop: PASS
```

After, two runs:

```
godot --path . --resolution 1600x900 -s res://tests/bench_debug_hangar_loop.gd
bench: debug hangar, editing with the preview loop running, 120 warm-up frames, 45 s measured, edits 3 s apart, 3 in a row, then 12 s without
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
frame time ms (6286 frames, between rendered frames): mean 7.159 | p50 6.239 | p95 10.676 | max 156.489
edits: 9 | loop starts (edits and loop ends): 10
slowest frames: 156.5 ms at 28.52 s, 134.2 ms at 31.92 s, 132.5 ms at 27.87 s, 117.0 ms at 24.65 s, 113.1 ms at 34.85 s
events (frame times in ms, from 1 before to 2 after, * the event's frame):
  edit                           at   3.07 s: 7.0 *73.2 74.1 14.0 | max 74.1
  edit's copy (built again)      at   3.15 s: 73.2 *74.1 14.0 8.0 | max 74.1
  edit                           at   6.05 s: 4.9 *47.8 43.0 8.5 | max 47.8
  edit's copy (built again)      at   6.09 s: 47.8 *43.0 8.5 10.8 | max 47.8
  edit                           at   9.05 s: 5.3 *49.5 45.9 10.1 | max 49.5
  edit's copy (built again)      at   9.10 s: 49.5 *45.9 10.1 8.6 | max 49.5
  loop end (reset)               at  17.78 s: 6.5 *10.3 5.7 6.9 | max 10.3
  edit                           at  21.07 s: 6.5 *66.6 65.4 16.6 | max 66.6
  edit's copy (built again)      at  21.13 s: 66.6 *65.4 16.6 13.5 | max 66.6
  edit                           at  24.07 s: 5.7 *65.3 58.4 7.1 | max 65.3
  edit's copy (built again)      at  24.13 s: 65.3 *58.4 7.1 5.8 | max 65.3
  edit                           at  27.11 s: 4.3 *111.2 56.0 14.6 | max 111.2
  edit's copy (built again)      at  27.17 s: 111.2 *56.0 14.6 5.4 | max 111.2
  loop end (reset)               at  35.96 s: 58.4 *34.4 12.9 24.0 | max 58.4
  edit                           at  39.06 s: 5.3 *62.1 50.8 9.0 | max 62.1
  edit's copy (built again)      at  39.11 s: 62.1 *50.8 9.0 6.8 | max 62.1
  edit                           at  42.04 s: 4.5 *45.3 42.7 11.1 | max 45.3
  edit's copy (built again)      at  42.09 s: 45.3 *42.7 11.1 6.7 | max 45.3
  edit                           at  45.00 s: 8.3 | max 8.3
worst frame around a edit: 111.2 ms
worst frame around a edit's copy: 111.2 ms
worst frame around a loop end: 58.4 ms
```

```
bench: debug hangar, editing with the preview loop running, 120 warm-up frames, 45 s measured, edits 3 s apart, 3 in a row, then 12 s without
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
frame time ms (6856 frames, between rendered frames): mean 6.564 | p50 5.964 | p95 9.560 | max 145.359
edits: 9 | loop starts (edits and loop ends): 10
slowest frames: 145.4 ms at 9.15 s, 131.1 ms at 10.28 s, 85.2 ms at 27.50 s, 77.5 ms at 9.22 s, 76.8 ms at 6.08 s
events (frame times in ms, from 1 before to 2 after, * the event's frame):
  edit                           at   3.05 s: 6.4 *48.9 43.7 9.0 | max 48.9
  edit's copy (built again)      at   3.09 s: 48.9 *43.7 9.0 4.3 | max 48.9
  edit                           at   6.08 s: 7.6 *76.8 72.9 15.3 | max 76.8
  edit's copy (built again)      at   6.15 s: 76.8 *72.9 15.3 10.3 | max 76.8
  edit                           at   9.15 s: 11.4 *145.4 77.5 17.0 | max 145.4
  edit's copy (built again)      at   9.22 s: 145.4 *77.5 17.0 10.4 | max 145.4
  loop end (reset)               at  17.79 s: 6.7 *10.6 7.3 7.0 | max 10.6
  edit                           at  21.06 s: 7.5 *54.0 49.8 8.5 | max 54.0
  edit's copy (built again)      at  21.11 s: 54.0 *49.8 8.5 6.7 | max 54.0
  edit                           at  24.05 s: 8.1 *58.6 47.6 8.5 | max 58.6
  edit's copy (built again)      at  24.10 s: 58.6 *47.6 8.5 7.6 | max 58.6
  edit                           at  27.05 s: 4.4 *44.0 46.7 9.9 | max 46.7
  edit's copy (built again)      at  27.09 s: 44.0 *46.7 9.9 6.0 | max 46.7
  loop end (reset)               at  35.77 s: 5.6 *8.0 4.7 7.4 | max 8.0
  edit                           at  39.05 s: 7.0 *50.7 54.4 12.5 | max 54.4
  edit's copy (built again)      at  39.11 s: 50.7 *54.4 12.5 5.9 | max 54.4
  edit                           at  42.04 s: 4.3 *42.9 43.5 8.8 | max 43.5
  edit's copy (built again)      at  42.09 s: 42.9 *43.5 8.8 6.5 | max 43.5
  edit                           at  45.00 s: 5.6 | max 5.6
worst frame around a edit: 145.4 ms
worst frame around a edit's copy: 145.4 ms
worst frame around a loop end: 10.6 ms
```

| | before | after, run 1 | after, run 2 |
|---|---|---|---|
| p95 | 10.735 ms | 10.676 ms | 9.560 ms |
| worst frame around a loop end | 65.9 ms (50.7 at the other) | 58.4 ms (the frame before; 34.4 the event's, 10.3 at the other) | 10.6 ms (8.0 at the other) |
| worst frame around an edit | 133.8 ms | 111.2 ms | 145.4 ms |
| an edit's frames, typical | one of 83 to 134 ms | two of 43 to 75 ms | two of 43 to 77 ms |

The loop end is no longer a hitch when the copy is whole, as it is after
every loop of the vehicle: about 8 to 11 ms against 48 to 66, the one 58.4
being the frame before the reset at 35.96 s in run 1. An edit is split in
two frames of roughly half the old one; the worst edit frame did not come
down reliably (111 and 145 ms against 134), because the editor's own frame,
which builds the workshop's robot, its ghost, markers and stats, is itself
45 to 145 ms. Both p95 stay under 16.7 ms. Frames of 85 to 156 ms that are
not at any event remain in both before and after runs (in "after, run 1" at
24.65, 27.87, 28.52, 31.92 and 34.85 s, during loops); they are not caused by
this change and were not investigated here.

### 4. Two decimals for the centre of mass height

`Workshop.STATS` carries the decimals of each stat; the centre of mass height
has two (`1.59 m → 1.64 m`), the others one. This is the panel's stats block,
shown in the hangar and between waves alike. The stats-block check of
`tests/test_debug_hangar_editor.gd` now expects `%.2f m`:

```
PASS  in the hangar, with nothing shown, the panel has the five stats lines with the design's numbers and no arrow: ["   Mass: 320.0 kg", "   Top speed: 14.0 m/s", "   Acceleration: 7.0 m/s²", "   Centre of mass height: 1.59 m", "   Firepower: 50.0 dmg/s"]
PASS  in the hangar, with a gun that fits shown, each stat reads "now → with it": ["   Mass: 320.0 kg → 327.5 kg", "   Top speed: 14.0 m/s → 14.0 m/s", "   Acceleration: 7.0 m/s² → 7.0 m/s²", "   Centre of mass height: 1.59 m → 1.64 m", "   Firepower: 50.0 dmg/s → 120.0 dmg/s"]
PASS  between waves, with nothing shown, the panel has the five stats lines with the design's numbers and no arrow: ["   Mass: 320.0 kg", "   Top speed: 14.0 m/s", "   Acceleration: 7.0 m/s²", "   Centre of mass height: 1.59 m", "   Firepower: 50.0 dmg/s"]
PASS  between waves, with a gun that fits shown, each stat reads "now → with it": ["   Mass: 320.0 kg → 327.5 kg", "   Top speed: 14.0 m/s → 14.0 m/s", "   Acceleration: 7.0 m/s² → 7.0 m/s²", "   Centre of mass height: 1.59 m → 1.64 m", "   Firepower: 50.0 dmg/s → 120.0 dmg/s"]
```

### 5. The plan's file name

`docs/scrap-arena/debug-hangar-plan.md`, Tasks 5 and 6: `scripts/debug_hangar/hangar.gd`
is now `scripts/debug_hangar/debug_hangar.gd`, the file there is.

### 6. The physics-interpolation warning

`DebugHangar._ready` sets `workshop.camera.physics_interpolation_mode =
Node.PHYSICS_INTERPOLATION_MODE_OFF`; the M1 workshop is untouched. Lines
holding `Physics interpolation` in each hangar test's output, before the change
(with items 1 and 4 in):

```
test_debug_hangar_controls: 0
test_debug_hangar_editor: 0
test_debug_hangar_loop: 3
test_debug_hangar_rules: 0
test_debug_hangar_scene: 0
test_debug_hangar_stats: 0
WARNING: [Physics interpolation] Interpolated Camera3D triggered from outside physics process: "/root/Arena/DebugHangar/Workshop/WorkshopCamera" (possibly benign).
```

After (full-suite run):

```
test_debug_hangar_controls: 0
test_debug_hangar_editor: 0
test_debug_hangar_loop: 0
test_debug_hangar_rules: 0
test_debug_hangar_scene: 0
test_debug_hangar_stats: 0
```

The windowed bench still prints `MultiMesh interpolation is being triggered
from outside physics process` from the workshop's ghost (`Workshop._show_ghost`,
moved from `_process` by `hover_screen`), before and after alike (3 lines
each); the item named the camera only, so the ghost is left as it is.

### 7, 8, 9. Test hygiene

- `tests/test_debug_hangar_editor.gd`: the dead helper `_mount_somewhere` and
  the stray blank line before `_fans` are gone.
- The two checks that register test module types in the global catalogue,
  `_check_an_arc_on_a_joint` and `_check_an_arc_all_round_and_none`, are the
  last entries of `CHECKS`, with a comment saying why.
- `tests/test_debug_hangar_scene.gd`: a comment says the W half of the
  editing-keys check is weak (W is forward, as the sprint is) and points to
  the A check, `_check_the_editor_keys` in `tests/test_debug_hangar_loop.gd`.

### Open points

- The vehicle's turret gun now has a full disc, 6 m in radius, round its
  muzzle: true to where it can fire, but from above it lies over the whole
  model and the yard view through the door (see
  `debug-hangar-stage-6-final-arcs-above.png`). A ring, or a shorter radius
  for a full circle, would read better; left for the owner's review.
- An edit is still a visible hitch: two frames of about 45 to 75 ms where
  there was one of 83 to 134, with a worst of 111 and 145 ms in the after
  runs. The editor's own frame (its robot, ghost, markers and stats) is the
  larger half; making it cheaper is beyond these fixes.
- Hitches of 85 to 156 ms not tied to an edit or a loop end show in every
  run, before and after; not investigated.

### The full suite

Every `tests/test_*.gd`, one after the other, headless, once before the
commit, no other Godot process running before or after:

```
test_debug_hangar_controls exit=0 pass=15 fail=0 script_errors=0
test_debug_hangar_editor exit=0 pass=63 fail=0 script_errors=0
test_debug_hangar_loop exit=0 pass=30 fail=0 script_errors=0
test_debug_hangar_rules exit=0 pass=16 fail=0 script_errors=0
test_debug_hangar_scene exit=0 pass=32 fail=0 script_errors=0
test_debug_hangar_stats exit=0 pass=65 fail=0 script_errors=0
test_m2_stage1 exit=0 pass=22 fail=0 script_errors=0
test_m2_stage2 exit=0 pass=24 fail=0 script_errors=0
test_m2_stage3 exit=0 pass=19 fail=0 script_errors=0
test_m2_stage3b exit=0 pass=20 fail=0 script_errors=0
test_m2_stage3c exit=0 pass=31 fail=0 script_errors=0
test_m2_stage4 exit=0 pass=24 fail=0 script_errors=0
test_m2_stage4b exit=0 pass=19 fail=0 script_errors=0
test_m2_stage5 exit=0 pass=18 fail=0 script_errors=0
test_m2_stage6 exit=0 pass=16 fail=0 script_errors=0
test_mount_bench exit=0 pass=16 fail=0 script_errors=0
test_stage1 exit=0 pass=10 fail=0 script_errors=0
test_stage2 exit=0 pass=26 fail=0 script_errors=0
test_stage2b exit=0 pass=16 fail=0 script_errors=0
test_stage2c exit=0 pass=26 fail=0 script_errors=0
test_stage2d exit=0 pass=13 fail=0 script_errors=0
test_stage3 exit=0 pass=19 fail=0 script_errors=0
test_stage4 exit=0 pass=31 fail=0 script_errors=0
test_stage5 exit=0 pass=47 fail=0 script_errors=0
test_stage6 exit=0 pass=29 fail=0 script_errors=0
```
