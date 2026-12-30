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
from base_pipeline import BACKWARD, CELL, FORWARD, BaseBuild, bm_points, box_corners, run_main  # noqa: E402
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
HUB_X, FRONT_Z, REAR_Z = 1.25, -2.0, 1.75
ROOF = 3.5

# Points of each occupancy group, per (type, group), filled by put().
GROUPS = {}


def put(s, type_id, group, name, bm, slot, bevel=0.0, solid=True):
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
    put(s, WHEEL, "wheel", "hub", bm_cylinder((face - 0.03, RADIUS, FRONT_Z), "x", 0.17, 0.14, segments=16), "track",
        0.015)
    put(s, WHEEL, "wheel", "cap", bm_cylinder((face - 0.13, RADIUS, FRONT_Z), "x", 0.085, 0.08, segments=8), "accent",
        0.008)
    studs(s, WHEEL, "wheel", "lugs", [(face - 0.02, RADIUS + 0.28 * math.cos(math.pi * k / 4),
                                       FRONT_Z + 0.28 * math.sin(math.pi * k / 4)) for k in range(8)], "x", 0.035)


# --- The chassis -----------------------------------------------------------------

def build_chassis(s):
    put(s, CHASSIS, "frame", "rails", both(lambda x, bm: span(bm, x * 0.28, x * 0.5, 1.2, 1.55, -3.05, 2.95)),
        "track", 0.025)
    cross = bmesh.new()
    for z in (-2.9, -0.8, 0.8, 2.85):
        span(cross, -0.3, 0.3, 1.24, 1.5, z - 0.08, z + 0.08)
    put(s, CHASSIS, "frame", "crossmembers", cross, "track", 0.02)
    put(s, CHASSIS, "frame", "core_bay", both(lambda x, bm: span(bm, x * 0.5, x * 0.92, 1.05, 1.98, -0.6, 0.6)),
        "panel", 0.035)
    put(s, CHASSIS, "frame", "belly", box(bmesh.new(), (-0.52, 0.9, -0.55), (0.52, 1.0, 0.55)), "steel", 0.015)
    put(s, CHASSIS, "frame", "belly_straps", both(lambda x, bm: span(bm, x * 0.44, x * 0.54, 0.9, 1.22, -0.4, 0.4)),
        "track", 0.012)
    for name, z in (("front", FRONT_Z), ("rear", REAR_Z)):
        put(s, CHASSIS, f"axle_{name}", f"axle_{name}",
            bm_cylinder((0.0, RADIUS, z), "x", 0.11, 1.9, segments=14), "steel")
        put(s, CHASSIS, f"axle_{name}", f"diff_{name}", bm_cylinder((0.0, RADIUS, z), "z", 0.27, 0.3, segments=18),
            "track", 0.04)
        spring = {}
        for x in (-0.4, 0.4):
            parts = bmesh.new()
            bm_tube(parts, (x, RADIUS, z + 0.2), (x, 1.25, z + 0.2), 0.05, segments=10)
            for k in range(6):
                bm_cylinder((x, 0.92 + 0.055 * k, z + 0.2), "y", 0.105, 0.022, segments=14, bm=parts)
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
    put(s, CAB, "hood", "firewall_box", box(bmesh.new(), (-0.5, 1.55, -2.7), (0.5, 2.02, -1.25)), "track", 0.03)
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
            bm_pipe(pipes, [(x * 0.68, 2.24, z), (x * 0.86, 2.2, z), (x * 0.9, 2.02, z + 0.18)], 0.055, segments=10,
                    bend=0.08)
        bm_pipe(pipes, [(x * 0.9, 2.02, -2.35), (x * 0.92, 1.98, -1.45), (x * 1.04, 2.1, -1.3), (x * 1.05, 2.9, -1.3)],
                0.09, segments=14, bend=0.14)
        put(s, CAB, f"exhaust_{name}", f"exhaust_{name}", pipes, "steel", solid=False)

    body = [(-1.25, 2.0), (0.22, 2.0), (0.22, ROOF), (-0.95, ROOF), (-1.25, 3.05)]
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
            bm_tube(bars, (x * 1.015, 2.68, z), (x * 1.015, 3.26, z), 0.02, segments=6)
    put(s, CAB, "cab", "window_bars", bars, "steel", solid=False)
    doors = both(lambda x, bm: span(bm, x * 0.975, x * 1.02, 2.08, 2.66, -0.98, -0.2))
    put(s, CAB, "cab", "doors", doors, "panel", 0.015)
    studs(s, CAB, "cab", "door_studs", [(x * 1.03, y, z) for x in (-1, 1) for y in (2.15, 2.58)
                                        for z in (-0.9, -0.28)], "x", 0.032)
    ladder = bmesh.new()
    for z in (-0.08, 0.16):
        bm_tube(ladder, (-1.07, 2.02, z), (-1.07, 3.46, z), 0.03, segments=8)
    for k in range(6):
        y = 2.14 + 0.24 * k
        bm_tube(ladder, (-1.07, y, -0.08), (-1.07, y, 0.16), 0.022, segments=6)
        if k in (0, 5):
            bm_tube(ladder, (-0.97, y, 0.04), (-1.07, y, 0.04), 0.022, segments=6)
    put(s, CAB, "cab", "ladder", ladder, "steel", solid=False)
    lamps, lenses = bmesh.new(), bmesh.new()
    for x in (-0.72, -0.44, 0.44, 0.72):
        bm_cylinder((x, 3.57, -1.0), "z", 0.1, 0.14, segments=14, bm=lamps)
        bm_cylinder((x, 3.57, -1.08), "z", 0.078, 0.025, segments=14, bm=lenses)
    put(s, CAB, "cab", "roof_lamps", lamps, "track", 0.01, solid=False)
    put(s, CAB, "cab", "roof_lenses", lenses, "lamp", solid=False)
    # Mudguards over the front wheels, above their travel.
    flare = [(-2.95, 1.9), (-2.7, 2.08), (-1.4, 2.08), (-1.12, 1.9), (-1.12, 2.0), (-1.38, 2.18), (-2.72, 2.18),
             (-2.95, 2.0)]
    put(s, CAB, "flares", "front_flares",
        both(lambda x, bm: bm_prism(flare, "x", min(x * 0.6, x * 1.56), max(x * 0.6, x * 1.56), bm=bm)), "panel", 0.02)
    put(s, CAB, "flares", "headlamp_pods", both(lambda x, bm: span(bm, x * 1.1, x * 1.45, 2.16, 2.4, -2.82, -2.6)),
        "track", 0.03)
    put(s, CAB, "flares", "headlamps", both(lambda x, bm: bm_cylinder((x * 1.275, 2.28, -2.84), "z", 0.09, 0.04,
                                                                      segments=16, bm=bm)), "lamp", solid=False)
    spikes = bmesh.new()
    for x in (-1, 1):
        for z in (-2.4, -2.0, -1.6):
            bm_tube(spikes, (x * 1.54, 2.13, z), (x * 1.82, 2.2, z), 0.065, segments=8, radius_end=0.008)
    put(s, CAB, "flares", "flare_spikes", spikes, "steel", solid=False)


