# Cube structures stage 1 evidence

Date: 2026-12-28. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Blender
5.3.1. Plan: `docs/scrap-arena/cube-structures-plan-1a.md`, on branch
`cube-structures-1a` from `aac7bce`.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `blender` for
`C:/Program Files/Blender Foundation/Blender 5.3/blender.exe` and `<scratch>`
for a folder outside the repository.

## Kit cut into cubes

Task 1 of the plan. Every kit piece's model is cut into 0.5 m cubes by
`art/kit/build_kit.py`, exported as `data/models/kit/<piece>_cubes.glb`, and
every piece type of `data/structures/` with a model has it as its
`cube_model`. Nothing in the game draws the cubes yet; task 2's `PieceView`
will.

### The cut

- **After the fragment pass**, for each piece, which is exported as before.
  The piece's joined mesh (every part with its bevels, in piece space) is
  split into its connected shells, its parts. Every 0.5 m cell touching the
  model's bounds, in the piece's box or out of it, is intersected with the
  parts whose box reaches into the cell, by the exact boolean the fragments
  use (`Cutter`, now given the slot its cut faces take), the cutting box
  grown by 0.1 mm as the vehicle's is. The cut faces take the material `cut`.
- **A cell no face of a part crosses costs no boolean.** It lies wholly
  inside a part, and is then its whole box of cut faces, or wholly outside
  every part, and is empty. The inside test casts three skewed rays and asks
  whether the first face each meets faces along it. The vehicle's test (the
  nearest face faces away from the point) was tried first and was wrong at
  the storage tank's roof: beside the flat cone's sharp rim the nearest face
  is the rim's underside, and 10 empty corner cells above the roof became
  whole cubes. Comparing the tank's cubes with those of a run without the
  shortcut found them (850 cubes against 840); the full check is below.
- **A cell of the box is a cube** when the piece fills at least
  `MIN_CUBE_VOLUME = 0.001` m³ of it. Smaller scraps, and what lies in cells
  outside the box (the light pole's arm and head, the stairs' handrails, bolt
  heads standing proud of a face), join the nearest cube by the distance
  between cell centres.
- **Each cube is a mesh `cell_i_j_k`**, centred on its cell and placed there.
  Cell `(i, j, k)` spans `-size / 2 + (i, j, k) * 0.5` to
  `-size / 2 + (i + 1, j + 1, k + 1) * 0.5` in Godot's axes (the GLB is
  exported y up), so the indices and names are the game's. The test's bounds
  check is the proof: the cubes, each at `PieceType.cell_center`, cover the
  whole model's box exactly, the light pole's head along +x and the stairs'
  handrails above the box included.

### Each piece's cubes

```text
> blender -b --factory-startup -P ../art/kit/build_kit.py
```

The build's own lines (`<piece>: <n> cubes (<t> triangles), cut in <s> s`),
with the whole model's triangles from the line before each. Grid is the
piece's box in cells.

| Piece | Size (m) | Grid | Cubes | Cube triangles | Whole triangles | Cut, run 1 (s) | Cut, run 2 (s) |
|---|---|---|---|---|---|---|---|
| `brick_wall` | 4 x 4.5 x 0.5 | 8 x 9 x 1 | 72 | 4096 | 1368 | 4.0 | 3.7 |
| `window_wall` | 4 x 4.5 x 0.5 | 8 x 9 x 1 | 72 | 7272 | 1740 | 4.8 | 4.4 |
| `concrete_wall` | 4 x 4.5 x 0.5 | 8 x 9 x 1 | 72 | 6544 | 1340 | 4.3 | 4.1 |
| `floor_slab` | 10 x 0.5 x 10 | 20 x 1 x 20 | 400 | 15296 | 1224 | 20.8 | 20.1 |
| `concrete_pillar` | 1 x 4.5 x 1 | 2 x 9 x 2 | 36 | 4228 | 2620 | 2.3 | 2.3 |
| `steel_beam` | 0.5 x 0.5 x 10 | 1 x 1 x 20 | 20 | 6536 | 2932 | 1.7 | 1.8 |
| `steel_column` | 0.5 x 4.5 x 0.5 | 1 x 9 x 1 | 9 | 2904 | 1628 | 0.9 | 0.9 |
| `stairs` | 1.5 x 5 x 5 | 3 x 10 x 10 | 94 | 10784 | 3392 | 11.6 | 11.5 |
| `corrugated_roof` | 10 x 0.5 x 5 | 20 x 1 x 10 | 200 | 29112 | 3268 | 34.3 | 34.4 |
| `railing` | 0.5 x 1 x 4 | 1 x 2 x 8 | 16 | 2576 | 1036 | 0.8 | 1.1 |
| `fence_panel` | 0.5 x 2 x 3 | 1 x 4 x 6 | 24 | 2486 | 1136 | 1.2 | 1.2 |
| `light_pole` | 0.5 x 9 x 0.5 | 1 x 18 x 1 | 17 | 3161 | 1528 | 1.0 | 1.0 |
| `barrier` | 0.5 x 1 x 3 | 1 x 2 x 6 | 12 | 1460 | 812 | 0.8 | 0.8 |
| `container` | 2.5 x 2.5 x 12 | 5 x 5 x 24 | 402 | 41854 | 9056 | 48.0 | 46.3 |
| `storage_tank` | 6 x 8 x 6 | 12 x 16 x 12 | 840 | 31452 | 3092 | 112.6 | 75.1 |
| `catwalk_deck` | 16 x 0.5 x 3 | 32 x 1 x 6 | 192 | 31348 | 8124 | 15.9 | 16.0 |
| `catwalk_leg` | 0.5 x 4.5 x 3 | 1 x 9 x 6 | 38 | 8040 | 3040 | 4.2 | 4.8 |
| `water_tower_leg` | 1 x 12 x 1 | 2 x 24 x 2 | 96 | 15064 | 2708 | 9.6 | 7.3 |
| `water_tower_tank` | 7 x 5 x 7 | 14 x 10 x 14 | 672 | 35714 | 3700 | 85.6 | 85.6 |
| `water_tower_roof` | 7 x 2 x 7 | 14 x 4 x 14 | 272 | 14048 | 752 | 36.6 | 36.9 |

The storage tank's row is as task 1 left it hollow; the two water tower rows
are as task 3a left them ("The water tower is hollow" below), their cut
times those of its two builds of the two pieces alone.

**Time.** Two full builds, the second to check that the build gives the
same files again. The cube pass took 465.0 s in the first
(`kit: cut into cubes in 465.0 s`) and 366.6 s in the second, and the whole
build, modelling and fragments included, 9 min 14 s and 7 min 32 s. Neither
had the machine to itself: beside the first ran the copy of the script of
the check below, and beside the second another session's Blender, two files
open and one build in the background. A piece's cut time grows with the
cells its parts' faces cross, so the two tanks and the water tower's roof
take most of it, and they vary most between the runs.

**What the numbers show for the next tasks.** Cubes multiply a piece's
triangles by 1.6 (`concrete_pillar`) to 18.7 (`water_tower_roof`), since
every cube closes its cut faces; `floor_slab` (12.5) and `storage_tank`
(10.2) come next. The storage tank and the water tower's tank and roof cone
are hollow (their sections are below), so their cubes are their walls, 840,
672 and 272 of them, not whole boxes of cut faces inside a solid, drawn by no
one until a hole opens. Task 6's bench measures what that costs.

