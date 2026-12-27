# Scrap Arena debug hangar: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a debug hangar, not reachable in normal play, where the player edits the four-wheeled vehicle in 3D,
sees each edit as before/after stats and markers on the model, watches a copy
drive a loop in the yard outside, and can drive that copy themselves.

**Architecture:**
- The hangar is a third level of `Arena` (`level = "debug_hangar"`), built by a new
  `DebugHangarLevel`, so projectiles, effects, the structure kit and the camera rig
  come as they are. It has no waves and no enemies.
- The arena's player robot is the **copy** in the yard. A new `RobotControls`
  object lets it be driven by a script (the preview loop) instead of global
  input; with no controls it reads input as today (the driven test).
- The editor is the M1 `Workshop` in a **sandbox** mode: the whole add-on
  catalogue at every level, no scrap, the base locked. A new `DesignStats`
  computes the numbers the panel compares.

**Tech stack:** Godot 4.8 (GDScript, Jolt).

**Spec:** `docs/scrap-arena/debug-hangar-design.md` (approved by the owner
2026-12-27).

Commands run from `projects/scrap-arena/game/`; `godot` stands for
`Godot_v4.8-stable_win64_console.exe`. Every test is a `SceneTree` script, as
the existing ones (`tests/test_m2_stage6.gd`): one `PASS`/`FAIL` line per
check through `_expect(condition, description)`, exit code 0 only when all
pass, run with `godot --headless --path . -s res://tests/<file>.gd`.

## Global Constraints

- **Engine.** Godot 4.8, GDScript, Jolt. Robots stay character bodies.
- **M1 and M2 keep working.** Every existing test in `tests/` keeps passing,
  unchanged. The M1 workshop between waves behaves as before: sandbox mode
  and the base lock apply only in the hangar.
- **The preview is the game.** The copy uses `PlayerRobot`'s handling,
  weapons, ramming and damage; nothing is mocked up for the loop.
- **Frame time.** p95 under 16.7 ms at 1600 x 900 on the development machine
  while editing with the loop running.
- **The cel-shaded look** applies to the hangar and the yard (`Look`, as the
  district uses it).
- **Repository content in English. No volatile totals in prose.**
- **Branch.** Work on `feature/scrap-arena-debug-hangar`, created from
  `concept/scrap-arena`, and merge back into `concept/scrap-arena`.
- **Commits.** `git add -- projects/scrap-arena docs/scrap-arena workspace/2026-12-25_scrap-arena`,
  then `git commit -- <same paths>`. The owner keeps unrelated entries
  staged: a plain `git commit` is never used. `workspace/workspace.json` and
  the owner's edits to `THIRD_PARTY_NOTICES.md` are never committed.
- **Every task closes the same way:** evidence in
  `projects/scrap-arena/evidence/debug-hangar-stage-<n>.md` (commands, raw
  results; for tasks with something to see, native captures made with the
  `gameplay-visual-review` skill in
  `workspace/2026-12-25_scrap-arena/captures/debug-hangar-stage-<n>-*.png`), a
  **Result** line under the task in this plan, a commit.

## Review Focus

Implied by the spec, not exercised by a feature test. Each has its test in
the task named.

1. **An edit while the copy is mid-loop** (in the air off the ramp, or with
   fragments flying): the old copy goes entirely (no fragment, debris or
   projectile of it left) and the new one starts the loop from the start.
   Test in Task 6.
2. **Targets broken by the loop** are whole again at each loop restart and
   when the driven test starts, so the preview always shows the same scene.
   Test in Task 6.
3. **Damage in the driven test never reaches the design**: after a test in
   which the copy lost modules, the editor shows the design whole, and so
   does the next copy. Test in Task 5.
4. **A saved design that no longer loads** (a module type missing from the
   catalogue, an empty or corrupt file): the hangar starts from
   `res://data/robots/vehicle.tres` with a warning, and saves over it on
   leaving. Test in Task 5.
5. **A design too heavy to move well** (every add-on at level 3): the loop
   still runs to its end and restarts on time, with no errors. Test in
   Task 6.

---

### Task 1: Hangar rules: the base lock and the sandbox catalogue

**Result:** `ModuleType.base_part`, the `lock_base` parameter of `DesignRules.check_place` and `check_remove`, and `DebugHangarCatalog.entries()` are in, and `tests/test_debug_hangar_rules.gd` and every existing test pass (evidence: `projects/scrap-arena/evidence/debug-hangar-stage-1.md`).

