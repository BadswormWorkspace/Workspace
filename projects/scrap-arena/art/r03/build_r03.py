"""Build the Scrap Arena R03 dune buggy base in Blender, cut it into 0.5 m cubes and export it.

R03 is the four-wheel compact dune buggy with an exposed roll cage of
art/studies/chassis-candidates/wheels-01.png: light and fast, the opposite of
the vehicle. An open tube cage stands over the cockpit, where the core rides
as a driver would; a narrow nose with a yellow hood runs between big balloon
tyres; a flat-four engine with its exhausts hangs out at the back.

  blender -b --factory-startup -P art/r03/build_r03.py
      builds the base through art/shared/base_pipeline.py: the glbs in
      game/data/models/r03/, art/r03/r03_layout.json and art/r03/r03.blend;
  blender -b --factory-startup -P art/r03/build_r03.py -- --preview=<folder>
      renders the uncut model from four sides with Eevee into <folder>, as
      art/vehicle/build_vehicle.py does, and stops.

Its module types:
  - r03_chassis, a body type: the nose tub with the hood, the front bumper with
    the front port, the front suspension and fenders, the side pods with the
    side ports, the cowl and the floor round the core;
  - r03_cage: the roll cage over the cockpit, its tubes not solid, with a solid
    roof plate and, on it, the raised mount box of the top port, which can
    carry a weapon;
  - r03_engine, a body type: the rear frame with the flat-four engine, the
    transaxle and drive shafts, the exhausts, the rear suspension and fenders,
    the rear port, and the rack deck at the cage's top behind its main hoop,
    whose top gives the base its roof anchors;
  - r03_wheel: the front left wheel. The other three are its placements, the
    right ones turned around, as with the vehicle.

The keep-clear volumes stand for the base's own locomotion only
(m2-occupancy-design.md, goals 5 and 6): each wheel's spin and suspension
travel (on r03_wheel, so every placement has it) and each front wheel's
steering sweep (on r03_chassis, so the rear wheels have none). A weapon on the
top port reserves no space here: its arc is reduced when it is mounted.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Each type's parts stay in its own cubes
or in cells no type claims: the cut drops geometry in another type's cubes or
in the core's.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
from base_pipeline import BaseBuild, copy_matrix  # noqa: E402
from modelling import (b, bm_box, bm_box_between, bm_cylinder, bm_lathe, bm_oriented_box, bm_prism,  # noqa: E402
                       bm_sweep, bm_tube, make_material)

MODELS = PROJECT / "game" / "data" / "models" / "r03"
MODELS_RES = "res://data/models/r03"
LAYOUT = HERE / "r03_layout.json"
BLEND = HERE / "r03.blend"

CHASSIS, CAGE, ENGINE, WHEEL = "r03_chassis", "r03_cage", "r03_engine", "r03_wheel"
BUILD_ORDER = [WHEEL, CAGE, ENGINE, CHASSIS]
BODY_TYPES = [CHASSIS, ENGINE]
# The wheel's proxy is a cylinder, which fills each of its four cubes by 79%.
THRESHOLDS = {WHEEL: 0.6}
FORWARD = (0, 0, -1)
BACKWARD = (0, 0, 1)
SIDES = (-1, 1)
CELL = 0.5

# The wheels: the front left hub, the wheelbase and the tyre. The hub sits on a
# grid line in y and z, so the game's footprint centre of the wheel's 2 x 2
# cubes is level with it; in x it is 0.1 m outboard of that centre, which the
# game steers about (WheelMotion, CarHandling.MAX_STEER).
WHEEL_RADIUS = 0.5
HUB = (-0.85, 0.5, -1.5)
WHEELBASE = 2.5
TYRE_HALF = 0.242
STEER_PIVOT_X = 0.75
MAX_STEER = 34.0
TRAVEL = 0.15
# The game moves each wheel's whole model (WheelMotion): it spins it about the
# hub axis, steers it about the vertical axis through the footprint centre and
# lifts or drops it by TRAVEL, while the suspension stays on the chassis and the
# engine. So everything on the wheel is round about the hub axis: the linkage
# (wishbones, tie rods, rear links, drive shafts) ends at |x| LINK_END, in the
# body's cubes, on the inner face of a round carrier on the wheel, which starts
# at |x| CARRIER_FACE, in the wheel's cubes (they start at |x| 0.5). The
# wishbones' ends sit LINK_SPREAD above and below the hub's height (the rear
# links' REAR_LINK_SPREAD, round the drive shaft's boot) and the tie rods'
# TIE_ROD_DZ ahead of it, so they stay in the carrier, or within 0.03 m of it,
# at any steer and travel. The carrier is small enough for its sweep at full
# lock to miss the front coil-overs.
LINK_END = 0.495
CARRIER_FACE = 0.502
CARRIER_RADIUS = 0.25
LINK_SPREAD = 0.07
REAR_LINK_SPREAD = 0.08
TIE_ROD_DZ = -0.09
# The cells of the front left wheel's origin, and of the rear left one's.
FRONT_LEFT_CELL = (-2, 0, -4)
REAR_LEFT_CELL = (-2, 0, 1)
# The core rides in the cockpit, under the cage.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-1, 0)]
# Each type's origin cell, its lowest cell on each axis, where it is placed
# facing -z (base_pipeline.split_placements checks it).
ORIGINS = {CHASSIS: (-2, 0, -5), CAGE: (-2, 2, -2), ENGINE: (-2, 1, 1)}

# The body: the nose from its front to the cowl, the hood on it, the side pods.
NOSE_FRONT = -2.1
COWL_Z = -1.0
HOOD_Z = (NOSE_FRONT + 0.03, COWL_Z - 0.02)
POD_FRONT, POD_BACK = -0.84, 0.44
POD_TOP = 0.993
# The cage: its tubes and the height of its roof tubes, the roof plate's top
# and the top port on the mount box.
TUBE = 0.034
ROOF_Y = 1.78
ROOF_TOP = ROOF_Y + TUBE + 0.024
TOP_PORT = (0.0, ROOF_TOP + 0.28, 0.02)
# The rack deck behind the main hoop, its top surface, level with the roof, and
# the frame's rails under it.
DECK_TOP = 1.8
DECK_RAIL_Y = DECK_TOP - 0.055


# --- Helpers ---------------------------------------------------------------------

def box(bm, a, c):
    """A box between two corners given in any order."""
    return bm_box(tuple(min(p, q) for p, q in zip(a, c)), tuple(max(p, q) for p, q in zip(a, c)), bm)


def mirror(side, point):
    return (side * point[0], point[1], point[2])


def hood_y(z):
    """The hood's top at z, along its middle."""
    return 0.86 + 0.13 * (z - HOOD_Z[0]) / (HOOD_Z[1] - HOOD_Z[0])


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


def bm_ball(bm, point, radius):
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=radius, matrix=Matrix.Translation(b(*point)))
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
DIGITS = {"0": "abcdef", "3": "abcdg"}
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


def link(bm, start, side, y, z, radius, housing=None):
    """A suspension link from `start` to a ball joint on the wheel's carrier:
    the tube stops inside the joint's housing, a short cylinder along x whose
    outer face is at |x| LINK_END, so no part of it crosses into the wheel's
    cubes. The housing is drawn when its radius is given; an A-arm's two tubes
    share one."""
    bm_tube(bm, start, (side * (LINK_END - 0.025), y, z), radius)
    if housing:
        bm_cylinder((side * (LINK_END - 0.0275), y, z), "x", housing, 0.055, segments=12, bm=bm)
    return bm


def bolt_heads(bm, points, axis, radius=0.014, length=0.014):
    for p in points:
        bm_cylinder(p, axis, radius, length, segments=6, bm=bm)
    return bm


