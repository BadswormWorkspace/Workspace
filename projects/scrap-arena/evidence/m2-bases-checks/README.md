# M2 bases: the agents' own check scripts, as run

These are the check scripts that the M2 bases evidence
(`../m2-bases-2.md`, `-3`, `-4` and `-4b`) ran from a scratch folder outside
the repository. The evidence writes that folder as `<scratch>`. Each file
here keeps its path under that folder, so `<scratch>/r07/contact_r07.py`
in the evidence is `r07/contact_r07.py` here.

They were copied unchanged on 2026-12-28, when the plan was handed over,
because the scratch folder is temporary. **They are not reviewed, not
tested and not maintained.** They are kept so that the evidence can be re-run.

**Folded, 2026-12-29** (issue #11, the fix round): the checks of the motion,
the contact and the face occupancy now live in `art/shared/` and run inside
`verify_base.py`, each with a fixture variant that fails it:

- `r03r/linkage_motion_r03.py`, `r07/linkage_motion_r07.py` are
  `art/shared/motion_checks.py` (`check_wheel_motion`);
- `t4b/contact.py`, `r07/contact_r07.py`, `m04/contact_m04.py` are
  `check_contact` there;
- `r03f1/face_occupancy.py` is the sampled `occupancy contains` check of
  `verify_base.py`;
- from `check_r03.py`, `r07/check_r07.py` and `m04/check_m04.py`: the port
  and hanger cells (`check_port_cells`). Not folded: the modules next to the
  core, the measured size, the right legs' glbs against the left legs', and
  parts outside their cubes.

The scripts stay as the record the evidence cites, and for the checks not
folded. Delete the folder when nothing cites it.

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
