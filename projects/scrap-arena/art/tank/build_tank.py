"""Build the Scrap Arena tank in Blender, cut it into 0.5 m cubes and export it.

Run from projects/scrap-arena:
  blender --background --factory-startup --python art/tank/build_tank.py

This script is the source of the model. It builds every part from code in a
clean industrial style and saves the editable scene to art/tank/tank.blend.
Then, for each module type:
  - its cubes are the 0.5 m cells that its volume proxy, a few simple closed
    shapes, fills by at least a threshold; a cell goes to the first module in
    BUILD_ORDER that claims it;
  - its parts are cut into one piece per cube by a boolean intersection with
    the cube, and the cut faces get a dark "cut" material; geometry in a cell
    that is no module's cube joins the nearest cube's piece, and geometry in
    another module's cube is dropped;
  - the pieces, each centred on its cube and named cell_x_y_z after the cube's
    cell in module space, are exported to game/data/models/tank/<type>.glb.
The cubes of each type and the place of each module are written to
art/tank/tank_layout.json, which game/tools/apply_model_layout.gd turns into
module types and the tank design.

Coordinates in this file are Godot's: x right, y up, -z forward, in metres.
Cell (x, y, z) spans [x, x + 1] * CELL on each axis.
"""

import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

CELL = 0.5
HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
MODELS = PROJECT / "game" / "data" / "models" / "tank"
MODELS_RES = "res://data/models/tank"
LAYOUT = HERE / "tank_layout.json"
BLEND = HERE / "tank.blend"
# Proxy samples per cell along each axis.
SAMPLES = 4
# The cutting box is this much larger than its cell, so that no model face lies
# exactly on a cutting face.
CUT_GROW = 1e-4
FORWARD = (0, 0, -1)
BACKWARD = (0, 0, 1)
# Riders are mounted on this cell of the turret ring.
RING_MOUNT = (0, 3, 0)
# The generic core module sits in the hull's bay; it has no model.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (0, 1)]
# First claim wins when two proxies fill the same cell.
BUILD_ORDER = ["turret_ring", "heavy_cannon", "turret", "glacis", "engine_deck", "track", "hull"]
# Fill a proxy needs for a cell to become a cube.
THRESHOLDS = {"turret_ring": 0.5}
DEFAULT_THRESHOLD = 0.45


# --- Coordinates -------------------------------------------------------------

def b(x, y, z):
    """A Godot point as a Blender point (Blender is z up, -y forward)."""
    return Vector((x, -z, y))


def cell_bounds(cell, grow=0.0):
    """A cell's box in Blender coordinates, as (min, max)."""
    lo = [c * CELL - grow for c in cell]
    hi = [(c + 1) * CELL + grow for c in cell]
    return Vector((lo[0], -hi[2], lo[1])), Vector((hi[0], -lo[2], hi[1]))


def cell_center(cell):
    return b(*[(c + 0.5) * CELL for c in cell])


def rotated_half_turn(cell):
    """The cell a module turned to face +z puts where this one was."""
    return (-cell[0] - 1, cell[1], -cell[2] - 1)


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


def make_materials():
    return {
        "paint": make_material("paint", (0.70, 0.71, 0.66), 0.05, 0.55),
        "panel": make_material("panel", (0.46, 0.48, 0.46), 0.05, 0.6),
        "steel": make_material("steel", (0.30, 0.31, 0.33), 0.7, 0.4),
        "track": make_material("track", (0.17, 0.17, 0.18), 0.5, 0.75),
        "rubber": make_material("rubber", (0.09, 0.09, 0.09), 0.0, 0.9),
        "accent": make_material("accent", (0.93, 0.55, 0.12), 0.05, 0.5),
        "glass": make_material("glass", (0.10, 0.22, 0.27), 0.3, 0.15),
    }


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
    for face in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([corners[i] for i in face])
    return bm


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


def convex_hull(points):
    points = sorted(set(points))
    if len(points) < 3:
        return points

    def cross(o, a, c):
        return (a[0] - o[0]) * (c[1] - o[1]) - (a[1] - o[1]) * (c[0] - o[0])

    lower, upper = [], []
    for p in points:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(points):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def circles_hull(circles, samples=48):
    """The convex outline around circles given as (a, c, radius)."""
    points = []
    for a, c, r in circles:
        for i in range(samples):
            t = 2 * math.pi * i / samples
            points.append((round(a + r * math.cos(t), 5), round(c + r * math.sin(t), 5)))
    return convex_hull(points)


