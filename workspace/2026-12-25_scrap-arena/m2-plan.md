# M2 part 1 plan: the first slice of the look

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a detailed four-wheeled vehicle, driven like a car and ramming, in an
industrial district built from a kit of breakable pieces, where destruction is
visible: fragments, dust, sparks and cracks.

**Architecture:**
- The arena gains a level choice. `scenes/arena.tscn` keeps the M1 arena for
  the M1 tests and benches, and the new `scenes/district.tscn` becomes the
  main scene.
- The vehicle is a robot design with new module types, modelled by a Blender
  script and cut along its cubes, following the stage 2d tank pipeline. It has
  a third way to steer, car handling.
- Buildings keep the M1 collapse rules. Their pieces gain models, materials,
  fragments and surfaces, and effects listen to hits and breaks.

**Tech stack:** Godot 4.8 (GDScript, Jolt), Blender 5.3 (Python), CC0 textures.

**Spec:** `workspace/2026-12-25_scrap-arena/m2-design.md` (approved 2026-12-26).

**Status:** written 2026-12-26, waiting for the owner's review.

Commands run from `projects/scrap-arena/game/` unless stated otherwise:
- `godot` stands for `Godot_v4.8-stable_win64_console.exe`;
- `blender` stands for `blender.exe`;
- every test prints one `PASS` or `FAIL` line per check and exits 0 only when
  all pass.

## Global Constraints

- **Engine and tools.** Godot 4.8, GDScript, Jolt; Blender 5.3 driven by Python
  scripts. Editable sources (`.py`, `.blend`) sit next to their exported models.
- **Nothing paid or generated.** No paid providers, no image generation, no
  bought assets.
- **Textures.** CC0 textures are allowed. Each licence is read and recorded in
  `THIRD_PARTY_NOTICES.md`. They are few and of modest resolution, because the
  repository has no large-file storage.
- **Structures follow the specification.** They are divided into pieces in
  advance; a piece is a physics body only while it falls; building pieces are
  larger than robot cubes.
- **Robots stay character bodies** (`RobotBody` extends `CharacterBody3D`). Car
  handling and ramming are computed, not simulated.
- **Frame time.** p95 under 16.7 ms at 1600 x 900 on the development machine,
  during a fight and during the full collapse of the largest building with
  every effect on.
- **M1 keeps working.** Every M1 test and bench keeps passing, unchanged.
- **Repository content in English.** No volatile totals in prose.
- **Commits.**
  - Commit only these paths, with
    `git add -- projects/scrap-arena workspace/2026-12-25_scrap-arena` and then
    `git commit -- projects/scrap-arena workspace/2026-12-25_scrap-arena`.
  - The owner keeps unrelated entries staged, so a plain `git commit` is never
    used.
  - `workspace/workspace.json` is never committed.
  - The owner's own uncommitted edits to `THIRD_PARTY_NOTICES.md` are never
    committed.
- **Every task closes the same way:**
  - an evidence file `projects/scrap-arena/evidence/m2-stage-<n>.md`, with
    commands, raw results and native captures made with the
    `gameplay-visual-review` skill, saved in
    `workspace/2026-12-25_scrap-arena/captures/m2-stage-<n>-*.png`;
  - a **Result** line in this plan;
  - a commit.

## Review Focus

These conditions are implied by the spec, but no single feature test would
catch them. Each one has its test in the task named.

1. **A car can corner itself.** It cannot turn on the spot, but reversing with
   full steer must turn it, so it gets out from against a wall. Test in Task 2.
2. **Rubble on spawn points.** After the largest collapse, new enemies and the
   dummy must still find a clear spot, never spawning inside debris. Test in
   Task 4.
3. **Too many effects at once.** 500 projectiles hitting at once must stay
   within the effect caps, with frame time on target. Test in Task 5.
4. **Restart mid-collapse.** R, or keys 1 to 4, while fragments fall and
   effects play must leave no fragment, effect or falling piece behind. Test
   in Task 5.
5. **A vehicle that lost wheels.** With a front wheel gone it still drives and
   steers on the other; with every wheel gone its mobility is 0, by the
   existing rule, with no errors. Test in Task 2.

---

### Task 1: Two arenas, and the district blocked out

