"""Tests for the shared Scrap Arena base pipeline, on a small fixture.

Run headless from projects/scrap-arena/game:
  blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py [-- <scratch folder>]

It builds the fixture with art/shared/base_pipeline.py into a scratch folder
outside the repository (by default scrap-arena-base-pipeline in the system's
temporary folder), checks the layout (its occupancy shapes too), the build
report and verify_base on it, renders it with cel_preview, prints one PASS or
FAIL line per check, then `base pipeline: PASS` and exits 0, or
`base pipeline: FAIL` and exits 1.

The fixture, in design space (x right, y up, -z forward, cells of 0.5 m):
  - box, the body type: a 2 x 1 x 1 m block on cells (0..3, 0..1, 0..1). Its
    front (-z) panel is inset by 0.10 m inside a frame. Things that are not
    solid (solid=False) stand in front of it: a tube before its right face's
    lower front cell, a lamp on its upper back left corner, a tube along its
    lower back edge and a tube across one back face, off the face's centre. It
    has a port on its top, a hanger on its right face, a wheel's keep-clear
    cylinder and a keep-clear box over one back face's centre. Its occupancy
    is its two proxies: one over the block, grown just over the lamp, the
    tubes at its back and bottom and the port's marker, and one over the tube
    before its right face; neither fills a cell beyond its 16 cubes by the
    claiming threshold.
  - lump: a block on cell (1, 2, 1) whose foot reaches down into box's cube
    (1, 1, 1), with a lamp on top. Its proxy also covers (2, 1, 1), which box
    claims first, and the core's lowest cell (2, 2, 1). Its occupancy is an
    authored box round the block and the lamp, given as its corners and points
    on its edges and a side, which the layout leaves out. The core, the game's
    2 x 2 x 2 module, sits on cells (2..3, 2..3, 1..2), on box's top.
  - peg: a block on cell (-2, 0, 0) with a plate in front of box's left face,
    placed a second time turned around on cell (5, 0, 1), where the copy's
    plate stands in front of box's right face. Its occupancy is two authored
    boxes, one round the block and one round the plate, which lies outside
    its cube.

Before that build, the models folder gets a glb no type writes and a file that
is no glb, and the fixture is built once with an export that fails: the
folder must stay as it was. After the real build, only that glb is gone.
"""

import copy
import json
import math
import re
import struct
import subprocess
import sys
import tempfile
import traceback
from pathlib import Path

import bpy

SHARED = Path(__file__).resolve().parents[1]
FORWARD = (0, 0, -1)
BACKWARD = (0, 0, 1)
DIRECTIONS = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))
BOX_CELLS = {(x, y, z) for x in range(4) for y in range(2) for z in range(2)}
LUMP_CELL = (1, 2, 1)
# The core's cells: the game's core module type, 2 x 2 x 2 cubes, placed on
# its lowest cell CORE_CELL facing -z.
CORE_CELL = (2, 2, 1)
CORE_CELLS = {(x, y, z) for x in (2, 3) for y in (2, 3) for z in (1, 2)}
PEG_CELL = (-2, 0, 0)
PEG_COPY_CELL = (5, 0, 1)
PORT = {"cell": (1, 1, 0), "p": (0.75, 1.0, 0.25), "n": (0, 1, 0), "u": (0, 0, -1)}
HANGER = {"cell": (3, 1, 1), "p": (2.0, 0.75, 0.75), "n": (1, 0, 0), "u": (0, 1, 0)}
# Faces of box that are open but one of whose rays first meets something that
# is not box's solid surface: the tube, the port's marker, peg's plate, the
# plate of peg's turned copy and the tube across a back face off its centre.
BLOCKED_FACES = {((3, 0, 0), (1, 0, 0)), ((1, 1, 0), (0, 1, 0)), ((0, 0, 0), (-1, 0, 0)), ((3, 0, 1), (1, 0, 0)),
                 ((2, 1, 1), (0, 0, 1))}
OFF_CENTRE_FACE = ((2, 1, 1), (0, 0, 1))
# The edges along box's lower back edge, under the tube along it, and the
# corner under the lamp.
BLOCKED_EDGES = {((x, 0, 1), frozenset({(0, -1, 0), (0, 0, 1)})) for x in range(4)}
LAMP_CORNER = ((0, 1, 1), frozenset({(-1, 0, 0), (0, 1, 0), (0, 0, 1)}))
# The face whose centre lies in box's keep-clear box: anchored by its rays, but
# left out because a piece there would be in a moving part's way.
KEEP_CLEAR_FACE = ((1, 1, 1), (0, 0, 1))
VIEWS = ("front", "side", "top", "three_quarter", "overlay")
# What finish leaves in the models folder: the types' glbs and the file that is
# no glb; the planted glb of a type that no longer exists is removed.
STALE_GLB = "gone.glb"
STALE_IMPORT = "gone.glb.import"
KEPT_IMPORT = "box.glb.import"
OTHER_FILE = "notes.txt"
MODELS_AFTER = ["box.glb", KEPT_IMPORT, "lump.glb", OTHER_FILE, "peg.glb"]
# The occupancy shapes, as (low, high) corners of boxes in design space: box's
# proxies, lump's authored box and peg's two authored boxes.
BOX_PROXIES = [((-0.05, -0.04, 0.0), (2.0, 1.05, 1.09)), ((2.0, 0.0, 0.18), (2.18, 0.5, 0.32))]
LUMP_SHAPE = ((0.55, 0.80, 0.55), (0.95, 1.49, 0.95))
LUMP_PROXY = ((0.5, 0.5, 0.5), (1.5, 1.5, 1.0))
PEG_SHAPES = [((-0.95, 0.05, 0.05), (-0.55, 0.45, 0.45)), ((-0.20, 0.10, 0.10), (-0.12, 0.40, 0.40))]
# The anchor a variant adds on box's left face, whose probe lands on peg's plate.
SEAT_ON_PEG = {"id": "face_0_0_0_-x", "kind": "face", "cell": [0, 0, 0], "faces": [[-1, 0, 0]], "offset": 0.2,
               "p": [0.0, 0.25, 0.25], "n": [-1, 0, 0], "u": [0, 1, 0]}
MAX_HULL_POINTS = 64
# Points on the edges and a side of lump's authored box, given with its
# corners: none is a corner of its hull, so the layout keeps none.
LUMP_NON_CORNERS = [(0.75, 0.80, 0.55), (0.55, 1.145, 0.95), (0.75, 1.49, 0.75)]
# A ramp: three cross-sections of a triangular prism along z whose edges
# slope, as a fender's points sampled along it do. The middle section's
# points lie on the prism's edges, and bmesh's convex hull keeps one of them
# as a vertex of zero-area faces; the hull's corners are the end sections'.
RAMP = [(x, 0.9 - 0.13 * z + dy, z) for z in (-0.48, -0.32, -0.16) for x, dy in ((0.0, 0.0), (0.0, 0.03), (0.3, 0.4))]
RAMP_CORNERS = [p for p in RAMP if p[2] != -0.32]