The build printed one validation line besides the fragments' own two (known
since M2): `light_pole: cell_0_16_0 had invalid geometry, removed`, the
mesh's `validate()` removing a degenerate face the exact boolean left, as it
does for `frag_2` and `frag_8` of the same piece.

### The storage tank is hollow

Task 1's test asks that the cell at the middle of the storage tank's grid be
no cube, "it is hollow". Its model's shell was a solid cylinder, so the first
cut gave 1828 cubes, every cell inside the drum among them. The shell is now a 0.03 m
plate round an empty inside (`bm_ring`, its sides smooth and its rims flat as
the cylinder's were), closed below by the foundation and above by the roof,
which cover its rims. Its 32 sides are at the same angles and radius as the
cylinder's, so the tank looks the same from outside. This changes the
storage tank's whole model and fragments, and nothing else:

- `storage_tank.glb`: 2960 triangles whole before, 3092 now (the inside of
  the plate);
- `storage_tank_fragments.glb`: still 10 fragments, none under 1 m, 5192
  triangles before and 5671 now, extents 3.32 to 4.56 m as before;
- `art/kit/kit.blend`: both versions opened in Blender and every mesh listed
  (vertices, faces, a coordinate sum, materials): the only difference is
  `storage_tank.shell`, 64 vertices and 34 faces before, 128 and 128 now.

Every other piece's `<piece>.glb` and `<piece>_fragments.glb` came out of the
first build byte-identical to the committed ones (`git status` listed none of
them). The second build gave the same files again, but for
`light_pole_fragments.glb`: the same bytes in number, the same nodes, and
each fragment the same set of triangles, by material and corner coordinates,
in another order. It was restored to the committed file (`git checkout`).
Every `_cubes.glb` of the second build is byte-identical to the first's, and
`kit.blend`, which differs in bytes from one save to the next, lists the same
meshes in both.

### Checks

**The shortcut against the boolean.** A copy of the script without the
shortcut (every cell any part reaches into goes through the boolean) built
the whole kit into `<scratch>`. Comparing the two runs' `_cubes.glb`, cell by
cell: the same cells for every piece, each with the same surfaces, the same
triangles and the same extents (the glTF accessors' minimum and maximum).
The files of 17 pieces are byte-identical; those of `storage_tank`,
`water_tower_tank` and `water_tower_roof`, the pieces with cells wholly
inside a part, differ only in bytes, a whole box's corners coming in another
order. Without the shortcut the cube pass took 715.0 s; the water tower's
tank alone, 249.8 s against 129.4 s.

**Import and the tool.**

```text
> godot --headless --path . --import
> godot --headless --path . -s res://tools/apply_kit_cubes.gd
res://data/structures/barrier.tres: cube model res://data/models/kit/barrier_cubes.glb
...
res://data/structures/window_wall.tres: cube model res://data/models/kit/window_wall_cubes.glb
```

The import prints no error or warning. The tool sets the cube model of each
kit piece type, one line per type, the M1 arena's boxes (`floor`, `pillar`,
`wall`) left as they are, and exits with code 0. `ResourceSaver` writes each
`.tres` its own way: the new `ext_resource` line, sizes as `Vector3(0.5, 1,
3)`, and `barrier.tres` loses `density = 8.0`, the default, so it loads as
8.0 as before.

**The test.**

```text
> godot --headless --path . -s res://tests/test_cubes_kit.gd
...
PASS  storage_tank: the cell at the middle of its grid, (6, 8, 6), is not a cube (it is hollow)
PASS  window_wall: 30 of its cubes have a glass surface
cubes kit: PASS
```

163 PASS lines and no FAIL: for each kit piece type, its cube model and
cubes, every cube in the grid, the cells sorted by y, z, x, a mesh for each
cube made once, the cubes covering the whole model's box (0.0000 m off for
every piece, within the 0.01 m allowed), and every surface named after a
surface of `Look.MATERIALS` (now with `cut`) and drawn with the type's
material or one of the look's. Before `PieceType` had the interfaces, the
test did not parse (`Cannot find member "CELL" in base "PieceType"`, and the
types of `cube_cells()` and `cube_model` unknown).

**Every suite.** Each `tests/test_*.gd` and `tests/check_physics_engine.gd`
in its own process, one after the other, 561 s in all: every one exits with
code 0, each test prints its `PASS` line, `check_physics_engine` prints
`physics_engine setting: Jolt Physics`, and no log has a `FAIL` line.
`test_stage6.gd`, which fails on most runs on this machine (the fight's HUD
check), passed this time. The only error and warning lines are the Jolt pin
joint warning of `check_physics_engine`, known since M1, and the two the
debug hangar tests provoke on purpose (`Unknown module type
'no_such_module'`, and a save that does not build).

## The water tower is hollow

Task 3a of the plan, decided by the owner after task 1. The water tower's tank
and its roof cone were solid volumes of revolution, so most of their cubes were
whole boxes of cut faces inside them, and a hole (plan 1b) would have shown a
dark `cut` core instead of an inside. Both are now plates round an empty
inside, as the storage tank's shell is ("The storage tank is hollow" above),
with the same 32 sides, radii and heights, so they look the same from outside.
Only `build_water_tower_tank`'s `shell` part and `build_water_tower_roof`'s
`cone` part changed.

- **The tank.** The `shell` part was a solid funnel (radius 0.6 to 3.2 over
  0.7 m) under a solid drum (radius 3.2). It is now:
  - the wall, 0.03 m thick (radius 3.17 to 3.2) from the funnel's top to the
    top of the shell, closed there by a 0.03 m lid whose top face lies where
    the drum's cap was, so the rim ring stands on it as before and, with the
    roof gone, the tank shows no open drum;
  - the funnel as a 0.03 m plate across its slope, cut level at both ends
    (0.115 m wide at the cuts), closed at its foot by a 0.03 m floor. The
    funnel does not stay solid: the solid one filled 4 whole cells, the four
    round the axis in row `j = 1` of the old cubes (`cell_6_1_6`,
    `cell_6_1_7`, `cell_7_1_6`, `cell_7_1_7`). Counted in the GLB before task
    3a (`git show e2694d9:projects/scrap-arena/game/data/models/kit/water_tower_tank_cubes.glb`),
    loaded in Godot by a scratch script, as the cells drawn as 12 triangles,
    all `cut`, 1.5 m2 in all; no row of the new GLB has one.
