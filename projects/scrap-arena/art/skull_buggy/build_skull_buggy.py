"""Build the skull buggy: a horned beast on four large off-road wheels, with
open jaws full of fangs, an armoured cab in bolted plates, a bare engine behind
and a jointed arm with a circular saw on the cab roof. An original design.

  blender -b --factory-startup -P art/skull_buggy/build_skull_buggy.py
      builds the base through art/shared/base_pipeline.py;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops;
  ... -- --finishes=<folder>
      renders the three finishes of the built base into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - buggy_wheel: one wheel, drawn four times, the right ones turned half round;
  - buggy_hull: frame, axles, head, jaws, lower body, engine and tail (body);
  - buggy_cage: the armoured cab, whose roof carries the port (body);
  - buggy_saw_boom: the arm's foot, which turns, and its upper segment;
  - buggy_saw_fore: the forearm, which bends at the elbow, and the blade guard;
  - buggy_saw_disc: the saw blade, which spins.
"""

import json
import math
import sys
from pathlib import Path

import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
import cel_preview  # noqa: E402
from base_pipeline import (BACKWARD, FORWARD, BaseBuild, bm_points, box_corners, find_cubes,  # noqa: E402
                           run_main)
from cel_preview import render_preview  # noqa: E402
from modelling import (bm_box, bm_cylinder, bm_lathe, bm_oriented_box, bm_pipe, bm_prism,  # noqa: E402
                       bm_tube, bolt_heads, box, coil, godot)

MODELS = PROJECT / "game" / "data" / "models" / "skull_buggy"
MODELS_RES = "res://data/models/skull_buggy"
LAYOUT = HERE / "skull_buggy_layout.json"
BLEND = HERE / "skull_buggy.blend"

WHEEL, HULL, CAGE = "buggy_wheel", "buggy_hull", "buggy_cage"
BOOM, FORE, DISC = "buggy_saw_boom", "buggy_saw_fore", "buggy_saw_disc"
ARM_TYPES = (DISC, FORE, BOOM)
BUILD_ORDER = [WHEEL, DISC, FORE, BOOM, CAGE, HULL]
BODY_TYPES = [HULL, CAGE]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-1, 0)]
CELL = 0.5

# Fat tyres. The wheel is drawn at 0.75 by 0.5 m and scaled by put().
RADIUS, HALF_TYRE = 0.85, 0.36
HUB_X, FRONT_Z, REAR_Z = 1.36, -1.75, 1.75
# The head and jaws are drawn smaller and scaled about the neck by put().
NECK, HEAD_SCALE = (0.0, 1.6, -1.6), (1.18, 1.1, 1.1)
HUB = RADIUS

# The cab roof, on a cube face, and the arm over it in its rest pose, folded
# back: the foot's port, the shoulder, the elbow and the blade's centre.
ROOF = 2.5
FOOT = (0.0, ROOF, 0.25)
SHOULDER = (0.0, 2.85, 0.25)
ELBOW = (0.0, 3.8, -1.2)
BLADE = (0.0, 3.65, 2.3)
BLADE_RADIUS = 0.5
# The elbow's range: 0 is folded back. Straight ahead the blade passes over the
# jaws down to -215; lower it would cut into the head.
ELBOW_RANGE = (-215, 0)

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
    centre, scale = None, None
    if type_id == WHEEL:
        centre, scale = (-HUB_X, HUB, FRONT_Z), (HALF_TYRE / 0.25, RADIUS / 0.75, RADIUS / 0.75)
    elif group in ("head", "jaw"):
        centre, scale = NECK, HEAD_SCALE
    if centre is not None:
        for v in bm.verts:
            x, y, z = godot(v.co)
            x, y, z = (c + (value - c) * k for value, c, k in zip((x, y, z), centre, scale))
            v.co = (x, -z, y)
    GROUPS.setdefault((type_id, group), []).extend(tuple(godot(v.co)) for v in bm.verts)
    s.part(type_id, name, bm, slot, bevel, solid)


def both(make):
    bm = bmesh.new()
    for side in (-1, 1):
        make(side, bm)
    return bm


def span(bm, x0, x1, y0, y1, z0, z1):
    return box(bm, (min(x0, x1), y0, z0), (max(x0, x1), y1, z1))


def studs(s, type_id, group, name, points, axis, radius=0.026):
    put(s, type_id, group, name, bolt_heads(bmesh.new(), points, axis, radius, 0.022), "steel", solid=False)


def ring(bm, points, radius, segments=6):
    for i, p in enumerate(points):
        bm_tube(bm, p, points[(i + 1) % len(points)], radius, segments=segments)
    return bm


def oval(half, low, high, z, count=28, power=2.6):
    """A rounded cross-section in the plane across z."""
    mid, rise = (low + high) / 2, (high - low) / 2
    points = []
    for k in range(count):
        c, s = math.cos(2 * math.pi * k / count), math.sin(2 * math.pi * k / count)
        points.append((half * math.copysign(abs(c) ** (2 / power), c),
                       mid + rise * math.copysign(abs(s) ** (2 / power), s), z))
    return points


