"""Build the spider walker: an armoured hull with a fanged prow, a boiler
abdomen, six jointed legs and a gun turret with rocket pods and a radar. An
original design; no reference picture is copied.

  blender -b --factory-startup -P art/spider_walker/build_spider_walker.py
      builds the base through art/shared/base_pipeline.py;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops;
  ... -- --finishes=<folder>
      renders the three finishes of the built base into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - spider_hull: the front of the machine, with the roof port (body);
  - spider_abdomen: the boiler and engine behind the core (body);
  - spider_leg_front, spider_leg_mid, spider_leg_rear: the left legs, each
    drawn twice: turned half round it is the opposite leg on the right;
  - spider_turret: the gun, the rocket pods and the radar, on the roof.
"""

import json
import math
import sys
from pathlib import Path

import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
import bpy  # noqa: E402
import cel_preview  # noqa: E402
from base_pipeline import (BACKWARD, FORWARD, BaseBuild, bm_points, box_corners, copy_matrix,  # noqa: E402
                           find_cubes, part_objects, run_main)
from cel_preview import render_preview  # noqa: E402
from motion_checks import mesh_of  # noqa: E402
from modelling import (bm_box, bm_cylinder, bm_oriented_box, bm_pipe, bm_prism, bm_tube,  # noqa: E402
                       bolt_heads, box)

MODELS = PROJECT / "game" / "data" / "models" / "spider_walker"
MODELS_RES = "res://data/models/spider_walker"
LAYOUT = HERE / "spider_walker_layout.json"
BLEND = HERE / "spider_walker.blend"

HULL, ABDOMEN, TURRET = "spider_hull", "spider_abdomen", "spider_turret"
LEG_FRONT, LEG_MID, LEG_REAR = "spider_leg_front", "spider_leg_mid", "spider_leg_rear"
LEGS = (LEG_FRONT, LEG_MID, LEG_REAR)
BUILD_ORDER = [LEG_FRONT, LEG_MID, LEG_REAR, TURRET, HULL, ABDOMEN]
BODY_TYPES = [HULL, ABDOMEN]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (2, 3) for z in (-1, 0)]

ROOF = 2.5
HIP_X, HIP_Y = 1.242, 1.6
SPLAY = math.radians(35.0)
# Each left leg's hip, as z, and the direction it reaches in, seen from above.
LEG_AT = {LEG_FRONT: (-1.5, (-math.cos(SPLAY), -math.sin(SPLAY))),
          LEG_MID: (0.0, (-1.0, 0.0)),
          LEG_REAR: (1.5, (-math.cos(SPLAY), math.sin(SPLAY)))}
# The leg in its own plane, as (distance out from the hip, height).
KNEE, ANKLE, FOOT = (1.15, 2.45), (1.65, 0.45), 1.75
HIP_SWING = 15

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
    GROUPS.setdefault((type_id, group), []).extend((v.co.x, v.co.z, -v.co.y) for v in bm.verts)
    s.part(type_id, name, bm, slot, bevel, solid)


def both(make):
    """One part drawn on both sides: make(side, bm) adds side -1 or 1."""
    bm = bmesh.new()
    for side in (-1, 1):
        make(side, bm)
    return bm


def span(bm, x0, x1, y0, y1, z0, z1):
    return box(bm, (min(x0, x1), y0, z0), (max(x0, x1), y1, z1))


def studs(s, type_id, group, name, points, axis, radius=0.026):
    put(s, type_id, group, name, bolt_heads(bmesh.new(), points, axis, radius, 0.022), "steel", solid=False)


# --- The legs --------------------------------------------------------------------

