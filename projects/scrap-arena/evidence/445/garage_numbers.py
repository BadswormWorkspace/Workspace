"""Do the worked-out numbers of the two garage documents follow from the data?

Recomputes fits, masses, speeds, heights, damage a second and scrap for
docs/scrap-arena/garage-rules-design.md (#445) and
docs/scrap-arena/slots-plan.md (#217), and sets each one beside the figure
written there. No engine: it reads the game's data files and repeats, in Python,
the rules of these scripts under projects/scrap-arena/game/scripts:

- workshop/design_rules.gd (check_place) and robots/robot_graph.gd: what fits;
- debug_hangar/design_stats.gd, robots/robot_body.gd (locomotion_of),
  robots/wheel_motion.gd (center_of_mass_of), robots/bonus_rules.gd: the figures;
- workshop/inventory.gd (scrap_value, field_scrap): the scrap.

Every part is at level 1. Nothing here is a play test. The design gives the two
extra places in words; the cells used for them here are one reading of it, on
the grid only: real shapes and the turret turning above are not checked.

Run: python garage_numbers.py
It ends with an error if a figure differs from the documents.
"""

import math
import re
import sys
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "game" / "data"
CELL = 0.5
SCRAP_PER_CUBE = 0.5
PAIRED_DAMAGE = 1.2
STRUCTURE, CORE, LOCOMOTION, WEAPON, JOINT = range(5)
NORTH, SOUTH = (0, 0, -1), (0, 0, 1)
SIDES = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]

# Prices chosen by the owner (#445): 12, and 36 for the tank's turret or a track.
PRICE = {"turret": 36, "track": 36}
OTHER_PRICE = 12


def vectors(text):
    return [tuple(map(int, v)) for v in re.findall(r"Vector3i\((-?\d+), (-?\d+), (-?\d+)\)", text)]


def read_type(name):
    """A part's data, with the defaults of module_type.gd for what is not set."""
    text = (DATA / "modules" / f"{name}.tres").read_text(encoding="utf-8")
    fields = dict(re.findall(r"^(\w+) = (.+)$", text, re.M))

    def number(key, default):
        return float(fields.get(key, default))

    return {
        "id": name,
        "kind": int(number("kind", STRUCTURE)),
        "cubes": vectors(fields["cubes"]),
        "cube_mass": number("cube_mass", 6.0),
        "blocked": vectors(fields.get("blocked_faces", "")),
        "thrust": number("thrust", 0.0),
        "top_speed": number("top_speed", 9.0),
        "damage": number("damage", 10.0),
        "interval": number("fire_interval", 0.5),
        "arc": number("arc_degrees", 150.0),
    }


TYPES = {path.stem: read_type(path.stem) for path in (DATA / "modules").glob("*.tres")}


def read_robot(name):
    text = (DATA / "robots" / f"{name}.tres").read_text(encoding="utf-8")
    parts = []
    for line in re.findall(r'^\{"type": .+\}', text, re.M):
        cells = dict(re.findall(r'"(\w+)": (Vector3i\([^)]*\))', line))
        mount = vectors(cells.get("mount", ""))
        parts.append(part(re.search(r'&"(\w+)"', line)[1], vectors(cells["cell"])[0],
                          vectors(cells["facing"])[0], mount[0] if mount else None))
    return parts


def part(name, cell, facing=NORTH, mount=None):
    return {"type": TYPES[name], "cell": cell, "facing": facing, "mount": mount}


def turned(v, facing):
    """Module space into robot space; the two facings the machines use."""
    return v if facing == NORTH else (-v[0], v[1], -v[2])


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def footprint(p):
    return [add(p["cell"], turned(c, p["facing"])) for c in p["type"]["cubes"]]


def owners(parts):
    """Which part fills each cell, or None when two overlap."""
    owner = {}
    for i, p in enumerate(parts):
        for cell in footprint(p):
            if cell in owner:
                return None
            owner[cell] = i
    return owner


def joint_of(parts, owner, i):
    """The joint a part is mounted on, as an index, or None on the hull."""
    joint = owner.get(parts[i]["mount"]) if parts[i]["mount"] else None
    if joint is None or parts[joint]["type"]["kind"] != JOINT or parts[i]["type"]["kind"] == JOINT:
        return None
    return joint


def links(parts):
    owner = owners(parts)
    joints = [joint_of(parts, owner, i) for i in range(len(parts))]

    def is_open(p, side):
        return side not in [turned(face, p["facing"]) for face in p["type"]["blocked"]]

    found = [set() for _ in parts]
    for cell, i in owner.items():
        for side in SIDES:
            j = owner.get(add(cell, side))
            if j is None or j == i:
                continue
            same_part = joints[i] == joints[j] or joints[i] == j or joints[j] == i
            back = tuple(-x for x in side)
            if same_part and is_open(parts[i], side) and is_open(parts[j], back):
                found[i].add(j)
    return found


