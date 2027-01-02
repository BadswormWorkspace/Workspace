# Scrap Arena in Unreal: the things that dress the first scene's yard

Issue #485, level and encounter designer (rex), 2027-01-02.
**A list, not a plan. Nothing was downloaded, built in an editor or rendered.**
Where each thing stands is in [the yard plan](unreal-first-scene-yard.md) and is
not repeated or changed here; surfaces and skies are in
[the references](unreal-first-scene-references.md).

The three states:

- **Exists:** a model or an object is there to use. It may still have to be
  brought into Unreal.
- **To make:** the yard plan asks for it and it is not there.
- **Proposed:** not in the yard plan, or not chosen.

The vehicle, the tank and the part cut off are not scenery and are not listed.

## In short

Every solid thing the yard plan asks for, except the outer walls and the ground,
**already exists in our building kit.** None of the kit has been brought into
Unreal: the trial draws its building as plain boxes.

## The list

| Thing (mark in the yard plan) | How many | State | What there is | Licence | What is missing |
|---|---|---|---|---|---|
| Concrete pillar (`G`, `P`) | 6 | exists | kit `concrete_pillar`, 1 × 4.5 × 1 m | ours | bringing it into Unreal |
| Brick wall (`W`) | 3 | exists | kit `brick_wall`, 4 × 4.5 × 0.5 m: higher than the outer walls | ours | bringing it into Unreal |
| Building (`B`) | 1 | exists | kit pieces, [below](#the-building); how they stand and fall is in the trial | ours | bringing the models into Unreal |
| Outer walls | 4 sides | to make | the trial's plain boxes, 3 m high | the engine's own cube | a concrete surface on them |
| Ground | 1 | to make | the trial's flat box | the engine's own cube | the surface: [candidates](unreal-first-scene-references.md#what-is-seen-piece-by-piece) |
| Materials `concrete`, `brick`, `steel`, `glass`, `cut` | 5 | to make | the names, in the kit's files; surfaces proposed for the first three | candidates CC0, none taken | the materials in Unreal, and what a broken face (`cut`) looks like |
| Sun and sky | 1 | exists | the trial's, from the engine | the engine's own | the light of the place, which is [not chosen](unreal-first-scene-references.md#the-light-the-choice-is-open) |
| Sky picture | 1 | proposed | Poly Haven skies in the references | CC0, not downloaded | the choice of the light |
| Rubble at the foot of the walls | a few heaps | proposed | nothing of ours as a heap; Fab Junkyard is a candidate | Fab Standard, [not known to be claimed](fab-packs.md) | making it, or claiming and choosing |
| Shapes on the horizon, beyond the walls | one or two | proposed | kit `water_tower_*`, `storage_tank`, `light_pole` | ours | the owner's and the art's liking; whole models, out of reach |

**Ours** means Scrap Arena's original art: all rights reserved, not under the
repository's MIT licence
([third party notices](../../THIRD_PARTY_NOTICES.md)). The files are in the asset
store, listed in `assets.manifest`, and never in Git; their source is
`projects/scrap-arena/art/kit/build_kit.py`. The engine's own objects come under
Unreal's licence, which was not read again for this page.

The outer walls are not proposed in kit pieces: the kit's `concrete_wall` is
4.5 m high and 4 m long, and the walls run for about half a kilometre.

The posts, the blocks, the far gate, the workshop's square and the painted lines
of the trial's yard are out, as the yard plan says.

## The building

The trial's workshop, as `Workshop` in its `Structure.cpp` puts it together.

| Piece | How many | Cubes in each | Cubes |
|---|---|---|---|
| `concrete_pillar` | 16 | 36 | 576 |
| `brick_wall` | 6 | 72 | 432 |
| `window_wall` | 7 | 72 | 504 |
| `floor_slab` | 2 | 400 | 800 |
| `steel_beam` | 4 | 20 | 80 |
| `corrugated_roof` | 4 | 200 | 800 |
| **All** | 39 | | 3,192 |

- Each piece exists twice in the kit: **whole, as one mesh**, and **cut into
  cubes**, one mesh for each.
- The pillars of `G` and `P` are 216 cubes more, and the wall `W` another 216.
- **To be settled by dante and silas:** drawing the real shapes cube by cube may
  cost too much. The whole mesh is the cheap way, and a piece drawn whole cannot
  show a hole: it would do only for what never breaks in this scene, or until it
  is hit. Which of these the scene's yard needs is not written anywhere.

## About the kit's files

- **No texture coordinates:** each file read carries positions and normals only.
  A texture would have to be laid by world position, or the kit given
  coordinates.
- Their materials go by name, as the machines' do.
- The script that brings the machines into Unreal was not tried on the kit.

## How this was read, and not checked

Cubes and the building come from `PieceData.h` and `Structure.cpp` on the branch
of #496 at `f1cdfa8b`, not merged. Meshes, materials and coordinates come from
the header of the `.glb` files of the pieces in the two tables, and of their cut
versions; each file matched its SHA-256 in `assets.manifest`. Not checked: how
any of it looks in Unreal, what it costs, and whether the pieces of `G`, `P` and
`W` should break when hit.
