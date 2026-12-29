"""The joint between a wheeled Scrap Arena base's suspension and its wheels.

The bases' scripts (art/r03/build_r03.py, art/r07/build_r07.py) import it, so
their wheels and linkage meet in one way.

The game moves each wheel's whole model (WheelMotion,
game/scripts/robots/wheel_motion.gd): it spins it about the hub axis, steers
it about the vertical axis through the wheel's footprint centre and lifts or
drops it by its travel, while the suspension stays on the body. So everything
on the wheel is round about the hub axis, and the two meet on the grid seam
between the wheel's cubes and the body's, at |x| 0.5:

  - the linkage (wishbones, tie rods, trailing links, drive shafts) ends at
    |x| LINK_END, in the body's cubes, on the inner face of a round carrier on
    the wheel, which starts at |x| CARRIER_FACE, in the wheel's cubes;
  - the wishbones' ends sit LINK_SPREAD above and below the hub's height (the
    rear links' REAR_LINK_SPREAD, round a drive shaft's boot) and the tie rods'
    TIE_ROD_DZ ahead of it, so they stay on the carrier, or within 0.03 m of
    it, at any steer and travel; the carrier, CARRIER_RADIUS round, is small
    enough for its sweep at full lock to miss the front coil-overs.

Coordinates are Godot's: x right, y up, -z forward, in metres.
"""

from base_pipeline import bm_round
from modelling import bm_cylinder, bm_tube

SEAM_X = 0.5  # |x| of the grid seam between a wheel's cubes and the body's
LINK_END = 0.495
CARRIER_FACE = 0.502
CARRIER_RADIUS = 0.25
LINK_SPREAD = 0.07
REAR_LINK_SPREAD = 0.08
TIE_ROD_DZ = -0.09


def link(bm, start, side, y, z, radius, housing=None, end=LINK_END):
    """A suspension link from `start` to a ball joint on the wheel's carrier,
    on the side `side` (-1 left, 1 right): the tube stops inside the joint's
    housing, a short cylinder along x whose outer face is at |x| `end`, so no
    part of it crosses into the wheel's cubes. The housing is drawn when its
    radius is given; an A-arm's two tubes share one."""
    bm_tube(bm, start, (side * (end - 0.025), y, z), radius)
    if housing:
        bm_cylinder((side * (end - 0.0275), y, z), "x", housing, 0.055, segments=12, bm=bm)
    return bm


def carrier_face(hub_x):
    """Where the carrier's inner face lies along the wheel's axis, as the
    distance out from the hub (negative: inboard), for a hub at |x| abs(hub_x)."""
    return -(abs(hub_x) - CARRIER_FACE)


def carrier_profile(hub_x):
    """The carrier's profile for bm_lathe about the hub: (radius, distance out
    from the hub) pairs of a drum from the carrier's face, chamfered at its
    face, with a groove round it."""
    face = carrier_face(hub_x)
    r = CARRIER_RADIUS
    return [(0.03, face), (r - 0.03, face), (r, face + 0.028), (r, face + 0.06), (r - 0.018, face + 0.064),
            (r - 0.018, face + 0.072), (r, face + 0.076), (r, face + 0.084), (r - 0.06, face + 0.098),
            (0.03, face + 0.098)]


def wheel_occupancy(outer_x, cy, cz, radius):
    """A wheel's occupancy shape for BaseBuild.occupancy: a round prism about
    the axle at height cy and depth cz, from the wheel's outermost point at
    x `outer_x` (the tyre's wall, or the bead ring's bolts) to the seam, where
    the carrier ends."""
    return bm_round(((outer_x - SEAM_X) / 2, cy, cz), "x", radius, abs(outer_x + SEAM_X))


def mirrored_cell(cell, depth):
    """The cell of a right wheel, turned around, from the left one's: the
    wheel's cubes span one cell in x and `depth` in z, and the hub lies at the
    middle of those, so turning it round its origin cube's centre and moving it
    to x = -x - 1, z + depth - 1 mirrors it across x = 0."""
    return (-cell[0] - 1, cell[1], cell[2] + depth - 1)
