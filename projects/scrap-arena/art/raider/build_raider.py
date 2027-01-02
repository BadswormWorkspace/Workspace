"""Build the raider: the outside-the-cities faction's vehicle, a tall four-wheel
truck in ochre with red patches, a spiked drum with a skull on its nose, a winch
under it, a fuel tank on the back and a heavy cannon on the roof. Modelled from
the board the owner chose (#209); only one view of it was drawn, so the other
sides are mirrored or designed here.

  blender -b --factory-startup -P art/raider/build_raider.py
      builds the base through art/shared/base_pipeline.py;
  ... -- --look=<folder>
      renders the uncut model into <folder> in the cel style and stops.

Coordinates are the game's: x right, y up, -z forward, in metres. Module types:
  - raider_wheel: one wheel, drawn four times, the right ones turned half round;
  - raider_hull: chassis, lower cab, fenders, hood, ram, winch and back (body);
  - raider_cab: the upper cab, whose roof seats the turret (body);
  - raider_turret: the saddle and the cannon's body, which turn;
  - raider_gun: the barrel, which elevates.
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
import cel_preview  # noqa: E402
from base_pipeline import (BACKWARD, FORWARD, BaseBuild, bm_points, box_corners, find_cubes,  # noqa: E402
                           part_objects, run_main)
from modelling import (b, to_game, bm_box, bm_box_between, bm_cylinder, bm_lathe, bm_oriented_box,  # noqa: E402
                       bm_pipe, bm_prism, bm_sweep, bm_tube, bolt_heads, box)

MODELS = PROJECT / "models" / "raider"
MODELS_RES = "models/raider"  # written into the layout, from the project folder
LAYOUT = HERE / "raider_layout.json"
BLEND = HERE / "raider.blend"

WHEEL, HULL, CAB, TURRET, GUN = "raider_wheel", "raider_hull", "raider_cab", "raider_turret", "raider_gun"

RADIUS, HALF_TYRE = 0.9, 0.34
# Each hub stands where cells are symmetric round it along z, so a wheel turned
# half round stands level with its mirror.
HUB_X, FRONT_Z, REAR_Z = 1.45, -1.75, 1.75
HUB = RADIUS
SKULL = 1.22  # the skull's size over the shapes drawn below, across and up
# Where the axle meets the wheel's spindle: the wheel's cubes start there.
AXLE_END = 1.0
ROOF = 3.35
# The turret's seat ends under a cell's face, so the port's marker stays in the
# cab's cube and reaches the turret's cubes above it.
FOOT = (0.0, 3.465, 0.25)
# Where the lower cab, part of the hull, meets the upper one: a cell's face.
SEAM = 2.5
GUN_Y = 3.9
GUN_Z = 0.4  # the trunnion, along z
GUN_GIRTH, GUN_LENGTH = 0.78, 1.1  # the cannon's proportions over the shapes drawn below
GUN_TILT = 8  # degrees, muzzle up
DRUM = (2.18, 0.89)  # the ram drum's axis height and radius
CELL = 0.5
# The core stands inside the lower cab, between its walls.
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (3, 4) for z in (-1, 0)]
ARM_TYPES = (GUN, TURRET)
BUILD_ORDER = [WHEEL, GUN, TURRET, CAB, HULL]
BODY_TYPES = [HULL, CAB]


def both(make):
    bm = bmesh.new()
    for side in (-1, 1):
        make(side, bm)
    return bm


def prism_x(bm, profile, x0, x1):
    """A prism across x from a side profile of (z, y) points."""
    return bm_prism(profile, "x", min(x0, x1), max(x0, x1), bm=bm)


def section(z, half, low, high):
    """An eight-sided cross-section of the hood at z."""
    h = high - low
    return [(-half * 0.8, low, z), (half * 0.8, low, z), (half, low + h * 0.25, z), (half, high - h * 0.28, z),
            (half * 0.66, high, z), (-half * 0.66, high, z), (-half, high - h * 0.28, z), (-half, low + h * 0.25, z)]


def loft(stations, bm=None):
    return bm_sweep(bm or bmesh.new(), [section(*s) for s in stations])


# --- The wheel (the front left one) ---------------------------------------------

def build_wheel(s):
    hub = (-HUB_X, HUB, FRONT_Z)
    r, w = RADIUS, HALF_TYRE
    tyre = [(r * 0.6, -w * 0.84), (r * 0.74, -w), (r * 0.84, -w * 0.95), (r * 0.89, -w * 0.74),
            (r * 0.89, w * 0.74), (r * 0.84, w * 0.95), (r * 0.74, w), (r * 0.6, w * 0.84)]
    s.part(WHEEL, "tyre", bm_lathe(bmesh.new(), hub, tyre, 48), "rubber")
    # Deep chevron blocks, the two halves leaning into a V.
    tread = bmesh.new()
    for k in range(15):
        for side in (-1, 1):
            a = 2 * math.pi * k / 15 + (side + 1) * math.pi / 60
            radial = Vector((0.0, math.cos(a), math.sin(a)))
            around = Vector((0.0, -math.sin(a), math.cos(a)))
            across = (Vector((1.0, 0.0, 0.0)) + around * side * 0.6).normalized()
            centre = Vector(hub) + radial * (r - 0.075) + Vector((side * w * 0.5, 0.0, 0.0))
            bm_oriented_box(tread, centre, (across * w * 0.6, around * 0.1, radial * 0.075))
    s.part(WHEEL, "tread", tread, "rubber", 0.022)
    rim = [(r * 0.28, -w * 0.45), (r * 0.52, -w * 0.56), (r * 0.62, -w * 0.92), (r * 0.64, -w * 0.3),
           (r * 0.6, w * 0.8), (r * 0.28, w * 0.5)]
    s.part(WHEEL, "rim", bm_lathe(bmesh.new(), hub, rim, 40), "steel", 0.008)
    face = -HUB_X - w * 0.45
    s.part(WHEEL, "spindle", bm_tube(bmesh.new(), (-AXLE_END, HUB, FRONT_Z), (face, HUB, FRONT_Z), 0.13,
                                     segments=16), "track", 0.008)
    s.part(WHEEL, "dish", bm_cylinder((face - 0.03, HUB, FRONT_Z), "x", r * 0.34, 0.09, segments=32), "panel", 0.014)
    s.part(WHEEL, "hub", bm_cylinder((face - 0.13, HUB, FRONT_Z), "x", r * 0.18, 0.16, segments=16), "steel", 0.018)
    s.part(WHEEL, "cap", bm_cylinder((face - 0.24, HUB, FRONT_Z), "x", r * 0.1, 0.08, segments=8), "track", 0.012)
    lugs = [(face - 0.085, HUB + r * 0.27 * math.cos(math.pi * k / 4), FRONT_Z + r * 0.27 * math.sin(math.pi * k / 4))
            for k in range(8)]
    s.part(WHEEL, "lugs", bolt_heads(bmesh.new(), lugs, "x", 0.035, 0.045), "steel", solid=False)


# --- Chassis, fenders and what hangs under the cab ------------------------------

def build_chassis(s):
    rails = both(lambda side, bm: box(bm, (side * 0.35, 1.12, -2.75), (side * 0.6, 1.5, 2.75)))
    s.part(HULL, "rails", rails, "track", 0.03)
    axles, springs, diffs = bmesh.new(), bmesh.new(), bmesh.new()
    for z in (FRONT_Z, REAR_Z):
        bm_tube(axles, (-AXLE_END, HUB, z), (AXLE_END, HUB, z), 0.13, segments=16)
        bm_cylinder((0.0, HUB, z), "z", 0.3, 0.4, segments=20, bm=diffs)
        for side in (-1, 1):
            for end in (-1, 1):
                bm_box_between(springs, (side * 0.72, HUB + 0.16, z), (side * 0.56, 1.22, z + end * 0.62), 0.14, 0.07)
            bm_box_between(springs, (side * 0.62, HUB, z), (side * 0.48, 1.3, z - 0.18), 0.12, 0.12)
    bm_tube(axles, (0.0, HUB, FRONT_Z), (0.0, HUB + 0.12, REAR_Z), 0.08, segments=12)
    s.part(HULL, "axles", axles, "track")
    s.part(HULL, "springs", springs, "steel", 0.012)
    s.part(HULL, "diffs", diffs, "panel", 0.05)

    drums, bands, steps = bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-1, 1):
        bm_cylinder((side * 0.86, 1.2, 0.05), "z", 0.27, 0.95, segments=22, bm=drums)
        for z in (-0.3, 0.4):
            bm_cylinder((side * 0.86, 1.2, z), "z", 0.29, 0.08, segments=22, bm=bands)
        box(steps, (side * 0.62, 1.38, -0.72), (side * 1.06, 1.52, 0.82))
    s.part(HULL, "side_drums", drums, "panel", 0.03)
    s.part(HULL, "side_drum_bands", bands, "track", 0.008)
    s.part(HULL, "steps", steps, "track", 0.02)


# A fender's side profile, as (z from the hub, y): front and rear.
FENDERS = {FRONT_Z: ((-0.82, 1.74), (-0.52, 2.1), (0.62, 2.12), (1.05, 1.66), (0.92, 1.59), (0.56, 1.95),
                     (-0.48, 1.94), (-0.7, 1.68)),
           REAR_Z: ((-1.05, 1.66), (-0.62, 2.12), (0.52, 2.1), (0.86, 1.62), (0.72, 1.56), (0.46, 1.94),
                    (-0.56, 1.95), (-0.92, 1.59))}
PATCHES = {FRONT_Z: ((-0.7, 1.72), (-0.52, 2.04), (-0.12, 2.06), (-0.3, 1.96), (-0.48, 1.95)),
           REAR_Z: ((0.28, 1.96), (0.48, 2.07), (0.82, 1.64), (0.68, 1.66))}


def build_fenders(s):
    fenders, patches, struts, trims, dots = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), []
    for side in (-1, 1):
        for z, profile in FENDERS.items():
            # Higher by the body than at the rim, so it sheds mud and never reads as a tray.
            bm_sweep(fenders, [[(side * x, y + rise, z + dz) for dz, y in profile]
                               for x, rise in ((1.0, 0.26), (1.46, 0.14), (1.87, 0.03))])
            prism_x(patches, [(z + dz, y + 0.06) for dz, y in PATCHES[z]], side * 1.85, side * 1.888)
            # One stalk from high on the body, over the steering tyre.
            bm_box_between(struts, (side * 0.5, 2.06, z), (side * 1.16, 2.24, z), 0.14, 0.09)
            box(trims, (side * 1.71, 2.14, z - 0.34), (side * 1.81, 2.19, z + 0.3))
            dots += [(side * 1.885, y, z + dz) for dz, y in ((-0.4, 2.04), (0.0, 2.08), (0.4, 2.05))]
    s.part(HULL, "fenders", fenders, "paint", 0.03)
    s.part(HULL, "fender_patches", patches, "accent", 0.004)
    s.part(HULL, "fender_struts", struts, "track", 0.015)
    s.part(HULL, "fender_trims", trims, "panel", 0.012)
    s.part(HULL, "fender_studs", bolt_heads(bmesh.new(), dots, "x", 0.03, 0.028), "track", solid=False)


# --- Hood, ram drum, skull and winch --------------------------------------------

def build_hood(s):
    s.part(HULL, "hood", loft([(-2.52, 0.52, 1.5, 2.46), (-2.0, 0.62, 1.46, 2.58), (-0.97, 0.65, 1.46, 2.66)]),
           "paint", 0.03)
    patches, slots, pipes, cans, dots = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), []
    for side in (-1, 1):
        prism_x(patches, [(-2.2, 1.86), (-2.0, 2.24), (-1.5, 2.1), (-1.34, 1.82), (-1.9, 1.78)], side * 0.52,
                side * 0.662)
        prism_x(patches, [(-1.5, 2.56), (-1.28, 2.66), (-1.0, 2.6), (-1.14, 2.46)], side * 0.32, side * 0.5)
        for k in range(4):
            z = -2.22 + 0.13 * k
            prism_x(slots, [(z, 2.18), (z + 0.06, 2.18), (z + 0.09, 2.3), (z + 0.03, 2.3)], side * 0.54, side * 0.648)
        bm_tube(pipes, (side * 0.76, 2.38, -1.9), (side * 0.76, 2.38, -1.0), 0.095, segments=12)
        bm_tube(pipes, (side * 0.76, 2.38, -1.9), (side * 0.76, 2.38, -2.24), 0.06, segments=10, radius_end=0.02)
        for z in (-1.52, -1.22):
            bm_cylinder((side * 0.76, 2.52, z), "y", 0.11, 0.28, segments=16, bm=cans)
            bm_cylinder((side * 0.76, 2.69, z), "y", 0.13, 0.06, segments=16, bm=cans)
        box(cans, (side * 0.52, 2.26, -1.7), (side * 0.72, 2.44, -1.05))
        dots += [(side * 0.665, y, z) for y, z in ((1.88, -1.1), (2.34, -1.1), (1.86, -2.34), (2.3, -2.34))]
    s.part(HULL, "hood_patches", patches, "accent", 0.004)
    s.part(HULL, "hood_slots", slots, "track", solid=False)
    s.part(HULL, "manifold", pipes, "track", 0.01)
    s.part(HULL, "manifold_cans", cans, "panel", 0.014)
    s.part(HULL, "hood_studs", bolt_heads(bmesh.new(), dots, "x", 0.028, 0.022), "track", solid=False)


def build_ram(s):
    y, r = DRUM
    s.part(HULL, "ram_mount", box(bmesh.new(), (-0.5, 1.4, -2.62), (0.5, 2.5, -2.44)), "track", 0.03)
    s.part(HULL, "ram_drum", bm_cylinder((0.0, y, -2.75), "z", r, 0.34, segments=32), "panel", 0.045)
    s.part(HULL, "ram_rim", bm_cylinder((0.0, y, -2.9), "z", r * 0.93, 0.1, segments=32), "steel", 0.02)
    s.part(HULL, "ram_face", bm_cylinder((0.0, y, -2.95), "z", r * 0.76, 0.06, segments=32), "panel", 0.012)
    spikes, collars, dots = bmesh.new(), bmesh.new(), []
    for degrees in (-22, 12, 46, 80, 100, 134, 168, 202):
        a = math.radians(degrees)
        out = Vector((math.cos(a), math.sin(a), 0.0))
        base = Vector((0.0, y, -2.78)) + out * (r - 0.06)
        aim = (out + Vector((0.0, 0.0, -0.22))).normalized()
        bm_tube(collars, tuple(base), tuple(base + aim * 0.14), 0.13, segments=10)
        bm_tube(spikes, tuple(base + aim * 0.12), tuple(base + aim * 0.66), 0.11, segments=10, radius_end=0.006)
    for k in range(10):
        a = 2 * math.pi * k / 10 + 0.3
        dots.append((math.cos(a) * r * 0.84, y + math.sin(a) * r * 0.84, -2.96))
    s.part(HULL, "ram_collars", collars, "steel", 0.012)
    s.part(HULL, "ram_spikes", spikes, "track", solid=False)
    s.part(HULL, "ram_studs", bolt_heads(bmesh.new(), dots, "z", 0.035, 0.035), "track", solid=False)


def skull_ring(z, cy, half_x, half_y):
    """A cross-section of the skull's dome: wide at the brow, narrow below."""
    outline = ((-0.42, -0.78), (0.42, -0.78), (0.72, -0.5), (1.0, 0.08), (0.88, 0.62), (0.48, 0.96), (-0.48, 0.96),
               (-0.88, 0.62), (-1.0, 0.08), (-0.72, -0.5))
    return [(x * half_x, cy + y * half_y, z) for x, y in outline]


