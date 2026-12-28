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

**Tech stack:** Godot 4.8 (GDScript, Jolt), Blender 5.3 (Python).

**Spec:** `workspace/2026-12-25_scrap-arena/m2-design.md` (approved 2026-12-26, revised the
same day for the cel-shaded look).

**Status:** written and approved 2026-12-26. Revised the same day when the owner
chose the cel-shaded look: Task 3 rewritten; Tasks 4, 5 and 7 adjusted. Tasks 3b
and 3c added the same day: wheels and tracks that break by sections, and only
detailed machines in the district. Task 4b added the same day: the prototype
machines become test fixtures.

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
- **The look is cel shaded,** as in
  `workspace/2026-12-25_scrap-arena/references/m2-look-wasteland.png`. Wear is
  drawn by the shaders, so no outside textures are needed. CC0 textures stay
  allowed: one used after all has its licence recorded in
  `THIRD_PARTY_NOTICES.md` and stays small, since the repository has no
  large-file storage. Each new material draws cel in the district
  (`cel_look`, Task 3).
- **Structures follow the specification.** They are divided into pieces in
  advance; a piece is a physics body only while it falls; building pieces are
  larger than robot cubes.
- **Robots stay character bodies** (`RobotBody` extends `CharacterBody3D`). Car
  handling and ramming are computed, not simulated.
- **Frame time.** p95 under 16.7 ms at 1600 x 900 on the development machine,
  during a fight and during the full collapse of the largest building with
  every effect on.
- **M1 keeps working.** Every M1 test and bench keeps passing, unchanged.
  One exception, ruled during Task 2: `test_stage2c` compares the list of
  designs, their keys and their camera heights exactly, so adding a design
  extends those expectations. A second exception, the owner's decision for
  Task 4b: M1 tests may change their paths to the prototype machines, now
  test fixtures, and where they read a constant from. What they check stays
  the same.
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
2. **Rubble on spawn points.** After the largest collapse, new enemies must
   still find a clear spot, never spawning inside debris. Test in
   Task 4.
3. **Too many effects at once.** 500 projectiles hitting at once must stay
   within the effect caps, with frame time on target. Test in Task 5.
4. **Restart mid-collapse.** R, or a design key, while fragments fall and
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

- [x] **Step 1: Write `tests/test_m2_stage2.gd` with these checks.**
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
- [x] **Step 2:** run it. Expected: FAIL (`Handling.CAR` missing).
- [x] **Step 3:** add the module types with numbers like the tank's. The
  wheel is `LOCOMOTION`, handling `CAR`, with its `wheel_radius`. The ram has
  `ram = true`. The gun copies `cannon.tres`'s weapon numbers.
- [x] **Step 4:** write `art/vehicle/build_vehicle.py` on the pattern of
  `art/tank/build_tank.py`:
  - parts built in code with live bevels, in the tank's materials plus glass;
  - one volume proxy per module, and cubes from the cells it fills by at
    least 45%;
  - one `.glb` per module with `cell_x_y_z` pieces, and the layout JSON.

  Surface detail: panel relief, markings as geometry, no rust. Run it:
  `blender -b --factory-startup -P ../art/vehicle/build_vehicle.py`. Then run
  `godot --headless --path . --editor --quit` and
  `godot --headless --path . -s res://tools/apply_model_layout.gd -- ../art/vehicle/vehicle_layout.json res://data/robots/vehicle.tres`.
- [x] **Step 5:** implement `CarHandling`, `RobotBody.move_with`,
  `PlayerRobot._drive_car`, `WheelMotion` and `ModuleView.motion`, then add
  key 4. W/S are throttle and brake-reverse, and A/D steer.
- [x] **Step 6:** run the new test (expected `m2 stage 2: PASS`) and every M1
  suite (unchanged PASS).
- [x] **Step 7:** native captures of the vehicle in the district blockout,
  standing and cornering, and a short clip of cornering. Write the evidence;
  the owner may drive it from here. Commit: "Add the Scrap Arena four-wheeled
  vehicle with car handling (M2 stage 2)".

**Result:** done on 2026-12-26, by agent checks only; the owner has not driven
the vehicle. Key 4 starts a run with `data/robots/vehicle.tres`, a heavy
armoured four-wheeler of six new module types around the core, modelled by
`art/vehicle/build_vehicle.py` in the clean industrial style: a cabin with
glass and a roll cage, a front ram, mounting markers, a roof turret with twin
barrels, panel relief and markings as geometry. It is drawn with 96,184
triangles, the tank 51,832. `CarHandling` drives it like a car: the front
wheels steer, by less at speed, it cannot turn on the spot, it slides a little
out of a turn and S brakes, then reverses. `WheelMotion` spins the wheels,
steers the front ones and rides each on its suspension, moving the meshes only.
It gets through a run, the workshop included; with no wheels left it stops.
`tests/test_m2_stage2.gd` and every M1 suite pass, with two expectations of
`test_stage2c.gd` moved to the fourth key and design. The roof ring is square,
because the workshop finds a joint by the cell it is placed by. Evidence:
`projects/scrap-arena/evidence/m2-stage-2.md`.

