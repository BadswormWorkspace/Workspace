"""Build the Scrap Arena R07 flatbed truck base in Blender, cut it into 0.5 m cubes and export it.

R07 is the six-wheel compact flatbed truck of
art/studies/chassis-candidates/wheels-01.png: a cab over the front axle and a
long flat bed behind it with a lot of deck for modules, on a ladder frame with
a steered front axle and a driven tandem at the back. The core rides inside the
frame, in a bay between the front axle and the tandem.

  blender -b --factory-startup -P art/r07/build_r07.py
      builds the base through art/shared/base_pipeline.py: the glbs in
      game/data/models/r07/, art/r07/r07_layout.json and art/r07/r07.blend;
  blender -b --factory-startup -P art/r07/build_r07.py -- --preview=<folder>
      renders the uncut model from four sides with Eevee into <folder>, as
      art/r03/build_r03.py does, and stops.

Its module types:
  - r07_chassis, a body type: the ladder frame, whose rails end on the core
    bay's ring round the core; the front bumper with the front port and the
    grille; the front double wishbones with the steering rack; the tool boxes
    beside the core bay, which carry the side ports; the tandem's links,
    differentials and shafts; the rear bumper with the rear port and the mud
    flaps;
  - r07_cab, a body type: the cab over the front wheels with its windscreen,
    doors, hazard panel, fender flares, mirrors and exhaust stack, and the roof
    port on its roof, whose top gives the base its cab roof anchors;
  - r07_bed, a body type: the flat bed on its sub-frame, with the headboard, the
    striped side rails that carry the tandem's skirt hangers, and a grid of
    ports on its deck;
  - r07_wheel: the front left wheel. The other five are its placements, the
    right ones turned around, as with R03.

The keep-clear volumes stand for the base's own locomotion only
(m2-occupancy-design.md, goals 5 and 6): each wheel's spin and suspension
travel (on r07_wheel, so every placement has it) and each front wheel's
steering sweep (on r07_chassis, so the tandem's wheels have none: the game
steers only the wheels ahead of the centre of mass).

Each type's occupancy (m2-occupancy-design.md, goal 1) is a few convex shapes
authored round its whole model, since parts reach out of its cubes: the outer
half of the wheel; the cab's sides, flares, doors, mirrors, roof cap, roof
port marker, exhaust stack and air intake; the bed's headboard; the chassis'
core ring, skid plate, bumpers, tool boxes and mud flaps. The proxies only
claim the cubes.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Each type's parts stay in its own cubes
or in cells no type claims: the cut drops geometry in another type's cubes or
in the core's.
"""

import math
import sys
from pathlib import Path

import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
from base_pipeline import BACKWARD, CELL, FORWARD, SIDES, BaseBuild, bm_points, box_corners, run_main  # noqa: E402
from cel_preview import render_preview  # noqa: E402
from modelling import (b, bm_box, bm_box_between, bm_cylinder, bm_lathe, bm_oriented_box, bm_pipe,  # noqa: E402
                       bm_prism, bm_sweep, bm_tube, bolt_heads, box, coil_over, godot, number)
from wheel_linkage import (CARRIER_FACE, LINK_END, LINK_SPREAD, REAR_LINK_SPREAD, TIE_ROD_DZ,  # noqa: E402
                           carrier_face, carrier_profile, link, mirrored_cell, wheel_occupancy)

MODELS = PROJECT / "game" / "data" / "models" / "r07"
MODELS_RES = "res://data/models/r07"
LAYOUT = HERE / "r07_layout.json"
BLEND = HERE / "r07.blend"

CHASSIS, CAB, BED, WHEEL = "r07_chassis", "r07_cab", "r07_bed", "r07_wheel"
BUILD_ORDER = [WHEEL, CAB, BED, CHASSIS]
BODY_TYPES = [CHASSIS, CAB, BED]
# The wheel's proxy is a cylinder across 3 x 3 cells: it fills the four edge
# cells and the centre by far more than this, the four corners by far less, so
# each wheel takes a plus of five cubes, as the vehicle's wheel does.
THRESHOLDS = {WHEEL: 0.6}

# The wheels: the front left hub and the tyre. The hub sits at the centre of
# the wheel's 3 x 3 cells in y and z, where the game's footprint centre is;
# in x it is 0.19 m outboard of that centre, which the game steers about by up
# to 34 degrees (WheelMotion, CarHandling.MAX_STEER). The tyre's tread is
# WHEEL_RADIUS from the hub, so it stands 0.05 m off the floor until the
# game's ground probe lets the wheel down onto it.
WHEEL_RADIUS = 0.7
HUB = (-0.94, 0.75, -2.25)
# How far out from the hub's centre the bead ring's bolt heads stand.
WHEEL_OUTER = 0.24
MIDDLE_Z = 0.75
REAR_Z = 2.25
TYRE_HALF = 0.23
STEER_PIVOT_X = 0.75
TRAVEL = 0.15
# As on R03: the game moves each wheel's whole model, so the linkage (front
# wishbones and tie rods, the tandem's links and drive shafts) and the wheels
# meet on the grid seam at |x| 0.5 as art/shared/wheel_linkage.py sets out
# (LINK_END and the carrier).
# The cells of the left wheels' origins: front, middle and rear axle.
FRONT_LEFT_CELL = (-2, 0, -6)
MIDDLE_LEFT_CELL = (-2, 0, 0)
REAR_LEFT_CELL = (-2, 0, 3)
# The core rides in the frame's bay between the front axle and the tandem.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-3, -2)]
# Each type's origin cell, its lowest cell on each axis.
ORIGINS = {CHASSIS: (-3, 1, -7), CAB: (-2, 3, -7), BED: (-3, 3, -2)}

# The frame: the rails, between the bumpers, and the core bay's ring.
RAIL_X = (0.18, 0.3)
RAIL_Y = (1.2, 1.497)
BUMPER_FRONT, BUMPER_BACK = -3.45, 3.32
FRONT_RAIL_Z = (-3.15, -1.53)
REAR_RAIL_Z = (-0.47, 3.15)
BAY_Z = (-1.53, -0.47)
# The cab: its body, over the front wheels, and the roof cap on it.
CAB_FRONT, CAB_BACK = -3.25, -1.25
CAB_HALF = 1.12
CAB_FLOOR = 1.65
CAB_TOP = 2.98
ROOF_TOP = 3.05
FLARE_OUT = 1.24
# The bed: the deck's top and extent, and the side rails' outer face.
DECK_TOP = 1.95
BED_FRONT, BED_BACK = -0.98, 3.25
BED_HALF = 1.25
RAIL_FACE = 1.254


# --- Helpers ---------------------------------------------------------------------