- **The roof.** The `cone` part is now a 0.03 m plate across its slope (0.064
  m wide at its level cuts) from radius 3.35 at the base to 0.35 at 1.6 m, closed
  at its base by a 0.03 m disc. Its top is open, under the trim's collar
  (radius 0.36 over the cone's 0.35); the trim is unchanged.
- **Two helpers** in `build_kit.py`: `bm_lathe` turns a closed profile of
  (radius, y) corners round the axis, its sides smooth and its rims and caps
  flat as `bm_cylinder` and `bm_ring` make them, and `bm_cone_plate` uses it
  for the funnel and the cone. The wall and its lid are one `bm_lathe` shell.
  `PLATE` is the 0.03 m.

### The six models, before and after

| File | Before | After |
|---|---|---|
| `water_tower_tank.glb` | 3444 triangles | 3700 |
| `water_tower_tank_fragments.glb` | 10 fragments, 7468 triangles, extents 2.89 to 4.13 m, none under 1 m | 10, 8090, 2.89 to 4.13, none under 1 m |
| `water_tower_tank_cubes.glb` | 1436 cubes, 40746 triangles | 672, 35714 |
| `water_tower_roof.glb` | 624 triangles | 752 |
| `water_tower_roof_fragments.glb` | 6 fragments, 1900 triangles, extents 3.11 to 3.70 m, none under 1 m | 6, 2413, 3.11 to 3.70, none under 1 m |
| `water_tower_roof_cubes.glb` | 288 cubes, 10552 triangles | 272, 14048 |

Before is read from the committed GLBs, after from the build; both from the
glTF's own accessors (`<scratch>/glb_stats.py`), the fragments' extents each
mesh's largest box side. The bounds of every file are the same before and
after (the tank's -3.5 to 3.5 m in x and z and -2.5 to 2.5 m in y, the roof's
-3.43 to 3.43 and -1 to 1). The tank's cubes lose 764 and the roof's 16. The
roof's cube triangles go up, since a cut plate has more faces than a whole
box.

### Checks

**Build.**

```text
> blender -b --factory-startup -P ../art/kit/build_kit.py -- --only=water_tower_tank,water_tower_roof
water_tower_tank: 3700 triangles whole, 10 fragments (8090 triangles), 0 under 1 m; extents 2.89 2.93 3.13 3.60 3.66 3.67 3.68 3.75 3.76 4.13
water_tower_tank: 672 cubes (35714 triangles), cut in 85.6 s
water_tower_roof: 752 triangles whole, 6 fragments (2413 triangles), 0 under 1 m; extents 3.11 3.42 3.49 3.55 3.57 3.70
water_tower_roof: 272 cubes (14048 triangles), cut in 36.6 s
kit: cut into cubes in 122.3 s
```

The whole run took 2 min 18 s. A second build gave about the same cut
times (85.6 s and 36.9 s, against 85.6 s and 36.6 s) and six files with the
same bytes. It printed no validation line (no `had invalid geometry`). A copy of the script that
printed where `Island.add_to` skips a face (the `ValueError` it swallows)
printed nothing for either piece.
Only the six GLBs changed (`git status` lists no other kit file), and the
import (`godot --headless --path . --import`) printed no error or warning and
changed no `.import` file.

**From outside, the same.** In Blender, the old and new whole models of each
piece (the old ones from `git`) cast 40000 random rays from 20 m out towards
random points of a box a little larger than the piece's, and compared where
each ray first hits (scratch script):

| Piece | Rays that hit | First hits that differ by more than 1 mm | Worst difference |
|---|---|---|---|
| `water_tower_tank` | 34101 | 0 | 0.02 mm |
| `water_tower_roof` | 18715 | 0 | 0.01 mm |

The new cubes put together answer the same rays as the new whole model
within 0.05 mm (tank) and 0.01 mm (roof), as the old cubes did. The shading
matched too: at the first hit of 30000 other rays (25614 and 13984 hits), the
interpolated vertex normal of the old and the new model turns by 0.00 degrees
at most.

**`kit.blend`.** An `--only` build does not write it (only a full build does,
before anything is cut or exported). It was written by the script's own code,
run in full by a scratch wrapper that stops right after that save, so no
piece's file was touched. Both versions opened in Blender and every mesh and object listed
(vertices, faces, smooth faces, a coordinate sum, materials; objects with their
data, locations and parents): the objects are identical, and the only meshes
that differ are `water_tower_tank.shell`, 128 vertices and 68 faces before,
256 and 196 now, and `water_tower_roof.cone`, 64 and 34 before, 128 and 98 now.

**The test.** Run on the committed models first, with the two new checks:

```text
> godot --headless --path . -s res://tests/test_cubes_kit.gd
FAIL  water_tower_tank: its wall cell (13, 5, 7) is a cube, the cells of its middle column (7, 3, 7) to (7, 8, 7) are not (filled: [(7, 3, 7), (7, 4, 7), (7, 5, 7), (7, 6, 7), (7, 7, 7), (7, 8, 7)])
FAIL  water_tower_roof: its plate cell (10, 1, 7) is a cube, the cells round its axis [(6, 1, 6), (6, 1, 7), (7, 1, 6), (7, 1, 7)] are not (filled: [(6, 1, 6), (6, 1, 7), (7, 1, 6), (7, 1, 7)])
cubes kit: FAIL (2 failed)
```

After the build and the import:

```text
> godot --headless --path . -s res://tests/test_cubes_kit.gd
...
PASS  storage_tank: the cell at the middle of its grid, (6, 8, 6), is not a cube (it is hollow)
PASS  water_tower_tank: its wall cell (13, 5, 7) is a cube, the cells of its middle column (7, 3, 7) to (7, 8, 7) are not (filled: [])
PASS  water_tower_roof: its plate cell (10, 1, 7) is a cube, the cells round its axis [(6, 1, 6), (6, 1, 7), (7, 1, 6), (7, 1, 7)] are not (filled: [])
PASS  window_wall: 30 of its cubes have a glass surface
cubes kit: PASS
```

165 PASS lines and no FAIL: the 163 of task 1, whose bounds check still has
the cubes covering each whole model's box to 0.0000 m, and the two new ones.

**Every suite.** Each `tests/test_*.gd` and `tests/check_physics_engine.gd`
in its own process, one after the other, 524 s in all, with the models and the
import of this task: none exited with a code other than 0, so the loop printed
no `FAIL <file>` line. `test_stage6.gd`, the known flake (the fight's HUD
check), passed this time. The only error and warning lines are the ones of
task 1's run: the Jolt pin joint warning of `check_physics_engine`, and the
two the debug hangar tests provoke on purpose (`Unknown module type
'no_such_module'`, and a save that does not build).

## District drawn from cubes

Task 3 of the plan. `BuildingPiece.setup` builds a `PieceView` (task 2) for
every piece whose type has a cube model, and keeps it as `cubes`: the piece
draws `cubes.mesh`, which is also its `view` (so `FallingPiece.replace`, the
wear pinning and the cracks work as before), and collides as `cubes.colliders`
in place of the one narrowed box. A type without a cube model (the M1 arena's
`floor`, `pillar` and `wall`) is drawn and collided as before, and `cubes` is
null.

### The test

```text
> godot --headless --path . -s res://tests/test_cubes_district.gd
```

In the district (enemies off): every piece of every `Building` whose type has
a cube model has its cubes, standing every cube of its type, drawing them as
its view; it collides as its cubes' boxes and nothing else, and those boxes
together, in the world, are its box narrowed by `JOINT` on x and z, the
pieces turned a quarter (the annex's side walls, the workshop's, the
railings, containers) included. A light pole with a cube hidden, knocked over
with `Building.knock_over(pole, Vector3(4, 0, 0))`, settles as a body that
draws the pole's cubes' mesh with the cube still gone; `rebuild_colliders()`
puts its boxes on the body, the hidden cube's centre in none of them. In the
M1 arena, the house's pieces have no cubes and each collides as one box of its
narrow size.

Before `setup` built the view (with `cubes` declared and left null), it
failed on the missing cubes: `FAIL  every piece of the district whose type
has a cube model has its cubes (127 pieces; without: [...])`, the turned
pieces and the light pole's checks with it, `cubes district: FAIL (3
failed)`. After: `cubes district: PASS`, no `FAIL` line.

**Known difference: the light pole collides 0.5 m short of its box.**
Accepted by the controller. Its box is 9 m high, but its model ends at
8.9 m: its top cell holds less than `MIN_CUBE_VOLUME`, so the kit joins it to
the cube below (`cubes_of`), and its cubes stop at 8.5 m. Its boxes together
are 0.45 x 8.5 x 0.45 m against the 0.45 x 9 x 0.45 m box it collided as:
the top 0.5 m of a pole no longer stops a shot (a lamp's tip, where the model
reaches 0.4 m into it). The test checks the light pole against the box of
its cubes, named in `SHORT_OF_THEIR_BOX` with the reason; every other piece
of the district is checked against its box.

### Every suite

Each `tests/test_*.gd` and `tests/check_physics_engine.gd` in its own process,
one after the other, the new test included, twice: once with task 1's cubes,
and once, 531 s in all, after the kit's fix below and its import. Both times
the loop printed no `FAIL <file>` line, every test's log ends in its `PASS`
line, no log has a `FAIL` line, and `check_physics_engine` prints
`physics_engine setting: Jolt Physics`. `test_stage6.gd`, the known flake,
passed both times. The only error and warning lines are those of the earlier
runs: the Jolt pin joint warning and the two the debug hangar tests provoke
on purpose. After the fix, `test_cubes_kit.gd` prints its 165 `PASS` lines
and `cubes kit: PASS`, the cubes still covering each whole model's box.

### Captures, before and after

```text
> godot --path . --resolution 1600x900 -- --capture=<captures>/cubes-stage-1-overview-before.png --scenario=overview
> godot --path . --resolution 1600x900 -- --capture=<captures>/cubes-stage-1-kit-standing-before.png --scenario=kit-standing
```

and the same with `-after.png`, `<captures>` being
`workspace/2026-12-25_scrap-arena/captures/`; the "before" pair taken before
any change of this task, with task 3a's hollow water tower drawn whole, the
"after" pair with the cubes as the kit's fix below left them.

Side by side, each pair looks the same: the same buildings, landmarks, poles,
containers, fences and barriers, in the same cel bands, with the same
outlines and the same wear. A pixel difference (`<scratch>/diff.py`, any
channel off by more than 24 of 255) finds:

| Pair | Pixels off | Where, and what |
|---|---|---|
| `overview` | 740 | The dust puff of the scenario's shots by the crosshair, 586 of them (its particles differ from run to run); the 1 to 2 pixel outline marks the outline pass draws round bolt heads, on the storage tanks and the water tower's tank, some there before only, some after only |
| `kit-standing` | 285 | The same single-pixel outline marks round bolt heads, on the workshop's pillars and beams and on the annex |

None draws a seam. The bolt-head marks are mostly a difference of detail,
not of shading: Godot draws the whole model's mesh at its automatic levels of
detail (`meshes/generate_lods=true` in each `.glb.import`), simpler far away,
where the small bolt heads go, while the merged mesh of a piece's cubes,
built from the cubes' arrays, has none and is always drawn whole. With the
levels of detail off (`rendering/mesh_lod/lod_change/threshold_pixels=0`, in
a scratch `override.cfg` removed after), the same two captures of the whole
pieces and of the cubes differ by 129 pixels in `kit-standing` against 285,
and on the storage tank of `overview` by 4 against about 83; what is left is
single scattered pixels.

**Known difference: the cubes have no levels of detail.** A piece drawn from
cubes keeps its bolt heads and its finest detail at any distance, where the
whole model dropped them; it shows as the single-pixel outline marks above.
Giving the merged mesh levels of detail of its own would simplify it
differently from the whole model anyway, and is not part of this task.

### Close up: the cut's normals, and the fix

The two scenarios see the curved pieces from 20 m and more, so a scratch
script (`<scratch>/closeups.gd`, rendered at 1600x900) put the district's own
camera 5 to 6 m from a storage tank and the water tower's tank, from two
sides each, and 2.5 m from a light pole's shaft and its arm. Drawn from the
cubes the kit first exported, against the whole pieces:

- **The storage tank's manway.** Wedges of the shell beside its hatch ring
  took the next cel band, light or dark: triangles that the whole model
  shades as one smooth surface.
- **The cel band edges on the curved shells moved by a pixel or two.** The
  edge between two bands down a tank's side, and the dark band down the
  light pole's shaft, followed the shell's facets rather than its smooth
  curve.
- **The light pole's arm** got a few short outline dashes along its side,
  where the outline pass found a normal turn the whole arm did not have.

**The cause: the cut's normals.** `PieceView` copies each cube's normals as
the GLB has them. A cube's corner made by a cell's cut lies inside a smooth
face of the model, but beside it is a flat `cut` face, whose edge counts as
sharp: so the corner was smoothed only over the cube's own faces, and a
corner in the middle of a side of a round shell took the side's flat normal.
On the storage tank's shell (radius 2.8 m, 32 smooth sides), the whole
model's shell vertices are its 64 corners, each with the radial normal, and
2561 of the cubes' shell vertices were 4 to 10 degrees off the radial
direction, as a flat side's normal is near its corners.

**The fix, in `art/kit/build_kit.py`'s cube pass** (task 3, on the
controller's ruling):

- **Every corner of a face of the model takes the whole model's shading
  normal at its point** (`SurfaceNormals`, `shade_as_whole`): the normal
  interpolated, from the whole mesh's corner normals, in the whole mesh's
  triangle that lies in the same plane as the cube's face, found nearest to
  the corner moved 1 mm into its face. The corners of the `cut` faces take
  their face's own normal, so the cut faces stay flat. They are written as
  custom normals, which the glTF export writes and Godot's import keeps.
- **The cubes are cut from the model triangulated as its export is**
  (`triangulated`, from the mesh's loop triangles). With the normals alone,
  a cube's face could straddle one of the whole model's triangles, and the
  normals, right at its corners, were interpolated across it differently:
  the light pole's dark band still began a pixel off. Cut from the same
  triangles, each cube face lies in one triangle of the whole model, and
  its normals interpolate inside it as the whole model's do.

The corners a piece's cut could not place on the whole mesh keep the cube's
own normal; the build prints how many (`<n> corners kept their own normal`),
from none (`brick_wall`, `concrete_pillar`, `steel_beam`, `steel_column`,
`fence_panel`, `barrier`) to 204 (`floor_slab`), all on small detail.

```text
> blender -b --factory-startup -P ../art/kit/build_kit.py -- --only=<every kit piece>
storage_tank: 840 cubes (45347 triangles), cut in 90.9 s; 169 corners kept their own normal
...
kit: cut into cubes in 477.0 s
> godot --headless --path . --import
```

An `--only` build lists every piece and does not write `kit.blend`, which
holds the modelled scene and no part of the cube pass. Every `_cubes.glb`
changed, and no other file: every whole model and every fragments file came
out byte-identical (`git status` lists none), the light pole's fragments
included. The build prints the validation lines of the earlier builds and no
other (`light_pole: frag_2`, `frag_8` and `cell_0_16_0 had invalid
geometry, removed`); the import prints no error or warning. Every piece has
the same cubes in the same cells as before; the triangulated cut gives them
more triangles, 1.3 to 1.75 times as many:

| Piece | Cube triangles before the fix | After |
|---|---|---|
| `brick_wall` | 4096 | 6348 |
| `window_wall` | 7272 | 11960 |
| `concrete_wall` | 6544 | 10832 |
| `floor_slab` | 15296 | 24638 |
| `concrete_pillar` | 4228 | 5604 |
| `steel_beam` | 6536 | 9828 |
| `steel_column` | 2904 | 4292 |
| `stairs` | 10784 | 18498 |
| `corrugated_roof` | 29112 | 50886 |
| `railing` | 2576 | 4192 |
| `fence_panel` | 2486 | 4618 |
| `light_pole` | 3161 | 4062 |
| `barrier` | 1460 | 2144 |
| `container` | 41854 | 69168 |
| `storage_tank` | 31452 | 45347 |
| `catwalk_deck` | 31348 | 48940 |
| `catwalk_leg` | 8040 | 13398 |
| `water_tower_leg` | 15064 | 26636 |
| `water_tower_tank` | 35714 | 54652 |
| `water_tower_roof` | 14048 | 21424 |

"Before the fix" is the table of "Each piece's cubes" above, which keeps the
counts of task 1's build.

**The probe.** A scratch script (`<scratch>/cube_normals_probe.gd`) reads,
in the game, each corner of each triangle of a cube that is not a `cut` face,
finds the whole model's triangle in the same plane under it (moved 1 mm
into its triangle), and measures how far the cube's normal is from the whole
model's, interpolated there. Corners by degrees off, on the curved pieces
and the two that changed most, with the cubes of task 1's build, with the
normals alone, and with the fix:

| Piece | Task 1's cubes: 4–10° / 10–45° / over 45° | Normals alone | With the fix |
|---|---|---|---|
| `storage_tank` | 6857 / 2282 / 287 | 114 / 177 / 0 | 176 / 201 / 97 |
| `water_tower_tank` | 2251 / 5139 / 799 | 102 / 0 / 0 | 88 / 15 / 36 |
| `water_tower_roof` | 0 / 153 / 17 | 0 / 3 / 0 | 0 / 23 / 6 |
| `light_pole` | 1338 / 273 / 87 | 4 / 1 / 6 | 0 / 1 / 24 |
| `concrete_pillar` | 1176 / 52 / 0 | 96 / 0 / 0 | 48 / 0 / 0 |
| `steel_beam` | 1152 / 0 / 0 | 0 / 0 / 0 | 0 / 30 / 36 |

Out of about 7500 (`light_pole`) to 79000 (`water_tower_tank`) corners measured with the fix.
What is left lies on small detail: the storage tank's corners over 10
degrees are on its ladder's rungs and rails (34 cells, at z 2.75 m), the
light pole's at its lamp's tip, where its top cell's scrap joined the cube
below. There the triangles the triangulated cut makes are slivers narrower
than the probe's 1 mm step, and a tighter probe (a quarter of the way into
the triangle, points strictly inside it) moved these counts about rather than
emptying them, so the probe does not settle them; the close-ups do.

**The close-ups again**, the same views, with the committed
`building_piece.gd` (the whole pieces), with task 1's cubes, and with the
fixed ones, kept as `cubes-stage-1-closeup-<view>-whole.png`, `-flat.png` and
`-fixed.png` for `tank-a` (the storage tank's manway side), `tank-b` (its
band edge, from above), `tower-a` and `tower-b` (the water tower's tank,
from two sides, `tower-a` from below), `pole-a` (the light pole's shaft) and
`pole-b` (its arm); the two `tower-*` sets were committed after the final
review, from the same renders as the rest (rendered again at `29800b2`, the
fixed views differ from those in at most 5 pixels by more than 24). Pixels
off by more than 24 against the whole pieces:

| View | Task 1's cubes | Normals alone | With the fix |
|---|---|---|---|
| `tank-a` | 1472 | 358 | 294 |
| `tank-b` | 1338 | 626 | 529 |
| `tower-a` (the water tower's tank) | 1316 | 290 | 349 |
| `tower-b` | 1239 | 192 | 208 |
| `pole-a` | 662 | 657 | 617 |
| `pole-b` | 613 | 362 | 331 |

With the fix the manway's wedges are gone, the band edges down the tanks and
the pole's shaft fall on the same pixel as the whole pieces' (along the
pole's shaft, rows 200 and 400 of `pole-a`: the dark band begins at x 409
and 420 in both), and the pole's arm has no extra dashes. What is left is
scattered single pixels: the threshold of the wear's noise and the dashes
of thin outlines falling a pixel either way, since the same surface is
rasterised through other triangles, and the bolt heads' detail level as in
the scenarios (`pole-a` with the levels of detail off: 325). No wedge, band,
seam or dash shows.

Not differences: the outline is drawn on every piece as before, and on no
inner `cut` face, since none is on screen while every cube stands.

**Note for plan 1b: the hit-surface lookup on a piece's mesh.**
`ImpactEffects._lookup_of` keeps a mesh's faces for casting against as
metadata on the mesh, made once. A piece's first `hide_cell` gives it a mesh
of its own, and every later `hide_cell` rebuilds that same mesh in place
(`PieceView.Shared.draw_into`), so the lookup kept on it would go on
describing the cubes it had when a shot first found it. Nothing calls
`hide_cell` in play yet; plan 1b, which does, must clear or rebuild the
lookup when a piece's mesh changes.

### The M2 benches against stage 7

```text
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --bench-drive
> godot --path . --resolution 1600x900 -- --bench-collapse
```

Native, windowed, once each, twice: from 15:10 to 15:13 with task 1's cubes,
and from 15:53 to 15:56 with the fixed ones, whose triangles grew (above).
Before each run no other Godot or Blender process was running, and the
machine was at 4 to 31% CPU, with the NVIDIA overlay (`NVIDIA Overlay.exe`,
running since 2026-12-25) in the background. Every run exits with code 0 and prints
`window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s` and no
error or warning line. Times in ms; stage 7's from "Step 2: measurements" of
`m2-stage-7.md`, its three quiet runs of each bench.

| Bench | Cubes | Frames | Mean | p50 | p95 | Max | The bench's own lines | Stage 7 p95 |
|---|---|---|---|---|---|---|---|---|
| fight | task 1's | 12000 | 3.119 | 2.716 | **5.626** | 26.411 | effects 87/120; projectile tick mean 0.776, p95 1.113; 23 attacks in 37.4 s | 5.268 to 11.914 (5.3 with the machine near 45 to 60% busy) |
| fight | fixed | 12000 | 3.226 | 2.773 | **5.461** | 34.994 | effects 86/120; projectile tick mean 0.774, p95 1.125; 24 attacks in 38.7 s | |
| driven fight | task 1's | 12000 | 3.000 | 2.499 | **6.142** | 11.214 | effects 88/120; projectile tick mean 0.779, p95 1.140; 14 attacks in 36.0 s; rams robot 12, piece 0, knocked 0, other 0; vehicle alive at the end | 7.154 to 10.664 |
| driven fight | fixed | 12000 | 3.015 | 2.386 | **6.463** | 11.424 | effects 86/120; projectile tick mean 0.836, p95 1.264; 14 attacks in 36.2 s; rams robot 13, piece 0, knocked 0, other 0; vehicle alive at the end | |
| collapse | task 1's | 2897 | 1.973 | 1.643 | **4.053** | 26.064 | effects 49/120; most falling 170, all settled 5.70 s; slowest 26.1 ms at 0.02 s | 3.709 to 11.487 (3.7 to 5.7 near 45 to 60%) |
| collapse | fixed | 2939 | 1.944 | 1.667 | **3.972** | 29.451 | effects 49/120; most falling 170, all settled 5.70 s; slowest 29.5 ms at 0.03 s | |

All six stay under the 16.7 ms target, and within stage 7's quiet-machine
numbers: the fight 0.2 to 0.4 ms over stage 7's best run, the collapse 0.3
ms under to 0.3 ms over its best, the driven fight under all three of its
runs, none of which had so quiet a machine. The fixed cubes' extra triangles
move no p95 by more than the two runs of task 1's and the fixed cubes differ
by anyway (0.3 ms at most). The collapse settles in 5.70 s, with 170 pieces
falling at most, as in every stage 7 run, so the cubes' boxes change neither
how the workshop falls nor how long it takes. One run each on a shared
machine does not separate a fraction of a millisecond from the noise; task
6's bench measures the cubes' cost.

## Scale bench

Task 6 of the plan. Task 5's `ScaleBench` (`scripts/bench/scale_bench.gd`,
`scenes/scale_bench.tscn`), run as its scene, builds a square city of the
proving city's size and measures the three things part 1 must afford in it.
First measured at `f44ae3e`, which fixed three things in the bench's dig and
its check (below); measured again at `29800b2`, which closed the
T-junctions in the ground after the final review ("The ground's seams,
found and closed" below), so the code measured is the code committed.

### What the bench builds and runs

- **The city.** 1000 m square, centred on the origin. Streets 12 m wide on a
  grid of 52 m, lots 40 m square between them, 19 along each side. The ground
  is one `GroundGrid` of 0.5 m cells, 2000 x 2000 columns and
  `GroundGrid.DEPTH` deep, asphalt on the streets and concrete on the lots,
  drawn and collided in chunks of `GroundGrid.CHUNK` = 32 columns (16 m)
  a side. Each lot holds one of the district's layouts (workshop, annex,
  catwalk, water tower, task 3a's hollow tank and roof cone included),
  picked by a generator seeded with 2812, every piece drawn and collided
  from its cubes (task 3).
- **The tower.** On the lot nearest the origin, the workshop's east bay
  stacked ten storeys high with its roof on top. Its storeys are 5 m, the
  kit's 4.5 m pillar and 0.5 m slab (`Building.GROUND_STOREY`), not the
  plan's `UPPER_STOREY` of 4 m for the storeys above the first: a kit pillar
  does not fit in 4 m (controller ruling; the workshop does the same).
- **The phases, 1200 frames each, in one world and in this order:**
  - `drive`: the camera 2 m above the streets, round the square loop of the
    streets nearest a quarter of the city from its centre, at 29.2 m/s (the
    vehicle's 105 km/h), looking 20 m ahead;
  - `collapse`: the camera 60 m south of the tower, level with its middle;
    at the first frame every piece of its ground storey breaks, and the rest
    falls;
  - `dig`: the camera 2 m above the street crossing nearest the origin,
    looking north, 60 cubes owed a second over the frames' time, within 40 m
    of it, a cube of a piece (`PieceView.hide_cell`, then
    `rebuild_colliders`) and a cell of the ground (`GroundGrid.remove_cell`)
    in turn. The tower stands on the lot by that crossing, so **the dig runs
    among the collapsed tower's rubble**, whose falling bodies are still in
    the world.
- **What it reports.** The load time from the engine's start to the first
  frame drawn; the city's pieces, cubes and chunks; one line per phase with
  the mean, p50, p95 and slowest frame in ms, the 95th percentile of the
  draw calls, and the mean and slowest piece and chunk rebuilds in µs with
  how many there were; the static and video memory after each phase. The
  draw calls are the renderer's count for the frame before the one sampled.

### The bench's fixes before measuring

Task 5's review found that the dig counted a cube before trying to remove
it, so a try that found no place for one (`DIG_TRIES` places, or no piece
left to dig) still counted, and that it owed two cubes at its first frame,
beyond its rate. At `f44ae3e` it owes 60 a second from nothing, counts only
the cubes of pieces and the cells of the ground it removed, and its report
line prints the cubes it owed beside them. Its check now also asserts that
every piece of the tower's ground storey breaks at the collapse's first
frame, none standing on the ground after, and that the dig's removals are
half each of the cubes owed, within one:

```text
> godot --headless --path . -s res://tests/test_scale_bench.gd
PASS  every piece of the tower's ground storey breaks at the collapse's first frame, and none stands on the ground after (8 of 8 broke then, 0 stand on it)
PASS  the dig removes 60 a second over its 0.201 s, within a cube of half each of the 12.0 owed (6 cubes of pieces, 6 cells of the ground)
scale bench: PASS
```

The same commit added an opt-in capture, `-- --capture-dir=<folder>`, which
saves each phase's middle frame; the three timed runs did not pass it.

### Engine limits the city needs

Two capacity limits in `project.godot`, added in task 5. The first 1 km run
without them was invalid: Jolt's default of 10240 bodies left about 1500
pieces with no body (`Failed to create underlying Jolt Physics body`), and
the default instance-uniform buffer of 65536 slots, 16 per instance for the
surface shader's `crack` and `rest_*` uniforms, holds 4096 instances (`Too
many instances using shader instance variables`).

- `physics/jolt_physics_3d/limits/max_bodies=32768`
- `rendering/limits/global_shader_variables/buffer_size=262144` (16384
  instances, 4 MB)

A larger city needs them raised again.

### Techniques

None of the design's techniques was needed or used:

- **No visibility ranges** on pieces or chunks: every piece and chunk is drawn
  out to the camera's far plane, the haze hiding the far ones.
- **No levels of detail** on the cubes: a piece's merged cube mesh, built at
  run time from its cubes' arrays, has none and is drawn whole at any
  distance (the bolt-head specks of "Captures, before and after" above).
- **Chunks of 32 columns, 16 m**, `GroundGrid.CHUNK`, one mesh and one body
  each.
- **No distant stand-ins**, which this plan does not build.

### The three runs

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn
```