def build_skull(s):
    cy = DRUM[0] + 0.06
    dome = [skull_ring(-2.94, cy, 0.48, 0.52), skull_ring(-3.08, cy, 0.47, 0.5), skull_ring(-3.18, cy, 0.39, 0.42),
            skull_ring(-3.24, cy + 0.02, 0.24, 0.28)]
    s.part(HULL, "skull_dome", bm_sweep(bmesh.new(), dome), "marking", 0.03)
    jaw = bm_prism([(-0.24, cy - 0.64), (0.24, cy - 0.64), (0.3, cy - 0.36), (-0.3, cy - 0.36)], "z", -3.2, -2.96)
    s.part(HULL, "skull_jaw", jaw, "marking", 0.035)
    brows, holes, teeth = bmesh.new(), bmesh.new(), bmesh.new()
    for side in (-1, 1):
        bm_box_between(brows, (side * 0.03, cy + 0.08, -3.27), (side * 0.43, cy + 0.2, -3.17), 0.11, 0.1,
                       up=(0.0, 0.0, 1.0))
        eye = [(0.045, -0.085), (0.15, -0.19), (0.34, -0.15), (0.4, 0.05), (0.27, 0.12), (0.08, 0.05)]
        bm_prism([(side * x, cy + y) for x, y in eye], "z", -3.262, -3.14, bm=holes)
    for side in (-1, 1):
        bm_box_between(brows, (side * 0.22, cy - 0.28, -3.21), (side * 0.45, cy - 0.2, -3.08), 0.09, 0.09,
                       up=(0.0, 0.0, 1.0))
    bm_prism([(-0.075, cy - 0.28), (0.075, cy - 0.28), (0.0, cy - 0.12)], "z", -3.262, -3.14, bm=holes)
    box(holes, (-0.22, cy - 0.51, -3.205), (0.22, cy - 0.43, -3.15))
    for k in range(6):
        x = -0.18 + 0.072 * k
        box(teeth, (x - 0.028, cy - 0.47, -3.23), (x + 0.028, cy - 0.38, -3.19))
        box(teeth, (x - 0.028, cy - 0.57, -3.22), (x + 0.028, cy - 0.48, -3.19))
    s.part(HULL, "skull_brows", brows, "marking", 0.022)
    s.part(HULL, "skull_holes", holes, "track", 0.006)
    s.part(HULL, "skull_teeth", teeth, "marking", 0.006)
    grow = (Matrix.Translation(b(0.0, cy, 0.0)) @ Matrix.Diagonal((SKULL, 1.0, SKULL, 1.0))
            @ Matrix.Translation(-b(0.0, cy, 0.0)))
    for obj in bpy.data.collections[HULL].objects:
        if obj.name.split(".")[1].startswith("skull"):
            obj.data.transform(grow)