### Task 3: Cel shading and light

*(Rewritten on 2026-12-26, when the owner chose the cel-shaded "wasteland"
look; see the design's revision.)*

**Output:**
- **The district in the chosen look,** matched to
  `workspace/2026-12-25_scrap-arena/references/m2-look-wasteland.png`:
  - three hard bands of light, under a warm, low sun, with shadows tinted
    towards purple;
  - dark brown outlines on everything the camera sees;
  - dust haze that thickens with distance.
- **Wear drawn as flat shapes by the shaders,** with no outside textures.
  Asphalt, concrete, brick, steel and glass are told apart by colour and wear
  shapes.
- **Robots and the vehicle in the same light.** The vehicle gets dirt low
  down and no rust.
- **The M1 arena keeps its old look.**

**Files:**
- Create:
  - `scripts/levels/look.gd`;
  - `shaders/cel_light.gdshaderinc`, the shared band lighting;
  - `shaders/surface.gdshader`;
  - `shaders/outline.gdshader`;
  - `data/materials/{asphalt,concrete,brick,steel,glass}.tres`;
  - `tests/test_m2_stage3.gd`.
- Modify:
  - `project.godot`: a shader global `cel_look`;
  - `shaders/module.gdshader`: band lighting, grime;
  - `scripts/robots/module_type.gd`: `grime`;
  - `scripts/robots/module_view.gd`: pass `grime` to the shader;
  - the vehicle's module types: `grime` above 0;
  - `scripts/structures/piece_type.gd`: `surface`, `material`;
  - `scripts/structures/building_piece.gd`: `setup`;
  - `scripts/levels/m1_level.gd` and `scripts/levels/district_level.gd`:
    apply each level's look.

**Interfaces:**
- Consumes: `Arena.level`, `M1Level`, `DistrictLevel` and the level's
  environment hook (Task 1); the vehicle's module types (Task 2).
- Produces:
  - **The shader global `global uniform float cel_look`,** declared in
    `project.godot`. It is 0 in the M1 arena and 1 in the district, set by
    each level through `RenderingServer.global_shader_parameter_set`. Every
    shader that draws cel reads it, so `module.gdshader` keeps M1's look
    in the M1 arena.
  - **`shaders/cel_light.gdshaderinc`:** a `light()` body shared by the
    surface and module shaders. It quantises diffuse light and shadow into
    three hard bands, and tints the darkest band with
    `uniform vec3 shadow_tint`. Metal gets one hard highlight band.
  - **`Look.environment() -> Environment`:** a warm sky gradient, depth fog
    in the haze colour, `TONE_MAPPER_LINEAR` (so the bands keep their
    authored colours), and little glow.
  - **`Look.sun() -> DirectionalLight3D`:** low and warm, with shadows.
  - **`Look.add_outlines(camera: Camera3D) -> Node`:** one full-screen pass
    that finds edges from depth and normals and draws them in dark brown. It
    stays under the HUD. The technique is the builder's: a full-screen quad
    with a spatial shader, or a compositor effect.
  - **On `PieceType`:** `@export var surface: StringName`, one of
    `&"asphalt"`, `&"concrete"`, `&"brick"`, `&"steel"`, `&"glass"`, empty for
    M1 pieces; and `@export var material: Material`, where `null` keeps the
    graybox colour.
  - **`shaders/surface.gdshader`:**
    - cel lighting;
    - wear shapes from noise, cut hard, so any box size works. The noise is
      read in each piece's rest frame (`BuildingPiece.rest_frame`, ruled in
      the Task 3 review), so a piece at rest joins its neighbours and a
      falling piece carries its pattern;
    - `instance uniform float crack = 0.0`, used in Task 4.
  - **On `ModuleType`:** `@export var grime := 0.0` (Appearance group).
    `ModuleView` passes it to `module.gdshader`'s
    `uniform float grime_amount`, a flat dirt band low on the robot. Only the
    vehicle's types set it above 0.