# --- The wheel -------------------------------------------------------------------

def build_wheel(s):
    """The front left wheel: a balloon tyre with big blocks, a dished rim with a
    beadlock ring, a hub with a dark cap, and on its inner side a brake disc, a
    spindle and the round carrier the suspension's linkage ends on (see
    LINK_END). Nothing on it steers or stands off the hub axis, as the game
    spins the whole wheel."""
    cx, cy, cz = HUB
    out = -1.0  # The left wheel's outer face looks towards -x.

    def at(d, r, t):
        return (cx + out * d, cy + r * math.cos(t), cz + r * math.sin(t))

    base = 0.462
    tyre = [(0.29, -0.205), (0.32, -0.232), (0.39, -0.242), (0.43, -0.237), (0.452, -0.222), (base, -0.19),
            (base, 0.19), (0.452, 0.222), (0.43, 0.237), (0.39, 0.242), (0.32, 0.232), (0.29, 0.205)]
    s.part(WHEEL, "tyre", bm_lathe(bmesh.new(), HUB, tyre, 32, out), "rubber")
    # Two staggered rows of big angled blocks, and blocks on the shoulders.
    tread = bmesh.new()
    count = 16
    for k in range(count):
        for row, d in enumerate((-0.1, 0.1)):
            t = 2 * math.pi * (k + 0.5 * row) / count
            radial = Vector((0.0, math.cos(t), math.sin(t)))
            tangent = Vector((0.0, -math.sin(t), math.cos(t)))
            across = Vector((out, 0.0, 0.0))
            lean = math.radians(18 if row == 0 else -18)
            a = across * math.cos(lean) + tangent * math.sin(lean)
            tn = tangent * math.cos(lean) - across * math.sin(lean)
            bm_oriented_box(tread, Vector(at(d, base + 0.016, t)), (a * 0.075, radial * 0.0165, tn * 0.05))
        if k % 2:
            continue
        t = 2 * math.pi * (k + 0.25) / count
        radial = Vector((0.0, math.cos(t), math.sin(t)))
        tangent = Vector((0.0, -math.sin(t), math.cos(t)))
        for d in (-0.226, 0.226):
            bm_oriented_box(tread, Vector(at(d, 0.43, t)), (Vector((0.016, 0.0, 0.0)), radial * 0.035, tangent * 0.042))
    s.part(WHEEL, "tread", tread, "rubber")
    # The rim: its barrel, a dish from the bead to the hub with ribs on it, a
    # beadlock ring with its bolts.
    barrel = [(0.292, -0.2), (0.292, 0.2), (0.278, 0.2), (0.278, -0.2)]
    s.part(WHEEL, "rim_barrel", bm_lathe(bmesh.new(), HUB, barrel, 24, out, smooth=False), "accent")
    dish = [(0.295, 0.214), (0.295, 0.196), (0.12, 0.13), (0.12, 0.148)]
    s.part(WHEEL, "dish", bm_lathe(bmesh.new(), HUB, dish, 24, out, smooth=False), "accent")
    ribs = bmesh.new()
    for k in range(6):
        t = 2 * math.pi * k / 6
        tangent = Vector((0.0, -math.sin(t), math.cos(t)))
        inner, outer = Vector(at(0.162, 0.135, t)), Vector(at(0.218, 0.28, t))
        along = (outer - inner) / 2
        bm_oriented_box(ribs, (inner + outer) / 2, (along, tangent * 0.022, along.cross(tangent).normalized() * 0.014))
    s.part(WHEEL, "dish_ribs", ribs, "panel")
    beadlock = [(0.33, 0.24), (0.33, 0.222), (0.27, 0.222), (0.27, 0.24)]
    s.part(WHEEL, "beadlock_ring", bm_lathe(bmesh.new(), HUB, beadlock, 24, out, smooth=False), "steel")
    heads = bmesh.new()
    for k in range(10):
        bm_cylinder(at(0.247, 0.30, 2 * math.pi * (k + 0.5) / 10), "x", 0.013, 0.014, segments=6, bm=heads)
    s.part(WHEEL, "beadlock_bolts", heads, "steel")
    # The hub, its nuts, a dark cap and the valve.
    s.part(WHEEL, "hub", bm_cylinder(at(0.165, 0, 0), "x", 0.085, 0.05, segments=16), "steel", bevel=0.006)
    nuts = bmesh.new()
    for k in range(5):
        bm_cylinder(at(0.197, 0.055, 2 * math.pi * k / 5), "x", 0.014, 0.016, segments=6, bm=nuts)
    s.part(WHEEL, "lug_nuts", nuts, "steel")
    s.part(WHEEL, "cap", bm_cylinder(at(0.2, 0, 0), "x", 0.04, 0.03, segments=12), "track")
    s.part(WHEEL, "cap_nut", bm_cylinder(at(0.218, 0, 0), "x", 0.02, 0.012, segments=6), "steel")
    s.part(WHEEL, "valve", bm_cylinder(at(0.205, 0.255, math.radians(100)), "x", 0.009, 0.025, segments=6), "steel")
    # The inner side: a brake disc, the spindle, and the carrier: a drum from
    # the wheel's cubes' inner edge to just inside the tyre, chamfered at its
    # face, with a groove round it. The spindle closes the drum's centre.
    s.part(WHEEL, "brake_disc", bm_cylinder(at(-0.1, 0, 0), "x", 0.2, 0.018, segments=20), "steel")
    face = -(abs(cx) - CARRIER_FACE)
    r = CARRIER_RADIUS
    drum = [(0.03, face), (r - 0.03, face), (r, face + 0.028), (r, face + 0.06), (r - 0.018, face + 0.064),
            (r - 0.018, face + 0.072), (r, face + 0.076), (r, face + 0.084), (r - 0.06, face + 0.098),
            (0.03, face + 0.098)]
    s.part(WHEEL, "carrier", bm_lathe(bmesh.new(), HUB, drum, 32, out, smooth=False), "track")
    spindle_end = face + 0.004
    s.part(WHEEL, "spindle", bm_cylinder(at((spindle_end - 0.07) / 2, 0, 0), "x", 0.045, abs(spindle_end) - 0.07,
                                         segments=12), "steel")
    s.proxy(WHEEL, bm_cylinder((-0.75, cy, cz), "x", WHEEL_RADIUS, CELL, segments=48))


# --- The chassis -----------------------------------------------------------------

def build_chassis(s):
    build_nose(s)
    build_front_bumper(s)
    build_front_suspension(s)
    build_front_fenders(s)
    build_pods(s)
    build_cockpit(s)
    proxy_chassis(s)