**Output:**
- `scenes/district.tscn` is the main scene: a blockout of the industrial
  district in plain boxes, with its spawn points, where a run plays as in M1.
- `scenes/arena.tscn` still opens the M1 arena.

**Files:**
- Create: `scripts/levels/arena_layout.gd`, `scripts/levels/m1_level.gd`,
  `scripts/levels/district_level.gd`, `scenes/district.tscn`,
  `tests/test_m2_stage1.gd`
- Modify: `scripts/arena.gd` (`_build_level`, every use of `PLAYER_SPAWN`,
  `DUMMY_SPAWN`, `ENEMY_SPAWNS`, `ENEMY_VIEW_SPOT`, `ENEMY_BEHIND_VIEW_SPOT`),
  `project.godot` (`run/main_scene`)

**Interfaces:**
- Produces:
  - `class_name ArenaLayout extends RefCounted`, with fields:
    - `player_spawn: Vector3`
    - `dummy_spawn: Vector3`
    - `enemy_spawns: Array[Vector3]`
    - `enemy_view_spot: Vector3`
    - `enemy_behind_view_spot: Vector3`
    - `bounds: AABB` (the drivable area)
  - `M1Level.build(arena: Arena) -> ArenaLayout`: the current `_build_level`
    body, returning the current constants.
  - `DistrictLevel.build(arena: Arena) -> ArenaLayout`.
  - `@export_enum("m1", "district") var level := "m1"` and
    `var layout: ArenaLayout` on `Arena`.
  - `arena.house` and `arena.pillar` exist only in the M1 level; they are
    `null` in the district.
- The `Arena` constants stay, so the M1 tests and `DevRunOptions` compile
  unchanged.
- Once the main scene is the district, M1 benches and captures name the M1
  scene: `godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --bench=...`.
  In the district, the scenarios that need the house or the pillar (`pillar`,
  `dummy`, `joint`, `house`, `collapse`) print an error and quit with code 2.

**Layout rules:**
- an open yard of at least 40 x 40 m in the middle, where fights happen;
- buildings and props around it;
- a closed perimeter;
- player spawn on one side, enemy spawns on the other.

The exact layout is the builder's. Block out the placeholders that Tasks 3, 4
and 6 replace:
- the two-storey workshop and a second building;
- the catwalk between them;
- the water tower;
- containers, barriers, tanks, light poles and fences.

- [x] **Step 1: Write `tests/test_m2_stage1.gd` with these checks.**
  - `load("res://scenes/arena.tscn").instantiate()` has `level == "m1"` and a
    non-null `house`.
  - `load("res://scenes/district.tscn").instantiate()` has
    `level == "district"`.
  - `layout.bounds` contains `player_spawn`, `dummy_spawn` and every
    `enemy_spawns` entry.
  - `arena._has_room(spot, Vector3(8.0, 4.5, 8.0))` holds at every spawn.
  - With enemies on, wave 1 brings its three enemies within 10 s.
  - `ProjectSettings.get_setting("application/run/main_scene")` is
    `"res://scenes/district.tscn"`.
- [x] **Step 2:** run `godot --headless --path . -s res://tests/test_m2_stage1.gd`.
  Expected: FAIL (no `level` property, no district scene).
- [x] **Step 3:** implement `ArenaLayout`, `M1Level` (move the current level
  code, keep its values) and `DistrictLevel` (blockout with `Graybox` boxes
  and `Building` pieces). Add `Arena.level` and `Arena.layout`, the district
  scene and the main scene setting.
- [x] **Step 4:** run the new test (expected `m2 stage 1: PASS`), then every
  M1 suite, `test_stage1` to `test_stage6` (expected unchanged PASS, exit 0).
- [x] **Step 5:** native capture of the district blockout and of the M1 arena
  (`godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --capture=...`).
  Write the evidence, then commit:
  "Add the Scrap Arena district blockout beside the M1 arena (M2 stage 1)".

