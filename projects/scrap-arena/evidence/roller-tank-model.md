# Roller tank: model evidence (#117)

**Status:** model built and verified; the owner approved the look ("si", in mira's chat, 2026-12-30).

The design is original. It takes the traits of the owner's reference picture of
an armoured tank behind a spiked roller and copies none of it; the picture is
not in the repository.

## What is built

`art/roller_tank/build_roller_tank.py`, types `roller_track` (drawn twice, the
right one turned half round), `roller_hull`, `roller_citadel`, `roller_turret`
and `roller_drum`. Ports on the citadel's roof and the hull's rear; a pivot for
the turret and one for the roller. The tracks declare none. The two gun pods on
the fore deck and the citadel's side guns are fixed.

## Checks run

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/roller_tank/build_roller_tank.py`, from `game/` | joint checks PASS: the turret from -100 to 100 degrees in steps of 10, and the roller through a full turn, cross neither the hull nor the citadel; anchors on both body types |
| `art/shared/verify_base.py` on the layout | PASS, 124560 triangles of 200000 |
| Headless Godot editor import of `game/` | exit 0, no line with "error" |
| `blender -b --factory-startup -P ../art/roller_tank/build_roller_tank.py -- --finishes=<folder>`, from `game/` | captures `roller-{l1-scrap,l2-war,l3-painted}-*`, copied to `workspace/2026-12-25_scrap-arena/captures/` |

## Not checked

- The belt does not move: it is one still part of the track.
- The game does not load this base.