class Checks:
    def __init__(self):
        self.failed = 0

    def check(self, name, ok, detail=""):
        print(f"{'PASS' if ok else 'FAIL'} {name}" + (f" ({detail})" if detail and not ok else ""))
        if not ok:
            self.failed += 1
        return ok


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def build_fixture(scratch):
    """Builds the fixture and returns finish()'s report."""
    import bmesh
    from base_pipeline import BaseBuild, bm_points
    from modelling import bm_box, bm_tube

    build = BaseBuild("fixture", scratch / "models", "res://data/models/fixture", scratch / "fixture_layout.json",
                      scratch / "fixture.blend")
    # box: a body inset at the front, inside a frame of four bars.
    build.part("box", "body", bm_box((0.0, 0.0, 0.10), (2.0, 1.0, 1.0)), "paint", bevel=0.02)
    # The bars reach 0.02 m into the body, so no face ray grazes their edges.
    frame = bm_box((0.0, 0.0, 0.0), (2.0, 0.05, 0.12))
    bm_box((0.0, 0.95, 0.0), (2.0, 1.0, 0.12), bm=frame)
    bm_box((0.0, 0.0, 0.0), (0.05, 1.0, 0.12), bm=frame)
    bm_box((1.95, 0.0, 0.0), (2.0, 1.0, 0.12), bm=frame)
    build.part("box", "frame", frame, "panel")
    build.part("box", "pipe", bm_tube(bmesh.new(), (2.12, 0.05, 0.25), (2.12, 0.45, 0.25), 0.05), "steel",
               solid=False)
    build.part("box", "corner_lamp", bm_box((-0.04, 0.96, 0.96), (0.04, 1.04, 1.04)), "lamp", solid=False)
    build.part("box", "edge_pipe", bm_tube(bmesh.new(), (0.10, 0.0, 1.0), (1.90, 0.0, 1.0), 0.03), "steel",
               solid=False)
    build.part("box", "face_pipe", bm_tube(bmesh.new(), (1.40, 0.55, 1.05), (1.40, 0.95, 1.05), 0.03), "steel",
               solid=False)
    for lo, hi in BOX_PROXIES:
        build.proxy("box", bm_box(lo, hi))
    build.port("box", "top", PORT["cell"], PORT["p"], PORT["n"], PORT["u"])
    build.hanger("box", "skirt", HANGER["cell"], HANGER["p"], HANGER["n"], HANGER["u"])
    build.keep_clear_cylinder("box", "wheel", (2.6, 0.4, 0.5), (1, 0, 0), 0.35, 0.15)
    build.keep_clear_box("box", "hatch", (0.75, 0.75, 1.0), (0.1, 0.1, 0.1))
    # lump: a block on box, its foot inside box's cube (1, 1, 1).
    build.part("lump", "block", bm_box((0.55, 0.80, 0.55), (0.95, 1.45, 0.95)), "accent")
    build.part("lump", "lamp", bm_box((0.70, 1.45, 0.70), (0.80, 1.49, 0.80)), "lamp", solid=False)
    build.proxy("lump", bm_box(*LUMP_PROXY))
    build.occupancy("lump", bm_points(sorted(box_corners(*LUMP_SHAPE)) + LUMP_NON_CORNERS))
    build.keep_clear_box("lump", "swing", (0.75, 1.75, 0.75), (0.3, 0.2, 0.3))
    build.pivot("lump", (0.75, 1.0, 0.75), (1, 0, 0), -30.0, 30.0, parent="box")
    # peg: a block left of box with a plate in front of box's left face.
    build.part("peg", "block", bm_box((-0.95, 0.05, 0.05), (-0.55, 0.45, 0.45)), "track")
    build.part("peg", "plate", bm_box((-0.20, 0.10, 0.10), (-0.12, 0.40, 0.40)), "panel")
    build.proxy("peg", bm_box((-1.0, 0.0, 0.0), (-0.5, 0.5, 0.5)))
    for lo, hi in PEG_SHAPES:
        build.occupancy("peg", bm_box(lo, hi))
    build.place("box", (0, 0, 0), FORWARD)
    build.place("lump", LUMP_CELL, FORWARD, mount=(1, 1, 1))
    build.place("peg", PEG_CELL, FORWARD)
    build.place("peg", PEG_COPY_CELL, BACKWARD)
    return build.finish(["box", "lump", "peg"], ["box"], sorted(CORE_CELLS), {})


class ExportFailed(Exception):
    pass


def check_failed_export(checks, scratch):
    """Plants a stale glb and a file that is no glb in the models folder,
    then builds the fixture with an export that fails: finish must raise and
    leave the folder as it was."""
    import base_pipeline

    models = scratch / "models"
    models.mkdir(parents=True, exist_ok=True)
    (models / STALE_GLB).write_bytes(b"glTF of a type that is gone")
    (models / OTHER_FILE).write_text("not a glb\n", encoding="utf-8", newline="\n")
    (models / STALE_IMPORT).write_text("[remap]\n", encoding="utf-8", newline="\n")
    (models / KEPT_IMPORT).write_text("[remap]\n", encoding="utf-8", newline="\n")
    before = sorted(path.name for path in models.iterdir())

    def failing_export(path, objects):
        raise ExportFailed(path.name)

    export = base_pipeline.export_pieces
    base_pipeline.export_pieces = failing_export
    try:
        build_fixture(scratch)
        raised = False
    except ExportFailed:
        raised = True
    finally:
        base_pipeline.export_pieces = export
    after = sorted(path.name for path in models.iterdir())
    checks.check("a failed export raises and removes no glb from the models folder",
                 raised and after == before and STALE_GLB in after, f"raised {raised}, {before} -> {after}")


def check_stale_glbs(checks, scratch):
    names = sorted(path.name for path in (scratch / "models").iterdir())
    checks.check("finish removes the glbs it did not write and their .import files, and keeps its own glbs, "
                 "their .import files and the other files",
                 names == MODELS_AFTER, f"{names}")


def design_cells(entry):
    origin = entry["origin"]
    return {add(tuple(c), tuple(origin)) for c in entry["cubes"]}


def placed_cells(entry, placement):
    """A type's cells where a placement puts it: facing -z keeps the cubes'
    offsets from its cell, facing +z turns them around (the only two facings
    the fixture uses)."""
    turn = (1, 1, 1) if placement["facing"] == list(FORWARD) else (-1, 1, -1)
    return {tuple(placement["cell"][i] + turn[i] * c[i] for i in range(3)) for c in entry["cubes"]}


def anchors_of(layout, type_id, kinds):
    return [a for a in layout["types"][type_id]["anchors"] if a["kind"] in kinds]


def face_key(anchor):
    return tuple(anchor["cell"]), tuple(tuple(int(round(v)) for v in f) for f in anchor["faces"])


def axis_of(direction):
    return next(i for i in range(3) if direction[i] != 0)


def expected_spanning(faces):
    """The edge and corner anchors expected from a set of anchored faces."""
    by_cell = {}
    for cell, n in faces:
        by_cell.setdefault(cell, []).append(n)
    edges, corners = set(), set()
    for cell, normals in by_cell.items():
        for i, a in enumerate(normals):
            for j, b in enumerate(normals):
                if i < j and axis_of(a) != axis_of(b):
                    edges.add((cell, frozenset((a, b))))
                for k, c in enumerate(normals):
                    if i < j < k and len({axis_of(a), axis_of(b), axis_of(c)}) == 3:
                        corners.add((cell, frozenset((a, b, c))))
    return edges, corners


