"""Build the turbine truck: a tall four-wheeled war truck with huge tyres, a
toothed plough, an engine hood with side exhausts, an armoured cab, a boiler
body with a roof rack, and on the cab's roof a battery of two cannons under a
radial turbine. An original design; no reference picture is copied.

  blender -b --factory-startup -P art/turbine_truck/build_turbine_truck.py
      builds the base through art/shared/base_pipeline.py;
  ... -- --preview=<folder>
      renders the uncut model into <folder> and stops.

Coordinates are Godot's: x right, y up, -z forward, in metres, cell (x, y, z)
spanning [x, x + 1] * 0.5 on each axis. Module types:
  - turbine_chassis: the frame, axles, plough and steps (body);
  - turbine_cab: the hood with its engine, the cab and the front mudguards
    (body);
  - turbine_hold: the boiler body, the rack and the rear mudguards (body);
  - turbine_wheel: one wheel, drawn four times;
  - turbine_battery: the two cannons and the turbine, an add-on on the roof.
"""

import math
import sys
from pathlib import Path

import bmesh
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
sys.path.insert(0, str(PROJECT / "art" / "shared"))
import bpy  # noqa: E402
import cel_preview  # noqa: E402
from base_pipeline import (BACKWARD, CELL, FORWARD, BaseBuild, bm_points, box_corners, find_cubes,  # noqa: E402
                           run_main)
from cel_preview import render_preview  # noqa: E402
from modelling import (bm_box, bm_cylinder, bm_lathe, bm_oriented_box, bm_pipe, bm_prism, bm_tube,  # noqa: E402
                       bolt_heads, box, coil_over, godot)

MODELS = PROJECT / "game" / "data" / "models" / "turbine_truck"
MODELS_RES = "res://data/models/turbine_truck"
LAYOUT = HERE / "turbine_truck_layout.json"
BLEND = HERE / "turbine_truck.blend"

CHASSIS, CAB, HOLD = "turbine_chassis", "turbine_cab", "turbine_hold"
WHEEL, BATTERY = "turbine_wheel", "turbine_battery"
BUILD_ORDER = [WHEEL, BATTERY, CAB, HOLD, CHASSIS]
BODY_TYPES = [CHASSIS, CAB, HOLD]
CORE_CELLS = [(x, y, z) for x in (-1, 0) for y in (2, 3) for z in (-1, 0)]

RADIUS, HALF_TYRE, TRAVEL = 0.85, 0.27, 0.15
HUB_X, FRONT_Z, REAR_Z = 1.25, -2.0, 2.0
# The hub stands at the middle of the wheel's cubes, where the game turns it
# (RobotModule.footprint_center), and the tyre's radius is its height. The
# wheel is drawn at RADIUS round a hub that high, then brought to HUB_Y.
HUB_Y = 0.75
ROOF = 3.5

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
    if type_id == WHEEL:
        shrink = HUB_Y / RADIUS
        for v in bm.verts:
            v.co.y = -FRONT_Z + (v.co.y + FRONT_Z) * shrink
            v.co.z = HUB_Y + (v.co.z - RADIUS) * shrink
    GROUPS.setdefault((type_id, group), []).extend(tuple(godot(v.co)) for v in bm.verts)
    s.part(type_id, name, bm, slot, bevel, solid)


def both(make):
    """One part drawn on both sides: make(side, bm) adds side -1 or 1."""
    bm = bmesh.new()
    for side in (-1, 1):
        make(side, bm)
    return bm


def span(bm, x0, x1, y0, y1, z0, z1):
    return box(bm, (min(x0, x1), y0, z0), (max(x0, x1), y1, z1))


def studs(s, type_id, group, name, points, axis, radius=0.026):
    put(s, type_id, group, name, bolt_heads(bmesh.new(), points, axis, radius, 0.022), "steel", solid=False)


# --- The wheel (the front left one; the others are copies) -----------------------

def build_wheel(s):
    hub = (-HUB_X, RADIUS, FRONT_Z)
    tyre = [(0.46, -0.24), (0.66, -0.27), (0.76, -0.24), (0.79, -0.18), (0.79, 0.18), (0.76, 0.24), (0.66, 0.27),
            (0.46, 0.24)]
    put(s, WHEEL, "wheel", "tyre", bm_lathe(bmesh.new(), hub, tyre, 36), "rubber")
    tread = bmesh.new()
    for k in range(18):
        a = 2 * math.pi * k / 18
        for side in (-1, 1):
            b_ = a + side * math.pi / 36
            radial = Vector((0.0, math.cos(b_), math.sin(b_)))
            around = Vector((0.0, -math.sin(b_), math.cos(b_)))
            across = (Vector((1.0, 0.0, 0.0)) + around * side * 0.45).normalized()
            centre = Vector(hub) + radial * 0.805 + Vector((side * 0.135, 0.0, 0.0))
            bm_oriented_box(tread, centre, (across * 0.135, around * 0.055, radial * 0.042))
    put(s, WHEEL, "wheel", "tread", tread, "rubber", 0.012)
    rim = [(0.2, -0.16), (0.4, -0.2), (0.47, -0.25), (0.49, -0.2), (0.47, 0.2), (0.2, 0.16)]
    put(s, WHEEL, "wheel", "rim", bm_lathe(bmesh.new(), hub, rim, 32), "steel")
    face = -HUB_X - 0.2
    put(s, WHEEL, "wheel", "spindle", bm_cylinder((-HUB_X + 0.01, RADIUS, FRONT_Z), "x", 0.21, 0.22, segments=16),
        "steel", 0.01)
    put(s, WHEEL, "wheel", "hub", bm_cylinder((face - 0.01, RADIUS, FRONT_Z), "x", 0.215, 0.2, segments=16), "track",
        0.015)
    put(s, WHEEL, "wheel", "cap", bm_cylinder((face - 0.13, RADIUS, FRONT_Z), "x", 0.085, 0.08, segments=8), "accent",
        0.008)
    studs(s, WHEEL, "wheel", "lugs", [(-HUB_X - 0.17, RADIUS + 0.28 * math.cos(math.pi * k / 4),
                                       FRONT_Z + 0.28 * math.sin(math.pi * k / 4)) for k in range(8)], "x", 0.035)


