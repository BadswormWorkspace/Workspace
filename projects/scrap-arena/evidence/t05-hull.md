# T05 hull: the build, the checks and the renders

Issue #53. The hull of the tank of the three-machine study, built on the shared
bases pipeline. The layout contract and the settled open points are in
`docs/scrap-arena/m2-bases-layout.md`, section "T05, the tank's hull".

Run from `projects/scrap-arena/game/`, with `blender` for Blender 5.3's
`blender.exe` and `godot` for Godot 4.8's console build.

| Step | Command | Result |
| --- | --- | --- |
| Build | `blender -b --factory-startup -P ../art/t05/build_t05.py` | exit 0; the glbs in `data/models/t05/`, `art/t05/t05_layout.json` and `art/t05/t05.blend` written |
| Verify | `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/t05/t05_layout.json ../art/t05/t05.blend` | `verify t05: PASS`, no line that starts with FAIL |
| Pipeline test | `blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py` | `base pipeline: PASS` |
| Other models | `git diff --stat <the commit this branch starts from> -- data/models/r03 data/models/r07 data/models/m04` | empty |
| Import | `godot --headless --path . --editor --quit` | exit 0; the three glbs imported, no error or warning in the log |
| Renders | `blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/t05/t05.blend ../../../workspace/2026-12-25_scrap-arena/captures t05-hull --overlay` | five images |

Count what the checks cover with `grep -c "^PASS"` on the verify output; the
numbers are not copied here.

## What the checks found on the way

The first run failed on four things, all fixed in the build script: the
tracks' occupancy ended 0.04 m short of the cleats on the end arcs; the
glacis' bolts stood 0.02 m outside the tub's hull; the idler's and the
sprocket's hubs were 0.01 m off their dishes, which split the parts into
groups that touched nothing; and the ram teeth stood outside the tub's hull.
The first road wheels also overlapped the idler and the sprocket; the road
wheels are now five, 0.62 m apart.

## Renders

In the cel-wasteland look the owner chose, from the saved `t05.blend`:

- front: `workspace/2026-12-25_scrap-arena/captures/t05-hull-front.png`
- side: `.../t05-hull-side.png`
- three-quarter: `.../t05-hull-three_quarter.png`
- from above: `.../t05-hull-top.png`
- with the ports (orange), the skin anchors (cyan), the keep-clear volumes
  (red) and the occupancy hulls (green): `.../t05-hull-overlay.png`

## The detail pass

The owner asked for the level of detail of the Tankhead mech art and the war
vehicles of their reference board (`docs/scrap-arena/detail-target.md`). The
first hull above was too plain next to it. The pass added, on the same ports
and volumes: patchwork side plates, a winch and an applique plate on the upper
glacis, forward horns, a ram beam and lamp cages, deck spikes, hatch frames and
periscopes, ring gussets, pipes and gussets on the engine deck, ribbed
stowage lids, heat shields on the stacks, antennas with pennants, spare links
on the rear plate, and on the tracks armour guards and shock absorbers. The
cleats and guide horns lost their bevels, which paid for part of it.

Before the pass the base weighed 102 612 triangles; after it, the count is in
`verify`'s `triangles:` line. The budget is unchanged.

| View | Before | After |
| --- | --- | --- |
| three-quarter | `.../t05-hull-three_quarter.png` | `.../t05-hull-detail-three_quarter.png` |
| side | `.../t05-hull-side.png` | `.../t05-hull-detail-side.png` |
| front | `.../t05-hull-front.png` | `.../t05-hull-detail-front.png` |
| from above | `.../t05-hull-top.png` | `.../t05-hull-detail-top.png` |
| overlay | `.../t05-hull-overlay.png` | `.../t05-hull-detail-overlay.png` |

All in `workspace/2026-12-25_scrap-arena/captures/`. Run the pass's render with
the command above, `t05-hull-detail` as the prefix.

## Open

- The owner approves the hull's look after the detail pass, as they approved
  R03 and M04. The big hull faces are still plain next to the references; say
  what to add, or if the direction is right, before R03 is revised.
- The game does not read T05: the plan that brings the chosen machines into
  the game is later.
