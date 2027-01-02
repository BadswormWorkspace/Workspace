"""Sight lines, backgrounds and colour distances of the first scene's yard (issue #485).

  python projects/scrap-arena/evidence/485-yard-sight/yard_sight.py

Arithmetic on boxes and flat colours, not a render. Places are the ones of
docs/scrap-arena/unreal-first-scene-yard.md, in metres (ahead, right, height),
with the tank at 0, 0. The camera is taken at a fixed 6.7 m of height, behind
the vehicle and looking at the tank; the spring arm that pulls it in near a
piece is not modelled, the building is a solid block and nothing is broken.
Colours go through art/bible/check_places.py, whose lights are estimates.
"""

import collections
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art" / "bible"))
from check_palette import VISION, apart, linear  # noqa: E402
from check_places import lowest, seen  # noqa: E402


def pillar(ahead, right):
    return (ahead - 0.5, ahead + 0.5, right - 0.5, right + 0.5, 4.5)


# Boxes: ahead from, ahead to, right from, right to, height.
PIECES = {"G1": pillar(-40, -8), "G2": pillar(-40, 8)}
PIECES.update({f"P{i + 1}": pillar(a, -18) for i, a in enumerate((-60, -45, -30, -15))})
PIECES.update({f"W{i + 1}": (a, a + 4, 21.75, 22.25, 4.5) for i, a in enumerate((-20, -16, -12))})
PIECES["B"] = (30, 40, -45, -25, 10.5)
WALLS = {
    "wall-left": (-80.5, 80.5, -50.5, -49.5, 3), "wall-right": (-80.5, 80.5, 49.5, 50.5, 3),
    "wall-behind": (-80.5, -79.5, -50, 50, 3), "wall-far": (79.5, 80.5, -50, 50, 3),
}
ALL = {**PIECES, **WALLS}
BACK, HIGH = 7 * math.cos(math.radians(15)), 6.7


def enter(start, step, box):
    """The first t >= 0 at which start + t * step is in the box, or None."""
    low, high = 0.0, math.inf
    for axis, (a, b) in enumerate(((box[0], box[1]), (box[2], box[3]), (0, box[4]))):
        if abs(step[axis]) < 1e-12:
            if not a <= start[axis] <= b:
                return None
            continue
        t0, t1 = sorted(((a - start[axis]) / step[axis], (b - start[axis]) / step[axis]))
        low, high = max(low, t0), min(high, t1)
        if low > high:
            return None
    return low


def between(eye, point):
    """The first thing between the eye and the point, or None."""
    step = tuple(q - p for p, q in zip(eye, point))
    for name, box in ALL.items():
        t = enter(eye, step, box)
        if t is not None and t < 1:
            return name
    return None


def behind(eye, point):
    """What the line from the eye meets after passing the point."""
    step = tuple(q - p for p, q in zip(eye, point))
    best, name = (-eye[2] / step[2], "ground") if step[2] < 0 else (math.inf, "sky")
    for other, box in ALL.items():
        t = enter(eye, step, box)
        if t is not None and 1 < t < best:
            best, name = t, other
    return name


def kind(name):
    if name in ("ground", "sky"):
        return name
    if name.startswith("wall"):
        return "outer wall"
    return {"G": "pillar", "P": "pillar", "W": "brick", "B": "building"}[name[0]]


def look(ahead, right):
    """From a place of the vehicle, aiming at the tank."""
    length = math.hypot(ahead, right)
    u = (-ahead / length, -right / length)
    side = (-u[1], u[0])
    eye = (ahead - BACK * u[0], right - BACK * u[1], HIGH)
    muzzle = (ahead + 2.95 * u[0], right + 2.95 * u[1], 3.25)
    ring = [(-u[0] + side[0] * s, -u[1] + side[1] * s, 1.75) for s in (-0.9, 0, 0.9)]
    turret = [(side[0] * s, side[1] * s, 3.0) for s in (-1.5, 0, 1.5)]
    own = [(ahead + side[0] * s, right + side[1] * s, 2.0) for s in (-1.5, 0, 1.5)]
    return {
        "hidden": [between(eye, p) for p in ring],
        "stopped": [between(muzzle, p) for p in ring],
        "turret": {kind(behind(eye, p)) for p in turret},
        "own": {kind(behind(eye, p)) for p in own},
    }


