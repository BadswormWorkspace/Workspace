"""Build the Scrap Arena M04 reverse-knee biped base in Blender, cut it into 0.5 m cubes and export it.

M04 is the reverse-knee biped with a headless cockpit torso and no arms of
art/studies/chassis-candidates/mechs-01.png, the robot base of M2 part 2: a
boxy cockpit tub with a visor across its front, carried on two digitigrade
legs whose knees bend backwards, each standing on a long foot with two toes
and a heel spur. The core rides in the tub as its pilot.

  blender -b --factory-startup -P art/m04/build_m04.py
      builds the base through art/shared/base_pipeline.py (the glbs in
      game/data/models/m04/, art/m04/m04_layout.json and art/m04/m04.blend),
      then runs the leg checks below on what it built, prints one PASS or
      FAIL line for each, and exits 1 if any fails;
  blender -b --factory-startup -P art/m04/build_m04.py -- --preview=<folder>
      renders the uncut model from four sides with Eevee into <folder>, as
      art/r03/build_r03.py does, and stops;
  blender -b --factory-startup -P art/m04/build_m04.py -- --range=<folder>
      renders the saved art/m04/m04.blend in the cel look with the legs at the
      ends of their ranges, from the side and three quarters:
      <folder>/m2-bases-4-range-*.png with the left leg at every joint's
      minimum and the right leg at every joint's maximum, and
      m2-bases-4-range-swapped-*.png the other way round.

Its module types:
  - m04_torso, the only body type: the tub round the core, its walls a cell
    thick, with the visor and the chest plate in front, the shoulder blocks
    and the hip plates on its sides, the back pack with its exhausts behind
    and the rimmed deck with a hatch on top; and under it the pelvis with the
    hips' inner bearings;
  - m04_thigh_l, m04_shin_l and m04_foot_l: the left leg's segments;
  - m04_thigh_r, m04_shin_r and m04_foot_r: the left leg's segments mirrored
    across x = 0, part for part (Review Focus 4 of the plan): a turned-round
    left leg would bend its knee forwards and point its toes back.

Each leg type turns about a pivot whose axis is +x on both legs (a mirror
across x keeps a turn about x as it is):
  - the hip on the thigh, -35 to +35 degrees, positive swinging the leg
    forwards;
  - the knee on the shin, -15 to +45 degrees, positive bending the knee
    backwards (the shin's foot end swings forwards, so with the foot planted
    the knee moves back);
  - the ankle on the foot, -25 to +25 degrees, positive lifting the toes.
In the neutral pose, the design, the soles stand on y = 0.

Every joint is a hinge that holds at any angle: the child segment's lug, a
drum on the pivot axis that fills the leg's cell column (|x| 0.505 to 0.995),
turns between two housings of the parent's just outside that column, and the
child's pin runs on the axis through the lug. At the knee and the ankle the housings are the parent's fork
tines, and the pin runs through both; at the hip they are the pelvis's
bearing and the hip plate hanging from the tub's side, and the pin runs out
through the plate. The tines and the hip plate lie in cells no type claims
and the bearing in the pelvis's cube, so the cut keeps every housing with
its own segment; the lug's cube is the child's.

The keep-clear volumes stand for the base's own locomotion only
(m2-occupancy-design.md): one box per leg, on m04_torso since it is fixed to
the torso, holding the thigh and the shin at every hip and knee angle of
their ranges. A part mounted on a joint reserves no space here.

Each type's occupancy (m2-occupancy-design.md, goal 1) is a few convex shapes
authored round its whole model, in the neutral pose, since parts reach out of
its cubes: the torso's visor and brow, chest plate, lamps, shoulder blocks,
hip plates, side panels, vents, back pack with its exhausts, rim bolts and
port markers; the joints' pins, nuts and fork tines outside each leg's
column; the foot's outer half and its toes. Each leg segment's shapes are
the left one's, mirrored for the right. The proxies only claim the cubes.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Each type's parts stay in its own
cubes or in cells no type claims: the cut drops geometry in another type's
cubes or in the core's.
"""

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
from base_pipeline import (CELL, FORWARD, SIDES, BaseBuild, bm_points, bm_round, box_corners,  # noqa: E402
                           inside, run_main)
from cel_preview import render_preview, render_views  # noqa: E402
from modelling import (b, bm_box, bm_cylinder, bm_pipe, bm_prism, bm_tube, bolt_heads, box, coil_over, godot,  # noqa: E402
                       number)

MODELS = PROJECT / "game" / "data" / "models" / "m04"
MODELS_RES = "res://data/models/m04"
LAYOUT = HERE / "m04_layout.json"
BLEND = HERE / "m04.blend"

TORSO = "m04_torso"
SEGMENTS = ("thigh", "shin", "foot")
LEG_TYPES = {side: {segment: f"m04_{segment}_{side[0]}" for segment in SEGMENTS} for side in ("left", "right")}
BUILD_ORDER = [TORSO] + [LEG_TYPES[side][segment] for side in ("left", "right") for segment in SEGMENTS]
BODY_TYPES = [TORSO]
THRESHOLDS = {}
SIDE_NAMES = {-1: "left", 1: "right"}
# The core rides in the tub, over the pelvis.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (6, 7) for z in (-1, 0)]

# --- The legs --------------------------------------------------------------------
# Distances out from x = 0: the left leg's parts are modelled at -d, the
# right leg's are their mirror images at +d.
LEG_MID = 0.75
# The lugs fill the leg's cell column; the housings and fork tines sit just
# outside it, the knee's and the ankle's pins run through both tines.
LUG = (0.505, 0.995)
TINES = ((0.45, 0.497), (1.003, 1.05))
PIN = (0.43, 1.07)
# The joints, as (z, y): each leg moves in its own plane x = -+LEG_MID.
HIP = (0.25, 2.75)
KNEE = (0.75, 1.75)
ANKLE = (0.25, 0.32)
HIP_LUG_R, KNEE_LUG_R, ANKLE_LUG_R = 0.22, 0.19, 0.15
AXIS = (1, 0, 0)
RANGES = {"thigh": (-35.0, 35.0), "shin": (-15.0, 45.0), "foot": (-25.0, 25.0)}
JOINT_NAMES = {"thigh": "hip", "shin": "knee", "foot": "ankle"}
# The cells each left segment claims, as (y, z) in the left leg's cell column
# x -2; the right leg's are in x 1. Each segment's cubes touch the next
# segment's, so every placement links to the core.
LEG_COLUMN = {"left": -2, "right": 1}
LEG_CELLS = {"thigh": [(5, 0), (4, 0), (4, 1)], "shin": [(3, 1), (2, 1), (2, 0), (1, 0)],
             "foot": [(0, -2), (0, -1), (0, 0), (0, 1)]}

# --- The torso -------------------------------------------------------------------
BODY_HALF = 1.0
BODY_FRONT, BODY_BACK = -1.0, 1.0
BODY_BOTTOM = 3.0
CHIN = 0.14
DECK = 4.35
RIM_TOP = 4.5
RIM = 0.12
# The hip plates hang from the tub's sides to hold the thighs' pins; the
# shoulder blocks above them carry the arm ports.
HIP_PLATE = (1.003, 1.075)
HIP_PLATE_TOP = 3.55
HIP_PLATE_R = 0.25
SHOULDER = (1.0, 1.12)
SHOULDER_FRONT = -0.5
# The back pack stays within the two centre cell columns, leaving the outer
# columns' back faces clear for skin, and stands out of the tub's back by less
# than the 0.30 m from which art/shared/attachments.py casts its anchor rays:
# a ray that started inside the pack would meet the pack's front face and the
# tub's back together, coplanar, and the tie would go differently on each side.
PACK_HALF = 0.47
PACK_BACK = 1.28

MIRROR = Matrix.Scale(-1.0, 4, (1.0, 0.0, 0.0))


# --- Helpers ---------------------------------------------------------------------

def lx(d):
    """The left leg's x for a distance d out from x = 0."""
    return -d


def mirrored(bm):
    """A copy of a bmesh mirrored across x = 0, its faces turned out again."""
    copy = bm.copy()
    bmesh.ops.transform(copy, matrix=MIRROR, verts=copy.verts)
    bmesh.ops.reverse_faces(copy, faces=copy.faces)
    return copy


def leg_part(s, segment, name, bm, slot, bevel=0.0, solid=True):
    """Adds a part of the left leg's segment, and its mirror image to the right
    leg's segment."""
    right = mirrored(bm)
    s.part(LEG_TYPES["left"][segment], name, bm, slot, bevel, solid)
    s.part(LEG_TYPES["right"][segment], name, right, slot, bevel, solid)


def leg_proxy(s, segment, bm):
    right = mirrored(bm)
    s.proxy(LEG_TYPES["left"][segment], bm)
    s.proxy(LEG_TYPES["right"][segment], right)


def seg_points(start, end, profile):
    """(z, y) points of a profile given as (t, s) in a leg segment's frame: t
    metres from the joint `start` towards the joint `end`, s metres across the
    segment, positive on the side that faces forwards (-z) when the segment
    runs down from start."""
    a = (Vector(end) - Vector(start)).normalized()
    across = Vector((a.y, -a.x))
    return [tuple(Vector(start) + a * t + across * s) for t, s in profile]


def tine_outline(radius, reach, steps=8):
    """A fork tine's outline in its segment's frame from the joint: half a disc
    round the joint on the side away from the segment, then straight sides out
    to `reach` along it."""
    arc = [(radius * math.cos(math.pi / 2 + math.pi * k / steps), radius * math.sin(math.pi / 2 + math.pi * k / steps))
           for k in range(steps + 1)]
    return arc + [(reach, -radius), (reach, radius)]


