"""Build the twin-track mech: two triangular track units, a turntable, an
armoured torso with the pilot behind a barred window, a claw arm on the left
and a drill arm on the right. An original design; no reference picture is
copied.

  blender -b --factory-startup -P art/twin_track/build_twin_track.py
      builds the base through art/shared/base_pipeline.py and checks its joints;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops;
  ... -- --finishes=<folder>
      renders the three finishes of the built base into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - twin_track: one track unit, drawn twice, the right one turned half round;
  - twin_pelvis: the frame between the tracks and the turntable (body);
  - twin_torso: the upper body, turning on the turntable, round the core
    (body);
  - twin_arm_claw, twin_arm_drill: the left and the right arm.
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

MODELS = PROJECT / "game" / "data" / "models" / "twin_track"
MODELS_RES = "res://data/models/twin_track"
LAYOUT = HERE / "twin_track_layout.json"
BLEND = HERE / "twin_track.blend"

TRACK, PELVIS, TORSO = "twin_track", "twin_pelvis", "twin_torso"
CLAW, DRILL = "twin_arm_claw", "twin_arm_drill"
BUILD_ORDER = [TRACK, CLAW, DRILL, PELVIS, TORSO]
BODY_TYPES = [PELVIS, TORSO]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (4, 5) for z in (-1, 0)]

TRACK_X, TRACK_HALF = 1.25, 0.247
# The track's two road wheels and its top idler, as ((z, y), radius), in the
# order the belt runs over them.
WHEELS = (((-1.32, 0.44), 0.36), ((0.0, 1.18), 0.28), ((1.32, 0.44), 0.36))
LINK = 0.045
ROOF = 3.5
SHOULDER = (1.25, 3.0, 0.0)
ARM_SWING = (-20, 35)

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


def studs(s, type_id, group, name, points, axis, radius=0.026):
    put(s, type_id, group, name, bolt_heads(bmesh.new(), points, axis, radius, 0.022), "steel", solid=False)


# --- The track unit (the left one) -----------------------------------------------

def belt_path(step):
    """(point, direction) every `step` metres or less round the belt, as (z, y)
    vectors: the tangents between the three wheels and the arcs over them."""
    centres = [Vector(c) for c, _ in WHEELS]
    radii = [r + LINK * 0.8 for _, r in WHEELS]
    middle = sum(centres, Vector((0.0, 0.0))) / 3
    tangents = []
    for i in range(3):
        a, b = centres[i], centres[(i + 1) % 3]
        d = (b - a).normalized()
        n = Vector((-d.y, d.x))
        if n.dot((a + b) / 2 - middle) < 0:
            n = -n
        # The outward normal of the line tangent to both circles.
        length = (b - a).length
        tilt = math.asin((radii[i] - radii[(i + 1) % 3]) / length)
        n = (n * math.cos(tilt) + d * math.sin(tilt)).normalized()
        tangents.append((a + n * radii[i], b + n * radii[(i + 1) % 3], n))
    path = []
    for i in range(3):
        p, q, n = tangents[i]
        count = max(1, math.ceil((q - p).length / step))
        path += [(p.lerp(q, k / count), (q - p).normalized()) for k in range(count)]
        centre, radius = centres[(i + 1) % 3], radii[(i + 1) % 3]
        after = tangents[(i + 1) % 3][2]
        start, end = math.atan2(n.y, n.x), math.atan2(after.y, after.x)
        turn = (end - start + math.pi) % (2 * math.pi) - math.pi
        count = max(1, math.ceil(abs(turn) * radius / step))
        for k in range(count):
            angle = start + turn * k / count
            out = Vector((math.cos(angle), math.sin(angle)))
            along = Vector((-out.y, out.x)) * (1 if turn > 0 else -1)
            path.append((centre + out * radius, along))
    return path


def build_track(s):
    links, grousers = bmesh.new(), bmesh.new()
    middle = Vector((0.0, 0.7))
    for point, along in belt_path(0.17):
        out = Vector((-along.y, along.x))
        if out.dot(point - middle) < 0:
            out = -out
        centre = Vector((-TRACK_X, point.y, point.x))
        a, n = Vector((0.0, along.y, along.x)), Vector((0.0, out.y, out.x))
        bm_oriented_box(links, centre, (Vector((TRACK_HALF, 0.0, 0.0)), a * 0.098, n * LINK))
        lift = centre + n * LINK
        # The grousers of the ground run stop at the floor.
        if lift.y > 0.05:
            bm_oriented_box(grousers, lift, (Vector((TRACK_HALF * 0.9, 0.0, 0.0)), a * 0.032, n * 0.026))
    put(s, TRACK, "belt", "belt", links, "rubber", 0.01)
    put(s, TRACK, "belt", "grousers", grousers, "track", 0.008)
    wheels, hubs, caps = bmesh.new(), bmesh.new(), bmesh.new()
    for (z, y), r in WHEELS:
        bm_cylinder((-TRACK_X, y, z), "x", r, 0.36, segments=26, bm=wheels)
        bm_cylinder((-1.45, y, z), "x", r * 0.55, 0.06, segments=20, bm=hubs)
        bm_cylinder((-1.475, y, z), "x", r * 0.22, 0.04, segments=10, bm=caps)
    put(s, TRACK, "wheels", "road_wheels", wheels, "steel", 0.02)
    put(s, TRACK, "wheels", "hubs", hubs, "track", 0.01)
    put(s, TRACK, "wheels", "hub_caps", caps, "accent", 0.006)
    frame = [(-1.3, 0.3), (1.3, 0.3), (1.3, 0.56), (0.16, 1.2), (-0.16, 1.2), (-1.3, 0.56)]
    put(s, TRACK, "frame", "frame", bm_prism(frame, "x", -1.45, -1.004), "paint", 0.04)
    put(s, TRACK, "frame", "drive_cover", bm_cylinder((-1.452, 0.68, 0.0), "x", 0.3, 0.08, segments=24), "panel",
        0.02)
    plate = [(-0.9, 0.34), (-0.42, 0.34), (-0.22, 0.72), (-0.42, 0.8), (-0.9, 0.52)]
    put(s, TRACK, "frame", "cheeks", bm_prism([(-z, y) for z, y in plate][::-1], "x", -1.49, -1.44,
                                              bm=bm_prism(plate, "x", -1.49, -1.44)), "panel", 0.012)
    studs(s, TRACK, "frame", "frame_studs", [(-1.455, y, z) for y, z in
                                             ((0.4, -0.3), (0.4, 0.3), (0.4, -1.05), (0.4, 1.05), (1.06, 0.0))], "x",
          0.03)


# --- The pelvis ------------------------------------------------------------------

def build_pelvis(s):
    put(s, PELVIS, "hull", "hull", bm_prism([(-0.72, 0.85), (-0.45, 0.6), (0.45, 0.6), (0.72, 0.85), (0.6, 1.3),
                                             (-0.6, 1.3)], "x", -0.72, 0.72), "paint", 0.05)
    axles = bmesh.new()
    for z in (-0.45, 0.45):
        bm_cylinder((0.0, 0.78, z), "x", 0.15, 1.996, segments=18, bm=axles)
    put(s, PELVIS, "hull", "axles", axles, "steel", 0.012)
    put(s, PELVIS, "hull", "nose_plate", bm_prism([(-0.8, 0.86), (-0.66, 0.84), (-0.56, 1.28), (-0.7, 1.28)], "x",
                                                  -0.4, 0.4), "panel", 0.015)
    put(s, PELVIS, "hull", "lamps", both(lambda x, bm: bm_cylinder((x * 0.55, 1.05, -0.69), "z", 0.085, 0.1,
                                                                    segments=14, bm=bm)), "lamp", solid=False)
    put(s, PELVIS, "waist", "neck", bm_cylinder((0.0, 1.45, 0.0), "y", 0.42, 0.34, segments=26), "steel", 0.03)
    put(s, PELVIS, "waist", "turntable", bm_cylinder((0.0, 1.804, 0.0), "y", 0.68, 0.388, segments=30), "track", 0.03)
    rams = bmesh.new()
    for x in (-0.55, 0.55):
        for z in (-0.3, 0.3):
            bm_tube(rams, (x, 1.24, z), (x * 0.85, 1.68, z * 0.85), 0.06, segments=10)
    put(s, PELVIS, "waist", "rams", rams, "accent")
    studs(s, PELVIS, "hull", "hull_studs", [(x, 1.1, z) for x in (-0.732, 0.732) for z in (-0.4, 0.0, 0.4)], "x",
          0.035)


# --- The torso -------------------------------------------------------------------

def build_torso(s):
    sides = both(lambda x, bm: span(bm, x * 0.503, x * 0.96, 2.004, 3.01, -0.497, 0.497))
    put(s, TORSO, "shell", "sides", sides, "paint", 0.04)
    chest = [(-1.05, 2.004), (-0.503, 2.004), (-0.503, 3.01), (-0.98, 3.01), (-1.3, 2.62), (-1.3, 2.3)]
    put(s, TORSO, "shell", "chest", bm_prism(chest, "x", -0.82, 0.82), "paint", 0.06)
    back = [(0.503, 2.004), (0.92, 2.004), (0.994, 2.25), (0.994, 3.01), (0.503, 3.01)]
    put(s, TORSO, "shell", "back", bm_prism(back, "x", -0.82, 0.82), "paint", 0.05)
    roof = [(-0.96, 3.006), (0.994, 3.006), (0.994, 3.36), (0.7, ROOF), (-0.62, ROOF), (-0.96, 3.2)]
    put(s, TORSO, "roof", "roof", bm_prism(roof, "x", -0.96, 0.96), "panel", 0.05)

    # The pilot's window in the chest, behind bars under a brow.
    put(s, TORSO, "window", "window_frame", box(bmesh.new(), (-0.46, 2.36, -1.34), (0.46, 2.76, -1.24)), "track",
        0.025)
    put(s, TORSO, "window", "window", box(bmesh.new(), (-0.38, 2.43, -1.355), (0.38, 2.69, -1.34)), "glass",
        solid=False)
    bars = bmesh.new()
    for k in range(5):
        x = -0.32 + 0.16 * k
        bm_tube(bars, (x, 2.38, -1.37), (x, 2.74, -1.37), 0.022, segments=6)
    put(s, TORSO, "window", "bars", bars, "steel", solid=False)
    put(s, TORSO, "window", "brow", bm_prism([(-1.4, 2.74), (-1.08, 2.83), (-1.09, 2.92), (-1.42, 2.82)], "x",
                                             -0.56, 0.56), "steel", 0.012)
    put(s, TORSO, "window", "chin_lamps", both(lambda x, bm: bm_cylinder((x * 0.62, 2.22, -1.27), "z", 0.085, 0.1,
                                                                          segments=14, bm=bm)), "lamp", solid=False)
    teeth = bmesh.new()
    for k in range(9):
        x = -0.64 + 0.16 * k
        bm_tube(teeth, (x, 2.2, -1.14), (x, 2.05, -1.36), 0.05, segments=6, radius_end=0.008)
    put(s, TORSO, "window", "teeth", teeth, "steel")

    # Shoulder bosses, back pack with stacks, roof clutter and armour.
    bosses = both(lambda x, bm: bm_cylinder((x * 0.9775, SHOULDER[1], SHOULDER[2]), "x", 0.27, 0.043, segments=22,
                                            bm=bm))
    put(s, TORSO, "shoulders", "bosses", bosses, "track", 0.008)
    for x, name in ((-1, "left"), (1, "right")):
        stack = bm_cylinder((x * 0.56, 3.6, 0.78), "y", 0.11, 0.9, segments=14)
        bm_cylinder((x * 0.56, 4.02, 0.78), "y", 0.15, 0.12, segments=14, bm=stack)
        put(s, TORSO, f"stack_{name}", f"stack_{name}", stack, "steel", 0.01)
    put(s, TORSO, "roof", "hatch", bm_cylinder((-0.3, ROOF + 0.04, -0.2), "y", 0.24, 0.1, segments=18), "steel",
        0.015)
    put(s, TORSO, "roof", "searchlight", box(bmesh.new(), (0.24, 3.49, -0.6), (0.6, 3.74, -0.34)), "track", 0.035)
    put(s, TORSO, "roof", "searchlight_lens", bm_cylinder((0.42, 3.62, -0.615), "z", 0.095, 0.035, segments=16),
        "lamp", solid=False)
    vents = bmesh.new()
    for k in range(5):
        span(vents, -0.6, 0.6, 2.3 + 0.13 * k, 2.36 + 0.13 * k, 0.99, 1.03)
    put(s, TORSO, "shell", "vents", vents, "track", 0.008)
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        span(plates, x * 0.95, x * 0.972, 2.06, 2.66, -0.45, 0.45)
        dots += [(x * 0.975, y, z) for y in (2.14, 2.58) for z in (-0.36, 0.0, 0.36)]
    put(s, TORSO, "shell", "side_plates", plates, "panel", 0.012)
    studs(s, TORSO, "shell", "side_studs", dots, "x")
    hoses = bmesh.new()
    for x in (-1, 1):
        bm_pipe(hoses, [(x * 0.78, 2.2, -1.0), (x * 0.9, 2.08, -0.7), (x * 0.86, 2.09, 0.3), (x * 0.7, 2.18, 0.7)],
                0.055, segments=10, bend=0.16)
    put(s, TORSO, "shell", "hoses", hoses, "track", solid=False)


# --- The arms --------------------------------------------------------------------

def beam(bm, a, b_, width, thick, x):
    """A bar from (z, y) a to b_ at x, `width` across and `thick` in the arm's
    plane."""
    p, q = Vector((x, a[1], a[0])), Vector((x, b_[1], b_[0]))
    along = q - p
    normal = along.cross(Vector((1.0, 0.0, 0.0))).normalized()
    bm_oriented_box(bm, (p + q) / 2, (along / 2, Vector((width / 2, 0.0, 0.0)), normal * (thick / 2)))
    return bm


ELBOW, WRIST = (0.12, 2.32), (-0.86, 2.14)


def build_arm(s, type_id, side):
    x = side * SHOULDER[0]
    out = side * (SHOULDER[0] + 0.1)
    put(s, type_id, "shoulder", "shoulder_drum", bm_cylinder((x - side * 0.02, 3.0, 0.0), "x", 0.3, 0.452,
                                                             segments=24), "track", 0.02)
    pauldron = [(-0.46, 3.0), (0.46, 3.0), (0.4, 3.4), (0.16, 3.52), (-0.16, 3.52), (-0.4, 3.4)]
    put(s, type_id, "shoulder", "pauldron", bm_prism(pauldron, "x", min(side * 1.12, side * 1.62),
                                                     max(side * 1.12, side * 1.62)), "paint", 0.06)
    spikes = bmesh.new()
    for z in (-0.24, 0.0, 0.24):
        bm_tube(spikes, (side * 1.56, 3.4, z), (side * 1.8, 3.62, z), 0.07, segments=8, radius_end=0.008)
    put(s, type_id, "shoulder", "pauldron_spikes", spikes, "steel", solid=False)
    put(s, type_id, "upper", "upper_arm", beam(bmesh.new(), (0.0, 3.0), ELBOW, 0.26, 0.26, out), "steel", 0.035)
    put(s, type_id, "upper", "elbow", bm_cylinder((out, ELBOW[1], ELBOW[0]), "x", 0.2, 0.36, segments=20), "track",
        0.02)
    put(s, type_id, "upper", "elbow_hub", bm_cylinder((out, ELBOW[1], ELBOW[0]), "x", 0.09, 0.44, segments=10),
        "accent", 0.01)
    put(s, type_id, "fore", "forearm", beam(bmesh.new(), ELBOW, WRIST, 0.46, 0.5, out), "paint", 0.09)
    put(s, type_id, "fore", "forearm_plate", beam(bmesh.new(), (-0.14, 2.52), (-0.66, 2.43), 0.5, 0.1, out),
        "panel", 0.025)
    ram = bm_tube(bmesh.new(), (out, 2.8, 0.2), (out, 2.3, -0.3), 0.055, segments=10)
    put(s, type_id, "upper", "ram", ram, "accent")
    put(s, type_id, "tool", "wrist", bm_cylinder((out, WRIST[1], WRIST[0] - 0.08), "z", 0.23, 0.22, segments=20),
        "track", 0.02)
    z, y = WRIST[0] - 0.18, WRIST[1]
    if type_id == CLAW:
        fingers = bmesh.new()
        for dx, dy in ((0.0, 0.16), (-0.15, -0.1), (0.15, -0.1)):
            root = (out + dx * 0.7, y + dy * 0.7, z + 0.02)
            bend = (out + dx * 1.6, y + dy * 1.6, z - 0.26)
            tip = (out + dx * 0.4, y + dy * 0.4, z - 0.54)
            bm_tube(fingers, root, bend, 0.07, segments=8, radius_end=0.055)
            bm_tube(fingers, bend, tip, 0.055, segments=8, radius_end=0.008)
        put(s, type_id, "tool", "fingers", fingers, "steel", 0.006)
    else:
        put(s, type_id, "tool", "drill_collar", bm_cylinder((out, y, z - 0.06), "z", 0.22, 0.12, segments=20),
            "accent", 0.012)
        put(s, type_id, "tool", "drill", bm_cylinder((out, y, z - 0.42), "z", 0.012, 0.62, segments=20,
                                                     radius_end=0.19), "steel", 0.004)
        thread = bmesh.new()
        turns, steps = 3.5, 70
        points = []
        for k in range(steps + 1):
            t = k / steps
            radius = 0.19 * (1.0 - t) + 0.012 * t + 0.012
            angle = 2 * math.pi * turns * t
            points.append((out + radius * math.cos(angle), y + radius * math.sin(angle), z - 0.11 - 0.62 * t))
        for a, c in zip(points, points[1:]):
            bm_tube(thread, a, c, 0.022, segments=6)
        put(s, type_id, "tool", "drill_thread", thread, "track", solid=False)

    # What claims the arm's cubes: boxes strung along it.
    path = [(0.0, 3.2), (0.0, 3.0), ELBOW, WRIST, (WRIST[0] - 0.6, WRIST[1])]
    for a, c in zip(path, path[1:]):
        steps = max(1, int(math.dist(a, c) / 0.2))
        for k in range(steps + 1):
            az, ay = (a[i] + (c[i] - a[i]) * k / steps for i in (0, 1))
            low, high = sorted((side * 1.02, side * 1.48))
            s.proxy(type_id, bm_box((low, ay - 0.22, az - 0.22), (high, ay + 0.22, az + 0.22)))


# --- Armour and clutter ----------------------------------------------------------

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


def detail_torso(s):
    # Layered roof armour with its rivets, and smoke launchers on the corners.
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        span(plates, x * 0.5, x * 0.9, 3.49, 3.545, -0.52, 0.1)
        span(plates, x * 0.54, x * 0.86, 3.54, 3.585, -0.46, 0.02)
        dots += [(x * px, 3.592, z) for px in (0.6, 0.8) for z in (-0.38, -0.06)]
    put(s, TORSO, "roof", "roof_plates", plates, "paint", 0.012)
    studs(s, TORSO, "roof", "roof_studs", dots, "y")
    launchers, mouths = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        span(launchers, x * 0.52, x * 0.9, 3.34, 3.56, -0.86, -0.6)
        for k in range(3):
            px = x * (0.6 + 0.11 * k)
            bm_tube(launchers, (px, 3.48, -0.76), (px, 3.62, -0.98), 0.05, segments=8)
            bm_tube(mouths, (px, 3.6, -0.95), (px, 3.633, -1.0), 0.036, segments=8)
    put(s, TORSO, "roof", "launchers", launchers, "track", 0.01)
    put(s, TORSO, "roof", "launcher_mouths", mouths, "accent", solid=False)
    roll = bm_cylinder((0.0, 3.6, 0.72), "x", 0.13, 0.74, segments=16)
    put(s, TORSO, "roof", "bedroll", roll, "accent", 0.03, solid=False)
    straps = both(lambda x, bm: bm_cylinder((x * 0.22, 3.6, 0.72), "x", 0.14, 0.05, segments=16, bm=bm))
    put(s, TORSO, "roof", "bedroll_straps", straps, "track", solid=False)
    put(s, TORSO, "roof", "aerial", bm_tube(bmesh.new(), (-0.82, 3.34, 0.86), (-0.9, 4.3, 1.02), 0.018, segments=6),
        "track", solid=False)

    # Applique on the chest, a tow bar with chains under the chin.
    cheeks, dots = bmesh.new(), []
    for x in (-1, 1):
        span(cheeks, x * 0.52, x * 0.8, 2.36, 2.64, -1.34, -1.27)
        dots += [(x * px, y, -1.35) for px in (0.57, 0.75) for y in (2.41, 2.59)]
        span(cheeks, x * 0.6, x * 0.82, 2.72, 2.98, -1.14, -1.04)
    put(s, TORSO, "window", "cheek_plates", cheeks, "panel", 0.018)
    studs(s, TORSO, "window", "cheek_studs", dots, "z")
    put(s, TORSO, "window", "tow_bar", bm_tube(bmesh.new(), (-0.8, 2.12, -1.3), (0.8, 2.12, -1.3), 0.045,
                                               segments=10), "steel")
    mounts = both(lambda x, bm: span(bm, x * 0.62, x * 0.7, 2.08, 2.18, -1.3, -1.02))
    put(s, TORSO, "window", "tow_mounts", mounts, "track", 0.008)
    hung = bmesh.new()
    chain(hung, (-0.72, 2.12, -1.33), (0.0, 2.12, -1.33), 0.2)
    chain(hung, (0.0, 2.12, -1.33), (0.72, 2.12, -1.33), 0.2)
    put(s, TORSO, "window", "chin_chains", hung, "steel", solid=False)

    # On the back: ammunition boxes, jerrycans and the pipes to the stacks.
    crates, lids = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        span(crates, x * 0.34, x * 0.76, 2.56, 2.94, 0.99, 1.2)
        span(lids, x * 0.33, x * 0.77, 2.9, 2.96, 0.99, 1.215)
        span(lids, x * 0.51, x * 0.59, 2.56, 2.94, 1.19, 1.22)
    put(s, TORSO, "shell", "ammo_boxes", crates, "panel", 0.025)
    put(s, TORSO, "shell", "ammo_lids", lids, "track", 0.008)
    pipes = bmesh.new()
    for x in (-1, 1):
        bm_pipe(pipes, [(x * 0.3, 3.1, 0.96), (x * 0.56, 3.16, 1.12), (x * 0.56, 3.5, 1.1), (x * 0.56, 3.62, 0.8)],
                0.06, segments=10, bend=0.1)
    put(s, TORSO, "shell", "stack_pipes", pipes, "steel", solid=False)
    rails = bmesh.new()
    for x in (-1, 1):
        bm_pipe(rails, [(x * 0.94, 2.66, -0.34), (x * 0.99, 2.82, -0.34), (x * 0.99, 2.82, 0.34),
                        (x * 0.94, 2.66, 0.34)], 0.024, segments=8, bend=0.05)
    put(s, TORSO, "shell", "hand_rails", rails, "steel", solid=False)


def detail_arm(s, type_id, side):
    out = side * (SHOULDER[0] + 0.1)

    def lr(d0, d1):
        return min(side * d0, side * d1), max(side * d0, side * d1)

    # A second plate on the pauldron, ribbed, with rivets and a chain.
    cap = [(-0.3, 3.46), (0.3, 3.46), (0.13, 3.6), (-0.13, 3.6)]
    put(s, type_id, "shoulder", "pauldron_cap", bm_prism(cap, "x", *lr(1.18, 1.52)), "panel", 0.025)
    ribs = bmesh.new()
    for z in (-0.3, 0.0, 0.3):
        span(ribs, side * 1.6, side * 1.665, 3.02, 3.36, z - 0.045, z + 0.045)
    put(s, type_id, "shoulder", "pauldron_ribs", ribs, "track", 0.012)
    studs(s, type_id, "shoulder", "pauldron_studs", [(side * 1.625, 3.08, z) for z in (-0.42, -0.15, 0.15, 0.42)],
          "x", 0.034)
    put(s, type_id, "shoulder", "shoulder_hub", bm_cylinder((side * 1.49, 3.0, 0.0), "x", 0.17, 0.1, segments=12),
        "accent", 0.012)
    hung = chain(bmesh.new(), (side * 1.62, 3.03, -0.38), (side * 1.62, 3.03, 0.38), 0.26)
    put(s, type_id, "shoulder", "pauldron_chain", hung, "steel", solid=False)

    # The forearm: an outer plate, a knuckle guard, pipes and bands.
    put(s, type_id, "fore", "fore_outer", beam(bmesh.new(), (-0.1, 2.3), (-0.7, 2.18), 0.07, 0.34, out + side * 0.245),
        "panel", 0.02)
    studs(s, type_id, "fore", "fore_studs", [(out + side * 0.285, y, z) for y, z in
                                             ((2.38, -0.18), (2.2, -0.18), (2.32, -0.62), (2.14, -0.62))], "x")
    bands = bmesh.new()
    for t in (0.16, 0.84):
        z, y = (ELBOW[i] + (WRIST[i] - ELBOW[i]) * t for i in (0, 1))
        span(bands, out - 0.25, out + 0.25, y - 0.27, y + 0.27, z - 0.035, z + 0.035)
    put(s, type_id, "fore", "fore_bands", bands, "track", 0.02)
    pipes = bmesh.new()
    for dx in (-0.12, 0.12):
        bm_pipe(pipes, [(out + dx, 2.52, 0.14), (out + dx, 2.66, -0.14), (out + dx, 2.6, -0.62),
                        (out + dx, 2.34, -0.86)], 0.032, segments=8, bend=0.12)
    put(s, type_id, "fore", "fore_pipes", pipes, "track", solid=False)
    z, y = WRIST[0] - 0.08, WRIST[1]
    put(s, type_id, "tool", "knuckle_guard", span(bmesh.new(), out - 0.24, out + 0.24, y + 0.16, y + 0.28, z - 0.16,
                                                  z + 0.14), "paint", 0.03)
    spikes = bmesh.new()
    for dx in (-0.15, 0.0, 0.15):
        bm_tube(spikes, (out + dx, y + 0.26, z - 0.04), (out + dx, y + 0.42, z - 0.16), 0.04, segments=6,
                radius_end=0.006)
    put(s, type_id, "tool", "knuckle_spikes", spikes, "steel", solid=False)
    if type_id == DRILL:
        motor = bm_cylinder((out, 2.62, -0.34), "z", 0.14, 0.42, segments=16)
        for z in (-0.46, -0.34, -0.22):
            bm_cylinder((out, 2.62, z), "z", 0.165, 0.05, segments=16, bm=motor)
        put(s, type_id, "fore", "drill_motor", motor, "steel", 0.008)
    else:
        drum = bm_cylinder((out, 2.62, -0.36), "x", 0.15, 0.34, segments=18)
        put(s, type_id, "fore", "winch", drum, "steel", 0.012)
        put(s, type_id, "fore", "winch_cable",
            bm_cylinder((out, 2.62, -0.36), "x", 0.165, 0.2, segments=18), "accent", 0.01)


def detail_pelvis(s):
    # Sloped skirts front and rear, tow hooks, chains and side lockers.
    for name, z in (("front", -1.0), ("rear", 1.0)):
        skirt = bm_prism([(z * 0.6, 1.3), (z * 0.72, 1.32), (z * 0.94, 0.9), (z * 0.82, 0.88)], "x", -0.6, 0.6)
        put(s, PELVIS, "hull", f"skirt_{name}", skirt, "panel", 0.015)
        ribs = bmesh.new()
        for x in (-0.42, 0.0, 0.42):
            bm_tube(ribs, (x, 1.3, z * 0.7), (x, 0.9, z * 0.92), 0.04, segments=8)
        put(s, PELVIS, "hull", f"skirt_ribs_{name}", ribs, "track")
        hooks = both(lambda x, bm: bm_pipe(bm, [(x * 0.3, 0.78, z * 0.6), (x * 0.3, 0.74, z * 0.92),
                                                (x * 0.3, 0.86, z * 0.92)], 0.035, segments=8, bend=0.05))
        put(s, PELVIS, "hull", f"hooks_{name}", hooks, "accent", solid=False)
        hung = chain(bmesh.new(), (-0.3, 0.76, z * 0.93), (0.3, 0.76, z * 0.93), 0.24)
        put(s, PELVIS, "hull", f"chain_{name}", hung, "steel", solid=False)
    lockers = both(lambda x, bm: span(bm, x * 0.71, x * 0.9, 0.94, 1.28, -0.34, 0.34))
    put(s, PELVIS, "hull", "side_lockers", lockers, "panel", 0.025)
    latches = both(lambda x, bm: span(bm, x * 0.89, x * 0.925, 1.06, 1.18, -0.1, 0.1))
    put(s, PELVIS, "hull", "latches", latches, "track", 0.006)
    ring = bmesh.new()
    for k in range(16):
        a = 2 * math.pi * k / 16
        span(ring, 0.69 * math.cos(a) - 0.04, 0.69 * math.cos(a) + 0.04, 1.74, 1.88, 0.69 * math.sin(a) - 0.04,
             0.69 * math.sin(a) + 0.04)
    put(s, PELVIS, "waist", "ring_teeth", ring, "steel", 0.01)


def detail_track(s):
    # Armour on the frame, bolt rings and spikes on the wheels, track pins.
    upper = [(-0.34, 0.86), (0.34, 0.86), (0.16, 1.02), (-0.16, 1.02)]
    put(s, TRACK, "frame", "upper_plate", bm_prism(upper, "x", -1.48, -1.43), "panel", 0.012)
    skirt = [(-0.4, 0.3), (0.4, 0.3), (0.3, 0.46), (-0.3, 0.46)]
    put(s, TRACK, "frame", "skirt", bm_prism(skirt, "x", -1.49, -1.43), "panel", 0.012)
    studs(s, TRACK, "frame", "plate_studs", [(-1.485, y, z) for y, z in
                                             ((0.92, -0.2), (0.92, 0.2), (0.36, -0.22), (0.36, 0.22), (0.36, 0.0))],
          "x", 0.03)
    bolts, spikes = [], bmesh.new()
    for (z, y), r in WHEELS:
        bolts += [(-1.485, y + r * 0.4 * math.cos(math.pi * k / 3), z + r * 0.4 * math.sin(math.pi * k / 3))
                  for k in range(6)]
        bm_tube(spikes, (-1.48, y, z), (-1.66, y, z), 0.05, segments=8, radius_end=0.006)
    studs(s, TRACK, "wheels", "wheel_bolts", bolts, "x")
    put(s, TRACK, "wheels", "wheel_spikes", spikes, "steel", solid=False)
    pins = bmesh.new()
    for point, _ in belt_path(0.17):
        bm_cylinder((-TRACK_X - TRACK_HALF, point.y, point.x), "x", 0.028, 0.03, segments=8, bm=pins)
    put(s, TRACK, "belt", "pins", pins, "steel", solid=False)
    strut = bmesh.new()
    for z in (-0.72, 0.72):
        bm_tube(strut, (-1.47, 0.72, 0.0), (-1.47, 0.46, z), 0.04, segments=8)
    put(s, TRACK, "frame", "struts", strut, "steel")


# --- Joint checks ----------------------------------------------------------------

def check_joints(s):
    """Swings each arm on its shoulder against the torso and, with the torso
    turned right round, against the tracks; and every body type must have
    anchors."""
    def parts(type_id, matrix=Matrix.Identity(4), skip=()):
        for obj in part_objects(type_id):
            name = obj.name.split(".", 1)[1]
            if name not in skip:
                yield (name, *mesh_of(obj, matrix)[:2])

    def turned(items, matrix, about):
        return [(name, BVHTree.FromPolygons([matrix @ (v - about) + about for v in verts], faces))
                for name, verts, faces in items]

    origin = next(tuple(e["cell"]) for e in s.design
                  if e["type"] == TRACK and tuple(e["facing"]) == FORWARD)
    ground = []
    for entry in (e for e in s.design if e["type"] == TRACK):
        matrix = copy_matrix(origin, entry) if tuple(entry["facing"]) == BACKWARD else Matrix.Identity(4)
        ground += [(name, BVHTree.FromPolygons(v, f)) for name, v, f in parts(TRACK, matrix)]
    torso = [(name, BVHTree.FromPolygons(v, f)) for name, v, f in parts(TORSO, skip=("bosses",))]
    torso_parts = list(parts(TORSO))
    failures = set()
    for type_id, side in ((CLAW, -1), (DRILL, 1)):
        drawn = list(parts(type_id, skip=("shoulder_drum",)))
        shoulder = Vector((side * SHOULDER[0], SHOULDER[1], SHOULDER[2]))
        for degrees in (ARM_SWING[0], 0, ARM_SWING[1]):
            pitch = Matrix.Rotation(math.radians(degrees), 3, "X")
            posed = [(name, [pitch @ (v - shoulder) + shoulder for v in verts], faces)
                     for name, verts, faces in drawn]
            trees = [(name, BVHTree.FromPolygons(v, f)) for name, v, f in posed]
            failures |= {f"{type_id} at {degrees}: {a} / torso {b}" for a, tree in trees for b, fixed in torso
                         if tree.overlap(fixed)}
            for yaw in range(0, 360, 15):
                spin = Matrix.Rotation(math.radians(yaw), 3, "Y")
                for a, tree in turned(posed, spin, Vector((0.0, 0.0, 0.0))):
                    failures |= {f"{type_id} at {degrees}, torso {yaw}: {a} / track {b}"
                                 for b, fixed in ground if tree.overlap(fixed)}
    for yaw in range(0, 360, 15):
        spin = Matrix.Rotation(math.radians(yaw), 3, "Y")
        for a, tree in turned(torso_parts, spin, Vector((0.0, 0.0, 0.0))):
            failures |= {f"torso at {yaw}: {a} / track {b}" for b, fixed in ground if tree.overlap(fixed)}
    for line in sorted(failures)[:20]:
        print(f"FAIL joints: {line}")
    layout = json.loads(LAYOUT.read_text(encoding="utf-8"))
    for type_id in BODY_TYPES:
        print(f"anchors {type_id}: {len(layout['types'][type_id]['anchors'])}")
    bare = [t for t in BODY_TYPES if not layout["types"][t]["anchors"]]
    print(f"twin-track joint checks: {'FAIL' if failures or bare else 'PASS'} ({len(failures)} crossings, "
          f"arms {ARM_SWING[0]} to {ARM_SWING[1]} degrees, torso full turn)")


# --- Finishes --------------------------------------------------------------------

FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2-war": ({"paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
                "accent": (0.95, 0.72, 0.08), "marking": (0.90, 0.88, 0.80)}, 1.0),
    "l3-painted": ({"paint": (0.62, 0.48, 0.20), "panel": (0.74, 0.62, 0.30), "steel": (0.40, 0.41, 0.40),
                    "accent": (0.70, 0.28, 0.14), "marking": (0.94, 0.92, 0.82)}, 0.3),
}


def render_finishes(folder):
    folder = Path(folder).resolve()
    wear = dict(cel_preview.WEAR)
    for name, (colours, share) in FINISHES.items():
        cel_preview.PALETTE.update(colours)
        cel_preview.WEAR.clear()
        cel_preview.WEAR.update({slot: (min(1.0, r * share), min(1.0, c * share)) for slot, (r, c) in wear.items()})
        cel_preview.render_views(BLEND, folder, f"twin-{name}", views=("front", "side", "three_quarter"))


# --- Ports, joints, volumes and placements ---------------------------------------

def declare_ports(s):
    s.port(TORSO, "roof", (-1, 6, 0), (0.0, ROOF, 0.3), (0, 1, 0), (0, 0, -1))
    s.port(TORSO, "back", (-1, 4, 1), (0.0, 2.25, 0.994), (0, 0, 1), (0, 1, 0))
    GROUPS[(TORSO, "mark_back")] = box_corners((-0.19, 2.06, 0.994), (0.19, 2.44, 1.054))
    GROUPS[(TORSO, "mark_roof")] = box_corners((-0.19, ROOF, 0.11), (0.19, ROOF + 0.06, 0.49))


def declare_joints(s):
    s.pivot(TORSO, (0.0, 2.0, 0.0), (0, 1, 0), -180, 180, parent=PELVIS)
    for type_id, side in ((CLAW, -1), (DRILL, 1)):
        s.pivot(type_id, (side * SHOULDER[0], SHOULDER[1], SHOULDER[2]), (1, 0, 0), *ARM_SWING, parent=TORSO)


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
    profile = [(-1.73, 0.0), (1.73, 0.0), (1.73, 0.7), (0.3, 1.5), (-0.3, 1.5), (-1.73, 0.7)]
    s.proxy(TRACK, bm_prism(profile, "x", -1.5, -1.0))
    s.proxy(PELVIS, bm_box((-1.0, 0.5, -1.0), (1.0, 1.5, 1.0)))
    s.proxy(PELVIS, bm_box((-0.5, 1.5, -0.5), (0.5, 2.0, 0.5)))
    s.proxy(TORSO, bm_box((-1.0, 2.0, -1.0), (1.0, ROOF, 1.0)))
    s.proxy(TORSO, bm_box((-0.5, 2.0, -1.5), (0.5, 3.0, -1.0)))


def place_modules(s):
    """Places each type where the pipeline will find its cubes, the track
    twice, and returns the left track's cell."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    track_cell = None
    for type_id in BUILD_ORDER:
        cubes = find_cubes(type_id, claimed, 0.3 if type_id in (CLAW, DRILL, TRACK) else 0.45)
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


PREVIEW_TARGET = (0.0, 1.8, -0.2)
PREVIEW_EYES = (("front_left", (-7.8, 4.6, -9.4)), ("rear_right", (7.8, 5.0, 9.4)), ("side", (-12.5, 2.2, 0.0)),
                ("front", (0.3, 2.6, -12.0)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("twin_track", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_track(s)
    build_pelvis(s)
    build_torso(s)
    build_arm(s, CLAW, -1)
    build_arm(s, DRILL, 1)
    detail_track(s)
    detail_pelvis(s)
    detail_torso(s)
    detail_arm(s, CLAW, -1)
    detail_arm(s, DRILL, 1)
    declare_ports(s)
    declare_joints(s)
    declare_volumes(s)
    track_cell = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "twin", [(TRACK, track_cell)], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {TRACK: 0.3, CLAW: 0.3, DRILL: 0.3})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")
    check_joints(s)


run_main(main)
