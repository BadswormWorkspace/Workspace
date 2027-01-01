"""Build the manta: the space faction's vehicle, a white hull on four splayed
legs, with two blades on the nose, swept wings and a long emitter cannon on the
roof. Modelled from the board the owner chose (#209); only one view of it was
drawn, so the other sides are mirrored or designed here.

  blender -b --factory-startup -P art/manta/build_manta.py
      builds the base through art/shared/base_pipeline.py;
  ... -- --look=<folder>
      renders the uncut model into <folder> in the cel style and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres. Module types:
  - manta_wheel: one wheel, drawn four times, the right ones turned half round;
  - manta_hull: frame, legs, fenders, nose, blades, wings and tail (body);
  - manta_cab: the canopy, whose roof carries the turret (body);
  - manta_turret: the turret's foot, which turns;
  - manta_gun: the emitter's housing and barrel, which elevate.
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
import cel_preview  # noqa: E402
from base_pipeline import (BACKWARD, FORWARD, BaseBuild, bm_points, box_corners, find_cubes,  # noqa: E402
                           part_objects, run_main)
from modelling import (b, godot, bm_box, bm_box_between, bm_cylinder, bm_lathe, bm_oriented_box,  # noqa: E402
                       bm_pipe, bm_prism, bm_sweep, bm_tube, bolt_heads, box)

MODELS = PROJECT / "game" / "data" / "models" / "manta"
MODELS_RES = "res://data/models/manta"
LAYOUT = HERE / "manta_layout.json"
BLEND = HERE / "manta.blend"

WHEEL, HULL, CAB, TURRET, GUN = "manta_wheel", "manta_hull", "manta_cab", "manta_turret", "manta_gun"

RADIUS, HALF_TYRE = 0.74, 0.29
# Each hub stands where cells are symmetric round it along z, so a wheel turned
# half round stands level with its mirror.
HUB_X, FRONT_Z, REAR_Z = 1.45, -1.75, 1.75
HUB = RADIUS
# The body stands this much higher than it is drawn below, so the legs show
# under it. The wheels and the fenders stay.
LIFT = 0.42
# The deck's top before the lift: the face of the cab's cubes once raised.
DECK = 2.5 - LIFT
LEG_PARTS = ("struts", "leg_plates", "damper_rods", "damper_sleeves", "joints", "axles", "fenders", "fender_trims")
# Where a leg's axle stub meets the wheel's spindle: the wheel's cube starts there.
AXLE_END = 1.0
# The roof the turret stands on: just under a cell's face, so the port's marker
# stays in the cab's cube.
ROOF = 2.96
FOOT = (0.0, ROOF, 0.16)
TRUNNION = (0.0, 3.68, 0.16)
ELEVATION = (-8, 40)
CELL = 0.5
# The core stands between the hull's flanks, over the legs' mounts.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (3, 4) for z in (-1, 0)]
ARM_TYPES = (GUN, TURRET)
BUILD_ORDER = [WHEEL, GUN, TURRET, CAB, HULL]
BODY_TYPES = [HULL, CAB]


def both(make):
    bm = bmesh.new()
    for side in (-1, 1):
        make(side, bm)
    return bm


def prism_x(bm, profile, x0, x1):
    """A prism across x from a side profile of (z, y) points."""
    return bm_prism(profile, "x", min(x0, x1), max(x0, x1), bm=bm)


def section(z, half, low, high):
    """An eight-sided cross-section of the hull at z."""
    h = high - low
    return [(-half * 0.66, low, z), (half * 0.66, low, z), (half, low + h * 0.3, z), (half, high - h * 0.34, z),
            (half * 0.56, high, z), (-half * 0.56, high, z), (-half, high - h * 0.34, z), (-half, low + h * 0.3, z)]


def loft(stations, bm=None):
    return bm_sweep(bm or bmesh.new(), [section(*s) for s in stations])


# --- The wheel (the front left one) ---------------------------------------------

def build_wheel(s):
    hub = (-HUB_X, HUB, FRONT_Z)
    r, w = RADIUS, HALF_TYRE
    tyre = [(r * 0.62, -w * 0.86), (r * 0.8, -w), (r * 0.9, -w * 0.94), (r * 0.945, -w * 0.72),
            (r * 0.945, w * 0.72), (r * 0.9, w * 0.94), (r * 0.8, w), (r * 0.62, w * 0.86)]
    s.part(WHEEL, "tyre", bm_lathe(bmesh.new(), hub, tyre, 48), "rubber")
    tread = bmesh.new()
    for k in range(16):
        for side in (-1, 1):
            a = 2 * math.pi * k / 16 + side * math.pi / 40
            radial = Vector((0.0, math.cos(a), math.sin(a)))
            around = Vector((0.0, -math.sin(a), math.cos(a)))
            across = (Vector((1.0, 0.0, 0.0)) + around * side * 0.35).normalized()
            centre = Vector(hub) + radial * (r - 0.034) + Vector((side * w * 0.5, 0.0, 0.0))
            bm_oriented_box(tread, centre, (across * w * 0.52, around * 0.08, radial * 0.032))
    s.part(WHEEL, "tread", tread, "rubber", 0.016)
    rim = [(r * 0.3, -w * 0.5), (r * 0.56, -w * 0.62), (r * 0.66, -w * 0.9), (r * 0.66, -w * 0.3), (r * 0.62, w * 0.8),
           (r * 0.3, w * 0.5)]
    s.part(WHEEL, "rim", bm_lathe(bmesh.new(), hub, rim, 40), "steel", 0.006)
    face = -HUB_X - w * 0.5
    s.part(WHEEL, "spindle", bm_tube(bmesh.new(), (-AXLE_END, HUB, FRONT_Z), (face, HUB, FRONT_Z), 0.1, segments=16),
           "steel", 0.008)
    s.part(WHEEL, "dish", bm_cylinder((face - 0.02, HUB, FRONT_Z), "x", r * 0.36, 0.07, segments=32), "panel", 0.012)
    s.part(WHEEL, "hub", bm_cylinder((face - 0.08, HUB, FRONT_Z), "x", r * 0.22, 0.1, segments=20), "steel", 0.014)
    s.part(WHEEL, "cap", bm_cylinder((face - 0.14, HUB, FRONT_Z), "x", r * 0.11, 0.06, segments=12), "track", 0.01)
    lugs = [(face - 0.075, HUB + r * 0.29 * math.cos(math.pi * k / 3), FRONT_Z + r * 0.29 * math.sin(math.pi * k / 3))
            for k in range(6)]
    s.part(WHEEL, "lugs", bolt_heads(bmesh.new(), lugs, "x", 0.028, 0.03), "track", solid=False)


# --- Legs, fenders and the belly -------------------------------------------------

def build_legs(s):
    struts, plates, rods, sleeves, joints, axles, fenders, trims = (bmesh.new() for _ in range(8))
    for side in (-1, 1):
        for z, mount_z in ((FRONT_Z, -1.0), (REAR_Z, 1.05)):
            inner = side * 0.84
            top = (side * 0.52, 1.45 + LIFT, mount_z)
            foot = (inner, HUB, z)
            # A thick strut, a lighter second link and a damper.
            bm_box_between(struts, top, foot, 0.2, 0.22, up=(1.0, 0.0, 0.0))
            bm_box_between(plates, (side * 0.62, 1.42 + LIFT, mount_z), (inner - side * 0.02, HUB + 0.1, z), 0.06,
                           0.14, up=(1.0, 0.0, 0.0))
            low = (inner - side * 0.04, HUB + 0.16, z + (mount_z - z) * 0.1)
            high = (side * 0.45, 1.62 + LIFT, mount_z + (mount_z - z) * 0.4)
            mid = tuple(Vector(low).lerp(Vector(high), 0.5))
            bm_tube(rods, low, mid, 0.045, segments=12)
            bm_tube(sleeves, mid, high, 0.075, segments=12)
            bm_box_between(struts, (side * 0.45, 1.12 + LIFT, mount_z - (mount_z - z) * 0.2), foot, 0.12, 0.13)
            bm_cylinder(top, "x", 0.17, 0.28, segments=20, bm=joints)
            bm_cylinder(foot, "x", 0.2, 0.2, segments=20, bm=joints)
            bm_tube(axles, foot, (side * AXLE_END, HUB, z), 0.11, segments=16)
            # The fender: a faceted shield over the wheel, carried by a stalk
            # that goes up inside the wheel and out over it.
            if z == FRONT_Z:
                profile = [(z - 0.98, 1.6), (z - 0.6, 1.97), (z + 0.28, 2.01), (z + 0.86, 1.76), (z + 0.76, 1.66),
                           (z + 0.22, 1.86), (z - 0.48, 1.82), (z - 0.88, 1.52)]
            else:
                profile = [(z - 0.84, 1.6), (z - 0.5, 1.92), (z + 0.28, 1.99), (z + 0.82, 1.72), (z + 0.72, 1.63),
                           (z + 0.22, 1.84), (z - 0.4, 1.8), (z - 0.74, 1.52)]
            prism_x(fenders, profile, side * 1.14, side * 1.8)
            prism_x(trims, [(z - 0.4, 1.9), (z + 0.2, 1.93), (z + 0.14, 2.03), (z - 0.34, 2.0)], side * 1.2,
                    side * 1.34)
            bm_pipe(struts, [(inner - side * 0.04, HUB + 0.1, z), (inner - side * 0.04, 1.86, z),
                             (side * 1.3, 1.9, z)], 0.055, segments=8, bend=0.1)
    s.part(HULL, "struts", struts, "track", 0.02)
    s.part(HULL, "leg_plates", plates, "steel", 0.014)
    s.part(HULL, "damper_rods", rods, "steel", solid=False)
    s.part(HULL, "damper_sleeves", sleeves, "track", 0.012)
    s.part(HULL, "joints", joints, "track", 0.03)
    s.part(HULL, "axles", axles, "steel")
    s.part(HULL, "fenders", fenders, "paint", 0.03)
    s.part(HULL, "fender_trims", trims, "panel", 0.012)


def build_belly(s):
    # The keel stops at the core, whose flanks two walls close.
    s.part(HULL, "keel_front", loft([(-1.75, 0.34, 1.2, 1.55), (-0.9, 0.52, 1.02, 1.7), (-0.93 + 0.43, 0.52, 1.02,
                                                                                         1.7)]), "track", 0.035)
    s.part(HULL, "keel_rear", loft([(0.08 + 0.42, 0.52, 1.02, 1.7), (0.9, 0.52, 1.02, 1.7), (1.75, 0.32, 1.22,
                                                                                              1.6)]), "track", 0.035)
    walls = both(lambda side, bm: prism_x(bm, [(-0.62, 1.1), (0.62, 1.1), (0.62, 1.72), (-0.62, 1.72)], side * 0.505,
                                          side * 0.62))
    s.part(HULL, "core_walls", walls, "track", 0.02)
    drums, bands, hoses, vents = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-1, 1):
        bm_cylinder((side * 0.7, 1.42, -0.55), "z", 0.15, 0.62, segments=18, bm=drums)
        for z in (-0.78, -0.55, -0.32):
            bm_cylinder((side * 0.7, 1.42, z), "z", 0.165, 0.055, segments=18, bm=bands)
        bm_pipe(hoses, [(side * 0.68, 1.66, -0.2), (side * 0.72, 1.45, 0.05), (side * 0.68, 1.2, 0.4),
                        (side * 0.5, 1.25, 0.8)], 0.055, segments=10, bend=0.2)
        bm_pipe(hoses, [(side * 0.4, 1.3, -1.45), (side * 0.66, 1.2, -1.1), (side * 0.7, 1.36, -0.7)], 0.045,
                segments=8, bend=0.15)
        bm_cylinder((side * 0.8, 1.83, 0.72), "x", 0.14, 0.16, segments=18, bm=drums)
        bm_cylinder((side * 0.89, 1.83, 0.72), "x", 0.07, 0.05, segments=12, bm=bands)
        for k in range(6):
            z = 1.12 + 0.13 * k
            bm_box_between(vents, (side * 0.56, 1.38 + 0.03 * k, z), (side * 0.56, 1.68 + 0.035 * k, z + 0.22), 0.16,
                           0.055, up=(1.0, 0.0, 0.0))
    s.part(HULL, "drums", drums, "track", 0.02)
    s.part(HULL, "drum_bands", bands, "steel", 0.006)
    s.part(HULL, "hoses", hoses, "rubber")
    s.part(HULL, "vents", vents, "panel", 0.008)


# --- Hull, nose and blades -------------------------------------------------------

def build_shell(s):
    upper = [(-2.66, 0.46, 1.6, 1.92), (-2.3, 0.64, 1.5, 2.1), (-1.6, 0.66, 1.52, 2.14), (-0.95, 0.76, 1.68, DECK),
             (0.2, 0.8, 1.72, DECK), (1.25, 0.68, 1.74, DECK), (2.05, 0.52, 1.6, 2.06), (2.45, 0.36, 1.62, 1.92)]
    s.part(HULL, "shell", loft(upper), "paint", 0.028)
    # The jaw under the open mouth, and the lower side plates.
    jaw = loft([(-2.52, 0.24, 1.34, 1.42), (-2.1, 0.5, 1.14, 1.52), (-1.55, 0.44, 1.18, 1.54)])
    s.part(HULL, "jaw", jaw, "paint", 0.025)
    skirts, cuts, seams, dots = bmesh.new(), bmesh.new(), bmesh.new(), []
    for side in (-1, 1):
        prism_x(skirts, [(-1.55, 1.68), (0.42, 1.72), (0.66, 1.46), (0.2, 1.12), (-0.1, 1.12), (-0.55, 1.36),
                         (-1.5, 1.46)], side * 0.7, side * 0.86)
        prism_x(cuts, [(0.05, 1.54), (0.4, 1.66), (0.55, 1.5), (0.22, 1.24)], side * 0.855, side * 0.875)
        prism_x(skirts, [(0.95, 1.86), (2.4, 1.72), (2.3, 1.5), (1.75, 1.56), (1.2, 1.42)], side * 0.4, side * 0.66)
        prism_x(seams, [(-1.45, 2.0), (-0.1, 2.06), (-0.1, 2.035), (-1.45, 1.975)], side * 0.6,
                side * (0.76 if side > 0 else 0.76))
        dots += [(side * 0.862, y, z) for y, z in ((1.6, -1.35), (1.62, -0.95), (1.62, -0.1), (1.6, 0.3))]
        dots += [(side * 0.66, y, z) for y, z in ((1.74, 1.4), (1.72, 2.1))]
    s.part(HULL, "skirts", skirts, "steel", 0.022)
    s.part(HULL, "skirt_cuts", cuts, "track", 0.004)
    s.part(HULL, "panel_seams", seams, "track", solid=False)
    s.part(HULL, "studs", bolt_heads(bmesh.new(), dots, "x", 0.028, 0.022), "track", solid=False)
    spine = loft([(-2.3, 0.16, 2.06, 2.15), (-1.2, 0.3, 2.12, 2.2)])
    s.part(HULL, "nose_spine", spine, "panel", 0.012)


def build_face(s):
    s.part(HULL, "mouth", bm_prism([(-0.34, 1.5), (0.34, 1.5), (0.44, 1.87), (-0.44, 1.87)], "z", -2.68, -2.6),
           "rubber", 0.01)
    lips = bmesh.new()
    prism_x(lips, [(-2.98, 1.84), (-2.55, 2.06), (-2.5, 1.86), (-2.88, 1.8)], -0.46, 0.46)
    for side in (-1, 1):
        bm_sweep(lips, [[(side * 0.36, 1.46, -2.5), (side * 0.56, 1.46, -2.5), (side * 0.6, 1.92, -2.5),
                         (side * 0.42, 1.92, -2.5)],
                        [(side * 0.33, 1.47, -2.92), (side * 0.43, 1.47, -2.92), (side * 0.49, 1.86, -2.92),
                         (side * 0.39, 1.86, -2.92)]])
    prism_x(lips, [(-2.84, 1.5), (-2.45, 1.48), (-2.45, 1.38), (-2.76, 1.42)], -0.44, 0.44)
    s.part(HULL, "lips", lips, "paint", 0.022)
    teeth = bmesh.new()
    for x in (-0.22, 0.0, 0.22):
        box(teeth, (x - 0.035, 1.52, -2.72), (x + 0.035, 1.83, -2.66))
    s.part(HULL, "mouth_bars", teeth, "track", 0.008)
    s.part(HULL, "mouth_sensor", bm_cylinder((0.14, 1.68, -2.73), "z", 0.05, 0.05, segments=10), "steel", 0.008)
    rings, eyes, pupils, hoods = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-1, 1):
        aim = Vector((side * 0.75, 0.0, -0.66)).normalized()
        centre = Vector((side * 0.62, 1.8, -2.18))
        bm_tube(rings, tuple(centre - aim * 0.08), tuple(centre + aim * 0.07), 0.19, segments=20)
        bm_tube(eyes, tuple(centre + aim * 0.06), tuple(centre + aim * 0.1), 0.125, segments=20)
        bm_tube(pupils, tuple(centre + aim * 0.09), tuple(centre + aim * 0.12), 0.05, segments=14)
        prism_x(hoods, [(-2.46, 2.02), (-1.82, 2.1), (-1.74, 1.98), (-2.34, 1.96)], side * 0.52, side * 0.74)
    s.part(HULL, "eye_rings", rings, "track", 0.02)
    s.part(HULL, "eyes", eyes, "lamp", solid=False)
    s.part(HULL, "pupils", pupils, "marking", solid=False)
    s.part(HULL, "eye_hoods", hoods, "paint", 0.022)


# Each station of a blade: (x, z, lower y, upper y, half thickness).
BLADE = ((0.34, -1.25, 1.98, 2.16, 0.085), (0.36, -1.95, 1.94, 2.26, 0.08), (0.42, -2.55, 2.06, 2.48, 0.066),
         (0.5, -3.05, 2.4, 2.82, 0.048), (0.58, -3.42, 2.74, 2.96, 0.03), (0.64, -3.7, 3.04, 3.07, 0.006))


def build_blades(s):
    blades = bmesh.new()
    for side in (-1, 1):
        bm_sweep(blades, [[(side * x - t, low, z), (side * x + t, low, z), (side * x + t, high, z),
                           (side * x - t, high, z)] for x, z, low, high, t in BLADE])
    s.part(HULL, "blades", blades, "panel", 0.012)
    roots = both(lambda side, bm: prism_x(bm, [(-1.6, 1.98), (-1.02, 2.0), (-1.05, 2.22), (-1.5, 2.22)], side * 0.22,
                                          side * 0.48))
    s.part(HULL, "blade_roots", roots, "track", 0.02)


# --- Wings and tail --------------------------------------------------------------

# A wing's side profile of (z, y); it leans outward as it rises.
WING = ((-0.72, 1.58), (-0.66, 1.84), (-0.42, 2.04), (0.85, 2.62), (2.7, 3.2), (2.88, 3.14), (2.86, 2.96),
        (1.72, 2.16), (0.5, 1.62), (-0.3, 1.46))


def wing_x(side, y):
    return side * (0.9 + (y - 1.5) * 0.3)


def build_wings(s):
    wings, stripes, roots, joints = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-1, 1):
        bm_sweep(wings, [[(wing_x(side, y) + side * t, y, z) for z, y in WING] for t in (-0.075, 0.075)])
        a, c = (wing_x(side, 1.66) + side * 0.085, 1.66, -0.35), (wing_x(side, 2.86) + side * 0.085, 2.86, 2.25)
        bm_box_between(stripes, a, c, 0.012, 0.035, up=(1.0, 0.0, 0.0))
        for z, y in ((-0.15, 1.72), (0.62, 1.96)):
            bm_box_between(roots, (side * 0.66, y - 0.05, z), (wing_x(side, y), y, z), 0.13, 0.16)
            bm_cylinder((wing_x(side, y) - side * 0.05, y, z), "x", 0.085, 0.18, segments=14, bm=joints)
    s.part(HULL, "wings", wings, "panel", 0.035)
    s.part(HULL, "wing_stripes", stripes, "track", solid=False)
    s.part(HULL, "wing_roots", roots, "track", 0.02)
    s.part(HULL, "wing_joints", joints, "steel", 0.012)


def build_tail(s):
    s.part(HULL, "tail_block", loft([(2.25, 0.4, 1.56, 1.98), (2.62, 0.3, 1.64, 1.9)]), "paint", 0.025)
    s.part(HULL, "tail_under", box(bmesh.new(), (-0.34, 1.34, 1.7), (0.34, 1.62, 2.5)), "track", 0.04)
    glow = bmesh.new()
    box(glow, (-0.3, 1.7, 2.62), (0.3, 1.84, 2.68))
    for side in (-1, 1):
        bm_box_between(glow, (side * 0.33, 1.77, 2.64), (side * 0.47, 1.77, 2.36), 0.05, 0.14)
    s.part(HULL, "tail_glow", glow, "lamp", solid=False)
    s.part(CAB, "spine_pod", loft([(0.95, 0.34, 2.14, 2.48), (1.35, 0.32, 2.14, 2.46), (1.75, 0.18, 2.1, 2.26)]),
           "panel", 0.022)
    aerial = bm_tube(bmesh.new(), (0.14, 2.44, 1.25), (0.16, 3.0, 1.36), 0.012, segments=6)
    s.part(CAB, "aerial", aerial, "track", solid=False)


# --- The canopy ------------------------------------------------------------------

def build_cab(s):
    base = loft([(-1.22, 0.42, DECK, 2.24), (-0.6, 0.6, DECK, 2.34), (0.55, 0.6, DECK, 2.36),
                 (0.98, 0.42, DECK, 2.3)])
    s.part(CAB, "collar", base, "paint", 0.02)
    canopy = loft([(-1.16, 0.3, 2.2, 2.27), (-0.56, 0.46, 2.24, 2.5), (0.08, 0.48, 2.24, 2.52),
                   (0.6, 0.44, 2.24, 2.5), (0.94, 0.3, 2.2, 2.34)])
    s.part(CAB, "canopy", canopy, "glass", 0.014)
    frame, shine = bmesh.new(), bmesh.new()
    for side in (-1, 1):
        # The sill, the windscreen's pillar, the door post and the roof rail.
        for a, c in (((0.33, 2.28, -1.12), (0.5, 2.34, -0.56)), ((0.5, 2.34, -0.56), (0.48, 2.36, 0.6)),
                     ((0.27, 2.51, -0.55), (0.33, 2.3, -1.1)), ((0.49, 2.34, -0.5), (0.27, 2.52, -0.34)),
                     ((0.48, 2.34, 0.22), (0.27, 2.53, 0.14)), ((0.27, 2.52, -0.56), (0.26, 2.53, 0.62))):
            bm_tube(frame, (side * a[0], a[1], a[2]), (side * c[0], c[1], c[2]), 0.028, segments=6)
    bm_box_between(shine, (-0.2, 2.31, -1.0), (-0.06, 2.49, -0.62), 0.075, 0.012)
    s.part(CAB, "frame", frame, "paint")
    s.part(CAB, "shine", shine, "marking", solid=False)
    s.part(CAB, "roof", box(bmesh.new(), (-0.32, 2.48, -0.2), (0.32, ROOF - LIFT, 0.5)), "paint", 0.012)
    fins = both(lambda side, bm: prism_x(bm, [(-1.2, 2.14), (-0.76, 2.42), (-0.68, 2.18)], side * 0.56, side * 0.63))
    s.part(CAB, "fins", fins, "panel", 0.01)


# --- The turret and the emitter ---------------------------------------------------

def build_turret(s):
    """In the final place: the turret does not rise with the body."""
    z0 = FOOT[2]
    s.part(TURRET, "ring", bm_cylinder((0.0, 3.05, z0), "y", 0.36, 0.1, segments=28), "track", 0.016)
    s.part(TURRET, "race", bm_cylinder((0.0, 3.13, z0), "y", 0.31, 0.07, segments=28), "steel", 0.008)
    s.part(TURRET, "drum", bm_cylinder((0.0, 3.2, z0), "y", 0.34, 0.09, segments=28), "track", 0.016)
    s.part(TURRET, "neck", bm_cylinder((0.0, 3.34, z0), "y", 0.2, 0.22, segments=18), "steel", 0.014)
    s.part(TURRET, "yoke", box(bmesh.new(), (-0.26, 3.42, z0 - 0.2), (0.26, 3.499, z0 + 0.24)), "track", 0.018)

    y = TRUNNION[1]
    s.part(GUN, "trunnion", bm_cylinder(TRUNNION, "x", 0.07, 0.46, segments=14), "track", 0.01)
    s.part(GUN, "cradle", box(bmesh.new(), (-0.17, 3.505, z0 - 0.18), (0.17, 3.62, z0 + 0.26)), "track", 0.016)
    housing = [(-0.36, y - 0.14), (-0.24, y + 0.15), (0.55, y + 0.17), (0.78, y + 0.07), (0.74, y - 0.11),
               (0.45, y - 0.17)]
    s.part(GUN, "housing", prism_x(bmesh.new(), housing, -0.21, 0.21), "steel", 0.035)
    cheeks = both(lambda side, bm: prism_x(bm, [(-0.18, y - 0.09), (-0.12, y + 0.09), (0.2, y + 0.09),
                                                (0.14, y - 0.09)], side * 0.2, side * 0.235))
    s.part(GUN, "cheeks", cheeks, "paint", 0.008)
    ports = [(side * 0.214, y - 0.01, z) for side in (-1, 1) for z in (0.34, 0.46, 0.58)]
    s.part(GUN, "vent_holes", bolt_heads(bmesh.new(), ports, "x", 0.036, 0.02), "rubber", solid=False)
    sights = bmesh.new()
    for x, z in ((-0.09, 0.3), (0.09, 0.55)):
        bm_box_between(sights, (x, y + 0.14, z), (x, y + 0.42, z + 0.13), 0.07, 0.09, up=(1.0, 0.0, 0.0))
    s.part(GUN, "sights", sights, "track", 0.014)
    s.part(GUN, "collar", bm_cylinder((0.0, y, -0.47), "z", 0.135, 0.24, segments=20), "track", 0.022)
    s.part(GUN, "sleeve", bm_cylinder((0.0, y, -0.95), "z", 0.085, 0.76, segments=16), "track", 0.012)
    bands = bmesh.new()
    for z in (-0.66, -1.3, -2.55):
        bm_cylinder((0.0, y, z), "z", 0.1, 0.07, segments=16, bm=bands)
    s.part(GUN, "bands", bands, "steel", 0.008)
    s.part(GUN, "barrel", bm_cylinder((0.0, y, -1.95), "z", 0.052, 1.3, segments=14), "panel", 0.006)
    s.part(GUN, "emitter", bm_tube(bmesh.new(), (0.0, y, -2.58), (0.0, y, -3.0), 0.075, segments=12,
                                   radius_end=0.06), "lamp", solid=False)
    s.part(GUN, "beam", bm_tube(bmesh.new(), (0.0, y, -3.0), (0.0, y, -3.75), 0.055, segments=10,
                                radius_end=0.006), "lamp", solid=False)


def build(s):
    build_wheel(s)
    build_legs(s)
    build_belly(s)
    build_shell(s)
    build_face(s)
    build_blades(s)
    build_wings(s)
    build_tail(s)
    build_cab(s)
    build_turret(s)
    lift()


def lift():
    """Raises the body over its legs."""
    up = Matrix.Translation(b(0.0, LIFT, 0.0))
    for type_id in (HULL, CAB):
        for obj in bpy.data.collections[type_id].objects:
            if obj.name.split(".")[1] not in LEG_PARTS:
                obj.data.transform(up)


# --- Ports, joints, volumes and placements ----------------------------------------

def declare_ports(s):
    s.port(CAB, "roof", (-1, 5, 0), FOOT, (0, 1, 0), (0, 0, -1))
    s.port(HULL, "rear", (-1, 3, 4), (0.0, 1.86, 2.5), (0, 0, 1), (0, 1, 0))


def declare_joints(s):
    s.pivot(TURRET, FOOT, (0, 1, 0), -180, 180, parent=CAB)
    s.pivot(GUN, TRUNNION, (1, 0, 0), *ELEVATION, parent=TURRET)


def islands(mesh):
    """The vertices of each connected piece of a mesh."""
    parent = list(range(len(mesh.vertices)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for edge in mesh.edges:
        parent[find(edge.vertices[0])] = find(edge.vertices[1])
    groups = {}
    for v in mesh.vertices:
        groups.setdefault(find(v.index), []).append(v.co)
    return list(groups.values())


def region(type_id, name, points):
    """Which occupancy shape a piece of a part belongs to."""
    if type_id != HULL:
        return "all" if type_id != GUN else ("barrel" if max(p.z for p in points) < -0.3 else "mount")
    centre = sum(points, Vector()) / len(points)
    side, end = "r" if centre.x > 0 else "l", "front" if centre.z < 0 else "rear"
    if name in LEG_PARTS:
        return f"{name.split('_')[0]}_{end}_{side}"
    if name.startswith("wing"):
        return f"wing_{side}"
    if name.startswith("blade"):
        return f"blade_{side}"
    return "body_front" if centre.z < -0.9 else "body_rear" if centre.z > 0.9 else "body"


def occupancy_shape(points, limit=60):
    bm = bm_points(points)
    result = bmesh.ops.convex_hull(bm, input=list(bm.verts))
    corners = len({v for f in result["geom"] if isinstance(f, bmesh.types.BMFace) for v in f.verts})
    bm.free()
    low = [min(p[i] for p in points) for i in range(3)]
    high = [max(p[i] for p in points) for i in range(3)]
    if corners > limit or min(high[i] - low[i] for i in range(3)) < 0.01:
        return bm_points(box_corners([low[i] - 0.005 for i in range(3)], [high[i] + 0.005 for i in range(3)]))
    return bm_points(points)


def declare_volumes(s):
    for type_id in BUILD_ORDER:
        groups = {}
        for obj in part_objects(type_id):
            for piece in islands(obj.data):
                points = [godot(obj.matrix_world @ co) for co in piece]
                groups.setdefault(region(type_id, obj.name.split(".")[1], points), []).extend(map(tuple, points))
        for group, points in groups.items():
            s.occupancy(type_id, occupancy_shape(points), group)

    s.keep_clear_cylinder(WHEEL, "spin_travel", (-HUB_X, HUB, FRONT_Z), (1, 0, 0), 1.08, 0.76)
    s.proxy(WHEEL, bm_cylinder((-HUB_X, HUB, FRONT_Z), "x", RADIUS, 2 * HALF_TYRE, segments=32))
    s.proxy(GUN, bm_box((-0.5, 3.5, -0.5), (0.5, 4.0, 1.0)))
    s.proxy(GUN, bm_box((-0.5, 3.5, -4.0), (0.5, 4.0, -0.5)))
    s.proxy(TURRET, bm_box((-0.5, 3.0, -0.5), (0.5, 3.5, 0.5)))
    s.proxy(CAB, bm_box((-0.5, 2.5, -1.0), (0.5, 3.0, 1.5)))
    boxes = [((-1.0, 1.5, -1.0), (1.0, 2.5, 1.0)), ((-0.5, 1.5, -3.0), (0.5, 2.5, -1.0)),
             ((-0.5, 1.5, 1.0), (0.5, 2.5, 2.5)), ((-0.5, 2.5, -3.0), (0.5, 3.0, -1.5))]
    for x0, x1 in ((-1.5, -1.0), (1.0, 1.5)):
        boxes += [((x0, 2.0, -0.5), (x1, 2.5, 0.5)), ((x0, 2.5, 0.5), (x1, 3.0, 1.5)),
                  ((x0, 3.0, 1.5), (x1, 3.5, 3.0))]
    for x0, x1 in ((-1.5, -1.0), (1.0, 1.5)):
        boxes += [((x0, 1.5, -2.5), (x1, 2.0, -1.0)), ((x0, 1.5, 1.0), (x1, 2.0, 2.5))]
    for low, high in boxes:
        s.proxy(HULL, bm_box(low, high))


def place_modules(s):
    """Places each type where the pipeline will find its cubes, and returns the
    front left wheel's cell."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    back = round((REAR_Z - FRONT_Z) / CELL)
    wheel_cell = None
    for type_id in BUILD_ORDER:
        cubes = find_cubes(type_id, claimed, 0.3 if type_id in ARM_TYPES else 0.45)
        origin = tuple(min(c[i] for c in cubes) for i in range(3))
        for cell in cubes:
            claimed[cell] = type_id
        if type_id != WHEEL:
            s.place(type_id, origin, FORWARD)
            continue
        # The front left wheel as modelled, the rear one behind it, and the
        # right ones turned round: mirrored cells, from the far end along z.
        wheel_cell = origin
        deep = max(c[2] for c in cubes) - origin[2]
        for behind in (0, back):
            s.place(WHEEL, (origin[0], origin[1], origin[2] + behind), FORWARD)
            s.place(WHEEL, (-origin[0] - 1, origin[1], origin[2] + behind + deep), BACKWARD)
            for c in cubes:
                claimed[(c[0], c[1], c[2] + behind)] = WHEEL
                claimed[(-c[0] - 1, c[1], c[2] + behind)] = WHEEL
    return wheel_cell


