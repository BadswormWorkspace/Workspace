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
| `water_tower_tank` | 7 x 5 x 7 | 14 x 10 x 14 | 1436 | 40746 | 3444 | 129.4 | 102.8 |
| `water_tower_roof` | 7 x 2 x 7 | 14 x 4 x 14 | 288 | 10552 | 624 | 56.7 | 27.2 |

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
triangles by 1.6 (`concrete_pillar`) to 16.9 (`water_tower_roof`), since
every cube closes its cut faces; `floor_slab` (12.5) and `water_tower_tank`
(11.8) come next. The water tower's tank is a solid
drum, as its model has always been, so most of its 1436 cubes are whole
boxes of cut faces inside it, 12 triangles each, drawn by no one until a
hole opens; the storage tank, now hollow, is 840. Task 6's bench measures
what that costs.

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
