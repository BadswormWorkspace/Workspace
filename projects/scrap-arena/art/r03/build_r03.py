"""Build the Scrap Arena R03 raider base in Blender, cut it into 0.5 m cubes and export it.

R03 is the four-wheel light raider: a scrap-armoured wasteland racer between
90s car combat and post-apocalyptic road war, light and fast. Small front
wheels under low cycle wings on stays, a long ribbed coffin hood with a
supercharger scoop breaking through its back, a spiked ram and bull bar with
driving lamps at its prow and a short side exhaust low along each sill, a low
closed helm set back between the rear wheels with a keel ridge and a raked
visor with lancet armour slits, big rear wheels under slim riveted guards, and
a striped tail plate with a tow chain and short spikes. Scrap plates are
welded on in patches of mismatched colour. Its vocabulary is generic: riveted
and bolted plates, welded patches, spikes, a chisel ram, bulkhead hatches,
vent slots, hazard stripes and its number, 03; it copies no vehicle and
carries no emblem.

  blender -b --factory-startup -P art/r03/build_r03.py
      builds the base through art/shared/base_pipeline.py: the glbs in
      game/data/models/r03/, art/r03/r03_layout.json and art/r03/r03.blend;
  blender -b --factory-startup -P art/r03/build_r03.py -- --preview=<folder>
      renders the uncut model from four sides with Eevee into <folder>, as
      art/vehicle/build_vehicle.py does, and stops.

Its module types:
  - r03_chassis, a body type: the coffin hood with its ribs, welded patches,
    the supercharger and the number 03 on its flanks, the front plate with the
    front port, the spiked ram and bull bar with their lamps, the front
    suspension, the cycle wings over the front wheels on their stays, the side
    exhausts and the floor under the core;
  - r03_helm, a body type: the closed armoured cockpit round the core, solid,
    with the raked visor, the keel ridge, the top port's plinth (it can carry
    a weapon), the flank walls with their bulkhead hatches and the side ports;
    its roof gives the base its helm roof anchors. The core's back half stands
    between the rear wheels' cubes, so the helm covers it only from above;
  - r03_engine, a body type: the rear tub behind the core with its deck hatch,
    the rear links and drive shafts, the slim riveted guards over the rear
    wheels on their webs, the tail plate with the tow chain and spikes and the
    rear port;
  - r03_wheel_front and r03_wheel_rear: the front left and the rear left
    wheel. Each right wheel is a placement of its type turned around.

The keep-clear volumes stand for the base's own locomotion only
(m2-occupancy-design.md, goals 5 and 6), each on its wheel's type, so each
placement has it: the front wheel's tyre at its steering angles and
suspension travel, as a set of cylinders, and the sweep of its carrier about
the steering axis; the rear wheel's tyre and carrier spinning and travelling.
The front wings' undersides are drawn round the front keep-clear. A weapon on
the top port reserves no space here: its arc is reduced when it is mounted.

Each type's occupancy (m2-occupancy-design.md, goal 1) is a few convex shapes
round its parts, measured from their vertices once every part and port marker
exists: prisms of each group's outline in side view (in pieces round the
wings' and the guards' arcs and along the hood, the helm and the exhausts,
each piece also holding where the group's edges cross its seams), and a round
prism about each wheel's axle. The proxies only claim the cubes.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Each type's parts stay in its own cubes
or in cells no type claims: the cut drops geometry in another type's cubes or
in the core's.
"""

import functools
import math
import sys
from pathlib import Path

import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
from base_pipeline import BACKWARD, CELL, FORWARD, SIDES, BaseBuild, run_main  # noqa: E402
from cel_preview import render_preview  # noqa: E402
from modelling import (bm_box, bm_cylinder, bm_lathe, bm_oriented_box, bm_pipe, bm_prism, bm_sweep,  # noqa: E402
                       bm_tube, bolt_heads, box, coil_over, number)
from occupancy_tools import occupy  # noqa: E402
from wheel_linkage import (CARRIER_FACE, CARRIER_RADIUS, LINK_END, LINK_SPREAD, REAR_LINK_SPREAD,  # noqa: E402
                           TIE_ROD_DZ, carrier_face, carrier_profile, link, mirrored_cell, wheel_occupancy)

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
# The front wings: a low cycle wing over each front wheel, fixed to the hood
# on stays. Seen from the side, round WING_CENTRE (z, y), its underside is the
# convex hull of the front keep-clear across the wing's width, grown by
# WING_GAP, so it clears the tyre at every steering angle and at full travel;
# it runs from WING_ARC[0] degrees behind the hub (from +z towards +y) round to
# WING_ARC[1] in front. Its band spans x WING_X, WING_T thick, with a raised
# steel rim along its outer edge out to WING_RIM, where the hanger seats.
WING_CENTRE = (-1.5, 0.6)
WING_GAP = 0.025
WING_ARC = (42.0, 128.0)
WING_X = (0.62, 1.1)
# The drawn band is narrower than the keep-clear hull it is measured on: it spans
# WING_BAND, and arms in its plane carry it to the stays.
WING_BAND = (0.8, 1.1)
# Two side flaps hang from the rim, over the tyre's flank, either side of the
# hanger's seat: their arcs in degrees, how far out they stand and how far they drop.
WING_FLAPS = ((46.0, 72.0), (98.0, 124.0))
WING_FLAP_X = (1.126, 1.152)
WING_FLAP_DROP = 0.1
# The band's rise at its inboard edge (see wing_lift).
WING_CROWN = 0.11
WING_BAND_XS = (0.8, 0.86, 0.92, 0.98, 1.04, 1.1)
WING_RIM = 1.13
WING_T = 0.028
# Where the hanger seats on each wing's rim, in degrees round WING_CENTRE: over
# the hub, in the cube (x, 2, -3) above the wheel's.
WING_HANGER = 85.0
# The side exhausts: a pipe out of each flank of the hood's waist behind the
# front wheel, bending down to run back low along the sill under the helm's
# wall and out at an angle ahead of the rear wheel. Its path's corners, |x|,
# y and z, rounded; its radius. It stays under the helm's side cell (y 0.5)
# beside the core and ahead of the rear wheels' cubes.
EXHAUST_PATH = ((0.55, 0.62, -0.76), (0.69, 0.62, -0.76), (0.75, 0.52, -0.7), (0.76, 0.42, -0.62),
                (0.76, 0.4, -0.5), (0.76, 0.4, 0.24), (0.81, 0.39, 0.46))
EXHAUST_RADIUS = 0.055
# The supercharger on the hood's back: its front and back z and its case's
# half-width.
BLOWER_Z = (-0.97, -0.65)
BLOWER_HALF = 0.15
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


def chamfered(w, h, c):
    """A rectangle outline w wide and h tall, standing on its bottom middle,
    its top corners cut back by c: from its bottom left corner round."""
    s = w / 2
    return [(-s, 0.0), (s, 0.0), (s, h - c), (s - c, h), (-s + c, h), (-s, h - c)]


def spike(bm, base, tip, radius):
    """A cone from its round base to a blunt tip."""
    return bm_tube(bm, tuple(base), tuple(tip), radius, segments=8, radius_end=radius * 0.12)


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