def build_nose(s):
    """The nose tub between the front wheels, narrow enough for them to steer
    34 degrees each way, the yellow hood on it with stripes, pins and louvres,
    and a skid plate under it."""
    front = [(-0.2, 0.36), (0.2, 0.36), (0.26, 0.47), (0.26, 0.72), (0.2, 0.835), (-0.2, 0.835), (-0.26, 0.72),
             (-0.26, 0.47)]
    back = [(-0.24, 0.33), (0.24, 0.33), (0.3, 0.45), (0.3, 0.8), (0.26, 0.965), (-0.26, 0.965), (-0.3, 0.8),
            (-0.3, 0.45)]
    s.part(CHASSIS, "nose_tub", bm_prism(front, "z", NOSE_FRONT, COWL_Z, top_points=back), "paint", bevel=0.02)
    hood_front = [(-0.215, 0.832), (0.215, 0.832), (0.195, 0.86), (-0.195, 0.86)]
    hood_back = [(-0.275, 0.962), (0.275, 0.962), (0.255, 0.99), (-0.255, 0.99)]
    s.part(CHASSIS, "hood", bm_prism(hood_front, "z", HOOD_Z[0], HOOD_Z[1], top_points=hood_back), "accent",
           bevel=0.008)
    stripes = bmesh.new()
    for x in (-0.11, 0.11):
        z0, z1 = NOSE_FRONT + 0.06, COWL_Z - 0.05
        bm_prism([(x - 0.025, hood_y(z0) - 0.002), (x + 0.025, hood_y(z0) - 0.002), (x + 0.025, hood_y(z0) + 0.004),
                  (x - 0.025, hood_y(z0) + 0.004)], "z", z0, z1,
                 top_points=[(x - 0.025, hood_y(z1) - 0.002), (x + 0.025, hood_y(z1) - 0.002),
                             (x + 0.025, hood_y(z1) + 0.004), (x - 0.025, hood_y(z1) + 0.004)], bm=stripes)
    s.part(CHASSIS, "hood_stripes", stripes, "marking")
    louvres = bmesh.new()
    for k in range(5):
        z = -1.42 + k * 0.07
        y = hood_y(z)
        box(louvres, (-0.06, y - 0.004, z - 0.016), (0.06, y + 0.016, z + 0.016))
    s.part(CHASSIS, "hood_louvres", louvres, "track")
    pins = bmesh.new()
    for x in (-0.17, 0.17):
        z = NOSE_FRONT + 0.1
        bm_cylinder((x, hood_y(z) + 0.008, z), "y", 0.016, 0.03, segments=8, bm=pins)
        box(pins, (x - 0.008, hood_y(z), z - 0.05), (x + 0.008, hood_y(z) + 0.014, z + 0.05))
    s.part(CHASSIS, "hood_pins", pins, "steel")
    skid = bmesh.new()
    bm_prism([(-0.18, 0.345), (0.18, 0.345), (0.18, 0.362), (-0.18, 0.362)], "z", NOSE_FRONT + 0.02, COWL_Z - 0.02,
             top_points=[(-0.22, 0.315), (0.22, 0.315), (0.22, 0.332), (-0.22, 0.332)], bm=skid)
    box(skid, (-0.05, 0.33, NOSE_FRONT - 0.05), (0.05, 0.39, NOSE_FRONT + 0.03))
    s.part(CHASSIS, "nose_skid", skid, "steel")


def build_front_bumper(s):
    """A tube bumper round the nose with a solid push plate in its middle, the
    front port's seat, and round headlights on its corner posts."""
    z_front = -2.165
    plate_z = (-2.19, -2.14)
    tubes = bmesh.new()
    for side in SIDES:
        for y in (0.45, 0.8):
            bm_pipe(tubes, [mirror(side, (0.215, y, z_front)), mirror(side, (0.42, y, z_front)),
                            mirror(side, (0.42, y, -2.04)), mirror(side, (0.24, y, -2.01))], 0.026, bend=0.07)
        bm_pipe(tubes, [mirror(side, (0.42, 0.45, z_front)), mirror(side, (0.42, 0.8, z_front))], 0.026)
    s.part(CHASSIS, "bumper_tubes", tubes, "steel", solid=False)
    s.part(CHASSIS, "push_plate", box(bmesh.new(), (-0.22, 0.42, plate_z[0]), (0.22, 0.82, plate_z[1])), "panel",
           bevel=0.008)
    brackets = bmesh.new()
    for x in (-0.11, 0.11):
        box(brackets, (x - 0.03, 0.5, plate_z[1] - 0.002), (x + 0.03, 0.76, NOSE_FRONT + 0.01))
    s.part(CHASSIS, "push_plate_brackets", brackets, "track")
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, plate_z[0] - 0.005) for x in (-0.195, 0.195) for y in (0.445, 0.795)], "z")
    s.part(CHASSIS, "push_plate_bolts", heads, "steel")
    housings, lenses = bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_cylinder(mirror(side, (0.42, 0.875, -2.152)), "z", 0.068, 0.07, segments=16, bm=housings)
        box(housings, mirror(side, (0.4, 0.8, -2.13)), mirror(side, (0.44, 0.83, -2.17)))
        bm_cylinder(mirror(side, (0.42, 0.875, -2.19)), "z", 0.056, 0.012, segments=16, bm=lenses)
    s.part(CHASSIS, "headlight_housings", housings, "track", solid=False)
    s.part(CHASSIS, "headlights", lenses, "lamp", solid=False)


def build_front_suspension(s):
    """Double wishbones and an orange coil-over for each front wheel, from the
    nose to the wheel's carrier, a shock tower on the hood's edge, and the tie
    rods from the rack in the nose to the carrier, ahead of the hub."""
    arms, brackets, rods = bmesh.new(), bmesh.new(), bmesh.new()
    damper_parts = (bmesh.new(), bmesh.new(), bmesh.new())
    z = HUB[2]
    for side in SIDES:
        def p(x, y, dz=0.0):
            return (side * x, y, z + dz)
        # The arms meet in ball joints on the carrier's face, on the hub's line.
        lower_y, upper_y = HUB[1] - LINK_SPREAD, HUB[1] + LINK_SPREAD
        for dz in (-0.2, 0.2):
            link(arms, p(0.27, 0.38, dz), side, lower_y, z, 0.02, 0.028 if dz < 0 else None)
            link(arms, p(0.29, 0.70, dz * 0.8), side, upper_y, z, 0.018, 0.026 if dz < 0 else None)
            box(brackets, p(0.23, 0.34, dz - 0.035), p(0.29, 0.42, dz + 0.035))
            box(brackets, p(0.27, 0.66, dz * 0.8 - 0.03), p(0.31, 0.74, dz * 0.8 + 0.03))
        # The coil-over stands on a cross bar of the lower arm, on the hub's
        # line, and passes between the upper arm's tubes to the tower: there it
        # stays out of the carrier's sweep at full lock.
        t = (0.36 - 0.27) / (LINK_END - 0.025 - 0.27)
        bar_y = 0.38 + (lower_y - 0.38) * t
        bm_tube(arms, p(0.36, bar_y, -0.2 * (1 - t)), p(0.36, bar_y, 0.2 * (1 - t)), 0.016)
        coil_over(damper_parts, p(0.36, bar_y + 0.016, 0.0), p(0.33, 1.1, 0.0), spring_radius=0.04)
        box(brackets, p(0.22, 0.86, -0.06), p(0.36, 1.13, 0.06))
        link(rods, p(0.27, HUB[1], -0.2), side, HUB[1], z + TIE_ROD_DZ, 0.014, 0.02)
        bm_cylinder(p(0.29, HUB[1], -0.2), "x", 0.03, 0.05, segments=10, bm=rods)
    s.part(CHASSIS, "front_arms", arms, "steel", solid=False)
    s.part(CHASSIS, "front_suspension_brackets", brackets, "steel")
    s.part(CHASSIS, "tie_rods", rods, "steel", solid=False)
    s.part(CHASSIS, "front_dampers", damper_parts[0], "track", solid=False)
    s.part(CHASSIS, "front_damper_shafts", damper_parts[1], "steel", solid=False)
    s.part(CHASSIS, "front_springs", damper_parts[2], "accent", solid=False)


def fender_stations(side, z_values, top, x_in=0.56, x_out=1.12, thickness=0.022):
    return [[(side * x_in, top(z) - thickness, z), (side * x_out, top(z) - thickness, z), (side * x_out, top(z), z),
             (side * x_in, top(z), z)] for z in z_values]


def lip_stations(side, z_values, top, x_in=1.12, x_out=1.14, height=0.08):
    return [[(side * x_in, top(z) - height, z), (side * x_out, top(z) - height, z), (side * x_out, top(z), z),
             (side * x_in, top(z), z)] for z in z_values]