Run three times one after the other, native and windowed, at `29800b2`,
from 16:59 to 17:01. Before them no other Godot or Blender process was
running (`Get-Process`) and the machine was at 24% CPU, with VS Code,
Chrome, Discord, Spotify, the Epic Games launcher, Steam's friends list,
the workspace app, Sticky Notes and two Explorer windows open, and the
NVIDIA overlay (`NVIDIA Overlay.exe`, running since 2026-12-25) in the
background; nothing was closed. Each run exits with code 0, prints no error or warning line, and
prints the same header:

```text
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4070
scale bench: a city of 1000 m, 361 lots of 40 m, streets 12 m, seed 2812
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
city: 7536 pieces, 619016 cubes, 3969 chunks
```

Run 1:

```text
load: 6.97 s from start to the first frame drawn (before the build 1.55 s, build 5.00 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.844 | p50 7.510 | p95 10.304 | max 97.153 | draw calls p95 3791 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 470.9 MB, video 228.1 MB (textures 135.4 MB, buffers 77.6 MB)
collapse: frame ms (1200 frames) mean 7.843 | p50 7.672 | p95 10.887 | max 41.831 | draw calls p95 3099 | piece rebuild us none | chunk rebuild us none
memory after the collapse: static 473.3 MB, video 228.1 MB (textures 135.4 MB, buffers 77.6 MB)
dig: frame ms (1200 frames) mean 6.650 | p50 6.505 | p95 8.125 | max 13.581 | draw calls p95 2725 | piece rebuild us mean 844 | max 3039 (239) | chunk rebuild us mean 1191 | max 2533 (239) | dig expected 478.8 cubes (60 a second over 7.98 s), removed 239 cubes of pieces and 239 cells of the ground
memory after the dig: static 477.9 MB, video 243.5 MB (textures 135.4 MB, buffers 93.1 MB)
```