**Files:**
- Modify: `scripts/robots/module_type.gd` (new export)
- Modify: `data/modules/{core,wheel,vehicle_chassis,vehicle_cabin,hull,track,engine_deck}.tres` (`base_part = true`)
- Modify: `scripts/workshop/design_rules.gd`
- Create: `scripts/debug_hangar/debug_hangar_catalog.gd`
- Test: `tests/test_debug_hangar_rules.gd`

**Interfaces:**
- Produces:
  - `ModuleType.base_part: bool` (`@export`, default `false`): a part of a
    base, locked in the hangar.
  - `DesignRules.check_place(design: RobotDesign, entry: Dictionary, lock_base := false) -> String`
    and `DesignRules.check_remove(design: RobotDesign, index: int, lock_base := false) -> String`:
    with `lock_base`, a `base_part` type is refused with
    `"it is part of the base"`. Without it, behaviour is unchanged.
  - `DebugHangarCatalog.entries() -> Array[Dictionary]`: one
    `{"type": StringName, "level": int, "count": 1}` per non-base, non-core
    type of `ModuleCatalog.all_types()` and per level 1 to
    `RobotModule.MAX_LEVEL`, sorted by display name then level (the same
    keys as `Inventory.entries()`).

- [ ] **Step 1: Write the failing tests** in `tests/test_debug_hangar_rules.gd`:
  - `vehicle_gun` mounts where it fits with `lock_base = true`;
  - a `wheel` and a `vehicle_chassis` placed where they would fit return
    `"it is part of the base"` with `lock_base = true` and `OK` without;
  - removing each base module of `vehicle.tres` with `lock_base = true`
    returns `"it is part of the base"`; removing `vehicle_gun` returns `OK`;
  - `DebugHangarCatalog.entries()` holds no `base_part` type and no core, holds
    `vehicle_gun` at levels 1, 2 and 3, and has unique type/level pairs.
- [ ] **Step 2: Run it, expect FAIL** (`base_part` unknown).
- [ ] **Step 3: Implement** the export, the flags in the `.tres` files, the
  `lock_base` parameter (checked first, after the unknown-type check) and
  `DebugHangarCatalog`.
- [ ] **Step 4: Run the new test and every existing test in `tests/`, expect PASS.**
- [ ] **Step 5: Evidence, Result line, commit.**

---

### Task 2: Design stats

**Result:** `RobotBody.locomotion_of` (the speeds `_update_mobility` now takes from it, with a `has_locomotion` key beyond the plan's so that a body still keeps the speeds of the last locomotion module it lost) and `DesignStats.of` (its centre of mass from the new `WheelMotion.center_of_mass_of`, the one the game's wheels use) are in, and `tests/test_debug_hangar_stats.gd` and every existing test pass (evidence: `projects/scrap-arena/evidence/debug-hangar-stage-2.md`).

**Files:**
- Modify: `scripts/robots/robot_body.gd` (extract the locomotion numbers)
- Modify: `scripts/robots/wheel_motion.gd` (extract `center_of_mass_of`)
- Create: `scripts/debug_hangar/design_stats.gd`
- Test: `tests/test_debug_hangar_stats.gd`

**Interfaces:**
- Produces:
  - `static func RobotBody.locomotion_of(modules: Array[RobotModule]) -> Dictionary`
    with keys `mobility`, `top_speed`, `acceleration`, `handling`,
    `turn_rate_degrees`, `has_locomotion` (whether any module drives; without
    one the speeds are the body's starting values, which a body keeps when it
    loses its last one): exactly what `_update_mobility` computes today.
    `_update_mobility` calls it, so the game's numbers and the stats share
    one source.
  - `static func DesignStats.of(design: RobotDesign) -> Dictionary` with keys
    `mass` (kg, sum of `RobotModule.mass()`), `top_speed` (m/s,
    `top_speed * mobility`), `acceleration` (m/s², `acceleration * mobility`),
    `com` (`Vector3`, robot space, the cube-weighted centre of mass that
    `WheelMotion.center_of_mass` gives the game, shared through the new
    `static func WheelMotion.center_of_mass_of(modules: Array[RobotModule]) -> Vector3`),
    `com_height` (`com.y`, metres), `firepower`
    (damage per second: sum over weapons of `damage() / fire_interval()`).
    It builds modules with `DesignRules.modules_of`, drops nulls, runs
    `BonusRules.apply` on them, and creates no node.