def slab(bm, points, out, depth):
    """A flat plate from a convex polygon of Godot points, raised by depth along out."""
    lift = Vector(out) * depth
    low = [bm.verts.new(b(*p)) for p in points]
    high = [bm.verts.new(b(*(Vector(p) + lift))) for p in points]
    faces = [bm.faces.new(low), bm.faces.new(list(reversed(high)))]
    for i in range(len(points)):
        j = (i + 1) % len(points)
        faces.append(bm.faces.new([low[i], low[j], high[j], high[i]]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return bm


def hazard_stripes(bm, origin, along, up, out, length, height, pitch=0.2, depth=0.004):
    """Diagonal stripes leaning 45 degrees on a flat face, kept inside a panel
    of `length` along and `height` up from origin, raised along out."""
    origin, along, up = Vector(origin), Vector(along), Vector(up)
    width = pitch / 2
    start = 0.0
    while start + width + height <= length + 1e-9:
        corners = ((start, 0.0), (start + width, 0.0), (start + width + height, height), (start + height, height))
        slab(bm, [origin + along * a + up * c for a, c in corners], out, depth)
        start += pitch
    return bm


# --- The wheel -------------------------------------------------------------------

def build_wheel(s):
    """The front left wheel: a truck tyre with staggered blocks and shoulder
    lugs, a yellow dished rim with ribs and a bolted ring, a hub with its nuts,
    and on its inner side a brake drum, the spindle and the round carrier the
    linkage ends on. Nothing on it steers or stands off the hub axis, as the
    game spins the whole wheel."""
    cx, cy, cz = HUB
    out = -1.0  # The left wheel's outer face looks towards -x.

    def at(d, r, t):
        return (cx + out * d, cy + r * math.cos(t), cz + r * math.sin(t))

    def frame(t):
        return Vector((0.0, math.cos(t), math.sin(t))), Vector((0.0, -math.sin(t), math.cos(t)))

    base = 0.655
    tyre = [(0.44, -0.19), (0.47, -0.213), (0.56, -0.22), (0.62, -0.215), (0.645, -0.2), (base, -0.17),
            (base, 0.17), (0.645, 0.2), (0.62, 0.215), (0.56, 0.22), (0.47, 0.213), (0.44, 0.19)]
    s.part(WHEEL, "tyre", bm_lathe(bmesh.new(), HUB, tyre, 32, out), "rubber")
    tread = bmesh.new()
    count = 20
    across = Vector((out, 0.0, 0.0))
    for k in range(count):
        for row, d in enumerate((-0.1, 0.1)):
            t = 2 * math.pi * (k + 0.5 * row) / count
            radial, tangent = frame(t)
            lean = math.radians(15 if row == 0 else -15)
            a = across * math.cos(lean) + tangent * math.sin(lean)
            tn = tangent * math.cos(lean) - across * math.sin(lean)
            bm_oriented_box(tread, Vector(at(d, base + 0.018, t)), (a * 0.075, radial * 0.024, tn * 0.055))
        if k % 2:
            continue
        t = 2 * math.pi * (k + 0.25) / count
        radial, tangent = frame(t)
        for d in (-0.214, 0.214):
            bm_oriented_box(tread, Vector(at(d, 0.615, t)), (Vector((0.016, 0.0, 0.0)), radial * 0.04, tangent * 0.05))
    s.part(WHEEL, "tread", tread, "rubber")
    # The rim: its barrel, a dish from the bead to the hub with ribs on it, a
    # bolted ring at the bead.
    barrel = [(0.445, -0.19), (0.445, 0.19), (0.43, 0.19), (0.43, -0.19)]
    s.part(WHEEL, "rim_barrel", bm_lathe(bmesh.new(), HUB, barrel, 24, out, smooth=False), "accent")
    dish = [(0.448, 0.195), (0.448, 0.177), (0.16, 0.1), (0.16, 0.118)]
    s.part(WHEEL, "dish", bm_lathe(bmesh.new(), HUB, dish, 24, out, smooth=False), "accent")

    def on_dish(r):
        return 0.118 + (r - 0.16) * (0.195 - 0.118) / (0.448 - 0.16)

    ribs = bmesh.new()
    for k in range(6):
        t = 2 * math.pi * k / 6
        _radial, tangent = frame(t)
        inner, outer = Vector(at(on_dish(0.19) + 0.008, 0.19, t)), Vector(at(on_dish(0.41) + 0.01, 0.41, t))
        along = (outer - inner) / 2
        bm_oriented_box(ribs, (inner + outer) / 2, (along, tangent * 0.026, along.cross(tangent).normalized() * 0.016))
    s.part(WHEEL, "dish_ribs", ribs, "panel")
    ring = [(0.475, 0.226), (0.475, 0.196), (0.43, 0.196), (0.43, 0.226)]
    s.part(WHEEL, "bead_ring", bm_lathe(bmesh.new(), HUB, ring, 24, out, smooth=False), "steel")
    heads = bmesh.new()
    for k in range(12):
        bm_cylinder(at(0.231, 0.452, 2 * math.pi * (k + 0.5) / 12), "x", 0.014, 0.012, segments=6, bm=heads)
    s.part(WHEEL, "bead_ring_bolts", heads, "steel")
    # The hub: a flange over the dish's inner edge on a barrel from the brake
    # drum's face, its nuts, a dark cap and the valve.
    s.part(WHEEL, "hub", bm_cylinder(at(0.125, 0, 0), "x", 0.175, 0.05, segments=16), "steel", bevel=0.006)
    s.part(WHEEL, "hub_barrel", bm_cylinder(at(0.025, 0, 0), "x", 0.11, 0.15, segments=16), "steel")
    nuts = bmesh.new()
    for k in range(8):
        bm_cylinder(at(0.157, 0.095, 2 * math.pi * k / 8), "x", 0.016, 0.016, segments=6, bm=nuts)
    s.part(WHEEL, "lug_nuts", nuts, "steel")
    s.part(WHEEL, "cap", bm_cylinder(at(0.16, 0, 0), "x", 0.06, 0.03, segments=12), "track")
    s.part(WHEEL, "cap_nut", bm_cylinder(at(0.18, 0, 0), "x", 0.025, 0.014, segments=6), "steel")
    s.part(WHEEL, "valve", bm_cylinder(at(0.2, 0.39, math.radians(100)), "x", 0.01, 0.03, segments=6), "steel")
    # The inner side: a finned brake drum inside the rim, the spindle, and the
    # carrier: a drum from the wheel's cubes' inner edge, chamfered at its face
    # with a groove round it, as R03's.
    drum = [(0.06, -0.3), (0.24, -0.3), (0.26, -0.28), (0.26, -0.21), (0.245, -0.2), (0.245, -0.17), (0.26, -0.16),
            (0.26, -0.07), (0.22, -0.05), (0.06, -0.05)]
    s.part(WHEEL, "brake_drum", bm_lathe(bmesh.new(), HUB, drum, 24, out, smooth=False), "steel")
    face = carrier_face(cx)
    s.part(WHEEL, "carrier", bm_lathe(bmesh.new(), HUB, carrier_profile(cx), 32, out, smooth=False), "track")
    spindle_end = face + 0.004
    s.part(WHEEL, "spindle", bm_cylinder(at((spindle_end - 0.05) / 2, 0, 0), "x", 0.06, abs(spindle_end) - 0.05,
                                         segments=12), "steel")
    s.proxy(WHEEL, bm_cylinder((-0.75, cy, cz), "x", WHEEL_RADIUS, CELL, segments=48))
    # Its occupancy: a round prism about the axle, from the bead ring's bolts
    # on the outer face to the cubes' inner edge, where the carrier ends.
    outer = cx + out * WHEEL_OUTER
    s.occupancy(WHEEL, wheel_occupancy(outer, cy, cz, WHEEL_RADIUS), "wheel")


# --- The chassis -----------------------------------------------------------------

def build_chassis(s):
    build_frame(s)
    build_core_bay(s)
    build_front_bumper(s)
    build_front_suspension(s)
    build_tool_boxes(s)
    for z in (MIDDLE_Z, REAR_Z):
        build_tandem_axle(s, z)
    build_drive_line(s)
    build_rear_end(s)
    proxy_chassis(s)


def build_frame(s):
    """The ladder frame: two deep rails from the front bumper to the core bay
    and from it to the rear bumper, cross members, and bolts along the rails."""
    rails = bmesh.new()
    for side in SIDES:
        for z0, z1 in (FRONT_RAIL_Z, REAR_RAIL_Z):
            box(rails, (side * RAIL_X[0], RAIL_Y[0], z0), (side * RAIL_X[1], RAIL_Y[1], z1))
    s.part(CHASSIS, "rails", rails, "track", bevel=0.01)
    members = bmesh.new()
    for z in (-2.95, 3.0):
        box(members, (-RAIL_X[0], 1.25, z - 0.05), (RAIL_X[0], 1.45, z + 0.05))
    for z in (HUB[2] - 0.3, MIDDLE_Z, REAR_Z):
        box(members, (-RAIL_X[0], 1.22, z - 0.06), (RAIL_X[0], 1.4, z + 0.06))
    s.part(CHASSIS, "cross_members", members, "track", bevel=0.006)
    heads = bmesh.new()
    zs = [-3.0, -2.6, -2.2, -1.8] + [-0.3 + 0.4 * k for k in range(9)]
    for side in SIDES:
        bolt_heads(heads, [(side * (RAIL_X[1] + 0.004), 1.43, z) for z in zs], "x")
    s.part(CHASSIS, "rail_bolts", heads, "steel")


def build_core_bay(s):
    """The bay the core rides in, inside the frame: a ring at the rails' height
    that the rails end on, bulkheads with stiffeners under its front and rear
    bars, and a skid plate under the core."""
    top, low = RAIL_Y[1], RAIL_Y[0]
    ring = bmesh.new()
    box(ring, (-0.53, low, BAY_Z[0]), (0.53, top, -1.505))
    box(ring, (-0.53, low, -0.495), (0.53, top, BAY_Z[1]))
    for side in SIDES:
        box(ring, (side * 0.505, low, -1.505), (side * 0.53, top, -0.495))
    s.part(CHASSIS, "core_ring", ring, "track", bevel=0.006)
    plates = bmesh.new()
    box(plates, (-0.49, 0.497, BAY_Z[0]), (0.49, low, -1.505))
    box(plates, (-0.49, 0.497, -0.495), (0.49, low, BAY_Z[1]))
    s.part(CHASSIS, "bulkheads", plates, "panel", bevel=0.005)
    stiffeners = bmesh.new()
    for z in (BAY_Z[0] - 0.0075, BAY_Z[1] + 0.0075):
        for x in (-1, 1):
            bm_box_between(stiffeners, (x * 0.44, 0.55, z), (-x * 0.44, 1.15, z), 0.05, 0.015, up=(0, 0, 1))
    s.part(CHASSIS, "bulkhead_stiffeners", stiffeners, "steel", bevel=0.003)
    s.part(CHASSIS, "core_skid_plate", box(bmesh.new(), (-0.49, 0.462, BAY_Z[0]), (0.49, 0.497, BAY_Z[1])), "steel",
           bevel=0.004)


def drop_brackets(z0, z1):
    """A plate under each rail's end, from inside the rail down into a
    bumper's top (y 1.0), the bumper hanging below the rails."""
    bm = bmesh.new()
    for side in SIDES:
        box(bm, (side * (RAIL_X[0] + 0.01), 0.97, z0), (side * (RAIL_X[1] - 0.01), RAIL_Y[0] + 0.02, z1))
    return bm


def build_front_bumper(s):
    """A deep bumper hung from the rails' front ends on drop brackets, with a
    push plate in its middle, the front port's seat, square headlight boxes at
    its ends, tow hooks under it, and the grille between it and the cab."""
    s.part(CHASSIS, "front_bumper", box(bmesh.new(), (-1.2, 0.62, BUMPER_FRONT), (1.2, 1.0, FRONT_RAIL_Z[0])),
           "steel", bevel=0.015)
    s.part(CHASSIS, "front_bumper_brackets", drop_brackets(FRONT_RAIL_Z[0] - 0.02, FRONT_RAIL_Z[0] + 0.17), "steel",
           bevel=0.005)
    plate = box(bmesh.new(), (-0.25, 0.64, BUMPER_FRONT - 0.02), (0.25, 0.98, BUMPER_FRONT))
    s.part(CHASSIS, "front_push_plate", plate, "panel", bevel=0.006)
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, BUMPER_FRONT - 0.025) for x in (-0.22, 0.22) for y in (0.67, 0.95)], "z")
    s.part(CHASSIS, "front_push_plate_bolts", heads, "steel")
    housings, lenses, hooks = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        box(housings, (side * 0.8, 0.68, BUMPER_FRONT - 0.04), (side * 1.1, 0.94, BUMPER_FRONT))
        box(lenses, (side * 0.83, 0.71, BUMPER_FRONT - 0.045), (side * 1.07, 0.91, BUMPER_FRONT - 0.04))
        box(hooks, (side * 0.43, 0.53, BUMPER_FRONT - 0.03), (side * 0.55, 0.62, -3.3))
        bm_cylinder((side * 0.49, 0.575, BUMPER_FRONT - 0.015), "x", 0.022, 0.14, segments=8, bm=hooks)
    s.part(CHASSIS, "headlight_boxes", housings, "track", solid=False)
    s.part(CHASSIS, "headlights", lenses, "lamp", solid=False)
    s.part(CHASSIS, "tow_hooks", hooks, "steel")
    s.part(CHASSIS, "grille", box(bmesh.new(), (-0.95, 1.0, -3.2), (0.95, 1.495, -3.17)), "track", bevel=0.005)
    bars = bmesh.new()
    for k in range(6):
        y = 1.06 + 0.075 * k
        box(bars, (-0.9, y - 0.012, -3.215), (0.9, y + 0.012, -3.2))
    s.part(CHASSIS, "grille_bars", bars, "steel")


