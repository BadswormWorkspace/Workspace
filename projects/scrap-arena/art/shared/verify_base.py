"""Check a Scrap Arena base that art/shared/base_pipeline.py built.

  blender -b --factory-startup -P art/shared/verify_base.py -- <layout.json> <blend>

It opens the saved .blend, reads the layout and the exported glbs, measures
everything again from them rather than trusting the build's report, prints
one PASS or FAIL line per check, then `verify <name>: PASS` and exits 0, or
`verify <name>: FAIL` and exits 1. The checks:
  - every glb has exactly one piece per cube;
  - no cube belongs to two types, and the core cells are free, every placement
    of every type counted;
  - the design places the core once, its cubes (the game's core type) on
    exactly the core cells;
  - each type's dropped triangles, cut again from its parts, are at most
    MAX_DROPPED of all its triangles cut: those dropped and those in its glb;
  - each port lies within PORT_REACH of the solid surface of its own type under
    it (along -n, from PORT_RAY_START above), with n one of +-x, +-y, +-z and u
    a unit vector perpendicular to it;
  - each port's and hanger's `cell` is a cube of its type, the cell along its
    n is not (so n points out of the type), and its p lies within a cell of
    that cell's box;
  - each anchor's offset, measured again, is within OFFSET_TOLERANCE, and a
    face, roof or hanger anchor's seat, p + offset * n, lies within as much of
    a solid surface of a body type;
  - by rules of its own, apart from attachments.py: each of a face or roof
    anchor's five rays (its centre and FACE_SPREAD each way along the face's
    axes, from RAY_START out, at most RAY_REACH long) first meets a solid part
    of a body type facing within MAX_TILT_DEGREES of n, and an edge or corner
    anchor's own ray, with no limit of length or tilt, first meets one;
  - anchor seats on own type: at every placement of its type, each anchor's
    seat probe (a face's or roof's centre ray, an edge's or corner's own ray,
    a hanger's ray) first meets a part of the anchor's own type, so no piece
    rests on another module, which may come off without it;
  - no port or anchor lies inside a keep-clear volume: neither its p nor the
    point it seats a piece at, p moved out by its offset along its faces;
  - a pivot's parent, when it has one, is another type of the layout and the
    parents never lead back to the type;
  - occupancy present: every type has at least one occupancy shape, each of 4
    to OCCUPANCY_POINTS points that are not flat (a flat shape has no volume,
    and hull_planes would read it as an infinite slab);
  - occupancy contains: every vertex of every part of a type, solid or not,
    with its modifiers, and every point of its faces, sampled at most
    FACE_SPACING apart, lies inside at least one of the type's occupancy hulls
    within OCCUPANCY_TOLERANCE: vertices alone pass a face that spans the gap
    between two hulls. A failure names the farthest point outside, its part
    and its distance;
  - the whole base, drawn, has at most TRIANGLE_BUDGET triangles, the vehicle's
    budget in evidence/m2-stage-2.md.

Overlaps between a base's own types' occupancy shapes are not checked.

run_checks() does the work and returns the lines, for the pipeline's test.
"""

import json
import math
import struct
import sys
from pathlib import Path

import bpy
import numpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import attachments  # noqa: E402
from attachments import CELL, SurfaceCaster  # noqa: E402
from base_pipeline import (OCCUPANCY_POINTS, SLOTS, Cutter, convex_hull, core_cubes, cut_type,  # noqa: E402
                           drawn_parts, facing_matrix, hull_planes, is_flat, islands_of, part_objects, place_cell,
                           place_point, read_build, run_main, unplace_point)
from modelling import godot  # noqa: E402
from motion_checks import check_contact, check_wheel_motion  # noqa: E402

