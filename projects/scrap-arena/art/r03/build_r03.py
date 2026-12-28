"""Build the Scrap Arena R03 raider base in Blender, cut it into 0.5 m cubes and export it.

R03 is the four-wheel light raider in the owner's chosen direction C, a
gothic-armoured machine that stays light and fast: small front wheels under
tall ridged pointed pods, a long ribbed coffin hood with a pointed ram and an
organ-pipe exhaust bank on each flank of its back, a low closed helm set back
between the rear wheels with a keel ridge and a raked visor with lancet slits,
big rear wheels under riveted guards, and a striped tail plate with a tow
chain. Its vocabulary is generic:
pointed arches, buttress ribs, riveted plates, bulkhead hatches, pipe stacks,
hazard stripes and its number, 03; it copies no vehicle and carries no emblem.

  blender -b --factory-startup -P art/r03/build_r03.py
      builds the base through art/shared/base_pipeline.py: the glbs in
      game/data/models/r03/, art/r03/r03_layout.json and art/r03/r03.blend;
  blender -b --factory-startup -P art/r03/build_r03.py -- --preview=<folder>
      renders the uncut model from four sides with Eevee into <folder>, as
      art/vehicle/build_vehicle.py does, and stops.

Its module types:
  - r03_chassis, a body type: the coffin hood with its ribs and the number 03
    on its flanks, the front plate with the front port, the ram, the front
    suspension, the pointed pods over the front wheels with their lamps and
    hazard panels, the organ-pipe banks and the floor under the core;
  - r03_helm, a body type: the closed armoured cockpit round the core, solid,
    with the raked visor, the keel ridge, the top port's plinth (it can carry
    a weapon), the flank walls with their bulkhead hatches and the side ports;
    its roof gives the base its helm roof anchors. The core's back half stands
    between the rear wheels' cubes, so the helm covers it only from above;
  - r03_engine, a body type: the rear tub behind the core with its deck hatch,
    the rear links and drive shafts, the riveted guards over the rear wheels
    on their webs and buttresses, the tail plate with the tow chain and the
    rear port;
  - r03_wheel_front and r03_wheel_rear: the front left and the rear left
    wheel. Each right wheel is a placement of its type turned around.

The keep-clear volumes stand for the base's own locomotion only
(m2-occupancy-design.md, goals 5 and 6), each on its wheel's type, so each
placement has it: the front wheel's tyre at its steering angles and
suspension travel, as a set of cylinders, and the sweep of its carrier about
the steering axis; the rear wheel's tyre and carrier spinning and travelling.
A weapon on the top port reserves no space here: its arc is reduced when it is
mounted.

Each type's occupancy (m2-occupancy-design.md, goal 1) is a few convex shapes
round its parts, measured from their vertices once every part and port marker
exists: prisms of each group's outline in side view (in pieces round the pods'
and the guards' arches and along the hood and the helm, each piece also holding
where the group's edges cross its seams), and a round prism about each wheel's
axle. The proxies only claim the cubes.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Each type's parts stay in its own cubes
or in cells no type claims: the cut drops geometry in another type's cubes or
in the core's.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
from base_pipeline import BaseBuild, bm_points, bm_round, copy_matrix  # noqa: E402
from cel_preview import render_preview  # noqa: E402
from modelling import (bm_box, bm_cylinder, bm_lathe, bm_oriented_box, bm_prism, bm_sweep, bm_tube,  # noqa: E402
                       bolt_heads, box, coil_over, godot, number)
from wheel_linkage import (CARRIER_FACE, CARRIER_RADIUS, LINK_END, LINK_SPREAD, REAR_LINK_SPREAD,  # noqa: E402
                           TIE_ROD_DZ, carrier_face, carrier_profile, link)

MODELS = PROJECT / "game" / "data" / "models" / "r03"
MODELS_RES = "res://data/models/r03"
LAYOUT = HERE / "r03_layout.json"
BLEND = HERE / "r03.blend"

CHASSIS, HELM, ENGINE = "r03_chassis", "r03_helm", "r03_engine"
WHEEL_FRONT, WHEEL_REAR = "r03_wheel_front", "r03_wheel_rear"
BUILD_ORDER = [WHEEL_FRONT, WHEEL_REAR, HELM, ENGINE, CHASSIS]
BODY_TYPES = [CHASSIS, HELM, ENGINE]
# A wheel's proxy is a cylinder: the front one fills each of its four cubes by
# 69%, the rear one its six by 75% or more.
THRESHOLDS = {WHEEL_FRONT: 0.6, WHEEL_REAR: 0.6}
FORWARD = (0, 0, -1)
BACKWARD = (0, 0, 1)
SIDES = (-1, 1)
CELL = 0.5

# The wheels, the left ones as modelled. Each hub sits at its wheel's footprint
# centre in y and z, the centre of its cubes, which the game spins it about and
# lifts by its travel (WheelMotion); in x it stands outboard of the cubes'
# centre, |x| 0.75, which the game steers the front wheels about by up to 34
# degrees (CarHandling.MAX_STEER). Each tyre's tread is its radius from the
# hub, so it stands 0.05 m off the floor, as R07's do, until the game's ground
# probe lets the wheel down onto it. The rear wheel's tyre reaches out of its
# cubes ahead and behind, into cells no type claims.
FRONT = {"type": WHEEL_FRONT, "hub": (-0.85, 0.5, -1.5), "radius": 0.45, "half": 0.2, "cell": (-2, 0, -4)}
REAR = {"type": WHEEL_REAR, "hub": (-0.96, 0.75, 1.5), "radius": 0.7, "half": 0.28, "cell": (-2, 0, 2)}
STEER_PIVOT_X = 0.75
MAX_STEER = 34.0
TRAVEL = 0.15
# The front keep-clear's samples: steering angles each way and heights.
STEER_SAMPLES = 9
TRAVEL_SAMPLES = (-TRAVEL, 0.0, TRAVEL)
# As on R07: the game moves each wheel's whole model, so the linkage (front
# wishbones and tie rods, rear links and drive shafts) and the wheels meet on
# the grid seam at |x| 0.5 as art/shared/wheel_linkage.py sets out (LINK_END
# and the carrier). The core's back face lies on the rear hubs' line (z 1.5),
# so the rear links' joints and the drive shafts meet the carrier this far
# behind the hub, out of the core's cells; the carrier's face still holds them
# at full travel.
REAR_JOINT_DZ = 0.04
DRIVE_DZ = 0.05
# The core rides in the helm, behind the hood, its back half between the rear
# wheels' front halves (z 1.0 to 1.5), its back face on the rear hubs' line.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (1, 2) for z in (1, 2)]
# Each type's origin cell, its lowest cell on each axis, where it is placed
# facing -z (base_pipeline.split_placements checks it).
ORIGINS = {CHASSIS: (-2, 0, -5), HELM: (-2, 1, 0), ENGINE: (-2, 0, 2)}

# The hood: its prow and back, its half-width between the front wheels (NOSE)
# and behind them (WAIST).
PROW_Z = -2.28
HOOD_BACK = -0.002
# Where the helm's walls and chin start, behind the hood.
HELM_FRONT = 0.002
NOSE = 0.32
WAIST = 0.6
# The helm's visor rises from its foot on the hood's back at study C's rake (z
# per metre of height) to C's ridge height. It clears the core's top front edge
# (z 0.5, y 1.5), the rake passing z 0.5 at y 1.64, and its ridge starts early
# enough (z 0.58) for the roof over the core to seat roof anchors. The hood
# rises to the foot.
HELM_FOOT = (0.005, 1.18)
RAKE = 0.62 / 0.58
RIDGE_Y = 1.72
RIDGE_FRONT = HELM_FOOT[0] + (RIDGE_Y - HELM_FOOT[1]) * RAKE
# Where the helm's ridge ends and its back slopes down, behind the top port's
# plinth, and where the back ends over the engine's deck.
RIDGE_BACK = 1.32
TAIL_END = 1.76
# Behind z 1.0 the helm only covers the core from above, between the rear
# wheels' cubes and the guards' crowns: its section there is narrowed to this
# width at the walls' height, so that its bottom edge stays inside |x| 0.5.
TAIL_WIDTH = 0.546
# The pods: a pointed arch over each front wheel, (s) its half span, (k) its
# radius over the half span, springing at the top of the wheel's travel, fitted
# round the front keep-clear in side view; a band BAND thick, from x POD_X[0]
# to POD_X[1].
POD_ARCH = {"s": 0.646, "k": 1.25, "spring": 0.65, "centre": -1.5}
BAND = 0.06
POD_X = (0.3, 1.08)
# The middle of each pod's crest, across x.
POD_CREST = 0.66
# Each pod's band is ridged along its crest: POD_RIDGE thicker over the flat
# under the crest (POD_FLAT across x), sloping to its plain thickness at both
# sides, so its front and its top are two sloped faces, not one flat slab. The
# ridge runs down the front leg and fades out over the back of the arch.
POD_RIDGE = 0.14
POD_FLAT = (POD_CREST - 0.06, POD_CREST + 0.06)
# The organ pipes, on a manifold on each flank of the hood's back, stepping up
# towards the helm and clear of its walls: their x, radius, z and the tops of
# their stacks.
PIPE_X = 0.69
PIPE_RADIUS = 0.062
PIPES = ((-0.70, 1.56), (-0.52, 1.76), (-0.34, 1.96))
# The helm: its walls' outer face, the core's notch, the top port.
WALL_X = 0.62
# The flank walls' inner face and the chin's half width: the walls stand off
# the shell's sides over the core (x 0.502) and the chin runs into them, so
# no two parts have faces lying on one another, which the cut's boolean turns
# into duplicate faces.
WALL_IN = 0.512
CHIN_X = 0.522
CORE_TOP = 1.502
CORE_SIDE = 0.502
TOP_PORT = (0.0, 1.88, 1.11)
# The engine's tub: its deck's top and its back.
DECK_Y = 1.495
TUB_BACK = 2.2


# --- Helpers ---------------------------------------------------------------------

def pl(z, keys, smooth=True):
    """A value along z through (z, value) keys, eased between them unless smooth
    is False."""
    if z <= keys[0][0]:
        return keys[0][1]
    for (z0, v0), (z1, v1) in zip(keys, keys[1:]):
        if z <= z1:
            t = (z - z0) / (z1 - z0)
            if smooth:
                t = t * t * (3 - 2 * t)
            return v0 + (v1 - v0) * t
    return keys[-1][1]


def spaced(z0, z1, count, extra=()):
    """count evenly spaced values from z0 to z1, with the extra ones between."""
    values = {round(z0 + (z1 - z0) * i / (count - 1), 5) for i in range(count)}
    values |= {round(z, 5) for z in extra if z0 < z < z1}
    return sorted(values)


def mirrored(half):
    """A closed outline from its right half, listed from the bottom middle to the
    top middle."""
    return list(half) + [(-x, y) for x, y in reversed(half)]


def plate(bm, outline, origin, u, v, n, depth):
    """A flat plate from a 2D outline [(s, t)] on the plane origin + s u + t v,
    raised by depth along n."""
    o, u, v, n = Vector(origin), Vector(u), Vector(v), Vector(n)
    near = [tuple(o + u * s + v * t) for s, t in outline]
    far = [tuple(o + u * s + v * t + n * depth) for s, t in outline]
    return bm_sweep(bm, [near, far])


def lancet(w, h, k=1.3, n=8):
    """A pointed-arch outline w wide and h tall, symmetric about its middle:
    from its bottom left corner to its bottom right one, up its right side
    and over the apex down its left side."""
    s = w / 2
    r = k * s
    c = r - s
    rise = math.sqrt(r * r - c * c)
    straight = max(0.0, h - rise)
    top = math.acos(c / r)
    right = [(-c + r * math.cos(top * i / (n - 1)), straight + r * math.sin(top * i / (n - 1))) for i in range(n)]
    left = [(-x, y) for x, y in reversed(right)][1:]
    points = [(-s, 0.0), (s, 0.0)] + (right if straight > 1e-6 else right[1:]) + left
    # Without straight sides the left springing is the bottom left corner.
    return points[:-1] if straight <= 1e-6 else points


def rivets(bm, points, normal, r=0.02, h=0.016):
    """Round rivet heads at points on a surface facing normal."""
    n = Vector(normal).normalized()
    for p in points:
        p = Vector(p)
        bm_tube(bm, tuple(p - n * 0.006), tuple(p + n * h), r, segments=6)
    return bm


def clip_polygon(poly, inside, cut):
    out = []
    for i in range(len(poly)):
        cur, prev = poly[i], poly[i - 1]
        if inside(cur):
            if not inside(prev):
                out.append(cut(prev, cur))
            out.append(cur)
        elif inside(prev):
            out.append(cut(prev, cur))
    return out


def clip_y(poly, lo=None, hi=None):
    """A 2D polygon clipped to lo <= y <= hi."""
    def at(yc):
        return lambda p, q: (p[0] + (q[0] - p[0]) * (yc - p[1]) / (q[1] - p[1]), yc)
    if lo is not None:
        poly = clip_polygon(poly, lambda p: p[1] >= lo, at(lo))
    if hi is not None:
        poly = clip_polygon(poly, lambda p: p[1] <= hi, at(hi))
    return poly


def clip_box(poly, x0, x1, y0, y1):
    def at_x(xc):
        return lambda p, q: (xc, p[1] + (q[1] - p[1]) * (xc - p[0]) / (q[0] - p[0]))
    poly = clip_polygon(poly, lambda p: p[0] >= x0, at_x(x0))
    poly = clip_polygon(poly, lambda p: p[0] <= x1, at_x(x1)) if poly else poly
    return clip_y(poly, y0, y1) if poly else poly


def area(poly):
    return abs(sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(poly, poly[1:] + poly[:1]))) / 2


def dop(points, k=16, pad=0.003):
    """The corners of the 2D polygon bounded by points' farthest extent along k
    directions round the plane, grown by pad: it holds every point."""
    dirs = [(math.cos(2 * math.pi * i / k), math.sin(2 * math.pi * i / k)) for i in range(k)]
    reach = [max(p[0] * dx + p[1] * dy for p in points) + pad for dx, dy in dirs]
    corners = []
    for i in range(k):
        j = (i + 1) % k
        (ax, ay), (cx, cy) = dirs[i], dirs[j]
        det = ax * cy - ay * cx
        corners.append(((reach[i] * cy - reach[j] * ay) / det, (ax * reach[j] - cx * reach[i]) / det))
    return corners


# --- Arches ------------------------------------------------------------------------

def arch_points(a, off=0.0, n=14, lift=0.0):
    """Points (h, v) along a pointed arch from its +h springing over the apex to
    its -h springing, grown by off, each with its outward normal (nh, nv). With
    lift, the -h half (the front) is grown by lift more, and the +h half by a
    share of it rising smoothly from none at its springing to all at the apex."""
    r0 = a["k"] * a["s"]
    c = r0 - a["s"]

    def half(share):
        points = []
        for i in range(n):
            t = i / (n - 1)
            r = r0 + off + lift * share(t)
            angle = math.acos(min(1.0, c / r)) * t
            points.append((a["centre"] - c + r * math.cos(angle), a["spring"] + r * math.sin(angle),
                           math.cos(angle), math.sin(angle)))
        return points

    right = half(lambda t: t * t * (3 - 2 * t))
    left = [(2 * a["centre"] - h, v, -nh, nv) for h, v, nh, nv in reversed(half(lambda t: 1.0))][1:]
    return right + left


def arch_height(a, h, off=0.0):
    """The arch's height at h, grown by off."""
    r = a["k"] * a["s"] + off
    c = a["k"] * a["s"] - a["s"]
    d = abs(h - a["centre"]) + c
    return a["spring"] + math.sqrt(max(0.0, r * r - d * d))


