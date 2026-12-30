"""Build the roller tank: two long tracks, a fortress hull with a spiked drum
rolling ahead of it on two arms, a heavy turret on the fore deck and a citadel
with firing slits behind it. An original design; no reference picture is
copied.

  blender -b --factory-startup -P art/roller_tank/build_roller_tank.py
      builds the base through art/shared/base_pipeline.py and checks its joints;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops;
  ... -- --finishes=<folder>
      renders the three finishes of the built base into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - roller_track: one track unit, drawn twice, the right one turned half round;
  - roller_hull: the hull round the core, its deck and the roller's arms (body);
  - roller_citadel: the armoured house on the aft deck (body);
  - roller_turret: the fore turret and its cannon;
  - roller_drum: the spiked roller.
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
from modelling import (bm_box, bm_cylinder, bm_oriented_box, bm_pipe, bm_prism, bm_tube,  # noqa: E402
                       bolt_heads, box)

MODELS = PROJECT / "game" / "data" / "models" / "roller_tank"
MODELS_RES = "res://data/models/roller_tank"
LAYOUT = HERE / "roller_tank_layout.json"
BLEND = HERE / "roller_tank.blend"

TRACK, HULL, CITADEL = "roller_track", "roller_hull", "roller_citadel"
TURRET, DRUM = "roller_turret", "roller_drum"
BUILD_ORDER = [TRACK, DRUM, TURRET, CITADEL, HULL]
BODY_TYPES = [HULL, CITADEL]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (2, 3) for z in (-1, 0)]

TRACK_X, TRACK_HALF, LINK = 1.25, 0.247, 0.045
# The wheels the belt runs over, as ((z, y), radius), in its order.
WHEELS = (((-1.8, 0.75), 0.45), ((1.85, 0.482), 0.4), ((-1.25, 0.352), 0.27))
DECK_TOP, ROOF = 2.5, 3.5
TURRET_AT = (0.0, DECK_TOP, -0.75)
TURRET_SWING = 100
DRUM_AT = (0.0, 0.66, -3.1)

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
    GROUPS.setdefault((type_id, group), []).extend((v.co.x, v.co.z, -v.co.y) for v in bm.verts)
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


# --- The track unit (the left one) -----------------------------------------------

def belt_path(step):
    """(point, direction) every `step` metres or less round the belt, as (z, y)
    vectors: the tangents between the wheels and the arcs over them."""
    n_wheels = len(WHEELS)
    centres = [Vector(c) for c, _ in WHEELS]
    radii = [r + LINK * 0.8 for _, r in WHEELS]
    middle = sum(centres, Vector((0.0, 0.0))) / n_wheels
    tangents = []
    for i in range(n_wheels):
        j = (i + 1) % n_wheels
        d = (centres[j] - centres[i]).normalized()
        n = Vector((-d.y, d.x))
        if n.dot((centres[i] + centres[j]) / 2 - middle) < 0:
            n = -n
        tilt = math.asin((radii[i] - radii[j]) / (centres[j] - centres[i]).length)
        n = (n * math.cos(tilt) + d * math.sin(tilt)).normalized()
        tangents.append((centres[i] + n * radii[i], centres[j] + n * radii[j], n))
    path = []
    for i in range(n_wheels):
        j = (i + 1) % n_wheels
        p, q, n = tangents[i]
        count = max(1, math.ceil((q - p).length / step))
        path += [(p.lerp(q, k / count), (q - p).normalized()) for k in range(count)]
        after = tangents[j][2]
        start, end = math.atan2(n.y, n.x), math.atan2(after.y, after.x)
        turn = (end - start + math.pi) % (2 * math.pi) - math.pi
        count = max(1, math.ceil(abs(turn) * radii[j] / step))
        for k in range(count):
            angle = start + turn * k / count
            out = Vector((math.cos(angle), math.sin(angle)))
            along = Vector((-out.y, out.x)) * (1 if turn > 0 else -1)
            path.append((centres[j] + out * radii[j], along))
    return path


def build_track(s):
    links, grousers, pins = bmesh.new(), bmesh.new(), bmesh.new()
    middle = Vector((0.0, 0.55))
    for point, along in belt_path(0.17):
        out = Vector((-along.y, along.x))
        if out.dot(point - middle) < 0:
            out = -out
        centre = Vector((-TRACK_X, point.y, point.x))
        a, n = Vector((0.0, along.y, along.x)), Vector((0.0, out.y, out.x))
        bm_oriented_box(links, centre, (Vector((TRACK_HALF, 0.0, 0.0)), a * 0.098, n * LINK))
        lift = centre + n * LINK
        if lift.y > 0.11:
            bm_oriented_box(grousers, lift, (Vector((TRACK_HALF * 0.9, 0.0, 0.0)), a * 0.032, n * 0.026))
        bm_cylinder((-TRACK_X - TRACK_HALF, point.y, point.x), "x", 0.028, 0.03, segments=8, bm=pins)
    put(s, TRACK, "belt", "belt", links, "rubber", 0.01)
    put(s, TRACK, "belt", "grousers", grousers, "track", 0.008)
    put(s, TRACK, "belt", "pins", pins, "steel", solid=False)

    wheels, hubs, caps, bolts = bmesh.new(), bmesh.new(), bmesh.new(), []
    road = [((z, 0.33), 0.25) for z in (-0.62, 0.08, 0.78)]
    for (z, y), r in list(WHEELS) + road:
        bm_cylinder((-TRACK_X, y, z), "x", r, 0.36, segments=26, bm=wheels)
        bm_cylinder((-1.45, y, z), "x", r * 0.55, 0.06, segments=20, bm=hubs)
        bm_cylinder((-1.475, y, z), "x", r * 0.2, 0.04, segments=10, bm=caps)
        bolts += [(-1.485, y + r * 0.38 * math.cos(math.pi * k / 3), z + r * 0.38 * math.sin(math.pi * k / 3))
                  for k in range(6)]
    put(s, TRACK, "wheels", "road_wheels", wheels, "steel", 0.02)
    put(s, TRACK, "wheels", "hubs", hubs, "track", 0.01)
    put(s, TRACK, "wheels", "hub_caps", caps, "accent", 0.006)
    studs(s, TRACK, "wheels", "wheel_bolts", bolts, "x", 0.022)
    frame = [(-1.8, 0.62), (-1.25, 0.34), (1.85, 0.34), (1.85, 0.7), (1.4, 0.82), (-1.8, 0.98)]
    put(s, TRACK, "frame", "frame", bm_prism(frame, "x", -1.4, -1.004), "track", 0.03)
    # Armour skirts hung in three plates over the upper run of the frame.
    skirts, dots = bmesh.new(), []
    for z0, z1 in ((-1.26, -0.34), (-0.3, 0.62), (0.66, 1.42)):
        span(skirts, -1.53, -1.44, 0.55, 0.92, z0, z1)
        dots += [(-1.538, y, z) for y in (0.62, 0.85) for z in (z0 + 0.08, z1 - 0.08)]
    put(s, TRACK, "frame", "skirts", skirts, "paint", 0.022)
    studs(s, TRACK, "frame", "skirt_studs", dots, "x")
    hangers = bmesh.new()
    for z in (-0.8, 0.16, 1.04):
        span(hangers, -1.45, -1.39, 0.66, 0.8, z - 0.08, z + 0.08)
    put(s, TRACK, "frame", "skirt_hangers", hangers, "steel")


# --- The hull --------------------------------------------------------------------

def build_hull(s):
    nose = [(-2.2, 0.95), (-1.75, 0.5), (-0.503, 0.5), (-0.503, 1.996), (-1.75, 1.996), (-2.2, 1.5)]
    put(s, HULL, "lower", "nose", bm_prism(nose, "x", -0.95, 0.95), "paint", 0.05)
    walls = both(lambda x, bm: span(bm, x * 0.503, x * 0.95, 0.5, 1.996, -0.503, 0.503))
    put(s, HULL, "lower", "walls", walls, "paint", 0.03)
    put(s, HULL, "lower", "belly", box(bmesh.new(), (-0.51, 0.5, -0.5), (0.51, 0.996, 0.5)), "track", 0.02)
    tail = [(0.503, 0.5), (1.85, 0.5), (2.2, 0.95), (2.2, 1.996), (0.503, 1.996)]
    put(s, HULL, "lower", "tail", bm_prism(tail, "x", -0.95, 0.95), "paint", 0.05)
    axles = bmesh.new()
    for z, y in ((-1.8, 0.75), (-1.25, 0.6), (1.6, 0.6)):
        bm_cylinder((0.0, y, z), "x", 0.11, 1.996, segments=14, bm=axles)
    put(s, HULL, "lower", "axles", axles, "steel", 0.01)
    put(s, HULL, "deck", "deck", box(bmesh.new(), (-1.45, 2.002, -1.95), (1.45, DECK_TOP, 2.2)), "panel", 0.06)
    lips = both(lambda x, bm: span(bm, x * 1.4, x * 1.49, 1.92, 2.3, -1.9, 2.15))
    put(s, HULL, "deck", "deck_lips", lips, "track", 0.02)
    studs(s, HULL, "deck", "lip_studs", [(x * 1.497, 2.2, -1.75 + 0.35 * k) for x in (-1, 1) for k in range(12)],
          "x", 0.036)

    # The face: a maw of teeth under a slit, lamps and a ribbed glacis.
    put(s, HULL, "face", "maw", box(bmesh.new(), (-0.7, 1.05, -2.25), (0.7, 1.42, -2.15)), "track", 0.02)
    teeth = bmesh.new()
    for k in range(8):
        x = -0.6 + 0.17 * k
        bm_tube(teeth, (x, 1.4, -2.27), (x, 1.2, -2.32), 0.06, segments=6, radius_end=0.008)
        bm_tube(teeth, (x + 0.085, 1.07, -2.27), (x + 0.085, 1.26, -2.32), 0.05, segments=6, radius_end=0.008)
    put(s, HULL, "face", "teeth", teeth, "panel")
    put(s, HULL, "face", "slit_frame", box(bmesh.new(), (-0.46, 1.54, -2.24), (0.46, 1.7, -2.15)), "steel", 0.015)
    put(s, HULL, "face", "slit", box(bmesh.new(), (-0.38, 1.59, -2.255), (0.38, 1.65, -2.24)), "glass", solid=False)
    pods = both(lambda x, bm: span(bm, x * 0.72, x * 0.94, 1.5, 1.78, -2.24, -2.02))
    put(s, HULL, "face", "lamp_pods", pods, "track", 0.025)
    put(s, HULL, "face", "lamps", both(lambda x, bm: bm_cylinder((x * 0.83, 1.64, -2.26), "z", 0.08, 0.05,
                                                                  segments=14, bm=bm)), "lamp", solid=False)

    # The roller's arms: a beam, a ram and a bearing each side.
    arms, rams, bearings = bmesh.new(), bmesh.new(), bmesh.new()
    for x in (-1, 1):
        mid = x * 1.1
        span(arms, x * 0.9, x * 1.19, 0.98, 1.2, -2.12, -1.9)
        side = Vector((0.099, 0.0, 0.0))
        a, c = Vector((mid, 1.09, -2.03)), Vector((mid, DRUM_AT[1], DRUM_AT[2]))
        along = c - a
        normal = along.cross(Vector((1.0, 0.0, 0.0))).normalized()
        bm_oriented_box(arms, (a + c) / 2, (along / 2, side, normal * 0.085))
        bm_tube(rams, (mid, 1.62, -2.1), (mid, 0.86, -2.75), 0.06, segments=10)
        bm_cylinder((x * 1.095, DRUM_AT[1], DRUM_AT[2]), "x", 0.2, 0.188, segments=20, bm=bearings)
        span(rams, x * 0.9, x * 1.17, 1.52, 1.72, -2.16, -1.96)
    put(s, HULL, "arms", "arms", arms, "paint", 0.025)
    put(s, HULL, "arms", "rams", rams, "steel", 0.01)
    put(s, HULL, "arms", "bearings", bearings, "track", 0.02)

    # Deck fittings: hatches, fuel drums on the flanks, tail gear.
    put(s, HULL, "deck", "hatches", both(lambda x, bm: bm_cylinder((x * 1.08, DECK_TOP + 0.035, -1.5), "y", 0.22,
                                                                    0.09, segments=18, bm=bm)), "steel", 0.012)
    drums, hoops = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        for z in (0.5, 1.35):
            bm_cylinder((x * 1.22, DECK_TOP + 0.3, z), "y", 0.2, 0.6, segments=18, bm=drums)
            for y in (0.14, 0.46):
                bm_cylinder((x * 1.22, DECK_TOP + y, z), "y", 0.215, 0.05, segments=18, bm=hoops)
    put(s, HULL, "deck", "fuel_drums", drums, "accent", 0.025)
    put(s, HULL, "deck", "drum_hoops", hoops, "steel", 0.006)
    exhaust = bmesh.new()
    for x in (-1, 1):
        bm_pipe(exhaust, [(x * 0.62, 1.7, 2.16), (x * 0.62, 1.72, 2.38), (x * 0.62, 2.9, 2.38)], 0.1, segments=14,
                bend=0.14)
    put(s, HULL, "tail", "exhausts", exhaust, "steel", solid=False)
    put(s, HULL, "tail", "tow_plate", box(bmesh.new(), (-0.5, 0.82, 2.14), (0.5, 1.06, 2.28)), "track", 0.03)
    hung = bmesh.new()
    chain(hung, (-0.45, 0.94, 2.3), (0.45, 0.94, 2.3), 0.3)
    for x in (-1.49, 1.49):
        chain(hung, (x, 1.96, -1.5), (x, 1.96, -0.2), 0.26)
        chain(hung, (x, 1.96, -0.2), (x, 1.96, 1.1), 0.26)
    put(s, HULL, "tail", "chains", hung, "steel", solid=False)


# --- The citadel -----------------------------------------------------------------

def build_citadel(s):
    put(s, CITADEL, "house", "house", box(bmesh.new(), (-0.94, DECK_TOP, 0.06), (0.94, 3.3, 1.96)), "paint", 0.05)
    put(s, CITADEL, "roof", "roof", box(bmesh.new(), (-0.99, 3.28, 0.02), (0.99, ROOF, 1.99)), "panel", 0.05)
    slits, shutters = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        for z in (0.4, 0.9, 1.4):
            span(slits, x * 0.93, x * 0.952, 2.92, 3.02, z, z + 0.3)
            span(shutters, x * 0.93, x * 0.995, 3.04, 3.12, z - 0.04, z + 0.34)
    for x in (-0.55, 0.15):
        span(slits, x, x + 0.4, 2.92, 3.02, 1.95, 1.972)
    put(s, CITADEL, "house", "slits", slits, "rubber")
    put(s, CITADEL, "house", "shutters", shutters, "steel", 0.012)
    ribs, dots = bmesh.new(), []
    for x in (-1, 1):
        for z in (0.22, 0.8, 1.3, 1.82):
            span(ribs, x * 0.93, x * 0.99, 2.52, 2.86, z - 0.05, z + 0.05)
            dots += [(x * 0.998, y, z) for y in (2.6, 2.78)]
    put(s, CITADEL, "house", "ribs", ribs, "track", 0.012)
    studs(s, CITADEL, "house", "rib_studs", dots, "x")
    spikes = bmesh.new()
    for x in (-1, 1):
        for k in range(5):
            z = 0.2 + 0.42 * k
            bm_tube(spikes, (x * 0.92, ROOF - 0.04, z), (x * 1.08, ROOF + 0.26, z), 0.065, segments=8,
                    radius_end=0.008)
    put(s, CITADEL, "roof", "spikes", spikes, "steel", solid=False)
    # A twin gun on each side, fixed.
    for x, name in ((-1, "left"), (1, "right")):
        put(s, CITADEL, f"gun_{name}", f"sponson_{name}", span(bmesh.new(), x * 0.93, x * 1.2, 2.56, 2.84, 0.4, 0.76),
            "panel", 0.04)
        barrels = bmesh.new()
        for y in (2.63, 2.77):
            bm_cylinder((x * 1.09, y, 0.04), "z", 0.04, 0.74, segments=10, bm=barrels)
        put(s, CITADEL, f"gun_{name}", f"barrels_{name}", barrels, "steel")
    put(s, CITADEL, "roof", "cupola", bm_cylinder((-0.45, ROOF + 0.06, 0.45), "y", 0.26, 0.14, segments=18), "steel",
        0.02)
    rail = bmesh.new()
    for x in (-0.7, 0.7):
        for z in (0.9, 1.8):
            bm_tube(rail, (x, ROOF - 0.04, z), (x, ROOF + 0.24, z), 0.028, segments=8)
        bm_tube(rail, (x, ROOF + 0.24, 0.9), (x, ROOF + 0.24, 1.8), 0.028, segments=8)
    put(s, CITADEL, "roof", "rail", rail, "track", solid=False)
    put(s, CITADEL, "roof", "crates", span(span(bmesh.new(), -0.55, -0.02, ROOF - 0.01, ROOF + 0.26, 1.3, 1.78),
                                           0.08, 0.55, ROOF - 0.01, ROOF + 0.18, 1.4, 1.82), "panel", 0.03,
        solid=False)
    put(s, CITADEL, "roof", "aerial", bm_tube(bmesh.new(), (0.78, ROOF, 1.86), (0.86, 4.5, 2.0), 0.018, segments=6),
        "track", solid=False)


# --- The turret and the roller ---------------------------------------------------

def build_turret(s):
    put(s, TURRET, "ring", "ring", bm_cylinder((0.0, DECK_TOP + 0.09, -0.75), "y", 0.68, 0.18, segments=30), "track",
        0.025)
    house = [(-1.32, 2.66), (-0.4, 2.66), (-0.34, 3.02), (-0.5, 3.34), (-1.1, 3.34), (-1.4, 3.02)]
    put(s, TURRET, "house", "house", bm_prism(house, "x", -0.6, 0.6), "paint", 0.08)
    cheeks = both(lambda x, bm: span(bm, x * 0.58, x * 0.68, 2.74, 3.2, -1.14, -0.46))
    put(s, TURRET, "house", "cheeks", cheeks, "panel", 0.025)
    studs(s, TURRET, "house", "cheek_studs", [(x * 0.69, y, z) for x in (-1, 1) for y in (2.82, 3.12)
                                              for z in (-1.04, -0.56)], "x", 0.034)
    put(s, TURRET, "house", "hatch", bm_cylinder((0.18, 3.38, -0.6), "y", 0.24, 0.1, segments=18), "steel", 0.015)
    put(s, TURRET, "gun", "mantlet", box(bmesh.new(), (-0.34, 2.76, -1.56), (0.34, 3.24, -1.3)), "panel", 0.08)
    put(s, TURRET, "gun", "barrel", bm_cylinder((0.0, 3.0, -2.32), "z", 0.15, 1.6, segments=22), "steel", 0.008)
    collars = bmesh.new()
    for z, r in ((-1.66, 0.23), (-2.3, 0.19)):
        bm_cylinder((0.0, 3.0, z), "z", r, 0.2, segments=22, bm=collars)
    put(s, TURRET, "gun", "collars", collars, "track", 0.015)
    put(s, TURRET, "gun", "brake", box(bmesh.new(), (-0.26, 2.82, -3.3), (0.26, 3.18, -3.02)), "track", 0.05)
    put(s, TURRET, "gun", "bore", bm_cylinder((0.0, 3.0, -3.31), "z", 0.1, 0.012, segments=14), "rubber",
        solid=False)
    put(s, TURRET, "gun", "coax", bm_tube(bmesh.new(), (0.45, 2.92, -1.32), (0.45, 2.92, -2.05), 0.05, segments=10),
        "steel")
    put(s, TURRET, "house", "lamp_case", box(bmesh.new(), (-0.52, 3.33, -1.04), (-0.22, 3.52, -0.84)), "track", 0.03)
    put(s, TURRET, "house", "lamp", bm_cylinder((-0.37, 3.43, -1.055), "z", 0.075, 0.035, segments=14), "lamp",
        solid=False)


def build_drum(s):
    y, z = DRUM_AT[1], DRUM_AT[2]
    put(s, DRUM, "drum", "drum", bm_cylinder((0.0, y, z), "x", 0.5, 1.88, segments=30), "steel", 0.04)
    put(s, DRUM, "drum", "axle", bm_cylinder((0.0, y, z), "x", 0.12, 1.996, segments=14), "track", 0.008)
    bands = bmesh.new()
    for x in (-0.9, -0.3, 0.3, 0.9):
        bm_cylinder((x, y, z), "x", 0.535, 0.09, segments=30, bm=bands)
    put(s, DRUM, "drum", "bands", bands, "track", 0.012)
    spikes = bmesh.new()
    for row, x in enumerate((-0.74, -0.52, -0.08, 0.08, 0.52, 0.74)):
        for k in range(8):
            a = 2 * math.pi * (k + 0.5 * (row % 2)) / 8 + 0.2
            out = Vector((0.0, math.cos(a), math.sin(a)))
            root = Vector((x, y, z)) + out * 0.48
            bm_tube(spikes, tuple(root), tuple(root + out * 0.16), 0.06, segments=7, radius_end=0.008)
    put(s, DRUM, "drum", "spikes", spikes, "panel", solid=False)


# --- Armour and clutter ----------------------------------------------------------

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


def detail_hull(s):
    # Two gun pods on the fore deck's corners, under the cannon's sweep.
    pods, lids, guns, mouths = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for x in (-1, 1):
        span(pods, x * 1.02, x * 1.4, DECK_TOP - 0.01, 2.74, -1.92, -1.3)
        span(lids, x * 1.05, x * 1.37, 2.73, 2.78, -1.86, -1.36)
        for px in (1.13, 1.29):
            bm_tube(guns, (x * px, 2.63, -1.88), (x * px, 2.63, -2.3), 0.045, segments=10)
            bm_tube(mouths, (x * px, 2.63, -2.24), (x * px, 2.63, -2.34), 0.06, segments=10)
    put(s, HULL, "pods", "gun_pods", pods, "paint", 0.05)
    put(s, HULL, "pods", "pod_lids", lids, "track", 0.012)
    put(s, HULL, "pods", "pod_guns", guns, "steel")
    put(s, HULL, "pods", "pod_muzzles", mouths, "track")
    studs(s, HULL, "pods", "pod_studs", [(x * px, 2.787, z) for x in (-1, 1) for px in (1.1, 1.32)
                                         for z in (-1.79, -1.43)], "y")

    # Tread plates on the deck beside the turret and the citadel.
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        for z0, z1 in ((-1.14, -0.62), (-0.58, -0.06)):
            span(plates, x * 0.86, x * 1.36, DECK_TOP - 0.01, DECK_TOP + 0.035, z0, z1)
            dots += [(x * px, DECK_TOP + 0.042, z) for px in (0.92, 1.3) for z in (z0 + 0.07, z1 - 0.07)]
    put(s, HULL, "deck", "tread_plates", plates, "track", 0.01)
    studs(s, HULL, "deck", "tread_studs", dots, "y")

    # Side armour between deck and track, with ribs and a checker band.
    slabs, ribs, dots = bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        for z0, z1 in ((-1.55, -0.56), (-0.5, 0.5), (0.56, 1.6)):
            span(slabs, x * 0.94, x * 0.99, 1.34, 1.9, z0, z1)
            dots += [(x * 0.998, y, z) for y in (1.4, 1.84) for z in (z0 + 0.08, z1 - 0.08)]
        for z in (-0.53, 0.53):
            span(ribs, x * 0.94, x * 1.04, 1.28, 1.94, z - 0.04, z + 0.04)
    put(s, HULL, "lower", "side_slabs", slabs, "panel", 0.018)
    put(s, HULL, "lower", "side_ribs", ribs, "track", 0.014)
    studs(s, HULL, "lower", "slab_studs", dots, "x", 0.032)
    checker(s, HULL, "deck", "lip_check", 1.493, 1.96, -1.87, 9)

    # Spare track links on the nose, hooks, tools and cans.
    links, teeth = bmesh.new(), bmesh.new()
    for k in range(6):
        x = -0.62 + 0.25 * k
        span(links, x - 0.1, x + 0.1, 0.76, 0.98, -2.27, -2.06)
        span(teeth, x - 0.04, x + 0.04, 0.8, 0.94, -2.31, -2.26)
    put(s, HULL, "face", "spare_links", links, "rubber", 0.016)
    put(s, HULL, "face", "spare_teeth", teeth, "track", 0.008)
    hooks = both(lambda x, bm: bm_pipe(bm, [(x * 0.8, 0.9, -2.1), (x * 0.8, 0.86, -2.34), (x * 0.8, 1.02, -2.34)],
                                       0.035, segments=8, bend=0.05))
    put(s, HULL, "face", "hooks", hooks, "accent", solid=False)
    shaft = bm_tube(bmesh.new(), (-1.33, DECK_TOP + 0.05, -0.02), (-1.33, DECK_TOP + 0.05, 0.24), 0.03, segments=8)
    put(s, HULL, "deck", "shovel_shaft", bm_tube(bmesh.new(), (1.36, DECK_TOP + 0.04, -1.1),
                                                 (1.36, DECK_TOP + 0.04, -0.1), 0.028, segments=8), "accent")
    put(s, HULL, "deck", "shovel_blade", span(bmesh.new(), 1.26, 1.46, DECK_TOP, DECK_TOP + 0.08, -0.14, 0.12),
        "steel", 0.015)
    put(s, HULL, "deck", "pick_shaft", shaft, "accent")
    put(s, HULL, "deck", "pick_head", span(bmesh.new(), -1.45, -1.21, DECK_TOP, DECK_TOP + 0.09, 0.18, 0.26),
        "steel", 0.02)
    cans, caps = bmesh.new(), bmesh.new()
    for x in (-1.18, -0.9, 0.9, 1.18):
        span(cans, x - 0.11, x + 0.11, DECK_TOP - 0.01, DECK_TOP + 0.4, 1.98, 2.16)
        bm_cylinder((x + 0.05, DECK_TOP + 0.42, 2.07), "y", 0.035, 0.06, segments=8, bm=caps)
    put(s, HULL, "tail", "jerrycans", cans, "panel", 0.03)
    put(s, HULL, "tail", "can_caps", caps, "track", solid=False)


def detail_citadel(s):
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        for z0, z1 in ((0.18, 0.66), (1.36, 1.86)):
            span(plates, x * 0.62, x * 0.94, ROOF - 0.01, ROOF + 0.045, z0, z1)
            dots += [(x * px, ROOF + 0.052, z) for px in (0.68, 0.88) for z in (z0 + 0.07, z1 - 0.07)]
    put(s, CITADEL, "roof", "roof_plates", plates, "paint", 0.012)
    studs(s, CITADEL, "roof", "roof_studs", dots, "y")
    scopes = bmesh.new()
    lenses = bmesh.new()
    for x in (0.2, 0.55):
        span(scopes, x, x + 0.18, ROOF - 0.01, ROOF + 0.14, 0.12, 0.3)
        span(lenses, x + 0.03, x + 0.15, ROOF + 0.05, ROOF + 0.11, 0.106, 0.122)
    put(s, CITADEL, "roof", "periscopes", scopes, "track", 0.02)
    put(s, CITADEL, "roof", "periscope_lenses", lenses, "glass", solid=False)
    put(s, CITADEL, "house", "door", span(bmesh.new(), -0.36, 0.36, 2.54, 2.86, 1.95, 2.0), "panel", 0.012)
    hinges = bmesh.new()
    for y in (2.6, 2.8):
        span(hinges, -0.42, -0.24, y - 0.025, y + 0.025, 1.99, 2.02)
    bm_cylinder((0.24, 2.7, 2.02), "z", 0.07, 0.03, segments=12, bm=hinges)
    put(s, CITADEL, "house", "door_fittings", hinges, "steel", 0.006)
    ladder = bmesh.new()
    for x in (0.55, 0.8):
        bm_tube(ladder, (x, 2.52, 2.03), (x, 3.46, 2.03), 0.025, segments=8)
    for k in range(5):
        y = 2.66 + 0.18 * k
        bm_tube(ladder, (0.55, y, 2.03), (0.8, y, 2.03), 0.018, segments=6)
    for y in (2.6, 3.4):
        for x in (0.55, 0.8):
            bm_tube(ladder, (x, y, 1.94), (x, y, 2.03), 0.018, segments=6)
    put(s, CITADEL, "house", "ladder", ladder, "steel", solid=False)
    checker(s, CITADEL, "roof", "eave_check", 0.99, 3.29, 0.1, 17, 0.1)


def detail_turret(s):
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        span(plates, x * 0.2, x * 0.56, 3.33, 3.375, -1.08, -0.78)
        dots += [(x * px, 3.382, z) for px in (0.26, 0.5) for z in (-1.02, -0.84)]
    put(s, TURRET, "house", "top_plates", plates, "panel", 0.01)
    studs(s, TURRET, "house", "top_studs", dots, "y", 0.022)
    launchers = bmesh.new()
    mouths = bmesh.new()
    for x in (-1, 1):
        for k in range(3):
            z = -0.9 + 0.13 * k
            bm_tube(launchers, (x * 0.65, 3.06, z), (x * 0.69, 3.3, z), 0.042, segments=8)
            bm_tube(mouths, (x * 0.687, 3.28, z), (x * 0.693, 3.316, z), 0.032, segments=8)
    put(s, TURRET, "house", "launchers", launchers, "track")
    put(s, TURRET, "house", "launcher_mouths", mouths, "accent", solid=False)
    put(s, TURRET, "house", "periscope", span(bmesh.new(), -0.12, 0.06, 3.33, 3.47, -1.08, -0.92), "steel", 0.02)
    jaws = bmesh.new()
    for x in (-0.18, 0.0, 0.18):
        bm_tube(jaws, (x, 2.82, -3.26), (x, 2.68, -3.36), 0.045, segments=6, radius_end=0.006)
        bm_tube(jaws, (x, 3.18, -3.26), (x, 3.32, -3.36), 0.045, segments=6, radius_end=0.006)
    put(s, TURRET, "gun", "muzzle_teeth", jaws, "panel", solid=False)
    hung = chain(bmesh.new(), (-0.34, 2.8, -1.58), (0.34, 2.8, -1.58), 0.1, links=8)
    put(s, TURRET, "gun", "mantlet_chain", hung, "steel", solid=False)


def detail_drum(s):
    y, z = DRUM_AT[1], DRUM_AT[2]
    rings, bolts = bmesh.new(), []
    for x in (-0.95, 0.95):
        bm_cylinder((x, y, z), "x", 0.3, 0.045, segments=24, bm=rings)
        bolts += [(x * 1.03, y + 0.23 * math.cos(math.pi * k / 4), z + 0.23 * math.sin(math.pi * k / 4))
                  for k in range(8)]
    put(s, DRUM, "drum", "end_rings", rings, "panel", 0.01)
    studs(s, DRUM, "drum", "end_bolts", bolts, "x", 0.032)


# --- Joint checks ----------------------------------------------------------------

def check_joints(s):
    """Turns the turret through its range against everything else, the roller
    through a turn against the hull, and counts the body types' anchors."""
    def parts(type_id, skip=()):
        for obj in part_objects(type_id):
            name = obj.name.split(".", 1)[1]
            if name not in skip:
                yield (name, *mesh_of(obj, Matrix.Identity(4))[:2])

    def trees(items):
        return [(name, BVHTree.FromPolygons(verts, faces)) for name, verts, faces in items]

    fixed = trees(parts(HULL)) + trees(parts(CITADEL))
    moving = {TURRET: (Vector(TURRET_AT), "Y", range(-TURRET_SWING, TURRET_SWING + 1, 10), ("ring",)),
              DRUM: (Vector(DRUM_AT), "X", range(0, 360, 9), ("axle",))}
    failures = set()
    for type_id, (about, axis, angles, skip) in moving.items():
        drawn = list(parts(type_id, skip))
        for degrees in angles:
            turn = Matrix.Rotation(math.radians(degrees), 3, axis)
            posed = trees((name, [turn @ (v - about) + about for v in verts], faces) for name, verts, faces in drawn)
            failures |= {f"{type_id}.{a} / {b}" for a, tree in posed for b, other in fixed if tree.overlap(other)}
    for line in sorted(failures)[:20]:
        print(f"FAIL joints: {line}")
    layout = json.loads(LAYOUT.read_text(encoding="utf-8"))
    for type_id in BODY_TYPES:
        print(f"anchors {type_id}: {len(layout['types'][type_id]['anchors'])}")
    bare = [t for t in BODY_TYPES if not layout["types"][t]["anchors"]]
    print(f"roller-tank joint checks: {'FAIL' if failures or bare else 'PASS'} ({len(failures)} crossings, "
          f"turret +-{TURRET_SWING} degrees, roller full turn)")


