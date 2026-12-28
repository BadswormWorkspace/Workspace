# M2 bases evidence, task 2: R03, the dune buggy

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Blender 5.3.1 (hash 6dba84d904e6), Eevee for the
renders; Godot 4.8 stable for the import. Source revision: `450a421` plus the
changes of this task, then the pre-review correction (`057a65b`) and fix round
1, each in its own section below. The commit that makes fix round 1 is the
code the results below describe. Step 2's outputs and Step 4's renders are
from that round's run. Step 3 shows the first import; the round's own import
is in its section.

Commands run from `projects/scrap-arena/game/`, with `blender` standing for
Blender 5.3's `blender.exe`, `godot` for
`$LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe`,
`<card>` for `workspace/2026-12-25_scrap-arena` and `<scratch>` for a scratch
folder outside the repository. The preview renders and the agent's own check
scripts are in `<scratch>`; none of them is in the repository.

Every result here is an agent check or an agent's look at a Blender render.
None is the owner's acceptance: the owner judges the look at Task 5.

## What the task adds

- `art/r03/build_r03.py`: R03, modelled by script on Task 1's `BaseBuild`,
  after `art/vehicle/build_vehicle.py`'s pattern (helpers, one builder per
  part group, proxies, `--preview=<folder>` rendering the uncut model with
  Eevee and stopping).
- `art/r03/r03.blend`, `art/r03/r03_layout.json`.
- `game/data/models/r03/r03_chassis.glb`, `r03_cage.glb`, `r03_engine.glb`,
  `r03_wheel.glb` and their `.import` files.
- `<card>/captures/m2-bases-2-front.png`, `-side.png`, `-top.png`,
  `-three_quarter.png`, `-overlay.png`.

R03 follows the beige buggy of `art/studies/chassis-candidates/wheels-01.png`
(read, not added): a narrow nose with a yellow hood and a tube bumper between
two big balloon tyres, side pods carrying the racing number "03", an open
cockpit under a beige tube cage with a roof plate and a raised square mount
box, a light bar over the windscreen opening, and at the back a flat-four
engine with finned cylinders, orange air filters, headers into a muffler and
two stinger tailpipes, under a rack deck level with the cage top. Body panels
use the `paint` slot (rust red in the cel look), the hood, rims and springs
`accent`, the cage tubes and plates `panel` (tan), frames and machinery
`steel` and `track`.

### Size, measured on the built model over every placement

```text
size with the port markers: x -1.140..1.140 (2.280 m wide), y 0.001..2.154 (2.153 m high), z -2.226..1.996 (4.222 m long)
size without the port markers: x -1.140..1.140 (2.280 m wide), y 0.001..2.131 (2.130 m high), z -2.202..1.972 (4.174 m long)
```

- Length 4.17 m from the push plate's bolts to the stingers (4.22 m with the
  ports' markers, which stand off their plates); width 2.28 m over the fender
  lips, the tyres' outer faces at ±1.092 m. The brief asks about 3.6–4.2 m and
  2.0–2.4 m.
- Wheel radius 0.50 m (tread blocks to 0.497 m on a 0.462 m carcass; the
  lowest point of the model is 0.001 m above the ground with the hubs at
  0.5 m). Tyre width 0.484 m. Wheelbase 2.5 m, track 1.7 m (hub to hub).

### Module types and cubes (design cells)

| type | origin | cubes | where |
|---|---|---|---|
| `r03_wheel` | (-2, 0, -4) | 4: x -2, y 0..1, z -4..-3 | the front left wheel; placed at (-2, 0, -4) and (-2, 0, 1) facing -z, and turned around at (1, 0, -3) and (1, 0, 2) facing +z |
| `r03_chassis` | (-2, 0, -5) | 28 | the nose (x -1..0, y 1, z -5..-2), the floor and nose bottom (x -1..0, y 0, z -4..0), the pods (x -2 and 1, y 1, z -2..0), the front fenders (x -2 and 1, y 2, z -4..-3) |
| `r03_cage` | (-2, 2, -2) | 20 | x -2..1, y 2..3, z -2..0, less the core's cells |
| `r03_engine` | (-2, 1, 1) | 20 | the engine bay (x -1..0, y 1..2, z 1..3), the deck (x -1..0, y 3, z 1..2), the rear fenders (x -2 and 1, y 2, z 1..2) |
| core | (-1, 1, -1) | 8 | x -1..0, y 1..2, z -1..0, in the cockpit, free of geometry |

Build order wheel, cage, engine, chassis; body types `r03_chassis` and
`r03_engine`; claim threshold 0.6 for the wheel's cylinder proxy, 0.45 for the
rest.

### Ports

| port | type | cell | p | n | u | offset of p from the cell's face along n |
|---|---|---|---|---|---|---|
| top | `r03_cage` | (0, 3, 0) | (0, 2.118, 0.02) | +y | -z | +0.118 m, on the mount box's top plate |
| front | `r03_chassis` | (0, 1, -5) | (0, 0.62, -2.19) | -z | +y | -0.310 m, on the push plate |
| left | `r03_chassis` | (-2, 1, -1) | (-0.997, 0.72, -0.2) | -x | +y | -0.003 m, on the pod's armour plate |
| right | `r03_chassis` | (1, 1, -1) | (0.997, 0.72, -0.2) | +x | +y | -0.003 m, on the pod's armour plate |
| rear | `r03_engine` | (0, 1, 3) | (0, 0.91, 1.96) | +z | +y | -0.040 m, on the rear plate |

The top port can carry a weapon: its seat is the mount box's top plate, a flat
solid 0.48 m square (the mount marker's plate is 0.34 m), 0.28 m above the
cage's roof plate. A weapon there reserves no space on the base: as
`<card>/m2-occupancy-design.md` (goal 3) has it, its arc is reduced to the free
part when it is mounted. Over the bare base the arc stays whole, because
nothing of it but the mount rises above 1.87 m (below).

### Skin

Anchors generated on the body types (cage and wheel have none):

```text
anchors r03_engine: hanger 2, roof 6
  roof roof_0_1_1_+y cell (-2, 2, 2) p (-0.75, 1.5, 1.25) n [0.0, 1.0, 0.0] offset -0.251
  roof roof_1_2_0_+y cell (-1, 3, 1) p (-0.25, 2.0, 0.75) n [0.0, 1.0, 0.0] offset -0.2
  roof roof_1_2_1_+y cell (-1, 3, 2) p (-0.25, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.2
  roof roof_2_2_0_+y cell (0, 3, 1) p (0.25, 2.0, 0.75) n [0.0, 1.0, 0.0] offset -0.2
  roof roof_2_2_1_+y cell (0, 3, 2) p (0.25, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.2
  roof roof_3_1_1_+y cell (1, 2, 2) p (0.75, 1.5, 1.25) n [0.0, 1.0, 0.0] offset -0.251
  hanger rear_left cell (-2, 2, 2) p (-1.14, 1.258, 1.05) n [-1.0, 0.0, 0.0] offset 0.0
  hanger rear_right cell (1, 2, 2) p (1.14, 1.258, 1.05) n [1.0, 0.0, 0.0] offset 0.0
anchors r03_chassis: face 8, hanger 2
  face face_0_1_5_-x cell (-2, 1, 0) p (-1.0, 0.75, 0.25) n [-1.0, 0.0, 0.0] offset -0.003
  face face_1_0_3_-y cell (-1, 0, -2) p (-0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.31
  face face_1_0_4_-y cell (-1, 0, -1) p (-0.25, 0.0, -0.25) n [0.0, -1.0, 0.0] offset -0.31
  face face_1_0_5_-y cell (-1, 0, 0) p (-0.25, 0.0, 0.25) n [0.0, -1.0, 0.0] offset -0.31
  face face_2_0_3_-y cell (0, 0, -2) p (0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.31
  face face_2_0_4_-y cell (0, 0, -1) p (0.25, 0.0, -0.25) n [0.0, -1.0, 0.0] offset -0.31
  face face_2_0_5_-y cell (0, 0, 0) p (0.25, 0.0, 0.25) n [0.0, -1.0, 0.0] offset -0.31
  face face_3_1_5_+x cell (1, 1, 0) p (1.0, 0.75, 0.25) n [1.0, 0.0, 0.0] offset 0.002
  hanger front_left cell (-2, 2, -3) p (-1.139, 1.258, -1.45) n [-1.0, 0.0, 0.0] offset -0.0
  hanger front_right cell (1, 2, -3) p (1.139, 1.258, -1.45) n [1.0, 0.0, 0.0] offset -0.0
```

- **Roof:** four roof anchors on the rack deck (seats at y 1.80, level with
  the cage top) and one on each rear fender behind its hub (seat 1.249).
- **Faces:** six under the floor (belly armour on the skid plate, seats at
  y 0.31) and one on the back of each side pod. On the pods' middle cells the
  side ports' markers meet the rays first; on their front cells some rays miss
  the pods, which start at z -0.84 to clear the steered tyre.
- **Hangers:** one on each fender's outer lip, over its wheel, facing out:
  outside the wheel's spin cylinder (lip at |x| 1.139–1.14 against the
  cylinder's 1.122) and above the steering cylinder's top (1.258 against
  1.17).

**The roof: which way and why.** The roof skin comes from roof anchors that
the pipeline generates on `r03_engine`, a body type, on its rack deck: a solid
panel level with the cage top (deck top y 1.80, the cage's roof tubes at
1.78), behind the main hoop, carried by the engine's own frame posts, stays
and deck rails and bolted at its front edge to tabs on the main hoop. I chose
it because it keeps the skin rule, "a piece rests only on a solid surface": the
generator and `verify_base` accept as a seat only a solid part of a body type.
The other ways break it or the type split:

- a hanger or port on the cage's roof plate would sit on a solid plate, but the
  cage is not a body type, so `verify_base` fails a hanger seated there, and a
  port is not skin;
- making `r03_cage` a body type would generate anchors over the tube cage's
  cubes, whose rays mostly meet tubes, and would let skin hang from a part
  that can be shot away while the body stays.

With the deck on the engine, a roof rack stays on the base when the cage is
lost. The cage's roof plate carries the top weapon port instead.

### Keep-clear volumes (design space, all cylinders)

| type | id | centre | axis | radius | half length | covers |
|---|---|---|---|---|---|---|
| `r03_wheel` | `spin_travel` | (-0.8095, 0.5, -1.5) | x | 0.66 | 0.3125 | the tyre's spin and ±0.15 m of travel, and the carrier on the wheel's inner side: x -1.122..-0.497, copied to all four placements |
| `r03_chassis` | `steer_front_left` | (-0.75, 0.5, -1.5) | y | 0.621 | 0.67 | the front left tyre's farthest corner from the steering axis at any angle, over y -0.17..1.17 |
| `r03_chassis` | `steer_front_right` | (0.75, 0.5, -1.5) | y | 0.621 | 0.67 | the same on the right |

The volumes stand only for R03's own locomotion, the wheels' spin, travel and
steering (`<card>/m2-occupancy-design.md`, goals 5 and 6). Add-ons may not
enter them.

- **Steering.** The game steers a front wheel by up to 34° round the vertical
  axis through its footprint centre, the centre of the wheel's 2 x 2 cubes:
  x ±0.75, z -1.5. The hub is 0.1 m outboard of it, so the tyre's farthest
  corner is hypot(0.1 + 0.242, 0.5) = 0.606 m from the axis; the cylinder adds
  0.015 m. It is on `r03_chassis`, so the rear wheels have none, and each
  front wheel has two volumes (ruling R3). The nose stays within |x| 0.3 and
  the pods start at z -0.84, clear of the tyre at full lock (it reaches x
  -0.354 at hub height and z -0.895 behind the hub). The wheel's carrier
  swings in with it; fix round 1's check finds every vertex of the moving
  wheel inside these volumes at every pose.
- **No volume for a weapon on the top port.** Besides the mount, nothing of
  the base rises above 1.87 m (the deck's rail tops out at 1.861, the roof
  plate's ribs at 1.852, measured on the parts), so a barrel over the mount
  plate (2.118) clears the bare base at any bearing. The mount's bolts top out
  at 2.131 and the top port's own marker at 2.154. Skin on the deck's roof
  anchors (p 2.0, seats 1.80) and add-ons near the port take part of the
  weapon's arc when it is mounted, and nothing on the base caps them.

## Step 1: the preview

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py -- --preview=<scratch>/r03-preview
rendered <scratch>/r03-preview/r03-front_left.png
rendered <scratch>/r03-preview/r03-rear_right.png
rendered <scratch>/r03-preview/r03-side.png
rendered <scratch>/r03-preview/r03-front.png
```

I ran the preview after each change of shape and looked at the four views; the
changes they led to are under "Findings on the way".

## Step 2: build and verify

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
```

Exit code 0 (Blender's glTF `INFO` lines left out). No anchor was left out
for a keep-clear volume (the pipeline prints those, and printed none). The
script deletes every glb in `game/data/models/r03/` before `finish`, because
the pipeline skips a type with no pieces and an old glb could stay. Running
the build twice gives byte-identical glbs (`sha1sum -c` on the four files:
`OK` each).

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

### Checks of my own

`verify_base` does not check that a port's `n` points out of its surface, that
a port's or hanger's `cell` is the right type's cube by `p`, that the types
link to the core, or what is left in the models folder.
`<scratch>/check_r03.py` checks these on the saved .blend and layout:

- for each port and hanger, that `cell` is a cube of its type, that `p` lies
  across that cube's face along `n` and within 0.5 m of it, that the cell
  beyond `n` is free, that the solid surface under `p` faces `n` (a ray from
  `p + 0.05 n` back along `-n`, normal · n > 0.99), and that a ray out from
  `p` along `n` meets no solid part of the base for 0.3 m;
- that every placement links to the core through shared cube faces;
- that the models folder holds exactly the four glbs.

```text
> blender -b --factory-startup -P <scratch>/check_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend data/models/r03
PASS port r03_cage/top: cell (0, 3, 0) is r03_cage, p (0.0, 2.118, 0.02) within the face across: True, offset from the grid face +0.118 m, cell beyond n (0, 4, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_cage.port_top_ring
PASS port r03_engine/rear: cell (0, 1, 3) is r03_engine, p (0.0, 0.91, 1.96) within the face across: True, offset from the grid face -0.040 m, cell beyond n (0, 1, 4) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_engine.port_rear_ring
PASS hanger r03_engine/rear_left: cell (-2, 2, 2) is r03_engine, p (-1.14, 1.258, 1.05) within the face across: True, offset from the grid face +0.140 m, cell beyond n (-3, 2, 2) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_engine/rear_right: cell (1, 2, 2) is r03_engine, p (1.14, 1.258, 1.05) within the face across: True, offset from the grid face +0.140 m, cell beyond n (2, 2, 2) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS port r03_chassis/front: cell (0, 1, -5) is r03_chassis, p (0.0, 0.62, -2.19) within the face across: True, offset from the grid face -0.310 m, cell beyond n (0, 1, -6) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_chassis.port_front_ring
PASS port r03_chassis/left: cell (-2, 1, -1) is r03_chassis, p (-0.997, 0.72, -0.2) within the face across: True, offset from the grid face -0.003 m, cell beyond n (-3, 1, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_chassis.port_left_ring
PASS port r03_chassis/right: cell (1, 1, -1) is r03_chassis, p (0.997, 0.72, -0.2) within the face across: True, offset from the grid face -0.003 m, cell beyond n (2, 1, -1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_chassis.port_right_ring
PASS hanger r03_chassis/front_left: cell (-2, 2, -3) is r03_chassis, p (-1.139, 1.258, -1.45) within the face across: True, offset from the grid face +0.139 m, cell beyond n (-3, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_chassis/front_right: cell (1, 2, -3) is r03_chassis, p (1.139, 1.258, -1.45) within the face across: True, offset from the grid face +0.139 m, cell beyond n (2, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS link r03_wheel@(-2, 0, -4): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel@(-2, 0, 1): shares a face with ['r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 1, 1)']
PASS link r03_wheel@(1, 0, -3): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel@(1, 0, 2): shares a face with ['r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 1, 1)']
PASS link r03_chassis@(-2, 0, -5): shares a face with ['core@(-1, 1, -1)', 'r03_cage@(-2, 2, -2)', 'r03_wheel@(-2, 0, -4)', 'r03_wheel@(-2, 0, 1)', 'r03_wheel@(1, 0, -3)', 'r03_wheel@(1, 0, 2)']
PASS link r03_cage@(-2, 2, -2): shares a face with ['core@(-1, 1, -1)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 1, 1)']
PASS link r03_engine@(-2, 1, 1): shares a face with ['core@(-1, 1, -1)', 'r03_cage@(-2, 2, -2)', 'r03_wheel@(-2, 0, 1)', 'r03_wheel@(1, 0, 2)']
PASS link core@(-1, 1, -1): shares a face with ['r03_cage@(-2, 2, -2)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 1, 1)']
PASS glbs in r03: ['r03_cage.glb', 'r03_chassis.glb', 'r03_engine.glb', 'r03_wheel.glb'], expected ['r03_cage.glb', 'r03_chassis.glb', 'r03_engine.glb', 'r03_wheel.glb']
```

Exit code 0, no `FAIL`. The only thing a ray out of a port meets is that
port's own marker ring, which is not solid. The link check looks at shared
faces only; the game's `is_face_open` also reads each type's blocked faces,
which the R03 types do not have yet (they have no `.tres`).

The fenders and the tyres, by `<scratch>/tyre_clearance.py`, which samples the
underside of the front fender (arch plate, lip and valance) and the front left
tyre swept through every steering angle to ±34° at full bump (+0.15 m):

```text
> python <scratch>/tyre_clearance.py
least clearance between the front fender and the tyre (any steer, full bump): 0.06 m at (-0.835, 1.066, -1.98, 1.007) (x, fender underside y, z, tyre top y)
```

By hand for the rear, which does not steer: the arch's underside is 0.128 m
over the tyre at full bump over the hub, and the rear fender's inner wall
(x 0.57–0.592) passes 0.016 m inboard of the tyre's inner face (0.608).

## Step 3: the Godot import

The first import ran while another agent was running a Godot script in the
same project (a headless `-s` probe, started again every couple of minutes).
I waited for a moment with no Godot process on this project and ran the
import then. A Godot run in a separate worktree
(`.claude/worktrees/scrap-arena-debug-hangar`) has its own import cache and
was left running. The output below is from that first import. Fix round 1's
import (its section, below) re-imported the three changed glbs and was as
clean.

```text
> godot --headless --path . --editor --quit
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
...
[   0% ] _update_scan_actions | r03_cage.glb
[  20% ] _update_scan_actions | r03_chassis.glb
[  40% ] _update_scan_actions | r03_engine.glb
[  60% ] _update_scan_actions | r03_wheel.glb
...
[   0% ] reimport | r03_cage.glb
[  20% ] reimport | r03_chassis.glb
[  40% ] reimport | r03_engine.glb
[  60% ] reimport | r03_wheel.glb
...
[ DONE ] reimport
...
[ DONE ] loading_editor_layout
```

Exit code 0. The log (64 lines, the editor's progress in Italian, colour codes
stripped) has no line with `error` or `warning` in any case: `grep -c -i
"error\|warning"` gives 0. The import wrote `r03_cage.glb.import`,
`r03_chassis.glb.import`, `r03_engine.glb.import` and `r03_wheel.glb.import`;
the `[params]` section of each is identical to that of
`data/models/vehicle/vehicle_cabin.glb.import` (`diff` prints nothing), so
they use Godot's defaults as the vehicle's do. `git status` shows no tracked
file changed by the import.

## Step 4: the renders

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r03/r03.blend <repo>/<card>/captures m2-bases-2 --overlay
rendered ...\<card>\captures\m2-bases-2-front.png
rendered ...\<card>\captures\m2-bases-2-side.png
rendered ...\<card>\captures\m2-bases-2-top.png
rendered ...\<card>\captures\m2-bases-2-three_quarter.png
rendered ...\<card>\captures\m2-bases-2-overlay.png
```

The output folder is given as an absolute path; see "Findings on the way" for
what a relative one did. Blender wrote its stamp metadata into each PNG, the
.blend's absolute path among it; I removed the PNGs' text chunks, leaving the
image data as rendered. All five are Blender renders, not the game.

![R03 from the front left and above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2-three_quarter.png)

`<card>/captures/m2-bases-2-three_quarter.png`, Blender render, not the game.
R03 from the front left and above on the cracked ground: the yellow hood with
its stripes and louvres runs between the two red arched front fenders, the
tube bumper with the dark push plate and the front port's marker in front,
headlights on its corners. The side pod carries the orange stripe, the side
port's marker and the "03"; the beige cage rises from the pods, the light bar
with four lamps ahead of its front hoop, the octagonal roof plate with the
dark mount box and the top port's marker on it; behind, the tan rack deck and
an orange air filter. The rims are yellow, the tyres dark with deep lugs.

![R03 from the left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2-side.png)

`<card>/captures/m2-bases-2-side.png`, Blender render, not the game. The side
view: two wheel arches over the tyres, the front one fuller, the rear one
falling to a tail behind the wheel; the pod with its armour plate between
them; the cage's raked front hoop and upright main hoop with a door bar and a
diagonal each; the mount box on the roof; the deck's rail behind; the engine,
the muffler and a stinger at the back, under the rear stays.

![R03 from the front](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2-front.png)

`<card>/captures/m2-bases-2-front.png`, Blender render, not the game. The
front: the push plate with the port's marker between the bumper's corner posts
and headlights, the hood, the fenders' valances falling to it like wings, the
cage with the light bar, the bulkhead behind the core with its chamfered top
and cross of stiffeners, and the mount box over all.

![R03 from above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2-top.png)

`<card>/captures/m2-bases-2-top.png`, Blender render, not the game. From
above: the hood between the front fenders, rounded at their ends; the open
cockpit under the cage's front, the light bar and its lamps; the roof plate
with the top port's mount; the rack deck with its rail; the air filters and
the rear plate at the tail.

![R03's overlay: ports, anchors and keep-clear volumes](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2-overlay.png)

`<card>/captures/m2-bases-2-overlay.png`, Blender render, not the game. The
three-quarter view with the overlay: orange port glyphs on the mount box (up),
the push plate (forward) and the left pod (left); cyan anchors on the deck and
behind the rear hub, and the hangers' cubes on the fenders' lips; red
wireframes for the front wheels' spin and steering cylinders and the rear
wheels' spin cylinders. Nothing is drawn over the cage and the deck.

### What floats, reads as a box, or clutters

- **Floats:** nothing I can see in the five renders. The front fenders are
  each one plate with its valance down to the hood; the rear fenders have an
  inner wall down to a flange on the frame and a stay; the light bar sits on
  two brackets off the front hoop; the deck rests on the frame's deck rails;
  the mount box stands on the roof plate with gussets. The first preview had
  the fenders on thin struts, which read as floating wings (changed, below).
- **Reads as a box:** the top port's mount box is the most box-like part, a
  0.42 m octagonal riser under a 0.48 m square plate, kept on purpose to match
  the reference's square mount boxes. From above, the front fenders, the roof
  plate and the deck are flat plates. The bulkhead behind the core is a flat
  panel; it now has a chamfered top and a cross of stiffeners.
- **Clutters:** the engine at the back is the busiest part (cylinders, tins,
  filters, headers, muffler, stingers, coil-overs, the rear stays and the
  deck's diagonals). In the side view the stays and the deck's diagonals cross
  the rear fender's tail. It reads as an engine bay, but the owner should look
  at it.

What I would still change: a less cubic mount box (a tapered or round
pedestal); fewer crossing tubes over the rear fender's tail; some shape in the
front fenders' plan.

## Findings on the way

- **Length.** The first build measured 4.487 m, from the push plate to
  stingers that reached back past the rear plate. The nose moved back 0.11 m
  (push plate at z -2.19, nose front at -2.1), and the stingers now rise from
  the muffler's ends instead of reaching back; the rear plate moved in 0.02 m.
- **Raking the cage emptied two cubes.** With the front hoop's top bar moved
  back to z -0.38 (from -0.6), the cage's two middle cubes over the
  windscreen (design cells (-1, 3, -2) and (0, 3, -2)) held no geometry and
  `verify_base` failed: `r03_cage.glb has cubes with no piece ['cell_1_1_0',
  'cell_2_1_0']`. The light bar now sits in them, on brackets ahead of the
  hoop.
- **The front fenders' valance crossed into the wheel's cubes.** The first
  arched fender had its valance meet the arch at x 0.58; at the arch's ends the
  valance passed below y 1.0 at x 0.5, inside the wheel's cubes. The cut
  dropped 20 triangles of `r03_chassis`, and the glTF exporter warned
  `Mesh r03_chassis.cell_0_2_2 is not valid` and `cell_2_1_2`. The arch now
  starts at x 0.5, and the build drops nothing.
- **The first fenders read as floating wings** on struts from the hood, and
  their nearly flat crown read as a box from the side. They are now arches,
  circles of radius 0.65 m round a point 0.65 m up over each hub (0.15 m
  above the tyre at full bump), the front ones with a valance to the hood, the
  rear ones with an inner wall to the frame.
- **`cel_preview` with a relative output folder.** Given
  `../../../workspace/2026-12-25_scrap-arena/captures` from `game/`, Python
  made the folder where it was meant to be, but Blender wrote the five PNGs to
  `C:\workspace\2026-12-25_scrap-arena\captures\`, a folder the run created on
  another drive. I deleted that folder (it held only those five files) and ran
  the render again with an absolute path. `render_views` could resolve
  `out_dir` before it renders; I left Task 1's file alone.
  `build_r03.py --preview` resolves its folder itself.
- **The roof anchors' count moved with the fenders' shape.** With flat crowns
  the generator also put roof anchors on the front and rear fenders; on the
  arches only one per rear fender survives, the others failing the 30° tilt.
  The deck's four are what the roof skin needs.

## Pre-review correction

Before the review, the controller had the turret sweep removed. With the
owner's approval of `<card>/m2-occupancy-design.md` (commit `84b943f`, goals
3, 5 and 6), a joint mounted on a base keeps only the free part of its arc,
computed at mount time, so an add-on turret no longer reserves space on the
base. The base's keep-clear volumes stand only for its own locomotion.

The change: `build_r03.py` lost the `turret_sweep` cylinder on `r03_cage` and
its two constants, and its docstring now says the volumes are locomotion only.
The wheels' `spin_travel` and the chassis's `steer_front_left` and
`steer_front_right` stay as they were. So do the top port and its 0.118 m
seat. The results of the run after the change:

- **Build:** exit 0, with the same output as in Step 2. The four glbs are
  byte-identical to the committed ones (`sha1sum -c` against the hashes taken
  before: `OK` each).
- **`verify_base`:** `verify r03: PASS`, with the output of Step 2 and
  `volumes placed: 6`.
- **`<scratch>/check_r03.py`:** exit 0, 18 `PASS` lines and no `FAIL`. The
  output is the same as above.
- **Anchors:** none came back. Comparing the layout JSON before and after,
  the only difference is `types/r03_cage/keep_clear`, which went from one
  entry to none. The anchors are unchanged in kind, cell and `p`: on
  `r03_engine`, roof 6 and hanger 2; on `r03_chassis`, face 8 and hanger 2.
  The sweep had left none out. The pipeline printed no anchor dropped for a
  keep-clear volume. The deck's roof anchors had `p` at y 2.0, under the
  sweep's floor at 2.138. The cage, the only type that reached into the sweep,
  carries no anchors.
- **Godot import:** no Godot or Blender process was running. Exit 0, with a
  23-line log and no line with `error` or `warning`. It re-imported nothing,
  because the glbs had not changed. `git status` of `game/` is the same before
  and after.
- **Renders:** I rendered again into the same files with the absolute path,
  then stripped the text chunks. The front, side, top and three-quarter views
  are byte-identical to the committed ones. The overlay changed: the wide red
  ring over the cage and the deck is gone (Step 4 describes the new one).

## Fix round 1: the suspension under the game's wheel motion

The task review found that the suspension came apart when the game moved the
wheels. `WheelMotion` (`game/scripts/robots/wheel_motion.gd`) moves each
wheel's whole model: it rolls it about the hub axis, steers it (front wheels)
about the vertical axis through its footprint centre, x ±0.75, and lifts or
drops it by up to 0.15 m. The wishbones, tie rods, rear links and drive
shafts stay on the chassis and the engine. With the old narrow upright the
review measured gaps up to 0.211 m. The left tie rod entered the tyre at full
lock, and the right front tie rod ended in empty air even at rest: the right
wheels are turned copies, so their steering arm landed behind the hub. The
rear wheels carried steering arms with no tie rod, and the rear drive shafts
ended 0.042 m short.

**The change** (`build_r03.py`), after the vehicle's carrier disc:

- **The wheel:** the upright, its ball joints, the steering arm and the
  caliper are gone. All of them stood off the hub axis, so the game would
  have spun them with the wheel. The wheel now carries a round carrier, a
  drum turned about the hub axis from x -0.502 (just inside the wheel's
  cubes) to -0.60, with radius 0.25, a face chamfered to 0.22 and a groove.
  The spindle closes its centre. Nothing on the wheel suggests steering, so
  the turned right wheels and the rear wheels look right.
- **The linkage:** every link ends at |x| 0.495 in a ball joint's housing, a
  short cylinder along x (`link()`). The tube stops inside the housing, so
  no part crosses into the wheel's cubes. The wishbones' joints sit 0.07 m
  above and below the hub's height on its line. The rear links' sit 0.08 m
  above and below, round the drive shaft's boot. The tie rods' joints sit at
  hub height, 0.09 m ahead. The drive shafts end at 0.495 on the hub axis.
  The constants are `LINK_END`, `CARRIER_FACE`, `CARRIER_RADIUS`,
  `LINK_SPREAD`, `REAR_LINK_SPREAD` and `TIE_ROD_DZ`.
- **The front coil-overs:** with the old foot, at x 0.44, the carrier's sweep
  at full lock cut the spring even with the wheel level. Each coil-over now
  stands on a cross bar of the lower arm at x 0.36, on the hub's line. It
  passes between the upper arm's tubes to the tower, which moved to the same
  line. The rear coil-overs stand on the new lower links.
- **The keep-clear volume:** the wheel's `spin_travel` now reaches in to the
  carrier's face (x -0.497), so it covers the rear carriers too. The front
  ones are inside the steering volumes. The volume changed in the layout and
  nothing else did: ports, anchors and hangers are the same (a layout diff
  against `057a65b`).

**The check**, `<scratch>/linkage_motion.py`, reads the saved .blend and
layout and moves the wheel's parts as `WheelMotion` does. It takes each of
the four placements, the right ones turned copies, through steer {-34°, 0,
+34°} (front only; the rear wheels do not steer) and rise {-0.15, 0, +0.15}
m. For each pose it measures four things:

- **Linkage ends:** the gap from each fixed linkage end to the moving wheel's
  parts. An end is the centre of the outermost cap of each linkage island
  near a wheel. It counts as 0 inside a closed moving part, and otherwise as
  the distance to the nearest one. A tube end hidden inside its own housing
  is left out.
- **The tyre:** whether a fixed linkage part enters the moving tyre and
  tread (surface overlap or vertices inside), and their least distance.
- **Crossings:** every fixed chassis or engine part whose surface crosses a
  moving wheel part's surface.
- **Coverage:** every moving wheel vertex outside the base's keep-clear
  volumes.

The check approximates the centre of mass, which decides which wheels steer,
with equal cube masses: R03 has no `.tres` yet. Its front wheels steer either
way.

On the model of `057a65b` the check failed, as the review found:

```text
linkage ends checked: 18; worst gap 0.158 m at ('front right', 0.0, 0.0, 'tie_rods', (0.498, 0.525, -1.7)) (limit 0.03)
fixed linkage entering the tyre: [('front left', -34.0, -0.15, 'tie_rods'), ('front left', -34.0, 0.0, 'tie_rods'), ('front left', -34.0, 0.15, 'tie_rods'), ('front right', 34.0, -0.15, 'tie_rods'), ('front right', 34.0, 0.0, 'tie_rods'), ('front right', 34.0, 0.15, 'tie_rods')]
least distance between fixed linkage and the tyre: 0.005 m at ('front left', -34.0, 0.0, 'tie_rods')
fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
  front_arms x ball_joints: 2 poses, e.g. ['front left -34/+0.15', 'front right -34/+0.15']
  front_dampers x ball_joints: 1 poses, e.g. ['front right -34/-0.15']
  front_dampers x steering_arm: 1 poses, e.g. ['front right -34/-0.15']
  front_springs x ball_joints: 1 poses, e.g. ['front right -34/+0.15']
  front_springs x steering_arm: 1 poses, e.g. ['front right -34/+0.00']
  tie_rods x tyre: 6 poses, e.g. ['front left -34/-0.15', 'front left -34/+0.00', 'front left -34/+0.15']
linkage motion: FAIL
```

(That run had no coverage test yet. I added it after the first fix and tested
it on a copy of the layout with the old hub-centred `spin_travel`, half
length 0.272. It failed with 1224 vertices outside, all on the rear
carriers, e.g. `('rear left', 0.0, -0.15, 'carrier', (-0.502, 0.38, 1.0))`.)

On the fixed model, the raw output (each end listed as `part@(y, dz from the
hub)` and its gap in metres):

```text
> blender -b --factory-startup -P <scratch>/linkage_motion.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
00:00.813  blend            | Read blend: "D:\Repositories\badsworm-workspace\projects\scrap-arena\art\r03\r03.blend"
end gaps (m), per wheel and pose:
  front left steer -34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.012 tie_rods@(0.50,-0.09) 0.015
  front left steer -34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.000
  front left steer -34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.015
  front left steer +0 rise -0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,+0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front left steer +0 rise +0.00: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,+0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front left steer +0 rise +0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,+0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front left steer +34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.012 tie_rods@(0.50,-0.09) 0.014
  front left steer +34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  front left steer +34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,+0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  rear left steer +0 rise -0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.42,+0.00) 0.007 rear_links@(0.58,+0.00) 0.012
  rear left steer +0 rise +0.00: drive_shafts@(0.50,+0.00) 0.011 shaft_boots@(0.50,+0.00) 0.011 rear_links@(0.42,+0.00) 0.007 rear_links@(0.58,+0.00) 0.007
  rear left steer +0 rise +0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.42,+0.00) 0.012 rear_links@(0.58,+0.00) 0.007
  front right steer -34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.012 tie_rods@(0.50,-0.09) 0.014
  front right steer -34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  front right steer -34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.014
  front right steer +0 rise -0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,-0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front right steer +0 rise +0.00: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,-0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front right steer +0 rise +0.15: front_arms@(0.43,+0.00) 0.007 front_arms@(0.57,-0.00) 0.007 tie_rods@(0.50,-0.09) 0.007
  front right steer +34 rise -0.15: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.012 tie_rods@(0.50,-0.09) 0.015
  front right steer +34 rise +0.00: front_arms@(0.43,+0.00) 0.000 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.000
  front right steer +34 rise +0.15: front_arms@(0.43,+0.00) 0.012 front_arms@(0.57,-0.00) 0.000 tie_rods@(0.50,-0.09) 0.015
  rear right steer +0 rise -0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.58,-0.00) 0.012 rear_links@(0.42,+0.00) 0.007
  rear right steer +0 rise +0.00: drive_shafts@(0.50,+0.00) 0.011 shaft_boots@(0.50,+0.00) 0.011 rear_links@(0.58,-0.00) 0.007 rear_links@(0.42,+0.00) 0.007
  rear right steer +0 rise +0.15: drive_shafts@(0.50,+0.00) 0.007 shaft_boots@(0.50,+0.00) 0.007 rear_links@(0.58,-0.00) 0.007 rear_links@(0.42,+0.00) 0.012