def band_outline(a, off0, off1, leg, lift0=0.0, lift1=0.0):
    """The outline (h, v) of a band along a pointed arch between two offsets,
    each grown towards the front by its lift (see arch_points), with legs
    straight down to leg."""
    outer, inner = arch_points(a, off1, lift=lift1), arch_points(a, off0, lift=lift0)
    poly = [(outer[0][0], leg)] + [(h, v) for h, v, _, _ in outer] + [(outer[-1][0], leg), (inner[-1][0], leg)]
    return poly + [(h, v) for h, v, _, _ in reversed(inner)] + [(inner[0][0], leg)]


def pod_ridge(x):
    """How much of POD_RIDGE a pod's band carries at |x|: all of it over the
    flat under its crest, none at its sides."""
    x = abs(x)
    if x <= POD_FLAT[0]:
        return max(0.0, (x - POD_X[0]) / (POD_FLAT[0] - POD_X[0]))
    if x <= POD_FLAT[1]:
        return 1.0
    return max(0.0, (POD_X[1] - x) / (POD_X[1] - POD_FLAT[1]))


def pod_front(x):
    """The z of a pod's front leg's face at |x|."""
    a = POD_ARCH
    return a["centre"] - a["s"] - BAND - POD_RIDGE * pod_ridge(x)


# --- The wheels --------------------------------------------------------------------

