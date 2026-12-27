# Debug hangar stage 5 evidence: the hangar and the driven test

Date: 2026-12-27. Machine: Windows 11 Pro, NVIDIA GeForce RTX 4070. Engine:
Godot 4.8.stable.official.6b1d9928d, Vulkan 1.4 Forward+ (captures), headless
(tests). Source revision: `c4ff828` plus the changes of this stage, committed as
the commit that holds this file.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`. Every result is an agent check; none is
the owner's acceptance.

## What the stage adds

Task 5 of `docs/scrap-arena/debug-hangar-plan.md` (paths as renamed by the
controller: `scripts/debug_hangar/debug_hangar.gd`, class `DebugHangar`):

- `Arena.level` takes `"debug_hangar"`; `scenes/debug_hangar.tscn` is an
  `Arena` with that level. In it the arena builds `DebugHangarLevel`, makes a
  `DebugHangar` and spawns its player from the hangar's design (a deep
  duplicate). The other changes to `scripts/arena.gd`: `enemies_on` needs the
  layout to have waves (both other levels have them, so M1 and M2 are
  unchanged); a destroyed player ends nothing while there is a `DebugHangar`
  (no end screen); `replace_player(design, at)` frees the player at once and
  spawns another; the redirect for `--debug-hangar` at the top of `_ready`.
- `DebugHangarLevel` (`scripts/levels/debug_hangar_level.gd`): the district's
  environment and materials (`DistrictLevel.build_environment`, `Look`), and
  with the district's own builders (`DistrictLevel._building`, `_standing`,
  `_fence`, `_static_box`):
  - the hangar, 20 m by 20 m inside (`HANGAR`), walls of kit concrete walls
    and concrete pillars (a `Building`), no roof so the orbit camera can look
    down, a 10 m door in the north wall;
  - a concrete platform (8 m by 8 m, 0.3 m high) in its middle: the editor's
    vehicle stands at `PLATFORM`, facing the door;
  - the yard to the north, darker asphalt; the copy starts at `COPY_START`,
    3 m north of the door, facing north down the loop's straight;
  - a concrete ramp on the straight (6 m by 8 m, 12 degrees, foot at z -10,
    north edge 1.7 m up);
  - light props as targets: two barriers beside the straight past the ramp, a
    fence line on each side of the yard and one across its north end, a light
    pole at each corner of the yard;
  - concrete perimeter walls. No waves, enemies or dummy.
- `DebugHangar` (`scripts/debug_hangar/debug_hangar.gd`, `Node`): the sandbox
  `Workshop` on the platform (outlines added to its camera) and the copy, the
  arena's player. While editing the copy has idle `RobotControls`, the arena's
  camera rig is disabled and not current, the fight HUD is hidden, and every
  `design_changed` builds the copy again. `start_test()` / `end_test()` /
  `testing`, toggled by T: the copy is built again at the yard start from
  `design.duplicate(true)`, salvage it dropped is freed, `controls = null` in
  the test and idle controls after it; the workshop is disabled and its HUD
  hidden in the test, and comes back with its camera current, as left. Mouse:
  captured in the test (when not headless and the rig would capture), visible
  in the editor.
- Save: `DebugHangar.SAVE_PATH` (`user://debug_hangar_design.tres`) and
  `static var save_path`, which the checks point elsewhere. The hangar starts
  from the save when it builds (a `RobotDesign` with modules, every type in the
  catalogue, none overlapping, a core), otherwise from `vehicle.tres` with a
  warning. Enter (the workshop's `finished`) saves a deep duplicate, makes it
  the cached resource of that path (`take_over_path`, so a design loaded from
  there before is not served instead), sets `Arena.player_design_path` and
  changes to the district, deferred (the change takes the hangar out of the tree
  at once, while the workshop is still handling the key).
- `InputActions.TEST_DRIVE = &"test_drive"`, key T.
- `DevRunOptions`: `--debug-hangar`, documented in its header;
  `open_debug_hangar(tree)` sends the first arena of the run to the hangar
  scene (deferred change) and that arena stops building. It does not make the
  options non-null, so the run is otherwise a normal one. Leaving the hangar
  with Enter starts the district without going back to the hangar.
- The hangar prints one line when it starts:
  `Debug hangar: editing <name> from <path>, saved to <path> on Enter`.

## Step 2: the test written first fails

`tests/test_debug_hangar_scene.gd` written before the code:

```
godot --headless --path . -s res://tests/test_debug_hangar_scene.gd
SCRIPT ERROR: Parse Error: Cannot find member "TEST_DRIVE" in base "InputActions".
SCRIPT ERROR: Parse Error: Could not find type "DebugHangar" in the current scope.
ERROR: Failed to load script "res://tests/test_debug_hangar_scene.gd" with error "Parse error".
exit 1
```

## Step 4: the new test passes

The output as printed, with nothing left out. Two kinds of line besides the
checks are expected: each hangar the checks start prints its start line
(`Debug hangar: editing …`), and the two checks of a save that does not build
(a module type the catalogue lacks, an empty file) each print the hangar's
warning `The debug hangar's save … does not build; starting from
res://data/robots/vehicle.tres`, with Godot's backtrace of it. Both are what
those checks look for, not faults. (This block was first given with those
lines left out; it was rerun at `e65c0bb` in Task 6 to give it whole.)

```
godot --headless --path . -s res://tests/test_debug_hangar_scene.gd
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

PASS  the test_drive action is bound to T (keys: ["T"])
PASS  the hangar's save is user://debug_hangar_design.tres (user://debug_hangar_design.tres)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_scene_design.tres on Enter
PASS  scenes/debug_hangar.tscn is an arena in the debug_hangar level with a DebugHangar (DebugHangar:<Node#108934467622>)
PASS  the hangar has a sandbox workshop whose camera is current, not testing
PASS  with no save the copy and the workshop have the vehicle's design, each its own (10 modules)
PASS  while editing the copy has idle controls and the arena's camera rig is off and not current
PASS  the workshop stands on the platform ((0.0, 0.35, 20.0)) and the copy at the yard start ((0.0, 0.001, 3.0))
PASS  the platform is inside the hangar and the yard start outside it
PASS  no waves, no enemies, no dummy, no wave banner and no end screen
PASS  the yard has its ramp and breakable light props (17 light pieces)
PASS  while editing, W held for 1 s leaves the copy where it is (moved 0.000 m)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_scene_design.tres on Enter
PASS  start_test: testing, the arena's camera is current and follows the copy, which has no controls
PASS  start_test: the workshop stops processing and hides its HUD
PASS  in the test W held for 1 s drives the copy 3.56 m ahead (more than 2.0)
PASS  end_test: the workshop's camera is current again, it processes and shows its HUD
PASS  end_test: a new copy stands at the yard start with idle controls ((0.0, 0.041833, 3.0))
PASS  T starts the test and T again ends it
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_scene_design.tres on Enter
PASS  in the test the copy loses its gun (1 modules gone)
PASS  after end_test the workshop's design and the robot it shows have every module (10 of 10)
PASS  and so does the new copy (10 of 10)
Debug hangar: editing Vehicle from user://test_debug_hangar_scene_design.tres, saved to user://test_debug_hangar_scene_design.tres on Enter
PASS  with a save that builds, the workshop and the copy start from it (9 modules)
WARNING: The debug hangar's save user://test_debug_hangar_scene_design.tres does not build; starting from res://data/robots/vehicle.tres
   at: push_warning (core/variant/variant_utility.cpp:1034)
   GDScript backtrace (most recent call first):
       [0] load_design (res://scripts/debug_hangar/debug_hangar.gd:82)
       [1] _init (res://scripts/debug_hangar/debug_hangar.gd:46)
       [2] _ready (res://scripts/arena.gd:222)
       [3] _hangar (res://tests/test_debug_hangar_scene.gd:345)
       [4] _check_a_broken_save (res://tests/test_debug_hangar_scene.gd:220)
       [5] _run (res://tests/test_debug_hangar_scene.gd:53)
       [6] _check_the_save_is_used (res://tests/test_debug_hangar_scene.gd:210)
       [7] _physics_frames (res://tests/test_debug_hangar_scene.gd:379)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_scene_design.tres on Enter
PASS  with a save naming an unknown module type, the hangar starts from the vehicle
WARNING: The debug hangar's save user://test_debug_hangar_scene_design.tres does not build; starting from res://data/robots/vehicle.tres
   at: push_warning (core/variant/variant_utility.cpp:1034)
   GDScript backtrace (most recent call first):
       [0] load_design (res://scripts/debug_hangar/debug_hangar.gd:82)
       [1] _init (res://scripts/debug_hangar/debug_hangar.gd:46)
       [2] _ready (res://scripts/arena.gd:222)
       [3] _hangar (res://tests/test_debug_hangar_scene.gd:345)
       [4] _check_a_broken_save (res://tests/test_debug_hangar_scene.gd:226)
       [5] _physics_frames (res://tests/test_debug_hangar_scene.gd:379)
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_scene_design.tres on Enter
PASS  with an empty save file, the hangar starts from the vehicle
Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://test_debug_hangar_scene_design.tres on Enter
PASS  the gun comes off in the editor () and the copy in the yard is built again without it
PASS  Enter writes the edited design to the save (9 modules)
PASS  and starts the district with the save as the player's design (user://test_debug_hangar_scene_design.tres)
PASS  the district's player has the saved design's modules (9)
PASS  res://scenes/district.tscn builds no DebugHangar
PASS  pressing every action in the district, T's included, brings no DebugHangar and leaves the district running (move_forward, move_back, move_left, move_right, fire, release_mouse, restart, choose_design_1, choose_design_2, choose_design_3, choose_design_4, continue, previous_part, next_part, turn_part, upgrade, scrap, test_drive)
PASS  res://scenes/arena.tscn builds no DebugHangar
PASS  the game started with -- --debug-hangar starts the debug hangar (Debug hangar: editing Vehicle from res://data/robots/vehicle.tres, saved to user://debug_hangar_design.tres on Enter)
PASS  the game started without it does not
debug hangar scene: PASS
exit 0
```

The first green run had one `SCRIPT ERROR` (the workshop calling
`get_viewport()` after Enter, the scene change having taken it out of the tree):
the change is now deferred, and the run above has no error. The check that
presses every action in the district runs it as the current scene, so R and the
design keys really restart it.

The check of `-- --debug-hangar` starts the game twice in a child process
(`--headless --quit-after 120`), with and without the option, and looks for the
hangar's start line. That child reads, and does not write, the real
`user://debug_hangar_design.tres`; every other check uses
`user://test_debug_hangar_scene_design.tres`, deleted at the start and the end.

## The full suite

Every `tests/test_*.gd`, one after the other, headless:

```
test_debug_hangar_controls exit=0 pass=15 fail=0 errors=0
test_debug_hangar_editor exit=0 pass=58 fail=0 errors=0
test_debug_hangar_rules exit=0 pass=16 fail=0 errors=0
test_debug_hangar_scene exit=0 pass=32 fail=0 errors=0
test_debug_hangar_stats exit=0 pass=65 fail=0 errors=0
test_m2_stage1 exit=0 pass=22 fail=0 errors=0
test_m2_stage2 exit=0 pass=24 fail=0 errors=0
test_m2_stage3 exit=0 pass=19 fail=0 errors=0
test_m2_stage3b exit=0 pass=20 fail=0 errors=0
test_m2_stage3c exit=0 pass=31 fail=0 errors=0
test_m2_stage4 exit=0 pass=24 fail=0 errors=0
test_m2_stage4b exit=0 pass=19 fail=0 errors=0
test_m2_stage5 exit=0 pass=18 fail=0 errors=0
test_m2_stage6 exit=0 pass=16 fail=0 errors=0
test_mount_bench exit=0 pass=16 fail=0 errors=0
test_stage1 exit=0 pass=10 fail=0 errors=0
test_stage2 exit=0 pass=26 fail=0 errors=0
test_stage2b exit=0 pass=16 fail=0 errors=0
test_stage2c exit=0 pass=26 fail=0 errors=0
test_stage2d exit=0 pass=13 fail=0 errors=0
test_stage3 exit=0 pass=19 fail=0 errors=0
test_stage4 exit=0 pass=31 fail=0 errors=0
test_stage5 exit=0 pass=47 fail=0 errors=0
test_stage6 exit=0 pass=29 fail=0 errors=0
```

## Captures

Native, with a window at 1600 x 900 (the game's renderer, cameras, panel and
HUD, in the real scene), by `tests/capture_debug_hangar_scene.gd` (not part of
the suite):

```
godot --path . --resolution 1600x900 -s res://tests/capture_debug_hangar_scene.gd -- <worktree>/workspace/2026-12-25_scrap-arena/captures
```

The hangar starts from the vehicle (the save is pointed at a file that does not
exist), the editor points at nothing before each editor capture (the desktop's
mouse over the window would show a ghost), and the test is driven by the
`move_forward` action.

- `workspace/2026-12-25_scrap-arena/captures/debug-hangar-stage-5-editor.png`:
  the orbit camera's default view. The vehicle on the platform, the concrete
  hangar walls in the cel-shaded look, the panel with the hangar's title,
  catalogue and stats; the yellow centre-of-mass sphere. Through the door, top
  right: the copy waiting in the yard, a fence line and the ramp's edge beyond.
  The gun's arc fan of the editor's vehicle (6 m) reaches through the door and
  over the copy.
- `debug-hangar-stage-5-door.png`: the orbit camera behind the vehicle, low:
  through the door the copy at the yard start, the barriers, the north fence
  line and the light poles, in the haze.
- `debug-hangar-stage-5-test-drive.png`: T pressed, W held 130 physics frames:
  the arena's third-person camera behind the copy, on the ramp (the pale slab
  under it), the fight HUD (hint, status, crosshair) instead of the panel; the
  barriers either side of the straight, the fence lines and the light poles.
- `debug-hangar-stage-5-back.png`: T again: the editor's camera where it was
  left (identical framing to the door capture), the panel back, the copy at the
  yard start again.

## Observations and open points

- Not checked here: frame time (Task 6 measures it with the loop running).
- The gun's arc fan of the editor's vehicle reaches into the yard and lies over
  the copy in the door view. It is the marker as Task 4 made it; Task 6, whose
  loop is seen through the door, may want it shorter or the copy elsewhere.
- Debris the copy drops is freed when it is built again; fragments of broken
  light props and projectiles are not (Review Focus 1 and 2 are Task 6's).
- The hangar's walls are kit pieces and break as the district's do; a wall
  broken in a test stays broken until R restarts the hangar.