Run 2:

```text
load: 6.81 s from start to the first frame drawn (before the build 1.53 s, build 4.86 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.759 | p50 7.532 | p95 10.143 | max 67.605 | draw calls p95 3796 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 470.9 MB, video 228.1 MB (textures 135.4 MB, buffers 77.6 MB)
collapse: frame ms (1200 frames) mean 7.726 | p50 7.701 | p95 10.434 | max 29.507 | draw calls p95 3099 | piece rebuild us none | chunk rebuild us none
memory after the collapse: static 473.3 MB, video 228.1 MB (textures 135.4 MB, buffers 77.6 MB)
dig: frame ms (1200 frames) mean 6.507 | p50 6.390 | p95 7.813 | max 15.563 | draw calls p95 2725 | piece rebuild us mean 845 | max 2716 (234) | chunk rebuild us mean 1204 | max 2472 (234) | dig expected 468.5 cubes (60 a second over 7.81 s), removed 234 cubes of pieces and 234 cells of the ground
memory after the dig: static 477.8 MB, video 243.5 MB (textures 135.4 MB, buffers 93.0 MB)
```

Run 3:

```text
load: 6.72 s from start to the first frame drawn (before the build 1.51 s, build 4.80 s, first frame 0.41 s)
drive: frame ms (1200 frames) mean 7.793 | p50 7.493 | p95 10.194 | max 72.435 | draw calls p95 3796 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 470.9 MB, video 228.1 MB (textures 135.4 MB, buffers 77.6 MB)
collapse: frame ms (1200 frames) mean 7.806 | p50 7.718 | p95 10.942 | max 26.978 | draw calls p95 3099 | piece rebuild us none | chunk rebuild us none
memory after the collapse: static 473.3 MB, video 228.1 MB (textures 135.4 MB, buffers 77.6 MB)
dig: frame ms (1200 frames) mean 6.504 | p50 6.393 | p95 7.947 | max 13.023 | draw calls p95 2725 | piece rebuild us mean 846 | max 2659 (234) | chunk rebuild us mean 1208 | max 2676 (234) | dig expected 468.3 cubes (60 a second over 7.81 s), removed 234 cubes of pieces and 234 cells of the ground
memory after the dig: static 477.8 MB, video 243.5 MB (textures 135.4 MB, buffers 93.0 MB)
```

