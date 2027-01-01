# Scrap Arena explosive shell Implementation Plan

> **Status: under way** (written in #235; the code is #243). It is the
> next thing to build (owner, 2026-12-31, `projects/scrap-arena/direction.md`,
> "The shell is the next thing to build"). It needs nothing that is not in the
> code: neither the damage kinds nor the chains.
>
> **Checked against the code at `cfe6bea`** on 2026-12-31, and tried on the
> kit's real pieces and machines:
> `projects/scrap-arena/evidence/explosive-shell-235.md`.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every shot of the heavy cannon explodes where it lands, whoever fires
it. It digs a bowl in a wall, hurts the machines beside the point of impact and
throws loose parts away.

**Architecture:** The blast is the chains plan's own (its Task 2, blast steps 2
and 3), built first and alone: `Explosion` (the rule), `Reaction` (its numbers)
and `Reactor.blast_at` (what it does to a level). The chains plan later adds
the fuses, the fires and the chains to the same three files, so nothing here
is temporary. A weapon's shots explode when its data says so
(`ModuleType.blast_share`).

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics). No Blender work and no new
assets: the explosion's effect and sound are in the game (#100).

## The owner's answers

All on 2026-12-31.

1. **Always explosive, until there is ammunition.** Asked whether, until then,
   every shot of the tank explodes or a key switches normal and explosive, the
   owner answered in the producer's chat: "sempre esplosivo". So this plan
   builds no key and no solid shot. Both come with `ammunition-plan.md` ("Tutti
   e due", given earlier the same day in nora-game-designer's chat).
2. **Enemies too.** In nora-game-designer's chat, asked whether the enemy tanks
   fire it as well, against the advice to keep it to the player for now: "si se
   sono carri o usano un cannone di quel tipo" ("yes, if they are tanks or use
   a cannon of that type"). In the partner's chat, to the same question:
   "anche i nemici fanno colpi esplosivi" ("enemies fire explosive shots too").
   Enemies' other guns stay as they are.

## Decisions this plan takes

The game designer's calls, which the owner can overturn at the trial (Task 3).

- **D1. It belongs to the weapon.** Any machine that carries the
  `heavy_cannon` fires it: today the player's tank, the siege tank and the
  leader (data, `data/robots/`). A later gun of that type gets it from three
  numbers in its data.
- **D2. The numbers.** Half of the shot's damage is its hit and half is its
  blast at the centre: 22.5 and 22.5 of today's 45 (data,
  `heavy_cannon.tres`). Radius 2 m, push 4 m/s. All first values, from
  `weapons-and-damage-design.md` (section 3) and `ammunition-plan.md`. The
  module's level and bonuses scale both halves, since both are shares of
  `RobotModule.damage()`.
- **D3. The hit first, then the blast,** in the same physics frame. The blast
  reads the cubes still standing after the hit.
- **D4. The blast is the chains plan's:** linear fall-off to each cube's centre
  (its D2), halved by each standing cube in between (its D1), the same result
  in any order, and robots take it as one hit at their nearest point (its D4).
- **D5. What the shell strikes takes the whole blast, if it has no cubes of
  the kit:** a robot, or a piece of the M1 arena's house. It takes a second
  `take_hit`, of 22.5, at the point of impact. A direct hit therefore deals
  what it deals today: on the tank and the vehicle, from every side tried, the
  damage and the cubes gone were the same (measured).
- **D6. It hurts whoever stands there,** its own side and the one who fired
  included: a shell fired into a wall within 2 m hurts the player. A shell that
  misses a machine by 1 m deals it about 11, where today's deals none (worked
  out; 6.5 as built, see the evidence). A wall between the two shields it.
- **D7. No limit, no key and no counter** until the ammunition plan. Nothing in
  the HUD changes.
- **D8. Before the damage kinds, brick takes the blast once.** A shell opens 4
  or 5 cubes of a brick wall, 1 to 1.5 m across. After the damage kinds it will
  open 7, 1.5 m across. Concrete, steel and machines do not change (measured).
  **Replaced after the trial** (owner, 2027-01-01): about 2.5 m in brick and 1 m
  in sheet metal, before the damage kinds. See `brick-and-sheet-metal-design.md`.

What one shell does, from the evidence: a one-cube steel column is cut; a
concrete wall loses one cube; 3 shells cut the concrete pillar and 4 the water
tower's leg. These are plan 1b's D11 bounds for the cannon, so its band of 2 to
4 shots holds.