# --- The boiler body -------------------------------------------------------------

def build_hold(s):
    put(s, HOLD, "deck", "deck", box(bmesh.new(), (-0.95, 2.0, 0.25), (0.95, 2.14, 3.0)), "track", 0.025)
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
        for z in (0.45, 1.6, 2.75):
            bm_tube(posts, (x, 2.1, z), (x, 3.72, z), 0.04, segments=8)
        for y in (3.46, 3.72):
            bm_tube(posts, (x, y, 0.45), (x, y, 2.75), 0.032, segments=8)
    for z in (0.45, 2.75):
        bm_tube(posts, (-0.82, 3.72, z), (0.82, 3.72, z), 0.032, segments=8)
    for z in (0.45, 1.6, 2.75):
        bm_tube(posts, (-0.82, 3.42, z), (0.82, 3.42, z), 0.032, segments=8)
    put(s, HOLD, "rack", "rack", posts, "track", solid=False)
    put(s, HOLD, "rack", "rack_floor", box(bmesh.new(), (-0.84, 3.4, 0.45), (0.84, 3.46, 2.75)), "steel", 0.008)
    put(s, HOLD, "rack", "bedroll", box(bmesh.new(), (-0.7, 3.46, 0.6), (0.5, 3.66, 1.9)), "accent", 0.09,
        solid=False)
    put(s, HOLD, "rack", "pillow", box(bmesh.new(), (-0.5, 3.62, 1.55), (0.3, 3.76, 1.85)), "marking", 0.06,
        solid=False)
    put(s, HOLD, "rack", "crates", box(box(bmesh.new(), (-0.62, 3.46, 2.05), (-0.05, 3.86, 2.62)), (0.08, 3.46, 2.1),
                                       (0.66, 3.74, 2.6)), "panel", 0.035, solid=False)
    flare = [(0.72, 1.9), (0.96, 2.08), (2.56, 2.08), (2.84, 1.9), (2.84, 2.0), (2.58, 2.18), (0.94, 2.18),
             (0.72, 2.0)]
    put(s, HOLD, "flares", "rear_flares",
        both(lambda x, bm: bm_prism(flare, "x", min(x * 0.9, x * 1.56), max(x * 0.9, x * 1.56), bm=bm)), "paint", 0.02)
    spikes = bmesh.new()
    for x in (-1, 1):
        for z in (1.2, 1.75, 2.3):
            bm_tube(spikes, (x * 1.54, 2.13, z), (x * 1.82, 2.2, z), 0.065, segments=8, radius_end=0.008)
    put(s, HOLD, "flares", "rear_flare_spikes", spikes, "steel", solid=False)


