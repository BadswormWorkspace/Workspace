# Scrap Arena damage kinds Implementation Plan

> **Status: written, not started** (issue #41). It runs after cube structures
> plan 1b (`docs/scrap-arena/cube-structures-plan-1b.md`, issue #31) and its
> play test, and before the chains plan (`docs/scrap-arena/chains-plan.md`).
> This is the owner's order of 2026-12-29
> (`docs/scrap-arena/weapons-and-damage-design.md`, "The owner's answers to
> this design"). Plan 1b was still being carried out when this was written, so
> "Assumptions on plan 1b" lists what this plan takes from it, and Task 0
> checks each assumption before any code.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every source of damage deals one of the three kinds: shots, blades or
impacts. Each structure material resists a kind, takes it normally or is weak
to it, by the table of the design's section 2. A cube takes the damage that
reaches it times its material's multiplier for that kind. The hit effect shows
which of the three it was. No number of plan 1b changes: shots are normal on
every structure material, and impacts are normal on concrete and steel, so
D11's cut times stay what plan 1b measured.

**Architecture:**
- **`DamageKind`** is a new pure class. It holds the enum `Kind { SHOTS,
  BLADES, IMPACTS }`, the three steps (`RESISTS`, `NORMAL`, `WEAK`) with their
  multipliers 0.5, 1 and 2, and the lookups `multiplier(kind, material)` and
  `step(kind, material)`.
- **The table** is `PieceType.CUBE_RESISTANCE`, beside `PieceType.CUBE_HEALTH`,
  keyed the same way, by material.
- **`PieceView.damage`** takes the kind and applies the multiplier. It is the
  one place a kit cube loses health (plan 1b, Task 1). So hits, parts,
  falling parts and, later, the chains plan's blast all get the kinds through
  it.
- **Every `take_hit`** (`BuildingPiece`, `RobotBody`, a falling part's, and
  `CubeHits`) gains a last argument, `kind := DamageKind.Kind.SHOTS`. A caller
  that passes none deals shots, which is ×1 on every structure material, so it
  behaves exactly as today.
- **The sources pass their kind:**
  - each weapon reads it from `ModuleType.damage_kind`, through
    `ProjectileSystem`;
  - the ram (`RamRule.KIND`) and a falling piece's crush (`FallingPiece`) deal
    impacts.
- **`ImpactEffects.on_hit`** takes the kind, and shows the step on what can
  take damage.

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics). No Blender work and no new
assets: the hit effects reuse today's effect scenes at other scales.

**Execution:** subagent-driven (`superpowers:subagent-driven-development`), as
plans 1a and 1b, unless the owner chooses otherwise.

**Spec:**
- `docs/scrap-arena/weapons-and-damage-design.md` (merged in #39): section 1
  ("Which source deals which kind", "How a kind meets a material"), section 2
  (the table), section 4 (the chains plan takes the kinds as built), section 5
  (plan 1b's bands checked again), section 6, step 1 (this plan's scope),
  section 7 ("How the kind met the material"), and "Checks for the later
  plans".
- `projects/scrap-arena/direction.md`, "Weapons, ammunition and damage kinds,
  2026-12-29", and its "The code order" (pull request #40, merged on
  2026-12-29).
- **Interfaces built on:** plan 1b's, as "Assumptions on plan 1b" lists them.

## Coverage of the design

| Design | Task | Tests |
|---|---|---|
| Section 1: three kinds, three steps, ×0.5 / ×1 / ×2 | 1 | `_check_only_three_steps`, `_check_an_unknown_material_takes_every_kind_normally`, `_check_the_names_of_the_kinds` |
| Section 2: the table, every structure material (glass, wood, brick, concrete, steel, rubber, asphalt, dirt) | 1 | `_check_the_table_matches_the_design`, `_check_shots_are_normal_on_every_structure_material`, `_check_no_row_names_an_unknown_material` |
| Section 1: a cube takes the damage that reaches it times its material's multiplier, on a standing piece and on a falling part | 2 | `_check_a_cube_takes_its_materials_multiplier`, `_check_two_kinds_on_one_cube`, `_check_a_falling_part_takes_the_kind` |
| Section 1: the multiplier applies to the damage spread to neighbours, each cube by its own material | 2 | `_check_the_leftover_goes_on_in_the_hits_units`, `_check_a_hole_through_two_materials` |
| Plan 1b's D12: the M1 boxes keep whole health | 2 | `_check_the_m1_boxes_ignore_the_kind` |
| Section 1: the kinds change how much a cube takes, not where the damage left over goes | 2 | `_check_the_hole_has_the_same_shape_by_any_kind` |
| Section 2, "Robots": a robot takes every kind normally | 2 | `_check_a_robot_takes_every_kind_normally` |
| Section 1, "Which source deals which kind": every weapon in the data, enemy shots, the ram, the crush | 3 | `_check_every_weapon_in_the_data_deals_shots`, `_check_a_projectile_carries_its_kind`, `_check_enemy_shots_deal_shots`, `_check_a_ram_deals_impacts`, `_check_a_crush_deals_impacts` |
| Section 1: blades, for the weapons to come | 3 | `_check_a_blade_weapon_needs_only_its_kind` |
| Section 5: the weapons, at their data's damage and interval, and the ram give exactly D11's cut times | 3 | `_check_each_weapon_cuts_a_column` (plan 1b's, extended), `_check_the_kinds_leave_the_cut_times_unchanged` |
| Section 4: the chains' blast deals impacts | not here: the chains plan builds the blast, on `PieceView.damage` with `IMPACTS` ("What this plan leaves for the chains plan") | |
| Section 7, "How the kind met the material" | 4 | `_check_each_step_has_its_effect`, `_check_the_ground_shows_no_step`, `_check_a_ram_shows_its_step`, `_check_too_many_hits_still_cost_no_more` |
| The owner can see all three kinds before the chains (needed because no weapon deals blades yet) | 4 | `_check_the_dev_option_sets_the_players_kind` |
| Earlier work keeps working; frame time | 5 | the whole suite, the M2 benches and the scale bench |
| The owner's judgement | 6 | the play test |

## Decisions this plan takes

- **D1. The table lives beside the cube health.** The design asks for the
  resistances "as data beside each material's cube health". Plan 1b keeps cube
  health in `PieceType.CUBE_HEALTH`, a constant keyed by material. So the
  table is `PieceType.CUBE_RESISTANCE := {material: {kind: multiplier}}`,
  holding only the pairs that are not normal. Any pair missing is ×1.
  `DamageKind` reads it. This keeps one place to tune a material, as the
  destructible world's constraints ask ("Rules are data").
- **D2. One funnel.** `PieceView.damage(cell, amount, kind := SHOTS)`:
  - the cube loses `amount x m`, with `m = DamageKind.multiplier(kind,
    type.cube_material(cell))`, up to its health;
  - it returns what it used **in the hit's units**, that is, health taken
    divided by `m`.
  - So `CubeHits` passes on what is left of the hit unchanged, and the next
    cube applies its own multiplier. A brick cube (15) hit by impacts uses up
    7.5 of the hit; a steel cube (40) hit by blades uses up 80.
  - `cube_health`, set on a test copy of a type, replaces the health, not the
    multiplier.
- **D3. The kind is the last argument, default shots.** Every `take_hit(damage,
  position, velocity)` gains `kind := DamageKind.Kind.SHOTS`:
  - `BuildingPiece` and `CubeHits` pass it on;
  - `RobotBody` takes it and ignores it (D5);
  - the M1 arena's boxes (plan 1b's D12) ignore it, since they have no
    material.
  - A caller that passes none, every test included, deals shots, which is ×1
    on every structure material (section 2). So existing calls behave as
    before; only the ram and the crush change, in Task 3.
- **D4. The weapon holds its kind.** `ModuleType.damage_kind := SHOTS`
  (export, in the "Weapon" group):
  - `vehicle_gun.tres` and `heavy_cannon.tres` keep the default, and their
    files are not edited;
  - `ProjectileSystem.spawn(from, velocity, mask, damage, kind := SHOTS)`
    stores each projectile's kind and passes it to `take_hit`;
  - `RobotBody` and `EnemyRobot` pass their weapon's `type.damage_kind`.
  - The ram is no projectile: `RamRule.KIND := IMPACTS`, and `PlayerRobot`
    passes it. A module with `ram = true` deals impacts whatever its
    `damage_kind` (design section 1).
- **D5. Robots take every kind normally** (design section 2, "Robots").
  `RobotBody.take_hit` and `damage_cube` are unchanged apart from the
  argument. The skin will give robots materials later; then `RobotBody` reads
  the same table.
- **D6. The ground has rows, not damage.** Asphalt and dirt are in the table.
  But the ground (`GroundGrid`) takes no damage until destructible world part
  3 (the proving city), so this plan only checks their rows. The hit effect
  on the ground stays today's (D7).
- **D7. The hit effect shows the step on what takes damage.**
  `ImpactEffects.on_hit(collider, position, normal, velocity, burst_scale :=
  1.0, kind := SHOTS)` reads the step for the surface hit, only when the
  collider has `take_hit`. The effects *(first values, for the owner's play
  test; no new scenes)*:
  - **resists:** today's bursts for the surface at `RESIST_SCALE` (0.6), and
    `sparks` at `RESIST_SCALE` if the surface does not throw them already;
  - **normal:** today's bursts, unchanged;
  - **weak:** today's bursts at `WEAK_SCALE` (1.6), and `chips` at
    `WEAK_SCALE` if the surface does not throw them already.
  - The design also asks for a dull ring on "resists". The game has no sound
    yet (`grep -rl AudioStream scripts scenes`, from `game/` → none at
    `7d68e29`), so the ring waits for the game's audio.
  - A robot is `ImpactEffects.ROBOT`, which takes every kind normally (D5),
    so a shot on a robot looks as today.
- **D8. The signal keeps its shape.** `ProjectileSystem.hit` keeps its four
  arguments, because the tests and `autoplay_enemies.gd` connect four-argument
  callables to it (`grep -rn "hit.connect" scripts tests`, from `game/`). A second
  signal, `hit_by_kind(collider, position, normal, velocity, kind)`, is
  emitted just before it. `Arena` connects `ImpactEffects.on_hit` to the new
  one instead. `on_rammed` passes `RamRule.KIND`.
- **D9. A dev option to deal any kind.** No weapon in the data deals blades,
  and only the ram deals impacts. `dev_run_options.gd` gets
  `--damage-kind=<shots|blades|impacts>`, which sets the kind every one of the
  player's weapons deals for the run. It is for the owner's play test and the
  captures, as `--design` is for designs. It touches no `.tres`.
- **D10. Where the multiplier changes a check that exists.**
  - **What changes.** The ram and the crush now deal impacts, and brick is
    weak to impacts. So a check that measures what a ram or a falling piece
    does to brick changes its number.
  - **How it is rewritten.** Each such check is rewritten to the kind rule
    (×2 on brick), named in the evidence with what it checked before and
    what it checks now, as plan 1b's Global Constraints allow for its own
    rewrites.
  - **What changes nothing.** Concrete and steel take impacts normally, and
    shots are normal everywhere, so no other check should change.
  - **Finding them.** The files to look in, from `game/`:
    `grep -rlE "brick" tests | xargs grep -lE "RamRule|rammed|crush|struck|FallingPiece"`.
    In each, the checks to rewrite are those that measure what a ram or a
    falling piece takes from brick cubes. At `7d68e29` the known case is
    `test_m2_stage6.gd`'s rammed brick wall ("a brick wall takes the blow in
    its cubes").
  - **Any other failing check** points to a bug in this plan's code, not in
    the check.

## Assumptions on plan 1b

Plan 1b's Task 1 (damage per cube, PR #36) is merged at `7d68e29`. Its Task 2
(splits) was under way when this was written, and Tasks 3 to 7 not started.
Each point below names what this plan uses. Task 0 checks each one against
plan 1b as it ended, and writes under it the name it has, or "does not hold"
with what plan 1b does instead.

- **A1. One place a kit cube loses health:** `PieceView.damage(cell, amount)
  -> float`, returning what it used. Verified at `7d68e29`. Assumed to stay so
  for parts (plan 1b Task 2) and falling parts (Task 4), which keep a
  `PieceView`.
- **A2. A cube's material:** `PieceType.cube_material(cell)`, and the health
  table `PieceType.CUBE_HEALTH` keyed by the same names (`glass`, `wood`,
  `brick`, `concrete`, `steel`, `asphalt`). Verified at `7d68e29`. Plan 1b's
  Task 5 ("the kit's cubes closed") or its play test may change a health. The
  multipliers do not depend on the health, so the table holds whatever the
  health.
- **A3. One hit path for kit pieces and parts:** `CubeHits.take_hit(holder,
  view, damage, hit_position, velocity)` (verified at `7d68e29`), called by
  `BuildingPiece.take_hit(damage, hit_position, velocity)`. Plan 1b's Task 4
  gives a falling part a `take_hit` with the same arguments, through
  `CubeHits`.
- **A4. The crush:** `FallingPiece` deals its crush through
  `take_hit(damage, point, velocity)` of what it strikes, from its
  `_physics_process` (verified at `7d68e29`), and plan 1b keeps it so.
- **A5. The ram:** `PlayerRobot` deals its blow through `take_hit(blow, at,
  direction)` of the robot or piece it rams, and its own share through its
  own `take_hit` (verified at `7d68e29`).
- **A6. D11's test:** plan 1b's Task 2 adds `_check_each_weapon_cuts_a_column`
  to `game/tests/test_cubes_split.gd`. It fires every weapon type in
  `data/modules/` that fires, at its `damage` and `fire_interval`, then rams
  with `RamRule`'s blow, on `concrete_pillar`, `water_tower_leg`,
  `catwalk_leg` and `steel_column`. Task 2's evidence records the cut times
  in `projects/scrap-arena/evidence/cubes-stage-2.md`, "Pieces split".
- **A7. The hit effect's path:** `ImpactEffects.on_hit(collider,
  hit_position, hit_normal, velocity, burst_scale := 1.0)` finds the surface
  hit with `_surface_at`, whose lookup is never stale after cubes go (plan
  1b's Review Focus 2). Verified at `7d68e29` for the signature.
- **A8. The M1 boxes** keep whole health and no material (plan 1b's D12).
- **A9. The fragment cap and budget** (plan 1b's D14, D14a) are untouched by
  this plan: the kinds change how many cubes go, not how they fly.

## What this plan leaves for the chains plan

The chains plan runs after this one and takes the kinds as built (design,
section 4). Its Task 0 ("Reconcile with plan 1b") checks this plan's names as
well. In it:

- **The blast deals impacts** (its Task 2): it damages each cube through
  `PieceView.damage(cell, amount, DamageKind.Kind.IMPACTS)` and each robot
  through `take_hit(..., DamageKind.Kind.IMPACTS)`. Its brick radii change as
  the design's section 4 gives them. Its Task 6 and Task 7 numbers stay first
  values, judged with the kinds in.
- **Wood and rubber cubes** first exist in its Task 6. No kit piece is wood or
  rubber at `7d68e29` (`game/data/materials/` has neither). So its Task 6
  adds two checks:
  - a blade hit on a wood cube takes twice its damage, and on a rubber cube
    twice;
  - an impact on a rubber cube takes half.
  - Their rows are already in the table (Task 1 here), and rubber's cube
    health (12) is the chains plan's to add.
- **Fire has no kind** (design, section 4): its burn damage takes a share of
  health and does not go through the multiplier.

## Not in this plan

- **Ammunition:** stocks, types, the A/B key, boxes, crates, the workshop
  refill and the HUD counter. That is the ammunition plan, after the chains
  plan, as the owner ordered.
- **The skin materials** (sheet metal, steel plate) and the skin's
  resistances: the skin project.
- **Damage to the ground:** destructible world part 3. Only its rows are here
  (D6).
- **New weapons** (W09, W17, W37, the blades and blunt weapons): the weapons
  batch.
- **The dull ring** of "resists": the game's audio (D7).
- **Any change to a number of plan 1b**, or to its text.

## Global Constraints

- **Engine and tools.** Godot 4.8 (`4.8.stable.official.6b1d9928d`),
  GDScript, Jolt, physics interpolation on. Nothing paid or generated. No
  Blender work in this plan.
- **The cel look** of M2 part 1 stays. The effects of D7 reuse the scenes in
  `game/scenes/effects/`.
- **One damage rule.** Every hit on a kit piece or part reaches its cubes
  through `CubeHits` and `PieceView.damage`, plan 1b's rule. The multiplier is
  applied there and nowhere else.
- **Deterministic rules.** The same hits with the same kinds destroy the same
  cells, in the same order.
- **No number of plan 1b changes.** Plan 1b's D11 bands, lower bounds, tests
  and measured times stay as written. Task 3 shows the cut times unchanged.
- **Frame target:** p95 under 16.7 ms at `--resolution 1600x900` on the
  development machine, rendered, in every M2 bench and every phase of the
  scale bench, as plan 1b's Global Constraints set it. Task 5 measures it.
- **Earlier work keeps working.** Every M1, M2, cube structures and debug
  hangar suite and bench passes. The only checks that may be rewritten are
  those of D10, each named in the evidence. Any other failing check points
  to a bug in the code, not in the check.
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
- **Paths** in the Files sections that start with `game/` are relative to
  `projects/scrap-arena/`. Paths that start with `docs/` are relative to the
  repository root.
- **Commands** run from `projects/scrap-arena/game/`. `godot` stands for
  `<godot-4.8-console-exe>`, the Godot 4.8 console executable on the machine.
  A test runs as `godot --headless --path . -s res://tests/<test>.gd` and
  exits 0 only when every check passes. **The whole suite**, at the end of
  every task (Git Bash):
  `for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > /dev/null || echo "FAIL $t"; done`
  It prints nothing when all pass. `tests/test_stage6.gd` is a known flake on
  the development machine (`cube-structures-1a-handoff.md`, "Checks"): count
  the suite green when that is its only FAIL, and say so in the evidence.
- **The M2 benches**, where a task asks for them, as plan 1b runs them:
  `godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies`,
  the same with `--bench-drive` in place of `--enemies`, and
  `godot --path . --resolution 1600x900 -- --bench-collapse`.
- **Tests follow the repository's pattern** (see
  `tests/test_m2_stage7_support.gd`): `extends SceneTree`, a deferred `_run`,
  `_expect(ok: bool, message: String)` printing `PASS`/`FAIL` lines and
  counting failures, a final `print("<name>: PASS")`, and `quit(0 or 1)`.
  Test pieces are built with `Building.add_piece` from kit types, or from
  copies of them (`duplicate()`) with `cube_health` set where a test needs
  exact losses.