class Leg:
    """Draws parts of one left leg in its own frame: r out from the hip, y up,
    w across."""

    def __init__(self, s, type_id):
        self.s, self.type_id = s, type_id
        z, (dx, dz) = LEG_AT[type_id]
        self.hip = Vector((-HIP_X, 0.0, z))
        self.out = Vector((dx, 0.0, dz))
        self.side = Vector((-dz, 0.0, dx))

    def at(self, r, y, w=0.0):
        return self.hip + self.out * r + self.side * w + Vector((0.0, y, 0.0))

    def beam(self, bm, a, c, width, thick, shift=0.0, lift=0.0):
        """A bar from (r, y) a to c, `width` across and `thick` in the leg's
        plane, moved `lift` off its axis in that plane and `shift` across."""
        p, q = self.at(*a, shift), self.at(*c, shift)
        along = q - p
        normal = self.side.cross(along).normalized()
        if normal.dot(self.out + Vector((0.0, 1.0, 0.0))) < 0:
            normal = -normal
        bm_oriented_box(bm, (p + q) / 2 + normal * lift,
                        (along / 2, self.side * (width / 2), normal * (thick / 2)))
        return bm

    def pin(self, bm, r, y, radius, width, segments=18, shift=0.0):
        """A drum on an axis across the leg."""
        centre = self.at(r, y, shift)
        bm_tube(bm, tuple(centre - self.side * (width / 2)), tuple(centre + self.side * (width / 2)), radius,
                segments=segments)
        return bm

    def put(self, group, name, bm, slot, bevel=0.0, solid=True):
        put(self.s, self.type_id, group, f"{name}", bm, slot, bevel, solid)


def build_leg(s, type_id):
    leg = Leg(s, type_id)
    hip = (0.0, HIP_Y)
    leg.put("hip", "hip_drum", bm_cylinder((leg.hip.x, HIP_Y, leg.hip.z), "y", 0.24, 0.5, segments=22), "track",
            0.025)
    cap = bm_cylinder((leg.hip.x, HIP_Y + 0.3, leg.hip.z), "y", 0.17, 0.12, segments=18)
    leg.put("hip", "hip_cap", cap, "steel", 0.012)

    leg.put("thigh", "thigh", leg.beam(bmesh.new(), hip, KNEE, 0.24, 0.26), "steel", 0.035)
    leg.put("thigh", "thigh_armour", leg.beam(bmesh.new(), (0.3, 1.82), (0.98, 2.33), 0.44, 0.14, lift=0.15),
            "paint", 0.04)
    leg.put("thigh", "thigh_stripe", leg.beam(bmesh.new(), (0.52, 1.985), (0.7, 2.12), 0.46, 0.05, lift=0.22),
            "accent", 0.008)
    spikes = bmesh.new()
    for r, y in ((0.5, 2.1), (0.78, 2.3)):
        bm_tube(spikes, tuple(leg.at(r, y)), tuple(leg.at(r - 0.14, y + 0.34)), 0.07, segments=8, radius_end=0.008)
    leg.put("thigh", "thigh_spikes", spikes, "steel", solid=False)
    leg.put("knee", "knee", leg.pin(bmesh.new(), *KNEE, 0.23, 0.4, 22), "track", 0.025)
    leg.put("knee", "knee_hub", leg.pin(bmesh.new(), *KNEE, 0.11, 0.5, 12), "accent", 0.012)

    leg.put("shin", "shin", leg.beam(bmesh.new(), KNEE, ANKLE, 0.2, 0.2), "steel", 0.03)
    leg.put("shin", "greave", leg.beam(bmesh.new(), (1.23, 2.14), (1.52, 0.98), 0.38, 0.18, lift=0.14), "paint",
            0.045)
    leg.put("shin", "greave_plate", leg.beam(bmesh.new(), (1.28, 1.94), (1.44, 1.3), 0.24, 0.05, lift=0.25),
            "panel", 0.012)
    leg.put("shin", "ankle", leg.pin(bmesh.new(), *ANKLE, 0.14, 0.34), "track", 0.018)

    # Hydraulic rams: a rod in a sleeve above the thigh's root and behind the shin.
    sleeves, rods = bmesh.new(), bmesh.new()
    for w in (-0.15, 0.15):
        for a, c in (((0.16, 1.38), (0.98, 2.08)), ((1.0, 2.16), (1.47, 0.78))):
            p, q = leg.at(*a, w), leg.at(*c, w)
            mid = p.lerp(q, 0.55)
            bm_tube(sleeves, tuple(p), tuple(mid), 0.055, segments=10)
            bm_tube(rods, tuple(mid), tuple(q), 0.032, segments=8)
    leg.put("shin", "ram_sleeves", sleeves, "track", solid=False)
    leg.put("shin", "ram_rods", rods, "steel", solid=False)
    pins = bmesh.new()
    for r, y in ((0.16, 1.38), (0.98, 2.08), (1.0, 2.16), (1.47, 0.78)):
        leg.pin(pins, r, y, 0.055, 0.36, 10)
    leg.put("shin", "ram_pins", pins, "steel", solid=False)

    leg.put("foot", "foot_stem", leg.beam(bmesh.new(), ANKLE, (FOOT, 0.2), 0.18, 0.2), "steel", 0.02)
    leg.put("foot", "sole", leg.beam(bmesh.new(), (FOOT - 0.3, 0.07), (FOOT + 0.24, 0.07), 0.46, 0.14), "track",
            0.035)
    leg.put("foot", "foot_shell", leg.beam(bmesh.new(), (FOOT - 0.2, 0.19), (FOOT + 0.16, 0.19), 0.38, 0.14),
            "panel", 0.05)
    claws = bmesh.new()
    for w in (-0.15, 0.0, 0.15):
        bm_tube(claws, tuple(leg.at(FOOT + 0.2, 0.09, w)), tuple(leg.at(FOOT + 0.46, 0.012, w * 1.4)), 0.055,
                segments=8, radius_end=0.008)
    bm_tube(claws, tuple(leg.at(FOOT - 0.27, 0.09)), tuple(leg.at(FOOT - 0.48, 0.012)), 0.055, segments=8,
            radius_end=0.008)
    leg.put("foot", "claws", claws, "steel", solid=False)

    # What claims the leg's cubes: boxes strung along it.
    path = [(0.0, HIP_Y), KNEE, ANKLE, (FOOT, 0.2)]
    for a, c in zip(path, path[1:]):
        steps = max(1, int(math.dist(a, c) / 0.2))
        for k in range(steps + 1):
            r, y = (a[i] + (c[i] - a[i]) * k / steps for i in (0, 1))
            p = leg.at(r, y)
            s.proxy(type_id, bm_box((p.x - 0.24, p.y - 0.24, p.z - 0.24), (p.x + 0.24, p.y + 0.24, p.z + 0.24)))


