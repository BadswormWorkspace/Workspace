# M2 bases evidence, task 4b: occupancy volumes for R03, R07 and M04

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Blender 5.3.1, Eevee for the renders; Godot 4.8
stable for the import. Source revision: `4da477e` (its `art/` and
`game/data/models/` are those of `8c0dbff`) plus the changes of this task;
the commit that makes this task is the code the results below describe.
Every output below is from the final build unless its section says it is
from an earlier state, and says which. The final build's glbs and layouts
are the ones every check, the import and the renders ran on.

Commands run from `projects/scrap-arena/game/` unless a block says
otherwise, with `blender` standing for Blender 5.3's `blender.exe`, `godot`
for Godot 4.8's `Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a scratch
folder outside the repository. The agent's own check scripts are in
`<scratch>/t4b`; none of them is in the repository.

Each log is pasted whole, as the command wrote it, with two rewrites: the
scratch folder's absolute path reads `<scratch>`, and the repository's
absolute path is dropped, so a path in the repository reads from its root
(`projects\scrap-arena\...`). The Godot log also has its colour codes and
carriage returns taken out. Nothing else in a log is changed.

Every result here is an agent check or an agent's look at a Blender render.
None is the owner's acceptance: the owner judges the bases at Task 5.

## What the task adds

- `art/shared/base_pipeline.py`:
  - `BaseBuild.occupancy(module, bm, name=None)`: an authored convex shape
    for a type's occupancy, kept as an object `<type>.occupancy.<i>` in the
    collection `<type>_occupancy`, with its id in the custom property
    `occupancy_id` (default `occupancy_<i>`).
  - `finish()` writes each type's `"occupancy"` into the layout: the
    authored shapes when the type has any, else one shape per proxy
    (`proxy_<i>`). Each entry is the convex hull's corners in module space;
    a shape with fewer than 4 or more than `OCCUPANCY_POINTS = 64` corners
    stops the build. The occupancy is worked out right after the cubes, so a
    bad shape stops the build before any file is written.
  - `place_hull(placement, points)`: a type's hull points placed through a
    placement, by `place_point`, so a copy reads them through its facing.
  - Hull helpers: `convex_hull`, `hull_points`, `hull_planes`,
    `hull_corners`, `within_hull`, `add_hull`. `hull_corners` drops every
    vertex of bmesh's hull that lies within `HULL_TOLERANCE = 1e-6` m of the
    hull of the others (see "The overlay's spikes" below).
  - Shape helpers for the build scripts: `bm_points` (a bmesh of bare
    points, for a hull), `bm_round` (a prism round an axis whose sides all
    lie outside the circle) and `box_corners`. `box_corners` replaces three
    copies of a `corners` helper that this task had first put in each build
    script.
  - Skin anchors seat on their own type: face, edge and corner anchors are
    generated only where the seat probe first meets a part of the anchor's
    own type, and hangers only on a solid surface of their own type
    (ruling 1).
- `art/shared/attachments.py`: `seat_types(own, body)`, and the anchor
  generators take the anchor's own type.
- `art/shared/verify_base.py`, three new checks:
  - `anchor seats on own type`: every anchor's seat probe first meets a
    part of its own type, at every placement of that type. A failure names
    the anchor, the type it lands on and the part.
  - `occupancy present`: every type has at least one shape; the line lists
    each shape's id and corner count.
  - `occupancy contains`: every vertex of every part of the type, solid or
    not, lies inside at least one of its hulls within
    `OCCUPANCY_TOLERANCE = 0.02` m. A failure names the type, the farthest
    vertex outside (in module space), its part and its distance.
  - Overlaps between a base's own types are not checked: base parts touch by
    design (`m2-occupancy-design.md` goal 5).
- `art/shared/cel_preview.py`: the overlay view draws each placement's
  occupancy hulls as green wireframes (0.01 m), the copies' too.
- `art/shared/tests/test_base_pipeline.py`: the checks of Step 1 below.
- `art/r03/build_r03.py`, `art/r07/build_r07.py`, `art/m04/build_m04.py`:
  each type's authored shapes; R03's hub flange and barrel (ruling 2) and
  M04's shoulder and hip plate trims (ruling 3).
- Rebuilt: the three layouts and blends, `game/data/models/r03/r03_wheel.glb`
  and `game/data/models/m04/m04_torso.glb`. Every other glb keeps its sha1
  (see "Which glbs changed").
- `<card>/captures/m2-bases-4b-r03-overlay.png`, `-r07-overlay.png`,
  `-m04-overlay.png`, `-m04-trim-before-side.png` and
  `-m04-trim-after-side.png`. All are Blender renders, not the game.

The game reads none of this yet: `game/tools/apply_model_layout.gd` skips
layout keys it does not know.

## Each type's occupancy

Every type of the three bases has parts outside its cubes, so every type
has authored shapes; none uses the one-shape-per-proxy default, which the
fixture's `box` covers. The counts are the `occupancy present` lines of the
final verify runs below. "What reaches out" is from the probe in "Why each
type needed authored shapes", which ran on each base's build script as it
was at the task's start, with only the proxies as shapes; the distances are
how far each part's farthest vertex lies outside every proxy.

| Type | Shapes (corners) | What reaches out of the cubes at the start |
| --- | --- | --- |
| `r03_wheel` | `wheel` (32) | the tyre and tread 0.092 m and the beadlock bolts 0.104 m past the cubes' outer face; the proxy, a 48-sided cylinder, also has 96 corners, over the limit |
| `r03_cage` | `hoops` (8), `mount` (8) | the weapon mount's plate, bolts and the top port's marker, up to 0.154 m above the cubes |
| `r03_engine` | `bay` (10), `rear_fender_left` (23), `rear_fender_right` (23) | the rear fenders and their lips, up to 0.388 m out; the lower rails, 0.160 m below y 0.5 |
| `r03_chassis` | `spine` (8), `tower_left` (8), `front_fender_left` (25), `pod_left` (12), `tower_right` (8), `front_fender_right` (25), `pod_right` (12) | the front fenders and lips 0.140 m out, the front suspension's brackets 0.130 m and damper shafts 0.101 m out, the side pods, nerf bars and side port markers |
| `r07_wheel` | `wheel` (32) | the bead ring's bolts 0.177 m and the tread 0.170 m past the cubes' outer face |
| `r07_cab` | `cab` (10), `flare_left` (8), `mirror_left` (14), `flare_right` (8), `mirror_right` (14), `exhaust` (8), `intake` (8) | the mirrors 0.330 m, the exhaust stack 0.310 m, the air intake 0.296 m and the fender flares 0.251 m out |
| `r07_bed` | `bed` (8), `headboard` (8) | the headboard 0.620 m above the cubes |
| `r07_chassis` | `frame` (8), `front_bumper` (12), `tool_boxes` (8), `rear_end` (16) | the mud flaps 0.200 m out, and the core's skid plate and ring 0.038 m and 0.028 m |
| `m04_torso` | `tub` (8), `brow` (8), `pelvis` (8), `shoulder_left` (8), `hip_plate_left` (26), `shoulder_right` (8), `hip_plate_right` (26), `back` (16) | the hip plates 0.524 m out, the exhausts and caps up to 0.496 m and the back port's marker 0.316 m out |
| `m04_thigh_l`, `m04_thigh_r` | `thigh` (38), `hip_pin` (32) | the knee fork's tines 0.451 m and the hip pin's nut 0.115 m |
| `m04_shin_l`, `m04_shin_r` | `shin` (40), `knee_pin` (32) | the ankle fork's tines 0.352 m, the shin bands 0.096 m and the knee pin's nuts 0.090 m |
| `m04_foot_l`, `m04_foot_r` | `ankle` (22), `ankle_pin` (32), `sole` (14) | the sole and shell 0.160 m, the toe box 0.140 m, the toes 0.130 m and the ankle pin's nuts 0.090 m |

What each shape holds:
- **R03:**
  - `wheel`: a round prism about the axle, from the beadlock bolts' heads
    on the outer face to the cubes' inner edge, where the carrier ends.
  - `hoops`: the roll cage from its feet, drawn in to the hoops' tops and
    the light bar. `mount`: from the roof plate to the top port's marker.
  - `bay`: from the firewall to the rear port's marker, from the lower rails
    up to the motor, rising to the deck's rail over the deck.
    `rear_fender_<side>`: each rear fender with its lip, wall and stay,
    sampled along its arch.
  - `spine`: from the front port's marker to the floor's back, under the
    hood. `tower_<side>`: the front suspension's tower over the spine.
    `front_fender_<side>`: the fender with its valance and lip, sampled
    along its arch. `pod_<side>`: the side pod with its nerf bar and side
    port marker.
- **R07:**
  - `wheel`: as R03's.
  - `cab`: a prism across the cab, along its profile, from the bumper's top
    to the roof's marker. `flare_<side>`: the front fender flare.
    `mirror_<side>`: the mirror's head and its arm. `exhaust` and `intake`:
    the stack and the air intake behind the cab.
  - `bed` and `headboard`.
  - `frame`: from port marker to port marker, with the core bay's ring and
    skid plate. `front_bumper`: the bumper with its lamps under the grille.
    `tool_boxes`: across the bay, with the side port markers. `rear_end`:
    the rear bumper and its lamps, and the mud flaps on their bar.
- **M04** (each leg segment's shapes are the left one's, mirrored for the
  right; all in the neutral pose):
  - `tub`: the tub with its chest plate, lamps, side panels, vents, rim
    bolts and the chest port's marker. `brow`: the visor's brow. `pelvis`:
    the pelvis and the hips' bearings. `shoulder_<side>` and
    `hip_plate_<side>`: each with its port marker. `back`: the back pack,
    its exhausts and brackets and the back port's marker.
  - `thigh`, `shin`: a prism across the leg's column, round the segment's
    lug, beam, armour and fork tines. `hip_pin`, `knee_pin`, `ankle_pin`: a
    round prism along the pin out to its nuts.
  - `ankle`: the foot's lug and block. `sole`: the sole, toes and heel
    spur, which stand outboard of the column.

The worst vertex outside every hull, from the final verify runs:
`r03_cage.feet` 0.004 m, `r03_chassis.front_fender_bolts` 0.001 m,
`r07_wheel.tread` 0.001 m, every M04 type under 0.0005 m (printed as
0.000 m), and none outside for `r03_wheel`, `r03_engine`, `r07_cab`,
`r07_bed` and `r07_chassis`.

## Steps 1 to 4: the test

The test is `art/shared/tests/test_base_pipeline.py`. Its new checks:
- The layout has `occupancy` for every type of the fixture.
- `box`, with no authored shape, has one shape per proxy, each its proxy's
  hull.
- `lump` has its authored shape only, in its module space, not its proxy.
  The shape is given as its corners plus points on its edges and a side;
  the layout keeps the corners only.
- `peg` has its two authored shapes; its turned copy's hulls, placed through
  the copy's facing, lie on its drawn occupancy objects and hold its drawn
  parts.
- Every hull has 4 to 64 points.
- A hull's corners leave out points on its edges, and a hull merged into
  flat sides has no face corner near 0 or 180 degrees (the ramp, see "The
  overlay's spikes").
- `verify_base` passes `occupancy present` and `occupancy contains` on the
  fixture. It fails `occupancy contains` for a part 0.10 m outside every
  hull, naming the type and a distance of 0.10 ± 0.01 m; it fails
  `occupancy present` for a type with no shape; and it fails
  `occupancy contains` for a `solid=False` tube outside the hulls.
- `verify_base` passes `anchor seats on own type` on the fixture, and fails
  an anchor whose probe lands on another type's part (an anchor added on
  `box`'s left face, whose probe meets `peg`'s plate), naming the anchor and
  that type.
- The overlay draws each placement's hulls, the turned copy's too, as a
  green wireframe; the overlay render still writes its five PNGs.

### RED: the test on the shared code of `4da477e`

`<scratch>/t4b/red-head/art/shared` holds the shared code of `4da477e` and
this task's test (run from `projects/scrap-arena`):

```text
> git diff --stat HEAD -- art/shared/tests/test_base_pipeline.py
 .../art/shared/tests/test_base_pipeline.py         | 213 ++++++++++++++++++++-
 1 file changed, 203 insertions(+), 10 deletions(-)
> git show HEAD:projects/scrap-arena/art/shared/attachments.py | cmp - <scratch>/t4b/red-head/art/shared/attachments.py && echo "attachments.py: HEAD's"
attachments.py: HEAD's
> git show HEAD:projects/scrap-arena/art/shared/base_pipeline.py | cmp - <scratch>/t4b/red-head/art/shared/base_pipeline.py && echo "base_pipeline.py: HEAD's"
base_pipeline.py: HEAD's
> git show HEAD:projects/scrap-arena/art/shared/cel_preview.py | cmp - <scratch>/t4b/red-head/art/shared/cel_preview.py && echo "cel_preview.py: HEAD's"
cel_preview.py: HEAD's
> git show HEAD:projects/scrap-arena/art/shared/modelling.py | cmp - <scratch>/t4b/red-head/art/shared/modelling.py && echo "modelling.py: HEAD's"
modelling.py: HEAD's
> git show HEAD:projects/scrap-arena/art/shared/verify_base.py | cmp - <scratch>/t4b/red-head/art/shared/verify_base.py && echo "verify_base.py: HEAD's"
verify_base.py: HEAD's
> git show HEAD:projects/scrap-arena/art/shared/wheel_linkage.py | cmp - <scratch>/t4b/red-head/art/shared/wheel_linkage.py && echo "wheel_linkage.py: HEAD's"
wheel_linkage.py: HEAD's
> cmp art/shared/tests/test_base_pipeline.py <scratch>/t4b/red-head/art/shared/tests/test_base_pipeline.py && echo "the test: this task's"
the test: this task's
```

Run as it is, the test cannot import `bm_points`. Exit status 1:

```text
> blender -b --factory-startup -P <scratch>/t4b/red-head/art/shared/tests/test_base_pipeline.py -- <scratch>/t4b/red1
Traceback (most recent call last):
  File "<scratch>\t4b\red-head\art\shared\tests\test_base_pipeline.py", line 713, in <module>
    failed = main()
  File "<scratch>\t4b\red-head\art\shared\tests\test_base_pipeline.py", line 699, in main
    check_failed_export(checks, scratch)
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^
  File "<scratch>\t4b\red-head\art\shared\tests\test_base_pipeline.py", line 194, in check_failed_export
    build_fixture(scratch)
    ~~~~~~~~~~~~~^^^^^^^^^
  File "<scratch>\t4b\red-head\art\shared\tests\test_base_pipeline.py", line 126, in build_fixture
    from base_pipeline import BaseBuild, bm_points
ImportError: cannot import name 'bm_points' from 'base_pipeline' (<scratch>\t4b\red-head\art\shared\base_pipeline.py)
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
base pipeline: FAIL
```

`<scratch>/t4b/red_runner.py` runs the same test on the same code with
stand-ins for the five names it lacks: an `occupancy()` that adds nothing, a
`place_hull()` that places nothing, a `bm_points()` that adds bare
vertices, a `hull_points()` that gives the points back and a
`convex_hull()` that is bmesh's own hull, nothing taken out. It first
asserts that none of the five exists in that code. The old checks pass and
every new one fails: 36 PASS, 16 FAIL, exit status 1.

```text
> blender -b --factory-startup -P <scratch>/t4b/red_runner.py -- <scratch>/t4b/red-head/art/shared <scratch>/t4b/red2
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
PASS a failed export raises and removes no glb from the models folder
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:47:22 | INFO: Starting glTF 2.0 export
22:47:22 | INFO: Extracting primitive: box.cell_0_0_0
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_0_0_1
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_0_1_0
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_0_1_1
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_1_0_0
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_1_0_1
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_1_1_0
22:47:22 | INFO: Primitives created: 7
22:47:22 | INFO: Extracting primitive: box.cell_1_1_1
22:47:22 | INFO: Primitives created: 2
22:47:22 | INFO: Extracting primitive: box.cell_2_0_0
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_2_0_1
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_2_1_0
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_2_1_1
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_3_0_0
22:47:22 | INFO: Primitives created: 4
22:47:22 | INFO: Extracting primitive: box.cell_3_0_1
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_3_1_0
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Extracting primitive: box.cell_3_1_1
22:47:22 | INFO: Primitives created: 2
22:47:22 | INFO: Finished glTF 2.0 export in 0.11667513847351074 s

box: 16 pieces for 16 cubes, 1838 triangles, 0 triangles dropped
22:47:22 | INFO: Starting glTF 2.0 export
22:47:22 | INFO: Extracting primitive: lump.cell_0_0_0
22:47:22 | INFO: Primitives created: 3
22:47:22 | INFO: Finished glTF 2.0 export in 0.015421867370605469 s

lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
22:47:22 | INFO: Starting glTF 2.0 export
22:47:22 | INFO: Extracting primitive: peg.cell_0_0_0
22:47:22 | INFO: Primitives created: 2
22:47:22 | INFO: Finished glTF 2.0 export in 0.009709835052490234 s
00:06.610  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:06.657  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:06.844  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:07.032  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:07.266  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:07.469  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:07.657  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:07.844  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:08.016  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:08.188  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:08.360  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:08.547  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:08.704  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:08.875  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:09.016  blend            | Read blend: "<scratch>\t4b\red2\fixture.blend"
00:10.641  render           | Saved: '<scratch>\t4b\red2\renders\fixture-front.png'
00:11.063  render           | Saved: '<scratch>\t4b\red2\renders\fixture-side.png'

peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
removed gone.glb, which this build did not write
wrote <scratch>\t4b\red2\fixture_layout.json
saved <scratch>\t4b\red2\fixture.blend
PASS finish removes the glbs it did not write and keeps its own and the other files
PASS box claims its 16 cells
PASS lump keeps its own cell
PASS the cells both proxies fill go to box, first in the build order
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
PASS peg is modelled once and placed twice, the copy turned around
PASS the inset face's anchors have offset -0.10 +- 0.01
PASS the face behind the tube has no anchor
PASS the face behind the turned copy's plate has no anchor
PASS box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box
PASS the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
PASS the face whose centre lies in box's keep-clear box has no anchor
PASS no anchors on lump and peg, which are no body types
PASS the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
PASS the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
PASS every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube
PASS every corner of box with three anchored faces has a corner anchor, but the one under the lamp
PASS edge and corner anchors sit on the grid edge or corner, n the normalised sum of their faces, offset their outermost face's
PASS every anchor's n and u are perpendicular unit vectors
PASS the hanger is a hanger anchor on box's surface
PASS each type's report has pieces == cubes
PASS dropped_triangles counts lump's foot inside box, and nothing of box or peg
FAIL the layout JSON has every key of the interfaces
FAIL the layout has occupancy shapes for every type ({'box': 0, 'lump': 0, 'peg': 0})
FAIL box, with no authored shape, has one shape per proxy, each its proxy's hull ([])
FAIL lump has its authored shape only, in its module space, not its proxy, and its corners only, not the points given on its edges and side ([])
FAIL peg has its two authored shapes, in its module space ([])
FAIL every hull has 4 to 64 points ([])
Warning: Library file, loading empty scene
FAIL peg's turned copy: its hulls, placed through the copy's facing, lie on its drawn occupancy shapes and hold its drawn parts (placed [], drawn [], parts held False)
FAIL a hull's corners leave out the points on its edges ([(0.0, 0.9208, -0.16), (0.0, 0.9416, -0.32), (0.0, 0.9508, -0.16), (0.0, 0.9624, -0.48), (0.0, 0.9716, -0.32), (0.0, 0.9924, -0.48), (0.3, 1.3208, -0.16), (0.3, 1.3416, -0.32), (0.3, 1.3624, -0.48)])
FAIL a hull merged into flat sides has the ramp's five sides, no face corner near 0 or 180 degrees (10 faces, angles [2.1344341156289848e-05, 2.1598954888982608e-05, 2.1656132888598583, 2.1656175577280896, 5.2052799093907245, 5.205290154674479, 17.256575390874765, 18.367285385776608, 32.260827601046124, 32.26083101614071, 35.62385906910408, 36.869897309578676, 36.86990072467326, 51.99217177351327, 51.992188848986196, 66.82385242411509, 66.82386608449343, 77.387791824672, 77.38779865486116, 77.55228327045342, 77.55231059121009, 84.08041415461152, 95.74698514382942, 95.7470124645861, 95.91955670339897, 97.40691918762846, 97.40691918762846, 140.96449035509298, 140.96449035509298, 179.9999640278213])
Warning: Library file, loading empty scene
  verify on the fixture:
    PASS box: box.glb has one piece per cube (cubes: 16)
    PASS lump: lump.glb has one piece per cube (cubes: 1)
    PASS peg: peg.glb has one piece per cube (cubes: 1)
    PASS cubes: no cube belongs to two types (cubes placed: 19)
    PASS cubes: the core cells are free (core cells: 8)
    PASS core: placed at (2, 2, 1) facing (0, 0, -1), on the core cells
    PASS box: 0 of the 1838 triangles cut are dropped (0.00%, limit 1%)
    FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
    PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
    PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
    PASS box: 52 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
    PASS lump: no anchors to measure
    PASS peg: no anchors to measure
    PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 3)
    PASS triangles: the base is drawn with 1914 triangles (budget 120000)
PASS verify passes a port placed on the surface
PASS verify passes every other check on the fixture and fails only lump's dropped triangles
Warning: Library file, loading empty scene
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
Warning: Library file, loading empty scene
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
PASS verify passes the core placed on the core cells
Warning: Library file, loading empty scene
    FAIL core: placed at (2, 2, 0) facing (0, 0, -1), it covers [(2, 2, 0), (2, 3, 0), (3, 2, 0), (3, 3, 0)] off the core cells and leaves [(2, 2, 2), (2, 3, 2), (3, 2, 2), (3, 3, 2)] of them
PASS verify fails a core placed off the core cells
Warning: Library file, loading empty scene
    FAIL box: anchors off: corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type
PASS verify fails a corner anchor whose ray first meets the lamp
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
Warning: Library file, loading empty scene
    FAIL keep-clear: face box/face_3_1_1_+x in box/wheel; hanger box/skirt in box/wheel
PASS verify fails a hanger inside a keep_clear_cylinder
Warning: Library file, loading empty scene
    FAIL keep-clear: port box/top in lump/reach
PASS verify fails a port inside another type's keep_clear_box
FAIL verify passes occupancy present and occupancy contains for every type of the fixture ([])
Warning: Library file, loading empty scene
FAIL verify fails occupancy contains when a part reaches 0.10 m outside every hull, naming the type and a distance of 0.10 +- 0.01 ([])
Warning: Library file, loading empty scene
FAIL verify fails occupancy present for a type with no shape ([])
Warning: Library file, loading empty scene
FAIL verify fails occupancy contains when a solid=False tube lies outside the hulls ([])
FAIL verify passes anchor seats on own type on the fixture (['PASS box: 52 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type'])
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_0_0_0_-x rests on no solid surface of a body type
FAIL verify fails an anchor whose probe lands on another type's part, naming the anchor and that type (['FAIL box: anchors off: face face_0_0_0_-x rests on no solid surface of a body type'])
Warning: Library file, loading empty scene
rendered <scratch>\t4b\red2\renders\fixture-front.png
rendered <scratch>\t4b\red2\renders\fixture-side.png00:11.532  render           | Saved: '<scratch>\t4b\red2\renders\fixture-top.png'
00:11.985  render           | Saved: '<scratch>\t4b\red2\renders\fixture-three_quarter.png'
00:12.454  render           | Saved: '<scratch>\t4b\red2\renders\fixture-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

rendered <scratch>\t4b\red2\renders\fixture-top.png
rendered <scratch>\t4b\red2\renders\fixture-three_quarter.png
rendered <scratch>\t4b\red2\renders\fixture-overlay.png
PASS render_views renders the five views as non-empty 1600x900 PNGs
FAIL the overlay draws each placement's occupancy hulls, the turned copy's too, as a green wireframe (expected 0 points, drawn 0, green False, wireframe False)
base pipeline: FAIL
```

The ramp's checks also fail on the final code with only `hull_corners`'
filter taken out (50 PASS, 2 FAIL, exit status 1). The copy differs from
the final code in that one place:

```text
> diff art/shared/base_pipeline.py <scratch>/t4b/red3/art/shared/base_pipeline.py
563,569d562
<     i = 0
<     while i < len(corners):
<         rest = corners[:i] + corners[i + 1:]
<         if within_hull(rest, corners[i]):
<             corners = rest
<         else:
<             i += 1
> blender -b --factory-startup -P <scratch>/t4b/red3/art/shared/tests/test_base_pipeline.py -- <scratch>/t4b/red3/out
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
PASS a failed export raises and removes no glb from the models folder
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:46:25 | INFO: Starting glTF 2.0 export
22:46:25 | INFO: Extracting primitive: box.cell_0_0_0
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_0_0_1
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_0_1_0
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_0_1_1
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_1_0_0
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_1_0_1
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_1_1_0
22:46:25 | INFO: Primitives created: 7
22:46:25 | INFO: Extracting primitive: box.cell_1_1_1
22:46:25 | INFO: Primitives created: 2
22:46:25 | INFO: Extracting primitive: box.cell_2_0_0
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_2_0_1
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_2_1_0
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_2_1_1
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_3_0_0
22:46:25 | INFO: Primitives created: 4
22:46:25 | INFO: Extracting primitive: box.cell_3_0_1
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_3_1_0
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Extracting primitive: box.cell_3_1_1
22:46:25 | INFO: Primitives created: 2
22:46:25 | INFO: Finished glTF 2.0 export in 0.11287164688110352 s

box: 16 pieces for 16 cubes, 1838 triangles, 0 triangles dropped
22:46:25 | INFO: Starting glTF 2.0 export
22:46:25 | INFO: Extracting primitive: lump.cell_0_0_0
22:46:25 | INFO: Primitives created: 3
22:46:25 | INFO: Finished glTF 2.0 export in 0.014197111129760742 s

lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
22:46:25 | INFO: Starting glTF 2.0 export
22:46:25 | INFO: Extracting primitive: peg.cell_0_0_0
22:46:25 | INFO: Primitives created: 2
22:46:25 | INFO: Finished glTF 2.0 export in 0.009538412094116211 s
00:06.234  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:06.297  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:06.468  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:06.640  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:06.828  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:07.000  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:07.172  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:07.359  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:07.547  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:07.718  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:07.890  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:08.062  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:08.234  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"

peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
removed gone.glb, which this build did not write
wrote <scratch>\t4b\red3\out\fixture_layout.json
saved <scratch>\t4b\red3\out\fixture.blend
PASS finish removes the glbs it did not write and keeps its own and the other files
PASS box claims its 16 cells
PASS lump keeps its own cell
PASS the cells both proxies fill go to box, first in the build order
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
PASS peg is modelled once and placed twice, the copy turned around
PASS the inset face's anchors have offset -0.10 +- 0.01
PASS the face behind the tube has no anchor
PASS the face behind the turned copy's plate has no anchor
PASS box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box
PASS the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
PASS the face whose centre lies in box's keep-clear box has no anchor
PASS no anchors on lump and peg, which are no body types
PASS the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
PASS the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
PASS every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube
PASS every corner of box with three anchored faces has a corner anchor, but the one under the lamp
PASS edge and corner anchors sit on the grid edge or corner, n the normalised sum of their faces, offset their outermost face's
PASS every anchor's n and u are perpendicular unit vectors
PASS the hanger is a hanger anchor on box's surface
PASS each type's report has pieces == cubes
PASS dropped_triangles counts lump's foot inside box, and nothing of box or peg
PASS the layout JSON has every key of the interfaces
PASS the layout has occupancy shapes for every type
PASS box, with no authored shape, has one shape per proxy, each its proxy's hull
PASS lump has its authored shape only, in its module space, not its proxy, and its corners only, not the points given on its edges and side
PASS peg has its two authored shapes, in its module space
PASS every hull has 4 to 64 points
Warning: Library file, loading empty scene
PASS peg's turned copy: its hulls, placed through the copy's facing, lie on its drawn occupancy shapes and hold its drawn parts
FAIL a hull's corners leave out the points on its edges ([(0.0, 0.9208, -0.16), (0.0, 0.9508, -0.16), (0.0, 0.9624, -0.48), (0.0, 0.9924, -0.48), (0.3, 1.3208, -0.16), (0.3, 1.3416, -0.32), (0.3, 1.3624, -0.48)])
FAIL a hull merged into flat sides has the ramp's five sides, no face corner near 0 or 180 degrees (6 faces, angles [2.1344341156289848e-05, 2.1598954888982608e-05, 2.1656132888598583, 2.1656175577280896, 36.869897309578676, 36.86990072467326, 82.59307899113871, 82.59308582132788, 84.08041415461152, 84.08044147536819, 84.25300620474857, 84.2530198651269, 95.74698514382942, 95.7470124645861, 95.91955670339897, 95.91956353358813, 97.40691918762846, 97.40691918762846, 140.96449035509298, 140.96449035509298, 179.9999640278213, 179.9999640278213])
Warning: Library file, loading empty scene
  verify on the fixture:
    PASS box: box.glb has one piece per cube (cubes: 16)
    PASS lump: lump.glb has one piece per cube (cubes: 1)
    PASS peg: peg.glb has one piece per cube (cubes: 1)
    PASS cubes: no cube belongs to two types (cubes placed: 19)
    PASS cubes: the core cells are free (core cells: 8)
    PASS core: placed at (2, 2, 1) facing (0, 0, -1), on the core cells
    PASS box: 0 of the 1838 triangles cut are dropped (0.00%, limit 1%)
    FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
    PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
    PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
    PASS box: 52 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
    PASS lump: no anchors to measure
    PASS peg: no anchors to measure
    PASS anchor seats on own type: box: the seat probes of its 52 anchors first meet its own parts, at its placement
    PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 3)
    PASS occupancy present: box: 2 shapes (proxy_0 8 points, proxy_1 8 points)
    PASS occupancy present: lump: 1 shape (occupancy_0 8 points)
    PASS occupancy present: peg: 2 shapes (occupancy_0 8 points, occupancy_1 8 points)
    PASS occupancy contains: box: the 372 vertices of its 11 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS occupancy contains: lump: the 16 vertices of its 2 parts lie inside its 1 hull within 0.02 m; none lies outside them
    PASS occupancy contains: peg: the 16 vertices of its 2 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS triangles: the base is drawn with 1914 triangles (budget 120000)
PASS verify passes a port placed on the surface
PASS verify passes every other check on the fixture and fails only lump's dropped triangles
Warning: Library file, loading empty scene
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
Warning: Library file, loading empty scene
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
PASS verify passes the core placed on the core cells
Warning: Library file, loading empty scene
    FAIL core: placed at (2, 2, 0) facing (0, 0, -1), it covers [(2, 2, 0), (2, 3, 0), (3, 2, 0), (3, 3, 0)] off the core cells and leaves [(2, 2, 2), (2, 3, 2), (3, 2, 2), (3, 3, 2)] of them
PASS verify fails a core placed off the core cells
Warning: Library file, loading empty scene
    FAIL box: anchors off: corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type
PASS verify fails a corner anchor whose ray first meets the lamp
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
Warning: Library file, loading empty scene
    FAIL keep-clear: face box/face_3_1_1_+x in box/wheel; hanger box/skirt in box/wheel
PASS verify fails a hanger inside a keep_clear_cylinder
Warning: Library file, loading empty scene
    FAIL keep-clear: port box/top in lump/reach
PASS verify fails a port inside another type's keep_clear_box
PASS verify passes occupancy present and occupancy contains for every type of the fixture
Warning: Library file, loading empty scene
    FAIL occupancy contains: lump: 12 of its 16 vertices lie more than 0.02 m outside its 1 hull; the farthest, (0.2, 0.49, 0.3) of lump.lamp, is 0.100 m out
PASS verify fails occupancy contains when a part reaches 0.10 m outside every hull, naming the type and a distance of 0.10 +- 0.01
Warning: Library file, loading empty scene
    FAIL occupancy present: peg: no occupancy shape
    FAIL occupancy contains: peg: no occupancy hull holds its 2 parts
PASS verify fails occupancy present for a type with no shape
Warning: Library file, loading empty scene
    FAIL occupancy contains: box: 20 of its 372 vertices lie more than 0.02 m outside its 1 hull; the farthest, (2.168, 0.05, 0.235) of box.pipe, is 0.168 m out
PASS verify fails occupancy contains when a solid=False tube lies outside the hulls00:08.422  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:08.593  blend            | Read blend: "<scratch>\t4b\red3\out\fixture.blend"
00:10.312  render           | Saved: '<scratch>\t4b\red3\out\renders\fixture-front.png'
00:10.734  render           | Saved: '<scratch>\t4b\red3\out\renders\fixture-side.png'
00:11.156  render           | Saved: '<scratch>\t4b\red3\out\renders\fixture-top.png'
00:11.609  render           | Saved: '<scratch>\t4b\red3\out\renders\fixture-three_quarter.png'
00:12.140  render           | Saved: '<scratch>\t4b\red3\out\renders\fixture-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

PASS verify passes anchor seats on own type on the fixture
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_0_0_0_-x rests on no solid surface of a body type
    FAIL anchor seats on own type: box: face face_0_0_0_-x seats on peg (peg.plate)
PASS verify fails an anchor whose probe lands on another type's part, naming the anchor and that type
Warning: Library file, loading empty scene
rendered <scratch>\t4b\red3\out\renders\fixture-front.png
rendered <scratch>\t4b\red3\out\renders\fixture-side.png
rendered <scratch>\t4b\red3\out\renders\fixture-top.png
rendered <scratch>\t4b\red3\out\renders\fixture-three_quarter.png
rendered <scratch>\t4b\red3\out\renders\fixture-overlay.png
PASS render_views renders the five views as non-empty 1600x900 PNGs
PASS the overlay draws each placement's occupancy hulls, the turned copy's too, as a green wireframe
base pipeline: FAIL
```