# --- Finishes --------------------------------------------------------------------

FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2-war": ({"paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
                "accent": (0.95, 0.72, 0.08), "marking": (0.90, 0.88, 0.80)}, 1.0),
    "l3-painted": ({"paint": (0.27, 0.30, 0.36), "panel": (0.46, 0.50, 0.55), "steel": (0.44, 0.45, 0.46),
                    "accent": (0.92, 0.60, 0.10), "marking": (0.94, 0.92, 0.82)}, 0.3),
}


def render_finishes(folder):
    folder = Path(folder).resolve()
    wear = dict(cel_preview.WEAR)
    for name, (colours, share) in FINISHES.items():
        cel_preview.PALETTE.update(colours)
        cel_preview.WEAR.clear()
        cel_preview.WEAR.update({slot: (min(1.0, r * share), min(1.0, c * share)) for slot, (r, c) in wear.items()})
        cel_preview.render_views(BLEND, folder, f"roller-{name}", views=("front", "side", "three_quarter"))


# --- Ports, joints, volumes and placements ---------------------------------------

def declare_ports(s):
    s.port(CITADEL, "roof", (-1, 6, 1), (0.0, ROOF, 0.9), (0, 1, 0), (0, 0, -1))
    s.port(HULL, "rear", (-1, 2, 4), (0.0, 1.35, 2.2), (0, 0, 1), (0, 1, 0))
    GROUPS[(CITADEL, "mark_roof")] = box_corners((-0.19, ROOF, 0.71), (0.19, ROOF + 0.06, 1.09))
    GROUPS[(HULL, "mark_rear")] = box_corners((-0.19, 1.16, 2.2), (0.19, 1.54, 2.26))


