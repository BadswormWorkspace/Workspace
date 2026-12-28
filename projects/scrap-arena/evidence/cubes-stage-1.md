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
    funnel does not stay solid: the solid one filled 12 whole cells (row
    `j = 1` of the old cubes).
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

The whole run took 2 min 18 s. A second build gave the same cut times
(85.6 s and 36.9 s) and six files with the same bytes. It printed no
validation line (no `had invalid geometry`). A copy of the script that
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
