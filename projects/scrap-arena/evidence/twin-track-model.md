# Twin-track mech: model evidence (#116)

**Status:** model built and verified; the owner approved the look ("si", in mira's chat, 2026-12-30).

The design is original. It takes the traits of the owner's reference picture of
an armoured torso on two triangular tracks and copies none of it; the picture is
not in the repository.

## What is built

`art/twin_track/build_twin_track.py`, types `twin_track` (drawn twice, the
right one turned half round), `twin_pelvis`, `twin_torso`, `twin_arm_claw` and
`twin_arm_drill`. Ports on the torso's roof and back; a pivot for the torso's
turn and one for each shoulder. The tracks declare none.

## Checks run

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/twin_track/build_twin_track.py`, from `game/` | joint checks PASS: each arm at -20, 0 and 35 degrees crosses neither the torso nor, through the torso's full turn in steps of 15 degrees, the tracks; anchors on pelvis and torso |
| `art/shared/verify_base.py` on the layout | PASS, 108061 triangles of 200000 |
| Headless Godot editor import of `game/` | exit 0, no line with "error" |
| `blender -b --factory-startup -P ../art/twin_track/build_twin_track.py -- --finishes=<folder>`, from `game/` | captures `twin-{l1-scrap,l2-war,l3-painted}-*`, copied to `workspace/2026-12-25_scrap-arena/captures/` |

## Not checked

- The belt does not move: it is one still part of the track.
- Elbows and wrists have no joint.
- The game does not load this base.