def soft(points, bend):
    """A profile with its corners rounded, the first point on a straight edge."""
    path = rounded_path([(a, b, 0.0) for a, b in points + points[:1]], bend)
    return [(p.x, p.y) for p in path[:-1]]


# --- The wheel (the front left one) --------------------------------------------

def build_wheel(s):
    hub = (-HUB_X, HUB, FRONT_Z)
    tyre = [(0.47, -0.19), (0.58, -0.23), (0.65, -0.21), (0.685, -0.16), (0.685, 0.16), (0.65, 0.21),
            (0.58, 0.23), (0.47, 0.19)]
    put(s, WHEEL, "wheel", "tyre", bm_lathe(bmesh.new(), hub, tyre, 40), "rubber")
    tread = bmesh.new()
    for k in range(18):
        for side in (-1, 1):
            a = 2 * math.pi * k / 18 + side * math.pi / 36
            radial = Vector((0.0, math.cos(a), math.sin(a)))
            around = Vector((0.0, -math.sin(a), math.cos(a)))
            across = (Vector((1.0, 0.0, 0.0)) + around * side * 0.5).normalized()
            centre = Vector(hub) + radial * 0.703 + Vector((side * 0.115, 0.0, 0.0))
            bm_oriented_box(tread, centre, (across * 0.12, around * 0.05, radial * 0.038))
    put(s, WHEEL, "wheel", "tread", tread, "rubber", 0.012)
    rim = [(0.18, -0.13), (0.38, -0.16), (0.48, -0.22), (0.5, -0.17), (0.48, 0.19), (0.18, 0.13)]
    put(s, WHEEL, "wheel", "rim", bm_lathe(bmesh.new(), hub, rim, 32), "steel")
    face = -HUB_X - 0.17
    put(s, WHEEL, "wheel", "spindle", bm_cylinder((-HUB_X + 0.17, HUB, FRONT_Z), "x", 0.19, 0.42, segments=16),
        "steel", 0.01)
    put(s, WHEEL, "wheel", "hub", bm_cylinder((face - 0.01, HUB, FRONT_Z), "x", 0.19, 0.14, segments=16), "track",
        0.012)
    put(s, WHEEL, "wheel", "cap", bm_cylinder((face - 0.1, HUB, FRONT_Z), "x", 0.07, 0.07, segments=8), "accent",
        0.008)
    ring_profile = [(0.53, -0.236), (0.62, -0.232), (0.62, -0.212), (0.53, -0.216)]
    put(s, WHEEL, "wheel", "wall_ring", bm_lathe(bmesh.new(), hub, ring_profile, 40), "paint", solid=False)
    put(s, WHEEL, "wheel", "hub_boss", bm_cylinder((face - 0.13, HUB, FRONT_Z), "x", 0.11, 0.12, segments=10),
        "steel", 0.012)
    studs(s, WHEEL, "wheel", "lugs", [(-HUB_X - 0.14, HUB + 0.27 * math.cos(math.pi * k / 4),
                                       FRONT_Z + 0.27 * math.sin(math.pi * k / 4)) for k in range(8)], "x", 0.03)


# --- Frame, axles and sides -------------------------------------------------------

