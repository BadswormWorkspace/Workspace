"""Check the proposed faction palettes in the game's cel light, without Godot.

  python projects/scrap-arena/art/bible/check_palette.py

It repeats the arithmetic of game/shaders/cel_light.gdshaderinc (three bands)
and the depth haze of game/scripts/levels/look.gd on flat colours, then prints:

- the self test: the vehicle's own slots against pixels of the capture
  m2-stage-7-vehicle.png;
- each slot of palette.json as the game would draw it;
- how far apart the factions stay, and from the ground and the reserved
  colours: 100 times the distance in OKLab, for normal vision and for the two
  red-green deficiencies (Machado et al. 2009, severity 1);
- the player's greys: one from the other, from the paint of each faction and
  from the ground, at 10 m, since the camera stays close to the player.

It judges colour only: no shape, outline, wear, dirt or glow. Exit code 1 if
the self test fails, a pair of factions falls under FLOOR, or the player's
paint does at 10 m.
"""

import json
import math
import sys
from itertools import combinations
from pathlib import Path

SHADOW = (0.38, 0.26, 0.42)  # shadow_tint
SUN = (1.0, 0.86, 0.62)  # Look.SUN_COLOUR
MIDDLE = 0.45  # CEL_MIDDLE
HAZE, HAZE_BEGIN, HAZE_END, HAZE_AMOUNT = (0.93, 0.70, 0.48), 15.0, 100.0, 0.6  # Look, sRGB
BANDS = {
    "shadow": SHADOW,
    "middle": tuple(s + MIDDLE * (l - s) for s, l in zip(SHADOW, SUN)),
    "lit": SUN,
}
DISTANCES = (10, 25, 54)  # metres; 54 is the first wave (variants-readability.md)
FLOOR = 8.0  # proposed, not calibrated with players
VISION = {
    "normal": ((1, 0, 0), (0, 1, 0), (0, 0, 1)),
    "protan": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    "deutan": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
}
# The slots as SLOT_MATERIALS has them, and what the capture shows.
SELF_TEST = [
    ("#b3b5a8", "shadow", "#736171"), ("#b3b5a8", "middle", "#94887c"),
    ("#757a75", "shadow", "#4a404d"), ("#757a75", "middle", "#605b55"),
    ("#ed8c1f", "shadow", "#9a4a11"),
]


def linear(colour):
    values = colour if isinstance(colour, tuple) else tuple(int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values)


def hexed(rgb):
    out = "#"
    for v in rgb:
        v = min(max(v, 0.0), 1.0)
        out += f"{round(255 * (v * 12.92 if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055)):02x}"
    return out


def hazed(rgb, distance):
    t = min(max((distance - HAZE_BEGIN) / (HAZE_END - HAZE_BEGIN), 0.0), 1.0)
    fog = t * t * (3 - 2 * t) * HAZE_AMOUNT
    return tuple(c * (1 - fog) + h * fog for c, h in zip(rgb, linear(HAZE)))


def drawn(colour, band, distance=0.0):
    return hazed(tuple(c * b for c, b in zip(linear(colour), BANDS[band])), distance)


def oklab(rgb, vision="normal"):
    r, g, b = (min(max(sum(m * c for m, c in zip(row, rgb)), 0.0), 1.0) for row in VISION[vision])
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def apart(a, b, vision="normal"):
    return 100 * math.dist(oklab(a, vision), oklab(b, vision))


def main():
    data = json.loads((Path(__file__).parent / "palette.json").read_text(encoding="utf-8"))
    factions, failed = data["factions"], False

    print("self test: slot, band, computed, capture")
    for colour, band, seen in SELF_TEST:
        got = hexed(drawn(colour, band))
        off = max(abs(int(got[i:i + 2], 16) - int(seen[i:i + 2], 16)) for i in (1, 3, 5))
        failed |= off > 2
        print(f"  {colour} {band:6} {got} {seen} {'ok' if off <= 2 else 'FAIL'}")

    print("\nas drawn, close: shadow, middle, lit")
    for name, slots in factions.items():
        for slot in data["slots"]:
            print(f"  {name:10} {slot:8} {slots[slot]}  " + " ".join(hexed(drawn(slots[slot], b)) for b in BANDS))

    print(f"\nfactions apart, paint against paint; the lowest of the three bands (floor {FLOOR:g})")
    print("  " + "pair".ljust(24) + "".join(f"{v} {d} m".rjust(13) for v in VISION for d in DISTANCES))
    for a, b in combinations(factions, 2):
        row = [min(apart(drawn(factions[a]["paint"], band, d), drawn(factions[b]["paint"], band, d), v) for band in BANDS)
               for v in VISION for d in DISTANCES]
        failed |= min(row) < FLOOR
        print("  " + f"{a} / {b}".ljust(24) + "".join(f"{x:13.1f}" for x in row))

    print("\nany slot of one faction near a slot of another (shadow to shadow, middle to middle), under the floor")
    for a, b in combinations(factions, 2):
        for sa in data["slots"][:4]:
            for sb in data["slots"][:4]:
                low = min(apart(drawn(factions[a][sa], band), drawn(factions[b][sb], band)) for band in ("shadow", "middle"))
                if low < FLOOR:
                    print(f"  {a} {sa} / {b} {sb}: {low:.1f}")

    print("\npaint against what is behind it, as drawn in the capture, lowest band: " + ", ".join(f"{d} m" for d in DISTANCES))
    for name, slots in factions.items():
        for behind, colour in data["grounds_as_drawn"].items():
            row = [min(apart(drawn(slots["paint"], band, d), linear(colour) if behind == "sky" else hazed(linear(colour), d))
                       for band in BANDS) for d in DISTANCES]
            print(f"  {name:10} {behind:8}" + "".join(f"{x:8.1f}" for x in row))

    player = data["player"]
    print("\nplayer's greys as drawn (shadow, middle, lit), then at 10 m, lowest band and vision")
    for slot in data["slots"]:
        print(f"  {slot:8} {player[slot]}  " + " ".join(hexed(drawn(player[slot], b)) for b in BANDS))

    def nearest(a, b):
        return min(apart(drawn(a, band, 10), drawn(b, band, 10), v) for band in BANDS for v in VISION)

    for a, b in (("paint", "panel"), ("panel", "steel")):
        print(f"  {a} / {b}: {nearest(player[a], player[b]):.1f}")
    gaps = {f"paint / {name} paint": nearest(player["paint"], slots["paint"]) for name, slots in factions.items()}
    asphalt = linear(data["grounds_as_drawn"]["asphalt"])
    gaps["paint / asphalt"] = min(apart(drawn(player["paint"], band, 10), asphalt, v) for band in BANDS for v in VISION)
    for label, gap in gaps.items():
        failed |= gap < FLOOR
        print(f"  {label}: {gap:.1f}")

    print("\nlamps and accents, unlit, against the colours the game reserves (under twice the floor)")
    for name, slots in factions.items():
        for slot in ("accent", "lamp"):
            for use, colour in data["reserved"].items():
                gap = apart(linear(slots[slot]), linear(colour))
                if gap < 2 * FLOOR:
                    print(f"  {name} {slot} / {use}: {gap:.1f}")

    print("\nFAIL" if failed else "\nPASS")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
