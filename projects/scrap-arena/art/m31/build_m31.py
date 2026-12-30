"""Build the Scrap Arena M31 biped war mech: the heavy walker of
docs/scrap-arena/mech-m31-design.md, which gives its types, cells, ports and
joints.

An original design: a hull-like torso that turns on a waist, a long cannon over
its right shoulder, two arms with clamp hands, and heavy legs whose knees bend
forward.

  blender -b --factory-startup -P art/m31/build_m31.py
      builds the base through art/shared/base_pipeline.py (the glbs in
      game/data/models/m31/, art/m31/m31_layout.json and art/m31/m31.blend),
      then runs the joint checks below, prints one PASS or FAIL line for each,
      and exits 1 if any fails;
  blender -b --factory-startup -P art/m31/build_m31.py -- --preview=<folder>
      renders the uncut model with Eevee into <folder> and stops;
  blender -b --factory-startup -P art/m31/build_m31.py -- --finishes=<folder>
      renders the saved art/m31/m31.blend in the three finishes (L1 scrap, L2
      clean industrial, L3 painted).

The cells are the ones projects/scrap-arena/evidence/m31_layout_check.py holds.
The left side is modelled and mirrored across x = 0; only the carriage and the
cannon, which the design puts on the right, are not mirrored.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis.
"""

import json
import math
import sys
from itertools import product
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
sys.path.insert(0, str(PROJECT / "evidence"))
import cel_preview  # noqa: E402
from base_pipeline import CELL, FORWARD, BaseBuild, bm_points, box_corners, inside, run_main  # noqa: E402
from m31_layout_check import build as design_cells  # noqa: E402
from modelling import (b, bm_box, bm_cylinder, bm_pipe, bm_prism, bm_tube, bolt_heads, box, godot,  # noqa: E402
                       number)

MODELS = PROJECT / "game" / "data" / "models" / "m31"
MODELS_RES = "res://data/models/m31"
LAYOUT = HERE / "m31_layout.json"
BLEND = HERE / "m31.blend"

HIPS, WAIST, TORSO = "m31_hips", "m31_waist", "m31_torso"
CARRIAGE, CANNON = "m31_carriage", "m31_cannon"
SIDE = {"l": -1, "r": 1}
LEG = ("thigh", "shin", "foot")
ARM = ("upperarm", "forearm")
CELLS = design_cells()
BUILD_ORDER = [HIPS, WAIST, TORSO, CARRIAGE, CANNON] + [f"m31_{n}_{s}" for s in "lr" for n in LEG + ARM]
BODY_TYPES = [HIPS, TORSO] + [f"m31_{n}_{s}" for s in "lr" for n in ARM]
CORE_CELLS = sorted(CELLS["core"])

# The joints (the design's table): p as (d, y, z) with d out from x = 0 on the
# paired types, the axis, the range and the parent.
HIP, KNEE, ANKLE = (0.25, 2.75), (-0.25, 1.75), (0.25, 0.32)  # as (z, y)
SHOULDER, ELBOW = (-0.25, 4.25), (-0.25, 3.25)
PIVOTS = {"thigh": ((1.25, 2.75, 0.25), -35, 35), "shin": ((1.25, 1.75, -0.25), -35, 15),
          "foot": ((1.0, 0.32, 0.25), -25, 25), "upperarm": ((1.75, 4.25, -0.25), 0, 60),
          "forearm": ((1.75, 3.25, -0.25), 0, 45)}
PARENT = {"thigh": HIPS, "shin": "thigh", "foot": "shin", "upperarm": TORSO, "forearm": "upperarm"}
CANNON_PIVOT = ((1.0, 5.25, 0.0), -15, 20)
TORSO_PIVOT = ((0.0, 3.5, 0.0), -120, 120)
LEGS_TOP = 3.0
HAND_FRONT = -2.0

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


# --- Helpers ---------------------------------------------------------------------

def mirrored(bm):
    """A copy of a bmesh mirrored across x = 0, its faces turned out again."""
    copy = bm.copy()
    bmesh.ops.transform(copy, matrix=Matrix.Scale(-1.0, 4, (1.0, 0.0, 0.0)), verts=copy.verts)
    bmesh.ops.reverse_faces(copy, faces=copy.faces)
    return copy


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
    """Adds a part and counts its vertices in the group's occupancy shape."""
    GROUPS.setdefault((type_id, group), []).extend(tuple(godot(v.co)) for v in bm.verts)
    s.part(type_id, name, bm, slot, bevel, solid)


def pair(s, segment, group, name, bm, slot, bevel=0.0, solid=True):
    """Adds a part of the left side's type, modelled at x < 0, and its mirror
    image to the right side's."""
    right = mirrored(bm)
    put(s, f"m31_{segment}_l", group, name, bm, slot, bevel, solid)
    put(s, f"m31_{segment}_r", group, name, right, slot, bevel, solid)


def abox(d0, d1, y0, y1, z0, z1, bm=None):
    """A box of the left side between two distances out from x = 0."""
    return box(bm if bm is not None else bmesh.new(), (-d1, y0, z0), (-d0, y1, z1))


def across_x(profile, d0, d1, bm=None):
    """A prism of a (z, y) profile between two distances out, on the left."""
    return bm_prism(profile, "x", -d1, -d0, bm=bm)


def drum(d0, d1, zy, radius, segments=28, bm=None):
    """A cylinder along x between two distances out, on the left, on an axis
    given as (z, y)."""
    return bm_cylinder((-(d0 + d1) / 2, zy[1], zy[0]), "x", radius, d1 - d0, segments=segments, bm=bm)


def seg_points(start, end, profile):
    """(z, y) points of a profile given as (t, w): t metres from the joint
    start towards end, w across, positive forwards when the segment runs
    down."""
    a = (Vector(end) - Vector(start)).normalized()
    across = Vector((a.y, -a.x))
    return [tuple(Vector(start) + a * t + across * w) for t, w in profile]


def both(bm_of):
    """A part drawn on both sides of a centre type: bm_of(side, bm) adds one."""
    bm = bmesh.new()
    for side in (-1, 1):
        bm_of(side, bm)
    return bm


def span_box(bm, x0, x1, y0, y1, z0, z1):
    return box(bm, (min(x0, x1), y0, z0), (max(x0, x1), y1, z1))


# --- The legs --------------------------------------------------------------------