def lug(joint, radius):
    """A child segment's lug: a drum on the joint's axis across the leg's cell
    column."""
    z, y = joint
    return bm_cylinder((lx(LEG_MID), y, z), "x", radius, LUG[1] - LUG[0], segments=28)


def pin_through(bm_pin, bm_nuts, joint, radius, nut_radius):
    """A pin on the joint's axis through both fork tines, with a nut at each
    end against a tine."""
    z, y = joint
    bm_cylinder((lx((PIN[0] + PIN[1]) / 2), y, z), "x", radius, PIN[1] - PIN[0], segments=16, bm=bm_pin)
    for d in PIN:
        bm_cylinder((lx(d), y, z), "x", nut_radius, 0.04, segments=6, bm=bm_nuts)


def fork(joint, toward, radius, reach, bridge, half):
    """A parent segment's fork at a joint: two tines beside the child's lug,
    out to `reach` along the segment, and the bridge that joins them across
    the leg's column from bridge[0] to bridge[1] along it, short of the
    tines' ends. The bridge's ends stop inside the tines: faces flush with the
    tines' leave coplanar faces, which the cut's boolean tessellates
    differently on a mirrored leg."""
    tines = bmesh.new()
    outline = seg_points(joint, toward, tine_outline(radius, reach))
    for d0, d1 in TINES:
        bm_prism(outline, "x", lx(d0), lx(d1), bm=tines)
    span = seg_points(joint, toward, [(bridge[0], -half), (bridge[0], half), (bridge[1], half), (bridge[1], -half)])
    return tines, bm_prism(span, "x", lx(TINES[0][0] + 0.012), lx(TINES[1][1] - 0.012))


def length(start, end):
    return (Vector(end) - Vector(start)).length


# --- The torso -------------------------------------------------------------------

def build_torso(s):
    build_body(s)
    build_pelvis(s)
    build_front(s)
    build_sides(s)
    build_back(s)
    build_top(s)
    build_torso_detail(s)
    s.proxy(TORSO, bm_box((-BODY_HALF, BODY_BOTTOM, BODY_FRONT), (BODY_HALF, 4.5, BODY_BACK)))
    s.proxy(TORSO, bm_box((-0.5, 2.5, -0.5), (0.5, BODY_BOTTOM, 0.5)))
    occupy_torso(s)


def occupy_torso(s):
    """The torso's occupancy: the tub with the chest plate, lamps, side panels,
    vents, rim bolts and the chest port's marker; the visor's brow; the pelvis
    with the hips' bearings; on each side the shoulder block and the hip plate
    with their port markers; and the back pack with its exhausts and the back
    port's marker."""
    s.occupancy(TORSO, bm_box((-1.035, BODY_BOTTOM, BODY_FRONT - 0.07), (1.035, RIM_TOP + 0.015, BODY_BACK)), "tub")
    s.occupancy(TORSO, bm_box((-0.905, 4.175, BODY_FRONT - 0.105), (0.905, 4.265, BODY_FRONT)), "brow")
    s.occupancy(TORSO, bm_box((-0.5, 2.5, -0.485), (0.5, BODY_BOTTOM, 0.5)), "pelvis")
    for side in SIDES:
        name, x = SIDE_NAMES[side], sorted((side * SHOULDER[0], side * (SHOULDER[1] + 0.04)))
        s.occupancy(TORSO, bm_box((x[0], 3.695, SHOULDER_FRONT - 0.005), (x[1], 4.405, 0.255)), f"shoulder_{name}")
        s.occupancy(TORSO, bm_prism(hip_plate_outline(), "x", side * BODY_HALF, side * (HIP_PLATE[1] + 0.04)),
                    f"hip_plate_{name}")
    back = box_corners((-PACK_HALF - 0.005, 3.145, BODY_BACK - 0.005), (PACK_HALF + 0.005, 4.0, PACK_BACK + 0.005))
    back += box_corners((-0.175, 3.425, PACK_BACK), (0.175, 3.775, PACK_BACK + 0.04))
    back += box_corners((-0.39, 3.805, 1.255), (0.39, 4.61, 1.49))
    back += box_corners((-0.36, 4.175, BODY_BACK - 0.005), (0.36, 4.245, 1.385))
    s.occupancy(TORSO, bm_points(back), "back")


def build_body(s):
    """The cockpit tub round the core: walls a cell thick on four sides and a
    roof over the core, each a block of the tub's side profile with its
    chamfered chin and heel, the seams between them left as panel lines and
    the core's cells inside left empty."""
    f, k, top = BODY_FRONT, CHIN, DECK
    full = [(f + k, BODY_BOTTOM), (BODY_BACK - k, BODY_BOTTOM), (BODY_BACK, BODY_BOTTOM + k), (BODY_BACK, top),
            (f, top), (f, BODY_BOTTOM + k)]
    front = [(f + k, BODY_BOTTOM), (-0.5, BODY_BOTTOM), (-0.5, top), (f, top), (f, BODY_BOTTOM + k)]
    back = [(0.5, BODY_BOTTOM), (BODY_BACK - k, BODY_BOTTOM), (BODY_BACK, BODY_BOTTOM + k), (BODY_BACK, top),
            (0.5, top)]
    roof = [(-0.5, 4.0), (0.5, 4.0), (0.5, top), (-0.5, top)]
    body = bmesh.new()
    for x0, x1 in ((-BODY_HALF, -0.5), (0.5, BODY_HALF)):
        bm_prism(full, "x", x0, x1, bm=body)
    for profile in (front, back, roof):
        bm_prism(profile, "x", -0.5, 0.5, bm=body)
    s.part(TORSO, "body", body, "panel", bevel=0.025)


def build_pelvis(s):
    """The pelvis under the core's floor, between the hips, with ribs under
    it, and the hips' inner bearings on its sides, which the thighs' lugs turn
    against."""
    s.part(TORSO, "pelvis", box(bmesh.new(), (-0.42, 2.53, -0.48), (0.42, BODY_BOTTOM, 0.48)), "track", bevel=0.02)
    ribs = bmesh.new()
    for x in (-0.3, 0.0, 0.3):
        box(ribs, (x - 0.03, 2.505, -0.44), (x + 0.03, 2.535, 0.44))
    s.part(TORSO, "pelvis_ribs", ribs, "steel", bevel=0.006)
    bearings = bmesh.new()
    for side in SIDES:
        bm_cylinder((side * 0.46, HIP[1], HIP[0]), "x", 0.248, 0.08, segments=28, bm=bearings)
    s.part(TORSO, "hip_bearings", bearings, "steel", bevel=0.008)


def build_front(s):
    """The cockpit's face: the visor across it in a dark frame under a brow,
    the chest plate below with the chest port's seat, and a lamp at each of its
    lower corners."""
    f = BODY_FRONT
    s.part(TORSO, "visor_frame", box(bmesh.new(), (-0.84, 3.8, f - 0.008), (0.84, 4.18, f)), "track")
    s.part(TORSO, "visor", box(bmesh.new(), (-0.8, 3.84, f - 0.02), (0.8, 4.14, f - 0.008)), "glass", solid=False)
    s.part(TORSO, "visor_bar", box(bmesh.new(), (-0.025, 3.84, f - 0.026), (0.025, 4.14, f - 0.008)), "track")
    s.part(TORSO, "visor_brow", box(bmesh.new(), (-0.9, 4.18, f - 0.1), (0.9, 4.26, f)), "steel", bevel=0.012)
    s.part(TORSO, "chest_plate", box(bmesh.new(), (-0.6, 3.16, f - 0.03), (0.6, 3.7, f)), "steel", bevel=0.01)
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, f - 0.034) for x in (-0.54, 0.54) for y in (3.22, 3.64)], "z")
    s.part(TORSO, "chest_plate_bolts", heads, "steel")
    housings, lenses = bmesh.new(), bmesh.new()
    for side in SIDES:
        box(housings, (side * 0.68, 3.28, f - 0.04), (side * 0.9, 3.5, f))
        box(lenses, (side * 0.7, 3.3, f - 0.046), (side * 0.88, 3.48, f - 0.04))
    s.part(TORSO, "lamp_housings", housings, "track", solid=False)
    s.part(TORSO, "lamps", lenses, "lamp", solid=False)