- **Evidence** goes in `projects/scrap-arena/evidence/damage-kinds.md`, one
  section per task: date, machine, engine, source revision, commands and raw
  results. Native captures are made with the `gameplay-visual-review` skill
  and saved as
  `workspace/2026-12-25_scrap-arena/captures/damage-kinds-*.png`. Every task
  ends with a **Result** line under it in this plan and a commit.
- **Repository content in English**, with no volatile totals in prose.

## Review Focus

These conditions follow from the design, but no test of a single rule would
catch them. Each has its test in the task named.

1. **The leftover is in the hit's units.** A hit that destroys a weak cube
   carries on with what the cube did not use, and the next cube applies its
   own multiplier. A hit is never multiplied twice, and never by the first
   cube's material for the rest. Test in Task 2.
2. **A default is shots everywhere.** Every call that passes no kind (old
   code, tests, benches) deals shots, and shots are ×1 on every structure
   material. So nothing that existed changes, apart from D10's checks. Tested
   by the whole suite in every task, and by
   `_check_shots_take_exactly_what_they_took_before` in Task 2.
3. **D11 holds.** Every weapon in the data and the ram cut D11's columns in
   the same shots, blows and seconds as plan 1b's Task 2 measured. Test in
   Task 3.
4. **The kind travels with the projectile.** Two projectiles of different
   kinds in flight at once each deal their own kind, even after the pool
   swaps entries on removal (`_remove_at`). Test in Task 3.