# --- The hull --------------------------------------------------------------------

def build_hull(s):
    front = [(-2.25, 1.35), (-1.85, 1.1), (-0.503, 1.1), (-0.503, 2.2), (-1.75, 2.2), (-2.25, 1.75)]
    put(s, HULL, "front", "prow", bm_prism(front, "x", -0.9, 0.9), "paint", 0.05)
    walls = both(lambda x, bm: span(bm, x * 0.503, x * 0.9, 1.1, 2.2, -0.503, 0.497))
    put(s, HULL, "front", "walls", walls, "paint", 0.03)
    put(s, HULL, "deck", "deck", box(bmesh.new(), (-0.994, 2.2, -1.72), (0.994, ROOF, 0.497)), "panel", 0.035)
    put(s, HULL, "front", "belly", box(bmesh.new(), (-0.72, 0.9, -1.7), (0.72, 0.994, 0.497)), "track", 0.02)
    keel = both(lambda x, bm: span(bm, x * 0.56, x * 0.68, 0.98, 1.12, -1.6, 0.42))
    put(s, HULL, "front", "keel", keel, "track")

    # Hip mounts for the front and middle legs.
    for z, name in ((-1.5, "front"), (0.0, "mid")):
        mounts = both(lambda x, bm: span(bm, x * 0.86, x * 0.999, 1.33, 1.87, z - 0.2, z + 0.2))
        put(s, HULL, f"mount_{name}", f"mount_{name}", mounts, "track", 0.02)

    # The face: a slit window under a brow, lamps, and two curved fangs.
    put(s, HULL, "face", "slit_frame", box(bmesh.new(), (-0.5, 1.64, -2.29), (0.5, 1.86, -2.14)), "track", 0.02)
    put(s, HULL, "face", "slit", box(bmesh.new(), (-0.42, 1.7, -2.305), (0.42, 1.8, -2.29)), "glass", solid=False)
    put(s, HULL, "face", "brow", bm_prism([(-2.32, 1.83), (-1.92, 2.0), (-1.92, 2.1), (-2.32, 1.93)], "x",
                                          -0.62, 0.62), "steel", 0.012)
    pods = both(lambda x, bm: span(bm, x * 0.6, x * 0.84, 1.55, 1.82, -2.3, -2.0))
    put(s, HULL, "face", "lamp_pods", pods, "track", 0.025)
    put(s, HULL, "face", "lamps", both(lambda x, bm: bm_cylinder((x * 0.72, 1.685, -2.32), "z", 0.085, 0.04,
                                                                  segments=14, bm=bm)), "lamp", solid=False)
    fangs = bmesh.new()
    for x in (-1, 1):
        bm_tube(fangs, (x * 0.5, 1.28, -2.05), (x * 0.66, 1.12, -2.55), 0.13, segments=10, radius_end=0.085)
        bm_tube(fangs, (x * 0.66, 1.12, -2.55), (x * 0.4, 0.82, -2.86), 0.085, segments=10, radius_end=0.008)
    put(s, HULL, "fangs", "fangs", fangs, "steel", 0.008)
    teeth = bmesh.new()
    for k in range(7):
        x = -0.6 + 0.2 * k
        bm_tube(teeth, (x, 1.32, -2.2), (x, 1.1, -2.34), 0.055, segments=6, radius_end=0.008)
    put(s, HULL, "face", "teeth", teeth, "panel")

    # Applique armour, rivets, rails and hoses.
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        for z0, z1 in ((-1.22, -0.84), (-0.78, -0.3)):
            span(plates, x * 0.9, x * 0.96, 1.3, 2.05, z0, z1)
            dots += [(x * 0.972, y, z) for y in (1.4, 1.95) for z in (z0 + 0.07, z1 - 0.07)]
    put(s, HULL, "armour", "side_plates", plates, "panel", 0.018)
    studs(s, HULL, "armour", "side_studs", dots, "x")
    studs(s, HULL, "armour", "deck_studs", [(-0.84 + 0.28 * k, 2.35, -1.728) for k in range(7)], "z", 0.035)
    hoses = bmesh.new()
    for x in (-1, 1):
        bm_pipe(hoses, [(x * 0.55, 1.2, -1.95), (x * 0.95, 1.14, -1.75), (x * 0.95, 1.14, -0.4),
                        (x * 0.8, 1.02, 0.1)], 0.05, segments=10, bend=0.16)
    put(s, HULL, "armour", "hoses", hoses, "track", solid=False)