PORT_REACH = 0.02
PORT_RAY_START = 0.05  # m above p that the ray under a port starts
OFFSET_TOLERANCE = 0.01
MAX_DROPPED = 0.01
TRIANGLE_BUDGET = 120000
EPSILON = 1e-6
# The anchors' ray rules as the brief sets them, kept apart from attachments.py
# so that a change there shows here.
RAY_START = 0.30
RAY_REACH = 0.75
MAX_TILT_DEGREES = 30.0
FACE_SPREAD = 0.15
# How far a part's vertex may lie outside its type's occupancy hulls.
OCCUPANCY_TOLERANCE = 0.02
FACE_SPACING = 0.02  # m, the most between two samples on a face
SAMPLE_CHUNK = 200000  # points measured against the hulls at a time


def read_glb(path):
    """The pieces of a glb: {node name: [triangles of each node so named]}."""
    data = path.read_bytes()
    length, kind = struct.unpack_from("<II", data, 12)
    if data[:4] != b"glTF" or kind != 0x4E4F534A:
        raise ValueError(f"{path.name} is no glb")
    gltf = json.loads(data[20:20 + length])
    accessors = gltf.get("accessors", [])
    pieces = {}
    for node in gltf.get("nodes", []):
        if "mesh" not in node:
            continue
        triangles = 0
        for primitive in gltf["meshes"][node["mesh"]]["primitives"]:
            accessor = primitive.get("indices", primitive["attributes"]["POSITION"])
            triangles += accessors[accessor]["count"] // 3
        pieces.setdefault(node.get("name", ""), []).append(triangles)
    return pieces


def fmt(values):
    return "(" + ", ".join(f"{v:g}" for v in values) + ")"


def is_unit(v):
    return abs(Vector(v).length - 1.0) <= EPSILON


def is_axis(v):
    """True for +-x, +-y and +-z: a unit vector with one component not zero."""
    return is_unit(v) and sum(1 for c in v if abs(c) > EPSILON) == 1


def check_pieces(types, glbs):
    results = []
    for type_id, entry in types.items():
        pieces = glbs.get(type_id)
        name = f"{type_id}.glb"
        if pieces is None:
            results.append((False, f"{type_id}: {name} is missing"))
            continue
        cubes = {"cell_%d_%d_%d" % tuple(c) for c in entry["cubes"]}
        missing = sorted(cubes - set(pieces))
        extra = sorted(set(pieces) - cubes)
        repeated = sorted(n for n, found in pieces.items() if len(found) > 1)
        if missing or extra or repeated:
            results.append((False, f"{type_id}: {name} has cubes with no piece {missing}, pieces with no cube "
                                   f"{extra}, pieces repeated {repeated}"))
        else:
            results.append((True, f"{type_id}: {name} has one piece per cube (cubes: {len(cubes)})"))
    return results


def placed_cells(types, design):
    """{design cell: [type of each placement there]}."""
    owners = {}
    for placement in design:
        entry = types.get(placement["type"])
        if entry is None:
            continue
        for cube in entry["cubes"]:
            owners.setdefault(place_cell(placement, cube), []).append(placement["type"])
    return owners


def check_cubes(types, design, core_cells):
    owners = placed_cells(types, design)
    shared = {cell: found for cell, found in owners.items() if len(found) > 1}
    taken = sorted(cell for cell in map(tuple, core_cells) if cell in owners)
    results = []
    if shared:
        results.append((False, "cubes: cells of two types: "
                               + "; ".join(f"{fmt(c)} {', '.join(found)}" for c, found in sorted(shared.items()))))
    else:
        results.append((True, f"cubes: no cube belongs to two types (cubes placed: {len(owners)})"))
    if taken:
        results.append((False, "cubes: core cells taken: " + "; ".join(f"{fmt(c)} {', '.join(owners[c])}"
                                                                       for c in taken)))
    else:
        results.append((True, f"cubes: the core cells are free (core cells: {len(core_cells)})"))
    return results