def build_thigh(s):
    pair(s, "thigh", "hip", "hip_lug", drum(1.005, 1.495, HIP, 0.22), "track", 0.012)
    pair(s, "thigh", "hip", "hip_pin", drum(1.004, 1.55, HIP, 0.08, 16), "steel")
    pair(s, "thigh", "hip", "hip_pin_nut", drum(1.54, 1.575, HIP, 0.12, 6), "steel")
    pair(s, "thigh", "beam", "thigh_beam",
         across_x(seg_points(HIP, KNEE, [(0.05, -0.19), (0.05, 0.19), (0.72, 0.19), (0.72, -0.19)]), 1.08, 1.45),
         "track", 0.012)
    armour = seg_points(HIP, KNEE, [(0.2, 0.22), (0.62, 0.25), (0.72, 0.14), (0.72, -0.14), (0.6, -0.2),
                                    (0.2, -0.17)])
    pair(s, "thigh", "beam", "thigh_armour", across_x(armour, 1.04, 1.506), "paint", 0.025)
    patch = seg_points(HIP, KNEE, [(0.28, 0.14), (0.56, 0.16), (0.62, 0.02), (0.54, -0.1), (0.3, -0.08)])
    pair(s, "thigh", "beam", "thigh_patch", across_x(patch, 1.5, 1.522), "panel", 0.006)
    heads = bmesh.new()
    for t, w in ((0.32, 0.1), (0.54, 0.11), (0.52, -0.06), (0.33, -0.05)):
        z, y = seg_points(HIP, KNEE, [(t, w)])[0]
        bolt_heads(heads, [(-1.528, y, z)], "x", 0.022, 0.014)
    pair(s, "thigh", "beam", "thigh_bolts", heads, "steel", solid=False)
    # The knee is held from outside only: the inner side is the hips' cells.
    outline = [(KNEE[0] + 0.2 * math.cos(a), KNEE[1] + 0.2 * math.sin(a))
               for a in [math.pi + math.pi * k / 8 for k in range(9)]]
    outline += [(KNEE[0] + 0.22, 2.3), (KNEE[0] - 0.12, 2.3)]
    pair(s, "thigh", "knee_fork", "knee_tine", across_x(outline, 1.503, 1.575), "track", 0.008)
    pair(s, "thigh", "shield", "knee_shield_bracket", abox(1.503, 1.575, 1.72, 2.05, -0.51, -0.38), "track", 0.008)
    shield = [(-0.62, 1.55), (-0.506, 1.5), (-0.506, 2.2), (-0.56, 2.34), (-0.66, 2.16), (-0.69, 1.78)]
    pair(s, "thigh", "shield", "knee_shield", across_x(shield, 1.03, 1.575), "paint", 0.02)
    pair(s, "thigh", "shield", "knee_shield_lip",
         bm_tube(bmesh.new(), (-1.56, 1.84, -0.69), (-1.045, 1.84, -0.69), 0.028, segments=8), "steel", solid=False)
    stripes = bmesh.new()
    for d in (1.1, 1.28, 1.46):
        bm_tube(stripes, (-d, 1.93, -0.675), (-d + 0.07, 2.1, -0.655), 0.022, segments=6)
    pair(s, "thigh", "shield", "knee_stripes", stripes, "accent", solid=False)


def build_thigh_bulk(s):
    outer = seg_points(HIP, KNEE, [(0.1, 0.19), (0.5, 0.23), (0.66, 0.08), (0.66, -0.12), (0.45, -0.22),
                                   (0.12, -0.2)])
    pair(s, "thigh", "beam", "thigh_outer", across_x(outer, 1.505, 1.62), "paint", 0.035)
    pair(s, "thigh", "hip", "hip_hub", drum(1.56, 1.68, HIP, 0.235, 20), "steel", 0.025)
    pair(s, "thigh", "hip", "hip_hub_cap", drum(1.675, 1.715, HIP, 0.11, 8), "track", 0.008)
    pair(s, "thigh", "knee_fork", "knee_hub", drum(1.57, 1.68, KNEE, 0.21, 20), "steel", 0.025)
    pair(s, "thigh", "knee_fork", "knee_hub_cap", drum(1.675, 1.72, KNEE, 0.095, 8), "track", 0.008)
    spikes = bmesh.new()
    for d, y, z in ((1.14, 2.08, -0.6), (1.46, 2.08, -0.6), (1.3, 1.72, -0.66)):
        bm_tube(spikes, (-d, y, z), (-d, y + 0.06, z - 0.24), 0.07, segments=8, radius_end=0.008)
    pair(s, "thigh", "shield", "knee_spikes", spikes, "steel", solid=False)


def build_shin(s):
    pair(s, "shin", "knee", "knee_lug", drum(1.02, 1.495, KNEE, 0.19), "track", 0.01)
    pair(s, "shin", "knee", "knee_pin", drum(0.99, 1.585, KNEE, 0.065, 16), "steel")
    pair(s, "shin", "knee", "knee_pin_nut", drum(1.578, 1.61, KNEE, 0.1, 6), "steel")
    pair(s, "shin", "knee", "knee_cap", drum(0.97, 1.02, KNEE, 0.14, 20), "steel", 0.008)
    pair(s, "shin", "beam", "shin_beam",
         across_x(seg_points(KNEE, ANKLE, [(0.1, -0.17), (0.1, 0.17), (1.16, 0.18), (1.16, -0.16)]), 1.06, 1.45),
         "track", 0.012)
    pair(s, "shin", "beam", "ankle_pad", abox(0.8, 1.38, 0.502, 0.7, 0.04, 0.46), "track", 0.012)
    guard = seg_points(KNEE, ANKLE, [(0.4, 0.15), (0.5, 0.3), (1.02, 0.33), (1.16, 0.22), (1.16, 0.14), (0.4, 0.1)])
    pair(s, "shin", "guard", "shin_guard", across_x(guard, 0.9, 1.497), "paint", 0.02)
    lip = seg_points(KNEE, ANKLE, [(0.52, 0.31), (0.6, 0.32)])
    pair(s, "shin", "guard", "shin_guard_lip",
         bm_tube(bmesh.new(), (-0.92, lip[0][1], lip[0][0]), (-1.48, lip[0][1], lip[0][0]), 0.03, segments=8),
         "steel", solid=False)
    pair(s, "shin", "calf", "calf_tank", drum(0.82, 1.08, (0.3, 1.22), 0.17, 20), "panel", 0.015)
    pair(s, "shin", "calf", "calf_bands",
         drum(0.86, 0.9, (0.3, 1.22), 0.182, 20, bm=drum(1.0, 1.04, (0.3, 1.22), 0.182, 20)), "steel", 0.004)
    pair(s, "shin", "calf", "calf_web", abox(1.04, 1.1, 1.08, 1.36, 0.08, 0.32), "track", 0.008)
    pair(s, "shin", "calf", "shin_piston",
         bm_tube(bmesh.new(), (-1.25, 1.42, 0.2), (-1.25, 1.05, 0.4), 0.065, segments=12), "panel")
    pair(s, "shin", "calf", "shin_piston_rod",
         bm_tube(bmesh.new(), (-1.25, 1.08, 0.39), (-1.25, 0.64, 0.4), 0.038, segments=10), "steel")
    eyes = bmesh.new()
    drum(1.16, 1.34, (0.19, 1.42), 0.055, 12, bm=eyes)
    drum(1.16, 1.34, (0.39, 0.65), 0.055, 12, bm=eyes)
    pair(s, "shin", "calf", "shin_piston_eyes", eyes, "track", 0.006)
    hose = bm_pipe(bmesh.new(), [(-1.45, 1.62, -0.02), (-1.47, 1.3, 0.14), (-1.43, 0.9, 0.3), (-1.3, 0.65, 0.3)],
                   0.025, segments=8, bend=0.1)
    pair(s, "shin", "beam", "shin_hose", hose, "rubber", solid=False)


def build_shin_bulk(s):
    outer = seg_points(KNEE, ANKLE, [(0.38, 0.24), (1.0, 0.3), (1.14, 0.16), (1.14, -0.14), (0.92, -0.24),
                                     (0.4, -0.18)])
    pair(s, "shin", "guard", "shin_outer", across_x(outer, 1.495, 1.64), "paint", 0.04)
    slots = bmesh.new()
    for t in (0.66, 0.76, 0.86):
        (z0, y0), (z1, y1) = seg_points(KNEE, ANKLE, [(t, 0.14), (t + 0.02, -0.02)])
        bm_tube(slots, (-1.645, y0, z0), (-1.645, y1, z1), 0.022, segments=6)
    pair(s, "shin", "guard", "shin_slots", slots, "track", solid=False)