# --- The look ----------------------------------------------------------------------

# The colours of the board: white hull, slate blades and wings, violet light.
PALETTE = {"paint": (0.93, 0.92, 0.95), "panel": (0.24, 0.26, 0.33), "steel": (0.66, 0.62, 0.69),
           "track": (0.16, 0.16, 0.20), "rubber": (0.17, 0.18, 0.22), "accent": (0.55, 0.16, 0.86),
           "marking": (0.66, 0.66, 0.96), "glass": (0.19, 0.22, 0.40), "lamp": (0.66, 0.13, 0.97),
           "ground": (0.90, 0.90, 0.92)}


def place_wheels():
    """Draws the other three wheels, the right ones turned half round."""
    originals = list(bpy.data.collections[WHEEL].objects)
    pivot = b(-HUB_X, HUB, FRONT_Z)
    for side, z in ((-1, REAR_Z), (1, FRONT_Z), (1, REAR_Z)):
        turn = Matrix.Rotation(math.pi, 4, "Z") if side > 0 else Matrix.Identity(4)
        matrix = Matrix.Translation(b(side * HUB_X, HUB, z)) @ turn @ Matrix.Translation(-pivot)
        for obj in originals:
            copy = obj.copy()
            copy.matrix_world = matrix @ obj.matrix_world
            bpy.context.scene.collection.objects.link(copy)


