# M2 bases evidence, task 3: R07, the six-wheeled flatbed truck

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Blender 5.3.1, Eevee for the renders; Godot 4.8
stable for the import. Source revision: `d3f1d44` plus the changes of this
task; the commit that makes this task is the code the results below describe.
Every output below is from the final build, whose glbs and layout are
byte-identical to those every check, the import and the renders ran on
(`sha1sum -c` on the four glbs and the layout: `OK` each).

Commands run from `projects/scrap-arena/game/`, with `blender` standing for
Blender 5.3's `blender.exe`, `godot` for
`$LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe`,
`<card>` for `workspace/2026-12-25_scrap-arena` and `<scratch>` for a scratch
folder outside the repository. The preview renders and the agent's own check
scripts are in `<scratch>`; none of them is in the repository.

Every result here is an agent check or an agent's look at a Blender render.
None is the owner's acceptance: the owner judges the look at Task 5.

## What the task adds

- `art/r07/build_r07.py`: R07, modelled by script on Task 1's `BaseBuild`,
  after `art/r03/build_r03.py`'s pattern (one builder per part group,
  proxies, `--preview=<folder>` rendering the uncut model with Eevee and
  stopping).
- `art/r07/r07.blend`, `art/r07/r07_layout.json`.
- `game/data/models/r07/r07_chassis.glb`, `r07_cab.glb`, `r07_bed.glb`,
  `r07_wheel.glb` and their `.import` files.
- `art/shared/modelling.py` gains, unchanged, the R03 helpers R07 also uses
  (`box`, `rounded_path`, `bm_pipe`, `coil`, `coil_over`, the seven-segment
  `number` with its tables, `bolt_heads`); `art/r03/build_r03.py` imports
  them instead of defining them. The digits table gained the digits R03 did
  not need. R03's helpers that R07 does not use (`mirror`, `hood_y`,
  `bm_ball`) stay in R03's script. `link`, which draws a link tube ending in
  its ball joint's housing at |x| `LINK_END`, has the same body in both
  scripts: it reads its own script's `LINK_END`, so it could not move
  unchanged (see "Open after this task").
- `<card>/captures/m2-bases-3-front.png`, `-side.png`, `-top.png`,
  `-three_quarter.png`, `-overlay.png`.

R07 is a cab-over flatbed truck on three axles, after the brief: a cab at the
front over the steered front axle, and behind it a long flat bed over a driven
tandem. The cab has a raked windscreen under a roof cap with a visor and
marker lamps, a hazard panel across its front, doors with windows, red panels
and the number "07", fender flares over the front tyres, mirrors, grab
handles, an exhaust stack behind its right side and an air intake behind its
left. Under it the ladder frame ends in a deep bumper with square headlights,
tow hooks, the push plate and a grille. The bed is a steel deck on cross
members and a sub-frame, with deep side rails striped yellow and black, stake
pockets, a headboard behind the cab and clearance lamps; it carries the grid
of deck ports. A tool box hangs each side of the core bay between the front
wheels and the tandem; its outer face is the side port's seat. Body panels use
the `panel` slot (tan in the cel look) and `paint` (rust red) for the doors,
tool boxes and headboard; the rims and the rail panels `accent`; frames and
machinery `steel` and `track`.

### Size, measured on the built model over every placement

```text
size with the port markers: x -1.330..1.330 (2.660 m wide), y 0.050..3.303 (3.253 m high), z -3.506..3.406 (6.912 m long)
size without the port markers: x -1.330..1.330 (2.660 m wide), y 0.050..3.303 (3.253 m high), z -3.495..3.382 (6.877 m long)
```

- Length 6.88 m from the front push plate's bolts to the rear push plate
  (6.91 m with the ports' markers, which stand off their plates); width
  2.66 m over the mirrors' heads, 2.58 m over the bed's stake pockets (2.51 m
  over its rails) and 2.48 m over the cab's flares; the tyres' outer faces at
  ±1.17 m. The brief asks about
  6.0–7.0 m and 2.4–2.8 m.
- Wheel radius 0.70 m, the brief's largest (tread blocks to 0.697 m on a
  0.655 m carcass), tyre width 0.46 m. The hubs are at y 0.75, the middle of
  a wheel's three cells, so the lowest point of the model is 0.050 m above
  the ground (see "Open after this task").
- Front axle at z -2.25, the tandem's axles at +0.75 and +2.25: 3.0 m from
  the front axle to the middle one, 1.5 m between the tandem's. Track 1.88 m
  (hub to hub). Cab roof at 3.05 m; the exhaust stack's bent end reaches
  3.30 m.

### Module types and cubes (design cells)

