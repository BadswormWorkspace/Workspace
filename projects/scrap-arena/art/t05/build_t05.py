"""Build the Scrap Arena T05 tank hull base in Blender, cut it into 0.5 m cubes and export it.

T05 is the long armoured two-track hull with an empty turret ring of
art/studies/chassis-candidates/tracks-01.png, the tank of the three-machine
study (docs/scrap-arena/machine-variants.md, "T05, the tank"). The hull carries
the core under its deck, between two tall tracks; its turret ring is empty, for
a yaw joint to take. Nothing of the variants is on it.

  blender -b --factory-startup -P art/t05/build_t05.py
      builds the base through art/shared/base_pipeline.py: the glbs in
      game/data/models/t05/, art/t05/t05_layout.json and art/t05/t05.blend;
  blender -b --factory-startup -P art/t05/build_t05.py -- --preview=<folder>
      renders the uncut model from four sides with Eevee into <folder>, as
      art/r07/build_r07.py does, and stops.

The measures, on the 0.5 m grid (x right, y up, -z forward):
  - 6 m long, 3 m wide, 2 m high at the deck, the tracks 1.5 m tall;
  - the hull's tub, 2 m wide, runs between the tracks from the ground to
    y 1.5, its nose a steep glacis; on it the sponson deck, 3 m wide, 0.5 m
    thick over the tracks, rising ahead as the shallow upper glacis;
  - the core sits in the tub, under the turret ring.

Its module types:
  - t05_hull, the only body type: the tub with its lower glacis plate, recessed
    lamps, towing lugs and a row of ram teeth; the sponson deck with its upper glacis, bolt rows
    and hazard stripes; the turret ring, a toothed slewing ring round an empty
    well; the hatches; the engine deck with its louvres; a stowage box and an
    exhaust stack on each side of the rear deck; the rear plate with the tow
    plate and lugs;
  - t05_track_left, t05_track_right: each track: the shoes with their cleats
    and horns, twin road wheels, the idler at the front and the sprocket at the
    back, the return rollers and the side frame. The right track is the left
    one mirrored across x.

The keep-clear volumes: each track's run (the belt's envelope, on the track), and the
turret ring's own zone over the well, where the yaw joint turns (on the hull).
A payload on a deck port reserves no space here: it shortens the ring's arc,
which the render shows.

Each type's occupancy (m2-occupancy-design.md, goal 1) is a few convex shapes
authored round its whole model: the track's envelope; the hull's tub and
glacis, deck, engine deck and rear gear.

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
from base_pipeline import CELL, FORWARD, SIDES, BaseBuild, bm_points, box_corners, run_main  # noqa: E402
from cel_preview import render_preview  # noqa: E402
from modelling import b, bm_box, bm_cylinder, bm_oriented_box, bm_prism, bm_tube, bolt_heads, box  # noqa: E402

MODELS = PROJECT / "game" / "data" / "models" / "t05"
MODELS_RES = "res://data/models/t05"
LAYOUT = HERE / "t05_layout.json"
BLEND = HERE / "t05.blend"

HULL, TRACK_LEFT, TRACK_RIGHT = "t05_hull", "t05_track_left", "t05_track_right"
BUILD_ORDER = [TRACK_LEFT, TRACK_RIGHT, HULL]
BODY_TYPES = [HULL]
TRACKS = {-1: TRACK_LEFT, 1: TRACK_RIGHT}
# The core rides in the tub, under the turret ring.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (-1, 0)]
ORIGINS = {HULL: (-3, 0, -6), TRACK_LEFT: (-3, 0, -6), TRACK_RIGHT: (2, 0, -6)}

# The hull.
HALF = 1.5            # |x| of the sponson's outer face, flush with the tracks'.
TUB = 1.0             # |x| of the tub's walls, where the tracks' side frames stand.
NOSE, REAR = -2.9, 2.9
TUB_TOP = 1.5         # the tub's top, the sponson's underside and the tracks' top.
FLOOR = 0.3
DECK = 2.0
GLACIS_FOOT = -2.6    # where the upper glacis leaves the tub's top...
GLACIS_HEAD = -1.3    # ...and where it reaches the flat deck.
NOSE_HEIGHT = 0.55    # the lower glacis plate's lower edge, at the nose.
RING = (0.0, 0.25)    # the turret ring's centre on the deck, (x, z).
RING_OUTER, RING_INNER = 0.75, 0.55
ENGINE = (1.4, 2.8)   # z of the engine deck, 0.2 m above the deck.
ENGINE_TOP = DECK + 0.2

# The tracks: a stadium loop, 1.5 m tall.
TRACK_CY = 0.75
TRACK_ENDS = 2.2      # |z| of the idler's and the sprocket's axles.
TRACK_R = 0.7         # the shoes' outer radius about them.
SHOE_THICK = 0.08
SHOE_COUNT = 52
TRACK_IN, TRACK_OUT = 1.0, 1.5
SHOE_X = (1.06, 1.5)
ROAD_ZS = (-1.24, -0.62, 0.0, 0.62, 1.24)
# The shoes' cleats reach this far fore and aft: the loop's arcs.
TRACK_Z = 2.95
ROAD_R = 0.302
RIM_X = ((1.10, 1.22), (1.28, 1.40))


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
    """Diagonal stripes leaning 45 degrees on a flat face, inside a panel of
    `length` along and `height` up from origin, raised along out."""
    origin, along, up = Vector(origin), Vector(along), Vector(up)
    width = pitch / 2
    start = 0.0
    while start + width + height <= length + 1e-9:
        corners = ((start, 0.0), (start + width, 0.0), (start + width + height, height), (start + height, height))
        slab(bm, [origin + along * a + up * c for a, c in corners], out, depth)
        start += pitch
    return bm


def glacis_normal():
    """The lower glacis plate's outward normal, (y, z), and its direction up the slope."""
    up = Vector((0.0, 1.5 - NOSE_HEIGHT, GLACIS_FOOT - NOSE)).normalized()  # (x, y, z)
    return Vector((0.0, up.z, -up.y)), up


