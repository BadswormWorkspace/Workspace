"""Check the faction colours in the light of several places, without cel shading.

  python projects/scrap-arena/art/bible/check_places.py

check_palette.py repeats the bands of the Godot game, which stay there while it
is frozen (#399). This one is for the realistic look (#404): each colour is lit
by a sun and a sky, mirrors a little of the sky, and fades into the haze of the
place. It prints the lowest distance between the paints of two factions, in sun
and in shade, over normal vision and the two red-green deficiencies, at 10, 25
and 54 m; then the player's grey against them at 10 m; then how much rust or
dust a paint can take before it is mistaken for another faction's.

The lights are the art director's estimates: they are not measured, and not taken
from an engine. The check knows no tone mapping, shape, reflection of other
things or glow. Use it to find a weak pair, not to approve a place. It always
exits with 0.
"""

import json
import math
from itertools import combinations
from pathlib import Path

from check_palette import DISTANCES, FLOOR, VISION, apart, linear

SKY_MIRRORED = 0.04  # what a painted surface seen from the front gives back
# Light on a side in the sun, light in the shade, colour of the haze (all linear), metres at which the haze hides two thirds.
PLACES = {
    "clear day": ((1.00, 0.96, 0.88), (0.17, 0.21, 0.28), (0.55, 0.66, 0.80), 600),
    "overcast": ((0.55, 0.58, 0.62), (0.28, 0.30, 0.33), (0.52, 0.55, 0.58), 300),
    "low sun": ((1.00, 0.70, 0.42), (0.16, 0.16, 0.22), (0.85, 0.50, 0.26), 250),
    "misty woods": ((0.40, 0.45, 0.41), (0.16, 0.19, 0.17), (0.42, 0.47, 0.44), 90),
    "Mars, day": ((0.90, 0.72, 0.52), (0.26, 0.19, 0.13), (0.68, 0.48, 0.30), 250),
    "Mars, sunset": ((0.34, 0.37, 0.45), (0.09, 0.10, 0.14), (0.30, 0.34, 0.42), 250),
}
WEAR = {"rust": "#7a4526", "pale dust": "#b39b7c"}


def seen(rgb, place, sun, distance):
    lit, shade, haze, reach = PLACES[place]
    light = lit if sun else shade
    fog = 1 - math.exp(-distance / reach)
    return tuple((c * l + SKY_MIRRORED * s) * (1 - fog) + h * fog for c, l, s, h in zip(rgb, light, shade, haze))


def lowest(a, b, place, distance):
    return min(apart(seen(a, place, sun, distance), seen(b, place, sun, distance), v) for sun in (True, False) for v in VISION)


def main():
    data = json.loads((Path(__file__).parent / "palette.json").read_text(encoding="utf-8"))
    paint = {name: linear(slots["paint"]) for name, slots in data["factions"].items()}
    flag = lambda x: f"{x:7.1f}" + ("*" if x < FLOOR else " ")

    print(f"paint against paint, lowest of sun, shade and three kinds of sight; * under {FLOOR:g}")
    print("  " + "place".ljust(14) + "pair".ljust(24) + "".join(f"{d} m ".rjust(8) for d in DISTANCES))
    for place in PLACES:
        for a, b in combinations(paint, 2):
            print("  " + place.ljust(14) + f"{a} / {b}".ljust(24) + "".join(flag(lowest(paint[a], paint[b], place, d)) for d in DISTANCES))

    print("\nthe player's paint against each faction's, 10 m")
    grey = linear(data["player"]["paint"])
    for place in PLACES:
        print("  " + place.ljust(14) + "  ".join(f"{name}{flag(lowest(grey, paint[name], place, 10))}" for name in paint))

    print("\nhow much of a paint wear can cover, in steps of 5%, before it is under the floor from another paint at 25 m")
    print("(places where the clean paints are already under it are left out)")
    for wear, colour in WEAR.items():
        for name, clean in paint.items():
            for place in PLACES:
                for part in range(0, 105, 5):
                    worn = tuple(c + (w - c) * part / 100 for c, w in zip(clean, linear(colour)))
                    near = [other for other in paint if other != name and lowest(worn, paint[other], place, 25) < FLOOR]
                    if near:
                        if part:
                            print(f"  {wear:10} {name:11} {place:13} {part:3d}%  then like {', '.join(near)}")
                        break


if __name__ == "__main__":
    main()
