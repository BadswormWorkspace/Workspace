"""Skin anchors of a Scrap Arena base, found by ray casts from its grid faces.

The base pipeline (art/shared/base_pipeline.py) calls generate_face_anchors and
generate_edge_anchors on each body type before cutting it.
art/shared/verify_base.py measures the offsets again with measure_offset and
checks the rays by rules of its own.

A face anchor sits on an exterior face of a body type's cube: a face whose
neighbour cell is no cube of the base (nor a core cell). Five rays are cast,
each from a point of the grid face plus n * RAY_START towards -n, for at most
RAY_REACH: one from the face's centre and one FACE_SPREAD from it each way
along the face's two axes. The face is anchored only when the first thing
each ray meets is a solid part of a body type, whose surface there faces
within MAX_TILT of n; a tube, lamp, hoop or port marker in the way of any of
them, or another module, leaves it bare, since a piece resting there would
float. The centre ray is the anchor's seat and must meet a part of the
anchor's own type, since a piece seated on another module would lose its rest
when that module comes off. The anchor keeps the grid position (occupancy
stays on the grid) and the offset of the real surface along n at the centre:
RAY_START less the centre ray's hit distance, positive when the surface stands
outside the grid face. The spike on the vehicle measured offsets from -0.37 to
+0.16 m.

Edge and corner anchors span two or three anchored faces of the same cube,
and each casts a ray of its own, from its grid edge or corner plus n *
RAY_START towards -n, with no limit of length or tilt so that bevels pass. It
is kept only when that ray, its seat, first meets a solid part of its own
type, so a lamp on a corner or a tube along an edge leaves that corner or edge
bare.

Everything here is in the base's design space: Godot's axes, x right, y up,
-z forward, in metres, cell (x, y, z) spanning [x, x + 1] * CELL on each axis.
"""

import math
import sys
from itertools import combinations

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from modelling import b, godot

# The grid's cell, in metres.
CELL = 0.5
# Rays start this far outside a grid face and reach this far towards it.
RAY_START = 0.30
RAY_REACH = 0.75
# The most a surface may face away from the grid face's normal to be anchored.
MAX_TILT = math.radians(30.0)
# A face's four outer rays start this far from its centre along its two axes.
FACE_SPREAD = 0.15
UP = (0, 1, 0)
# The six face normals, in the order anchors list them.
DIRECTIONS = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))


class SurfaceCaster:
    """Ray casts and nearest points on part objects, in design space.

    `placed` lists (object, matrix) pairs: the object's evaluated mesh, with
    its modifiers, is taken where its own transform puts it and then moved by
    the matrix, a Blender-space transform (the identity for a part where it was
    modelled, a placement's transform for a copy)."""

    def __init__(self, placed):
        depsgraph = bpy.context.evaluated_depsgraph_get()
        verts, triangles, self.owners = [], [], []
        for obj, matrix in placed:
            evaluated = obj.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            mesh.calc_loop_triangles()
            world = matrix @ obj.matrix_world
            start = len(verts)
            verts.extend(world @ v.co for v in mesh.vertices)
            for triangle in mesh.loop_triangles:
                triangles.append([start + i for i in triangle.vertices])
                self.owners.append(obj)
            evaluated.to_mesh_clear()
        self.tree = BVHTree.FromPolygons(verts, triangles) if triangles else None

    def cast(self, origin, direction, distance):
        """The first hit of a ray, as (distance, surface normal, object), or None."""
        if self.tree is None:
            return None
        location, normal, index, hit = self.tree.ray_cast(b(*origin), b(*direction), distance)
        if location is None:
            return None
        return hit, godot(normal), self.owners[index]

    def distance_to(self, point):
        """How far a point is from the nearest surface, or None with no surface."""
        if self.tree is None:
            return None
        location, _normal, _index, distance = self.tree.find_nearest(b(*point))
        return None if location is None else distance


def cell_center(cell):
    return Vector([(c + 0.5) * CELL for c in cell])


def face_center(cell, n):
    """The centre of a cell's face whose outward normal is n."""
    return cell_center(cell) + Vector(n) * (CELL / 2)


def reference(n):
    """An anchor's reference direction u: up (+y) made perpendicular to n, or
    forward (-z) when n points up or down."""
    n = Vector(n)
    up = Vector((0.0, 0.0, -1.0)) if abs(n.y) > 0.99 else Vector((0.0, 1.0, 0.0))
    return (up - n * up.dot(n)).normalized()


