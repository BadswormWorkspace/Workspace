# M2 bases: how to read a layout

For the stage plans that bring R03, R07 and M04 into the game, and for the next
artist who builds a base. T05, the tank's hull, is the fourth base on the same
pipeline; its own section is at the end. This is the contract of `<base>_layout.json`, the file
the shared pipeline writes next to each base's `.blend`, and what the game must
and must not assume about it. It also carries what the bases' reviews found out
that the layouts do not say.

Counting convention: this note states no volatile totals (cubes, anchors,
checks). Where a count matters, run the command that produces it. Names are
given in full.

Where things are, under `projects/scrap-arena/`:

| What | Path |
| --- | --- |
| The layouts | `art/r03/r03_layout.json`, `art/r07/r07_layout.json`, `art/m04/m04_layout.json`, `art/t05/t05_layout.json` |
| The models | `game/data/models/<base>/<type>.glb`, with a `.glb.import` beside each |
| The editable scenes | `art/<base>/<base>.blend` |
| The shared pipeline | `art/shared/` (`base_pipeline.py` builds and writes the layout, `verify_base.py` checks it) |
| The design the layouts serve | `workspace/2026-12-25_scrap-arena/m2-machines-design.md`, `docs/scrap-arena/m2-occupancy-design.md` |

## Spaces and placements

- Everything is in Godot's axes: x right, y up, -z forward, in metres. The
  grid cell is `cell_size` (0.5 m): cell `(x, y, z)` spans `[x, x + 1] * cell_size`
  on each axis.
- A layout has `name`, `cell_size`, `types` and `design`.
- **A type's module space** is the space its model is drawn in, relative to its
  origin: `origin` is the type's lowest cell on each axis, and every position a
  type's entry gives (`p`, `center`, `points`, a pivot's `p`) is the design
  position minus `origin * cell_size`. Cells (`cubes`, `cell`) are relative to
  `origin` too. A type is modelled once, at its origin, facing -z.
- **`design`** lists the placements: `{type, cell, facing}`, the type's origin
  cell going to `cell`, turned to `facing` about the centre of its origin
  cube, as `RobotModule.facing_basis` does. A type may be placed more than once:
  each wheel type of R03 and R07 is placed for the left side, facing -z, and
  turned round for the right side, facing +z. Whatever a type's entry gives
  holds at every placement, read through its facing.
- The design also holds one placement of `core`, the game's own core module
  (`game/data/modules/core.tres`), on cells no type owns.
- Each type's `model` is the `res://` path of its glb: one piece per cube,
  centred on the cube and named `cell_x_y_z` after the cube's cell in module
  space.

## Types, cubes and ports

- `cubes` are the cells the type owns, in module space. No cube belongs to two
  types, at any placement.
- **A port** is `{id, cell, p, n, u}`: an attachment point on a solid surface
  of its own type. `cell` is a cube of the type, and the cell beyond `n` is not.
  `n` is one of the six axes and points out of the type. `u` is a unit vector
  perpendicular to `n`, the reference for the four quarter-turn orientations.
  `p` lies within a cell of `cell`'s box and within 0.02 m of the solid
  surface of its type under it along `-n`.
- Centre-line ports (top, front, rear) keep `p` on the plane x = 0 of the
  design, a quarter cell to the side of their cell's face centre. In module
  space that is x = -`origin`.x * `cell_size`: 1.0 for R03's types, whose
  origin x is -2, and 1.5 for R07's chassis, whose origin x is -3.

## Anchors: where skin seats

`anchors` list the points where the player's skin pieces rest. Each is
`{id, kind, cell, faces, offset, p, n, u}`.

- `kind` is `face` (one exterior face of a cube), `roof` (a face looking up),
  `edge` (two faces), `corner` (three) or `hanger` (a hook a skirt hangs from,
  declared by the base script). `faces` lists the face normals; `n` is their
  sum, normalised; `u` is perpendicular to it.
- **The seat of an anchor is `p + (sum of its faces) * offset`.** For an edge or
  a corner `offset` is that of its outermost face, so the seat is the point on
  the real surface, not a point on the grid.