def build_foot(s):
    skid = [(-0.82, 0.0), (0.82, 0.0), (0.72, 0.15), (-0.72, 0.15)]
    pair(s, "foot", "sole", "outer_skid", across_x(skid, 1.478, 1.6), "panel", 0.02)
    pair(s, "foot", "ankle", "ankle_drum", drum(0.82, 1.18, ANKLE, 0.176, 32), "steel", 0.006)
    pair(s, "foot", "ankle", "ankle_pin", drum(0.74, 1.26, ANKLE, 0.06, 14), "steel")
    cheeks = bmesh.new()
    for d0, d1 in ((0.76, 0.82), (1.18, 1.24)):
        across_x([(0.05, 0.08), (0.45, 0.08), (0.37, 0.36), (0.25, 0.42), (0.13, 0.36)], d0, d1, bm=cheeks)
    pair(s, "foot", "ankle", "ankle_cheeks", cheeks, "track", 0.01)
    pair(s, "foot", "sole", "sole", abox(0.52, 1.48, 0.0, 0.08, -0.9, 0.9), "rubber", 0.015)
    pair(s, "foot", "sole", "deck", across_x([(-0.86, 0.08), (0.86, 0.08), (0.78, 0.13), (-0.76, 0.13)], 0.56, 1.44),
         "track", 0.01)
    toe = [(-0.95, 0.08), (-0.36, 0.08), (-0.36, 0.24), (-0.5, 0.3), (-0.95, 0.13)]
    toes = across_x(toe, 0.56, 0.95)
    across_x(toe, 1.05, 1.44, bm=toes)
    pair(s, "foot", "toe", "toe_plates", toes, "paint", 0.015)
    claws = bmesh.new()
    for d in (0.66, 0.85, 1.15, 1.34):
        across_x([(-1.0, 0.0), (-0.86, 0.0), (-0.86, 0.11), (-0.93, 0.1)], d - 0.045, d + 0.045, bm=claws)
    pair(s, "foot", "toe", "toe_claws", claws, "steel", 0.006)
    heel = [(0.54, 0.08), (0.98, 0.08), (0.98, 0.14), (0.78, 0.3), (0.54, 0.24)]
    pair(s, "foot", "heel", "heel_plate", across_x(heel, 0.62, 1.38), "paint", 0.015)
    rams = bmesh.new()
    for d in (0.7, 1.3):
        bm_tube(rams, (-d, 0.27, 0.16), (-d, 0.16, -0.5), 0.035, segments=10)
        bm_tube(rams, (-d, 0.27, 0.34), (-d, 0.18, 0.66), 0.035, segments=10)
    pair(s, "foot", "ankle", "foot_rams", rams, "steel", solid=False)
    heads = bmesh.new()
    bolt_heads(heads, [(-d, 0.135, z) for d in (0.62, 1.38) for z in (-0.28, -0.12, 0.5)], "y", 0.028, 0.018)
    pair(s, "foot", "sole", "foot_bolts", heads, "steel", solid=False)


# --- The hips and the waist ------------------------------------------------------

def build_hips(s):
    ring = bmesh.new()
    box(ring, (-0.98, 2.5, -1.0), (0.98, 2.998, -0.5))
    box(ring, (-0.98, 2.5, 0.5), (0.98, 2.998, 1.0))
    for side in (-1, 1):
        span_box(ring, side * 0.5, side * 0.93, 2.5, 2.998, -0.52, 0.52)
    put(s, HIPS, "ring", "hip_ring", ring, "panel", 0.02)
    lower = bmesh.new()
    bm_prism([(-0.98, 2.5), (-0.8, 2.05), (-0.5, 2.0), (-0.5, 2.5)], "x", -0.48, 0.48, bm=lower)
    bm_prism([(0.5, 2.0), (0.8, 2.05), (0.98, 2.5), (0.5, 2.5)], "x", -0.48, 0.48, bm=lower)
    for side in (-1, 1):
        span_box(lower, side * 0.5, side * 0.9, 2.08, 2.52, -0.48, 0.48)
    put(s, HIPS, "lower", "hip_lower", lower, "track", 0.02)
    put(s, HIPS, "lower", "belly_plate", box(bmesh.new(), (-0.46, 1.72, -0.502), (0.46, 2.0, 0.502)), "track", 0.03)
    ribs = both(lambda side, bm: span_box(bm, side * 0.14, side * 0.24, 1.66, 1.74, -0.4, 0.4))
    put(s, HIPS, "lower", "belly_ribs", ribs, "steel", 0.008)
    put(s, HIPS, "bearings", "hip_bearings",
        both(lambda side, bm: bm_cylinder((side * 0.96, HIP[1], HIP[0]), "x", 0.232, 0.076, segments=28, bm=bm)),
        "steel", 0.008)
    groin = bm_prism([(-0.42, 2.92), (0.42, 2.92), (0.3, 2.34), (0.0, 2.16), (-0.3, 2.34)], "z", -1.07, -0.99)
    put(s, HIPS, "front", "groin_plate", groin, "paint", 0.015)
    skirts = both(lambda side, bm: bm_prism([(side * 0.5, 2.94), (side * 0.97, 2.9), (side * 0.94, 2.38),
                                             (side * 0.55, 2.46)], "z", -1.05, -0.99, bm=bm))
    put(s, HIPS, "front", "front_skirts", skirts, "panel", 0.012)
    rear = bm_prism([(-0.9, 2.94), (0.9, 2.94), (0.72, 2.3), (-0.72, 2.3)], "z", 0.99, 1.06)
    put(s, HIPS, "rear", "rear_plate", rear, "paint", 0.015)
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, -1.075) for x in (-0.3, 0.3) for y in (2.42, 2.84)], "z", 0.028, 0.02)
    bolt_heads(heads, [(x, y, 1.066) for x in (-0.66, -0.22, 0.22, 0.66) for y in (2.84,)], "z", 0.028, 0.02)
    put(s, HIPS, "front", "hip_bolts", heads, "steel", solid=False)
    hooks = bmesh.new()
    for x in (-0.66, 0.66):
        bm_pipe(hooks, [(x - 0.09, 2.62, -1.03), (x - 0.09, 2.62, -1.12), (x + 0.09, 2.62, -1.12),
                        (x + 0.09, 2.62, -1.03)], 0.026, segments=8, bend=0.04)
    put(s, HIPS, "front", "tow_hooks", hooks, "steel", solid=False)


def build_waist(s):
    put(s, WAIST, "ring", "race_lower", bm_cylinder((0, 3.09, 0), "y", 0.92, 0.18, segments=32), "track", 0.02)
    put(s, WAIST, "ring", "race_band", bm_cylinder((0, 3.21, 0), "y", 0.95, 0.06, segments=32), "accent", 0.008)
    put(s, WAIST, "ring", "race_upper", bm_cylinder((0, 3.366, 0), "y", 0.82, 0.262, segments=32), "steel", 0.02)
    teeth = bmesh.new()
    for k in range(28):
        a = 2 * math.pi * k / 28
        bm_tube(teeth, (0.93 * math.cos(a), 3.04, 0.93 * math.sin(a)), (0.93 * math.cos(a), 3.16, 0.93 * math.sin(a)),
                0.045, segments=6)
    put(s, WAIST, "ring", "race_teeth", teeth, "steel", solid=False)
    heads = bmesh.new()
    bolt_heads(heads, [(0.885 * math.cos(math.pi * k / 8), 3.25, 0.885 * math.sin(math.pi * k / 8)) for k in range(16)],
               "y", 0.03, 0.022)
    put(s, WAIST, "ring", "race_bolts", heads, "steel", solid=False)