def resample_loop(points, spacing):
    """Points every `spacing` metres along a closed polyline."""
    lengths = []
    total = 0.0
    for i, p in enumerate(points):
        q = points[(i + 1) % len(points)]
        d = math.dist(p, q)
        lengths.append(d)
        total += d
    count = max(int(total / spacing), 3)
    step = total / count
    result = []
    segment, into = 0, 0.0
    for k in range(count):
        target = k * step
        while target > into + lengths[segment]:
            into += lengths[segment]
            segment += 1
        t = (target - into) / lengths[segment]
        p, q = points[segment], points[(segment + 1) % len(points)]
        result.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return result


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

    def proxy(self, module, name, bm):
        """Adds a closed, convex shape that says where the module has volume."""
        bm.normal_update()
        mesh = bpy.data.meshes.new(f"{module}.proxy.{name}")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"{module}.proxy.{name}", mesh)
        self.collection(f"{module}_proxy").objects.link(obj)
        obj.hide_render = True
        obj.display_type = "WIRE"
        return obj


# --- The tank's modules ----------------------------------------------------------

def build_track(s):
    """The left track; the right one is the same module turned around."""
    x0, x1 = -1.95, -1.05
    idler, sprocket = (-2.55, 0.56, 0.33), (2.55, 0.56, 0.33)
    road = [(z, 0.30, 0.22) for z in (-1.7, -0.85, 0.0, 0.85, 1.7)]
    band = 0.08
    # Links around the wheels, each with a grouser on the outside.
    centre_line = circles_hull([(idler[0], idler[1], idler[2] + band / 2),
                                (sprocket[0], sprocket[1], sprocket[2] + band / 2),
                                (road[0][0], road[0][1], road[0][2] + band / 2),
                                (road[-1][0], road[-1][1], road[-1][2] + band / 2)])
    stations = resample_loop(centre_line, 0.16)
    links = bmesh.new()
    grousers = bmesh.new()
    middle = (0.0, 0.5)
    for i, p in enumerate(stations):
        q = stations[(i + 1) % len(stations)]
        mid = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
        along = Vector((0.0, q[1] - p[1], q[0] - p[0])).normalized()  # (x, y, z)
        out = Vector((0.0, along.z, -along.y))
        if out.dot(Vector((0.0, mid[1] - middle[1], mid[0] - middle[0]))) < 0:
            out = -out
        centre = Vector(((x0 + x1) / 2, mid[1], mid[0]))
        bm_oriented_box(links, centre, (Vector((0.45, 0, 0)), along * 0.07, out * band / 2))
        bm_oriented_box(grousers, centre + out * (band / 2 + 0.015),
                        (Vector((0.4, 0, 0)), along * 0.025, out * 0.015))
    bmesh.ops.recalc_face_normals(links, faces=links.faces)
    bmesh.ops.recalc_face_normals(grousers, faces=grousers.faces)
    s.part("track", "links", links, "track")
    s.part("track", "grousers", grousers, "steel")
    # Pairs of wheels with a gap for the guide horns, tyres and hubs.
    wheels, tyres, hubs = bmesh.new(), bmesh.new(), bmesh.new()
    for z, y, r in road + [idler, sprocket]:
        for x in (-1.68, -1.32):
            bm_cylinder((x, y, z), "x", r - 0.04, 0.2, bm=wheels)
            bm_cylinder((x, y, z), "x", r, 0.18, bm=tyres)
        bm_cylinder((-1.79, y, z), "x", 0.07, 0.04, segments=12, bm=hubs)
        bm_cylinder((-1.5, y, z), "x", 0.06, 0.6, segments=12, bm=hubs)
    for z in (-0.9, 0.9):
        bm_cylinder((-1.5, 0.81, z), "x", 0.07, 0.5, segments=16, bm=hubs)
    teeth = bmesh.new()
    for k in range(12):
        t = 2 * math.pi * k / 12
        centre = Vector((-1.5, sprocket[1] + 0.33 * math.sin(t), sprocket[0] + 0.33 * math.cos(t)))
        radial = Vector((0, math.sin(t), math.cos(t)))
        tangent = Vector((0, math.cos(t), -math.sin(t)))
        bm_oriented_box(teeth, centre, (Vector((0.08, 0, 0)), radial * 0.05, tangent * 0.035))
    bmesh.ops.recalc_face_normals(teeth, faces=teeth.faces)
    s.part("track", "wheels", wheels, "paint")
    s.part("track", "tyres", tyres, "rubber")
    s.part("track", "hubs", hubs, "steel")
    s.part("track", "sprocket_teeth", teeth, "steel")
    # A skirt over the upper run, with an orange stripe.
    s.part("track", "skirt", bm_box((-1.99, 0.6, -2.2), (-1.95, 0.99, 2.2)), "paint", bevel=0.01)
    s.part("track", "stripe", bm_box((-2.0, 0.84, -2.1), (-1.99, 0.9, 2.1)), "accent")
    outline = circles_hull([(idler[0], idler[1], idler[2] + band), (sprocket[0], sprocket[1], sprocket[2] + band),
                            (road[0][0], road[0][1], road[0][2] + band), (road[-1][0], road[-1][1], road[-1][2] + band)])
    s.proxy("track", "envelope", bm_prism(outline, "x", -2.0, -1.0))