def build_frame(s):
    rails = bmesh.new()
    for x in (-1, 1):
        for z0, z1 in ((-2.5, -0.506), (0.506, 2.4)):
            span(rails, x * 0.28, x * 0.5, 0.68, 0.9, z0, z1)
    put(s, HULL, "frame", "rails", rails, "track", 0.025)
    cross = bmesh.new()
    for z in (-2.42, -1.15, 0.75, 2.3):
        span(cross, -0.3, 0.3, 0.7, 0.88, z - 0.07, z + 0.07)
    put(s, HULL, "frame", "crossmembers", cross, "track", 0.018)
    sills = bmesh.new()
    for x in (-1, 1):
        span(sills, x * 0.503, x * 0.57, 0.52, 0.7, -0.9, 0.9)
    put(s, HULL, "frame", "sills", sills, "track", 0.02)

    for name, z in (("front", FRONT_Z), ("rear", REAR_Z)):
        put(s, HULL, f"axle_{name}", f"axle_{name}", bm_cylinder((0.0, HUB, z), "x", 0.07, 2.08, segments=10),
            "steel")
        put(s, HULL, f"axle_{name}", f"diff_{name}", bm_cylinder((0.0, HUB, z), "z", 0.2, 0.28, segments=18),
            "track", 0.035)
        arms, dampers, springs = bmesh.new(), bmesh.new(), bmesh.new()
        for x in (-1, 1):
            for dz in (-0.36, 0.36):
                bm_tube(arms, (x * 0.42, 0.72, z + dz), (x * 0.55, HUB, z), 0.035, segments=8)
            low, high = (x * 0.52, HUB + 0.02, z), (x * 0.44, 1.3, z + 0.16)
            bm_tube(dampers, low, high, 0.032, segments=10)
            coil(springs, low, high, 0.068, 0.016, turns=6)
            span(dampers, x * 0.34, x * 0.5, 0.88, 1.34, z + 0.1, z + 0.22)
        put(s, HULL, f"axle_{name}", f"arms_{name}", arms, "steel", solid=False)
        put(s, HULL, f"axle_{name}", f"dampers_{name}", dampers, "track", solid=False)
        put(s, HULL, f"axle_{name}", f"springs_{name}", springs, "accent", solid=False)

    # Lower body: grey armour over the core's flanks, a red box hanging on each.
    walls, boxes, dots = bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        bm_prism([(-0.82, 0.86), (1.3, 0.86), (1.3, 1.5), (-0.82, 1.5)], "x", min(x * 0.52, x * 0.94),
                 max(x * 0.52, x * 0.94), bm=walls)
        span(walls, x * 0.36, x * 0.57, 0.86, 1.5, -1.2, -0.8)
        span(boxes, x * 0.9, x * 1.12, 0.52, 1.04, -0.3, 0.8)
        dots += [(x * 1.126, y, z) for y in (0.62, 0.94) for z in (-0.2, 0.08, 0.36, 0.7)]
        dots += [(x * 0.946, 1.4, z) for z in (-0.68, -0.34, 0.0, 0.34, 0.68, 1.12)]
    put(s, HULL, "sides", "lower_walls", walls, "steel", 0.05)
    put(s, HULL, "sides", "side_boxes", boxes, "paint", 0.04)
    studs(s, HULL, "sides", "side_studs", dots, "x")
    vents = bmesh.new()
    for x in (-1, 1):
        for k in range(5):
            z = -0.7 + 0.13 * k
            span(vents, x * 0.93, x * 0.955, 1.08, 1.32, z - 0.025, z + 0.025)
    put(s, HULL, "sides", "vents", vents, "rubber", 0.006)


# --- The head: horned upper jaw, open mouth, lower jaw and neck -------------------

def fang(bm, root, tip, radius):
    return bm_tube(bm, root, tip, radius, segments=6, radius_end=0.004)


