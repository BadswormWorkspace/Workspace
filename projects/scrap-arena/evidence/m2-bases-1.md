# M2 bases evidence, task 1: the shared base pipeline

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Blender 5.3.1 (hash 6dba84d904e6), Eevee for the
renders. Source revision: `fd05782` plus the changes of this task, first
committed as `cce3440` and then fixed after the task's review (fix round 1,
below); the commit that last changes this file is the code the results below
describe.

Commands run from `projects/scrap-arena/game/`, with `blender` standing for
Blender 5.3's `blender.exe`, `<card>` for `workspace/2026-12-25_scrap-arena`
and `<scratch>` for a scratch folder outside the repository. The fixture's
glbs, layout, .blend and renders go to `<scratch>`; none of them is in the
repository.

Every result here is an agent check or an agent's look at a Blender render.
None is the owner's acceptance: the owner has not seen a base.

## What the task adds

- `art/shared/base_pipeline.py`: `BaseBuild`, adapted from
  `art/vehicle/build_vehicle.py`, which is unchanged. A base script adds
  parts (each with a material slot and `solid`), proxies, ports (drawn with
  the vehicle's mount marker, whose parts are not solid), hangers, keep-clear
  boxes and cylinders, a pivot and placements, then calls `finish`. It places
  the core in the design, claims the cubes, generates the skin anchors on the
  body types and leaves out those in keep-clear volumes, cuts each type into
  one piece per cube named `cell_x_y_z`, exports `<type>.glb`, writes the
  layout JSON and saves the .blend with the build's data in a text block,
  `base_build.json`.
- `art/shared/attachments.py`: face anchors by five rays from 0.30 m out along
  the face's normal, at most 0.75 m long, from the face's centre and 0.15 m
  from it each way along the face's two axes, each of which must first meet a
  solid part of a body type within 30 degrees of the normal; the offset comes
  from the centre ray. Edge anchors where two anchored faces of a cube meet at
  a convex edge, corner anchors where three meet, each kept only when a ray of
  its own, from its grid edge or corner along the sum of its faces' normals,
  first meets a solid part of a body type, at any length and tilt.
- `art/shared/verify_base.py`: measures the saved base again and prints one
  `PASS` or `FAIL` line per check, then `verify <name>: PASS` or `FAIL`. It
  casts the anchors' rays by rules of its own, apart from `attachments.py`.
- `art/shared/cel_preview.py`: `render_views(blend, out_dir, prefix,
  overlay=False)`, the front, side, top and three-quarter views at 1600x900 in
  the cel-wasteland look of `art/studies/cel_study.py`, and with `overlay` a
  fifth view of the ports (orange), anchors (cyan) and keep-clear volumes (red
  wire).
- `art/shared/tests/test_base_pipeline.py`: the fixture and its checks.
- `art/shared/modelling.py`: gains the vehicle's `bm_lathe`, `bm_sweep` and
  `arch_points`, copied unchanged, for the wheeled bases.

Choices the brief left open:

- A type placed more than once is modelled once, at the placement whose cell
  is its lowest cube (its origin), facing -z. The others are copies, turned
  as `RobotModule.facing_basis` turns them, and they count when cubes are
  claimed, anchors cast, the base checked and drawn. `finish` stops with an
  error when no placement is the modelled one.
- The core is the game's own module type, read from
  `game/data/modules/core.tres` (2 x 2 x 2 cubes). `finish` adds its placement
  to the design, on the lowest core cell facing -z as the vehicle's layout
  has it, unless the base script placed it; either way it stops with an error
  unless the core's cubes are exactly the core cells.
- The layout keeps exactly the keys of the brief. The body types, the core
  cells and the models folder, which `verify_base` and `cel_preview` need,
  are in the .blend's `base_build.json`, not in the layout.
- A hanger's offset is measured like a face anchor's, along its `n` from `p`.
  An edge or corner anchor's offset is the outermost of its faces'.
- A port's marker hides the face anchor under it, as a tube does.
- Keep-clear volumes are tested against an anchor's `p` and against its seat,
  `p` moved out by its offset along its faces, for every placement. Generation
  leaves out each generated anchor so caught on its own: an edge beside a face
  left out stays when its own `p` and seat are clear. A hanger the base script
  declares is kept, and `verify_base` fails it.
- Geometry in a cell that is no cube of the base joins the nearest cube within
  2.5 cells. Geometry in another type's cube, in a core cell or farther away is
  dropped and its triangles counted (the vehicle dropped such bits silently).

## Red

Before any of the shared modules existed:

```text
> blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py -- <scratch>/fixture
Traceback (most recent call last):
  File "...art/shared/tests/test_base_pipeline.py", line 370, in <module>
    failed = main()
  File "...art/shared/tests/test_base_pipeline.py", line 360, in main
    report = build_fixture(scratch)
  File "...art/shared/tests/test_base_pipeline.py", line 72, in build_fixture
    from base_pipeline import BaseBuild
ModuleNotFoundError: No module named 'base_pipeline'
base pipeline: FAIL
```

Exit code 1.

## Green

The fixture, in design space:

- `box`, the body type, a 2 x 1 x 1 m block whose front panel is inset 0.10 m
  inside a frame. In front of it stand things that are not solid: a tube
  before its right face, a lamp on its upper back left corner, a tube along
  its lower back edge and a tube across one back face, 0.15 m off the face's
  centre. It has a port on its top, a hanger on its right face, a wheel's
  keep-clear cylinder and a keep-clear box over the centre of another back
  face.
- `lump`, a block with a lamp on top whose foot reaches down into one of
  `box`'s cubes, with a pivot and a keep-clear box.
- `peg`, a block with a plate in front of `box`'s left face, placed a second
  time turned around, the copy's plate in front of `box`'s right face.
- The core, 2 x 2 x 2 cells on `box`'s top, whose lowest cell `lump`'s proxy
  also covers.

```text
> blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py -- <scratch>/fixture
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
box: 16 pieces for 16 cubes, 1838 triangles, 0 triangles dropped
lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
wrote <scratch>/fixture/fixture_layout.json
saved <scratch>/fixture/fixture.blend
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
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
PASS verify passes the core placed on the core cells
    FAIL core: placed at (2, 2, 0) facing (0, 0, -1), it covers [(2, 2, 0), (2, 3, 0), (3, 2, 0), (3, 3, 0)] off the core cells and leaves [(2, 2, 2), (2, 3, 2), (3, 2, 2), (3, 3, 2)] of them
PASS verify fails a core placed off the core cells
    FAIL box: anchors off: corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type
PASS verify fails a corner anchor whose ray first meets the lamp
    FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
    FAIL keep-clear: face box/face_3_1_1_+x in box/wheel; hanger box/skirt in box/wheel
PASS verify fails a hanger inside a keep_clear_cylinder
    FAIL keep-clear: port box/top in lump/reach
PASS verify fails a port inside another type's keep_clear_box
rendered <scratch>/fixture/renders/fixture-front.png
rendered <scratch>/fixture/renders/fixture-side.png
rendered <scratch>/fixture/renders/fixture-top.png
rendered <scratch>/fixture/renders/fixture-three_quarter.png
rendered <scratch>/fixture/renders/fixture-overlay.png
PASS render_views renders the five views as non-empty 1600x900 PNGs
base pipeline: PASS
```

Exit code 0. The lines indented under `verify on the fixture` are
`verify_base`'s own output, on the fixture and then on its broken variants:
each `FAIL` there is one the test expects. On the fixture itself `verify_base`
fails only `lump`, whose foot inside `box`'s cube is dropped on purpose.

`verify_base` from the command line, on the same fixture:

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- <scratch>/fixture/fixture_layout.json <scratch>/fixture/fixture.blend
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
verify fixture: FAIL
```

Exit code 1, for `lump`'s dropped foot.

## The breaks

Each break is one edit, run with the test command above, then undone; after
each, the SHA-1 sums of the shared files matched those of the green run.
Breaks 1 to 3 are the task's; 4 to 6 break the three fixes of fix round 1.

**1. The solid filter** (`attachments.solid_hit` takes any part of a body
type):

```diff
-    if not obj.get("solid", False) or obj.get("module") not in body_types:
+    if obj.get("module") not in body_types:
```

```text
FAIL the face behind the tube has no anchor
FAIL box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box (missing [], extra [((1, 1, 0), (0, 1, 0)), ((2, 1, 1), (0, 0, 1)), ((3, 0, 0), (1, 0, 0))])
FAIL the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
FAIL the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
FAIL the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
FAIL every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube (missing 0, extra 7)
FAIL every corner of box with three anchored faces has a corner anchor, but the one under the lamp (missing [], extra [((0, 1, 1), frozenset({(-1, 0, 0), (0, 0, 1), (0, 1, 0)})), ((3, 0, 0), frozenset({(1, 0, 0), (0, -1, 0), (0, 0, -1)}))])
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL box: anchors off: roof roof_1_1_0_+y seat (0.75, 1.036, 0.25) is 0.036 m from a solid surface of a body type; face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type; face face_3_0_0_+x seat (2.16755, 0.25, 0.25) is 0.168 m from a solid surface of a body type; edge edge_0_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type; corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type; edge edge_1_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type; edge edge_2_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type; edge edge_3_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type'])
base pipeline: FAIL
```

The faces behind the tubes and under the port's marker get anchors, with the
edges and corners beside them, and `verify_base` finds those anchors' seats
off a solid surface. Exit code 1.

**2. The offset sign** (`attachments.measure_offset` returns `distance -
RAY_START`):

```diff
-    return None if distance is None else RAY_START - distance
+    return None if distance is None else distance - RAY_START
```

```text
FAIL the inset face's anchors have offset -0.10 +- 0.01 ([([0, 0, 0], 0.1), ([0, 1, 0], 0.1), ([1, 0, 0], 0.1), ([1, 1, 0], 0.1), ([2, 0, 0], 0.1), ([2, 1, 0], 0.1), ([3, 0, 0], 0.1), ([3, 1, 0], 0.1)])
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL box: anchors off: face face_0_0_0_-z seat (0.25, 0.25, -0.1) is 0.200 m from a solid surface of a body type; face face_0_1_0_-z seat (0.25, 0.75, -0.1) is 0.200 m from a solid surface of a body type; face face_1_0_0_-z seat (0.75, 0.25, -0.1) is 0.200 m from a solid surface of a body type; face face_1_1_0_-z seat (0.75, 0.75, -0.1) is 0.200 m from a solid surface of a body type; face face_2_0_0_-z seat (1.25, 0.25, -0.1) is 0.200 m from a solid surface of a body type; face face_2_1_0_-z seat (1.25, 0.75, -0.1) is 0.200 m from a solid surface of a body type; face face_3_0_0_-z seat (1.75, 0.25, -0.1) is 0.200 m from a solid surface of a body type; face face_3_1_0_-z seat (1.75, 0.75, -0.1) is 0.200 m from a solid surface of a body type'])
base pipeline: FAIL
```

The inset face's anchors get +0.10 m, and `verify_base` finds their seats
0.20 m in front of the panel. Exit code 1.

**3. The keep-clear check** (`verify_base.inside_volume` finds nothing):

```diff
+    return False
```

```text
FAIL verify fails a hanger inside a keep_clear_cylinder ([])
FAIL verify fails a port inside another type's keep_clear_box ([])
base pipeline: FAIL
```

The hanger inside the cylinder and the port inside `lump`'s box pass. Exit
code 1.

**4. The core placement** (`finish` does not add it to the design):

```diff
-            self.design.append(entry)
+            pass
```

```text
FAIL the design places the core once, on its lowest cell, facing -z ([])
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL core: the design places the core 0 times, not once', 'FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)'])
FAIL verify passes the core placed on the core cells (['PASS cubes: the core cells are free (core cells: 8)', 'FAIL core: the design places the core 0 times, not once'])
base pipeline: FAIL
```

Exit code 1.

**5a. The edge and corner rays** (`generate_edge_anchors` keeps every
candidate):

```diff
+    return candidates
-    return [anchor for anchor in candidates
-            if solid_hit(caster, anchor["p"], anchor["n"], body_types, reach=None, max_tilt=None) is not None]
```

```text
FAIL the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
FAIL the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
FAIL every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube (missing 0, extra 4)
FAIL every corner of box with three anchored faces has a corner anchor, but the one under the lamp (missing [], extra [((0, 1, 1), frozenset({(-1, 0, 0), (0, 0, 1), (0, 1, 0)}))])
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL box: anchors off: edge edge_0_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type; corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type; edge edge_1_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type; edge edge_2_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type; edge edge_3_0_1_-y+z ray first meets box.edge_pipe, no solid part of a body type'])
base pipeline: FAIL
```

The corner under the lamp and the edges under the tube get anchors, and
`verify_base`'s own rays find the tube. Exit code 1.

**5b. A face's outer rays** (`face_offset` casts the centre ray only):

```diff
-    if offset is None or any(solid_hit(caster, point, n, body_types) is None for point in points[1:]):
+    if offset is None:
```

```text
FAIL box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box (missing [], extra [((2, 1, 1), (0, 0, 1))])
FAIL the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type'])
base pipeline: FAIL
```

The face behind the off-centre tube gets an anchor, and `verify_base`'s own
rays find the tube. Exit code 1.

**6. Leaving out anchors in keep-clear volumes** (`inside_keep_clear` in
`base_pipeline.py` finds nothing):

```diff
+    return False
```

```text
FAIL box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box (missing [], extra [((1, 1, 1), (0, 0, 1))])
FAIL the face whose centre lies in box's keep-clear box has no anchor
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL keep-clear: face box/face_1_1_1_+z in box/hatch'])
base pipeline: FAIL
```

The face under the keep-clear box gets an anchor, and `verify_base` fails it.
Exit code 1.

## Fix round 1

The task's review passed it on the spec and asked for three fixes:

1. The layout's design had no core placement, which the game needs
   (`robot_body.gd` reports a design without a core), and nothing tied one to
   the core cells.
2. Edge and corner anchors had no ray of their own, and a face rested on one
   ray at its centre, so a lamp on a corner, a tube along an edge or a tube
   across a face off its centre left anchors where a piece would float.
3. Generated anchors were not filtered against keep-clear volumes, so a body
   face in a wheel's sweep failed `verify_base` and only reshaping the body
   could clear it.

The new checks were written first, with the fixture's core, lamp, tubes and
keep-clear box; the frame's bars were deepened from 0.10 to 0.12 m, so that no
face ray, 0.10 m in from a cell's side, grazes a bar's edge. Run on `cce3440`,
the new checks failed and the old ones passed:

```text
PASS the core cells stay free
FAIL the design places the core once, on its lowest cell, facing -z ([])
FAIL box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box (missing [], extra [((1, 1, 1), (0, 0, 1)), ((2, 1, 1), (0, 0, 1))])
FAIL the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
FAIL the face whose centre lies in box's keep-clear box has no anchor
FAIL the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
FAIL the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
FAIL every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube (missing 0, extra 4)
FAIL every corner of box with three anchored faces has a corner anchor, but the one under the lamp (missing [], extra [((0, 1, 1), frozenset({(-1, 0, 0), (0, 0, 1), (0, 1, 0)}))])
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL keep-clear: face box/face_1_1_1_+z in box/hatch'])
FAIL verify passes the core placed on the core cells (['PASS cubes: the core cells are free (core cells: 8)'])
FAIL verify fails a core placed off the core cells ([])
FAIL verify fails a corner anchor whose ray first meets the lamp ([])
FAIL verify fails a face anchor one of whose rays first meets the off-centre tube ([])
base pipeline: FAIL
```

After fix 1 (the core placed in the design, `verify_base`'s core check):

```text
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
FAIL box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box (missing [], extra [((1, 1, 1), (0, 0, 1)), ((2, 1, 1), (0, 0, 1))])
FAIL the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
FAIL the face whose centre lies in box's keep-clear box has no anchor
FAIL the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
FAIL the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
FAIL every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube (missing 0, extra 4)
FAIL every corner of box with three anchored faces has a corner anchor, but the one under the lamp (missing [], extra [((0, 1, 1), frozenset({(-1, 0, 0), (0, 0, 1), (0, 1, 0)}))])
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL keep-clear: face box/face_1_1_1_+z in box/hatch'])
PASS verify passes the core placed on the core cells
PASS verify fails a core placed off the core cells
FAIL verify fails a corner anchor whose ray first meets the lamp ([])
FAIL verify fails a face anchor one of whose rays first meets the off-centre tube ([])
base pipeline: FAIL
```

After fix 2 (five face rays, the edge and corner rays, `verify_base`'s own
ray rules):

```text
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
FAIL box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box (missing [], extra [((1, 1, 1), (0, 0, 1))])
PASS the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
FAIL the face whose centre lies in box's keep-clear box has no anchor
PASS the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
PASS the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
PASS every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube
PASS every corner of box with three anchored faces has a corner anchor, but the one under the lamp
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL keep-clear: face box/face_1_1_1_+z in box/hatch'])
PASS verify passes the core placed on the core cells
PASS verify fails a core placed off the core cells
PASS verify fails a corner anchor whose ray first meets the lamp
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
base pipeline: FAIL
```

After fix 3 (anchors in keep-clear volumes left out), the green run above.

## Findings on the way

- **A surface on the grid was cut twice.** The first green run had `box`
  dropping 24 triangles against 1484 in its pieces, so `verify_base` failed it.
  `box`'s top face lies on y = 1.0 m, the boundary with `lump`'s cube and the
  core cell. The vehicle's cut grows every cell by 0.1 mm, so the face was cut
  once into `box`'s cube and again, as a sliver, into each cell above, where it
  was dropped or joined to a cube a second time. A cell that is no cube of the
  type is now cut 0.1 mm smaller on the sides it shares with the type's cubes
  (`cutting_box`). On the next run `box` dropped nothing and its pieces went
  from 1484 to 1228 triangles.
- **`verify_base`'s offset check shared the ray code.** Break 2 at first
  failed only the test's own check of the inset face: `verify_base` measured
  the offsets again with the same `measure_offset`, so it agreed with the
  wrong sign. It now also checks, without the rays, that each face, roof and
  hanger anchor's seat, `p + offset * n`, lies within 0.01 m of a solid surface
  of a body type. Breaks 1 and 2 above fail that check too. The test gained a
  variant with one inset anchor's offset flipped in the layout.
- **The lamp slot could not render.** Rendering `art/vehicle/vehicle.blend`
  with `cel_preview` (into `<scratch>` only) stopped with a `TypeError` in the
  emission material of `lamp`, a slot without wear. After the fix the vehicle
  renders in the four views, its lamps lit, with its wheel once, because the
  vehicle's .blend holds no build data to place copies by. The fixture's
  `lump` now carries a lamp, so the test's renders cover the slot.
- **The dropped share** is of all the triangles a type's cut makes, kept and
  dropped, not of those kept only, so it cannot pass 100 %.

## Capture

`<card>/captures/m2-bases-1-fixture-overlay.png`, Blender render, not the game,
from the green run above:

![The fixture's overlay view](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-1-fixture-overlay.png)

The fixture from the front left and above, on cracked ground under a warm
sky, with three-band toon light, hard-edged rust and dark outlines. `box` is
the rust-red block with the tan frame round its inset front panel; `lump` is
the yellow block on its top, with its lit lamp; `peg` is the dark cube at the
lower right, beside the plate in front of `box`'s left face. The lit square on
`box`'s upper back left corner, at the right of the picture, is the corner
lamp, and that corner has no anchor. The overlay: the orange port glyph on
`box`'s top over the mount marker, an arrow up along `n` and a short tick
forward along `u`; cyan anchors, small cubes at their seats with a stalk along
`n`, on `box`'s open faces, edges and corners, those of the front on the inset
panel and none on the marker; red wireframes for the wheel's keep-clear
cylinder at `box`'s right end, on the left of the picture, and for `lump`'s
swing box above it. The back face's tubes and keep-clear box face away from
this view, and the core, a game module with no mesh in the fixture, is not
drawn.

## Open after this task

- **The game does not read the new keys yet.** `game/tools/apply_model_layout.gd`
  reads each type's model, cubes and muzzle and the design, and ignores ports,
  anchors, keep_clear and pivot. No base was imported into Godot in this task;
  Task 2 runs the first import, which also places the core from the design.
- **Parts must stay in their type's cubes.** Geometry in another type's cube
  or a core cell is dropped, and `verify_base` fails a type that drops more
  than 1 % of its cut, so the bases of Tasks 2 to 4 must keep each type's parts
  inside its own cubes and out of the core.
- **Each type is modelled at its origin.** A base script must place every type
  once at its lowest cube's cell, facing -z.
- **Edge and corner seats** are not checked against the surface, because a
  bevelled edge lies inside the grid edge; their offset is measured again and
  their own ray checked.
- **Blender's messages.** Opening a .blend that `bpy.data.libraries.write`
  saved prints `Warning: Library file, loading empty scene`, as
  `art/vehicle/vehicle.blend` does; the scene loads whole. The glTF exporter
  prints its `INFO` lines.
- **The look** of `cel_preview.py` is the study's, with a wasteland colour for
  each material slot chosen by the agent. The owner has not seen it on a base.