# --- The abdomen -----------------------------------------------------------------

def build_abdomen(s):
    block = [(0.503, 1.1), (2.2, 1.1), (2.45, 1.4), (2.45, 2.05), (2.0, 2.3), (0.503, 2.3)]
    put(s, ABDOMEN, "block", "block", bm_prism(block, "x", -0.86, 0.86), "paint", 0.05)
    put(s, ABDOMEN, "block", "belly", box(bmesh.new(), (-0.6, 0.96, 0.55), (0.6, 1.11, 2.1)), "track", 0.02)
    put(s, ABDOMEN, "rear", "rear_plate", box(bmesh.new(), (-0.62, 1.42, 2.4), (0.62, 2.04, 2.5)), "panel", 0.02)
    put(s, ABDOMEN, "mounts", "mount_rear", both(lambda x, bm: span(bm, x * 0.82, x * 0.999, 1.33, 1.87, 1.3, 1.7)),
        "track", 0.02)
    for x, name in ((-1, "left"), (1, "right")):
        put(s, ABDOMEN, f"tank_{name}", f"tank_{name}",
            bm_cylinder((x * 0.5, 2.44, 1.5), "z", 0.3, 1.5, segments=22), "panel", 0.045)
        bands = bmesh.new()
        for z in (1.0, 1.5, 2.0):
            bm_cylinder((x * 0.5, 2.44, z), "z", 0.318, 0.08, segments=22, bm=bands)
        put(s, ABDOMEN, f"tank_{name}", f"bands_{name}", bands, "steel", 0.01)
        stack = bm_cylinder((x * 0.66, 2.72, 2.3), "y", 0.1, 0.96, segments=14)
        bm_cylinder((x * 0.66, 3.2, 2.3), "y", 0.14, 0.12, segments=14, bm=stack)
        put(s, ABDOMEN, f"stack_{name}", f"stack_{name}", stack, "steel", 0.01)
    vents = bmesh.new()
    for y in (1.56, 1.7, 1.84):
        for x in (-1, 1):
            span(vents, x * 0.3, x * 0.56, y, y + 0.06, 2.49, 2.54)
    put(s, ABDOMEN, "rear", "vents", vents, "track", 0.008)
    put(s, ABDOMEN, "rear", "tail_lamps", both(lambda x, bm: span(bm, x * 0.3, x * 0.52, 1.93, 2.0, 2.49, 2.525)),
        "lamp", solid=False)
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        for z0, z1 in ((0.6, 1.14), (1.86, 2.16)):
            span(plates, x * 0.86, x * 0.93, 1.32, 2.08, z0, z1)
            dots += [(x * 0.942, y, z) for y in (1.42, 1.98) for z in (z0 + 0.07, z1 - 0.07)]
    put(s, ABDOMEN, "armour", "flank_plates", plates, "panel", 0.018)
    studs(s, ABDOMEN, "armour", "flank_studs", dots, "x")
    spikes = bmesh.new()
    for x in (-1, 1):
        for z in (0.75, 1.0, 1.98):
            bm_tube(spikes, (x * 0.83, 2.14, z), (x * 1.22, 2.34, z), 0.065, segments=8, radius_end=0.008)
    put(s, ABDOMEN, "armour", "spikes", spikes, "steel", solid=False)