# --- The chassis -----------------------------------------------------------------

def build_chassis(s):
    # The rails stop at the core's cells; the bay's sides carry the frame past them.
    rails = bmesh.new()
    for x in (-1, 1):
        for z0, z1 in ((-3.05, -0.506), (0.506, 2.95)):
            span(rails, x * 0.28, x * 0.5, 1.2, 1.55, z0, z1)
    put(s, CHASSIS, "frame", "rails", rails, "track", 0.025)
    cross = bmesh.new()
    for z in (-2.9, -0.8, 0.8, 2.85):
        span(cross, -0.3, 0.3, 1.24, 1.5, z - 0.08, z + 0.08)
    put(s, CHASSIS, "frame", "crossmembers", cross, "track", 0.02)
    put(s, CHASSIS, "frame", "core_bay", both(lambda x, bm: span(bm, x * 0.5, x * 0.92, 1.05, 2.0, -0.6, 0.6)),
        "panel", 0.035)
    put(s, CHASSIS, "frame", "belly", box(bmesh.new(), (-0.52, 0.9, -0.55), (0.52, 0.994, 0.55)), "steel", 0.015)
    put(s, CHASSIS, "frame", "belly_straps", both(lambda x, bm: span(bm, x * 0.506, x * 0.56, 0.9, 1.22, -0.4, 0.4)),
        "track", 0.012)
    for name, z in (("front", FRONT_Z), ("rear", REAR_Z)):
        # Two half shafts, so that each end is checked against its own hub.
        shafts = bm_cylinder((-0.575, HUB_Y, z), "x", 0.11, 1.15, segments=14)
        bm_cylinder((0.575, HUB_Y, z), "x", 0.11, 1.15, segments=14, bm=shafts)
        put(s, CHASSIS, f"axle_{name}", f"axle_{name}", shafts, "steel")
        put(s, CHASSIS, f"axle_{name}", f"diff_{name}", bm_cylinder((0.0, HUB_Y, z), "z", 0.27, 0.3, segments=18),
            "track", 0.04)
        spring = {}
        for x in (-0.4, 0.4):
            # The seat that carries the spring off the axle.
            parts = box(bmesh.new(), (x - 0.09, HUB_Y - 0.05, z), (x + 0.09, HUB_Y + 0.05, z + 0.28))
            bm_tube(parts, (x, HUB_Y, z + 0.2), (x, 1.25, z + 0.2), 0.05, segments=10)
            for k in range(6):
                bm_cylinder((x, 0.84 + 0.066 * k, z + 0.2), "y", 0.105, 0.022, segments=14, bm=parts)
            put(s, CHASSIS, f"axle_{name}", f"spring_{name}_{int(x > 0)}", parts, "accent", solid=False)

    # The plough: a curved blade with teeth, on two arms from the rails.
    blade = [(-3.42, 0.42), (-3.62, 0.42), (-3.52, 0.9), (-3.5, 1.5), (-3.36, 1.5), (-3.38, 0.9)]
    put(s, CHASSIS, "plough", "blade", bm_prism(blade, "x", -1.45, 1.45), "steel", 0.02)
    teeth = bmesh.new()
    for k in range(11):
        x = -1.3 + 0.26 * k
        bm_tube(teeth, (x, 0.48, -3.55), (x, 0.3, -3.88), 0.075, segments=6, radius_end=0.01)
    put(s, CHASSIS, "plough", "teeth", teeth, "panel", 0.006)
    put(s, CHASSIS, "plough", "lip", bm_tube(bmesh.new(), (-1.45, 1.5, -3.43), (1.45, 1.5, -3.43), 0.06, segments=10),
        "track")
    put(s, CHASSIS, "plough", "arms", both(lambda x, bm: span(bm, x * 0.3, x * 0.48, 1.22, 1.46, -3.4, -3.0)), "track",
        0.02)
    ribs = bmesh.new()
    for x in (-1.0, -0.34, 0.34, 1.0):
        bm_prism([(-3.66, 0.6), (-3.56, 0.6), (-3.52, 1.46), (-3.6, 1.46)], "x", x - 0.05, x + 0.05, bm=ribs)
    put(s, CHASSIS, "plough", "ribs", ribs, "paint", 0.012)
    studs(s, CHASSIS, "plough", "blade_studs", [(-1.36 + 0.34 * k, 1.36, -3.515) for k in range(9)], "z", 0.04)
    rack = bmesh.new()
    for x in (-0.9, -0.45, 0.0, 0.45, 0.9):
        bm_tube(rack, (x, 1.52, -3.42), (x, 1.98, -3.46), 0.04, segments=8, radius_end=0.01)
    put(s, CHASSIS, "plough", "spikes", rack, "steel", solid=False)

    put(s, CHASSIS, "rear", "bumper", box(bmesh.new(), (-0.95, 1.1, 2.93), (0.95, 1.4, 3.12)), "track", 0.035)
    put(s, CHASSIS, "rear", "hitch", bm_cylinder((0.0, 1.22, 3.18), "z", 0.09, 0.14, segments=12), "steel", 0.01)
    put(s, CHASSIS, "rear", "lamps", both(lambda x, bm: span(bm, x * 0.68, x * 0.88, 1.17, 1.33, 3.12, 3.15)), "lamp",
        solid=False)
    # A fuel tank and a step each side, between the wheels.
    for x, name in ((-1, "left"), (1, "right")):
        put(s, CHASSIS, f"tank_{name}", f"tank_{name}",
            bm_cylinder((x * 1.13, 1.38, 0.05), "z", 0.3, 1.3, segments=20), "panel", 0.04)
        bands = bmesh.new()
        for z in (-0.4, 0.5):
            bm_cylinder((x * 1.13, 1.38, z), "z", 0.315, 0.07, segments=20, bm=bands)
            span(bands, x * 0.9, x * 1.02, 1.3, 1.46, z - 0.035, z + 0.035)
        put(s, CHASSIS, f"tank_{name}", f"tank_bands_{name}", bands, "track", 0.008)
        put(s, CHASSIS, f"tank_{name}", f"step_{name}",
            span(bmesh.new(), x * 0.95, x * 1.45, 0.9, 0.98, -0.55, 0.65), "track", 0.012)
        put(s, CHASSIS, f"tank_{name}", f"step_hangers_{name}",
            span(span(bmesh.new(), x * 1.0, x * 1.06, 0.96, 1.12, -0.45, -0.37), x * 1.0, x * 1.06, 0.96, 1.12, 0.47,
                 0.55), "steel")