def build_wheel(s, spec):
    """A left wheel: a blocky tyre, a dished steel rim closed on its inner side,
    a riveted armour disc over the hub with a dark cap, and on its inner side a
    brake drum, the spindle and the round carrier the linkage ends on (see
    LINK_END). Nothing on it steers or stands off the hub axis, as the game
    spins the whole wheel, and nothing stands out past the tyre's outer wall."""
    wheel, hub = spec["type"], spec["hub"]
    R, W = spec["radius"], spec["half"]
    cx, cy, cz = hub
    out = -1.0  # The left wheel's outer face looks towards -x.

    def at(d, r, t):
        return (cx + out * d, cy + r * math.cos(t), cz + r * math.sin(t))

    base = R - 0.045
    tyre = [(0.6 * R, -0.8 * W), (0.68 * R, -W), (base - 0.05, -W), (base, -0.78 * W), (base, 0.78 * W),
            (base - 0.05, W), (0.68 * R, W), (0.6 * R, 0.8 * W)]
    s.part(wheel, "tyre", bm_lathe(bmesh.new(), hub, tyre, 36, out), "rubber")
    tread = bmesh.new()
    count = int(round(2 * math.pi * R / 0.15 / 2)) * 2
    tangential = 0.045 * R / 0.5
    outer = math.sqrt(R * R - tangential * tangential)
    half = (outer - base + 0.012) / 2
    for k in range(count):
        for row, d in enumerate((-0.42 * W, 0.42 * W)):
            t = 2 * math.pi * (k + 0.5 * row) / count
            radial = Vector((0.0, math.cos(t), math.sin(t)))
            tangent = Vector((0.0, -math.sin(t), math.cos(t)))
            bm_oriented_box(tread, Vector(at(d, outer - half, t)),
                            (Vector((out, 0.0, 0.0)) * 0.36 * W, radial * half, tangent * tangential))
    s.part(wheel, "tread", tread, "rubber")
    # The rim: a dish from the hub out to the bead on the outer side, and a
    # barrel inside the tyre's bore.
    rim = [(0.15 * R / 0.7, 0.42 * W), (0.64 * R, 0.5 * W), (0.64 * R, 0.64 * W), (0.15 * R / 0.7, 0.56 * W)]
    s.part(wheel, "rim", bm_lathe(bmesh.new(), hub, rim, 24, out, smooth=False), "steel")
    barrel = [(0.6 * R - 0.002, -0.8 * W), (0.6 * R - 0.002, 0.56 * W), (0.6 * R - 0.02, 0.56 * W),
              (0.6 * R - 0.02, -0.8 * W)]
    s.part(wheel, "rim_barrel", bm_lathe(bmesh.new(), hub, barrel, 24, out, smooth=False), "steel")
    ribs = bmesh.new()
    for k in range(6):
        t = 2 * math.pi * (k + 0.5) / 6
        tangent = Vector((0.0, -math.sin(t), math.cos(t)))
        inner_p = Vector(at(0.587 * W + 0.008, 0.36 * R, t))
        outer_p = Vector(at(0.632 * W + 0.008, 0.6 * R, t))
        along = (outer_p - inner_p) / 2
        bm_oriented_box(ribs, (inner_p + outer_p) / 2, (along, tangent * 0.03 * R / 0.5,
                                                        Vector((out, 0.0, 0.0)) * 0.012))
    s.part(wheel, "rim_ribs", ribs, "steel")
    # The hub's armour disc, riveted, and its cap.
    s.part(wheel, "hub_armour", bm_cylinder(at(0.6 * W, 0, 0), "x", 0.34 * R, 0.06, segments=12), "panel",
           bevel=0.006)
    heads = bmesh.new()
    for k in range(8):
        p = at(0.6 * W + 0.03, 0.26 * R, 2 * math.pi * (k + 0.5) / 8)
        bm_cylinder((p[0] + out * 0.004, p[1], p[2]), "x", 0.016, 0.016, segments=6, bm=heads)
    s.part(wheel, "hub_rivets", heads, "steel")
    s.part(wheel, "cap", bm_cylinder(at(0.6 * W + 0.04, 0, 0), "x", 0.1 * R, 0.03, segments=8), "track")
    s.part(wheel, "hub_barrel", bm_cylinder(at((0.6 * W - 0.03 - 0.06) / 2, 0, 0), "x", 0.14 * R,
                                            0.6 * W - 0.03 + 0.06, segments=12), "steel")
    # The inner side: a finned brake drum, the spindle and the carrier: a drum
    # from the wheel's cubes' inner edge, chamfered at its face with a groove
    # round it. The brake drum stays within the carrier's radius where it is
    # inboard of the tyre, so the carrier's keep-clear holds it.
    face = carrier_face(cx)
    drum_from, drum_to = face + 0.098, -0.06
    drum_r = CARRIER_RADIUS - 0.012
    drum = [(0.05, drum_from), (drum_r - 0.02, drum_from), (drum_r, drum_from + 0.02), (drum_r, drum_to - 0.02),
            (drum_r - 0.02, drum_to), (0.05, drum_to)]
    s.part(wheel, "brake_drum", bm_lathe(bmesh.new(), hub, drum, 24, out, smooth=False), "steel")
    fins = bmesh.new()
    for k in range(10):
        t = 2 * math.pi * k / 10
        radial = Vector((0.0, math.cos(t), math.sin(t)))
        tangent = Vector((0.0, -math.sin(t), math.cos(t)))
        middle = (drum_from + drum_to) / 2
        bm_oriented_box(fins, Vector(at(middle, drum_r + 0.006, t)),
                        (Vector((out, 0.0, 0.0)) * ((drum_to - drum_from) / 2 - 0.03), radial * 0.008,
                         tangent * 0.012))
    s.part(wheel, "brake_fins", fins, "steel")
    s.part(wheel, "carrier", bm_lathe(bmesh.new(), hub, carrier_profile(cx), 32, out, smooth=False), "track")
    spindle_end = face + 0.004
    s.part(wheel, "spindle", bm_cylinder(at((spindle_end + drum_to) / 2, 0, 0), "x", 0.045 * R / 0.45,
                                         abs(spindle_end - drum_to), segments=12), "steel")
    s.proxy(wheel, bm_cylinder((-0.75, cy, cz), "x", R, CELL, segments=48))
    # Its occupancy: a round prism about the axle, from the tyre's outer wall
    # to the cubes' inner edge, where the carrier ends.
    outer_x = cx + out * W
    s.occupancy(wheel, bm_round(((outer_x - 0.5) / 2, cy, cz), "x", R, abs(outer_x + 0.5)), "wheel")


# --- The chassis -------------------------------------------------------------------

def hood_x(z):
    """The hood's half-width at z: narrow between the front wheels' sweeps,
    widening behind them."""
    return pl(z, [(PROW_Z, 0.3), (-2.12, NOSE), (-1.1, NOSE), (-1.0, 0.49), (-0.93, WAIST), (HOOD_BACK, WAIST)],
              smooth=False)


def hood_top(z):
    """The hood's ridge, rising gently from the prow to the visor's foot."""
    return pl(z, [(PROW_Z, 0.8), (-1.9, 0.87), (-1.05, 0.99), (HOOD_BACK, HELM_FOOT[1])])


def hood_bottom(z):
    return pl(z, [(PROW_Z, 0.38), (-2.0, 0.32), (HOOD_BACK, 0.32)])


def hood_section(z):
    """The coffin hood's right half at z: a flat underside, chamfered lower
    edges, upright sides and sloped shoulders to a ridged top, flattening at
    its back into the helm's cowl."""
    hx, yt, yb = hood_x(z), hood_top(z), hood_bottom(z)
    crown = pl(z, [(-0.7, 1.0), (-0.25, 0.15)])
    return [(0.05, yb), (hx - 0.08, yb), (hx, yb + 0.1), (hx, yt - 0.24), (hx * 0.62, yt - 0.07 * crown),
            (0.05, yt)]


def build_chassis(s):
    build_hood(s)
    build_front_suspension(s)
    build_pods(s)
    build_pipes(s)
    build_floor(s)
    proxy_chassis(s)


def build_hood(s):
    """The long coffin hood from the prow to the helm, its riveted ribs and
    side rivets, the vents on its back, the number 03 on each flank under the
    pipe bank, the front plate with the front port and the pointed ram under
    it."""
    zs = spaced(PROW_Z, HOOD_BACK, 52, extra=(-2.12, -1.1, -1.0, -0.93))
    bm = bmesh.new()
    bm_sweep(bm, [[(x, y, z) for x, y in mirrored(hood_section(z))] for z in zs])
    s.part(CHASSIS, "hood", bm, "paint", bevel=0.01)
    # Ribs across the hood, kept off the front wheels' sweeps at full lock, and
    # behind the pods ribs over its top only, between the pipe banks.
    ribs, heads = bmesh.new(), bmesh.new()
    for zc in (-2.05, -1.62, -1.38, -0.66, -0.4, -0.14):
        whole = zc < -1.0
        half = hood_section(zc)[2:] if whole else hood_section(zc)[4:]
        grown = [(x + 0.03, y) if i < 2 and whole else (x + 0.025, y + 0.03) for i, (x, y) in enumerate(half)]
        grown[-1] = (0.05, half[-1][1] + 0.04)
        if not whole:
            grown = [(half[0][0] - 0.03, half[0][1] - 0.02)] + grown
        bm_prism(mirrored(grown), "z", zc - 0.035, zc + 0.035, bm=ribs)
        top = half[-1][1] + 0.04
        rivets(heads, [(x, top, zc) for x in (-0.12, 0.12)], (0, 1, 0), r=0.016)
        if whole:
            for side in SIDES:
                rivets(heads, [(side * (half[0][0] + 0.03), y, zc) for y in (half[0][1] + 0.06, half[1][1] - 0.05)],
                       (side, 0, 0), r=0.014)
    s.part(CHASSIS, "hood_ribs", ribs, "panel", bevel=0.006)
    s.part(CHASSIS, "hood_rivets", heads, "steel")
    marks = bmesh.new()
    inset = WAIST - 0.003
    number(marks, "03", (-inset, 0.49, -0.6), (0, 0, 1), (0, 1, 0), (-1, 0, 0), 0.14, 0.26, depth=0.019, gap=0.04)
    number(marks, "03", (inset, 0.49, -0.28), (0, 0, -1), (0, 1, 0), (1, 0, 0), 0.14, 0.26, depth=0.019, gap=0.04)
    s.part(CHASSIS, "numbers", marks, "marking")
    # Pointed vents on the hood's flat ridge, pointing forward, laid along its
    # slope.
    vents = bmesh.new()
    foot, tip = Vector((0.0, hood_top(-0.88), -0.88)), Vector((0.0, hood_top(-1.08), -1.08))
    along = (tip - foot).normalized()
    up = Vector((0.0, -along.z, along.y))
    for x in (-0.11, 0.0, 0.11):
        plate(vents, lancet(0.08, 0.2, k=1.4), foot + Vector((x, 0.0, 0.0)) - up * 0.03, (1, 0, 0), along, up,
              0.042)
    s.part(CHASSIS, "hood_vents", vents, "track")
    # The front plate on the prow, chamfered at its top corners, carries the
    # front port; the ram juts under it.
    shield = [(-0.3, 0.4), (0.3, 0.4), (0.3, 0.7), (0.2, 0.8), (-0.2, 0.8), (-0.3, 0.7)]
    s.part(CHASSIS, "prow_plate", bm_prism(shield, "z", PROW_Z - 0.04, PROW_Z + 0.01), "panel", bevel=0.008)
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, PROW_Z - 0.044) for x in (-0.26, 0.26) for y in (0.44, 0.68)], "z", radius=0.016)
    s.part(CHASSIS, "prow_plate_bolts", heads, "steel")
    ram = bm_prism([(-0.24, PROW_Z + 0.04), (0.24, PROW_Z + 0.04), (0.05, -2.4), (-0.05, -2.4)], "y", 0.26, 0.41,
                   top_points=[(-0.2, PROW_Z + 0.04), (0.2, PROW_Z + 0.04), (0.03, -2.36), (-0.03, -2.36)])
    s.part(CHASSIS, "ram", ram, "steel", bevel=0.006)