def build_sides(s):
    """Each side of the tub: the hip plate, which hangs below the tub to hold
    the thigh's pin and carries the hip port above it; the shoulder block over
    it with the arm port; a red panel with the number and a warning sign in
    front; and a vent grille behind."""
    hz = HIP[0]
    plates, shoulders, panels, numbers, signs, marks, vents, slats = (bmesh.new() for _ in range(8))
    plate_heads, shoulder_heads = bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_prism(hip_plate_outline(), "x", side * HIP_PLATE[0], side * HIP_PLATE[1], bm=plates)
        bolt_heads(plate_heads, [(side * (HIP_PLATE[1] + 0.004), y, z) for y in (2.98, 3.5)
                                 for z in (hz - HIP_PLATE_R + 0.04, hz + HIP_PLATE_R - 0.04)], "x")
        box(shoulders, (side * SHOULDER[0], 3.7, SHOULDER_FRONT), (side * SHOULDER[1], 4.4, 0.25))
        bolt_heads(shoulder_heads, [(side * (SHOULDER[1] + 0.004), y, z) for y in (3.76, 4.34)
                                    for z in (SHOULDER_FRONT + 0.06, 0.19)], "x")
        face = side * BODY_HALF
        box(panels, (face, 3.12, -0.92), (side * (BODY_HALF + 0.012), 3.62, -0.08))
        # Read from outside, the left side runs to +z and the right to -z.
        if side < 0:
            number(numbers, "04", (-(BODY_HALF + 0.012), 3.2, -0.62), (0, 0, 1), (0, 1, 0), (-1, 0, 0), 0.15, 0.3)
        else:
            number(numbers, "04", (BODY_HALF + 0.012, 3.2, -0.27), (0, 0, -1), (0, 1, 0), (1, 0, 0), 0.15, 0.3)
        bm_prism([(-0.88, 3.22), (-0.68, 3.22), (-0.78, 3.4)], "x", side * (BODY_HALF + 0.012),
                 side * (BODY_HALF + 0.018), bm=signs)
        box(marks, (side * (BODY_HALF + 0.018), 3.28, -0.79), (side * (BODY_HALF + 0.022), 3.36, -0.77))
        box(marks, (side * (BODY_HALF + 0.018), 3.245, -0.79), (side * (BODY_HALF + 0.022), 3.265, -0.77))
        box(vents, (face, 3.15, 0.6), (side * (BODY_HALF + 0.015), 3.85, 0.92))
        for k in range(6):
            y = 3.23 + 0.11 * k
            box(slats, (side * (BODY_HALF + 0.015), y - 0.012, 0.62), (side * (BODY_HALF + 0.03), y + 0.012, 0.9))
    s.part(TORSO, "hip_plates", plates, "paint", bevel=0.012)
    s.part(TORSO, "hip_plate_bolts", plate_heads, "steel")
    s.part(TORSO, "shoulder_blocks", shoulders, "track", bevel=0.02)
    s.part(TORSO, "shoulder_bolts", shoulder_heads, "steel")
    s.part(TORSO, "side_panels", panels, "paint", bevel=0.004)
    s.part(TORSO, "side_numbers", numbers, "marking")
    s.part(TORSO, "warning_signs", signs, "accent")
    s.part(TORSO, "warning_marks", marks, "track")
    s.part(TORSO, "vents", vents, "track")
    s.part(TORSO, "vent_slats", slats, "steel")


def hip_plate_outline():
    """A hip plate's (z, y) outline: half a disc under the hip, its sides up to
    the plate's top."""
    hz, hy, r = HIP[0], HIP[1], HIP_PLATE_R
    outline = [(hz + r * math.cos(a), hy + r * math.sin(a)) for a in (math.pi + math.pi * k / 10 for k in range(11))]
    return outline + [(hz + r, HIP_PLATE_TOP), (hz - r, HIP_PLATE_TOP)]


def build_back(s):
    """The back pack, a power unit in the middle of the tub's back with a
    grille on top and the back port's seat on its rear face, and two exhausts
    that rise from it past the tub's rim on brackets."""
    s.part(TORSO, "back_pack", box(bmesh.new(), (-PACK_HALF, 3.15, BODY_BACK), (PACK_HALF, 3.98, PACK_BACK)),
           "paint", bevel=0.03)
    s.part(TORSO, "pack_grille", box(bmesh.new(), (-0.38, 3.98, 1.05), (0.38, 3.995, 1.23)), "track")
    pipes, caps, brackets = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        x = side * 0.32
        bm_pipe(pipes, [(x, 3.86, PACK_BACK - 0.02), (x, 3.86, 1.42), (x, 4.56, 1.42)], 0.05, segments=12, bend=0.06)
        bm_cylinder((x, 4.58, 1.42), "y", 0.065, 0.05, segments=12, bm=caps)
        box(brackets, (x - 0.035, 4.18, BODY_BACK), (x + 0.035, 4.24, 1.38))
    s.part(TORSO, "exhausts", pipes, "steel", solid=False)
    s.part(TORSO, "exhaust_caps", caps, "track", solid=False)
    s.part(TORSO, "exhaust_brackets", brackets, "track")


def build_top(s):
    """The deck over the core inside a raised rim, so that the tub reads open
    at the top, with a hatch at its back; the top port sits in front of the
    hatch."""
    f, k = BODY_FRONT, BODY_HALF - RIM
    rim = bmesh.new()
    box(rim, (-BODY_HALF, DECK, f), (BODY_HALF, RIM_TOP, f + RIM))
    box(rim, (-BODY_HALF, DECK, BODY_BACK - RIM), (BODY_HALF, RIM_TOP, BODY_BACK))
    for side in SIDES:
        box(rim, (side * k, DECK, f + RIM), (side * BODY_HALF, RIM_TOP, BODY_BACK - RIM))
    s.part(TORSO, "rim", rim, "steel", bevel=0.01)
    heads = bmesh.new()
    bolt_heads(heads, [(x, RIM_TOP + 0.006, z) for x in (-0.7, 0.0, 0.7) for z in (-0.94, 0.94)], "y")
    bolt_heads(heads, [(x, RIM_TOP + 0.006, z) for x in (-0.94, 0.94) for z in (-0.5, 0.0, 0.5)], "y")
    s.part(TORSO, "rim_bolts", heads, "steel")
    s.part(TORSO, "hatch", box(bmesh.new(), (-0.38, DECK, 0.2), (0.38, DECK + 0.03, 0.78)), "steel", bevel=0.008)
    s.part(TORSO, "hatch_hinge", bm_cylinder((0.0, DECK + 0.03, 0.8), "x", 0.03, 0.6, segments=12), "track")
    handle = bm_pipe(bmesh.new(), [(-0.15, DECK + 0.03, 0.27), (-0.15, DECK + 0.09, 0.27), (0.15, DECK + 0.09, 0.27),
                                   (0.15, DECK + 0.03, 0.27)], 0.012, segments=8, bend=0.02)
    s.part(TORSO, "hatch_handle", handle, "steel", solid=False)


# --- The legs --------------------------------------------------------------------

def build_legs(s):
    build_thigh(s)
    build_shin(s)
    build_foot(s)
    build_leg_detail(s)
    for segment, cells in LEG_CELLS.items():
        for y, z in cells:
            x = LEG_COLUMN["left"]
            leg_proxy(s, segment, bm_box((x * CELL, y * CELL, z * CELL), ((x + 1) * CELL, (y + 1) * CELL,
                                                                          (z + 1) * CELL)))
    occupy_legs(s)


def leg_occupancy(s, segment, bm, name):
    """Adds an occupancy shape of the left leg's segment, and its mirror image
    to the right leg's segment."""
    right = mirrored(bm)
    s.occupancy(LEG_TYPES["left"][segment], bm, name)
    s.occupancy(LEG_TYPES["right"][segment], right, name)


def across_leg(profile, x0, x1):
    """The points of a (z, y) profile at two x, for a prism's hull."""
    return [(x, y, z) for z, y in profile for x in (x0, x1)]


def ring(joint, radius, steps=16):
    """(z, y) points of a polygon round a joint whose sides all lie outside a
    circle of radius."""
    z, y = joint
    r = radius / math.cos(math.pi / steps)
    return [(z + r * math.cos(2 * math.pi * k / steps), y + r * math.sin(2 * math.pi * k / steps))
            for k in range(steps)]


def occupy_legs(s):
    """Each segment's occupancy in the neutral pose: a prism across the leg's
    column and its fork tines round the segment's lug, beam, armour and
    fork; a round prism along the pin it turns on, out to the nuts; and for
    the foot, its lug and block apart from the sole with the toes and the
    heel spur, which stand outboard."""
    upper, lower = length(HIP, KNEE), length(KNEE, ANKLE)
    across = (lx(TINES[1][1]), lx(TINES[0][0]))
    thigh = ring(HIP, HIP_LUG_R)
    thigh += seg_points(HIP, KNEE, [(0.08, 0.2), (0.62, 0.22), (0.74, 0.12), (0.74, -0.18), (0.1, -0.2)])
    thigh += seg_points(HIP, KNEE, [(0.05, -0.13), (0.05, 0.13), (upper - 0.45, 0.13), (upper - 0.45, -0.13)])
    thigh += seg_points(KNEE, HIP, tine_outline(0.2, 0.58))
    leg_occupancy(s, "thigh", bm_points(across_leg(thigh, *across)), "thigh")
    leg_occupancy(s, "thigh", bm_round((lx(0.86), HIP[1], HIP[0]), "x", 0.1, 0.52), "hip_pin")
    shin = ring(KNEE, KNEE_LUG_R)
    shin += seg_points(KNEE, ANKLE, [(0.1, -0.12), (0.1, 0.12), (lower - 0.33, 0.12), (lower - 0.33, -0.12)])
    shin += seg_points(KNEE, ANKLE, [(0.22, 0.1), (0.3, 0.19), (0.98, 0.19), (1.06, 0.1)])
    shin += seg_points(KNEE, ANKLE, [(t + dt, w) for t in (0.45, 0.8) for dt in (0.0, 0.05) for w in (-0.14, 0.21)])
    shin += seg_points(ANKLE, KNEE, tine_outline(0.17, 0.42))
    leg_occupancy(s, "shin", bm_points(across_leg(shin, *across)), "shin")
    leg_occupancy(s, "shin", bm_round((lx(LEG_MID), KNEE[1], KNEE[0]), "x", 0.095, 0.68), "knee_pin")
    az, ay = ANKLE
    ankle = ring(ANKLE, ANKLE_LUG_R) + [(az + dz, y) for dz in (-0.13, 0.13) for y in (0.09, ay)]
    leg_occupancy(s, "foot", bm_points(across_leg(ankle, lx(LUG[1]), lx(LUG[0]))), "ankle")
    leg_occupancy(s, "foot", bm_round((lx(LEG_MID), ay, az), "x", 0.085, 0.68), "ankle_pin")
    sole = [(-0.765, 0.0), (0.725, 0.0), (0.725, 0.05), (0.46, 0.16), (-0.045, 0.265), (-0.47, 0.265),
            (-0.765, 0.035)]
    leg_occupancy(s, "foot", bm_prism(sole, "x", lx(1.165), lx(0.595)), "sole")