def check_layout(checks, layout, report):
    types = layout["types"]
    box, lump, peg = types["box"], types["lump"], types["peg"]
    box_cells, lump_cells = design_cells(box), design_cells(lump)
    checks.check("box claims its 16 cells", box_cells == BOX_CELLS and box["origin"] == [0, 0, 0],
                 f"origin {box['origin']}, cells {sorted(box_cells)}")
    checks.check("lump keeps its own cell", lump_cells == {LUMP_CELL} and lump["origin"] == list(LUMP_CELL),
                 f"origin {lump['origin']}, cells {sorted(lump_cells)}")
    checks.check("the cells both proxies fill go to box, first in the build order",
                 {(1, 1, 1), (2, 1, 1)} <= box_cells and not {(1, 1, 1), (2, 1, 1)} & lump_cells)
    placed = set()
    for placement in layout["design"]:
        if placement["type"] in types:
            placed |= placed_cells(types[placement["type"]], placement)
    checks.check("the core cells stay free", not CORE_CELLS & placed and PEG_COPY_CELL in placed)
    cores = [e for e in layout["design"] if e["type"] == "core"]
    checks.check("the design places the core once, on its lowest cell, facing -z",
                 cores == [{"type": "core", "cell": list(CORE_CELL), "facing": list(FORWARD)}], f"{cores}")
    checks.check("peg is modelled once and placed twice, the copy turned around",
                 design_cells(peg) == {PEG_CELL}
                 and [e["facing"] for e in layout["design"] if e["type"] == "peg"] == [list(FORWARD), list(BACKWARD)])

    faces = anchors_of(layout, "box", ("face", "roof"))
    inset = [a for a in faces if face_key(a)[1] == ((0, 0, -1),)]
    checks.check("the inset face's anchors have offset -0.10 +- 0.01",
                 len(inset) == 8 and all(abs(a["offset"] + 0.10) <= 0.01 for a in inset),
                 f"{[(a['cell'], a['offset']) for a in inset]}")
    keys = {(cell, normals[0]) for cell, normals in map(face_key, faces)}
    checks.check("the face behind the tube has no anchor", ((3, 0, 0), (1, 0, 0)) not in keys)
    checks.check("the face behind the turned copy's plate has no anchor", ((3, 0, 1), (1, 0, 0)) not in keys)
    occupied = BOX_CELLS | {LUMP_CELL, PEG_CELL, PEG_COPY_CELL} | CORE_CELLS
    open_faces = {(cell, n) for cell in BOX_CELLS for n in DIRECTIONS if add(cell, n) not in occupied}
    # The faces whose rays all meet box's surface, and those of them anchored.
    surfaced = open_faces - BLOCKED_FACES
    expected = surfaced - {KEEP_CLEAR_FACE}
    roofs_right = all((a["kind"] == "roof") == (face_key(a)[1] == ((0, 1, 0),)) for a in faces)
    checks.check("box has face anchors on its open faces but those behind the tube, the plates, the port's marker "
                 "and the off-centre tube, and the one in the keep-clear box",
                 keys == expected and len(faces) == len(keys) and roofs_right,
                 f"missing {sorted(expected - keys)}, extra {sorted(keys - expected)}")
    checks.check("the tube across a back face off its centre takes that face's anchor and leaves its neighbours'",
                 OFF_CENTRE_FACE in open_faces and OFF_CENTRE_FACE not in keys
                 and {((3, 1, 1), (0, 0, 1)), ((2, 0, 1), (0, 0, 1))} <= keys)
    checks.check("the face whose centre lies in box's keep-clear box has no anchor",
                 KEEP_CLEAR_FACE in open_faces and KEEP_CLEAR_FACE not in keys)
    other = [a for t in ("lump", "peg") for a in types[t]["anchors"]]
    checks.check("no anchors on lump and peg, which are no body types", not other)

    edges_expected, corners_expected = expected_spanning(surfaced)
    edges_expected -= BLOCKED_EDGES
    corners_expected -= {LAMP_CORNER}
    edges = anchors_of(layout, "box", ("edge",))
    corners = anchors_of(layout, "box", ("corner",))
    edge_keys = {(cell, frozenset(normals)) for cell, normals in map(face_key, edges)}
    corner_keys = {(cell, frozenset(normals)) for cell, normals in map(face_key, corners)}
    lamp_faces = {(LAMP_CORNER[0], n) for n in LAMP_CORNER[1]}
    lamp_edges = {(LAMP_CORNER[0], frozenset(pair)) for pair in
                  [(a, b) for a in LAMP_CORNER[1] for b in LAMP_CORNER[1] if a < b]}
    checks.check("the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'",
                 LAMP_CORNER not in corner_keys and lamp_faces <= keys and lamp_edges <= edge_keys)
    under_tube = {((x, 0, 1), n) for x in range(4) for n in ((0, -1, 0), (0, 0, 1))}
    tube_corner = ((0, 0, 1), frozenset({(-1, 0, 0), (0, -1, 0), (0, 0, 1)}))
    checks.check("the tube along box's lower back edge takes the edge anchors along it and leaves the faces and "
                 "the corner beside them",
                 not BLOCKED_EDGES & edge_keys and under_tube <= keys and tube_corner in corner_keys)
    checks.check("every convex edge of box between two anchored faces has an edge anchor with two faces, "
                 "but those under the tube",
                 edge_keys == edges_expected and len(edges) == len(edge_keys)
                 and all(len(a["faces"]) == 2 for a in edges),
                 f"missing {len(edges_expected - edge_keys)}, extra {len(edge_keys - edges_expected)}")
    checks.check("every corner of box with three anchored faces has a corner anchor, but the one under the lamp",
                 corner_keys == corners_expected and corners_expected and len(corners) == len(corner_keys),
                 f"missing {sorted(corners_expected - corner_keys)}, extra {sorted(corner_keys - corners_expected)}")
    offsets = {face_key(a)[0] + face_key(a)[1]: a["offset"] for a in faces}
    spanning_right = True
    for a in edges + corners:
        cell, normals = face_key(a)
        total = [sum(n[i] for n in normals) for i in range(3)]
        length = math.sqrt(sum(t * t for t in total))
        corner = [(cell[i] + 0.5) * 0.5 + total[i] * 0.25 for i in range(3)]
        spanning_right &= all(abs(a["n"][i] - total[i] / length) < 1e-5 for i in range(3))
        spanning_right &= all(abs(a["p"][i] - corner[i]) < 1e-5 for i in range(3))
        spanning_right &= abs(a["offset"] - max(offsets[cell + (n,)] for n in normals)) < 1e-6
    checks.check("edge and corner anchors sit on the grid edge or corner, n the normalised sum of their faces, "
                 "offset their outermost face's", spanning_right)
    units = all(abs(sum(v * v for v in a[k]) - 1.0) < 1e-4 for a in box["anchors"] for k in ("n", "u"))
    perpendicular = all(abs(sum(x * y for x, y in zip(a["n"], a["u"]))) < 1e-4 for a in box["anchors"])
    checks.check("every anchor's n and u are perpendicular unit vectors", units and perpendicular)
    hangers = anchors_of(layout, "box", ("hanger",))
    checks.check("the hanger is a hanger anchor on box's surface",
                 len(hangers) == 1 and hangers[0]["id"] == "skirt" and hangers[0]["p"] == list(HANGER["p"])
                 and abs(hangers[0]["offset"]) <= 0.01, f"{hangers}")

    checks.check("each type's report has pieces == cubes",
                 all(r["pieces"] == r["cubes"] and r["cubes"] == len(types[t]["cubes"]) for t, r in report.items())
                 and set(report) == {"box", "lump", "peg"}, f"{report}")
    checks.check("dropped_triangles counts lump's foot inside box, and nothing of box or peg",
                 report["lump"]["dropped_triangles"] > 0 and report["box"]["dropped_triangles"] == 0
                 and report["peg"]["dropped_triangles"] == 0, f"{report}")
    checks.check("the layout JSON has every key of the interfaces", keys_ok(layout))


def keys_ok(layout):
    if not {"name", "cell_size", "types", "design"} <= set(layout):
        return False
    for type_id, entry in layout["types"].items():
        if not {"model", "cubes", "origin", "ports", "anchors", "keep_clear", "occupancy"} <= set(entry):
            return False
        if any(set(shape) != {"id", "points"} for shape in entry["occupancy"]):
            return False
        if ("pivot" in entry) != (type_id == "lump"):
            return False
        if any(set(port) != {"id", "cell", "p", "n", "u"} for port in entry["ports"]):
            return False
        if any(set(a) != {"id", "kind", "cell", "faces", "offset", "p", "n", "u"} for a in entry["anchors"]):
            return False
        for volume in entry["keep_clear"]:
            shape = {"box": {"id", "shape", "center", "size"},
                     "cylinder": {"id", "shape", "center", "axis", "radius", "half_length"}}.get(volume.get("shape"))
            if set(volume) != shape:
                return False
    pivot = layout["types"]["lump"]["pivot"]
    if set(pivot) != {"p", "axis", "min_deg", "max_deg", "parent"}:
        return False
    if any(not {"type", "cell", "facing"} <= set(e) for e in layout["design"]):
        return False
    return [e.get("mount") for e in layout["design"] if e["type"] == "lump"] == [[1, 1, 1]]


def box_corners(lo, hi, shift=(0.0, 0.0, 0.0)):
    """The eight corners of a box, less a shift, rounded as the layout keeps them."""
    return {tuple(round(c[i] - shift[i], 6) for i in range(3))
            for c in [(x, y, z) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]}


