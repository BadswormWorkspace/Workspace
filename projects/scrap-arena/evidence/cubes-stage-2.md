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

## Pieces split

Date: 2026-12-29, same machine and engine as above. Plan 1b, Task 2, on
branch `31-cube-splits` from `cc36737` (`31-damage-per-cube`, Task 1), rebased onto `9802c68` (PR #36 merged into `concept/scrap-arena`).

### What changed

- `PieceView.groups()` gives the face-connected groups of a piece's standing
  cubes (six neighbours; cubes meeting only at an edge or a corner are apart),
  each in `cube_cells` order, the groups in the order of their first cells.
  `PieceView.split_off(cells, parent)` makes the view of a part: the type's
  shared mesh data, the cubes given standing with their health, every other
  cube hidden; the cubes leave this view, and their health as built goes with
  them, so neither view counts them as lost.
- `BuildingPiece.origin_id` is the piece id of the piece it was built as;
  `box()` is the box of its standing cubes (bit for bit the old box while it
  is whole, but the light pole's, whose cubes stop 0.5 m short of its type's
  9 m); `mass()` is the mass as built times its standing cubes over its cubes
  as built (D6). A cube fragment still weighs a cube's share of the mass as
  built (`CubeHits._mass_of`). `built_box()` is its box as made, whatever
  cubes it has lost: a piece's as built, its model's box where it stands
  (the old `box()`), a part's the box of the cubes it was split off with. A
  broken piece's dust cloud is as big as that box (fix round 1, below).
- `Building.batch`, at its end, after the held fragments are thrown, splits
  each changed piece (D4): the first group keeps the piece, each later group
  of more than `CRUMBLE_CUBES` (2) cubes becomes a part named
  `<origin name>Part<n>`, n counted per origin, and each smaller group
  crumbles: its cubes are destroyed and fly off as fragments through the same
  per-frame budget (D5). Then `piece_split(piece, parts)` is emitted, when a
  part was made, and the support pass runs on today's box graph with the new
  boxes (`SupportGraph.box_of` was added to compare a piece's box with the
  graph's). The pass also runs when a piece's box changed with no split, as
  when its bottom row is cut; a piece whose box is unchanged and which made
  no part costs no pass.
- `DevRunOptions` gained `cut-pillar-split` and `cut-pillar-settled` for the
  captures below.

### The test

`tests/test_cubes_split.gd`. RED, before the code (the expected parse error):

```text
> godot --headless --path . -s res://tests/test_cubes_split.gd
SCRIPT ERROR: Parse Error: Cannot find member "CRUMBLE_CUBES" in base "Building".
   at: GDScript::reload (res://tests/test_cubes_split.gd:221)
(the same at :234 and :245)
ERROR: Failed to load script "res://tests/test_cubes_split.gd" with error "Parse error".
```

GREEN, from the whole-suite run below (cut-time lines in the next table):

```text
PASS  a hole of 12 cubes through the middle of a brick wall leaves it one piece (1 groups, 1 pieces, 0 piece_split)
PASS  a concrete pillar cut through at its fifth layer splits once into one part (1 piece_split, 1 parts): the pillar keeps the 16 cubes below the cut, the part holds the 16 above (16), both of type concrete_pillar and origin 0 (concrete_pillar, 0)
PASS  the part above the cut, PillarPart1, and the slab it held fall in the same collapse (["PillarPart1", "Slab"]), and the pillar's lower part stands (["Pillar"])
PASS  a brick wall cut along its diagonal (i, i, 0) splits into its two sides, which meet only at edges: the wall keeps the 28 cubes right of the cut, a part holds the 36 left of it (1 piece_split)
PASS  a brick wall cut through at x = 2 and x = 5 keeps its left group and makes WallPart1 of the middle and WallPart2 of the right, in the order of their first cells, each of its type and its origin 0 (["Wall", "WallPart1", "WallPart2"])
PASS  the same cuts dealt in the reverse order in one batch give the same parts, names and cells, each batch with one piece_split and one redraw of the wall (1 and 1 piece_split, 1 and 1 redraws)
PASS  cut through again, WallPart2 keeps its lower cubes and makes WallPart3 of its upper ones, of origin 0
PASS  a light pole cut below its top 1 cube: it crumbles into fragments (2 thrown with the cut cube), no part is made (0 piece_split, 1 pieces), and its box now ends at the cut (7.50 m)
PASS  a light pole cut below its top 2 cubes: they crumble into fragments (3 thrown with the cut cube), no part is made (0 piece_split, 1 pieces), and its box now ends at the cut (7.00 m)
PASS  cut below its top 3 cubes, more than CRUMBLE_CUBES (2), the pole makes them a part (1 piece_split, 1 fragment thrown)
PASS  splitting a brick wall adds no shared data by type (6 types, 6 before), and its part draws from the type's shared arrays (yes)
PASS  an intact kit piece weighs its type's density times its box's volume, as before (off: []), and its box() is its type's box (off: []), but the light pole's, whose cubes stop 0.5 m short (8.50 m high)
PASS  cut through, the pillar of 36.0 as built weighs 16.00 for its 16 cubes of 36, and its part 16.00, which it falls with (16.00)
PASS  a part of a wall turned a quarter keeps the wall's rest frame and transform and its wear pinned there (yes), the cube gone before the split hidden, the worn one's health (10), draws only its 35 cubes (4028 triangles), and its mesh box is its own cubes' [...]
PASS  a pillar cut through in a batch whose building is queued for deletion with its level before the batch ends: the batch ends with nothing left noted (0), no part made (0 piece_split) and nothing thrown (0 nodes added)
PASS  a pillar cut through in a batch whose building is freed at once before the batch ends: the batch ends with nothing left noted (0), no part made (0 piece_split) and nothing thrown (0 nodes added)
PASS  the weapon types with data, vehicle_gun and heavy_cannon among them, are [&"heavy_cannon", &"vehicle_gun"]
PASS  the vehicle (320 kg) rams at 14 m/s for 56.0
cubes split: PASS
```

### Cut times (D11)

`_check_each_weapon_cuts_a_column` cuts each column type of the kit, standing
alone, with each weapon type that has data and with the ram, until it splits.
A gun fires from 4 m at its own interval, the cannon at 1.5 s and the vehicle
gun at 0.2 s (`DesignStats`), with real projectiles; the ram is
`RamRule.damage` of the vehicle (320 kg) at its top speed of 14 m/s, 56.0 per
blow, dealt through the robots' ram path every `RamRule.COOLDOWN` (0.5 s).
Each column is aimed at the layer of its middle, at the middle of the face
towards the weapon. While a ray at the middle still meets the column the aim
stays there; once the middle is shot through, the aim moves to the face in
front of the standing cube of that layer nearest the middle. **With the aim
fixed at the exact middle, the gun and the cannon did not cut the concrete
pillar nor the catwalk leg in 10 s:** the shots dig a channel through the
middle and the later shots pass through it, and the cubes on either side of
it stand (to reproduce: `godot --headless --path . -s res://tests/test_cubes_split.gd -- --fixed-aim`, whose four lines `heavy_cannon` and `vehicle_gun` on `concrete_pillar` and `catwalk_leg` print "no split" and fail: 11 shots in 15.00 s and 50 shots in 9.80 s). The policy above is how a player keeps a crosshair on what is left,
and it is the test's choice, not a rule of the game. "Of fire" is the
weapon's interval times the shots after the first; "elapsed" is from the
first shot to the split; the formula is D11's: the layer's health as built
over a shot's damage, rounded up.

| Weapon | Column | Shots or blows | Of fire | Elapsed | D11's formula | D11's lower bound | D11's band |
|---|---|---|---|---|---|---|---|
| heavy_cannon | concrete_pillar | 3 | 3.00 s | 3.03 s | 3, 3.00 s | 3 shots, 3.0 s | 2 to 4 shots |
| heavy_cannon | water_tower_leg | 4 | 4.50 s | 4.53 s | 4, 4.50 s | 4 shots, 4.5 s | 2 to 4 shots |
| heavy_cannon | catwalk_leg | 5 | 6.00 s | 6.03 s | 6, 7.50 s | not in D11 | 2 to 4 shots |
| heavy_cannon | steel_column | 1 | 0.00 s | 0.03 s | 1, 0.00 s | 1 shot | 2 to 4 shots |
| vehicle_gun | concrete_pillar | 10 | 1.80 s | 1.85 s | 10, 1.80 s | 10 shots, 1.8 s | 2 to 4 s |
| vehicle_gun | water_tower_leg | 16 | 3.00 s | 3.05 s | 16, 3.00 s | 16 shots, 3.0 s | 2 to 4 s |
| vehicle_gun | catwalk_leg | 20 | 3.80 s | 3.85 s | 24, 4.60 s | not in D11 | 2 to 4 s |
| vehicle_gun | steel_column | 4 | 0.60 s | 0.65 s | 4, 0.60 s | 4 shots, 0.6 s | 2 to 4 s |
| ram | concrete_pillar | 2 | 0.50 s | 0.50 s | 2, 0.50 s | 2 blows | 2 to 3 blows |
| ram | water_tower_leg | 3 | 1.00 s | 1.00 s | 3, 1.00 s | 3 blows | 2 to 3 blows |
| ram | catwalk_leg | 7 | 3.00 s | 3.00 s | 5, 2.00 s | not in D11 | 2 to 3 blows |
| ram | steel_column | 1 | 0.00 s | 0.00 s | 1, 0.00 s | 1 blow | 2 to 3 blows |

Each cut is of the whole layer aimed at. The concrete pillar, the water
tower leg and the steel column come in at D11's lower bounds. Against the
bands: the vehicle gun cuts the concrete pillar in 1.80 s, under its 2 to 4
s; the steel column, which D11 sets at one cannon shot and one blow, is
under every band; the catwalk leg, not in D11, takes 5 cannon shots and 7
blows, over the bands. No data was changed to meet a band; D11 leaves the
judgement to the owner at the play test.

The catwalk leg differs from the formula both ways. Its cells, one cube
thick in x (`#` standing, z from 0 to 5, layer 8 at the top):

```text
8 ######
7 ##..##
6 #.##.#
5 ##..##
4 ######
3 ##..##
2 #.##.#
1 ##..##
0 #....#
```

Layer 4, aimed at, is a full row, but its two middle cubes touch no cube
above or below: the part above is joined to the part below only through the
four post cubes of the layer, 160 of the 240 the formula counts. Once those
are cut, the middle two are a group of two and crumble (D5), which is why
the guns take fewer shots than the formula. The ram's 7 blows, more than
its formula's 5, were not traced further. The X braces cross in pairs of
cubes (layers 2 and 6) that meet the rest of the leg only at edges, so
`groups()` on the intact leg gives three groups, of 34, 2 and 2 cubes: the
only kit type in `data/structures/` that is not one group as built
(`_check_each_kit_type_is_one_group_as_built` in `test_cubes_split.gd`, after
QA of PR #43, asserts it with `SPLIT_AS_BUILT`, so a change to the cube model
shows). The first cube the leg loses, wherever it is,
crumbles both pairs.

### Checks restored and rewritten

Task 1 rewrote three checks of `test_m2_stage4.gd` to the cube rule (the
table "Checks rewritten to the cube rule" above). With splits, two are
restored to what they stood for, and the third gains back the comparison of
its two collapses. One check of `test_m2_stage3.gd` is rewritten for the new
`box()`.

| Test, check | Task 1 | Now |
|---|---|---|
| `test_m2_stage4.gd`, `_check_a_framed_wall_falls_out` | The window wall broken goes as its 72 cubes, no falling body, the rest of the annex standing (13 of 14), nothing left falling | **Restored.** The annex's window wall, framed by a pillar, a wall and the roof, cut through along its bottom row: its 8 bottom cubes destroyed in one batch (`damage_cell`, unbounded damage, each pushed away from the yard). Asserted: it alone falls (one body falling, it, not a fragment), out of its frame whole, and settles 0.51 m below where it stood (at least a cube, 0.5 m, less 0.05), 0.85 s later, before `MAX_FALL_SECONDS`; the rest of the annex stands (13 of its 14 pieces) and nothing is left falling (fix round 1 added the last three to the assertion; the first version only printed them) |
| `test_m2_stage4.gd`, `_check_the_workshop_falls_the_same_way_every_time` | Unpushed, the ground floor broken as its cubes, the same 30 pieces fall in two collapses, none a fragment; both rest before the cap | **Restored.** Unpushed, the ground floor cut through along its bottom row in one batch from a physics frame, in two collapses: the whole workshop falls whole, the same 46 of 46 pieces in both, none a fragment, each of its 16 ground pieces dropped by the cut; each body comes to rest the same way in both, at most 0.07 m from where it rested the other time (`SAME_WAY`, 0.30 m) and its lean at most 1.0 degrees from it (`SAME_LEAN`, 10 degrees); both at rest before the cap, 1.97 s and 1.28 s after the cut. Before Task 1 the same way was a wall falling away from the middle, read from its fragments (`Building._fall_way`), which a piece cut whole does not use |
| `test_m2_stage4.gd`, `_check_a_jammed_fragment_comes_to_rest` | With the two sets of pushes, 30 pieces fall, none a fragment, all at rest before the cap | The same, 4.42 s and 4.75 s, and it now also asks that the same pieces fall in both collapses whichever way the walls' cubes are pushed (30 and 30): Task 1 checked that unpushed in the workshop check, which now cuts the ground floor instead. The unused `_box_of` of the file was removed |
| `test_m2_stage3.gd`, `_check_wear_stays_with_the_pieces` | Read `pillar.box()` after breaking the pillar to place its cubes | Reads the pillar's box before breaking it: a broken piece has no standing cubes, so its `box()` is now empty. The same 36 of 36 cubes fly off pinned to where they were, nothing falls |

The SAME_WAY and SAME_LEAN tolerances are not fitted to the measures: two
runs in one process carry the physics engine's state over from one district
to the next, so the collapse is not frame for frame the same (Task 1 above);
a scratch run of three collapses measured at most 0.15 m and 4.0 degrees
apart, and the limits leave room above that.

### Every suite

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 573 s
```

No `FAIL <file>` line; every log ends in its `PASS` line;
`check_physics_engine` printed `physics_engine setting: Jolt Physics`. The
error and warning lines, all known: `ERROR: Unknown module type
'no_such_module'` (twice, the hangar's test of an unknown module), the
hangar's save that does not build (twice, its test of it), and the Jolt pin
joint bias warning (once).

### Captures

Native gameplay, windowed at 1600 x 900, the game's camera, lighting and
materials at normal speed, from the new dev scenarios:

```text
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<out>/cubes-stage-2-cut-pillar-split.png --scenario=cut-pillar-split
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<out>/cubes-stage-2-cut-pillar-settled.png --scenario=cut-pillar-settled
```

The vehicle stands in the yard 7 m south of the workshop's
`Bay0GroundPillarFrontLeft` and, aiming as its own physics frame does,
fires its gun every 6 physics frames at the pillar's face, at its middle
layer, kept on the standing cube of that layer nearest the middle; the
camera stands free at the yard's south-east. Both runs printed `split after
58 physics frames of fire`, `Bay0GroundPillarFrontLeft split, parts
Bay0GroundPillarFrontLeftPart1` and `fell Bay0GroundPillarFrontLeftPart1`;
the second, `settled 50 physics frames after the split`, and was taken 180
physics frames later for the dust to clear. Copied to
`workspace/2026-12-25_scrap-arena/captures/`:

| Capture | Seen |
|---|---|
| `cubes-stage-2-cut-pillar-split.png` | The frame of the split: the pillar cut through at its middle, its cubes flying off towards the vehicle, the dust of the hits round the cut; the slab and the upper floor stand |
| `cubes-stage-2-cut-pillar-settled.png` | The part above the cut has dropped one layer, 0.5 m, onto the pillar's lower part and stands there, upright; a gap shows between its top and the floor slab, which stays up on the bay's other three pillars. Nothing else fell |

Under today's box graph the slab is held by any supported piece it touches,
so a cut front pillar brings down only its own upper part; reading support
on cubes is Task 3.

### Fix round 1

Rebased by the coordinator onto the merged Task 1 (`9802c68`). The review
found two issues, both fixed:

1. **Every broken kit piece threw the smallest dust cloud.** A piece is
   broken once its cubes are gone, and `ImpactEffects.on_piece_broken` read
   `box()`, now the box of its standing cubes: empty, so the cloud's scale
   clamped to `CLOUD_SCALES.x` (0.5) for a pillar and a floor slab alike. It
   now reads `BuildingPiece.built_box()`, the box as made: a piece's is the
   old `box()` to the bit, so a broken piece's cloud is as before Task 2; a
   part's is the box of the cubes it was split off with. A crumbled group
   throws cube fragments and no cloud, and a split throws none, as in Task
   1; a part that falls throws its foot cloud from its own mesh's box
   (`on_pieces_fell`), as any falling piece.
2. **`_check_a_framed_wall_falls_out` asserted less than it printed.** It now
   also asserts that only the wall fell (`fell.size() == 1`), that the rest
   of the annex stands (`get_pieces().size() == standing - 1`) and that
   nothing is left falling; its doc and message say what it does
   (`damage_cell` on the bottom row in one batch), not shots from the yard.

New assertions:

- `test_m2_stage5.gd`, `_check_breaks_throw_dust_clouds`: each broken
  piece's cloud, read from its particles' scale over a cloud's of scale 1,
  rises from the middle of its box as built and is as big as that box says,
  for the brick wall and the window wall it already broke and a floor slab
  and a concrete pillar it now breaks too, a physics frame apart; the
  pillar's is 1.125, as before `box()` changed, the brick wall's the same
  (both are 4.5 m at the longest), and the slab's larger. A wall is not
  larger than a pillar in this kit, so the slab stands for the larger piece.
- `test_cubes_split.gd`, `_check_a_cut_column_becomes_two_parts`: the cut
  pillar's `built_box()` is still its type's box where it stands, and each
  part's, when it is made, is its own cubes' box.

With the old `box()` read for the cloud, the new stage-5 check fails:

```text
FAIL  each broken piece's dust cloud rises from the middle of its box as built, as big as that box says (wrong: Bay1GroundWallRight0 0.500 at (-8.5, 2.25, -39.0), WallFront1 0.500 at (15.0, 2.25, -32.5), Bay0Floor 0.500 at (-23.0, 4.75, -37.0), PillarFrontLeft 0.500 at (8.5, 2.25, -32.5)): the concrete pillar's 0.500 (1.125 before the box of its cubes), the brick wall's 0.500, the window wall's 0.500, the floor slab's 0.500, larger
m2 stage 5: FAIL (1 failed)
```

With the fix, each exiting 0:

```text
> godot --headless --path . -s res://tests/test_m2_stage5.gd
PASS  each broken piece's dust cloud rises from the middle of its box as built, as big as that box says (wrong: none): the concrete pillar's 1.125 (1.125 before the box of its cubes), the brick wall's 1.125, the window wall's 1.125, the floor slab's 2.500, larger
m2 stage 5: PASS
> godot --headless --path . -s res://tests/test_m2_stage4.gd
PASS  the annex's front window wall, framed by a pillar, a wall and the roof, its 8 bottom cubes destroyed in one batch, alone falls out of its frame whole (bodies falling: 1, it the only one, not a fragment) and settles 0.51 m below where it stood, 0.85 s later; the rest of the annex stands (13 of its 14 pieces) and nothing is left falling (0)
m2 stage 4: PASS
> godot --headless --path . -s res://tests/test_cubes_split.gd
PASS  the cut pillar's box as built is still its type's box where it stands ([P: (-0.5, 0.0, -0.5), S: (1.0, 4.5, 1.0)]), and the part's, when it is made, the box of its own cubes ([true])
cubes split: PASS
> godot --headless --path . -s res://tests/test_cubes_damage.gd
cubes damage: PASS
```

Only `impact_effects.gd`, `building_piece.gd` and these tests changed, so
the whole suite was not run again.

### QA of PR #43

- `_check_the_workshop_falls_the_same_way_every_time` compared a fallen body
  missing from the transforms recorded before the cut with itself, so a part
  would have passed the same-way check whatever it did. It now records each
  part's transform when it is made (`piece_split`), and fails when a body
  that falls has none: `PASS  every body that falls in both collapses has
  the transform it stood at, a part's recorded when it was split off (parts
  made 0 and 0; bodies without one: none; second none)`. Today the cut along
  the bottom row makes no part, so the check's other numbers are unchanged
  (46 of 46 fall, at most 0.07 m and 1.0 degrees apart, 1.97 s and 1.28 s).
- The two claims of the cut times without a command now have one:
  `-- --fixed-aim` on `test_cubes_split.gd` for the fixed aim, and
  `_check_each_kit_type_is_one_group_as_built` for the catwalk leg's groups:
  `PASS  every one of the 20 kit types with a cube model is one group as built but { &"catwalk_leg": [34, 2, 2] } (more than one: { &"catwalk_leg": [34, 2, 2] }; problems: none)`.

## Parts stand or fall

Date: 2026-12-29, same machine and engine as above. Plan 1b, Task 3, on
branch `31-cube-support`. The work was done on `659109b` (`31-cube-splits`,
Task 2 with its fix round 1) in three local commits, named below as
"local commit 1" (the work with the grid check open) and "local commit 3"
(after the grid decision); they were never pushed. The controller squashed
them into one commit, "the squashed commit" below, replayed onto `ce81e4f`
(Task 2 with the QA of PR #43). After #43 merged, the task's commits were
rebased onto the merge, `9605de9`: the game files are byte for byte the
same (the merge adds documents only), so the runs below stand for this
history. Each run below names the tree it ran on. The grid check was
rewritten after a decision by nora-game-designer ("Off the grid by design", below), and the
contact rule was corrected in fix round 1 ("Fix round 1", below).

### What changed

- `CubeContacts` (new) reads support by geometry, on cubes:
  - `between(top, below)`: where the lowest face of a cube of `top` lies on
    the highest face of a cube of `below`, as
    `[top_cell, below_cell, points]`. A cube's lowest face is the face of its
    cell whose normal points most nearly down in the world; it counts only
    where the piece has no standing cube beyond it. Only the cells in the box
    where the two pieces' boxes meet are read, and the lower piece's faces
    are put in 0.5 m squares of plan view, so a face is compared only with
    those near it. A piece without cubes (D12) is one face, cell
    `Vector3i.ZERO`, its box's bottom or top.
  - `face_contact(upper, lower)`: the two faces' overlap in plan view
    (clipped convex polygons), then clipped again to the part where the
    upper face is within `SupportGraph.EPSILON` of the lower. Level faces
    meet over the whole overlap or nowhere. A tilted face on an edge meets
    over the strip along that edge, `EPSILON / tan(a)` wide for an angle `a`
    between the faces: 0.04 m on the 14.0 degree slab below. A plan-view
    overlap less than `EPSILON` across, before that clip, is no contact, as
    in the box graph; the strip is kept however thin (fix round 1).
    `box_contact` gives the same for two boxes.
  - `ground_cells(piece)`: a ray straight down through the middle of each
    bottom cube's lowest face, from `EPSILON` above to `EPSILON` below. It
    passes through building pieces and stops on a `StaticBody3D` that is not
    a `BuildingPiece`. First, one shape query over the piece's box skips the
    rays where no such body is near, as under a slab on pillars.
- `SupportGraph` holds ground cells, contacts and centres of mass instead of
  boxes: `add(id, ground_cells, centre, bottom := 0.0)`, `add_contacts`,
  `drop_cells`, `split`, `set_centre`, plus `set_bottom` and `cells_of`.
  `rests_on`, `on_ground`, `remove`, `has`, `size` and `settle` keep their
  meaning.
  - A piece stands on a ground cell, or with its centre of mass inside the
    convex hull of its contacts with standing pieces, further than `EPSILON`
    from the edge.
  - `settle` reads pieces lowest first by their lowest standing cube, then
    by id. The pieces not yet standing are read again after each pass that
    added one, so a piece lower than what holds it still stands.
  - `ground_y` and `box_of` are gone.
- `BuildingPiece`:
  - `turn` is a basis of any angle; `setup` takes it, and the piece's basis
    is `turn * quarter turns`. With a turn, `box()` and `built_box()` are the
    boxes round the turned cells. A piece on the grid keeps the old exact
    formula to the bit.
  - `plan_centre()` is the mean of the standing cubes' centres (D7).
  - `lowest()` is the height of the lowest standing cube.
- `Building`:
  - `add_piece(type, piece_name, center, piece_size, yaw_quarters := 0, turn := Basis.IDENTITY)`,
    and `build_from` reads an optional `"turn"`. Each new piece's contacts
    with the pieces already built whose boxes touch its own, both ways, and
    its ground cells, are found once there (D8).
  - After a change, `_after_change` moves each new part's cells to it
    (`split`). It drops the cells the graph holds that are no longer standing
    (`drop_cells`), sets the new centres and lowest cubes, and settles. The
    pass is left out only when it can change nothing: no part made, no
    contact or ground lost, and the piece still on the ground.
  - Where the box graph ran no pass when the box was unchanged, a hole now
    moves the centre and can drop a piece (the test's
    `_check_the_centre_of_mass_is_the_parts`).
- `DistrictLevel`: each container placement moved by 0.25 m where its box's
  edges lay off the 0.5 m grid (table below).
- The ground query needs no physics frame after the build. Measured with a
  scratch script: a ray query sees a static body added to the tree in the
  same frame, but not one moved after it entered the tree, until the next
  physics frame. `add_piece` already needs the tree (`global_position`), so
  the ground is found at once. The level must have placed its ground before
  it builds; the district, the M1 arena, the scale bench and every test
  already do.

### The district's support as the box graph had it (Step 0)

Before any change of this task, a scratch script (outside the repository)
loaded the district, waited 10 physics frames and wrote every piece's
`<building>/<piece>` name, `rests_on` and `on_ground` to
`tests/fixtures/district_support.json`. It wrote 127 pieces, 45 of them not
on the ground. The test compares the district read on cubes with that file.

### The test

`tests/test_cubes_support.gd`. RED, before the code (the expected parse
error):

```text
> godot --headless --path . -s res://tests/test_cubes_support.gd
SCRIPT ERROR: Parse Error: Identifier "CubeContacts" not declared in the current scope.
SCRIPT ERROR: Parse Error: Too many arguments for "add_piece()" call. Expected at most 5 but received 6.
(the same at each call)
```

With the code, before the grid decision (exit code 1, the one check the
decision rewrote):

```text
PASS  a concrete pillar on the floor has its 4 bottom cubes on the ground, [(0, 0, 0), (1, 0, 0), (0, 0, 1), (1, 0, 1)]; one on a static box 1 m high has them too, [(0, 0, 0), (1, 0, 0), (0, 0, 1), (1, 0, 1)]; one 1 m up in the air none, []
PASS  the building counts both among its ground pieces (["OnFloor", "Lifted"])
PASS  both stand
PASS  a floor slab on four pillars rests on all four (["PillarMM", "PillarMP", "PillarPM", "PillarPP"])
PASS  with its 2 x 2 cubes over the pillar at (+3, +3) destroyed, an inner hole, the slab is still one part with its box unchanged, rests on the other three (["PillarMM", "PillarMP", "PillarPM"]) and stands (the box graph would have kept all four)
PASS  with those over (-3, -3) destroyed too, it stands on the two at opposite corners (["PillarMP", "PillarPM"])
PASS  with those over (+3, -3) destroyed too, it falls, left on one pillar (fell: ["Slab"])
PASS  a slab on one pillar under its middle stands; with its cubes at x > 0.5 destroyed but for its +x and +z edges (152 gone, 248 left, one part), it falls (fell: ["Slab"]): its box is still the whole slab's, centred over the pillar, but its centre of mass is at x -1.53, z 0.15, off the pillar
PASS  a brick wall turned 30 degrees about the vertical stands on the floor on its 8 bottom cubes
PASS  a floor slab turned 30 degrees on four pillars turned with it rests on all four (["PillarMM", "PillarMP", "PillarPM", "PillarPP"]) and stands
PASS  with one pillar gone it stands on three; with the two of its +x side gone it falls (fell: ["Slab"])
PASS  a shot of 15 at (1.390544, 2.25, -1.091506) on the turned wall destroys the cube of its own grid there, (7, 4, 0), not the unturned grid's (6, 4, -2), and the wall stands
PASS  a floor slab tilted 14.0 degrees about x rests on a pillar on the floor and one on a block 2 m high, their tops at 4.50 and 6.50 (["High", "Low"]), and stands
PASS  cutting the higher pillar through drops its upper part and the slab (fell: ["HighPart1", "Slab"])
PASS  20 rays straight down onto the tilted slab hit it at most 0.0000 m from the plane of its top face (0.02 allowed): a slope, not stairs (missed: [])
PASS  a pillar on the floor and one on a static box 2 m high, each under a slab, both stand on their own ground (bottoms at 0.00 and 2.00) and so do their slabs, after a support pass
FAIL  every district piece's box, the 11 containers' among them, has its corners on the 0.5 m grid in x and z (off: Workshop/Bay0UpperWallBack0 [P: (-27.0, 5.0, -41.75), S: (4.0, 4.5, 0.5)], ... (the pieces listed below))
PASS  each of the district's 127 pieces rests on the same pieces, and is on the ground or not, read on its cubes as the box graph had it (differ: none)
cubes support: FAIL (1 failed)
```

After the decision, every other line is the same, the grid check's line is
the `PASS` in "Off the grid by design", and the run ends
`cubes support: PASS` with exit code 0.

The first run of the turned wall's shot picked cell `(3, 4, 0)`, which lies
in the same cell of an unturned grid at 30 degrees. That made the check
vacuous, so the test now picks `(7, 4, 0)`, near the wall's end.

### The containers onto the grid (Step 5)

A container is 2.5 m across, so a base on whole metres put its long edges
0.25 m off the 0.5 m grid. Each container placement moved 0.25 m on the axis
across it: a container along z away from the yard, towards the perimeter
wall; a container along x towards +z. With these moves, `test_m2_stage4.gd`'s
`_check_the_district_is_built_from_the_kit` (no overlaps, everything stands)
and `_check_spawns_stay_clear_after_the_workshop_falls` pass unchanged.

| Placement | Base before | Base now |
|---|---|---|
| `ContainerW0` | (-44, 0, -28) | (-44.25, 0, -28) |
| `ContainerW1` (two stacked) | (-44, 0, -14) | (-44.25, 0, -14) |
| `ContainerW3` | (-44, 0, 0) | (-44.25, 0, 0) |
| `ContainerW4` (along x, two stacked) | (-36, 0, 18) | (-36, 0, 18.25) |
| `ContainerE0` (two stacked) | (44, 0, 22) | (44.25, 0, 22) |
| `ContainerE2` | (44, 0, 36) | (44.25, 0, 36) |
| `ContainerS0` (along x) | (-30, 0, 38) | (-30, 0, 38.25) |
| `ContainerS1` (along x) | (30, 0, 38) | (30, 0, 38.25) |

### Off the grid by design: thin pieces centred on lines

With the containers moved, the brief's check, "every piece on the grid",
still failed. Only the containers were named as off the grid, but these
pieces are off it too, by design. Each is 0.5 m thick and centred on a
whole-metre line, so it lies 0.25 m off the grid across its thickness:

| Type | Off on | Pieces |
|---|---|---|
| `brick_wall` | x | 5 |
| `brick_wall` | z | 1 |
| `concrete_wall` | x | 3 |
| `concrete_wall` | z | 2 |
| `window_wall` | x | 1 |
| `window_wall` | z | 9 |
| `steel_beam` (the workshop's roof beams) | x | 4 |
| `fence_panel` | x | 16 |
| `fence_panel` | z | 8 |
| `barrier` | z | 6 |
| `light_pole` | x and z | 6 |

The walls are the workshop's and the annex's, centred on their pillars'
middle lines. A light pole is a post 0.5 m thick on both axes, centred on a
whole-metre point.

The decision is nora-game-designer's, who wrote the plan: option 3 of the
three put to her. The other two were to move these pieces as well, or to
move the walls and beams in `DistrictBuildings` too. Her reason: a piece's
cubes live in its own grid, and support is read by geometry, so a piece off
the world's 0.5 m grid stands and falls as any other.

`_check_the_district_lies_on_the_grid` now asserts:

- **Containers, told by their type:** every corner of the box is on the grid
  in x and z.
- **Every other piece, per axis:** its box may be off the grid by exactly
  0.25 m, within 1e-3, in x, in z, or in both, only on an axis on which it
  is 0.5 m thick.
- **Anything else fails:** off by another amount on an axis, or off on an
  axis where the piece is not 0.5 m thick, so a wall or a slab off on both
  axes fails.
- **What it prints:** the pieces that are off, counted by type and axis.

The light poles, posts 0.5 m thick on both axes, are off in both, and stay
where they are. nora-game-designer confirmed the rule per axis for them the
same day.

It hard-codes no name. In a throwaway change, not committed, two placements
were set wrong: `ContainerW0` with its Step 5 move undone, and `FenceW0`
moved by 0.1 m in x. The check failed:

```text
FAIL  every one of the district's 11 containers has its box's corners on the 0.5 m grid in x and z, and every other piece is on it or, 0.5 m thick, centred on a line 0.25 m off it, only on an axis where it is that thin (barrier off on z: 6, brick_wall off on x: 5, brick_wall off on z: 1, concrete_wall off on x: 3, concrete_wall off on z: 2, fence_panel off on x: 12, fence_panel off on z: 8, light_pole off on x and z: 6, steel_beam off on x: 4, window_wall off on x: 1, window_wall off on z: 9; wrong: ContainerW0/Container0 [P: (-45.25, 0.0, -34.0), S: (2.5, 2.5, 12.0)], a container off the grid, FenceW0/Panel0 [P: (-27.35, 0.0, -22.0), S: (0.5, 2.0, 3.0)], FenceW0/Panel1 [P: (-27.35, 0.0, -19.0), S: (0.5, 2.0, 3.0)], FenceW0/Panel2 [P: (-27.35, 0.0, -16.0), S: (0.5, 2.0, 3.0)], FenceW0/Panel3 [P: (-27.35, 0.0, -13.0), S: (0.5, 2.0, 3.0)])
cubes support: FAIL (1 failed)
```

With the district as committed:

```text
PASS  every one of the district's 11 containers has its box's corners on the 0.5 m grid in x and z, and every other piece is on it or, 0.5 m thick, centred on a line 0.25 m off it, only on an axis where it is that thin (barrier off on z: 6, brick_wall off on x: 5, brick_wall off on z: 1, concrete_wall off on x: 3, concrete_wall off on z: 2, fence_panel off on x: 16, fence_panel off on z: 8, light_pole off on x and z: 6, steel_beam off on x: 4, window_wall off on x: 1, window_wall off on z: 9; wrong: none)
cubes support: PASS
```

### Checks rewritten and strengthened

No M2 collapse check changed. `test_m2_stage3.gd`, `test_m2_stage4.gd`
(including the two checks Task 2 restored), `test_m2_stage7_support.gd` and
the house collapses of `test_stage3.gd` pass with their checks as they were.

| Test, check | Before | Now |
|---|---|---|
| `test_stage3.gd`, `_bay`, `_check_a_collapse_reaches_everything_above`, `_check_resting_needs_meeting_faces` | Called `SupportGraph.add(id, box)`, which no longer exists | **Rewritten to the new API**, same cases and assertions. The helper `_add_box` adds each box as a building adds a piece without cubes (D12): one cube, ground when its bottom is at y = 0, its box's centre, and its contacts with the boxes added before, both ways, from `CubeContacts.box_contact`. The brief's `add` signature makes the old call impossible, so "`test_stage3.gd` unchanged" holds for its house checks only |
| `test_cubes_district.gd`, `_check_the_district_is_drawn_from_cubes` | The union of a piece's colliders is its box narrowed by the joint, and their volume, without overlap, is its cubes' | The same, and also **each box one by one**: it is the box of the cells whose centres it holds, all of them cubes of the piece, narrowed by half the joint only on the piece's outer x and z faces, and each cube is in one box. 412 boxes, none off |
| `test_cubes_district.gd`, `_check_the_m1_house_is_drawn_whole` | One `BoxShape3D` of the piece's own `size` narrowed (in place since `b76c006`; the plan's "only `view != null`" predates it) | One box whose size in the world is that of the piece's **place in the house**, from `Building`'s layout constants (`_house_size`: outer pillars a pillar wide, shared ones half, walls between pillars, floors over the bay), narrowed by the joint: 26 pieces, none wrong |

### Every suite

On local commit 3's tree (on `659109b`), after the grid decision, with the check
rewritten:

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 580 s
```

No file failed, and every log ends in its `PASS` line. `check_physics_engine`
printed `physics_engine setting: Jolt Physics`. `test_stage6` passed (no
flake). The error and warning lines are the known ones:

- `ERROR: Unknown module type 'no_such_module'`, twice;
- `WARNING: The debug hangar's save ... does not build`, twice;
- `WARNING: Pin joint bias is not supported when using Jolt Physics`, once.

The run before the decision, on `659109b` with the work not yet committed,
had one FAIL, `tests/test_cubes_support.gd`, on the grid check alone, in
588 s, with the same known lines. The deferral of the ground query for a
building built out of the tree was removed as dead code (see "What changed")
after that run, and before local commit 1 and the 580 s run.

The controller's run on the squashed commit, the three commits squashed onto
`ce81e4f`: 37 files, no FAIL, 590 s. The run after fix round 1 is in "Fix
round 1".

### `--bench-collapse` against plan 1a (Step 8)

```text
> godot --path . --resolution 1600x900 -- --bench-collapse
```

On the scripts of local commit 1 (on `659109b`), after the deferral
was removed. Native, windowed, three runs one after the other from 15:34.
Fix round 1 changes no contact between level faces, and the bench has no
tilted piece, so it was not run again. Before the runs
no other Godot or Blender process was running. Every run exits with code 0
and prints `window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s`,
with no error or warning line. Times in ms.

| Run | Frames | Mean | p50 | p95 | Max | Most falling | Settled | Slowest frames |
|---|---|---|---|---|---|---|---|---|
| 1 | 1708 | 2.393 | 2.222 | 3.862 | 22.785 | 30 | 4.08 s | 22.8 ms at 0.02 s, 8.0 at 0.03 s, 5.6 at 0.03 s |
| 2 | 1710 | 2.393 | 2.126 | 4.498 | 26.259 | 30 | 4.08 s | 26.3 ms at 0.02 s, 7.1 at 0.03 s, 6.5 at 0.97 s |
| 3 | 1762 | 2.326 | 2.130 | 3.833 | 21.995 | 30 | 4.08 s | 22.0 ms at 0.02 s, 9.5 at 0.03 s, 6.4 at 0.04 s |

Against plan 1a's p95 3.972 and 4.053 ms, runs 1 and 3 are under both and
run 2 (4.498) is over both. All are under the 16.7 ms target. Every run
settles in 4.08 s, against plan 1a's 5.70 s, with at most 30 pieces falling
at once against 170: the ground floor goes as cubes, not as fragments, as
in Tasks 1 and 2. The break frame, at 0.02 s, is 22.0 to 26.3 ms, against
Task 1's fix round 1 at 19.6 to 20.3 ms. The support passes of that frame,
one for each of the 16 ground pieces broken, now read cube contacts. These
three runs do not separate their share from the machine's.

### Fix round 1: an edge contact at any angle

The task review found that a face resting on an edge got no contact past 45
degrees between the faces. `face_contact` tested the `EPSILON` width after
the gap clip, and the strip that clip leaves along an edge is
`EPSILON / tan(a)` wide, under `EPSILON` from `a` = 45 degrees. The cutoff
is a slope of 1:1, not about 2:1 as first estimated during the task.

The fix tests the width on the plan-view overlap, before the gap clip, where
the box graph tested it. Faces side by side are still no contact. After the
clip only `size() >= 3` is asked, so an edge's strip is kept however thin.

The limit near vertical: a face less than `EPSILON` across in plan view is
no contact, as a face beside another is. For a 0.5 m cell face that is
`0.5 cos(a) < EPSILON`, past `acos(0.02)` = 88.85 degrees. Measured with a
scratch script (not committed) on a 1 m face, at the origin and at
(40.25, 5, -33.75): every angle from 14 to 89 degrees gives the strip
expected within about 2e-6 m (0.000175 m at 89), and 89.5 degrees gives none, a
1 m face there being 0.0087 m across.

What a piece presents: its lowest face is the face of its cells whose normal
points most nearly down, at most 45 degrees from level for a turn about one
axis and 54.7 for any turn, and its highest the same. So a single face past
45 degrees comes only from a turn about two axes, but the angle between two
faces is what counts: a slab tilted 30 degrees on a pillar tilted 30 degrees
the other way meets it at 60 degrees, and before the fix fell at the first
support pass.

Two checks in `test_cubes_support.gd`:

- `_check_steep_faces_meet_on_an_edge`: `face_contact` on a 0.5 m face tilted
  60, 75 and 88 degrees on the edge of a level one, and at 89 degrees, past
  the limit, and a level face overlapping by 0.005 m beside it;
- `_check_a_slab_on_ridges_tilted_the_other_way`: a floor slab tilted 30
  degrees on the ridges of two concrete pillars tilted 30 degrees the other
  way, each sunk in a static block so it is on the ground; after a support
  pass it stands, and it falls when the higher pillar is cut.

On the squashed commit with the fix undone (`cube_contacts.gd` as committed there), the
new checks fail:

```text
FAIL  a 0.5 m face tilted 60, 75 and 88 degrees on the edge of a level one meets it along that edge, over EPSILON / tan(a) across (60: 0.00000, 75: 0.00000, 88: 0.00000 m); at 89 degrees, under EPSILON across in plan view, it does not (0 points), nor does a level face overlapping by 0.005 m beside it (0 points)
FAIL  a floor slab tilted 30 degrees on the ridges of two pillars tilted 30 degrees the other way, each on the ground in a block, rests on both ([]) over strips  m across, EPSILON / (2 tan 30) = 0.00866, and stands after a support pass (fell: ["Slab"])
FAIL  cutting the higher ridge pillar through drops the slab that stood (fell: ["RidgeHighPart1", "Slab"])
cubes support: FAIL (3 failed)
```

With the fix:

```text
PASS  a 0.5 m face tilted 60, 75 and 88 degrees on the edge of a level one meets it along that edge, over EPSILON / tan(a) across (60: 0.00577, 75: 0.00268, 88: 0.00035 m); at 89 degrees, under EPSILON across in plan view, it does not (0 points), nor does a level face overlapping by 0.005 m beside it (0 points)
PASS  a floor slab tilted 30 degrees on the ridges of two pillars tilted 30 degrees the other way, each on the ground in a block, rests on both (["RidgeHigh", "RidgeLow"]) over strips 0.00866 and 0.00866 m across, EPSILON / (2 tan 30) = 0.00866, and stands after a support pass (fell: [])
PASS  cutting the higher ridge pillar through drops the slab that stood (fell: ["RidgeHighPart1", "Slab"])
PASS  each of the district's 127 pieces rests on the same pieces, and is on the ground or not, read on its cubes as the box graph had it (differ: none)
cubes support: PASS
```

Every other line of `test_cubes_support.gd` is as before. On the squashed commit with
the fix, `test_stage3.gd` (`stage 3: PASS`), `test_cubes_district.gd`
(`cubes district: PASS`) and `test_m2_stage4.gd` (`m2 stage 4: PASS`) pass,
each with exit code 0.

The whole suite on the squashed commit with the fix:

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 582 s
```

No file failed, each of the 37 logs ends in its `PASS` line, and
`check_physics_engine` printed `physics_engine setting: Jolt Physics`.
`test_stage6` passed. The error and warning lines are the known ones, as in
"Every suite".

## Parts that fall

Date: 2026-12-29, same machine and engine as above. Plan 1b, Task 4, on
branch `31-falling-cubes` from `e7005bf` (`31-cube-support`, Task 3). Every
run below is on the working tree of that branch before the task's commit,
whose scripts are the ones committed.

### What changed

- **A falling piece keeps its cubes.** `FallingPiece.replace` hands the
  piece's `PieceView` to the body (`cubes`), with `origin_id`, `building`
  and `rest_frame`, beside the mesh and colliders it took over already. A
  fragment and an M1 box (D12) have no cubes, and take no hit, as before.
  `extent` is the longest side of the box round the standing cubes' cells
  (the light pole's 8.5 m, against its type's 9 m), taken again whenever
  its cubes change.
- **Shots dig it.** `FallingPiece.take_hit(damage, hit_position, velocity)`
  goes through `CubeHits.take_hit`, falling or settled, and
  `FallingPiece.damage_cell(cell, amount, push)` is B1's per-cube damage. The
  fragments go through the same batch hold and D14a budget as a standing
  piece's, pinned at its `rest_frame`, under its building's parent.
- **What follows runs at the batch's end.** `Building.note_changed` takes a
  `BuildingPiece` or a `FallingPiece`. For a falling one
  `Building._after_fall_change` runs:
  - with no standing cube it emits `part_broken(body)` (B7), takes it off
    the falling list and its layers, hides it and frees it;
  - with more than one group, the body keeps the group of its first cube
    (D4); each later group of more than `CRUMBLE_CUBES` cubes becomes a new
    `FallingPiece` (`FallingPiece.split_off`), named `<origin name>Part<n>`
    on the same count as standing parts, and smaller groups crumble (D5);
  - each new body is at the body's transform, wear pinned at the same rest
    frame, moving as its cubes' centre did (the body's linear velocity plus
    its spin crossed with the offset from its centre of mass, read from the
    physics state) with the same spin; the body itself is given its own
    cubes' centre velocity too, as its centre of mass moves with its
    colliders;
  - every body is drawn and collided anew (`FallingPiece.show_cubes`), weighs
    its share of the mass as built (D6) and takes its new `extent`; a settled
    one that split wakes (`FallingPiece.wake`, D10) and the new bodies are
    reported in `pieces_fell`, which the arena's effects already listen to
    (`ImpactEffects.on_pieces_fell`).
- **The crush reaches standing pieces and robots only (D9).**
  `FallingPiece._integrate_forces` deals its damage to a collider only when
  it is a `BuildingPiece` or a `RobotBody`. Those were the only bodies with
  `take_hit` in `scripts/` before this task (`grep -rn "func take_hit"
  scripts`), so no crush changes; a falling piece, which
  now has `take_hit`, is never crushed. A standing piece's crush already
  went through `BuildingPiece.take_hit` at each contact point, so it digs at
  the contact (B6).
- **The ram reaches a settled part.** `PlayerRobot._ram` already dealt its
  blow to a standing piece through `take_hit` at the contact point. As first
  committed this task left the ram as it was, and a settled part, which
  `_can_ram` accepts (it is frozen), blocked the vehicle and took no damage;
  fix round 1 (below) adds the `FallingPiece` branch. A light prop is
  knocked over whole and now falls with every cube.
- **A piece on its way out takes no hit.** `BuildingPiece.take_hit` and
  `damage_cell` do nothing once the piece is queued for deletion: a piece
  that fell hands its cubes to its body, and a crush dealt in the same frame
  would otherwise reach them.
- **Two of Task 2's deferred minors, on lines this task touches:**
  - the mass as built is written once, `BuildingPiece.built_mass()`, which
    `mass()`, `CubeHits._mass_of` and the falling body (which keeps it) read;
    the share is `BuildingPiece.share_of(built, view)`;
  - a new part, standing (`Building._add_part`) or falling
    (`FallingPiece.split_off`), calls `reset_physics_interpolation()` once
    placed.
- `BuildingPiece.crack_of(share)` is the crack rule (D3), shared with the
  falling body.
- The batch visits a building's falling bodies after its standing pieces,
  by their path, which is their name under the building (`_batch_key` was
  already so; its comment says it now).
- `DevRunOptions` gained `workshop-down-cut`, `workshop-down-falling` and
  `workshop-down-settled` for the captures below.

### The test

`tests/test_cubes_falling.gd`. RED, before the code: the test parses (its
variables are typed) and every check that reads a falling body's cubes
stops on the missing member (the GDScript backtraces left out; the line
numbers are those of the test as it was then, before two fixes to the test
noted under GREEN):

```text
> godot --headless --path . -s res://tests/test_cubes_falling.gd
SCRIPT ERROR: Invalid access to property or key 'cubes' on a base object of type 'RigidBody3D (FallingPiece)'.
   at: _check_a_falling_part_keeps_its_cubes (res://tests/test_cubes_falling.gd:85)
SCRIPT ERROR: Invalid access to property or key 'cubes' on a base object of type 'RigidBody3D (FallingPiece)'.
   at: _check_shots_dig_a_fallen_part (res://tests/test_cubes_falling.gd:106)
SCRIPT ERROR: Invalid access to property or key 'cubes' on a base object of type 'RigidBody3D (FallingPiece)'.
   at: _check_a_fallen_part_splits_again (res://tests/test_cubes_falling.gd:160)
SCRIPT ERROR: Invalid access to property or key 'origin_id' on a base object of type 'RigidBody3D (FallingPiece)'.
   at: _check_a_crush_digs_at_the_contact (res://tests/test_cubes_falling.gd:219)
PASS  the vehicle rams a concrete wall at 12.0 m/s (closing 12.0, a blow of 47.8): the wall loses 1 cubes ([(7, 1, 0)]) and 2 are damaged, all within 1.5 m of the contact at (1.5, 0.55, -9.775) (farther: []), and stands
SCRIPT ERROR: Invalid access to property or key 'cubes' on a base object of type 'RigidBody3D (FallingPiece)'.
   at: _check_a_ram_digs_at_the_contact (res://tests/test_cubes_falling.gd:290)
SCRIPT ERROR: Invalid access to property or key 'part_broken' on a base object of type 'Node3D (Building)'.
   at: _check_the_last_cube_of_a_falling_part (res://tests/test_cubes_falling.gd:308)
SCRIPT ERROR: Invalid access to property or key 'cubes' on a base object of type 'RigidBody3D (FallingPiece)'.
   at: _colliders_on (res://tests/test_cubes_falling.gd:458)
SCRIPT ERROR: Invalid access to property or key 'cubes' on a base object of type 'RigidBody3D (FallingPiece)'.
   at: _check_a_falling_part_carries_its_look (res://tests/test_cubes_falling.gd:356)
cubes falling: PASS
```

The last line shows a limit of the suites' pattern: a check that stops on a
script error neither passes nor fails, so the file's verdict reads `PASS`
(as first committed; since fix round 1, below, the file fails unless every
check line ran).
The RED is the script errors; the GREEN run below has none (`grep -c
"SCRIPT ERROR"` on its log gives 0). The ram on the concrete wall passed
before the code: the ram already dug at the contact.

GREEN, from the whole-suite run below:

```text
> godot --headless --path . -s res://tests/test_cubes_falling.gd
PASS  the upper part of a cut pillar, PillarPart1, falls as a FallingPiece holding its cubes (yes): the same 16 standing cells, each with the health it had (the worn one 99993 of 100000), and the origin 0 (0)
PASS  a shot of 20 at the settled upper part of a cut pillar (settled: yes) hits it (yes) and destroys the cube it reaches, (0, 7, 0), and only that one ([(0, 7, 0)] gone, 15 of 16 left); the part weighs its share, 15.00 (15.00)
PASS  a floor slab part (SlabPart1) settled across two blocks 3 m apart (yes, its cubes' middle 1.25 m up), shot through across its width in its middle, splits into its left 6 cubes and a new part SlabPart2 of its right 8 (yes); it wakes ([true]) and both fall between the blocks (their cubes' middles at (-0.80007, 0.749995, -0.000149) and (0.933579, 0.837206, -0.000004), between x = -1.5 and 1.5 and under the blocks' top at 1.0) and settle again (yes)
PASS  a floor slab falling from 4 m onto a brick wall of cube health 15 strikes its top (yes; strikes ["300 at y 4.50"]) and destroys 20 of its cubes there: 6 in its top row, the deepest in row 4 of 9, none deeper than the hole rule reaches from the top (3.0 m), none at its foot (0); the slab loses none (400 of 400 standing, health share 1.000) and settles (yes)
PASS  the vehicle rams a concrete wall at 12.0 m/s (closing 12.0, a blow of 47.8): the wall loses 1 cubes ([(7, 1, 0)]) and 2 are damaged, all within 1.5 m of the contact at (1.5, 0.548958, -9.775) (farther: []), and stands
PASS  rammed the same way, a light pole is knocked over whole (yes), a FallingPiece with every cube (17 of 17 standing, health share 1.000) and its origin 0
PASS  a falling part (yes) whose 16 cubes are all destroyed in one batch emits part_broken once (1), is no longer among the falling (no) and is freed (yes), with nothing left noted (0)
PASS  a falling part keeps its wear pinned where its pillar stood and its colliders on its body (yes); split mid-air, it keeps its lower 4 cubes and a new part PillarPart2 holds the upper 8, at its transform (yes), each with its wear pinned there, its colliders on its own body, only its own cubes drawn and its mesh box theirs (yes), its share of mass (4.00 and 8.00, yes), the new one moving as its cubes' centre did ((0.0, -2.0, 0.5), (0.0, -2.0, 0.5) expected) with the same spin
cubes falling: PASS
```

Two fixes to the test itself came between RED and GREEN, neither to what a
check asks: the crush and ram checks read the origin's `piece_id` before the
piece falls (a fallen piece is freed, its id unreadable after), and the
split-again check reads where each part ends on its cubes' middle, not on
its origin.

How each check is staged, beyond the brief:

- the falling part is the upper part of Task 2's cut pillar (a
  `concrete_pillar` copy of cube health 100000, a slab on it); one of its
  cubes is worn by 7 before the cut, so the health carried is not only the
  built health;
- the shot and the last-cube checks use a copy of cube health 20 and no
  slab, the shot's damage 20 (one cube, nothing left over), fired by a
  `ProjectileSystem`; the cell it should destroy is worked out from the hit
  point and the shot's direction as `CubeHits` does;
- the split-again check makes a real part: a `floor_slab` copy (cube health
  20) built 0.1 m above two 2 x 1 x 2 m static blocks whose inner faces are
  3 m apart, cut in one batch to a strip of 8 x 2 cells across the blocks
  and a stub of three cells at its first corner, which keeps the slab (D4);
  the strip falls as `SlabPart1` onto the blocks, settles, and two shots
  straight down through its middle column of cells cut it across its width;
  where each part ends is read on the middle of its standing cubes, as a
  part's origin is its piece's, far from its cubes;
- the crush check lets the slab fall with `Building.knock_over(slab,
  Vector3.ZERO)`, the slab built 4 m above the wall's top; the wall's
  destroyed cubes are its cells held by no piece or body of its origin, so a
  split would not hide a loss; the real `floor_slab` falls, so losing a cube
  would show;
- the ram check stages a `PlayerRobot` of `vehicle.tres` in the bare world
  driven by `RobotControls` (no key held), 0.05 m short of the piece's face,
  its car speed set to 12 m/s, as `test_m2_stage6.gd` stages its rams;
- the look check splits the falling part mid-air, a physics frame after it
  fell, with its velocity and spin set to (1, -2, 0.5) and (0, 0, 2), and
  checks the new body's velocity against the rule above.

### Checks rewritten

None. No M2 collapse check, nor any other, failed with falling parts keeping
their cubes (the whole suite, below): a falling body collides with the
colliders it had, weighs what it weighed, and its crush reaches what it
reached.

### Every suite

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 627 s
```

No `FAIL <file>` line; every log ends in its `PASS` line, `test_stage6`'s
too; `check_physics_engine` printed `physics_engine setting: Jolt Physics`;
no log has a `SCRIPT ERROR` line. The error and warning lines are the known
ones, as in "Every suite": `ERROR: Unknown module type 'no_such_module'`
(twice), the hangar's save that does not build (twice) and the Jolt pin
joint bias warning (once). `test_m2_stage7_support.gd`'s rider check is
among the passes.

After the suite and the benches, the workshop scenario gained the line that
reports where the floor came to rest (below). It runs only under
`--scenario=workshop-down-*`; the three tests that load `DevRunOptions`
were run again on it, `test_m2_stage4.gd`, `test_m2_stage4b.gd` and
`test_m2_stage7_hold_fire.gd`, each ending in its `PASS` line with exit code
0 and no `SCRIPT ERROR`.

### The M2 benches against plan 1a and Task 1

```text
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --bench-drive
> godot --path . --resolution 1600x900 -- --bench-collapse
```

Native, windowed, from 16:56 to 16:58, the collapse three times. Before the
runs no other Godot or Blender process was running. Every run exits with
code 0 and prints `window: (1600.0, 900.0) | vsync: disabled | physics
ticks: 60/s`, with no error or warning line. Times in ms. Plan 1a's from
`cubes-stage-1.md`, Task 1's from "The M2 benches against plan 1a" and its
fix round 1 above.

| Bench | Frames | Mean | p50 | p95 | Max | The bench's own lines | Task 1 p95 | Plan 1a p95 |
|---|---|---|---|---|---|---|---|---|
| fight | 12000 | 2.831 | 2.433 | **4.860** | 8.819 | effects 86/120; projectile tick mean 0.744, p95 1.033; 21 attacks in 34.0 s | 4.571 | 5.626, 5.461 |
| driven fight | 12000 | 2.720 | 2.243 | **5.377** | 13.209 | effects 84/120; projectile tick mean 0.746, p95 1.079; 12 attacks in 32.6 s; rams robot 11, piece 0, knocked 0, other 0; vehicle alive at the end | 5.055 | 6.142, 6.463 |

| Collapse run | Frames | Mean | p50 | p95 | Max | Most falling | Settled | Slowest frames |
|---|---|---|---|---|---|---|---|---|
| 1 | 1984 | 2.064 | 1.886 | 3.617 | 22.049 | 30 | 4.08 s | 22.0 ms at 0.02 s, 6.4 at 0.03 s, 5.9 at 1.20 s |
| 2 | 1996 | 2.051 | 1.876 | 3.548 | 19.737 | 30 | 4.08 s | 19.7 ms at 0.02 s, 6.6 at 0.09 s, 6.5 at 0.02 s |
| 3 | 2057 | 1.991 | 1.814 | 3.561 | 19.529 | 30 | 4.08 s | 19.5 ms at 0.02 s, 7.5 at 1.62 s, 6.7 at 0.02 s |

Every p95 stays under the 16.7 ms target. The fight's 4.860 is 0.3 ms over
Task 1's 4.571 and 0.6 to 0.8 ms under plan 1a's; the driven fight's 5.377
is 0.3 ms over Task 1's 5.055 and 0.8 to 1.1 ms under plan 1a's. One run
each does not separate the machine from the code: in these benches no
falling piece is shot (the fight has no collapse), so the task's code runs
only where a shot meets settled debris. The collapse's three p95 (3.548 to
3.617) are under plan 1a's 3.972 and 4.053, under Task 1's fix round 1
(4.080 to 4.668) and under Task 3's three runs (3.833 to 4.498); it settles
in 4.08 s with at most 30 bodies falling, as in Task 3. Its break frame, at
0.02 s, is 19.5 to 22.0 ms, against Task 3's 22.0 to 26.3 ms and Task 1's fix
round 1's 19.6 to 20.3 ms.

### Captures

Native gameplay, windowed at 1600 x 900, the game's camera, lighting and
materials at normal speed, from the new dev scenarios:

```text
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<out>/cubes-stage-2-workshop-cut.png --scenario=workshop-down-cut
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<out>/cubes-stage-2-workshop-falling.png --scenario=workshop-down-falling
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<out>/cubes-stage-2-workshop-settled.png --scenario=workshop-down-settled
```

The workshop's bay 0 is the bay open on its ground floor, held by its four
ground pillars alone (bay 1's ground floor has walls, which pillars cut
would not bring down). The vehicle stands in the yard at (-23, 0.05, -24),
turns to each of `Bay0GroundPillarFrontLeft`, `Bay0GroundPillarFrontRight`,
`Bay0GroundPillarBackLeft` and `Bay0GroundPillarBackRight` in turn, and
fires its gun at its own rate of fire (0.2 s) at the standing cube of the
pillar's middle layer nearest its face towards the yard, until the pillar
splits; it stops once `Bay0Floor` falls. The camera stands free at the
yard's south-east. Each run printed the same events:

```text
workshop-down: Bay0GroundPillarFrontLeft split 152 physics frames in
workshop-down: fell 152 physics frames in: Bay0GroundPillarFrontLeftPart1
workshop-down: Bay0GroundPillarFrontRight split 305 physics frames in
workshop-down: fell 305 physics frames in: Bay0GroundPillarFrontRightPart1, Bay0Floor, Bay0UpperPillarBackLeft, Bay0UpperPillarBackRight, Bay0UpperPillarFrontLeft, Bay0UpperPillarFrontRight, Bay0UpperWallBack0, Bay0UpperWallBack1, Bay0UpperWallLeft0, Bay0UpperWallLeft1, Bay0RoofBeamLeft, Bay0RoofBeamRight, Bay0RoofBack, Bay0RoofFront
workshop-down: the floor fell 306 physics frames in
```

and, last, where `Bay0Floor` is against where it was built: in the cut run
`the floor's middle 0.00 m lower than built, tilted 0.0 degrees, settled
false`; in the falling run `0.23 m lower ..., tilted 3.3 degrees, settled
false`; in the settled run `settled 199 physics frames after the floor
fell`, then `0.23 m lower ..., tilted 3.3 degrees, settled true`. The
two front pillars were enough: with them cut the floor stands on its back
pillars alone, and its centre of mass is not inside their contacts. Copied
to `workspace/2026-12-25_scrap-arena/captures/`:

| Capture | Seen |
|---|---|
| `cubes-stage-2-workshop-cut.png` | The frame the floor falls: the front right pillar cut through at its middle, cube fragments flying towards the vehicle and dust round the cut; the front left pillar already cut, its stub under its upper part; bay 0 still in place above |
| `cubes-stage-2-workshop-falling.png` | 30 physics frames later (0.5 s): dust clouds along bay 0's floor and roof, where its pieces fell; the floor has already come down as far as it will (0.23 m at its middle, tilted 3.3 degrees); bay 1 stands |
| `cubes-stage-2-workshop-settled.png` | 180 physics frames after everything settled, the dust gone: bay 0's floor, upper storey and roof rest a little lower at the front, tilted, on the upper parts of the cut front pillars, which stand on their stubs; nothing of bay 0 lies on the ground |

**What the capture shows of the rule.** A gun's cut removes one layer of
cubes, so the upper part of a cut pillar drops about a layer straight onto
its stub and stands there, as in Task 2's `cut-pillar-settled`; the floor
that fell comes to rest on those upper parts, its middle 0.23 m down and
tilted 3.3 degrees, which over its 10 m depth is about one layer at its
front. So cutting the ground pillars with the
gun sags the bay rather than bringing it to the ground. That is the cube
rule as specified (a falling part is held by the physics, D8), not a change
of this task; whether a cut column should drop further or topple is the
owner's call at the play test.

Plainly: the scenario stops firing once `Bay0Floor` falls, so the back
pillars are never cut. The result is a sag of bay 0, its floor 0.23 m lower
at its middle and tilted 3.3 degrees, not the workshop brought down. The
captures are for the owner's play test; the scenario was left as it is.

### Fix round 1

The task review found two important issues, both fixed, and asked for the
known behaviours below to be recorded here.

**A ram on a settled part took no damage.** `PlayerRobot._can_ram` accepts
a frozen `RigidBody3D`, so a settled `FallingPiece` blocked the vehicle,
which took its own share of the blow and emitted `rammed`, but `_ram` dealt
the blow only to a `RobotBody` or a `BuildingPiece`. `_ram` now has a
`FallingPiece` branch, `take_hit(blow, at, -normal * closing)`, the same
call as the others. `_check_a_ram_digs_at_the_contact` gained a third case:
a `concrete_wall` copy knocked over where it stands (`Building.knock_over(piece,
Vector3.ZERO)`) settles upright, whole, and the vehicle rams it as it rams
the standing wall (the staging moved into `_ram_from_south`); its cubes must
lose health within `HoleRule.REACH` of the contact and nowhere else, and it
must stay settled. Without the branch (`player_robot.gd` as committed in
`dbff75b`), the file fails on that line, exit code 1:

```text
FAIL  a concrete wall knocked over where it stands settles whole (yes, 72 cubes, health share 1) and, rammed the same way as a settled part (yes), loses health on 0 cubes, all within 1.5 m of the contact at (1.5, 0.55, -9.774959) (farther: []), and stays settled (yes)
cubes falling: FAIL (1 failed)
```

With it:

```text
PASS  a concrete wall knocked over where it stands settles whole (yes, 72 cubes, health share 1) and, rammed the same way as a settled part (yes), loses health on 2 cubes, all within 1.5 m of the contact at (1.5, 0.55, -9.774959) (farther: []), and stays settled (yes)
```

**A check stopped by a script error counted as passing.** Each check calls
`_expect` once at its end, and the suite loop reads only exit codes, so a
check that stopped on a script error left the file at `PASS`, exit code 0.
`_expect` now counts the lines it prints, and at the end the file fails
unless the count is `EXPECTED_CHECKS` (9: one per check, three for the
ram's). Shown with a throwaway change, reverted after: with
`body.cubes = piece.cubes` taken out of `FallingPiece.replace`, the file
exits with code 1 and ends (script errors' backtraces left out, long lines
cut):

```text
SCRIPT ERROR: Invalid call. Nonexistent function 'standing_cells' in base 'Nil'.
   at: _check_a_fallen_part_splits_again (res://tests/test_cubes_falling.gd:171)
SCRIPT ERROR: Invalid call. Nonexistent function 'standing_cells' in base 'Nil'.
   at: _check_a_ram_digs_at_the_contact (res://tests/test_cubes_falling.gd:301)
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
   at: _check_the_last_cube_of_a_falling_part (res://tests/test_cubes_falling.gd:367)
SCRIPT ERROR: Invalid access to property or key 'type' on a base object of type 'Nil'.
   at: _centre_of (res://tests/test_cubes_falling.gd:526)
FAIL  6 check lines ran of 9: a check stopped before its line, as on a script error
cubes falling: FAIL (6 failed)
```

Five check lines fail on their own conditions; the three checks stopped by
script errors print no line, and the count is what fails for them.

**Known behaviours**, as built, not changed by this task:

- A settled part dug without splitting stays frozen, and so does whatever
  rests on it: only a split wakes a settled part (D10).
- A part split off a falling body does not take on the body's collision
  exceptions. A light pole knocked over by the vehicle keeps its exception
  with the vehicle while it falls, but shot mid-fall, the part it splits
  into can hit the vehicle that knocked it.
- A batch takes a building's falling bodies after its standing pieces, in
  the order of their paths, that is, their names. The order is
  lexicographic, so `Part10` comes before `Part2`; it is stable from run to
  run.

The rams' tests on the fix (each exit code 0, its `PASS` line, no
`SCRIPT ERROR`): `test_cubes_falling.gd`, `test_cubes_split.gd`,
`test_debug_hangar_editor.gd`, `test_debug_hangar_loop.gd`,
`test_debug_hangar_stats.gd`, `test_m2_stage2.gd`, `test_m2_stage3.gd` and
`test_m2_stage6.gd` (the test files that name `_ram` or `rammed`).

The whole suite on the fix, `player_robot.gd` being shared:

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 659 s
```

No `FAIL <file>` line; every log ends in its `PASS` line, `test_stage6`'s
too; `check_physics_engine` printed `physics_engine setting: Jolt Physics`;
no log has a `SCRIPT ERROR` line; `test_cubes_falling.gd` printed its 9
`PASS` lines. The error and warning lines are the known ones, as in "Every
suite".

## Fragments retired

Date: 2026-12-29, same machine and engine as above. Plan 1b, Task 5, on
branch `31-cubes-closed` from `377aae9` (`31-falling-cubes`, Task 4 and its
fix round 1). Every run below is on the working tree of that branch before
the task's commit, whose scripts are the ones committed. Blender commands
use `blender` for `<blender-5.3-exe>` (Blender 5.3.1).

### What changed

- **The kit build cuts no fragments.** `art/kit/build_kit.py` loses the
  fragment pass and what only it used: `plan_cells`, `fragments_of`, the
  `Cell` class (its `bounds`, `extent` and `split`), the constants `CRUMB`,
  `SLIVER` and `CUT_MARGIN`, the `random` import, the fragment columns of
  `PIECES` (`big`, `crumble`, `tilt`, `seed`) and the fragment half of
  `export_piece`, which now exports the whole piece alone. `Cutter` stays for
  the cube pass; `cut(shape, material)` takes the cutting box as a bmesh, and
  its loop over the material slots is named `slot`, no longer shadowing
  `material`.
- **Each cube is closed.** After the scraps join their cubes, `close_holes`
  groups each cube's edges that have a face on one side only into connected
  sets. A set whose corners all lie within `GAP` (0.3 mm) of one line is a
  T-junction and covers itself; any other set is a hole, and
  `bmesh.ops.holes_fill` gives it a face, wound as the faces beside it, with
  the material and shading of the neighbour that lies most nearly in its
  plane. No vertex moves and no face is removed. The build prints the holes
  filled per piece.
- **The review's findings.** `Island.add_to` returns the faces bmesh refuses,
  and `cut_cell` prints each, with the piece, the cell, the face's index and
  its centre; none was printed in the full build. The module docstring's line
  of 124 characters is wrapped and its fragment bullet replaced. The `PLATE`
  comment ("The storage tank's shell is as thick but keeps its own literal")
  and `bm_lathe`'s refusal of a negative radius, a radius of 0 being a point
  on the axis, were already in place from #18 (`a70c071`, `76b12d0`); checked,
  not changed.
- **The fragment files are gone.** Every `game/data/models/kit/*_fragments.glb`
  and its `.import` file is deleted, and the `fragments` line and its
  `ext_resource` are removed from every `game/data/structures/*.tres` that
  had them (the kit's types).
- **The game's fragment code is gone.** Each symbol was grepped first:
  - `PieceType`: `fragments`, `fragment_parts`, `_fragment_parts` and
    `_transform_in` (used only by `fragment_parts`).
  - `Building`: `_scatter_fragments`, `_hemming`, `_fall_way`,
    `_has_room_beside`, `FRAGMENT_SPREAD`, `FRAGMENT_TOPPLE`, `ON_MIDDLE` and
    `_built_box`, all used only by the fragment path. `break_piece` scatters
    rubble for a piece without cubes, as it did for one without fragments.
    `add_piece` no longer makes a type's fragment parts.
  - `FallingPiece`: `spawn_fragment`, `is_fragment`, `MIN_FRAGMENT_MASS`,
    `hull_of` (its only other user was `fragment_parts`), the fragment branch
    of `_fall_on_layers`, the `is_fragment` tests in `_physics_process` and
    `_ride_robots`, and the fragment rest rule: `_trembles_in_place`,
    `STILL_WINDOWS`, `JAMMED_SPIN` and the `_window_*` fields, which only a
    fragment read.
  - `Layers.FRAGMENTS` (bit 32), which only `FallingPiece` used, and the
    other layers' docs that named it (`layers.gd`, outside the plan's Files
    list).
  - Doc lines that named the pre-cut fragments, also outside the Files list:
    `district_level.gd`, `impact_effects.gd`, `building_piece.gd` and
    `dev_run_options.gd`.
- **Kept, and why.** `CubeFragment` and everything named for the fragments of
  destroyed cubes (`Building.hold_fragments`, `CubeHits`), which are the
  cube rule's; `BuildingPiece.built_box()`, a different method from
  `Building._built_box`; `_scatter_rubble`, `RUBBLE_CHUNKS` and
  `RUBBLE_SIZE`, which break an M1 box (D12); `Layers.DEBRIS`, where falling
  pieces under `SMALL_DEBRIS` settle; `SurfaceNormals` and the `geometry`
  import in the build. Nothing used `hull_of` once `fragment_parts` was
  gone, so it went.
- **Dev scenarios.** `closed-tank`, `closed-water-tower` and
  `closed-container` join `EFFECT_TARGETS` and run as `effects-wall` does,
  for the captures below.

### The test

`tests/test_cubes_kit.gd` gains `_check_no_kit_type_has_fragments()` (two
lines: no `.tres` of `data/structures` names fragments; no
`*_fragments.glb` is left in `data/models/kit`) and
`_check_every_cube_is_closed()` (one line per piece). Its two-claim line on
the cube meshes is split into "there is a mesh for every cube" and "there is
no mesh for anything but a cube".

The closure check welds each cube's corners within `WELD` (0.1 mm), as the
plan says, leaves out triangles whose corners weld into fewer than three,
and asks that every stretch of every triangle's edge be covered by edges of
other triangles of the cube lying along it, an edge split by a T-junction
counting as covered. "Along it" and "a stretch" take a second allowance,
`GAP`: 0.3 mm, the one the build closes the cubes with, in the task's
commit; 0.15 mm since fix round 1 (below). With 0.1 mm for
all three the check reads the cut's own margin as holes: the cutting boxes
are grown by `CUT_GROW` (0.1 mm), so the cubes hold faces and slivers 0.1 mm
across, which a 0.1 mm weld half collapses, and the import moves corners by
a few thousandths of a millimetre (compression over each cube's box). A
sweep of the single allowance from 0.0001 mm to 0.5 mm found thousands of
open stretches from the import at the smallest, a shifting set of
0.1 mm artefacts in between, and one hole that stayed at every allowance from
0.03 mm up: the storage tank's `cell_0_3_6`. Each line also prints, as a
record, the edges shared by more than two triangles, which close a cube too.

The file has the count guard of Task 4's `test_cubes_falling.gd`: `CHECKS`
lines for the kit and `CHECKS_PER_TYPE` per type must all run. With a
throwaway copy that calls a method on `null` at the top of
`_check_no_kit_type_has_fragments`:

```text
SCRIPT ERROR: Invalid call. Nonexistent function 'no_such_method (via call)' in base 'Nil'.
   at: _check_no_kit_type_has_fragments (res://tests/_guard_demo.gd:184)
FAIL  249 check lines ran of 251: a check stopped before its line, as on a script error
cubes kit: FAIL (1 failed)
```

(exit code 1; the copy was deleted).

RED, before the build and the deletions, exit code 1:

```text
> godot --headless --path . -s res://tests/test_cubes_kit.gd
FAIL  no piece type of res://data/structures names fragments (naming them: barrier.tres, brick_wall.tres, ... window_wall.tres)
FAIL  no *_fragments.glb is left in res://data/models/kit (left: barrier_fragments.glb, barrier_fragments.glb.import, ...)
FAIL  storage_tank: every cube is closed (open stretches: 5 in 1 of 840 cubes, 1.0523 m; most in cell_0_3_6 5; edges in more than two triangles: 30 in 21 cubes)
cubes kit: FAIL (3 failed)
```

The plan expected `water_tower_tank` `cell_2_2_10` among the open cubes. It
is not open: its two surfaces (42 and 58 triangles) cover every edge, and two
of its edges are shared by four triangles each, so it is closed but not
manifold. With the 0.1 mm allowance for everything, the first RED run of the
check, before `GAP`, printed these instead (exit code 1):

| Piece | Open stretches | Cubes | Length | Most in |
|---|---|---|---|---|
| barrier | 25 | 2 of 12 | 0.0649 m | `cell_0_0_5` 16, `cell_0_0_0` 9 |
| concrete_wall | 74 | 6 of 72 | 1.5321 m | |
| floor_slab | 154 | 16 of 400 | 28.0029 m | |
| stairs | 2 | 2 of 94 | 0.0002 m | |
| storage_tank | 20 | 4 of 840 | 1.6992 m | `cell_11_0_6` 9, `cell_6_0_11` 5, `cell_0_3_6` 5, `cell_11_10_6` 1 |
| water_tower_tank | 11 | 4 of 672 | 2.2212 m | `cell_7_4_13` 4, `cell_7_2_0` 3, `cell_7_4_0` 3, `cell_13_9_7` 1 |

Every one of those but the storage tank's `cell_0_3_6` is gone at 0.03 mm and
above, with no change to the kit.

**The hole.** `cell_0_3_6` of the storage tank lies where the manhole's cap
meets the shell: the cap's inner face is the plane x = -2.8 m of the piece,
and the shell's line of vertices at angle pi lies in it. The exact boolean
dropped a flat five-sided face there, about 0.32 m by 0.38 m, four of its
edges steel and one on the cut face. The build's `close_holes` found that
hole and three smaller ones beside it, under `GAP` across but not along one
line, in `cell_0_1_5`, `cell_0_1_6` and `cell_0_3_5`.

GREEN, after the build, the import and the deletions, exit code 0 in 3.7 s:

```text
PASS  no piece type of res://data/structures names fragments (naming them: none)
PASS  no *_fragments.glb is left in res://data/models/kit (left: none)
PASS  storage_tank: every cube is closed (open stretches: 0 in 0 of 840 cubes, 0.0000 m; most in none; edges in more than two triangles: 32 in 21 cubes)
cubes kit: PASS
```

Open stretches per piece, at the task commit's allowances (`WELD` 0.1 mm,
`GAP` 0.3 mm; the same at fix round 1's 0.15 mm, below), with the edges
shared by more than two triangles:

| Piece | Cubes | Open before | Open after | Edges in more than two triangles, before / after |
|---|---|---|---|---|
| barrier | 12 | 0 | 0 | 18 in 1 cube / same |
| brick_wall | 72 | 0 | 0 | 0 / 0 |
| catwalk_deck | 192 | 0 | 0 | 0 / 0 |
| catwalk_leg | 38 | 0 | 0 | 0 / 0 |
| concrete_pillar | 36 | 0 | 0 | 0 / 0 |
| concrete_wall | 72 | 0 | 0 | 32 in 5 cubes / same |
| container | 402 | 0 | 0 | 0 / 0 |
| corrugated_roof | 200 | 0 | 0 | 0 / 0 |
| fence_panel | 24 | 0 | 0 | 0 / 0 |
| floor_slab | 400 | 0 | 0 | 97 in 17 cubes / same |
| light_pole | 17 | 0 | 0 | 8 in 1 cube / same |
| railing | 16 | 0 | 0 | 0 / 0 |
| stairs | 94 | 0 | 0 | 0 / 0 |
| steel_beam | 20 | 0 | 0 | 0 / 0 |
| steel_column | 9 | 0 | 0 | 0 / 0 |
| storage_tank | 840 | **5 in `cell_0_3_6`, 1.0523 m** | 0 | 30 in 21 cubes / 32 in 21 cubes |
| water_tower_leg | 96 | 0 | 0 | 0 / 0 |
| water_tower_roof | 272 | 0 | 0 | 0 / 0 |
| water_tower_tank | 672 | 0 | 0 | 16 in 5 cubes / same |
| window_wall | 72 | 0 | 0 | 0 / 0 |

### The kit build

```text
> blender -b --factory-startup -P ../art/kit/build_kit.py
real	9m41.218s
```

The cube pass took 579.4 s (`kit: cut into cubes in 579.4 s`), against the
plan's 6 to 8 min. One line per piece, as printed:

```text
brick_wall: 72 cubes (6348 triangles), cut in 3.5 s; 0 corners kept their own normal; holes filled: none
window_wall: 72 cubes (11960 triangles), cut in 4.1 s; 7 corners kept their own normal; holes filled: none
concrete_wall: 72 cubes (10832 triangles), cut in 3.7 s; 26 corners kept their own normal; holes filled: none
floor_slab: 400 cubes (24638 triangles), cut in 20.2 s; 204 corners kept their own normal; holes filled: none
concrete_pillar: 36 cubes (5604 triangles), cut in 2.4 s; 0 corners kept their own normal; holes filled: none
steel_beam: 20 cubes (9828 triangles), cut in 2.0 s; 0 corners kept their own normal; holes filled: none
steel_column: 9 cubes (4292 triangles), cut in 0.9 s; 0 corners kept their own normal; holes filled: none
stairs: 94 cubes (18498 triangles), cut in 12.8 s; 201 corners kept their own normal; holes filled: none
corrugated_roof: 200 cubes (50886 triangles), cut in 57.5 s; 54 corners kept their own normal; holes filled: none
railing: 16 cubes (4192 triangles), cut in 1.2 s; 14 corners kept their own normal; holes filled: none
fence_panel: 24 cubes (4618 triangles), cut in 1.5 s; 0 corners kept their own normal; holes filled: none
light_pole: cell_0_16_0 had invalid geometry, removed
light_pole: 17 cubes (4062 triangles), cut in 1.2 s; 176 corners kept their own normal; holes filled: none
barrier: 12 cubes (2144 triangles), cut in 0.9 s; 0 corners kept their own normal; holes filled: none
container: 402 cubes (69168 triangles), cut in 89.2 s; 77 corners kept their own normal; holes filled: none
storage_tank: 840 cubes (45370 triangles), cut in 118.1 s; 191 corners kept their own normal; holes filled: cell_0_1_5 1, cell_0_1_6 1, cell_0_3_5 1, cell_0_3_6 1
catwalk_deck: 192 cubes (48940 triangles), cut in 23.7 s; 68 corners kept their own normal; holes filled: none
catwalk_leg: 38 cubes (13398 triangles), cut in 6.2 s; 18 corners kept their own normal; holes filled: none
water_tower_leg: 96 cubes (26636 triangles), cut in 13.1 s; 19 corners kept their own normal; holes filled: none
water_tower_tank: 672 cubes (54652 triangles), cut in 155.2 s; 111 corners kept their own normal; holes filled: none
water_tower_roof: 272 cubes (21424 triangles), cut in 61.9 s; 120 corners kept their own normal; holes filled: none
```

No line named a face `Island.add_to` left out. The light pole's invalid
geometry line is the one `export_cubes` printed in plan 1a
(`cubes-stage-1.md`). After
`godot --headless --path . --import` (exit code 0, no error line), the only
model whose bytes changed is `storage_tank_cubes.glb`: every whole model and
every other cube model came out byte for byte as committed. The build also
rewrites `art/kit/kit.blend`, which it saves before cutting, so it holds the
modelled scene only; its bytes differ on every save, and it was restored
from the repository rather than committed.

### Files removed

- `game/data/models/kit/<piece>_fragments.glb` and
  `<piece>_fragments.glb.import` for each of the kit's pieces:
  `barrier`, `brick_wall`, `catwalk_deck`, `catwalk_leg`, `concrete_pillar`,
  `concrete_wall`, `container`, `corrugated_roof`, `fence_panel`,
  `floor_slab`, `light_pole`, `railing`, `stairs`, `steel_beam`,
  `steel_column`, `storage_tank`, `water_tower_leg`, `water_tower_roof`,
  `water_tower_tank` and `window_wall`.

### Checks rewritten

Each read code this task removed. None was weakened; each now asks the cube
rule's version of what it asked.

| Check | Before | After |
|---|---|---|
| `test_m2_stage4.gd` `GroundBreaker` (used by the workshop's collapse checks) | counted the falling bodies that were fragments (`body.is_fragment`) and asked for none | counts the falling bodies without cubes, or with none standing, and asks for none |
| `test_m2_stage4.gd` `_check_the_kit` | every kit and landmark type had a model and fragments, at least two, as many as the scene's `frag_*` meshes, all inside its box | every kit and landmark type has a model and a cube model, at least two cubes, all in its grid; the helper `_fragment_children` is gone |
| `test_m2_stage4.gd`, the district's pieces are the kit's, and the M1 house is not | `type.fragments == null` / `!= null` | `type.cube_model == null` / `!= null` |
| `test_m2_stage4.gd` `_check_a_framed_wall_falls_out_of_its_frame` | the one falling body was not a fragment | the one falling body holds every cube the cut left (64 of 72) |
| `test_m2_stage5.gd`, the two walls go as cube fragments | no falling body was a fragment | every falling body falls with its cubes |
| `test_m2_stage6.gd` `_check_light_props` | the rammed prop fell whole, not a fragment | the rammed prop falls with all its type's cubes, counted the frame it starts to fall (fence panel 24, light pole 17) |
| `test_m2_stage6.gd`, the catwalk leg knocked over | the leg fell whole, not a fragment | the leg falls with all its 38 cubes, counted right after `knock_over` |
| `test_m2_stage7_support.gd` `_check_a_fragment_riding_a_tank_does_not_crush_it`, now `_check_a_falling_piece_riding_a_tank_does_not_crush_it` | a 1.2 x 0.4 x 1.2 m box of 200 kg spawned with `FallingPiece.spawn_fragment` over the tank, on the fragments' layer: `PASS  a 200 kg fragment dropped on the tank's top is held there true (0.73 s), and the tank drives at the player for 5 s, 22.2 m: the fragment deals 0 (none), the tank's health goes 5280 to 5280 (unchanged), and the fragment ends 2.99 m up, held true, on layer 32` (`m2-stage-7.md`) | a piece of the M1 floor type, the same size and 200 kg, built alone in a building of its own over the tank and knocked over whole at once (`Building.knock_over`), falling as falling pieces do: `PASS  a falling piece of 200 kg (RIDER_MASS 200) dropped on the tank's top is held there true (0.82 s), and the tank drives at the player for 5 s, 22.2 m: the piece deals 0 (none), the tank's health goes 5280 to 5280 (unchanged), and the piece ends 3.00 m up, held true, on layer 64` |

The rider check keeps its rule, a falling body riding a driving tank does
not crush it, on the only falling bodies left. It no longer exercises the
fragments' layer, which is gone; the body moves to `ON_ROBOTS` (64) as soon
as it touches the tank, as every falling piece does.

### Every suite

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 602 s
```

No `FAIL <file>` line; every log ends in its `PASS` line, `test_stage6`'s
too; `check_physics_engine` printed `physics_engine setting: Jolt Physics`;
no log has a `SCRIPT ERROR` line. The error and warning lines are the known
ones, as in "Every suite": `ERROR: Unknown module type 'no_such_module'`
(twice), the hangar's save that does not build (twice) and the Jolt pin
joint bias warning (once). During the run the `closed-container` target was
retuned (below) and the rider check's line reworded; the tests that load
`DevRunOptions` (`test_m2_stage4.gd`, `test_m2_stage4b.gd`,
`test_m2_stage7_hold_fire.gd`) and `test_m2_stage7_support.gd` were run
again on the final scripts, each ending in its `PASS` line with exit code 0
and no `SCRIPT ERROR`.

### Captures

Taken with the scratch script of "Damage per cube", `<scratch>/hole_capture.gd`,
reading its targets from `DevRunOptions.EFFECT_TARGETS` and turning its
close camera out from the face shot at:

```text
> godot --path . --resolution 1600x900 -s <scratch>/closed_capture.gd -- closed-tank 30 <out>.png 2.5
> godot --path . --resolution 1600x900 -s <scratch>/closed_capture.gd -- closed-water-tower 30 <out>.png 3.0
> godot --path . --resolution 1600x900 -s <scratch>/closed_capture.gd -- closed-container 30 <out>.png 2.5
```

Native gameplay rendering, windowed at 1600 x 900, the game's lighting and
materials, the district without enemies: the player's vehicle stands where
the target says, fires every 6 physics frames after 30, the camera turned to
the point shot at; 150 physics frames later a camera 2.5 or 3 m out from the
point, a little to its side and above, takes the capture, the HUD hidden.
The container's target first aimed at the middle of its side, under the
vehicle gun's arc, which fired nothing; it aims 0.3 of the container's
height higher. Copied to `workspace/2026-12-25_scrap-arena/captures/`:

| Capture | Piece | Shots | Cubes standing | Cubes gone |
|---|---|---|---|---|
| `cubes-stage-2-closed-storage-tank.png` | `TankW0` `Tank`, storage tank | 30 | 840 to 833 | (2, 6, 10), (3, 6, 10), (3, 6, 11), (4, 6, 11), (5, 6, 11) on the near side; (2, 5, 1), (2, 5, 2) on the far side |
| `cubes-stage-2-closed-water-tower-tank.png` | `WaterTower` `Tank` | 30 | 672 to 667 | (6, 2, 12), (6, 2, 13), (6, 3, 13); (5, 9, 6), (5, 9, 7) inside, on its top |
| `cubes-stage-2-closed-container.png` | `ContainerW3` `Container0` | 30 | 402 to 395 | (4, 3, 12), (4, 3, 13), (4, 4, 12), (4, 4, 13), (3, 4, 14), (4, 4, 14) on the near side; (0, 2, 13) on the far side |

The water tower's run is not exactly repeatable: a first run left 668 of its
cubes standing, the one kept 667.

Looked at, each, for a slit or a speck of sky along a cube's edge:

- **Storage tank.** A band five cubes long through the shell beside the
  ladder, the tank's inside seen through it, lit violet. Its edges are the
  cubes' cut faces, dark, outlined, straight; no light shows along them. On
  the far side, the two far cubes gone make a square opening onto the yard,
  a cube's size, with the far shell's cut faces round it. A dashed outline
  runs level round the shell above the hole, at a layer of cells; it is
  drawn, not a gap: no sky shows in it, and the build filled holes only in
  cells at x index 0, on the tank's other side.
- **Water tower's tank.** A doorway three cubes high through the tank's wall
  over the gallery, the tank's floor and back wall seen inside; its edges
  dark and straight, with no light along them. The same dashed level outline
  runs round the tank above the gallery's rail. The sky shows only round the
  tower, not through any cube's edge.
- **Container.** A hole of six cubes at the top of the yard side, through
  the top rail, the corrugated inner face of the far side seen through it;
  in that far side, one cube gone (0, 2, 13) shows the district's wall and
  the ground behind as a square, a whole cube, with its cut faces round it.
  No slit along the corrugations or the rail's cut.

No slit or speck of sky shows through a cube's edge in any of the three.
The dashed level outlines are a matter for the owner's look at the play
test, not a hole; they were not compared with a capture before this task.

### Fix round 1

The task review found the closure check too loose: with `GAP` at 0.3 mm an
edge within 0.3 mm of another counted as covered and an open stretch under
0.3 mm as none, so a slit up to 0.3 mm wide passed, against the plan's
0.1 mm.

- **The check's `GAP` is 0.15 mm** (`tests/test_cubes_kit.gd`), its comment
  carrying the sweep. With `WELD` at 0.1 mm on the committed kit, the
  test's `GAP` set by a throwaway copy:

  | `GAP` | Open stretches |
  |---|---|
  | 0.10 mm | barrier 25 in 2 cubes, concrete_wall 74 in 6, floor_slab 142 in 16, stairs 2 in 2, storage_tank 15 in 3, water_tower_tank 11 in 4; `cubes kit: FAIL (6 failed)` |
  | 0.125 mm | none; `cubes kit: PASS` |
  | 0.15 mm | none; `cubes kit: PASS` |
  | 0.20 mm | none; `cubes kit: PASS` |
  | 0.30 mm | none; `cubes kit: PASS` |

  The reviewer's sweep found the same at 0.10 mm and none at 0.15, 0.20 and
  0.30 mm. 0.15 mm is the value the ruling took. The storage tank's
  stretches at 0.10 mm are in `cell_11_0_6`, `cell_6_0_11` and
  `cell_11_10_6`, none of them a cell the build filled.
- **The build's `GAP` stays 0.3 mm.** It only decides which boundary sets
  `close_holes` fills; its comment now says the guard is the test's tighter
  allowance. The kit was not rebuilt. `Island.add_to`'s loop variable in
  `cut_cell` is renamed `face_centre`, no longer shadowing the cell's
  `centre`; a rename with no change to the output, not rebuilt either.
- **The rider check asserts the rider's mass**
  (`is_equal_approx(rider.mass, RIDER_MASS)`), as crush damage scales with
  it.
- **Edges in more than two triangles: measured, not removed.** The plan's
  Known-costs row "non-manifold edges in some cubes (for example
  `water_tower_tank` `cell_2_2_10`)" is recorded, not fixed. Step 1's check
  reads "closed" as covered, and an edge shared by more than two triangles is
  covered. The outcome, as nora-game-designer, the plan's author, ruled and
  the plan's row now says: the cubes are closed under Step 1's definition;
  the only real holes were the storage tank's, in `cell_0_3_6` and beside it
  in `cell_0_1_5`, `cell_0_1_6` and `cell_0_3_5`, and they are filled; edges
  in more than two triangles remain, per piece in the table of "The test"
  above (barrier 18 in 1 cube, concrete_wall 32 in 5, floor_slab 97 in 17,
  light_pole 8 in 1, storage_tank 30 in 21 before the fill and 32 in 21
  after, water_tower_tank 16 in 5, every other piece 0, before and after);
  strictly manifold cubes, every edge in exactly two triangles, are left open
  until something uses a cube's mesh as a solid (a mesh collision shape, a
  volume taken from the mesh, or a boolean cut).
- **Why the storage tank's count went from 30 to 32.** Comparing each cell of
  the `storage_tank_cubes.glb` committed at `377aae9` with the new one, with
  the check's weld, only two cells differ: `cell_0_3_6`, from 5 open
  stretches and 1 edge in more than two triangles to none open and the same
  1, and `cell_0_3_5`, from 2 such edges to 4, its triangles from 180 to 182.
  The hole the build filled in `cell_0_3_5` was a sliver on the cell's +z
  face, in the manhole cap's plane, 0.1 mm across (the cut's margin); its two
  new triangles share two edges with faces already there once welded, one
  0.02 m long and one 0.1 mm, which then lie in four triangles each.
- **The dashed level lines** round the storage tank and the water tower's
  tank are the outline shader at the cubes' seams and predate this task:
  plan 1a's `cubes-stage-1-closeup-tank-a-fixed.png`
  (`workspace/2026-12-25_scrap-arena/captures/`) shows the same dashed
  lines, level round the whole tank, before any hole and before Task 5.

```text
> godot --headless --path . -s res://tests/test_cubes_kit.gd
PASS  storage_tank: every cube is closed (open stretches: 0 in 0 of 840 cubes, 0.0000 m; most in none; edges in more than two triangles: 32 in 21 cubes)
cubes kit: PASS
> godot --headless --path . -s res://<the guard copy>
FAIL  249 check lines ran of 251: a check stopped before its line, as on a script error
cubes kit: FAIL (1 failed)
> godot --headless --path . -s res://tests/test_m2_stage7_support.gd
PASS  a falling piece of 200 kg (RIDER_MASS 200) dropped on the tank's top is held there true (0.82 s), and the tank drives at the player for 5 s, 22.2 m: the piece deals 0 (none), the tank's health goes 5280 to 5280 (unchanged), and the piece ends 3.00 m up, held true, on layer 64
m2 stage 7 support: PASS
```

Exit codes 0, 1 (the copy, deleted) and 0; no `SCRIPT ERROR` but the
copy's own. Every closure line of the kit test passes at 0.15 mm, with the
same counts of edges in more than two triangles as at 0.3 mm. The whole
suite was not run again: only tests and comments changed.

## Scale bench on the rules

Date: 2026-12-29, same machine and engine as above. Plan 1b, Task 6, on
branch `31-scale-gate` from `3a658ba` (`31-cubes-closed`, Task 5 and its fix
round 1). Every run below is on the working tree of that branch before the
task's commit; the scripts committed are the ones run, except where a
paragraph says a run came before a named change. Commands use `godot` for
`<godot-4.8-console-exe>` and run from `projects/scrap-arena/game`.

### What changed

- **`collapse` cuts.** At the phase's first frame every piece of the tower's
  ground storey loses its middle layer of cubes, the cells whose `y` is
  `ScaleBench.middle_layer(type)` (the mean of the lowest and highest cell
  rows), by `damage_cell(cell, INF)`, all in one `Building.batch`, in place of
  `break_piece`. The batch splits each piece, the parts above fall, and the
  phase's line gives the cut's time with the cubes and pieces it took
  (`cut us … (48 cubes of 8 pieces, in one batch)`).
- **`dig` goes through the rules.** Each piece cube is taken by
  `damage_cell(cell, INF)`, so the cube is thrown as a fragment, the piece
  splits if it comes apart and the support pass runs. A piece freed or
  queued for freeing by an earlier cut is dropped from the dig's list.
- **`burst`, a new phase after `dig`.** The camera stands `EYE_HEIGHT` above
  the first street crossing east of the dig's whose `BURST_RADIUS` (40 m)
  circle does not meet the dig's `DIG_RADIUS` circle, looking north
  (`_burst_crossing`), so the pieces round it are whole. At the phase's first
  frame and every `BURST_INTERVAL` (0.5 s) of the frames' time after, the
  bench's generator, seeded with `SEED`, picks a standing piece whose middle
  is within 40 m of that crossing and which has more than `BURST_CUBES` (20)
  cubes standing, then one of its standing cells; the 20 standing cells
  nearest that cell (ties in the order of the type's cubes) are taken by
  `damage_cell(cell, INF)` in one `Building.batch`. The candidates are
  gathered again at each burst from the current pieces of the buildings near
  the crossing, parts included. The line gives the bursts' mean and slowest
  time in µs and their count.
- **The report.** Every phase's line gives its slowest frame's index
  (`max 17.147 (frame 7)`) and the most falling parts at once in the
  buildings that dropped any (`falling parts at most 102`). `dig` and
  `burst` give the support pass's time per call, mean and slowest
  (`support pass us mean 146 | max 299 (190)`, the count last): `Building`
  has a static `timing_support` switch and `support_pass_us` list, and its
  `_collapse` times `SupportGraph.settle` when the switch is on. The pass's
  logic is unchanged. The line and the memory line move to their own script,
  `scripts/bench/scale_bench_report.gd` (`ScaleBenchReport`), the plan's
  deferred finding, with `mean`, `percentile` and `rebuilds`.
- **`--log-slow-frames`.** `scripts/bench/slow_frame_log.gd`
  (`SlowFrameLog`) notes every frame and keeps a line for each over
  `SLOW_FRAME_MS` (25.0 ms): its index, its end in seconds into the phase,
  its time, `Performance.TIME_PROCESS` and `TIME_PHYSICS_PROCESS`, the
  physics steps since the frame before (`Engine.get_physics_frames`), the
  viewport's CPU and GPU render times
  (`RenderingServer.viewport_set_measure_render_time`) and the pipelines
  compiled since the frame before, by kind
  (`RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS`, `_MESH`, `_SURFACE`,
  `_DRAW`, `_SPECIALIZATION`). `ScaleBench` prints each phase's lines after
  its line; `DevRunOptions` takes the option beside `--bench-collapse`
  (`--bench-collapse --log-slow-frames`) and prints the lines after its
  report, each frame indexed among the recorded frames and timed from the
  break. The option without `--bench-collapse` is refused with a message.
- **What `TIME_PROCESS` and `TIME_PHYSICS_PROCESS` are.** They are not a
  frame's own. A scratch probe (`<scratch>/perf_probe.gd`, headless, 60
  frames a second) spun 40 ms in the process of frame 30: that frame took
  45.55 ms, `TIME_PROCESS` read 0.00 ms until frame 59 and then 45.53 ms
  for the next second, then 15.02 ms. The engine sets each once a second to
  the most a frame's process, or a physics step with its physics process,
  took in the second before. The slow-frame line names them so
  (`last second's most: process … ms, physics process … ms`). The first set
  of logged runs printed them as `process` and `physics process` and was run
  again after the change; the gate's three runs and the capture run do not
  print these lines and were not.
- **The guards and cleanups** the plan lists were already in place from
  plan 1a and issue #18: `size_problem` refuses a city under
  `LOT + 2 * STREET` (64 m), which covers `STREET + LOT`; the chunk count is
  asked of the ground (`GroundGrid.chunk_count`); the test's `_box_of`
  calls the bench's `box_of`. The test gains a check that a 51 m city
  (`STREET + LOT - 1`) is refused.

Two changes outside the plan's list of files, each with its own test or
timing below: `Building.add_piece` places a piece before it enters the tree
(a Task 3 defect the 1 km city showed), and `PieceType` reads each cube's
arrays from the GPU once (carried item 3). `PieceView.Shared` takes the
arrays from `PieceType.cube_arrays`.

### The test

`tests/test_scale_bench.gd`, `city_size` 120 m, with `EXPECTED_CHECKS = 42`:
the run fails unless every check line ran. New and rewritten checks:

- a city of 51 m is refused;
- each phase returns its slowest frame's index, which is that of its largest
  frame time, and its peak of falling parts;
- `collapse`: every ground-storey piece of the tower splits at the first
  frame and none breaks then (`piece_split`, `piece_broken`); each keeps
  only cubes below its middle layer, and its parts, of its `origin_id`, only
  cubes above; the tower has falling parts of each ground-storey
  `origin_id`; the camera is 60 m away; the phase's peak of falling parts is
  at least the falling pieces at its end;
- `dig`: some piece outside the tower has lost cubes through
  `damage_cell`, and those cubes were thrown as fragments (each
  `CubeFragment` entering the tree is matched to its cube's mesh);
- `burst`: the bursts are one at the first frame and one each 0.5 s of the
  frames' time after, each timed; each takes 20 cells of one piece whose
  middle is within 40 m of the crossing and which had more than 20 standing,
  in one batch, one redraw of its view, and the cells no longer stand;
- the report line gives the slowest frame's index, the peak of falling parts
  and the bursts' times (on a made-up result);
- a frame over 25 ms is logged with every counter named and one under it is
  not.

RED, before the bench had any of it (the test does not parse; the first and
last lines of the errors):

```text
> godot --headless --path . -s res://tests/test_scale_bench.gd
SCRIPT ERROR: Parse Error: Cannot find member "BURST_INTERVAL" in base "ScaleBench".
   at: GDScript::reload (res://tests/test_scale_bench.gd:262)
…
SCRIPT ERROR: Parse Error: Identifier "ScaleBenchReport" not declared in the current scope.
   at: GDScript::reload (res://tests/test_scale_bench.gd:294)
…
SCRIPT ERROR: Parse Error: Cannot find member "SLOW_FRAME_MS" in base "ScaleBench".
   at: GDScript::reload (res://tests/test_scale_bench.gd:311)
ERROR: Failed to load script "res://tests/test_scale_bench.gd" with error "Parse error".
exit 1
```

GREEN, on the scripts committed:

```text
> godot --headless --path . -s res://tests/test_scale_bench.gd
PASS  the city has a ground grid, in the tree, with no cell removed
PASS  the ground's corner is at (-city_size / 2, 0, -city_size / 2), so the city is centred on the origin (at (-60.0, 0.0, -60.0))
PASS  the ground spans the city's 240 columns along each side
PASS  the ground is 64 chunks, 8 along each side (64)
PASS  a city of 120 m, or of the least side with a lot, 64 m, can be built
PASS  a city too small for a lot between two streets is reported (a city 63.0 m wide has no lot: it needs 64.0 m at least (a lot between two streets))
PASS  a city under STREET + LOT, 51 m, is refused (a city 51.0 m wide has no lot: it needs 64.0 m at least (a lot between two streets))
PASS  the street along the city's west edge is asphalt and the lots are concrete
PASS  one building on each of the 4 lots (4 built)
PASS  every building's bounds centre on its lot, standing on the ground (off: )
PASS  the tower is one of the city's buildings
PASS  the tower stands on the lot nearest the origin (at (24.0, 24.0))
PASS  the tower is its 102 placements, 10 storeys of 5.0 m and a roof (102 pieces, 50.5 m high)
PASS  every piece of the tower stands on the ground or rests on another
PASS  every piece of the city is drawn from its cubes (0 not)
PASS  drive returns a time and a count of draw calls for each of its 30 frames (30 and 30)
PASS  drive returns its rebuild times
PASS  drive returns the index of its slowest frame (26, expected 26) and its peak of falling parts (0)
PASS  during the drive the camera is 2 m above a street (at (-48.51919, 2.0, -54.0))
PASS  the drive moves east along the loop's north side at DRIVE_SPEED over the frames' time (5.48 m, at (-48.51919, 2.0, -54.0), expected (-48.51919, 2.0, -54.0))
PASS  collapse returns a time and a count of draw calls for each of its 30 frames (30 and 30)
PASS  collapse returns its rebuild times
PASS  collapse returns the index of its slowest frame (1, expected 1) and its peak of falling parts (102)
PASS  every piece of the tower's ground storey splits at the collapse's first frame, and none breaks then (8 of 8 split then; broke: )
PASS  each is cut at its middle layer of cubes: it keeps only cubes below it, and its parts, of its origin_id, only cubes above (wrong: )
PASS  after the collapse the tower has falling parts whose origin_id is a ground-storey piece's, for each of them (8 of 8)
PASS  during the collapse the camera is 60 m from the tower (60.00 m)
PASS  after the collapse the tower has falling pieces, which the phase's peak of falling parts counts (102 falling, peak 102, 8 of 102 standing)
PASS  dig returns a time and a count of draw calls for each of its 30 frames (30 and 30)
PASS  dig returns its rebuild times
PASS  dig returns the index of its slowest frame (16, expected 16) and its peak of falling parts (102)
PASS  after the dig some piece outside the tower has lost cubes through damage_cell, thrown as fragments (5 pieces dug, 5 lost cubes thrown, 0 splits)
PASS  after the dig the ground has removed cells (5)
PASS  the dig times its piece rebuilds and its chunk rebuilds (6 and 5)
PASS  the dig removes 60 a second over its 0.196 s, within a cube of half each of the 11.8 owed (6 cubes of pieces, 5 cells of the ground)
PASS  burst returns a time and a count of draw calls for each of its 30 frames (30 and 30)
PASS  burst returns its rebuild times
PASS  burst returns the index of its slowest frame (8, expected 8) and its peak of falling parts (111)
PASS  a burst at the phase's first frame and one each 0.5 s after, each timed (1 bursts over 0.198 s, 1 due, 1 timed)
PASS  each burst takes 20 cubes of one piece within 40 m of the camera, which loses them in one batch, one redraw (1 bursts, 1 pieces looked at; wrong: )
PASS  a phase's report line gives its slowest frame's index, its peak of falling parts and its bursts' times (burst: frame ms (4 frames) mean 13.125 | p50 9.000 | p95 31.500 | max 31.500 (frame 2) | draw calls p95 4 | falling parts at most 7 | piece rebuild us none | chunk rebuild us none | bursts us mean 200 | max 300 (2))
PASS  a frame over 25 ms is logged with its index, its time, the process and physics times, the physics steps, the render times and the pipeline compilations, and one under it is not (slow frame 3 at 0.25 s: 30.0 ms | last second's most: process 0.16 ms, physics process 433.75 ms | physics steps 0 | render cpu 0.00 ms, gpu 0.00 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0)
scale bench: PASS
exit 0
```

The guard, shown with a throwaway copy of the test (`tests/_guard_demo.gd`,
deleted with its `.uid` after) whose `_check_the_report` calls a method on
null before its line:

```text
SCRIPT ERROR: Cannot call method 'call' on a null value.
   at: _check_the_report (res://tests/_guard_demo.gd:291)
FAIL  41 check lines ran of 42: a check stopped before its line, as on a script error
scale bench: FAIL (1 failed)
exit 1
```

### A piece added later in a frame met the pieces before it at the origin

The first trial run at 1000 m cut nothing at the collapse:
`cut us 8 (0 cubes of 0 pieces, in one batch)`. The tower had no
ground-storey piece: none of its pieces stood on the ground. A scratch count
(`<scratch>/ground_count.gd`) of the buildings with a piece on the ground:
at 120 m and 300 m every building; at 1000 m 360 of 361, the tower the one
without.

The cause: `Building.add_piece` added the piece to the tree and then set its
`global_position`. A body moved once in the tree is moved in the physics only
when the scene's transforms are next flushed, so every piece added in the
same frame stood, for the physics, at its building's origin. The tower is
built after the lots round the city's centre, and its building's origin is
its lot's centre, near the world's origin, where the earlier lots' buildings
are also centred, so `CubeContacts.ground_cells`'s near-box query met 32
(`NEAR_BODIES`) bodies of other lots' pieces and its rays gave up after
`PIECES_UNDER` (8) pieces. Two physics frames later the same query found the
ground. `add_piece` now sets the piece's `position` before `add_child`.

`tests/test_cubes_support.gd` gains
`_check_pieces_placed_earlier_are_not_met_at_the_origin`: `PIECES_UNDER`
floor slabs, each in its own building at x -40 + 11 i, z 30, then a pillar in
a building at the origin, in the same frame; the pillar's four bottom cubes
must be on the ground. RED, with `add_piece` as it was:

```text
FAIL  a pillar built on the origin after 8 slabs placed away from it in the same frame has its 4 bottom cubes on the ground ([])
cubes support: FAIL (1 failed)
exit 1
```

GREEN, with the fix: the check passes with
`[(0, 0, 0), (1, 0, 0), (0, 0, 1), (1, 0, 1)]`, every other check of the file
too, and `cubes support: PASS`, exit 0. The district's support fixture check
(each of its 127 pieces rests on the same pieces as the box graph had it) is
unchanged. After the fix the count at 1000 m is 361 of 361 and the tower's
ground storey is 8 pieces. A scratch repro (`<scratch>/stale_repro.gd`)
without the fix: 4 slabs before the pillar leave it on the ground; 8, 9, 12,
20 and 40 do not. With it, all do. A check at 168 m and 272 m in
`test_scale_bench.gd` did not show the defect without the fix and was not
kept.

### Cube arrays read once (carried item 3)

`PieceView.Shared` read each cube mesh's arrays back from the GPU
(`surface_get_arrays`) to build the piece's view, and `PieceType._measure_cubes`
read them all again to measure each cube's material. `PieceType.cube_arrays`
now reads a cube's arrays once and measures its material from that read;
`_measure_cubes` reads only the cubes not yet read. A scratch timing over the
city's 15 types, rendered (`<scratch>/time_measure.gd`):

| | `cube_pieces` | first read (`Shared`) | `_measure_cubes` | one read alone |
|---|---|---|---|---|
| before | 762.4 ms | 731.5 ms | 356.3 ms | 623.6 ms |
| after | 773.8 ms | 784.0 ms | 8.4 ms | 655.0 ms |

The first read plus the measure goes from about 1088 ms to about 792 ms; the
water tower's tank's second read from 102.4 ms to 3.0 ms, the floor slab's
from 53.5 ms to 1.5 ms. Behaviour is the same: a scratch comparison
(`<scratch>/same_materials.gd`) over 21 types and 4228 cubes found 0 cubes
whose material differs from the old reading.

### Checks rewritten

- `test_scale_bench.gd`, the collapse: it asserted that every ground-storey
  piece breaks at the first frame, that none stands on the ground after, and
  that the tower has falling pieces. The collapse no longer breaks pieces,
  and the lower half of each cut piece stays on the ground; the check now
  asserts that each splits at the first frame at its middle layer, that none
  breaks, which cubes each keeps and each part holds, and that parts of
  every ground-storey piece fall (above).
- `test_scale_bench.gd`, the dig: it asserted that some piece has fewer
  standing cubes than its type. It now asserts that some piece outside the
  tower lost cubes and that those cubes were thrown as fragments, which the
  old assertion did not look at.

The rewritten checks assert the new behaviour in more detail than the old
ones asserted the old; none was dropped.

### Every suite

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 599 s
```

No `FAIL <file>` line; every log ends in its `PASS` line, `test_stage6`'s
too; `check_physics_engine` printed `physics_engine setting: Jolt Physics`;
no log has a `SCRIPT ERROR` line. The error and warning lines are the known
ones: `ERROR: Unknown module type 'no_such_module'` (twice), the hangar's
save that does not build (twice) and the Jolt pin joint bias warning (once).
The suite ran after the burst's crossing was settled; `slow_frame_log.gd`'s
wording changed while it ran, before `test_scale_bench.gd`'s turn, and that
test was also run alone after it (the GREEN above).

### The machine

Recorded at 19:22, before the runs, with `Get-Process`, a 5 s sample of each
process's CPU time and `nvidia-smi`: the CPU 32 to 47 % busy over its 20
threads. The busiest: two Git Bash processes running other Claude Code
sessions' hook scripts (about 6.6 % each), the Razer game manager service
(about 5 %), VS Code (about 5 %), Microsoft Defender (2 to 5 %). Running
with little CPU: Discord, Steam, the Epic Games launcher, Spotify, Chrome,
Edge, OneNote, Malwarebytes, the Xbox services and **the NVIDIA overlay
(five `NVIDIA Overlay` processes, running since 25/12)**. The GPU, an RTX
4070 with 12282 MiB, was 10 % busy with 1744 MiB in use, by the desktop and
those programs.

Other sessions on the machine started headless Blender jobs
(`blender -b --factory-startup -P …verify_base.py`) from time to time. The
runs were started by a script that waits until no other Godot or Blender
process runs, then starts one run, one after the other; a sampler listed any
other Godot or Blender process every 3 s, and from the capture run on a
second sampler read the CPU's load every 2 s. What each run shared the
machine with is said beside it.

**A first attempt at the three runs was set aside, and it is reported in
full here.** Its runs started at 19:22:46, 19:23:38 and 19:24:32. The first
two ended with exit code 0; the third was stopped by hand at 19:25:16, after
its collapse. (This section said before that the attempt was stopped after its
first run. The second run had ended too, and nobody had read it.)

It was set aside for a defect of the bench: the first run's burst made 9
bursts over 8.2 s, not 17, because few pieces within 40 m of the dig's
crossing, where the burst then stood, still had more than 20 cubes standing
after the collapse and the dig (9 in a headless run of the same phases, none
after the burst), and it ran out of them. The second run's burst made one. The
burst was moved to its own crossing (above) and the three runs were started
again, at 19:31:03. **No target was missed in what these runs measured:**

| Run | Load (s) | Drive p95, max | Collapse p95, max | Dig p95, max | Burst p95, max | Bursts |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 15.81 | 9.599, 17.147 | 9.606, 34.753 | 10.064, 14.694 | 8.863, 20.685 | 9 |
| 2 | 16.82 | 9.817, 79.308 | 9.986, 44.378 | 13.061, 24.502 | 9.138, 22.419 | 1 |
| 3, stopped | 16.34 | 9.757, 100.535 | 10.066, 36.926 | not made | not made | none |

Frame times in ms. The bursts of runs 1 and 2 are not the phase's work, so
their p95 says little. What else ran beside these runs was not sampled. In
full:

Run 1:

```text
load: 15.81 s from start to the first frame drawn (before the build 1.61 s, build 13.79 s, first frame 0.41 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.513 | p50 7.369 | p95 9.599 | max 17.147 (frame 7) | draw calls p95 3849 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.668 | p50 7.340 | p95 9.606 | max 34.753 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 18002 (48 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 7.277 | p50 6.871 | p95 10.064 | max 14.694 (frame 895) | draw calls p95 3487 | falling parts at most 21 | piece rebuild us mean 1456 | max 4754 (262) | chunk rebuild us mean 1354 | max 3361 (261) | dig expected 523.9 cubes (60 a second over 8.73 s), removed 262 cubes of pieces and 261 cells of the ground | support pass us mean 146 | max 299 (190)
memory after the dig: static 540.3 MB, video 244.4 MB (textures 135.4 MB, buffers 93.9 MB)
burst: frame ms (1200 frames) mean 6.845 | p50 6.507 | p95 8.863 | max 20.685 (frame 1) | draw calls p95 3836 | falling parts at most 9 | piece rebuild us none | chunk rebuild us none | bursts us mean 2474 | max 5184 (9) | support pass us mean 99 | max 277 (16)
memory after the burst: static 539.2 MB, video 244.2 MB (textures 135.4 MB, buffers 93.7 MB)
```

Run 2:

```text
load: 16.82 s from start to the first frame drawn (before the build 1.88 s, build 14.50 s, first frame 0.44 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.636 | p50 7.457 | p95 9.817 | max 79.308 (frame 2) | draw calls p95 3844 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.741 | p50 7.318 | p95 9.986 | max 44.378 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 22480 (48 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 8.546 | p50 7.946 | p95 13.061 | max 24.502 (frame 928) | draw calls p95 3487 | falling parts at most 21 | piece rebuild us mean 1505 | max 6181 (307) | chunk rebuild us mean 1500 | max 4564 (307) | dig expected 615.3 cubes (60 a second over 10.26 s), removed 307 cubes of pieces and 307 cells of the ground | support pass us mean 141 | max 424 (238)
memory after the dig: static 540.8 MB, video 244.5 MB (textures 135.4 MB, buffers 94.1 MB)
burst: frame ms (1200 frames) mean 6.709 | p50 6.302 | p95 9.138 | max 22.419 (frame 1) | draw calls p95 3264 | falling parts at most 3 | piece rebuild us none | chunk rebuild us none | bursts us mean 1931 | max 1931 (1) | support pass us mean 39 | max 39 (1)
memory after the burst: static 539.2 MB, video 244.5 MB (textures 135.4 MB, buffers 94.0 MB)
```

Run 3, as far as it went:

```text
load: 16.34 s from start to the first frame drawn (before the build 1.73 s, build 14.14 s, first frame 0.47 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.647 | p50 7.546 | p95 9.757 | max 100.535 (frame 2) | draw calls p95 3841 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.823 | p50 7.456 | p95 10.066 | max 36.926 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 20328 (48 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
```

**Which runs count for the gate.** Only the three under "Fix round 1: the tower
cut to the ground", "The three runs (the gate)". The three just below were made
as the gate and became the "settle" when that round changed the cut (see "The
gate"). The logged runs under each "Slow frames" are diagnostics.

### The three runs (the gate)

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn
```

19:31:03 to 19:33:45, each run straight after the one before; no other
Godot or Blender process ran. Each run prints the same header:

```text
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4070
scale bench: a city of 1000 m, 361 lots of 40 m, streets 12 m, seed 2812
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
city: 7536 pieces, 619016 cubes, 3969 chunks
```

Run 1:

```text
load: 17.02 s from start to the first frame drawn (before the build 1.74 s, build 14.82 s, first frame 0.45 s)
drive: frame ms (1200 frames) mean 8.485 | p50 8.275 | p95 11.154 | max 102.327 (frame 2) | draw calls p95 3793 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 9.043 | p50 8.309 | p95 13.878 | max 37.519 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 19586 (48 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 8.707 | p50 7.985 | p95 13.914 | max 59.265 (frame 8) | draw calls p95 3495 | falling parts at most 21 | piece rebuild us mean 1539 | max 6731 (311) | chunk rebuild us mean 1546 | max 3350 (313) | dig expected 626.9 cubes (60 a second over 10.45 s), removed 311 cubes of pieces and 313 cells of the ground | support pass us mean 153 | max 528 (223)
memory after the dig: static 540.9 MB, video 244.5 MB (textures 135.4 MB, buffers 94.1 MB)
burst: frame ms (1200 frames) mean 6.699 | p50 6.358 | p95 8.714 | max 18.668 (frame 1) | draw calls p95 3621 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2832 | max 4905 (17) | support pass us mean 180 | max 365 (27)
memory after the burst: static 542.9 MB, video 249.8 MB (textures 135.4 MB, buffers 99.3 MB)
```

Run 2:

```text
load: 16.24 s from start to the first frame drawn (before the build 1.76 s, build 14.04 s, first frame 0.44 s)
drive: frame ms (1200 frames) mean 7.633 | p50 7.602 | p95 10.355 | max 16.862 (frame 2) | draw calls p95 3852 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.497 | p50 7.349 | p95 8.772 | max 42.716 (frame 238) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 16021 (48 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 7.349 | p50 6.670 | p95 11.297 | max 16.830 (frame 1062) | draw calls p95 3487 | falling parts at most 21 | piece rebuild us mean 1489 | max 5204 (265) | chunk rebuild us mean 1376 | max 3863 (264) | dig expected 529.1 cubes (60 a second over 8.82 s), removed 265 cubes of pieces and 264 cells of the ground | support pass us mean 145 | max 297 (200)
memory after the dig: static 540.4 MB, video 244.4 MB (textures 135.4 MB, buffers 93.9 MB)
burst: frame ms (1200 frames) mean 6.622 | p50 6.310 | p95 9.298 | max 17.358 (frame 1) | draw calls p95 3623 | falling parts at most 9 | piece rebuild us none | chunk rebuild us none | bursts us mean 2654 | max 6707 (16) | support pass us mean 173 | max 273 (26)
memory after the burst: static 542.3 MB, video 249.9 MB (textures 135.4 MB, buffers 99.4 MB)
```

Run 3:

```text
load: 15.69 s from start to the first frame drawn (before the build 1.73 s, build 13.51 s, first frame 0.44 s)
drive: frame ms (1200 frames) mean 7.658 | p50 7.414 | p95 9.697 | max 93.747 (frame 2) | draw calls p95 3802 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.907 | p50 7.653 | p95 10.453 | max 32.397 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 18172 (48 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 7.349 | p50 6.834 | p95 10.459 | max 24.049 (frame 1) | draw calls p95 3487 | falling parts at most 21 | piece rebuild us mean 1441 | max 6988 (265) | chunk rebuild us mean 1289 | max 4479 (264) | dig expected 529.1 cubes (60 a second over 8.82 s), removed 265 cubes of pieces and 264 cells of the ground | support pass us mean 146 | max 414 (200)
memory after the dig: static 540.4 MB, video 244.4 MB (textures 135.4 MB, buffers 93.9 MB)
burst: frame ms (1200 frames) mean 6.344 | p50 6.282 | p95 7.925 | max 17.330 (frame 1) | draw calls p95 3618 | falling parts at most 9 | piece rebuild us none | chunk rebuild us none | bursts us mean 2721 | max 5966 (16) | support pass us mean 189 | max 319 (22)
memory after the burst: static 542.3 MB, video 249.9 MB (textures 135.4 MB, buffers 99.4 MB)
```

No line in any run reports an error: no Jolt limit, no
`Too many instances using shader instance variables`, no `ERROR` or
`WARNING` line at all.

### Against plan 1a

Plan 1a's three runs ("Scale bench" in `cubes-stage-1.md`) and this task's,
p95 and max in ms, the slowest frame's index in brackets where the line
gives it:

| Run | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 | Drive max | Collapse max | Dig max | Burst max |
|---|---|---|---|---|---|---|---|---|---|
| plan 1a, 1 | 6.97 | 10.304 | 10.887 | 8.125 | | 97.153 | 41.831 | 13.581 | |
| plan 1a, 2 | 6.81 | 10.143 | 10.434 | 7.813 | | 67.605 | 29.507 | 15.563 | |
| plan 1a, 3 | 6.72 | 10.194 | 10.942 | 7.947 | | 72.435 | 26.978 | 13.023 | |
| this task, 1 | 17.02 | 11.154 | 13.878 | 13.914 | 8.714 | 102.327 (2) | 37.519 (1) | 59.265 (8) | 18.668 (1) |
| this task, 2 | 16.24 | 10.355 | 8.772 | 11.297 | 9.298 | 16.862 (2) | 42.716 (238) | 16.830 (1062) | 17.358 (1) |
| this task, 3 | 15.69 | 9.697 | 10.453 | 10.459 | 7.925 | 93.747 (2) | 32.397 (1) | 24.049 (1) | 17.330 (1) |

What the table shows:

- **Drive** is the same work as plan 1a's. Its p95 is under plan 1a's
  lowest in run 3, 0.05 ms over plan 1a's highest in run 2 and 0.85 ms over
  it in run 1. Its max is again a frame
  at the drive's start (frame 2) in two runs of three, as in plan 1a.
- **Collapse** is other work: 48 cubes cut from 8 pieces and the parts above
  falling, where plan 1a broke 8 pieces whole. Its p95 is 8.772 to 13.878
  ms against plan 1a's 10.434 to 10.942; its max is the cut's frame (frame
  1) in runs 1 and 3, 32.4 to 37.5 ms, against plan 1a's 27.0 to 41.8. Run
  2's max is frame 238, 42.7 ms, about 1.8 s after the cut.
- **Dig** is other work too: each cube now thrown as a fragment, with the
  split and the support pass, where plan 1a hid it. Its p95 rises from 7.813
  to 8.125 ms to 10.459 to 13.914 ms. Its piece rebuild rises from a mean of
  845 µs to 1441 to 1539 µs, its slowest from 2.7 to 3.0 ms to 5.2 to
  7.0 ms. Run 1's dig max, 59.265 ms at frame 8, came in the dig's first
  frames, just after the camera moved from the tower to the dig's crossing;
  the gate's runs do not log their counters, and no logged run had a dig
  frame over 25 ms in its first second, so what held it is not known.
- **Burst** is new; its p95 is 7.925 to 9.298 ms, its max the first burst's
  frame (frame 1), 17.3 to 18.7 ms.
- **The load** rises from 6.72 to 6.97 s to 15.69 to 17.02 s, nearly all of
  it in the build (4.80 to 5.00 s then, 13.51 to 14.82 s now; before the
  build about 0.2 s longer, the first frame within 0.03 s of plan 1a's). A scratch split of the build
  (`<scratch>/build_split.gd`, headless, the same calls made again on the
  built city) gives 5.69 s to `CubeContacts.between` both ways for the
  city's 14748 pairs of touching pieces and 0.49 s to
  `CubeContacts.ground_cells` for its 7536 pieces: the contacts Task 3
  reads at build, about 6.2 s of the 8.5 to 10 s the build grew.

### The burst against 20 single hides

Plan 1a measured 20 hides of one container, one `hide_cell` at a time, at
about 38 ms, each re-uploading every surface of the piece's mesh. A burst
takes 20 cubes of one piece in one batch with one redraw: over the gate's
runs a mean of 2654 to 2832 µs a burst and a slowest of 4905 to 6707 µs,
over 16 or 17 bursts a run, the split and the support pass included. The
pieces are not containers (the city has none): in a headless run of the
same phase (`<scratch>/burst_debug.gd`) the 17 bursts took cubes of
concrete pillars (36 standing), brick and window walls (52 to 72) and floor
slabs (360 to 400); the floor slabs took the longest, 4.1 to 4.3 ms
headless. The 38 ms was a container's 20 uploads; the burst's slowest is a
sixth of it.

### Memory

After each phase, the gate's runs against plan 1a's:

| After | Plan 1a static | Plan 1a video (buffers) | This task static | This task video (buffers) |
|---|---|---|---|---|
| drive | 470.9 MB | 228.1 MB (77.6 MB) | 531.7 MB | 223.8 MB (73.3 MB) |
| collapse | 473.3 MB | 228.1 MB (77.6 MB) | 532.3 MB | 227.1 MB (76.7 MB) |
| dig | 477.8 to 477.9 MB | 243.5 MB (93.0 to 93.1 MB) | 540.4 to 540.9 MB | 244.4 to 244.5 MB (93.9 to 94.1 MB) |
| burst | | | 542.3 to 542.9 MB | 249.8 to 249.9 MB (99.3 to 99.4 MB) |

Static memory is about 61 MB higher from the start, before anything is cut.
What holds it was not split out; since plan 1a the build adds per-piece data
for the rules (the support graph and its contacts, the cubes' health). Textures are 135.4 MB throughout, as in plan 1a. The
burst adds 2 MB static and 5 MB of buffers.

### Slow frames

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn -- --log-slow-frames
```

Five runs, 19:57:46 to 20:02:42, each straight after the one before (run 4
waited for the Blender job below to end), on the
scripts committed. A headless Blender job of another session ran from
20:00:10 to 20:00:57, during run 3's last 19 s (its dig and burst); no other
Godot or Blender process ran during runs 1, 2, 4 and 5. Each run prints the
header above and `slow frames: each frame over 25.0 ms is logged after its
phase's line`; then:

Run 1:

```text
load: 15.96 s from start to the first frame drawn (before the build 1.52 s, build 14.02 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.878 | p50 7.604 | p95 10.081 | max 83.269 (frame 2) | draw calls p95 3793 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.11 s: 83.3 ms | last second's most: process 14.96 ms, physics process 0.04 ms | physics steps 5 | render cpu 11.10 ms, gpu 81.22 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 3 at 0.17 s: 63.1 ms | last second's most: process 14.96 ms, physics process 0.04 ms | physics steps 4 | render cpu 5.43 ms, gpu 61.93 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 4 at 0.22 s: 50.3 ms | last second's most: process 14.96 ms, physics process 0.04 ms | physics steps 3 | render cpu 5.17 ms, gpu 49.52 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 5 at 0.27 s: 51.0 ms | last second's most: process 14.96 ms, physics process 0.04 ms | physics steps 3 | render cpu 4.73 ms, gpu 50.25 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 6 at 0.33 s: 51.6 ms | last second's most: process 14.96 ms, physics process 0.04 ms | physics steps 3 | render cpu 5.14 ms, gpu 50.85 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.643 | p50 7.353 | p95 9.299 | max 41.637 (frame 5) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 17516 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 34.5 ms | last second's most: process 8.93 ms, physics process 0.13 ms | physics steps 2 | render cpu 2.58 ms, gpu 4.61 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
collapse slow frame 5 at 0.10 s: 41.6 ms | last second's most: process 8.93 ms, physics process 0.13 ms | physics steps 2 | render cpu 3.83 ms, gpu 7.14 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 8.350 | p50 7.397 | p95 13.368 | max 19.654 (frame 747) | draw calls p95 3491 | falling parts at most 21 | piece rebuild us mean 1652 | max 6656 (300) | chunk rebuild us mean 1736 | max 5162 (300) | dig expected 601.2 cubes (60 a second over 10.02 s), removed 300 cubes of pieces and 300 cells of the ground | support pass us mean 167 | max 924 (217)
memory after the dig: static 540.7 MB, video 244.4 MB (textures 135.4 MB, buffers 93.9 MB)
burst: frame ms (1200 frames) mean 7.196 | p50 6.795 | p95 10.087 | max 18.472 (frame 1) | draw calls p95 3670 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2828 | max 6453 (18) | support pass us mean 183 | max 341 (28)
memory after the burst: static 542.8 MB, video 250.0 MB (textures 135.4 MB, buffers 99.6 MB)
```

Run 2:

```text
load: 15.07 s from start to the first frame drawn (before the build 1.65 s, build 13.00 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.706 | p50 7.579 | p95 9.848 | max 58.757 (frame 2) | draw calls p95 3847 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.07 s: 58.8 ms | last second's most: process 14.56 ms, physics process 0.04 ms | physics steps 3 | render cpu 11.08 ms, gpu 58.34 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.681 | p50 7.557 | p95 9.346 | max 32.691 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 16753 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 32.7 ms | last second's most: process 11.33 ms, physics process 0.08 ms | physics steps 2 | render cpu 3.96 ms, gpu 4.75 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 6.680 | p50 6.534 | p95 8.573 | max 13.383 (frame 1) | draw calls p95 3446 | falling parts at most 21 | piece rebuild us mean 1315 | max 3667 (240) | chunk rebuild us mean 1159 | max 2873 (240) | dig expected 481.0 cubes (60 a second over 8.02 s), removed 240 cubes of pieces and 240 cells of the ground | support pass us mean 135 | max 340 (174)
memory after the dig: static 539.8 MB, video 243.9 MB (textures 135.4 MB, buffers 93.5 MB)
burst: frame ms (1200 frames) mean 6.456 | p50 6.295 | p95 8.637 | max 17.053 (frame 1) | draw calls p95 3618 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2506 | max 4190 (16) | support pass us mean 163 | max 349 (30)
memory after the burst: static 541.9 MB, video 249.2 MB (textures 135.4 MB, buffers 98.7 MB)
```

Run 3:

```text
load: 16.16 s from start to the first frame drawn (before the build 1.66 s, build 14.05 s, first frame 0.45 s)
drive: frame ms (1200 frames) mean 8.002 | p50 7.527 | p95 11.512 | max 117.297 (frame 0) | draw calls p95 3757 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 0 at 0.12 s: 117.3 ms | last second's most: process 450.92 ms, physics process 14065.49 ms | physics steps 8 | render cpu 0.00 ms, gpu 0.00 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 2 at 0.23 s: 93.9 ms | last second's most: process 16.34 ms, physics process 0.04 ms | physics steps 6 | render cpu 11.36 ms, gpu 92.44 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 3 at 0.29 s: 67.1 ms | last second's most: process 16.34 ms, physics process 0.04 ms | physics steps 4 | render cpu 5.94 ms, gpu 65.85 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 4 at 0.35 s: 50.3 ms | last second's most: process 16.34 ms, physics process 0.04 ms | physics steps 3 | render cpu 6.78 ms, gpu 49.60 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 5 at 0.40 s: 51.6 ms | last second's most: process 16.34 ms, physics process 0.04 ms | physics steps 3 | render cpu 6.45 ms, gpu 50.92 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 6 at 0.45 s: 51.7 ms | last second's most: process 16.34 ms, physics process 0.04 ms | physics steps 3 | render cpu 7.40 ms, gpu 50.39 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.667 | p50 7.485 | p95 9.314 | max 38.596 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 20740 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 38.6 ms | last second's most: process 9.93 ms, physics process 0.07 ms | physics steps 2 | render cpu 2.93 ms, gpu 4.51 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 8.393 | p50 7.790 | p95 12.935 | max 22.397 (frame 670) | draw calls p95 3486 | falling parts at most 21 | piece rebuild us mean 1442 | max 5459 (301) | chunk rebuild us mean 1483 | max 3454 (302) | dig expected 604.3 cubes (60 a second over 10.07 s), removed 301 cubes of pieces and 302 cells of the ground | support pass us mean 147 | max 416 (217)
memory after the dig: static 540.7 MB, video 244.4 MB (textures 135.4 MB, buffers 93.9 MB)
burst: frame ms (1200 frames) mean 8.922 | p50 8.542 | p95 13.671 | max 23.476 (frame 664) | draw calls p95 3642 | falling parts at most 6 | piece rebuild us none | chunk rebuild us none | bursts us mean 3431 | max 8568 (22) | support pass us mean 224 | max 547 (34)
memory after the burst: static 543.1 MB, video 253.2 MB (textures 135.4 MB, buffers 102.7 MB)
```

Run 4:

```text
load: 15.44 s from start to the first frame drawn (before the build 1.53 s, build 13.51 s, first frame 0.41 s)
drive: frame ms (1200 frames) mean 7.633 | p50 7.294 | p95 9.738 | max 90.522 (frame 2) | draw calls p95 3793 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.11 s: 90.5 ms | last second's most: process 15.07 ms, physics process 0.03 ms | physics steps 6 | render cpu 10.32 ms, gpu 89.64 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 3 at 0.17 s: 64.0 ms | last second's most: process 15.07 ms, physics process 0.03 ms | physics steps 3 | render cpu 5.54 ms, gpu 62.78 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 4 at 0.22 s: 48.8 ms | last second's most: process 15.07 ms, physics process 0.03 ms | physics steps 3 | render cpu 5.38 ms, gpu 48.12 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 5 at 0.27 s: 50.8 ms | last second's most: process 15.07 ms, physics process 0.03 ms | physics steps 3 | render cpu 5.16 ms, gpu 50.08 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 6 at 0.32 s: 48.3 ms | last second's most: process 15.07 ms, physics process 0.03 ms | physics steps 3 | render cpu 4.93 ms, gpu 47.20 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.365 | p50 7.319 | p95 8.497 | max 30.138 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 16651 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.03 s: 30.1 ms | last second's most: process 7.04 ms, physics process 0.06 ms | physics steps 2 | render cpu 3.07 ms, gpu 4.84 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 6.575 | p50 6.350 | p95 8.614 | max 12.906 (frame 872) | draw calls p95 3442 | falling parts at most 24 | piece rebuild us mean 1297 | max 4039 (237) | chunk rebuild us mean 1153 | max 2850 (236) | dig expected 473.4 cubes (60 a second over 7.89 s), removed 237 cubes of pieces and 236 cells of the ground | support pass us mean 132 | max 258 (174)
memory after the dig: static 539.7 MB, video 243.9 MB (textures 135.4 MB, buffers 93.5 MB)
burst: frame ms (1200 frames) mean 6.162 | p50 6.155 | p95 7.044 | max 17.360 (frame 1) | draw calls p95 3618 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2597 | max 4273 (15) | support pass us mean 168 | max 288 (25)
memory after the burst: static 541.8 MB, video 248.8 MB (textures 135.4 MB, buffers 98.4 MB)
```

Run 5:

```text
load: 15.52 s from start to the first frame drawn (before the build 1.55 s, build 13.54 s, first frame 0.43 s)
drive: frame ms (1200 frames) mean 7.768 | p50 7.209 | p95 12.878 | max 31.063 (frame 2) | draw calls p95 3846 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.05 s: 31.1 ms | last second's most: process 14.65 ms, physics process 0.03 ms | physics steps 2 | render cpu 10.40 ms, gpu 28.71 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 369 at 3.43 s: 25.5 ms | last second's most: process 9.70 ms, physics process 0.06 ms | physics steps 1 | render cpu 4.60 ms, gpu 8.58 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 555 at 5.26 s: 25.8 ms | last second's most: process 8.30 ms, physics process 0.10 ms | physics steps 2 | render cpu 3.96 ms, gpu 7.35 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 532.0 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.291 | p50 7.318 | p95 8.604 | max 30.760 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 16791 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 30.8 ms | last second's most: process 6.85 ms, physics process 0.14 ms | physics steps 2 | render cpu 2.72 ms, gpu 5.19 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.6 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 7.807 | p50 7.350 | p95 11.772 | max 18.239 (frame 212) | draw calls p95 3492 | falling parts at most 21 | piece rebuild us mean 1521 | max 4996 (281) | chunk rebuild us mean 1411 | max 3559 (281) | dig expected 562.1 cubes (60 a second over 9.37 s), removed 281 cubes of pieces and 281 cells of the ground | support pass us mean 151 | max 354 (209)
memory after the dig: static 540.9 MB, video 244.4 MB (textures 135.4 MB, buffers 93.9 MB)
burst: frame ms (1200 frames) mean 7.636 | p50 7.059 | p95 11.680 | max 19.492 (frame 1) | draw calls p95 3646 | falling parts at most 12 | piece rebuild us none | chunk rebuild us none | bursts us mean 3226 | max 7555 (19) | support pass us mean 179 | max 335 (31)
memory after the burst: static 543.0 MB, video 251.4 MB (textures 135.4 MB, buffers 100.9 MB)
```

The logged frames over 25 ms, beside pip's (issue #19: drive 56.2 and
73.3 ms, collapse 25.8 and 28.2 ms):

| Phase | Frames | Time | What the counters show |
|---|---|---|---|
| drive | 2 to 6, at 0.05 to 0.45 s, in each run (frame 2 alone in runs 2 and 5) | 31.1 to 93.9 ms, the first the slowest | GPU-bound, as far as the counters tell: the GPU render time last measured (that of the frame before or an older one, not this frame's own) is 28.7 to 92.4 ms, close to the frame's time, the CPU's 4.7 to 11.4 ms, no pipeline compiled, 2 to 6 physics steps (the frame's length caught up at 60 a second). The drive's first frames draw the whole city's view for the first time; nothing of the cube rules runs in them. The same frames as pip's 56.2 and 73.3 ms and plan 1a's drive maxima (67.6 to 97.2 ms). |
| drive | 0, at 0.12 s, run 3 | 117.3 ms | The first frame after the build: 8 physics steps, no render time measured yet; the last second's most is the build's (process 450.92 ms, physics process 14065.49 ms, the build run inside one physics frame). |
| drive | 369 and 555, at 3.43 and 5.26 s, run 5 | 25.5 and 25.8 ms | Render CPU 4.0 to 4.6 ms, GPU 7.4 to 8.6 ms, 1 or 2 physics steps, no compiles: the counters do not account for them. |
| collapse | 1, at 0.03 to 0.04 s, in every run | 30.1 to 38.6 ms | The cut's frame: the cut itself took 16.7 to 20.7 ms of it (`cut us`); 4 surface pipelines and 3 specialization pipelines compiled, the only frames of the runs with any (the parts' and fragments' first draw); render CPU 2.6 to 4.0 ms, GPU 4.5 to 5.2 ms; 2 physics steps. Pip's 25.8 and 28.2 ms were this frame with plan 1a's `break_piece`. |
| collapse | 5, at 0.10 s, run 1 | 41.6 ms | Four frames after the cut: render CPU 3.8 ms, GPU 7.1 ms, 2 physics steps, no compiles. The physics steps' own time is not among the counters; the last second's most, before the cut, does not cover this frame. Not accounted for. |

No frame over 25 ms in any run's dig or burst. The support pass is not in
any of these frames: in the dig its slowest call was 258 to 924 µs, in the
burst 288 to 547 µs.

A first set of five logged runs, 19:33:46 to 19:40:05, and a sixth at
19:42:13 to 19:43:03, ran before `SlowFrameLog`'s wording changed; their
lines name the last second's most `process` and `physics process`. Their
other counters are the same. Another session's Blender job ran from
19:36:04 to 19:38:16, during run 3 (19:36:01 to 19:36:56); the runner then
waited for it to end before run 4. Run 2 (19:34:53 to 19:36:00) shared the
machine with no other Godot or Blender process, and its load took 21.98 s
(build 19.27 s), over the 20 s target; its dig's p95 was 16.684 ms. It is
not one of the gate's three runs, but no other run of the bench came near
either figure, and the cause is not known. Their lines, in full:

Run 1:

```text
load: 15.90 s from start to the first frame drawn (before the build 1.70 s, build 13.73 s, first frame 0.47 s)
drive: frame ms (1200 frames) mean 7.686 | p50 7.422 | p95 9.642 | max 92.318 (frame 2) | draw calls p95 3800 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.12 s: 92.3 ms | process 22.13 ms | physics process 0.06 ms | physics steps 6 | render cpu 14.81 ms, gpu 91.57 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 3 at 0.20 s: 86.4 ms | process 92.07 ms | physics process 0.07 ms | physics steps 5 | render cpu 9.16 ms, gpu 83.41 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 4 at 0.26 s: 63.3 ms | process 92.07 ms | physics process 0.07 ms | physics steps 4 | render cpu 6.40 ms, gpu 61.98 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.682 | p50 7.394 | p95 9.926 | max 40.696 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 24096 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 40.7 ms | process 6.97 ms | physics process 0.09 ms | physics steps 2 | render cpu 2.78 ms, gpu 5.32 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 8.860 | p50 7.756 | p95 15.336 | max 29.284 (frame 1065) | draw calls p95 3497 | falling parts at most 21 | piece rebuild us mean 1597 | max 6960 (317) | chunk rebuild us mean 1690 | max 5008 (318) | dig expected 638.0 cubes (60 a second over 10.63 s), removed 317 cubes of pieces and 318 cells of the ground | support pass us mean 157 | max 409 (225)
dig slow frame 1065 at 9.51 s: 29.3 ms | process 17.22 ms | physics process 2.35 ms | physics steps 2 | render cpu 11.63 ms, gpu 5.97 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the dig: static 541.0 MB, video 244.7 MB (textures 135.4 MB, buffers 94.2 MB)
burst: frame ms (1200 frames) mean 8.437 | p50 7.620 | p95 14.048 | max 64.325 (frame 1123) | draw calls p95 3639 | falling parts at most 6 | piece rebuild us none | chunk rebuild us none | bursts us mean 3090 | max 6872 (21) | support pass us mean 197 | max 523 (33)
burst slow frame 970 at 8.04 s: 29.5 ms | process 16.85 ms | physics process 1.65 ms | physics steps 2 | render cpu 9.19 ms, gpu 5.46 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
burst slow frame 1123 at 9.45 s: 64.3 ms | process 27.10 ms | physics process 1.63 ms | physics steps 4 | render cpu 4.72 ms, gpu 5.45 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the burst: static 543.1 MB, video 251.9 MB (textures 135.4 MB, buffers 101.4 MB)
```

Run 2:

```text
load: 21.98 s from start to the first frame drawn (before the build 2.21 s, build 19.27 s, first frame 0.51 s)
drive: frame ms (1200 frames) mean 9.110 | p50 8.784 | p95 14.774 | max 23.074 (frame 1) | draw calls p95 3819 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 10.043 | p50 9.571 | p95 14.982 | max 49.506 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 25809 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.05 s: 49.5 ms | process 13.74 ms | physics process 0.16 ms | physics steps 3 | render cpu 3.35 ms, gpu 3.96 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 10.653 | p50 10.063 | p95 16.684 | max 62.399 (frame 1055) | draw calls p95 3488 | falling parts at most 21 | piece rebuild us mean 1847 | max 7552 (339) | chunk rebuild us mean 2191 | max 6666 (383) | dig expected 767.0 cubes (60 a second over 12.78 s), removed 339 cubes of pieces and 383 cells of the ground | support pass us mean 181 | max 635 (240)
dig slow frame 305 at 3.27 s: 25.5 ms | process 20.94 ms | physics process 1.59 ms | physics steps 1 | render cpu 11.48 ms, gpu 5.66 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
dig slow frame 306 at 3.30 s: 27.0 ms | process 20.94 ms | physics process 1.59 ms | physics steps 2 | render cpu 13.66 ms, gpu 6.36 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
dig slow frame 403 at 4.48 s: 26.2 ms | process 24.03 ms | physics process 1.76 ms | physics steps 2 | render cpu 9.48 ms, gpu 6.38 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
dig slow frame 423 at 4.80 s: 50.9 ms | process 24.03 ms | physics process 1.76 ms | physics steps 3 | render cpu 6.38 ms, gpu 5.64 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
dig slow frame 1055 at 11.32 s: 62.4 ms | process 15.40 ms | physics process 1.87 ms | physics steps 4 | render cpu 4.13 ms, gpu 5.66 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
dig slow frame 1105 at 11.86 s: 50.7 ms | process 15.40 ms | physics process 1.87 ms | physics steps 3 | render cpu 3.48 ms, gpu 5.65 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the dig: static 540.8 MB, video 244.0 MB (textures 135.4 MB, buffers 93.5 MB)
burst: frame ms (1200 frames) mean 7.366 | p50 6.643 | p95 11.380 | max 23.620 (frame 1) | draw calls p95 3669 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 3505 | max 7467 (18) | support pass us mean 194 | max 326 (28)
memory after the burst: static 543.4 MB, video 249.6 MB (textures 135.4 MB, buffers 99.1 MB)
```

Run 3:

```text
load: 16.75 s from start to the first frame drawn (before the build 1.74 s, build 14.52 s, first frame 0.49 s)
drive: frame ms (1200 frames) mean 7.648 | p50 7.530 | p95 9.995 | max 23.939 (frame 2) | draw calls p95 3849 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.890 | p50 7.489 | p95 10.475 | max 38.992 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 22508 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 39.0 ms | process 9.28 ms | physics process 0.09 ms | physics steps 3 | render cpu 3.61 ms, gpu 4.80 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 8.525 | p50 7.729 | p95 13.597 | max 27.794 (frame 1047) | draw calls p95 3483 | falling parts at most 21 | piece rebuild us mean 1517 | max 6882 (306) | chunk rebuild us mean 1485 | max 5289 (306) | dig expected 613.8 cubes (60 a second over 10.23 s), removed 306 cubes of pieces and 306 cells of the ground | support pass us mean 141 | max 416 (240)
dig slow frame 1045 at 8.75 s: 27.4 ms | process 10.79 ms | physics process 1.35 ms | physics steps 2 | render cpu 9.98 ms, gpu 6.14 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
dig slow frame 1047 at 8.79 s: 27.8 ms | process 10.79 ms | physics process 1.35 ms | physics steps 2 | render cpu 9.76 ms, gpu 5.89 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
dig slow frame 1121 at 9.54 s: 26.1 ms | process 10.79 ms | physics process 1.35 ms | physics steps 2 | render cpu 12.98 ms, gpu 6.55 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the dig: static 540.8 MB, video 244.7 MB (textures 135.4 MB, buffers 94.2 MB)
burst: frame ms (1200 frames) mean 7.173 | p50 6.513 | p95 11.940 | max 24.333 (frame 1) | draw calls p95 3674 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2944 | max 6197 (18) | support pass us mean 197 | max 414 (28)
memory after the burst: static 542.9 MB, video 250.2 MB (textures 135.4 MB, buffers 99.7 MB)
```

Run 4:

```text
load: 16.68 s from start to the first frame drawn (before the build 1.79 s, build 14.44 s, first frame 0.45 s)
drive: frame ms (1200 frames) mean 8.056 | p50 7.597 | p95 12.563 | max 19.052 (frame 484) | draw calls p95 3852 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 8.451 | p50 7.814 | p95 12.210 | max 38.887 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 17802 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 38.9 ms | process 9.24 ms | physics process 0.10 ms | physics steps 2 | render cpu 3.88 ms, gpu 4.48 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 8.860 | p50 8.093 | p95 14.554 | max 20.869 (frame 784) | draw calls p95 3492 | falling parts at most 21 | piece rebuild us mean 1691 | max 6289 (317) | chunk rebuild us mean 1794 | max 5156 (318) | dig expected 637.9 cubes (60 a second over 10.63 s), removed 317 cubes of pieces and 318 cells of the ground | support pass us mean 166 | max 461 (225)
memory after the dig: static 541.0 MB, video 244.7 MB (textures 135.4 MB, buffers 94.2 MB)
burst: frame ms (1200 frames) mean 6.364 | p50 6.267 | p95 7.895 | max 18.035 (frame 1) | draw calls p95 3618 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2817 | max 5198 (16) | support pass us mean 204 | max 325 (22)
memory after the burst: static 542.9 MB, video 250.0 MB (textures 135.4 MB, buffers 99.5 MB)
```

Run 5:

```text
load: 15.70 s from start to the first frame drawn (before the build 1.68 s, build 13.60 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.607 | p50 7.449 | p95 9.783 | max 107.643 (frame 2) | draw calls p95 3839 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.12 s: 107.6 ms | process 14.11 ms | physics process 0.04 ms | physics steps 7 | render cpu 10.56 ms, gpu 107.07 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.426 | p50 7.288 | p95 8.954 | max 32.292 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 16983 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.04 s: 32.3 ms | process 9.85 ms | physics process 0.08 ms | physics steps 2 | render cpu 3.42 ms, gpu 4.87 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 6.635 | p50 6.332 | p95 9.430 | max 17.278 (frame 347) | draw calls p95 3446 | falling parts at most 21 | piece rebuild us mean 1405 | max 4860 (239) | chunk rebuild us mean 1232 | max 2946 (238) | dig expected 477.8 cubes (60 a second over 7.96 s), removed 239 cubes of pieces and 238 cells of the ground | support pass us mean 141 | max 368 (173)
memory after the dig: static 539.7 MB, video 244.1 MB (textures 135.4 MB, buffers 93.7 MB)
burst: frame ms (1200 frames) mean 6.314 | p50 6.132 | p95 7.991 | max 19.502 (frame 991) | draw calls p95 3612 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2702 | max 5048 (16) | support pass us mean 174 | max 311 (26)
memory after the burst: static 541.9 MB, video 249.2 MB (textures 135.4 MB, buffers 98.7 MB)
```

Run 6:

```text
load: 15.56 s from start to the first frame drawn (before the build 1.57 s, build 13.59 s, first frame 0.40 s)
drive: frame ms (1200 frames) mean 7.495 | p50 7.349 | p95 9.563 | max 17.832 (frame 14) | draw calls p95 3849 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 532.0 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.369 | p50 7.228 | p95 8.948 | max 27.782 (frame 1) | draw calls p95 3124 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 15528 (48 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.03 s: 27.8 ms | process 7.66 ms | physics process 0.20 ms | physics steps 1 | render cpu 2.64 ms, gpu 5.24 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.6 MB, video 227.1 MB (textures 135.4 MB, buffers 76.7 MB)
dig: frame ms (1200 frames) mean 6.732 | p50 6.688 | p95 8.689 | max 12.598 (frame 1) | draw calls p95 3453 | falling parts at most 21 | piece rebuild us mean 1380 | max 4756 (242) | chunk rebuild us mean 1245 | max 2880 (242) | dig expected 484.7 cubes (60 a second over 8.08 s), removed 242 cubes of pieces and 242 cells of the ground | support pass us mean 140 | max 267 (176)
memory after the dig: static 540.2 MB, video 244.0 MB (textures 135.4 MB, buffers 93.5 MB)
burst: frame ms (1200 frames) mean 6.343 | p50 6.013 | p95 8.226 | max 17.573 (frame 1) | draw calls p95 3622 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2460 | max 5003 (16) | support pass us mean 188 | max 288 (22)
memory after the burst: static 542.2 MB, video 249.2 MB (textures 135.4 MB, buffers 98.7 MB)
```

What the first set adds to the final one: the same drive frames at the
start (92.3, 86.4 and 63.3 ms in run 1, 107.6 ms in run 5, GPU-bound as far
as the counters tell, no compiles) and the same cut frame (27.8 to 49.5 ms,
4 surface and 3 specialization pipelines compiled, in all six); and frames
in the dig and the burst, each named here (the render times are the last
measured, the frame before's or older; "last second's most" is the
engine's maximum over the second before, the same for frames within one
second):

| Run | Phase | Frame | At | Time | Last second's most: process, physics process | Physics steps | Render CPU, GPU | Pipelines compiled |
|---|---|---|---|---|---|---|---|---|
| 1 | dig | 1065 | 9.51 s | 29.3 ms | 17.22 ms, 2.35 ms | 2 | 11.63 ms, 5.97 ms | none |
| 1 | burst | 970 | 8.04 s | 29.5 ms | 16.85 ms, 1.65 ms | 2 | 9.19 ms, 5.46 ms | none |
| 1 | burst | 1123 | 9.45 s | 64.3 ms | 27.10 ms, 1.63 ms | 4 | 4.72 ms, 5.45 ms | none |
| 2 | dig | 305 | 3.27 s | 25.5 ms | 20.94 ms, 1.59 ms | 1 | 11.48 ms, 5.66 ms | none |
| 2 | dig | 306 | 3.30 s | 27.0 ms | 20.94 ms, 1.59 ms | 2 | 13.66 ms, 6.36 ms | none |
| 2 | dig | 403 | 4.48 s | 26.2 ms | 24.03 ms, 1.76 ms | 2 | 9.48 ms, 6.38 ms | none |
| 2 | dig | 423 | 4.80 s | 50.9 ms | 24.03 ms, 1.76 ms | 3 | 6.38 ms, 5.64 ms | none |
| 2 | dig | 1055 | 11.32 s | 62.4 ms | 15.40 ms, 1.87 ms | 4 | 4.13 ms, 5.66 ms | none |
| 2 | dig | 1105 | 11.86 s | 50.7 ms | 15.40 ms, 1.87 ms | 3 | 3.48 ms, 5.65 ms | none |
| 3 (Blender job running) | dig | 1045 | 8.75 s | 27.4 ms | 10.79 ms, 1.35 ms | 2 | 9.98 ms, 6.14 ms | none |
| 3 (Blender job running) | dig | 1047 | 8.79 s | 27.8 ms | 10.79 ms, 1.35 ms | 2 | 9.76 ms, 5.89 ms | none |
| 3 (Blender job running) | dig | 1121 | 9.54 s | 26.1 ms | 10.79 ms, 1.35 ms | 2 | 12.98 ms, 6.55 ms | none |

None compiled a pipeline and none shows a GPU render time over 6.6 ms. The
frames of 25 to 30 ms show a render CPU time of 9.2 to 13.7 ms; the frames
of 50 to 64 ms ran 3 or 4 physics steps, so the frame before them was long
and the physics caught up, but which work held that frame before is not in
the counters. Runs 4, 5 and 6 of this set logged no dig or burst frame.

### `--bench-collapse`

```text
> godot --path . --resolution 1600x900 -- --bench-collapse --log-slow-frames
```

Six runs: three at 20:02:44 to 20:03:19 on the scripts committed, three at
19:40:06 to 19:40:41 before `SlowFrameLog`'s wording changed (no line of
these runs differs by it: none logged a frame). No other Godot or Blender
process ran during any. The header of each:

```text
bench: workshop collapse, from the break after 120 warm-up frames until every piece is at rest
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
```

Run 1:

```text
projectiles alive at end: 0
frame time ms (2156 frames): mean 1.898 | p50 1.673 | p95 3.318 | max 24.218
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 24.2 ms at 0.02 s, 6.6 ms at 0.03 s, 6.4 ms at 0.50 s, 6.1 ms at 0.37 s, 5.9 ms at 0.03 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

Run 2:

```text
projectiles alive at end: 0
frame time ms (2192 frames): mean 1.868 | p50 1.719 | p95 3.129 | max 21.840
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 21.8 ms at 0.02 s, 7.1 ms at 0.03 s, 5.7 ms at 1.47 s, 4.8 ms at 1.14 s, 4.7 ms at 2.25 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

Run 3:

```text
projectiles alive at end: 0
frame time ms (1999 frames): mean 2.051 | p50 1.888 | p95 3.550 | max 20.948
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 20.9 ms at 0.02 s, 6.1 ms at 0.03 s, 5.6 ms at 0.72 s, 5.2 ms at 2.63 s, 5.2 ms at 1.87 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

Run 4:

```text
projectiles alive at end: 0
frame time ms (2191 frames): mean 1.867 | p50 1.632 | p95 3.547 | max 21.196
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 21.2 ms at 0.02 s, 5.9 ms at 0.02 s, 5.8 ms at 4.00 s, 5.7 ms at 1.45 s, 5.5 ms at 0.29 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

Run 5:

```text
projectiles alive at end: 0
frame time ms (2131 frames): mean 1.920 | p50 1.705 | p95 3.562 | max 20.527
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 20.5 ms at 0.02 s, 6.2 ms at 1.90 s, 6.1 ms at 0.59 s, 6.0 ms at 0.02 s, 5.5 ms at 0.97 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

Run 6:

```text
projectiles alive at end: 0
frame time ms (1994 frames): mean 2.050 | p50 1.889 | p95 3.407 | max 23.141
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 23.1 ms at 0.02 s, 8.3 ms at 0.03 s, 6.0 ms at 0.34 s, 5.7 ms at 2.10 s, 5.4 ms at 0.24 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

**No frame over 25 ms in any of the six runs**, so `--log-slow-frames`
logged none. The break's frame, 0.02 s after the pillars break, is the
slowest in each: 20.5 to 24.2 ms, against pip's 29.1 ms at 0.03 s. The next
slowest frame of any run is 8.3 ms. Every run settles 4.08 s after the
break with no piece standing and at most 30 falling at once.

### The carried items

1. **The break's frame and the stall in `--bench-collapse`.** Task 1
   measured the break's frame at 38 to 44 ms, later 19.4 to 22.0 ms, and one
   stall of 6.1 s; Task 3 22.0 to 26.3 ms. Here, in six runs: 20.5, 21.2,
   23.1, 24.2, 21.8 and 20.9 ms, all at 0.02 s, none over 25 ms; no stall:
   every run records 1994 to 2192 frames from the break to rest, the slowest
   of them the break's, and settles at 4.08 s. In the scale bench the cut's
   frame (collapse, frame 1) is 27.8 to 49.5 ms over the eleven logged runs,
   of which the cut itself is 15.5 to 25.8 ms.
2. **Two frames of about 32 ms mid-fall in `--bench-collapse`.** Not seen in
   six runs: after the break's frame the slowest frame of any run is 8.3 ms
   (at 0.03 s), and none after 0.03 s passes 6.4 ms.
3. **Cube arrays read from the GPU twice at load.** They were: the second
   read took 356.3 ms over the city's types. Now read once (above), 8.4 ms;
   the materials are the same for every cube.
4. **The support pass in the dig and the burst**, `SupportGraph.settle` per
   call, its logic unchanged. In the gate's runs: dig mean 145 to 153 µs,
   slowest 297 to 528 µs, over 200 to 223 calls; burst mean 173 to 189 µs,
   slowest 273 to 365 µs, over 22 to 27 calls. Over every run of the bench:
   dig mean 132 to 181 µs, slowest up to 924 µs; burst mean 163 to 224 µs,
   slowest up to 547 µs. A pass takes under 1 ms; it is a small part of the
   dig's frames and plays no part in the gate's outcome.

### The gate

This is round 0's gate, on the literal cut. Fix round 1 (below) replaced
that cut, and these runs stand as the **settle**, outside the gate; the
gate is the one under "Fix round 1: the tower cut to the ground".

**The gate held on these runs.** In each of the three runs every phase's p95 is under
16.7 ms, the highest 13.914 ms (the dig, run 1), 2.786 ms inside; the load
is under 20 s, the longest 17.02 s (run 1), 2.98 s inside; no line reports
an error, a Jolt limit or `Too many instances using shader instance
variables`. No Jolt limit was raised; `project.godot` is unchanged.

The margins are smaller than plan 1a's (5.8 ms and 13 s). The load's is the
thinner: the build grew from about 5 s to 13 to 15 s, most of it the
contacts read at build, and one logged run outside the gate's three loaded
in 21.98 s, over the target, for a reason not found. The owner should know
that the load is the target nearest to failing; the design's next
techniques for it, in its order, are distant stand-ins, then lower density,
then a smaller fully built area. None was tried.

### Captures

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn -- --capture-dir=<repo>/workspace/2026-12-25_scrap-arena/captures
```

A fourth run, separate from the three, at 19:43:04 to 19:44:02, no other
Godot or Blender process running. Native rendering, windowed at 1600 x 900,
the bench's camera, the middle frame (frame 600) of each phase. Saving each
capture takes that frame 157 to 233 ms, so this run's frame times are not
the bench's (its line says so); its load was 16.06 s and no line reports an
error. Copied by the bench to `workspace/2026-12-25_scrap-arena/captures/`
and looked at, each:

- **`cubes-stage-2-scale-drive.png`.** The street ahead at eye height, a
  brick annex on the left and a water tower on the right, more lots in the
  haze down the street. Whole pieces; no hole, no fragment.
- **`cubes-stage-2-scale-settle.png`** (this run's collapse capture, named
  `cubes-stage-2-scale-collapse.png` until fix round 1). The tower from 60 m, about 4.5 s
  after the cut, standing whole and straight: its upper storeys came down onto
  their ground storey's lower halves. A headless check at the same frame
  (`<scratch>/collapse_look.gd`): the tower's top from 50.25 m to 49.73 m,
  one layer of cubes lower, no part still falling, its 8 cut ground pieces
  standing. Plan 1a's collapse, which broke the ground storey whole, showed
  the tower falling into its lot (`cubes-stage-1-scale-collapse.png`); this
  one shows no fall at that frame, which is what cutting one layer of cubes
  does with nothing to tip it.
- **`cubes-stage-2-scale-dig.png`.** The dig's street at the phase's middle
  frame: on the left a catwalk with fragments heaped on its deck and one leg
  broken into pieces, fragments on the ground below; on the right a workshop with cubes gone
  from its brick wall and a catwalk section fallen in, leaning on its legs.
  The dug cells of the ground show as small dark squares along the street
  and the lots, fragments beside them.
- **`cubes-stage-2-scale-burst.png`.** The burst's street at the phase's
  middle frame: a workshop either side; on the left a ground pillar cut back
  to a stub with fragments round its foot and a small gap low in a brick
  wall; on the right the upper brick wall with a stepped hole and a cluster
  of loose cubes caught in it, fragments at the foot of the building. The rest of the lots whole.

### Fix round 1: the tower cut to the ground

Date: 2026-12-29, same machine and engine. The task's commit was rebased by
the coordinator onto `1e63907` as `65ca428`, with no game file changed;
every run below is on the working tree of that commit with this round's
changes, which are the scripts committed.

The task review found that the collapse as the plan wrote it ("loses its
middle layer of cubes") left each ground-storey piece's lower half standing
on the ground: the stubs held the tower up, it dropped 0.52 m and stood
whole, so the phase measured a settle, not a collapse. nora-game-designer,
the plan's author, ruled (the plan's amendment under Task 6): at the first
frame each piece of the tower's ground storey loses its middle layer **and
every layer below it**, in one `Building.batch`, by `damage_cell(cell, INF)`;
the middle layer is computed on each piece, and a piece one layer high loses
every cube. The runs above are kept as the **settle**, outside the gate.

#### What changed

- `ScaleBench._start_collapse` takes the cells with `y <= middle_layer(type)`
  (it took `y == middle_layer(type)`). The tower's 8 ground-storey pieces now
  lose 240 cubes in the batch (48 before).
- `test_scale_bench.gd`: the collapse check is rewritten for a cut that
  leaves nothing on the ground. Each ground-storey piece falls at the first
  frame, what is left of it, or breaks if one layer high, and none breaks
  otherwise (it split, before: the remainder is now one connected body,
  which falls whole rather than splitting); **new:** no ground-storey piece
  of the tower, standing or falling, has a cube standing at its middle layer
  or below; **new:** no piece of the tower stands on the ground (plan 1a's
  check had this; round 0 dropped it because the stubs stood); the
  `origin_id` check stays, now counting the falling bodies of each
  ground-storey piece (the remainder keeps its piece's `origin_id`).
  `EXPECTED_CHECKS` goes from 42 to 43. The dig check iterates its pieces
  untyped: with the tower falling, the test's small city frees a piece the
  dig had listed, and assigning a freed instance to a typed loop variable is
  a script error.
- The burst's 40 m (`BURST_RADIUS`) is measured **in plan view** from the
  burst's street crossing to the piece's middle (`_flat_distance`), not in
  3D from the camera, which stands `EYE_HEIGHT` above that crossing. Its doc
  comments and the test's line now say so; the behaviour is unchanged.
- The settle's capture is renamed with `git mv` to
  `cubes-stage-2-scale-settle.png`; the new collapse capture takes
  `cubes-stage-2-scale-collapse.png`.

#### The test

RED, with the cut put back to `y == middle_layer(type)` for the run and
restored after (the two new checks fail):

```text
> godot --headless --path . -s res://tests/test_scale_bench.gd
FAIL  after the collapse no piece of the tower's ground storey, standing or falling, has a cube standing at its middle layer or below (kept: Storey0PillarBackLeft (0, 0, 0), Storey0PillarBackLeft (1, 0, 0), Storey0PillarBackLeft (0, 0, 1), Storey0PillarBackLeft (1, 0, 1), Storey0PillarBackLeft (0, 1, 0), …)
FAIL  after the collapse no piece of the tower stands on the ground (8 do)
scale bench: FAIL (2 failed)
exit 1
```

GREEN, on the scripts committed (the collapse's lines; every one of the 43
lines is `PASS`):

```text
> godot --headless --path . -s res://tests/test_scale_bench.gd
…
PASS  collapse returns a time and a count of draw calls for each of its 30 frames (30 and 30)
PASS  collapse returns its rebuild times
PASS  collapse returns the index of its slowest frame (1, expected 1) and its peak of falling parts (102)
PASS  at the collapse's first frame every piece of the tower's ground storey falls, what is left of it, or breaks if one layer high (8 pieces; not then: )
PASS  after the collapse no piece of the tower's ground storey, standing or falling, has a cube standing at its middle layer or below (kept: )
PASS  after the collapse no piece of the tower stands on the ground (0 do)
PASS  after the collapse the tower has falling bodies whose origin_id is a ground-storey piece's, for each of them more than one layer high (8 of 8)
PASS  during the collapse the camera is 60 m from the tower (60.00 m)
PASS  after the collapse the tower has falling pieces, which the phase's peak of falling parts counts (102 falling, peak 102, 0 of 102 standing)
…
scale bench: PASS
exit 0
```

The guard with the new count, a throwaway copy (`tests/_guard_demo.gd`,
deleted with its `.uid` after) calling a null `Callable` at the top of
`_check_the_report`:

```text
SCRIPT ERROR: Attempt to call function 'null::null (Callable)' on a null instance.
   at: _check_the_report (res://tests/_guard_demo.gd:311)
FAIL  42 check lines ran of 43: a check stopped before its line, as on a script error
scale bench: FAIL (1 failed)
exit 1
```

`test_cubes_support.gd`: `cubes support: PASS`, exit 0.

#### Every suite

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > <scratch>/suite/<name>.log 2>&1 || echo "FAIL $t"; done
suite took 582 s
```

No `FAIL <file>` line; every log ends in its `PASS` line, `test_stage6`'s
too; `check_physics_engine` printed `physics_engine setting: Jolt Physics`;
no log has a `SCRIPT ERROR` line. The error and warning lines are the known
ones: `ERROR: Unknown module type 'no_such_module'` (twice), the hangar's
save that does not build (twice) and the Jolt pin joint bias warning (once).
The suite ran after the bench runs, on the scripts committed.

#### The three runs (the gate)

The first three rendered runs after the change, 20:18:09 to 20:20:43, each
straight after the one before; no other Godot or Blender process ran. Same
header as above.

Run 1:

```text
load: 14.83 s from start to the first frame drawn (before the build 1.47 s, build 12.96 s, first frame 0.40 s)
drive: frame ms (1200 frames) mean 7.585 | p50 7.411 | p95 9.584 | max 107.517 (frame 2) | draw calls p95 3835 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.438 | p50 7.430 | p95 8.570 | max 28.537 (frame 1) | draw calls p95 3266 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13415 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 7.759 | p50 7.081 | p95 12.165 | max 15.886 (frame 947) | draw calls p95 3457 | falling parts at most 17 | piece rebuild us mean 1704 | max 5984 (279) | chunk rebuild us mean 1384 | max 3803 (279) | dig expected 558.7 cubes (60 a second over 9.31 s), removed 279 cubes of pieces and 279 cells of the ground | support pass us mean 157 | max 383 (244)
memory after the dig: static 540.6 MB, video 241.2 MB (textures 135.4 MB, buffers 90.7 MB)
burst: frame ms (1200 frames) mean 7.048 | p50 6.702 | p95 9.714 | max 24.205 (frame 1) | draw calls p95 3655 | falling parts at most 17 | piece rebuild us none | chunk rebuild us none | bursts us mean 2879 | max 4546 (17) | support pass us mean 180 | max 344 (27)
memory after the burst: static 542.6 MB, video 246.4 MB (textures 135.4 MB, buffers 95.9 MB)
```

Run 2:

```text
load: 17.00 s from start to the first frame drawn (before the build 2.12 s, build 14.48 s, first frame 0.40 s)
drive: frame ms (1200 frames) mean 7.453 | p50 7.221 | p95 9.850 | max 85.395 (frame 2) | draw calls p95 3830 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.191 | p50 7.081 | p95 8.555 | max 31.652 (frame 1) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13773 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.4 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.392 | p50 6.224 | p95 8.762 | max 13.210 (frame 1) | draw calls p95 3436 | falling parts at most 16 | piece rebuild us mean 1459 | max 3558 (230) | chunk rebuild us mean 1141 | max 2540 (230) | dig expected 460.2 cubes (60 a second over 7.67 s), removed 230 cubes of pieces and 230 cells of the ground | support pass us mean 148 | max 278 (201)
memory after the dig: static 539.8 MB, video 240.2 MB (textures 135.4 MB, buffers 89.8 MB)
burst: frame ms (1200 frames) mean 5.949 | p50 5.767 | p95 6.945 | max 16.764 (frame 1) | draw calls p95 3617 | falling parts at most 8 | piece rebuild us none | chunk rebuild us none | bursts us mean 2504 | max 4395 (15) | support pass us mean 177 | max 225 (20)
memory after the burst: static 541.7 MB, video 245.2 MB (textures 135.4 MB, buffers 94.7 MB)
```

Run 3:

```text
load: 14.82 s from start to the first frame drawn (before the build 1.50 s, build 12.92 s, first frame 0.40 s)
drive: frame ms (1200 frames) mean 7.465 | p50 7.127 | p95 9.472 | max 93.392 (frame 2) | draw calls p95 3800 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.120 | p50 7.054 | p95 8.493 | max 29.572 (frame 1) | draw calls p95 3265 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13065 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.3 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.286 | p50 6.220 | p95 7.768 | max 13.373 (frame 1) | draw calls p95 3436 | falling parts at most 16 | piece rebuild us mean 1416 | max 3460 (226) | chunk rebuild us mean 1127 | max 2586 (226) | dig expected 452.6 cubes (60 a second over 7.54 s), removed 226 cubes of pieces and 226 cells of the ground | support pass us mean 145 | max 271 (197)
memory after the dig: static 539.7 MB, video 240.2 MB (textures 135.4 MB, buffers 89.7 MB)
burst: frame ms (1200 frames) mean 5.950 | p50 5.768 | p95 6.856 | max 16.921 (frame 1) | draw calls p95 3618 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2488 | max 4555 (15) | support pass us mean 182 | max 317 (21)
memory after the burst: static 541.6 MB, video 245.1 MB (textures 135.4 MB, buffers 94.6 MB)
```

No line in any run reports an error: no Jolt limit, no
`Too many instances using shader instance variables`, no `ERROR` or
`WARNING` line.

| Run | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 | Drive max | Collapse max | Dig max | Burst max |
|---|---|---|---|---|---|---|---|---|---|
| plan 1a, 1 | 6.97 | 10.304 | 10.887 | 8.125 | | 97.153 | 41.831 | 13.581 | |
| plan 1a, 2 | 6.81 | 10.143 | 10.434 | 7.813 | | 67.605 | 29.507 | 15.563 | |
| plan 1a, 3 | 6.72 | 10.194 | 10.942 | 7.947 | | 72.435 | 26.978 | 13.023 | |
| settle, 1 | 17.02 | 11.154 | 13.878 | 13.914 | 8.714 | 102.327 (2) | 37.519 (1) | 59.265 (8) | 18.668 (1) |
| settle, 2 | 16.24 | 10.355 | 8.772 | 11.297 | 9.298 | 16.862 (2) | 42.716 (238) | 16.830 (1062) | 17.358 (1) |
| settle, 3 | 15.69 | 9.697 | 10.453 | 10.459 | 7.925 | 93.747 (2) | 32.397 (1) | 24.049 (1) | 17.330 (1) |
| cut to the ground, 1 | 14.83 | 9.584 | 8.570 | 12.165 | 9.714 | 107.517 (2) | 28.537 (1) | 15.886 (947) | 24.205 (1) |
| cut to the ground, 2 | 17.00 | 9.850 | 8.555 | 8.762 | 6.945 | 85.395 (2) | 31.652 (1) | 13.210 (1) | 16.764 (1) |
| cut to the ground, 3 | 14.82 | 9.472 | 8.493 | 7.768 | 6.856 | 93.392 (2) | 29.572 (1) | 13.373 (1) | 16.921 (1) |

The "settle" rows are the round-0 runs above, with the literal cut: outside
the gate. Their collapse p95 was 8.772 to 13.878 ms; the cut to the ground
gives 8.493 to 8.570 ms.

The slowest frames of the three runs:

- **Drive, frame 2** in every run, 85.4 to 107.5 ms: the drive's first
  frames, as in round 0 and plan 1a, GPU-bound as far as the logged runs'
  counters tell (below).
- **Collapse, frame 1**, 28.5 to 31.7 ms: the cut's frame, the cut itself
  13.1 to 13.8 ms of it (`cut us`), with the parts' and fragments' first
  pipelines compiled in the logged runs.
- **Dig**: run 1's slowest is frame 947, 15.9 ms, 7 s in; runs 2 and 3's is
  frame 1, 13.2 and 13.4 ms, the frame after the camera moves to the dig's
  crossing. No dig frame passes 16 ms in the three runs (round 0's run 1
  had 59.3 ms at frame 8).
- **Burst, frame 1**, 16.8 to 24.2 ms: the first burst's frame, just after
  the camera moves to the burst's crossing.

Against round 0: the collapse is lighter and steadier (in the gate's runs
the cut takes 13.1 to 13.8 ms for 240 cubes, against round 0's 16.0 to
19.6 ms for 48: the batch splits nothing now, each piece's remainder falls
whole); the dig's p95 is 7.768 to 12.165 ms (round 0
10.459 to 13.914); the burst's 6.856 to 9.714 ms (7.925 to 9.298); bursts
take 2488 to 2879 µs on average, 4395 to 4555 µs at most, against the 38 ms
of 20 single hides. The support pass, per call: dig mean 145 to 157 µs,
slowest 271 to 383 µs; burst mean 177 to 182 µs, slowest 225 to 344 µs.
Loads 14.82 to 17.00 s (build 12.92 to 14.48 s).

Memory after each phase:

| After | Settle (round 0) static | Settle video (buffers) | Cut to the ground static | Cut to the ground video (buffers) |
|---|---|---|---|---|
| drive | 531.7 MB | 223.8 MB (73.3 MB) | 531.7 MB | 223.8 MB (73.3 MB) |
| collapse | 532.3 MB | 227.1 MB (76.7 MB) | 532.3 to 532.4 MB | 225.5 MB (75.0 MB) |
| dig | 540.4 to 540.9 MB | 244.4 to 244.5 MB (93.9 to 94.1 MB) | 539.7 to 540.6 MB | 240.2 to 241.2 MB (89.7 to 90.7 MB) |
| burst | 542.3 to 542.9 MB | 249.8 to 249.9 MB (99.3 to 99.4 MB) | 541.6 to 542.6 MB | 245.1 to 246.4 MB (94.6 to 95.9 MB) |

#### Slow frames

Five runs with `-- --log-slow-frames`, 20:20:44 to 20:25:08, straight after
the gate's. Another session's Blender job showed in the sampler at 20:24:05
and 20:24:09, during run 4 (20:23:21 to 20:24:14), late in its dig; no
other Godot or Blender process during the others.

Run 1:

```text
load: 14.80 s from start to the first frame drawn (before the build 1.46 s, build 12.94 s, first frame 0.40 s)
drive: frame ms (1200 frames) mean 7.501 | p50 7.228 | p95 9.519 | max 80.638 (frame 3) | draw calls p95 3814 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.09 s: 74.9 ms | last second's most: process 13.58 ms, physics process 0.03 ms | physics steps 5 | render cpu 10.41 ms, gpu 74.20 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 3 at 0.17 s: 80.6 ms | last second's most: process 13.58 ms, physics process 0.03 ms | physics steps 5 | render cpu 6.06 ms, gpu 79.46 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
drive slow frame 4 at 0.22 s: 47.2 ms | last second's most: process 80.48 ms, physics process 0.04 ms | physics steps 3 | render cpu 6.57 ms, gpu 45.81 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.261 | p50 7.201 | p95 8.579 | max 29.556 (frame 1) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13390 (240 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.03 s: 29.6 ms | last second's most: process 6.95 ms, physics process 0.06 ms | physics steps 2 | render cpu 2.73 ms, gpu 5.00 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.4 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.278 | p50 6.234 | p95 7.893 | max 12.860 (frame 1) | draw calls p95 3428 | falling parts at most 16 | piece rebuild us mean 1430 | max 3641 (226) | chunk rebuild us mean 1120 | max 2594 (226) | dig expected 452.0 cubes (60 a second over 7.53 s), removed 226 cubes of pieces and 226 cells of the ground | support pass us mean 145 | max 300 (197)
memory after the dig: static 539.7 MB, video 240.2 MB (textures 135.4 MB, buffers 89.7 MB)
burst: frame ms (1200 frames) mean 5.980 | p50 5.805 | p95 6.797 | max 16.831 (frame 1) | draw calls p95 3612 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2420 | max 4104 (15) | support pass us mean 169 | max 216 (21)
memory after the burst: static 541.6 MB, video 245.1 MB (textures 135.4 MB, buffers 94.6 MB)
```

Run 2:

```text
load: 14.88 s from start to the first frame drawn (before the build 1.47 s, build 12.94 s, first frame 0.46 s)
drive: frame ms (1200 frames) mean 7.527 | p50 7.441 | p95 9.617 | max 17.971 (frame 9) | draw calls p95 3849 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.728 | p50 7.417 | p95 10.391 | max 42.708 (frame 63) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13297 (240 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.03 s: 30.2 ms | last second's most: process 7.47 ms, physics process 0.07 ms | physics steps 2 | render cpu 3.04 ms, gpu 4.94 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
collapse slow frame 63 at 0.52 s: 42.7 ms | last second's most: process 26.50 ms, physics process 2.15 ms | physics steps 2 | render cpu 3.58 ms, gpu 7.17 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
collapse slow frame 980 at 7.71 s: 38.6 ms | last second's most: process 7.79 ms, physics process 0.49 ms | physics steps 2 | render cpu 3.49 ms, gpu 6.80 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the collapse: static 532.4 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 7.817 | p50 7.119 | p95 12.859 | max 18.423 (frame 1174) | draw calls p95 3464 | falling parts at most 17 | piece rebuild us mean 1807 | max 5727 (281) | chunk rebuild us mean 1546 | max 6292 (281) | dig expected 562.8 cubes (60 a second over 9.38 s), removed 281 cubes of pieces and 281 cells of the ground | support pass us mean 167 | max 491 (245)
memory after the dig: static 540.6 MB, video 241.1 MB (textures 135.4 MB, buffers 90.6 MB)
burst: frame ms (1200 frames) mean 6.564 | p50 6.273 | p95 9.059 | max 20.637 (frame 1) | draw calls p95 3652 | falling parts at most 17 | piece rebuild us none | chunk rebuild us none | bursts us mean 2784 | max 6084 (16) | support pass us mean 178 | max 327 (26)
memory after the burst: static 542.5 MB, video 246.3 MB (textures 135.4 MB, buffers 95.8 MB)
```

Run 3:

```text
load: 15.02 s from start to the first frame drawn (before the build 1.48 s, build 13.10 s, first frame 0.44 s)
drive: frame ms (1200 frames) mean 7.797 | p50 7.616 | p95 9.872 | max 17.022 (frame 8) | draw calls p95 3852 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 8.858 | p50 8.486 | p95 12.449 | max 40.136 (frame 1) | draw calls p95 3261 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 18037 (240 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.05 s: 40.1 ms | last second's most: process 10.86 ms, physics process 0.09 ms | physics steps 2 | render cpu 3.52 ms, gpu 4.70 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 9.409 | p50 8.577 | p95 15.591 | max 58.717 (frame 520) | draw calls p95 3458 | falling parts at most 17 | piece rebuild us mean 2038 | max 7638 (324) | chunk rebuild us mean 1747 | max 4209 (338) | dig expected 677.5 cubes (60 a second over 11.29 s), removed 324 cubes of pieces and 338 cells of the ground | support pass us mean 178 | max 597 (280)
dig slow frame 520 at 4.45 s: 58.7 ms | last second's most: process 16.65 ms, physics process 1.67 ms | physics steps 3 | render cpu 3.86 ms, gpu 5.62 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the dig: static 540.8 MB, video 241.5 MB (textures 135.4 MB, buffers 91.0 MB)
burst: frame ms (1200 frames) mean 7.196 | p50 6.590 | p95 11.472 | max 23.515 (frame 1) | draw calls p95 3660 | falling parts at most 10 | piece rebuild us none | chunk rebuild us none | bursts us mean 2971 | max 4831 (18) | support pass us mean 191 | max 346 (28)
memory after the burst: static 543.1 MB, video 247.1 MB (textures 135.4 MB, buffers 96.6 MB)
```

Run 4:

```text
load: 15.26 s from start to the first frame drawn (before the build 1.48 s, build 13.36 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.763 | p50 7.630 | p95 9.927 | max 16.915 (frame 8) | draw calls p95 3849 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 8.027 | p50 7.623 | p95 11.023 | max 58.211 (frame 1) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 25541 (240 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.07 s: 58.2 ms | last second's most: process 9.51 ms, physics process 0.10 ms | physics steps 3 | render cpu 6.15 ms, gpu 4.70 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.4 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 8.768 | p50 7.710 | p95 14.943 | max 39.591 (frame 733) | draw calls p95 3461 | falling parts at most 17 | piece rebuild us mean 1929 | max 6453 (313) | chunk rebuild us mean 1698 | max 5050 (315) | dig expected 631.3 cubes (60 a second over 10.52 s), removed 313 cubes of pieces and 315 cells of the ground | support pass us mean 171 | max 682 (270)
dig slow frame 733 at 6.02 s: 39.6 ms | last second's most: process 17.86 ms, physics process 1.68 ms | physics steps 2 | render cpu 3.66 ms, gpu 6.03 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the dig: static 540.9 MB, video 240.6 MB (textures 135.4 MB, buffers 90.1 MB)
burst: frame ms (1200 frames) mean 6.511 | p50 6.256 | p95 8.642 | max 17.261 (frame 80) | draw calls p95 3621 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2491 | max 4435 (16) | support pass us mean 169 | max 264 (26)
memory after the burst: static 542.8 MB, video 245.9 MB (textures 135.4 MB, buffers 95.4 MB)
```

Run 5:

```text
load: 15.25 s from start to the first frame drawn (before the build 1.48 s, build 13.36 s, first frame 0.42 s)
drive: frame ms (1200 frames) mean 7.556 | p50 7.431 | p95 9.746 | max 48.871 (frame 2) | draw calls p95 3845 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
drive slow frame 2 at 0.07 s: 48.9 ms | last second's most: process 17.80 ms, physics process 0.07 ms | physics steps 3 | render cpu 13.42 ms, gpu 48.20 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
memory after the drive: static 531.7 MB, video 223.8 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.369 | p50 7.150 | p95 8.929 | max 30.120 (frame 1) | draw calls p95 3263 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13195 (240 cubes of 8 pieces, in one batch)
collapse slow frame 1 at 0.03 s: 30.1 ms | last second's most: process 6.37 ms, physics process 0.05 ms | physics steps 2 | render cpu 2.61 ms, gpu 4.90 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3
memory after the collapse: static 532.3 MB, video 225.5 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 8.042 | p50 7.415 | p95 12.718 | max 17.639 (frame 926) | draw calls p95 3457 | falling parts at most 17 | piece rebuild us mean 1694 | max 5355 (289) | chunk rebuild us mean 1422 | max 4252 (289) | dig expected 579.0 cubes (60 a second over 9.65 s), removed 289 cubes of pieces and 289 cells of the ground | support pass us mean 164 | max 350 (251)
memory after the dig: static 540.7 MB, video 241.1 MB (textures 135.4 MB, buffers 90.6 MB)
burst: frame ms (1200 frames) mean 7.196 | p50 6.776 | p95 10.721 | max 18.411 (frame 469) | draw calls p95 3657 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2887 | max 5892 (18) | support pass us mean 190 | max 344 (28)
memory after the burst: static 542.7 MB, video 246.7 MB (textures 135.4 MB, buffers 96.3 MB)
```

Every logged frame, beside pip's (drive 56.2 and 73.3 ms, collapse 25.8 and
28.2 ms). The render times are the last measured, the frame before's or
older; "last second's most" is the engine's maximum over the second
before:

| Run | Phase | Frame | At | Time | Last second's most: process, physics process | Physics steps | Render CPU, GPU | Pipelines compiled | Reading |
|---|---|---|---|---|---|---|---|---|---|
| 1 | drive | 2 | 0.09 s | 74.9 ms | 13.58 ms, 0.03 ms | 5 | 10.41 ms, 74.20 ms | none | the drive's start; GPU-bound as far as the counters tell |
| 1 | drive | 3 | 0.17 s | 80.6 ms | 13.58 ms, 0.03 ms | 5 | 6.06 ms, 79.46 ms | none | the drive's start; GPU-bound as far as the counters tell |
| 1 | drive | 4 | 0.22 s | 47.2 ms | 80.48 ms, 0.04 ms | 3 | 6.57 ms, 45.81 ms | none | the drive's start; GPU-bound as far as the counters tell |
| 1 | collapse | 1 | 0.03 s | 29.6 ms | 6.95 ms, 0.06 ms | 2 | 2.73 ms, 5.00 ms | surface 4, specialization 3 | the cut's frame; the cut 13.4 ms of it |
| 2 | collapse | 1 | 0.03 s | 30.2 ms | 7.47 ms, 0.07 ms | 2 | 3.04 ms, 4.94 ms | surface 4, specialization 3 | the cut's frame; the cut 13.3 ms of it |
| 2 | collapse | 63 | 0.52 s | 42.7 ms | 26.50 ms, 2.15 ms | 2 | 3.58 ms, 7.17 ms | none | not accounted for by the counters |
| 2 | collapse | 980 | 7.71 s | 38.6 ms | 7.79 ms, 0.49 ms | 2 | 3.49 ms, 6.80 ms | none | not accounted for by the counters |
| 3 | collapse | 1 | 0.05 s | 40.1 ms | 10.86 ms, 0.09 ms | 2 | 3.52 ms, 4.70 ms | surface 4, specialization 3 | the cut's frame; the cut 18.0 ms of it |
| 3 | dig | 520 | 4.45 s | 58.7 ms | 16.65 ms, 1.67 ms | 3 | 3.86 ms, 5.62 ms | none | not accounted for by the counters |
| 4 | collapse | 1 | 0.07 s | 58.2 ms | 9.51 ms, 0.10 ms | 3 | 6.15 ms, 4.70 ms | surface 4, specialization 3 | the cut's frame; the cut 25.5 ms of it |
| 4 | dig | 733 | 6.02 s | 39.6 ms | 17.86 ms, 1.68 ms | 2 | 3.66 ms, 6.03 ms | none | not accounted for by the counters |
| 5 | drive | 2 | 0.07 s | 48.9 ms | 17.80 ms, 0.07 ms | 3 | 13.42 ms, 48.20 ms | none | the drive's start; GPU-bound as far as the counters tell |
| 5 | collapse | 1 | 0.03 s | 30.1 ms | 6.37 ms, 0.05 ms | 2 | 2.61 ms, 4.90 ms | surface 4, specialization 3 | the cut's frame; the cut 13.2 ms of it |

The drive's frames at its start are as in round 0: the GPU render time last
measured is close to the frame's own and nothing compiles. The cut's frame,
29.6 to 58.2 ms (the cut 13.2 to 25.5 ms of it), is the only frame with
pipelines compiled (4 surface, 3 specialization) in every run; it is
heavier than pip's 25.8 and 28.2 ms and within round 0's 27.8 to 49.5 ms,
but for run 4's 58.2 ms, whose cut took 25.5 ms; that frame came about 20 s
before the Blender job showed, and the sampler saw nothing else then. Run
4's dig frame 733 came about when the Blender job showed. The other frames over 25 ms (collapse 63 and 980 in run 2, dig 520
in run 3 and 733 in run 4) show 2 or 3 physics steps, render times under
7.2 ms and no compiles: the counters do not account for them.

#### `--bench-collapse`

Three runs with `--log-slow-frames`, 20:25:10 to 20:25:46. No other Godot or
Blender process showed in the sampler. The district is unchanged by this
round; the runs are a repeat of round 0's.

Run 1:

```text
projectiles alive at end: 0
frame time ms (1576 frames): mean 2.593 | p50 2.305 | p95 4.939 | max 23.250
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 23.3 ms at 0.02 s, 8.4 ms at 1.65 s, 7.8 ms at 0.92 s, 7.3 ms at 0.03 s, 7.3 ms at 1.35 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

Run 2, its first report, then the frame-time line of each report it printed after:

```text
projectiles alive at end: 0
frame time ms (644 frames): mean 6.374 | p50 2.087 | p95 16.547 | max 134.098
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.09 s after the pillars broke
slowest frames: 134.1 ms at 1.05 s, 32.1 ms at 3.26 s, 31.8 ms at 3.16 s, 31.3 ms at 3.30 s, 30.6 ms at 3.08 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
slow frame 452 at 1.05 s: 134.1 ms | last second's most: process 7.65 ms, physics process 18.44 ms | physics steps 8 | render cpu 0.63 ms, gpu 1.02 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
slow frame 453 at 1.08 s: 27.9 ms | last second's most: process 7.65 ms, physics process 18.44 ms | physics steps 2 | render cpu 0.78 ms, gpu 1.31 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
slow frame 581 at 3.08 s: 30.6 ms | last second's most: process 2.82 ms, physics process 2.40 ms | physics steps 1 | render cpu 0.74 ms, gpu 2.23 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
slow frame 585 at 3.16 s: 31.8 ms | last second's most: process 2.82 ms, physics process 2.40 ms | physics steps 2 | render cpu 0.70 ms, gpu 2.28 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
slow frame 590 at 3.26 s: 32.1 ms | last second's most: process 4.32 ms, physics process 1.93 ms | physics steps 2 | render cpu 0.68 ms, gpu 2.30 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
slow frame 592 at 3.30 s: 31.3 ms | last second's most: process 4.32 ms, physics process 1.93 ms | physics steps 1 | render cpu 0.69 ms, gpu 2.30 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
slow frame 596 at 3.36 s: 25.3 ms | last second's most: process 4.32 ms, physics process 1.93 ms | physics steps 1 | render cpu 0.69 ms, gpu 2.97 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0
```

```text
frame time ms (645 frames): mean 6.419 | p50 2.087 | p95 16.549 | max 134.098
frame time ms (646 frames): mean 6.427 | p50 2.087 | p95 16.549 | max 134.098
frame time ms (647 frames): mean 6.440 | p50 2.087 | p95 16.549 | max 134.098
frame time ms (648 frames): mean 6.454 | p50 2.091 | p95 16.549 | max 134.098
frame time ms (649 frames): mean 6.468 | p50 2.091 | p95 16.549 | max 134.098
frame time ms (650 frames): mean 6.482 | p50 2.094 | p95 16.549 | max 134.098
frame time ms (651 frames): mean 6.496 | p50 2.094 | p95 16.549 | max 134.098
frame time ms (652 frames): mean 6.510 | p50 2.094 | p95 16.549 | max 134.098
frame time ms (653 frames): mean 6.522 | p50 2.094 | p95 16.549 | max 134.098
frame time ms (654 frames): mean 6.537 | p50 2.096 | p95 16.549 | max 134.098
frame time ms (655 frames): mean 6.552 | p50 2.096 | p95 16.549 | max 134.098
frame time ms (656 frames): mean 6.565 | p50 2.101 | p95 16.549 | max 134.098
frame time ms (657 frames): mean 6.579 | p50 2.101 | p95 16.549 | max 134.098
frame time ms (658 frames): mean 6.592 | p50 2.106 | p95 16.549 | max 134.098
frame time ms (659 frames): mean 6.606 | p50 2.106 | p95 16.549 | max 134.098
```

Run 3:

```text
projectiles alive at end: 0
frame time ms (2168 frames): mean 1.890 | p50 1.702 | p95 3.192 | max 19.617
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 19.6 ms at 0.02 s, 6.0 ms at 0.02 s, 5.1 ms at 0.22 s, 5.0 ms at 0.92 s, 4.8 ms at 0.24 s
slow frames: each recorded frame over 25.0 ms, its index among the recorded frames and its end after the break
```

Run 3 is like round 0's six: the break's frame the slowest, 19.6 ms at
0.02 s, nothing over 25 ms, settled at 4.08 s. Run 1 too in its slowest
frames (23.3 ms at 0.02 s, then 8.4 ms), though it recorded 1576 frames,
mean 2.6 ms, where round 0's recorded 1994 to 2192, mean 1.9 to 2.1 ms.
**Run 2 was not**: it recorded 644 frames in 4.09 s, its mean frame 6.4 ms,
and its first report logged seven frames over 25 ms: 134.1 ms at 1.05 s
with 8 physics steps and render times of 0.6 and 1.0 ms, the next frame
27.9 ms, and five frames of 25.3 to 32.1 ms at 3.08 to 3.36 s, 1 or 2
physics steps each, render CPU under 0.8 ms, GPU 2.2 to 3.0 ms, no
compiles. These are the "about 32 ms mid-fall" frames of carried
item 2, back in this run only, together with a stall. After its report the
run printed the report 15 times more, one frame longer each (the last 659
frames, adding an eighth logged frame, 35.5 ms at 4.13 s), before the quit
took effect:
`DevRunOptions._process` reports and calls `quit` each frame it finds the
collapse settled, and a quit takes effect only after the frame. No other
`--bench-collapse` run of this task did this. The sampler saw no other Godot
or Blender process; the cause is not known.

#### The gate

**The gate holds**, on the first three rendered runs after the change, as
written: every phase's p95 under 16.7 ms, the highest 12.165 ms (the dig,
run 1), 4.535 ms inside; every load under 20 s, the longest 17.00 s (run 2),
3.00 s inside; no error, Jolt limit or `Too many instances using shader
instance variables` line. No Jolt limit raised; `project.godot` unchanged.
The round-0 gate above stands as the settle's record, outside the gate.

**It did not hold in QA's runs.** quinn-qa's three runs at `7fad0e0`, the later
fixes of pull request #63, loaded in 22.11, 15.03 and 15.10 s: the first is over
the 20 s limit, so by the rule agreed the gate failed (comment of 2026-12-29 on
pull request #61). Issue #65 and plan 1c replace this gate, with stand-ins for
the distant buildings.

#### Captures

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn -- --capture-dir=<scratch>/caps
```

A run separate from the others, 20:25:46 to 20:26:38, no other Godot or
Blender process showing; load 15.13 s, no error line. Its collapse capture
is copied to `workspace/2026-12-25_scrap-arena/captures/` as
`cubes-stage-2-scale-collapse.png`; the drive, dig and burst captures in the
folder stay those of round 0 (the dig and burst there followed the settle;
this run's dig and burst captures show the same streets with like damage).

- **`cubes-stage-2-scale-collapse.png`**, the cut to the ground, the
  phase's middle frame (frame 600): the tower from 60 m, upright and whole
  to the eye but for its top two storeys, where a wall panel stands out of
  line and a gap shows by the top-right corner. Its ground storey is gone
  from under it and the storey above stands on the ground. A headless check
  at the same frame (`<scratch>/collapse_look.gd`): the top from 50.25 m to
  47.80 m, 2.45 m lower, the height of the ground storey's cubes from the
  middle layer down; no piece of the tower standing as a building piece; 102
  bodies, 8 still falling at that frame headless. **The tower drops straight
  down into its lot and lands upright; it does not topple.** The cut is even
  on all four sides, so nothing tips it.
- **`cubes-stage-2-scale-settle.png`** (renamed from round 0's
  `cubes-stage-2-scale-collapse.png`, described above under "Captures"):
  the settle, the tower 0.52 m lower and whole.

## Final review fixes

Date: 2026-12-29. Same machine and engine as above. On branch
`31-final-fixes` from `63fa92f` (`31-scale-gate`, PR #61, Task 6 and its fix
round 1). The final review of the whole branch (`929ff37..63fa92f`) found two
Important bugs and a list of minors; this section records the one wave that
fixes them. The code and tests are commit `c0e09d9`; every run below but the
RED ones and the "before" runs of `--bench-collapse` is on that code.

### I1. A piece hit in a batch that falls in the same round

**Cause.** `_end_batch` followed each noted piece once per round, by a list
made at the round's start. A piece earlier in the list (a pillar cut
through) could let a later one fall in its support pass (the slab it held):
`FallingPiece.replace` took the slab's cubes and the slab was queued for
deletion. When the loop reached the slab, it took the `else` branch
(`show_cubes` on the queued piece) or returned early in `_break_emptied`, and
`_after_fall_change` never ran on its body. A slab cut in two fell as one body
of two groups; a slab emptied left a body of no cube, drawn and collided,
with no `part_broken`, and `replace` set a mass of 0, which the engine
refused.

**Fix** (`building.gd`, `falling_piece.gd`). A piece stays in
`Building._changed` until its turn in the round comes, and is taken out
there. `_fall` moves the note of a piece still waiting its turn to its
falling body (`note_changed(body)`), so the batch's next round follows the
change there: the body splits, or goes with `part_broken`. The reviewer's
fix noted every body that falls while a batch runs; every collapse runs
inside `_end_batch`, so that would have run the flood fill of `groups()` on
every whole piece that falls. Only a piece whose change was not followed yet
is moved. `replace` sets the body's mass only when the piece's is over 0; a
body of no cube keeps the engine's default until its building frees it in
the next round.

**Test** (`test_cubes_split.gd`, `_check_a_slab_hit_in_the_batch_that_drops_it`):
one batch cuts a concrete pillar through at its fifth layer and hits the slab
it holds, cut through at x = 10 or emptied. With `Building.timing_support`
on, `Building.support_pass_us` counts the batch's support passes: one in
each case, the pillar's (Task 2's deferred Review Focus 1 gap: a batch is one
consequence).

RED, on `63fa92f` with only the test added:

```text
FAIL  a slab cut through at x = 10 in the batch that cuts the pillar under it falls in that batch (["PillarPart1", "Slab"]) and splits as it falls: its body keeps the 380 cubes at x < 10 (2 groups), a falling part SlabPart1 holds the 0 at x > 10 (0 groups), each weighing its share (380.0 and 0.0); one support pass ran (1) and nothing is left noted (0)
ERROR: Condition "p_mass <= 0" is true.
   at: set_mass (scene/3d/physics/rigid_body_3d.cpp:343)
   GDScript backtrace (most recent call first):
       [0] replace (res://scripts/structures/falling_piece.gd:156)
       [1] _fall (res://scripts/structures/building.gd:550)
       [2] _collapse (res://scripts/structures/building.gd:541)
       [3] _after_change (res://scripts/structures/building.gd:413)
       [4] _end_batch (res://scripts/structures/building.gd:313)
       [5] batch (res://scripts/structures/building.gd:251)
       [6] _check_a_slab_hit_in_the_batch_that_drops_it (res://tests/test_cubes_split.gd:461)
       [7] _run (res://tests/test_cubes_split.gd:80)
       [8] _check_a_freed_piece_in_a_batch (res://tests/test_cubes_split.gd:427)
       [9] _physics_frames (res://tests/test_cubes_split.gd:810)
FAIL  a slab emptied in the batch that cuts the pillar under it falls in that batch and its body goes, emitting part_broken once (0, not it), out of the way (layer 4, drawn) and no longer among the falling; one support pass ran (1), nothing is left noted (0), and every falling body weighed more than 0 ([16.0, 1.0])
cubes split: FAIL (2 failed)
```

GREEN, after the fix:

```text
PASS  a slab cut through at x = 10 in the batch that cuts the pillar under it falls in that batch (["PillarPart1", "Slab", "SlabPart1"]) and splits as it falls: its body keeps the 200 cubes at x < 10 (1 groups), a falling part SlabPart1 holds the 180 at x > 10 (1 groups), each weighing its share (200.0 and 180.0); one support pass ran (1) and nothing is left noted (0)
PASS  a slab emptied in the batch that cuts the pillar under it falls in that batch and its body goes, emitting part_broken once (1, it), out of the way (layer 0, hidden) and no longer among the falling; one support pass ran (1), nothing is left noted (0), and every falling body weighed more than 0 ([16.0, 1.0])
cubes split: PASS
```

The support-pass count passes before the fix too: the bug was what the
batch did after its pass, not how many passes it ran. The `p_mass` error
line is gone after the fix. The reviewer's probe (`probe_batch_fall.gd`,
scratch), before and after:

```text
before: empty_slab=false: slab body standing=380 groups=2 redraws=1 colliders=2 mass=380.000 queued=false part_broken=0 bodies=["PillarPart1", "Slab"]
before: ERROR: Condition "p_mass <= 0" is true.
before: empty_slab=true: slab body standing=0 groups=0 redraws=0 colliders=1 mass=1.000 queued=false part_broken=0 bodies=["PillarPart1", "Slab"]
after:  empty_slab=false: slab body standing=200 groups=1 redraws=1 colliders=1 mass=200.000 queued=false part_broken=0 bodies=["PillarPart1", "Slab", "SlabPart1"]
after:  empty_slab=true: slab body standing=0 groups=0 redraws=0 colliders=1 mass=1.000 queued=true part_broken=1 bodies=["PillarPart1", "Slab"]
```

### I2. A settled part hangs in the air once the part it lies on goes

**Cause.** Task 4 made settled parts diggable, but only a settled part that
itself splits wakes (D10). A part settled on another stays frozen static
however much of the lower one is dug away, or when the lower one is freed.

**Fix** (`falling_piece.gd`, `building.gd`). A falling piece joins the scene
tree group `FallingPiece.SETTLED_GROUP` when it settles and leaves it when it
wakes. `FallingPiece.wake_what_rests_on` wakes every settled piece whose
`_under`, what it found under it when it settled, holds this one, and every
settled piece resting on those in turn: each falls again under the rest
rules and settles anew. The building calls it from `_part_broken`, before
the body goes, and from `_after_fall_change` when the body lost cubes (its
mesh was drawn again). A dig far from what lies on the body still wakes it;
it falls no distance, rests `REST_SECONDS` and settles again.

**Test** (`test_cubes_falling.gd`, `_check_a_part_settled_on_a_dug_part`,
two check lines; `EXPECTED_CHECKS` 9 to 12 with T4's line): two floor slabs,
one on the other, knocked over together and settled. The lower one is
destroyed whole, or its 12 columns of cells from x = 0 are, which leaves it
settled and one group under x > 1 m, right of the upper slab's centre. The
staging waits one physics frame after making the floor: the floor is moved
into place in the tree, and built in the same frame the upper slab found the
unmoved floor's top under it and stood on the ground.

RED, with the wake left out (`wake_what_rests_on` returning at once, the
code as before for this rule; I1's fix in place):

```text
FAIL  a floor slab settled on another (yes, at y 0.75), whose lower slab is destroyed whole in one batch and freed (yes), wakes at once (no) and falls to the floor, where it settles again (yes, its lowest cube's bottom at 0.500 m)
FAIL  a floor slab settled on another (yes), whose lower slab loses its 12 columns of cells from x = 0 in one batch and stays settled, one group (yes), wakes at once (no) and tips off it to the floor, where it settles again (yes, its lowest cube's bottom at 0.500 m)
cubes falling: FAIL (2 failed)
```

GREEN:

```text
PASS  a floor slab settled on another (yes, at y 0.75), whose lower slab is destroyed whole in one batch and freed (yes), wakes at once (yes) and falls to the floor, where it settles again (yes, its lowest cube's bottom at -0.012 m)
PASS  a floor slab settled on another (yes), whose lower slab loses its 12 columns of cells from x = 0 in one batch and stays settled, one group (yes), wakes at once (yes) and tips off it to the floor, where it settles again (yes, its lowest cube's bottom at 0.001 m)
cubes falling: PASS
```

In RED, "settles again (yes)" is the upper slab never having woken; its
lowest cube's bottom stays at 0.500 m, on top of where the lower slab was.
The reviewer's probe (`probe_hover.gd`, scratch), before and after:

```text
before: low freed: true; high settled true, high y 0.750 (floor top 0, slab half height 0.25)
after:  low freed: true; high settled true, high y 0.238 (floor top 0, slab half height 0.25)
```

### The minors

- **M1. The crush hits are batched.** `FallingPiece._physics_process` deals
  the hits of a step, one for each point of contact (up to 8 per struck
  piece), inside one `Building.batch`: a piece struck at several points is
  drawn, collided and passed for support once. Measured below.
- **M3. Stale comments.** `impact_effects.gd` (only falling pieces and parts
  strike; a CubeFragment strikes nothing), `test_m2_stage7_support.gd`'s two
  notes on the legs' fragments (gone since Task 5: none is left to clear, and
  the check's line counts 0), `test_cubes_split.gd`'s header (the support
  graph read on cubes), `cube_contacts.gd`'s `face_contact` (the limit is
  88.85 degrees for a 0.5 m cell face).
- **M4. Plan records.** The plan's Status line, Task 6's Result in the
  "done on … on branch …" form, and the cut amendment's two checks by name.
- **M5.** `player_robot.gd` reads `HoleRule.PROBE`. The alias
  `RobotBody.HIT_PROBE` stays: `test_stage2c.gd` reads it.
- **M6.** `FallingPiece._centre_of` is public as `centre_of`.
- **M7.** `Building.batch`'s doc says the action must not await.
- **M8.** `test_scale_bench.gd`'s loop and lambda over the bodies are
  untyped, with an `is_instance_valid` guard.
- **M9.** `DevRunOptions` prints the bench report once (`_reported`).
- **M10.** `PieceView.hide_cell` and `hide_cells` say they are for tests
  only and go round the rules.
- **T2.** `PieceView.groups()` says its array is the view's own: read it,
  do not modify it.
- **T3a.** `BuildingPiece.setup` asserts that a piece without cubes has no
  turn.
- **T3b.** `Building.add_piece` asserts the piece is in the tree.
- **T3c** (`test_cubes_support.gd`,
  `_check_a_pillar_dug_at_its_top_drops_what_it_held`): coverage, passing on
  its first run. With `drop_cells`' `_above` loop removed by hand it fails
  (the slab still rests on all four), so it reads that branch.

  ```text
  PASS  a floor slab on four pillars (["PillarMM", "PillarMP", "PillarPM", "PillarPP"]), the 4 cubes of the top layer of the one at (+3, +3) destroyed, no longer rests on it and stands on the other three (["PillarMM", "PillarMP", "PillarPM"]); the pillar, on the ground, stands (fell: [])
  ```

- **T4** (`test_cubes_falling.gd`, a line after
  `_check_a_falling_part_carries_its_look`): coverage, passing on its first
  run.

  ```text
  PASS  split mid-air, the body that keeps the lower cubes moves on as their centre did: its velocity (2.5, -2.0, 0.5) ((2.5, -2.0, 0.5) expected, its spin times the offset of those cubes' centre from the centre of mass, plus its velocity), with the same spin ((0.0, 0.0, 2.0))
  ```

- **T6a.** "Slow frames" above: render CPU time 9.2 to 13.7 ms (the table's
  least is 9.19 ms, run 1, burst 970).
- **T6b.** The plan's Task 6 Result: the slow `--bench-collapse` run had a
  heavy tail, not slow frames throughout (p50 2.087 ms).

### T2b. The catwalk leg's 7 ram blows

Traced with a scratch script (`trace_ram.gd`, not committed) that deals the
blows as `_cut_by_ram` does: 56 each at the middle of the leg's +x face at
layer 4, along -x, the cube health of 40 a cube. The entry cell is
`(0, 4, 3)`. Per blow, the cubes that lost health, before and after:

```text
groups as built: ["34 ", "2 [(0, 2, 2), (0, 2, 3)]", "2 [(0, 6, 2), (0, 6, 3)]"]
blow 1 (56): (0, 2, 2) 40->0, (0, 2, 3) 40->0, (0, 4, 2) 40->24, (0, 4, 3) 40->0, (0, 6, 2) 40->0, (0, 6, 3) 40->0 | dealt 216 | layer 4 left 184 | groups [33] | splits 0
blow 2 (56): (0, 4, 1) 40->8, (0, 4, 2) 24->0 | dealt 56 | layer 4 left 128 | groups [32] | splits 0
blow 3 (56): (0, 3, 1) 40->32, (0, 4, 1) 8->0, (0, 4, 4) 40->0 | dealt 56 | layer 4 left 80 | groups [30] | splits 0
blow 4 (56): (0, 3, 1) 32->0, (0, 3, 4) 40->16 | dealt 56 | layer 4 left 80 | groups [29] | splits 0
blow 5 (56): (0, 3, 4) 16->0, (0, 5, 1) 40->0 | dealt 56 | layer 4 left 80 | groups [27] | splits 0
blow 6 (56): (0, 4, 0) 40->24, (0, 5, 4) 40->0 | dealt 56 | layer 4 left 64 | groups [26] | splits 0
blow 7 (56): (0, 4, 0) 24->0, ... | layer 4 left 0 | groups [5] | splits 1
```

(Blow 1's braces, `(0, 2, 2..3)` and `(0, 6, 2..3)`, are the two pairs
crumbling, D5, not damage dealt. Blow 7's other cells are the cubes that
went to the part, read as 0 on the piece, and the crumbs.)

The cause, two things together:

- **The hole rule spends what is left on the nearest cubes, whatever their
  layer.** From the entry at the middle of the face, layer 4's middle cubes
  are 0.25 m away, its posts at z = 1 and 4 0.75 m, and the posts of layers
  3 and 5 at z = 1 and 4, which `##..##` leaves beside the cut, at a
  weighted distance of `sqrt(0.75² + 0.5²)` = 0.90 m: nearer than layer 4's
  outer posts at z = 0 and 5, 1.25 m. So blows 3 to 6 spend 160 on those
  four cubes of layers 3 and 5 before layer 4's outer posts take any.
- **The ram's aim does not move.** `_cut_by_ram` hits the middle of the face
  every blow; the guns' aim moves to the standing cube of the layer nearest
  the middle once the middle is shot through (`_shot_target`). Every blow
  enters at the hole and spreads outwards from it.

The damage to the split adds up so: layer 4, 232 (40 on each of five
cubes, and 32 of the 40 of the last, at z = 5, in the blow that split it);
layers 3 and 5, 160; together 392, 7 blows of 56. The split comes once the post at z = 0 is cut at layer 4: with
the braces gone and layer 4's middle cut, the leg is a ring joined only at
layer 8, so cutting one post separates its lower post (5 cubes, which keeps
the piece by D4) from the rest. D11's formula counts the layer's 240 (6 cubes
of 40), 5 blows, and none of the 160 spent beside it. No value was changed;
the owner judges the band at Task 7.

### Every suite

The plan's command plus `tests/check_physics_engine.gd`, one process per
file, each log kept, on the code of `c0e09d9` before its commit: no FAIL
line, `tests/test_stage6.gd` included, in 643 s. `check_physics_engine`
printed `physics_engine setting: Jolt Physics`; no log has a `SCRIPT ERROR`
or `Assertion failed` line (so T3a's and T3b's asserts hold on every
suite's staging). The error and warning lines are the known ones:
`ERROR: Unknown module type 'no_such_module'` (twice), the hangar's save
that does not build (twice) and the Jolt pin joint bias warning (once).

### Measurements

M1, I1 and I2 change code the gate measures, so the rendered runs were made
again on the fixed code. They were first blocked: from 20:30 to 23:02 on
2026-12-29 a game (`DuneSandbox-Win64-Shipping`) held the GPU at 50 to 78 %.
They ran on 2026-12-30 from 00:07 to 00:11, once the game was closed, one
after another. Every run was waited on until no other Godot or Blender
process ran, and the GPU's load was sampled beside each. None was re-rolled.

**The machine.** No game was running. The heaviest processes by CPU time were
GameManagerService3, Microsoft Defender, Git Bash (other sessions),
Edge WebView, Discord and node. The NVIDIA overlay (five `NVIDIA` processes)
was running. The GPU was at 2 to 13 % at the start of each run. None of the
logs has an `ERROR`, `WARNING`, `SCRIPT ERROR`, Jolt limit or
`Too many instances using shader instance variables` line.

**M1, the crush hits batched.** Three `--bench-collapse --log-slow-frames` runs
each, at 1600x900. *Before* is `63fa92f`'s code, in a separate checkout
imported for the purpose and then removed. *After* is this head's code.

| Run | Frames | Mean | p50 | p95 | Max | Frames over 25 ms |
|---|---|---|---|---|---|---|
| before 1 | 970 | 4.222 | 3.879 | 7.200 | 35.668 | 1: the break, 35.7 at 0.03 s |
| before 2 | 749 | 5.474 | 4.283 | 10.094 | 123.105 | 7: 42.3 at 0.04 s, 40.6 at 0.08 s, 33.2 at 1.87 s, 62.7 at 2.22 s, 123.1 at 2.38 s, 120.7 at 2.52 s, 97.5 at 4.08 s |
| before 3 | 863 | 4.743 | 4.342 | 7.858 | 29.780 | 1: the break, 29.8 at 0.03 s |
| after 1 | 1096 | 3.736 | 3.349 | 7.481 | 30.780 | 1: the break, 30.8 at 0.03 s |
| after 2 | 1805 | 2.271 | 2.014 | 4.502 | 23.805 | none |
| after 3 | 1631 | 2.507 | 2.223 | 4.873 | 23.534 | none |

- In every run the workshop settles 4.08 or 4.09 s after the break, with at
  most 30 parts falling at once, the same as before the fix.
- Before run 2's frames during the fall had physics steps 2 to 6 and render
  times of 1.3 to 2.5 ms. There were no pipeline compilations after 0.08 s.
  The counters therefore point at the physics frame, not at rendering. Those
  frames are the "about 32 ms frames during the fall" carried from Task 1,
  here larger.
- None of the after runs has a frame over 25 ms after the break frame. The
  after runs' p95 is lower in two of three runs.
- Plainly: the crush batch is consistent with removing the slow frames
  during the fall, but three runs a side do not separate it from run-to-run
  noise. The before checkout was freshly imported, and its first run of the
  three was not the slow one.

**The gate on the fixed code.** Three rendered runs of
`godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`:

| Run | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 |
|---|---|---|---|---|---|
| 1 | 16.15 | 11.121 | 11.145 | 10.106 | 9.112 |
| 2 | 14.85 | 9.561 | 8.620 | 8.535 | 7.016 |
| 3 | 14.94 | 9.669 | 8.922 | 9.628 | 8.342 |

- **The gate holds.** Every phase's p95 is under 16.7 ms; the highest is
  11.145 ms, collapse, run 1. Every load is under 20 s; the longest is
  16.15 s, run 1. No line reports an error.
- **Against Task 6's gate runs before the fixes** (drive 9.472 to 9.850,
  collapse 8.493 to 8.570, dig 7.768 to 12.165, burst 6.856 to 9.714, load
  14.82 to 17.00 s):
  - Runs 2 and 3 are within or near those ranges.
  - Run 1, the first after the import, is higher in drive and collapse.
  - With one run of each kind, this is not separated from noise.
- **The cut** is 13.5 to 16.5 ms (240 cubes of 8 pieces, in one batch). The
  collapse's slowest frame is frame 1 in every run: 37.8, 29.9 and 32.6 ms.
  That is the cut's own frame, as in Task 6.
- **The support pass** in dig has a mean of 147 to 172 µs and a maximum of
  400 µs. In burst it has a mean of 189 to 244 µs and a maximum of 319 µs.
  This is the same order as Task 6. The I2 wake walk shows no cost there.
- **Other slowest frames per phase:**
  - drive: 19.2, 25.8 and 18.3 ms, in frames 7, 2 and 15, at the start of
    the drive;
  - dig: 18.9, 13.2 and 13.6 ms;
  - burst: 31.7 ms in run 1's frame 1099, and 17.2 and 22.5 ms in frame 1
    of runs 2 and 3.
  
  These were not logged runs, so there are no counters for them.

## Plan 1c: the load by parts

Date: 2026-12-30, from 01:16 to 01:50, same machine and engine as above.
Plan 1c (`docs/scrap-arena/cube-structures-plan-1c.md`), Task 1, on branch
`65-stand-ins` from `1b269b7` (plan 1b's final head with
`concept/scrap-arena` merged in, which brings plan 1c). Every run below is
on the working tree of that branch before the task's commit; the scripts
committed are the ones run, except the diagnostic runs, whose one change is
named with them. Commands use `godot` for `<godot-4.8-console-exe>` and run
from `projects/scrap-arena/game`.

### What changed

- **The load line by parts (D10).** `ScaleBench.build()` times each of its
  parts into `load_us`, in microseconds, one after the other, so they make
  the whole build: `look` (the sky, the sun and the camera), `placements`
  (every lot's placements and the piece types they use), `types` (each
  type's meshes made from its cube model, `meshes`, and its cubes' arrays
  read back, merged into the mesh and boxes its pieces share, and their
  health summed, `cube_arrays`: `ScaleBench.load_types`), `ground`, and
  `buildings`, with `contacts` beside it (`contacts_between`, between
  pieces, and `contacts_ground`, on the ground). The stand-ins' part comes
  with them, in Task 4.
- **The types before the buildings.** That work was made by the first piece
  of each type as it was built, inside the buildings' time. `load_types`
  makes it first, for the types the lots use, so the buildings' time is the
  pieces' own. It is the same work, done once, at another moment of the
  build.
- **The contacts' time.** `Building` has `timing_contacts`, with
  `contacts_between_us` and `contacts_ground_us`, as it has
  `timing_support` for the support pass: while it is on, `add_piece` sums
  the time of its `CubeContacts.ground_cells` and `CubeContacts.between`
  calls. The bench turns it on for the buildings only. `add_piece` now reads
  the two contacts of a pair before it gives them to the support graph,
  where it gave each as it read it; `between` reads only the two pieces, so
  the graph gets the same contacts.
- **The line.** `ScaleBenchReport.load_line` keeps the old line's start and
  adds the parts:

  ```text
  load: <s> s from start to the first frame drawn (before the build <s> s, build <s> s, first frame <s> s) | build: look <s> s, placements <s> s, types <s> s (meshes <s> s, cube arrays <s> s), ground <s> s, buildings <s> s (contacts <s> s: between pieces <s> s, on the ground <s> s)
  ```

**Same city.** A scratch script (`<scratch>/dump_city.gd`, headless) built
the full city and wrote, for every piece, its building and name, centre,
box, `rests_on` and whether it is among `ground_pieces()`; once on this
task's code and once on `1b269b7`'s. The two files are identical, byte for
byte (`cmp`): 7536 pieces, 3230 of them on the ground.

### The test

`test_scale_bench.gd` has a new `_check_the_load`, run after `build()`:

- **new:** `build()` gives a time over zero for the build and for each part;
- **new:** the look, the placements, the types, the ground and the buildings
  add up to the build's time within 1 % (`PARTS_SHARE`), and the types'
  meshes and cube arrays to the types';
- **new:** the contacts, between pieces and on the ground, add up to the
  contacts' time, which lies within the buildings', and their timing is off
  after the build;
- **new:** `ScaleBenchReport.load_line` gives the line above for a set of
  parts.

`EXPECTED_CHECKS` goes from 43 to 47. Before the change (RED), on
`1b269b7`'s scripts:

```text
SCRIPT ERROR: Parse Error: Cannot find member "timing_contacts" in base "Building".
SCRIPT ERROR: Parse Error: Static function "load_line()" not found in base "ScaleBenchReport".
ERROR: Failed to load script "res://tests/test_scale_bench.gd" with error "Parse error".
```

After it (GREEN), the small city's parts:

```text
PASS  build() gives a time over zero for the build and each of its parts (build 319106 us, look 1931 us, placements 827 us, types 103489 us, meshes 29654 us, cube_arrays 73820 us, ground 43348 us, buildings 169511 us, contacts 139628 us, contacts_between 133273 us, contacts_ground 6355 us; missing or zero: )
PASS  the look, the placements, the types, the ground and the buildings add up to the build's time within 1 % (319106 us of 319106 us), and the types' meshes and cube arrays to the types' (103474 us of 103489 us)
PASS  the contacts' time, between pieces and on the ground, lies within the buildings' time, and their timing is off after the build (139628 us of 169511 us)
PASS  the load line gives the load, what ran before the build, the build and the first frame, then each part of the build (...)
scale bench: PASS
```

### Every suite

```text
> for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t; done
```

One process per file, 01:53:25 to 02:02:53, on the scripts committed:
every file exits with code 0 and every `test_*.gd` prints its `PASS` line,
`scale bench: PASS` among them; `check_physics_engine.gd` prints
`physics_engine setting: Jolt Physics` and its known pin joint bias
`WARNING`. No log has a `SCRIPT ERROR` line. `tests/test_stage6.gd`, the
known flake, passed. A first run of every file on the same scripts, from
01:06 to 01:16, gave the same.

### The machine

The owner has not restarted the machine in this task's time: it last
started on 2026-12-24 at 13:16, so no cold run (D9) was possible. Windows'
power plan is Balanced.

Before each set a script recorded the processes by their CPU over 5 s.
Running in both: Discord, Steam, the Epic Games launcher, the Xbox
services, Razer Synapse and Razer Central with their game manager service
(`GameManagerService3`, about 4 to 5 % of the threads all the time),
Microsoft Defender, Chrome, Edge WebView, Claude Code and Git Bash
processes of other sessions, and **the NVIDIA overlay (five `NVIDIA
Overlay` processes)**. The GPU, an RTX 4070, was 0 to 6 % busy before
each run.

The runs were started by a script (adapted from the one of Task 6's
fixes) that waits until no other Godot or Blender process runs and the GPU
is under 20 % busy, then starts one run, the next straight after; it logs
the GPU's load every 3 s beside each run. It does not wait on the CPU.

- **Set 1**, 01:16:33 to 01:19:23. Before it, at 01:16:19 to 01:16:24, the
  machine was 59 % busy: a `node` process of another session used 54 % of
  the machine's 20 threads, and another session's Godot ran until about
  01:16:30 (the script waited for it). The script's GPU log also listed the
  Godot and Blender processes every 3 s, with a PowerShell call each time;
  it listed only the run's own Godot. No CPU counter was read during the
  runs.
- **Set 2**, 01:29:53 to 01:33:07, 10 min 30 s after set 1 ended. Before it
  the machine was 43 % busy (Defender 7 %, Git Bash 7 %, the Intel energy
  service 4 %, Razer's 4 %, Jellyfin 4 %, `node` 4 %). The GPU log read only
  the GPU. Beside each run, `typeperf` read every second the CPU's total
  load, the run's own Godot process's CPU time, page faults and bytes read,
  the machine's page reads and the disk's bytes read.

No run was repeated, and none had a warm-up before it.

### Set 1

Each run prints the same header:

```text
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4070
scale bench: a city of 1000 m, 361 lots of 40 m, streets 12 m, seed 2812
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
```

Run 1, 01:16:33, GPU 5 to 99 %:

```text
load: 19.17 s from start to the first frame drawn (before the build 1.86 s, build 16.71 s, first frame 0.60 s) | build: look 0.01 s, placements 0.01 s, types 2.04 s (meshes 1.01 s, cube arrays 1.03 s), ground 3.55 s, buildings 11.11 s (contacts 9.59 s: between pieces 7.27 s, on the ground 2.33 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 8.046 | p50 7.369 | p95 13.147 | max 55.991 (frame 148) | draw calls p95 3819 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 532.2 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 8.589 | p50 7.856 | p95 12.560 | max 37.941 (frame 1) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 16024 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.9 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 7.081 | p50 6.563 | p95 10.769 | max 15.186 (frame 1) | draw calls p95 3455 | falling parts at most 16 | piece rebuild us mean 1604 | max 4107 (255) | chunk rebuild us mean 1265 | max 3206 (254) | dig expected 509.9 cubes (60 a second over 8.50 s), removed 255 cubes of pieces and 254 cells of the ground | support pass us mean 157 | max 523 (222)
memory after the dig: static 540.8 MB, video 237.0 MB (textures 135.4 MB, buffers 90.3 MB)
burst: frame ms (1200 frames) mean 6.515 | p50 6.248 | p95 9.708 | max 18.321 (frame 1) | draw calls p95 3623 | falling parts at most 6 | piece rebuild us none | chunk rebuild us none | bursts us mean 2589 | max 5375 (16) | support pass us mean 194 | max 269 (19)
memory after the burst: static 542.8 MB, video 242.3 MB (textures 135.4 MB, buffers 95.5 MB)
```

Run 2, 01:17:30, GPU 0 to 98 %:

```text
load: 15.60 s from start to the first frame drawn (before the build 1.64 s, build 13.50 s, first frame 0.46 s) | build: look 0.00 s, placements 0.02 s, types 1.48 s (meshes 0.74 s, cube arrays 0.74 s), ground 2.71 s, buildings 9.29 s (contacts 8.17 s: between pieces 6.10 s, on the ground 2.07 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.707 | p50 7.742 | p95 10.212 | max 32.459 (frame 1) | draw calls p95 3849 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.8 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 8.846 | p50 8.235 | p95 13.665 | max 47.707 (frame 1) | draw calls p95 3261 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 21569 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.9 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 8.292 | p50 7.676 | p95 12.815 | max 20.644 (frame 1169) | draw calls p95 3457 | falling parts at most 17 | piece rebuild us mean 1843 | max 7423 (298) | chunk rebuild us mean 1502 | max 5404 (298) | dig expected 597.0 cubes (60 a second over 9.95 s), removed 298 cubes of pieces and 298 cells of the ground | support pass us mean 164 | max 366 (255)
memory after the dig: static 541.3 MB, video 237.3 MB (textures 135.4 MB, buffers 90.5 MB)
burst: frame ms (1200 frames) mean 7.507 | p50 6.639 | p95 11.812 | max 24.366 (frame 1) | draw calls p95 3665 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 3430 | max 7109 (19) | support pass us mean 207 | max 367 (21)
memory after the burst: static 543.4 MB, video 242.9 MB (textures 135.4 MB, buffers 96.1 MB)
```

Run 3, 01:18:27, GPU 0 to 99 %:

```text
load: 15.65 s from start to the first frame drawn (before the build 2.11 s, build 13.07 s, first frame 0.47 s) | build: look 0.01 s, placements 0.02 s, types 1.50 s (meshes 0.76 s, cube arrays 0.74 s), ground 2.68 s, buildings 8.86 s (contacts 7.87 s: between pieces 5.86 s, on the ground 2.01 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 8.045 | p50 7.348 | p95 11.325 | max 98.703 (frame 2) | draw calls p95 3792 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.8 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 8.422 | p50 8.003 | p95 11.739 | max 39.680 (frame 1) | draw calls p95 3261 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 17032 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.5 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 9.088 | p50 8.568 | p95 14.638 | max 19.776 (frame 396) | draw calls p95 3463 | falling parts at most 17 | piece rebuild us mean 2083 | max 6498 (321) | chunk rebuild us mean 1819 | max 4612 (327) | dig expected 654.3 cubes (60 a second over 10.91 s), removed 321 cubes of pieces and 327 cells of the ground | support pass us mean 177 | max 541 (275)
memory after the dig: static 541.2 MB, video 237.9 MB (textures 135.4 MB, buffers 91.2 MB)
burst: frame ms (1200 frames) mean 7.645 | p50 7.216 | p95 10.731 | max 20.190 (frame 793) | draw calls p95 3648 | falling parts at most 12 | piece rebuild us none | chunk rebuild us none | bursts us mean 3091 | max 5192 (19) | support pass us mean 205 | max 314 (22)
memory after the burst: static 543.4 MB, video 244.9 MB (textures 135.4 MB, buffers 98.2 MB)
```

### Set 2

The same header. Run 1, 01:29:53, GPU 2 to 89 %:

```text
load: 23.25 s from start to the first frame drawn (before the build 3.82 s, build 18.83 s, first frame 0.60 s) | build: look 0.01 s, placements 0.02 s, types 2.30 s (meshes 1.16 s, cube arrays 1.15 s), ground 4.20 s, buildings 12.30 s (contacts 10.47 s: between pieces 7.99 s, on the ground 2.48 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 9.269 | p50 8.436 | p95 16.928 | max 119.236 (frame 2) | draw calls p95 3694 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.8 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 11.139 | p50 10.235 | p95 18.440 | max 60.395 (frame 1192) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 17733 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.5 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 13.771 | p50 12.646 | p95 23.057 | max 36.111 (frame 713) | draw calls p95 3448 | falling parts at most 17 | piece rebuild us mean 2661 | max 11994 (324) | chunk rebuild us mean 2432 | max 10047 (495) | dig expected 991.5 cubes (60 a second over 16.53 s), removed 324 cubes of pieces and 495 cells of the ground | support pass us mean 213 | max 491 (278)
memory after the dig: static 541.0 MB, video 237.9 MB (textures 135.4 MB, buffers 91.2 MB)
burst: frame ms (1200 frames) mean 12.264 | p50 10.974 | p95 19.623 | max 140.481 (frame 982) | draw calls p95 3652 | falling parts at most 6 | piece rebuild us none | chunk rebuild us none | bursts us mean 4620 | max 9969 (30) | support pass us mean 297 | max 808 (34)
memory after the burst: static 545.6 MB, video 249.0 MB (textures 135.4 MB, buffers 102.3 MB)
```

Run 2, 01:31:16, GPU 3 to 98 %:

```text
load: 17.26 s from start to the first frame drawn (before the build 2.31 s, build 14.47 s, first frame 0.48 s) | build: look 0.00 s, placements 0.01 s, types 2.02 s (meshes 1.02 s, cube arrays 1.00 s), ground 3.05 s, buildings 9.39 s (contacts 8.21 s: between pieces 6.11 s, on the ground 2.10 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 8.001 | p50 7.540 | p95 10.876 | max 88.567 (frame 2) | draw calls p95 3769 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.8 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 9.711 | p50 7.772 | p95 18.889 | max 40.781 (frame 1) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 18753 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.5 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 10.585 | p50 9.148 | p95 17.434 | max 110.421 (frame 967) | draw calls p95 3450 | falling parts at most 17 | piece rebuild us mean 2186 | max 8840 (324) | chunk rebuild us mean 2044 | max 7065 (381) | dig expected 762.2 cubes (60 a second over 12.70 s), removed 324 cubes of pieces and 381 cells of the ground | support pass us mean 177 | max 638 (278)
memory after the dig: static 540.9 MB, video 237.7 MB (textures 135.4 MB, buffers 91.0 MB)
burst: frame ms (1200 frames) mean 7.701 | p50 6.683 | p95 12.158 | max 88.853 (frame 26) | draw calls p95 3663 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 3279 | max 6840 (19) | support pass us mean 211 | max 299 (22)
memory after the burst: static 543.7 MB, video 244.8 MB (textures 135.4 MB, buffers 98.0 MB)
```

Run 3, 01:32:18, GPU 0 to 99 %:

```text
load: 15.10 s from start to the first frame drawn (before the build 1.79 s, build 12.88 s, first frame 0.44 s) | build: look 0.00 s, placements 0.01 s, types 1.58 s (meshes 0.79 s, cube arrays 0.79 s), ground 2.65 s, buildings 8.63 s (contacts 7.71 s: between pieces 5.74 s, on the ground 1.97 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.583 | p50 7.206 | p95 9.680 | max 76.375 (frame 3) | draw calls p95 3788 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.8 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.253 | p50 7.289 | p95 8.540 | max 29.317 (frame 1) | draw calls p95 3263 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13368 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.5 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.467 | p50 6.355 | p95 8.201 | max 13.219 (frame 1) | draw calls p95 3433 | falling parts at most 16 | piece rebuild us mean 1427 | max 3688 (233) | chunk rebuild us mean 1132 | max 2543 (232) | dig expected 465.6 cubes (60 a second over 7.76 s), removed 233 cubes of pieces and 232 cells of the ground | support pass us mean 145 | max 233 (203)
memory after the dig: static 540.0 MB, video 236.7 MB (textures 135.4 MB, buffers 90.0 MB)
burst: frame ms (1200 frames) mean 6.080 | p50 6.017 | p95 7.078 | max 17.241 (frame 1) | draw calls p95 3615 | falling parts at most 7 | piece rebuild us none | chunk rebuild us none | bursts us mean 2557 | max 4272 (15) | support pass us mean 193 | max 246 (16)
memory after the burst: static 541.9 MB, video 241.4 MB (textures 135.4 MB, buffers 94.7 MB)
```

No line in any run reports an error: no `ERROR`, `WARNING` or `SCRIPT
ERROR` line, no Jolt limit, no `Too many instances using shader instance
variables`.

### The load by part

In seconds, from the lines above. "Others" is the share of the machine's 20
threads that other processes used over the run's first 15 s, about its
build: `typeperf`'s total less the run's own Godot (set 2 and the
diagnostic runs only).

| Run | Load | Before the build | Build | Types | Ground | Buildings | Contacts | between | on the ground | Buildings less contacts | First frame | Others |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| set 1, 1 | 19.17 | 1.86 | 16.71 | 2.04 | 3.55 | 11.11 | 9.59 | 7.27 | 2.33 | 1.52 | 0.60 | not read |
| set 1, 2 | 15.60 | 1.64 | 13.50 | 1.48 | 2.71 | 9.29 | 8.17 | 6.10 | 2.07 | 1.12 | 0.46 | not read |
| set 1, 3 | 15.65 | 2.11 | 13.07 | 1.50 | 2.68 | 8.86 | 7.87 | 5.86 | 2.01 | 0.99 | 0.47 | not read |
| set 2, 1 | 23.25 | 3.82 | 18.83 | 2.30 | 4.20 | 12.30 | 10.47 | 7.99 | 2.48 | 1.83 | 0.60 | 82 % |
| set 2, 2 | 17.26 | 2.31 | 14.47 | 2.02 | 3.05 | 9.39 | 8.21 | 6.11 | 2.10 | 1.18 | 0.48 | 44 % |
| set 2, 3 | 15.10 | 1.79 | 12.88 | 1.58 | 2.65 | 8.63 | 7.71 | 5.74 | 1.97 | 0.92 | 0.44 | 26 % |
| diagnostic 1, 1 | 14.98 | 1.69 | 12.67 | 1.42 | 2.64 | 8.60 | 7.69 | 5.73 | 1.97 | 0.91 | 0.62 | 22 % |
| diagnostic 1, 2 | 15.15 | 1.71 | 12.82 | 1.41 | 2.70 | 8.69 | 7.75 | 5.76 | 1.99 | 0.94 | 0.62 | 28 % |
| diagnostic 1, 3 | 14.84 | 1.71 | 12.65 | 1.41 | 2.62 | 8.61 | 7.70 | 5.73 | 1.97 | 0.91 | 0.48 | 21 % |
| diagnostic 2 | 17.33 | 2.72 | 13.89 | 1.66 | 2.64 | 9.57 | 8.40 | 6.29 | 2.11 | 1.17 | 0.72 | 40 % |

The look and the placements take 0.00 to 0.02 s in every run; the types'
meshes and cube arrays are each about half of the types. In every run the
parts add up to the build within 0.01 s.

What the parts show on a quiet run (diagnostic 1): the contacts are the
build's largest part, 7.7 s of 12.7 s, three quarters of them between
pieces (5.7 s) and a quarter on the ground (2.0 s); the ground is 2.6 s,
the types 1.4 s, the buildings less their contacts 0.9 s. Task 6's scratch
split, which made the same calls again on a city already built, gave
5.69 s between pieces and 0.49 s on the ground. The ground contacts take
four times as long when they are read as the city is built; why was not
looked into.

### Diagnostic runs

Two diagnostic runs were made, after the sets, with one change to the
bench, not committed: before and after `build()` it timed a fixed amount
of GDScript work (400000 square roots and dictionary writes, then as many
reads), the "CPU probe", and printed its two times. A third script read,
every 2 s from 01:34 to 01:51, the CPU time of every process and logged
those over 2 % of the machine's threads.

- **Diagnostic 1**, three runs, 01:42:09 to 01:44:46, 9 min after set 2
  ended. Each waited, as the sets did, and also until the machine's CPU was
  under 35 % busy over 5 s.
- **Diagnostic 2**, one run, 01:49:05, meant to run on a busy machine: it
  started when the machine was over 55 % busy over 5 s (70 %, by a `node`
  process of another session). That process stopped at 01:49:07, before the
  build began (about 01:49:07.7, 2.72 s after the start), and another ran
  from 01:49:27 to 01:49:37, after the build ended (about 01:49:21.6). So
  neither ran during the build or during the probe after it; the probe
  before it ran as the first one stopped (other processes 78 and 59 % at
  01:49:07 and 01:49:08). Over the build other processes took 24 to 52 % of
  the threads, over 41 % in two seconds of it; no process but the run's own Godot used over 9 % of them
  (Defender 2 to 8 %); from 01:49:17 the disk read 12 to 38 MB a second for
  a process other than the run's Godot. It is not a contended run.

```text
diagnostic 1, run 1: cpu probe (diagnostic): before the build 166.6 ms, after it 159.4 ms
diagnostic 1, run 2: cpu probe (diagnostic): before the build 165.2 ms, after it 164.4 ms
diagnostic 1, run 3: cpu probe (diagnostic): before the build 163.4 ms, after it 164.9 ms
diagnostic 2: cpu probe (diagnostic): before the build 195.8 ms, after it 216.5 ms
```

The full lines of diagnostic 1. Run 1:

```text
load: 14.98 s from start to the first frame drawn (before the build 1.69 s, build 12.67 s, first frame 0.62 s) | build: look 0.00 s, placements 0.01 s, types 1.42 s (meshes 0.70 s, cube arrays 0.72 s), ground 2.64 s, buildings 8.60 s (contacts 7.69 s: between pieces 5.73 s, on the ground 1.97 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.491 | p50 7.228 | p95 9.633 | max 71.662 (frame 2) | draw calls p95 3819 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.9 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.214 | p50 7.057 | p95 8.556 | max 29.367 (frame 1) | draw calls p95 3261 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13202 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.6 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.302 | p50 6.107 | p95 8.166 | max 13.245 (frame 1) | draw calls p95 3428 | falling parts at most 16 | piece rebuild us mean 1444 | max 3718 (227) | chunk rebuild us mean 1140 | max 2772 (226) | dig expected 453.8 cubes (60 a second over 7.56 s), removed 227 cubes of pieces and 226 cells of the ground | support pass us mean 142 | max 253 (197)
memory after the dig: static 539.9 MB, video 236.4 MB (textures 135.4 MB, buffers 89.7 MB)
burst: frame ms (1200 frames) mean 6.024 | p50 5.852 | p95 6.786 | max 16.868 (frame 1) | draw calls p95 3620 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2512 | max 4378 (15) | support pass us mean 193 | max 254 (16)
memory after the burst: static 541.8 MB, video 241.3 MB (textures 135.4 MB, buffers 94.6 MB)
```

Run 2:

```text
load: 15.15 s from start to the first frame drawn (before the build 1.71 s, build 12.82 s, first frame 0.62 s) | build: look 0.01 s, placements 0.01 s, types 1.41 s (meshes 0.70 s, cube arrays 0.71 s), ground 2.70 s, buildings 8.69 s (contacts 7.75 s: between pieces 5.76 s, on the ground 1.99 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.515 | p50 7.243 | p95 9.600 | max 85.382 (frame 2) | draw calls p95 3806 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.9 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.227 | p50 7.108 | p95 8.663 | max 27.539 (frame 1) | draw calls p95 3265 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13382 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.5 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.327 | p50 6.315 | p95 7.642 | max 12.582 (frame 1) | draw calls p95 3432 | falling parts at most 16 | piece rebuild us mean 1432 | max 3757 (228) | chunk rebuild us mean 1131 | max 3174 (227) | dig expected 455.6 cubes (60 a second over 7.59 s), removed 228 cubes of pieces and 227 cells of the ground | support pass us mean 144 | max 279 (198)
memory after the dig: static 539.9 MB, video 236.6 MB (textures 135.4 MB, buffers 89.9 MB)
burst: frame ms (1200 frames) mean 6.027 | p50 5.779 | p95 7.008 | max 17.109 (frame 1) | draw calls p95 3613 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2667 | max 6734 (15) | support pass us mean 203 | max 294 (16)
memory after the burst: static 541.9 MB, video 241.3 MB (textures 135.4 MB, buffers 94.6 MB)
```

Run 3:

```text
load: 14.84 s from start to the first frame drawn (before the build 1.71 s, build 12.65 s, first frame 0.48 s) | build: look 0.00 s, placements 0.01 s, types 1.41 s (meshes 0.70 s, cube arrays 0.71 s), ground 2.62 s, buildings 8.61 s (contacts 7.70 s: between pieces 5.73 s, on the ground 1.97 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 7.423 | p50 7.272 | p95 9.643 | max 31.004 (frame 1) | draw calls p95 3852 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.9 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 7.197 | p50 7.216 | p95 8.417 | max 29.390 (frame 1) | draw calls p95 3263 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12908 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.6 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.336 | p50 6.091 | p95 8.360 | max 14.966 (frame 1) | draw calls p95 3432 | falling parts at most 16 | piece rebuild us mean 1465 | max 4147 (228) | chunk rebuild us mean 1148 | max 2872 (228) | dig expected 456.2 cubes (60 a second over 7.60 s), removed 228 cubes of pieces and 228 cells of the ground | support pass us mean 146 | max 285 (198)
memory after the dig: static 539.9 MB, video 236.4 MB (textures 135.4 MB, buffers 89.7 MB)
burst: frame ms (1200 frames) mean 6.002 | p50 5.968 | p95 6.721 | max 17.403 (frame 1) | draw calls p95 3611 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2497 | max 4143 (15) | support pass us mean 201 | max 300 (16)
memory after the burst: static 541.9 MB, video 241.3 MB (textures 135.4 MB, buffers 94.6 MB)
```

Diagnostic 2:

```text
load: 17.33 s from start to the first frame drawn (before the build 2.72 s, build 13.89 s, first frame 0.72 s) | build: look 0.01 s, placements 0.01 s, types 1.66 s (meshes 0.84 s, cube arrays 0.82 s), ground 2.64 s, buildings 9.57 s (contacts 8.40 s: between pieces 6.29 s, on the ground 2.11 s)
city: 7536 pieces, 619016 cubes, 3969 chunks
drive: frame ms (1200 frames) mean 8.132 | p50 7.681 | p95 11.445 | max 97.451 (frame 2) | draw calls p95 3793 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none
memory after the drive: static 531.9 MB, video 220.0 MB (textures 135.4 MB, buffers 73.3 MB)
collapse: frame ms (1200 frames) mean 8.015 | p50 7.578 | p95 12.611 | max 38.903 (frame 1) | draw calls p95 3263 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 21110 (240 cubes of 8 pieces, in one batch)
memory after the collapse: static 532.5 MB, video 221.7 MB (textures 135.4 MB, buffers 75.0 MB)
dig: frame ms (1200 frames) mean 6.516 | p50 6.376 | p95 8.802 | max 16.294 (frame 1) | draw calls p95 3428 | falling parts at most 16 | piece rebuild us mean 1527 | max 5741 (235) | chunk rebuild us mean 1192 | max 2704 (234) | dig expected 469.1 cubes (60 a second over 7.82 s), removed 235 cubes of pieces and 234 cells of the ground | support pass us mean 152 | max 368 (205)
memory after the dig: static 540.0 MB, video 236.5 MB (textures 135.4 MB, buffers 89.8 MB)
burst: frame ms (1200 frames) mean 6.061 | p50 5.837 | p95 6.916 | max 17.213 (frame 1) | draw calls p95 3614 | falling parts at most 7 | piece rebuild us none | chunk rebuild us none | bursts us mean 2488 | max 4324 (15) | support pass us mean 193 | max 227 (16)
memory after the burst: static 542.0 MB, video 241.4 MB (textures 135.4 MB, buffers 94.7 MB)
```

From 01:34 to 01:51 the logging script saw, from other sessions: `node`
processes (each a new process id) using 45 to 59 % of the machine's threads
for 6 to 16 s at a time, at 01:39:05, 01:39:36, 01:41:22, 01:41:46,
01:48:52 and 01:49:27; Blender jobs at 01:38:55 and 01:41:11; Defender at 2
to 9 %. With nothing of those running the machine was 20 to 40 % busy.

### Why a first run is slower

**No part grows alone: every part of a slow build grows, by 14 to 99 %,
and so do the frames after it.** Set 2's run 1 against its run 3:
the types +46 %, the ground +58 %, the buildings +43 %, their contacts
+36 % (between pieces +39 %, on the ground +26 %), the buildings less their
contacts +99 % (0.92 s to 1.83 s), before the build +113 %,
the first frame +36 %, the build +46 %. Set 1's run 1 against the mean of its
runs 2 and 3: the types +37 %, the ground +32 %, the buildings +22 %, their
contacts +20 % (between pieces +22 %, on the ground +14 %), the buildings less
their contacts +44 %, the build +26 %; before the build is within the other
two runs'. In set 2's run 1 the phases ran slower too, from the first frame to
the last: every phase's p95 passed 16.7 ms, the drive's (16.928 ms), the
collapse's (18.440), the dig's (23.057) and the burst's (19.623), against
8.201 to 9.680 ms in its run 3.

**It is outside the game, and the CPU the build gets: correlated with
other processes' share of it, not proven.** In set 2 and diagnostic 1 the
build follows the share of the machine's threads other processes used:
18.83 s with 82 %, 14.47 s with 44 %, 12.65 to 12.88 s with 21 to 28 %
(set 1's runs were not read; just before its run 1 a `node` process of
another session took 54 % of the threads). Diagnostic 2's build fits that
order: 13.89 s with 40 %, the top of the band of the machine with no other
session's job running (20 to 40 %, above). Its CPU probe does not fit it: the
same fixed work took 217 ms after the build (196 ms before it, as the `node`
process stopped), 30 to 36 % over the 159 to 167 ms on diagnostic 1's runs,
where its build took 9 % longer than theirs. Nothing in the logs (the
processes' CPU every 2 s, `typeperf` every second) explains it: **diagnostic
2's probe is unexplained.** The CPU's clock was not lower on the slow runs
(`typeperf`'s processor performance, over the build, 115 to 123 % in every run read, the highest on set 2's run 1), but
that counter is the mean over every core.

**Another mechanism outside the game is not excluded: Windows putting the
bench's main thread on a slow core.** The i7-12700K has 8 performance
cores, with two threads each, and 4 efficiency cores (E-cores), and the
power plan is Balanced. Windows chooses the core a thread runs on, and the
build runs on one main thread. A main thread on an E-core, or sharing a
performance core with a busy thread, would run every part slower. These runs
are consistent with that, though their parts did not all grow by the same
share (above). No counter here tells which core the
main thread ran on, so neither this nor contention is shown to be the
cause; they may also act together, a busy machine leaving the bench the
slower cores.

**It is not the disk, nor the OS's file cache, nor the driver.** The run's
own Godot read 8 to 11 MB of files in every run, slow or not (`typeperf`,
set 2 and the diagnostic runs), and it reads them before the build (the
piece types and their cube models are preloaded with `DistrictBuildings`). The part that reads the GPU (the cube arrays) grows
as the parts that do not touch it do: in set 2 by 46 %, against the contacts'
36 % and the ground's 58 %; in set 1 by 39 %, against 20 % and 32 %. Set 1's
slow run was not slower before the build.

**It is not a first run as such.** Diagnostic 1's run 1, the first after 9
minutes in which no Godot of these benches ran, on a quiet machine, built
in 12.67 s, each part of its build within 3 % of the next two runs'. Set
2's run 2 was slower than its run 3 as well, with 44 % of the threads
taken. In set 2 the machine was busiest as the set started and less so
after; in diagnostic 1 it was quiet throughout; diagnostic 2, not a first
run of a set, was slower than diagnostic 1's runs, on a busier machine (40 %
against 21 to 28 %).
The scripts that ran these sets, and Task 6's, wait until other Godot and
Blender processes end, and none waits on the CPU; whether another
session's work tends to follow its Godot or Blender job was not shown.

**Not a defect of the build.** Nothing in `building.gd` or `piece_type.gd`
is done twice or made at the wrong time: no part grows alone, the same
work is slower as a whole, and a quiet first run is not slower. No fix was made, and no part of the build was
changed to be faster.

What this means for the gate (D9), which counts the first run of a set as
it comes: on a quiet machine the load is 14.8 to 15.2 s, 4.8 s inside the
20 s target; with most of the machine's threads taken by other processes
it was 23.25 s, and every phase's p95 passed 16.7 ms too. The targets
are not changed. The CPU share other processes use beside each gate run
is worth recording with it, as these runs do; it would not tell a run
slowed by the core Windows gave it, as diagnostic 2 may have been.

## Plan 1c: the lead grows to 104 m

Date: 2026-12-30, same machine and engine as above. Plan 1c, Tasks 3 and 4.
Every run here is headless, so it shows distances and the field's work, not
the drawing.

**The step: `StandInField.LEAD` from 52 m to 104 m, by D3's rule.** In Task 3
a throwaway script put a stand-in on every lot of the 1000 m city, made real
those within the radius and the lead of the drive's start, and moved the
bench's camera round its loop at 38.9 m/s in steps of 1/60 s. The radius was
325.5 m. One run for each lead:

| `LEAD` | Frames with a stand-in within the radius | Nearest stand-in |
| --- | --- | --- |
| 52 m | 570 of 2399 | 280.0 m |
| 104 m | 0 of 2399 | 384.5 m |

`REAL_BUDGET_MS` stays at 3.0.

**The bench checks the rule itself.** The drive notes where the camera is in
each frame and the frame each building becomes real in, and finds the
distances after its last frame (`ScaleBench.breaks_of`), so the distances cost
the frames nothing. The two notes do cost: about 0.1 us a frame for the
camera's place, in the frame's time, and 0.2 to 0.3 us for each building made
real, in the field's work (measured headless in the task's review). Its line
gives the frames that broke the rule and the nearest distance; above 0 frames the bench also
reports an error.

**The bench's drive at 104 m** (Task 4's code, 1200 frames, from a throwaway
script, as the scene waits for a drawn frame, which a headless run never has).
"Others" is the share of the machine's threads other processes used over the
drive, one sample a second:

| Run | Others, mean and highest | Frames within the radius | Nearest | Field's work per frame, mean, p95 and slowest |
| --- | --- | --- | --- | --- |
| 1 | 86.9 %, 133.6 % | 0 | 414.1 m | 2.7, 9.3 and 29.6 ms |
| 2 | 26.3 %, 32.7 % | 0 | 420.9 m | 1.7, 6.6 and 17.9 ms |
| 3 | 22.2 %, 26.3 % | 0 | 421.3 m | 1.6, 6.5 and 18.3 ms |

A share over 100 % is the counter's own: it sums processes sampled at
slightly different moments. Runs 2 and 3 ran on a scratch copy of the game
with timers in `Building.add_piece`, which are not in the repository.

```text
run 1: drive: frame ms (1200 frames) mean 7.007 | p50 6.896 | p95 9.690 | max 30.334 (frame 852) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 176 (0 made real) | real 237 | made real 80 | field us mean 2748 | p95 9255 | max 29619 | stand-in within 325.5 m in 0 frames, nearest 414.1 m
run 2: drive: frame ms (1200 frames) mean 6.934 | p50 6.901 | p95 7.129 | max 18.207 (frame 106) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 193 (0 made real) | real 236 | made real 79 | field us mean 1650 | p95 6553 | max 17920 | stand-in within 325.5 m in 0 frames, nearest 420.9 m
run 3: drive: frame ms (1200 frames) mean 6.929 | p50 6.903 | p95 7.096 | max 18.556 (frame 862) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 195 (0 made real) | real 236 | made real 79 | field us mean 1607 | p95 6529 | max 18259 | stand-in within 325.5 m in 0 frames, nearest 421.3 m
```

**These drives cover one side of the loop, and not all of it:** 1200 frames of
6.9 to 7.0 ms at 38.9 m/s are 323 to 327 m of the first side's 468 m, with no
corner. The budget is also spent once a frame, so at this frame rate the field
gets about 2.4 times the work for each metre that it gets at 60 frames a
second. Task 3's run above, 2399 frames of 1/60 s, some 1555 m of the loop's
1872 m, is the stronger support for 104 m. "Plan 1c: the gate on stand-ins"
below has a run once round the whole loop on the final code.

**One frame of 736 ms is not explained.** Run 1 went on to the other phases,
and frame 15 of its collapse took 735.763 ms, while other processes used 73 to
107 % of the threads:

```text
run 1: collapse: frame ms (1200 frames) mean 11.339 | p50 6.893 | p95 11.042 | max 735.763 (frame 15) | draw calls p95 0 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 24519 (240 cubes of 8 pieces, in one batch) | jump us 2955711 (78 made real) | real 316 | made real 1 | field us mean 150 | p95 248 | max 10326
```

Runs 2 and 3, on a quieter machine, had no such frame: their slowest collapse
frames were 16.862 and 15.762 ms, both frame 1. In the one CPU sample of about
that moment the run's own Godot used 0 % of the threads, against 2.2 to 4.9 %
in the samples round it: consistent with a process held up from outside, but
one sample does not show it. The cause was not found.

**A single `add_piece` can pass the budget several times over**, which the
budget cannot prevent, as it only stops the next piece from beginning. In run
3 the water tower's roof (`water_tower_roof`, 272 cubes) took 13.3 to 17.9 ms
each of the 14 times the drive built one, of which 11.8 to 15.9 ms were its
contacts with the piece under it. Whether this keeps a rendered drive under
16.7 ms is for Task 5's runs.

## Plan 1c: contacts skip faces that only touch

Date: 2026-12-30, same machine and engine as above. Plan 1c, Task 4a (D5a).
Every run here is headless.

**The change, in `CubeContacts`.** `between` passes over two faces whose boxes
in plan view overlap by less than half of `SupportGraph.EPSILON` on either
axis (`TOUCH`, 0.005 m), before it works out their contact. `_width` gives 0,
not `INF`, for an overlap that is a point.

**The fault it fixes.** Two floor slabs, one on the other over the origin and
both turned 45 degrees: before, cube (0, 0, 6) of the upper one rested on
(1, 0, 7) of the lower, as well as on (0, 0, 6), over a contact whose three
corners are all at (-4.24264, 2.12132). At 45 degrees 2 contacts of 402 were
such points, at 0.4 rad (22.9 degrees) 3 of 403; now each slab has 400, one
for each cube. The same slabs over (100, 100) and (300, 300) showed none: it
depends on rounding.

**The contacts are otherwise the same, in the same order.** Each pair of
pieces that touch, both ways, against a copy of the old loop:

| Layout | Contacts before | Gone |
| --- | --- | --- |
| The kit's layouts and the bench's tower, as laid | 2736 | 0 |
| The same, turned whole by 45 degrees | 2736 | 0 |
| The same, turned whole by 0.4 rad | 2737 | 1 |
| The bench's full city, all 361 buildings made real | 90364 | 0 |
| The district's buildings | 1280 | 0 |

The one that went is the water tower's, cube (5, 0, 12) of `Roof` on
(6, 9, 13) of `Tank`; the corners of what it had were within 1e-6 m of each
other. In the city and the district the smallest contact left is 0.559 m
across. All but the city's are checks of `tests/test_cubes_support.gd`; the
city's was a throwaway script. No recorded support or collapse of the district
changed.

**The drive, before and after** (1200 frames, from a throwaway script, as in
the section above), the old and the new code one after the other, on scratch
copies of the game that differ only in `cube_contacts.gd` and both have timers
in `Building.add_piece`, which are not in the repository. Each run began when
the other processes had used under 30 % of the threads, the mean of 15
samples one second apart; none had to wait more than 31 s. "Others" is that
share over the whole run, one sample a second; no sample passed 100 %.

| Run | Code | Others, before the run | Others over the run: mean, median, highest | Field's work: mean, p95, slowest | Frames over 3 / 8 / 16.7 ms |
| --- | --- | --- | --- | --- | --- |
| 1 | before | 26.8 % | 20.2, 21.8, 39.3 % | 1.5, 6.3, 17.7 ms | 345 / 16 / 3 |
| 3 | before | 17.3 % | 14.2, 11.6, 34.6 % | 1.5, 6.4, 24.8 ms | 351 / 20 / 5 |
| 5 | before | 22.3 % | 24.2, 25.8, 33.1 % | 1.8, 7.1, 22.4 ms | 389 / 32 / 11 |
| 2 | after | 27.8 % | 21.7, 22.1, 31.4 % | 1.2, 4.8, 14.6 ms | 299 / 13 / 0 |
| 4 | after | 17.6 % | 20.4, 20.8, 28.2 % | 1.2, 4.9, 12.4 ms | 306 / 14 / 0 |
| 6 | after | 19.8 % | 25.3, 20.1, 64.7 % | 1.1, 4.6, 11.2 ms | 285 / 13 / 0 |

The slowest `add_piece` of the drive, by type, median and slowest of each run
in ms, for the types that passed 3 ms before:

| Type | Before: runs 1, 3, 5 | After: runs 2, 4, 6 |
| --- | --- | --- |
| `water_tower_roof` | 13.6 and 14.8; 13.5 and 21.9; 15.3 and 22.1 | 6.8 and 12.1; 7.5 and 9.9; 6.9 and 8.4 |
| `floor_slab` | 4.3 and 6.6; 4.4 and 6.9; 4.5 and 9.1 | 2.9 and 7.1; 2.9 and 6.8; 2.7 and 5.1 |
| `corrugated_roof` | 3.4 and 5.2; 3.6 and 7.6; 4.1 and 8.2 | 2.3 and 4.5; 2.3 and 4.8; 2.1 and 3.2 |

After the change `stairs` passed 3 ms once, 4.3 ms in run 2, against a median
of 0.9 ms.

The timers' lines behind the table, in microseconds: for `water_tower_roof`
each of the 14 the drive built, in order, as the whole `add_piece`/its
contacts between pieces/its contacts on the ground; for the others how many
the drive built, their median and their slowest. A median here, and in the
table, is the upper of the two middle values when there are two.

```text
run 1, before: water_tower_roof: 14239/12379/1491, 13648/12124/1205, 13365/11726/1356, 13567/11948/1295, 13443/11877/1219, 14112/12571/1213, 13199/11622/1258, 13719/12206/1216, 13096/11482/1302, 13412/11737/1381, 12775/11340/1182, 13151/11642/1230, 13646/11882/1469, 14833/12242/1944
run 1, before: floor_slab 71, median 4312, slowest 6572 | corrugated_roof 125, median 3376, slowest 5196 | stairs 21, median 897, slowest 1351
run 3, before: water_tower_roof: 13279/11787/1233, 13177/11634/1214, 13107/11516/1286, 14467/12881/1222, 13181/11721/1170, 21905/20230/1261, 13487/12051/1144, 15555/13841/1345, 13587/11940/1290, 13376/11861/1242, 15429/13829/1330, 20258/18600/1252, 13375/11751/1289, 13017/11409/1314
run 3, before: floor_slab 71, median 4362, slowest 6945 | corrugated_roof 125, median 3612, slowest 7594 | stairs 21, median 893, slowest 1436
run 5, before: water_tower_roof: 13956/12419/1239, 13511/11906/1317, 15207/13610/1285, 13473/11604/1315, 22105/19668/1950, 14618/13109/1222, 20293/17302/2436, 14493/12862/1283, 17641/14995/2091, 18413/15964/2059, 13721/11960/1467, 17771/15193/2109, 20167/17471/2131, 15251/13529/1335
run 5, before: floor_slab 72, median 4505, slowest 9102 | corrugated_roof 125, median 4054, slowest 8187 | stairs 21, median 960, slowest 2072
run 2, after: water_tower_roof: 12085/8571/2842, 7252/5712/1237, 7551/5834/1432, 6778/5285/1210, 6492/4987/1216, 6741/5230/1203, 6817/5345/1219, 11978/9160/2330, 6933/5317/1290, 6812/5210/1248, 6796/5112/1335, 6650/5017/1249, 6487/4992/1219, 6501/4998/1227
run 2, after: floor_slab 71, median 2858, slowest 7078 | corrugated_roof 125, median 2256, slowest 4513 | stairs 21, median 918, slowest 4324
run 4, after: water_tower_roof: 9917/8389/1222, 6720/5181/1258, 7476/5577/1405, 8847/7356/1224, 6669/5188/1214, 6498/5014/1227, 6764/5141/1265, 7539/5367/1617, 7158/5498/1315, 8069/6281/1415, 6633/5075/1308, 8626/6171/1961, 6715/5236/1212, 8034/6429/1275
run 4, after: floor_slab 71, median 2875, slowest 6773 | corrugated_roof 125, median 2287, slowest 4838 | stairs 21, median 918, slowest 1890
run 6, after: water_tower_roof: 7005/5304/1381, 6835/5342/1233, 6879/5294/1261, 6564/4982/1295, 6876/5160/1353, 6370/4864/1232, 6728/5016/1294, 7169/5598/1197, 6418/4969/1186, 6576/5078/1218, 7228/5548/1244, 7102/5455/1332, 8403/5271/2586, 6530/4957/1300
run 6, after: floor_slab 71, median 2726, slowest 5078 | corrugated_roof 125, median 2112, slowest 3219 | stairs 21, median 815, slowest 1073
```

The load's contacts, read for the buildings made real before the first frame:

| | Before: runs 1, 3, 5 | After: runs 2, 4, 6 |
| --- | --- | --- |
| Between pieces | 2.39, 2.59, 2.85 s | 1.78, 1.57, 2.01 s |
| On the ground | 0.50, 0.51, 0.56 s | 0.55, 0.53, 0.65 s |
| Together | 2.90, 3.10, 3.40 s | 2.33, 2.10, 2.66 s |

**One `add_piece` still passes 8 ms, on a quiet machine**: `water_tower_roof`,
in 2, 5 and 1 of the 14 the drive built in runs 2, 4 and 6, against all 14 in
each run before. Its median is under 8 ms and no field frame passes 16.7 ms.
The medians of its parts are still 5.3 to 5.5 ms for its contacts with the tank
under it and 1.2 to 1.3 ms for the ground's. A throwaway script on one water
tower split the first: about two thirds is the roof on the tank, the largest part of it (two
fifths) the 156 contacts that are real, and one third the tank on the roof,
which has none.

```text
run 1, before: load: 6.79 s from start to the first frame drawn (before the build 0.52 s, build 6.23 s, first frame 0.04 s) | build: look 0.00 s, placements 0.01 s, types 0.18 s (meshes 0.05 s, cube arrays 0.13 s), ground 2.55 s, stand-ins 0.06 s, buildings 3.43 s (contacts 2.90 s: between pieces 2.39 s, on the ground 0.50 s)
run 1, before: drive: frame ms (1200 frames) mean 6.924 | p50 6.904 | p95 7.062 | max 17.987 (frame 1055) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 161 (0 made real) | real 236 | made real 79 | field us mean 1473 | p95 6339 | max 17707 | stand-in within 325.5 m in 0 frames, nearest 422.7 m
run 2, after: load: 6.94 s from start to the first frame drawn (before the build 0.55 s, build 6.35 s, first frame 0.04 s) | build: look 0.00 s, placements 0.01 s, types 0.20 s (meshes 0.06 s, cube arrays 0.14 s), ground 3.13 s, stand-ins 0.07 s, buildings 2.94 s (contacts 2.33 s: between pieces 1.78 s, on the ground 0.55 s)
run 2, after: drive: frame ms (1200 frames) mean 6.890 | p50 6.899 | p95 7.058 | max 14.893 (frame 688) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 260 (0 made real) | real 236 | made real 79 | field us mean 1189 | p95 4759 | max 14550 | stand-in within 325.5 m in 0 frames, nearest 423.3 m
run 3, before: load: 7.38 s from start to the first frame drawn (before the build 0.55 s, build 6.78 s, first frame 0.04 s) | build: look 0.00 s, placements 0.01 s, types 0.18 s (meshes 0.05 s, cube arrays 0.13 s), ground 2.86 s, stand-ins 0.06 s, buildings 3.66 s (contacts 3.10 s: between pieces 2.59 s, on the ground 0.51 s)
run 3, before: drive: frame ms (1200 frames) mean 6.935 | p50 6.903 | p95 7.069 | max 25.165 (frame 618) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 161 (0 made real) | real 237 | made real 80 | field us mean 1519 | p95 6445 | max 24848 | stand-in within 325.5 m in 0 frames, nearest 422.2 m
run 4, after: load: 6.37 s from start to the first frame drawn (before the build 0.51 s, build 5.83 s, first frame 0.03 s) | build: look 0.00 s, placements 0.02 s, types 0.18 s (meshes 0.05 s, cube arrays 0.13 s), ground 2.93 s, stand-ins 0.06 s, buildings 2.64 s (contacts 2.10 s: between pieces 1.57 s, on the ground 0.53 s)
run 4, after: drive: frame ms (1200 frames) mean 6.889 | p50 6.896 | p95 7.100 | max 12.497 (frame 38) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 193 (0 made real) | real 236 | made real 79 | field us mean 1219 | p95 4930 | max 12406 | stand-in within 325.5 m in 0 frames, nearest 423.0 m
run 5, before: load: 8.05 s from start to the first frame drawn (before the build 0.59 s, build 7.41 s, first frame 0.05 s) | build: look 0.00 s, placements 0.01 s, types 0.23 s (meshes 0.07 s, cube arrays 0.16 s), ground 3.07 s, stand-ins 0.07 s, buildings 4.03 s (contacts 3.40 s: between pieces 2.85 s, on the ground 0.56 s)
run 5, before: drive: frame ms (1200 frames) mean 6.948 | p50 6.895 | p95 7.279 | max 22.696 (frame 568) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 396 (0 made real) | real 237 | made real 80 | field us mean 1791 | p95 7105 | max 22438 | stand-in within 325.5 m in 0 frames, nearest 422.4 m
run 6, after: load: 6.87 s from start to the first frame drawn (before the build 0.51 s, build 6.32 s, first frame 0.04 s) | build: look 0.00 s, placements 0.01 s, types 0.18 s (meshes 0.05 s, cube arrays 0.12 s), ground 2.57 s, stand-ins 0.07 s, buildings 3.49 s (contacts 2.66 s: between pieces 2.01 s, on the ground 0.65 s)
run 6, after: drive: frame ms (1200 frames) mean 6.889 | p50 6.896 | p95 7.066 | max 11.440 (frame 867) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 203 (0 made real) | real 236 | made real 79 | field us mean 1096 | p95 4589 | max 11242 | stand-in within 325.5 m in 0 frames, nearest 424.3 m
```

## Plan 1c: the gate on stand-ins

Date: 2026-12-30 and 2026-12-31, same machine and engine as above. Plan 1c,
Task 5.

**The outcome: the gate holds on a last set the owner allowed, not by the
plan's own rule, by which it had already failed.** In the cold run and in each of the three
counted runs after it, on `0a2c1aa`, every phase's p95 is under 16.7 ms, the
highest 10.102 ms (the drive, `third1`); every load is under 20 s, the longest
the cold run's 9.55 s; no line reports an error; and no stand-in came within
the real radius in any frame.

**On a slow machine D3 is not met yet.** On the reference PC no stand-in comes
within the real radius. On the laptop one did, in every run: its frames are
longer, so the field has less time for each metre driven. Issue #206 corrects
that in a pull request of its own, to be merged right after this work, so that
the code measured here is the code that is merged.

**Why it had failed (D9a, Step 6).** Two sets made before that one on the same
build missed the frame time target, the highest p95 28.956 ms, and the plan
allows no other set on an unchanged build. The owner allowed both of the sets
made again, on 2026-12-31:

- the second, in ilan-gameplay-programmer's chat: "rifai le prove" (make the
  runs again);
- the last, in the producer's chat: "conferma esplicitamente la tua proposta
  per la #65: ultima serie a freddo senza sessioni Claude aperte, circa cinque
  minuti, poi se fallisce passare a una densita inferiore come proposto" (a
  last cold set with no Claude session open, and a lower density if it fails).

All three sets are in "The gate on the aligned build", next.

The rest of this section, from "How the runs were made" on, is all on
`c5d3c57`: the first set, of 2026-12-30, and the runs made round it. That set
held too: every p95 under 16.7 ms, the highest 15.894 ms (the drive,
`counted3`), every load under 20 s, the longest 9.90 s (`counted3`). It had no
cold run, and the build changed after it.

### The gate on the aligned build: the cold run and three sets

Date: 2026-12-31, same machine and engine. The gate's runs were made again
because the build changed: `65-stand-ins` took in `concept/scrap-arena` at
`16b466e`. In the scripts of the bench and the structures it differs from
`c5d3c57` by the limit on a falling part's rebound. Every run in the
tables below is on `0a2c1aa`, the tree clean after each, made by
`cubes-stage-2/gate_runs.ps1`. All ended with exit code 0, no log has an
`ERROR`, a `WARNING` or a `Too many instances` line, and no stand-in was within
the 325.5 m radius in any frame. p95 in ms, the others' share of the threads as
mean, median and highest.

**The set that settles it: the cold run, then three counted runs, no Claude
session open.** Every target is met.

| Run | Started | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 | Nearest stand-in (m) | Others, before | Others over the load | Others over the whole run |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `cold` | 11:05:00 | 9.55 | 9.718 | 8.596 | 6.527 | 6.377 | 423.7 | 7.6, 3.4, 21.6 % | 7.4, 8.2, 13.8 % | 5.6, 3.4, 19.1 % |
| `third1` | 11:05:59 | 8.00 | 10.102 | 8.574 | 6.841 | 6.375 | 423.6 | 7.3, 4.8, 19.2 % | 6.5, 4.2, 19.9 % | 6.6, 4.0, 20.1 % |
| `third2` | 11:06:56 | 7.90 | 9.677 | 8.621 | 7.031 | 6.407 | 423.2 | 5.5, 4.2, 13.2 % | 4.9, 1.8, 24.2 % | 5.7, 1.8, 24.2 % |
| `third3` | 11:07:53 | 8.01 | 9.493 | 8.564 | 6.727 | 6.422 | 423.4 | 6.5, 5.4, 14.0 % | 7.8, 7.0, 22.9 % | 6.5, 4.4, 22.9 % |

- **The cold run is the first Godot run after the restart.** Windows had started
  at 11:00:23. The game's own logs hold no run between `second3` (10:27) and
  this one, and no Godot was among the processes listed before it. Two of
  the studio's own programs were running, both `node`, started at 11:02:41: a
  script that reads the staff's activity (1 to 2 % of the threads before each
  run) and a local server (0 %).
- **The order was changed on the owner's word** (the producer's chat,
  2026-12-31, quoted above): the
  plan asks for the restart only once a set has held, and none had.

**The two sets before it, on the same build, did not hold.** They were made
with studio sessions open. The first has one run over the target, the second
two:

| Run | Started | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 | Nearest stand-in (m) | Others, before | Others over the load | Others over the whole run |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `first1` | 10:12:23 | 9.74 | 11.681 | 9.166 | 9.248 | 9.307 | 420.9 | 19.7, 16.2, 37.2 % | 18.9, 15.6, 34.1 % | 22.3, 15.1, 144.5 % (1 counter error) |
| `first2` | 10:13:24 | 8.89 | **17.447** | 15.661 | **18.202** | **28.956** | 401.1 | 18.1, 16.2, 38.0 % | 15.1, 13.4, 30.0 % | 59.9, 47.3, 566.1 % (2 counter errors) |
| `first3` | 10:15:42 | 8.55 | 10.711 | 8.987 | 8.574 | 7.903 | 422.2 | 12.4, 10.2, 39.3 % | 14.7, 14.1, 24.5 % | 14.3, 12.4, 35.9 % |

| Run | Started | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 | Nearest stand-in (m) | Others, before | Others over the load | Others over the whole run |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `second1` | 10:24:47 | 8.74 | 13.971 | 9.370 | 7.164 | 8.648 | 418.2 | 17.8, 15.9, 43.7 % | 17.0, 18.2, 26.8 % | 16.1, 13.4, 46.0 % |
| `second2` | 10:25:52 | 9.18 | **16.815** | 14.413 | **21.050** | 13.778 | 403.6 | 14.7, 14.2, 33.3 % | 19.1, 18.6, 26.4 % | 34.2, 25.7, 82.4 % |
| `second3` | 10:27:25 | 11.62 | **19.496** | **19.293** | **22.015** | 13.706 | 405.9 | 23.7, 23.4, 43.1 % | 49.2, 52.5, 69.5 % | 58.4, 54.6, 246.4 % (1 counter error) |

- `first1` to `first3` began while other sessions showed as busy, against D9a's
  first condition: a mistake in how they were run. `second1` to `second3` were
  made on the owner's word ("rifai le prove", above), with every other session idle or waiting before
  each run.
- **Every frame over 90 ms was in a run that missed.** `first2`: 2596.191 ms in the
  dig (frame 1137) and 2322.765 ms in the burst (frame 56). `second2`:
  698.948 ms in the dig (frame 266), 208.618 ms in the collapse (frame 1157)
  and 95.189 ms in the burst (frame 96). `second3`: 117.362 ms in the collapse
  (frame 1179) and 114.003 ms in the dig (frame 1). No counters were logged in
  these runs, so their cause is not known. The longest frame of the four runs
  that settle the gate is 81.443 ms, the drive's second in `third1`.
- **Beside each run that missed, a studio session had ended a turn.** On this
  machine that starts a short Claude session (the `double-shot-latte` plugin),
  whose start syncs an index (the `episodic-memory` plugin) in a `node`
  process. By the times those sessions began: three during `first2`, one during
  `second2`, two during `second3`; none during the other three, nor during the
  four runs above. In `second3` the process was caught with its command line; in
  the other two the busiest process was a `node` whose command line was not
  kept. In these ten runs none goes the other way, but that is a
  correlation, not proof. On `c5d3c57`, `counted3` and `logged1` met every
  target with `node` processes taking most of the CPU; whether a session had
  ended a turn beside them was not checked. The last set also followed a
  restart, which ended other programs too, an orphaned `bash` of about one
  thread among them.
- The target holds on a quiet machine. It was missed only with much of the CPU
  taken by others. Looking at the sessions before a run does not keep them
  idle during it: a frame time set is best made with none open.

**The laptop's runs do not count for the gate**, on the owner's word (the
producer's chat, 2026-12-31: "si, il portatile e' troppo debole", yes, the
laptop is too weak): a Ryzen 7 4800H with a GTX 1650 Ti, six runs, three on
`0a2c1aa` and three on `fdc0909` (with the landing break of pull request #185),
load 14.28 to 15.53 s, no phase under 16.7 ms. In all six a stand-in did come
within the radius, as near as 261.3 m, and the bench logs an `ERROR` line for
it. That is a defect of its own, issue #206.

**What was not made again on this build:** the logged runs, the captures, the
switch pair, the district's run and the loop, all below, are on `c5d3c57`.

The runs in full:

`cold`:

```text
load: 9.55 s from start to the first frame drawn (before the build 2.85 s, build 6.40 s, first frame 0.30 s) | build: look 0.02 s, placements 0.01 s, types 1.13 s (meshes 0.55 s, cube arrays 0.57 s), ground 2.49 s, stand-ins 0.06 s, buildings 2.69 s (contacts 1.84 s: between pieces 1.37 s, on the ground 0.47 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 6.922 | p50 6.606 | p95 9.718 | max 67.739 (frame 2) | draw calls p95 3731 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 178 (0 made real) | real 236 | made real 79 | field us mean 1031 | p95 4318 | max 9181 | stand-in within 325.5 m in 0 frames, nearest 423.7 m
memory after the drive: static 493.9 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.087 | p50 7.017 | p95 8.596 | max 27.782 (frame 1) | draw calls p95 3288 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13223 (240 cubes of 8 pieces, in one batch) | jump us 1153606 (79 made real) | real 315 | made real 0 | field us mean 62 | p95 77 | max 131
memory after the collapse: static 530.8 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 5.882 | p50 5.821 | p95 6.527 | max 12.300 (frame 1) | draw calls p95 3370 | falling parts at most 22 | piece rebuild us mean 1236 | max 3231 (212) | chunk rebuild us mean 972 | max 2366 (211) | dig expected 423.5 cubes (60 a second over 7.06 s), removed 212 cubes of pieces and 211 cells of the ground | support pass us mean 131 | max 336 (185) | jump us 61 (0 made real) | real 315 | made real 0 | field us mean 54 | p95 70 | max 110
memory after the dig: static 537.8 MB, video 248.7 MB (textures 135.4 MB, buffers 93.6 MB)
burst: frame ms (1200 frames) mean 5.773 | p50 5.723 | p95 6.377 | max 14.601 (frame 1) | draw calls p95 3616 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2270 | max 4163 (14) | support pass us mean 174 | max 202 (15) | jump us 47289 (4 made real) | real 319 | made real 0 | field us mean 55 | p95 75 | max 160
memory after the burst: static 541.3 MB, video 253.0 MB (textures 135.4 MB, buffers 98.0 MB)
```

`third1`:

```text
load: 8.00 s from start to the first frame drawn (before the build 1.52 s, build 6.15 s, first frame 0.32 s) | build: look 0.00 s, placements 0.01 s, types 1.22 s (meshes 0.60 s, cube arrays 0.62 s), ground 2.43 s, stand-ins 0.06 s, buildings 2.43 s (contacts 1.81 s: between pieces 1.34 s, on the ground 0.47 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 6.921 | p50 6.596 | p95 10.102 | max 81.443 (frame 2) | draw calls p95 3738 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 172 (0 made real) | real 236 | made real 79 | field us mean 1053 | p95 4318 | max 9677 | stand-in within 325.5 m in 0 frames, nearest 423.6 m
memory after the drive: static 493.9 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.086 | p50 7.019 | p95 8.574 | max 24.199 (frame 1) | draw calls p95 3289 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 11668 (240 cubes of 8 pieces, in one batch) | jump us 1182468 (79 made real) | real 315 | made real 0 | field us mean 59 | p95 76 | max 295
memory after the collapse: static 530.8 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 5.921 | p50 5.813 | p95 6.841 | max 12.433 (frame 1) | draw calls p95 3367 | falling parts at most 22 | piece rebuild us mean 1256 | max 3249 (213) | chunk rebuild us mean 1011 | max 2431 (213) | dig expected 426.3 cubes (60 a second over 7.11 s), removed 213 cubes of pieces and 213 cells of the ground | support pass us mean 130 | max 223 (186) | jump us 57 (0 made real) | real 315 | made real 0 | field us mean 55 | p95 76 | max 123
memory after the dig: static 537.8 MB, video 248.6 MB (textures 135.4 MB, buffers 93.5 MB)
burst: frame ms (1200 frames) mean 5.774 | p50 5.724 | p95 6.375 | max 15.478 (frame 1) | draw calls p95 3615 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2254 | max 4059 (14) | support pass us mean 175 | max 208 (15) | jump us 47030 (4 made real) | real 319 | made real 0 | field us mean 56 | p95 72 | max 167
memory after the burst: static 541.4 MB, video 253.1 MB (textures 135.4 MB, buffers 98.1 MB)
```

`third2`:

```text
load: 7.90 s from start to the first frame drawn (before the build 1.47 s, build 6.12 s, first frame 0.32 s) | build: look 0.00 s, placements 0.01 s, types 1.14 s (meshes 0.56 s, cube arrays 0.59 s), ground 2.43 s, stand-ins 0.06 s, buildings 2.47 s (contacts 1.83 s: between pieces 1.36 s, on the ground 0.47 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 6.948 | p50 6.748 | p95 9.677 | max 71.596 (frame 2) | draw calls p95 3746 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 170 (0 made real) | real 237 | made real 80 | field us mean 1081 | p95 4300 | max 9647 | stand-in within 325.5 m in 0 frames, nearest 423.2 m
memory after the drive: static 494.4 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.095 | p50 7.011 | p95 8.621 | max 27.610 (frame 1) | draw calls p95 3273 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12011 (240 cubes of 8 pieces, in one batch) | jump us 1147065 (78 made real) | real 316 | made real 1 | field us mean 79 | p95 78 | max 5529
memory after the collapse: static 531.5 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 5.963 | p50 5.877 | p95 7.031 | max 12.588 (frame 1) | draw calls p95 3431 | falling parts at most 16 | piece rebuild us mean 1281 | max 3614 (215) | chunk rebuild us mean 1013 | max 2336 (214) | dig expected 429.4 cubes (60 a second over 7.16 s), removed 215 cubes of pieces and 214 cells of the ground | support pass us mean 133 | max 303 (187) | jump us 63 (0 made real) | real 316 | made real 0 | field us mean 60 | p95 73 | max 180
memory after the dig: static 538.5 MB, video 248.6 MB (textures 135.4 MB, buffers 93.5 MB)
burst: frame ms (1200 frames) mean 5.793 | p50 5.741 | p95 6.407 | max 14.772 (frame 1) | draw calls p95 3616 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2240 | max 3794 (14) | support pass us mean 174 | max 226 (15) | jump us 51820 (4 made real) | real 320 | made real 0 | field us mean 56 | p95 69 | max 132
memory after the burst: static 542.1 MB, video 253.1 MB (textures 135.4 MB, buffers 98.1 MB)
```

`third3`:

```text
load: 8.01 s from start to the first frame drawn (before the build 1.53 s, build 6.18 s, first frame 0.30 s) | build: look 0.00 s, placements 0.01 s, types 1.25 s (meshes 0.62 s, cube arrays 0.64 s), ground 2.43 s, stand-ins 0.06 s, buildings 2.43 s (contacts 1.81 s: between pieces 1.34 s, on the ground 0.47 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 6.855 | p50 6.750 | p95 9.493 | max 17.379 (frame 459) | draw calls p95 3813 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 130 (0 made real) | real 235 | made real 78 | field us mean 1035 | p95 4229 | max 9570 | stand-in within 325.5 m in 0 frames, nearest 423.4 m
memory after the drive: static 493.7 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.069 | p50 7.036 | p95 8.564 | max 22.867 (frame 1) | draw calls p95 3281 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12094 (240 cubes of 8 pieces, in one batch) | jump us 1163346 (80 made real) | real 315 | made real 0 | field us mean 56 | p95 75 | max 204
memory after the collapse: static 530.8 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 5.960 | p50 5.884 | p95 6.727 | max 11.294 (frame 1) | draw calls p95 3366 | falling parts at most 22 | piece rebuild us mean 1263 | max 3317 (215) | chunk rebuild us mean 1014 | max 2595 (214) | dig expected 429.1 cubes (60 a second over 7.15 s), removed 215 cubes of pieces and 214 cells of the ground | support pass us mean 131 | max 217 (187) | jump us 105 (0 made real) | real 315 | made real 0 | field us mean 57 | p95 80 | max 154
memory after the dig: static 537.9 MB, video 248.6 MB (textures 135.4 MB, buffers 93.5 MB)
burst: frame ms (1200 frames) mean 5.820 | p50 5.771 | p95 6.422 | max 15.955 (frame 1) | draw calls p95 3618 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2352 | max 4361 (14) | support pass us mean 186 | max 231 (15) | jump us 47171 (4 made real) | real 319 | made real 0 | field us mean 56 | p95 73 | max 111
memory after the burst: static 541.4 MB, video 253.1 MB (textures 135.4 MB, buffers 98.1 MB)
```

`first1`:

```text
load: 9.74 s from start to the first frame drawn (before the build 2.30 s, build 7.11 s, first frame 0.33 s) | build: look 0.01 s, placements 0.01 s, types 1.50 s (meshes 0.74 s, cube arrays 0.76 s), ground 2.67 s, stand-ins 0.06 s, buildings 2.85 s (contacts 2.07 s: between pieces 1.55 s, on the ground 0.52 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 7.109 | p50 6.734 | p95 11.681 | max 17.459 (frame 24) | draw calls p95 3793 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 178 (0 made real) | real 238 | made real 81 | field us mean 1187 | p95 4638 | max 10840 | stand-in within 325.5 m in 0 frames, nearest 420.9 m
memory after the drive: static 494.4 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.377 | p50 7.347 | p95 9.166 | max 26.560 (frame 1) | draw calls p95 3264 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12725 (240 cubes of 8 pieces, in one batch) | jump us 1251468 (78 made real) | real 316 | made real 0 | field us mean 75 | p95 108 | max 154
memory after the collapse: static 531.1 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 6.463 | p50 6.146 | p95 9.248 | max 12.879 (frame 437) | draw calls p95 3423 | falling parts at most 16 | piece rebuild us mean 1539 | max 4974 (233) | chunk rebuild us mean 1183 | max 2600 (232) | dig expected 465.3 cubes (60 a second over 7.76 s), removed 233 cubes of pieces and 232 cells of the ground | support pass us mean 154 | max 349 (203) | jump us 68 (0 made real) | real 316 | made real 0 | field us mean 71 | p95 96 | max 185
memory after the dig: static 538.4 MB, video 248.8 MB (textures 135.4 MB, buffers 93.8 MB)
burst: frame ms (1200 frames) mean 6.419 | p50 6.164 | p95 9.307 | max 16.749 (frame 1038) | draw calls p95 3613 | falling parts at most 7 | piece rebuild us none | chunk rebuild us none | bursts us mean 2559 | max 4029 (16) | support pass us mean 194 | max 275 (17) | jump us 50329 (4 made real) | real 320 | made real 0 | field us mean 71 | p95 102 | max 174
memory after the burst: static 542.7 MB, video 254.1 MB (textures 135.4 MB, buffers 99.1 MB)
```

`first2`:

```text
load: 8.89 s from start to the first frame drawn (before the build 1.62 s, build 6.90 s, first frame 0.38 s) | build: look 0.00 s, placements 0.01 s, types 1.40 s (meshes 0.71 s, cube arrays 0.70 s), ground 2.65 s, stand-ins 0.06 s, buildings 2.76 s (contacts 2.02 s: between pieces 1.51 s, on the ground 0.51 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 8.973 | p50 8.621 | p95 17.447 | max 28.867 (frame 360) | draw calls p95 3793 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 176 (0 made real) | real 243 | made real 86 | field us mean 1797 | p95 5807 | max 14441 | stand-in within 325.5 m in 0 frames, nearest 401.1 m
memory after the drive: static 496.4 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 9.484 | p50 8.888 | p95 15.661 | max 30.585 (frame 1) | draw calls p95 3271 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 16097 (240 cubes of 8 pieces, in one batch) | jump us 1393189 (75 made real) | real 318 | made real 0 | field us mean 107 | p95 174 | max 318
memory after the collapse: static 531.6 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 14.076 | p50 9.656 | p95 18.202 | max 2596.191 (frame 1137) | draw calls p95 3460 | falling parts at most 17 | piece rebuild us mean 2210 | max 8638 (324) | chunk rebuild us mean 2396 | max 8469 (506) | dig expected 1013.5 cubes (60 a second over 16.89 s), removed 324 cubes of pieces and 506 cells of the ground | support pass us mean 189 | max 596 (279) | jump us 114 (0 made real) | real 318 | made real 0 | field us mean 100 | p95 178 | max 367
memory after the dig: static 540.8 MB, video 250.2 MB (textures 135.4 MB, buffers 95.2 MB)
burst: frame ms (1200 frames) mean 29.890 | p50 8.567 | p95 28.956 | max 2322.765 (frame 56) | draw calls p95 3820 | falling parts at most 36 | piece rebuild us none | chunk rebuild us none | bursts us mean 4207 | max 11576 (62) | support pass us mean 228 | max 488 (72) | jump us 58052 (2 made real) | real 320 | made real 0 | field us mean 94 | p95 164 | max 422
memory after the burst: static 547.1 MB, video 272.1 MB (textures 135.4 MB, buffers 117.1 MB)
```

`first3`:

```text
load: 8.55 s from start to the first frame drawn (before the build 1.62 s, build 6.72 s, first frame 0.21 s) | build: look 0.00 s, placements 0.01 s, types 1.34 s (meshes 0.67 s, cube arrays 0.67 s), ground 2.58 s, stand-ins 0.06 s, buildings 2.73 s (contacts 2.00 s: between pieces 1.49 s, on the ground 0.51 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 7.099 | p50 6.689 | p95 10.711 | max 23.758 (frame 7) | draw calls p95 3788 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 168 (0 made real) | real 238 | made real 81 | field us mean 1184 | p95 4753 | max 12729 | stand-in within 325.5 m in 0 frames, nearest 422.2 m
memory after the drive: static 494.4 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.304 | p50 7.139 | p95 8.987 | max 23.290 (frame 1) | draw calls p95 3269 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12691 (240 cubes of 8 pieces, in one batch) | jump us 1243993 (78 made real) | real 316 | made real 0 | field us mean 70 | p95 96 | max 180
memory after the collapse: static 531.1 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 6.375 | p50 6.039 | p95 8.574 | max 15.609 (frame 319) | draw calls p95 3423 | falling parts at most 16 | piece rebuild us mean 1370 | max 4745 (229) | chunk rebuild us mean 1086 | max 2431 (229) | dig expected 459.0 cubes (60 a second over 7.65 s), removed 229 cubes of pieces and 229 cells of the ground | support pass us mean 137 | max 263 (199) | jump us 70 (0 made real) | real 316 | made real 0 | field us mean 65 | p95 93 | max 150
memory after the dig: static 538.3 MB, video 248.8 MB (textures 135.4 MB, buffers 93.8 MB)
burst: frame ms (1200 frames) mean 6.166 | p50 5.849 | p95 7.903 | max 15.583 (frame 1) | draw calls p95 3616 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2445 | max 3997 (15) | support pass us mean 192 | max 315 (16) | jump us 49313 (4 made real) | real 320 | made real 0 | field us mean 64 | p95 90 | max 244
memory after the burst: static 542.6 MB, video 253.7 MB (textures 135.4 MB, buffers 98.7 MB)
```

`second1`:

```text
load: 8.74 s from start to the first frame drawn (before the build 1.72 s, build 6.69 s, first frame 0.33 s) | build: look 0.00 s, placements 0.01 s, types 1.37 s (meshes 0.67 s, cube arrays 0.70 s), ground 2.61 s, stand-ins 0.06 s, buildings 2.64 s (contacts 1.93 s: between pieces 1.44 s, on the ground 0.49 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 7.322 | p50 6.572 | p95 13.971 | max 27.196 (frame 163) | draw calls p95 3788 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 344 (0 made real) | real 239 | made real 82 | field us mean 1262 | p95 4935 | max 12597 | stand-in within 325.5 m in 0 frames, nearest 418.2 m
memory after the drive: static 494.7 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.444 | p50 7.255 | p95 9.370 | max 25.003 (frame 1) | draw calls p95 3262 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12716 (240 cubes of 8 pieces, in one batch) | jump us 1237056 (78 made real) | real 317 | made real 0 | field us mean 74 | p95 116 | max 281
memory after the collapse: static 531.3 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 6.183 | p50 6.023 | p95 7.164 | max 13.376 (frame 135) | draw calls p95 3439 | falling parts at most 16 | piece rebuild us mean 1350 | max 3553 (223) | chunk rebuild us mean 1091 | max 2633 (222) | dig expected 445.2 cubes (60 a second over 7.42 s), removed 223 cubes of pieces and 222 cells of the ground | support pass us mean 138 | max 285 (194) | jump us 65 (0 made real) | real 317 | made real 0 | field us mean 64 | p95 86 | max 197
memory after the dig: static 538.6 MB, video 248.7 MB (textures 135.4 MB, buffers 93.7 MB)
burst: frame ms (1200 frames) mean 6.226 | p50 5.849 | p95 8.648 | max 21.734 (frame 922) | draw calls p95 3613 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2430 | max 5560 (15) | support pass us mean 186 | max 279 (16) | jump us 41174 (3 made real) | real 320 | made real 0 | field us mean 66 | p95 95 | max 241
memory after the burst: static 542.5 MB, video 253.7 MB (textures 135.4 MB, buffers 98.6 MB)
```

`second2`:

```text
load: 9.18 s from start to the first frame drawn (before the build 1.76 s, build 7.08 s, first frame 0.34 s) | build: look 0.01 s, placements 0.01 s, types 1.59 s (meshes 0.78 s, cube arrays 0.80 s), ground 2.59 s, stand-ins 0.07 s, buildings 2.81 s (contacts 2.03 s: between pieces 1.52 s, on the ground 0.52 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 7.642 | p50 6.455 | p95 16.815 | max 29.432 (frame 177) | draw calls p95 3757 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 130 (0 made real) | real 240 | made real 83 | field us mean 1392 | p95 5220 | max 12217 | stand-in within 325.5 m in 0 frames, nearest 403.6 m
memory after the drive: static 495.5 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 9.263 | p50 7.886 | p95 14.413 | max 208.618 (frame 1157) | draw calls p95 3274 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 18361 (240 cubes of 8 pieces, in one batch) | jump us 1298493 (77 made real) | real 317 | made real 0 | field us mean 99 | p95 179 | max 437
memory after the collapse: static 531.7 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 13.635 | p50 9.661 | p95 21.050 | max 698.948 (frame 266) | draw calls p95 3554 | falling parts at most 17 | piece rebuild us mean 2297 | max 10241 (324) | chunk rebuild us mean 2394 | max 8628 (490) | dig expected 981.7 cubes (60 a second over 16.36 s), removed 324 cubes of pieces and 490 cells of the ground | support pass us mean 194 | max 1113 (279) | jump us 118 (0 made real) | real 317 | made real 0 | field us mean 102 | p95 199 | max 383
memory after the dig: static 540.1 MB, video 250.2 MB (textures 135.4 MB, buffers 95.2 MB)
burst: frame ms (1200 frames) mean 8.299 | p50 7.327 | p95 13.778 | max 95.189 (frame 96) | draw calls p95 3679 | falling parts at most 6 | piece rebuild us none | chunk rebuild us none | bursts us mean 3709 | max 8765 (20) | support pass us mean 265 | max 525 (23) | jump us 56265 (3 made real) | real 320 | made real 0 | field us mean 91 | p95 146 | max 331
memory after the burst: static 545.9 MB, video 257.2 MB (textures 135.4 MB, buffers 102.2 MB)
```

`second3`:

```text
load: 11.62 s from start to the first frame drawn (before the build 1.85 s, build 9.42 s, first frame 0.34 s) | build: look 0.01 s, placements 0.02 s, types 2.14 s (meshes 1.04 s, cube arrays 1.11 s), ground 3.54 s, stand-ins 0.10 s, buildings 3.62 s (contacts 2.40 s: between pieces 1.79 s, on the ground 0.61 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 9.116 | p50 8.226 | p95 19.496 | max 31.278 (frame 6) | draw calls p95 3711 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 257 (0 made real) | real 243 | made real 86 | field us mean 1659 | p95 5681 | max 11982 | stand-in within 325.5 m in 0 frames, nearest 405.9 m
memory after the drive: static 496.8 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 10.480 | p50 8.969 | p95 19.293 | max 117.362 (frame 1179) | draw calls p95 3269 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 17413 (240 cubes of 8 pieces, in one batch) | jump us 1796317 (75 made real) | real 318 | made real 0 | field us mean 118 | p95 228 | max 419
memory after the collapse: static 531.9 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 11.623 | p50 10.277 | p95 22.015 | max 114.003 (frame 1) | draw calls p95 3453 | falling parts at most 17 | piece rebuild us mean 2600 | max 7575 (324) | chunk rebuild us mean 2221 | max 6199 (418) | dig expected 836.8 cubes (60 a second over 13.95 s), removed 324 cubes of pieces and 418 cells of the ground | support pass us mean 217 | max 762 (279) | jump us 89 (0 made real) | real 318 | made real 0 | field us mean 104 | p95 184 | max 403
memory after the dig: static 539.9 MB, video 250.2 MB (textures 135.4 MB, buffers 95.1 MB)
burst: frame ms (1200 frames) mean 7.919 | p50 7.108 | p95 13.706 | max 37.218 (frame 674) | draw calls p95 3664 | falling parts at most 6 | piece rebuild us none | chunk rebuild us none | bursts us mean 3292 | max 5830 (20) | support pass us mean 239 | max 552 (23) | jump us 46190 (2 made real) | real 320 | made real 0 | field us mean 94 | p95 164 | max 349
memory after the burst: static 545.4 MB, video 257.1 MB (textures 135.4 MB, buffers 102.1 MB)
```

**Again after the merge from `concept/scrap-arena`.** The branch took in #193
(contacts worked out near the faces) and other work before its own merge, so
three more runs were made on that head, `22edafc`. Reference PC, 2026-12-31,
started 13:16:07, 13:17:05 and 13:18:03. **The Claude sessions were open**,
unlike the gate's last cold set. The owner chose that on 2026-12-31, in the
programmer's chat (ilan-gameplay-programmer), when asked to close them and start
the runs: "avvia pure tu, a me da problemi. claude non occupa cosi tanto,
abbiamo 64 gb di ram, poche macchine da gaming lo hanno" (start them yourself,
it gives me trouble; Claude does not take that much, we have 64 GB of RAM, few
gaming machines do). The video queue was stopped, and the runner's limit of
30 % before each run was met. Other programs used 12.0, 11.3 and 12.6 % of the
CPU on average. Frame times in ms, p95 and longest:

| Run | Load | Drive | Collapse | Dig | Burst | Nearest stand-in |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 8.35 s | 9.759, 69.473 | 8.733, 24.232 | 8.015, 14.784 | 6.664, 18.177 | 422.5 m |
| 2 | 8.47 s | 10.649, 22.465 | 8.784, 22.617 | 6.864, 12.865 | 6.738, 15.071 | 421.1 m |
| 3 | 8.27 s | 10.507, 16.766 | 8.881, 25.758 | 7.539, 11.963 | 6.462, 17.611 | 421.0 m |

Every limit holds. They are a check of the merge, not a new set of the gate,
which stays the one recorded above on `0a2c1aa`.

### How the runs were made

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn
```

- **The machine** had last started on 2026-12-24 at 13:16:19, so none of these
  runs is a cold one.
- **The captures came first (D9b)**, in a run of their own from 13:56:14 to
  13:57:08. It is not one of the gate's runs and its times decide nothing. The
  last Godot before the counted runs was another session's headless import,
  closed at about 14:12; `counted1` started at 14:23:59, over ten minutes
  later. The first counted run may still have found files and shaders in a
  cache.
- **The quiet rule (D9a).** A script waited until no Godot or Blender process
  ran and the mean of 15 samples, one a second, of the other processes' share
  of the machine's 20 threads was under 30 %; then it started one run and went
  on sampling, once a second, until the run ended. When the mean was over 30 %
  it took 15 new samples; nothing had run yet. `counted1` started on its third
  set of samples, `counted2` on its fourth, `counted3` on its third.
- **The other sessions.** The script was called once for each run, and
  `ListAgents` was looked at before each call. Every session showed idle before
  `counted1` and `counted3`. Before `counted2` the producer's session showed
  "waiting", not idle: it was waiting for an answer, not working. The others
  showed idle.
- **No run was repeated**, and none was left out.

The other processes' share of the threads:

| Run | Started | Before the run: mean, median, highest | Over the load | Over the whole run |
| --- | --- | --- | --- | --- |
| `counted1` | 14:23:59 | 5.9, 4.7, 12.7 % | 10.7, 11.4, 16.1 % | 17.2, 15.2, 40.8 % |
| `counted2` | 14:28:44 | 13.9, 14.2, 22.8 % | 21.7, 21.1, 28.2 % | 17.0, 16.5, 43.5 % |
| `counted3` | 14:32:48 | 22.8, 21.8, 57.8 % | 37.8, 37.2, 64.5 % | 45.1, 35.1, 182.0 % (counter error) |

A sample over 100 % is an error of the counter, which sums processes read at
slightly different moments. There is one in these three runs, `counted3`'s
182.0 % at 14:33:04, of which one `node` process alone gives 140.7 %. It is
kept in the mean above; without it the mean is 41.4 % and the highest 94.0 %.

**`counted3` started quiet and turned busy, and it counts (D9a).** Two `node`
processes, not the run's, used most of the machine: from 14:33:09 to 14:33:20
each took 35 to 47 % of the threads, and until 14:33:29 one or the other still
took 47 to 56 %. By the phases' times that is its collapse and its dig; the
burst came after them. The samples were up to 3.7 s apart in that stretch, 38
over the run's 50.4 s, so the share is known less well there.

### The three runs (the gate)

The first set, on `c5d3c57`. The set that settles the gate is in "The gate on
the aligned build", above.

Each run prints the same header:

```text
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4070
scale bench: a city of 1000 m, 361 lots of 40 m, streets 12 m, seed 2812
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
```

`counted1`:

```text
load: 8.67 s from start to the first frame drawn (before the build 1.47 s, build 6.85 s, first frame 0.35 s) | build: look 0.00 s, placements 0.01 s, types 1.40 s (meshes 0.69 s, cube arrays 0.71 s), ground 2.62 s, stand-ins 0.07 s, buildings 2.76 s (contacts 2.00 s: between pieces 1.49 s, on the ground 0.51 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 7.467 | p50 7.144 | p95 12.475 | max 19.210 (frame 190) | draw calls p95 3788 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 257 (0 made real) | real 239 | made real 82 | field us mean 1282 | p95 5090 | max 11141 | stand-in within 325.5 m in 0 frames, nearest 415.8 m
memory after the drive: static 492.4 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.674 | p50 7.608 | p95 8.873 | max 29.653 (frame 563) | draw calls p95 3263 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13241 (240 cubes of 8 pieces, in one batch) | jump us 1289662 (78 made real) | real 317 | made real 0 | field us mean 73 | p95 102 | max 245
memory after the collapse: static 529.1 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 7.302 | p50 6.498 | p95 11.974 | max 23.658 (frame 1132) | draw calls p95 3440 | falling parts at most 16 | piece rebuild us mean 1601 | max 6656 (263) | chunk rebuild us mean 1266 | max 3513 (262) | dig expected 525.7 cubes (60 a second over 8.76 s), removed 263 cubes of pieces and 262 cells of the ground | support pass us mean 152 | max 465 (231) | jump us 67 (0 made real) | real 317 | made real 0 | field us mean 74 | p95 118 | max 219
memory after the dig: static 537.1 MB, video 249.7 MB (textures 135.4 MB, buffers 94.7 MB)
burst: frame ms (1200 frames) mean 6.869 | p50 6.365 | p95 9.484 | max 26.122 (frame 1175) | draw calls p95 3631 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2931 | max 6409 (17) | support pass us mean 228 | max 459 (19) | jump us 43265 (3 made real) | real 320 | made real 0 | field us mean 78 | p95 122 | max 289
memory after the burst: static 541.2 MB, video 254.8 MB (textures 135.4 MB, buffers 99.8 MB)
```

`counted2`:

```text
load: 8.66 s from start to the first frame drawn (before the build 1.45 s, build 6.88 s, first frame 0.33 s) | build: look 0.00 s, placements 0.01 s, types 1.44 s (meshes 0.70 s, cube arrays 0.73 s), ground 2.69 s, stand-ins 0.07 s, buildings 2.67 s (contacts 1.96 s: between pieces 1.46 s, on the ground 0.50 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 7.245 | p50 7.069 | p95 11.044 | max 53.750 (frame 3) | draw calls p95 3769 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 160 (0 made real) | real 239 | made real 82 | field us mean 1202 | p95 4939 | max 11727 | stand-in within 325.5 m in 0 frames, nearest 420.8 m
memory after the drive: static 492.4 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 7.559 | p50 7.320 | p95 9.419 | max 27.442 (frame 1) | draw calls p95 3267 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13294 (240 cubes of 8 pieces, in one batch) | jump us 1331561 (78 made real) | real 317 | made real 0 | field us mean 67 | p95 92 | max 147
memory after the collapse: static 529.1 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 6.589 | p50 6.327 | p95 8.500 | max 13.624 (frame 1) | draw calls p95 3433 | falling parts at most 16 | piece rebuild us mean 1477 | max 4435 (237) | chunk rebuild us mean 1166 | max 3120 (237) | dig expected 474.4 cubes (60 a second over 7.91 s), removed 237 cubes of pieces and 237 cells of the ground | support pass us mean 148 | max 321 (207) | jump us 57 (0 made real) | real 317 | made real 0 | field us mean 66 | p95 89 | max 167
memory after the dig: static 536.5 MB, video 248.8 MB (textures 135.4 MB, buffers 93.8 MB)
burst: frame ms (1200 frames) mean 6.227 | p50 5.912 | p95 7.548 | max 16.588 (frame 1) | draw calls p95 3611 | falling parts at most 7 | piece rebuild us none | chunk rebuild us none | bursts us mean 2411 | max 4223 (15) | support pass us mean 188 | max 269 (16) | jump us 43581 (3 made real) | real 320 | made real 0 | field us mean 65 | p95 90 | max 149
memory after the burst: static 540.5 MB, video 253.7 MB (textures 135.4 MB, buffers 98.7 MB)
```

`counted3`:

```text
load: 9.90 s from start to the first frame drawn (before the build 1.78 s, build 7.91 s, first frame 0.20 s) | build: look 0.00 s, placements 0.01 s, types 2.07 s (meshes 1.02 s, cube arrays 1.05 s), ground 2.85 s, stand-ins 0.07 s, buildings 2.90 s (contacts 2.08 s: between pieces 1.54 s, on the ground 0.53 s)
city: 7536 pieces, 619016 cubes, 3969 chunks | real: 157 buildings of 361, 3122 pieces, 263892 cubes
drive: frame ms (1200 frames) mean 8.087 | p50 7.352 | p95 15.894 | max 27.132 (frame 59) | draw calls p95 3725 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 190 (0 made real) | real 242 | made real 85 | field us mean 1485 | p95 5526 | max 13566 | stand-in within 325.5 m in 0 frames, nearest 411.6 m
memory after the drive: static 493.3 MB, video 232.3 MB (textures 135.4 MB, buffers 77.3 MB)
collapse: frame ms (1200 frames) mean 9.175 | p50 8.254 | p95 13.136 | max 155.673 (frame 770) | draw calls p95 3263 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 15738 (240 cubes of 8 pieces, in one batch) | jump us 1826494 (76 made real) | real 318 | made real 0 | field us mean 94 | p95 174 | max 427
memory after the collapse: static 529.3 MB, video 234.1 MB (textures 135.4 MB, buffers 79.0 MB)
dig: frame ms (1200 frames) mean 8.183 | p50 7.361 | p95 12.837 | max 73.821 (frame 451) | draw calls p95 3401 | falling parts at most 17 | piece rebuild us mean 1893 | max 5906 (294) | chunk rebuild us mean 1610 | max 4509 (294) | dig expected 589.2 cubes (60 a second over 9.82 s), removed 294 cubes of pieces and 294 cells of the ground | support pass us mean 179 | max 940 (254) | jump us 114 (0 made real) | real 318 | made real 0 | field us mean 81 | p95 127 | max 366
memory after the dig: static 537.5 MB, video 249.7 MB (textures 135.4 MB, buffers 94.7 MB)
burst: frame ms (1200 frames) mean 6.004 | p50 5.758 | p95 6.988 | max 18.129 (frame 1) | draw calls p95 3620 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2414 | max 5518 (15) | support pass us mean 178 | max 215 (16) | jump us 38661 (2 made real) | real 320 | made real 0 | field us mean 61 | p95 79 | max 186
memory after the burst: static 541.3 MB, video 254.5 MB (textures 135.4 MB, buffers 99.4 MB)
```

No log has an `ERROR`, a `WARNING` or a `Too many instances` line, so no Jolt
limit was reported, and `project.godot` is unchanged. Each run ended with exit
code 0.

**The slowest single frames.** The gate is on the p95, and these runs do not
log a frame's counters, so nothing here says what held one:

- `counted3`: collapse frame 770, 155.673 ms, and dig frame 451, 73.821 ms,
  by the phases' times both while the `node` processes were busy; drive frame
  59, 27.132 ms.
- `counted2`: drive frame 3, 53.750 ms, at the drive's start, where plan 1b's
  runs and two of the logged runs below have their slowest too; collapse frame
  1, the cut's, 27.442 ms.
- `counted1`: collapse frame 563, 29.653 ms, and burst frame 1175, 26.122 ms.

A line gives only its phase's slowest frame, so there may be others over 25 ms.

### Against plan 1b

"Task 6" is the gate under "Fix round 1: the tower cut to the ground", "PR #63"
the runs under "The gate on the fixed code", both above. p95 in ms:

| Run | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 |
| --- | --- | --- | --- | --- | --- |
| Task 6, 1 | 14.83 | 9.584 | 8.570 | 12.165 | 9.714 |
| Task 6, 2 | 17.00 | 9.850 | 8.555 | 8.762 | 6.945 |
| Task 6, 3 | 14.82 | 9.472 | 8.493 | 7.768 | 6.856 |
| PR #63, 1 | 16.15 | 11.121 | 11.145 | 10.106 | 9.112 |
| PR #63, 2 | 14.85 | 9.561 | 8.620 | 8.535 | 7.016 |
| PR #63, 3 | 14.94 | 9.669 | 8.922 | 9.628 | 8.342 |
| `counted1` | 8.67 | 12.475 | 8.873 | 11.974 | 9.484 |
| `counted2` | 8.66 | 11.044 | 9.419 | 8.500 | 7.548 |
| `counted3` | 9.90 | 15.894 | 13.136 | 12.837 | 6.988 |

The load by part, in seconds. Task 6's line has only three parts, and PR #63's
runs are recorded by their total alone. Diagnostic 1 is plan 1c's Task 1 on a
quiet machine ("The load by part", above): the first line by parts, before the
stand-ins and before Task 4a's change to the contacts.

| Run | Before the build | Build | Types | Ground | Stand-ins | Buildings | Contacts | between | on the ground | First frame |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Task 6, 1 | 1.47 | 12.96 | | | | | | | | 0.40 |
| Task 6, 2 | 2.12 | 14.48 | | | | | | | | 0.40 |
| Task 6, 3 | 1.50 | 12.92 | | | | | | | | 0.40 |
| diagnostic 1, 1 | 1.69 | 12.67 | 1.42 | 2.64 | | 8.60 | 7.69 | 5.73 | 1.97 | 0.62 |
| diagnostic 1, 2 | 1.71 | 12.82 | 1.41 | 2.70 | | 8.69 | 7.75 | 5.76 | 1.99 | 0.62 |
| diagnostic 1, 3 | 1.71 | 12.65 | 1.41 | 2.62 | | 8.61 | 7.70 | 5.73 | 1.97 | 0.48 |
| `counted1` | 1.47 | 6.85 | 1.40 | 2.62 | 0.07 | 2.76 | 2.00 | 1.49 | 0.51 | 0.35 |
| `counted2` | 1.45 | 6.88 | 1.44 | 2.69 | 0.07 | 2.67 | 1.96 | 1.46 | 0.50 | 0.33 |
| `counted3` | 1.78 | 7.91 | 2.07 | 2.85 | 0.07 | 2.90 | 2.08 | 1.54 | 0.53 | 0.20 |

**These rows are not like for like:**

- **The drive is faster.** `DRIVE_SPEED` is 38.9 m/s (D8); plan 1b's was
  29.2 m/s.
- **The drive does work it did not do before:** it makes 82 to 85 buildings
  real on the way. The field's work has a p95 of 4.9 to 5.5 ms a frame and a
  slowest of 11.1 to 13.6 ms, over the budget of 3 ms, which only stops the
  next piece from beginning.
- **The load builds 157 buildings of 361**, where plan 1b's built all of them.
  A part of the rest comes back later, outside the load and outside every
  phase's frames, in the jump before the collapse (below).
- **Task 4a made the contacts cheaper too**, so the lower load is not the
  stand-ins' alone.
- **The machine was not in the same state.** Plan 1b's runs waited only for
  other Godot and Blender processes, not for a quiet CPU, and have no share of
  the threads beside them. `counted3`'s share is over twice the other two's.

Read with that: the load is 4.9 to 8.3 s shorter than any of plan 1b's six. The
drive's p95 is higher than Task 6's in all three runs; in the four quieter of
the logged runs below it is 9.779 to 9.954 ms. The collapse's, the dig's and
the burst's lie within the range of plan 1b's six runs in `counted1` and
`counted2`; in `counted3` the collapse's and the dig's are over it. That is
consistent with the busy machine it ran on, and these runs do not prove it.

### `LEAD` and `REAL_BUDGET_MS`

The runs used `StandInField.LEAD` 104 m and `REAL_BUDGET_MS` 3.0. `LEAD` took
one step, 52 to 104 m, before the gate: Task 4 made it, by D3's rule, on Task
3's headless drive, in which a stand-in was within the radius in 570 of 2399
frames with 52 m ("Plan 1c: the lead grows to 104 m", above).
`REAL_BUDGET_MS` took no step (D5). Neither changed in the gate.

No stand-in was within the 325.5 m radius in any frame of the three drives:

| Run | Frames within the radius | Nearest stand-in |
| --- | --- | --- |
| `counted1` | 0 of 1200 | 415.8 m |
| `counted2` | 0 of 1200 | 420.8 m |
| `counted3` | 0 of 1200 | 411.6 m |

Each drive covers some 340 to 380 m of the loop's first side of 468 m. The run
round the whole loop is under "Once round the loop, headless", below.

### Memory and real buildings

After each phase, static memory, video memory with its buffers, and the real
buildings of the city's 361:

| After | `counted1` | `counted2` | `counted3` |
| --- | --- | --- | --- |
| drive | 492.4 MB, 232.3 MB (77.3 MB), 239 real | 492.4 MB, 232.3 MB (77.3 MB), 239 real | 493.3 MB, 232.3 MB (77.3 MB), 242 real |
| collapse | 529.1 MB, 234.1 MB (79.0 MB), 317 real | 529.1 MB, 234.1 MB (79.0 MB), 317 real | 529.3 MB, 234.1 MB (79.0 MB), 318 real |
| dig | 537.1 MB, 249.7 MB (94.7 MB), 317 real | 536.5 MB, 248.8 MB (93.8 MB), 317 real | 537.5 MB, 249.7 MB (94.7 MB), 318 real |
| burst | 541.2 MB, 254.8 MB (99.8 MB), 320 real | 540.5 MB, 253.7 MB (98.7 MB), 320 real | 541.3 MB, 254.5 MB (99.4 MB), 320 real |

Textures are 135.4 MB in every line. After Task 6's drive, with every building
real, static memory was 531.7 MB; after its burst, 541.6 to 542.6 MB.

**The jump before the collapse took 1.290 s, 1.332 s and 1.826 s (`counted1`,
`counted2`, `counted3`), making 78, 78 and 76 buildings real at once.** It is
one call, outside the phase's frames as D7 asks, so it is in no p95 and not in
the load: in a game it would be one freeze of that length. The jump before the
burst made 3, 3 and 2 buildings real in 43.3, 43.6 and 38.7 ms; those before
the drive and the dig made none.

### The five logged runs

The same command with `-- --log-slow-frames`, each on its own call of the same
script, with the same threshold, from 14:34:05 to 14:39:51. `ListAgents` showed
every other session idle before each. They are not the gate's. p95 in ms,
the other processes' share as mean, median and highest:

| Run | Load (s) | Drive p95 | Collapse p95 | Dig p95 | Burst p95 | Nearest stand-in | Others, before | Others over the load | Others over the whole run |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `logged1` | 9.87 | 13.888 | 8.542 | 6.934 | 6.435 | 415.7 m | 21.0, 20.4, 31.8 % | 48.5, 53.0, 67.1 % | 30.3, 15.3, 70.7 % |
| `logged2` | 8.47 | 9.779 | 8.490 | 7.353 | 6.344 | 422.1 m | 28.1, 19.9, 69.3 % | 13.5, 12.3, 24.5 % | 10.1, 10.5, 24.5 % |
| `logged3` | 8.20 | 9.954 | 8.465 | 6.913 | 6.337 | 422.3 m | 14.7, 9.1, 70.8 % | 8.5, 8.6, 13.1 % | 9.2, 10.2, 16.4 % |
| `logged4` | 8.21 | 9.891 | 8.448 | 6.869 | 6.365 | 422.6 m | 25.6, 14.6, 67.9 % | 8.9, 7.5, 17.1 % | 10.4, 10.2, 21.9 % |
| `logged5` | 9.19 | 9.839 | 8.522 | 6.888 | 6.386 | 422.5 m | 22.5, 17.4, 61.3 % | 17.6, 11.7, 64.0 % | 11.8, 10.8, 64.0 % |

No stand-in was within the radius in any frame, and no log has an `ERROR` or a
`WARNING` line. `logged1` turned busy: over its drive the others used 59 to
71 % of the threads, one `node` process most of it. Its drive's p95 is the only
one of the five over 10 ms.

**Every frame over 25 ms.** `logged3` and `logged5` have none. The line now
ends with the field's work in the frame:

```text
logged1: drive slow frame 2 at 0.11 s: 94.4 ms | last second's most: process 12.61 ms, physics process 0.07 ms | physics steps 6 | render cpu 7.69 ms, gpu 93.36 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0 | field's work 301 us, pieces added 0
logged1: drive slow frame 3 at 0.16 s: 53.5 ms | last second's most: process 94.25 ms, physics process 0.05 ms | physics steps 3 | render cpu 10.64 ms, gpu 52.77 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0 | field's work 225 us, pieces added 0
logged1: drive slow frame 4 at 0.22 s: 53.9 ms | last second's most: process 94.25 ms, physics process 0.05 ms | physics steps 3 | render cpu 4.34 ms, gpu 52.94 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0 | field's work 3226 us, pieces added 6, the slowest 799 us: Lot_13_4's CatwalkDeck (catwalk_deck)
logged1: drive slow frame 5 at 0.28 s: 57.5 ms | last second's most: process 94.25 ms, physics process 0.05 ms | physics steps 4 | render cpu 6.18 ms, gpu 56.81 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0 | field's work 3211 us, pieces added 4, the slowest 1076 us: Lot_13_4's CatwalkRailingNorth3 (railing)
logged2: collapse slow frame 1 at 0.05 s: 26.3 ms | last second's most: process 1317.66 ms, physics process 0.47 ms | physics steps 2 | render cpu 16.91 ms, gpu 6.68 ms | pipelines compiled canvas 0, mesh 0, surface 4, draw 0, specialization 3 | field's work 63 us, pieces added 0
logged4: drive slow frame 2 at 0.05 s: 39.7 ms | last second's most: process 7.53 ms, physics process 0.03 ms | physics steps 2 | render cpu 4.54 ms, gpu 38.86 ms | pipelines compiled canvas 0, mesh 0, surface 0, draw 0, specialization 0 | field's work 163 us, pieces added 0
```

- **`logged1`'s drive, frames 2 to 5, and `logged4`'s, frame 2:** the drive's
  first 0.3 s. The GPU's render time last measured is within 1.1 ms of the
  frame's own and nothing compiles, as in plan 1b's logged runs: GPU-bound as
  far as the counters tell. In frames 2 and 3, and in `logged4`'s, the field
  added no piece and its work was 0.2 to 0.3 ms. In frames 4 and 5 it was at
  work, for 3.2 ms of 53.9 and 57.5 ms, its slowest piece 0.8 and 1.1 ms.
- **`logged2`'s collapse, frame 1:** the cut's own frame, as in plan 1b's
  logged runs: the cut took 13.8 ms of it and pipelines compiled (4 surface, 3
  specialization). The field added no piece, 63 us.

**So the field's work held none of these frames.** nora-game-designer had set a
condition for a further change to `add_piece` ("4b"): a drive frame over 25 ms
in these runs with a slow `add_piece` in it. It was not met: the slowest
`add_piece` in such a frame took 1.076 ms.

### Captures

**These images, and the switch pair below, show `c5d3c57`, not the build of the
set that settles the gate.** `c5d3c57` lacks the limit on a falling part's
rebound (`falling_piece.gd`, `building.gd`), so a part that lands can move
differently there than on `0a2c1aa`: that concerns the collapse and the dig.
They were not made again.

```text
> godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn -- --capture-dir=<scratch>/captures
```

The run of 13:56:14 to 13:57:08, before the gate's. The others' share was 8.5,
9.2 and 15.8 % before it (mean, median, highest) and 10.2, 9.4 and 19.5 % over
it. Exit code 0, no `ERROR` or `WARNING` line. The images are native, 1600 by
900, the middle frame (frame 600) of each phase, copied to
`workspace/2026-12-25_scrap-arena/captures/` and looked at. No visual fault of
the stand-ins was seen: as far as the images show, no building is missing,
doubled or without its textures.

- **`cubes-stage-2c-scale-drive.png`.** A water tower on the left and a
  workshop with a shed on the right, whole; the city goes on in the haze to the
  horizon down the street, stand-ins among it.
- **`cubes-stage-2c-scale-collapse.png`.** The tower from 60 m, its ground
  storey gone. Its lower storeys stand upright and its upper ones lean to one
  side, as a block, with wall panels out of line. The city behind it is whole to
  the horizon. In Task 6's capture of the same frame
  (`cubes-stage-2-scale-collapse.png`) the tower stood upright, but for its top
  two storeys. The two are the same frame, not the same moment of the fall:
  vsync is off, so a frame's time depends on the run's speed. One capture of
  each does not say whether that is all of the difference, and it was not
  looked into.
- **`cubes-stage-2c-scale-dig.png`.** A catwalk with one leg broken on the left;
  on the right a workshop with cubes gone from its brick wall and a beam of its
  shed fallen in; dug cells and fragments on the ground.
- **`cubes-stage-2c-scale-burst.png`.** A workshop on either side: on the left a
  ground pillar cut through, on the right a stepped hole in the brick wall and
  loose cubes, fragments at the foot of both.

### The switch from stand-in to real

After the drive's 1200 frames the capture run drove on until a building that
was not hidden became real, and kept the frame before and the frame of the
switch:

```text
switch pair: Lot_2_16, 6 pieces, 428.6 m from the camera, 1121 m along the drive's loop, 219 pixels of the screen's 1440000 (0.0152 %), 88 % of those its pieces' boxes cover, the rest hidden by other buildings, in x 608 to 621, y 425 to 452 | before and after the switch: 0 pixels differ | the two frames before it: 0 pixels differ | also made real in that frame: none
```

**0 pixels differ between the two images**, so there is nothing to name that
does. **It is one building, of 219 pixels at 428.6 m, and 12 % of it is hidden
by others: it says little about other buildings, other types or other
distances.**

- `cubes-stage-2c-switch-before.png` and `cubes-stage-2c-switch-after.png`: the
  whole frames.
- `cubes-stage-2c-switch-crop.png`: 64 by 64 pixels round the building from
  each, side by side, ten times larger with no smoothing. The marks at the
  edges, not in the frames, show the building's x 608 to 621 and y 425 to 452:
  a water tower, partly behind a nearer one.

**The owner has not looked at the pair yet** (2026-12-31). The plan leaves that
to the owner.

### The district

`--bench-collapse` once, rendered, at 14:40:21, without `--log-slow-frames`.
Others 18.4, 16.9 and 32.9 % before it (mean, median, highest), 43.8, 34.7 and
75.5 % over it:

```text
bench: workshop collapse, from the break after 120 warm-up frames until every piece is at rest
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
projectiles alive at end: 0
frame time ms (2442 frames): mean 1.679 | p50 1.374 | p95 3.035 | max 26.079
impact effects alive at once, at most: 49 of 120
workshop: 0 pieces standing at end | most falling at once: 30 | all settled 4.08 s after the pillars broke
slowest frames: 26.1 ms at 0.02 s, 8.2 ms at 0.04 s, 6.8 ms at 0.48 s, 6.7 ms at 0.03 s, 5.9 ms at 0.13 s
```

Against its last numbers, the three "after" runs under "Final review fixes",
"Measurements":

| Run | Frames | Mean | p50 | p95 | Max | Settled | Most falling at once |
| --- | --- | --- | --- | --- | --- | --- | --- |
| after 1 | 1096 | 3.736 | 3.349 | 7.481 | 30.780 | 4.08 or 4.09 s | 30 |
| after 2 | 1805 | 2.271 | 2.014 | 4.502 | 23.805 | 4.08 or 4.09 s | 30 |
| after 3 | 1631 | 2.507 | 2.223 | 4.873 | 23.534 | 4.08 or 4.09 s | 30 |
| this run | 2442 | 1.679 | 1.374 | 3.035 | 26.079 | 4.08 s | 30 |

The collapse is the same: no piece standing, at most 30 falling at once, at rest
4.08 s after the break. Its slowest frame is the break's, 26.1 ms at 0.02 s,
between the earlier runs' 23.5 and 30.8 ms; the next is 8.2 ms.

**The headless suite**, on the same build, one process per file, 14:40 to
14:51: every `tests/test_*.gd` ends in its `PASS` line, `test_stage6` too, and
`check_physics_engine` prints `physics_engine setting: Jolt Physics`. The
district's checks are among them: each of its pieces rests on the same pieces as
before (`test_cubes_support`), and the workshop comes down with the same pieces
in the bench's order of breaks (`test_m2_stage4`). No log has a `FAIL`, a
`SCRIPT ERROR` or an `Assertion failed` line. The error and warning lines are
the known ones: `ERROR: Unknown module type 'no_such_module'` (twice, in
`test_debug_hangar_rules`), the hangar's save that does not build (twice) and
the Jolt pin joint bias warning (once). Every file exited 0.

### The machine at rest

Before the gate, at about 12:10, the same counter was read once a second with no
Godot running, to see whether the 30 % can be reached. Three other sessions were
at work at the start:

```text
samples 457 mean 31 median 28.4 max 210
15-sample windows 443, under 30: 311, lowest 19.8
bash mean 10.55
GameManagerService3 mean 4.53
node mean 4.37
```

- 311 of the 443 windows of 15 samples were under 30 %, so the rule can be met
  on this machine.
- The highest sample, 210 %, is over 100 % and so a counter error. The record
  keeps no list of the samples, so how many others passed 100 % is not known;
  they are in the mean.
- **Two orphaned shells of editor plugins were in that share.** They were `bash`
  processes left behind by hook scripts, had run since 2026-12-27 and used about
  two of the 20 threads, most of the 10.55 % that `bash` has above. They were
  ended on 2026-12-30, on the owner's word, before the capture run. The shares
  in this file for plan 1c's Tasks 1, 4 and 4a include them, and they ran during
  plan 1b's Task 6 and PR #63's runs too.
- **A third of the same kind appeared during the gate.** It started at 14:25:30,
  after `counted1`, and used about one thread: 5.4 % on average in the samples
  before `counted2` and 5.3 % before `counted3`. It was still running when this
  was written. The shares from `counted2` on include it. It ran through both
  sets of 2026-12-31 that missed, and ended with the restart.

### Once round the loop, headless

The bench's own drive stays on one side of its loop. In the final review a
throwaway script ran the four phases on this same code, headless, with a drive
of 7200 frames, some 1932 m, once round the loop's 1872 m. The other processes'
share was not recorded, so its times are only indicative:

```text
drive: frame ms (7200 frames) mean 6.898 | p50 6.895 | p95 7.034 | max 12.308 (frame 2579) | draw calls p95 0 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 177 (0 made real) | real 361 | made real 204 | field us mean 506 | p95 3596 | max 11985 | stand-in within 325.5 m in 0 frames, nearest 424.3 m
```

No stand-in came within the radius, the nearest at 424.3 m, and the city ended
wholly real.

**On `c5d3c57`, Task 4's collapse frame of 736 ms did not come back** (on
`0a2c1aa` long frames did, in the runs that missed: "The gate on the aligned
build"). It is in "Plan 1c: the
lead grows to 104 m", with no cause found. The slowest collapse frames since:
19.8 and 14.7 ms in the final review's two headless runs, 22.3 to 26.3 ms in the
logged runs, 27.4, 29.7 and 155.7 ms in the counted ones, the last on a busy
machine. The capture run's 233.8 ms is the frame after its capture was saved.
The 736 ms frame stays unexplained.

## Slow machines: the field's budget follows the frame (#206)

Date: 2026-12-31, reference PC, headless, branch `206-stand-ins-slow-frames`.

**The defect.** On the laptop a stand-in came within the 325.5 m radius in
every rendered run, as near as 261.3 m (issue #206). The field worked 3 ms a
frame, whatever the frame took. At 38.9 m/s a frame of 1/60 s is 0.65 m and one
of 26 ms is 1.0 m, so the laptop had that much less time for each metre, and
each piece costs it about 1.6 times as much.

**The change** (`StandInField.budget_ms`). The budget is 3 ms for a frame of
1/60 s or less, as before, and longer with the frame, up to four times at 15
frames a second. Within half of `LEAD` it also grows as the building nears the
radius, and at the radius it has no end: the building is finished in that
frame. A very slow machine pays with a long frame, not with a stand-in that can
be hit.

**The same drive, before and after.** `cubes-stage-2/slow_drive.gd` drives the
whole city with every frame held up, 1000 frames each. Other sessions were at
work and their share was not recorded, so the times are only indicative; the
frames within the radius are the result.

```text
> godot --headless --path . -s ../evidence/cubes-stage-2/slow_drive.gd
```

| Frame, mean | Before: frames within, nearest | After: frames within, nearest | Field's work, mean and max, before | After |
| --- | --- | --- | --- | --- |
| 19 to 23 ms | 0, 340.2 m | 0, 384.9 m | 3.98, 22.9 ms | 4.74, 30.5 ms |
| 47 ms | **713**, 91.1 m | 0, 370.5 m | 4.65, 25.9 ms | 5.79, 60.3 ms |
| 61 to 63 ms | **573**, 108.5 m | 0, 359.8 m | 4.39, 21.2 ms | 5.24, 49.1 ms |

**The price is longer single frames:** the field's longest went from 25.9 to
60.3 ms at 47 ms a frame. Its mean work is about the same, as it is the same
buildings.

**Rendered on the reference PC, nothing differs.** Three runs of the scale bench
on `f3fe8c6`, 2026-12-31, started 13:13:13, 13:14:11 and 13:15:09, just before
those of `22edafc`, which has not this change ("Again after the merge" above),
under the same conditions. Other programs used 10.4, 12.4 and 14.2 % of the CPU
on average. Frame times in ms, p95 and longest:

| Run | Load | Drive | Collapse | Dig | Burst | Field's longest work in the drive | Nearest stand-in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 8.75 s | 10.057, 22.499 | 8.762, 22.288 | 7.066, 13.534 | 6.467, 15.025 | 9.4 ms | 421.6 m |
| 2 | 8.26 s | 9.557, 84.392 | 8.654, 25.724 | 6.852, 12.644 | 6.745, 16.163 | 9.6 ms | 422.4 m |
| 3 | 8.25 s | 10.535, 22.642 | 8.883, 24.892 | 8.717, 16.342 | 6.655, 17.419 | 10.4 ms | 420.8 m |

The 84 ms frame is the drive's second one, which the build without the change
has too: 69 ms there, up to 81 ms in the gate's runs.

**The owner chose the long frame** (2026-12-31, in the programmer's chat). Asked
"Per la #236 ti chiedo ancora una conferma: tengo lo scatto breve sui PC lenti?"
(shall I keep the short stutter on slow PCs?), the owner answered "si".

**What this does not show.** The slow drives hold up the frames, not the
processor: a run on the laptop is still to be made. In the rendered runs the
nearest stand-in stayed about 95 m outside the radius, so the growth of the
budget within half of `LEAD` never came into play there; only the slow drives
and the tests cover it.

**The tests** (`test_stand_ins.gd`): the budget's values; a drive in frames of
1/15 s with every piece held up to 3 ms; and one frame that leaves no stand-in
within the radius. With the fixed 3 ms put back, the last two fail, the drive
with a stand-in as near as 21.0 m to a radius of 30 m, in 50 frames. The whole
headless suite passes.
