# M04: the detail pass, the checks and the renders

Issue #56. M04, the reverse-knee biped, revised to the owner's detail target
(`docs/scrap-arena/detail-target.md`) on the shared bases pipeline. The ports,
the pivots (positions, axes and limits), the keep-clear volumes and the cubes did
not move. The pass starts from commit `7479631`.

Run from `projects/scrap-arena/game/`, with `blender` for Blender 5.3's
`blender.exe` and `godot` for Godot 4.8's console build. Neither runs while
another Blender or Godot is running.

| Step | Command | Result |
| --- | --- | --- |
| Build | `blender -b --factory-startup -P ../art/m04/build_m04.py` | exit 0; the build's own `m04 leg checks: PASS`; the glbs in `data/models/m04/`, `art/m04/m04_layout.json` and `art/m04/m04.blend` written |
| Verify | `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/m04/m04_layout.json ../art/m04/m04.blend` | `verify m04: PASS`, no line that starts with FAIL; the `triangles:` line is under the budget |
| Pipeline test | `blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py` | `base pipeline: PASS` (the FAIL lines in its output are its own negative cases) |
| Ports, pivots, anchors | `python projects/scrap-arena/evidence/m04_layout_diff.py 7479631`, from the repository root | cubes, ports, pivots and keep-clear volumes the same in every type; anchors the same but for the `offset` of 14 anchors of `m04_torso` (below) |
| Other models | `git diff --stat 7479631 -- data/models/r03 data/models/r07 data/models/t05 ../art/r03 ../art/r07 ../art/t05` | empty |
| Import | `godot --headless --path . --editor --quit` | exit 0; no error in the log; the `.glb.import` files unchanged |
| Renders | `blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/m04/m04.blend ../../../workspace/2026-12-25_scrap-arena/captures m04-after` | four images |

`TRIANGLE_BUDGET` was not raised.

## What changed

On the torso:

- a cage over the visor, with studs, and a cage round each driving lamp;
- a ram under the chest plate with five spikes;
- layered pauldrons over the shoulder blocks, with spikes, bolts and a tank
  lying on each;
- a roll cage over the deck with two searchlights; its centre stays open for the
  `top` port;
- a cluster of three exhaust stacks on the back pack, with shrouds and caps, and
  two whip antennas with a pennant on the rear rim corners;
- an armour plate on each flank, in two panels ahead of the shoulder block and
  one behind it, with ribs and bolts: the only solid detail of the pass.

On each leg: a hydraulic ram along the thigh between two brackets, a coil-over
spring behind the shin, and a spike on each toe.

Every part but the flank plates is not solid, so the skin never rests on it.
Each is inside an authored occupancy shape (a convex hull of its group's points,
or the group's bounding box when the hull has more than 60 corners).

## What the checks found on the way

- The first occupancy hulls had more than 64 corners, which `s.occupancy`
  refuses; a group whose hull has more than 60 now takes its bounding box.
- A part that is not solid within 0.3 m in front of an anchored face takes that
  face's anchors away, because the anchors' rays start 0.3 m outside the face and
  must first meet a solid part. A first version with a tank and scrap plates on
  the flanks and the stacks too close together lost 18 of the torso's anchors.
  The stacks now stand between the rays, and the flank detail is the solid plate
  below, whose ribs and bolts keep clear of the five points each anchor's rays
  touch.
- The thigh ram first stood too wide for the leg's keep-clear box; narrower and
  shorter, it stays inside the volume swept over the joint ranges, so the
  keep-clear volumes did not change.

## The anchors' `offset`

The flank plates stand 0.055 m outside the tub's side faces, so the skin seats on
them. Six face anchors (`face_0_2_0_-x`, `face_0_3_0_-x`, `face_0_3_3_-x` and
`face_3_2_0_+x`, `face_3_3_0_+x`, `face_3_3_3_+x`) and the eight edge and corner
anchors that span them keep their id, cell, position and normal; their `offset`,
the depth of the surface under the cell's face, went from 0 to 0.055. The
comparison script above lists them.

## Renders

In the cel-wasteland look the owner chose, from the saved `m04.blend`, before and
after:

| View | Before | After |
| --- | --- | --- |
| front | `workspace/2026-12-25_scrap-arena/captures/m04-before-front.png` | `.../m04-after-front.png` |
| side | `.../m04-before-side.png` | `.../m04-after-side.png` |
| three-quarter | `.../m04-before-three_quarter.png` | `.../m04-after-three_quarter.png` |
| from above | `.../m04-before-top.png` | `.../m04-after-top.png` |
