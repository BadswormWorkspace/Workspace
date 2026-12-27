# M2 bases evidence, task 1: the shared base pipeline

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Blender 5.3.1 (hash 6dba84d904e6), Eevee for the
renders. Source revision: `fd05782` plus the changes of this task; the commit
that adds this file is the code the results below describe.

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
  boxes and cylinders, a pivot and placements, then calls `finish`. It claims
  the cubes, generates the skin anchors on the body types, cuts each type
  into one piece per cube named `cell_x_y_z`, exports `<type>.glb`, writes the
  layout JSON and saves the .blend with the build's data in a text block,
  `base_build.json`.
- `art/shared/attachments.py`: face anchors by a ray from 0.30 m out along
  the face's normal, at most 0.75 m long, that must first meet a solid part of
  a body type within 30 degrees of the normal; edge anchors where two
  anchored faces of a cube meet at a convex edge, corner anchors where three
  meet.
- `art/shared/verify_base.py`: measures the saved base again and prints one
  `PASS` or `FAIL` line per check, then `verify <name>: PASS` or `FAIL`.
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
- The layout keeps exactly the keys of the brief. The body types, the core
  cells and the models folder, which `verify_base` and `cel_preview` need,
  are in the .blend's `base_build.json`, not in the layout.
- A hanger's offset is measured like a face anchor's, along its `n` from `p`.
  An edge or corner anchor's offset is the outermost of its faces'.
- A port's marker hides the face anchor under it, as a tube does.
- Keep-clear volumes are tested against an anchor's `p` and against its seat,
  `p` moved out by its offset along its faces, for every placement.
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

The fixture, in design space: `box`, the body type, a 2 x 1 x 1 m block whose
front panel is inset 0.10 m inside a frame, with a `solid=False` tube in front
of its right face, a port on its top, a hanger on its right face and a wheel's
keep-clear cylinder; `lump`, a block with a lamp on top whose foot reaches
down into one of `box`'s cubes, with a pivot and a keep-clear box; `peg`, a
block with a plate in front of `box`'s left face, placed a second time turned
around, the copy's plate in front of `box`'s right face; a core cell above
`box` that `lump`'s proxy also covers.

```text
> blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py -- <scratch>/fixture
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: 16 pieces for 16 cubes, 1228 triangles, 0 triangles dropped
lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
wrote <scratch>/fixture/fixture_layout.json
saved <scratch>/fixture/fixture.blend
PASS box claims its 16 cells
PASS lump keeps its own cell
PASS the cells both proxies fill go to box, first in the build order
PASS the core cell stays free
PASS peg is modelled once and placed twice, the copy turned around
PASS the inset face's anchors have offset -0.10 +- 0.01
PASS the face behind the tube has no anchor
PASS the face behind the turned copy's plate has no anchor
PASS box has face anchors on its open faces but those behind the tube, the plates and the port's marker
PASS no anchors on lump and peg, which are no body types
PASS every convex edge of box between two anchored faces has an edge anchor with two faces
PASS every corner of box with three anchored faces has a corner anchor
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
    PASS cubes: the core cells are free (core cells: 1)
    PASS box: 0 of the 1228 triangles cut are dropped (0.00%, limit 1%)
    FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
    PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
    PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
    PASS box: 63 anchor offsets measured again within 0.01 m, the face, roof and hanger seats on a solid surface
    PASS lump: no anchors to measure
    PASS peg: no anchors to measure
    PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 2)
    PASS triangles: the base is drawn with 1304 triangles (budget 120000)
PASS verify passes a port placed on the surface
PASS verify passes every other check on the fixture and fails only lump's dropped triangles
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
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
PASS cubes: the core cells are free (core cells: 1)
PASS box: 0 of the 1228 triangles cut are dropped (0.00%, limit 1%)
FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS box: 63 anchor offsets measured again within 0.01 m, the face, roof and hanger seats on a solid surface
PASS lump: no anchors to measure
PASS peg: no anchors to measure
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 2)
PASS triangles: the base is drawn with 1304 triangles (budget 120000)
verify fixture: FAIL
```