5. **The effect never lies.** The step shown is the step dealt: the same
   material lookup, for the cube that was hit. On the ground and on robots it
   is today's effect. Test in Task 4.

---

### Task 0: Reconcile with plan 1b

Plan 1b may change after this plan is written. Before any code, this plan is
checked against it as it ended, so no task builds on an interface that does
not exist.

**Files:**
- Modify: `docs/scrap-arena/damage-kinds-plan.md` (this plan)

- [ ] **Step 1:** Read plan 1b, its evidence (`cubes-stage-2.md`) and its play
  test. For each of A1 to A9, write under it the plan 1b interface that
  provides it (names and signatures), or "does not hold" with what plan 1b
  does instead.
- [ ] **Step 2:** Update every task step that names an A point to use plan
  1b's names. Where a point does not hold, change the task to what plan 1b
  provides, as long as no test of the coverage table loses what it checks.
  If a coverage test can no longer be written as it stands, stop and ask the
  game designer in the issue. The design does not change in this task.
- [ ] **Step 3:** If plan 1b's play test changed a cube health or a D11 band,
  note it here. The multipliers stand; Task 3 compares with the bands and
  times as plan 1b left them.
- [ ] **Step 4:** Run D10's grep, and list the checks it finds under D10.
- [ ] **Step 5:** Commit `Reconcile the Scrap Arena damage kinds plan with cube structures plan 1b`.
  This task has no evidence file. Its Result line names the A points that
  changed.

