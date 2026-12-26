"""Build the Scrap Arena vehicle in Blender, cut it into 0.5 m cubes and export it.

Run from projects/scrap-arena/game, as the M2 plan does:
  blender -b --factory-startup -P ../art/vehicle/build_vehicle.py
or with `-- --preview=<folder>` to render the uncut model from three sides
into that folder and stop before cutting.

This script is the source of the model, on the pattern of art/tank/build_tank.py.
It builds every part of a heavy armoured four-wheeler from code in the clean
industrial style of the tank: painted steel, panel lines and bolts, orange and
white markings, no rust. It saves the editable scene to art/vehicle/vehicle.blend.
Then, for each module type:
  - its cubes are the 0.5 m cells that its volume proxy, a few simple closed
    shapes, fills by at least a threshold; a cell goes to the first module in
    BUILD_ORDER that claims it, the core's cells kept free;
  - its parts are cut into one piece per cube by a boolean intersection with
    the cube, and the cut faces get a dark "cut" material; geometry in a cell
    that is no module's cube joins the nearest cube's piece, and geometry in
    another module's cube is dropped;
  - the pieces, each centred on its cube and named cell_x_y_z after the cube's
    cell in module space, are exported to game/data/models/vehicle/<type>.glb.
The cubes of each type and the place of each module are written to
art/vehicle/vehicle_layout.json, which game/tools/apply_model_layout.gd turns
into module types and the vehicle design.

The four wheels are one module type. Only the front left wheel is modelled;
the rear left is the same module moved back by the wheelbase, and the right
wheels are the left ones turned around, as the tank's right track is.

The suspension arms and springs belong to the chassis and stay still. The wheel
moves against them in the game (see WheelMotion), so each arm ends inside the
wheel's rim, on a carrier disc that turns with the wheel and leaves room for
the wheel's travel.

Coordinates in this file are Godot's: x right, y up, -z forward, in metres.
Cell (x, y, z) spans [x, x + 1] * CELL on each axis.
"""

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

CELL = 0.5
HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
MODELS = PROJECT / "game" / "data" / "models" / "vehicle"
MODELS_RES = "res://data/models/vehicle"
LAYOUT = HERE / "vehicle_layout.json"
BLEND = HERE / "vehicle.blend"
# Proxy samples per cell along each axis.
SAMPLES = 4
# The cutting box is this much larger than its cell, so that no model face lies
# exactly on a cutting face.
CUT_GROW = 1e-4
FORWARD = (0, 0, -1)
BACKWARD = (0, 0, 1)