# --- The turret ------------------------------------------------------------------

def build_turret(s):
    put(s, TURRET, "ring", "ring", bm_cylinder((0.0, ROOF + 0.09, -0.25), "y", 0.72, 0.18, segments=30), "track",
        0.025)
    house = [(-0.82, 2.66), (0.42, 2.66), (0.5, 3.0), (0.3, 3.38), (-0.5, 3.38), (-0.9, 3.05)]
    put(s, TURRET, "house", "house", bm_prism(house, "x", -0.56, 0.56), "paint", 0.07)
    put(s, TURRET, "house", "hatch", bm_cylinder((0.2, 3.42, -0.05), "y", 0.22, 0.1, segments=18), "steel", 0.015)
    put(s, TURRET, "house", "sight", box(bmesh.new(), (-0.42, 3.36, -0.55), (-0.08, 3.56, -0.25)), "track", 0.03)
    put(s, TURRET, "house", "sight_eye", bm_cylinder((-0.25, 3.46, -0.57), "z", 0.07, 0.04, segments=14), "lamp",
        solid=False)
    put(s, TURRET, "gun", "mantlet", box(bmesh.new(), (-0.3, 2.76, -1.12), (0.3, 3.22, -0.82)), "panel", 0.07)
    put(s, TURRET, "gun", "barrel", bm_cylinder((0.0, 2.99, -2.0), "z", 0.12, 1.85, segments=20), "steel", 0.008)
    collars = bmesh.new()
    for z, r in ((-1.22, 0.19), (-1.9, 0.155)):
        bm_cylinder((0.0, 2.99, z), "z", r, 0.2, segments=20, bm=collars)
    put(s, TURRET, "gun", "collars", collars, "track", 0.015)
    put(s, TURRET, "gun", "brake", box(bmesh.new(), (-0.2, 2.86, -3.08), (0.2, 3.12, -2.82)), "track", 0.04)
    put(s, TURRET, "gun", "bore", bm_cylinder((0.0, 2.99, -3.09), "z", 0.08, 0.012, segments=14), "rubber",
        solid=False)
    for x, name in ((-1, "left"), (1, "right")):
        pod = span(bmesh.new(), x * 0.62, x * 1.14, 2.76, 3.38, -0.86, 0.3)
        put(s, TURRET, f"pod_{name}", f"pod_{name}", pod, "panel", 0.045)
        put(s, TURRET, f"pod_{name}", f"pod_arm_{name}", span(bmesh.new(), x * 0.5, x * 0.66, 2.9, 3.12, -0.4, 0.0),
            "track", 0.012)
        rims, tips = bmesh.new(), bmesh.new()
        for dx in (0.75, 1.01):
            for y in (2.92, 3.22):
                bm_cylinder((x * dx, y, -0.89), "z", 0.11, 0.08, segments=14, bm=rims)
                bm_cylinder((x * dx, y, -0.99), "z", 0.075, 0.16, segments=12, radius_end=0.075, bm=tips)
        put(s, TURRET, f"pod_{name}", f"tube_rims_{name}", rims, "steel", 0.008)
        put(s, TURRET, f"pod_{name}", f"rockets_{name}", tips, "accent", 0.03, solid=False)
        put(s, TURRET, f"pod_{name}", f"pod_bands_{name}",
            span(span(bmesh.new(), x * 0.605, x * 1.155, 2.745, 3.395, -0.6, -0.5), x * 0.605, x * 1.155, 2.745, 3.395,
                 0.0, 0.1), "track", 0.012)
    put(s, TURRET, "mast", "mast", bm_tube(bmesh.new(), (0.3, 3.34, 0.2), (0.3, 3.82, 0.2), 0.07, segments=10),
        "steel")
    put(s, TURRET, "mast", "radar", box(bmesh.new(), (-0.28, 3.74, 0.1), (0.88, 4.08, 0.28)), "panel", 0.045)
    put(s, TURRET, "mast", "radar_face", box(bmesh.new(), (-0.2, 3.8, 0.085), (0.8, 4.02, 0.1)), "track")
    aerial = bm_tube(bmesh.new(), (-0.46, 3.34, 0.22), (-0.52, 4.35, 0.34), 0.018, segments=6)
    put(s, TURRET, "mast", "aerial", aerial, "track", solid=False)