def glacis_point(x, t):
    """A point on the lower glacis plate's surface, t of the way up its slope."""
    return Vector((x, NOSE_HEIGHT + (TUB_TOP - NOSE_HEIGHT) * t, NOSE + (GLACIS_FOOT - NOSE) * t))


# --- The tracks ------------------------------------------------------------------

def loop_at(s_along, r):
    """The point and the outward normal, as (z, y) and (nz, ny), `s_along` of the
    way round the loop of radius r about the two axles, from the bottom run's
    front end, going backwards."""
    run = 2 * TRACK_ENDS
    arc = math.pi * r
    total = 2 * run + 2 * arc
    s_along %= total
    if s_along < run:
        return (-TRACK_ENDS + s_along, TRACK_CY - r), (0.0, -1.0)
    s_along -= run
    if s_along < arc:
        t = -math.pi / 2 + s_along / r
        return (TRACK_ENDS + r * math.cos(t), TRACK_CY + r * math.sin(t)), (math.cos(t), math.sin(t))
    s_along -= arc
    if s_along < run:
        return (TRACK_ENDS - s_along, TRACK_CY + r), (0.0, 1.0)
    s_along -= run
    t = math.pi / 2 + s_along / r
    return (-TRACK_ENDS + r * math.cos(t), TRACK_CY + r * math.sin(t)), (math.cos(t), math.sin(t))


