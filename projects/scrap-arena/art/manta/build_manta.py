"""Build the manta: the space faction's vehicle, a white hull on four splayed
legs, with two blades on the nose, swept wings and a long emitter cannon on the
roof. Modelled from the board the owner chose (#209); only one view of it was
drawn, so the other sides are mirrored or designed here.

  blender -b --factory-startup -P art/manta/build_manta.py -- --look=<folder>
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
from base_pipeline import BaseBuild, run_main  # noqa: E402
from modelling import (b, bm_box, bm_box_between, bm_cylinder, bm_lathe, bm_oriented_box,  # noqa: E402
                       bm_pipe, bm_prism, bm_sweep, bm_tube, bolt_heads, box)

MODELS = PROJECT / "game" / "data" / "models" / "manta"
MODELS_RES = "res://data/models/manta"
LAYOUT = HERE / "manta_layout.json"
BLEND = HERE / "manta.blend"

WHEEL, HULL, CAB, TURRET, GUN = "manta_wheel", "manta_hull", "manta_cab", "manta_turret", "manta_gun"

RADIUS, HALF_TYRE = 0.78, 0.29
HUB_X, FRONT_Z, REAR_Z = 1.45, -1.65, 1.7
HUB = RADIUS
# The body stands this much higher than it is drawn below, so the legs show
# under it. The wheels and the fenders stay.
LIFT = 0.42
LEG_PARTS = ("struts", "leg_plates", "damper_rods", "damper_sleeves", "joints", "fenders", "fender_trims")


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
            centre = Vector(hub) + radial * (r * 0.965) + Vector((side * w * 0.5, 0.0, 0.0))
            bm_oriented_box(tread, centre, (across * w * 0.52, around * 0.085, radial * 0.042))
    s.part(WHEEL, "tread", tread, "rubber", 0.016)
    rim = [(r * 0.3, -w * 0.5), (r * 0.56, -w * 0.62), (r * 0.66, -w * 0.9), (r * 0.66, -w * 0.3), (r * 0.62, w * 0.8),
           (r * 0.3, w * 0.5)]
    s.part(WHEEL, "rim", bm_lathe(bmesh.new(), hub, rim, 40), "steel", 0.006)
    face = -HUB_X - w * 0.5
    s.part(WHEEL, "dish", bm_cylinder((face - 0.02, HUB, FRONT_Z), "x", r * 0.36, 0.07, segments=32), "panel", 0.012)
    s.part(WHEEL, "hub", bm_cylinder((face - 0.08, HUB, FRONT_Z), "x", r * 0.22, 0.1, segments=20), "steel", 0.014)
    s.part(WHEEL, "cap", bm_cylinder((face - 0.14, HUB, FRONT_Z), "x", r * 0.11, 0.06, segments=12), "track", 0.01)
    lugs = [(face - 0.075, HUB + r * 0.29 * math.cos(math.pi * k / 3), FRONT_Z + r * 0.29 * math.sin(math.pi * k / 3))
            for k in range(6)]
    s.part(WHEEL, "lugs", bolt_heads(bmesh.new(), lugs, "x", 0.028, 0.03), "track", solid=False)


# --- Legs, fenders and the belly -------------------------------------------------

def build_legs(s):
    struts, plates, rods, sleeves, joints, fenders, trims = (bmesh.new() for _ in range(7))
    for side in (-1, 1):
        for z, mount_z in ((FRONT_Z, -1.0), (REAR_Z, 0.95)):
            inner = side * (HUB_X - HALF_TYRE - 0.12)
            top = (side * 0.52, 1.45 + LIFT, mount_z)
            foot = (inner, HUB, z)
            # A thick white-faced strut, a dark second link and a damper.
            bm_box_between(struts, top, foot, 0.2, 0.3, up=(1.0, 0.0, 0.0))
            bm_box_between(plates, (side * 0.66, 1.42 + LIFT, mount_z), (inner + side * 0.07, HUB + 0.1, z), 0.05, 0.17,
                           up=(1.0, 0.0, 0.0))
            low = (inner, HUB + 0.16, z + (mount_z - z) * 0.1)
            high = (side * 0.45, 1.62 + LIFT, mount_z + (mount_z - z) * 0.55)
            mid = tuple(Vector(low).lerp(Vector(high), 0.5))
            bm_tube(rods, low, mid, 0.045, segments=12)
            bm_tube(sleeves, mid, high, 0.075, segments=12)
            bm_box_between(struts, (side * 0.45, 1.12 + LIFT, mount_z - (mount_z - z) * 0.2), foot, 0.12, 0.13)
            bm_cylinder(top, "x", 0.17, 0.28, segments=20, bm=joints)
            bm_cylinder(foot, "x", 0.2, 0.2, segments=20, bm=joints)
            bm_cylinder((side * (HUB_X - HALF_TYRE), HUB, z), "x", 0.1, 0.16, segments=16, bm=joints)
            # The fender: a faceted shield over the wheel, carried by the leg.
            profile = [(z - 0.83, 1.3), (z - 0.5, 1.7), (z + 0.28, 1.79), (z + 0.8, 1.52), (z + 0.7, 1.44),
                       (z + 0.22, 1.64), (z - 0.4, 1.6), (z - 0.72, 1.24)]
            prism_x(fenders, profile, side * 1.16, side * 1.79)
            prism_x(trims, [(z - 0.4, 1.56), (z + 0.2, 1.61), (z + 0.14, 1.52), (z - 0.34, 1.48)], side * 1.2,
                    side * 1.62)
            bm_box_between(struts, (side * 1.26, 1.57, z), (inner, HUB + 0.1, z), 0.09, 0.1, up=(0.0, 0.0, 1.0))
    s.part(HULL, "struts", struts, "track", 0.035)
    s.part(HULL, "leg_plates", plates, "steel", 0.014)
    s.part(HULL, "damper_rods", rods, "steel", solid=False)
    s.part(HULL, "damper_sleeves", sleeves, "track", 0.012)
    s.part(HULL, "joints", joints, "track", 0.03)
    s.part(HULL, "fenders", fenders, "paint", 0.03)
    s.part(HULL, "fender_trims", trims, "panel", 0.012)


def build_belly(s):
    s.part(HULL, "keel", loft([(-1.75, 0.34, 1.2, 1.55), (-0.9, 0.52, 1.02, 1.7), (0.9, 0.52, 1.02, 1.7),
                               (1.75, 0.32, 1.22, 1.6)]), "track", 0.035)
    drums, bands, hoses, vents = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-1, 1):
        bm_cylinder((side * 0.56, 1.42, -0.55), "z", 0.17, 0.62, segments=18, bm=drums)
        for z in (-0.78, -0.55, -0.32):
            bm_cylinder((side * 0.56, 1.42, z), "z", 0.185, 0.055, segments=18, bm=bands)
        bm_pipe(hoses, [(side * 0.45, 1.6, -0.2), (side * 0.72, 1.45, 0.05), (side * 0.68, 1.2, 0.4),
                        (side * 0.5, 1.25, 0.8)], 0.06, segments=10, bend=0.2)
        bm_pipe(hoses, [(side * 0.4, 1.3, -1.45), (side * 0.6, 1.14, -1.1), (side * 0.56, 1.14, -0.35)], 0.045,
                segments=8, bend=0.15)
        bm_cylinder((side * 0.8, 1.83, 0.72), "x", 0.14, 0.16, segments=18, bm=drums)
        bm_cylinder((side * 0.89, 1.83, 0.72), "x", 0.07, 0.05, segments=12, bm=bands)
        for k in range(6):
            z = 1.12 + 0.13 * k
            bm_box_between(vents, (side * 0.6, 1.38 + 0.03 * k, z), (side * 0.6, 1.68 + 0.035 * k, z + 0.22), 0.14,
                           0.055, up=(1.0, 0.0, 0.0))
    s.part(HULL, "drums", drums, "track", 0.02)
    s.part(HULL, "drum_bands", bands, "steel", 0.006)
    s.part(HULL, "hoses", hoses, "rubber")
    s.part(HULL, "vents", vents, "panel", 0.008)


# --- Hull, nose and blades -------------------------------------------------------

def build_shell(s):
    upper = [(-2.66, 0.46, 1.6, 1.92), (-2.3, 0.64, 1.5, 2.1), (-1.6, 0.66, 1.52, 2.14), (-0.95, 0.76, 1.68, 2.24),
             (0.2, 0.8, 1.72, 2.26), (1.25, 0.68, 1.74, 2.22), (2.05, 0.52, 1.6, 2.06), (2.45, 0.36, 1.62, 1.92)]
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
    s.part(HULL, "mouth", bm_prism([(-0.36, 1.5), (0.36, 1.5), (0.46, 1.89), (-0.46, 1.89)], "z", -2.69, -2.6), "rubber",
           0.02)
    lips = bmesh.new()
    prism_x(lips, [(-2.82, 1.88), (-2.5, 2.04), (-2.5, 1.86), (-2.7, 1.84)], -0.46, 0.46)
    for side in (-1, 1):
        prism_x(lips, [(-2.76, 1.86), (-2.55, 1.9), (-2.45, 1.45), (-2.64, 1.48)], side * 0.39, side * 0.51)
    prism_x(lips, [(-2.68, 1.5), (-2.45, 1.47), (-2.45, 1.38), (-2.62, 1.42)], -0.46, 0.46)
    s.part(HULL, "lips", lips, "paint", 0.028)
    s.part(HULL, "mouth_sensor", bm_cylinder((0.14, 1.72, -2.71), "z", 0.05, 0.05, segments=10), "track", 0.008)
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
         (0.5, -3.05, 2.4, 2.82, 0.048), (0.58, -3.42, 2.86, 3.14, 0.03), (0.64, -3.7, 3.34, 3.38, 0.006))


def build_blades(s):
    blades = bmesh.new()
    for side in (-1, 1):
        bm_sweep(blades, [[(side * x - t, low, z), (side * x + t, low, z), (side * x + t, high, z),
                           (side * x - t, high, z)] for x, z, low, high, t in BLADE])
    s.part(HULL, "blades", blades, "panel", 0.012)
    roots = both(lambda side, bm: prism_x(bm, [(-1.6, 1.98), (-0.95, 2.06), (-1.0, 2.24), (-1.5, 2.22)], side * 0.22,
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
    s.part(HULL, "tail_under", box(bmesh.new(), (-0.34, 1.34, 1.7), (0.34, 1.62, 2.45)), "track", 0.04)
    glow = bmesh.new()
    box(glow, (-0.3, 1.7, 2.62), (0.3, 1.84, 2.68))
    for side in (-1, 1):
        bm_box_between(glow, (side * 0.33, 1.77, 2.64), (side * 0.47, 1.77, 2.36), 0.05, 0.14)
    s.part(HULL, "tail_glow", glow, "lamp", solid=False)
    s.part(HULL, "spine_pod", loft([(0.95, 0.34, 2.14, 2.48), (1.35, 0.32, 2.14, 2.46), (1.75, 0.18, 2.1, 2.26)]),
           "panel", 0.022)
    aerial = bm_tube(bmesh.new(), (0.24, 2.46, 1.25), (0.26, 3.0, 1.36), 0.012, segments=6)
    s.part(HULL, "aerial", aerial, "track", solid=False)


# --- The canopy ------------------------------------------------------------------

def build_cab(s):
    base = loft([(-1.22, 0.42, 2.12, 2.24), (-0.6, 0.6, 2.18, 2.34), (0.55, 0.6, 2.18, 2.36),
                 (0.98, 0.42, 2.14, 2.3)])
    s.part(CAB, "collar", base, "paint", 0.02)
    canopy = loft([(-1.14, 0.3, 2.2, 2.28), (-0.62, 0.48, 2.24, 2.62), (0.08, 0.5, 2.24, 2.68),
                   (0.6, 0.46, 2.24, 2.62), (0.94, 0.32, 2.2, 2.34)])
    s.part(CAB, "canopy", canopy, "glass", 0.016)
    posts, shine = bmesh.new(), bmesh.new()
    for side in (-1, 1):
        bm_box_between(posts, (side * 0.49, 2.34, 0.02), (side * 0.33, 2.67, 0.08), 0.07, 0.04, up=(1.0, 0.0, 0.0))
        bm_box_between(posts, (side * 0.28, 2.68, -0.3), (side * 0.3, 2.68, 0.5), 0.07, 0.035)
    bm_box_between(shine, (-0.36, 2.34, -1.0), (-0.24, 2.62, -0.56), 0.075, 0.008)
    s.part(CAB, "posts", posts, "paint", 0.008)
    s.part(CAB, "shine", shine, "marking", solid=False)
    s.part(CAB, "roof", box(bmesh.new(), (-0.32, 2.64, -0.14), (0.32, 2.72, 0.46)), "paint", 0.018)
    fins = both(lambda side, bm: prism_x(bm, [(-1.2, 2.14), (-0.76, 2.42), (-0.68, 2.18)], side * 0.57, side * 0.63))
    s.part(CAB, "fins", fins, "panel", 0.01)


# --- The turret and the emitter ---------------------------------------------------

def build_turret(s):
    s.part(TURRET, "ring", bm_cylinder((0.0, 2.77, 0.16), "y", 0.36, 0.1, segments=28), "track", 0.016)
    s.part(TURRET, "race", bm_cylinder((0.0, 2.85, 0.16), "y", 0.31, 0.06, segments=28), "steel", 0.008)
    s.part(TURRET, "drum", bm_cylinder((0.0, 2.92, 0.16), "y", 0.34, 0.09, segments=28), "track", 0.016)

    housing = [(-0.36, 2.98), (-0.24, 3.28), (0.55, 3.3), (0.78, 3.2), (0.74, 3.02), (0.45, 2.96)]
    s.part(GUN, "housing", prism_x(bmesh.new(), housing, -0.21, 0.21), "steel", 0.035)
    cheeks = both(lambda side, bm: prism_x(bm, [(-0.18, 3.04), (-0.12, 3.22), (0.2, 3.22), (0.14, 3.04)], side * 0.2,
                                           side * 0.235))
    s.part(GUN, "cheeks", cheeks, "paint", 0.008)
    ports = [(side * 0.214, 3.12, z) for side in (-1, 1) for z in (0.34, 0.46, 0.58)]
    s.part(GUN, "ports", bolt_heads(bmesh.new(), ports, "x", 0.036, 0.02), "rubber", solid=False)
    sights = bmesh.new()
    for x, z in ((-0.09, 0.3), (0.09, 0.55)):
        bm_box_between(sights, (x, 3.27, z), (x, 3.56, z + 0.13), 0.07, 0.09, up=(1.0, 0.0, 0.0))
    s.part(GUN, "sights", sights, "track", 0.014)
    s.part(GUN, "collar", bm_cylinder((0.0, 3.14, -0.47), "z", 0.135, 0.24, segments=20), "track", 0.022)
    s.part(GUN, "sleeve", bm_cylinder((0.0, 3.14, -0.95), "z", 0.085, 0.76, segments=16), "track", 0.012)
    bands = bmesh.new()
    for z in (-0.66, -1.3, -2.55):
        bm_cylinder((0.0, 3.14, z), "z", 0.1, 0.07, segments=16, bm=bands)
    s.part(GUN, "bands", bands, "steel", 0.008)
    s.part(GUN, "barrel", bm_cylinder((0.0, 3.14, -1.95), "z", 0.052, 1.3, segments=14), "panel", 0.006)
    s.part(GUN, "emitter", bm_tube(bmesh.new(), (0.0, 3.14, -2.58), (0.0, 3.14, -3.0), 0.075, segments=12,
                                   radius_end=0.06), "lamp", solid=False)
    s.part(GUN, "beam", bm_tube(bmesh.new(), (0.0, 3.14, -3.0), (0.0, 3.14, -3.75), 0.055, segments=10,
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
    for type_id in (HULL, CAB, TURRET, GUN):
        for obj in bpy.data.collections[type_id].objects:
            if obj.name.split(".")[1] not in LEG_PARTS:
                obj.data.transform(up)


# --- The look ----------------------------------------------------------------------

# The colours of the board: white hull, slate blades and wings, violet light.
PALETTE = {"paint": (0.93, 0.92, 0.95), "panel": (0.24, 0.26, 0.33), "steel": (0.66, 0.62, 0.69),
           "track": (0.16, 0.16, 0.20), "rubber": (0.17, 0.18, 0.22), "accent": (0.55, 0.16, 0.86),
           "marking": (0.66, 0.66, 0.96), "glass": (0.13, 0.15, 0.26), "lamp": (0.66, 0.13, 0.97),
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
    if "--look" not in options:
        print("usage: blender -b --factory-startup -P art/manta/build_manta.py -- --look=<folder>")
        sys.exit(2)
    s = BaseBuild("manta", MODELS, MODELS_RES, LAYOUT, BLEND)
    build(s)
    look(options["--look"])


run_main(main)