def build_front_suspension(s):
    """Double wishbones and a coil-over for each front wheel, from the hood to
    the wheel's carrier, and the tie rods from the rack in the hood to the
    carrier, ahead of the hub. Each coil-over stands on the lower arm's front
    tube and leans on a bracket on its pod's valance."""
    arms, brackets, rods = bmesh.new(), bmesh.new(), bmesh.new()
    damper_parts = (bmesh.new(), bmesh.new(), bmesh.new())
    hub = FRONT["hub"]
    z = hub[2]
    lower_y, upper_y = hub[1] - LINK_SPREAD, hub[1] + LINK_SPREAD
    for side in SIDES:
        def p(x, y, dz=0.0):
            return (side * x, y, z + dz)
        # The arms meet in ball joints on the carrier's face, on the hub's line.
        for dz in (-0.2, 0.2):
            link(arms, p(0.27, 0.38, dz), side, lower_y, z, 0.02, 0.028 if dz < 0 else None)
            link(arms, p(0.29, 0.7, dz * 0.8), side, upper_y, z, 0.018, 0.026 if dz < 0 else None)
            box(brackets, p(0.23, 0.34, dz - 0.035), p(0.29, 0.42, dz + 0.035))
            box(brackets, p(0.25, 0.66, dz * 0.8 - 0.03), p(0.3, 0.74, dz * 0.8 + 0.03))
        # The lower arm's front tube passes x 0.35 at dz -0.12.
        t = (0.35 - 0.27) / (LINK_END - 0.025 - 0.27)
        foot = (0.35, 0.38 + (lower_y - 0.38) * t, -0.2 * (1 - t))
        coil_over(damper_parts, p(foot[0], foot[1] + 0.02, foot[2]), p(0.345, 0.97, foot[2]), spring_radius=0.03)
        box(brackets, p(0.3, 0.955, foot[2] - 0.05), p(0.37, 1.0, foot[2] + 0.05))
        link(rods, p(0.27, hub[1], -0.2), side, hub[1], z + TIE_ROD_DZ, 0.014, 0.02)
        bm_cylinder(p(0.29, hub[1], -0.2), "x", 0.03, 0.05, segments=10, bm=rods)
    s.part(CHASSIS, "front_arms", arms, "steel", solid=False)
    s.part(CHASSIS, "front_brackets", brackets, "steel")
    s.part(CHASSIS, "front_tie_rods", rods, "steel", solid=False)
    s.part(CHASSIS, "front_dampers", damper_parts[0], "track", solid=False)
    s.part(CHASSIS, "front_damper_shafts", damper_parts[1], "steel", solid=False)
    s.part(CHASSIS, "front_springs", damper_parts[2], "accent", solid=False)


def build_pods(s):
    """A tall pointed pod over each front wheel: a band along the arch with legs
    to the floor, ridged along its middle under a riveted crest so that its
    front and top slope away to both sides, closed on the hood by a valance,
    riveted along its outer edge, with a hazard panel on each slope of its
    front leg and a lamp on its front quarter."""
    a = POD_ARCH
    bands, crests, valances, heads = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    yellow, dark = bmesh.new(), bmesh.new()
    housings, lenses = bmesh.new(), bmesh.new()
    hip = 0.58
    for side in SIDES:
        stations = []
        for x in (POD_X[0], POD_FLAT[0], POD_FLAT[1], POD_X[1]):
            outline = band_outline(a, 0.0, BAND, 0.3, lift1=POD_RIDGE * pod_ridge(x))
            stations.append([(side * x, v, h) for h, v in outline])
        bm_sweep(bands, stations)
        xs = sorted((side * POD_FLAT[0], side * POD_FLAT[1]))
        bm_prism(band_outline(a, BAND - 0.006, BAND + 0.034, a["spring"] - 0.02, POD_RIDGE, POD_RIDGE), "x",
                 xs[0], xs[1], bm=crests)
        for h, v, nh, nv in arch_points(a, BAND + 0.034, n=13, lift=POD_RIDGE)[1:-1]:
            rivets(heads, [(side * POD_CREST, v, h)], (0, nv, nh), r=0.014, h=0.012)
        top = [(h, v) for h, v, _, _ in arch_points(a, 0.012, n=24) if v >= hip]
        xs = sorted((side * 0.24, side * 0.305))
        bm_prism([(top[0][0], hip)] + top + [(top[-1][0], hip)], "x", xs[0], xs[1], bm=valances)
        # Rivets along the outer face's middle, off the apex, where the hanger
        # seats.
        for h, v, nh, nv in arch_points(a, BAND / 2, n=10)[1:-1]:
            rivets(heads, [(side * (POD_X[1] - 0.004), v, h)], (side, 0, 0), r=0.016)
        for zl in (a["centre"] - a["s"] - BAND / 2, a["centre"] + a["s"] + BAND / 2):
            rivets(heads, [(side * (POD_X[1] - 0.004), y, zl) for y in (0.4, 0.55)], (side, 0, 0), r=0.016)
        # A hazard panel on each slope of the front leg, from near its side to
        # near the crest's flat.
        for x0, x1 in ((POD_X[1] - 0.02, POD_FLAT[1] + 0.02), (POD_X[0] + 0.02, POD_FLAT[0] - 0.02)):
            start = Vector((side * x0, 0.33, pod_front(x0)))
            along = Vector((side * x1, 0.33, pod_front(x1))) - start
            normal = Vector((along.z, 0.0, -along.x)).normalized()
            if normal.z > 0:
                normal = -normal
            # Sunk 3 mm into the slope, so that no face of it lies on the band's.
            hazard(yellow, dark, start - normal * 0.003, along.normalized(), (0, 1, 0), normal, along.length, 0.28,
                   stripe=0.06, depth=0.015)
        h, v, nh, nv = arch_points(a, BAND, n=24, lift=POD_RIDGE * pod_ridge(0.93))[-7]
        normal = Vector((0.0, nv, nh))
        p = Vector((side * 0.93, v, h))
        bm_tube(housings, tuple(p - normal * 0.04), tuple(p + normal * 0.07), 0.065, segments=12)
        bm_tube(lenses, tuple(p + normal * 0.066), tuple(p + normal * 0.082), 0.052, segments=12)
    s.part(CHASSIS, "pod_bands", bands, "panel", bevel=0.008)
    s.part(CHASSIS, "pod_crests", crests, "paint", bevel=0.006)
    s.part(CHASSIS, "pod_valances", valances, "paint", bevel=0.006)
    s.part(CHASSIS, "pod_rivets", heads, "steel")
    s.part(CHASSIS, "pod_hazard", yellow, "accent")
    s.part(CHASSIS, "pod_hazard_bars", dark, "track")
    s.part(CHASSIS, "pod_lamp_housings", housings, "track", solid=False)
    s.part(CHASSIS, "pod_lamps", lenses, "lamp", solid=False)


def hazard(bm_yellow, bm_dark, origin, u, v, n, width, height, stripe=0.08, depth=0.012):
    """A hazard-striped panel on a face: yellow, with dark slanted bars on it."""
    plate(bm_yellow, [(0, 0), (width, 0), (width, height), (0, height)], origin, u, v, n, depth)
    front = Vector(origin) + Vector(n) * depth
    x = -height
    while x < width:
        poly = clip_box([(x, 0.0), (x + stripe, 0.0), (x + stripe + height, height), (x + height, height)],
                        0.0, width, 0.0, height)
        if len(poly) >= 3 and area(poly) > 1e-5:
            plate(bm_dark, poly, front - Vector(n) * 0.002, u, v, n, 0.006)
        x += 2 * stripe


def stack(parts, base, top, radius, rings=2):
    """A vertical exhaust stack: a pipe with a cap band and heat bands."""
    pipe, bands = parts
    x, y0, z = base
    bm_tube(pipe, (x, y0, z), (x, top, z), radius, segments=12)
    bm_tube(bands, (x, top - 0.03, z), (x, top + 0.01, z), radius + 0.016, segments=12)
    for k in range(rings):
        y = y0 + (top - y0) * (0.3 + 0.4 * k / max(1, rings - 1))
        bm_tube(bands, (x, y, z), (x, y + 0.04, z), radius + 0.016, segments=12)


def build_pipes(s):
    """A bank of three organ pipes on each flank of the hood's back, as in study
    C, stepping up towards the helm from a manifold bracketed to the hood's
    side, over the number 03. The bank stands behind the pods and ahead of the
    helm's walls."""
    pipes, bands, manifolds, brackets = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    front, back = PIPES[0][0] - 0.09, PIPES[-1][0] + 0.07
    for side in SIDES:
        xs = sorted((side * (WAIST + 0.012), side * (PIPE_X + 0.082)))
        box(manifolds, (xs[0], 0.8, front), (xs[1], 0.975, back))
        xs = sorted((side * (WAIST - 0.01), side * (WAIST + 0.025)))
        for z0 in (front + 0.04, back - 0.12):
            box(brackets, (xs[0], 0.83, z0), (xs[1], 0.93, z0 + 0.08))
        for z, top in PIPES:
            stack((pipes, bands), (side * PIPE_X, 0.96, z), top, PIPE_RADIUS)
    s.part(CHASSIS, "stack_manifolds", manifolds, "track", bevel=0.012)
    s.part(CHASSIS, "stack_brackets", brackets, "steel")
    s.part(CHASSIS, "stacks", pipes, "steel", solid=False)
    s.part(CHASSIS, "stack_bands", bands, "panel", solid=False)


def build_floor(s):
    """The floor pan under the core, from the hood to the engine's tub, and a
    skid plate under it."""
    s.part(CHASSIS, "floor", box(bmesh.new(), (-0.495, 0.3, HOOD_BACK - 0.01), (0.495, 0.495, 1.498)), "track",
           bevel=0.008)
    skid = bmesh.new()
    box(skid, (-0.4, 0.275, 0.05), (0.4, 0.3, 1.45))
    s.part(CHASSIS, "floor_skid", skid, "steel", bevel=0.004)


