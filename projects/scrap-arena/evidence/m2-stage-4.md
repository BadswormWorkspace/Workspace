# M2 stage 4 evidence: the district built from a kit of breakable pieces

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Modelling: Blender 5.3.1.
Source revision: `09d4140` plus the changes of this stage; the commit that adds
this file is the build the results below describe.

Commands run from `projects/scrap-arena/game/` (the captures from the same
folder, with an absolute path), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `blender` for Blender 5.3's
`blender.exe`, `<card>` for `workspace/2026-12-25_scrap-arena` and `<scratch>`
for a folder outside the repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not seen the kit, shot a building of it
down or driven through its rubble yet.

## What the stage adds

Task 4 of `<card>/m2-plan.md`: the district's buildings, landmarks and props
are built from a kit of modelled pieces, each cut in advance into fragments; a
broken piece splits into its fragments, which settle as static debris, and a
damaged piece shows cracks.

- **The kit** (`art/kit/build_kit.py`, the editable scene `art/kit/kit.blend`):
  every piece is modelled from code with bevels and detail, then cut by
  slightly tilted planes into convex cells, each intersected with the piece
  (an exact boolean), with no fracture at run time. Shared shapes and
  materials are in `art/shared/modelling.py`, copied from the vehicle's
  script, which the kit imports. Each piece is exported as
  `data/models/kit/<piece>.glb` (one mesh centred on its box) and
  `<piece>_fragments.glb` (meshes `frag_0`, `frag_1`..., each centred on
  itself and placed where it lies in the piece), and has a
  `data/structures/<piece>.tres`. As the build printed them
  (`<scratch>/kit-build.txt`), with the sizes of the `.tres` files:

  | Piece | Size (m) | Surface | Triangles | Fragments | Fragment triangles | Fragments under 1 m |
  |---|---|---|---|---|---|---|
  | `brick_wall` | 4 x 4.5 x 0.5 | brick | 1368 | 19 | 2164 | 16 |
  | `window_wall` | 4 x 4.5 x 0.5 | brick | 1740 | 15 | 3780 | 12 |
  | `concrete_wall` | 4 x 4.5 x 0.5 | concrete | 1340 | 14 | 2764 | 11 |
  | `floor_slab` | 10 x 0.5 x 10 | concrete | 1224 | 8 | 2456 | 0 |
  | `concrete_pillar` | 1 x 4.5 x 1 | concrete | 2620 | 6 | 3048 | 4 |
  | `steel_beam` | 0.5 x 0.5 x 10 | steel | 2932 | 5 | 3990 | 0 |
  | `steel_column` | 0.5 x 4.5 x 0.5 | steel | 1628 | 5 | 2132 | 3 |
  | `stairs` | 1.5 x 5 x 5 | steel | 3392 | 5 | 4560 | 0 |
  | `corrugated_roof` | 10 x 0.5 x 5 | steel | 3268 | 8 | 8344 | 0 |
  | `railing` | 0.5 x 1 x 4 | steel | 1036 | 5 | 1938 | 4 |
  | `fence_panel` | 0.5 x 2 x 3 | steel | 1136 | 6 | 1574 | 1 |
  | `light_pole` | 0.5 x 9 x 0.5 | steel | 1528 | 9 | 2571 | 2 |
  | `barrier` | 0.5 x 1 x 3 | concrete | 812 | 5 | 964 | 5 |
  | `container` | 2.5 x 2.5 x 12 | steel | 9056 | 8 | 12544 | 0 |
  | `storage_tank` | 6 x 8 x 6 | steel | 2960 | 10 | 5192 | 0 |
  | `catwalk_deck` | 16 x 0.5 x 3 | steel | 8124 | 10 | 11938 | 0 |
  | `catwalk_leg` | 0.5 x 4.5 x 3 | steel | 3040 | 5 | 4076 | 0 |
  | `water_tower_leg` | 1 x 12 x 1 | steel | 2708 | 10 | 8748 | 2 |
  | `water_tower_tank` | 7 x 5 x 7 | steel | 3444 | 10 | 7468 | 0 |
  | `water_tower_roof` | 7 x 2 x 7 | steel | 624 | 6 | 1900 | 0 |

  "Under 1 m" counts the fragments whose largest side is under 1 m. The last
  five rows are the two landmarks, modelled whole in their own collections and
  divided into pieces; the catwalk's railings are kit railings. The build
  takes about 7 minutes (`blender -b --factory-startup -P
  ../art/kit/build_kit.py`), and the import after it (`godot --headless --path
  . --editor --quit`) printed no error or warning.