- **`offset` is signed:** positive when the real surface stands outside the grid
  face, negative when it is inset. As built, the offsets run from about -0.38 m
  (a deeply inset face of `r03_chassis`) to +0.12 m (a relief on `r07_cab`).
  A seat can therefore lie well inside its cube.
- **`p` differs by kind.** A generated anchor's `p` lies on the grid face (or
  edge, or corner), so occupancy stays on the grid and the offset carries the
  relief. A hanger's `p` lies on the surface itself and its `offset` is near 0.
- An anchor exists only where its probe rays first meet a solid part of a body
  type: a tube, lamp or port marker in the way leaves a face bare. The centre
  ray is the seat and must meet a part of the anchor's own type, so a piece
  never rests on another module, which may come off without it. The four
  outer rays, `FACE_SPREAD` (0.15 m) from the centre, accept a solid part of
  any body type.
- Anchors whose `p` or seat lies in a keep-clear volume, at any placement, are
  left out. An edge or corner next to a face dropped this way keeps that face in
  its `faces` list.

## Keep-clear volumes

`keep_clear` is a list of volumes nothing may be mounted in (the machines
design's rule for the base's own locomotion); `verify` checks that no port or
anchor lies in one. Each is `{id, shape, center, ...}`, in the owning type's
module space, **at its rest pose**:

- `box`: `size`, axis-aligned in module space;
- `cylinder`: `axis`, `radius`, `half_length`.

Read them at every placement of the type, through its facing.

- **R03's front steering volumes sit on the wheel type itself.** They are a set
  of cylinders that already cover the tyre at its steering angles and travel,
  and the carrier's sweep about the steering axis. The game must not steer
  them with the wheel: they are the sweep.
- **R07's steering volumes sit on `r07_chassis`** (`steer_front_left` and
  `steer_front_right`, about a vertical axis), and each wheel's own volume
  covers its spin and travel. R07 steers only its front axle.
- The volumes stand for the base's own locomotion only. A weapon on a port
  reserves no space here: its arc is reduced when it is mounted.
- **R07's wheel volumes are conservative.** Its tool boxes, mud flaps, core ring
  and bed rails have surface inside the wheel types' cylinders, at a distance
  from the tyre that `verify` measures instead (`wheel motion … no fixed part
  crosses the moving tyre`). A game-side check that refuses any of the base's
  own types inside a wheel's volume would refuse R07 as built. `verify` lists
  the parts for each wheel. R03 keeps its wheels' volumes free of every part but
  its linkage.

## Occupancy

`occupancy` is a list of `{id, points}`: convex shapes that hold the type's
parts, each given as the corners of its convex hull, in module space.

- A shape has solid volume (a flat shape is refused) and its `points` are the
  hull's corners: the game builds the hull from them. Shape ids are unique
  within a type.
- Together the shapes hold every point of the type's parts, vertices and faces,
  within 0.02 m (`verify`, `occupancy contains`).
- Overlaps between the shapes of one base's types are not checked.
- The slack metric cannot see enclosed cavities. M04's tub hull encloses the
  core's cells.

## Pivots

A type that moves has `pivot`: `{p, axis, min_deg, max_deg}` and, when it hangs
from another type, `parent`, that type's id. The parent turns the type along.

- M04's leg chain is thigh, then shin, then foot, on each side: `m04_thigh_l`
  and `m04_thigh_r` hang from `m04_torso`, `m04_shin_l` from `m04_thigh_l`,
  `m04_foot_l` from `m04_shin_l`, and the same on the right. The ranges are in
  the layout. The build script of M04 poses the legs at the ends of each range
  and at 0 to check the joints' hardware.
- No other base has a pivot.

## The module types

| Base | Types |
| --- | --- |
| R03, a light four-wheel wasteland raider, 4.76 × 2.60 m | `r03_chassis`, `r03_helm`, `r03_engine` (the body types), `r03_wheel_front`, `r03_wheel_rear` |
| R07, a six-wheeled flatbed truck | `r07_chassis`, `r07_cab`, `r07_bed` (the body types), `r07_wheel` |
| M04, a reverse-knee biped | `m04_torso` (the body type), `m04_thigh_l`, `m04_thigh_r`, `m04_shin_l`, `m04_shin_r`, `m04_foot_l`, `m04_foot_r` |
| T05, a two-track tank hull, 6.0 × 3.0 m, 2.0 m high at the deck | `t05_hull` (the body type), `t05_track_left`, `t05_track_right` |