| Run | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Drive max | Collapse max | Dig max |
|---|---|---|---|---|---|---|---|
| 1 | 6.97 | 10.304 | 10.887 | 8.125 | 97.153 | 41.831 | 13.581 |
| 2 | 6.81 | 10.143 | 10.434 | 7.813 | 67.605 | 29.507 | 15.563 |
| 3 | 6.72 | 10.194 | 10.942 | 7.947 | 72.435 | 26.978 | 13.023 |

**Every phase's p95 is under 16.7 ms in every run**, the highest 10.942 ms
(the collapse, run 3), 5.8 ms inside the target. **The load is under 20 s
in every run**, the longest 6.97 s: 1.5 s of the engine starting, 4.8 to
5.0 s of building the city (the first `PieceView` of each type, which reads
its cubes back from the GPU, included) and 0.4 s to the first frame.

What else the runs show:

- **The dig keeps its rate.** In every run it removed every cube it owed,
  within the one still owed at the end: 478 of 478.8, 468 of 468.5, 468 of
  468.3, half of pieces and half of the ground. A piece rebuild costs about
  0.85 ms on average and 3.0 ms at the slowest, a chunk rebuild about 1.2 ms
  and 2.7 ms: about 60 ms of work a second at 60 cubes a second, a rebuild
  every other frame or so, and the dig's p95 stays the lowest of the three
  phases.