### GREEN

On the final code: 52 PASS, 0 FAIL, `base pipeline: PASS`, exit status 0.

```text
> blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py -- <scratch>/t4b/g4
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
PASS a failed export raises and removes no glb from the models folder
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:22:13 | INFO: Starting glTF 2.0 export
22:22:13 | INFO: Extracting primitive: box.cell_0_0_0
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_0_0_1
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_0_1_0
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_0_1_1
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_1_0_0
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_1_0_1
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_1_1_0
22:22:13 | INFO: Primitives created: 7
22:22:13 | INFO: Extracting primitive: box.cell_1_1_1
22:22:13 | INFO: Primitives created: 2
22:22:13 | INFO: Extracting primitive: box.cell_2_0_0
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_2_0_1
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_2_1_0
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_2_1_1
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_3_0_0
22:22:13 | INFO: Primitives created: 4
22:22:13 | INFO: Extracting primitive: box.cell_3_0_1
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_3_1_0
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Extracting primitive: box.cell_3_1_1
22:22:13 | INFO: Primitives created: 2
22:22:13 | INFO: Finished glTF 2.0 export in 0.12485051155090332 s

box: 16 pieces for 16 cubes, 1838 triangles, 0 triangles dropped
22:22:13 | INFO: Starting glTF 2.0 export
22:22:13 | INFO: Extracting primitive: lump.cell_0_0_0
22:22:13 | INFO: Primitives created: 3
22:22:13 | INFO: Finished glTF 2.0 export in 0.01834726333618164 s

lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
22:22:13 | INFO: Starting glTF 2.0 export
22:22:13 | INFO: Extracting primitive: peg.cell_0_0_0
22:22:13 | INFO: Primitives created: 2
22:22:13 | INFO: Finished glTF 2.0 export in 0.014525413513183594 s
00:07.484  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:07.547  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:07.750  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:07.969  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:08.172  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:08.359  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:08.578  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:08.813  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:09.016  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:09.219  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:09.422  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:09.609  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:09.797  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:10.000  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:10.172  blend            | Read blend: "<scratch>\t4b\g4\fixture.blend"
00:11.844  render           | Saved: '<scratch>\t4b\g4\renders\fixture-front.png'
00:12.250  render           | Saved: '<scratch>\t4b\g4\renders\fixture-side.png'

peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
removed gone.glb, which this build did not write
wrote <scratch>\t4b\g4\fixture_layout.json
saved <scratch>\t4b\g4\fixture.blend
PASS finish removes the glbs it did not write and keeps its own and the other files
PASS box claims its 16 cells
PASS lump keeps its own cell
PASS the cells both proxies fill go to box, first in the build order
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
PASS peg is modelled once and placed twice, the copy turned around
PASS the inset face's anchors have offset -0.10 +- 0.01
PASS the face behind the tube has no anchor
PASS the face behind the turned copy's plate has no anchor
PASS box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box
PASS the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
PASS the face whose centre lies in box's keep-clear box has no anchor
PASS no anchors on lump and peg, which are no body types
PASS the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
PASS the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
PASS every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube
PASS every corner of box with three anchored faces has a corner anchor, but the one under the lamp
PASS edge and corner anchors sit on the grid edge or corner, n the normalised sum of their faces, offset their outermost face's
PASS every anchor's n and u are perpendicular unit vectors
PASS the hanger is a hanger anchor on box's surface
PASS each type's report has pieces == cubes
PASS dropped_triangles counts lump's foot inside box, and nothing of box or peg
PASS the layout JSON has every key of the interfaces
PASS the layout has occupancy shapes for every type
PASS box, with no authored shape, has one shape per proxy, each its proxy's hull
PASS lump has its authored shape only, in its module space, not its proxy, and its corners only, not the points given on its edges and side
PASS peg has its two authored shapes, in its module space
PASS every hull has 4 to 64 points
Warning: Library file, loading empty scene
PASS peg's turned copy: its hulls, placed through the copy's facing, lie on its drawn occupancy shapes and hold its drawn parts
PASS a hull's corners leave out the points on its edges
PASS a hull merged into flat sides has the ramp's five sides, no face corner near 0 or 180 degrees
Warning: Library file, loading empty scene
  verify on the fixture:
    PASS box: box.glb has one piece per cube (cubes: 16)
    PASS lump: lump.glb has one piece per cube (cubes: 1)
    PASS peg: peg.glb has one piece per cube (cubes: 1)
    PASS cubes: no cube belongs to two types (cubes placed: 19)
    PASS cubes: the core cells are free (core cells: 8)
    PASS core: placed at (2, 2, 1) facing (0, 0, -1), on the core cells
    PASS box: 0 of the 1838 triangles cut are dropped (0.00%, limit 1%)
    FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
    PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
    PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
    PASS box: 52 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
    PASS lump: no anchors to measure
    PASS peg: no anchors to measure
    PASS anchor seats on own type: box: the seat probes of its 52 anchors first meet its own parts, at its placement
    PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 3)
    PASS occupancy present: box: 2 shapes (proxy_0 8 points, proxy_1 8 points)
    PASS occupancy present: lump: 1 shape (occupancy_0 8 points)
    PASS occupancy present: peg: 2 shapes (occupancy_0 8 points, occupancy_1 8 points)
    PASS occupancy contains: box: the 372 vertices of its 11 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS occupancy contains: lump: the 16 vertices of its 2 parts lie inside its 1 hull within 0.02 m; none lies outside them
    PASS occupancy contains: peg: the 16 vertices of its 2 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS triangles: the base is drawn with 1914 triangles (budget 120000)
PASS verify passes a port placed on the surface
PASS verify passes every other check on the fixture and fails only lump's dropped triangles
Warning: Library file, loading empty scene
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
Warning: Library file, loading empty scene
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
PASS verify passes the core placed on the core cells
Warning: Library file, loading empty scene
    FAIL core: placed at (2, 2, 0) facing (0, 0, -1), it covers [(2, 2, 0), (2, 3, 0), (3, 2, 0), (3, 3, 0)] off the core cells and leaves [(2, 2, 2), (2, 3, 2), (3, 2, 2), (3, 3, 2)] of them
PASS verify fails a core placed off the core cells
Warning: Library file, loading empty scene
    FAIL box: anchors off: corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type
PASS verify fails a corner anchor whose ray first meets the lamp
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
Warning: Library file, loading empty scene
    FAIL keep-clear: face box/face_3_1_1_+x in box/wheel; hanger box/skirt in box/wheel
PASS verify fails a hanger inside a keep_clear_cylinder
Warning: Library file, loading empty scene
    FAIL keep-clear: port box/top in lump/reach
PASS verify fails a port inside another type's keep_clear_box
PASS verify passes occupancy present and occupancy contains for every type of the fixture
Warning: Library file, loading empty scene
    FAIL occupancy contains: lump: 12 of its 16 vertices lie more than 0.02 m outside its 1 hull; the farthest, (0.2, 0.49, 0.3) of lump.lamp, is 0.100 m out
PASS verify fails occupancy contains when a part reaches 0.10 m outside every hull, naming the type and a distance of 0.10 +- 0.01
Warning: Library file, loading empty scene
    FAIL occupancy present: peg: no occupancy shape
    FAIL occupancy contains: peg: no occupancy hull holds its 2 parts
PASS verify fails occupancy present for a type with no shape
Warning: Library file, loading empty scene
    FAIL occupancy contains: box: 20 of its 372 vertices lie more than 0.02 m outside its 1 hull; the farthest, (2.168, 0.05, 0.235) of box.pipe, is 0.168 m out
PASS verify fails occupancy contains when a solid=False tube lies outside the hulls
PASS verify passes anchor seats on own type on the fixture
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_0_0_0_-x rests on no solid surface of a body type
    FAIL anchor seats on own type: box: face face_0_0_0_-x seats on peg (peg.plate)
PASS verify fails an anchor whose probe lands on another type's part, naming the anchor and that type
Warning: Library file, loading empty scene
rendered <scratch>\t4b\g4\renders\fixture-front.png
rendered <scratch>\t4b\g4\renders\fixture-side.png00:12.719  render           | Saved: '<scratch>\t4b\g4\renders\fixture-top.png'
00:13.141  render           | Saved: '<scratch>\t4b\g4\renders\fixture-three_quarter.png'
00:13.594  render           | Saved: '<scratch>\t4b\g4\renders\fixture-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

rendered <scratch>\t4b\g4\renders\fixture-top.png
rendered <scratch>\t4b\g4\renders\fixture-three_quarter.png
rendered <scratch>\t4b\g4\renders\fixture-overlay.png
PASS render_views renders the five views as non-empty 1600x900 PNGs
PASS the overlay draws each placement's occupancy hulls, the turned copy's too, as a green wireframe
base pipeline: PASS
```

### The test fails when the code breaks

Two copies of the final shared code, each broken in one place: the
containment check never counts a vertex outside, and `place_hull` drops the
placement's facing.

```text
> diff art/shared/verify_base.py <scratch>/t4b/final-break-contains/art/shared/verify_base.py
468c468
<         out = int(numpy.count_nonzero(distances > OCCUPANCY_TOLERANCE))
---
>         out = 0  # broken: containment never fails
> diff art/shared/base_pipeline.py <scratch>/t4b/final-break-copy/art/shared/base_pipeline.py
181c181
<     return [place_point(placement, point) for point in points]
---
>     return [Vector(placement["cell"]) * CELL + Vector(point) for point in points]  # broken: no facing
```

Broken containment: the 0.10 m variant and the tube variant fail (50 PASS,
2 FAIL, exit status 1).

```text
> blender -b --factory-startup -P <scratch>/t4b/final-break-contains/art/shared/tests/test_base_pipeline.py -- <scratch>/t4b/final-break-contains/out
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
PASS a failed export raises and removes no glb from the models folder
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:43:10 | INFO: Starting glTF 2.0 export
22:43:10 | INFO: Extracting primitive: box.cell_0_0_0
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_0_0_1
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_0_1_0
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_0_1_1
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_1_0_0
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_1_0_1
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_1_1_0
22:43:10 | INFO: Primitives created: 7
22:43:10 | INFO: Extracting primitive: box.cell_1_1_1
22:43:10 | INFO: Primitives created: 2
22:43:10 | INFO: Extracting primitive: box.cell_2_0_0
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_2_0_1
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_2_1_0
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_2_1_1
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_3_0_0
22:43:10 | INFO: Primitives created: 4
22:43:10 | INFO: Extracting primitive: box.cell_3_0_1
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_3_1_0
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Extracting primitive: box.cell_3_1_1
22:43:10 | INFO: Primitives created: 2
22:43:10 | INFO: Finished glTF 2.0 export in 0.06631278991699219 s

box: 16 pieces for 16 cubes, 1838 triangles, 0 triangles dropped
22:43:10 | INFO: Starting glTF 2.0 export
22:43:10 | INFO: Extracting primitive: lump.cell_0_0_0
22:43:10 | INFO: Primitives created: 3
22:43:10 | INFO: Finished glTF 2.0 export in 0.008773565292358398 s

lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
22:43:10 | INFO: Starting glTF 2.0 export
22:43:10 | INFO: Extracting primitive: peg.cell_0_0_0
22:43:10 | INFO: Primitives created: 2
22:43:10 | INFO: Finished glTF 2.0 export in 0.006789684295654297 s
00:06.750  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:06.797  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:06.938  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:07.094  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:07.234  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:07.375  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:07.516  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:07.672  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:07.813  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:07.969  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:08.109  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:08.266  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:08.406  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:08.547  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:08.703  blend            | Read blend: "<scratch>\t4b\final-break-contains\out\fixture.blend"
00:10.047  render           | Saved: '<scratch>\t4b\final-break-contains\out\renders\fixture-front.png'
00:10.406  render           | Saved: '<scratch>\t4b\final-break-contains\out\renders\fixture-side.png'
00:10.719  render           | Saved: '<scratch>\t4b\final-break-contains\out\renders\fixture-top.png'
00:11.000  render           | Saved: '<scratch>\t4b\final-break-contains\out\renders\fixture-three_quarter.png'

peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
removed gone.glb, which this build did not write
wrote <scratch>\t4b\final-break-contains\out\fixture_layout.json
saved <scratch>\t4b\final-break-contains\out\fixture.blend
PASS finish removes the glbs it did not write and keeps its own and the other files
PASS box claims its 16 cells
PASS lump keeps its own cell
PASS the cells both proxies fill go to box, first in the build order
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
PASS peg is modelled once and placed twice, the copy turned around
PASS the inset face's anchors have offset -0.10 +- 0.01
PASS the face behind the tube has no anchor
PASS the face behind the turned copy's plate has no anchor
PASS box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box
PASS the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
PASS the face whose centre lies in box's keep-clear box has no anchor
PASS no anchors on lump and peg, which are no body types
PASS the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
PASS the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
PASS every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube
PASS every corner of box with three anchored faces has a corner anchor, but the one under the lamp
PASS edge and corner anchors sit on the grid edge or corner, n the normalised sum of their faces, offset their outermost face's
PASS every anchor's n and u are perpendicular unit vectors
PASS the hanger is a hanger anchor on box's surface
PASS each type's report has pieces == cubes
PASS dropped_triangles counts lump's foot inside box, and nothing of box or peg
PASS the layout JSON has every key of the interfaces
PASS the layout has occupancy shapes for every type
PASS box, with no authored shape, has one shape per proxy, each its proxy's hull
PASS lump has its authored shape only, in its module space, not its proxy, and its corners only, not the points given on its edges and side
PASS peg has its two authored shapes, in its module space
PASS every hull has 4 to 64 points
Warning: Library file, loading empty scene
PASS peg's turned copy: its hulls, placed through the copy's facing, lie on its drawn occupancy shapes and hold its drawn parts
PASS a hull's corners leave out the points on its edges
PASS a hull merged into flat sides has the ramp's five sides, no face corner near 0 or 180 degrees
Warning: Library file, loading empty scene
  verify on the fixture:
    PASS box: box.glb has one piece per cube (cubes: 16)
    PASS lump: lump.glb has one piece per cube (cubes: 1)
    PASS peg: peg.glb has one piece per cube (cubes: 1)
    PASS cubes: no cube belongs to two types (cubes placed: 19)
    PASS cubes: the core cells are free (core cells: 8)
    PASS core: placed at (2, 2, 1) facing (0, 0, -1), on the core cells
    PASS box: 0 of the 1838 triangles cut are dropped (0.00%, limit 1%)
    FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
    PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
    PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
    PASS box: 52 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
    PASS lump: no anchors to measure
    PASS peg: no anchors to measure
    PASS anchor seats on own type: box: the seat probes of its 52 anchors first meet its own parts, at its placement
    PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 3)
    PASS occupancy present: box: 2 shapes (proxy_0 8 points, proxy_1 8 points)
    PASS occupancy present: lump: 1 shape (occupancy_0 8 points)
    PASS occupancy present: peg: 2 shapes (occupancy_0 8 points, occupancy_1 8 points)
    PASS occupancy contains: box: the 372 vertices of its 11 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS occupancy contains: lump: the 16 vertices of its 2 parts lie inside its 1 hull within 0.02 m; none lies outside them
    PASS occupancy contains: peg: the 16 vertices of its 2 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS triangles: the base is drawn with 1914 triangles (budget 120000)
PASS verify passes a port placed on the surface
PASS verify passes every other check on the fixture and fails only lump's dropped triangles
Warning: Library file, loading empty scene
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
Warning: Library file, loading empty scene
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
PASS verify passes the core placed on the core cells
Warning: Library file, loading empty scene
    FAIL core: placed at (2, 2, 0) facing (0, 0, -1), it covers [(2, 2, 0), (2, 3, 0), (3, 2, 0), (3, 3, 0)] off the core cells and leaves [(2, 2, 2), (2, 3, 2), (3, 2, 2), (3, 3, 2)] of them
PASS verify fails a core placed off the core cells
Warning: Library file, loading empty scene
    FAIL box: anchors off: corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type
PASS verify fails a corner anchor whose ray first meets the lamp
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
Warning: Library file, loading empty scene
    FAIL keep-clear: face box/face_3_1_1_+x in box/wheel; hanger box/skirt in box/wheel
PASS verify fails a hanger inside a keep_clear_cylinder
Warning: Library file, loading empty scene
    FAIL keep-clear: port box/top in lump/reach
PASS verify fails a port inside another type's keep_clear_box
PASS verify passes occupancy present and occupancy contains for every type of the fixture
Warning: Library file, loading empty scene
FAIL verify fails occupancy contains when a part reaches 0.10 m outside every hull, naming the type and a distance of 0.10 +- 0.01 ([])
Warning: Library file, loading empty scene
    FAIL occupancy present: peg: no occupancy shape
    FAIL occupancy contains: peg: no occupancy hull holds its 2 parts
PASS verify fails occupancy present for a type with no shape
Warning: Library file, loading empty scene
FAIL verify fails occupancy contains when a solid=False tube lies outside the hulls ([])
PASS verify passes anchor seats on own type on the fixture
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_0_0_0_-x rests on no solid surface of a body type
    FAIL anchor seats on own type: box: face face_0_0_0_-x seats on peg (peg.plate)
PASS verify fails an anchor whose probe lands on another type's part, naming the anchor and that type
Warning: Library file, loading empty scene
rendered <scratch>\t4b\final-break-contains\out\renders\fixture-front.png
rendered <scratch>\t4b\final-break-contains\out\renders\fixture-side.png
rendered <scratch>\t4b\final-break-contains\out\renders\fixture-top.png
rendered <scratch>\t4b\final-break-contains\out\renders\fixture-three_quarter.png00:11.328  render           | Saved: '<scratch>\t4b\final-break-contains\out\renders\fixture-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

rendered <scratch>\t4b\final-break-contains\out\renders\fixture-overlay.png
PASS render_views renders the five views as non-empty 1600x900 PNGs
PASS the overlay draws each placement's occupancy hulls, the turned copy's too, as a green wireframe
base pipeline: FAIL
```

Broken copy placement: the turned copy's check fails (51 PASS, 1 FAIL, exit
status 1).

```text
> blender -b --factory-startup -P <scratch>/t4b/final-break-copy/art/shared/tests/test_base_pipeline.py -- <scratch>/t4b/final-break-copy/out
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
PASS a failed export raises and removes no glb from the models folder
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:43:34 | INFO: Starting glTF 2.0 export
22:43:34 | INFO: Extracting primitive: box.cell_0_0_0
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_0_0_1
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_0_1_0
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_0_1_1
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_1_0_0
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_1_0_1
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_1_1_0
22:43:34 | INFO: Primitives created: 7
22:43:34 | INFO: Extracting primitive: box.cell_1_1_1
22:43:34 | INFO: Primitives created: 2
22:43:34 | INFO: Extracting primitive: box.cell_2_0_0
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_2_0_1
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_2_1_0
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_2_1_1
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_3_0_0
22:43:34 | INFO: Primitives created: 4
22:43:34 | INFO: Extracting primitive: box.cell_3_0_1
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_3_1_0
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Extracting primitive: box.cell_3_1_1
22:43:34 | INFO: Primitives created: 2
22:43:34 | INFO: Finished glTF 2.0 export in 0.10769033432006836 s

box: 16 pieces for 16 cubes, 1838 triangles, 0 triangles dropped
22:43:34 | INFO: Starting glTF 2.0 export
22:43:34 | INFO: Extracting primitive: lump.cell_0_0_0
22:43:34 | INFO: Primitives created: 3
22:43:34 | INFO: Finished glTF 2.0 export in 0.011617422103881836 s

lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
22:43:34 | INFO: Starting glTF 2.0 export
22:43:34 | INFO: Extracting primitive: peg.cell_0_0_0
22:43:34 | INFO: Primitives created: 2
22:43:34 | INFO: Finished glTF 2.0 export in 0.007635831832885742 s
00:06.219  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:06.281  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:06.453  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:06.625  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:06.797  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:06.953  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:07.125  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:07.328  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:07.531  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:07.719  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:07.922  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:08.125  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:08.328  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"

peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
removed gone.glb, which this build did not write
wrote <scratch>\t4b\final-break-copy\out\fixture_layout.json
saved <scratch>\t4b\final-break-copy\out\fixture.blend
PASS finish removes the glbs it did not write and keeps its own and the other files
PASS box claims its 16 cells
PASS lump keeps its own cell
PASS the cells both proxies fill go to box, first in the build order
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
PASS peg is modelled once and placed twice, the copy turned around
PASS the inset face's anchors have offset -0.10 +- 0.01
PASS the face behind the tube has no anchor
PASS the face behind the turned copy's plate has no anchor
PASS box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box
PASS the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
PASS the face whose centre lies in box's keep-clear box has no anchor
PASS no anchors on lump and peg, which are no body types
PASS the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
PASS the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
PASS every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube
PASS every corner of box with three anchored faces has a corner anchor, but the one under the lamp
PASS edge and corner anchors sit on the grid edge or corner, n the normalised sum of their faces, offset their outermost face's
PASS every anchor's n and u are perpendicular unit vectors
PASS the hanger is a hanger anchor on box's surface
PASS each type's report has pieces == cubes
PASS dropped_triangles counts lump's foot inside box, and nothing of box or peg
PASS the layout JSON has every key of the interfaces
PASS the layout has occupancy shapes for every type
PASS box, with no authored shape, has one shape per proxy, each its proxy's hull
PASS lump has its authored shape only, in its module space, not its proxy, and its corners only, not the points given on its edges and side
PASS peg has its two authored shapes, in its module space
PASS every hull has 4 to 64 points
Warning: Library file, loading empty scene
FAIL peg's turned copy: its hulls, placed through the copy's facing, lie on its drawn occupancy shapes and hold its drawn parts (placed [[(2.55, 0.05, 0.55), (2.55, 0.05, 0.95), (2.55, 0.45, 0.55), (2.55, 0.45, 0.95), (2.95, 0.05, 0.55), (2.95, 0.05, 0.95), (2.95, 0.45, 0.55), (2.95, 0.45, 0.95)], [(3.3, 0.1, 0.6), (3.3, 0.1, 0.9), (3.3, 0.4, 0.6), (3.3, 0.4, 0.9), (3.38, 0.1, 0.6), (3.38, 0.1, 0.9), (3.38, 0.4, 0.6), (3.38, 0.4, 0.9)]], drawn [[(2.55, 0.05, 0.55), (2.55, 0.05, 0.95), (2.55, 0.45, 0.55), (2.55, 0.45, 0.95), (2.95, 0.05, 0.55), (2.95, 0.05, 0.95), (2.95, 0.45, 0.55), (2.95, 0.45, 0.95)], [(2.12, 0.1, 0.6), (2.12, 0.1, 0.9), (2.12, 0.4, 0.6), (2.12, 0.4, 0.9), (2.2, 0.1, 0.6), (2.2, 0.1, 0.9), (2.2, 0.4, 0.6), (2.2, 0.4, 0.9)]], parts held False)
PASS a hull's corners leave out the points on its edges
PASS a hull merged into flat sides has the ramp's five sides, no face corner near 0 or 180 degrees
Warning: Library file, loading empty scene
  verify on the fixture:
    PASS box: box.glb has one piece per cube (cubes: 16)
    PASS lump: lump.glb has one piece per cube (cubes: 1)
    PASS peg: peg.glb has one piece per cube (cubes: 1)
    PASS cubes: no cube belongs to two types (cubes placed: 19)
    PASS cubes: the core cells are free (core cells: 8)
    PASS core: placed at (2, 2, 1) facing (0, 0, -1), on the core cells
    PASS box: 0 of the 1838 triangles cut are dropped (0.00%, limit 1%)
    FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
    PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
    PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
    PASS box: 52 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
    PASS lump: no anchors to measure
    PASS peg: no anchors to measure
    PASS anchor seats on own type: box: the seat probes of its 52 anchors first meet its own parts, at its placement
    PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 3)
    PASS occupancy present: box: 2 shapes (proxy_0 8 points, proxy_1 8 points)
    PASS occupancy present: lump: 1 shape (occupancy_0 8 points)
    PASS occupancy present: peg: 2 shapes (occupancy_0 8 points, occupancy_1 8 points)
    PASS occupancy contains: box: the 372 vertices of its 11 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS occupancy contains: lump: the 16 vertices of its 2 parts lie inside its 1 hull within 0.02 m; none lies outside them
    PASS occupancy contains: peg: the 16 vertices of its 2 parts lie inside its 2 hulls within 0.02 m; none lies outside them
    PASS triangles: the base is drawn with 1914 triangles (budget 120000)
PASS verify passes a port placed on the surface
PASS verify passes every other check on the fixture and fails only lump's dropped triangles
Warning: Library file, loading empty scene
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
Warning: Library file, loading empty scene
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
PASS verify passes the core placed on the core cells
Warning: Library file, loading empty scene
    FAIL core: placed at (2, 2, 0) facing (0, 0, -1), it covers [(2, 2, 0), (2, 3, 0), (3, 2, 0), (3, 3, 0)] off the core cells and leaves [(2, 2, 2), (2, 3, 2), (3, 2, 2), (3, 3, 2)] of them
PASS verify fails a core placed off the core cells
Warning: Library file, loading empty scene
    FAIL box: anchors off: corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type
PASS verify fails a corner anchor whose ray first meets the lamp
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
Warning: Library file, loading empty scene
    FAIL keep-clear: face box/face_3_1_1_+x in box/wheel; hanger box/skirt in box/wheel
PASS verify fails a hanger inside a keep_clear_cylinder
Warning: Library file, loading empty scene
    FAIL keep-clear: port box/top in lump/reach
PASS verify fails a port inside another type's keep_clear_box
PASS verify passes occupancy present and occupancy contains for every type of the fixture
Warning: Library file, loading empty scene
    FAIL occupancy contains: lump: 12 of its 16 vertices lie more than 0.02 m outside its 1 hull; the farthest, (0.2, 0.49, 0.3) of lump.lamp, is 0.100 m out
PASS verify fails occupancy contains when a part reaches 0.10 m outside every hull, naming the type and a distance of 0.10 +- 0.01
Warning: Library file, loading empty scene
    FAIL occupancy present: peg: no occupancy shape
    FAIL occupancy contains: peg: no occupancy hull holds its 2 parts
PASS verify fails occupancy present for a type with no shape
Warning: Library file, loading empty scene
    FAIL occupancy contains: box: 20 of its 372 vertices lie more than 0.02 m outside its 1 hull; the farthest, (2.168, 0.05, 0.235) of box.pipe, is 0.168 m out00:08.531  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:08.672  blend            | Read blend: "<scratch>\t4b\final-break-copy\out\fixture.blend"
00:10.406  render           | Saved: '<scratch>\t4b\final-break-copy\out\renders\fixture-front.png'
00:10.813  render           | Saved: '<scratch>\t4b\final-break-copy\out\renders\fixture-side.png'
00:11.281  render           | Saved: '<scratch>\t4b\final-break-copy\out\renders\fixture-top.png'
00:11.688  render           | Saved: '<scratch>\t4b\final-break-copy\out\renders\fixture-three_quarter.png'
00:12.141  render           | Saved: '<scratch>\t4b\final-break-copy\out\renders\fixture-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

PASS verify fails occupancy contains when a solid=False tube lies outside the hulls
PASS verify passes anchor seats on own type on the fixture
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_0_0_0_-x rests on no solid surface of a body type
    FAIL anchor seats on own type: box: face face_0_0_0_-x seats on peg (peg.plate)
PASS verify fails an anchor whose probe lands on another type's part, naming the anchor and that type
Warning: Library file, loading empty scene
rendered <scratch>\t4b\final-break-copy\out\renders\fixture-front.png
rendered <scratch>\t4b\final-break-copy\out\renders\fixture-side.png
rendered <scratch>\t4b\final-break-copy\out\renders\fixture-top.png
rendered <scratch>\t4b\final-break-copy\out\renders\fixture-three_quarter.png
rendered <scratch>\t4b\final-break-copy\out\renders\fixture-overlay.png
PASS render_views renders the five views as non-empty 1600x900 PNGs
PASS the overlay draws each placement's occupancy hulls, the turned copy's too, as a green wireframe
base pipeline: FAIL
```

**Order of work, stated plainly.** Steps 1 and 2 came before Step 3 for
every check above but the ramp's. `hull_corners` was written while looking
at the first R03 overlay (see "The overlay's spikes"), before its test. Its
first test used exactly colinear points, which bmesh already drops, so it
passed on the old code too. The ramp, whose middle points lie on the
prism's edges only to within floating-point noise, replaced it; the run
above shows it failing without the filter.

## Step 5: build and verify

### Why each type needed authored shapes

`<scratch>/t4b/occ_probe.py` runs a base's build script with
`BaseBuild.finish` replaced: it claims the cubes as `finish` does, takes each
type's proxies as its only shapes, with no limit on corners, and prints
every part that reaches more than 0.02 m outside all of them, with how far,
and its bounds in design space. It writes nothing. These runs were on the
build scripts as they were at the task's start (`8c0dbff`), before any
shape was authored and before rulings 2 and 3 changed R03's hub and M04's
torso.