R03's radii are 0.45 m at the front and 0.70 m at the rear. The tyres stand
0.05 m off the floor as modelled, as R07's do; the game's wheel motion settles
them.

## What the build and `verify` guarantee

From `projects/scrap-arena/game/`, with `blender` for Blender 5.3:

```
blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend
blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py
```

`verify <base>: PASS` and `base pipeline: PASS` are the last lines; a script that
raises exits 1. The first run is the check that a base's layout, models and
`.blend` agree, and covers: one piece per cube; no shared cube; the core;
dropped triangles; ports (the cell is a cube, the cell beyond `n` is not, `p`
within a cell, the solid surface under `p`); anchors (offset, seat, seat on the
type's own part, rays); keep-clear; occupancy (every sampled point of every
face); pivots; contact (no floating part); and, for R03 and R07, the wheel
motion over the game's steer and travel: the moving wheel stays in its
volumes, linkage ends stay within 0.03 m of it, nothing fixed crosses the tyre.
Each check added in the fix round has a fixture variant in the pipeline test
that makes it fail. The older ones are covered less: one piece per cube, a
cell owned twice and the triangle budget have no failing variant.

A change to `art/shared/wheel_linkage.py`, to a keep-clear volume or to an
occupancy shape is judged by these two commands. Re-run the cut and the check
on any `WING_*` change of R03: its front wing band dips a few millimetres under
the front wheel cube's top.

## Carries for the stage plans

What the reviews found that the layouts do not say.

- **Ports.** If the centre-line ports' quarter-cell offset is wrong, stage 1
  shifts the guest by 0.25 m or moves the ports.
- **Keep-clear and linkage.** The front ball joints of R03 and R07 sit up to
  0.10 m inside the front carrier's keep-clear volume: a joint meets the carrier
  it moves. The game-side keep-clear check needs a linkage exception for this
  (stages 1 and 7).
- **Skirts.** R07's front hangers, at |x| 1.24 and y 1.715, sit above the
  steering sweep (whose top is 1.62) but inside its reach (|x| up to 1.581), so
  skirts must hang outboard.
- **Skin.**
  - The anchor probe covers only a ±0.15 m cross on each face. R07 has parts in
    the bands it does not probe: the headboard, in the deck's first-row roof
    anchor cells; the grab handles, in the cab's side anchor cells; the tool-box
    latches, in the chassis's anchor cells. A skin piece's footprint must be
    checked against the whole face.
  - R03's helm roof anchors seat on a 24° slope. Whether a piece really rests
    there is unverified.
  - R03's chassis face anchors are few, and the pair at z -0.25 sits on the
    raised "03" digits.
- **Steering.** The game steers the wheels ahead of the centre of mass. R07 steers
  only its front axle. If the game's masses disagree, stage 3 sets the masses or
  the axles.
- **M04's hips.** The keep-clear box of `m04_torso` covers the thigh and the
  shin, not the foot, and the hip ports sit 0.26 m above the box. A foot box
  would be a layout-only change; until it is added, the game's check must not
  assume the foot's sweep is reserved.
- **What the owner accepted on R03.** A small window shows through above each
  rear tyre (the core's back half has no side plates there, because the rear
  wheel owns those cubes); there are no hub spikes. The rear guards were large
  because the 0.70 m tyre sets their size; the detail pass made them smaller at
  the owner's request (below).
- **Nothing has been judged in the game.** The game does not read the bases yet.
  The owner approved the look of all three from Blender renders; how the game
  consumes the layouts, and the run times of the checks, are the stage plans'.

## R03, the detail pass

Issue #55, the first of the revisions to the owner's detail target
(`detail-target.md`). The ports, the hangers and the keep-clear volumes are the
same as before the pass; the evidence is in
`projects/scrap-arena/evidence/r03-detail.md`.

