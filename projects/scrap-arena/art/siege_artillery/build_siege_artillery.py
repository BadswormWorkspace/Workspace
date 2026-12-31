"""Build the siege artillery: two long tracks, a hull with a turbine intake
and a tusked ram at the front, and a great gun on a turning mount behind an
armoured shield. An original design; no reference picture is copied.

  blender -b --factory-startup -P art/siege_artillery/build_siege_artillery.py
      builds the base through art/shared/base_pipeline.py and checks its joints;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops;
  ... -- --finishes=<folder>
      renders the three finishes of the built base into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - siege_track: one track unit, drawn twice, the right one turned half round;
  - siege_hull: the hull round the core, its engine, ram and deck (body);
  - siege_mount: the turning platform, its cheeks and the gun shield (body);
  - siege_cannon: the gun, elevating on the mount.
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

MODELS = PROJECT / "game" / "data" / "models" / "siege_artillery"
MODELS_RES = "res://data/models/siege_artillery"
LAYOUT = HERE / "siege_artillery_layout.json"
BLEND = HERE / "siege_artillery.blend"

TRACK, HULL, MOUNT, CANNON = "siege_track", "siege_hull", "siege_mount", "siege_cannon"
BUILD_ORDER = [TRACK, CANNON, MOUNT, HULL]
BODY_TYPES = [HULL, MOUNT]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (2, 3) for z in (-1, 0)]

TRACK_X, TRACK_HALF, LINK = 1.25, 0.247, 0.045
# The wheels the belt runs over, as ((z, y), radius), in its order.
WHEELS = (((-1.8, 0.5), 0.42), ((1.8, 0.5), 0.42))
DECK_TOP = 2.3
MOUNT_AT = (0.0, 2.5, 0.45)
TRUNNION = (0.0, 3.3, 0.45)
YAW, ELEVATION = 45, 30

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
    middle = Vector((0.0, 0.5))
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
    road = [((z, 0.36), 0.28) for z in (-1.02, -0.34, 0.34, 1.02)]
    for (z, y), r in list(WHEELS) + road:
        bm_cylinder((-TRACK_X, y, z), "x", r, 0.36, segments=26, bm=wheels)
        bm_cylinder((-1.45, y, z), "x", r * 0.6, 0.06, segments=20, bm=hubs)
        bm_cylinder((-1.475, y, z), "x", r * 0.22, 0.04, segments=10, bm=caps)
        bolts += [(-1.485, y + r * 0.42 * math.cos(math.pi * k / 4), z + r * 0.42 * math.sin(math.pi * k / 4))
                  for k in range(8)]
    put(s, TRACK, "wheels", "road_wheels", wheels, "steel", 0.02)
    put(s, TRACK, "wheels", "hubs", hubs, "accent", 0.01)
    put(s, TRACK, "wheels", "hub_caps", caps, "track", 0.006)
    studs(s, TRACK, "wheels", "wheel_bolts", bolts, "x", 0.022)
    put(s, TRACK, "frame", "frame", box(bmesh.new(), (-1.4, 0.4, -1.8), (-1.004, 0.76, 1.8)), "track", 0.03)
    guards, dots = bmesh.new(), []
    for z0, z1 in ((-1.6, -0.56), (-0.5, 0.54), (0.6, 1.62)):
        span(guards, -1.5, -1.004, 1.06, 1.14, z0, z1)
        dots += [(-1.42, 1.147, z) for z in (z0 + 0.1, z1 - 0.1)]
    put(s, TRACK, "frame", "guards", guards, "paint", 0.02)
    studs(s, TRACK, "frame", "guard_studs", dots, "y")
    stays = bmesh.new()
    for z in (-1.1, 0.0, 1.1):
        span(stays, -1.12, -1.02, 0.74, 1.08, z - 0.06, z + 0.06)
    put(s, TRACK, "frame", "guard_stays", stays, "steel", 0.008)


# --- The hull --------------------------------------------------------------------

def build_hull(s):
    nose = [(-2.25, 0.9), (-1.85, 0.5), (-0.503, 0.5), (-0.503, 1.998), (-2.25, 1.998)]
    put(s, HULL, "lower", "nose", bm_prism(nose, "x", -0.95, 0.95), "paint", 0.05)
    walls = both(lambda x, bm: span(bm, x * 0.503, x * 0.95, 0.5, 1.998, -0.503, 0.503))
    put(s, HULL, "lower", "walls", walls, "paint", 0.03)
    put(s, HULL, "lower", "belly", box(bmesh.new(), (-0.51, 0.5, -0.5), (0.51, 0.996, 0.5)), "track", 0.02)
    tail = [(0.503, 0.5), (1.85, 0.5), (2.2, 0.95), (2.2, 1.998), (0.503, 1.998)]
    put(s, HULL, "lower", "tail", bm_prism(tail, "x", -0.95, 0.95), "paint", 0.05)
    axles = bmesh.new()
    for z in (-1.8, 1.8):
        bm_cylinder((0.0, 0.58, z), "x", 0.12, 1.998, segments=14, bm=axles)
    put(s, HULL, "lower", "axles", axles, "steel", 0.01)
    put(s, HULL, "deck", "deck", box(bmesh.new(), (-1.45, 2.001, -2.2), (1.45, DECK_TOP, 2.2)), "panel", 0.05)
    lips = both(lambda x, bm: span(bm, x * 1.4, x * 1.49, 1.9, 2.2, -2.15, 2.15))
    put(s, HULL, "deck", "deck_lips", lips, "track", 0.02)
    studs(s, HULL, "deck", "lip_studs", [(x * 1.497, 2.12, -1.95 + 0.39 * k) for x in (-1, 1) for k in range(11)],
          "x", 0.036)

    # The turbine intake in the nose and the tusked ram round it.
    put(s, HULL, "face", "intake", bm_tube(bmesh.new(), (0.0, 1.45, -2.2), (0.0, 1.45, -2.65), 0.46, segments=28,
                                           radius_end=0.5), "steel", 0.02)
    put(s, HULL, "face", "intake_mouth", bm_cylinder((0.0, 1.45, -2.66), "z", 0.4, 0.02, segments=28), "rubber")
    fan = bmesh.new()
    for k in range(10):
        a = 2 * math.pi * k / 10
        bm_tube(fan, (0.0, 1.45, -2.68), (0.38 * math.cos(a), 1.45 + 0.38 * math.sin(a), -2.68), 0.028, segments=6)
    put(s, HULL, "face", "fan", fan, "track")
    put(s, HULL, "face", "spinner", bm_tube(bmesh.new(), (0.0, 1.45, -2.67), (0.0, 1.45, -2.86), 0.13,
                                            segments=14, radius_end=0.012), "accent")
    put(s, HULL, "face", "ram_bar", box(bmesh.new(), (-0.98, 0.78, -2.42), (0.98, 1.0, -2.22)), "track", 0.04)
    tusks = bmesh.new()
    for x in (-1, 1):
        for px, length in ((0.86, 0.95), (0.55, 0.6)):
            root = Vector((x * px, 0.9, -2.36))
            bend = root + Vector((x * 0.04, 0.12, -0.36))
            tip = root + Vector((x * -0.02, length * 0.75, -0.44))
            bm_tube(tusks, tuple(root), tuple(bend), 0.11, segments=10, radius_end=0.085)
            bm_tube(tusks, tuple(bend), tuple(tip), 0.085, segments=10, radius_end=0.008)
    put(s, HULL, "face", "tusks", tusks, "marking", solid=False)
    put(s, HULL, "face", "lamp_pods", both(lambda x, bm: span(bm, x * 0.62, x * 0.9, 1.6, 1.9, -2.36, -2.2)),
        "track", 0.025)
    put(s, HULL, "face", "lamps", both(lambda x, bm: bm_cylinder((x * 0.76, 1.75, -2.375), "z", 0.085, 0.04,
                                                                  segments=14, bm=bm)), "lamp", solid=False)

    # The engine on the fore deck: block, cylinder heads, grille and pipes.
    put(s, HULL, "engine", "block", box(bmesh.new(), (-0.66, DECK_TOP - 0.01, -2.05), (0.66, 2.66, -0.9)), "track",
        0.06)
    heads, ribs = bmesh.new(), bmesh.new()
    for x in (-0.36, 0.36):
        for k in range(3):
            z = -1.85 + 0.38 * k
            bm_cylinder((x, 2.72, z), "y", 0.14, 0.16, segments=14, bm=heads)
            bm_cylinder((x, 2.75, z), "y", 0.165, 0.035, segments=14, bm=ribs)
    put(s, HULL, "engine", "heads", heads, "steel", 0.012)
    put(s, HULL, "engine", "head_ribs", ribs, "accent", 0.006)
    grille = bmesh.new()
    for k in range(9):
        x = -0.4 + 0.1 * k
        span(grille, x - 0.025, x + 0.025, 2.36, 2.62, -2.09, -2.04)
    put(s, HULL, "engine", "grille", grille, "steel", 0.008)
    manifold = bmesh.new()
    for x in (-1, 1):
        for k in range(3):
            z = -1.85 + 0.38 * k
            bm_pipe(manifold, [(x * 0.62, 2.55, z), (x * 0.86, 2.62, z), (x * 0.92, 2.34, z + 0.1)], 0.055,
                    segments=8, bend=0.07)
        bm_tube(manifold, (x * 0.92, 2.36, -1.75), (x * 0.92, 2.36, -0.8), 0.075, segments=10)
    put(s, HULL, "engine", "manifold", manifold, "steel", solid=False)

    # The turntable's ring, the crew's shields and a gun on the fore deck.
    put(s, HULL, "ring", "ring", bm_cylinder((0.0, (DECK_TOP + 2.498) / 2, MOUNT_AT[2]), "y", 0.82,
                                             2.498 - DECK_TOP, segments=34), "track", 0.02)
    teeth = bmesh.new()
    for k in range(24):
        a = 2 * math.pi * k / 24
        cx, cz = 0.85 * math.cos(a), MOUNT_AT[2] + 0.85 * math.sin(a)
        span(teeth, cx - 0.045, cx + 0.045, DECK_TOP, 2.42, cz - 0.045, cz + 0.045)
    put(s, HULL, "ring", "ring_teeth", teeth, "steel", 0.01)
    shields = bmesh.new()
    for x in (-1, 1):
        for z0, z1 in ((-0.55, 0.3), (0.36, 1.2)):
            span(shields, x * 1.32, x * 1.4, DECK_TOP - 0.01, 2.78, z0, z1)
    put(s, HULL, "shields", "shields", shields, "paint", 0.025)
    studs(s, HULL, "shields", "shield_studs", [(x * 1.41, y, z) for x in (-1, 1) for y in (2.38, 2.74)
                                               for z in (-0.46, 0.2, 0.46, 1.1)], "x")
    checker(s, HULL, "shields", "shield_check", 1.405, 2.46, -0.5, 14, 0.12)
    put(s, HULL, "mg", "mg_post", bm_cylinder((1.12, 2.45, -1.2), "y", 0.07, 0.32, segments=10), "steel", 0.008)
    put(s, HULL, "mg", "mg_body", box(bmesh.new(), (1.02, 2.58, -1.36), (1.22, 2.76, -0.98)), "track", 0.025)
    put(s, HULL, "mg", "mg_barrel", bm_tube(bmesh.new(), (1.12, 2.67, -1.34), (1.12, 2.67, -2.0), 0.04,
                                            segments=10), "steel")

    # The aft deck: ready shells, exhaust stacks and the recoil spade.
    shells, tips = bmesh.new(), bmesh.new()
    for x in (-1.14, -0.86, 0.86, 1.14):
        for z in (1.45, 1.75):
            bm_cylinder((x, DECK_TOP + 0.2, z), "y", 0.11, 0.4, segments=14, bm=shells)
            bm_tube(tips, (x, DECK_TOP + 0.4, z), (x, DECK_TOP + 0.6, z), 0.1, segments=14, radius_end=0.015)
    put(s, HULL, "aft", "shells", shells, "accent", 0.012)
    put(s, HULL, "aft", "shell_tips", tips, "steel", 0.006)
    racks = both(lambda x, bm: span(bm, x * 0.7, x * 1.3, DECK_TOP - 0.01, DECK_TOP + 0.12, 1.3, 1.9))
    put(s, HULL, "aft", "racks", racks, "track", 0.012)
    stacks = bmesh.new()
    for x in (-1.2, 1.2):
        bm_cylinder((x, 2.85, 2.06), "y", 0.12, 1.1, segments=14, bm=stacks)
        bm_cylinder((x, 3.38, 2.06), "y", 0.165, 0.12, segments=14, bm=stacks)
    put(s, HULL, "aft", "stacks", stacks, "steel", 0.01)
    legs = both(lambda x, bm: bm_tube(bm, (x * 0.62, 1.5, 2.18), (x * 0.62, 0.55, 2.62), 0.08, segments=10))
    put(s, HULL, "spade", "spade_legs", legs, "steel")
    put(s, HULL, "spade", "spade", bm_prism([(2.5, 0.3), (2.64, 0.28), (2.76, 0.72), (2.6, 0.76)], "x", -0.95,
                                            0.95), "panel", 0.03)
    hung = bmesh.new()
    for x in (-1.49, 1.49):
        chain(hung, (x, 1.92, -1.8), (x, 1.92, -0.4), 0.26)
        chain(hung, (x, 1.92, -0.4), (x, 1.92, 1.0), 0.26)
    put(s, HULL, "chains", "chains", hung, "steel", solid=False)

    # Side armour between deck and track.
    slabs, ribs, dots = bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        for z0, z1 in ((-1.7, -0.6), (-0.54, 0.54), (0.6, 1.7)):
            span(slabs, x * 0.94, x * 0.99, 1.24, 1.86, z0, z1)
            dots += [(x * 0.998, y, z) for y in (1.32, 1.78) for z in (z0 + 0.09, z1 - 0.09)]
        for z in (-0.57, 0.57):
            span(ribs, x * 0.94, x * 1.04, 1.2, 1.92, z - 0.04, z + 0.04)
    put(s, HULL, "lower", "side_slabs", slabs, "panel", 0.018)
    put(s, HULL, "lower", "side_ribs", ribs, "track", 0.014)
    studs(s, HULL, "lower", "slab_studs", dots, "x", 0.032)


# --- The mount and the gun -------------------------------------------------------

def build_mount(s):
    put(s, MOUNT, "base", "base", bm_cylinder((0.0, 2.57, MOUNT_AT[2]), "y", 0.8, 0.136, segments=30), "panel",
        0.02)
    cheek = [(-0.05, 2.62), (0.95, 2.62), (0.68, 3.45), (0.22, 3.45)]
    cheeks = bm_prism(cheek, "x", 0.503, 0.68)
    bm_prism(cheek, "x", -0.68, -0.503, bm=cheeks)
    put(s, MOUNT, "cheeks", "cheeks", cheeks, "paint", 0.035)
    caps = both(lambda x, bm: bm_cylinder((x * 0.72, TRUNNION[1], TRUNNION[2]), "x", 0.2, 0.1, segments=20, bm=bm))
    put(s, MOUNT, "cheeks", "trunnion_caps", caps, "track", 0.012)
    # The cog that lays the gun, outside the left cheek.
    cog = bm_cylinder((-0.72, 2.95, 0.72), "x", 0.3, 0.1, segments=24)
    for k in range(14):
        a = 2 * math.pi * k / 14
        cy, cz = 2.95 + 0.32 * math.cos(a), 0.72 + 0.32 * math.sin(a)
        span(cog, -0.77, -0.67, cy - 0.04, cy + 0.04, cz - 0.04, cz + 0.04)
    put(s, MOUNT, "cheeks", "cog", cog, "steel", 0.008)
    put(s, MOUNT, "cheeks", "cog_hub", bm_cylinder((-0.79, 2.95, 0.72), "x", 0.09, 0.06, segments=10), "accent",
        0.008)
    # The shield in front, slotted for the barrel.
    plate = [(0.503, 2.66), (1.06, 2.66), (1.06, 3.5), (0.82, 3.84), (0.503, 3.84)]
    shield = bm_prism(plate, "z", -0.14, -0.02)
    bm_prism([(-x, y) for x, y in plate][::-1], "z", -0.14, -0.02, bm=shield)
    put(s, MOUNT, "shield", "shield", shield, "paint", 0.03)
    feet = both(lambda x, bm: span(bm, x * 0.54, x * 0.66, 2.6, 2.76, -0.08, 0.1))
    put(s, MOUNT, "shield", "shield_feet", feet, "track", 0.012)
    put(s, MOUNT, "shield", "shield_bars", both(lambda x, bm: span(bm, x * 0.503, x * 0.98, 3.3, 3.42, -0.18,
                                                                    -0.12)), "track", 0.012)
    studs(s, MOUNT, "shield", "shield_studs", [(x * px, y, -0.152) for x in (-1, 1) for px in (0.56, 0.76, 0.96)
                                               for y in (2.76, 3.14)], "z", 0.034)
    spikes = bmesh.new()
    for x in (-1, 1):
        for px in (0.57, 0.74):
            bm_tube(spikes, (x * px, 3.8, -0.08), (x * px, 4.06, -0.12), 0.06, segments=8, radius_end=0.007)
        bm_tube(spikes, (x * 0.93, 3.66, -0.08), (x * 1.08, 3.86, -0.1), 0.06, segments=8, radius_end=0.007)
    put(s, MOUNT, "shield", "shield_spikes", spikes, "steel", solid=False)
    # The layer's seat behind the right cheek.
    put(s, MOUNT, "seat", "seat", box(bmesh.new(), (0.66, 2.62, 0.7), (0.98, 2.72, 1.0)), "track", 0.025)
    put(s, MOUNT, "seat", "seat_back", box(bmesh.new(), (0.66, 2.7, 0.98), (0.98, 3.1, 1.06)), "accent", 0.03)
    put(s, MOUNT, "seat", "hand_wheel", bm_cylinder((0.84, 2.95, 0.34), "z", 0.14, 0.04, segments=18), "steel",
        0.006)
    put(s, MOUNT, "seat", "wheel_column", bm_tube(bmesh.new(), (0.66, 2.8, 0.45), (0.84, 2.95, 0.34), 0.03,
                                                  segments=8), "steel")


def build_cannon(s):
    y, z = TRUNNION[1], TRUNNION[2]
    put(s, CANNON, "trunnion", "trunnion", bm_cylinder((0.0, y, z), "x", 0.14, 0.998, segments=18), "steel", 0.01)
    put(s, CANNON, "breech", "breech", box(bmesh.new(), (-0.36, y - 0.26, z - 0.2), (0.36, y + 0.28, z + 0.78)),
        "paint", 0.08)
    put(s, CANNON, "breech", "breech_block", box(bmesh.new(), (-0.24, y - 0.18, z + 0.76), (0.24, y + 0.2,
                                                                                           z + 0.96)),
        "steel", 0.05)
    put(s, CANNON, "breech", "handle", bm_tube(bmesh.new(), (0.2, y, z + 0.94), (0.34, y + 0.24, z + 1.02), 0.035,
                                               segments=8), "accent")
    bands = bmesh.new()
    for dz in (0.04, 0.54):
        span(bands, -0.39, 0.39, y - 0.29, y + 0.31, z + dz - 0.05, z + dz + 0.05)
    put(s, CANNON, "breech", "breech_bands", bands, "track", 0.02)
    studs(s, CANNON, "breech", "breech_studs", [(x, y + 0.318, z + dz) for x in (-0.26, 0.0, 0.26)
                                                for dz in (0.04, 0.54)], "y", 0.034)
    put(s, CANNON, "barrel", "jacket", bm_cylinder((0.0, y, z - 0.9), "z", 0.27, 1.5, segments=26), "panel", 0.02)
    put(s, CANNON, "barrel", "barrel", bm_cylinder((0.0, y, z - 2.3), "z", 0.19, 2.0, segments=26), "steel", 0.008)
    # The mantlet that closes the shield's slot, moving with the gun.
    put(s, CANNON, "barrel", "mantlet", box(bmesh.new(), (-0.47, y - 0.29, z - 0.58), (0.47, y + 0.34, z - 0.48)),
        "panel", 0.03)
    studs(s, CANNON, "barrel", "mantlet_studs", [(x, y + dy, z - 0.592) for x in (-0.38, 0.38)
                                                 for dy in (-0.2, 0.24)], "z", 0.034)
    collars = bmesh.new()
    for dz, r in ((-0.26, 0.32), (-1.56, 0.3), (-2.3, 0.23), (-2.9, 0.23)):
        bm_cylinder((0.0, y, z + dz), "z", r, 0.13, segments=26, bm=collars)
    put(s, CANNON, "barrel", "collars", collars, "track", 0.012)
    put(s, CANNON, "muzzle", "brake", bm_cylinder((0.0, y, z - 3.45), "z", 0.3, 0.46, segments=20), "track", 0.04)
    holes = bmesh.new()
    for dz in (-3.33, -3.55):
        for a in range(8):
            angle = 2 * math.pi * a / 8
            out = Vector((math.cos(angle), math.sin(angle), 0.0))
            root = Vector((0.0, y, z + dz))
            bm_tube(holes, tuple(root + out * 0.27), tuple(root + out * 0.306), 0.055, segments=8)
    put(s, CANNON, "muzzle", "vents", holes, "rubber", solid=False)
    put(s, CANNON, "muzzle", "bore", bm_cylinder((0.0, y, z - 3.69), "z", 0.15, 0.012, segments=18), "rubber",
        solid=False)
    # Recoil cylinders over the jacket, and a sight.
    recoil, rods = bmesh.new(), bmesh.new()
    for x in (-0.2, 0.2):
        bm_cylinder((x, y + 0.36, z - 0.45), "z", 0.12, 1.0, segments=16, bm=recoil)
        bm_cylinder((x, y + 0.36, z - 1.2), "z", 0.06, 0.6, segments=10, bm=rods)
    put(s, CANNON, "recoil", "recoil", recoil, "accent", 0.012)
    put(s, CANNON, "recoil", "recoil_rods", rods, "steel", 0.006)
    put(s, CANNON, "recoil", "recoil_yoke", box(bmesh.new(), (-0.3, y + 0.14, z - 1.56), (0.3, y + 0.46,
                                                                                          z - 1.44)),
        "track", 0.02)
    put(s, CANNON, "recoil", "sight", box(bmesh.new(), (-0.07, y + 0.24, z - 0.2), (0.07, y + 0.62, z + 0.14)),
        "track", 0.025)
    put(s, CANNON, "recoil", "sight_lens", bm_cylinder((0.0, y + 0.54, z - 0.21), "z", 0.06, 0.025, segments=14),
        "glass", solid=False)
    hung = chain(bmesh.new(), (0.0, y - 0.26, z - 0.5), (0.0, y - 0.18, z - 1.55), 0.18, links=10)
    put(s, CANNON, "barrel", "barrel_chain", hung, "steel", solid=False)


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


# --- Joint checks ----------------------------------------------------------------

def check_joints(s):
    """Lays the gun through its elevation and the mount through its turn
    against the hull, the gun against the mount too, and counts the body
    types' anchors."""
    def parts(type_id, skip=()):
        for obj in part_objects(type_id):
            name = obj.name.split(".", 1)[1]
            if name not in skip:
                yield (name, *mesh_of(obj, Matrix.Identity(4))[:2])

    def posed(items, matrix, about):
        return [(name, [matrix @ (v - about) + about for v in verts], faces) for name, verts, faces in items]

    def trees(items):
        return [(name, BVHTree.FromPolygons(verts, faces)) for name, verts, faces in items]

    hull = trees(parts(HULL))
    mount = list(parts(MOUNT, skip=("base",)))
    cannon = list(parts(CANNON, skip=("trunnion",)))
    trunnion, centre = Vector(TRUNNION), Vector(MOUNT_AT)
    fixed = trees(mount)
    failures = set()
    for elevation in range(0, ELEVATION + 1, 5):
        pitch = Matrix.Rotation(math.radians(elevation), 3, "X")
        laid = posed(cannon, pitch, trunnion)
        failures |= {f"cannon.{a} / mount.{b} at {elevation}" for a, tree in trees(laid) for b, other in fixed
                     if tree.overlap(other)}
        for yaw in range(-YAW, YAW + 1, 15):
            spin = Matrix.Rotation(math.radians(yaw), 3, "Y")
            failures |= {f"cannon.{a} / hull.{b} at {elevation}, {yaw}" for a, tree in trees(posed(laid, spin, centre))
                         for b, other in hull if tree.overlap(other)}
    for yaw in range(-YAW, YAW + 1, 5):
        spin = Matrix.Rotation(math.radians(yaw), 3, "Y")
        failures |= {f"mount.{a} / hull.{b} at {yaw}" for a, tree in trees(posed(mount, spin, centre))
                     for b, other in hull if tree.overlap(other)}
    for line in sorted(failures)[:20]:
        print(f"FAIL joints: {line}")
    layout = json.loads(LAYOUT.read_text(encoding="utf-8"))
    for type_id in BODY_TYPES:
        print(f"anchors {type_id}: {len(layout['types'][type_id]['anchors'])}")
    bare = [t for t in BODY_TYPES if not layout["types"][t]["anchors"]]
    print(f"siege joint checks: {'FAIL' if failures or bare else 'PASS'} ({len(failures)} crossings, "
          f"mount +-{YAW} degrees, gun 0 to {ELEVATION} degrees)")