**Result:** done on 2026-12-26, by agent checks only; the owner has not played
the district. `scenes/district.tscn` is the main scene: a blockout with a
44 x 44 m open yard, the workshop (the M1 house) and a second building joined
by a catwalk with the dummy under it, a water tower, and containers, tanks,
fences, barriers and light poles, inside a closed perimeter. The player starts
on the south side and the enemies on the north. `scenes/arena.tscn` still opens
the M1 arena. `Arena` takes its start spots from an `ArenaLayout` that
`M1Level` or `DistrictLevel` builds. `tests/test_m2_stage1.gd` and every M1
suite pass, and a scripted full run won in the district. Evidence:
`projects/scrap-arena/evidence/m2-stage-1.md`.

### Task 2: The vehicle, driven like a car

**Output:**
- **The vehicle:** a detailed heavy armoured four-wheeler, modelled by script
  in the clean industrial style:
  - a cabin with glass and a roll cage, and a front ram;
  - mounting points, as markers only;
  - a roof turret with a gun.
- **Motion:** wheels that spin, front wheels that steer, visible suspension
  travel.
- **Driving:** key 4 starts a run with it. It drives like a car, cannot turn
  on the spot, slides a little, and gets through a run, workshop included.

**Files:**
- Create:
  - `art/vehicle/build_vehicle.py`, `art/vehicle/vehicle.blend`,
    `art/vehicle/vehicle_layout.json`
  - `data/models/vehicle/*.glb`
  - module types `data/modules/vehicle_chassis.tres`, `vehicle_cabin.tres`,
    `vehicle_ram.tres`, `wheel.tres`, `vehicle_turret.tres`,
    `vehicle_gun.tres`
  - `data/robots/vehicle.tres`
  - `scripts/robots/car_handling.gd`, `scripts/robots/wheel_motion.gd`
  - `tests/test_m2_stage2.gd`
- Modify:
  - `scripts/robots/module_type.gd`: the `Handling` enum, two exports;
  - `scripts/robots/module_view.gd`: `place()`, a `motion` field;
  - `scripts/robots/robot_module.gd`: `spin`, `steer`;
  - `scripts/robots/robot_body.gd`: `move_with`;
  - `scripts/player_robot.gd`: `_drive_car`;
  - `scripts/arena.gd`: `PLAYER_DESIGNS`;
  - `scripts/input_actions.gd`: `CHOOSE_DESIGN` and key 4.

**Interfaces:**
- Consumes: `tools/apply_model_layout.gd` as it is (the module types must
  exist before it runs).
- Produces:
  - **On `ModuleType`:**
    - `Handling.CAR`;
    - `@export var wheel_radius := 0.0` (Locomotion group);
    - `@export var ram := false`.
  - **`class_name CarHandling extends RefCounted`:**
    - fields `forward_speed: float`, `lateral_speed: float`,
      `steer_angle: float` (radians);
    - `func step(throttle: float, steer_input: float, top_speed: float, acceleration: float, wheelbase: float, delta: float) -> float`
      returns the yaw change in radians;
    - `func velocity(heading: Basis) -> Vector3` gives the horizontal velocity.
  - **`RobotBody.move_with(horizontal: Vector3, delta: float) -> void`** sets
    the horizontal velocity, applies gravity and calls `move_and_slide`.
  - **On `RobotModule`:** `spin: float`, the accumulated wheel angle, and
    `steer: float`, the steer angle in radians. Both stay 0 for anything that
    is not a wheel.
  - **`class_name WheelMotion extends RefCounted`** with
    `func update(robot: RobotBody, steer_angle: float, forward_speed: float, delta: float) -> void`.
    - Wheels ahead of the robot's centre of mass steer.
    - A wheel's suspension offset follows a downward ray within ±0.15 m.
    - It writes each wheel's `view.motion`.
  - **`ModuleView.motion: Transform3D`:** `place()` applies `pose * motion` to
    the mesh only, so colliders do not move.
- The car handling numbers (top speed, grip, slide, steer angle by speed) are
  the builder's. The tests below pin the behaviour.