# --- The torso -------------------------------------------------------------------

def build_torso(s):
    hull = [(-1.32, 3.5), (1.32, 3.5), (1.5, 3.7), (1.5, 4.26), (1.3, 4.5), (-1.15, 4.5), (-1.5, 4.16),
            (-1.5, 3.72)]
    put(s, TORSO, "hull", "hull", bm_prism(hull, "x", -0.98, 0.98), "paint", 0.03)
    blocks = both(lambda side, bm: span_box(bm, side * 0.96, side * 1.43, 3.72, 4.5, -0.48, 0.48))
    put(s, TORSO, "shoulders", "shoulder_blocks", blocks, "panel", 0.03)
    bearings = both(lambda side, bm: bm_cylinder((side * 1.462, SHOULDER[1], SHOULDER[0]), "x", 0.23, 0.072,
                                                 segments=28, bm=bm))
    put(s, TORSO, "shoulders", "shoulder_bearings", bearings, "steel", 0.008)

    # The face: a visor slit in the glacis, lamps on the lower corners, a chin bar.
    put(s, TORSO, "face", "visor_frame", box(bmesh.new(), (-0.66, 4.17, -1.47), (0.14, 4.32, -1.37)), "track", 0.008)
    put(s, TORSO, "face", "visor", box(bmesh.new(), (-0.6, 4.21, -1.485), (0.08, 4.28, -1.47)), "glass", solid=False)
    brow = bm_prism([(-1.54, 4.32), (-1.3, 4.32), (-1.3, 4.38), (-1.52, 4.37)], "x", -0.72, 0.2)
    put(s, TORSO, "face", "visor_brow", brow, "steel", 0.008)
    lamps, lenses, guards = bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-1, 1):
        span_box(lamps, side * 0.6, side * 0.94, 3.66, 3.96, -1.58, -1.49)
        for y in (3.74, 3.88):
            bm_cylinder((side * 0.77, y, -1.59), "z", 0.058, 0.024, segments=14, bm=lenses)
        for x in (0.62, 0.92):
            bm_tube(guards, (side * x, 3.65, -1.59), (side * x, 3.97, -1.59), 0.018, segments=6)
        bm_tube(guards, (side * 0.6, 3.81, -1.605), (side * 0.94, 3.81, -1.605), 0.018, segments=6)
    put(s, TORSO, "face", "lamp_housings", lamps, "track", 0.012)
    put(s, TORSO, "face", "lamps", lenses, "lamp", solid=False)
    put(s, TORSO, "face", "lamp_guards", guards, "steel", solid=False)
    teeth = bmesh.new()
    for k in range(7):
        x = -0.54 + 0.18 * k
        bm_prism([(x - 0.06, 3.66), (x + 0.06, 3.66), (x, 3.54)], "z", -1.54, -1.47, bm=teeth)
    put(s, TORSO, "face", "chin_teeth", teeth, "steel", 0.004)
    put(s, TORSO, "face", "chin_bar", box(bmesh.new(), (-0.64, 3.64, -1.53), (0.64, 3.72, -1.46)), "track", 0.01)

    # Overlapping armour on the flanks, with the number and hazard stripes.
    front = both(lambda side, bm: bm_prism([(-1.36, 3.62), (-0.5, 3.58), (-0.5, 4.36), (-1.1, 4.44),
                                            (-1.42, 4.12)], "x", side * 0.97, side * 1.035, bm=bm))
    put(s, TORSO, "flanks", "cheek_plates", front, "panel", 0.012)
    rear = both(lambda side, bm: bm_prism([(0.5, 3.62), (1.3, 3.58), (1.46, 3.76), (1.46, 4.2), (1.24, 4.44),
                                           (0.5, 4.4)], "x", side * 0.97, side * 1.03, bm=bm))
    put(s, TORSO, "flanks", "engine_plates", rear, "paint", 0.012)
    stripes, slats = bmesh.new(), bmesh.new()
    for side in (-1, 1):
        for k in range(3):
            z = -1.2 + 0.2 * k
            bm_tube(stripes, (side * 1.045, 3.66, z), (side * 1.045, 3.9, z + 0.16), 0.028, segments=6)
        for k in range(5):
            y = 3.74 + 0.11 * k
            bm_tube(slats, (side * 1.045, y, 0.66), (side * 1.045, y, 1.24), 0.024, segments=6)
    put(s, TORSO, "flanks", "hazard_stripes", stripes, "accent", solid=False)
    put(s, TORSO, "flanks", "engine_slats", slats, "track", solid=False)
    digits = number(bmesh.new(), "31", (-1.037, 3.98, -0.98), (0, 0, 1), (0, 1, 0), (-1, 0, 0), 0.14, 0.26, 0.012,
                    0.07)
    number(digits, "31", (1.037, 3.98, -0.63), (0, 0, -1), (0, 1, 0), (1, 0, 0), 0.14, 0.26, 0.012, 0.07)
    put(s, TORSO, "flanks", "number", digits, "marking", solid=False)
    heads = bmesh.new()
    for side in (-1, 1):
        bolt_heads(heads, [(side * 1.042, y, z) for y, z in ((3.66, -1.32), (4.32, -1.1), (4.34, -0.56),
                                                             (3.66, -0.56), (3.68, 0.56), (4.34, 0.56),
                                                             (4.3, 1.28), (3.7, 1.32))], "x", 0.028, 0.02)
    put(s, TORSO, "flanks", "hull_bolts", heads, "steel", solid=False)

    # The deck: the commander's hatch on the left, a periscope, smoke tubes.
    put(s, TORSO, "hatch", "hatch_ring", bm_cylinder((-0.42, 4.54, -0.55), "y", 0.34, 0.08, segments=24), "steel",
        0.012)
    put(s, TORSO, "hatch", "hatch_lid", bm_cylinder((-0.42, 4.61, -0.55), "y", 0.27, 0.06, segments=24), "paint",
        0.012)
    put(s, TORSO, "hatch", "hatch_handle",
        bm_pipe(bmesh.new(), [(-0.54, 4.63, -0.55), (-0.54, 4.69, -0.55), (-0.3, 4.69, -0.55), (-0.3, 4.63, -0.55)],
                0.018, segments=8, bend=0.02), "steel", solid=False)
    put(s, TORSO, "hatch", "periscope", box(bmesh.new(), (-0.1, 4.5, -0.98), (0.14, 4.64, -0.82)), "track", 0.012)
    put(s, TORSO, "hatch", "periscope_lens", box(bmesh.new(), (-0.07, 4.55, -1.0), (0.11, 4.61, -0.98)), "glass",
        solid=False)
    tubes = bmesh.new()
    for k in range(3):
        bm_tube(tubes, (-0.9, 4.48, -0.92 + 0.14 * k), (-0.98, 4.68, -1.0 + 0.14 * k), 0.055, segments=10)
    put(s, TORSO, "smoke", "smoke_tubes", tubes, "track", solid=False)
    grille = bmesh.new()
    for k in range(6):
        z = 0.6 + 0.11 * k
        box(grille, (-0.66, 4.5, z), (0.16, 4.54, z + 0.06))
    put(s, TORSO, "rear", "engine_grille", grille, "track", 0.006)
    stacks = bm_pipe(bmesh.new(), [(-0.72, 4.3, 1.4), (-0.72, 4.3, 1.62), (-0.72, 4.98, 1.62)], 0.085, segments=14,
                     bend=0.14)
    put(s, TORSO, "rear", "exhaust", stacks, "steel", solid=False)
    put(s, TORSO, "rear", "exhaust_cap", bm_cylinder((-0.72, 5.0, 1.62), "y", 0.11, 0.05, segments=14), "track",
        solid=False)
    put(s, TORSO, "rear", "fuel_drum", bm_cylinder((0.48, 4.0, 1.66), "x", 0.19, 0.72, segments=20), "panel", 0.02,
        solid=False)
    straps = bmesh.new()
    for x in (0.26, 0.7):
        bm_cylinder((x, 4.0, 1.66), "x", 0.2, 0.05, segments=20, bm=straps)
        box(straps, (x - 0.025, 3.96, 1.49), (x + 0.025, 4.04, 1.56))
    put(s, TORSO, "rear", "drum_straps", straps, "steel", solid=False)
    put(s, TORSO, "rear", "antenna",
        bm_tube(bmesh.new(), (-0.86, 4.5, 1.2), (-0.92, 5.6, 1.36), 0.012, segments=6, radius_end=0.005), "track",
        solid=False)