def build_head(s):
    skull = [(-2.98, 1.96), (-2.92, 2.2), (-2.38, 2.36), (-2.08, 2.66), (-1.66, 2.62), (-1.5, 2.14),
             (-1.72, 1.88), (-2.9, 1.86)]
    put(s, HULL, "head", "skull", bm_prism(skull, "x", -0.46, 0.46), "paint", 0.05)
    brow, cheeks, sockets, eyes, dots = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        lo, hi = min(x * 0.44, x * 0.52), max(x * 0.44, x * 0.52)
        bm_prism([(-2.46, 2.36), (-2.1, 2.62), (-1.66, 2.58), (-1.7, 2.46), (-2.36, 2.3)], "x", lo, hi, bm=brow)
        bm_prism([(-2.0, 1.9), (-1.56, 1.92), (-1.5, 2.2), (-1.86, 2.3)], "x", lo, hi, bm=cheeks)
        socket = [(-2.5, 2.2), (-2.04, 2.42), (-1.94, 2.22), (-2.36, 2.12)]
        bm_prism(socket, "x", min(x * 0.455, x * 0.472), max(x * 0.455, x * 0.472), bm=sockets)
        bm_cylinder((x * 0.472, 2.25, -2.18), "x", 0.045, 0.02, segments=10, bm=eyes)
        dots += [(x * 0.466, y, z) for y, z in ((1.96, -2.78), (1.96, -2.5), (1.96, -2.22), (2.14, -2.78))]
    put(s, HULL, "head", "brow", brow, "paint", 0.025)
    put(s, HULL, "head", "cheeks", cheeks, "steel", 0.025)
    put(s, HULL, "head", "eye_sockets", sockets, "rubber", 0.006)
    put(s, HULL, "head", "eye_lamps", eyes, "lamp", solid=False)
    studs(s, HULL, "head", "head_studs", dots, "x")
    plate = [(-2.86, 2.19), (-2.4, 2.33), (-2.4, 2.39), (-2.86, 2.25)]
    put(s, HULL, "head", "snout_plate", bm_prism(plate, "x", -0.24, 0.24), "steel", 0.015)
    horns = bmesh.new()
    for x in (-1, 1):
        stations = [(x * 0.34, 2.56, -1.9), (x * 0.45, 2.8, -1.96), (x * 0.5, 2.96, -2.12),
                    (x * 0.49, 3.04, -2.34)]
        for k, radius in enumerate((0.11, 0.075, 0.042)):
            bm_tube(horns, stations[k], stations[k + 1], radius, segments=8,
                    radius_end=(0.075, 0.042, 0.004)[k])
    put(s, HULL, "head", "horns", horns, "steel", solid=False)
    teeth = bmesh.new()
    for x in (-1, 1):
        for k, length in enumerate((0.42, 0.22, 0.3, 0.18, 0.24, 0.14)):
            z = -2.86 + 0.17 * k
            fang(teeth, (x * 0.4, 1.9, z), (x * 0.41, 1.9 - length, z - 0.03), 0.062)
        fang(teeth, (x * 0.14, 1.9, -2.88), (x * 0.14, 1.66, -2.93), 0.055)
    put(s, HULL, "head", "upper_fangs", teeth, "panel")

    jaw = [(-2.8, 1.02), (-2.92, 1.3), (-2.72, 1.4), (-1.95, 1.4), (-1.62, 1.66), (-1.46, 1.24), (-1.9, 0.96)]
    put(s, HULL, "jaw", "jaw", bm_prism(jaw, "x", -0.44, 0.44), "steel", 0.045)
    guards, lower = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        lo, hi = min(x * 0.43, x * 0.5), max(x * 0.43, x * 0.5)
        bm_prism([(-2.74, 1.06), (-2.82, 1.28), (-2.28, 1.32), (-2.0, 1.02)], "x", lo, hi, bm=guards)
        for k, length in enumerate((0.34, 0.16, 0.24, 0.14, 0.2)):
            z = -2.76 + 0.17 * k
            fang(lower, (x * 0.36, 1.38, z), (x * 0.37, 1.38 + length, z), 0.055)
        fang(lower, (x * 0.13, 1.36, -2.82), (x * 0.13, 1.6, -2.86), 0.05)
    put(s, HULL, "jaw", "jaw_guards", guards, "track", 0.02)
    put(s, HULL, "jaw", "lower_fangs", lower, "panel")
    throat = box(bmesh.new(), (-0.3, 1.34, -1.9), (0.3, 1.94, -1.55))
    put(s, HULL, "jaw", "throat", throat, "rubber", 0.03)

    hinge = bm_cylinder((0.0, 1.66, -1.6), "x", 0.17, 1.04, segments=16)
    put(s, HULL, "neck", "hinge", hinge, "track", 0.02)
    caps = both(lambda x, bm: bm_cylinder((x * 0.54, 1.66, -1.6), "x", 0.09, 0.05, segments=8, bm=bm))
    put(s, HULL, "neck", "hinge_caps", caps, "accent", 0.008)
    neck = [(-1.68, 1.1), (-1.01, 0.92), (-1.01, 1.86), (-1.36, 2.0), (-1.68, 1.9)]
    put(s, HULL, "neck", "neck", bm_prism(neck, "x", -0.34, 0.34), "track", 0.04)
    chest = [(-1.56, 1.06), (-1.01, 0.92), (-1.01, 1.6), (-1.36, 1.62)]
    pads = bmesh.new()
    for x in (-1, 1):
        bm_prism(chest, "x", min(x * 0.32, x * 0.5), max(x * 0.32, x * 0.5), bm=pads)
    put(s, HULL, "neck", "shoulder_plates", pads, "paint", 0.04)
    rods, sleeves = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        low, high = (x * 0.56, 1.12, -2.2), (x * 0.54, 1.66, -1.6)
        bm_tube(rods, low, high, 0.038, segments=8)
        bm_tube(sleeves, high, (x * 0.5, 1.32, -1.0), 0.07, segments=10)
        bm_tube(rods, (x * 0.44, 1.12, -2.2), low, 0.045, segments=8)
    put(s, HULL, "neck", "jaw_rods", rods, "steel", solid=False)
    put(s, HULL, "neck", "jaw_rams", sleeves, "steel")


# --- The engine and tail -------------------------------------------------------