def check_core(design, core_cells):
    """The design must place the core once, its cubes on the core cells."""
    placed = [entry for entry in design if entry["type"] == "core"]
    if len(placed) != 1:
        return [(False, f"core: the design places the core {len(placed)} times, not once")]
    entry, core = placed[0], {tuple(c) for c in core_cells}
    cells = {place_cell(entry, cube) for cube in core_cubes()}
    where = f"placed at {fmt(entry['cell'])} facing {fmt(entry['facing'])}"
    if cells != core:
        return [(False, f"core: {where}, it covers {sorted(cells - core)} off the core cells and leaves "
                        f"{sorted(core - cells)} of them")]
    return [(True, f"core: {where}, on the core cells")]


def check_dropped(types, design, core_cells, glbs):
    owners = placed_cells(types, design)
    core = {tuple(c) for c in core_cells}
    slots = [bpy.data.materials.new(f"verify_{slot}") for slot in SLOTS] + [bpy.data.materials.new("verify_cut")]
    cutter = Cutter(slots)
    results = []
    for type_id, entry in types.items():
        origin = entry["origin"]
        cubes = [tuple(c[i] + origin[i] for i in range(3)) for c in entry["cubes"]]
        others = {cell for cell, found in owners.items() if type_id not in found} | core
        islands = islands_of(type_id)
        dropped = cut_type(islands, cubes, others, cutter, keep=False)[1] if islands else 0
        cut = dropped + sum(sum(found) for found in glbs.get(type_id, {}).values())
        share = dropped / cut if cut else 0.0
        results.append((share <= MAX_DROPPED, f"{type_id}: {dropped} of the {cut} triangles cut are dropped "
                                              f"({share * 100:.2f}%, limit {MAX_DROPPED * 100:g}%)"))
    cutter.remove()
    return results


def check_ports(types):
    results = []
    for type_id, entry in types.items():
        if not entry["ports"]:
            continue
        caster = SurfaceCaster([(obj, Matrix.Identity(4)) for obj in part_objects(type_id, solid_only=True)])
        shift = Vector(entry["origin"]) * CELL
        for port in entry["ports"]:
            problems = []
            n, u = port["n"], port["u"]
            # The surface under p along -n, not the nearest one: a port beside
            # an edge is not on the face it names.
            direction = Vector(n).normalized()
            hit = caster.cast(Vector(port["p"]) + shift + direction * PORT_RAY_START, -direction,
                              PORT_RAY_START + PORT_REACH)
            distance = None if hit is None else abs(hit[0] - PORT_RAY_START)
            where = "no solid surface under it" if distance is None else \
                f"{distance:.3f} m from the solid surface of {type_id} under it"
            if distance is None or distance > PORT_REACH:
                problems.append(f"{where} (limit {PORT_REACH:g})")
            if not is_axis(n):
                problems.append(f"n {fmt(n)} is not a unit axis (+-x, +-y or +-z)")
            if not is_unit(u) or abs(Vector(n).dot(Vector(u))) > EPSILON:
                problems.append(f"u {fmt(u)} is not a unit vector perpendicular to n")
            if problems:
                results.append((False, f"port {type_id}/{port['id']}: " + "; ".join(problems)))
            else:
                results.append((True, f"port {type_id}/{port['id']}: {where} (limit {PORT_REACH:g}), "
                                      f"n {fmt(n)} on an axis, u {fmt(u)} perpendicular"))
    return results


def check_port_cells(types):
    """Each port's and hanger's cell is a cube of its type, the cell along its
    n is not, and p lies within a cell of the cell's box."""
    results = []
    for type_id, entry in types.items():
        cubes = {tuple(c) for c in entry["cubes"]}
        marks = [("port", port) for port in entry["ports"]] + \
                [("hanger", a) for a in entry["anchors"] if a["kind"] == "hanger"]
        for kind, mark in marks:
            problems = []
            cell, n = tuple(mark["cell"]), mark["n"]
            if cell not in cubes:
                problems.append(f"its cell {list(cell)} is no cube of {type_id}")
            if is_axis(n):
                beyond = tuple(cell[i] + int(round(n[i])) for i in range(3))
                if beyond in cubes:
                    problems.append(f"the cell along n, {list(beyond)}, is a cube of {type_id}: n points into it")
            lo, hi = Vector(cell) * CELL, (Vector(cell) + Vector((1, 1, 1))) * CELL
            p = Vector(mark["p"])
            away = max(max(lo[i] - p[i], p[i] - hi[i], 0.0) for i in range(3))
            if away > CELL:
                problems.append(f"p {fmt(p)} is {away:.3f} m from the box of its cell (limit {CELL:g})")
            name = f"{kind} cells: {type_id}/{mark['id']}"
            if problems:
                results.append((False, f"{name}: " + "; ".join(problems)))
            else:
                results.append((True, f"{name}: cell {list(cell)} is a cube, the cell along n is free, "
                                      f"p is within {CELL:g} m of it"))
    return results