def build_front_suspension(s):
    """Double wishbones and a coil-over for each front wheel, from brackets
    under the rails to the wheel's carrier, a shock tower on the rail, and the
    steering rack across the frame with its tie rods to the carrier, ahead of
    the hub."""
    arms, brackets, rods = bmesh.new(), bmesh.new(), bmesh.new()
    damper_parts = (bmesh.new(), bmesh.new(), bmesh.new())
    z = HUB[2]
    lower_y, upper_y = HUB[1] - LINK_SPREAD, HUB[1] + LINK_SPREAD
    for side in SIDES:
        def p(x, y, dz=0.0):
            return (side * x, y, z + dz)
        for dz in (-0.2, 0.2):
            link(arms, p(0.27, 0.6, dz), side, lower_y, z, 0.022, 0.03 if dz < 0 else None)
            link(arms, p(0.29, 0.98, dz), side, upper_y, z, 0.02, 0.028 if dz < 0 else None)
            box(brackets, p(0.22, 0.55, dz - 0.035), p(0.31, RAIL_Y[0], dz + 0.035))
        # The coil-over stands on a cross bar of the lower arm and passes
        # between the upper arm's tubes to the tower on the rail.
        t = (0.36 - 0.27) / (LINK_END - 0.025 - 0.27)
        bar_y = 0.6 + (lower_y - 0.6) * t
        bm_tube(arms, p(0.36, bar_y, -0.2 * (1 - t)), p(0.36, bar_y, 0.2 * (1 - t)), 0.016)
        coil_over(damper_parts, p(0.36, bar_y + 0.016, 0.0), p(0.34, 1.19, 0.0), spring_radius=0.042)
        box(brackets, p(0.27, 1.15, -0.06), p(0.4, 1.32, 0.06))
        link(rods, p(0.26, HUB[1], -0.3), side, HUB[1], z + TIE_ROD_DZ, 0.016, 0.022)
    bm_tube(rods, (-0.26, HUB[1], z - 0.3), (0.26, HUB[1], z - 0.3), 0.035, segments=12)
    box(brackets, (-0.06, HUB[1] + 0.03, z - 0.33), (0.06, 1.22, z - 0.27))
    s.part(CHASSIS, "front_arms", arms, "steel", solid=False)
    s.part(CHASSIS, "front_suspension_brackets", brackets, "steel")
    s.part(CHASSIS, "steering", rods, "steel", solid=False)
    s.part(CHASSIS, "front_dampers", damper_parts[0], "track", solid=False)
    s.part(CHASSIS, "front_damper_shafts", damper_parts[1], "steel", solid=False)
    s.part(CHASSIS, "front_springs", damper_parts[2], "accent", solid=False)


def build_tool_boxes(s):
    """A tool box each side of the core bay, between the front wheel and the
    tandem, hung from the bay's ring: its outer face is the side port's seat,
    with latches clear of it, a lid line and a tread plate on top."""
    boxes, lids, latches, treads, brackets = (bmesh.new() for _ in range(5))
    for side in SIDES:
        box(boxes, (side * 0.6, 0.58, -1.35), (side * BED_HALF, 1.42, -0.05))
        box(lids, (side * BED_HALF, 1.29, -1.33), (side * (BED_HALF + 0.004), 1.305, -0.07))
        for z in (-1.15, -0.3):
            box(latches, (side * BED_HALF, 1.2, z - 0.04), (side * (BED_HALF + 0.018), 1.28, z + 0.04))
        box(treads, (side * 0.64, 1.42, -1.31), (side * 1.21, 1.427, -0.09))
        for z in (-1.15, -0.65):
            box(brackets, (side * 0.52, 1.3, z - 0.05), (side * 0.61, 1.42, z + 0.05))
    s.part(CHASSIS, "tool_boxes", boxes, "paint", bevel=0.02)
    s.part(CHASSIS, "tool_box_lid_lines", lids, "track")
    s.part(CHASSIS, "tool_box_latches", latches, "steel")
    s.part(CHASSIS, "tool_box_treads", treads, "track")
    s.part(CHASSIS, "tool_box_brackets", brackets, "track")


def build_tandem_axle(s, z):
    """One axle of the driven tandem: for each wheel a lower link from ahead
    and an upper link from behind to the carrier, a coil-over from the lower
    link to a tower on the rail; the differential hung from a cross member, and
    drive shafts with boots out to the carriers."""
    name = "middle" if z == MIDDLE_Z else "rear"
    links, brackets = bmesh.new(), bmesh.new()
    damper_parts = (bmesh.new(), bmesh.new(), bmesh.new())
    for side in SIDES:
        def p(x, y, dz=0.0):
            return (side * x, y, z + dz)
        link(links, p(0.27, 0.6, -0.4), side, HUB[1] - REAR_LINK_SPREAD, z, 0.024, 0.028)
        link(links, p(0.29, 0.95, 0.4), side, HUB[1] + REAR_LINK_SPREAD, z, 0.02, 0.026)
        box(brackets, p(0.22, 0.55, -0.435), p(0.31, RAIL_Y[0], -0.365))
        box(brackets, p(0.22, 0.88, 0.365), p(0.31, RAIL_Y[0], 0.435))
        t = 0.55
        foot = (0.27 + (LINK_END - 0.025 - 0.27) * t, 0.6 + (HUB[1] - REAR_LINK_SPREAD - 0.6) * t, -0.4 * (1 - t))
        coil_over(damper_parts, p(foot[0], foot[1] + 0.018, foot[2]), p(0.35, 1.19, -0.26), spring_radius=0.042)
        box(brackets, p(0.27, 1.15, -0.32), p(0.4, 1.32, -0.2))
    s.part(CHASSIS, f"{name}_links", links, "steel", solid=False)
    s.part(CHASSIS, f"{name}_suspension_brackets", brackets, "steel")
    s.part(CHASSIS, f"{name}_dampers", damper_parts[0], "track", solid=False)
    s.part(CHASSIS, f"{name}_damper_shafts", damper_parts[1], "steel", solid=False)
    s.part(CHASSIS, f"{name}_springs", damper_parts[2], "accent", solid=False)
    diff = bmesh.new()
    bm_cylinder((0.0, HUB[1], z), "z", 0.15, 0.22, segments=16, bm=diff)
    bm_cylinder((0.0, HUB[1], z), "x", 0.085, 0.36, segments=12, bm=diff)
    box(diff, (-0.08, HUB[1] + 0.13, z - 0.05), (0.08, 1.225, z + 0.05))
    s.part(CHASSIS, f"{name}_differential", diff, "steel", bevel=0.006)
    s.part(CHASSIS, f"{name}_differential_cover", bm_cylinder((0.0, HUB[1], z + 0.125), "z", 0.11, 0.03, segments=16),
           "track")
    shafts, boots = bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_tube(shafts, (side * 0.18, HUB[1], z), (side * LINK_END, HUB[1], z), 0.024)
        inner = sorted((side * 0.18, side * 0.25))
        outer = sorted((side * 0.43, side * LINK_END))
        bm_cylinder(((inner[0] + inner[1]) / 2, HUB[1], z), "x", 0.045 if side > 0 else 0.03, 0.07, segments=12,
                    bm=boots, radius_end=0.03 if side > 0 else 0.045)
        # The outer boot fits between the links' ball joints.
        bm_cylinder(((outer[0] + outer[1]) / 2, HUB[1], z), "x", 0.028 if side > 0 else 0.035, 0.065, segments=12,
                    bm=boots, radius_end=0.035 if side > 0 else 0.028)
    s.part(CHASSIS, f"{name}_drive_shafts", shafts, "steel", solid=False)
    s.part(CHASSIS, f"{name}_shaft_boots", boots, "rubber", solid=False)


def build_drive_line(s):
    """The propeller shaft from the core bay's rear bulkhead to the middle
    differential and on to the rear one, with yokes at its joints."""
    shafts, yokes = bmesh.new(), bmesh.new()
    y = HUB[1]
    bm_tube(shafts, (0.0, y + 0.04, BAY_Z[1] + 0.015), (0.0, y, MIDDLE_Z - 0.11), 0.035, segments=12)
    bm_tube(shafts, (0.0, y, MIDDLE_Z + 0.11), (0.0, y, REAR_Z - 0.11), 0.035, segments=12)
    bm_cylinder((0.0, y + 0.04, BAY_Z[1] + 0.025), "z", 0.07, 0.02, segments=12, bm=yokes)
    for z in (MIDDLE_Z - 0.125, MIDDLE_Z + 0.125, REAR_Z - 0.125):
        box(yokes, (-0.055, y - 0.055, z - 0.02), (0.055, y + 0.055, z + 0.02))
    s.part(CHASSIS, "prop_shafts", shafts, "steel", solid=False)
    s.part(CHASSIS, "prop_shaft_yokes", yokes, "track", solid=False)


