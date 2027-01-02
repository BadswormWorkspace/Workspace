"""Shapes, materials and scene helpers shared by the Scrap Arena Blender scripts.

The building kit (art/kit/build_kit.py), the base pipeline
(art/shared/base_pipeline.py) and the base scripts (art/r03/build_r03.py,
art/r07/build_r07.py) import them. The tank and the vehicle scripts
(art/tank/build_tank.py, art/vehicle/build_vehicle.py) still carry their own
copies of the same helpers, which this module was taken from; they can import
it the next time they change.

Coordinates are Godot's: x right, y up, -z forward, in metres. Blender is z
up and -y forward, so b() turns a Godot point into a Blender one.
"""

import math

import bmesh
import bpy
from mathutils import Matrix, Vector


# --- Coordinates -------------------------------------------------------------

def b(x, y, z):
    """A Godot point as a Blender point (Blender is z up, -y forward)."""
    return Vector((x, -z, y))


def to_game(v):
    """A Blender point in the game's axes (x right, y up, -z forward), the inverse of b()."""
    return Vector((v[0], v[2], -v[1]))


godot = to_game  # the older name, until the other recipes drop it


# --- Materials ---------------------------------------------------------------

def linear(srgb):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


def make_material(name, srgb, metallic, roughness):
    material = bpy.data.materials.new(name)
    color = (*linear(srgb), 1.0)
    principled = material.node_tree.nodes["Principled BSDF"]
    principled.inputs["Base Color"].default_value = color
    principled.inputs["Metallic"].default_value = metallic
    principled.inputs["Roughness"].default_value = roughness
    material.diffuse_color = color
    return material


# --- Shapes (bmesh, Godot coordinates) ----------------------------------------

def bm_box(lo, hi, bm=None):
    bm = bm or bmesh.new()
    mn = Vector((lo[0], -hi[2], lo[1]))
    mx = Vector((hi[0], -lo[2], hi[1]))
    result = bmesh.ops.create_cube(bm, size=1.0)
    for vert in result["verts"]:
        vert.co = Vector(mn[i] + (vert.co[i] + 0.5) * (mx[i] - mn[i]) for i in range(3))
    return bm


def bm_oriented_box(bm, center, axes):
    """A box from its centre and three half-extent vectors, in Godot space."""
    corners = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                p = Vector(center) + Vector(axes[0]) * sx + Vector(axes[1]) * sy + Vector(axes[2]) * sz
                corners.append(bm.verts.new(b(*p)))
    faces = [bm.faces.new([corners[i] for i in face])
             for face in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return bm


def bm_box_between(bm, p0, p1, width, height, up=(0.0, 1.0, 0.0)):
    """A bar of a width and a height from one Godot point to another."""
    p0, p1 = Vector(p0), Vector(p1)
    along = (p1 - p0) / 2
    side = along.cross(Vector(up)).normalized()
    if side.length < 1e-6:
        side = Vector((1.0, 0.0, 0.0))
    normal = side.cross(along).normalized()
    return bm_oriented_box(bm, (p0 + p1) / 2, (along, side * width / 2, normal * height / 2))


AXIS_ROTATION = {
    "y": Matrix.Identity(4),
    "x": Matrix.Rotation(math.pi / 2, 4, "Y"),
    "z": Matrix.Rotation(math.pi / 2, 4, "X"),
}


def bm_cylinder(center, axis, radius, length, segments=24, bm=None, radius_end=None):
    bm = bm or bmesh.new()
    result = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segments, radius1=radius,
                                   radius2=radius if radius_end is None else radius_end, depth=length)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(b(*center)) @ AXIS_ROTATION[axis], verts=result["verts"])
    for face in {f for v in result["verts"] for f in v.link_faces}:
        face.smooth = len(face.verts) == 4
    return bm


def bm_tube(bm, p0, p1, radius, segments=10, radius_end=None):
    """A round bar from one Godot point to another."""
    start, end = b(*p0), b(*p1)
    direction = end - start
    result = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segments, radius1=radius,
                                   radius2=radius if radius_end is None else radius_end, depth=direction.length)
    turn = Vector((0.0, 0.0, 1.0)).rotation_difference(direction.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((start + end) / 2) @ turn, verts=result["verts"])
    for face in {f for v in result["verts"] for f in v.link_faces}:
        face.smooth = len(face.verts) == 4
    return bm