def measured_offset(caster, anchor, origin, body_types):
    """An anchor's offset measured again, or None when a ray finds no solid
    surface: for an edge or corner, the outermost of its faces'."""
    if anchor["kind"] in ("edge", "corner"):
        cell = tuple(anchor["cell"][i] + origin[i] for i in range(3))
        offsets = [attachments.measure_offset(caster, attachments.face_center(cell, f), f, body_types)
                   for f in anchor["faces"]]
        return None if None in offsets else max(offsets)
    return attachments.measure_offset(caster, Vector(anchor["p"]) + Vector(origin) * CELL, anchor["n"], body_types)


def ray_meets(caster, point, n, body_types, reach, max_tilt_degrees):
    """None when a ray from point + n * RAY_START towards -n first meets a solid
    part of a body type, facing within max_tilt_degrees of n unless that is
    None; otherwise what the ray meets."""
    n = Vector(n).normalized()
    hit = caster.cast(Vector(point) + n * RAY_START, -n, reach)
    if hit is None:
        return "nothing"
    _distance, normal, obj = hit
    if not obj.get("solid", False) or obj.get("module") not in body_types:
        return f"{obj.name}, no solid part of a body type"
    if max_tilt_degrees is not None:
        tilt = math.degrees(normal.angle(n)) if normal.length > EPSILON else 180.0
        if tilt > max_tilt_degrees:
            return f"{obj.name} facing {tilt:.0f} degrees off n"
    return None


def face_ray_points(point, n):
    """A face anchor's ray points: its p, then FACE_SPREAD from it each way
    along the two axes across n."""
    across = [k for k in range(3) if abs(n[k]) < 0.5]
    points = [Vector(point)]
    for k in across:
        for side in (1, -1):
            moved = Vector(point)
            moved[k] += side * FACE_SPREAD
            points.append(moved)
    return points


def check_anchors(types, design, body_types):
    """Measures every anchor's offset again by the anchors' own rule; checks
    apart from that rule that a face, roof or hanger anchor's seat, p + offset
    * n, lies on a solid surface of a body type; and casts the rays of face,
    roof, edge and corner anchors by verify's own rules."""
    origins = {type_id: tuple(entry["origin"]) for type_id, entry in types.items()}
    caster = SurfaceCaster(drawn_parts(list(types), origins, design))
    surfaces = SurfaceCaster([(obj, matrix) for obj, matrix in drawn_parts(list(body_types), origins, design)
                              if obj["solid"]])
    body = set(body_types)
    results = []
    for type_id, entry in types.items():
        if not entry["anchors"]:
            results.append((True, f"{type_id}: no anchors to measure"))
            continue
        shift = Vector(entry["origin"]) * CELL
        problems = []
        for anchor in entry["anchors"]:
            name = f"{anchor['kind']} {anchor['id']}"
            measured = measured_offset(caster, anchor, entry["origin"], body)
            if measured is None:
                problems.append(f"{name} rests on no solid surface of a body type")
                continue
            if anchor["offset"] is None or abs(measured - anchor["offset"]) > OFFSET_TOLERANCE:
                problems.append(f"{name} offset {anchor['offset']} measured {measured:.4f}")
                continue
            p = Vector(anchor["p"]) + shift
            if anchor["kind"] in ("edge", "corner"):
                met = ray_meets(caster, p, anchor["n"], body, sys.float_info.max, None)
                if met:
                    problems.append(f"{name} ray first meets {met}")
                continue
            seat = p + Vector(anchor["n"]) * anchor["offset"]
            distance = surfaces.distance_to(seat)
            if distance is None or distance > OFFSET_TOLERANCE:
                where = "far from any" if distance is None else f"{distance:.3f} m from a"
                problems.append(f"{name} seat {fmt(seat - shift)} is {where} solid surface of a body type")
                continue
            if anchor["kind"] in ("face", "roof"):
                for point in face_ray_points(p, anchor["n"]):
                    met = ray_meets(caster, point, anchor["n"], body, RAY_REACH, MAX_TILT_DEGREES)
                    if met:
                        problems.append(f"{name} ray at {fmt(point - shift)} first meets {met}")
                        break
        if problems:
            results.append((False, f"{type_id}: anchors off: " + "; ".join(problems)))
        else:
            results.append((True, f"{type_id}: {len(entry['anchors'])} anchor offsets measured again within "
                                  f"{OFFSET_TOLERANCE:g} m; face, roof and hanger seats on a solid surface; the "
                                  f"rays of face, roof, edge and corner anchors meet a solid part of a body type"))
    return results