- **`PieceType`** gains `model`, `fragments` and `size`. Its model's and
  fragments' surfaces are drawn with the type's surface material (the
  materials are named after their surfaces in the glb), so they get the cel
  bands, the wear and the outlines of stage 3; a painted copy of a type paints
  its model. The fragments are read once per type, each with its convex hull.
- **`BuildingPiece`** draws its type's model, can be turned by quarter turns
  (`yaw_quarters`: the model turns, the box stays aligned with the world with
  x and z swapped), and has `crack_amount()`: 0 down to 60% of its health,
  rising to 1 at 0, which sets the surface shader's `crack`.
- **`Building`** gains `build_from(placements)`, `add_piece(...,
  yaw_quarters)`, `ground_pieces()` and `_scatter_fragments`: a broken piece
  with fragments spawns one `FallingPiece` per fragment where it lay, sharing
  the piece's mass by the fragments' box volumes, each with its wear pinned to
  `rest_frame * local` (the wear stays where it was on the whole piece). Pieces
  without fragments, the M1 house's, still break into rubble.
- **`FallingPiece.spawn_fragment`**, and where debris settles: on
  `Layers.DEBRIS` (16) when its largest extent is under 1.0 m, otherwise on
  `Layers.WORLD`. Falling pieces collide with `DEBRIS`; robots, shots and the
  aim do not.
- **The district** (`scripts/levels/district_buildings.gd`,
  `scripts/levels/district_level.gd`): the workshop (two bays of two storeys,
  with a shed of steel columns, beams and a corrugated roof at its west end),
  the annex (pillars, brick and window walls, a slab roof, outside stairs),
  the catwalk (two legs, the deck, eight railings) and the water tower (four
  legs, a painted tank, a roof) are placed by `DistrictBuildings`; every
  container stack, storage tank, fence line, barrier and light pole is a
  building of its own pieces. 33 buildings, 127 pieces, all kit pieces. The
  catwalk's deck top is level with the workshop's upper floor and the annex's
  roof, 5.0 m, which the kit's sizes give.
- **Dev modes** (`scripts/dev_run_options.gd`): `--bench-collapse` breaks the
  ground pieces of the level's largest building
  (`ArenaLayout.largest_building`): the house in the M1 arena, the workshop
  in the district. New capture scenarios `kit-standing`, `kit-fragments`,
  `kit-cracked` and `kit-catwalk`.

### Choices and additions beyond the brief

- **A second new layer, `FRAGMENTS` (32).** The brief names only `DEBRIS`. A
  fragment falls on `FRAGMENTS`, and meets the world, debris and other
  fragments (and robots, unless it is under 1 m); a whole falling piece passes
  through falling fragments. Without it the catwalk's deck came to rest on its
  own legs' fragments instead of falling on the enemy below.