def build_hull(s):
    s.part("hull", "lower", bm_box((-0.99, 0.5, -2.5), (0.99, 1.0, 2.5)), "paint", bevel=0.03)
    s.part("hull", "deck", bm_box((-2.0, 1.0, -2.5), (2.0, 1.5, 2.5)), "paint", bevel=0.04)
    plates = bmesh.new()
    for side in (-1, 1):
        for z0, z1 in ((-2.3, -0.25), (0.25, 2.3)):
            lo, hi = sorted((side * 1.1, side * 1.9))
            bm_box((lo, 1.5, z0), (hi, 1.52, z1), bm=plates)
    s.part("hull", "fender_plates", plates, "panel", bevel=0.005)
    bins = bmesh.new()
    bm_box((-1.92, 1.5, -1.9), (-1.38, 1.72, -0.7), bm=bins)
    bm_box((1.38, 1.5, 0.7), (1.92, 1.72, 1.9), bm=bins)
    s.part("hull", "storage_bins", bins, "panel", bevel=0.02)
    latches = bmesh.new()
    for x0, x1, z0, z1 in ((-1.93, -1.92, -1.6, -1.5), (-1.93, -1.92, -1.1, -1.0),
                           (1.92, 1.93, 1.0, 1.1), (1.92, 1.93, 1.5, 1.6)):
        bm_box((x0, 1.58, z0), (x1, 1.66, z1), bm=latches)
    s.part("hull", "latches", latches, "accent")
    stripes = bmesh.new()
    bm_box((-2.0, 1.2, -2.4), (-1.99, 1.27, 2.4), bm=stripes)
    bm_box((1.99, 1.2, -2.4), (2.0, 1.27, 2.4), bm=stripes)
    s.part("hull", "stripes", stripes, "accent")
    s.part("hull", "driver_hatch", bm_cylinder((0.0, 1.53, -1.85), "y", 0.26, 0.06), "steel", bevel=0.01)
    periscopes = bmesh.new()
    for x in (-0.25, 0.0, 0.25):
        bm_box((x - 0.08, 1.5, -2.32), (x + 0.08, 1.6, -2.2), bm=periscopes)
    s.part("hull", "periscopes", periscopes, "glass")
    s.proxy("hull", "lower", bm_box((-1.0, 0.5, -2.5), (1.0, 1.0, 2.5)))
    s.proxy("hull", "deck", bm_box((-2.0, 1.0, -2.5), (2.0, 1.5, 2.5)))


