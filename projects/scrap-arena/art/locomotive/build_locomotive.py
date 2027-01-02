"""Build the locomotive (#77): a steam locomotive on six huge wheels, with a
wedge pilot, a fat boiler, an arched cab with a cannon on its roof and a coal
bunker. An original design; no reference picture is copied.

  blender -b --factory-startup -P art/locomotive/build_locomotive.py
      builds the base: cubes, models, layout and .blend;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops.

With no argument the base is built through art/shared/base_pipeline.py. Its
models go beside this script, not into the game's folders: nothing of it goes
into the game while Godot is frozen. The layout still names the path they would
have there.

Coordinates are Godot's: x right, y up, -z forward, in metres. Module types, as
the parts are grouped:
  - loco_chassis: frame, axles, pilot, boards and pistons;
  - loco_boiler: boiler, smokebox, chimney, domes and pipes;
  - loco_cab: cab and coal bunker;
  - loco_wheel: one wheel, drawn six times;
  - loco_gun: the turret and cannon on the cab's roof.
"""

import math
import random
import sys
from pathlib import Path

import bmesh
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
from base_pipeline import (BACKWARD, CELL, FORWARD, BaseBuild, bm_points, box_corners, find_cubes,  # noqa: E402
                           run_main)
from cel_preview import render_preview  # noqa: E402
from modelling import (b, bm_box, bm_cylinder, bm_lathe, bm_oriented_box, bm_pipe, bm_prism,  # noqa: E402
                       bm_tube, bolt_heads, box, godot)

CHASSIS, BOILER, CAB = "loco_chassis", "loco_boiler", "loco_cab"
WHEEL, GUN = "loco_wheel", "loco_gun"

MODELS = HERE / "models"
MODELS_RES = "res://data/models/locomotive"
LAYOUT = HERE / "locomotive_layout.json"
BLEND = HERE / "locomotive.blend"
BUILD_ORDER = [WHEEL, GUN, CAB, BOILER, CHASSIS]
BODY_TYPES = [CHASSIS, BOILER, CAB]
# The firebox, inside the drum.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (4, 5) for z in (-2, -1)]

# The hubs stand at the middle of their cubes, where the game turns them.
RADIUS, HUB_X = 0.75, 1.25
AXLES = (-2.25, 1.25, 2.75)
# The drum's lowest part, the smokebox, stays above the frame's cubes.
BOILER_Y, BOILER_R = 2.48, 0.92
SIDES = (-1, 1)


def put(s, type_id, name, bm, slot, bevel=0.0, solid=True):
    s.part(type_id, name, bm, slot, bevel, solid)


def both(make):
    """One part drawn on both sides: make(side, bm) adds side -1 or 1."""
    bm = bmesh.new()
    for side in SIDES:
        make(side, bm)
    return bm


def span(bm, x0, x1, y0, y1, z0, z1):
    return box(bm, (min(x0, x1), y0, min(z0, z1)), (max(x0, x1), y1, max(z0, z1)))


def studs(s, type_id, name, points, axis, radius=0.03):
    put(s, type_id, name, bolt_heads(bmesh.new(), points, axis, radius, 0.024), "steel", solid=False)