def build_rear_end(s):
    """The rear bumper hung from the rails' ends on drop brackets, with its
    push plate, the rear port's seat, square tail light boxes, and mud flaps
    behind the rear wheels on a bar from the rails."""
    s.part(CHASSIS, "rear_bumper", box(bmesh.new(), (-1.2, 0.62, REAR_RAIL_Z[1]), (1.2, 1.0, BUMPER_BACK)), "steel",
           bevel=0.015)
    s.part(CHASSIS, "rear_bumper_brackets", drop_brackets(REAR_RAIL_Z[1] - 0.17, REAR_RAIL_Z[1] + 0.1), "steel",
           bevel=0.005)
    s.part(CHASSIS, "rear_push_plate", box(bmesh.new(), (-0.25, 0.64, BUMPER_BACK), (0.25, 0.98, BUMPER_BACK + 0.05)),
           "panel", bevel=0.006)
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, BUMPER_BACK + 0.055) for x in (-0.22, 0.22) for y in (0.67, 0.95)], "z")
    s.part(CHASSIS, "rear_push_plate_bolts", heads, "steel")
    housings, lenses, bar, flaps = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        box(housings, (side * 0.8, 0.68, BUMPER_BACK), (side * 1.1, 0.94, BUMPER_BACK + 0.04))
        box(lenses, (side * 0.83, 0.71, BUMPER_BACK + 0.04), (side * 1.07, 0.91, BUMPER_BACK + 0.045))
        bm_tube(bar, (side * RAIL_X[1], 1.38, 3.08), (side * 1.18, 1.38, 3.08), 0.02, segments=8)
        box(flaps, (side * 0.7, 0.3, 3.07), (side * 1.18, 1.36, 3.09))
    s.part(CHASSIS, "tail_light_boxes", housings, "track", solid=False)
    s.part(CHASSIS, "tail_lights", lenses, "lamp", solid=False)
    s.part(CHASSIS, "mud_flap_bar", bar, "steel", solid=False)
    s.part(CHASSIS, "mud_flaps", flaps, "rubber", solid=False)


def proxy_chassis(s):
    """Boxes on the cell grid: the frame between the bumpers (the core's cells
    stay the core's), the bumpers' outer ends and the tool boxes."""
    s.proxy(CHASSIS, bm_box((-0.5, 0.5, -3.5), (0.5, 1.5, 3.5)))
    for side in SIDES:
        x = sorted((side * 0.5, side * 1.5))
        for z0, z1 in ((-3.5, -3.0), (-1.5, 0.0), (3.0, 3.5)):
            s.proxy(CHASSIS, bm_box((x[0], 0.5, z0), (x[1], 1.5, z1)))
    occupy_chassis(s)


def occupy_chassis(s):
    """The chassis' occupancy: the frame from port marker to port marker, with
    the core bay's ring and skid plate; the front bumper with its lamps under
    the grille; the tool boxes across the bay with the side port markers; the
    rear bumper with its lamps and the mud flaps on their bar."""
    s.occupancy(CHASSIS, bm_box((-0.535, 0.455, -3.51), (0.535, RAIL_Y[1] + 0.003, 3.41)), "frame")
    front = box_corners((-1.205, 0.525, -3.5), (1.205, 1.005, BUMPER_FRONT + 0.305))
    front += box_corners((-0.955, 1.0, -3.22), (0.955, RAIL_Y[1] + 0.003, -3.165))
    s.occupancy(CHASSIS, bm_points(front), "front_bumper")
    s.occupancy(CHASSIS, bm_box((-1.29, 0.575, -1.355), (1.29, 1.43, -0.045)), "tool_boxes")
    rear = box_corners((-1.205, 0.615, BUMPER_BACK - 0.175), (1.205, 1.005, BUMPER_BACK + 0.05))
    rear += box_corners((-1.185, 0.295, 3.055), (1.185, 1.405, 3.105))
    s.occupancy(CHASSIS, bm_points(rear), "rear_end")


# --- The cab ---------------------------------------------------------------------

def windscreen_point(t, lift=0.0):
    """A point (z, y) on the cab's raked windscreen face, t from its foot to its
    top, lifted out of the face."""
    z0, y0, z1, y1 = CAB_FRONT, 2.15, -3.05, 2.9
    length = math.hypot(z1 - z0, y1 - y0)
    nz, ny = -(y1 - y0) / length, (z1 - z0) / length
    return z0 + (z1 - z0) * t + nz * lift, y0 + (y1 - y0) * t + ny * lift


def build_cab(s):
    """The cab over the front wheels: a body with a raked windscreen and a low
    valance in front of the frame, sitting on four mounts on the rails; the
    roof cap with its visor and the roof port; doors with windows, coloured
    panels and the number; the hazard panel; fender flares over the wheels;
    mirrors, grab handles, an exhaust stack and an air intake behind it."""
    profile = [(CAB_FRONT, 1.505), (CAB_FRONT, 2.15), (-3.05, 2.9), (-2.97, CAB_TOP), (-1.33, CAB_TOP),
               (CAB_BACK, 2.9), (CAB_BACK, CAB_FLOOR), (-3.06, CAB_FLOOR), (-3.1, 1.505)]
    s.part(CAB, "body", bm_prism(profile, "x", -CAB_HALF, CAB_HALF), "panel", bevel=0.03)
    mounts = bmesh.new()
    for side in SIDES:
        for z0, z1 in ((-3.05, -2.9), (-1.65, -1.55)):
            box(mounts, (side * RAIL_X[0], 1.503, z0), (side * RAIL_X[1], CAB_FLOOR + 0.01, z1))
    s.part(CAB, "mounts", mounts, "track")
    # The roof cap, its front overhanging the windscreen as a visor, bolts
    # round its edge and marker lamps on the visor's front.
    s.part(CAB, "roof_cap", box(bmesh.new(), (-1.14, CAB_TOP - 0.005, -3.1), (1.14, ROOF_TOP, -1.28)), "steel",
           bevel=0.012)
    heads = bmesh.new()
    bolt_heads(heads, [(x, ROOF_TOP + 0.006, z) for x in (-1.08, 1.08) for z in (-2.95, -2.2, -1.42)], "y")
    s.part(CAB, "roof_bolts", heads, "steel")
    lamps = bmesh.new()
    for x in (-0.35, 0.0, 0.35):
        box(lamps, (x - 0.05, CAB_TOP + 0.015, -3.112), (x + 0.05, ROOF_TOP - 0.015, -3.1))
    s.part(CAB, "roof_lamps", lamps, "lamp", solid=False)
    # The windscreen in two halves, its pillar and the wipers.
    glass = [windscreen_point(0.06), windscreen_point(0.94), windscreen_point(0.94, 0.012),
             windscreen_point(0.06, 0.012)]
    s.part(CAB, "windscreen", bm_prism(glass, "x", -0.98, 0.98), "glass", solid=False)
    pillar = [windscreen_point(0.04), windscreen_point(0.96), windscreen_point(0.96, 0.02),
              windscreen_point(0.04, 0.02)]
    s.part(CAB, "windscreen_pillar", bm_prism(pillar, "x", -0.03, 0.03), "track")
    wipers = bmesh.new()
    for x in (-0.85, 0.12):
        z0, y0 = windscreen_point(0.12, 0.02)
        z1, y1 = windscreen_point(0.45, 0.02)
        bm_box_between(wipers, (x, y0, z0), (x + 0.6, y1, z1), 0.015, 0.01)
    s.part(CAB, "wipers", wipers, "steel", solid=False)
    # Side windows with frames, door lines, coloured door panels with the
    # number, handles.
    windows, frames, lines, panels, numbers, handles = (bmesh.new() for _ in range(6))
    for side in SIDES:
        x0, x1 = side * CAB_HALF, side * (CAB_HALF + 0.008)
        box(windows, (x0, 2.22, -2.95), (x1, 2.8, -2.08))
        for lo, hi in (((2.8, -2.99), (2.84, -2.04)), ((2.18, -2.99), (2.22, -2.04)), ((2.22, -2.99), (2.8, -2.95)),
                       ((2.22, -2.08), (2.8, -2.04))):
            box(frames, (x0, lo[0], lo[1]), (side * (CAB_HALF + 0.01), hi[0], hi[1]))
        for z in (-3.02, -2.02):
            box(lines, (x0, CAB_FLOOR + 0.05, z - 0.006), (side * (CAB_HALF + 0.004), 2.9, z + 0.006))
        box(panels, (x0, 1.72, -2.96), (side * (CAB_HALF + 0.005), 2.14, -2.06))
        box(handles, (side * (CAB_HALF + 0.005), 2.07, -2.24), (side * (CAB_HALF + 0.03), 2.11, -2.12))
        # Read from outside, the left side runs to +z and the right to -z.
        if side < 0:
            number(numbers, "07", (-(CAB_HALF + 0.005), 1.8, -2.78), (0, 0, 1), (0, 1, 0), (-1, 0, 0), 0.13, 0.26)
        else:
            number(numbers, "07", (CAB_HALF + 0.005, 1.8, -2.47), (0, 0, -1), (0, 1, 0), (1, 0, 0), 0.13, 0.26)
    s.part(CAB, "side_windows", windows, "glass", solid=False)
    s.part(CAB, "window_frames", frames, "track")
    s.part(CAB, "door_lines", lines, "track")
    s.part(CAB, "door_panels", panels, "paint")
    s.part(CAB, "door_numbers", numbers, "marking")
    s.part(CAB, "door_handles", handles, "steel")
    # The hazard panel across the cab's front and the indicators beside it.
    front = CAB_FRONT - 0.012
    s.part(CAB, "hazard_panel", box(bmesh.new(), (-0.98, 1.72, front), (0.98, 2.08, CAB_FRONT)), "accent")
    stripes = hazard_stripes(bmesh.new(), (-0.98, 1.72, front), (1, 0, 0), (0, 1, 0), (0, 0, -1), 1.96, 0.36,
                             pitch=0.18)
    s.part(CAB, "hazard_stripes", stripes, "track")
    indicators = bmesh.new()
    for side in SIDES:
        box(indicators, (side * 1.0, 1.8, CAB_FRONT - 0.015), (side * 1.09, 1.95, CAB_FRONT))
    s.part(CAB, "indicators", indicators, "lamp", solid=False)
    build_cab_fenders(s)
    build_cab_fittings(s)
    s.proxy(CAB, bm_box((-1.0, 1.5, -3.5), (1.0, 3.0, -1.0)))
    occupy_cab(s)


