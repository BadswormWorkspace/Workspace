# Raider: model evidence (#322)

**Status:** built and verified. The owner approved the silhouette of the uncut
model, then, on 2027-01-01, the final look of the cut one together with the
shorter exhaust. "Raider" is a working name.

## Reference

The outside-the-cities faction board the owner chose in #209:
`faction-board-raiders-04`, picture 5 (`faction-style-boards.md`). It shows one
view, so the far side is mirrored and the rear is designed in the script. The
design is original and copies no reference.

## What is built

`art/raider/build_raider.py`: a tall four-wheel truck in ochre with red
patches, a spiked drum with a skull on its nose, a winch under it, a cab with a
low laid back windscreen and a row of roof lamps, gear, stacks and a fuel tank
behind, and a long cannon on the roof. Module types: `raider_wheel`,
`raider_hull`, `raider_cab`, `raider_turret`, `raider_gun`. The core stands
inside the lower cab, whose walls belong to the hull.

The owner's correction on the first views was the windscreen, too square, and
the cannon; both were redrawn from the picture before the silhouette was
approved.

Changes from the approved silhouette, made so the modules cut cleanly and the
wheels steer clear:

- the hood is narrower and the wheels stand a little further out;
- the fenders are higher and wider, on one stalk each, with a higher front lip;
- the roof lamps are a little smaller and lower;
- the turret stands on a seat on the roof; it turns the cannon's body, and the
  barrel alone elevates;
- the rear bumper is taller, under the rear port;
- the tall exhaust ends lower, so the cannon's tail passes over it when the
  turret turns.

## Checks run

On the branch of #369, on 2027-01-01, with the models then in another folder. The paths below are from
`projects/scrap-arena/`.

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P art/raider/build_raider.py` | builds |
| `blender -b --factory-startup -P art/shared/verify_base.py -- art/raider/raider_layout.json art/raider/raider.blend` | PASS, with the wheel motion checks |
| `blender -b --factory-startup -P art/shared/tests/test_base_pipeline.py` | exit 0 |
| `npm run assets -- verify` | nothing absent or damaged |

The checks of that branch that belonged to the earlier engine's build are not listed here; they are in #369.

A one-off script, not committed, turned the cannon through a full circle in
five-degree steps with the barrel at -8, 0 and 40 degrees: nothing of the turret
or the gun crosses the hull or the cab. The parts that seat the turret and feed
it were left out, since they touch by design.

## Not done

- No render of the turret turned or the cannon elevated.
- Nothing loads this base: it has not been brought into Unreal.
- Not built again since its files moved to `models/raider` (2027-01-02): the script's output folder and the five
  `model` paths of the layout were edited by hand, and the model files are the same, by hash. The recipe still reads
  the core's numbers from `game/data/modules/core.tres`, through `art/shared/base_pipeline.py`: **it waits for step 2
  of the removal plan**, which gives those numbers a place outside `game/`. Removing `game/` before that step would
  break this recipe, as it would the other machines'.
- Where the model is simpler than the picture: the skull is faceted, the red
  patches are geometric, the hoses take the glass colour, there is less
  machinery behind the cab and the hood is shorter.
