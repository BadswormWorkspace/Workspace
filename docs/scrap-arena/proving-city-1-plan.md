# Scrap Arena proving city, part 1 Implementation Plan

> **Not run as written.** Earlier on 2026-12-28 the owner approved
> `docs/scrap-arena/destructible-world-design.md`, which this plan predates
> in substance:
> - **Moved into that design's part 1, on cubes:** the extended support rule
>   (Tasks 1 and 2) and the "measure first" stage (Task 6, now the scale test
>   of `cube-structures-plan-1a.md`).
> - **Carried over, building cube structures:** the generator (Tasks 3 and 4)
>   and the commands and measures (Task 5).
> - **New order:** the city comes after cube structures, chains on cubes and
>   the speeds. Since 2026-12-29 the order is cube structures, the damage
>   kinds, chains on cubes, the ammunition, then speeds (the owner's;
>   `projects/scrap-arena/direction.md` records it under "The code order",
>   pull request #40, merged on 2026-12-29). This plan is rewritten for cubes
>   when its turn comes, and is kept as the record of the piece-based plan.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A 1 km city opened with `-- --city`, its streets and blocks generated
from one fixed seed with today's kit pieces. It has the support rule extended
to turned, sloped and sunk pieces, and the four proving-ground commands. It is
measured and made to hold the frame target before any set piece is built.

**Architecture:**
- **Support rule.** `SupportGraph` moves from axis-aligned boxes to support
  faces: polygons at a height. A box is one bottom face and one top face, so
  every existing building behaves as before. Turned and sloped pieces bring
  other faces, and a building may add grounds at other heights.
- **Generation.** A pure `CityGenerator` cuts each district into lots by that
  district's rules, from the seed, around the set pieces' reserved lots.
  `BuildingKinds` turns a lot into kit-piece placements, and `CityLevel`
  builds one `Building` per lot.
- **Commands.** A `ProvingGround` node, made only in the city, holds the
  commands and the on-screen measures.

**Tech Stack:** Godot 4.8, GDScript, Jolt Physics.

**Spec:** `docs/scrap-arena/proving-city-design.md` (approved on 2026-12-28).

**Execution:** subagent-driven, confirmed by the owner on 2026-12-28 ("si").
It starts after the chains plan (`docs/scrap-arena/chains-plan.md`, part 1),
the ammunition plan and the speeds plan (`docs/scrap-arena/speeds-plan.md`)
are done, in the owner's order of 2026-12-29, which
`projects/scrap-arena/direction.md` records under "The code order" (pull
request #40, merged on 2026-12-29). It starts from `concept/scrap-arena` as
it then stands.

**This is part 1 of 3.**
- **Part 2: the situations and their new kit pieces.** It is planned after
  this part's measurement and the owner's drive, because its set pieces must
  use the techniques this part settles. It also measures the two scenarios
  that need set pieces: the skyscraper coming down and the fuel depot going
  off.
- **Part 3: distant stand-ins.** It is planned only if a measurement shows
  the target cannot be met with every building real.

## Global Constraints

- **The square.** The city is 1000 m a side, centred on the origin; north is
  −Z.
- **Repeatable.** The city is the same every run: one fixed seed recorded in
  the level, and generation is deterministic. Changing the seed gives a
  different city from the same rules.
- **Frame time.** p95 frame time is under 16.7 ms at 1600 x 900, in the
  rendered game.
- **Load time.** The city loads in under 20 s on this machine.
- **Enemies on command** are capped at eight alive at once. Spawning past the
  cap does nothing and the HUD says so.
- **Respawn.** A destroyed core respawns the player at the garage with the
  machine they had. A proving ground has no defeat.
- **One destruction rule, extended.** Everything breaks through `take_hit`
  and the support rule. Every existing building keeps standing and falling
  exactly as today. The district's and the M1 bench's collapse tests must pass
  unchanged.
- **Entry and scope.**
  - The city opens with `-- --city` and as a new `level` value of `Arena`.
  - The main scene stays the district.
  - No waves, run, workshop or win and loss. No traffic or civilians. No day
    and night cycle.
- **The look.**
  - The M2 cel look, with outlines on everything new.
  - No copies of real places, brands or logos.
- **The kit's grid.** Piece sizes are on the 0.5 m grid, and so are the
  positions of unturned pieces.
- **Engine.** Godot 4.8, GDScript, Jolt. Nothing paid or generated.
- **Tests.** No existing test is disabled or skipped.
- **Repository and process.**
  - Repository content is in English, with no volatile totals.
  - Commit only the files you changed, by exact path:
    `git add -- <files>`, then `git commit -F - -- <files>`.
  - `git diff --cached --name-only | wc -l` is the same before and after.
  - Never commit `workspace/workspace.json` or `THIRD_PARTY_NOTICES.md`.
  - Never add, move or delete untracked files you did not make.
  - End each commit message with your model's `Co-Authored-By` line.
- **Shared machine.**
  - Never kill Godot or Blender by image name.
  - Before a bench, a capture or an import, check that no other Godot
    `--bench` or `--editor` process runs.
- **Running tests.** From `projects/scrap-arena/game`:
  `"$LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe" --headless --path . -s res://tests/<file>.gd`.
  Each test prints one `PASS`/`FAIL` line per check and exits 0 only when all
  pass, as `tests/test_m2_stage7_hold_fire.gd` does.

## Before Task 1: re-check after the chains and speeds plans

The chains and speeds plans change code this plan touches. Read the current
state of these files first. The intent of each task stays the same; adjust
the line anchors and names it consumes.
- **From the chains plan:**
  - `scripts/structures/building.gd`: `reactor`, `shatter`, the chain
    fields, `break_piece` and `knock_over`;
  - `scripts/structures/building_piece.gd`: `take_hit` at zero health hands
    off to the reactor;
  - `scripts/structures/falling_piece.gd`: `chain`, `piece_type`;
  - `scripts/chains/chains.gd`: `Chains.current`, `Chains.Owner`. Task 5's
    `DamageLog` reads them;
  - `scripts/chains/reactor.gd`: which pieces it watches, and how a watched
    piece is let go. Task 5's rebuild must let go of what it frees;
  - `art/kit/build_kit.py` and `data/structures/`: the chains plan's new
    props. Task 4's yard kind may use its fuel drums and gas cylinders;
  - `scripts/arena.gd`: the reactor and the fire effects made in `_ready`.
- **From the speeds plan:**
  - the vehicle's top speed (29.2 m/s), which Task 6's drive bench uses;
  - `scripts/camera_rig.gd`: the speed field of view;
  - `scripts/enemies/enemy_robot.gd`: `look_ahead_distance`.
- **Neither plan touches `scripts/structures/support_graph.gd`.** If it has
  changed anyway, stop and report.

## Review Focus

1. **Rebuilding a district while something in it burns or a fuse runs.** The
   rebuild lets the reactor go of every piece it frees. Nothing explodes
   afterwards and no error appears. Owned by Task 5.
2. **Rebuilding while the player stands where a building will come back.**
   The player is never trapped inside a rebuilt piece. The rebuild is refused
   with a message. Owned by Task 5.
3. **Spawning an enemy facing a wall,** or swapping to a bigger machine next
   to one. Nothing appears inside a wall: the spawn looks for the nearest
   free spot, or does nothing and says so. Owned by Task 5.
4. **Turned buildings next to one another.** Their pieces never overlap, so a
   falling piece never sticks to a standing neighbour. Owned by Task 4.
5. **A ramp losing one of its two supports while a machine is on it.** The
   ramp falls with the machine on it, and the machine is never left inside
   it. Owned by Task 2.

---

### Task 1: The support rule, extended

**Files:**
- Create: `projects/scrap-arena/game/scripts/structures/support_shape.gd`
- Modify: `projects/scrap-arena/game/scripts/structures/support_graph.gd`
- Test: `projects/scrap-arena/game/tests/test_city_support.gd`

**Interfaces:**
- Produces, in `support_shape.gd` (pure, `class_name SupportShape extends RefCounted`):
  - `class Face extends RefCounted` with `var y: float` and
    `var polygon: PackedVector2Array` (x, z, counter-clockwise);
  - `var bottoms: Array[Face]`, `var tops: Array[Face]`, `var centre: Vector2`
    (the footprint's middle in x and z), `var low: float` (the lowest bottom
    y);
  - `const SEAT := 0.5`: the depth, in metres, of the strip at each end of a
    sloped piece that rests or carries;
  - `static func box(box: AABB) -> SupportShape`: one bottom and one top face,
    the box's rectangle;
  - `static func turned(centre: Vector3, size: Vector3, angle: float) -> SupportShape`:
    a box of `size` (model size), centred on `centre` and turned by `angle`
    radians about y. One bottom and one top face, the turned rectangle;
  - `static func sloped(centre: Vector3, size: Vector3, angle: float, rise: float) -> SupportShape`:
    a piece whose bottom rises by `rise` metres from its local −z end to its
    +z end, turned by `angle`.
    - Its thickness is `size.y - rise`.
    - Bottom faces: a `SEAT`-deep strip at each end, the −z one at
      `centre.y - size.y / 2`, the +z one `rise` higher.
    - Top faces: the same strips, one thickness higher.
    - Nothing rests on the middle of a slope.
- Produces, on `SupportGraph`:
  - `func add_shape(id: int, shape: SupportShape) -> void`;
  - `add(id, box)` becomes `add_shape(id, SupportShape.box(box))`;
  - `func add_ground(y: float, area: PackedVector2Array) -> void`: a ground
    at another height over an area, such as a canal bed. `ground_y` stays the
    ground everywhere, as today;
  - `rests_on`, `on_ground`, `settle` and `remove` keep their meaning.
    - **On ground:** a piece is on the ground when one of its bottom faces is
      within `EPSILON` of `ground_y`, or of an added ground's y while its
      polygon overlaps that ground's area by more than `EPSILON²`.
    - **Contacts:** a contact is the intersection
      (`Geometry2D.intersect_polygons`) of one of the piece's bottom faces
      with a top face of a standing piece at the same y (within `EPSILON`).
      Contacts under `EPSILON²` in area are ignored.
    - **Stands:** a piece stands on the ground, or when its `centre` is
      inside the convex hull of all its contacts' points and further than
      `EPSILON` from the hull's edge, as today.
    - **Order:** `settle` orders pieces by `low`.

- [ ] **Step 1: Write the failing tests** in `test_city_support.gd`, driving
  `SupportGraph` with no physics:

```gdscript
# 1. Unchanged: a 10 x 0.5 x 10 slab on four 1 x 4.5 x 1 pillars at its corners stands;
#    on three, or on two at opposite corners, it stands; on two of one side it falls;
#    a pillar centred on the slab's edge, half on it, falls. All built with add(id, AABB).
# 2. Turned: the slab turned by 45 deg (SupportShape.turned), on four pillars set under its
#    turned corners 1 m in, stands; remove the two of one side: settle() returns the slab;
#    remove instead two opposite ones: it stands.
# 3. A 4 x 4.5 x 0.5 wall turned 30 deg standing on the turned slab: rests_on(wall) == [slab].
# 4. Sloped: a ramp (size 4 x 2.5 x 12, rise 2.0, angle 0, bottom of its -z end at y 0)
#    with a 4 x 2 x 1 pier under its +z end (pier top at y 2.0): stands;
#    rests_on(ramp) == [pier]; remove the pier: settle() returns [ramp].
# 5. A ramp held by two piers, one at each end (tops at 1.0 and 3.0, ramp bottom at 1.0,
#    rise 2.0): remove the -z pier: settle() returns [ramp].
# 6. Grounds: add_ground(-4.0, the rectangle x -10..10, z 80..110). A 2 x 8 x 2 pier with
#    its bottom at -4 at x 0, z 95 is on_ground; the same pier at x 0, z 60 is not and settle()
#    returns it.
# 7. settle() returns fallen pieces lowest first, for a mix of boxes and sloped pieces.
```

- [ ] **Step 2: Run** `test_city_support.gd`. Expected: 1 PASSes, 2–7 FAIL
  (`SupportShape` does not exist).
- [ ] **Step 3: Implement** `SupportShape` and the new `SupportGraph` as
  above.
- [ ] **Step 4: Run** `test_city_support.gd`, then every `tests/test_*.gd`.
  Expected: all PASS, with the existing collapse tests unchanged.
- [ ] **Step 5: Commit:** "Extend Scrap Arena's support rule to turned,
  sloped and sunk pieces (proving city 1.1)".

### Task 2: Pieces at any angle, sloped and on several grounds

**Files:**
- Modify: `projects/scrap-arena/game/scripts/structures/piece_type.gd` (`@export var rise := 0.0`)
- Modify: `projects/scrap-arena/game/scripts/structures/building_piece.gd`
- Modify: `projects/scrap-arena/game/scripts/structures/building.gd`
- Test: `projects/scrap-arena/game/tests/test_city_pieces.gd`

**Interfaces:**
- Consumes: Task 1's `SupportShape` and `SupportGraph.add_shape`, `add_ground`.
- Produces:
  - **`PieceType.rise`:** how much higher, in metres, the +z end of the
    piece's bottom is than its −z end. It is 0 for every piece today.
  - **`BuildingPiece.setup(piece_type, piece_size, yaw := 0, angle := 0.0)`:**
    `angle` is a further turn, in radians, about y after the quarter turns.
    - The node's basis carries both turns, so its collider turns with it.
    - With `rise == 0` the piece collides as today's narrowed box.
    - Otherwise it collides as the convex hull of its sheared box (the
      bottom rising by `rise` along local z, narrowed by `JOINT` at the
      sides). Without a model it is drawn as that sheared box.
  - **`BuildingPiece.angle: float`.**
  - **`BuildingPiece.support_shape() -> SupportShape`:** `box`, `turned` or
    `sloped`, from its centre, size, turns and its type's `rise`.
  - **`BuildingPiece.box()`:** the world AABB round the turned or sloped
    piece.
  - **`Building.add_piece(type, piece_name, center, piece_size, yaw_quarters := 0, angle := 0.0)`:**
    the piece enters the graph with `add_shape(id, piece.support_shape())`.
    `build_from` reads an optional `"angle"` key (radians) from each
    placement.
  - **`Building.add_ground(y: float, area: PackedVector2Array) -> void`:**
    passed to its graph.
  - A falling piece keeps the collider it took over, so a sloped piece falls
    as its hull. `FallingPiece.replace` already moves the piece's children
    over.

- [ ] **Step 1: Write the failing tests** in `test_city_pieces.gd`. Use a bare
  world: a 200 x 1 x 200 m `StaticBody3D` floor on `Layers.WORLD`, top at
  y = 0. Use piece types made in the test: a ramp (`size` 4 x 2.5 x 12,
  `rise` 2.0) and a pier (4 x 2 x 1), as in Task 1's check 4, in one
  `Building`.

```gdscript
# 1. The vehicle design, placed 3 m before the ramp's low end facing up it, driven at full
#    throttle for 3 s: its y exceeds 1.8 at some frame; while its centre is over the ramp,
#    its y is never more than 0.3 below the ramp's top surface at that z (it drove up it,
#    not through it).
# 2. Breaking the pier while the vehicle stands on the ramp's upper half: pieces_fell carries
#    the ramp, the ramp settles within 6 s, and the vehicle's centre is never inside the
#    ramp's hull (Geometry3D test against the hull's planes, 0.05 m margin).
# 3. A concrete_wall kit piece added with angle = deg_to_rad(30.0): its collider stops the
#    vehicle driven at it from 10 m at full throttle (its centre never passes the wall's far
#    face); its rest_frame basis is the 30 deg turn within 1e-4; broken, its fragments'
#    first transforms match rest_frame * their local place within 1e-3.
# 4. add_ground(-4.0, canal rectangle) then a pier type standing at y -4 inside it: the
#    building settles nothing; the same pier outside the rectangle falls.
```

- [ ] **Step 2: Run** the test. Expected: all FAIL (`rise` and `angle` do
  not exist).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run** the test, then every `tests/test_*.gd`. Expected: all
  PASS. Then, behind the gate, run the district's collapse bench once
  (`-- --bench-collapse` on `scenes/district.tscn`). Its p95 must stay under
  16.7 ms. Compare its settle time with the latest one in `evidence/`, and
  paste the raw lines in the report.
- [ ] **Step 5: Commit:** "Let Scrap Arena's building pieces turn freely,
  slope and stand on sunk ground (proving city 1.2)".

### Task 3: The city level and entering it

**Files:**
- Create: `projects/scrap-arena/game/scripts/levels/city_map.gd`
- Create: `projects/scrap-arena/game/scripts/levels/city_level.gd`
- Create: `projects/scrap-arena/game/scenes/city.tscn` (an `Arena` with `level = "city"`)
- Modify: `projects/scrap-arena/game/scripts/arena.gd` (`level` enum, `_build_level`)
- Modify: `projects/scrap-arena/game/scripts/dev_run_options.gd` (`--city`)
- Test: `projects/scrap-arena/game/tests/test_city_level.gd`

**Interfaces:**
- **`CityMap`** (pure, `class_name CityMap extends RefCounted`):
  - `const SIDE := 1000.0`;
  - `enum District { CENTRE, INDUSTRIAL, MILITARY, PLAZA, OLD_TOWN, OUTSKIRTS, RAMPS, START }`;
  - `static func districts() -> Dictionary`: District to an
    `Array[Rect2]` in x and z;
  - `static func reserved() -> Dictionary`: a set piece's name
    (`StringName`) to an `Array[Rect2]`. These are the lots the generator
    leaves empty for part 2;
  - `static func district_at(point: Vector2) -> int`: −1 outside every
    district.
- **The layout** follows the design's drawing. Its starting values are the
  agent's call; the builder may move them to make the city work:
  - ring road band: 20 m wide, centred 60 m inside the edge
    (`&"ring_road"`, four rects);
  - canal: z 80 to 110, x −450 to 450 (`&"canal"`);
  - north band, z −420 to −160:
    - `MILITARY`, x −420 to −140, with `&"military_base"`;
    - `CENTRE`, x −140 to 140, with `&"skyscraper"` and `&"car_park"`;
    - `INDUSTRIAL`, x 140 to 420, with `&"fuel_depot"`;
  - middle band, z −160 to 80:
    - `RAMPS`, x −420 to −140, all reserved as `&"ramps"`;
    - `PLAZA`, x −140 to 140, with `&"plaza"` of x −100 to 100,
      z −120 to 40;
    - `INDUSTRIAL` again, x 140 to 420, with `&"tunnel"` at its east edge
      under the ring road;
  - south band, z 110 to 420:
    - `OLD_TOWN`, x −420 to −140;
    - `OUTSKIRTS`, x −140 to 200;
    - `START`, x 200 to 420, with `&"garage"`;
  - bridges over the canal: `&"bridge_piers"`, `&"bridge_rail"` and
    `&"footbridge"`, one lot each across the canal.
- **`CityLevel`** (`class_name CityLevel`):
  - `const SEED := 1228`;
  - `const PLAYER_SPAWN := Vector3(330.0, 0.05, 330.0)` (at the garage);
  - `static func build_environment(arena: Arena) -> void` and
    `static func build(arena: Arena) -> ArenaLayout`:
    - a 1000 x 1000 m ground, top at y = 0, on `Layers.WORLD`, drawn in the
      cel look;
    - the perimeter as the district's (`DistrictLevel._build_perimeter`
      pattern);
    - `layout.bounds` is the square;
    - `waves` empty, `has_dummy = false`;
    - `player_designs` and `design_labels` are the district's.
- **Entering:** `static func wants_city(arguments := OS.get_cmdline_user_args()) -> bool`
  and `static func open_city(tree: SceneTree) -> bool` on `DevRunOptions`,
  on the pattern of `open_debug_hangar`. `Arena._ready` checks it the same
  way, so `-- --city` on the main scene opens `scenes/city.tscn`.

- [ ] **Step 1: Write the failing tests** in `test_city_level.gd`.

```gdscript
# 1. Instancing scenes/city.tscn: layout.bounds.size.x == 1000.0 and size.z == 1000.0;
#    the player stands within 1 m of CityLevel.PLAYER_SPAWN;
#    CityMap.district_at(Vector2(330, 330)) == CityMap.District.START;
#    arena.enemies_on == false; layout.waves.is_empty(); arena.dummy == null.
# 2. No two reserved rects overlap, except where a bridge lot or the ring road crosses the canal
#    and where the tunnel passes under the ring road; no two district rects overlap; every
#    district rect lies inside the ring road band's inner edge.
# 3. DevRunOptions.wants_city(["--city"]) is true; wants_city(["--hold-fire"]) is false.
# 4. Driving the vehicle at full throttle at the perimeter from 30 m: it stops inside the bounds.
```

- [ ] **Step 2: Run** the test. Expected: all FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run** the test, then every `tests/test_*.gd`. Expected: all
  PASS.
- [ ] **Step 5: Commit:** "Open Scrap Arena's proving city with -- --city
  (proving city 1.3)".

### Task 4: The generator and the building kinds

**Files:**
- Create: `projects/scrap-arena/game/scripts/levels/city_rules.gd`
- Create: `projects/scrap-arena/game/scripts/levels/city_generator.gd`
- Create: `projects/scrap-arena/game/scripts/levels/building_kinds.gd`
- Modify: `projects/scrap-arena/game/scripts/levels/city_level.gd` (builds the lots)
- Test: `projects/scrap-arena/game/tests/test_city_generator.gd`

**Interfaces:**
- Consumes: Task 2's `angle` placements, Task 3's `CityMap` and `CityLevel.SEED`.
- **`CityRules`:** `static func for_district(district: int) -> Dictionary`
  with keys `block` (Vector2, m), `street` (m), `kinds` (Array[StringName]),
  `storeys` (Vector2i, min and max), `density` (the share of lots built,
  0–1) and `angle` (the district grid's turn, radians). Starting values (the
  agent's call; tune to make each district read as itself):

  | District | block | street | kinds | storeys | density | angle |
  |---|---|---|---|---|---|---|
  | CENTRE | 60 x 60 | 16 | tower, flats | 4–9 | 0.9 | 0 |
  | INDUSTRIAL | 80 x 60 | 18 | shed, yard | 1–2 | 0.8 | 0 |
  | MILITARY | 70 x 70 | 16 | shed, yard | 1 | 0.6 | 0 |
  | PLAZA | 50 x 50 | 14 | flats, tower | 3–6 | 0.9 | 0 |
  | OLD_TOWN | 30 x 24 | 6 | house, flats | 1–3 | 1.0 | 12° |
  | OUTSKIRTS | 50 x 40 | 14 | house, shed, yard | 1–2 | 0.6 | 0 |
  | RAMPS | — | — | none | — | 0 | 0 |
  | START | 50 x 40 | 14 | house, shed | 1–2 | 0.5 | 0 |

- **`CityGenerator`** (pure, `class_name CityGenerator extends RefCounted`):
  - `class Lot extends RefCounted` with `var district: int`,
    `var kind: StringName`, `var origin: Vector3`, `var angle: float`,
    `var storeys: int`, `var bays: Vector2i`, `var variant: int`,
    `var name: String` (`"<District>_<index>"`) and
    `func footprint() -> PackedVector2Array`;
  - `static func generate(seed: int, rules_override := {}) -> Array[Lot]`:
    - Each district draws from its own `RandomNumberGenerator`, seeded from
      `hash([seed, district])`, so changing one district's rules leaves the
      others' lots as they were.
    - Lots that would overlap a reserved rect are dropped.
    - A lot re-rolls its variant until it differs, in (storeys, bays,
      variant), from the lots beside it on the same street.
- **`BuildingKinds`:** `static func placements(lot: CityGenerator.Lot) -> Array[Dictionary]`,
  placements for `Building.build_from` in world coordinates, with each
  piece's `"angle"` set to the lot's. It uses today's kit pieces only:
  - `&"flats"`: concrete pillars, floor slabs, brick and window walls by
    bay;
  - `&"tower"`: the same, taller, with concrete and window walls;
  - `&"shed"`: steel columns, beams, corrugated roof, concrete walls;
  - `&"house"`: brick walls and a slab roof;
  - `&"yard"`: fence panels round containers, a light pole, and the chains
    plan's fuel drums or gas cylinders where they exist.
- **`CityLevel`:**
  - builds one `Building` per lot, named as the lot, with
    `set_meta(&"district", lot.district)`;
  - sets `layout.largest_building` to the building with the highest top;
  - `static func lots(arena: Arena) -> Array[CityGenerator.Lot]` (kept for
    the rebuild).

- [ ] **Step 1: Write the failing tests** in `test_city_generator.gd`.

```gdscript
# 1. generate(CityLevel.SEED) twice: identical lots (district, kind, origin, angle, storeys,
#    bays, variant, name) and identical placements for each (name, type id, centre within 1e-6,
#    angle within 1e-9).
# 2. generate(CityLevel.SEED + 1): at least one lot differs.
# 3. generate(SEED, {CENTRE: rules with block 40 x 40}): every OLD_TOWN lot is identical to
#    generate(SEED)'s.
# 4. No lot's footprint overlaps another's, a reserved rect, the ring road band or the canal
#    (Geometry2D.intersect_polygons area < 0.01 m2), and none crosses the bounds.
# 5. No two lots side by side on one street have the same kind, storeys, bays and variant.
# 6. Building the whole city headless: one physics frame later every building's
#    get_pieces().size() equals its placements' size, and no building has falling pieces.
#    Print the build time in ms and the number of pieces (for the report, not asserted).
```

- [ ] **Step 2: Run** the test. Expected: all FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run** the test, then every `tests/test_*.gd`. Expected: all
  PASS. Then, behind the gate, open the city rendered
  (`-- --city --capture=<path> --scenario=aerial`). Paste the time from
  start to the first frame, and look at the capture. This is the baseline
  that "measure first" asks for; Task 6 measures in full.
- [ ] **Step 5: Commit:** "Generate Scrap Arena's proving city from a fixed
  seed (proving city 1.4)".

### Task 5: The proving-ground commands and measures

**Files:**
- Create: `projects/scrap-arena/game/scripts/levels/proving_ground.gd`
- Create: `projects/scrap-arena/game/scripts/levels/proving_measures.gd`
- Create: `projects/scrap-arena/game/scripts/structures/damage_log.gd`
- Modify: `projects/scrap-arena/game/scripts/input_actions.gd`
- Modify: `projects/scrap-arena/game/scripts/arena.gd` (city only: swap in
  place, respawn, the `ProvingGround` node)
- Modify: `projects/scrap-arena/game/scripts/levels/city_level.gd` (`rebuild_district`)
- Modify: `projects/scrap-arena/game/scripts/structures/building_piece.gd` and
  `scripts/robots/robot_body.gd` (`damage_cube`), to feed `DamageLog`
- Test: `projects/scrap-arena/game/tests/test_city_commands.gd`

**Interfaces:**
- Consumes: Task 4's `CityLevel.lots` and the district meta. From the chains
  plan, `Chains.current` and `Chains.Owner`, and the reactor's way of
  letting a piece go.
- **`InputActions`:**
  - `SPAWN_ENEMY := &"spawn_enemy"` (G);
  - `TOGGLE_FIRE := &"toggle_fire"` (H);
  - `SPAWN_DUMMY := &"spawn_dummy"` (J);
  - `REBUILD := &"rebuild"` (B).

  In the city, keys 1–4 (`CHOOSE_DESIGN`) swap the machine in place.
  Elsewhere they restart, as today.
- **`ProvingGround`** (`class_name ProvingGround extends Node`, made by
  `Arena` when `level == "city"`):
  - `const MAX_ENEMIES := 8`, `const SPAWN_AHEAD := 25.0`;
  - `func spawn_enemy() -> EnemyRobot`: a siege tank at the first free spot
    (`Arena._has_room`) along the player's heading, from `SPAWN_AHEAD` out
    to twice that. It returns null at the cap, with the message
    "Eight enemies already: destroy one first", or with no room, with "No
    room ahead to bring an enemy";
  - `func toggle_fire() -> bool`: flips `Arena.enemies_hold_fire`, sets every
    live enemy's `attacks_enabled` to match, and returns whether fire is held
    now;
  - `func spawn_dummy() -> RobotBody`: the target dummy, placed as an enemy
    is;
  - `func rebuild_district() -> bool`: rebuilds the player's district. It is
    refused, returning false with "Move out of the buildings to rebuild",
    while the player's centre is inside a lot footprint of that district.
- **`CityLevel.rebuild_district(arena: Arena, district: int) -> void`:**
  - frees that district's buildings;
  - frees every falling piece, fragment and rubble chunk whose centre lies
    in its rects;
  - lets the reactor go of all of them;
  - builds the district's lots again from `lots(arena)`. Same names, same
    pieces, same places.
- **`Arena.swap_player(design_path: String) -> void`:**
  - replaces the player's robot at the same place and heading, or at the
    nearest free spot behind it along the heading;
  - the camera follows the new robot;
  - there is no scene reload.
- **Respawn in the city:** with the core destroyed, the player comes back at
  `layout.player_spawn` with the same design after `RESPAWN_DELAY := 2.0`
  seconds. `lost` stays false and no end screen shows.
- **`DamageLog`** (`class_name DamageLog extends RefCounted`):
  - `static var total := 0.0`, `static var last := 0.0`;
  - `static func record(amount: float, target: Node) -> void`: it counts
    only while `Chains.current` is a PLAYER chain and the target is not the
    player's robot. `last` is the damage of the most recent player chain;
  - `static func reset() -> void`;
  - fed with the health actually removed, by `BuildingPiece.take_hit` and
    `RobotBody.damage_cube`.
- **`ProvingMeasures`:** a HUD label, top right, shown only in the city:
  - `Speed %d km/h`: the player's horizontal speed × 3.6;
  - `Damage last %d | total %d`;
  - `Pieces fallen %d`: pieces broken or fallen since the city loaded;
  - `Falling now %d`: the sum of `get_falling()` over the buildings;
  - `Frame %.1f ms | p95 %.1f ms`: p95 over the last 5 s.

  The hint line lists the city's keys.

- [ ] **Step 1: Write the failing tests** in `test_city_commands.gd`, in
  `scenes/city.tscn`.

```gdscript
# 1. The four actions exist with keys G, H, J, B, and none shares a key with another action.
# 2. spawn_enemy() nine times, turning the player 40 deg between calls: eight enemies alive,
#    the ninth call returns null; each spawned one stood 25..50 m ahead along the heading
#    at the call, overlapping nothing.
# 3. With the player 3 m from a wall, facing it: spawn_enemy() puts the tank past the wall's
#    far side or returns null; never overlapping the wall.
# 4. toggle_fire(): returns true, every live enemy has attacks_enabled false, and an enemy
#    spawned after it too; toggle_fire() again returns false and they attack again.
# 5. Rebuild: break three ground pieces of a building in the player's district, run 3 s,
#    move the player to a street, rebuild_district(): that district's buildings have the same
#    names, and the same piece names and centres as at load (within 1e-4); no FallingPiece
#    centre lies in the district's rects; every building of the other districts is the same
#    instance as before.
# 6. With the player inside a lot footprint, rebuild_district() returns false and the HUD
#    message is "Move out of the buildings to rebuild".
# 7. A yard with a chains-plan fuel drum (or a storage tank) set burning by the reactor,
#    then its district rebuilt: over the next 5 s nothing explodes and no error is printed.
# 8. Key 2 in the city: the arena is the same instance, the player's design is the tank,
#    its position within 0.5 m and its heading within 0.01 rad of the vehicle's before.
# 8b. The vehicle pressed nose-first against a wall, then key 2: the tank overlaps nothing
#     (Arena._has_room with its size at its place is true).
# 9. Destroying the player's core: 2.5 s later a player robot is alive within 1 m of the
#    spawn with the same design; arena.lost is false; no end screen.
# 10. Full throttle for 4 s: the speed line reads the horizontal speed x 3.6 within 2 km/h.
#     A player shot breaking a pillar raises total and last; a hit on the player's own robot
#     changes neither.
# 11. In the district, G spawns nothing and key 1 still restarts (as test_m2_stage7_hold_fire
#     and the existing restart checks).
```

- [ ] **Step 2: Run** the test. Expected: all FAIL except 11.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run** the test, then every `tests/test_*.gd`. Expected: all
  PASS.
- [ ] **Step 5: Commit:** "Give Scrap Arena's proving city its commands and
  measures (proving city 1.5)".

### Task 6: Measure the city and make it hold up

**Files:**
- Modify: `projects/scrap-arena/game/scripts/dev_run_options.gd` (`--bench-city=drive|collapse|fight`, the load line)
- Modify: `projects/scrap-arena/game/scripts/bench_driver.gd` (a fixed route)
- Modify, as the measurement shows: the city's level, building and drawing code
- Create: `projects/scrap-arena/evidence/proving-city-1.md`

**Interfaces:**
- **Benches.** `--city --bench-city=<scenario>` prints the lines today's
  benches print, plus `level built in %d ms` (scene start to first frame).
  It also prints the `Performance` monitors for draw calls, objects in frame
  and active physics bodies (mean and max).
  - **`drive`:** `BenchDriver` drives the vehicle at full throttle along a
    fixed route for 600 frames. The route runs down the longest straight
    street through the centre, then through the old town.
  - **`collapse`:** every ground piece of `layout.largest_building` breaks
    after the warm-up. Measured as today's collapse bench.
  - **`fight`:** eight siege tanks come through `ProvingGround.spawn_enemy`,
    and the vehicle is driven at them as with `--bench-drive`.

- [ ] **Step 1: Add the benches** as above. Check each one runs to its
  report on the city as Task 5 left it.
- [ ] **Step 2: Measure as built.** Run each bench three times and the load
  line three times. Paste the raw output into `evidence/proving-city-1.md`.
- [ ] **Step 3: If every p95 is under 16.7 ms and the load under 20 s,**
  record it and go to Step 5.
- [ ] **Step 4: Otherwise, make it hold up while every building stays real.**
  - Use what the measurement names: visibility ranges, merged drawing of
    standing pieces, sleeping physics, a cap on awake falling pieces, lighter
    nodes per piece.
  - After each change, re-run the bench it targets and every test. Record
    the numbers in the evidence.
  - Two rules hold throughout:
    - every standing building stays drawn, as itself or merged, out to the
      city's far edge;
    - nothing changes what stands or falls.
  - If the targets are still missed after these, stop the task with the
    numbers. The controller then writes the part 3 plan (distant stand-ins),
    as the owner chose.
- [ ] **Step 5: Run** every `tests/test_*.gd`, and the district's benches
  once each. Expected: all PASS, and the district's p95 still under
  16.7 ms.
- [ ] **Step 6: Commit:** "Measure Scrap Arena's proving city and keep it
  under the frame target (proving city 1.6)".

### Task 7: Captures and the owner's drive

**Files:**
- Create: `workspace/2026-12-25_scrap-arena/captures/proving-city-1-*.png` and
  `proving-city-1-*.mp4`
- Modify: `projects/scrap-arena/evidence/proving-city-1.md`
- Modify: `docs/scrap-arena/proving-city-1-plan.md` (ticks and Result)
- Modify: `projects/scrap-arena/README.md` (decision log)

- [ ] **Step 1: Captures**, behind the gate, labelled "native gameplay":
  - the aerial view;
  - a street view in each built district, through a new
    `--scenario=city-<district>` that places the vehicle at a fixed spot in
    that district;
  - a clip of a drive across the city at top speed (`--write-movie`);
  - a clip of the largest building coming down.

  Look at each one. Every district must read as itself from the street, as
  the design's anti-goal "a city of boxes" asks.
- [ ] **Step 2: The owner drives it** with `-- --city` and tries the
  commands. Record their words. Change only what the owner asks for, and
  re-run the affected tests and benches.
- [ ] **Step 3: Close out.** Finish `evidence/proving-city-1.md` with the
  commands, the raw output, the captures and the owner's words. Tick this
  plan and fill its Result, saying whether part 3 is needed. Add a line to
  the README decision log. Commit: "Close Scrap Arena's proving city part 1
  with the owner's drive (proving city 1.7)".

**Result:** _pending._
