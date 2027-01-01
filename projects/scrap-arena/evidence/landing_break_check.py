"""Works out which kit pieces break on landing by the landing rule of
docs/scrap-arena/landing-damage-design.md (issue #87), from the game's piece
data and cube models. Arithmetic only: it runs no physics and no Godot.

    python projects/scrap-arena/evidence/landing_break_check.py

Reads game/data/structures/*.tres and the cube models they name.
"""

import array
import json
import math
import re
import struct
from pathlib import Path

GAME = Path(__file__).resolve().parents[1] / "game"
CELL = 0.5
GRAVITY = 9.8  # Godot's default; project.godot does not set another

# Cube health (PieceType.CUBE_HEALTH) over the multiplier for impacts
# (weapons-and-damage-design.md, section 2: brick is weak). Sheet metal is the
# steel of the pieces whose data says so (brick-and-sheet-metal-design.md).
IMPACT_HEALTH = {"glass": 1.0, "wood": 10.0, "brick": 7.5, "sheet_metal": 16.0, "concrete": 25.0, "steel": 40.0}

# The rule's first values.
DAMAGE_PER_MASS_SPEED = 0.25
MIN_SPEED = 5.0
MAX_CRACKS = 3
MIN_SIDE = 3.0

PIECES = ["window_wall", "brick_wall", "floor_slab", "concrete_wall", "concrete_pillar",
          "steel_beam", "steel_column", "corrugated_roof", "catwalk_deck", "container", "storage_tank"]
# Free fall through a height, but for the first storey, which is the speed the
# workshop's roof had as it landed (93-collapse-bounce.md).
FALLS = [("1.3 m", math.sqrt(2 * GRAVITY * 1.3)), ("one storey", 9.04),
         ("9 m", math.sqrt(2 * GRAVITY * 9.0)), ("18 m", math.sqrt(2 * GRAVITY * 18.0))]


def read_piece(name):
    text = (GAME / "data/structures" / f"{name}.tres").read_text(encoding="utf8")
    value = lambda key: re.search(rf"^{key} = (.*)$", text, re.M)
    size = [float(v) for v in re.findall(r"[\d.]+", value("size")[1].replace("Vector3", ""))]
    density = float(value("density")[1]) if value("density") else 8.0
    surface = value("surface")[1].strip('&"')
    model = next(p for p in re.findall(r'path="res://([^"]+)"', text) if p.endswith("_cubes.glb"))
    cubes = read_cubes(GAME / model, surface)
    if value("sheet_metal"):
        cubes = {cell: "sheet_metal" if material == "steel" else material for cell, material in cubes.items()}
    return density * math.prod(size), surface, cubes


def read_cubes(path, surface):
    """{cell: material}, the material being the largest face that is not cut (D1)."""
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + length])
    blob = data[28 + length:]

    def read(index, code, width):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        assert "byteStride" not in view or view["byteStride"] == width * array.array(code).itemsize
        start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        values = array.array(code)
        values.frombytes(blob[start:start + accessor["count"] * width * values.itemsize])
        return values

    cubes = {}
    for node in doc["nodes"]:
        if not node["name"].startswith("cell_"):
            continue
        areas = {}
        for part in doc["meshes"][node["mesh"]]["primitives"]:
            material = doc["materials"][part["material"]]["name"]
            if material == "cut":
                continue
            points = read(part["attributes"]["POSITION"], "f", 3)
            kind = {5123: "H", 5125: "I"}[doc["accessors"][part["indices"]]["componentType"]]
            order = read(part["indices"], kind, 1)
            for i in range(0, len(order), 3):
                a, b, c = (points[3 * order[i + n]:3 * order[i + n] + 3] for n in range(3))
                u, v = [b[n] - a[n] for n in range(3)], [c[n] - a[n] for n in range(3)]
                cross = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
                areas[material] = areas.get(material, 0.0) + math.hypot(*cross) / 2
        cell = tuple(int(n) for n in node["name"].split("_")[1:4])
        cubes[cell] = max(areas, key=areas.get) if areas else surface
    return cubes


def groups(cells):
    left, found = set(cells), []
    while left:
        todo, group = [left.pop()], []
        while todo:
            x, y, z = todo.pop()
            group.append((x, y, z))
            for near in ((x + 1, y, z), (x - 1, y, z), (x, y + 1, z), (x, y - 1, z), (x, y, z + 1), (x, y, z - 1)):
                if near in left:
                    left.remove(near)
                    todo.append(near)
        found.append(sorted(group))
    return sorted(found, key=lambda g: (-len(g), g[0]))


