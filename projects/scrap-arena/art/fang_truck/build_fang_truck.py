"""Build the fang truck: a red armoured off-roader on four very large wheels,
with a snout full of fangs, a low cab, bare machinery along its flanks, a long
tail with tanks and pipes, and a long-barrelled turret on the roof. An original
design.

  blender -b --factory-startup -P art/fang_truck/build_fang_truck.py
      builds the base through art/shared/base_pipeline.py;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops;
  ... -- --finishes=<folder>
      renders the three finishes of the built base into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - fang_wheel: one wheel, drawn four times, the right ones turned half round;
  - fang_hull: frame, axles, snout, flanks and tail (body);
  - fang_cab: the armoured cab, whose roof carries the port (body);
  - fang_turret: the turret's foot, which turns;
  - fang_gun: the sights and the long barrel, which elevate.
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

MODELS = PROJECT / "game" / "data" / "models" / "fang_truck"
MODELS_RES = "res://data/models/fang_truck"
LAYOUT = HERE / "fang_truck_layout.json"
BLEND = HERE / "fang_truck.blend"

WHEEL, HULL, CAGE = "fang_wheel", "fang_hull", "fang_cab"
TURRET, GUN = "fang_turret", "fang_gun"
ARM_TYPES = (GUN, TURRET)
BUILD_ORDER = [WHEEL, GUN, TURRET, CAGE, HULL]
BODY_TYPES = [HULL, CAGE]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-1, 0)]
CELL = 0.5

# Very large tyres. The wheel is drawn at 0.75 by 0.5 m and scaled by put().
RADIUS, HALF_TYRE = 0.9, 0.36
HUB_X, FRONT_Z, REAR_Z = 1.75, -1.75, 1.75
# The body is drawn narrower and widened by put(); the turret is drawn smaller
# and scaled by it about the foot and the trunnion.
WIDTH, TURRET_SCALE = 1.35, 1.4
HUB = RADIUS

ROOF = 2.5
FOOT = (0.0, ROOF, 0.25)
TRUNNION = (0.0, 3.584, 0.25)
DRAWN_TRUNNION = (0.0, 3.56, 0.25)
# Degrees about x: negative looks down, positive up.
ELEVATION = (-8, 40)

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
    for v in bm.verts:
        x, y, z = godot(v.co)
        if type_id == WHEEL:
            x = -HUB_X + (x + HUB_X) * HALF_TYRE / 0.25
            y = HUB + (y - HUB) * RADIUS / 0.75
            z = FRONT_Z + (z - FRONT_Z) * RADIUS / 0.75
        elif type_id in BODY_TYPES:
            x *= WIDTH
        elif type_id == TURRET:
            x, z = x * TURRET_SCALE, FOOT[2] + (z - FOOT[2]) * TURRET_SCALE
        else:
            x, y, z = (new + (value - old) * TURRET_SCALE
                       for value, old, new in zip((x, y, z), DRAWN_TRUNNION, TRUNNION))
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

    # Bare machinery along the core's flanks: a red drum, blocks and hoses.
    walls, drums, blocks, hoses, bands, dots = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        span(walls, x * 0.505, x * 0.6, 0.62, 1.497, -0.95, 1.0)
        span(walls, x * 0.36, x * 0.52, 0.86, 1.46, -0.99, -0.8)
        bm_cylinder((x * 0.76, 1.22, 0.05), "z", 0.18, 1.1, segments=14, bm=drums)
        for z in (-0.4, 0.05, 0.5):
            bm_cylinder((x * 0.76, 1.22, z), "z", 0.195, 0.06, segments=14, bm=bands)
        span(blocks, x * 0.58, x * 0.9, 0.62, 0.98, -0.45, 0.35)
        span(blocks, x * 0.58, x * 0.84, 0.62, 1.1, 0.5, 0.92)
        bm_pipe(hoses, [(x * 0.46, 1.5, -1.3), (x * 0.72, 1.3, -1.0), (x * 0.76, 1.22, -0.5)], 0.075,
                segments=10, bend=0.2)
        bm_pipe(hoses, [(x * 0.68, 0.9, -0.85), (x * 0.82, 1.06, -0.55), (x * 0.82, 0.9, -0.3)], 0.055,
                segments=8, bend=0.12)
        dots += [(x * 0.906, y, z) for y in (0.7, 0.9) for z in (-0.36, -0.1, 0.16)]
    pipes, coils, caps = bmesh.new(), bmesh.new(), bmesh.new()
    for x in (-1, 1):
        for k, y in enumerate((0.7, 0.82, 1.42)):
            bm_pipe(pipes, [(x * 0.55, y, -0.92), (x * 0.86, y, -0.7 + 0.08 * k), (x * 0.86, y, 0.8 - 0.08 * k),
                            (x * 0.55, y, 0.96)], 0.032, segments=8, bend=0.1)
        coil(coils, (x * 0.8, 1.0, -0.55), (x * 0.8, 1.0, 0.65), 0.06, 0.014, turns=14)
        bm_tube(pipes, (x * 0.8, 1.0, -0.6), (x * 0.56, 1.0, -0.6), 0.03, segments=8)
        bm_tube(pipes, (x * 0.8, 1.0, 0.68), (x * 0.56, 1.0, 0.68), 0.03, segments=8)
        for z in (-0.3, 0.0, 0.3):
            bm_cylinder((x * 0.93, 0.8, z), "x", 0.09, 0.07, segments=10, bm=caps)
    put(s, HULL, "sides", "side_pipes", pipes, "steel")
    put(s, HULL, "sides", "side_coils", coils, "accent", solid=False)
    put(s, HULL, "sides", "side_caps", caps, "steel", 0.01)
    put(s, HULL, "sides", "lower_walls", walls, "track", 0.03)
    put(s, HULL, "sides", "side_drums", drums, "paint", 0.04)
    put(s, HULL, "sides", "drum_bands", bands, "steel", 0.006)
    put(s, HULL, "sides", "side_blocks", blocks, "steel", 0.05)
    put(s, HULL, "sides", "hoses", hoses, "rubber")
    studs(s, HULL, "sides", "side_studs", dots, "x")


# --- The snout: a long hood with fangs, fused with the cab -------------------------

def fang(bm, root, tip, radius):
    return bm_tube(bm, root, tip, radius, segments=6, radius_end=0.004)


def build_snout(s):
    hood = [(-3.3, 1.5), (-3.2, 1.86), (-2.66, 1.96), (-2.52, 2.08), (-1.02, 2.3), (-1.02, 1.55),
            (-2.1, 1.5), (-2.5, 1.76), (-3.06, 1.68)]
    put(s, HULL, "snout", "hood", bm_prism(hood, "x", -0.48, 0.48), "paint", 0.05)
    cheeks, inset, dots = bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        lo, hi = min(x * 0.46, x * 0.52), max(x * 0.46, x * 0.52)
        bm_prism([(-2.5, 1.9), (-1.2, 2.12), (-1.2, 1.34), (-1.9, 1.22), (-2.3, 1.56)], "x", lo, hi, bm=cheeks)
        bm_prism([(-2.0, 1.86), (-1.4, 1.96), (-1.4, 1.5), (-1.86, 1.46)], "x", min(x * 0.515, x * 0.53),
                 max(x * 0.515, x * 0.53), bm=inset)
        dots += [(x * 0.527, y, z) for y, z in ((1.88, -2.3), (2.0, -1.62), (1.4, -1.3), (1.34, -1.86))]
        dots += [(x * 0.487, y, z) for y, z in ((1.76, -3.14), (1.84, -2.8))]
    put(s, HULL, "snout", "cheeks", cheeks, "paint", 0.025)
    put(s, HULL, "snout", "cheek_inset", inset, "rubber", 0.006)
    studs(s, HULL, "snout", "snout_studs", dots, "x")
    brow = box(bmesh.new(), (-0.34, 1.96, -2.8), (0.34, 2.14, -2.4))
    put(s, HULL, "snout", "brow", brow, "paint", 0.04)
    put(s, HULL, "snout", "snout_lens", bm_cylinder((0.0, 2.05, -2.82), "z", 0.075, 0.08, segments=14), "lamp",
        solid=False)
    teeth, blades = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        for k, length in enumerate((0.2, 0.3, 0.18, 0.24)):
            z = -2.94 + 0.19 * k
            fang(teeth, (x * 0.36, 1.7, z), (x * 0.37, 1.7 - length, z), 0.055)
        fang(teeth, (x * 0.14, 1.62, -3.2), (x * 0.14, 1.36, -3.24), 0.055)
        bm_prism([(-3.28, 1.66), (-3.04, 1.66), (-3.1, 1.2), (-3.34, 0.78)], "x", min(x * 0.36, x * 0.45),
                 max(x * 0.36, x * 0.45), bm=blades)
    put(s, HULL, "snout", "upper_fangs", teeth, "accent")
    put(s, HULL, "snout", "blade_fangs", blades, "panel", 0.012)

    chin = [(-2.98, 0.92), (-3.14, 1.14), (-2.84, 1.24), (-2.1, 1.24), (-1.6, 1.52), (-1.5, 1.1), (-2.3, 0.9)]
    put(s, HULL, "chin", "chin", bm_prism(chin, "x", -0.34, 0.34), "paint", 0.045)
    lower = bmesh.new()
    for x in (-1, 1):
        for k, length in enumerate((0.26, 0.16, 0.22)):
            z = -2.92 + 0.2 * k
            fang(lower, (x * 0.24, 1.2, z), (x * 0.24, 1.22 + length, z), 0.05)
    put(s, HULL, "chin", "lower_fangs", lower, "accent")
    put(s, HULL, "chin", "gullet", box(bmesh.new(), (-0.3, 1.16, -2.3), (0.3, 1.62, -1.5)), "rubber", 0.03)
    put(s, HULL, "neck", "neck", box(bmesh.new(), (-0.34, 0.9, -1.56), (0.34, 1.6, -1.01)), "track", 0.04)
    rods, sleeves = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        bm_tube(sleeves, (x * 0.44, 0.94, -1.3), (x * 0.46, 1.16, -1.95), 0.07, segments=10)
        bm_tube(rods, (x * 0.46, 1.16, -1.95), (x * 0.42, 1.2, -2.5), 0.04, segments=8)
    put(s, HULL, "neck", "rams", sleeves, "paint")
    put(s, HULL, "neck", "ram_rods", rods, "steel", solid=False)


# --- The long tail -------------------------------------------------------------

def build_tail(s):
    put(s, HULL, "rear", "firewall", box(bmesh.new(), (-0.5, 0.86, 0.9), (0.5, 1.497, 1.02)), "track", 0.025)
    put(s, HULL, "rear", "block", box(bmesh.new(), (-0.34, 0.84, 1.0), (0.34, 1.34, 2.1)), "track", 0.05)
    put(s, HULL, "rear", "deck", box(bmesh.new(), (-0.5, 1.34, 1.02), (0.5, 1.72, 2.5)), "paint", 0.05)
    tanks, rings, plates, dots = bmesh.new(), bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        bm_cylinder((x * 0.7, 1.3, 2.0), "z", 0.24, 0.96, segments=16, bm=tanks)
        for z in (1.66, 2.34):
            bm_cylinder((x * 0.7, 1.3, z), "z", 0.256, 0.07, segments=16, bm=rings)
        span(plates, x * 0.5, x * 0.62, 1.04, 1.68, 1.04, 1.5)
        dots += [(x * 0.627, y, z) for y in (1.14, 1.58) for z in (1.14, 1.4)]
    put(s, HULL, "rear", "tanks", tanks, "paint", 0.04)
    put(s, HULL, "rear", "tank_rings", rings, "steel", 0.006)
    put(s, HULL, "rear", "side_plates", plates, "paint", 0.03)
    studs(s, HULL, "rear", "tail_studs", dots, "x")

    put(s, HULL, "pack", "pack", box(bmesh.new(), (-0.42, 1.72, 1.08), (0.42, 2.26, 1.64)), "paint", 0.07)
    cans, lenses = bmesh.new(), bmesh.new()
    for x, z in ((-0.24, 1.24), (0.24, 1.44)):
        bm_cylinder((x, 2.34, z), "y", 0.11, 0.2, segments=14, bm=cans)
    bm_cylinder((-0.46, 2.0, 1.36), "x", 0.14, 0.08, segments=14, bm=lenses)
    put(s, HULL, "pack", "pack_cans", cans, "steel", 0.012)
    put(s, HULL, "pack", "pack_lens", lenses, "glass", solid=False)
    poles, heads, grips = bmesh.new(), bmesh.new(), bmesh.new()
    for x, z, top in ((-0.3, 1.9, 2.62), (0.3, 1.9, 2.56), (0.0, 2.3, 2.74)):
        bm_tube(poles, (x, 1.7, z), (x, top, z + 0.06), 0.055, segments=10)
        bm_cylinder((x, 1.76, z), "y", 0.1, 0.1, segments=12, bm=grips)
        span(heads, x - 0.1, x + 0.1, top - 0.08, top + 0.1, z - 0.03, z + 0.15)
    put(s, HULL, "poles", "poles", poles, "paint")
    put(s, HULL, "poles", "pole_heads", heads, "steel", 0.025)
    put(s, HULL, "poles", "pole_feet", grips, "track", 0.012)


    put(s, HULL, "tail", "tail_box", box(bmesh.new(), (-0.62, 0.66, 2.3), (0.62, 1.24, 2.62)), "paint", 0.04)
    slats = bmesh.new()
    for k in range(9):
        x = -0.44 + 0.11 * k
        span(slats, x - 0.025, x + 0.025, 0.78, 1.14, 2.61, 2.64)
    put(s, HULL, "tail", "tail_grille", slats, "rubber", 0.006)
    put(s, HULL, "tail", "tail_lamps", both(lambda x, bm: span(bm, x * 0.5, x * 0.6, 1.04, 1.14, 2.6, 2.65)),
        "lamp", solid=False)


# --- The armoured cab -------------------------------------------------------------

def build_cab(s):
    shell = [(-1.0, 1.502), (1.0, 1.502), (1.0, 2.3), (0.7, 2.44), (-0.34, 2.44), (-1.0, 2.26)]
    put(s, CAGE, "cab", "shell", bm_prism(shell, "x", -0.72, 0.72), "paint", 0.04)
    put(s, CAGE, "cab", "roof", box(bmesh.new(), (-0.5, 2.4, -0.24), (0.5, ROOF, 0.66)), "paint", 0.02)
    screen = [(-0.95, 2.27), (-0.4, 2.425), (-0.38, 2.465), (-0.96, 2.31)]
    put(s, CAGE, "cab", "windscreen", bm_prism(screen, "x", -0.56, 0.56), "glass", solid=False)
    wiper = bm_tube(bmesh.new(), (-0.3, 2.33, -0.94), (0.2, 2.47, -0.45), 0.016, segments=6)
    put(s, CAGE, "cab", "wiper", wiper, "track", solid=False)
    doors, glass, frames, haunch, dots = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), []
    for x in (-1, 1):
        lo, hi = min(x * 0.71, x * 0.79), max(x * 0.71, x * 0.79)
        bm_prism([(-0.56, 1.6), (0.2, 1.6), (0.2, 2.38), (-0.3, 2.38), (-0.56, 2.2)], "x", lo, hi, bm=doors)
        bm_prism([(0.26, 1.6), (0.94, 1.6), (0.94, 2.26), (0.68, 2.38), (0.26, 2.38)], "x", lo, hi, bm=doors)
        g = (min(x * 0.785, x * 0.802), max(x * 0.785, x * 0.802))
        bm_prism([(-0.46, 2.0), (0.1, 2.0), (0.1, 2.3), (-0.28, 2.3), (-0.46, 2.18)], "x", *g, bm=glass)
        bm_prism([(0.36, 2.0), (0.84, 2.0), (0.84, 2.22), (0.64, 2.3), (0.36, 2.3)], "x", *g, bm=glass)
        span(frames, x * 0.785, x * 0.83, 1.78, 1.86, -0.12, 0.08)
        span(haunch, x * 0.71, x * 0.94, 1.502, 1.72, -0.96, 0.96)
        dots += [(x * 0.797, y, z) for y, z in ((1.68, -0.48), (1.68, 0.12), (1.68, 0.34), (1.68, 0.86))]
    put(s, CAGE, "cab", "doors", doors, "paint", 0.022)
    put(s, CAGE, "cab", "windows", glass, "glass", solid=False)
    put(s, CAGE, "cab", "handles", frames, "steel", 0.008)
    put(s, CAGE, "cab", "running_boards", haunch, "steel", 0.04)
    studs(s, CAGE, "cab", "door_studs", dots, "x")


# --- The turret ------------------------------------------------------------------

def build_turret(s):
    put(s, TURRET, "foot", "drum", bm_cylinder((0.0, ROOF + 0.08, FOOT[2]), "y", 0.3, 0.16, segments=20),
        "track", 0.025)
    put(s, TURRET, "foot", "post", bm_cylinder((0.0, 3.0, FOOT[2]), "y", 0.15, 0.76, segments=14), "paint", 0.025)
    yoke = box(bmesh.new(), (-0.32, 3.3, 0.12), (0.32, 3.499, 0.38))
    put(s, TURRET, "foot", "yoke", yoke, "steel", 0.03)

    put(s, GUN, "mount", "trunnion", bm_cylinder(DRAWN_TRUNNION, "x", 0.06, 0.56, segments=12), "track", 0.01)
    put(s, GUN, "mount", "cradle", box(bmesh.new(), (-0.14, 3.55, -0.05), (0.14, 3.8, 0.66)), "paint", 0.04)
    hoods, lenses = bmesh.new(), bmesh.new()
    for x in (-0.4, -0.18):
        span(hoods, x - 0.11, x + 0.11, 3.58, 3.88, -0.4, 0.2)
        bm_cylinder((x, 3.73, -0.41), "z", 0.075, 0.03, segments=14, bm=lenses)
    put(s, GUN, "sights", "sight_boxes", hoods, "steel", 0.035)
    put(s, GUN, "sights", "sight_lenses", lenses, "glass", solid=False)
    put(s, GUN, "barrel", "receiver", box(bmesh.new(), (0.06, 3.6, -0.5), (0.3, 3.82, 0.3)), "paint", 0.035)
    put(s, GUN, "barrel", "barrel", bm_cylinder((0.18, 3.71, -1.25), "z", 0.042, 1.5, segments=10), "track", 0.006)
    sleeves = bmesh.new()
    for z in (-0.6, -0.9, -1.96):
        bm_cylinder((0.18, 3.71, z), "z", 0.07, 0.09, segments=10, bm=sleeves)
    put(s, GUN, "barrel", "barrel_sleeves", sleeves, "steel", 0.008)
    cable = bm_pipe(bmesh.new(), [(0.18, 3.7, 0.3), (0.18, 3.94, 0.56), (0.0, 3.86, 0.72), (0.0, 3.7, 0.66)], 0.022,
                    segments=8, bend=0.1)
    put(s, GUN, "mount", "cable", cable, "rubber", solid=False)


# --- Finishes --------------------------------------------------------------------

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
        cel_preview.render_views(BLEND, folder, f"fang-{name}", views=("front", "side", "three_quarter"))


# --- Ports, joints, volumes and placements ----------------------------------------

def declare_ports(s):
    s.port(CAGE, "roof", (-1, 4, 0), FOOT, (0, 1, 0), (0, 0, -1))
    s.port(HULL, "rear", (-1, 1, 4), (0.0, 0.85, 2.64), (0, 0, 1), (0, 1, 0))
    GROUPS[(CAGE, "mark_roof")] = box_corners((-0.19, ROOF, 0.06), (0.19, ROOF + 0.06, 0.44))
    GROUPS[(HULL, "mark_rear")] = box_corners((-0.19, 0.66, 2.64), (0.19, 1.04, 2.7))


def declare_joints(s):
    s.pivot(TURRET, FOOT, (0, 1, 0), -180, 180, parent=CAGE)
    s.pivot(GUN, TRUNNION, (1, 0, 0), *ELEVATION, parent=TURRET)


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
    s.keep_clear_cylinder(WHEEL, "spin_travel", (-HUB_X, HUB, FRONT_Z), (1, 0, 0), 1.14, 0.77)
    s.proxy(WHEEL, bm_cylinder((-HUB_X, HUB, FRONT_Z), "x", RADIUS, 2 * HALF_TYRE, segments=32))
    s.proxy(GUN, bm_box((-0.5, 3.5, -0.5), (0.5, 4.0, 1.0)))
    s.proxy(GUN, bm_box((0.0, 3.5, -3.0), (0.5, 4.0, -0.5)))
    s.proxy(TURRET, bm_box((-0.5, 3.0, 0.0), (0.5, 3.5, 0.5)))
    s.proxy(CAGE, bm_box((-1.0, 1.5, -1.0), (1.0, 2.5, 1.0)))
    for low, high in (((-1.0, 0.5, -1.0), (1.0, 1.5, 1.0)),
                      ((-0.5, 1.5, -3.0), (0.5, 2.5, -1.0)),
                      ((-0.5, 0.5, -3.0), (0.5, 1.5, -2.5)),
                      ((-0.5, 0.5, -3.5), (0.5, 2.0, -3.0)),
                      ((-0.5, 0.5, -2.5), (0.5, 1.5, -1.0)),
                      ((-0.5, 0.5, 1.0), (0.5, 2.0, 2.5)),
                      ((-1.0, 1.0, 1.0), (1.0, 1.5, 2.5)),
                      ((-0.5, 2.0, 1.0), (0.5, 2.5, 2.5)),
                      ((-0.5, 2.5, 1.5), (0.5, 3.0, 2.5)),
                      ((-0.5, 1.0, 2.5), (0.5, 1.5, 3.0))):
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


PREVIEW_TARGET = (0.0, 1.8, -0.2)
PREVIEW_EYES = (("front_left", (-8.6, 4.6, -10.0)), ("rear_right", (8.6, 5.0, 10.0)), ("side", (-13.5, 2.2, 0.0)),
                ("front", (0.3, 2.6, -12.5)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("fang_truck", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_frame(s)
    build_snout(s)
    build_tail(s)
    build_cab(s)
    build_turret(s)
    declare_ports(s)
    declare_joints(s)
    declare_volumes(s)
    wheel_cell = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "fang", [(WHEEL, wheel_cell)], PREVIEW_TARGET,
                       PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {t: 0.3 for t in ARM_TYPES})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