# --- The cab and the hood --------------------------------------------------------

def build_cab(s):
    hood = [(-3.0, 2.0), (-1.25, 2.0), (-1.25, 2.75), (-2.85, 2.66), (-3.0, 2.5)]
    put(s, CAB, "hood", "hood", bm_prism(hood, "x", -0.6, 0.6), "paint", 0.04)
    put(s, CAB, "hood", "firewall_box", box(bmesh.new(), (-0.5, 2.0, -2.7), (0.5, 2.06, -1.25)), "track", 0.03)
    put(s, CAB, "hood", "radiator", box(bmesh.new(), (-0.54, 2.06, -3.07), (0.54, 2.56, -2.99)), "track", 0.02)
    bars = bmesh.new()
    for k in range(9):
        x = -0.44 + 0.11 * k
        bm_tube(bars, (x, 2.1, -3.09), (x, 2.52, -3.09), 0.022, segments=6)
    put(s, CAB, "hood", "grille", bars, "steel", solid=False)
    # The blower standing out of the hood.
    put(s, CAB, "blower", "blower_base", box(bmesh.new(), (-0.3, 2.68, -2.45), (0.3, 2.9, -1.85)), "steel", 0.04)
    put(s, CAB, "blower", "scoop", box(bmesh.new(), (-0.34, 2.9, -2.55), (0.34, 3.16, -1.95)), "panel", 0.07)
    put(s, CAB, "blower", "scoop_mouth", box(bmesh.new(), (-0.27, 2.94, -2.58), (0.27, 3.1, -2.55)), "track")
    put(s, CAB, "blower", "belt_wheels",
        bm_cylinder((0.0, 2.8, -2.52), "z", 0.13, 0.1, segments=18,
                    bm=bm_cylinder((0.0, 2.56, -3.12), "z", 0.09, 0.08, segments=14)), "steel", 0.008, solid=False)
    # Engine heads and exhausts on both flanks of the hood.
    put(s, CAB, "engine", "heads", both(lambda x, bm: span(bm, x * 0.58, x * 0.74, 2.14, 2.44, -2.6, -1.55)), "accent",
        0.05)
    for x, name in ((-1, "left"), (1, "right")):
        pipes = bmesh.new()
        for z in (-2.45, -2.15, -1.85):
            bm_pipe(pipes, [(x * 0.68, 2.24, z), (x * 0.86, 2.2, z), (x * 0.9, 2.12, z + 0.18)], 0.055, segments=10,
                    bend=0.08)
        bm_pipe(pipes, [(x * 0.9, 2.12, -2.35), (x * 0.92, 2.1, -1.45), (x * 1.04, 2.16, -1.3), (x * 1.05, 2.9, -1.3)],
                0.09, segments=14, bend=0.14)
        put(s, CAB, f"exhaust_{name}", f"exhaust_{name}", pipes, "steel", solid=False)

    body = [(-1.25, 2.0), (0.012, 2.0), (0.012, ROOF), (-0.95, ROOF), (-1.25, 3.05)]
    put(s, CAB, "cab", "cab", bm_prism(body, "x", -0.98, 0.98), "paint", 0.045)
    frame = bm_prism([(-1.275, 3.02), (-1.235, 3.02), (-0.955, 3.44), (-0.995, 3.44)], "x", -0.86, 0.86)
    put(s, CAB, "cab", "windscreen_frame", frame, "track", 0.008)
    glass = both(lambda x, bm: bm_prism([(-1.29, 3.06), (-1.27, 3.06), (-1.015, 3.41), (-1.035, 3.41)], "x",
                                        min(x * 0.08, x * 0.78), max(x * 0.08, x * 0.78), bm=bm))
    put(s, CAB, "cab", "windscreen", glass, "glass", solid=False)
    put(s, CAB, "cab", "visor", bm_prism([(-1.3, 3.4), (-0.9, 3.45), (-0.9, 3.52), (-1.32, 3.47)], "x", -1.0, 1.0),
        "steel", 0.012)
    put(s, CAB, "cab", "side_windows", both(lambda x, bm: span(bm, x * 0.975, x * 0.995, 2.72, 3.22, -0.9, -0.3)),
        "glass", solid=False)
    bars = bmesh.new()
    for x in (-1, 1):
        for z in (-0.78, -0.6, -0.42):
            bm_tube(bars, (x * 1.0, 2.68, z), (x * 1.0, 3.26, z), 0.02, segments=6)
    put(s, CAB, "cab", "window_bars", bars, "steel", solid=False)
    doors = both(lambda x, bm: span(bm, x * 0.975, x * 1.02, 2.08, 2.66, -0.98, -0.3))
    put(s, CAB, "cab", "doors", doors, "panel", 0.015)
    studs(s, CAB, "cab", "door_studs", [(x * 1.03, y, z) for x in (-1, 1) for y in (2.15, 2.58)
                                        for z in (-0.9, -0.38)], "x", 0.032)
    ladder = bmesh.new()
    for z in (-0.24, -0.04):
        bm_tube(ladder, (-1.07, 2.02, z), (-1.07, 3.46, z), 0.03, segments=8)
    for k in range(6):
        y = 2.14 + 0.24 * k
        bm_tube(ladder, (-1.07, y, -0.24), (-1.07, y, -0.04), 0.022, segments=6)
        if k in (0, 5):
            bm_tube(ladder, (-0.97, y, -0.14), (-1.07, y, -0.14), 0.022, segments=6)
    put(s, CAB, "cab", "ladder", ladder, "steel", solid=False)
    lamps, lenses = bmesh.new(), bmesh.new()
    for x in (-0.72, -0.44, 0.44, 0.72):
        bm_cylinder((x, 3.57, -1.0), "z", 0.1, 0.14, segments=14, bm=lamps)
        bm_cylinder((x, 3.57, -1.08), "z", 0.078, 0.025, segments=14, bm=lenses)
    put(s, CAB, "cab", "roof_lamps", lamps, "track", 0.01, solid=False)
    put(s, CAB, "cab", "roof_lenses", lenses, "lamp", solid=False)
    # Mudguards over the front wheels, above their travel.
    flare = [(-2.95, 2.006), (-2.7, 2.14), (-1.4, 2.14), (-1.12, 2.006), (-1.12, 2.1), (-1.38, 2.24),
             (-2.72, 2.24), (-2.95, 2.1)]
    put(s, CAB, "flares", "front_flares",
        both(lambda x, bm: bm_prism(flare, "x", min(x * 0.6, x * 1.56), max(x * 0.6, x * 1.56), bm=bm)), "panel", 0.02)
    put(s, CAB, "flares", "headlamp_pods", both(lambda x, bm: span(bm, x * 1.1, x * 1.45, 2.16, 2.4, -2.82, -2.6)),
        "track", 0.03)
    put(s, CAB, "flares", "headlamps", both(lambda x, bm: bm_cylinder((x * 1.275, 2.28, -2.84), "z", 0.09, 0.04,
                                                                      segments=16, bm=bm)), "lamp", solid=False)
    spikes = bmesh.new()
    for x in (-1, 1):
        for z in (-2.4, -2.0, -1.6):
            bm_tube(spikes, (x * 1.54, 2.19, z), (x * 1.82, 2.26, z), 0.065, segments=8, radius_end=0.008)
    put(s, CAB, "flares", "flare_spikes", spikes, "steel", solid=False)