- **No stall.** The slowest frame of any phase is 97.2 ms (the drive, run
  1), and each phase's mean is within 0.15 ms from run to run.
- **Draw calls**: 3791 to 3796 at the 95th percentile in the drive, 3099 in
  the collapse, 2725 in the dig, all without visibility ranges.
- **Memory**: about 471 MB static after the drive and 478 MB after the dig;
  video memory 228 MB, 243.5 MB after the dig (its rebuilt meshes, 15.5 MB
  more in buffers).

**Before the T-junction fix.** The first three runs, at `f44ae3e` from
16:31 to 16:34, with each ground rectangle drawn as two triangles: load
6.68, 6.65 and 6.70 s (build 4.74 to 4.77 s); p95 drive 9.965, 10.164 and
10.091 ms, collapse 10.863, 10.765 and 10.757 ms, dig 8.262, 7.481 and
7.941 ms; video memory 210.2 MB after the drive (buffers 59.7 MB); chunk
rebuild 1.0 ms on average, 2.2 ms at the slowest. Run by run, the fix's fans
cost 17.9 MB of video memory in buffers, up to 0.3 s of load (0.03 to
0.24 s of build) and about 0.2 ms on a chunk rebuild's mean, and move no
phase's p95 by more than 0.34 ms either way. Run 2 of those had two stalls, a 1.34 s frame in the drive
and a 3.51 s frame in the collapse, that lifted its means (8.5 and 10.8 ms)
but not its p95; neither came back in the other runs then or in any run
since, and the cause was not found ("Known costs for plan 1b").