**Result:**

---

### Task 1: The kinds and the table

**Files:**
- Create: `game/scripts/damage_kind.gd` (`class_name DamageKind`)
- Modify: `game/scripts/structures/piece_type.gd` (`CUBE_RESISTANCE`)
- Test: `game/tests/test_kinds_table.gd`

**Interfaces:**
- `DamageKind`, `extends RefCounted`, static only:
  - `enum Kind { SHOTS, BLADES, IMPACTS }`
  - `enum Step { RESISTS, NORMAL, WEAK }`
  - `const MULTIPLIER := {Step.RESISTS: 0.5, Step.NORMAL: 1.0, Step.WEAK: 2.0}`
  - `static func multiplier(kind: Kind, material: StringName) -> float`: the
    table's entry, 1.0 when the table holds none (a material not listed,
    `&""`, `ImpactEffects.ROBOT`).
  - `static func step(kind: Kind, material: StringName) -> Step`: the step
    whose multiplier that is.
  - `static func from_name(name: String) -> Kind`, for D9's option: `shots`,
    `blades`, `impacts`; anything else fails loudly.
- `PieceType.CUBE_RESISTANCE`, only the pairs that are not normal (design,
  section 2):

  | Material | Shots | Blades | Impacts |
  |---|---|---|---|
  | `wood` | | 2.0 | |
  | `brick` | | 0.5 | 2.0 |
  | `concrete` | | 0.5 | |
  | `steel` | | 0.5 | |
  | `rubber` | | 2.0 | 0.5 |
  | `asphalt` | 0.5 | 0.5 | |
  | `dirt` | 0.5 | 0.5 | |

  Glass has no row: it takes every kind normally, and breaks at any hit.

