# Manta: model evidence (#321)

**Status:** built and verified; the owner approved the silhouette on the first
look. "Manta" is a working name.

## Reference

The space faction board the owner chose in #209: `faction-board-space-03`,
picture 1 (`faction-style-boards.md`). It shows one view, so the far side is
mirrored and the rear and the belly are designed in the script. The design is
original and copies no reference.

## What is built

`art/manta/build_manta.py`: a white hull on four splayed legs with fenders, a
mouthed nose with two violet eyes and two blades, slate wings swept up toward
the tail, a low canopy, and a long emitter cannon on the roof's port. Module
types: `manta_wheel`, `manta_hull`, `manta_cab`, `manta_turret`, `manta_gun`.
The core stands inside the hull.

Changes from the approved first look, made so the modules cut cleanly and the
wheels steer clear:

- the fenders sit higher and the tyres are a little smaller;
- the turret stands on a short neck;
- the deck is a little lower under the canopy;
- the blades' tips end below the cannon's cubes;
- the nose has a deeper mouth and the canopy a frame.

## Checks run

From `game/`.

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/manta/build_manta.py` | builds |
| `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/manta/manta_layout.json ../art/manta/manta.blend` | PASS, with the wheel motion checks |
| `blender -b --factory-startup -P ../art/manta/build_manta.py -- --look=<folder>` | the views shown to the owner, rendered from the uncut model |

## Not done

- No render of the turret turned or the cannon elevated.
- The game does not load this base.
- Where the model is simpler than the picture: the machinery under the belly,
  the facets of the front fenders and the canopy's side windows.