def linked_to_core(parts):
    found = links(parts)
    todo = [i for i, p in enumerate(parts) if p["type"]["kind"] == CORE]
    reached = set(todo)
    while todo:
        for j in found[todo.pop()] - reached:
            reached.add(j)
            todo.append(j)
    return reached


def refusal(parts, new):
    """Why a part cannot join, as check_place says it, or "" when it can."""
    after = parts + [new]
    owner = owners(after)
    if owner is None:
        return "it overlaps another module"
    if new["mount"] and joint_of(after, owner, len(after) - 1) is None:
        return "no joint to mount it on"
    if len(after) - 1 not in linked_to_core(after):
        return "it does not link to the core"
    return ""


def figures(parts):
    mass = sum(len(p["type"]["cubes"]) * p["type"]["cube_mass"] for p in parts)
    moment = sum((cell[1] + 0.5) * CELL * p["type"]["cube_mass"] for p in parts for cell in footprint(p))
    movers = [p["type"] for p in parts if p["type"]["kind"] == LOCOMOTION]
    top = max(movers, key=lambda t: t["thrust"])["top_speed"]
    found = links(parts)
    fire = 0.0
    for i, p in enumerate(parts):
        if p["type"]["kind"] == WEAPON:
            paired = any(parts[j]["type"]["kind"] == WEAPON for j in found[i])
            fire += p["type"]["damage"] * (PAIRED_DAMAGE if paired else 1.0) / p["type"]["interval"]
    return {
        "mass": mass,
        "speed": top * min(1.0, sum(t["thrust"] for t in movers) / mass),
        "height": moment / mass,
        "fire": fire,
        "linked": len(linked_to_core(parts)) == len(parts),
    }


def scrap(name):
    """What the workshop pays for a whole part. Godot rounds halves up here."""
    return math.floor(len(TYPES[name]["cubes"]) * SCRAP_PER_CUBE + 0.5)