## Not in this plan

- Fuses, fire, exploding tanks and drums, chain links: `chains-plan.md`. A
  shell beside a storage tank only digs it.
- Damage by kind: `damage-kinds-plan.md`.
- Stocks, the counter, boxes, incendiary rounds: `ammunition-plan.md`.
- New art for the shell in flight. It keeps today's tracer.

## Global Constraints

The damage kinds plan's Global Constraints apply here as written: engine and
tools, the cel look, deterministic rules, branch, commits, paths, commands, the
whole suite, the M2 benches, the pattern of the tests, and repository content
in English. In addition:

- **Earlier work keeps working.** A check that measures one hit of the cannon
  on a cube may be rewritten to the shell's hit and blast, each with a comment
  naming D2. A check on anything else is not rewritten.
- **Evidence** goes in `projects/scrap-arena/evidence/explosive-shell.md`, one
  section per task. Every task ends with a **Result** line here and a commit.

## Review Focus

1. **The piece may be gone.** The hit can destroy the last cube of what it
   struck, split it or destroy the robot, before the blast runs. No error, and
   what stands around takes the blast. Task 2.
2. **Order-free.** Two buildings built in opposite orders lose the same cubes.
   Task 1.
3. **A burst of shells.** The leader and a siege tank fire in the same moment
   as the player: every explosion is seen, and none is cut short. Task 3.

---

### Task 1: The blast

**Files:**
- Create: `game/scripts/chains/reaction.gd`, `explosion.gd`, `reactor.gd`
- Modify: `game/scripts/structures/building.gd` (`get_fallen()`)
- Test: `game/tests/test_blast.gd`

**Interfaces:**
- `class_name Reaction extends Resource`, with only `blast_radius := 6.0`,
  `blast_damage := 45.0` and `blast_push := 8.0`, the chains plan's defaults.
- `class_name Explosion extends RefCounted`, as the chains plan's Task 2 gives
  it: `SHIELD_SHARE`, `damage_at`, `push_at`, `crossed`.
- `Building.get_fallen() -> Array[FallingPiece]`: every body that fell and is
  still there, settled or held ones included.
- `class_name Reactor extends Node3D`:
  - `func watch_building(building: Building) -> void`
  - `func blast_at(center: Vector3, blast: Reaction, struck: Node3D = null,
    along := Vector3.ZERO) -> void`: the chains plan's blast steps 2 and 3
    ("Read" and "Apply"), over the watched buildings, without a source and
    without a kind. `struck` is what the shell hit and `along` the shot's
    direction, of length 1 (D5).

Three details those steps leave open:
- The ray that finds a robot's nearest point ignores the other robots.
- `struck` takes `take_hit(blast_damage, center, along * blast_push)`. Its
  direction is the shot's, since from the centre to itself there is none. A
  robot in `struck` is not hit a second time as one in reach. A piece with
  cubes is no exception to the rule for cubes, and a `struck` freed or being
  freed is skipped.
- A `FallingPiece` the blast pushes up is told so: `sent_up(push.y)`, or the
  rebound limit takes that speed away (`landing-damage-design.md`, D9c).

- [x] **Step 1: Write the failing test** `tests/test_blast.gd`, in a bare world
  with a floor, a `Building` and a `Reactor` that watches it:

  ```gdscript
  # damage 90, radius 6: at 0, 3, 6 and 7 m with nothing crossed 90, 45, 0, 0;
  # at 3 m, one cube crossed 22.5, two 11.25. push_at(3) of 8: 4.
  func _check_the_fall_off() -> void

  # A wall one cube thick, cube health 1000, a blast 1 m in front of it: every
  # cube in the radius loses damage_at(its distance, cubes crossed) within
  # 0.01, and the others nothing.
  func _check_each_cube_loses_its_own_share() -> void

  # A wall three cubes thick: on the blast's axis the second layer loses
  # damage_at(d2, 1) and the third damage_at(d3, 2).
  func _check_cubes_behind_standing_cubes_take_less() -> void

  # Review Focus 2: the same walls added in opposite orders, the same blast:
  # the same cells gone and the same health left within 0.001.
  func _check_the_blast_does_not_depend_on_order() -> void

  # The vehicle 1 m from the centre loses health; behind a wall at the same
  # distance, less; beyond the radius, none.
  func _check_a_robot_in_the_blast_takes_a_hit() -> void

  # Two robots in line from the centre, both in reach: both lose health.
  func _check_one_robot_does_not_hide_another() -> void

  # A part that fell and settled in the radius loses cubes. A loose one is
  # pushed away, and one pushed up keeps that speed on its next landing check.
  func _check_what_has_fallen_takes_it_too() -> void

  # Pieces without cubes in the radius (the M1 house's) lose nothing, unless
  # struck: then the whole blast (D5).
  func _check_a_piece_without_cubes() -> void
  ```