- [x] **Step 1: Write `tests/test_m2_stage3.gd` with these checks.**
  - **The look:** in the district, `cel_look` reads 1, and the
    `WorldEnvironment` has `fog_enabled` and
    `tonemap_mode == Environment.TONE_MAPPER_LINEAR`. In the M1 arena,
    `cel_look` reads 0 and the environment is unchanged
    (`TONE_MAPPER_FILMIC`).
  - **Outlines:** the district has the outline pass, and the M1 arena has
    none.
  - **Materials:** a district piece of surface `&"brick"` uses
    `data/materials/brick.tres`, whose shader is `surface.gdshader`. An M1
    house piece still uses a `StandardMaterial3D` in its type's colour.
  - **Grime:** the vehicle's module materials have `grime_amount > 0`; the
    starter's have 0.
- [x] **Step 2:** run it. Expected: FAIL.
- [x] **Step 3:** implement:
  - the shader global and the shared band lighting;
  - the surface and outline shaders, `Look` and the materials;
  - the `PieceType`, `BuildingPiece` and `ModuleType` changes;
  - the module shader's band lighting and grime.

  Apply them to the district blockout and the vehicle.
- [x] **Step 4:** run the new test (PASS), `test_m2_stage1`, `test_m2_stage2`
  and the M1 suites (unchanged). Bench a fight in the district:
  `godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies`.
  Expected: p95 under 16.7 ms with the outline pass on.
- [x] **Step 5: Captures, with the evidence.** Make native captures of:
  - the same view in the M1 arena and in the district;
  - the vehicle in the district;
  - the district from about the reference render's angle.

  Compare the last one with the reference render and name the differences in
  the evidence. Also list what the owner should look at: whether the vehicle
  reads as a war machine in the new look, as the design's revision asks.
  Write the evidence.
- [x] **Step 6:** commit:
  "Draw the Scrap Arena district and its robots cel shaded (M2 stage 3)".

**Result:** done on 2026-12-26, by agent checks only; the owner has not seen
the new look. The district is drawn cel shaded, matched to the reference
render: the sun in three hard bands with purple shadows, dark brown outlines
from one screen pass over depth and normals, and haze in depth under an orange
sky. Asphalt, concrete, brick, steel and glass are surface materials with wear
drawn as flat shapes from noise, and every district box and building piece
has one. The vehicle has dirt low down and no rust. The shader global
`cel_look` is 0 in the M1 arena, where robots are drawn by a copy of the
engine's own lighting: before and after captures differ by at most 1 in 255 on
a robot's pixels. Haze starts further out than in the study, and faces that
look up take no rim light, so the far ground is darker than in the render.
`tests/test_m2_stage3.gd` and every earlier suite pass; a district fight with
the outline pass on runs at p95 6.8 ms. Evidence:
`projects/scrap-arena/evidence/m2-stage-3.md`.

### Task 3b: Wheels and tracks that break by sections