# --- The wings' outline -----------------------------------------------------------

def keep_clear_reach(volumes, origin, direction):
    """How far along the ray from origin in direction (a unit vector) the
    cylinders (centre, axis, radius, half length) reach: the farthest distance
    at which it is inside one of them, or 0."""
    origin, far = Vector(origin), 0.0
    for centre, axis, radius, half in volumes:
        w, a = origin - Vector(centre), Vector(axis)
        wa, da = w.dot(a), direction.dot(a)
        if abs(da) < 1e-9:
            if abs(wa) > half:
                continue
            lo, hi = -math.inf, math.inf
        else:
            lo, hi = sorted(((-half - wa) / da, (half - wa) / da))
        q0, q1 = w - a * wa, direction - a * da
        qa, qb, qc = q1.dot(q1), 2 * q0.dot(q1), q0.dot(q0) - radius * radius
        if qa < 1e-9:
            if qc > 0:
                continue
        else:
            disc = qb * qb - 4 * qa * qc
            if disc < 0:
                continue
            root = math.sqrt(disc)
            lo, hi = max(lo, (-qb - root) / (2 * qa)), min(hi, (-qb + root) / (2 * qa))
        if lo <= hi:
            far = max(far, hi)
    return far


def convex_hull(points):
    """The convex hull of 2D points, counter-clockwise."""
    pts = sorted(set(points))

    def turn(o, a, c):
        return (a[0] - o[0]) * (c[1] - o[1]) - (a[1] - o[1]) * (c[0] - o[0])
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and turn(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and turn(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def radial_reach(polygon, centre, angle):
    """How far from centre (z, y), at angle degrees from +z towards +y, a
    polygon round it reaches."""
    dz, dy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    far = 0.0
    for (z0, y0), (z1, y1) in zip(polygon, polygon[1:] + polygon[:1]):
        ez, ey = z1 - z0, y1 - y0
        det = ey * dz - ez * dy
        if abs(det) < 1e-12:
            continue
        rz, ry = z0 - centre[0], y0 - centre[1]
        t, u = (ey * rz - ez * ry) / det, (dy * rz - dz * ry) / det
        if -1e-9 <= u <= 1 + 1e-9:
            far = max(far, t)
    return far


@functools.lru_cache(maxsize=None)
def wing_hull():
    """The front keep-clear's outline seen from the side across the left
    wing's width, round WING_CENTRE every 2 degrees over the top, and its
    convex hull."""
    volumes = [volume[1:] for volume in front_keep_clear()]
    cz, cy = WING_CENTRE
    points = [(cz, cy - 0.3)]
    for step in range(91):
        angle = math.radians(2 * step)
        direction = Vector((0.0, math.sin(angle), math.cos(angle)))
        reach = max(keep_clear_reach(volumes, (-(WING_X[0] + (WING_RIM - WING_X[0]) * k / 14), cy, cz), direction)
                    for k in range(15))
        points.append((cz + reach * math.cos(angle), cy + reach * math.sin(angle)))
    return tuple(convex_hull(points))


def wing_underside(angle):
    """The front wings' underside: its distance from WING_CENTRE at angle
    degrees, the keep-clear's hull grown by WING_GAP."""
    return radial_reach(list(wing_hull()), WING_CENTRE, angle) + WING_GAP


@functools.lru_cache(maxsize=None)
def flap_bottom(angle):
    """How far from WING_CENTRE at angle degrees a side flap may hang: the
    most the front keep-clear reaches across the flap's width (it swells past
    the rim when the wheel steers), grown by WING_GAP, but no further down
    than WING_FLAP_DROP under the wing's underside."""
    volumes = [volume[1:] for volume in front_keep_clear()]
    cz, cy = WING_CENTRE
    a = math.radians(angle)
    direction = Vector((0.0, math.sin(a), math.cos(a)))
    reach = max(keep_clear_reach(volumes, (-(WING_FLAP_X[0] + (WING_FLAP_X[1] - WING_FLAP_X[0]) * k / 4), cy, cz),
                                 direction) for k in range(5))
    return max(reach + WING_GAP, wing_underside(angle) - WING_FLAP_DROP)


def wing_lift(x):
    """How far the wing's band stands above its underside at x: nothing at the
    outer rim, rising towards the inboard edge, so that it sheds off the
    wheel's top like a fender instead of lying flat across it."""
    t = max(0.0, (WING_BAND[1] - x) / (WING_BAND[1] - WING_BAND[0]))
    return WING_CROWN * t ** 1.6


def wing_point(x, angle, rho):
    """The Godot point at x, rho from WING_CENTRE at angle degrees."""
    a = math.radians(angle)
    return (x, WING_CENTRE[1] + rho * math.sin(a), WING_CENTRE[0] + rho * math.cos(a))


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
    s.occupancy(wheel, wheel_occupancy(cx + out * W, cy, cz, R), "wheel")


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
    build_hood_patches(s)
    build_ram(s)
    build_blower(s)
    build_front_suspension(s)
    build_wings(s)
    build_exhausts(s)
    build_floor(s)
    build_chassis_detail(s)
    build_hood_shingles(s)
    proxy_chassis(s)


def build_hood(s):
    """The long coffin hood from the prow to the helm, its riveted ribs and
    side rivets, the number 03 on each flank over the exhaust and the front
    plate with the front port."""
    zs = spaced(PROW_Z, HOOD_BACK, 52, extra=(-2.12, -1.1, -1.0, -0.93))
    bm = bmesh.new()
    bm_sweep(bm, [[(x, y, z) for x, y in mirrored(hood_section(z))] for z in zs])
    s.part(CHASSIS, "hood", bm, "paint", bevel=0.01)
    # Ribs across the hood, kept off the front wheels' sweeps at full lock;
    # behind the supercharger ribs over its top only, clear of the numbers.
    ribs, heads = bmesh.new(), bmesh.new()
    for zc in (-2.05, -1.62, -1.38, -0.4, -0.14):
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
    number(marks, "03", (-inset, 0.52, -0.56), (0, 0, 1), (0, 1, 0), (-1, 0, 0), 0.14, 0.26, depth=0.019, gap=0.04)
    number(marks, "03", (inset, 0.52, -0.24), (0, 0, -1), (0, 1, 0), (1, 0, 0), 0.14, 0.26, depth=0.019, gap=0.04)
    s.part(CHASSIS, "numbers", marks, "marking")
    # The front plate on the prow, chamfered at its top corners, carries the
    # front port.
    shield = [(-0.3, 0.4), (0.3, 0.4), (0.3, 0.7), (0.2, 0.8), (-0.2, 0.8), (-0.3, 0.7)]
    s.part(CHASSIS, "prow_plate", bm_prism(shield, "z", PROW_Z - 0.04, PROW_Z + 0.01), "panel", bevel=0.008)
    heads = bmesh.new()
    bolt_heads(heads, [(x, y, PROW_Z - 0.044) for x in (-0.26, 0.26) for y in (0.44, 0.68)], "z", radius=0.016)
    s.part(CHASSIS, "prow_plate_bolts", heads, "steel")


def shoulder(z, t):
    """The point t of the way up the hood's right shoulder at z, from its outer
    edge to its inner one, and the shoulder's outward normal, both in (x, y)."""
    section = hood_section(z)
    (xa, ya), (xb, yb) = section[3], section[4]
    return Vector((xa + (xb - xa) * t, ya + (yb - ya) * t)), Vector((yb - ya, xa - xb)).normalized()


def offset_line(line, d):
    """A 2D polyline moved d to its left, each vertex along the mean of its
    segments' normals."""
    normals = [Vector((y0 - y1, x1 - x0)).normalized() for (x0, y0), (x1, y1) in zip(line, line[1:])]
    moved = []
    for i, p in enumerate(line):
        n = sum((normals[j] for j in (i - 1, i) if 0 <= j < len(normals)), Vector((0.0, 0.0))).normalized()
        moved.append(Vector(p) + n * d)
    return moved


# The scrap plates welded on the hood's shoulders: (side, z from and to, how
# far up the shoulder from and to, how much the plate's edges slant along it,
# its slot).
HOOD_PATCHES = ((1, -1.95, -1.7, 0.12, 0.7, 0.12, "steel"), (-1, -1.32, -1.12, 0.2, 0.85, -0.1, "panel"),
                (-1, -0.56, -0.3, 0.08, 0.55, 0.08, "steel"), (1, -0.88, -0.64, 0.1, 0.5, -0.06, "panel"))


def build_hood_patches(s):
    """Scrap plates welded onto the hood in patches of mismatched colour: a cap
    bent over its nose and plates on its shoulders, a rivet at each corner."""
    plates = {"steel": bmesh.new(), "panel": bmesh.new()}
    heads = bmesh.new()
    stations = []
    for z in spaced(-2.24, -2.1, 4):
        top = hood_section(z)[3:]
        line = [(-x, y) for x, y in top] + list(reversed(top))
        inner, outer = offset_line(line, 0.003), offset_line(line, 0.016)
        stations.append([(p.x, p.y, z) for p in inner + list(reversed(outer))])
    bm_sweep(plates["steel"], stations)
    for side in SIDES:
        p, n = shoulder(-2.12, 0.5)
        rivets(heads, [(side * (p.x + n.x * 0.016), p.y + n.y * 0.016, -2.12)], (side * n.x, n.y, 0), r=0.014)
    rivets(heads, [(x, hood_top(-2.12) + 0.016, -2.12) for x in (-0.1, 0.1)], (0, 1, 0), r=0.014)
    for side, z0, z1, t0, t1, skew, slot in HOOD_PATCHES:
        stations = []
        for i in range(4):
            z, lean = z0 + (z1 - z0) * i / 3, skew * i / 3
            (pa, n), (pc, _) = shoulder(z, t0 + lean), shoulder(z, t1 + lean)
            loop = [pa + n * 0.003, pc + n * 0.003, pc + n * 0.016, pa + n * 0.016]
            stations.append([(side * q.x, q.y, z) for q in loop])
        bm_sweep(plates[slot], stations)
        for z, lean in ((z0 + 0.03, 0.01 * skew), (z1 - 0.03, 0.99 * skew)):
            for t in (t0 + 0.05, t1 - 0.05):
                p, n = shoulder(z, t + lean)
                q = p + n * 0.016
                rivets(heads, [(side * q.x, q.y, z)], (side * n.x, n.y, 0), r=0.012, h=0.012)
    s.part(CHASSIS, "hood_patches", plates["steel"], "steel", bevel=0.003)
    s.part(CHASSIS, "hood_patches_tan", plates["panel"], "panel", bevel=0.003)
    s.part(CHASSIS, "hood_patch_rivets", heads, "steel")


def build_ram(s):
    """A chisel ram across the prow under the front plate, spiked along its
    lower edge and hazard-striped over its slope, and a bull bar from it round
    the front plate, spiked, braced back onto the hood's nose and carrying two
    driving lamps. The front port's axis passes clear between the ram and the
    bar's top."""
    back, front_low, front_high, low, high = -2.2, -2.4, -2.33, 0.24, 0.415
    ram = bm_prism([(-0.5, back), (0.5, back), (0.52, front_low), (-0.52, front_low)], "y", low, high,
                   top_points=[(-0.5, back), (0.5, back), (0.5, front_high), (-0.5, front_high)])
    s.part(CHASSIS, "ram", ram, "steel", bevel=0.006)
    slope = Vector((0.0, high - low, front_high - front_low)).normalized()
    normal = Vector((0.0, slope.z, -slope.y))
    spikes = bmesh.new()
    for x in (-0.4, -0.14, 0.14, 0.4):
        face = front_low + (0.27 - low) / (high - low) * (front_high - front_low)
        spike(spikes, (x, 0.27, face + 0.012), (x, 0.27, -2.49), 0.026)
    yellow, dark = bmesh.new(), bmesh.new()
    start = Vector((-0.44, 0.3, front_low + (0.3 - low) / (high - low) * (front_high - front_low)))
    hazard(yellow, dark, start - normal * 0.003, (1, 0, 0), slope, normal, 0.88, 0.1, stripe=0.05, depth=0.012)
    s.part(CHASSIS, "ram_hazard", yellow, "accent")
    s.part(CHASSIS, "ram_hazard_bars", dark, "track")
    bar, housings, lenses = bmesh.new(), bmesh.new(), bmesh.new()
    top, bar_z = 0.9, -2.3
    bm_pipe(bar, [(-0.46, 0.4, -2.31), (-0.46, top, bar_z), (0.46, top, bar_z), (0.46, 0.4, -2.31)], 0.026,
            bend=0.1)
    for side in SIDES:
        bm_tube(bar, (side * 0.44, top, bar_z), (side * 0.27, 0.625, -2.17), 0.02, segments=10)
        spike(spikes, (side * 0.2, top, bar_z - 0.012), (side * 0.2, top + 0.02, bar_z - 0.15), 0.024)
        spike(spikes, (side * 0.46, 0.66, bar_z - 0.02), (side * 0.48, 0.66, -2.47), 0.024)
        lamp = Vector((side * 0.34, top + 0.08, bar_z))
        bm_tube(housings, tuple(lamp + Vector((0.0, 0.0, 0.05))), tuple(lamp - Vector((0.0, 0.0, 0.05))), 0.06,
                segments=12)
        bm_tube(lenses, tuple(lamp - Vector((0.0, 0.0, 0.046))), tuple(lamp - Vector((0.0, 0.0, 0.062))), 0.048,
                segments=12)
    s.part(CHASSIS, "ram_spikes", spikes, "steel", solid=False)
    s.part(CHASSIS, "bull_bar", bar, "steel", solid=False)
    s.part(CHASSIS, "bull_bar_lamp_housings", housings, "track", solid=False)
    s.part(CHASSIS, "bull_bar_lamps", lenses, "lamp", solid=False)


def build_blower(s):
    """A supercharger breaking through the hood's back, laid along its slope: a
    riveted base plate, the finned rotor case with a drive pulley on its
    front, and an intake scoop on top, its mouth facing forward behind a
    grille."""
    (z0, z1), half = BLOWER_Z, BLOWER_HALF
    origin, end = Vector((0.0, hood_top(z0), z0)), Vector((0.0, hood_top(z1), z1))
    along = (end - origin).normalized()
    up = Vector((0.0, along.z, -along.y))
    length = (end - origin).length
    x_axis = (1, 0, 0)

    def at(x, t, l):
        return origin + Vector((x, 0.0, 0.0)) + up * t + along * l
    base, case, ribs, scoop, mouth, grille, pulley, heads = (bmesh.new() for _ in range(8))
    plate(base, [(-half - 0.04, -0.06), (half + 0.04, -0.06), (half + 0.04, 0.03), (-half - 0.04, 0.03)],
          at(0, 0, -0.01), x_axis, up, along, length + 0.02)
    plate(case, [(x, t + 0.02) for x, t in chamfered(2 * half, 0.16, 0.045)], at(0, 0, 0.02), x_axis, up, along,
          length - 0.04)
    for l in (0.07, 0.13, 0.19, 0.25):
        plate(ribs, [(x, t + 0.012) for x, t in chamfered(2 * half + 0.016, 0.176, 0.05)], at(0, 0, l), x_axis, up,
              along, 0.014)
    bm_tube(pulley, tuple(at(0, 0.11, 0.025)), tuple(at(0, 0.11, -0.022)), 0.065, segments=16)
    plate(scoop, [(0.01, 0.17), (0.27, 0.17), (0.27, 0.215), (0.01, 0.285)], at(-0.13, 0, 0), along, up, x_axis, 0.26)
    plate(mouth, [(-0.105, 0.19), (0.105, 0.19), (0.105, 0.268), (-0.105, 0.268)], at(0, 0, 0.004), x_axis, up,
          along, 0.008)
    for x in (-0.035, 0.035):
        plate(grille, [(x - 0.008, 0.185), (x + 0.008, 0.185), (x + 0.008, 0.273), (x - 0.008, 0.273)],
              at(0, 0, -0.004), x_axis, up, along, 0.01)
    rivets(heads, [tuple(at(x, 0.03, l)) for x in (-half - 0.02, half + 0.02) for l in (0.02, length - 0.02)], up,
           r=0.014)
    s.part(CHASSIS, "blower_base", base, "steel", bevel=0.004)
    s.part(CHASSIS, "blower_case", case, "steel", bevel=0.008)
    s.part(CHASSIS, "blower_ribs", ribs, "track", bevel=0.003)
    s.part(CHASSIS, "blower_pulley", pulley, "track")
    s.part(CHASSIS, "blower_scoop", scoop, "paint", bevel=0.006)
    s.part(CHASSIS, "blower_mouth", mouth, "track")
    s.part(CHASSIS, "blower_grille", grille, "steel")
    s.part(CHASSIS, "blower_rivets", heads, "steel")


def build_front_suspension(s):
    """Double wishbones and a coil-over for each front wheel, from the hood to
    the wheel's carrier, and the tie rods from the rack in the hood to the
    carrier, ahead of the hub. Each coil-over stands on the lower arm's front
    tube; its top bracket sits on a tower plate on the hood's shoulder, ahead
    of the spring."""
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
        box(brackets, p(0.29, 0.955, foot[2] - 0.095), p(0.37, 1.0, foot[2] + 0.05))
        box(brackets, p(0.285, 0.64, foot[2] - 0.095), p(0.32, 0.96, foot[2] - 0.06))
        link(rods, p(0.27, hub[1], -0.2), side, hub[1], z + TIE_ROD_DZ, 0.014, 0.02)
        bm_cylinder(p(0.29, hub[1], -0.2), "x", 0.03, 0.05, segments=10, bm=rods)
    s.part(CHASSIS, "front_arms", arms, "steel", solid=False)
    s.part(CHASSIS, "front_brackets", brackets, "steel")
    s.part(CHASSIS, "front_tie_rods", rods, "steel", solid=False)
    s.part(CHASSIS, "front_dampers", damper_parts[0], "track", solid=False)
    s.part(CHASSIS, "front_damper_shafts", damper_parts[1], "steel", solid=False)
    s.part(CHASSIS, "front_springs", damper_parts[2], "accent", solid=False)


def build_wings(s):
    """A low cycle wing over each front wheel: a band round the front
    keep-clear from behind the hub over to the front (wing_underside), a raised
    steel rim along its outer edge, riveted off the hanger's seat, and a scrap
    plate welded over its front crown. Each wing stands on two stays: a
    bracket from the hood's waist under its back end and a strut from the
    hood's nose under its front end, both outside the tyre's sweep."""
    angles = spaced(WING_ARC[0], WING_ARC[1], 36, extra=(WING_HANGER,))
    bands, rims, plates, heads = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    stays, feet, bolts, arms, flaps = (bmesh.new() for _ in range(5))
    rim_top = WING_T + 0.022
    for side in SIDES:
        band, rim = [], []
        for a in angles:
            r = wing_underside(a)
            band.append([wing_point(side * x, a, r + wing_lift(x) + t) for t in (0.0, WING_T)
                         for x in (WING_BAND_XS if t == 0.0 else reversed(WING_BAND_XS))])
            rim.append([wing_point(side * x, a, rho) for x, rho in
                        ((WING_X[1] - 0.004, r - 0.004), (WING_RIM, r - 0.004), (WING_RIM, r + rim_top),
                         (WING_X[1] - 0.004, r + rim_top))])
        bm_sweep(bands, band)
        bm_sweep(rims, rim)
        for a0, a1 in WING_FLAPS:
            bm_sweep(flaps, [[wing_point(side * x, a, rho) for x, rho in
                              ((WING_FLAP_X[0], wing_underside(a) + rim_top - 0.004),
                               (WING_FLAP_X[1], wing_underside(a) + rim_top - 0.004),
                               (WING_FLAP_X[1], flap_bottom(a)),
                               (WING_FLAP_X[0], flap_bottom(a)))]
                             for a in spaced(a0, a1, 7)])
        for a in (48, 60, 110, 122):
            rivets(heads, [wing_point(side * WING_RIM, a, wing_underside(a) + (rim_top - 0.004) / 2)], (side, 0, 0),
                   r=0.014)
        bm_sweep(plates, [[wing_point(side * x, a, wing_underside(a) + WING_T + wing_lift(x) + d) for x, d in
                           ((0.86, 0.003), (1.04, 0.003), (1.04, 0.015), (0.86, 0.015))] for a in spaced(98, 124, 7)])
        for a in (101, 121):
            normal = (0.0, math.sin(math.radians(a)), math.cos(math.radians(a)))
            rivets(heads, [wing_point(side * x, a, wing_underside(a) + WING_T + wing_lift(x) + 0.015) for x in (0.89, 1.01)], normal,
                   r=0.012, h=0.01)
        # The back stay: a bracket from the hood's waist flank in under the
        # wing's back end.
        _, y, z = wing_point(0.0, WING_ARC[0] + 2.0, wing_underside(WING_ARC[0] + 2.0))
        box(stays, (side * (WAIST - 0.003), y - 0.05, z - 0.025), (side * (WING_X[0] + 0.045), y + 0.012, z + 0.025))
        # An arm in the band's plane at each stay carries the narrower band in
        # to it.
        for a in (WING_ARC[0] + 2.0, WING_ARC[1] - 3.0):
            bm_sweep(arms, [[wing_point(side * x, b, rho) for x, rho in
                             ((WING_X[0], wing_underside(b)), (WING_BAND[0] + 0.01, wing_underside(b) + wing_lift(WING_BAND[0])),
                              (WING_BAND[0] + 0.01, wing_underside(b) + wing_lift(WING_BAND[0]) + WING_T),
                              (WING_X[0], wing_underside(b) + WING_T))]
                            for b in (a - 2.5, a + 2.5)])
        # The front stay: a strut from a bolted foot on the hood's nose flank
        # up under the wing's front end.
        a = WING_ARC[1] - 3.0
        bm_tube(stays, (side * 0.3, 0.52, -2.13), wing_point(side * (WING_X[0] + 0.04), a, wing_underside(a) + 0.01),
                0.022, segments=10)
        box(feet, (side * 0.312, 0.47, -2.17), (side * 0.336, 0.57, -2.09))
        bolt_heads(bolts, [(side * 0.338, y, z) for y in (0.49, 0.55) for z in (-2.155, -2.105)], "x", radius=0.012)
    s.part(CHASSIS, "wings", bands, "panel", bevel=0.006)
    s.part(CHASSIS, "wing_flaps", flaps, "panel", bevel=0.003)
    s.part(CHASSIS, "wing_arms", arms, "steel", bevel=0.003)
    s.part(CHASSIS, "wing_rims", rims, "steel", bevel=0.004)
    s.part(CHASSIS, "wing_plates", plates, "steel", bevel=0.003)
    s.part(CHASSIS, "wing_rivets", heads, "steel")
    s.part(CHASSIS, "stays", stays, "steel")
    s.part(CHASSIS, "stay_feet", feet, "steel", bevel=0.003)
    s.part(CHASSIS, "stay_bolts", bolts, "steel")


def build_exhausts(s):
    """A short side exhaust on each flank: out of the hood's waist behind the
    front wheel, down and back low along the sill under the helm's wall and
    angled out at its tip ahead of the rear wheel, with a flared tip, a
    perforated heat shield over its run and two clamps on brackets to the
    hood's and the floor's edges."""
    pipes, tips, bores, shields, holes, clamps = (bmesh.new() for _ in range(6))
    for side in SIDES:
        path = [(side * x, y, z) for x, y, z in EXHAUST_PATH]
        bm_pipe(pipes, path, EXHAUST_RADIUS, segments=12, bend=0.08)
        end, before = Vector(path[-1]), Vector(path[-2])
        out = (end - before).normalized()
        bm_tube(tips, tuple(end - out * 0.05), tuple(end + out * 0.006), EXHAUST_RADIUS + 0.006, segments=12,
                radius_end=EXHAUST_RADIUS + 0.014)
        bm_tube(bores, tuple(end + out * 0.004), tuple(end + out * 0.009), EXHAUST_RADIUS - 0.012, segments=12)
        cx, cy = side * EXHAUST_PATH[4][0], EXHAUST_PATH[4][1]
        arc = [-20.0 + 140.0 * k / 8 for k in range(9)]
        outer = [(cx + side * 0.066 * math.cos(math.radians(t)), cy + 0.066 * math.sin(math.radians(t))) for t in arc]
        inner = [(cx + side * 0.058 * math.cos(math.radians(t)), cy + 0.058 * math.sin(math.radians(t)))
                 for t in reversed(arc)]
        bm_prism(outer + inner, "z", -0.4, 0.1, bm=shields)
        for z in (-0.32, -0.2, -0.08, 0.04):
            for t in (35.0, 75.0):
                d = Vector((side * math.cos(math.radians(t)), math.sin(math.radians(t)), 0.0))
                c = Vector((cx, cy, z))
                bm_tube(holes, tuple(c + d * 0.062), tuple(c + d * 0.069), 0.011, segments=8)
        for z in (-0.46, 0.18):
            bm_tube(clamps, (cx, cy, z - 0.015), (cx, cy, z + 0.015), EXHAUST_RADIUS + 0.01, segments=12)
            box(clamps, (side * 0.49, 0.335, z - 0.02), (cx, 0.365, z + 0.02))
    s.part(CHASSIS, "exhausts", pipes, "steel", solid=False)
    s.part(CHASSIS, "exhaust_tips", tips, "steel", solid=False)
    s.part(CHASSIS, "exhaust_bores", bores, "track", solid=False)
    s.part(CHASSIS, "exhaust_shields", shields, "panel")
    s.part(CHASSIS, "exhaust_shield_holes", holes, "track")
    s.part(CHASSIS, "exhaust_clamps", clamps, "steel")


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
    core, the cubes over each front wheel's that its wing's crown crosses and
    the two cubes behind each front wheel on the hood's waist, where the wing's
    back stay and the exhaust leave it. The wings' ends, the ram, the
    supercharger and the exhausts' runs reach into cells no type claims."""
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
    under the shell, each with the side port and a riveted, bolted-on armour
    hatch behind it, and vent slots in the shell's flank over them. The walls
    and all on them stay inboard of the rear tyre's keep-clear (|x| 0.65)."""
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
        plate(frames, chamfered(0.42, 0.44, 0.08), (side * (WALL_X - 0.003), 0.53, hatch_z), along, (0, 1, 0),
              (side, 0, 0), 0.015)
        plate(hatches, chamfered(0.34, 0.38, 0.065), (side * (WALL_X + 0.008), 0.555, hatch_z), along, (0, 1, 0),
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
    # Vent slots in the shell's flank, over the eave, ahead of the rear guards'
    # front ends.
    vents = bmesh.new()
    for side in SIDES:
        for y in (1.12, 1.175, 1.23):
            plate(vents, chamfered(0.3, 0.032, 0.012), (side * (WALL_X - 0.004), y, 0.43), (0, 0, 1), (0, 1, 0),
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
    build_visor_cage(s)
    build_helm_hoops(s)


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


# The rear guards: their underside round the hub at GUARD_RADIUS, as close
# over the tyre's keep-clear (0.86) as the rear wheel's cubes let it, for over
# their length (dz +-0.5) it must stay above them (y 1.5):
# sqrt(GUARD_RADIUS ** 2 - 0.25) > 0.75. Each is GUARD_T thick, reaches
# GUARD_REACH ahead of and behind the hub and spans x GUARD_X.
GUARD_RADIUS = 0.905
GUARD_T = 0.045
GUARD_REACH = 0.56
GUARD_X = (0.84, 1.27)


def guard_inner(dz):
    """The rear guards' underside, round the hub at GUARD_RADIUS, dz along z
    from it."""
    return REAR["hub"][1] + math.sqrt(GUARD_RADIUS ** 2 - dz * dz)


def build_engine(s):
    build_tub(s)
    build_rear_suspension(s)
    build_guards(s)
    build_tail(s)
    build_engine_detail(s)
    proxy_engine(s)


def build_tub(s):
    """The tub behind the core, between the rear wheels' back halves: a bulkhead
    closing the core's back, the tub narrow between the rear wheels' linkage
    and wide over it, its deck under the helm's tail, and behind the tail a
    riveted deck hatch with louvres."""
    s.part(ENGINE, "bulkhead", box(bmesh.new(), (-0.495, 0.3, 1.503), (0.495, DECK_Y, 1.55)), "panel", bevel=0.006)
    bm = bmesh.new()
    bm_sweep(bm, [[(x, y, z) for x, y in mirrored(tub_section(z))] for z in spaced(1.54, TUB_BACK, 14)])
    s.part(ENGINE, "tub", bm, "paint", bevel=0.01)
    hatch, louvres, heads = bmesh.new(), bmesh.new(), bmesh.new()
    box(hatch, (-0.17, DECK_Y - 0.01, TAIL_END + 0.025), (0.17, DECK_Y + 0.02, 1.99))
    for x in (-0.085, 0.085):
        plate(louvres, chamfered(0.09, 0.15, 0.025), (x, DECK_Y + 0.016, 1.96), (1, 0, 0), (0, 0, -1), (0, 1, 0),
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
    """A slim riveted guard over each rear wheel, crowned over the hub and
    falling a little ahead of and behind the tyre, on a web from the tub's
    deck edge strapped to the deck, with a steel lip along its outer edge and a
    scrap plate welded on its back half."""
    hub_z = REAR["hub"][2]
    dzs = spaced(-GUARD_REACH, GUARD_REACH, 25, extra=(-0.5, 0.5))
    profile = [(hub_z + dz, guard_inner(dz) + GUARD_T) for dz in dzs]
    profile += [(hub_z + dz, guard_inner(dz)) for dz in reversed(dzs)]
    inner_dzs = [dz for dz in dzs if abs(dz) <= 0.48]
    inner_dzs = [-0.48] + [dz for dz in inner_dzs if abs(dz) < 0.48] + [0.48]
    inboard = [(hub_z + dz, guard_inner(dz) + 0.012) for dz in inner_dzs]
    inboard += [(hub_z + dz, max(CORE_TOP, guard_inner(dz))) for dz in reversed(inner_dzs)]
    web = [(hub_z - 0.48, CORE_TOP), (hub_z + 0.48, CORE_TOP)]
    web += [(hub_z + dz, guard_inner(dz) + 0.01) for dz in reversed(inner_dzs)]
    guards, webs, heads, lips, plates, straps = (bmesh.new() for _ in range(6))
    for side in SIDES:
        xs = sorted((side * GUARD_X[0], side * GUARD_X[1]))
        bm_prism(profile, "x", xs[0], xs[1], bm=guards)
        xs = sorted((side * CORE_SIDE, side * (GUARD_X[0] + 0.005)))
        bm_prism(inboard, "x", xs[0], xs[1], bm=guards)
        xs = sorted((side * (CORE_SIDE + 0.004), side * 0.532))
        bm_prism(web, "x", xs[0], xs[1], bm=webs)
        # Rivets along the outer face, off the hanger's seat over the hub.
        for k in range(9):
            dz = -0.5 + 1.0 * k / 8
            if abs(dz - 0.05) < 0.08:
                continue
            rivets(heads, [(side * (GUARD_X[1] + 0.004), guard_inner(dz) + 0.022, hub_z + dz)], (side, 0, 0), r=0.012)
        # A raised lip along the outer edge, standing proud of the outer face.
        lip = [(hub_z + dz, guard_inner(dz) + GUARD_T + 0.014) for dz in dzs]
        lip += [(hub_z + dz, guard_inner(dz) + GUARD_T - 0.012) for dz in reversed(dzs)]
        xs = sorted((side * (GUARD_X[1] - 0.06), side * (GUARD_X[1] + 0.004)))
        bm_prism(lip, "x", xs[0], xs[1], bm=lips)
        # A scrap plate welded over the back half of the crown.
        stations = []
        for dz in spaced(0.12, 0.42, 6):
            r = math.hypot(guard_inner(dz) - REAR["hub"][1], dz)
            out = Vector((0.0, (guard_inner(dz) - REAR["hub"][1]) / r, dz / r))
            base = Vector((0.0, guard_inner(dz) + GUARD_T, hub_z + dz))
            stations.append([tuple(base + Vector((side * x, 0.0, 0.0)) + out * d) for x, d in
                             ((0.92, 0.003), (1.2, 0.003), (1.2, 0.015), (0.92, 0.015))])
        bm_sweep(plates, stations)
        for dz in (0.15, 0.39):
            r = math.hypot(guard_inner(dz) - REAR["hub"][1], dz)
            out = Vector((0.0, (guard_inner(dz) - REAR["hub"][1]) / r, dz / r))
            base = Vector((0.0, guard_inner(dz) + GUARD_T, hub_z + dz)) + out * 0.015
            rivets(heads, [tuple(base + Vector((side * x, 0.0, 0.0))) for x in (0.95, 1.17)], tuple(out), r=0.012,
                   h=0.01)
        # Two bolted straps from the tub's deck, behind the helm's tail, onto
        # the web, stepping up over the rear wheel's cubes (y 1.5) at |x| 0.5.
        for dz in (0.32, 0.44):
            zc = hub_z + dz
            box(straps, (side * 0.36, DECK_Y - 0.007, zc - 0.03), (side * 0.498, DECK_Y + 0.02, zc + 0.03))
            box(straps, (side * 0.495, 1.503, zc - 0.03), (side * 0.53, DECK_Y + 0.02, zc + 0.03))
            rivets(heads, [(side * x, DECK_Y + 0.02, zc) for x in (0.4, 0.47)], (0, 1, 0), r=0.012)
    s.part(ENGINE, "guards", guards, "panel", bevel=0.006)
    s.part(ENGINE, "guard_straps", straps, "steel", bevel=0.003)
    s.part(ENGINE, "guard_webs", webs, "paint", bevel=0.004)
    s.part(ENGINE, "guard_lips", lips, "steel", bevel=0.003)
    s.part(ENGINE, "guard_plates", plates, "paint", bevel=0.003)
    s.part(ENGINE, "guard_rivets", heads, "steel")


def build_tail(s):
    """The tail plate across the back, hazard-striped, with a tow chain hanging
    between two hooks and a short spike at each side, and tail lamps
    on the tub's back corners."""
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
    spikes = bmesh.new()
    for x in (-0.59, 0.59):
        spike(spikes, (x, 0.59, TUB_BACK + 0.05), (x, 0.59, TUB_BACK + 0.15), 0.026)
    s.part(ENGINE, "tail_spikes", spikes, "steel", solid=False)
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


# --- The detail pass (docs/scrap-arena/detail-target.md) -------------------------------
# Every added part is not solid: skin never rests on it, so the skin anchors
# stay where they were, and each is named to fall in an occupancy group.

def hood_surface_y(x, z):
    """The hood's top surface height at |x| and z, over its shoulder and ridge."""
    top = hood_section(z)[3:]
    x = abs(x)
    for (x0, y0), (x1, y1) in zip(top, top[1:]):
        if min(x0, x1) - 1e-9 <= x <= max(x0, x1) + 1e-9 and x0 != x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return top[-1][1]


def build_chassis_detail(s):
    """Two bell-mouthed intake stacks ahead of the supercharger, with a cable
    harness down each shoulder of the hood, spikes along each wing and a wire
    cage round each driving lamp."""
    stacks, cables, wing_spikes, cages = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    for side in SIDES:
        x, z = side * 0.17, -1.27
        base = Vector((x, hood_surface_y(x, z) - 0.02, z))
        bm_tube(stacks, tuple(base), tuple(base + Vector((0.0, 0.17, 0.04))), 0.04, segments=12, radius_end=0.068)
        bm_tube(stacks, tuple(base + Vector((0.0, 0.1, 0.024))), tuple(base + Vector((0.0, 0.115, 0.028))), 0.052,
                segments=12)
        # Two cables from the stack's foot, along the shoulder to the nose flank.
        for fraction, dz in ((0.55, 0.0), (0.8, -0.05)):
            points = []
            for zz in (-1.3, -1.55, -1.85, -2.08):
                px = side * hood_x(zz + dz) * fraction
                points.append((px, hood_surface_y(px, zz + dz) + 0.008, zz + dz))
            bm_pipe(cables, points, 0.02, segments=6, bend=0.1)
        # Spikes along the wing's top, off the hanger's seat over the hub.
        for a in (48, 60, 70, 101, 112, 122):
            r = wing_underside(a) + WING_T
            base = Vector(wing_point(side * 0.95, a, r + wing_lift(0.95) - 0.004))
            tip = Vector(wing_point(side * 0.95, a, r + wing_lift(0.95) + 0.2))
            spike(wing_spikes, base, tip, 0.028)
        # The wire cage round the lamp: a ring ahead of it on a ring of bars.
        lamp = Vector((side * 0.34, 0.98, -2.3))
        ring = [lamp + Vector((0.075 * math.cos(t), 0.075 * math.sin(t), -0.085))
                for t in (2 * math.pi * k / 8 for k in range(8))]
        for k, q in enumerate(ring):
            bm_tube(cages, tuple(q), tuple(ring[(k + 1) % 8]), 0.006, segments=5)
            bm_tube(cages, tuple(lamp + Vector((0.062 * math.cos(2 * math.pi * k / 8),
                                                0.062 * math.sin(2 * math.pi * k / 8), 0.03))), tuple(q), 0.006,
                    segments=5)
    s.part(CHASSIS, "intake_stacks", stacks, "steel", solid=False)
    s.part(CHASSIS, "hood_cables", cables, "track", solid=False)
    s.part(CHASSIS, "wing_spikes", wing_spikes, "steel", solid=False)
    s.part(CHASSIS, "bull_bar_cages", cages, "steel", solid=False)


def build_helm_hoops(s):
    """Steel ribs arching over the helm's shell, three over the cab and three
    over its tail, each a narrow band along the outline from the eave over the
    ridge and down the other side."""
    def hoop(bm, z, width=None, bottom=1.002, y_min=1.12, w=0.05):
        mid = helm_outline(z, notch=z > 0.49, width=width, bottom=bottom)
        keep = [i for i, (x, y) in enumerate(mid[:len(mid) // 2]) if y >= y_min]
        stations = []
        for zz in (z - w / 2, z + w / 2):
            outline = helm_outline(zz, notch=zz > 0.49, width=width, bottom=bottom)
            right = [outline[i] for i in keep]
            line = [(-x, y) for x, y in right] + list(reversed(right))
            inner, outer = offset_line(line, -0.003), offset_line(line, 0.026)
            stations.append([(q.x, q.y, zz) for q in inner + list(reversed(outer))])
        bm_sweep(bm, stations)
    shell, tail = bmesh.new(), bmesh.new()
    for z in (0.67, 0.8, 0.93):
        hoop(shell, z)
    for z in (1.1, 1.3, 1.5):
        hoop(tail, z, width=TAIL_WIDTH, bottom=CORE_TOP, y_min=1.56)
    s.part(HELM, "shell_hoops", shell, "steel", solid=False)
    s.part(HELM, "tail_hoops", tail, "steel", solid=False)


def build_hood_shingles(s):
    """Armour plates shingled down the hood's crown, each tilted up at its back
    edge over the one behind it, in two colours."""
    def plate_on_hood(bm, z0, z1, half, lift0, lift1, thick=0.012):
        stations = []
        for z, lift in ((z0, lift0), (z1, lift1)):
            xs = [-half + 2 * half * k / 5 for k in range(6)]
            top = [(x, hood_surface_y(x, z) + lift + thick, z) for x in xs]
            bottom = [(x, hood_surface_y(x, z) + lift - 0.004, z) for x in reversed(xs)]
            stations.append(top + bottom)
        bm_sweep(bm, stations)
    dark, tan = bmesh.new(), bmesh.new()
    for i, (z0, z1) in enumerate(((-1.99, -1.9), (-1.92, -1.83), (-1.85, -1.76), (-1.78, -1.69))):
        plate_on_hood(dark if i % 2 == 0 else tan, z0, z1, 0.19 - 0.025 * i, 0.006 + 0.007 * i, 0.03 + 0.007 * i)
    s.part(CHASSIS, "hood_shingles", dark, "steel", solid=False, bevel=0.003)
    s.part(CHASSIS, "hood_shingles_tan", tan, "panel", solid=False, bevel=0.003)


def build_visor_cage(s):
    """Two bars and a cross bar standing off the helm's visor frame, over the
    lancet slits."""
    bars = bmesh.new()
    for x in (-0.1, 0.1):
        bm_tube(bars, tuple(on_rake(x, 1.33, 0.032)[0]), tuple(on_rake(x, 1.53, 0.032)[0]), 0.011, segments=6)
    bm_tube(bars, tuple(on_rake(-0.22, 1.44, 0.032)[0]), tuple(on_rake(0.22, 1.44, 0.032)[0]), 0.011, segments=6)
    s.part(HELM, "visor_cage", bars, "steel", solid=False)


def jerry_can(bm, cx, cz, base_y):
    """A square fuel can with a handle and a cap, on the deck."""
    box(bm, (cx - 0.08, base_y - 0.005, cz - 0.05), (cx + 0.08, base_y + 0.3, cz + 0.05))
    for dy in (0.1, 0.2):
        box(bm, (cx - 0.083, base_y + dy, cz - 0.053), (cx + 0.083, base_y + dy + 0.02, cz + 0.053))


def build_engine_detail(s):
    """A spike on each guard's crown, two fuel cans on the deck behind the helm,
    and an antenna with a torn pennant."""
    spikes, cans, fittings, mast, flag = (bmesh.new() for _ in range(5))
    hub_z = REAR["hub"][2]
    for side in SIDES:
        for dz in (-0.36, -0.2, 0.22, 0.38):
            r = math.hypot(guard_inner(dz) - REAR["hub"][1], dz)
            out = Vector((0.0, (guard_inner(dz) - REAR["hub"][1]) / r, dz / r))
            base = Vector((side * (GUARD_X[1] - 0.04), guard_inner(dz) + GUARD_T, hub_z + dz)) - out * 0.004
            spike(spikes, base, base + out * 0.15, 0.024)
        cx = side * 0.27
        jerry_can(cans, cx, 1.945, DECK_Y)
        bm_tube(fittings, (cx - 0.05, DECK_Y + 0.3, 1.945), (cx + 0.05, DECK_Y + 0.3, 1.945), 0.012, segments=6)
        bm_tube(fittings, (cx - 0.05, DECK_Y + 0.29, 1.945), (cx - 0.05, DECK_Y + 0.38, 1.945), 0.011, segments=6)
        bm_tube(fittings, (cx + 0.05, DECK_Y + 0.29, 1.945), (cx + 0.05, DECK_Y + 0.38, 1.945), 0.011, segments=6)
        bm_tube(fittings, (cx - 0.05, DECK_Y + 0.38, 1.945), (cx + 0.05, DECK_Y + 0.38, 1.945), 0.011, segments=6)
        bm_cylinder((cx + 0.045, DECK_Y + 0.31, 1.945 - 0.03), "y", 0.026, 0.04, segments=10, bm=fittings)
    stacks, bands = bmesh.new(), bmesh.new()
    for side in SIDES:
        sx, sz = side * 0.42, 1.84
        bm_tube(stacks, (sx, DECK_Y - 0.01, sz), (sx, DECK_Y + 0.38, sz), 0.036, segments=10)
        bm_tube(stacks, (sx, DECK_Y + 0.38, sz), (sx, DECK_Y + 0.46, sz), 0.036, segments=10, radius_end=0.062)
        for dy in (0.1, 0.24):
            bm_tube(bands, (sx, DECK_Y + dy, sz), (sx, DECK_Y + dy + 0.025, sz), 0.046, segments=10)
    s.part(ENGINE, "tub_stacks", stacks, "steel", solid=False)
    s.part(ENGINE, "tub_stack_bands", bands, "accent", solid=False)
    x, zm = 0.4, 2.12
    base = deck_top(zm)
    bm_cylinder((x, base, zm), "y", 0.03, 0.07, segments=8, bm=mast)
    bm_tube(mast, (x, base, zm), (x, 2.66, zm), 0.008, segments=6)
    bm_prism([(zm, 2.66), (1.8, 2.62), (1.9, 2.55), (1.78, 2.49), (zm, 2.46)], "x", x - 0.003, x + 0.003, bm=flag)
    s.part(ENGINE, "guard_spikes", spikes, "steel", solid=False)
    s.part(ENGINE, "deck_cans", cans, "panel", solid=False, bevel=0.004)
    s.part(ENGINE, "deck_can_fittings", fittings, "steel", solid=False)
    s.part(ENGINE, "antenna_mast", mast, "steel", solid=False)
    s.part(ENGINE, "antenna_flag", flag, "accent", solid=False)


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
    # A hanger on each front wing's rim and each rear guard's outer face, over
    # the wheel, facing out.
    rim = wing_underside(WING_HANGER) + (WING_T + 0.022 - 0.004) / 2
    rear_z = REAR["hub"][2] + 0.05
    rear_y = guard_inner(0.05) + 0.02
    for side, name in ((-1, "left"), (1, "right")):
        cell_x = 1 if side > 0 else -2
        s.hanger(CHASSIS, f"front_{name}", (cell_x, 2, -3), wing_point(side * WING_RIM, WING_HANGER, rim), (side, 0, 0),
                 (0, 1, 0))
        s.hanger(ENGINE, f"rear_{name}", (cell_x, 3, 3), (side * GUARD_X[1], rear_y, rear_z), (side, 0, 0), (0, 1, 0))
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

def declare_occupancy(s):
    """Each body type's occupancy, from its parts and port markers."""
    occupy(s, CHASSIS, "hood", ["hood", "prow", "port_front", "numbers"],
           split=("z", (-2.5, -2.12, -1.0, -0.5, 0.05)))
    occupy(s, CHASSIS, "ram", ["ram", "bull_bar"])
    occupy(s, CHASSIS, "blower", ["blower"])
    occupy(s, CHASSIS, "intake_stacks", ["intake_stacks"])
    occupy(s, CHASSIS, "floor", ["floor"])
    for side, name in ((-1, "left"), (1, "right")):
        occupy(s, CHASSIS, f"front_suspension_{name}", ["front_"], side)
        occupy(s, CHASSIS, f"wing_{name}", ["wing"], side, split=("arc", WING_CENTRE, (-90, 45, 75, 105, 135, 270)))
        occupy(s, CHASSIS, f"stays_{name}", ["stay"], side, split=("z", (-2.3, -1.5, -0.7)))
        occupy(s, CHASSIS, f"exhaust_{name}", ["exhaust"], side, split=("z", (-0.9, -0.5, 0.6)))
        occupy(s, HELM, f"flank_{name}", ["wall", "hatch", f"port_{name}"], side)
        occupy(s, ENGINE, f"guard_{name}", ["guard"], side,
               split=("arc", (REAR["hub"][2], REAR["hub"][1]), (-90, 35, 70, 110, 145, 270)))
    occupy(s, HELM, "shell", ["shell", "tail", "chin", "visor", "keel", "plinth", "helm_rivets", "port_top"],
           split=("z", (-0.05, 0.3, 0.62, 0.997, 1.35, TAIL_END + 0.02)))
    occupy(s, ENGINE, "tub", ["bulkhead", "tub", "deck", "rear_", "drive_shafts", "shaft_boots", "port_rear"])
    occupy(s, ENGINE, "tail", ["tail"])
    occupy(s, ENGINE, "antenna", ["antenna"])


# --- Placements --------------------------------------------------------------------------

def place_modules(s):
    for spec in (FRONT, REAR):
        s.place(spec["type"], spec["cell"], FORWARD)
        s.place(spec["type"], mirrored_cell(spec["cell"], 2), BACKWARD)
    for type_id in (CHASSIS, HELM, ENGINE):
        s.place(type_id, ORIGINS[type_id], FORWARD)


# --- Preview -------------------------------------------------------------------------

# Where --preview looks from, at PREVIEW_TARGET: (name, eye) in Godot's axes.
PREVIEW_TARGET = (0.0, 0.95, 0.0)
PREVIEW_EYES = (("front_left", (-6.0, 3.4, -6.4)), ("rear_right", (6.0, 3.6, 6.4)),
                ("side", (-9.2, 1.4, 0.0)), ("front", (0.6, 1.8, -9.2)))


def preview(s, folder):
    """Renders the uncut model: each wheel is modelled once, and its other placement is drawn as a copy."""
    render_preview(s.design, folder, "r03", [(WHEEL_FRONT, FRONT["cell"]), (WHEEL_REAR, REAR["cell"])],
                   PREVIEW_TARGET, PREVIEW_EYES)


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


run_main(main)
