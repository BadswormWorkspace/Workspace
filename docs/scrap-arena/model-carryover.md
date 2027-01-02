# Scrap Arena: what the move must keep for each model

**Proposal, not an approved rule** (#432, part of #399). Written by silas, technical
artist, from the repository's files at commit `2c25bd7f`, and from the names and
attributes inside the vehicle, tank and kit model files that `assets.manifest`
lists. Nothing was rendered and no engine was run. Where this page and a file
disagree, the file wins.

## Which models

| Set | Models | Used by the game |
|---|---|---|
| Vehicle | `wheel`, `vehicle_chassis`, `vehicle_ram`, `vehicle_cabin`, `vehicle_turret`, `vehicle_gun` | yes |
| Tank | `track`, `hull`, `glacis`, `engine_deck`, `turret_ring`, `turret`, `heavy_cannon` | yes |
| Building kit | every piece in `game/data/structures/` that names a `cube_model` | yes |
| Other machines | R03, R07, M04, M31, T05, `fang_truck`, `manta`, `roller_tank`, `siege_artillery`, `skull_buggy`, `spider_walker`, `spiked_coupe`, `turbine_truck`, `twin_track` | no: no game script, resource or scene refers to them |

Not covered: the module studies under `art/studies/` and the bench copies under
`workspace/`. Paths below are from `projects/scrap-arena/`.

## Scale and axes

- One unit is one metre. A cube is 0.5 m.
- Godot's axes: x right, y up, -z forward. The other engine's units and axes differ
  (Unreal counts in centimetres with z up), so the conversion must be checked on a
  real import. It was not tried for this page ([Not tried](#not-tried)).
- A machine's origin is on the floor, at the corner shared by the cells around
  (0, 0, 0). A cell's centre is `(cell + 0.5) * 0.5` m.
- No node in the vehicle, tank or kit files carries a rotation or a scale.

Size check after an import, measured on the grid of cubes (antennas and other
detail reach past it):

| Machine | Width × height × length, m |
|---|---|
| Vehicle | 3.0 × 3.5 × 6.5 |
| Tank | 4.0 × 3.0 × 7.5 |

## Cut into cubes: one mesh per cube

The cubes are the damage zones, so the import must not merge or rename them.

| | Machine modules | Building kit |
|---|---|---|
| Mesh name | `cell_x_y_z`, the cube's cell in the module | `cell_i_j_k`, counted from the low corner of the piece's box |
| Where the mesh sits | centred on zero; the game places it from the name | centred on zero; the node is placed at the cell's centre |
| Facing | the module turns about the centre of its cube (0, 0, 0) (`RobotModule.facing_basis`) | the piece's model space is centred on its box |
| Whole model too | no: only the cubes are exported | yes, `<piece>.glb` beside `<piece>_cubes.glb` |

- Detail in a cell that is not a cube of the module belongs to the nearest cube's
  mesh, so a mesh can reach past its 0.5 m. Bounds must not be used to find the cell.
- In the vehicle and tank files, every cube that the module data lists has a mesh,
  and the design in `game/data/robots/` matches the one in the layout file.
- The kit's cubes carry the shading normals of the whole piece. Import them; do not
  recompute them.
- Some kit models reach past their box (the light pole's arm and head, the stair
  handrails). The storage tank, the water tower's tank and its roof are shells.

## Pivots and muzzles

The model files hold no pivot and no skeleton. The game computes them from the
module data, so the move must compute them too or store them.

| Part | Turns about | Point in the machine, m |
|---|---|---|
| Vehicle wheels | spin about x; the front pair also steers about y; each rides up and down (`wheel_motion.gd`) | (±1.25, 0.75, ±1.75) |
| `vehicle_turret`, carrying `vehicle_gun` | y, all the way round | (0, 2.75, 0) |
| `turret_ring`, carrying `turret` and `heavy_cannon` | y, all the way round | (0, 1.75, 0) |
| Tracks | nothing turns | none |

| Muzzle | Point at rest, m |
|---|---|
| `vehicle_gun` | (0, 3.25, -2.95) |
| `heavy_cannon` | (0, 2.25, -4.95) |

The gun models do not tilt; the direction of a shot does (`robot_body.gd`). A mounted part names a cell of the joint that carries it
(`mount` in the design).

## What comes off

| Rule | Where it is written |
|---|---|
| A hit damages the cube it strikes, and a lost cube's mesh is hidden | `robot_body.gd`, `module_view.gd` |
| A module stops, then is destroyed, by the share of cubes left | `working_threshold`, `damaged_threshold`: defaults in `module_type.gd`, overrides in `game/data/modules/` |
| A track or a wheel also breaks at once when a whole section is gone | `section_axes` in the module data |
| A destroyed module's remaining cubes fall as scrap | `robot_body.gd` |
| A module no longer linked to the core comes off whole; a blocked face makes no link | `robot_graph.gd`, `blocked_faces` |
| A kit piece breaks only by its cubes; landing can crack it | `piece_type.gd`, `piece_view.gd` |

The `core` has no model: it is drawn as its cubes, and needs a stand-in too.

## Materials

The files hold flat materials, one slot for each surface. They have no UVs and no
textures: positions and normals only.

| Set | Slot names |
|---|---|
| Vehicle and tank | `paint`, `panel`, `steel`, `track`, `rubber`, `accent`, `glass`, `marking`, `lamp`, `cut` |
| Building kit | `brick`, `concrete`, `steel`, `glass`, `cut` |

- **Keep the slot names: in the kit they are game data.** A cube's health comes from
  the slot that covers most of its area, `cut` left out, and `steel` on a piece marked
  `sheet_metal` counts as sheet metal (`piece_type.gd`).
- `cut` is the face a hole shows. It needs its own material in the other engine.
- For machines the game takes each slot's colour and metalness from the file
  (`Look.cel_like`). For the kit it replaces them by name with `game/data/materials/`.
- Dirt (`grime` in the module data), burnt wreck, the hit flash and the outlines come
  from Godot's shaders. No model file holds them.

## The machines that are not in the game yet

Their layout files in `art/<machine>/` carry more than the vehicle's and the tank's.
The format is in [m2-bases-layout.md](m2-bases-layout.md). Nothing in the game reads
it today, so these are to keep as files, not to rebuild during the move:

| Field | What it is |
|---|---|
| `ports` | where another part is mounted, with its direction |
| `anchors` | where the player's armour pieces rest |
| `keep_clear` | space nothing may be mounted in |
| `occupancy` | simple shapes that stop two parts from overlapping |
| `pivot` | point, axis, limits and parent of a moving part |

## Checks after bringing a model in (proposed)

1. Every cube named in the module data has its own mesh, under the same name.
2. The grid of cubes measures as above, and the guns point forward.
3. Turrets and wheels turn about the points above with no part drifting.
4. Every slot keeps its name, and a kit cube's material matches Godot's.
5. The kit's normals are the file's.

## Not tried

- Nothing was tried in Unreal for this page. The
  [first scene's page](unreal-first-scene.md#how-a-model-has-to-come-in) records that
  the heavy cannon and a wheel have since been brought into the Unreal trial
  ([#492](https://github.com/BadswormWorkspace/Workspace/pull/492), not merged when
  this was written). Not checked here.
- The other machines' files were not opened here. `art/shared/verify_base.py` is the
  check that their layout, models and `.blend` agree.