def build_winch(s):
    s.part(HULL, "bumper", box(bmesh.new(), (-1.02, 1.08, -3.02), (1.02, 1.38, -2.68)), "panel", 0.045)
    blocks = both(lambda side, bm: box(bm, (side * 0.62, 1.02, -3.24), (side * 1.14, 1.46, -2.98)))
    s.part(HULL, "bumper_blocks", blocks, "steel", 0.03)
    s.part(HULL, "winch_core", bm_cylinder((0.0, 1.24, -3.12), "x", 0.15, 1.2, segments=16), "track", 0.012)
    coil = bmesh.new()
    for k in range(9):
        bm_cylinder((-0.4 + 0.1 * k, 1.24, -3.12), "x", 0.22, 0.075, segments=18, bm=coil)
    s.part(HULL, "winch_coil", coil, "rubber", 0.018)
    hooks = both(lambda side, bm: bm_pipe(bm, [(side * 0.82, 1.1, -3.2), (side * 0.82, 0.92, -3.36),
                                                (side * 0.7, 0.9, -3.3)], 0.04, segments=8, bend=0.08))
    s.part(HULL, "hooks", hooks, "steel", solid=False)


# --- The back: equipment, tank and stacks ----------------------------------------

def build_back(s):
    s.part(HULL, "deck", box(bmesh.new(), (-0.7, 1.46, 0.86), (0.7, 1.82, 2.8)), "track", 0.035)
    s.part(HULL, "rear_bumper", box(bmesh.new(), (-0.95, 1.08, 2.72), (0.95, 1.46, 2.98)), "panel", 0.04)
    tank_y, tank_z, tank_r = 2.32, 2.12, 0.52
    s.part(HULL, "tank", bm_cylinder((0.0, tank_y, tank_z), "z", tank_r, 1.46, segments=32), "paint", 0.09)
    bands, patches = bmesh.new(), bmesh.new()
    for z in (1.62, 2.6):
        bm_cylinder((0.0, tank_y, z), "z", tank_r + 0.025, 0.11, segments=32, bm=bands)
    bm_cylinder((0.0, tank_y, 2.34), "z", tank_r + 0.006, 0.3, segments=32, bm=patches)
    bm_cylinder((0.0, tank_y + tank_r, 2.0), "y", 0.12, 0.14, segments=12, bm=bands)
    s.part(HULL, "tank_bands", bands, "track", 0.012)
    s.part(HULL, "tank_patch", patches, "accent", 0.006)

    gear, canisters, pipes, caps = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    box(gear, (-0.62, 1.82, 0.9), (0.62, 2.95, 1.34))
    box(gear, (-0.76, 2.3, 0.98), (-0.62, 2.86, 1.28))
    for side in (-1, 1):
        bm_cylinder((side * 0.8, 2.3, 1.06), "y", 0.19, 0.92, segments=18, bm=canisters)
        bm_cylinder((side * 0.8, 2.8, 1.06), "y", 0.14, 0.1, segments=14, bm=caps)
        bm_cylinder((side * 0.8, 1.86, 1.06), "y", 0.21, 0.08, segments=18, bm=caps)
    for x in (-0.56, -0.34):
        bm_tube(pipes, (x, 2.9, 1.14), (x, 3.3, 1.14), 0.09, segments=12)
        bm_cylinder((x, 3.3, 1.14), "y", 0.11, 0.09, segments=12, bm=caps)
    bm_pipe(pipes, [(-0.7, 1.9, 1.5), (-0.7, 3.0, 1.5), (-0.7, 3.3, 1.8)], 0.14, segments=14, bend=0.2)
    for y in (2.45, 2.9):
        bm_cylinder((-0.7, y, 1.5), "y", 0.17, 0.09, segments=14, bm=caps)
    s.part(HULL, "gear", gear, "panel", 0.03)
    s.part(HULL, "canisters", canisters, "paint", 0.04)
    s.part(HULL, "stacks", pipes, "track", 0.008)
    s.part(HULL, "stack_caps", caps, "steel", 0.012)


