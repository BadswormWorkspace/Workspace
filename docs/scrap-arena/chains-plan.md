# Scrap Arena chain reactions (part 1) Implementation Plan

> **Not run as written.** On 2026-12-28 the owner approved
> `docs/scrap-arena/destructible-world-design.md`: building pieces become cube
> grids first, and this plan is rewritten for cube structures before it runs
> (that design's part 2). It is kept as the record of the piece-based plan.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Building pieces, props and modules react as inert, explosive or
flammable, so one action by the player can set off a chain (a fall onto an
explosive, a blast that lights a fire, a fire that sets off a second
explosive), with every link tracked to the chain and the owner that started it.

**Architecture:** Approach A of the design. Reactions are data (`Reaction`
resources on `PieceType` and `ModuleType`). One `Reactor` node per level keeps
the reactive things, runs fuses and fires, and applies explosions as a
computed rule through the existing `take_hit`, as the crush and the ram do. A
static `Chains` context carries who started an action through every
synchronous consequence; asynchronous consequences (falling pieces, fuses,
fires) store their chain and run under it.

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics), Blender 5.3 driven by
Python scripts.

**Execution:** subagent-driven, chosen by the owner on 2026-12-27. It starts
only once M2 part 1 is closed (`workspace/2026-12-25_scrap-arena/m2-plan.md`,
Task 7), from `concept/scrap-arena` as it then stands: the owner chose to
wait rather than run in parallel with the stage 7 fixes to `building.gd` and
`falling_piece.gd`.

**Spec:** `docs/scrap-arena/chains-and-materials-design.md`. This plan covers
its part 1, stages 1 to 4. Part 2 (materials, the multiplier, repair) gets its
own plan after the owner's play test of the chains (Task 8), because its
numbers depend on how chains play.

## Global Constraints

- **Engine and tools.** Godot 4.8, GDScript, Jolt; Blender 5.3 driven by
  Python scripts. Editable sources (`.py`, `.blend`) sit next to their exported
  models. Nothing paid or generated.
- **The cel look** of `workspace/2026-12-25_scrap-arena/m2-design.md`, with
  dark outlines on the new props too.
