# Debug hangar stage 4 evidence: the sandbox editor, with stats and markers

Date: 2026-12-27. Machine: Windows 11 Pro, NVIDIA GeForce RTX 4070. Engine:
Godot 4.8.stable.official.6b1d9928d, Vulkan 1.4 Forward+ (captures), headless
(tests). Source revision: `fd7031f` plus the changes of this stage, committed as
the commit that holds this file.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`. Every result is an agent check; none is
the owner's acceptance. The captures are native (the game's renderer, camera
and panel) but of the workshop on a bare floor under a sun: the hangar scene is
Task 5, so there is no hangar to capture yet.

## What the stage adds

Task 4 of `docs/scrap-arena/debug-hangar-plan.md`:

- `Workshop.sandbox` (`scripts/workshop/workshop.gd`), `false` by default, set
  before the workshop is ready. In sandbox mode:
  - the entries are `DebugHangarCatalog.entries()` (`Workshop.mountable_entries()`
    answers them, or the inventory's when not in sandbox; `selected_entry`,
    `choose` and `select` go through it);
  - mounting does not take from the inventory and taking off does not add to
    it, which is not touched at all;
  - U takes the pointed module's level 1, 2, 3 and back to 1, for free, on any
    module, the base's too (the lock is on mounting and taking off);
  - X does nothing (returns 0, changes nothing, not even the panel's message);
  - `DesignRules.check_place` and `check_remove` get `lock_base = true`;
  - the panel's first line is `DEBUG HANGAR: T drives it, Enter leaves.` T and
    Enter are Task 5's; only the text is here.
- `signal Workshop.design_changed(design: RobotDesign)`, emitted once after each
  mount, removal and level change that worked, in both modes, never for a
  refused one. Nothing in the M1 flow listens to it.
- The panel's stats block, in both modes: mass, top speed, acceleration, height
  of the centre of mass and firepower from `DesignStats.of`, as `now` alone, or
  `now → with it` while the module shown fits (the candidate's `reason` is OK).
  The numbers of the design are worked out when the design changes, those with
  the candidate only when the candidate changes (a dictionary compared by
  value), not every frame.
- `EditorMarkers` (`scripts/debug_hangar/editor_markers.gd`, `class_name`,
  `Node3D`): `show_for(design, place)` puts a sphere (`CentreOfMass`) at
  `place * DesignStats.of(design).com` and, for each weapon, a flat translucent
  fan (`Arc<i>`) of its arc from `RobotModule.muzzle_local()`, level with it.
  Unshaded, no shadows, a few meshes. The workshop makes the node in sandbox
  mode only (`Workshop.markers`, null otherwise) and refreshes it from
  `design_changed`.

### Choices the plan left open

- **Fan shape.** The fan spans `type.arc_degrees` centred on the facing, in the
  design pose (a joint at yaw 0), `FAN_RADIUS` (6 m) long, in steps of at most
  `FAN_STEP_DEGREES`. `WeaponArc.contains` decides whether the weapon can fire
  level at all (its horizontal facing, or any horizontal direction for one that
  faces up or down): when it cannot (pitch limits that exclude 0), there is no
  fan. A weapon facing up gets a full circle, as `WeaponArc` gives it every
  horizontal direction.
- **Sphere seen through the hull.** The sphere sits inside the machine, so its
  material has `no_depth_test` (and alpha, so it draws after the opaque pass).
- **The catalogue is windowed on the panel.** The hangar's catalogue is every
  type at three levels; listed whole it would take most of the screen. In
  sandbox mode the panel shows the rows round the selected one (9), with `...`
  where there are more. The inventory list of the M1 workshop is unchanged.
- **The panel is filled in `_ready`.** It was filled only by `_process`. See
  "A flake the stage caused, and its cause" below.
- Sandbox mode still takes an `Inventory` in `Workshop.new`, because the
  constructor is the M1 one; it is not read or written in sandbox mode, which
  the tests show with an inventory that holds a gun and scrap.

## Step 2: the tests written first fail

The test is `tests/test_debug_hangar_editor.gd`. Before any implementation:

```
godot --headless --path . -s res://tests/test_debug_hangar_editor.gd
```

exits with code 1; the script does not load:

```
SCRIPT ERROR: Parse Error: Could not find type "EditorMarkers" in the current scope.
   at: GDScript::reload (res://tests/test_debug_hangar_editor.gd:475)
SCRIPT ERROR: Parse Error: Cannot infer the type of "middle" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Identifier "EditorMarkers" not declared in the current scope.
SCRIPT ERROR: Parse Error: Cannot infer the type of "markers" variable because the value doesn't have a set type.
ERROR: Failed to load script "res://tests/test_debug_hangar_editor.gd" with error "Parse error".
```

(the "Cannot infer" errors follow from the missing class). To see the checks
fail for the behaviour and not only for the missing name, the test was run
again, after `EditorMarkers` and the test's last form existed, against the
`HEAD` revision of `workshop.gd` (a copy of the new file set aside, `git show
HEAD:.../workshop.gd` put in its place, the new file put back after the run):

```
FAIL  _check_the_catalogue_is_selectable ran to its end
FAIL  _check_mounting_uses_nothing_up ran to its end
FAIL  _check_the_base_is_locked ran to its end
FAIL  _check_levels_cycle_for_free ran to its end
FAIL  _check_scrap_does_nothing ran to its end
FAIL  _check_design_changed ran to its end
FAIL  _check_the_panel_title ran to its end
FAIL  _check_the_stats_block ran to its end
FAIL  _check_the_centre_marker ran to its end
FAIL  _check_the_arc_markers ran to its end
PASS  the weapon that cannot be aimed level has no fan, the one facing up has one (1 fans)
PASS  the fan of a weapon facing up is a full circle round its muzzle (37 rim points)
PASS  _check_an_arc_all_round_and_none ran to its end
FAIL  _check_the_workshop_between_waves ran to its end
debug hangar editor: FAIL (11 failed)
```

Exit code 1. Each failing check ends early on a script error
(`Invalid assignment of property or key 'sandbox' ... on a base object of type
'Node3D (Workshop)'`, `Invalid access to property or key 'design' on a base
object of type 'Nil'` and so on, 24 `SCRIPT ERROR` lines): a script error inside
a check ends the check without failing anything, so the test counts the checks
that ran to their end (`_end_of_check`, one `ran to its end` line each) and
fails those that did not. The one check that passes needs no workshop: it drives
`EditorMarkers` alone.

## Step 4: the new test passes

```
godot --headless --path . -s res://tests/test_debug_hangar_editor.gd
```

Exit code 0, no `FAIL` line, closing line `debug hangar editor: PASS`. The
lines that matter for the brief:

```
PASS  every entry of the debug hangar's catalogue can be selected with nothing in the inventory (not selectable: [])
PASS  a turret gun mounts twice in a row (, ) with one in the inventory, the design gains two modules (10 to 12) and the inventory keeps its gun and 5 scrap
PASS  taking off a wheel is refused with "it is part of the base", the design keeps its 10 modules and no wheel is held (answer: "it is part of the base")
PASS  the turret gun, which is not part of the base, comes off and adds nothing to the inventory (answer: "", 9 modules, 1 held)
PASS  U takes the gun's level to 2, 3, 1 and 2 again, each answered with OK ([2, 3, 1, 2], ["", "", "", ""]) and the scrap stays 3
PASS  U on a level 3 module sets level 1, at no cost (level 3, answer "", level 1, scrap 0)
PASS  X does nothing: it gains 0 scrap, the inventory is as it was and nothing changed
PASS  design_changed fires once after a mount (1), a level change (2) and a removal (3), with the design
PASS  design_changed does not fire for a wheel kept on (...), a module mounted where one already is (Cannot mount it here: it overlaps another module), one in thin air (Cannot mount it here: it does not link to the core), nothing to take off, nothing to level or X (0 more)
PASS  the panel's first line in the hangar is "DEBUG HANGAR: T drives it, Enter leaves." (it is "DEBUG HANGAR: T drives it, Enter leaves.")
PASS  in the hangar, with nothing shown, the panel has the five stats lines with the design's numbers and no arrow: ["   Mass: 320.0 kg", "   Top speed: 14.0 m/s", "   Acceleration: 7.0 m/s²", "   Centre of mass height: 1.6 m", "   Firepower: 50.0 dmg/s"]
PASS  in the hangar, with a gun that fits shown, each stat reads "now → with it": ["   Mass: 320.0 kg → 327.5 kg", "   Top speed: 14.0 m/s → 14.0 m/s", "   Acceleration: 7.0 m/s² → 7.0 m/s²", "   Centre of mass height: 1.6 m → 1.6 m", "   Firepower: 50.0 dmg/s → 120.0 dmg/s"]
PASS  in the hangar, a gun shown where it does not fit leaves the stats as "now" (it does not link to the core)
PASS  the marker sphere sits at the centre of mass, (2.961622, 1.589844, -2.056097) through the place (at (2.961622, 1.589844, -2.056097))
PASS  after mounting a ram the marker sits at the new centre of mass (2.885747, 1.73827, -2.167003) (at (2.885747, 1.73827, -2.167003))
PASS  the fan starts at the gun's muzzle, (1.334305, 3.25, -4.43474) through the place (at (1.334305, 3.25, -4.43474))
PASS  the fan is flat (true), lies inside the gun's arc (true) and spans its 120 degrees (120.0)
PASS  a second gun brings a second fan (2)
PASS  and taking it off takes its fan away (1)
PASS  the weapon that cannot be aimed level has no fan, the one facing up has one (1 fans)
PASS  the fan of a weapon facing up is a full circle round its muzzle (37 rim points)
PASS  a workshop between waves has no markers
PASS  its panel is the workshop's (WORKSHOP: wave 2 comes next. Enter starts it.)
PASS  mounting takes the gun out of the inventory (0 left) and design_changed fires once (1)
PASS  an upgrade pays 12 scrap (18 left) and takes the gun to level 2
PASS  a wheel comes off into the inventory, the base is not locked (answer "")
PASS  X turns the selected module into 3 scrap
```

(The whole output, with the lines left out here, is the same run.) The tests
mount a module by scanning the design's faces for the first where the selected
module fits (`_hover_fitting_face`) and driving the workshop through
`hover_face`, `place_selected`, `remove_hovered` and `upgrade_hovered`, as the
stage 5 tests do. The workshop is placed at `Transform3D(Basis(UP, 0.6),
(3, 0, -2))` so that robot space and the world differ.

### What the tests would miss: mutations

Each change made to `scripts/workshop/workshop.gd` for one run of the test,
then undone (the file compared with its copy, byte for byte):

| Mutation | Result |
|---|---|
| mounting takes from the inventory in sandbox mode too | test fails (the held gun is used up) |
| taking off adds to the inventory in sandbox mode too | test fails (the held gun count grows) |
| `check_remove` called without `lock_base` | test fails (the wheel comes off; four checks) |
| no `design_changed` after a level change in sandbox mode | test fails |
| the stats `with it` kept while the candidate is refused | test fails (two checks) |
| markers not refreshed on `design_changed` | test fails (two checks) |
| X works in sandbox mode | test fails |
| a level change costs scrap in sandbox mode | test fails (two checks) |

## The full suite

Every `tests/test_*.gd`, each run as

```
godot --headless --path . -s res://tests/<file>.gd
```

(`tests/capture_debug_hangar_editor.gd` and `tests/check_physics_engine.gd` are
not tests and were not run in the loop). Exit code, `FAIL` and `PASS` lines of
the run that closes this stage:

| Test | Exit code | `PASS` lines | `FAIL` lines | Closing line |
|---|---|---|---|---|
| `test_debug_hangar_controls.gd` | 0 | 15 | 0 | `debug hangar controls: PASS` |
| `test_debug_hangar_editor.gd` | 0 | 58 | 0 | `debug hangar editor: PASS` |
| `test_debug_hangar_rules.gd` | 0 | 16 | 0 | `debug hangar rules: PASS` |
| `test_debug_hangar_stats.gd` | 0 | 65 | 0 | `debug hangar stats: PASS` |
| `test_m2_stage1.gd` | 0 | 22 | 0 | `m2 stage 1: PASS` |
| `test_m2_stage2.gd` | 0 | 24 | 0 | `m2 stage 2: PASS` |
| `test_m2_stage3.gd` | 0 | 19 | 0 | `m2 stage 3: PASS` |
| `test_m2_stage3b.gd` | 0 | 20 | 0 | `m2 stage 3b: PASS` |
| `test_m2_stage3c.gd` | 0 | 31 | 0 | `m2 stage 3c: PASS` |
| `test_m2_stage4.gd` | 0 | 24 | 0 | `m2 stage 4: PASS` |
| `test_m2_stage4b.gd` | 0 | 19 | 0 | `m2 stage 4b: PASS` |
| `test_m2_stage5.gd` | 0 | 18 | 0 | `m2 stage 5: PASS` |
| `test_m2_stage6.gd` | 0 | 16 | 0 | `m2 stage 6: PASS` |
| `test_mount_bench.gd` | 0 | 16 | 0 | `mount bench: PASS` |
| `test_stage1.gd` | 0 | 10 | 0 | `stage 1: PASS` |
| `test_stage2.gd` | 0 | 26 | 0 | `stage 2: PASS` |
| `test_stage2b.gd` | 0 | 16 | 0 | `stage 2b: PASS` |
| `test_stage2c.gd` | 0 | 26 | 0 | `stage 2c: PASS` |
| `test_stage2d.gd` | 0 | 13 | 0 | `stage 2d: PASS` |
| `test_stage3.gd` | 0 | 19 | 0 | `stage 3: PASS` |
| `test_stage4.gd` | 0 | 31 | 0 | `stage 4: PASS` |
| `test_stage5.gd` | 0 | 47 | 0 | `stage 5: PASS` |
| `test_stage6.gd` | 0 | 29 | 0 | `stage 6: PASS` |

No `FAIL` line in any output. The only `ERROR` lines are the two `Unknown module
type 'no_such_module'` that `test_debug_hangar_rules.gd` provokes on purpose.
The run was made on a quiet machine, in one loop: an earlier attempt had two
copies of the loop running at once (a mistake of the way it was started, which
showed as interleaved results; both were stopped and their results discarded),
and another session's windowed bench (`--bench=500`) was running for part of it;
the loop was started again once nothing else was running.

### A flake the stage caused, and its cause

In the first full run, with the stage's code but not yet the `_update_panel()`
call in `_ready`, three tests failed:

- `test_stage6`: `the workshop says the final wave comes next, led by the
  Warlord: ` (an empty heading) and the HUD check after it, once;
- `test_m2_stage1`: `choosing a design in the m1 keeps the m1`;
- `test_m2_stage3c`: `key 1 restarts it with the vehicle (res://data/robots/tank.tres)`.

The last two pass alone three times each straight after (22 and 31 `PASS`, 0
`FAIL`), and are key-press tests that wait on arena restarts across a few
physics frames, the kind `debug-hangar-stage-1.md` records as flaky; they were
not shown to fail on a revision without this stage, so that is a judgement, not
a measurement.

`test_stage6` was a real consequence. It reads the first line of the open
workshop's panel two physics frames after Enter. The panel was filled only by
`Workshop._process`; if the first rendered frame of the workshop took more than
two physics ticks, the test read an empty label. Run alone, twice in three runs
it failed with the stage's code, and six times in six it passed with
`workshop.gd` at `HEAD`: the stage's extra work in `_ready` (the stats of the
design) moved the timing. The fix is in the workshop, not the test: `_ready`
ends with `_update_panel()`, so the panel has its text as soon as the workshop
exists. With it, `test_stage6` passed six times in six, and in the full run
below.

## Captures

`tests/capture_debug_hangar_editor.gd` (not part of the suite; its header says
how to run it) stands a sandbox workshop on a copy of `vehicle.tres` on a bare
floor under a sun, sets its state through `select`, `hover_face` and
`place_selected`, and saves the game viewport at 1600 x 900:

```
godot --path . --resolution 1600x900 -s res://tests/capture_debug_hangar_editor.gd -- <folder>
```

Native captures, in `workspace/2026-12-25_scrap-arena/captures/`, each looked at
before this was written:

| File | What it shows |
|---|---|
| `debug-hangar-stage-4-editor.png` | The vehicle, nothing shown. First line of the panel is the hangar's; the catalogue window (rows round the selected `Heavy cannon L2`, `...` below); `Facing`; `Stats (now):` with the five lines. The yellow sphere is the centre of mass, drawn through the hood; the blue fan is the turret gun's 120 degree arc, from its muzzle, seen low and so thin. |
| `debug-hangar-stage-4-candidate.png` | The heavy cannon shown where it fits (green ghost, on top of the turret gun, which `Pointing at:` names, with `U level 2`). The header reads `Stats (now → with it):` and each line carries both numbers: mass 320.0 kg → 335.0 kg, centre of mass height 1.6 m → 1.7 m, firepower 50.0 dmg/s → 103.2 dmg/s. The arrow renders in the default font. |
| `debug-hangar-stage-4-edited.png` | After mounting it: `Mounted Heavy cannon L2`, stats back to `now` with the new numbers (centre of mass height 1.7 m), the sphere a few pixels from where it was, and a second, narrower fan (the cannon's 16 degrees) from the cannon's muzzle over the first. |
| `debug-hangar-stage-4-above.png` | The same machine from above: both fans from their muzzles, the narrow one inside the wide one; the sphere over the turret ring. |
| `debug-hangar-stage-4-side.png` | The same from the side, nearly level: the sphere just under the cabin windows, and both fans seen edge on at the height of their muzzles. |
| `debug-hangar-stage-4-refused.png` | The cannon pointed at the top of a wheel, where it would sit inside the chassis: `Does not fit here: it overlaps another module`, the stats as `now`. The red ghost is not visible: it lies inside the chassis, behind the depth test. |

What the captures do not settle: how the panel and the markers look in the
hangar scene, under its look and light (Task 5), and whether the fan radius and
the sphere's size read well from the orbit camera's farther distances. The fans
float at muzzle height, so from the workshop's default angle they are thin.

The camera is the workshop's own orbit camera; `above` and `side` set its yaw
and pitch as A and W would. The captures were first taken a few frames after
setting the state, counted in physics frames; two of them (`above`, `side`)
then showed the camera a step behind, so the helper now waits on rendered
frames.

## Not done here

- The preview, the hangar scene and the keys T and Enter are Tasks 5 and 6.
  `Workshop` never copies the design it is given: a sandbox workshop edits the
  `RobotDesign` it holds in place (`entry["level"]` too), and a resource loaded
  from `res://` is shared by the whole session, so Task 5 passes it a copy, as
  the tests and the capture helper do.
- No frame-time measurement: the budget of the plan is for the hangar with the
  loop running, and neither exists yet. What the stage does per frame: nothing
  new but the panel's text (the stats are cached between changes).
- Final acceptance of how the panel and markers look is the owner's.