# --- Finishes --------------------------------------------------------------------

FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2-war": ({"paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
                "accent": (0.95, 0.72, 0.08), "marking": (0.90, 0.88, 0.80)}, 1.0),
    "l3-painted": ({"paint": (0.24, 0.32, 0.20), "panel": (0.42, 0.46, 0.30), "steel": (0.42, 0.42, 0.42),
                    "accent": (0.78, 0.22, 0.10), "marking": (0.93, 0.90, 0.76)}, 0.3),
}


def render_finishes(folder):
    folder = Path(folder).resolve()
    wear = dict(cel_preview.WEAR)
    for name, (colours, share) in FINISHES.items():
        cel_preview.PALETTE.update(colours)
        cel_preview.WEAR.clear()
        cel_preview.WEAR.update({slot: (min(1.0, r * share), min(1.0, c * share)) for slot, (r, c) in wear.items()})
        cel_preview.render_views(BLEND, folder, f"siege-{name}", views=("front", "side", "three_quarter"))


# --- Ports, joints, volumes and placements ---------------------------------------

def declare_ports(s):
    s.port(HULL, "roof", (-1, 4, 3), (0.0, DECK_TOP, 1.72), (0, 1, 0), (0, 0, -1))
    s.port(HULL, "rear", (-1, 2, 4), (0.0, 1.35, 2.2), (0, 0, 1), (0, 1, 0))
    GROUPS[(HULL, "mark_roof")] = box_corners((-0.19, DECK_TOP, 1.53), (0.19, DECK_TOP + 0.06, 1.91))
    GROUPS[(HULL, "mark_rear")] = box_corners((-0.19, 1.16, 2.2), (0.19, 1.54, 2.26))