def build_thigh(s):
    """The thigh: its lug at the hip between the pelvis's bearing and the hip
    plate, on a pin out through the plate; a beam down and back to the knee's
    fork, under a red armour block with a bolted plate on its outer face; and
    the fork, whose tines hold the shin's knee pin."""
    hz, hy = HIP
    upper = length(HIP, KNEE)
    leg_part(s, "thigh", "hip_lug", lug(HIP, HIP_LUG_R), "track", bevel=0.01)
    leg_part(s, "thigh", "hip_pin", bm_cylinder((lx(0.86), hy, hz), "x", 0.07, 0.48, segments=16), "steel")
    leg_part(s, "thigh", "hip_pin_nut", bm_cylinder((lx(1.095), hy, hz), "x", 0.1, 0.04, segments=6), "steel")
    beam = seg_points(HIP, KNEE, [(0.05, -0.13), (0.05, 0.13), (upper - 0.45, 0.13), (upper - 0.45, -0.13)])
    leg_part(s, "thigh", "thigh_beam", bm_prism(beam, "x", lx(0.6), lx(0.9)), "track", bevel=0.012)
    armour = seg_points(HIP, KNEE, [(0.08, 0.2), (0.62, 0.22), (0.74, 0.12), (0.74, -0.18), (0.1, -0.2)])
    leg_part(s, "thigh", "thigh_armour", bm_prism(armour, "x", lx(0.53), lx(0.97)), "paint", bevel=0.02)
    plate = seg_points(HIP, KNEE, [(0.2, 0.14), (0.58, 0.15), (0.64, 0.08), (0.64, -0.12), (0.22, -0.13)])
    leg_part(s, "thigh", "thigh_plate", bm_prism(plate, "x", lx(0.96), lx(0.985)), "steel", bevel=0.004)
    heads = bmesh.new()
    for t, w in ((0.26, 0.1), (0.26, -0.09), (0.56, 0.1), (0.56, -0.08)):
        z, y = seg_points(HIP, KNEE, [(t, w)])[0]
        bolt_heads(heads, [(lx(0.989), y, z)], "x")
    leg_part(s, "thigh", "thigh_plate_bolts", heads, "steel")
    tines, bridge = fork(KNEE, HIP, 0.2, 0.58, (0.4, 0.56), 0.15)
    leg_part(s, "thigh", "knee_tines", tines, "track", bevel=0.008)
    leg_part(s, "thigh", "knee_bridge", bridge, "track", bevel=0.01)


def build_shin(s):
    """The shin: its lug at the knee on the pin through the thigh's tines; a
    dark beam down and forward to the ankle's fork, with a tan guard on its
    front held by two bands; and the fork, whose tines hold the foot's ankle
    pin."""
    lower = length(KNEE, ANKLE)
    leg_part(s, "shin", "knee_lug", lug(KNEE, KNEE_LUG_R), "track", bevel=0.01)
    pin, nuts = bmesh.new(), bmesh.new()
    pin_through(pin, nuts, KNEE, 0.065, 0.095)
    leg_part(s, "shin", "knee_pin", pin, "steel")
    leg_part(s, "shin", "knee_pin_nuts", nuts, "steel")
    beam = seg_points(KNEE, ANKLE, [(0.1, -0.12), (0.1, 0.12), (lower - 0.33, 0.12), (lower - 0.33, -0.12)])
    leg_part(s, "shin", "shin_beam", bm_prism(beam, "x", lx(0.58), lx(0.92)), "track", bevel=0.012)
    guard = seg_points(KNEE, ANKLE, [(0.22, 0.1), (0.3, 0.19), (0.98, 0.19), (1.06, 0.1)])
    leg_part(s, "shin", "shin_guard", bm_prism(guard, "x", lx(0.55), lx(0.95)), "panel", bevel=0.015)
    bands = bmesh.new()
    for t in (0.45, 0.8):
        bm_prism(seg_points(KNEE, ANKLE, [(t, -0.14), (t, 0.21), (t + 0.05, 0.21), (t + 0.05, -0.14)]), "x", lx(0.565),
                 lx(0.935), bm=bands)
    leg_part(s, "shin", "shin_bands", bands, "steel", bevel=0.006)
    tines, bridge = fork(ANKLE, KNEE, 0.17, 0.42, (0.28, 0.4), 0.14)
    leg_part(s, "shin", "ankle_tines", tines, "track", bevel=0.008)
    leg_part(s, "shin", "ankle_bridge", bridge, "track", bevel=0.01)


def build_foot(s):
    """The foot: its lug at the ankle on the pin through the shin's tines, on a
    block over the foot's middle; a rubber sole under a tan shell, low under
    the tines so that the foot turns clear of them; a toe box in front with two
    dark toes; and a heel spur behind. Its sole stands a little outboard of the
    leg's column, which widens the stance. Every face of the foot is flat (the
    toes and the spur are wedges across x, not tapers along z), and the
    shell's chamfers stay clear of the cells' cuts: the bevel and the cut's
    boolean resolve a bent face by the winding of its vertices, which a mirror
    reverses, so the left and right feet would differ there."""
    az, ay = ANKLE
    leg_part(s, "foot", "ankle_lug", lug(ANKLE, ANKLE_LUG_R), "track", bevel=0.008)
    pin, nuts = bmesh.new(), bmesh.new()
    pin_through(pin, nuts, ANKLE, 0.055, 0.085)
    leg_part(s, "foot", "ankle_pin", pin, "steel")
    leg_part(s, "foot", "ankle_pin_nuts", nuts, "steel")
    leg_part(s, "foot", "ankle_block", box(bmesh.new(), (lx(0.57), 0.09, az - 0.13), (lx(0.93), ay, az + 0.13)),
             "track", bevel=0.01)
    leg_part(s, "foot", "sole", box(bmesh.new(), (lx(0.6), 0.0, -0.45), (lx(1.16), 0.07, 0.55)), "rubber",
             bevel=0.01)
    shell = [(-0.44, 0.06), (0.55, 0.06), (0.55, 0.1), (0.52, 0.13), (-0.41, 0.13), (-0.44, 0.1)]
    leg_part(s, "foot", "foot_shell", bm_prism(shell, "x", lx(0.6), lx(1.16)), "panel", bevel=0.008)
    toe_box = [(-0.46, 0.06), (-0.05, 0.06), (-0.05, 0.19), (-0.12, 0.25), (-0.46, 0.25)]
    leg_part(s, "foot", "toe_box", bm_prism(toe_box, "x", lx(0.62), lx(1.14)), "panel", bevel=0.012)
    toes = bmesh.new()
    claw = [(-0.4, 0.0), (-0.7, 0.0), (-0.76, 0.03), (-0.71, 0.075), (-0.4, 0.19)]
    for d in (0.72, 1.04):
        bm_prism(claw, "x", lx(d - 0.09), lx(d + 0.09), bm=toes)
    leg_part(s, "foot", "toes", toes, "track", bevel=0.008)
    heel = bm_prism([(0.46, 0.0), (0.72, 0.0), (0.72, 0.04), (0.46, 0.15)], "x", lx(0.76), lx(0.96))
    leg_part(s, "foot", "heel_spur", heel, "track", bevel=0.008)
    heads = bmesh.new()
    bolt_heads(heads, [(lx(d), 0.134, z) for d in (0.66, 1.1) for z in (-0.3, 0.45)], "y")
    bolt_heads(heads, [(lx(d), 0.254, z) for d in (0.7, 1.06) for z in (-0.38, -0.2)], "y")
    leg_part(s, "foot", "foot_bolts", heads, "steel")


# --- The detail pass (docs/scrap-arena/detail-target.md) -------------------------
# Every added part is not solid, so skin never rests on it and the anchors stay;
# each group of them gets an occupancy shape, the convex hull of its vertices.

def spike(bm, base, tip, radius):
    """A cone from its round base to a blunt tip."""
    return bm_tube(bm, tuple(base), tuple(tip), radius, segments=8, radius_end=radius * 0.12)


def hull_points(*bms):
    """The design-space points of the vertices of some bmeshes, for bm_points."""
    return [tuple(godot(v.co)) for bm in bms for v in bm.verts]


def occupancy_shape(points, limit=60):
    """A group's occupancy shape: the convex hull of its points, or their
    bounding box when the hull has more corners than a shape may."""
    bm = bm_points(points)
    result = bmesh.ops.convex_hull(bm, input=list(bm.verts))
    corners = len({v for f in result["geom"] if isinstance(f, bmesh.types.BMFace) for v in f.verts})
    bm.free()
    if corners <= limit:
        return bm_points(points)
    lo = [min(p[i] for p in points) for i in range(3)]
    hi = [max(p[i] for p in points) for i in range(3)]
    return bm_points(box_corners(lo, hi))