- [x] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `Explosion`.
- [x] **Step 3: Implement.**
- [x] **Step 4: Run the test** (`blast: PASS`), then the whole suite.
- [x] **Step 5: Evidence and commit.** Section "The blast"; Result line; commit
  `Add Scrap Arena's blast on cubes and robots (explosive shell, task 1)`.

**Result:** done on 2026-12-31. `test_blast.gd` and the whole suite pass
(`projects/scrap-arena/evidence/explosive-shell.md`, "The blast").

---

### Task 2: The cannon fires it

**Files:**
- Modify: `game/scripts/robots/module_type.gd` ("Weapon" group:
  `blast_share := 0.0`, `blast_radius := 0.0`, `blast_push := 0.0`)
- Modify: `game/data/modules/heavy_cannon.tres` (0.5, 2.0, 4.0)
- Modify: `game/scripts/robots/robot_module.gd` (`hit_damage()`, `blast()`)
- Modify: `game/scripts/projectile_system.gd` (`spawn`, `_apply_hit`,
  `reactor`, `blasted`)
- Modify: `game/scripts/robots/robot_body.gd` (`fire_weapons_at`),
  `game/scripts/enemies/enemy_robot.gd` (its own `spawn` call)
- Modify: `game/scripts/arena.gd` (`reactor`, made before the player is
  spawned, watching every building of the level; given to `projectiles`,
  `enemy_projectiles` and each system of `_projectiles_for`; `blasted` wired
  to the effects in `_connect_effects`)
