"""Tests for the shared Scrap Arena base pipeline, on a small fixture.

Run headless from projects/scrap-arena/game:
  blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py [-- <scratch folder>]

It builds the fixture with art/shared/base_pipeline.py into a scratch folder
outside the repository (by default scrap-arena-base-pipeline in the system's
temporary folder), checks the layout, the build report and verify_base on it,
renders it with cel_preview, prints one PASS or FAIL line per check, then
`base pipeline: PASS` and exits 0, or `base pipeline: FAIL` and exits 1.

The fixture, in design space (x right, y up, -z forward, cells of 0.5 m):
  - box, the body type: a 2 x 1 x 1 m block on cells (0..3, 0..1, 0..1). Its
    front (-z) panel is inset by 0.10 m inside a frame. Things that are not
    solid (solid=False) stand in front of it: a tube before its right face's
    lower front cell, a lamp on its upper back left corner, a tube along its
    lower back edge and a tube across one back face, off the face's centre. It
    has a port on its top, a hanger on its right face, a wheel's keep-clear
    cylinder and a keep-clear box over one back face's centre.
  - lump: a block on cell (1, 2, 1) whose foot reaches down into box's cube
    (1, 1, 1), with a lamp on top. Its proxy also covers (2, 1, 1), which box
    claims first, and the core's lowest cell (2, 2, 1). The core, the game's
    2 x 2 x 2 module, sits on cells (2..3, 2..3, 1..2), on box's top.
  - peg: a block on cell (-2, 0, 0) with a plate in front of box's left face,
    placed a second time turned around on cell (5, 0, 1), where the copy's
    plate stands in front of box's right face.

Before that build, the models folder gets a glb no type writes and a file that
is no glb, and the fixture is built once with an export that fails: the
folder must stay as it was. After the real build, only that glb is gone.
"""

import copy
import json
import math
import struct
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
OTHER_FILE = "notes.txt"
MODELS_AFTER = ["box.glb", "lump.glb", OTHER_FILE, "peg.glb"]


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
    from base_pipeline import BaseBuild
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
    build.proxy("box", bm_box((0.0, 0.0, 0.0), (2.0, 1.0, 1.0)))
    build.port("box", "top", PORT["cell"], PORT["p"], PORT["n"], PORT["u"])
    build.hanger("box", "skirt", HANGER["cell"], HANGER["p"], HANGER["n"], HANGER["u"])
    build.keep_clear_cylinder("box", "wheel", (2.6, 0.4, 0.5), (1, 0, 0), 0.35, 0.15)
    build.keep_clear_box("box", "hatch", (0.75, 0.75, 1.0), (0.1, 0.1, 0.1))
    # lump: a block on box, its foot inside box's cube (1, 1, 1).
    build.part("lump", "block", bm_box((0.55, 0.80, 0.55), (0.95, 1.45, 0.95)), "accent")
    build.part("lump", "lamp", bm_box((0.70, 1.45, 0.70), (0.80, 1.49, 0.80)), "lamp", solid=False)
    build.proxy("lump", bm_box((0.5, 0.5, 0.5), (1.5, 1.5, 1.0)))
    build.keep_clear_box("lump", "swing", (0.75, 1.75, 0.75), (0.3, 0.2, 0.3))
    build.pivot("lump", (0.75, 1.0, 0.75), (1, 0, 0), -30.0, 30.0)
    # peg: a block left of box with a plate in front of box's left face.
    build.part("peg", "block", bm_box((-0.95, 0.05, 0.05), (-0.55, 0.45, 0.45)), "track")
    build.part("peg", "plate", bm_box((-0.20, 0.10, 0.10), (-0.12, 0.40, 0.40)), "panel")
    build.proxy("peg", bm_box((-1.0, 0.0, 0.0), (-0.5, 0.5, 0.5)))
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
    checks.check("finish removes the glbs it did not write and keeps its own and the other files",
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
        if not {"model", "cubes", "origin", "ports", "anchors", "keep_clear"} <= set(entry):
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
    if set(pivot) != {"p", "axis", "min_deg", "max_deg"}:
        return False
    if any(not {"type", "cell", "facing"} <= set(e) for e in layout["design"]):
        return False
    return [e.get("mount") for e in layout["design"] if e["type"] == "lump"] == [[1, 1, 1]]


def run_verify(layout, layout_path, blend_path):
    """verify_base's lines for a layout, written to layout_path, and the blend."""
    import verify_base

    layout_path.write_text(json.dumps(layout, indent=1) + "\n", encoding="utf-8", newline="\n")
    return [("PASS " if ok else "FAIL ") + line for ok, line in verify_base.run_checks(layout_path, blend_path)]


def failing(lines):
    return [line for line in lines if line.startswith("FAIL")]


def check_verify(checks, layout, scratch):
    blend = scratch / "fixture.blend"
    base = run_verify(layout, scratch / "verify_base.json", blend)
    print("  verify on the fixture:")
    for line in base:
        print(f"    {line}")
    checks.check("verify passes a port placed on the surface",
                 any(line.startswith("PASS port box/top:") for line in base))
    base_failing = failing(base)
    checks.check("verify passes every other check on the fixture and fails only lump's dropped triangles",
                 len(base_failing) == 1 and base_failing[0].startswith("FAIL lump:") and "dropped" in base_failing[0],
                 f"{base_failing}")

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
    check_verify(checks, layout, scratch)
    check_renders(checks, scratch)
    return checks.failed


if __name__ == "__main__":
    try:
        failed = main()
    except Exception:
        traceback.print_exc()
        failed = -1
    print("base pipeline: PASS" if failed == 0 else "base pipeline: FAIL")
    sys.exit(0 if failed == 0 else 1)