def declare_joints(s):
    s.pivot(MOUNT, MOUNT_AT, (0, 1, 0), -YAW, YAW, parent=HULL)
    s.pivot(CANNON, TRUNNION, (1, 0, 0), 0, ELEVATION, parent=MOUNT)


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
    s.proxy(CANNON, bm_box((-0.5, 3.0, -3.0), (0.5, 3.5, 1.5)))
    s.proxy(MOUNT, bm_box((-1.0, 2.5, 0.0), (1.0, 3.5, 1.0)))
    s.proxy(HULL, bm_box((-1.0, 0.5, -2.0), (1.0, 2.0, 2.0)))
    s.proxy(HULL, bm_box((-1.5, 2.0, -2.0), (1.5, 2.5, 2.0)))
    s.proxy(HULL, bm_box((-1.0, 0.5, -2.5), (1.0, 2.0, -2.0)))
    s.proxy(HULL, bm_box((-0.5, 1.0, 2.0), (0.5, 1.5, 2.5)))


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


PREVIEW_TARGET = (0.0, 1.9, -0.6)
PREVIEW_EYES = (("front_left", (-9.6, 6.0, -11.0)), ("rear_right", (9.6, 6.4, 11.0)), ("side", (-15.0, 2.6, -0.6)),
                ("front", (0.3, 3.0, -14.0)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("siege_artillery", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_track(s)
    build_hull(s)
    build_mount(s)
    build_cannon(s)
    declare_ports(s)
    declare_joints(s)
    declare_volumes(s)
    track_cell = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "siege", [(TRACK, track_cell)], PREVIEW_TARGET,
                       PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")
    check_joints(s)


run_main(main)