Exit code 1, for `lump`'s dropped foot.

## The three breaks

Each break is one edit, run with the test command above, then undone; after
each, the SHA-1 sums of the shared files matched those of the green run.

**1. The solid filter** (`attachments.measure_offset` takes any part of a body
type):

```diff
-    if not obj.get("solid", False) or obj.get("module") not in body_types:
+    if obj.get("module") not in body_types:
```

```text
FAIL the face behind the tube has no anchor
FAIL box has face anchors on its open faces but those behind the tube, the plates and the port's marker (missing [], extra [((1, 1, 0), (0, 1, 0)), ((3, 0, 0), (1, 0, 0))])
FAIL every convex edge of box between two anchored faces has an edge anchor with two faces (missing 0, extra 3)
FAIL every corner of box with three anchored faces has a corner anchor (missing [], extra [((3, 0, 0), frozenset({(1, 0, 0), (0, -1, 0), (0, 0, -1)}))])
FAIL verify passes every other check on the fixture and fails only lump's dropped triangles (['FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)', 'FAIL box: anchors off: roof roof_1_1_0_+y seat (0.75, 1.036, 0.25) is 0.036 m from a solid surface of a body type; face face_3_0_0_+x seat (2.16755, 0.25, 0.25) is 0.168 m from a solid surface of a body type'])
base pipeline: FAIL
```

The faces behind the tube and under the port's marker get anchors, with the
edges and the corner beside them, and `verify_base` finds those anchors' seats
on the tube and the marker, 0.168 m and 0.036 m off a solid surface. Exit code
1.

**2. The offset sign** (`attachments.measure_offset` returns `distance -
RAY_START`):

```diff
-    return RAY_START - distance
+    return distance - RAY_START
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

`<card>/captures/m2-bases-1-fixture-overlay.png`, Blender render, not the game:

![The fixture's overlay view](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-1-fixture-overlay.png)

The fixture from the front left and above, on cracked ground under a warm
sky, with three-band toon light, hard-edged rust and dark outlines. `box` is
the rust-red block with the tan frame round its inset front panel; `lump` is
the yellow block on its top, with the lit lamp; `peg` is the dark cube at the
lower right, beside the plate in front of `box`'s left face. The overlay: the
orange port glyph on `box`'s top over the mount marker, an arrow up along `n`
and a short tick forward along `u`; cyan anchors, small cubes at their seats
with a stalk along `n`, on `box`'s open faces, edges and corners, those of the
front on the inset panel and none on the marker; red wireframes for the
wheel's keep-clear cylinder at `box`'s right end, on the left of the picture,
and for `lump`'s swing box above it.

## Open after this task

- **The game does not read the new keys yet.** `game/tools/apply_model_layout.gd`
  reads each type's model, cubes and muzzle and the design, and ignores ports,
  anchors, keep_clear and pivot. No base was imported into Godot in this task;
  Task 2 runs the first import.
- **Parts must stay in their type's cubes.** Geometry in another type's cube
  or a core cell is dropped, and `verify_base` fails a type that drops more
  than 1 % of its cut, so the bases of Tasks 2 to 4 must keep each type's parts
  inside its own cubes and out of the core.
- **Each type is modelled at its origin.** A base script must place every type
  once at its lowest cube's cell, facing -z.
- **Edge and corner anchors** are checked by measuring their offset again; their
  seat is not checked against the surface, because a bevelled edge lies inside
  the grid edge.
- **Blender's messages.** Opening a .blend that `bpy.data.libraries.write`
  saved prints `Warning: Library file, loading empty scene`, as
  `art/vehicle/vehicle.blend` does; the scene loads whole. The glTF exporter
  prints its `INFO` lines.
- **The look** of `cel_preview.py` is the study's, with a wasteland colour for
  each material slot chosen by the agent. The owner has not seen it on a base.