# --- The vehicle's dimensions ---------------------------------------------------
# The front left wheel: its centre, radius and half width. Its bottom touches
# the floor, y = 0.
WHEEL_RADIUS = 0.75
WHEEL_CENTRE = (-1.25, 0.75, -1.75)
WHEEL_HALF_WIDTH = 0.25
# From the front axle to the rear one, in metres and in cells.
WHEELBASE = 3.5
WHEELBASE_CELLS = 7
# The opening of a wheel arch, round the wheel's centre, and the underside of
# the deck over the wheel: room for the wheel's travel of 0.15 m.
ARCH_RADIUS = 0.95
DECK_LOW = 1.68
DECK_HIGH = 1.82
# The cabin sits between the arches, the roof turret on its roof.
CABIN_Z = (-1.0, 1.0)
CABIN_TOP = 2.5
TURRET_TOP = 3.0
BARREL_Y = 3.25
# The gun rides on this cell of the turret.
TURRET_MOUNT = (0, 5, 0)
# The generic core module sits in the hull under the cabin; it has no model.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-1, 0)]
# First claim wins when two proxies fill the same cell.
BUILD_ORDER = ["vehicle_turret", "vehicle_gun", "wheel", "vehicle_ram", "vehicle_cabin", "vehicle_chassis"]
# Fill a proxy needs for a cell to become a cube. A wheel's corner cells stay
# free, so the arches round it keep their shape.
THRESHOLDS = {"wheel": 0.6}
DEFAULT_THRESHOLD = 0.45
SIDES = (-1, 1)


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
    """The tank's materials, plus white markings and lamp lenses."""
    return {
        "paint": make_material("paint", (0.70, 0.71, 0.66), 0.05, 0.55),
        "panel": make_material("panel", (0.46, 0.48, 0.46), 0.05, 0.6),
        "steel": make_material("steel", (0.30, 0.31, 0.33), 0.7, 0.4),
        "track": make_material("track", (0.17, 0.17, 0.18), 0.5, 0.75),
        "rubber": make_material("rubber", (0.09, 0.09, 0.09), 0.0, 0.9),
        "accent": make_material("accent", (0.93, 0.55, 0.12), 0.05, 0.5),
        "glass": make_material("glass", (0.10, 0.22, 0.27), 0.3, 0.15),
        "marking": make_material("marking", (0.90, 0.90, 0.86), 0.0, 0.6),
        "lamp": make_material("lamp", (0.95, 0.92, 0.78), 0.1, 0.2),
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


def bolts(bm, points, axis, radius=0.022, length=0.03, segments=6):
    """Hexagonal bolt heads at Godot points, along an axis."""
    for p in points:
        bm_cylinder(p, axis, radius, length, segments=segments, bm=bm)
    return bm


def digit_bars(bm, digit, origin, size, depth, axis_side, along=1.0):
    """A digit drawn as the bars of a seven-segment display, standing on a side
    face across x: `origin` is its lower left corner as (z, y), `axis_side` the
    x it stands proud at, and `along` the way along z that reads left to right
    (1 on the left side, -1 on the right)."""
    segments = {
        "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
        "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcfgd",
    }[digit]
    w, h, t = size * 0.55, size, size * 0.13
    z0, y0 = origin
    bars = {
        "a": ((z0, y0 + h - t), (z0 + w, y0 + h)),
        "g": ((z0, y0 + h / 2 - t / 2), (z0 + w, y0 + h / 2 + t / 2)),
        "d": ((z0, y0), (z0 + w, y0 + t)),
        "f": ((z0, y0 + h / 2), (z0 + t, y0 + h)),
        "b": ((z0 + w - t, y0 + h / 2), (z0 + w, y0 + h)),
        "e": ((z0, y0), (z0 + t, y0 + h / 2)),
        "c": ((z0 + w - t, y0), (z0 + w, y0 + h / 2)),
    }
    x0, x1 = sorted((axis_side, axis_side + depth))
    for key in segments:
        (za, ya), (zb, yb) = bars[key]
        za, zb = z0 + (za - z0) * along, z0 + (zb - z0) * along
        lo_z, hi_z = sorted((za, zb))
        bm_box((x0, ya, lo_z), (x1, yb, hi_z), bm=bm)
    return bm


def mount_marker(s, module, name, center, normal):
    """A mounting point for later modules, as a marker only: a dark plate with
    an orange ring, a white cross and four bolts, on a face whose outward
    normal is one of +-x, +y or +-z."""
    c = Vector(center)
    n = Vector(normal)
    if abs(n.y) > 0.5:
        u, v, axis = Vector((1, 0, 0)), Vector((0, 0, 1)), "y"
    elif abs(n.x) > 0.5:
        u, v, axis = Vector((0, 0, 1)), Vector((0, 1, 0)), "x"
    else:
        u, v, axis = Vector((1, 0, 0)), Vector((0, 1, 0)), "z"
    plate = bm_oriented_box(bmesh.new(), c + n * 0.008, (u * 0.17, v * 0.17, n * 0.008))
    s.part(module, f"{name}_plate", plate, "track", bevel=0.006)
    ring = bm_cylinder(tuple(c + n * 0.02), axis, 0.11, 0.012, segments=24)
    s.part(module, f"{name}_ring", ring, "accent")
    hub = bm_cylinder(tuple(c + n * 0.024), axis, 0.085, 0.012, segments=24)
    s.part(module, f"{name}_hub", hub, "track")
    cross = bmesh.new()
    bm_oriented_box(cross, c + n * 0.032, (u * 0.06, v * 0.012, n * 0.004))
    bm_oriented_box(cross, c + n * 0.032, (u * 0.012, v * 0.06, n * 0.004))
    s.part(module, f"{name}_cross", cross, "marking")
    heads = bmesh.new()
    for du in (-1, 1):
        for dv in (-1, 1):
            bm_cylinder(tuple(c + n * 0.022 + u * du * 0.13 + v * dv * 0.13), axis, 0.018, 0.014, segments=6, bm=heads)
    s.part(module, f"{name}_bolts", heads, "steel")


# --- The wheel --------------------------------------------------------------------

def build_wheel(s):
    """The front left wheel: a tyre with an off-road tread, a dished rim with a
    beadlock ring, a hub with an orange cap, and on its inner side a brake disc
    and the carrier disc the suspension arms reach into."""
    cx, cy, cz = WHEEL_CENTRE
    out = -1.0  # The left wheel's outer face looks towards -x.

    def at(d, r, t):
        return (cx + out * d, cy + r * math.cos(t), cz + r * math.sin(t))

    base = WHEEL_RADIUS - 0.035
    tyre = [(0.47, -0.215), (0.50, -0.242), (0.60, -0.25), (0.665, -0.243), (0.695, -0.225), (base, -0.19),
            (base, 0.19), (0.695, 0.225), (0.665, 0.243), (0.60, 0.25), (0.50, 0.242), (0.47, 0.215)]
    s.part("wheel", "tyre", bm_lathe(bmesh.new(), WHEEL_CENTRE, tyre, 36, out), "rubber")
    # Two staggered rows of angled lugs, and lugs on the shoulders.
    tread = bmesh.new()
    count = 18
    for k in range(count):
        for row, d in enumerate((-0.11, 0.11)):
            t = 2 * math.pi * (k + 0.5 * row) / count
            radial = Vector((0.0, math.cos(t), math.sin(t)))
            tangent = Vector((0.0, -math.sin(t), math.cos(t)))
            across = Vector((out, 0.0, 0.0))
            lean = math.radians(22 if row == 0 else -22)
            a = across * math.cos(lean) + tangent * math.sin(lean)
            tn = tangent * math.cos(lean) - across * math.sin(lean)
            centre = Vector(at(d, base + 0.0175, t))
            bm_oriented_box(tread, centre, (a * 0.085, radial * 0.0195, tn * 0.05))
        if k % 2:
            continue
        t = 2 * math.pi * (k + 0.25) / count
        radial = Vector((0.0, math.cos(t), math.sin(t)))
        tangent = Vector((0.0, -math.sin(t), math.cos(t)))
        for d in (-0.236, 0.236):
            centre = Vector(at(d, 0.665, t))
            bm_oriented_box(tread, centre, (Vector((0.018, 0.0, 0.0)), radial * 0.04, tangent * 0.045))
    s.part("wheel", "tread", tread, "rubber")
    # The rim: a dish from the bead to the hub, ribs on it, a beadlock ring
    # with its bolts.
    dish = [(0.46, -0.235), (0.46, -0.215), (0.17, -0.155), (0.17, -0.18)]
    s.part("wheel", "dish", bm_lathe(bmesh.new(), WHEEL_CENTRE, dish, 24, out, smooth=False), "paint")
    ribs = bmesh.new()
    for k in range(8):
        t = 2 * math.pi * k / 8
        radial = Vector((0.0, math.cos(t), math.sin(t)))
        tangent = Vector((0.0, -math.sin(t), math.cos(t)))
        inner, outer = Vector(at(-0.165 - 0.035, 0.19, t)), Vector(at(-0.222 - 0.02, 0.43, t))
        along = (outer - inner) / 2
        bm_oriented_box(ribs, (inner + outer) / 2, (along, tangent * 0.025, along.cross(tangent).normalized() * 0.018))
    s.part("wheel", "dish_ribs", ribs, "panel")
    beadlock = [(0.505, -0.255), (0.505, -0.235), (0.40, -0.235), (0.40, -0.255)]
    s.part("wheel", "beadlock_ring", bm_lathe(bmesh.new(), WHEEL_CENTRE, beadlock, 24, out, smooth=False), "steel")
    heads = bmesh.new()
    for k in range(12):
        t = 2 * math.pi * (k + 0.5) / 12
        bm_cylinder(at(0.262, 0.452, t), "x", 0.017, 0.016, segments=6, bm=heads)
    s.part("wheel", "beadlock_bolts", heads, "steel")
    # The hub, its nuts and an orange cap, so a turn of the wheel shows.
    s.part("wheel", "hub", bm_cylinder(at(0.21, 0, 0), "x", 0.16, 0.07, segments=16), "steel", bevel=0.008)
    nuts = bmesh.new()
    for k in range(8):
        t = 2 * math.pi * k / 8
        bm_cylinder(at(0.252, 0.12, t), "x", 0.02, 0.018, segments=6, bm=nuts)
    s.part("wheel", "lug_nuts", nuts, "steel")
    s.part("wheel", "cap", bm_cylinder(at(0.265, 0, 0), "x", 0.085, 0.04, segments=16), "accent")
    s.part("wheel", "cap_nut", bm_cylinder(at(0.29, 0, 0), "x", 0.04, 0.02, segments=6), "steel")
    s.part("wheel", "valve", bm_cylinder(at(0.236, 0.39, math.radians(100)), "x", 0.012, 0.03, segments=6), "steel")
    # The inner side: a brake disc, and the carrier the arms reach into.
    s.part("wheel", "brake_disc", bm_cylinder(at(-0.16, 0, 0), "x", 0.30, 0.025, segments=20), "steel")
    s.part("wheel", "carrier", bm_cylinder(at(-0.235, 0, 0), "x", 0.24, 0.05, segments=16), "panel")
    s.proxy("wheel", "tyre", bm_cylinder(WHEEL_CENTRE, "x", WHEEL_RADIUS, 2 * WHEEL_HALF_WIDTH, segments=48))


# --- The chassis ------------------------------------------------------------------

def wheel_centres():
    """The centre of each wheel, as (side, axle z)."""
    return [(side, z) for side in SIDES for z in (WHEEL_CENTRE[2], WHEEL_CENTRE[2] + WHEELBASE)]


def build_chassis(s):
    build_lower_body(s)
    build_side_skins(s)
    build_upper_body(s)
    build_suspension(s)
    build_front(s)
    build_rear(s)
    build_chassis_markers(s)
    proxy_chassis(s)


def build_lower_body(s):
    # Between the arches: the hull under the cabin, with a shallow V belly.
    belly = [(-1.45, 0.80), (-0.95, 0.58), (0.95, 0.58), (1.45, 0.80), (1.45, 1.50), (-1.45, 1.50)]
    s.part("vehicle_chassis", "mid_hull", bm_prism(belly, "z", -0.8, 0.8), "paint", bevel=0.03)
    # The front and rear ends, before and after the arches.
    s.part("vehicle_chassis", "front_body", bm_box((-1.45, 0.62, -3.0), (1.45, DECK_LOW, -2.72)), "paint", bevel=0.03)
    s.part("vehicle_chassis", "rear_body", bm_box((-1.45, 0.62, 2.72), (1.45, DECK_LOW, 3.0)), "paint", bevel=0.03)
    # The frame between each pair of wheels, with the wells' liners.
    frame = bmesh.new()
    for z0, z1 in ((-2.72, -0.8), (0.8, 2.72)):
        bm_prism([(-0.6, 0.66), (-0.48, 0.56), (0.48, 0.56), (0.6, 0.66), (0.6, DECK_LOW), (-0.6, DECK_LOW)],
                 "z", z0, z1, bm=frame)
    s.part("vehicle_chassis", "frame", frame, "track", bevel=0.02)
    # Belly skid plates with bolt rows.
    skids = bmesh.new()
    for z0, z1 in ((-2.65, -1.0), (-0.75, 0.75), (1.0, 2.65)):
        bm_box((-0.42, 0.545, z0), (0.42, 0.565, z1), bm=skids)
    s.part("vehicle_chassis", "skid_plates", skids, "steel")


def build_side_skins(s):
    """Each side's outer skin, from the front to the back, with the two wheel
    arches cut out of it and flared lips round them; side armour plates with
    panel lines and bolts, an orange stripe, steps under the doors."""
    cz = WHEEL_CENTRE[2]
    outline = [(-3.0, 0.62), (-3.0, DECK_HIGH), (CABIN_Z[0], DECK_HIGH), (CABIN_Z[0], 1.5), (CABIN_Z[1], 1.5),
               (CABIN_Z[1], DECK_HIGH), (3.0, DECK_HIGH), (3.0, 0.62)]
    rear_arch = arch_points(cz + WHEELBASE, WHEEL_CENTRE[1], ARCH_RADIUS, 0.62)
    front_arch = arch_points(cz, WHEEL_CENTRE[1], ARCH_RADIUS, 0.62)
    outline += rear_arch + front_arch
    skins, lips, plates, heads, stripes, steps = (bmesh.new() for _ in range(6))
    for side in SIDES:
        x0, x1 = sorted((side * 1.45, side * 1.5))
        bm_prism(outline, "x", x0, x1, bm=skins)
        # Flared lips round both arches.
        for centre in (cz, cz + WHEELBASE):
            arc = arch_points(centre, WHEEL_CENTRE[1], ARCH_RADIUS, 0.66, count=16)
            stations = []
            for z, y in arc:
                d = Vector((0.0, y - WHEEL_CENTRE[1], z - centre)).normalized()
                inner, outer = ARCH_RADIUS - 0.005, ARCH_RADIUS + 0.09
                xa, xb = side * 1.49, side * 1.6
                stations.append([(xa, WHEEL_CENTRE[1] + d.y * inner, centre + d.z * inner),
                                 (xb, WHEEL_CENTRE[1] + d.y * (inner + 0.02), centre + d.z * (inner + 0.02)),
                                 (xb, WHEEL_CENTRE[1] + d.y * outer, centre + d.z * outer),
                                 (xa, WHEEL_CENTRE[1] + d.y * (outer + 0.03), centre + d.z * (outer + 0.03))])
            bm_sweep(lips, stations)
            for z, y in arc[2:-1:3]:
                d = Vector((0.0, y - WHEEL_CENTRE[1], z - centre)).normalized()
                r = ARCH_RADIUS + 0.06
                bm_cylinder((side * 1.605, WHEEL_CENTRE[1] + d.y * r, centre + d.z * r), "x", 0.016, 0.014,
                            segments=6, bm=heads)
        # Armour plates on the hull between the arches and at both ends, with
        # gaps between them that read as panel lines.
        xp0, xp1 = sorted((side * 1.5, side * 1.512))
        for z0, z1 in ((-0.78 + 0.0, -0.01), (0.01, 0.78)):
            bm_box((xp0, 0.72, z0), (xp1, 1.45, z1), bm=plates)
            for z in (z0 + 0.06, z1 - 0.06):
                for y in (0.78, 1.39):
                    bm_cylinder((side * 1.518, y, z), "x", 0.018, 0.014, segments=6, bm=heads)
        for z0, z1 in ((-2.98, -2.78), (2.78, 2.98)):
            bm_box((xp0, 0.7, z0), (xp1, 1.6, z1), bm=plates)
        # An orange stripe along the plates.
        xs0, xs1 = sorted((side * 1.512, side * 1.518))
        for z0, z1 in ((-0.74, -0.05), (0.05, 0.74), (-2.96, -2.8), (2.8, 2.96)):
            bm_box((xs0, 1.2, z0), (xs1, 1.27, z1), bm=stripes)
        # A ribbed step under the doors.
        xt0, xt1 = sorted((side * 1.5, side * 1.66))
        bm_box((xt0, 0.66, -0.7), (xt1, 0.7, 0.7), bm=steps)
        for k in range(9):
            z = -0.6 + k * 0.15
            bm_box((xt0, 0.7, z - 0.02), (xt1, 0.715, z + 0.02), bm=steps)
    s.part("vehicle_chassis", "side_skins", skins, "paint", bevel=0.012)
    s.part("vehicle_chassis", "arch_lips", lips, "panel")
    s.part("vehicle_chassis", "side_plates", plates, "panel")
    s.part("vehicle_chassis", "side_bolts", heads, "steel")
    s.part("vehicle_chassis", "side_stripes", stripes, "accent")
    s.part("vehicle_chassis", "steps", steps, "track")


def build_upper_body(s):
    """The deck over the front wheels and the bonnet on it, and the armoured
    box over the rear wheels."""
    s.part("vehicle_chassis", "front_deck", bm_box((-1.5, DECK_LOW, -3.0), (1.5, DECK_HIGH, CABIN_Z[0])), "paint",
           bevel=0.025)
    # The bonnet: a raised centre panel, louvres at its sides, a scoop.
    bonnet = [(-1.02, DECK_HIGH), (1.02, DECK_HIGH), (0.92, 2.06), (-0.92, 2.06)]
    s.part("vehicle_chassis", "bonnet", bm_prism(bonnet, "z", -2.95, CABIN_Z[0] - 0.02,
                                                 top_points=[(-1.02, DECK_HIGH), (1.02, DECK_HIGH), (0.92, 2.1),
                                                             (-0.92, 2.1)]), "paint", bevel=0.02)
    s.part("vehicle_chassis", "bonnet_panel", bm_box((-0.62, 2.07, -2.82), (0.62, 2.12, -1.25)), "paint", bevel=0.01)
    scoop = [(-0.34, 2.11), (0.34, 2.11), (0.3, 2.27), (-0.3, 2.27)]
    s.part("vehicle_chassis", "scoop", bm_prism(scoop, "z", -2.05, -1.35), "panel", bevel=0.015)
    slats = bmesh.new()
    for k in range(5):
        y = 2.135 + k * 0.03
        bm_box((-0.28, y, -2.065), (0.28, y + 0.014, -2.045), bm=slats)
    for side in SIDES:
        for k in range(7):
            z = -2.65 + k * 0.17
            x0, x1 = sorted((side * 0.7, side * 0.94))
            bm_box((x0, 2.075, z - 0.035), (x1, 2.1, z + 0.035), bm=slats)
    s.part("vehicle_chassis", "louvres", slats, "track")
    latches = bmesh.new()
    for x in (-0.45, 0.45):
        bm_box((x - 0.06, 1.92, -2.97), (x + 0.06, 2.0, -2.94), bm=latches)
    s.part("vehicle_chassis", "bonnet_latches", latches, "accent")
    hinges = bmesh.new()
    for x in (-0.7, 0.7):
        bm_cylinder((x, 2.1, -1.08), "x", 0.03, 0.16, segments=10, bm=hinges)
    s.part("vehicle_chassis", "bonnet_hinges", hinges, "steel")
    # Fender tops over the front wheels, with a lip at the front.
    fenders = bmesh.new()
    for side in SIDES:
        x0, x1 = sorted((side * 1.05, side * 1.5))
        bm_box((x0, DECK_HIGH, -2.95), (x1, DECK_HIGH + 0.02, -1.05), bm=fenders)
    s.part("vehicle_chassis", "fender_plates", fenders, "panel")
    # The rear box: a body with a lid in two plates, lockers on its sides.
    box = [(-1.5, DECK_LOW), (1.5, DECK_LOW), (1.5, 2.22), (1.42, 2.3), (-1.42, 2.3), (-1.5, 2.22)]
    s.part("vehicle_chassis", "rear_box", bm_prism(box, "z", CABIN_Z[1] + 0.02, 3.0), "paint", bevel=0.02)
    lids = bmesh.new()
    for z0, z1 in ((1.08, 1.98), (2.02, 2.92)):
        bm_box((-1.3, 2.3, z0), (1.3, 2.32, z1), bm=lids)
    s.part("vehicle_chassis", "box_lids", lids, "panel")
    lockers, handles, hinge_bars = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        xa, xb = sorted((side * 1.5, side * 1.512))
        for z0, z1 in ((1.12, 1.96), (2.04, 2.88)):
            bm_box((xa, 1.76, z0), (xb, 2.16, z1), bm=lockers)
            hx = sorted((side * 1.508, side * 1.53))
            bm_box((hx[0], 1.86, z1 - 0.12), (hx[1], 2.04, z1 - 0.08), bm=handles)
            hz = sorted((side * 1.512, side * 1.524))
            bm_box((hz[0], 2.1, z0 + 0.06), (hz[1], 2.14, z1 - 0.06), bm=hinge_bars)
    s.part("vehicle_chassis", "lockers", lockers, "panel")
    s.part("vehicle_chassis", "locker_handles", handles, "accent")
    s.part("vehicle_chassis", "locker_hinges", hinge_bars, "steel")
    # Twin exhaust stacks against the front of the box.
    stacks = bmesh.new()
    for side in SIDES:
        bm_cylinder((side * 1.32, 2.4, 1.12), "y", 0.065, 1.1, segments=14, bm=stacks)
        bm_cylinder((side * 1.32, 2.98, 1.12), "y", 0.075, 0.08, segments=14, bm=stacks)
    s.part("vehicle_chassis", "exhaust_stacks", stacks, "steel")
    guards = bmesh.new()
    for side in SIDES:
        bm_cylinder((side * 1.32, 2.42, 1.12), "y", 0.08, 0.5, segments=14, bm=guards)
    s.part("vehicle_chassis", "exhaust_guards", guards, "track")
    # The number on each side of the box, and a white band under it.
    numbers = bmesh.new()
    for side in SIDES:
        # Read from outside, the left side runs to +z and the right to -z.
        along = -side
        start = 2.42 - 0.2 * along
        for k, digit in enumerate("07"):
            digit_bars(numbers, digit, (start + along * 0.22 * k, 1.8), 0.3, side * 0.006, side * 1.53, along)
    s.part("vehicle_chassis", "numbers", numbers, "marking")


def build_suspension(s):
    """Double wishbones and an orange coil spring for each wheel, on the frame.
    The arms end inside the wheel, on its carrier disc."""
    arms, springs, dampers, brackets = (bmesh.new() for _ in range(4))
    hub_x = 0.985
    for side, z in wheel_centres():
        def p(x, y, dz=0.0):
            return (side * x, y, z + dz)
        for dz in (-0.32, 0.32):
            bm_tube(arms, p(0.6, 0.63, dz), p(hub_x, 0.66), 0.035)
            bm_tube(arms, p(0.6, 1.0, dz * 0.8), p(hub_x, 0.86), 0.03)
            bm_box(tuple(min(a, c) for a, c in zip(p(0.56, 0.57, dz - 0.06), p(0.62, 0.69, dz + 0.06))),
                   tuple(max(a, c) for a, c in zip(p(0.56, 0.57, dz - 0.06), p(0.62, 0.69, dz + 0.06))), bm=brackets)
        # A coil-over from the lower arm to a tower on the frame.
        low, high = Vector(p(0.84, 0.68, 0.12)), Vector(p(0.62, 1.55, 0.12))
        bm_tube(dampers, tuple(low), tuple(low.lerp(high, 0.55)), 0.04, segments=12)
        bm_tube(dampers, tuple(low.lerp(high, 0.45)), tuple(high), 0.026, segments=10)
        axis = (high - low).normalized()
        u = axis.cross(Vector((0.0, 0.0, 1.0))).normalized()
        v = axis.cross(u).normalized()
        turns, per_turn = 4, 8
        stations = []
        for i in range(turns * per_turn + 1):
            t = i / (turns * per_turn)
            a = 2 * math.pi * turns * t
            radial = u * math.cos(a) + v * math.sin(a)
            centre = low.lerp(high, 0.12 + 0.74 * t) + radial * 0.075
            stations.append([tuple(centre + (radial * math.cos(2 * math.pi * j / 4) + axis * math.sin(2 * math.pi * j / 4))
                                   * 0.016) for j in range(4)])
        bm_sweep(springs, stations)
        bm_box(tuple(min(a, c) for a, c in zip(p(0.52, 1.5, 0.0), p(0.66, DECK_LOW, 0.24))),
               tuple(max(a, c) for a, c in zip(p(0.52, 1.5, 0.0), p(0.66, DECK_LOW, 0.24))), bm=brackets)
    s.part("vehicle_chassis", "arms", arms, "steel")
    s.part("vehicle_chassis", "springs", springs, "accent")
    s.part("vehicle_chassis", "dampers", dampers, "track")
    s.part("vehicle_chassis", "suspension_brackets", brackets, "steel")


def build_front(s):
    """The front face over the ram: a grille, headlights in the fenders,
    indicators, and a tube hoop over the bonnet with two lamps."""
    grille = bmesh.new()
    bm_box((-0.8, 1.5, -3.02), (0.8, 1.66, -2.99), bm=grille)
    for k in range(11):
        x = -0.75 + k * 0.15
        bm_box((x - 0.025, 1.52, -3.04), (x + 0.025, 1.64, -3.0), bm=grille)
    s.part("vehicle_chassis", "grille", grille, "track")
    housings, lenses = bmesh.new(), bmesh.new()
    for side in SIDES:
        x0, x1 = sorted((side * 1.0, side * 1.45))
        bm_box((x0, 1.56, -3.03), (x1, 1.79, -2.99), bm=housings)
        for x in (1.1, 1.33):
            bm_cylinder((side * x, 1.675, -3.04), "z", 0.075, 0.02, segments=16, bm=lenses)
    s.part("vehicle_chassis", "headlight_housings", housings, "steel", bevel=0.006)
    s.part("vehicle_chassis", "headlights", lenses, "lamp")
    indicators = bmesh.new()
    for side in SIDES:
        x0, x1 = sorted((side * 1.36, side * 1.46))
        bm_box((x0, 1.84, -2.99), (x1, 1.9, -2.95), bm=indicators)
    s.part("vehicle_chassis", "indicators", indicators, "accent")
    # The hoop: two tubes from the cowl to a bar across the front, and down
    # tubes to the front body.
    hoop = bmesh.new()
    for side in SIDES:
        bm_tube(hoop, (side * 1.22, DECK_HIGH + 0.02, -1.1), (side * 1.02, 2.22, -2.88), 0.04)
        bm_tube(hoop, (side * 1.02, 2.22, -2.88), (side * 1.02, DECK_HIGH, -2.97), 0.04)
    bm_tube(hoop, (-1.02, 2.22, -2.88), (1.02, 2.22, -2.88), 0.04)
    s.part("vehicle_chassis", "front_hoop", hoop, "track")
    pods, pod_lenses = bmesh.new(), bmesh.new()
    for x in (-0.5, 0.5):
        bm_cylinder((x, 2.32, -2.86), "z", 0.1, 0.12, segments=16, bm=pods)
        bm_cylinder((x, 2.32, -2.93), "z", 0.085, 0.02, segments=16, bm=pod_lenses)
        bm_box((x - 0.03, 2.22, -2.89), (x + 0.03, 2.26, -2.83), bm=pods)
    s.part("vehicle_chassis", "lamp_pods", pods, "steel")
    s.part("vehicle_chassis", "lamp_lenses", pod_lenses, "lamp")


def build_rear(s):
    """The rear face: lights, a step bumper, a tow hitch and a rack of jerry
    cans on the box."""
    lights = bmesh.new()
    for side in SIDES:
        x0, x1 = sorted((side * 1.12, side * 1.4))
        bm_box((x0, 1.35, 2.99), (x1, 1.5, 3.03), bm=lights)
    s.part("vehicle_chassis", "tail_lights", lights, "accent")
    reverse = bmesh.new()
    for side in SIDES:
        bm_cylinder((side * 0.95, 1.425, 3.02), "z", 0.05, 0.03, segments=12, bm=reverse)
    s.part("vehicle_chassis", "reverse_lights", reverse, "lamp")
    s.part("vehicle_chassis", "rear_step", bm_box((-1.3, 0.64, 2.98), (1.3, 0.76, 3.16)), "track", bevel=0.006)
    treads = bmesh.new()
    for k in range(10):
        x = -1.17 + k * 0.26
        bm_box((x - 0.06, 0.76, 3.0), (x + 0.06, 0.775, 3.14), bm=treads)
    s.part("vehicle_chassis", "rear_step_treads", treads, "steel")
    s.part("vehicle_chassis", "hitch", bm_box((-0.12, 0.8, 2.99), (0.12, 0.98, 3.2)), "steel", bevel=0.015)
    s.part("vehicle_chassis", "hitch_pin", bm_cylinder((0.0, 0.89, 3.15), "y", 0.03, 0.24, segments=10), "steel")
    cans, caps = bmesh.new(), bmesh.new()
    for side in SIDES:
        for x in (0.82, 1.18):
            bm_box((side * x - 0.15, 1.74, 3.0), (side * x + 0.15, 2.22, 3.17), bm=cans)
            bm_cylinder((side * x - 0.07, 2.25, 3.085), "y", 0.03, 0.06, segments=10, bm=caps)
    s.part("vehicle_chassis", "jerry_cans", cans, "panel", bevel=0.02)
    s.part("vehicle_chassis", "jerry_can_caps", caps, "accent")
    rack = bmesh.new()
    for y in (1.8, 2.12):
        bm_box((-1.38, y - 0.015, 3.17), (1.38, y + 0.015, 3.2), bm=rack)
    s.part("vehicle_chassis", "can_rack", rack, "steel")


def build_chassis_markers(s):
    mount_marker(s, "vehicle_chassis", "mount_box_left", (-0.62, 2.32, 2.45), (0, 1, 0))
    mount_marker(s, "vehicle_chassis", "mount_box_right", (0.62, 2.32, 2.45), (0, 1, 0))
    mount_marker(s, "vehicle_chassis", "mount_box_front", (0.0, 2.32, 1.52), (0, 1, 0))
    mount_marker(s, "vehicle_chassis", "mount_bonnet_left", (-1.27, DECK_HIGH + 0.02, -2.0), (0, 1, 0))
    mount_marker(s, "vehicle_chassis", "mount_bonnet_right", (1.27, DECK_HIGH + 0.02, -2.0), (0, 1, 0))
    mount_marker(s, "vehicle_chassis", "mount_side_left", (-1.512, 1.08, -0.4), (-1, 0, 0))
    mount_marker(s, "vehicle_chassis", "mount_side_right", (1.512, 1.08, 0.4), (1, 0, 0))
    mount_marker(s, "vehicle_chassis", "mount_rear", (0.0, 1.98, 3.0), (0, 0, 1))


def proxy_chassis(s):
    s.proxy("vehicle_chassis", "mid", bm_box((-1.5, 0.5, -1.0), (1.5, 1.5, 1.0)))
    s.proxy("vehicle_chassis", "front", bm_box((-1.5, 0.5, -3.0), (1.5, 1.5, -2.5)))
    s.proxy("vehicle_chassis", "rear", bm_box((-1.5, 0.5, 2.5), (1.5, 1.5, 3.0)))
    s.proxy("vehicle_chassis", "front_frame", bm_box((-0.5, 0.5, -2.5), (0.5, 1.5, -1.0)))
    s.proxy("vehicle_chassis", "rear_frame", bm_box((-0.5, 0.5, 1.0), (0.5, 1.5, 2.5)))
    s.proxy("vehicle_chassis", "front_deck", bm_box((-1.5, 1.5, -3.0), (1.5, 2.0, -1.0)))
    s.proxy("vehicle_chassis", "rear_box", bm_box((-1.5, 1.5, 1.0), (1.5, 2.3, 3.0)))


# --- The cabin --------------------------------------------------------------------

def build_cabin(s):
    """Doors under a glasshouse with framed windows, a roof, mirrors, beacons,
    and an outside roll cage."""
    z0, z1 = CABIN_Z
    belt = 1.93
    s.part("vehicle_cabin", "body", bm_box((-1.3, 1.5, z0), (1.3, belt, z1)), "paint", bevel=0.03)
    low = [(-1.27, z0 + 0.03), (1.27, z0 + 0.03), (1.27, z1 - 0.03), (-1.27, z1 - 0.03)]
    top = [(-1.13, -0.7), (1.13, -0.7), (1.13, z1 - 0.1), (-1.13, z1 - 0.1)]
    s.part("vehicle_cabin", "glasshouse", bm_prism(low, "y", belt, CABIN_TOP - 0.07, top_points=top), "glass",
           bevel=0.01)
    s.part("vehicle_cabin", "roof", bm_box((-1.16, CABIN_TOP - 0.08, -0.73), (1.16, CABIN_TOP, z1 - 0.07)), "paint",
           bevel=0.02)
    roof_plates = bmesh.new()
    for za, zb in ((-0.68, 0.1), (0.14, z1 - 0.12)):
        bm_box((-1.08, CABIN_TOP, za), (1.08, CABIN_TOP + 0.012, zb), bm=roof_plates)
    s.part("vehicle_cabin", "roof_plates", roof_plates, "panel")

    # Window frames: pillars along the glass edges, a bar down the middle of
    # the windscreen, sills.
    frames = bmesh.new()

    def glass_point(fx, fy, side_z):
        """A point on the glasshouse at a share across (fx, -1 to 1) and up
        (fy, 0 to 1), on its front (side_z = 0) or back (1)."""
        zl = (z0 + 0.03) if side_z == 0 else (z1 - 0.03)
        zt = -0.7 if side_z == 0 else (z1 - 0.1)
        x = fx * (1.27 + (1.13 - 1.27) * fy)
        return (x, belt + (CABIN_TOP - 0.07 - belt) * fy, zl + (zt - zl) * fy)

    for fx in (-1.0, 1.0):
        bm_box_between(frames, glass_point(fx, 0.0, 0), glass_point(fx, 1.0, 0), 0.09, 0.05)
        bm_box_between(frames, glass_point(fx, 0.0, 1), glass_point(fx, 1.0, 1), 0.09, 0.05)
        # The pillar between the doors' windows.
        bm_box_between(frames, (fx * 1.275, belt, 0.02), (fx * 1.135, CABIN_TOP - 0.07, 0.02), 0.08, 0.04,
                       up=(0.0, 0.0, 1.0))
    bm_box_between(frames, glass_point(0.0, 0.0, 0), glass_point(0.0, 1.0, 0), 0.06, 0.04)
    bm_box((-1.3, belt - 0.02, z0 - 0.01), (1.3, belt + 0.03, z1 + 0.01), bm=frames)
    s.part("vehicle_cabin", "window_frames", frames, "paint")

    # Doors: panels with gaps between them, hinges and handles.
    doors, handles, hinges = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        xa, xb = sorted((side * 1.3, side * 1.312))
        for za, zb in ((z0 + 0.04, -0.015), (0.015, z1 - 0.04)):
            bm_box((xa, 1.56, za), (xb, belt - 0.04, zb), bm=doors)
            hx = sorted((side * 1.312, side * 1.335))
            bm_box((hx[0], 1.8, zb - 0.2), (hx[1], 1.83, zb - 0.06), bm=handles)
            for y in (1.62, 1.83):
                bm_cylinder((side * 1.318, y, za + 0.035), "y", 0.018, 0.08, segments=8, bm=hinges)
    s.part("vehicle_cabin", "doors", doors, "paint", bevel=0.004)
    s.part("vehicle_cabin", "door_handles", handles, "steel")
    s.part("vehicle_cabin", "door_hinges", hinges, "steel")
    # The number on each front door.
    numbers = bmesh.new()
    for side in SIDES:
        along = -side
        start = -0.5 - 0.14 * along
        for k, digit in enumerate("07"):
            digit_bars(numbers, digit, (start + along * 0.15 * k, 1.6), 0.19, side * 0.005, side * 1.312, along)
    s.part("vehicle_cabin", "door_numbers", numbers, "marking")

    # Mirrors on arms from the front corners.
    arms, heads, glass = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_tube(arms, (side * 1.3, 1.9, z0 + 0.1), (side * 1.56, 2.02, z0 + 0.05), 0.018, segments=8)
        bm_box((side * 1.56 - 0.06, 1.94, z0 - 0.02), (side * 1.56 + 0.06, 2.16, z0 + 0.06), bm=heads)
        bm_box((side * 1.56 - 0.05, 1.955, z0 + 0.06), (side * 1.56 + 0.05, 2.145, z0 + 0.065), bm=glass)
    s.part("vehicle_cabin", "mirror_arms", arms, "steel")
    s.part("vehicle_cabin", "mirror_heads", heads, "paint", bevel=0.01)
    s.part("vehicle_cabin", "mirror_glass", glass, "glass")

    # The roll cage, outside the glass.
    cage = bmesh.new()
    rail_y = CABIN_TOP + 0.04
    for side in SIDES:
        bm_tube(cage, (side * 1.25, belt + 0.02, z0 + 0.02), (side * 1.17, rail_y, -0.7), 0.04)
        bm_tube(cage, (side * 1.17, rail_y, -0.7), (side * 1.17, rail_y, z1 - 0.06), 0.04)
        bm_tube(cage, (side * 1.17, rail_y, z1 - 0.06), (side * 1.28, belt + 0.02, z1 - 0.03), 0.04)
        bm_tube(cage, (side * 1.36, 1.86, z0 + 0.04), (side * 1.36, 1.86, z1 - 0.04), 0.035)
        for z in (z0 + 0.04, z1 - 0.04):
            bm_tube(cage, (side * 1.3, 1.86, z), (side * 1.36, 1.86, z), 0.03)
    bm_tube(cage, (-1.17, CABIN_TOP - 0.03, -0.72), (1.17, CABIN_TOP - 0.03, -0.72), 0.035)
    bm_tube(cage, (-1.17, CABIN_TOP - 0.03, z1 - 0.06), (1.17, CABIN_TOP - 0.03, z1 - 0.06), 0.035)
    s.part("vehicle_cabin", "roll_cage", cage, "track")
    # Amber beacons on the roof's back corners, and an antenna.
    beacons, lenses = bmesh.new(), bmesh.new()
    for x in (-1.08, 1.08):
        bm_cylinder((x, CABIN_TOP + 0.03, 0.8), "y", 0.065, 0.06, segments=14, bm=beacons)
        bm_cylinder((x, CABIN_TOP + 0.1, 0.8), "y", 0.05, 0.09, segments=14, bm=lenses)
    s.part("vehicle_cabin", "beacon_bases", beacons, "steel")
    s.part("vehicle_cabin", "beacons", lenses, "accent")
    s.part("vehicle_cabin", "antenna", bm_cylinder((1.12, 2.85, 0.6), "y", 0.012, 0.7, segments=6), "steel")
    s.part("vehicle_cabin", "antenna_base", bm_cylinder((1.12, CABIN_TOP + 0.03, 0.6), "y", 0.04, 0.06, segments=10),
           "steel")
    s.proxy("vehicle_cabin", "body", bm_box((-1.3, 1.5, z0), (1.3, CABIN_TOP, z1)))


# --- The ram ----------------------------------------------------------------------

def build_ram(s):
    """A sloped plough at the front: a plate on gussets, teeth along its foot,
    a push bar on top and orange and dark chevrons."""
    profile = [(-3.0, 0.5), (-3.5, 0.5), (-3.6, 0.6), (-3.22, 1.56), (-3.0, 1.56)]
    s.part("vehicle_ram", "plate", bm_prism(profile, "x", -1.42, 1.42), "panel", bevel=0.025)
    wings = bmesh.new()
    for side in SIDES:
        x0, x1 = sorted((side * 1.42, side * 1.6))
        bm_prism([(-3.0, 0.55), (-3.32, 0.62), (-3.12, 1.5), (-3.0, 1.5)], "x", x0, x1, bm=wings)
    s.part("vehicle_ram", "wings", wings, "panel", bevel=0.02)
    gussets = bmesh.new()
    for x in (-1.2, -0.6, 0.0, 0.6, 1.2):
        bm_prism([(-3.5, 0.52), (-3.72, 0.6), (-3.3, 1.52), (-3.18, 1.54)], "x", x - 0.035, x + 0.035, bm=gussets)
    s.part("vehicle_ram", "gussets", gussets, "steel", bevel=0.01)
    teeth = bmesh.new()
    for k in range(9):
        x = -1.2 + k * 0.3
        if k % 2 == 0:
            continue
        bm_cylinder((x, 0.6, -3.72), "z", 0.06, 0.26, segments=8, bm=teeth, radius_end=0.012)
    s.part("vehicle_ram", "teeth", teeth, "steel")
    s.part("vehicle_ram", "push_bar", bm_cylinder((0.0, 1.56, -3.14), "x", 0.07, 3.1, segments=16), "steel")
    caps = bmesh.new()
    for x in (-1.58, 1.58):
        bm_cylinder((x, 1.56, -3.14), "x", 0.085, 0.05, segments=16, bm=caps)
    s.part("vehicle_ram", "push_bar_caps", caps, "accent")
    # Chevrons between the gussets, on the slope.
    low, high = Vector((0.0, 0.62, -3.58)), Vector((0.0, 1.5, -3.25))
    along = (high - low).normalized()
    out = Vector((0.0, along.z, -along.y))
    if out.z > 0:
        out = -out
    orange, dark = bmesh.new(), bmesh.new()
    for bay in range(4):
        x_mid = -0.9 + bay * 0.6
        for k in range(3):
            t = 0.2 + k * 0.28
            centre = low.lerp(high, t) + out * 0.005 + Vector((x_mid, 0.0, 0.0))
            slant = Vector((0.26, 0.0, 0.0)) + along * 0.16
            bm_oriented_box(orange if k % 2 == 0 else dark, centre,
                            (slant.normalized() * 0.2, (along - slant.normalized() * along.dot(slant.normalized())).normalized() * 0.045,
                             out * 0.006))
    s.part("vehicle_ram", "chevrons_orange", orange, "accent")
    s.part("vehicle_ram", "chevrons_dark", dark, "track")
    heads = bmesh.new()
    for x in (-1.35, -0.9, -0.3, 0.3, 0.9, 1.35):
        for t in (0.08, 0.92):
            p = low.lerp(high, t) + out * 0.01 + Vector((x, 0.0, 0.0))
            bm_cylinder(tuple(p), "z", 0.02, 0.03, segments=6, bm=heads)
    s.part("vehicle_ram", "bolts", heads, "steel")
    s.proxy("vehicle_ram", "plate", bm_box((-1.5, 0.5, -3.5), (1.5, 1.5, -3.0)))


# --- The roof turret and its gun --------------------------------------------------

def build_turret(s):
    """The ring the gun turns on: a square base plate bolted to the roof, with
    gussets at its corners, under a drum with an orange band and a bearing
    race. The drum is round, so the ring need not turn. The base plate fills
    the ring's square of cells, so the cell it is placed by is one of its
    cubes, as the workshop expects of a joint."""
    y0 = CABIN_TOP
    c = 0.94
    plate = [(-c + 0.18, -c), (c - 0.18, -c), (c, -c + 0.18), (c, c - 0.18), (c - 0.18, c), (-c + 0.18, c),
             (-c, c - 0.18), (-c, -c + 0.18)]
    s.part("vehicle_turret", "base_plate", bm_prism(plate, "y", y0, y0 + 0.06), "panel", bevel=0.008)
    heads, gussets, stripes = bmesh.new(), bmesh.new(), bmesh.new()
    for k in range(20):
        t = 2 * math.pi * (k + 0.5) / 20
        bm_cylinder((0.85 * math.cos(t), y0 + 0.07, 0.85 * math.sin(t)), "y", 0.02, 0.02, segments=6, bm=heads)
    for sx in SIDES:
        for sz in SIDES:
            corner = Vector((sx, 0.0, sz)).normalized()
            across = Vector((-sz, 0.0, sx)).normalized()
            base = corner * 0.79 + Vector((0.0, y0 + 0.06, 0.0))
            bm_oriented_box(gussets, base + corner * 0.17 + Vector((0.0, 0.09, 0.0)),
                            (corner * 0.17, Vector((0.0, 0.09, 0.0)), across * 0.025))
            for d in (-1, 1):
                bm_cylinder(tuple(corner * 1.12 + across * d * 0.1 + Vector((0.0, y0 + 0.07, 0.0))), "y", 0.022, 0.02,
                            segments=6, bm=heads)
            bm_oriented_box(stripes, corner * 1.17 + Vector((0.0, y0 + 0.062, 0.0)),
                            (corner * 0.035, Vector((0.0, 0.003, 0.0)), across * 0.11))
    s.part("vehicle_turret", "bolts", heads, "steel")
    s.part("vehicle_turret", "gussets", gussets, "steel")
    s.part("vehicle_turret", "corner_stripes", stripes, "accent")
    s.part("vehicle_turret", "drum", bm_cylinder((0.0, y0 + 0.24, 0.0), "y", 0.8, 0.36, segments=40), "paint",
           bevel=0.012)
    s.part("vehicle_turret", "band", bm_cylinder((0.0, y0 + 0.31, 0.0), "y", 0.806, 0.05, segments=40), "accent")
    # Stiffeners round the drum, and vision blocks between them.
    ribs, blocks, frames = bmesh.new(), bmesh.new(), bmesh.new()
    for k in range(12):
        t = 2 * math.pi * (k + 0.5) / 12
        radial = Vector((math.cos(t), 0.0, math.sin(t)))
        tangent = Vector((-math.sin(t), 0.0, math.cos(t)))
        bm_oriented_box(ribs, radial * 0.815 + Vector((0.0, y0 + 0.2, 0.0)),
                        (radial * 0.025, Vector((0.0, 0.13, 0.0)), tangent * 0.022))
        if k % 3 == 1:
            continue
        mid = 2 * math.pi * (k + 1) / 12
        radial = Vector((math.cos(mid), 0.0, math.sin(mid)))
        tangent = Vector((-math.sin(mid), 0.0, math.cos(mid)))
        bm_oriented_box(frames, radial * 0.805 + Vector((0.0, y0 + 0.17, 0.0)),
                        (radial * 0.012, Vector((0.0, 0.045, 0.0)), tangent * 0.11))
        bm_oriented_box(blocks, radial * 0.812 + Vector((0.0, y0 + 0.17, 0.0)),
                        (radial * 0.01, Vector((0.0, 0.03, 0.0)), tangent * 0.09))
    s.part("vehicle_turret", "ribs", ribs, "panel")
    s.part("vehicle_turret", "vision_frames", frames, "steel")
    s.part("vehicle_turret", "vision_blocks", blocks, "glass")
    s.part("vehicle_turret", "race", bm_cylinder((0.0, TURRET_TOP - 0.04, 0.0), "y", 0.82, 0.08, segments=40),
           "steel", bevel=0.01)
    s.proxy("vehicle_turret", "ring", bm_box((-1.0, y0, -1.0), (1.0, TURRET_TOP, 1.0)))


def build_gun(s):
    """A twin-barrelled gun behind a shield, on a turntable plate."""
    y0 = TURRET_TOP
    s.part("vehicle_gun", "turntable", bm_cylinder((0.0, y0 + 0.03, 0.0), "y", 0.72, 0.06, segments=40), "panel",
           bevel=0.008)
    arrow = bm_prism([(-0.08, -0.5), (0.0, -0.66), (0.08, -0.5)], "y", y0 + 0.06, y0 + 0.068)
    s.part("vehicle_gun", "arrow", arrow, "accent")
    # The shield: a front plate leaning back, angled side plates.
    front = [(-0.6, -0.62), (0.6, -0.62), (0.6, -0.56), (-0.6, -0.56)]
    s.part("vehicle_gun", "shield_front", bm_prism(front, "y", y0 + 0.06, y0 + 0.55,
                                                   top_points=[(-0.56, -0.5), (0.56, -0.5), (0.56, -0.44),
                                                               (-0.56, -0.44)]), "paint", bevel=0.01)
    sides = bmesh.new()
    for side in SIDES:
        bm_prism([(side * 0.6, -0.6), (side * 0.72, 0.25), (side * 0.67, 0.25), (side * 0.55, -0.6)], "y",
                 y0 + 0.06, y0 + 0.45, bm=sides)
    s.part("vehicle_gun", "shield_sides", sides, "paint", bevel=0.01)
    stripe = bmesh.new()
    bm_oriented_box(stripe, Vector((0.0, y0 + 0.42, -0.553)), (Vector((0.4, 0, 0)), Vector((0, 0.025, -0.006)),
                                                               Vector((0, 0.0015, 0.004))))
    s.part("vehicle_gun", "shield_stripe", stripe, "accent")
    s.part("vehicle_gun", "vision_block", bm_box((-0.42, y0 + 0.5, -0.5), (-0.22, y0 + 0.58, -0.44)), "glass")
    # The receiver, its ammunition box and feed, the cradle.
    s.part("vehicle_gun", "receiver", bm_box((-0.2, BARREL_Y - 0.13, -0.5), (0.2, BARREL_Y + 0.14, 0.42)), "steel",
           bevel=0.02)
    s.part("vehicle_gun", "cradle", bm_box((-0.26, y0 + 0.06, -0.3), (0.26, BARREL_Y - 0.13, 0.3)), "panel",
           bevel=0.015)
    s.part("vehicle_gun", "ammo_box", bm_box((-0.52, y0 + 0.08, -0.25), (-0.27, y0 + 0.4, 0.2)), "track",
           bevel=0.015)
    s.part("vehicle_gun", "feed", bm_box((-0.28, BARREL_Y - 0.05, -0.15), (-0.19, BARREL_Y + 0.05, 0.05)), "steel")
    handles = bmesh.new()
    for x in (-0.15, 0.15):
        bm_tube(handles, (x, BARREL_Y, 0.42), (x, BARREL_Y - 0.05, 0.56), 0.02, segments=8)
    bm_tube(handles, (-0.15, BARREL_Y - 0.05, 0.56), (0.15, BARREL_Y - 0.05, 0.56), 0.02, segments=8)
    s.part("vehicle_gun", "handles", handles, "steel")
    # Two barrels with jackets and muzzle brakes.
    barrels, jackets, brakes = bmesh.new(), bmesh.new(), bmesh.new()
    for x in (-0.1, 0.1):
        bm_cylinder((x, BARREL_Y, -1.42), "z", 0.042, 1.84, segments=14, bm=barrels)
        bm_cylinder((x, BARREL_Y, -0.86), "z", 0.068, 0.7, segments=14, bm=jackets)
        bm_cylinder((x, BARREL_Y, -2.3), "z", 0.06, 0.14, segments=14, bm=brakes)
    s.part("vehicle_gun", "barrels", barrels, "steel")
    s.part("vehicle_gun", "jackets", jackets, "panel")
    s.part("vehicle_gun", "muzzle_brakes", brakes, "track")
    s.part("vehicle_gun", "barrel_clamp", bm_box((-0.18, BARREL_Y - 0.07, -1.32), (0.18, BARREL_Y + 0.07, -1.24)),
           "steel", bevel=0.01)
    s.proxy("vehicle_gun", "body", bm_box((-0.5, y0, -0.75), (0.5, y0 + 0.5, 0.5)))
    s.proxy("vehicle_gun", "barrel", bm_box((-0.25, y0, -2.5), (0.25, y0 + 0.5, -0.75)))


BUILDERS = {
    "wheel": build_wheel,
    "vehicle_chassis": build_chassis,
    "vehicle_cabin": build_cabin,
    "vehicle_ram": build_ram,
    "vehicle_turret": build_turret,
    "vehicle_gun": build_gun,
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


def wheel_placements(front_left):
    """The cells of the four wheels, from the front left wheel's: the rear left
    one is moved back by the wheelbase, the right ones are turned around."""
    rear_left = [(x, y, z + WHEELBASE_CELLS) for x, y, z in front_left]
    return front_left + rear_left + [rotated_half_turn(c) for c in front_left + rear_left]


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


def cut_module(cubes, claimed_by_others, islands, cutter):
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


# --- Preview ---------------------------------------------------------------------------

def render_previews(folder):
    """Renders the uncut model from three sides with Eevee, for review."""
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    world = bpy.data.worlds.new("preview")
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.45, 0.5, 0.58, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), 0.0, math.radians(35))
    scene.collection.objects.link(sun)
    floor_bm = bm_box((-20, -0.02, -20), (20, 0.0, 20))
    floor = bpy.data.objects.new("floor", bpy.data.meshes.new("floor"))
    floor_bm.to_mesh(floor.data)
    floor_bm.free()
    floor.data.materials.append(make_material("floor", (0.36, 0.37, 0.38), 0.0, 0.8))
    scene.collection.objects.link(floor)
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.lens = 50
    scene.collection.objects.link(camera)
    scene.camera = camera
    # The other three wheels, as the game places them.
    turn = Matrix.Rotation(math.pi, 4, "Z")
    back = Matrix.Translation(b(0.0, 0.0, WHEELBASE))
    for name, matrix in (("rear_left", back), ("front_right", turn @ back), ("rear_right", turn)):
        for obj in list(bpy.data.collections["wheel"].objects):
            copy = obj.copy()
            copy.matrix_world = matrix @ obj.matrix_world
            scene.collection.objects.link(copy)
    target = b(0.0, 1.4, 0.0)
    for name, eye in (("front_left", (-7.5, 4.0, -8.5)), ("rear_right", (7.5, 4.5, 8.5)),
                      ("side", (-11.0, 2.0, 0.5)), ("front", (0.8, 2.2, -11.0))):
        camera.location = b(*eye)
        camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(folder / f"vehicle-{name}.png")
        bpy.ops.render.render(write_still=True)
        print(f"rendered {scene.render.filepath}")