def sides(cells):
    return [(max(c[a] for c in cells) - min(c[a] for c in cells) + 1) * CELL for a in range(3)]


def land(mass, cubes, speed):
    """(panes broken, cracks, cubes in each part left, biggest first)"""
    if speed < MIN_SPEED:
        return 0, 0, [len(cubes)]
    glass = [c for c, m in cubes.items() if m == "glass"]
    left = mass * speed * DAMAGE_PER_MASS_SPEED
    parts = groups([c for c in cubes if cubes[c] != "glass"])
    cracks = 0
    while cracks < MAX_CRACKS:
        part = parts[0]
        length = max(sides(part))
        if length < MIN_SIDE:
            break
        axis = sides(part).index(length)
        low, count = min(c[axis] for c in part), round(length / CELL)
        middle = low + (count - 1) / 2
        layers = [n for n in range(low, low + count) if abs(n - middle) <= count / 6]
        cost = lambda n: sum(IMPACT_HEALTH[cubes[c]] for c in part if c[axis] == n)
        layer = min(layers, key=lambda n: (cost(n), abs(n - middle), n))
        if cost(layer) > left:
            break
        left -= cost(layer)
        cracks += 1
        parts = groups([c for p in parts for c in p if p is not part or c[axis] != layer])
    return len(glass), cracks, [len(p) for p in parts]


# The falls tried for the lowest that breaks a piece in two, in metres.
SWEEP_STEP = 0.1
SWEEP_TOP = 40.0


def first_break(mass, cubes):
    """The lowest free fall, in steps of SWEEP_STEP, that cracks a piece."""
    for step in range(1, round(SWEEP_TOP / SWEEP_STEP) + 1):
        height = step * SWEEP_STEP
        if land(mass, cubes, math.sqrt(2 * GRAVITY * height))[1]:
            return f"{height:.1f} m"
    return f"not up to {SWEEP_TOP:g} m"


# The parts that fall when the ground storey goes, as 93-collapse-bounce.md
# counts them: the scale bench's tower, nine storeys of the workshop's bay 1
# and its roof (ScaleBench.tower_placements, DistrictBuildings._add_bay).
TOWER = {"window_wall": 9 * 4, "brick_wall": 9, "concrete_pillar": 9 * 4, "floor_slab": 9,
         "steel_beam": 2, "corrugated_roof": 2}


def tally(name, pieces, speed):
    """The parts a collapse leaves, and those the landing has drawn anew."""
    fell = after = drawn = 0
    for piece, count in pieces.items():
        mass, _, cubes = read_piece(piece)
        glass, cracks, parts = land(mass, cubes, speed)
        fell += count
        after += count * len(parts)
        drawn += count * len(parts) if glass or cracks else 0
    print(f"\n{name} at {speed:g} m/s: {fell} parts fall, {after} after the landing, {drawn} drawn anew")


def main():
    print(f"damage = mass x speed x {DAMAGE_PER_MASS_SPEED}, from {MIN_SPEED} m/s, "
          f"at most {MAX_CRACKS} cracks, none in a part under {MIN_SIDE} m")
    for name in PIECES:
        mass, surface, cubes = read_piece(name)
        print(f"\n{name}: mass {mass:g}, {len(cubes)} cubes, {surface}")
        for label, speed in FALLS:
            glass, cracks, parts = land(mass, cubes, speed)
            print(f"  {label:10} {speed:5.2f} m/s  damage {mass * speed * DAMAGE_PER_MASS_SPEED:7.1f}  "
                  f"panes {glass:2}  cracks {cracks}  parts {len(parts)}: {parts}")
    tally("tower", TOWER, 9.04)
    print(f"\nlowest free fall that breaks a piece in two, in steps of {SWEEP_STEP:g} m")
    for name in PIECES:
        mass, _, cubes = read_piece(name)
        line = f"  {name:16} {first_break(mass, cubes)}"
        if "sheet_metal" in cubes.values():
            # Before #337 the same cubes were steel.
            steel = {cell: "steel" if material == "sheet_metal" else material for cell, material in cubes.items()}
            line += f"; as steel, before #337: {first_break(mass, steel)}"
        print(line)


if __name__ == "__main__":
    main()