- **One destruction rule:** blast and burn damage go through `take_hit` (or
  `RobotBody.damage_cube` for a module's own cubes).
- **Deterministic chain rules:** no `randf` or chance anywhere in reactions,
  fuses, fire or chain tracking. Jolt's own motion is left as it is.
- **Robots stay character bodies** (`RobotBody` extends `CharacterBody3D`).
- **Frame time:** p95 under 16.7 ms at 1600 x 900 on the development machine
  while the district's largest setup goes off, every effect on.
- **M1 and M2 keep working.** Every existing test and bench keeps passing.
  The only exception is spots moved by the district's new layout (Task 7): a
  test may change where it stages things, never what it checks.
- **Audio stays out.** Where the design says an explosive "hisses", the fuse
  is shown visually only.
- **Repository content in English.** No volatile totals in prose.
- **Branch.** After M2 part 1 is closed: `git switch -c chains-part-1 concept/scrap-arena`,
  then `git config branch.chains-part-1.parent concept/scrap-arena`. The pull
  request goes to `concept/scrap-arena`.
- **Commits.** Only these paths, with
  `git add -- projects/scrap-arena docs/scrap-arena workspace/2026-12-25_scrap-arena`
  and then `git commit -- projects/scrap-arena docs/scrap-arena workspace/2026-12-25_scrap-arena`.
  The owner keeps unrelated entries staged, so a plain `git commit` is never
  used. `workspace/workspace.json` is never committed.
- **Commands** run from `projects/scrap-arena/game/`; `godot` stands for
  `Godot_v4.8-stable_win64_console.exe` and `blender` for Blender 5.3's
  `blender.exe`. A test runs as
  `godot --headless --path . -s res://tests/<test>.gd` and exits 0 only when
  every check passes. **The whole suite**, run at the end of every task:
  `for t in tests/test_*.gd; do godot --headless --path . -s res://$t > /dev/null || echo "FAIL $t"; done`
  (Git Bash), which prints nothing when all pass.
- **Tests follow the repository's pattern** (see `tests/test_m2_stage7_support.gd`):
  `extends SceneTree`, a deferred `_run`, `_expect(ok: bool, message: String)`
  that prints `PASS`/`FAIL` lines and counts failures, a final
  `print("chains stage <n>: PASS")`, and `quit(0 or 1)`.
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
2. **Shooting an explosive whose fuse already runs.** The fuse neither
   restarts nor doubles, and the explosive explodes once. Test in Task 2.
3. **Restart in the middle of a chain.** R, or a design key, while fuses run
   and fires burn leaves no fuse, fire, flame effect or chain behind, and the
   next run starts with no chain. Test in Task 3.
4. **The workshop opens while something burns.** The reactor pauses: no heat
   on the robot being edited, no fuse running out; it resumes with the next
   wave. Test in Task 3.
5. **A reactive thing freed while its fuse runs or it burns** (cleared salvage,
   a restart, a piece freed by its building). It is dropped without an error
   and without exploding. Test in Task 4.

---

### Task 1: Chains: who started what

Every action carries a chain. A player shot or ram starts a player chain, an
enemy shot an enemy chain, and the consequences (falls, breaks by a falling
piece, enemy modules destroyed by them) are links of the chain that caused
them. Direct shots and rams are never links.

**Files:**
- Create: `game/scripts/chains/chains.gd`
- Modify: `game/scripts/projectile_system.gd` (`_apply_hit`, a new
  `chain_owner`)
- Modify: `game/scripts/player_robot.gd` (`_ram`)
- Modify: `game/scripts/structures/falling_piece.gd` (a `chain` field; the
  crush in `_physics_process`)
- Modify: `game/scripts/structures/building.gd` (`break_piece`, `knock_over`,
  `_collapse`, `_fall`, `_scatter_fragments`)
- Modify: `game/scripts/robots/robot_body.gd` (where a module is destroyed)
- Modify: `game/scripts/arena.gd` (`_ready`, `_projectiles_for`)
- Test: `game/tests/test_chains_stage1.gd`

(All paths in this plan are under `projects/scrap-arena/`.)

**Interfaces:**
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
    sets `current` and `direct`, calls `action`, restores both
  - `static func link(kind: StringName, at: Vector3) -> void`: appends to
    `current.links` and emits `events.linked`; does nothing when `current` is
    null
  - `static func owner_of(robot: RobotBody) -> Owner`: PLAYER for a
    `PlayerRobot`, ENEMY for an `EnemyRobot`, NONE otherwise
  - `static func reset() -> void`: clears `current`, `direct` and the id
    counter
  - link kinds: `&"fall"`, `&"break"`, `&"module"`, and in later tasks
    `&"explode"` and `&"ignite"`
- Produces: `ProjectileSystem.chain_owner: Chains.Owner` (default PLAYER);
  `FallingPiece.chain: Chains.Chain`.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage1.gd`.

  A helper `_bare_world() -> Node3D` adds a `Node3D` to the root with a
  `StaticBody3D` floor (a 100 x 1 x 100 m box on `Layers.WORLD`, top at y = 0)
  and returns it. Pieces are built with `Building.add_piece` from piece types
  made in the test (`PieceType.new()` with `size`, `health_per_cubic_metre`,
  `density`).

  ```gdscript
  # A player chain started by a shot: the pillar it breaks is no link, the slab
  # it held falls as a "fall" link of the same chain.
  func _check_a_shot_starts_a_player_chain() -> void:
      # pillar 1 x 4 x 1 on the floor, slab 4 x 0.5 x 4 on it, centred
      var chains: Array[Chains.Chain] = []
      Chains.events.linked.connect(func(c, _k, _a): if not chains.has(c): chains.append(c))
      var shots := ProjectileSystem.new()           # chain_owner left at PLAYER
      world.add_child(shots)
      shots.spawn(pillar.global_position + Vector3(0, 0, 5), Vector3(0, 0, -80), Layers.PLAYER_SHOTS, 1.0e6)
      await _physics_frames(10)
      _expect(chains.size() == 1 and chains[0].owner == Chains.Owner.PLAYER
          and chains[0].links == [&"fall"], "...")

  # The same with chain_owner = ENEMY and Layers.ENEMY_SHOTS: one ENEMY chain.
  func _check_an_enemy_shot_starts_an_enemy_chain() -> void

  # A slab falling from 4 m onto a weak standing box (health 1) breaks it: a
  # "break" link of the chain that let the slab fall, after its "fall".
  func _check_a_crush_is_a_link_of_the_falling_pieces_chain() -> void
      # expect chain.links == [&"fall", &"break"]

  # Outside any action (a test calling break_piece directly) nothing is linked
  # and no error is printed.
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
  - `ProjectileSystem._apply_hit`: run the `take_hit` call inside
    `Chains.run(Chains.start(chain_owner), ..., true)`.
  - `PlayerRobot._ram`: run each strike's blow (the `take_hit` and the
    `knock_over`) inside `Chains.run(Chains.start(Chains.Owner.PLAYER), ..., true)`.
  - `Building._fall` and `_scatter_fragments`: set `body.chain = Chains.current`
    on every body they make.
  - `FallingPiece._physics_process`: run each pending `take_hit` inside
    `Chains.run(chain, ..., false)`.
  - `Building._collapse`: `Chains.link(&"fall", body.global_position)` for
    each piece `_graph.settle()` lets fall, not for the bodies passed in (a
    knocked-over prop is the ram's direct act).
  - `Building.break_piece`: `Chains.link(&"break", piece.global_position)`
    when `not Chains.direct`.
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

### Task 2: Explosives and the reactor

Reactions become data, the storage tanks become explosive, and an explosive
whose health runs out burns its fuse and explodes, a computed blast that
damages, breaks, pushes and sets off what is in its radius.

**Files:**
- Create: `game/scripts/chains/reaction.gd`
- Create: `game/scripts/chains/explosion.gd`
- Create: `game/scripts/chains/reactor.gd`
- Create: `game/scenes/effects/blast.tscn`, `game/scenes/effects/fuse.tscn`
- Modify: `game/scripts/structures/piece_type.gd` (`@export var reaction: Reaction`)
- Modify: `game/scripts/robots/module_type.gd` (`@export var reaction: Reaction`,
  read only from Task 5)
- Modify: `game/scripts/structures/building.gd` (`var reactor: Reactor`)
- Modify: `game/scripts/structures/building_piece.gd` (`take_hit` at zero health)
- Modify: `game/scripts/effects/impact_effects.gd` (`on_fuse_started`,
  `on_exploded`; the new kinds in `KINDS` and `SCENES`)
- Modify: `game/scripts/arena.gd` (`var reactor: Reactor`, made and wired in
  `_ready`; `watch_robot` in `_spawn_player` and `_spawn_enemy`)
- Modify: `game/data/structures/storage_tank.tres` (its reaction)
- Create: `game/data/reactions/storage_tank.tres`
- Test: `game/tests/test_chains_stage2.gd`

**Interfaces:**
- Consumes: `Chains` (Task 1).
- Produces, in `reaction.gd`: `class_name Reaction extends Resource`,
  `enum Kind { INERT, EXPLOSIVE, FLAMMABLE }`, and exports with these
  defaults: `kind := Kind.INERT`, `blast_radius := 6.0`,
  `blast_damage := 90.0`, `blast_push := 8.0` (m/s given to a loose body at
  the centre), `fuse_seconds := 1.0`, `burn_seconds := 10.0`,
  `burn_share_per_second := 0.12` (the share of its max health a burning
  thing loses per second), `spread_radius := 2.0`, `ignite_delay := 1.5`.
  `func is_explosive() -> bool`, `func is_flammable() -> bool`,
  `func ignitable() -> bool` (explosive or flammable). A null reaction means
  inert.
- Produces, in `explosion.gd` (pure, `class_name Explosion extends RefCounted`):
  - `const SHIELD_SHARE := 0.5`
  - `static func damage_at(reaction: Reaction, distance: float, shielded: bool) -> float`:
    `blast_damage * (1 - distance / blast_radius)`, 0 at or beyond the
    radius, times `SHIELD_SHARE` when shielded
  - `static func push_at(reaction: Reaction, distance: float) -> float`: the
    same linear fall-off on `blast_push`
  - `static func nearest_point(box: AABB, center: Vector3) -> Vector3`
- Produces, in `reactor.gd` (`class_name Reactor extends Node3D`):
  - `enum State { IDLE, FUSING, BURNING, CHARRED, SPENT }`
  - signals `fuse_started(thing: Node3D, at: Vector3)`,
    `exploded(at: Vector3, reaction: Reaction)`
  - `var paused := false`
  - `func watch_building(building: Building) -> void`: sets
    `building.reactor`, keeps every piece whose type has a reaction that is
    not INERT, and
    connects to `piece_broken` (a broken piece leaves the reactor)
  - `func watch_robot(robot: RobotBody) -> void` (robots take blast damage;
    Task 3 adds heat, Task 5 reactive modules)
  - `func state_of(thing: Node3D) -> State` (IDLE for anything it does not
    keep)
  - `func start_fuse(thing: Node3D) -> void`: only from IDLE, under
    `Chains.current`, which the fuse keeps
  - `func watched_count() -> int`
- Produces: `Building.reactor: Reactor` (null without one: explosive pieces
  then break at zero health as before); `Arena.reactor: Reactor`.

The blast, run when a fuse ends, under the fuse's chain:

1. `Chains.link(&"explode", center)`, the centre being the middle of the
   thing's box; the thing becomes SPENT.
2. A sphere query of `blast_radius` on
   `WORLD | PLAYER | ENEMIES | PROPS | FRAGMENTS`, each collider once:
   - a standing `BuildingPiece` other than the source:
     `take_hit(Explosion.damage_at(...), point, direction * blast_push)`,
     `point` being `nearest_point(piece.box(), center)`;
   - a `RobotBody`: the point is where a ray from the centre to
     `get_center_global()`, on `PLAYER | ENEMIES`, meets it (its centre if
     the ray starts inside); `take_hit` as above;
   - a rigid body that is not frozen: `apply_central_impulse(direction * push_at(...) * mass)`;
   - **shielded** when a ray from the centre to the point, on `WORLD`,
     excluding the target and the source, hits something more than 0.05 m
     before the point.
   All of it runs with `Chains.direct` false, so a piece broken by the blast
   is a "break" link.
3. Every kept thing other than the source, still IDLE and with its box within
   the radius: an explosive starts its fuse (Task 3 adds: a flammable one
   catches fire).
4. The source breaks, a standing piece through `building.break_piece(piece)`
   inside `Chains.run(chain, ..., true)` so its own break is not a second link.

The three kinds of damage of `m2-machines-design.md` do not exist yet; when
they do, the blast's `take_hit` deals impacts.

Fuses count down in `_physics_process` unless `paused`. During its fuse an
explosive still stands and holds up what rests on it.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage2.gd`,
  using a bare world as in Task 1 with a `Reactor` child that watches its
  building, and piece types made in the test with
  `reaction = Reaction.new()` set to EXPLOSIVE.

  ```gdscript
  func _check_the_fall_off() -> void:
      # damage_at at 0, half the radius, the radius and beyond: 90, 45, 0, 0;
      # shielded at half the radius: 22.5; push_at at half the radius: 4.0
  func _check_a_spent_explosive_burns_its_fuse() -> void:
      # take_hit(health) under a PLAYER chain: state FUSING, still standing and
      # holding a slab on it; still standing at fuse_seconds - 2 ticks;
      # SPENT and broken 2 ticks after fuse_seconds; exploded emitted once;
      # chain.links begins [&"explode"]
  func _check_the_blast_damage_falls_with_distance() -> void:
      # two 1 x 2 x 1 boxes with health 1000 whose nearest points lie 2 m and
      # 4 m from the centre: they lose damage_at(2) and damage_at(4) within 0.01
  func _check_a_wall_shields() -> void:
      # a box at 3 m in the open and one at 3 m behind a 4 x 3 x 0.5 wall:
      # the shielded one loses half of the open one's loss
  func _check_the_blast_breaks_a_pillar_and_what_it_held_falls() -> void:
      # links after "explode" contain "break" (the pillar) and "fall" (the slab)
  func _check_a_robot_in_the_blast_loses_cube_health() -> void
      # the vehicle at 3 m: its summed cube health drops
  func _check_a_loose_body_is_pushed_away() -> void
      # a RigidBody3D box at 3 m moves away from the centre
  func _check_explosives_set_each_other_off_once_each() -> void
      # Review Focus 1: three explosives 2 m apart; set off the first; all
      # three explode exactly once (count exploded); each exploded on the
      # same chain; no error printed
  func _check_shooting_a_fusing_explosive_changes_nothing() -> void
      # Review Focus 2: take_hit again during the fuse: it explodes once, at
      # the first fuse's end
  func _check_without_a_reactor_it_breaks_as_before() -> void
  func _check_the_district_tanks_are_explosive() -> void
      # the district scene: every storage_tank piece is kept by
      # arena.reactor, with fuse_seconds 1.0
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage2.gd`
  Expected: parse error, `Reaction` not declared.

- [ ] **Step 3: Implement `Reaction`, `Explosion` and `Reactor`** with the
  interfaces and the blast above.

- [ ] **Step 4: Hook the pieces and the arena.**
  - `BuildingPiece.take_hit`: when health reaches zero, its type is explosive
    and `building.reactor` is set, call `building.reactor.start_fuse(self)`
    instead of `break_piece`.
  - `Arena._ready`: make `reactor`, add it, `watch_building` every building
    the level built, and connect `fuse_started` and `exploded` to the
    effects. `_spawn_player` and `_spawn_enemy` call `reactor.watch_robot`.
  - `data/reactions/storage_tank.tres`: EXPLOSIVE, `blast_radius = 10.0`,
    `blast_damage = 160.0`, `blast_push = 12.0`, `fuse_seconds = 1.0` (first
    values, for the owner's play test). `storage_tank.tres` points at it.

- [ ] **Step 5: The fuse and blast effects.**
  - `fuse.tscn`: a glow on the explosive that flashes faster and faster over
    `fuse_seconds`, with spitting sparks. `ImpactEffects.on_fuse_started` shows
    it on the thing and frees it when the thing is SPENT or gone.
  - `blast.tscn`: a one-shot fireball with a ring of dust, in the cel look,
    ending within `MAX_CLOUD_SECONDS`.
  - `on_exploded` bursts it at the centre and shakes the camera by distance,
    through `CameraRig.add_shake` as `on_struck` does.
  - Both kinds respect `MAX_PER_KIND`.

- [ ] **Step 6: Run the test and the whole suite.** The test prints
  `chains stage 2: PASS`; the suite prints nothing.

- [ ] **Step 7: Captures.** A scenario `--scenario=chain-tank-fuse` in
  `DevRunOptions` (district: the camera on the nearest storage tank, its
  health spent under a player chain at frame 30, captured 0.5 s into the fuse)
  and `--scenario=chain-tank-blast` (captured 0.15 s after the explosion).
  Native captures to
  `workspace/2026-12-25_scrap-arena/captures/chains-stage-2-fuse.png` and
  `-blast.png`. Check with `gameplay-visual-review`: the fuse reads as about
  to blow, and the blast does not hide the enemies' telegraphs for longer
  than the dust cloud already does.

- [ ] **Step 8: Evidence and commit.** `evidence/chains-stage-2.md`; Result
  line; commit
  `Make Scrap Arena explosives burn a fuse and explode as a computed blast (chains stage 2)`.

---

### Task 3: Fire

Flammable things catch fire from a blast or a burning neighbour, burn down,
break when their health runs out, char, and heat the robots beside them. An
explosive that catches fire burns its fuse.

**Files:**
- Modify: `game/scripts/chains/reactor.gd`
- Create: `game/scripts/effects/fire_effects.gd`
- Create: `game/scenes/effects/flames.tscn`, `game/scenes/effects/smoke.tscn`
- Modify: `game/scripts/arena.gd` (`FireEffects` made and connected; the
  reactor paused while the workshop is open)
- Test: `game/tests/test_chains_stage3.gd`

**Interfaces:**
- Consumes: `Reactor`, `Reaction`, `Chains` (Tasks 1 and 2).
- Produces, on `Reactor`:
  - `const FIRE_TICK := 0.25`
  - `const HEAT_RADIUS := 1.5`
  - `const HEAT_DAMAGE_PER_SECOND := 4.0`
  - signals `ignited(thing: Node3D)` and `charred(thing: Node3D)`
  - `func ignite(thing: Node3D) -> void`: only from IDLE; an explosive starts
    its fuse instead; under `Chains.current`, with `Chains.link(&"ignite", ...)`
  - `func burning() -> Array[Node3D]`
- Produces: `class_name FireEffects extends Node3D` with
  `const MAX_FIRES := 32`, `func on_ignited(thing: Node3D) -> void` and
  `func on_charred(thing: Node3D) -> void`.

The fire rules, run every `FIRE_TICK` of physics time unless `paused`:

- **Burning:** a standing piece takes
  `burn_share_per_second * max_health * FIRE_TICK` through `take_hit`, under
  its fire's chain with `direct` false, so burning through is a "break" link.
  After `burn_seconds` it is CHARRED and emits `charred`. A charred thing
  never catches fire again.
- **Spreading:** every IDLE ignitable thing within a burning thing's
  `spread_radius`, measured between their boxes, adds `FIRE_TICK` to its
  exposure; one exposed to no fire has its exposure reset to 0. At its own
  `ignite_delay` it catches fire, under the chain of the fire that reached
  it (the nearest when several do). Fixed delays, no chance.
- **Heat:** each watched robot within `HEAT_RADIUS` of a burning thing's box
  takes `HEAT_DAMAGE_PER_SECOND * FIRE_TICK` once per tick, through
  `take_hit` at its nearest point to that fire, under that fire's chain.
- **The blast** (Task 2, step 3) now also ignites the flammable things in its
  radius.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage3.gd`,
  in a bare world with a watching `Reactor` and flammable piece types made in
  the test (`Reaction` FLAMMABLE, `burn_seconds = 4.0`,
  `burn_share_per_second = 0.3`, `spread_radius = 2.0`, `ignite_delay = 1.0`).

  ```gdscript
  func _check_a_blast_lights_a_flammable_piece() -> void
      # an explosive with a flammable box at 3 m: after the blast the box is
      # BURNING; links contain &"ignite" after &"explode"
  func _check_burning_wears_a_piece_down_and_it_breaks() -> void
      # health falls by 0.3 * max per second (within one tick); it breaks
      # before 4 s (0.3 * 4 > 1); a "break" link follows its "ignite"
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
      # run a three-box line twice: the ignition times match within one tick
  func _check_a_restart_mid_chain_leaves_nothing() -> void
      # Review Focus 3: district; set off a tank beside a flammable test box
      # and restart while it fuses and burns: after the reload no FireEffects
      # child, no fuse effect, no reactor entry in FUSING or BURNING, and
      # Chains.current is null
  func _check_the_workshop_pauses_the_reactor() -> void
      # Review Focus 4: district with enemies off; a fire 1 m from the player;
      # open_workshop(): over 3 s no heat damage and the fire's burn time
      # does not advance; close it: burning resumes
  func _check_smoke_stays_low() -> void
      # the smoke scene's visibility AABB top is no higher than 4 m above its
      # emitter
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage3.gd`
  Expected: FAIL lines (no `ignite`, no burning).

- [ ] **Step 3: Implement the fire rules in `Reactor`.**

- [ ] **Step 4: `FireEffects`.**
  - Looping flames on each burning thing, sized to its box, with thin, low
    smoke. At most `MAX_FIRES` at once; past that the oldest are reused.
  - On `charred` the flames stop and the thing is drawn darker.
  - A burning thing that is freed takes its flames with it.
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

### Task 4: What falls stays reactive

A reactive piece keeps its reaction and its state when it falls whole: a fuse
runs on, a fire burns on, a hard landing starts an explosive's fuse, and
settled reactive pieces can still be set off or lit. Fragments are inert.

**Files:**
- Modify: `game/scripts/structures/falling_piece.gd` (`var piece_type: PieceType`,
  `var source_piece_id := -1`, set in `replace` and, the type only, in
  `spawn_fragment`)
- Modify: `game/scripts/structures/building.gd` (`func shatter(body: FallingPiece) -> void`)
- Modify: `game/scripts/chains/reactor.gd`
- Test: `game/tests/test_chains_stage4.gd`

**Interfaces:**
- Consumes: Tasks 1 to 3.
- Produces:
  - `FallingPiece.piece_type` and `FallingPiece.source_piece_id`;
  - `Building.shatter(body)`: replaces a whole fallen piece with its type's
    fragments where it lies (`FallingPiece.spawn_fragment`, the mass shared
    by volume as `_scatter_fragments` does), each carrying `body.chain`, then
    frees the body;
  - the `Reactor` follows a kept piece from its `BuildingPiece` to the
    `FallingPiece` that replaces it, by building and `source_piece_id`, when
    `pieces_fell` reports it.

Rules:
- A kept piece that falls keeps its state, chain, fuse time left, burn time
  left and exposure.
- When a fallen explosive's fuse ends, it explodes where it is, and
  `Building.shatter` destroys it.
- A fallen IDLE explosive whose `struck` reports any damage (that is, a
  strike at or above `MIN_CRUSH_SPEED`) starts its fuse under its own chain.
- Settled reactive pieces stay kept: blasts and fires reach them by box
  distance, with no physics query, until they are SPENT or CHARRED. Then the
  reactor drops them.
- A fallen burning piece takes no burn damage (it has no health once fallen).
  It burns, spreads and heats until charred.
- Fragments are never kept.
- A kept node freed by anything else is dropped at the next tick, with no
  error and no explosion.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage4.gd`,
  in a bare world with a watching `Reactor` and an explosive "drum" type made
  in the test (1 x 1 x 1, `blast_radius = 4.0`, `fuse_seconds = 1.0`).

  ```gdscript
  func _check_a_fusing_drum_that_falls_explodes_where_it_lands() -> void
      # drum on a 1 x 4 x 1 pillar; start its fuse, break the pillar under the
      # same chain: the explosion's centre is below 1.5 m; links contain
      # "fall" before "explode"
  func _check_a_burning_slab_burns_on_after_its_fall() -> void
      # flammable slab on two pillars, lit, pillars broken: BURNING after it
      # settles, CHARRED at burn_seconds, then no longer kept
  func _check_a_hard_landing_starts_a_drums_fuse() -> void
      # an IDLE drum dropped from 6 m: FUSING after it lands, SPENT 1 s later
  func _check_a_settled_drum_is_set_off_by_a_blast() -> void
      # a drum standing on the floor, knocked over with
      # building.knock_over(drum, Vector3.ZERO) so it never strikes at
      # MIN_CRUSH_SPEED, settles IDLE; a second explosive 2 m away blows: the
      # drum fuses and explodes
  func _check_a_settled_drum_is_set_off_by_a_fire() -> void
  func _check_fragments_are_inert() -> void
      # a flammable piece broken by a shot: watched_count() drops by one and
      # none of its fragments is kept
  func _check_settled_inert_debris_costs_nothing() -> void
      # an inert pillar knocked over: watched_count() unchanged
  func _check_a_freed_fusing_thing_is_dropped() -> void
      # Review Focus 5: queue_free a fusing fallen drum and a burning one:
      # no error printed, no explosion, watched_count() drops by two
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage4.gd`
  Expected: FAIL lines (the fallen drum is not kept).

- [ ] **Step 3: Implement** the fields, `Building.shatter` and the
  reactor's following of fallen pieces.

- [ ] **Step 4: Run the test and the whole suite.** The test prints
  `chains stage 4: PASS`; the suite prints nothing.

- [ ] **Step 5: Evidence and commit.** `evidence/chains-stage-4.md` (test
  output; no capture); Result line; commit
  `Keep falling Scrap Arena explosives and fires live until spent (chains stage 4)`.

---

### Task 5: Reactive modules

A module type can be explosive or flammable, with the same rules. No module of
the game is reactive yet: which ones are (the battery pack U13 being likely)
is settled with the module batches of `m2-machines-design.md`. Wheel modules
are never flammable. The skin materials (planks and tyres flammable) get their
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
  box is the union of its cubes' boxes in the world.
  - **Explosive:** when the module is destroyed, its fuse starts under the
    chain that destroyed it. The fuse follows the module's place on its
    robot while the robot lives, and stays where it was otherwise. The blast
    hits the robot carrying it like any other.
  - **Flammable:** it burns as a piece does, taking its burn damage through
    `RobotBody.damage_cube` on its standing cubes, and heats and spreads.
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
      # block is BURNING and its cubes lose health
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
into fragments. Two new surfaces, wood and rubber.

**Files:**
- Modify: `art/kit/build_kit.py` (new builders, `PIECES` entries, `SURFACES`
  for `wood` and `rubber`, the hazard band)
- Create: `game/data/models/kit/<id>.glb` and `<id>_fragments.glb` for each
  new piece (exported by the script)
- Create: `game/data/structures/<id>.tres` for each new piece
- Create: `game/data/reactions/fuel_drum.tres`, `gas_cylinders.tres`, `wood.tres`,
  `rubber.tres`
- Create: `game/data/materials/wood.tres`, `game/data/materials/rubber.tres`
- Modify: `game/scripts/levels/look.gd` (`MATERIALS`)
- Modify: `game/scripts/effects/impact_effects.gd` (`KINDS_BY_SURFACE`:
  wood → chips and dust, rubber → dust)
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

**The reactions** (first values, for the owner's play test):

| Reaction | Kind | Radius | Damage | Push | Fuse | Burn s | Burn share/s | Spread | Ignite delay |
|---|---|---|---|---|---|---|---|---|---|
| `fuel_drum` | explosive | 6 | 90 | 8 | 1.0 | | | | 1.5 |
| `gas_cylinders` | explosive | 8 | 120 | 10 | 1.0 | | | | 1.5 |
| `wood` | flammable | | | | | 10 | 0.12 | 2.0 | 1.5 |
| `rubber` | flammable | | | | | 15 | 0.05 | 2.5 | 2.5 |

**The hazard band:** explosive props carry a yellow and black band with a
flame sign, the game's own and not Just Cause 3's, modelled as geometry with
materials of their own and drawn cel shaded with outlines. The props' main
surface stays steel. **The storage tank gets the band too**, since it has been
explosive since Task 2: add it to `build_storage_tank` and re-export
`storage_tank` with the new pieces.

- [ ] **Step 1: Write the failing test** `tests/test_chains_stage6.gd`.

  ```gdscript
  const NEW_PIECES := [&"fuel_drum", &"gas_cylinders", &"pallet_stack", &"timber_post",
      &"plank_wall", &"plank_roof", &"scaffold_frame", &"scaffold_deck", &"tyre_stack"]
  func _check_the_types() -> void
      # each data/structures/<id>.tres loads with its table size, surface,
      # light flag and reaction kind, a model and fragments; every size is a
      # multiple of 0.5
  func _check_the_fragments_fit() -> void
      # each type's fragment_parts() is not empty and every fragment lies
      # within the type's box grown by 0.1 m
  func _check_the_surfaces_draw() -> void
      # Look.material(&"wood") and (&"rubber") exist and draw cel in the
      # district (the cel_look global), as test_m2_stage3 checks the others
  func _check_a_drum_rammed_over_blows() -> void
      # district bare yard: the vehicle rams a fuel_drum at 12 m/s: the drum
      # is knocked over, lands, FUSING, explodes (Task 4's hard landing)
  ```

- [ ] **Step 2: Run it to make sure it fails.**
  Run: `godot --headless --path . -s res://tests/test_chains_stage6.gd`
  Expected: FAIL, the types are missing.

- [ ] **Step 3: Model the pieces.** Add the builders and `PIECES` entries,
  then run
  `blender -b --factory-startup -P ../art/kit/build_kit.py -- --only=storage_tank,fuel_drum,gas_cylinders,pallet_stack,timber_post,plank_wall,plank_roof,scaffold_frame,scaffold_deck,tyre_stack`.
  Expected: the `.glb` pairs in `data/models/kit/` and `kit.blend` saved.
  Then `godot --headless --path . --editor --quit` to import them.

- [ ] **Step 4: Write the data:** the piece types, reactions and materials.

- [ ] **Step 5: Run the test and the whole suite.** The test prints
  `chains stage 6: PASS`; the suite prints nothing.

- [ ] **Step 6: Captures.**
  - A kit preview of the new pieces with
    `blender -b --factory-startup -P ../art/kit/build_kit.py -- --preview=<scratch>/kit-chains.png --only=...`.
  - A native district capture of the props standing, with
    `--scenario=kit-standing` extended to place them. Save it as
    `workspace/2026-12-25_scrap-arena/captures/chains-stage-6-props.png`.
  - Check with `gameplay-visual-review` that the explosives can be told from
    the inert containers and tanks at fighting distance.

- [ ] **Step 7: Evidence and commit.** `evidence/chains-stage-6.md`; Result
  line; commit
  `Model Scrap Arena's explosive and flammable props (chains stage 6)`.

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

  **The owner's chain** must be one of them: one player shot (at a catwalk
  leg, for example) drops the deck onto the drums; their blast lights the
  shed; the fire sets off the gas cylinders; their blast brings down a wall.
  The setups stay clear of the player's start, the enemies' spawn spots and
  the driving lanes. Get the owner's approval of the setup plan before
  building it, as the skill says.