def build_torso_detail(s):
    """What makes the tub a war machine: a cage over the visor and cages round
    the lamps, a spiked ram under the chest plate, layered pauldrons with spikes
    and a tank over the shoulder blocks, a roll cage with searchlights over the
    deck's sides (the top port's space stays open), a cluster of stacks on the
    back pack and antennas. A face anchor's rays start 0.3 m outside its face,
    and a part that is not solid in their way takes the anchor away, so nothing
    is added in front of an anchored face."""
    groups = {}

    def add(name, bm, slot, group, bevel=0.0, solid=False):
        groups.setdefault(group, []).extend(hull_points(bm))
        s.part(TORSO, name, bm, slot, bevel, solid=solid)

    f = BODY_FRONT
    # The visor's cage: bars standing off its frame, two cross bars, and a
    # cage over each lamp.
    cage, studs = bmesh.new(), bmesh.new()
    for x in (-0.7, -0.36, 0.36, 0.7):
        bm_tube(cage, (x, 3.8, f - 0.05), (x, 4.17, f - 0.05), 0.016, segments=6)
        for y in (3.83, 4.14):
            bm_tube(studs, (x, y, f - 0.004), (x, y, f - 0.05), 0.012, segments=6)
    for y in (3.92, 4.07):
        bm_tube(cage, (-0.86, y, f - 0.05), (0.86, y, f - 0.05), 0.014, segments=6)
    for side in SIDES:
        for x0, x1, y0, y1 in ((0.66, 0.92, 3.26, 3.52),):
            a, c = sorted((side * x0, side * x1))
            for (xa, ya, xb, yb) in ((a, y0, c, y0), (a, y1, c, y1), (a, y0, a, y1), (c, y0, c, y1)):
                bm_tube(cage, (xa, ya, f - 0.075), (xb, yb, f - 0.075), 0.011, segments=5)
            for xx, yy in ((a, y0), (c, y0), (a, y1), (c, y1)):
                bm_tube(studs, (xx, yy, f - 0.004), (xx, yy, f - 0.075), 0.011, segments=5)
    add("visor_cage", cage, "steel", "visor_cage")
    add("visor_cage_studs", studs, "steel", "visor_cage")
    # A ram under the chest plate, with five spikes.
    ram, spikes = bmesh.new(), bmesh.new()
    bm_prism([(f + 0.03, 3.02), (f - 0.16, 3.0), (f - 0.16, 3.1), (f + 0.03, 3.17)], "x", -0.84, 0.84, bm=ram)
    for x in (-0.6, -0.3, 0.0, 0.3, 0.6):
        spike(spikes, (x, 3.055, f - 0.15), (x, 3.07, f - 0.34), 0.034)
    add("chin_ram", ram, "steel", "chin_ram", bevel=0.01)
    add("chin_spikes", spikes, "steel", "chin_ram")
    # Layered pauldrons over the shoulder blocks, spiked along their outer edges.
    for side in SIDES:
        name = SIDE_NAMES[side]
        plates, heads, tines = bmesh.new(), bmesh.new(), bmesh.new()
        lower = bmesh.new()
        xs = sorted((side * 1.0, side * 1.27))
        bm_prism([(-0.58, 4.395), (0.32, 4.395), (0.3, 4.5), (-0.5, 4.57)], "x", xs[0], xs[1], bm=lower)
        xs = sorted((side * 1.0, side * 1.19))
        bm_prism([(-0.5, 4.47), (0.24, 4.47), (0.22, 4.57), (-0.42, 4.64)], "x", xs[0], xs[1], bm=plates)
        for z in (-0.42, -0.1, 0.22):
            spike(tines, (side * 1.22, 4.52, z), (side * 1.31, 4.8, z), 0.04)
        bolt_heads(heads, [(side * 1.265, 4.47, z) for z in (-0.45, -0.1, 0.25)], "x")
        tank = bmesh.new()
        bm_cylinder((side * 1.06, 4.73, -0.1), "z", 0.09, 0.56, segments=14, bm=tank)
        for z in (-0.3, 0.1):
            bm_cylinder((side * 1.06, 4.73, z), "z", 0.097, 0.04, segments=14, bm=tank)
        box(tank, (side * 1.0 - 0.04, 4.62, -0.34), (side * 1.0 + 0.04, 4.7, -0.26))
        box(tank, (side * 1.0 - 0.04, 4.62, 0.06), (side * 1.0 + 0.04, 4.7, 0.14))
        groups.setdefault(f"pauldron_{name}", []).extend(hull_points(tank))
        s.part(TORSO, f"pauldron_tank_{name[0]}", tank, "panel", 0.008, solid=False)
        groups.setdefault(f"pauldron_{name}", []).extend(hull_points(lower, plates, tines))
        s.part(TORSO, f"pauldrons_low_{name[0]}", lower, "paint", 0.012, solid=False)
        s.part(TORSO, f"pauldrons_top_{name[0]}", plates, "steel", 0.008, solid=False)
        s.part(TORSO, f"pauldron_spikes_{name[0]}", tines, "steel", 0.0, solid=False)
        s.part(TORSO, f"pauldron_bolts_{name[0]}", heads, "steel", 0.0, solid=False)
    # The roll cage: three posts a side on the rim, a rail over them, braces,
    # and a searchlight on each front post.
    for side in SIDES:
        name = SIDE_NAMES[side]
        bars, lights, lenses = bmesh.new(), bmesh.new(), bmesh.new()
        x = side * 0.94
        zs = (-0.86, 0.0, 0.86)
        for z in zs:
            bm_tube(bars, (x, RIM_TOP - 0.012, z), (x, 4.98, z), 0.022, segments=8)
        bm_tube(bars, (x, 4.98, zs[0]), (x, 4.98, zs[2]), 0.022, segments=8)
        bm_tube(bars, (x, 4.98, zs[0]), (x, RIM_TOP - 0.012, zs[1]), 0.016, segments=6)
        bm_tube(bars, (x, 4.98, zs[2]), (x, RIM_TOP - 0.012, zs[1]), 0.016, segments=6)
        lamp = Vector((x, 5.07, zs[0]))
        bm_tube(lights, tuple(lamp + Vector((0.0, 0.0, 0.07))), tuple(lamp - Vector((0.0, 0.0, 0.07))), 0.065, segments=12)
        bm_tube(lenses, tuple(lamp - Vector((0.0, 0.0, 0.066))), tuple(lamp - Vector((0.0, 0.0, 0.082))), 0.05, segments=12)
        bm_tube(bars, (x, 4.98, zs[0]), (x, 5.05, zs[0]), 0.03, segments=8)
        groups.setdefault(f"roll_cage_{name}", []).extend(hull_points(bars, lights, lenses))
        s.part(TORSO, f"roll_cage_{name[0]}", bars, "steel", 0.0, solid=False)
        s.part(TORSO, f"searchlight_{name[0]}", lights, "track", 0.0, solid=False)
        s.part(TORSO, f"searchlight_lens_{name[0]}", lenses, "lamp", 0.0, solid=False)
    # A cluster of three stacks on the back pack's top, with shrouds.
    pipes, caps, shrouds = bmesh.new(), bmesh.new(), bmesh.new()
    for x, top in ((-0.175, 4.9), (0.0, 4.74), (0.175, 4.9)):
        bm_tube(pipes, (x, 3.97, 1.14), (x, top, 1.14), 0.038, segments=10)
        bm_tube(caps, (x, top, 1.14), (x, top + 0.07, 1.14), 0.04, segments=10, radius_end=0.06)
        bm_cylinder((x, 4.2, 1.14), "y", 0.055, 0.34, segments=10, bm=shrouds)
        bm_cylinder((x, 4.45, 1.14), "y", 0.055, 0.04, segments=10, bm=shrouds)
    add("stack_cluster", pipes, "steel", "stack_cluster")
    add("stack_cluster_caps", caps, "track", "stack_cluster")
    add("stack_cluster_shrouds", shrouds, "accent", "stack_cluster")
    # Two whip antennas on the rim's back corners, the right one with a torn
    # pennant.
    whips, flag = bmesh.new(), bmesh.new()
    for side, top in ((-1, 5.45), (1, 5.8)):
        bm_cylinder((side * 0.95, RIM_TOP + 0.01, 0.93), "y", 0.035, 0.06, segments=8, bm=whips)
        bm_tube(whips, (side * 0.95, RIM_TOP, 0.93), (side * 0.95, top, 0.93), 0.009, segments=6)
    bm_prism([(0.93, 5.78), (1.28, 5.74), (1.14, 5.67), (1.3, 5.61), (0.93, 5.57)], "x", 0.947, 0.953, bm=flag)
    add("antennas", whips, "steel", "antennas")
    add("antenna_flag", flag, "accent", "antennas")
    # Armour plates bolted to the flanks, solid so that the skin anchors on
    # those faces seat on them: the plate stands 0.055 m proud of the tub, so
    # these anchors' offsets change (their cells, positions and normals do
    # not). Ribs and bolts stay off the five points each anchor's rays touch:
    # the face's centre and 0.15 m from it along both of its axes.
    for side, tag in ((-1, "l"), (1, "r")):
        x0, x1 = side * (BODY_HALF - 0.01), side * (BODY_HALF + 0.055)
        group = f"flank_plate_{tag}"
        plates, ribs, heads = bmesh.new(), bmesh.new(), bmesh.new()
        for z0, z1, y0, y1 in ((-0.96, -0.56, 3.55, 4.45), (0.56, 0.96, 4.07, 4.43)):
            box(plates, (x0, y0, z0), (x1, y1, z1))
            xr = x1 + side * 0.012
            for z in (z0 + 0.015, z1 - 0.015):
                box(ribs, (x1, y0 + 0.02, z - 0.012), (xr, y1 - 0.02, z + 0.012))
            for y in (y0 + 0.012, y1 - 0.012):
                box(ribs, (x1, y - 0.012, z0 + 0.03), (xr, y + 0.012, z1 - 0.03))
            bolt_heads(heads, [(x1, y, z) for y in (y0 + 0.06, y1 - 0.06) for z in (z0 + 0.06, z1 - 0.06)], "x")
        box(ribs, (x1, 3.985, -0.93), (x1 + side * 0.012, 4.015, -0.59))
        add(f"flank_plate_{tag}", plates, "steel", group, 0.008, solid=True)
        add(f"flank_plate_ribs_{tag}", ribs, "accent", group)
        add(f"flank_plate_bolts_{tag}", heads, "steel", group)

    for group, points in groups.items():
        s.occupancy(TORSO, occupancy_shape(points), group)