def build_glacis(s):
    nose = [(-2.5, 0.5), (-3.15, 0.5), (-3.45, 0.72), (-2.62, 1.5), (-2.5, 1.5)]
    fender = [(-2.5, 1.0), (-2.98, 1.0), (-2.98, 1.08), (-2.5, 1.5)]
    s.part("glacis", "plate", bm_prism(nose, "x", -0.99, 0.99), "paint", bevel=0.03)
    fenders = bmesh.new()
    for x0, x1 in ((-2.0, -1.0), (1.0, 2.0)):
        bm_prism(fender, "x", x0, x1, bm=fenders)
    s.part("glacis", "fenders", fenders, "paint", bevel=0.015)
    # An orange stripe across the upper plate, along its slope.
    low, high = Vector((0.0, 0.72, -3.45)), Vector((0.0, 1.5, -2.62))
    along = (high - low).normalized()
    out = Vector((0.0, -along.z, along.y))
    if out.z > 0:
        out = -out
    stripe = bmesh.new()
    bm_oriented_box(stripe, low.lerp(high, 0.55) + out * 0.005, (Vector((0.85, 0, 0)), along * 0.07, out * 0.008))
    bmesh.ops.recalc_face_normals(stripe, faces=stripe.faces)
    s.part("glacis", "stripe", stripe, "accent")
    hooks = bmesh.new()
    for x in (-0.55, 0.55):
        bm_box((x - 0.08, 0.53, -3.42), (x + 0.08, 0.66, -3.2), bm=hooks)
    s.part("glacis", "tow_hooks", hooks, "steel", bevel=0.015)
    lights = bmesh.new()
    for x in (-1.5, 1.5):
        bm_cylinder((x, 1.12, -2.9), "z", 0.07, 0.1, segments=16, bm=lights)
    s.part("glacis", "headlights", lights, "glass")
    s.proxy("glacis", "nose", bm_prism(nose, "x", -1.0, 1.0))
    for i, (x0, x1) in enumerate(((-2.0, -1.0), (1.0, 2.0))):
        s.proxy("glacis", f"fender{i}", bm_prism(fender, "x", x0, x1))


def build_engine_deck(s):
    s.part("engine_deck", "block", bm_box((-1.5, 1.5, 1.02), (1.5, 1.9, 2.5)), "paint", bevel=0.04)
    slats = bmesh.new()
    for i in range(9):
        z = 1.2 + i * 0.14
        bm_box((-1.25, 1.9, z - 0.04), (1.25, 1.935, z + 0.04), bm=slats)
    s.part("engine_deck", "grille", slats, "steel")
    intakes = bmesh.new()
    bm_box((-1.53, 1.6, 1.3), (-1.5, 1.8, 2.2), bm=intakes)
    bm_box((1.5, 1.6, 1.3), (1.53, 1.8, 2.2), bm=intakes)
    s.part("engine_deck", "intakes", intakes, "steel")
    s.part("engine_deck", "rear_plate", bm_box((-0.99, 0.52, 2.5), (0.99, 1.5, 2.98)), "paint", bevel=0.03)
    rear_fenders = bmesh.new()
    for x0, x1 in ((-2.0, -1.0), (1.0, 2.0)):
        bm_box((x0, 1.0, 2.5), (x1, 1.08, 2.95), bm=rear_fenders)
    s.part("engine_deck", "rear_fenders", rear_fenders, "paint", bevel=0.01)
    exhausts = bmesh.new()
    for x in (-0.55, 0.55):
        bm_cylinder((x, 1.2, 3.05), "z", 0.09, 0.14, segments=16, bm=exhausts)
    s.part("engine_deck", "exhausts", exhausts, "steel")
    lights = bmesh.new()
    for x in (-0.85, 0.85):
        bm_box((x - 0.07, 1.3, 2.97), (x + 0.07, 1.4, 3.0), bm=lights)
    s.part("engine_deck", "rear_lights", lights, "accent")
    s.part("engine_deck", "tow_hook", bm_box((-0.1, 0.62, 2.97), (0.1, 0.74, 3.12)), "steel", bevel=0.015)
    s.proxy("engine_deck", "block", bm_box((-1.5, 1.5, 1.0), (1.5, 1.9, 2.5)))
    s.proxy("engine_deck", "rear_plate", bm_box((-1.0, 0.52, 2.5), (1.0, 1.5, 2.98)))


