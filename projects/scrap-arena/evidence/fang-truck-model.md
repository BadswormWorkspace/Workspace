# Fang truck: model evidence (#202)

**Status:** built, verified and rendered in three finishes; the owner
approved the look. "Fang truck" is a working name.

## Sketch

The owner chose picture 2 of the night job `sketch-skull-buggy-03` (called L2;
the job folder is not in the repository). The owner agreed that the roof unit
is a turning turret with sights and a long barrel that elevates. The design is
original and copies no reference.

## What is built

After the first model the owner asked for a bigger turret and a wider vehicle.

`art/fang_truck/build_fang_truck.py`: four very large wheels, a fanged snout
fused with a low cab, bare drums, blocks and hoses along the flanks, a long
tail with tanks and pipes, and the turret on the cab's `roof` port.

The turret stands on a taller neck than in the sketch: a lower one claims the
cells the roof port's marker sits in, and the marker is then cut away.

## Checks run

From `game/`.

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/fang_truck/build_fang_truck.py` | builds |
| `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/fang_truck/fang_truck_layout.json ../art/fang_truck/fang_truck.blend` | PASS, 109402 triangles of 200000, with the wheel motion checks |
| `blender -b --factory-startup -P ../art/fang_truck/build_fang_truck.py -- --finishes=<folder>` | three views of each finish, `fang-*` in `workspace/2026-12-25_scrap-arena/captures/` |

The Godot 4.8 headless editor import of the models ran and printed no error
(`godot --headless --path . --editor --quit`, from `game/`).

## Not done

- No render of the turret turned or elevated. The barrel and sights were posed
  at turns 15 degrees apart, at -8, 0 and 40 degrees: they cross no part of the
  hull or cab.
- The game does not load this base.
