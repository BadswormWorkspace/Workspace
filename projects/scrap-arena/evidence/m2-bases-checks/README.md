# M2 bases: the agents' own check scripts, as run

These are the check scripts that the M2 bases evidence
(`../m2-bases-2.md`, `-3`, `-4` and `-4b`) ran from a scratch folder outside
the repository. The evidence writes that folder as `<scratch>`. Each file
here keeps its path under that folder, so `<scratch>/r07/contact_r07.py`
in the evidence is `r07/contact_r07.py` here.

They were copied unchanged on 2026-12-28, when the plan was handed over,
because the scratch folder is temporary. **They are not reviewed, not
tested and not maintained.** They are kept so that the evidence can be re-run
and so that the fix round in `docs/scrap-arena/m2-bases-handoff.md` can fold
them into `art/shared/`. Once that is done, delete this folder.

| Script | Checks | Run from `projects/scrap-arena/game/` as |
|---|---|---|
| `r03r/linkage_motion_r03.py` | R03's wheels and links at every steer and travel: joint gaps, nothing in the tyre, the moving wheel inside its keep-clear volumes | `blender -b --factory-startup -P <this>/r03r/linkage_motion_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend` |
| `r07/linkage_motion_r07.py` | the same for R07 | `… -- ../art/r07/r07_layout.json ../art/r07/r07.blend` |
| `t4b/contact.py` | R03's parts touch: within each module every part is within 0.005 m of the others, and the whole base holds together within 0.010 m (no floating parts) | `… -- ../art/r03/r03.blend r03` |
| `r07/contact_r07.py` | the same for R07 | `… -- ../art/r07/r07.blend` |
| `m04/contact_m04.py` | the same for M04 | `… -- ../art/m04/m04.blend` |
| `check_r03.py` | R03 beyond `verify_base`: port normals, port and hanger cells, modules next to the core, measured size, anchors, stale glbs | `… -- ../art/r03/r03_layout.json ../art/r03/r03.blend data/models/r03` |
| `r07/check_r07.py` | the same for R07 | `… -- ../art/r07/r07_layout.json ../art/r07/r07.blend data/models/r07` |
| `m04/check_m04.py` | the same for M04, plus the right legs' glbs against the left legs' and parts outside their cubes | `… -- ../art/m04/m04_layout.json ../art/m04/m04.blend data/models/m04` |
| `r03f1/face_occupancy.py` | every face of a type, sampled, lies inside the type's occupancy hulls (`verify_base` checks vertices only) | `… -- ../art/r03/r03_layout.json ../art/r03/r03.blend` |

`blender` is Blender 5.3's `blender.exe`. A script that imports the shared
modules finds `art/shared/` from the layout's path.

Blender's `-P` exits 0 even when a script raises an exception. Read the
script's last line for its verdict, not the exit status.