linkage ends checked: 14 (tube ends hidden in a housing, left out: 14); worst gap 0.015 m at ('front left', -34.0, -0.15, 'tie_rods', (-0.495, 0.5, -1.59)) (limit 0.03)
fixed linkage entering the tyre: none
least distance between fixed linkage and the tyre: 0.040 m at ('front left', -34.0, -0.15, 'tie_rods')
fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
  front_arms x carrier: 12 poses, e.g. ['front left -34/-0.15', 'front left -34/+0.00', 'front left -34/+0.15']
  tie_rods x carrier: 6 poses, e.g. ['front left -34/-0.15', 'front left -34/+0.00', 'front left -34/+0.15']
moving wheel vertices outside the keep-clear volumes: 0
linkage motion: PASS
```

Exit code 0. The results:

- **Linkage ends:** the worst gap is 0.015 m, under the 0.03 m limit. It is
  at a tie rod's joint at full lock with the wheel fully up or down: the
  front left at -34°, the front right at +34°. At rest every end is 0.007 m
  from the carrier's face. The rear shaft and boot are 0.011 m from it.
- **The tyre:** no fixed linkage part enters it. The least clearance is
  0.040 m, at the front left tie rod at -34° and -0.15 m.
- **Crossings:** only the front arms' joints and the tie rods' joints enter
  the carrier, when the wheel is steered. That is the joint meeting it. No
  damper, spring, bracket or body part crosses a moving part.
- **Coverage:** no moving wheel vertex is outside the keep-clear volumes.

The covering checks, run on this round's build:

- **Build:** exit 0, with the output in Step 2. No triangle is dropped, and
  each type has one piece per cube. A first try dropped 280 chassis and 104
  engine triangles: the slanted tubes' end caps crossed |x| 0.5 into the
  wheels' cubes. The housings fixed that.
- **`verify_base`:** `verify r03: PASS`, with the output in Step 2 and 6
  volumes placed.
- **`<scratch>/check_r03.py`:** exit 0, 18 `PASS` lines and no `FAIL`. They
  are identical to the run above, and the size and anchors are unchanged.
- **Fender:** `<scratch>/tyre_clearance.py` still gives 0.06 m. The fenders
  did not change.
- **Godot import:** no Godot or Blender process was running. Exit 0, with a
  61-line log and no line with `error` or `warning`. It re-imported
  `r03_chassis.glb`, `r03_engine.glb` and `r03_wheel.glb`. The `.import`
  files did not change, and their `[params]` still match
  `vehicle_cabin.glb.import`.
- **Renders:** I rendered the five again with the absolute path and stripped
  the text chunks. The suspension sits behind the wheels and the nose, so
  the views look as before. The overlay's wheel cylinders reach a little
  further in.
- **Close-ups:** uncut, in Blender, of the front left suspension, level and
  at full lock (in `<scratch>`, not committed). The arms run into their
  joints on the carrier's face, and the coil-over passes between the upper
  arm's tubes.

## Open after this task

- **The game does not read R03 yet.** No module types (`.tres`) exist for
  the R03 types, and the game ignores the layout's ports, anchors and
  keep-clear volumes. The import only made Godot's resources for the glbs.
- **The top port's offset.** `p` stands 0.118 m above its cube's face, inside
  the free cell (0, 4, 0) where a weapon's cubes start; the weapon is drawn at
  `p`, so its model starts above its first cell's floor. A riser 0.16 m tall
  would put `p` on the grid face. Before the review, the controller kept the
  seat as it is.
- **The proxies are boxes and a cylinder.** They claim the cubes. Task 4b
  turns proxies into occupancy shapes unless a type has authored ones. From
  the proxies' extents and the parts' coordinates (not measured), these reach
  outside them: the fenders' lips (|x| to 1.14 against 1.0), the front
  valances above y 1.0 over the nose, the rear fenders' tails past z 1.5, the
  tyres' outer 0.09 m, the nerf bars, and the mount box above y 2.0. Task 4b
  will need authored shapes there.
- **The look** is the agent's reading of the reference and of the anti-goals.
  The owner has not seen R03.

## Rework after the owner's review (direction C)

Date: 2026-12-28. Same machine and tools as at the top of this file. Source
revision: `e4e62b4` plus this rework's changes; the commit that adds this
section is the code the results below describe. Commands run from
`projects/scrap-arena/game/`, with `blender`, `godot`, `<card>` and
`<scratch>` as at the top, and `<repo>` for the repository's root. The
rework's check scripts and preview renders are in `<scratch>`; none is in the
repository. Long paths in the outputs are shortened to `...`.

Every result here is an agent check or an agent's look at a Blender render,
not the owner's acceptance.

### The owner's words and choice

- At the review of the Task 5 lineup: "la jeep non mi piace". What failed:
  the overall shape, the proportions, too boxy ("troppo squadrato"), the
  details. "voglio che ricordi un mezzo preso da warhammer 40k".
- Style chosen: "Corazzato gotico": thick sloped plates, rivets, armoured
  hatches, vertical exhaust stacks, arches and buttresses; brutal but well
  built.
- Size and role: "Resta leggero e veloce": the same small, quick class, more
  massive and mean-looking.
- Of three blockout studies the owner picked **C** ("c"). The study's scratch
  script and blend hold C's geometry; I read them and ported the shapes into
  the real build. Neither is in the repository.
- Originality: the spirit of gothic-industrial armour, not a design. R03
  carries no emblem of any franchise: no eagle, skull, faction sign, seal or
  glyph. Its vocabulary is generic: pointed-arch vents, slits and hatches,
  buttresses, riveted sloped plates and crests, organ-pipe stacks, armoured
  pods and guards, a tow chain, the game's own "03" and hazard stripes.

### What the rework builds

- `art/r03/build_r03.py`, rewritten; `art/r03/r03.blend` and
  `art/r03/r03_layout.json` from it.
- `game/data/models/r03/`: `r03_chassis.glb`, `r03_helm.glb`,
  `r03_engine.glb`, `r03_wheel_front.glb`, `r03_wheel_rear.glb`, with
  `.import` files for the three new ones. `r03_cage.glb` and `r03_wheel.glb`
  are gone (the build's `finish` removed them), and so are their `.import`
  files (deleted by hand, as the brief asks).
- `<card>/captures/m2-bases-2r-front.png`, `-side.png`, `-top.png`,
  `-three_quarter.png`, `-overlay.png`.
- Nothing in `art/shared/` changed.

R03 is now a gothic-armoured light raider.

- **Front:** two tall pointed-arch pods stand over small wheels. Each pod is a
  tan band reaching to the floor with a riveted red crest along its middle,
  a hazard panel low on its front, a marker lamp and a valance closing it
  against the hood.
- **Hood and ram:** between the pods runs a long, low coffin hood, ribbed and
  riveted, with lancet vents at its back. A narrow pointed ram juts from
  under the prow plate, which carries the front port.
- **Stacks:** behind the pods, an organ-pipe bank of three stacks rises on
  each flank.
- **Helm:** the closed helm sits behind the hood. It has a raked visor with a
  lancet frame and three lancet slits, a keel along the top, and the top
  port on a riveted plinth on the ridge. Its flanks are walls banded by a
  riveted sill and eave, with a lancet bulkhead hatch, the side port, the
  "03" and a row of pointed vents.
- **Rear:** a tub with a deck hatch carries a riveted guard over each big
  rear wheel. Each guard has a crest, a lip and buttresses down to the
  deck. Behind them stands a tail plate with hazard stripes, tow hooks, a
  hanging chain and tail lamps.
- **Wheels:** blocky tread, a dished rim and a riveted hub.

Slots as on R07 and M04:

- `paint` (rust red in the cel look): the body plates, the crests and the
  buttresses;
- `panel` (tan): the pods' bands, the guards and the keel;
- `steel`: the ram, the wall bands, the guards' lips, the hooks and the
  chain;
- `track`: the vents, louvres, floor, dampers, hazard bars and the pods' lamp
  housings;
- `accent`: the yellow of the hazard panels and the springs.

#### Module types and cubes (design cells)

| Type | Body | Cubes | What |
| --- | --- | --- | --- |
| `r03_wheel_front` | no | 4: x −2, y 0–1, z −4..−3 (left); the right one is a placement turned round at (1, 0, −3) | tyre, rim, hub, carrier |
| `r03_wheel_rear` | no | 6: x −2, y 0–2, z 2–3 (left); the right one turned round at (1, 0, 3) | the same, bigger |
| `r03_helm` | yes | 14: ahead of the core x −1..0, y 1–3, z −1; the roof over and behind it x −1..0, y 3, z 0–2; one flank cube each side, (−2, 1, 0) and (1, 1, 0) | shell, keel, visor, plinth, walls, bands, hatches, vents, numbers, top and side ports |
| `r03_engine` | yes | 22: the tub x −1..0, y 0–2, z 2–4; the guards' tops x −2 and 1, y 3, z 2–3 | tub, deck hatch, rear links and dampers, guards, buttresses, tail plate, chain, rear port |
| `r03_chassis` | yes | 28: hood and floor x −1..0, y 0, z −5..1 and y 1, z −5..−2; the pods' tops x −2 and 1, y 2, z −4..−3; the pipe banks' manifolds (−2, 1, −2) and (1, 1, −2) | hood, ribs, vents, prow plate, ram, pods, front arms, tie rods and dampers, pipe banks, floor |

The core is at (−1, 1, 0) facing −z, cells x −1..0, y 1..2, z 0..1 (x
−0.5..0.5, y 0.5..1.5, z 0..1.0 m): inside the helm, behind the hood, ahead
of the rear wheels' cells.

#### Size, measured on the built model over every placement

```text
size with the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
size without the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
```

- The base is 4.76 m from the ram's tip to the tow hooks and 2.60 m wide over
  the rear guards' rivets. The pipe tops stand 1.97 m above the ground. The
  brief asks for about 4.6, 2.5 and 2.0 m (see the deviations).
- Front wheels: radius 0.45 m, 0.40 m wide, hubs at (±0.85, 0.5, −1.5).
- Rear wheels: radius 0.70 m, 0.56 m wide, hubs at (±0.96, 0.75, 1.5).
- Every tyre's lowest point is 0.05 m above the ground, as on R07.
- Wheelbase 3.0 m; track 1.70 m at the front, 1.92 m at the rear.
- Helm: the visor rakes from (z −0.745, y 1.015) to the ridge at (0.04,
  1.82); the ridge runs to z 0.82, and the back slopes to (1.45, 1.60).

#### Ports (design space)

| Port | Type, cell | p | n | Where |
| --- | --- | --- | --- | --- |
| top | `r03_helm` (0, 3, 1) | (0, 1.88, 0.61) | +y | on the plinth on the ridge, behind the pipe banks and above the visor; p is 0.12 m below its cube's top face |
| front | `r03_chassis` (0, 1, −5) | (0, 0.6, −2.32) | −z | on the prow plate, over the ram |
| left, right | `r03_helm` (−2, 1, 0), (1, 1, 0) | (∓0.62, 0.72, 0.25) | ∓x | on the flank walls, between the hatch and the "03" |
| rear | `r03_engine` (0, 2, 4) | (0, 1.04, 2.2) | +z | on the tub's back, over the tail plate |

#### Skin

Generated by the pipeline on the three body types; `check_r03.py` lists
them:

```text
anchors r03_helm: face 4, roof 2
  face face_1_0_0_-x cell (-1, 1, -1) p (-0.5, 0.75, -0.25) n [-1.0, 0.0, 0.0] offset 0.144
  face face_1_1_0_-x cell (-1, 2, -1) p (-0.5, 1.25, -0.25) n [-1.0, 0.0, 0.0] offset 0.12
  roof roof_1_2_1_+y cell (-1, 3, 0) p (-0.25, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.254
  face face_2_0_0_+x cell (0, 1, -1) p (0.5, 0.75, -0.25) n [1.0, 0.0, 0.0] offset 0.144
  face face_2_1_0_+x cell (0, 2, -1) p (0.5, 1.25, -0.25) n [1.0, 0.0, 0.0] offset 0.12
  roof roof_2_2_1_+y cell (0, 3, 0) p (0.25, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.254
anchors r03_engine: face 2, hanger 2, roof 6
  roof roof_0_3_0_+y cell (-2, 3, 2) p (-0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.295
  roof roof_0_3_1_+y cell (-2, 3, 3) p (-0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.295
  face face_1_1_2_+z cell (-1, 1, 4) p (-0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  roof roof_1_2_1_+y cell (-1, 2, 3) p (-0.25, 1.5, 1.75) n [0.0, 1.0, 0.0] offset -0.005
  face face_2_1_2_+z cell (0, 1, 4) p (0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  roof roof_2_2_1_+y cell (0, 2, 3) p (0.25, 1.5, 1.75) n [0.0, 1.0, 0.0] offset -0.005
  roof roof_3_3_0_+y cell (1, 3, 2) p (0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.295
  roof roof_3_3_1_+y cell (1, 3, 3) p (0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.295
  hanger rear_left cell (-2, 3, 3) p (-1.28, 1.709, 1.55) n [-1.0, 0.0, 0.0] offset 0.0
  hanger rear_right cell (1, 3, 3) p (1.28, 1.709, 1.55) n [1.0, 0.0, 0.0] offset 0.0
anchors r03_chassis: face 6, hanger 2
  face face_0_2_1_+x cell (-2, 2, -4) p (-0.5, 1.25, -1.75) n [1.0, 0.0, 0.0] offset 0.26
  face face_0_2_2_+x cell (-2, 2, -3) p (-0.5, 1.25, -1.25) n [1.0, 0.0, 0.0] offset 0.26
  face face_1_0_3_-y cell (-1, 0, -2) p (-0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_2_0_3_-y cell (0, 0, -2) p (0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_3_2_1_-x cell (1, 2, -4) p (0.5, 1.25, -1.75) n [-1.0, 0.0, 0.0] offset 0.26
  face face_3_2_2_-x cell (1, 2, -3) p (0.5, 1.25, -1.25) n [-1.0, 0.0, 0.0] offset 0.26
  hanger front_left cell (-2, 2, -3) p (-1.08, 1.46, -1.45) n [-1.0, 0.0, 0.0] offset 0.0
  hanger front_right cell (1, 2, -3) p (1.08, 1.46, -1.45) n [1.0, 0.0, 0.0] offset 0.0
```

- The helm's two roof anchors seat on the shell's top over the core, at
  y 1.746.
- There is a hanger over each wheel, on its outer face: the front ones on the
  pods' outer bands near the top, the rear ones on the guards' outer lips.
  None is inside a keep-clear volume (`verify_base`'s keep-clear check,
  below).

#### Keep-clear volumes (design space)

- Front wheel, on `r03_wheel_front`:
  - 27 cylinders `tyre_<steer>_<rise>`: the tyre at 9 steer angles from −34°
    to +34° and 3 rises (−0.15, 0, +0.15 m). Each is grown to cover the
    steps between samples: radius 0.519, half-length 0.245.
  - One vertical `carrier` cylinder about the steering axis (x ±0.75,
    z −1.5), radius 0.357, y 0.09–0.91. It holds the carrier swinging at
    full lock and travel.
- Rear wheel, on `r03_wheel_rear`:
  - `tyre`, along x round the hub, radius 0.86, x 0.65–1.27 out from the
    middle;
  - `carrier`, along x, radius 0.41, x 0.498–0.65.
- `verify_base` places 60 volumes over the four wheel placements.

#### Occupancy (authored, Task 4b)

Every type has authored hulls of 32 corners each (the limit is 64), from its
parts and its port markers:

- the chassis has 20: the hood in three lengths, the floor, and each side's
  front suspension, pod (six arcs) and pipe bank;
- the engine has 12: each guard in five arcs, the tub and the tail;
- the helm has 7: each flank, and the shell in five lengths;
- each wheel has one.

`verify_base`'s `occupancy present` and `occupancy contains` lines are below.

### Deviations from the brief

1. **Wheel radii 0.45 m front and 0.70 m rear, with hubs at 0.5 m and
   0.75 m**, not 0.40 and 0.60. The controller ruled it, for three reasons:
   - the game's spin and steering centre stays on each wheel's footprint
     centre, the middle of its cubes: y 0.5 for the two-cube-high front
     wheel, 0.75 for the three-cube-high rear one;
   - it stays close to C's ratio of small front to big rear wheels;
   - every tyre stands 0.05 m off the floor, as on R07, which the owner has
     approved.
2. **The core sits just ahead of the rear wheels' cells (z 0–1.0), and the
   helm moves about 0.3 m forward.** Its visor starts at z −0.745, the ridge
   is 1.82 m high, and the helm stays behind the middle of the wheelbase. The
   hood still runs from the prow at z −2.28 to z −0.5. Why: the rear wheels'
   cells take z 1.0–2.0 beside the tub, and the core must not sit under the
   hood. *The figures of this deviation are wrong: see "Deviation 2,
   corrected" under "Fix round 1 of the rework" below. Fix round 2
   moves the core and the helm back one cell: see "Deviations,
   updated" under "Fix round 2 of the rework".*
3. **The rear keep-clear is two cylinders**, the tyre's and the carrier's.
   Together they cover all of the wheel's travel: no vertex of the moving
   wheel is outside them (clearance check, below). Why: a single cylinder of
   the tyre's radius reaching in to the carrier would swallow the tub's side
   and the links' brackets.
4. **`r03_helm` is a body type.** It carries the top and side ports and its
   own face and roof anchors, the cage's role on the old R03. The brief's
   anchors on `r03_chassis` and `r03_engine` are there too.
5. **The rear wheel is two cells long and three high, and its tyre
   overhangs into unclaimed cells.** The tyre runs z 0.8–2.2 and x 0.68–1.24
   out from the middle, against cells z 1.0–2.0 and x 0.5–1.0. The proxy
   claims the cubes the tyre fills by 0.6 or more. The overhang stays in the
   wheel's glb, in the piece of its nearest cube.
6. **No shared change.** `art/shared/` is untouched, and
   `art/shared/tests/test_base_pipeline.py` passes (below).
7. **The base is 4.76 m long and 2.60 m wide**, against about 4.6 and 2.5 m.
   - Width: the rear tyres alone span 2.48 m (hubs at ±0.96, 0.28 m
     half-width, from the radius ruling). The guards that cover them reach
     ±1.28 m, and their rivets ±1.30 m.
   - Length: the 3.0 m wheelbase, plus the rear tyre (to z 2.2), the tail
     plate and the hooks (to 2.36). At the front, the tyre reaches −1.95, the
     prow −2.28 and the ram −2.40.
8. **The front wheel's keep-clear is 27 tyre cylinders plus a carrier
   cylinder on the wheel type**, sampled over steer and rise. The brief says
   only that each wheel type's keep-clear covers its own motion. The
   clearance check moves the wheel through 17 steer angles by 7 rises, and it
   stays inside them.
9. **The front linkage's ends lie inside the front carrier's keep-clear.**
   The arms' and tie rods' ball joints meet the carrier's face at x ±0.495,
   0.25 m from the steering axis. That puts them inside the carrier cylinder
   (radius 0.357), by up to 0.10 m. These are the joints themselves, as on
   R07 and the old R03. No other part of any other type enters a wheel's
   keep-clear. The rear links end at x ±0.495, outside the rear carrier
   cylinder, which starts at 0.498.
10. **The pipe stacks stand in cells no type claims**: x 0.5–1.0 each side,
    y 1.0–2.0, z −1.0..−0.5. Only the manifolds' cubes (y 0.5–1.0) are the
    chassis's. Why: the helm's visor also reaches into those cells. In the
    first build the chassis's pipe-bank proxy claimed them, and the cut
    dropped the helm's triangles there.

### Step 1: the preview

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py -- --preview=<scratch>/r03r/preview
rendered ...\preview\r03-front_left.png
rendered ...\preview\r03-rear_right.png
rendered ...\preview\r03-side.png
rendered ...\preview\r03-front.png
```

Exit 0: four views of the uncut model. I looked at them after the first draft;
what they showed and what changed is under "Findings on the way". I judged the
later rounds on cel renders of the built model, made with Step 4's command
into `<scratch>`.

### Step 2: build and verify

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py
r03_wheel_front: 4 cubes, placements: 2
r03_wheel_rear: 6 cubes, placements: 2
r03_helm: 14 cubes, placements: 1
r03_engine: 22 cubes, placements: 1
r03_chassis: 28 cubes, placements: 1
r03_wheel_front: 4 pieces for 4 cubes, 6444 triangles, 0 triangles dropped
r03_wheel_rear: 6 pieces for 6 cubes, 7912 triangles, 0 triangles dropped
r03_helm: 14 pieces for 14 cubes, 18480 triangles, 0 triangles dropped
r03_engine: 22 pieces for 22 cubes, 19518 triangles, 0 triangles dropped
r03_chassis: 28 pieces for 28 cubes, 27422 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r03\r03_layout.json
saved ...\projects\scrap-arena\art\r03\r03.blend
r03_wheel_front: {'cubes': 4, 'pieces': 4, 'triangles': 6444, 'dropped_triangles': 0}
r03_wheel_rear: {'cubes': 6, 'pieces': 6, 'triangles': 7912, 'dropped_triangles': 0}
r03_helm: {'cubes': 14, 'pieces': 14, 'triangles': 18480, 'dropped_triangles': 0}
r03_engine: {'cubes': 22, 'pieces': 22, 'triangles': 19518, 'dropped_triangles': 0}
r03_chassis: {'cubes': 28, 'pieces': 28, 'triangles': 27422, 'dropped_triangles': 0}
```

Exit 0. I left out the glTF exporter's `INFO` lines; it printed no `WARNING`.
The first build of the new types also printed:

```text
removed r03_cage.glb, which this build did not write
removed r03_wheel.glb, which this build did not write
```

I ran the build a second time. It gave byte-identical glbs (`sha1sum -c` on
the five: `OK` each) and the same layout.

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
Warning: Library file, loading empty scene
PASS r03_wheel_front: r03_wheel_front.glb has one piece per cube (cubes: 4)
PASS r03_wheel_rear: r03_wheel_rear.glb has one piece per cube (cubes: 6)
PASS r03_helm: r03_helm.glb has one piece per cube (cubes: 14)
PASS r03_engine: r03_engine.glb has one piece per cube (cubes: 22)
PASS r03_chassis: r03_chassis.glb has one piece per cube (cubes: 28)
PASS cubes: no cube belongs to two types (cubes placed: 84)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, 0) facing (0, 0, -1), on the core cells
PASS r03_wheel_front: 0 of the 6444 triangles cut are dropped (0.00%, limit 1%)
PASS r03_wheel_rear: 0 of the 7912 triangles cut are dropped (0.00%, limit 1%)
PASS r03_helm: 0 of the 18480 triangles cut are dropped (0.00%, limit 1%)
PASS r03_engine: 0 of the 19518 triangles cut are dropped (0.00%, limit 1%)
PASS r03_chassis: 0 of the 27422 triangles cut are dropped (0.00%, limit 1%)
PASS port r03_helm/top: 0.001 m from a solid surface of r03_helm (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r03_helm/left: 0.000 m from a solid surface of r03_helm (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_helm/right: 0.000 m from a solid surface of r03_helm (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_engine/rear: 0.000 m from a solid surface of r03_engine (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/front: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS r03_wheel_front: no anchors to measure
PASS r03_wheel_rear: no anchors to measure
PASS r03_helm: 6 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_engine: 10 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_chassis: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS anchor seats on own type: r03_helm: the seat probes of its 6 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_engine: the seat probes of its 10 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_chassis: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 60)
PASS occupancy present: r03_wheel_front: 1 shape (wheel 32 points)
PASS occupancy present: r03_wheel_rear: 1 shape (wheel 32 points)
PASS occupancy present: r03_helm: 7 shapes (flank_left 32 points, flank_right 32 points, shell_0 32 points, shell_1 32 points, shell_2 32 points, shell_3 32 points, shell_4 32 points)
PASS occupancy present: r03_engine: 12 shapes (guard_left_0 32 points, guard_left_1 32 points, guard_left_2 32 points, guard_left_3 32 points, guard_left_4 32 points, guard_right_0 32 points, guard_right_1 32 points, guard_right_2 32 points, guard_right_3 32 points, guard_right_4 32 points, tub 32 points, tail 32 points)
PASS occupancy present: r03_chassis: 20 shapes (hood_0 32 points, hood_1 32 points, hood_2 32 points, floor 32 points, front_suspension_left 32 points, pod_left_0 32 points, pod_left_1 32 points, pod_left_2 32 points, pod_left_3 32 points, pod_left_4 32 points, pod_left_5 32 points, pipes_left 32 points, front_suspension_right 32 points, pod_right_0 32 points, pod_right_1 32 points, pod_right_2 32 points, pod_right_3 32 points, pod_right_4 32 points, pod_right_5 32 points, pipes_right 32 points)
PASS occupancy contains: r03_wheel_front: the 1592 vertices of its 13 parts lie inside its 1 hull within 0.02 m; none lies outside them
PASS occupancy contains: r03_wheel_rear: the 1784 vertices of its 13 parts lie inside its 1 hull within 0.02 m; the farthest, (-0.24, 0.281, 0.583) of r03_wheel_rear.tyre, is 0.000 m out
PASS occupancy contains: r03_helm: the 6591 vertices of its 31 parts lie inside its 7 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_engine: the 5782 vertices of its 31 parts lie inside its 12 hulls within 0.02 m; the farthest, (-0.28, 1.299, -0.281) of r03_engine.guards, is 0.003 m out
PASS occupancy contains: r03_chassis: the 7352 vertices of its 32 parts lie inside its 20 hulls within 0.02 m; the farthest, (0.76, 1.107, 1.511) of r03_chassis.pod_valances, is 0.000 m out
PASS triangles: the base is drawn with 94132 triangles (budget 120000)
verify r03: PASS
```

Exit 0.

### Checks of my own

#### The wheels under the game's motion: clearance

`<scratch>/r03r/linkage_motion_r03.py`, adapted from R07's, moves each wheel
type's parts as `WheelMotion` does. Wheels ahead of the centre of mass steer
about the vertical axis through the footprint centre; every wheel then
rises. Per placement it checks:

1. the moving wheel's vertices against its own keep-clear volumes;
2. the other types' parts against the wheel's volumes, their surfaces
   sampled every 0.012 m;
3. the fixed linkage ends' gaps to the moving carrier (limit 0.03 m);
4. which surfaces cross;
5. the moving tyre's least clearance to every fixed part.

The left wheels run 17 steer angles by 7 rises, the right ones 3 by 3.

```text
> blender -b --factory-startup -P <scratch>/r03r/linkage_motion_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
centre of mass z, equal cube masses: +0.202 m over 84 cubes
linkage ends: 14 (tube ends hidden in a housing, left out: 14)
=== r03_wheel_front ===
r03_wheel_front left: footprint centre (-0.75, 0.5, -1.5), steers: True, poses 17 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (-0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (-0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0263 m at (21.25, 0.0, 'front_tie_rods', (-0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 84 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
     front_tie_rods x carrier: 56 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (-34.0/-0.150), front_arms 0.100 (-34.0/+0.150), front_springs 0.125 (-34.0/+0.050), front_dampers 0.137 (-34.0/-0.150), hood_rivets 0.143 (-34.0/-0.150), hood_ribs 0.147 (-34.0/-0.050), hood 0.149 (-34.0/-0.050), front_damper_shafts 0.153 (-34.0/+0.100), pod_valances 0.164 (-34.0/+0.100), front_brackets 0.164 (-34.0/+0.150), pod_bands 0.167 (-34.0/+0.150), pod_crests 0.222 (-34.0/+0.150), pod_hazard 0.227 (-34.0/-0.150), pod_lamp_housings 0.229 (-25.5/+0.150), pod_hazard_bars 0.237 (-34.0/-0.100)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_front right: footprint centre (0.75, 0.5, -1.5), steers: True, poses 3 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0146 m at (34.0, -0.15, 'front_tie_rods', (0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (-34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 6 poses, e.g. ['-34.0/-0.150', '-34.0/+0.000', '-34.0/+0.150']
     front_tie_rods x carrier: 3 poses, e.g. ['+34.0/-0.150', '+34.0/+0.000', '+34.0/+0.150']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (+34.0/-0.150), front_arms 0.100 (+34.0/+0.150), front_springs 0.125 (+34.0/+0.000), front_dampers 0.137 (+34.0/+0.000), hood_rivets 0.143 (-34.0/+0.150), hood_ribs 0.147 (+34.0/+0.150), hood 0.149 (-34.0/+0.000), front_damper_shafts 0.153 (+34.0/+0.150), pod_valances 0.164 (-34.0/+0.150), front_brackets 0.164 (+34.0/+0.150), pod_bands 0.167 (+34.0/+0.150), pod_crests 0.222 (-34.0/+0.150), pod_hazard 0.227 (+34.0/-0.150), pod_hazard_bars 0.237 (+34.0/+0.000), pod_lamp_housings 0.240 (+34.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
=== r03_wheel_rear ===
r03_wheel_rear left: footprint centre (-0.75, 0.75, 1.5), steers: False, poses 1 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0119 m at (0.0, -0.15, 'rear_links', (-0.495, 0.83, 1.5)) (limit 0.03); worst rim gap 0.0310 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.036 (+0.0/+0.150), wall_bands 0.042 (+0.0/-0.050), shell 0.060 (+0.0/+0.050), walls 0.060 (+0.0/-0.150), tail_plate 0.111 (+0.0/-0.150), numbers 0.125 (+0.0/+0.000), guards 0.125 (+0.0/+0.150), guard_webs 0.148 (+0.0/+0.150), buttresses 0.153 (+0.0/+0.150), tail_rivets 0.165 (+0.0/+0.050), guard_rivets 0.175 (+0.0/+0.150), guard_crests 0.180 (+0.0/+0.150), guard_lips 0.182 (+0.0/+0.150), bulkhead 0.185 (+0.0/-0.150), floor 0.185 (+0.0/-0.150), tub_rivets 0.188 (+0.0/-0.050), rear_brackets 0.190 (+0.0/-0.150), tub 0.190 (+0.0/-0.150), rear_springs 0.196 (+0.0/-0.150), tail_hazard 0.196 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.100), wall_vents 0.208 (+0.0/+0.150), rear_damper_shafts 0.221 (+0.0/-0.150), tail 0.241 (+0.0/+0.150), rear_dampers 0.248 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_rear right: footprint centre (0.75, 0.75, 1.5), steers: False, poses 1 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0119 m at (0.0, -0.15, 'rear_links', (0.495, 0.83, 1.5)) (limit 0.03); worst rim gap 0.0310 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.036 (+0.0/+0.150), wall_bands 0.042 (+0.0/+0.000), shell 0.060 (+0.0/+0.150), walls 0.060 (+0.0/-0.150), tail_plate 0.111 (+0.0/-0.150), numbers 0.125 (+0.0/+0.000), guards 0.125 (+0.0/+0.150), guard_webs 0.148 (+0.0/+0.150), buttresses 0.153 (+0.0/+0.150), tail_rivets 0.166 (+0.0/+0.000), guard_rivets 0.175 (+0.0/+0.150), guard_crests 0.180 (+0.0/+0.150), guard_lips 0.182 (+0.0/+0.150), bulkhead 0.185 (+0.0/-0.150), floor 0.185 (+0.0/-0.150), tub_rivets 0.188 (+0.0/+0.000), tub 0.190 (+0.0/+0.150), rear_brackets 0.190 (+0.0/-0.150), rear_springs 0.195 (+0.0/-0.150), tail_hazard 0.196 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.150), wall_vents 0.208 (+0.0/+0.150), rear_damper_shafts 0.221 (+0.0/-0.150), tail 0.241 (+0.0/+0.150), rear_dampers 0.248 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
linkage motion r03: PASS
```

Exit 0. In short:

- No vertex of a moving wheel leaves its own keep-clear.
- The only other-type parts inside a wheel's keep-clear are the front arms
  and tie rods, at their ball joints in the carrier cylinder (deviation 9).
  The same joints against the carrier are the only surfaces that cross a
  moving wheel's.
- No fixed part crosses a moving tyre. The tightest are the front tie rods,
  0.056 m away at full lock and full droop. At the rear, the helm's wall
  rivets come within 0.036 m and its wall bands within 0.042 m of the tyre's
  inner face; the rear wheels do not steer.

#### Contact

```text
> blender -b --factory-startup -P <scratch>/t4b/contact.py -- ../art/r03/r03.blend r03
parts 120
PASS r03_chassis: its 32 parts are connected within 0.005 m
PASS r03_engine: its 31 parts are connected within 0.005 m
PASS r03_helm: its 31 parts are connected within 0.005 m
PASS r03_wheel_front: its 13 parts are connected within 0.005 m
PASS r03_wheel_rear: its 13 parts are connected within 0.005 m
PASS base: all 120 parts are connected within 0.01 m
seam r03_chassis.hood - r03_helm.chin 0.0060 m
seam r03_chassis.front_arms - r03_wheel_front.carrier 0.0070 m
seam r03_chassis.front_tie_rods - r03_wheel_front.carrier 0.0070 m
seam r03_chassis.hood - r03_helm.shell 0.0070 m
seam r03_engine.bulkhead - r03_helm.tail 0.0070 m
seam r03_engine.rear_links - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.shaft_boots - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.tub - r03_helm.tail 0.0070 m
seam r03_engine.guards - r03_helm.wall_vents 0.0080 m
seam r03_engine.drive_shafts - r03_wheel_rear.carrier 0.0091 m
contact r03: PASS
```

Exit 0: nothing floats, and the types meet at their seams.

#### Ports, hangers, links to the core, stale glbs

```text
> blender -b --factory-startup -P <scratch>/check_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend data/models/r03
PASS port r03_helm/top: cell (0, 3, 1) is r03_helm, p (0.0, 1.88, 0.61) within the face across: True, offset from the grid face -0.120 m, cell beyond n (0, 4, 1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_top_ring
PASS port r03_helm/left: cell (-2, 1, 0) is r03_helm, p (-0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (-3, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_left_ring
PASS port r03_helm/right: cell (1, 1, 0) is r03_helm, p (0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (2, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_right_ring
PASS port r03_engine/rear: cell (0, 2, 4) is r03_engine, p (0.0, 1.04, 2.2) within the face across: True, offset from the grid face -0.300 m, cell beyond n (0, 2, 5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_engine.port_rear_ring
PASS hanger r03_engine/rear_left: cell (-2, 3, 3) is r03_engine, p (-1.28, 1.709, 1.55) within the face across: True, offset from the grid face +0.280 m, cell beyond n (-3, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_engine/rear_right: cell (1, 3, 3) is r03_engine, p (1.28, 1.709, 1.55) within the face across: True, offset from the grid face +0.280 m, cell beyond n (2, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS port r03_chassis/front: cell (0, 1, -5) is r03_chassis, p (0.0, 0.6, -2.32) within the face across: True, offset from the grid face -0.180 m, cell beyond n (0, 1, -6) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_chassis.port_front_ring
PASS hanger r03_chassis/front_left: cell (-2, 2, -3) is r03_chassis, p (-1.08, 1.46, -1.45) within the face across: True, offset from the grid face +0.080 m, cell beyond n (-3, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_chassis/front_right: cell (1, 2, -3) is r03_chassis, p (1.08, 1.46, -1.45) within the face across: True, offset from the grid face +0.080 m, cell beyond n (2, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS link r03_wheel_front@(-2, 0, -4): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_front@(1, 0, -3): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_rear@(-2, 0, 2): shares a face with ['r03_engine@(-2, 0, 2)']
PASS link r03_wheel_rear@(1, 0, 3): shares a face with ['r03_engine@(-2, 0, 2)']
PASS link r03_chassis@(-2, 0, -5): shares a face with ['core@(-1, 1, 0)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, -1)', 'r03_wheel_front@(-2, 0, -4)', 'r03_wheel_front@(1, 0, -3)']
PASS link r03_helm@(-2, 1, -1): shares a face with ['core@(-1, 1, 0)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_engine@(-2, 0, 2): shares a face with ['core@(-1, 1, 0)', 'r03_chassis@(-2, 0, -5)', 'r03_helm@(-2, 1, -1)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
PASS link core@(-1, 1, 0): shares a face with ['r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, -1)']
size with the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
size without the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
PASS glbs in r03: ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb'], expected ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb']
```

Exit 0. The script also prints the anchor list shown under "Skin" above.

#### Valid meshes in the glbs

`<scratch>/r03r/piece_validity.py` cuts every type as the build does and
looks for duplicate faces in each piece. On the final build it found none, and
the exporter printed no `is not valid` warning. "Findings on the way"
describes the earlier warnings.

#### The shared pipeline's test

```text
> blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py -- <scratch>/r03r/pipeline-test
...
base pipeline: PASS
```

Exit 0, with 52 lines starting `PASS` and none starting `FAIL`. The indented
`FAIL` lines in its output are the fixtures' failures, which the test expects.

### Step 3: the Godot import

I deleted `data/models/r03/r03_cage.glb.import` and `r03_wheel.glb.import`
before the first import. The import after the final build:

```text
> godot --headless --path . --editor --quit
[   0% ] _update_scan_actions | r03_chassis.glb
[  16% ] _update_scan_actions | r03_engine.glb
[  33% ] _update_scan_actions | r03_helm.glb
[  50% ] _update_scan_actions | r03_wheel_front.glb
[  66% ] _update_scan_actions | r03_wheel_rear.glb
[   0% ] reimport | r03_chassis.glb
[  25% ] reimport | r03_engine.glb
[  50% ] reimport | r03_helm.glb
```

- These are all of the log's lines about `r03`, with the log's colour codes
  left out.
- Exit 0, and no line of the log contains "error" or "warn".
- Godot reimported only the three glbs that had changed since the import
  before. The wheels' glbs had not changed, and that earlier import had made
  their `.import` files.
- The `[params]` of all five `.import` files match those of
  `data/models/vehicle/vehicle_cabin.glb.import`.
- A search for "r03" in `game/scripts`, `scenes`, `tests` and `data/modules`
  finds nothing.

### Step 4: the renders

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r03/r03.blend <repo>/<card>/captures m2-bases-2r --overlay
rendered ...\captures\m2-bases-2r-front.png
rendered ...\captures\m2-bases-2r-side.png
rendered ...\captures\m2-bases-2r-top.png
rendered ...\captures\m2-bases-2r-three_quarter.png
rendered ...\captures\m2-bases-2r-overlay.png
```

Exit 0, written to the absolute output folder. I removed each PNG's text
chunks: seven each, among them Blender's stamp with the .blend's path.
`<scratch>/t4b/png_chunks.py` then finds none in any of the five. All five are
Blender renders, not the game.

![R03 from the front left and above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-three_quarter.png)

`<card>/captures/m2-bases-2r-three_quarter.png`, Blender render, not the
game.

- **Front:** the two tan pointed pods lead. Each has its red riveted crest, a
  lamp on the front and a hazard panel low on the front, with the small
  wheel tucked under. Between them sits the prow plate with the front port's
  marker, the ram below.
- **Middle:** behind the pods stand the organ-pipe banks and the red helm. The
  visor shows its three lancet slits under the frame, and the top port's
  plinth sits on the ridge.
- **Flank:** the sill and eave bands, the pointed vents, the side port's
  marker, the "03" and the hatch's pointed frame.
- **Rear:** the tan guards with their crests over the big wheels.

![R03 from the left](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-side.png)

`<card>/captures/m2-bases-2r-side.png`, Blender render, not the game. The
profile reads small front, big rear.

- **Front:** the pod is a pointed arch over the front tyre, riveted along its
  rim. The pipe bank behind it is three stacks of rising height on a
  manifold.
- **Helm:** the rake climbs from the hood to a short ridge with the plinth on
  top, and the back falls behind it.
- **Flank:** the eave and the sill band it. Between them sit pointed
  vents, the hatch's lancet frame, the side port and the "03", clear of the
  rear tyre.
- **Rear:** the guard arcs over the big tyre with its lip and rivets, and the
  tail plate stands at the back.
- Both tyres sit just off the ground line.

![R03 from the front](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-front.png)

`<card>/captures/m2-bases-2r-front.png`, Blender render, not the game.

- **Pods:** their faces with crests and lamps, and the hazard panels low
  down.
- **Centre:** the prow plate with the front port, the ram's point under it.
- **Above:** between and above the pods, the hood's ribs, the visor with its
  three lancet slits, the helm's shoulders and the plinth.
- **Behind:** the pipe stacks rise on either side of the helm, with the rear
  guards behind them and the tyres below.

![R03 from above](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-top.png)

`<card>/captures/m2-bases-2r-top.png`, Blender render, not the game. From
front to back:

- the pods' tan tops with their crests and lamps;
- the hood between them with its ribs and three vents;
- the stacks' caps at the helm's front corners;
- the helm's top with the visor's slits, the keel and the top port;
- the guards' tops with their crests;
- the tub's deck hatch with two lancet louvres, and the tail plate.

![R03's overlay: occupancy, ports, anchors and keep-clear volumes](../../../workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-overlay.png)

`<card>/captures/m2-bases-2r-overlay.png`, Blender render, not the game. The
three-quarter view with the overlay:

- green occupancy hulls round the pods in arcs, the hood, the pipe banks,
  the helm's shell and flanks, and the guards;
- orange port glyphs on the plinth (up), the prow plate (forward) and the
  left flank (left);
- cyan anchors on the helm top, the guards' tops, the deck, the pods and the
  hangers;
- red keep-clear wireframes: the front wheel's fan of steered tyre cylinders,
  and the rear wheel's tyre cylinder close round the tyre.

#### What floats, reads as a box, or clutters

- **Floats:** nothing in the five renders, and the contact check passes.
- **Reads as a box:**
  - From the front and from above, the pods are still two tall flat-faced
    slabs: a pointed arch shows its full width end-on. The crests, lamps and
    hazard panels break them up.
  - In the side view the helm's flank is a large red panel between the pod
    and the guard. The bands, vents, hatch and number break it up, but it is
    the plainest part.
- **Clutters:** no. The busiest view is the three-quarter, where the pipe
  stacks and the visor meet. The rivet rows are regular and sparse.
- **Reads as C, not a buggy:** the helm is closed, and the plating runs
  unbroken from the pods to the tail. The ram, the pointed pods and the
  stacks give the study's silhouette, not an open frame with a cage.
- **No copied design or emblem:** only pointed arches, rivets, crests,
  stripes and the number. No eagle, skull, seal, glyph or faction sign.
- **Cel look:** the same palette and ink as R07 and M04 in the lineup below:
  rust red paint, tan panels, dark steel, yellow hazard stripes.

#### The lineup (re-rendered, not committed)

```text
> blender -b --factory-startup -P <scratch>/t5/lineup.py -- <repo>/projects/scrap-arena/art <repo>/<card>/captures m2-bases-5-lineup
rendered ...\captures\m2-bases-5-lineup.png
LINEUP png {"file": "m2-bases-5-lineup.png", "text_chunks_removed": 7}
rendered ...\captures\m2-bases-5-lineup-side.png
LINEUP png {"file": "m2-bases-5-lineup-side.png", "text_chunks_removed": 7}
```

Exit 0. The run overwrote the uncommitted `m2-bases-5-lineup.png` and
`m2-bases-5-lineup-side.png`; Task 5 commits them. In both, R03 stands third,
between the tank and R07. It is the smallest and lowest machine in the row;
its pods and stacks read at that distance, and all four wheels are on the
floor. In the side view its profile (pointed pod, stacks, rake, big rear
wheel under the guard) sits lower than the tank's hull and R07's cab. The
look matches its neighbours.

### Findings on the way

- **The keel read as a pole.** In the first preview the keel ran up the
  visor from the hood and stood out from the rake as a thin rod. It now
  starts at z −0.06, by the ridge's front, and runs along the top.
- **The helm was boxy, the guards thin and the walls flat.**
  - The helm's section now has rounder shoulders.
  - The rear guards are now circular, with a lip and a crest.
  - The pods have crests, and the flanks have a sill, an eave and a row of
    pointed vents.
  - The "03" moved forward to z 0.45–0.77, out from behind the rear tyre in
    the side view.
- **The helm's rake had jagged edges.** The shell's sections were resampled
  from clipped outlines of changing shape, so their vertices slid from
  station to station. Now every section keeps one fixed list of points, and
  the ones above the rake are spread evenly along it, from where the profile
  crosses it to the ridge. An earlier fix moved those points onto one
  another instead; they folded and left duplicate faces in the cut (below).
- **The cut dropped triangles.** The first full build dropped 1000 of the
  helm's triangles, 232 of the engine's and 16 of the chassis's.
  `<scratch>/r03r/drops.py` and `drops_cut.py` (the second cuts as
  `verify_base` does) showed where:
  - the helm's visor reached into the cubes above the pipe banks' manifolds,
    which the chassis claimed; the pipe banks' proxy now claims only the
    manifolds' cubes (deviation 10);
  - the tub's side rivets stood in the rear wheels' cubes; they now sit at
    x ±0.476;
  - the helm's walls and chin started on the hood's back at z −0.5; they now
    start at −0.498, and the hood ends at −0.502;
  - the helm's bottom lay on y 1.0, the deck hatch's front on z 1.5 and a
    hood vertex on x 0.5; each is now a few millimetres off its grid line.

  The build now drops nothing.
- **Invalid meshes in the glbs.** The glTF exporter warned `Mesh
  r03_helm.cell_… is not valid, and may be exported wrongly` for nine helm
  pieces and two chassis pieces in the first build.
  `<scratch>/r03r/piece_validity.py` traced them to duplicate faces: the
  boolean cut turns parts' faces that lie on one another into duplicates.
  The contacts were:
  - the walls' inner faces on the shell's notch and on the chin;
  - the walls', bands' and shell's ends at the same z;
  - the hatch frames and numbers flat on the walls;
  - the tail's bottom on the shell's;
  - the plinth's top on the keel and the top port's plate;
  - the pod lamps' lenses on their housings;
  - the folded points of the rake (above).

  These parts now overlap or stand a few millimetres apart:
  - the walls start at x ±0.512 and the chin reaches ±0.522;
  - the ends sit at z 0.990–0.997;
  - the frames and numbers are sunk 3 mm;
  - the plinth's top stands 4 mm over the port's seat;
  - the lenses are sunk 4 mm.

  The exporter warns no more, and no piece has a duplicate face. The helm
  fell from 26754 triangles in the round before to 18480.

### Personal-data checks

The check covers every file this rework commits:

- the build script, the layout and this evidence file;
- the glbs and the `.import` files;
- the captures;
- the .blend, both as stored and decompressed from zstd
  (`<scratch>/t4b/unzstd_blend.py`).

It searches each file, ignoring case, for the five strings the brief names
and for the owner's e-mail address. The labels write each string with one
character in brackets, so this record does not itself contain it. For text
files the check also lists the line numbers of any match. Its output:

```text
> python -I <scratch>/t4b/unzstd_blend.py projects/scrap-arena/art/r03/r03.blend <scratch>/r03r/r03.raw.blend
projects/scrap-arena/art/r03/r03.blend: 415321 bytes, starts 28b52ffd
decompressed: 3257962 bytes, starts b'BLENDER17-01'
> python <scratch>/r03r/pd_check.py <scratch>/r03r/email.txt <the files above>
projects/scrap-arena/art/r03/build_r03.py: 59226 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/art/r03/r03_layout.json: 107483 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/evidence/m2-bases-2.md: 90410 bytes, U[t]ente 0, A[p]pData 1, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0; lines [14]
projects/scrap-arena/art/r03/r03.blend: 415321 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
<scratch>/r03r/r03.raw.blend: 3257962 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_chassis.glb: 1143924 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_engine.glb: 836232 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_helm.glb: 683212 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_wheel_front.glb: 247268 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_wheel_rear.glb: 309044 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_chassis.glb.import: 1216 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_engine.glb.import: 1212 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_helm.glb.import: 1206 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_wheel_front.glb.import: 1228 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_wheel_rear.glb.import: 1225 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-front.png: 1755498 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-side.png: 1690403 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-top.png: 1884521 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-three_quarter.png: 1841785 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-overlay.png: 1965177 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
personal data: FOUND
```

Exit 1, for one match: line 14 of this file, committed with Task 2. It is
the name of the local application-data environment variable in the Godot
command at the top of the file. It matches the second string only when
case is ignored, and it is a variable's name, not a path. Every other count
is 0. I ran the check on this file before pasting the output in; run again
afterwards, it finds the same single match.

### Open after the rework

- **The game does not read R03 yet**, as before. There are no module types
  (`.tres`) for the R03 types, and the game does not use the layout's ports,
  anchors, keep-clear volumes or occupancy.
- **The top port's offset.** `p` is 0.12 m below its cube's top face, on the
  plinth, so a weapon drawn at `p` starts inside the helm's roof cell.
- **The front linkage's joints in the carrier's keep-clear** (deviation 9).
  If the game ever tests other types' geometry against a wheel's keep-clear,
  these joints will need an exception or a smaller carrier volume.
- **The look is the agent's reading of study C.** The owner has not seen the
  rework.

### Fix round 1 of the rework (review of `e4e62b4..8bc5290`)

Date: 2026-12-28. The machine, tools, conventions and placeholders are those
of the rework above. Source revision: `8bc5290` plus this round's changes;
the commit that adds this subsection is the code its results describe. The
sections above describe `8bc5290`. Where this subsection gives other values,
those hold from its commit on. Every result here is an agent check or an
agent's look at a Blender render, not the owner's acceptance.

#### What the review found and what changed

1. **The lancets lost a corner.** When `lancet()` was ported from the study
   it dropped the outline's bottom-right corner, `(s, 0)`. Every lancet came
   out as a slanted fin or a teardrop, not a symmetric pointed arch: the
   visor's frame and slits, the bulkhead hatches and their frames, the hood
   vents, the flank vents and the deck louvres. The outline now starts
   `[(-s, 0.0), (s, 0.0)] + …`, as the study's does. In the new renders each
   of them is a symmetric pointed arch.
2. **Helm and hood proportions.** Deviation 2 above understated how far the
   helm moved; "Deviation 2, corrected" below has the right figures. Now:
   - **Rake:** the visor rises at C's rake (0.62 m of z per 0.58 m of
     height) from its foot on the hood's back, at (z −0.495, y 1.18), to C's
     ridge height, 1.72 m, which it reaches at z 0.082. The ridge runs to
     z 0.82, and the back falls to (1.45, 1.60) as before. The rake passes
     z 0 at y 1.64, above the core's top front edge (z 0, y 1.5).
   - **How far forward of C:** the whole rake line stands 0.678 m forward
     of C's, whose foot was at (0.14, 1.14) and which reached the ridge at
     z 0.76. Containing the core's top front edge with C's rake needs
     0.527 m. The other 0.15 m lets the ridge start by z 0.082. The roof
     cells over the core (z 0–0.5) cast their anchor rays at z 0.1, 0.25 and
     0.4, and each ray must meet a surface within 30° of level. In an
     intermediate build of this round the ridge started at z 0.232 (foot
     (−0.495, 1.14), ridge 1.82). There `check_r03.py` listed the helm's
     anchors as `face 2` with no roof anchor, against the brief's "at least
     one `roof` anchor from a solid panel on the helm top". The foot stays
     at the hood's back (z −0.502), where the walls start (−0.498).
   - **Against the wheelbase:** the visor's foot stands 0.495 m ahead of
     mid-wheelbase (`8bc5290`: 0.745 m).
   - **Hood:** it still runs from the prow at z −2.28 to −0.502. Its ridge
     now rises to y 1.18 at the back to meet the visor's foot (`8bc5290`:
     0.995). The hood vents now lie along that slope.
   - **Organ pipes:** back to C's radius, 0.062 m. `8bc5290` had 0.038 m and
     recorded the change nowhere.
     - Each side has three stacks at x ±0.72 and z −0.44, −0.26 and −0.08,
       with their tops at 1.56, 1.76 and 1.96 as before.
     - They stand on a rail along the top of the helm's flank wall: x
       0.652–0.79, y 0.97–1.07, z −0.53..−0.01. A bracket ties the rail to
       the hood's back, in the chassis's cube behind each pod.
     - In C the bank stood on the hood's back, ahead of the helm; here it
       stands beside the visor. With the foot at z −0.495, C's bank (z
       −0.74..−0.30) would stand against the pods' backs, where the crest
       comes down to z −0.79. It would also cover the only stretch of hood
       the side view shows.
     - The bands (radius 0.078) clear the shell by 0.022 m and each other by
       0.024 m. The rail clears the wall's eave by 0.014 m.
     - The eave's rivets ahead of z 0 are gone: the rail hid them.
   - **The hood in the side view:** it now shows from behind the pods to
     the visor's foot.
     - Along its top line it shows for about 0.37 m; the crests' backs stand
       at z −0.87 at y 1.18.
     - Lower down it shows for about 0.26 m, between the crests (z −0.79 at
       y 0.95) and the rail's front.
     - In `8bc5290` it showed for about 0.1 m; in study C, about 1.1 m.
     - The rest of the hood is behind the pods in that view. The pods stand
       1.50–1.68 m tall over the ruled 0.45 m front wheels, above the hood's
       back at 1.18. See "Open after fix round 1".
3. **Gaps at the occupancy seams.**
   - **The fault:** `occupy(..., split=...)` gave each piece of a split
     group only the vertices inside its angle or z range. A face across a
     seam therefore had its middle outside both pieces' hulls, and
     `verify_base` checks vertices only.
   - **The fix:** `occupy` now also finds every point where one of the
     group's mesh edges crosses a seam, and gives it to the pieces on both
     sides. A seam is the plane z = edge, or the half-plane at the angle
     round the arc's axis.
   - **The pipe bank's bracket** now has a hull of its own. The bank's hull,
     a prism across x, therefore does not widen over the helm.
   - **A new check**, below, samples the inside of every face.
4. **Pods (the controller's ruling).** From the front and from above, the
   pods read as two flat slabs. Each pod's band is now ridged along its
   crest:
   - **Ridge:** the band is 0.14 m thicker across the 0.12 m flat under the
     crest (x 0.60–0.72), and slopes to its plain thickness at both sides (x
     0.30 and 1.08).
   - **Front:** the front leg is two sloped faces, 25° and 21° off the old
     flat face, meeting at the crest. Each carries a hazard panel.
   - **Top:** ridged the same way. The ridge fades out over the back of the
     arch, so the back leg is unchanged, and so is the outer side face with
     the hanger and its rivets.
   - **Crest:** it rides on the ridge with its rivets.
   - **Sizes:** the pod's front is now at z −2.346 at the crest and −2.206
     at its sides. The apex is 1.644 m high at the ridge (the crest 1.679)
     and 1.502 m at the sides.
   - **Steer and travel:** the ridge adds material outward only, and the
     arch's inside is unchanged. The clearance check below finds the same
     least clearances to the moving front tyre as in `8bc5290`: pod bands
     0.167 m, crests 0.222 m, valances 0.164 m.

#### Rulings, recorded as deviations

- **R1** (deviation 9 above, now ruled): the front arms' and tie rods' ball
  joints sit up to 0.102 m inside the front carrier's keep-clear. R07 has the
  same crossing: the `front_arms x carrier` and `steering x carrier` lines
  of its clearance check in `m2-bases-3.md`. A linkage joint necessarily
  meets the carrier it moves.
- **R2** (deviation 7 above, now ruled): the size, 4.76 × 2.60 m, follows
  from the ruled 0.70 m rear wheels.

#### Other changes from `8bc5290`

- **Helm anchors:**
  - The helm has two face anchors at y 0.75, as before, and two roof
    anchors at y 1.72 (offset −0.28).
  - `8bc5290` also had face anchors at y 1.25, on the sides of the cells
    (−1, 2, −1) and (0, 2, −1). Those are gone: the rake now passes below
    their upper rays, and the pipes stand in the way of the front ones.
  - The brief does not ask for them.
- **Top port:** the port and its plinth are unchanged, p (0, 1.88, 0.61).
  The plinth now starts at y 1.70, 0.02 m into the lowered ridge.
- **Deviation 10 above:**
  - The pipes now stand in the unclaimed cells beside the helm: x 0.5–1.0,
    y 1.0–2.0, z −0.5–0.
  - The cubes (−2, 1, −2) and (1, 1, −2) hold the brackets and the rail's
    front.
  - Nothing of the helm reaches into those cubes.
- **Triangles:**
  - helm 18260 (18480 in `8bc5290`);
  - chassis 29290 (27422);
  - engine 19528 (19518; the louvres' outline gained its corner);
  - the wheels are unchanged;
  - the base has 95790, against the budget of 120000.

#### Deviation 2, corrected

The deviation above says the helm moved "about 0.3 m forward" and "stays
behind the middle of the wheelbase". Both are wrong. In `8bc5290` the
visor's foot moved 0.885 m forward of C's:

- C: hood z −2.34..0.16, helm 0.14..1.46, rake from (0.14, 1.14) to (0.76,
  1.72);
- `8bc5290`: hood −2.28..−0.502, helm −0.745..1.45, rake from (−0.745,
  1.015) to (0.04, 1.82).

The foot stood 0.745 m ahead of mid-wheelbase. Fix round 1 replaces this
with C's rake moved 0.678 m forward, with the foot 0.495 m ahead of
mid-wheelbase (point 2).

#### Checks

##### Build

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py
r03_wheel_front: 4 cubes, placements: 2
r03_wheel_rear: 6 cubes, placements: 2
r03_helm: 14 cubes, placements: 1
r03_engine: 22 cubes, placements: 1
r03_chassis: 28 cubes, placements: 1
r03_wheel_front: 4 pieces for 4 cubes, 6444 triangles, 0 triangles dropped
r03_wheel_rear: 6 pieces for 6 cubes, 7912 triangles, 0 triangles dropped
r03_helm: 14 pieces for 14 cubes, 18260 triangles, 0 triangles dropped
r03_engine: 22 pieces for 22 cubes, 19528 triangles, 0 triangles dropped
r03_chassis: 28 pieces for 28 cubes, 29290 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r03\r03_layout.json
saved ...\projects\scrap-arena\art\r03\r03.blend
r03_wheel_front: {'cubes': 4, 'pieces': 4, 'triangles': 6444, 'dropped_triangles': 0}
r03_wheel_rear: {'cubes': 6, 'pieces': 6, 'triangles': 7912, 'dropped_triangles': 0}
r03_helm: {'cubes': 14, 'pieces': 14, 'triangles': 18260, 'dropped_triangles': 0}
r03_engine: {'cubes': 22, 'pieces': 22, 'triangles': 19528, 'dropped_triangles': 0}
r03_chassis: {'cubes': 28, 'pieces': 28, 'triangles': 29290, 'dropped_triangles': 0}
```

Exit 0. I left out the glTF exporter's `INFO` lines. No line of the log
contains "warn", and none contains `is not valid`. The wheels' glbs came
out byte-identical to `8bc5290`'s: `git status` does not list them.

##### `verify_base`

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
Warning: Library file, loading empty scene
PASS r03_wheel_front: r03_wheel_front.glb has one piece per cube (cubes: 4)
PASS r03_wheel_rear: r03_wheel_rear.glb has one piece per cube (cubes: 6)
PASS r03_helm: r03_helm.glb has one piece per cube (cubes: 14)
PASS r03_engine: r03_engine.glb has one piece per cube (cubes: 22)
PASS r03_chassis: r03_chassis.glb has one piece per cube (cubes: 28)
PASS cubes: no cube belongs to two types (cubes placed: 84)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, 0) facing (0, 0, -1), on the core cells
PASS r03_wheel_front: 0 of the 6444 triangles cut are dropped (0.00%, limit 1%)
PASS r03_wheel_rear: 0 of the 7912 triangles cut are dropped (0.00%, limit 1%)
PASS r03_helm: 0 of the 18260 triangles cut are dropped (0.00%, limit 1%)
PASS r03_engine: 0 of the 19528 triangles cut are dropped (0.00%, limit 1%)
PASS r03_chassis: 0 of the 29290 triangles cut are dropped (0.00%, limit 1%)
PASS port r03_helm/top: 0.004 m from a solid surface of r03_helm (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r03_helm/left: 0.000 m from a solid surface of r03_helm (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_helm/right: 0.000 m from a solid surface of r03_helm (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_engine/rear: 0.000 m from a solid surface of r03_engine (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/front: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS r03_wheel_front: no anchors to measure
PASS r03_wheel_rear: no anchors to measure
PASS r03_helm: 4 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_engine: 10 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_chassis: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS anchor seats on own type: r03_helm: the seat probes of its 4 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_engine: the seat probes of its 10 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_chassis: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 60)
PASS occupancy present: r03_wheel_front: 1 shape (wheel 32 points)
PASS occupancy present: r03_wheel_rear: 1 shape (wheel 32 points)
PASS occupancy present: r03_helm: 7 shapes (flank_left 32 points, flank_right 32 points, shell_0 32 points, shell_1 32 points, shell_2 32 points, shell_3 32 points, shell_4 32 points)
PASS occupancy present: r03_engine: 12 shapes (guard_left_0 32 points, guard_left_1 32 points, guard_left_2 32 points, guard_left_3 32 points, guard_left_4 32 points, guard_right_0 32 points, guard_right_1 32 points, guard_right_2 32 points, guard_right_3 32 points, guard_right_4 32 points, tub 32 points, tail 32 points)
PASS occupancy present: r03_chassis: 22 shapes (hood_0 32 points, hood_1 32 points, hood_2 32 points, floor 32 points, front_suspension_left 32 points, pod_left_0 32 points, pod_left_1 32 points, pod_left_2 32 points, pod_left_3 32 points, pod_left_4 32 points, pod_left_5 32 points, pipes_left 32 points, pipe_bracket_left 32 points, front_suspension_right 32 points, pod_right_0 32 points, pod_right_1 32 points, pod_right_2 32 points, pod_right_3 32 points, pod_right_4 32 points, pod_right_5 32 points, pipes_right 32 points, pipe_bracket_right 32 points)
PASS occupancy contains: r03_wheel_front: the 1592 vertices of its 13 parts lie inside its 1 hull within 0.02 m; none lies outside them
PASS occupancy contains: r03_wheel_rear: the 1784 vertices of its 13 parts lie inside its 1 hull within 0.02 m; the farthest, (-0.24, 0.281, 0.583) of r03_wheel_rear.tyre, is 0.000 m out
PASS occupancy contains: r03_helm: the 6646 vertices of its 31 parts lie inside its 7 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_engine: the 5786 vertices of its 31 parts lie inside its 12 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_chassis: the 7654 vertices of its 32 parts lie inside its 22 hulls within 0.02 m; none lies outside them
PASS triangles: the base is drawn with 95790 triangles (budget 120000)
verify r03: PASS
```

Exit 0.

##### Faces inside the occupancy

`<scratch>/r03f1/face_occupancy.py` reads the saved .blend and the layout.
It takes every part's evaluated mesh (modifiers applied, in module space, as
`verify_base` reads parts). It samples each triangle on a barycentric grid
at most 0.01 m apart, corners and edges included. For each sample it
measures how far it lies outside the type's hulls:

- first the farthest hull plane's distance, a lower bound that is 0 or less
  inside;
- then, only for samples outside every hull, the exact distance to each
  hull's surface whose bound is below the best found so far.

It fails a type with any sample more than 0.02 m out.

```text
> blender -b --factory-startup -P <scratch>/r03f1/face_occupancy.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
PASS faces in occupancy: r03_wheel_front: 363164 samples on 2928 triangles (at most 0.01 m apart) against 1 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_wheel_rear: 736216 samples on 3216 triangles (at most 0.01 m apart) against 1 hulls; 12096 outside every hull, 0 beyond 0.02 m; worst 0.0000 m out at (-0.240, 0.259, 0.408) of r03_wheel_rear.tyre
PASS faces in occupancy: r03_helm: 3132829 samples on 12756 triangles (at most 0.01 m apart) against 7 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_engine: 2475052 samples on 11004 triangles (at most 0.01 m apart) against 12 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_chassis: 3907823 samples on 14340 triangles (at most 0.01 m apart) against 22 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
```

Exit 0.

- **The rear wheel's samples outside:** those are on its round prism, out
  by less than 0.00005 m. `verify_base` reports the same tyre vertex as
  0.000 m out.
- **Run on `8bc5290`:** the same script on `8bc5290`'s .blend and layout
  (`git show` into `<scratch>`) finds the gaps the review reported, and
  more:

```text
> blender -b --factory-startup -P <scratch>/r03f1/face_occupancy.py -- <scratch>/r03f1/old/r03_layout.json <scratch>/r03f1/old/r03.blend
PASS faces in occupancy: r03_wheel_front: 363164 samples on 2928 triangles (at most 0.01 m apart) against 1 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_wheel_rear: 736216 samples on 3216 triangles (at most 0.01 m apart) against 1 hulls; 12096 outside every hull, 0 beyond 0.02 m; worst 0.0000 m out at (-0.240, 0.259, 0.408) of r03_wheel_rear.tyre
FAIL faces in occupancy: r03_helm: 3046054 samples on 12622 triangles (at most 0.01 m apart) against 7 hulls; 30347 outside every hull, 11612 beyond 0.02 m; worst 0.1924 m out at (0.928, 0.005, 0.215) of r03_helm.chin
FAIL faces in occupancy: r03_engine: 2470526 samples on 10996 triangles (at most 0.01 m apart) against 12 hulls; 118567 outside every hull, 34030 beyond 0.02 m; worst 0.0552 m out at (1.532, 1.574, 0.189) of r03_engine.guard_webs
FAIL faces in occupancy: r03_chassis: 4328406 samples on 13760 triangles (at most 0.01 m apart) against 20 hulls; 50686 outside every hull, 8134 beyond 0.02 m; worst 0.0305 m out at (-0.072, 0.856, 1.618) of r03_chassis.pod_bands
```

Exit 1. The coordinates are in module space.

- The helm's chin, from z −0.496 to −0.006, crossed the shell's seam at
  z −0.4. Its bottom sagged 0.19 m out of both pieces.
- The guards' webs crossed the guards' arc seams.
- The pods' bands crossed the pods' seams, by 0.031 m: the review measured
  0.030 m at the 160° seam.

##### The wheels under the game's motion

```text
> blender -b --factory-startup -P <scratch>/r03r/linkage_motion_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
centre of mass z, equal cube masses: +0.202 m over 84 cubes
linkage ends: 14 (tube ends hidden in a housing, left out: 14)
=== r03_wheel_front ===
r03_wheel_front left: footprint centre (-0.75, 0.5, -1.5), steers: True, poses 17 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (-0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (-0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0263 m at (21.25, 0.0, 'front_tie_rods', (-0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 84 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
     front_tie_rods x carrier: 56 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (-34.0/-0.150), front_arms 0.100 (-34.0/+0.150), front_springs 0.125 (-34.0/+0.050), front_dampers 0.137 (-34.0/-0.150), hood_rivets 0.143 (-34.0/-0.150), hood_ribs 0.147 (-34.0/-0.050), hood 0.149 (-34.0/-0.050), front_damper_shafts 0.153 (-34.0/+0.100), pod_valances 0.164 (-34.0/+0.100), front_brackets 0.164 (-34.0/+0.150), pod_bands 0.167 (-34.0/+0.150), pod_crests 0.222 (+34.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_front right: footprint centre (0.75, 0.5, -1.5), steers: True, poses 3 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0146 m at (34.0, -0.15, 'front_tie_rods', (0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (-34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 6 poses, e.g. ['-34.0/-0.150', '-34.0/+0.000', '-34.0/+0.150']
     front_tie_rods x carrier: 3 poses, e.g. ['+34.0/-0.150', '+34.0/+0.000', '+34.0/+0.150']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (+34.0/-0.150), front_arms 0.100 (+34.0/+0.150), front_springs 0.125 (+34.0/+0.000), front_dampers 0.137 (+34.0/+0.000), hood_rivets 0.143 (-34.0/+0.150), hood_ribs 0.147 (+34.0/+0.150), hood 0.149 (-34.0/+0.000), front_damper_shafts 0.153 (+34.0/+0.150), pod_valances 0.164 (-34.0/+0.150), front_brackets 0.164 (+34.0/+0.150), pod_bands 0.167 (-34.0/+0.150), pod_crests 0.222 (-34.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
=== r03_wheel_rear ===
r03_wheel_rear left: footprint centre (-0.75, 0.75, 1.5), steers: False, poses 1 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0119 m at (0.0, -0.15, 'rear_links', (-0.495, 0.83, 1.5)) (limit 0.03); worst rim gap 0.0310 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.036 (+0.0/+0.150), wall_bands 0.042 (+0.0/-0.050), shell 0.060 (+0.0/+0.050), walls 0.060 (+0.0/-0.150), tail_plate 0.111 (+0.0/-0.150), numbers 0.125 (+0.0/+0.000), guards 0.125 (+0.0/+0.150), guard_webs 0.148 (+0.0/+0.150), buttresses 0.153 (+0.0/+0.150), tail_rivets 0.165 (+0.0/+0.050), guard_rivets 0.175 (+0.0/+0.150), wall_vents 0.176 (+0.0/+0.150), guard_crests 0.180 (+0.0/+0.150), guard_lips 0.182 (+0.0/+0.150), bulkhead 0.185 (+0.0/-0.150), floor 0.185 (+0.0/-0.150), tub_rivets 0.188 (+0.0/-0.050), rear_brackets 0.190 (+0.0/-0.150), tub 0.190 (+0.0/-0.150), rear_springs 0.196 (+0.0/-0.150), tail_hazard 0.196 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.100), rear_damper_shafts 0.221 (+0.0/-0.150), tail 0.241 (+0.0/+0.150), rear_dampers 0.248 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_rear right: footprint centre (0.75, 0.75, 1.5), steers: False, poses 1 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0119 m at (0.0, -0.15, 'rear_links', (0.495, 0.83, 1.5)) (limit 0.03); worst rim gap 0.0310 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.036 (+0.0/+0.150), wall_bands 0.042 (+0.0/+0.000), shell 0.060 (+0.0/+0.150), walls 0.060 (+0.0/-0.150), tail_plate 0.111 (+0.0/-0.150), numbers 0.125 (+0.0/+0.000), guards 0.125 (+0.0/+0.150), guard_webs 0.148 (+0.0/+0.150), buttresses 0.153 (+0.0/+0.150), tail_rivets 0.166 (+0.0/+0.000), guard_rivets 0.175 (+0.0/+0.150), wall_vents 0.176 (+0.0/+0.150), guard_crests 0.180 (+0.0/+0.150), guard_lips 0.182 (+0.0/+0.150), bulkhead 0.185 (+0.0/-0.150), floor 0.185 (+0.0/-0.150), tub_rivets 0.188 (+0.0/+0.000), tub 0.190 (+0.0/+0.150), rear_brackets 0.190 (+0.0/-0.150), rear_springs 0.195 (+0.0/-0.150), tail_hazard 0.196 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.150), rear_damper_shafts 0.221 (+0.0/-0.150), tail 0.241 (+0.0/+0.150), rear_dampers 0.248 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
linkage motion r03: PASS
```

Exit 0.

- **The front joints:** the arms and tie rods are inside the carrier's
  keep-clear by up to 0.1021 m, the joints of R1.
- **End gaps:** 0.0263 and 0.0146 m (limit 0.03).
- **Least clearance to the front tyre:** tie rods 0.056 m, arms 0.100 m,
  the pods' parts as in `8bc5290`.
- **The rear:** unchanged.

##### Contact

```text
> blender -b --factory-startup -P <scratch>/t4b/contact.py -- ../art/r03/r03.blend r03
parts 120
PASS r03_chassis: its 32 parts are connected within 0.005 m
PASS r03_engine: its 31 parts are connected within 0.005 m
PASS r03_helm: its 31 parts are connected within 0.005 m
PASS r03_wheel_front: its 13 parts are connected within 0.005 m
PASS r03_wheel_rear: its 13 parts are connected within 0.005 m
PASS base: all 120 parts are connected within 0.01 m
seam r03_chassis.hood - r03_helm.chin 0.0060 m
seam r03_chassis.front_arms - r03_wheel_front.carrier 0.0070 m
seam r03_chassis.front_tie_rods - r03_wheel_front.carrier 0.0070 m
seam r03_chassis.hood - r03_helm.shell 0.0070 m
seam r03_engine.bulkhead - r03_helm.tail 0.0070 m
seam r03_engine.rear_links - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.shaft_boots - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.tub - r03_helm.tail 0.0070 m
seam r03_engine.guards - r03_helm.wall_vents 0.0080 m
seam r03_chassis.stack_brackets - r03_helm.walls 0.0090 m
seam r03_engine.drive_shafts - r03_wheel_rear.carrier 0.0091 m
contact r03: PASS
```

Exit 0. The pipe bank's rail, bracket and stacks are joined to the chassis
within 0.005 m. The bracket stands 0.009 m from the helm's walls.

##### Ports, hangers, links to the core, size, anchors

```text
> blender -b --factory-startup -P <scratch>/check_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend data/models/r03
PASS port r03_helm/top: cell (0, 3, 1) is r03_helm, p (0.0, 1.88, 0.61) within the face across: True, offset from the grid face -0.120 m, cell beyond n (0, 4, 1) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_top_ring
PASS port r03_helm/left: cell (-2, 1, 0) is r03_helm, p (-0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (-3, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_left_ring
PASS port r03_helm/right: cell (1, 1, 0) is r03_helm, p (0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (2, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_right_ring
PASS port r03_engine/rear: cell (0, 2, 4) is r03_engine, p (0.0, 1.04, 2.2) within the face across: True, offset from the grid face -0.300 m, cell beyond n (0, 2, 5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_engine.port_rear_ring
PASS hanger r03_engine/rear_left: cell (-2, 3, 3) is r03_engine, p (-1.28, 1.709, 1.55) within the face across: True, offset from the grid face +0.280 m, cell beyond n (-3, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_engine/rear_right: cell (1, 3, 3) is r03_engine, p (1.28, 1.709, 1.55) within the face across: True, offset from the grid face +0.280 m, cell beyond n (2, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS port r03_chassis/front: cell (0, 1, -5) is r03_chassis, p (0.0, 0.6, -2.32) within the face across: True, offset from the grid face -0.180 m, cell beyond n (0, 1, -6) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_chassis.port_front_ring
PASS hanger r03_chassis/front_left: cell (-2, 2, -3) is r03_chassis, p (-1.08, 1.46, -1.45) within the face across: True, offset from the grid face +0.080 m, cell beyond n (-3, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_chassis/front_right: cell (1, 2, -3) is r03_chassis, p (1.08, 1.46, -1.45) within the face across: True, offset from the grid face +0.080 m, cell beyond n (2, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS link r03_wheel_front@(-2, 0, -4): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_front@(1, 0, -3): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_rear@(-2, 0, 2): shares a face with ['r03_engine@(-2, 0, 2)']
PASS link r03_wheel_rear@(1, 0, 3): shares a face with ['r03_engine@(-2, 0, 2)']
PASS link r03_chassis@(-2, 0, -5): shares a face with ['core@(-1, 1, 0)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, -1)', 'r03_wheel_front@(-2, 0, -4)', 'r03_wheel_front@(1, 0, -3)']
PASS link r03_helm@(-2, 1, -1): shares a face with ['core@(-1, 1, 0)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_engine@(-2, 0, 2): shares a face with ['core@(-1, 1, 0)', 'r03_chassis@(-2, 0, -5)', 'r03_helm@(-2, 1, -1)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
PASS link core@(-1, 1, 0): shares a face with ['r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, -1)']
size with the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
size without the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
anchors r03_wheel_front:
anchors r03_wheel_rear:
anchors r03_helm: face 2, roof 2
  face face_1_0_0_-x cell (-1, 1, -1) p (-0.5, 0.75, -0.25) n [-1.0, 0.0, 0.0] offset 0.144
  roof roof_1_2_1_+y cell (-1, 3, 0) p (-0.25, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.28
  face face_2_0_0_+x cell (0, 1, -1) p (0.5, 0.75, -0.25) n [1.0, 0.0, 0.0] offset 0.144
  roof roof_2_2_1_+y cell (0, 3, 0) p (0.25, 2.0, 0.25) n [0.0, 1.0, 0.0] offset -0.28
anchors r03_engine: face 2, hanger 2, roof 6
  roof roof_0_3_0_+y cell (-2, 3, 2) p (-0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.295
  roof roof_0_3_1_+y cell (-2, 3, 3) p (-0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.295
  face face_1_1_2_+z cell (-1, 1, 4) p (-0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  roof roof_1_2_1_+y cell (-1, 2, 3) p (-0.25, 1.5, 1.75) n [0.0, 1.0, 0.0] offset -0.005
  face face_2_1_2_+z cell (0, 1, 4) p (0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  roof roof_2_2_1_+y cell (0, 2, 3) p (0.25, 1.5, 1.75) n [0.0, 1.0, 0.0] offset -0.005
  roof roof_3_3_0_+y cell (1, 3, 2) p (0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.295
  roof roof_3_3_1_+y cell (1, 3, 3) p (0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.295
  hanger rear_left cell (-2, 3, 3) p (-1.28, 1.709, 1.55) n [-1.0, 0.0, 0.0] offset 0.0
  hanger rear_right cell (1, 3, 3) p (1.28, 1.709, 1.55) n [1.0, 0.0, 0.0] offset 0.0
anchors r03_chassis: face 6, hanger 2
  face face_0_2_1_+x cell (-2, 2, -4) p (-0.5, 1.25, -1.75) n [1.0, 0.0, 0.0] offset 0.26
  face face_0_2_2_+x cell (-2, 2, -3) p (-0.5, 1.25, -1.25) n [1.0, 0.0, 0.0] offset 0.26
  face face_1_0_3_-y cell (-1, 0, -2) p (-0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_2_0_3_-y cell (0, 0, -2) p (0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_3_2_1_-x cell (1, 2, -4) p (0.5, 1.25, -1.75) n [-1.0, 0.0, 0.0] offset 0.26
  face face_3_2_2_-x cell (1, 2, -3) p (0.5, 1.25, -1.25) n [-1.0, 0.0, 0.0] offset 0.26
  hanger front_left cell (-2, 2, -3) p (-1.08, 1.46, -1.45) n [-1.0, 0.0, 0.0] offset 0.0
  hanger front_right cell (1, 2, -3) p (1.08, 1.46, -1.45) n [1.0, 0.0, 0.0] offset 0.0
PASS glbs in r03: ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb'], expected ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb']
```

Exit 0, with every check `PASS` and none `FAIL`. The size is unchanged.

##### The Godot import

```text
> godot --headless --path . --editor --quit
[   0% ] _update_scan_actions | r03_chassis.glb
[  16% ] _update_scan_actions | r03_engine.glb
[  33% ] _update_scan_actions | r03_helm.glb
[  50% ] _update_scan_actions | r03_wheel_front.glb
[  66% ] _update_scan_actions | r03_wheel_rear.glb
[   0% ] reimport | r03_chassis.glb
[  25% ] reimport | r03_engine.glb
[  50% ] reimport | r03_helm.glb
```

- These are all of the log's lines about `r03`, with the colour codes left
  out.
- Exit 0, and no line of the log contains "error" or "warn".
- Godot reimported the three glbs that changed. The `.import` files did not
  change: `git status` lists none of them, so their `[params]` are still
  those checked against `vehicle_cabin.glb.import` above.

##### The renders

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r03/r03.blend <repo>/<card>/captures m2-bases-2r --overlay
rendered ...\captures\m2-bases-2r-front.png
rendered ...\captures\m2-bases-2r-side.png
rendered ...\captures\m2-bases-2r-top.png
rendered ...\captures\m2-bases-2r-three_quarter.png
rendered ...\captures\m2-bases-2r-overlay.png
> python <scratch>/r07/png_strip.py <the five captures>
.../captures/m2-bases-2r-front.png: removed 7 text chunks
.../captures/m2-bases-2r-side.png: removed 7 text chunks
.../captures/m2-bases-2r-top.png: removed 7 text chunks
.../captures/m2-bases-2r-three_quarter.png: removed 7 text chunks
.../captures/m2-bases-2r-overlay.png: removed 7 text chunks
> python <scratch>/t4b/png_chunks.py <the five captures>
.../captures/m2-bases-2r-front.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
.../captures/m2-bases-2r-side.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
.../captures/m2-bases-2r-top.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
.../captures/m2-bases-2r-three_quarter.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
.../captures/m2-bases-2r-overlay.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
```

All five overwrite the round's captures under the same names. All five are
Blender renders, not the game. I looked at each:

- `<card>/captures/m2-bases-2r-side.png`, Blender render, not the game:
  - **Arches:** the hatch, its frame and the flank vents are symmetric
    pointed arches.
  - **Hood:** behind the pod the red hood shows, rising to the visor's
    foot, with its last tan rib.
  - **Pipes:** the three stacks, as thick as C's, step up beside the visor
    on their rail.
  - **Helm:** the rake climbs from the hood's back to the lower ridge, the
    plinth stands on it, and the back falls to the tail.
  - **Pod:** its outline shows the ridge as a second, taller arch line under
    the crest.
- `<card>/captures/m2-bases-2r-three_quarter.png`, Blender render, not the
  game:
  - **Pods:** they show their ridged crests and the two sloped hazard
    panels on each front.
  - **Visor:** under its frame, three pointed slits, the middle one
    tallest.
  - **Pipes:** the stacks frame the visor on both sides.
  - **Plinth:** the top port's plinth sits on a flatter roof than before.
- `<card>/captures/m2-bases-2r-front.png`, Blender render, not the game:
  - **Pods:** each pod's front is a gable. The outline slopes down from the
    crest to both sides, ink lines mark the folds on either side of the
    crest, and a hazard panel sits low on each face. The two faces take the
    same tone in the cel shading.
  - **Visor:** three symmetric lancet slits sit in the frame.
  - **Hood:** the ribs are between the pods.
  - **Pipes:** the stacks rise on either side of the helm.
- `<card>/captures/m2-bases-2r-top.png`, Blender render, not the game:
  - **Pods:** the pods' front edges now point forward at the crest. Seen
    from straight above, their tops still read mostly flat. The crest
    stripe and the fold lines beside it mark the ridge.
  - **Behind the pods:** the hood's three pointed vents, then the stacks'
    caps beside the visor, the keel and the top port.
- `<card>/captures/m2-bases-2r-overlay.png`, Blender render, not the game:
  - **Occupancy:** the green hulls follow the pods' arcs and the hood. The
    pipe bank's hull is a tall prism beside the visor, and the bracket's
    hull is a small one at its foot.
  - **Ports and anchors:** the orange port glyphs and the cyan anchors are
    as before, with the helm's roof anchors on the ridge over the core.
  - **Keep-clear:** the red keep-clear wireframes are unchanged.

What floats, reads as a box, or clutters:

- **Floats:** nothing, and the contact check passes.
- **Reads as a box:**
  - From the front, the pods now read as gabled. From straight above, the
    ridge shows only at the pods' front edges and along the crest.
  - The helm's flank between the pod and the guard is still the plainest
    panel, as before.
- **Clutters:** no. The three-quarter view, where the stacks and the visor
  meet, is busier than before, but each stack stands clear of the others
  and of the shell.

##### The lineup (re-rendered, not committed)

```text
> blender -b --factory-startup -P <scratch>/t5/lineup.py -- <repo>/projects/scrap-arena/art <repo>/<card>/captures m2-bases-5-lineup
rendered ...\captures\m2-bases-5-lineup.png
LINEUP png {"file": "m2-bases-5-lineup.png", "text_chunks_removed": 7}
rendered ...\captures\m2-bases-5-lineup-side.png
LINEUP png {"file": "m2-bases-5-lineup-side.png", "text_chunks_removed": 7}
```

Exit 0. The run overwrote the uncommitted `m2-bases-5-lineup.png` and
`m2-bases-5-lineup-side.png`; Task 5 commits them.

- **Three-quarter:** R03 stands third, the smallest machine in the row. Its
  pods, stacks and visor read at that distance, and all four wheels are on
  the floor.
- **Side:** its profile (ridged pod, the hood's back, stacks beside the
  visor, a low helm, the big rear wheel under the guard) sits lower than
  the tank's hull and R07's cab.

#### Open after fix round 1

- **The hood in the side view.**
  - The ruling asks that the hood read long again in the side view. It now
    shows for about 0.26–0.37 m between the pods and the visor's foot,
    against about 0.1 m before and about 1.1 m in study C.
  - The pods hide the rest. They stand 1.50–1.68 m tall over the ruled
    front wheels, and the hood's back is at 1.18. In C the pods were lower
    than the hood's back.
  - In the three-quarter view the hood reads its full length, 1.78 m from
    the prow to the visor's foot.
  - A longer side-view hood would need lower pods or the visor's foot
    further back. With C's rake the core's top front edge alone would allow
    0.15 m more, but the helm's roof anchor allows none (point 2). Both are
    outside this round's rulings.
- **The pods from straight above.** Their front edges point forward at the
  crest, but in the cel shading the ridged tops take one tone, so the top
  view still shows two long tan pods, now split by the crest's fold lines.
- **The helm's face anchors at y 1.25** are gone (above); the brief does not
  ask for them.
- **The game does not read R03 yet,** as before, and the top port's `p`
  still sits 0.12 m below its cube's top face.
- **The look is the agent's reading of study C.** The owner has not seen
  this round.

#### Personal-data checks (fix round 1)

The check covers every file this round commits: the build script, the
layout, this evidence file, the .blend (as stored and decompressed from
zstd), the three changed glbs and the five captures. It searches as the
rework's check above does, ignoring case, for the five strings the brief
names and the owner's e-mail address, each labelled with one character in
brackets.

```text
> python -I <scratch>/t4b/unzstd_blend.py projects/scrap-arena/art/r03/r03.blend <scratch>/r03r/r03.raw.blend
projects/scrap-arena/art/r03/r03.blend: 439307 bytes, starts 28b52ffd
decompressed: 3315080 bytes, starts b'BLENDER17-01'
> python <scratch>/r03r/pd_check.py <scratch>/r03r/email.txt <the files above>
projects/scrap-arena/art/r03/build_r03.py: 64922 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/art/r03/r03_layout.json: 111072 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/evidence/m2-bases-2.md: 133926 bytes, U[t]ente 0, A[p]pData 1, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0; lines [14]
projects/scrap-arena/art/r03/r03.blend: 439307 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
<scratch>/r03r/r03.raw.blend: 3315080 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_chassis.glb: 1209352 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_engine.glb: 836628 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_helm.glb: 673480 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-front.png: 1814419 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-side.png: 1692873 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-top.png: 1894443 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-three_quarter.png: 1847976 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-overlay.png: 1983515 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
personal data: FOUND
```

Exit 1, for the one match the rework's check explains: line 14 of this
file, the name of the local application-data environment variable in the
Godot command at the top. Every other count is 0. I ran the check on this
file before pasting the output in; run again afterwards, it finds the same
single match. The e-mail file and the decompressed .blend were deleted
after the run.

### Fix round 2 of the rework (review of `8bc5290..0979630`)

Date: 2026-12-28. The machine, tools, conventions and placeholders are those
of the rework above. Source revision: `0979630` plus this round's changes;
the commit that adds this subsection is the code its results describe. The
sections above describe `8bc5290` and `0979630`. Where this subsection gives
other values, those hold from its commit on. Every result here is an agent
check or an agent's look at a Blender render, not the owner's acceptance.

#### What the re-review found and the owner's choice

- **Finding 2 stayed open.** The hood still did not read long in the side
  view.
  - It showed for about 0.27 m, from the pods' back edge to the rail's
    front, against about 1.1 m in study C.
  - The cause was structural. With the visor's foot at z −0.495 and the
    pods' back legs at z −0.79, at most about 0.3 m of hood could show.
  - Findings 1, 3 and 4 were addressed.
- **The owner chose "Muso più lungo"** after seeing the corrected renders
  next to study C:
  - the core and the helm move back one cell, 0.5 m, so the core sits
    between the rear wheels' front halves;
  - in the side view the hood should then show about 0.8 m.

#### What changed

1. **The core** is placed at (−1, 1, 1): cells z 1–2, so x −0.5..0.5,
   y 0.5..1.5, z 0.5..1.5. In `0979630` it was at (−1, 1, 0), z 0..1.0.
   - Its back half stands between the rear wheels' cubes, which take
     x ±0.5..1.0, y 0..1.5 and z 1.0..2.0.
   - The rear hubs, at z 1.5, are in line with its back face.
2. **The helm** moves back with it.
   - **Rake:** the visor rises at C's rake, 0.62 m of z per 0.58 m of
     height.
     - It starts from its foot on the hood's back, at (z 0.005, y 1.18).
     - It reaches C's ridge height, 1.72 m, at z 0.582.
     - It passes z 0.5, the core's top front edge, at y 1.643, above the
       core's top at 1.5.
   - **Ridge and back:** the ridge runs to z 1.32. The back then falls to
     (1.76, 1.60), over the engine's deck.
   - **Offset from C:** the rake line now stands 0.178 m forward of C's.
     - C's foot was at (0.14, 1.14), and its ridge started at z 0.76. In
       `0979630` the offset was 0.678 m.
     - 0.027 m of the offset is what containing the core's top front edge
       with C's rake needs.
     - The other 0.151 m starts the ridge by z 0.582. The roof cells over
       the core's front half (z 0.5–1.0) cast their anchor rays at z 0.6,
       0.75 and 0.9, and each must meet a surface within 30° of level.
   - **Against the wheelbase:** the visor's foot stands 0.005 m behind
     mid-wheelbase. In `0979630` it stood 0.495 m ahead.
   - **Roof anchors:**
     - They stand on the ridge over the core's front half, in cells
       (−1, 3, 1) and (0, 3, 1), with offset −0.28 (y 1.72).
     - They come from the solid shell (`check_r03.py`, below).
     - This is the brief's "at least one `roof` anchor from a solid panel
       on the helm top".
   - **Over the core's front half:**
     - The shell runs full width to z 0.995.
     - The flank walls, with their bands, rivets, hatches and hinges, run to
       z 0.993.
   - **The tail:**
     - Behind z 0.997 the shell becomes a narrower tail: 0.546 m wide at its
       foot (x ±0.49), running to z 1.76.
     - It covers the core's back half and the front of the engine's deck.
     - Its bottom edge rests on the core's top, at y 1.502.
   - **Details:**
     - the hatches are centred at z 0.59, and the flank vents sit at z 0.30,
       0.43 and 0.56;
     - the keel runs from z 0.48 to 1.74;
     - the top port is at p (0, 1.88, 1.11) in cell (0, 3, 2) (`0979630`:
       (0, 1.88, 0.61) in (0, 3, 1)), on its plinth on the ridge.
   - **Side ports:** unchanged at (∓0.62, 0.72, 0.25), in cells (−2, 1, 0)
     and (1, 1, 0). They now stand beside the visor's cells.
3. **The helm beside the rear tyres.**
   - **Beside the tyre's front:** the flank walls reach z 0.993, beside the
     front of the rear tyres, which reach forward to z 0.8. Every part of
     them stays inboard of x ±0.65, where the tyre's keep-clear starts.
   - **Behind z 1.0 the helm has no side plates beside the core.** The cut,
     not the keep-clear, rules them out.
     - The rear wheel's cubes take x ±0.5..1.0, y 0..1.5 and z 1.0..2.0.
     - The cut drops any other type's geometry in them, whatever the
       keep-clear allows.
     - The split keep-clear (carrier x 0.5–0.65 with radius 0.41 about the
       hub, tyre from x 0.65) leaves room ahead of the carrier and above it.
       That room lies inside those cubes.
     - So the core's back half is open at the sides at z 1.0–1.5, towards
       the rear carriers. The helm covers it only from above, with the tail.
   - **How that strip shows:**
     - In the side capture it is a sliver of background between the tyre's
       top and the tail: z 1.02–1.49, y 1.29–1.48 (measured on the capture,
       below). The Blender scene draws no core.
     - In the game the core has no model. `RobotBody._paint` draws its cubes
       in the type's colour (`data/modules/core.tres`), so the sliver shows
       the core's side.
   - **Smallest gaps** over the rear wheel's travel (±0.15 m), from
     `helm_gaps.py` below:
     - helm to tyre: 0.032 m to the wall's rivets, 0.042 m to the wall's
       bands, 0.060 m to the shell and the walls;
     - helm to carrier: 0.257 m to the walls.
4. **The pipes.**
   - **The bank:** it stands on the hood's back, as in C.
     - Each side has three stacks at x ±0.69 and z −0.70, −0.52 and −0.34,
       radius 0.062 m.
     - Their tops are at 1.56, 1.76 and 1.96 as before, stepping up towards
       the helm.
     - C had its bank at about z −0.74..−0.30.
   - **The manifold:** the stacks stand on a manifold along the hood's flank
     (x 0.612–0.772, y 0.80–0.975, z −0.79..−0.27). Two brackets each side
     hold it to the hood's side. The rail is gone.
   - **Where it stands:** right behind the pods. The manifold's front reaches
     the pods' back legs at z −0.79.
   - **The alternative I rejected:** I also tried the bank against the helm
     (stacks at z −0.46, −0.28 and −0.10), in an uncut preview
     (`build_r03.py -- --preview=<scratch>/r03f2/preview`).
     - The hood's top showed for about 0.25 m between the pods and the bank.
     - The stacks merged into the visor's outline.
     - Behind the pods, the bank reads as C's, and the hood runs on clear to
       the visor.
   - **Ribs:** the hood's ribs behind z −1.0 (at −0.66, −0.4 and −0.14) are
     now top-only (x ±0.4), clear of the manifolds. The three ribs ahead
     are whole, as before.
5. **The number 03** moved from the helm's walls to the hood's flanks, as on
   C's hood. It sits under the manifold: digits 0.26 m tall from y 0.49,
   over z −0.60..−0.28.
6. **The rear suspension.**
   - **Why it changed:** the core's back face is now at the hubs' z, so links
     from ahead would enter the core's cells.
   - **Links:** the lower and upper links now come from behind, from
     z hub + 0.35. Their joints meet the carrier 0.04 m behind the hub line.
   - **Drive shafts:** they run 0.05 m behind the hub line. The inner boot's
     radius is down to 0.042 m, from 0.05.
   - **Coil-over:** it stands on the lower link, behind the hub.
   - **End gaps:** 0.0146 m (limit 0.03).
7. **The engine** starts behind the core.
   - The bulkhead is at z 1.503–1.55, and the tub runs from there to z 2.2.
   - The deck hatch is at z 1.785–1.99, behind the helm's tail. The
     buttress fins are behind the tail too.
   - Its proxy claims z 1.5–2.5 only.
8. **The chassis's floor** runs under the core to z 1.498, with its skid.
   - The chassis now claims the floor cells under the core.
   - It also claims the cubes beside the hood behind the pods (y 0.5–1.0,
     z −1.0..0), which hold the manifolds and the brackets.
9. **The pods are unchanged.** The front wheels and their keep-clear did not
   move, so the move frees no room to lower or shorten the pods. Their least
   clearances to the moving front tyre are as in `0979630`.

#### Deviations, updated

- **Deviation 2 (core and helm):**
  - The core sits at z 0.5–1.5, between the rear wheels' front halves, by
    the owner's choice in this round.
  - The visor's foot is at mid-wheelbase (z 0.005), and the rake stands
    0.178 m forward of C's (point 2).
  - The brief says to "grow the helm just enough to contain the core". That
    holds over the core's front half, and from above over its back half.
    The back half's sides stay open (point 3).
  - The core is not under the hood, which ends at z −0.002.
- **Deviation 10 (pipes):**
  - The stacks stand in the unclaimed cells over the chassis's flank cubes:
    x 0.5–1.0 each side, y 1.0–2.0, z −1.0..0.
  - The manifolds and the brackets are in the chassis's cubes, at y 0.5–1.0.
  - Nothing of the helm reaches those cells now.
- **The helm's face anchors are gone.**
  - The visor's cells (−1, 1, 0) and (0, 1, 0) now have the helm's own
    flank cells beside them.
  - The flank cells' outer faces carry the side ports' markers at their
    centres. That leaves a face bare (`attachments.py`).
  - The brief asks only for the roof anchor.
- **Cubes** (in brackets, `0979630`): helm 12 (14), engine 16 (22), chassis
  34 (28).
- **Anchors** (`check_r03.py`; in brackets, `0979630`):
  - **helm:** roof 2 (face 2, roof 2);
  - **engine:** face 2, hanger 2, roof 4 (roof 6). The two deck anchors at
    y 1.5 are gone, as the helm's tail now covers the deck's front;
  - **chassis:** face 12, hanger 2 (face 6).
    - The new ones are on the hood's flanks behind the pods, at y 0.75 and
      z −0.75 and −0.25, and under the hood at z −0.25.
    - The flank anchors at z −0.75 lie under the manifold. Their upper ray,
      at y 0.9, meets the manifold at x ∓0.772, 0.172 m outside the centre
      ray's seat on the hood's flank (x ∓0.60).
    - `attachments.py` accepts this. It seats a face anchor by its centre
      ray, and asks the other rays only for a solid surface within 30°.
- **Triangles** (in brackets, `0979630`):
  - helm 15758 (18260);
  - chassis 30610 (29290);
  - engine 18476 (19528);
  - the wheels unchanged;
  - the base 93608, against the budget of 120000.
- **Centre of mass** (equal cube masses): z +0.165 (+0.202).

#### Findings on the way

- **The flank vents:**
  - The first full build of this round passed every check. Its contact
    check still listed a seam of 0.008 m between `r03_engine.guards` and
    `r03_helm.wall_vents`: the last flank vent touched the rear guard.
  - The vents moved forward, from z 0.32/0.46/0.60 to 0.30/0.43/0.56.
  - Every output below is from the rebuild, and that seam is gone.
- **The look renders:** before the checks I rendered the same five views into
  `<scratch>/r03f2/look`, to look at them. The captures below are a second
  render of the same .blend.

#### Checks

##### Build

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py
r03_wheel_front: 4 cubes, placements: 2
r03_wheel_rear: 6 cubes, placements: 2
r03_helm: 12 cubes, placements: 1
r03_engine: 16 cubes, placements: 1
r03_chassis: 34 cubes, placements: 1
r03_wheel_front: 4 pieces for 4 cubes, 6444 triangles, 0 triangles dropped
r03_wheel_rear: 6 pieces for 6 cubes, 7912 triangles, 0 triangles dropped
r03_helm: 12 pieces for 12 cubes, 15758 triangles, 0 triangles dropped
r03_engine: 16 pieces for 16 cubes, 18476 triangles, 0 triangles dropped
r03_chassis: 34 pieces for 34 cubes, 30610 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r03\r03_layout.json
saved ...\projects\scrap-arena\art\r03\r03.blend
r03_wheel_front: {'cubes': 4, 'pieces': 4, 'triangles': 6444, 'dropped_triangles': 0}
r03_wheel_rear: {'cubes': 6, 'pieces': 6, 'triangles': 7912, 'dropped_triangles': 0}
r03_helm: {'cubes': 12, 'pieces': 12, 'triangles': 15758, 'dropped_triangles': 0}
r03_engine: {'cubes': 16, 'pieces': 16, 'triangles': 18476, 'dropped_triangles': 0}
r03_chassis: {'cubes': 34, 'pieces': 34, 'triangles': 30610, 'dropped_triangles': 0}
```

Exit 0. I left out the glTF exporter's `INFO` lines. No line of the log
contains "warn", and none contains `is not valid`. The wheels' glbs came
out byte-identical to `0979630`'s: `git status` does not list them.

##### `verify_base`

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
Warning: Library file, loading empty scene
PASS r03_wheel_front: r03_wheel_front.glb has one piece per cube (cubes: 4)
PASS r03_wheel_rear: r03_wheel_rear.glb has one piece per cube (cubes: 6)
PASS r03_helm: r03_helm.glb has one piece per cube (cubes: 12)
PASS r03_engine: r03_engine.glb has one piece per cube (cubes: 16)
PASS r03_chassis: r03_chassis.glb has one piece per cube (cubes: 34)
PASS cubes: no cube belongs to two types (cubes placed: 82)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, 1) facing (0, 0, -1), on the core cells
PASS r03_wheel_front: 0 of the 6444 triangles cut are dropped (0.00%, limit 1%)
PASS r03_wheel_rear: 0 of the 7912 triangles cut are dropped (0.00%, limit 1%)
PASS r03_helm: 0 of the 15758 triangles cut are dropped (0.00%, limit 1%)
PASS r03_engine: 0 of the 18476 triangles cut are dropped (0.00%, limit 1%)
PASS r03_chassis: 0 of the 30610 triangles cut are dropped (0.00%, limit 1%)
PASS port r03_helm/top: 0.004 m from a solid surface of r03_helm (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r03_helm/left: 0.000 m from a solid surface of r03_helm (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_helm/right: 0.000 m from a solid surface of r03_helm (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_engine/rear: 0.000 m from a solid surface of r03_engine (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/front: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS r03_wheel_front: no anchors to measure
PASS r03_wheel_rear: no anchors to measure
PASS r03_helm: 2 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_engine: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_chassis: 14 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS anchor seats on own type: r03_helm: the seat probes of its 2 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_engine: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_chassis: the seat probes of its 14 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 60)
PASS occupancy present: r03_wheel_front: 1 shape (wheel 32 points)
PASS occupancy present: r03_wheel_rear: 1 shape (wheel 32 points)
PASS occupancy present: r03_helm: 7 shapes (flank_left 32 points, flank_right 32 points, shell_0 32 points, shell_1 32 points, shell_2 32 points, shell_3 32 points, shell_4 32 points)
PASS occupancy present: r03_engine: 12 shapes (guard_left_0 32 points, guard_left_1 32 points, guard_left_2 32 points, guard_left_3 32 points, guard_left_4 32 points, guard_right_0 32 points, guard_right_1 32 points, guard_right_2 32 points, guard_right_3 32 points, guard_right_4 32 points, tub 32 points, tail 32 points)
PASS occupancy present: r03_chassis: 21 shapes (hood_0 32 points, hood_1 32 points, hood_2 32 points, hood_3 32 points, floor 32 points, front_suspension_left 32 points, pod_left_0 32 points, pod_left_1 32 points, pod_left_2 32 points, pod_left_3 32 points, pod_left_4 32 points, pod_left_5 32 points, pipes_left 32 points, front_suspension_right 32 points, pod_right_0 32 points, pod_right_1 32 points, pod_right_2 32 points, pod_right_3 32 points, pod_right_4 32 points, pod_right_5 32 points, pipes_right 32 points)
PASS occupancy contains: r03_wheel_front: the 1592 vertices of its 13 parts lie inside its 1 hull within 0.02 m; none lies outside them
PASS occupancy contains: r03_wheel_rear: the 1784 vertices of its 13 parts lie inside its 1 hull within 0.02 m; the farthest, (-0.24, 0.281, 0.583) of r03_wheel_rear.tyre, is 0.000 m out
PASS occupancy contains: r03_helm: the 5893 vertices of its 30 parts lie inside its 7 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_engine: the 5556 vertices of its 31 parts lie inside its 12 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_chassis: the 7958 vertices of its 33 parts lie inside its 21 hulls within 0.02 m; none lies outside them
PASS triangles: the base is drawn with 93556 triangles (budget 120000)
verify r03: PASS
```

Exit 0.

##### Faces inside the occupancy

This is the check described under fix round 1,
`<scratch>/r03f1/face_occupancy.py`, unchanged.

```text
> blender -b --factory-startup -P <scratch>/r03f1/face_occupancy.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
PASS faces in occupancy: r03_wheel_front: 363164 samples on 2928 triangles (at most 0.01 m apart) against 1 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_wheel_rear: 736216 samples on 3216 triangles (at most 0.01 m apart) against 1 hulls; 12096 outside every hull, 0 beyond 0.02 m; worst 0.0000 m out at (-0.240, 0.259, 0.408) of r03_wheel_rear.tyre
PASS faces in occupancy: r03_helm: 2096655 samples on 11378 triangles (at most 0.01 m apart) against 7 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_engine: 2306853 samples on 10552 triangles (at most 0.01 m apart) against 12 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_chassis: 3964682 samples on 14872 triangles (at most 0.01 m apart) against 21 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
```

Exit 0. Every type has 0 samples beyond 0.02 m. The rear tyre's samples
outside every hull lie at 0.0000 m, on the hull's surface, as in fix
round 1.

##### The wheels under the game's motion

```text
> blender -b --factory-startup -P <scratch>/r03r/linkage_motion_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
centre of mass z, equal cube masses: +0.165 m over 82 cubes
linkage ends: 14 (tube ends hidden in a housing, left out: 14)
=== r03_wheel_front ===
r03_wheel_front left: footprint centre (-0.75, 0.5, -1.5), steers: True, poses 17 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (-0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (-0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0263 m at (21.25, 0.0, 'front_tie_rods', (-0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 84 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
     front_tie_rods x carrier: 56 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (-34.0/-0.150), front_arms 0.100 (-34.0/+0.150), front_springs 0.125 (-34.0/+0.050), front_dampers 0.137 (-34.0/-0.150), hood_rivets 0.143 (-34.0/-0.150), hood_ribs 0.147 (-34.0/-0.050), hood 0.149 (-34.0/-0.050), front_damper_shafts 0.153 (-34.0/+0.100), pod_valances 0.164 (-34.0/+0.100), front_brackets 0.164 (-34.0/+0.150), pod_bands 0.167 (-34.0/+0.150), pod_crests 0.222 (+34.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_front right: footprint centre (0.75, 0.5, -1.5), steers: True, poses 3 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0146 m at (34.0, -0.15, 'front_tie_rods', (0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (-34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 6 poses, e.g. ['-34.0/-0.150', '-34.0/+0.000', '-34.0/+0.150']
     front_tie_rods x carrier: 3 poses, e.g. ['+34.0/-0.150', '+34.0/+0.000', '+34.0/+0.150']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (+34.0/-0.150), front_arms 0.100 (+34.0/+0.150), front_springs 0.125 (+34.0/+0.000), front_dampers 0.137 (+34.0/+0.000), hood_rivets 0.143 (-34.0/+0.150), hood_ribs 0.147 (+34.0/+0.150), hood 0.149 (-34.0/+0.000), front_damper_shafts 0.153 (+34.0/+0.150), pod_valances 0.164 (-34.0/+0.150), front_brackets 0.164 (+34.0/+0.150), pod_bands 0.167 (-34.0/+0.150), pod_crests 0.222 (-34.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
=== r03_wheel_rear ===
r03_wheel_rear left: footprint centre (-0.75, 0.75, 1.5), steers: False, poses 1 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0146 m at (0.0, -0.15, 'rear_links', (-0.495, 0.83, 1.54)) (limit 0.03); worst rim gap 0.0337 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.032 (+0.0/+0.150), wall_bands 0.042 (+0.0/-0.050), shell 0.060 (+0.0/+0.050), walls 0.060 (+0.0/-0.150), hatch_frames 0.105 (+0.0/-0.050), tail_plate 0.111 (+0.0/-0.150), guards 0.125 (+0.0/+0.150), hatches 0.130 (+0.0/+0.000), guard_webs 0.148 (+0.0/+0.150), hatch_hinges 0.148 (+0.0/-0.050), tail_rivets 0.165 (+0.0/+0.050), buttresses 0.170 (+0.0/+0.150), guard_rivets 0.175 (+0.0/+0.150), guard_crests 0.180 (+0.0/+0.150), guard_lips 0.182 (+0.0/+0.150), bulkhead 0.185 (+0.0/+0.050), floor 0.185 (+0.0/-0.150), tub_rivets 0.188 (+0.0/-0.050), rear_brackets 0.190 (+0.0/-0.150), tub 0.190 (+0.0/-0.150), tail 0.190 (+0.0/+0.150), tail_hazard 0.196 (+0.0/-0.150), rear_springs 0.204 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.100), rear_damper_shafts 0.221 (+0.0/-0.150), rear_dampers 0.244 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_rear right: footprint centre (0.75, 0.75, 1.5), steers: False, poses 1 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0146 m at (0.0, -0.15, 'rear_links', (0.495, 0.83, 1.54)) (limit 0.03); worst rim gap 0.0337 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.032 (+0.0/+0.150), wall_bands 0.042 (+0.0/+0.000), shell 0.060 (+0.0/+0.150), walls 0.060 (+0.0/-0.150), hatch_frames 0.106 (+0.0/+0.000), tail_plate 0.111 (+0.0/-0.150), guards 0.125 (+0.0/+0.150), hatches 0.130 (+0.0/+0.000), guard_webs 0.148 (+0.0/+0.150), hatch_hinges 0.149 (+0.0/+0.000), tail_rivets 0.166 (+0.0/+0.000), buttresses 0.170 (+0.0/+0.150), guard_rivets 0.175 (+0.0/+0.150), guard_crests 0.180 (+0.0/+0.150), guard_lips 0.182 (+0.0/+0.150), bulkhead 0.185 (+0.0/+0.150), floor 0.185 (+0.0/+0.150), tub_rivets 0.188 (+0.0/+0.000), tub 0.190 (+0.0/+0.150), rear_brackets 0.190 (+0.0/-0.150), tail 0.190 (+0.0/+0.150), rear_springs 0.196 (+0.0/-0.150), tail_hazard 0.196 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.150), rear_damper_shafts 0.221 (+0.0/-0.150), rear_dampers 0.244 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
linkage motion r03: PASS
```

Exit 0.

- **The front:** unchanged from fix round 1.
  - The joints of R1 are inside the carrier's keep-clear, by up to
    0.1021 m.
  - The end gaps are 0.0263 and 0.0146 m.
  - The least clearance to the front tyre is 0.056 m for the tie rods and
    0.100 m for the arms.
- **The rear:**
  - No fixed part has a point inside the keep-clear, and none crosses the
    moving wheel.
  - The links' worst end gap is 0.0146 m (limit 0.03), and the worst rim
    gap 0.0337 m.
  - The nearest parts to the moving tyre are the helm's: wall rivets
    0.032 m, wall bands 0.042 m, shell and walls 0.060 m.

##### The helm against the rear tyre and carrier

`<scratch>/r03f2/helm_gaps.py` reads the saved .blend and the layout.

- **Poses:** for each rear wheel placement it takes 7 travel poses, from
  −0.15 to +0.15 m.
- **Groups:** it moves the wheel's tyre group (tyre, tread) and its carrier
  group (carrier, brake drum, brake fins, spindle).
- **Distance:** it measures the least distance between each helm part and
  each group, both ways:
  - from the helm part's surface samples, every 0.01 m on triangles within
    1.2 m of the hub, to the group's surface;
  - from the group's samples to the helm part's surface.
- **Overlaps** count as 0.

```text
> blender -b --factory-startup -P <scratch>/r03f2/helm_gaps.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
r03_wheel_rear left tyre: helm parts within 0.3 m, least gap (travel): wall_rivets 0.032 (+0.15), wall_bands 0.042 (-0.05), shell 0.060 (+0.05), walls 0.060 (-0.15), hatch_frames 0.104 (-0.15), hatches 0.107 (-0.15), hatch_hinges 0.117 (-0.05), tail 0.190 (+0.15), wall_vents 0.251 (+0.15)
r03_wheel_rear left carrier: helm parts within 0.3 m, least gap (travel): walls 0.257 (-0.15), shell 0.265 (+0.15), wall_bands 0.267 (-0.15)
r03_wheel_rear right tyre: helm parts within 0.3 m, least gap (travel): wall_rivets 0.032 (+0.15), wall_bands 0.042 (-0.05), shell 0.060 (+0.05), walls 0.060 (-0.15), hatch_frames 0.104 (-0.15), hatches 0.107 (-0.15), hatch_hinges 0.117 (-0.05), tail 0.190 (+0.15), wall_vents 0.251 (+0.15)
r03_wheel_rear right carrier: helm parts within 0.3 m, least gap (travel): walls 0.257 (-0.15), shell 0.265 (+0.15), wall_bands 0.267 (-0.15)
```

Exit 0. The smallest helm-to-tyre gap is 0.032 m, and the smallest
helm-to-carrier gap is 0.257 m. Both match the clearance check above where
they overlap.

##### Contact

```text
> blender -b --factory-startup -P <scratch>/t4b/contact.py -- ../art/r03/r03.blend r03
parts 120
PASS r03_chassis: its 33 parts are connected within 0.005 m
PASS r03_engine: its 31 parts are connected within 0.005 m
PASS r03_helm: its 30 parts are connected within 0.005 m
PASS r03_wheel_front: its 13 parts are connected within 0.005 m
PASS r03_wheel_rear: its 13 parts are connected within 0.005 m
PASS base: all 120 parts are connected within 0.01 m
seam r03_chassis.hood - r03_helm.chin 0.0060 m
seam r03_chassis.front_arms - r03_wheel_front.carrier 0.0070 m
seam r03_chassis.front_tie_rods - r03_wheel_front.carrier 0.0070 m
seam r03_engine.bulkhead - r03_helm.tail 0.0070 m
seam r03_engine.bulkhead - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.drive_shafts - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.rear_links - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.shaft_boots - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.tub - r03_helm.tail 0.0070 m
seam r03_chassis.hood - r03_helm.shell 0.0070 m
contact r03: PASS
```

Exit 0. The helm's tail meets the engine's bulkhead and tub, and the shell
and chin meet the hood's back.

##### Ports, hangers, links to the core, size, anchors

```text
> blender -b --factory-startup -P <scratch>/check_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend data/models/r03
PASS port r03_helm/top: cell (0, 3, 2) is r03_helm, p (0.0, 1.88, 1.11) within the face across: True, offset from the grid face -0.120 m, cell beyond n (0, 4, 2) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_top_ring
PASS port r03_helm/left: cell (-2, 1, 0) is r03_helm, p (-0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (-3, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_left_ring
PASS port r03_helm/right: cell (1, 1, 0) is r03_helm, p (0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (2, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_right_ring
PASS port r03_engine/rear: cell (0, 2, 4) is r03_engine, p (0.0, 1.04, 2.2) within the face across: True, offset from the grid face -0.300 m, cell beyond n (0, 2, 5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_engine.port_rear_ring
PASS hanger r03_engine/rear_left: cell (-2, 3, 3) is r03_engine, p (-1.28, 1.709, 1.55) within the face across: True, offset from the grid face +0.280 m, cell beyond n (-3, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_engine/rear_right: cell (1, 3, 3) is r03_engine, p (1.28, 1.709, 1.55) within the face across: True, offset from the grid face +0.280 m, cell beyond n (2, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS port r03_chassis/front: cell (0, 1, -5) is r03_chassis, p (0.0, 0.6, -2.32) within the face across: True, offset from the grid face -0.180 m, cell beyond n (0, 1, -6) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_chassis.port_front_ring
PASS hanger r03_chassis/front_left: cell (-2, 2, -3) is r03_chassis, p (-1.08, 1.46, -1.45) within the face across: True, offset from the grid face +0.080 m, cell beyond n (-3, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_chassis/front_right: cell (1, 2, -3) is r03_chassis, p (1.08, 1.46, -1.45) within the face across: True, offset from the grid face +0.080 m, cell beyond n (2, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS link r03_wheel_front@(-2, 0, -4): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_front@(1, 0, -3): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_rear@(-2, 0, 2): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_wheel_rear@(1, 0, 3): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_chassis@(-2, 0, -5): shares a face with ['core@(-1, 1, 1)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, 0)', 'r03_wheel_front@(-2, 0, -4)', 'r03_wheel_front@(1, 0, -3)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
PASS link r03_helm@(-2, 1, 0): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_engine@(-2, 0, 2): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_helm@(-2, 1, 0)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
PASS link core@(-1, 1, 1): shares a face with ['r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, 0)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
size with the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
size without the port markers: x -1.300..1.300 (2.600 m wide), y 0.050..1.970 (1.920 m high), z -2.398..2.360 (4.758 m long)
anchors r03_wheel_front:
anchors r03_wheel_rear:
anchors r03_helm: roof 2
  roof roof_1_2_1_+y cell (-1, 3, 1) p (-0.25, 2.0, 0.75) n [0.0, 1.0, 0.0] offset -0.28
  roof roof_2_2_1_+y cell (0, 3, 1) p (0.25, 2.0, 0.75) n [0.0, 1.0, 0.0] offset -0.28
anchors r03_engine: face 2, hanger 2, roof 4
  roof roof_0_3_0_+y cell (-2, 3, 2) p (-0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.295
  roof roof_0_3_1_+y cell (-2, 3, 3) p (-0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.295
  face face_1_1_2_+z cell (-1, 1, 4) p (-0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  face face_2_1_2_+z cell (0, 1, 4) p (0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  roof roof_3_3_0_+y cell (1, 3, 2) p (0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.295
  roof roof_3_3_1_+y cell (1, 3, 3) p (0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.295
  hanger rear_left cell (-2, 3, 3) p (-1.28, 1.709, 1.55) n [-1.0, 0.0, 0.0] offset 0.0
  hanger rear_right cell (1, 3, 3) p (1.28, 1.709, 1.55) n [1.0, 0.0, 0.0] offset 0.0
anchors r03_chassis: face 12, hanger 2
  face face_0_1_3_-x cell (-2, 1, -2) p (-1.0, 0.75, -0.75) n [-1.0, 0.0, 0.0] offset -0.4
  face face_0_1_4_-x cell (-2, 1, -1) p (-1.0, 0.75, -0.25) n [-1.0, 0.0, 0.0] offset -0.4
  face face_0_2_1_+x cell (-2, 2, -4) p (-0.5, 1.25, -1.75) n [1.0, 0.0, 0.0] offset 0.26
  face face_0_2_2_+x cell (-2, 2, -3) p (-0.5, 1.25, -1.25) n [1.0, 0.0, 0.0] offset 0.26
  face face_1_0_3_-y cell (-1, 0, -2) p (-0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_1_0_4_-y cell (-1, 0, -1) p (-0.25, 0.0, -0.25) n [0.0, -1.0, 0.0] offset -0.32
  face face_2_0_3_-y cell (0, 0, -2) p (0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_2_0_4_-y cell (0, 0, -1) p (0.25, 0.0, -0.25) n [0.0, -1.0, 0.0] offset -0.32
  face face_3_1_3_+x cell (1, 1, -2) p (1.0, 0.75, -0.75) n [1.0, 0.0, 0.0] offset -0.4
  face face_3_1_4_+x cell (1, 1, -1) p (1.0, 0.75, -0.25) n [1.0, 0.0, 0.0] offset -0.4
  face face_3_2_1_-x cell (1, 2, -4) p (0.5, 1.25, -1.75) n [-1.0, 0.0, 0.0] offset 0.26
  face face_3_2_2_-x cell (1, 2, -3) p (0.5, 1.25, -1.25) n [-1.0, 0.0, 0.0] offset 0.26
  hanger front_left cell (-2, 2, -3) p (-1.08, 1.46, -1.45) n [-1.0, 0.0, 0.0] offset 0.0
  hanger front_right cell (1, 2, -3) p (1.08, 1.46, -1.45) n [1.0, 0.0, 0.0] offset 0.0
PASS glbs in r03: ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb'], expected ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb']
```

Exit 0, with every check `PASS` and none `FAIL`. The size is unchanged.
Both rear wheels now share a face with the core.

##### The Godot import

```text
> godot --headless --path . --editor --quit
[   0% ] _update_scan_actions | r03_chassis.glb
[  16% ] _update_scan_actions | r03_engine.glb
[  33% ] _update_scan_actions | r03_helm.glb
[  50% ] _update_scan_actions | r03_wheel_front.glb
[  66% ] _update_scan_actions | r03_wheel_rear.glb
[   0% ] reimport | r03_chassis.glb
[  25% ] reimport | r03_engine.glb
[  50% ] reimport | r03_helm.glb
```

- These are all of the log's lines about `r03`, with the colour codes left
  out.
- Exit 0, and no line of the log contains "error" or "warn".
- Godot reimported the three glbs that changed. The `.import` files did not
  change: `git status` lists none of them.

##### The renders

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r03/r03.blend <repo>/<card>/captures m2-bases-2r --overlay
rendered ...\captures\m2-bases-2r-front.png
rendered ...\captures\m2-bases-2r-side.png
rendered ...\captures\m2-bases-2r-top.png
rendered ...\captures\m2-bases-2r-three_quarter.png
rendered ...\captures\m2-bases-2r-overlay.png
> python <scratch>/r07/png_strip.py <the five captures>
m2-bases-2r-front.png: removed 7 text chunks
m2-bases-2r-side.png: removed 7 text chunks
m2-bases-2r-top.png: removed 7 text chunks
m2-bases-2r-three_quarter.png: removed 7 text chunks
m2-bases-2r-overlay.png: removed 7 text chunks
> python <scratch>/t4b/png_chunks.py <the five captures>
m2-bases-2r-front.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-side.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-top.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-three_quarter.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-overlay.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
```

All five overwrite the round's captures under the same names. All five are
Blender renders, not the game.

**The hood's visible length in the side view.**
`<scratch>/r03f2/hood_side.py` reads the side capture.

- **Scale:** the side view is orthographic. `cel_preview.frame` sets its
  scale to 1.2 times the base's length, 4.758 m, over 1600 px, which is
  280.2 px/m. It centres the view on z −0.019 and y 1.01.
- **Method:** the script predicts the columns of the pods' back edge and the
  visor's foot. It then lists the ink spans (pixels darker than a threshold)
  on two rows. The threshold also catches the stacks and dark rust, so only
  the spans at the predicted columns count.

```text
> python <scratch>/r03f2/hood_side.py <card>/captures/m2-bases-2r-side.png
scale 280.2 px/m; predicted columns: pod back z -0.79 -> 583.9, visor foot z 0.005 -> 806.7, manifold back z -0.27 -> 729.7
y 0.95 (row 467): ink spans (px from, px to, z) [(540, 543, -0.941), (546, 547, -0.924), (576, 576, -0.818), (580, 735, -0.528), (739, 744, -0.228), (750, 754, -0.19), (759, 759, -0.165), (764, 769, -0.139), (773, 784, -0.096), (795, 797, -0.033), (801, 805, -0.008), (810, 823, 0.04), (829, 829, 0.084), (836, 839, 0.115)]
y 1.17 (row 405): ink spans (px from, px to, z) [(567, 571, -0.843), (583, 586, -0.788), (632, 634, -0.615), (638, 641, -0.592), (677, 692, -0.431), (728, 755, -0.228), (805, 808, 0.004), (812, 816, 0.031), (820, 825, 0.061), (848, 849, 0.154), (854, 856, 0.177)]
```

- **The hood shows for 0.80 m in the side view.** It runs from the pods'
  back edge (ink at px 583–586, z −0.788) to the visor's foot (ink at
  px 805–808, z 0.004).
- **The bank** covers its front 0.52 m (manifold z −0.79..−0.27).
  - Behind the last stack, the hood's top line runs clear for about 0.27 m
    to the visor, with the last top rib on it.
  - Under the manifold, the flank with the 03 shows for the full 0.80 m.
- **Comparison:** fix round 1 showed about 0.26–0.37 m, and study C about
  1.1 m.

**The sliver over the rear tyre (point 3).**
`<scratch>/r03f2/window.py` finds the background pixels in the side capture
between the helm and the rear guard (x 1000–1300, y 250–420 px). It converts
their extent with the same scale.

```text
> python <scratch>/r03f2/window.py <card>/captures/m2-bases-2r-side.png
scale 280.2 px/m; 2713 background px in x 1091..1223, y 319..373
model z 1.019..1.490, y 1.285..1.477
bg colour sample [250 183 107] [250 183 107]
```

I looked at each:

- `<card>/captures/m2-bases-2r-side.png`, Blender render, not the game:
  - **Hood:** the red hood shows from the pod's back to the visor's foot at
    mid-wheelbase.
  - **Pipes:** right behind the pod, the three stacks stand on their dark
    manifold and step up towards the helm. The 03 sits under the manifold,
    on the flank.
  - **Helm:** the rake climbs from the hood's back to the ridge, with the
    plinth on it. The side port's disc and the pointed hatch beside it sit
    ahead of the rear tyre, with three pointed vents above them.
  - **Rear guard:** its arch rises over the tyre and the tail. Between the
    tyre's top and the tail a sliver of background shows (point 3).
- `<card>/captures/m2-bases-2r-three_quarter.png`, Blender render, not the
  game:
  - **Front:** the pods stand ahead.
  - **Pipes:** behind the pods the stacks rise on each side of the hood,
    ahead of the visor and apart from it.
  - **Helm:** the visor's three lancet slits sit under its frame. The helm
    sits between the rear guards, with the top port's plinth on its roof.
- `<card>/captures/m2-bases-2r-front.png`, Blender render, not the game:
  - **Pods:** the gables, with their hazard panels and lamps.
  - **Between them:** the hood's ribs and the visor's three lancets.
  - **Above:** the stacks' tops rise over the pods' crests, at x ±0.69,
    and the plinth over the visor.
- `<card>/captures/m2-bases-2r-top.png`, Blender render, not the game:
  - **Front to back:** the pods and the hood's three vents. Then the stacks'
    caps on each flank, right behind the pods, and the hood's three top-only
    ribs.
  - **The helm:** the visor's slits, the roof with the keel and the top
    port, and the narrower tail between the rear guards, ahead of the deck
    hatch.
- `<card>/captures/m2-bases-2r-overlay.png`, Blender render, not the game:
  - **Occupancy:** the green hulls follow the pods, the hood and the helm.
    The pipe banks' hulls are tall prisms on the hood's flanks behind the
    pods.
  - **Ports and anchors:** the orange port glyphs are at the front, on the
    helm's flank beside the visor, on the roof and at the rear. The cyan
    anchors are on the helm's and the engine's roofs, the pods and the
    hood's flanks.
  - **Keep-clear:** the red keep-clear wireframes are unchanged.

What floats, reads as a box, or clutters:

- **Floats:** nothing, and the contact check passes.
- **Reads as a box:** from above, the helm's tail between the guards reads
  as a plain narrow box.
- **Clutters:** no. The stacks now stand apart from the visor, and the
  three-quarter view is quieter where they met in fix round 1.

##### The lineup (re-rendered, not committed)

```text
> blender -b --factory-startup -P <scratch>/t5/lineup.py -- <repo>/projects/scrap-arena/art <repo>/<card>/captures m2-bases-5-lineup
rendered ...\captures\m2-bases-5-lineup.png
LINEUP png {"file": "m2-bases-5-lineup.png", "text_chunks_removed": 7}
rendered ...\captures\m2-bases-5-lineup-side.png
LINEUP png {"file": "m2-bases-5-lineup-side.png", "text_chunks_removed": 7}
```

Exit 0. The run overwrote the uncommitted `m2-bases-5-lineup.png` and
`m2-bases-5-lineup-side.png`; Task 5 commits them.

- **Three-quarter:** R03 stands third, the smallest machine in the row.
  - Its pods, the stacks ahead of the helm, and the helm between the big
    rear wheels all read at that distance.
  - All four wheels are on the floor.
- **Side:**
  - **Profile:** the ridged pod, the stacks on the hood behind it, a low
    helm between the wheels, and the big rear wheel under the guard.
  - **Height:** it sits lower than the tank's hull and R07's cab.
  - **Hood:** it now shows between the pod and the helm.

#### Open after fix round 2

- **The core's back half is open at the sides** between the rear wheels'
  cubes (point 3).
  - In the Blender renders it shows as a sliver over the rear tyre. In the
    game it shows the core's own cubes.
  - Closing it would need either of two things, both outside this round:
    - the rear wheel's cubes ending lower;
    - a shared rule that lets a body type place panels in a wheel's cubes.
- **The hood in the side view** shows for 0.80 m, against about 1.1 m in C.
  - The pods, 1.50–1.68 m tall over the ruled front wheels, still hide its
    front part.
  - The bank covers its front 0.52 m, as C's did.
- **Anchors:**
  - The helm's face anchors are gone; its roof anchors remain.
  - The chassis's flank anchors at z −0.75 lie under the manifold
    (deviations, above).
- **As before:**
  - the game does not read R03 yet;
  - the top port's `p` still sits 0.12 m below its cube's top face.
- **The look is the agent's reading of study C.** The owner has not seen
  this round.

#### Personal-data checks (fix round 2)

The check covers every file this round commits:

- the build script and the layout;
- this evidence file;
- the .blend, as stored and decompressed from zstd;
- the three changed glbs;
- the five captures.

It searches as the rework's check above does, ignoring case, for the five
strings the brief names and the owner's e-mail address. Each is labelled
with one character in brackets.

```text
> python -I <scratch>/t4b/unzstd_blend.py projects/scrap-arena/art/r03/r03.blend <scratch>/r03r/r03.raw.blend
projects/scrap-arena/art/r03/r03.blend: 432998 bytes, starts 28b52ffd
decompressed: 3266691 bytes, starts b'BLENDER17-01'
> python <scratch>/r03r/pd_check.py <scratch>/r03r/email.txt <the files above>
projects/scrap-arena/art/r03/build_r03.py: 66686 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/art/r03/r03_layout.json: 109876 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/evidence/m2-bases-2.md: 182002 bytes, U[t]ente 0, A[p]pData 1, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0; lines [14]
projects/scrap-arena/art/r03/r03.blend: 432998 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
<scratch>/r03r/r03.raw.blend: 3266691 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_chassis.glb: 1277968 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_engine.glb: 787004 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_helm.glb: 590680 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-front.png: 1809744 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-side.png: 1683932 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-top.png: 1903212 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-three_quarter.png: 1844404 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-overlay.png: 1984430 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
personal data: FOUND
```

Exit 1, for the one match the rework's check explains: line 14 of this
file, the name of the local application-data environment variable in the
Godot command at the top. Every other count is 0. I ran the check on this
file before pasting the output in; run again afterwards, it finds the same
single match. The e-mail file and the decompressed .blend were deleted
after the run.

### Rework round 3 (owner: Carmageddon / Mad Max)

Date: 2026-12-28. The machine, tools, conventions and placeholders are those
of the rework above. Source revision: `2c7b0d6` plus this round's changes;
the commit that adds this subsection is the code its results describe. Where
this subsection gives other values than the sections above, these hold from
its commit on. Every result here is an agent check or an agent's look at a
Blender render, not the owner's acceptance.

#### The owner's words and the controller's reading

The owner looked at fix round 2's renders, with the longer hood, and wrote:

> i para ruote sono troppo grandi, e pure quei 3 tubi non mi piacciono. qualcosa tra carmageddon e mad-max

"Para ruote" means wheel guards or fenders. The controller read it as three
changes:

1. **Fenders much smaller.**
   - Low, tight guards that follow the tyre. Their top stands just above
     the tyre's highest point at full upward travel, plus clearance: about
     1.15–1.25 m.
   - No wider than the tyre's steering sweep needs, clearing ±34° of steer
     and ±0.15 m of travel. Open wheels with cycle wings, or small flared
     arches on the body, are both fine.
   - The rear guards slimmed and brought close to the tyre, still clearing
     travel.
   - With low guards the whole hood should read in the side view; record
     its visible length.
2. **No organ pipes.**
   - The three stacks per side and their manifolds go.
   - Short exhausts exit low at the sides, horizontal or angled back,
     behind the front wheels or along the sills. Never vertical stacks.
   - A generic hot-rod supercharger scoop through the hood is allowed.
3. **Character between Carmageddon and Mad Max:** a 90s car-combat and
   post-apocalyptic wasteland racer.
   - **Cues:** scrap plates welded on in patches, a spiked ram or bull bar,
     blades or spikes where they read, bolted-on armour, mismatched panels.
   - **Keep:** the long low hood, the low raked helm with its lancet visor
     slits, the big rear wheels, the 0.45 / 0.70 m radii and the core's
     position.
   - **Drop:** any pinnacle-like gothic trim.
   - **Originality stays strict:** no copy of any specific vehicle from those
     films or games, and no names, logos or emblems.

Everything else stays as the brief and the earlier rulings set: module
types, ports and anchors (with the helm's roof anchor), occupancy, the
checks, the personal-data check and committing by exact path.

#### What changed

1. **Cycle wings replace the front pods.**
   - **Shape:** each wing is a thin band bent over the front tyre.
     - It is centred 0.1 m above the hub at rest, at (z −1.5, y 0.6). It
       runs from 20° behind the hub to 150° ahead, with 0° pointing back
       along +z.
     - Its underside follows the outline of the front keep-clear volumes
       swept across the wing's width, 0.025 m off them (`wing_hull` in the
       build script).
   - **Size:**
     - The band spans x 0.62–1.10 and is 0.028 m thick, with a steel rim
       out to x 1.13. The tyre spans x 0.65–1.05 at rest.
     - At the crown the underside is at y 1.194, the band's top at 1.222
       and the rim's top at 1.244. The pods stood 1.50–1.68 m tall.
     - Its back end is at (z −0.88, y 0.83) and its front end at
       (z −2.08, y 0.93).
   - **At rest** the crown stands 0.244 m above the tyre's top (y 0.95).
     That room takes the full bump of 0.15 m at full steer. The least
     clearance to the moving tyre is 0.139 m, from the motion check below.
   - **Details:**
     - a steel plate riveted on the crown, from 98° to 132°, and rivets
       along the rim;
     - two stays per wing. One is a flat strut from the hood's side to the
       wing's back end. The other is a tube from a bolted foot beside the
       prow, at (±0.3, 0.52, −2.13), to the wing's front at 147°.
   - **Why wings:** I chose cycle wings on stays, with open front wheels,
     over flared arches on the body. An arch has to come down beside the
     tyre's sweep to the hood, and that side wall is what hid the hood.
2. **Side exhausts replace the stacks and their manifolds.**
   - **The pipe:** one per side, radius 0.055 m.
     - It leaves the hood's flank behind the front wheel at
       (±0.55, 0.62, −0.76).
     - It bends out and down to the sill, reaching y 0.40 by z −0.5, and
       runs back along the sill to z 0.24.
     - It ends angled out and back at (±0.81, 0.39, 0.46), ahead of the
       rear tyre, whose front is at z 0.8.
   - **Details:** a flared tip with a dark bore, a perforated heat shield
     over z −0.4..0.1, and two clamps (z −0.46 and 0.18) on brackets from
     the floor.
   - **Clearance:** 0.220 m from the moving front tyre.
3. **A supercharger scoop** stands on the hood's top.
   - It lies along the hood's slope over z −0.97..−0.65 and is 0.30 m
     wide.
   - It has a base plate, a finned case, a pulley, and a wedge scoop with
     an open mouth and two grille bars.
   - It is a generic hot-rod shape.
4. **A spiked ram and a bull bar** stand at the front.
   - **The ram:** a chisel-faced steel block across the prow, under the
     front port.
     - It spans y 0.24–0.415 and x ±0.5. It runs from z −2.2 forward to
       −2.33 at its top and −2.4 at its bottom.
     - It has hazard stripes on its slope and four spikes, with tips at
       z −2.49.
   - **The bull bar:** a tube hoop of radius 0.026 m.
     - Its uprights stand at x ±0.46, from y 0.4 to 0.9, at z −2.3.
     - Braces run back from it to the hood's nose.
     - It has spikes on its top bar and uprights, and two lamps on top at
       (±0.34, 0.98, −2.3).
   - **The front port** is unchanged, at (0, 0.6, −2.32), inside the hoop.
5. **Scrap patches** are welded and riveted on the hood, in mismatched
   colours: a steel cap bent over its nose, and four plates on its
   shoulders, two steel and two tan, on alternate sides.
6. **Slimmer rear guards** (in brackets, `2c7b0d6`):
   - underside radius 0.905 m about the hub (0.93);
   - thickness 0.045 m (0.06);
   - reach ±0.72 m along z (±0.86), over x 0.64–1.27 (0.64–1.28);
   - top at the crown y 1.70 (1.74, with crests to 1.73).
   - **Gone:** the crests and the buttresses.
   - **Added:** a lip along the outer edge, rivets, a red scrap plate on top,
     and two straps per side from the deck's edge.
   - **Clearance:** 0.100 m from the moving rear tyre (0.125).
   - **The limit:** the guard sits as close to the tyre as the rear wheel's
     cubes allow (deviations, below).
7. **Gothic trim is gone.**
   - The rear guards lost their crests and buttresses.
   - The helm's pointed hatches and their frames are now chamfered
     rectangles.
   - The flank's three pointed vents are now three slots.
   - The engine deck's pointed louvres are now chamfered.
   - The visor's lancet frame and its three slits stay, as asked.
8. **Tail spikes:** two short spikes point back from the tail plate, at
   x ±0.59 and y 0.59.
9. **The front coil-overs:**
   - In `2c7b0d6` the pods held their top brackets.
   - The brackets now reach a tower plate down the hood's flank, at
     x 0.285–0.32 and y 0.64–0.96.
10. **The number 03** moved back 0.04 m, to z −0.56..−0.24 on each flank,
    above the exhaust's header.
11. **Hangers** (in brackets, `2c7b0d6`):
    - **front:** on the wings' rims, at (±1.13, 1.217, −1.446) in cells
      (−2, 2, −3) and (1, 2, −3). Before, (±1.08, 1.46, −1.45), on the
      pods;
    - **rear:** on the guards' outer edge, at (±1.27, 1.674, 1.55). Before,
      (±1.28, 1.709, 1.55).
12. **Unchanged:**
    - the module types, the ports and the core at (−1, 1, 1);
    - the helm's shape and its roof anchors;
    - the wheels, whose glbs are byte-identical to `2c7b0d6`'s;
    - the floor, the rear suspension and the engine's tub.

#### Deviations, updated

- **The chassis's content against the brief:** `r03_chassis` no longer
  carries pods or pipes. It now carries the hood with its patches, the ram
  and bull bar, the scoop, the front suspension, the wings with their stays,
  the exhausts and the floor.
- **Direction C's gothic trim:** this round removed it, by the owner's
  words, except for the visor's lancets (point 7).
- **No hub spikes.** The wheels are their own module types, and a spike
  has to stand out past the tyre's outer wall.
  - The front keep-clear ends 0.045 m outside that wall: its cylinders
    reach 0.245 m from the tyre's centre plane, and the wall 0.2 m.
  - The rear keep-clear ends 0.03 m outside it (x 1.27 against 1.24).
  - A spike that short would not read, so the wheels stay unchanged.
- **The rear guards are limited by the wheel's cubes.**
  - The rear wheel's cubes take x ±0.5..1.0, y 0..1.5 and z 1.0..2.0. The
    cut drops any body geometry inside them.
  - So the guard's underside must stay above y 1.5 within 0.5 m of the hub
    along z. That needs a radius of at least √(0.75² + 0.5²) = 0.9014 m
    about the hub. The build uses 0.905.
- **The front wings stand 0.244 m above the tyre at rest**, so that they
  clear full bump at full steer. Their top, 1.244 m, is in the controller's
  range.
- **Anchors** (`check_r03.py`; in brackets, `2c7b0d6`):
  - **helm:** roof 2 (roof 2);
  - **engine:** face 2, hanger 2, roof 4 (the same). The roof anchors' offset
    is −0.336 (−0.295), as the guards are lower;
  - **chassis:** face 6, hanger 2 (face 12, hanger 2).
    - The four anchors on the pods' inner faces went with the pods.
    - The flank anchors at z −0.75 are bare. The exhaust's header crosses
      their lower rays, at y 0.6, and `attachments.py` leaves a face bare
      when a tube is in the way of any of its rays.
    - The flank anchors at z −0.25 now seat on the 03's raised digits, at
      offset −0.384 (−0.4). The probe below shows it.
- **Cubes:** helm 12, engine 16, chassis 34, the same as in `2c7b0d6`.
- **Triangles** (in brackets, `2c7b0d6`):
  - helm 15746 (15758);
  - engine 16988 (18476);
  - chassis 29282 (30610);
  - the wheels unchanged;
  - the base 90728 (93608), against the budget of 120000.
- **Size** (in brackets, `2c7b0d6`):
  - 2.580 m wide (2.600);
  - 1.844 m high without the port markers (1.920);
  - 4.847 m long (4.758). The ram's spikes add the length at the front.
- **Centre of mass** (equal cube masses): z +0.165, unchanged.

#### Findings on the way

- **Contact:** the first build of this round failed the contact check.
  - Without the buttresses, the rear guards, with their webs, lips, plates
    and rivets, no longer touched the tub. The gap from the bulkhead to the
    guards' webs was 0.013 m.
  - The guards now carry two straps each from the deck's edge. The straps
    step up over y 1.503 at |x| > 0.5, so nothing enters the rear wheel's
    cubes.
- **What I changed after looking at the draft renders** (in scratch):
  - the exhaust's header crossed the lower corner of the 03 in the side
    view, so the number moved back 0.04 m;
  - the wings' front ends ran to 160°, and I cut them to 150°;
  - the rear guards reached ±0.8 m, and I cut them to ±0.72 m.
- Every output below is from the final build.

#### Checks

##### Build

```text
> blender -b --factory-startup -P ../art/r03/build_r03.py
r03_wheel_front: 4 cubes, placements: 2
r03_wheel_rear: 6 cubes, placements: 2
r03_helm: 12 cubes, placements: 1
r03_engine: 16 cubes, placements: 1
r03_chassis: 34 cubes, placements: 1
r03_wheel_front: 4 pieces for 4 cubes, 6444 triangles, 0 triangles dropped
r03_wheel_rear: 6 pieces for 6 cubes, 7912 triangles, 0 triangles dropped
r03_helm: 12 pieces for 12 cubes, 15746 triangles, 0 triangles dropped
r03_engine: 16 pieces for 16 cubes, 16988 triangles, 0 triangles dropped
r03_chassis: 34 pieces for 34 cubes, 29282 triangles, 0 triangles dropped
wrote ...\projects\scrap-arena\art\r03\r03_layout.json
saved ...\projects\scrap-arena\art\r03\r03.blend
r03_wheel_front: {'cubes': 4, 'pieces': 4, 'triangles': 6444, 'dropped_triangles': 0}
r03_wheel_rear: {'cubes': 6, 'pieces': 6, 'triangles': 7912, 'dropped_triangles': 0}
r03_helm: {'cubes': 12, 'pieces': 12, 'triangles': 15746, 'dropped_triangles': 0}
r03_engine: {'cubes': 16, 'pieces': 16, 'triangles': 16988, 'dropped_triangles': 0}
r03_chassis: {'cubes': 34, 'pieces': 34, 'triangles': 29282, 'dropped_triangles': 0}
```

Exit 0. I left out the glTF exporter's `INFO` lines. No line of the log
contains "warn", "error" or `is not valid`. The wheels' glbs came out
byte-identical to `2c7b0d6`'s: `git status` does not list them.

##### `verify_base`

```text
> blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
Warning: Library file, loading empty scene
PASS r03_wheel_front: r03_wheel_front.glb has one piece per cube (cubes: 4)
PASS r03_wheel_rear: r03_wheel_rear.glb has one piece per cube (cubes: 6)
PASS r03_helm: r03_helm.glb has one piece per cube (cubes: 12)
PASS r03_engine: r03_engine.glb has one piece per cube (cubes: 16)
PASS r03_chassis: r03_chassis.glb has one piece per cube (cubes: 34)
PASS cubes: no cube belongs to two types (cubes placed: 82)
PASS cubes: the core cells are free (core cells: 8)
PASS core: placed at (-1, 1, 1) facing (0, 0, -1), on the core cells
PASS r03_wheel_front: 0 of the 6444 triangles cut are dropped (0.00%, limit 1%)
PASS r03_wheel_rear: 0 of the 7912 triangles cut are dropped (0.00%, limit 1%)
PASS r03_helm: 0 of the 15746 triangles cut are dropped (0.00%, limit 1%)
PASS r03_engine: 0 of the 16988 triangles cut are dropped (0.00%, limit 1%)
PASS r03_chassis: 0 of the 29282 triangles cut are dropped (0.00%, limit 1%)
PASS port r03_helm/top: 0.004 m from a solid surface of r03_helm (limit 0.02), n (0, 1, 0) on an axis, u (0, 0, -1) perpendicular
PASS port r03_helm/left: 0.000 m from a solid surface of r03_helm (limit 0.02), n (-1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_helm/right: 0.000 m from a solid surface of r03_helm (limit 0.02), n (1, 0, 0) on an axis, u (0, 1, 0) perpendicular
PASS port r03_engine/rear: 0.000 m from a solid surface of r03_engine (limit 0.02), n (0, 0, 1) on an axis, u (0, 1, 0) perpendicular
PASS port r03_chassis/front: 0.000 m from a solid surface of r03_chassis (limit 0.02), n (0, 0, -1) on an axis, u (0, 1, 0) perpendicular
PASS r03_wheel_front: no anchors to measure
PASS r03_wheel_rear: no anchors to measure
PASS r03_helm: 2 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_engine: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS r03_chassis: 8 anchor offsets measured again within 0.01 m; face, roof and hanger seats on a solid surface; the rays of face, roof, edge and corner anchors meet a solid part of a body type
PASS anchor seats on own type: r03_helm: the seat probes of its 2 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_engine: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS anchor seats on own type: r03_chassis: the seat probes of its 8 anchors first meet its own parts, at its placement
PASS keep-clear: no port or anchor inside a keep-clear volume (volumes placed: 60)
PASS occupancy present: r03_wheel_front: 1 shape (wheel 32 points)
PASS occupancy present: r03_wheel_rear: 1 shape (wheel 32 points)
PASS occupancy present: r03_helm: 7 shapes (flank_left 32 points, flank_right 32 points, shell_0 32 points, shell_1 32 points, shell_2 32 points, shell_3 32 points, shell_4 32 points)
PASS occupancy present: r03_engine: 8 shapes (guard_left_1 32 points, guard_left_2 32 points, guard_left_3 32 points, guard_right_1 32 points, guard_right_2 32 points, guard_right_3 32 points, tub 32 points, tail 32 points)
PASS occupancy present: r03_chassis: 27 shapes (hood_0 32 points, hood_1 32 points, hood_2 32 points, hood_3 32 points, ram 32 points, blower 32 points, floor 32 points, front_suspension_left 32 points, wing_left_0 32 points, wing_left_1 32 points, wing_left_2 32 points, wing_left_3 32 points, wing_left_4 32 points, stays_left_0 32 points, stays_left_1 32 points, exhaust_left_0 32 points, exhaust_left_1 32 points, front_suspension_right 32 points, wing_right_0 32 points, wing_right_1 32 points, wing_right_2 32 points, wing_right_3 32 points, wing_right_4 32 points, stays_right_0 32 points, stays_right_1 32 points, exhaust_right_0 32 points, exhaust_right_1 32 points)
PASS occupancy contains: r03_wheel_front: the 1592 vertices of its 13 parts lie inside its 1 hull within 0.02 m; none lies outside them
PASS occupancy contains: r03_wheel_rear: the 1784 vertices of its 13 parts lie inside its 1 hull within 0.02 m; the farthest, (-0.24, 0.281, 0.583) of r03_wheel_rear.tyre, is 0.000 m out
PASS occupancy contains: r03_helm: the 5649 vertices of its 30 parts lie inside its 7 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_engine: the 5544 vertices of its 32 parts lie inside its 8 hulls within 0.02 m; none lies outside them
PASS occupancy contains: r03_chassis: the 8908 vertices of its 50 parts lie inside its 27 hulls within 0.02 m; none lies outside them
PASS triangles: the base is drawn with 90728 triangles (budget 120000)
verify r03: PASS
```

Exit 0.

##### Faces inside the occupancy

```text
> blender -b --factory-startup -P <scratch>/r03f1/face_occupancy.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
PASS faces in occupancy: r03_wheel_front: 363164 samples on 2928 triangles (at most 0.01 m apart) against 1 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_wheel_rear: 736216 samples on 3216 triangles (at most 0.01 m apart) against 1 hulls; 12096 outside every hull, 0 beyond 0.02 m; worst 0.0000 m out at (-0.240, 0.259, 0.408) of r03_wheel_rear.tyre
PASS faces in occupancy: r03_helm: 2121444 samples on 10890 triangles (at most 0.01 m apart) against 7 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_engine: 2195179 samples on 10496 triangles (at most 0.01 m apart) against 8 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
PASS faces in occupancy: r03_chassis: 3261745 samples on 16852 triangles (at most 0.01 m apart) against 27 hulls; 0 outside every hull, 0 beyond 0.02 m; none outside them
```

Exit 0. Every type has 0 samples beyond 0.02 m. The rear tyre's samples
outside every hull lie at 0.0000 m, on the hull's surface, as before.

##### The wheels under the game's motion

```text
> blender -b --factory-startup -P <scratch>/r03r/linkage_motion_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
centre of mass z, equal cube masses: +0.165 m over 82 cubes
linkage ends: 14 (tube ends hidden in a housing, left out: 14)
=== r03_wheel_front ===
r03_wheel_front left: footprint centre (-0.75, 0.5, -1.5), steers: True, poses 17 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (-0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (-0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0263 m at (21.25, 0.0, 'front_tie_rods', (-0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 84 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
     front_tie_rods x carrier: 56 poses, e.g. ['-34.0/-0.150', '-34.0/-0.100', '-34.0/-0.050']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (-34.0/-0.150), front_arms 0.100 (-34.0/+0.150), front_springs 0.125 (-34.0/+0.050), front_dampers 0.137 (-34.0/-0.150), wings 0.139 (-34.0/+0.150), hood_rivets 0.143 (-34.0/-0.150), hood_ribs 0.147 (-34.0/-0.050), hood 0.149 (-34.0/-0.050), front_brackets 0.150 (-34.0/+0.150), front_damper_shafts 0.153 (-34.0/+0.100), stays 0.155 (+34.0/+0.150), hood_patch_rivets 0.161 (+34.0/+0.150), wing_rims 0.164 (+0.0/+0.150), hood_patches_tan 0.168 (+34.0/+0.150), wing_plates 0.169 (-34.0/+0.150), wing_rivets 0.173 (-34.0/+0.150), exhausts 0.220 (+34.0/+0.100)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_front right: footprint centre (0.75, 0.5, -1.5), steers: True, poses 3 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     r03_chassis.front_arms [linkage]: 11254 points, deepest 0.1021 m in carrier at (0.495, 0.402, -1.5)
     r03_chassis.front_tie_rods [linkage]: 2036 points, deepest 0.0927 m in carrier at (0.495, 0.5, -1.57)
  3. linkage ends near the wheel: 3; worst gap 0.0146 m at (34.0, -0.15, 'front_tie_rods', (0.495, 0.5, -1.59)) (limit 0.03); worst rim gap 0.0393 m at (-34.0, 0.15, 'front_arms')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     front_arms x carrier: 6 poses, e.g. ['-34.0/-0.150', '-34.0/+0.000', '-34.0/+0.150']
     front_tie_rods x carrier: 3 poses, e.g. ['+34.0/-0.150', '+34.0/+0.000', '+34.0/+0.150']
  5. least clearance from the moving tyre, parts within 0.25 m: front_tie_rods 0.056 (+34.0/-0.150), front_arms 0.100 (+34.0/+0.150), front_springs 0.125 (+34.0/+0.000), front_dampers 0.137 (+34.0/+0.000), wings 0.139 (+34.0/+0.150), hood_rivets 0.143 (-34.0/+0.150), hood_ribs 0.147 (+34.0/+0.150), hood 0.149 (-34.0/+0.000), front_brackets 0.150 (+34.0/+0.150), front_damper_shafts 0.153 (+34.0/+0.150), stays 0.155 (-34.0/+0.150), hood_patch_rivets 0.157 (+34.0/+0.150), wing_rims 0.164 (+0.0/+0.150), hood_patches 0.167 (+34.0/+0.150), wing_plates 0.169 (+34.0/+0.150), wing_rivets 0.173 (+34.0/+0.150), hood_patches_tan 0.220 (-34.0/+0.150), exhausts 0.222 (-34.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
=== r03_wheel_rear ===
r03_wheel_rear left: footprint centre (-0.75, 0.75, 1.5), steers: False, poses 1 x 7
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0146 m at (0.0, -0.15, 'rear_links', (-0.495, 0.83, 1.54)) (limit 0.03); worst rim gap 0.0337 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.032 (+0.0/+0.150), wall_bands 0.042 (+0.0/-0.050), shell 0.060 (+0.0/+0.050), walls 0.060 (+0.0/-0.150), guards 0.100 (+0.0/+0.150), hatch_frames 0.104 (+0.0/+0.150), tail_plate 0.111 (+0.0/-0.150), hatches 0.130 (+0.0/+0.100), guard_lips 0.137 (+0.0/+0.150), guard_rivets 0.144 (+0.0/+0.150), guard_webs 0.148 (+0.0/+0.150), hatch_hinges 0.148 (+0.0/-0.050), guard_plates 0.150 (+0.0/+0.150), tail_spikes 0.153 (+0.0/-0.150), tail_rivets 0.165 (+0.0/+0.050), guard_straps 0.166 (+0.0/+0.150), bulkhead 0.185 (+0.0/+0.050), floor 0.185 (+0.0/-0.150), tub_rivets 0.188 (+0.0/-0.050), rear_brackets 0.190 (+0.0/-0.150), tub 0.190 (+0.0/-0.150), tail 0.190 (+0.0/+0.150), tail_hazard 0.196 (+0.0/-0.150), rear_springs 0.204 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.100), rear_damper_shafts 0.221 (+0.0/-0.150), rear_dampers 0.244 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
r03_wheel_rear right: footprint centre (0.75, 0.75, 1.5), steers: False, poses 1 x 3
  1. moving wheel vertices outside its keep-clear volumes: 0
  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):
     none
  3. linkage ends near the wheel: 4; worst gap 0.0146 m at (0.0, -0.15, 'rear_links', (0.495, 0.83, 1.54)) (limit 0.03); worst rim gap 0.0337 m at (0.0, 0.15, 'rear_links')
  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):
     none
  5. least clearance from the moving tyre, parts within 0.25 m: wall_rivets 0.032 (+0.0/+0.150), wall_bands 0.042 (+0.0/+0.000), shell 0.060 (+0.0/+0.150), walls 0.060 (+0.0/-0.150), guards 0.100 (+0.0/+0.150), hatch_frames 0.104 (+0.0/+0.150), tail_plate 0.111 (+0.0/-0.150), hatches 0.131 (+0.0/+0.150), guard_lips 0.137 (+0.0/+0.150), guard_rivets 0.144 (+0.0/+0.150), guard_webs 0.148 (+0.0/+0.150), hatch_hinges 0.149 (+0.0/+0.000), guard_plates 0.150 (+0.0/+0.150), tail_spikes 0.153 (+0.0/-0.150), guard_straps 0.166 (+0.0/+0.150), tail_rivets 0.166 (+0.0/+0.000), bulkhead 0.185 (+0.0/+0.150), floor 0.185 (+0.0/+0.150), tub_rivets 0.188 (+0.0/+0.000), tub 0.190 (+0.0/+0.150), rear_brackets 0.190 (+0.0/-0.150), tail 0.190 (+0.0/+0.150), rear_springs 0.196 (+0.0/-0.150), tail_hazard 0.196 (+0.0/-0.150), tail_hazard_bars 0.204 (+0.0/-0.150), rear_damper_shafts 0.221 (+0.0/-0.150), rear_dampers 0.244 (+0.0/+0.150)
     fixed parts whose surface crosses the moving tyre: none
linkage motion r03: PASS
```

Exit 0.

- **The front:** the linkage is unchanged.
  - The joints of R1 are inside the carrier's keep-clear, by up to
    0.1021 m.
  - The end gaps are 0.0263 and 0.0146 m.
- **The new parts' least clearances to the front tyre:**
  - wings 0.139 m, stays 0.155 m, wing rims 0.164 m;
  - hood patches 0.157–0.220 m, exhausts 0.220–0.222 m.
  - Each wing's worst pose is full steer with full bump.
- **The rear:**
  - no fixed part has a point inside the keep-clear, and none crosses the
    moving wheel;
  - the guards are at 0.100 m, the lips at 0.137 m, the straps at 0.166 m
    and the tail spikes at 0.153 m;
  - the helm's parts are as in fix round 2, nearest the wall rivets at
    0.032 m.
- I did not run `helm_gaps.py` again. The helm's shell, walls and bands did
  not move, and the check above lists the same helm parts at the same
  clearances.

##### Contact

```text
> blender -b --factory-startup -P <scratch>/t4b/contact.py -- ../art/r03/r03.blend r03
parts 138
PASS r03_chassis: its 50 parts are connected within 0.005 m
PASS r03_engine: its 32 parts are connected within 0.005 m
PASS r03_helm: its 30 parts are connected within 0.005 m
PASS r03_wheel_front: its 13 parts are connected within 0.005 m
PASS r03_wheel_rear: its 13 parts are connected within 0.005 m
PASS base: all 138 parts are connected within 0.01 m
seam r03_chassis.hood - r03_helm.chin 0.0060 m
seam r03_chassis.front_arms - r03_wheel_front.carrier 0.0070 m
seam r03_chassis.front_tie_rods - r03_wheel_front.carrier 0.0070 m
seam r03_engine.bulkhead - r03_helm.tail 0.0070 m
seam r03_engine.bulkhead - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.drive_shafts - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.rear_links - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.shaft_boots - r03_wheel_rear.carrier 0.0070 m
seam r03_engine.tub - r03_helm.tail 0.0070 m
seam r03_chassis.hood - r03_helm.shell 0.0070 m
contact r03: PASS
```

Exit 0.

##### Ports, hangers, links to the core, size, anchors

```text
> blender -b --factory-startup -P <scratch>/check_r03.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend data/models/r03
PASS port r03_helm/top: cell (0, 3, 2) is r03_helm, p (0.0, 1.88, 1.11) within the face across: True, offset from the grid face -0.120 m, cell beyond n (0, 4, 2) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_top_ring
PASS port r03_helm/left: cell (-2, 1, 0) is r03_helm, p (-0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (-3, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_left_ring
PASS port r03_helm/right: cell (1, 1, 0) is r03_helm, p (0.62, 0.72, 0.25) within the face across: True, offset from the grid face -0.380 m, cell beyond n (2, 1, 0) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_helm.port_right_ring
PASS port r03_engine/rear: cell (0, 2, 4) is r03_engine, p (0.0, 1.04, 2.2) within the face across: True, offset from the grid face -0.300 m, cell beyond n (0, 2, 5) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_engine.port_rear_ring
PASS hanger r03_engine/rear_left: cell (-2, 3, 3) is r03_engine, p (-1.27, 1.674, 1.55) within the face across: True, offset from the grid face +0.270 m, cell beyond n (-3, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_engine/rear_right: cell (1, 3, 3) is r03_engine, p (1.27, 1.674, 1.55) within the face across: True, offset from the grid face +0.270 m, cell beyond n (2, 3, 3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS port r03_chassis/front: cell (0, 1, -5) is r03_chassis, p (0.0, 0.6, -2.32) within the face across: True, offset from the grid face -0.180 m, cell beyond n (0, 1, -6) is free, surface under p faces n by 1.0, out along n for 0.3 m meets r03_chassis.port_front_ring
PASS hanger r03_chassis/front_left: cell (-2, 2, -3) is r03_chassis, p (-1.13, 1.217, -1.446) within the face across: True, offset from the grid face +0.130 m, cell beyond n (-3, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS hanger r03_chassis/front_right: cell (1, 2, -3) is r03_chassis, p (1.13, 1.217, -1.446) within the face across: True, offset from the grid face +0.130 m, cell beyond n (2, 2, -3) is free, surface under p faces n by 1.0, out along n for 0.3 m meets None
PASS link r03_wheel_front@(-2, 0, -4): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_front@(1, 0, -3): shares a face with ['r03_chassis@(-2, 0, -5)']
PASS link r03_wheel_rear@(-2, 0, 2): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_wheel_rear@(1, 0, 3): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_chassis@(-2, 0, -5): shares a face with ['core@(-1, 1, 1)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, 0)', 'r03_wheel_front@(-2, 0, -4)', 'r03_wheel_front@(1, 0, -3)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
PASS link r03_helm@(-2, 1, 0): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)']
PASS link r03_engine@(-2, 0, 2): shares a face with ['core@(-1, 1, 1)', 'r03_chassis@(-2, 0, -5)', 'r03_helm@(-2, 1, 0)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
PASS link core@(-1, 1, 1): shares a face with ['r03_chassis@(-2, 0, -5)', 'r03_engine@(-2, 0, 2)', 'r03_helm@(-2, 1, 0)', 'r03_wheel_rear@(-2, 0, 2)', 'r03_wheel_rear@(1, 0, 3)']
size with the port markers: x -1.290..1.290 (2.580 m wide), y 0.050..1.916 (1.866 m high), z -2.490..2.357 (4.847 m long)
size without the port markers: x -1.290..1.290 (2.580 m wide), y 0.050..1.894 (1.844 m high), z -2.490..2.357 (4.847 m long)
anchors r03_wheel_front:
anchors r03_wheel_rear:
anchors r03_helm: roof 2
  roof roof_1_2_1_+y cell (-1, 3, 1) p (-0.25, 2.0, 0.75) n [0.0, 1.0, 0.0] offset -0.28
  roof roof_2_2_1_+y cell (0, 3, 1) p (0.25, 2.0, 0.75) n [0.0, 1.0, 0.0] offset -0.28
anchors r03_engine: face 2, hanger 2, roof 4
  roof roof_0_3_0_+y cell (-2, 3, 2) p (-0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.336
  roof roof_0_3_1_+y cell (-2, 3, 3) p (-0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.336
  face face_1_1_2_+z cell (-1, 1, 4) p (-0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  face face_2_1_2_+z cell (0, 1, 4) p (0.25, 0.75, 2.5) n [0.0, 0.0, 1.0] offset -0.24
  roof roof_3_3_0_+y cell (1, 3, 2) p (0.75, 2.0, 1.25) n [0.0, 1.0, 0.0] offset -0.336
  roof roof_3_3_1_+y cell (1, 3, 3) p (0.75, 2.0, 1.75) n [0.0, 1.0, 0.0] offset -0.336
  hanger rear_left cell (-2, 3, 3) p (-1.27, 1.674, 1.55) n [-1.0, 0.0, 0.0] offset 0.0
  hanger rear_right cell (1, 3, 3) p (1.27, 1.674, 1.55) n [1.0, 0.0, 0.0] offset 0.0
anchors r03_chassis: face 6, hanger 2
  face face_0_1_4_-x cell (-2, 1, -1) p (-1.0, 0.75, -0.25) n [-1.0, 0.0, 0.0] offset -0.384
  face face_1_0_3_-y cell (-1, 0, -2) p (-0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_1_0_4_-y cell (-1, 0, -1) p (-0.25, 0.0, -0.25) n [0.0, -1.0, 0.0] offset -0.32
  face face_2_0_3_-y cell (0, 0, -2) p (0.25, 0.0, -0.75) n [0.0, -1.0, 0.0] offset -0.32
  face face_2_0_4_-y cell (0, 0, -1) p (0.25, 0.0, -0.25) n [0.0, -1.0, 0.0] offset -0.32
  face face_3_1_4_+x cell (1, 1, -1) p (1.0, 0.75, -0.25) n [1.0, 0.0, 0.0] offset -0.384
  hanger front_left cell (-2, 2, -3) p (-1.13, 1.217, -1.446) n [-1.0, 0.0, 0.0] offset 0.0
  hanger front_right cell (1, 2, -3) p (1.13, 1.217, -1.446) n [1.0, 0.0, 0.0] offset 0.0
PASS glbs in r03: ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb'], expected ['r03_chassis.glb', 'r03_engine.glb', 'r03_helm.glb', 'r03_wheel_front.glb', 'r03_wheel_rear.glb']
```

Exit 0, with every check `PASS` and none `FAIL`. The helm's roof anchors
are in cells (−1, 3, 1) and (0, 3, 1). All four hangers pass.

**The chassis's flank seats.** `<scratch>/r03r3/seat_probe.py` casts the
centre ray of each flank anchor at z −0.25 (y 0.75, from x ±1.3 inwards)
against the chassis's parts, leaving out the proxies.

```text
> blender -b --factory-startup -P <scratch>/r03r3/seat_probe.py -- ../art/r03/r03.blend
side -1: first r03_chassis.numbers at x -0.616
side +1: first r03_chassis.numbers at x +0.616
```

##### The Godot import

```text
> godot --headless --path . --editor --quit
[   0% ] _update_scan_actions | r03_chassis.glb
[  16% ] _update_scan_actions | r03_engine.glb
[  33% ] _update_scan_actions | r03_helm.glb
[  50% ] _update_scan_actions | r03_wheel_front.glb
[  66% ] _update_scan_actions | r03_wheel_rear.glb
[   0% ] reimport | r03_chassis.glb
[  25% ] reimport | r03_engine.glb
[  50% ] reimport | r03_helm.glb
```

- These are all of the log's lines about `r03`, with the colour codes left
  out.
- Exit 0, and no line of the log contains "error" or "warn".
- Godot reimported the three glbs that changed. The `.import` files did not
  change: `git status` lists none of them.

##### The renders

```text
> blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r03/r03.blend <repo>/<card>/captures m2-bases-2r --overlay
rendered ...\captures\m2-bases-2r-front.png
rendered ...\captures\m2-bases-2r-side.png
rendered ...\captures\m2-bases-2r-top.png
rendered ...\captures\m2-bases-2r-three_quarter.png
rendered ...\captures\m2-bases-2r-overlay.png
> python <scratch>/r07/png_strip.py <the five captures>
m2-bases-2r-front.png: removed 7 text chunks
m2-bases-2r-side.png: removed 7 text chunks
m2-bases-2r-top.png: removed 7 text chunks
m2-bases-2r-three_quarter.png: removed 7 text chunks
m2-bases-2r-overlay.png: removed 7 text chunks
> python <scratch>/t4b/png_chunks.py <the five captures>
m2-bases-2r-front.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-side.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-top.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-three_quarter.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
m2-bases-2r-overlay.png: chunks ['IDAT', 'IEND', 'IHDR', 'cHRM', 'cICP', 'eXIf', 'gAMA', 'iCCP', 'oFFs', 'pHYs', 'sRGB'], text chunks 0, eXIf tags ['282=72/1', '283=72/1']
```

All five overwrite the round's captures under the same names. All five are
Blender renders, not the game.

**The hood's visible length in the side view.**
`<scratch>/r03r3/hood_visible.py` reads the saved .blend.

- **Rays:** the side capture is orthographic and looks along +x from the
  left. So the script casts rays along +x from x −5, every 0.01 m of z from
  −2.27 to 0.0, the hood's length from the prow (z −2.28) to its back
  (z −0.002).
- **Two lines:**
  - 0.03 m under the hood's ridge, on its sloped shoulder;
  - the middle of its upright flank.
- **Count:** for each line it counts the rays whose first hit is the hood's
  own skin (the hood, the 03, the prow plate). It names whatever stands in
  front elsewhere.

```text
> blender -b --factory-startup -P <scratch>/r03r3/hood_visible.py -- ../art/r03/r03.blend
top band: hood skin first along 141 of 228 rays (z -2.27 to 0.0 every 0.01 m), 1.41 m; in front of it elsewhere: blower_base 27, tyre 22, tread 21, wing_rims 6, bull_bar 5, stays 5, nothing 1
  hidden stretches (z from, z to): -2.26..-2.22, -2.11..-2.07, -1.78..-1.36, -0.97..-0.65, +0.00..+0.00
flank middle: hood skin first along 119 of 228 rays (z -2.27 to 0.0 every 0.01 m), 1.19 m; in front of it elsewhere: tyre 28, hub_armour 25, rim 24, exhausts 11, tread 9, stay_feet 8, hub_rivets 3, nothing 1
  hidden stretches (z from, z to): -2.16..-2.09, -1.94..-1.06, -0.80..-0.70, +0.00..+0.00
```

- **The hood shows along its whole length.**
  - Nothing stands above its ridge line but the scoop and the wing's thin
    arc.
  - Along the shoulder, its own skin is what the camera meets first for
    1.41 m of 2.27 m. On the flank's middle it is 1.19 m.
- **What covers the rest:**
  - the front tyre: on the shoulder z −1.78..−1.36, where its top rises
    just above the ridge, and on the flank z −1.94..−1.06;
  - the scoop on top, z −0.97..−0.65;
  - the exhaust's header on the flank, z −0.80..−0.70;
  - the bull bar, the stays and the wings' rims at the nose.
- **The longest clear run** is behind the scoop and the header: about
  0.65 m on the shoulder and 0.70 m on the flank, to the visor's foot.
- The last ray, at z 0.0, passes through the 0.004 m seam between the hood
  and the helm, and meets nothing.
- **Comparison:** in fix round 2 the hood showed for 0.80 m behind the pods,
  with the bank over its front 0.52 m. Study C showed about 1.1 m.

I looked at each:

- `<card>/captures/m2-bases-2r-side.png`, Blender render, not the game:
  - **Hood:** the long red hood runs from the ram to the visor's foot, with
    the scoop and a riveted patch on it.
  - **Front:** the bull bar's hoop with its spikes, and the ram's spikes,
    stand ahead of the nose.
  - **Wing:** a thin dark arc over the front tyre, on its two stays, with a
    clear gap over the tyre's top.
  - **Exhaust:** it drops from behind the front wheel and runs back along
    the sill under the 03, with the shield and its clamps, and ends ahead
    of the rear tyre.
  - **Rear:** the slimmer guard follows the big rear tyre. The helm's flank
    shows its square hatch with the disc and three slot vents. The sliver
    over the rear tyre (fix round 2, point 3) still shows.
- `<card>/captures/m2-bases-2r-three_quarter.png`, Blender render, not the
  game:
  - **Front:** the bull bar with its two lamps, and the ram's hazard
    stripes.
  - **Wings:** tan, with a grey plate on the crown, on open front wheels.
  - **Hood and helm:** the scoop on the hood, the exhaust along the sill,
    the helm with its three lancet slits, and the rear guards over the big
    wheels.
- `<card>/captures/m2-bases-2r-front.png`, Blender render, not the game:
  - **Wings:** low over the open front tyres, at the top corners.
  - **Middle:** the bull bar frames the front plate and the hazard-striped
    ram. The two lamps sit on its top, and the scoop stands behind it.
  - **Helm:** the visor's three lancets show above the scoop.
- `<card>/captures/m2-bases-2r-top.png`, Blender render, not the game:
  - **Front:** the bull bar's spikes ahead. The wings sit over the front
    tyres, with grey crown plates.
  - **Middle:** the hood with its patches and ribs, the scoop, and the
    exhausts along the sides.
  - **Rear:** the helm with its slits and top port, and the rear guards
    with their red plates.
- `<card>/captures/m2-bases-2r-overlay.png`, Blender render, not the game:
  - **Occupancy:** the green hulls follow the wings in arcs, the hood, the
    bull bar, the helm and the rear guards.
  - **Ports and anchors:** the orange port glyphs are at the front, on the
    helm's flank, on the roof and at the rear. The cyan anchors include the
    hangers on the wings' rims and on the rear guards.
  - **Keep-clear:** the red keep-clear wireframes are unchanged.

What floats, reads as a box, or clutters:

- **Floats:** nothing, and the contact check passes. The wings show their
  stays in the side and three-quarter views.
- **Reads as a box:** the front wings read as flat boards in the front view.
- **Clutters:** no. The front end is the busiest part, with the bull bar,
  lamps, spikes and ram, and it still reads in the front view.

##### The lineup (re-rendered, not committed)

```text
> blender -b --factory-startup -P <scratch>/t5/lineup.py -- <repo>/projects/scrap-arena/art <repo>/<card>/captures m2-bases-5-lineup
rendered ...\captures\m2-bases-5-lineup.png
LINEUP png {"file": "m2-bases-5-lineup.png", "text_chunks_removed": 7}
rendered ...\captures\m2-bases-5-lineup-side.png
LINEUP png {"file": "m2-bases-5-lineup-side.png", "text_chunks_removed": 7}
```

Exit 0. The run overwrote the uncommitted `m2-bases-5-lineup.png` and
`m2-bases-5-lineup-side.png`; Task 5 commits them.

- **Three-quarter:** R03 stands third, the smallest machine in the row. The
  wings over open front wheels, the bull bar, and the helm between the big
  rear wheels all read at that distance. All four wheels are on the floor.
- **Side:**
  - **Profile:** a long low hood with the bull bar ahead and the wing's arc
    over the front wheel, then the low helm and the big rear wheel under
    its guard.
  - **Height:** it is the lowest machine in the row, and no stacks rise
    from it.

#### Open after round 3

- **The core's back half is still open at the sides**, between the rear
  wheels' cubes (fix round 2, point 3). It shows as a sliver over the rear
  tyre in the side view.
- **The front tyre's top rises just above the hood's ridge** near the hub,
  at rest, in the side view. The brief fixes the front hub, the owner keeps
  the 0.45 m radius, and a taller hood would not be the long low hood the
  owner keeps.
- **No hub spikes** (deviations, above).
- **The front wings read flat** in the front view.
- **As before:**
  - the game does not read R03 yet;
  - the top port's `p` still sits 0.12 m below its cube's top face.
- **The look is the agent's reading of the owner's words.** The owner has
  not seen this round. The originality is the agent's judgement: no shape
  copies a specific film or game car, and there are no names, logos or
  emblems.

#### Personal-data checks (round 3)

The check covers every file this round commits:

- the build script and the layout;
- this evidence file;
- the .blend, as stored and decompressed from zstd;
- the three changed glbs;
- the five captures.

It searches as the rework's check above does, ignoring case, for the five
strings the brief names and the owner's e-mail address. Each is labelled
with one character in brackets.

```text
> python -I <scratch>/t4b/unzstd_blend.py projects/scrap-arena/art/r03/r03.blend <scratch>/r03r/r03.raw.blend
projects/scrap-arena/art/r03/r03.blend: 416532 bytes, starts 28b52ffd
decompressed: 3402603 bytes, starts b'BLENDER17-01'
> python <scratch>/r03r/pd_check.py <scratch>/r03r/email.txt <the files above>
projects/scrap-arena/art/r03/build_r03.py: 78160 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/art/r03/r03_layout.json: 112125 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/evidence/m2-bases-2.md: 228165 bytes, U[t]ente 0, A[p]pData 1, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0; lines [14]
projects/scrap-arena/art/r03/r03.blend: 416532 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
<scratch>/r03r/r03.raw.blend: 3402603 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_chassis.glb: 1223784 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_engine.glb: 745192 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
projects/scrap-arena/game/data/models/r03/r03_helm.glb: 585132 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-front.png: 1709713 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-side.png: 1642896 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-top.png: 1882242 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-three_quarter.png: 1833656 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
workspace/2026-12-25_scrap-arena/captures/m2-bases-2r-overlay.png: 1963181 bytes, U[t]ente 0, A[p]pData 0, C:/U[s]ers 0, C:\U[s]ers 0, s[c]ratchpad 0, e-mail 0
personal data: FOUND
```

Exit 1, for the one match the rework's check explains: line 14 of this
file, the name of the local application-data environment variable in the
Godot command at the top. Every other count is 0. I ran the check on this
file before pasting the output in; run again afterwards, it finds the same
single match. The e-mail file and the decompressed .blend were deleted
after the run.