def occupy_cab(s):
    """The cab's occupancy: the cab with its raked windscreen, door handles,
    grab handles, roof cap and the roof port's marker; on each side the fender
    flare and the mirror; the exhaust stack and the air intake behind it, with
    their brackets."""
    half = 1.18
    body = [(CAB_FRONT - 0.02, 1.5), (CAB_BACK + 0.005, 1.5), (CAB_BACK + 0.005, ROOF_TOP + 0.04),
            (-3.13, ROOF_TOP + 0.04), (CAB_FRONT - 0.02, 2.15)]
    s.occupancy(CAB, bm_prism(body, "x", -half, half), "cab")
    for side, name in ((-1, "left"), (1, "right")):
        x = sorted((side * 1.095, side * (FLARE_OUT + 0.02)))
        s.occupancy(CAB, bm_box((x[0], 1.515, -3.105), (x[1], CAB_FLOOR + 0.135, -1.395)), f"flare_{name}")
        head = box_corners((side * 1.275, 2.245, -3.105), (side * 1.335, 2.705, -3.035))
        arm = box_corners((side * 1.17, 2.582, -3.04), (side * 1.28, 2.618, -2.982))
        s.occupancy(CAB, bm_points(head + arm), f"mirror_{name}")
    s.occupancy(CAB, bm_box((0.975, 1.695, CAB_BACK - 0.005), (1.125, 3.31, -1.035)), "exhaust")
    s.occupancy(CAB, bm_box((-1.155, 1.695, CAB_BACK - 0.005), (-0.945, 3.26, -1.045)), "intake")


def flare_bottom(z):
    """The fender flares' underside: level 0.05 m above the front tyre at full
    bump over the wheel, falling at the ends, where the steered tyre is lower."""
    if -2.95 <= z <= -1.55:
        return CAB_FLOOR
    edge = -2.95 if z < -2.95 else -1.55
    return CAB_FLOOR - (CAB_FLOOR - 1.52) * abs(z - edge) / 0.15


def build_cab_fenders(s):
    """A flare along each side of the cab over the front wheel, covering the
    tyre's outer shoulder; its outer face carries the skirts' hanger."""
    zs = [-3.1, -3.025, -2.95] + [-2.8 + 0.25 * k for k in range(5)] + [-1.55, -1.475, -1.4]
    flares, heads = bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_sweep(flares, [[(side * x, flare_bottom(z) + y, z) for x, y in ((1.1, 0.0), (FLARE_OUT, 0.0),
                                                                           (FLARE_OUT, 0.13), (1.1, 0.13))]
                          for z in zs])
        bolt_heads(heads, [(side * (FLARE_OUT + 0.004), CAB_FLOOR + 0.1, z) for z in (-2.75, -1.75)], "x")
    s.part(CAB, "fender_flares", flares, "track", bevel=0.008)
    s.part(CAB, "fender_flare_bolts", heads, "steel")


def build_cab_fittings(s):
    """Mirrors on arms from the cab's front corners, grab handles by the doors,
    an exhaust stack with its heat shield behind the right of the cab and an air
    intake behind the left, both held to the cab's back."""
    arms, heads, handles = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        bm_pipe(arms, [(side * CAB_HALF, 2.6, -3.0), (side * 1.27, 2.6, -3.02), (side * 1.3, 2.5, -3.05)], 0.014,
                segments=8, bend=0.04)
        box(heads, (side * 1.28, 2.25, -3.1), (side * 1.33, 2.7, -3.04))
        bm_pipe(handles, [(side * CAB_HALF, 1.85, -1.98), (side * 1.16, 1.88, -1.98), (side * 1.16, 2.52, -1.98),
                          (side * CAB_HALF, 2.55, -1.98)], 0.014, segments=8, bend=0.03)
    s.part(CAB, "mirror_arms", arms, "steel", solid=False)
    s.part(CAB, "mirror_heads", heads, "track", solid=False)
    s.part(CAB, "grab_handles", handles, "steel", solid=False)
    z = -1.15
    stack, shield, caps, brackets = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    bm_pipe(stack, [(1.05, 1.7, z), (1.05, 3.15, z), (1.05, 3.28, z + 0.06)], 0.055, segments=12, bend=0.08)
    bm_cylinder((1.05, 2.65, z), "y", 0.072, 0.6, segments=12, bm=shield)
    bm_cylinder((-1.05, 3.22, z), "y", 0.1, 0.07, segments=12, bm=caps)
    for x in (-1.05, 1.05):
        for y in (2.0, 2.8):
            box(brackets, (x - 0.03, y - 0.03, CAB_BACK - 0.005), (x + 0.03, y + 0.03, z - 0.03))
    s.part(CAB, "exhaust_stack", stack, "steel", solid=False)
    s.part(CAB, "heat_shield", shield, "steel", solid=False)
    s.part(CAB, "stack_brackets", brackets, "track")
    s.part(CAB, "air_intake", box(bmesh.new(), (-1.1, 1.7, z - 0.05), (-1.0, 3.19, z + 0.05)), "track", solid=False,
           bevel=0.01)
    s.part(CAB, "air_intake_cap", caps, "track", solid=False)


# --- The bed ---------------------------------------------------------------------

def build_bed(s):
    """The flat bed: a sub-frame on the rails, cross members under a steel
    deck with tread strips, deep side rails striped yellow and black with stake
    pockets, a headboard behind the cab, and clearance lamps at the back. The
    deck's top carries the grid of ports and the bed's roof anchors."""
    frame = bmesh.new()
    for side in SIDES:
        box(frame, (side * RAIL_X[0], 1.503, BED_FRONT), (side * RAIL_X[1], 1.72, BED_BACK - 0.07))
    s.part(BED, "sub_frame", frame, "track", bevel=0.006)
    members = bmesh.new()
    for k in range(9):
        z = -0.85 + 0.5 * k
        box(members, (-1.2, 1.72, z - 0.04), (1.2, DECK_TOP - 0.05, z + 0.04))
    s.part(BED, "cross_members", members, "track")
    s.part(BED, "deck", box(bmesh.new(), (-1.2, DECK_TOP - 0.05, BED_FRONT), (1.2, DECK_TOP, BED_BACK - 0.05)), "steel",
           bevel=0.005)
    strips = bmesh.new()
    for x in (-0.375, 0.375):
        box(strips, (x - 0.015, DECK_TOP, BED_FRONT + 0.08), (x + 0.015, DECK_TOP + 0.007, BED_BACK - 0.1))
    s.part(BED, "deck_strips", strips, "steel")
    rails = bmesh.new()
    for side in SIDES:
        box(rails, (side * 1.2, 1.56, BED_FRONT), (side * BED_HALF, DECK_TOP + 0.02, BED_BACK))
    box(rails, (-1.2, 1.56, BED_BACK - 0.05), (1.2, DECK_TOP + 0.02, BED_BACK))
    s.part(BED, "side_rails", rails, "panel", bevel=0.006)
    panels, stripes = bmesh.new(), bmesh.new()
    length = BED_BACK - 0.04 - (BED_FRONT + 0.04)
    for side in SIDES:
        box(panels, (side * BED_HALF, 1.6, BED_FRONT + 0.04), (side * RAIL_FACE, 1.93, BED_BACK - 0.04))
        start = (BED_FRONT + 0.04) if side < 0 else (BED_BACK - 0.04)
        hazard_stripes(stripes, (side * RAIL_FACE, 1.6, start), (0, 0, -side), (0, 1, 0), (side, 0, 0), length, 0.33,
                       pitch=0.22)
    box(panels, (-1.21, 1.6, BED_BACK), (1.21, 1.93, BED_BACK + 0.004))
    hazard_stripes(stripes, (1.21, 1.6, BED_BACK + 0.004), (-1, 0, 0), (0, 1, 0), (0, 0, 1), 2.42, 0.33, pitch=0.22)
    s.part(BED, "rail_panels", panels, "accent")
    s.part(BED, "rail_stripes", stripes, "track")
    pockets = bmesh.new()
    for side in SIDES:
        for z in (0.0, 1.5, 3.0):
            box(pockets, (side * (RAIL_FACE + 0.004), 1.62, z - 0.045), (side * (RAIL_FACE + 0.035), 1.9, z + 0.045))
    s.part(BED, "stake_pockets", pockets, "steel")
    # The headboard: posts, a top beam, a panel and its ribs facing the deck.
    board = bmesh.new()
    for side in SIDES:
        box(board, (side * 1.12, DECK_TOP, BED_FRONT), (side * 1.2, 2.62, -0.92))
    box(board, (-1.2, 2.56, BED_FRONT), (1.2, 2.62, -0.92))
    box(board, (-1.12, DECK_TOP, -0.972), (1.12, 2.56, -0.952))
    s.part(BED, "headboard", board, "paint", bevel=0.008)
    ribs = bmesh.new()
    for y in (2.12, 2.36):
        box(ribs, (-1.12, y - 0.02, -0.952), (1.12, y + 0.02, -0.94))
    s.part(BED, "headboard_ribs", ribs, "steel")
    lamps = bmesh.new()
    for side in SIDES:
        box(lamps, (side * 1.05, 1.8, BED_BACK + 0.008), (side * 1.17, 1.9, BED_BACK + 0.02))
    s.part(BED, "clearance_lamps", lamps, "lamp", solid=False)
    s.proxy(BED, bm_box((-1.5, 1.5, -1.0), (1.5, 2.0, 3.5)))
    # Its occupancy: the bed with its stake pockets, deck port markers and
    # clearance lamps, and the headboard above it.
    s.occupancy(BED, bm_box((-1.295, 1.5, BED_FRONT - 0.005), (1.295, 1.995, BED_BACK + 0.025)), "bed")
    s.occupancy(BED, bm_box((-1.205, DECK_TOP - 0.01, BED_FRONT - 0.005), (1.205, 2.625, -0.915)), "headboard")