```text
> blender -b --factory-startup -P <scratch>/t4b/occ_probe.py -- ../art/r03/build_r03.py
== r03_wheel: origin (-2, 0, -4), 4 cubes, proxy shapes:
   r03_wheel.proxy.0: 96 corners, design bounds (-1.000, 0.000, -2.000)..(-0.500, 1.000, -1.000)
   OUT r03_wheel.tyre: 0.092 m, design bounds (-1.092, 0.038, -1.962)..(-0.608, 0.962, -1.038)
   OUT r03_wheel.tread: 0.092 m, design bounds (-1.092, 0.001, -1.999)..(-0.608, 0.999, -1.001)
   OUT r03_wheel.rim_barrel: 0.050 m, design bounds (-1.050, 0.208, -1.792)..(-0.650, 0.792, -1.208)
   OUT r03_wheel.dish: 0.064 m, design bounds (-1.064, 0.205, -1.795)..(-0.980, 0.795, -1.205)
   OUT r03_wheel.dish_ribs: 0.081 m, design bounds (-1.081, 0.215, -1.758)..(-0.999, 0.785, -1.242)
   OUT r03_wheel.beadlock_ring: 0.090 m, design bounds (-1.090, 0.170, -1.830)..(-1.072, 0.830, -1.170)
   OUT r03_wheel.beadlock_bolts: 0.104 m, design bounds (-1.104, 0.203, -1.813)..(-1.090, 0.797, -1.187)
   OUT r03_wheel.hub: 0.040 m, design bounds (-1.040, 0.415, -1.585)..(-0.990, 0.585, -1.415)
   OUT r03_wheel.lug_nuts: 0.055 m, design bounds (-1.055, 0.443, -1.566)..(-1.039, 0.567, -1.434)
   OUT r03_wheel.cap: 0.065 m, design bounds (-1.065, 0.460, -1.540)..(-1.035, 0.540, -1.460)
   OUT r03_wheel.cap_nut: 0.074 m, design bounds (-1.074, 0.483, -1.520)..(-1.062, 0.517, -1.480)
   OUT r03_wheel.valve: 0.067 m, design bounds (-1.067, 0.448, -1.258)..(-1.042, 0.464, -1.240)
   in  r03_wheel.brake_disc: 0.000 m, design bounds (-0.759, 0.300, -1.700)..(-0.741, 0.700, -1.300)
   in  r03_wheel.carrier: 0.000 m, design bounds (-0.600, 0.250, -1.750)..(-0.502, 0.750, -1.250)
   in  r03_wheel.spindle: 0.000 m, design bounds (-0.780, 0.455, -1.545)..(-0.506, 0.545, -1.455)
   worst 0.104 m; all parts' design bounds (-1.104, 0.001, -1.999)..(-0.502, 0.999, -1.001)
== r03_cage: origin (-2, 2, -2), 20 cubes, proxy shapes:
   r03_cage.proxy.0: 8 corners, design bounds (-1.000, 1.000, -1.000)..(1.000, 2.000, 0.500)
   in  r03_cage.hoops_and_rails: 0.000 m, design bounds (-0.914, 1.023, -0.805)..(0.914, 1.814, 0.453)
   in  r03_cage.braces: 0.000 m, design bounds (-0.883, 1.062, -0.775)..(0.883, 1.578, 0.440)
   in  r03_cage.collars: 0.000 m, design bounds (-0.895, 1.064, -0.756)..(0.895, 1.826, 0.459)
   in  r03_cage.feet: 0.000 m, design bounds (-0.945, 1.000, -0.840)..(0.945, 1.048, 0.465)
   in  r03_cage.roof_plate: 0.000 m, design bounds (-0.699, 1.814, -0.380)..(0.699, 1.838, 0.420)
   in  r03_cage.roof_ribs: 0.000 m, design bounds (-0.620, 1.838, -0.350)..(0.620, 1.852, 0.360)
   in  r03_cage.roof_bolts: 0.000 m, design bounds (-0.612, 1.837, -0.369)..(0.612, 1.851, 0.399)
   OUT r03_cage.mount_riser: 0.098 m, design bounds (-0.210, 1.838, -0.190)..(0.210, 2.098, 0.230)
   OUT r03_cage.mount_plate: 0.118 m, design bounds (-0.240, 2.098, -0.220)..(0.240, 2.118, 0.260)
   in  r03_cage.mount_gussets: 0.018 m, design bounds (-0.330, 1.838, -0.310)..(0.330, 2.018, 0.350)
   OUT r03_cage.mount_bolts: 0.131 m, design bounds (-0.222, 2.117, -0.204)..(0.222, 2.131, 0.244)
   in  r03_cage.light_bar: 0.000 m, design bounds (-0.440, 1.760, -0.600)..(0.440, 1.850, -0.379)
   in  r03_cage.light_bar_lamps: 0.000 m, design bounds (-0.348, 1.771, -0.613)..(0.348, 1.839, -0.599)
   in  r03_cage.deck_tabs: 0.000 m, design bounds (-0.340, 1.770, 0.440)..(0.340, 1.800, 0.497)
   OUT r03_cage.port_top_plate: 0.134 m, design bounds (-0.170, 2.118, -0.150)..(0.170, 2.134, 0.190)
   OUT r03_cage.port_top_ring: 0.144 m, design bounds (-0.110, 2.132, -0.090)..(0.110, 2.144, 0.130)
   OUT r03_cage.port_top_hub: 0.148 m, design bounds (-0.085, 2.136, -0.065)..(0.085, 2.148, 0.105)
   OUT r03_cage.port_top_cross: 0.154 m, design bounds (-0.060, 2.146, -0.040)..(0.060, 2.154, 0.080)
   OUT r03_cage.port_top_bolts: 0.147 m, design bounds (-0.146, 2.133, -0.128)..(0.146, 2.147, 0.168)
   worst 0.154 m; all parts' design bounds (-0.945, 1.000, -0.840)..(0.945, 2.154, 0.497)
== r03_engine: origin (-2, 1, 1), 20 cubes, proxy shapes:
   r03_engine.proxy.0: 8 corners, design bounds (-0.500, 0.500, 0.500)..(0.500, 1.500, 2.000)
   r03_engine.proxy.1: 8 corners, design bounds (-0.500, 1.500, 0.500)..(0.500, 2.000, 1.500)
   r03_engine.proxy.2: 8 corners, design bounds (-1.000, 1.000, 0.500)..(-0.500, 1.500, 1.500)
   r03_engine.proxy.3: 8 corners, design bounds (0.500, 1.000, 0.500)..(1.000, 1.500, 1.500)
   OUT r03_engine.firewall: 0.100 m, design bounds (-0.480, 0.400, 0.515)..(0.480, 1.470, 0.530)
   OUT r03_engine.firewall_stiffeners: 0.056 m, design bounds (-0.460, 0.444, 0.502)..(0.460, 1.376, 0.515)
   OUT r03_engine.firewall_bolts: 0.054 m, design bounds (-0.452, 0.446, 0.527)..(0.452, 1.314, 0.541)
   OUT r03_engine.lower_rails: 0.160 m, design bounds (-0.440, 0.340, 0.530)..(0.440, 0.410, 1.940)
   OUT r03_engine.rear_frame: 0.100 m, design bounds (-0.470, 0.400, 0.551)..(0.470, 1.771, 1.927)
   OUT r03_engine.transaxle: 0.099 m, design bounds (-0.200, 0.401, 0.570)..(0.200, 0.799, 1.240)
   OUT r03_engine.transaxle_mounts: 0.090 m, design bounds (-0.370, 0.410, 0.900)..(0.370, 0.470, 0.980)
   OUT r03_engine.drive_shafts: 0.021 m, design bounds (-0.498, 0.479, 0.978)..(0.498, 0.571, 1.022)
   OUT r03_engine.shaft_boots: 0.032 m, design bounds (-0.495, 0.468, 0.955)..(0.495, 0.593, 1.045)
   OUT r03_engine.crankcase: 0.080 m, design bounds (-0.150, 0.420, 1.220)..(0.150, 0.820, 1.780)
   in  r03_engine.cylinders: 0.000 m, design bounds (-0.380, 0.602, 1.280)..(0.380, 0.758, 1.720)
   in  r03_engine.cylinder_fins: 0.000 m, design bounds (-0.356, 0.578, 1.255)..(0.356, 0.782, 1.745)
   in  r03_engine.pushrod_tubes: 0.000 m, design bounds (-0.380, 0.570, 1.448)..(0.380, 0.590, 1.752)
   in  r03_engine.cylinder_heads: 0.000 m, design bounds (-0.460, 0.560, 1.240)..(0.460, 0.820, 1.760)
   in  r03_engine.valve_covers: 0.000 m, design bounds (-0.490, 0.580, 1.270)..(0.490, 0.800, 1.730)
   in  r03_engine.valve_cover_clips: 0.000 m, design bounds (-0.497, 0.620, 1.490)..(0.497, 0.780, 1.510)
   in  r03_engine.cylinder_tins: 0.000 m, design bounds (-0.400, 0.790, 1.240)..(0.400, 0.830, 1.760)
   in  r03_engine.fan_shroud: 0.000 m, design bounds (-0.320, 0.820, 1.200)..(0.320, 1.120, 1.800)
   in  r03_engine.alternator_stand: 0.000 m, design bounds (-0.070, 1.100, 1.600)..(0.070, 1.150, 1.760)
   in  r03_engine.alternator_and_pulleys: 0.000 m, design bounds (-0.085, 0.535, 1.620)..(0.085, 1.295, 1.828)
   in  r03_engine.fan_belt: 0.000 m, design bounds (-0.095, 0.619, 1.794)..(0.095, 1.221, 1.821)
   in  r03_engine.intake_pipes: 0.000 m, design bounds (-0.456, 0.820, 1.474)..(0.456, 1.082, 1.526)
   in  r03_engine.carburettors: 0.000 m, design bounds (-0.330, 1.050, 1.440)..(0.330, 1.170, 1.560)
   in  r03_engine.air_filters: 0.000 m, design bounds (-0.378, 1.170, 1.390)..(0.378, 1.290, 1.610)
   in  r03_engine.air_filter_lids: 0.000 m, design bounds (-0.383, 1.290, 1.385)..(0.383, 1.310, 1.615)
   OUT r03_engine.exhaust_pipes: 0.059 m, design bounds (-0.474, 0.441, 1.339)..(0.474, 0.767, 1.963)
   in  r03_engine.muffler: 0.000 m, design bounds (-0.310, 0.530, 1.830)..(0.310, 0.670, 1.970)
   in  r03_engine.tailpipe_tips: 0.000 m, design bounds (-0.436, 0.739, 1.901)..(0.436, 0.811, 1.971)
   OUT r03_engine.rear_links: 0.108 m, design bounds (-0.495, 0.392, 0.612)..(0.495, 0.768, 1.028)
   OUT r03_engine.rear_suspension_tabs: 0.110 m, design bounds (-0.450, 0.390, 0.580)..(0.450, 1.400, 0.720)
   OUT r03_engine.rear_dampers: 0.066 m, design bounds (-0.473, 0.434, 0.754)..(0.473, 0.952, 0.907)
   in  r03_engine.rear_damper_shafts: 0.000 m, design bounds (-0.425, 0.851, 0.686)..(0.425, 1.363, 0.813)
   in  r03_engine.rear_springs: 0.000 m, design bounds (-0.484, 0.518, 0.688)..(0.490, 1.282, 0.892)
   OUT r03_engine.rear_fenders: 0.345 m, design bounds (-1.120, 0.831, 0.520)..(1.120, 1.300, 1.780)
   OUT r03_engine.rear_fender_lips: 0.388 m, design bounds (-1.140, 0.770, 0.520)..(1.140, 1.300, 1.780)
   OUT r03_engine.rear_fender_walls: 0.092 m, design bounds (-0.592, 1.003, 0.520)..(0.592, 1.290, 1.700)
   in  r03_engine.rear_fender_stays: 0.014 m, design bounds (-0.631, 1.088, 1.486)..(0.631, 1.168, 1.669)
   OUT r03_engine.rear_fender_bolts: 0.082 m, design bounds (-1.082, 1.022, 0.606)..(1.082, 1.311, 1.414)
   in  r03_engine.deck: 0.000 m, design bounds (-0.480, 1.770, 0.520)..(0.480, 1.800, 1.480)
   in  r03_engine.deck_ribs: 0.000 m, design bounds (-0.420, 1.750, 0.775)..(0.420, 1.770, 1.225)
   in  r03_engine.deck_brackets: 0.000 m, design bounds (-0.340, 1.770, 0.503)..(0.340, 1.805, 0.570)
   in  r03_engine.deck_bolts: 0.000 m, design bounds (-0.467, 1.799, 0.606)..(0.467, 1.813, 1.394)
   in  r03_engine.deck_rail: 0.000 m, design bounds (-0.481, 1.800, 0.546)..(0.481, 1.861, 1.471)
   in  r03_engine.rear_plate: 0.000 m, design bounds (-0.200, 0.720, 1.920)..(0.200, 1.120, 1.960)
   in  r03_engine.rear_plate_brackets: 0.000 m, design bounds (-0.437, 0.880, 1.716)..(0.437, 0.940, 1.959)
   in  r03_engine.rear_plate_bolts: 0.000 m, design bounds (-0.187, 0.731, 1.958)..(0.187, 1.109, 1.972)
   in  r03_engine.tail_light_housings: 0.000 m, design bounds (-0.470, 1.020, 1.680)..(0.470, 1.120, 1.740)
   in  r03_engine.tail_lights: 0.000 m, design bounds (-0.455, 1.035, 1.739)..(0.455, 1.105, 1.751)
   in  r03_engine.port_rear_plate: 0.000 m, design bounds (-0.170, 0.740, 1.960)..(0.170, 1.080, 1.976)
   in  r03_engine.port_rear_ring: 0.000 m, design bounds (-0.110, 0.800, 1.974)..(0.110, 1.020, 1.986)
   in  r03_engine.port_rear_hub: 0.000 m, design bounds (-0.085, 0.825, 1.978)..(0.085, 0.995, 1.990)
   in  r03_engine.port_rear_cross: 0.000 m, design bounds (-0.060, 0.850, 1.988)..(0.060, 0.970, 1.996)
   in  r03_engine.port_rear_bolts: 0.000 m, design bounds (-0.146, 0.762, 1.975)..(0.146, 1.058, 1.989)
   worst 0.388 m; all parts' design bounds (-1.140, 0.340, 0.502)..(1.140, 1.861, 1.996)
== r03_chassis: origin (-2, 0, -5), 28 cubes, proxy shapes:
   r03_chassis.proxy.0: 8 corners, design bounds (-0.500, 0.250, -2.300)..(0.500, 1.000, -1.000)
   r03_chassis.proxy.1: 8 corners, design bounds (-0.500, 0.500, -1.000)..(0.500, 1.000, -0.500)
   r03_chassis.proxy.2: 8 corners, design bounds (-0.500, 0.200, -1.000)..(0.500, 0.500, 0.500)
   r03_chassis.proxy.3: 8 corners, design bounds (-1.000, 0.500, -1.000)..(-0.500, 1.000, 0.500)
   r03_chassis.proxy.4: 8 corners, design bounds (-1.000, 1.000, -2.000)..(-0.500, 1.500, -1.000)
   r03_chassis.proxy.5: 8 corners, design bounds (0.500, 0.500, -1.000)..(1.000, 1.000, 0.500)
   r03_chassis.proxy.6: 8 corners, design bounds (0.500, 1.000, -2.000)..(1.000, 1.500, -1.000)
   in  r03_chassis.nose_tub: 0.000 m, design bounds (-0.299, 0.331, -2.100)..(0.299, 0.963, -1.000)
   in  r03_chassis.hood: 0.000 m, design bounds (-0.271, 0.833, -2.070)..(0.271, 0.989, -1.020)
   in  r03_chassis.hood_stripes: 0.000 m, design bounds (-0.135, 0.862, -2.040)..(0.135, 0.990, -1.050)
   in  r03_chassis.hood_louvres: 0.000 m, design bounds (-0.060, 0.936, -1.436)..(0.060, 0.991, -1.124)
   in  r03_chassis.hood_pins: 0.000 m, design bounds (-0.186, 0.862, -2.050)..(0.186, 0.892, -1.950)
   in  r03_chassis.nose_skid: 0.000 m, design bounds (-0.220, 0.315, -2.150)..(0.220, 0.390, -1.020)
   in  r03_chassis.bumper_tubes: 0.000 m, design bounds (-0.446, 0.424, -2.190)..(0.446, 0.826, -1.986)
   in  r03_chassis.push_plate: 0.000 m, design bounds (-0.220, 0.420, -2.190)..(0.220, 0.820, -2.140)
   in  r03_chassis.push_plate_brackets: 0.000 m, design bounds (-0.140, 0.500, -2.142)..(0.140, 0.760, -2.090)
   in  r03_chassis.push_plate_bolts: 0.000 m, design bounds (-0.207, 0.431, -2.202)..(0.207, 0.809, -2.188)
   in  r03_chassis.headlight_housings: 0.000 m, design bounds (-0.488, 0.800, -2.187)..(0.488, 0.943, -2.117)
   in  r03_chassis.headlights: 0.000 m, design bounds (-0.476, 0.819, -2.196)..(0.476, 0.931, -2.184)
   in  r03_chassis.front_arms: 0.000 m, design bounds (-0.495, 0.361, -1.714)..(0.495, 0.715, -1.286)
   OUT r03_chassis.front_suspension_brackets: 0.130 m, design bounds (-0.360, 0.340, -1.735)..(0.360, 1.130, -1.265)
   in  r03_chassis.tie_rods: 0.000 m, design bounds (-0.495, 0.471, -1.730)..(0.495, 0.529, -1.570)
   in  r03_chassis.front_dampers: 0.000 m, design bounds (-0.388, 0.417, -1.528)..(0.388, 0.795, -1.472)
   OUT r03_chassis.front_damper_shafts: 0.101 m, design bounds (-0.360, 0.725, -1.514)..(0.360, 1.101, -1.486)
   OUT r03_chassis.front_springs: 0.045 m, design bounds (-0.406, 0.474, -1.551)..(0.408, 1.045, -1.449)
   OUT r03_chassis.front_fenders: 0.120 m, design bounds (-1.120, 0.814, -1.980)..(1.120, 1.300, -1.020)
   OUT r03_chassis.front_fender_lips: 0.140 m, design bounds (-1.140, 1.008, -1.980)..(1.140, 1.300, -1.020)
   OUT r03_chassis.front_fender_bolts: 0.082 m, design bounds (-1.082, 1.265, -1.714)..(1.082, 1.311, -1.286)
   OUT r03_chassis.side_pods: 0.080 m, design bounds (-0.985, 0.420, -0.840)..(0.985, 0.993, 0.440)
   in  r03_chassis.pod_armour: 0.000 m, design bounds (-0.997, 0.530, -0.760)..(0.997, 0.925, 0.380)
   in  r03_chassis.pod_stripes: 0.002 m, design bounds (-1.002, 0.895, -0.760)..(1.002, 0.915, 0.380)
   in  r03_chassis.pod_numbers: 0.002 m, design bounds (-1.002, 0.600, 0.050)..(1.002, 0.840, 0.360)
   in  r03_chassis.pod_bolts: 0.007 m, design bounds (-1.007, 0.548, -0.744)..(1.007, 0.887, 0.364)
   in  r03_chassis.pod_treads: 0.000 m, design bounds (-0.920, 0.989, -0.740)..(0.920, 0.998, 0.340)
   OUT r03_chassis.nerf_bars: 0.067 m, design bounds (-1.061, 0.458, -0.714)..(1.061, 0.502, 0.294)
   in  r03_chassis.cowl: 0.000 m, design bounds (-0.500, 0.420, -1.000)..(0.500, 0.985, -0.550)
   in  r03_chassis.cowl_pad: 0.000 m, design bounds (-0.440, 0.975, -0.840)..(0.440, 0.993, -0.640)
   in  r03_chassis.floor: 0.000 m, design bounds (-0.500, 0.330, -1.000)..(0.500, 0.495, 0.490)
   in  r03_chassis.belly_skid: 0.000 m, design bounds (-0.420, 0.310, -0.950)..(0.420, 0.330, 0.420)
   in  r03_chassis.port_front_plate: 0.000 m, design bounds (-0.170, 0.450, -2.206)..(0.170, 0.790, -2.190)
   in  r03_chassis.port_front_ring: 0.000 m, design bounds (-0.110, 0.510, -2.216)..(0.110, 0.730, -2.204)
   in  r03_chassis.port_front_hub: 0.000 m, design bounds (-0.085, 0.535, -2.220)..(0.085, 0.705, -2.208)
   in  r03_chassis.port_front_cross: 0.000 m, design bounds (-0.060, 0.560, -2.226)..(0.060, 0.680, -2.218)
   in  r03_chassis.port_front_bolts: 0.000 m, design bounds (-0.146, 0.472, -2.219)..(0.146, 0.768, -2.205)
   in  r03_chassis.port_left_plate: 0.013 m, design bounds (-1.013, 0.550, -0.370)..(-0.997, 0.890, -0.030)
   OUT r03_chassis.port_left_ring: 0.023 m, design bounds (-1.023, 0.610, -0.310)..(-1.011, 0.830, -0.090)
   OUT r03_chassis.port_left_hub: 0.027 m, design bounds (-1.027, 0.635, -0.285)..(-1.015, 0.805, -0.115)
   OUT r03_chassis.port_left_cross: 0.033 m, design bounds (-1.033, 0.660, -0.260)..(-1.025, 0.780, -0.140)
   OUT r03_chassis.port_left_bolts: 0.026 m, design bounds (-1.026, 0.574, -0.348)..(-1.012, 0.866, -0.052)
   in  r03_chassis.port_right_plate: 0.013 m, design bounds (0.997, 0.550, -0.370)..(1.013, 0.890, -0.030)
   OUT r03_chassis.port_right_ring: 0.023 m, design bounds (1.011, 0.610, -0.310)..(1.023, 0.830, -0.090)
   OUT r03_chassis.port_right_hub: 0.027 m, design bounds (1.015, 0.635, -0.285)..(1.027, 0.805, -0.115)
   OUT r03_chassis.port_right_cross: 0.033 m, design bounds (1.025, 0.660, -0.260)..(1.033, 0.780, -0.140)
   OUT r03_chassis.port_right_bolts: 0.026 m, design bounds (1.012, 0.574, -0.348)..(1.026, 0.866, -0.052)
   worst 0.140 m; all parts' design bounds (-1.140, 0.310, -2.226)..(1.140, 1.311, 0.490)
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

```text
> blender -b --factory-startup -P <scratch>/t4b/occ_probe.py -- ../art/r07/build_r07.py
== r07_wheel: origin (-2, 0, -6), 5 cubes, proxy shapes:
   r07_wheel.proxy.0: 96 corners, design bounds (-1.000, 0.050, -2.950)..(-0.500, 1.450, -1.550)
   OUT r07_wheel.tyre: 0.160 m, design bounds (-1.160, 0.095, -2.905)..(-0.720, 1.405, -1.595)
   OUT r07_wheel.tread: 0.170 m, design bounds (-1.170, 0.050, -2.950)..(-0.710, 1.450, -1.550)
   OUT r07_wheel.rim_barrel: 0.130 m, design bounds (-1.130, 0.305, -2.695)..(-0.750, 1.195, -1.805)
   OUT r07_wheel.dish: 0.135 m, design bounds (-1.135, 0.302, -2.698)..(-1.040, 1.198, -1.802)
   OUT r07_wheel.dish_ribs: 0.150 m, design bounds (-1.150, 0.336, -2.622)..(-1.059, 1.164, -1.878)
   OUT r07_wheel.bead_ring: 0.166 m, design bounds (-1.166, 0.275, -2.725)..(-1.136, 1.225, -1.775)
   OUT r07_wheel.bead_ring_bolts: 0.177 m, design bounds (-1.177, 0.301, -2.701)..(-1.165, 1.199, -1.799)
   OUT r07_wheel.hub: 0.090 m, design bounds (-1.090, 0.575, -2.425)..(-1.040, 0.925, -2.075)
   OUT r07_wheel.hub_barrel: 0.040 m, design bounds (-1.040, 0.640, -2.360)..(-0.890, 0.860, -2.140)
   OUT r07_wheel.lug_nuts: 0.105 m, design bounds (-1.105, 0.641, -2.361)..(-1.089, 0.859, -2.139)
   OUT r07_wheel.cap: 0.115 m, design bounds (-1.115, 0.690, -2.310)..(-1.085, 0.810, -2.190)
   OUT r07_wheel.cap_nut: 0.127 m, design bounds (-1.127, 0.728, -2.275)..(-1.113, 0.772, -2.225)
   OUT r07_wheel.valve: 0.155 m, design bounds (-1.155, 0.674, -1.876)..(-1.125, 0.691, -1.856)
   in  r07_wheel.brake_drum: 0.000 m, design bounds (-0.890, 0.490, -2.510)..(-0.640, 1.010, -1.990)
   in  r07_wheel.carrier: 0.000 m, design bounds (-0.600, 0.500, -2.500)..(-0.502, 1.000, -2.000)
   in  r07_wheel.spindle: 0.000 m, design bounds (-0.890, 0.690, -2.310)..(-0.506, 0.810, -2.190)
   worst 0.177 m; all parts' design bounds (-1.177, 0.050, -2.950)..(-0.502, 1.450, -1.550)
== r07_cab: origin (-2, 3, -7), 60 cubes, proxy shapes:
   r07_cab.proxy.0: 8 corners, design bounds (-1.000, 1.500, -3.500)..(1.000, 3.000, -1.000)
   OUT r07_cab.body: 0.120 m, design bounds (-1.120, 1.505, -3.250)..(1.120, 2.980, -1.250)
   in  r07_cab.mounts: 0.000 m, design bounds (-0.300, 1.503, -3.050)..(0.300, 1.660, -1.550)
   OUT r07_cab.roof_cap: 0.145 m, design bounds (-1.140, 2.975, -3.100)..(1.140, 3.050, -1.280)
   OUT r07_cab.roof_bolts: 0.112 m, design bounds (-1.092, 3.049, -2.964)..(1.092, 3.063, -1.406)
   OUT r07_cab.roof_lamps: 0.035 m, design bounds (-0.400, 2.995, -3.112)..(0.400, 3.035, -3.100)
   in  r07_cab.windscreen: 0.000 m, design bounds (-0.980, 2.195, -3.250)..(0.980, 2.858, -3.062)
   in  r07_cab.windscreen_pillar: 0.000 m, design bounds (-0.030, 2.180, -3.261)..(0.030, 2.875, -3.058)
   in  r07_cab.wipers: 0.000 m, design bounds (-0.853, 2.241, -3.253)..(0.723, 2.497, -3.172)
   OUT r07_cab.side_windows: 0.128 m, design bounds (-1.128, 2.220, -2.950)..(1.128, 2.800, -2.080)
   OUT r07_cab.window_frames: 0.130 m, design bounds (-1.130, 2.180, -2.990)..(1.130, 2.840, -2.040)
   OUT r07_cab.door_lines: 0.124 m, design bounds (-1.124, 1.700, -3.026)..(1.124, 2.900, -2.014)
   OUT r07_cab.door_panels: 0.125 m, design bounds (-1.125, 1.720, -2.960)..(1.125, 2.140, -2.060)
   OUT r07_cab.door_numbers: 0.130 m, design bounds (-1.130, 1.800, -2.780)..(1.130, 2.060, -2.470)
   OUT r07_cab.door_handles: 0.150 m, design bounds (-1.150, 2.070, -2.240)..(1.150, 2.110, -2.120)
   in  r07_cab.hazard_panel: 0.000 m, design bounds (-0.980, 1.720, -3.262)..(0.980, 2.080, -3.250)
   in  r07_cab.hazard_stripes: 0.000 m, design bounds (-0.980, 1.720, -3.266)..(0.910, 2.080, -3.262)
   OUT r07_cab.indicators: 0.090 m, design bounds (-1.090, 1.800, -3.265)..(1.090, 1.950, -3.250)
   OUT r07_cab.fender_flares: 0.240 m, design bounds (-1.240, 1.523, -3.100)..(1.240, 1.780, -1.400)
   OUT r07_cab.fender_flare_bolts: 0.251 m, design bounds (-1.251, 1.738, -2.764)..(1.251, 1.762, -1.736)
   OUT r07_cab.mirror_arms: 0.313 m, design bounds (-1.313, 2.495, -3.063)..(1.313, 2.614, -2.986)
   OUT r07_cab.mirror_heads: 0.330 m, design bounds (-1.330, 2.250, -3.100)..(1.330, 2.700, -3.040)
   OUT r07_cab.grab_handles: 0.174 m, design bounds (-1.174, 1.839, -1.994)..(1.174, 2.561, -1.966)
   OUT r07_cab.exhaust_stack: 0.310 m, design bounds (0.995, 1.700, -1.205)..(1.105, 3.303, -1.040)
   OUT r07_cab.heat_shield: 0.122 m, design bounds (0.978, 2.350, -1.222)..(1.122, 2.950, -1.078)
   OUT r07_cab.stack_brackets: 0.080 m, design bounds (-1.080, 1.970, -1.255)..(1.080, 2.830, -1.180)
   OUT r07_cab.air_intake: 0.211 m, design bounds (-1.100, 1.700, -1.200)..(-1.000, 3.190, -1.100)
   OUT r07_cab.air_intake_cap: 0.296 m, design bounds (-1.150, 3.185, -1.250)..(-0.950, 3.255, -1.050)
   OUT r07_cab.port_roof_plate: 0.066 m, design bounds (-0.170, 3.050, -2.920)..(0.170, 3.066, -2.580)
   OUT r07_cab.port_roof_ring: 0.076 m, design bounds (-0.110, 3.064, -2.860)..(0.110, 3.076, -2.640)
   OUT r07_cab.port_roof_hub: 0.080 m, design bounds (-0.085, 3.068, -2.835)..(0.085, 3.080, -2.665)
   OUT r07_cab.port_roof_cross: 0.086 m, design bounds (-0.060, 3.078, -2.810)..(0.060, 3.086, -2.690)
   OUT r07_cab.port_roof_bolts: 0.079 m, design bounds (-0.146, 3.065, -2.898)..(0.146, 3.079, -2.602)
   worst 0.330 m; all parts' design bounds (-1.330, 1.503, -3.266)..(1.330, 3.303, -1.040)
