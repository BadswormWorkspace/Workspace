# M2 bases evidence, task 4: M04, the reverse-knee biped

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Blender 5.3.1, Eevee for the renders; Godot 4.8
stable for the import. Source revision: `1e887f5` (its `art/` is that of
`ea1f342`) plus the changes of this task; the commit that makes this task is
the code the results below describe. Every output below is from the final
build. Its glbs and layout are the ones every check, the import and the
renders ran on: `sha1sum -c` on the seven glbs gives `OK` each.

Commands run from `projects/scrap-arena/game/`, with `blender` standing for
Blender 5.3's `blender.exe`, `godot` for
`$LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe`,
`<card>` for `workspace/2026-12-25_scrap-arena` and `<scratch>` for a scratch
folder outside the repository. The preview renders and the agent's own check
scripts are in `<scratch>`; none of them is in the repository.

Every result here is an agent check or an agent's look at a Blender render.
None is the owner's acceptance: the owner judges the look at Task 5.

## What the task adds

- `art/m04/build_m04.py`: M04, modelled by script on Task 1's `BaseBuild`,
  after the pattern of R03's and R07's scripts: one builder per part group,
  proxies, and `--preview=<folder>`, which renders the uncut model with Eevee
  through `cel_preview.render_preview` and stops. Its build also runs the leg
  checks below and exits 1 if any fails. `--range=<folder>` renders the saved
  base with the legs at the ends of their ranges.
- `art/m04/m04.blend`, `art/m04/m04_layout.json`.
- `game/data/models/m04/m04_torso.glb`, `m04_thigh_l.glb`, `m04_shin_l.glb`,
  `m04_foot_l.glb`, `m04_thigh_r.glb`, `m04_shin_r.glb`, `m04_foot_r.glb`
  and their `.import` files.
- `art/shared/cel_preview.py`:
  - `render_views` takes a `pose`, a Blender-space matrix per type applied to
    that type's parts before anything is drawn, and `views`, the views to
    render. Both default to what it did before.
  - `render_preview`'s wheel parameters are now `copied_type` and
    `copied_cell`, in the same order; a base with no copied type passes None.
  - R03's and R07's calls are unchanged and give the same renders (see
    "R03 and R07 after the renderer's change").
- `<card>/captures/m2-bases-4-front.png`, `-side.png`, `-top.png`,
  `-three_quarter.png`, `-overlay.png`, and the range views
  `-range-side.png`, `-range-three_quarter.png`, `-range-swapped-side.png` and
  `-range-swapped-three_quarter.png`.

M04 follows the brief and `art/studies/chassis-candidates/mechs-01.png`: a
headless cockpit tub on two digitigrade legs, with no arms.
- **The tub:** a box 2.0 m by 2.0 m, from y 3.0 to its rim at 4.5 m.
  - Its front has a visor in two halves under a steel brow, and a steel chest
    plate below with two square lamps.
  - On top, a deck sits inside a raised rim with bolts, with a hatch at its
    back.
  - Each side has a dark shoulder block high at the front, a red panel with
    the number "04" and a warning sign, vents at the back, and a red hip plate
    hanging down to the thigh's hip pin.
  - At the back, a power unit carries a grille, and two exhausts rise past
    the rim on brackets.
- **The pelvis:** under the tub, between the hips, with ribs underneath and
  the hips' inner bearings on its sides.
- **The legs:** each leg has three segments joined by hinges.
  - The thigh runs down and back from the hip to the knee, with red armour
    and a plate bolted to its outer side, and ends in the knee fork.
  - The shin runs down and forwards to the ankle fork, with a guard and two
    bands.
  - The foot is a long tan shell on a dark sole, with two dark toes in front
    and a heel spur behind.