# --- The cab ---------------------------------------------------------------------

# The cab narrows and its front lies back above the waist: (y, half width, front z).
CAB_LEVELS = ((SEAM, 0.98, -0.97), (2.54, 0.98, -0.97), (2.7, 0.95, -0.97), (3.18, 0.86, -0.62),
              (ROOF, 0.8, -0.56))
CAB_BACK, CORNER = 0.86, 0.08
# The windscreen's pane as (x, y) on the laid back face: low, and narrower at the top.
SCREEN = ((0.08, 2.75), (0.8, 2.75), (0.84, 2.79), (0.74, 3.08), (0.69, 3.13), (0.09, 3.13), (0.05, 3.09),
          (0.05, 2.79))
# Side windows as (z, y); the front one's leading edge follows the pillar.
SIDE_WINDOWS = (((-0.8, 2.62), (-0.75, 2.57), (-0.12, 2.57), (-0.07, 2.62), (-0.07, 3.08), (-0.12, 3.13),
                 (-0.43, 3.13), (-0.5, 3.09)),
                ((0.15, 2.77), (0.2, 2.72), (0.66, 2.72), (0.71, 2.77), (0.71, 3.07), (0.66, 3.12), (0.2, 3.12),
                 (0.15, 3.07)))


def cab_ring(y, half, front):
    c = CORNER
    return [(-half + c, y, front), (half - c, y, front), (half, y, front + c), (half, y, CAB_BACK - c),
            (half - c, y, CAB_BACK), (-half + c, y, CAB_BACK), (-half, y, CAB_BACK - c), (-half, y, front + c)]