def proxy_chassis(s):
    """Boxes on the grid: the hood, the floor under the helm's visor and the
    core, the pods' tops and the two cubes behind each pod, where the pipe
    bank's manifold sits on the hood. The pipes above it stand in cells no type
    claims."""
    s.proxy(CHASSIS, bm_box((-0.5, 0.0, -2.5), (0.5, 1.0, 0.0)))
    s.proxy(CHASSIS, bm_box((-0.5, 0.0, 0.0), (0.5, 0.5, 1.5)))
    for side in SIDES:
        x = sorted((side * 0.5, side * 1.0))
        s.proxy(CHASSIS, bm_box((x[0], 1.0, -2.0), (x[1], 1.5, -1.0)))
        s.proxy(CHASSIS, bm_box((x[0], 0.5, -1.0), (x[1], 1.0, 0.0)))


# --- The helm ------------------------------------------------------------------------

def helm_rake(z):
    """The helm's top along its middle: the raked visor from its foot on the
    hood's back, the ridge, and the slope down its back."""
    return pl(z, [HELM_FOOT, (RIDGE_FRONT, RIDGE_Y), (RIDGE_BACK, RIDGE_Y), (TAIL_END, 1.6)], smooth=False)


def helm_width(z):
    """The shell's half-width: narrower at the visor's foot, as wide as the
    flank walls from z 0.25."""
    return pl(z, [(HELM_FOOT[0], 0.46), (0.25, WALL_X)])


# The helm's flank and roof in section, its right half from below the walls'
# top to the ridge, before it is narrowed and clipped; and how many pieces
# each of its segments is cut into, so that every station of a sweep has the
# same vertices.
HELM_PROFILE = [(0.6, 0.9), (WALL_X, 1.1), (WALL_X, 1.3), (0.58, 1.46), (0.53, 1.56), (0.43, 1.665), (0.22, 1.76),
                (0.05, 1.82)]
HELM_PIECES = (2, 2, 2, 2, 3, 4, 3)


def profile_from(bottom, scale):
    """The helm's profile from its height `bottom` to the ridge, narrowed by
    scale, each segment cut into its HELM_PIECES."""
    points = []
    for (x0, y0), (x1, y1), pieces in zip(HELM_PROFILE, HELM_PROFILE[1:], HELM_PIECES):
        if y1 <= bottom:
            continue
        if y0 < bottom:
            x0, y0 = x0 + (x1 - x0) * (bottom - y0) / (y1 - y0), bottom
        points += [(x0 + (x1 - x0) * k / pieces, y0 + (y1 - y0) * k / pieces) for k in range(pieces)]
    points.append(HELM_PROFILE[-1])
    return [(x * scale, y) for x, y in points]


def helm_outline(z, notch=False, width=None, bottom=1.002):
    """The helm shell's closed section at z, from its bottom middle round: the
    profile narrowed to width and cut level at the rake's height, with the
    core's cells cut out of its bottom when notch is set. The vertices keep
    their order and count from station to station: the ones above the rake
    drop onto it."""
    scale = (width or helm_width(z)) / WALL_X
    if notch:
        base = [(0.05, CORE_TOP), (CORE_SIDE, CORE_TOP), (CORE_SIDE, bottom)]
    else:
        base = [(0.05, bottom), (0.2, bottom), (0.35, bottom)]
    if bottom > 1.2:
        base = [(0.05, bottom)]
    top = helm_rake(z)
    profile = profile_from(bottom, scale)
    # The profile's points above the rake are spread evenly along it, from
    # where the profile crosses it to the ridge's end, keeping their count.
    over = [k for k, (x, y) in enumerate(profile) if y > top]
    if over:
        k0 = over[0]
        (x0, y0), (x1, y1) = profile[k0 - 1] if k0 else (profile[k0][0], bottom), profile[k0]
        cross = x0 + (x1 - x0) * (top - y0) / (y1 - y0) if y1 != y0 else x1
        end = profile[-1][0]
        for i, k in enumerate(over):
            profile[k] = (cross + (end - cross) * (i + 1) / len(over), top)
    return mirrored(base + profile)


def build_helm(s):
    build_helm_shell(s)
    build_helm_walls(s)
    build_helm_fittings(s)
    proxy_helm(s)


def build_helm_shell(s):
    """The helm's shell: one sweep from the visor's foot on the hood's cowl to
    the front of the rear wheels' cubes, open below over the core's cells; then
    a narrower tail over the core's back half, which stands between those
    cubes, and on over the engine's deck; and a chin plate under the visor,
    ahead of the core."""
    zs = spaced(HELM_FOOT[0], 0.995, 36, extra=(0.25, RIDGE_FRONT))
    # The section opens over the core's cells between z 0.49 and 0.498, ahead
    # of the core.
    flat = sorted({z for z in zs if z < 0.49} | {0.49})
    notched = sorted({z for z in zs if z > 0.498} | {0.498})
    stations = [[(x, y, z) for x, y in helm_outline(z)] for z in flat]
    stations += [[(x, y, z) for x, y in helm_outline(z, notch=True)] for z in notched]
    bm = bmesh.new()
    bm_sweep(bm, stations)
    s.part(HELM, "shell", bm, "paint", bevel=0.006)
    tail = bmesh.new()
    bm_sweep(tail, [[(x, y, z) for x, y in helm_outline(z, width=TAIL_WIDTH, bottom=CORE_TOP)]
                    for z in spaced(0.997, TAIL_END, 16, extra=(RIDGE_BACK,))])
    s.part(HELM, "tail", tail, "paint", bevel=0.006)
    s.part(HELM, "chin", box(bmesh.new(), (-CHIN_X, 0.505, HELM_FRONT + 0.002), (CHIN_X, 1.02, 0.494)),
           "panel", bevel=0.006)


def build_helm_walls(s):
    """The helm's flank walls from the hood to the front of the rear wheels'
    cubes, closing the sides of the visor's cells and of the core's front half
    under the shell, each with the side port and a riveted bulkhead hatch
    behind it. The walls and all on them stay inboard of the rear tyre's
    keep-clear (|x| 0.65)."""
    walls, bands, heads = bmesh.new(), bmesh.new(), bmesh.new()
    outline = [(HELM_FRONT, 0.4), (0.993, 0.4), (0.993, 1.04), (HELM_FRONT, 1.04)]
    for side in SIDES:
        xs = sorted((side * WALL_IN, side * WALL_X))
        bm_prism(outline, "x", xs[0], xs[1], bm=walls)
        # A sill along the wall's foot and an eave under the shell, banding the
        # flank.
        xs = sorted((side * (WALL_X - 0.01), side * (WALL_X + 0.014)))
        box(bands, (xs[0], 0.4, HELM_FRONT + 0.003), (xs[1], 0.52, 0.99))
        xs = sorted((side * (WALL_X - 0.01), side * (WALL_X + 0.018)))
        box(bands, (xs[0], 1.0, HELM_FRONT + 0.006), (xs[1], 1.07, 0.99))
        x = side * (WALL_X + 0.008)
        rivets(heads, [(x, 0.46, z) for z in (0.06, 0.2, 0.34, 0.48, 0.62, 0.76, 0.9)], (side, 0, 0), r=0.016)
        x = side * (WALL_X + 0.012)
        rivets(heads, [(x, 1.035, z) for z in (0.06, 0.2, 0.34, 0.48, 0.62, 0.76, 0.9)], (side, 0, 0), r=0.016)
    s.part(HELM, "walls", walls, "paint", bevel=0.008)
    s.part(HELM, "wall_bands", bands, "steel", bevel=0.004)
    frames, hatches, hinges = bmesh.new(), bmesh.new(), bmesh.new()
    hatch_z = 0.59
    for side in SIDES:
        along = (0, 0, 1) if side < 0 else (0, 0, -1)
        plate(frames, lancet(0.42, 0.44, k=1.25), (side * (WALL_X - 0.003), 0.53, hatch_z), along, (0, 1, 0),
              (side, 0, 0), 0.015)
        plate(hatches, lancet(0.34, 0.38, k=1.25), (side * (WALL_X + 0.008), 0.555, hatch_z), along, (0, 1, 0),
              (side, 0, 0), 0.016)
        for y in (0.6, 0.8):
            box(hinges, (side * WALL_X, y, hatch_z - 0.2), (side * (WALL_X + 0.029), y + 0.06, hatch_z - 0.15))
        # The handle stands no further out than the hatch's rivets.
        box(hinges, (side * (WALL_X + 0.016), 0.7, hatch_z + 0.12), (side * (WALL_X + 0.028), 0.76, hatch_z + 0.14))
        rivets(heads, [(side * (WALL_X + 0.008), y, hatch_z + dz) for y in (0.57, 0.8) for dz in (-0.185, 0.185)],
               (side, 0, 0), r=0.012)
    s.part(HELM, "hatch_frames", frames, "panel")
    s.part(HELM, "hatches", hatches, "paint", bevel=0.004)
    s.part(HELM, "hatch_hinges", hinges, "steel")
    s.part(HELM, "wall_rivets", heads, "steel")
    # A row of pointed vents in the shell's flank, over the eave, ahead of the
    # rear guards' front ends.
    vents = bmesh.new()
    for side in SIDES:
        for z in (0.3, 0.43, 0.56):
            plate(vents, lancet(0.08, 0.17, k=1.4), (side * (WALL_X - 0.004), 1.115, z), (0, 0, 1), (0, 1, 0),
                  (side, 0, 0), 0.016)
    s.part(HELM, "wall_vents", vents, "track")


def on_rake(x, y, lift=0.0):
    """A point on the helm's raked visor at height y, lifted off it by lift."""
    (z0, y0), (z1, y1) = HELM_FOOT, (RIDGE_FRONT, RIDGE_Y)
    up = Vector((0.0, y1 - y0, z1 - z0)).normalized()
    normal = Vector((0.0, up.z, -up.y))
    return Vector((x, y, z0 + (y - y0) * (z1 - z0) / (y1 - y0))) + normal * lift, up, normal