def build_leg_detail(s):
    """On each leg, a hydraulic ram along the outer side of the thigh from the
    armour to the knee's fork, a coil-over behind the shin, and a spike on each
    of the foot's toes."""
    points = {"thigh": [], "shin": [], "foot": []}
    # The ram: a cylinder with a thinner rod, on two brackets, outside the
    # thigh's armour and clear of the fork's tines.
    x = lx(1.07)
    body, rod, brackets = bmesh.new(), bmesh.new(), bmesh.new()
    t0, t1, t2 = 0.28, 0.52, 0.86
    (z0, y0), (z1, y1), (z2, y2) = seg_points(HIP, KNEE, [(t0, 0.0), (t1, 0.0), (t2, 0.0)])
    bm_tube(body, (x, y0, z0), (x, y1, z1), 0.033, segments=12)
    bm_tube(rod, (x, y1, z1), (x, y2, z2), 0.015, segments=8)
    for t, half in ((t0 + 0.02, 0.05), (t2, 0.05)):
        outline = seg_points(HIP, KNEE, [(t - 0.03, -half), (t - 0.03, half), (t + 0.03, half), (t + 0.03, -half)])
        bm_prism(outline, "x", lx(1.095), lx(1.0 if t < 0.5 else 1.045), bm=brackets)
    points["thigh"] += hull_points(body, rod, brackets)
    leg_part(s, "thigh", "thigh_ram", body, "track", solid=False)
    leg_part(s, "thigh", "thigh_ram_rod", rod, "steel", solid=False)
    leg_part(s, "thigh", "thigh_ram_brackets", brackets, "steel", bevel=0.004, solid=False)
    # The coil-over behind the shin, on two brackets between its bands.
    lo_z, lo_y = seg_points(KNEE, ANKLE, [(0.58, -0.2)])[0]
    hi_z, hi_y = seg_points(KNEE, ANKLE, [(1.2, -0.2)])[0]
    parts = (bmesh.new(), bmesh.new(), bmesh.new())
    coil_over(parts, (lx(LEG_MID), lo_y, lo_z), (lx(LEG_MID), hi_y, hi_z), spring_radius=0.045)
    shin_brackets = bmesh.new()
    for t in (0.58, 1.2):
        outline = seg_points(KNEE, ANKLE, [(t - 0.04, -0.1), (t - 0.04, -0.22), (t + 0.04, -0.22), (t + 0.04, -0.1)])
        bm_prism(outline, "x", lx(0.7), lx(0.8), bm=shin_brackets)
    points["shin"] += hull_points(*parts, shin_brackets)
    leg_part(s, "shin", "shin_damper", parts[0], "track", solid=False)
    leg_part(s, "shin", "shin_damper_shaft", parts[1], "steel", solid=False)
    leg_part(s, "shin", "shin_spring", parts[2], "accent", solid=False)
    leg_part(s, "shin", "shin_ram_brackets", shin_brackets, "steel", bevel=0.004, solid=False)
    # A spike on each toe.
    toes = bmesh.new()
    for d in (0.72, 1.04):
        spike(toes, (lx(d), 0.07, -0.69), (lx(d), 0.085, -0.96), 0.04)
    points["foot"] += hull_points(toes)
    leg_part(s, "foot", "toe_spikes", toes, "steel", solid=False)
    for segment, name in (("thigh", "ram"), ("shin", "coil_over"), ("foot", "toe_spikes")):
        leg_occupancy(s, segment, occupancy_shape(points[segment]), name)


# --- Poses -----------------------------------------------------------------------

def joint_matrix(pivot, degrees):
    """The Blender-space turn of a joint by degrees about its pivot, a
    design-space point p and axis."""
    p = b(*pivot["p"])
    return Matrix.Translation(p) @ Matrix.Rotation(math.radians(degrees), 4, b(*pivot["axis"])) @ Matrix.Translation(-p)


def leg_pose(pivots, side, hip=0.0, knee=0.0, ankle=0.0):
    """{type: Blender-space matrix} of a leg's segments with its joints turned:
    the hip turns the thigh and what it carries, the knee the shin and the
    foot, the ankle the foot."""
    t = LEG_TYPES[side]
    thigh = joint_matrix(pivots[t["thigh"]], hip)
    shin = thigh @ joint_matrix(pivots[t["shin"]], knee)
    return {t["thigh"]: thigh, t["shin"]: shin, t["foot"]: shin @ joint_matrix(pivots[t["foot"]], ankle)}


def joint_pose(pivots, side, segment, degrees):
    """A leg's pose with one joint, the one that turns `segment`, turned."""
    return leg_pose(pivots, side, **{JOINT_NAMES[segment]: degrees})


def layout_pivots(layout):
    """Each pivoting type's pivot in design space."""
    pivots = {}
    for type_id, entry in layout["types"].items():
        if "pivot" in entry:
            pivot = entry["pivot"]
            pivots[type_id] = {"p": Vector(pivot["p"]) + Vector(entry["origin"]) * CELL, "axis": Vector(pivot["axis"]),
                               "min_deg": pivot["min_deg"], "max_deg": pivot["max_deg"]}
    return pivots


# --- Ports, pivots, keep-clear volumes and placements ------------------------------

class Shape:
    """A part's evaluated mesh, with its modifiers, in Blender space as built."""

    def __init__(self, obj):
        depsgraph = bpy.context.evaluated_depsgraph_get()
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        self.name = obj.name.split(".", 1)[1]
        self.verts = [obj.matrix_world @ v.co for v in mesh.vertices]
        self.tris = [tuple(t.vertices) for t in mesh.loop_triangles]
        evaluated.to_mesh_clear()
        self._hull = None

    def placed(self, matrix):
        """(vertices, BVH tree, low corner, high corner) where a matrix moves it."""
        verts = [matrix @ v for v in self.verts]
        lo = Vector(min(v[i] for v in verts) for i in range(3))
        hi = Vector(max(v[i] for v in verts) for i in range(3))
        return verts, BVHTree.FromPolygons(verts, self.tris), lo, hi

    def hull(self):
        """The vertices of its convex hull, enough for the box it sweeps."""
        if self._hull is None:
            bm = bmesh.new()
            for v in self.verts:
                bm.verts.new(v)
            result = bmesh.ops.convex_hull(bm, input=bm.verts)
            used = {v for f in result["geom"] if isinstance(f, bmesh.types.BMFace) for v in f.verts}
            self._hull = [v.co.copy() for v in (used or bm.verts)]
            bm.free()
        return self._hull


def shapes_of(type_id):
    return [Shape(obj) for obj in sorted(bpy.data.collections[type_id].objects, key=lambda o: o.name) if "slot" in obj]


def sweep_points(pivots, side, shapes, hip_steps, knee_steps):
    """The design-space hull points of a leg's thigh and shin at a grid of hip
    and knee angles over their ranges, the ends included."""
    t = LEG_TYPES[side]

    def angles(segment, steps):
        lo, hi = pivots[t[segment]]["min_deg"], pivots[t[segment]]["max_deg"]
        return [lo + (hi - lo) * k / steps for k in range(steps + 1)]

    thigh =[p for shape in shapes[t["thigh"]] for p in shape.hull()]
    shin = [p for shape in shapes[t["shin"]] for p in shape.hull()]
    for hip in angles("thigh", hip_steps):
        for knee in angles("shin", knee_steps):
            pose = leg_pose(pivots, side, hip=hip, knee=knee)
            for matrix, points in ((pose[t["thigh"]], thigh), (pose[t["shin"]], shin)):
                for p in points:
                    yield godot(matrix @ p)


def sweep_box(pivots, side, shapes, margin=0.02):
    """The design-space box, axis-aligned, that holds a leg's thigh and shin
    at every hip and knee angle in their ranges: their hulls at every 5 and 4
    degrees, grown by a margin for the angles between."""
    points = list(sweep_points(pivots, side, shapes, 14, 15))
    lo = Vector(min(p[i] for p in points) for i in range(3)) - Vector((margin,) * 3)
    hi = Vector(max(p[i] for p in points) for i in range(3)) + Vector((margin,) * 3)
    return (lo + hi) / 2, hi - lo