def build_torso_bulk(s):
    links = bmesh.new()
    for k in range(5):
        x = -0.5 + 0.25 * k
        box(links, (x - 0.11, 3.78, -1.56), (x + 0.11, 4.08 if k != 2 else 3.82, -1.49))
    put(s, TORSO, "face", "spare_links", links, "track", 0.014)
    pins = bmesh.new()
    for y in (3.84, 4.02):
        for k in (0, 1, 3, 4):
            x = -0.5 + 0.25 * k
            bm_tube(pins, (x - 0.09, y, -1.575), (x + 0.09, y, -1.575), 0.022, segments=8)
    put(s, TORSO, "face", "spare_link_pins", pins, "steel", solid=False)
    applique = bm_prism([(-1.53, 4.16), (-1.2, 4.49), (-1.14, 4.45), (-1.47, 4.12)], "x", 0.24, 0.9)
    put(s, TORSO, "face", "glacis_plate", applique, "panel", 0.012)
    spikes = bmesh.new()
    for x in (0.34, 0.58, 0.82):
        bm_tube(spikes, (x, 4.32, -1.35), (x, 4.42, -1.52), 0.045, segments=8, radius_end=0.006)
    put(s, TORSO, "face", "glacis_spikes", spikes, "steel", solid=False)
    rolls, ties = bmesh.new(), bmesh.new()
    for side in (-1, 1):
        bm_cylinder((side * 1.17, 3.8, 0.88), "z", 0.14, 0.7, segments=16, bm=rolls)
        for z in (0.68, 1.08):
            bm_cylinder((side * 1.17, 3.8, z), "z", 0.152, 0.05, segments=16, bm=ties)
            span_box(ties, side * 0.98, side * 1.1, 3.77, 3.83, z - 0.025, z + 0.025)
    put(s, TORSO, "stowage", "bedrolls", rolls, "panel", 0.03, solid=False)
    put(s, TORSO, "stowage", "bedroll_ties", ties, "track", solid=False)
    rail = bmesh.new()
    bm_pipe(rail, [(-0.94, 4.48, 0.3), (-0.94, 4.72, 0.36), (-0.94, 4.72, 1.28), (0.3, 4.72, 1.28),
                   (0.3, 4.48, 1.28)], 0.025, segments=8, bend=0.06)
    bm_tube(rail, (-0.94, 4.48, 0.82), (-0.94, 4.72, 0.82), 0.022, segments=8)
    bm_tube(rail, (-0.32, 4.48, 1.28), (-0.32, 4.72, 1.28), 0.022, segments=8)
    put(s, TORSO, "rear", "deck_rail", rail, "steel", solid=False)
    cans = bmesh.new()
    for x in (-0.66, -0.34):
        box(cans, (x - 0.12, 4.53, 0.66), (x + 0.12, 4.82, 1.08))
    put(s, TORSO, "rear", "jerrycans", cans, "accent", 0.04, solid=False)


# --- The arms --------------------------------------------------------------------

def build_upperarm(s):
    pair(s, "upperarm", "shoulder", "shoulder_lug", drum(1.502, 1.9, SHOULDER, 0.2), "track", 0.01)
    pair(s, "upperarm", "shoulder", "shoulder_cap", drum(2.13, 2.2, SHOULDER, 0.13, 8), "steel", 0.006)
    shell = [(-0.55, 4.12), (-0.5, 4.48), (-0.3, 4.64), (0.24, 4.64), (0.46, 4.46), (0.46, 4.2), (0.3, 4.14)]
    pair(s, "upperarm", "pauldron", "pauldron", across_x(shell, 1.62, 2.14), "paint", 0.03)
    rim = bmesh.new()
    for d in (1.66, 2.1):
        bm_pipe(rim, [(-d, 4.48, -0.5), (-d, 4.66, -0.3), (-d, 4.66, 0.24), (-d, 4.47, 0.46)], 0.024, segments=8,
                bend=0.05)
    pair(s, "upperarm", "pauldron", "pauldron_rims", rim, "steel", solid=False)
    stripes = bmesh.new()
    for k in range(3):
        z = -0.36 + 0.22 * k
        bm_tube(stripes, (-2.152, 4.24, z), (-2.152, 4.5, z + 0.14), 0.03, segments=6)
    pair(s, "upperarm", "pauldron", "pauldron_stripes", stripes, "accent", solid=False)
    pair(s, "upperarm", "arm", "arm_beam", abox(1.6, 1.92, 3.55, 4.14, -0.2, -0.01), "track", 0.02)
    spikes = bmesh.new()
    for z, y in ((-0.24, 4.62), (0.02, 4.62), (0.28, 4.57)):
        bm_tube(spikes, (-1.98, y, z), (-2.1, y + 0.24, z), 0.065, segments=8, radius_end=0.008)
    pair(s, "upperarm", "pauldron", "pauldron_spikes", spikes, "steel", solid=False)
    # A flat plate over the lower cube's whole outer face, where a skin anchor
    # seats: its five rays must all meet solid.
    pair(s, "upperarm", "arm", "arm_outer",
         across_x([(-0.45, 3.55), (0.12, 3.55), (0.14, 4.14), (-0.45, 4.14)], 2.035, 2.18), "paint", 0.035)
    pair(s, "upperarm", "arm", "arm_plate", abox(1.9, 2.04, 3.56, 4.14, -0.34, -0.01), "panel", 0.02)
    pair(s, "upperarm", "elbow_fork", "elbow_bridge", abox(1.9, 2.075, 3.502, 3.68, -0.2, -0.06), "track", 0.008)
    outline = [(ELBOW[0] + 0.17 * math.cos(a), ELBOW[1] + 0.17 * math.sin(a))
               for a in [math.pi + math.pi * k / 8 for k in range(9)]]
    outline += [(ELBOW[0] + 0.17, 3.56), (ELBOW[0] - 0.12, 3.56)]
    pair(s, "upperarm", "elbow_fork", "elbow_tine", across_x(outline, 2.003, 2.075), "track", 0.006)
    hose = bm_pipe(bmesh.new(), [(-1.66, 4.1, 0.0), (-1.62, 3.86, 0.14), (-1.66, 3.62, -0.02)], 0.028, segments=8,
                   bend=0.08)
    pair(s, "upperarm", "arm", "arm_hose", hose, "rubber", solid=False)