def build_helm_fittings(s):
    """The visor's lancet frame and slits on the rake, the keel ridge along the
    helm's top and the top port's riveted plinth on the ridge."""
    origin, up, normal = on_rake(0.0, 1.30, -0.004)
    frame, slits, heads = bmesh.new(), bmesh.new(), bmesh.new()
    plate(frame, lancet(0.7, 0.38, k=1.15), origin, (1, 0, 0), up, normal, 0.024)
    for x, h in ((-0.19, 0.22), (0.0, 0.28), (0.19, 0.22)):
        p, _, _ = on_rake(x, 1.34, 0.016)
        plate(slits, lancet(0.09, h, k=1.4), p, (1, 0, 0), up, normal, 0.014)
    rivets(heads, [tuple(on_rake(x, 1.325, 0.018)[0]) for x in (-0.31, -0.1, 0.1, 0.31)], normal, r=0.014)
    s.part(HELM, "visor_frame", frame, "panel", bevel=0.004)
    s.part(HELM, "visor", slits, "glass")
    keel = bmesh.new()
    stations = []
    for z in spaced(RIDGE_FRONT - 0.1, TAIL_END - 0.02, 20, extra=(RIDGE_FRONT, RIDGE_BACK)):
        y = helm_rake(z)
        stations.append([(-0.04, y - 0.02, z), (0.04, y - 0.02, z), (0.04, y + 0.045, z), (0.0, y + 0.06, z),
                         (-0.04, y + 0.045, z)])
    bm_sweep(keel, stations)
    s.part(HELM, "keel", keel, "panel", bevel=0.004)
    plinth = box(bmesh.new(), (-0.2, RIDGE_Y - 0.02, TOP_PORT[2] - 0.19),
                 (0.2, TOP_PORT[1] + 0.004, TOP_PORT[2] + 0.19))
    s.part(HELM, "plinth", plinth, "panel", bevel=0.01)
    rivets(heads, [(x, TOP_PORT[1] - 0.002, TOP_PORT[2] + dz) for x in (-0.175, 0.175) for dz in (-0.165, 0.165)],
           (0, 1, 0), r=0.014)
    s.part(HELM, "helm_rivets", heads, "steel")


def proxy_helm(s):
    """Boxes on the grid: the visor's cells ahead of the core, the roof over them
    and over the core, and a cell on each flank wall beside the visor, where
    the side ports are. The tail over the engine's deck and the walls beside
    the core stand in cells no type claims."""
    s.proxy(HELM, bm_box((-0.5, 0.5, 0.0), (0.5, 1.5, 0.5)))
    s.proxy(HELM, bm_box((-0.5, 1.5, 0.0), (0.5, 2.0, 1.5)))
    for side in SIDES:
        x = sorted((side * 0.5, side * 1.0))
        s.proxy(HELM, bm_box((x[0], 0.5, 0.0), (x[1], 1.0, 0.5)))


# --- The engine ----------------------------------------------------------------------

def deck_top(z):
    return pl(z, [(1.5, DECK_Y), (2.0, DECK_Y), (TUB_BACK, 1.28)])


def tub_section(z):
    top = deck_top(z)
    return [(0.05, 0.3), (0.34, 0.3), (0.4, 0.36), (0.4, 1.05), (0.49, 1.16), (0.49, top - 0.03), (0.46, top),
            (0.05, top)]


GUARD_RADIUS = 0.93
GUARD_REACH = 0.86
# The middle of each rear guard's crest, across x, clear of the rays of the
# guard's roof anchors at x 0.6, 0.75 and 0.9.
GUARD_CREST = 0.98


def guard_inner(dz):
    """The rear guards' underside, round the hub at GUARD_RADIUS, dz along z
    from it."""
    return REAR["hub"][1] + math.sqrt(GUARD_RADIUS ** 2 - dz * dz)


def build_engine(s):
    build_tub(s)
    build_rear_suspension(s)
    build_guards(s)
    build_tail(s)
    proxy_engine(s)


def build_tub(s):
    """The tub behind the core, between the rear wheels' back halves: a bulkhead
    closing the core's back, the tub narrow between the rear wheels' linkage
    and wide over it, its deck under the helm's tail, and behind the tail a
    riveted deck hatch with lancet louvres."""
    s.part(ENGINE, "bulkhead", box(bmesh.new(), (-0.495, 0.3, 1.503), (0.495, DECK_Y, 1.55)), "panel", bevel=0.006)
    bm = bmesh.new()
    bm_sweep(bm, [[(x, y, z) for x, y in mirrored(tub_section(z))] for z in spaced(1.54, TUB_BACK, 14)])
    s.part(ENGINE, "tub", bm, "paint", bevel=0.01)
    hatch, louvres, heads = bmesh.new(), bmesh.new(), bmesh.new()
    box(hatch, (-0.17, DECK_Y - 0.01, TAIL_END + 0.025), (0.17, DECK_Y + 0.02, 1.99))
    for x in (-0.085, 0.085):
        plate(louvres, lancet(0.09, 0.15, k=1.4), (x, DECK_Y + 0.016, 1.96), (1, 0, 0), (0, 0, -1), (0, 1, 0),
              0.014)
    rivets(heads, [(x, DECK_Y + 0.016, z) for x in (-0.145, 0.145) for z in (1.805, 1.885, 1.965)], (0, 1, 0),
           r=0.012)
    for side in SIDES:
        rivets(heads, [(side * 0.476, 1.3, z) for z in (1.62, 1.77, 1.92, 2.07)], (side, 0, 0), r=0.014)
    s.part(ENGINE, "deck_hatch", hatch, "panel", bevel=0.005)
    s.part(ENGINE, "deck_louvres", louvres, "track")
    s.part(ENGINE, "tub_rivets", heads, "steel")


def build_rear_suspension(s):
    """For each rear wheel a lower and an upper link from behind, as the core
    stands ahead of the hub, to the carrier, a coil-over from the lower link to
    a bracket under the tub's shelf, and a drive shaft with its boots out of
    the tub's side. Their joints and the shaft meet the carrier just behind the
    hub (REAR_JOINT_DZ, DRIVE_DZ)."""
    links, brackets = bmesh.new(), bmesh.new()
    damper_parts = (bmesh.new(), bmesh.new(), bmesh.new())
    hub = REAR["hub"]
    z = hub[2]
    joint = z + REAR_JOINT_DZ
    for side in SIDES:
        def p(x, y, dz=0.0):
            return (side * x, y, z + dz)
        link(links, p(0.4, 0.45, 0.35), side, hub[1] - REAR_LINK_SPREAD, joint, 0.024, 0.028)
        link(links, p(0.4, 0.98, 0.35), side, hub[1] + REAR_LINK_SPREAD, joint, 0.02, 0.026)
        box(brackets, p(0.38, 0.41, 0.315), p(0.43, 0.49, 0.385))
        box(brackets, p(0.38, 0.94, 0.315), p(0.43, 1.02, 0.385))
        t = 0.55
        foot = (0.4 + (LINK_END - 0.025 - 0.4) * t, 0.45 + (hub[1] - REAR_LINK_SPREAD - 0.45) * t,
                0.35 * (1 - t) + REAR_JOINT_DZ * t)
        coil_over(damper_parts, p(foot[0], foot[1] + 0.02, foot[2]), p(0.445, 1.09, foot[2] - 0.08),
                  spring_radius=0.03)
        box(brackets, p(0.4, 1.09, foot[2] - 0.13), p(0.49, 1.13, foot[2] - 0.03))
    s.part(ENGINE, "rear_links", links, "steel", solid=False)
    s.part(ENGINE, "rear_brackets", brackets, "steel")
    s.part(ENGINE, "rear_dampers", damper_parts[0], "track", solid=False)
    s.part(ENGINE, "rear_damper_shafts", damper_parts[1], "steel", solid=False)
    s.part(ENGINE, "rear_springs", damper_parts[2], "accent", solid=False)
    shafts, boots = bmesh.new(), bmesh.new()
    shaft_z = z + DRIVE_DZ
    for side in SIDES:
        bm_tube(shafts, (side * 0.36, hub[1], shaft_z), (side * LINK_END, hub[1], shaft_z), 0.024)
        inner = sorted((side * 0.39, side * 0.44))
        outer = sorted((side * 0.44, side * LINK_END))
        bm_cylinder(((inner[0] + inner[1]) / 2, hub[1], shaft_z), "x", 0.042 if side > 0 else 0.032, 0.05,
                    segments=12, bm=boots, radius_end=0.032 if side > 0 else 0.042)
        bm_cylinder(((outer[0] + outer[1]) / 2, hub[1], shaft_z), "x", 0.03 if side > 0 else 0.036, 0.055,
                    segments=12, bm=boots, radius_end=0.036 if side > 0 else 0.03)
    s.part(ENGINE, "drive_shafts", shafts, "steel", solid=False)
    s.part(ENGINE, "shaft_boots", boots, "rubber", solid=False)