def bm_prism(points, axis, start, end, top_points=None, bm=None):
    """A prism from a profile in the plane across an axis, between two values
    along it: (z, y) across x, (x, z) across y, (x, y) across z. top_points
    gives a different profile at the end, for a tapered shape."""
    bm = bm or bmesh.new()

    def point(a, c, t):
        if axis == "x":
            return b(t, c, a)
        if axis == "y":
            return b(a, t, c)
        return b(a, c, t)

    low = [bm.verts.new(point(a, c, start)) for a, c in points]
    high = [bm.verts.new(point(a, c, end)) for a, c in (top_points or points)]
    faces = [bm.faces.new(low), bm.faces.new(list(reversed(high)))]
    for i in range(len(points)):
        j = (i + 1) % len(points)
        faces.append(bm.faces.new([low[i], low[j], high[j], high[i]]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return bm


def bm_lathe(bm, center, profile, segments, out=-1.0, smooth=True):
    """A closed surface turned round an axis along x through a Godot point,
    from a closed profile of (radius, offset) points; the offset runs along
    x, positive towards `out`."""
    rings = []
    for k in range(segments):
        t = 2 * math.pi * k / segments
        rings.append([bm.verts.new(b(center[0] + out * d, center[1] + r * math.cos(t), center[2] + r * math.sin(t)))
                      for r, d in profile])
    faces = []
    for k in range(segments):
        a, c = rings[k], rings[(k + 1) % segments]
        for i in range(len(profile)):
            j = (i + 1) % len(profile)
            face = bm.faces.new([a[i], a[j], c[j], c[i]])
            face.smooth = smooth
            faces.append(face)
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return bm


def bm_sweep(bm, stations):
    """A closed bar through stations, each a loop of Godot points with the same
    count, capped at both ends."""
    loops = [[bm.verts.new(b(*p)) for p in station] for station in stations]
    faces = [bm.faces.new(loops[0]), bm.faces.new(list(reversed(loops[-1])))]
    for a, c in zip(loops, loops[1:]):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            faces.append(bm.faces.new([a[i], a[j], c[j], c[i]]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return bm


def arch_points(cz, cy, radius, bottom, count=14):
    """Points (z, y) round a wheel arch, from the back of the opening at a
    height over the top to its front, centred on (cz, cy)."""
    start = math.asin(max(-1.0, min(1.0, (bottom - cy) / radius)))
    points = []
    for i in range(count + 1):
        t = start + (math.pi - 2 * start) * i / count
        points.append((cz + radius * math.cos(t), cy + radius * math.sin(t)))
    return points


def bolts(bm, points, axis, radius=0.022, length=0.03, segments=6):
    """Hexagonal bolt heads at Godot points, along an axis."""
    for p in points:
        bm_cylinder(p, axis, radius, length, segments=segments, bm=bm)
    return bm


# --- Tubes, springs, numbers and bolt heads of the M2 bases ----------------------
# Taken unchanged from art/r03/build_r03.py, which R07 shares them with; only
# the digits table gained the digits R03 did not need.

def box(bm, a, c):
    """A box between two corners given in any order."""
    return bm_box(tuple(min(p, q) for p, q in zip(a, c)), tuple(max(p, q) for p, q in zip(a, c)), bm)


def rounded_path(points, bend, steps=4):
    """A polyline with each inner corner replaced by a curve of `bend` metres."""
    points = [Vector(p) for p in points]
    path = [points[0]]
    for i in range(1, len(points) - 1):
        before, corner, after = points[i - 1], points[i], points[i + 1]
        a = corner + (before - corner).normalized() * min(bend, (before - corner).length / 2)
        c = corner + (after - corner).normalized() * min(bend, (after - corner).length / 2)
        for k in range(steps + 1):
            t = k / steps
            path.append(a * (1 - t) ** 2 + corner * 2 * (1 - t) * t + c * t ** 2)
    path.append(points[-1])
    kept = [path[0]]
    for p in path[1:]:
        if (p - kept[-1]).length > 1e-4:
            kept.append(p)
    return kept


def bm_pipe(bm, points, radius, segments=10, bend=0.12):
    """A round tube along a polyline with rounded bends, like a bent roll cage
    tube, its sides smooth."""
    path = rounded_path(points, bend)
    first = (path[1] - path[0]).normalized()
    ref = Vector((0.0, 1.0, 0.0)) if abs(first.y) < 0.9 else Vector((1.0, 0.0, 0.0))
    normal = (ref - first * ref.dot(first)).normalized()
    stations = []
    for i, p in enumerate(path):
        if i == 0:
            tangent = first
        elif i == len(path) - 1:
            tangent = (path[-1] - path[-2]).normalized()
        else:
            tangent = ((path[i + 1] - p).normalized() + (p - path[i - 1]).normalized()).normalized()
        normal = (normal - tangent * normal.dot(tangent)).normalized()
        binormal = tangent.cross(normal)
        stations.append([tuple(p + (normal * math.cos(a) + binormal * math.sin(a)) * radius)
                         for a in (2 * math.pi * k / segments for k in range(segments))])
    start = len(bm.faces)
    bm_sweep(bm, stations)
    bm.faces.ensure_lookup_table()
    for face in bm.faces[start:]:
        face.smooth = len(face.verts) == 4
    return bm


def coil(bm, low, high, radius, wire, turns=5, per_turn=8):
    """A coil spring from one Godot point to another."""
    low, high = Vector(low), Vector(high)
    axis = (high - low).normalized()
    u = axis.cross(Vector((0.0, 0.0, 1.0)))
    if u.length < 1e-6:
        u = axis.cross(Vector((1.0, 0.0, 0.0)))
    u.normalize()
    v = axis.cross(u).normalized()
    stations = []
    for i in range(turns * per_turn + 1):
        t = i / (turns * per_turn)
        a = 2 * math.pi * turns * t
        radial = u * math.cos(a) + v * math.sin(a)
        centre = low.lerp(high, 0.1 + 0.8 * t) + radial * radius
        stations.append([tuple(centre + (radial * math.cos(2 * math.pi * j / 4) + axis * math.sin(2 * math.pi * j / 4))
                               * wire) for j in range(4)])
    return bm_sweep(bm, stations)


def coil_over(parts, low, high, spring_radius=0.05):
    """A damper with a coil spring round it, as (damper, shaft, spring) bmeshes."""
    damper, shaft, spring = parts
    low, high = Vector(low), Vector(high)
    bm_tube(damper, tuple(low), tuple(low.lerp(high, 0.55)), 0.028, segments=12)
    bm_tube(shaft, tuple(low.lerp(high, 0.45)), tuple(high), 0.014, segments=8)
    coil(spring, tuple(low), tuple(high), spring_radius, 0.011)


# Seven-segment digits for the racing numbers: the segments of each digit, and
# each segment's box in a unit digit, as (u0, v0, u1, v1).
DIGITS = {"0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg", "5": "acdfg", "6": "acdefg",
          "7": "abc", "8": "abcdefg", "9": "abcdfg"}
SEGMENTS = {"a": (0.0, 0.86, 1.0, 1.0), "b": (0.74, 0.5, 1.0, 1.0), "c": (0.74, 0.0, 1.0, 0.5),
            "d": (0.0, 0.0, 1.0, 0.14), "e": (0.0, 0.0, 0.26, 0.5), "f": (0.0, 0.5, 0.26, 1.0),
            "g": (0.0, 0.43, 1.0, 0.57)}


def number(bm, text, origin, along, up, out, width, height, depth=0.005, gap=0.05):
    """A number in raised bars on a flat face, read from outside: `along` runs
    to the reader's right, `out` away from the face."""
    origin, along, up, out = (Vector(v) for v in (origin, along, up, out))
    for k, digit in enumerate(text):
        start = origin + along * (k * (width + gap))
        for segment in DIGITS[digit]:
            u0, v0, u1, v1 = SEGMENTS[segment]
            centre = start + along * ((u0 + u1) / 2 * width) + up * ((v0 + v1) / 2 * height) + out * (depth / 2)
            bm_oriented_box(bm, centre, (along * ((u1 - u0) / 2 * width), up * ((v1 - v0) / 2 * height),
                                         out * (depth / 2)))
    return bm


def bolt_heads(bm, points, axis, radius=0.014, length=0.014):
    for p in points:
        bm_cylinder(p, axis, radius, length, segments=6, bm=bm)
    return bm


# --- Scene ---------------------------------------------------------------------

class Builder:
    def __init__(self, materials):
        self.materials = materials

    def collection(self, name):
        if name not in bpy.data.collections:
            collection = bpy.data.collections.new(name)
            bpy.context.scene.collection.children.link(collection)
        return bpy.data.collections[name]

    def part(self, module, name, bm, material, bevel=0.0, segments=2):
        """Adds a detail part of a module as an object, with a live bevel."""
        bm.normal_update()
        mesh = bpy.data.meshes.new(f"{module}.{name}")
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.append(self.materials[material])
        obj = bpy.data.objects.new(f"{module}.{name}", mesh)
        self.collection(module).objects.link(obj)
        if bevel > 0.0:
            modifier = obj.modifiers.new("Bevel", "BEVEL")
            modifier.width = bevel
            modifier.segments = segments
            modifier.limit_method = "ANGLE"
            modifier.angle_limit = math.radians(40)
        return obj