def point_set(points):
    return {tuple(round(float(v), 6) for v in p) for p in points}


def same_points(found, expected, tolerance=1e-5):
    """True when every point of each list lies within tolerance of one of the other's."""
    def near(p, others):
        return any(max(abs(p[i] - q[i]) for i in range(3)) <= tolerance for q in others)
    return all(near(p, expected) for p in found) and all(near(q, found) for q in expected)


def check_hull_corners(checks):
    """A hull keeps its corners only, not a point on one of its edges or
    sides; merged into flat sides, its faces have no corner of 0 or 180
    degrees, where the overlay's wireframe would draw a spike."""
    from base_pipeline import convex_hull, hull_points

    corners = hull_points(RAMP)
    checks.check("a hull's corners leave out the points on its edges",
                 len(corners) == len(RAMP_CORNERS) and same_points(corners, RAMP_CORNERS),
                 f"{sorted(point_set(corners))}")
    bm = convex_hull(RAMP, merge_flat=True)
    angles = sorted(math.degrees(loop.calc_angle()) for face in bm.faces for loop in face.loops)
    sides = len(bm.faces)
    bm.free()
    checks.check("a hull merged into flat sides has the ramp's five sides, no face corner near 0 or 180 degrees",
                 sides == 5 and 1.0 < angles[0] and angles[-1] < 179.0, f"{sides} faces, angles {angles}")


def check_occupancy(checks, layout, scratch):
    """The layout's occupancy: box's proxies, lump's authored box only, peg's
    two authored boxes, every hull small enough and in module space, and peg's
    turned copy's hulls, placed as the game places a copy, on the copy drawn."""
    from base_pipeline import copy_matrix, part_objects, place_hull
    from modelling import godot

    types = layout["types"]
    shapes = {type_id: entry.get("occupancy") or [] for type_id, entry in types.items()}
    checks.check("the layout has occupancy shapes for every type", all(shapes.values()),
                 f"{ {t: len(s) for t, s in shapes.items()} }")
    box_ok = sorted(map(sorted, map(point_set, (s["points"] for s in shapes["box"])))) == sorted(
        sorted(box_corners(lo, hi)) for lo, hi in BOX_PROXIES)
    checks.check("box, with no authored shape, has one shape per proxy, each its proxy's hull",
                 len(shapes["box"]) == len(BOX_PROXIES) and box_ok, f"{shapes['box']}")
    lump_shift = [c * 0.5 for c in LUMP_CELL]
    lump_points = [point_set(s["points"]) for s in shapes["lump"]]
    checks.check("lump has its authored shape only, in its module space, not its proxy, and its corners only, "
                 "not the points given on its edges and side",
                 lump_points == [box_corners(*LUMP_SHAPE, lump_shift)]
                 and box_corners(*LUMP_PROXY, lump_shift) not in lump_points, f"{shapes['lump']}")
    peg_shift = [c * 0.5 for c in PEG_CELL]
    checks.check("peg has its two authored shapes, in its module space",
                 sorted(map(sorted, (point_set(s["points"]) for s in shapes["peg"])))
                 == sorted(sorted(box_corners(lo, hi, peg_shift)) for lo, hi in PEG_SHAPES), f"{shapes['peg']}")
    counts = [len(s["points"]) for found in shapes.values() for s in found]
    checks.check(f"every hull has 4 to {MAX_HULL_POINTS} points", counts and all(4 <= n <= MAX_HULL_POINTS
                                                                                 for n in counts), f"{counts}")

    # peg's turned copy, as cel_preview and the anchors' rays draw it, from
    # the saved .blend: its occupancy shapes and its parts.
    bpy.ops.wm.open_mainfile(filepath=str(scratch / "fixture.blend"))
    copy = next(e for e in layout["design"] if e["type"] == "peg" and tuple(e["cell"]) == PEG_COPY_CELL)
    matrix = copy_matrix(types["peg"]["origin"], copy)
    authored = bpy.data.collections.get("peg_occupancy")
    drawn = [[godot(matrix @ obj.matrix_world @ v.co) for v in obj.data.vertices]
             for obj in (authored.objects if authored else [])]
    placed = [place_hull(copy, s["points"]) for s in shapes["peg"]]
    matched = len(placed) == len(drawn) and all(any(same_points(p, d) for d in drawn) for p in placed)
    parts = [godot(matrix @ obj.matrix_world @ v.co) for obj in part_objects("peg") for v in obj.data.vertices]
    boxes = [(tuple(min(p[i] for p in hull) for i in range(3)), tuple(max(p[i] for p in hull) for i in range(3)))
             for hull in placed]
    held = all(any(all(lo[i] - 1e-5 <= v[i] <= hi[i] + 1e-5 for i in range(3)) for lo, hi in boxes) for v in parts)
    checks.check("peg's turned copy: its hulls, placed through the copy's facing, lie on its drawn occupancy shapes "
                 "and hold its drawn parts", matched and held and parts,
                 f"placed {[sorted(point_set(p)) for p in placed]}, drawn {[sorted(point_set(d)) for d in drawn]}, "
                 f"parts held {held}")


def run_verify(layout, layout_path, blend_path):
    """verify_base's lines for a layout, written to layout_path, and the blend."""
    import verify_base

    layout_path.write_text(json.dumps(layout, indent=1) + "\n", encoding="utf-8", newline="\n")
    return [("PASS " if ok else "FAIL ") + line for ok, line in verify_base.run_checks(layout_path, blend_path)]


def failing(lines):
    return [line for line in lines if line.startswith("FAIL")]


def run_blender(script, *args):
    """Runs a script in a fresh headless Blender and returns (exit code, its output)."""
    done = subprocess.run([bpy.app.binary_path, "-b", "--factory-startup", "-P", str(script), "--", *map(str, args)],
                          capture_output=True, text=True, encoding="utf-8", errors="replace")
    return done.returncode, done.stdout + done.stderr


def check_exit_codes(checks, layout, scratch):
    """A script run with Blender's -P exits 0 after an uncaught exception, so each one must exit 1 itself."""
    import verify_base

    blend = scratch / "fixture.blend"
    layout_path = scratch / "verify_cli.json"
    layout_path.write_text(json.dumps(layout, indent=1) + "\n", encoding="utf-8", newline="\n")
    code, out = run_blender(SHARED / "verify_base.py", scratch / "no_such_layout.json", blend)
    checks.check("verify exits 1 and prints the traceback when the layout path is wrong",
                 code == 1 and "FileNotFoundError" in out, f"{code}: {out[-300:]}")
    code, out = run_blender(SHARED / "verify_base.py", layout_path, scratch / "no_such.blend")
    checks.check("verify exits 1 when the .blend is missing", code == 1, f"{code}: {out[-300:]}")
    code, out = run_blender(SHARED / "verify_base.py", layout_path, blend)
    last = out.strip().splitlines()[-1] if out.strip() else ""
    checks.check("verify exits 1 and ends on `verify fixture: FAIL` for the fixture, which fails lump's dropped check",
                 code == 1 and last == "verify fixture: FAIL", f"{code}: {last}")
    lines, passed = verify_base.summarise("fixture", [(True, "one"), (True, "two")])
    checks.check("verify's summary of passing checks ends on `verify fixture: PASS` and passes",
                 passed and lines[-1] == "verify fixture: PASS" and lines[0] == "PASS one", f"{lines}")
    lines, passed = verify_base.summarise("fixture", [(True, "one"), (False, "two")])
    checks.check("verify's summary with one failing check ends on `verify fixture: FAIL` and fails",
                 not passed and lines[-1] == "verify fixture: FAIL" and lines[1] == "FAIL two", f"{lines}")
    crash = scratch / "crash_main.py"
    crash.write_text(
        f"import sys\nsys.path.insert(0, {str(SHARED)!r})\nfrom base_pipeline import run_main\n\n\n"
        "def main():\n    raise ValueError('finish() refused')\n\n\nrun_main(main)\nprint('reached after the crash')\n",
        encoding="utf-8", newline="\n")
    code, out = run_blender(SHARED / "cel_preview.py", scratch / "no_such.blend", scratch / "preview_out", "x")
    checks.check("cel_preview exits 1 when the .blend is missing", code == 1, f"{code}: {out[-300:]}")
    code, out = run_blender(crash)
    checks.check("run_main exits 1 and prints the traceback when a base script's main raises",
                 code == 1 and "ValueError: finish() refused" in out and "reached after" not in out,
                 f"{code}: {out[-300:]}")