ARCH_CENTRE_Y = WHEEL_RADIUS + TRAVEL
ARCH_RADIUS = 0.65


def wheel_arch(dz):
    """The top of a wheel arch at dz from its hub: a circle 0.15 m above the
    tyre at full bump over the hub, still 0.08 m above it at the arch's ends
    when the front tyre is at full lock."""
    return ARCH_CENTRE_Y + math.sqrt(ARCH_RADIUS * ARCH_RADIUS - dz * dz)


def front_fender_top(z):
    """The front fenders' arched top."""
    return wheel_arch(z - HUB[2])


def front_fender_out(z):
    """The front fenders' outer edge, drawn in towards the arch's ends."""
    return 1.12 - 0.07 * ((z - HUB[2]) / 0.48) ** 2


def build_front_fenders(s):
    """Arched fenders over the front wheels, high enough for the tyre at full
    bump and full lock, each one bent plate with its valance, which falls from
    the arch's inner edge to the hood's edge, clear of the steered tyre; a lip
    along the outer edge carries the skirts' hanger."""
    zs = [HUB[2] - 0.48 + 0.08 * k for k in range(13)]
    plates, lips, heads = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        stations, lip = [], []
        for z in zs:
            top, edge, out = front_fender_top(z), hood_y(z) - 0.04, front_fender_out(z)
            # The arch starts at x = 0.5, where the wheel's cubes start, so the
            # valance stays in the nose's cubes.
            stations.append([(side * x, y, z) for x, y in ((0.23, edge), (0.5, top), (out, top), (out, top - 0.022),
                                                           (0.512, top - 0.022), (0.25, edge - 0.02))])
            lip.append([(side * x, y, z) for x, y in ((out, top - 0.08), (out + 0.02, top - 0.08), (out + 0.02, top),
                                                      (out, top))])
        bm_sweep(plates, stations)
        bm_sweep(lips, lip)
        bolt_heads(heads, [(side * (front_fender_out(z) - 0.05), front_fender_top(z) + 0.004, z)
                           for z in (HUB[2] - 0.2, HUB[2], HUB[2] + 0.2)], "y")
    s.part(CHASSIS, "front_fenders", plates, "paint", bevel=0.006)
    s.part(CHASSIS, "front_fender_lips", lips, "panel")
    s.part(CHASSIS, "front_fender_bolts", heads, "steel")


def build_pods(s):
    """The side pods along the cockpit, between the wheels: sills the cage
    stands on, each with an armour plate (the side port's seat), an orange
    stripe, the racing number and a nerf bar. Their fronts stay clear of the
    front tyre at full lock."""
    pods, plates, stripes, numbers, heads, treads, bars = (bmesh.new() for _ in range(7))
    for side in SIDES:
        profile = [(side * x, y) for x, y in ((0.505, 0.42), (0.86, 0.42), (0.985, 0.52), (0.985, 0.93),
                                               (0.94, POD_TOP), (0.505, POD_TOP))]
        bm_prism(profile, "z", POD_FRONT, POD_BACK, bm=pods)
        box(plates, (side * 0.985, 0.53, -0.76), (side * 0.997, 0.925, 0.38))
        box(stripes, (side * 0.997, 0.895, -0.76), (side * 1.002, 0.915, 0.38))
        # Read from outside, the left side runs to +z and the right to -z.
        if side < 0:
            number(numbers, "03", (-0.997, 0.6, 0.05), (0, 0, 1), (0, 1, 0), (-1, 0, 0), 0.13, 0.24)
        else:
            number(numbers, "03", (0.997, 0.6, 0.36), (0, 0, -1), (0, 1, 0), (1, 0, 0), 0.13, 0.24)
        bolt_heads(heads, [(side * 1.0, y, z) for y in (0.56, 0.875) for z in (-0.73, -0.42, 0.02, 0.35)], "x")
        box(treads, (side * 0.55, POD_TOP - 0.004, -0.74), (side * 0.92, POD_TOP + 0.005, 0.34))
        bm_pipe(bars, [(side * 0.95, 0.48, -0.7), (side * 1.04, 0.48, -0.6), (side * 1.04, 0.48, 0.18),
                       (side * 0.95, 0.48, 0.28)], 0.022, bend=0.07)
    s.part(CHASSIS, "side_pods", pods, "paint", bevel=0.02)
    s.part(CHASSIS, "pod_armour", plates, "panel", bevel=0.004)
    s.part(CHASSIS, "pod_stripes", stripes, "accent")
    s.part(CHASSIS, "pod_numbers", numbers, "marking")
    s.part(CHASSIS, "pod_bolts", heads, "steel")
    s.part(CHASSIS, "pod_treads", treads, "track")
    s.part(CHASSIS, "nerf_bars", bars, "steel", solid=False)


def build_cockpit(s):
    """The cowl in front of the core, the floor under it with a skid plate."""
    cowl = [(COWL_Z, 0.42), (-0.55, 0.42), (-0.55, 0.88), (-0.63, 0.985), (COWL_Z, 0.985)]
    s.part(CHASSIS, "cowl", bm_prism(cowl, "x", -0.5, 0.5), "paint", bevel=0.015)
    s.part(CHASSIS, "cowl_pad", box(bmesh.new(), (-0.44, 0.975, -0.84), (0.44, 0.993, -0.64)), "track", bevel=0.005)
    s.part(CHASSIS, "floor", box(bmesh.new(), (-0.5, 0.33, COWL_Z), (0.5, 0.495, 0.49)), "track", bevel=0.01)
    s.part(CHASSIS, "belly_skid", box(bmesh.new(), (-0.42, 0.31, -0.95), (0.42, 0.33, 0.42)), "steel")


def proxy_chassis(s):
    """Boxes over the nose, the cowl, the floor, the pods and the front fenders,
    each a cell or more of the chassis."""
    s.proxy(CHASSIS, bm_box((-0.5, 0.25, -2.3), (0.5, 1.0, COWL_Z)))
    s.proxy(CHASSIS, bm_box((-0.5, 0.5, COWL_Z), (0.5, 1.0, -0.5)))
    s.proxy(CHASSIS, bm_box((-0.5, 0.2, COWL_Z), (0.5, 0.5, 0.5)))
    for side in SIDES:
        x = sorted((side * 0.5, side * 1.0))
        s.proxy(CHASSIS, bm_box((x[0], 0.5, COWL_Z), (x[1], 1.0, 0.5)))
        s.proxy(CHASSIS, bm_box((x[0], 1.0, -2.0), (x[1], 1.5, COWL_Z)))


# --- The cage --------------------------------------------------------------------