- Modify: `game/scripts/effects/impact_effects.gd`, `blast.gd` (a size)
- Modify: `game/tests/test_fire_signal.gd` (its own `spawn`: the argument),
  `game/tests/test_cubes_split.gd` (`_check_each_weapon_cuts_a_column` fires
  each weapon's hit and blast)
- Test: `game/tests/test_explosive_shell.gd`

**Interfaces:**
- `RobotModule.hit_damage() -> float`: `damage() * (1 - blast_share)`.
  `RobotModule.blast() -> Reaction`: null when `blast_share` is 0, otherwise
  the type's radius and push with `damage() * blast_share`. `damage()` stays
  the whole, which the workshop and the hangar show.
- `ProjectileSystem.spawn(from, velocity, collision_mask, damage := 0.0, blast:
  Reaction = null)`. The blast is kept per projectile, as the damage is, and
  `_remove_at` and `clear` keep the lists in step.
- `ProjectileSystem.reactor: Reactor`. In `_apply_hit`, after `take_hit`: with
  a blast and a reactor, `reactor.blast_at(hit_position, blast, collider,
  velocity.normalized())`, then `blasted.emit(hit_position, blast)`. The
  ground and anything else it hits set it off too. A shell that runs out of
  `lifetime` does not explode.
- `ImpactEffects.blast(at, of_steel := true, size := 1.0)`: the size scales the
  drawing (`Blast.start` takes it last), the sound's `strength` and the shake.
  A shell is not of steel, and its size is `blast_radius / 5`, 0.4 (first
  value, the chains plan's rule). The comment "Nothing in the game explodes
  yet" goes.
- `ImpactEffects.MAX_BLASTS` goes from 4 to 8 (first value). An explosion is
  drawn for 3.8 s and the player's cannon fires every 1.5 s (data), so it alone
  keeps three, and the enemies add theirs.

- [x] **Step 1: Write the failing test** `tests/test_explosive_shell.gd`:

  ```gdscript
  # heavy_cannon: 22.5 and a blast of 22.5, 2 m, 4 m/s. vehicle_gun: its whole
  # damage and no blast. At level 2 both halves of the cannon grow alike.
  func _check_the_cannon_alone_has_a_blast() -> void

  # Two projectiles in flight, one with a blast, a third spawned and the first
  # removed in between: only the one with a blast explodes.
  func _check_a_projectile_carries_its_blast() -> void

  # On a brick wall with cube health 1000, the cube hit loses
  # 22.5 + damage_at(its distance, 0), every other cube in 2 m its own share.
  func _check_a_shell_hits_and_then_blasts() -> void

  # On the tank and the vehicle, from four sides: the summed cube health lost
  # and the cubes gone equal those of one take_hit of 45 at the same point.
  func _check_a_direct_hit_is_as_hard_as_before() -> void

  # The player's tank, a siege tank and the leader each fire at the ground 1 m
  # from a machine: it loses health. The vehicle's gun does the same: none.
  func _check_whoever_carries_the_cannon_fires_it() -> void

  # Fired into a wall 1 m ahead, the player's own tank loses health; 3 m
  # ahead, none.
  func _check_a_shell_hurts_its_own_side() -> void

  # Review Focus 1: a shell that destroys a one-cube piece, and one that
  # destroys a robot: no error, and what stands around takes the blast.
  func _check_the_blast_outlives_what_it_struck() -> void

  # Kit pieces, at a cube's centre and towards its corner: a brick_wall is
  # opened through, a steel_column is cut. Prints the cubes gone, the hole's
  # width, and the shells that cut concrete_pillar and water_tower_leg.
  func _check_a_shell_meets_its_targets() -> void

  # Restart with shells in flight: none is left, and the new level's reactor
  # watches the new buildings only.
  func _check_a_restart_leaves_nothing() -> void
  ```

- [x] **Step 2: Run it to verify it fails.**
- [x] **Step 3: Implement.**
- [x] **Step 4: Run the tests** (`explosive shell: PASS`, `cubes split: PASS`),
  then the whole suite. Name in the evidence each check rewritten under the
  Global Constraints, with what it checked before and now.
- [x] **Step 5: Compare** the holes and the cut times with
  `evidence/explosive-shell-235.md`. If the steel column is not cut, or a
  column takes more than 4 shells, stop and ask the game designer in the issue.
- [x] **Step 6: Evidence and commit.** Section "The cannon"; Result line;
  commit `Make Scrap Arena's cannon shells explode (explosive shell, task 2)`.

**Result:** done on 2026-12-31. The holes and the shells to cut a column are those
of #235 (`projects/scrap-arena/evidence/explosive-shell.md`, "The cannon").

---

### Task 3: The gate and the owner's trial

- [x] **Step 1: Captures** in the district with the `gameplay-visual-review`
  skill, to `workspace/2026-12-25_scrap-arena/captures/explosive-shell-*.png`:
  a shell on a brick wall 0.15 s after it lands and the hole 3 s after, and the
  player under fire from two tanks. The explosion does not hide an enemy's
  warning line for longer than the dust of a hit does today, and it reads
  smaller than the storage tank's will.
- [x] **Step 2: The waves.** Run `ammo_bot.gd`
  (`evidence/ammunition-plan-198/`) for the vehicle and the tank with
  `aim=core`, both policies, and `aim=sweep` with its three seeds, on the
  commit before this plan and on this one. Record waves won and lost side by
  side, and how long the first wave lasts for a sweeping player (#145). It is no
  gate, but if a design that won its run now loses it, tell the game designer
  before the trial. If the enemies' shells make it too hard, the first number to
  lower is their blast's damage (the partner's suggestion, `direction.md`).
- [x] **Step 3: Frame time.** p95 under 16.7 ms at 1600 x 900 in the M2
  benches, and with the player's tank firing without pause at the district's
  buildings while two siege tanks fire back. Record the time of one `blast_at`
  too.
- [ ] **Step 4: The trial.** A build and its command lines for the tank and the
  vehicle. The owner judges:
  - whether the hole and the explosion are the size they had in mind;
  - whether enemy shells landing close are fair, and can be dodged, and
    whether enough cover is left standing;
  - whether hurting yourself at close range is right;
  - whether the sound tires at a shot every 1.5 s.
- [ ] **Step 5:** Record the answers word for word, with the date and the chat.
  Apply a change of value with its test. Open an issue for anything larger.
- [ ] **Step 6:** Commit
  `Record the owner's trial of Scrap Arena's explosive shell (explosive shell, task 3)`.

**Result:** steps 1 to 3 done on 2026-12-31: every p95 is under 16.7 ms, and the
bot's waves show no large change (`projects/scrap-arena/evidence/explosive-shell.md`,
"The gate"). The owner's trial is still to come.