| type | origin | cubes | where |
|---|---|---|---|
| `r07_wheel` | (-2, 0, -6) | 5: x -2, the plus of y 0..2 by z -6..-4 (the corners are not claimed) | the front left wheel; placed at (-2, 0, -6), (-2, 0, 0) and (-2, 0, 3) facing -z, and turned around at (1, 0, -4), (1, 0, 2) and (1, 0, 5) facing +z |
| `r07_chassis` | (-3, 1, -7) | 88: y 1..2 | the frame (x -1..0, z -7..6, less the core's cells), the bumpers' ends (x -3..-2 and 1..2 at z -7 and z 6) and the tool boxes (the same x, z -3..-1) |
| `r07_cab` | (-2, 3, -7) | 60 | x -2..1, y 3..5, z -7..-3 |
| `r07_bed` | (-3, 3, -2) | 54 | x -3..2, y 3, z -2..6 |
| core | (-1, 1, -3) | 8 | x -1..0, y 1..2, z -3..-2: inside the frame, between the front axle and the tandem, free of geometry |

Build order wheel, cab, bed, chassis; body types `r07_chassis`, `r07_cab` and
`r07_bed`; claim threshold 0.6 for the wheel's cylinder proxy, 0.45 for the
rest. A right wheel is a turned copy of the left one, not a mirror: turned
round its origin cube's centre, it sits at x = -x - 1, z + 2.

**Which axle steers.** The game steers a wheel whose footprint centre (the
centre of its cubes) is ahead of the centre of mass. With equal cube masses,
as Task 2 measured it, the centre of mass is at z -0.302 m over the base's
cubes and -0.325 m with the core's cubes counted too. The front axle's
footprint centres (z -2.25) are 1.948 m ahead of it (1.925 m with the core);
the middle axle's (z +0.75) are 1.052 m behind it (1.075 m with the core), the
rear axle's (z +2.25) 2.552 m behind. Only the front axle steers; the middle
axle is over a metre behind the centre of mass, so there is no concern to
report there. The game's real masses come with the R07 `.tres`, which do not
exist yet.

### Ports

| port | type | cell | p | n | u | offset of p from the cell's face along n |
|---|---|---|---|---|---|---|
| front | `r07_chassis` | (0, 1, -7) | (0, 0.81, -3.47) | -z | +y | -0.030 m, on the front push plate |
| roof | `r07_cab` | (0, 5, -6) | (0, 3.05, -2.75) | +y | -z | +0.050 m, on the roof cap |
| left | `r07_chassis` | (-3, 1, -2) | (-1.25, 0.95, -0.75) | -x | +y | -0.250 m, on the left tool box's face |
| right | `r07_chassis` | (2, 1, -2) | (1.25, 0.95, -0.75) | +x | +y | -0.250 m, on the right tool box's face |
| rear | `r07_chassis` | (0, 1, 6) | (0, 0.81, 3.37) | +z | +y | -0.130 m, on the rear push plate |
| `deck_{left,centre,right}_{1..4}` | `r07_bed` | x -2, 0 or 1; y 3; z -1, 1, 3 or 5 | x -0.75, 0, 0.75 by z -0.25, 0.75, 1.75, 2.75, y 1.95 | +y | -z | -0.050 m, on the deck |

The deck's grid has three columns 0.75 m apart and four rows 1.0 m apart, so
no two neighbouring ports are more than 1.0 m apart along either axis, and the
grid covers the deck from 0.73 m behind its front to 0.45 m short of its back.
The centre column keeps `p` on x = 0 while its `cell` names the grid cell
x 0, the right of the two cells it touches. The front, rear and roof ports
also sit on x = 0, with `cell` x 0.

### Skin

Anchors generated on the three body types (the wheel has none):

```text
anchors r07_wheel: 
anchors r07_cab: edge 2, face 12, hanger 2, roof 10
  face face_0_0_0_-z cell (-2, 3, -7) p (-0.75, 1.75, -3.5) n [0.0, 0.0, -1.0] offset -0.234
  face face_0_1_3_-x cell (-2, 4, -4) p (-1.0, 2.25, -1.75) n [-1.0, 0.0, 0.0] offset 0.12
  face face_0_1_4_+z cell (-2, 4, -3) p (-0.75, 2.25, -1.0) n [0.0, 0.0, 1.0] offset 0.048
  roof roof_0_2_1_+y cell (-2, 5, -6) p (-0.75, 3.0, -2.75) n [0.0, 1.0, 0.0] offset 0.05
  roof roof_0_2_2_+y cell (-2, 5, -5) p (-0.75, 3.0, -2.25) n [0.0, 1.0, 0.0] offset 0.05
  face face_0_2_3_-x cell (-2, 5, -4) p (-1.0, 2.75, -1.75) n [-1.0, 0.0, 0.0] offset 0.12
  roof roof_0_2_3_+y cell (-2, 5, -4) p (-0.75, 3.0, -1.75) n [0.0, 1.0, 0.0] offset 0.05
  face face_1_0_0_-z cell (-1, 3, -7) p (-0.25, 1.75, -3.5) n [0.0, 0.0, -1.0] offset -0.238
  face face_1_1_4_+z cell (-1, 4, -3) p (-0.25, 2.25, -1.0) n [0.0, 0.0, 1.0] offset 0.048
  roof roof_1_2_2_+y cell (-1, 5, -5) p (-0.25, 3.0, -2.25) n [0.0, 1.0, 0.0] offset 0.05
  roof roof_1_2_3_+y cell (-1, 5, -4) p (-0.25, 3.0, -1.75) n [0.0, 1.0, 0.0] offset 0.05
  face face_2_0_0_-z cell (0, 3, -7) p (0.25, 1.75, -3.5) n [0.0, 0.0, -1.0] offset -0.238
  face face_2_1_4_+z cell (0, 4, -3) p (0.25, 2.25, -1.0) n [0.0, 0.0, 1.0] offset 0.048
  roof roof_2_2_2_+y cell (0, 5, -5) p (0.25, 3.0, -2.25) n [0.0, 1.0, 0.0] offset 0.05
  roof roof_2_2_3_+y cell (0, 5, -4) p (0.25, 3.0, -1.75) n [0.0, 1.0, 0.0] offset 0.05
  face face_3_0_0_-z cell (1, 3, -7) p (0.75, 1.75, -3.5) n [0.0, 0.0, -1.0] offset -0.238
  face face_3_1_3_+x cell (1, 4, -4) p (1.0, 2.25, -1.75) n [1.0, 0.0, 0.0] offset 0.12
  face face_3_1_4_+z cell (1, 4, -3) p (0.75, 2.25, -1.0) n [0.0, 0.0, 1.0] offset 0.048
  roof roof_3_2_1_+y cell (1, 5, -6) p (0.75, 3.0, -2.75) n [0.0, 1.0, 0.0] offset 0.05
  roof roof_3_2_2_+y cell (1, 5, -5) p (0.75, 3.0, -2.25) n [0.0, 1.0, 0.0] offset 0.05
  face face_3_2_3_+x cell (1, 5, -4) p (1.0, 2.75, -1.75) n [1.0, 0.0, 0.0] offset 0.12
  roof roof_3_2_3_+y cell (1, 5, -4) p (0.75, 3.0, -1.75) n [0.0, 1.0, 0.0] offset 0.05
  edge edge_0_2_3_-x+y cell (-2, 5, -4) p (-1.0, 3.0, -1.75) n [-0.707107, 0.707107, 0.0] offset 0.12
  edge edge_3_2_3_+x+y cell (1, 5, -4) p (1.0, 3.0, -1.75) n [0.707107, 0.707107, 0.0] offset 0.12
  hanger front_left cell (-2, 3, -5) p (-1.24, 1.715, -2.2) n [-1.0, 0.0, 0.0] offset 0.0
  hanger front_right cell (1, 3, -5) p (1.24, 1.715, -2.2) n [1.0, 0.0, 0.0] offset 0.0
anchors r07_bed: face 20, hanger 4, roof 16
  face face_0_0_0_-x cell (-3, 3, -2) p (-1.5, 1.75, -0.75) n [-1.0, 0.0, 0.0] offset -0.242
  face face_0_0_1_-x cell (-3, 3, -1) p (-1.5, 1.75, -0.25) n [-1.0, 0.0, 0.0] offset -0.242
  face face_0_0_2_-x cell (-3, 3, 0) p (-1.5, 1.75, 0.25) n [-1.0, 0.0, 0.0] offset -0.246
  face face_0_0_3_-x cell (-3, 3, 1) p (-1.5, 1.75, 0.75) n [-1.0, 0.0, 0.0] offset -0.242
  face face_0_0_4_-x cell (-3, 3, 2) p (-1.5, 1.75, 1.25) n [-1.0, 0.0, 0.0] offset -0.242
  face face_0_0_5_-x cell (-3, 3, 3) p (-1.5, 1.75, 1.75) n [-1.0, 0.0, 0.0] offset -0.246
  face face_0_0_6_-x cell (-3, 3, 4) p (-1.5, 1.75, 2.25) n [-1.0, 0.0, 0.0] offset -0.246
  face face_0_0_7_-x cell (-3, 3, 5) p (-1.5, 1.75, 2.75) n [-1.0, 0.0, 0.0] offset -0.242
  roof roof_1_0_0_+y cell (-2, 3, -2) p (-0.75, 2.0, -0.75) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_1_0_2_+y cell (-2, 3, 0) p (-0.75, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_1_0_4_+y cell (-2, 3, 2) p (-0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_1_0_6_+y cell (-2, 3, 4) p (-0.75, 2.0, 2.25) n [0.0, 1.0, 0.0] offset -0.05
  face face_1_0_8_+z cell (-2, 3, 6) p (-0.75, 1.75, 3.5) n [0.0, 0.0, 1.0] offset -0.242
  roof roof_2_0_0_+y cell (-1, 3, -2) p (-0.25, 2.0, -0.75) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_2_0_2_+y cell (-1, 3, 0) p (-0.25, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_2_0_4_+y cell (-1, 3, 2) p (-0.25, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_2_0_6_+y cell (-1, 3, 4) p (-0.25, 2.0, 2.25) n [0.0, 1.0, 0.0] offset -0.05
  face face_2_0_8_+z cell (-1, 3, 6) p (-0.25, 1.75, 3.5) n [0.0, 0.0, 1.0] offset -0.246
  roof roof_3_0_0_+y cell (0, 3, -2) p (0.25, 2.0, -0.75) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_3_0_2_+y cell (0, 3, 0) p (0.25, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_3_0_4_+y cell (0, 3, 2) p (0.25, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_3_0_6_+y cell (0, 3, 4) p (0.25, 2.0, 2.25) n [0.0, 1.0, 0.0] offset -0.05
  face face_3_0_8_+z cell (0, 3, 6) p (0.25, 1.75, 3.5) n [0.0, 0.0, 1.0] offset -0.246
  roof roof_4_0_0_+y cell (1, 3, -2) p (0.75, 2.0, -0.75) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_4_0_2_+y cell (1, 3, 0) p (0.75, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_4_0_4_+y cell (1, 3, 2) p (0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.05
  roof roof_4_0_6_+y cell (1, 3, 4) p (0.75, 2.0, 2.25) n [0.0, 1.0, 0.0] offset -0.05
  face face_4_0_8_+z cell (1, 3, 6) p (0.75, 1.75, 3.5) n [0.0, 0.0, 1.0] offset -0.242
  face face_5_0_0_+x cell (2, 3, -2) p (1.5, 1.75, -0.75) n [1.0, 0.0, 0.0] offset -0.246
  face face_5_0_1_+x cell (2, 3, -1) p (1.5, 1.75, -0.25) n [1.0, 0.0, 0.0] offset -0.242
  face face_5_0_2_+x cell (2, 3, 0) p (1.5, 1.75, 0.25) n [1.0, 0.0, 0.0] offset -0.246
  face face_5_0_3_+x cell (2, 3, 1) p (1.5, 1.75, 0.75) n [1.0, 0.0, 0.0] offset -0.246
  face face_5_0_4_+x cell (2, 3, 2) p (1.5, 1.75, 1.25) n [1.0, 0.0, 0.0] offset -0.242
  face face_5_0_5_+x cell (2, 3, 3) p (1.5, 1.75, 1.75) n [1.0, 0.0, 0.0] offset -0.246
  face face_5_0_6_+x cell (2, 3, 4) p (1.5, 1.75, 2.25) n [1.0, 0.0, 0.0] offset -0.246
  face face_5_0_7_+x cell (2, 3, 5) p (1.5, 1.75, 2.75) n [1.0, 0.0, 0.0] offset -0.242
  hanger middle_left cell (-3, 3, 1) p (-1.254, 1.8, 0.75) n [-1.0, 0.0, 0.0] offset 0.0
  hanger rear_left cell (-3, 3, 4) p (-1.254, 1.8, 2.25) n [-1.0, 0.0, 0.0] offset 0.0
  hanger middle_right cell (2, 3, 1) p (1.254, 1.8, 0.75) n [1.0, 0.0, 0.0] offset 0.004
  hanger rear_right cell (2, 3, 4) p (1.254, 1.8, 2.25) n [1.0, 0.0, 0.0] offset 0.004
anchors r07_chassis: face 8
  face face_0_0_6_-x cell (-3, 1, -1) p (-1.5, 0.75, -0.25) n [-1.0, 0.0, 0.0] offset -0.25
  face face_0_1_6_-x cell (-3, 2, -1) p (-1.5, 1.25, -0.25) n [-1.0, 0.0, 0.0] offset -0.25
  face face_1_1_0_-z cell (-2, 2, -7) p (-0.75, 1.25, -3.5) n [0.0, 0.0, -1.0] offset -0.3
  face face_2_1_0_-z cell (-1, 2, -7) p (-0.25, 1.25, -3.5) n [0.0, 0.0, -1.0] offset -0.3
  face face_3_1_0_-z cell (0, 2, -7) p (0.25, 1.25, -3.5) n [0.0, 0.0, -1.0] offset -0.3
  face face_4_1_0_-z cell (1, 2, -7) p (0.75, 1.25, -3.5) n [0.0, 0.0, -1.0] offset -0.3
  face face_5_0_6_+x cell (2, 1, -1) p (1.5, 0.75, -0.25) n [1.0, 0.0, 0.0] offset -0.25
  face face_5_1_6_+x cell (2, 2, -1) p (1.5, 1.25, -0.25) n [1.0, 0.0, 0.0] offset -0.25
```

- **Roof:** ten roof anchors on the cab's roof cap (seats at y 3.05, p on the
  cell face at 3.0), round the roof port, and sixteen on the deck, in the rows
  between the ports' rows (seats at y 1.95). The deck's port rows have none:
  the ports' markers meet the rays first.
- **Faces:** on the cab, four on its front below the windscreen, four on its
  back and four on its sides behind the doors; on the bed, eight down each
  side rail and four on the rear rail; on the chassis, four on the grille and
  two on each tool box's face behind the side port. Two edge anchors run along
  the cab roof's rear side edges.
- **Hangers:** one on each cab flare's outer face over the front wheel (p at
  |x| 1.24, y 1.715) and one on each bed side rail over each tandem wheel (p at
  |x| 1.254, y 1.8), facing out. Each is outside its wheel's spin cylinder
  (which ends at |x| 1.20) and above the front steering cylinders' top (1.62).
- **Few chassis anchors.** The frame's sides are open, so only the grille and
  the tool boxes give faces; the side ports' markers take the tool boxes'
  middle cells. The tool boxes were deepened and lengthened (y 0.58–1.42,
  z -1.35 to -0.05) so that their rear cells' rays meet them.

### Keep-clear volumes (design space, all cylinders)

| type | id | centre | axis | radius | half length | covers |
|---|---|---|---|---|---|---|
| `r07_wheel` | `spin_travel` | (-0.8485, 0.75, -2.25) | x | 0.86 | 0.3515 | the tyre's spin and ±0.15 m of travel, and the carrier on the wheel's inner side: x -1.20..-0.497, copied to all six placements |
| `r07_chassis` | `steer_front_left` | (-0.75, 0.75, -2.25) | y | 0.831 | 0.87 | the front left tyre's farthest corner from the steering axis at any angle, over y -0.12..1.62 |
| `r07_chassis` | `steer_front_right` | (0.75, 0.75, -2.25) | y | 0.831 | 0.87 | the same on the right |

The layout stores the centres relative to each type's origin cube; the table
gives them in design space. The volumes stand only for R07's locomotion: the
wheels' spin, travel and the front wheels' steering. They are on the wheel
(spin and travel, at every placement) and on the chassis (steering, two
volumes, at the front axle only), so the middle and rear wheels have no
steering volume, and nothing on them suggests steering: their links, drive
shafts and boots end on the carrier, the round drum on the wheel's inner face,
as R03's do.

- **Steering.** The game steers a front wheel by up to 34° round the vertical
  axis through its footprint centre, x ±0.75, z -2.25. The hub is 0.19 m
  outboard of it, so the tyre's farthest corner is hypot(0.19 + 0.23, 0.70) =
  0.816 m from the axis; the cylinder adds 0.015 m. Fix round 1 of Task 2 set
  the pattern the linkage follows here; the motion check below finds every
  vertex of every moving wheel inside these volumes at every pose.

## Step 1: the preview

```text
> blender -b --factory-startup -P ../art/r07/build_r07.py -- --preview=<scratch>/r07/preview
rendered <scratch>/r07/preview/r07-front_left.png
rendered <scratch>/r07/preview/r07-rear_right.png
rendered <scratch>/r07/preview/r07-side.png
rendered <scratch>/r07/preview/r07-front.png
```

I ran the preview after each change of shape and looked at the four views;
the changes they and the checks led to are under "Findings on the way".

## Step 2: build and verify