- [ ] **Step 1: Write `tests/test_m2_stage2.gd` with these checks.**
  - **The design:** `vehicle.tres` loads; its body reports
    `get_handling() == ModuleType.Handling.CAR` and four wheel modules.
  - **Aiming:** while the vehicle turns, its turret keeps facing a fixed aim
    point within its joint's limit, as joints do today. Weapons fixed to the
    hull keep the existing arc rule, so turning the vehicle aims them.
  - **No turning on the spot:** `CarHandling` from standstill, `throttle 0`,
    `steer_input 1` for 1 s gives a total yaw change under 1 degree.
  - **Turning at speed:** at 70% of top speed, full steer for 1 s gives more
    than 30 degrees.
  - **A slide that fades:** right after that turn `lateral_speed > 0`. After
    straightening for 1 s, `lateral_speed < 0.5`.
  - **Out of a corner (Review Focus 1):** reversing (`throttle -1`) with full
    steer for 2 s changes the yaw by more than 20 degrees.
  - **Driving in the district:** the vehicle moves forward more than 8 m in
    2 s of full throttle; its rear wheels' `spin` is non-zero; while steering,
    front wheels have `steer != 0` and rear wheels `steer == 0`.
  - **Damage:** a shot at the chassis removes cubes cube by cube, so the
    chassis cube count drops by at least 1, as for the tank.
  - **Lost wheels (Review Focus 5):** with one front wheel destroyed it still
    moves forward and yaws under steer; with all four destroyed
    `get_mobility() == 0`; no errors printed.
  - **Through a run:** `DesignRules.design_of(vehicle)` keeps its module
    count, and `arena.choose_design(3)` starts a run with the vehicle.
- [ ] **Step 2:** run it. Expected: FAIL (`Handling.CAR` missing).
- [ ] **Step 3:** add the module types with numbers like the tank's. The
  wheel is `LOCOMOTION`, handling `CAR`, with its `wheel_radius`. The ram has
  `ram = true`. The gun copies `cannon.tres`'s weapon numbers.
- [ ] **Step 4:** write `art/vehicle/build_vehicle.py` on the pattern of
  `art/tank/build_tank.py`:
  - parts built in code with live bevels, in the tank's materials plus glass;
  - one volume proxy per module, and cubes from the cells it fills by at
    least 45%;
  - one `.glb` per module with `cell_x_y_z` pieces, and the layout JSON.

  Surface detail: panel relief, markings as geometry, no rust. Run it:
  `blender -b --factory-startup -P ../art/vehicle/build_vehicle.py`. Then run
  `godot --headless --path . --editor --quit` and
  `godot --headless --path . -s res://tools/apply_model_layout.gd -- ../art/vehicle/vehicle_layout.json res://data/robots/vehicle.tres`.
- [ ] **Step 5:** implement `CarHandling`, `RobotBody.move_with`,
  `PlayerRobot._drive_car`, `WheelMotion` and `ModuleView.motion`, then add
  key 4. W/S are throttle and brake-reverse, and A/D steer.
- [ ] **Step 6:** run the new test (expected `m2 stage 2: PASS`) and every M1
  suite (unchanged PASS).
- [ ] **Step 7:** native captures of the vehicle in the district blockout,
  standing and cornering, and a short clip of cornering. Write the evidence;
  the owner may drive it from here. Commit: "Add the Scrap Arena four-wheeled
  vehicle with car handling (M2 stage 2)".

**Result:** _pending._

### Task 3: Light and materials

**Output:** the district under semi-realistic daylight: sun, sky, haze,
shadows, ambient occlusion and AgX tonemapping. Asphalt, concrete, brick,
steel and glass each read as their material, with CC0 textures. The M1 arena
keeps its look.

**Files:**
- Create:
  - `assets/textures/<name>/` with each set's maps and a `SOURCE.txt` giving
    the asset page and licence;
  - `scripts/levels/look.gd`;
  - `shaders/surface.gdshader`;
  - `data/materials/{asphalt,concrete,brick,steel,glass}.tres`;
  - `tests/test_m2_stage3.gd`.
- Modify:
  - `scripts/structures/piece_type.gd`: `surface`, `material`;
  - `scripts/structures/building_piece.gd`: `setup`;
  - `scripts/levels/district_level.gd`;
  - `shaders/module.gdshader`: grime;
  - `THIRD_PARTY_NOTICES.md`: one new entry.