def build_cage(s):
    """The roll cage over the cockpit: a front hoop raked back from the pods, a
    main hoop behind the core, roof rails, a dash bar, door bars and a harness
    bar, all tubes that skin never rests on. On top, a roof plate on the three
    cross bars carries the raised mount box of the top port, and a light bar
    is held ahead of the front hoop. Tabs on the main hoop meet the rack deck's
    brackets."""
    tubes, braces = bmesh.new(), bmesh.new()
    front_foot, front_top = (0.86, 1.04, -0.775), (0.68, ROOF_Y, -0.38)
    main_foot, main_top = (0.88, 1.04, 0.4), (0.8, ROOF_Y, 0.42)

    def on(foot, top, y):
        """The point of a hoop's straight leg at a height."""
        t = (y - foot[1]) / (top[1] - foot[1])
        return tuple(foot[i] + (top[i] - foot[i]) * t for i in range(3))

    mid_z = -0.02
    mid_x = front_top[0] + (main_top[0] - front_top[0]) * (mid_z - front_top[2]) / (main_top[2] - front_top[2])
    bm_pipe(tubes, [mirror(-1, front_foot), mirror(-1, front_top), front_top, front_foot], TUBE, bend=0.2)
    bm_pipe(tubes, [mirror(-1, main_foot), mirror(-1, main_top), main_top, main_foot], TUBE, bend=0.2)
    for side in SIDES:
        bm_pipe(tubes, [mirror(side, front_top), mirror(side, main_top)], TUBE)
    bm_pipe(tubes, [(-mid_x, ROOF_Y, mid_z), (mid_x, ROOF_Y, mid_z)], 0.03)
    # The dash bar, the harness bar, and on each side a door bar and a diagonal.
    door_bars = [(on(front_foot, front_top, 1.24), on(main_foot, main_top, 1.24)),
                 (on(front_foot, front_top, 1.1), on(main_foot, main_top, 1.52))]
    dash = on(front_foot, front_top, 1.09)
    harness = on(main_foot, main_top, 1.55)
    bm_pipe(braces, [mirror(-1, dash), dash], 0.028)
    bm_pipe(braces, [mirror(-1, harness), harness], 0.028)
    for side in SIDES:
        bm_pipe(braces, [mirror(side, door_bars[0][0]), mirror(side, door_bars[0][1])], 0.026)
        bm_pipe(braces, [mirror(side, door_bars[1][0]), mirror(side, door_bars[1][1])], 0.024)
    s.part(CAGE, "hoops_and_rails", tubes, "panel", solid=False)
    s.part(CAGE, "braces", braces, "panel", solid=False)
    # Collars where tubes meet, and the feet the hoops stand on.
    collars, feet = bmesh.new(), bmesh.new()
    for side in SIDES:
        for point in (front_top, main_top):
            bm_ball(collars, mirror(side, point), 0.046)
        for start, end in door_bars:
            for a, c in ((start, end), (end, start)):
                d = (Vector(c) - Vector(a)).normalized() * 0.035
                bm_tube(collars, mirror(side, a), mirror(side, tuple(Vector(a) + d)), 0.038, segments=10)
        for foot in (front_foot, main_foot):
            x, _y, z = mirror(side, foot)
            box(feet, (x - 0.065, 1.0005, z - 0.065), (x + 0.065, 1.035, z + 0.065))
            bolt_heads(feet, [(x + dx, 1.042, z + dz) for dx in (-0.045, 0.045) for dz in (-0.045, 0.045)], "y",
                       radius=0.011, length=0.012)
    s.part(CAGE, "collars", collars, "steel", solid=False)
    s.part(CAGE, "feet", feet, "steel")
    # The roof plate, with stiffening ribs and bolts round its edge.
    roof = bmesh.new()
    octagon = [(-0.56, -0.38), (0.56, -0.38), (0.62, -0.32), (0.7, 0.36), (0.64, 0.42), (-0.64, 0.42), (-0.7, 0.36),
               (-0.62, -0.32)]
    bm_prism(octagon, "y", ROOF_TOP - 0.024, ROOF_TOP, bm=roof)
    s.part(CAGE, "roof_plate", roof, "panel", bevel=0.005)
    ribs, heads = bmesh.new(), bmesh.new()
    for z, half in ((-0.33, 0.56), (0.34, 0.62)):
        box(ribs, (-half, ROOF_TOP, z - 0.02), (half, ROOF_TOP + 0.014, z + 0.02))
    for x in (-0.45, 0.45):
        box(ribs, (x - 0.02, ROOF_TOP, -0.31), (x + 0.02, ROOF_TOP + 0.014, 0.32))
    bolt_heads(heads, [(x, ROOF_TOP + 0.006, -0.355) for x in (-0.52, -0.25, 0.25, 0.52)]
               + [(x, ROOF_TOP + 0.006, 0.385) for x in (-0.6, -0.25, 0.25, 0.6)], "y")
    s.part(CAGE, "roof_ribs", ribs, "track")
    s.part(CAGE, "roof_bolts", heads, "steel")
    # The mount box of the top port: an octagonal riser, a top plate, gussets.
    px, py, pz = TOP_PORT
    riser = [(px + x, pz + z) for x, z in ((-0.16, -0.21), (0.16, -0.21), (0.21, -0.16), (0.21, 0.16), (0.16, 0.21),
                                         (-0.16, 0.21), (-0.21, 0.16), (-0.21, -0.16))]
    s.part(CAGE, "mount_riser", bm_prism(riser, "y", ROOF_TOP, py - 0.02), "track", bevel=0.008)
    s.part(CAGE, "mount_plate", box(bmesh.new(), (px - 0.24, py - 0.02, pz - 0.24), (px + 0.24, py, pz + 0.24)),
           "panel", bevel=0.005)
    gussets = bmesh.new()
    for sx in (-1, 1):
        bm_prism([(px + sx * 0.205, ROOF_TOP), (px + sx * 0.33, ROOF_TOP), (px + sx * 0.205, py - 0.1)], "z",
                 pz - 0.015, pz + 0.015, bm=gussets)
        bm_prism([(pz + sx * 0.205, ROOF_TOP), (pz + sx * 0.33, ROOF_TOP), (pz + sx * 0.205, py - 0.1)], "x",
                 px - 0.015, px + 0.015, bm=gussets)
    s.part(CAGE, "mount_gussets", gussets, "steel")
    heads = bmesh.new()
    bolt_heads(heads, [(px + dx, py + 0.006, pz + dz) for dx in (-0.21, 0.21) for dz in (-0.21, 0.21)], "y")
    s.part(CAGE, "mount_bolts", heads, "steel")
    # A light bar held ahead of the front hoop's top bar on two brackets, like a
    # visor over the windscreen opening.
    bar, lamps = bmesh.new(), bmesh.new()
    front_z = front_top[2]
    box(bar, (-0.44, ROOF_Y - 0.02, -0.6), (0.44, ROOF_Y + 0.07, -0.53))
    for x in (-0.38, 0.38):
        bm_box_between(bar, (x, ROOF_Y + 0.01, front_z), (x, ROOF_Y + 0.025, -0.545), 0.04, 0.03)
    for x in (-0.315, -0.105, 0.105, 0.315):
        bm_cylinder((x, ROOF_Y + 0.025, -0.606), "z", 0.034, 0.014, segments=14, bm=lamps)
    s.part(CAGE, "light_bar", bar, "track", solid=False, bevel=0.006)
    s.part(CAGE, "light_bar_lamps", lamps, "lamp", solid=False)
    # Tabs on the main hoop's top bar that the rack deck's brackets bolt to.
    tabs = bmesh.new()
    for x in (-0.3, 0.3):
        box(tabs, (x - 0.04, ROOF_Y - 0.01, 0.44), (x + 0.04, ROOF_Y + 0.02, 0.497))
    s.part(CAGE, "deck_tabs", tabs, "steel")
    # The cage's cubes: the cockpit's sides and everything over the core.
    s.proxy(CAGE, bm_box((-1.0, 1.0, COWL_Z), (1.0, 2.0, 0.5)))


# --- The engine ------------------------------------------------------------------

def rear_fender_top(z):
    """The rear fenders' top: arched over the hub, then falling behind the tyre."""
    hub = HUB[2] + WHEELBASE
    if z <= 1.4:
        return wheel_arch(z - hub)
    top = wheel_arch(1.4 - hub)
    return top - (top - 0.85) * ((z - 1.4) / 0.38) ** 1.6


def build_engine(s):
    build_rear_frame(s)
    build_drivetrain(s)
    build_motor(s)
    build_exhaust(s)
    build_rear_suspension(s)
    build_rear_fenders(s)
    build_deck(s)
    build_rear_end(s)
    proxy_engine(s)