def seat_probe(anchor):
    """The ray an anchor's seat is found by, in module space: (point, n,
    reach). It starts at point + n * RAY_START and runs towards -n."""
    reach = sys.float_info.max if anchor["kind"] in ("edge", "corner") else RAY_REACH
    return Vector(anchor["p"]), Vector(anchor["n"]).normalized(), reach


def counted(n, noun):
    """n and the noun, plural unless n is 1."""
    return f"{n} {noun}" if n == 1 else f"{n} {noun}s"


def check_anchor_seats(types, design):
    """At every placement of a type, each anchor's seat probe must first meet
    a part of the anchor's own type."""
    origins = {type_id: tuple(entry["origin"]) for type_id, entry in types.items()}
    caster = SurfaceCaster(drawn_parts(list(types), origins, design))
    results = []
    for type_id, entry in types.items():
        if not entry["anchors"]:
            continue
        placements = [p for p in design if p["type"] == type_id]
        problems = []
        for placement in placements:
            turn = facing_matrix(placement["facing"])
            where = f" at the placement on {fmt(placement['cell'])}" if len(placements) > 1 else ""
            for anchor in entry["anchors"]:
                point, n, reach = seat_probe(anchor)
                point, n = place_point(placement, point), turn @ n
                hit = caster.cast(point + n * RAY_START, -n, reach)
                landed = None if hit is None else hit[2]
                if landed is None or landed.get("module") != type_id:
                    on = "nothing" if landed is None else f"{landed.get('module', '?')} ({landed.name})"
                    problems.append(f"{anchor['kind']} {anchor['id']} seats on {on}{where}")
        if problems:
            results.append((False, f"anchor seats on own type: {type_id}: " + "; ".join(problems)))
        else:
            at = "at its placement" if len(placements) == 1 else f"at each of its {len(placements)} placements"
            results.append((True, f"anchor seats on own type: {type_id}: the seat probes of its "
                                  f"{counted(len(entry['anchors']), 'anchor')} first meet its own parts, {at}"))
    return results


def inside_volume(volume, point):
    """True when a module-space point lies in a keep-clear volume."""
    d = Vector(point) - Vector(volume["center"])
    if volume["shape"] == "box":
        return all(abs(d[i]) <= volume["size"][i] / 2 for i in range(3))
    axis = Vector(volume["axis"]).normalized()
    along = d.dot(axis)
    return abs(along) <= volume["half_length"] and (d - axis * along).length <= volume["radius"]