# --- The detail pass (docs/scrap-arena/detail-target.md) -------------------------
# Every added part is not solid, so skin never rests on it and the anchors stay;
# a skin anchor's rays start 0.3 m outside its face and must first meet a solid
# part, so a part in the way takes the anchor off. Parts stand in the gaps
# between the rays: the five points of each anchored face (its centre and 0.15 m
# from it along both axes) stay clear, and so does the deck. Each group of parts
# gets an occupancy shape, the convex hull of its vertices, one per feature and
# side so that a hull holds little air.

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


class Detail:
    """The parts that are not solid of a detail pass, and their groups."""

    def __init__(self, s):
        self.s = s
        self.groups = {}

    def add(self, module, name, bm, slot, group, bevel=0.0):
        self.groups.setdefault((module, group), []).extend(hull_points(bm))
        self.s.part(module, name, bm, slot, bevel, solid=False)

    def finish(self):
        for (module, group), points in self.groups.items():
            self.s.occupancy(module, occupancy_shape(points), group)


def lamp_cage(bm, x0, x1, y0, y1, z, reach, radius=0.009):
    """A wire cage over a lamp: a frame `reach` out from the housing's face at z
    (negative reach towards -z), held by four posts and crossed by two bars."""
    zf = z + reach
    tip = z - math.copysign(0.012, reach)
    for a, c in ((y0, y0), (y1, y1)):
        bm_tube(bm, (x0, a, zf), (x1, c, zf), radius, segments=5)
    for x in (x0, x1):
        bm_tube(bm, (x, y0, zf), (x, y1, zf), radius, segments=5)
        for y in (y0, y1):
            bm_tube(bm, (x, y, tip), (x, y, zf), radius, segments=5)
    for t in (1 / 3, 2 / 3):
        y = y0 + (y1 - y0) * t
        bm_tube(bm, (x0, y, zf), (x1, y, zf), radius * 0.8, segments=5)
    return bm


def build_detail(s):
    d = Detail(s)
    build_cab_guards(d)
    build_cab_roof(d)
    build_cab_armour(d)
    build_bed_detail(d)
    build_chassis_detail(d)
    build_heavy_armour(d)
    d.finish()


def build_heavy_armour(d):
    """The large volumes, the ones that change the outline: overlapping plates
    on the bed's stakes with a spare wheel and jerrycans on them, armour on the
    fender flares and the cab's rear corners, a sun shade over the windscreen,
    tall exhaust tips and a plough under the front bumper."""
    # The side anchors' rays end below y 1.9, so the bed's sides are free above
    # the rails.
    for side, name in ((-1, "left"), (1, "right")):
        slots = ("panel", "paint", "steel", "panel")
        spans = ((-0.9, 0.2, 2.02, 2.46), (0.1, 1.2, 1.99, 2.36), (1.1, 2.3, 2.04, 2.52), (2.2, 3.2, 2.0, 2.4))
        for k, ((z0, z1, y0, y1), slot) in enumerate(zip(spans, slots)):
            plate, heads = bmesh.new(), bmesh.new()
            x0 = 1.245 + 0.018 * (k % 2)
            x1 = x0 + 0.04
            profile = [(z0, y0), (z1, y0), (z1, y1 - 0.09), (z1 - 0.12, y1), (z0 + 0.12, y1), (z0, y1 - 0.09)]
            bm_prism(profile, "x", side * x0, side * x1, bm=plate)
            bolt_heads(heads, [(side * x1, y, z) for y in (y0 + 0.07, y1 - 0.12) for z in (z0 + 0.09, z1 - 0.09)],
                       "x", radius=0.028, length=0.03)
            d.add(BED, f"side_plate_{name}_{k}", plate, slot, f"side_plate_{name}_{k}", 0.01)
            d.add(BED, f"side_plate_bolts_{name}_{k}", heads, "steel", f"side_plate_{name}_{k}")
    # A spare wheel hung outside the left plates.
    tyre, rim, tread, strap = (bmesh.new() for _ in range(4))
    centre = (-1.39, 2.38, 1.7)
    profile = [(0.24, -0.09), (0.37, -0.11), (0.43, -0.07), (0.43, 0.07), (0.37, 0.11), (0.24, 0.09)]
    bm_lathe(tyre, centre, profile, 28, -1.0)
    for k in range(14):
        t = 2 * math.pi * k / 14
        radial = Vector((0.0, math.cos(t), math.sin(t)))
        tangent = Vector((0.0, -math.sin(t), math.cos(t)))
        bm_oriented_box(tread, Vector(centre) + radial * 0.44, (Vector((0.085, 0.0, 0.0)), radial * 0.022,
                                                               tangent * 0.045))
    bm_cylinder((-1.39, 2.38, 1.7), "x", 0.255, 0.1, segments=20, bm=rim)
    bm_cylinder((-1.455, 2.38, 1.7), "x", 0.08, 0.05, segments=12, bm=strap)
    box(strap, (-1.47, 2.355, 1.42), (-1.45, 2.405, 1.98))
    box(strap, (-1.45, 2.35, 1.67), (-1.27, 2.41, 1.73))
    d.add(BED, "spare_tyre", tyre, "rubber", "spare_wheel")
    d.add(BED, "spare_tread", tread, "rubber", "spare_wheel")
    d.add(BED, "spare_rim", rim, "accent", "spare_wheel")
    d.add(BED, "spare_strap", strap, "steel", "spare_wheel")
    # Two jerrycans outside the right plates.
    cans, straps = bmesh.new(), bmesh.new()
    for z in (0.55, 0.95):
        box(cans, (1.29, 2.05, z - 0.16), (1.47, 2.52, z + 0.16))
        bm_cylinder((1.38, 2.55, z + 0.08), "y", 0.035, 0.08, segments=10, bm=cans)
        box(straps, (1.25, 2.22, z - 0.03), (1.49, 2.3, z + 0.03))
    d.add(BED, "jerrycans", cans, "paint", "jerrycans", 0.03)
    d.add(BED, "jerrycan_straps", straps, "track", "jerrycans")
    for side, name in ((-1, "left"), (1, "right")):
        # Plates over the fender flare, above its hanger.
        flare, spikes = bmesh.new(), bmesh.new()
        for z0, z1, lift in ((-3.08, -2.55, 0.0), (-2.62, -1.95, 0.012), (-2.02, -1.42, 0.0)):
            profile = [(side * 1.1, 1.765 + lift), (side * 1.36, 1.765 + lift), (side * 1.36, 1.788 + lift),
                       (side * 1.1, 1.8 + lift)]
            bm_prism(profile, "z", z0, z1, bm=flare)
        for z in (-2.85, -2.3, -1.75):
            spike(spikes, (side * 1.34, 1.778, z), (side * 1.47, 1.778, z), 0.024)
        d.add(CAB, f"flare_armour_{name}", flare, "steel", f"flare_armour_{name}", 0.008)
        d.add(CAB, f"flare_spikes_{name}", spikes, "track", f"flare_armour_{name}")
        # A plate on the cab's rear corner, behind the anchored faces.
        corner, heads = bmesh.new(), bmesh.new()
        box(corner, (side * (CAB_HALF - 0.01), 1.95, -1.49), (side * (CAB_HALF + 0.055), 2.86, -1.26))
        bolt_heads(heads, [(side * (CAB_HALF + 0.055), y, z) for y in (2.05, 2.4, 2.76) for z in (-1.45, -1.3)], "x",
                   radius=0.02, length=0.022)
        d.add(CAB, f"corner_plate_{name}", corner, "steel", f"corner_plate_{name}", 0.012)
        d.add(CAB, f"corner_plate_bolts_{name}", heads, "track", f"corner_plate_{name}")
    # A sun shade over the windscreen's top, under the light bar.
    shade = bmesh.new()
    bm_prism([(-3.34, 2.83), (-3.34, 2.87), (-3.05, 3.0), (-3.0, 2.95)], "x", -1.08, 1.08, bm=shade)
    d.add(CAB, "sun_shade", shade, "paint", "sun_shade", 0.008)
    # A tall tip on the exhaust stack.
    tip, collar = bmesh.new(), bmesh.new()
    bm_tube(tip, (1.05, 3.2, -1.12), (1.05, 3.55, -1.04), 0.085, segments=14, radius_end=0.105)
    bm_cylinder((1.05, 3.23, -1.115), "y", 0.1, 0.05, segments=14, bm=collar)
    d.add(CAB, "exhaust_tip", tip, "steel", "exhaust_tip")
    d.add(CAB, "exhaust_collar", collar, "track", "exhaust_tip")
    # A plough under the front bumper, in two blades that meet ahead of it.
    for side, name in ((-1, "left"), (1, "right")):
        blade, arms, teeth = bmesh.new(), bmesh.new(), bmesh.new()
        outline = [(0.0, -3.82), (side * 1.3, -3.52), (side * 1.3, -3.45), (0.0, -3.75)]
        bm_prism(outline, "y", 0.3, 0.66, bm=blade)
        bm_box_between(arms, (side * 0.7, 0.66, -3.3), (side * 0.7, 0.46, -3.6), 0.09, 0.07)
        for x in (0.25, 0.6, 0.95):
            z = -3.82 + 0.3 * x / 1.3
            spike(teeth, (side * x, 0.36, z + 0.02), (side * x, 0.32, z - 0.17), 0.045)
        d.add(CHASSIS, f"plough_blade_{name}", blade, "accent", f"plough_{name}", 0.012)
        d.add(CHASSIS, f"plough_arm_{name}", arms, "steel", f"plough_{name}")
        d.add(CHASSIS, f"plough_teeth_{name}", teeth, "track", f"plough_{name}")