def look(folder):
    folder = Path(folder).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    cel_preview.PALETTE.update(PALETTE)
    cel_preview.WEAR.clear()
    cel_preview.STYLE.update(sky=((0.99, 0.99, 1.0), (0.95, 0.95, 0.97)), sun=(1.0, 0.99, 0.97), ambient=0.3,
                             fog_amount=0.0, dirt=0.0, shadow=(0.60, 0.54, 0.68), ink=(0.05, 0.04, 0.07))
    place_wheels()
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = cel_preview.SAMPLES
    scene.render.resolution_x, scene.render.resolution_y = 1344, 896
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    objects = [o for o in scene.objects if o.type == "MESH" and not o.hide_render]
    lo, hi = cel_preview.bounds(objects)
    cam = cel_preview.camera(scene)
    ground = cel_preview.setting(scene)
    cel_preview.dress(objects, 100.0)
    ground.data.materials.append(cel_preview.toon("ground", 80, 100.0))
    for view in ("front", "side", "top"):
        cel_preview.frame(cam, view, lo, hi)
        cel_preview.render(scene, folder / f"manta-{view}.png")
    cam.data.type = "PERSP"
    cam.data.lens = 70.0
    target = b(0.0, 2.0, -0.4)
    # "board" looks as the chosen picture does; "rear" shows what it does not.
    for name, eye in (("board", (-12.0, 3.9, -9.9)), ("rear", (11.0, 5.6, 11.8))):
        cam.location = b(*eye)
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        cel_preview.render(scene, folder / f"manta-{name}.png")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    s = BaseBuild("manta", MODELS, MODELS_RES, LAYOUT, BLEND)
    build(s)
    if "--look" in options:
        look(options["--look"])
        return
    declare_ports(s)
    declare_joints(s)
    declare_volumes(s)
    place_modules(s)
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {t: 0.3 for t in ARM_TYPES})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