def build_track(s, side):
    """One track: the shoes, the wheels it runs on and the frame they hang from."""
    type_id = TRACKS[side]
    mid = side * (SHOE_X[0] + SHOE_X[1]) / 2
    half_width = (SHOE_X[1] - SHOE_X[0]) / 2
    rp = TRACK_R - SHOE_THICK / 2
    total = 4 * TRACK_ENDS + 2 * math.pi * rp
    pitch = total / SHOE_COUNT
    shoes, cleats, horns = bmesh.new(), bmesh.new(), bmesh.new()
    for k in range(SHOE_COUNT):
        (z, y), (nz, ny) = loop_at(pitch * (k + 0.5), rp)
        normal = Vector((0.0, ny, nz))
        tangent = Vector((0.0, nz, -ny))
        centre = Vector((mid, y, z))
        bm_oriented_box(shoes, centre, (Vector((half_width, 0.0, 0.0)), normal * SHOE_THICK / 2,
                                        tangent * (pitch / 2 - 0.007)))
        bm_oriented_box(cleats, centre + normal * (SHOE_THICK / 2 + 0.019),
                        (Vector((half_width - 0.05, 0.0, 0.0)), normal * 0.021, tangent * 0.02))
        bm_oriented_box(horns, Vector((side * 1.25, y, z)) - normal * (SHOE_THICK / 2 + 0.028),
                        (Vector((0.025, 0.0, 0.0)), normal * 0.03, tangent * 0.03))
    s.part(type_id, "shoes", shoes, "track", bevel=0.004)
    s.part(type_id, "cleats", cleats, "steel", bevel=0.003)
    s.part(type_id, "guide_horns", horns, "steel", bevel=0.002)
    # The side frame, against the tub's wall, and twin road wheels on it.
    frame = bmesh.new()
    box(frame, (side * TRACK_IN, 0.2, -2.25), (side * 1.10, 1.3, 2.25))
    s.part(type_id, "side_frame", frame, "panel", bevel=0.005)
    discs, caps, bolts = bmesh.new(), bmesh.new(), bmesh.new()
    for z in ROAD_ZS:
        for lo, hi in RIM_X:
            bm_cylinder((side * (lo + hi) / 2, 0.432, z), "x", ROAD_R, hi - lo, segments=20, bm=discs)
        bm_cylinder((side * 1.42, 0.432, z), "x", 0.12, 0.04, segments=12, bm=caps)
        bolt_heads(bolts, [(side * 1.407, 0.432 + 0.2 * math.sin(a), z + 0.2 * math.cos(a))
                           for a in (k * math.pi / 3 for k in range(6))], "x")
    s.part(type_id, "road_wheels", discs, "steel")
    s.part(type_id, "road_wheel_caps", caps, "accent", bevel=0.003)
    s.part(type_id, "road_wheel_bolts", bolts, "steel")
    # The idler ahead and the sprocket behind: twin rims, a dish and a hub.
    for name, z, hub_r in (("idler", -TRACK_ENDS, 0.22), ("sprocket", TRACK_ENDS, 0.3)):
        rims, dish, ring = bmesh.new(), bmesh.new(), bmesh.new()
        for lo, hi in RIM_X:
            bm_cylinder((side * (lo + hi) / 2, TRACK_CY, z), "x", TRACK_R - SHOE_THICK + 0.003, hi - lo, segments=28,
                        bm=rims)
        bm_cylinder((side * 1.25, TRACK_CY, z), "x", 0.5, 0.32, segments=24, bm=dish)
        s.part(type_id, f"{name}_rims", rims, "steel")
        s.part(type_id, f"{name}_dish", dish, "panel")
        bm_cylinder((side * 1.445, TRACK_CY, z), "x", hub_r, 0.09, segments=16, bm=ring)
        bolt_heads(ring, [(side * 1.49, TRACK_CY + 0.38 * math.sin(a), z + 0.38 * math.cos(a))
                          for a in (k * math.pi / 4 for k in range(8))], "x")
        s.part(type_id, f"{name}_hub", ring, "accent" if name == "sprocket" else "steel", bevel=0.003)
    # The return rollers under the top run.
    rollers = bmesh.new()
    for z in (-1.3, 0.0, 1.3):
        for lo, hi in RIM_X:
            bm_cylinder((side * (lo + hi) / 2, 1.25, z), "x", 0.12, hi - lo, segments=14, bm=rollers)
    s.part(type_id, "return_rollers", rollers, "steel")
    # The track's envelope claims its cubes.
    lo, hi = sorted((side * TRACK_IN, side * TRACK_OUT))
    s.proxy(type_id, bm_box((lo, 0.0, -TRACK_Z), (hi, TUB_TOP, TRACK_Z)))
    s.occupancy(type_id, bm_box((lo - 0.005, -0.005, -TRACK_Z - 0.01), (hi + 0.005, TUB_TOP + 0.005, TRACK_Z + 0.01)),
                "track")


# --- The hull --------------------------------------------------------------------

def build_hull(s):
    build_tub(s)
    build_glacis(s)
    build_sponson(s)
    build_deck(s)
    build_engine_deck(s)
    build_stowage(s)
    build_rear(s)
    proxy_hull(s)
    occupy_hull(s)


