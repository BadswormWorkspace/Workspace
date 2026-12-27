"""Skin anchors of a Scrap Arena base, found by ray casts from its grid faces.

The base pipeline (art/shared/base_pipeline.py) calls generate_face_anchors and
generate_edge_anchors on each body type before cutting it, and
art/shared/verify_base.py measures the anchors again with measure_offset, so
the rule an anchor is made by and the rule it is checked by are the same code.

A face anchor sits on an exterior face of a body type's cube: a face whose
neighbour cell is no cube of the base (nor a core cell). A ray is cast from
the grid face's centre plus n * RAY_START towards -n, for at most RAY_REACH.
The face is anchored only when the first thing the ray meets is a solid part
of a body type, whose surface there faces within MAX_TILT of n; a tube, lamp,
hoop or port marker in the way, or another module, leaves it bare, since a
piece resting there would float. The anchor keeps the grid position (occupancy
stays on the grid) and the offset of the real surface along n: RAY_START less
the hit distance, positive when the surface stands outside the grid face. The
spike on the vehicle measured offsets from -0.37 to +0.16 m.

Edge and corner anchors span two or three anchored faces of the same cube.

Everything here is in the base's design space: Godot's axes, x right, y up,
-z forward, in metres, cell (x, y, z) spanning [x, x + 1] * CELL on each axis.
"""

import math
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


def measure_offset(caster, point, n, body_types):
    """How far the surface seen from outside a point stands out of it along n,
    or None when the ray's first hit is no solid part of a body type facing
    within MAX_TILT of n."""
    n = Vector(n)
    hit = caster.cast(Vector(point) + n * RAY_START, -n, RAY_REACH)
    if hit is None:
        return None
    distance, normal, obj = hit
    if not obj.get("solid", False) or obj.get("module") not in body_types:
        return None
    if normal.length < 1e-9 or normal.angle(n) > MAX_TILT:
        return None
    return RAY_START - distance


def generate_face_anchors(cubes, occupied, caster, body_types):
    """The face and roof anchors of a body type's cubes.

    `cubes` are the type's cells, `occupied` every cell of the base (all
    placements of all types, and the core's), `caster` a SurfaceCaster over the
    whole base as drawn, `body_types` the types skin may rest on."""
    anchors = []
    for cell in sorted(cubes):
        for n in DIRECTIONS:
            if tuple(c + d for c, d in zip(cell, n)) in occupied:
                continue
            p = face_center(cell, n)
            offset = measure_offset(caster, p, n, body_types)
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


def generate_edge_anchors(face_anchors):
    """Edge anchors for each pair of anchored faces of a cube that meet at an
    edge, and corner anchors for each three that meet at a corner.

    An edge or corner anchor sits on the grid edge or corner, with n the
    normalised sum of its faces' normals and the offset of its outermost face,
    so a piece seated at it clears every surface it spans."""
    by_cell = {}
    for anchor in face_anchors:
        by_cell.setdefault(anchor["cell"], {})[anchor["faces"][0]] = anchor["offset"]
    anchors = []
    for cell in sorted(by_cell):
        offsets = by_cell[cell]
        faces = [d for d in DIRECTIONS if d in offsets]
        for pair in combinations(faces, 2):
            if axis_of(pair[0]) != axis_of(pair[1]):
                anchors.append(_spanning("edge", cell, pair, offsets))
        for triple in combinations(faces, 3):
            if len({axis_of(f) for f in triple}) == 3:
                anchors.append(_spanning("corner", cell, triple, offsets))
    return anchors
