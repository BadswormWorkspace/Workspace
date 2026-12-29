# Scrap Arena cube structures, plan 1a: cube pieces and the scale test

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every kit piece is cut into 0.5 m cubes and drawn and collided from
them, a cube ground grid exists, and a bench measures both at the proving
city's scale, so the architecture of part 1 is settled on numbers.

**Architecture:** The kit script cuts each piece into one mesh per cube, as
`art/vehicle/build_vehicle.py` cuts the vehicle. In the game, a `PieceView`
draws a piece's standing cubes as one mesh and collides them as the fewest
boxes (`ModuleView.cover`), as `ModuleView` does for robot modules.
`BuildingPiece` uses it when its type has a cube model. A `GroundGrid` stores
the ground as what it was built as plus the cubes removed, and draws and
collides it in chunks. A standalone bench scene fills a square kilometre with
both and measures a drive, a collapse and a dig. **No game rule changes in
this plan.** Pieces still take health as a whole and break into their
fragments, and every existing suite passes unchanged. The rules come in plan
1b, written once this plan's numbers are in.

**Tech Stack:** Godot 4.8 (GDScript, Jolt), Blender 5.3 (Python).

**Spec:** `docs/scrap-arena/destructible-world-design.md`, part 1 ("Pieces
are cut into cubes", "Each piece keeps its own grid", "Scale comes first"),
approved by the owner on 2026-12-28.

**Execution:** subagent-driven (`superpowers:subagent-driven-development`),
chosen by the owner on 2026-12-28.

**Status:** done. Tasks 1 to 6 are done and the gate passed (Task 6's Result
below, measured again after the whole-branch review's ground fix). Pull
request #16 (issue #8), `qa: approved`, was merged into `concept/scrap-arena`
on 2026-12-29 (`5bce0ba`). Tasks 2 to 6 were handed over to staff on
2026-12-28; see `docs/scrap-arena/cube-structures-1a-handoff.md` for the
decisions taken until then. The clean-up after it is issue #18.

## Global Constraints

- Work in a worktree, as another chat commits on `concept/scrap-arena` in the
  main checkout:
  `git worktree add .claude/worktrees/cube-structures-1a -b cube-structures-1a concept/scrap-arena`,
  then `git config branch.cube-structures-1a.parent concept/scrap-arena`.
  Import the project once in the worktree
  (`godot --headless --path projects/scrap-arena/game --import`). The pull
  request goes to `concept/scrap-arena`.
- `godot` stands for `<godot-4.8-console-exe>`, the Godot 4.8 console
  executable on the machine, and `blender` for `<blender-5.3-exe>`, the
  Blender 5.3 executable. Game commands run from `projects/scrap-arena/game`.
- Paths that start with `game/` or `art/` are relative to
  `projects/scrap-arena/`; paths that start with `docs/` are relative to the
  repository root.
- Commit by exact path only: `git add -- <paths>` then `git commit -- <paths>`.
  Never a plain `git commit`, and never `workspace/workspace.json`.
- Every suite after each task:
  `for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > /dev/null || echo "FAIL $t"; done`
  prints nothing.
- Every new script's `.uid` file, made by the import, is committed with the
  script.
- Cubes are 0.5 m. A piece's cell `(i, j, k)` spans
  `-size / 2 + (i, j, k) * 0.5` to `-size / 2 + (i + 1, j + 1, k + 1) * 0.5`
  in the piece's model space (before its yaw), and its mesh is named
  `cell_i_j_k`, centred on the cell.
- Frame target: p95 under 16.7 ms at `--resolution 1600x900` on the
  development machine, rendered, not headless. Load target: under 20 s
  (`proving-city-design.md`, agent's call).
- The look stays the M2 cel look. A piece drawn from cubes must look the same
  as the piece drawn whole.
- Repository content in English, with no volatile totals. Evidence goes in
  `projects/scrap-arena/evidence/cubes-stage-<n>.md`, captures in
  `workspace/2026-12-25_scrap-arena/captures/cubes-stage-<n>-*.png`.

## Review Focus

1. **A piece turned a quarter** (`yaw_quarters` 1 or 3) draws and collides
   its cubes turned with it, its collider covering the same world box as
   before. Tested in Task 3.
2. **A painted copy of a type** (`DistrictBuildings.painted`) draws its cubes'
   main surface in the paint. Tested in Task 2.
3. **A cube-drawn piece that falls** (`FallingPiece.replace`) keeps its
   hidden cubes hidden and its wear pinned, and `PieceView` still rebuilds its
   colliders on the falling body. Tested in Task 3.
4. **A ground cell removed on a chunk border** rebuilds both chunks, and only
   them. Tested in Task 4.
5. **A type without a cube model** (the M1 house's boxes, the graybox
   pieces) draws and collides exactly as today. Tested in Task 3.

---

### Task 1: The kit cut into cubes

**Files:**
- Modify: `projects/scrap-arena/art/kit/build_kit.py` (the docstring, `main`,
  and a new cube pass beside the fragment pass)
- Create: `projects/scrap-arena/game/data/models/kit/<piece>_cubes.glb`, one
  for each piece of `PIECES`, by running the script
- Modify: `projects/scrap-arena/game/scripts/structures/piece_type.gd`
- Create: `projects/scrap-arena/game/tools/apply_kit_cubes.gd`
- Modify: `projects/scrap-arena/game/data/structures/*.tres`, every kit type,
  by running the tool
- Test: `projects/scrap-arena/game/tests/test_cubes_kit.gd`

**Interfaces:**
- Produces:
  - `PieceType.cube_model: PackedScene`, exported, null for types without a
    model;
  - `PieceType.cube_cells() -> Array[Vector3i]`, the cells named by the cube
    model's meshes, sorted by y, then z, then x;
  - `PieceType.cube_pieces() -> Dictionary`, mapping `Vector3i` to `Mesh`,
    with each mesh's surfaces drawn with the type's materials as
    `_with_materials` does, made once;
  - `static PieceType.cell_center(cell: Vector3i, piece_size: Vector3) -> Vector3`,
    in model space;
  - `const PieceType.CELL := 0.5`.

- [x] **Step 1: Write the failing test** `tests/test_cubes_kit.gd`
  (`extends SceneTree`, the `_expect` pattern of `tests/test_m2_stage7_hold_fire.gd`).
  For every `data/structures/*.tres` whose `model` is set, check:
  - `cube_model` is set, and `cube_cells()` is not empty;
  - every cell lies in the grid `type.size / PieceType.CELL`;
  - the bounds of all cube meshes, each placed at `cell_center`, equal the
    bounds of `model_mesh()` within 0.01 m;
  - every cube mesh's surfaces are named after a surface of
    `Look.MATERIALS` or `&"cut"`;
  - `storage_tank`: the cell at the middle of its grid is not a cube (it is
    hollow);
  - `window_wall`: at least one cube has a `glass` surface.
- [x] **Step 2: Run it to verify it fails:** `godot --headless --path . -s res://tests/test_cubes_kit.gd`.
  Expected: a parse error on `cube_model`.
- [x] **Step 3: The cube pass in `build_kit.py`.**
  - `cubes_of(piece_id, mesh, slots, cutter) -> dict` maps `(i, j, k)` to a
    bmesh: the piece's mesh intersected with each cell of its box, the cut
    faces taking a material named `cut`.
  - A cell is a cube when its intersection has a volume of at least
    `MIN_CUBE_VOLUME = 0.001` m³. Smaller scraps, and geometry outside the
    box (the light pole's arm, the stairs' handrails), join the nearest
    cube.
  - `export_cubes(piece_id, cubes, slots, collection)` writes
    `game/data/models/kit/<piece>_cubes.glb`, each mesh named `cell_i_j_k`
    and centred on its cell.
  - `main` runs the cube pass after the fragment pass, for every piece or
    those of `--only`. It prints each piece's cube count and the triangles of
    its cubes, and keeps the fragments exported as today.
  - Reuse the vehicle's `Cutter` and `islands_of` approach, or slice by
    planes, whichever cuts the whole kit in reasonable time. Write the time
    taken in the evidence.
- [x] **Step 4: Run** `blender -b --factory-startup -P ../art/kit/build_kit.py`,
  then `godot --headless --path . --import`.
  Expected: one `_cubes.glb` per piece, and no import error.
- [x] **Step 5: Add to `piece_type.gd`** the interfaces above. Add
  `&"cut": preload("res://data/materials/cut.tres")` to `Look.MATERIALS`,
  with a new `data/materials/cut.tres`: the surface shader, albedo
  `Color(0.16, 0.14, 0.12)`, no wear.
- [x] **Step 6: Write `tools/apply_kit_cubes.gd`** (`extends SceneTree`).
  For every `data/structures/*.tres` with a model, it sets `cube_model` to
  `data/models/kit/<id>_cubes.glb` and saves with `ResourceSaver`. Run it with
  `godot --headless --path . -s res://tools/apply_kit_cubes.gd`.
- [x] **Step 7: Run the test.** Expected: `cubes kit: PASS`. Then the whole
  suite: unchanged, as nothing reads the cubes yet.
- [x] **Step 8: Commit** the script, the `_cubes.glb` files with their
  `.import` files, `piece_type.gd`, `look.gd`, `cut.tres`, the tool, the
  `.tres` files and the test:
  "Cut the Scrap Arena kit into cubes (cube structures 1a, task 1)".

### Task 2: `PieceView`, a piece drawn and collided from its cubes

**Files:**
- Create: `projects/scrap-arena/game/scripts/structures/piece_view.gd`
- Test: `projects/scrap-arena/game/tests/test_cubes_view.gd`

**Interfaces:**
- Consumes: Task 1's `PieceType.cube_cells`, `cube_pieces` and `cell_center`;
  `ModuleView.cover(cells: Array[Vector3i]) -> Array[AABB]`;
  `BuildingPiece.JOINT`.
- Produces `class_name PieceView extends RefCounted`:
  - `func _init(piece_type: PieceType, parent: Node3D) -> void` builds
    `mesh` and `colliders` as children of `parent`, every cell standing;
  - `var mesh: MeshInstance3D`, one `ArrayMesh` with one surface per material
    (the cube pieces merged, each placed at its `cell_center`);
  - `var colliders: Array[CollisionShape3D]`, the `cover` boxes of the
    standing cells. On the faces at the outside of the piece's box they are
    inset by `BuildingPiece.JOINT / 2` on x and z, as today's narrow box is.
    Tops and bottoms stay full.
  - `func is_standing(cell: Vector3i) -> bool`;
  - `func standing_count() -> int`;
  - `func hide_cell(cell: Vector3i) -> void`. The cube is no longer drawn and
    no longer standing. It does not rebuild the colliders.
  - `func rebuild_colliders() -> void` rebuilds them under the node the
    colliders are now children of, which after a fall is the falling body.
  - `func cube_mesh(cell: Vector3i) -> Mesh`, for plan 1b's fragments;
  - `func cube_transform(cell: Vector3i) -> Transform3D`, in the piece's
    space.
  - The mesh keeps the shared materials of `PieceType` (no copy for each
    piece), so the wear and cracks of `surface.gdshader` and the outline pass
    work as they do on whole pieces. How a cube is hidden is the
    implementer's choice within that: collapsing its vertices in place
    (`RenderingServer.mesh_surface_update_vertex_region`), or rebuilding the
    surfaces without it. Record each cube's vertex ranges if needed.

- [x] **Step 1: Write the failing test** `tests/test_cubes_view.gd`:
  - for `brick_wall`, a `PieceView` on a `StaticBody3D` in the tree has
    `standing_count() == type.cube_cells().size()`;
  - each standing cell's centre lies in exactly one collider box;
  - the colliders' union is `type.size - Vector3(BuildingPiece.JOINT, 0, BuildingPiece.JOINT)`,
    centred;
  - after `hide_cell` of a cell in the wall's middle and `rebuild_colliders`,
    a physics ray along z through that cell's centre hits nothing, while
    before it hit;
  - after `hide_cell`, no triangle of the mesh with an area over 1e-6 m²
    lies inside that cell's box shrunk by 1 mm (a collapsed cube's triangles
    have none);
  - `DistrictBuildings.painted(container, Color(0.2, 0.33, 0.52))` draws its
    main surface with `paint(Color(0.2, 0.33, 0.52))` (Review Focus 2);
  - the mesh's surface count equals the number of distinct materials among
    the type's cube pieces.
- [x] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `PieceView`.
- [x] **Step 3: Implement `PieceView`** with the interfaces above.
- [x] **Step 4: Run the test** (`cubes view: PASS`), then the whole suite
  (unchanged).
- [x] **Step 5: Commit** `piece_view.gd` and the test:
  "Draw and collide Scrap Arena pieces from their cubes (cube structures 1a, task 2)".

### Task 3: The district's pieces drawn from cubes

**Files:**
- Modify: `projects/scrap-arena/game/scripts/structures/building_piece.gd`
  (`setup`)
- Test: `projects/scrap-arena/game/tests/test_cubes_district.gd`

**Interfaces:**
- Consumes: Task 2's `PieceView`.
- Produces: `BuildingPiece.cubes: PieceView`, null for a type without a cube
  model. When it is set, `view` is `cubes.mesh`, and the piece's colliders are
  `cubes.colliders` in place of `Graybox.box_collider(narrow)`.
  `FallingPiece.replace` keeps working unchanged: it reparents every child.

- [x] **Step 0: Captures before.** Before any change in this task:
  `godot --path . --resolution 1600x900 -- --capture=<path> --scenario=overview`
  and `--scenario=kit-standing`, saved as
  `captures/cubes-stage-1-overview-before.png` and
  `cubes-stage-1-kit-standing-before.png`.
- [x] **Step 1: Write the failing test** `tests/test_cubes_district.gd`, in a
  district (`scenes/district.tscn`, `Arena.enemies_enabled = false`):
  - every piece of every `Building` whose type has a cube model has `cubes`
    set, with `standing_count()` equal to its type's cube count;
  - the union of each such piece's colliders, in the world, is its box
    narrowed by `JOINT` on x and z, turned pieces included (Review Focus 1:
    find one with `yaw_quarters` odd, such as a wall of the annex's side);
  - hide a cube of a light pole, then `Building.knock_over(pole, Vector3(4, 0, 0))`.
    After it settles, the falling body draws `pole.cubes.mesh`, the hidden
    cube is still hidden, and `rebuild_colliders()` puts its boxes on the
    body (Review Focus 3);
  - in the M1 arena (`scenes/arena.tscn`) the house's pieces have no `cubes`,
    and each has one box collider of its narrow size (Review Focus 5).
- [x] **Step 2: Run it to verify it fails.** Expected: FAIL on `cubes` being
  null.
- [x] **Step 3: Implement** in `BuildingPiece.setup`.
- [x] **Step 4: Run the test, then the whole suite.** Every M1 and M2 suite
  must pass unchanged. A suite that fails points to a behaviour that changed,
  so it is fixed in the code, not in the suite. If a suite's expectation
  really depends on the whole-piece collider (it should not), stop and report.
- [x] **Step 5: Captures after.** The same two captures, as `-after.png`.
  Each pair must look the same. A seam, a
  missing outline, or an outline drawn on inner cut faces is fixed before
  the task ends. Name every difference left in the evidence.
- [x] **Step 6: Run the M2 benches** of `evidence/m2-stage-7.md`, Step 2:
  `--bench=500 --bench-frames=12000 --enemies`, the driven bench and
  `--bench-collapse`, once each. Record them against the stage 7 numbers.
- [x] **Step 7: Commit** `building_piece.gd`, the test and the captures:
  "Draw the Scrap Arena district's pieces from their cubes (cube structures 1a, task 3)".

### Task 4: `GroundGrid`, the ground as cubes

**Files:**
- Create: `projects/scrap-arena/game/scripts/ground/ground_grid.gd`
- Test: `projects/scrap-arena/game/tests/test_ground_grid.gd`

**Interfaces:**
- Produces `class_name GroundGrid extends Node3D`:
  - `const CELL := 0.5`, `const DEPTH := 6` (layers, 3 m),
    `const CHUNK := 32` (columns along x and z; the implementer may change it,
    naming the change in the evidence);
  - `func setup(columns: Vector2i, top_material: Callable) -> void`. The grid
    spans `columns * CELL` from the node's origin along +x and +z. Its cells
    are `Vector3i(x, y, z)`, with `y` from `-DEPTH` to `-1`, spanning
    `y * CELL` to `(y + 1) * CELL`. `top_material.call(x, z)` gives the top
    layer's material (`&"asphalt"` or `&"concrete"`), and the layers below
    are `&"dirt"`. Below `-DEPTH` lies the bed, which cannot be removed and
    collides as one plane.
  - `func is_solid(cell: Vector3i) -> bool`;
  - `func material_at(cell: Vector3i) -> StringName`, `&""` when empty or
    outside;
  - `func remove_cell(cell: Vector3i) -> bool`, false when the cell is
    outside, the bed, or already gone;
  - `func cell_at(point: Vector3) -> Vector3i`;
  - `func chunk_of(cell: Vector3i) -> Vector2i`;
  - `func removed_count() -> int`;
  - `signal chunk_rebuilt(chunk: Vector2i)`.
  - Storage is the built state plus a dictionary of removed cells: memory
    grows with the cells removed, not with the grid's size. A chunk never dug
    is drawn and collided as its flat layers. A dug chunk draws only the faces
    between solid and empty cells, and collides as `ModuleView.cover` boxes
    of its solid cells. Removing a cell rebuilds its chunk, and the
    neighbouring chunk when the cell lies on their border.
  - Materials draw with `Look.MATERIALS`. Add `&"dirt"` there, with a new
    `data/materials/dirt.tres` on the surface shader, a dry brown
    `Color(0.42, 0.33, 0.24)` *(agent's value)*.

- [x] **Step 1: Write the failing test** `tests/test_ground_grid.gd`, with a
  64 x 64 grid whose top is concrete where `x < 32` and asphalt elsewhere:
  - every cell of every layer is solid, the top material follows the
    callable, the layers below are dirt, and `removed_count() == 0`;
  - remove the top cell at (40, -1, 40): it is no longer solid, and a
    physics ray straight down through its centre hits at y = -0.5 instead of
    0;
  - remove the cell at (31, -1, 10), on the border of chunks (0, 0) and
    (1, 0): `chunk_rebuilt` fires once for each of the two and for no other
    chunk (Review Focus 4);
  - removing the same cell again, or a cell at y = -7, returns false;
  - a 2000 x 2000 grid sets up with `removed_count() == 0`, and its storage
    holds no array or dictionary sized by its cells. Read this off the
    implementation in the review, not by a timing in the test.
- [x] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `GroundGrid`.
- [x] **Step 3: Implement `GroundGrid`** and the dirt material.
- [x] **Step 4: Run the test** (`ground grid: PASS`), then the whole suite.
- [x] **Step 5: Commit** `ground_grid.gd`, `look.gd`, `dirt.tres` and the test:
  "Add the Scrap Arena cube ground grid (cube structures 1a, task 4)".

### Task 5: The scale bench

**Files:**
- Create: `projects/scrap-arena/game/scripts/bench/scale_bench.gd`
- Create: `projects/scrap-arena/game/scenes/scale_bench.tscn` (root: a
  `Node3D` with `scale_bench.gd`)
- Test: `projects/scrap-arena/game/tests/test_scale_bench.gd`

**Interfaces:**
- Consumes: Task 3's cube-drawn `BuildingPiece`, Task 4's `GroundGrid`,
  `DistrictBuildings.workshop()`, `annex()`, `catwalk()`, `water_tower()`,
  `Building.build_from`, `Building.break_piece`. The bench has no `Arena`, so
  it sets the look as `DistrictLevel.build_environment` does, on its own
  nodes: `Look.set_cel_look(1.0)`, a `WorldEnvironment` with
  `Look.environment()`, `Look.sun()`, and `Look.add_outlines(camera)` on its
  camera.
- Produces `class_name ScaleBench extends Node3D`:
  - `const CITY_SIZE := 1000.0`, `const LOT := 40.0`, `const STREET := 12.0`,
    `const SEED := 2812`,
    `const TOWER_STOREYS := 10`, `const DRIVE_SPEED := 29.2` (m/s, the
    vehicle's 105 km/h of `speeds-design.md`),
    `const DIG_PER_SECOND := 60`, `const PHASE_FRAMES := 1200`;
  - `var city_size := CITY_SIZE`, which a check may lower;
  - `var ground: GroundGrid`, `var buildings: Array[Building]` and
    `var tower: Building`, set by `build()`;
  - `func build() -> void`. It lays a `GroundGrid` over `city_size`, asphalt
    on streets and concrete on lots. Lots are `LOT` squares on a grid of
    `LOT + STREET`. On each lot it puts one of the four district building
    layouts, chosen by `RandomNumberGenerator` with `SEED`, translated, not
    turned, so its bounds centre on the lot. On the lot at the city's centre
    it puts a tower instead: the
    workshop's bay stacked `TOWER_STOREYS` high on `Building.GROUND_STOREY`
    and `UPPER_STOREY`, in `tower_placements(storeys: int) -> Array[Dictionary]`.
  - `func run_phase(phase: StringName, frames: int) -> Dictionary` runs one of:
    - `&"drive"`: the camera at 2 m above a street, moving along a loop of
      streets at `DRIVE_SPEED`, looking ahead;
    - `&"collapse"`: the camera 60 m from the tower, every ground-storey
      piece of the tower broken at the first frame;
    - `&"dig"`: the camera at street level, `DIG_PER_SECOND` cubes removed a
      second within 40 m of it, by an RNG seeded with `SEED`. Half are piece
      cubes (`hide_cell`, then `rebuild_colliders` on that piece) and half
      ground cells (`remove_cell`).

    It returns `{frame_ms: PackedFloat32Array, draw_calls: PackedInt32Array, piece_rebuild_us: PackedFloat32Array, chunk_rebuild_us: PackedFloat32Array}`.
  - Run as the scene, it builds, records the load time to the first frame,
    runs the three phases, prints one report line per phase and quits. Each
    line gives mean, p50, p95 and max frame ms, p95 draw calls, and mean and
    max rebuild µs. It also prints the static memory, the video memory, the
    load time, and the count of pieces, cubes and chunks.
  - Visibility ranges on pieces and chunks are allowed, and the evidence
    names those used. Distant stand-ins are not built in this plan.

- [x] **Step 1: Write the failing test** `tests/test_scale_bench.gd`: a
  `ScaleBench` with `city_size = 120.0` builds lots and a tower. Then
  `run_phase` for each phase over 30 frames returns 30 frame times. After
  `dig`, some piece has fewer standing cubes than its type and
  `removed_count() > 0`. After `collapse`, the tower has falling or fallen
  pieces.
- [x] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `ScaleBench`.
- [x] **Step 3: Implement `ScaleBench`** and the scene.
- [x] **Step 4: Run the test** (`scale bench: PASS`), then the whole suite.
- [x] **Step 5: Commit** `scale_bench.gd`, the scene and the test:
  "Add the Scrap Arena scale bench at the proving city's size (cube structures 1a, task 5)".

### Task 6: Measure, record, and the gate

**Files:**
- Create: `projects/scrap-arena/evidence/cubes-stage-1.md`
- Create: `workspace/2026-12-25_scrap-arena/captures/cubes-stage-1-scale-*.png`
- Modify: this plan's Result line

- [x] **Step 1: Run the bench three times**, rendered, on an otherwise idle
  machine: `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`.
  Capture a frame of each phase.
  As run, the machine was not idle: no other Godot or Blender process ran, but
  the usual apps stayed open and the CPU was at 24% before the runs (the
  evidence's "Scale bench" lists them).
- [x] **Step 2: Write the evidence:**
  - the kit's cut time and cube counts from Task 1;
  - the before and after captures from Task 3, with the M2 benches against
    stage 7;
  - the three bench runs, in full;
  - whether every phase's p95 is under 16.7 ms in every run, and whether the
    load is under 20 s;
  - the techniques used (visibility ranges, chunk size).
- [x] **Step 3: The gate.**
  - If both targets hold, write the Result line and the next step: plan 1b
    (damage per cube, pieces that split, parts that stand or fall, fragments
    retired), written from these numbers.
  - If either fails, stop. Write what fails, by how much and in which phase,
    with the next techniques in the design's order: distant stand-ins, then
    lower density, then a smaller fully built area. These go to the owner
    before part 1 goes on, as the design asks.
- [x] **Step 4: Commit** the evidence, the captures and this plan. Push
  `cube-structures-1a` and open the pull request to `concept/scrap-arena`,
  with the gate's outcome in its body. It is merged after the owner has seen
  the numbers and the captures.
  Done from branch `8-cube-structures-1a` (issue #8) as pull request #16,
  merged on 2026-12-29.

**Result:** the gate passed on 2026-12-28. The 1 km city of the scale bench
(7536 pieces drawn and collided from 619016 cubes over 3969 ground chunks)
ran three times rendered at 1600x900 on the development machine, after the
whole-branch review closed the T-junctions in the ground (`29800b2`): p95
drive 10.143 to 10.304 ms, collapse 10.434 to 10.942 ms, dig 7.813 to 8.125
ms, every one under 16.7 ms; load 6.72 to 6.97 s, under 20 s. No visibility
ranges, levels of detail or stand-ins were used; the city needs two engine
capacity limits raised in `project.godot`. The three runs before that fix
(p95 at most 10.863 ms, load at most 6.70 s) had, in one run, two
unexplained stalls (1.3 s in the drive, 3.5 s in the collapse) that no run
since has had.
Besides the plan's tasks, task 3a hollowed the water tower's tank and roof
cone, the owner's decision. Evidence: `projects/scrap-arena/evidence/cubes-stage-1.md`,
"Scale bench", with the captures `cubes-stage-1-scale-*.png`.

**Next:** plan 1b, the rules of part 1: damage per cube, pieces that split,
parts that stand or fall, fragments retired. It is written from these
numbers, and from the costs they leave to plan for ("Known costs for plan
1b" in the evidence): a batched `hide_cell` for blasts, since each hide
re-uploads the piece's whole mesh; the slope of `remove_cell` in a heavily
dug chunk; the first `PieceView` of a type paid at load; the hit-surface
lookup kept on a piece's mesh, stale after a hide; and the stalls, watched
for in its play tests.