- **Parts that are not solid.** The added detail (stacks, cables, spikes,
  cages, hoops, shingled plates, cans, exhaust stacks, antenna) is not solid, so
  skin never rests on it and the skin anchors do not follow it. Each is named
  with the prefix of an occupancy group, so the occupancy grows to cover it.
- **Smaller wings and guards.** At the owner's request the front wings are
  shorter, narrower and crowned, and the rear guards shorter and narrower. The
  hangers seat where they did. The four roof anchors on the rear guards keep
  their positions but their `offset` changed, because the surface under them is
  lower.
- **Side flaps.** A steered front tyre's keep-clear reaches past the wing's
  rim, so the flaps that hang from the rim go no lower than that volume. A
  wing that covers the wheel's flank needs a wider keep-clear, which is not
  part of this pass.

## M04, the detail pass

Issue #56, the second of the revisions to the owner's detail target
(`detail-target.md`). The ports, the pivots, the keep-clear volumes and the cubes
are the same as before the pass; the evidence is in
`projects/scrap-arena/evidence/m04-detail.md`, and
`projects/scrap-arena/evidence/m04_layout_diff.py` compares a layout with one
at an earlier commit, pivots included.

- **Parts that are not solid.** The added detail (cages, spikes, pauldron
  tanks, roll cage, stacks, antennas, the legs' rams, springs and toe spikes) is
  not solid. Each group has an authored occupancy shape, so the occupancy covers
  it.
- **Nothing sits in front of an anchored face.** A face anchor's rays start
  0.3 m outside its face and must first meet a solid part of the same type, so a
  part that is not solid in their way takes the anchor away. M04's flank detail
  is therefore a solid plate whose ribs and bolts keep clear of the five points
  each anchor's rays touch.
- **The flank plates.** They stand 0.055 m outside the tub's side faces. The 14
  anchors on those faces (six faces and the edges and corners that span them)
  keep their positions but their `offset` went from 0 to 0.055.
- **The legs stay inside the swept volume.** The keep-clear boxes of
  `m04_torso` are computed from the leg shapes over the joint ranges, so leg
  detail beyond that volume would enlarge them; the pass keeps inside, and the
  pivots drive the future LegMotion unchanged.

## T05, the tank's hull

The hull of the tank of the three-machine study (`machine-variants.md`, "T05,
the tank"), built by `art/t05/build_t05.py` as R03, R07 and M04 were. Nothing
of the variants is on it. Check it as the others: `verify_base.py` with
`../art/t05/t05_layout.json ../art/t05/t05.blend`. T05 has no pivot and no
wheel motion: `motion_checks.WHEELED` does not list it, and its tracks are
fixed models.

**The ports** (forward is -z; all on `t05_hull`, positions in design space,
read the layout for module space):

| Port | Where | `n` |
| --- | --- | --- |
| `ring` | the turret ring's centre, on the deck's centre line, at z 0.25, in the well's floor | +y |
| `glacis` | the lower glacis plate's centre, on the centre line | -z |
| `deck_front` | the deck between the upper glacis and the ring, at z -0.9 | +y |
| `deck_rear` | the engine deck's top, 0.2 m above the deck, at z 2.1 | +y |
| `left`, `right` | the sponson's outer faces at x ∓1.5, y 1.75, z 0.25 | ∓x |
| `rear` | the rear plate, on the centre line | +z |

Skin: face, roof and edge anchors on the glacis, the sides and the deck, and
hangers `front_*`, `middle_*` and `rear_*` on each side of the sponson, at
y 1.62 over the tracks' top run (skirts hang from them).

**The open points, settled:**
- **The measures.** 6.0 m long (cells z -6 to 5), 3.0 m wide, 2.0 m high at
  the deck: tracks 0.5 m wide each at the outer sides (x ±1.0 to ±1.5, 1.5 m
  tall, cells x -3 and 2), the tub between them (2.0 m wide, from 0.3 m off the
  ground to y 1.5), and the sponson over all three, 0.5 m thick, flush with the
  tracks' outer faces. The core rides in the tub under the turret ring (cells
  x -1 and 0, y 1 and 2, z -1 and 0). The earlier proxy was a study at its own
  scale and is not used.
- **The ring is a modelled part of the base,** not only a port: a toothed
  slewing ring, 1.5 m across outside and 1.1 m inside, 0.06 m high, round a
  dark well, with clamps. The `ring` port seats in the well's floor. A yaw
  joint (J08 or J09, a one-cell interface) takes the well; the turret above it
  may overhang the ring.
- **Keep-clear volumes.** `run` on each track: the belt's envelope, the
  volume the tracks sweep. `ring_zone` on the hull: a cylinder 0.78 m in
  radius over the ring, from y 2.1 to 2.8, where the yaw joint's base turns.
  Both are the base's own and reserve nothing for a payload: a payload on
  `deck_front` or `deck_rear` stands outside the ring's cylinder (their
  footprints end at 0.9 m from its axis) and shortens the turret's arc,
  which the render shows.