*(Added on 2026-12-26 at the owner's request; design goal 8.)*

**Output:**
- **Tough, all-or-nothing wheels and tracks.** With a few cubes gone they keep
  working, by the usual states. Once the missing cubes cut a whole section,
  the module breaks at once and comes off as scrap.
- **No steering without front wheels.** The vehicle with no front wheel left
  goes straight.
- **Everyone's.** This holds for the vehicle's wheels and for the tank's
  tracks, the player's and the enemies'.

**Files:**
- Create: `tests/test_m2_stage3b.gd`
- Modify:
  - `scripts/robots/module_type.gd`: `section_axes`;
  - `scripts/robots/robot_module.gd`: `is_cut()`;
  - `scripts/robots/robot_body.gd`: `damage_cube`;
  - `scripts/robots/wheel_motion.gd` and `scripts/player_robot.gd`: steering
    wheels;
  - `data/modules/track.tres`, `data/modules/wheel.tres`: `section_axes`,
    `cube_health`.

**Interfaces:**
- Consumes: `WheelMotion` and `CarHandling` (Task 2), and the existing module
  states and scrap detaching (`RobotBody._destroy_module`).
- Produces:
  - **On `ModuleType`:** `@export var section_axes := Vector3i.ZERO`
    (Locomotion group), in module space. Zero means the module breaks by the
    usual states only. Each 1 marks an axis whose coordinate identifies a
    section:
    - `track` is `Vector3i(0, 0, 1)`: the cubes that share `z` form a section
      across the track's width and height;
    - `wheel` is `Vector3i(0, 1, 1)`: the cubes that share `y` and `z` form a
      section across the wheel's width. The wheel is one cube wide, so each
      of its cubes is a section.
  - **`RobotModule.is_cut() -> bool`:** true when `section_axes` is not zero
    and every footprint cube of some section is gone.
  - **In `RobotBody.damage_cube`:** a module that `is_cut()` is destroyed at
    once, by the same path as a module whose state reaches `DESTROYED`. It
    emits `module_state_changed(module, DESTROYED)`, goes through
    `_destroy_module`, and its remaining cubes come off as scrap.
  - **`WheelMotion.has_steering_wheels(robot: RobotBody) -> bool`:** true
    while a wheel ahead of the centre of mass is left. `PlayerRobot._drive_car`
    passes `steer_input` 0 when it is false.
  - **Toughness:** `track.tres` and `wheel.tres` get `cube_health` at least
    double their current 5.625. The exact number is the builder's.
- The M1 tank's tracks change with this rule, as the owner asked. If an M1
  check pins a track's health or how it breaks, its update is recorded in the
  evidence as the owner's decision, like the Task 2 ruling.

- [x] **Step 1: Write `tests/test_m2_stage3b.gd` with these checks.**
  - **Not cut:** a track that loses one cube in each of four different slices
    is not cut. It is not destroyed and the tank's mobility stays above 0.
  - **Cut:** a track that loses all four cubes of one slice is destroyed at
    once. `scrap_detached` is emitted, and the tank's mobility drops.
  - **Wheels:** a vehicle wheel that loses one cube is destroyed at once and
    comes off as scrap.
  - **Toughness:** the `cube_health` of `wheel.tres` and `track.tres` is at
    least twice that of `vehicle_chassis.tres` and at least 11.25.
  - **No steering:** with both front wheels destroyed, the vehicle at speed
    under full steer for 1 s changes its yaw by under 1 degree. With one front
    wheel left, it still yaws (Task 2's check stays).
  - **Enemies:** an enemy siege tank whose track is shot through one slice
    loses that track in a scene.
- [x] **Step 2:** run it. Expected: FAIL (`section_axes` missing).
- [x] **Step 3:** implement:
  - `section_axes` and `is_cut()`;
  - the check in `damage_cube`;
  - the steering wheels;
  - the data.
- [x] **Step 4:** run the new test (PASS), `test_m2_stage1` to
  `test_m2_stage3` and the M1 suites. Expected: PASS. Any M1 change follows
  the note above.
- [x] **Step 5: Captures and evidence.** Make native captures of the vehicle
  just after a wheel came off, and of an enemy tank after a track was cut.
  Write the evidence, then commit: "Make Scrap Arena wheels and tracks break
  by sections (M2 stage 3b)".

**Result:** done on 2026-12-26, by agent checks only; the owner has not shot a
wheel or a track in the game. `ModuleType.section_axes` (track `(0, 0, 1)`,
wheel `(0, 1, 1)`) and `RobotModule.is_cut()` make a wheel or a track break at
once, as scrap, when its missing cubes empty a section: any one of a wheel's
five cubes, the four cubes of one of a track's twelve slices. Before that they
keep working by the usual states. Their `cube_health` is 30.0, the owner's
number after the review (15.0 first), 4.8 times the vehicle chassis's. A
vehicle with no wheel ahead of its centre of mass goes straight at once, also
in the middle of a turn. An enemy siege tank shot through one slice of a track
loses that track and drives on its other. No M1 check needed changing.
`tests/test_m2_stage3b.gd` and every earlier suite pass. Evidence:
`projects/scrap-arena/evidence/m2-stage-3b.md`.

### Task 3c: Only detailed machines in the district

*(Added on 2026-12-26 at the owner's request; design goal 9.)*

**Output:**
- **Player choice.** In the district, key 1 starts a run with the vehicle, the
  default, and key 2 with the tank. Keys 3 and 4 do nothing there.
- **Enemies.** Every enemy is a siege tank. The final wave brings the leader,
  a tank at level 3, with one siege tank.
- **No dummy** in the district, and the HUD names only its two keys.
- **M1 unchanged.** The M1 arena keeps its four keys, its waves and its dummy.

**Files:**
- Create:
  - `tests/test_m2_stage3c.gd`
  - `data/robots/tank_leader.tres`
  - `data/enemies/tank_leader.tres`
- Modify:
  - `scripts/levels/arena_layout.gd`, `m1_level.gd`, `district_level.gd`;
  - `scripts/arena.gd`: design keys, waves, the dummy, the HUD hint;
  - `scripts/dev_run_options.gd`;
  - the M2 tests that staged the starter or the dummy in the district.

**Interfaces:**
- Consumes: `ArenaLayout` (Task 1), the vehicle (Task 2).
- Produces:
  - **`ArenaLayout`** gains:
    - `player_designs: Array[String]`: the designs keys 1, 2... choose; the
      first is the default;
    - `waves: Array`: each wave an `Array[String]` of enemy-type paths; the
      last is the final wave;
    - `has_dummy: bool`.
  - **`M1Level`** sets `Arena.PLAYER_DESIGNS`, `[Arena.WAVE_1,
    Arena.FINAL_WAVE]` and `true`, so M1 behaves as before.
  - **`DistrictLevel`** sets:
    - designs `[vehicle.tres, tank.tres]`;
    - wave 1 of three siege tanks, and a final wave of `tank_leader` and one
      siege tank;
    - `has_dummy = false`. `Arena.dummy` stays `null` there, and the HUD shows
      no dummy line.
  - **`Arena.player_design_path`.** An explicit path, set by a test or
    `--design`, is used as it is. With none set, the level's first design is
    used. A design key beyond the level's list does nothing.
    `--design=N` picks what key N picks in that arena.
  - **`run_waves`** defaults to the level's waves.
  - **`tank_leader`.**
    - Its robot design is `tank.tres`'s modules, each at level 3.
    - Its enemy type takes `siege_tank.tres`'s fields, with `leader = true`,
      `shots_per_weapon = 2` and the Warlord's tint.
  - **Scenarios.** Those that need the dummy quit with code 2 in the district,
    like those that need the house.
- **M2 tests that staged the starter or the dummy in the district.** They may
  keep the starter as an explicit fixture, or move to the vehicle, the tank or
  M1. Each change is named in the evidence. No M1 test changes.

- [x] **Step 1: Write `tests/test_m2_stage3c.gd` with these checks.**
  - **Default:** the district with no design set starts the vehicle.
  - **Keys:** key 1 restarts it with the vehicle and key 2 with the tank. Keys
    3 and 4 change nothing.
  - **Waves:** with enemies on, wave 1 brings three siege tanks. The final
    wave brings the leader (every module at level 3, `leader` true) and a
    siege tank.
  - **No cubes:** through a run, every module of every robot in the district
    has a model (`type.model != null`).
  - **No dummy:** `arena.dummy` is `null` in the district. The HUD hint names
    only the vehicle and the tank.
  - **M1:** `scenes/arena.tscn` starts the starter by default, keeps four
    keys, and spawns its dummy.
- [x] **Step 2:** run it. Expected: FAIL.
- [x] **Step 3:** implement, then update the M2 tests the change breaks.
- [x] **Step 4:** run the new test, `test_m2_stage1` to `test_m2_stage3b` and
  the M1 suites. Expected: PASS.
- [x] **Step 5: Captures and evidence.** Make native captures of wave 1 of
  siege tanks and of the leader in the district. Write the evidence, then
  commit: "Keep only detailed machines in the Scrap Arena district (M2 stage
  3c)".

**Result:** done on 2026-12-26, by agent checks only; the owner has not played
the district with the new keys or the tank leader. In the district key 1 starts
a run with the vehicle, the default, and key 2 with the tank; keys 3 and 4 do
nothing there, and `--design=N` picks what key N picks in the arena that
runs. Every enemy is a siege tank, and the final wave brings the leader,
`tank_leader`, the tank with every module at level 3, two shots a weapon and the
Warlord's tint, with one siege tank. The district has no dummy, and its HUD
hint names only `1 vehicle, 2 tank`. `ArenaLayout` carries the designs, the
waves and `has_dummy`, so the M1 arena keeps its four keys, its waves and its
dummy; `Arena.run_waves` is the level's own unless a check sets others. The
core is the one module without a model in the vehicle and the tank, so "no
cubes" holds for every module but the core. Making the tank's turret survive
the workshop took a one-line fix in `DesignRules.entry_of`, outside the files
this task listed. `tests/test_m2_stage3c.gd` and every earlier suite pass; the
M2 tests changed only as the evidence names, and no M1 test changed. Evidence:
`projects/scrap-arena/evidence/m2-stage-3c.md`.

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
- Consumes: `PieceType.surface` and `material`, the surface shader's `crack`,
  and the cel lighting (Task 3). Kit models and fragments draw with the
  surface materials, so they get the bands, the wear and the outlines. Each
  fragment copies its piece's `BuildingPiece.rest_frame`, as its doc comment
  says, so the wear stays where it was on the whole piece.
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

- [x] **Step 1: Write `tests/test_m2_stage4.gd` with these checks.**
  - **The M1 rule:** a kit wall on a kit floor slab on two kit pillars stands;
    breaking both pillars makes slab and wall fall.
  - **Fragments:** breaking a kit piece spawns one body per `frag_*` child of
    its fragments scene; all are settled static within 10 s.
  - **Small debris never blocks:** settled fragments under 1.0 m are on
    `DEBRIS`; the vehicle, and the starter on legs as a fixture, each driven forward
    through a debris pile advance more than 3 m in 2 s.
  - **Cracks:** `crack_amount()` is 0 at full health and above 0 below 60%.
  - **The catwalk:** dropped on an enemy staged beneath it, it damages the
    enemy (core or module health lower).
  - **Spawns stay clear (Review Focus 2):** after the workshop's full
    collapse, `_free_enemy_spot` returns spots where `_has_room` holds (the
    district has no dummy since Task 3c).
  - **M1 untouched:** `test_stage3` still passes.
- [x] **Step 2:** run it. Expected: FAIL.
- [x] **Step 3:** write `art/kit/build_kit.py`. It models each piece with
  bevels and detail, cuts each into fragments with planes (no run-time
  fracture), and exports. Run it, then import the models.
- [x] **Step 4:** implement the `PieceType`, `BuildingPiece`, `Building` and
  `FallingPiece` changes and the `DEBRIS` layer. Replace the district's
  blockout with the kit buildings and landmarks.
- [x] **Step 5:** run the new test (PASS) and the M1 suites (unchanged). Bench
  the workshop's full collapse:
  `godot --path . --resolution 1600x900 -- --bench-collapse`.
  Expected: p95 under 16.7 ms, and the M1 collapse bench on
  `res://scenes/arena.tscn` as in M1.
- [x] **Step 6:** native captures of a building standing, a wall broken into
  its fragments, a cracked piece and the catwalk falling on an enemy. Write
  the evidence and commit: "Build the Scrap Arena district from a kit of
  breakable pieces (M2 stage 4)".

**Result:** done on 2026-12-26, by agent checks only; the owner has not seen
the kit, broken a building of it or driven through its rubble. The district's
buildings, landmarks and props are built from 20 modelled pieces, each cut in
advance into 5 to 19 fragments by `art/kit/build_kit.py`; a broken piece splits
into its fragments, which settle as static debris, small ones on `DEBRIS`, and
a worn piece shows cracks below 60% of its health. Beyond the brief: a second
new layer, `FRAGMENTS`, so falling whole pieces pass through falling fragments;
fragments start as one body, falling over or spreading level, passing through
the pieces that frame the broken one; a fragment that only trembles in place is
at rest; the props are kit buildings too. `tests/test_m2_stage4.gd` and every
earlier suite pass; `test_m2_stage1` and `test_m2_stage3` changed as the
evidence names, and no M1 test changed. The workshop's collapse bench has p95
2.2 to 2.3 ms; the M1 house falls as in M1. Evidence:
`projects/scrap-arena/evidence/m2-stage-4.md`.

### Task 4b: The prototype machines become test fixtures

*(Added on 2026-12-26 at the owner's request; design goal 9.)*

**Output:**
- **Out of the game's data.** The prototype machines leave `data/`: the
  starter, the strider, the Warlord and the target dummy; the gunner, walker
  and Warlord enemy types; and every module type that only they use. They move
  to `tests/fixtures/prototypes/`, whose README says they are test fixtures,
  not game content.
- **The M1 arena becomes a test bench.** Nothing the game opens can reach it
  or a prototype machine: not the main scene, its keys, the workshop or
  salvage.
- **Tests unchanged in substance.** Every test checks what it checked before.

**Files:**
- Create: `tests/test_m2_stage4b.gd`, `tests/fixtures/prototypes/README.md`.
- Move: the prototype designs, enemy types and module types (`git mv`).
- Modify:
  - the game code that names them (`Arena` and `M1Level` constants, the M1
    hint, DevRunOptions);
  - the tests' paths.

**Interfaces:**
- Consumes: the district's designs and waves (Task 3c), and the kit (Task 4).
- Produces:
  - **Game content:** `data/robots/` holds only `vehicle.tres`, `tank.tres`
    and `tank_leader.tres`. `data/enemies/` holds only `siege_tank.tres` and
    `tank_leader.tres`. Every type in `data/modules/` is used by one of those
    designs.
  - **The core stays in `data/modules/`.** The vehicle and the tank use it.
  - **The M1 arena's designs, waves and dummy** come from the fixtures. Where
    its scene and level code live is the builder's: under `tests/`, or kept in
    place and marked as a bench. Either way, game code outside the M1 bench
    and the dev tools has no path into `tests/`.
  - **Dev tools.** DevRunOptions scenarios that need a prototype keep working
    on the M1 bench, and quit with code 2 when it is missing.
- **M1 tests.** Owner's decision, recorded in the evidence: an M1 test may
  change its paths, and where it reads a constant from, but nothing it checks.

- [x] **Step 1: Write `tests/test_m2_stage4b.gd` with these checks.**
  - **Game data:** `data/robots/` and `data/enemies/` hold exactly the files
    named above. Every `data/modules/` type is used by a game design, and
    every one except `core` has a model.
  - **No path in:** no file under `scenes/`, `data/` or `scripts/` names a
    file under `tests/`, except the M1 bench and DevRunOptions.
  - **The district:** a full run of the main scene never spawns a robot whose
    design lies outside `data/robots/`.
  - **The bench:** the M1 bench still starts the starter with its four keys
    and its dummy.
- [x] **Step 2:** run it. Expected: FAIL.
- [x] **Step 3:** move the files and update the references.
- [x] **Step 4:** run the new test, every M2 suite and the M1 suites, and the
  import. Expected: PASS. Also run the M1 benches on the M1 bench, as in M1.
- [x] **Step 5:** write the evidence, listing every test whose paths changed,
  then commit: "Move the Scrap Arena prototype machines out of the game into
  test fixtures (M2 stage 4b)".

**Result:** done on 2026-12-27; agent checks, not the owner's acceptance.
The starter, strider, dummy and Warlord designs, the gunner, walker and Warlord
enemy types and the module types only they use moved with `git mv` to
`tests/fixtures/prototypes/`, with a README. `data/` now holds only the
vehicle, the tank and the leader tank, and their types. The M1 arena stays in
`scenes/arena.tscn`, marked as the M1 test bench; `M1Level` holds its fixture
paths and registers their module types (`ModuleCatalog.register_folder`). A
run of the main scene meets no fixture, and only the two benches and
DevRunOptions may name `tests/`. The workshop scenarios now quit with code 2
outside the bench. Two faults surfaced and were fixed: a load-order cycle in
the kit (`Building`'s preloads, there since Task 4), and `test_stage6`'s
final-wave check, which sorted `StringName`s, not alphabetical in Godot 4.8.
Every suite passes with the same checks as before. Evidence:
`projects/scrap-arena/evidence/m2-stage-4b.md`.

### Task 5: Effects and camera shake

**Output:**
- **Hits:** sparks on metal and robots, dust and chips on brick and concrete,
  shards on glass.
- **Breaks and collapses:** dust clouds.
- **Heavy impacts:** a short camera shake that never moves the aim.
- **Limits:** every effect has a lifetime and a cap.
- **Drawn in the cel look** (Task 3): dust and smoke as puffs with hard bands
  of light, sparks as bright streaks, chips and shards in flat colours.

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

- [x] **Step 1: Write `tests/test_m2_stage5.gd` with these checks.**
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
- [x] **Step 2:** run it. Expected: FAIL.
- [x] **Step 3:** implement the effect scenes, `ImpactEffects`, the
  connections, `struck`, and the shake on strikes above a damage threshold
  (the threshold is the builder's).
- [x] **Step 4:** run the new test (PASS) and the M1 suites (unchanged).
  Bench the workshop's full collapse with every effect on, and a fight in the
  district. Expected: p95 under 16.7 ms in both.
- [x] **Step 5:** native captures and short clips of a wall shot through
  (dust, chips), glass breaking, sparks on an enemy, and an enemy's telegraph
  seen through dust, to check it still reads. Write the evidence and commit:
  "Add Scrap Arena impact effects and camera shake (M2 stage 5)".

**Result:** done on 2026-12-27; agent checks, not the owner's acceptance.
`ImpactEffects` keeps 24 one-shot `GPUParticles3D` bursts a kind, made with the
arena and reused oldest first, each ended by its own timer: sparks, dust,
chips and shards from hits by the surface of the mesh under the shot, dust
clouds from breaks and falls, drawn in the cel look by three effect shaders.
Dust draws under telegraphs (render priority), after the first capture showed
it hiding the siege tank's line. Every falling body reports `struck`; strikes
from 50 damage throw dust and shake the camera, fully at 300 and within 10 m,
none from 45 m, values taken from the strikes of two collapses. The shake
moves the view through the camera's offsets and `get_aim_point` takes it off.
A frame looks at 48 hits at most. Every suite passes, the new one with five
deliberate breaks each caught. The benches' p95 stay under 16.7 ms, 12.4 ms
at most on a busy machine, with a copy of the code before run in turns to
compare. Open: the owner's
look and feel, the 10 s freeze of Task 4 in some collapse runs, and
`test_m2_stage3c`'s wait for a reloaded scene, unreliable under load before
this stage too. Evidence: `projects/scrap-arena/evidence/m2-stage-5.md`.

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

- [x] **Step 1: Write `tests/test_m2_stage6.gd` with these checks.**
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
- [x] **Step 2:** run it. Expected: FAIL.
- [x] **Step 3:** implement it.
  - Read `get_slide_collision` after `move_with` and use the closing speed
    along the contact normal.
  - Cubes at the contact point take the vehicle's share, with `RAM_SHARE` if
    the contact module has `ram`.
  - Light pieces get `knock_over`, then add bursts and shake.
- [x] **Step 4:** run the new test (PASS) and the M1 suites (unchanged).
- [x] **Step 5:** native captures and a clip of the vehicle ramming through a
  fence and into an enemy. Write the evidence and commit: "Let the Scrap Arena
  vehicle ram robots and props (M2 stage 6)".

**Result:** done on 2026-12-27; agent checks, not the owner's acceptance.
`RamRule`: from 4 m/s a blow of mass x closing speed x 0.0125 (56 for the
vehicle at 14 m/s, about two thirds of a brick wall), the vehicle's cubes where
it touched taking 0.5 of it, 0.15 where they are its ram's, once per collider
per 0.5 s. `PlayerRobot._ram`, after `move_with` in car handling only, reads
the slide contacts: robots and standing pieces take the blow, light props
(`PieceType.light`: fence panels, light poles, barriers) are knocked over whole
(`Building.knock_over`) and thrown ahead while the vehicle keeps about 0.95 of
its speed through them, floors, loose bodies and cooling colliders are not
rammed. `ImpactEffects.on_rammed` throws what a shot would there, bigger, and
shakes the camera from any ram, fully at 60; `teleport_player` now stops the
car. A full-speed ram costs the ram 8.4, the side 28 (a chassis cube and most
of a wheel cube). After the controller's rulings, a knocked prop lets the
vehicle through only until it has settled clear of it (kept while the vehicle
is inside, ended at once on DEBRIS), and a check shows a tank driving at the
vehicle closing at 19.6 m/s against 14 standing, a blow of 78.4 against 56.
After the task review, a contact is taken along the level part of its normal
(`RamRule.side_of`), and one on a robot's underside along the line between
the two, so a full-speed ram on a standing or oncoming siege tank counts from
every start gap swept over one tick's travel. Every suite passes, the new one
with each deliberate break caught; captures and a clip of the vehicle through
a fence and into a siege tank. Open: the owner's feel and the balance,
settled rubble stopping the vehicle dead, and, for Task 7, how fast a knocked
prop flies and the effects hidden behind the vehicle. Evidence:
`projects/scrap-arena/evidence/m2-stage-6.md`.

### Task 7: Review with the owner

**Output:** the design's three results: the agent's checks pass, the
behaviour is visible in the game, and the owner accepts it after playing.

- [x] **Step 1: Run every suite.** That is M1's `test_stage1` to
  `test_stage6`, `check_physics_engine`, and `test_m2_stage1` to
  `test_m2_stage6` with `test_m2_stage3b`, `test_m2_stage3c` and
  `test_m2_stage4b`. Expected: all PASS, exit 0.
- [x] **Step 2: Measure** in the district a fight
  (`-- --bench=500 --bench-frames=12000 --enemies`), the same fight with the
  player's vehicle driven at the enemies, ramming them
  (`-- --bench=500 --bench-frames=12000 --bench-drive`, which also reports
  the rams), and the workshop's full collapse with effects
  (`-- --bench-collapse`), three runs each, at `--resolution 1600x900`.
  Expected: p95 under 16.7 ms.
- [x] **Step 3: Capture** the design's list:
  - the vehicle in the district, and cornering;
  - a wall shot through;
  - the catwalk falling on an enemy;
  - the vehicle ramming;
  - glass breaking;
  - sparks on a robot;
  - the same view in the M1 arena and the district;
  - the district next to the reference render, with the differences named.

  Add short clips for motion.
- [x] **Step 4: The owner plays it** and answers whether the game has its
  look, judged in the game rather than in the render, and whether destroying
  things is fun.
- [x] **Step 5: Close out.** Write `evidence/m2-stage-7.md`, update this plan,
  `overview.md` and the README decision log, and commit.

**Result:** done on 2026-12-28; the owner accepts M2 part 1. Steps 1 to 3 ran
on 2026-12-27, all suites passing and every bench's p95 under 16.7 ms. The
owner ruled the guns too fragile: their cubes went to `cube_health` 60. The
review's first case was fixed in two rounds (`4da477e`, `e4e62b4`): a falling
piece that comes to rest on a robot is held there, not frozen, so it never
hangs in the air or pins the robot. The owner could not test with three siege
tanks firing, so `-- --hold-fire` now keeps every enemy of the waves from
attacking (`test_m2_stage7_hold_fire`). Playing with it, the owner judged
the look good in the game and the destruction good, with one finding: some
buildings and materials do not break easily with the current guns.
Explosions, not yet in the game, come with the chains plan
(`docs/scrap-arena/chains-plan.md`), whose play test judges that again.
Nothing was retuned. The detailed items left for the owner stay as built,
open. Evidence: `projects/scrap-arena/evidence/m2-stage-7.md`.

## Dependencies

1 comes first. 2 and 3 need 1 and are independent of each other. 3b needs 2
and runs after 3, as both change the robot modules. 3c runs after 3b. 4 needs
3 and 3c. 4b runs after 4. 5 needs 4 and 4b, and 6 needs 2, 3b, 4 and 4b. 7
comes last.
