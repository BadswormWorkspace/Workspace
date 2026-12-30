"""Check the cells and joints of docs/scrap-arena/mech-m31-design.md.

Run from the repository root:

    python projects/scrap-arena/evidence/m31_layout_check.py [knee_min_degrees]

The cells and the leg's pivots below are copied from the design's tables, "The
parts" and "The joints"; change both together. It checks whole 0.5 m cells, not
a model: a model's parts may stand outside their cells, and are checked on the
model. It prints one line for each check and exits 1 if any fails:

  - no cell is owned by two types;
  - every type touches the one that carries it;
  - nothing above the waist touches anything below it, except the waist;
  - no face of the core is bare;
  - the shin's and the foot's cells stay out of the hips' cells beside them, at
    every angle of the hip, the knee and the ankle, in steps of one degree for
    the shin and five for the foot;
  - the foot stays under y 3.0 at those angles.

A lower knee minimum given on the command line replaces the design's, to show
where the shin meets the hips.
"""
import math
import sys
from itertools import product

CELL = 0.5
STEPS = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
# The left leg's pivots in its plane, as (z, y), and their ranges in degrees.
# A positive angle about +x swings the leg's lower end forward, to -z.
HIP, KNEE, ANKLE = (0.25, 2.75), (-0.25, 1.75), (0.25, 0.32)
HIP_RANGE, KNEE_RANGE, ANKLE_RANGE = (-35, 35), (-35, 15), (-25, 25)
LEGS_TOP = 3.0
SAMPLES = 10


def span(first, last):
    return range(first, last + 1)


def cells(xs, ys, zs):
    return set(product(xs, ys, zs))


def mirrored(part):
    return {(-1 - x, y, z) for x, y, z in part}


def build():
    core = cells(span(-1, 0), span(4, 5), span(-1, 0))
    types = {
        "core": core,
        "m31_hips": (cells(span(-2, 1), [5], span(-2, 1)) | cells(span(-1, 0), [4], [-2, 1])
                     | cells([-2, 1], [4], span(-1, 0)) | cells(span(-1, 0), [3], span(-1, 0))) - core,
        "m31_waist": cells(span(-2, 1), [6], span(-2, 1)) - cells([-2, 1], [6], [-2, 1]),
        "m31_torso": cells(span(-2, 1), span(7, 8), span(-3, 2)) | cells([-3, 2], span(7, 8), span(-1, 0)),
        "m31_carriage": cells(span(1, 2), [9], span(-1, 0)),
        "m31_cannon": cells(span(1, 2), span(10, 11), span(-1, 1)) | cells(span(1, 2), [10], span(-6, -2)),
    }
    left = {
        "thigh": cells([-3], [5], [0]) | cells([-3], [4], span(-1, 0)),
        "shin": cells([-3], [3], [-1]) | cells(span(-3, -2), [2], span(-1, 0)) | cells(span(-3, -2), [1], [0]),
        "foot": cells(span(-3, -2), [0], span(-2, 1)),
        "upperarm": cells([-4], [8], span(-1, 0)) | cells([-4], [7], [-1]),
        "forearm": cells([-4], [6], span(-4, -1)),
    }
    for name, part in left.items():
        types[f"m31_{name}_l"], types[f"m31_{name}_r"] = part, mirrored(part)
    return types


CARRIED_BY = {"core": "m31_hips", "m31_waist": "m31_hips", "m31_torso": "m31_waist", "m31_carriage": "m31_torso",
              "m31_cannon": "m31_carriage"}
for _s in "lr":
    CARRIED_BY.update({f"m31_thigh_{_s}": "m31_hips", f"m31_shin_{_s}": f"m31_thigh_{_s}",
                       f"m31_foot_{_s}": f"m31_shin_{_s}", f"m31_upperarm_{_s}": "m31_torso",
                       f"m31_forearm_{_s}": f"m31_upperarm_{_s}"})