# --- The boiler body -------------------------------------------------------------

def build_hold(s):
    put(s, HOLD, "deck", "deck", box(bmesh.new(), (-0.95, 2.0, 0.006), (0.95, 2.14, 3.0)), "track", 0.025)
    put(s, HOLD, "boiler", "boiler", bm_cylinder((0.0, 2.72, 1.75), "z", 0.62, 2.3, segments=28), "panel", 0.05)
    put(s, HOLD, "boiler", "smokebox", bm_cylinder((0.0, 2.72, 2.98), "z", 0.5, 0.16, segments=24), "track", 0.03)
    put(s, HOLD, "boiler", "smoke_door", bm_cylinder((0.0, 2.72, 3.08), "z", 0.3, 0.07, segments=20), "steel", 0.015)
    bands = bmesh.new()
    for z in (0.78, 1.45, 2.12, 2.7):
        bm_cylinder((0.0, 2.72, z), "z", 0.645, 0.1, segments=28, bm=bands)
    put(s, HOLD, "boiler", "boiler_bands", bands, "steel", 0.012)
    put(s, HOLD, "boiler", "cradles", both(lambda x, bm: span(bm, x * 0.3, x * 0.62, 2.12, 2.32, 0.5, 3.0)), "track",
        0.025)
    # Spoked drive wheels on the boiler's flanks.
    for x, name in ((-1, "left"), (1, "right")):
        rims, spokes = bmesh.new(), bmesh.new()
        for z in (0.85, 1.6, 2.35):
            bm_lathe(rims, (x * 0.76, 2.44, z), [(0.24, -0.05), (0.32, -0.05), (0.32, 0.05), (0.24, 0.05)], 20, out=x)
            bm_cylinder((x * 0.76, 2.44, z), "x", 0.08, 0.16, segments=10, bm=spokes)
            for k in range(4):
                a = math.pi * k / 4
                d = Vector((0.0, math.cos(a), math.sin(a))) * 0.26
                c = Vector((x * 0.76, 2.44, z))
                bm_tube(spokes, tuple(c - d), tuple(c + d), 0.028, segments=6)
            bm_tube(spokes, (x * 0.55, 2.44, z), (x * 0.76, 2.44, z), 0.06, segments=8)
        put(s, HOLD, f"drivers_{name}", f"driver_rims_{name}", rims, "track", solid=False)
        put(s, HOLD, f"drivers_{name}", f"driver_spokes_{name}", spokes, "steel", solid=False)
        put(s, HOLD, f"drivers_{name}", f"coupling_rod_{name}",
            bm_tube(bmesh.new(), (x * 0.86, 2.34, 0.85), (x * 0.86, 2.34, 2.35), 0.04, segments=8), "accent",
            solid=False)
    # The rack over the boiler with its bedroll and crates.
    posts = bmesh.new()
    for x in (-0.82, 0.82):
        for z in (0.56, 1.6, 2.75):
            bm_tube(posts, (x, 2.1, z), (x, 3.72, z), 0.04, segments=8)
        for y in (3.46, 3.72):
            bm_tube(posts, (x, y, 0.56), (x, y, 2.75), 0.032, segments=8)
    for z in (0.56, 2.75):
        bm_tube(posts, (-0.82, 3.72, z), (0.82, 3.72, z), 0.032, segments=8)
    for z in (0.56, 1.6, 2.75):
        bm_tube(posts, (-0.82, 3.42, z), (0.82, 3.42, z), 0.032, segments=8)
    put(s, HOLD, "rack", "rack", posts, "track", solid=False)
    put(s, HOLD, "rack", "rack_floor", box(bmesh.new(), (-0.84, 3.4, 0.56), (0.84, 3.46, 2.75)), "steel", 0.008)
    put(s, HOLD, "rack", "bedroll", box(bmesh.new(), (-0.7, 3.46, 0.6), (0.5, 3.66, 1.9)), "accent", 0.09,
        solid=False)
    put(s, HOLD, "rack", "pillow", box(bmesh.new(), (-0.5, 3.62, 1.55), (0.3, 3.76, 1.85)), "marking", 0.06,
        solid=False)
    put(s, HOLD, "rack", "crates", box(box(bmesh.new(), (-0.62, 3.46, 2.05), (-0.05, 3.86, 2.62)), (0.08, 3.46, 2.1),
                                       (0.66, 3.74, 2.6)), "panel", 0.035, solid=False)
    flare = [(1.02, 1.9), (1.22, 2.08), (2.78, 2.08), (2.98, 1.9), (2.98, 2.0), (2.8, 2.18), (1.2, 2.18),
             (1.02, 2.0)]
    put(s, HOLD, "flares", "rear_flares",
        both(lambda x, bm: bm_prism(flare, "x", min(x * 0.9, x * 1.56), max(x * 0.9, x * 1.56), bm=bm)), "paint", 0.02)
    spikes = bmesh.new()
    for x in (-1, 1):
        for z in (1.45, 2.0, 2.55):
            bm_tube(spikes, (x * 1.54, 2.13, z), (x * 1.82, 2.2, z), 0.065, segments=8, radius_end=0.008)
    put(s, HOLD, "flares", "rear_flare_spikes", spikes, "steel", solid=False)