def free(ahead, right):
    return math.hypot(ahead, right) >= 14 and not any(
        b[0] - 2 <= ahead <= b[1] + 2 and b[2] - 2 <= right <= b[3] + 2 for b in PIECES.values())


def sight():
    print("firing arc, 14 to 22 m, 90 degrees each side: ring hidden, shot stopped, behind the turret")
    arc = [look(-d * math.cos(math.radians(a)), d * math.sin(math.radians(a)))
           for d in (14, 18, 22) for a in range(-90, 91, 15)]
    print("  ", sum(any(s["hidden"]) for s in arc), sum(any(s["stopped"]) for s in arc),
          sorted(set().union(*(s["turret"] for s in arc))))
    total, counts = 0, collections.Counter()
    for ahead in range(-75, 0):
        for right in range(-47, 48):
            if not free(ahead, right):
                continue
            total += 1
            s = look(ahead, right)
            counts["ring wholly hidden"] += all(s["hidden"])
            counts["shot stopped for part of the ring"] += any(s["stopped"])
            counts["building behind the turret"] += "building" in s["turret"]
            counts["pillar or brick behind own vehicle"] += bool(s["own"] & {"pillar", "brick"})
    print(f"near half, places 1 m apart, 14 m or more from the tank: {total}")
    for name, n in counts.items():
        print(f"  {name}: {n}")


def plan():
    print("map: column 2 m, line 5 m; each cell is looked at from its middle")
    for ahead in range(40, -81, -5):
        row = ""
        for right in range(-50, 51, 2):
            mark = " "
            for name, b in PIECES.items():
                if b[0] - 2.5 < ahead <= b[1] + 2 and b[2] - 1 < right <= b[3] + 1:
                    mark = name[0]
                    break
            if mark == " " and ahead == 0 and right == 0:
                mark = "T"
            elif mark == " " and ahead == -70 and right == 0:
                mark = "V"
            elif mark == " " and -75 <= ahead < 0 and -48 < right < 48 and free(ahead, right):
                s = look(ahead, right)
                mark = "X" if all(s["hidden"]) else "s" if any(s["stopped"]) else "b" if "building" in s["turret"] else "."
            row += mark
        print(f"{ahead:4d} |{row}|")


def colours():
    things = {"player paint": "#a8abad", "player panel": "#777a7c", "tank ochre": "#cf9432", "turret red": "#a8402b"}
    greys = {"pale #b5b0a6": "#b5b0a6", "kit concrete #948f85": "#948f85", "dark #6a675f": "#6a675f", "asphalt #3c3b39": "#3c3b39",
             "kit brick #8c452e": "#8c452e"}
    print("flat, worst of three kinds of sight")
    for grey, g in greys.items():
        print(f"  {grey:22}", "  ".join(f"{n} {min(apart(linear(c), linear(g), v) for v in VISION):.1f}" for n, c in things.items()))
    for place in ("overcast", "clear day", "low sun"):
        print(f"{place}: at 10 / 54 m")
        for grey, g in greys.items():
            print(f"  {grey:22}", "  ".join(f"{n} {lowest(linear(c), linear(g), place, 10):.1f}/{lowest(linear(c), linear(g), place, 54):.1f}" for n, c in things.items()))


def others():
    red, trim = linear("#a8402b"), linear("#7d8a86")
    print("overcast, 10 m: turret red against a duller brick")
    for name, g in {"brown #6b5a4c": "#6b5a4c", "greyish #7d7264": "#7d7264"}.items():
        print(f"  {name:22} {lowest(red, linear(g), 'overcast', 10):.1f}")
    print("overcast, 10 m: the tank's accent #7d8a86 against the dark grounds")
    for g in ("#6a675f", "#3c3b39"):
        print(f"  {g:22} {lowest(trim, linear(g), 'overcast', 10):.1f}")
    print("overcast, 10 m: turret red against the dark grounds, by light and sight")
    for g in ("#6a675f", "#3c3b39"):
        for sun in (True, False):
            values = {v: apart(seen(red, "overcast", sun, 10), seen(linear(g), "overcast", sun, 10), v) for v in VISION}
            print(f"  {g:10} {'sun' if sun else 'shade':6}", "  ".join(f"{v} {x:.1f}" for v, x in values.items()))


if __name__ == "__main__":
    sight()
    plan()
    colours()
    others()