def declare_attachments(s):
    """The ports, all on the torso, each p on a solid surface of it with n
    pointing out; the legs' pivots; and each leg's keep-clear box."""
    s.port(TORSO, "chest", (0, 6, -2), (0.0, 3.42, BODY_FRONT - 0.03), (0, 0, -1), (0, 1, 0))
    s.port(TORSO, "back", (0, 7, 1), (0.0, 3.6, PACK_BACK), (0, 0, 1), (0, 1, 0))
    s.port(TORSO, "top", (0, 8, -1), (0.0, DECK, -0.25), (0, 1, 0), (0, 0, -1))
    for side in SIDES:
        name, column = SIDE_NAMES[side], LEG_COLUMN[SIDE_NAMES[side]]
        s.port(TORSO, f"shoulder_{name}", (column, 8, -1), (side * SHOULDER[1], 4.05, -0.15), (side, 0, 0), (0, 1, 0))
        s.port(TORSO, f"hip_{name}", (column, 6, 0), (side * HIP_PLATE[1], 3.25, HIP[0]), (side, 0, 0), (0, 1, 0))
    for side in SIDES:
        types = LEG_TYPES[SIDE_NAMES[side]]
        for segment, (z, y) in zip(SEGMENTS, (HIP, KNEE, ANKLE)):
            s.pivot(types[segment], (side * LEG_MID, y, z), AXIS, *RANGES[segment],
                    parent=TORSO if PARENT[segment] is None else types[PARENT[segment]])
    pivots = {type_id: {**pivot, "p": Vector(pivot["p"])} for type_id, pivot in s.pivots.items()}
    shapes = {type_id: shapes_of(type_id) for side in LEG_TYPES.values() for type_id in side.values()}
    for side in ("left", "right"):
        center, size = sweep_box(pivots, side, shapes)
        s.keep_clear_box(TORSO, f"leg_{side}", tuple(center), tuple(size))


def place_modules(s):
    s.place(TORSO, (-2, 5, -2), FORWARD)
    for side, column in LEG_COLUMN.items():
        for segment, cells in LEG_CELLS.items():
            s.place(LEG_TYPES[side][segment], (column, min(c[0] for c in cells), min(c[1] for c in cells)), FORWARD)


# --- The leg checks --------------------------------------------------------------
# Run on the base as built: the layout finish() wrote and the parts in the
# scene, which the cut copied into the pieces.

# A housing must stay this close to the child's lug or pin at every angle.
SEAT_GAP = 0.010
# The lug's centre must stay this close to the pivot axis.
AXIS_TOLERANCE = 0.001
# Each joint's hardware: the child's lug, pin and nuts, and the parent's
# housings; the parent of the thigh is the torso.
HARDWARE = {"thigh": (("hip_lug", "hip_pin", "hip_pin_nut"), ("hip_bearings", "hip_plates")),
            "shin": (("knee_lug", "knee_pin", "knee_pin_nuts"), ("knee_tines",)),
            "foot": (("ankle_lug", "ankle_pin", "ankle_pin_nuts"), ("ankle_tines",))}
PARENT = {"thigh": None, "shin": "thigh", "foot": "shin"}
CARRIED = {"thigh": ("thigh", "shin", "foot"), "shin": ("shin", "foot"), "foot": ("foot",)}


def fmt(v):
    return "(" + ", ".join(f"{c:.3f}" for c in v) + ")"


def gap(a, c):
    """How far apart two placed shapes are: 0 when they meet."""
    va, ta, la, ha = a
    vc, tc, lc, hc = c
    if all(la[i] <= hc[i] and lc[i] <= ha[i] for i in range(3)) and ta.overlap(tc):
        return 0.0
    return min(min(tc.find_nearest(v)[3] for v in va), min(ta.find_nearest(v)[3] for v in vc))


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


def check_pivots(pivots, check):
    rules = {"thigh": (lambda lo, hi: lo <= -35.0 and hi >= 35.0, "at least -35..+35"),
             "shin": (lambda lo, hi: hi - lo >= 60.0 and hi > 0.0, "a range of at least 60, positive bending back"),
             "foot": (lambda lo, hi: hi - lo >= 40.0, "a range of at least 40")}
    for side, types in LEG_TYPES.items():
        for segment, type_id in types.items():
            pivot = pivots[type_id]
            axis = pivot["axis"]
            axis_ok = abs(abs(axis.x) - 1.0) < 1e-9 and abs(axis.y) < 1e-9 and abs(axis.z) < 1e-9
            rule, text = rules[segment]
            check(axis_ok and rule(pivot["min_deg"], pivot["max_deg"]),
                  f"pivot {type_id}: {JOINT_NAMES[segment]} at {fmt(pivot['p'])}, axis {fmt(pivot['axis'])}, "
                  f"{pivot['min_deg']:+g}..{pivot['max_deg']:+g} degrees ({text})")
    for segment in SEGMENTS:
        left, right = pivots[LEG_TYPES["left"][segment]], pivots[LEG_TYPES["right"][segment]]
        mirror = Vector((-left["p"].x, left["p"].y, left["p"].z))
        same = ((mirror - right["p"]).length < 1e-9 and (left["axis"] - right["axis"]).length < 1e-9
                and left["min_deg"] == right["min_deg"] and left["max_deg"] == right["max_deg"])
        check(same, f"pivot {JOINT_NAMES[segment]}: the right one is the left one mirrored across x = 0, with the same "
                    f"axis {fmt(right['axis'])} and range")


def check_mirror(shapes, layout, check):
    """Each right part is its left part mirrored across x = 0, vertex for
    vertex, and each right segment's cubes are the left one's mirrored."""
    worst, worst_part, count = 0.0, None, 0
    missing = []
    for segment in SEGMENTS:
        left = {shape.name: shape for shape in shapes[LEG_TYPES["left"][segment]]}
        right = {shape.name: shape for shape in shapes[LEG_TYPES["right"][segment]]}
        missing += sorted(set(left) ^ set(right))
        for name in sorted(set(left) & set(right)):
            lv, rv = [Vector((-v.x, v.y, v.z)) for v in left[name].verts], right[name].verts
            if len(lv) != len(rv):
                missing.append(name)
                continue
            # Each mirrored left vertex has a right vertex on it, and the other way round.
            for points, others in ((lv, rv), (rv, lv)):
                tree = KDTree(len(others))
                for i, v in enumerate(others):
                    tree.insert(v, i)
                tree.balance()
                far = max(tree.find(v)[2] for v in points)
                if far > worst:
                    worst, worst_part = far, f"{segment}.{name}"
            count += len(lv)
    cells_ok = True
    for segment in SEGMENTS:
        entries = [layout["types"][LEG_TYPES[side][segment]] for side in ("left", "right")]
        cubes = [{tuple(entry["origin"][i] + c[i] for i in range(3)) for c in entry["cubes"]} for entry in entries]
        cells_ok &= {(-c[0] - 1, c[1], c[2]) for c in cubes[0]} == cubes[1]
    check(not missing and worst < 1e-6 and cells_ok,
          f"mirror: every m04_*_r part is its m04_*_l part mirrored across x = 0 (largest difference {worst:.7f} m, at "
          f"{worst_part}, over {count} vertices of the evaluated meshes; unmatched parts {missing}); the right cubes "
          f"mirror the left ones: {cells_ok}")


def check_soles(shapes, check):
    for side, types in LEG_TYPES.items():
        lows = {shape.name: min(godot(v).y for v in shape.verts) for shape in shapes[types["foot"]]
                if shape.name in ("sole", "toes", "heel_spur")}
        lowest = min(godot(v).y for shape in shapes[types["foot"]] for v in shape.verts)
        check(all(abs(y) <= 0.02 for y in lows.values()) and abs(lowest) <= 0.02,
              f"soles {types['foot']}: in the neutral pose the foot's lowest point is at y {lowest:+.4f}, the "
              "bottoms of " + ", ".join(f"{name} {y:+.4f}" for name, y in sorted(lows.items()))
              + " (limit 0.02 of y = 0)")


def bend(pivots, shapes, side, knee):
    """At a knee angle: how far the knee moves along z with the foot planted,
    how far it stands behind the line from the hip to the ankle, and the
    direction from the ankle to the toes, all in design space."""
    t = LEG_TYPES[side]
    hip, knee_p, ankle = (pivots[t[segment]]["p"] for segment in SEGMENTS)
    pose = leg_pose(pivots, side, knee=knee)
    ankle_now = godot(pose[t["foot"]] @ b(*ankle))
    toes = next(shape for shape in shapes[t["foot"]] if shape.name == "toes")
    centre = sum((godot(pose[t["foot"]] @ v) for v in toes.verts), Vector()) / len(toes.verts)
    line_z = hip.z + (ankle_now.z - hip.z) * (knee_p.y - hip.y) / (ankle_now.y - hip.y)
    toward = (centre - ankle_now).normalized()
    return -(ankle_now - ankle), knee_p.z - line_z, toward