# --- The battery on the roof -----------------------------------------------------

def build_battery(s):
    put(s, BATTERY, "mount", "base", box(bmesh.new(), (-0.7, ROOF, -0.75), (0.7, 3.66, 0.2)), "track", 0.035)
    put(s, BATTERY, "mount", "cradle", both(lambda x, bm: bm_prism(
        [(-0.6, 3.64), (0.15, 3.64), (0.0, 4.2), (-0.45, 4.2)], "x", min(x * 0.36, x * 0.5), max(x * 0.36, x * 0.5),
        bm=bm)), "paint", 0.02)
    for x, y, muzzle, name in ((-0.68, 4.2, -3.2, "left"), (0.62, 4.36, -2.9, "right")):
        put(s, BATTERY, f"gun_{name}", f"breech_{name}",
            box(bmesh.new(), (x - 0.18, y - 0.18, -0.6), (x + 0.18, y + 0.18, 0.3)), "panel", 0.05)
        length = -0.55 - muzzle
        put(s, BATTERY, f"gun_{name}", f"barrel_{name}",
            bm_cylinder((x, y, muzzle + length / 2), "z", 0.13, length, segments=20), "steel", 0.008)
        collars = bmesh.new()
        for z, r in ((-0.75, 0.19), (-1.55, 0.165), (muzzle + 0.12, 0.18)):
            bm_cylinder((x, y, z), "z", r, 0.16, segments=20, bm=collars)
        put(s, BATTERY, f"gun_{name}", f"collars_{name}", collars, "track", 0.015)
        put(s, BATTERY, f"gun_{name}", f"bore_{name}",
            bm_cylinder((x, y, muzzle + 0.035), "z", 0.095, 0.012, segments=16), "rubber", solid=False)
        put(s, BATTERY, f"gun_{name}", f"arm_{name}",
            span(bmesh.new(), x, math.copysign(0.45, x), y - 0.22, y + 0.02, -0.35, -0.1), "track", 0.015)
    # The radial turbine between and over the guns.
    centre = (0.0, 4.6, 0.05)
    put(s, BATTERY, "turbine", "casing", bm_cylinder((0.0, 4.6, 0.3), "z", 0.42, 0.5, segments=28), "panel", 0.04)
    put(s, BATTERY, "turbine", "exhaust_cone", bm_cylinder((0.0, 4.6, 0.72), "z", 0.3, 0.34, segments=20,
                                                           radius_end=0.18), "steel", 0.015)
    ring = bmesh.new()
    for k in range(32):
        a0, a1 = 2 * math.pi * k / 32, 2 * math.pi * (k + 1) / 32
        bm_tube(ring, (0.47 * math.cos(a0), 4.6 + 0.47 * math.sin(a0), 0.02),
                (0.47 * math.cos(a1), 4.6 + 0.47 * math.sin(a1), 0.02), 0.05, segments=8)
    put(s, BATTERY, "turbine", "intake_ring", ring, "steel", solid=False)
    blades = bmesh.new()
    for k in range(14):
        a = 2 * math.pi * k / 14
        out = Vector((math.cos(a), math.sin(a), 0.0))
        bm_tube(blades, tuple(Vector(centre) + out * 0.1), tuple(Vector(centre) + out * 0.43), 0.035, segments=6,
                radius_end=0.06)
    put(s, BATTERY, "turbine", "blades", blades, "track", solid=False)
    put(s, BATTERY, "turbine", "spinner", bm_cylinder((0.0, 4.6, -0.08), "z", 0.02, 0.24, segments=16,
                                                      radius_end=0.13), "accent", solid=False)
    put(s, BATTERY, "turbine", "pylon", box(bmesh.new(), (-0.16, 3.64, -0.05), (0.16, 4.22, 0.45)), "track", 0.025)