== r07_bed: origin (-3, 3, -2), 54 cubes, proxy shapes:
   r07_bed.proxy.0: 8 corners, design bounds (-1.500, 1.500, -1.000)..(1.500, 2.000, 3.500)
   in  r07_bed.sub_frame: 0.000 m, design bounds (-0.300, 1.503, -0.980)..(0.300, 1.720, 3.180)
   in  r07_bed.cross_members: 0.000 m, design bounds (-1.200, 1.720, -0.890)..(1.200, 1.900, 3.190)
   in  r07_bed.deck: 0.000 m, design bounds (-1.200, 1.900, -0.980)..(1.200, 1.950, 3.200)
   in  r07_bed.deck_strips: 0.000 m, design bounds (-0.390, 1.950, -0.900)..(0.390, 1.957, 3.150)
   in  r07_bed.side_rails: 0.000 m, design bounds (-1.250, 1.560, -0.980)..(1.250, 1.970, 3.250)
   in  r07_bed.rail_panels: 0.000 m, design bounds (-1.254, 1.600, -0.940)..(1.254, 1.930, 3.254)
   in  r07_bed.rail_stripes: 0.000 m, design bounds (-1.258, 1.600, -0.940)..(1.258, 1.930, 3.258)
   in  r07_bed.stake_pockets: 0.000 m, design bounds (-1.289, 1.620, -0.045)..(1.289, 1.900, 3.045)
   OUT r07_bed.headboard: 0.620 m, design bounds (-1.200, 1.950, -0.980)..(1.200, 2.620, -0.920)
   OUT r07_bed.headboard_ribs: 0.380 m, design bounds (-1.120, 2.100, -0.952)..(1.120, 2.380, -0.940)
   in  r07_bed.clearance_lamps: 0.000 m, design bounds (-1.170, 1.800, 3.258)..(1.170, 1.900, 3.270)
   in  r07_bed.port_deck_left_1_plate: 0.000 m, design bounds (-0.920, 1.950, -0.420)..(-0.580, 1.966, -0.080)
   in  r07_bed.port_deck_left_1_ring: 0.000 m, design bounds (-0.860, 1.964, -0.360)..(-0.640, 1.976, -0.140)
   in  r07_bed.port_deck_left_1_hub: 0.000 m, design bounds (-0.835, 1.968, -0.335)..(-0.665, 1.980, -0.165)
   in  r07_bed.port_deck_left_1_cross: 0.000 m, design bounds (-0.810, 1.978, -0.310)..(-0.690, 1.986, -0.190)
   in  r07_bed.port_deck_left_1_bolts: 0.000 m, design bounds (-0.896, 1.965, -0.398)..(-0.604, 1.979, -0.102)
   in  r07_bed.port_deck_left_2_plate: 0.000 m, design bounds (-0.920, 1.950, 0.580)..(-0.580, 1.966, 0.920)
   in  r07_bed.port_deck_left_2_ring: 0.000 m, design bounds (-0.860, 1.964, 0.640)..(-0.640, 1.976, 0.860)
   in  r07_bed.port_deck_left_2_hub: 0.000 m, design bounds (-0.835, 1.968, 0.665)..(-0.665, 1.980, 0.835)
   in  r07_bed.port_deck_left_2_cross: 0.000 m, design bounds (-0.810, 1.978, 0.690)..(-0.690, 1.986, 0.810)
   in  r07_bed.port_deck_left_2_bolts: 0.000 m, design bounds (-0.896, 1.965, 0.602)..(-0.604, 1.979, 0.898)
   in  r07_bed.port_deck_left_3_plate: 0.000 m, design bounds (-0.920, 1.950, 1.580)..(-0.580, 1.966, 1.920)
   in  r07_bed.port_deck_left_3_ring: 0.000 m, design bounds (-0.860, 1.964, 1.640)..(-0.640, 1.976, 1.860)
   in  r07_bed.port_deck_left_3_hub: 0.000 m, design bounds (-0.835, 1.968, 1.665)..(-0.665, 1.980, 1.835)
   in  r07_bed.port_deck_left_3_cross: 0.000 m, design bounds (-0.810, 1.978, 1.690)..(-0.690, 1.986, 1.810)
   in  r07_bed.port_deck_left_3_bolts: 0.000 m, design bounds (-0.896, 1.965, 1.602)..(-0.604, 1.979, 1.898)
   in  r07_bed.port_deck_left_4_plate: 0.000 m, design bounds (-0.920, 1.950, 2.580)..(-0.580, 1.966, 2.920)
   in  r07_bed.port_deck_left_4_ring: 0.000 m, design bounds (-0.860, 1.964, 2.640)..(-0.640, 1.976, 2.860)
   in  r07_bed.port_deck_left_4_hub: 0.000 m, design bounds (-0.835, 1.968, 2.665)..(-0.665, 1.980, 2.835)
   in  r07_bed.port_deck_left_4_cross: 0.000 m, design bounds (-0.810, 1.978, 2.690)..(-0.690, 1.986, 2.810)
   in  r07_bed.port_deck_left_4_bolts: 0.000 m, design bounds (-0.896, 1.965, 2.602)..(-0.604, 1.979, 2.898)
   in  r07_bed.port_deck_centre_1_plate: 0.000 m, design bounds (-0.170, 1.950, -0.420)..(0.170, 1.966, -0.080)
   in  r07_bed.port_deck_centre_1_ring: 0.000 m, design bounds (-0.110, 1.964, -0.360)..(0.110, 1.976, -0.140)
   in  r07_bed.port_deck_centre_1_hub: 0.000 m, design bounds (-0.085, 1.968, -0.335)..(0.085, 1.980, -0.165)
   in  r07_bed.port_deck_centre_1_cross: 0.000 m, design bounds (-0.060, 1.978, -0.310)..(0.060, 1.986, -0.190)
   in  r07_bed.port_deck_centre_1_bolts: 0.000 m, design bounds (-0.146, 1.965, -0.398)..(0.146, 1.979, -0.102)
   in  r07_bed.port_deck_centre_2_plate: 0.000 m, design bounds (-0.170, 1.950, 0.580)..(0.170, 1.966, 0.920)
   in  r07_bed.port_deck_centre_2_ring: 0.000 m, design bounds (-0.110, 1.964, 0.640)..(0.110, 1.976, 0.860)
   in  r07_bed.port_deck_centre_2_hub: 0.000 m, design bounds (-0.085, 1.968, 0.665)..(0.085, 1.980, 0.835)
   in  r07_bed.port_deck_centre_2_cross: 0.000 m, design bounds (-0.060, 1.978, 0.690)..(0.060, 1.986, 0.810)
   in  r07_bed.port_deck_centre_2_bolts: 0.000 m, design bounds (-0.146, 1.965, 0.602)..(0.146, 1.979, 0.898)
   in  r07_bed.port_deck_centre_3_plate: 0.000 m, design bounds (-0.170, 1.950, 1.580)..(0.170, 1.966, 1.920)
   in  r07_bed.port_deck_centre_3_ring: 0.000 m, design bounds (-0.110, 1.964, 1.640)..(0.110, 1.976, 1.860)
   in  r07_bed.port_deck_centre_3_hub: 0.000 m, design bounds (-0.085, 1.968, 1.665)..(0.085, 1.980, 1.835)
   in  r07_bed.port_deck_centre_3_cross: 0.000 m, design bounds (-0.060, 1.978, 1.690)..(0.060, 1.986, 1.810)
   in  r07_bed.port_deck_centre_3_bolts: 0.000 m, design bounds (-0.146, 1.965, 1.602)..(0.146, 1.979, 1.898)
   in  r07_bed.port_deck_centre_4_plate: 0.000 m, design bounds (-0.170, 1.950, 2.580)..(0.170, 1.966, 2.920)
   in  r07_bed.port_deck_centre_4_ring: 0.000 m, design bounds (-0.110, 1.964, 2.640)..(0.110, 1.976, 2.860)
   in  r07_bed.port_deck_centre_4_hub: 0.000 m, design bounds (-0.085, 1.968, 2.665)..(0.085, 1.980, 2.835)
   in  r07_bed.port_deck_centre_4_cross: 0.000 m, design bounds (-0.060, 1.978, 2.690)..(0.060, 1.986, 2.810)
   in  r07_bed.port_deck_centre_4_bolts: 0.000 m, design bounds (-0.146, 1.965, 2.602)..(0.146, 1.979, 2.898)
   in  r07_bed.port_deck_right_1_plate: 0.000 m, design bounds (0.580, 1.950, -0.420)..(0.920, 1.966, -0.080)
   in  r07_bed.port_deck_right_1_ring: 0.000 m, design bounds (0.640, 1.964, -0.360)..(0.860, 1.976, -0.140)
   in  r07_bed.port_deck_right_1_hub: 0.000 m, design bounds (0.665, 1.968, -0.335)..(0.835, 1.980, -0.165)
   in  r07_bed.port_deck_right_1_cross: 0.000 m, design bounds (0.690, 1.978, -0.310)..(0.810, 1.986, -0.190)
   in  r07_bed.port_deck_right_1_bolts: 0.000 m, design bounds (0.604, 1.965, -0.398)..(0.896, 1.979, -0.102)
   in  r07_bed.port_deck_right_2_plate: 0.000 m, design bounds (0.580, 1.950, 0.580)..(0.920, 1.966, 0.920)
   in  r07_bed.port_deck_right_2_ring: 0.000 m, design bounds (0.640, 1.964, 0.640)..(0.860, 1.976, 0.860)
   in  r07_bed.port_deck_right_2_hub: 0.000 m, design bounds (0.665, 1.968, 0.665)..(0.835, 1.980, 0.835)
   in  r07_bed.port_deck_right_2_cross: 0.000 m, design bounds (0.690, 1.978, 0.690)..(0.810, 1.986, 0.810)
   in  r07_bed.port_deck_right_2_bolts: 0.000 m, design bounds (0.604, 1.965, 0.602)..(0.896, 1.979, 0.898)
   in  r07_bed.port_deck_right_3_plate: 0.000 m, design bounds (0.580, 1.950, 1.580)..(0.920, 1.966, 1.920)
   in  r07_bed.port_deck_right_3_ring: 0.000 m, design bounds (0.640, 1.964, 1.640)..(0.860, 1.976, 1.860)
   in  r07_bed.port_deck_right_3_hub: 0.000 m, design bounds (0.665, 1.968, 1.665)..(0.835, 1.980, 1.835)
   in  r07_bed.port_deck_right_3_cross: 0.000 m, design bounds (0.690, 1.978, 1.690)..(0.810, 1.986, 1.810)
   in  r07_bed.port_deck_right_3_bolts: 0.000 m, design bounds (0.604, 1.965, 1.602)..(0.896, 1.979, 1.898)
   in  r07_bed.port_deck_right_4_plate: 0.000 m, design bounds (0.580, 1.950, 2.580)..(0.920, 1.966, 2.920)
   in  r07_bed.port_deck_right_4_ring: 0.000 m, design bounds (0.640, 1.964, 2.640)..(0.860, 1.976, 2.860)
   in  r07_bed.port_deck_right_4_hub: 0.000 m, design bounds (0.665, 1.968, 2.665)..(0.835, 1.980, 2.835)
   in  r07_bed.port_deck_right_4_cross: 0.000 m, design bounds (0.690, 1.978, 2.690)..(0.810, 1.986, 2.810)
   in  r07_bed.port_deck_right_4_bolts: 0.000 m, design bounds (0.604, 1.965, 2.602)..(0.896, 1.979, 2.898)
   worst 0.620 m; all parts' design bounds (-1.289, 1.503, -0.980)..(1.289, 2.620, 3.270)
== r07_chassis: origin (-3, 1, -7), 88 cubes, proxy shapes:
   r07_chassis.proxy.0: 8 corners, design bounds (-0.500, 0.500, -3.500)..(0.500, 1.500, 3.500)
   r07_chassis.proxy.1: 8 corners, design bounds (-1.500, 0.500, -3.500)..(-0.500, 1.500, -3.000)
   r07_chassis.proxy.2: 8 corners, design bounds (-1.500, 0.500, -1.500)..(-0.500, 1.500, 0.000)
   r07_chassis.proxy.3: 8 corners, design bounds (-1.500, 0.500, 3.000)..(-0.500, 1.500, 3.500)
   r07_chassis.proxy.4: 8 corners, design bounds (0.500, 0.500, -3.500)..(1.500, 1.500, -3.000)
   r07_chassis.proxy.5: 8 corners, design bounds (0.500, 0.500, -1.500)..(1.500, 1.500, 0.000)
   r07_chassis.proxy.6: 8 corners, design bounds (0.500, 0.500, 3.000)..(1.500, 1.500, 3.500)
   in  r07_chassis.rails: 0.000 m, design bounds (-0.300, 1.200, -3.150)..(0.300, 1.497, 3.150)
   in  r07_chassis.cross_members: 0.000 m, design bounds (-0.180, 1.220, -3.000)..(0.180, 1.450, 3.050)
   in  r07_chassis.rail_bolts: 0.000 m, design bounds (-0.311, 1.418, -3.014)..(0.311, 1.442, 2.914)
   OUT r07_chassis.core_ring: 0.028 m, design bounds (-0.530, 1.200, -1.530)..(0.530, 1.497, -0.470)
   in  r07_chassis.bulkheads: 0.003 m, design bounds (-0.490, 0.497, -1.530)..(0.490, 1.200, -0.470)
   in  r07_chassis.bulkhead_stiffeners: 0.000 m, design bounds (-0.453, 0.531, -1.545)..(0.453, 1.169, -0.455)
   OUT r07_chassis.core_skid_plate: 0.038 m, design bounds (-0.490, 0.462, -1.530)..(0.490, 0.497, -0.470)
   in  r07_chassis.front_bumper: 0.000 m, design bounds (-1.200, 0.620, -3.450)..(1.200, 1.000, -3.150)
   in  r07_chassis.front_bumper_brackets: 0.000 m, design bounds (-0.290, 0.970, -3.170)..(0.290, 1.220, -2.980)
   in  r07_chassis.front_push_plate: 0.000 m, design bounds (-0.250, 0.640, -3.470)..(0.250, 0.980, -3.450)
   in  r07_chassis.front_push_plate_bolts: 0.000 m, design bounds (-0.232, 0.656, -3.482)..(0.232, 0.964, -3.468)
   in  r07_chassis.headlight_boxes: 0.000 m, design bounds (-1.100, 0.680, -3.490)..(1.100, 0.940, -3.450)
   in  r07_chassis.headlights: 0.000 m, design bounds (-1.070, 0.710, -3.495)..(1.070, 0.910, -3.490)
   in  r07_chassis.tow_hooks: 0.000 m, design bounds (-0.560, 0.530, -3.487)..(0.560, 0.620, -3.300)
   in  r07_chassis.grille: 0.000 m, design bounds (-0.950, 1.000, -3.200)..(0.950, 1.495, -3.170)
   in  r07_chassis.grille_bars: 0.000 m, design bounds (-0.900, 1.048, -3.215)..(0.900, 1.447, -3.200)
   in  r07_chassis.front_arms: 0.000 m, design bounds (-0.495, 0.579, -2.466)..(0.495, 0.997, -2.034)
   in  r07_chassis.front_suspension_brackets: 0.000 m, design bounds (-0.400, 0.550, -2.580)..(0.400, 1.320, -2.015)
   in  r07_chassis.steering: 0.000 m, design bounds (-0.495, 0.715, -2.585)..(0.495, 0.785, -2.318)
   in  r07_chassis.front_dampers: 0.000 m, design bounds (-0.388, 0.651, -2.278)..(0.388, 0.949, -2.222)
   in  r07_chassis.front_damper_shafts: 0.000 m, design bounds (-0.365, 0.894, -2.264)..(0.365, 1.191, -2.236)
   in  r07_chassis.front_springs: 0.000 m, design bounds (-0.409, 0.693, -2.303)..(0.411, 1.149, -2.197)
   in  r07_chassis.tool_boxes: 0.000 m, design bounds (-1.250, 0.580, -1.350)..(1.250, 1.420, -0.050)
   in  r07_chassis.tool_box_lid_lines: 0.000 m, design bounds (-1.254, 1.290, -1.330)..(1.254, 1.305, -0.070)
   in  r07_chassis.tool_box_latches: 0.000 m, design bounds (-1.268, 1.200, -1.190)..(1.268, 1.280, -0.260)
   in  r07_chassis.tool_box_treads: 0.000 m, design bounds (-1.210, 1.420, -1.310)..(1.210, 1.427, -0.090)
   in  r07_chassis.tool_box_brackets: 0.000 m, design bounds (-0.610, 1.300, -1.200)..(0.610, 1.420, -0.600)
   in  r07_chassis.middle_links: 0.000 m, design bounds (-0.495, 0.577, 0.339)..(0.495, 0.969, 1.159)
   in  r07_chassis.middle_suspension_brackets: 0.000 m, design bounds (-0.400, 0.550, 0.315)..(0.400, 1.320, 1.185)
   in  r07_chassis.middle_dampers: 0.000 m, design bounds (-0.408, 0.652, 0.498)..(0.408, 0.954, 0.598)
   in  r07_chassis.middle_damper_shafts: 0.000 m, design bounds (-0.380, 0.895, 0.476)..(0.380, 1.192, 0.548)
   in  r07_chassis.middle_springs: 0.000 m, design bounds (-0.428, 0.697, 0.455)..(0.430, 1.150, 0.605)
   in  r07_chassis.middle_differential: 0.000 m, design bounds (-0.180, 0.600, 0.640)..(0.180, 1.225, 0.860)
   in  r07_chassis.middle_differential_cover: 0.000 m, design bounds (-0.110, 0.640, 0.860)..(0.110, 0.860, 0.890)
   in  r07_chassis.middle_drive_shafts: 0.000 m, design bounds (-0.495, 0.727, 0.726)..(0.495, 0.773, 0.774)
   in  r07_chassis.middle_shaft_boots: 0.000 m, design bounds (-0.495, 0.705, 0.705)..(0.495, 0.795, 0.795)
   in  r07_chassis.rear_links: 0.000 m, design bounds (-0.495, 0.577, 1.839)..(0.495, 0.969, 2.659)
   in  r07_chassis.rear_suspension_brackets: 0.000 m, design bounds (-0.400, 0.550, 1.815)..(0.400, 1.320, 2.685)
   in  r07_chassis.rear_dampers: 0.000 m, design bounds (-0.408, 0.652, 1.998)..(0.408, 0.954, 2.098)
   in  r07_chassis.rear_damper_shafts: 0.000 m, design bounds (-0.380, 0.895, 1.976)..(0.380, 1.192, 2.048)
   in  r07_chassis.rear_springs: 0.000 m, design bounds (-0.428, 0.697, 1.955)..(0.430, 1.150, 2.105)
   in  r07_chassis.rear_differential: 0.000 m, design bounds (-0.180, 0.600, 2.140)..(0.180, 1.225, 2.360)
   in  r07_chassis.rear_differential_cover: 0.000 m, design bounds (-0.110, 0.640, 2.360)..(0.110, 0.860, 2.390)
   in  r07_chassis.rear_drive_shafts: 0.000 m, design bounds (-0.495, 0.727, 2.226)..(0.495, 0.773, 2.274)
   in  r07_chassis.rear_shaft_boots: 0.000 m, design bounds (-0.495, 0.705, 2.205)..(0.495, 0.795, 2.295)
   in  r07_chassis.prop_shafts: 0.000 m, design bounds (-0.035, 0.715, -0.456)..(0.035, 0.825, 2.140)
   in  r07_chassis.prop_shaft_yokes: 0.000 m, design bounds (-0.070, 0.695, -0.455)..(0.070, 0.860, 2.145)
   in  r07_chassis.rear_bumper: 0.000 m, design bounds (-1.200, 0.620, 3.150)..(1.200, 1.000, 3.320)
   in  r07_chassis.rear_bumper_brackets: 0.000 m, design bounds (-0.290, 0.970, 2.980)..(0.290, 1.220, 3.250)
   in  r07_chassis.rear_push_plate: 0.000 m, design bounds (-0.250, 0.640, 3.320)..(0.250, 0.980, 3.370)
   in  r07_chassis.rear_push_plate_bolts: 0.000 m, design bounds (-0.232, 0.656, 3.368)..(0.232, 0.964, 3.382)
   in  r07_chassis.tail_light_boxes: 0.000 m, design bounds (-1.100, 0.680, 3.320)..(1.100, 0.940, 3.360)
   in  r07_chassis.tail_lights: 0.000 m, design bounds (-1.070, 0.710, 3.360)..(1.070, 0.910, 3.365)
   in  r07_chassis.mud_flap_bar: 0.000 m, design bounds (-1.180, 1.360, 3.060)..(1.180, 1.400, 3.100)
   OUT r07_chassis.mud_flaps: 0.200 m, design bounds (-1.180, 0.300, 3.070)..(1.180, 1.360, 3.090)
   in  r07_chassis.port_front_plate: 0.000 m, design bounds (-0.170, 0.640, -3.486)..(0.170, 0.980, -3.470)
   in  r07_chassis.port_front_ring: 0.000 m, design bounds (-0.110, 0.700, -3.496)..(0.110, 0.920, -3.484)
   in  r07_chassis.port_front_hub: 0.000 m, design bounds (-0.085, 0.725, -3.500)..(0.085, 0.895, -3.488)
   in  r07_chassis.port_front_cross: 0.006 m, design bounds (-0.060, 0.750, -3.506)..(0.060, 0.870, -3.498)
   in  r07_chassis.port_front_bolts: 0.000 m, design bounds (-0.146, 0.662, -3.499)..(0.146, 0.958, -3.485)
   in  r07_chassis.port_left_plate: 0.000 m, design bounds (-1.266, 0.780, -0.920)..(-1.250, 1.120, -0.580)
   in  r07_chassis.port_left_ring: 0.000 m, design bounds (-1.276, 0.840, -0.860)..(-1.264, 1.060, -0.640)
   in  r07_chassis.port_left_hub: 0.000 m, design bounds (-1.280, 0.865, -0.835)..(-1.268, 1.035, -0.665)
   in  r07_chassis.port_left_cross: 0.000 m, design bounds (-1.286, 0.890, -0.810)..(-1.278, 1.010, -0.690)
   in  r07_chassis.port_left_bolts: 0.000 m, design bounds (-1.279, 0.804, -0.898)..(-1.265, 1.096, -0.602)
   in  r07_chassis.port_right_plate: 0.000 m, design bounds (1.250, 0.780, -0.920)..(1.266, 1.120, -0.580)
   in  r07_chassis.port_right_ring: 0.000 m, design bounds (1.264, 0.840, -0.860)..(1.276, 1.060, -0.640)
   in  r07_chassis.port_right_hub: 0.000 m, design bounds (1.268, 0.865, -0.835)..(1.280, 1.035, -0.665)
   in  r07_chassis.port_right_cross: 0.000 m, design bounds (1.278, 0.890, -0.810)..(1.286, 1.010, -0.690)
   in  r07_chassis.port_right_bolts: 0.000 m, design bounds (1.265, 0.804, -0.898)..(1.279, 1.096, -0.602)
   in  r07_chassis.port_rear_plate: 0.000 m, design bounds (-0.170, 0.640, 3.370)..(0.170, 0.980, 3.386)
   in  r07_chassis.port_rear_ring: 0.000 m, design bounds (-0.110, 0.700, 3.384)..(0.110, 0.920, 3.396)
   in  r07_chassis.port_rear_hub: 0.000 m, design bounds (-0.085, 0.725, 3.388)..(0.085, 0.895, 3.400)
   in  r07_chassis.port_rear_cross: 0.000 m, design bounds (-0.060, 0.750, 3.398)..(0.060, 0.870, 3.406)
   in  r07_chassis.port_rear_bolts: 0.000 m, design bounds (-0.146, 0.662, 3.385)..(0.146, 0.958, 3.399)
   worst 0.200 m; all parts' design bounds (-1.286, 0.300, -3.506)..(1.286, 1.497, 3.406)
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

