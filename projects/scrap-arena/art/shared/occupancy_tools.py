"""The tools R03 modelled its occupancy with, for the next base to use.

A base's occupancy (m2-occupancy-design.md, goal 1) is a few convex shapes
that hold its parts. These helpers cut a group of a type's parts, chosen by
the prefix of their names, into pieces along z or round an arc, and give each
piece a prism of the group's outline: its DOP (a polygon bounded by the
points' farthest extent along 16 directions) between their extent along an
axis, grown by a few millimetres, so it holds every vertex and, with the
points where the group's edges cross each seam, every face across it.

  occupy(s, type_id, name, prefixes, side=0, axis="x", split=None)
      declares the prisms on a BaseBuild `s`, for the parts of the type whose
      names start with any prefix, on one side of x = 0 when side is given;
  dop, prism_points, seam_points, part_mesh
      the pieces it is made of.

Coordinates are Godot's: x right, y up, -z forward, in metres.
"""

import math

import bpy

from base_pipeline import bm_points
from modelling import godot


def dop(points, k=16, pad=0.003):
    """The corners of the 2D polygon bounded by points' farthest extent along k
    directions round the plane, grown by pad: it holds every point."""
    dirs = [(math.cos(2 * math.pi * i / k), math.sin(2 * math.pi * i / k)) for i in range(k)]
    reach = [max(p[0] * dx + p[1] * dy for p in points) + pad for dx, dy in dirs]
    corners = []
    for i in range(k):
        j = (i + 1) % k
        (ax, ay), (cx, cy) = dirs[i], dirs[j]
        det = ax * cy - ay * cx
        corners.append(((reach[i] * cy - reach[j] * ay) / det, (ax * reach[j] - cx * reach[i]) / det))
    return corners


# --- Occupancy ------------------------------------------------------------

def part_mesh(type_id, prefixes, side=0):
    """The Godot-space vertices and edges (pairs of vertices) of a type's parts
    whose names start with any of prefixes, on one side of x = 0 when side is
    given."""
    points, edges = [], []
    for obj in bpy.data.collections[type_id].objects:
        name = obj.name.split(".", 1)[1]
        if "slot" not in obj or not any(name.startswith(prefix) for prefix in prefixes):
            continue
        verts = [godot(obj.matrix_world @ vert.co) for vert in obj.data.vertices]
        kept = [side == 0 or p.x * side > 0 for p in verts]
        points += [p for p, keep in zip(verts, kept) if keep]
        edges += [(verts[i], verts[j]) for i, j in (e.vertices for e in obj.data.edges) if kept[i] and kept[j]]
    return points, edges


def seam_points(edges, seam):
    """Where edges cross a seam between two pieces of a split group, so that
    both pieces' hulls hold every face across it, not only its corners: seam is
    ("z", z), the plane at z, or ("arc", (cz, cy), degrees), the half-plane from
    the axis through (cz, cy) along x at that angle from +z towards +y."""
    if seam[0] == "z":
        def side(p):
            return p.z - seam[1]

        def on_half(p):
            return True
    else:
        (cz, cy), angle = seam[1], math.radians(seam[2])

        def side(p):
            return (p.y - cy) * math.cos(angle) - (p.z - cz) * math.sin(angle)

        def on_half(p):
            return (p.z - cz) * math.cos(angle) + (p.y - cy) * math.sin(angle) > 0
    found = []
    for p, q in edges:
        fp, fq = side(p), side(q)
        if fp * fq < 0:
            x = p.lerp(q, fp / (fp - fq))
            if on_half(x):
                found.append(x)
    return found


def prism_points(points, axis="x", pad=0.003):
    """The corners of a prism along an axis that holds points: their DOP across
    it between their extent along it."""
    if axis == "x":
        flat, lo, hi = [(p.z, p.y) for p in points], min(p.x for p in points), max(p.x for p in points)
        return [(x, v, u) for u, v in dop(flat, pad=pad) for x in (lo - pad, hi + pad)]
    flat, lo, hi = [(p.x, p.y) for p in points], min(p.z for p in points), max(p.z for p in points)
    return [(u, v, z) for u, v in dop(flat, pad=pad) for z in (lo - pad, hi + pad)]


def occupy(s, type_id, name, prefixes, side=0, axis="x", split=None):
    """Adds occupancy prisms round a group of a type's parts: one, or one for
    each piece of the group cut along z at the edges of split ("z", edges) or
    round a centre (z, y) at the angles of split ("arc", centre, edges), the
    first and last angles 360 degrees apart. Each piece holds its vertices and
    the points where the group's edges cross its seams, so that neighbouring
    pieces meet across every face that crosses a seam."""
    points, mesh_edges = part_mesh(type_id, prefixes, side)
    if not points:
        raise ValueError(f"{type_id}: no parts for occupancy {name} ({prefixes})")
    if split is None:
        s.occupancy(type_id, bm_points(prism_points(points, axis)), name)
        return
    if split[0] == "z":
        edges = split[1]

        def key(p):
            return p.z

        def seam(edge):
            return ("z", edge)
    else:
        (cz, cy), edges = split[1], split[2]

        def key(p):
            a = math.degrees(math.atan2(p.y - cy, p.z - cz))
            return a + 360 if a < edges[0] else a

        def seam(edge):
            return ("arc", (cz, cy), edge)
    # Round an arc the first and last angles are one half-plane, so the last
    # piece and the first get the same crossings there.
    crossings = {edge: seam_points(mesh_edges, seam(edge)) for edge in edges}
    for i, (a, c) in enumerate(zip(edges, edges[1:])):
        piece = [p for p in points if a - 1e-6 <= key(p) <= c + 1e-6] + crossings[a] + crossings[c]
        if len(piece) >= 4:
            s.occupancy(type_id, bm_points(prism_points(piece, axis)), f"{name}_{i}")