def build_guards(s):
    """A riveted guard over each rear wheel, crowned over the hub and falling
    ahead of and behind the tyre, on a web from the tub's deck edge, with two
    buttress ribs from the deck to the web."""
    hub_z = REAR["hub"][2]
    count = 24
    dzs = [GUARD_REACH * (2 * i / count - 1) for i in range(count + 1)]
    profile = [(hub_z + dz, guard_inner(dz) + 0.06) for dz in dzs]
    profile += [(hub_z + dz, guard_inner(dz)) for dz in reversed(dzs)]
    inner_dzs = [dz for dz in dzs if abs(dz) <= 0.48]
    inner_dzs = [-0.48] + [dz for dz in inner_dzs if abs(dz) < 0.48] + [0.48]
    inboard = [(hub_z + dz, guard_inner(dz) + 0.06) for dz in inner_dzs]
    inboard += [(hub_z + dz, max(CORE_TOP, guard_inner(dz))) for dz in reversed(inner_dzs)]
    web = [(hub_z - 0.48, CORE_TOP), (hub_z + 0.48, CORE_TOP)]
    web += [(hub_z + dz, guard_inner(dz) + 0.01) for dz in reversed(inner_dzs)]
    guards, webs, heads, fins, lips, crests = (bmesh.new() for _ in range(6))
    for side in SIDES:
        xs = sorted((side * 0.64, side * 1.28))
        bm_prism(profile, "x", xs[0], xs[1], bm=guards)
        xs = sorted((side * CORE_SIDE, side * 0.645))
        bm_prism(inboard, "x", xs[0], xs[1], bm=guards)
        xs = sorted((side * (CORE_SIDE + 0.004), side * 0.532))
        bm_prism(web, "x", xs[0], xs[1], bm=webs)
        for k in range(11):
            dz = -0.8 + 1.6 * k / 10
            if abs(dz - 0.05) < 0.08:
                continue
            rivets(heads, [(side * 1.284, guard_inner(dz) + 0.03, hub_z + dz)], (side, 0, 0), r=0.014)
        # A raised lip along the guard's outer edge.
        lip = [(hub_z + dz, guard_inner(dz) + 0.085) for dz in dzs]
        lip += [(hub_z + dz, guard_inner(dz) + 0.055) for dz in reversed(dzs)]
        xs = sorted((side * 1.2, side * 1.28))
        bm_prism(lip, "x", xs[0], xs[1], bm=lips)
        # A riveted crest along the guard's middle, as on the front pods.
        crest = [(hub_z + dz, guard_inner(dz) + 0.09) for dz in dzs]
        crest += [(hub_z + dz, guard_inner(dz) + 0.055) for dz in reversed(dzs)]
        xs = sorted((side * (GUARD_CREST - 0.06), side * (GUARD_CREST + 0.06)))
        bm_prism(crest, "x", xs[0], xs[1], bm=crests)
        for k in range(7):
            dz = -0.72 + 1.44 * k / 6
            up = guard_inner(dz) - REAR["hub"][1]
            rivets(heads, [(side * GUARD_CREST, guard_inner(dz) + 0.088, hub_z + dz)],
                   (0, up / GUARD_RADIUS, dz / GUARD_RADIUS), r=0.014, h=0.012)
        # Behind the helm's tail.
        for dz in (0.32, 0.44):
            zc = hub_z + dz
            fin = [(0.2, DECK_Y - 0.005), (0.495, DECK_Y - 0.005), (0.495, 1.505), (0.53, 1.505),
                   (0.53, guard_inner(dz) + 0.035)]
            plate(fins, [(side * x, y) for x, y in fin], (0.0, 0.0, zc - 0.015), (1, 0, 0), (0, 1, 0), (0, 0, 1),
                  0.03)
    s.part(ENGINE, "guards", guards, "panel", bevel=0.008)
    s.part(ENGINE, "guard_webs", webs, "paint", bevel=0.004)
    s.part(ENGINE, "guard_lips", lips, "steel", bevel=0.004)
    s.part(ENGINE, "guard_crests", crests, "paint", bevel=0.006)
    s.part(ENGINE, "guard_rivets", heads, "steel")
    s.part(ENGINE, "buttresses", fins, "paint", bevel=0.004)


def build_tail(s):
    """The tail plate across the back, hazard-striped, with a tow chain hanging
    between two hooks, and tail lamps on the tub's back corners."""
    s.part(ENGINE, "tail_plate", box(bmesh.new(), (-0.62, 0.36, TUB_BACK - 0.005), (0.62, 0.82, TUB_BACK + 0.06)),
           "paint", bevel=0.008)
    yellow, dark = bmesh.new(), bmesh.new()
    hazard(yellow, dark, (-0.56, 0.42, TUB_BACK + 0.06), (1, 0, 0), (0, 1, 0), (0, 0, 1), 1.12, 0.22, stripe=0.07)
    s.part(ENGINE, "tail_hazard", yellow, "accent")
    s.part(ENGINE, "tail_hazard_bars", dark, "track")
    hooks, links, heads = bmesh.new(), bmesh.new(), bmesh.new()
    back = TUB_BACK + 0.072
    for x in (-0.45, 0.45):
        box(hooks, (x - 0.03, 0.66, back - 0.01), (x + 0.03, 0.76, back + 0.05))
        bm_tube(hooks, (x, 0.7, back + 0.04), (x, 0.62, back + 0.07), 0.016, segments=8)
    chain(links, (-0.45, 0.64, back + 0.07), (0.45, 0.64, back + 0.07), 0.13, size=0.05)
    rivets(heads, [(x, y, TUB_BACK + 0.06) for x in (-0.59, 0.59) for y in (0.4, 0.78)], (0, 0, 1), r=0.014)
    s.part(ENGINE, "tail_hooks", hooks, "steel")
    s.part(ENGINE, "tail_chain", links, "steel", solid=False)
    s.part(ENGINE, "tail_rivets", heads, "steel")
    housings, lamps = bmesh.new(), bmesh.new()
    for side in SIDES:
        box(housings, (side * 0.3, 1.1, TUB_BACK - 0.06), (side * 0.42, 1.2, TUB_BACK + 0.01))
        bm_cylinder((side * 0.36, 1.15, TUB_BACK + 0.016), "z", 0.04, 0.012, segments=12, bm=lamps)
    s.part(ENGINE, "tail_lamp_housings", housings, "accent", solid=False)
    s.part(ENGINE, "tail_lamps", lamps, "lamp", solid=False)


def chain(bm, a, c, sag, size=0.06):
    """A hanging chain of alternating flat links from a to c."""
    a, c = Vector(a), Vector(c)
    count = max(4, int((a - c).length / (size * 1.25)))
    pts = [a.lerp(c, i / count) - Vector((0.0, sag * 4 * (i / count) * (1 - i / count), 0.0))
           for i in range(count + 1)]
    for i in range(count):
        p, q = pts[i], pts[i + 1]
        along = (q - p) / 2 * 1.2
        side = along.cross(Vector((0.0, 1.0, 0.0)))
        side = side.normalized() if side.length > 1e-6 else Vector((1.0, 0.0, 0.0))
        up = along.cross(side).normalized()
        wide, thin = (side, up) if i % 2 == 0 else (up, side)
        bm_oriented_box(bm, (p + q) / 2, (along, wide * size * 0.3, thin * size * 0.08))
    return bm


def proxy_engine(s):
    """Boxes on the grid: the tub from the core's back to the tail, and the
    guards' crowns over the rear wheels."""
    s.proxy(ENGINE, bm_box((-0.5, 0.0, 1.5), (0.5, 1.5, 2.5)))
    for side in SIDES:
        x = sorted((side * 0.5, side * 1.0))
        s.proxy(ENGINE, bm_box((x[0], 1.5, 1.0), (x[1], 2.0, 2.0)))


# --- Ports, skin anchors and keep-clear volumes ----------------------------------

def declare_attachments(s):
    """The ports, the hangers over the wheels and the locomotion's keep-clear
    volumes. Each port's and hanger's p lies on its type's solid surface, n
    pointing out of it, in or next to the cube `cell`."""
    s.port(HELM, "top", (0, 3, 2), TOP_PORT, (0, 1, 0), (0, 0, -1))
    s.port(CHASSIS, "front", (0, 1, -5), (0.0, 0.6, PROW_Z - 0.04), (0, 0, -1), (0, 1, 0))
    s.port(HELM, "left", (-2, 1, 0), (-WALL_X, 0.72, 0.25), (-1, 0, 0), (0, 1, 0))
    s.port(HELM, "right", (1, 1, 0), (WALL_X, 0.72, 0.25), (1, 0, 0), (0, 1, 0))
    s.port(ENGINE, "rear", (0, 2, 4), (0.0, 1.04, TUB_BACK), (0, 0, 1), (0, 1, 0))
    # A hanger on each pod's outer face and each guard's, over the wheel,
    # facing out.
    a = POD_ARCH
    front_z = a["centre"] + 0.05
    front_y = (arch_height(a, front_z) + arch_height(a, front_z, BAND)) / 2
    rear_z = REAR["hub"][2] + 0.05
    rear_y = guard_inner(0.05) + 0.03
    for side, name in ((-1, "left"), (1, "right")):
        cell_x = 1 if side > 0 else -2
        s.hanger(CHASSIS, f"front_{name}", (cell_x, 2, -3), (side * POD_X[1], front_y, front_z), (side, 0, 0),
                 (0, 1, 0))
        s.hanger(ENGINE, f"rear_{name}", (cell_x, 3, 3), (side * 1.28, rear_y, rear_z), (side, 0, 0), (0, 1, 0))
    declare_front_keep_clear(s)
    declare_rear_keep_clear(s)


def front_keep_clear():
    """The front wheel's keep-clear volumes, as (id, centre, axis, radius,
    half length): its tyre at STEER_SAMPLES steering angles from -MAX_STEER to
    MAX_STEER and at each of TRAVEL_SAMPLES, each cylinder grown to hold the
    tyre between its neighbours; and a cylinder about the steering axis round
    the carrier and spindle, inboard of the tyre, at any steer and travel."""
    hx, hy, hz = FRONT["hub"]
    R, W = FRONT["radius"], FRONT["half"]
    pivot = -STEER_PIVOT_X
    step = 2 * MAX_STEER / (STEER_SAMPLES - 1)
    # The farthest point of the tyre from the steering axis moves this far
    # between two steering samples, and the tyre this far between two heights.
    reach = math.hypot(abs(hx - pivot) + W, R)
    grow = 2 * reach * math.sin(math.radians(step) / 4) + 0.005
    rise = (TRAVEL_SAMPLES[1] - TRAVEL_SAMPLES[0])
    volumes = []
    for i in range(STEER_SAMPLES):
        angle = math.radians(-MAX_STEER + step * i)
        axis = Vector((math.cos(angle), 0.0, -math.sin(angle)))
        for j, dy in enumerate(TRAVEL_SAMPLES):
            centre = Vector((pivot, hy + dy, hz)) + axis * (hx - pivot)
            volumes.append((f"tyre_{i}_{j}", tuple(centre), tuple(axis), math.sqrt(R * R + rise * rise) + grow,
                            W + grow))
    spindle_x = -CARRIER_FACE
    carrier = math.hypot(abs(pivot - spindle_x), CARRIER_RADIUS) + 0.005
    volumes.append(("carrier", (pivot, hy, hz), (0.0, 1.0, 0.0), carrier, CARRIER_RADIUS + TRAVEL + 0.01))
    return volumes