def build_turret_ring(s):
    s.part("turret_ring", "ring", bm_cylinder((0.0, 1.75, 0.0), "y", 0.96, 0.48, segments=48), "steel", bevel=0.01)
    s.part("turret_ring", "band", bm_cylinder((0.0, 1.885, 0.0), "y", 0.975, 0.05, segments=48), "accent")
    s.proxy("turret_ring", "ring", bm_cylinder((0.0, 1.75, 0.0), "y", 0.96, 0.5, segments=48))


def build_turret(s):
    footprint = [(-1.45, 1.45), (1.45, 1.45), (1.45, -0.85), (0.85, -1.45), (-0.85, -1.45), (-1.45, -0.85)]
    top = [(x * 0.92, z * 0.92 + 0.02) for x, z in footprint]
    s.part("turret", "body", bm_prism(footprint, "y", 2.0, 2.92, top_points=top), "paint", bevel=0.04)
    s.part("turret", "cupola", bm_cylinder((0.62, 3.02, 0.55), "y", 0.32, 0.2), "steel", bevel=0.01)
    s.part("turret", "hatch", bm_cylinder((0.62, 3.14, 0.55), "y", 0.26, 0.04), "panel")
    vision = bmesh.new()
    for k in range(5):
        t = math.pi * (0.75 + 0.25 * k)
        bm_box((0.62 + 0.3 * math.cos(t) - 0.05, 2.98, 0.55 + 0.3 * math.sin(t) - 0.05),
               (0.62 + 0.3 * math.cos(t) + 0.05, 3.06, 0.55 + 0.3 * math.sin(t) + 0.05), bm=vision)
    bm_box((-0.95, 2.98, -0.93), (-0.65, 3.1, -0.9), bm=vision)
    s.part("turret", "vision_blocks", vision, "glass")
    s.part("turret", "sight", bm_box((-1.0, 2.9, -0.9), (-0.6, 3.15, -0.5)), "steel", bevel=0.02)
    rack = bmesh.new()
    for y in (2.2, 2.45, 2.7):
        bm_box((-1.3, y - 0.02, 1.45), (1.3, y + 0.02, 1.62), bm=rack)
    for x in (-1.25, 0.0, 1.25):
        bm_box((x - 0.02, 2.15, 1.58), (x + 0.02, 2.75, 1.62), bm=rack)
    s.part("turret", "bustle_rack", rack, "steel")
    smoke = bmesh.new()
    for side in (-1, 1):
        for z in (-0.65, -0.48, -0.31):
            bm_cylinder((side * 1.5, 2.55, z), "x", 0.055, 0.22, segments=12, bm=smoke)
    s.part("turret", "smoke_dischargers", smoke, "steel")
    stripes = bmesh.new()
    bm_box((-1.465, 2.42, -0.6), (-1.44, 2.5, 1.3), bm=stripes)
    bm_box((1.44, 2.42, -0.6), (1.465, 2.5, 1.3), bm=stripes)
    s.part("turret", "stripes", stripes, "accent")
    s.part("turret", "antenna", bm_cylinder((-1.1, 3.2, 1.1), "y", 0.018, 0.6, segments=8), "steel")
    s.part("turret", "antenna_base", bm_cylinder((-1.1, 2.95, 1.1), "y", 0.07, 0.08, segments=12), "steel")
    s.proxy("turret", "body", bm_prism(footprint, "y", 2.0, 2.92, top_points=top))


def build_heavy_cannon(s):
    s.part("heavy_cannon", "mantlet", bm_box((-0.42, 2.04, -1.98), (0.42, 2.72, -1.5)), "paint", bevel=0.05)
    s.part("heavy_cannon", "barrel", bm_cylinder((0.0, 2.25, -3.0), "z", 0.1, 2.9), "steel")
    sleeves = bmesh.new()
    for z in (-2.25, -3.75):
        bm_cylinder((0.0, 2.25, z), "z", 0.115, 0.3, bm=sleeves)
    s.part("heavy_cannon", "sleeves", sleeves, "panel")
    s.part("heavy_cannon", "fume_extractor", bm_cylinder((0.0, 2.25, -3.07), "z", 0.155, 0.45), "steel", bevel=0.01)
    s.part("heavy_cannon", "muzzle_brake", bm_box((-0.15, 2.12, -4.48), (0.15, 2.38, -4.2)), "steel", bevel=0.02)
    s.proxy("heavy_cannon", "envelope", bm_box((-0.5, 2.0, -4.5), (0.5, 2.5, -1.5)))