def build_forearm(s):
    pair(s, "forearm", "elbow", "elbow_lug", drum(1.56, 1.98, ELBOW, 0.19), "track", 0.01)
    pair(s, "forearm", "elbow", "elbow_pin", drum(1.55, 2.085, ELBOW, 0.065, 14), "steel")
    pair(s, "forearm", "elbow", "elbow_pin_nut", drum(2.08, 2.11, ELBOW, 0.1, 6), "steel")
    pair(s, "forearm", "elbow", "neck", abox(1.62, 1.87, 3.12, 3.38, -0.68, -0.3), "track", 0.012)
    sleeve = [(-1.68, 3.04), (-0.74, 3.04), (-0.62, 3.14), (-0.62, 3.44), (-0.76, 3.54), (-1.56, 3.56),
              (-1.68, 3.48)]
    pair(s, "forearm", "sleeve", "sleeve", across_x(sleeve, 1.52, 1.99), "paint", 0.025)
    plate = [(-1.54, 3.12), (-0.82, 3.12), (-0.74, 3.22), (-0.74, 3.4), (-0.84, 3.47), (-1.54, 3.47)]
    pair(s, "forearm", "sleeve", "sleeve_plate", across_x(plate, 1.985, 2.02), "panel", 0.006)
    stripes = bmesh.new()
    for k in range(3):
        z = -1.46 + 0.22 * k
        bm_tube(stripes, (-1.6, 3.566, z + 0.14), (-1.755, 3.566, z), 0.02, segments=6)
        bm_tube(stripes, (-1.91, 3.566, z + 0.14), (-1.755, 3.566, z), 0.02, segments=6)
    pair(s, "forearm", "sleeve", "sleeve_chevrons", stripes, "accent", solid=False)
    rail = bm_pipe(bmesh.new(), [(-2.01, 3.3, -0.86), (-2.09, 3.3, -0.96), (-2.09, 3.3, -1.38), (-2.01, 3.3, -1.48)],
                   0.026, segments=8, bend=0.05)
    pair(s, "forearm", "sleeve", "sleeve_rail", rail, "steel", solid=False)
    heads = bmesh.new()
    bolt_heads(heads, [(-2.024, y, z) for y in (3.16, 3.43) for z in (-1.48, -0.86)], "x", 0.024, 0.016)
    pair(s, "forearm", "sleeve", "sleeve_bolts", heads, "steel", solid=False)
    # The hand: a clamp round the wrist. Nothing of it passes z = HAND_FRONT.
    pair(s, "forearm", "hand", "wrist", abox(1.55, 1.95, 3.05, 3.45, HAND_FRONT, -1.66), "steel", 0.02)
    jaws = bmesh.new()
    for d0, d1, y0, y1 in ((1.62, 1.88, 3.45, 3.52), (1.62, 1.88, 3.005, 3.05), (1.5, 1.55, 3.14, 3.36),
                           (1.95, 2.0, 3.14, 3.36)):
        abox(d0, d1, y0, y1, -1.98, -1.62, bm=jaws)
    pair(s, "forearm", "hand", "clamp_jaws", jaws, "track", 0.01)
    knuckles = bmesh.new()
    drum(1.53, 1.97, (-1.64, 3.485), 0.035, 10, bm=knuckles)
    pair(s, "forearm", "hand", "clamp_hinge", knuckles, "steel", solid=False)


# --- The carriage and the cannon -------------------------------------------------

def build_carriage(s):
    put(s, CARRIAGE, "bed", "bed", box(bmesh.new(), (0.494, 4.5, -0.46), (1.506, 4.76, 0.46)), "track", 0.025)
    cheeks = bmesh.new()
    profile = [(-0.4, 4.5), (0.4, 4.5), (0.3, 5.0), (0.14, 5.36), (-0.14, 5.36), (-0.3, 5.0)]
    for x0, x1 in ((0.4, 0.494), (1.506, 1.6)):
        bm_prism(profile, "x", x0, x1, bm=cheeks)
    put(s, CARRIAGE, "cheeks", "cheeks", cheeks, "paint", 0.015)
    heads = bmesh.new()
    for x in (0.392, 1.608):
        bolt_heads(heads, [(x, y, z) for y, z in ((4.62, -0.26), (4.62, 0.26), (4.96, 0.0))], "x", 0.035, 0.022)
    put(s, CARRIAGE, "cheeks", "cheek_bolts", heads, "steel", solid=False)


def build_cannon(s):
    x, y = 1.0, 5.25
    pin = bm_cylinder((x, y, 0.0), "x", 0.085, 1.26, segments=16)
    put(s, CANNON, "trunnion", "trunnion_pin", pin, "steel")
    mantlet = bm_prism([(-0.48, 5.08), (0.3, 5.02), (0.3, 5.56), (-0.3, 5.56), (-0.48, 5.42)], "x", 0.56, 1.44)
    put(s, CANNON, "breech", "mantlet", mantlet, "paint", 0.025)
    breech = bm_prism([(0.3, 5.05), (0.92, 5.05), (0.98, 5.14), (0.98, 5.72), (0.86, 5.8), (0.3, 5.66)], "x", 0.66,
                      1.34)
    put(s, CANNON, "breech", "breech_block", breech, "panel", 0.025)
    ribs = bmesh.new()
    for z in (0.46, 0.64, 0.82):
        box(ribs, (0.63, 5.12, z), (1.37, 5.68, z + 0.05))
    put(s, CANNON, "breech", "breech_ribs", ribs, "steel", 0.008)
    recoil, rods, yokes = bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-0.24, 0.24):
        bm_cylinder((x + side, 5.84, 0.44), "z", 0.085, 0.78, segments=14, bm=recoil)
        bm_cylinder((x + side, 5.84, -0.16), "z", 0.048, 0.5, segments=12, bm=rods)
    for z in (-0.38, 0.14, 0.8):
        box(yokes, (0.68, 5.5, z - 0.045), (1.32, 5.88, z + 0.045))
    put(s, CANNON, "recoil", "recoil_cylinders", recoil, "steel", 0.008)
    put(s, CANNON, "recoil", "recoil_rods", rods, "steel")
    put(s, CANNON, "recoil", "recoil_yokes", yokes, "track", 0.012)
    stripes = bmesh.new()
    for k in range(3):
        bm_tube(stripes, (0.79 + 0.18 * k, 5.806, 0.99), (0.67 + 0.18 * k, 5.12, 0.99), 0.022, segments=6)
    put(s, CANNON, "breech", "breech_stripes", stripes, "accent", solid=False)
    put(s, CANNON, "barrel", "barrel", bm_cylinder((x, y, -1.64), "z", 0.145, 2.4, segments=24), "steel", 0.006)
    put(s, CANNON, "barrel", "barrel_sleeve", bm_cylinder((x, y, -0.95), "z", 0.21, 0.95, segments=24), "paint", 0.02)
    collars = bmesh.new()
    for z, r in ((-0.52, 0.232), (-1.38, 0.228), (-2.02, 0.2)):
        bm_cylinder((x, y, z), "z", r, 0.09, segments=24, bm=collars)
    bm_cylinder((x, y, -2.19), "z", 0.19, 0.26, segments=24, bm=collars)
    put(s, CANNON, "barrel", "barrel_collars", collars, "track", 0.012)
    rings = bmesh.new()
    for z in (-2.5, -2.6):
        bm_cylinder((x, y, z), "z", 0.152, 0.035, segments=24, bm=rings)
    put(s, CANNON, "barrel", "kill_rings", rings, "marking")
    put(s, CANNON, "muzzle", "muzzle_brake", box(bmesh.new(), (0.77, 5.07, -2.99), (1.23, 5.43, -2.72)), "track",
        0.04)
    vanes = bmesh.new()
    for z in (-2.93, -2.82):
        box(vanes, (0.73, 5.11, z), (1.27, 5.39, z + 0.04))
    put(s, CANNON, "muzzle", "muzzle_vanes", vanes, "steel", 0.006)
    put(s, CANNON, "muzzle", "muzzle_bore", bm_cylinder((x, y, -2.992), "z", 0.1, 0.012, segments=20), "rubber",
        solid=False)