# --- Joint checks ----------------------------------------------------------------

def check_joints(s):
    """Turns every placed leg to the ends and the middle of its swing: it must
    cross neither the body nor a neighbouring leg, the hips and their mounts
    aside; and every body type must have anchors."""
    def parts(type_id, matrix, skip):
        for obj in part_objects(type_id):
            name = obj.name.split(".", 1)[1]
            if not name.startswith(skip):
                yield name, *mesh_of(obj, matrix)[:2]

    body = [(name, BVHTree.FromPolygons(verts, faces))
            for type_id in BODY_TYPES for name, verts, faces in parts(type_id, Matrix.Identity(4), "mount_")]
    legs = []
    for entry in (e for e in s.design if e["type"] in LEGS):
        z, _ = LEG_AT[entry["type"]]
        turned = tuple(entry["facing"]) == BACKWARD
        hip = Vector((HIP_X, HIP_Y, -z)) if turned else Vector((-HIP_X, HIP_Y, z))
        origin = next(tuple(e["cell"]) for e in s.design
                      if e["type"] == entry["type"] and tuple(e["facing"]) == FORWARD)
        matrix = copy_matrix(origin, entry) if turned else Matrix.Identity(4)
        label = f"{entry['type']}{' turned' if turned else ''}"
        poses = []
        drawn = list(parts(entry["type"], matrix, "hip_"))
        for degrees in (-HIP_SWING, 0, HIP_SWING):
            turn = Matrix.Rotation(math.radians(degrees), 3, "Y")
            poses.append([(name, BVHTree.FromPolygons([turn @ (v - hip) + hip for v in verts], faces))
                          for name, verts, faces in drawn])
        legs.append((label, poses))

    failures = set()
    for i, (label, poses) in enumerate(legs):
        for pose in poses:
            for name, tree in pose:
                failures |= {f"{label}.{name} / {other}" for other, fixed in body if tree.overlap(fixed)}
                for other_label, other_poses in legs[i + 1:]:
                    failures |= {f"{label}.{name} / {other_label}.{other}" for moved in other_poses
                                 for other, fixed in moved if tree.overlap(fixed)}
    for line in sorted(failures):
        print(f"FAIL joints: {line}")
    layout = json.loads(LAYOUT.read_text(encoding="utf-8"))
    bare = [t for t in BODY_TYPES if not layout["types"][t]["anchors"]]
    for type_id in BODY_TYPES:
        print(f"anchors {type_id}: {len(layout['types'][type_id]['anchors'])}")
    print(f"spider joint checks: {'FAIL' if failures or bare else 'PASS'}"
          f" ({len(legs)} legs, hip swing +-{HIP_SWING} degrees)")