- [ ] **Step 1: Write the failing tests:**
  - for `vehicle.tres`, `DesignStats.of(...)` `mass` equals the sum of the
    module masses of a `RobotBody` built from it, and `top_speed` equals that
    body's `get_top_speed() * get_mobility()` (within 0.001);
  - adding a `vehicle_gun` raises `mass` and `firepower` and lowers or keeps
    `top_speed`;
  - a design with a module placed higher has a higher `com_height`;
  - `DesignStats.of` leaves the scene tree's node count unchanged.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement** `locomotion_of`, switch `_update_mobility` to it,
  implement `DesignStats`.
- [ ] **Step 4: Run the new test and every existing test, expect PASS.**
- [ ] **Step 5: Evidence, Result line, commit.**

---

### Task 3: Robot controls

**Result:** `RobotControls` and `PlayerRobot.controls` are in (set, the robot takes its move, fire, aim point, aiming and view yaw from the controls and reads neither `Input` nor `camera_rig`, on wheels, tracks and legs; null, nothing changes), and `tests/test_debug_hangar_controls.gd` and every existing test pass (evidence: `projects/scrap-arena/evidence/debug-hangar-stage-3.md`).

**Files:**
- Create: `scripts/robots/robot_controls.gd`
- Modify: `scripts/player_robot.gd` (`_physics_process`)
- Test: `tests/test_debug_hangar_controls.gd`

**Interfaces:**
- Produces:
  - `class_name RobotControls extends RefCounted` with `var move := Vector2.ZERO`
    (the `Input.get_vector(MOVE_LEFT, MOVE_RIGHT, MOVE_FORWARD, MOVE_BACK)`
    convention: `(0, -1)` is forward), `var fire := false`,
    `var aim_point := Vector3.ZERO`, `var aiming := false`.
  - `PlayerRobot.controls: RobotControls` (default `null`). When set, the
    robot reads move, fire and aim from it, uses its own `rotation.y` as view
    yaw, and ignores `Input` and `camera_rig`. When `null`, behaviour is
    unchanged.

- [ ] **Step 1: Write the failing tests** in the district (as
  `test_m2_stage6.gd` loads it, enemies off):
  - with `controls.move = Vector2(0, -1)` for 1 s, the vehicle moves forward
    along its heading by more than 2 m;
  - with `controls` set and `Input.action_press(MOVE_LEFT)` held, the
    vehicle's heading does not change while `controls.move` is zero;
  - with `controls.aiming = true`, `fire = true` and `aim_point` ahead,
    `shots_fired` grows;
  - with `controls = null`, `Input.action_press(MOVE_FORWARD)` moves it as
    before.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the new test and every existing test, expect PASS.**
- [ ] **Step 5: Evidence, Result line, commit.**

---

### Task 4: The sandbox editor, with stats and markers

