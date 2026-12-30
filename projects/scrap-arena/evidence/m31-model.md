# M31: the model (#105)

2026-12-30, mira-artist. The base of
`docs/scrap-arena/mech-m31-design.md`, built by
`projects/scrap-arena/art/m31/build_m31.py`. An original design: the owner's
illustration set the traits and is not copied or committed.

Status: built and checked; the owner approved the look on 2026-12-30 ("va bene", chat with mira-artist).

## Steps

Commands run from `projects/scrap-arena/game/`, with `blender` standing for
`blender -b --factory-startup`, except the layout check, run from the
repository root.

| Step | Command | Result |
| --- | --- | --- |
| Cells | `python projects/scrap-arena/evidence/m31_layout_check.py` | `m31 layout: PASS` |
| Build and joint checks | `blender -P ../art/m31/build_m31.py` | `m31 joint checks: PASS` |
| Verify | `blender -P ../art/shared/verify_base.py -- ../art/m31/m31_layout.json ../art/m31/m31.blend` | `verify m31: PASS`, 77982 triangles of 200000 |
| Pipeline | `blender -P ../art/shared/tests/test_base_pipeline.py` | `base pipeline: PASS` |
| Renders | `blender -P ../art/m31/build_m31.py -- --finishes=<folder>` | front, side and three-quarter in L1, L2 and L3 |

The renders are `workspace/2026-12-25_scrap-arena/captures/m31-*.png`.

## What the joint checks measure

On the built parts, with the hardware of each joint left out:

- each leg at a grid of hip, knee and ankle angles: nothing passes through
  the hips or another segment, and nothing stands above y 3.0;
- each arm at a grid of shoulder and elbow angles: nothing passes through the
  torso, the carriage or the upper arm, and nothing goes below y 3.0;
- the cannon at -15, 0 and 20 degrees against the torso and the carriage;
- the torso's turn: what turns with it stays above the waist, and the arms
  stay outside the waist's radius;
- the clamp hands reach z -2.0 and no further.

They sample the ranges; a pose between two samples is not checked.

## Skin anchors

`verify` does not ask a body type to have anchors, and the pipeline drops
without a word a face whose rays meet no solid of the type: at `c921fed` the
upper arms had none (found in review). The outer plate of each upper arm now
covers a cube face, and each has one anchor; the joint checks fail when a body
type of this base has none.

## Choices the design leaves to the model

- The knee and the elbow are held from the outer side only: the cells on the
  inner side belong to the hips and the torso.
- The right pauldron stands outboard of the carriage's cheek, and both arms
  share the shape.
- The `cannon` port has no drawn marker: the carriage's cubes start at that
  port, so the cut would drop the marker whole. With the carriage off, the
  deck there is bare.
- The painted finish is olive with ochre hazard stripes. The finishes are
  colours and wear set for these renders; the game draws its own.

## Not done

- Not in the game, and not animated (both outside #105).