def build_tub(s):
    """The tub between the tracks: a solid prism whose front is the steep lower glacis."""
    profile = [(-2.5, FLOOR), (REAR, FLOOR), (REAR, TUB_TOP), (GLACIS_FOOT, TUB_TOP), (NOSE, NOSE_HEIGHT)]
    s.part(HULL, "tub", bm_prism(profile, "x", -TUB, TUB), "panel", bevel=0.01)
    skid = bmesh.new()
    box(skid, (-0.8, FLOOR - 0.02, -2.2), (0.8, FLOOR, 2.7))
    s.part(HULL, "belly_plate", skid, "steel", bevel=0.004)


def build_glacis(s):
    """The lower glacis' applique plate with its bolts, two recessed lamps in
    bezels, and the two towing lugs."""
    normal, up = glacis_normal()
    plate_pts = [glacis_point(x, t) for x, t in ((-0.9, 0.04), (0.9, 0.04), (0.9, 0.96), (-0.9, 0.96))]
    s.part(HULL, "glacis_plate", slab(bmesh.new(), plate_pts, normal, 0.03), "paint", bevel=0.006)
    bolts = bmesh.new()
    for x in (-0.82, -0.41, 0.0, 0.41, 0.82):
        for t in (0.1, 0.9):
            p = glacis_point(x, t) + normal * 0.03
            bm_tube(bolts, tuple(p), tuple(p + normal * 0.014), 0.016, segments=6)
    s.part(HULL, "glacis_bolts", bolts, "steel")
    bezels, lamps = bmesh.new(), bmesh.new()
    for side in SIDES:
        c = glacis_point(side * 0.62, 0.5) + normal * 0.03
        for sx in (-1, 1):
            bm_oriented_box(bezels, c + Vector((sx * 0.155, 0.0, 0.0)) + normal * 0.02,
                            (Vector((0.018, 0.0, 0.0)), up * 0.11, normal * 0.02))
        for sy in (-1, 1):
            bm_oriented_box(bezels, c + up * (sy * 0.11) + normal * 0.02,
                            (Vector((0.155, 0.0, 0.0)), up * 0.018, normal * 0.02))
        bm_oriented_box(lamps, c + normal * 0.006, (Vector((0.135, 0.0, 0.0)), up * 0.092, normal * 0.006))
    s.part(HULL, "lamp_bezels", bezels, "steel", bevel=0.003)
    s.part(HULL, "headlamps", lamps, "lamp", solid=False)
    lugs = bmesh.new()
    for side in SIDES:
        base = glacis_point(side * 0.58, 0.05)
        for dx in (-0.045, 0.045):
            bm_oriented_box(lugs, base + Vector((dx + side * 0.0, 0.0, 0.0)) + normal * 0.045,
                            (Vector((0.014, 0.0, 0.0)), up * 0.07, normal * 0.065))
    s.part(HULL, "tow_lugs", lugs, "accent", bevel=0.004)
    pins = bmesh.new()
    for side in SIDES:
        base = glacis_point(side * 0.58, 0.05) + normal * 0.07
        bm_tube(pins, tuple(base + Vector((-0.06, 0.0, 0.0))), tuple(base + Vector((0.06, 0.0, 0.0))), 0.02,
                segments=10)
    s.part(HULL, "tow_pins", pins, "steel", solid=False)
    teeth = bmesh.new()
    for k in range(8):
        x = -0.875 + 0.25 * k
        bm_prism([(NOSE + 0.02, 0.62), (NOSE - 0.15, 0.5), (NOSE + 0.02, 0.44)], "x", x - 0.08, x + 0.08, bm=teeth)
    s.part(HULL, "ram_teeth", teeth, "steel", bevel=0.004)