```text
> blender -b --factory-startup -P ../art/r07/build_r07.py
removed r07_bed.glb of an earlier run
removed r07_cab.glb of an earlier run
removed r07_chassis.glb of an earlier run
removed r07_wheel.glb of an earlier run
r07_wheel: 5 cubes, placements: 6
r07_cab: 60 cubes, placements: 1
r07_bed: 54 cubes, placements: 1
r07_chassis: 88 cubes, placements: 1
r07_wheel: 5 pieces for 5 cubes, 9324 triangles, 0 triangles dropped
r07_cab: 60 pieces for 60 cubes, 9778 triangles, 0 triangles dropped
r07_bed: 54 pieces for 54 cubes, 14746 triangles, 0 triangles dropped
r07_chassis: 88 pieces for 88 cubes, 24376 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r07\r07_layout.json
saved ...\projects\scrap-arena\art\r07\r07.blend
r07_wheel: {'cubes': 5, 'pieces': 5, 'triangles': 9324, 'dropped_triangles': 0}
r07_cab: {'cubes': 60, 'pieces': 60, 'triangles': 9778, 'dropped_triangles': 0}
r07_bed: {'cubes': 54, 'pieces': 54, 'triangles': 14746, 'dropped_triangles': 0}
r07_chassis: {'cubes': 88, 'pieces': 88, 'triangles': 24376, 'dropped_triangles': 0}
```