**Interfaces:**
- Produces:
  - **`Look.environment() -> Environment`:** sky, `TONE_MAPPER_AGX`, SSAO on,
    fog or volumetric haze on, glow; **`Look.sun() -> DirectionalLight3D`**.
  - **On `PieceType`:** `@export var surface: StringName`, one of `&"asphalt"`,
    `&"concrete"`, `&"brick"`, `&"steel"`, `&"glass"`, empty for M1 pieces;
    and `@export var material: Material`, where `null` keeps the graybox
    colour.
  - **`shaders/surface.gdshader`:** world-triplanar albedo, normal and
    roughness, so any box size tiles; `instance uniform float crack = 0.0`
    (used in Task 4).
  - **`module.gdshader`:** `uniform float grime_amount = 0.0` and
    `uniform float grime_height`, which darken albedo towards the robot's
    bottom. Only the vehicle's materials set them.

- [ ] **Step 1:** pick the texture sets on Poly Haven or ambientCG, 1K: an
  asphalt, a concrete, a brick and a metal. Read each licence page, and record
  the asset page, the author and CC0 in `SOURCE.txt` and in a new
  `THIRD_PARTY_NOTICES.md` entry.
- [ ] **Step 2: Write `tests/test_m2_stage3.gd` with these checks.**
  - **The look:** the district's `WorldEnvironment` has
    `tonemap_mode == Environment.TONE_MAPPER_AGX`, `ssao_enabled` and fog or
    volumetric fog enabled; the M1 arena's environment is unchanged
    (`TONE_MAPPER_FILMIC`).
  - **Materials:** a district piece of surface `&"brick"` uses
    `data/materials/brick.tres`; an M1 house piece still uses a
    `StandardMaterial3D` in its type's colour.
  - **Grime:** the vehicle's module materials have `grime_amount > 0`; the
    starter's have 0.
- [ ] **Step 3:** run it. Expected: FAIL.
- [ ] **Step 4:** implement `Look`, the surface shader and materials, and the
  `PieceType` and `BuildingPiece` changes. Apply them to the district
  blockout, plus the vehicle's grime.
- [ ] **Step 5:** run the new test (PASS) and the M1 suites (unchanged).
  Bench a fight in the district:
  `godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies`.
  Expected: p95 under 16.7 ms.
- [ ] **Step 6:** native captures, the same view in the M1 arena and in the
  district, and the vehicle in the district. Write the evidence.
- [ ] **Step 7: Commit, keeping the owner's edits out.**
  - `THIRD_PARTY_NOTICES.md` holds the owner's own uncommitted edits, and a
    commit naming a path takes that path's whole working file.
  - So the new entry goes in at the end of the file, as a patch against
    `HEAD`, and the commit is built in a temporary index:
    `GIT_INDEX_FILE=<scratch>/m2.index git read-tree HEAD`, then `git add` the
    two project paths and `git apply --cached <entry.patch>` with the same
    variable, then `git commit -F -`.
  - Then bring the real index in step for those paths with
    `git reset -q -- projects/scrap-arena workspace/2026-12-25_scrap-arena THIRD_PARTY_NOTICES.md`,
    and apply the same patch to the working file.
  - Check that `git show --stat HEAD` lists only the new entry for that file,
    that `git diff -- THIRD_PARTY_NOTICES.md` shows only the owner's edits, and
    that `git diff --cached --name-only | wc -l` is what it was before the
    commit.
  - Commit message: "Light the Scrap Arena district and give its surfaces CC0
    materials (M2 stage 3)".

**Result:** _pending._

### Task 4: The building kit and visible breaking

**Output:**
- **The kit:** pieces modelled by script, each cut into a few fragments. The
  pieces are walls (plain, with window, concrete), floor slabs, pillars,
  steel beams, stairs, corrugated roofs, railings, fence panels, light poles,
  concrete barriers, containers and tanks.
- **The landmarks:** the catwalk and the water tower, modelled whole and
  divided into pieces.
- **The buildings:** the district's buildings are assembled from the kit.
- **Breaking:** a broken piece splits into its fragments, which settle as
  static debris. Small fragments never block a robot. A damaged piece shows
  cracks.

**Files:**
- Create:
  - `art/kit/build_kit.py`, `art/kit/kit.blend`
  - `data/models/kit/<piece>.glb` and `<piece>_fragments.glb`
  - `data/structures/<piece>.tres`
  - `scripts/levels/district_buildings.gd`
  - `tests/test_m2_stage4.gd`