def beside(cell):
    return [tuple(cell[i] + step[i] for i in range(3)) for step in STEPS]


def turned(point, pivot, degrees):
    angle = math.radians(degrees)
    dz, dy = point[0] - pivot[0], point[1] - pivot[1]
    return (pivot[0] + dz * math.cos(angle) + dy * math.sin(angle),
            pivot[1] + dy * math.cos(angle) - dz * math.sin(angle))


def samples(part, x):
    """Points over the side of a part's cells in the column x, as (z, y)."""
    return sorted({((z + i / SAMPLES) * CELL, (y + j / SAMPLES) * CELL) for cx, y, z in part if cx == x
                   for i in range(SAMPLES + 1) for j in range(SAMPLES + 1)})


def within(point, squares, margin=1e-6):
    return any(z * CELL + margin < point[0] < (z + 1) * CELL - margin
               and y * CELL + margin < point[1] < (y + 1) * CELL - margin for y, z in squares)


def main():
    knee_range = (int(sys.argv[1]) if len(sys.argv) > 1 else KNEE_RANGE[0], KNEE_RANGE[1])
    types = build()
    results = []
    owner, twice = {}, []
    for name, part in types.items():
        for cell in part:
            if cell in owner:
                twice.append((cell, owner[cell], name))
            owner[cell] = name
    results.append((not twice, f"cells: none owned twice {twice or ''}".rstrip()))
    touches = {name: {owner[c] for cell in part for c in beside(cell) if c in owner} - {name}
               for name, part in types.items()}
    loose = [name for name, carrier in CARRIED_BY.items() if carrier not in touches[name]]
    results.append((not loose, f"carried: every type touches the one that carries it {loose or ''}".rstrip()))

    def above(name):
        while name in CARRIED_BY and name != "m31_waist":
            name = CARRIED_BY[name]
        return name == "m31_waist"

    upper = {name for name in types if name != "m31_waist" and above(name)}
    across = sorted((a, b) for a in upper for b in touches[a] - upper - {"m31_waist"})
    results.append((not across, f"waist: nothing else joins what is above it to what is below {across or ''}".rstrip()))
    bare = [cell for cell in types["core"] if any(c not in owner for c in beside(cell))]
    results.append((not bare, f"core: no bare face {bare or ''}".rstrip()))

    # The inner half of the leg, x -2, is the one beside the hips' cells.
    hips = [(y, z) for x, y, z in types["m31_hips"] if x == -2]
    shin, foot = samples(types["m31_shin_l"], -2), samples(types["m31_foot_l"], -2)
    met = sorted({(hip, knee) for hip in span(*HIP_RANGE) for knee in span(*knee_range) for p in shin
                  if within(turned(turned(p, KNEE, knee), HIP, hip), hips)})
    where = f"meets them at {len(met)} poses, first (hip, knee) {met[0]}" if met else "stays out of them"
    results.append((not met, f"shin against the hips, knee {knee_range[0]} to {knee_range[1]}: {where}"))
    met, top = set(), 0.0
    for hip, knee, ankle in product(range(HIP_RANGE[0], HIP_RANGE[1] + 1, 5),
                                    range(knee_range[0], knee_range[1] + 1, 5),
                                    range(ANKLE_RANGE[0], ANKLE_RANGE[1] + 1, 5)):
        for p in foot:
            q = turned(turned(turned(p, ANKLE, ankle), KNEE, knee), HIP, hip)
            top = max(top, q[1])
            if within(q, hips):
                met.add((hip, knee, ankle))
    results.append((not met, "foot against the hips: " + (f"meets them at {len(met)} poses" if met else
                                                          "stays out of them")))
    results.append((top < LEGS_TOP, f"foot: reaches y {top:.2f} at most, under {LEGS_TOP}"))
    for passed, text in results:
        print(("PASS  " if passed else "FAIL  ") + text)
    ok = all(passed for passed, _ in results)
    print("m31 layout: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