def build_sponson(s):
    """The sponson deck over the tracks, with the shallow upper glacis in front,
    a bolt row on each side, and the hazard stripes at the side's lower edge."""
    profile = [(GLACIS_FOOT, TUB_TOP), (GLACIS_HEAD, DECK), (REAR, DECK), (REAR, TUB_TOP)]
    s.part(HULL, "sponson", bm_prism(profile, "x", -HALF, HALF), "paint", bevel=0.01)
    bolts = bmesh.new()
    zs = [-1.2 + 0.2 * k for k in range(21)]
    for side in SIDES:
        bolt_heads(bolts, [(side * (HALF + 0.007), 1.93, z) for z in zs]
                   + [(side * (HALF + 0.007), 1.56, z) for z in zs], "x", radius=0.016, length=0.014)
    s.part(HULL, "sponson_bolts", bolts, "steel")
    stripes = bmesh.new()
    for side in SIDES:
        hazard_stripes(stripes, (side * HALF, 1.55, -1.45), (0, 0, 1), (0, 1, 0), (side, 0, 0), 1.3, 0.18, pitch=0.3)
        hazard_stripes(stripes, (side * HALF, 1.55, 0.55), (0, 0, 1), (0, 1, 0), (side, 0, 0), 1.0, 0.18, pitch=0.3)
    s.part(HULL, "hazard_stripes", stripes, "accent")


def build_deck(s):
    """The turret ring: a toothed slewing ring round an empty well, the hatches
    beside it and the ring's bolts."""
    cx, cz = RING
    ring = bmesh.new()
    count = 24
    mid = (RING_OUTER + RING_INNER) / 2
    for k in range(count):
        t = 2 * math.pi * k / count
        radial = Vector((math.cos(t), 0.0, math.sin(t)))
        tangent = Vector((-math.sin(t), 0.0, math.cos(t)))
        bm_oriented_box(ring, Vector((cx, DECK + 0.03, cz)) + radial * mid,
                        (tangent * (math.pi * mid / count + 0.004), Vector((0.0, 0.03, 0.0)),
                         radial * ((RING_OUTER - RING_INNER) / 2)))
    s.part(HULL, "turret_ring", ring, "steel", bevel=0.004)
    teeth = bmesh.new()
    for k in range(48):
        t = 2 * math.pi * (k + 0.5) / 48
        radial = Vector((math.cos(t), 0.0, math.sin(t)))
        tangent = Vector((-math.sin(t), 0.0, math.cos(t)))
        bm_oriented_box(teeth, Vector((cx, DECK + 0.03, cz)) + radial * (RING_INNER - 0.018),
                        (tangent * 0.025, Vector((0.0, 0.03, 0.0)), radial * 0.02))
    s.part(HULL, "ring_teeth", teeth, "steel", bevel=0.002)
    s.part(HULL, "ring_well", bm_cylinder((cx, DECK + 0.006, cz), "y", RING_INNER - 0.03, 0.012, segments=32),
           "track")
    clamps = bmesh.new()
    for k in range(8):
        t = 2 * math.pi * (k + 0.5) / 8
        radial = Vector((math.cos(t), 0.0, math.sin(t)))
        tangent = Vector((-math.sin(t), 0.0, math.cos(t)))
        bm_oriented_box(clamps, Vector((cx, DECK + 0.065, cz)) + radial * mid,
                        (tangent * 0.045, Vector((0.0, 0.01, 0.0)), radial * 0.075))
    s.part(HULL, "ring_clamps", clamps, "accent", bevel=0.002)
    hatches = bmesh.new()
    for side in SIDES:
        box(hatches, (side * 0.95, DECK, 0.0), (side * 1.38, DECK + 0.03, 0.5))
        box(hatches, (side * 1.12, DECK + 0.03, 0.2), (side * 1.2, DECK + 0.05, 0.3))
    s.part(HULL, "hatches", hatches, "panel", bevel=0.004)


def build_engine_deck(s):
    """The engine deck behind the ring: a raised block with louvre slats."""
    z0, z1 = ENGINE
    block = bmesh.new()
    box(block, (-0.95, DECK, z0), (0.95, ENGINE_TOP, z1))
    s.part(HULL, "engine_deck", block, "panel", bevel=0.01)
    slats = bmesh.new()
    for k in range(6):
        z = z0 + 0.15 + 0.2 * k
        for side in SIDES:
            bm_oriented_box(slats, Vector((side * 0.5, ENGINE_TOP + 0.015, z)),
                            (Vector((0.38, 0.0, 0.0)), Vector((0.0, 0.015, 0.0)), Vector((0.0, 0.0, 0.05))))
    s.part(HULL, "louvres", slats, "steel", bevel=0.002)