def cab_half(y):
    for (y0, h0, _), (y1, h1, _) in zip(CAB_LEVELS, CAB_LEVELS[1:]):
        if y <= y1:
            return h0 + (h1 - h0) * max(0.0, y - y0) / (y1 - y0)
    return CAB_LEVELS[-1][1]


def on_screen(x, y, out):
    """A point standing `out` metres off the laid back front face."""
    y0, z0, y1, z1 = 2.7, -0.97, 3.18, -0.62
    run, rise = z1 - z0, y1 - y0
    length = math.hypot(run, rise)
    return (x, y + out * run / length, z0 + (y - y0) * run / rise - out * rise / length)


def slab(bm, points, low, high):
    """A thin plate: the same outline at two heights off a surface."""
    return bm_sweep(bm, [[low(*p) for p in points], [high(*p) for p in points]])


def side_plate(bm, side, outline, low, high):
    """A plate on the cab's side, following its lean; outline is (z, y)."""
    return slab(bm, outline, lambda z, y: (side * (cab_half(y) + low), y, z),
                lambda z, y: (side * (cab_half(y) + high), y, z))


def build_cab(s):
    s.part(CAB, "shell", bm_sweep(bmesh.new(), [cab_ring(*level) for level in CAB_LEVELS]), "paint", 0.04)
    glass, frames, red, seams, dots = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), []
    for side in (-1, 1):
        mirrored = [(side * x, y) for x, y in SCREEN]
        surround = [(side * x, y) for x, y in ((0.02, 2.71), (0.86, 2.71), (0.9, 2.76), (0.77, 3.17), (0.02, 3.17))]
        slab(red, surround, lambda x, y: on_screen(x, y, -0.01), lambda x, y: on_screen(x, y, 0.012))
        slab(glass, mirrored, lambda x, y: on_screen(x, y, 0.0), lambda x, y: on_screen(x, y, 0.03))
        loop = [on_screen(x, y, 0.035) for x, y in mirrored]
        for a, c in zip(loop, loop[1:] + loop[:1]):
            bm_tube(frames, a, c, 0.026, segments=8)
        for window in SIDE_WINDOWS:
            side_plate(glass, side, window, -0.02, 0.022)
            loop = [(side * (cab_half(y) + 0.025), y, z) for z, y in window]
            for a, c in zip(loop, loop[1:] + loop[:1]):
                bm_tube(frames, a, c, 0.032, segments=8)
        side_plate(red, side, ((0.1, 2.72), (0.8, 2.72), (0.8, 3.17), (0.12, 3.17)), -0.02, 0.004)
        side_plate(seams, side, ((0.02, 2.54), (0.06, 2.54), (0.06, 3.18), (0.02, 3.18)), -0.02, 0.01)
        side_plate(seams, side, ((0.02, SEAM), (0.06, SEAM), (0.06, 2.54), (0.02, 2.54)), -0.02, 0.01)
        dots += [(side * (cab_half(y) + 0.008), y, z) for y, z in ((3.24, -0.36), (3.24, 0.4))]
        bm_pipe(frames, [(side * 0.96, 2.6, -0.74), (side * 1.24, 2.66, -0.86), (side * 1.24, 2.96, -0.86)], 0.03,
                segments=8, bend=0.08)
        box(seams, (side * 1.16, 2.72, -0.9), (side * 1.34, 3.08, -0.82))
    s.part(CAB, "glass", glass, "glass", 0.008)
    s.part(CAB, "window_frames", frames, "track", 0.004)
    s.part(CAB, "patches", red, "accent", 0.004)
    s.part(CAB, "seams", seams, "track", solid=False)
    s.part(CAB, "studs", bolt_heads(bmesh.new(), dots, "x", 0.03, 0.022), "track", solid=False)
    brow = prism_x(bmesh.new(), [(-0.82, 3.19), (-0.6, 3.39), (-0.46, 3.37), (-0.64, 3.17)], -0.86, 0.86)
    s.part(CAB, "brow", brow, "paint", 0.016)
    lamps, lenses = bmesh.new(), bmesh.new()
    for k in range(6):
        x = -0.65 + 0.26 * k
        bm_cylinder((x, 3.39, -0.72), "z", 0.105, 0.2, segments=16, bm=lamps)
        bm_cylinder((x, 3.39, -0.83), "z", 0.078, 0.04, segments=16, bm=lenses)
    box(lamps, (-0.76, 3.24, -0.72), (0.76, 3.32, -0.54))
    s.part(CAB, "roof_lamps", lamps, "track", 0.014)
    s.part(CAB, "roof_lenses", lenses, "glass", 0.008)
    seat = bm_cylinder((0.0, (ROOF + FOOT[1]) / 2, FOOT[2]), "y", 0.46, FOOT[1] - ROOF, segments=28)
    s.part(CAB, "turret_seat", seat, "track", 0.018)
    # The cannon's hoses come up the back of the cab to the turret's seat.
    feeds = both(lambda side, bm: bm_pipe(bm, [(side * 0.36, 3.46, 0.56), (side * 0.44, ROOF + 0.07, 0.76),
                                                (side * 0.4, 2.98, 0.94)], 0.055, segments=10, bend=0.14))
    s.part(CAB, "feed_hoses", feeds, "glass")