- [ ] **Step 1: Write the failing test** `tests/test_kinds_table.gd`:

  ```gdscript
  # Every pair of section 2 of the design: for each material of the table
  # and each kind, multiplier() and step() give the design's letter
  # (R 0.5, N 1, W 2), glass included as N N N.
  func _check_the_table_matches_the_design() -> void

  # Every value in CUBE_RESISTANCE is 0.5 or 2.0: a 1.0 is not written, and
  # nothing else is allowed.
  func _check_only_three_steps() -> void

  # multiplier(SHOTS, m) is 1.0 for every material of PieceType.CUBE_HEALTH
  # except asphalt, the ground's. This is what keeps plan 1b's D11 bands.
  func _check_shots_are_normal_on_every_structure_material() -> void

  # &"", &"robot" and a name in no table take 1.0 from every kind.
  func _check_an_unknown_material_takes_every_kind_normally() -> void

  # Every material named in CUBE_RESISTANCE is in CUBE_HEALTH, or is
  # GroundGrid.DIRT, or is &"rubber" (its health comes with the chains plan's
  # Task 6): a typo in the table fails here.
  func _check_no_row_names_an_unknown_material() -> void

  # from_name maps the three names, and nothing else.
  func _check_the_names_of_the_kinds() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `DamageKind`.
- [ ] **Step 3: Implement** `DamageKind` and `CUBE_RESISTANCE`.
- [ ] **Step 4: Run the test** (`kinds table: PASS`), then the whole suite.
- [ ] **Step 5: Evidence and commit.** Section "The table"; Result line;
  commit `Add Scrap Arena's damage kinds and the material resistance table (damage kinds, task 1)`.