def build_stowage(s):
    """On each side of the rear deck, a stowage box with its latches, and the
    exhaust stack behind it, under a hood."""
    boxes, latches, stacks = bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        lo, hi = sorted((side * 1.05, side * 1.45))
        box(boxes, (lo, DECK, 1.45), (hi, DECK + 0.28, 2.05))
        for z in (1.6, 1.9):
            box(latches, (lo - 0.0, DECK + 0.1, z - 0.03), (hi, DECK + 0.2, z + 0.03))
        bm_tube(stacks, (side * 1.25, DECK, 2.45), (side * 1.25, DECK + 0.5, 2.45), 0.07, segments=12)
        bm_cylinder((side * 1.25, DECK + 0.56, 2.45), "y", 0.1, 0.07, segments=12, bm=stacks, radius_end=0.075)
    s.part(HULL, "stowage_boxes", boxes, "panel", bevel=0.008)
    s.part(HULL, "stowage_latches", latches, "accent", bevel=0.003)
    s.part(HULL, "exhaust_stacks", stacks, "steel", solid=False)


def build_rear(s):
    """The rear plate: a tow plate with two lugs and a hitch, a pair of exhaust pipes."""
    plate = bmesh.new()
    box(plate, (-0.9, 0.55, REAR), (0.9, 1.4, REAR + 0.03))
    s.part(HULL, "rear_plate", plate, "paint", bevel=0.005)
    lugs = bmesh.new()
    for side in SIDES:
        for dx in (-0.045, 0.045):
            box(lugs, (side * 0.62 + dx - 0.014, 0.75, REAR + 0.03), (side * 0.62 + dx + 0.014, 0.97, REAR + 0.17))
    s.part(HULL, "rear_lugs", lugs, "accent", bevel=0.004)
    pins = bmesh.new()
    for side in SIDES:
        bm_tube(pins, (side * 0.62 - 0.06, 0.86, REAR + 0.1), (side * 0.62 + 0.06, 0.86, REAR + 0.1), 0.02, segments=10)
        bm_tube(pins, (side * 0.3, 1.05, REAR + 0.03), (side * 0.3, 1.05, REAR + 0.14), 0.055, segments=12)
    s.part(HULL, "rear_pins", pins, "steel", solid=False)
    bolts = bmesh.new()
    for x in (-0.8, -0.4, 0.0, 0.4, 0.8):
        for y in (0.62, 1.33):
            bm_cylinder((x, y, REAR + 0.037), "z", 0.016, 0.014, segments=6, bm=bolts)
    s.part(HULL, "rear_bolts", bolts, "steel")


def proxy_hull(s):
    """Boxes on the cell grid: the tub from the belly to its top, the sponson over it."""
    s.proxy(HULL, bm_box((-TUB, 0.25, NOSE), (TUB, TUB_TOP, REAR)))
    s.proxy(HULL, bm_box((-HALF, TUB_TOP, GLACIS_FOOT), (HALF, DECK, REAR)))


def prism_points(profile, x0, x1):
    return bm_points([Vector((x, y, z)) for z, y in profile for x in (x0, x1)])


def occupy_hull(s):
    """The hull's occupancy: the tub with its glacis plate, lamps and lugs; the
    sponson with the ring, the hatches and the bolt rows; the engine deck with
    its louvres; the rear gear; each side's stowage box and exhaust stack."""
    tub = [(-2.5, FLOOR - 0.025), (REAR + 0.01, FLOOR - 0.025), (REAR + 0.01, TUB_TOP + 0.02),
           (GLACIS_FOOT - 0.11, TUB_TOP + 0.02), (NOSE - 0.17, NOSE_HEIGHT + 0.01), (NOSE - 0.17, 0.44)]
    s.occupancy(HULL, prism_points(tub, -TUB - 0.01, TUB + 0.01), "tub")
    sponson = [(GLACIS_FOOT - 0.05, TUB_TOP - 0.02), (GLACIS_HEAD - 0.02, DECK + 0.085), (REAR + 0.01, DECK + 0.085),
               (REAR + 0.01, TUB_TOP - 0.02)]
    s.occupancy(HULL, prism_points(sponson, -HALF - 0.02, HALF + 0.02), "sponson")
    s.occupancy(HULL, bm_box((-0.97, DECK - 0.01, ENGINE[0] - 0.02), (0.97, ENGINE_TOP + 0.04, ENGINE[1] + 0.02)),
                "engine_deck")
    s.occupancy(HULL, bm_box((-0.95, 0.5, REAR), (0.95, 1.45, REAR + 0.2)), "rear_gear")
    for side in SIDES:
        lo, hi = sorted((side * 1.03, side * 1.47))
        name = "left" if side < 0 else "right"
        s.occupancy(HULL, bm_box((lo, DECK - 0.01, 1.43), (hi, DECK + 0.64, 2.57)), f"stowage_{name}")