def build_cab_walls(s):
    """The lower cab, part of the hull: four walls round the core, open above
    and below, and what is painted on them."""
    walls, red, seams, dots = bmesh.new(), bmesh.new(), bmesh.new(), []
    front, back, half, c = CAB_LEVELS[0][2], CAB_BACK, CAB_LEVELS[0][1], CORNER
    box(walls, (-half + c, 1.5, front), (half - c, SEAM, front + c))
    box(walls, (-half + c, 1.5, back - c), (half - c, SEAM, back))
    for side in (-1, 1):
        box(walls, (side * (half - c), 1.5, front + c), (side * half, SEAM, back - c))
        for z, inward in ((front, c), (back, -c)):
            corner = [(side * (half - c), z), (side * half, z + inward), (side * (half - c), z + inward)]
            bm_prism(corner, "y", 1.5, SEAM, bm=walls)
        side_plate(red, side, ((-0.86, 1.9), (-0.62, 2.44), (-0.24, 2.38), (0.02, 2.0), (-0.4, 1.74)), -0.02, 0.006)
        side_plate(red, side, ((0.38, 1.52), (0.52, 2.02), (0.82, 2.14), (0.82, 1.52)), -0.02, 0.006)
        side_plate(red, side, ((0.08, 2.28), (0.8, 2.4), (0.8, 2.48), (0.08, 2.48)), -0.02, 0.006)
        side_plate(seams, side, ((0.02, 1.56), (0.06, 1.56), (0.06, SEAM), (0.02, SEAM)), -0.02, 0.01)
        side_plate(seams, side, ((0.14, 2.4), (0.34, 2.4), (0.34, 2.47), (0.14, 2.47)), -0.02, 0.035)
        dots += [(side * (half + 0.008), y, z) for y, z in ((1.6, -0.86), (2.4, -0.86), (1.6, 0.74))]
    s.part(HULL, "cab_walls", walls, "paint", 0.03)
    s.part(HULL, "cab_patches", red, "accent", 0.004)
    s.part(HULL, "cab_seams", seams, "track", solid=False)
    s.part(HULL, "cab_studs", bolt_heads(bmesh.new(), dots, "x", 0.03, 0.022), "track", solid=False)


# --- The turret and the cannon ---------------------------------------------------

def octagon(z, radius, y=GUN_Y):
    step = math.pi / 4
    return [(radius * math.cos(step * (k + 0.5)), y + radius * math.sin(step * (k + 0.5)), z) for k in range(8)]


def octagons(*stations, bm=None):
    return bm_sweep(bm or bmesh.new(), [octagon(z, r) for z, r in stations])


def build_cannon(s):
    z0, y = FOOT[2], GUN_Y
    saddle = prism_x(bmesh.new(), [(z0 - 0.32, 3.5), (z0 - 0.2, 3.62), (z0 + 0.4, 3.62), (z0 + 0.52, 3.5)],
                     -0.34, 0.34)
    s.part(TURRET, "saddle", saddle, "paint", 0.022)

    s.part(TURRET, "trunnion", bm_cylinder((0.0, y - 0.22, GUN_Z), "x", 0.09, 0.72, segments=14), "steel", 0.014)
    s.part(TURRET, "cradle", box(bmesh.new(), (-0.2, 3.52, GUN_Z - 0.3), (0.2, y - 0.2, GUN_Z + 0.3)), "track", 0.02)
    # A faceted body, fatter at the front half, and a narrower eight-sided barrel.
    s.part(TURRET, "body", octagons((-0.52, 0.27), (-0.34, 0.33), (0.5, 0.33), (0.66, 0.28)), "paint", 0.022)
    s.part(TURRET, "tail", octagons((0.62, 0.275), (1.6, 0.265), (1.74, 0.2)), "paint", 0.022)
    s.part(TURRET, "neck", octagons((-0.64, 0.29), (-0.5, 0.29)), "panel", 0.016)
    s.part(GUN, "barrel", octagons((-1.42, 0.185), (-0.6, 0.185)), "panel", 0.01)
    s.part(GUN, "mouth", octagons((-1.5, 0.215), (-1.3, 0.215)), "steel", 0.016)
    s.part(GUN, "bore", octagons((-1.512, 0.16), (-1.48, 0.16)), "rubber", 0.004)
    red, black, slots = bmesh.new(), bmesh.new(), bmesh.new()
    octagons((0.22, 0.337), (0.52, 0.337), bm=red)
    octagons((0.74, 0.279), (0.92, 0.278), bm=red)
    octagons((1.52, 0.273), (1.6, 0.272), (1.745, 0.204), bm=red)
    for z in (1.0, 1.32):
        octagons((z, 0.292), (z + 0.18, 0.292), bm=black)
    for side in (-1, 1):
        for z in (-0.28, -0.06):
            box(slots, (side * 0.28, y - 0.08, z), (side * 0.318, y + 0.01, z + 0.16))
        box(slots, (side * 0.29, y + 0.04, 0.56), (side * 0.325, y + 0.1, 0.62))
    s.part(TURRET, "red_bands", red, "accent", 0.008)
    s.part(TURRET, "black_bands", black, "track", 0.012)
    s.part(TURRET, "slots", slots, "track", solid=False)
    rail = bmesh.new()
    box(rail, (-0.09, y + 0.28, -0.1), (0.09, y + 0.38, 0.62))
    for k in range(6):
        box(rail, (-0.065, y + 0.38, -0.06 + 0.115 * k), (0.065, y + 0.43, -0.01 + 0.115 * k))
    s.part(TURRET, "rail", rail, "track", 0.008)
    s.part(TURRET, "pin", bm_tube(bmesh.new(), (0.06, y + 0.22, 1.5), (0.06, y + 0.44, 1.52), 0.025, segments=8),
           "track", solid=False)
    hoses = both(lambda side, bm: bm_pipe(bm, [(side * 0.22, y - 0.2, -0.24), (side * 0.43, y - 0.36, 0.0),
                                                (side * 0.38, 3.54, 0.52)], 0.055,
                                          segments=10, bend=0.22))
    s.part(TURRET, "hoses", hoses, "glass")