def build_rear_frame(s):
    """The firewall behind the core, the lower rails and cross members, and the
    tube frame that carries the rack deck: front posts, rear stays raked back to
    the rails, the deck's side rails and diagonals."""
    # A bulkhead with chamfered top corners and a cross of stiffeners on the
    # face the core looks away from; the stiffeners stay behind z = 0.5, the
    # core's cells.
    outline = [(-0.48, 0.4), (0.48, 0.4), (0.48, 1.3), (0.34, 1.47), (-0.34, 1.47), (-0.48, 1.3)]
    s.part(ENGINE, "firewall", bm_prism(outline, "z", 0.515, 0.53), "panel", bevel=0.006)
    stiffeners = bmesh.new()
    for x in (-1, 1):
        bm_box_between(stiffeners, (x * 0.42, 0.46, 0.5085), (-x * 0.42, 1.36, 0.5085), 0.05, 0.013, up=(0, 0, 1))
    box(stiffeners, (-0.46, 0.86, 0.502), (0.46, 0.92, 0.515))
    s.part(ENGINE, "firewall_stiffeners", stiffeners, "steel", bevel=0.003)
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, 0.534) for x in (-0.44, 0.44) for y in (0.46, 0.95, 1.3)], "z")
    s.part(ENGINE, "firewall_bolts", heads, "steel")
    rails = bmesh.new()
    for side in SIDES:
        box(rails, (side * 0.36, 0.34, 0.53), (side * 0.44, 0.41, 1.94))
    box(rails, (-0.44, 0.34, 0.53), (0.44, 0.41, 0.6))
    box(rails, (-0.44, 0.34, 1.88), (0.44, 0.41, 1.94))
    s.part(ENGINE, "lower_rails", rails, "track", bevel=0.006)
    frame = bmesh.new()
    for side in SIDES:
        bm_pipe(frame, [(side * 0.42, 0.41, 0.58), (side * 0.44, DECK_RAIL_Y, 0.58)], 0.03)
        bm_pipe(frame, [(side * 0.4, 0.41, 1.9), (side * 0.44, DECK_RAIL_Y, 1.44)], 0.03)
        bm_pipe(frame, [(side * 0.44, DECK_RAIL_Y, 0.56), (side * 0.44, DECK_RAIL_Y, 1.46)], 0.026)
        bm_pipe(frame, [(side * 0.44, 1.12, 0.6), (side * 0.44, DECK_RAIL_Y - 0.06, 1.36)], 0.022)
    bm_pipe(frame, [(-0.44, DECK_RAIL_Y, 1.44), (0.44, DECK_RAIL_Y, 1.44)], 0.026)
    s.part(ENGINE, "rear_frame", frame, "panel", solid=False)


def build_drivetrain(s):
    """The transaxle on the rear axle's line, its bell housing, and drive
    shafts with rubber boots out to the wheels' carriers."""
    housing = bmesh.new()
    bm_cylinder((0.0, 0.55, 1.0), "x", 0.13, 0.4, segments=16, bm=housing)
    bm_cylinder((0.0, 0.55, 0.72), "z", 0.07, 0.3, segments=14, bm=housing, radius_end=0.11)
    bm_cylinder((0.0, 0.6, 1.17), "z", 0.17, 0.14, segments=18, bm=housing, radius_end=0.2)
    s.part(ENGINE, "transaxle", housing, "steel", bevel=0.006)
    mounts = bmesh.new()
    for side in SIDES:
        box(mounts, (side * 0.12, 0.41, 0.9), (side * 0.37, 0.47, 0.98))
    s.part(ENGINE, "transaxle_mounts", mounts, "track")
    shafts, boots = bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_tube(shafts, (side * 0.2, 0.55, 1.0), (side * LINK_END, HUB[1], 1.0), 0.022)
        inner = sorted((side * 0.2, side * 0.27))
        outer = sorted((side * 0.43, side * LINK_END))
        bm_cylinder(((inner[0] + inner[1]) / 2, 0.548, 1.0), "x", 0.045 if side > 0 else 0.03, 0.07, segments=12,
                    bm=boots, radius_end=0.03 if side > 0 else 0.045)
        # The outer boot fits between the rear links' ball joints.
        bm_cylinder(((outer[0] + outer[1]) / 2, 0.503, 1.0), "x", 0.028 if side > 0 else 0.035, 0.065, segments=12,
                    bm=boots, radius_end=0.035 if side > 0 else 0.028)
    s.part(ENGINE, "drive_shafts", shafts, "steel", solid=False)
    s.part(ENGINE, "shaft_boots", boots, "rubber", solid=False)


def build_motor(s):
    """An air-cooled flat four behind the axle: the crankcase, two finned
    cylinders a side with their heads and orange valve covers, the fan shroud
    with the alternator and its belt, and twin carburettors with air filters."""
    s.part(ENGINE, "crankcase", box(bmesh.new(), (-0.15, 0.42, 1.22), (0.15, 0.82, 1.78)), "steel", bevel=0.015)
    barrels, fins, heads, covers, clips, rods = (bmesh.new() for _ in range(6))
    for side in SIDES:
        for zc in (1.36, 1.64):
            bm_cylinder((side * 0.27, 0.68, zc), "x", 0.08, 0.22, segments=14, bm=barrels)
            for k in range(5):
                bm_cylinder((side * (0.19 + 0.04 * k), 0.68, zc), "x", 0.105, 0.012, segments=14, bm=fins)
            bm_tube(rods, (side * 0.15, 0.58, zc + 0.1), (side * 0.38, 0.58, zc + 0.1), 0.012, segments=6)
        box(heads, (side * 0.38, 0.56, 1.24), (side * 0.46, 0.82, 1.76))
        box(covers, (side * 0.46, 0.58, 1.27), (side * 0.49, 0.8, 1.73))
        box(clips, (side * 0.488, 0.62, 1.49), (side * 0.497, 0.78, 1.51))
    s.part(ENGINE, "cylinders", barrels, "track")
    s.part(ENGINE, "cylinder_fins", fins, "track")
    s.part(ENGINE, "pushrod_tubes", rods, "steel", solid=False)
    s.part(ENGINE, "cylinder_heads", heads, "steel", bevel=0.01)
    s.part(ENGINE, "valve_covers", covers, "accent", bevel=0.008)
    s.part(ENGINE, "valve_cover_clips", clips, "steel")
    tins = bmesh.new()
    for side in SIDES:
        box(tins, (side * 0.15, 0.79, 1.24), (side * 0.4, 0.83, 1.76))
    s.part(ENGINE, "cylinder_tins", tins, "paint", bevel=0.006)
    shroud = [(1.2, 0.82), (1.79, 0.82), (1.8, 0.98), (1.72, 1.12), (1.3, 1.12), (1.2, 1.0)]
    s.part(ENGINE, "fan_shroud", bm_prism(shroud, "x", -0.32, 0.32), "paint", bevel=0.02)
    s.part(ENGINE, "alternator_stand", box(bmesh.new(), (-0.07, 1.1, 1.6), (0.07, 1.15, 1.76)), "paint", bevel=0.01)
    pulleys = bmesh.new()
    bm_cylinder((0.0, 1.22, 1.71), "z", 0.075, 0.18, segments=14, bm=pulleys)
    bm_cylinder((0.0, 1.22, 1.815), "z", 0.05, 0.025, segments=14, bm=pulleys)
    bm_cylinder((0.0, 0.62, 1.79), "z", 0.085, 0.03, segments=16, bm=pulleys)
    s.part(ENGINE, "alternator_and_pulleys", pulleys, "steel")
    belt = bmesh.new()
    for side in SIDES:
        bm_box_between(belt, (side * 0.085, 0.62, 1.8), (side * 0.05, 1.22, 1.815), 0.02, 0.012, up=(0, 0, 1))
    s.part(ENGINE, "fan_belt", belt, "rubber", solid=False)
    intakes, carbs, filters, lids = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_pipe(intakes, [(side * 0.43, 0.82, 1.5), (side * 0.43, 0.96, 1.5), (side * 0.27, 1.06, 1.5)], 0.026,
                segments=8, bend=0.06)
        box(carbs, (side * 0.21, 1.05, 1.44), (side * 0.33, 1.17, 1.56))
        bm_cylinder((side * 0.27, 1.23, 1.5), "y", 0.11, 0.12, segments=18, bm=filters)
        bm_cylinder((side * 0.27, 1.3, 1.5), "y", 0.115, 0.02, segments=18, bm=lids)
    s.part(ENGINE, "intake_pipes", intakes, "steel", solid=False)
    s.part(ENGINE, "carburettors", carbs, "steel", bevel=0.008)
    s.part(ENGINE, "air_filters", filters, "steel")
    s.part(ENGINE, "air_filter_lids", lids, "accent")


