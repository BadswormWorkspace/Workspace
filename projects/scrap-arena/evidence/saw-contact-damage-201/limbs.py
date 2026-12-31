"""Which walkers still stand after losing a leg, and the thinnest slice of each limb.

Reads the layouts in projects/scrap-arena/art/. Run it from the repository root:

    python projects/scrap-arena/evidence/saw-contact-damage-201/limbs.py

A robot stands when its centre of mass, seen from above, lies inside the convex
outline of the ground cells (y = 0) of the legs it still has.
"""
import itertools
import json
import math
from collections import Counter
from pathlib import Path

ART = Path("projects/scrap-arena/art")
CELL = 0.5
CORE = [(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)]
# Mass per cube: bases-into-game-plan.md D4 by role, and mech-m31-design.md.
# The spider walker has no values yet: its hull and turret take the cabin's.
CHASSIS, CABIN, LEG, RING, CANNON = 1.125, 1.25, 0.875, 1.5, 1.25
MASS = {
    "core": 1.25, "m04_torso": CABIN,
    "m31_hips": CHASSIS, "m31_waist": RING, "m31_torso": CABIN,
    "m31_carriage": CHASSIS, "m31_cannon": CANNON, "arm": CHASSIS, "leg": LEG,
    "spider_hull": CABIN, "spider_abdomen": CABIN, "spider_turret": CABIN,
}
# What makes up each leg: the design entries, by type and side.
LEG_PARTS = ("thigh", "shin", "foot", "spider_leg")
# Damage a hit and seconds between hits: the saw's are the design's first
# values, the others the game's data (vehicle_gun.tres, heavy_cannon.tres).
WEAPONS = {"saw": (10, 0.1), "gun": (10, 0.2), "cannon": (45, 1.5)}
# Health to go through: the thinnest slice of a limb, a column's cross-section
# (cube-structures-plan-1b.md, D11), and the way to the core: the armour in
# front of it and seven of its eight cubes, which destroy it.
TARGETS = {
    "leg, slice of one cube": 60, "leg, slice of two cubes": 120, "arm, slice of one cube": 30,
    "steel_column": 40, "concrete_pillar": 100, "water_tower_leg": 160,
    "M31's core from the front": 6.25 + 7 * 10, "M04's core from the front": 7.5 + 7 * 10,
}
# The axis each limb is sliced across: 0 is x, 1 is y, 2 is z.
SLICED = {"thigh": 1, "shin": 1, "upperarm": 1, "forearm": 2, "spider_leg": 0}


def mass_of(name):
    if any(part in name for part in LEG_PARTS):
        return MASS["leg"]
    return MASS["arm"] if "arm" in name else MASS[name]


def placed(layout):
    """(type, leg key or None, cells) of every entry of the design."""
    for entry in layout["design"]:
        name, at, back = entry["type"], entry["cell"], entry["facing"][2] > 0
        cubes = CORE if name == "core" else layout["types"][name]["cubes"]
        turn = -1 if back else 1
        cells = [(at[0] + turn * x, at[1] + y, at[2] + turn * z) for x, y, z in cubes]
        leg = None
        if "spider_leg" in name:
            leg = name.removeprefix("spider_leg_") + ("_r" if back else "_l")
        elif any(part in name for part in LEG_PARTS):
            leg = name[-1]
        yield name, leg, cells


def hull(points):
    points = sorted(set(points))

    def half(side):
        out = []
        for p in side:
            while len(out) > 1 and cross(out[-2], out[-1], p) <= 0:
                out.pop()
            out.append(p)
        return out[:-1]
    return half(points) + half(points[::-1])


def cross(a, b, p):
    return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])


def margin(point, outline):
    """Metres from the point to the nearest edge: negative when outside."""
    sides = zip(outline, outline[1:] + outline[:1])
    return min(cross(a, b, point) / ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5 for a, b in sides)


def balance(parts, lost):
    total, x, z, ground = 0.0, 0.0, 0.0, []
    for name, leg, cells in parts:
        if leg in lost:
            continue
        for cx, cy, cz in cells:
            m = mass_of(name)
            total, x, z = total + m, x + m * (cx + 0.5) * CELL, z + m * (cz + 0.5) * CELL
            if leg and cy == 0:
                ground += [((cx + i) * CELL, (cz + k) * CELL) for i in (0, 1) for k in (0, 1)]
    centre = (x / total, z / total)
    return centre, margin(centre, hull(ground)) if ground else float("-inf")


for machine in ("m04", "m31", "spider_walker"):
    layout = json.loads((ART / machine / f"{machine}_layout.json").read_text())
    parts = list(placed(layout))
    legs = sorted({leg for _, leg, _ in parts if leg})
    print(f"\n{machine}: legs {', '.join(legs)}")
    for count in range(4 if len(legs) > 2 else 2):
        for lost in itertools.combinations(legs, count):
            centre, room = balance(parts, lost)
            if count == 3 and room > 0:
                continue  # Of the many ways to lose three, print the ones that fall.
            print(f"  without {' + '.join(lost) or 'nothing':24} centre x {centre[0]:+.2f} z {centre[1]:+.2f}"
                  f"  margin {room:+.2f} m  {'stands' if room > 0 else 'FALLS'}")
    for name, spec in layout["types"].items():
        axis = next((a for part, a in SLICED.items() if part in name), None)
        if axis is not None:
            slices = Counter(cube[axis] for cube in spec["cubes"])
            print(f"  {name:18} cubes {len(spec['cubes']):2}  cubes in each slice across {'xyz'[axis]}: "
                  f"{[slices[k] for k in sorted(slices)]}")

print("\nSeconds from the first hit to the last, every hit on target, damage normal")
for target, health in TARGETS.items():
    times = []
    for weapon, (damage, interval) in WEAPONS.items():
        hits = math.ceil(health / damage)
        times.append(f"{weapon} {hits:2} hits {(hits - 1) * interval:.1f} s")
    print(f"  {target:26} {health:6.2f}  " + "   ".join(times))
