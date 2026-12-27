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
`ModuleView` change the same bench gave p95 8.279 ms but frames of about
1,000 ms at every edit (run with another session's Godot running, so only
indicative).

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