**Result:** `Workshop.sandbox` (the debug hangar's catalogue, nothing used up, levels cycled for free, the base locked), `Workshop.design_changed`, the panel's stats block (`now → with it` while a module that fits is shown) and `EditorMarkers` (a sphere at the centre of mass, a fan for each weapon's arc) are in, and `tests/test_debug_hangar_editor.gd` and every existing test pass (evidence, with captures of the panel and markers: `projects/scrap-arena/evidence/debug-hangar-stage-4.md`).

**Files:**
- Modify: `scripts/workshop/workshop.gd`
- Create: `scripts/debug_hangar/editor_markers.gd`
- Test: `tests/test_debug_hangar_editor.gd`

**Interfaces:**
- Consumes: Task 1 (`lock_base`, `DebugHangarCatalog`), Task 2 (`DesignStats`).
- Produces:
  - `Workshop.sandbox: bool` (default `false`), set before `_ready`. In
    sandbox: the entries are `DebugHangarCatalog.entries()`; mounting takes
    nothing and removing adds nothing to the inventory; `U` cycles the
    pointed module's level 1 → 2 → 3 → 1 for free; `X` does nothing;
    `DesignRules` calls pass `lock_base = true`; the panel's first line
    reads `DEBUG HANGAR: T drives it, Enter leaves.`
  - `signal Workshop.design_changed(design: RobotDesign)`, emitted after
    every mount, removal and level change, in both modes.
  - The panel, in both modes, gains a stats block: mass, top speed,
    acceleration, centre of mass height, firepower, each as
    `now → with it` while a fitting candidate is shown, else `now`.
  - `class_name EditorMarkers extends Node3D` with
    `func show_for(design: RobotDesign, place: Transform3D) -> void`: a
    sphere at `DesignStats.of(design).com`, and for each weapon a flat
    translucent fan of its arc (`WeaponArc`) from its muzzle. Shown by the
    workshop in sandbox mode only, refreshed on `design_changed`.

- [ ] **Step 1: Write the failing tests** (a `Workshop` in sandbox mode on
  `vehicle.tres`, driven through `select`, `hover_face`, `place_selected`,
  `remove_hovered`, `upgrade_hovered`, as the stage 5 tests drive it):
  - every `DebugHangarCatalog` entry is selectable; mounting a `vehicle_gun`
    succeeds twice in a row (nothing is used up);
  - taking off a wheel returns `"it is part of the base"`;
  - `upgrade_hovered` on a level 3 module sets level 1, at no cost;
  - `design_changed` fires once per successful edit and never on a refused
    one;
  - with a fitting candidate, the panel text contains `→`;
  - the marker sphere sits at `place * DesignStats.of(design).com`;
  - a non-sandbox `Workshop` still uses the inventory and scrap as before.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the new test and every existing test, expect PASS.**
- [ ] **Step 5: Evidence with captures of the panel and markers, Result line, commit.**

---

### Task 5: The hangar and the driven test

**Result:** `scenes/debug_hangar.tscn` (an `Arena` in the new `debug_hangar` level built by `DebugHangarLevel`), `DebugHangar` (the sandbox workshop on the platform, the copy in the yard, `start_test`/`end_test` on T, the save with its fallback to the vehicle, Enter saving and starting the district), `InputActions.TEST_DRIVE` and `-- --debug-hangar` are in, and `tests/test_debug_hangar_scene.gd` and every existing test pass (evidence, with captures of the editor, the door view and the test drive: `projects/scrap-arena/evidence/debug-hangar-stage-5.md`).

**Files:**
- Create: `scripts/levels/debug_hangar_level.gd`, `scenes/debug_hangar.tscn`
- Create: `scripts/debug_hangar/debug_hangar.gd`
- Modify: `scripts/arena.gd` (third level), `scripts/dev_run_options.gd`, `scripts/input_actions.gd`
- Test: `tests/test_debug_hangar_scene.gd`

**Interfaces:**
- Consumes: Tasks 3 and 4.
- Produces:
  - `Arena.level` accepts `"debug_hangar"`. `DebugHangarLevel.build(arena: Arena) -> ArenaLayout`
    builds, with the structure kit and `Look`: the hangar (a platform, an
    open door facing the yard), the yard with a ramp on the loop's straight
    and breakable light props as targets, and the copy's start transform. No
    waves, no enemies, no dummy. Layout sizes are the builder's.
  - `scenes/debug_hangar.tscn`: an `Arena` with `level = "debug_hangar"`.
  - `class_name DebugHangar extends Node`, added by the arena in the hangar level:
    owns the sandbox `Workshop` (at the platform) and the copy (the arena's
    player). `func start_test() -> void`, `func end_test() -> void`,
    `var testing: bool`.
  - `InputActions.TEST_DRIVE = &"test_drive"` (key T).
  - **Access, for development only:** run `scenes/debug_hangar.tscn`
    directly, or start the game with `-- --debug-hangar` (a new
    `DevRunOptions` flag, documented in its header like the others). Nothing
    in normal play leads to it: no key, no menu entry.
  - **Save slot:** `DebugHangar.SAVE_PATH = "user://debug_hangar_design.tres"`. The
    hangar starts from it, or from `res://data/robots/vehicle.tres` when it
    is missing or does not build (Review Focus 4). Enter saves the design
    there and starts the district with `Arena.player_design_path = SAVE_PATH`
    (the test match).
  - **Driven test:** T calls `start_test()`: the copy is respawned at the
    yard start from `design.duplicate(true)`, `controls = null`, the arena
    camera rig becomes current, the workshop stops processing and hides its
    HUD. T again calls `end_test()`: the copy is respawned from the design,
    the workshop camera and HUD come back, mouse visible.

- [ ] **Step 1: Write the failing tests:**
  - loading `scenes/debug_hangar.tscn` builds a `DebugHangar` with a sandbox workshop
    and a copy whose design equals the workshop's;
  - `start_test()` makes the arena camera current; with `MOVE_FORWARD`
    pressed for 1 s the copy moves; `end_test()` makes the workshop camera
    current again;
  - Review Focus 3: destroy a module of the copy during a test, `end_test()`,
    then the workshop design and the new copy have every module;
  - Review Focus 4: with a save naming an unknown module type, and with an
    empty save file, the hangar starts from `vehicle.tres`;
  - Enter writes `SAVE_PATH`, and the district's player then has the saved
    design's modules;
  - the district and the M1 arena build no `DebugHangar`, and no input
    action of the district opens it;
  - `-- --debug-hangar` starts the game in the debug hangar.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the new test and every existing test, expect PASS.**
- [ ] **Step 5: Evidence with captures (editor, door view, test drive), Result line, commit.**

---

### Task 6: The preview loop

**Result:** `PreviewLoop` (sprint up the ramp, tight turn, brake, fire at the nearest target, 8.75 s) drives the copy while the developer edits, and `DebugHangar` starts it again at its end (putting a whole copy back at the start, building any other again) and after every edit (the copy built again in the frame after the edit's), with the yard cleared and the targets rebuilt (the hangar's walls too after a test), R and the design keys do nothing in the hangar, and `tests/test_debug_hangar_loop.gd` and every existing test pass, with p95 under 11 ms at 1600 x 900 while editing and the frames around each edit and loop end measured, after the final review fixes (evidence, with captures through the door: `projects/scrap-arena/evidence/debug-hangar-stage-6.md`).

**Files:**
- Create: `scripts/debug_hangar/preview_loop.gd`
- Modify: `scripts/debug_hangar/debug_hangar.gd`, `scripts/levels/debug_hangar_level.gd`
- Test: `tests/test_debug_hangar_loop.gd`

**Interfaces:**
- Consumes: Task 3 (`RobotControls`), Task 5 (`DebugHangar`, the yard).
- Produces:
  - `class_name PreviewLoop extends RefCounted` with
    `var controls := RobotControls.new()`, `func restart() -> void`,
    `func step(delta: float) -> bool` (true when the loop has ended), and a
    list of steps `{"seconds": float, "move": Vector2, "fire": bool}` in this
    order: sprint (forward, straight onto the ramp), tight turn (full steer),
    brake (back), fire at the targets (standing, aiming at the nearest
    target). Durations and the aim are the builder's; the whole loop lasts
    at most 15 s.
  - `DebugHangar` runs the loop on the copy whenever `testing` is false. When the
    loop ends, or on `design_changed`, it frees the copy and everything the
    copy left (fragments, debris, projectiles), rebuilds the targets, and
    respawns the copy at the start with `controls = loop.controls`.

- [ ] **Step 1: Write the failing tests:**
  - after a full loop the copy has moved more than 10 m, reached a height
    above 0.5 m on the ramp, and `shots_fired` > 0;
  - the loop restarts within 0.1 s of its end, with the copy back at the
    start;
  - Review Focus 1: mounting a module while the copy is airborne leaves no
    fragment, debris or projectile node of the old copy after one frame,
    and the new copy has the new module;
  - Review Focus 2: a target broken by the loop is whole after the restart
    and after `start_test()`;
  - Review Focus 5: with every add-on at level 3, two loops run with no
    errors and restart on time;
  - while the loop runs, holding A in the editor turns the workshop camera
    and not the copy.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the new test and every existing test, expect PASS.**
- [ ] **Step 5: Frame-time bench while editing with the loop running (p95
  under 16.7 ms at 1600 x 900), recorded in the evidence with the machine.**
- [ ] **Step 6: Evidence with captures of the loop seen through the door, Result line, commit.**

---

### Task 7: Review with the owner

- [ ] **Step 1:** Run the whole test suite and record it in
  `evidence/debug-hangar-stage-7.md`.
- [ ] **Step 2:** The owner plays the debug hangar: edits, watches the loop, drives
  the test, leaves to the district. Their verdict and the agent's calls they
  overturn go into the evidence and the design's decision notes. Passing
  agent checks does not settle this.
- [ ] **Step 3:** Merge `feature/scrap-arena-debug-hangar` into `concept/scrap-arena`,
  delete the branch, commit the Result line.

**Result:** merged into `concept/scrap-arena` (`ea1f342`) and the branch
deleted; the owner played the debug hangar and accepted it as built, with
the edit hitch, the turret's full-circle arc disc and Enter leading to the
district (`evidence/debug-hangar-stage-7.md`).
