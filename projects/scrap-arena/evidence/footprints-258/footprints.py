"""What three footprints of the same shot dig in a thick wall (issue #258).

A simplified model, not the game: a wall of 0.5 m cubes, 4 m deep, struck
square on at the middle of a cube. The hit's leftover damage only goes deeper,
where the game's hole rule also spreads it. The blast is read after the hit,
from the point of impact on the wall's face, as explosive-shell-plan.md, D3.

Run: python footprints.py
"""
import itertools
import math

CELL = 0.5
SHOT = 45.0  # heavy_cannon.tres, damage
# PieceType.CUBE_HEALTH, and sheet metal by brick-and-sheet-metal-design.md.
HEALTH = {"brick": 15.0, "sheet metal": 16.0, "concrete": 25.0, "steel": 40.0}
# What a blast is multiplied by, and the least a cube lets through of it
# (brick-and-sheet-metal-design.md); 1 and nothing of its own where not listed.
BLAST = {"brick": 2.0}
PASS = {"brick": 0.9}
# share of the damage in the blast, width (radius), depth, what a cube lets through
FOOTPRINTS = {
    "round, a cube lets half through": (0.5, 2.0, 2.0, 0.5),
    "wide, a cube lets half through": (0.8, 3.0, 0.9, 0.5),
    "wide": (0.8, 3.0, 0.9, 0.9),
    "deep, a cube lets half through": (0.8, 0.8, 4.0, 0.5),
    "deep": (0.8, 0.8, 4.0, 0.9),
}


def crossed(middle, own, gone):
    """The standing cubes the line from the impact to a cube's middle crosses."""
    steps = int(math.dist((0, 0, 0), middle) / 0.02) + 1
    cells = set()
    for i in range(1, steps):
        x, y, z = (v * i / steps for v in middle)
        cells.add((round(x / CELL), round(y / CELL), int(z // CELL)))
    return len([cell for cell in cells if cell != own and cell not in gone])


def dig(material, footprint):
    share, width, depth, through = footprint
    multiplier = BLAST.get(material, 1.0)
    through = max(through, PASS.get(material, 0.0))
    whole = HEALTH[material]
    blast, hit = SHOT * share, SHOT * (1.0 - share)
    health, gone, layer = {}, set(), 0
    while hit > 0.0 and layer < 8:
        used = min(hit, whole)
        hit -= used
        health[(0, 0, layer)] = whole - used
        if used >= whole:
            gone.add((0, 0, layer))
        layer += 1
    after_hit = set(gone)
    for cell in itertools.product(range(-7, 8), range(-7, 8), range(8)):
        if cell in after_hit:
            continue
        middle = (cell[0] * CELL, cell[1] * CELL, (cell[2] + 0.5) * CELL)
        across = math.hypot(middle[0], middle[1])
        reach = math.hypot(across / width, middle[2] / depth)
        if reach >= 1.0:
            continue
        damage = blast * (1.0 - reach) * through ** crossed(middle, cell, after_hit)
        if damage * multiplier >= health.get(cell, whole):
            gone.add(cell)
    if not gone:
        return "0 | - | -"
    wide = (max(c[0] for c in gone) - min(c[0] for c in gone) + 1) * CELL
    deep = (max(c[2] for c in gone) + 1) * CELL
    return f"{len(gone)} | {wide:.1f} | {deep:.1f}"


print("| Footprint | Material | Cubes gone | Across, m | Deep, m |")
print("|---|---|---|---|---|")
for name, footprint in FOOTPRINTS.items():
    for material in HEALTH:
        print(f"| {name} | {material} | {dig(material, footprint)} |")