def build_cab_guards(d):
    """A brush guard ahead of the cab's front, bars over the windscreen and over
    the side windows, with the guard's spikes."""
    guard, spikes = bmesh.new(), bmesh.new()
    zf = CAB_FRONT - 0.11
    # The cab's lower front has anchors at x -0.75, -0.25, 0.25 and 0.75, y 1.75:
    # the posts stand between their rays, at x = 0, +-0.5, +-1, the rails between
    # the rays' heights, at y 1.675 and 1.825, and above them at 2.0.
    for x in (-1.0, -0.5, 0.0, 0.5, 1.0):
        bm_tube(guard, (x, 1.56, zf), (x, 2.1, zf), 0.028, segments=8)
        for y in (1.675, 1.825):
            bm_tube(guard, (x, y, CAB_FRONT + 0.01), (x, y, zf), 0.012, segments=6)
            spike(spikes, (x, y, zf - 0.005), (x, y, zf - 0.13), 0.02)
    for y in (1.675, 1.825, 2.0):
        bm_tube(guard, (-1.0, y, zf), (1.0, y, zf), 0.022, segments=6)
    d.add(CAB, "brush_guard", guard, "steel", "brush_guard")
    d.add(CAB, "brush_guard_spikes", spikes, "track", "brush_guard")
    # Bars over the windscreen, lifted 0.05 m off it on feet from the body.
    bars, feet = bmesh.new(), bmesh.new()
    for t in (0.2, 0.4, 0.6, 0.8):
        z, y = windscreen_point(t, 0.05)
        bm_tube(bars, (-0.97, y, z), (0.97, y, z), 0.018, segments=6)
    for x in (-0.97, -0.65, 0.0, 0.65, 0.97):
        z0, y0 = windscreen_point(0.1, 0.05)
        z1, y1 = windscreen_point(0.9, 0.05)
        bm_tube(bars, (x, y0, z0), (x, y1, z1), 0.018, segments=6)
        for t in (0.1, 0.9):
            za, ya = windscreen_point(t, -0.01)
            zb, yb = windscreen_point(t, 0.05)
            bm_tube(feet, (x, ya, za), (x, yb, zb), 0.02, segments=6)
    d.add(CAB, "windscreen_bars", bars, "steel", "windscreen_guard")
    d.add(CAB, "windscreen_bar_feet", feet, "track", "windscreen_guard")
    # Bars over each side window, on stand-offs from the window frame.
    for side, name in ((-1, "left"), (1, "right")):
        bars, posts = bmesh.new(), bmesh.new()
        x = side * (CAB_HALF + 0.04)
        for z in (-2.9, -2.7, -2.5, -2.3, -2.1):
            bm_tube(bars, (x, 2.2, z), (x, 2.82, z), 0.018, segments=6)
        for y in (2.2, 2.82):
            bm_tube(bars, (x, y, -2.95), (x, y, -2.06), 0.02, segments=6)
            for z in (-2.95, -2.06):
                bm_tube(posts, (side * (CAB_HALF - 0.01), y, z), (x, y, z), 0.014, segments=6)
        d.add(CAB, f"window_bars_{name}", bars, "steel", f"window_guard_{name}")
        d.add(CAB, f"window_bar_posts_{name}", posts, "track", f"window_guard_{name}")


def build_cab_roof(d):
    """A light bar on the roof's visor, a rack along the roof's edges, an
    antenna, and bands on the exhaust stack."""
    # The roof port stands at x 0, z -2.75 and the roof anchors' rays fill the
    # roof between x -0.9 and 0.9: the rack keeps to the edges and the back.
    bar, lamps, cage, posts = (bmesh.new() for _ in range(4))
    zb = -3.0
    for x in (-0.8, 0.8):
        box(posts, (x - 0.03, ROOF_TOP - 0.01, zb - 0.04), (x + 0.03, 3.19, zb + 0.04))
    box(bar, (-0.9, 3.17, zb - 0.05), (0.9, 3.29, zb + 0.05))
    for x in (-0.6, -0.3, 0.0, 0.3, 0.6):
        bm_cylinder((x, 3.23, zb - 0.07), "z", 0.05, 0.04, segments=12, bm=lamps)
    lamp_cage(cage, -0.9, 0.9, 3.17, 3.29, zb - 0.05, -0.1)
    d.add(CAB, "light_bar_posts", posts, "track", "light_bar")
    d.add(CAB, "light_bar", bar, "steel", "light_bar", 0.008)
    d.add(CAB, "light_bar_lamps", lamps, "lamp", "light_bar")
    d.add(CAB, "light_bar_cage", cage, "steel", "light_bar")
    for side, name in ((-1, "left"), (1, "right")):
        rack = bmesh.new()
        x = side * 1.075
        for z in (-3.0, -2.5, -2.0, -1.45):
            bm_tube(rack, (x, ROOF_TOP - 0.01, z), (x, 3.22, z), 0.024, segments=6)
        bm_tube(rack, (x, 3.22, -3.0), (x, 3.22, -1.45), 0.028, segments=6)
        d.add(CAB, f"roof_rack_{name}", rack, "steel", f"roof_rack_{name}")
    rear = bmesh.new()
    bm_tube(rear, (-1.075, 3.22, -1.45), (1.075, 3.22, -1.45), 0.028, segments=6)
    d.add(CAB, "roof_rack_rear", rear, "steel", "roof_rack_rear")
    # A whip antenna with a pennant at the roof's rear left corner.
    mast, flag = bmesh.new(), bmesh.new()
    bm_cylinder((-0.95, ROOF_TOP + 0.02, -1.45), "y", 0.03, 0.08, segments=10, bm=mast)
    bm_tube(mast, (-0.95, ROOF_TOP, -1.45), (-0.95, 4.0, -1.45), 0.009, segments=6, radius_end=0.003)
    box(flag, (-0.953, 3.78, -1.45), (-0.947, 3.93, -1.2))
    d.add(CAB, "antenna", mast, "steel", "antenna")
    d.add(CAB, "antenna_flag", flag, "accent", "antenna")
    # Bands round the exhaust stack's heat shield.
    bands = bmesh.new()
    for y in (2.2, 2.65, 3.0):
        bm_cylinder((1.05, y, -1.15), "y", 0.08, 0.035, segments=12, bm=bands)
    d.add(CAB, "stack_bands", bands, "track", "stack_bands")


def build_cab_armour(d):
    """Welded plates on each door, ahead of and behind the number, with bolts."""
    for side, name in ((-1, "left"), (1, "right")):
        plates, heads = bmesh.new(), bmesh.new()
        x0, x1 = side * (CAB_HALF + 0.003), side * (CAB_HALF + 0.03)
        box(plates, (x0, 1.74, -2.38), (x1, 2.1, -2.1))
        box(plates, (side * (CAB_HALF + 0.025), 1.8, -2.3), (side * (CAB_HALF + 0.045), 2.03, -2.16))
        box(plates, (x0, 1.74, -2.96), (x1, 2.1, -2.84))
        bolt_heads(heads, [(side * (CAB_HALF + 0.03), y, z) for y in (1.78, 2.06) for z in (-2.34, -2.14)], "x")
        bolt_heads(heads, [(side * (CAB_HALF + 0.03), y, -2.9) for y in (1.78, 2.06)], "x")
        bolt_heads(heads, [(side * (CAB_HALF + 0.05), y, z) for y in (1.84, 1.99) for z in (-2.26, -2.2)], "x")
        d.add(CAB, f"door_plates_{name}", plates, "panel", f"door_plates_{name}", 0.006)
        d.add(CAB, f"door_plate_bolts_{name}", heads, "steel", f"door_plates_{name}")