def build_exhaust(s):
    """Headers from each cylinder down to a muffler across the back, and two
    stinger tailpipes rising out of its ends."""
    headers, muffler, tips = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_pipe(headers, [(side * 0.43, 0.57, 1.36), (side * 0.455, 0.47, 1.38), (side * 0.44, 0.46, 1.8),
                          (side * 0.3, 0.6, 1.88)], 0.021, segments=8, bend=0.05)
        bm_pipe(headers, [(side * 0.43, 0.57, 1.64), (side * 0.4, 0.5, 1.66), (side * 0.36, 0.52, 1.82),
                          (side * 0.3, 0.6, 1.88)], 0.021, segments=8, bend=0.05)
        bm_pipe(headers, [(side * 0.3, 0.6, 1.9), (side * 0.37, 0.63, 1.925), (side * 0.4, 0.76, 1.935)], 0.028,
                segments=10, bend=0.04)
        bm_tube(tips, (side * 0.4, 0.74, 1.935), (side * 0.402, 0.81, 1.937), 0.034, segments=12)
    bm_cylinder((0.0, 0.6, 1.9), "x", 0.07, 0.62, segments=16, bm=muffler)
    s.part(ENGINE, "exhaust_pipes", headers, "steel", solid=False)
    s.part(ENGINE, "muffler", muffler, "track", solid=False)
    s.part(ENGINE, "tailpipe_tips", tips, "track", solid=False)


def build_rear_suspension(s):
    """A lower and an upper link for each rear wheel from the frame to the
    wheel's carrier, and a coil-over from the lower link to a tab on the front
    post."""
    links, tabs = bmesh.new(), bmesh.new()
    damper_parts = (bmesh.new(), bmesh.new(), bmesh.new())
    z = HUB[2] + WHEELBASE
    for side in SIDES:
        link(links, (side * 0.4, 0.42, 0.62), side, HUB[1] - REAR_LINK_SPREAD, z, 0.024, 0.028)
        link(links, (side * 0.42, 0.75, 0.62), side, HUB[1] + REAR_LINK_SPREAD, z, 0.02, 0.026)
        coil_over(damper_parts, (side * 0.445, 0.44, 0.88), (side * 0.37, 1.36, 0.7), spring_radius=0.042)
        box(tabs, (side * 0.35, 1.33, 0.6), (side * 0.43, 1.4, 0.72))
        box(tabs, (side * 0.37, 0.39, 0.58), (side * 0.43, 0.47, 0.66))
        box(tabs, (side * 0.39, 0.71, 0.58), (side * 0.45, 0.79, 0.66))
    s.part(ENGINE, "rear_links", links, "steel", solid=False)
    s.part(ENGINE, "rear_suspension_tabs", tabs, "steel")
    s.part(ENGINE, "rear_dampers", damper_parts[0], "track", solid=False)
    s.part(ENGINE, "rear_damper_shafts", damper_parts[1], "steel", solid=False)
    s.part(ENGINE, "rear_springs", damper_parts[2], "accent", solid=False)


def build_rear_fenders(s):
    """Fenders over the rear wheels, crowned over the hub and falling behind the
    tyre, each with an inner wall down to a flange on the frame's posts and a
    stay to the rear stay, and a lip that carries the skirts' hanger. The wall
    and the flange stay above y = 1, the top of the wheel's cubes."""
    zs = [0.52 + 0.12 * k for k in range(8)] + [1.48, 1.56, 1.64, 1.71, 1.78]
    walled = [z for z in zs if z <= 1.48]
    plates, lips, walls, stays, heads = (bmesh.new() for _ in range(5))
    for side in SIDES:
        bm_sweep(plates, fender_stations(side, zs, rear_fender_top, x_in=0.57))
        bm_sweep(lips, lip_stations(side, zs, rear_fender_top))
        bm_sweep(walls, [[(side * 0.57, 1.003, z), (side * 0.592, 1.003, z),
                          (side * 0.592, rear_fender_top(z) - 0.01, z), (side * 0.57, rear_fender_top(z) - 0.01, z)]
                         for z in walled])
        box(walls, (side * 0.42, 1.003, 0.52), (side * 0.592, 1.025, 1.7))
        bm_pipe(stays, [(side * 0.42, 1.15, 1.655), (side * 0.62, rear_fender_top(1.5) - 0.02, 1.5)], 0.018,
                segments=8)
        bolt_heads(heads, [(side * 1.07, rear_fender_top(z) + 0.004, z) for z in (0.8, 1.0, 1.2)], "y")
        bolt_heads(heads, [(side * 0.48, 1.029, z) for z in (0.62, 1.0, 1.4)], "y")
    s.part(ENGINE, "rear_fenders", plates, "paint", bevel=0.006)
    s.part(ENGINE, "rear_fender_lips", lips, "panel")
    s.part(ENGINE, "rear_fender_walls", walls, "panel", bevel=0.004)
    s.part(ENGINE, "rear_fender_stays", stays, "steel", solid=False)
    s.part(ENGINE, "rear_fender_bolts", heads, "steel")


def build_deck(s):
    """The rack deck at the cage's top behind the main hoop: a solid plate on the
    frame's deck rails, its front edge bracketed to the main hoop's tabs, a low
    tube rail round its sides and back kept off the plate's anchor rays."""
    s.part(ENGINE, "deck", box(bmesh.new(), (-0.48, DECK_TOP - 0.03, 0.52), (0.48, DECK_TOP, 1.48)), "panel",
           bevel=0.005)
    under = bmesh.new()
    for z in (0.8, 1.2):
        box(under, (-0.42, DECK_TOP - 0.05, z - 0.025), (0.42, DECK_TOP - 0.03, z + 0.025))
    s.part(ENGINE, "deck_ribs", under, "track")
    brackets = bmesh.new()
    for x in (-0.3, 0.3):
        box(brackets, (x - 0.04, DECK_TOP - 0.03, 0.503), (x + 0.04, DECK_TOP + 0.005, 0.57))
    s.part(ENGINE, "deck_brackets", brackets, "steel")
    heads = bmesh.new()
    bolt_heads(heads, [(x, DECK_TOP + 0.006, z) for x in (-0.455, 0.455) for z in (0.62, 0.9, 1.1, 1.38)], "y")
    s.part(ENGINE, "deck_bolts", heads, "steel")
    rail = bmesh.new()
    y = DECK_TOP + 0.045
    bm_pipe(rail, [(-0.465, y, 0.56), (-0.465, y, 1.455), (0.465, y, 1.455), (0.465, y, 0.56)], 0.016, segments=8,
            bend=0.06)
    for x in (-0.465, 0.465):
        for z in (0.56, 1.0, 1.4):
            bm_tube(rail, (x, DECK_TOP, z), (x, y, z), 0.014, segments=8)
    s.part(ENGINE, "deck_rail", rail, "steel", solid=False)