def field_scrap(name):
    """The most a part leaves on a wreck killed at its core."""
    if TYPES[name]["kind"] == CORE:
        return 0
    return min(int(len(TYPES[name]["cubes"]) * SCRAP_PER_CUBE), scrap(name) // 2)


def price(name):
    return PRICE.get(name, OTHER_PRICE)


def without(parts, *names):
    return [p for p in parts if p["type"]["id"] not in names]


differs = 0


def line(label, worked_out, written, decimals=0):
    """Prints a figure beside the document's, which is rounded to decimals."""
    global differs
    if isinstance(written, str):
        same, shown = worked_out == written, worked_out or "fits"
        written = written or "fits"
    else:
        # Half a unit of the last digit written, either way.
        same = abs(worked_out - written) <= 0.5 * 10 ** -decimals + 1e-9
        shown, written = f"{worked_out:.3f}", f"{written:.{decimals}f}"
    differs += not same
    print(f"  {label:<46} {shown:>28} {written:>28}  {'same' if same else 'DIFFERS'}")


def heading(text):
    print(f"\n{text}\n  {'':<46} {'worked out':>28} {'written':>28}")


def machine(label, parts, mass=None, speed=None, height=None, fire=None):
    """Each written figure is (value, decimals)."""
    now = figures(parts)
    for key, unit, written in (("mass", "kg", mass), ("speed", "m/s", speed),
                               ("height", "m high", height), ("fire", "damage a second", fire)):
        if written:
            line(f"{label}, {unit}", now[key], *written)
    if not now["linked"]:
        print(f"  {label}: NOT every part is linked to the core")
    return now


def swap(label, parts, new, written="", **figures_written):
    line(f"{label}: does it fit", refusal(parts, new), written)
    if not refusal(parts, new):
        machine(label, parts + [new], **figures_written)


vehicle, tank = read_robot("vehicle"), read_robot("tank")
NO_JOINT = "no joint to mount it on"

print("garage-rules-design.md")
heading("Section 1, a heavy cannon in the extra place")
bonnet = part("heavy_cannon", (-1, 4, -8))
beside_ring = part("heavy_cannon", (2, 3, -5))
machine("vehicle as it starts", vehicle, (320, 0), (14, 0), (1.59, 2), (50, 0))
swap("vehicle, cannon on the bonnet", vehicle, bonnet,
     mass=(440, 0), speed=(11.45, 2), height=(1.77, 2), fire=(80, 0))
machine("tank as it starts", tank, (494.5, 1), (7, 0), (1.54, 2), (30, 0))
swap("tank, cannon beside the ring", tank, beside_ring,
     mass=(614.5, 1), speed=(6.83, 2), height=(1.58, 2), fire=(60, 0))
line("tank, speed lost, m/s", figures(tank)["speed"] - figures(tank + [beside_ring])["speed"], 0.17, 2)
ram = next(p for p in vehicle if p["type"]["id"] == "vehicle_ram")
line("cannon past the ram, m", CELL * (min(c[2] for c in footprint(ram)) - min(c[2] for c in footprint(bonnet))), 0.5, 1)
line("turret gun, arc in degrees", TYPES["vehicle_gun"]["arc"], 120)
line("heavy cannon, arc in degrees", TYPES["heavy_cannon"]["arc"], 16)

heading("Section 2, what the workshop pays for a whole part")
for name, written in (("wheel", 3), ("vehicle_gun", 6), ("heavy_cannon", 6), ("vehicle_ram", 6),
                      ("turret_ring", 6), ("vehicle_turret", 8), ("glacis", 8), ("track", 24), ("turret", 33)):
    line(name, scrap(name), written)
    if price(name) <= scrap(name):
        differs += 1
        print(f"  {name}: its price, {price(name)}, is NOT above its scrap")

heading("Sections 2 and 3, sums of scrap and prices")
FRAME = {"core", "hull", "engine_deck", "vehicle_chassis", "vehicle_cabin"}
line("a siege tank killed at its core leaves", sum(field_scrap(p["type"]["id"]) for p in tank), 84)
line("everything a vehicle can lose, bought back",
     sum(price(p["type"]["id"]) for p in vehicle if p["type"]["id"] not in FRAME), 84)
line("everything a tank can lose, bought back",
     sum(price(p["type"]["id"]) for p in tank if p["type"]["id"] not in FRAME), 144)
line("the least, vehicle: a wheel and its gun", price("wheel") + price("vehicle_gun"), 24)
line("the least, tank: a track and its cannon", price("track") + price("heavy_cannon"), 48)

print("\n\nslots-plan.md")
heading("Parts in the other machine's slot")
GUN, TANK_GUN = (-1, 6, -5), (-1, 4, -9)
ON_VEHICLE, ON_TANK = (0, 5, 0), (0, 3, 0)
swap("cannon in the vehicle's gun slot", without(vehicle, "vehicle_gun"),
     part("heavy_cannon", GUN, mount=ON_VEHICLE),
     mass=(433, 0), speed=(11.7, 1), height=(2.02, 2), fire=(30, 0))
swap("turret gun in the tank's gun slot", without(tank, "heavy_cannon"),
     part("vehicle_gun", TANK_GUN, mount=ON_TANK), mass=(382, 0), speed=(7, 0))
swap("glacis on the vehicle's front", without(vehicle, "vehicle_ram"),
     part("glacis", (-4, 1, -8)), mass=(327, 0), speed=(14, 0))
ram_on_tank = part("vehicle_ram", (-3, 1, -7))
swap("ram on the tank's front", without(tank, "glacis"), ram_on_tank, mass=(488, 0), speed=(7, 0))
swap("the same, with both tracks lost", without(tank, "glacis", "track"), ram_on_tank,
     "it does not link to the core")


def other_joint(parts, old, new, cell):
    """The joint swapped and what it carries put back on it."""
    carried = [p for p in parts if p["mount"]]
    bare = [p for p in parts if not p["mount"] and p["type"]["id"] != old]
    return bare, part(new, cell), carried


for label, robot, old, new, cell, mass in (
        ("ring in place of the vehicle's turret", vehicle, "vehicle_turret", "turret_ring", (-2, 5, -2), 314),
        ("vehicle's turret in place of the ring", tank, "turret_ring", "vehicle_turret", (-2, 3, -2), 501)):
    bare, joint, carried = other_joint(robot, old, new, cell)
    swap(label, bare, joint)
    machine(f"{label}, all", bare + [joint] + carried, mass=(mass, 0))

roof = [p for p in without(vehicle, "vehicle_turret", "vehicle_gun")] + [part("turret", (-3, 5, -3))]
line("tank's turret for the vehicle's: the gun on it",
     refusal(roof, part("vehicle_gun", (-1, 7, -5), mount=ON_VEHICLE)), NO_JOINT)
on_top = part("turret", (-3, 6, -3), mount=ON_VEHICLE)
line("tank's turret on top, gun where it was", refusal(vehicle, on_top), "it overlaps another module")
swap("the same, gun four cubes forward",
     without(vehicle, "vehicle_gun") + [part("vehicle_gun", (-1, 6, -9), mount=ON_VEHICLE)], on_top,
     mass=(403, 0), speed=(12.5, 1), height=(1.98, 2))

print(f"\n{differs} figures differ from the documents.")
sys.exit(1 if differs else 0)