def check_keep_clear(types, design):
    volumes = [(type_id, volume, placement) for type_id, entry in types.items() for volume in entry["keep_clear"]
               for placement in design if placement["type"] == type_id]
    found = []
    for type_id, entry in types.items():
        items = [("port", port, [port["p"]]) for port in entry["ports"]]
        for anchor in entry["anchors"]:
            seat = Vector(anchor["p"])
            if anchor["offset"] is not None:
                seat += sum((Vector(f) for f in anchor["faces"]), Vector()) * anchor["offset"]
            items.append((anchor["kind"], anchor, [anchor["p"], seat]))
        for placement in (p for p in design if p["type"] == type_id):
            for kind, item, points in items:
                for owner, volume, volume_placement in volumes:
                    if any(inside_volume(volume, unplace_point(volume_placement, place_point(placement, point)))
                           for point in points):
                        entry_text = f"{kind} {type_id}/{item['id']} in {owner}/{volume['id']}"
                        if entry_text not in found:
                            found.append(entry_text)
    if found:
        return [(False, "keep-clear: " + "; ".join(found))]
    return [(True, f"keep-clear: no port or anchor inside a keep-clear volume (volumes placed: {len(volumes)})")]


def check_occupancy_present(types):
    results = []
    for type_id, entry in types.items():
        shapes = entry.get("occupancy") or []
        sizes = [len(shape.get("points") or []) for shape in shapes]
        bad = [f"{shape.get('id')} has {size} points" if not 4 <= size <= OCCUPANCY_POINTS
               else f"{shape.get('id')} is flat" for shape, size in zip(shapes, sizes)
               if not 4 <= size <= OCCUPANCY_POINTS or is_flat(shape["points"])]
        if not shapes:
            results.append((False, f"occupancy present: {type_id}: no occupancy shape"))
        elif bad:
            results.append((False, f"occupancy present: {type_id}: shapes of 4 to {OCCUPANCY_POINTS} points that "
                                   f"are not flat only: " + "; ".join(bad)))
        elif len({shape.get("id") for shape in shapes}) < len(shapes):
            twice = sorted(i for i in {shape.get("id") for shape in shapes}
                           if [s.get("id") for s in shapes].count(i) > 1)
            results.append((False, f"occupancy present: {type_id}: shapes {twice} share the same id"))
        else:
            listed = ", ".join(f"{shape['id']} {size} points" for shape, size in zip(shapes, sizes))
            results.append((True, f"occupancy present: {type_id}: {counted(len(shapes), 'shape')} ({listed})"))
    return results


def part_vertices(type_id, origin):
    """[(part name, module-space vertices)] of every part of a type, solid or
    not, with its modifiers."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    shift = Vector(origin) * CELL
    found = []
    for obj in part_objects(type_id):
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        found.append((obj.name, [godot(obj.matrix_world @ v.co) - shift for v in mesh.vertices]))
        evaluated.to_mesh_clear()
    return found


def part_samples(type_id, origin, spacing=FACE_SPACING):
    """Points on the faces of every part of a type, solid or not, with its
    modifiers, in module space: each triangle on a barycentric grid at most
    `spacing` apart, its corners and edges included. Returns (points, owner
    index per point, part names, triangle count)."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    shift = numpy.array(origin, dtype=float) * CELL
    chunks, owners, names, triangles = [], [], [], 0
    for obj in part_objects(type_id):
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        verts = numpy.array([tuple(godot(obj.matrix_world @ v.co)) for v in mesh.vertices], dtype=float)
        verts = verts.reshape(-1, 3) - shift
        tris = numpy.array([tuple(t.vertices) for t in mesh.loop_triangles], dtype=int).reshape(-1, 3)
        evaluated.to_mesh_clear()
        if len(verts):  # a loose vertex is a sample too
            chunks.append(verts)
            owners.append(numpy.full(len(verts), len(names)))
        if len(tris):
            a, b, c = verts[tris[:, 0]], verts[tris[:, 1]], verts[tris[:, 2]]
            longest = numpy.maximum.reduce([numpy.linalg.norm(b - a, axis=1), numpy.linalg.norm(c - b, axis=1),
                                            numpy.linalg.norm(a - c, axis=1)])
            steps = numpy.maximum(1, numpy.ceil(longest / spacing)).astype(int)
            for n in numpy.unique(steps):
                pick = steps == n
                uv = numpy.array([(i / n, j / n) for i in range(n + 1) for j in range(n + 1 - i)])
                pa, pb, pc = a[pick], b[pick], c[pick]
                found = (pa[:, None, :] + (pb - pa)[:, None, :] * uv[None, :, 0:1]
                         + (pc - pa)[:, None, :] * uv[None, :, 1:2]).reshape(-1, 3)
                chunks.append(found)
                owners.append(numpy.full(len(found), len(names)))
            triangles += len(tris)
        names.append(obj.name)
    points = numpy.concatenate(chunks) if chunks else numpy.zeros((0, 3))
    return points, (numpy.concatenate(owners) if owners else numpy.zeros(0, dtype=int)), names, triangles