BUILDERS = {
    "track": build_track,
    "hull": build_hull,
    "glacis": build_glacis,
    "engine_deck": build_engine_deck,
    "turret_ring": build_turret_ring,
    "turret": build_turret,
    "heavy_cannon": build_heavy_cannon,
}


# --- Cubes from proxies ------------------------------------------------------------

def proxy_trees(module):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    return [BVHTree.FromObject(obj, depsgraph) for obj in bpy.data.collections[f"{module}_proxy"].objects]


def inside(trees, point):
    for tree in trees:
        location, normal, _index, _distance = tree.find_nearest(point)
        if location is not None and (location - point).dot(normal) > 0.0:
            return True
    return False


def cells_in(bounds_min, bounds_max):
    """Every cell touching a Blender-space box."""
    lo = (bounds_min.x, bounds_min.z, -bounds_max.y)
    hi = (bounds_max.x, bounds_max.z, -bounds_min.y)
    ranges = [range(math.floor(lo[i] / CELL), math.ceil(hi[i] / CELL)) for i in range(3)]
    return [(x, y, z) for x in ranges[0] for y in ranges[1] for z in ranges[2]]


def object_bounds(objects):
    corners = [obj.matrix_world @ Vector(c) for obj in objects for c in obj.bound_box]
    return (Vector(min(c[i] for c in corners) for i in range(3)), Vector(max(c[i] for c in corners) for i in range(3)))


def find_cubes(module, claimed):
    trees = proxy_trees(module)
    threshold = THRESHOLDS.get(module, DEFAULT_THRESHOLD)
    cubes = []
    for cell in cells_in(*object_bounds(bpy.data.collections[f"{module}_proxy"].objects)):
        if cell in claimed:
            continue
        lo, hi = cell_bounds(cell)
        hits = 0
        for i in range(SAMPLES):
            for j in range(SAMPLES):
                for k in range(SAMPLES):
                    t = Vector(((i + 0.5) / SAMPLES, (j + 0.5) / SAMPLES, (k + 0.5) / SAMPLES))
                    hits += inside(trees, Vector(lo[n] + (hi[n] - lo[n]) * t[n] for n in range(3)))
        if hits / SAMPLES ** 3 >= threshold:
            cubes.append(cell)
    return sorted(cubes)


# --- Cutting the model into pieces ------------------------------------------------------

class Island:
    """One connected piece of a part's evaluated mesh, in Blender space."""

    def __init__(self, verts, faces, material, smooth):
        self.verts = verts
        self.faces = faces
        self.material = material
        self.smooth = smooth
        self.lo = Vector(min(v[i] for v in verts) for i in range(3))
        self.hi = Vector(max(v[i] for v in verts) for i in range(3))

    def overlaps(self, lo, hi):
        return all(self.lo[i] <= hi[i] and self.hi[i] >= lo[i] for i in range(3))


def islands_of(module, material_index):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    islands = []
    for obj in bpy.data.collections[module].objects:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bm.transform(obj.matrix_world)
        evaluated.to_mesh_clear()
        material = material_index[obj.data.materials[0].name]
        seen = set()
        for start in bm.faces:
            if start.index in seen:
                continue
            group, stack = [], [start]
            seen.add(start.index)
            while stack:
                face = stack.pop()
                group.append(face)
                for edge in face.edges:
                    for other in edge.link_faces:
                        if other.index not in seen:
                            seen.add(other.index)
                            stack.append(other)
            verts = sorted({v for f in group for v in f.verts}, key=lambda v: v.index)
            index = {v: i for i, v in enumerate(verts)}
            islands.append(Island([v.co.copy() for v in verts], [[index[v] for v in f.verts] for f in group],
                                  material, [f.smooth for f in group]))
        bm.free()
    return islands


