# Spiked coupe: model evidence (#119)

**Status:** model built and verified; the owner approved the look ("si", in mira's chat, 2026-12-30).

The design is original. It takes the traits of the owner's reference picture of
an armoured, spiked sports car and copies none of it or of the car in it; the
picture is not in the repository.

## What is built

`art/spiked_coupe/build_spiked_coupe.py`, types `coupe_wheel` (drawn four
times, the right ones turned half round), `coupe_hull` and `coupe_cabin`. The
wheel is the turbine truck's, smaller, with a low tyre on a wide rim. The cabin
is open between its bars, with a driver at the wheel. Ports on the hood and the
hull's rear. No pivot.

## Checks run

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/spiked_coupe/build_spiked_coupe.py`, from `game/` | builds; 46 anchors on the hull, 10 on the cabin |
| `art/shared/verify_base.py` on the layout | PASS, 101270 triangles of 200000, with the wheel motion checks (`spiked_coupe` in `motion_checks.WHEELED`): steer to 34 degrees, travel 0.15 m |
| Headless Godot editor import of `game/` | exit 0, no line with "error" |
| `blender -b --factory-startup -P ../art/spiked_coupe/build_spiked_coupe.py -- --finishes=<folder>`, from `game/` | captures `coupe-{l1-scrap,l2-war,l3-painted}-*`, copied to `workspace/2026-12-25_scrap-arena/captures/` |

## Not checked

- The driver is part of the cabin's model and does not move.
- No port on the cabin's roof: it does not fall on a cube face.
- The game does not load this base.