def outside_distances(vertices, hulls):
    """How far each point lies outside the nearest of the hulls (0 inside
    one), each hull given as the corners of a solid convex shape."""
    points = numpy.array([tuple(v) for v in vertices], dtype=float).reshape(-1, 3)
    distances = numpy.zeros(len(points))
    planes, trees = [], {}
    for corners in hulls:
        found = hull_planes(corners)
        planes.append((numpy.array([tuple(n) for n, _d in found], dtype=float).reshape(-1, 3),
                       numpy.array([d for _n, d in found], dtype=float)))
    for start in range(0, len(points), SAMPLE_CHUNK):
        block = points[start:start + SAMPLE_CHUNK]
        # Each hull's farthest plane distance is at most the true distance,
        # and 0 or less inside: the exact distance to a hull's surface is
        # found only for points outside every hull, and only for hulls whose
        # bound is below the best found so far.
        bounds = numpy.array([(block @ normals.T - offsets).max(axis=1) for normals, offsets in planes])
        for i in numpy.nonzero(bounds.min(axis=0) > 0.0)[0]:
            best = numpy.inf
            for k in numpy.argsort(bounds[:, i]):
                if bounds[k, i] >= best:
                    break
                if k not in trees:
                    bm = convex_hull(hulls[k])
                    trees[k] = BVHTree.FromBMesh(bm)
                    bm.free()
                best = min(best, trees[k].find_nearest(Vector(block[i]))[3])
            distances[start + i] = best
    return distances


def check_occupancy_contains(types):
    results = []
    for type_id, entry in types.items():
        hulls = [shape["points"] for shape in entry.get("occupancy") or []
                 if len(shape.get("points") or []) >= 4 and not is_flat(shape["points"])]
        points, owners, names, triangles = part_samples(type_id, entry["origin"])
        if not hulls:
            results.append((False, f"occupancy contains: {type_id}: no solid occupancy hull holds its "
                                   f"{counted(len(names), 'part')}"))
            continue
        distances = outside_distances(points, hulls)
        far = int(numpy.argmax(distances)) if len(distances) else None
        if far is None or distances[far] <= 0.0:
            farthest = "none lies outside them"
        else:
            farthest = (f"the farthest, {fmt(round(c, 3) for c in points[far])} of {names[owners[far]]}, "
                        f"is {distances[far]:.3f} m out")
        out = int(numpy.count_nonzero(distances > OCCUPANCY_TOLERANCE))
        sampled = f"{len(points)} points on the {triangles} triangles of its {counted(len(names), 'part')}"
        if out:
            results.append((False, f"occupancy contains: {type_id}: {out} of its {sampled} (at most "
                                   f"{FACE_SPACING:g} m apart, vertices included) lie more than "
                                   f"{OCCUPANCY_TOLERANCE:g} m outside its {counted(len(hulls), 'hull')}; "
                                   f"{farthest}"))
        else:
            results.append((True, f"occupancy contains: {type_id}: the {sampled} (at most {FACE_SPACING:g} m "
                                  f"apart, vertices included) lie inside its {counted(len(hulls), 'hull')} "
                                  f"within {OCCUPANCY_TOLERANCE:g} m; {farthest}"))
    return results