# --- Finishes --------------------------------------------------------------------

# The finishes by level: colours of the slots, and the share of the wasteland
# wear each keeps.
FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2-war": ({"paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
                "accent": (0.95, 0.72, 0.08), "marking": (0.90, 0.88, 0.80)}, 1.0),
    "l3-painted": ({"paint": (0.38, 0.52, 0.22), "panel": (0.50, 0.62, 0.28), "steel": (0.40, 0.41, 0.40),
                    "accent": (0.95, 0.68, 0.12), "marking": (0.94, 0.92, 0.82)}, 0.3),
}


def render_finishes(folder):
    folder = Path(folder).resolve()
    wear = dict(cel_preview.WEAR)
    for name, (colours, share) in FINISHES.items():
        cel_preview.PALETTE.update(colours)
        cel_preview.WEAR.clear()
        cel_preview.WEAR.update({slot: (min(1.0, r * share), min(1.0, c * share)) for slot, (r, c) in wear.items()})
        cel_preview.render_views(BLEND, folder, f"spider-{name}", views=("front", "side", "three_quarter"))


# --- Ports, joints, volumes and placements ---------------------------------------

def declare_ports(s):
    s.port(HULL, "roof", (-1, 4, -1), (0.0, ROOF, -0.25), (0, 1, 0), (0, 0, -1))
    # The turret fills the cells over the port: its marker would be cut away.
    for obj in [o for o in bpy.data.collections[HULL].objects if o.name.startswith(f"{HULL}.port_roof_")]:
        bpy.data.objects.remove(obj)
    s.port(ABDOMEN, "rear", (-1, 3, 4), (0.0, 1.7, 2.5), (0, 0, 1), (0, 1, 0))
    GROUPS[(ABDOMEN, "mark_rear")] = box_corners((-0.19, 1.51, 2.5), (0.19, 1.89, 2.56))