def build_engine(s):
    put(s, HULL, "engine", "firewall", box(bmesh.new(), (-0.5, 0.86, 0.9), (0.5, 1.497, 1.02)), "paint", 0.025)
    put(s, HULL, "engine", "block", box(bmesh.new(), (-0.34, 0.84, 1.0), (0.34, 1.34, 2.1)), "track", 0.05)
    heads, fins = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        bm_prism([(x * 0.14, 1.28), (x * 0.4, 1.18), (x * 0.52, 1.42), (x * 0.26, 1.52)], "z", 1.1, 2.0, bm=heads)
        for k in range(7):
            z = 1.18 + 0.12 * k
            span(fins, x * 0.2, x * 0.5, 1.36, 1.5, z - 0.02, z + 0.02)
    put(s, HULL, "engine", "cylinder_heads", heads, "steel", 0.025)
    put(s, HULL, "engine", "cooling_fins", fins, "steel", solid=False)
    put(s, HULL, "engine", "intake", box(bmesh.new(), (-0.17, 1.32, 1.3), (0.17, 1.64, 1.8)), "steel", 0.05)
    throats = bmesh.new()
    for x in (-0.09, 0.09):
        for z in (1.42, 1.68):
            bm_cylinder((x, 1.72, z), "y", 0.07, 0.2, segments=14, bm=throats)
    put(s, HULL, "engine", "throats", throats, "accent", 0.008)
    pipes, stacks, tips = bmesh.new(), bmesh.new(), bmesh.new()
    for x in (-1, 1):
        for k, z in enumerate((1.3, 1.6)):
            bm_pipe(pipes, [(x * 0.4, 1.22, z), (x * 0.56, 1.02, z + 0.1), (x * 0.5, 1.02, 2.2)], 0.05,
                    segments=10, bend=0.12)
        bm_pipe(stacks, [(x * 0.5, 1.02, 2.14), (x * 0.4, 1.2, 2.34), (x * 0.4, 2.36, 2.34)], 0.075, segments=12,
                bend=0.16)
        bm_cylinder((x * 0.4, 2.36, 2.34), "y", 0.095, 0.1, segments=14, bm=tips)
        for y in (1.5, 1.64, 1.78):
            bm_cylinder((x * 0.4, y, 2.34), "y", 0.1, 0.035, segments=14, bm=tips)
    put(s, HULL, "exhaust", "headers", pipes, "steel", solid=False)
    put(s, HULL, "exhaust", "stacks", stacks, "steel")
    put(s, HULL, "exhaust", "stack_rings", tips, "track", 0.006)
    bins, straps, drums, rings, dots = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        bm_prism([(1.28, 1.0), (2.46, 1.0), (2.46, 1.56), (2.2, 1.74), (1.28, 1.74)], "x", min(x * 0.5, x * 0.95),
                 max(x * 0.5, x * 0.95), bm=bins)
        span(straps, x * 0.45, x * 0.52, 0.9, 1.2, 1.5, 1.64)
        bm_cylinder((x * 0.72, 1.95, 1.99), "z", 0.22, 0.88, segments=14, bm=drums)
        for z in (1.66, 2.22):
            bm_cylinder((x * 0.72, 1.95, z), "z", 0.235, 0.07, segments=14, bm=rings)
        dots += [(x * 0.956, y, z) for y in (1.1, 1.6) for z in (1.4, 1.75, 2.1)]
    put(s, HULL, "rear", "bins", bins, "paint", 0.05)
    put(s, HULL, "rear", "bin_straps", straps, "track", 0.01)
    put(s, HULL, "rear", "drums", drums, "steel", 0.03)
    put(s, HULL, "rear", "drum_rings", rings, "track", 0.006)
    studs(s, HULL, "rear", "bin_studs", dots, "x")
    deck = [(1.51, 1.66), (2.24, 1.66), (2.24, 1.82), (1.51, 2.02)]
    put(s, HULL, "rear", "deck", bm_prism(deck, "x", -0.3, 0.3), "steel", 0.035)
    slots = bmesh.new()
    for k in range(4):
        z = 1.62 + 0.14 * k
        span(slots, -0.2, 0.2, 1.8, 2.02 - 0.038 * k, z - 0.025, z + 0.025)
    put(s, HULL, "rear", "deck_slots", slots, "rubber", 0.006)
    put(s, HULL, "spare", "spare_mount", box(bmesh.new(), (-0.2, 1.2, 2.44), (0.2, 1.8, 2.66)), "track", 0.03)
    put(s, HULL, "spare", "spare_tyre", bm_cylinder((0.0, 1.66, 2.76), "z", 0.5, 0.26, segments=20), "rubber", 0.08)
    put(s, HULL, "spare", "spare_rim", bm_cylinder((0.0, 1.66, 2.9), "z", 0.27, 0.06, segments=12), "steel", 0.012)
    put(s, HULL, "spare", "spare_nut", bm_cylinder((0.0, 1.66, 2.95), "z", 0.08, 0.06, segments=6), "accent", 0.008)
    put(s, HULL, "tail", "tail_box", box(bmesh.new(), (-0.62, 0.66, 2.3), (0.62, 1.24, 2.62)), "paint", 0.04)
    slats = bmesh.new()
    for k in range(9):
        x = -0.44 + 0.11 * k
        span(slats, x - 0.025, x + 0.025, 0.78, 1.14, 2.61, 2.64)
    put(s, HULL, "tail", "tail_grille", slats, "rubber", 0.006)
    put(s, HULL, "tail", "tail_lamps", both(lambda x, bm: span(bm, x * 0.5, x * 0.6, 1.04, 1.14, 2.6, 2.65)),
        "lamp", solid=False)
    put(s, HULL, "tail", "aerial", bm_tube(bmesh.new(), (0.54, 1.2, 2.46), (0.6, 2.1, 2.6), 0.016, segments=6),
        "track", solid=False)


# --- The armoured cab -------------------------------------------------------------