# --- Armour and clutter ----------------------------------------------------------

def chain(bm, a, b, sag, links=12, radius=0.016):
    """A hanging chain from a to b: one small ring per link, turned in turn."""
    a, b = Vector(a), Vector(b)
    points = [a.lerp(b, k / links) - Vector((0.0, sag * 4 * (k / links) * (1 - k / links), 0.0))
              for k in range(links + 1)]
    for k, (p, q) in enumerate(zip(points, points[1:])):
        along = (q - p).normalized()
        side = along.orthogonal().normalized()
        if k % 2:
            side = along.cross(side)
        ring = [p - along * 0.012 + side * 0.03, q + along * 0.012 + side * 0.03,
                q + along * 0.012 - side * 0.03, p - along * 0.012 - side * 0.03]
        for i in range(4):
            bm_tube(bm, tuple(ring[i]), tuple(ring[(i + 1) % 4]), radius, segments=5)
    return bm


def slats(bm, x, y0, y1, z0, z1, count, width=0.05):
    """Upright armour planks on a flank, every other one a little proud."""
    pitch = (z1 - z0) / count
    for k in range(count):
        proud = 0.012 * (k % 2)
        a = z0 + pitch * k + 0.012
        span(bm, x, x + math.copysign(width + proud, x), y0 + 0.02 * (k % 3), y1 - 0.025 * ((k + 1) % 3), a,
             a + pitch - 0.024)
    return bm