```text
> blender -b --factory-startup -P <scratch>/t4b/occ_probe.py -- ../art/m04/build_m04.py
== m04_torso: origin (-2, 5, -2), 44 cubes, proxy shapes:
   m04_torso.proxy.0: 8 corners, design bounds (-1.000, 3.000, -1.000)..(1.000, 4.500, 1.000)
   m04_torso.proxy.1: 8 corners, design bounds (-0.500, 2.500, -0.500)..(0.500, 3.000, 0.500)
   in  m04_torso.body: 0.000 m, design bounds (-1.000, 3.000, -1.000)..(1.000, 4.350, 1.000)
   in  m04_torso.pelvis: 0.000 m, design bounds (-0.420, 2.530, -0.480)..(0.420, 3.000, 0.480)
   in  m04_torso.pelvis_ribs: 0.000 m, design bounds (-0.330, 2.505, -0.440)..(0.330, 2.535, 0.440)
   in  m04_torso.hip_bearings: 0.000 m, design bounds (-0.500, 2.502, 0.002)..(0.500, 2.998, 0.498)
   in  m04_torso.visor_frame: 0.008 m, design bounds (-0.840, 3.800, -1.008)..(0.840, 4.180, -1.000)
   in  m04_torso.visor: 0.020 m, design bounds (-0.800, 3.840, -1.020)..(0.800, 4.140, -1.008)
   OUT m04_torso.visor_bar: 0.026 m, design bounds (-0.025, 3.840, -1.026)..(0.025, 4.140, -1.008)
   OUT m04_torso.visor_brow: 0.100 m, design bounds (-0.900, 4.180, -1.100)..(0.900, 4.260, -1.000)
   OUT m04_torso.chest_plate: 0.030 m, design bounds (-0.600, 3.160, -1.030)..(0.600, 3.700, -1.000)
   OUT m04_torso.chest_plate_bolts: 0.041 m, design bounds (-0.552, 3.206, -1.041)..(0.552, 3.654, -1.027)
   OUT m04_torso.lamp_housings: 0.040 m, design bounds (-0.900, 3.280, -1.040)..(0.900, 3.500, -1.000)
   OUT m04_torso.lamps: 0.046 m, design bounds (-0.880, 3.300, -1.046)..(0.880, 3.480, -1.040)
   OUT m04_torso.hip_plates: 0.524 m, design bounds (-1.075, 2.480, -0.020)..(1.075, 3.550, 0.520)
   OUT m04_torso.hip_plate_bolts: 0.092 m, design bounds (-1.086, 2.968, 0.006)..(1.086, 3.512, 0.494)
   OUT m04_torso.shoulder_blocks: 0.120 m, design bounds (-1.120, 3.700, -0.550)..(1.120, 4.400, 0.250)
   OUT m04_torso.shoulder_bolts: 0.131 m, design bounds (-1.131, 3.748, -0.504)..(1.131, 4.352, 0.204)
   in  m04_torso.side_panels: 0.012 m, design bounds (-1.012, 3.120, -0.920)..(1.012, 3.620, -0.080)
   in  m04_torso.side_numbers: 0.017 m, design bounds (-1.017, 3.200, -0.620)..(1.017, 3.500, -0.270)
   in  m04_torso.warning_signs: 0.018 m, design bounds (-1.018, 3.220, -0.880)..(1.018, 3.400, -0.680)
   OUT m04_torso.warning_marks: 0.022 m, design bounds (-1.022, 3.245, -0.790)..(1.022, 3.360, -0.770)
   in  m04_torso.vents: 0.015 m, design bounds (-1.015, 3.150, 0.600)..(1.015, 3.850, 0.920)
   OUT m04_torso.vent_slats: 0.030 m, design bounds (-1.030, 3.218, 0.620)..(1.030, 3.792, 0.900)
   OUT m04_torso.back_pack: 0.280 m, design bounds (-0.470, 3.150, 1.000)..(0.470, 3.980, 1.280)
   OUT m04_torso.pack_grille: 0.230 m, design bounds (-0.380, 3.980, 1.050)..(0.380, 3.995, 1.230)
   OUT m04_torso.exhausts: 0.474 m, design bounds (-0.370, 3.810, 1.260)..(0.370, 4.560, 1.470)
   OUT m04_torso.exhaust_caps: 0.496 m, design bounds (-0.385, 4.555, 1.355)..(0.385, 4.605, 1.485)
   OUT m04_torso.exhaust_brackets: 0.380 m, design bounds (-0.355, 4.180, 1.000)..(0.355, 4.240, 1.380)
   in  m04_torso.rim: 0.000 m, design bounds (-1.000, 4.350, -1.000)..(1.000, 4.500, 1.000)
   in  m04_torso.rim_bolts: 0.013 m, design bounds (-0.952, 4.499, -0.954)..(0.952, 4.513, 0.954)
   in  m04_torso.hatch: 0.000 m, design bounds (-0.380, 4.350, 0.200)..(0.380, 4.380, 0.780)
   in  m04_torso.hatch_hinge: 0.000 m, design bounds (-0.300, 4.350, 0.770)..(0.300, 4.410, 0.830)
   in  m04_torso.hatch_handle: 0.000 m, design bounds (-0.162, 4.380, 0.258)..(0.162, 4.452, 0.282)
   OUT m04_torso.port_chest_plate: 0.046 m, design bounds (-0.170, 3.250, -1.046)..(0.170, 3.590, -1.030)
   OUT m04_torso.port_chest_ring: 0.056 m, design bounds (-0.110, 3.310, -1.056)..(0.110, 3.530, -1.044)
   OUT m04_torso.port_chest_hub: 0.060 m, design bounds (-0.085, 3.335, -1.060)..(0.085, 3.505, -1.048)
   OUT m04_torso.port_chest_cross: 0.066 m, design bounds (-0.060, 3.360, -1.066)..(0.060, 3.480, -1.058)
   OUT m04_torso.port_chest_bolts: 0.059 m, design bounds (-0.146, 3.272, -1.059)..(0.146, 3.568, -1.045)
   OUT m04_torso.port_back_plate: 0.296 m, design bounds (-0.170, 3.430, 1.280)..(0.170, 3.770, 1.296)
   OUT m04_torso.port_back_ring: 0.306 m, design bounds (-0.110, 3.490, 1.294)..(0.110, 3.710, 1.306)
   OUT m04_torso.port_back_hub: 0.310 m, design bounds (-0.085, 3.515, 1.298)..(0.085, 3.685, 1.310)
   OUT m04_torso.port_back_cross: 0.316 m, design bounds (-0.060, 3.540, 1.308)..(0.060, 3.660, 1.316)
   OUT m04_torso.port_back_bolts: 0.309 m, design bounds (-0.146, 3.452, 1.295)..(0.146, 3.748, 1.309)
   in  m04_torso.port_top_plate: 0.000 m, design bounds (-0.170, 4.350, -0.420)..(0.170, 4.366, -0.080)
   in  m04_torso.port_top_ring: 0.000 m, design bounds (-0.110, 4.364, -0.360)..(0.110, 4.376, -0.140)
   in  m04_torso.port_top_hub: 0.000 m, design bounds (-0.085, 4.368, -0.335)..(0.085, 4.380, -0.165)
   in  m04_torso.port_top_cross: 0.000 m, design bounds (-0.060, 4.378, -0.310)..(0.060, 4.386, -0.190)
   in  m04_torso.port_top_bolts: 0.000 m, design bounds (-0.146, 4.365, -0.398)..(0.146, 4.379, -0.102)
   OUT m04_torso.port_shoulder_left_plate: 0.136 m, design bounds (-1.136, 3.880, -0.320)..(-1.120, 4.220, 0.020)
   OUT m04_torso.port_shoulder_left_ring: 0.146 m, design bounds (-1.146, 3.940, -0.260)..(-1.134, 4.160, -0.040)
   OUT m04_torso.port_shoulder_left_hub: 0.150 m, design bounds (-1.150, 3.965, -0.235)..(-1.138, 4.135, -0.065)
   OUT m04_torso.port_shoulder_left_cross: 0.156 m, design bounds (-1.156, 3.990, -0.210)..(-1.148, 4.110, -0.090)
   OUT m04_torso.port_shoulder_left_bolts: 0.149 m, design bounds (-1.149, 3.904, -0.298)..(-1.135, 4.196, -0.002)
   OUT m04_torso.port_hip_left_plate: 0.091 m, design bounds (-1.091, 3.080, 0.080)..(-1.075, 3.420, 0.420)
   OUT m04_torso.port_hip_left_ring: 0.101 m, design bounds (-1.101, 3.140, 0.140)..(-1.089, 3.360, 0.360)
   OUT m04_torso.port_hip_left_hub: 0.105 m, design bounds (-1.105, 3.165, 0.165)..(-1.093, 3.335, 0.335)
   OUT m04_torso.port_hip_left_cross: 0.111 m, design bounds (-1.111, 3.190, 0.190)..(-1.103, 3.310, 0.310)
   OUT m04_torso.port_hip_left_bolts: 0.104 m, design bounds (-1.104, 3.104, 0.102)..(-1.090, 3.396, 0.398)
   OUT m04_torso.port_shoulder_right_plate: 0.136 m, design bounds (1.120, 3.880, -0.320)..(1.136, 4.220, 0.020)
   OUT m04_torso.port_shoulder_right_ring: 0.146 m, design bounds (1.134, 3.940, -0.260)..(1.146, 4.160, -0.040)
   OUT m04_torso.port_shoulder_right_hub: 0.150 m, design bounds (1.138, 3.965, -0.235)..(1.150, 4.135, -0.065)
   OUT m04_torso.port_shoulder_right_cross: 0.156 m, design bounds (1.148, 3.990, -0.210)..(1.156, 4.110, -0.090)
   OUT m04_torso.port_shoulder_right_bolts: 0.149 m, design bounds (1.135, 3.904, -0.298)..(1.149, 4.196, -0.002)
   OUT m04_torso.port_hip_right_plate: 0.091 m, design bounds (1.075, 3.080, 0.080)..(1.091, 3.420, 0.420)
   OUT m04_torso.port_hip_right_ring: 0.101 m, design bounds (1.089, 3.140, 0.140)..(1.101, 3.360, 0.360)
   OUT m04_torso.port_hip_right_hub: 0.105 m, design bounds (1.093, 3.165, 0.165)..(1.105, 3.335, 0.335)
   OUT m04_torso.port_hip_right_cross: 0.111 m, design bounds (1.103, 3.190, 0.190)..(1.111, 3.310, 0.310)
   OUT m04_torso.port_hip_right_bolts: 0.104 m, design bounds (1.090, 3.104, 0.102)..(1.104, 3.396, 0.398)
   worst 0.524 m; all parts' design bounds (-1.156, 2.480, -1.100)..(1.156, 4.605, 1.485)
== m04_thigh_l: origin (-2, 4, 0), 3 cubes, proxy shapes:
   m04_thigh_l.proxy.0: 8 corners, design bounds (-1.000, 2.500, 0.000)..(-0.500, 3.000, 0.500)
   m04_thigh_l.proxy.1: 8 corners, design bounds (-1.000, 2.000, 0.000)..(-0.500, 2.500, 0.500)
   m04_thigh_l.proxy.2: 8 corners, design bounds (-1.000, 2.000, 0.500)..(-0.500, 2.500, 1.000)
   in  m04_thigh_l.hip_lug: 0.000 m, design bounds (-0.995, 2.530, 0.030)..(-0.505, 2.970, 0.470)
   OUT m04_thigh_l.hip_pin: 0.100 m, design bounds (-1.100, 2.680, 0.180)..(-0.620, 2.820, 0.320)
   OUT m04_thigh_l.hip_pin_nut: 0.115 m, design bounds (-1.115, 2.663, 0.150)..(-1.075, 2.837, 0.350)
   in  m04_thigh_l.thigh_beam: 0.000 m, design bounds (-0.900, 2.099, 0.161)..(-0.600, 2.759, 0.660)
   in  m04_thigh_l.thigh_armour: 0.000 m, design bounds (-0.970, 2.038, 0.115)..(-0.530, 2.742, 0.734)
   in  m04_thigh_l.thigh_plate: 0.000 m, design bounds (-0.985, 2.143, 0.216)..(-0.960, 2.610, 0.642)
   in  m04_thigh_l.thigh_plate_bolts: 0.000 m, design bounds (-0.996, 2.192, 0.263)..(-0.982, 2.570, 0.586)
   OUT m04_thigh_l.knee_tines: 0.451 m, design bounds (-1.050, 1.551, 0.315)..(-0.450, 2.355, 0.949)
   OUT m04_thigh_l.knee_bridge: 0.038 m, design bounds (-1.038, 2.045, 0.369)..(-0.462, 2.314, 0.701)
   worst 0.451 m; all parts' design bounds (-1.115, 1.551, 0.030)..(-0.450, 2.970, 0.949)
== m04_shin_l: origin (-2, 1, 0), 4 cubes, proxy shapes:
   m04_shin_l.proxy.0: 8 corners, design bounds (-1.000, 1.500, 0.500)..(-0.500, 2.000, 1.000)
   m04_shin_l.proxy.1: 8 corners, design bounds (-1.000, 1.000, 0.500)..(-0.500, 1.500, 1.000)
   m04_shin_l.proxy.2: 8 corners, design bounds (-1.000, 1.000, 0.000)..(-0.500, 1.500, 0.500)
   m04_shin_l.proxy.3: 8 corners, design bounds (-1.000, 0.500, 0.000)..(-0.500, 1.000, 0.500)
   in  m04_shin_l.knee_lug: 0.000 m, design bounds (-0.995, 1.560, 0.560)..(-0.505, 1.940, 0.940)
   OUT m04_shin_l.knee_pin: 0.070 m, design bounds (-1.070, 1.685, 0.685)..(-0.430, 1.815, 0.815)
   OUT m04_shin_l.knee_pin_nuts: 0.090 m, design bounds (-1.090, 1.668, 0.655)..(-0.410, 1.832, 0.845)
   in  m04_shin_l.shin_beam: 0.000 m, design bounds (-0.920, 0.596, 0.250)..(-0.580, 1.691, 0.826)
   OUT m04_shin_l.shin_guard: 0.026 m, design bounds (-0.950, 0.788, 0.250)..(-0.550, 1.571, 0.579)
   OUT m04_shin_l.shin_bands: 0.096 m, design bounds (-0.935, 0.903, 0.273)..(-0.565, 1.393, 0.732)
   OUT m04_shin_l.ankle_tines: 0.352 m, design bounds (-1.050, 0.150, 0.080)..(-0.450, 0.770, 0.546)
   OUT m04_shin_l.ankle_bridge: 0.038 m, design bounds (-1.038, 0.541, 0.214)..(-0.462, 0.740, 0.511)
   worst 0.352 m; all parts' design bounds (-1.090, 0.150, 0.080)..(-0.410, 1.940, 0.940)
== m04_foot_l: origin (-2, 0, -2), 4 cubes, proxy shapes:
   m04_foot_l.proxy.0: 8 corners, design bounds (-1.000, 0.000, -1.000)..(-0.500, 0.500, -0.500)
   m04_foot_l.proxy.1: 8 corners, design bounds (-1.000, 0.000, -0.500)..(-0.500, 0.500, 0.000)
   m04_foot_l.proxy.2: 8 corners, design bounds (-1.000, 0.000, 0.000)..(-0.500, 0.500, 0.500)
   m04_foot_l.proxy.3: 8 corners, design bounds (-1.000, 0.000, 0.500)..(-0.500, 0.500, 1.000)
   in  m04_foot_l.ankle_lug: 0.000 m, design bounds (-0.995, 0.170, 0.100)..(-0.505, 0.470, 0.400)
   OUT m04_foot_l.ankle_pin: 0.070 m, design bounds (-1.070, 0.265, 0.195)..(-0.430, 0.375, 0.305)
   OUT m04_foot_l.ankle_pin_nuts: 0.090 m, design bounds (-1.090, 0.246, 0.165)..(-0.410, 0.394, 0.335)
   in  m04_foot_l.ankle_block: 0.000 m, design bounds (-0.930, 0.090, 0.120)..(-0.570, 0.320, 0.380)
   OUT m04_foot_l.sole: 0.160 m, design bounds (-1.160, 0.000, -0.450)..(-0.600, 0.070, 0.550)
   OUT m04_foot_l.foot_shell: 0.160 m, design bounds (-1.160, 0.060, -0.440)..(-0.600, 0.130, 0.550)
   OUT m04_foot_l.toe_box: 0.140 m, design bounds (-1.140, 0.060, -0.460)..(-0.620, 0.250, -0.050)
   OUT m04_foot_l.toes: 0.130 m, design bounds (-1.130, 0.000, -0.756)..(-0.630, 0.187, -0.400)
   in  m04_foot_l.heel_spur: 0.000 m, design bounds (-0.960, 0.000, 0.460)..(-0.760, 0.147, 0.720)
   OUT m04_foot_l.foot_bolts: 0.112 m, design bounds (-1.112, 0.127, -0.394)..(-0.648, 0.261, 0.464)
   worst 0.160 m; all parts' design bounds (-1.160, 0.000, -0.756)..(-0.410, 0.470, 0.720)
== m04_thigh_r: origin (1, 4, 0), 3 cubes, proxy shapes:
   m04_thigh_r.proxy.0: 8 corners, design bounds (0.500, 2.500, 0.000)..(1.000, 3.000, 0.500)
   m04_thigh_r.proxy.1: 8 corners, design bounds (0.500, 2.000, 0.000)..(1.000, 2.500, 0.500)
   m04_thigh_r.proxy.2: 8 corners, design bounds (0.500, 2.000, 0.500)..(1.000, 2.500, 1.000)
   in  m04_thigh_r.hip_lug: 0.000 m, design bounds (0.505, 2.530, 0.030)..(0.995, 2.970, 0.470)
   OUT m04_thigh_r.hip_pin: 0.100 m, design bounds (0.620, 2.680, 0.180)..(1.100, 2.820, 0.320)
   OUT m04_thigh_r.hip_pin_nut: 0.115 m, design bounds (1.075, 2.663, 0.150)..(1.115, 2.837, 0.350)
   in  m04_thigh_r.thigh_beam: 0.000 m, design bounds (0.600, 2.099, 0.161)..(0.900, 2.759, 0.660)
   in  m04_thigh_r.thigh_armour: 0.000 m, design bounds (0.530, 2.038, 0.115)..(0.970, 2.742, 0.734)
   in  m04_thigh_r.thigh_plate: 0.000 m, design bounds (0.960, 2.143, 0.216)..(0.985, 2.610, 0.642)
   in  m04_thigh_r.thigh_plate_bolts: 0.000 m, design bounds (0.982, 2.192, 0.263)..(0.996, 2.570, 0.586)
   OUT m04_thigh_r.knee_tines: 0.451 m, design bounds (0.450, 1.551, 0.315)..(1.050, 2.355, 0.949)
   OUT m04_thigh_r.knee_bridge: 0.038 m, design bounds (0.462, 2.045, 0.369)..(1.038, 2.314, 0.701)
   worst 0.451 m; all parts' design bounds (0.450, 1.551, 0.030)..(1.115, 2.970, 0.949)
== m04_shin_r: origin (1, 1, 0), 4 cubes, proxy shapes:
   m04_shin_r.proxy.0: 8 corners, design bounds (0.500, 1.500, 0.500)..(1.000, 2.000, 1.000)
   m04_shin_r.proxy.1: 8 corners, design bounds (0.500, 1.000, 0.500)..(1.000, 1.500, 1.000)
   m04_shin_r.proxy.2: 8 corners, design bounds (0.500, 1.000, 0.000)..(1.000, 1.500, 0.500)
   m04_shin_r.proxy.3: 8 corners, design bounds (0.500, 0.500, 0.000)..(1.000, 1.000, 0.500)
   in  m04_shin_r.knee_lug: 0.000 m, design bounds (0.505, 1.560, 0.560)..(0.995, 1.940, 0.940)
   OUT m04_shin_r.knee_pin: 0.070 m, design bounds (0.430, 1.685, 0.685)..(1.070, 1.815, 0.815)
   OUT m04_shin_r.knee_pin_nuts: 0.090 m, design bounds (0.410, 1.668, 0.655)..(1.090, 1.832, 0.845)
   in  m04_shin_r.shin_beam: 0.000 m, design bounds (0.580, 0.596, 0.250)..(0.920, 1.691, 0.826)
   OUT m04_shin_r.shin_guard: 0.026 m, design bounds (0.550, 0.788, 0.250)..(0.950, 1.571, 0.579)
   OUT m04_shin_r.shin_bands: 0.096 m, design bounds (0.565, 0.903, 0.273)..(0.935, 1.393, 0.732)
   OUT m04_shin_r.ankle_tines: 0.352 m, design bounds (0.450, 0.150, 0.080)..(1.050, 0.770, 0.546)
   OUT m04_shin_r.ankle_bridge: 0.038 m, design bounds (0.462, 0.541, 0.214)..(1.038, 0.740, 0.511)
   worst 0.352 m; all parts' design bounds (0.410, 0.150, 0.080)..(1.090, 1.940, 0.940)
== m04_foot_r: origin (1, 0, -2), 4 cubes, proxy shapes:
   m04_foot_r.proxy.0: 8 corners, design bounds (0.500, 0.000, -1.000)..(1.000, 0.500, -0.500)
   m04_foot_r.proxy.1: 8 corners, design bounds (0.500, 0.000, -0.500)..(1.000, 0.500, 0.000)
   m04_foot_r.proxy.2: 8 corners, design bounds (0.500, 0.000, 0.000)..(1.000, 0.500, 0.500)
   m04_foot_r.proxy.3: 8 corners, design bounds (0.500, 0.000, 0.500)..(1.000, 0.500, 1.000)
   in  m04_foot_r.ankle_lug: 0.000 m, design bounds (0.505, 0.170, 0.100)..(0.995, 0.470, 0.400)
   OUT m04_foot_r.ankle_pin: 0.070 m, design bounds (0.430, 0.265, 0.195)..(1.070, 0.375, 0.305)
   OUT m04_foot_r.ankle_pin_nuts: 0.090 m, design bounds (0.410, 0.246, 0.165)..(1.090, 0.394, 0.335)
   in  m04_foot_r.ankle_block: 0.000 m, design bounds (0.570, 0.090, 0.120)..(0.930, 0.320, 0.380)
   OUT m04_foot_r.sole: 0.160 m, design bounds (0.600, 0.000, -0.450)..(1.160, 0.070, 0.550)
   OUT m04_foot_r.foot_shell: 0.160 m, design bounds (0.600, 0.060, -0.440)..(1.160, 0.130, 0.550)
   OUT m04_foot_r.toe_box: 0.140 m, design bounds (0.620, 0.060, -0.460)..(1.140, 0.250, -0.050)
   OUT m04_foot_r.toes: 0.130 m, design bounds (0.630, 0.000, -0.756)..(1.130, 0.187, -0.400)
   in  m04_foot_r.heel_spur: 0.000 m, design bounds (0.760, 0.000, 0.460)..(0.960, 0.147, 0.720)
   OUT m04_foot_r.foot_bolts: 0.112 m, design bounds (0.648, 0.127, -0.394)..(1.112, 0.261, 0.464)
   worst 0.160 m; all parts' design bounds (0.410, 0.000, -0.756)..(1.160, 0.470, 0.720)
PASS pivot m04_thigh_l: hip at (-0.750, 2.750, 0.250), axis (1.000, 0.000, 0.000), -35..+35 degrees (at least -35..+35)
PASS pivot m04_shin_l: knee at (-0.750, 1.750, 0.750), axis (1.000, 0.000, 0.000), -15..+45 degrees (a range of at least 60, positive bending back)
PASS pivot m04_foot_l: ankle at (-0.750, 0.320, 0.250), axis (1.000, 0.000, 0.000), -25..+25 degrees (a range of at least 40)
PASS pivot m04_thigh_r: hip at (0.750, 2.750, 0.250), axis (1.000, 0.000, 0.000), -35..+35 degrees (at least -35..+35)
PASS pivot m04_shin_r: knee at (0.750, 1.750, 0.750), axis (1.000, 0.000, 0.000), -15..+45 degrees (a range of at least 60, positive bending back)
PASS pivot m04_foot_r: ankle at (0.750, 0.320, 0.250), axis (1.000, 0.000, 0.000), -25..+25 degrees (a range of at least 40)
PASS pivot hip: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS pivot knee: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS pivot ankle: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS mirror: every m04_*_r part is its m04_*_l part mirrored across x = 0 (largest difference 0.0000005 m, at thigh.thigh_plate, over 2094 vertices of the evaluated meshes; unmatched parts []); the right cubes mirror the left ones: True
PASS soles m04_foot_l: in the neutral pose the foot's lowest point is at y +0.0000, the bottoms of heel_spur +0.0000, sole +0.0000, toes +0.0000 (limit 0.02 of y = 0)
PASS soles m04_foot_r: in the neutral pose the foot's lowest point is at y +0.0000, the bottoms of heel_spur +0.0000, sole +0.0000, toes +0.0000 (limit 0.02 of y = 0)
PASS same bend m04_shin_l at knee +22.5: with the foot planted the knee moves +0.509 m along z (backwards); it stands 0.739 m behind the hip-ankle line (0.500 m neutral); the toes point (-0.151, 0.087, -0.985) from the ankle ((-0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_l at knee +45: with the foot planted the knee moves +0.865 m along z (backwards); it stands 1.022 m behind the hip-ankle line (0.500 m neutral); the toes point (-0.151, 0.457, -0.876) from the ankle ((-0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_r at knee +22.5: with the foot planted the knee moves +0.509 m along z (backwards); it stands 0.739 m behind the hip-ankle line (0.500 m neutral); the toes point (0.151, 0.087, -0.985) from the ankle ((0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_r at knee +45: with the foot planted the knee moves +0.865 m along z (backwards); it stands 1.022 m behind the hip-ankle line (0.500 m neutral); the toes point (0.151, 0.457, -0.876) from the ankle ((0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend: the right leg bends as the left at each knee angle checked (largest difference 0.0000002)
PASS clearance left hip at -35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance left hip at +35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance left knee at -15: the shin, foot stay out of the torso's cubes (least distance 0.602 m)
PASS clearance left knee at +45: the shin, foot stay out of the torso's cubes (least distance 0.601 m)
PASS clearance left ankle at -25: the foot stays out of the torso's cubes (least distance 2.030 m)
PASS clearance left ankle at +25: the foot stays out of the torso's cubes (least distance 1.953 m)
PASS clearance right hip at -35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance right hip at +35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance right knee at -15: the shin, foot stay out of the torso's cubes (least distance 0.602 m)
PASS clearance right knee at +45: the shin, foot stay out of the torso's cubes (least distance 0.601 m)
PASS clearance right ankle at -25: the foot stays out of the torso's cubes (least distance 2.030 m)
PASS clearance right ankle at +25: the foot stays out of the torso's cubes (least distance 1.953 m)
PASS seat left hip at -35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at -35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left hip at +0: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at +0: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left hip at +35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at +35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left knee at -15: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at -15: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left knee at +0: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at +0: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left knee at +45: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at +45: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left ankle at -25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at -25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat left ankle at +0: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at +0: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat left ankle at +25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at +25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right hip at -35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at -35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right hip at +0: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at +0: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right hip at +35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at +35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right knee at -15: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at -15: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right knee at +0: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at +0: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right knee at +45: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at +45: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right ankle at -25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at -25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right ankle at +0: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at +0: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right ankle at +25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at +25: no part of the foot passes through the shin beyond the ankle's hardware
PASS keep-clear leg_left: centre (-0.762, 1.506, 0.288), size (0.745, 2.968, 3.814); the thigh's and shin's hull points at every 2.5 degrees of hip and knee (789525 points) lie inside it, the nearest 0.020 m from its faces
PASS keep-clear leg_right: centre (0.763, 1.506, 0.288), size (0.745, 2.968, 3.814); the thigh's and shin's hull points at every 2.5 degrees of hip and knee (789525 points) lie inside it, the nearest 0.020 m from its faces
m04 leg checks: PASS
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

### R03

Exit status 0 for both runs; `verify r03: PASS`.

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py
r03_wheel: 4 cubes, placements: 4
r03_cage: 20 cubes, placements: 1
r03_engine: 20 cubes, placements: 1
r03_chassis: 28 cubes, placements: 1
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:22:37 | INFO: Starting glTF 2.0 export
22:22:37 | INFO: Extracting primitive: r03_wheel.cell_0_0_0
22:22:37 | INFO: Primitives created: 6
22:22:37 | INFO: Extracting primitive: r03_wheel.cell_0_0_1
22:22:37 | INFO: Primitives created: 6
22:22:37 | INFO: Extracting primitive: r03_wheel.cell_0_1_0
22:22:37 | INFO: Primitives created: 6
22:22:37 | INFO: Extracting primitive: r03_wheel.cell_0_1_1
22:22:37 | INFO: Primitives created: 6
22:22:37 | INFO: Finished glTF 2.0 export in 0.08630251884460449 s

r03_wheel: 4 pieces for 4 cubes, 8640 triangles, 0 triangles dropped
22:22:41 | INFO: Starting glTF 2.0 export
22:22:41 | INFO: Extracting primitive: r03_cage.cell_0_0_0
22:22:41 | INFO: Primitives created: 3
22:22:41 | INFO: Extracting primitive: r03_cage.cell_0_0_1
22:22:41 | INFO: Primitives created: 2
22:22:41 | INFO: Extracting primitive: r03_cage.cell_0_0_2
22:22:41 | INFO: Primitives created: 3
22:22:41 | INFO: Extracting primitive: r03_cage.cell_0_1_0
22:22:41 | INFO: Primitives created: 2
22:22:41 | INFO: Extracting primitive: r03_cage.cell_0_1_1
22:22:41 | INFO: Primitives created: 4
22:22:41 | INFO: Extracting primitive: r03_cage.cell_0_1_2
22:22:41 | INFO: Primitives created: 4
22:22:41 | INFO: Extracting primitive: r03_cage.cell_1_0_0
22:22:41 | INFO: Primitives created: 2
22:22:41 | INFO: Extracting primitive: r03_cage.cell_1_1_0
22:22:41 | INFO: Primitives created: 3
22:22:41 | INFO: Extracting primitive: r03_cage.cell_1_1_1
22:22:41 | INFO: Primitives created: 6
22:22:41 | INFO: Extracting primitive: r03_cage.cell_1_1_2
22:22:41 | INFO: Primitives created: 6
22:22:41 | INFO: Extracting primitive: r03_cage.cell_2_0_0
22:22:41 | INFO: Primitives created: 2
22:22:41 | INFO: Extracting primitive: r03_cage.cell_2_1_0
22:22:41 | INFO: Primitives created: 3
22:22:41 | INFO: Extracting primitive: r03_cage.cell_2_1_1
22:22:41 | INFO: Primitives created: 6
22:22:41 | INFO: Extracting primitive: r03_cage.cell_2_1_2
22:22:41 | INFO: Primitives created: 6
22:22:41 | INFO: Extracting primitive: r03_cage.cell_3_0_0
22:22:41 | INFO: Primitives created: 3
22:22:41 | INFO: Extracting primitive: r03_cage.cell_3_0_1
22:22:41 | INFO: Primitives created: 2
22:22:41 | INFO: Extracting primitive: r03_cage.cell_3_0_2
22:22:41 | INFO: Primitives created: 3
22:22:41 | INFO: Extracting primitive: r03_cage.cell_3_1_0
22:22:41 | INFO: Primitives created: 2
22:22:41 | INFO: Extracting primitive: r03_cage.cell_3_1_1
22:22:41 | INFO: Primitives created: 4
22:22:41 | INFO: Extracting primitive: r03_cage.cell_3_1_2
22:22:41 | INFO: Primitives created: 4
22:22:41 | INFO: Finished glTF 2.0 export in 0.11879491806030273 s

r03_cage: 20 pieces for 20 cubes, 6990 triangles, 0 triangles dropped
22:22:49 | INFO: Starting glTF 2.0 export
22:22:49 | INFO: Extracting primitive: r03_engine.cell_0_1_0
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_0_1_1
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_0_0
22:22:49 | INFO: Primitives created: 6
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_0_1
22:22:49 | INFO: Primitives created: 6
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_0_2
22:22:49 | INFO: Primitives created: 8
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_1_0
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_1_1
22:22:49 | INFO: Primitives created: 5
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_1_2
22:22:49 | INFO: Primitives created: 8
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_2_0
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_1_2_1
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_0_0
22:22:49 | INFO: Primitives created: 6
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_0_1
22:22:49 | INFO: Primitives created: 6
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_0_2
22:22:49 | INFO: Primitives created: 8
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_1_0
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_1_1
22:22:49 | INFO: Primitives created: 5
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_1_2
22:22:49 | INFO: Primitives created: 8
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_2_0
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_2_2_1
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_3_1_0
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Extracting primitive: r03_engine.cell_3_1_1
22:22:49 | INFO: Primitives created: 4
22:22:49 | INFO: Finished glTF 2.0 export in 0.21573328971862793 s

r03_engine: 20 pieces for 20 cubes, 21902 triangles, 0 triangles dropped
22:22:58 | INFO: Starting glTF 2.0 export
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_0_1_3
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_0_1_4
22:22:58 | INFO: Primitives created: 7
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_0_1_5
22:22:58 | INFO: Primitives created: 7
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_0_2_1
22:22:58 | INFO: Primitives created: 4
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_0_2_2
22:22:58 | INFO: Primitives created: 5
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_0_1
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_0_2
22:22:58 | INFO: Primitives created: 5
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_0_3
22:22:58 | INFO: Primitives created: 4
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_0_4
22:22:58 | INFO: Primitives created: 3
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_0_5
22:22:58 | INFO: Primitives created: 3
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_1_0
22:22:58 | INFO: Primitives created: 8
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_1_1
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_1_2
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_1_1_3
22:22:58 | INFO: Primitives created: 3
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_0_1
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_0_2
22:22:58 | INFO: Primitives created: 5
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_0_3
22:22:58 | INFO: Primitives created: 4
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_0_4
22:22:58 | INFO: Primitives created: 4
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_0_5
22:22:58 | INFO: Primitives created: 4
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_1_0
22:22:58 | INFO: Primitives created: 8
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_1_1
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_1_2
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_2_1_3
22:22:58 | INFO: Primitives created: 3
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_3_1_3
22:22:58 | INFO: Primitives created: 6
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_3_1_4
22:22:58 | INFO: Primitives created: 7
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_3_1_5
22:22:58 | INFO: Primitives created: 7
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_3_2_1
22:22:58 | INFO: Primitives created: 4
22:22:58 | INFO: Extracting primitive: r03_chassis.cell_3_2_2
22:22:58 | INFO: Primitives created: 4
22:22:58 | INFO: Finished glTF 2.0 export in 0.23054194450378418 s

r03_chassis: 28 pieces for 28 cubes, 18950 triangles, 0 triangles dropped
wrote projects\scrap-arena\art\r03\r03_layout.json
saved projects\scrap-arena\art\r03\r03.blend
r03_wheel: {'cubes': 4, 'pieces': 4, 'triangles': 8640, 'dropped_triangles': 0}
r03_cage: {'cubes': 20, 'pieces': 20, 'triangles': 6990, 'dropped_triangles': 0}
r03_engine: {'cubes': 20, 'pieces': 20, 'triangles': 21902, 'dropped_triangles': 0}
r03_chassis: {'cubes': 28, 'pieces': 28, 'triangles': 18950, 'dropped_triangles': 0}
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
00:01.188  blend            | Read blend: "projects\scrap-arena\art\r03\r03.blend"
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
PASS r03_wheel: r03_wheel.glb has one piece per cube (cubes: 4)
PASS r03_cage: r03_cage.glb has one piece per cube (cubes: 20)
PASS r03_engine: r03_engine.glb has one piece per cube (cubes: 20)
PASS r03_chassis: r03_chassis.glb has one piece per cube (cubes: 28)
PASS cubes: no cube belongs to two types (cubes placed: 84)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, -1) facing (0, 0, -1), on the core cells
PASS r03_wheel: 0 of the 8640 triangles cut are dropped (0.00%, limit 1%)
PASS r03_cage: 0 of the 6990 triangles cut are dropped (0.00%, limit 1%)
PASS r03_engine: 0 of the 21902 triangles cut are dropped (0.00%, limit 1%)
PASS r03_chassis: 0 of the 18950 triangles cut are dropped (0.00%, limit 1%)
PASS port r03_cage/top: 0.000 m from a solid surface of r03_cage (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r03_engine/rear: 0.000 m from a solid surface of r03_engine (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/front: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/left: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/right: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS r03_wheel: no anchors to measure
PASS r03_cage: no anchors to measure
PASS r03_engine: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_chassis: 10 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS anchor seats on own type: r03_engine: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_chassis: the seat probes of its 10 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 6)
PASS occupancy present: r03_wheel: 1 shape (wheel 32 points)
PASS occupancy present: r03_cage: 2 shapes (hoops 8 points, mount 8 points)
PASS occupancy present: r03_engine: 3 shapes (bay 10 points, rear_fender_left 23 points, rear_fender_right 23 points)
PASS occupancy present: r03_chassis: 7 shapes (spine 8 points, tower_left 8 points, front_fender_left 25 points, pod_left 12 points, tower_right 8 points, front_fender_right 25 points, pod_right 12 points)
PASS occupancy contains: r03_wheel: the 1844 vertices of its 16 parts lie inside its 1 hull within 0.02 m; none lies outside them
PASS occupancy contains: r03_cage: the 1828 vertices of its 19 parts lie inside its 2 hulls within 0.02 m; the farthest, (0.205, 0.035, 0.16) of r03_cage.feet, is 0.004 m out
PASS occupancy contains: r03_engine: the 5920 vertices of its 53 parts lie inside its 3 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_chassis: the 4358 vertices of its 47 parts lie inside its 7 hulls within 0.02 m; the farthest, (-0.058, 1.279, 0.786) of r03_chassis.front_fender_bolts, is 0.001 m out
PASS triangles: the base is drawn with 82402 triangles (budget 120000)
verify r03: PASS
```

### R07

Exit status 0 for both runs; `verify r07: PASS`.

```text
> blender -b --factory-startup -P ../art/r07/build_r07.py
r07_wheel: 5 cubes, placements: 6
r07_cab: 60 cubes, placements: 1
r07_bed: 54 cubes, placements: 1
r07_chassis: 88 cubes, placements: 1
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:23:18 | INFO: Starting glTF 2.0 export
22:23:18 | INFO: Extracting primitive: r07_wheel.cell_0_0_1
22:23:18 | INFO: Primitives created: 6
22:23:18 | INFO: Extracting primitive: r07_wheel.cell_0_1_0
22:23:18 | INFO: Primitives created: 6
22:23:18 | INFO: Extracting primitive: r07_wheel.cell_0_1_1
22:23:18 | INFO: Primitives created: 5
22:23:18 | INFO: Extracting primitive: r07_wheel.cell_0_1_2
22:23:18 | INFO: Primitives created: 6
22:23:18 | INFO: Extracting primitive: r07_wheel.cell_0_2_1
22:23:18 | INFO: Primitives created: 6
22:23:18 | INFO: Finished glTF 2.0 export in 0.09299707412719727 s

r07_wheel: 5 pieces for 5 cubes, 9324 triangles, 0 triangles dropped
22:23:30 | INFO: Starting glTF 2.0 export
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_0_0
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_0_1
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_0_2
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_0_3
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_0_4
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_1_0
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_1_1
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_1_2
22:23:30 | INFO: Primitives created: 7
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_1_3
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_1_4
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_2_0
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_2_1
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_2_2
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_2_3
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_0_2_4
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_0_0
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_0_1
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_0_2
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_0_3
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_0_4
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_1_0
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_1_1
22:23:30 | INFO: Primitives created: 1
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_1_2
22:23:30 | INFO: Primitives created: 1
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_1_3
22:23:30 | INFO: Primitives created: 1
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_1_4
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_2_0
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_2_1
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_2_2
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_2_3
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_1_2_4
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_0_0
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_0_1
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_0_2
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_0_3
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_0_4
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_1_0
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_1_1
22:23:30 | INFO: Primitives created: 1
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_1_2
22:23:30 | INFO: Primitives created: 1
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_1_3
22:23:30 | INFO: Primitives created: 1
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_1_4
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_2_0
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_2_1
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_2_2
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_2_3
22:23:30 | INFO: Primitives created: 2
22:23:30 | INFO: Extracting primitive: r07_cab.cell_2_2_4
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_0_0
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_0_1
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_0_2
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_0_3
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_0_4
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_1_0
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_1_1
22:23:30 | INFO: Primitives created: 6
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_1_2
22:23:30 | INFO: Primitives created: 7
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_1_3
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_1_4
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_2_0
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_2_1
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_2_2
22:23:30 | INFO: Primitives created: 5
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_2_3
22:23:30 | INFO: Primitives created: 3
22:23:30 | INFO: Extracting primitive: r07_cab.cell_3_2_4
22:23:30 | INFO: Primitives created: 4
22:23:30 | INFO: Finished glTF 2.0 export in 0.3629035949707031 s

r07_cab: 60 pieces for 60 cubes, 9778 triangles, 0 triangles dropped
22:23:37 | INFO: Starting glTF 2.0 export
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_0
22:23:37 | INFO: Primitives created: 6
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_1
22:23:37 | INFO: Primitives created: 5
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_2
22:23:37 | INFO: Primitives created: 5
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_3
22:23:37 | INFO: Primitives created: 5
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_4
22:23:37 | INFO: Primitives created: 5
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_5
22:23:37 | INFO: Primitives created: 5
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_6
22:23:37 | INFO: Primitives created: 5
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_7
22:23:37 | INFO: Primitives created: 5
22:23:37 | INFO: Extracting primitive: r07_bed.cell_0_0_8
22:23:37 | INFO: Primitives created: 6
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_0
22:23:38 | INFO: Primitives created: 4
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_1
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_2
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_3
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_4
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_5
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_6
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_7
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_1_0_8
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_0
22:23:38 | INFO: Primitives created: 4
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_1
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_2
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_3
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_4
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_5
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_6
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_7
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_2_0_8
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_0
22:23:38 | INFO: Primitives created: 4
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_1
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_2
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_3
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_4
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_5
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_6
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_7
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_3_0_8
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_0
22:23:38 | INFO: Primitives created: 4
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_1
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_2
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_3
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_4
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_5
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_6
22:23:38 | INFO: Primitives created: 3
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_7
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_4_0_8
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_0
22:23:38 | INFO: Primitives created: 6
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_1
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_2
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_3
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_4
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_5
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_6
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_7
22:23:38 | INFO: Primitives created: 5
22:23:38 | INFO: Extracting primitive: r07_bed.cell_5_0_8
22:23:38 | INFO: Primitives created: 6
22:23:38 | INFO: Finished glTF 2.0 export in 0.3230130672454834 s

r07_bed: 54 pieces for 54 cubes, 14746 triangles, 0 triangles dropped
22:23:49 | INFO: Starting glTF 2.0 export
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_0_0
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_0_4
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_0_5
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_0_6
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_0_13
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_1_0
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_1_4
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_1_5
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_1_6
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_0_1_13
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_0_0
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_0_4
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_0_5
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_0_6
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_0_13
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_1_0
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_1_4
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_1_5
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_1_6
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_1_1_13
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_0
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_1
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_2
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_3
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_6
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_7
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_8
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_9
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_10
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_11
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_12
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_0_13
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_0
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_1
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_2
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_3
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_6
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_7
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_8
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_9
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_10
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_11
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_12
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_2_1_13
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_0
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_1
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_2
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_3
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_6
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_7
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_8
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_9
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_10
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_11
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_12
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_0_13
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_0
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_1
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_2
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_3
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_6
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_7
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_8
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_9
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_10
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_11
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_12
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_3_1_13
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_0_0
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_0_4
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_0_5
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_0_6
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_0_13
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_1_0
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_1_4
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_1_5
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_1_6
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_4_1_13
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_0_0
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_0_4
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_0_5
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_0_6
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_0_13
22:23:49 | INFO: Primitives created: 5
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_1_0
22:23:49 | INFO: Primitives created: 2
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_1_4
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_1_5
22:23:49 | INFO: Primitives created: 6
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_1_6
22:23:49 | INFO: Primitives created: 4
22:23:49 | INFO: Extracting primitive: r07_chassis.cell_5_1_13
22:23:49 | INFO: Primitives created: 3
22:23:49 | INFO: Finished glTF 2.0 export in 0.4767599105834961 s

r07_chassis: 88 pieces for 88 cubes, 24376 triangles, 0 triangles dropped
wrote projects\scrap-arena\art\r07\r07_layout.json
saved projects\scrap-arena\art\r07\r07.blend
r07_wheel: {'cubes': 5, 'pieces': 5, 'triangles': 9324, 'dropped_triangles': 0}
r07_cab: {'cubes': 60, 'pieces': 60, 'triangles': 9778, 'dropped_triangles': 0}
r07_bed: {'cubes': 54, 'pieces': 54, 'triangles': 14746, 'dropped_triangles': 0}
r07_chassis: {'cubes': 88, 'pieces': 88, 'triangles': 24376, 'dropped_triangles': 0}
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r07/r07_layout.json ../art/r07/r07.blend
00:01.234  blend            | Read blend: "projects\scrap-arena\art\r07\r07.blend"
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
PASS r07_wheel: r07_wheel.glb has one piece per cube (cubes: 5)
PASS r07_cab: r07_cab.glb has one piece per cube (cubes: 60)
PASS r07_bed: r07_bed.glb has one piece per cube (cubes: 54)
PASS r07_chassis: r07_chassis.glb has one piece per cube (cubes: 88)
PASS cubes: no cube belongs to two types (cubes placed: 232)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, -3) facing (0, 0, -1), on the core cells
PASS r07_wheel: 0 of the 9324 triangles cut are dropped (0.00%, limit 1%)
PASS r07_cab: 0 of the 9778 triangles cut are dropped (0.00%, limit 1%)
PASS r07_bed: 0 of the 14746 triangles cut are dropped (0.00%, limit 1%)
PASS r07_chassis: 0 of the 24376 triangles cut are dropped (0.00%, limit 1%)
PASS port r07_cab/roof: 0.000 m from a solid surface of r07_cab (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_chassis/front: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/left: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/right: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/rear: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS r07_wheel: no anchors to measure
PASS r07_cab: 22 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_bed: 40 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_chassis: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS anchor seats on own type: r07_cab: the seat probes of its 22 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r07_bed: the seat probes of its 40 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r07_chassis: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 8)
PASS occupancy present: r07_wheel: 1 shape (wheel 32 points)
PASS occupancy present: r07_cab: 7 shapes (cab 10 points, flare_left 8 points, mirror_left 14 points, flare_right 8 points, mirror_right 14 points, exhaust 8 points, intake 8 points)
PASS occupancy present: r07_bed: 2 shapes (bed 8 points, headboard 8 points)
PASS occupancy present: r07_chassis: 4 shapes (frame 8 points, front_bumper 12 points, tool_boxes 8 points, rear_end 16 points)
PASS occupancy contains: r07_wheel: the 2200 vertices of its 16 parts lie inside its 1 hull within 0.02 m; the farthest, (-0.098, 0.162, 1.131) of r07_wheel.tread, is 0.001 m out
PASS occupancy contains: r07_cab: the 1906 vertices of its 32 parts lie inside its 7 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r07_bed: the 3696 vertices of its 71 parts lie inside its 2 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r07_chassis: the 6328 vertices of its 75 parts lie inside its 4 hulls within 0.02 m; none lies outside them
PASS triangles: the base is drawn with 104844 triangles (budget 120000)
verify r07: PASS
```