**Result:**

---

### Task 2: Cubes take damage by kind

**Files:**
- Modify: `game/scripts/structures/piece_view.gd` (`damage`, D2)
- Modify: `game/scripts/structures/cube_hits.gd` (`take_hit`, `_deal`)
- Modify: `game/scripts/structures/building_piece.gd` (`take_hit`, D3)
- Modify: the falling part's `take_hit` that plan 1b's Task 4 adds (A3)
- Modify: `game/scripts/robots/robot_body.gd` (`take_hit`: the argument, D5)
- Test: `game/tests/test_kinds_cubes.gd`

- [ ] **Step 1: Write the failing test** `tests/test_kinds_cubes.gd`, in a
  bare world as plan 1b's tests build one, with kit pieces from
  `Building.add_piece`:

  ```gdscript
  # A brick_wall cube takes a blade hit of 10 as 5 and an impact of 5 as 10;
  # a steel_column cube takes a blade hit of 20 as 10. Read with
  # PieceView.health(cell) before and after.
  func _check_a_cube_takes_its_materials_multiplier() -> void

  # A hit of impacts 20 on a brick wall: the entry cube (15, weak: uses 7.5 of
  # the hit) is destroyed and 12.5 goes on, destroying the next brick cube
  # (7.5) and leaving 5 for a third, which keeps 15 - 10 = 5 of its health.
  # The cells destroyed and the health left match these numbers within 0.01.
  func _check_the_leftover_goes_on_in_the_hits_units() -> void

  # A window_wall, whose cubes are brick and glass: a blade hit on a glass
  # cube beside the brick, with damage to spare. The glass breaks, and the
  # leftover goes to the nearest brick cube, which takes it at 0.5: its own
  # material, not the first cube's.
  func _check_a_hole_through_two_materials() -> void

  # A steel cube hit by blades 30 (takes 15), then shots 25: it is destroyed
  # by the second hit, which uses 25 of 25, no more.
  func _check_two_kinds_on_one_cube() -> void

  # For every kit type, a shot of fixed damage at its middle, once with no
  # kind given and once with SHOTS: the same cells go, in the same order,
  # and every cube keeps the same health.
  func _check_shots_take_exactly_what_they_took_before() -> void

  # The same hit on a brick wall by each kind, with damage scaled so it
  # destroys three cubes: the same three cells go, in the same order.
  func _check_the_hole_has_the_same_shape_by_any_kind() -> void

  # The M1 arena's pillar (no cube model, D12) loses the same whole health
  # by every kind.
  func _check_the_m1_boxes_ignore_the_kind() -> void

  # A RobotBody of the vehicle design: a hit of each kind at the same point
  # takes the same health from the same cubes.
  func _check_a_robot_takes_every_kind_normally() -> void

  # A falling part (plan 1b Task 4) hit by impacts on brick loses as a
  # standing piece does.
  func _check_a_falling_part_takes_the_kind() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.** Expected: FAIL on the first
  check (every kind takes as shots), or a parse error on the new argument.
- [ ] **Step 3: Implement** D2, D3 and D5.
- [ ] **Step 4: Run the test** (`kinds cubes: PASS`), then the whole suite.
  Plan 1b's `test_cubes_damage.gd` and `test_cubes_split.gd` must pass
  untouched.
- [ ] **Step 5: Evidence and commit.** Section "Cubes by kind"; Result line;
  commit `Damage Scrap Arena cubes by kind (damage kinds, task 2)`.

**Result:**

---

### Task 3: Each source deals its kind

**Files:**
- Modify: `game/scripts/robots/module_type.gd` (`damage_kind`, D4)
- Modify: `game/scripts/projectile_system.gd` (`spawn`, the kind per
  projectile, `hit_by_kind`, D8)
- Modify: `game/scripts/robots/robot_body.gd` (firing passes the kind)
- Modify: `game/scripts/enemies/enemy_robot.gd` (firing passes the kind)
- Modify: `game/scripts/robots/ram_rule.gd` (`KIND`)
- Modify: `game/scripts/player_robot.gd` (the ram passes `RamRule.KIND`)
- Modify: `game/scripts/structures/falling_piece.gd` (the crush passes
  `IMPACTS`)
- Modify: `game/tests/test_cubes_split.gd` (`_check_each_weapon_cuts_a_column`,
  A6)
- Modify: the checks D10 lists (Task 0, Step 4)
- Test: `game/tests/test_kinds_sources.gd`

- [ ] **Step 1: Write the failing test** `tests/test_kinds_sources.gd`:

  ```gdscript
  # Every ModuleType in data/modules/ of kind WEAPON has damage_kind SHOTS
  # (the list is read from the folder, not written here).
  func _check_every_weapon_in_the_data_deals_shots() -> void

  # Two projectiles in flight at once, one SHOTS and one BLADES, at two
  # brick walls; a third spawned and the first removed in between, so the
  # pool swaps entries: each wall loses by its own projectile's kind.
  # hit_by_kind reports each kind; hit still has its four arguments.
  func _check_a_projectile_carries_its_kind() -> void

  # An enemy (data/enemies/siege_tank.tres) fires at a brick wall: the wall
  # loses as a SHOTS hit of the weapon's damage.
  func _check_enemy_shots_deal_shots() -> void

  # The vehicle rams a brick wall at a set closing speed: the wall's cubes
  # lose RamRule's blow at x2; a concrete wall at x1. The vehicle's own
  # share is as before (D5).
  func _check_a_ram_deals_impacts() -> void

  # A floor slab dropped on a brick wall: the wall loses FallingPiece's crush
  # at x2.
  func _check_a_crush_deals_impacts() -> void

  # A copy of vehicle_gun with damage_kind BLADES on the vehicle, fired at a
  # brick wall: the wall takes blades (x0.5). No other change is needed for
  # a blade weapon to deal blades.
  func _check_a_blade_weapon_needs_only_its_kind() -> void
  ```

  In `tests/test_cubes_split.gd`, `_check_each_weapon_cuts_a_column` passes
  each weapon's `damage_kind` to its shots and `RamRule.KIND` to its blows.
  Its prints and its expectations stay as plan 1b wrote them. Beside it:

  ```gdscript
  # D11 holds (design, section 5): for every weapon that fires and the ram,
  # and each of D11's columns, the shots, blows and seconds dealt with the
  # source's kind equal those dealt as SHOTS. Prints both, and plan 1b's
  # Task 2 evidence's values beside them for the record.
  func _check_the_kinds_leave_the_cut_times_unchanged() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.** Expected: FAIL on the ram, the
  crush and the projectile's kind.
