"""Build the spiked coupe: a low wedge of a sports car on four off-road
wheels, with a toothed cage bumper, spiked fenders and wing, side pipes, a
caged cabin and a bar of lamps. An original design; no reference picture is
copied. The wheel is the turbine truck's.

  blender -b --factory-startup -P art/spiked_coupe/build_spiked_coupe.py
      builds the base through art/shared/base_pipeline.py;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops;
  ... -- --finishes=<folder>
      renders the three finishes of the built base into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - coupe_wheel: one wheel, drawn four times, the right ones turned half round;
  - coupe_hull: frame, axles, nose, sides, fenders, tail and wing (body);
  - coupe_cabin: the caged cabin and its lamps (body).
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
from base_pipeline import (BACKWARD, FORWARD, BaseBuild, bm_points, box_corners, find_cubes,  # noqa: E402
                           part_objects, run_main)
from cel_preview import render_preview  # noqa: E402
from motion_checks import mesh_of  # noqa: E402
from modelling import (bm_box, bm_cylinder, bm_lathe, bm_oriented_box, bm_pipe, bm_prism, bm_tube,  # noqa: E402
                       bolt_heads, box, godot)

MODELS = PROJECT / "game" / "data" / "models" / "spiked_coupe"
MODELS_RES = "res://data/models/spiked_coupe"
LAYOUT = HERE / "spiked_coupe_layout.json"
BLEND = HERE / "spiked_coupe.blend"

WHEEL, HULL, CABIN = "coupe_wheel", "coupe_hull", "coupe_cabin"
BUILD_ORDER = [WHEEL, CABIN, HULL]
BODY_TYPES = [HULL, CABIN]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-1, 0)]
CELL = 0.5

# The wheel is drawn at RADIUS round a hub that high, then brought to HUB_Y.
RADIUS, HALF_TYRE, HUB_Y = 0.85, 0.27, 0.5
HUB_X, FRONT_Z, REAR_Z = 1.25, -2.0, 2.0

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
    if type_id == WHEEL:
        shrink = HUB_Y / RADIUS
        for v in bm.verts:
            # A little narrower than the truck's: the body claims the cells inboard.
            v.co.x = -HUB_X + (v.co.x + HUB_X) * 0.91
            v.co.y = -FRONT_Z + (v.co.y + FRONT_Z) * shrink
            v.co.z = HUB_Y + (v.co.z - RADIUS) * shrink
    elif not group.startswith("axle_"):
        # The body is drawn half a metre higher than it stands, its cabin and
        # wing taller than they are.
        for v in bm.verts:
            v.co.z = v.co.z - 0.5 if v.co.z <= 2.0 else 1.5 + (v.co.z - 2.0) * 0.72
    GROUPS.setdefault((type_id, group), []).extend(tuple(godot(v.co)) for v in bm.verts)
    s.part(type_id, name, bm, slot, bevel, solid)


def both(make):
    bm = bmesh.new()
    for side in (-1, 1):
        make(side, bm)
    return bm


def span(bm, x0, x1, y0, y1, z0, z1):
    return box(bm, (min(x0, x1), y0, z0), (max(x0, x1), y1, z1))


def studs(s, type_id, group, name, points, axis, radius=0.028):
    put(s, type_id, group, name, bolt_heads(bmesh.new(), points, axis, radius, 0.022), "steel", solid=False)


def chain(bm, a, b_, sag, links=10, radius=0.015):
    """A hanging chain from a to b_: one small ring per link, turned in turn."""
    a, b_ = Vector(a), Vector(b_)
    points = [a.lerp(b_, k / links) - Vector((0.0, sag * 4 * (k / links) * (1 - k / links), 0.0))
              for k in range(links + 1)]
    for k, (p, q) in enumerate(zip(points, points[1:])):
        along = (q - p).normalized()
        side = along.orthogonal().normalized()
        if k % 2:
            side = along.cross(side)
        ring = [p - along * 0.012 + side * 0.028, q + along * 0.012 + side * 0.028,
                q + along * 0.012 - side * 0.028, p - along * 0.012 - side * 0.028]
        for i in range(4):
            bm_tube(bm, tuple(ring[i]), tuple(ring[(i + 1) % 4]), radius, segments=5)
    return bm


# --- The wheel (the front left one) --------------------------------------------

def build_wheel(s):
    hub = (-HUB_X, RADIUS, FRONT_Z)
    tyre = [(0.6, -0.24), (0.7, -0.27), (0.76, -0.24), (0.79, -0.18), (0.79, 0.18), (0.76, 0.24), (0.7, 0.27),
            (0.6, 0.24)]
    put(s, WHEEL, "wheel", "tyre", bm_lathe(bmesh.new(), hub, tyre, 36), "rubber")
    tread = bmesh.new()
    for k in range(18):
        a = 2 * math.pi * k / 18
        for side in (-1, 1):
            b_ = a + side * math.pi / 36
            radial = Vector((0.0, math.cos(b_), math.sin(b_)))
            around = Vector((0.0, -math.sin(b_), math.cos(b_)))
            across = (Vector((1.0, 0.0, 0.0)) + around * side * 0.45).normalized()
            centre = Vector(hub) + radial * 0.805 + Vector((side * 0.135, 0.0, 0.0))
            bm_oriented_box(tread, centre, (across * 0.135, around * 0.055, radial * 0.042))
    put(s, WHEEL, "wheel", "tread", tread, "rubber", 0.012)
    rim = [(0.2, -0.16), (0.5, -0.2), (0.61, -0.25), (0.63, -0.2), (0.61, 0.2), (0.2, 0.16)]
    put(s, WHEEL, "wheel", "rim", bm_lathe(bmesh.new(), hub, rim, 32), "steel")
    face = -HUB_X - 0.2
    put(s, WHEEL, "wheel", "spindle", bm_cylinder((-HUB_X + 0.01, RADIUS, FRONT_Z), "x", 0.21, 0.22, segments=16),
        "steel", 0.01)
    put(s, WHEEL, "wheel", "hub", bm_cylinder((face - 0.01, RADIUS, FRONT_Z), "x", 0.215, 0.2, segments=16), "track",
        0.015)
    put(s, WHEEL, "wheel", "cap", bm_cylinder((face - 0.13, RADIUS, FRONT_Z), "x", 0.085, 0.08, segments=8), "accent",
        0.008)
    studs(s, WHEEL, "wheel", "lugs", [(-HUB_X - 0.17, RADIUS + 0.28 * math.cos(math.pi * k / 4),
                                       FRONT_Z + 0.28 * math.sin(math.pi * k / 4)) for k in range(8)], "x", 0.035)


# --- The chassis and body --------------------------------------------------------

def build_hull(s):
    rails = bmesh.new()
    for x in (-1, 1):
        for z0, z1 in ((-3.0, -0.506), (0.506, 2.9)):
            span(rails, x * 0.28, x * 0.5, 1.2, 1.55, z0, z1)
    put(s, HULL, "frame", "rails", rails, "track", 0.025)
    cross = bmesh.new()
    for z in (-2.9, -0.8, 0.8, 2.8):
        span(cross, -0.3, 0.3, 1.24, 1.5, z - 0.08, z + 0.08)
    put(s, HULL, "frame", "crossmembers", cross, "track", 0.02)
    put(s, HULL, "frame", "tub", both(lambda x, bm: span(bm, x * 0.503, x * 0.94, 1.001, 1.998, -0.6, 0.6)), "paint",
        0.05)
    put(s, HULL, "frame", "belly", box(bmesh.new(), (-0.52, 1.001, -0.55), (0.52, 1.06, 0.55)), "steel", 0.015)
    for name, z in (("front", FRONT_Z), ("rear", REAR_Z)):
        put(s, HULL, f"axle_{name}", f"axle_{name}", bm_cylinder((0.0, HUB_Y, z), "x", 0.08, 2.29, segments=14),
            "steel")
        put(s, HULL, f"axle_{name}", f"diff_{name}", bm_cylinder((0.0, HUB_Y, z), "z", 0.27, 0.3, segments=18),
            "track", 0.04)
        for x in (-0.4, 0.4):
            parts = box(bmesh.new(), (x - 0.09, HUB_Y - 0.05, z), (x + 0.09, HUB_Y + 0.05, z + 0.28))
            bm_tube(parts, (x, HUB_Y, z + 0.2), (x, 0.82, z + 0.2), 0.05, segments=10)
            for k in range(6):
                bm_cylinder((x, HUB_Y + 0.09 + 0.036 * k, z + 0.2), "y", 0.1, 0.018, segments=14, bm=parts)
            put(s, HULL, f"axle_{name}", f"spring_{name}_{int(x > 0)}", parts, "accent", solid=False)

    # Doors and sills between the wheels.
    doors, inset, dots = bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        span(doors, x * 0.93, x * 0.985, 1.04, 1.998, -1.1, 0.9)
        span(inset, x * 0.975, x * 0.998, 1.2, 1.72, -0.86, 0.3)
        dots += [(x * 0.992, y, z) for y in (1.12, 1.9) for z in (-1.0, -0.6, -0.2, 0.2, 0.6, 0.82)]
    put(s, HULL, "sides", "doors", doors, "paint", 0.02)
    put(s, HULL, "sides", "door_plates", inset, "panel", 0.01)
    studs(s, HULL, "sides", "door_studs", dots, "x")
    checker(s, HULL, "sides", "door_check", 0.996, 1.76, -0.86, 11, 0.1)
    put(s, HULL, "sides", "handles", both(lambda x, bm: span(bm, x * 0.99, x * 1.02, 1.5, 1.56, 0.45, 0.68)), "steel",
        0.008)
    pipes, flanges = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        for y, dx in ((0.95, 1.1), (1.14, 1.04)):
            bm_pipe(pipes, [(x * 0.62, y, -1.12), (x * dx, y, -0.92), (x * dx, y, 0.7), (x * dx, y, 0.9)], 0.08,
                    segments=12, bend=0.1)
            bm_cylinder((x * dx, y, 0.86), "z", 0.1, 0.09, segments=12, bm=flanges)
        for z in (-0.5, 0.35):
            span(flanges, x * 0.93, x * 1.1, 0.92, 1.18, z - 0.04, z + 0.04)
    put(s, HULL, "pipes", "side_pipes", pipes, "steel", solid=False)
    put(s, HULL, "pipes", "pipe_flanges", flanges, "track", 0.008)

    # The wedge nose, narrow under the steering wheels, wide above them.
    keel = [(-3.1, 1.02), (-2.7, 0.94), (-1.12, 1.0), (-1.12, 1.718), (-3.1, 1.5)]
    put(s, HULL, "nose", "keel", bm_prism(keel, "x", -0.55, 0.55), "paint", 0.04)
    bonnet = [(-3.42, 1.48), (-0.62, 1.72), (-0.62, 1.998), (-1.3, 1.998), (-3.42, 1.58)]
    put(s, HULL, "nose", "bonnet", bm_prism(bonnet, "x", -0.985, 0.985), "paint", 0.05)
    put(s, HULL, "nose", "bay", both(lambda x, bm: span(bm, x * 0.5, x * 0.95, 1.5, 1.74, -1.14, -0.6)), "paint",
        0.02)
    scoop = [(-2.35, 1.74), (-1.35, 1.94), (-1.35, 2.14), (-1.6, 2.16), (-2.35, 1.88)]
    put(s, HULL, "nose", "scoop", bm_prism(scoop, "x", -0.38, 0.38), "track", 0.035)
    slots = bmesh.new()
    for k in range(5):
        x = -0.28 + 0.14 * k
        span(slots, x - 0.04, x + 0.04, 1.77, 1.87, -2.37, -2.33)
    put(s, HULL, "nose", "scoop_slots", slots, "steel", 0.008)
    vents = bmesh.new()
    for x in (-1, 1):
        for k in range(4):
            z = -2.3 + 0.24 * k
            y = 1.58 + (z + 3.42) * 0.197
            span(vents, x * 0.52, x * 0.84, y - 0.03, y + 0.025, z - 0.04, z + 0.04)
    put(s, HULL, "nose", "bonnet_vents", vents, "rubber", 0.008)
    studs(s, HULL, "nose", "bonnet_studs", [(x * 0.92, 1.586 + (z + 3.42) * 0.197, z) for x in (-1, 1)
                                            for z in (-3.0, -2.55, -2.1, -1.65)], "y", 0.032)

    # The bumper: a cage bar with a row of teeth, lamps behind it.
    put(s, HULL, "bumper", "beam", box(bmesh.new(), (-1.28, 1.0, -3.36), (1.28, 1.24, -3.08)), "track", 0.04)
    teeth = bmesh.new()
    for k in range(9):
        x = -1.16 + 0.29 * k
        bm_tube(teeth, (x, 1.08, -3.34), (x, 0.66, -3.66), 0.1, segments=6, radius_end=0.008)
    put(s, HULL, "bumper", "teeth", teeth, "panel", 0.006)
    cage = bmesh.new()
    for y in (1.3, 1.46):
        bm_pipe(cage, [(-1.24, y, -3.1), (-1.0, y, -3.42), (1.0, y, -3.42), (1.24, y, -3.1)], 0.045, segments=10,
                bend=0.08)
    for x in (-0.9, -0.3, 0.3, 0.9):
        bm_tube(cage, (x, 1.14, -3.34), (x, 1.46, -3.43), 0.04, segments=8)
    put(s, HULL, "bumper", "cage", cage, "steel")
    pods = both(lambda x, bm: span(bm, x * 0.56, x * 0.96, 1.2, 1.5, -3.28, -3.02))
    put(s, HULL, "bumper", "lamp_pods", pods, "track", 0.04)
    put(s, HULL, "bumper", "lamps", both(lambda x, bm: bm_cylinder((x * 0.76, 1.36, -3.3), "z", 0.1, 0.05,
                                                                    segments=18, bm=bm)), "lamp", solid=False)

    # Fenders: plates and flares over each wheel, with spikes.
    for name, z in (("front", FRONT_Z), ("rear", REAR_Z)):
        fender = [(z - 0.82, 1.74), (z + 0.82, 1.74), (z + 0.56, 1.97), (z - 0.56, 1.97)]
        plates = bm_prism(fender, "x", 0.97, 1.44)
        bm_prism(fender, "x", -1.44, -0.97, bm=plates)
        put(s, HULL, f"fender_{name}", f"fender_{name}", plates, "panel", 0.03)
        lips = both(lambda x, bm: span(bm, x * 1.43, x * 1.49, 1.72, 1.86, z - 0.8, z + 0.8))
        put(s, HULL, f"fender_{name}", f"flare_{name}", lips, "track", 0.02)
        studs(s, HULL, f"fender_{name}", f"flare_studs_{name}",
              [(x * 1.497, 1.79, z + dz) for x in (-1, 1) for dz in (-0.6, -0.2, 0.2, 0.6)], "x", 0.036)
        spikes = bmesh.new()
        for x in (-1, 1):
            for dz in (-0.34, 0.0, 0.34):
                bm_tube(spikes, (x * 1.26, 1.94, z + dz), (x * 1.44, 2.3, z + dz), 0.07, segments=8,
                        radius_end=0.007)
        put(s, HULL, f"fender_{name}", f"spikes_{name}", spikes, "steel", solid=False)

    # The tail: a narrow keel, a wide deck, pipes and the spiked wing.
    tail = [(0.94, 1.0), (2.5, 0.95), (3.0, 1.2), (3.0, 1.718), (0.94, 1.718)]
    put(s, HULL, "tail", "tail_keel", bm_prism(tail, "x", -0.58, 0.58), "paint", 0.04)
    deck = [(0.62, 1.72), (3.0, 1.72), (3.0, 1.9), (2.5, 1.998), (0.62, 1.998)]
    put(s, HULL, "tail", "deck", bm_prism(deck, "x", -0.985, 0.985), "paint", 0.05)
    put(s, HULL, "tail", "rear_bay", both(lambda x, bm: span(bm, x * 0.5, x * 0.95, 1.5, 1.74, 0.6, 1.0)), "paint",
        0.02)
    louvres = bmesh.new()
    for k in range(3):
        z = 2.12 + 0.18 * k
        span(louvres, -0.6, 0.6, 1.98, 2.04, z, z + 0.1)
    put(s, HULL, "tail", "louvres", louvres, "track", 0.012)
    put(s, HULL, "tail", "rear_bumper", box(bmesh.new(), (-1.1, 1.0, 2.86), (1.1, 1.18, 3.06)), "track", 0.035)
    exhaust = bmesh.new()
    for x in (-0.36, -0.15, 0.15, 0.36):
        bm_cylinder((x, 1.62, 3.04), "z", 0.085, 0.12, segments=12, bm=exhaust)
    put(s, HULL, "tail", "tail_pipes", exhaust, "steel", 0.008)
    put(s, HULL, "tail", "tail_lamps", both(lambda x, bm: span(bm, x * 0.62, x * 0.92, 1.76, 1.86, 2.99, 3.02)),
        "accent", solid=False)
    struts = bmesh.new()
    for x in (-1, 1):
        bm_tube(struts, (x * 0.72, 1.96, 2.45), (x * 0.8, 2.62, 2.78), 0.06, segments=8)
        bm_tube(struts, (x * 0.72, 1.96, 2.85), (x * 0.8, 2.62, 2.78), 0.04, segments=8)
    put(s, HULL, "wing", "struts", struts, "track")
    put(s, HULL, "wing", "wing", bm_prism([(2.56, 2.58), (3.0, 2.64), (2.98, 2.74), (2.6, 2.68)], "x", -1.45, 1.45),
        "paint", 0.02)
    ends = both(lambda x, bm: span(bm, x * 1.43, x * 1.5, 2.52, 2.84, 2.52, 3.0))
    put(s, HULL, "wing", "wing_ends", ends, "panel", 0.02)
    spikes = bmesh.new()
    for k in range(11):
        x = -1.25 + 0.25 * k
        bm_tube(spikes, (x, 2.7, 2.84), (x, 2.96, 2.96), 0.055, segments=7, radius_end=0.006)
    put(s, HULL, "wing", "wing_spikes", spikes, "steel", solid=False)
    hung = bmesh.new()
    chain(hung, (-1.0, 1.08, 3.08), (1.0, 1.08, 3.08), 0.28, links=16)
    put(s, HULL, "tail", "rear_chain", hung, "steel", solid=False)


# --- The cabin -------------------------------------------------------------------

def build_cabin(s):
    shell = [(-0.66, 2.002), (1.5, 2.002), (0.9, 2.86), (0.2, 2.86)]
    put(s, CABIN, "shell", "shell", bm_prism(shell, "x", -0.995, 0.995), "paint", 0.05)
    put(s, CABIN, "shell", "roof", box(bmesh.new(), (-0.998, 2.84, 0.14), (0.998, 2.998, 0.96)), "panel", 0.05)
    screen = [(-0.56, 2.12), (0.14, 2.82), (0.2, 2.78), (-0.5, 2.08)]
    put(s, CABIN, "screen", "screen", bm_prism(screen, "x", -0.82, 0.82), "glass", solid=False)
    cage = bmesh.new()
    for x in (-0.7, -0.42, -0.14, 0.14, 0.42, 0.7):
        bm_tube(cage, (x, 2.04, -0.68), (x, 2.87, 0.15), 0.028, segments=6)
    for t in (0.2, 0.5, 0.8):
        bm_tube(cage, (-0.8, 2.04 + 0.83 * t, -0.68 + 0.83 * t), (0.8, 2.04 + 0.83 * t, -0.68 + 0.83 * t), 0.028,
                segments=6)
    for x in (-0.8, 0.8):
        bm_tube(cage, (x, 2.02, -0.7), (x, 2.88, 0.16), 0.045, segments=8)
    put(s, CABIN, "screen", "cage", cage, "track")
    windows, bars = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        bm_prism([(-0.2, 2.3), (0.98, 2.3), (0.72, 2.7), (0.22, 2.7)], "x", min(x * 0.985, x * 1.0),
                 max(x * 0.985, x * 1.0), bm=windows)
        for z in (0.3, 0.52, 0.74):
            bm_tube(bars, (x * 1.012, 2.26, z), (x * 1.012, 2.74, z), 0.026, segments=6)
        bm_tube(bars, (x * 1.012, 2.5, 0.0), (x * 1.012, 2.5, 0.9), 0.022, segments=6)
    put(s, CABIN, "windows", "windows", windows, "glass")
    put(s, CABIN, "windows", "window_bars", bars, "steel", solid=False)
    put(s, CABIN, "screen", "rear_screen", bm_prism([(1.005, 2.7), (1.354, 2.2), (1.394, 2.22), (1.045, 2.72)], "x", -0.6,
                                                    0.6), "rubber")
    # Four lamps on a bar along the roof's front edge.
    bar = bm_tube(bmesh.new(), (-0.84, 2.98, 0.24), (0.84, 2.98, 0.24), 0.035, segments=8)
    put(s, CABIN, "lamp_bar", "bar", bar, "track")
    cans, lenses = bmesh.new(), bmesh.new()
    for x in (-0.6, -0.2, 0.2, 0.6):
        bm_cylinder((x, 3.11, 0.2), "z", 0.15, 0.18, segments=18, bm=cans)
        bm_cylinder((x, 3.11, 0.1), "z", 0.11, 0.025, segments=18, bm=lenses)
    put(s, CABIN, "lamp_bar", "lamp_cans", cans, "steel", 0.015)
    put(s, CABIN, "lamp_bar", "lamp_lenses", lenses, "lamp", solid=False)
    rails = bmesh.new()
    for x in (-0.76, 0.76):
        bm_pipe(rails, [(x, 2.97, 0.34), (x, 3.08, 0.42), (x, 3.08, 0.86), (x, 2.97, 0.94)], 0.028, segments=8,
                bend=0.05)
    put(s, CABIN, "rack", "rails", rails, "steel")
    put(s, CABIN, "rack", "bedroll", bm_cylinder((0.0, 3.1, 0.8), "x", 0.11, 1.0, segments=14), "accent", 0.025,
        solid=False)
    put(s, CABIN, "rack", "straps", both(lambda x, bm: bm_cylinder((x * 0.3, 3.1, 0.8), "x", 0.12, 0.06,
                                                                    segments=14, bm=bm)), "track", solid=False)
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        span(plates, x * 0.97, x * 1.004, 2.04, 2.24, -0.34, 0.9)
        dots += [(x * 1.008, 2.14, z) for z in (-0.24, 0.1, 0.44, 0.78)]
    put(s, CABIN, "shell", "sill_plates", plates, "track", 0.012)
    studs(s, CABIN, "shell", "sill_studs", dots, "x")
    mirrors = both(lambda x, bm: (bm_tube(bm, (x * 0.94, 2.14, -0.4), (x * 1.1, 2.3, -0.42), 0.025, segments=8),
                                  span(bm, x * 1.04, x * 1.2, 2.24, 2.4, -0.48, -0.36)))
    put(s, CABIN, "windows", "mirrors", mirrors, "steel", 0.012)


def checker(s, type_id, group, name, x, y, z0, count, size=0.11):
    """Two rows of alternating squares on a side face at x, from z0 backwards."""
    light, dark = bmesh.new(), bmesh.new()
    for side in (-1, 1):
        for k in range(count):
            for row in range(2):
                bm = light if (k + row) % 2 == 0 else dark
                span(bm, side * (x - 0.01), side * (x + 0.008), y + row * size, y + (row + 1) * size,
                     z0 + k * size, z0 + (k + 1) * size)
    put(s, type_id, group, f"{name}_light", light, "marking", solid=False)
    put(s, type_id, group, f"{name}_dark", dark, "rubber", solid=False)


# --- Finishes --------------------------------------------------------------------

FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2-war": ({"paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
                "accent": (0.95, 0.72, 0.08), "marking": (0.90, 0.88, 0.80)}, 1.0),
    "l3-painted": ({"paint": (0.80, 0.77, 0.68), "panel": (0.34, 0.30, 0.27), "steel": (0.46, 0.46, 0.46),
                    "accent": (0.76, 0.16, 0.10), "marking": (0.93, 0.90, 0.80)}, 0.6),
}


def render_finishes(folder):
    folder = Path(folder).resolve()
    wear = dict(cel_preview.WEAR)
    for name, (colours, share) in FINISHES.items():
        cel_preview.PALETTE.update(colours)
        cel_preview.WEAR.clear()
        cel_preview.WEAR.update({slot: (min(1.0, r * share), min(1.0, c * share)) for slot, (r, c) in wear.items()})
        cel_preview.render_views(BLEND, folder, f"coupe-{name}", views=("front", "side", "three_quarter"))


# --- Ports, volumes and placements -----------------------------------------------

def declare_ports(s):
    s.port(HULL, "roof", (-1, 2, 3), (0.0, 1.5, 1.75), (0, 1, 0), (0, 0, -1))
    s.port(HULL, "rear", (-1, 1, 5), (0.0, 0.85, 3.0), (0, 0, 1), (0, 1, 0))
    GROUPS[(HULL, "mark_roof")] = box_corners((-0.19, 1.5, 1.56), (0.19, 1.54, 1.94))
    GROUPS[(HULL, "mark_rear")] = box_corners((-0.19, 0.72, 3.0), (0.19, 1.0, 3.06))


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
    s.keep_clear_cylinder(WHEEL, "spin_travel", (-HUB_X, HUB_Y, FRONT_Z), (1, 0, 0), 0.8, 0.65)
    s.proxy(WHEEL, bm_cylinder((-HUB_X, HUB_Y, FRONT_Z), "x", HUB_Y, 2 * HALF_TYRE, segments=32))
    s.proxy(CABIN, bm_box((-1.0, 1.5, -0.5), (1.0, 2.5, 1.0)))
    s.proxy(HULL, bm_box((-1.0, 0.5, -3.0), (1.0, 1.5, 3.0)))
    s.proxy(HULL, bm_box((-1.5, 0.5, -3.5), (1.5, 1.0, -3.0)))
    for x0, x1 in ((-1.5, -1.0), (1.0, 1.5)):
        for z0, z1 in ((-2.5, -1.5), (1.5, 2.5)):
            s.proxy(HULL, bm_box((x0, 1.0, z0), (x1, 1.5, z1)))
        s.proxy(HULL, bm_box((x0, 2.0, 2.5), (x1, 2.5, 3.0)))


def place_modules(s):
    """Places each type where the pipeline will find its cubes, and returns the
    front left wheel's cell."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    back = round((REAR_Z - FRONT_Z) / CELL)
    wheel_cell = None
    for type_id in BUILD_ORDER:
        cubes = find_cubes(type_id, claimed, 0.6 if type_id == WHEEL else 0.45)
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


PREVIEW_TARGET = (0.0, 1.1, -0.2)
PREVIEW_EYES = (("front_left", (-8.2, 4.6, -9.4)), ("rear_right", (8.2, 5.0, 9.4)), ("side", (-13.0, 2.0, 0.0)),
                ("front", (0.3, 2.4, -12.0)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("spiked_coupe", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_hull(s)
    build_cabin(s)
    declare_ports(s)
    declare_volumes(s)
    wheel_cell = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "coupe", [(WHEEL, wheel_cell)], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {WHEEL: 0.6})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")
    layout = json.loads(LAYOUT.read_text(encoding="utf-8"))
    for type_id in BODY_TYPES:
        print(f"anchors {type_id}: {len(layout['types'][type_id]['anchors'])}")


run_main(main)