Exit code 0 (Blender's glTF `INFO` lines left out). No anchor was left out
for a keep-clear volume (the pipeline prints those, and printed none). The
script deletes every glb in `game/data/models/r07/` before `finish`, as R03's
does. Running the build again gives byte-identical glbs and layout.

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r07/r07_layout.json ../art/r07/r07.blend
Warning: Library file, loading empty scene
PASS r07_wheel: r07_wheel.glb has one piece per cube (cubes: 5)
PASS r07_cab: r07_cab.glb has one piece per cube (cubes: 60)
PASS r07_bed: r07_bed.glb has one piece per cube (cubes: 54)
PASS r07_chassis: r07_chassis.glb has one piece per cube (cubes: 88)
PASS cubes: no cube belongs to two types (cubes placed: 232)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, -3) facing (0, 0, -1), on the core cells
PASS r07_wheel: 0 of the 9324 triangles cut are dropped (0.00%, limit 1%)
PASS r07_cab: 0 of the 9778 triangles cut are dropped (0.00%, limit 1%)
PASS r07_bed: 0 of the 14746 triangles cut are dropped (0.00%, limit 1%)
PASS r07_chassis: 0 of the 24376 triangles cut are dropped (0.00%, limit 1%)
PASS port r07_cab/roof: 0.000 m from a solid surface of r07_cab (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_chassis/front: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/left: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/right: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/rear: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS r07_wheel: no anchors to measure
PASS r07_cab: 26 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_bed: 40 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_chassis: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 8)
PASS triangles: the base is drawn with 104844 triangles (budget 120000)
verify r07: PASS
```

Exit code 0.

### Checks of my own

`<scratch>/r07/check_r07.py` is Task 2's `check_r03.py` adapted to R07, with
two sections added. It checks on the saved .blend and layout:

- for each port and hanger, that `cell` is a cube of its type, that `p` lies
  across that cube's face along `n` and within 0.5 m of it, that the cell
  beyond `n` is free, that the solid surface under `p` faces `n` (a ray from
  `p + 0.05 n` back along `-n`, normal · n > 0.99), and that a ray out from
  `p` along `n` meets no solid part of the base for 0.3 m;
- that every placement links to the core through shared cube faces;
- that the models folder holds exactly the four glbs;
- the size, the anchors by kind, the centre of mass with equal cube masses and
  which wheels steer by it;
- the parts whose faces' centres lie outside their type's cubes, with the
  cells they reach and those cells' owners (for Task 4b).

```text
> blender -b --factory-startup -P <scratch>/r07/check_r07.py -- ../art/r07/r07_layout.json ../art/r07/r07.blend data/models/r07
Warning: Library file, loading empty scene
PASS port r07_cab/roof: cell (0, 5, -6) is r07_cab, p (0.0, 3.05, -2.75) within the face across: True, offset from the grid face +0.050 m, cell beyond n (0, 6, -6) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_cab.port_roof_ring
PASS hanger r07_cab/front_left: cell (-2, 3, -5) is r07_cab, p (-1.24, 1.715, -2.2) within the face across: True, offset from the grid face +0.240 m, cell beyond n (-3, 3, -5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r07_cab/front_right: cell (1, 3, -5) is r07_cab, p (1.24, 1.715, -2.2) within the face across: True, offset from the grid face +0.240 m, cell beyond n (2, 3, -5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS port r07_bed/deck_left_1: cell (-2, 3, -1) is r07_bed, p (-0.75, 1.95, -0.25) within the face across: True, offset from the grid face -0.050 m, cell beyond n (-2, 4, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_left_1_ring
PASS port r07_bed/deck_left_2: cell (-2, 3, 1) is r07_bed, p (-0.75, 1.95, 0.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (-2, 4, 1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_left_2_ring
PASS port r07_bed/deck_left_3: cell (-2, 3, 3) is r07_bed, p (-0.75, 1.95, 1.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (-2, 4, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_left_3_ring
PASS port r07_bed/deck_left_4: cell (-2, 3, 5) is r07_bed, p (-0.75, 1.95, 2.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (-2, 4, 5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_left_4_ring
PASS port r07_bed/deck_centre_1: cell (0, 3, -1) is r07_bed, p (0.0, 1.95, -0.25) within the face across: True, offset from the grid face -0.050 m, cell beyond n (0, 4, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_centre_1_ring
PASS port r07_bed/deck_centre_2: cell (0, 3, 1) is r07_bed, p (0.0, 1.95, 0.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (0, 4, 1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_centre_2_ring
PASS port r07_bed/deck_centre_3: cell (0, 3, 3) is r07_bed, p (0.0, 1.95, 1.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (0, 4, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_centre_3_ring
PASS port r07_bed/deck_centre_4: cell (0, 3, 5) is r07_bed, p (0.0, 1.95, 2.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (0, 4, 5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_centre_4_ring
PASS port r07_bed/deck_right_1: cell (1, 3, -1) is r07_bed, p (0.75, 1.95, -0.25) within the face across: True, offset from the grid face -0.050 m, cell beyond n (1, 4, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_right_1_ring
PASS port r07_bed/deck_right_2: cell (1, 3, 1) is r07_bed, p (0.75, 1.95, 0.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (1, 4, 1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_right_2_ring
PASS port r07_bed/deck_right_3: cell (1, 3, 3) is r07_bed, p (0.75, 1.95, 1.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (1, 4, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_right_3_ring
PASS port r07_bed/deck_right_4: cell (1, 3, 5) is r07_bed, p (0.75, 1.95, 2.75) within the face across: True, offset from the grid face -0.050 m, cell beyond n (1, 4, 5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_bed.port_deck_right_4_ring
PASS hanger r07_bed/middle_left: cell (-3, 3, 1) is r07_bed, p (-1.254, 1.8, 0.75) within the face across: True, offset from the grid face -0.246 m, cell beyond n (-4, 3, 1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r07_bed/rear_left: cell (-3, 3, 4) is r07_bed, p (-1.254, 1.8, 2.25) within the face across: True, offset from the grid face -0.246 m, cell beyond n (-4, 3, 4) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r07_bed/middle_right: cell (2, 3, 1) is r07_bed, p (1.254, 1.8, 0.75) within the face across: True, offset from the grid face -0.246 m, cell beyond n (3, 3, 1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r07_bed/rear_right: cell (2, 3, 4) is r07_bed, p (1.254, 1.8, 2.25) within the face across: True, offset from the grid face -0.246 m, cell beyond n (3, 3, 4) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS port r07_chassis/front: cell (0, 1, -7) is r07_chassis, p (0.0, 0.81, -3.47) within the face across: True, offset from the grid face -0.030 m, cell beyond n (0, 1, -8) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_chassis.port_front_ring
PASS port r07_chassis/left: cell (-3, 1, -2) is r07_chassis, p (-1.25, 0.95, -0.75) within the face across: True, offset from the grid face -0.250 m, cell beyond n (-4, 1, -2) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_chassis.port_left_ring
PASS port r07_chassis/right: cell (2, 1, -2) is r07_chassis, p (1.25, 0.95, -0.75) within the face across: True, offset from the grid face -0.250 m, cell beyond n (3, 1, -2) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_chassis.port_right_ring
PASS port r07_chassis/rear: cell (0, 1, 6) is r07_chassis, p (0.0, 0.81, 3.37) within the face across: True, offset from the grid face -0.130 m, cell beyond n (0, 1, 7) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r07_chassis.port_rear_ring
PASS link r07_wheel@(-2, 0, -6): shares a face with ['r07_cab@(-2, 3, -7)', 'r07_chassis@(-3, 1, -7)']
PASS link r07_wheel@(-2, 0, 0): shares a face with ['r07_bed@(-3, 3, -2)', 'r07_chassis@(-3, 1, -7)', 'r07_wheel@(-2, 0, 3)']
PASS link r07_wheel@(-2, 0, 3): shares a face with ['r07_bed@(-3, 3, -2)', 'r07_chassis@(-3, 1, -7)', 'r07_wheel@(-2, 0, 0)']
PASS link r07_wheel@(1, 0, -4): shares a face with ['r07_cab@(-2, 3, -7)', 'r07_chassis@(-3, 1, -7)']
PASS link r07_wheel@(1, 0, 2): shares a face with ['r07_bed@(-3, 3, -2)', 'r07_chassis@(-3, 1, -7)', 'r07_wheel@(1, 0, 5)']
PASS link r07_wheel@(1, 0, 5): shares a face with ['r07_bed@(-3, 3, -2)', 'r07_chassis@(-3, 1, -7)', 'r07_wheel@(1, 0, 2)']
PASS link r07_chassis@(-3, 1, -7): shares a face with ['core@(-1, 1, -3)', 'r07_bed@(-3, 3, -2)', 'r07_cab@(-2, 3, -7)', 'r07_wheel@(-2, 0, -6)', 'r07_wheel@(-2, 0, 0)', 'r07_wheel@(-2, 0, 3)', 'r07_wheel@(1, 0, -4)', 'r07_wheel@(1, 0, 2)', 'r07_wheel@(1, 0, 5)']
PASS link r07_cab@(-2, 3, -7): shares a face with ['core@(-1, 1, -3)', 'r07_bed@(-3, 3, -2)', 'r07_chassis@(-3, 1, -7)', 'r07_wheel@(-2, 0, -6)', 'r07_wheel@(1, 0, -4)']
PASS link r07_bed@(-3, 3, -2): shares a face with ['core@(-1, 1, -3)', 'r07_cab@(-2, 3, -7)', 'r07_chassis@(-3, 1, -7)', 'r07_wheel@(-2, 0, 0)', 'r07_wheel@(-2, 0, 3)', 'r07_wheel@(1, 0, 2)', 'r07_wheel@(1, 0, 5)']
PASS link core@(-1, 1, -3): shares a face with ['r07_bed@(-3, 3, -2)', 'r07_cab@(-2, 3, -7)', 'r07_chassis@(-3, 1, -7)']
size with the port markers: x -1.330..1.330 (2.660 m wide), y 0.050..3.303 (3.253 m high), z -3.506..3.406 (6.912 m long)
size without the port markers: x -1.330..1.330 (2.660 m wide), y 0.050..3.303 (3.253 m high), z -3.495..3.382 (6.877 m long)
(the anchor lists, shown under "Skin")
PASS glbs in r07: ['r07_bed.glb', 'r07_cab.glb', 'r07_chassis.glb', 'r07_wheel.glb'], expected ['r07_bed.glb', 'r07_cab.glb', 'r07_chassis.glb', 'r07_wheel.glb']
centre of mass without the core: z -0.302 m over 232 cubes
centre of mass with the core: z -0.325 m over 240 cubes
wheel at (-2, 0, -6) facing (0, 0, -1): footprint centre (-0.75, 0.75, -2.25), +1.948 m ahead of the centre of mass: steers
wheel at (-2, 0, 0) facing (0, 0, -1): footprint centre (-0.75, 0.75, +0.75), -1.052 m ahead of the centre of mass: does not steer
wheel at (-2, 0, 3) facing (0, 0, -1): footprint centre (-0.75, 0.75, +2.25), -2.552 m ahead of the centre of mass: does not steer
wheel at (1, 0, -4) facing (0, 0, 1): footprint centre (+0.75, 0.75, -2.25), +1.948 m ahead of the centre of mass: steers
wheel at (1, 0, 2) facing (0, 0, 1): footprint centre (+0.75, 0.75, +0.75), -1.052 m ahead of the centre of mass: does not steer
wheel at (1, 0, 5) facing (0, 0, 1): footprint centre (+0.75, 0.75, +2.25), -2.552 m ahead of the centre of mass: does not steer
outside r07_wheel.bead_ring: 8 cells, owned by ['free']: [(-3, 0, -6), (-3, 0, -5), (-3, 0, -4), (-3, 1, -6), (-3, 1, -4), (-3, 2, -6)] ...
outside r07_wheel.bead_ring_bolts: 8 cells, owned by ['free']: [(-3, 0, -6), (-3, 0, -5), (-3, 0, -4), (-3, 1, -6), (-3, 1, -4), (-3, 2, -6)] ...
outside r07_wheel.cap: 1 cells, owned by ['free']: [(-3, 1, -5)]
outside r07_wheel.cap_nut: 1 cells, owned by ['free']: [(-3, 1, -5)]
outside r07_wheel.dish: 9 cells, owned by ['free']: [(-3, 0, -6), (-3, 0, -5), (-3, 0, -4), (-3, 1, -6), (-3, 1, -5), (-3, 1, -4)] ...
outside r07_wheel.dish_ribs: 5 cells, owned by ['free']: [(-3, 0, -5), (-3, 1, -6), (-3, 1, -5), (-3, 1, -4), (-3, 2, -5)]
outside r07_wheel.hub: 1 cells, owned by ['free']: [(-3, 1, -5)]
outside r07_wheel.hub_barrel: 1 cells, owned by ['free']: [(-3, 1, -5)]
outside r07_wheel.lug_nuts: 1 cells, owned by ['free']: [(-3, 1, -5)]
outside r07_wheel.rim_barrel: 12 cells, owned by ['free']: [(-3, 0, -6), (-3, 0, -5), (-3, 0, -4), (-3, 1, -6), (-3, 1, -4), (-3, 2, -6)] ...
outside r07_wheel.tread: 12 cells, owned by ['free']: [(-3, 0, -6), (-3, 0, -5), (-3, 0, -4), (-3, 1, -6), (-3, 1, -4), (-3, 2, -6)] ...
outside r07_wheel.tyre: 12 cells, owned by ['free']: [(-3, 0, -6), (-3, 0, -5), (-3, 0, -4), (-3, 1, -6), (-3, 1, -4), (-3, 2, -6)] ...
outside r07_wheel.valve: 1 cells, owned by ['free']: [(-3, 1, -4)]
outside r07_cab.air_intake: 3 cells, owned by ['free']: [(-3, 3, -3), (-3, 4, -3), (-3, 6, -3)]
outside r07_cab.air_intake_cap: 2 cells, owned by ['free']: [(-3, 6, -3), (-2, 6, -3)]
outside r07_cab.body: 18 cells, owned by ['free']: [(-3, 3, -7), (-3, 3, -5), (-3, 3, -3), (-3, 4, -6), (-3, 4, -3), (-3, 5, -7)] ...
outside r07_cab.door_handles: 2 cells, owned by ['free']: [(-3, 4, -5), (2, 4, -5)]
outside r07_cab.door_lines: 12 cells, owned by ['free']: [(-3, 3, -7), (-3, 3, -5), (-3, 4, -7), (-3, 4, -5), (-3, 5, -7), (-3, 5, -5)] ...
outside r07_cab.door_numbers: 8 cells, owned by ['free']: [(-3, 3, -6), (-3, 3, -5), (-3, 4, -6), (-3, 4, -5), (2, 3, -6), (2, 3, -5)] ...
outside r07_cab.door_panels: 6 cells, owned by ['free']: [(-3, 3, -6), (-3, 3, -5), (-3, 4, -6), (2, 3, -6), (2, 3, -5), (2, 4, -6)]
outside r07_cab.exhaust_stack: 4 cells, owned by ['free']: [(1, 6, -3), (2, 3, -3), (2, 4, -3), (2, 6, -3)]
outside r07_cab.fender_flare_bolts: 4 cells, owned by ['free']: [(-3, 3, -6), (-3, 3, -4), (2, 3, -6), (2, 3, -4)]
outside r07_cab.fender_flares: 10 cells, owned by ['free']: [(-3, 3, -7), (-3, 3, -6), (-3, 3, -5), (-3, 3, -4), (-3, 3, -3), (2, 3, -7)] ...
outside r07_cab.grab_handles: 6 cells, owned by ['free']: [(-3, 3, -4), (-3, 4, -4), (-3, 5, -4), (2, 3, -4), (2, 4, -4), (2, 5, -4)]
outside r07_cab.heat_shield: 2 cells, owned by ['free']: [(2, 4, -3), (2, 5, -3)]
outside r07_cab.indicators: 2 cells, owned by ['free']: [(-3, 3, -7), (2, 3, -7)]
outside r07_cab.mirror_arms: 4 cells, owned by ['free']: [(-3, 5, -7), (-3, 5, -6), (2, 5, -7), (2, 5, -6)]
outside r07_cab.mirror_heads: 4 cells, owned by ['free']: [(-3, 4, -7), (-3, 5, -7), (2, 4, -7), (2, 5, -7)]
outside r07_cab.port_roof_bolts: 2 cells, owned by ['free']: [(-1, 6, -6), (0, 6, -6)]
outside r07_cab.port_roof_cross: 2 cells, owned by ['free']: [(-1, 6, -6), (0, 6, -6)]
outside r07_cab.port_roof_hub: 2 cells, owned by ['free']: [(-1, 6, -6), (0, 6, -6)]
outside r07_cab.port_roof_plate: 2 cells, owned by ['free']: [(-1, 6, -6), (0, 6, -6)]
outside r07_cab.port_roof_ring: 2 cells, owned by ['free']: [(-1, 6, -6), (0, 6, -6)]
outside r07_cab.roof_bolts: 6 cells, owned by ['free']: [(-3, 6, -6), (-3, 6, -5), (-3, 6, -3), (2, 6, -6), (2, 6, -5), (2, 6, -3)]
outside r07_cab.roof_cap: 15 cells, owned by ['free']: [(-3, 5, -7), (-3, 5, -5), (-3, 5, -3), (-3, 6, -7), (-3, 6, -5), (-3, 6, -3)] ...
outside r07_cab.roof_lamps: 2 cells, owned by ['free']: [(-1, 6, -7), (0, 6, -7)]
outside r07_cab.side_windows: 6 cells, owned by ['free']: [(-3, 4, -6), (-3, 5, -6), (-3, 5, -5), (2, 4, -6), (2, 5, -6), (2, 5, -5)]
outside r07_cab.stack_brackets: 6 cells, owned by ['free']: [(-3, 3, -3), (-3, 4, -3), (-3, 5, -3), (2, 3, -3), (2, 4, -3), (2, 5, -3)]
outside r07_cab.window_frames: 8 cells, owned by ['free']: [(-3, 4, -6), (-3, 4, -5), (-3, 5, -6), (-3, 5, -5), (2, 4, -6), (2, 4, -5)] ...
outside r07_bed.headboard: 6 cells, owned by ['free']: [(-3, 4, -2), (-3, 5, -2), (0, 4, -2), (0, 5, -2), (2, 4, -2), (2, 5, -2)]
outside r07_bed.headboard_ribs: 3 cells, owned by ['free']: [(-3, 4, -2), (0, 4, -2), (2, 4, -2)]
outside r07_chassis.bulkheads: 4 cells, owned by ['free']: [(-1, 0, -4), (-1, 0, -1), (0, 0, -4), (0, 0, -1)]
outside r07_chassis.core_ring: 2 cells, owned by ['free']: [(-2, 2, -4), (1, 2, -4)]
outside r07_chassis.core_skid_plate: 6 cells, owned by ['free']: [(-1, 0, -4), (-1, 0, -2), (-1, 0, -1), (0, 0, -4), (0, 0, -2), (0, 0, -1)]
outside r07_chassis.mud_flaps: 2 cells, owned by ['free']: [(-2, 0, 6), (1, 0, 6)]
outside r07_chassis.port_front_cross: 2 cells, owned by ['free']: [(-1, 1, -8), (0, 1, -8)]
```

Exit code 0, no `FAIL`. The only thing a ray out of a port meets is that
port's own marker ring, which is not solid. Every port's normal is on an axis
and points out of a solid seat; every port's and hanger's `cell` is its type's
cube. The link check looks at shared faces only; the game's `is_face_open`
also reads each type's blocked faces, which the R07 types do not have yet
(they have no `.tres`).

**Cut and occupancy.** The cut drops no triangle of any type, so no part of
another type lies in a wheel's cubes (the cut drops geometry it finds in
another type's cubes). The cab's flares are outboard of the front wheels'
cubes (|x| 1.10–1.24, the cubes end at |x| 1.0) and the cab's body starts at
y 1.505, above them; the bed's rails are above the tandem's. Every part listed
above as outside its type's cubes reaches only free cells. Those are what
Task 4b's occupancy shapes need to cover:

- the wheel's outer half (tyre, tread, rim, hub and its nuts and cap) in the
  free cells x -3 outboard of the wheel's cubes;
- the cab's sides, flares, windows, doors, mirrors and grab handles in the
  free cells x -3 and 2 beside its cubes, its roof cap, roof bolts, lamps and
  roof port above y 3.0 in the cells y 6, and its exhaust stack and air intake
  behind and above it;
- the bed's headboard above the deck, in the cells y 4 and 5 at z -2;
- the chassis's bulkheads and skid plate under the core bay in the cells y 0,
  the core ring's corners a few millimetres into the cells (-2, 2, -4) and
  (1, 2, -4), the front wheels' unclaimed corner cells, the mud flaps in the
  cells y 0 at z 6, and the
  front port's marker in the cells z -8.

### The suspension under the game's wheel motion

`<scratch>/r07/linkage_motion_r07.py` is R03's `linkage_motion.py` (Task 2,
fix round 1) adapted to R07's six placements. The game's `wheel_motion.gd`
moves every `r07_wheel` part of each placement by T(0, rise, 0) · steer · roll:
steer turns it about the vertical axis through the wheel's footprint centre,
only for the wheels ahead of the centre of mass; rise is up to ±0.15 m; roll
spins it about its own axis. The chassis, cab and bed stay still. For each
placement (front: steer {-34, 0, +34}° by rise {-0.15, 0, +0.15} m; middle and
rear: rise only) it measures:

- **Ends:** for every fixed linkage end (the outer cap of each wishbone tube,
  tie rod, tandem link, drive shaft and boot), the gap from its centre to the
  moving wheel parts (0 inside a closed one), and the worst gap from the
  farthest point of its cap;
- **Tyre:** whether any fixed linkage part enters the moving tyre (tyre and
  tread), and the least distance between them;
- **Crossings:** every fixed part whose surface crosses a moving wheel part's
  surface;
- **Coverage:** every moving wheel vertex outside the base's keep-clear
  volumes;
- **Clearance:** the least distance from the moving tyre to each fixed part
  within 0.25 m, over steer {-34, -17, 0, +17, +34}° (front) by rise
  {-0.15, 0, +0.15} m, and any fixed part whose surface crosses the tyre. This
  is the fenders' and arches' clearance over the full steer and travel range.

```text
> blender -b --factory-startup -P <scratch>/r07/linkage_motion_r07.py -- ../art/r07/r07_layout.json ../art/r07/r07.blend
Warning: Library file, loading empty scene
centre of mass z, equal cube masses: -0.302 m without the core (232 cubes), -0.325 m with it (240 cubes)
end gaps (m), per wheel and pose:
  front left steer -34 rise -0.15: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.012 steering@(0.75,-0.09) 0.015
  front left steer -34 rise +0.00: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.000
  front left steer -34 rise +0.15: front_arms@(0.68,+0.00) 0.012 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.015
  front left steer +0 rise -0.15: front_arms@(0.68,+0.00) 0.007 front_arms@(0.82,+0.00) 0.007 steering@(0.75,-0.09) 0.007
  front left steer +0 rise +0.00: front_arms@(0.68,+0.00) 0.007 front_arms@(0.82,+0.00) 0.007 steering@(0.75,-0.09) 0.007
  front left steer +0 rise +0.15: front_arms@(0.68,+0.00) 0.007 front_arms@(0.82,+0.00) 0.007 steering@(0.75,-0.09) 0.007
  front left steer +34 rise -0.15: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.012 steering@(0.75,-0.09) 0.014
  front left steer +34 rise +0.00: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.014
  front left steer +34 rise +0.15: front_arms@(0.68,+0.00) 0.012 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.014
  middle left steer +0 rise -0.15: middle_links@(0.67,+0.00) 0.007 middle_links@(0.83,+0.00) 0.012 middle_drive_shafts@(0.75,+0.00) 0.007 middle_shaft_boots@(0.75,+0.00) 0.007
  middle left steer +0 rise +0.00: middle_links@(0.67,+0.00) 0.007 middle_links@(0.83,+0.00) 0.007 middle_drive_shafts@(0.75,+0.00) 0.011 middle_shaft_boots@(0.75,+0.00) 0.011
  middle left steer +0 rise +0.15: middle_links@(0.67,+0.00) 0.012 middle_links@(0.83,+0.00) 0.007 middle_drive_shafts@(0.75,+0.00) 0.007 middle_shaft_boots@(0.75,+0.00) 0.007
  rear left steer +0 rise -0.15: rear_links@(0.67,+0.00) 0.007 rear_links@(0.83,+0.00) 0.012 rear_drive_shafts@(0.75,+0.00) 0.007 rear_shaft_boots@(0.75,+0.00) 0.007
  rear left steer +0 rise +0.00: rear_links@(0.67,+0.00) 0.007 rear_links@(0.83,+0.00) 0.007 rear_drive_shafts@(0.75,+0.00) 0.011 rear_shaft_boots@(0.75,+0.00) 0.011
  rear left steer +0 rise +0.15: rear_links@(0.67,+0.00) 0.012 rear_links@(0.83,+0.00) 0.007 rear_drive_shafts@(0.75,+0.00) 0.007 rear_shaft_boots@(0.75,+0.00) 0.007
  front right steer -34 rise -0.15: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.012 steering@(0.75,-0.09) 0.014
  front right steer -34 rise +0.00: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.014
  front right steer -34 rise +0.15: front_arms@(0.68,+0.00) 0.012 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.014
  front right steer +0 rise -0.15: front_arms@(0.68,+0.00) 0.007 front_arms@(0.82,+0.00) 0.007 steering@(0.75,-0.09) 0.007
  front right steer +0 rise +0.00: front_arms@(0.68,+0.00) 0.007 front_arms@(0.82,+0.00) 0.007 steering@(0.75,-0.09) 0.007
  front right steer +0 rise +0.15: front_arms@(0.68,+0.00) 0.007 front_arms@(0.82,+0.00) 0.007 steering@(0.75,-0.09) 0.007
  front right steer +34 rise -0.15: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.012 steering@(0.75,-0.09) 0.015
  front right steer +34 rise +0.00: front_arms@(0.68,+0.00) 0.000 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.000
  front right steer +34 rise +0.15: front_arms@(0.68,+0.00) 0.012 front_arms@(0.82,+0.00) 0.000 steering@(0.75,-0.09) 0.015
  middle right steer +0 rise -0.15: middle_links@(0.83,+0.00) 0.012 middle_links@(0.67,+0.00) 0.007 middle_drive_shafts@(0.75,+0.00) 0.007 middle_shaft_boots@(0.75,+0.00) 0.007
  middle right steer +0 rise +0.00: middle_links@(0.83,+0.00) 0.007 middle_links@(0.67,+0.00) 0.007 middle_drive_shafts@(0.75,+0.00) 0.011 middle_shaft_boots@(0.75,+0.00) 0.011
  middle right steer +0 rise +0.15: middle_links@(0.83,+0.00) 0.007 middle_links@(0.67,+0.00) 0.012 middle_drive_shafts@(0.75,+0.00) 0.007 middle_shaft_boots@(0.75,+0.00) 0.007
  rear right steer +0 rise -0.15: rear_links@(0.83,+0.00) 0.012 rear_links@(0.67,+0.00) 0.007 rear_drive_shafts@(0.75,+0.00) 0.007 rear_shaft_boots@(0.75,+0.00) 0.007
  rear right steer +0 rise +0.00: rear_links@(0.83,+0.00) 0.007 rear_links@(0.67,+0.00) 0.007 rear_drive_shafts@(0.75,+0.00) 0.011 rear_shaft_boots@(0.75,+0.00) 0.011
  rear right steer +0 rise +0.15: rear_links@(0.83,+0.00) 0.007 rear_links@(0.67,+0.00) 0.012 rear_drive_shafts@(0.75,+0.00) 0.007 rear_shaft_boots@(0.75,+0.00) 0.007
linkage ends checked: 22 (tube ends hidden in a housing, left out: 18); worst gap 0.015 m at ('front right', 34.0, -0.15, 'steering', (0.495, 0.75, -2.34)) (limit 0.03)
worst rim gap (the farthest point of an end's cap from the moving parts): 0.041 m at ('front right', -34.0, 0.15, 'front_arms')
fixed linkage entering the tyre: none
least distance between fixed linkage and the tyre: 0.179 m at ('front left', -34.0, 0.15, 'steering')
fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
  front_arms x carrier: 12 poses, e.g. ['front left -34/-0.15', 'front left -34/+0.00', 'front left -34/+0.15']
  steering x carrier: 6 poses, e.g. ['front left -34/-0.15', 'front left -34/+0.00', 'front left -34/+0.15']
moving wheel vertices outside the keep-clear volumes: 0
least clearance from the moving tyre to each fixed part within 0.25 m (part: metres, pose):
  front left: bulkheads 0.048 (+34/-0.15), body 0.050 (-34/+0.15), fender_flares 0.051 (+0/+0.15), bulkhead_stiffeners 0.055 (+34/-0.15), core_skid_plate 0.059 (+34/-0.15), core_ring 0.085 (+34/+0.15), rails 0.090 (-34/+0.15), front_bumper 0.114 (-34/+0.00), tool_boxes 0.114 (+34/-0.15), door_panels 0.122 (+0/+0.15), door_lines 0.123 (+17/+0.15), grille 0.143 (-34/+0.15), front_bumper_brackets 0.171 (-34/+0.15), rail_bolts 0.172 (+34/+0.15), grille_bars 0.173 (-34/+0.15), steering 0.179 (-34/+0.15), front_suspension_brackets 0.193 (+34/+0.00), front_arms 0.210 (+34/-0.15), door_numbers 0.213 (-17/+0.15), cross_members 0.237 (-34/+0.15), front_springs 0.248 (-34/-0.15)
  middle left: side_rails 0.031 (+0/+0.15), rail_panels 0.091 (+0/+0.15), rail_stripes 0.097 (+0/+0.15), tool_boxes 0.100 (+0/-0.15), cross_members 0.122 (+0/+0.15), tool_box_lid_lines 0.250 (+0/+0.15)
  rear left: side_rails 0.031 (+0/+0.15), rail_panels 0.091 (+0/+0.15), rail_stripes 0.094 (+0/+0.15), mud_flaps 0.120 (+0/-0.15), cross_members 0.122 (+0/+0.15), rear_bumper 0.200 (+0/-0.15), mud_flap_bar 0.239 (+0/+0.15)
  front right: bulkheads 0.048 (-34/-0.15), body 0.050 (-34/+0.15), fender_flares 0.051 (+0/+0.15), bulkhead_stiffeners 0.055 (-34/-0.15), core_skid_plate 0.061 (-34/-0.15), core_ring 0.087 (-34/+0.15), rails 0.090 (-34/+0.15), tool_boxes 0.114 (-34/+0.00), front_bumper 0.114 (+34/-0.15), door_lines 0.118 (-17/+0.15), door_panels 0.122 (+0/+0.15), grille 0.137 (+34/+0.15), rail_bolts 0.156 (+34/+0.15), front_bumper_brackets 0.168 (+34/+0.15), steering 0.179 (+34/-0.15), grille_bars 0.179 (+34/+0.15), front_suspension_brackets 0.193 (+34/+0.00), front_arms 0.210 (+34/-0.15), door_numbers 0.217 (+17/+0.15), front_springs 0.247 (-34/-0.15)
  middle right: side_rails 0.031 (+0/+0.15), rail_panels 0.091 (+0/+0.15), rail_stripes 0.094 (+0/+0.15), tool_boxes 0.100 (+0/-0.15), cross_members 0.122 (+0/+0.15), tool_box_lid_lines 0.244 (+0/+0.15)
  rear right: side_rails 0.031 (+0/+0.15), rail_panels 0.091 (+0/+0.15), rail_stripes 0.094 (+0/+0.15), mud_flaps 0.120 (+0/-0.15), cross_members 0.122 (+0/+0.15), rear_bumper 0.200 (+0/-0.15), mud_flap_bar 0.239 (+0/+0.15)
fixed parts whose surface crosses the moving tyre: none
linkage motion: PASS
```

Exit code 0. Every fixed linkage end is within 0.015 m of the moving wheel
parts, centre to centre (limit 0.03 m); the worst rim gap is 0.041 m, the far
edge of a wishbone's cap at full lock and full bump. The crossings are the
wishbones' and tie rods' ball joints meeting the carrier's face at full lock,
the joints the links end on. No fixed part enters the tyre at any pose, and
every moving vertex is inside a keep-clear volume.

The least tyre clearances are 0.048 m at the front, to the core bay's
bulkheads at full lock and full droop, and 0.050–0.051 m to the cab's body
and flares; 0.031 m over the tandem, from the tyre's outer shoulder at full
bump to the bed's side rail. These pass, and are the tightest places on
R07.

### Which parts touch

The look of the first renders missed two floating parts (see "Findings on the
way"), so `<scratch>/r07/contact_r07.py` checks contact on the saved .blend,
at the design placement: within each module every part must be connected to
the others through parts within 0.005 m of each other, and the whole base
through parts within 0.010 m, which lets modules meet across the gaps their
cells leave between them. It lists those gaps as seams.

```text
> blender -b --factory-startup -P <scratch>/r07/contact_r07.py -- ../art/r07/r07.blend
Warning: Library file, loading empty scene
parts 194
PASS r07_bed: its 71 parts are connected within 0.005 m
PASS r07_cab: its 32 parts are connected within 0.005 m
PASS r07_chassis: its 75 parts are connected within 0.005 m
PASS r07_wheel: its 16 parts are connected within 0.005 m
PASS base: all 194 parts are connected within 0.01 m
seam r07_bed.sub_frame - r07_chassis.rails 0.0060 m
seam r07_cab.mounts - r07_chassis.rails 0.0060 m
seam r07_chassis.front_arms - r07_wheel.carrier 0.0070 m
seam r07_chassis.steering - r07_wheel.carrier 0.0070 m
seam r07_cab.body - r07_chassis.rails 0.0080 m
seam r07_cab.body - r07_chassis.grille 0.0100 m
contact r07: PASS
```

Exit code 0. The cab's mounts and the bed's sub-frame stand 0.006 m above the
rails: the rails top out at y 1.497 and the cab and bed start at 1.503, so
each module's geometry stays in its own cells and the cut drops nothing. The
carrier's 0.007 m to the links is the ball joints' gap the motion check
measures.

### R03 after the helpers' move

The helpers went from `build_r03.py` to `modelling.py` unchanged. R03's build,
run again on the new code, gives the same glbs and layout, byte for byte, as
before the move:

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py
removed r03_cage.glb of an earlier run
removed r03_chassis.glb of an earlier run
removed r03_engine.glb of an earlier run
removed r03_wheel.glb of an earlier run
r03_wheel: 4 cubes, placements: 4
r03_cage: 20 cubes, placements: 1
r03_engine: 20 cubes, placements: 1
r03_chassis: 28 cubes, placements: 1
r03_wheel: 4 pieces for 4 cubes, 8282 triangles, 0 triangles dropped
r03_cage: 20 pieces for 20 cubes, 6990 triangles, 0 triangles dropped
r03_engine: 20 pieces for 20 cubes, 21902 triangles, 0 triangles dropped
r03_chassis: 28 pieces for 28 cubes, 18950 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r03\r03_layout.json
saved ...\projects\scrap-arena\art\r03\r03.blend
r03_wheel: {'cubes': 4, 'pieces': 4, 'triangles': 8282, 'dropped_triangles': 0}
r03_cage: {'cubes': 20, 'pieces': 20, 'triangles': 6990, 'dropped_triangles': 0}
r03_engine: {'cubes': 20, 'pieces': 20, 'triangles': 21902, 'dropped_triangles': 0}
r03_chassis: {'cubes': 28, 'pieces': 28, 'triangles': 18950, 'dropped_triangles': 0}
> sha1sum (before the move, then after it)
7a7bbe03bad5edf2a5d5a675d4cd311037b92684  7a7bbe03bad5edf2a5d5a675d4cd311037b92684  r03_cage.glb  same
5a521b3bd694383cbddbbc931610dc525cb7e78d  5a521b3bd694383cbddbbc931610dc525cb7e78d  r03_chassis.glb  same
eba0b3d46b5375bc89111ac802c8f53edb2dc51d  eba0b3d46b5375bc89111ac802c8f53edb2dc51d  r03_engine.glb  same
bb98d5bf9f535a3a0dbe112474f9f47fc5529172  bb98d5bf9f535a3a0dbe112474f9f47fc5529172  r03_wheel.glb  same
e26de9541cadf41c2b31b94bff066c1b44ca6e1c  e26de9541cadf41c2b31b94bff066c1b44ca6e1c  r03_layout.json  same
```

The rebuilt `r03.blend` differs in bytes but not in content: a digest of its
objects' names, properties, transforms, modifiers, mesh vertices, faces and
materials, and its texts (`<scratch>/r07/blend_digest.py`), gives
`objects 147 digest f7e6648005637c96f143226ce252c677fcdf6361` for both the
committed file and the rebuilt one. I put the committed `r03.blend` back, so
this task changes no R03 output; only `build_r03.py` changes.

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
Warning: Library file, loading empty scene
PASS r03_wheel: r03_wheel.glb has one piece per cube (cubes: 4)
PASS r03_cage: r03_cage.glb has one piece per cube (cubes: 20)
PASS r03_engine: r03_engine.glb has one piece per cube (cubes: 20)
PASS r03_chassis: r03_chassis.glb has one piece per cube (cubes: 28)
PASS cubes: no cube belongs to two types (cubes placed: 84)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, -1) facing (0, 0, -1), on the core cells
PASS r03_wheel: 0 of the 8282 triangles cut are dropped (0.00%, limit 1%)
PASS r03_cage: 0 of the 6990 triangles cut are dropped (0.00%, limit 1%)
PASS r03_engine: 0 of the 21902 triangles cut are dropped (0.00%, limit 1%)
PASS r03_chassis: 0 of the 18950 triangles cut are dropped (0.00%, limit 1%)
PASS port r03_cage/top: 0.000 m from a solid surface of r03_cage (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r03_engine/rear: 0.000 m from a solid surface of r03_engine (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/front: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/left: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/right: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS r03_wheel: no anchors to measure
PASS r03_cage: no anchors to measure
PASS r03_engine: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_chassis: 10 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 6)
PASS triangles: the base is drawn with 80970 triangles (budget 120000)
verify r03: PASS
```

Exit code 0.

## Step 3: the Godot import

```text
> godot --headless --path . --editor --quit
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
...
[   0% ] _update_scan_actions | r07_bed.glb
[  20% ] _update_scan_actions | r07_cab.glb
[  40% ] _update_scan_actions | r07_chassis.glb
[  60% ] _update_scan_actions | r07_wheel.glb
[   0% ] reimport | r07_chassis.glb
[  33% ] reimport | r07_wheel.glb
...
[  16% ] loading_editor_layout | Caricamento dei pannelli…
[ DONE ] loading_editor_layout
```

Exit code 0. The log (53 lines, the editor's progress in
Italian, colour codes stripped) has no line with `error` or `warning` in any
case: `grep -c -i "error\|warning"` gives 0. The import wrote
`r07_chassis.glb.import`, `r07_cab.glb.import`, `r07_bed.glb.import` and
`r07_wheel.glb.import`; the `[params]` section of each is identical to that of
`data/models/vehicle/vehicle_cabin.glb.import`, so they use Godot's defaults
as the vehicle's do. `git status` shows no tracked file changed by the import.

The first import, after the first full build, imported all four glbs and
wrote the four `.import` files, with exit code 0 and no error or warning line;
its log was overwritten by the second. The one shown ran after the last change
to the glbs and re-imported the two that changed, the chassis's and the
wheel's. The final build's glbs are byte-identical to the ones it imported.

## Step 4: the renders

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r07/r07.blend <repo>/<card>/captures m2-bases-3 --overlay
rendered ...\<card>\captures\m2-bases-3-front.png
rendered ...\<card>\captures\m2-bases-3-side.png
rendered ...\<card>\captures\m2-bases-3-top.png
rendered ...\<card>\captures\m2-bases-3-three_quarter.png
rendered ...\<card>\captures\m2-bases-3-overlay.png
```

The output folder is given as an absolute path, as Task 2 found it must be.
Blender wrote its stamp metadata into each PNG, the .blend's absolute path
among it; I removed the PNGs' text chunks, leaving the image data as
rendered. All five are Blender renders, not the game.

![R07 from the front left and above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-3-three_quarter.png)

`<card>/captures/m2-bases-3-three_quarter.png`, Blender render, not the game.
R07 from the front left and above on the cracked ground: the tan cab with
its dark windscreen in two halves, the yellow and black hazard panel under
it, marker lamps on the visor and the roof port's marker on the roof; the
grille and the deep dark bumper with its square headlights and the front
port's marker; the red door with "07", the red tool box with the side port's
marker; the striped bed with its twelve port markers on the deck; the exhaust
stack behind the cab; six dark tyres on yellow rims.

![R07 from the left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-3-side.png)

`<card>/captures/m2-bases-3-side.png`, Blender render, not the game. The
side view: the cab over the front wheel on its mounts, the flare over the
tyre, the window, the door with its number, the exhaust stack behind; the
frame's rails running back under the bed, dropping at each end on brackets
to the bumpers; the tool box between the front wheel and the tandem; the bed
with its striped rail and stake pockets, the headboard's post behind the cab;
the tandem's two wheels, a mud flap behind the last one. The hubs' flanges
fill the dishes' centres.

![R07 from the front](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-3-front.png)

`<card>/captures/m2-bases-3-front.png`, Blender render, not the game. The
front: the cab's face with the windscreen, wipers and hazard panel, the
indicators beside it, mirrors on arms; the exhaust and the intake above the
roof's corners; the grille and the bumper with the push plate, the headlights
and the tow hooks; the front tyres under the flares.

![R07 from above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-3-top.png)

`<card>/captures/m2-bases-3-top.png`, Blender render, not the game. From
above: the cab's roof with its port; the headboard's red top beam; the deck
with its twelve port markers in three columns and four rows, the tread strips
and the rails' edges.

![R07's overlay: ports, anchors and keep-clear volumes](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-3-overlay.png)

`<card>/captures/m2-bases-3-overlay.png`, Blender render, not the game. The
three-quarter view with the overlay: orange port glyphs on the deck (up), the
cab roof (up), the push plate (forward) and the tool box (left); cyan anchors
on the cab's roof, front and sides, the deck's rows between the ports, the
bed's side rail, the grille and the tool box; red wireframes for the front
wheels' spin and steering cylinders and the tandem wheels' spin cylinders.

### What floats, reads as a box, or clutters

- **Floats:** nothing I can see in the five renders, and the contact check
  passes. The first renders hid two floating parts, which the contact check
  found and which are fixed (below): the bumpers hung 0.2 m below the rails,
  and the hubs floated in the dishes' centres.
- **Reads as a box:** the cab is a cab-over box with a raked windscreen and a
  rounded roof line; the hazard panel, the visor, the flares, the doors'
  panels and the fittings break it up, but from above and from the side it is
  still the boxiest part. From above the deck is a flat plate by design (the
  brief asks for a lot of deck), broken only by the ports, the strips and the
  rust.
- **Clutters:** little; the busiest view is the front, where the grille, the
  bumper's lamps, the push plate and the tow hooks meet. The space between the
  cab and the bed (the headboard, the exhaust and the intake) is open.

What I would still change: lower the cab (its floor is 0.15 m above the rails,
on mounts, because the cab's cells start at y 1.5 and the front tyres need the
flares at 1.65), give the cab's sides more shape in plan, and add a ladder or
step under the doors.

## Findings on the way

- **The chassis had almost no skin anchors.** The first build gave the
  chassis only the grille's four faces: the tool boxes' faces were missed by
  the rays at y 0.60 (the box bottom was at 0.62) and at their ends, and the
  side ports' markers take the middle cells. The boxes now run y 0.58–1.42 and
  z -1.35 to -0.05 (0.10 m from the middle tyre at full droop), and their rear
  cells give two face anchors each.
- **The bumpers floated.** Both bumpers spanned y 0.62–1.0, and the rails
  start at 1.2; the front bumper held only the grille, which stood 0.02 m
  ahead of the rails' ends. In the side render the grille's edge and a mud
  flap read as supports. Drop brackets under each rail's end now go down into
  each bumper's top (`front_bumper_brackets`, `rear_bumper_brackets`).
- **The hubs floated.** The hub's flange (radius 0.13) sat in the dish's
  central hole (radius 0.16), and nothing joined it to the brake drum, which
  ends 0.15 m inboard. The flange now has radius 0.175, over the dish's inner
  edge, and a barrel joins it to the drum's face (`hub_barrel`). R03's wheel
  has the same gap (hub radius 0.085 in a dish hole of 0.12, the spindle
  ending inboard of the hub); I left R03 alone, as this task moves nothing
  else in it.
- **Two helpers moved and came back.** `mirror` and `bm_ball` first went to
  `modelling.py` with the rest; R07 uses neither, so they are back in
  `build_r03.py` where they were, and R03's build was run again: the same
  glbs and layout, `verify r03: PASS` (above).
- **A Blender run during the owner's benchmark.** One build and one
  `verify_base` run (about a minute in all) ran while a Godot `--bench` run
  was on the machine: the process check printed it, but the command went on to
  Blender anyway. The bench's timings from that run may be off. Every Blender
  and Godot run after it waited for a check with no `--bench` or `--editor`
  process.

## Open after this task

- **The game does not read R07 yet.** No module types (`.tres`) exist for
  the R07 types, and the game ignores the layout's ports, anchors and
  keep-clear volumes. The import only made Godot's resources for the glbs.
- **The wheels stand 0.05 m off the ground as built.** The hubs are at
  y 0.75, the middle of a wheel's three cells, and 0.70 m is the brief's
  largest radius. In play, `wheel_motion.gd` casts a ray down from each hub
  and moves the wheel by `wheel_radius` minus the depth it finds, within
  ±0.15 m, so with `wheel_radius` 0.70 in R07's wheel type a wheel settles
  onto the ground. That type (`.tres`) does not exist yet; in the renders the
  tyres stand off the ground line.
- **The proxies are boxes and a cylinder.** They claim the cubes. Task 4b
  turns proxies into occupancy shapes unless a type has authored ones; the
  parts reaching outside their cubes are listed under "Cut and occupancy".
- **The tightest clearances** are 0.031 m from the tandem tyres at full bump
  to the bed's rails and 0.048 m from the front tyres at full lock to the core
  bay's bulkheads. They pass the checks; a larger travel in the game would
  need more room.
- **R03's floating hub** (above) is not fixed.
- **`link` is in both scripts.** Its body is the same; moving it to
  `modelling.py` needs the joint's x as a parameter, which changes R03's calls
  to it. Left for a change that may touch R03.
- **The look** is the agent's reading of the brief and of the anti-goals.
  The owner has not seen R07.

## Fix round 1: one preview renderer, glb clean-up and wheel linkage

The review found that `build_r07.py` copied code from `build_r03.py`: the
preview renderer, the loop in `main` that deletes the glbs of an earlier run,
and the whole wheel-joint convention (`link`, the joint constants and the
carrier's profile). The joint convention is tied to the grid seam at |x| 0.5
that the cut and the motion checks rely on, so two copies could drift apart.
This round puts each in one place; R03 and R07 both use it. Source revision:
`5228535` plus this round's changes. It closes the open item "`link` is in
both scripts" above.

- **`art/shared/wheel_linkage.py`** (new) holds the joint constants
  (`LINK_END`, `CARRIER_FACE`, `CARRIER_RADIUS`, `LINK_SPREAD`,
  `REAR_LINK_SPREAD`, `TIE_ROD_DZ`), `link(bm, start, side, y, z, radius,
  housing=None, end=LINK_END)` with the joint's outer face passed as data,
  `carrier_face(hub_x)` and `carrier_profile(hub_x)`, and its docstring
  states the convention. It is a module of its own, not part of
  `modelling.py`: `modelling.py` holds shape helpers with no game rule in
  them, while this is a rule of the game's wheel motion (`WheelMotion`) and of
  the cube grid, shared by the wheeled bases only. It depends on
  `modelling.py`, not the other way round. The arithmetic is the scripts'
  own, in the same order, so the geometry stays byte for byte the same.
- **`art/shared/cel_preview.py`** gains `render_preview(design, folder,
  prefix, wheel_type, wheel_cell, target, eyes)`, next to `render_views`. It
  is the scripts' former `render_previews`: R03 and R07 pass their prefix,
  wheel type, front left wheel cell and their own `PREVIEW_TARGET` and
  `PREVIEW_EYES`.
- **`BaseBuild.finish`** (`art/shared/base_pipeline.py`) now removes the
  glbs in the models folder that the build did not write, once every export
  has succeeded. The scripts' loops are gone. They deleted the glbs first and
  then exported, so a failed export left `.import` files with no glbs; now a
  failed export raises before anything is removed.
- **`art/shared/tests/test_base_pipeline.py`** covers it with two checks. It
  plants `gone.glb` and `notes.txt` in the fixture's models folder and builds
  the fixture once with an export that fails: `finish` must raise and leave
  the folder as it was. After the real build, only `gone.glb` must be gone.

Every Blender run below came after the process check as a command of its own
(`. <scratch>/r07/gate.sh && gate`, which waits for no Godot or Blender
process with `--bench` or `--editor`). Each check printed
`gate: clear after 1 checks`.

### The same glbs and layouts

Hashes of the committed files (`5228535`), recorded before any change, then
of the files after R03's and R07's builds on the new code, from
`projects/scrap-arena/`:

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py
r03_wheel: 4 cubes, placements: 4
r03_cage: 20 cubes, placements: 1
r03_engine: 20 cubes, placements: 1
r03_chassis: 28 cubes, placements: 1
r03_wheel: 4 pieces for 4 cubes, 8282 triangles, 0 triangles dropped
r03_cage: 20 pieces for 20 cubes, 6990 triangles, 0 triangles dropped
r03_engine: 20 pieces for 20 cubes, 21902 triangles, 0 triangles dropped
r03_chassis: 28 pieces for 28 cubes, 18950 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r03\r03_layout.json
saved ...\projects\scrap-arena\art\r03\r03.blend
r03_wheel: {'cubes': 4, 'pieces': 4, 'triangles': 8282, 'dropped_triangles': 0}
r03_cage: {'cubes': 20, 'pieces': 20, 'triangles': 6990, 'dropped_triangles': 0}
r03_engine: {'cubes': 20, 'pieces': 20, 'triangles': 21902, 'dropped_triangles': 0}
r03_chassis: {'cubes': 28, 'pieces': 28, 'triangles': 18950, 'dropped_triangles': 0}
> blender -b --factory-startup -P ../art/r07/build_r07.py
r07_wheel: 5 cubes, placements: 6
r07_cab: 60 cubes, placements: 1
r07_bed: 54 cubes, placements: 1
r07_chassis: 88 cubes, placements: 1
r07_wheel: 5 pieces for 5 cubes, 9324 triangles, 0 triangles dropped
r07_cab: 60 pieces for 60 cubes, 9778 triangles, 0 triangles dropped
r07_bed: 54 pieces for 54 cubes, 14746 triangles, 0 triangles dropped
r07_chassis: 88 pieces for 88 cubes, 24376 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r07\r07_layout.json
saved ...\projects\scrap-arena\art\r07\r07.blend
r07_wheel: {'cubes': 5, 'pieces': 5, 'triangles': 9324, 'dropped_triangles': 0}
r07_cab: {'cubes': 60, 'pieces': 60, 'triangles': 9778, 'dropped_triangles': 0}
r07_bed: {'cubes': 54, 'pieces': 54, 'triangles': 14746, 'dropped_triangles': 0}
r07_chassis: {'cubes': 88, 'pieces': 88, 'triangles': 24376, 'dropped_triangles': 0}
> sha1sum (before the change, then after it)
7a7bbe03bad5edf2a5d5a675d4cd311037b92684  7a7bbe03bad5edf2a5d5a675d4cd311037b92684  game/data/models/r03/r03_cage.glb  same
5a521b3bd694383cbddbbc931610dc525cb7e78d  5a521b3bd694383cbddbbc931610dc525cb7e78d  game/data/models/r03/r03_chassis.glb  same
eba0b3d46b5375bc89111ac802c8f53edb2dc51d  eba0b3d46b5375bc89111ac802c8f53edb2dc51d  game/data/models/r03/r03_engine.glb  same
bb98d5bf9f535a3a0dbe112474f9f47fc5529172  bb98d5bf9f535a3a0dbe112474f9f47fc5529172  game/data/models/r03/r03_wheel.glb  same
e26de9541cadf41c2b31b94bff066c1b44ca6e1c  e26de9541cadf41c2b31b94bff066c1b44ca6e1c  art/r03/r03_layout.json  same
16e394030b2e190c94ae3b95299b8e8362a2dc58  16e394030b2e190c94ae3b95299b8e8362a2dc58  game/data/models/r07/r07_bed.glb  same
03202ff8554b962b9d07e16af3ee74cd2fee17f5  03202ff8554b962b9d07e16af3ee74cd2fee17f5  game/data/models/r07/r07_cab.glb  same
749875d1999d92f07ca09605f94611537c92729b  749875d1999d92f07ca09605f94611537c92729b  game/data/models/r07/r07_chassis.glb  same
13c182b0ee7ccb33f7640e759ef4f04704ded110  13c182b0ee7ccb33f7640e759ef4f04704ded110  game/data/models/r07/r07_wheel.glb  same
c0e966f1cf7415e2477e73ee3eb81f9013b2e5a1  c0e966f1cf7415e2477e73ee3eb81f9013b2e5a1  art/r07/r07_layout.json  same
```

No build printed a `removed` line, because every glb in the two models
folders is one the build writes.

Both rebuilt `.blend` files differ from the committed ones in bytes only. The
content digest (`<scratch>/r07/fix1/blend_digests.py`, the same digest as
`<scratch>/r07/blend_digest.py` over several files) gives the same value for
each pair:

```text
> blender -b --factory-startup -P <scratch>/r07/fix1/blend_digests.py -- <scratch>/r07/fix1/r03-committed.blend ../art/r03/r03.blend <scratch>/r07/fix1/r07-committed.blend ../art/r07/r07.blend
r03-committed.blend objects 147 digest f7e6648005637c96f143226ce252c677fcdf6361
r03.blend objects 147 digest f7e6648005637c96f143226ce252c677fcdf6361
r07-committed.blend objects 204 digest f96cd142eee8c8d323ec739252a8d3f0afa16388
r07.blend objects 204 digest f96cd142eee8c8d323ec739252a8d3f0afa16388
```

I put the committed `r03.blend` and `r07.blend` back. `sha1sum -c` on the
recorded hashes then printed `OK` for all four glbs of each base, both layouts
and both `.blend` files, so this round changes no R03 or R07 output.

### verify_base

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
Warning: Library file, loading empty scene
PASS r03_wheel: r03_wheel.glb has one piece per cube (cubes: 4)
PASS r03_cage: r03_cage.glb has one piece per cube (cubes: 20)
PASS r03_engine: r03_engine.glb has one piece per cube (cubes: 20)
PASS r03_chassis: r03_chassis.glb has one piece per cube (cubes: 28)
PASS cubes: no cube belongs to two types (cubes placed: 84)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, -1) facing (0, 0, -1), on the core cells
PASS r03_wheel: 0 of the 8282 triangles cut are dropped (0.00%, limit 1%)
PASS r03_cage: 0 of the 6990 triangles cut are dropped (0.00%, limit 1%)
PASS r03_engine: 0 of the 21902 triangles cut are dropped (0.00%, limit 1%)
PASS r03_chassis: 0 of the 18950 triangles cut are dropped (0.00%, limit 1%)
PASS port r03_cage/top: 0.000 m from a solid surface of r03_cage (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r03_engine/rear: 0.000 m from a solid surface of r03_engine (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/front: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/left: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/right: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS r03_wheel: no anchors to measure
PASS r03_cage: no anchors to measure
PASS r03_engine: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_chassis: 10 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 6)
PASS triangles: the base is drawn with 80970 triangles (budget 120000)
verify r03: PASS
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r07/r07_layout.json ../art/r07/r07.blend
Warning: Library file, loading empty scene
PASS r07_wheel: r07_wheel.glb has one piece per cube (cubes: 5)
PASS r07_cab: r07_cab.glb has one piece per cube (cubes: 60)
PASS r07_bed: r07_bed.glb has one piece per cube (cubes: 54)
PASS r07_chassis: r07_chassis.glb has one piece per cube (cubes: 88)
PASS cubes: no cube belongs to two types (cubes placed: 232)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, -3) facing (0, 0, -1), on the core cells
PASS r07_wheel: 0 of the 9324 triangles cut are dropped (0.00%, limit 1%)
PASS r07_cab: 0 of the 9778 triangles cut are dropped (0.00%, limit 1%)
PASS r07_bed: 0 of the 14746 triangles cut are dropped (0.00%, limit 1%)
PASS r07_chassis: 0 of the 24376 triangles cut are dropped (0.00%, limit 1%)
PASS port r07_cab/roof: 0.000 m from a solid surface of r07_cab (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_left_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_centre_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_1: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_2: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_3: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_bed/deck_right_4: 0.000 m from a solid surface of r07_bed (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r07_chassis/front: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/left: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/right: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r07_chassis/rear: 0.000 m from a solid surface of r07_chassis (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS r07_wheel: no anchors to measure
PASS r07_cab: 26 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_bed: 40 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r07_chassis: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 8)
PASS triangles: the base is drawn with 104844 triangles (budget 120000)
verify r07: PASS
```

Exit code 0 for each.

### The pipeline test

```text
> blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py -- <scratch>/r07/fix1/pipeline-test
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
PASS a failed export raises and removes no glb from the models folder
box: 16 cubes, placements: 1
lump: 1 cubes, placements: 1
peg: 1 cubes, placements: 2
box: anchors left out in keep-clear volumes: face_1_1_1_+z
box: 16 pieces for 16 cubes, 1838 triangles, 0 triangles dropped
lump: 1 pieces for 1 cubes, 28 triangles, 12 triangles dropped
peg: 1 pieces for 1 cubes, 24 triangles, 0 triangles dropped
removed gone.glb, which this build did not write
wrote <scratch>\r07\fix1\pipeline-test\fixture_layout.json
saved <scratch>\r07\fix1\pipeline-test\fixture.blend
PASS finish removes the glbs it did not write and keeps its own and the other files
PASS box claims its 16 cells
PASS lump keeps its own cell
PASS the cells both proxies fill go to box, first in the build order
PASS the core cells stay free
PASS the design places the core once, on its lowest cell, facing -z
PASS peg is modelled once and placed twice, the copy turned around
PASS the inset face's anchors have offset -0.10 +- 0.01
PASS the face behind the tube has no anchor
PASS the face behind the turned copy's plate has no anchor
PASS box has face anchors on its open faces but those behind the tube, the plates, the port's marker and the off-centre tube, and the one in the keep-clear box
PASS the tube across a back face off its centre takes that face's anchor and leaves its neighbours'
PASS the face whose centre lies in box's keep-clear box has no anchor
PASS no anchors on lump and peg, which are no body types
PASS the lamp on box's corner takes that corner's anchor and leaves its faces' and edges'
PASS the tube along box's lower back edge takes the edge anchors along it and leaves the faces and the corner beside them
PASS every convex edge of box between two anchored faces has an edge anchor with two faces, but those under the tube
PASS every corner of box with three anchored faces has a corner anchor, but the one under the lamp
PASS edge and corner anchors sit on the grid edge or corner, n the normalised sum of their faces, offset their outermost face's
PASS every anchor's n and u are perpendicular unit vectors
PASS the hanger is a hanger anchor on box's surface
PASS each type's report has pieces == cubes
PASS dropped_triangles counts lump's foot inside box, and nothing of box or peg
PASS the layout JSON has every key of the interfaces
Warning: Library file, loading empty scene
  verify on the fixture:
    PASS box: box.glb has one piece per cube (cubes: 16)
    PASS lump: lump.glb has one piece per cube (cubes: 1)
    PASS peg: peg.glb has one piece per cube (cubes: 1)
    PASS cubes: no cube belongs to two types (cubes placed: 19)
    PASS cubes: the core cells are free (core cells: 8)
    PASS core: placed at (2, 2, 1) facing (0, 0, -1), on the core cells
    PASS box: 0 of the 1838 triangles cut are dropped (0.00%, limit 1%)
    FAIL lump: 12 of the 40 triangles cut are dropped (30.00%, limit 1%)
    PASS peg: 0 of the 24 triangles cut are dropped (0.00%, limit 1%)
    PASS port box/top: 0.000 m from a solid surface of box (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
    PASS box: 52 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
    PASS lump: no anchors to measure
    PASS peg: no anchors to measure
    PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 3)
    PASS triangles: the base is drawn with 1914 triangles (budget 120000)
PASS verify passes a port placed on the surface
PASS verify passes every other check on the fixture and fails only lump's dropped triangles
Warning: Library file, loading empty scene
    FAIL port box/top: 0.100 m from a solid surface of box (limit 0.02)
PASS verify fails a port 0.10 m off the surface
Warning: Library file, loading empty scene
    FAIL port box/top: n (0.7, 0, 0.7) is not a unit axis (+-x, +-y or +-z); u (0, 0, -1) is not a unit vector perpendicular to n
PASS verify fails a port with normal (0.7, 0, 0.7)
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_1_0_0_-z offset 0.1 measured -0.1000
PASS verify fails an inset anchor whose offset has the wrong sign
PASS verify passes the core placed on the core cells
Warning: Library file, loading empty scene
    FAIL core: placed at (2, 2, 0) facing (0, 0, -1), it covers [(2, 2, 0), (2, 3, 0), (3, 2, 0), (3, 3, 0)] off the core cells and leaves [(2, 2, 2), (2, 3, 2), (3, 2, 2), (3, 3, 2)] of them
PASS verify fails a core placed off the core cells
Warning: Library file, loading empty scene
    FAIL box: anchors off: corner corner_0_1_1_-x+y+z ray first meets box.corner_lamp, no solid part of a body type
PASS verify fails a corner anchor whose ray first meets the lamp
Warning: Library file, loading empty scene
    FAIL box: anchors off: face face_2_1_1_+z ray at (1.4, 0.75, 1) first meets box.face_pipe, no solid part of a body type
PASS verify fails a face anchor one of whose rays first meets the off-centre tube
Warning: Library file, loading empty scene
    FAIL keep-clear: face box/face_3_1_1_+x in box/wheel; hanger box/skirt in box/wheel
PASS verify fails a hanger inside a keep_clear_cylinder
Warning: Library file, loading empty scene
    FAIL keep-clear: port box/top in lump/reach
PASS verify fails a port inside another type's keep_clear_box
Warning: Library file, loading empty scene
rendered <scratch>\r07\fix1\pipeline-test\renders\fixture-front.png
rendered <scratch>\r07\fix1\pipeline-test\renders\fixture-side.png
rendered <scratch>\r07\fix1\pipeline-test\renders\fixture-top.png
rendered <scratch>\r07\fix1\pipeline-test\renders\fixture-three_quarter.png
rendered <scratch>\r07\fix1\pipeline-test\renders\fixture-overlay.png
PASS render_views renders the five views as non-empty 1600x900 PNGs
base pipeline: PASS
```

Exit code 0. `lump`'s 12 dropped triangles and the `FAIL` lines indented under
the `verify` checks are the fixture's intended failures, which the test
expects.

The same test run against the committed `base_pipeline.py` shows that the new
check catches a missing clean-up. The run used a scratch copy of
`art/shared` whose `base_pipeline.py` is `git show
HEAD:projects/scrap-arena/art/shared/base_pipeline.py`, with `core.tres`
beside it:

```text
> blender -b --factory-startup -P <scratch>/r07/fix1/red/art/shared/tests/test_base_pipeline.py -- <scratch>/r07/fix1/red-test
PASS a failed export raises and removes no glb from the models folder
FAIL finish removes the glbs it did not write and keeps its own and the other files (['box.glb', 'gone.glb', 'lump.glb', 'notes.txt', 'peg.glb'])
base pipeline: FAIL
```

Exit code 1. The failed-export check passes there too, because the old
`finish` removed nothing; the scripts did the removing.

### The previews

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py -- --preview=<scratch>/r07/fix1/preview
rendered <scratch>\r07\fix1\preview\r03-front_left.png
rendered <scratch>\r07\fix1\preview\r03-rear_right.png
rendered <scratch>\r07\fix1\preview\r03-side.png
rendered <scratch>\r07\fix1\preview\r03-front.png
> blender -b --factory-startup -P ../art/r07/build_r07.py -- --preview=<scratch>/r07/fix1/preview
rendered <scratch>\r07\fix1\preview\r07-front_left.png
rendered <scratch>\r07\fix1\preview\r07-rear_right.png
rendered <scratch>\r07\fix1\preview\r07-side.png
rendered <scratch>\r07\fix1\preview\r07-front.png
```

Exit code 0 for each. I looked at `r03-front_left.png`, `r07-front_left.png`
and `r07-rear_right.png` (Blender renders, not the game). Each shows the
uncut model on the grey floor under the plain sky, with the wheel copies where
the design places them: R03's four wheels in its front left view, R07's left
three in its front left view and its right three, turned with their hubs
facing out, in its rear right view. The previews stay in `<scratch>`; none is
in the repository.

These are agent checks, not the owner's acceptance.