def build_cage(s):
    shell = [(-0.82, 1.502), (1.0, 1.502), (1.0, 2.14), (0.62, 2.45), (-0.62, 2.45), (-0.82, 2.24)]
    put(s, CAGE, "cab", "shell", bm_prism(shell, "x", -0.92, 0.92), "steel", 0.04)
    haunches = bmesh.new()
    for x in (-1, 1):
        bm_prism([(0.98, 1.502), (1.5, 1.502), (1.5, 1.74), (0.98, 2.16)], "x", min(x * 0.54, x * 0.92),
                 max(x * 0.54, x * 0.92), bm=haunches)
    put(s, CAGE, "cab", "haunches", haunches, "steel", 0.04)
    nose = [(-1.2, 1.502), (-0.78, 1.502), (-0.78, 2.28), (-1.2, 1.96)]
    put(s, CAGE, "cab", "nose", bm_prism(nose, "x", -0.56, 0.56), "steel", 0.04)
    put(s, CAGE, "cab", "roof", box(bmesh.new(), (-0.74, 2.42, -0.58), (0.74, ROOF, 0.6)), "track", 0.012)
    plates, front, dots, glass, frames = bmesh.new(), bmesh.new(), [], bmesh.new(), bmesh.new()
    for x in (-1, 1):
        lo, hi = min(x * 0.91, x * 0.99), max(x * 0.91, x * 0.99)
        bm_prism([(-0.56, 2.42), (0.02, 2.42), (0.02, 1.62), (-0.42, 1.62)], "x", lo, hi, bm=plates)
        bm_prism([(0.07, 2.42), (0.62, 2.42), (1.46, 1.74), (1.46, 1.62), (0.07, 1.62)], "x", lo, hi, bm=plates)
        bm_prism([(-0.8, 2.18), (-0.63, 2.38), (-0.6, 1.9), (-0.8, 1.9)], "x", lo, hi, bm=front)
        bm_prism([(-0.76, 2.12), (-0.65, 2.25), (-0.63, 1.96), (-0.76, 1.96)], "x", min(x * 0.985, x * 1.002),
                 max(x * 0.985, x * 1.002), bm=glass)
        dots += [(x * 0.998, y, z) for y, z in ((2.34, -0.46), (2.34, -0.06), (1.7, -0.36), (1.7, -0.06),
                                                (2.34, 0.16), (2.34, 0.56), (1.7, 0.16), (1.7, 1.3),
                                                (2.06, 0.9))]
        for k in range(4):
            z = 0.36 + 0.14 * k
            span(frames, x * 0.98, x * 1.002, 1.74, 1.98, z - 0.026, z + 0.026)
    put(s, CAGE, "cab", "side_plates", plates, "paint", 0.022)
    put(s, CAGE, "cab", "front_plates", front, "paint", 0.022)
    put(s, CAGE, "cab", "windows", glass, "glass", solid=False)
    put(s, CAGE, "cab", "louvres", frames, "rubber", 0.006)
    studs(s, CAGE, "cab", "plate_studs", dots, "x")
    lamps = both(lambda x, bm: bm_cylinder((x * 0.42, 2.4, -0.68), "z", 0.085, 0.14, segments=14, bm=bm))
    put(s, CAGE, "cab", "lamp_cans", lamps, "track", 0.012)
    lenses = both(lambda x, bm: bm_cylinder((x * 0.42, 2.4, -0.755), "z", 0.062, 0.02, segments=14, bm=bm))
    put(s, CAGE, "cab", "lamp_lenses", lenses, "lamp", solid=False)


# --- The saw arm ------------------------------------------------------------------