### M04

Exit status 0 for both runs; `m04 leg checks: PASS` and `verify m04: PASS`.

```text
> blender -b --factory-startup -P ../art/m04/build_m04.py
m04_torso: 44 cubes, placements: 1
m04_thigh_l: 3 cubes, placements: 1
m04_shin_l: 4 cubes, placements: 1
m04_foot_l: 4 cubes, placements: 1
m04_thigh_r: 3 cubes, placements: 1
m04_shin_r: 4 cubes, placements: 1
m04_foot_r: 4 cubes, placements: 1
m04_torso: anchors left out in keep-clear volumes: face_1_0_1_-x, face_2_0_1_+x, edge_0_1_1_-x-y, edge_1_0_1_-x-y, edge_1_0_1_-x-z, corner_1_0_1_-x-y-z, edge_2_0_1_+x-y, edge_2_0_1_+x-z, corner_2_0_1_+x-y-z, edge_3_1_1_+x-y
INFO Draco is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_draco_bridge.dll
INFO MeshOptimizer is available, use library at C:\Program Files\Blender Foundation\Blender 5.3\blender.shared\bf_intern_meshopt_bridge.dll
22:24:18 | INFO: Starting glTF 2.0 export
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_1_0
22:24:18 | INFO: Primitives created: 8
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_1_1
22:24:18 | INFO: Primitives created: 4
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_1_2
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_1_3
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_2_0
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_2_1
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_2_2
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_2_3
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_3_0
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_3_1
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_3_2
22:24:18 | INFO: Primitives created: 4
22:24:18 | INFO: Extracting primitive: m04_torso.cell_0_3_3
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_0_1
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_0_2
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_1_0
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_1_3
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_2_0
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_2_3
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_3_0
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_3_1
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_3_2
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Extracting primitive: m04_torso.cell_1_3_3
22:24:18 | INFO: Primitives created: 4
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_0_1
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_0_2
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_1_0
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_1_3
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_2_0
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_2_3
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_3_0
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_3_1
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_3_2
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Extracting primitive: m04_torso.cell_2_3_3
22:24:18 | INFO: Primitives created: 4
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_1_0
22:24:18 | INFO: Primitives created: 8
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_1_1
22:24:18 | INFO: Primitives created: 4
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_1_2
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_1_3
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_2_0
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_2_1
22:24:18 | INFO: Primitives created: 7
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_2_2
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_2_3
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_3_0
22:24:18 | INFO: Primitives created: 5
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_3_1
22:24:18 | INFO: Primitives created: 6
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_3_2
22:24:18 | INFO: Primitives created: 4
22:24:18 | INFO: Extracting primitive: m04_torso.cell_3_3_3
22:24:18 | INFO: Primitives created: 3
22:24:18 | INFO: Finished glTF 2.0 export in 0.31241559982299805 s

m04_torso: 44 pieces for 44 cubes, 16942 triangles, 0 triangles dropped
22:24:19 | INFO: Starting glTF 2.0 export
22:24:19 | INFO: Extracting primitive: m04_thigh_l.cell_0_0_0
22:24:19 | INFO: Primitives created: 4
22:24:19 | INFO: Extracting primitive: m04_thigh_l.cell_0_0_1
22:24:19 | INFO: Primitives created: 4
22:24:19 | INFO: Extracting primitive: m04_thigh_l.cell_0_1_0
22:24:19 | INFO: Primitives created: 4
22:24:19 | INFO: Finished glTF 2.0 export in 0.029113292694091797 s

m04_thigh_l: 3 pieces for 3 cubes, 2076 triangles, 0 triangles dropped
22:24:20 | INFO: Starting glTF 2.0 export
22:24:20 | INFO: Extracting primitive: m04_shin_l.cell_0_0_0
22:24:20 | INFO: Primitives created: 4
22:24:20 | INFO: Extracting primitive: m04_shin_l.cell_0_1_0
22:24:20 | INFO: Primitives created: 4
22:24:20 | INFO: Extracting primitive: m04_shin_l.cell_0_1_1
22:24:20 | INFO: Primitives created: 4
22:24:20 | INFO: Extracting primitive: m04_shin_l.cell_0_2_1
22:24:20 | INFO: Primitives created: 4
22:24:20 | INFO: Finished glTF 2.0 export in 0.040137290954589844 s

m04_shin_l: 4 pieces for 4 cubes, 2490 triangles, 0 triangles dropped
22:24:21 | INFO: Starting glTF 2.0 export
22:24:21 | INFO: Extracting primitive: m04_foot_l.cell_0_0_0
22:24:21 | INFO: Primitives created: 2
22:24:21 | INFO: Extracting primitive: m04_foot_l.cell_0_0_1
22:24:21 | INFO: Primitives created: 5
22:24:21 | INFO: Extracting primitive: m04_foot_l.cell_0_0_2
22:24:21 | INFO: Primitives created: 5
22:24:21 | INFO: Extracting primitive: m04_foot_l.cell_0_0_3
22:24:21 | INFO: Primitives created: 4
22:24:21 | INFO: Finished glTF 2.0 export in 0.037901878356933594 s

m04_foot_l: 4 pieces for 4 cubes, 2466 triangles, 0 triangles dropped
22:24:22 | INFO: Starting glTF 2.0 export
22:24:22 | INFO: Extracting primitive: m04_thigh_r.cell_0_0_0
22:24:22 | INFO: Primitives created: 4
22:24:22 | INFO: Extracting primitive: m04_thigh_r.cell_0_0_1
22:24:22 | INFO: Primitives created: 4
22:24:22 | INFO: Extracting primitive: m04_thigh_r.cell_0_1_0
22:24:22 | INFO: Primitives created: 4
22:24:22 | INFO: Finished glTF 2.0 export in 0.031040191650390625 s

m04_thigh_r: 3 pieces for 3 cubes, 2072 triangles, 0 triangles dropped
22:24:24 | INFO: Starting glTF 2.0 export
22:24:24 | INFO: Extracting primitive: m04_shin_r.cell_0_0_0
22:24:24 | INFO: Primitives created: 4
22:24:24 | INFO: Extracting primitive: m04_shin_r.cell_0_1_0
22:24:24 | INFO: Primitives created: 4
22:24:24 | INFO: Extracting primitive: m04_shin_r.cell_0_1_1
22:24:24 | INFO: Primitives created: 4
22:24:24 | INFO: Extracting primitive: m04_shin_r.cell_0_2_1
22:24:24 | INFO: Primitives created: 4
22:24:24 | INFO: Finished glTF 2.0 export in 0.04195713996887207 s

m04_shin_r: 4 pieces for 4 cubes, 2488 triangles, 0 triangles dropped
22:24:25 | INFO: Starting glTF 2.0 export
22:24:25 | INFO: Extracting primitive: m04_foot_r.cell_0_0_0
22:24:25 | INFO: Primitives created: 2
22:24:25 | INFO: Extracting primitive: m04_foot_r.cell_0_0_1
22:24:25 | INFO: Primitives created: 5
22:24:25 | INFO: Extracting primitive: m04_foot_r.cell_0_0_2
22:24:25 | INFO: Primitives created: 5
22:24:25 | INFO: Extracting primitive: m04_foot_r.cell_0_0_3
22:24:25 | INFO: Primitives created: 4
22:24:25 | INFO: Finished glTF 2.0 export in 0.03793454170227051 s

m04_foot_r: 4 pieces for 4 cubes, 2460 triangles, 0 triangles dropped
wrote projects\scrap-arena\art\m04\m04_layout.json
saved projects\scrap-arena\art\m04\m04.blend
m04_torso: {'cubes': 44, 'pieces': 44, 'triangles': 16942, 'dropped_triangles': 0}
m04_thigh_l: {'cubes': 3, 'pieces': 3, 'triangles': 2076, 'dropped_triangles': 0}
m04_shin_l: {'cubes': 4, 'pieces': 4, 'triangles': 2490, 'dropped_triangles': 0}
m04_foot_l: {'cubes': 4, 'pieces': 4, 'triangles': 2466, 'dropped_triangles': 0}
m04_thigh_r: {'cubes': 3, 'pieces': 3, 'triangles': 2072, 'dropped_triangles': 0}
m04_shin_r: {'cubes': 4, 'pieces': 4, 'triangles': 2488, 'dropped_triangles': 0}
m04_foot_r: {'cubes': 4, 'pieces': 4, 'triangles': 2460, 'dropped_triangles': 0}
PASS pivot m04_thigh_l: hip at (-0.750, 2.750, 0.250), axis (1.000, 0.000, 0.000), -35..+35 degrees (at least -35..+35)
PASS pivot m04_shin_l: knee at (-0.750, 1.750, 0.750), axis (1.000, 0.000, 0.000), -15..+45 degrees (a range of at least 60, positive bending back)
PASS pivot m04_foot_l: ankle at (-0.750, 0.320, 0.250), axis (1.000, 0.000, 0.000), -25..+25 degrees (a range of at least 40)
PASS pivot m04_thigh_r: hip at (0.750, 2.750, 0.250), axis (1.000, 0.000, 0.000), -35..+35 degrees (at least -35..+35)
PASS pivot m04_shin_r: knee at (0.750, 1.750, 0.750), axis (1.000, 0.000, 0.000), -15..+45 degrees (a range of at least 60, positive bending back)
PASS pivot m04_foot_r: ankle at (0.750, 0.320, 0.250), axis (1.000, 0.000, 0.000), -25..+25 degrees (a range of at least 40)
PASS pivot hip: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS pivot knee: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS pivot ankle: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS mirror: every m04_*_r part is its m04_*_l part mirrored across x = 0 (largest difference 0.0000005 m, at thigh.thigh_plate, over 2094 vertices of the evaluated meshes; unmatched parts []); the right cubes mirror the left ones: True
PASS soles m04_foot_l: in the neutral pose the foot's lowest point is at y +0.0000, the bottoms of heel_spur +0.0000, sole +0.0000, toes +0.0000 (limit 0.02 of y = 0)
PASS soles m04_foot_r: in the neutral pose the foot's lowest point is at y +0.0000, the bottoms of heel_spur +0.0000, sole +0.0000, toes +0.0000 (limit 0.02 of y = 0)
PASS same bend m04_shin_l at knee +22.5: with the foot planted the knee moves +0.509 m along z (backwards); it stands 0.739 m behind the hip-ankle line (0.500 m neutral); the toes point (-0.151, 0.087, -0.985) from the ankle ((-0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_l at knee +45: with the foot planted the knee moves +0.865 m along z (backwards); it stands 1.022 m behind the hip-ankle line (0.500 m neutral); the toes point (-0.151, 0.457, -0.876) from the ankle ((-0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_r at knee +22.5: with the foot planted the knee moves +0.509 m along z (backwards); it stands 0.739 m behind the hip-ankle line (0.500 m neutral); the toes point (0.151, 0.087, -0.985) from the ankle ((0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_r at knee +45: with the foot planted the knee moves +0.865 m along z (backwards); it stands 1.022 m behind the hip-ankle line (0.500 m neutral); the toes point (0.151, 0.457, -0.876) from the ankle ((0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend: the right leg bends as the left at each knee angle checked (largest difference 0.0000002)
PASS clearance left hip at -35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance left hip at +35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance left knee at -15: the shin, foot stay out of the torso's cubes (least distance 0.602 m)
PASS clearance left knee at +45: the shin, foot stay out of the torso's cubes (least distance 0.601 m)
PASS clearance left ankle at -25: the foot stays out of the torso's cubes (least distance 2.030 m)
PASS clearance left ankle at +25: the foot stays out of the torso's cubes (least distance 1.953 m)
PASS clearance right hip at -35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance right hip at +35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance right knee at -15: the shin, foot stay out of the torso's cubes (least distance 0.602 m)
PASS clearance right knee at +45: the shin, foot stay out of the torso's cubes (least distance 0.601 m)
PASS clearance right ankle at -25: the foot stays out of the torso's cubes (least distance 2.030 m)
PASS clearance right ankle at +25: the foot stays out of the torso's cubes (least distance 1.953 m)
PASS seat left hip at -35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at -35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left hip at +0: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at +0: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left hip at +35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at +35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left knee at -15: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at -15: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left knee at +0: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at +0: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left knee at +45: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at +45: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left ankle at -25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at -25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat left ankle at +0: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at +0: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat left ankle at +25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at +25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right hip at -35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at -35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right hip at +0: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at +0: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right hip at +35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at +35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right knee at -15: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at -15: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right knee at +0: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at +0: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right knee at +45: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at +45: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right ankle at -25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at -25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right ankle at +0: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at +0: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right ankle at +25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at +25: no part of the foot passes through the shin beyond the ankle's hardware
PASS keep-clear leg_left: centre (-0.762, 1.506, 0.288), size (0.745, 2.968, 3.814); the thigh's and shin's hull points at every 2.5 degrees of hip and knee (789525 points) lie inside it, the nearest 0.020 m from its faces
PASS keep-clear leg_right: centre (0.763, 1.506, 0.288), size (0.745, 2.968, 3.814); the thigh's and shin's hull points at every 2.5 degrees of hip and knee (789525 points) lie inside it, the nearest 0.020 m from its faces
m04 leg checks: PASS
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/m04/m04_layout.json ../art/m04/m04.blend
00:01.141  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
PASS m04_torso: m04_torso.glb has one piece per cube (cubes: 44)
PASS m04_thigh_l: m04_thigh_l.glb has one piece per cube (cubes: 3)
PASS m04_shin_l: m04_shin_l.glb has one piece per cube (cubes: 4)
PASS m04_foot_l: m04_foot_l.glb has one piece per cube (cubes: 4)
PASS m04_thigh_r: m04_thigh_r.glb has one piece per cube (cubes: 3)
PASS m04_shin_r: m04_shin_r.glb has one piece per cube (cubes: 4)
PASS m04_foot_r: m04_foot_r.glb has one piece per cube (cubes: 4)
PASS cubes: no cube belongs to two types (cubes placed: 66)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 6, -1) facing (0, 0, -1), on the core cells
PASS m04_torso: 0 of the 16942 triangles cut are dropped (0.00%, limit 1%)
PASS m04_thigh_l: 0 of the 2076 triangles cut are dropped (0.00%, limit 1%)
PASS m04_shin_l: 0 of the 2490 triangles cut are dropped (0.00%, limit 1%)
PASS m04_foot_l: 0 of the 2466 triangles cut are dropped (0.00%, limit 1%)
PASS m04_thigh_r: 0 of the 2072 triangles cut are dropped (0.00%, limit 1%)
PASS m04_shin_r: 0 of the 2488 triangles cut are dropped (0.00%, limit 1%)
PASS m04_foot_r: 0 of the 2460 triangles cut are dropped (0.00%, limit 1%)
PASS port m04_torso/chest: 0.000 m from a solid surface of m04_torso (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/back: 0.000 m from a solid surface of m04_torso (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/top: 0.000 m from a solid surface of m04_torso (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port m04_torso/shoulder_left: 0.000 m from a solid surface of m04_torso (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/hip_left: 0.000 m from a solid surface of m04_torso (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/shoulder_right: 0.000 m from a solid surface of m04_torso (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/hip_right: 0.000 m from a solid surface of m04_torso (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS m04_torso: 62 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS m04_thigh_l: no anchors to measure
PASS m04_shin_l: no anchors to measure
PASS m04_foot_l: no anchors to measure
PASS m04_thigh_r: no anchors to measure
PASS m04_shin_r: no anchors to measure
PASS m04_foot_r: no anchors to measure
PASS anchor seats on own type: m04_torso: the seat probes of its 62 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 2)
PASS occupancy present: m04_torso: 8 shapes (tub 8 points, brow 8 points, pelvis 8 points, shoulder_left 8 points, hip_plate_left 26 points, shoulder_right 8 points, hip_plate_right 26 points, back 16 points)
PASS occupancy present: m04_thigh_l: 2 shapes (thigh 38 points, hip_pin 32 points)
PASS occupancy present: m04_shin_l: 2 shapes (shin 40 points, knee_pin 32 points)
PASS occupancy present: m04_foot_l: 3 shapes (ankle 22 points, ankle_pin 32 points, sole 14 points)
PASS occupancy present: m04_thigh_r: 2 shapes (thigh 38 points, hip_pin 32 points)
PASS occupancy present: m04_shin_r: 2 shapes (shin 40 points, knee_pin 32 points)
PASS occupancy present: m04_foot_r: 3 shapes (ankle 22 points, ankle_pin 32 points, sole 14 points)
PASS occupancy contains: m04_torso: the 4412 vertices of its 67 parts lie inside its 8 hulls within 0.02 m; the farthest, (-0.063, 0.103, 1.452) of m04_torso.hip_plates, is 0.000 m out
PASS occupancy contains: m04_thigh_l: the 676 vertices of its 9 parts lie inside its 2 hulls within 0.02 m; the farthest, (-0.011, -0.429, 0.839) of m04_thigh_l.knee_tines, is 0.000 m out
PASS occupancy contains: m04_shin_l: the 668 vertices of its 8 parts lie inside its 2 hulls within 0.02 m; the farthest, (0.55, 0.155, 0.539) of m04_shin_l.ankle_tines, is 0.000 m out
PASS occupancy contains: m04_foot_l: the 750 vertices of its 10 parts lie inside its 3 hulls within 0.02 m; the farthest, (0.495, 0.352, 1.388) of m04_foot_l.ankle_lug, is 0.000 m out
PASS occupancy contains: m04_thigh_r: the 676 vertices of its 9 parts lie inside its 2 hulls within 0.02 m; the farthest, (-0.05, 0.347, 0.666) of m04_thigh_r.knee_tines, is 0.000 m out
PASS occupancy contains: m04_shin_r: the 668 vertices of its 8 parts lie inside its 2 hulls within 0.02 m; the farthest, (-0.05, 0.155, 0.539) of m04_shin_r.ankle_tines, is 0.000 m out
PASS occupancy contains: m04_foot_r: the 750 vertices of its 10 parts lie inside its 3 hulls within 0.02 m; the farthest, (0.005, 0.352, 1.388) of m04_foot_r.ankle_lug, is 0.000 m out
PASS triangles: the base is drawn with 30994 triangles (budget 120000)
verify m04: PASS
```

### What changed in the layouts

`<scratch>/t4b/layout_diff.py` compares a layout at `HEAD` with the working
copy, key by key; it takes the layout's path in the repository, for git, and
its path from where it runs. Run from `projects/scrap-arena`. R03's and
M04's layouts
only gain `occupancy`. R07's also lose the four cab anchors of ruling 1. No
keep-clear volume, port, pivot or other anchor changed.

```text
> python -I <scratch>/t4b/layout_diff.py projects/scrap-arena/art/r03/r03_layout.json art/r03/r03_layout.json
added /types/r03_cage/occupancy
added /types/r03_chassis/occupancy
added /types/r03_engine/occupancy
added /types/r03_wheel/occupancy
layout diff done
> python -I <scratch>/t4b/layout_diff.py projects/scrap-arena/art/r07/r07_layout.json art/r07/r07_layout.json
added /types/r07_bed/occupancy
removed /types/r07_cab/anchors[face_0_1_4_+z]: {"id": "face_0_1_4_+z", "kind": "face", "cell": [0, 1, 4], "faces": [[0.0, 0.0, 1.0]], "offset": 0.048, "p": [0.25, 0.75, 2.5], "n": [0.0, 0.0, 1.0], "u": [0.0, 1.0, 0.0]}
removed /types/r07_cab/anchors[face_1_1_4_+z]: {"id": "face_1_1_4_+z", "kind": "face", "cell": [1, 1, 4], "faces": [[0.0, 0.0, 1.0]], "offset": 0.048, "p": [0.75, 0.75, 2.5], "n": [0.0, 0.0, 1.0], "u": [0.0, 1.0, 0.0]}
removed /types/r07_cab/anchors[face_2_1_4_+z]: {"id": "face_2_1_4_+z", "kind": "face", "cell": [2, 1, 4], "faces": [[0.0, 0.0, 1.0]], "offset": 0.048, "p": [1.25, 0.75, 2.5], "n": [0.0, 0.0, 1.0], "u": [0.0, 1.0, 0.0]}
removed /types/r07_cab/anchors[face_3_1_4_+z]: {"id": "face_3_1_4_+z", "kind": "face", "cell": [3, 1, 4], "faces": [[0.0, 0.0, 1.0]], "offset": 0.048, "p": [1.75, 0.75, 2.5], "n": [0.0, 0.0, 1.0], "u": [0.0, 1.0, 0.0]}
added /types/r07_cab/occupancy
added /types/r07_chassis/occupancy
added /types/r07_wheel/occupancy
layout diff done
> python -I <scratch>/t4b/layout_diff.py projects/scrap-arena/art/m04/m04_layout.json art/m04/m04_layout.json
added /types/m04_foot_l/occupancy
added /types/m04_foot_r/occupancy
added /types/m04_shin_l/occupancy
added /types/m04_shin_r/occupancy
added /types/m04_thigh_l/occupancy
added /types/m04_thigh_r/occupancy
added /types/m04_torso/occupancy
layout diff done
```

## The controller's rulings

### Ruling 1: anchors seat on their own type

- **The rule:** a skin anchor is a place to seat a piece. A piece seated on
  another module would lose its rest when that module comes off, so an
  anchor's seat must be on its own type. The probe is the anchor's own: for
  face and roof anchors the centre ray from `p + n * 0.30`, reaching 0.75 m;
  for edge and corner anchors their own ray, unlimited; for hangers a reach
  of 0.75 m. The first part the probe meets must belong to the anchor's
  type, at every placement of that type.
- **Generation:** the anchor generators keep only the anchors whose probe
  first meets their own type (`attachments.seat_types`).
- **The check:** `anchor seats on own type` in `verify_base`, with the
  fixture case `anchor_on_peg` in the test, which it fails (see Step 1's
  runs).
- **R07's four cab anchors:** `r07_cab`'s rear face anchors
  `face_0_1_4_+z` to `face_3_1_4_+z` (p z 2.5, offset 0.048) seated on the
  bed's headboard. Under the rule they are **not generated**: their centre
  ray meets the headboard before any part of the cab. The generator keeps or
  drops an anchor at its grid cell; it does not move one, so dropping them
  is what its rules give. "What changed in the layouts" shows exactly these
  four removed, and no other anchor of any base changed.

The final verify passes the check on all three bases. Verify on R07's data
at `HEAD` fails it on exactly those four, and fails `occupancy present` and
`occupancy contains` for every type, which that data predates. Exit
status 1. The copies are `HEAD`'s (run from `projects/scrap-arena`):

```text
> git show HEAD:projects/scrap-arena/art/r07/r07.blend | cmp - <scratch>/t4b/head/sa/art/r07/r07.blend && echo "art/r07/r07.blend: HEAD's"
art/r07/r07.blend: HEAD's
> git show HEAD:projects/scrap-arena/art/r07/r07_layout.json | cmp - <scratch>/t4b/head/sa/art/r07/r07_layout.json && echo "art/r07/r07_layout.json: HEAD's"
art/r07/r07_layout.json: HEAD's
> git show HEAD:projects/scrap-arena/game/data/models/r07/r07_bed.glb | cmp - <scratch>/t4b/head/sa/game/data/models/r07/r07_bed.glb && echo "game/data/models/r07/r07_bed.glb: HEAD's"
game/data/models/r07/r07_bed.glb: HEAD's
> git show HEAD:projects/scrap-arena/game/data/models/r07/r07_cab.glb | cmp - <scratch>/t4b/head/sa/game/data/models/r07/r07_cab.glb && echo "game/data/models/r07/r07_cab.glb: HEAD's"
game/data/models/r07/r07_cab.glb: HEAD's
> git show HEAD:projects/scrap-arena/game/data/models/r07/r07_chassis.glb | cmp - <scratch>/t4b/head/sa/game/data/models/r07/r07_chassis.glb && echo "game/data/models/r07/r07_chassis.glb: HEAD's"
game/data/models/r07/r07_chassis.glb: HEAD's
> git show HEAD:projects/scrap-arena/game/data/models/r07/r07_wheel.glb | cmp - <scratch>/t4b/head/sa/game/data/models/r07/r07_wheel.glb && echo "game/data/models/r07/r07_wheel.glb: HEAD's"
game/data/models/r07/r07_wheel.glb: HEAD's
> git show HEAD:projects/scrap-arena/art/r03/r03.blend | cmp - <scratch>/t4b/head/r03.blend && echo "art/r03/r03.blend: HEAD's"
art/r03/r03.blend: HEAD's
```

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- <scratch>/t4b/head/sa/art/r07/r07_layout.json <scratch>/t4b/head/sa/art/r07/r07.blend
00:01.359  blend            | Read blend: "<scratch>\t4b\head\sa\art\r07\r07.blend"
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
PASS r07_wheel: r07_wheel.glb has one piece per cube (cubes: 5)
PASS r07_cab: r07_cab.glb has one piece per cube (cubes: 60)
PASS r07_bed: r07_bed.glb has one piece per cube (cubes: 54)
PASS r07_chassis: r07_chassis.glb has one piece per cube (cubes: 88)
PASS cubes: no cube belongs to two types (cubes placed: 232)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, -3) facing (0, 0, -1), on the core cells
PASS r07_wheel: 0 of the 9324 triangles cut are dropped (0.00%, limit 1%)
PASS r07_cab: 0 of the 9778 triangles cut are dropped (0.00%, limit 1%)
PASS r07_bed: 0 of the 14746 triangles cut are dropped (0.00%, limit 1%)
PASS r07_chassis: 0 of the 24376 triangles cut are dropped (0.00%, limit 1%)
PASS port r07_cab/roof: 0.000 m from a solid surface of r07_cab (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_chassis/front: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/left: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/right: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/rear: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS r07_wheel: no anchors to measure
PASS r07_cab: 26 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_bed: 40 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_chassis: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
FAIL anchor seats on own type: r07_cab: face face_0_1_4_+z seats on r07_bed (r07_bed.headboard); face face_1_1_4_+z seats on r07_bed (r07_bed.headboard); face face_2_1_4_+z seats on r07_bed (r07_bed.headboard); face face_3_1_4_+z seats on r07_bed (r07_bed.headboard)
PASS anchor seats on own type: r07_bed: the seat probes of its 40 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r07_chassis: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 8)
FAIL occupancy present: r07_wheel: no occupancy shape
FAIL occupancy present: r07_cab: no occupancy shape
FAIL occupancy present: r07_bed: no occupancy shape
FAIL occupancy present: r07_chassis: no occupancy shape
FAIL occupancy contains: r07_wheel: no occupancy hull holds its 16 parts
FAIL occupancy contains: r07_cab: no occupancy hull holds its 32 parts
FAIL occupancy contains: r07_bed: no occupancy hull holds its 71 parts
FAIL occupancy contains: r07_chassis: no occupancy hull holds its 75 parts
PASS triangles: the base is drawn with 104844 triangles (budget 120000)
verify r07: FAIL
```

### Ruling 2: R03's floating hub

At `HEAD`, R03's hub and its cap floated 0.034 m off the wheel's dish, and
the brake disc, carrier and spindle 0.069 m off the rim's barrel: the wheel
was three groups. The hub is now a flange of radius 0.135 m over the dish's
hole (radius 0.12 m), centred 0.16 m out from the hub's centre, on a barrel
of radius 0.075 m from the brake disc's outer face. The wheel's glb changes
for this.

`<scratch>/t4b/contact.py` checks which drawn parts touch, at the design
placement: within each module every part is connected to the others by
parts within 0.005 m, and the whole base by parts within 0.010 m. It counts
only drawn parts, not proxies or occupancy shapes.

At `HEAD` (`<scratch>/t4b/head/r03.blend` is `HEAD`'s, see the block in
ruling 1), contact fails:

```text
> blender -b --factory-startup -P <scratch>/t4b/contact.py -- <scratch>/t4b/head/r03.blend r03
00:00.953  blend            | Read blend: "<scratch>\t4b\head\r03.blend"
Warning: Library file, loading empty scene
parts 134
PASS r03_cage: its 19 parts are connected within 0.005 m
PASS r03_chassis: its 47 parts are connected within 0.005 m
PASS r03_engine: its 53 parts are connected within 0.005 m
FAIL r03_wheel: group of 8 from r03_wheel.beadlock_bolts, nearest r03_wheel.dish - r03_wheel.hub 0.0340 m
FAIL r03_wheel: group of 3 from r03_wheel.brake_disc, nearest r03_wheel.carrier - r03_wheel.rim_barrel 0.0689 m
FAIL r03_wheel: group of 4 from r03_wheel.cap, nearest r03_wheel.hub - r03_wheel.dish 0.0340 m
FAIL base: separate group ['r03_cage.braces', 'r03_cage.collars', 'r03_cage.deck_tabs', 'r03_cage.feet', 'r03_cage.hoops_and_rails', 'r03_cage.light_bar', 'r03_cage.light_bar_lamps', 'r03_cage.mount_bolts', 'r03_cage.mount_gussets', 'r03_cage.mount_plate', 'r03_cage.mount_riser', 'r03_cage.port_top_bolts', 'r03_cage.port_top_cross', 'r03_cage.port_top_hub', 'r03_cage.port_top_plate', 'r03_cage.port_top_ring', 'r03_cage.roof_bolts', 'r03_cage.roof_plate', 'r03_cage.roof_ribs', 'r03_chassis.belly_skid', 'r03_chassis.bumper_tubes', 'r03_chassis.cowl', 'r03_chassis.cowl_pad', 'r03_chassis.floor', 'r03_chassis.front_arms', 'r03_chassis.front_damper_shafts', 'r03_chassis.front_dampers', 'r03_chassis.front_fender_bolts', 'r03_chassis.front_fender_lips', 'r03_chassis.front_fenders', 'r03_chassis.front_springs', 'r03_chassis.front_suspension_brackets', 'r03_chassis.headlight_housings', 'r03_chassis.headlights', 'r03_chassis.hood', 'r03_chassis.hood_louvres', 'r03_chassis.hood_pins', 'r03_chassis.hood_stripes', 'r03_chassis.nerf_bars', 'r03_chassis.nose_skid', 'r03_chassis.nose_tub', 'r03_chassis.pod_armour', 'r03_chassis.pod_bolts', 'r03_chassis.pod_numbers', 'r03_chassis.pod_stripes', 'r03_chassis.pod_treads', 'r03_chassis.port_front_bolts', 'r03_chassis.port_front_cross', 'r03_chassis.port_front_hub', 'r03_chassis.port_front_plate', 'r03_chassis.port_front_ring', 'r03_chassis.port_left_bolts', 'r03_chassis.port_left_cross', 'r03_chassis.port_left_hub', 'r03_chassis.port_left_plate', 'r03_chassis.port_left_ring', 'r03_chassis.port_right_bolts', 'r03_chassis.port_right_cross', 'r03_chassis.port_right_hub', 'r03_chassis.port_right_plate', 'r03_chassis.port_right_ring', 'r03_chassis.push_plate', 'r03_chassis.push_plate_bolts', 'r03_chassis.push_plate_brackets', 'r03_chassis.side_pods', 'r03_chassis.tie_rods', 'r03_engine.air_filter_lids', 'r03_engine.air_filters', 'r03_engine.alternator_and_pulleys', 'r03_engine.alternator_stand', 'r03_engine.carburettors', 'r03_engine.crankcase', 'r03_engine.cylinder_fins', 'r03_engine.cylinder_heads', 'r03_engine.cylinder_tins', 'r03_engine.cylinders', 'r03_engine.deck', 'r03_engine.deck_bolts', 'r03_engine.deck_brackets', 'r03_engine.deck_rail', 'r03_engine.deck_ribs', 'r03_engine.drive_shafts', 'r03_engine.exhaust_pipes', 'r03_engine.fan_belt', 'r03_engine.fan_shroud', 'r03_engine.firewall', 'r03_engine.firewall_bolts', 'r03_engine.firewall_stiffeners', 'r03_engine.intake_pipes', 'r03_engine.lower_rails', 'r03_engine.muffler', 'r03_engine.port_rear_bolts', 'r03_engine.port_rear_cross', 'r03_engine.port_rear_hub', 'r03_engine.port_rear_plate', 'r03_engine.port_rear_ring', 'r03_engine.pushrod_tubes', 'r03_engine.rear_damper_shafts', 'r03_engine.rear_dampers', 'r03_engine.rear_fender_bolts', 'r03_engine.rear_fender_lips', 'r03_engine.rear_fender_stays', 'r03_engine.rear_fender_walls', 'r03_engine.rear_fenders', 'r03_engine.rear_frame', 'r03_engine.rear_links', 'r03_engine.rear_plate', 'r03_engine.rear_plate_bolts', 'r03_engine.rear_plate_brackets', 'r03_engine.rear_springs', 'r03_engine.rear_suspension_tabs', 'r03_engine.shaft_boots', 'r03_engine.tail_light_housings', 'r03_engine.tail_lights', 'r03_engine.tailpipe_tips', 'r03_engine.transaxle', 'r03_engine.transaxle_mounts', 'r03_engine.valve_cover_clips', 'r03_engine.valve_covers', 'r03_wheel.brake_disc', 'r03_wheel.carrier', 'r03_wheel.spindle']
FAIL base: separate group ['r03_wheel.beadlock_bolts', 'r03_wheel.beadlock_ring', 'r03_wheel.dish', 'r03_wheel.dish_ribs', 'r03_wheel.rim_barrel', 'r03_wheel.tread', 'r03_wheel.tyre', 'r03_wheel.valve']
FAIL base: separate group ['r03_wheel.cap', 'r03_wheel.cap_nut', 'r03_wheel.hub', 'r03_wheel.lug_nuts']
seam r03_cage.deck_tabs - r03_engine.deck_brackets 0.0060 m
seam r03_chassis.front_arms - r03_wheel.carrier 0.0070 m
seam r03_chassis.tie_rods - r03_wheel.carrier 0.0070 m
seam r03_cage.feet - r03_chassis.side_pods 0.0075 m
contact r03: FAIL
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