Material slots: `panel` (tan in the cel look) for the tub, the shins' guards
and the feet's shells; `paint` (rust red) for the side panels, hip plates,
back pack and thigh armour; `steel` and `track` for the frames, joints and
machinery; `rubber` for the soles; `glass`, `lamp`, `marking` and `accent`
for the visor, the lamps, the numbers and the warning signs (and, from the
pipeline, the port markers' rings).

### Size, measured on the built model over every placement

```text
size with the port markers: x -1.160..1.160 (2.320 m wide), y 0.000..4.605 (4.605 m high), z -1.100..1.485 (2.585 m long)
size without the port markers: x -1.160..1.160 (2.320 m wide), y 0.000..4.605 (4.605 m high), z -1.100..1.485 (2.585 m long)
```

- **Height:** the rim's top is at 4.50 m and the deck inside it at 4.35 m; the
  exhausts' caps reach 4.605 m. The brief asks for the top of the torso at
  about 4.0–5.0 m.
- **Stance:** the soles run x ±0.600 to ±1.160, so the feet's centres are
  1.76 m apart and their outer edges 2.32 m apart. The hips' pivots are 1.50 m
  apart, each leg moving in the plane x = ±0.75. The brief asks for 1.6–2.4 m.
- **Feet:** each foot is 1.48 m long from the toes' tips (z -0.76) to the
  heel spur (z +0.72); the sole is 1.00 m long (z -0.45 to +0.55) and 0.56 m
  wide. The brief asks for at least 0.8 m.
- **Width and length:** 2.32 m wide over the soles (the shoulder blocks reach
  ±1.12). 2.585 m long, from the visor's brow (z -1.10) to the exhausts' caps
  (z +1.485).
- **Leg geometry:** hip at (y 2.75, z 0.25), knee at (y 1.75, z 0.75), ankle
  at (y 0.32, z 0.25), in each leg's plane. So the thigh is 1.12 m from hip to
  knee, and the shin 1.52 m from knee to ankle. In the neutral pose the knee
  stands 0.50 m behind the line from hip to ankle.

### Module types and cubes (design cells)

| type | origin | cubes | where |
|---|---|---|---|
| `m04_torso` | (-2, 5, -2) | 44 | the tub, x -2..1 and z -2..1: its walls a cell thick round the core at y 6..7 (24) and the full layer over it at y 8 (16); and the pelvis, x -1..0 and z -1..0 at y 5 (4) |
| `m04_thigh_l` | (-2, 4, 0) | 3 | x -2: (y 5, z 0), (y 4, z 0), (y 4, z 1) |
| `m04_shin_l` | (-2, 1, 0) | 4 | x -2: (y 3, z 1), (y 2, z 1), (y 2, z 0), (y 1, z 0) |
| `m04_foot_l` | (-2, 0, -2) | 4 | x -2: y 0, z -2..1 |
| `m04_thigh_r` | (1, 4, 0) | 3 | the left thigh's cubes mirrored to x 1 |
| `m04_shin_r` | (1, 1, 0) | 4 | the left shin's cubes mirrored to x 1 |
| `m04_foot_r` | (1, 0, -2) | 4 | the left foot's cubes mirrored to x 1 |
| core | (-1, 6, -1) | 8 | x -1..0, y 6..7, z -1..0: inside the tub, above the pelvis, free of geometry |

- **Build order and body types:** the torso first, then the left leg's three
  segments and the right leg's. The only body type is `m04_torso`, so skin
  anchors are generated on it alone.
- **Placements:** each type is placed once, facing -z, with no `mount`
  entries. Each segment's cubes share a face with the next segment's, and the
  thigh's top cube with the torso's, so every placement links to the core.
- **The right types are mirrored, not turned:**
  - Every part of a right type is its left part mirrored across x = 0, with
    its faces turned out again (`mirrored` in the script).
  - A left leg turned round to the right side would bend its knee forwards
    and point its toes back (Review Focus 4).
  - The build checks the mirror part for part, and the exported glbs are
    checked against each other (below).

### Pivots (design space)

| type | joint | p | axis | range | positive turns |
|---|---|---|---|---|---|
| `m04_thigh_l` / `_r` | hip | (∓0.75, 2.75, 0.25) | +x | -35° to +35° | the leg forwards |
| `m04_shin_l` / `_r` | knee | (∓0.75, 1.75, 0.75) | +x | -15° to +45° | the knee backwards: the shin's foot end swings forwards, so with the foot planted the knee moves back |
| `m04_foot_l` / `_r` | ankle | (∓0.75, 0.32, 0.25) | +x | -25° to +25° | the toes up |

- **Axis:** both legs use +x. A mirror across x keeps a turn about x as it
  is, so the right pivots are the left ones mirrored, with the same axis and
  range.
- **Storage:** the layout stores each pivot's `p` relative to its type's
  origin cube, as it stores ports.
- **Range:** the knee's range is 60°, the brief's least.

**How the joints hold.** Every joint is a hinge that holds at any angle.
- **The lug:** the child segment's lug is a drum on the pivot axis. It fills
  the leg's cell column, |x| 0.505 to 0.995.
- **The housings:** the lug turns between two housings of the parent's, just
  outside that column.
  - At the knee and the ankle the housings are the parent's fork tines, at
    |x| 0.45–0.497 and 1.003–1.05. A bridge across the column behind the lug
    joins them.
  - At the hip they are the pelvis's bearing on the inner side and the hip
    plate hanging from the tub on the outer side.
- **The pin:** the child's pin runs on the axis through the lug and out
  through the housings, with nuts at its ends.
- **Cut:** the tines and the hip plate lie in cells no type claims, so the
  cut keeps each with its own segment.

The build's `seat` and `no passing` checks measure this at each joint's
minimum, neutral and maximum (below).

### Ports

| port | cell | p | n | u | offset of p from the cell's face along n |
|---|---|---|---|---|---|
| `chest` | (0, 6, -2) | (0, 3.42, -1.03) | -z | +y | +0.030 m, on the chest plate |
| `back` | (0, 7, 1) | (0, 3.60, 1.28) | +z | +y | +0.280 m, on the back pack's rear face |
| `top` | (0, 8, -1) | (0, 4.35, -0.25) | +y | -z | -0.150 m, on the deck inside the rim, ahead of the hatch |
| `shoulder_left` | (-2, 8, -1) | (-1.12, 4.05, -0.15) | -x | +y | +0.120 m, on the left shoulder block |
| `shoulder_right` | (1, 8, -1) | (1.12, 4.05, -0.15) | +x | +y | +0.120 m, on the right shoulder block |
| `hip_left` | (-2, 6, 0) | (-1.075, 3.25, 0.25) | -x | +y | +0.075 m, on the left hip plate |
| `hip_right` | (1, 6, 0) | (1.075, 3.25, 0.25) | +x | +y | +0.075 m, on the right hip plate |

All seven are on `m04_torso`.
- **Centre line:** the chest, back and top ports keep `p` on x = 0, with
  `cell` x 0, the right of the two cells they touch. So `p` is 0.25 m sideways
  of that cell's face centre.
- **Shoulders:** each shoulder port sits on the outer face of its shoulder
  block, for an arm add-on.
- **Hips:** each hip port sits on its hip plate above the thigh's hip pin,
  over the same cell face as a face anchor's seat.

### Skin

Anchors are generated on `m04_torso` only (the leg types are not body types):

```text
anchors m04_torso: corner 2, edge 16, face 30, roof 14
  face face_0_1_0_-x cell (-2, 6, -2) p (-1.0, 3.25, -0.75) n [-1.0, 0.0, 0.0] offset 0.018
  face face_0_1_1_-x cell (-2, 6, -1) p (-1.0, 3.25, -0.25) n [-1.0, 0.0, 0.0] offset 0.012
  face face_0_1_1_-y cell (-2, 6, -1) p (-0.75, 3.0, -0.25) n [0.0, -1.0, 0.0] offset 0.0
  face face_0_1_3_-x cell (-2, 6, 1) p (-1.0, 3.25, 0.75) n [-1.0, 0.0, 0.0] offset 0.015
  face face_0_2_0_-x cell (-2, 7, -2) p (-1.0, 3.75, -0.75) n [-1.0, 0.0, 0.0] offset 0.0
  face face_0_2_3_-x cell (-2, 7, 1) p (-1.0, 3.75, 0.75) n [-1.0, 0.0, 0.0] offset 0.015
  face face_0_2_3_+z cell (-2, 7, 1) p (-0.75, 3.75, 1.0) n [0.0, 0.0, 1.0] offset 0.0
  face face_0_3_0_-x cell (-2, 8, -2) p (-1.0, 4.25, -0.75) n [-1.0, 0.0, 0.0] offset 0.0
  roof roof_0_3_0_+y cell (-2, 8, -2) p (-0.75, 4.5, -0.75) n [0.0, 1.0, 0.0] offset -0.15
  roof roof_0_3_1_+y cell (-2, 8, -1) p (-0.75, 4.5, -0.25) n [0.0, 1.0, 0.0] offset -0.15
  roof roof_0_3_2_+y cell (-2, 8, 0) p (-0.75, 4.5, 0.25) n [0.0, 1.0, 0.0] offset -0.15
  face face_0_3_3_-x cell (-2, 8, 1) p (-1.0, 4.25, 0.75) n [-1.0, 0.0, 0.0] offset 0.0
  roof roof_0_3_3_+y cell (-2, 8, 1) p (-0.75, 4.5, 0.75) n [0.0, 1.0, 0.0] offset -0.15
  face face_0_3_3_+z cell (-2, 8, 1) p (-0.75, 4.25, 1.0) n [0.0, 0.0, 1.0] offset 0.0
  face face_1_0_1_-y cell (-1, 5, -1) p (-0.25, 2.5, -0.25) n [0.0, -1.0, 0.0] offset -0.03
  face face_1_0_1_-z cell (-1, 5, -1) p (-0.25, 2.75, -0.5) n [0.0, 0.0, -1.0] offset -0.02
  face face_1_0_2_-y cell (-1, 5, 0) p (-0.25, 2.5, 0.25) n [0.0, -1.0, 0.0] offset -0.03
  face face_1_0_2_+z cell (-1, 5, 0) p (-0.25, 2.75, 0.5) n [0.0, 0.0, 1.0] offset -0.02
  roof roof_1_3_0_+y cell (-1, 8, -2) p (-0.25, 4.5, -0.75) n [0.0, 1.0, 0.0] offset -0.15
  roof roof_1_3_2_+y cell (-1, 8, 0) p (-0.25, 4.5, 0.25) n [0.0, 1.0, 0.0] offset -0.12
  roof roof_1_3_3_+y cell (-1, 8, 1) p (-0.25, 4.5, 0.75) n [0.0, 1.0, 0.0] offset -0.12
  face face_1_3_3_+z cell (-1, 8, 1) p (-0.25, 4.25, 1.0) n [0.0, 0.0, 1.0] offset 0.0
  face face_2_0_1_-y cell (0, 5, -1) p (0.25, 2.5, -0.25) n [0.0, -1.0, 0.0] offset -0.03
  face face_2_0_1_-z cell (0, 5, -1) p (0.25, 2.75, -0.5) n [0.0, 0.0, -1.0] offset -0.02
  face face_2_0_2_-y cell (0, 5, 0) p (0.25, 2.5, 0.25) n [0.0, -1.0, 0.0] offset -0.03
  face face_2_0_2_+z cell (0, 5, 0) p (0.25, 2.75, 0.5) n [0.0, 0.0, 1.0] offset -0.02
  roof roof_2_3_0_+y cell (0, 8, -2) p (0.25, 4.5, -0.75) n [0.0, 1.0, 0.0] offset -0.15
  roof roof_2_3_2_+y cell (0, 8, 0) p (0.25, 4.5, 0.25) n [0.0, 1.0, 0.0] offset -0.12
  roof roof_2_3_3_+y cell (0, 8, 1) p (0.25, 4.5, 0.75) n [0.0, 1.0, 0.0] offset -0.12
  face face_2_3_3_+z cell (0, 8, 1) p (0.25, 4.25, 1.0) n [0.0, 0.0, 1.0] offset 0.0
  face face_3_1_0_+x cell (1, 6, -2) p (1.0, 3.25, -0.75) n [1.0, 0.0, 0.0] offset 0.018
  face face_3_1_1_+x cell (1, 6, -1) p (1.0, 3.25, -0.25) n [1.0, 0.0, 0.0] offset 0.012
  face face_3_1_1_-y cell (1, 6, -1) p (0.75, 3.0, -0.25) n [0.0, -1.0, 0.0] offset 0.0
  face face_3_1_3_+x cell (1, 6, 1) p (1.0, 3.25, 0.75) n [1.0, 0.0, 0.0] offset 0.015
  face face_3_2_0_+x cell (1, 7, -2) p (1.0, 3.75, -0.75) n [1.0, 0.0, 0.0] offset 0.0
  face face_3_2_3_+x cell (1, 7, 1) p (1.0, 3.75, 0.75) n [1.0, 0.0, 0.0] offset 0.015
  face face_3_2_3_+z cell (1, 7, 1) p (0.75, 3.75, 1.0) n [0.0, 0.0, 1.0] offset 0.0
  face face_3_3_0_+x cell (1, 8, -2) p (1.0, 4.25, -0.75) n [1.0, 0.0, 0.0] offset 0.0
  roof roof_3_3_0_+y cell (1, 8, -2) p (0.75, 4.5, -0.75) n [0.0, 1.0, 0.0] offset -0.15
  roof roof_3_3_1_+y cell (1, 8, -1) p (0.75, 4.5, -0.25) n [0.0, 1.0, 0.0] offset -0.15
  roof roof_3_3_2_+y cell (1, 8, 0) p (0.75, 4.5, 0.25) n [0.0, 1.0, 0.0] offset -0.15
  face face_3_3_3_+x cell (1, 8, 1) p (1.0, 4.25, 0.75) n [1.0, 0.0, 0.0] offset 0.0
  roof roof_3_3_3_+y cell (1, 8, 1) p (0.75, 4.5, 0.75) n [0.0, 1.0, 0.0] offset -0.15
  face face_3_3_3_+z cell (1, 8, 1) p (0.75, 4.25, 1.0) n [0.0, 0.0, 1.0] offset 0.0
  edge edge_0_2_3_-x+z cell (-2, 7, 1) p (-1.0, 3.75, 1.0) n [-0.707107, 0.0, 0.707107] offset 0.015
  edge edge_0_3_0_-x+y cell (-2, 8, -2) p (-1.0, 4.5, -0.75) n [-0.707107, 0.707107, 0.0] offset 0.0
  edge edge_0_3_3_-x+y cell (-2, 8, 1) p (-1.0, 4.5, 0.75) n [-0.707107, 0.707107, 0.0] offset 0.0
  edge edge_0_3_3_-x+z cell (-2, 8, 1) p (-1.0, 4.25, 1.0) n [-0.707107, 0.0, 0.707107] offset 0.0
  edge edge_0_3_3_+y+z cell (-2, 8, 1) p (-0.75, 4.5, 1.0) n [0.0, 0.707107, 0.707107] offset 0.0
  corner corner_0_3_3_-x+y+z cell (-2, 8, 1) p (-1.0, 4.5, 1.0) n [-0.57735, 0.57735, 0.57735] offset 0.0
  edge edge_1_0_1_-y-z cell (-1, 5, -1) p (-0.25, 2.5, -0.5) n [0.0, -0.707107, -0.707107] offset -0.02
  edge edge_1_0_2_-y+z cell (-1, 5, 0) p (-0.25, 2.5, 0.5) n [0.0, -0.707107, 0.707107] offset -0.02
  edge edge_1_3_3_+y+z cell (-1, 8, 1) p (-0.25, 4.5, 1.0) n [0.0, 0.707107, 0.707107] offset 0.0
  edge edge_2_0_1_-y-z cell (0, 5, -1) p (0.25, 2.5, -0.5) n [0.0, -0.707107, -0.707107] offset -0.02
  edge edge_2_0_2_-y+z cell (0, 5, 0) p (0.25, 2.5, 0.5) n [0.0, -0.707107, 0.707107] offset -0.02
  edge edge_2_3_3_+y+z cell (0, 8, 1) p (0.25, 4.5, 1.0) n [0.0, 0.707107, 0.707107] offset 0.0
  edge edge_3_2_3_+x+z cell (1, 7, 1) p (1.0, 3.75, 1.0) n [0.707107, 0.0, 0.707107] offset 0.015
  edge edge_3_3_0_+x+y cell (1, 8, -2) p (1.0, 4.5, -0.75) n [0.707107, 0.707107, 0.0] offset 0.0
  edge edge_3_3_3_+x+y cell (1, 8, 1) p (1.0, 4.5, 0.75) n [0.707107, 0.707107, 0.0] offset 0.0
  edge edge_3_3_3_+x+z cell (1, 8, 1) p (1.0, 4.25, 1.0) n [0.707107, 0.0, 0.707107] offset 0.0
  edge edge_3_3_3_+y+z cell (1, 8, 1) p (0.75, 4.5, 1.0) n [0.0, 0.707107, 0.707107] offset 0.0
  corner corner_3_3_3_+x+y+z cell (1, 8, 1) p (1.0, 4.5, 1.0) n [0.57735, 0.57735, 0.57735] offset 0.0
PASS anchors mirror m04_torso: every anchor has its mirror image across x = 0 with the same offset within 0.005 m; without one: []
anchors m04_thigh_l: 
anchors m04_shin_l: 
anchors m04_foot_l: 
anchors m04_thigh_r: 
anchors m04_shin_r: 
anchors m04_foot_r: 
```

- **Roof:** fourteen roof anchors. Their seats are on the deck (y 4.35,
  offset -0.15) round the top port, and on the hatch (offset -0.12).
- **Faces and edges:** on the tub's sides below the shoulder blocks, on the
  hip plates and the side panels, and on the tub's back and its top edges.
- **Underneath:** face and edge anchors on the pelvis's underside, front and
  back. One face anchor on each side of the tub's floor, ahead of the hip,
  faces down (`face_0_1_1_-y`, `face_3_1_1_-y`).
- **Left out:** the pipeline left out the anchors in the legs' keep-clear
  boxes (listed in the build's output under Step 2). Those are the pelvis's
  outer faces and the hip cells' lower edges and corners.
- **Mirror:** the base is symmetric, and so are its anchors: each has its
  mirror image across x = 0 with the same offset (`anchors mirror` below).
- **Back faces:** the back pack covers the two centre columns' back faces,
  and the back port's marker meets their rays. The outer columns' back faces
  carry an anchor each, at offset 0.

### Keep-clear volumes (design space, boxes)

| type | id | centre | size | covers |
|---|---|---|---|---|
| `m04_torso` | `leg_left` | (-0.7625, 1.506, 0.288) | (0.745, 2.968, 3.814) | the left thigh and shin at every hip and knee angle of their ranges: x -1.135..-0.390, y 0.022..2.990, z -1.619..2.195 |
| `m04_torso` | `leg_right` | (0.7625, 1.506, 0.288) | (0.745, 2.968, 3.814) | the same for the right leg, mirrored |

- **What the boxes stand for:** only M04's locomotion, as the approved
  occupancy design says. They hold the thigh and the shin through the hip's
  and the knee's ranges; the foot turns at the ankle inside the shin's reach.
  Nothing else is kept clear here.
- **Why on the torso:** the torso is fixed to the base, so the boxes stay
  where the legs move.
- **Sizing:** the build sizes each box from the thigh's and shin's hulls over
  a 14 by 15 grid of hip and knee angles, plus 0.02 m. Its own check then
  sweeps a finer grid, every 2.5°: every hull point lies inside, the nearest
  0.020 m from the box's faces.
- **Storage:** the layout stores the centres relative to the torso's origin
  cube; the table gives them in design space.

## Step 1: the preview

```text
> blender -b --factory-startup -P ../art/m04/build_m04.py -- --preview=<scratch>/m04/preview2
rendered <scratch>\m04\preview2\m04-front_left.png
rendered <scratch>\m04\preview2\m04-rear_right.png
rendered <scratch>\m04\preview2\m04-side.png
rendered <scratch>\m04\preview2\m04-front.png
```

I ran the preview after each change of shape and looked at the four views.
The last one shows the final shape. The changes they and the checks led to
are under "Findings on the way".

## Step 2: build and verify

```text
> blender -b --factory-startup -P ../art/m04/build_m04.py
m04_torso: 44 cubes, placements: 1
m04_thigh_l: 3 cubes, placements: 1
m04_shin_l: 4 cubes, placements: 1
m04_foot_l: 4 cubes, placements: 1
m04_thigh_r: 3 cubes, placements: 1
m04_shin_r: 4 cubes, placements: 1
m04_foot_r: 4 cubes, placements: 1
m04_torso: anchors left out in keep-clear volumes: face_1_0_1_-x, face_2_0_1_+x, edge_0_1_1_-x-y, edge_1_0_1_-x-y, edge_1_0_1_-x-z, corner_1_0_1_-x-y-z, edge_2_0_1_+x-y, edge_2_0_1_+x-z, corner_2_0_1_+x-y-z, edge_3_1_1_+x-y
m04_torso: 44 pieces for 44 cubes, 17358 triangles, 0 triangles dropped
m04_thigh_l: 3 pieces for 3 cubes, 2076 triangles, 0 triangles dropped
m04_shin_l: 4 pieces for 4 cubes, 2490 triangles, 0 triangles dropped
m04_foot_l: 4 pieces for 4 cubes, 2466 triangles, 0 triangles dropped
m04_thigh_r: 3 pieces for 3 cubes, 2072 triangles, 0 triangles dropped
m04_shin_r: 4 pieces for 4 cubes, 2488 triangles, 0 triangles dropped
m04_foot_r: 4 pieces for 4 cubes, 2460 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\m04\m04_layout.json
saved ...\projects\scrap-arena\art\m04\m04.blend
m04_torso: {'cubes': 44, 'pieces': 44, 'triangles': 17358, 'dropped_triangles': 0}
m04_thigh_l: {'cubes': 3, 'pieces': 3, 'triangles': 2076, 'dropped_triangles': 0}
m04_shin_l: {'cubes': 4, 'pieces': 4, 'triangles': 2490, 'dropped_triangles': 0}
m04_foot_l: {'cubes': 4, 'pieces': 4, 'triangles': 2466, 'dropped_triangles': 0}
m04_thigh_r: {'cubes': 3, 'pieces': 3, 'triangles': 2072, 'dropped_triangles': 0}
m04_shin_r: {'cubes': 4, 'pieces': 4, 'triangles': 2488, 'dropped_triangles': 0}
m04_foot_r: {'cubes': 4, 'pieces': 4, 'triangles': 2460, 'dropped_triangles': 0}
PASS pivot m04_thigh_l: hip at (-0.750, 2.750, 0.250), axis (1.000, 0.000, 0.000), -35..+35 degrees (at least -35..+35)
PASS pivot m04_shin_l: knee at (-0.750, 1.750, 0.750), axis (1.000, 0.000, 0.000), -15..+45 degrees (a range of at least 60, positive bending back)
PASS pivot m04_foot_l: ankle at (-0.750, 0.320, 0.250), axis (1.000, 0.000, 0.000), -25..+25 degrees (a range of at least 40)
PASS pivot m04_thigh_r: hip at (0.750, 2.750, 0.250), axis (1.000, 0.000, 0.000), -35..+35 degrees (at least -35..+35)
PASS pivot m04_shin_r: knee at (0.750, 1.750, 0.750), axis (1.000, 0.000, 0.000), -15..+45 degrees (a range of at least 60, positive bending back)
PASS pivot m04_foot_r: ankle at (0.750, 0.320, 0.250), axis (1.000, 0.000, 0.000), -25..+25 degrees (a range of at least 40)
PASS pivot hip: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS pivot knee: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS pivot ankle: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
PASS mirror: every m04_*_r part is its m04_*_l part mirrored across x = 0 (largest difference 0.0000005 m, at thigh.thigh_plate, over 2094 vertices of the evaluated meshes; unmatched parts []); the right cubes mirror the left ones: True
PASS soles m04_foot_l: in the neutral pose the foot's lowest point is at y +0.0000, the bottoms of heel_spur +0.0000, sole +0.0000, toes +0.0000 (limit 0.02 of y = 0)
PASS soles m04_foot_r: in the neutral pose the foot's lowest point is at y +0.0000, the bottoms of heel_spur +0.0000, sole +0.0000, toes +0.0000 (limit 0.02 of y = 0)
PASS same bend m04_shin_l at knee +22.5: with the foot planted the knee moves +0.509 m along z (backwards); it stands 0.739 m behind the hip-ankle line (0.500 m neutral); the toes point (-0.151, 0.087, -0.985) from the ankle ((-0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_l at knee +45: with the foot planted the knee moves +0.865 m along z (backwards); it stands 1.022 m behind the hip-ankle line (0.500 m neutral); the toes point (-0.151, 0.457, -0.876) from the ankle ((-0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_r at knee +22.5: with the foot planted the knee moves +0.509 m along z (backwards); it stands 0.739 m behind the hip-ankle line (0.500 m neutral); the toes point (0.151, 0.087, -0.985) from the ankle ((0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend m04_shin_r at knee +45: with the foot planted the knee moves +0.865 m along z (backwards); it stands 1.022 m behind the hip-ankle line (0.500 m neutral); the toes point (0.151, 0.457, -0.876) from the ankle ((0.151, -0.296, -0.943) neutral, -z forwards)
PASS same bend: the right leg bends as the left at each knee angle checked (largest difference 0.0000002)
PASS clearance left hip at -35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance left hip at +35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance left knee at -15: the shin, foot stay out of the torso's cubes (least distance 0.602 m)
PASS clearance left knee at +45: the shin, foot stay out of the torso's cubes (least distance 0.601 m)
PASS clearance left ankle at -25: the foot stays out of the torso's cubes (least distance 2.030 m)
PASS clearance left ankle at +25: the foot stays out of the torso's cubes (least distance 1.953 m)
PASS clearance right hip at -35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance right hip at +35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.005 m)
PASS clearance right knee at -15: the shin, foot stay out of the torso's cubes (least distance 0.602 m)
PASS clearance right knee at +45: the shin, foot stay out of the torso's cubes (least distance 0.601 m)
PASS clearance right ankle at -25: the foot stays out of the torso's cubes (least distance 2.030 m)
PASS clearance right ankle at +25: the foot stays out of the torso's cubes (least distance 1.953 m)
PASS seat left hip at -35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at -35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left hip at +0: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at +0: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left hip at +35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left hip at +35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat left knee at -15: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at -15: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left knee at +0: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at +0: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left knee at +45: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left knee at +45: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat left ankle at -25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at -25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat left ankle at +0: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at +0: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat left ankle at +25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing left ankle at +25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right hip at -35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at -35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right hip at +0: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at +0: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right hip at +35: the thigh's lug and pin to the hip_bearings 0.005 m, hip_plates 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right hip at +35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware
PASS seat right knee at -15: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at -15: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right knee at +0: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at +0: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right knee at +45: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right knee at +45: no part of the shin, foot passes through the thigh beyond the knee's hardware
PASS seat right ankle at -25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at -25: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right ankle at +0: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at +0: no part of the foot passes through the shin beyond the ankle's hardware
PASS seat right ankle at +25: the foot's lug and pin to the ankle_tines 0.000 m (limit 0.01); the lug's centre 0.0000 m off the axis
PASS no passing right ankle at +25: no part of the foot passes through the shin beyond the ankle's hardware
PASS keep-clear leg_left: centre (-0.762, 1.506, 0.288), size (0.745, 2.968, 3.814); the thigh's and shin's hull points at every 2.5 degrees of hip and knee (789525 points) lie inside it, the nearest 0.020 m from its faces
PASS keep-clear leg_right: centre (0.763, 1.506, 0.288), size (0.745, 2.968, 3.814); the thigh's and shin's hull points at every 2.5 degrees of hip and knee (789525 points) lie inside it, the nearest 0.020 m from its faces
m04 leg checks: PASS
```

Exit code 0 (Blender's glTF `INFO` lines left out).

**The build repeats.** I ran the build again after every check, the import
and the renders, twice: the second time after correcting the clearance
check's message (see "Findings on the way"), whose output is the one above.
- The seven glbs and the layout were byte-identical to the ones they ran on
  (`sha1sum -c`: `OK` for each).
- The .blend differs in bytes but not in content. A digest of its objects'
  names, properties, transforms, modifiers, mesh vertices, faces and
  materials, and its texts (Task 3's `blend_digest`), gives
  `objects 145 digest 9d57a10d4b12bca66fc2dde52b34f58d20956f7c` for both.
- That last build's .blend is the one committed.

The leg checks print one line each and make the build exit 1 if any fails:
- **pivot:** each segment's pivot has axis ±x and its range covers the
  brief's. The right pivots are the left ones mirrored, with the same axis and
  range.
- **mirror:** every right part's evaluated mesh (modifiers applied) is its
  left part's mirrored, vertex for vertex both ways, within 1e-6 m. The right
  types' cubes mirror the left ones.
- **soles:** in the neutral pose each foot's lowest point, and the bottoms of
  its sole, toes and heel spur, are within 0.02 m of y = 0.
- **same bend:** the knee alone is bent to +22.5° and +45°. The ankle's
  movement, reversed, is how far the knee moves when the foot stays planted;
  it must point towards +z. The knee must also stand further behind the line
  from the hip to the ankle than in the neutral pose. The direction from the
  ankle to the toes' centre must point -z, as it does in the neutral pose.
  The right leg must bend as the left, mirrored, within 1e-6.
- **clearance:** each joint goes to its minimum and then its maximum, one
  joint at a time with the others neutral. Every vertex of the segment and of
  the segments it carries must stay out of the torso's cubes, shrunk by
  0.001 m. A BVH overlap test also checks that no triangle crosses them.
- **seat:** at each joint's minimum, neutral and maximum, the child's lug,
  pin and nuts are measured to each of the parent's housings; each gap must
  be within 0.010 m. The lug's centre must stay on the pivot axis within
  0.001 m.
- **no passing:** at the same poses, no part of the child segment, or of the
  segments it carries, may overlap a part of the parent. Only the joint's
  hardware is excepted: the child's lug, pin and nuts against the parent's
  tines (at the hip, the bearing and the hip plate).
- **keep-clear:** the leg's thigh and shin hull points at every 2.5° of hip
  and knee lie inside the leg's box.

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/m04/m04_layout.json ../art/m04/m04.blend
Warning: Library file, loading empty scene
PASS m04_torso: m04_torso.glb has one piece per cube (cubes: 44)
PASS m04_thigh_l: m04_thigh_l.glb has one piece per cube (cubes: 3)
PASS m04_shin_l: m04_shin_l.glb has one piece per cube (cubes: 4)
PASS m04_foot_l: m04_foot_l.glb has one piece per cube (cubes: 4)
PASS m04_thigh_r: m04_thigh_r.glb has one piece per cube (cubes: 3)
PASS m04_shin_r: m04_shin_r.glb has one piece per cube (cubes: 4)
PASS m04_foot_r: m04_foot_r.glb has one piece per cube (cubes: 4)
PASS cubes: no cube belongs to two types (cubes placed: 66)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 6, -1) facing (0, 0, -1), on the core cells
PASS m04_torso: 0 of the 17358 triangles cut are dropped (0.00%, limit 1%)
PASS m04_thigh_l: 0 of the 2076 triangles cut are dropped (0.00%, limit 1%)
PASS m04_shin_l: 0 of the 2490 triangles cut are dropped (0.00%, limit 1%)
PASS m04_foot_l: 0 of the 2466 triangles cut are dropped (0.00%, limit 1%)
PASS m04_thigh_r: 0 of the 2072 triangles cut are dropped (0.00%, limit 1%)
PASS m04_shin_r: 0 of the 2488 triangles cut are dropped (0.00%, limit 1%)
PASS m04_foot_r: 0 of the 2460 triangles cut are dropped (0.00%, limit 1%)
PASS port m04_torso/chest: 0.000 m from a solid surface of m04_torso (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/back: 0.000 m from a solid surface of m04_torso (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/top: 0.000 m from a solid surface of m04_torso (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port m04_torso/shoulder_left: 0.000 m from a solid surface of m04_torso (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/hip_left: 0.000 m from a solid surface of m04_torso (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/shoulder_right: 0.000 m from a solid surface of m04_torso (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port m04_torso/hip_right: 0.000 m from a solid surface of m04_torso (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS m04_torso: 62 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS m04_thigh_l: no anchors to measure
PASS m04_shin_l: no anchors to measure
PASS m04_foot_l: no anchors to measure
PASS m04_thigh_r: no anchors to measure
PASS m04_shin_r: no anchors to measure
PASS m04_foot_r: no anchors to measure
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 2)
PASS triangles: the base is drawn with 31410 triangles (budget 120000)
verify m04: PASS
```

Exit code 0.

### Checks of my own

`<scratch>/m04/check_m04.py` is Task 3's `check_r07.py` adapted to M04. It
checks the saved .blend, layout and glbs:
- for each port, that `cell` is a cube of its type, and that `p` lies across
  that cube's face along `n` and within 0.5 m of it;
- that the cell beyond `n` is free;
- that the solid surface under `p` faces `n`, by a ray from `p + 0.05 n` back
  along `-n`, with normal · n > 0.99;
- that a ray out from `p` along `n` meets nothing of the base for 0.3 m
  except the port's own marker;
- that every placement links to the core through shared cube faces;
- that the models folder holds exactly the seven glbs;
- that the torso's anchors mirror across x = 0;
- that the right leg's exported glbs are the left's mirrored;
- and it reports the size, the anchors, the centre of mass with equal cube
  masses, the soles' extent, and the parts reaching outside their cubes.

```text
> blender -b --factory-startup -P <scratch>/m04/check_m04.py -- ../art/m04/m04_layout.json ../art/m04/m04.blend data/models/m04
Warning: Library file, loading empty scene
PASS port m04_torso/chest: cell (0, 6, -2) is m04_torso, p (0.0, 3.42, -1.03) within the face across: True, offset from the grid face +0.030 m, cell beyond n (0, 6, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets m04_torso.port_chest_ring
PASS port m04_torso/back: cell (0, 7, 1) is m04_torso, p (0.0, 3.6, 1.28) within the face across: True, offset from the grid face +0.280 m, cell beyond n (0, 7, 2) is free, surface under p faces n by 1.0, out along n for 0.3 m meets m04_torso.port_back_ring
PASS port m04_torso/top: cell (0, 8, -1) is m04_torso, p (0.0, 4.35, -0.25) within the face across: True, offset from the grid face -0.150 m, cell beyond n (0, 9, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets m04_torso.port_top_ring
PASS port m04_torso/shoulder_left: cell (-2, 8, -1) is m04_torso, p (-1.12, 4.05, -0.15) within the face across: True, offset from the grid face +0.120 m, cell beyond n (-3, 8, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets m04_torso.port_shoulder_left_ring
PASS port m04_torso/hip_left: cell (-2, 6, 0) is m04_torso, p (-1.075, 3.25, 0.25) within the face across: True, offset from the grid face +0.075 m, cell beyond n (-3, 6, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets m04_torso.port_hip_left_ring
PASS port m04_torso/shoulder_right: cell (1, 8, -1) is m04_torso, p (1.12, 4.05, -0.15) within the face across: True, offset from the grid face +0.120 m, cell beyond n (2, 8, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets m04_torso.port_shoulder_right_ring
PASS port m04_torso/hip_right: cell (1, 6, 0) is m04_torso, p (1.075, 3.25, 0.25) within the face across: True, offset from the grid face +0.075 m, cell beyond n (2, 6, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets m04_torso.port_hip_right_ring
PASS link m04_torso@(-2, 5, -2): shares a face with ['core@(-1, 6, -1)', 'm04_thigh_l@(-2, 4, 0)', 'm04_thigh_r@(1, 4, 0)']
PASS link m04_thigh_l@(-2, 4, 0): shares a face with ['m04_shin_l@(-2, 1, 0)', 'm04_torso@(-2, 5, -2)']
PASS link m04_shin_l@(-2, 1, 0): shares a face with ['m04_foot_l@(-2, 0, -2)', 'm04_thigh_l@(-2, 4, 0)']
PASS link m04_foot_l@(-2, 0, -2): shares a face with ['m04_shin_l@(-2, 1, 0)']
PASS link m04_thigh_r@(1, 4, 0): shares a face with ['m04_shin_r@(1, 1, 0)', 'm04_torso@(-2, 5, -2)']
PASS link m04_shin_r@(1, 1, 0): shares a face with ['m04_foot_r@(1, 0, -2)', 'm04_thigh_r@(1, 4, 0)']
PASS link m04_foot_r@(1, 0, -2): shares a face with ['m04_shin_r@(1, 1, 0)']
PASS link core@(-1, 6, -1): shares a face with ['m04_torso@(-2, 5, -2)']
size with the port markers: x -1.160..1.160 (2.320 m wide), y 0.000..4.605 (4.605 m high), z -1.100..1.485 (2.585 m long)
size without the port markers: x -1.160..1.160 (2.320 m wide), y 0.000..4.605 (4.605 m high), z -1.100..1.485 (2.585 m long)
anchors m04_torso: corner 2, edge 16, face 30, roof 14
PASS anchors mirror m04_torso: every anchor has its mirror image across x = 0 with the same offset within 0.005 m; without one: []
anchors m04_thigh_l: 
anchors m04_shin_l: 
anchors m04_foot_l: 
anchors m04_thigh_r: 
anchors m04_shin_r: 
anchors m04_foot_r: 
PASS glbs in m04: ['m04_foot_l.glb', 'm04_foot_r.glb', 'm04_shin_l.glb', 'm04_shin_r.glb', 'm04_thigh_l.glb', 'm04_thigh_r.glb', 'm04_torso.glb'], expected ['m04_foot_l.glb', 'm04_foot_r.glb', 'm04_shin_l.glb', 'm04_shin_r.glb', 'm04_thigh_l.glb', 'm04_thigh_r.glb', 'm04_torso.glb']
PASS glb mirror m04_thigh_r against m04_thigh_l mirrored across x = 0, as exported (limit 0.001 m between surfaces): cell_0_0_0: surfaces 0.0002 m apart, vertices 0.0050 m, triangles 558/554; cell_0_0_1: surfaces 0.0000 m apart, vertices 0.0018 m, triangles 760/760; cell_0_1_0: surfaces 0.0000 m apart, vertices 0.0001 m, triangles 758/758
PASS glb mirror m04_shin_r against m04_shin_l mirrored across x = 0, as exported (limit 0.001 m between surfaces): cell_0_0_0: surfaces 0.0000 m apart, vertices 0.0645 m, triangles 1106/1104; cell_0_1_0: surfaces 0.0000 m apart, vertices 0.0000 m, triangles 388/388; cell_0_1_1: surfaces 0.0000 m apart, vertices 0.0000 m, triangles 212/212; cell_0_2_1: surfaces 0.0000 m apart, vertices 0.0000 m, triangles 784/784
PASS glb mirror m04_foot_r against m04_foot_l mirrored across x = 0, as exported (limit 0.001 m between surfaces): cell_0_0_0: surfaces 0.0000 m apart, vertices 0.0019 m, triangles 176/176; cell_0_0_1: surfaces 0.0002 m apart, vertices 0.0019 m, triangles 828/828; cell_0_0_2: surfaces 0.0000 m apart, vertices 0.0620 m, triangles 1030/1024; cell_0_0_3: surfaces 0.0000 m apart, vertices 0.0000 m, triangles 432/432
centre of mass without the core: (+0.000, 2.871, +0.098) m over 66 cubes
centre of mass with the core: (+0.000, 2.939, +0.088) m over 74 cubes
sole m04_foot_l: x -1.160..-0.600, z -0.450..+0.550
sole m04_foot_r: x +0.600..+1.160, z -0.450..+0.550
```

Exit code 0; no `FAIL` line.

**The centre of mass.** With equal cube masses it is at x 0, y 2.87 m,
z +0.098 m, or y 2.94 m with the core's cubes counted. So it is 0.15 m ahead
of the hips' pivots (z 0.25) and 0.05 m behind the middle of the soles
(z +0.05), well inside the soles' length. The game's real masses come with
the M04 `.tres`, which do not exist yet.

### The right leg's glbs

The build's `mirror` check compares the uncut parts, which match to
0.0000005 m. The cut is a separate step: an exact boolean intersection with
each cube, which can tessellate a mirrored surface differently.

The glb check therefore compares the exported surfaces. For each piece, it
measures every vertex of the right piece against the left piece's surface
mirrored, and the other way round. The limit is 0.001 m. Each line above
also reports the largest vertex-to-vertex distance and both triangle counts.

The surfaces are within 0.0002 m everywhere. Where the vertex distance is
larger (up to 0.065 m, in the shin's bottom cube and the foot's ankle cube),
the two pieces cover the same surface with different triangles; the counts
differ by a few. "Findings on the way" tells how the geometry was changed to
keep the cut's results this close.

### Which parts touch

As for R07, `<scratch>/m04/contact_m04.py` checks contact on the saved
.blend, in the neutral pose.
- Within each module, every part must be connected to the others through
  parts within 0.005 m of each other.
- The whole base must be connected through parts within 0.010 m, which lets
  modules meet across their joints.
- It lists the gaps between modules as seams.

```text
> blender -b --factory-startup -P <scratch>/m04/contact_m04.py -- ../art/m04/m04.blend
Warning: Library file, loading empty scene
parts 121
PASS m04_foot_l: its 10 parts are connected within 0.005 m
PASS m04_foot_r: its 10 parts are connected within 0.005 m
PASS m04_shin_l: its 8 parts are connected within 0.005 m
PASS m04_shin_r: its 8 parts are connected within 0.005 m
PASS m04_thigh_l: its 9 parts are connected within 0.005 m
PASS m04_thigh_r: its 9 parts are connected within 0.005 m
PASS m04_torso: its 67 parts are connected within 0.005 m
PASS base: all 121 parts are connected within 0.01 m
seam m04_thigh_l.thigh_plate_bolts - m04_torso.hip_plates 0.0070 m
seam m04_thigh_r.thigh_plate_bolts - m04_torso.hip_plates 0.0070 m
seam m04_foot_l.ankle_lug - m04_shin_l.ankle_tines 0.0080 m
seam m04_foot_r.ankle_lug - m04_shin_r.ankle_tines 0.0080 m
seam m04_shin_l.knee_lug - m04_thigh_l.knee_tines 0.0080 m
seam m04_shin_r.knee_lug - m04_thigh_r.knee_tines 0.0080 m
seam m04_thigh_l.hip_lug - m04_torso.hip_plates 0.0080 m
seam m04_thigh_r.hip_lug - m04_torso.hip_plates 0.0080 m
contact m04: PASS
```

Exit code 0. The seams are the joints' running clearances: 0.008 m from each
lug's drum to the tines or the hip plate beside it. The thigh plate's bolts
are 0.007 m from the hip plate.

### The leg checks fail when they should

`<scratch>/m04/red_m04.py` loads `build_m04.py` without running its `main`.
It runs the same leg checks on the saved base as built, then on seven copies,
each broken on purpose in one way. Every broken case must fail the checks
that guard what it breaks, and only those.

```text
> blender -b --factory-startup -P <scratch>/m04/red_m04.py -- ../art/m04/build_m04.py
Warning: Library file, loading empty scene
case as built: 67 PASS, 0 FAIL
Warning: Library file, loading empty scene
case torso claims the right thigh's top cube: 65 PASS, 2 FAIL
   FAIL clearance right hip at -35: the thigh, shin, foot stay out of the torso's cubes (least distance 0.002 m); inside: ['m04_thigh_r.hip_lug', 'm04_thigh_r
   FAIL clearance right hip at +35: the thigh, shin, foot stay out of the torso's cubes (least distance -0.000 m); inside: ['m04_thigh_r.hip_lug', 'm04_thigh_
Warning: Library file, loading empty scene
case right keep-clear box 0.1 m shorter in z: 66 PASS, 1 FAIL
   FAIL keep-clear leg_right: centre (0.763, 1.506, 0.288), size (0.745, 2.968, 3.714); the thigh's and shin's hull points at every 2.5 degrees of hip and kne
Warning: Library file, loading empty scene
case right knee axis turned to -x: 62 PASS, 5 FAIL
   FAIL pivot knee: the right one is the left one mirrored across x = 0, with the same axis (-1.000, 0.000, 0.000) and range
   FAIL same bend m04_shin_r at knee +22.5: with the foot planted the knee moves -0.585 m along z (backwards); it stands 0.267 m behind the hip-ankle line (0.
   FAIL same bend m04_shin_r at knee +45: with the foot planted the knee moves -1.158 m along z (backwards); it stands 0.010 m behind the hip-ankle line (0.50
   FAIL same bend: the right leg bends as the left at each knee angle checked (largest difference 2.0223257)
   FAIL keep-clear leg_right: centre (0.763, 1.506, 0.288), size (0.745, 2.968, 3.814); the thigh's and shin's hull points at every 2.5 degrees of hip and kne
Warning: Library file, loading empty scene
case right ankle range -10..+10: 65 PASS, 2 FAIL
   FAIL pivot m04_foot_r: ankle at (0.750, 0.320, 0.250), axis (1.000, 0.000, 0.000), -10..+10 degrees (a range of at least 40)
   FAIL pivot ankle: the right one is the left one mirrored across x = 0, with the same axis (1.000, 0.000, 0.000) and range
Warning: Library file, loading empty scene
case right sole 0.05 m lower: 65 PASS, 2 FAIL
   FAIL mirror: every m04_*_r part is its m04_*_l part mirrored across x = 0 (largest difference 0.0500000 m, at foot.sole, over 2094 vertices of the evaluate
   FAIL soles m04_foot_r: in the neutral pose the foot's lowest point is at y -0.0500, the bottoms of heel_spur +0.0000, sole -0.0500, toes +0.0000 (limit 0.0
Warning: Library file, loading empty scene
case right thigh armour 0.06 m outwards (into the hip plate): 63 PASS, 4 FAIL
   FAIL mirror: every m04_*_r part is its m04_*_l part mirrored across x = 0 (largest difference 0.0600000 m, at thigh.thigh_armour, over 2094 vertices of the
   FAIL no passing right hip at -35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware; crossing: ['thigh_armour x hip_plate
   FAIL no passing right hip at +0: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware; crossing: ['thigh_armour x hip_plates
   FAIL no passing right hip at +35: no part of the thigh, shin, foot passes through the torso beyond the hip's hardware; crossing: ['thigh_armour x hip_plate
Warning: Library file, loading empty scene
case right shin 0.1 m higher (knee pulled apart): 63 PASS, 4 FAIL
   FAIL mirror: every m04_*_r part is its m04_*_l part mirrored across x = 0 (largest difference 0.1000003 m, at shin.shin_guard, over 2094 vertices of the ev
   FAIL seat right knee at -15: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.1000 m off the axis
   FAIL seat right knee at +0: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.1000 m off the axis
   FAIL seat right knee at +45: the shin's lug and pin to the knee_tines 0.000 m (limit 0.01); the lug's centre 0.1000 m off the axis
```

Exit code 0. The script cuts each failing line at 150 characters. The
unchanged base passes every check. Each break fails the checks expected for
it:
- **a torso cube in the thigh's swing:** clearance at the right hip;
- **a shorter keep-clear box:** keep-clear;
- **a turned knee axis:** the pivot mirror, same bend and keep-clear;
- **a short ankle range:** the pivot range and the pivot mirror;
- **a lowered sole:** mirror and soles;
- **armour pushed into the hip plate:** mirror and no passing;
- **a raised shin, pulled out of its knee:** mirror and seat.

### The joints' ends in combination

The build's clearance check moves one joint at a time.
`<scratch>/m04/combo_m04.py` also sets all three joints of a leg together,
each at its minimum, neutral and maximum: 27 poses per leg. In each pose it
checks:
- clearance from the torso's cubes;
- no passing through a torso part beyond the hip's hardware;
- no passing of the foot through the thigh.

```text
> blender -b --factory-startup -P <scratch>/m04/combo_m04.py -- ../art/m04/build_m04.py
Warning: Library file, loading empty scene
PASS combinations left: 27 poses of hip, knee and ankle at their minimum, neutral and maximum; the leg stays out of the torso's cubes (least distance 0.005 m) and passes through no torso part beyond the hip's hardware, and the foot through no part of the thigh
PASS combinations right: 27 poses of hip, knee and ankle at their minimum, neutral and maximum; the leg stays out of the torso's cubes (least distance 0.005 m) and passes through no torso part beyond the hip's hardware, and the foot through no part of the thigh
combinations m04: PASS
```

Exit code 0. The least distance, 0.005 m, is from the hip lug's inner face
(|x| 0.505) to the pelvis's cell column (|x| 0.5), the same as in the
one-joint check: the drum turns in place.

### Cut and occupancy: parts reaching outside their cubes

The check's last section lists the parts whose faces' centres lie outside
their type's cubes, by the cells they reach and who owns them. The cut keeps
geometry in a free cell, joining it to the nearest cube of its type, and
dropped none here (0 triangles dropped in every type). For Task 4b:

```text
outside m04_torso.back_pack: 4 cells, owned by ['free']: [(-1, 6, 2), (-1, 7, 2), (0, 6, 2), (0, 7, 2)]
outside m04_torso.body: 6 cells, owned by ['core', 'free']: [(-2, 7, 2), (-1, 7, 0), (0, 7, -1), (0, 7, 2), (1, 7, 2), (2, 7, 0)]
outside m04_torso.chest_plate: 6 cells, owned by ['free']: [(-2, 6, -3), (-2, 7, -3), (0, 6, -3), (0, 7, -3), (1, 6, -3), (1, 7, -3)]
outside m04_torso.chest_plate_bolts: 4 cells, owned by ['free']: [(-2, 6, -3), (-2, 7, -3), (1, 6, -3), (1, 7, -3)]
outside m04_torso.exhaust_brackets: 2 cells, owned by ['free']: [(-1, 8, 2), (0, 8, 2)]
outside m04_torso.exhaust_caps: 2 cells, owned by ['free']: [(-1, 9, 2), (0, 9, 2)]
outside m04_torso.exhausts: 6 cells, owned by ['free']: [(-1, 7, 2), (-1, 8, 2), (-1, 9, 2), (0, 7, 2), (0, 8, 2), (0, 9, 2)]
outside m04_torso.hip_plate_bolts: 6 cells, owned by ['free']: [(-3, 5, 0), (-3, 6, 0), (-3, 7, 0), (2, 5, 0), (2, 6, 0), (2, 7, 0)]
outside m04_torso.hip_plates: 18 cells, owned by ['free']: [(-3, 4, 0), (-3, 5, -1), (-3, 5, 0), (-3, 5, 1), (-3, 6, -1), (-3, 6, 1)] ...
outside m04_torso.lamp_housings: 4 cells, owned by ['free']: [(-2, 6, -3), (-2, 7, -3), (1, 6, -3), (1, 7, -3)]
outside m04_torso.lamps: 2 cells, owned by ['free']: [(-2, 6, -3), (1, 6, -3)]
outside m04_torso.pack_grille: 2 cells, owned by ['free']: [(-1, 7, 2), (0, 7, 2)]
outside m04_torso.pelvis: 1 cells, owned by ['core']: [(0, 6, 0)]
outside m04_torso.port_back_bolts: 4 cells, owned by ['free']: [(-1, 6, 2), (-1, 7, 2), (0, 6, 2), (0, 7, 2)]
outside m04_torso.port_back_cross: 2 cells, owned by ['free']: [(-1, 7, 2), (0, 7, 2)]
outside m04_torso.port_back_hub: 2 cells, owned by ['free']: [(-1, 7, 2), (0, 7, 2)]
outside m04_torso.port_back_plate: 4 cells, owned by ['free']: [(-1, 6, 2), (-1, 7, 2), (0, 6, 2), (0, 7, 2)]
outside m04_torso.port_back_ring: 4 cells, owned by ['free']: [(-1, 6, 2), (-1, 7, 2), (0, 6, 2), (0, 7, 2)]
outside m04_torso.port_chest_bolts: 4 cells, owned by ['free']: [(-1, 6, -3), (-1, 7, -3), (0, 6, -3), (0, 7, -3)]
outside m04_torso.port_chest_cross: 2 cells, owned by ['free']: [(-1, 6, -3), (0, 6, -3)]
outside m04_torso.port_chest_hub: 4 cells, owned by ['free']: [(-1, 6, -3), (-1, 7, -3), (0, 6, -3), (0, 7, -3)]
outside m04_torso.port_chest_plate: 4 cells, owned by ['free']: [(-1, 6, -3), (-1, 7, -3), (0, 6, -3), (0, 7, -3)]
outside m04_torso.port_chest_ring: 4 cells, owned by ['free']: [(-1, 6, -3), (-1, 7, -3), (0, 6, -3), (0, 7, -3)]
outside m04_torso.port_hip_left_bolts: 1 cells, owned by ['free']: [(-3, 6, 0)]
outside m04_torso.port_hip_left_cross: 1 cells, owned by ['free']: [(-3, 6, 0)]
outside m04_torso.port_hip_left_hub: 1 cells, owned by ['free']: [(-3, 6, 0)]
outside m04_torso.port_hip_left_plate: 1 cells, owned by ['free']: [(-3, 6, 0)]
outside m04_torso.port_hip_left_ring: 1 cells, owned by ['free']: [(-3, 6, 0)]
outside m04_torso.port_hip_right_bolts: 1 cells, owned by ['free']: [(2, 6, 0)]
outside m04_torso.port_hip_right_cross: 1 cells, owned by ['free']: [(2, 6, 0)]
outside m04_torso.port_hip_right_hub: 1 cells, owned by ['free']: [(2, 6, 0)]
outside m04_torso.port_hip_right_plate: 1 cells, owned by ['free']: [(2, 6, 0)]
outside m04_torso.port_hip_right_ring: 1 cells, owned by ['free']: [(2, 6, 0)]
outside m04_torso.port_shoulder_left_bolts: 2 cells, owned by ['free']: [(-3, 7, -1), (-3, 8, -1)]
outside m04_torso.port_shoulder_left_cross: 2 cells, owned by ['free']: [(-3, 7, -1), (-3, 8, -1)]
outside m04_torso.port_shoulder_left_hub: 2 cells, owned by ['free']: [(-3, 7, -1), (-3, 8, -1)]
outside m04_torso.port_shoulder_left_plate: 4 cells, owned by ['free']: [(-3, 7, -1), (-3, 7, 0), (-3, 8, -1), (-3, 8, 0)]
outside m04_torso.port_shoulder_left_ring: 2 cells, owned by ['free']: [(-3, 7, -1), (-3, 8, -1)]
outside m04_torso.port_shoulder_right_bolts: 2 cells, owned by ['free']: [(2, 7, -1), (2, 8, -1)]
outside m04_torso.port_shoulder_right_cross: 2 cells, owned by ['free']: [(2, 7, -1), (2, 8, -1)]
outside m04_torso.port_shoulder_right_hub: 2 cells, owned by ['free']: [(2, 7, -1), (2, 8, -1)]
outside m04_torso.port_shoulder_right_plate: 4 cells, owned by ['free']: [(2, 7, -1), (2, 7, 0), (2, 8, -1), (2, 8, 0)]
outside m04_torso.port_shoulder_right_ring: 2 cells, owned by ['free']: [(2, 7, -1), (2, 8, -1)]
outside m04_torso.rim: 8 cells, owned by ['free']: [(-2, 9, 0), (0, 8, 2), (0, 9, -2), (0, 9, 1), (1, 9, 0), (2, 8, -2)] ...
outside m04_torso.rim_bolts: 12 cells, owned by ['free']: [(-2, 9, -2), (-2, 9, -1), (-2, 9, 0), (-2, 9, 1), (-1, 9, -2), (-1, 9, 1)] ...
outside m04_torso.shoulder_blocks: 12 cells, owned by ['free']: [(-3, 7, -2), (-3, 7, -1), (-3, 7, 0), (-3, 8, -2), (-3, 8, -1), (-3, 8, 0)] ...
outside m04_torso.shoulder_bolts: 12 cells, owned by ['free']: [(-3, 7, -2), (-3, 7, -1), (-3, 7, 0), (-3, 8, -2), (-3, 8, -1), (-3, 8, 0)] ...
outside m04_torso.side_numbers: 8 cells, owned by ['free']: [(-3, 6, -2), (-3, 6, -1), (-3, 7, -2), (-3, 7, -1), (2, 6, -2), (2, 6, -1)] ...
outside m04_torso.side_panels: 8 cells, owned by ['free']: [(-3, 6, -2), (-3, 6, -1), (-3, 7, -2), (-3, 7, -1), (2, 6, -2), (2, 6, -1)] ...
outside m04_torso.vent_slats: 4 cells, owned by ['free']: [(-3, 6, 1), (-3, 7, 1), (2, 6, 1), (2, 7, 1)]
outside m04_torso.vents: 4 cells, owned by ['free']: [(-3, 6, 1), (-3, 7, 1), (2, 6, 1), (2, 7, 1)]
outside m04_torso.visor: 4 cells, owned by ['free']: [(-2, 7, -3), (0, 7, -3), (0, 8, -3), (1, 7, -3)]
outside m04_torso.visor_bar: 3 cells, owned by ['free']: [(-1, 7, -3), (0, 7, -3), (0, 8, -3)]
outside m04_torso.visor_brow: 3 cells, owned by ['free']: [(-2, 8, -3), (0, 8, -3), (1, 8, -3)]
outside m04_torso.visor_frame: 4 cells, owned by ['free']: [(-2, 7, -3), (0, 7, -3), (0, 8, -3), (1, 7, -3)]
outside m04_torso.warning_marks: 2 cells, owned by ['free']: [(-3, 6, -2), (2, 6, -2)]
outside m04_torso.warning_signs: 2 cells, owned by ['free']: [(-3, 6, -2), (2, 6, -2)]
outside m04_thigh_l.hip_pin: 1 cells, owned by ['free']: [(-3, 5, 0)]
outside m04_thigh_l.hip_pin_nut: 1 cells, owned by ['free']: [(-3, 5, 0)]
outside m04_thigh_l.knee_bridge: 4 cells, owned by ['free']: [(-3, 4, 0), (-3, 4, 1), (-1, 4, 0), (-1, 4, 1)]
outside m04_thigh_l.knee_tines: 8 cells, owned by ['free']: [(-3, 3, 0), (-3, 3, 1), (-3, 4, 0), (-3, 4, 1), (-1, 3, 0), (-1, 3, 1)] ...
outside m04_shin_l.ankle_bridge: 5 cells, owned by ['free']: [(-3, 1, 0), (-3, 1, 1), (-2, 1, 1), (-1, 1, 0), (-1, 1, 1)]
outside m04_shin_l.ankle_tines: 6 cells, owned by ['free']: [(-3, 0, 0), (-3, 1, 0), (-3, 1, 1), (-1, 0, 0), (-1, 1, 0), (-1, 1, 1)]
outside m04_shin_l.knee_pin: 2 cells, owned by ['free']: [(-3, 3, 1), (-1, 3, 1)]
outside m04_shin_l.knee_pin_nuts: 2 cells, owned by ['free']: [(-3, 3, 1), (-1, 3, 1)]
outside m04_shin_l.shin_bands: 1 cells, owned by ['free']: [(-2, 1, 1)]
outside m04_shin_l.shin_guard: 1 cells, owned by ['free']: [(-2, 3, 0)]
outside m04_foot_l.ankle_pin: 2 cells, owned by ['free']: [(-3, 0, 0), (-1, 0, 0)]
outside m04_foot_l.ankle_pin_nuts: 2 cells, owned by ['free']: [(-3, 0, 0), (-1, 0, 0)]
outside m04_foot_l.foot_bolts: 2 cells, owned by ['free']: [(-3, 0, -1), (-3, 0, 0)]
outside m04_foot_l.foot_shell: 3 cells, owned by ['free']: [(-3, 0, -1), (-3, 0, 0), (-3, 0, 1)]
outside m04_foot_l.sole: 3 cells, owned by ['free']: [(-3, 0, -1), (-3, 0, 0), (-3, 0, 1)]
outside m04_foot_l.toe_box: 1 cells, owned by ['free']: [(-3, 0, -1)]
outside m04_foot_l.toes: 2 cells, owned by ['free']: [(-3, 0, -2), (-3, 0, -1)]
outside m04_thigh_r.hip_pin: 1 cells, owned by ['free']: [(2, 5, 0)]
outside m04_thigh_r.hip_pin_nut: 1 cells, owned by ['free']: [(2, 5, 0)]
outside m04_thigh_r.knee_bridge: 4 cells, owned by ['free']: [(0, 4, 0), (0, 4, 1), (2, 4, 0), (2, 4, 1)]
outside m04_thigh_r.knee_tines: 8 cells, owned by ['free']: [(0, 3, 0), (0, 3, 1), (0, 4, 0), (0, 4, 1), (2, 3, 0), (2, 3, 1)] ...
outside m04_shin_r.ankle_bridge: 5 cells, owned by ['free']: [(0, 1, 0), (0, 1, 1), (1, 1, 1), (2, 1, 0), (2, 1, 1)]
outside m04_shin_r.ankle_tines: 6 cells, owned by ['free']: [(0, 0, 0), (0, 1, 0), (0, 1, 1), (2, 0, 0), (2, 1, 0), (2, 1, 1)]
outside m04_shin_r.knee_pin: 2 cells, owned by ['free']: [(0, 3, 1), (2, 3, 1)]
outside m04_shin_r.knee_pin_nuts: 2 cells, owned by ['free']: [(0, 3, 1), (2, 3, 1)]
outside m04_shin_r.shin_bands: 1 cells, owned by ['free']: [(1, 1, 1)]
outside m04_shin_r.shin_guard: 1 cells, owned by ['free']: [(1, 3, 0)]
outside m04_foot_r.ankle_pin: 2 cells, owned by ['free']: [(0, 0, 0), (2, 0, 0)]
outside m04_foot_r.ankle_pin_nuts: 2 cells, owned by ['free']: [(0, 0, 0), (2, 0, 0)]
outside m04_foot_r.foot_bolts: 2 cells, owned by ['free']: [(2, 0, -1), (2, 0, 0)]
outside m04_foot_r.foot_shell: 3 cells, owned by ['free']: [(2, 0, -1), (2, 0, 0), (2, 0, 1)]
outside m04_foot_r.sole: 3 cells, owned by ['free']: [(2, 0, -1), (2, 0, 0), (2, 0, 1)]
outside m04_foot_r.toe_box: 1 cells, owned by ['free']: [(2, 0, -1)]
outside m04_foot_r.toes: 2 cells, owned by ['free']: [(2, 0, -2), (2, 0, -1)]
```

- **Torso:** everything that stands proud of the tub's walls lies in free
  cells: the visor and brow, chest plate and lamps, the shoulder blocks and
  side panels, the hip plates, the vents, the back pack with its grille and
  exhausts, the rim, and the ports' markers.
- **Torso faces that touch the core's cells:** `body` lists two core cells
  and `pelvis` one. These are faces on the boundary with the core's cells (the
  tub's inner walls and the pelvis's top at y 3.0), whose centres fall on the
  core's side. No triangle was dropped there.
- **Legs:** the hinge hardware outside each leg's cell column (the tines,
  bridges, pins and nuts, and the hip pin in the hip plate's cell) lies in
  free cells. So do the foot's outer half (the sole and shell run to |x| 1.16
  in x columns -3 and 2), the shin's guard and bands where they cross into
  the next cell, and the toes ahead of the foot's cubes.

### What stands proud within the anchors' faces

`attachments.py` measures a face anchor's seat with five rays: one at the
face's centre and four 0.15 m from it. The outer band of each face, 0.10 m
wide, is not sampled. `<scratch>/m04/seat_probe.py` samples every face, roof,
edge and corner anchor's faces on an 11 by 11 grid reaching to 0.005 m of
their edges. It lists the samples whose first hit stands more than 0.01 m
proud of the anchor's offset: something a skin piece spread over the whole
face would cut into. This is information for Task 4b and the game, not a
check: the pipeline's rules are the five rays, and `verify_base` passes.

```text
> blender -b --factory-startup -P <scratch>/m04/seat_probe.py -- ../art/m04/m04_layout.json ../art/m04/m04.blend
Warning: Library file, loading empty scene
PROUD m04_torso face_0_1_1_-x offset 0.012: 11 of the samples, up to 0.063 m proud, e.g. ((-1.0, 3.005, -0.005), 0.063, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates']
PROUD m04_torso face_0_1_3_-x offset 0.015: 23 of the samples, up to 0.060 m proud, e.g. ((-1.0, 3.005, 0.505), 0.06, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates', 'm04_torso.vent_slats']
PROUD m04_torso face_0_2_0_-x offset 0.000: 34 of the samples, up to 0.120 m proud, e.g. ((-1.0, 3.505, -0.897), 0.012, 'm04_torso.side_panels') ... ['m04_torso.shoulder_blocks', 'm04_torso.side_panels']
PROUD m04_torso face_0_2_3_-x offset 0.015: 7 of the samples, up to 0.060 m proud, e.g. ((-1.0, 3.505, 0.505), 0.06, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates', 'm04_torso.vent_slats']
PROUD m04_torso face_0_3_0_-x offset 0.000: 9 of the samples, up to 0.120 m proud, e.g. ((-1.0, 4.005, -0.505), 0.12, 'm04_torso.shoulder_blocks') ... ['m04_torso.shoulder_blocks']
PROUD m04_torso roof_0_3_0_+y offset -0.150: 57 of the samples, up to 0.163 m proud, e.g. ((-0.995, 4.5, -0.995), 0.146, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_0_3_1_+y offset -0.150: 33 of the samples, up to 0.163 m proud, e.g. ((-0.995, 4.5, -0.495), 0.148, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_0_3_2_+y offset -0.150: 33 of the samples, up to 0.163 m proud, e.g. ((-0.995, 4.5, 0.005), 0.148, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_0_3_3_+y offset -0.150: 57 of the samples, up to 0.163 m proud, e.g. ((-0.995, 4.5, 0.505), 0.148, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso face_1_0_1_-y offset -0.030: 18 of the samples, up to 0.025 m proud, e.g. ((-0.299, 2.5, -0.397), 0.025, 'm04_torso.pelvis_ribs') ... ['m04_torso.pelvis_ribs']
PROUD m04_torso face_1_0_2_-y offset -0.030: 27 of the samples, up to 0.312 m proud, e.g. ((-0.495, 2.5, 0.201), 0.021, 'm04_torso.hip_bearings') ... ['m04_thigh_l.knee_bridge', 'm04_thigh_l.knee_tines', 'm04_torso.hip_bearings', 'm04_torso.pelvis_ribs']
PROUD m04_torso face_1_0_2_+z offset -0.020: 6 of the samples, up to 0.018 m proud, e.g. ((-0.495, 2.701, 0.5), 0.011, 'm04_torso.hip_bearings') ... ['m04_torso.hip_bearings']
PROUD m04_torso roof_1_3_0_+y offset -0.150: 33 of the samples, up to 0.163 m proud, e.g. ((-0.495, 4.5, -0.995), 0.148, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_1_3_3_+y offset -0.120: 40 of the samples, up to 0.133 m proud, e.g. ((-0.495, 4.5, 0.897), 0.12, 'm04_torso.rim') ... ['m04_torso.hatch_hinge', 'm04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso face_2_0_1_-y offset -0.030: 18 of the samples, up to 0.025 m proud, e.g. ((0.005, 2.5, -0.397), 0.025, 'm04_torso.pelvis_ribs') ... ['m04_torso.pelvis_ribs']
PROUD m04_torso face_2_0_2_-y offset -0.030: 27 of the samples, up to 0.312 m proud, e.g. ((0.005, 2.5, 0.005), 0.025, 'm04_torso.pelvis_ribs') ... ['m04_thigh_r.knee_bridge', 'm04_thigh_r.knee_tines', 'm04_torso.hip_bearings', 'm04_torso.pelvis_ribs']
PROUD m04_torso face_2_0_2_+z offset -0.020: 6 of the samples, up to 0.018 m proud, e.g. ((0.446, 2.701, 0.5), 0.012, 'm04_torso.hip_bearings') ... ['m04_torso.hip_bearings']
PROUD m04_torso roof_2_3_0_+y offset -0.150: 33 of the samples, up to 0.163 m proud, e.g. ((0.005, 4.5, -0.995), 0.148, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_2_3_3_+y offset -0.120: 40 of the samples, up to 0.133 m proud, e.g. ((0.005, 4.5, 0.799), 0.03, 'm04_torso.hatch_hinge') ... ['m04_torso.hatch_hinge', 'm04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso face_3_1_1_+x offset 0.012: 11 of the samples, up to 0.063 m proud, e.g. ((1.0, 3.005, -0.005), 0.063, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates']
PROUD m04_torso face_3_1_3_+x offset 0.015: 23 of the samples, up to 0.060 m proud, e.g. ((1.0, 3.005, 0.505), 0.06, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates', 'm04_torso.vent_slats']
PROUD m04_torso face_3_2_0_+x offset 0.000: 34 of the samples, up to 0.120 m proud, e.g. ((1.0, 3.505, -0.897), 0.012, 'm04_torso.side_panels') ... ['m04_torso.shoulder_blocks', 'm04_torso.side_panels']
PROUD m04_torso face_3_2_3_+x offset 0.015: 7 of the samples, up to 0.060 m proud, e.g. ((1.0, 3.505, 0.505), 0.06, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates', 'm04_torso.vent_slats']
PROUD m04_torso face_3_3_0_+x offset 0.000: 9 of the samples, up to 0.120 m proud, e.g. ((1.0, 4.005, -0.505), 0.12, 'm04_torso.shoulder_blocks') ... ['m04_torso.shoulder_blocks']
PROUD m04_torso roof_3_3_0_+y offset -0.150: 57 of the samples, up to 0.163 m proud, e.g. ((0.505, 4.5, -0.995), 0.148, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_3_3_1_+y offset -0.150: 33 of the samples, up to 0.163 m proud, e.g. ((0.897, 4.5, -0.495), 0.15, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_3_3_2_+y offset -0.150: 33 of the samples, up to 0.163 m proud, e.g. ((0.897, 4.5, 0.005), 0.15, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso roof_3_3_3_+y offset -0.150: 57 of the samples, up to 0.163 m proud, e.g. ((0.505, 4.5, 0.897), 0.15, 'm04_torso.rim') ... ['m04_torso.rim', 'm04_torso.rim_bolts']
PROUD m04_torso edge_0_2_3_-x+z offset 0.015: 7 of the samples, up to 0.060 m proud, e.g. ((-1.0, 3.505, 0.505), 0.06, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates', 'm04_torso.vent_slats']
PROUD m04_torso edge_0_3_0_-x+y offset 0.000: 11 of the samples, up to 0.120 m proud, e.g. ((-1.0, 4.005, -0.505), 0.12, 'm04_torso.shoulder_blocks') ... ['m04_torso.rim_bolts', 'm04_torso.shoulder_blocks']
PROUD m04_torso edge_0_3_3_-x+y offset 0.000: 2 of the samples, up to 0.013 m proud, e.g. ((-0.946, 4.5, 0.505), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
PROUD m04_torso edge_0_3_3_+y+z offset 0.000: 2 of the samples, up to 0.013 m proud, e.g. ((-0.946, 4.5, 0.505), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
PROUD m04_torso corner_0_3_3_-x+y+z offset 0.000: 2 of the samples, up to 0.013 m proud, e.g. ((-0.946, 4.5, 0.505), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
PROUD m04_torso edge_1_0_1_-y-z offset -0.020: 18 of the samples, up to 0.015 m proud, e.g. ((-0.299, 2.5, -0.397), 0.015, 'm04_torso.pelvis_ribs') ... ['m04_torso.pelvis_ribs']
PROUD m04_torso edge_1_0_2_-y+z offset -0.020: 33 of the samples, up to 0.302 m proud, e.g. ((-0.495, 2.5, 0.201), 0.011, 'm04_torso.hip_bearings') ... ['m04_thigh_l.knee_bridge', 'm04_thigh_l.knee_tines', 'm04_torso.hip_bearings', 'm04_torso.pelvis_ribs']
PROUD m04_torso edge_1_3_3_+y+z offset 0.000: 1 of the samples, up to 0.013 m proud, e.g. ((-0.005, 4.5, 0.946), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
PROUD m04_torso edge_2_0_1_-y-z offset -0.020: 18 of the samples, up to 0.015 m proud, e.g. ((0.005, 2.5, -0.397), 0.015, 'm04_torso.pelvis_ribs') ... ['m04_torso.pelvis_ribs']
PROUD m04_torso edge_2_0_2_-y+z offset -0.020: 33 of the samples, up to 0.302 m proud, e.g. ((0.005, 2.5, 0.005), 0.015, 'm04_torso.pelvis_ribs') ... ['m04_thigh_r.knee_bridge', 'm04_thigh_r.knee_tines', 'm04_torso.hip_bearings', 'm04_torso.pelvis_ribs']
PROUD m04_torso edge_2_3_3_+y+z offset 0.000: 1 of the samples, up to 0.013 m proud, e.g. ((0.005, 4.5, 0.946), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
PROUD m04_torso edge_3_2_3_+x+z offset 0.015: 7 of the samples, up to 0.060 m proud, e.g. ((1.0, 3.505, 0.505), 0.06, 'm04_torso.hip_plates') ... ['m04_torso.hip_plates', 'm04_torso.vent_slats']
PROUD m04_torso edge_3_3_0_+x+y offset 0.000: 11 of the samples, up to 0.120 m proud, e.g. ((1.0, 4.005, -0.505), 0.12, 'm04_torso.shoulder_blocks') ... ['m04_torso.rim_bolts', 'm04_torso.shoulder_blocks']
PROUD m04_torso edge_3_3_3_+x+y offset 0.000: 2 of the samples, up to 0.013 m proud, e.g. ((0.701, 4.5, 0.946), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
PROUD m04_torso edge_3_3_3_+y+z offset 0.000: 2 of the samples, up to 0.013 m proud, e.g. ((0.701, 4.5, 0.946), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
PROUD m04_torso corner_3_3_3_+x+y+z offset 0.000: 2 of the samples, up to 0.013 m proud, e.g. ((0.701, 4.5, 0.946), 0.013, 'm04_torso.rim_bolts') ... ['m04_torso.rim_bolts']
seat probe: largest 0.312 m proud of a seat
```

- **The rim round the deck:** 0.15 m above the deck's seats. It lies inside
  the outer roof anchors' faces, in a band 0.12 m wide, by design: the deck
  sits inside the rim.
- **The shoulder blocks' front end:** it reaches z -0.55, 0.05 m into the
  front cells' side faces (`face_0_2_0_-x`, `face_0_3_0_-x`, their mirrors
  and the edge between them). It stands 0.12 m proud of those seats.
- **The hip plates' rounded ends:** they reach z -0.02 and 0.52, 0.02 m into
  the faces either side of the hip cells, 0.06 m proud.
- **The vent slats, side panels and rim bolts:** up to 0.013 m proud.
- **Under the pelvis:**
  - the ribs and the hips' inner bearings stand up to 0.025 m proud of the
    underside's seats;
  - the thighs' inner knee tines (|x| 0.45–0.497) reach under the faces'
    outer edges, inside the legs' keep-clear boxes, which start at |x| 0.390.

## Step 3: the Godot import

The import ran twice, from `projects/scrap-arena/game`, and both logs follow
whole, each ending with an empty line. Each is Godot's console output with
only its colour codes and carriage returns taken out; the editor's progress
lines are in Italian. "Fix round 1" at the end shows how that was checked,
and that the glbs each import read are the committed ones.

**The first import** ran after the first full build of the final legs, and
imported all seven glbs. The six leg glbs it read are byte-identical to the
committed ones. The torso's glb changed after it, with the back pack, and
the second import read that one.

```text
> godot --headless --path . --editor --quit
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

[   0% ] first_scan_filesystem | Started Inizializzazione del progetto (5 steps)
[   0% ] first_scan_filesystem | Scansione della struttura dei file...
[  16% ] first_scan_filesystem | Caricamento dei nomi delle classi globali…
[  33% ] first_scan_filesystem | Verifica dei GDExtension...
[  50% ] first_scan_filesystem | Creazione degli script autoload...
[  66% ] first_scan_filesystem | Inizializzazione delle estensioni...
[  83% ] first_scan_filesystem | Avvio della scansione dei file...
[ DONE ] first_scan_filesystem

[   0% ] update_scripts_classes | Started Registrazione delle classi globali… (3 steps)
[   0% ] update_scripts_classes | EnemyRobot
[  25% ] update_scripts_classes | Building
[  50% ] update_scripts_classes | FallingPiece
[ DONE ] update_scripts_classes

[   0% ] _update_scan_actions | Started Scansione delle azioni... (7 steps)
[   0% ] _update_scan_actions | m04_foot_l.glb
[  12% ] _update_scan_actions | m04_foot_r.glb
[  25% ] _update_scan_actions | m04_shin_l.glb
[  37% ] _update_scan_actions | m04_shin_r.glb
[  50% ] _update_scan_actions | m04_thigh_l.glb
[  62% ] _update_scan_actions | m04_thigh_r.glb
[  75% ] _update_scan_actions | m04_torso.glb
[ DONE ] _update_scan_actions

[   0% ] reimport | Started Reimportando i contenuti (7 steps)
[   0% ] reimport | Preparazione dei file da reimportare...
[  12% ] reimport | Preparazione dei file da reimportare...
[  25% ] reimport | Preparazione dei file da reimportare...
[  37% ] reimport | Preparazione dei file da reimportare...
[  50% ] reimport | Preparazione dei file da reimportare...
[  62% ] reimport | Preparazione dei file da reimportare...
[  75% ] reimport | Preparazione dei file da reimportare...
[   0% ] reimport | Esecuzione delle operazioni di pre-reimportazione...
[   0% ] reimport | m04_foot_l.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  12% ] reimport | m04_foot_r.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  25% ] reimport | m04_shin_l.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  37% ] reimport | m04_shin_r.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  50% ] reimport | m04_thigh_l.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  62% ] reimport | m04_thigh_r.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  75% ] reimport | m04_torso.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  87% ] reimport | Finalizzazione dell'importazione delle risorse...
[ DONE ] reimport

[   0% ] reimport | Started Reimportando i contenuti (7 steps)
[   0% ] reimport | Esecuzione delle operazioni di post-reimportazione...
[ DONE ] reimport

[   0% ] loading_editor_layout | Started Caricamento dell'editor (5 steps)
[   0% ] loading_editor_layout | Caricamento della disposizione dell'editor...
[  16% ] loading_editor_layout | Caricamento dei pannelli…
[ DONE ] loading_editor_layout

```

Exit code 0. The log has 97 lines. No line has `error` or `warning` in any
case: `grep -c -i "error\|warning"` gives 0.

**The second import** ran after the last change, to the back pack. It
re-imported the torso's glb, the only one that changed. All seven glbs it
found are the committed ones.

```text
> godot --headless --path . --editor --quit
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

[   0% ] first_scan_filesystem | Started Inizializzazione del progetto (5 steps)
[   0% ] first_scan_filesystem | Scansione della struttura dei file...
[  16% ] first_scan_filesystem | Caricamento dei nomi delle classi globali…
[  33% ] first_scan_filesystem | Verifica dei GDExtension...
[  50% ] first_scan_filesystem | Creazione degli script autoload...
[  66% ] first_scan_filesystem | Inizializzazione delle estensioni...
[  83% ] first_scan_filesystem | Avvio della scansione dei file...
[ DONE ] first_scan_filesystem

[   0% ] _update_scan_actions | Started Scansione delle azioni... (7 steps)
[   0% ] _update_scan_actions | m04_foot_l.glb
[  12% ] _update_scan_actions | m04_foot_r.glb
[  25% ] _update_scan_actions | m04_shin_l.glb
[  37% ] _update_scan_actions | m04_shin_r.glb
[  50% ] _update_scan_actions | m04_thigh_l.glb
[  62% ] _update_scan_actions | m04_thigh_r.glb
[  75% ] _update_scan_actions | m04_torso.glb
[ DONE ] _update_scan_actions

[   0% ] reimport | Started Reimportando i contenuti (1 steps)
[   0% ] reimport | Preparazione dei file da reimportare...
[   0% ] reimport | Esecuzione delle operazioni di pre-reimportazione...
[   0% ] preload_reimporting_scene | Started Preparando le scene da ricaricare (1 steps)
[   0% ] preload_reimporting_scene | Analisi della scena [vuoto]
[  50% ] preload_reimporting_scene | Preparazione completata.
[ DONE ] preload_reimporting_scene

[   0% ] reimport | m04_torso.glb
[   0% ] import | Started Importazione della scena (104 steps)
[   0% ] import | Importazione della scena...
[   1% ] import | Eseguendo lo script personalizzato...
[  99% ] import | Salvataggio...
[ DONE ] import

[  50% ] reimport | Finalizzazione dell'importazione delle risorse...
[ DONE ] reimport

[   0% ] reimport | Started Reimportando i contenuti (1 steps)
[   0% ] reimport | Esecuzione delle operazioni di post-reimportazione...
[ DONE ] reimport

[   0% ] loading_editor_layout | Started Caricamento dell'editor (5 steps)
[   0% ] loading_editor_layout | Caricamento della disposizione dell'editor...
[  16% ] loading_editor_layout | Caricamento dei pannelli…
[ DONE ] loading_editor_layout

```

Exit code 0. The log has 48 lines. No line has `error` or `warning` in any
case: `grep -c -i "error\|warning"` gives 0.

The import wrote the seven `.import` files. The `[params]` section of each is
identical to that of `data/models/vehicle/vehicle_cabin.glb.import`, so they
use Godot's defaults as the vehicle's do. `git status` shows no tracked file
changed by either import.

## Step 4: the renders

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/m04/m04.blend <repo>/<card>/captures m2-bases-4 --overlay
rendered ...\<card>\captures\m2-bases-4-front.png
rendered ...\<card>\captures\m2-bases-4-side.png
rendered ...\<card>\captures\m2-bases-4-top.png
rendered ...\<card>\captures\m2-bases-4-three_quarter.png
rendered ...\<card>\captures\m2-bases-4-overlay.png
> blender -b --factory-startup -P ../art/m04/build_m04.py -- --range=<repo>/<card>/captures
rendered ...\<card>\captures\m2-bases-4-range-side.png
rendered ...\<card>\captures\m2-bases-4-range-three_quarter.png
rendered ...\<card>\captures\m2-bases-4-range-swapped-side.png
rendered ...\<card>\captures\m2-bases-4-range-swapped-three_quarter.png
```

- **Paths:** both runs were given the output folder as an absolute path.
- **Range views:** `--range` opens the saved `m04.blend`. It poses the legs
  through `render_views`' new `pose` and renders the side and three-quarter
  views. The `range` views show the left leg at every joint's minimum and the
  right leg at every maximum; the `range-swapped` views the other way round.
  The torso stays where it was modelled, so the posed feet leave the ground
  line.
- **Metadata:** Blender wrote its stamp metadata into each PNG, the .blend's
  absolute path among it. I removed the PNGs' text chunks and left the image
  data as rendered.

All nine are Blender renders, not the game.

![M04 from the front left and above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-three_quarter.png)

`<card>/captures/m2-bases-4-three_quarter.png`, Blender render, not the game.
M04 from the front left and above, on the cracked ground.
- **The tub:** the dark visor in two halves under the brow; the steel chest
  plate with the chest port's marker between two square lamps; the rimmed
  deck with the top port's marker and the hatch.
- **The left side:** the dark shoulder block with its port, the red panel
  with the warning sign and "04", the red hip plate with the hip port, the
  vents behind. The two exhausts rise behind the rim.
- **The legs:** under the tub, the dark pelvis and the two legs. The red
  thigh armour runs down and back to the dark knee forks; the tan shins with
  their bands run forwards to the ankle forks; the tan feet carry two dark
  toes each.

![M04 from the left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-side.png)

`<card>/captures/m2-bases-4-side.png`, Blender render, not the game. The side
view, front to the left.
- **The tub:** the shoulder block with its port high at the front, the red
  side panel, the hip plate hanging down over the hip pin's nut, the vents,
  and the back pack with the exhaust rising behind it.
- **The leg:** the thigh slants back from the hip to the knee, behind it; the
  shin slants forwards down to the ankle. The foot lies flat on the ground
  line, its toes forward and the heel spur behind. This is the reverse-knee
  line of the reference.

![M04 from the front](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-front.png)

`<card>/captures/m2-bases-4-front.png`, Blender render, not the game. The
front.
- **The tub:** the visor under the brow; the chest plate with its port and
  the two lamps; the exhausts' tops just above the rim; the shoulder blocks
  and side panels at the edges.
- **Below:** the dark pelvis with its bearings. The two legs stand straight
  down, each with the red thigh armour, the dark knee fork, the banded shin,
  the ankle fork and the foot with its two toes.

![M04 from above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-top.png)

`<card>/captures/m2-bases-4-top.png`, Blender render, not the game. From
above:
- the deck inside the rim, with the top port's marker ahead of the hatch;
- the back pack behind the tub, with its grille and the two exhausts on
  their brackets;
- the shoulder blocks and hip plates at the sides.

![M04's overlay: ports, anchors and keep-clear volumes](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-overlay.png)

`<card>/captures/m2-bases-4-overlay.png`, Blender render, not the game. The
three-quarter view with the overlay:
- orange port glyphs for the top (up), the chest (forward), the left
  shoulder and the left hip (left);
- cyan anchors round the rim and on the deck, down the tub's sides and its
  back corner, and under the tub beside the pelvis;
- red wireframes for the two legs' keep-clear boxes, each holding its leg
  from the hip to the ankle.

![M04's legs at the ends of their ranges, from the front left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-range-three_quarter.png)

`<card>/captures/m2-bases-4-range-three_quarter.png`, Blender render, not the
game.
- **The left leg (near side, right of the picture):** at every minimum: the
  hip swung back 35°, the knee opened to -15°, the toes down 25°.
- **The right leg (far side, left of the picture):** at every maximum: swung
  forwards 35°, the knee bent back 45°, the foot tilted up 25°, its dark sole
  facing the camera.
- **The joints:** every joint holds; the lugs sit in their forks and the hip
  plates.

![M04's legs at the ends of their ranges, from the left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-range-side.png)

`<card>/captures/m2-bases-4-range-side.png`, Blender render, not the game.
The same pose from the side:
- One leg reaches forward, its shin nearly level and the foot turned up in
  front.
- The other trails back and down, its foot toes-down behind.
- Both stay clear of the tub and the pelvis.

![M04's legs at the ends of their ranges, swapped, from the front left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-range-swapped-three_quarter.png)

`<card>/captures/m2-bases-4-range-swapped-three_quarter.png`, Blender render,
not the game. The swapped pose: the left leg, near the camera, at every
maximum, its foot turned up in front; the right leg, behind it, at every
minimum.

![M04's legs at the ends of their ranges, swapped, from the left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-4-range-swapped-side.png)

`<card>/captures/m2-bases-4-range-swapped-side.png`, Blender render, not the
game. The swapped pose from the side. In this orthographic side view the two
poses have the same outline; only which leg is in front changes.

### What floats, reads as a box, or clutters

- **Floats:** nothing I can see in the nine renders, and the contact check
  passes. In the range views every segment hangs on its joint's pin.
- **Reads as a box:** the tub is a box by design (a headless cockpit torso).
  Several things break it up: the visor, the brow, the chest plate, the
  shoulder blocks, the side panels, the hip plates, the rim and the back pack.
  From the top and the front it is still the boxiest part.
- **Clutters:** little. The busiest place is the hip, where the hip plate,
  the pin's nut, the thigh plate's bolts and the hip port meet. The legs are
  plain at the scale of the renders.

What I would still change:
- give the tub a chamfered or sloped front above the visor, as the reference
  has;
- add a hydraulic ram from the thigh to the shin;
- give the feet a third toe.

## R03 and R07 after the renderer's change

The change to `cel_preview.py` renames `render_preview`'s wheel parameters
and lets `copied_type` be None, and gives `render_views` the `pose` and
`views` arguments. R03's and R07's calls pass the same arguments in the same
order:

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py -- --preview=<scratch>/m04/r03-preview
rendered <scratch>\m04\r03-preview\r03-front_left.png
rendered <scratch>\m04\r03-preview\r03-rear_right.png
rendered <scratch>\m04\r03-preview\r03-side.png
rendered <scratch>\m04\r03-preview\r03-front.png
> blender -b --factory-startup -P ../art/r07/build_r07.py -- --preview=<scratch>/m04/r07-preview
rendered <scratch>\m04\r07-preview\r07-front_left.png
rendered <scratch>\m04\r07-preview\r07-rear_right.png
rendered <scratch>\m04\r07-preview\r07-side.png
rendered <scratch>\m04\r07-preview\r07-front.png
```

- **Previews:** both exit with code 0. I looked at both sets: R03 draws its
  four wheels (one modelled, three copies), and R07 its six.
- **Pipeline test:**
  `blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py -- <scratch>/m04/pipeline-test`
  gives 37 `PASS` lines and `base pipeline: PASS`. Among them is "render_views
  renders the five views as non-empty 1600x900 PNGs". The indented `FAIL`
  lines in that log are the fixture's deliberate faults, which the test
  expects.
- **Outputs untouched:** no helper moved, so R03's and R07's builds were not
  run. Their glbs, layouts and blends are those committed: `sha1sum -c` on
  each against the hashes taken before this task gives `OK`.

## Findings on the way

- **The keep-clear check could not fail.** Its worst distance started at 0
  and took the largest signed distance outside the box, so a hull point
  inside the box could never make it positive. The first builds printed a
  meaningless `-0.000`. It now starts at minus infinity, prints the real
  margin (0.020 m), and fails when the box is shrunk (the red test's second
  case).
- **The cut broke the right leg's mirror.** The uncut right parts matched the
  left to 5e-7 m, but the first exported right glbs differed from the
  mirrored left by up to 0.048 m. `<scratch>/m04/mirror_diag.py` found which
  pieces, and why. The exact boolean that cuts each cube tessellates a
  mirrored solid differently in two cases:
  - a part's faces are coplanar with another part's of the same type;
  - a bevelled, non-planar face crosses a cut plane.

  The changes:
  - The forks' bridges ended flush with the tines' outer faces and their
    ends. They now stop 0.012 m inside the tines and short of their ends.
  - The toes were swept along a curve with bevelled tapering faces. They,
    the heel spur and the shell's rear chamfer are now wedge prisms across x,
    whose faces are flat.
  - A few flush faces moved off each other: the thigh plate (to |x| 0.96),
    the shell's and toe box's bottoms (to y 0.06), the toe box's front (to
    z -0.46) and the ankle block's bottom (to y 0.09).

  The glbs' surfaces now agree within 0.0002 m. The comparison measures
  surface distance, because vertex-to-vertex distance counts the cut's
  differing tessellation of the same surface.
- **The back faces' anchors were lopsided.** The first back pack spanned
  |x| 0.65 and stood 0.32 m proud of the tub. `attachments.py` casts each
  face anchor's rays from 0.30 m out, so the rays at x ±0.6 started inside
  the pack. There they met the pack's front face and the tub's back face
  together, coplanar at z 1.0, and the tie went to the tub on one side and to
  the pack on the other. Only the right outer column's back face got an
  anchor, and a skin there would have cut into the pack's side. A scratch
  probe on the saved .blend confirmed it: the left ray at x -0.6 hit
  `back_pack`, the right one at x +0.6 hit `body`. The pack now stays within
  the centre columns (|x| 0.47) and stands 0.28 m proud, so every ray starts
  outside it. Both outer back faces now get their anchor, and
  `check_m04.py`'s `anchors mirror` check guards against a repeat. The back
  port moved with the pack's face, to z 1.28.
- **The clearance message overstated the hip's gap.** The clearance check
  measures each vertex's distance to the torso's cubes shrunk by 0.001 m, and
  it printed that distance plus 0.001 m; the distance to the cubes themselves
  is that distance less 0.001 m. The hip's gap read 0.007 m and is 0.005 m.
  The pass or fail decision was not affected: it tests the vertices and
  triangles against the shrunk cubes. The message and `combo_m04.py`'s copy of
  it are corrected, and the build, the red test and the combinations were run
  again; the glbs and layout came out byte-identical.
- **The stamp metadata in the PNGs.** As in Task 3, Blender's stamp wrote the
  .blend's absolute path into each PNG. The text chunks are stripped. The PNG
  chunk Blender calls `eXIf` holds only the resolution.

## Open after this task

- **The game does not read M04 yet.**
  - No module types (`.tres`) exist for the M04 types.
  - The game ignores the layout's ports, anchors and keep-clear volumes.
  - The game has no chained joints. The layout places each segment once with
    its own pivot, but nothing in it says that the shin turns with the thigh
    and the foot with the shin; the build's poses chain them (`leg_pose`).
  - The import only made Godot's resources for the glbs.
- **The proxies are boxes.** They claim the cubes. Task 4b turns proxies into
  occupancy shapes unless a type has authored ones; the parts reaching outside
  their cubes are listed under "Cut and occupancy".
- **Two floor anchors sit just above the legs' boxes.** `face_0_1_1_-y` and
  `face_3_1_1_-y` face down from the tub's floor at y 3.0, ahead of the hips.
  - Their `p` is 0.010 m above the top of the leg's keep-clear box (y 2.990),
    so the pipeline's rule passes: no anchor inside a keep-clear volume.
  - A skin piece seated there would still reach down into the box. The
    thighs' hulls come no higher than y 2.97 over their whole sweep, so a
    piece up to 0.03 m deep stays out of the leg's actual path.
  - Whoever places skin (the game, or Task 4b's occupancy) should count a
    piece's depth along `n` against the keep-clear volumes.
- **Skin pieces need their own extent check.** The pipeline places anchors
  by five rays per face. The parts that stand proud within an anchor's face
  outside those rays are listed under "What stands proud within the anchors'
  faces"; the largest are the rim round the deck and the shoulder blocks'
  front end. Task 4b's occupancy, or the game's skin placement, should test a
  piece's whole footprint and depth.
- **The tightest clearance is at the hip:** 0.005 m from the hip lug's inner
  face to the pelvis's cell column, at every hip angle (the drum turns in
  place).
  The knee's range is the brief's least, 60°.
- **The right leg's glbs are the left's mirrored within 0.0002 m, not to the
  byte.** The cut tessellates them differently, so their triangle counts
  differ by a few per piece.
- **The look** is the agent's reading of the brief and the reference. The
  owner has not seen M04.

## Fix round 1

The review found two gaps in this record.
- **The import log:** decision 9 asks for a raw Godot import log for every
  glb. Step 3 showed the second import's log, which covers only the torso,
  and 14 lines of the first import's 97, which covers the six leg glbs.
- **The .blend:** `m04.blend` is zstd-compressed, so a grep of the file itself
  cannot show that it holds no personal data.

What changed:
- Step 3 now holds both import logs whole. No Godot or Blender process ran in
  this round, and no model file changed.
- This section shows that the logs are the raw console output, that the glbs
  each import read are the committed ones, and the .blend's scan.

### The import logs

Commands run from `projects/scrap-arena/game`. `import1.log` and
`import2.log` are the console output as written: colour codes and CRLF line
ends.
- `import1.clean.log` and `import2.clean.log` are the copies Step 3 shows.
- `glbs-imported.sha1` holds the glbs' hashes, taken just before the first
  import ran. `glbs-imported2.sha1` holds them taken just after the second.
  No build ran between either hash and its import.

```text
> sed 's/\x1b\[[0-9;]*m//g; s/\r$//' <scratch>/m04/import1.log | diff - <scratch>/m04/import1.clean.log && echo same
same
> sed 's/\x1b\[[0-9;]*m//g; s/\r$//' <scratch>/m04/import2.log | diff - <scratch>/m04/import2.clean.log && echo same
same
> grep -c -i "error\|warning" <scratch>/m04/import1.log
0
> grep -c -i "error\|warning" <scratch>/m04/import2.log
0
> sha1sum -c <scratch>/m04/glbs-imported.sha1
data/models/m04/m04_foot_l.glb: OK
data/models/m04/m04_foot_r.glb: OK
data/models/m04/m04_shin_l.glb: OK
data/models/m04/m04_shin_r.glb: OK
data/models/m04/m04_thigh_l.glb: OK
data/models/m04/m04_thigh_r.glb: OK
data/models/m04/m04_torso.glb: FAILED
sha1sum: WARNING: 1 computed checksum did NOT match
> cd .. && sha1sum -c <scratch>/m04/glbs-imported2.sha1
game/data/models/m04/m04_foot_l.glb: OK
game/data/models/m04/m04_foot_r.glb: OK
game/data/models/m04/m04_shin_l.glb: OK
game/data/models/m04/m04_shin_r.glb: OK
game/data/models/m04/m04_thigh_l.glb: OK
game/data/models/m04/m04_thigh_r.glb: OK
game/data/models/m04/m04_torso.glb: OK
> git -C .. diff --quiet HEAD -- game/data/models/m04 && echo "models/m04 is the committed folder"
models/m04 is the committed folder
```

- Both pasted logs are the raw output with only colour codes and carriage
  returns removed.
- Neither raw log has a line with `error` or `warning`.
- The six leg glbs the first import read are the committed ones. The torso's
  differs, because it changed with the back pack after that import.
- All seven glbs the second import found are the committed ones.

So each committed glb has a clean import whose whole log is in Step 3: the
legs in the first and the torso in the second.

### The .blend's contents

Commands run from `projects/scrap-arena`, with Blender's bundled Python,
which has `zstandard`. `<scratch>/m04/unzstd_blend.py` reads the file,
decompresses it and writes the result.

The search covers four strings and email addresses:
- the account folder's name, `U[t]ente`;
- `A[p]pData`;
- `C:` followed by `/Users`, and `C:` followed by `\Users`.

Each string is written with one character in brackets, so the pattern matches
the string, but this record does not contain it, and the same search over
the record finds nothing. The `printf` line checks that the two path
patterns match both slashes. The last command is a positive control: the
same grep does see names inside the decompressed file.

```text
> git diff --quiet HEAD -- art/m04/m04.blend && echo "m04.blend is the committed file"
m04.blend is the committed file
> python -I <scratch>/m04/unzstd_blend.py art/m04/m04.blend <scratch>/m04/m04.blend.raw
art/m04/m04.blend: 189726 bytes, starts 28b52ffd
decompressed: 1748322 bytes, starts b'BLENDER17-01'
> LC_ALL=C grep -a -c -E 'U[t]ente' <scratch>/m04/m04.blend.raw
0
> LC_ALL=C grep -a -c -E 'A[p]pData' <scratch>/m04/m04.blend.raw
0
> LC_ALL=C grep -a -c -E 'C:[/]Users' <scratch>/m04/m04.blend.raw
0
> LC_ALL=C grep -a -c -E 'C:[\]Users' <scratch>/m04/m04.blend.raw
0
> LC_ALL=C grep -a -c -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' <scratch>/m04/m04.blend.raw
0
> LC_ALL=C grep -a -c -i -E 'u[t]ente|a[p]pdata|users[/\]' <scratch>/m04/m04.blend.raw
0
> printf 'C:%sUsers\n' / '\' | LC_ALL=C grep -c -E 'C:[/]Users|C:[\]Users'
2
> LC_ALL=C grep -a -o -E 'm04_torso|hip_plates' <scratch>/m04/m04.blend.raw | sort | uniq -c
      2 hip_plates
    211 m04_torso
```

- The file starts with zstd's magic, `28b52ffd`. The decompressed file starts
  with Blender's header, `BLENDER17-01`.
- No pattern is found, case-sensitive or case-blind, and no email address.
- Nothing needed fixing.