class Cutter:
    """Intersects groups of islands with one cell at a time."""

    def __init__(self, materials, cut_material):
        self.slots = materials + [cut_material]
        self.operand = bpy.data.objects.new("cut_operand", bpy.data.meshes.new("cut_operand"))
        self.box = bpy.data.objects.new("cut_box", bpy.data.meshes.new("cut_box"))
        scratch = bpy.data.collections.new("cutting")
        bpy.context.scene.collection.children.link(scratch)
        for obj in (self.operand, self.box):
            scratch.objects.link(obj)
            for material in self.slots:
                obj.data.materials.append(material)
        self.operand.hide_render = True
        modifier = self.box.modifiers.new("Intersect", "BOOLEAN")
        modifier.operation = "INTERSECT"
        modifier.solver = "EXACT"
        modifier.use_self = True
        modifier.use_hole_tolerant = True
        modifier.material_mode = "INDEX"
        modifier.object = self.operand

    def cut(self, islands, cell):
        """The mesh of the islands inside the cell, or None."""
        lo, hi = cell_bounds(cell, CUT_GROW)
        near = [island for island in islands if island.overlaps(lo, hi)]
        if not near:
            return None
        operand = bmesh.new()
        for island in near:
            verts = [operand.verts.new(v) for v in island.verts]
            for face, smooth in zip(island.faces, island.smooth):
                try:
                    new = operand.faces.new([verts[i] for i in face])
                except ValueError:
                    continue
                new.material_index = island.material
                new.smooth = smooth
        old_operand = self.operand.data
        self.operand.data = self._mesh_from(operand, "cut_operand")
        bpy.data.meshes.remove(old_operand)
        box = bm_box((0, 0, 0), (1, 1, 1))
        for vert in box.verts:
            vert.co = Vector(lo[n] + (hi[n] - lo[n]) * (vert.co[n] - [0, -1, 0][n]) for n in range(3))
        for face in box.faces:
            face.material_index = len(self.slots) - 1
        old_box = self.box.data
        self.box.data = self._mesh_from(box, "cut_box")
        bpy.data.meshes.remove(old_box)
        depsgraph = bpy.context.evaluated_depsgraph_get()
        depsgraph.update()
        result = bpy.data.meshes.new_from_object(self.box.evaluated_get(depsgraph))
        if len(result.polygons) == 0:
            bpy.data.meshes.remove(result)
            return None
        return result

    def _mesh_from(self, bm, name):
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        for material in self.slots:
            mesh.materials.append(material)
        return mesh


def cut_module(module, cubes, claimed_by_others, islands, cutter):
    """One mesh per cube, with the module's geometry in cells that are no
    module's cube joined to the nearest cube."""
    cube_set = set(cubes)
    pieces = {cell: [] for cell in cubes}
    lo = Vector(min(i.lo[n] for i in islands) for n in range(3))
    hi = Vector(max(i.hi[n] for i in islands) for n in range(3))
    dropped = 0
    for cell in cells_in(lo, hi):
        if cell in claimed_by_others:
            continue
        mesh = cutter.cut(islands, cell)
        if mesh is None:
            continue
        if cell in cube_set:
            pieces[cell].append(mesh)
            continue
        centre = cell_center(cell)
        nearest = min(cubes, key=lambda c: ((cell_center(c) - centre).length, c))
        if (cell_center(nearest) - centre).length > CELL * 2.5:
            bpy.data.meshes.remove(mesh)
            dropped += 1
            continue
        pieces[nearest].append(mesh)
    return pieces, dropped


def piece_object(module, cell, origin, meshes, collection):
    """Joins a cube's meshes into one object centred on the cube."""
    bm = bmesh.new()
    for mesh in meshes:
        bm.from_mesh(mesh)
        bpy.data.meshes.remove(mesh)
    bmesh.ops.translate(bm, vec=-cell_center(cell), verts=bm.verts)
    local = tuple(cell[i] - origin[i] for i in range(3))
    name = "cell_%d_%d_%d" % local
    mesh = bpy.data.meshes.new(f"{module}.{name}")
    bm.to_mesh(mesh)
    bm.free()
    for material in CUTTER_SLOTS:
        mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    return obj, local


