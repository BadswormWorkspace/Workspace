# Cube structures stage 2 evidence

Date: 2026-12-29. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d. Plan:
`docs/scrap-arena/cube-structures-plan-1b.md`, on branch `31-damage-per-cube`
from `929ff37` (`concept/scrap-arena`).

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`<godot-4.8-console-exe>` (`Godot_v4.8-stable_win64_console.exe`) and
`<scratch>` for a folder outside the repository.

## Damage per cube

Task 1 of the plan. A shot, a crush or a ram on a kit piece damages the
piece's cubes near the hit, by the robots' hole rule, now shared as
`HoleRule`; a cube with no health left is hidden and flies off as a
`CubeFragment`; a piece breaks once its last cube is gone. The M1 arena's
graybox pieces keep their whole health and their rubble (D12).

### What changed

- **`HoleRule`** (`scripts/robots/hole_rule.gd`): `PROBE`, `DEPTH_WEIGHT`,
  `REACH` and `distance(offset, direction, cell)`, taken out of `RobotBody`,
  whose `_cubes_near` and `take_hit` now use them. `RobotBody.HIT_PROBE` is
  kept as an alias of `HoleRule.PROBE`: `test_stage2c.gd` and
  `PlayerRobot` read it.
- **`PieceType`**: `CUBE_HEALTH` by material (glass 1, wood 10, brick 15,
  concrete 25, steel 40, asphalt 20), `cube_health` (0 = by material),
  `cube_material(cell)` (the material of the cube's largest face that is not
  `cut`, D1), `cube_max_health(cell)`, `built_health()` and the static
  `cell_at(point, size)`. `health_per_cubic_metre` is for the M1 boxes only.
- **`PieceView`**: `standing_cells()`, `health(cell)`, `damage(cell,
  amount)`, `health_share()` (D3), `hide_cells(cells)`, `refresh()` (one
  redraw for any number of hidden cubes), `standing_bounds()` (the mesh's
  `custom_aabb` after a redraw) and `surface_lookup()`, built from the cubes'
  CPU arrays, on the mesh as the `surface_lookup_source` meta.
