"""Compare the proposed lights of the effects with the colours the game reserves.

  python projects/scrap-arena/art/bible/check_effects.py

It reuses the haze and the distances of check_palette.py on colours that give
their own light, so without the three bands. Each figure is the worst case over
10, 25 and 54 m and over normal vision and the two red-green deficiencies. It
judges colour only: no size, glow, movement or background. It fails if a light
marked as free falls under FLOOR from a signal; the others are listed because
the supplement says how they may be used.
"""

import sys
from itertools import combinations

from check_palette import DISTANCES, FLOOR, VISION, apart, hazed, linear

LIGHTS = {  # name: colour, and whether it may be used freely
    "Martian violet": ("#a855ff", True),
    "Martian pale core": ("#d9b3ff", True),
    "fortress cold white": ("#dcecff", True),
    "fortress amber lamp": ("#ffb52e", False),
    "Scavenger pale spot": ("#fff0c8", False),
    "Scavenger hot orange": ("#ff7a1e", False),
}
SIGNALS = {  # where each is set: art-bible.md, "Colours the game already uses"
    "enemy shot": "#ff404d",
    "tank about to fire": "#ff8c1a",
    "salvage, module": "#4dff8c",
    "salvage, scrap": "#ffd940",
    "the player's shot": "#ffb833",
}


def worst(a, b):
    return min(
        apart(hazed(linear(a), d), hazed(linear(b), d), vision)
        for d in DISTANCES for vision in VISION
    )


def main():
    failed = False
    for name, (colour, free) in LIGHTS.items():
        nearest = sorted((worst(colour, value), signal) for signal, value in SIGNALS.items())
        bad = free and nearest[0][0] < FLOOR
        failed |= bad
        print(f"{name:22} {colour}  {'FAIL' if bad else 'free' if free else 'restricted':10} "
              + ", ".join(f"{signal} {value:.1f}" for value, signal in nearest[:2]))
    print("\nBetween the lights")
    for (a, (x, _)), (b, (y, _)) in combinations(LIGHTS.items(), 2):
        print(f"{worst(x, y):5.1f}  {a} / {b}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