def declare_joints(s):
    s.pivot(TURRET, TURRET_AT, (0, 1, 0), -TURRET_SWING, TURRET_SWING, parent=HULL)
    s.pivot(DRUM, DRUM_AT, (1, 0, 0), -180, 180, parent=HULL)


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
    s.proxy(TRACK, bm_box((-1.5, 0.0, -2.0), (-1.0, 1.0, 2.0)))
    s.proxy(DRUM, bm_box((-1.0, 0.0, -3.5), (1.0, 1.0, -2.5)))
    s.proxy(TURRET, bm_box((-0.5, DECK_TOP, -1.5), (0.5, ROOF, 0.0)))
    s.proxy(TURRET, bm_box((-0.5, DECK_TOP + 0.0, -3.5), (0.5, ROOF, -1.5)))
    s.proxy(CITADEL, bm_box((-1.0, DECK_TOP, 0.0), (1.0, ROOF, 2.0)))
    s.proxy(HULL, bm_box((-1.0, 0.5, -2.0), (1.0, 2.0, 2.0)))
    s.proxy(HULL, bm_box((-1.5, 2.0, -2.0), (1.5, DECK_TOP, 2.0)))
    for x0, x1 in ((-1.5, -1.0), (1.0, 1.5)):
        s.proxy(HULL, bm_box((x0, 0.5, -3.5), (x1, 1.0, -3.0)))
        s.proxy(HULL, bm_box((x0, 0.5, -3.0), (x1, 1.5, -2.5)))
    s.proxy(HULL, bm_box((-0.5, 1.0, 2.0), (0.5, 1.5, 2.5)))
    for x0, x1 in ((-1.5, -1.0), (1.0, 1.5)):
        s.proxy(HULL, bm_box((x0, DECK_TOP, -2.0), (x1, 3.0, -1.5)))