# --- Ports, hangers and keep-clear volumes -----------------------------------------

def declare_attachments(s):
    """The ports, the hangers over the tracks and the keep-clear volumes. Each
    port's and hanger's p lies on its type's solid surface, n pointing out of
    it, in or next to the cube `cell`."""
    cx, cz = RING
    s.port(HULL, "ring", (0, 3, 0), (cx, DECK + 0.012, cz), (0, 1, 0), (0, 0, -1))
    normal, _ = glacis_normal()
    p = glacis_point(0.0, 0.5) + normal * 0.03
    s.port(HULL, "glacis", (0, 2, -6), (0.0, p.y, p.z), (0, 0, -1), (0, 1, 0))
    s.port(HULL, "deck_front", (0, 3, -2), (0.0, DECK, -0.9), (0, 1, 0), (0, 0, -1))
    s.port(HULL, "deck_rear", (0, 3, 4), (0.0, ENGINE_TOP, 2.1), (0, 1, 0), (0, 0, -1))
    s.port(HULL, "left", (-3, 3, 0), (-HALF, 1.75, 0.25), (-1, 0, 0), (0, 1, 0))
    s.port(HULL, "right", (2, 3, 0), (HALF, 1.75, 0.25), (1, 0, 0), (0, 1, 0))
    s.port(HULL, "rear", (0, 2, 5), (0.0, 1.0, REAR + 0.03), (0, 0, 1), (0, 1, 0))
    # A hanger on each side of the sponson, three along the track's top run, facing out.
    for side, name in ((-1, "left"), (1, "right")):
        for where, z in (("front", -1.75), ("middle", -0.75), ("rear", 1.75)):
            s.hanger(HULL, f"{where}_{name}", (-3 if side < 0 else 2, 3, math.floor(z / CELL)),
                     (side * HALF, 1.62, z), (side, 0, 0), (0, 1, 0))
    # Each track's run, the belt's envelope.
    for side in SIDES:
        lo, hi = sorted((side * TRACK_IN, side * TRACK_OUT))
        s.keep_clear_box(TRACKS[side], "run", ((lo + hi) / 2, TUB_TOP / 2, (NOSE + REAR) / 2),
                         (hi - lo, TUB_TOP, REAR - NOSE))
    # The turret ring's own zone over its well, where the yaw joint turns.
    s.keep_clear_cylinder(HULL, "ring_zone", (cx, 2.45, cz), (0, 1, 0), RING_OUTER + 0.03, 0.35)


def place_modules(s):
    for type_id in (TRACK_LEFT, TRACK_RIGHT, HULL):
        s.place(type_id, ORIGINS[type_id], FORWARD)


# --- Preview ---------------------------------------------------------------------

# Where --preview looks from, at PREVIEW_TARGET: (name, eye) in Godot's axes.
PREVIEW_TARGET = (0.0, 1.0, 0.0)
PREVIEW_EYES = (("front_left", (-8.0, 4.6, -9.0)), ("rear_right", (8.0, 4.8, 9.0)),
                ("side", (-13.0, 1.8, 0.0)), ("front", (0.8, 2.6, -12.0)))


# --- Main ------------------------------------------------------------------------

def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    preview = next((a.split("=", 1)[1] for a in args if a.startswith("--preview=")), None)
    s = BaseBuild("t05", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_track(s, -1)
    build_track(s, 1)
    build_hull(s)
    declare_attachments(s)
    place_modules(s)
    if preview:
        render_preview(s.design, preview, "t05", [], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
