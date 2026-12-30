# Turbine truck: model evidence (#114)

**Status:** model built and verified; the owner approved the look ("si mi piace", in mira's chat, 2026-12-30).

The design is original. It starts from the owner's reference picture of a tall
war truck with a turbine on its roof and copies none of it; the picture is not
in the repository.

## What is built

`art/turbine_truck/build_turbine_truck.py`, types `turbine_chassis`,
`turbine_cab`, `turbine_hold`, `turbine_wheel` (drawn four times) and
`turbine_battery` (two cannons and a radial turbine on the cab's roof).

## Checks run

| Command | Result |
| --- | --- |
| `art/shared/verify_base.py` on the layout | PASS, 150830 triangles of 200000 |
| Headless Godot editor import of `game/` | exit 0, no line with "error" |
| `blender -b --factory-startup -P ../art/turbine_truck/build_turbine_truck.py -- --finishes=<folder>`, from `game/` | captures `turbine-{l1-scrap,l2-war,l3-painted}-*`, copied to `workspace/2026-12-25_scrap-arena/captures/` |

## Not checked

- Steering and suspension travel: the base has no entry in the motion checks,
  and the only keep-clear volume is the front wheel's spin and travel.
- The battery's traverse: it is fixed, with no pivot.
- How it drives: the game does not load this base.