def place_modules(s):
    """Places each type where the pipeline will find its cubes, the track
    twice, and returns the left track's cell."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    track_cell = None
    for type_id in BUILD_ORDER:
        cubes = find_cubes(type_id, claimed, 0.45)
        origin = tuple(min(c[i] for c in cubes) for i in range(3))
        for cell in cubes:
            claimed[cell] = type_id
        s.place(type_id, origin, FORWARD)
        if type_id == TRACK:
            track_cell = origin
            # Turned half round the vertical axis through x = 0, z = 0.
            s.place(type_id, (-origin[0] - 1, origin[1], -origin[2] - 1), BACKWARD)
            for c in cubes:
                claimed[(-c[0] - 1, c[1], -c[2] - 1)] = type_id
    return track_cell


PREVIEW_TARGET = (0.0, 1.6, -0.3)
PREVIEW_EYES = (("front_left", (-8.8, 5.4, -10.4)), ("rear_right", (8.8, 5.8, 10.4)), ("side", (-14.0, 2.2, -0.3)),
                ("front", (0.3, 2.6, -13.0)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("roller_tank", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_track(s)
    build_hull(s)
    build_citadel(s)
    build_turret(s)
    build_drum(s)
    detail_hull(s)
    detail_citadel(s)
    detail_turret(s)
    detail_drum(s)
    declare_ports(s)
    declare_joints(s)
    declare_volumes(s)
    track_cell = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "roller", [(TRACK, track_cell)], PREVIEW_TARGET,
                       PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")
    check_joints(s)


run_main(main)
