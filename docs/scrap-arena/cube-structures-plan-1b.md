# Scrap Arena cube structures, plan 1b: damage per cube, parts that split, stand and fall

> **Status: Tasks 1 to 6 done; Task 7, the owner's play test, not started**
> (written in issue #17, carried out in issue #31). It runs on
> `concept/scrap-arena` as plan 1a left it (PR #16, merged): every kit piece
> is drawn and collided from its cubes, and the scale gate passed. The rules of
> part 1 come in this plan. The chains plan (`docs/scrap-arena/chains-plan.md`)
> runs after it, once the owner has played it.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A shot, a crush or a ram damages the cubes it reaches, as on robots.
A piece whose cubes come apart splits into parts. Each part stands or falls by
the support rule, read on its cubes at any angle. A part that falls keeps its
cubes, so it can be dug and split again. The pre-cut fragments are retired. The
proving city's scale gate still holds with these rules running.

**Architecture:** `PieceView` (plan 1a) becomes the state of a piece's cubes
as well as their view. It knows each cube's health, which cubes stand, and the
face-connected groups they form. A shared `HoleRule` carries the robots' hole
rule (`RobotBody.take_hit`, `HOLE_REACH`) to pieces. `CubeHits` deals a hit to a
piece's or a falling part's cubes, and sends every destroyed cube off as a
`CubeFragment`. `Building.batch` brackets many hits and runs their consequences
once at its end: one redraw per piece, the split into parts, then the support
pass. Parts are `BuildingPiece`s of the same type that hold only their own
cubes. `SupportGraph` keeps, for each piece or part, the contacts of its cubes
with the cubes below and with the ground, found by geometry when the piece is
built and dropped as cubes go. It stays pure logic. A falling part is a
`FallingPiece` that keeps its `PieceView`.

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics), Blender 5.3 driven by
Python scripts.

**Execution:** subagent-driven (`superpowers:subagent-driven-development`), as
plan 1a, unless the owner chooses otherwise.

**Spec:**
- `docs/scrap-arena/destructible-world-design.md`, "Part 1: cube structures":
  "Damage is per cube", "A piece that comes apart splits", "Parts stand or
  fall", "Each piece keeps its own grid", and "Scale comes first" for the gate.
  Approved by the owner on 2026-12-28.
- `docs/scrap-arena/proving-city-design.md`, "The support rule, extended".
  The destructible world design moves it into part 1, on cubes.
- **Numbers:** `projects/scrap-arena/evidence/cubes-stage-1.md` ("Scale
  bench", "Known costs for plan 1b", "Note for plan 1b: the hit-surface lookup
  on a piece's mesh") and the "Deferred review findings" comment on PR #16.
- **Interfaces built on** (`docs/scrap-arena/cube-structures-plan-1a.md`):
  `PieceType.cube_model`, `cube_cells()`, `cube_pieces()`, `cell_center()`,
  `CELL`; `PieceView` and its `is_standing`, `standing_count`, `hide_cell`,
  `rebuild_colliders`, `cube_mesh`, `cube_transform`; `BuildingPiece.cubes`;
  `GroundGrid`; `ScaleBench`.

## Coverage of part 1

Plan 1a covered "Pieces are cut into cubes", the quarter turns of "Each piece
keeps its own grid", and "Scale comes first". This plan covers the rest.

| Statement of the spec | Task | Tests |
|---|---|---|
| A shot, a crush or a ram damages the cube it reaches; damage left over goes to the nearest standing cubes, deeper along the shot sooner (the robots' rule) | 1, 4 | `_check_a_shot_digs_a_robot_shaped_hole`, `_check_leftover_goes_deeper_first`, `_check_a_turned_piece_digs_where_it_is_hit`, `_check_a_crush_digs_at_the_contact`, `_check_a_ram_digs_at_the_contact` |
| A cube's health comes from its material (glass 1, wood 10, brick 15, concrete 25, steel 40) | 1 | `_check_cube_health_comes_from_the_material`, `_check_a_pane_breaks_at_any_hit` |
| The target for cutting a load-bearing column (the vehicle gun, 2 to 4 s of focused fire), now per weapon: the owner, on 2026-12-29, "il tempo per distruggere una colonna di acciaio dovrebbe dipendere dall'arma che si usa" | 2, 7 | `_check_each_weapon_cuts_a_column` (measures, D11), the owner's play test |
| A destroyed cube's mesh flies off as a fragment and disappears after a few seconds; fragments no longer settle as debris | 1 | `_check_a_destroyed_cube_flies_off`, `_check_fragments_do_not_stay` |
| `PieceType.health_per_cubic_metre` and `PieceType.fragments` are retired (`health_per_cubic_metre` except for the M1 graybox types, D12) | 1, 5 | `_check_kit_pieces_have_no_whole_health`, `_check_no_kit_type_has_fragments` |
| A piece splits into the face-connected groups of its standing cubes; a hole leaves one group, a cut through leaves two; diagonal cuts too | 2 | `_check_a_hole_leaves_one_part`, `_check_a_cut_column_becomes_two_parts`, `_check_a_diagonal_cut_splits` |
| Each part is a piece of the same type holding only its own cubes, and keeps the piece's links (identity) | 2 | `_check_every_part_keeps_the_type_and_the_origin`, `_check_parts_share_the_types_mesh_data` |
| A part stands on the ground or rests on standing pieces where its bottom cubes meet their top cubes, its centre of mass inside the area those contacts span | 3 | `_check_a_part_on_the_ground_stands`, `_check_contacts_are_read_on_cubes`, `_check_the_centre_of_mass_is_the_parts` |
| A part that no longer stands falls, crushes and settles as today, and so does whatever rested on it | 2, 3 | `_check_the_upper_part_falls_with_what_it_holds`, every M2 collapse suite, unchanged |
| A part that falls keeps its cubes: shots still dig it, and it can split again | 4 | `_check_a_falling_part_keeps_its_cubes`, `_check_shots_dig_a_fallen_part`, `_check_a_fallen_part_splits_again` |
| Light props are still knocked over whole by a ram; anything else rammed takes the blow on the cubes at the contact | 4 | `_check_a_ram_digs_at_the_contact`, `test_m2_stage6.gd` unchanged |
| Support and contacts are found by geometry, not by cell lookups across grids | 3 | `_check_contacts_are_read_on_cubes`, `_check_a_piece_turned_by_a_free_angle` |
| A piece turned by any angle about the vertical | 3 | `_check_a_piece_turned_by_a_free_angle` |
| A sloped piece rests on supports at two heights and collides as its real shape, not as stairs | 3 | `_check_a_sloped_piece_on_two_supports`, `_check_a_sloped_piece_collides_as_its_shape` |
| Pieces stand on ground at several heights | 3 | `_check_ground_at_several_heights` |
| Pieces on quarter turns stay as they are; the containers move onto the grid | 3 | every M2 suite, unchanged; `_check_the_district_lies_on_the_grid` |
| The design's checks for part 1: a shot digs a hole and the wall stands; a column cut through splits, the upper part falls with what it holds, the lower stands; a hole that does not cut through leaves one part; every M2 collapse still happens on cubes; free angle and slope; the scale test and every bench meet the target | 2, 3, 6 | the tests above, the M2 suites, Task 6's gate |

## Decisions this plan takes

The spec leaves these open. Each is the game designer's call: a first value or
rule the owner can overturn at the play test (Task 7). Tasks refer to them by
their letter.

- **D1. A cube's material is its largest face.** A cube's material is the
  surface with the largest area among its faces that are not `cut`. A cube
  with only `cut` faces (one inside a solid part) takes its type's `surface`.
  So a window wall's pane cubes are glass and break at any hit, and its frame
  cubes are the wall's material. A type may override every cube's health with
  `PieceType.cube_health`, for tests and for the owner's tuning.
- **D2. One hole rule.** Pieces use the robots' constants (`HIT_PROBE` 0.05 m,
  `DEPTH_WEIGHT` 0.5, `HOLE_REACH` 1.5 m), moved into `HoleRule` so robots and
  pieces cannot drift apart. A strong hit digs a hole twice as deep as it is
  wide, in a wall as in a tank.
- **D3. Cracks follow the health a piece has lost.** The piece-wide `crack`
  of the surface shader keeps its rule (`CRACK_FROM` 0.6), read on the health
  left in its cubes over their health as built. Holes now show where it was
  hit, and cracks show how worn it is overall.
- **D4. The part with the first cube keeps the piece.** When a piece splits,
  the group that holds the first of its standing cells, in `cube_cells` order
  (lowest, then nearest -z, then nearest -x), stays the piece, with its node,
  name and id. Every other group becomes a new part named
  `<origin name>Part<n>`, with `n` counting up from 1 for each piece as built.
  The bottom part of a cut column is the one that stays, and every name is the
  same from run to run.
- **D5. Crumbs crumble.** A group of at most `CRUMBLE_CUBES = 2` cubes does
  not become a part. Its cubes are destroyed and fly off as fragments. That
  keeps the bodies few and the falling parts worth watching. Jolt is limited to
  32768 bodies, raised from 10240 for the 1 km city (`cubes-stage-1.md`,
  "Engine limits the city needs").
- **D6. A part weighs its share.** A part's mass is its piece's mass as built
  times its standing cubes over its cubes as built. An intact piece weighs
  what it weighs today, so its crush is unchanged and the M2 collapses keep
  their numbers.
- **D7. The centre of mass is the mean of the standing cubes' centres.** Every
  cube of a piece weighs the same. A hollow tank's centre stays at its middle.
- **D8. Contacts are found once and only lost.** A piece's contacts with the
  pieces below it and with the ground are found by geometry when the building
  is built, cube against cube. In play they are only lost, as cubes go. A
  falling part that comes to rest on another part is held by the physics as
  today (`FallingPiece`), not by the support graph. Settled debris was never in
  the graph either.
- **D9. A fall does not dig the falling part.** A falling part takes no damage
  from its own landing. Its crush damages standing pieces and robots, as
  today, and not other falling or settled parts. Otherwise every collapse
  would grind its own rubble into fragments, and the frame time with it.
  - **Amended on 2026-12-30 (#87).** The owner wants a falling part to break on
    a hard landing, by its material and its fall, and the bounce removed. The
    rules that take this one's place are D9a, D9b and D9c of
    `landing-damage-design.md`. #162 builds D9c and #163 the other two; the
    text above no longer holds.
- **D10. A settled part that splits wakes.** Each of its parts falls again
  under the rest rules and settles anew. A fallen pillar lying across a gap
  that is shot through drops its halves.
- **D11. The time to cut a column depends on the weapon.** The owner, on
  2026-12-29: "il tempo per distruggere una colonna di acciaio dovrebbe
  dipendere dall'arma che si usa" (the time to destroy a steel column should
  depend on the weapon used). The cube health table is kept, and each weapon
  gets its own target band, set by how it fights: a weapon of sustained fire
  in seconds, a weapon of heavy single shots in shots, a ram in blows. **The
  bands below are the targets the play test judges (Task 7):** the owner
  confirmed them as such on 2026-12-29, in chat with the producer, as
  targets to judge at the play test. The owner may still change any band
  there. The lower bounds come from each weapon's data and the cubes of
  a column's cross-section: `n = ceil(H / d)` shots of damage `d` against the
  cross-section's health `H`, the first shot at once and the next at each
  fire interval, so `(n - 1) x interval` seconds. They count no damage spread
  to the layers above and below, so the real times are longer; Task 2
  measures them with the hole rule. The cross-sections:
  `concrete_pillar` 2 x 2 concrete cubes (`H` 100), `water_tower_leg` 2 x 2
  steel (160), `steel_column` one steel cube (40).

  | Weapon (data) | `concrete_pillar` | `water_tower_leg` | `steel_column` | Target band |
  |---|---|---|---|---|
  | Turret gun, `vehicle_gun`, on the vehicle, the default design: 10 a shot (`ModuleType.damage`'s default), every 0.2 s | 10 shots, 1.8 s | 16 shots, 3.0 s | 4 shots, 0.6 s | 2 to 4 s of focused fire (the design's target, kept). The concrete pillar's 1.8 s is a lower bound, under the band on purpose: it leaves out the damage spread to the layers above and below, so the real time is longer, and Task 2 measures it. If Task 2 measures it under 2 s, the owner judges it at the play test |
  | Heavy cannon, `heavy_cannon`, on the tank, which the player can also choose: 45 a shot, every 1.5 s | 3 shots, 3.0 s | 4 shots, 4.5 s | 1 shot | 2 to 4 shots |
  | Ram, `vehicle_ram`, the vehicle at its top speed: a blow of 56 (`RamRule`: 320 of mass at 14 m/s) | 2 blows | 3 blows | 1 blow | 2 to 3 blows at top speed |
  | W09 Impact cannon | no damage or interval yet | | | 2 to 4 shots, as the heavy cannon, if W09 is built as a heavy single-shot weapon. No document gives its rate; the basis is its mount, a recoil carriage (C09 in `docs/scrap-arena/module-combinations.md`). If it is built to fire otherwise, its band follows how it fires, as the split above says |
  | W17 Burst rocket pod (the catalog's name, `docs/scrap-arena/module-catalog.md`, which gives the IDs; `docs/scrap-arena/weapon-test-kit.md` calls the same W17 "Missile pod") | no damage or interval yet | | | one burst cuts a one-cube steel member it hits; two or three cut a concrete pillar |
  | W37 Door bash shield | no data yet; if it is built as a ram module (`ram = true`), its blows go through `RamRule` | | | 2 to 3 blows at top speed, as the vehicle's ram |

  W09, W17 and W37 are modelled (`docs/scrap-arena/weapon-test-kit.md`) but
  have no game data, so no lower bound can be derived for them. Their bands
  are the targets their damage and interval are set against when they enter
  the game, and Task 2 measures each weapon that has data by then. A module's
  level raises its damage by 20 % a level (`RobotModule.FUNCTION_PER_LEVEL`),
  so the bands are for level 1.

  **The steel column falls under every band:** 0.6 s for the gun, one shot of
  the cannon, one blow of the ram. Raising steel's cube health, thickening
  the column, or keeping thin steel as the weak point of a building is the
  owner's call at the play test.

  **A blast compares so** (the chains plan's D1 and D8, the storage tank's
  first values: 60 at the centre, falling linearly to 0 at 8 m, halved by
  each standing cube in between). It cuts a one-cube steel column at once
  within about 2.7 m. A 2 x 2 concrete pillar is cut through only within
  about 1.3 m, as its back cubes take half. A 2 x 2 steel leg is never cut by
  one blast, as its back cubes take at most 30 against 40. So a blast cuts
  thin members outright near its centre and digs the near face of thick ones,
  which a gun or a second blast then finishes.
- **D12. The M1 bench keeps its boxes.** The M1 arena's graybox types
  (`pillar`, `floor`, `wall`), which have no cube model, keep their whole
  health and their rubble. `health_per_cubic_metre` stays only for them, so the
  M1 suites keep checking M1's rules. The kit's types lose it.
- **D13. No levels of detail yet.** A cube-drawn piece keeps its finest detail
  at any distance (`cubes-stage-1.md`, "Known difference: the cubes have no
  levels of detail"). The gate holds without them: the highest p95 was
  10.942 ms against 16.7. The owner judges the far specks at the play test.
  Drawing intact pieces with their whole model is a look change and the
  owner's call.
- **D14. A whole piece destroyed at once throws at most a cap of fragments.**
  `Building.break_piece` and any batch that destroys more of a piece's cubes
  than `CubeFragment.MAX_ALIVE` throws fragments for that many of them, every
  k-th in `cube_cells` order. The others vanish. A floor slab is 400 cubes, and
  the cap already frees the oldest fragment beyond it.
  - **D14a, amendment of 2026-12-29 (Task 1's fix round, QA of PR #36): a
    budget per physics frame.** Besides the cap per piece, at most
    `CubeFragment.MAX_ALIVE` fragments are spawned in one physics frame across
    every piece and part (`CubeHits.budget_left`, counted afresh when
    `Engine.get_physics_frames()` changes). At a batch's end, if what the cap
    per piece lets every piece of the batch throw fits in the budget left,
    each piece throws that. Otherwise each piece gets a share of the budget in
    proportion to what its cap lets it throw, rounded down, and what rounding
    leaves goes one each to the first pieces in the batch's order (building,
    then `piece_id`) still short of what their cap lets them throw. Within its
    share a piece throws every k-th cube. Outside a batch the budget goes first come, first
    served within the frame. Cubes past the budget vanish without a fragment.
    Why: with the cap per piece only, 16 pieces broken in one frame spawned
    every cube and freed all but the last `MAX_ALIVE` in that frame (the
    `--bench-collapse` break frame 38.5 to 44.4 ms; 19.4 to 21.8 ms with the
    budget), and which fragments stayed hung on the order the pieces broke
    in. Cost: fewer flying cubes in a large collapse. The owner can change it
    at the play test (Task 7).

## Known costs and where they go

Each cost named by plan 1a's evidence or by the review of PR #16, with the
task that deals with it and the measurement that judges it. "Not yet measured"
names the command that measures it.

| Cost | Measured | Task | Judged by |
|---|---|---|---|
| Each `hide_cell` re-uploads every surface of the piece's mesh | about 0.25 ms (brick wall) to 2.5 ms (container, tank) per cube; 20 hides of a container about 38 ms ("Known costs for plan 1b") | 1: `PieceView.hide_cells` and the batch redraw once | Task 6, the `burst` phase's rebuild time |
| The first `PieceView` of a type reads its cubes back from the GPU | 40 ms (brick wall) to 360 ms (water tower's tank); a second piece 0.05 to 8 ms; paid at load | 2: a part uses its type's shared data, never a new one | `_check_parts_share_the_types_mesh_data`; Task 6's load |
| The hit-surface lookup on a piece's mesh goes stale after a hide | found by plan 1a ("Note for plan 1b") | 1: built from the CPU arrays, cleared at each redraw | `_check_a_shot_through_a_hole_hits_behind` |
| The first shot on each type builds its lookup from the GPU, up to 69168 triangles; a candidate for the fight bench's slowest frame, 26.4 to 35.0 ms | candidate, not proven | 1: the same change | Task 1's fight bench, its slowest frame |
| Ground chunks keep the same stale lookup | found by the final review | 1: cleared when a chunk is redrawn | `_check_a_ground_chunks_lookup_is_fresh` |
| A piece's mesh keeps its hidden cubes' vertices, so its AABB stays the whole piece's | found by the final review | 1: the view's `custom_aabb` is its standing cubes' | `_check_the_mesh_box_is_the_standing_cubes` |
| Each damaged piece copies its type's whole vertex buffer | the dig's rebuilt meshes add 15.5 MB of video memory (228.1 to 243.5 MB) | not changed: a part copies too; what parts add is not yet measured | Task 6, `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`: the video memory after the collapse and the dig, recorded |
| The global shader buffer holds 16384 instances | the city's instances, its pieces and ground chunks, all drawn with the surface shader's instance uniforms, fit under it at `5bce0ba` (the bench's `city:` line counts them) | not changed: fragments are capped (`CubeFragment.MAX_ALIVE`); what parts add is not yet measured | Task 6, `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`: no `Too many instances` line in any run |
| Jolt's `max_contact_constraints` and `max_body_pairs` are at their defaults | not yet measured with splits | 6: raised only if a run reports them | Task 6, `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`: no Jolt error line; the peak of falling parts reported |
| The split's flood fill and the support pass | not yet measured | 2, 3 | Task 6, `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`: the `dig` phase's piece rebuild time, which now includes them; the M2 `--bench-collapse` in Tasks 3 and 4 |
| Contacts found by geometry at build | not yet measured | 3 | Task 6, `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`: the load line, under 20 s (6.72 to 6.97 s before) |
| The unexplained stalls of one run (1.34 s in the drive, 3.51 s in the collapse) | seen once, before the T-junction fix | 6: frames over `SLOW_FRAME_MS` logged with their counters, five runs | Task 6's evidence |
| Single slow frames under the stalls: in the scale bench, drive max 56.2 and 73.3 ms and collapse max 25.8 and 28.2 ms over two runs, p95 under 9.6 ms throughout; in `--bench-collapse`, one 29.1 ms frame 0.03 s after the pillars break | pip's play test (issue #19, the note in PR #21); plan 1a's `--bench-collapse` had its slowest frame at the same moment (26.1 ms at 0.02 s, 29.5 ms at 0.03 s) | 6: the same log, from 25 ms, in the scale bench and in `--bench-collapse` | Task 6's evidence, each such frame named with its counters |
| A heavily dug chunk: one `remove_cell` about 15 ms at about 1500 cells removed | measured in plan 1a's Task 4 | not in this plan: the ground is dug in play from part 3 on | part 3's plan; measured by `godot --headless --path . -s res://tests/test_ground_grid.gd` with a chunk dug that deep |
| Seams between chunk bodies under a vehicle | untested | not in this plan: part 3 | part 3's plan |

## Deferred review findings of PR #16

| Finding | Where it goes |
|---|---|
| `PieceView`: the batched hide | Task 1 |
| `PieceView`: the doc comment of `cube_mesh` should say the mesh is shared | Task 1 |
| `PieceView`: merged per-vertex arrays not checked for equal lengths; `ARRAY_CUSTOM0-3` dropped | Task 1: an assert on the lengths; the custom arrays stay dropped (no kit mesh has them; the assert names them if one does) |
| `PieceView`: the first build is O(cubes x vertices); load 7 s against 20 s | not changed; Task 6 watches the load |
| `PieceView` test gaps: the box layout after a hide, the main surface's identity, two duplicated loops | Task 1, in `test_cubes_view.gd` |
| Kit: non-manifold edges in some cubes (for example `water_tower_tank` `cell_2_2_10`), which matter once cubes are solids. Outcome (Task 5; ruled by nora-game-designer, the plan's author): the cubes are closed under Step 1's definition; the only real holes were the storage tank's, in `cell_0_3_6` and beside it in `cell_0_1_5`, `cell_0_1_6` and `cell_0_3_5`, and they are filled; edges in more than two triangles remain, counted per piece in `cubes-stage-2.md`, "Fragments retired"; strictly manifold cubes, every edge in exactly two triangles, are left open until something uses a cube's mesh as a solid (a mesh collision shape, a volume taken from the mesh, or a boolean cut) | Task 5 (open) |
| Kit: `steel_beam` normal residuals | Task 7, a close-up at the play test |
| Kit: the two-claim `_expect` lines; the `PLATE` comment; `bm_lathe` with a radius at or under 0 | Task 5 |
| District: `setup` assumes `piece_size == type.size` for cube types | Task 1: an assert |
| District: the collider check compares unions of AABBs only; the M1 check tests only `view != null` | Task 3, in `test_cubes_district.gd` |
| District: the fight bench's slowest frame from 26.4 to 35.0 ms | Task 1 (the lookup), measured again |
| District: the docstring line at `build_kit.py:71` is too long | Task 5 |
| Scale bench: no guard for `city_size < STREET + LOT`; `_box_of` duplicated in the test; `_chunk_count` recomputes | Task 6 |
| Scale bench: `scale_bench.gd` mixes building, phases and reporting (its size: `wc -l game/scripts/bench/scale_bench.gd`) | Task 6: the report moves to its own script when the new phases are added |
| `GroundGrid`: border tests cover +x only; no assert on `top_material`'s keys; `cell_at` needs the tree | not in this plan: part 3 |
| Record: the handoff's update paragraph; plan 1a's Task 6 Step 1 tick; the evidence omits the NVIDIA overlay | not in this plan: plan 1a's record. Task 6's evidence names its run conditions, overlays included |

## What this plan leaves for the chains plan

The chains plan was rewritten before this plan (issue #9) and lists what it
needs as B1 to B8 ("Assumptions on plan 1b"). Its Task 0 reconciles them with
this plan. What this plan provides for each:

- **B1. Per-cube damage:** `BuildingPiece.damage_cell(cell, amount, push)`
  and `FallingPiece.damage_cell(...)`, with `PieceView.health(cell)` and
  `PieceType.cube_max_health(cell)` (Tasks 1 and 4).
- **B2. Damage in a batch:** `Building.batch(action)`, across buildings, with
  one redraw, one split and one support pass for each piece at its end
  (Task 1).
- **B3. One identity across parts:** `origin_id` on `BuildingPiece` and
  `FallingPiece`, the type kept, and `Building.piece_split(piece, parts)`;
  `pieces_fell` as today (Tasks 2 and 4).
- **B4. Parts are pieces:** a standing part is a `BuildingPiece`, a falling or
  settled one a `FallingPiece` with `cubes` (Tasks 2 and 4).
- **B5. Standing cubes can be read:** `PieceView.standing_cells()` and
  `cube_transform(cell)`, under the holder's `global_transform` at any angle
  (Tasks 1 and 3).
- **B6. Crush and ram on cubes:** the crush in `FallingPiece._physics_process`
  and the ram reach cubes through `take_hit` (Task 4). `struck` is unchanged.
- **B7. Last cube gone:** `Building.piece_broken` for a standing piece or part,
  and `Building.part_broken(body)` for a falling one. `break_piece` destroys
  every cube under a push (Tasks 1 and 4).
- **B8. Retired:** `PieceType.fragments` and the fragment scattering are gone
  (Task 5). `health_per_cubic_metre` stays for the M1 bench's boxes only (D12),
  so B8 holds for every type with a cube model.

Left for the chains plan itself: the blast that damages every cube in a radius,
the reactions on piece types, fire, and chain links. This plan gives them the
batch and the identity, and nothing reactive.

## Not in this plan

- The ground as a target of the rules: shots, falls and parts resting on
  ground cubes. That is part 3, in the proving city. The district keeps its
  flat static ground, and `GroundGrid` stays where plan 1a put it, in the
  scale bench. For the proving city, positions of unturned pieces: thin
  pieces may sit centred on lines (Task 3's amendment of its grid check).
- Materials left by destroyed cubes, and pickup. That is part 5.
- Distant stand-ins and levels of detail (D13).
- Blasts, fire and reactions. That is the chains plan.

## Global Constraints

- **Engine and tools.** Godot 4.8 (`4.8.stable.official.6b1d9928d`), GDScript,
  Jolt, physics interpolation on; Blender 5.3 Python for the kit. Nothing paid
  or generated.
- **The cel look** of M2 part 1 stays. Cubes show only where things break: a
  hole shows the cut faces of the cubes around it.
- **One damage rule.** Every hit on a kit piece or part reaches its cubes
  through `CubeHits` and `HoleRule`, the robots' rule. No path takes whole
  health from a kit piece any more.
- **Deterministic rules.** Splits, part names, support and the batch's order
  do not depend on the order of nodes or dictionaries. The batch visits pieces
  by building, then by id. Fragments' scatter (`CubeFragment`) is visual and
  touches only the world, so its `randf` stays. Jolt's own motion is left as
  it is.
- **Frame target:** p95 under 16.7 ms at `--resolution 1600x900` on the
  development machine, rendered, not headless, in every M2 bench and in every
  phase of the scale bench. **Load target:** under 20 s to the scale bench's
  first frame. Task 6 measures both again.
- **Earlier work keeps working.** Every M1, M2 and cube structures suite and
  bench passes. A check that reads what this plan retires on a kit piece
  (whole health, `max_health`, fragments, `is_fragment`) is rewritten to the
  cube rule it stands for. Each rewrite is listed in the evidence with what it
  checked before and what it checks now, as the design asks ("The M2 part 1
  checks of fragments are replaced by checks of cubes, each change named in
  the stage's evidence"). Any other failing check points to a bug in the code,
  not in the check. The files that read them:
  `grep -rlE "is_fragment|fragment_parts|\.fragments\b|max_health|crack_amount|health_per_cubic" tests`.
- **Branch.** The plan, or each task, is a studio issue. Its branch is
  `<issue-number>-<slug>` from `concept/scrap-arena`, with
  `git config branch.<branch>.parent concept/scrap-arena`, in the
  implementer's own worktree (`studio/README.md`). Import the project once in
  the worktree: `godot --headless --path projects/scrap-arena/game --import`.
  The pull request goes to `concept/scrap-arena`, and the owner merges.
- **Commits** by exact path only: `git add -- <paths>`, then
  `git commit -- <paths>`. Never a plain `git commit`, and never
  `workspace/workspace.json`. Every new script's `.uid` file, made by the
  import, is committed with the script.
- **Paths** in the Files sections that start with `game/` or `art/` are
  relative to `projects/scrap-arena/`. Paths that start with `docs/` are
  relative to the repository root.
- **Commands** run from `projects/scrap-arena/game/`. `godot` stands for
  `<godot-4.8-console-exe>`, the Godot 4.8 console executable on the machine,
  and `blender` for `<blender-5.3-exe>`, the Blender 5.3 executable. A test
  runs as `godot --headless --path . -s res://tests/<test>.gd` and exits 0
  only when every check passes. **The whole suite**, at the end of every task
  (Git Bash):
  `for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > /dev/null || echo "FAIL $t"; done`
  It prints nothing when all pass. `tests/test_stage6.gd` is a known flake on
  the development machine (`cube-structures-1a-handoff.md`, "Checks"): count
  the suite green when that is its only FAIL, and say so in the evidence.
- **The M2 benches**, where a task asks for them, as plan 1a's Task 3 ran them:
  `godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies`,
  the same with `--bench-drive` in place of `--enemies`, and
  `godot --path . --resolution 1600x900 -- --bench-collapse`. Plan 1a's numbers
  to compare with are in `cubes-stage-1.md`, "The M2 benches against stage 7".
- **Tests follow the repository's pattern** (see
  `tests/test_m2_stage7_support.gd`): `extends SceneTree`, a deferred `_run`,
  `_expect(ok: bool, message: String)` printing `PASS`/`FAIL` lines and
  counting failures, a final `print("<name>: PASS")`, and `quit(0 or 1)`.
  Test pieces are built with `Building.add_piece` from kit types, or from
  copies of them (`duplicate()`) with `cube_health` set where a test needs
  exact losses.
- **Evidence** goes in `projects/scrap-arena/evidence/cubes-stage-2.md`, one
  section per task: date, machine, engine, source revision, commands and raw
  results. Native captures are made with the `gameplay-visual-review` skill
  and saved as `workspace/2026-12-25_scrap-arena/captures/cubes-stage-2-*.png`.
  Every task ends with a **Result** line under it in this plan and a commit.
- **Repository content in English**, with no volatile totals in prose.

## Review Focus

These conditions follow from the spec, but no test of a single rule would
catch them. Each has its test in the task named.

1. **A batch is one consequence.** Many cubes of one piece destroyed in a
   batch, among them the last cube joining two halves, give one redraw, one
   split and one support pass at the batch's end, with the same parts and
   names whatever order the cubes were hit in. Test in Task 2.
2. **A shot into a hole sees the hole.** After cubes go, a shot through the
   hole passes on and hits what is behind it, and its impact effect is the
   surface it really hit: the lookup is never stale. Test in Task 1.
3. **A turned piece digs where it is hit.** A piece turned a quarter, or by a
   free angle, loses the cube under the hit point in its own grid, not the
   cube of an unturned grid. Tests in Tasks 1 and 3.
4. **A part carries its look.** A part, standing or falling, keeps its wear
   pinned where its piece stood, its hidden cubes hidden and its colliders on
   the body it is on. Its mesh's box is its own cubes'. Tests in Tasks 2
   and 4.
5. **A piece freed while a batch holds it** (a restart in the middle of a
   collapse, a part freed by its building) is dropped without an error. Test
   in Task 2.
6. **Quarter-turned pieces stand and fall exactly as before.** Every M2 suite
   passes unchanged, apart from the rewrites the Global Constraints allow.
   Tested by the whole suite in every task, and by Task 3's contacts on the
   district.
7. **The M1 bench is untouched** (D12). Its house's pieces have no cubes, take
   whole health and break into rubble. Test in Task 1, and the M1 suites.

---

### Task 1: Damage per cube

A shot, a crush or a ram on a kit piece damages the cube it reaches, and the
damage left over goes on to the nearest standing cubes, as on robots. A
destroyed cube flies off as a fragment. A piece that loses its last cube
breaks. Pieces do not split yet (Task 2): a cut-through column stands until
then.

**Files:**
- Create: `game/scripts/robots/hole_rule.gd`
- Create: `game/scripts/structures/cube_hits.gd`
- Modify: `game/scripts/robots/robot_body.gd` (its hole constants and
  `_cubes_near` use `HoleRule`)
- Modify: `game/scripts/structures/piece_type.gd`
- Modify: `game/scripts/structures/piece_view.gd`
- Modify: `game/scripts/structures/building_piece.gd` (`setup`, `take_hit`,
  `crack_amount`, a new `damage_cell`)
- Modify: `game/scripts/structures/building.gd` (`batch`, `break_piece`, what
  runs when a piece's cubes change)
- Modify: `game/scripts/effects/impact_effects.gd` (`_lookup_of`)
- Modify: `game/scripts/ground/ground_grid.gd` (its chunk's lookup cleared
  when it is redrawn)
- Modify: `game/data/structures/*.tres` with a cube model: `health_per_cubic_metre`
  removed
- Modify: `game/tests/test_cubes_view.gd` (the review's gaps)
- Modify: the checks named by the Global Constraints' grep that read a kit
  piece's whole health or its fragments
- Test: `game/tests/test_cubes_damage.gd`

**Interfaces:**
- Consumes: plan 1a's `PieceView`, `PieceType.cell_center`; `CubeFragment.spawn`;
  `RobotBody.FRAGMENT_SPEED`.
- Produces:
  - `class_name HoleRule extends RefCounted`: `const PROBE := 0.05`,
    `const DEPTH_WEIGHT := 0.5`, `const REACH := 1.5`, and
    `static func distance(offset: Vector3, direction: Vector3, cell: float) -> float`,
    the weighted distance of a cube's centre at `offset` from the entry point,
    or `INF` for a cube behind the surface (along the shot by less than
    `-cell / 2`). `RobotBody.HIT_PROBE`, `DEPTH_WEIGHT` and `HOLE_REACH` become
    `HoleRule.PROBE`, `DEPTH_WEIGHT` and `REACH`, and `_cubes_near` calls
    `HoleRule.distance`. The robots' suites pass unchanged.
  - `PieceType`:
    - `const CUBE_HEALTH := {&"glass": 1.0, &"wood": 10.0, &"brick": 15.0, &"concrete": 25.0, &"steel": 40.0, &"asphalt": 20.0}`
      (asphalt is part 3's first value, for a kit surface of that name);
    - `@export var cube_health := 0.0`: when over zero, every cube's health;
    - `func cube_material(cell: Vector3i) -> StringName` (D1), made once per
      type from the cube meshes' surface areas;
    - `func cube_max_health(cell: Vector3i) -> float`;
    - `func built_health() -> float`, the sum over the cubes;
    - `static func cell_at(point: Vector3, piece_size: Vector3) -> Vector3i`,
      the cell holding a point of the piece's model space, which may lie
      outside the grid.
    - `health_per_cubic_metre` is documented as the M1 boxes' only (D12).
  - `PieceView`:
    - `func health(cell: Vector3i) -> float`, 0 for a cube gone. Health is
      kept only for damaged cubes, so memory grows with the damage, not with
      the city;
    - `func damage(cell: Vector3i, amount: float) -> float` takes health and
      returns how much it used. A cube left at zero stops standing, but the
      mesh is redrawn only by `refresh`;
    - `func hide_cells(cells: Array[Vector3i]) -> void` hides many cubes with
      one redraw. `hide_cell` calls it with one cell;
    - `func refresh() -> void` redraws the mesh once if any cube went since
      the last redraw. It sets the mesh's `custom_aabb` to the standing cubes'
      bounds and drops the mesh's hit lookup;
    - `func standing_cells() -> Array[Vector3i]`, in `cube_cells` order;
    - `func standing_bounds() -> AABB`, in the piece's model space;
    - `func health_share() -> float`, health left over `built_health()`;
    - `var redraws: int` and `var collider_rebuilds: int`, counters for tests;
    - `func surface_lookup() -> Array`, the lookup `ImpactEffects` casts
      against (`[TriangleMesh, surface ends, surface boxes]`), built from the
      shared arrays on the CPU without the hidden cubes, kept until the next
      redraw. The intact mesh's is built once per type. `ImpactEffects._lookup_of`
      takes it from a mesh's `&"surface_lookup_source"` meta, a `Callable` the
      view sets on every mesh it draws, before falling back to `get_faces`.
  - `class_name CubeHits extends RefCounted`:
    `static func take_hit(holder: Node3D, view: PieceView, damage: float, hit_position: Vector3, velocity: Vector3) -> Array[Vector3i]`.
    It finds the entry cube (`hit_position` moved `HoleRule.PROBE` along the
    shot, in the holder's space), deals damage to it, and deals what is left,
    cube by cube, to the standing cubes nearest by `HoleRule.distance`
    within `HoleRule.REACH`. Each destroyed cube flies off as a
    `CubeFragment` at its place, pushed along the shot at
    `RobotBody.FRAGMENT_SPEED`, its wear pinned where it was
    (`BuildingPiece.pin_wear` at `rest_frame * cube_transform(cell)`). It
    weighs its piece's mass over its cubes as built. It returns the cells
    destroyed.
  - `BuildingPiece`:
    - `func damage_cell(cell: Vector3i, amount: float, push := Vector3.ZERO) -> float`,
      returning the health it took (B1);
    - `take_hit` uses `CubeHits` for a piece with cubes, and keeps today's
      whole health for a piece without (D12);
    - `crack_amount()` reads `cubes.health_share()` for a piece with cubes (D3);
    - `setup` asserts `piece_size == type.size` for a type with a cube model.
  - `Building`:
    - `static func batch(action: Callable) -> void`. Inside it (nested calls
      join the outermost), pieces whose cubes change are only noted. At its
      end each noted piece, by building and then by `piece_id`, is refreshed
      once, its colliders rebuilt once, and then what follows runs. Outside a
      batch it runs at once, after each hit.
    - What follows a change, in this task: a piece with no standing cube
      breaks (`piece_broken`, then the support pass, as `break_piece` does
      today).
    - `break_piece(piece, push)` destroys every cube of a piece with cubes,
      throwing fragments as D14 says, then breaks it as above. A piece
      without cubes breaks into rubble as today.

- [x] **Step 1: Write the failing test** `tests/test_cubes_damage.gd`, in a
  bare world (a `Node3D` with a `StaticBody3D` floor, a 100 x 1 x 100 m box
  on `Layers.WORLD`, top at y = 0):

  ```gdscript
  # Every cube of every kit type has a material named in PieceType.CUBE_HEALTH,
  # and its max health is that value; a type with cube_health set gives every
  # cube that value instead.
  func _check_cube_health_comes_from_the_material() -> void

  # window_wall: every cube whose largest non-cut face is glass has health 1,
  # and one shot of 1 damage destroys it (D1).
  func _check_a_pane_breaks_at_any_hit() -> void

  # A brick_wall copy with cube_health 10, shot square in the middle with 25
  # damage: the entry cube goes, and what is left goes to its neighbours,
  # nearest by HoleRule.distance first. The cubes destroyed and the health
  # left match the robots' rule on the same numbers, computed in the test
  # from HoleRule.distance.
  func _check_a_shot_digs_a_robot_shaped_hole() -> void

  # A concrete_pillar copy (2 x 9 x 2 cubes) with cube_health 10, shot along
  # -z through a front cube's centre with 35 damage: the cube behind it goes
  # before the cubes beside it.
  func _check_leftover_goes_deeper_first() -> void

  # A brick_wall turned a quarter (yaw_quarters 1): a shot at a world point
  # destroys the cube whose cell, under the piece's basis, holds that point.
  func _check_a_turned_piece_digs_where_it_is_hit() -> void

  # Each destroyed cube makes one CubeFragment showing cube_mesh(cell) where
  # the cube was, moving along the shot; no FallingPiece is made.
  func _check_a_destroyed_cube_flies_off() -> void

  # CubeFragment.LIFETIME plus SHRINK_SECONDS later, none of those fragments
  # is left in the tree.
  func _check_fragments_do_not_stay() -> void

  # Destroying every cube of a brick_wall, one damage_cell at a time from its
  # last cell in cube_cells order back to its first (so what is left stays
  # joined and on the floor in later tasks too): piece_broken once, at the
  # last cube, and the piece is out of get_pieces().
  func _check_the_last_cube_breaks_the_piece() -> void

  # break_piece on a floor_slab (400 cubes) inside the bare world makes at
  # most CubeFragment.MAX_ALIVE fragments and breaks it once (D14).
  func _check_break_piece_destroys_every_cube() -> void

  # Inside Building.batch, 20 damage_cell calls that destroy 20 cubes of a
  # container redraw its mesh once and rebuild its colliders once
  # (PieceView.redraws and PieceView.collider_rebuilds, counters the view
  # keeps for tests).
  func _check_a_batch_redraws_once() -> void

  # After cubes go, the view's custom_aabb is the standing cubes' bounds.
  func _check_the_mesh_box_is_the_standing_cubes() -> void

  # A wall in front of a concrete_wall, both cube pieces: destroy a hole
  # through the front wall; a ray-cast shot through the hole hits the back
  # wall, and ImpactEffects._surface_index_at on the front wall's view at a
  # point in the hole returns -1 (Review Focus 2).
  func _check_a_shot_through_a_hole_hits_behind() -> void

  # A GroundGrid chunk's lookup, made before a remove_cell, is not the one
  # returned after it.
  func _check_a_ground_chunks_lookup_is_fresh() -> void

  # A brick_wall loses health in its cubes: crack_amount() is 0 above
  # CRACK_FROM of its built health and rises to 1 as it loses the rest, and
  # the view's crack uniform follows it (D3).
  func _check_cracks_follow_the_health_lost() -> void

  # No kit type sets health_per_cubic_metre (read from the .tres text), and
  # BuildingPiece.max_health plays no part for a piece with cubes.
  func _check_kit_pieces_have_no_whole_health() -> void

  # In the M1 arena (scenes/arena.tscn) the house's pieces have no cubes,
  # take whole health and break into rubble as before (Review Focus 7, D12).
  func _check_the_m1_house_keeps_whole_health() -> void
  ```

- [x] **Step 2: Run it to verify it fails:**
  `godot --headless --path . -s res://tests/test_cubes_damage.gd`.
  Expected: a parse error on `HoleRule`.
- [x] **Step 3: `HoleRule`**, and `RobotBody` on it. Run `test_stage2d.gd`,
  `test_m2_stage3b.gd` and `test_debug_hangar_loop.gd`: they pass unchanged.
- [x] **Step 4: `PieceType` and `PieceView`** with the interfaces above.
  `cube_mesh`'s doc comment says the mesh is shared and must not be modified.
  `Shared` asserts that every per-vertex array it merges has one entry per
  vertex, and names any `ARRAY_CUSTOM` array it drops. Extend
  `tests/test_cubes_view.gd` with the review's gaps: the box layout after a
  hide, the identity of the main surface, and its two duplicated loops made
  one.
- [x] **Step 5: `CubeHits`, `BuildingPiece` and `Building.batch`.**
  `ImpactEffects._lookup_of` and the ground chunk's redraw as above.
- [x] **Step 6: Remove `health_per_cubic_metre`** from every `.tres` that has
  a `cube_model`. Leave `pillar.tres`, `floor.tres` and `wall.tres` as they
  are.
- [x] **Step 7: Run the test** (`cubes damage: PASS`), then the whole suite.
  From this task on, a kit piece breaks into its cubes and never into its
  pre-cut fragments, so the checks that read a kit piece's whole health or
  its fragments fail here. Rewrite each to the cube rule it stands for, and
  list each in the evidence with what it checked before and what it checks
  now. Known ones: in `test_m2_stage4.gd`, `_check_cracks` (it shoots by
  `max_health`), `_check_fragments`, `_check_small_debris_never_blocks`,
  `_check_a_framed_wall_falls_out` and `_check_a_jammed_fragment_comes_to_rest`;
  in `test_m2_stage7_support.gd`,
  `_check_a_fragment_riding_a_tank_does_not_crush_it`. For example, "a framed
  wall falls out" becomes: a wall cut through along its bottom row in its
  frame (after Task 2, which splits it; until then the check breaks the wall
  and expects no fragment) falls and settles below where it stood. The grep
  of the Global Constraints lists the files to read.
- [x] **Step 8: Run the M2 benches.** Record them against plan 1a's numbers,
  with the fight bench's slowest frame (26.4 and 35.0 ms in plan 1a's runs)
  beside the new one.
- [x] **Step 9: Captures.** A brick wall, a concrete pillar and a window wall
  in the district, each shot until it has a hole, close up at 1600 x 900:
  `cubes-stage-2-hole-<piece>.png`. The hole shows the cut faces round it, in
  the cel bands, with outlines on its edge.
- [x] **Step 10: Evidence and commit.** Section "Damage per cube" of
  `evidence/cubes-stage-2.md`; Result line; commit
  "Damage Scrap Arena pieces cube by cube (cube structures 1b, task 1)".

**Result:** done on 2026-12-29 on branch `31-damage-per-cube`. A kit piece
is damaged cube by cube by the robots' hole rule (`HoleRule`, shared), each
cube with the health of its material; a destroyed cube flies off as a
`CubeFragment` and a piece breaks at its last cube; `Building.batch` redraws
each damaged piece once. `test_cubes_damage.gd` passes, and the whole suite
after the checks that read a kit piece's whole health or its fragments were
rewritten to the cube rule (each listed in the evidence). M2 bench p95:
fight 4.571 and driven fight 5.055 ms, under plan 1a's two runs; collapse
3.650 to 4.065 ms over eight runs, against plan 1a's 3.972 and 4.053, so
some runs under and some over. The fight's slowest frame 11.0 ms against
26.4 and 35.0. The collapse's break frame was 38.5 to 44.4 ms (plan 1a 26.1
and 29.5), and one of those eight runs had a 6.1 s frame 7 s after the
break. Fix round 1 added a fragment budget shared across a physics frame
(D14a, the amendment of D14) and breaks the bench's ground floor in
one batch: break frame 19.4 to 21.8 ms after it, against 38.9 to 41.1 ms
for the code before it run in turn on the same machine state. Evidence:
"Damage per cube" in `evidence/cubes-stage-2.md`, with the three hole
captures.

---

### Task 2: A piece that comes apart splits

A piece splits into the face-connected groups of its standing cubes. Each group
beyond the first becomes a part: a piece of the same type holding only its own
cubes. Parts stand or fall by today's support graph, read on their boxes, until
Task 3 reads it on cubes.

**Files:**
- Modify: `game/scripts/structures/piece_view.gd` (`groups`, `split_off`, a
  view made for a part)
- Modify: `game/scripts/structures/building_piece.gd` (`origin_id`, `box`,
  `mass`)
- Modify: `game/scripts/structures/building.gd` (the split at a change's end,
  `piece_split`)
- Test: `game/tests/test_cubes_split.gd`

**Interfaces:**
- Consumes: Task 1's `PieceView`, `CubeHits`, `Building.batch`.
- Produces:
  - `PieceView`:
    - `func groups() -> Array[Array]`, the face-connected groups (six
      neighbours) of the standing cells, each in `cube_cells` order, the
      groups in the order of their first cells;
    - `func split_off(cells: Array[Vector3i], parent: Node3D) -> PieceView`,
      a new view under `parent` that holds those cells with their health. This
      view stops holding them. Neither is redrawn until `refresh`. The new view
      uses its type's `Shared`, so no type is read back from the GPU again.
  - `BuildingPiece`:
    - `var origin_id: int`, the `piece_id` of the piece as built, shared by
      every part it splits into (B3);
    - `box()`: for a piece with cubes, the world box of its standing cubes
      under its transform. For an intact kit piece this is its type's box,
      except the light pole, whose cubes stop 0.5 m short of its box
      (`cubes-stage-1.md`, "Known difference");
    - `mass()`: D6.
  - `Building`:
    - `signal piece_split(piece: BuildingPiece, parts: Array[BuildingPiece])`;
    - `const CRUMBLE_CUBES := 2` (D5);
    - what follows a change, now: a piece with more than one group keeps the
      first (D4); each other group of more than `CRUMBLE_CUBES` cubes becomes a
      part, added to the building and its support graph with the piece's type,
      transform, rest frame, `origin_id` and the next name (D4); each smaller
      group is destroyed as fragments. The support graph takes the piece's new
      box and each part's box, as `SupportGraph.add` does today. Then
      `piece_split`, then the support pass.

- [x] **Step 1: Write the failing test** `tests/test_cubes_split.gd`:

  ```gdscript
  # A brick_wall with a hole shot through its middle (cubes destroyed by
  # damage_cell, the wall's edges left whole) stays one piece: no piece_split.
  func _check_a_hole_leaves_one_part() -> void

  # A concrete_pillar 4.5 m high on the floor, a floor_slab copy resting on it
  # centred (cube_health high, so the crush destroys nothing): destroy every
  # cube of its fifth layer of cells (y index 4) in one batch. One piece_split
  # with one part; the pillar keeps cells below the cut, the part holds those
  # above, and both have the pillar's type and origin_id.
  func _check_a_cut_column_becomes_two_parts() -> void

  # Same staging: the part above the cut and the slab fall (pieces_fell), and
  # the pillar's lower part stands.
  func _check_the_upper_part_falls_with_what_it_holds() -> void

  # A brick_wall (8 x 9 x 1 cells) with the cells (i, i, 0) destroyed, from a
  # bottom corner up to the opposite side: the cells left on either side meet
  # only at edges, so it splits into the two sides.
  func _check_a_diagonal_cut_splits() -> void

  # Every part's name is <origin name>Part<n>, n from 1 in the order of the
  # groups' first cells, and the same cuts in another order of damage_cell
  # calls, inside one batch, give the same parts with the same names and cells
  # (Review Focus 1).
  func _check_every_part_keeps_the_type_and_the_origin() -> void

  # A light_pole cut leaving its top cube alone above the cut: that group of
  # one cube crumbles into a fragment and no part is made (D5).
  func _check_crumbs_crumble() -> void

  # Splitting adds no entry to PieceView's shared data by type, and a part's
  # mesh is drawn from its type's shared arrays.
  func _check_parts_share_the_types_mesh_data() -> void

  # A part's mass is its share of the piece's (D6); an intact piece's mass()
  # is what it was before this plan.
  func _check_a_part_weighs_its_share() -> void

  # A part keeps its wear pinned at the piece's rest frame and its hidden
  # cubes hidden, and its mesh's custom_aabb is its own cubes' (Review Focus 4).
  func _check_a_part_carries_its_look() -> void

  # A building freed by a restart while a batch holds one of its pieces: the
  # batch ends with no error and no part made (Review Focus 5).
  func _check_a_freed_piece_in_a_batch() -> void

  # D11, per weapon: in the bare world, each of concrete_pillar,
  # water_tower_leg, catwalk_leg and steel_column stands on the floor with a
  # slab on top. For each weapon type in data/modules/ that fires (today
  # vehicle_gun and heavy_cannon), a ProjectileSystem fires that type's
  # damage at its fire_interval, both read from its .tres, at the column's
  # middle until it splits. Then the vehicle's ram blow at its top speed
  # (RamRule.damage with the vehicle design's mass at 14 m/s), dealt through
  # take_hit at the column's face every RamRule.COOLDOWN, until it splits.
  # Prints, per weapon and column, the shots or blows and the seconds, beside
  # D11's lower bound and target band; expects each column to split within
  # 10 s or 10 shots or blows. A weapon given data later joins the list.
  func _check_each_weapon_cuts_a_column() -> void
  ```

- [x] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `origin_id`, or FAIL on the missing split.
- [x] **Step 3: Implement** the interfaces above.
- [x] **Step 4: Run the test** (`cubes split: PASS`), then the whole suite.
- [x] **Step 5: Captures.** In the district, the workshop's front pillar cut
  through by focused fire, at the frame it splits and once what it held has
  settled: `cubes-stage-2-cut-pillar-*.png`.
- [x] **Step 6: Evidence and commit.** Section "Pieces split", with the cut
  times of `_check_each_weapon_cuts_a_column` in a table per weapon and
  column, beside D11's lower bounds and target bands; Result line; commit
  "Split Scrap Arena pieces whose cubes come apart (cube structures 1b, task 2)".

**Result:** done on 2026-12-29 on branch `31-cube-splits`. At a batch's end a
changed piece splits into the face-connected groups of its standing cubes:
the first keeps the piece, each later group of more than `CRUMBLE_CUBES`
cubes becomes a part of the same type and origin (`<origin name>Part<n>`),
each smaller one crumbles into fragments, then `piece_split` and the support
pass on today's box graph. `test_cubes_split.gd` passes, and the whole
suite. The stage-4 framed wall and workshop checks are restored to a wall
and a ground floor cut along their bottom row (evidence, "Pieces split").
Cut times: the concrete pillar, the water tower leg and the steel column at
D11's lower bounds for both guns and the ram; the vehicle gun cuts the
concrete pillar in 1.80 s, under its band; the catwalk leg takes 5 cannon
shots, 20 gun shots and 7 blows. Captures `cubes-stage-2-cut-pillar-*.png`.

---

### Task 3: Parts stand or fall, read on cubes

A piece's support is read on its cubes, by geometry: the footprint of its
bottom cubes against the top cubes of what lies below, and against the ground.
This lets a part stand on a few cubes, lets pieces turn by any angle and lie
sloped, and lets the ground lie at several heights. Quarter-turned pieces stand
and fall exactly as before.

**Files:**
- Create: `game/scripts/structures/cube_contacts.gd`
- Modify: `game/scripts/structures/support_graph.gd`
- Modify: `game/scripts/structures/building.gd` (`add_piece`, `build_from`,
  the support pass after a change)
- Modify: `game/scripts/structures/building_piece.gd` (`setup` takes a turn)
- Modify: `game/scripts/levels/district_level.gd` (the containers onto the
  grid)
- Modify: `game/tests/test_cubes_district.gd` (the review's two gaps)
- Create: `game/tests/fixtures/district_support.json`
- Test: `game/tests/test_cubes_support.gd`

**Interfaces:**
- Consumes: Task 2's parts, `PieceView.standing_cells`, `cube_transform`.
- Produces:
  - `class_name CubeContacts extends RefCounted`:
    - `static func between(top: BuildingPiece, below: BuildingPiece) -> Array`,
      the contacts where a cube of `top` rests on a cube of `below`, as
      `[top_cell, below_cell, points: PackedVector2Array]`, the points being
      the corners of the contact in world x and z. Two cubes are in contact
      where the lowest face of the upper one lies on the highest face of the
      lower one, within `SupportGraph.EPSILON`, and they overlap in plan view.
      A tilted face meeting an edge gives the points of that edge. The method
      (for example clipping the two faces' polygons in plan view) is left to
      the implementer.
    - `static func ground_cells(piece: BuildingPiece) -> Array[Vector3i]`:
      the cells whose lowest face lies on the level's static ground (a static
      body on `Layers.WORLD` that is not a `BuildingPiece`), within
      `EPSILON`, found by a physics query under each bottom cube. If the query
      needs a physics frame after the build, the building finds them in its
      first physics frame, before anything can hit it.
    - A piece without cubes (D12) counts as one cube, cell `Vector3i.ZERO`,
      its box, so the M1 house's support is read the same way.
  - `SupportGraph`, still pure logic, without physics:
    - `func add(id: int, ground_cells: Array[Vector3i], centre: Vector2) -> void`;
    - `func add_contacts(top_id: int, below_id: int, contacts: Array) -> void`;
    - `func drop_cells(id: int, cells: Array[Vector3i]) -> void`: those cells'
      contacts, from above and below, and their ground, are gone;
    - `func split(id: int, part_id: int, cells: Array[Vector3i]) -> void`: the
      contacts and ground of those cells move to the part;
    - `func set_centre(id: int, centre: Vector2) -> void`, the centre of mass
      in plan view (D7);
    - `settle()`, `rests_on(id)` and `on_ground(id)` as today. A piece stands
      when it keeps a ground cell, or when its centre lies inside the convex
      hull of the points of its contacts with standing pieces, further than
      `EPSILON` from the hull's edge. The order is lowest first, as today,
      by each piece's lowest standing cube.
  - `Building`:
    - `add_piece(type, piece_name, center, piece_size, yaw_quarters := 0, turn := Basis.IDENTITY)`.
      The piece's basis is `turn` times its quarter turns. `build_from` reads
      an optional `"turn"` from each placement. Contacts with the pieces
      already built whose boxes touch the new one, both ways, and its ground
      cells, are found once here (D8).
    - The support pass after a change drops the destroyed cells and moves the
      split cells as above, then settles.

- [x] **Step 0: Record the district's support as it is.** Before any change
  in this task, a scratch script writes every district piece's name,
  `rests_on` and `on_ground` to `tests/fixtures/district_support.json`, which
  is committed with this task's test.
- [x] **Step 1: Write the failing test** `tests/test_cubes_support.gd`, in a
  bare world:

  ```gdscript
  # A concrete_pillar on the floor has ground cells; one lifted 1 m on a
  # static box 1 m high has them too (the box's top is ground).
  func _check_a_part_on_the_ground_stands() -> void

  # A floor_slab copy (10 x 0.5 x 10, cube_health high) on four
  # concrete_pillar at (+-3, +-3) from its centre, 2 m in from its edges.
  # Destroy the slab's 2 x 2 cubes over the pillar at (+3, +3): an inner hole,
  # the slab still one part, its box unchanged. It no longer rests on that
  # pillar (rests_on), and stands on the other three. Destroy those over
  # (-3, -3): it stands on the two at opposite corners. Destroy those over
  # (+3, -3): it falls. The box graph of plan 1a would have kept all four
  # contacts.
  func _check_contacts_are_read_on_cubes() -> void

  # A floor_slab copy on one concrete_pillar under its middle stands. Destroy
  # its cubes whose centres lie at x > 0.5, except those along its +x edge and
  # its +z edge, which keep the part's box as it was and stay joined to it:
  # it falls, since its centre of mass lies over x < 0, off the pillar, while
  # its box's centre is still over it (D7).
  func _check_the_centre_of_mass_is_the_parts() -> void

  # A brick_wall turned 30 degrees about the vertical (turn) on the floor
  # stands; a floor_slab turned 30 degrees on four pillars turned with it
  # stands; take two pillars of one side away and it falls. A shot at the
  # turned wall destroys the cube under the hit point (Review Focus 3).
  func _check_a_piece_turned_by_a_free_angle() -> void

  # A floor_slab copy tilted (turn about x) so one end rests on a
  # concrete_pillar standing on the floor and the other on a concrete_pillar
  # standing on a static block 2 m high: it stands, on supports at two
  # heights. Cut the higher pillar through and the slab falls.
  func _check_a_sloped_piece_on_two_supports() -> void

  # The same tilted slab: physics rays straight down onto its top, at points
  # along its slope, hit within 0.02 m of the plane of its top face: it
  # collides as a slope, not as stairs.
  func _check_a_sloped_piece_collides_as_its_shape() -> void

  # Two pillars, one on the floor and one on a static box 2 m high, each with
  # a slab: both stand, each on its own ground.
  func _check_ground_at_several_heights() -> void

  # In the district, every piece's box has corners on the 0.5 m grid in x and
  # z, the containers included.
  func _check_the_district_lies_on_the_grid() -> void

  # In the district, every piece's rests_on and on_ground, read on cubes, are
  # those recorded from plan 1a's box graph in Step 0 (Review Focus 6).
  func _check_the_district_stands_as_before() -> void
  ```

  - **Amendment of 2026-12-29 (Step 7, nora-game-designer's decision): the
    grid check.** The design named only the containers as off the grid, and
    Step 5 moves only them, so the check as written ("every piece's box")
    could not pass. The workshop's and the annex's walls, the roof beams,
    the fence panels, the barriers and the light poles are 0.5 m thick and
    centred on whole-metre lines, 0.25 m off the grid by design. A piece's
    cubes live in its own grid and support is read by geometry, so they stay
    where they are. `_check_the_district_lies_on_the_grid` asserts instead
    that every container, told by its type, has its box's corners on the
    grid in x and z. The rule for every other piece is per axis: its box may
    be off the grid by exactly 0.25 m (within 1e-3) in x, in z, or in both,
    only on an axis on which the box is 0.5 m thick. The light poles, posts
    0.5 m thick on both axes, are off in both and stay where they are. The
    check prints the pieces off the grid as counts by type and axis, and
    names no piece.

- [x] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `CubeContacts`.
- [x] **Step 3: `CubeContacts` and `SupportGraph`** with the interfaces above.
- [x] **Step 4: `Building` and `BuildingPiece`.** The free turn and the
  contacts at build.
- [x] **Step 5: The containers onto the grid.** Move each container placement
  in `district_level.gd` by 0.25 m on each axis where its box's edges lie off
  the 0.5 m grid, on the side that keeps the district's clearance checks
  passing (`test_m2_stage4.gd`'s `_check_the_district_is_built_from_the_kit`
  and `_check_spawns_stay_clear_after_the_workshop_falls`). Name each move in
  the evidence.
- [x] **Step 6: `test_cubes_district.gd`.** The collider check compares each
  piece's boxes one by one with its cubes, not only their unions; the M1 check
  asserts the house pieces' collider sizes, not only `view != null`.
- [x] **Step 7: Run the test** (`cubes support: PASS`), then the whole suite.
  The M2 collapses (`test_m2_stage3.gd`, `test_m2_stage4.gd`,
  `test_m2_stage7_support.gd`, `test_stage3.gd`) pass unchanged.
- [x] **Step 8: Run `--bench-collapse`** and record it against plan 1a's
  (p95 3.972 and 4.053 ms, all settled in 5.70 s, 170 falling at most).
- [x] **Step 9: Evidence and commit.** Section "Parts stand or fall"; Result
  line; commit
  "Read the Scrap Arena support rule on cubes, at any angle (cube structures 1b, task 3)".

**Result:** done on 2026-12-29 on branch `31-cube-support`. Support is read
on cubes by geometry (`CubeContacts`): a piece's exposed lowest faces against
the highest faces below, and rays down to the ground. A part stands on its
ground cells, or with its centre of mass inside the hull of its contacts.
Pieces take a free turn (`BuildingPiece.turn`). `test_cubes_support.gd`
passes: a slab on two opposite pillars stands; a slab whose centre of mass
leaves its one pillar falls; turned and tilted pieces stand and fall; there
is ground at two heights. The district's pieces each rest on what plan 1a's
box graph recorded in Step 0, and its containers are on the grid (Step 5,
each move in the evidence). The grid check follows the amendment above,
nora-game-designer's decision. The whole suite passes, the M2 collapses
unchanged. `--bench-collapse`, three rendered runs: p95 3.862, 4.498 and
3.833 ms, against plan 1a's 3.972 and 4.053, so one run over; all settled in
4.08 s (plan 1a 5.70 s), 30 falling at most (plan 1a 170). Fix round 1
(task review): `face_contact` tests the EPSILON width on the plan-view
overlap, before the gap clip, so an edge contact is kept at any angle
between the faces, up to where a face is itself under EPSILON across in
plan view (88.85 degrees for a 0.5 m cell face); covered by
`_check_steep_faces_meet_on_an_edge` and
`_check_a_slab_on_ridges_tilted_the_other_way`.

---

### Task 4: Parts that fall keep their cubes

A part that falls is a `FallingPiece` that keeps its cubes and their health.
Shots dig it, it can split again, standing or settled, and its crush reaches
the cubes it strikes. A ram reaches the cubes at the contact, and light props
are still knocked over whole.

**Files:**
- Modify: `game/scripts/structures/falling_piece.gd` (`cubes`, `origin_id`,
  `take_hit`, `damage_cell`, a split, `wake`, the crush's targets)
- Modify: `game/scripts/structures/building.gd` (`_fall`, `part_broken`, the
  split of a falling part)
- Modify: `game/scripts/player_robot.gd` (`_ram`, only if the blow needs the
  cube at the contact passed on)
- Test: `game/tests/test_cubes_falling.gd`

**Interfaces:**
- Consumes: Tasks 1 to 3.
- Produces:
  - `FallingPiece`:
    - `var cubes: PieceView` (null for the M1 boxes) and
      `var origin_id: int`, taken over by `replace`;
    - `func take_hit(damage, hit_position, velocity)` through `CubeHits`;
      `func damage_cell(cell, amount, push := Vector3.ZERO) -> float` (B1);
    - after a change, through its building: no standing cube frees the body
      and emits `Building.part_broken(body)`; more than one group makes a
      new `FallingPiece` for each group after the first (D4, D5), at the same
      transform, each moving as its cubes' centre did (the body's linear
      velocity plus its spin crossed with the offset), with its share of mass
      (D6), and `pieces_fell` with the new bodies;
    - `func wake() -> void` undoes `settle`, for a settled part that splits
      (D10);
    - `extent` is the longest side of its standing cubes' bounds;
    - the crush damages `BuildingPiece`s and `RobotBody`s only (D9).
  - `Building.part_broken(body: FallingPiece)` (B7).

- [x] **Step 1: Write the failing test** `tests/test_cubes_falling.gd`, in a
  bare world:

  ```gdscript
  # A pillar's upper part falling (Task 2's staging) is a FallingPiece with
  # cubes, the same standing cells, health and origin_id as the part had.
  func _check_a_falling_part_keeps_its_cubes() -> void

  # Once settled, a shot at it destroys the cube it reaches, through take_hit.
  func _check_shots_dig_a_fallen_part() -> void

  # A settled floor_slab part lying across two static blocks 3 m apart, shot
  # through across its width in its middle: it splits, both parts wake and
  # fall between the blocks, and settle again (D10).
  func _check_a_fallen_part_splits_again() -> void

  # A slab falling from 4 m onto a brick_wall copy (cube_health 15) destroys
  # cubes at the wall's top where it struck and none at its foot; the slab
  # loses none (D9).
  func _check_a_crush_digs_at_the_contact() -> void

  # The vehicle (data/robots/vehicle.tres) rams a concrete_wall at 12 m/s:
  # the wall loses cubes at the contact and nowhere else; a light pole rammed
  # the same way is knocked over whole with every cube (staged as
  # test_m2_stage6.gd stages its ram checks).
  func _check_a_ram_digs_at_the_contact() -> void

  # A falling part that loses its last cube emits part_broken once and is
  # freed without an error.
  func _check_the_last_cube_of_a_falling_part() -> void

  # A falling part keeps its wear pinned and its colliders on its body after
  # replace and after a split (Review Focus 4).
  func _check_a_falling_part_carries_its_look() -> void
  ```

- [x] **Step 2: Run it to verify it fails.** Expected: FAIL on
  `FallingPiece.cubes` being null, or a parse error.
- [x] **Step 3: Implement** the interfaces above.
- [x] **Step 4: Run the test** (`cubes falling: PASS`), then the whole suite.
- [x] **Step 5: Run the M2 benches** and record them against plan 1a's and
  Task 1's.
- [x] **Step 6: Captures.** The workshop brought down by cutting its ground
  pillars with the vehicle gun, at gameplay speed, three frames from the cut
  to the settling: `cubes-stage-2-workshop-*.png`.
- [x] **Step 7: Evidence and commit.** Section "Parts that fall"; Result line;
  commit "Keep the cubes of falling Scrap Arena parts (cube structures 1b, task 4)".

**Result:** done on 2026-12-29 on branch `31-falling-cubes`. A falling piece
keeps its `PieceView` (`FallingPiece.cubes`), its health, `origin_id`,
building and rest frame. Shots dig it falling or settled through `CubeHits`,
in the same batch and D14a budget; at the batch's end its building frees it
with no cube left (`part_broken`) or splits it (D4, D5): each new part at its
transform, moving as its cubes' centre did, weighing its share (D6), reported
in `pieces_fell`, and a settled one wakes (D10). The crush reaches
`BuildingPiece`s and `RobotBody`s only (D9); the ram reaches a settled
part's cubes at the contact too (`PlayerRobot._ram`, fix round 1).
`test_cubes_falling.gd` passes its seven checks (nine lines, all of which must run); the whole suite passes with
no M2 check rewritten. Benches, rendered, one run each and three of the
collapse: fight p95 4.860, driven fight 5.377 (Task 1 4.571 and 5.055; plan
1a 5.626/5.461 and 6.142/6.463), collapse 3.617, 3.548 and 3.561 (plan 1a
4.053 and 3.972). Cutting the workshop's two front ground pillars of bay 0
with the vehicle gun brings bay 0 down onto the cut pillars' upper parts,
which stand on their stubs: the floor ends 0.23 m lower, tilted 3.3 degrees,
not on the ground. Beyond the Files list: `building_piece.gd`
(`built_mass`, `share_of`, `crack_of`, no hit once queued for deletion),
`cube_hits.gd` (a falling holder) and `dev_run_options.gd` (the captures'
scenarios).

---

### Task 5: Fragments retired, the kit's cubes closed

Nothing breaks into pre-cut fragments any more, so the fragment pass, its
files and the code that scattered them go. The cubes become what every hole
shows, so each cube is checked closed and fixed where it is not.

**Files:**
- Modify: `art/kit/build_kit.py` (the fragment pass and what only it uses
  removed; the cubes closed; the review's findings)
- Delete: `game/data/models/kit/*_fragments.glb` and their `.import` files
- Modify: `game/scripts/structures/piece_type.gd` (`fragments`,
  `fragment_parts` removed)
- Modify: `game/scripts/structures/building.gd` (`_scatter_fragments`, and
  `_hemming`, `_fall_way`, `_has_room_beside`, `FRAGMENT_SPREAD`,
  `FRAGMENT_TOPPLE`, `ON_MIDDLE`, `_built_box` where nothing else uses them)
- Modify: `game/scripts/structures/falling_piece.gd` (`spawn_fragment`,
  `is_fragment` and the `FRAGMENTS` layer's rules, where nothing else uses
  them)
- Modify: `game/data/structures/*.tres` (`fragments` removed)
- Test: `game/tests/test_cubes_kit.gd`

**Interfaces:**
- Consumes: Tasks 1 to 4. Nothing breaks into fragments once Task 1 is in,
  so this task removes code nothing calls.
- Produces: no new interface. `PieceType.fragments`, `fragment_parts`,
  `FallingPiece.spawn_fragment` and `hull_of`'s use for fragments are gone.

- [x] **Step 1: Write the failing checks** in `tests/test_cubes_kit.gd`:

  ```gdscript
  # No .tres of data/structures names fragments, and no *_fragments.glb is
  # left in data/models/kit.
  func _check_no_kit_type_has_fragments() -> void

  # Every cube mesh of every kit type is closed: with its vertices welded
  # within 0.1 mm, every stretch of every triangle edge is covered by an
  # edge of another triangle of the cube (an edge split on one side by a
  # T-junction counts as covered). Prints the open stretches per piece.
  func _check_every_cube_is_closed() -> void
  ```

  Split the file's two-claim `_expect` lines into one claim each.
- [x] **Step 2: Run it to verify it fails.** Expected: FAIL on both, with
  `water_tower_tank` `cell_2_2_10` among the open cubes.
- [x] **Step 3: `build_kit.py`.** Remove the fragment pass and what only it
  uses. Close the cubes the check finds open (for example by welding and
  splitting edges at T-junctions after the cut), without moving any face.
  Fix the review's findings: the `PLATE` comment (the storage tank keeps its
  own literal), `bm_lathe` refusing a radius at or under 0 except where it
  means a point on the axis, the long docstring line at `build_kit.py:71`,
  `Cutter.cut`'s loop shadowing `material`, and `Island.add_to` naming the
  faces it skips.
- [x] **Step 4: Run the kit build**,
  `blender -b --factory-startup -P ../art/kit/build_kit.py` (6 to 8 min for the
  cube pass in plan 1a), then `godot --headless --path . --import`. Delete the
  fragments' files and remove `fragments` from the `.tres` files.
- [x] **Step 5: Remove the game's fragment code** as listed under Files.
- [x] **Step 6: Run the test** (`cubes kit: PASS`), then the whole suite. The
  checks that read fragments were rewritten in Task 1, so a suite that fails
  here still reads code this task removed: rewrite it the same way, and list
  it in the evidence.
- [x] **Step 7: Captures.** Close-ups of holes in the storage tank, the water
  tower's tank and a container, where cubes meet: `cubes-stage-2-closed-*.png`.
  No slit or speck of sky shows through a cube's edge.
- [x] **Step 8: Evidence and commit.** Section "Fragments retired", with the
  open stretches before and after per piece and the files removed; Result
  line; commit
  "Retire the Scrap Arena kit's pre-cut fragments and close its cubes (cube structures 1b, task 5)".

**Result:** done on 2026-12-29 on branch `31-cubes-closed`. The kit build
cuts no fragments; every `*_fragments.glb`, its `.import` and the types'
`fragments` are gone, with `PieceType.fragments`/`fragment_parts`,
`Building._scatter_fragments` and the fall-way code only it used,
`FallingPiece.spawn_fragment`/`is_fragment`/`hull_of`, the fragment rest
rule and `Layers.FRAGMENTS`. The build closes each cube (`close_holes`:
holes filled, no face moved): only the storage tank had any, its manhole's
`cell_0_3_6` and three smaller beside it. `water_tower_tank` `cell_2_2_10`
was closed, not open as expected (two edges in four triangles each). The
closure check welds at 0.1 mm and takes edges along one another, and open
stretches, at 0.15 mm (`GAP`, fix round 1; 0.3 mm before), as the cut's
0.1 mm margin reads as holes at 0.1 mm. Edges in more than two triangles
remain; strict manifoldness is left open (nora-game-designer, Known costs). `test_cubes_kit.gd` passes with a count guard; the whole suite
passes, with the M2 checks that read fragments rewritten to cubes and the
stage 7 rider made a knocked-over M1 box. Kit build 9 min 41 s (cubes
579.4 s); only `storage_tank_cubes.glb` changed. Captures of holes in the
storage tank, the water tower's tank and a container show no slit or sky
along a cube's edge. Evidence: `cubes-stage-2.md`, "Fragments retired".

---

### Task 6: The scale bench on the rules, and the gate

The scale bench measures the city again with the rules running: a collapse by
cutting, a dig through the rules, and bursts of many cubes from one piece. This
is the gate of this plan.

**Files:**
- Modify: `game/scripts/bench/scale_bench.gd`
- Modify: `game/scripts/dev_run_options.gd` (`--log-slow-frames` for
  `--bench-collapse`)
- Modify: `game/tests/test_scale_bench.gd`
- Modify: `game/project.godot` (Jolt's limits, only if a run reports them)
- Create: `workspace/2026-12-25_scrap-arena/captures/cubes-stage-2-scale-*.png`

**Interfaces:**
- Consumes: Tasks 1 to 5.
- Produces, in `ScaleBench`:
  - `collapse`: at its first frame, every piece of the tower's ground storey
    loses its middle layer of cubes, all in one `Building.batch`, in place of
    `break_piece`. What is above falls as parts;
    - **Amendment of 2026-12-29 (fix round 1, nora-game-designer's
      decision): the cut.** The text above, "loses its middle layer of
      cubes", left each piece's lower half standing on the ground: the
      grounded stubs held the tower up, it dropped 0.52 m (one layer of
      cubes) and stood whole, so the phase measured a settle, not a
      collapse. At the first frame each piece of the tower's ground storey
      now loses its middle layer and every layer below it, all in one
      `Building.batch`, by `damage_cell(cell, INF)`. The middle layer is
      computed on each piece; a piece one layer high loses every cube. What
      stays above falls as parts with their `origin_id`, and the tower falls
      into its lot. Step 1's test adds two checks after `collapse`: "no
      cube at the middle layer or below" (no ground-storey piece of the
      tower, standing or falling, has a cube standing at its middle layer or
      below) and "no piece of the tower stands on the ground". The literal
      cut's runs stay in
      the evidence as "settle", outside the gate;
  - `dig`: each piece cube is taken by `damage_cell(cell, INF)`, so splits and
    the support pass run;
  - `burst`, a new phase after `dig`: every `BURST_INTERVAL = 0.5` s, a piece
    within 40 m of the camera, chosen by the bench's generator seeded with
    `SEED`, loses `BURST_CUBES = 20` cubes in one batch,
    the hide burst of plan 1a's evidence. Its line reports the bursts' mean
    and slowest time in µs;
  - the report adds, per phase, the peak count of falling parts and the
    slowest frame's index;
  - `-- --log-slow-frames` logs every frame over `SLOW_FRAME_MS = 25.0`, with
    its index, its time into the phase, `Performance.TIME_PROCESS`,
    `TIME_PHYSICS_PROCESS`, the physics steps of that frame, the viewport's
    CPU and GPU render times and the pipeline compilation counters (the
    evidence's own proposal, for frames over 100 ms). The threshold is 25 ms,
    not 100, so the single slow frames of pip's play test (issue #19) are
    caught too. The same option logs `--bench-collapse`'s frames the same
    way;
  - a guard that `city_size` is at least `STREET + LOT`; the chunk count is
    asked of the ground, not recomputed; the test's `_box_of` uses the
    bench's.

- [x] **Step 1: Extend the test.** `test_scale_bench.gd`, with
  `city_size = 120.0`: after `collapse`, the tower has parts whose
  `origin_id` is that of a ground-storey piece; after `dig`, some piece has split or
  lost cubes through `damage_cell`; after `burst`, a piece has lost 20 cubes
  in one batch; a `city_size` under `STREET + LOT` is refused.
- [x] **Step 2: Run it to verify it fails**, then implement, then run it
  (`scale bench: PASS`) and the whole suite.
- [x] **Step 3: Run the bench three times**, rendered, one after the other:
  `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`.
  Before them, record what else runs on the machine, overlays included (the
  NVIDIA overlay was left out of plan 1a's record).
- [x] **Step 4: Run it five more times** with `-- --log-slow-frames`, for the
  stalls and the single slow frames, and `--bench-collapse` three times with
  the same option, for its slow frame just after the pillars break.
- [x] **Step 5: Captures**, a fourth separate run with `-- --capture-dir=<captures>`:
  `cubes-stage-2-scale-<phase>.png` for each phase.
- [x] **Step 6: The gate.**
  - It holds when, in each of the three runs, every phase's p95 is under
    16.7 ms, the load is under 20 s, and no line reports an error (no Jolt
    limit, no `Too many instances using shader instance variables`).
  - If Jolt reports a limit, raise it in `project.godot`, name it in the
    evidence, and run the three again.
  - If a target fails, stop. Write what fails, by how much and in which
    phase, and the next techniques in the design's order: distant stand-ins,
    then lower density, then a smaller fully built area. This goes to the
    owner before the play test, as the design asks.
- [x] **Step 7: Evidence and commit.** Section "Scale bench on the rules":
  the runs in full, the table against plan 1a's runs (p95 drive 10.143 to
  10.304 ms, collapse 10.434 to 10.942 ms, dig 7.813 to 8.125 ms; load 6.72
  to 6.97 s), the burst against the 38 ms of 20 single hides, the memory
  after each phase, the slow frames' log, and the gate's outcome. Name every
  logged frame over 25 ms, beside pip's (drive 56.2 and 73.3 ms, collapse
  25.8 and 28.2 ms, `--bench-collapse` 29.1 ms at 0.03 s), with what its
  counters show. Result line;
  commit "Measure the Scrap Arena city with the cube rules running (cube structures 1b, task 6)".

**Result:** done on 2026-12-29 on branch `31-scale-gate`. The gate holds,
on the cut of fix round 1's amendment (each
ground-storey piece cut from its middle layer down). The first three rendered
runs after it, at 1600x900: every phase's p95 under 16.7 ms, the highest
12.165 ms (dig); loads 14.82 to 17.00 s; no error, Jolt limit or
shader-instance line, `project.godot` unchanged. The cut takes 240 cubes of 8
pieces in one batch, 13.1 to 13.8 ms in the three gate runs (13.2 to 25.5 ms
in the five logged runs); the tower drops 2.45 m straight down into its lot
and lands upright, without toppling. Round 0's runs on the literal cut (48
cubes, 16.0 to 19.6 ms in its gate runs, 15.5 to 25.8 ms in its logged
runs; collapse p95 8.772 to 13.878 ms) stay in the evidence as the
"settle", outside the gate. Bursts of 20 cubes take 2.5 to 2.9 ms on
average, 4.6 ms at most in the gate runs, against 38 ms for 20 single hides.
The load is the thinnest margin: the build is about 13 to 14.5 s, about
6.2 s of it the contacts read at build, and one round-0 logged run loaded in
21.98 s. `--bench-collapse` (unchanged district): eight of nine runs, six
in round 0 and three in fix round 1, had no frame over 25 ms (break 19.6 to
24.2 ms); one run of fix round 1 had a heavy tail, cause unknown: its p50,
2.087 ms, was within the other runs' 1.70 to 2.31 ms, but a 134 ms stall and
frames of 25 to 36 ms mid-fall lifted its mean to 6.4 ms. Fixed on the way: a piece added later in a
frame met earlier pieces at the origin in its ground query (the 1 km tower
had no ground storey), and each cube's arrays are read from the GPU once
(356 ms to 8 ms). Evidence: `cubes-stage-2.md`, "Scale bench on the rules"
and its "Fix round 1: the tower cut to the ground".

---

### Task 7: The owner's play test

The owner plays part 1 at gameplay speed in the district (`scenes/district.tscn`),
with the vehicle and the enemies. The agent stages each point, records the
owner's verdict and the numbers set, and does not change the design.

- [ ] **Step 1: Play.** Each point, in the owner's words in the evidence:
  - a hole shot in a wall, and whether it reads as a hole in that wall;
  - a load-bearing column cut with each weapon the player can field (the
    vehicle's gun and ram, the tank's cannon): how long it takes against
    D11's target band for that weapon, with Task 2's times beside it. The
    owner judges each band and may change it, and decides on the steel
    column (D11);
  - the workshop brought down by cutting its pillars, and the catwalk by
    cutting its legs;
  - a fallen part shot through and split (D10);
  - a light pole and a barrier rammed (knocked over whole), a wall rammed (it
    loses cubes at the contact);
  - glass panes breaking at any hit;
  - whether buildings now break easily enough with the guns alone, which the
    owner found they did not at the M2 part 1 close.
- [ ] **Step 2: Close-ups.** The `steel_beam`'s shading close up (the review's
  normal residuals), and a far street with intact pieces for the specks of
  detail (D13): `cubes-stage-2-playtest-*.png`. The owner says whether either
  needs work.
- [ ] **Step 3: Record.** The owner's verdict on each of D1 to D14, and every
  number set (a cube health, `CRUMBLE_CUBES`, the hole rule) in
  `evidence/cubes-stage-2.md`, section "Play test". A number the owner sets
  goes into the code and the data in its own commit, named in the evidence.
- [ ] **Step 4: Statuses.** Mark this plan done in its Status line. Update
  the destructible world design's part 1 with what the owner changed. Then
  the chains plan's Task 0 can start.

**Result:**
