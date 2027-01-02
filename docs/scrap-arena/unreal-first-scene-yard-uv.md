# Scrap Arena in Unreal: the yard's UV and material needs still open

**A list, proposed, not a plan.** Issue
[#567](https://github.com/BadswormWorkspace/Workspace/issues/567), by rook, for
[#485](https://github.com/BadswormWorkspace/Workspace/issues/485), 2027-01-02. Paper
only: no model or picture was opened and no engine was run. Agreed with mira-artist,
who leaves the three open things to rook, on paper. No file is touched until the
owner decides to make them.

It reads [the yard plan](unreal-first-scene-yard.md),
[the yard's things](unreal-first-scene-props.md),
[what the move must keep for each model](model-carryover.md), and mira's proposals:
[the machines' materials](unreal-first-scene-materials.md) and the kit pieces'
materials, which is not in a pull request yet.

## For the minimal demo

Nothing is added to it. mira's proposal gives the
[minimal demo](https://github.com/BadswormWorkspace/Workspace/issues/545) flat
colours by name on the kit's files as they are, with no texture coordinates and no
image.

## Covered by mira, not redone here

- `concrete_pillar`, `brick_wall`, `window_wall`, `floor_slab`, `steel_beam` and
  `corrugated_roof`, whole and cut into cubes: copies with coordinates, and their
  materials.
- The outer walls and the ground: concrete laid by world position, and a ground
  colour.
- The brick image.
- The vehicle, the tank and an uncovered cube.

## Open

Each is proposed or missing in [the yard's list](unreal-first-scene-props.md). None is
in the minimal demo.

| Thing | Today | Coordinates needed | Materials, proposed | Needs first |
| --- | --- | --- | --- | --- |
| Shapes on the horizon: `water_tower_leg`, `water_tower_tank`, `water_tower_roof`, `storage_tank`, `light_pole` | kit models exist, not brought into Unreal | no: far, out of reach, never broken | the materials already proposed, by name, darker or hazed by the light of the place; no new one | the owner's and the art's liking |
| Rubble heaps at the foot of the walls | no heap of ours; a look study exists, below | only if textured: a box projection in metres, as for the kit | `concrete`, `brick`, `steel`; no new one | a choice: make them, or claim a pack |
| Sky picture | [CC0 candidates](unreal-first-scene-references.md#the-light-the-choice-is-open), none downloaded | no | it is not a surface | the choice of the light, and the owner's yes to download |

## Rubble: start from the study

The [rubble look sheet](../../projects/scrap-arena/evidence/rubble-look-sheet.md)
([#86](https://github.com/BadswormWorkspace/Workspace/issues/86), script
`projects/scrap-arena/art/rubble/build_rubble_sheet.py`) shows one rubble cube each
of metal, concrete, wood and rubber, whole and cut.

**What is recorded of the owner's answer,** 2026-12-30: the sheet's page quotes it on
the wood and rubber colours only, "si vanno bene" (they are fine), and no answer on
the metal and concrete ones. The
[closing note of #86](https://github.com/BadswormWorkspace/Workspace/issues/86) says
the owner approved the look and the merge in the producer's chat, without the words.

- **It is not a heap, and it has no brick.** It is a look study of single cubes.
- **It is drawn in cel shading, which was dropped since**
  ([Art Bible](art-bible.md#how-it-is-drawn)). Its shapes and its way of telling
  materials apart are a starting point; its rendering is not.
- **Brick rubble stays red,** not grey like concrete (the owner,
  [direction](../../projects/scrap-arena/direction.md), 2026-12-31).

## Not known

- How far the horizon shapes would stand, and so whether a flat colour reads there.
- Which material names each of the five horizon files carries: not read for this page.
- What any of it costs.