- Modify:
  - `scripts/structures/piece_type.gd`: `model`, `fragments`, `size`;
  - `scripts/structures/building_piece.gd`: model, yaw, `crack_amount`;
  - `scripts/structures/building.gd`: `add_piece`, `build_from`,
    `_scatter_fragments`;
  - `scripts/structures/falling_piece.gd`: `spawn_fragment`, settle layer;
  - `scripts/layers.gd`: `DEBRIS`;
  - `scripts/levels/district_level.gd`;
  - `scripts/dev_run_options.gd`: `--bench-collapse` breaks the house's
    ground floor in the M1 arena and the workshop's in the district.

**Interfaces:**
- Consumes: `PieceType.surface` and `material`, and the surface shader's
  `crack` (Task 3).
- Produces:
  - **On `PieceType`:** `@export var model: PackedScene`,
    `@export var fragments: PackedScene` (children `frag_0` …, placed in piece
    space), `@export var size := Vector3.ZERO` (zero means the builder gives
    the size).
  - **`Building.add_piece(type: PieceType, piece_name: String, center: Vector3, piece_size: Vector3, yaw_quarters := 0) -> BuildingPiece`:**
    `yaw_quarters` turns the model only. The box stays axis-aligned, with x
    and z swapped on odd quarters.
  - **`Building.build_from(placements: Array[Dictionary]) -> void`:** each
    entry is `{type, name, center, yaw_quarters}`.
  - **`DistrictBuildings`** has the static functions `workshop()`, `annex()`,
    `catwalk()` and `water_tower()`; each returns `Array[Dictionary]`.
  - **`BuildingPiece.crack_amount() -> float`:** 0 at 60% health or more,
    rising to 1 at 0. It sets the `crack` instance uniform.
  - **`FallingPiece.spawn_fragment(parent: Node, mesh: Mesh, place: Transform3D, mass: float, velocity: Vector3, kind: StringName) -> FallingPiece`.**
  - **Where debris settles:** on `Layers.DEBRIS` (16) when its largest extent
    is under 1.0 m, otherwise on `Layers.WORLD`. Falling pieces collide with
    `DEBRIS`; robots, shots and the aim do not.
  - **`Building.piece_broken`** is emitted as today; Task 5 listens to it.
- The kit's sizes are on the 0.5 m grid. Pieces, fragment cuts and the
  district's buildings are the builder's.

- [ ] **Step 1: Write `tests/test_m2_stage4.gd` with these checks.**
  - **The M1 rule:** a kit wall on a kit floor slab on two kit pillars stands;
    breaking both pillars makes slab and wall fall.
  - **Fragments:** breaking a kit piece spawns one body per `frag_*` child of
    its fragments scene; all are settled static within 10 s.
  - **Small debris never blocks:** settled fragments under 1.0 m are on
    `DEBRIS`; the vehicle, and the starter on legs, each driven forward
    through a debris pile advance more than 3 m in 2 s.
  - **Cracks:** `crack_amount()` is 0 at full health and above 0 below 60%.
  - **The catwalk:** dropped on an enemy staged beneath it, it damages the
    enemy (core or module health lower).
  - **Spawns stay clear (Review Focus 2):** after the workshop's full
    collapse, `_free_enemy_spot` and `_clear_dummy_spot` return spots where
    `_has_room` holds.
  - **M1 untouched:** `test_stage3` still passes.
- [ ] **Step 2:** run it. Expected: FAIL.
- [ ] **Step 3:** write `art/kit/build_kit.py`. It models each piece with
  bevels and detail, cuts each into fragments with planes (no run-time
  fracture), and exports. Run it, then import the models.
- [ ] **Step 4:** implement the `PieceType`, `BuildingPiece`, `Building` and
  `FallingPiece` changes and the `DEBRIS` layer. Replace the district's
  blockout with the kit buildings and landmarks.
- [ ] **Step 5:** run the new test (PASS) and the M1 suites (unchanged). Bench
  the workshop's full collapse:
  `godot --path . --resolution 1600x900 -- --bench-collapse`.
  Expected: p95 under 16.7 ms, and the M1 collapse bench on
  `res://scenes/arena.tscn` as in M1.
- [ ] **Step 6:** native captures of a building standing, a wall broken into
  its fragments, a cracked piece and the catwalk falling on an enemy. Write
  the evidence and commit: "Build the Scrap Arena district from a kit of
  breakable pieces (M2 stage 4)".