# --- Ports, pivots, occupancy, keep-clear and placements -------------------------

def declare_ports(s):
    s.port(TORSO, "cannon", (1, 8, -1), (1.0, 4.5, 0.0), (0, 1, 0), (0, 0, -1))
    s.port(TORSO, "shoulder_left", (-2, 8, -1), (-1.0, 4.5, 0.0), (0, 1, 0), (0, 0, -1))
    s.port(TORSO, "chest", (0, 7, -3), (0.0, 4.0, -1.5), (0, 0, -1), (0, 1, 0))
    s.port(TORSO, "back", (0, 7, 2), (0.0, 4.0, 1.5), (0, 0, 1), (0, 1, 0))
    s.port("m31_forearm_l", "hand_left", (-4, 6, -4), (-1.75, 3.25, HAND_FRONT), (0, 0, -1), (0, 1, 0))
    s.port("m31_forearm_r", "hand_right", (3, 6, -4), (1.75, 3.25, HAND_FRONT), (0, 0, -1), (0, 1, 0))
    # The carriage's cubes start at the cannon port, so the marker drawn there
    # would be cut away whole: it is taken off the model.
    for obj in [o for o in bpy.data.collections[TORSO].objects if o.name.startswith(f"{TORSO}.port_cannon_")]:
        bpy.data.objects.remove(obj)
    # The markers the ports draw, for the occupancy.
    for type_id, group, p, n in ((TORSO, "mark_shoulder", (-1.0, 4.5, 0.0), (0, 1, 0)),
                                 (TORSO, "mark_chest", (0.0, 4.0, -1.5), (0, 0, -1)),
                                 (TORSO, "mark_back", (0.0, 4.0, 1.5), (0, 0, 1)),
                                 ("m31_forearm_l", "mark", (-1.75, 3.25, HAND_FRONT), (0, 0, -1)),
                                 ("m31_forearm_r", "mark", (1.75, 3.25, HAND_FRONT), (0, 0, -1))):
        half = [0.19 if n[i] == 0 else 0.0 for i in range(3)]
        low = [p[i] - half[i] + min(0.0, n[i] * 0.06) for i in range(3)]
        high = [p[i] + half[i] + max(0.0, n[i] * 0.06) for i in range(3)]
        GROUPS[(type_id, group)] = box_corners(low, high)


def declare_pivots(s):
    s.pivot(TORSO, TORSO_PIVOT[0], (0, 1, 0), *TORSO_PIVOT[1:], parent=WAIST)
    s.pivot(CANNON, CANNON_PIVOT[0], (1, 0, 0), *CANNON_PIVOT[1:], parent=CARRIAGE)
    for suffix, side in SIDE.items():
        for segment, ((d, y, z), low, high) in PIVOTS.items():
            parent = PARENT[segment]
            if parent in PIVOTS:
                parent = f"m31_{parent}_{suffix}"
            s.pivot(f"m31_{segment}_{suffix}", (side * d, y, z), (1, 0, 0), low, high, parent=parent)


def occupancy_shape(points, limit=60):
    """The convex hull of a group's points, or their bounding box when the hull
    has more corners than a shape may."""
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
    for type_id in BUILD_ORDER:
        for cell in sorted(CELLS[type_id]):
            s.proxy(type_id, bm_box(tuple(c * CELL for c in cell), tuple((c + 1) * CELL for c in cell)))


def declare_keep_clear(s):
    """On the hips: for each side, a box for the thigh and one for the shin and
    the foot, at every angle of their ranges."""
    for suffix, side in SIDE.items():
        shapes = {segment: hull_of(f"m31_{segment}_{suffix}") for segment in LEG}
        for name, segments in (("thigh", ("thigh",)), ("shin", ("shin", "foot"))):
            points = list(leg_sweep(shapes, side, segments, 10))
            low = [min(p[i] for p in points) - 0.01 for i in range(3)]
            high = [max(p[i] for p in points) + 0.01 for i in range(3)]
            s.keep_clear_box(HIPS, f"{name}_{suffix}", tuple((low[i] + high[i]) / 2 for i in range(3)),
                             tuple(high[i] - low[i] for i in range(3)))


def place_modules(s):
    for type_id in BUILD_ORDER:
        s.place(type_id, tuple(min(c[i] for c in CELLS[type_id]) for i in range(3)), FORWARD)


# --- Poses -----------------------------------------------------------------------

def turn(p, axis, degrees):
    """The Blender-space turn by degrees about a design-space point and axis."""
    centre = b(*p)
    return (Matrix.Translation(centre) @ Matrix.Rotation(math.radians(degrees), 4, b(*axis))
            @ Matrix.Translation(-centre))


def chain(side, segments, angles):
    """{segment: matrix} down a limb, each joint carrying the ones after it."""
    total, poses = Matrix.Identity(4), {}
    for segment, degrees in zip(segments, angles):
        d, y, z = PIVOTS[segment][0]
        total = total @ turn((side * d, y, z), (1, 0, 0), degrees)
        poses[segment] = total
    return poses


class Shape:
    """A part's evaluated mesh, in Blender space as built."""

    def __init__(self, obj):
        depsgraph = bpy.context.evaluated_depsgraph_get()
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        self.name = obj.name.split(".", 1)[1]
        self.verts = [obj.matrix_world @ v.co for v in mesh.vertices]
        self.tris = [tuple(t.vertices) for t in mesh.loop_triangles]
        evaluated.to_mesh_clear()

    def placed(self, matrix):
        verts = [matrix @ v for v in self.verts]
        lo = Vector(min(v[i] for v in verts) for i in range(3))
        hi = Vector(max(v[i] for v in verts) for i in range(3))
        return verts, BVHTree.FromPolygons(verts, self.tris), lo, hi


def shapes_of(type_id):
    return [Shape(obj) for obj in sorted(bpy.data.collections[type_id].objects, key=lambda o: o.name) if "slot" in obj]


def hull_of(type_id):
    """Every vertex of a type's parts, reduced to its convex hull."""
    bm = bmesh.new()
    for shape in shapes_of(type_id):
        for v in shape.verts:
            bm.verts.new(v)
    result = bmesh.ops.convex_hull(bm, input=list(bm.verts))
    used = {v for f in result["geom"] if isinstance(f, bmesh.types.BMFace) for v in f.verts}
    points = [v.co.copy() for v in used]
    bm.free()
    return points


def angles_of(segment, steps):
    _p, low, high = PIVOTS[segment]
    return [low + (high - low) * k / steps for k in range(steps + 1)]


def leg_sweep(shapes, side, segments, steps):
    """The design-space points of some leg segments at a grid of angles."""
    for hip, knee, ankle in product(angles_of("thigh", steps), angles_of("shin", steps),
                                    angles_of("foot", 2 if "foot" in segments else 1)):
        pose = chain(side, LEG, (hip, knee, ankle))
        for segment in segments:
            for p in shapes[segment]:
                yield godot(pose[segment] @ p)