# --- The battery on the roof -----------------------------------------------------

def build_battery(s):
    put(s, BATTERY, "mount", "base", box(bmesh.new(), (-0.7, ROOF, -0.75), (0.7, 3.66, 0.2)), "track", 0.035)
    put(s, BATTERY, "mount", "cradle", both(lambda x, bm: bm_prism(
        [(-0.6, 3.64), (0.15, 3.64), (0.0, 4.2), (-0.45, 4.2)], "x", min(x * 0.36, x * 0.5), max(x * 0.36, x * 0.5),
        bm=bm)), "paint", 0.02)
    for x, y, muzzle, name in ((-0.68, 3.98, -3.2, "left"), (0.62, 4.34, -2.9, "right")):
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
            span(bmesh.new(), x, math.copysign(0.45, x), y - 0.14, y + 0.02, -0.35, -0.1), "track", 0.015)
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
    # The wheel's spin and travel, on the wheel itself.
    s.keep_clear_cylinder(WHEEL, "spin_travel", (-HUB_X, RADIUS, FRONT_Z), (1, 0, 0), RADIUS + TRAVEL / 2, 0.36)
    s.proxy(WHEEL, bm_cylinder((-HUB_X, RADIUS, FRONT_Z), "x", RADIUS, 2 * HALF_TYRE, segments=32))
    s.proxy(BATTERY, bm_box((-1.0, ROOF, -0.5), (1.0, 4.5, 0.5)))
    for x, y, muzzle in ((-0.68, 3.98, -3.2), (0.62, 4.34, -2.9)):
        s.proxy(BATTERY, bm_box((x - 0.25, y - 0.25, muzzle), (x + 0.25, y + 0.25, -0.5)))
    s.proxy(BATTERY, bm_box((-0.5, 4.5, -0.0), (0.5, 5.0, 1.0)))
    s.proxy(CAB, bm_box((-1.0, 2.0, -1.5), (1.0, ROOF, 0.0)))
    s.proxy(CAB, bm_box((-0.5, 2.0, -3.0), (0.5, 3.0, -1.5)))
    s.proxy(HOLD, bm_box((-1.0, 2.0, 0.0), (1.0, 3.5, 3.0)))
    s.proxy(CHASSIS, bm_box((-0.5, 1.0, -3.5), (0.5, 2.0, 3.0)))
    s.proxy(CHASSIS, bm_box((-1.0, 1.0, -0.5), (1.0, 2.0, 0.5)))
    s.proxy(CHASSIS, bm_box((-1.5, 0.5, -3.5), (1.5, 1.5, -3.0)))


WHEEL_CELL = (-3, 0, -6)


def place_modules(s):
    # The front left wheel as modelled; the right ones turned round, and the
    # rear pair REAR_Z - FRONT_Z behind the front one, in cells.
    back = round((REAR_Z - FRONT_Z) / CELL)
    s.place(WHEEL, WHEEL_CELL, FORWARD)
    s.place(WHEEL, (WHEEL_CELL[0], 0, WHEEL_CELL[2] + back), FORWARD)
    for z in (WHEEL_CELL[2] + 3, WHEEL_CELL[2] + 3 + back):
        s.place(WHEEL, (-WHEEL_CELL[0] - 1, 0, z), BACKWARD)
    s.place(CAB, (-2, 3, -6), FORWARD)
    s.place(HOLD, (-2, 4, 0), FORWARD)
    s.place(BATTERY, (-2, 7, -7), FORWARD)
    s.place(CHASSIS, (-3, 1, -7), FORWARD)


PREVIEW_TARGET = (0.0, 2.2, -0.2)
PREVIEW_EYES = (("front_left", (-9.0, 5.0, -10.0)), ("rear_right", (9.0, 5.6, 10.0)), ("side", (-14.5, 2.6, 0.0)),
                ("front", (0.4, 2.8, -14.0)))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    options = dict(a.split("=", 1) for a in args if a.startswith("--") and "=" in a)
    s = BaseBuild("turbine_truck", MODELS, MODELS_RES, LAYOUT, BLEND)
    build_wheel(s)
    build_chassis(s)
    build_cab(s)
    build_hold(s)
    build_battery(s)
    declare_ports(s)
    declare_volumes(s)
    place_modules(s)
    if "--preview" in options:
        render_preview(s.design, options["--preview"], "turbine", [(WHEEL, WHEEL_CELL)], PREVIEW_TARGET, PREVIEW_EYES)
        return
    report = s.finish(BUILD_ORDER, BODY_TYPES, CORE_CELLS, {WHEEL: 0.6})
    for type_id, entry in report.items():
        print(f"{type_id}: {entry}")


run_main(main)