- **How fragments start moving.** They start as one body, so no two start
  moving into each other, and never upwards. A piece taller than it is narrow
  falls over: the way the shot that broke it was going, or else across its
  narrower side, to a side with room (a box query one thickness beside it);
  it turns about the foot of its back face, its top at 2.5 m/s. Any other
  piece's fragments spread level from its middle at 0.5 m/s per metre. They
  pass through the standing pieces above and beside the broken one
  (`_hemming`, collision exceptions), and land on what was below it. Each part
  was found by a failure:
  - a wall filling the room up to the roof cannot turn without growing taller,
    so the annex's broken front wall stayed standing in its fragments, wedged
    between floor and roof, until the fragments passed through the roof and the
    pieces beside;
  - the catwalk's check failed in 2 of 4 runs (`health 4605 to 4605, the deck
    dealt 97`). Each leg fell to a random side, and a leg falling towards the
    building it stands against meets that building's pieces, which are not its
    own building's and are not passed through. A probe that logged what the
    falling deck touched found, in a failing run, a fragment of its west leg,
    then the annex's west wall `WallLeft1`, which took the 97 damage, and the
    tank last, when the deck no longer moved. With the side chosen by room the
    deck hit the tank in 6 of 6 runs of the probe and in every run of the test
    since.
- **When a fragment is at rest.** Besides the M1 rule (under 0.2 m/s and
  0.2 rad/s for 0.5 s), a fragment is at rest once it has moved and turned
  less than 0.1 m and 0.1 rad in 0.5 s. Curved tank shards and small pieces
  lying on another's rounded edge trembled above 0.2 for the whole 10 s, and
  the 10 s freeze took them, which failed the fragments check. Whole pieces keep
  the M1 rule unchanged.
- **Hulls without simplification, made when a piece is placed.** The first
  district bench had a 5553.8 ms frame at the break: `create_convex_shape`
  with simplification took 0.13 to 2.3 s per piece type. Without it a type's
  hulls took 0.3 to 1.4 ms, and `add_piece` reads each type's fragments, with
  their hulls, when the level is built. The same bench then had its slowest
  frame at 15.4 ms.
- **The props are kit buildings too**, so a container, a tank, a fence panel,
  a barrier or a light pole breaks into its fragments like a wall. The brief
  lists them among the kit's pieces; it does not say they stand in the
  district as buildings.
- **`--bench-collapse` breaks `Building.ground_pieces()`** (the support graph's
  pieces on the ground) in both arenas, where it broke the house's pieces named
  `Ground`. In the M1 arena it brings the same house down in 4.77 s, as two of
  stage 7's three runs did.
- **The vehicle's and the tank's Blender scripts are left alone.** The shared
  module is a copy of their helpers; they keep their own copies. Moving them
  onto the module would touch two approved models' sources for no visible
  change.
- **`DistrictLevel.DUMMY_SPAWN` moved from under the catwalk to the middle of
  the yard.** The district has no dummy since stage 3c, but `test_m2_stage1`
  asks every spawn the layout names for the room of `Arena.DUMMY_ROOM`, 4.5 m
  high, and the kit's deck, its underside at 4.5 m, left the old spot short of
  it.
- **The barrier is cut into five fragments, all 0.95 m long**, so a broken
  barrier never blocks a robot.
- **Two models reach past their boxes**, as the build script says: the light
  pole's arm and head, and the stairs' handrails. The box is what robots and
  shots meet; the kit check allows a fragment's centre anywhere in the box or
  the model.

## M2 test changes

No M1 test changed (`git diff` over `tests/test_stage*.gd` and
`tests/check_physics_engine.gd` is empty). What changed, and why:

- **`test_m2_stage1.gd`:** the second building is the annex (`Annex`, was
  `SecondBuilding`); the catwalk is a `Building` and its deck box is the
  `CatwalkDeck` piece's box, so the helper that read a static body's box shape
  is gone, and the comment left above the next helper now describes it.
- **`test_m2_stage3.gd`:** the check that rubble from a broken workshop pillar
  is pinned where it lay now checks the pillar's kit fragments (each pinned to
  where it lay in the pillar, and inside the pillar's box); the falling walls
  are counted by kind ending in `wall`, since the kit's kinds are
  `brick_wall`, `window_wall` and `concrete_wall`, where they were all `wall`.
  Both checks failed on the kit district until changed (`0 chunks` and `0
  walls`).

## Agent checks

**RED.** `tests/test_m2_stage4.gd` written first, before the kit or the code
(the first lines; exit code 1, 22 `SCRIPT ERROR` lines in all, from missing
members and types):

```text
> godot --headless --path . -s res://tests/test_m2_stage4.gd
SCRIPT ERROR: Parse Error: Cannot infer the type of "parts" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/test_m2_stage4.gd:90)
...
SCRIPT ERROR: Parse Error: Too many arguments for "add_piece()" call. Expected at most 4 but received 5.
   at: GDScript::reload (res://tests/test_m2_stage4.gd:153)
...
SCRIPT ERROR: Parse Error: Cannot find member "DEBRIS" in base "Layers".
   at: GDScript::reload (res://tests/test_m2_stage4.gd:221)
...
ERROR: Failed to load script "res://tests/test_m2_stage4.gd" with error "Parse error".
```

**GREEN.** Exit code 0, no error or warning, on the final tree (after fix
round 1, which strengthened the spawn check; see below):

```text
> godot --headless --path . -s res://tests/test_m2_stage4.gd
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
PASS  each kit piece (walls plain, with window and concrete, slab, pillar, beam, column, stairs, roof, railing, fence, light pole, barrier, container, tank) and each landmark piece has a model, fragments inside it and a size on the 0.5 m grid (wrong: none; fragments: brick_wall 19, window_wall 15, concrete_wall 14, floor_slab 8, concrete_pillar 6, steel_beam 5, steel_column 5, stairs 5, corrugated_roof 8, railing 5, fence_panel 6, light_pole 9, barrier 5, container 8, storage_tank 10, catwalk_deck 10, catwalk_leg 5, water_tower_leg 10, water_tower_tank 10, water_tower_roof 6)
PASS  a kit wall on a kit floor slab on two kit pillars at opposite corners stands (4 pieces, 0 falling)
PASS  breaking both pillars drops the slab and the wall, through the pillars' fragments (fell: ["Slab", "Wall"]; the slab came down 3.4 m)
PASS  a wall turned a quarter has its box (0.5, 4.5, 4.0), x and z swapped from (4.0, 4.5, 0.5), its model turned and its wear pinned where it stands
PASS  breaking each kit and landmark piece spawns one body per frag_* child of its fragments scene, 169 in all (wrong: none)
PASS  each fragment's wear is pinned to where it was in its piece's rest frame, and it draws with the surface materials (unpinned: none, other materials: none)
PASS  all 169 fragments come to rest as static debris 4.7 s after the breaks, before the 10 s limit freezes any (moving: 0)
PASS  settled fragments under 1.0 m (60) are on DEBRIS, the others (109) on WORLD, and falling pieces collide with DEBRIS (wrong: none)
PASS  DEBRIS is layer bit 16, and neither the aim nor any shot touches it
PASS  cracks: 0.00 at full health, 0.00 at 70%, 0.17 at 50% (uniform 0.17), 0.83 at 10%
PASS  the district's 33 buildings, the workshop, the annex, the catwalk and the water tower among them, are made only of kit pieces (127 pieces; missing: [], not kit: none)
PASS  every building stands as built: nothing falls, and each landmark keeps all its placements (falling 0; short: none)
PASS  no two pieces of the district overlap (overlaps: none)
PASS  every district piece's wear is pinned where it stands, and it draws with the surface materials (wrong: none)
PASS  the catwalk's deck is level with the workshop's upper floor and the annex's roof, above a robot's head (deck top 5.00, floor 5.00, roof 5.00)
PASS  the vehicle driven forward through a pile of 60 small fragments, all at rest on DEBRIS, gets 14.1 m in 2 s
PASS  the starter on legs driven forward through a pile of 60 small fragments, all at rest on DEBRIS, gets 17.1 m in 2 s
PASS  the annex's front window wall, framed by a pillar, a wall and the roof, broken by a shot from the yard, falls out: its 2 fragments from above its middle all come down below it (still up: 0)
PASS  the catwalk, its legs broken, falls on a siege tank staged beneath it: health 4605 to 4504, the deck dealt 101
PASS  breaking the workshop's 16 ground pieces brings all 46 down, at rest 7.8 s later
PASS  a floor slab's fragment, 5.0 m across, settles on WORLD on the first enemy spawn (-16.0, 0.05, -24.0), inside the room a siege tank needs there
PASS  the arena refuses that spawn for the first enemy of wave 1 and gives (16.0, 0.05, -24.0) instead
PASS  every spot the arena gives wave 1 after the collapse is clear of the boxes of all 37 settled fragments on WORLD (problems: none)
PASS  the M1 house has no kit pieces, and a broken pillar still leaves 6 chunks of rubble and no fragments (6, 0)
m2 stage 4: PASS
```

What the checks do, where it is not in their names:

- **The kit:** each kit and landmark type loads with a model, a fragments
  scene, a size on the 0.5 m grid and a surface material; the fragment count
  is the number of `frag_*` children, and every fragment's centre lies in the
  box or the model, grown by 0.05 m.
- **The M1 rule:** a kit wall on a kit floor slab on two kit pillars, at
  opposite corners, built on its own away from the arenas. Breaking both
  pillars drops the slab and the wall, and the slab comes down more than half
  a pillar's height.
- **Fragments:** the kit's and the landmarks' pieces, one of each, 24 m apart,
  all broken in the same frame with no push; each fragment is matched to its
  place in the fragments scene by where it lies in the piece's rest frame, and
  its wear must be pinned there. Rest means settled, frozen and static, before
  the 10 s freeze.
- **The district:** every piece of every building is one of the kit's types
  (painted copies count as their type), nothing is falling once the arena has
  loaded, no two pieces' boxes overlap by more than 1 cm on every axis, and
  every piece's wear is pinned.
- **Small debris:** 60 fragments, taken in turn from every kit fragment under
  1 m, 20 kg each, are dropped at random turns into a pile 2.5 to 7 m in front
  of the robot and left to settle; the robot then drives forward with the
  throttle held for 2 s.
- **A framed wall:** the annex's front window wall `WallFront1`, between a
  pillar, the other front wall and the roof, broken with a push from the yard.
- **The catwalk:** a siege tank of wave 1, its attacks off and without a
  target, is placed under the deck's middle; its health is the sum of its
  modules' cubes, the core's included.
- **Spawns (Review Focus 2):** the workshop's ground pieces are broken and
  everything settles. Its debris lies short of the enemy spawns, so the check
  then drops the largest fragment of a floor slab (5.0 m across, so it settles
  on `WORLD`) flat on the first spawn, its box centred there, and checks that
  it lies inside the room a siege tank needs at that spot. The arena's
  `_free_enemy_spot` must refuse that spawn for the first enemy of wave 1, and
  the room box at every spot it gives wave 1 must be clear of the box of every
  settled fragment on `WORLD`, the collapse's and the dropped one, measured
  from the fragments' own meshes and transforms rather than by the arena's
  `_has_room`. In every run the arena refused all five spots around the first
  spawn and gave the second spawn, `(16.0, 0.05, -24.0)`. Until fix round 1
  the check asked only `_free_enemy_spot` and then `_has_room` again, which
  repeats the test `_free_enemy_spot` already makes, and no debris reached a
  spawn: it could not fail.

**The checks can fail.** Each of these breaks one change on purpose, runs the
final test and puts the change back:

- **No pass-through for the pieces hemming a broken one** (`_hemming` empty):
  1 fails, the framed wall: `still up: 2`.
- **Settled fragments all on `WORLD`:** 3 fail: the layer check (`brick_wall
  0.58 m on 1`, ...) and both drives through the pile (the vehicle `0.9 m`, the
  starter `0.4 m` in 2 s).
- **No wear pinned on fragments:** 1 fails, `unpinned: brick_wall, ...`.
- **Whole falling pieces meeting falling fragments:** 1 fails, the catwalk:
  `health 4605 to 4605, the deck dealt 46`.
- **No room check in `Arena._free_enemy_spot`** (it returns the first spawn
  with no offset; fix round 1): 2 fail, exit code 1:

  ```text
  FAIL  the arena refuses that spawn for the first enemy of wave 1 and gives (-16.0, 0.05, -24.0) instead
  FAIL  every spot the arena gives wave 1 after the collapse is clear of the boxes of all 37 settled fragments on WORLD (problems: 0: (-16.0, 0.05, -24.0) overlaps 1)
  m2 stage 4: FAIL (2 failed)
  ```

**Repeated runs.** After the catwalk fix the test ran five times in a row
before the framed-wall check was added, three times after it, and once more in
the suite run below: exit code 0 and no error or warning each time. Every run
measured the same catwalk result (4605 to 4504, the deck dealt 101) and the
fragments at rest after 4.7 s; the workshop's collapse came to rest 4.7 to
5.6 s after the break. After fix round 1 it ran five more times in a row, exit
code 0 and no error or warning each time, 24 checks passing; the workshop came
to rest 5.0 to 8.6 s after the break, and the import (`godot --headless --path
. --editor --quit`) again printed no error or warning. Game code did not
change in fix round 1, so the other suites below were not run again.

**Every other suite, exit code 0 each, no `SCRIPT ERROR`, error or warning in
any output but the one named, run on the final tree** (the import first:
`godot --headless --path . --editor --quit`, exit 0, no error or warning):

- `tests/test_m2_stage1.gd` (22 checks, `m2 stage 1: PASS`)
- `tests/test_m2_stage2.gd` (24, `m2 stage 2: PASS`)
- `tests/test_m2_stage3.gd` (19, `m2 stage 3: PASS`)
- `tests/test_m2_stage3b.gd` (20, `m2 stage 3b: PASS`)
- `tests/test_m2_stage3c.gd` (31, `m2 stage 3c: PASS`)
- `tests/test_stage1.gd` (10, `stage 1: PASS`)
- `tests/test_stage2.gd` (26, `stage 2: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`)
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage3.gd` (19, `stage 3: PASS`)
- `tests/test_stage4.gd` (31, `stage 4: PASS`)
- `tests/test_stage5.gd` (47, `stage 5: PASS`)
- `tests/test_stage6.gd` (29, `stage 6: PASS`)

`tests/check_physics_engine.gd` exits with code 0 and prints only the Jolt pin
joint warning (`Pin joint bias is not supported when using Jolt Physics`). The
main scene, the district, runs with `godot --headless --path . --quit-after
1800`; it exits with code 0 and prints no errors or warnings.

## Benches

Run in the rendered game at 1600 x 900, vsync off, three times each on the
final game code (only a comment in `layers.gd` and the test changed after
them), from the break after 120 warm-up frames until every piece and fragment
is at rest:

**The workshop**, `godot --path . --resolution 1600x900 -- --bench-collapse`
(46 pieces; the 16 on the ground break into their fragments, the rest fall
whole):

| Run | Frames | Mean | p50 | p95 | Max | Most falling | All at rest after |
|---|---|---|---|---|---|---|---|
| 1 | 4637 | 1.232 ms | 1.081 ms | 2.260 ms | 14.300 ms | 170 | 5.70 s |
| 2 | 6529 | 1.191 ms | 0.998 ms | 2.218 ms | 13.277 ms | 170 | 7.77 s |
| 3 | 8640 | 1.161 ms | 0.975 ms | 2.281 ms | 19.444 ms | 170 | 10.02 s |

The target, p95 under 16.7 ms, is met. The slowest frame of each run is the
frame of the break or the one after it (0.01 to 0.02 s), when the 16 pieces'
fragments are spawned at once: 13 to 19 ms. Run 3 reached the 10 s freeze:
something, a whole piece or a fragment, still moved after 10 s and was frozen
where it was (see Open). Four headless repeats of the same collapse, run to
find it, came to rest in 5.5 to 8.8 s with nothing frozen. The two
intermediate measurements named above, on the code before the fragments'
motion was settled: 5553.8 ms at the break with simplified hulls, then p95
4.086 ms and a 15.4 ms slowest frame without them.

**The M1 house**, `godot --path . --resolution 1600x900 res://scenes/arena.tscn
-- --bench-collapse`:

| Run | Frames | Mean | p50 | p95 | Max | Most falling | All at rest after |
|---|---|---|---|---|---|---|---|
| 1 | 5862 | 0.816 ms | 0.710 ms | 1.468 ms | 8.456 ms | 16 | 4.77 s |
| 2 | 5726 | 0.835 ms | 0.709 ms | 1.594 ms | 8.047 ms | 16 | 4.77 s |
| 3 | 5856 | 0.815 ms | 0.711 ms | 1.444 ms | 8.065 ms | 16 | 4.77 s |

As in M1: the whole house falls, 16 at once at most, at rest after 4.77 s
(stage 7's runs 1 and 2 measured the same), and the slowest frame is 0.47 s
after the break, when the floors strike, as in stages 3 and 7. The frame times
are lower than stage 7's 3.8 to 4.3 ms; stage 7 ran with Docker loading the
machine.

## Native captures

```text
> godot --path . --resolution 1600x900 -- --capture=<card>/captures/m2-stage-4-standing.png --scenario=kit-standing
> godot --path . --resolution 1600x900 -- --capture=<card>/captures/m2-stage-4-fragments.png --scenario=kit-fragments
> godot --path . --resolution 1600x900 -- --capture=<card>/captures/m2-stage-4-cracked.png --scenario=kit-cracked
> godot --path . --resolution 1600x900 -- --capture=<card>/captures/m2-stage-4-catwalk-falling.png --scenario=kit-catwalk --capture-frames=24
> godot --path . --resolution 1600x900 -- --capture=<card>/captures/m2-stage-4-catwalk-fallen.png --scenario=kit-catwalk --capture-frames=150
```

Each run exits with code 0 and prints no error or warning; all five were made
on the final game code, as the benches were, and looked at. Seen in them:

- **`m2-stage-4-standing.png`:** the workshop, the catwalk and the annex from
  the yard, the camera 24 m from them, the vehicle in front for scale. The
  workshop's ground floor is open between concrete pillars, with brick walls
  set back in its east bay; its upper floor has brick walls with two windows
  between pillars, and the steel shed stands low against its west end. The
  catwalk's deck and railings span to the annex's slab roof, where the stairs'
  railing shows at the right; the annex has brick walls with two windows
  between concrete pillars. A light pole, a barrier, a container and two fence
  panels stand at the left. Nothing is broken.
- **`m2-stage-4-fragments.png`:** the annex from its front right, its right
  front window wall `WallFront1` broken by a push from the yard. Its fragments
  lie on the asphalt in front of the hole, brick with pieces of the window
  frame and glass, some on edge; one big fragment still stands at the hole's
  left side. Through the hole the inside of the annex shows. The roof, both
  pillars and the left front wall with its window stand untouched. The catwalk
  is at the left, the water tower's legs with a light pole and a barrier at the
  right.
- **`m2-stage-4-cracked.png`:** the annex's front from the yard, its left
  pillar and left window wall worn down to 20% of their health: dark crack
  lines and chipped patches over the pillar and over the brick around and
  below the left window. The right wall, at full health, shows only the drawn
  seams every wall has.
- **`m2-stage-4-catwalk-falling.png`:** 24 physics frames (0.4 s) after both
  legs broke, with a siege tank turned along the deck beneath it. The east leg,
  at the right, leans in towards the tank, away from the annex; the west leg,
  against the workshop, has only begun to tip. A broken piece's fragments start
  as one body, so the legs still look whole, and the deck is still near its
  height.
- **`m2-stage-4-catwalk-fallen.png`:** 150 frames (2.5 s) after the break.
  The deck lies level on the tank's turret, its railings still on it; the
  legs' fragments lie on the asphalt at both ends of the tank. The status line
  reads `Wave 1: enemies 1/3` because the scenario removed the other two tanks.

**Against the look reference** (`<card>/references/m2-look-wasteland.png`),
the standing capture:

- **The same:** a warm orange sky fading into a pale haze at the horizon;
  cracked asphalt with darker blotches; a dark outline around every shape; flat
  bands of light and shade instead of soft shading; rust drawn as flat orange
  blotches on steel.
- **Different:**
  - **Framing:** the reference is a close, low view filled by a truck and a
    walker in front of a building; the capture is a wide view from 24 m, so the
    buildings are small and their outlines thin.
  - **The buildings' drawing:** the reference's building is plain stucco in one
    lilac grey, with big dark window panes and few lines. The kit's walls are
    red brick with drawn courses, beside concrete pillars with seams and bolts:
    many more small lines, which turn busy at a distance.
  - **Colour:** the reference's building is cool lilac grey against the warm
    sky; the capture's buildings are warm red and beige, so the whole frame
    reads warmer and more saturated.
  - **Windows:** the reference's panes are flat dark grey with mullions; the
    kit's are dark blue-green with white diagonal glints.
  - **Shadows:** the capture's foreground lies in a large, dark purple-grey
    cast shadow; the reference's shadows are smaller, brown-violet, under the
    machines.
  - **Haze:** in the capture the far perimeter wall and the fence fade towards
    the sky's colour; in the reference only the far horizon does.

## Findings

- **A fragment that fills its frame cannot fall over.** A rigid block as
  tall as the room turns only by growing taller; the first versions of the
  break left the annex's wall standing as a wall of fragments. The fix lets
  fragments pass through the pieces above and beside the broken one.
- **Simplified convex hulls are too slow to make at run time** (seconds per
  type); unsimplified ones are fast, and are made before play.
- **Letting falling fragments pass through each other** buried them in each
  other when one came to rest inside another, and in one probe a fragment was
  pushed through the floor and had moved 185.9 m when the probe stopped. They
  meet each other again; the fixes above made the pass-through unnecessary.
- **A falling whole piece can strike another building:** in the failing
  catwalk runs above, the deck, tipped by a fragment of its own leg, struck
  the annex's west wall for 97 damage. That is the M1 rule at work (a falling
  piece crushes the standing pieces it hits), but it can take a hit meant for
  a robot.

## Open after this stage

- **Not seen by the owner.** To look at in the game: whether the kit's pieces
  and the buildings read as the district of the reference, whether walls
  falling into their fragments look right, and whether the cracks read as
  damage.
- **The 10 s freeze** still stops a moving body now and then in the full
  workshop collapse: one of three bench runs, none of four headless repeats
  and no test run. Which body it froze, and where, was not found. Whole pieces
  keep the M1 rest rule; giving them the fragments' rule too would change the
  M1 house's timing.
- **Stairs collide as a solid box** (1.5 x 5 x 5 m): a robot cannot climb
  them, and shots stop at the box, not at the steps.
- **Falling fragments are not hit by shots** (they are on `FRAGMENTS`, which no
  shot meets) until they settle; small ones never are.
- **Settled debris stays where it settled** even if what it rests on breaks
  later, as M1's debris does.
- **Draw calls grow with the debris:** every fragment is a mesh of its own;
  the workshop's collapse leaves 170 bodies.
- **The vehicle's and the tank's scripts** keep their own copies of the shared
  Blender helpers.