# Where the barrel meets the neck, on the cannon's axis as drawn: it elevates
# about this point.
HINGE = (0.0, GUN_Y, -0.58)
ELEVATION = (-8, 40)
CANNON = ("body", "tail", "neck", "red_bands", "black_bands", "slots", "rail", "pin", "barrel", "mouth", "bore")


def set_cannon():
    """Draws the cannon out long and slim, then lifts the muzzle about the
    trunnion; the hoses and the mount are drawn where they lie. Returns the
    hinge in its final place."""
    axis = b(0.0, GUN_Y, GUN_Z)
    slim = (Matrix.Translation(axis) @ Matrix.Diagonal((GUN_GIRTH, GUN_LENGTH, GUN_GIRTH, 1.0))
            @ Matrix.Translation(-axis))
    pivot = b(0.0, GUN_Y - 0.22, GUN_Z)
    turn = (Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(GUN_TILT), 4, "X")
            @ Matrix.Translation(-pivot))
    for type_id in (TURRET, GUN):
        for obj in bpy.data.collections[type_id].objects:
            if obj.name.split(".")[1] in CANNON:
                obj.data.transform(turn @ slim)
    return tuple(to_game(turn @ slim @ b(*HINGE)))


def build(s):
    build_wheel(s)
    build_chassis(s)
    build_fenders(s)
    build_hood(s)
    build_ram(s)
    build_skull(s)
    build_winch(s)
    build_back(s)
    build_cab_walls(s)
    build_cab(s)
    build_cannon(s)
    return set_cannon()


# --- Ports, joints, volumes and placements ----------------------------------------

def declare_ports(s):
    s.port(CAB, "roof", (-1, 6, 0), FOOT, (0, 1, 0), (0, 0, -1))
    s.port(HULL, "rear", (-1, 2, 5), (0.0, 1.27, 2.98), (0, 0, 1), (0, 1, 0))


def declare_joints(s, hinge):
    s.pivot(TURRET, FOOT, (0, 1, 0), -180, 180, parent=CAB)
    s.pivot(GUN, hinge, (1, 0, 0), *ELEVATION, parent=TURRET)