def build_armour(s):
    # The cab: applique plates, a brow of spikes, smoke pots and a horn.
    plates, dots = bmesh.new(), []
    for x in (-1, 1):
        span(plates, x * 0.975, x * 1.035, 3.28, 3.45, -0.95, -0.3)
        dots += [(x * 1.045, 3.365, z) for z in (-0.86, -0.62, -0.38)]
    put(s, CAB, "cab", "brow_plates", plates, "steel", 0.015)
    studs(s, CAB, "cab", "brow_studs", dots, "x", 0.03)
    brow = bmesh.new()
    for k in range(7):
        x = -0.84 + 0.28 * k
        bm_tube(brow, (x, 3.46, -1.29), (x, 3.42, -1.56), 0.05, segments=6, radius_end=0.008)
    put(s, CAB, "cab", "brow_spikes", brow, "steel", solid=False)
    cheeks = both(lambda x, bm: bm_prism([(-1.25, 2.06), (-1.0, 2.06), (-1.0, 2.62), (-1.25, 2.55)], "x",
                                         min(x * 0.62, x * 1.0), max(x * 0.62, x * 1.0), bm=bm))
    put(s, CAB, "cab", "cheek_plates", cheeks, "panel", 0.02)
    studs(s, CAB, "cab", "cheek_studs", [(x * 0.92, y, -1.262) for x in (-1, 1) for y in (2.14, 2.34, 2.5)], "z")

    # The hold: planked flanks, a tail plate, chains, jerrycans and a chimney.
    planks = bmesh.new()
    for x in (-0.95, 0.95):
        slats(planks, x, 2.02, 2.42, 0.56, 2.95, 9)
    put(s, HOLD, "bulwark", "planks", planks, "paint", 0.012)
    rail = both(lambda x, bm: span(bm, x * 0.93, x * 1.06, 2.26, 2.33, 0.54, 2.97))
    put(s, HOLD, "bulwark", "plank_rail", rail, "track", 0.01)
    studs(s, HOLD, "bulwark", "plank_studs", [(x * 1.072, 2.295, 0.66 + 0.265 * k) for x in (-1, 1)
                                              for k in range(9)], "x", 0.028)
    chimney = bm_cylinder((-0.5, 3.55, 2.72), "y", 0.12, 1.0, segments=16)
    bm_cylinder((-0.5, 4.1, 2.72), "y", 0.17, 0.14, segments=16, bm=chimney)
    bm_cylinder((-0.5, 3.75, 2.72), "y", 0.15, 0.07, segments=16, bm=chimney)
    put(s, HOLD, "chimney", "chimney", chimney, "steel", 0.012)
    cans, straps = bmesh.new(), bmesh.new()
    for k in range(3):
        x = -0.55 + 0.4 * k
        box(cans, (x, 2.14, 3.0), (x + 0.3, 2.54, 3.16))
        span(straps, x - 0.01, x + 0.31, 2.38, 2.42, 2.99, 3.17)
    span(straps, -0.62, 0.66, 2.08, 2.14, 2.95, 3.17)
    put(s, HOLD, "cans", "jerrycans", cans, "accent", 0.04)
    put(s, HOLD, "cans", "can_straps", straps, "track", 0.008)
    chains = bmesh.new()
    for x in (-1.1, 1.1):
        chain(chains, (x, 2.3, 0.62), (x, 2.3, 1.75), 0.3)
        chain(chains, (x, 2.3, 1.75), (x, 2.3, 2.9), 0.3)
    put(s, HOLD, "bulwark", "chains", chains, "steel", solid=False)

    # The chassis: skirt boxes fore and aft of the tanks, gussets, tail chains.
    lockers, lids = bmesh.new(), bmesh.new()
    for x in (-1, 1):
        for z0, z1 in ((-1.06, -0.66), (0.72, 0.96)):
            span(lockers, x * 0.49, x * 0.98, 1.08, 1.62, z0, z1)
            span(lids, x * 0.98, x * 1.02, 1.2, 1.54, z0 + 0.05, z1 - 0.05)
    put(s, CHASSIS, "lockers", "lockers", lockers, "panel", 0.025)
    put(s, CHASSIS, "lockers", "locker_lids", lids, "track", 0.01)
    mount = bmesh.new()
    for x in (-1, 1):
        for z in (-0.5, 0.5):
            bm_tube(mount, (x * 0.75, 1.9, z), (x * 0.45, 1.45, z * 1.9), 0.045, segments=8)
    put(s, CHASSIS, "frame", "gussets", mount, "track")
    tail = bmesh.new()
    for x in (-0.8, 0.5):
        chain(tail, (x, 1.14, 3.1), (x + 0.3, 1.14, 3.1), 0.42, links=10)
    put(s, CHASSIS, "rear", "tail_chains", tail, "steel", solid=False)

    # The wheels: a ring of spikes on the hub.
    face = -HUB_X - 0.2
    spikes = bmesh.new()
    for k in range(6):
        a = math.pi * k / 3 + math.pi / 6
        y, z = RADIUS + 0.38 * math.cos(a), FRONT_Z + 0.38 * math.sin(a)
        bm_tube(spikes, (face + 0.03, y, z), (face - 0.17, y, z), 0.045, segments=6, radius_end=0.006)
    put(s, WHEEL, "wheel", "hub_spikes", spikes, "steel", solid=False)


def build_middle(s):
    """Fills the see-through middle of the truck, outside the core's cells and
    the wheels' sweep."""
    # Behind the cab: two ammunition lockers and a fuel drum between them.
    lockers = both(lambda x, bm: span(bm, x * 0.36, x * 0.93, 2.13, 3.12, 0.04, 0.56))
    put(s, HOLD, "stowage", "stowage_lockers", lockers, "panel", 0.035)
    lids = both(lambda x, bm: span(bm, x * 0.93, x * 0.97, 2.3, 2.96, 0.1, 0.5))
    put(s, HOLD, "stowage", "stowage_lids", lids, "track", 0.012)
    put(s, HOLD, "stowage", "drum", bm_cylinder((0.0, 2.66, 0.382), "y", 0.34, 1.06, segments=22), "accent", 0.03)
    hoops = bmesh.new()
    for y in (2.4, 2.92):
        bm_cylinder((0.0, y, 0.382), "y", 0.362, 0.07, segments=22, bm=hoops)
    put(s, HOLD, "stowage", "drum_hoops", hoops, "steel", 0.008)

    # Under the boiler body: a closed bulwark down to the frame, with vents.
    boxes = both(lambda x, bm: span(bm, x * 0.5, x * 0.92, 1.52, 1.998, 0.6, 2.9))
    put(s, CHASSIS, "lockers", "under_boxes", boxes, "paint", 0.035)
    put(s, CHASSIS, "lockers", "under_core", box(bmesh.new(), (-0.5, 1.5, 0.62), (0.5, 1.998, 2.86)), "track", 0.02)
    vents, dots = bmesh.new(), []
    for x in (-1, 1):
        for k in range(6):
            span(vents, x * 0.92, x * 0.945, 1.64, 1.9, 1.02 + 0.13 * k, 1.09 + 0.13 * k)
        dots += [(x * 0.935, y, z) for y in (1.62, 1.92) for z in (0.7, 0.9, 1.9, 2.15, 2.4, 2.65, 2.82)]
    put(s, CHASSIS, "lockers", "under_vents", vents, "track", 0.006)
    studs(s, CHASSIS, "lockers", "under_studs", dots, "x")

    # Under the hood and the cab: the engine's lower block, inboard of the
    # steered wheels.
    put(s, CHASSIS, "engine_block", "engine_block", box(bmesh.new(), (-0.5, 1.5, -2.62), (0.5, 1.998, -0.56)),
        "steel", 0.05)
    ribs = bmesh.new()
    for k in range(6):
        span(ribs, -0.535, 0.535, 1.6, 1.94, -2.45 + 0.32 * k, -2.33 + 0.32 * k)
    put(s, CHASSIS, "engine_block", "engine_ribs", ribs, "track", 0.012)