# --- Main ------------------------------------------------------------------------------

CUTTER_SLOTS = []


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    preview = next((a.split("=", 1)[1] for a in args if a.startswith("--preview=")), None)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = make_materials()
    builder = Builder(materials)
    for module, build in BUILDERS.items():
        build(builder)
    if preview:
        render_previews(preview)
        return
    BLEND.parent.mkdir(parents=True, exist_ok=True)
    # The scene and what it uses, without the window manager, which would keep
    # the machine's last file browser folder.
    bpy.data.libraries.write(str(BLEND), {bpy.context.scene}, compress=True)
    print(f"saved {BLEND}")

    claimed = {cell: "core" for cell in CORE_CELLS}
    cubes = {}
    for module in BUILD_ORDER:
        found = find_cubes(module, claimed)
        placed = wheel_placements(found) if module == "wheel" else found
        for cell in placed:
            claimed[cell] = module
        cubes[module] = found
        print(f"{module}: {len(found)} cubes")

    cut_material = make_material("cut", (0.16, 0.13, 0.11), 0.2, 0.85)
    slots = list(materials.values())
    CUTTER_SLOTS.extend(slots + [cut_material])
    material_index = {material.name: i for i, material in enumerate(slots)}
    cutter = Cutter(slots, cut_material)
    layout_types = {}
    total_triangles = 0
    for module in BUILD_ORDER:
        mine = cubes[module]
        owned = set(wheel_placements(mine)) if module == "wheel" else set(mine)
        others = set(claimed) - owned
        origin = tuple(min(c[i] for c in mine) for i in range(3))
        islands = islands_of(module, material_index)
        pieces, dropped = cut_module(mine, others, islands, cutter)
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
        total_triangles += triangles * (4 if module == "wheel" else 1)
        # Free the names for the next module's pieces.
        for obj in objects:
            mesh = obj.data
            bpy.data.objects.remove(obj)
            bpy.data.meshes.remove(mesh)
        print(f"{module}: {len(objects)} pieces for {len(mine)} cubes, {triangles} triangles, "
              f"{dropped} stray bits dropped")
        entry = {"model": f"{MODELS_RES}/{module}.glb", "cubes": local_cubes, "origin": list(origin)}
        if module == "vehicle_gun":
            # Shots leave from the front cube beside the barrels' axis (x = 0).
            front = min(c[2] for c in mine)
            muzzle = max((c for c in mine if c[2] == front), key=lambda c: (c[0], -c[1]))
            centre = [(muzzle[i] + 0.5) * CELL for i in range(3)]
            entry["muzzle_cube"] = [muzzle[i] - origin[i] for i in range(3)]
            entry["muzzle_offset"] = [0.0 - centre[0], BARREL_Y - centre[1], 0.0]
        layout_types[module] = entry
    print(f"vehicle: {total_triangles} triangles drawn, the wheel counted four times")

    def placed(module, facing=FORWARD, mount=None):
        entry = {"type": module, "cell": layout_types[module]["origin"], "facing": list(facing)}
        if mount:
            entry["mount"] = list(mount)
        return entry

    front_left = layout_types["wheel"]["origin"]
    rear_left = [front_left[0], front_left[1], front_left[2] + WHEELBASE_CELLS]

    def turned(cell):
        return {"type": "wheel", "facing": list(BACKWARD), "cell": [-cell[0] - 1, cell[1], -cell[2] - 1]}

    design = [
        {"type": "wheel", "cell": list(front_left), "facing": list(FORWARD)},
        {"type": "wheel", "cell": rear_left, "facing": list(FORWARD)},
        turned(rear_left),
        turned(front_left),
        placed("vehicle_chassis"),
        placed("vehicle_ram"),
        placed("vehicle_cabin"),
        {"type": "core", "cell": [min(c[i] for c in CORE_CELLS) for i in range(3)], "facing": list(FORWARD)},
        placed("vehicle_turret"),
        placed("vehicle_gun", mount=TURRET_MOUNT),
    ]
    LAYOUT.write_text(json.dumps({"cell_size": CELL, "types": layout_types, "design": design}, indent=1) + "\n",
                      encoding="utf-8", newline="\n")
    print(f"wrote {LAYOUT}")


main()