**Result:** _pending._

### Task 5: Effects and camera shake

**Output:**
- **Hits:** sparks on metal and robots, dust and chips on brick and concrete,
  shards on glass.
- **Breaks and collapses:** dust clouds.
- **Heavy impacts:** a short camera shake that never moves the aim.
- **Limits:** every effect has a lifetime and a cap.

**Files:**
- Create:
  - `scripts/effects/impact_effects.gd`;
  - `scenes/effects/{sparks,dust,chips,shards,dust_cloud}.tscn`
    (`GPUParticles3D`, one-shot);
  - `tests/test_m2_stage5.gd`.
- Modify:
  - `scripts/arena.gd`: create the effects and connect both projectile
    systems' `hit` and each building's `piece_broken` and `pieces_fell`;
  - `scripts/structures/falling_piece.gd`: report heavy strikes;
  - `scripts/camera_rig.gd`: `add_shake`.

**Interfaces:**
- Consumes: `ProjectileSystem.hit(collider, position, normal, velocity)`,
  `PieceType.surface`, `Building.piece_broken` and
  `Building.pieces_fell`.
- Produces:
  - **`class_name ImpactEffects extends Node3D`:**
    - `func on_hit(collider: Object, position: Vector3, normal: Vector3, velocity: Vector3) -> void`;
    - `func burst(kind: StringName, position: Vector3, normal: Vector3, scale := 1.0) -> void`;
    - `func active_count() -> int`.
  - **Kinds:** `&"sparks"`, `&"dust"`, `&"chips"`, `&"shards"`,
    `&"dust_cloud"`.
  - **Surface to kind:** brick and concrete give dust and chips; steel gives
    sparks; glass gives shards; asphalt gives dust; a `RobotBody` gives
    sparks.
  - **Lifetimes and caps:** each burst ends on its own timer, not on a
    particle signal, so headless tests can count. At most 24 bursts are alive
    per kind; past that, the oldest is reused. Hit bursts last at most 1.5 s,
    dust clouds at most 4 s.
  - **`FallingPiece` signal `struck(position: Vector3, damage: float)`.**
  - **`CameraRig.add_shake(strength: float) -> void` and `shake: float`:**
    shake decays to 0 within 0.5 s and offsets the camera only.
    `get_aim_point` ignores it.

- [ ] **Step 1: Write `tests/test_m2_stage5.gd` with these checks.**
  - **Hits:** `on_hit` on a steel piece raises `active_count()`, and the
    count is back to 0 after 2 s; a robot hit gives sparks.
  - **Breaks:** breaking a brick piece gives a `dust_cloud`.
  - **Shake:** after `add_shake(1.0)`, `shake > 0` at once and `== 0` after
    1 s; `get_aim_point` returns the same point with and without shake.
  - **Caps under load (Review Focus 3):** 500 `on_hit` calls in one frame
    leave `active_count() <= 24 * 5`.
  - **Restart mid-collapse (Review Focus 4):** start the workshop's collapse,
    then restart after 0.5 s; in the new arena, `active_count() == 0`, no
    `FallingPiece` is unsettled and `CubeFragment.count_alive() == 0`.