def dome(centre, radius, height):
    """The upper half of an ellipsoid standing on a centre."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=radius)
    low = [v for v in bm.verts if v.co.z < -1e-5]
    bmesh.ops.delete(bm, geom=low, context="VERTS")
    bmesh.ops.scale(bm, vec=(1.0, 1.0, height / radius), verts=bm.verts)
    bmesh.ops.translate(bm, vec=b(*centre), verts=bm.verts)
    for face in bm.faces:
        face.smooth = True
    return bm


def merge(bm, other):
    """Adds the faces of another mesh to bm."""
    mesh = bpy.data.meshes.new("merge")
    other.to_mesh(mesh)
    other.free()
    bm.from_mesh(mesh)
    bpy.data.meshes.remove(mesh)


def arc(radius, cy, a0, a1, count):
    """Points (x, y) of an arc round (0, cy), angles from +x in degrees."""
    return [(radius * math.cos(math.radians(a0 + (a1 - a0) * i / count)),
             cy + radius * math.sin(math.radians(a0 + (a1 - a0) * i / count))) for i in range(count + 1)]


def curved_plate(z0, z1, a0, a1, radius=BOILER_R, thick=0.03, cy=BOILER_Y, count=12):
    """A plate lying on a round drum along z, between two angles."""
    outer = arc(radius + thick, cy, a0, a1, count)
    inner = arc(radius - 0.005, cy, a1, a0, count)
    return bm_prism(outer + inner, "z", z0, z1)


# --- The wheel (the front left one; the others are copies) -----------------------

def build_wheel(s):
    z = AXLES[0]
    hub = (-HUB_X, RADIUS, z)
    tyre = [(0.56, -0.21), (0.68, -0.25), (0.72, -0.21), (0.72, 0.21), (0.68, 0.25), (0.56, 0.21)]
    put(s, WHEEL, "tyre", bm_lathe(bmesh.new(), hub, tyre, 40), "rubber")
    tread = bmesh.new()
    for k in range(20):
        a = 2 * math.pi * k / 20
        for side in SIDES:
            turned = a + side * math.pi / 40
            radial = Vector((0.0, math.cos(turned), math.sin(turned)))
            around = Vector((0.0, -math.sin(turned), math.cos(turned)))
            across = (Vector((1.0, 0.0, 0.0)) + around * side * 0.45).normalized()
            centre = Vector(hub) + radial * 0.715 + Vector((side * 0.125, 0.0, 0.0))
            bm_oriented_box(tread, centre, (across * 0.12, around * 0.05, radial * 0.035))
    put(s, WHEEL, "tread", tread, "rubber", 0.01)
    rim = [(0.47, -0.2), (0.56, -0.24), (0.59, -0.2), (0.59, 0.2), (0.47, 0.18)]
    put(s, WHEEL, "rim", bm_lathe(bmesh.new(), hub, rim, 40), "paint")
    # A spoked wheel, as on rails: the one cue that says train at any distance.
    spokes = bmesh.new()
    for k in range(10):
        a = 2 * math.pi * k / 10
        radial = Vector((0.0, math.cos(a), math.sin(a)))
        around = Vector((0.0, -math.sin(a), math.cos(a)))
        centre = Vector(hub) + radial * 0.34 + Vector((-0.12, 0.0, 0.0))
        bm_oriented_box(spokes, centre, (Vector((0.05, 0.0, 0.0)), around * 0.05, radial * 0.17))
    put(s, WHEEL, "spokes", spokes, "steel", 0.012)
    put(s, WHEEL, "hub", bm_cylinder((-HUB_X - 0.1, RADIUS, z), "x", 0.2, 0.22, segments=24), "track", 0.015)
    put(s, WHEEL, "drum", bm_cylinder((-HUB_X + 0.05, RADIUS, z), "x", 0.45, 0.16, segments=32), "track", 0.01)
    put(s, WHEEL, "cap", bm_cylinder((-HUB_X - 0.24, RADIUS, z), "x", 0.09, 0.08, segments=8), "accent", 0.01)
    studs(s, WHEEL, "rim_bolts", [(-HUB_X - 0.195, RADIUS + 0.53 * math.cos(math.pi * k / 10),
                                   z + 0.53 * math.sin(math.pi * k / 10)) for k in range(20)], "x", 0.022)


# --- The chassis -----------------------------------------------------------------

def build_chassis(s):
    put(s, CHASSIS, "rails", both(lambda side, bm: span(bm, side * 0.36, side * 0.56, 0.88, 1.28, -3.2, 3.35)),
        "track", 0.025)
    axles = bmesh.new()
    for z in AXLES:
        # Two halves, so each end is one the wheel check can find.
        for side in SIDES:
            bm_tube(axles, (0.0, RADIUS, z), (side * HUB_X, RADIUS, z), 0.11, segments=14)
    put(s, CHASSIS, "axles", axles, "steel")
    springs = bmesh.new()
    for z in AXLES:
        for side in SIDES:
            for i, half in enumerate((0.5, 0.4, 0.3)):
                span(springs, side * 0.46, side * 0.58, 0.9 - 0.06 * i, 0.95 - 0.06 * i, z - half, z + half)
    put(s, CHASSIS, "leaf_springs", springs, "steel", 0.008)
    cross = bmesh.new()
    for z in (-3.0, -1.2, 0.4, 1.75, 3.25):
        span(cross, -0.38, 0.38, 0.95, 1.2, z - 0.09, z + 0.09)
    put(s, CHASSIS, "cross_members", cross, "track", 0.02)

    # The boards along both sides, with their dark edge and hanging plates.
    put(s, CHASSIS, "boards", both(lambda side, bm: span(bm, side * 0.72, side * 1.62, 1.68, 1.76, -3.3, 3.4)),
        "panel", 0.012)
    put(s, CHASSIS, "board_edges", both(lambda side, bm: span(bm, side * 1.6, side * 1.66, 1.63, 1.78, -3.3, 3.4)),
        "track", 0.01)
    studs(s, CHASSIS, "board_bolts", [(side * 1.665, 1.71, -3.15 + 0.43 * i) for side in SIDES for i in range(16)],
          "x", 0.028)

    # The sill that carries the cab and the bunker, from the boards up to them.
    sill = both(lambda side, bm: span(bm, side * 1.14, side * 1.28, 1.74, 2.0, 0.55, 3.5))
    span(sill, -1.28, 1.28, 1.74, 2.0, 3.38, 3.5)
    span(sill, -1.28, 1.28, 1.74, 2.0, 0.55, 0.67)
    put(s, CHASSIS, "cab_sill", sill, "panel", 0.02)
    put(s, CHASSIS, "deck", span(bmesh.new(), -1.14, 1.14, 1.68, 1.75, 0.55, 3.38), "track", 0.008)
    # The frame rises to the boards, which the deck and the sill rest on.
    # A post on the frame and an arm under the boards: the arm passes over the
    # wheels' rise.
    put(s, CHASSIS, "stands", both(lambda side, bm: [
        (span(bm, side * 0.5, side * 0.58, 1.2, 1.7, z - 0.1, z + 0.1),
         span(bm, side * 0.5, side * 0.76, 1.66, 1.7, z - 0.1, z + 0.1)) for z in (-3.0, -0.2, 0.9, 2.0, 3.2)]),
        "track", 0.008)
    low = bmesh.new()
    for x in (0.55, 0.95):
        bm_tube(low, (x, 0.9, 3.58), (x, 2.0, 3.58), 0.035, segments=8)
    for i in range(4):
        bm_tube(low, (0.55, 1.05 + 0.3 * i, 3.58), (0.95, 1.05 + 0.3 * i, 3.58), 0.025, segments=8)
    for y in (1.2, 1.8):
        bm_tube(low, (0.6, y, 3.48), (0.6, y, 3.58), 0.03, segments=8)
    put(s, CHASSIS, "ladder_low", low, "steel", solid=False)
    # The steam pipes' ends, down into the cylinders.
    put(s, CHASSIS, "steam_feed", both(lambda side, bm: bm_tube(bm, (side * 1.02, 2.0, -0.95),
                                                                 (side * 1.02, 1.36, -0.95), 0.085)), "steel")

    # Saddles that carry the drum on the frame.
    saddles = bmesh.new()
    for z0, z1, x in ((-2.95, -2.25, 0.56), (-0.45, 0.25, 0.72)):
        bm_prism([(-x, 1.2), (x, 1.2), (x - 0.04, 1.58), (0.04 - x, 1.58)], "z", z0, z1, bm=saddles)
    put(s, CHASSIS, "saddles", saddles, "track", 0.02)

    # Steam pistons in the gap between the front and the middle wheels.
    def piston(side, bm):
        bm_cylinder((side * 1.02, 1.12, -0.9), "z", 0.27, 0.8, segments=24, bm=bm)
        for z in (-1.32, -0.48):
            bm_cylinder((side * 1.02, 1.12, z), "z", 0.31, 0.09, segments=24, bm=bm)

    put(s, CHASSIS, "pistons", both(piston), "steel", 0.012)
    put(s, CHASSIS, "piston_rods", both(lambda side, bm: bm_tube(bm, (side * 1.02, 1.12, -0.45),
                                                                 (side * 1.02, 1.12, 0.14), 0.07)), "accent")
    put(s, CHASSIS, "crossheads", both(lambda side, bm: span(bm, side * 0.54, side * 1.12, 0.98, 1.26, 0.0, 0.18)),
        "track", 0.02)
    put(s, CHASSIS, "piston_hangers", both(lambda side, bm: span(bm, side * 0.54, side * 0.96, 1.2, 1.7, -1.1, -0.7)),
        "track", 0.02)

    # The buffer beam and the wedge pilot: the front that reads as a train and as a ram.
    # The beam's face stands 1 cm inside its cubes: on the grid line the cut would give it to the cube ahead too.
    put(s, CHASSIS, "buffer_beam", span(bmesh.new(), -1.55, 1.55, 1.16, 1.7, -3.49, -3.2), "panel", 0.03)
    put(s, CHASSIS, "buffers", both(lambda side, bm: (bm_cylinder((side * 1.05, 1.36, -3.64), "z", 0.1, 0.3, bm=bm),
                                                      bm_cylinder((side * 1.05, 1.36, -3.82), "z", 0.2, 0.08, bm=bm))),
        "steel", 0.015)
    top = [(-1.5, 1.14, -3.42), (0.0, 1.14, -3.95), (1.5, 1.14, -3.42)]
    low = [(-1.5, 0.3, -3.62), (0.0, 0.3, -4.55), (1.5, 0.3, -3.62)]
    rails = bmesh.new()
    for line, radius in ((top, 0.09), (low, 0.11)):
        for p0, p1 in zip(line, line[1:]):
            bm_tube(rails, p0, p1, radius, segments=10)
    put(s, CHASSIS, "pilot_rails", rails, "track", 0.012)
    slats = bmesh.new()
    for side in SIDES:
        for i in range(7):
            t = (i + 0.5) / 7
            upper = (side * 1.5 * (1 - t), 1.14, -3.42 - 0.53 * t)
            lower = (side * 1.5 * (1 - t), 0.3, -3.62 - 0.93 * t)
            bm_tube(slats, upper, lower, 0.065, segments=8)
    put(s, CHASSIS, "pilot_slats", slats, "paint", 0.01)
    spikes = bmesh.new()
    for side in SIDES:
        for i in range(4):
            t = (i + 0.3) / 4
            at = Vector((side * 1.5 * (1 - t), 0.3, -3.62 - 0.93 * t))
            out = Vector((side * 0.53, 0.0, -0.85)).normalized()
            bm_tube(spikes, tuple(at), tuple(at + out * 0.42), 0.085, segments=8, radius_end=0.004)
    bm_tube(spikes, (0.0, 0.3, -4.5), (0.0, 0.3, -5.05), 0.11, segments=8, radius_end=0.004)
    put(s, CHASSIS, "pilot_spikes", spikes, "steel")


# --- The boiler ------------------------------------------------------------------

def build_boiler(s):
    y = BOILER_Y
    put(s, BOILER, "drum", bm_cylinder((0.0, y, -1.18), "z", BOILER_R, 3.34, segments=48), "paint", 0.02)
    bands = bmesh.new()
    # Half rings: a disc across the drum would run through the core's cubes.
    for z in (-2.45, -1.6, -0.7, 0.2):
        for a0 in (0, 180):
            merge(bands, curved_plate(z - 0.055, z + 0.055, a0, a0 + 180, thick=0.035, count=24))
    put(s, BOILER, "bands", bands, "track", 0.012)
    studs(s, BOILER, "band_bolts", [(math.cos(math.radians(a)) * (BOILER_R + 0.05),
                                     y + math.sin(math.radians(a)) * (BOILER_R + 0.05), z)
                                    for z in (-2.45, -1.6, -0.7, 0.2) for a in (20, 55, 90, 125, 160)], "y", 0.035)
    put(s, BOILER, "smokebox", bm_cylinder((0.0, y, -3.02), "z", BOILER_R + 0.05, 0.5, segments=48), "track", 0.03)
    put(s, BOILER, "door_ring", bm_cylinder((0.0, y, -3.3), "z", 0.8, 0.08, segments=48), "steel", 0.02)
    put(s, BOILER, "door", dome((0.0, 0.0, 0.0), 0.68, 0.17), "panel")
    # The door's dome is made upright, then turned to face forward.
    bpy.data.objects[f"{BOILER}.door"].data.transform(
        Matrix.Translation(b(0.0, y, -3.33)) @ Matrix.Rotation(-math.pi / 2, 4, "X"))
    studs(s, BOILER, "door_bolts", [(0.74 * math.cos(math.pi * k / 10), y + 0.74 * math.sin(math.pi * k / 10), -3.345)
                                    for k in range(20)], "z", 0.035)
    wheel = [(0.24 * math.cos(math.pi * k / 8), y + 0.24 * math.sin(math.pi * k / 8), -3.56) for k in range(17)]
    handwheel = bm_pipe(bmesh.new(), wheel, 0.028, bend=0.02)
    for k in range(4):
        bm_tube(handwheel, (0.0, y, -3.56), wheel[k * 4], 0.022, segments=8)
    bm_tube(handwheel, (0.0, y, -3.4), (0.0, y, -3.58), 0.06)
    put(s, BOILER, "handwheel", handwheel, "accent", solid=False)

    put(s, BOILER, "lamp_housing", bm_cylinder((0.0, y + 1.17, -3.08), "z", 0.22, 0.36), "track", 0.03)
    put(s, BOILER, "lamp", bm_cylinder((0.0, y + 1.17, -3.29), "z", 0.17, 0.07), "lamp")

    stack = bmesh.new()
    top = y + BOILER_R
    bm_tube(stack, (0.0, top - 0.1, -2.6), (0.0, top + 0.14, -2.6), 0.36, segments=24, radius_end=0.25)
    bm_tube(stack, (0.0, top + 0.14, -2.6), (0.0, top + 0.34, -2.6), 0.25, segments=24)
    bm_tube(stack, (0.0, top + 0.34, -2.6), (0.0, top + 0.64, -2.6), 0.25, segments=24, radius_end=0.44)
    put(s, BOILER, "chimney", stack, "track", 0.02)
    put(s, BOILER, "chimney_lip", bm_tube(bmesh.new(), (0.0, top + 0.62, -2.6), (0.0, top + 0.73, -2.6), 0.47,
                                          segments=24), "accent", 0.025)
    for name, z, radius, height in (("steam_dome", -1.15, 0.36, 0.34), ("sand_dome", -0.25, 0.27, 0.25)):
        put(s, BOILER, f"{name}_base", bm_tube(bmesh.new(), (0.0, top - 0.12, z), (0.0, top + 0.16, z), radius,
                                               segments=24), "paint", 0.02)
        put(s, BOILER, name, dome((0.0, top + 0.15, z), radius, height), "accent")
    whistle = bm_tube(bmesh.new(), (0.3, top - 0.1, 0.2), (0.3, top + 0.45, 0.2), 0.045)
    bm_tube(whistle, (0.3, top + 0.4, 0.2), (0.3, top + 0.58, 0.2), 0.09)
    put(s, BOILER, "whistle", whistle, "accent", solid=False)

    steam = bmesh.new()
    for side in SIDES:
        bm_pipe(steam, [(side * 0.28, top + 0.34, -1.1), (side * 0.72, top + 0.14, -0.95),
                        (side * 1.02, y + 0.12, -0.95), (side * 1.02, 2.0, -0.95)], 0.085, segments=12, bend=0.3)
    put(s, BOILER, "steam_pipes", steam, "steel", solid=False)


    # A handrail on both sides.
    rail = bmesh.new()
    for side in SIDES:
        x = side * (BOILER_R + 0.17)
        bm_pipe(rail, [(x, y + 0.42, -2.9), (x, y + 0.42, 0.45)], 0.032)
        for z in (-2.45, -1.6, -0.7, 0.2):
            bm_tube(rail, (side * 0.86, y + 0.36, z), (x, y + 0.42, z), 0.028, segments=8)
    put(s, BOILER, "handrails", rail, "steel", solid=False)

    # Scavengers: one side is not the other. A fat patched pipe on the right,
    # two riveted plates on the left.
    pipe = bm_pipe(bmesh.new(), [(0.62, y - 0.1, -3.0), (1.14, y - 0.22, -2.6), (1.14, y - 0.22, 0.0),
                                 (0.8, y - 0.1, 0.36)], 0.15, segments=14, bend=0.25)
    put(s, BOILER, "side_pipe", pipe, "steel", solid=False)
    collars = bmesh.new()
    for z in (-2.3, -0.85, -0.25):
        bm_cylinder((1.14, y - 0.22, z), "z", 0.19, 0.12, bm=collars)
    put(s, BOILER, "pipe_collars", collars, "accent", 0.012)
    put(s, BOILER, "patch_high", curved_plate(-2.25, -1.75, 108, 165), "panel", 0.008)
    put(s, BOILER, "patch_low", curved_plate(-1.35, -0.85, 150, 205), "steel", 0.008)
    studs(s, BOILER, "patch_bolts", [(math.cos(math.radians(a)) * (BOILER_R + 0.045),
                                      y + math.sin(math.radians(a)) * (BOILER_R + 0.045), z)
                                     for z, a in ((-2.19, 114), (-2.19, 159), (-1.81, 114), (-1.81, 159),
                                                  (-1.29, 156), (-1.29, 199), (-0.91, 156), (-0.91, 199))], "x", 0.03)


# --- The cab and the bunker ------------------------------------------------------

def build_cab(s):
    front, back = 0.55, 2.5
    walls = both(lambda side, bm: span(bm, side * 1.16, side * 1.28, 2.0, 2.86, front, back))
    span(walls, -1.28, 1.28, 2.0, 2.86, back - 0.1, back)
    put(s, CAB, "lower_walls", walls, "panel", 0.025)
    front_wall = both(lambda side, bm: span(bm, side * 0.9, side * 1.28, 2.0, 3.05, front, front + 0.12))
    span(front_wall, -1.28, 1.28, 3.3, 3.52, front, front + 0.12)
    span(front_wall, -0.9, 0.9, 2.0, 3.3, front + 0.06, front + 0.12)
    put(s, CAB, "front_wall", front_wall, "panel", 0.02)
    put(s, CAB, "floor", span(bmesh.new(), -1.28, 1.28, 2.0, 2.08, front, back), "track", 0.01)

    posts = bmesh.new()
    for side in SIDES:
        for z in (front + 0.06, 1.55, back - 0.06):
            span(posts, side * 1.14, side * 1.3, 2.86, 3.52, z - 0.11, z + 0.11)
    put(s, CAB, "posts", posts, "panel", 0.02)
    glass = both(lambda side, bm: span(bm, side * 1.17, side * 1.2, 2.88, 3.4, front + 0.1, back - 0.1))
    span(glass, -1.16, 1.16, 2.88, 3.4, back - 0.07, back - 0.04)
    for side in SIDES:
        span(glass, side * 0.93, side * 1.18, 3.03, 3.32, front + 0.02, front + 0.05)
    put(s, CAB, "glass", glass, "glass")
    bars = bmesh.new()
    for side in SIDES:
        for z in (0.95, 1.2, 1.9, 2.2):
            bm_tube(bars, (side * 1.25, 2.88, z), (side * 1.25, 3.44, z), 0.032, segments=8)
    put(s, CAB, "window_bars", bars, "steel", solid=False)
    put(s, CAB, "sills", both(lambda side, bm: span(bm, side * 1.22, side * 1.36, 2.8, 2.92, front, back)),
        "track", 0.015)
    studs(s, CAB, "wall_bolts", [(side * 1.29, yy, front + 0.12 + 0.3 * i) for side in SIDES for yy in (2.14, 2.68)
                                 for i in range(7)], "x", 0.028)

    # An arched roof with an overhang, its edge dark.
    half = 1.46
    crown = [(half * math.cos(math.radians(a)), 3.5 + 0.48 * math.sin(math.radians(a))) for a in range(0, 181, 12)]
    put(s, CAB, "roof", bm_prism(crown, "z", front - 0.2, back + 0.25), "paint", 0.02)
    put(s, CAB, "roof_edges", both(lambda side, bm: span(bm, side * 1.42, side * 1.5, 3.44, 3.56,
                                                         front - 0.2, back + 0.25)), "track", 0.012)

    # The flat of the roof, where the gun mounts.
    put(s, CAB, "roof_deck", span(bmesh.new(), -0.8, 0.5, 3.9, 4.0, 0.9, 2.3), "track", 0.012)

    # The bunker behind, heaped with coal and scrap.
    tub = both(lambda side, bm: span(bm, side * 1.16, side * 1.3, 2.0, 2.5, back + 0.06, 3.5))
    span(tub, -1.3, 1.3, 2.0, 2.5, 3.36, 3.5)
    put(s, CAB, "bunker", tub, "panel", 0.025)
    put(s, CAB, "bunker_floor", span(bmesh.new(), -1.18, 1.18, 2.0, 2.08, back - 0.02, 3.38), "track", 0.008)
    put(s, CAB, "bunker_lip", both(lambda side, bm: span(bm, side * 1.14, side * 1.36, 2.48, 2.6, back + 0.04, 3.52)),
        "track", 0.012)
    put(s, CAB, "bunker_ribs", both(lambda side, bm: [span(bm, side * 1.3, side * 1.35, 2.02, 2.48, z - 0.04, z + 0.04)
                                                       for z in (2.82, 3.14)]), "steel", 0.01)
    heap = random.Random(77)
    coal = bmesh.new()
    for i in range(90):
        x, z = heap.uniform(-1.02, 1.02), heap.uniform(2.72, 3.28)
        high = 2.48 + 0.34 * (1 - abs(x)) + heap.uniform(-0.05, 0.08)
        made = bmesh.ops.create_icosphere(coal, subdivisions=1, radius=heap.uniform(0.11, 0.2))
        bmesh.ops.transform(coal, matrix=Matrix.Translation(b(x, high, z)) @
                            Matrix.Rotation(heap.uniform(0, 3), 4, (heap.random(), heap.random(), 1)),
                            verts=made["verts"])
    put(s, CAB, "coal", coal, "track")
    ladder = bmesh.new()
    for x in (0.55, 0.95):
        bm_pipe(ladder, [(x, 2.0, 3.58), (x, 2.75, 3.58), (x, 2.75, 3.46)], 0.035, bend=0.05)
    for i in range(2):
        bm_tube(ladder, (0.55, 2.25 + 0.3 * i, 3.58), (0.95, 2.25 + 0.3 * i, 3.58), 0.025, segments=8)
    put(s, CAB, "ladder", ladder, "steel", solid=False)
    put(s, CAB, "rear_lamps", both(lambda side, bm: bm_cylinder((side * 1.05, 2.15, 3.52), "z", 0.11, 0.08, bm=bm)),
        "lamp")
    put(s, CHASSIS, "coupler", span(bmesh.new(), -0.16, 0.16, 0.95, 1.25, 3.3, 3.75), "steel", 0.03)

    # Two drums lashed on the left board, on that side only.
    drums = bmesh.new()
    for z in (-0.25, 0.23):
        bm_tube(drums, (-1.38, 1.755, z), (-1.38, 2.48, z), 0.23, segments=20)
    put(s, CHASSIS, "drums", drums, "panel", 0.025)
    hoops = bmesh.new()
    for z in (-0.25, 0.23):
        for yy in (1.94, 2.3):
            bm_tube(hoops, (-1.38, yy, z), (-1.38, yy + 0.06, z), 0.245, segments=20)
    bm_pipe(hoops, [(-1.61, 1.75, -0.01), (-1.61, 2.28, -0.01), (-1.1, 2.28, -0.01)], 0.035)
    put(s, CHASSIS, "drum_hoops", hoops, "track", solid=False)


# --- The cannon on the roof ------------------------------------------------------

def build_gun(s):
    x = -0.18
    put(s, GUN, "ring", bm_tube(bmesh.new(), (x, 4.0, 1.55), (x, 4.22, 1.55), 0.74, segments=32), "track", 0.025)
    studs(s, GUN, "ring_bolts", [(x + 0.66 * math.cos(math.pi * k / 8), 4.24, 1.55 + 0.66 * math.sin(math.pi * k / 8))
                                 for k in range(16)], "y", 0.035)
    base = [(1.05, 4.22), (2.35, 4.22), (2.35, 4.7), (2.0, 4.82), (1.2, 4.82), (1.05, 4.62)]
    put(s, GUN, "house", bm_prism(base, "x", x - 0.56, x + 0.56), "paint", 0.03)
    put(s, GUN, "mantlet", span(bmesh.new(), x - 0.26, x + 0.26, 4.54, 4.72, 0.86, 1.1), "panel", 0.03)
    barrel = bm_tube(bmesh.new(), (x, 4.54, 0.9), (x, 4.54, -1.55), 0.14, segments=18)
    put(s, GUN, "barrel", barrel, "steel", 0.008)
    sleeve = bm_tube(bmesh.new(), (x, 4.54, 0.9), (x, 4.54, -0.05), 0.2, segments=18)
    for z in (-0.65, -0.95):
        bm_tube(sleeve, (x, 4.54, z), (x, 4.54, z - 0.13), 0.18, segments=18)
    put(s, GUN, "sleeve", sleeve, "track", 0.012)
    put(s, GUN, "muzzle", bm_box((x - 0.21, 4.38, -1.92), (x + 0.21, 4.7, -1.52)), "track", 0.035)
    put(s, GUN, "hatch", bm_tube(bmesh.new(), (x + 0.22, 4.8, 1.75), (x + 0.22, 4.92, 1.75), 0.24, segments=20),
        "steel", 0.02)
    put(s, GUN, "sight", span(bmesh.new(), x - 0.46, x - 0.2, 4.8, 4.98, 1.3, 1.55), "track", 0.02)
    put(s, GUN, "sight_glass", span(bmesh.new(), x - 0.43, x - 0.23, 4.84, 4.95, 1.27, 1.3), "glass")


def place_wheels(s):
    """Copies the front left wheel to the other five places, for the preview."""
    made = [o for o in bpy.data.objects if o.name.startswith(f"{WHEEL}.")]
    origin = b(-HUB_X, RADIUS, AXLES[0])
    for side in SIDES:
        for z in AXLES:
            if side == -1 and z == AXLES[0]:
                continue
            turn = Matrix.Rotation(math.pi if side == 1 else 0.0, 4, "Z")
            matrix = Matrix.Translation(b(side * HUB_X, RADIUS, z)) @ turn @ Matrix.Translation(-origin)
            for obj in made:
                twin = obj.copy()
                twin.matrix_world = matrix @ obj.matrix_world
                bpy.context.scene.collection.objects.link(twin)


def declare_ports(s):
    s.port(CAB, "roof", (-1, 7, 3), (-0.25, 4.0, 1.75), (0, 1, 0), (0, 0, -1))
    # The gun fills the cells over the port: its marker would be cut away.
    for obj in [o for o in bpy.data.objects if o.name.startswith(f"{CAB}.port_roof")]:
        bpy.data.objects.remove(obj)
    s.port(CHASSIS, "rear", (-1, 3, 6), (-0.25, 1.75, 3.5), (0, 0, 1), (0, 1, 0))


def shell(s, type_id, *corners):
    """One proxy box: the cubes of a type follow its shell, never its hollows."""
    x0, x1, y0, y1, z0, z1 = corners
    s.proxy(type_id, span(bmesh.new(), x0, x1, y0, y1, z0, z1))


def declare_volumes(s):
    # Each part's own box is its occupancy.
    bpy.context.view_layer.update()
    for type_id in BUILD_ORDER:
        for obj in [o for o in bpy.data.collections[type_id].objects if "slot" in o]:
            points = [godot(obj.matrix_world @ v.co) for v in obj.data.vertices]
            low = tuple(min(p[i] for p in points) for i in range(3))
            high = tuple(max(p[i] for p in points) for i in range(3))
            s.occupancy(type_id, bm_points(box_corners(low, high)), obj.name.split(".", 1)[1])

    # Everything the front wheel sweeps as it spins, steers and rides its travel.
    s.keep_clear_cylinder(WHEEL, "spin_travel", (-HUB_X, RADIUS, AXLES[0]), (1, 0, 0), 1.05, 0.65)
    s.proxy(WHEEL, bm_cylinder((-HUB_X, RADIUS, AXLES[0]), "x", RADIUS, 0.5, segments=32))

    shell(s, GUN, -1.0, 0.5, 4.0, 5.0, 1.0, 2.5)
    shell(s, GUN, -1.0, 0.5, 4.0, 4.5, 0.5, 1.0)
    shell(s, GUN, -0.5, 0.0, 4.0, 5.0, -2.0, 1.0)

    shell(s, CAB, -1.5, 1.5, 2.0, 2.5, 0.5, 2.5)
    for x0, x1 in ((-1.5, -1.0), (1.0, 1.5)):
        shell(s, CAB, x0, x1, 2.5, 3.5, 0.5, 2.5)
    shell(s, CAB, -1.0, 1.0, 2.5, 3.5, 0.5, 1.0)
    shell(s, CAB, -1.0, 1.0, 2.5, 3.5, 2.0, 2.5)
    shell(s, CAB, -1.5, 1.5, 3.5, 4.0, 0.5, 3.0)
    shell(s, CAB, -1.5, 1.5, 2.0, 2.5, 2.5, 3.5)
    shell(s, CAB, -1.0, 1.0, 2.5, 3.0, 2.5, 3.5)

    shell(s, BOILER, -1.0, 1.0, 3.0, 3.5, -3.5, 0.5)
    for x0, x1 in ((-1.0, -0.5), (0.5, 1.0)):
        shell(s, BOILER, x0, x1, 2.0, 3.0, -3.5, 0.5)
    shell(s, BOILER, 1.0, 1.5, 2.0, 2.5, -3.0, 0.5)
    shell(s, BOILER, -0.5, 0.5, 3.5, 4.0, -3.5, -2.0)
    shell(s, BOILER, -0.5, 0.5, 3.5, 4.0, -1.5, 0.0)

    shell(s, CHASSIS, -1.0, 1.0, 0.5, 1.5, -3.5, 3.5)
    for x0, x1 in ((-1.5, -1.0), (1.0, 1.5)):
        shell(s, CHASSIS, x0, x1, 1.5, 2.0, -3.5, 3.5)
        shell(s, CHASSIS, x0, x1, 0.5, 1.5, -1.5, 0.5)
    shell(s, CHASSIS, -1.0, 1.0, 1.5, 2.0, 0.5, 3.5)
    shell(s, CHASSIS, -1.5, 1.5, 0.5, 1.5, -4.0, -3.5)
    for x0, x1 in ((-1.5, -0.5), (0.5, 1.5)):
        shell(s, CHASSIS, x0, x1, 0.0, 0.5, -4.0, -3.5)
    shell(s, CHASSIS, -1.0, 1.0, 0.0, 1.0, -4.5, -4.0)
    shell(s, CHASSIS, -0.5, 0.5, 0.0, 0.5, -5.0, -4.5)
    shell(s, CHASSIS, -1.5, -1.0, 2.0, 2.5, -0.5, 0.5)


def place_modules(s):
    """Places each type where the pipeline will find its cubes."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    for type_id in BUILD_ORDER:
        cubes = find_cubes(type_id, claimed, 0.45)
        origin = tuple(min(c[i] for c in cubes) for i in range(3))
        for cell in cubes:
            claimed[cell] = type_id
        if type_id != WHEEL:
            s.place(type_id, origin, FORWARD)
            continue
        # The front left wheel as modelled, two behind it, and the right ones
        # turned round: mirrored cells, from the far end along z.
        deep = max(c[2] for c in cubes) - origin[2]
        for behind in (round((z - AXLES[0]) / CELL) for z in AXLES):
            s.place(WHEEL, (origin[0], origin[1], origin[2] + behind), FORWARD)
            s.place(WHEEL, (-origin[0] - 1, origin[1], origin[2] + behind + deep), BACKWARD)
            for c in cubes:
                claimed[(c[0], c[1], c[2] + behind)] = WHEEL
                claimed[(-c[0] - 1, c[1], c[2] + behind)] = WHEEL


def build(copies=True):
    """The uncut model in a fresh scene; returns the builder. With copies the
    other five wheels are drawn too, for a picture."""
    s = BaseBuild("locomotive", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_chassis(s)
    build_boiler(s)
    build_cab(s)
    build_gun(s)
    bpy.context.view_layer.update()
    if copies:
        place_wheels(s)
    return s


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--preview" in options:
        build()
        render_preview([], options["--preview"], "locomotive", [], (0.0, 2.2, 0.0),
                       [("side", (-14.0, 3.0, 0.0)), ("three_quarter", (-9.0, 6.0, -10.0))])
        return
    s = build(copies=False)
    declare_ports(s)
    declare_volumes(s)
    place_modules(s)
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


if __name__ == "__main__":
    run_main(main)