def build_saw(s):
    # Foot and upper segment, left of the arm's centre line.
    put(s, BOOM, "foot", "drum", bm_cylinder((FOOT[0], ROOF + 0.09, FOOT[2]), "y", 0.24, 0.18, segments=20),
        "track", 0.025)
    put(s, BOOM, "foot", "yoke", box(bmesh.new(), (-0.2, 2.66, 0.11), (-0.02, 2.96, 0.39)), "steel", 0.03)
    upper = bm_tube(bmesh.new(), (-0.12, SHOULDER[1], SHOULDER[2]), (-0.12, ELBOW[1], ELBOW[2]), 0.11,
                    segments=8)
    put(s, BOOM, "upper", "upper_arm", upper, "paint", 0.015)
    put(s, BOOM, "upper", "pins", bm_cylinder((-0.102, ELBOW[1], ELBOW[2]), "x", 0.14, 0.2, segments=12),
        "track", 0.015)
    put(s, BOOM, "upper", "shoulder_pin", bm_cylinder((-0.12, SHOULDER[1], SHOULDER[2]), "x", 0.15, 0.22,
                                                      segments=12), "track", 0.015)
    ram = bm_tube(bmesh.new(), (-0.12, 2.62, -0.02), (-0.12, 3.02, -0.32), 0.07, segments=10)
    put(s, BOOM, "ram", "ram_barrel", ram, "steel", 0.008)
    rod = bm_tube(bmesh.new(), (-0.12, 3.02, -0.32), (-0.12, 3.36, -0.55), 0.04, segments=8)
    put(s, BOOM, "ram", "ram_rod", rod, "accent")
    seat = box(bmesh.new(), (-0.2, 2.58, -0.08), (-0.04, 2.7, 0.14))
    put(s, BOOM, "ram", "ram_seat", seat, "track", 0.012)

    # Forearm and guard, right of the centre line.
    fore = bm_tube(bmesh.new(), (0.13, ELBOW[1], ELBOW[2]), (0.13, BLADE[1], BLADE[2]), 0.085, segments=8)
    put(s, FORE, "forearm", "forearm", fore, "paint", 0.012)
    put(s, FORE, "forearm", "elbow_pin", bm_cylinder((0.102, ELBOW[1], ELBOW[2]), "x", 0.12, 0.2, segments=12),
        "steel", 0.012)
    put(s, FORE, "forearm", "hub", bm_cylinder((0.102, BLADE[1], BLADE[2]), "x", 0.15, 0.2, segments=14),
        "track", 0.015)
    motor = box(bmesh.new(), (0.16, 3.54, 1.78), (0.36, 3.82, 2.16))
    put(s, FORE, "forearm", "motor", motor, "track", 0.035)
    hose = bm_pipe(bmesh.new(), [(0.2, 3.86, -1.14), (0.26, 4.02, -0.2), (0.26, 3.8, 1.82)], 0.028,
                   segments=8, bend=0.3)
    put(s, FORE, "forearm", "hose", hose, "rubber", solid=False)
    guard = bmesh.new()
    steps = 8
    for k in range(steps):
        a0, a1 = (math.radians(90 + 180 * i / steps) for i in (k, k + 1))
        quad = [(BLADE[2] + r * math.sin(a), BLADE[1] + r * math.cos(a)) for r, a in
                ((0.36, a0), (0.58, a0), (0.58, a1), (0.36, a1))]
        # The half of the circle towards the elbow (smaller z).
        quad = [(2 * BLADE[2] - z if z > BLADE[2] + 1e-6 else z, y) for z, y in quad]
        bm_prism(quad, "x", 0.02, 0.075, bm=guard)
    put(s, FORE, "guard", "guard", guard, "steel", 0.012)
    for dy in (-0.44, 0.44):
        put(s, FORE, "guard", f"guard_stay_{'low' if dy < 0 else 'high'}",
            bm_tube(bmesh.new(), (0.06, BLADE[1], BLADE[2]), (0.05, BLADE[1] + dy, BLADE[2] - 0.12), 0.03,
                    segments=6), "steel")

    # The blade, teeth bare.
    teeth = 20
    outline = []
    for k in range(teeth):
        for turn, r in ((0.0, BLADE_RADIUS), (0.7, BLADE_RADIUS * 0.8)):
            a = 2 * math.pi * (k + turn) / teeth
            outline.append((BLADE[2] + r * math.sin(a), BLADE[1] + r * math.cos(a)))
    put(s, DISC, "blade", "blade", bm_prism(outline, "x", -0.11, -0.05), "panel", 0.006)
    put(s, DISC, "blade", "blade_hub", bm_cylinder((-0.072, BLADE[1], BLADE[2]), "x", 0.16, 0.14, segments=16),
        "track", 0.012)
    put(s, DISC, "blade", "blade_nut", bm_cylinder((-0.165, BLADE[1], BLADE[2]), "x", 0.065, 0.06, segments=6),
        "accent", 0.008)
    studs(s, DISC, "blade", "blade_bolts", [(-0.115, BLADE[1] + 0.25 * math.cos(math.pi * k / 3),
                                             BLADE[2] + 0.25 * math.sin(math.pi * k / 3)) for k in range(6)], "x")


# --- Finishes --------------------------------------------------------------------

# The blade's stripes stay yellow and black in all three.
FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.62, 0.56, 0.44), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.70, 0.50, 0.12), "marking": (0.66, 0.60, 0.48)}, 1.5),
    "l2-war": ({"paint": (0.34, 0.36, 0.38), "panel": (0.80, 0.74, 0.58), "steel": (0.40, 0.40, 0.41),
                "accent": (0.95, 0.72, 0.08), "marking": (0.86, 0.82, 0.70)}, 1.0),
    "l3-painted": ({"paint": (0.62, 0.12, 0.09), "panel": (0.93, 0.88, 0.72), "steel": (0.46, 0.46, 0.46),
                    "accent": (0.96, 0.74, 0.06), "marking": (0.92, 0.89, 0.78)}, 0.6),
}