- [ ] **Step 2:** run it. Expected: FAIL.
- [ ] **Step 3:** implement the effect scenes, `ImpactEffects`, the
  connections, `struck`, and the shake on strikes above a damage threshold
  (the threshold is the builder's).
- [ ] **Step 4:** run the new test (PASS) and the M1 suites (unchanged).
  Bench the workshop's full collapse with every effect on, and a fight in the
  district. Expected: p95 under 16.7 ms in both.
- [ ] **Step 5:** native captures and short clips of a wall shot through
  (dust, chips), glass breaking, sparks on an enemy, and an enemy's telegraph
  seen through dust, to check it still reads. Write the evidence and commit:
  "Add Scrap Arena impact effects and camera shake (M2 stage 5)".

**Result:** _pending._

### Task 6: Ramming

**Output:** at speed, the vehicle damages robots and building pieces it
strikes and knocks light props over (fences, poles, barriers). The ram takes
less damage than the rest of the vehicle, and nothing happens at low speed.

**Files:**
- Create: `scripts/robots/ram_rule.gd`, `tests/test_m2_stage6.gd`
- Modify:
  - `scripts/player_robot.gd`: after `move_with`, in car handling only;
  - `scripts/structures/building.gd`: `knock_over`;
  - `scripts/structures/piece_type.gd`: `light`;
  - `data/structures/{fence_panel,light_pole,barrier}.tres`: `light = true`.

**Interfaces:**
- Consumes:
  - `CarHandling.forward_speed`;
  - `ModuleType.ram`;
  - `RobotBody.take_hit`, `BuildingPiece.take_hit`;
  - `ImpactEffects.burst`, `CameraRig.add_shake`.
- Produces:
  - **`class_name RamRule extends RefCounted`, with constants:**
    - `MIN_RAM_SPEED`;
    - `DAMAGE_PER_MASS_SPEED`;
    - `SELF_SHARE`, the share the vehicle takes;
    - `RAM_SHARE`, the share a ram module takes, below `SELF_SHARE`;
    - `COOLDOWN := 0.5`, per struck collider.
  - **`static func damage(mass: float, closing_speed: float) -> float`** is 0
    below `MIN_RAM_SPEED`.
  - **`@export var light := false` on `PieceType`.**
  - **`Building.knock_over(piece: BuildingPiece, push: Vector3) -> void`:**
    the piece falls whole with that velocity, and whatever rested on it falls
    too.
- The numbers are the builder's, a balance matter; the tests are
  qualitative.

- [ ] **Step 1: Write `tests/test_m2_stage6.gd` with these checks.**
  - **The rule:** `RamRule.damage` is 0 below `MIN_RAM_SPEED` and grows with
    speed and mass.
  - **Robots:** driving into a staged enemy at full speed lowers its health;
    at 2 m/s it does not.
  - **The ram:** the vehicle loses less health hitting with the ram than with
    its side, at the same speed.
  - **Light props:** a fence panel and a light pole rammed at speed become
    falling pieces, and the vehicle keeps more than half its speed.
  - **Heavy pieces:** a kit wall rammed at speed takes damage and is not
    knocked over.
- [ ] **Step 2:** run it. Expected: FAIL.
- [ ] **Step 3:** implement it.
  - Read `get_slide_collision` after `move_with` and use the closing speed
    along the contact normal.
  - Cubes at the contact point take the vehicle's share, with `RAM_SHARE` if
    the contact module has `ram`.
  - Light pieces get `knock_over`, then add bursts and shake.
- [ ] **Step 4:** run the new test (PASS) and the M1 suites (unchanged).
- [ ] **Step 5:** native captures and a clip of the vehicle ramming through a
  fence and into an enemy. Write the evidence and commit: "Let the Scrap Arena
  vehicle ram robots and props (M2 stage 6)".

**Result:** _pending._

### Task 7: Review with the owner

**Output:** the design's three results: the agent's checks pass, the
behaviour is visible in the game, and the owner accepts it after playing.

- [ ] **Step 1: Run every suite.** That is M1's `test_stage1` to
  `test_stage6`, `check_physics_engine` and `test_m2_stage1` to
  `test_m2_stage6`. Expected: all PASS, exit 0.
- [ ] **Step 2: Measure** in the district a fight
  (`-- --bench=500 --bench-frames=12000 --enemies`) and the workshop's full
  collapse with effects (`-- --bench-collapse`), three runs each, at
  `--resolution 1600x900`. Expected: p95 under 16.7 ms.
- [ ] **Step 3: Capture** the design's list:
  - the vehicle in the district, and cornering;
  - a wall shot through;
  - the catwalk falling on an enemy;
  - the vehicle ramming;
  - glass breaking;
  - sparks on a robot;
  - the same view in the M1 arena and the district.

  Add short clips for motion.
- [ ] **Step 4: The owner plays it** and answers whether the game has its
  look, and whether destroying things is fun.
- [ ] **Step 5: Close out.** Write `evidence/m2-stage-7.md`, update this plan,
  `overview.md` and the README decision log, and commit.

**Result:** _pending._

## Dependencies

1 comes first. 2 and 3 need 1 and are independent of each other. 4 needs 3,
5 needs 4, and 6 needs 2 and 4. 7 comes last.
