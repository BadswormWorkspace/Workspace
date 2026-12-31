# Siege artillery: model evidence (#118)

**Status:** model built and verified; the owner approved the look ("si", in mira's chat, 2026-12-30).

The design is original. It takes the traits of the owner's reference picture of
a tracked gun carrier with a ramming nose and copies none of it; the picture is
not in the repository.

## What is built

`art/siege_artillery/build_siege_artillery.py`, types `siege_track` (drawn
twice, the right one turned half round), `siege_hull`, `siege_mount` and
`siege_cannon`. Ports on the aft deck and the hull's rear; a pivot for the
mount's turn and one for the gun's elevation. The tracks declare none. The
machine gun on the fore deck and the recoil spade are fixed.

## Checks run

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/siege_artillery/build_siege_artillery.py`, from `game/` | joint checks PASS: the mount from -45 to 45 degrees and the gun from 0 to 30 degrees cross neither each other nor the hull; anchors on both body types |
| `art/shared/verify_base.py` on the layout | PASS, 125524 triangles of 200000 |
| Headless Godot editor import of `game/` | exit 0, no line with "error" |
| `blender -b --factory-startup -P ../art/siege_artillery/build_siege_artillery.py -- --finishes=<folder>`, from `game/` | captures `siege-{l1-scrap,l2-war,l3-painted}-*`, copied to `workspace/2026-12-25_scrap-arena/captures/` |

## Not checked

- The belt does not move: it is one still part of the track.
- The gun has no recoil movement and the spade does not lower.
- The game does not load this base.
