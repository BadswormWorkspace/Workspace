"""Shapes, materials and scene helpers shared by the Scrap Arena Blender scripts.

The building kit (art/kit/build_kit.py) and the base pipeline
(art/shared/base_pipeline.py) import them. The tank and the vehicle scripts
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


def godot(v):
    """A Blender point as a Godot point, the inverse of b()."""
    return Vector((v[0], v[2], -v[1]))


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
