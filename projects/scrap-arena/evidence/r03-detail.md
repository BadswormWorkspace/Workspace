# R03: the detail pass, the checks and the renders

Issue #55. R03, the dune buggy, revised to the owner's detail target
(`docs/scrap-arena/detail-target.md`) on the shared bases pipeline. The ports,
the hangers and the keep-clear volumes did not move. The pass starts from commit
`108036c`.

Run from `projects/scrap-arena/game/`, with `blender` for Blender 5.3's
`blender.exe` and `godot` for Godot 4.8's console build. Neither runs while
another Blender or Godot is running.

| Step | Command | Result |
| --- | --- | --- |
| Build | `blender -b --factory-startup -P ../art/r03/build_r03.py` | exit 0; the glbs in `data/models/r03/`, `art/r03/r03_layout.json` and `art/r03/r03.blend` written |
| Verify | `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend` | `verify r03: PASS`, no line that starts with FAIL; the `triangles:` line is under the budget |
| Pipeline test | `blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py` | `base pipeline: PASS` (the FAIL lines in its output are its own negative cases) |
| Ports, anchors | `python projects/scrap-arena/evidence/r03_layout_diff.py 108036c`, from the repository root | ports and keep-clear volumes the same; anchors the same but for four `offset` values (below) |
| Other models | `git diff --stat 108036c -- data/models/r07 data/models/m04 data/models/t05 ../art/r07 ../art/m04 ../art/t05` | empty |
| Import | `godot --headless --path . --editor --quit` | exit 0; no error in the log; the `.glb.import` files unchanged |
| Renders | `blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r03/r03.blend ../../../workspace/2026-12-25_scrap-arena/captures r03-after` | four images |

R03's layout has no pivots: the front wheels steer in the game.

## What changed

All the new parts are not solid (the skin never rests on them), so the skin
anchors stay where they are, except where the owner asked for a smaller part:

- the front wings are shorter, narrower and crowned: their outer rim, where the
  hanger seats, stays at the keep-clear; the band rises towards the inboard
  edge, so it sheds off the wheel instead of lying flat; arms in the band's
  plane carry it to the stays; two short side flaps hang from the rim either
  side of the hanger, as far down as the steered wheel's keep-clear lets them
  (`flap_bottom`);
- the rear guards are shorter and narrower, the filler inboard of them a thin
  bracket plate; their outer face, where the hanger seats, did not move;
- on the chassis: two intake stacks ahead of the supercharger, cable harnesses
  down the hood's shoulders, shingled armour plates down the hood's crown,
  spikes along the wings, wire cages round the driving lamps;
- on the helm: a cage over the visor, and steel hoops over the shell and the
  tail;
- on the engine: spikes along the guards, two fuel cans, two vertical exhaust
  stacks and an antenna with a pennant on the deck.

## What the checks found on the way

- The hoops' first version used bevelled bands and dropped more triangles into
  the cubes of the neighbouring types than the 1% limit allows, and made the
  helm much heavier; without the bevel they are within the limit.
- The first side flaps hung 0.1 m under the wing and failed the wheel-motion
  check: the keep-clear of a steered tyre reaches past the rim. The flaps now
  take their lower edge from the keep-clear itself.
- The deck cans and the antenna first stood 0.0077 and 0.02 m off the deck;
  `verify` split the engine's parts into groups that touched nothing, and they
  were moved onto it.

## The anchors' `offset`

Four roof anchors of `r03_engine` (cells 0,3,0 / 0,3,1 / 3,3,0 / 3,3,1, on the
rear guards) keep their id, cell, position and normal. Their `offset`, the depth
of the surface under the cell's face, went from -0.3355 to -0.3685, because
the guard is shorter and narrower. The comparison script above prints this.

## Renders

In the cel-wasteland look the owner chose, from the saved `r03.blend`, before
and after:

| View | Before | After |
| --- | --- | --- |
| front | `workspace/2026-12-25_scrap-arena/captures/r03-before-front.png` | `.../r03-after-front.png` |
| side | `.../r03-before-side.png` | `.../r03-after-side.png` |
| three-quarter | `.../r03-before-three_quarter.png` | `.../r03-after-three_quarter.png` |
| from above | `.../r03-before-top.png` | `.../r03-after-top.png` |

The owner approved the look of these renders on 2026-12-30, with no more
spikes for now.