def render_finishes(folder):
    folder = Path(folder).resolve()
    wear = dict(cel_preview.WEAR)
    for name, (colours, share) in FINISHES.items():
        cel_preview.PALETTE.update(colours)
        cel_preview.WEAR.clear()
        cel_preview.WEAR.update({slot: (min(1.0, r * share), min(1.0, c * share)) for slot, (r, c) in wear.items()})
        cel_preview.render_views(BLEND, folder, f"buggy-{name}", views=("front", "side", "three_quarter"))


# --- Ports, joints, volumes and placements ----------------------------------------

def declare_ports(s):
    s.port(CAGE, "roof", (-1, 4, 0), FOOT, (0, 1, 0), (0, 0, -1))
    s.port(HULL, "rear", (-1, 1, 4), (0.0, 0.85, 2.64), (0, 0, 1), (0, 1, 0))
    GROUPS[(CAGE, "mark_roof")] = box_corners((-0.19, ROOF, 0.06), (0.19, ROOF + 0.06, 0.44))
    GROUPS[(HULL, "mark_rear")] = box_corners((-0.19, 0.66, 2.64), (0.19, 1.04, 2.7))


def declare_joints(s):
    s.pivot(BOOM, FOOT, (0, 1, 0), -180, 180, parent=CAGE)
    s.pivot(FORE, ELBOW, (1, 0, 0), *ELBOW_RANGE, parent=BOOM)
    s.pivot(DISC, BLADE, (1, 0, 0), -180, 180, parent=FORE)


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
    s.keep_clear_cylinder(WHEEL, "spin_travel", (-HUB_X, HUB, FRONT_Z), (1, 0, 0), 1.08, 0.77)
    s.proxy(WHEEL, bm_cylinder((-HUB_X, HUB, FRONT_Z), "x", RADIUS, 2 * HALF_TYRE, segments=32))
    s.proxy(DISC, bm_box((-0.5, 3.0, 1.5), (0.0, 4.0, 3.0)))
    s.proxy(DISC, bm_box((-0.5, 4.0, 2.0), (0.0, 4.5, 3.0)))
    # The arm claims only the cells it runs through, so none stands empty.
    s.proxy(FORE, bm_box((0.0, 3.5, -1.5), (0.5, 4.0, 2.5)))
    s.proxy(FORE, bm_box((0.0, 3.0, 1.5), (0.5, 3.5, 2.5)))
    s.proxy(FORE, bm_box((0.0, 4.0, 2.0), (0.5, 4.5, 2.5)))
    for low, z in ((3.0, -0.5), (3.0, -1.0), (3.5, -1.0), (3.5, -1.5)):
        s.proxy(BOOM, bm_box((-0.5, low, z), (0.0, low + 0.5, z + 0.5)))
    s.proxy(CAGE, bm_box((-1.0, 1.5, -1.0), (1.0, 2.5, 1.0)))
    for x0 in (-1.0, 0.5):
        s.proxy(CAGE, bm_box((x0, 1.5, 1.0), (x0 + 0.5, 2.0, 1.5)))
    s.proxy(HULL, bm_box((-0.5, 1.5, 1.0), (0.5, 2.0, 1.5)))
    s.proxy(HULL, bm_box((-1.0, 0.5, -1.0), (1.0, 1.5, 1.0)))
    s.proxy(HULL, bm_box((-0.5, 0.5, -3.0), (0.5, 2.5, -2.5)))
    s.proxy(HULL, bm_box((-0.5, 1.0, -3.5), (0.5, 2.5, -3.0)))
    s.proxy(HULL, bm_box((-0.5, 0.5, -2.5), (0.5, 3.0, -1.5)))
    s.proxy(HULL, bm_box((-0.5, 0.5, -1.5), (0.5, 2.0, -1.0)))
    s.proxy(HULL, bm_box((-0.5, 0.5, 1.0), (0.5, 2.0, 2.5)))
    s.proxy(HULL, bm_box((-1.0, 1.0, 1.0), (1.0, 1.5, 2.5)))
    s.proxy(HULL, bm_box((-1.0, 1.5, 1.5), (1.0, 2.0, 2.5)))
    s.proxy(HULL, bm_box((-0.5, 2.0, 2.0), (0.5, 2.5, 2.5)))
    s.proxy(HULL, bm_box((-0.5, 1.0, 2.5), (0.5, 2.0, 3.0)))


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


PREVIEW_TARGET = (0.0, 1.8, -0.2)
PREVIEW_EYES = (("front_left", (-8.6, 4.6, -10.0)), ("rear_right", (8.6, 5.0, 10.0)), ("side", (-13.5, 2.2, 0.0)),
                ("front", (0.3, 2.6, -12.5)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("skull_buggy", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_frame(s)
    build_head(s)
    build_engine(s)
    build_cage(s)
    build_saw(s)
    declare_ports(s)
    declare_joints(s)
    declare_volumes(s)
    wheel_cell = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "buggy", [(WHEEL, wheel_cell)], PREVIEW_TARGET,
                       PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {t: 0.3 for t in ARM_TYPES})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
