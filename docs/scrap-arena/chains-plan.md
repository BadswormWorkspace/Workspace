# Scrap Arena chain reactions on cube structures Implementation Plan

> **Status: rewritten for cube structures, not started.** On 2026-12-28 the
> owner approved `docs/scrap-arena/destructible-world-design.md`, which makes
> building pieces cube grids and runs the chains design's part 1 as its own
> part 2, "Chains on cubes". This plan was rewritten for it the same day
> (issue #9). It runs once cube structures part 1 is done, plan 1b included,
> and the owner has played it: that design's constraints say the owner plays
> each part before the next part's code starts. Task 0 reconciles this plan
> with plan 1b before any code. The piece-based plan it replaces is in this
> file's history.
>
> **Updated on 2026-12-30 for the damage kinds** (issue #72): the damage kinds
> plan (`docs/scrap-arena/damage-kinds-plan.md`) runs before this one, in the
> owner's code order (`projects/scrap-arena/direction.md`, "The code order"),
> so the blast deals impacts and fire has no kind from this plan's first task.
> What this plan takes from it is listed once, under "Assumptions on the
> damage kinds plan" (K1 to K5), and Task 0 checks it as built.
>
> **Checked against the code at `8a6e9e3`** on 2026-12-31 (issue #177), with
> plan 1b's Tasks 1 to 5 merged, the explosion's effect and sound in the game
> (#100), and the decisions taken since. The blast's numbers were computed on
> the real pieces: `projects/scrap-arena/evidence/chains-plan-check-177.md`.
> What waits is named where it matters: the damage kinds (K1 to K5, not
> built), plan 1b's Task 6 and final fixes (#61, #63), and the stand-ins
> (`65-stand-ins`).
>
> **The blast is built before this plan** (owner, 2026-12-31): the cannon's
> explosive shell comes first, and `docs/scrap-arena/explosive-shell-plan.md`
> (#235, code #243) builds this plan's `Explosion`, `Reaction` and
> `Reactor.blast_at` for it. Task 2 here extends them. See "What has changed
> around this plan".

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Building pieces, props and modules react as inert, explosive or
flammable, so one action by the player can set off a chain (a fall onto an
explosive, a blast that lights a fire, a fire that sets off a second
explosive), with every link tracked to the chain and the owner that started it.
Blasts damage every cube in their radius and dig bowls, and pieces that split
keep their reaction in every part.

**Architecture:** Approach A of the chains design, on cube structures.
Reactions are data (`Reaction` resources on `PieceType` and `ModuleType`). One
`Reactor` node per level keeps the reactive pieces, each piece together with
the parts it splits into, runs fuses and fires, and applies explosions as a
computed rule. A blast reads the cubes standing in its radius, counts for each
one the standing cubes between it and the centre, and then damages them all
through the per-cube damage of plan 1b, as the crush and the ram do. A static
`Chains` context carries who started an action through every synchronous
consequence. Asynchronous consequences (falling parts, fuses, fires) store
their chain and run under it.

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics), Blender 5.3 driven by
Python scripts.

**Execution:** subagent-driven, chosen by the owner on 2026-12-27 for the
piece-based plan and kept. It starts from `concept/scrap-arena` as it stands
once cube structures part 1 is merged and played.

**Spec:**
- `docs/scrap-arena/chains-and-materials-design.md`, part 1, stages 1 to 4.
- `docs/scrap-arena/destructible-world-design.md`, "Part 2: chains on cubes".
  Where the two differ, the second wins.
- **Interfaces built on:**
  - `docs/scrap-arena/cube-structures-plan-1a.md`: `PieceType.cube_model`,
    `cube_cells()`, `cell_center()`, `CELL`, and `PieceView`'s
    `is_standing`, `standing_count`, `cube_transform` and `cube_mesh`;
  - `docs/scrap-arena/cube-structures-plan-1b.md`: the per-cube damage,
    splitting and support. What this plan needs from it is listed once, under
    "Assumptions on plan 1b";
  - `docs/scrap-arena/damage-kinds-plan.md`: the damage kinds and the
    multiplier, built before this plan. What this plan needs from it is
    listed once, under "Assumptions on the damage kinds plan".
- `docs/scrap-arena/weapons-and-damage-design.md`, section 4, "The blast and
  fire of the chains plan": the blast deals impacts, and fire has no kind.

The chains design's part 2 (materials and repair) runs as the destructible
world's part 5 and gets its own plan after the owner's play test of the chains
(Task 8). The chain multiplier, the chain bounty and "How a machine dies" are
part of it. The multiplier the damage kinds plan builds before this plan (K2)
is another thing: what a material does to a kind of damage.

## How numbers are marked

Each number this plan gives is one of three kinds, as in the cube structures
plans:
- **data**: read from the game's data or from a design, with the source cited;
- **measured**: from an evidence file, cited;
- **first value**: the game designer's call, set so the build can start, and
  changed by the owner's play test (Task 8) or by the measurement the task
  names. A distance computed from first values by D8's rule is a first value
  too.

A constant given in a task's Interfaces is a first value unless it is marked
otherwise.

## Coverage of "Part 2: chains on cubes"

| Change in the spec | Task | Tests |
|---|---|---|
| A blast damages every cube within its radius, by distance to that cube, with the linear fall-off | 2 | `_check_the_fall_off`, `_check_each_cube_loses_its_own_share` |
| Standing cubes between the blast and a cube shield it, so a blast digs a bowl into a building | 2 | `_check_cubes_behind_standing_cubes_take_less`, `_check_a_blast_digs_a_bowl`, `_check_the_blast_does_not_depend_on_order` |
| ... and into the ground from part 3 | not in this plan | Part 3 is built in the proving city, after this plan. Task 2's per-cube pass reads cube centres and deals damage per cube, with nothing specific to pieces, so the ground joins the same blast there. |
| Reactions stay on the piece type, every cube shares its piece's reaction, and a part keeps it | 4 | `_check_a_split_explosive_is_one_thing`, `_check_every_part_keeps_the_reaction` |
| An explosive goes off when its piece's cubes fall below a share given in its reaction (half unless its reaction says otherwise, D12) | 2, 4 | `_check_the_share_sets_off_the_fuse`, `_check_the_share_counts_every_part` |
| ... or when it catches fire | 2, 3 | `_check_a_blast_sets_off_what_it_reaches`, `_check_an_explosive_beside_a_fire_blows` |
| Fire burns a piece and its parts, piece by piece, not cube by cube | 3, 4 | `_check_fire_is_one_state_per_piece`, `_check_burning_wears_every_cube_down_together`, `_check_a_burning_piece_that_splits_burns_in_every_part` |
| The chains plan is rewritten for cube structures before it runs | this document, Task 0 | the reconciliation in Task 0 |
| The blast deals impacts, through each cube's material (weapons and damage design, section 4) | 2, 6 | `_check_the_blast_deals_impacts`, `_check_a_blast_reaches_brick_as_the_design_says` |
| Fire has no kind (the same section) | 3 | `_check_fire_takes_no_kind` |
| Wood and rubber take the kinds as the design's table gives them (damage kinds plan, "What this plan leaves for the chains plan") | 6 | `_check_wood_and_rubber_take_their_kinds` |

## Decisions this plan takes

The spec leaves these open. Each is the game designer's call, a first value or
rule the owner can overturn at the play test (Task 8). Tasks refer to them by
their letter.

- **D1. Shielding compounds per cube.** Each standing cube on the line from
  the blast's centre to a cube halves what that cube takes
  (`SHIELD_SHARE = 0.5` per cube; 0.9 for a brick cube, for the cubes of
  buildings only, since #337: `brick-and-sheet-metal-design.md`). The chains
  design halves the damage behind a wall. A wall is now cubes, so one 0.5 m
  layer halves and two layers
  quarter. This gives the bowl the spec describes. As a result, a storage
  tank's blast cuts a wall one cube thick wide open, but cuts a 1 m concrete
  pillar through only within about 1 m of the tank's side. The owner judges
  this at the play test.
- **D2. Distance is to the cube's centre.** Shielding is counted against the
  cubes standing when the blast starts, before any of its damage lands. The
  result does not depend on the order in which cubes are visited.
- **D3. A blast lights what it reaches.** An explosive with a standing cube in
  a blast's radius catches fire and so starts its fuse ("or when it catches
  fire"). A flammable one catches fire, as the chains design says. This keeps
  tanks in each other's radius going off together, as in the piece-based
  plan. Through damage alone, steel cubes at the edge of a radius would rarely
  fall below the share.
- **D4. Robots take a blast as a hit.** A robot in the radius takes one
  `RobotBody.take_hit` at its point nearest the centre. The robots' hole rule
  (`HoleRule`) spreads it, with D1's shielding counted on that line.
  Applying the fall-off to every robot cube would deal it once per cube. With
  robot cubes at 30 health (`ModuleType.cube_health`), a machine anywhere in
  a blast would be shredded.
- **D5. A split explosive is one thing.** A reactive piece and every part it
  splits into share one state, one chain, one fuse and one fire. The share
  that sets off its fuse is the standing cubes of all its parts over its
  cubes as built. When it explodes it makes one blast, at the centre of the standing
  cubes of its largest part (most standing cubes, the lowest part order on
  ties), and every cube of every part is destroyed.
- **D6. Fire wears every cube down together.** Each fire tick, every standing
  cube of a burning piece's parts loses the same share of its own maximum
  health. An undamaged flammable piece burns through all at once. One that
  shots have already dug may split while it burns.
- **D7. A break link is per piece, not per cube.** A consequence links
  `&"break"` when it splits a piece or destroys its last standing cube, at
  most once per piece per consequence. Destroying cubes is never a link by
  itself, so a blast that digs a bowl does not add a link for every cube.
  Nor is a part that breaks because it landed hard ("What has changed around
  this plan").
- **D8. Blast numbers are per cube.** The first values of Tasks 2 and 6 are
  set against the cube health of the destructible world's part 1 (data,
  `destructible-world-design.md`, part 1: glass 1, wood 10, brick 15,
  concrete 25, steel 40), divided by the material's multiplier for impacts
  (first values: the resistances are the game designer's call in
  `weapons-and-damage-design.md`, section 2; D10).
  - **The centre is inside the explosive** (D5), so its own half width comes
    off the reach. A storage tank's side is 3 m from its centre (data, 6 m
    wide). At the first numbers given here, radius 8 and damage 60, its blast
    left a concrete wall 2 m from its side whole (worked out,
    `chains-plan-check-177.md`).
  - **So the storage tank has radius 11 and damage 80** (first values, Task
    2's `storage_tank` reaction). They give past its side the reach the first
    numbers gave from its centre. From the centre, it destroys unshielded
    concrete cubes out to about 7.6 m and steel cubes out to about 5.5 m,
    where impacts are normal, and brick cubes out to about 10.0 m, where they
    are weak (effective health 7.5). From its side, take 3 m off each.
  - What stands 2 m from its side, 5 m from the centre, takes about 44, just
    under a cannon shot's 45 (worked out; data, `heavy_cannon.tres`).
  - These distances are first values: computed from those first values by
    `damage x (1 - distance / radius) >= effective health`, the rule the
    design's section 4 uses, and they change with them.
- **D9. Modules keep the robots' rule.** An explosive module starts its fuse
  when the module is destroyed (its `RobotModule.State`), not by D5's
  share. Part 2 of the spec speaks of pieces, and modules already have a
  destroyed state.
- **D10. The blast deals impacts** (weapons and damage design, section 4).
  Each cube's share, after D1's shielding, goes through
  `PieceView.damage(cell, amount, DamageKind.Kind.IMPACTS)` (K1, K2), so its
  material's multiplier applies last: shielding comes first, then the
  material. Impacts are normal on concrete and steel, weak on brick (x2) and
  resisted by rubber (x0.5); glass and wood take them normally (first values:
  the game designer's call in `weapons-and-damage-design.md`, section 2,
  which takes only the cube health from its source). A robot takes
  its hit (D4) with `DamageKind.Kind.IMPACTS`, which it takes normally (K4).
  `Explosion.damage_at` stays the amount before the material: it knows no
  material.
- **D11. Fire has no kind** (the same section). A burning cube's loss (D6)
  and a robot's heat (Task 3) pass no kind, so they take the default, shots
  (K3). Shots are x1 on every material a piece can have (the design's
  section 2), which the damage kinds plan's Task 1 checks
  (`multiplier(SHOTS, m)` is 1.0 for every material of
  `PieceType.CUBE_HEALTH`). So a burn takes exactly its share of the cube's
  maximum health, and no material counts twice. If a material that can burn
  is ever given a step other than normal against shots, fire needs a path of
  its own: `_check_fire_takes_no_kind` fails first.
- **D12. The share is set by the time it takes to shoot.** The spec's half is
  the default. It does not suit a large explosive: half of a storage tank is
  421 cubes, at least 1486 shots of the vehicle's gun, almost five minutes of
  fire (worked out, `chains-plan-check-177.md`). So the storage tank's fuse
  starts below 0.99 (owner, 2026-12-31, nora-game-designer's chat): 9 steel
  cubes gone, a hole about 1.5 m across, 7 s of the vehicle's gun. Asked
  whether a tank should go off after about 7 s of fire, about 13 s, or never
  by shooting, the owner answered "sparando 7" ("by shooting, 7"), then
  "dipende da con cosa si spara" ("it depends on what you shoot with"). The
  share does both: it counts cubes, not seconds, so each weapon takes its own
  time. The heavy cannon starts the fuse with one shell, because a blast
  lights the explosives it reaches (D3). Solid shot, which comes back beside
  the shell with `ammunition-plan.md`, takes 10.5 s (same evidence).
  A drum's fuse starts at its third cube gone, 12 shots (Task 6, first
  value).

## Assumptions on plan 1b

Each point names the interface of plan 1b that gives it, as it is at
`8a6e9e3`, and every task names the point it uses as B1 to B8. **Task 0 checks
each one again** once #61, #63 and the stand-ins are merged. Paths are under
`game/scripts/structures/`.

- **B1. Per-cube damage.** Holds: `damage_cell(cell, amount, push :=
  Vector3.ZERO) -> float`, on `BuildingPiece` and on `FallingPiece`, returns
  what it took. The kind is its last argument once the damage kinds are built
  (K2). A cube's health is `PieceView.health(cell)`, its maximum
  `PieceType.cube_max_health(cell)`.
  - **A fragment's speed is fixed.** `push` gives only the direction:
    `CubeHits.throw` sends every fragment off at `RobotBody.FRAGMENT_SPEED`
    (3 m/s). This plan keeps it so.
- **B2. Damage in a batch.** Holds: `Building.batch(action)`. Inside it the
  cubes go at once, and splitting, falling, breaking and fragments wait for
  the end of the outermost batch, in the same call. A batch throws at most
  `CubeFragment.MAX_ALIVE` fragments.
  - **So a batch goes inside `Chains.run`, never the other way round**, or its
    consequences would run with no chain. And two actions that must be told
    apart as direct or not need a batch each.
- **B3. One identity across parts.** Holds: `origin_id`, on `BuildingPiece`
  and on `FallingPiece`, is the `piece_id` of the piece as built. **It is
  unique in its `Building` only**, so the identity is the building and the
  `origin_id` together. `Building.piece_split(piece, parts)` reports standing
  parts. `Building.pieces_fell(bodies)` reports what the support pass lets
  fall, a knocked-over prop included, and also the new parts of a body that
  had already fallen and came apart.
- **B4. Parts are pieces.** Holds: a standing part is a `BuildingPiece`; a
  falling or settled one is a `FallingPiece` with its `cubes`, which shots
  still dig.
- **B5. Standing cubes can be read.** Holds: `cubes.standing_cells()` of a
  piece or a body. A cube's centre in the world is the holder's
  `global_transform * PieceType.cell_center(cell, type.size)` (the type is
  `cubes.type`), and its box in the holder's space is `PieceType.CELL` across
  that centre. `cubes.cell_bounds()` is the box round them all, for a quick
  test.
  - `Building.get_pieces()` lists the standing pieces. **No call lists every
    fallen one:** `Building.get_falling()` leaves out those settled or held on
    a robot. Task 2 adds `Building.get_fallen()`, every body that fell and is
    still there.
  - A piece of the M1 arena's house has no `cubes`. A blast and a fire leave
    it alone, and nothing in that arena reacts.
- **B6. Crush and ram on cubes.** Holds: `FallingPiece._physics_process` deals
  the crush through `take_hit` and then emits `struck(position, damage)`, for
  strikes from `MIN_CRUSH_SPEED` on, on the ground too. Light props are
  knocked over whole (`RamRule`, `Building.knock_over`). `PlayerRobot._ram`
  strikes robots, standing pieces and settled parts.
- **B7. Last cube gone.** Holds: `Building.piece_broken(piece)` for a standing
  piece, `Building.part_broken(body)` for a fallen one, each just before the
  node is freed. `Building.break_piece(piece, push)` destroys a standing piece
  whole. A fallen one has no such call: destroy its cubes with
  `damage_cell(cell, INF, push)` in one batch.
- **B8. Retired.** `PieceType.fragments` and the pre-cut fragments are gone.
  `PieceType.health_per_cubic_metre` stays for the M1 boxes only. No task here
  uses them.

## What has changed around this plan

Built or decided since it was written, and what each asks of it:

- **The cannon's shell explodes, whoever fires it** (owner, 2026-12-31;
  `explosive-shell-plan.md`), and it is built before this plan. So:
  - `reaction.gd`, `explosion.gd`, `reactor.gd` and `Building.get_fallen()`
    exist when Task 2 starts. `Reaction` holds the three blast numbers, and
    `Reactor` has `watch_building` and `blast_at`, which is Task 2's blast
    steps 2 and 3. Task 2 adds the rest to them, and the fuse calls
    `blast_at` too: there is one blast.
  - **A shell's blast is part of the shot.** Task 1 runs it in the same
    `Chains.run(..., true)` as the hit, so what it breaks is no link, and it
    links no `&"explode"`. What it sets off, or lets fall, is a link. The fuse
    calls `blast_at` with `Chains.direct` false.
  - **A shell sets off what it reaches** (D3), once Task 2 moves step 4 ("Set
    off") into `blast_at`: one shell within 2 m of a storage tank or a drum
    starts its fuse, and lights what is flammable. An enemy's shell does the
    same, under an enemy chain.
- **The explosion can already be seen and heard** (#100):
  `ImpactEffects.blast(at, of_steel)` plays `scenes/effects/blast.tscn`, its
  sound and the camera's shake, for this plan's reactor to call. Task 2 uses
  it instead of making its own.
- **Audio is in the game** (owner, 2026-12-30,
  `projects/scrap-arena/direction.md`, "Audio and effects, 2026-12-30"). The
  rule that kept it out of this plan is gone. Two sounds are missing: the
  fuse's hiss (Task 2) and the fire (Task 3). The owner chose both on
  2026-12-31 (#181), and the audio role prepares the files. The fire is a loop,
  which `ImpactSounds` cannot play yet: it has single takes only, so Task 3
  adds the start and the stop.
- **A landing does not throw a part up** (#162,
  `landing-damage-design.md`, D9c). A part that a blast sends up keeps the
  speed the blast gave it. Whichever of the two is built second makes the
  blast's push known to that limit.
- **A hard landing breaks the part** (#163, the same design, D9b), some
  physics frames later. **That is no link of the chain** (D9b): otherwise one
  collapse would raise the multiplier and the bounty once for every floor. The
  parts it breaks into keep the part's chain, so what they strike is still a
  link (Task 1). An explosive part does not break: its fuse starts (Task 4).
- **A disarmed enemy rams** (`disarmed-enemy-design.md`). Its ram starts an
  enemy chain, as its shots do: whichever of the two is built second passes
  `Chains.owner_of(self)` where Task 1 passes `PLAYER`.
- **Stand-ins** (`cube-structures-plan-1c.md`, "What this plan leaves for the
  chains plan"), once merged. They stand in the scale bench only, not in the
  district. Task 2 then replaces `StandInField.BLAST_AND_FIRE_MARGIN` with the
  largest blast radius plus the largest spread radius of `data/reactions/`,
  and a blast or a fire calls `make_real_within` before it reads its cubes.
- **What tore a module off** decides whether it falls as salvage or as metal
  (`chains-and-materials-design.md`, "How a machine dies"), and rubble
  remembers its chain ("Chain bounty"). Both are part 5's to build. This plan
  leaves them what they need: damage by a blast or a fire always runs inside
  the `Reactor`, and always inside `Chains.run`.

## Assumptions on the damage kinds plan

The damage kinds plan (`docs/scrap-arena/damage-kinds-plan.md`) is written,
and is built before this plan, in the owner's code order. None of it is in the
code at `8a6e9e3`, so every K point waits for it. Its names below are as that
plan writes them, after its own check against the code (#170). Every task
names the point it uses as K1 to K5.
**Task 0 checks each one against the code as built** and updates this
section and the tasks that name it.

- **K1. The kinds.** `DamageKind.Kind { SHOTS, BLADES, IMPACTS }`, with the
  multipliers 0.5, 1 and 2 and `DamageKind.multiplier(kind, material)` (its
  Architecture).
- **K2. One funnel.** `PieceView.damage(cell, amount, kind := SHOTS)` is the
  one place a kit cube loses health. It applies the cube's material
  multiplier and returns what it used in the hit's units (its D2). The
  `damage_cell` of a piece and of a falling part takes the kind last and
  passes it on. The resistances are `PieceType.CUBE_RESISTANCE`, beside
  `CUBE_HEALTH` (its D1).
- **K3. The default is shots.** Every `take_hit` gains a last argument,
  `kind := DamageKind.Kind.SHOTS`; a caller that passes none deals shots (its
  D3).
- **K4. Robots take every kind normally.** `RobotBody.take_hit` takes the
  kind and ignores it, and `damage_cube` is unchanged (its D5).
- **K5. The sources carry their kind.** `ProjectileSystem.spawn` stores each
  projectile's kind and passes it to `take_hit`; the ram passes
  `RamRule.KIND`, impacts; a falling piece's crush deals impacts (its D4 and
  Task 3). This plan's Task 1 wraps those calls in a chain and keeps the kind
  they pass.

## What stays open after the damage kinds

- **First values, judged at the play test (Task 8):** the reactions of Tasks 2
  and 6, the brick radii they now give (D8, D10), and the resistances of the
  damage kinds plan as built.
- **The hazard band's material** is settled for health, not for resistances:
  Task 6, "A band cube is steel, for damage".

## Not in this plan

- The ground as a blast target, and blasts that dig hollows. That is part 3,
  in the proving city (see the coverage table).
- Networks (power, gas, oil) and their links. That is part 4.
- Materials, mounds, how a machine dies, the chain multiplier and bounty, and
  repair. That is part 5, which is the chains design's part 2.

## Global Constraints

- **Engine and tools.** Godot 4.8, GDScript, Jolt; Blender 5.3 driven by
  Python scripts. Editable sources (`.py`, `.blend`) sit next to their exported
  models. Nothing paid or generated.
- **The cel look** of `workspace/2026-12-25_scrap-arena/m2-design.md`, with
  dark outlines on the new props too. Cubes show only where things break.
- **One destruction rule:** blast and burn damage reach a piece's cubes through
  B1 and K2, with the blast's kind (D10) or none (D11), and a robot's through
  `RobotBody.take_hit` (D4) or `damage_cube` (a module's own burning, Task 5).
- **Deterministic chain rules:** no `randf` or chance anywhere in reactions,
  fuses, fire, blasts or chain tracking. A blast's outcome does not depend on
  the order of nodes or cubes (D2). Jolt's own motion is left as it is.
- **Robots stay character bodies** (`RobotBody` extends `CharacterBody3D`).
- **Frame time:** p95 under 16.7 ms at 1600 x 900 on the development machine
  while the district's largest setup goes off, every effect on.
- **Earlier work keeps working.** Every M1, M2 and cube structures test and
  bench keeps passing. The only exceptions are spots moved by the district's
  new layout (Task 7): a test may change where it stages things, never what it
  checks.
- **Audio is in.** An explosion sounds through `ImpactEffects.blast`. A sound
  that has no file yet is wired by name in `ImpactSounds`, which stays silent
  without it, and is never a reason to hold a task back.
- **Repository content in English.** No volatile totals in prose.
- **Branch.** Each task, or the whole plan, is a studio issue. Its branch is
  `<issue-number>-<slug>` from `concept/scrap-arena`, with
  `git config branch.<branch>.parent concept/scrap-arena`, in the
  implementer's own worktree (`studio/README.md`). The pull request goes to
  `concept/scrap-arena`, and the owner merges.
- **Commits** by exact path only: `git add -- <paths>`, then
  `git commit -- <paths>`. The owner keeps unrelated entries staged, so a
  plain `git commit` is never
  used. `workspace/workspace.json` is never committed. Every new script's
  `.uid` file, made by the import, is committed with the script.
- **Paths** in the Files sections that start with `game/` or `art/` are
  relative to `projects/scrap-arena/`; paths that start with `docs/` are
  relative to the repository root.
- **Commands** run from `projects/scrap-arena/game/`. `godot` stands for
  `<godot-4.8-console-exe>`, the Godot 4.8 console executable on the machine,
  and `blender` for `<blender-5.3-exe>`, the Blender 5.3 executable.
  A test runs as `godot --headless --path . -s res://tests/<test>.gd` and exits
  0 only when every check passes. **The whole suite**, run at the end of every
  task:
  `node tests/run_tests.mjs`, with `GODOT` naming the Godot executable. It also fails a
  file whose output has a script error (issue #62).
  It names each file that fails. `tests/test_stage6.gd` is a known flake on
  the development machine (`cube-structures-1a-handoff.md`, "Checks"): count
  the suite green when that is its only FAIL, and say so in the evidence.
- **Tests follow the repository's pattern** (see `tests/test_m2_stage7_support.gd`):
  `extends SceneTree`, a deferred `_run`, `_expect(ok: bool, message: String)`
  that prints `PASS`/`FAIL` lines and counts failures, a final
  `print("chains stage <n>: PASS")`, and `quit(0 or 1)`.
- **Test pieces** come from the kit (for example a copy of `brick_wall`,
  `concrete_pillar` or `storage_tank`) or, where a check needs a size the kit
  does not have, from `cube_box(id, size, surface, material)`, a helper of
  `game/tests/chains_pieces.gd` that Task 1 makes. It packs a `cube_model` of
  plain cubes in code; `evidence/chains-plan-177/probe.gd` shows it working,
  with a material the game does not have yet. `pillar` has no cubes. Where a
  test needs exact losses it gives the copy a
  cube health high enough that nothing is destroyed (B1). Where it needs a
  real outcome it keeps the kit's materials.
- **Every task closes the same way:**
  - an evidence file `projects/scrap-arena/evidence/chains-stage-<n>.md` on
    the pattern of `evidence/m2-stage-4.md`: date, machine, engine, source
    revision, commands, raw results, and native captures made with the
    `gameplay-visual-review` skill, saved as
    `workspace/2026-12-25_scrap-arena/captures/chains-stage-<n>-*.png`;
  - a **Result** line under the task in this plan;
  - a commit.

## Review Focus

These conditions are implied by the spec, but no feature test of a single
rule would catch them. Each has its test in the task named.

1. **Explosives in each other's radius.** Each explodes exactly once, with no
   recursion and no second explosion from a blast reaching its own source.
   Test in Task 2.
2. **Damaging an explosive whose fuse already runs.** Digging it further, even
   down to its last cube, neither restarts nor doubles the fuse. It explodes
   once, at the first fuse's end, where its last cubes stood. Test in Task 2.
3. **A blast is order-free.** The same blast against the same cubes destroys
   the same cubes and leaves the same health, whatever order the pieces and
   cubes are visited in (D2). Test in Task 2.
4. **A bowl is one break, not hundreds.** A blast that destroys many cubes of
   one piece and splits it adds one `&"break"` link for that piece (D7). Test
   in Task 2.
5. **Restart in the middle of a chain.** R, or a design key, while fuses run
   and fires burn leaves no fuse, fire, flame effect or chain behind, and the
   next run starts with no chain. Test in Task 3.
6. **The workshop opens while something burns.** The reactor pauses: no heat
   on the robot being edited, no fuse running out. It resumes with the next
   wave. Test in Task 3.
7. **An explosive that splits while its fuse runs.** It stays one thing: one
   fuse, one blast, and every part's cubes destroyed (D5). Test in Task 4.
8. **A reactive thing freed while its fuse runs or it burns** (a restart, a
   part freed by its building). It is dropped without an error and without
   exploding. Test in Task 4.

---

### Task 0: Reconcile with plan 1b and the damage kinds

B1 to B8 were checked at `8a6e9e3`. The damage kinds are built before this
plan runs, and plan 1b's last fixes and the stand-ins are still to be merged.
Before any code, this plan is checked against all of them, so no task builds
on an interface that does not exist.

**Files:**
- Modify: `docs/scrap-arena/chains-plan.md` (this plan)

- [ ] **Step 1:** Read what plan 1b, #61, #63 and `65-stand-ins` changed since
  `8a6e9e3`. Correct each of B1 to B8 that no longer holds, and each entry of
  "What has changed around this plan" that has been built since.
- [ ] **Step 2:** Update every task step that names a B point to use plan
  1b's names. Where a point does not hold, change the task to what plan 1b
  provides, as long as no test of the coverage table loses what it checks.
  If a coverage test can no longer be written as it stands, stop and ask the
  game designer in the issue. The design does not
  change in this task.
- [ ] **Step 3:** Do the same for K1 to K5 against the damage kinds as built
  (the code and `evidence/damage-kinds.md`): their names, their signatures,
  and where the multiplier is read.
- [ ] **Step 4:** Check the decisions D1 to D12 against the owner's play test
  of part 1 (its evidence) and of the damage kinds, if one was made. A
  number or rule the owner set there, such as a cube health or a resistance,
  replaces the first value here.
- [ ] **Step 5:** Commit `Reconcile the Scrap Arena chains plan with cube structures plan 1b and the damage kinds`.
  This task has no evidence file. Its Result line names the B and K points
  that changed.

---

### Task 1: Chains: who started what

Every action carries a chain. A player shot or ram starts a player chain, an
enemy shot an enemy chain, and the consequences (parts that fall, pieces split
or destroyed by a falling part, enemy modules destroyed by them) are links of
the chain that caused them. Direct shots and rams are never links, and neither
is a destroyed cube by itself (D7).

**Files:**
- Create: `game/scripts/chains/chains.gd`
- Create: `game/tests/chains_pieces.gd` (`cube_box`, the Global Constraints)
- Modify: `game/scripts/projectile_system.gd` (`_apply_hit`, a new
  `chain_owner`)
- Modify: `game/scripts/player_robot.gd` (`_ram`)
- Modify: `game/scripts/structures/falling_piece.gd` (a `chain` field; the
  crush in `_physics_process`, B6)
- Modify: `game/scripts/structures/building.gd` (where a piece splits or
  loses its last cube, B3 and B7: `_after_change`, `_broken`,
  `_after_fall_change`, `_part_broken`; where parts fall, `_collapse`)
- Modify: `game/scripts/robots/robot_body.gd` (`_destroy_module`)
- Modify: `game/scripts/arena.gd` (`_ready`, `_projectiles_for`)
- Test: `game/tests/test_chains_stage1.gd`

(All paths in this plan are under `projects/scrap-arena/`.)

**Interfaces:**
- Consumes: B3, B6, B7.
- Produces, in `chains.gd`:
  - `class_name Chains extends RefCounted`
  - `enum Owner { NONE, PLAYER, ENEMY }`
  - `class Chain extends RefCounted` with `var id: int`, `var owner: Owner`,
    `var links: Array[StringName]` (link kinds in order)
  - `class Events extends RefCounted` with
    `signal linked(chain: Chain, kind: StringName, at: Vector3)`
  - `static var current: Chain` (null outside any action) and
    `static var direct := false`
  - `static var events := Events.new()`
  - `static func start(owner: Owner) -> Chain`
  - `static func run(chain: Chain, action: Callable, is_direct := false) -> void`:
    sets `current` and `direct`, calls `action`, restores both. Nested runs
    restore the outer values.
  - `static func link(kind: StringName, at: Vector3) -> void`: appends to
    `current.links` and emits `events.linked`. It does nothing when `current`
    is null.
  - `static func link_once(kind: StringName, key: Array, at: Vector3) -> void`:
    as `link`, at most once per `kind` and `key` within the outermost `run`
    in progress. The key is the piece's identity of B3, `[<the building's
    instance id>, origin_id]`: two buildings give their pieces the same ids.
    This is how D7 holds.
  - `static func owner_of(robot: RobotBody) -> Owner`: PLAYER for a
    `PlayerRobot`, ENEMY for an `EnemyRobot`, NONE otherwise
  - `static func reset() -> void`: clears `current`, `direct`, the
    `link_once` keys and the id counter
  - link kinds: `&"fall"`, `&"break"`, `&"module"`, and in later tasks
    `&"explode"` and `&"ignite"`
- Produces: `ProjectileSystem.chain_owner: Chains.Owner` (default PLAYER);
  `FallingPiece.chain: Chains.Chain`.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage1.gd`.

  A helper `_bare_world() -> Node3D` adds a `Node3D` to the root with a
  `StaticBody3D` floor (a 100 x 1 x 100 m box on `Layers.WORLD`, top at y = 0)
  and returns it. Pieces are built with `Building.add_piece` from piece types
  with cube models, as the Global Constraints say.

  ```gdscript
  # A player chain started by shots: the pillar they cut through is no link;
  # its upper part and the slab it held fall as "fall" links of one chain.
  func _check_shots_start_a_player_chain() -> void:
      # pillar 1 x 4 x 1 on the floor, slab 4 x 0.5 x 4 on it, centred
      # (both from cube_box).
      # A ProjectileSystem (chain_owner left at PLAYER) fires at the pillar's
      # middle until it splits.
      # expect: one chain, owner PLAYER; its links are all &"fall", one for
      # the pillar's upper part and one for the slab; no &"break"

  # The same with chain_owner = ENEMY and Layers.ENEMY_SHOTS: one ENEMY chain.
  func _check_an_enemy_shot_starts_an_enemy_chain() -> void

  # A slab falling from 4 m onto a one-cube glass box (health 1) destroys it:
  # a "break" link of the chain that let the slab fall, after its "fall".
  func _check_a_crush_is_a_link_of_the_falling_parts_chain() -> void
      # the pillar is cut by B1 damage inside Chains.run(start(PLAYER), ..., true)
      # expect the links to end with [&"fall", &"break"]

  # D7: inside Chains.run(start(PLAYER), ..., false), digging a hole in a
  # wall without cutting it through adds no link; cutting it through adds one
  # &"break" for the wall, however many cubes went.
  func _check_a_break_is_per_piece() -> void

  # B3: two buildings, each with a wall of the same origin_id, both cut
  # through in one run: two &"break" links, one for each.
  func _check_two_buildings_are_two_pieces() -> void

  # D9b of the landing design: a part that breaks on landing is no link.
  func _check_a_break_on_landing_is_no_link() -> void:
      # a floor_slab on a column 1 x 9 x 1 (cube_box); every cube of the column
      # is destroyed by B1 damage inside Chains.run(start(PLAYER), ..., true).
      # expect, once all is at rest: the slab in two parts or more, each with
      # the chain that let it fall; the links are [&"fall"] and nothing else.
      # The same with a one-cube glass box on the floor under the slab: the
      # links are [&"fall", &"break"], the break being the box's

  # Outside any action (a test calling B1 directly) nothing is linked and no
  # error is printed.
  func _check_no_chain_outside_an_action() -> void

  # The vehicle (data/robots/vehicle.tres) rams a light pole at 12 m/s in the
  # district, staged as test_m2_stage6 stages its ram-pole check: one PLAYER
  # chain, and the knocked-over pole is not a link.
  func _check_a_ram_starts_a_player_chain() -> void

  # A siege tank's cannon destroyed by a take_hit run inside
  # Chains.run(Chains.start(PLAYER), ..., false), as a consequence would be:
  # a "module" link. The same with is_direct true: no link. The same under an
  # ENEMY chain: no link, the tank being on the enemy's side.
  func _check_a_module_destroyed_by_a_consequence_is_a_link() -> void
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage1.gd`
  Expected: parse error, `Chains` not declared.

- [ ] **Step 3: Implement `chains.gd`** with the interface above.

- [ ] **Step 4: Thread the chain through the actions.**
  - `ProjectileSystem._apply_hit`: run the `take_hit` call, and the
    `blast_at` of a shell after it, inside one
    `Chains.run(Chains.start(chain_owner), ..., true)`, with the projectile's
    kind as it passes it (K5).
  - `PlayerRobot._ram`: run each strike's blow (the `take_hit` on a robot, a
    piece or a settled part, the vehicle's own share and the `knock_over`)
    inside `Chains.run(Chains.start(Chains.Owner.PLAYER), ..., true)`,
    with `RamRule.KIND` as it passes it (K5).
  - Every `FallingPiece` the `Building` makes (`_fall`): `body.chain =
    Chains.current`. When a body that already fell comes apart
    (`_after_fall_change`), it and its new parts take `Chains.current` if
    there is one, and otherwise keep the body's chain.
  - The break of a part that landed hard (#163, `Building._break_part` on its
    branch) stays outside any `Chains.run`, unlike the crush below. With no
    chain current nothing is linked, and the new parts keep the body's chain
    by the rule above.
  - `FallingPiece._physics_process`: run each pending crush (B6) inside
    `Chains.run(chain, ..., false)`.
  - `Building._collapse`: `Chains.link(&"fall", body.global_position)` for
    each part the support pass (`_graph.settle()`) lets fall, not for the bodies
    passed in (a knocked-over prop is the
    ram's direct act).
  - Where a piece splits or loses its last cube (B3, B7):
    `Chains.link_once(&"break", <identity>, at)` when `not Chains.direct`.
  - `RobotBody`, where a module reaches the destroyed state:
    `Chains.link(&"module", ...)` when `not Chains.direct`,
    `Chains.current != null` and `Chains.owner_of(self) != Chains.current.owner`.
  - `Arena._ready`: `Chains.reset()` first; `enemy_projectiles.chain_owner`
    and each system made in `_projectiles_for` set to `Chains.Owner.ENEMY`.

- [ ] **Step 5: Run the test and the whole suite.** The test prints
  `chains stage 1: PASS`; the suite prints nothing.

- [ ] **Step 6: Evidence and commit.** `evidence/chains-stage-1.md` with the
  test output (no capture: nothing changes on screen); Result line; commit
  `Track who started each Scrap Arena chain and its links (chains stage 1)`.

---

### Task 2: Explosives, the reactor and the blast on cubes

Reactions become data, and the storage tanks become explosive. An explosive
whose standing cubes fall below its share burns its fuse and explodes. The
explosion is a computed blast that damages every cube in its radius by
distance, shielded by the cubes in front, so it digs a bowl. It also hits
robots, pushes loose bodies and sets off what it reaches.

**Files:**
- Modify: `game/scripts/chains/reaction.gd`, `explosion.gd` and `reactor.gd`,
  which the explosive shell's plan made with the blast alone ("What has
  changed around this plan")
- Create: `game/scenes/effects/fuse.tscn`
- Modify: `game/scripts/effects/blast.gd` (a size, Step 5)
- Modify: `game/scripts/effects/impact_sounds.gd` (the fuse's sound, Step 5)
- Modify: `game/scripts/structures/piece_type.gd` (`@export var reaction: Reaction`)
- Modify: `game/scripts/robots/module_type.gd` (`@export var reaction: Reaction`,
  read only from Task 5)
- Modify: `game/scripts/structures/building.gd` (`var reactor: Reactor`,
  `get_fallen()`, B5)
- Modify, once the stand-ins are merged:
  `game/scripts/structures/stand_in_field.gd` ("What has changed around this
  plan")
- Modify: `game/scripts/effects/impact_effects.gd` (`on_fuse_started`,
  `on_exploded`, which calls today's `blast`)
- Modify: `game/scripts/arena.gd` (`var reactor: Reactor`, made and wired in
  `_ready`; `watch_robot` in `_spawn_player` and `_spawn_enemy`)
- Modify: `game/scripts/dev_run_options.gd` (`--bench-blast`, the two
  scenarios of Step 8)
- Modify: `game/data/structures/storage_tank.tres` (its reaction)
- Create: `game/data/reactions/storage_tank.tres`
- Test: `game/tests/test_chains_stage2.gd`

**Interfaces:**
- Consumes: `Chains` (Task 1); B1, B2, B3, B5, B7; K1, K2, K4.
- Produces, in `reaction.gd`: `class_name Reaction extends Resource`,
  `enum Kind { INERT, EXPLOSIVE, FLAMMABLE }`, and exports with these
  defaults: `kind := Kind.INERT`, `blast_radius := 6.0`,
  `blast_damage := 45.0` (per cube at the centre, D8), `blast_push := 8.0`
  (m/s given to a loose body at the centre; a fragment keeps its own speed,
  B1), `fuse_seconds := 1.0`, `fuse_below_share := 0.5` (the spec's half),
  `burn_seconds := 10.0`, `burn_share_per_second := 0.12` (the share of its
  maximum health each burning cube loses per second, D6),
  `spread_radius := 2.0`, `ignite_delay := 1.5`.
  `func is_explosive() -> bool`, `func is_flammable() -> bool`,
  `func ignitable() -> bool` (explosive or flammable). A null reaction means
  inert.
- Produces, in `explosion.gd` (pure, `class_name Explosion extends RefCounted`):
  - `const SHIELD_SHARE := 0.5` (per standing cube crossed, D1)
  - `static func damage_at(reaction: Reaction, distance: float, crossed: int) -> float`:
    `blast_damage * (1 - distance / blast_radius) * SHIELD_SHARE ** crossed`,
    0 at or beyond the radius
  - `static func push_at(reaction: Reaction, distance: float) -> float`: the
    same linear fall-off on `blast_push`, unshielded
  - `static func crossed(from: Vector3, to: Vector3, boxes: Array[AABB], skip: Array[int]) -> int`:
    how many of `boxes`, given with `from` and `to` in one grid's space, the open segment passes
    through the inside of, skipping the indices in `skip`. A box only touched
    at an edge or a corner, within 1 mm, does not count. The blast calls it
    once per piece or part near the segment, in that part's own grid (B5),
    and adds the counts.
- Produces, in `reactor.gd` (`class_name Reactor extends Node3D`):
  - `enum State { IDLE, FUSING, BURNING, CHARRED, SPENT }`
  - signals `fuse_started(thing: Node3D, at: Vector3)`,
    `exploded(at: Vector3, reaction: Reaction)`
  - `var paused := false`
  - `func watch_building(building: Building) -> void`: sets
    `building.reactor` and keeps every piece whose type has a reaction that
    is not INERT. A kept piece is one thing together with every part it
    splits into (B3, D5). A thing whose last cube goes (`piece_broken`,
    `part_broken`, B7) stays kept while its fuse runs, though its node is
    freed: the blast needs only the place where that cube stood. A node freed
    without one of those signals is dropped (Task 4).
  - `func watch_robot(robot: RobotBody) -> void` (robots take blast damage;
    Task 3 adds heat, Task 5 reactive modules)
  - `func state_of(thing: Node3D) -> State`: the state of the kept piece that
    `thing` is or is a part of. IDLE for anything it does not keep.
  - `func standing_share(thing: Node3D) -> float`: standing cubes over cubes
    as built, across all parts
  - `func start_fuse(thing: Node3D) -> void`: only from IDLE, under
    `Chains.current`, which the fuse keeps
  - `func watched_count() -> int`
- Produces: `Building.reactor: Reactor` (null without one: explosive pieces
  then lose cubes as inert ones do and never explode); `Arena.reactor: Reactor`.

**The fuse.** After any damage to a kept explosive (B1), the reactor
reads its `standing_share`, at once and not at the end of a batch: a small
explosive can lose every cube in one. If it is IDLE and the share is below
`fuse_below_share`, its fuse starts under `Chains.current`. Fuses count down
in `_physics_process` unless `paused`. During its fuse an explosive still
stands, with whatever cubes it has left, and holds up what rests on it. More
damage during the fuse neither shortens nor restarts it (Review Focus 2).

**The blast**, run when a fuse ends, under the fuse's chain. Steps 2 and 3 are
`Reactor.blast_at`, built by the explosive shell's plan. This task gives it the
source to leave out and moves step 4 into it, so a shell sets things off too.
The shell's tests pass untouched:

1. **Centre.** The centre of the standing cubes of the source's largest part
   (D5). If none is left, the centre where its last cube stood.
   `Chains.link(&"explode", center)`; the source becomes SPENT.
2. **Read** (nothing is damaged yet, D2):
   - every standing cube (B5) of every piece and part of every watched
     building, standing (`get_pieces`), falling or settled (`get_fallen`),
     whose centre lies within `blast_radius`, the source's own
     excepted;
   - for each such cube, `crossed` from the centre to its centre, against the
     cubes standing now, skipping the cube itself and the source's cubes;
   - every `RobotBody` in a sphere query of `blast_radius` on
     `PLAYER | ENEMIES`, with its point: where a ray from the centre to
     `get_center_global()` meets it (its centre if the ray starts inside),
     and `crossed` on that line;
   - every rigid body that is not frozen in a sphere query on
     `PROPS | ON_ROBOTS`, the layers of falling parts, of what came off a
     robot and of parts held on one.

   A sphere query returns at most 32 results unless `intersect_shape` is given
   a higher `max_results`: give it one no blast can reach, and check it.
3. **Apply**, in one batch (B2) inside `Chains.run`, with `Chains.direct` false:
   - each cube takes `Explosion.damage_at(reaction, distance, crossed)` as
     impacts, `damage_cell(cell, amount, direction, DamageKind.Kind.IMPACTS)`
     (B1, K2, D10), so it loses that times its material's multiplier. A
     destroyed cube's fragment flies off along the direction from the centre
     (a shell's along its shot, as built in #243: from its point of impact they
     would go into the wall and fill the hole);
   - each robot takes `take_hit(damage_at(...), point, direction * push_at(...),
     DamageKind.Kind.IMPACTS)` (D4, K4);
   - each loose body gets `apply_central_impulse(direction * push_at(...) * mass)`.
   A piece the blast splits or empties links `&"break"` once (D7, Review
   Focus 4).
4. **Set off** (D3): every kept thing other than the source, still IDLE, with
   a standing cube within the radius. An explosive starts its fuse; Task 3
   adds that a flammable one catches fire.
5. **The source** loses every cube of every part (B7), inside
   `Chains.run(chain, ..., true)`, so its own destruction is not a second
   link. This is a batch of its own, after step 3's has ended (B2).

The blast deals impacts from this task on (D10): the damage kinds are built
before this plan, in the owner's code order.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage2.gd`,
  using a bare world as in Task 1 with a `Reactor` child that watches its
  building, and piece types made in the test with
  `reaction = Reaction.new()` set to EXPLOSIVE.

  ```gdscript
  func _check_the_fall_off() -> void:
      # blast_damage 90, radius 6. damage_at at 0, 3, 6 and 7 with crossed 0:
      # 90, 45, 0, 0. At 3 with crossed 1: 22.5; crossed 2: 11.25.
      # push_at(3) with blast_push 8: 4.0
  func _check_each_cube_loses_its_own_share() -> void:
      # a 4 x 3 x 0.5 concrete wall (one layer of cubes; impacts normal) with
      # cube health 1000, a blast 2 m in front of its middle: every cube
      # within the radius loses damage_at(distance to its centre, 0) within
      # 0.01; cubes beyond lose 0
  func _check_the_blast_deals_impacts() -> void:
      # D10: the same wall in brick, then in rubber, cube health 1000, the same
      # blast: each cube loses 2 x, then 0.5 x, damage_at(distance, 0) within
      # 0.01. Behind one standing cube, a brick cube loses
      # 2 x damage_at(distance, 1): the shielding first, then the material
  func _check_cubes_behind_standing_cubes_take_less() -> void:
      # a 4 x 3 x 1.5 wall (three layers), cube health 1000, the blast on the
      # wall's axis: on that axis, the second layer's cube loses
      # damage_at(d2, 1), the third damage_at(d3, 2)
  func _check_a_blast_digs_a_bowl() -> void:
      # the same thick wall in concrete (the kit's cube health): the blast
      # destroys cubes in the front layer; no destroyed cube has a cube that
      # still stands between it and the centre; the wall still stands
  func _check_the_blast_does_not_depend_on_order() -> void:
      # Review Focus 3: two identical walls built in opposite orders (pieces
      # added in reverse, so cubes are visited in reverse); the same blast
      # against each: the same cells destroyed, the same health left on every
      # cube within 0.001
  func _check_the_share_sets_off_the_fuse() -> void:
      # an explosive 2 x 2 x 2 box (64 cubes), share 0.5, damaged cube by cube
      # under a PLAYER chain: IDLE with 32 standing, FUSING at 31
  func _check_a_fusing_explosive_holds_and_then_blows() -> void:
      # set off as above with a slab on it: still standing and holding the
      # slab at fuse_seconds - 2 ticks; SPENT, no standing cube, 2 ticks after
      # fuse_seconds; exploded emitted once; the chain's links contain
      # &"explode"
  func _check_damage_during_the_fuse_changes_nothing() -> void:
      # Review Focus 2: once FUSING, destroy cubes until one is left, then the
      # last: no second fuse_started; one explosion at the first fuse's end,
      # its centre where the last cube stood
  func _check_a_blast_sets_off_what_it_reaches() -> void:
      # D3: a second explosive whose nearest cube lies within the radius, with
      # cube health 1000 so it loses none below its share: it starts its fuse
      # under the same chain
  func _check_a_shell_sets_off_what_it_reaches() -> void:
      # a heavy_cannon shell on a wall with an explosive's cube within 2 m of
      # the impact: its fuse starts, under the shooter's chain
  func _check_a_shell_is_a_direct_shot() -> void:
      # a shell that cuts a plain wall through adds no &"break" and no
      # &"explode"; one that sets off an explosive: the first link is that
      # one's &"explode"
  func _check_explosives_set_each_other_off_once_each() -> void:
      # Review Focus 1: three explosives 2 m apart; set off the first; all
      # three explode exactly once (count exploded); each exploded on the
      # same chain; no error printed
  func _check_a_bowl_is_one_break() -> void:
      # Review Focus 4: a blast that destroys many cubes of one wall and cuts
      # it in two: exactly one &"break" in the chain for that wall
  func _check_the_blast_cuts_a_pillar_and_what_it_held_falls() -> void:
      # a brick post 0.5 x 4 x 0.5 (one cube across) 3 m from a blast with
      # the storage tank's reaction (D8 numbers), a 2 x 0.5 x 2 slab on it:
      # links after "explode" contain "break" (the post, cut) and "fall"
      # (its upper part, the slab)
  func _check_a_robot_in_the_blast_takes_a_hit() -> void:
      # D4: the vehicle at 3 m and, in a second run, at 6 m: its summed cube
      # health drops in both, more at 3 m; behind a 0.5 m wall at 3 m it drops
      # less than in the open at 3 m. Its take_hit is called with IMPACTS
      # (D10), and it loses what an unkinded hit of the same amount takes (K4)
  func _check_loose_bodies_and_fragments_fly_out() -> void:
      # a RigidBody3D box on Layers.PROPS at 3 m moves away from the centre;
      # every fragment of
      # a cube the blast destroyed moves away from the centre (velocity dot
      # offset > 0)
  func _check_without_a_reactor_nothing_explodes() -> void:
      # no Reactor: the explosive type loses cubes as an inert one does, and
      # nothing explodes when it falls below its share
  func _check_the_district_tanks_are_explosive() -> void:
      # the district scene: every storage_tank piece is kept by
      # arena.reactor, with fuse_seconds 1.0 and fuse_below_share 0.99; the
      # vehicle's gun fired at one starts its fuse within 10 s (D12)
  func _check_a_tank_reaches_past_its_own_side() -> void:
      # D8: a concrete_wall 2 m from a storage_tank's side; the tank explodes:
      # the wall is cut through
  func _check_a_blast_reaches_what_has_settled() -> void:
      # B5: a part that fell and settled within the radius loses cubes as a
      # standing one does
  func _check_the_sources_own_end_is_no_link() -> void:
      # step 5: an explosive alone in the world: its chain's links hold one
      # &"explode" and no &"break"
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage2.gd`
  Expected: parse error, `Reaction` not declared.

- [ ] **Step 3: Implement `Reaction`, `Explosion` and `Reactor`** with the
  interfaces, the fuse and the blast above.

- [ ] **Step 4: Hook the pieces and the arena.**
  - Where plan 1b damages a piece's cube (B1): when the piece is kept by
    `building.reactor`, tell the reactor, so it reads the share.
  - `Arena._ready`: make `reactor`, add it, `watch_building` every building
    the level built, and connect `fuse_started` and `exploded` to the
    effects. `_spawn_player` and `_spawn_enemy` call `reactor.watch_robot`.
  - `data/reactions/storage_tank.tres`: EXPLOSIVE, `blast_radius = 11.0`,
    `blast_damage = 80.0`, `blast_push = 12.0`, `fuse_seconds = 1.0`,
    `fuse_below_share = 0.99` (D8, D12; the share is the owner's, the rest
    are first values for the play test). `storage_tank.tres` points at it.

- [ ] **Step 5: The fuse and blast effects.**
  - `fuse.tscn`: a glow on the explosive that flashes faster and faster over
    `fuse_seconds`, with spitting sparks. `ImpactEffects.on_fuse_started`
    shows it on the explosive's largest part. It moves to the new largest part
    if the explosive splits, and is freed when the thing is SPENT or gone.
  - `on_exploded` calls `ImpactEffects.blast(at, of_steel)`, which is in the
    game with its scene, its sound and its shake (#100). `of_steel` is
    whether the source's surface is steel.
  - `Blast.start` gains a size, `blast_radius / 5` (first value): 1, today's
    look, for a drum, and about 2 for a storage tank. (#174, open, adds other
    arguments to it; the call to `blast` does not change.)
  - At most `ImpactEffects.MAX_BLASTS` explosions are drawn at once; past that
    the oldest starts over. If Task 7's largest setup sets off more within
    `Blast.SECONDS`, raise it there, with the frame time measured.
  - The fuse's hiss is wired by name in `ImpactSounds.LIBRARY`. Its takes are
    the audio role's; until they are there it is silent.

- [ ] **Step 6: Run the test and the whole suite.** The test prints
  `chains stage 2: PASS`; the suite prints nothing.

- [ ] **Step 7: Time one blast.** `--bench-blast` in `DevRunOptions`: in the
  district, after the warm-up, one storage tank is set off. It prints the
  time of the blast's read and apply steps, in µs, how many cubes it read and
  destroyed, and the frame times of the 60 rendered frames after it. Run
  `godot --path . --resolution 1600x900 -- --bench-blast` three times and
  record the runs in the evidence. No target is set here; Task 7's frame-time
  gate decides. If the blast alone costs more than a frame, say so in the
  evidence. Then profile it before Task 7, and leave its design to Task 7's
  Step 7.

- [ ] **Step 8: Captures.** A scenario `--scenario=chain-tank-fuse` in
  `DevRunOptions` (district: the camera on the nearest storage tank, its
  cubes dug below its share under a player chain at frame 30, captured 0.5 s
  into the fuse) and `--scenario=chain-tank-blast` (captured 0.15 s after the
  explosion), plus `--scenario=chain-tank-bowl` (captured 3 s after, the camera
  on a brick wall 1.5 m thick that the scenario puts 2 m from the tank's side:
  today nothing in the district stands near enough to a tank to be dug,
  `chains-plan-check-177.md`; and by D1 and D8 the blast goes three cubes deep
  in brick, but only one in concrete). Native captures to
  `workspace/2026-12-25_scrap-arena/captures/chains-stage-2-fuse.png`,
  `-blast.png` and `-bowl.png`. Check them with `gameplay-visual-review`:
  - the fuse reads as about to blow;
  - the blast does not hide the enemies' telegraphs for longer than the dust
    cloud already does;
  - the bowl reads as a bowl dug by the blast, with stepped edges and no
    floating cube.

- [ ] **Step 9: Evidence and commit.** `evidence/chains-stage-2.md`; Result
  line; commit
  `Make Scrap Arena explosives burn a fuse and blast the cubes around them (chains stage 2)`.

---

### Task 3: Fire

Flammable pieces catch fire from a blast or a burning neighbour. Fire burns a
piece and all its parts as one, wearing every cube down together, until the
piece burns through or chars. Burning things heat the robots beside them, and
an explosive that catches fire burns its fuse.

**Files:**
- Modify: `game/scripts/chains/reactor.gd`
- Create: `game/scripts/effects/fire_effects.gd`
- Create: `game/scenes/effects/flames.tscn`, `game/scenes/effects/smoke.tscn`
- Modify: `game/scripts/effects/impact_sounds.gd` (loops, Step 4)
- Modify: `game/scripts/arena.gd` (`FireEffects` made and connected; the
  reactor paused while the workshop is open)
- Test: `game/tests/test_chains_stage3.gd`

**Interfaces:**
- Consumes: `Reactor`, `Reaction`, `Chains` (Tasks 1 and 2); B1, B2, B5; K2,
  K3.
- Produces, on `Reactor`:
  - `const FIRE_TICK := 0.25`
  - `const HEAT_RADIUS := 1.5`
  - `const HEAT_DAMAGE_PER_SECOND := 4.0`
  - signals `ignited(thing: Node3D)` and `charred(thing: Node3D)`, with the
    kept piece, never a part
  - `func ignite(thing: Node3D) -> void`: only from IDLE; an explosive starts
    its fuse instead; under `Chains.current`, with `Chains.link(&"ignite", ...)`
  - `func burning() -> Array[Node3D]`: each burning kept piece once, however
    many parts it has
- Produces: `class_name FireEffects extends Node3D` with
  `const MAX_FIRES := 32`, `func on_ignited(thing: Node3D) -> void` and
  `func on_charred(thing: Node3D) -> void`.
- Produces, on `ImpactSounds`: `func start_loop(sound: StringName, source:
  Node3D) -> void` and `func stop_loop(source: Node3D) -> void`. A source has
  one loop at most. Stopping one that has none does nothing.

**A thing's boxes** are the boxes of the standing cubes of each of its parts
(B5). The distance between two things is the least distance between any box
of one and any box of the other.

The fire rules, run every `FIRE_TICK` of physics time unless `paused`:

- **Burning (D6):** every standing cube of every part of a burning piece loses
  `burn_share_per_second * <its maximum health> * FIRE_TICK` (B1), with no kind
  passed (D11), in one batch
  (B2), under its fire's chain with `direct` false. A piece that burns through
  or splits links `&"break"` (D7). After `burn_seconds` the piece is CHARRED
  and emits `charred`. A charred thing never catches fire again.
- **Spreading:** every IDLE ignitable thing within a burning thing's
  `spread_radius` adds `FIRE_TICK` to its exposure. One exposed to no fire has
  its exposure reset to 0. At its own `ignite_delay` it catches fire, under
  the chain of the fire that reached it (the nearest when several do). Fixed
  delays, no chance.
- **Heat:** each watched robot within `HEAT_RADIUS` of a burning thing takes
  `HEAT_DAMAGE_PER_SECOND * FIRE_TICK` once per tick, through `take_hit` at
  its nearest point to that fire's nearest box, with no kind passed (D11),
  under that fire's chain.
- **The blast** (Task 2, step 4) now also ignites every IDLE flammable thing
  with a standing cube in its radius.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage3.gd`,
  in a bare world with a watching `Reactor` and flammable piece types made in
  the test (`Reaction` FLAMMABLE, `burn_seconds = 4.0`,
  `burn_share_per_second = 0.3`, `spread_radius = 2.0`, `ignite_delay = 1.0`).

  ```gdscript
  func _check_a_blast_lights_a_flammable_piece() -> void
      # an explosive with a flammable box at 3 m: after the blast the box is
      # BURNING; links contain &"ignite" after &"explode"
  func _check_fire_is_one_state_per_piece() -> void
      # a flammable wall with a hole dug in it but not cut through, lit:
      # burning() lists it once; flames: one fire for it
  func _check_burning_wears_every_cube_down_together() -> void
      # an undamaged flammable box: after 1 s every standing cube has lost
      # 0.3 of its maximum health (within one tick); all its cubes go on the
      # same tick, before 4 s (0.3 * 4 > 1); one &"break" follows its "ignite"
  func _check_fire_takes_no_kind() -> void
      # D11: a flammable box in wood and one in rubber (impacts resisted),
      # undamaged, lit: after 1 s every standing cube of each has lost 0.3 of
      # its maximum health, within one tick, the same share in both
  func _check_a_dug_piece_splits_as_it_burns() -> void
      # a flammable wall whose middle column of cubes was damaged to half
      # health before it is lit: that column goes first and the wall splits
      # while burning; both parts burn on as one fire
  func _check_fire_spreads_after_the_delay_only() -> void
      # neighbour 1.5 m away: IDLE at 1.0 s - 1 tick, BURNING at 1.0 s + 1 tick;
      # a box 3 m away never catches fire
  func _check_exposure_resets_when_the_fire_goes_out() -> void
      # a source with burn_seconds 0.5 chars before the 1.0 s delay: the
      # neighbour stays IDLE
  func _check_a_charred_piece_never_catches_again() -> void
  func _check_an_explosive_beside_a_fire_blows() -> void
      # FUSING after its ignite_delay, SPENT after its fuse
  func _check_heat_hurts_a_robot_beside_a_fire() -> void
      # the vehicle at 1 m loses cube health over 2 s; at 3 m it loses none
  func _check_the_same_setup_burns_the_same_way() -> void
      # run a three-box line twice: the ignition times match within one tick,
      # and the cubes left match
  func _check_a_restart_mid_chain_leaves_nothing() -> void
      # Review Focus 5: district; set off a tank beside a flammable test box
      # and restart while it fuses and burns: after the reload no FireEffects
      # child, no fuse effect, no reactor entry in FUSING or BURNING, and
      # Chains.current is null
  func _check_the_workshop_pauses_the_reactor() -> void
      # Review Focus 6: district with enemies off; a fire 1 m from the player;
      # open_workshop(): over 3 s no heat damage, no cube health lost to the
      # fire, and the fire's burn time does not advance; close it: burning
      # resumes
  func _check_the_fire_sound_starts_and_stops() -> void
      # with a take made in the test: one loop from ignited, still playing
      # after the take's own length; none 1 s after the thing is charred,
      # burnt through or freed, and none after clear(). Six things burning:
      # four loops, on the nearest to the camera. In the workshop: silent, and
      # playing again once it closes. Without a take: no loop and no error
  func _check_smoke_stays_low() -> void
      # the smoke scene's visibility AABB top is no higher than 4 m above its
      # emitter
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage3.gd`
  Expected: FAIL lines (no `ignite`, no burning).

- [ ] **Step 3: Implement the fire rules in `Reactor`.**

- [ ] **Step 4: `FireEffects`.**
  - The fire's sound is a loop (owner, 2026-12-31, #181), wired by name as the
    fuse's is (Task 2), and silent without its files. `ImpactSounds.play` starts
    a take that ends by itself, so a loop needs both ends:
    - **Start:** `start_loop` on `ignited`. The take repeats without a gap, and
      follows the burning thing's largest part as it falls or splits.
    - **Stop:** `stop_loop`, fading over 0.5 s (first value), when the thing is
      charred, burns through or is freed. `clear` ends every loop at once.
    - **Pause:** silent while `reactor.paused`, and on again after.
    - At most 4 loops play at once (first value), on the burning things nearest
      the camera, chosen again as it moves. Loops have players of their own:
      no other sound takes one, and they take none.
  - Looping flames on each burning thing, sized to the box of each of its
    parts, with thin, low smoke. At most `MAX_FIRES` at once; past that the
    oldest are reused.
  - On `charred` the flames stop and every part is drawn darker.
  - A burning part that is freed takes its flames with it.
  - `Arena` sets `reactor.paused` while `phase == Phase.WORKSHOP`.

- [ ] **Step 5: Run the test and the whole suite.** The test prints
  `chains stage 3: PASS`; the suite prints nothing.

- [ ] **Step 6: Captures.** `--scenario=chain-fire` (district: a flammable
  test box beside a storage tank, captured 2 s after the blast) to
  `workspace/2026-12-25_scrap-arena/captures/chains-stage-3-fire.png`. Check
  with `gameplay-visual-review` that an enemy's telegraph line drawn behind
  the smoke can still be seen.

- [ ] **Step 7: Evidence and commit.** `evidence/chains-stage-3.md`; Result
  line; commit
  `Let fire catch, spread, burn down and char in Scrap Arena (chains stage 3)`.

---

### Task 4: What splits and falls stays reactive

A reactive piece keeps its reaction and its state in every part it splits
into, standing, falling or settled. A fuse runs on, a fire burns on, a hard
landing starts an explosive's fuse, and settled reactive parts can still be
set off or lit. Fragments of destroyed cubes are inert.

**Files:**
- Modify: `game/scripts/chains/reactor.gd` (following parts through splits and
  falls, by B3)
- Test: `game/tests/test_chains_stage4.gd`

**Interfaces:**
- Consumes: Tasks 1 to 3; B3, B4, B6, B7.
- Produces: the `Reactor` follows a kept piece into every part the `Building`
  reports for it (B3), standing or falling, and drops a part that loses its
  last cube (B7). `state_of`, `standing_share` and `burning()` answer for the
  piece as a whole (D5).

Rules:
- A piece's parts share its state, chain, fuse time left, burn time left and
  exposure. Its share counts the standing cubes of all its parts (D5).
- A falling or settled part keeps its cubes (B4). Blasts reach them as any
  cube (Task 2), and fire reaches the part by its boxes (Task 3).
- When a fallen explosive's fuse ends, it explodes where its largest part is
  (D5), and every part's cubes are destroyed.
- A falling part of an IDLE explosive whose `struck` reports any damage (that
  is, a strike at or above `MIN_CRUSH_SPEED`, B6) starts the fuse under the
  part's own chain. So does a hard landing as D9b of the landing design defines
  it (#163), once that is built: a part can stop hard without striking
  anything. An explosive part never breaks on landing.
- Every other part may break on a hard landing (#163). Its new parts are parts
  of the same piece, so a burning slab that breaks burns on in all of them.
- A burning part keeps losing burn damage on its cubes while falling and
  after it settles (B4), until the piece is charred or gone. (In the
  piece-based plan a fallen piece had no health. Parts now keep their cubes.)
- Settled reactive parts stay kept until their piece is SPENT or CHARRED.
  Then the reactor drops them, and they cost what settled inert parts cost.
- Settled inert parts and cube fragments are never kept.
- A kept node freed by anything else is dropped at the next tick, with no
  error and no explosion. Losing the last cube is not "anything else": it is
  told by `piece_broken` or `part_broken` (Task 2).

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage4.gd`,
  in a bare world with a watching `Reactor` and an explosive "drum" type made
  in the test from the kit's cubes (1 x 1 x 1, `blast_radius = 4.0`,
  `fuse_seconds = 1.0`, `fuse_below_share = 0.75`).

  ```gdscript
  func _check_a_split_explosive_is_one_thing() -> void
      # Review Focus 7: an explosive 1 x 3 x 1 column cut through its middle
      # by B1 damage while FUSING: two parts, one state; one fuse_started, one
      # exploded; afterwards no part of it has a standing cube; the centre is
      # in the part with more cubes
  func _check_the_share_counts_every_part() -> void
      # the same column, IDLE, cut into two parts without falling below its
      # share; then cubes are destroyed from both parts: it starts its fuse
      # when the cubes standing across both fall below the share, not before
  func _check_every_part_keeps_the_reaction() -> void
      # a flammable wall cut in two: both parts report the wall's reaction
      # kind and state; lighting one part lights the piece, and both burn
  func _check_a_burning_piece_that_splits_burns_in_every_part() -> void
      # a lit flammable wall cut through: burning() still lists it once, and
      # the cubes of both parts lose burn damage
  func _check_a_fusing_drum_that_falls_explodes_where_it_lands() -> void
      # drum on a 1 x 4 x 1 pillar; start its fuse, cut the pillar under the
      # same chain: the explosion's centre is below 1.5 m; links contain
      # "fall" before "explode"
  func _check_a_burning_slab_burns_on_after_its_fall() -> void
      # flammable slab on two pillars, lit, pillars cut: BURNING after it
      # settles, in every part if the landing broke it (#163), its
      # cubes still losing burn damage; CHARRED at burn_seconds
      # or burnt through before; then no longer kept
  func _check_a_hard_landing_starts_a_drums_fuse() -> void
      # an IDLE drum dropped from 6 m: FUSING after it lands, SPENT 1 s later
  func _check_a_settled_drum_is_set_off_by_a_blast() -> void
      # a drum knocked over with building.knock_over(drum, Vector3.ZERO), so
      # it never strikes at MIN_CRUSH_SPEED, settles IDLE; a second explosive
      # 2 m away blows: the drum fuses and explodes
  func _check_a_settled_drum_is_set_off_by_a_fire() -> void
  func _check_fragments_are_inert() -> void
      # a flammable piece dug by shots: its cube fragments are never kept;
      # watched_count() is unchanged while it still has a standing cube
  func _check_settled_inert_debris_costs_nothing() -> void
      # an inert pillar cut and fallen: watched_count() unchanged
  func _check_a_freed_fusing_thing_is_dropped() -> void
      # Review Focus 8: queue_free a fusing fallen drum and a burning fallen
      # part: no error printed, no explosion, watched_count() drops by two
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage4.gd`
  Expected: FAIL lines (parts are not followed).

- [ ] **Step 3: Implement** the reactor's following of parts and the rules
  above.

- [ ] **Step 4: Run the test and the whole suite.** The test prints
  `chains stage 4: PASS`; the suite prints nothing.

- [ ] **Step 5: Evidence and commit.** `evidence/chains-stage-4.md` (test
  output; no capture); Result line; commit
  `Keep split and fallen Scrap Arena explosives and fires live until spent (chains stage 4)`.

---

### Task 5: Reactive modules

A module type can be explosive or flammable. Its fire follows Task 3's
rules, and its fuse starts when the module is destroyed (D9). No module of the
game is reactive yet. Which ones are (the battery pack U13 being likely) is
settled with the module batches of `m2-machines-design.md`. Wheel modules are
never flammable. The skin materials (planks and tyres flammable) get their
reaction when the skin itself is built, in that project.

**Files:**
- Modify: `game/scripts/chains/reactor.gd` (`watch_robot` keeps reactive
  modules)
- Create: `game/tests/fixtures/chains/explosive_block.tres`,
  `game/tests/fixtures/chains/flammable_block.tres` (module types: copies of a
  plain armour module with a reaction)
- Test: `game/tests/test_chains_stage5.gd`

**Interfaces:**
- Consumes: `ModuleType.reaction` (Task 2) and the reactor (Tasks 2 to 4).
- Produces: a reactive module is kept by the reactor while it is mounted. Its
  boxes are its cubes' boxes in the world.
  - **Explosive:** when the module is destroyed
    (`RobotBody.module_destroyed`), its fuse starts under the
    chain that destroyed it. The fuse follows the module's place on its robot
    while the robot lives, and stays where it was otherwise. The blast hits
    the robot carrying it like any other robot (D4).
  - **Flammable:** it burns as a piece does (D6). Every standing cube loses
    the same share of its maximum health through `RobotBody.damage_cube`, and
    the module heats and spreads.
  - A module that comes off leaves the reactor.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage5.gd`.

  ```gdscript
  func _check_an_explosive_module_blows_on_its_own_robot() -> void
      # the vehicle with explosive_block mounted (designs copied in the test,
      # as the workshop tests do), standing still; destroy the block under a
      # PLAYER chain: FUSING, then an explosion at the block's place; the
      # robot's other modules lose cube health
  func _check_a_flammable_module_catches_and_burns() -> void
      # flammable_block mounted; an explosive test box 3 m away blows: the
      # block is BURNING and each of its cubes loses the same share of its
      # maximum health per second
  func _check_wheels_are_never_flammable() -> void
      # every module type in ModuleCatalog with wheel_radius > 0 has no
      # reaction or an INERT one
  func _check_a_detached_module_leaves_the_reactor() -> void
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage5.gd`
  Expected: FAIL lines.

- [ ] **Step 3: Implement** the reactive modules in `Reactor.watch_robot`.

- [ ] **Step 4: Run the test and the whole suite.** The test prints
  `chains stage 5: PASS`; the suite prints nothing.

- [ ] **Step 5: Evidence and commit.** `evidence/chains-stage-5.md`; Result
  line; commit `Let Scrap Arena modules explode or burn by their data (chains stage 5)`.

---

### Task 6: The new props

Explosive and flammable props for the district, modelled in the kit and cut
into cubes by plan 1a's cube pass. Two new surfaces, wood and rubber.

**Files:**
- Modify: `art/kit/build_kit.py` (new builders, `PIECES` entries, `SURFACES`
  for `wood` and `rubber`, the hazard band)
- Create: `game/data/models/kit/<id>.glb` and `<id>_cubes.glb` for each new
  piece (exported by the script)
- Create: `game/data/structures/<id>.tres` for each new piece, its
  `cube_model` set by `tools/apply_kit_cubes.gd`
- Create: `game/data/reactions/fuel_drum.tres`, `gas_cylinders.tres`, `wood.tres`,
  `rubber.tres`
- Create: `game/data/materials/wood.tres`, `game/data/materials/rubber.tres`,
  and one material for each colour of the hazard band
- Modify: `game/scripts/levels/look.gd` (`MATERIALS`: the new surfaces and the
  band's, so `tests/test_cubes_kit.gd` accepts their cube surfaces)
- Modify: `game/scripts/structures/piece_type.gd`: `rubber` in
  `CUBE_HEALTH`, at 12 *(first value, beside wood's 10)*, and `cube_material`
  for the hazard band (below). Rubber's resistances are already in
  `PieceType.CUBE_RESISTANCE` (K2), from the damage kinds plan's Task 1
- Modify: `game/scripts/effects/impact_effects.gd` (`KINDS_BY_SURFACE`:
  wood → chips and dust, rubber → dust) and
  `game/scripts/effects/impact_sounds.gd` (`SOUND_BY_SURFACE`: until they have
  takes of their own, both play today's `OTHER_SOUND`)
- Test: `game/tests/test_chains_stage6.gd`

**The pieces** (first sizes, on the kit's 0.5 m grid; the builder may adjust
them on the grid):

| id | Size (x, y, z) m | Surface | Light | Reaction |
|---|---|---|---|---|
| `fuel_drum` | 1.0, 1.0, 1.0 | steel | yes | `fuel_drum` |
| `gas_cylinders` (a rack) | 1.0, 2.0, 2.5 | steel | yes | `gas_cylinders` |
| `pallet_stack` | 1.5, 1.5, 1.5 | wood | yes | `wood` |
| `timber_post` | 0.5, 3.0, 0.5 | wood | no | `wood` |
| `plank_wall` | 4.0, 3.0, 0.5 | wood | no | `wood` |
| `plank_roof` | 5.0, 0.5, 4.0 | wood | no | `wood` |
| `scaffold_frame` | 0.5, 4.0, 3.0 | wood | no | `wood` |
| `scaffold_deck` | 3.0, 0.5, 1.0 | wood | no | `wood` |
| `tyre_stack` | 1.0, 1.5, 1.0 | rubber | yes | `rubber` |

The lean-to shed is built in the level from posts, plank walls and a plank
roof; the scaffolding from frames and decks.

**The reactions** (first values, for the owner's play test, D8; blast damage
is per cube at the centre):

| Reaction | Kind | Radius | Damage | Push | Fuse | Below share | Burn s | Burn share/s | Spread | Ignite delay |
|---|---|---|---|---|---|---|---|---|---|---|
| `fuel_drum` | explosive | 5 | 45 | 8 | 1.0 | 0.75 | | | | 1.5 |
| `gas_cylinders` | explosive | 6 | 55 | 10 | 1.0 | 0.75 | | | | 1.5 |
| `wood` | flammable | | | | | | 10 | 0.12 | 2.0 | 1.5 |
| `rubber` | flammable | | | | | | 15 | 0.05 | 2.5 | 2.5 |

The small explosives go off at a quarter of their cubes lost
(`fuse_below_share = 0.75`) rather than the spec's half (D12). A drum is 8
cubes of steel at 40 health each: its fuse starts with the third one gone, 12
shots of the vehicle's gun.
With these numbers, and brick weak to impacts (D10), a drum's blast destroys
unshielded brick cubes out to about 4.2 m and concrete out to about 2.2 m. The
cylinders' blast destroys brick out to about 5.2 m, enough for Task 7's brick
wall. All three are first values, computed from the reactions' first values
by D8's rule; the design's section 4 gives the same figures. With impacts
normal on brick they would be about 3.3 m and 4.4 m (first values too, by
the same rule).

**The hazard band:** explosive props carry a yellow and black band with a
flame sign, the game's own and not Just Cause 3's. It is modelled as geometry
with materials of its own, drawn cel shaded with outlines. Its cubes carry
the band's surfaces, and the props' main surface stays steel.

**A band cube is steel, for damage.** `PieceType.cube_material` gives the
surface that covers most of a cube, so for some it gives the band's. Their
health is steel's already, since a material not in `CUBE_HEALTH` takes its
type's surface's. Their resistance would not be: a material not in the table
takes every kind at x1, and a blade would cut the paint twice as fast as the
steel under it. So `cube_material` gives the type's surface for a surface that
is only paint (a list, `PieceType.PAINT`, holding the band's).

**The storage tank gets the band too**, since it has been explosive since Task
2: add it to `build_storage_tank` and re-export `storage_tank` and its cubes
with the new
pieces.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage6.gd`.

  ```gdscript
  const NEW_PIECES := [&"fuel_drum", &"gas_cylinders", &"pallet_stack", &"timber_post",
      &"plank_wall", &"plank_roof", &"scaffold_frame", &"scaffold_deck", &"tyre_stack"]
  func _check_the_types() -> void
      # each data/structures/<id>.tres loads with its table size, surface,
      # light flag, reaction kind and share, a model and a cube model; every
      # size is a multiple of 0.5
  func _check_the_cubes_fit() -> void
      # each type's cube_cells() is not empty and lies in its grid; the
      # storage tank's cubes include the band's surfaces
  func _check_the_surfaces_draw() -> void
      # Look.material(&"wood") and (&"rubber") exist and draw cel in the
      # district (the cel_look global), as test_m2_stage3 checks the others
  func _check_wood_and_rubber_take_their_kinds() -> void
      # the damage kinds plan's checks left to this task: a blade hit on a
      # wood cube takes twice its damage, and on a rubber cube twice; an
      # impact on a rubber cube takes half (first values, D10;
      # PieceView.damage, K2)
  func _check_the_band_is_steel() -> void
      # a cube of a storage tank that is mostly band: cube_material is steel,
      # and it takes a blade hit at x0.5, as the steel cube beside it
  func _check_a_blast_reaches_brick_as_the_design_says() -> void
      # an unshielded brick wall one cube thick before a fuel_drum and, in a
      # second run, the gas_cylinders, with their reactions: the farthest brick
      # cube destroyed lies at the design's section 4 radius within one cube
      # (0.5 m): about 4.2 m and about 5.2 m (first values, D8's rule)
  func _check_a_drum_rammed_over_blows() -> void
      # district bare yard: the vehicle rams a fuel_drum at 12 m/s: the drum
      # is knocked over whole (B6), lands, FUSING, explodes (Task 4's hard
      # landing)
  ```

  `tests/test_cubes_kit.gd` covers every kit type with a model, so it checks
  the new pieces' cubes as well.

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage6.gd`
  Expected: FAIL, the types are missing.

- [ ] **Step 3: Model the pieces.** Add the builders and `PIECES` entries,
  then run
  `blender -b --factory-startup -P ../art/kit/build_kit.py -- --only=storage_tank,fuel_drum,gas_cylinders,pallet_stack,timber_post,plank_wall,plank_roof,scaffold_frame,scaffold_deck,tyre_stack`.
  Expected: each piece's `.glb` and `_cubes.glb` in `data/models/kit/` and
  `kit.blend` saved. Then `godot --headless --path . --import` to import them.

- [ ] **Step 4: Write the data:** the piece types, reactions and materials,
  then `godot --headless --path . -s res://tools/apply_kit_cubes.gd` to set
  their cube models.

- [ ] **Step 5: Run the test, `tests/test_cubes_kit.gd` and the whole suite.**
  The test prints `chains stage 6: PASS`; the suite prints nothing.

- [ ] **Step 6: Captures.**
  - A kit preview of the new pieces with
    `blender -b --factory-startup -P ../art/kit/build_kit.py -- --preview=<scratch>/kit-chains.png --only=...`.
  - A native district capture of the props standing, with
    `--scenario=kit-standing` extended to place them. Save it as
    `workspace/2026-12-25_scrap-arena/captures/chains-stage-6-props.png`.
  - A native capture of a drum and a plank wall dug by shots, to
    `chains-stage-6-dug.png`: the cut faces read as cut, and the band stays
    readable around a hole.
  - Check with `gameplay-visual-review` that the explosives can be told from
    the inert containers and tanks at fighting distance.

- [ ] **Step 7: Evidence and commit.** `evidence/chains-stage-6.md`; Result
  line; commit
  `Model Scrap Arena's explosive and flammable props in cubes (chains stage 6)`.

---

### Task 7: The district's setups, the owner's chain and the frame time

The district is rearranged so its ingredients make chains possible, the
owner's example chain exists and replays, and the largest setup is measured.

**Files:**
- Modify: `game/scripts/levels/district_level.gd` and
  `game/scripts/levels/district_buildings.gd` (the setups, the shed and the
  scaffolding)
- Modify: `game/scripts/dev_run_options.gd` (`--scenario=chain-<step>` and
  `--bench-chain`)
- Modify, only where a moved spot requires it: `game/tests/test_m2_stage6.gd`,
  `game/tests/test_m2_stage7_support.gd` and any other district test that
  stages things against a moved spot (staging only, never what they check)
- Test: `game/tests/test_chains_stage7.gd`

- [ ] **Step 1: Plan the setups with the `game-level-design` skill.** Start
  from a snapshot of the district layout. The plan names each setup, its
  ingredients and the chain it allows. It includes, at least:
  - the catwalk over a fuel store of drums;
  - gas cylinders against the timber shed;
  - scaffolding against a brick wall that holds up a roof.

  **The owner's chain** must be one of them. Shots at a catwalk leg, for
  example, cut it and drop the deck onto the drums. Their blast lights the
  shed, the fire sets off the gas cylinders, and their blast cuts the brick
  wall so the roof comes down. Check each step's distances against the blast
  radii (first values, Tasks 2 and 6) and the cube health of D8 (data),
  divided by each material's multiplier for impacts (first values, D10), in
  the plan, not by trial. A tank's blast breaks nothing in the district as it
  stands (`chains-plan-check-177.md`), so a setup with a tank brings things
  within its reach (D8). The setups stay clear of the player's start, the
  enemies' spawn spots and the driving lanes.
  Get the owner's approval of the setup plan before building it, as the skill
  says.

- [ ] **Step 2: Write the failing test** `tests/test_chains_stage7.gd`.

  ```gdscript
  func _check_the_owners_chain() -> void
      # district, enemies off: a ProjectileSystem fires at the chain's first
      # piece until it is cut. Within 30 s, one PLAYER chain whose links
      # contain, in this order (as a subsequence): &"fall", &"explode",
      # &"ignite", &"explode", then a &"break" or &"fall" of the brick wall
  func _check_the_setups_leave_the_spawns_clear() -> void
      # every enemy spawn spot and the player spawn have room for their
      # designs (Arena._room_for), as before the rearrangement
  func _check_an_untouched_district_stays_quiet() -> void
      # 20 s with enemies off and nothing fired: no fuse, no fire, no chain
  ```

- [ ] **Step 3: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage7.gd`
  Expected: FAIL, no such chain.

- [ ] **Step 4: Build the setups** in `district_level.gd` and
  `district_buildings.gd` as planned.

- [ ] **Step 5: The scenarios and the bench** in `DevRunOptions`.
  - `--scenario=chain-1` to `chain-4`: the owner's chain staged as in the
    test, each captured at its step: the deck falling, the drums' blast, the
    shed burning, the cylinders' blast.
  - `--bench-chain`: after the warm-up, the shots that start the largest
    setup. Then it prints frame-time statistics for the rendered frames until
    every fuse is spent, every fire has charred and every part is at rest. It
    also prints the most falling parts, burning things, effects and cubes
    destroyed in one frame, as `--bench-collapse` does, and each blast's time
    as `--bench-blast` does.

- [ ] **Step 6: Run the test and the whole suite**, after adjusting the
  staging of any moved district test. The test prints `chains stage 7: PASS`;
  the suite prints nothing.

- [ ] **Step 7: Measure.**
  `godot --path . --resolution 1600x900 -- --bench-chain`, three runs, results
  in the evidence. Expected: p95 under 16.7 ms on the development machine.
  If it fails, profile before changing anything: the reactor tick, the
  blast's read (the `crossed` walk) and apply, splitting and support after a
  blast (B2), the effects. Record what was found. A blast may then spread its
  read and apply over several physics frames, provided a test shows that the
  cubes destroyed and the health left are the same as in one frame. Any other
  change to a rule goes back to the game designer.

- [ ] **Step 8: Captures.** The four `chain-<n>` captures to
  `workspace/2026-12-25_scrap-arena/captures/chains-stage-7-<n>.png`. Check
  them with `gameplay-visual-review`: each step's cause can be seen, and no
  smoke hides the next link.

- [ ] **Step 9: Evidence and commit.** `evidence/chains-stage-7.md`; Result
  line; commit
  `Set up chains in the Scrap Arena district and measure the largest (chains stage 7)`.

---

### Task 8: The owner's play test

- [ ] **Step 1:** Build is the commit of Task 7. The owner plays the district
  and answers the design's human check: is setting off chains fun? Ask too
  whether buildings now break easily enough. At M2 part 1's close the owner
  found that some do not with the guns alone, before cubes and explosions
  existed (`projects/scrap-arena/evidence/m2-stage-7.md`, "The owner's
  answer"). Ask whether a blast digs the bowl they expect.
  `-- --hold-fire` keeps the enemies from firing while the owner tries
  chains. Record their words and every number they change, including the
  first values of Tasks 2 and 6, `SHIELD_SHARE`, the shares below which
  explosives go off, and whether each of D1 to D12 stands. Ask whether brick
  falling to a blast faster than concrete (D10) reads right.
- [ ] **Step 2:** Apply the changes the owner asks for that are numbers in
  data. A change to a rule, D1 to D12 included, goes back to the game designer
  through the design. Run the whole suite.
- [ ] **Step 3:** Record in `projects/scrap-arena/README.md`'s decision log
  (owner's verdict, numbers changed, the D decisions kept or overturned) and
  in `evidence/chains-stage-8.md`. Mark part 2 done in the status of
  `docs/scrap-arena/destructible-world-design.md`, and part 1 done in the
  status of `docs/scrap-arena/chains-and-materials-design.md`.
- [ ] **Step 4:** Commit, push the issue branch and open the pull request to
  `concept/scrap-arena`. Then the part 5 plan is written, from the
  destructible world's part 5 and the chains design's part 2, with what the
  play test taught.