def passes_through(a, c):
    """True when one placed shape's surface crosses the other's, or a vertex of
    one lies inside the other."""
    va, ta, la, ha = a
    vc, tc, lc, hc = c
    if not all(la[i] <= hc[i] and lc[i] <= ha[i] for i in range(3)):
        return False
    if ta.overlap(tc):
        return True
    for verts, tree, lo, hi in ((va, tc, lc, hc), (vc, ta, la, ha)):
        if any(all(lo[i] <= v[i] <= hi[i] for i in range(3)) and inside([tree], v) for v in verts):
            return True
    return False


# --- The joint checks ------------------------------------------------------------

# Parts that hold a joint, which touch or thread through one another by design.
HARDWARE = ({"hip_lug", "hip_pin", "hip_bearings"}, {"knee_lug", "knee_pin", "knee_pin_nut", "knee_tine", "knee_hub"},
            {"shoulder_lug", "shoulder_bearings"}, {"elbow_lug", "elbow_pin", "elbow_pin_nut", "elbow_tine",
                                                    "elbow_bridge"},
            {"trunnion_pin", "cheeks", "cheek_bolts"})


def crossings(moving, fixed):
    found = []
    for name, placed in moving:
        for other, still in fixed:
            if any(name in group and other in group for group in HARDWARE):
                continue
            if passes_through(placed, still):
                found.append(f"{name} x {other}")
    return found


def placed_parts(shapes, matrix=None):
    matrix = matrix or Matrix.Identity(4)
    return [(shape.name, shape.placed(matrix)) for shape in shapes]


def run_checks():
    results = []

    def check(ok, line):
        results.append((bool(ok), line))

    shapes = {type_id: shapes_of(type_id) for type_id in BUILD_ORDER}
    layout = json.loads(LAYOUT.read_text(encoding="utf-8"))
    for type_id in BODY_TYPES:
        count = len(layout["types"][type_id]["anchors"])
        check(count > 0, f"anchors {type_id}: {count}")
    for suffix, side in SIDE.items():
        leg = {segment: shapes[f"m31_{segment}_{suffix}"] for segment in LEG}
        hulls = {segment: hull_of(f"m31_{segment}_{suffix}") for segment in LEG}
        top = max(p.y for p in leg_sweep(hulls, side, LEG, 10))
        check(top <= LEGS_TOP, f"legs {suffix}: no part above y {top:.3f} at any pose (limit {LEGS_TOP})")
        hips = placed_parts(shapes[HIPS])
        found = {}
        for hip, knee, ankle in product(angles_of("thigh", 4), angles_of("shin", 5), angles_of("foot", 2)):
            pose = chain(side, LEG, (hip, knee, ankle))
            thigh, shin, foot = (placed_parts(leg[n], pose[n]) for n in LEG)
            for pairs, fixed in ((thigh, hips), (shin, hips + thigh), (foot, hips + thigh + shin)):
                for hit in crossings(pairs, fixed):
                    found.setdefault(hit, (hip, knee, ankle))
        check(not found, f"legs {suffix}: nothing passes through the hips or another segment at 90 poses"
              + (f"; first pose of each: {found}" if found else ""))

        arm = {segment: shapes[f"m31_{segment}_{suffix}"] for segment in ARM}
        torso = placed_parts(shapes[TORSO] + shapes[CARRIAGE])
        found, low = {}, math.inf
        for shoulder, elbow in product(angles_of("upperarm", 4), angles_of("forearm", 3)):
            pose = chain(side, ARM, (shoulder, elbow))
            upper, fore = (placed_parts(arm[n], pose[n]) for n in ARM)
            low = min(low, min(godot(v).y for _n, placed in upper + fore for v in placed[0]))
            for pairs, fixed in ((upper, torso), (fore, torso + upper)):
                for hit in crossings(pairs, fixed):
                    found.setdefault(hit, (shoulder, elbow))
        check(not found, f"arm {suffix}: nothing passes through the torso, the carriage or the upper arm at 20 poses"
              + (f"; first pose of each: {found}" if found else ""))
        check(low >= LEGS_TOP - 1e-6, f"arm {suffix}: lowest point y {low:.3f} at those poses (limit {LEGS_TOP})")
        front = min(godot(v).z for shape in arm["forearm"] if not shape.name.startswith("port_")
                    for v in shape.verts)
        check(front >= HAND_FRONT - 1e-6, f"hand {suffix}: the clamp reaches z {front:.3f} (limit {HAND_FRONT})")

    cannon_parent = placed_parts(shapes[TORSO] + shapes[CARRIAGE])
    for degrees in (CANNON_PIVOT[1], 0, CANNON_PIVOT[2]):
        moving = placed_parts(shapes[CANNON], turn(CANNON_PIVOT[0], (1, 0, 0), degrees))
        found = crossings(moving, cannon_parent)
        check(not found, f"cannon at {degrees:+g}: clear of the torso and the carriage"
              + (f"; crossing: {sorted(set(found))}" if found else ""))

    upper = [TORSO, CARRIAGE, CANNON]
    low = min(godot(v).y for type_id in upper for shape in shapes[type_id] for v in shape.verts)
    check(low >= 3.49, f"torso: what turns with it, apart from the arms, stays above y {low:.3f} (the waist's top 3.5)")
    waist = max(math.hypot(godot(v).x, godot(v).z) for shape in shapes[WAIST] for v in shape.verts)
    near = min(math.hypot(godot(v).x, godot(v).z) for s in SIDE for n in ARM for shape in shapes[f"m31_{n}_{s}"]
               for v in shape.verts)
    check(near > waist, f"torso: the arms stay {near:.3f} m or more from its axis, outside the waist's {waist:.3f} m, "
                        "so it turns to any angle over the legs")
    return results


# --- Renders ---------------------------------------------------------------------

PREVIEW_TARGET = (0.0, 2.9, -0.3)
PREVIEW_EYES = (("front_left", (-9.0, 5.6, -10.5)), ("rear_right", (9.0, 6.0, 10.5)), ("side", (-15.0, 3.2, -0.3)),
                ("front", (0.4, 3.4, -15.0)))
# The finishes by level: colours of the slots, and the share of the wasteland
# wear each keeps.
FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2-industrial": ({"paint": (0.66, 0.68, 0.70), "panel": (0.46, 0.50, 0.55), "steel": (0.38, 0.39, 0.41),
                       "accent": (0.96, 0.58, 0.10), "marking": (0.94, 0.94, 0.92)}, 0.0),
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
        cel_preview.render_views(BLEND, folder, f"m31-{name}", views=("front", "side", "three_quarter"))


# --- Main ------------------------------------------------------------------------

def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("m31", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_hips(s)
    build_waist(s)
    build_torso(s)
    build_torso_bulk(s)
    build_carriage(s)
    build_cannon(s)
    build_thigh(s)
    build_thigh_bulk(s)
    build_shin(s)
    build_shin_bulk(s)
    build_foot(s)
    build_upperarm(s)
    build_forearm(s)
    declare_ports(s)
    declare_pivots(s)
    declare_volumes(s)
    declare_keep_clear(s)
    place_modules(s)
    if "--preview" in options:
        cel_preview.render_preview(s.design, options["--preview"], "m31", [], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")
    results = run_checks()
    for ok, line in results:
        print(f"{'PASS' if ok else 'FAIL'} {line}")
    passed = all(ok for ok, _line in results)
    print(f"m31 joint checks: {'PASS' if passed else 'FAIL'}")
    if not passed:
        sys.exit(1)


run_main(main)