def build_rear_end(s):
    """The rear plate over the muffler, the rear port's seat, on brackets from
    the rear stays, and tail lights on the stays."""
    s.part(ENGINE, "rear_plate", box(bmesh.new(), (-0.2, 0.72, 1.92), (0.2, 1.12, 1.96)), "panel", bevel=0.006)
    brackets = bmesh.new()
    for side in SIDES:
        bm_box_between(brackets, (side * 0.19, 0.91, 1.94), (side * 0.42, 0.91, 1.735), 0.05, 0.06)
    s.part(ENGINE, "rear_plate_brackets", brackets, "track")
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, 1.965) for x in (-0.175, 0.175) for y in (0.745, 1.095)], "z")
    s.part(ENGINE, "rear_plate_bolts", heads, "steel")
    housings, lamps = bmesh.new(), bmesh.new()
    for side in SIDES:
        box(housings, (side * 0.37, 1.02, 1.68), (side * 0.47, 1.12, 1.74))
        bm_cylinder((side * 0.42, 1.07, 1.745), "z", 0.035, 0.012, segments=12, bm=lamps)
    s.part(ENGINE, "tail_light_housings", housings, "accent", solid=False)
    s.part(ENGINE, "tail_lights", lamps, "lamp", solid=False)


def proxy_engine(s):
    """Boxes over the engine bay, the rack deck and the rear fenders."""
    s.proxy(ENGINE, bm_box((-0.5, 0.5, 0.5), (0.5, 1.5, 2.0)))
    s.proxy(ENGINE, bm_box((-0.5, 1.5, 0.5), (0.5, 2.0, 1.5)))
    for side in SIDES:
        x = sorted((side * 0.5, side * 1.0))
        s.proxy(ENGINE, bm_box((x[0], 1.0, 0.5), (x[1], 1.5, 1.5)))


# --- Ports, skin anchors and keep-clear volumes ----------------------------------

def declare_attachments(s):
    """The ports, the hangers over the wheels and the locomotion's keep-clear
    volumes. Each port's and hanger's p lies on its type's solid surface, n
    pointing out of it, in or next to the cube `cell`."""
    s.port(CAGE, "top", (0, 3, 0), TOP_PORT, (0, 1, 0), (0, 0, -1))
    s.port(CHASSIS, "front", (0, 1, -5), (0.0, 0.62, -2.19), (0, 0, -1), (0, 1, 0))
    s.port(CHASSIS, "left", (-2, 1, -1), (-0.997, 0.72, -0.2), (-1, 0, 0), (0, 1, 0))
    s.port(CHASSIS, "right", (1, 1, -1), (0.997, 0.72, -0.2), (1, 0, 0), (0, 1, 0))
    s.port(ENGINE, "rear", (0, 1, 3), (0.0, 0.91, 1.96), (0, 0, 1), (0, 1, 0))
    # A hanger on each fender's lip, over the wheel, facing out.
    front_z, rear_z = HUB[2] + 0.05, HUB[2] + WHEELBASE + 0.05
    for side, name in ((-1, "left"), (1, "right")):
        s.hanger(CHASSIS, f"front_{name}", (1 if side > 0 else -2, 2, -3),
                 (side * (front_fender_out(front_z) + 0.02), front_fender_top(front_z) - 0.04, front_z), (side, 0, 0),
                 (0, 1, 0))
        s.hanger(ENGINE, f"rear_{name}", (1 if side > 0 else -2, 2, 2),
                 (side * 1.14, rear_fender_top(rear_z) - 0.04, rear_z), (side, 0, 0), (0, 1, 0))
    # Each wheel's spin and suspension travel, at every placement, from the
    # tyre's outer face to the carrier's inner face.
    outer, inner = HUB[0] - (TYRE_HALF + 0.03), -(CARRIER_FACE - 0.005)
    s.keep_clear_cylinder(WHEEL, "spin_travel", ((outer + inner) / 2, HUB[1], HUB[2]), (1, 0, 0),
                          WHEEL_RADIUS + TRAVEL + 0.01, (inner - outer) / 2)
    # Each front wheel's steering sweep, about the game's steering axis through
    # the wheel's footprint centre: the farthest corner of the tyre from it,
    # over the tyre's height and travel.
    reach = math.hypot(abs(abs(HUB[0]) - STEER_PIVOT_X) + TYRE_HALF, WHEEL_RADIUS) + 0.015
    for side, name in ((-1, "left"), (1, "right")):
        s.keep_clear_cylinder(CHASSIS, f"steer_front_{name}", (side * STEER_PIVOT_X, HUB[1], HUB[2]), (0, 1, 0),
                              reach, WHEEL_RADIUS + TRAVEL + 0.02)


def turned(cell):
    """The cell of a right wheel, turned around, from the left one's: a wheel's
    cubes span one cell in x and two in z, and the hub lies on the grid line
    between those two, so turning it round its origin cube's centre and moving
    it to x = -x - 1, z + 1 mirrors it across x = 0."""
    return (-cell[0] - 1, cell[1], cell[2] + 1)


def place_modules(s):
    rear_left = (FRONT_LEFT_CELL[0], FRONT_LEFT_CELL[1], FRONT_LEFT_CELL[2] + round(WHEELBASE / 0.5))
    assert rear_left == REAR_LEFT_CELL
    s.place(WHEEL, FRONT_LEFT_CELL, FORWARD)
    s.place(WHEEL, REAR_LEFT_CELL, FORWARD)
    s.place(WHEEL, turned(FRONT_LEFT_CELL), BACKWARD)
    s.place(WHEEL, turned(REAR_LEFT_CELL), BACKWARD)
    for type_id in (CHASSIS, CAGE, ENGINE):
        s.place(type_id, ORIGINS[type_id], FORWARD)


# --- Preview ---------------------------------------------------------------------

def render_previews(s, folder):
    """Renders the uncut model from four sides with Eevee, for review, with the
    other three wheels where the design places them. The folder is made
    absolute first: Blender reads a relative output path its own way."""
    folder = Path(folder).resolve()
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
    for placement in s.design:
        if placement["type"] != WHEEL or (tuple(placement["cell"]) == FRONT_LEFT_CELL
                                          and tuple(placement["facing"]) == FORWARD):
            continue
        matrix = copy_matrix(FRONT_LEFT_CELL, placement)
        for obj in list(bpy.data.collections[WHEEL].objects):
            copy = obj.copy()
            copy.matrix_world = matrix @ obj.matrix_world
            scene.collection.objects.link(copy)
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.lens = 50
    scene.collection.objects.link(camera)
    scene.camera = camera
    target = b(0.0, 0.95, -0.2)
    for name, eye in (("front_left", (-5.6, 3.3, -6.2)), ("rear_right", (5.6, 3.6, 6.0)),
                      ("side", (-8.6, 1.5, -0.2)), ("front", (0.6, 1.8, -8.6))):
        camera.location = b(*eye)
        camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(folder / f"r03-{name}.png")
        bpy.ops.render.render(write_still=True)
        print(f"rendered {scene.render.filepath}")


# --- Main ------------------------------------------------------------------------

def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    preview = next((a.split("=", 1)[1] for a in args if a.startswith("--preview=")), None)
    s = BaseBuild("r03", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_chassis(s)
    build_cage(s)
    build_engine(s)
    declare_attachments(s)
    place_modules(s)
    if preview:
        render_previews(s, preview)
        return
    # The pipeline skips a type with no pieces, so a glb of an earlier run
    # could stay; each run writes them afresh.
    for stale in sorted(MODELS.glob("*.glb")):
        stale.unlink()
        print(f"removed {stale.name} of an earlier run")
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, THRESHOLDS)
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


main()