- **`CubeHits`** (`scripts/structures/cube_hits.gd`): `take_hit` (the entry
  cube, then the nearest standing cubes by `HoleRule.distance`, ties broken
  by `TIE` and the order of `standing_cells()`), `fly_off` and `throw` (one
  `CubeFragment` per cube, every k-th past `CubeFragment.MAX_ALIVE`, D14, its
  wear pinned where the cube was). Since fix round 1, also a spawn budget
  shared across one physics frame (`budget_left`, `share_budget`; see "Fix
  round 1" below).
- **`BuildingPiece`**: whole `health` and `max_health` are 0 for a piece with
  cubes; `damage_cell(cell, amount, push)`, `show_cubes()`, and
  `crack_amount()` from `cubes.health_share()`. `take_hit` and `crush` of a
  cube piece go through `CubeHits`.
- **`Building.batch(action)`**, nestable: inside it, damaged pieces are only
  noted and their fragments held; at the outermost end each noted piece is
  redrawn once and its colliders rebuilt once, in the order (building path,
  piece id), and the held fragments thrown. `break_piece` of a cube piece
  destroys every standing cube.
- **`ImpactEffects._lookup_of`** asks the mesh's `surface_lookup_source`
  first; the ground chunk removes its stale `surface_lookup` meta when it
  redraws.
- **`health_per_cubic_metre`** removed from every `.tres` with a
  `cube_model`; `pillar.tres`, `floor.tres` and `wall.tres` keep theirs.
- **`DevRunOptions`**: `kit-cracked` wears every cube of its two pieces to
  `KIT_WORN_TO` of its health in one batch (it took a whole-health hit
  before); a new `effects-pillar` scenario shoots the annex's front left
  pillar, for the captures below.

### The test

`tests/test_cubes_damage.gd`, written first.

RED, before any code of the task (`godot --headless --path . -s
res://tests/test_cubes_damage.gd`):

```text
SCRIPT ERROR: Parse Error: Cannot find member "CUBE_HEALTH" in base "PieceType".
SCRIPT ERROR: Parse Error: Identifier "CubeHits" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "HoleRule" not declared in the current scope.
ERROR: Failed to load script "res://tests/test_cubes_damage.gd" with error "Parse error".
```

GREEN, same command:

```text
PASS  every cube of the 20 kit types has a material of CUBE_HEALTH and that health, and built_health is their sum []
PASS  a brick_wall copy with cube_health 7 gives each of its 72 cubes 7
PASS  window_wall: each cube's material is its largest face that is not cut; its 12 pane cubes are glass of health 1 and its 60 frame cubes are not []
PASS  one shot of 1 damage on the pane cube (4, 5, 0) destroys it, and only it
PASS  25 damage square on (4, 4, 0) destroys [(4, 4, 0), (4, 3, 0)], as the robots' rule does ([(4, 4, 0), (4, 3, 0)]), and leaves each cube the health the rule gives
PASS  the wall keeps its built health less the 25 the shot dealt (695.0 of 720.0)
PASS  35 damage along -z through (0, 4, 1) destroys it, then the cube behind it, (0, 4, 0) (0.350 away), before the one beside it, (1, 4, 1) (0.510), which stands: [(0, 4, 1), (0, 4, 0), (0, 3, 1)]
PASS  a shot of 15 at (2.75, 3.25, 2.25) on the wall turned a quarter destroys the cube of its own grid there, (1, 6, 0), not (3, 6, 3): [(1, 6, 0)]
PASS  40 damage destroys 2 cubes, and each flies off as one CubeFragment showing its mesh where it was, along the shot (2 fragments, 0 falling pieces)
PASS  4.6 s later, none of the 2 fragments is left (0)
PASS  destroying the wall's 72 cubes one at a time breaks it once, at the last ([72]), takes its built health 1240 (1240), and it leaves get_pieces
PASS  break_piece on a floor slab of 400 cubes destroys them all, throws 134 fragments (at most 160), no falling piece, and breaks it once (1)
PASS  20 cubes of a container destroyed in a batch: no redraw inside it, even after a nested batch ([0]), then one redraw (1) and one collider rebuild (1)
PASS  with its top rows gone the wall's mesh box is its standing cubes' [P: (-2.0, -2.25, -0.25), S: (4.0, 2.5001, 0.5)] ([P: (-2.0, -2.25, -0.25), S: (4.0, 2.5001, 0.5)]), not its whole box [P: (-2.0, -2.25, -0.25), S: (4.0, 4.5, 0.5)]
PASS  a shot through the middle of the front wall hits it, and once a hole is dug there it hits the wall behind (Front, then Back)
PASS  the front wall's surface lookup, made before the hole, finds a surface there (0) and none after (-1); the back wall's finds one where the shot hits it (0)
PASS  a ground chunk's surface lookup made before a cell is dug is not the one given after (228 faces, then 278)
PASS  as the wall loses health in its cubes, its cracks are 0 down to 60% of its built health and rise to 1 below, and its view draws them: ["0.00 lost: crack 0.00, drawn 0.00", "0.30 lost: crack 0.00, drawn 0.00", "0.40 lost: crack 0.00, drawn 0.00", "0.70 lost: crack 0.50, drawn 0.50", "0.90 lost: crack 0.90, drawn 0.90"]
PASS  none of the 20 kit types sets health_per_cubic_metre []
PASS  a wall whose max_health is set to 1 takes a shot of 5 in its cube (10 left) and stands, uncracked
PASS  the M1 house's 26 pieces have no cubes and their whole health, health_per_cubic_metre by their volume
PASS  a shot of half its health halves an M1 wall's health, a second breaks it, into 6 chunks of rubble (6) and no fragment (0)
cubes damage: PASS
```

After `HoleRule` alone (step 3), `test_stage2d.gd`, `test_m2_stage3b.gd` and
`test_debug_hangar_loop.gd` pass: the robots' holes are dug as before.

### Checks rewritten to the cube rule

From this task a kit piece breaks into its cubes, never into its pre-cut
fragments, and has no whole health. The first whole suite after the code
failed in `test_debug_hangar_loop.gd`, `test_m2_stage3.gd`,
`test_m2_stage4.gd`, `test_m2_stage5.gd` and `test_m2_stage6.gd`. Each
failing check, and each the plan names, is rewritten to the cube rule it
stands for:

| Test, check | Before | Now |
|---|---|---|
| `test_m2_stage4.gd`, `_check_fragments` | Breaking each kit and landmark piece spawns one `FallingPiece` per `frag_*` child of its fragments scene, each pinned to its place in the piece; settled fragments under 1 m on DEBRIS, the others on WORLD, falling pieces collide with DEBRIS | Breaking each kit and landmark piece throws one `CubeFragment` per cube, every k-th past `CubeFragment.MAX_ALIVE`, and no falling body; each shows a cube of its piece, its wear pinned where the cube was in the piece's rest frame, drawn by the surface shader; every one is on no layer and meets only the world; none is left after its lifetime. DEBRIS stays bit 16, touched by no shot or aim |
| `test_m2_stage4.gd`, `_check_cracks` | Shots of shares of `max_health` on a brick wall: no cracks at 70%, cracks from 50%, the uniform following | The same shares dealt to each of the wall's cubes in a batch (`damage_cell` by `cube_max_health`): no cracks at 70%, 0.17 at 50% (uniform 0.17), 0.83 at 10%, no cube lost |
| `test_m2_stage4.gd`, `_check_small_debris_never_blocks` | A pile of the kit's small fragments, on DEBRIS, does not stop the vehicle or the starter | A pile of 60 cube fragments of the kit's cubes, on no layer and meeting only the world, does not stop them: 14.1 m and 17.1 m in 2 s |
| `test_m2_stage4.gd`, `_check_a_framed_wall_falls_out` | The annex's window wall, broken, falls out: its fragments from above its middle all come down below it | Until task 2 splits a cut piece, the wall broken goes as its cubes (72 cube fragments), no falling body, the rest of the annex standing (13 of 14). "No falling body" is task 1's interim rule; the check's comment says task 2 restores the fall check |
| `test_m2_stage4.gd`, `_check_a_jammed_fragment_comes_to_rest` | With the two sets of fall ways that once jammed a pillar's fragment, every piece and fragment comes to rest before `MAX_FALL_SECONDS` | The ground floor broken with the same pushes: 30 pieces fall, none a fragment, all at rest before the cap (4.42 s and 4.75 s with the ground floor broken in one batch, fix round 1) |
| `test_m2_stage4.gd`, `_check_the_workshop_falls_the_same_way_every_time` | Unpushed, each wall with room both ways falls away from the workshop's middle (read from its first fragment's spin), the same way in two collapses; both rest before the cap | Unpushed, the ground floor goes as its cubes and the same 30 pieces fall in two collapses, none of them broken nor a fragment; both rest before the cap (4.28 s and 4.77 s with the ground floor broken in one batch, fix round 1). Two collapses in one process are not the same frame for frame, the physics engine's state carrying over from the first district to the next, so the times differ |
| `test_m2_stage4.gd`, `_check_spawns_stay_clear_after_the_workshop_falls` | A floor slab's largest fragment dropped on the first enemy spawn; the spawn refused; every wave 1 spot clear of the settled fragments on WORLD | A barrier, a kit piece, knocked over whole on the spawn and settled on WORLD; the spawn refused; every wave 1 spot clear of the 31 bodies settled on WORLD. A broken piece's cubes do not stay, so the collapse's debris is the pieces that fell whole. Cube fragments do not block a spawn: one is on no layer and meets only the world, so a robot is not stopped by it, and it leaves after `CubeFragment.LIFETIME` and `SHRINK_SECONDS`. After QA (PR #36) the check waits that long from the break and asserts no cube fragment is left in the arena before it asks for the spots: 0 left, 5.4 s after the break |
| `test_m2_stage4.gd`, `_check_the_m1_rule` (message only) | Breaking both pillars drops the slab and the wall "through the pillars' fragments" | The same, "the pillars gone as their cubes" |
| `test_m2_stage3.gd`, `_check_wear_stays_with_the_pieces` | Each fragment of a broken pillar is pinned to where it came from in the pillar | Each of the pillar's 36 cubes flies off pinned to where it was in the pillar, and nothing falls |
| `test_m2_stage5.gd`, `_check_breaks_throw_dust_clouds` | Every fragment of the two broken walls reports its strikes to the effects, and some fall | The two walls go as 144 cube fragments, no fragment falls, and whatever falls reports its strikes; the dust and shards are checked as before |
| `test_m2_stage6.gd`, `_check_heavy_pieces` | Rammed at full speed, a brick wall's whole health drops and stays above 0, and it stands | The blow is taken in its cubes: their health share 1.000 to 0.955, and it stands |
| `test_debug_hangar_loop.gd`, `_check_targets_are_whole_again`, `_targets`, `_walls` | The loop breaks a target (fewer light pieces standing); a piece is worn when `health < max_health` | The loop damages a target (a piece broken, fallen or worn); a cube piece is worn when its cubes' health share is under 1 (`_worn`): `{pieces: 17, worn: 1}`, whole again after the restart and after `start_test` |
| `test_debug_hangar_loop.gd`, `_check_a_whole_copy_is_reset` | Halves a light target's whole health (no effect on a cube piece now) | Damages one of its cubes by 1 |
| `test_aim_and_recapture.gd`, `_check_the_vehicle_hits_the_tank_from_under_the_legs` (from #28, on the base after the rebase onto `5c7acb9`) | From 1.5, 3.0 and 4.5 m, 1 s of fire is fired and the water tower's `Tank` piece's whole health drops (it printed "health 0 to 0" once Task 1 set it to 0) | The same shots, and the tank's cubes' health share drops: 1.0000 to 0.9985, 0.9985 to 0.9967, 0.9967 to 0.9948, 5 shots each |

`test_m2_stage7_support.gd`, `_check_a_fragment_riding_a_tank_does_not_crush_it`,
named by the plan, passes unchanged and is not rewritten: its rider is a
`FallingPiece.spawn_fragment` of a `BoxMesh` it makes itself, not a kit
fragment, and it checks the falling body's crush rule, which this task does
not change. `test_m2_stage4.gd`, `_check_the_kit`, still reads each type's
`fragment_parts()` and passes: the fragment code goes in task 5.

### Every suite

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > /dev/null || echo "FAIL $t"; done
```

Before any change of the task the loop printed no `FAIL` line. After the
code, before the rewrites, it printed `FAIL` for the five files of the table
above, and the log of each held the failing checks the table lists; besides
them, `_check_cracks` stopped on `Invalid call. Nonexistent 'float'
constructor` (its shots by `max_health` left no crack uniform set).

After the rewrites, each file in its own process, one after the other, 590 s
in all: no `FAIL <file>` line, every test's log ends in its summary `PASS`
line, no log has a `FAIL` line, and `check_physics_engine` prints
`physics_engine setting: Jolt Physics`. `test_stage6.gd`, the plan's known
flake, passed; `test_debug_hangar_scene.gd` passed too, as in every full run
of this task (it never failed in them). The only error and
warning lines are the earlier runs' own: the Jolt pin joint warning, the two
`Unknown module type 'no_such_module'` errors and the two debug hangar save
warnings the tests provoke on purpose.

### The M2 benches against plan 1a

```text
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --bench-drive
> godot --path . --resolution 1600x900 -- --bench-collapse
```

Native, windowed, from 12:30 to 12:31, then the collapse seven times more
from 12:33. Before the runs no other Godot or Blender process was running
and the machine was at 6% CPU. Every run exits with code 0 and prints
`window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s`, with no
error or warning line. Times in ms; plan 1a's from "The M2 benches against
stage 7" of `cubes-stage-1.md` (its two runs, task 1's cubes and the fixed
ones).

| Bench | Frames | Mean | p50 | p95 | Max | The bench's own lines | Plan 1a p95 | Plan 1a max |
|---|---|---|---|---|---|---|---|---|
| fight | 12000 | 2.704 | 2.372 | **4.571** | 11.034 | effects 88/120; projectile tick mean 0.702, p95 0.874; 19 attacks in 32.5 s | 5.626, 5.461 | 26.411, 34.994 |
| driven fight | 12000 | 2.623 | 2.224 | **5.055** | 8.871 | effects 89/120; projectile tick mean 0.684, p95 0.857; 12 attacks in 31.5 s; rams robot 10, piece 0, knocked 0, other 0; vehicle alive at the end | 6.142, 6.463 | 11.214, 11.424 |
| collapse | 1971 | 2.162 | 2.027 | **3.710** | 41.194 | effects 49/120; most falling 30, all settled 4.25 s; slowest 41.2 ms at 0.04 s | 4.053, 3.972 | 26.064, 29.451 |

The collapse again, seven runs:

| Run | Frames | Mean | p95 | Max | Settled | Slowest frames |
|---|---|---|---|---|---|---|
| 2 | 1767 | 5.787 | 3.774 | 6114.801 | 10.22 s | 6114.8 ms at 7.04 s, 44.4 ms at 0.04 s |
| 3 | 1951 | 2.185 | 4.042 | 42.251 | 4.25 s | 42.3 ms at 0.04 s, 8.8 ms at 0.05 s |
| 4 | 1972 | 2.157 | 3.650 | 40.540 | 4.25 s | 40.5 ms at 0.04 s, 8.5 ms at 0.05 s |
| 5 | 1975 | 2.157 | 3.659 | 39.901 | 4.25 s | 39.9 ms at 0.04 s, 9.1 ms at 0.05 s |
| 6 | 1936 | 2.200 | 3.800 | 42.270 | 4.25 s | 42.3 ms at 0.04 s, 9.1 ms at 0.05 s |
| 7 | 1926 | 2.209 | 3.818 | 38.501 | 4.25 s | 38.5 ms at 0.04 s, 8.8 ms at 0.05 s |
| 8 | 1957 | 2.174 | 4.065 | 40.100 | 4.25 s | 40.1 ms at 0.04 s, 8.5 ms at 0.05 s |

Every p95 stays under the 16.7 ms target. The fight's (4.571) is 0.9 to 1.1
ms under plan 1a's two runs, the driven fight's (5.055) 1.1 to 1.4 ms under.
The collapse's eight runs measure 3.650 to 4.065 against plan 1a's 3.972 and
4.053: runs 1, 2, 4, 5, 6 and 7 are under both, run 3 (4.042) is over 3.972
and under 4.053, and run 8 (4.065) is over both. The fight's slowest frame is 11.0 ms against plan
1a's 26.4 and 35.0 ms. The collapse is no longer the same collapse: its
ground floor goes as cubes that fly off, not as fragments that fall and
settle, so at most 30 bodies fall at once against 170, and it settles in
4.25 s against 5.70 s. Its break frame, at 0.04 s, is 38.5 to 44.4 ms
against plan 1a's 26.1 and 29.5 ms: the 16 ground pieces throw their cube
fragments in that frame (fixed in fix round 1, below). One run of eight (run 2) also had one frame of
6114.8 ms, 7 s after the break, with nothing of the bench happening then
(the fragments were gone 4.6 s after the break, the pieces settled at 4.25
s); the wall-clock settle time of 10.22 s is that frame added to 4.25 s. The
other seven runs show nothing like it. It is recorded as measured; one run
does not say whether it is the bench or the machine.

### Captures

Taken with a scratch script, `<scratch>/hole_capture.gd`, run as

```text
> godot --path . --resolution 1600x900 -s <scratch>/hole_capture.gd -- effects-wall 20 <out>.png 2.5
> godot --path . --resolution 1600x900 -s <scratch>/hole_capture.gd -- effects-pillar 30 <out>.png 2.5
> godot --path . --resolution 1600x900 -s <scratch>/hole_capture.gd -- effects-glass 8 <out>.png 2.5
```

It does what `DevRunOptions`'s effects scenarios do, with the targets of
`EFFECT_TARGETS`: the district with no enemies, the player's vehicle where
the target says, the camera turned each physics frame to the point shot at,
and `fire_once()` every 6 physics frames after 30, for the shots given; then
150 physics frames for the last shots to land and the cubes to fly off,
then a camera 2.5 m out from the point shot at, a little to its side and
above, the HUD hidden, and the viewport saved. Copied to
`workspace/2026-12-25_scrap-arena/captures/`:

| Capture | Piece | Shots | Cubes standing | Health share |
|---|---|---|---|---|
| `cubes-stage-2-hole-brick-wall.png` | Workshop `Bay1GroundWallRight0`, brick wall | 20 | 72 to 69 | 0.960 |
| `cubes-stage-2-hole-concrete-pillar.png` | Annex `PillarFrontLeft`, concrete pillar | 30 | 36 to 33 | 0.911 |
| `cubes-stage-2-hole-window-wall.png` | Annex `WallFront1`, window wall | 8 | 72 to 61 | 0.972 |

Looked at, each:

- **Brick wall.** A hole three cubes big through the wall, an L of two cubes
  over one, the yard seen through it. Round it the neighbouring cubes' cut
  faces, dark (the `cut` material is dark and unworn by design), in two
  bands: the darkest where the hole's own edges shadow them, a lighter one
  on the face the sun reaches near the front. A dark outline runs along the
  hole's edges, against the bricks and against the yard behind. No flying
  cube is left in the shot.
- **Concrete pillar.** Three cubes gone from the pillar's corner towards the
  window wall, open on its front and its side; the cut faces dark, the brick
  end of the window wall beside it seen through. On the pillar's side in
  shadow, where the hole meets the pillar's bevelled corner, the outline is
  drawn as a stepped line round the cut: the edges of the cut cubes and of
  the model's bevel, not a gap. It reads busier than the front's straight
  edges.
- **Window wall.** Eleven cubes gone round the point shot at: the window's
  middle panes with the bars that crossed them, leaving short stubs of the
  bars at the sill and the top corners' panes standing, and on the left a
  row of brick and frame cubes, whose cut faces show dark and outlined. The
  annex's inside is seen through. Glass goes first, at 1 health a cube, so
  the hole is the window's before it is the wall's.

`effects-pillar` was added to `DevRunOptions` for the record; run as
`godot --path . --resolution 1600x900 -- --capture=<out>.png --scenario=effects-pillar --capture-frames=180`
it saves its capture (`spring arm hit length 7.00 of 7.00`) from the robot's
camera, which is too far for a close-up. `kit-cracked`, changed above, run
the same way, shows the annex's front left pillar and window wall cracked
and the wall beside them clean.

### Fix round 1: a spawn budget per physics frame

The task review found the collapse's break frame came from the fragment cap
being per piece only: the bench's 16 ground pieces broke one after another
outside any batch, each spawned every one of its cubes as a body (D14's
every k-th past `CubeFragment.MAX_ALIVE`), and `CubeFragment`'s cap on
fragments alive freed all but the last 160 in the same frame, so which
fragments stayed also hung on the order the pieces broke in. Under the
controller's ruling, the following was made beside D14, D14's rule per piece
staying as it was; after QA (PR #36) it is recorded in the plan's decisions as
D14a, the amendment of D14.

- **A budget shared across one physics frame.** `CubeHits.budget_left()`:
  at most `CubeFragment.MAX_ALIVE` fragments spawned in one physics frame,
  across every piece and holder, counted afresh when
  `Engine.get_physics_frames()` changes. Cubes past the budget vanish
  without a fragment.
- **Shared in a batch's order.** At a batch's end, `Building._end_batch`
  asks `CubeHits.share_budget` for each held piece's share, in the batch's
  order (building, then `piece_id`), all or nothing for the whole batch: if
  what D14's cap lets every piece of the batch throw fits in the budget
  left, each piece throws that; otherwise each piece gets a share of the
  budget in proportion to what its cap lets it throw, rounded down, and what
  rounding leaves goes one each to the first pieces in the batch's order
  still short of their cap (D14a in the plan). Within its share a piece
  throws every k-th cube. Outside a batch the budget goes first come, first
  served within the frame.
- **The bench breaks in one batch.** `DevRunOptions._track_collapse` breaks
  the ground floor inside one `Building.batch`, and so does the copy of it
  in `test_m2_stage4.gd` (`GroundBreaker._physics_process`).
- Every k-th within a share can throw fewer than the share: the test below
  throws 114 of a budget of 160 (shares 64, 63 and 33 give steps of 3).

Also in this round: `PieceType.cube_max_health` asserts
`cube_health_problem(cell) == ""`, through `PieceType.health_problem(type
id, cell, material, health)`, which reports a cube whose health as built
would be 0 or less, as one of a material `CUBE_HEALTH` does not list, on a
surface it does not list either, would be (`material_health` gives 0.0
then). Before, such a cube took 0 health, and the first hit hid it with no
fragment, no redraw and no `note_changed`.

New and changed checks:

- `test_cubes_damage.gd`, `_check_pieces_broken_at_once_share_the_frames_budget`
  (new): `PASS  two floor slabs and a brick wall (872 cubes) broken in one
  physics frame, in one batch, spawn 114 fragments (at most 160: { "SlabA":
  45, "SlabB": 45, "Wall": 24 }), and broken again the same 114 of the same
  cells (same)`.
- `test_cubes_damage.gd`, `_check_cube_health_comes_from_the_material`
  (added to): `PASS  no kit cube has a health problem []; a cube of a
  material CUBE_HEALTH does not list, on a surface it does not list, is
  reported ("test_type: cube (1, 2, 3) of material plastic would have health
  0.0; give the material a health in CUBE_HEALTH"), as is a health of 0, and
  one on a listed surface takes its health`.
- `test_cubes_damage.gd`, `_check_break_piece_destroys_every_cube`: now waits
  a physics frame first, so its slab has the frame's whole budget (the
  checks before it spend some in the same frame); still 134 fragments.
- `test_m2_stage4.gd`, `_check_fragments`: each piece breaks in a physics
  frame of its own, so each has the whole budget (it broke them all in one
  frame before); the layers are checked on each fragment as it is thrown,
  as the global cap now frees earlier pieces' fragments before the end.

Covering tests, each `godot --headless --path . -s res://tests/<test>.gd`:
`test_cubes_damage` (`cubes damage: PASS`), `test_m2_stage4` (`m2 stage 4:
PASS`), `test_m2_stage3` (`m2 stage 3: PASS`), `test_m2_stage5` (`m2 stage
5: PASS`), `test_m2_stage6` (`m2 stage 6: PASS`), `test_m2_stage7_support`
(`m2 stage 7 support: PASS`), each exiting 0 with no `FAIL` line. The first
`test_m2_stage4` run also passed but printed one `Error calling method from
'filter'` from the old end-of-check layer filter meeting freed fragments;
the check was changed as above and the second run printed none. Then the
whole suite: no `FAIL <file>` line, 517 s, every log ending in its `PASS`
line, Jolt confirmed, and only the error and warning lines listed above.

The collapse bench, three runs after the fix, from 13:07 (same command as
above, no other Godot or Blender process, the machine at 6% CPU):

| Run | Frames | Mean | p95 | Max | Most falling | Settled | Break frame | Slowest frames |
|---|---|---|---|---|---|---|---|---|
| F1 | 1464 | 3.010 | 4.627 | 20.302 | 30 | 4.40 s | 20.3 ms at 0.02 s | 20.3, 6.5, 5.9 ms |
| F2 | 1647 | 2.675 | 4.080 | 31.912 | 30 | 4.40 s | 19.6 ms at 0.02 s | 31.9 ms at 1.69 s, 31.2 at 1.76 s, 30.9 at 1.73 s, then the break |
| F3 | 1465 | 3.014 | 4.668 | 20.315 | 30 | 4.40 s | 20.3 ms at 0.02 s | 20.3, 7.6, 6.3 ms |

Beside the eight runs before the fix (break frame 38.5 to 44.4 ms, p95 3.650
to 4.065), the break frame halves, to 19.6 to 20.3 ms. The p95 and the mean
are higher, but the machine was slower then than at 12:30 to 12:33: the
fight bench, run at 13:07 on the same code, measured mean 3.488 and p95
5.515 against 2.704 and 4.571 at 12:30. To separate the fix from the
machine, the code before the fix (`eef223f`, exported with `git archive`
into `<scratch>` with this checkout's import cache) and after it were run
in turn, three times each, from 13:09:

| Run | Code | Frames | Mean | p95 | Max | Most falling | Settled | Break frame |
|---|---|---|---|---|---|---|---|---|
| 1 | before | 1334 | 3.193 | 4.878 | 38.872 | 30 | 4.25 s | 38.9 ms at 0.04 s |
| 1 | after | 1458 | 3.028 | 4.780 | 19.380 | 30 | 4.40 s | 19.4 ms at 0.02 s |
| 2 | before | 1335 | 3.190 | 4.974 | 41.012 | 30 | 4.25 s | 41.0 ms at 0.04 s |
| 2 | after | 1455 | 3.036 | 4.825 | 20.402 | 30 | 4.40 s | 20.4 ms at 0.02 s |
| 3 | before | 1333 | 3.198 | 5.128 | 41.056 | 30 | 4.25 s | 41.1 ms at 0.04 s |
| 3 | after | 1451 | 3.043 | 4.681 | 32.075 | 30 | 4.40 s | 21.8 ms at 0.02 s |

Side by side on the same machine state, the fix lowers the break frame from
38.9 to 41.1 ms to 19.4 to 21.8 ms, and the p95 by 0.1 to 0.45 ms. Every run
exits with code 0, prints the window line above and no error or warning.
The batch changes the fall a little: it settles in 4.40 s against 4.25 s,
30 bodies falling at most in every run, before and after (the tables' "Most falling"). Two runs after the fix had frames near
32 ms in the fall itself (F2 three at 1.69 to 1.76 s; run 3 one at 4.00 s,
its slowest), which no run before it had; they are recorded as measured,
over the 16.7 ms target, and not explained here.

### Known costs

- **The collapse's break frame is still a single frame over 16.7 ms**: 19.4
  to 21.8 ms after fix round 1 (38.5 to 44.4 ms before). The gate is the p95
  of every phase, which stays under 16.7 ms in every run here, so this is not
  a miss of the gate; it is recorded as a cost, and Task 6 logs every frame
  over `SLOW_FRAME_MS` with its counters.