def declare_front_keep_clear(s):
    for volume in front_keep_clear():
        s.keep_clear_cylinder(WHEEL_FRONT, *volume)


def declare_rear_keep_clear(s):
    """The rear wheel's spin and travel: its tyre from its inner to its outer
    wall, and its carrier and brake drum from the cubes' inner edge to the
    tyre."""
    hx, hy, hz = REAR["hub"]
    R, W = REAR["radius"], REAR["half"]
    outer, inner = hx - (W + 0.03), hx + (W + 0.03)
    s.keep_clear_cylinder(WHEEL_REAR, "tyre", ((outer + inner) / 2, hy, hz), (1, 0, 0), R + TRAVEL + 0.01,
                          (inner - outer) / 2)
    face = -(CARRIER_FACE - 0.005)
    s.keep_clear_cylinder(WHEEL_REAR, "carrier", ((face + inner) / 2, hy, hz), (1, 0, 0),
                          CARRIER_RADIUS + TRAVEL + 0.01, (face - inner) / 2)


# --- Occupancy -------------------------------------------------------------------------

def part_mesh(type_id, prefixes, side=0):
    """The Godot-space vertices and edges (pairs of vertices) of a type's parts
    whose names start with any of prefixes, on one side of x = 0 when side is
    given."""
    points, edges = [], []
    for obj in bpy.data.collections[type_id].objects:
        name = obj.name.split(".", 1)[1]
        if "slot" not in obj or not any(name.startswith(prefix) for prefix in prefixes):
            continue
        verts = [godot(obj.matrix_world @ vert.co) for vert in obj.data.vertices]
        kept = [side == 0 or p.x * side > 0 for p in verts]
        points += [p for p, keep in zip(verts, kept) if keep]
        edges += [(verts[i], verts[j]) for i, j in (e.vertices for e in obj.data.edges) if kept[i] and kept[j]]
    return points, edges


def seam_points(edges, seam):
    """Where edges cross a seam between two pieces of a split group, so that
    both pieces' hulls hold every face across it, not only its corners: seam is
    ("z", z), the plane at z, or ("arc", (cz, cy), degrees), the half-plane from
    the axis through (cz, cy) along x at that angle from +z towards +y."""
    if seam[0] == "z":
        def side(p):
            return p.z - seam[1]

        def on_half(p):
            return True
    else:
        (cz, cy), angle = seam[1], math.radians(seam[2])

        def side(p):
            return (p.y - cy) * math.cos(angle) - (p.z - cz) * math.sin(angle)

        def on_half(p):
            return (p.z - cz) * math.cos(angle) + (p.y - cy) * math.sin(angle) > 0
    found = []
    for p, q in edges:
        fp, fq = side(p), side(q)
        if fp * fq < 0:
            x = p.lerp(q, fp / (fp - fq))
            if on_half(x):
                found.append(x)
    return found


def prism_points(points, axis="x", pad=0.003):
    """The corners of a prism along an axis that holds points: their DOP across
    it between their extent along it."""
    if axis == "x":
        flat, lo, hi = [(p.z, p.y) for p in points], min(p.x for p in points), max(p.x for p in points)
        return [(x, v, u) for u, v in dop(flat, pad=pad) for x in (lo - pad, hi + pad)]
    flat, lo, hi = [(p.x, p.y) for p in points], min(p.z for p in points), max(p.z for p in points)
    return [(u, v, z) for u, v in dop(flat, pad=pad) for z in (lo - pad, hi + pad)]


def occupy(s, type_id, name, prefixes, side=0, axis="x", split=None):
    """Adds occupancy prisms round a group of a type's parts: one, or one for
    each piece of the group cut along z at the edges of split ("z", edges) or
    round a centre (z, y) at the angles of split ("arc", centre, edges), the
    first and last angles 360 degrees apart. Each piece holds its vertices and
    the points where the group's edges cross its seams, so that neighbouring
    pieces meet across every face that crosses a seam."""
    points, mesh_edges = part_mesh(type_id, prefixes, side)
    if not points:
        raise ValueError(f"{type_id}: no parts for occupancy {name} ({prefixes})")
    if split is None:
        s.occupancy(type_id, bm_points(prism_points(points, axis)), name)
        return
    if split[0] == "z":
        edges = split[1]

        def key(p):
            return p.z

        def seam(edge):
            return ("z", edge)
    else:
        (cz, cy), edges = split[1], split[2]

        def key(p):
            a = math.degrees(math.atan2(p.y - cy, p.z - cz))
            return a + 360 if a < edges[0] else a

        def seam(edge):
            return ("arc", (cz, cy), edge)
    # Round an arc the first and last angles are one half-plane, so the last
    # piece and the first get the same crossings there.
    crossings = {edge: seam_points(mesh_edges, seam(edge)) for edge in edges}
    for i, (a, c) in enumerate(zip(edges, edges[1:])):
        piece = [p for p in points if a - 1e-6 <= key(p) <= c + 1e-6] + crossings[a] + crossings[c]
        if len(piece) >= 4:
            s.occupancy(type_id, bm_points(prism_points(piece, axis)), f"{name}_{i}")


def declare_occupancy(s):
    """Each body type's occupancy, from its parts and port markers."""
    occupy(s, CHASSIS, "hood", ["hood", "prow", "ram", "port_front", "pod_valances", "numbers"],
           split=("z", (-2.5, -2.12, -1.0, -0.5, 0.05)))
    occupy(s, CHASSIS, "floor", ["floor"])
    arc = (POD_ARCH["centre"], POD_ARCH["spring"])
    for side, name in ((-1, "left"), (1, "right")):
        occupy(s, CHASSIS, f"front_suspension_{name}", ["front_"], side)
        occupy(s, CHASSIS, f"pod_{name}", ["pod_bands", "pod_crests", "pod_rivets", "pod_hazard", "pod_lamp"], side,
               split=("arc", arc, (-90, 20, 55, 90, 125, 160, 270)))
        occupy(s, CHASSIS, f"pipes_{name}", ["stacks", "stack_bands", "stack_manifolds", "stack_brackets"], side)
        occupy(s, HELM, f"flank_{name}", ["wall", "hatch", f"port_{name}"], side)
        occupy(s, ENGINE, f"guard_{name}", ["guard", "buttresses"], side,
               split=("arc", (REAR["hub"][2], REAR["hub"][1]), (-90, 35, 70, 110, 145, 270)))
    occupy(s, HELM, "shell", ["shell", "tail", "chin", "visor", "keel", "plinth", "helm_rivets", "port_top"],
           split=("z", (-0.05, 0.3, 0.62, 0.997, 1.35, TAIL_END + 0.02)))
    occupy(s, ENGINE, "tub", ["bulkhead", "tub", "deck", "rear_", "drive_shafts", "shaft_boots", "port_rear"])
    occupy(s, ENGINE, "tail", ["tail"])


# --- Placements --------------------------------------------------------------------------

def turned(cell):
    """The cell of a right wheel, turned around, from the left one's: a wheel's
    cubes span one cell in x and two in z, and the hub lies on the grid line
    between those two, so turning it round its origin cube's centre and moving
    it to x = -x - 1, z + 1 mirrors it across x = 0."""
    return (-cell[0] - 1, cell[1], cell[2] + 1)


def place_modules(s):
    for spec in (FRONT, REAR):
        s.place(spec["type"], spec["cell"], FORWARD)
        s.place(spec["type"], turned(spec["cell"]), BACKWARD)
    for type_id in (CHASSIS, HELM, ENGINE):
        s.place(type_id, ORIGINS[type_id], FORWARD)


# --- Preview -------------------------------------------------------------------------

# Where --preview looks from, at PREVIEW_TARGET: (name, eye) in Godot's axes.
PREVIEW_TARGET = (0.0, 0.95, 0.0)
PREVIEW_EYES = (("front_left", (-6.0, 3.4, -6.4)), ("rear_right", (6.0, 3.6, 6.4)),
                ("side", (-9.2, 1.4, 0.0)), ("front", (0.6, 1.8, -9.2)))


def preview(s, folder):
    """Renders the uncut model: the rear wheel's other placement is drawn here
    as a copy, render_preview draws the front wheel's."""
    scene = bpy.context.scene
    for placement in s.design:
        if placement["type"] != WHEEL_REAR or tuple(placement["facing"]) == FORWARD:
            continue
        matrix = copy_matrix(REAR["cell"], placement)
        for obj in list(bpy.data.collections[WHEEL_REAR].objects):
            copy = obj.copy()
            copy.matrix_world = matrix @ obj.matrix_world
            scene.collection.objects.link(copy)
    render_preview(s.design, folder, "r03", WHEEL_FRONT, FRONT["cell"], PREVIEW_TARGET, PREVIEW_EYES)


# --- Main ------------------------------------------------------------------------------

def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = next((a.split("=", 1)[1] for a in args if a.startswith("--preview=")), None)
    s = BaseBuild("r03", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s, FRONT)
    build_wheel(s, REAR)
    build_chassis(s)
    build_helm(s)
    build_engine(s)
    declare_attachments(s)
    declare_occupancy(s)
    place_modules(s)
    if folder:
        preview(s, folder)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, THRESHOLDS)
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


main()