### Captures

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn -- --capture-dir=<captures>
```

`<captures>` being `workspace/2026-12-25_scrap-arena/captures/`: a fourth,
separate run at `29800b2`, at 17:01 right after the three timed ones and not
one of them, saving the middle frame (frame 600 of 1200) of each phase. Its
lines, for comparison only (its memory lines left out):

```text
captures: the middle frame of each phase, to <captures> (a capture run: its frame times are not the bench's)
load: 6.99 s from start to the first frame drawn (before the build 1.49 s, build 5.08 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.884 | p50 7.443 | p95 10.100 | max 155.812 | draw calls p95 3790 | piece rebuild us none | chunk rebuild us none
collapse: frame ms (1200 frames) mean 8.017 | p50 7.796 | p95 11.040 | max 235.046 | draw calls p95 3099 | piece rebuild us none | chunk rebuild us none
dig: frame ms (1200 frames) mean 6.633 | p50 6.482 | p95 7.871 | max 148.931 | draw calls p95 2725 | piece rebuild us mean 840 | max 3325 (239) | chunk rebuild us mean 1202 | max 2398 (238) | dig expected 477.6 cubes (60 a second over 7.96 s), removed 239 cubes of pieces and 238 cells of the ground
```

Its slowest frames, 148.9 to 235.0 ms, are above any timed run's (97.2 ms);
this run alone saves a PNG in one frame of each phase.

- `cubes-stage-1-scale-drive.png`: on the drive's loop, asphalt ahead between
  concrete lots, a brick building on the left and a water tower on the
  right, the city's buildings fading into the haze down the street. The same
  cel bands, outlines and wear as the district.
- `cubes-stage-1-scale-collapse.png`: the tower from 60 m, about 4.8 s into
  the phase (frame 600 times the phase's mean of 8.017 ms), after its ground
  storey broke. Its upper storeys have dropped onto the ground storey's
  rubble and stand as a column of falling bodies, the top storey and the
  roof toppling off; the lots and buildings around it are washed out by the
  haze at that distance.
- `cubes-stage-1-scale-dig.png`: from the dig's crossing, about 4.0 s into
  the phase (frame 600 times the phase's mean of 6.633 ms). Dug cells show as
  dark square holes in the asphalt and the concrete. Within 40 m several
  legs and pillars have cubes missing, with cubes floating above the gaps:
  across the street on the right, two legs of a catwalk and one of its
  middle legs stand as separate cubes with gaps between them, their upper
  cubes in the air under the deck, and the concrete pillar of the building
  beside them has cubes gone from its edge; on the left, a leg of the
  catwalk by the street has lost cubes, the ones above the gaps still in
  the air. Nothing in this plan makes the parts of a piece fall (plan 1b).
  The ground shows no dotted lines (below).

### The ground's seams, found and closed

The first dig capture, at `f44ae3e`, showed rows of single dark pixels, each
a small "+", along straight lines of the ground near the dig: across the
concrete lot on the left, along the left edge of the street, by a hole at
the street's right edge and near the far end of the street, where the
drive's capture, with nothing dug, showed none. The final review found them
to be holes of a pixel: the depth there read as the sky's, and the outline
pass, which compares the depth of four neighbouring pixels, drew each as a
"+".

**The cause: T-junctions.** `GroundGrid` drew the top of a chunk as large
rectangles, one for each run of a material, each two triangles. Where a
rectangle's corner lay inside the edge of another (at a material's edge,
round a hole, where a dug chunk's rectangles met the next chunk's), the two
faces did not share that point, and the rasteriser left gaps of a pixel
along the edge. The reviewer's probe, on a 64 x 64 grid with concrete where
x < 20, counted no such corner on the tops before any digging and 73 after
removing 12 top cells.

**The fix, in `GroundGrid` (`29800b2`).** Every rectangle the ground draws,
its tops, the walls and floors of its holes and its sides on the grid's
outer edge, has a vertex at each 0.5 m step round its edge and is drawn as a
fan of triangles round its centre. Those vertices are all multiples of 0.5 m
in the grid's space, and every chunk's body sits at the grid's own
transform, so two faces that share an edge share all its vertices, in one
chunk or in two, whatever their materials. A chunk with no cell of its own
removed that draws a wall facing the hole of the chunk beside now casts
shadows too, as a dug chunk does. `tests/test_ground_grid.gd` checks that no
vertex of the ground lies inside the edge of another triangle, on a grid
never dug and after removals in a chunk, at a material's edge, on chunks'
borders, on the grid's edge and below the top layer, and that the wall
beside a hole casts shadows. The same test, run against the code before the
fix, counted 2 such vertices on the grid never dug (on its outer sides,
where the top layer's rectangles meet the dirt's) and 148 after the
removals.

**Before and after.** The new dig capture shows the same frame as the old
(the same holes, pieces and camera). Of the 517 pixels that differ by more
than 40 of 255 between the two, 514 are the dots, darker in the old, and 3
lengthen a far hole's outline by a pixel in the new. At 4x zoom the lines of
"+" across the lot, along the street's edge and by the hole are gone, and
the rest of the ground shows none. A flat chunk now draws a few hundred
triangles in place of about ten, which is where the video memory and the
build time above go.

### Known costs for plan 1b

Measured in earlier tasks or found by the final review, and not exercised
by the bench at its rate; plan 1b's rules will hit them:

- **The first `PieceView` of a type** (or of a painted copy) costs about 40
  ms (brick wall) to 360 ms (the water tower's tank), mostly reading each
  cube's mesh back from the GPU; a second piece of the type costs 0.05 to
  8 ms. It is paid at load, inside the city's build above; a type first seen
  in play would hitch.
- **Each `hide_cell` re-uploads every surface of the piece's mesh**: about
  0.25 ms (brick wall) to 2.5 ms (container, tank) per cube; 20 hides of a
  container cost about 38 ms. A blast that takes many cubes from one piece
  in a frame wants a batched hide (hide many, rebuild once).
- **A heavily dug chunk gets slow**: with about 1500 cells removed in one
  chunk, one more `remove_cell` costs about 15 ms, most of it
  `ModuleView.cover` over the chunk's cut columns. The bench's dig spreads
  its cells over a 40 m circle, so no chunk gets there.
- **The hit-surface lookup** that `ImpactEffects` keeps on a piece's mesh
  goes stale after `hide_cell` ("Note for plan 1b" above): plan 1b must clear
  or rebuild it when a piece's mesh changes.
- **A piece's mesh keeps its hidden cubes' vertices**, so its AABB stays the
  whole piece's: not the standing extent.
- **Seams between chunk bodies** are untested under a vehicle: the bench
  moves a camera, not a body.
- **The first shot on each type builds its hit lookup from the GPU.**
  `ImpactEffects._lookup_of` (`impact_effects.gd:462`) calls
  `mesh.get_faces()`, which reads the merged cube mesh back, inner `cut`
  faces included, up to 69168 triangles (the container's, read from each
  kit type's `PieceView` by a scratch script): a candidate, not proven, for
  the fight bench's slowest frame going from 26.4 to 35.0 ms ("The M2 benches
  against stage 7"). Build it from `PieceView.Shared`'s arrays, which are
  already on the CPU.
- **Ground chunks have the same stale hit lookup as pieces**: `GroundGrid`
  rebuilds a chunk's mesh in place (`_draw`, `clear_surfaces`), so a lookup
  made on it before a `remove_cell` describes the faces it had then.
- **Each damaged piece copies its type's whole vertex buffer**: the dig's
  rebuilt meshes, its pieces' and its chunks', add 15.5 MB of video memory
  in buffers (above).
- **Jolt's `max_contact_constraints` and `max_body_pairs`** are still at
  their defaults in `project.godot` (only `max_bodies` is raised): watch
  them in plan 1b's collapses, which split pieces into more bodies.
- **The global shader buffer holds 16384 instances**
  (`buffer_size=262144`), against about 11.5 thousand in the city (its 7536
  pieces and 3969 ground chunks, all drawn with `surface.gdshader`'s
  instance uniforms): tight for plan 1b's fragments, which each take an
  instance.
- **The runtime-merged cube meshes have no levels of detail.** Options for
  plan 1b: build levels of detail on the shared intact mesh once per type, or
  draw an intact piece with its whole model (which keeps the import's levels
  of detail and draws no hidden inner `cut` face) and switch it to the cube
  mesh at its first `hide_cell`, a design change and the owner's call.
- **The stalls of the first run 2** ("Before the T-junction fix" above) are
  not explained. Logging each frame over 100 ms, with its index and time
  into the phase, `Performance.TIME_PROCESS`, `TIME_PHYSICS_PROCESS`, the
  physics steps of that frame, the viewport's CPU and GPU render times and
  the pipeline compilation counters, over five runs or more, would settle
  whether the process was held up from outside.

### The gate

Both targets hold at `29800b2`, after the ground's T-junctions were closed:
every phase's p95 is under 16.7 ms in all three runs (the highest 10.942 ms,
the collapse), and the load is under 20 s in all three (the longest 6.97 s).
Part 1 goes on to plan 1b, written from these numbers. The plan's Result
line records it.

The rest of the plan's evidence is above: the kit's cut times and cube
counts ("Kit cut into cubes"), the hollow water tower ("The water tower is
hollow", task 3a, the owner's decision), and the district's captures before
and after with the M2 benches against stage 7 ("District drawn from cubes").