- [ ] **Step 3: Implement** D4 and D8's signal, and the ram's and the crush's
  kind. Then rewrite D10's checks to the kind rule, each with a comment
  naming D10.
- [ ] **Step 4: Run the tests** (`kinds sources: PASS`, `cubes split: PASS`),
  then the whole suite.
- [ ] **Step 5: Evidence and commit.** Section "Sources", with:
  - the cut times of `_check_the_kinds_leave_the_cut_times_unchanged` in a
    table per weapon and column, beside plan 1b's Task 2 values;
  - each D10 rewrite, with what it checked before and what it checks now.

  Result line; commit
  `Give each Scrap Arena damage source its kind (damage kinds, task 3)`.

**Result:**

---

### Task 4: The hit effect shows the step

**Files:**
- Modify: `game/scripts/effects/impact_effects.gd` (`on_hit`, `on_rammed`,
  `RESIST_SCALE`, `WEAK_SCALE`, D7)
- Modify: `game/scripts/arena.gd` (connects `hit_by_kind`, D8)
- Modify: `game/scripts/dev_run_options.gd` (`--damage-kind`, D9)
- Test: `game/tests/test_kinds_effects.gd`

- [ ] **Step 1: Write the failing test** `tests/test_kinds_effects.gd`, with
  `ImpactEffects` in a bare world, reading `active_count_of(kind)` and each
  burst's scale:

  ```gdscript
  # On a brick wall: a SHOTS hit throws today's dust and chips at 1.0; BLADES
  # (resists) dust and chips at RESIST_SCALE and sparks at RESIST_SCALE;
  # IMPACTS (weak) dust and chips at WEAK_SCALE. On a steel column, BLADES
  # throws sparks at RESIST_SCALE only (no second sparks).
  func _check_each_step_has_its_effect() -> void

  # A hit of every kind on the ground (GroundGrid, asphalt) and on a robot
  # throws exactly today's effect.
  func _check_the_ground_shows_no_step() -> void

  # on_rammed on a brick wall shows the weak step, scaled by the blow as
  # today (1 + heavy) times WEAK_SCALE.
  func _check_a_ram_shows_its_step() -> void

  # MAX_HITS_PER_FRAME hits of mixed kinds in one frame start no more bursts
  # of a kind than MAX_PER_KIND: the extra kinds of D7 count against it.
  func _check_too_many_hits_still_cost_no_more() -> void

  # --damage-kind=blades: every weapon of the player's robot deals BLADES for
  # the run; the .tres on disk is unchanged. A bad name fails loudly.
  func _check_the_dev_option_sets_the_players_kind() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.**
- [ ] **Step 3: Implement** D7, D8's connection and D9.
- [ ] **Step 4: Run the test** (`kinds effects: PASS`), then the whole suite.
  `test_m2_stage5.gd`, which checks the effects by surface, passes untouched:
  its hits deal shots.
- [ ] **Step 5: Captures** with the `gameplay-visual-review` skill, in the
  district:
  - the gun on a brick wall as shots, then with `--damage-kind=blades` and
    `--damage-kind=impacts`;
  - the ram into a brick wall.

  Saved as `damage-kinds-brick-<kind>.png` and `damage-kinds-ram-brick.png`.
- [ ] **Step 6: Evidence and commit.** Section "What the player sees"; Result
  line; commit `Show how each Scrap Arena damage kind met the material (damage kinds, task 4)`.

**Result:**

---

### Task 5: The benches and the gate

**Files:**
- Modify: `projects/scrap-arena/evidence/damage-kinds.md`

- [ ] **Step 1:** Run the M2 benches and the scale bench (Global
  Constraints), rendered at 1600 x 900.
- [ ] **Step 2:** Compare each p95 with plan 1b's Task 6 numbers
  (`cubes-stage-2.md`). The gate is p95 under 16.7 ms in each. A rise is
  expected only from the table lookup in `PieceView.damage`. Any rise over
  0.5 ms in a p95 is looked at and explained in the evidence before the task
  ends.
- [ ] **Step 3:** The whole suite, green.
- [ ] **Step 4: Evidence and commit.** Section "Benches"; Result line; commit
  `Measure Scrap Arena's benches with the damage kinds (damage kinds, task 5)`.

**Result:**

---

### Task 6: The owner's play test

The owner plays the district with the kinds. A build of Task 5's commit, with
the command lines to run it:

- the vehicle (key 1) as it is;
- the gun with `--damage-kind=blades`;
- the gun with `--damage-kind=impacts`.

The owner judges:

- **Can the three steps be told apart in a fight?**
  - a blade skidding off steel and concrete;
  - the ram and impact shots tearing brick;
  - shots as today.
- **The two scales** (`RESIST_SCALE`, `WEAK_SCALE`): too faint or too loud.
- **That nothing else changed:** shooting and ramming concrete and steel feel
  as in plan 1b's play test.
- **The table itself**, now that it can be seen. Any change to a pair is the
  owner's, and is written into section 2 of the design and into
  `CUBE_RESISTANCE`.

- [ ] **Step 1:** Prepare the build and the command lines in the evidence,
  section "Play test".
- [ ] **Step 2:** The owner plays and answers. Record the answers word for
  word, with the date.
- [ ] **Step 3:** Apply any change the owner asks for, with its test, or open
  an issue for it if it is larger than a value.
- [ ] **Step 4:** Commit `Record the owner's play test of Scrap Arena's damage kinds (damage kinds, task 6)`.

**Result:**