On the final build it passes:

```text
> blender -b --factory-startup -P <scratch>/t4b/contact.py -- ../art/r03/r03.blend r03
00:00.938  blend            | Read blend: "projects\scrap-arena\art\r03\r03.blend"
Warning: Library file, loading empty scene
parts 135
PASS r03_cage: its 19 parts are connected within 0.005 m
PASS r03_chassis: its 47 parts are connected within 0.005 m
PASS r03_engine: its 53 parts are connected within 0.005 m
PASS r03_wheel: its 16 parts are connected within 0.005 m
PASS base: all 135 parts are connected within 0.01 m
seam r03_cage.deck_tabs - r03_engine.deck_brackets 0.0060 m
seam r03_chassis.front_arms - r03_wheel.carrier 0.0070 m
seam r03_chassis.tie_rods - r03_wheel.carrier 0.0070 m
seam r03_cage.feet - r03_chassis.side_pods 0.0075 m
contact r03: PASS
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

The linkage motion check of R03's fix round 1 (`m2-bases-2.md`; this copy
prints whole lists where that one printed the first three) moves
each wheel through steer ±34° (front only) and travel ±0.15 m. It passes:
the worst end gap is 0.015 m (limit 0.03), no fixed linkage enters the tyre,
and the only surface crossings are those accepted at that fix round,
`front_arms` × `carrier` and `tie_rods` × `carrier`. The hub barrel crosses
nothing.

```text
> blender -b --factory-startup -P <scratch>/t4b/linkage_motion.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
00:00.969  blend            | Read blend: "projects\scrap-arena\art\r03\r03.blend"
Warning: Library file, loading empty scene
end gaps (m), per wheel and pose:
  front left steer -34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.012 tie_rods@(0.50,-0.09) 0.015
  front left steer -34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.000
  front left steer -34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.015
  front left steer +0 rise -0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,+0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front left steer +0 rise +0.00: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,+0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front left steer +0 rise +0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,+0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front left steer +34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.012 tie_rods@(0.50,-0.09) 0.014
  front left steer +34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  front left steer +34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  rear left steer +0 rise -0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.42,+0.00) 0.007 rear_links@(0.58,+0.00) 0.012
  rear left steer +0 rise +0.00: drive_shafts@(0.50,+0.00) 0.011 shaft_boots@(0.50,+0.00) 0.011 rear_links@(0.42,+0.00) 0.007 rear_links@(0.58,+0.00) 0.007
  rear left steer +0 rise +0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.42,+0.00) 0.012 rear_links@(0.58,+0.00) 0.007
  front right steer -34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.012 tie_rods@(0.50,-0.09) 0.014
  front right steer -34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  front right steer -34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  front right steer +0 rise -0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,-0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front right steer +0 rise +0.00: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,-0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front right steer +0 rise +0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,-0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front right steer +34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.012 tie_rods@(0.50,-0.09) 0.015
  front right steer +34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.000
  front right steer +34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.015
  rear right steer +0 rise -0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.58,-0.00) 0.012 rear_links@(0.42,+0.00) 0.007
  rear right steer +0 rise +0.00: drive_shafts@(0.50,+0.00) 0.011 shaft_boots@(0.50,+0.00) 0.011 rear_links@(0.58,-0.00) 0.007 rear_links@(0.42,+0.00) 0.007
  rear right steer +0 rise +0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.58,-0.00) 0.007 rear_links@(0.42,+0.00) 0.012
linkage ends checked: 14 (tube ends hidden in a housing, left out: 14); worst gap 0.015 m at ('front left', -34.0, -0.15, 'tie_rods', (-0.495, 0.5, -1.59)) (limit 0.03)
fixed linkage entering the tyre: none
least distance between fixed linkage and the tyre: 0.040 m at ('front left', -34.0, -0.15, 'tie_rods')
fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
  front_arms x carrier: 12 poses: ['front left -34/-0.15', 'front left -34/+0.00', 'front left -34/+0.15', 'front left +34/-0.15', 'front left +34/+0.00', 'front left +34/+0.15', 'front right -34/-0.15', 'front right -34/+0.00', 'front right -34/+0.15', 'front right +34/-0.15', 'front right +34/+0.00', 'front right +34/+0.15']
  tie_rods x carrier: 6 poses: ['front left -34/-0.15', 'front left -34/+0.00', 'front left -34/+0.15', 'front right +34/-0.15', 'front right +34/+0.00', 'front right +34/+0.15']
moving wheel vertices outside the keep-clear volumes: 0
linkage motion: PASS
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

### Ruling 3: M04's trims

- The shoulder blocks' front moves from z −0.55 to −0.5, and their front
  bolts from z −0.49 to −0.44.
- The hip plates' radius goes from 0.27 to 0.25 m, and their bolts from
  z 0.02 and 0.48 to 0.04 and 0.46, so they stay on the plate.

The look is kept. Side views, Blender render, not the game:
`<card>/captures/m2-bases-4b-m04-trim-before-side.png` (the committed
`m04.blend`, before this task's first build) and
`<card>/captures/m2-bases-4b-m04-trim-after-side.png`. In the after view the
shoulder block's front edge stands slightly further back and the hip plate
is slightly narrower; nothing else differs. The three-quarter views in
`<scratch>/t4b/m04-look` show the same.

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/m04/m04.blend <scratch>/t4b/m04-look before
00:01.063  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
00:04.907  render           | Saved: '<scratch>\t4b\m04-look\before-front.png'
00:05.844  render           | Saved: '<scratch>\t4b\m04-look\before-side.png'
00:06.782  render           | Saved: '<scratch>\t4b\m04-look\before-top.png'
00:07.672  render           | Saved: '<scratch>\t4b\m04-look\before-three_quarter.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
rendered <scratch>\t4b\m04-look\before-front.png
rendered <scratch>\t4b\m04-look\before-side.png
rendered <scratch>\t4b\m04-look\before-top.png
rendered <scratch>\t4b\m04-look\before-three_quarter.png
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/m04/m04.blend <scratch>/t4b/m04-look after
00:00.984  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
00:04.875  render           | Saved: '<scratch>\t4b\m04-look\after-front.png'
00:05.812  render           | Saved: '<scratch>\t4b\m04-look\after-side.png'
00:06.765  render           | Saved: '<scratch>\t4b\m04-look\after-top.png'
00:07.750  render           | Saved: '<scratch>\t4b\m04-look\after-three_quarter.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
rendered <scratch>\t4b\m04-look\after-front.png
rendered <scratch>\t4b\m04-look\after-side.png
rendered <scratch>\t4b\m04-look\after-top.png
rendered <scratch>\t4b\m04-look\after-three_quarter.png
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/m04/m04.blend <scratch>/t4b/m04-look2 after
00:01.032  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
00:04.735  render           | Saved: '<scratch>\t4b\m04-look2\after-front.png'
00:05.563  render           | Saved: '<scratch>\t4b\m04-look2\after-side.png'
00:06.407  render           | Saved: '<scratch>\t4b\m04-look2\after-top.png'
00:07.203  render           | Saved: '<scratch>\t4b\m04-look2\after-three_quarter.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
rendered <scratch>\t4b\m04-look2\after-front.png
rendered <scratch>\t4b\m04-look2\after-side.png
rendered <scratch>\t4b\m04-look2\after-top.png
rendered <scratch>\t4b\m04-look2\after-three_quarter.png
> cp <scratch>/t4b/m04-look/after-front.png <scratch>/t4b/m04-look-cmp/m04-look-after-front.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look-after-front.png
<scratch>/t4b/m04-look-cmp/m04-look-after-front.png: removed 7 text chunks
> cp <scratch>/t4b/m04-look2/after-front.png <scratch>/t4b/m04-look-cmp/m04-look2-after-front.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look2-after-front.png
<scratch>/t4b/m04-look-cmp/m04-look2-after-front.png: removed 7 text chunks
> cmp <scratch>/t4b/m04-look-cmp/m04-look-after-front.png <scratch>/t4b/m04-look-cmp/m04-look2-after-front.png && echo "after-front: same pixels and chunks"
after-front: same pixels and chunks
> cp <scratch>/t4b/m04-look/after-side.png <scratch>/t4b/m04-look-cmp/m04-look-after-side.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look-after-side.png
<scratch>/t4b/m04-look-cmp/m04-look-after-side.png: removed 7 text chunks
> cp <scratch>/t4b/m04-look2/after-side.png <scratch>/t4b/m04-look-cmp/m04-look2-after-side.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look2-after-side.png
<scratch>/t4b/m04-look-cmp/m04-look2-after-side.png: removed 7 text chunks
> cmp <scratch>/t4b/m04-look-cmp/m04-look-after-side.png <scratch>/t4b/m04-look-cmp/m04-look2-after-side.png && echo "after-side: same pixels and chunks"
after-side: same pixels and chunks
> cp <scratch>/t4b/m04-look/after-top.png <scratch>/t4b/m04-look-cmp/m04-look-after-top.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look-after-top.png
<scratch>/t4b/m04-look-cmp/m04-look-after-top.png: removed 7 text chunks
> cp <scratch>/t4b/m04-look2/after-top.png <scratch>/t4b/m04-look-cmp/m04-look2-after-top.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look2-after-top.png
<scratch>/t4b/m04-look-cmp/m04-look2-after-top.png: removed 7 text chunks
> cmp <scratch>/t4b/m04-look-cmp/m04-look-after-top.png <scratch>/t4b/m04-look-cmp/m04-look2-after-top.png && echo "after-top: same pixels and chunks"
after-top: same pixels and chunks
> cp <scratch>/t4b/m04-look/after-three_quarter.png <scratch>/t4b/m04-look-cmp/m04-look-after-three_quarter.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look-after-three_quarter.png
<scratch>/t4b/m04-look-cmp/m04-look-after-three_quarter.png: removed 7 text chunks
> cp <scratch>/t4b/m04-look2/after-three_quarter.png <scratch>/t4b/m04-look-cmp/m04-look2-after-three_quarter.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look2-after-three_quarter.png
<scratch>/t4b/m04-look-cmp/m04-look2-after-three_quarter.png: removed 7 text chunks
> cmp <scratch>/t4b/m04-look-cmp/m04-look-after-three_quarter.png <scratch>/t4b/m04-look-cmp/m04-look2-after-three_quarter.png && echo "after-three_quarter: same pixels and chunks"
after-three_quarter: same pixels and chunks
> cp <scratch>/t4b/m04-look/before-side.png <scratch>/t4b/m04-look-cmp/m04-look-before-side.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-look-cmp/m04-look-before-side.png
<scratch>/t4b/m04-look-cmp/m04-look-before-side.png: removed 7 text chunks
> sha1sum <scratch>/t4b/m04-look-cmp/m04-look-before-side.png ../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png <scratch>/t4b/m04-look-cmp/m04-look-after-side.png ../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png
a8b7f9237c29613cc4371c4fb4ba3b715fc23a92 *<scratch>/t4b/m04-look-cmp/m04-look-before-side.png
a8b7f9237c29613cc4371c4fb4ba3b715fc23a92 *../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png
9d1c5619c90d9aa434a21bda968151c778bf939f *<scratch>/t4b/m04-look-cmp/m04-look-after-side.png
9d1c5619c90d9aa434a21bda968151c778bf939f *../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png
```

The last commands render the after views again from the final
`m04.blend`. With the text chunks (Blender's render metadata) stripped from
both sets, each view is byte-identical to the one above, so the after views
show the committed model. The two captures are the before and after side
views with their text chunks stripped.

The leg checks pass in the build above (`m04 leg checks: PASS`), and
contact passes:

```text
> blender -b --factory-startup -P <scratch>/t4b/contact.py -- ../art/m04/m04.blend m04
00:00.907  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
Warning: Library file, loading empty scene
parts 121
PASS m04_foot_l: its 10 parts are connected within 0.005 m
PASS m04_foot_r: its 10 parts are connected within 0.005 m
PASS m04_shin_l: its 8 parts are connected within 0.005 m
PASS m04_shin_r: its 8 parts are connected within 0.005 m
PASS m04_thigh_l: its 9 parts are connected within 0.005 m
PASS m04_thigh_r: its 9 parts are connected within 0.005 m
PASS m04_torso: its 67 parts are connected within 0.005 m
PASS base: all 121 parts are connected within 0.01 m
seam m04_foot_l.ankle_lug - m04_shin_l.ankle_tines 0.0080 m
seam m04_foot_r.ankle_lug - m04_shin_r.ankle_tines 0.0080 m
seam m04_shin_l.knee_lug - m04_thigh_l.knee_tines 0.0080 m
seam m04_shin_r.knee_lug - m04_thigh_r.knee_tines 0.0080 m
seam m04_thigh_l.hip_lug - m04_torso.hip_plates 0.0080 m
seam m04_thigh_r.hip_lug - m04_torso.hip_plates 0.0080 m
contact m04: PASS
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

At M04's own task, contact listed a seam
`m04_thigh_l.thigh_plate_bolts - m04_torso.hip_plates 0.0070 m`, and the same
on the right (`m2-bases-4.md`, "Which parts touch"). With the narrower
plate those bolts are more than 0.01 m from it, so that seam is no longer
listed; the thigh still meets the torso through `hip_lug` at 0.008 m.
Only `m04_torso.glb` changed; the leg glbs keep their sha1s.

### Ruling 4: two facts of M04's layout

Both are open items below. `<scratch>/t4b/m04_ruling4.py` reads the final
layout (run from `projects/scrap-arena`):

```text
> python -I <scratch>/t4b/m04_ruling4.py art/m04/m04_layout.json
leg_left keep-clear box, design: (-1.135, 0.022, -1.618)..(-0.390, 2.990, 2.195)
m04_foot_l pivot, design: (-0.750, 0.320, 0.250), axis [1.0, 0.0, 0.0], -25.0 to 25.0 degrees
foot's swept hull points, design: (-1.165, -0.399, -0.814)..(-0.410, 0.574, 0.816)
  x: 0.030 m below the box, 0.000 m above it
  y: 0.421 m below the box, 0.000 m above it
  z: 0.000 m below the box, 0.000 m above it
hip_left p, design: (-1.075, 3.250, 0.250); 0.260 m above the box's top (y 2.990)
hip_right p, design: (1.075, 3.250, 0.250); 0.260 m above the box's top (y 2.990)
```

### Ruling 5: keep-clear stays locomotion-only

No keep-clear volume was added or changed: "What changed in the layouts"
shows no `keep_clear` key.

### Ruling 6: shared code

- New shared helpers live in `art/shared/`: `bm_points`, `bm_round`,
  `box_corners`, the hull helpers and `place_hull` in `base_pipeline.py`,
  `seat_types` in `attachments.py`. No build script keeps a copy:
  `box_corners` replaced the `corners` helper each build script had.
- After that move, the three bases were rebuilt (the runs above). Their
  layouts, every glb and the two `.import` files are byte-identical to the
  build before the move, whose hashes `<scratch>/t4b/final.sha1` holds, and
  the overlays render byte-identical PNGs (Step 6). The blends differ in
  bytes, as every rebuild's do (`m2-bases-3.md` showed the same for R03's
  and R07's). Run from `projects/scrap-arena`:

```text
> sha1sum -c <scratch>/t4b/final.sha1
game/data/models/r03/r03_cage.glb: OK
game/data/models/r03/r03_chassis.glb: OK
game/data/models/r03/r03_engine.glb: OK
game/data/models/r03/r03_wheel.glb: OK
game/data/models/r07/r07_bed.glb: OK
game/data/models/r07/r07_cab.glb: OK
game/data/models/r07/r07_chassis.glb: OK
game/data/models/r07/r07_wheel.glb: OK
game/data/models/m04/m04_foot_l.glb: OK
game/data/models/m04/m04_foot_r.glb: OK
game/data/models/m04/m04_shin_l.glb: OK
game/data/models/m04/m04_shin_r.glb: OK
game/data/models/m04/m04_thigh_l.glb: OK
game/data/models/m04/m04_thigh_r.glb: OK
game/data/models/m04/m04_torso.glb: OK
art/r03/r03_layout.json: OK
art/r07/r07_layout.json: OK
art/m04/m04_layout.json: OK
art/r03/r03.blend: FAILED
art/r07/r07.blend: FAILED
art/m04/m04.blend: FAILED
game/data/models/r03/r03_wheel.glb.import: OK
game/data/models/m04/m04_torso.glb.import: OK
sha1sum: WARNING: 3 computed checksums did NOT match
```

- Which glbs changed, with sha1s: "Which glbs changed" below.

## Step 6: the overlays

Blender render, not the game: `<card>/captures/m2-bases-4b-r03-overlay.png`,
`-r07-overlay.png` and `-m04-overlay.png`. Green wire: occupancy hulls;
red: keep-clear volumes; orange arrows: ports; blue markers: skin anchors.

The captures were rendered before the `box_corners` move. Rendered again
from the final blends, with their text chunks stripped as the captures'
were, they are byte-identical to the captures:

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r03/r03.blend <scratch>/t4b/overlay4 r03 --overlay
00:00.953  blend            | Read blend: "projects\scrap-arena\art\r03\r03.blend"
00:04.234  render           | Saved: '<scratch>\t4b\overlay4\r03-front.png'
00:05.031  render           | Saved: '<scratch>\t4b\overlay4\r03-side.png'
00:05.875  render           | Saved: '<scratch>\t4b\overlay4\r03-top.png'
00:06.797  render           | Saved: '<scratch>\t4b\overlay4\r03-three_quarter.png'
00:07.813  render           | Saved: '<scratch>\t4b\overlay4\r03-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
rendered <scratch>\t4b\overlay4\r03-front.png
rendered <scratch>\t4b\overlay4\r03-side.png
rendered <scratch>\t4b\overlay4\r03-top.png
rendered <scratch>\t4b\overlay4\r03-three_quarter.png
rendered <scratch>\t4b\overlay4\r03-overlay.png
> cp <scratch>/t4b/overlay4/r03-overlay.png <scratch>/t4b/r03-overlay4-stripped.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/r03-overlay4-stripped.png
<scratch>/t4b/r03-overlay4-stripped.png: removed 7 text chunks
> sha1sum <scratch>/t4b/r03-overlay4-stripped.png ../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png
bf5b39e8ae39479c9c2c5d9622dff73d5ab67d3c *<scratch>/t4b/r03-overlay4-stripped.png
bf5b39e8ae39479c9c2c5d9622dff73d5ab67d3c *../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r07/r07.blend <scratch>/t4b/overlay4 r07 --overlay
00:01.031  blend            | Read blend: "projects\scrap-arena\art\r07\r07.blend"
00:05.875  render           | Saved: '<scratch>\t4b\overlay4\r07-front.png'
00:07.156  render           | Saved: '<scratch>\t4b\overlay4\r07-side.png'
00:08.391  render           | Saved: '<scratch>\t4b\overlay4\r07-top.png'
00:09.688  render           | Saved: '<scratch>\t4b\overlay4\r07-three_quarter.png'
00:11.234  render           | Saved: '<scratch>\t4b\overlay4\r07-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
rendered <scratch>\t4b\overlay4\r07-front.png
rendered <scratch>\t4b\overlay4\r07-side.png
rendered <scratch>\t4b\overlay4\r07-top.png
rendered <scratch>\t4b\overlay4\r07-three_quarter.png
rendered <scratch>\t4b\overlay4\r07-overlay.png
> cp <scratch>/t4b/overlay4/r07-overlay.png <scratch>/t4b/r07-overlay4-stripped.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/r07-overlay4-stripped.png
<scratch>/t4b/r07-overlay4-stripped.png: removed 7 text chunks
> sha1sum <scratch>/t4b/r07-overlay4-stripped.png ../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png
01e66bec774d56effc90a721937e2ab06d244400 *<scratch>/t4b/r07-overlay4-stripped.png
01e66bec774d56effc90a721937e2ab06d244400 *../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/m04/m04.blend <scratch>/t4b/overlay4 m04 --overlay
00:00.953  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
00:04.484  render           | Saved: '<scratch>\t4b\overlay4\m04-front.png'
00:05.312  render           | Saved: '<scratch>\t4b\overlay4\m04-side.png'
00:06.266  render           | Saved: '<scratch>\t4b\overlay4\m04-top.png'
00:07.297  render           | Saved: '<scratch>\t4b\overlay4\m04-three_quarter.png'
00:08.469  render           | Saved: '<scratch>\t4b\overlay4\m04-overlay.png'
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)
Warning: Library file, loading empty scene
rendered <scratch>\t4b\overlay4\m04-front.png
rendered <scratch>\t4b\overlay4\m04-side.png
rendered <scratch>\t4b\overlay4\m04-top.png
rendered <scratch>\t4b\overlay4\m04-three_quarter.png
rendered <scratch>\t4b\overlay4\m04-overlay.png
> cp <scratch>/t4b/overlay4/m04-overlay.png <scratch>/t4b/m04-overlay4-stripped.png
> python -I <scratch>/r07/png_strip.py <scratch>/t4b/m04-overlay4-stripped.png
<scratch>/t4b/m04-overlay4-stripped.png: removed 7 text chunks
> sha1sum <scratch>/t4b/m04-overlay4-stripped.png ../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png
f6f56ca095fd7b834e66cceb6249e0ff6cc95d3e *<scratch>/t4b/m04-overlay4-stripped.png
f6f56ca095fd7b834e66cceb6249e0ff6cc95d3e *../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png
```

Looking at each one:
- **R03:** the hulls follow the cage's hoops, the mount, the fenders and the
  pods. The wheel's round prisms sit inside the red keep-clear volumes.
- **R07:** the cab's prism and the bed's box follow their panels; the mirrors,
  flares, stack and intake each have their own small shape.
- **M04:** the tub, brow, shoulders, hip plates and back pack are close
  boxes and prisms; each leg segment's shapes follow its beam and fork, the
  pins stand out as round prisms, and the soles as wedges.

Hulls bigger than their parts, by name. A ratio is the hull's volume over
that of the convex hull of the part vertices it holds, from the slack runs
below:
- **R03 `hoops` (1.09):** a hull of the roll cage holds the open cockpit
  inside the tubes. That space is over the core, which is claimed already.
- **R03 `front_fender_<side>` (1.02, 1.03):** each holds the space under
  its arch's chord, which is the front wheel's keep-clear volume.
- **R03 `tower_<side>` (1.62, 1.63):** 0.0061 m³ each, round each front
  suspension tower's brackets and damper top. An earlier build had one box,
  `towers`, across both towers and over the spine, 0.0936 m³; it is now one
  small box per side ("Earlier shapes" below).
- **R07 `mirror_<side>` (2.03):** 0.0047 m³ each, round the mirror's head
  and its thin arm. An earlier build had one box round both, 0.0095 m³.
- **R07 `exhaust` (1.74) and `intake` (1.81):** boxes round round parts,
  0.053 m³ and 0.069 m³, in the gap between the cab and the headboard.
- **R07 `frame` (1.21):** holds the core bay between the rails. At
  7.74 m³ against its parts' 6.37 m³ it has the most empty space of any
  hull.
- **R07 `wheel` (1.27) and R03 `wheel` (1.18):** a round prism holds the
  hollow of the dish.
- **M04 `hip_pin` (1.59):** a round prism round a pin with a nut on its
  end.
- **Ratios from 1.2 to 1.3, all small:** R03 `mount` (1.28, 0.11 m³), M04
  `brow` and `shoulder_<side>` (1.21), `hip_plate_<side>` (1.30, 0.057 m³),
  `knee_pin` and `ankle_pin` (1.22). Each is a box or prism round parts
  that do not fill its corners.

`<scratch>/t4b/hull_slack.py` prints, for each shape, the hull's volume, the
volume of the convex hull of the type's part vertices inside it (within
0.02 m) and their ratio:

```text
> blender -b --factory-startup -P <scratch>/t4b/hull_slack.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
00:01.063  blend            | Read blend: "projects\scrap-arena\art\r03\r03.blend"
Warning: Library file, loading empty scene
r03_wheel/wheel: hull 0.4853 m3, its 1844 part vertices' hull 0.4128 m3, ratio 1.18
r03_cage/hoops: hull 1.9102 m3, its 1444 part vertices' hull 1.7462 m3, ratio 1.09
r03_cage/mount: hull 0.1119 m3, its 458 part vertices' hull 0.0875 m3, ratio 1.28
r03_engine/bay: hull 2.1520 m3, its 5032 part vertices' hull 1.9556 m3, ratio 1.10
r03_engine/rear_fender_left: hull 0.3204 m3, its 644 part vertices' hull 0.3009 m3, ratio 1.07
r03_engine/rear_fender_right: hull 0.3204 m3, its 648 part vertices' hull 0.3034 m3, ratio 1.06
r03_chassis/spine: hull 1.8973 m3, its 2497 part vertices' hull 1.8020 m3, ratio 1.05
r03_chassis/tower_left: hull 0.0061 m3, its 66 part vertices' hull 0.0038 m3, ratio 1.62
r03_chassis/front_fender_left: hull 0.2310 m3, its 450 part vertices' hull 0.2255 m3, ratio 1.02
r03_chassis/pod_left: hull 0.4172 m3, its 677 part vertices' hull 0.3826 m3, ratio 1.09
r03_chassis/tower_right: hull 0.0061 m3, its 65 part vertices' hull 0.0038 m3, ratio 1.63
r03_chassis/front_fender_right: hull 0.2310 m3, its 453 part vertices' hull 0.2252 m3, ratio 1.03
r03_chassis/pod_right: hull 0.4172 m3, its 677 part vertices' hull 0.3826 m3, ratio 1.09
hull slack done
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
> blender -b --factory-startup -P <scratch>/t4b/hull_slack.py -- ../art/r07/r07_layout.json ../art/r07/r07.blend
00:01.156  blend            | Read blend: "projects\scrap-arena\art\r07\r07.blend"
Warning: Library file, loading empty scene
r07_wheel/wheel: hull 1.0604 m3, its 2200 part vertices' hull 0.8348 m3, ratio 1.27
r07_cab/cab: hull 7.4433 m3, its 1346 part vertices' hull 6.9988 m3, ratio 1.06
r07_cab/flare_left: hull 0.0762 m3, its 260 part vertices' hull 0.0642 m3, ratio 1.19
r07_cab/mirror_left: hull 0.0047 m3, its 56 part vertices' hull 0.0023 m3, ratio 2.03
r07_cab/flare_right: hull 0.0762 m3, its 260 part vertices' hull 0.0642 m3, ratio 1.19
r07_cab/mirror_right: hull 0.0047 m3, its 56 part vertices' hull 0.0023 m3, ratio 2.03
r07_cab/exhaust: hull 0.0533 m3, its 131 part vertices' hull 0.0307 m3, ratio 1.74
r07_cab/intake: hull 0.0690 m3, its 103 part vertices' hull 0.0382 m3, ratio 1.81
r07_bed/bed: hull 5.4615 m3, its 3540 part vertices' hull 4.9380 m3, ratio 1.11
r07_bed/headboard: hull 0.1156 m3, its 276 part vertices' hull 0.1093 m3, ratio 1.06
r07_chassis/frame: hull 7.7376 m3, its 5376 part vertices' hull 6.3731 m3, ratio 1.21
r07_chassis/front_bumper: hull 0.6360 m3, its 660 part vertices' hull 0.5588 m3, ratio 1.14
r07_chassis/tool_boxes: hull 2.8897 m3, its 896 part vertices' hull 2.8138 m3, ratio 1.03
r07_chassis/rear_end: hull 0.6096 m3, its 466 part vertices' hull 0.5705 m3, ratio 1.07
hull slack done
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
> blender -b --factory-startup -P <scratch>/t4b/hull_slack.py -- ../art/m04/m04_layout.json ../art/m04/m04.blend
00:01.328  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
Warning: Library file, loading empty scene
m04_torso/tub: hull 6.4916 m3, its 2140 part vertices' hull 6.3472 m3, ratio 1.02
m04_torso/brow: hull 0.0171 m3, its 60 part vertices' hull 0.0141 m3, ratio 1.21
m04_torso/pelvis: hull 0.4925 m3, its 564 part vertices' hull 0.4632 m3, ratio 1.06
m04_torso/shoulder_left: hull 0.0863 m3, its 320 part vertices' hull 0.0714 m3, ratio 1.21
m04_torso/hip_plate_left: hull 0.0571 m3, its 358 part vertices' hull 0.0439 m3, ratio 1.30
m04_torso/shoulder_right: hull 0.0863 m3, its 320 part vertices' hull 0.0714 m3, ratio 1.21
m04_torso/hip_plate_right: hull 0.0571 m3, its 358 part vertices' hull 0.0439 m3, ratio 1.30
m04_torso/back: hull 0.5479 m3, its 520 part vertices' hull 0.4874 m3, ratio 1.12
m04_thigh_l/thigh: hull 0.3705 m3, its 648 part vertices' hull 0.3486 m3, ratio 1.06
m04_thigh_l/hip_pin: hull 0.0165 m3, its 44 part vertices' hull 0.0104 m3, ratio 1.59
m04_shin_l/shin: hull 0.4070 m3, its 656 part vertices' hull 0.4002 m3, ratio 1.02
m04_shin_l/knee_pin: hull 0.0195 m3, its 56 part vertices' hull 0.0159 m3, ratio 1.22
m04_foot_l/ankle: hull 0.0494 m3, its 224 part vertices' hull 0.0466 m3, ratio 1.06
m04_foot_l/ankle_pin: hull 0.0156 m3, its 56 part vertices' hull 0.0128 m3, ratio 1.22
m04_foot_l/sole: hull 0.1664 m3, its 513 part vertices' hull 0.1504 m3, ratio 1.11
m04_thigh_r/thigh: hull 0.3705 m3, its 648 part vertices' hull 0.3486 m3, ratio 1.06
m04_thigh_r/hip_pin: hull 0.0165 m3, its 44 part vertices' hull 0.0104 m3, ratio 1.59
m04_shin_r/shin: hull 0.4070 m3, its 656 part vertices' hull 0.4002 m3, ratio 1.02
m04_shin_r/knee_pin: hull 0.0195 m3, its 56 part vertices' hull 0.0159 m3, ratio 1.22
m04_foot_r/ankle: hull 0.0494 m3, its 224 part vertices' hull 0.0466 m3, ratio 1.06
m04_foot_r/ankle_pin: hull 0.0156 m3, its 56 part vertices' hull 0.0128 m3, ratio 1.22
m04_foot_r/sole: hull 0.1664 m3, its 513 part vertices' hull 0.1504 m3, ratio 1.11
hull slack done
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