def export_pieces(module, objects):
    MODELS.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=str(MODELS / f"{module}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_animations=False)


# --- Main ------------------------------------------------------------------------------

CUTTER_SLOTS = []


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = make_materials()
    builder = Builder(materials)
    for module, build in BUILDERS.items():
        build(builder)
    BLEND.parent.mkdir(parents=True, exist_ok=True)
    # The scene and what it uses, without the window manager, which would keep
    # the machine's last file browser folder.
    bpy.data.libraries.write(str(BLEND), {bpy.context.scene}, compress=True)
    print(f"saved {BLEND}")

    claimed = {cell: "core" for cell in CORE_CELLS}
    cubes = {}
    for module in BUILD_ORDER:
        found = find_cubes(module, claimed)
        if module == "track":
            # The right track is the same module turned around.
            found = [c for c in found if rotated_half_turn(c) not in claimed]
            for cell in found:
                claimed[rotated_half_turn(cell)] = module
        for cell in found:
            claimed[cell] = module
        cubes[module] = found
        print(f"{module}: {len(found)} cubes")

    cut_material = make_material("cut", (0.16, 0.13, 0.11), 0.2, 0.85)
    slots = list(materials.values())
    CUTTER_SLOTS.extend(slots + [cut_material])
    material_index = {material.name: i for i, material in enumerate(slots)}
    cutter = Cutter(slots, cut_material)
    layout_types = {}
    for module in BUILD_ORDER:
        mine = cubes[module]
        others = set(claimed) - set(mine)
        origin = tuple(min(c[i] for c in mine) for i in range(3))
        islands = islands_of(module, material_index)
        pieces, dropped = cut_module(module, mine, others, islands, cutter)
        collection = bpy.data.collections.new(f"pieces_{module}")
        bpy.context.scene.collection.children.link(collection)
        objects, local_cubes = [], []
        for cell in mine:
            local = tuple(cell[i] - origin[i] for i in range(3))
            local_cubes.append(list(local))
            if pieces[cell]:
                obj, _ = piece_object(module, cell, origin, pieces[cell], collection)
                objects.append(obj)
        export_pieces(module, objects)
        triangles = sum(sum(len(p.vertices) - 2 for p in obj.data.polygons) for obj in objects)
        # Free the names for the next module's pieces.
        for obj in objects:
            mesh = obj.data
            bpy.data.objects.remove(obj)
            bpy.data.meshes.remove(mesh)
        print(f"{module}: {len(objects)} pieces for {len(mine)} cubes, {triangles} triangles, "
              f"{dropped} stray bits dropped")
        entry = {"model": f"{MODELS_RES}/{module}.glb", "cubes": local_cubes, "origin": list(origin)}
        if module == "heavy_cannon":
            # Shots leave from the front cube beside the barrel's axis (x = 0, y = 2.25).
            front = min(c[2] for c in mine)
            muzzle = max((c for c in mine if c[2] == front and c[1] == 4), key=lambda c: c[0])
            centre = [(muzzle[i] + 0.5) * CELL for i in range(3)]
            entry["muzzle_cube"] = [muzzle[i] - origin[i] for i in range(3)]
            entry["muzzle_offset"] = [0.0 - centre[0], 2.25 - centre[1], 0.0]
        layout_types[module] = entry

    def placed(module, facing=FORWARD, mount=None):
        entry = {"type": module, "cell": layout_types[module]["origin"], "facing": list(facing)}
        if mount:
            entry["mount"] = list(mount)
        return entry

    left = layout_types["track"]["origin"]
    right = {"type": "track", "facing": list(BACKWARD),
             "cell": [-left[0] - 1, left[1], -left[2] - 1]}
    design = [
        placed("track"),
        right,
        placed("hull"),
        placed("glacis"),
        placed("engine_deck"),
        {"type": "core", "cell": [min(c[i] for c in CORE_CELLS) for i in range(3)], "facing": list(FORWARD)},
        placed("turret_ring"),
        placed("turret", mount=RING_MOUNT),
        placed("heavy_cannon", mount=RING_MOUNT),
    ]
    LAYOUT.write_text(json.dumps({"cell_size": CELL, "types": layout_types, "design": design}, indent=1) + "\n",
                      encoding="utf-8", newline="\n")
    print(f"wrote {LAYOUT}")


main()