def check_bend(pivots, shapes, check):
    """Review Focus 4: at a positive knee angle both knees move backwards and
    both feet's toes point forwards, the right leg as the left."""
    found = {}
    for side, types in LEG_TYPES.items():
        top = pivots[types["shin"]]["max_deg"]
        _move, behind_still, toward_still = bend(pivots, shapes, side, 0.0)
        for knee in (top / 2, top):
            move, behind, toward = bend(pivots, shapes, side, knee)
            found[(side, knee)] = (move, behind, toward)
            check(move.z > 0.0 and behind > behind_still > 0.0 and toward.z < 0.0 and toward_still.z < 0.0,
                  f"same bend {types['shin']} at knee {knee:+g}: with the foot planted the knee moves {move.z:+.3f} m "
                  f"along z (backwards); it stands {behind:.3f} m behind the hip-ankle line ({behind_still:.3f} m "
                  f"neutral); the toes point {fmt(toward)} from the ankle ({fmt(toward_still)} neutral, -z forwards)")
    worst = 0.0
    for (side, knee), (move, behind, toward) in found.items():
        if side != "left":
            continue
        r_move, r_behind, r_toward = found[("right", knee)]
        worst = max(worst, abs(move.y - r_move.y), abs(move.z - r_move.z), abs(behind - r_behind),
                    abs(toward.y - r_toward.y), abs(toward.z - r_toward.z), abs(toward.x + r_toward.x))
    check(worst < 1e-6, f"same bend: the right leg bends as the left at each knee angle checked (largest difference "
                        f"{worst:.7f})")


def torso_cubes(layout):
    entry = layout["types"][TORSO]
    return {tuple(entry["origin"][i] + c[i] for i in range(3)) for c in entry["cubes"]}


def check_clearance(pivots, shapes, layout, check):
    """The brief's clearance: each joint at its minimum and then its maximum,
    one at a time with the others neutral, and the parts it turns stay out of
    the torso's cubes."""
    cubes = torso_cubes(layout)
    shrink = 1e-3
    verts, tris = [], []
    for cell in sorted(cubes):
        lo = Vector(c * CELL + shrink for c in cell)
        hi = Vector((c + 1) * CELL - shrink for c in cell)
        bm = bm_box(tuple(lo), tuple(hi))
        bm.faces.ensure_lookup_table()
        start = len(verts)
        verts += [v.co.copy() for v in bm.verts]
        tris += [tuple(start + v.index for v in f.verts) for f in bm.faces]
        bm.free()
    cube_tree = BVHTree.FromPolygons(verts, tris)

    def in_cube(v):
        g = godot(v)
        cell = tuple(math.floor(g[i] / CELL) for i in range(3))
        return cell in cubes and all(cell[i] * CELL + shrink < g[i] < (cell[i] + 1) * CELL - shrink for i in range(3))

    for side, types in LEG_TYPES.items():
        for segment in SEGMENTS:
            pivot = pivots[types[segment]]
            for degrees in (pivot["min_deg"], pivot["max_deg"]):
                pose = joint_pose(pivots, side, segment, degrees)
                least, entered = math.inf, []
                for carried in CARRIED[segment]:
                    for shape in shapes[types[carried]]:
                        placed_verts, tree, _lo, _hi = shape.placed(pose[types[carried]])
                        if tree.overlap(cube_tree) or any(in_cube(v) for v in placed_verts):
                            entered.append(f"{types[carried]}.{shape.name}")
                        least = min(least, min(cube_tree.find_nearest(v)[3] for v in placed_verts))
                names = ", ".join(CARRIED[segment])
                verb = "stays" if len(CARRIED[segment]) == 1 else "stay"
                # The tree holds the cubes shrunk by `shrink`: the distance to
                # the cubes themselves is that much less.
                check(not entered, f"clearance {side} {JOINT_NAMES[segment]} at {degrees:+g}: the {names} {verb} out "
                                   f"of the torso's cubes (least distance {least - shrink:.3f} m)"
                      + (f"; inside: {entered}" if entered else ""))


def check_joints(pivots, shapes, check):
    """Decision 2 of the brief's controller: at each joint's minimum, neutral
    and maximum, the child's lug and pin stay seated in the parent's housings,
    no gap opening, the lug centred on the axis; and nothing the joint turns
    passes through the parent beyond the joint's hardware."""
    torso = shapes_of(TORSO)
    for side, types in LEG_TYPES.items():
        for segment in SEGMENTS:
            pivot = pivots[types[segment]]
            child_hw, parent_hw = HARDWARE[segment]
            parent = PARENT[segment]
            parent_shapes = torso if parent is None else shapes[types[parent]]
            axis_point, axis = b(*pivot["p"]), b(*pivot["axis"]).normalized()
            for degrees in (pivot["min_deg"], 0.0, pivot["max_deg"]):
                pose = joint_pose(pivots, side, segment, degrees)
                fixed = Matrix.Identity(4) if parent is None else pose[types[parent]]
                parents = [(shape, shape.placed(fixed)) for shape in parent_shapes]
                held = [(shape, shape.placed(pose[types[segment]])) for shape in shapes[types[segment]]
                        if shape.name in child_hw]
                gaps = {shape.name: min(gap(h, placed) for _s, h in held) for shape, placed in parents
                        if shape.name in parent_hw}
                lug_verts = next(placed[0] for shape, placed in held if shape.name.endswith("_lug"))
                centre = sum(lug_verts, Vector()) / len(lug_verts)
                off_axis = (centre - axis_point - axis * (centre - axis_point).dot(axis)).length
                seated = all(g <= SEAT_GAP for g in gaps.values()) and len(gaps) == len(parent_hw)
                check(seated and off_axis <= AXIS_TOLERANCE,
                      f"seat {side} {JOINT_NAMES[segment]} at {degrees:+g}: the {segment}'s lug and pin to the "
                      + ", ".join(f"{name} {g:.3f} m" for name, g in sorted(gaps.items()))
                      + f" (limit {SEAT_GAP}); the lug's centre {off_axis:.4f} m off the axis")
                crossing = []
                for carried in CARRIED[segment]:
                    for shape in shapes[types[carried]]:
                        moving = shape.placed(pose[types[carried]])
                        for other, placed in parents:
                            if carried == segment and shape.name in child_hw and other.name in parent_hw:
                                continue
                            if passes_through(moving, placed):
                                crossing.append(f"{shape.name} x {other.name}")
                owner = "the torso" if parent is None else f"the {parent}"
                check(not crossing, f"no passing {side} {JOINT_NAMES[segment]} at {degrees:+g}: no part of the "
                                    f"{', '.join(CARRIED[segment])} passes through {owner} beyond the "
                                    f"{JOINT_NAMES[segment]}'s hardware"
                      + (f"; crossing: {crossing}" if crossing else ""))


def check_keep_clear(pivots, shapes, layout, check):
    """Each leg's box holds its thigh and shin at a finer grid of hip and knee
    angles than the one it was made from."""
    entry = layout["types"][TORSO]
    shift = Vector(entry["origin"]) * CELL
    for side in ("left", "right"):
        volume = next(v for v in entry["keep_clear"] if v["id"] == f"leg_{side}")
        centre, half = Vector(volume["center"]) + shift, Vector(volume["size"]) / 2
        worst = -math.inf
        count = 0
        for p in sweep_points(pivots, side, shapes, 28, 24):
            count += 1
            worst = max(worst, max(abs(p[i] - centre[i]) - half[i] for i in range(3)))
        check(worst <= 0.0, f"keep-clear leg_{side}: centre {fmt(centre)}, size {fmt(Vector(volume['size']))}; the "
                            f"thigh's and shin's hull points at every 2.5 degrees of hip and knee ({count} points) lie "
                            f"inside it, the nearest {-worst:.3f} m from its faces")


def run_checks(layout):
    results = []

    def check(ok, line):
        results.append((bool(ok), line))

    pivots = layout_pivots(layout)
    shapes = {type_id: shapes_of(type_id) for side in LEG_TYPES.values() for type_id in side.values()}
    check_pivots(pivots, check)
    check_mirror(shapes, layout, check)
    check_soles(shapes, check)
    check_bend(pivots, shapes, check)
    check_clearance(pivots, shapes, layout, check)
    check_joints(pivots, shapes, check)
    check_keep_clear(pivots, shapes, layout, check)
    return results


# --- Renders ---------------------------------------------------------------------

# Where --preview looks from, at PREVIEW_TARGET: (name, eye) in Godot's axes.
PREVIEW_TARGET = (0.0, 2.3, 0.0)
PREVIEW_EYES = (("front_left", (-8.5, 5.2, -9.5)), ("rear_right", (8.5, 5.6, 9.5)),
                ("side", (-14.5, 2.4, 0.0)), ("front", (0.8, 2.8, -14.5)))
RANGE_VIEWS = ("side", "three_quarter")


def render_range(folder):
    """Renders the saved base with one leg at every joint's minimum and the
    other at every joint's maximum, then the other way round."""
    folder = Path(folder).resolve()
    layout = json.loads(LAYOUT.read_text(encoding="utf-8"))
    pivots = layout_pivots(layout)
    for prefix, low, high in (("m2-bases-4-range", "left", "right"), ("m2-bases-4-range-swapped", "right", "left")):
        pose = {}
        for side, end in ((low, "min_deg"), (high, "max_deg")):
            angles = [pivots[LEG_TYPES[side][segment]][end] for segment in SEGMENTS]
            pose.update(leg_pose(pivots, side, *angles))
        render_views(BLEND, folder, prefix, pose=pose, views=RANGE_VIEWS)


# --- Main ------------------------------------------------------------------------

def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--range" in options:
        render_range(options["--range"])
        return
    s = BaseBuild("m04", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_torso(s)
    build_legs(s)
    declare_attachments(s)
    place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "m04", [], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, THRESHOLDS)
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")
    results = run_checks(json.loads(LAYOUT.read_text(encoding="utf-8")))
    for ok, line in results:
        print(f"{'PASS' if ok else 'FAIL'} {line}")
    passed = all(ok for ok, _line in results)
    print(f"m04 leg checks: {'PASS' if passed else 'FAIL'}")
    if not passed:
        sys.exit(1)


run_main(main)