### The overlay's spikes

The first R03 overlay drew green spikes far out of the frame from each front
fender. Each fender's shape is sampled at seven stations along its arch, and
three of its inner points lay on the hull's edges to within floating-point
noise. `bmesh.ops.convex_hull` kept them as vertices of zero-area faces, and
the WIREFRAME modifier drew those faces as spikes about 114 km long.
`hull_corners` now drops such points, which took the fenders' shapes from 27
to 25 corners.

`<scratch>/t4b/wire_spikes.py` builds each shape's hull as the overlay does,
wires it with the same modifier, and prints the shapes whose wire leaves the
hull by more than 0.03 m. Before the fix, on the build of that time:

```text
> blender -b --factory-startup -P <scratch>/t4b/wire_spikes.py -- ../art/r03/r03.blend
00:01.031  blend            | Read blend: "projects\scrap-arena\art\r03\r03.blend"
Warning: Library file, loading empty scene
r03_chassis/front_fender_left: wire leaves the hull by 114386.391 m; corners ['0.000 deg at (-0.225, 1.98, 0.836) (3-gon)', '180.000 deg at (-0.225, 1.66, 0.876) (3-gon)', '0.000 deg at (-0.225, 1.02, 0.955) (3-gon)', '180.000 deg at (-0.225, 1.66, 0.876) (5-gon)']
r03_chassis/front_fender_right: wire leaves the hull by 114386.391 m; corners ['0.000 deg at (0.225, 1.02, 0.955) (3-gon)', '180.000 deg at (0.225, 1.66, 0.876) (3-gon)', '0.000 deg at (0.225, 1.98, 0.836) (3-gon)', '180.000 deg at (0.225, 1.66, 0.876) (5-gon)']
shapes with spikes or slivers: 2
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

On the final builds:

```text
> blender -b --factory-startup -P <scratch>/t4b/wire_spikes.py -- ../art/r03/r03.blend
00:00.859  blend            | Read blend: "projects\scrap-arena\art\r03\r03.blend"
Warning: Library file, loading empty scene
shapes with spikes or slivers: 0
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
> blender -b --factory-startup -P <scratch>/t4b/wire_spikes.py -- ../art/r07/r07.blend
00:00.797  blend            | Read blend: "projects\scrap-arena\art\r07\r07.blend"
Warning: Library file, loading empty scene
shapes with spikes or slivers: 0
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
> blender -b --factory-startup -P <scratch>/t4b/wire_spikes.py -- ../art/m04/m04.blend
00:00.781  blend            | Read blend: "projects\scrap-arena\art\m04\m04.blend"
Warning: Library file, loading empty scene
shapes with spikes or slivers: 0
Blender 5.3.1 (hash 6dba84d904e6 built 2026-12-08 02:50:58)

Blender quit
```

### Earlier shapes

Each base's layout from an earlier build in this task was kept: from before
the fix above and before the R03 towers and R07 mirrors were tightened.
`<scratch>/t4b/occ_history.py` compares their shapes with the final ones:
each shape's corner count, and the volume of each shape that is an
axis-aligned box. Run from `projects/scrap-arena`. Only those three changes
show; every other type's shapes are the same.

```text
> python -I <scratch>/t4b/occ_history.py <scratch>/t4b/r03_layout.build1.json art/r03/r03_layout.json
r03_wheel: same shapes
r03_cage: same shapes
r03_engine: same shapes
r03_chassis: earlier spine (8, box 1.8974 m3), towers (8, box 0.0936 m3), front_fender_left (27), pod_left (12), front_fender_right (27), pod_right (12)
r03_chassis: final   spine (8, box 1.8974 m3), tower_left (8, box 0.0061 m3), front_fender_left (25), pod_left (12), tower_right (8, box 0.0061 m3), front_fender_right (25), pod_right (12)
> python -I <scratch>/t4b/occ_history.py <scratch>/t4b/r07_layout.build1.json art/r07/r07_layout.json
r07_wheel: same shapes
r07_cab: earlier cab (10), flare_left (8, box 0.0762 m3), mirror_left (8, box 0.0095 m3), flare_right (8, box 0.0762 m3), mirror_right (8, box 0.0095 m3), exhaust (8, box 0.0533 m3), intake (8, box 0.0690 m3)
r07_cab: final   cab (10), flare_left (8, box 0.0762 m3), mirror_left (14), flare_right (8, box 0.0762 m3), mirror_right (14), exhaust (8, box 0.0533 m3), intake (8, box 0.0690 m3)
r07_bed: same shapes
r07_chassis: same shapes
> python -I <scratch>/t4b/occ_history.py <scratch>/t4b/m04_layout.build1.json art/m04/m04_layout.json
m04_torso: same shapes
m04_thigh_l: same shapes
m04_shin_l: same shapes
m04_foot_l: same shapes
m04_thigh_r: same shapes
m04_shin_r: same shapes
m04_foot_r: same shapes
```

## Step 7: the Godot import

The import ran after the last build that changed a glb. The two changed
glbs and their `.import` files were hashed just before it. The later
rebuilds wrote the same bytes, so the import read the committed glbs:

```text
> sha1sum -c <scratch>/t4b/import-before.sha1
data/models/r03/r03_wheel.glb: OK
data/models/m04/m04_torso.glb: OK
data/models/r03/r03_wheel.glb.import: OK
data/models/m04/m04_torso.glb.import: OK
> sed 's/\x1b\[[0-9;]*m//g; s/\r$//' <scratch>/t4b/import-raw.log | diff - <scratch>/t4b/import.log && echo same
same
> grep -c -i "error\|warning" <scratch>/t4b/import-raw.log
0
> git -C .. status --short -- game/data/models
 M game/data/models/m04/m04_torso.glb
 M game/data/models/r03/r03_wheel.glb
```

The log, whole. Godot reimported exactly `m04_torso.glb` and
`r03_wheel.glb`, and no line has `error` or `warning`. The editor's progress
lines are in Italian.

```text
> godot --headless --path . --editor --quit
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

[   0% ] first_scan_filesystem | Started Inizializzazione del progetto (5 steps)
[   0% ] first_scan_filesystem | Scansione della struttura dei file...
[  16% ] first_scan_filesystem | Caricamento dei nomi delle classi globali…
[  33% ] first_scan_filesystem | Verifica dei GDExtension...
[  50% ] first_scan_filesystem | Creazione degli script autoload...
[  66% ] first_scan_filesystem | Inizializzazione delle estensioni...
[  83% ] first_scan_filesystem | Avvio della scansione dei file...
[ DONE ] first_scan_filesystem

[   0% ] update_scripts_classes | Started Registrazione delle classi globali… (6 steps)
[   0% ] update_scripts_classes | EnemyRobot
[  14% ] update_scripts_classes | Building
[  28% ] update_scripts_classes | FallingPiece
[  42% ] update_scripts_classes | Layers
[  57% ] update_scripts_classes | 
[  71% ] update_scripts_classes | 
[ DONE ] update_scripts_classes

[   0% ] _update_scan_actions | Started Scansione delle azioni... (15 steps)
[   0% ] _update_scan_actions | m04_foot_l.glb
[   6% ] _update_scan_actions | m04_foot_r.glb
[  12% ] _update_scan_actions | m04_shin_l.glb
[  18% ] _update_scan_actions | m04_shin_r.glb
[  25% ] _update_scan_actions | m04_thigh_l.glb
[  31% ] _update_scan_actions | m04_thigh_r.glb
[  37% ] _update_scan_actions | m04_torso.glb
[  43% ] _update_scan_actions | r03_cage.glb
[  50% ] _update_scan_actions | r03_chassis.glb
[  56% ] _update_scan_actions | r03_engine.glb
[  62% ] _update_scan_actions | r03_wheel.glb
[  68% ] _update_scan_actions | r07_bed.glb
[  75% ] _update_scan_actions | r07_cab.glb
[  81% ] _update_scan_actions | r07_chassis.glb
[  87% ] _update_scan_actions | r07_wheel.glb
[ DONE ] _update_scan_actions

[   0% ] reimport | Started Reimportando i contenuti (2 steps)
[   0% ] reimport | Preparazione dei file da reimportare...
[  33% ] reimport | Preparazione dei file da reimportare...
[   0% ] reimport | Esecuzione delle operazioni di pre-reimportazione...
[   0% ] preload_reimporting_scene | Started Preparando le scene da ricaricare (1 steps)
[   0% ] preload_reimporting_scene | Analisi della scena [vuoto]
[  50% ] preload_reimporting_scene | Preparazione completata.
[ DONE ] preload_reimporting_scene

[   0% ] reimport | m04_torso.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  33% ] reimport | r03_wheel.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  66% ] reimport | Finalizzazione dell'importazione delle risorse...
[ DONE ] reimport

[   0% ] reimport | Started Reimportando i contenuti (2 steps)
[   0% ] reimport | Esecuzione delle operazioni di post-reimportazione...
[ DONE ] reimport

[   0% ] loading_editor_layout | Started Caricamento dell'editor (5 steps)
[   0% ] loading_editor_layout | Caricamento della disposizione dell'editor...
[  16% ] loading_editor_layout | Caricamento dei pannelli…
[ DONE ] loading_editor_layout

```

## Which glbs changed

Run from `projects/scrap-arena`: each glb's sha1 at `HEAD`, then in the
final build.

```text
> for f in game/data/models/{r03,r07,m04}/*.glb; do echo "$(git show HEAD:projects/scrap-arena/$f | sha1sum | cut -c1-40) $(sha1sum < $f | cut -c1-40) $f"; done
7a7bbe03bad5edf2a5d5a675d4cd311037b92684 7a7bbe03bad5edf2a5d5a675d4cd311037b92684 game/data/models/r03/r03_cage.glb
5a521b3bd694383cbddbbc931610dc525cb7e78d 5a521b3bd694383cbddbbc931610dc525cb7e78d game/data/models/r03/r03_chassis.glb
eba0b3d46b5375bc89111ac802c8f53edb2dc51d eba0b3d46b5375bc89111ac802c8f53edb2dc51d game/data/models/r03/r03_engine.glb
bb98d5bf9f535a3a0dbe112474f9f47fc5529172 0f35827ade94dc04e0313e71c6df0791f0bacf59 game/data/models/r03/r03_wheel.glb
16e394030b2e190c94ae3b95299b8e8362a2dc58 16e394030b2e190c94ae3b95299b8e8362a2dc58 game/data/models/r07/r07_bed.glb
03202ff8554b962b9d07e16af3ee74cd2fee17f5 03202ff8554b962b9d07e16af3ee74cd2fee17f5 game/data/models/r07/r07_cab.glb
749875d1999d92f07ca09605f94611537c92729b 749875d1999d92f07ca09605f94611537c92729b game/data/models/r07/r07_chassis.glb
13c182b0ee7ccb33f7640e759ef4f04704ded110 13c182b0ee7ccb33f7640e759ef4f04704ded110 game/data/models/r07/r07_wheel.glb
f5a7fe2dbb3eed0377849d8564d6655d001fa998 f5a7fe2dbb3eed0377849d8564d6655d001fa998 game/data/models/m04/m04_foot_l.glb
c233a53a594147e0ea9f0e4c82091d0087f032d9 c233a53a594147e0ea9f0e4c82091d0087f032d9 game/data/models/m04/m04_foot_r.glb
2a2972e44725d81eff0490a8d83fb29fd31a3917 2a2972e44725d81eff0490a8d83fb29fd31a3917 game/data/models/m04/m04_shin_l.glb
c693c803df8c8fd29683c5a809e7c157e3b6406f c693c803df8c8fd29683c5a809e7c157e3b6406f game/data/models/m04/m04_shin_r.glb
5a732b67714d91593f24fe655d2b7ca91d292c70 5a732b67714d91593f24fe655d2b7ca91d292c70 game/data/models/m04/m04_thigh_l.glb
a5bf0b392340331c6aeedf70bf8e24361364968a a5bf0b392340331c6aeedf70bf8e24361364968a game/data/models/m04/m04_thigh_r.glb
84df46cc3582cb2d6e0b75175ce2cdf899cac4a7 1da3ff3b64286b973becb113c7475a02b050bdd4 game/data/models/m04/m04_torso.glb
```

- `game/data/models/r03/r03_wheel.glb` changes for ruling 2: the hub's
  flange and barrel.
- `game/data/models/m04/m04_torso.glb` changes for ruling 3: the shoulder
  blocks' front and the hip plates.
- Every other glb of the three bases keeps its sha1. No `.import` file
  changed.

## Personal data

Run from the repository's root over every file this task commits: the
text files, the two glbs, the five PNGs and the three blends, decompressed
(each `.blend` is zstd-compressed). Each pattern is written with one
character in brackets, so it matches the string but this record does not
contain it. The `printf` line checks that the two path patterns match both
slashes; its strings are each written in two quoted halves, so the line
itself matches no pattern. The plan's matches are shown by line number
only, then the same lines at `HEAD`. The last command lists each PNG's
chunks and the tags of its `eXIf` chunk.

```text
> python -I <scratch>/unzstd_blend.py projects/scrap-arena/art/r03/r03.blend <scratch>/r03.blend.raw
projects/scrap-arena/art/r03/r03.blend: 299722 bytes, starts 28b52ffd
decompressed: 2116333 bytes, starts b'BLENDER17-01'
> python -I <scratch>/unzstd_blend.py projects/scrap-arena/art/r07/r07.blend <scratch>/r07.blend.raw
projects/scrap-arena/art/r07/r07.blend: 301588 bytes, starts 28b52ffd
decompressed: 2708910 bytes, starts b'BLENDER17-01'
> python -I <scratch>/unzstd_blend.py projects/scrap-arena/art/m04/m04.blend <scratch>/m04.blend.raw
projects/scrap-arena/art/m04/m04.blend: 222884 bytes, starts 28b52ffd
decompressed: 2200655 bytes, starts b'BLENDER17-01'
> grep -a -c -E 'U[t]ente' projects/scrap-arena/art/shared/attachments.py projects/scrap-arena/art/shared/base_pipeline.py projects/scrap-arena/art/shared/cel_preview.py projects/scrap-arena/art/shared/verify_base.py projects/scrap-arena/art/shared/tests/test_base_pipeline.py projects/scrap-arena/art/r03/build_r03.py projects/scrap-arena/art/r07/build_r07.py projects/scrap-arena/art/m04/build_m04.py projects/scrap-arena/art/r03/r03_layout.json projects/scrap-arena/art/r07/r07_layout.json projects/scrap-arena/art/m04/m04_layout.json projects/scrap-arena/evidence/m2-bases-4b.md workspace/2026-12-25_scrap-arena/m2-bases-plan.md projects/scrap-arena/game/data/models/r03/r03_wheel.glb projects/scrap-arena/game/data/models/m04/m04_torso.glb workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png <scratch>/r03.blend.raw <scratch>/r07.blend.raw <scratch>/m04.blend.raw
projects/scrap-arena/art/shared/attachments.py:0
projects/scrap-arena/art/shared/base_pipeline.py:0
projects/scrap-arena/art/shared/cel_preview.py:0
projects/scrap-arena/art/shared/verify_base.py:0
projects/scrap-arena/art/shared/tests/test_base_pipeline.py:0
projects/scrap-arena/art/r03/build_r03.py:0
projects/scrap-arena/art/r07/build_r07.py:0
projects/scrap-arena/art/m04/build_m04.py:0
projects/scrap-arena/art/r03/r03_layout.json:0
projects/scrap-arena/art/r07/r07_layout.json:0
projects/scrap-arena/art/m04/m04_layout.json:0
projects/scrap-arena/evidence/m2-bases-4b.md:0
workspace/2026-12-25_scrap-arena/m2-bases-plan.md:0
projects/scrap-arena/game/data/models/r03/r03_wheel.glb:0
projects/scrap-arena/game/data/models/m04/m04_torso.glb:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png:0
<scratch>/r03.blend.raw:0
<scratch>/r07.blend.raw:0
<scratch>/m04.blend.raw:0
> grep -a -c -E 'A[p]pData' projects/scrap-arena/art/shared/attachments.py projects/scrap-arena/art/shared/base_pipeline.py projects/scrap-arena/art/shared/cel_preview.py projects/scrap-arena/art/shared/verify_base.py projects/scrap-arena/art/shared/tests/test_base_pipeline.py projects/scrap-arena/art/r03/build_r03.py projects/scrap-arena/art/r07/build_r07.py projects/scrap-arena/art/m04/build_m04.py projects/scrap-arena/art/r03/r03_layout.json projects/scrap-arena/art/r07/r07_layout.json projects/scrap-arena/art/m04/m04_layout.json projects/scrap-arena/evidence/m2-bases-4b.md workspace/2026-12-25_scrap-arena/m2-bases-plan.md projects/scrap-arena/game/data/models/r03/r03_wheel.glb projects/scrap-arena/game/data/models/m04/m04_torso.glb workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png <scratch>/r03.blend.raw <scratch>/r07.blend.raw <scratch>/m04.blend.raw
projects/scrap-arena/art/shared/attachments.py:0
projects/scrap-arena/art/shared/base_pipeline.py:0
projects/scrap-arena/art/shared/cel_preview.py:0
projects/scrap-arena/art/shared/verify_base.py:0
projects/scrap-arena/art/shared/tests/test_base_pipeline.py:0
projects/scrap-arena/art/r03/build_r03.py:0
projects/scrap-arena/art/r07/build_r07.py:0
projects/scrap-arena/art/m04/build_m04.py:0
projects/scrap-arena/art/r03/r03_layout.json:0
projects/scrap-arena/art/r07/r07_layout.json:0
projects/scrap-arena/art/m04/m04_layout.json:0
projects/scrap-arena/evidence/m2-bases-4b.md:0
workspace/2026-12-25_scrap-arena/m2-bases-plan.md:0
projects/scrap-arena/game/data/models/r03/r03_wheel.glb:0
projects/scrap-arena/game/data/models/m04/m04_torso.glb:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png:0
<scratch>/r03.blend.raw:0
<scratch>/r07.blend.raw:0
<scratch>/m04.blend.raw:0
> grep -a -c -E 'C:[/]Users' projects/scrap-arena/art/shared/attachments.py projects/scrap-arena/art/shared/base_pipeline.py projects/scrap-arena/art/shared/cel_preview.py projects/scrap-arena/art/shared/verify_base.py projects/scrap-arena/art/shared/tests/test_base_pipeline.py projects/scrap-arena/art/r03/build_r03.py projects/scrap-arena/art/r07/build_r07.py projects/scrap-arena/art/m04/build_m04.py projects/scrap-arena/art/r03/r03_layout.json projects/scrap-arena/art/r07/r07_layout.json projects/scrap-arena/art/m04/m04_layout.json projects/scrap-arena/evidence/m2-bases-4b.md workspace/2026-12-25_scrap-arena/m2-bases-plan.md projects/scrap-arena/game/data/models/r03/r03_wheel.glb projects/scrap-arena/game/data/models/m04/m04_torso.glb workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png <scratch>/r03.blend.raw <scratch>/r07.blend.raw <scratch>/m04.blend.raw
projects/scrap-arena/art/shared/attachments.py:0
projects/scrap-arena/art/shared/base_pipeline.py:0
projects/scrap-arena/art/shared/cel_preview.py:0
projects/scrap-arena/art/shared/verify_base.py:0
projects/scrap-arena/art/shared/tests/test_base_pipeline.py:0
projects/scrap-arena/art/r03/build_r03.py:0
projects/scrap-arena/art/r07/build_r07.py:0
projects/scrap-arena/art/m04/build_m04.py:0
projects/scrap-arena/art/r03/r03_layout.json:0
projects/scrap-arena/art/r07/r07_layout.json:0
projects/scrap-arena/art/m04/m04_layout.json:0
projects/scrap-arena/evidence/m2-bases-4b.md:0
workspace/2026-12-25_scrap-arena/m2-bases-plan.md:0
projects/scrap-arena/game/data/models/r03/r03_wheel.glb:0
projects/scrap-arena/game/data/models/m04/m04_torso.glb:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png:0
<scratch>/r03.blend.raw:0
<scratch>/r07.blend.raw:0
<scratch>/m04.blend.raw:0
> grep -a -c -E 'C:[\]Users' projects/scrap-arena/art/shared/attachments.py projects/scrap-arena/art/shared/base_pipeline.py projects/scrap-arena/art/shared/cel_preview.py projects/scrap-arena/art/shared/verify_base.py projects/scrap-arena/art/shared/tests/test_base_pipeline.py projects/scrap-arena/art/r03/build_r03.py projects/scrap-arena/art/r07/build_r07.py projects/scrap-arena/art/m04/build_m04.py projects/scrap-arena/art/r03/r03_layout.json projects/scrap-arena/art/r07/r07_layout.json projects/scrap-arena/art/m04/m04_layout.json projects/scrap-arena/evidence/m2-bases-4b.md workspace/2026-12-25_scrap-arena/m2-bases-plan.md projects/scrap-arena/game/data/models/r03/r03_wheel.glb projects/scrap-arena/game/data/models/m04/m04_torso.glb workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png <scratch>/r03.blend.raw <scratch>/r07.blend.raw <scratch>/m04.blend.raw
projects/scrap-arena/art/shared/attachments.py:0
projects/scrap-arena/art/shared/base_pipeline.py:0
projects/scrap-arena/art/shared/cel_preview.py:0
projects/scrap-arena/art/shared/verify_base.py:0
projects/scrap-arena/art/shared/tests/test_base_pipeline.py:0
projects/scrap-arena/art/r03/build_r03.py:0
projects/scrap-arena/art/r07/build_r07.py:0
projects/scrap-arena/art/m04/build_m04.py:0
projects/scrap-arena/art/r03/r03_layout.json:0
projects/scrap-arena/art/r07/r07_layout.json:0
projects/scrap-arena/art/m04/m04_layout.json:0
projects/scrap-arena/evidence/m2-bases-4b.md:0
workspace/2026-12-25_scrap-arena/m2-bases-plan.md:0
projects/scrap-arena/game/data/models/r03/r03_wheel.glb:0
projects/scrap-arena/game/data/models/m04/m04_torso.glb:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png:0
<scratch>/r03.blend.raw:0
<scratch>/r07.blend.raw:0
<scratch>/m04.blend.raw:0
> grep -a -c -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' projects/scrap-arena/art/shared/attachments.py projects/scrap-arena/art/shared/base_pipeline.py projects/scrap-arena/art/shared/cel_preview.py projects/scrap-arena/art/shared/verify_base.py projects/scrap-arena/art/shared/tests/test_base_pipeline.py projects/scrap-arena/art/r03/build_r03.py projects/scrap-arena/art/r07/build_r07.py projects/scrap-arena/art/m04/build_m04.py projects/scrap-arena/art/r03/r03_layout.json projects/scrap-arena/art/r07/r07_layout.json projects/scrap-arena/art/m04/m04_layout.json projects/scrap-arena/evidence/m2-bases-4b.md workspace/2026-12-25_scrap-arena/m2-bases-plan.md projects/scrap-arena/game/data/models/r03/r03_wheel.glb projects/scrap-arena/game/data/models/m04/m04_torso.glb workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png <scratch>/r03.blend.raw <scratch>/r07.blend.raw <scratch>/m04.blend.raw
projects/scrap-arena/art/shared/attachments.py:0
projects/scrap-arena/art/shared/base_pipeline.py:0
projects/scrap-arena/art/shared/cel_preview.py:0
projects/scrap-arena/art/shared/verify_base.py:0
projects/scrap-arena/art/shared/tests/test_base_pipeline.py:0
projects/scrap-arena/art/r03/build_r03.py:0
projects/scrap-arena/art/r07/build_r07.py:0
projects/scrap-arena/art/m04/build_m04.py:0
projects/scrap-arena/art/r03/r03_layout.json:0
projects/scrap-arena/art/r07/r07_layout.json:0
projects/scrap-arena/art/m04/m04_layout.json:0
projects/scrap-arena/evidence/m2-bases-4b.md:0
workspace/2026-12-25_scrap-arena/m2-bases-plan.md:1
projects/scrap-arena/game/data/models/r03/r03_wheel.glb:0
projects/scrap-arena/game/data/models/m04/m04_torso.glb:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png:0
<scratch>/r03.blend.raw:0
<scratch>/r07.blend.raw:0
<scratch>/m04.blend.raw:0
> grep -a -c -i -E 'u[t]ente|a[p]pdata|users[/\]' projects/scrap-arena/art/shared/attachments.py projects/scrap-arena/art/shared/base_pipeline.py projects/scrap-arena/art/shared/cel_preview.py projects/scrap-arena/art/shared/verify_base.py projects/scrap-arena/art/shared/tests/test_base_pipeline.py projects/scrap-arena/art/r03/build_r03.py projects/scrap-arena/art/r07/build_r07.py projects/scrap-arena/art/m04/build_m04.py projects/scrap-arena/art/r03/r03_layout.json projects/scrap-arena/art/r07/r07_layout.json projects/scrap-arena/art/m04/m04_layout.json projects/scrap-arena/evidence/m2-bases-4b.md workspace/2026-12-25_scrap-arena/m2-bases-plan.md projects/scrap-arena/game/data/models/r03/r03_wheel.glb projects/scrap-arena/game/data/models/m04/m04_torso.glb workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png <scratch>/r03.blend.raw <scratch>/r07.blend.raw <scratch>/m04.blend.raw
projects/scrap-arena/art/shared/attachments.py:0
projects/scrap-arena/art/shared/base_pipeline.py:0
projects/scrap-arena/art/shared/cel_preview.py:0
projects/scrap-arena/art/shared/verify_base.py:0
projects/scrap-arena/art/shared/tests/test_base_pipeline.py:0
projects/scrap-arena/art/r03/build_r03.py:0
projects/scrap-arena/art/r07/build_r07.py:0
projects/scrap-arena/art/m04/build_m04.py:0
projects/scrap-arena/art/r03/r03_layout.json:0
projects/scrap-arena/art/r07/r07_layout.json:0
projects/scrap-arena/art/m04/m04_layout.json:0
projects/scrap-arena/evidence/m2-bases-4b.md:0
workspace/2026-12-25_scrap-arena/m2-bases-plan.md:1
projects/scrap-arena/game/data/models/r03/r03_wheel.glb:0
projects/scrap-arena/game/data/models/m04/m04_torso.glb:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png:0
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png:0
<scratch>/r03.blend.raw:0
<scratch>/r07.blend.raw:0
<scratch>/m04.blend.raw:0
> printf '%s\n' 'C:/User''s' 'C:\User''s' | grep -c -E 'C:[/]Users|C:[\]Users'
2
> grep -n -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' workspace/2026-12-25_scrap-arena/m2-bases-plan.md | cut -d: -f1
91
> grep -n -i -E 'u[t]ente|a[p]pdata|users[/\]' workspace/2026-12-25_scrap-arena/m2-bases-plan.md | cut -d: -f1
319
> git show HEAD:workspace/2026-12-25_scrap-arena/m2-bases-plan.md | grep -n -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' | cut -d: -f1
91
> git show HEAD:workspace/2026-12-25_scrap-arena/m2-bases-plan.md | grep -n -i -E 'u[t]ente|a[p]pdata|users[/\]' | cut -d: -f1
319
> python -I <scratch>/png_chunks.py workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r03-overlay.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-r07-overlay.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-overlay.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-before-side.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
workspace/2026-12-25_scrap-arena/captures/m2-bases-4b-m04-trim-after-side.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
```

- No pattern is found in any file but the plan.
- The plan has two matches, both on lines this task did not touch and that
  read the same at `HEAD`: line 91 is the commit trailer's no-reply address,
  and line 319 names the environment variable in the Godot command. Neither
  is personal data.
- No PNG has a text chunk. Each `eXIf` chunk holds only the X and Y
  resolution, 72/1 each.

## Findings on the way

- **verify's wording:** the first runs printed "1 shapes", "1 hulls", "at
  each of its 1 placements", and a farthest vertex "0.000 m out" when none
  lay outside. The lines now count in the singular where they should, say
  "at its placement" and "none lies outside them".
- **The hanger's message** now reads "rests on no solid surface of its own
  body type". None of the three builds prints it.
- **Shared machine:** one shell loop ran three `wire_spikes.py` probes, one
  after the other, after a single check for Godot `--bench` and `--editor`
  processes, rather than a check before each. Every other Blender run and
  the import had its own check, run alone. A Godot `--bench` run that
  started during this task's last checks was waited out.

## Open after this task

- **M04's foot sweeps outside the leg's keep-clear box.** The box per leg
  holds the thigh's and shin's sweep, as the brief asks, not the foot's: the
  foot turning ±25° about the ankle reaches 0.421 m below the box's bottom
  and 0.030 m past its outer side (ruling 4's block). This is correct per
  the brief. The game must keep add-ons out of the foot's sweep by another
  rule, or a later task must add it to the keep-clear volumes.
- **M04's hip ports sit 0.26 m above the box's top.** Each hip port's `p` is
  at y 3.25 and the box's top at y 2.99, so an add-on that hangs more than
  0.26 m below its port would enter the leg's sweep. The keep-clear check
  covers ports and anchors, not the add-ons mounted on them.
- **Hulls bigger than their parts** (Step 6): R03's `hoops` and
  `front_fender_<side>` wrap space already claimed or kept clear; R07's
  `mirror_<side>`, `exhaust` and `intake` are small but loose. The game's
  arc reduction will be slightly conservative near them.
- **The thigh plate's bolts** no longer sit within 0.01 m of the hip plate
  (ruling 3); the thigh still meets the torso through its hip lug.