def check_design(types, design):
    """Every placement names a type of the layout, or the core."""
    unknown = sorted({entry["type"] for entry in design} - set(types) - {"core"})
    if unknown:
        return [(False, f"design: placements of {unknown}, which the layout has no type for")]
    return [(True, f"design: all {len(design)} placements name a type of the layout or the core")]


def check_pivots(types):
    """A pivot's parent, when it names one, is another type of the layout, and
    following the parents from a pivot never comes back to it."""
    results = []
    for type_id, entry in types.items():
        pivot = entry.get("pivot")
        if pivot is None or pivot.get("parent") is None:
            continue
        parent, chain = pivot["parent"], [type_id]
        problems = []
        while parent is not None and not problems:
            if parent == type_id:
                problems.append("it is its own parent" if len(chain) == 1 else
                                f"its parents come back to it: {' -> '.join(chain + [parent])}")
            elif parent in chain:
                problems.append(f"its parents loop: {' -> '.join(chain + [parent])}")
            elif parent not in types:
                problems.append(f"parent {parent} is no type of the layout")
            else:
                chain.append(parent)
                parent = (types[parent].get("pivot") or {}).get("parent")
        if problems:
            results.append((False, f"pivots: {type_id}: " + "; ".join(problems)))
        else:
            results.append((True, f"pivots: {type_id}: hangs from {' -> '.join(chain[1:])}"))
    return results


def check_triangles(types, design, glbs):
    total = sum(sum(sum(found) for found in glbs.get(p["type"], {}).values()) for p in design if p["type"] in types)
    return [(total <= TRIANGLE_BUDGET, f"triangles: the base is drawn with {total} triangles "
                                       f"(budget {TRIANGLE_BUDGET})")]


def run_checks(layout_path, blend_path):
    """Opens the .blend and returns the checks as (passed, line) pairs."""
    layout = json.loads(Path(layout_path).read_text(encoding="utf-8"))
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    build = read_build()
    if build is None:
        return [(False, f"{Path(blend_path).name} holds no build data; build it with base_pipeline.py")]
    types, design = layout["types"], layout["design"]
    models = Path(blend_path).parent / build["models_dir"]
    glbs, results = {}, []
    for type_id in types:
        path = models / f"{type_id}.glb"
        if path.exists():
            glbs[type_id] = read_glb(path)
    results += check_pieces(types, glbs)
    results += check_design(types, design)
    results += check_pivots(types)
    results += check_cubes(types, design, build["core_cells"])
    results += check_core(design, build["core_cells"])
    results += check_dropped(types, design, build["core_cells"], glbs)
    results += check_ports(types)
    results += check_port_cells(types)
    results += check_anchors(types, design, build["body_types"])
    results += check_anchor_seats(types, design)
    results += check_keep_clear(types, design)
    results += check_occupancy_present(types)
    results += check_occupancy_contains(types)
    results += check_triangles(types, design, glbs)
    results += check_contact(types)
    results += check_wheel_motion(layout.get("name"), types, design)
    return results


def summarise(name, results):
    """The lines verify prints for the checks, ending on `verify <name>: PASS|FAIL`, and whether all passed."""
    lines = [f"{'PASS' if ok else 'FAIL'} {line}" for ok, line in results]
    passed = all(ok for ok, _line in results)
    lines.append(f"verify {name}: {'PASS' if passed else 'FAIL'}")
    return lines, passed


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if len(args) != 2:
        print("usage: blender -b --factory-startup -P verify_base.py -- <layout.json> <blend>")
        sys.exit(2)
    name = json.loads(Path(args[0]).read_text(encoding="utf-8")).get("name", Path(args[0]).stem)
    lines, passed = summarise(name, run_checks(args[0], args[1]))
    print("\n".join(lines))
    sys.exit(0 if passed else 1)


if __name__ == "__main__":
    run_main(main)