def build_bed_detail(d):
    """Stakes and rails on the bed's sides, a bar through the stake pockets, a
    headache rack over the headboard, and cages over the clearance lamps."""
    # The deck, x within 0.9 of the middle, is the anchors' and the ports': the
    # stakes stand on the side rails, outside it.
    for side, name in ((-1, "left"), (1, "right")):
        stakes, bar = bmesh.new(), bmesh.new()
        x = side * 1.225
        for z in (-0.55, 0.25, 1.25, 2.25, 3.15):
            bm_tube(stakes, (x, DECK_TOP + 0.01, z), (x, 2.3, z), 0.036, segments=8)
        for y in (2.12, 2.3):
            bm_tube(stakes, (x, y, -0.93), (x, y, 3.2), 0.028, segments=6)
        # The bar threads the stake pockets, at 1.675 between the anchors' rays.
        bm_tube(bar, (side * 1.272, 1.675, -0.93), (side * 1.272, 1.675, 3.2), 0.014, segments=6)
        for z in (-0.55, 0.5, 1.0, 2.0, 2.5, 3.15):
            box(bar, (side * 1.25, 1.64, z - 0.02), (side * 1.285, 1.71, z + 0.02))
        d.add(BED, f"stakes_{name}", stakes, "steel", f"stakes_{name}")
        d.add(BED, f"stake_bar_{name}", bar, "track", f"stake_bar_{name}")
    # The headache rack: two posts, a top bar, uprights between them, braces,
    # spikes along the top and two floodlights facing the deck.
    rack, spikes, lamps, lenses = (bmesh.new() for _ in range(4))
    zr = -0.95
    # Everything stays under y 3.0: the cut drops what is farther than a cell's
    # reach from the bed's cubes.
    for x in (-1.16, 1.16):
        bm_tube(rack, (x, 2.58, zr), (x, 2.86, zr), 0.028, segments=8)
        bm_tube(rack, (x, 2.6, zr), (x * 0.86, 2.82, zr), 0.014, segments=6)
    bm_tube(rack, (-1.16, 2.84, zr), (1.16, 2.84, zr), 0.026, segments=8)
    bm_tube(rack, (-1.16, 2.72, zr), (1.16, 2.72, zr), 0.014, segments=6)
    for x in (-0.8, -0.4, 0.0, 0.4, 0.8):
        bm_tube(rack, (x, 2.58, zr), (x, 2.84, zr), 0.013, segments=6)
        spike(spikes, (x, 2.84, zr), (x, 2.99, zr), 0.02)
    for x in (-0.6, 0.6):
        box(lamps, (x - 0.1, 2.83, zr - 0.06), (x + 0.1, 2.97, zr + 0.06))
        bm_cylinder((x, 2.9, zr + 0.065), "z", 0.055, 0.02, segments=12, bm=lenses)
    d.add(BED, "headache_rack", rack, "steel", "headache_rack")
    d.add(BED, "headache_rack_spikes", spikes, "track", "headache_rack")
    d.add(BED, "floodlights", lamps, "track", "headache_rack", 0.006)
    d.add(BED, "floodlight_lenses", lenses, "lamp", "headache_rack")
    # Cages over the clearance lamps at the bed's back.
    for side, name in ((-1, "left"), (1, "right")):
        cages = bmesh.new()
        lamp_cage(cages, *sorted((side * 1.03, side * 1.19)), 1.78, 1.92, BED_BACK + 0.005, 0.06)
        d.add(BED, f"clearance_cage_{name}", cages, "steel", f"clearance_cage_{name}")


def build_chassis_detail(d):
    """Armoured wedges and spikes either side of each bumper's push plate,
    cages over the lamps, and straps round the tool boxes."""
    for end, z, sign in (("front", BUMPER_FRONT, -1), ("rear", BUMPER_BACK, 1)):
        for side, name in ((-1, "left"), (1, "right")):
            wedge, spikes, heads, cage = (bmesh.new() for _ in range(4))
            z0 = z - sign * 0.005
            profile = [(side * 0.34, z0), (side * 0.78, z0), (side * 0.78, z0 + sign * 0.15),
                       (side * 0.5, z0 + sign * 0.2)]
            bm_prism(profile, "y", 0.64, 0.98, bm=wedge)
            for x in (0.58, 0.7):
                for y in (0.72, 0.9):
                    spike(spikes, (side * x, y, z0 + sign * 0.15), (side * x, y, z0 + sign * 0.36), 0.025)
            bolt_heads(heads, [(side * x, y, z0 + sign * 0.172) for x in (0.56, 0.7) for y in (0.67, 0.95)], "z")
            hx = sorted((side * 0.8, side * 1.1))
            lamp_cage(cage, hx[0], hx[1], 0.68, 0.94, z0 + sign * 0.035, sign * 0.09)
            d.add(CHASSIS, f"{end}_ram_wedge_{name}", wedge, "steel", f"{end}_ram_{name}", 0.008)
            d.add(CHASSIS, f"{end}_ram_spikes_{name}", spikes, "track", f"{end}_ram_{name}")
            d.add(CHASSIS, f"{end}_ram_bolts_{name}", heads, "steel", f"{end}_ram_{name}")
            d.add(CHASSIS, f"{end}_lamp_cage_{name}", cage, "steel", f"{end}_lamp_cage_{name}")
    for side, name in ((-1, "left"), (1, "right")):
        straps, heads = bmesh.new(), bmesh.new()
        for z in (-1.28, -1.0):
            box(straps, (side * (BED_HALF - 0.005), 0.6, z - 0.025), (side * (BED_HALF + 0.014), 1.4, z + 0.025))
            bolt_heads(heads, [(side * (BED_HALF + 0.014), y, z) for y in (0.68, 1.32)], "x")
        d.add(CHASSIS, f"tool_box_straps_{name}", straps, "track", f"tool_box_straps_{name}", 0.004)
        d.add(CHASSIS, f"tool_box_strap_bolts_{name}", heads, "steel", f"tool_box_straps_{name}")


# --- Ports, skin anchors and keep-clear volumes ----------------------------------

def declare_attachments(s):
    """The ports, the hangers over the wheels and the locomotion's keep-clear
    volumes. Each port's and hanger's p lies on its type's solid surface, n
    pointing out of it, in or next to the cube `cell`."""
    s.port(CHASSIS, "front", (0, 1, -7), (0.0, 0.81, BUMPER_FRONT - 0.02), (0, 0, -1), (0, 1, 0))
    s.port(CAB, "roof", (0, 5, -6), (0.0, ROOF_TOP, -2.75), (0, 1, 0), (0, 0, -1))
    s.port(CHASSIS, "left", (-3, 1, -2), (-BED_HALF, 0.95, -0.75), (-1, 0, 0), (0, 1, 0))
    s.port(CHASSIS, "right", (2, 1, -2), (BED_HALF, 0.95, -0.75), (1, 0, 0), (0, 1, 0))
    s.port(CHASSIS, "rear", (0, 1, 6), (0.0, 0.81, BUMPER_BACK + 0.05), (0, 0, 1), (0, 1, 0))
    # The deck's grid: three columns 0.75 m apart, four rows 1 m apart.
    for column, x, cx in (("left", -0.75, -2), ("centre", 0.0, 0), ("right", 0.75, 1)):
        for row, z in enumerate((-0.25, 0.75, 1.75, 2.75), start=1):
            s.port(BED, f"deck_{column}_{row}", (cx, 3, math.floor(z / CELL)), (x, DECK_TOP, z), (0, 1, 0), (0, 0, -1))
    # A hanger on each cab flare over the front wheels and on each bed side
    # rail over the tandem's wheels, facing out.
    for side, name in ((-1, "left"), (1, "right")):
        s.hanger(CAB, f"front_{name}", (-2 if side < 0 else 1, 3, -5),
                 (side * FLARE_OUT, CAB_FLOOR + 0.065, HUB[2] + 0.05), (side, 0, 0), (0, 1, 0))
        for axle, z in (("middle", MIDDLE_Z), ("rear", REAR_Z)):
            s.hanger(BED, f"{axle}_{name}", (-3 if side < 0 else 2, 3, math.floor(z / CELL)),
                     (side * RAIL_FACE, 1.8, z), (side, 0, 0), (0, 1, 0))
    # Each wheel's spin and suspension travel, at every placement, from the
    # tyre's outer face to the carrier's inner face.
    outer, inner = HUB[0] - (TYRE_HALF + 0.03), -(CARRIER_FACE - 0.005)
    s.keep_clear_cylinder(WHEEL, "spin_travel", ((outer + inner) / 2, HUB[1], HUB[2]), (1, 0, 0),
                          WHEEL_RADIUS + TRAVEL + 0.01, (inner - outer) / 2)
    # Each front wheel's steering sweep, about the game's steering axis through
    # the wheel's footprint centre: the farthest corner of the tyre from it,
    # over the tyre's height and travel.
    reach = math.hypot(abs(abs(HUB[0]) - STEER_PIVOT_X) + TYRE_HALF, WHEEL_RADIUS) + 0.015
    for side, name in ((-1, "left"), (1, "right")):
        s.keep_clear_cylinder(CHASSIS, f"steer_front_{name}", (side * STEER_PIVOT_X, HUB[1], HUB[2]), (0, 1, 0),
                              reach, WHEEL_RADIUS + TRAVEL + 0.02)


def place_modules(s):
    for z, cell in ((HUB[2], FRONT_LEFT_CELL), (MIDDLE_Z, MIDDLE_LEFT_CELL), (REAR_Z, REAR_LEFT_CELL)):
        assert cell[2] == round(z / CELL - 1.5), (z, cell)
    for cell in (FRONT_LEFT_CELL, MIDDLE_LEFT_CELL, REAR_LEFT_CELL):
        s.place(WHEEL, cell, FORWARD)
    for cell in (FRONT_LEFT_CELL, MIDDLE_LEFT_CELL, REAR_LEFT_CELL):
        s.place(WHEEL, mirrored_cell(cell, 3), BACKWARD)
    for type_id in (CHASSIS, CAB, BED):
        s.place(type_id, ORIGINS[type_id], FORWARD)


# --- Preview ---------------------------------------------------------------------

# Where --preview looks from, at PREVIEW_TARGET: (name, eye) in Godot's axes.
PREVIEW_TARGET = (0.0, 1.35, 0.0)
PREVIEW_EYES = (("front_left", (-7.6, 4.2, -8.4)), ("rear_right", (7.6, 4.6, 8.4)),
                ("side", (-12.5, 1.9, 0.0)), ("front", (0.8, 2.3, -11.5)))


# --- Main ------------------------------------------------------------------------

def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    preview = next((a.split("=", 1)[1] for a in args if a.startswith("--preview=")), None)
    s = BaseBuild("r07", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_chassis(s)
    build_cab(s)
    build_bed(s)
    build_detail(s)
    declare_attachments(s)
    place_modules(s)
    if preview:
        render_preview(s.design, preview, "r07", [(WHEEL, FRONT_LEFT_CELL)], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, THRESHOLDS)
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
