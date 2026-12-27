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