def check_flat_occupancy(checks, scratch):
    """finish refuses an occupancy shape that is flat, even with four corners."""
    from base_pipeline import BaseBuild, bm_points
    from modelling import bm_box

    build = BaseBuild("flat", scratch / "flat_models", "res://data/models/flat", scratch / "flat_layout.json",
                      scratch / "flat.blend")
    build.part("slab", "body", bm_box((0.0, 0.0, 0.0), (1.0, 0.5, 1.0)), "paint")
    build.proxy("slab", bm_box((0.0, 0.0, 0.0), (1.0, 0.5, 1.0)))
    build.occupancy("slab", bm_points([(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]))
    build.place("slab", (0, 0, 0), FORWARD)
    try:
        build.finish(["slab"], [], sorted(CORE_CELLS), {})
        message = None
    except ValueError as error:
        message = str(error)
    checks.check("finish raises for an occupancy shape of four coplanar corners, naming the type and flat",
                 message is not None and "slab" in message and "flat" in message, f"{message}")


WHEELED_CORE = sorted((x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-1, 0))


def build_wheeled(scratch, name, arm_end=-0.495, fender=False, floating=False):
    """A body with a link to a wheel's carrier, for the motion and contact
    checks. The hull is a 1 x 0.5 x 1 m block on cells (-1..0, 0, -1..0); the
    wheel, on cell (-2, 0, 0), has a tyre and a carrier whose face is at
    x -0.502, and a keep-clear cylinder that holds them at +-0.15 m of travel and
    ends between the carrier's face and the hull's wall.
    The hull's link ends on the carrier at x `arm_end`. A fender is a part of
    the hull over the tyre, inside the wheel's keep-clear cylinder; a floating
    part is a hull part 0.1 m from the others. The wheel does not steer."""
    import bmesh
    from base_pipeline import BaseBuild
    from modelling import bm_box, bm_cylinder, bm_tube

    build = BaseBuild(name, scratch / f"{name}_models", f"res://data/models/{name}", scratch / f"{name}_layout.json",
                      scratch / f"{name}.blend")
    build.part("hull", "body", bm_box((-0.5, 0.0, -0.5), (0.5, 0.5, 0.5)), "paint")
    build.part("hull", "arms", bm_tube(bmesh.new(), (-0.30, 0.25, 0.25), (arm_end, 0.25, 0.25), 0.03), "steel")
    if fender:
        build.part("hull", "fender", bm_box((-0.5, 0.46, 0.2), (-0.35, 0.50, 0.3)), "panel")
        build.part("hull", "fender_cap", bm_box((-0.95, 0.46, 0.2), (-0.65, 0.50, 0.3)), "panel")
        build.part("hull", "fender_web", bm_box((-0.7, 0.46, 0.2), (-0.5, 0.50, 0.3)), "panel")
    if floating:
        build.part("hull", "loose", bm_box((-0.1, 0.60, -0.1), (0.1, 0.70, 0.1)), "accent")
    build.proxy("hull", bm_box((-0.5, 0.0, -0.5), (0.5, 0.5, 0.5)))
    build.part("wheel", "tyre", bm_cylinder((-0.75, 0.25, 0.25), "x", 0.2, 0.3, segments=24), "steel")
    build.part("wheel", "carrier", bm_cylinder((-0.561, 0.25, 0.25), "x", 0.249, 0.118, segments=24), "panel")
    build.proxy("wheel", bm_box((-1.0, 0.0, 0.0), (-0.5, 0.5, 0.5)))
    build.keep_clear_cylinder("wheel", "spin", (-0.75, 0.25, 0.25), (1, 0, 0), 0.42, 0.249)
    build.place("hull", (-1, 0, -1), FORWARD)
    build.place("wheel", (-2, 0, 0), FORWARD)
    build.finish(["hull", "wheel"], [], WHEELED_CORE, {})
    return scratch / f"{name}_layout.json"


def wheeled_lines(scratch, name, change=None, **options):
    """verify's contact and wheel motion lines for a wheeled fixture, its
    layout optionally changed."""
    import motion_checks

    motion_checks.WHEELED["wheeled"] = {
        "wheels": ("wheel",), "fixed": ("hull",), "linkage": {"hull": ("arms",)}, "tyre": ("tyre",),
        "volumes": (), "keep_clear_free": True}
    path = build_wheeled(scratch, name, **options)
    layout = json.loads(path.read_text(encoding="utf-8"))
    layout["name"] = "wheeled"
    if change:
        change(layout)
    lines = run_verify(layout, scratch / f"{name}_verify.json", scratch / f"{name}.blend")
    return [line for line in lines if line.startswith(("PASS contact:", "FAIL contact:", "PASS wheel motion",
                                                       "FAIL wheel motion"))]


def check_motion(checks, scratch):
    base = wheeled_lines(scratch, "wheeled")
    print("  contact and wheel motion on the wheeled fixture:")
    for line in base:
        print(f"    {line}")
    checks.check("verify passes contact and every wheel motion check on the wheeled fixture",
                 len(base) >= 6 and not failing(base)
                 and sum(line.startswith("PASS wheel motion") for line in base) == 4, f"{base}")

    def shrink(layout):
        layout["types"]["wheel"]["keep_clear"][0]["radius"] = 0.30

    lines = wheeled_lines(scratch, "wheeled_small_volume", shrink)
    checks.check("verify fails wheel motion when the keep-clear cylinder no longer holds the carrier at full travel",
                 any(line.startswith("FAIL wheel motion") and "outside its keep-clear volumes" in line
                     for line in lines), f"{failing(lines)}")
    lines = wheeled_lines(scratch, "wheeled_far_arm", arm_end=-0.46)
    checks.check("verify fails wheel motion when a linkage end stays 0.04 m from the carrier",
                 any(line.startswith("FAIL wheel motion") and "linkage ends near it stay within" in line
                     for line in lines), f"{failing(lines)}")
    lines = wheeled_lines(scratch, "wheeled_fender", fender=True)
    checks.check("verify fails wheel motion for a fender inside the keep-clear cylinder, and for one the tyre "
                 "rises into",
                 any(line.startswith("FAIL wheel motion") and "other than the linkage" in line for line in lines)
                 and any(line.startswith("FAIL wheel motion") and "cross the moving tyre" in line for line in lines),
                 f"{failing(lines)}")
    lines = wheeled_lines(scratch, "wheeled_floating", floating=True)
    checks.check("verify fails contact for a hull part 0.1 m from the others, naming it",
                 any(line.startswith("FAIL contact: hull:") and "hull.loose" in line for line in lines)
                 and any(line.startswith("FAIL contact: separate group") for line in lines), f"{failing(lines)}")


def check_bad_inputs(checks, scratch):
    """Inputs finish must refuse before it writes anything, and the cut's
    count of faces it cannot rebuild."""
    from base_pipeline import SLOTS, BaseBuild, Cutter, Island
    from mathutils import Vector
    from modelling import bm_box

    def slab(name):
        build = BaseBuild(name, scratch / f"{name}_models", f"res://data/models/{name}",
                          scratch / f"{name}_layout.json", scratch / f"{name}.blend")
        build.part("slab", "body", bm_box((0.0, 0.0, 0.0), (1.0, 0.5, 1.0)), "paint")
        build.proxy("slab", bm_box((0.0, 0.0, 0.0), (1.0, 0.5, 1.0)))
        build.place("slab", (0, 0, 0), FORWARD)
        return build

    def refuses(build, what):
        try:
            build.finish(["slab"], ["slab"], sorted(CORE_CELLS), {})
        except ValueError as error:
            return str(error) if what in str(error) else f"another error: {error}"
        return None

    build = slab("hanger_miss")
    build.hanger("slab", "air", (0, 0, 0), (0.5, 3.0, 0.5), (0, 1, 0), (0, 0, -1))
    message = refuses(build, "air")
    checks.check("finish raises for a hanger whose probe meets no surface, naming it",
                 message is not None and "hanger" in message and "no solid surface" in message, f"{message}")
    build = slab("ghost")
    build.place("ghost", (4, 0, 0), FORWARD)
    message = refuses(build, "ghost")
    checks.check("finish raises for a placement of a type that is not in the build order, naming it",
                 message is not None and "ghost" in message and "placed" in message, f"{message}")
    build = slab("twin_ids")
    build.occupancy("slab", bm_box((0.0, 0.0, 0.0), (1.0, 0.5, 1.0)), name="shell")
    build.occupancy("slab", bm_box((0.1, 0.0, 0.1), (0.9, 0.5, 0.9)), name="shell")
    message = refuses(build, "shell")
    checks.check("finish raises for two occupancy shapes of a type with the same id, naming it",
                 message is not None and "twice" in message, f"{message}")

    slots = [bpy.data.materials.new(f"slot_{i}") for i in range(len(SLOTS) + 1)]
    cutter = Cutter(slots)
    corners = [Vector(c) for c in ((0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0))]
    island = Island(corners, [[0, 1, 2, 3], [0, 1, 2, 3]], 0, [False, False])
    cutter.cut([island], Vector((-1, -1, -1)), Vector((2, 2, 2)))
    checks.check("the cutter counts a face it cannot rebuild", cutter.unbuilt == 1, f"{cutter.unbuilt}")
    cutter.remove()


def check_relative_render(checks, scratch):
    """render_views given a relative folder writes inside it, under the
    working folder, and returns absolute paths."""
    import os
    from cel_preview import render_views

    import shutil

    elsewhere = scratch / "elsewhere"
    for old_run in (elsewhere, scratch / "relative_renders"):
        shutil.rmtree(old_run, ignore_errors=True)
    elsewhere.mkdir()
    before = os.getcwd()
    os.chdir(elsewhere)
    try:
        paths = render_views(scratch / "fixture.blend", "relative_renders", "rel", views=("front",))
    finally:
        os.chdir(before)
    made = elsewhere / "relative_renders" / "rel-front.png"
    stray = scratch / "relative_renders"
    checks.check("render_views resolves a relative folder to the working folder, not the .blend's, and returns "
                 "absolute paths",
                 made.exists() and not stray.exists() and all(Path(p).is_absolute() for p in paths),
                 f"{made.exists()} {stray.exists()} {paths}")


def check_shared_helpers(checks):
    """The helpers the base scripts share: the wheel's mirrored cell and
    occupancy prism, and the occupancy tools of R03's script."""
    from base_pipeline import BACKWARD, SIDES, bm_round, within_hull
    from mathutils import Vector
    from occupancy_tools import dop, prism_points, seam_points
    from wheel_linkage import SEAM_X, mirrored_cell, wheel_occupancy

    checks.check("a left wheel's cell mirrored across x = 0: R03's front (two cells deep), R07's front (three)",
                 mirrored_cell((-2, 0, -4), 2) == (1, 0, -3) and mirrored_cell((-2, 0, -6), 3) == (1, 0, -4),
                 f"{mirrored_cell((-2, 0, -4), 2)} {mirrored_cell((-2, 0, -6), 3)}")
    checks.check("the shared constants: backward is +z and the sides are -1 and 1",
                 BACKWARD == (0, 0, 1) and SIDES == (-1, 1) and SEAM_X == 0.5)
    outer = -1.125
    old = bm_round(((outer - 0.5) / 2, 0.5, -1.5), "x", 0.45, abs(outer + 0.5))
    new = wheel_occupancy(outer, 0.5, -1.5, 0.45)
    same = sorted(tuple(v.co) for v in old.verts) == sorted(tuple(v.co) for v in new.verts)
    old.free()
    new.free()
    checks.check("wheel_occupancy is the round prism from the outer wall to the seam that both wheeled bases drew",
                 same)
    points = [Vector(p) for p in ((0.0, 0.0, 0.0), (1.0, 0.2, 0.1), (0.5, 0.9, 0.3), (0.2, 0.4, 0.8),
                                  (0.7, 0.5, 1.0))]
    corners = prism_points(points, "x")
    checks.check("a prism along x holds every point it was made from, as does one along z",
                 all(within_hull(corners, p) for p in points)
                 and all(within_hull(prism_points(points, "z"), p) for p in points))
    polygon = dop([(0.0, 0.0), (1.0, 0.0), (0.5, 0.8)], k=16, pad=0.003)
    checks.check("a DOP holds every point it bounds",
                 len(polygon) == 16 and max(abs(c) for q in polygon for c in q) < 2.0)
    crossings = seam_points([(Vector((0, 0, -1)), Vector((0, 0, 1))), (Vector((0, 0, 1)), Vector((0, 0, 2)))],
                            ("z", 0.0))
    checks.check("seam_points finds where an edge crosses a z seam, and only that edge",
                 len(crossings) == 1 and abs(crossings[0].z) < 1e-9, f"{crossings}")


def check_verify(checks, layout, scratch):
    blend = scratch / "fixture.blend"
    base = run_verify(layout, scratch / "verify_base.json", blend)
    print("  verify on the fixture:")
    for line in base:
        print(f"    {line}")
    checks.check("verify passes a port placed on the surface",
                 any(line.startswith("PASS port box/top:") for line in base))
    base_failing = failing(base)
    other = [line for line in base_failing if not line.startswith("FAIL contact:")]
    floating = {part for line in base_failing if line.startswith("FAIL contact:")
                for part in re.findall(r"\b(?:box|peg)\.\w+", line)}
    checks.check("verify passes every other check on the fixture and fails only lump's dropped triangles and the "
                 "contact of the parts that are detached on purpose",
                 len(other) == 1 and other[0].startswith("FAIL lump:") and "dropped" in other[0]
                 and floating == {"box.body", "box.pipe", "box.face_pipe", "peg.block", "peg.plate"},
                 f"{other} {sorted(floating)}")

    def variant(name, change):
        changed = copy.deepcopy(layout)
        change(changed)
        lines = run_verify(changed, scratch / f"verify_{name}.json", blend)
        new = [line for line in failing(lines) if line not in base_failing]
        for line in new:
            print(f"    {line}")
        return new

    def port_of(changed):
        return next(p for p in changed["types"]["box"]["ports"] if p["id"] == "top")

    def lift_port(changed):
        port = port_of(changed)
        port["p"] = [port["p"][i] + 0.10 * port["n"][i] for i in range(3)]

    new = variant("port_off", lift_port)
    checks.check("verify fails a port 0.10 m off the surface",
                 len(new) == 1 and new[0].startswith("FAIL port box/top:") and "surface" in new[0], f"{new}")

    def tilt_port(changed):
        port_of(changed)["n"] = [0.7, 0.0, 0.7]

    new = variant("port_tilted", tilt_port)
    checks.check("verify fails a port with normal (0.7, 0, 0.7)",
                 len(new) == 1 and new[0].startswith("FAIL port box/top:") and "axis" in new[0], f"{new}")

    def cell_outside(changed):
        port_of(changed)["cell"] = [1, 3, 0]

    new = variant("port_cell_no_cube", cell_outside)
    checks.check("verify fails a port whose cell is no cube of its type",
                 any(line.startswith("FAIL port cells: box/top:") and "no cube of box" in line for line in new),
                 f"{new}")

    def turn_inward(changed):
        port_of(changed)["n"] = [0, -1, 0]

    new = variant("port_points_in", turn_inward)
    checks.check("verify fails a port whose normal points into a cube of its type",
                 any(line.startswith("FAIL port cells: box/top:") and "points into it" in line for line in new),
                 f"{new}")

    def far_from_cell(changed):
        port_of(changed)["p"] = [0.75, 2.0, 0.25]

    new = variant("port_p_far", far_from_cell)
    checks.check("verify fails a port whose p is more than a cell from its cell's box",
                 any(line.startswith("FAIL port cells: box/top:") and "box of its cell" in line for line in new),
                 f"{new}")

    def beside_the_edge(changed):
        port = port_of(changed)
        port["cell"], port["p"] = [3, 1, 0], [2.01, 1.0, 0.25]

    new = variant("port_beside_edge", beside_the_edge)
    checks.check("verify fails a port 0.01 m beyond the box's edge, where the nearest surface is within reach but "
                 "none lies under it",
                 any(line.startswith("FAIL port box/top:") and "no solid surface under it" in line for line in new),
                 f"{new}")

    def hanger_cell_outside(changed):
        anchor = next(a for a in changed["types"]["box"]["anchors"] if a["kind"] == "hanger")
        anchor["cell"] = [3, 3, 1]

    new = variant("hanger_cell_no_cube", hanger_cell_outside)
    checks.check("verify fails a hanger whose cell is no cube of its type",
                 any(line.startswith("FAIL hanger cells: box/skirt:") and "no cube of box" in line for line in new),
                 f"{new}")

    def place_ghost(changed):
        changed["design"].append({"type": "ghost", "cell": [9, 0, 0], "facing": [0, 0, -1]})

    new = variant("ghost_placement", place_ghost)
    checks.check("verify fails a placement of a type the layout does not have, naming it",
                 any(line.startswith("FAIL design:") and "ghost" in line for line in new), f"{new}")

    def twin_ids(changed):
        shapes = changed["types"]["box"]["occupancy"]
        shapes[1]["id"] = shapes[0]["id"]

    new = variant("occupancy_twin_ids", twin_ids)
    checks.check("verify fails occupancy present for two shapes of a type with the same id",
                 any(line.startswith("FAIL occupancy present: box:") and "same id" in line for line in new),
                 f"{new}")

    checks.check("the layout keeps a pivot's parent type",
                 layout["types"]["lump"]["pivot"].get("parent") == "box", f"{layout['types']['lump']['pivot']}")

    def parent_unknown(changed):
        changed["types"]["lump"]["pivot"]["parent"] = "no_such_type"

    new = variant("pivot_parent_unknown", parent_unknown)
    checks.check("verify fails a pivot whose parent is no type of the layout, naming it",
                 any(line.startswith("FAIL pivots: lump:") and "no_such_type" in line for line in new), f"{new}")

    def parent_loop(changed):
        changed["types"]["lump"]["pivot"]["parent"] = "lump"

    new = variant("pivot_parent_self", parent_loop)
    checks.check("verify fails a pivot that is its own parent",
                 any(line.startswith("FAIL pivots: lump:") and "its own" in line for line in new), f"{new}")

    def parent_loop_elsewhere(changed):
        pivot = changed["types"]["lump"]["pivot"]
        changed["types"]["box"]["pivot"] = dict(pivot, parent="lump")
        changed["types"]["peg"]["pivot"] = dict(pivot, parent="box")
        pivot["parent"] = "box"

    new = variant("pivot_parent_loop", parent_loop_elsewhere)
    checks.check("verify fails, and ends, on a chain of parents that loops without returning to its start",
                 any(line.startswith("FAIL pivots: peg:") and "loop" in line for line in new), f"{new}")

    def flip_inset_offset(changed):
        anchor = next(a for a in changed["types"]["box"]["anchors"]
                      if a["kind"] == "face" and a["n"] == [0, 0, -1] and a["cell"] == [1, 0, 0])
        anchor["offset"] = -anchor["offset"]

    new = variant("offset_flipped", flip_inset_offset)
    checks.check("verify fails an inset anchor whose offset has the wrong sign",
                 len(new) == 1 and new[0].startswith("FAIL box: anchors off:") and "face_1_0_0_-z offset" in new[0],
                 f"{new}")

    checks.check("verify passes the core placed on the core cells",
                 any(line.startswith("PASS core:") for line in base), f"{[l for l in base if 'core' in l]}")

    def move_core(changed):
        cores = [e for e in changed["design"] if e["type"] == "core"]
        if cores:
            cores[0]["cell"] = [2, 2, 0]
        else:
            changed["design"].append({"type": "core", "cell": [2, 2, 0], "facing": list(FORWARD)})

    new = variant("core_moved", move_core)
    checks.check("verify fails a core placed off the core cells",
                 len(new) == 1 and new[0].startswith("FAIL core:"), f"{new}")

    def offset_of(changed, cell, n):
        return next(a["offset"] for a in changed["types"]["box"]["anchors"]
                    if a["kind"] in ("face", "roof") and a["cell"] == list(cell) and a["n"] == list(n))

    def anchor_under_lamp(changed):
        cell, normals = LAMP_CORNER[0], sorted(LAMP_CORNER[1], reverse=True)
        root3, root6 = math.sqrt(3.0), math.sqrt(6.0)
        changed["types"]["box"]["anchors"].append(
            {"id": "corner_0_1_1_-x+y+z", "kind": "corner", "cell": list(cell), "faces": [list(n) for n in normals],
             "offset": max(offset_of(changed, cell, n) for n in normals), "p": [0.0, 1.0, 1.0],
             "n": [-1 / root3, 1 / root3, 1 / root3], "u": [1 / root6, 2 / root6, -1 / root6]})

    new = variant("anchor_under_lamp", anchor_under_lamp)
    checks.check("verify fails a corner anchor whose ray first meets the lamp",
                 len(new) == 1 and new[0].startswith("FAIL box: anchors off:") and "corner_0_1_1_-x+y+z ray" in new[0]
                 and "first meets" in new[0], f"{new}")

    def anchor_behind_tube(changed):
        changed["types"]["box"]["anchors"].append(
            {"id": "face_2_1_1_+z", "kind": "face", "cell": [2, 1, 1], "faces": [[0, 0, 1]], "offset": 0.0,
             "p": [1.25, 0.75, 1.0], "n": [0, 0, 1], "u": [0, 1, 0]})

    new = variant("anchor_behind_tube", anchor_behind_tube)
    checks.check("verify fails a face anchor one of whose rays first meets the off-centre tube",
                 len(new) == 1 and new[0].startswith("FAIL box: anchors off:") and "face_2_1_1_+z ray at" in new[0]
                 and "first meets" in new[0], f"{new}")

    def wheel_on_hanger(changed):
        wheel = next(v for v in changed["types"]["box"]["keep_clear"] if v["id"] == "wheel")
        wheel["center"] = list(HANGER["p"])
        wheel["radius"] = 0.1

    new = variant("hanger_in_cylinder", wheel_on_hanger)
    checks.check("verify fails a hanger inside a keep_clear_cylinder",
                 len(new) == 1 and new[0].startswith("FAIL keep-clear:") and "hanger box/skirt in box/wheel" in new[0],
                 f"{new}")

    def box_on_port(changed):
        # In lump's module space: lump's origin is cell (1, 2, 1), (0.5, 1.0, 0.5) m.
        centre = [PORT["p"][0] - 0.5, PORT["p"][1] - 1.0, PORT["p"][2] - 0.5]
        changed["types"]["lump"]["keep_clear"].append({"id": "reach", "shape": "box", "center": centre,
                                                       "size": [0.2, 0.2, 0.2]})

    new = variant("port_in_box", box_on_port)
    checks.check("verify fails a port inside another type's keep_clear_box",
                 len(new) == 1 and new[0].startswith("FAIL keep-clear:") and "port box/top in lump/reach" in new[0],
                 f"{new}")

    checks.check("verify passes occupancy present and occupancy contains for every type of the fixture",
                 all(any(line.startswith(f"PASS occupancy {check}: {type_id}:") for line in base)
                     for check in ("present", "contains") for type_id in ("box", "lump", "peg")),
                 f"{[line for line in base if 'occupancy' in line]}")

    def lower_lump_top(changed):
        for shape in (changed["types"]["lump"].get("occupancy") or [])[:1]:
            top = max(p[1] for p in shape["points"])
            for p in shape["points"]:
                if abs(p[1] - top) < 1e-9:
                    p[1] -= 0.10

    new = variant("occupancy_short", lower_lump_top)
    found = re.search(r"is (\d+\.\d+) m out", new[0]) if len(new) == 1 else None
    checks.check("verify fails occupancy contains when a part reaches 0.10 m outside every hull, naming the type "
                 "and a distance of 0.10 +- 0.01",
                 found is not None and new[0].startswith("FAIL occupancy contains: lump:")
                 and abs(float(found.group(1)) - 0.10) <= 0.01, f"{new}")

    def drop_peg_shapes(changed):
        changed["types"]["peg"]["occupancy"] = []

    new = variant("occupancy_none", drop_peg_shapes)
    checks.check("verify fails occupancy present for a type with no shape",
                 any(line.startswith("FAIL occupancy present: peg:") for line in new)
                 and all(line.startswith(("FAIL occupancy present: peg:", "FAIL occupancy contains: peg:"))
                         for line in new), f"{new}")

    def drop_pipe_shape(changed):
        shapes = changed["types"]["box"].get("occupancy") or []
        changed["types"]["box"]["occupancy"] = [s for s in shapes if min(p[0] for p in s["points"]) < 1.99]

    new = variant("occupancy_tube_out", drop_pipe_shape)
    found = re.search(r"is (\d+\.\d+) m out", new[0]) if len(new) == 1 else None
    checks.check("verify fails occupancy contains when a solid=False tube lies outside the hulls",
                 found is not None and new[0].startswith("FAIL occupancy contains: box:") and "box.pipe" in new[0]
                 and abs(float(found.group(1)) - 0.17) <= 0.01, f"{new}")

    def two_hulls_with_a_gap(changed):
        """Lump's vertices split into a left and a right hull whose middle lies in neither."""
        import verify_base

        bpy.ops.wm.open_mainfile(filepath=str(blend))
        origin = changed["types"]["lump"]["origin"]
        points = [tuple(v) for _name, found in verify_base.part_vertices("lump", origin) for v in found]
        middle = sorted(p[0] for p in points)[len(points) // 2]
        centre = [sum(p[i] for p in points) / len(points) for i in range(3)]
        left = [p for p in points if p[0] <= middle]
        right = [p for p in points if p[0] > middle]
        # An interior point on each side keeps each hull a solid.
        left.append((min(p[0] for p in left) + 0.05, centre[1], centre[2]))
        right.append((max(p[0] for p in right) - 0.05, centre[1], centre[2]))
        changed["types"]["lump"]["occupancy"] = [{"id": "left", "points": [list(p) for p in left]},
                                                 {"id": "right", "points": [list(p) for p in right]}]
        return verify_base.outside_distances(points, [left, right])

    gap = []
    new = variant("occupancy_gap", lambda changed: gap.extend(two_hulls_with_a_gap(changed)))
    found = re.search(r"is (\d+\.\d+) m out", new[0]) if len(new) == 1 else None
    checks.check("a hull pair that holds every vertex of lump leaves its vertices 0 m outside",
                 len(gap) > 0 and max(gap) <= 0.02, f"{max(gap) if gap else None}")
    checks.check("verify fails occupancy contains for a face whose vertices lie in two hulls and whose middle lies "
                 "in neither, at least 0.10 m out",
                 found is not None and new[0].startswith("FAIL occupancy contains: lump:")
                 and float(found.group(1)) >= 0.10, f"{new}")

    def flatten_box_shape(changed):
        shape = changed["types"]["box"]["occupancy"][0]
        shape["points"] = [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [1.0, 0.0, 1.0], [0.0, 0.0, 1.0]]

    new = variant("occupancy_flat", flatten_box_shape)
    checks.check("verify fails occupancy present for a flat shape, and does not crash on it",
                 any(line.startswith("FAIL occupancy present: box:") and "flat" in line for line in new), f"{new}")

    checks.check("verify passes anchor seats on own type on the fixture",
                 any(line.startswith("PASS anchor seats on own type: box:") for line in base),
                 f"{[line for line in base if 'seats' in line]}")

    def anchor_on_peg(changed):
        changed["types"]["box"]["anchors"].append(copy.deepcopy(SEAT_ON_PEG))

    new = variant("anchor_on_peg", anchor_on_peg)
    seat = [line for line in new if line.startswith("FAIL anchor seats on own type: box:")]
    checks.check("verify fails an anchor whose probe lands on another type's part, naming the anchor and that type",
                 len(seat) == 1 and f"face {SEAT_ON_PEG['id']} seats on peg" in seat[0], f"{new}")


def png_size(path):
    data = path.read_bytes()[:24]
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", data[16:24])


def check_renders(checks, scratch):
    import numpy
    from cel_preview import render_views

    out = scratch / "renders"
    paths = render_views(scratch / "fixture.blend", out, "fixture", overlay=True)
    expected = [out / f"fixture-{view}.png" for view in VIEWS]
    sizes = {path.name: png_size(path) if path.exists() else None for path in expected}
    varied = True
    for path in expected:
        if not path.exists():
            varied = False
            continue
        image = bpy.data.images.load(str(path))
        pixels = numpy.empty(image.size[0] * image.size[1] * 4, dtype=numpy.float32)
        image.pixels.foreach_get(pixels)
        varied &= float(pixels.reshape(-1, 4)[:, :3].std()) > 0.02
        bpy.data.images.remove(image)
    checks.check("render_views renders the five views as non-empty 1600x900 PNGs",
                 [Path(p) for p in paths] == expected and all(s == (1600, 900) for s in sizes.values()) and varied,
                 f"{sizes}, varied {varied}")
    check_overlay_hulls(checks, scratch)


def check_overlay_hulls(checks, scratch):
    """The overlay view draws every type's occupancy hulls at every placement,
    the copy's through its facing, as a green wireframe."""
    from base_pipeline import place_hull
    from cel_preview import OVERLAY
    from modelling import godot

    layout = json.loads((scratch / "fixture_layout.json").read_text(encoding="utf-8"))
    expected = [p for placement in layout["design"] if placement["type"] in layout["types"]
                for shape in layout["types"][placement["type"]].get("occupancy") or []
                for p in place_hull(placement, shape["points"])]
    wire = bpy.data.objects.get("overlay_occupancy")
    drawn = [godot(wire.matrix_world @ v.co) for v in wire.data.vertices] if wire else []
    green = wire is not None and "occupancy" in OVERLAY and wire.data.materials and \
        wire.data.materials[0].name.startswith("overlay_occupancy")
    wired = wire is not None and any(m.type == "WIREFRAME" for m in wire.modifiers)
    checks.check("the overlay draws each placement's occupancy hulls, the turned copy's too, as a green wireframe",
                 bool(expected) and same_points(drawn, expected) and green and wired,
                 f"expected {len(expected)} points, drawn {len(drawn)}, green {green}, wireframe {wired}")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    scratch = Path(args[0]) if args else Path(tempfile.gettempdir()) / "scrap-arena-base-pipeline"
    scratch.mkdir(parents=True, exist_ok=True)
    sys.path.insert(0, str(SHARED))
    checks = Checks()
    check_failed_export(checks, scratch)
    report = build_fixture(scratch)
    check_stale_glbs(checks, scratch)
    layout = json.loads((scratch / "fixture_layout.json").read_text(encoding="utf-8"))
    check_layout(checks, layout, report)
    check_occupancy(checks, layout, scratch)
    check_hull_corners(checks)
    check_flat_occupancy(checks, scratch)
    check_bad_inputs(checks, scratch)
    check_shared_helpers(checks)
    check_verify(checks, layout, scratch)
    check_exit_codes(checks, layout, scratch)
    check_motion(checks, scratch)
    check_renders(checks, scratch)
    check_relative_render(checks, scratch)
    return checks.failed


if __name__ == "__main__":
    try:
        failed = main()
    except Exception:
        traceback.print_exc()
        failed = -1
    print("base pipeline: PASS" if failed == 0 else "base pipeline: FAIL")
    sys.exit(0 if failed == 0 else 1)