def solid_hit(caster, point, n, body_types, reach=RAY_REACH, max_tilt=MAX_TILT):
    """The distance a ray from point + n * RAY_START towards -n travels to its
    first hit, or None when that hit is no solid part of a body type. With
    reach None the ray has no limit of length; with max_tilt None the surface
    hit may face any way, otherwise it must face within max_tilt of n."""
    n = Vector(n).normalized()
    hit = caster.cast(Vector(point) + n * RAY_START, -n, sys.float_info.max if reach is None else reach)
    if hit is None:
        return None
    distance, normal, obj = hit
    if not obj.get("solid", False) or obj.get("module") not in body_types:
        return None
    if max_tilt is not None and (normal.length < 1e-9 or normal.angle(n) > max_tilt):
        return None
    return distance


def measure_offset(caster, point, n, body_types):
    """How far the surface seen from outside a point stands out of it along n,
    or None when the ray's first hit is no solid part of a body type facing
    within MAX_TILT of n."""
    distance = solid_hit(caster, point, n, body_types)
    return None if distance is None else RAY_START - distance


def face_points(cell, n):
    """The points a face anchor's rays are cast at: the face's centre first,
    then FACE_SPREAD from it each way along the face's two axes."""
    centre = face_center(cell, n)
    axes = [Vector([1.0 if i == k else 0.0 for i in range(3)]) for k in range(3) if k != axis_of(n)]
    return [centre] + [centre + axis * side * FACE_SPREAD for axis in axes for side in (1, -1)]


def seat_types(own_type, body_types):
    """The types an anchor of own_type may seat on: its own, if a body type."""
    return {own_type} & set(body_types)


def face_offset(caster, cell, n, body_types, own_type):
    """A face's offset, from its centre ray, or None when any of its rays
    first meets something other than a solid part of a body type facing
    within MAX_TILT of n, or when the centre ray, the seat, meets one of
    another type than own_type."""
    points = face_points(cell, n)
    offset = measure_offset(caster, points[0], n, seat_types(own_type, body_types))
    if offset is None or any(solid_hit(caster, point, n, body_types) is None for point in points[1:]):
        return None
    return offset


def generate_face_anchors(cubes, occupied, caster, body_types, own_type):
    """The face and roof anchors of a body type's cubes.

    `cubes` are the type's cells, `occupied` every cell of the base (all
    placements of all types, and the core's), `caster` a SurfaceCaster over the
    whole base as drawn, `body_types` the types skin may rest on, `own_type`
    the type whose cubes they are, the only one its anchors may seat on."""
    anchors = []
    for cell in sorted(cubes):
        for n in DIRECTIONS:
            if tuple(c + d for c, d in zip(cell, n)) in occupied:
                continue
            p = face_center(cell, n)
            offset = face_offset(caster, cell, n, body_types, own_type)
            if offset is None:
                continue
            anchors.append({"kind": "roof" if n == UP else "face", "cell": tuple(cell), "faces": [n],
                            "offset": offset, "p": p, "n": Vector(n), "u": reference(n)})
    return anchors


def axis_of(direction):
    return next(i for i in range(3) if direction[i] != 0)


def _spanning(kind, cell, faces, offsets):
    total = sum((Vector(f) for f in faces), Vector())
    n = total.normalized()
    return {"kind": kind, "cell": cell, "faces": list(faces), "offset": max(offsets[f] for f in faces),
            "p": cell_center(cell) + total * (CELL / 2), "n": n, "u": reference(n)}


def generate_edge_anchors(face_anchors, caster, body_types, own_type):
    """Edge anchors for each pair of anchored faces of a cube that meet at an
    edge, and corner anchors for each three that meet at a corner, each kept
    only when its own ray first meets a solid part of own_type, a body type.

    An edge or corner anchor sits on the grid edge or corner, with n the
    normalised sum of its faces' normals and the offset of its outermost face,
    so a piece seated at it clears every surface it spans."""
    by_cell = {}
    for anchor in face_anchors:
        by_cell.setdefault(anchor["cell"], {})[anchor["faces"][0]] = anchor["offset"]
    candidates = []
    for cell in sorted(by_cell):
        offsets = by_cell[cell]
        faces = [d for d in DIRECTIONS if d in offsets]
        for pair in combinations(faces, 2):
            if axis_of(pair[0]) != axis_of(pair[1]):
                candidates.append(_spanning("edge", cell, pair, offsets))
        for triple in combinations(faces, 3):
            if len({axis_of(f) for f in triple}) == 3:
                candidates.append(_spanning("corner", cell, triple, offsets))
    return [anchor for anchor in candidates
            if solid_hit(caster, anchor["p"], anchor["n"], seat_types(own_type, body_types), reach=None,
                         max_tilt=None) is not None]
