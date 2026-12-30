# Spider walker: model evidence (#115)

**Status:** model built and verified; the owner liked the preview ("ragno ok",
in mira's chat, 2026-12-30). The three finishes are waiting for the owner.

The design is original. It takes the traits of the owner's reference picture of
a six-legged walker (low hull, jointed legs, turret with pods) and copies none
of it; the picture is not in the repository.

## What is built

`art/spider_walker/build_spider_walker.py`, types `spider_hull`,
`spider_abdomen`, `spider_leg_front`, `spider_leg_mid`, `spider_leg_rear` (each
drawn twice, the second turned half round) and `spider_turret`. Ports on the
roof and the rear; a pivot for the turret and one for each leg's hip.

## Checks run

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/spider_walker/build_spider_walker.py`, from `game/` | joint checks PASS: six legs at the ends and middle of a 15 degree swing cross neither the body nor each other, hips and mounts aside; anchors on hull and abdomen |
| `art/shared/verify_base.py` on the layout | PASS, 77453 triangles of 200000 |
| Headless Godot editor import of `game/` | exit 0, no line with "error" |
| `blender -b --factory-startup -P ../art/spider_walker/build_spider_walker.py -- --finishes=<folder>`, from `game/` | captures `spider-{l1-scrap,l2-war,l3-painted}-*`, copied to `workspace/2026-12-25_scrap-arena/captures/` |

## Not checked

- How it walks: there is no gait, no animation, and no joint below the hip.
- The turret's sweep over its full turn against the stacks and tanks.
- The game does not load this base.