def islands(mesh):
    """The vertices of each connected piece of a mesh."""
    parent = list(range(len(mesh.vertices)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for edge in mesh.edges:
        parent[find(edge.vertices[0])] = find(edge.vertices[1])
    groups = {}
    for v in mesh.vertices:
        groups.setdefault(find(v.index), []).append(v.co)
    return list(groups.values())


def region(type_id, name, points):
    """Which occupancy shape a piece of a part belongs to."""
    if type_id != HULL:
        return "all"
    centre = sum(points, Vector()) / len(points)
    side, end = "r" if centre.x > 0 else "l", "front" if centre.z < 0 else "rear"
    kind = name.split("_")[0]
    if kind == "fender":
        return f"fender_{end}_{side}"
    if kind in ("ram", "skull"):
        return "ram"
    if kind in ("bumper", "winch", "hooks"):
        return "winch"
    if kind in ("tank", "stacks", "stack"):
        return "tank" if kind == "tank" else "stacks"
    return "body_front" if centre.z < -0.9 else "body_rear" if centre.z > 0.9 else "body"


def occupancy_shape(points, limit=60):
    bm = bm_points(points)
    result = bmesh.ops.convex_hull(bm, input=list(bm.verts))
    corners = len({v for f in result["geom"] if isinstance(f, bmesh.types.BMFace) for v in f.verts})
    bm.free()
    low = [min(p[i] for p in points) for i in range(3)]
    high = [max(p[i] for p in points) for i in range(3)]
    if corners > limit or min(high[i] - low[i] for i in range(3)) < 0.01:
        return bm_points(box_corners([low[i] - 0.005 for i in range(3)], [high[i] + 0.005 for i in range(3)]))
    return bm_points(points)


def declare_volumes(s):
    for type_id in BUILD_ORDER:
        groups = {}
        for obj in part_objects(type_id):
            for piece in islands(obj.data):
                points = [to_game(obj.matrix_world @ co) for co in piece]
                groups.setdefault(region(type_id, obj.name.split(".")[1], points), []).extend(map(tuple, points))
        for group, points in groups.items():
            s.occupancy(type_id, occupancy_shape(points), group)

    hub = (-HUB_X, HUB, FRONT_Z)
    s.keep_clear_cylinder(WHEEL, "spin_travel", hub, (1, 0, 0), 1.15, 0.9)
    # Smaller than the tyre, so the wheel's cubes stop under the fenders.
    s.proxy(WHEEL, bm_cylinder(hub, "x", 0.8, 2 * HALF_TYRE, segments=32))
    s.proxy(GUN, bm_box((-0.5, 4.0, -2.0), (0.5, 4.5, -1.0)))
    s.proxy(TURRET, bm_box((-0.5, 3.5, -0.5), (0.5, 4.0, 2.0)))
    s.proxy(TURRET, bm_box((-0.5, 4.0, -0.5), (0.5, 4.5, 1.5)))
    s.proxy(CAB, bm_box((-1.0, 2.5, -1.0), (1.0, 3.5, 0.6)))
    # The hull keeps inside the wheels' cubes; what hangs over them joins in.
    for low, high in (((-0.5, 1.0, -3.0), (0.5, 1.5, 3.0)),
                      ((-1.0, 1.0, -1.0), (-0.5, 2.5, 1.0)), ((0.5, 1.0, -1.0), (1.0, 2.5, 1.0)),
                      ((-1.0, 1.5, -3.0), (1.0, 2.5, -1.0)), ((-1.0, 2.5, -3.0), (1.0, 3.0, -2.5)),
                      ((-1.0, 1.5, 1.0), (1.0, 2.5, 3.0)), ((-0.5, 2.5, 1.0), (0.5, 3.0, 3.0)),
                      ((-1.0, 2.5, 1.0), (-0.5, 3.0, 2.0)), ((0.5, 2.5, 1.0), (1.0, 3.0, 2.0)),
                      ((-1.0, 3.0, 1.5), (-0.5, 3.5, 2.0))):
        s.proxy(HULL, bm_box(low, high))


def place_modules(s):
    """Places each type where the pipeline will find its cubes."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    back = round((REAR_Z - FRONT_Z) / CELL)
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
        deep = max(c[2] for c in cubes) - origin[2]
        for behind in (0, back):
            s.place(WHEEL, (origin[0], origin[1], origin[2] + behind), FORWARD)
            s.place(WHEEL, (-origin[0] - 1, origin[1], origin[2] + behind + deep), BACKWARD)
            for c in cubes:
                claimed[(c[0], c[1], c[2] + behind)] = WHEEL
                claimed[(-c[0] - 1, c[1], c[2] + behind)] = WHEEL


# --- The look ----------------------------------------------------------------------

# The colours of the board: ochre with red patches, rust and dark iron, a bone skull.
PALETTE = {"paint": (0.84, 0.62, 0.30), "panel": (0.38, 0.21, 0.14), "steel": (0.52, 0.32, 0.19),
           "track": (0.17, 0.13, 0.12), "rubber": (0.18, 0.15, 0.16), "accent": (0.76, 0.15, 0.09),
           "marking": (0.80, 0.62, 0.40), "glass": (0.20, 0.44, 0.42), "lamp": (1.0, 0.82, 0.45),
           "ground": (0.90, 0.90, 0.92)}


def place_wheels():
    """Draws the other three wheels, the right ones turned half round."""
    originals = list(bpy.data.collections[WHEEL].objects)
    pivot = b(-HUB_X, HUB, FRONT_Z)
    for side, z in ((-1, REAR_Z), (1, FRONT_Z), (1, REAR_Z)):
        turn = Matrix.Rotation(math.pi, 4, "Z") if side > 0 else Matrix.Identity(4)
        matrix = Matrix.Translation(b(side * HUB_X, HUB, z)) @ turn @ Matrix.Translation(-pivot)
        for obj in originals:
            copy = obj.copy()
            copy.matrix_world = matrix @ obj.matrix_world
            bpy.context.scene.collection.objects.link(copy)


def look(folder):
    folder = Path(folder).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    cel_preview.PALETTE.update(PALETTE)
    cel_preview.WEAR.clear()
    cel_preview.STYLE.update(sky=((0.99, 0.99, 1.0), (0.95, 0.95, 0.97)), sun=(1.0, 0.99, 0.97), ambient=0.3,
                             fog_amount=0.0, dirt=0.12, shadow=(0.58, 0.48, 0.56), ink=(0.06, 0.04, 0.04))
    place_wheels()
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = cel_preview.SAMPLES
    scene.render.resolution_x, scene.render.resolution_y = 1344, 896
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    objects = [o for o in scene.objects if o.type == "MESH" and not o.hide_render]
    lo, hi = cel_preview.bounds(objects)
    cam = cel_preview.camera(scene)
    ground = cel_preview.setting(scene)
    cel_preview.dress(objects, 100.0)
    ground.data.materials.append(cel_preview.toon("ground", 80, 100.0))
    for view in ("front", "side", "top"):
        cel_preview.frame(cam, view, lo, hi)
        cel_preview.render(scene, folder / f"raider-{view}.png")
    cam.data.type = "PERSP"
    cam.data.lens = 70.0
    target = b(0.0, 2.15, -0.3)
    # "board" looks as the chosen picture does; "rear" shows what it does not.
    for name, eye in (("board", (-13.2, 4.0, -10.9)), ("rear", (12.0, 6.0, 12.8))):
        cam.location = b(*eye)
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        cel_preview.render(scene, folder / f"raider-{name}.png")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    s = BaseBuild("raider", MODELS, MODELS_RES, LAYOUT, BLEND)
    hinge = build(s)
    if "--look" in options:
        look(options["--look"])
        return
    declare_ports(s)
    declare_joints(s, hinge)
    declare_volumes(s)
    place_modules(s)
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {t: 0.3 for t in ARM_TYPES})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