# --- Finishes --------------------------------------------------------------------

# The finishes by level: colours of the slots, and the share of the wasteland
# wear each keeps.
FINISHES = {
    "l1-scrap": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
                  "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2-war": ({"paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
                "accent": (0.95, 0.72, 0.08), "marking": (0.90, 0.88, 0.80)}, 1.0),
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
        cel_preview.render_views(BLEND, folder, f"turbine-{name}", views=("front", "side", "three_quarter"))


# --- Ports, volumes and placements -----------------------------------------------

def declare_ports(s):
    s.port(CAB, "roof", (-1, 6, -1), (0.0, ROOF, -0.25), (0, 1, 0), (0, 0, -1))
    # The battery fills the cells over the port: its marker would be cut away.
    for obj in [o for o in bpy.data.collections[CAB].objects if o.name.startswith(f"{CAB}.port_roof_")]:
        bpy.data.objects.remove(obj)
    s.port(CHASSIS, "rear", (-1, 2, 6), (0.0, 1.3, 3.12), (0, 0, 1), (0, 1, 0))
    GROUPS[(CHASSIS, "mark_rear")] = box_corners((-0.19, 1.11, 3.12), (0.19, 1.49, 3.18))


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
    # Everything the wheel sweeps as it spins, steers and rides its travel.
    s.keep_clear_cylinder(WHEEL, "spin_travel", (-HUB_X, HUB_Y, FRONT_Z), (1, 0, 0), 1.1, 0.7)
    s.proxy(WHEEL, bm_cylinder((-HUB_X, HUB_Y, FRONT_Z), "x", HUB_Y, 2 * HALF_TYRE, segments=32))
    s.proxy(BATTERY, bm_box((-1.0, ROOF, -0.5), (1.0, 4.5, 0.5)))
    s.proxy(BATTERY, bm_box((-1.0, 4.0, -3.0), (-0.5, 4.5, -0.5)))
    s.proxy(BATTERY, bm_box((0.5, 4.0, -3.0), (1.0, 4.5, -0.5)))
    s.proxy(BATTERY, bm_box((-0.5, 4.5, 0.0), (0.5, 5.0, 1.0)))
    s.proxy(CAB, bm_box((-1.0, 2.0, -1.5), (1.0, ROOF, 0.0)))
    s.proxy(CAB, bm_box((-0.5, 2.0, -3.0), (0.5, 3.0, -1.5)))
    # The front mudguards reach further out than a cube joins: they get cubes.
    for x0, x1 in ((-1.5, -0.5), (0.5, 1.5)):
        s.proxy(CAB, bm_box((x0, 2.0, -3.0), (x1, 2.5, -1.5)))
    s.proxy(HOLD, bm_box((-1.0, 2.0, 0.5), (1.0, 3.5, 3.0)))
    s.proxy(CHASSIS, bm_box((-0.5, 1.0, -3.5), (0.5, 2.0, 3.0)))
    s.proxy(CHASSIS, bm_box((-1.0, 1.0, -0.5), (1.0, 2.0, 0.5)))
    s.proxy(CHASSIS, bm_box((-1.5, 0.5, -3.5), (1.5, 1.5, -3.0)))
    s.proxy(CHASSIS, bm_box((-1.5, 0.0, -4.0), (1.5, 0.5, -3.5)))
    s.proxy(CHASSIS, bm_box((-0.5, 1.0, 3.0), (0.5, 1.5, 3.5)))


def place_modules(s):
    """Places each type where the pipeline will find its cubes, and returns the
    front left wheel's cell."""
    claimed = {cell: "core" for cell in CORE_CELLS}
    back = round((REAR_Z - FRONT_Z) / CELL)
    wheel_cell = None
    for type_id in BUILD_ORDER:
        cubes = find_cubes(type_id, claimed, 0.6 if type_id == WHEEL else 0.45)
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


PREVIEW_TARGET = (0.0, 2.2, -0.2)
PREVIEW_EYES = (("front_left", (-9.0, 5.0, -10.0)), ("rear_right", (9.0, 5.6, 10.0)), ("side", (-14.5, 2.6, 0.0)),
                ("front", (0.4, 2.8, -14.0)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    if "--finishes" in options:
        render_finishes(options["--finishes"])
        return
    s = BaseBuild("turbine_truck", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_chassis(s)
    build_cab(s)
    build_hold(s)
    build_battery(s)
    build_armour(s)
    build_middle(s)
    declare_ports(s)
    declare_volumes(s)
    wheel_cell = place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "turbine", [(WHEEL, wheel_cell)], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {WHEEL: 0.6})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