def declare_joints(s):
    """The turret turns on the roof, each leg swings at its hip, and the hull
    keeps the swing of every leg clear of ports and anchors."""
    s.pivot(TURRET, (0.0, ROOF, -0.25), (0, 1, 0), -180, 180, parent=HULL)
    for type_id in LEGS:
        z, _ = LEG_AT[type_id]
        parent = ABDOMEN if type_id == LEG_REAR else HULL
        s.pivot(type_id, (-HIP_X, HIP_Y, z), (0, 1, 0), -HIP_SWING, HIP_SWING, parent=parent)
        points = [Vector(p) for (owner, _), group in GROUPS.items() if owner == type_id for p in group]
        swept = []
        for degrees in range(-HIP_SWING, HIP_SWING + 1, 5):
            turn = Matrix.Rotation(math.radians(degrees), 3, "Y")
            centre = Vector((-HIP_X, 0.0, z))
            swept += [turn @ (p - centre) + centre for p in points]
        low = [min(p[i] for p in swept) for i in range(3)]
        high = [max(p[i] for p in swept) for i in range(3)]
        # Outboard of the hull's flank only, where nothing of the body is.
        high[0] = min(high[0], -1.04)
        centre = [(low[i] + high[i]) / 2 for i in range(3)]
        size = [high[i] - low[i] for i in range(3)]
        name = type_id.rsplit("_", 1)[1]
        # The leg where it is modelled, and the one turned half round.
        s.keep_clear_box(HULL, f"leg_{name}_left", tuple(centre), tuple(size))
        s.keep_clear_box(HULL, f"leg_{name}_turned", (-centre[0], centre[1], -centre[2]), tuple(size))


def occupancy_shape(points, limit=60):
    bm = bm_points(points)
    result = bmesh.ops.convex_hull(bm, input=list(bm.verts))
    corners = len({v for f in result["geom"] if isinstance(f, bmesh.types.BMFace) for v in f.verts})
    bm.free()
    if corners <= limit:
        return bm_points(points)
    low = [min(p[i] for p in points) for i in range(3)]
    high = [max(p[i] for p in points) for i in range(3)]
    return bm_points(box_corners(low, high))


def declare_volumes(s):
    for (type_id, group), points in GROUPS.items():
        s.occupancy(type_id, occupancy_shape(points), group)
    s.proxy(TURRET, bm_box((-1.0, ROOF, -1.0), (1.0, 3.5, 0.5)))
    s.proxy(TURRET, bm_box((-0.5, ROOF, -3.0), (0.5, 3.5, -1.0)))
    s.proxy(TURRET, bm_box((-0.5, 3.5, 0.0), (1.0, 4.0, 0.5)))
    s.proxy(HULL, bm_box((-1.0, 1.0, -2.0), (1.0, ROOF, 0.5)))
    s.proxy(ABDOMEN, bm_box((-1.0, 1.0, 0.5), (1.0, 2.5, 2.5)))


def place_modules(s):
    """Places each type where the pipeline will find its cubes, a leg twice,
    and returns each leg's cell."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    cells = {}
    for type_id in BUILD_ORDER:
        cubes = find_cubes(type_id, claimed, 0.3 if type_id in LEGS else 0.45)
        origin = tuple(min(c[i] for c in cubes) for i in range(3))
        for cell in cubes:
            claimed[cell] = type_id
        s.place(type_id, origin, FORWARD)
        if type_id in LEGS:
            cells[type_id] = origin
            # Turned half round the vertical axis through x = 0, z = 0.
            s.place(type_id, (-origin[0] - 1, origin[1], -origin[2] - 1), BACKWARD)
            for c in cubes:
                claimed[(-c[0] - 1, c[1], -c[2] - 1)] = type_id
    return cells


PREVIEW_TARGET = (0.0, 1.8, -0.2)
PREVIEW_EYES = (("front_left", (-8.6, 5.4, -10.4)), ("rear_right", (8.6, 5.8, 10.4)), ("side", (-14.0, 2.4, 0.0)),
                ("top", (-0.1, 16.0, 0.0)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("spider_walker", MODELS, MODELS_RES, LAYOUT, BLEND)
    for type_id in LEGS:
        build_leg(s, type_id)
    build_hull(s)
    build_abdomen(s)
    build_turret(s)
    declare_ports(s)
    declare_joints(s)
    declare_volumes(s)
    cells = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "spider", list(cells.items()), PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {LEG_FRONT: 0.3, LEG_MID: 0.3, LEG_REAR: 0.3})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")
    check_joints(s)


run_main(main)