- **The side ports clear the tracks' top run without an outrigger.** They
  sit on the sponson, over the tracks, flush with their outer faces: anything
  mounted on `left` or `right` starts above y 1.5 and at or outboard of
  x ±1.5. A chain that hangs below y 1.5 must stay outboard of x ±1.5; no
  chain needs an outrigger to clear the track, only to reach beyond the
  track's width.
- **The hull's aggression,** after the detail pass of
  `detail-target.md`: a steep lower glacis with two recessed lamps behind
  bar cages, two towing lugs and a ram beam with its teeth under it; a shallow
  upper glacis with an applique plate, ribs, a recovery winch with wound cable
  and a hook, and two pairs of forward horns at its corners; patchwork plates
  (steel, with tan patches over them) and bolt rows on the sponson's sides; a
  row of spikes along each edge of the deck; hatches in frames with periscopes
  and hinges; gussets round the ring; pipes to the engine deck, whose block
  has gussets; stowage boxes with ribbed lids and exhaust stacks with flanges
  and heat shields; an antenna with a torn pennant on each side at the back; the
  rear plate with spare track links under straps and tow lugs. On the tracks:
  shoes with cleats and horns, armour guards over the top run and shock
  absorbers on the road wheels.

**Carries for the variants and the stage plans:**
- The upper glacis is 22° from horizontal, so its anchors are `roof` anchors,
  and the lower glacis' (17° from vertical) are face anchors; no anchor lies
  on the sponson's flanks forward of z -1.3, where the deck falls below their
  probe's outer rays.
- The tracks are not body types: they carry no ports or anchors. Their
  `run` volumes are the only attachments of their types.
- The tracks' shoes reach 0.045 m past the hull's nose and tail (their
  envelope is z ±2.95 against the hull's ±2.9).
- The tubes, spikes, cages, cables, masts, flags and lamps are not solid: a
  skin piece never rests on them. List them with
  `grep -n "solid=False" art/t05/build_t05.py`.
- The detail keeps the ports' and hangers' neighbourhoods clear: no plate
  covers the gap on each side at z -0.25 to 0.62 (the side ports) or the band
  under y 1.7 (the hangers'), nothing stands within 0.3 m of `deck_front` or
  `deck_rear`, and nothing above y 2.1 stands inside the ring's zone. A
  payload on one of those ports meets the base's plain surface.
- The sponson's occupancy reaches 0.07 m past each side face, for the plates
  and their bolts, and the base has occupancy shapes of its own for the deck's
  edge, the horns, the upper glacis' kit and the antennas.
- The build reports triangles dropped on `t05_hull`. A scan by triangle
  centre finds them in `tub` only, the one solid part that reaches into the
  core's cells, under the deck; the pipeline counts cut pieces, so its figure
  is larger than the scan's. They are never seen.
- `verify` prints a base's count against `TRIANGLE_BUDGET` in its
  `triangles:` line. For R07's detail pass the owner put the budget at
  200000 on 2026-12-30, on trial ("200000 e vediamo"; `detail-target.md`). R07 is the base nearest the budget, T05 is next. The
  tracks' shoes and wheels are most of T05's count; a variant's modules are
  not in it.
- Nothing has been judged in the game: the game does not read T05 yet.
