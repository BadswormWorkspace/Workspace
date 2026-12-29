# C50 camera gimbal blockout

The C50 blockout separates the U10 gantry, J29 yaw frame and J29 pitch cradle. The U30 camera attaches to the cradle through two rear bridges. The gantry has two chassis mounts and a central yaw bearing. The horizontal pivot moves with the outer frame. The camera looks along −Z in the neutral design frame.

[Editable Blender scene](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/models/C50.blend) · [Neutral GLB](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/models/C50.glb) · [Assembly render](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/evidence/C50-assembly.png)

## Travel and clearance

| Check | Result |
| --- | --- |
| Yaw travel | −120° to +120° |
| Pitch travel | −60° to +60° |
| Combined sweep | 7,381 sampled pairs of angles, with bounds between samples |
| Cross-body mesh pairs | All 1,052 separated across their motion domain |
| Smallest conservative separation | More than 6.99 mm, yaw shaft to base block |
| Named radial bearing gaps | At least 14.66 mm at yaw and 12.72 mm at each pitch pivot |

The verification uses the saved neutral meshes and their named parent groups. It applies the two rotations in order, widens axis-aligned bounds using the maximum motion over each half-step, and checks for separation. A separate calculation uses the inradius of each faceted bearing bore. Source checks cover the six authored timeline poses, nine compound poses and the optical camera's transform. The neutral GLB reimport preserved the mesh vertices and the yaw → pitch → camera hierarchy within the verifier's 10 µm tolerance.

## Camera view

The modeled lens uses a 50° horizontal by 36° vertical view. Conservative mesh bounds prove the full view clears the assembly and fixture across the whole yaw range at pitches from **−34° through +60°**. The first 3 m of the frustum cover all local fixture geometry. Poses outside the proven interval are open where no exact obstruction was found.

At yaw +90° and pitch −60°, a ray within the lower image area hits the gantry crossbar about 0.45 m from the lens. Another ray hits the crossbar at yaw +45° and pitch −60°. A ray hits the fixture deck at +120° and −60°. Keep the full mechanical travel as a design option. Use the proven pitch range as the starting point for the Watcher's optical limits and run the test again with the actual M10 deck and adjacent equipment. [View through the lens at +90° / −60°](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/evidence/C50-optical-obstruction.png).

The blockout uses proposed mounts and dimensions. Cable routing, retention, loads and the vehicle installation remain open.

## Using the Blender scene

Open `C50.blend` and play or scrub frames 1–151 in **Layout**. The timeline shows neutral, down, left/up and right/up poses. `C50_Controls` holds the yaw and pitch inputs. They drive `J29_yaw` and `J29_pitch` separately and are keyed for the demonstration. The scene camera is `U30 Optical Camera`. Use Numpad 0 to inspect the view through the lens.

The build, verification and evidence render scripts run in the installed Blender background runtime. Pass `--background --factory-startup --python-exit-code 1 --python` followed by [build_gimbal.py](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/build_gimbal.py), [verify_gimbal.py](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/verify_gimbal.py) or [render_gimbal.py](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/render_gimbal.py). The [model manifest](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/models/C50.json) records the mount frames. The [verification receipt](../../projects/scrap-arena/art/studies/module-catalog/gimbal-blockout/models/verification.json) records the mesh separations and obstruction witnesses.