- [ ] **Step 2: Write the failing test** `tests/test_chains_stage7.gd`.

  ```gdscript
  func _check_the_owners_chain() -> void
      # district, enemies off: one ProjectileSystem shot at the chain's first
      # piece. Within 30 s, one PLAYER chain whose links contain, in this
      # order (as a subsequence): &"fall", &"explode", &"ignite", &"explode",
      # then a &"fall" or &"break" of the brick wall's pieces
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
  - `--bench-chain`: after the warm-up, the shot that starts the largest
    setup. Then print frame-time statistics for the rendered frames until
    every fuse is spent, every fire has charred and every piece is at rest,
    with the most falling, burning and effects alive at once, as
    `--bench-collapse` does.

- [ ] **Step 6: Run the test and the whole suite**, after adjusting the
  staging of any moved district test. The test prints `chains stage 7: PASS`;
  the suite prints nothing.

- [ ] **Step 7: Measure.**
  `godot --path . --resolution 1600x900 -- --bench-chain`, three runs, results
  in the evidence. Expected: p95 under 16.7 ms on the development machine.
  If it fails, profile before changing anything (reactor tick, blast
  queries, effects), and record what was found.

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
  whether buildings now break easily enough: at M2 part 1's close the owner
  found that some do not with the guns alone, before explosions existed
  (`projects/scrap-arena/evidence/m2-stage-7.md`, "The owner's answer").
  `-- --hold-fire` keeps the enemies from firing while the owner tries
  chains. Record their words and every number they change, including the
  first values of Tasks 2 and 6.
- [ ] **Step 2:** Apply the changes the owner asks for that are numbers in
  data. Anything else goes back through the design. Run the whole suite.
- [ ] **Step 3:** Record in `projects/scrap-arena/README.md`'s decision log
  (owner's verdict, numbers changed) and in `evidence/chains-stage-8.md`.
  Mark part 1 done in the design document's status.
- [ ] **Step 4:** Commit, push `chains-part-1`, open the pull request to
  `concept/scrap-arena`, and write the part 2 plan from the design's part 2
  with what the play test taught.
