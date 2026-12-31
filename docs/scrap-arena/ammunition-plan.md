# Scrap Arena ammunition Implementation Plan

> **Status: written, not started** (issue #71). It runs after the chains plan
> (`docs/scrap-arena/chains-plan.md`) and its play test, and before speeds.
> This is the owner's order of 2026-12-29 (`projects/scrap-arena/direction.md`,
> "The code order"). Neither the chains plan nor the damage kinds plan was
> built when this was written, so "Assumptions" lists what this plan takes
> built when this was written, so "Assumptions" lists what this plan takes
> from them, and Task 0 checks each point before any code.
>
> **Checked against the code at `16b466e`** on 2026-12-31 (issue #198), and
> against the two plans before it as they were corrected in #170 and #177. The
> shots a wave takes and what a shell does to the kit's pieces were measured:
> `projects/scrap-arena/evidence/ammunition-plan-check-198.md`. What waits is
> named where it matters: the damage kinds and the chains (not built), and the
> open pull requests listed under "Assumptions".

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The player's guns draw on a limited stock. Each gun has a standard
type and a special one, and one key switches between them. Standard types are
refilled after every wave, and enemies drop boxes of them. Special types come
from crates in the level: incendiary rounds light what burns, and a
high-explosive shell carries a small blast. The player can always read which
type is loaded and what is left. Contact weapons and enemies use none of this.

**Architecture:**
- **`AmmoType`**, a resource: one ammunition type and its numbers.
  `ModuleType.ammo_types` lists a weapon's types, standard first.
- **`AmmoStock`**, a plain object with no scene: what is held of each type,
  which slot (A or B) is selected, and which type a weapon fires now. The
  `Arena` keeps it, as it keeps the `Inventory`, because the player's robot is
  freed and built again at every workshop.
- **Firing.** `RobotBody.fire_weapons_at` asks its `ammo`, when it has one,
  for the type each weapon fires. Only the player's robot is given one. A
  robot without one fires as today, with no limit.
- **Special hits.** Each special type has a `ProjectileSystem` of its own, as
  each enemy type has today (`Arena._projectiles_for`). It has its own colour
  and knows its `AmmoType`, so a hit can light a piece or set off a blast
  through the chains plan's `Reactor`.
- **`AmmoPickup`**, a box or a crate on the floor, collected within today's
  salvage reach.
- **`AmmoCounter`**, a HUD control beside the crosshair.

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics). No Blender work: the box,
the crate and their markers are built from primitives, as `SalvageMarker` is.

**Execution:** subagent-driven (`superpowers:subagent-driven-development`), as
the plans before it, unless the owner chooses otherwise.

**Spec:**
- `docs/scrap-arena/weapons-and-damage-design.md`: section 3 (ammunition),
  section 5 (the cut-time bands with ammunition types), section 6, step 2
  (this plan's scope), section 7 (what the player sees), "What the data
  holds" and "Checks for the later plans".
- `projects/scrap-arena/direction.md`, "Weapons, ammunition and damage kinds,
  2026-12-29".

## How numbers are marked

- **data**: read from the game's data or code, with the source cited;
- **measured**: from an evidence file, cited;
- **first value**: the game designer's call, set so the build can start, and
  changed by the owner's play test (Task 7) or by the measurement named
  beside it. A number computed from first values is a first value too;
- **owner**: decided by the owner, cited.

Data was read at `cb04af6`, the head of `concept/scrap-arena` when this was
written, and again at `16b466e`. A constant in a task's Interfaces is a first
value unless it is marked otherwise.

## The owner's answers

Asked by nora-game-designer in its chat on 2026-12-30, the last on 2026-12-31.
The words in brackets are the options the owner chose. No question is open.

1. **Where ammunition comes from.** `direction.md` listed this as still open.
   The workshop refills the standard types free after every wave, a destroyed
   enemy drops a box of standard ammunition, and crates in the level hold the
   special types ("Sì, tutte e tre"). (D5, D6, D7)
2. **How a box or a crate is collected.** By driving over it, as salvage is
   today ("Passandoci sopra"), not by standing still as for rubble cubes.
   (D8)
3. **Special ammunition at the start of a run.** A full stock, once per run
   ("Scorta piena"). (D5)
4. **The high-explosive hole.** About 1.5 m across in a brick wall, computed
   with the chains plan's shielding (its D1), instead of the design's 2.6 m
   (D10). It stays so, and the owner judges it at the play test ("1,5 m, poi
   lo provo").
5. **The heavy cannon keeps both types.** Asked again on 2026-12-31, in the
   same chat: solid shot as the standard type and the high-explosive shell as
   the special one, with C to switch ("Tutti e due"). (D1, D3)

## Coverage of the design

| Design | Task | Tests |
|---|---|---|
| Section 3: which weapons use which types; the contact weapons use none | 1 | `_check_every_gun_has_its_types`, `_check_contact_weapons_have_none` |
| Section 3: a stock per type, shared by two weapons of the same type | 1 | `_check_two_guns_share_one_stock` |
| Section 3: when a weapon runs dry | 1, 2 | `_check_a_dry_type_falls_back`, `_check_an_empty_gun_does_not_fire`, `_check_the_ram_needs_no_ammunition` |
| Section 3: enemies have no limit | 2 | `_check_enemies_never_run_dry` |
| Section 3: one key switches every weapon | 2 | `_check_one_key_switches_every_gun` |
| Section 3: the workshop refills the standard types, not the special ones | 2 | `_check_the_workshop_refills_the_standard_types` |
| Section 3: incendiary rounds | 3 | `_check_an_incendiary_round_lights_wood`, `_check_it_lights_nothing_else` |
| Section 3: the high-explosive shell, on the chains' blast | 4 | `_check_a_shell_hits_and_then_blasts`, `_check_a_shell_sets_off_what_it_reaches`, `_check_a_shell_is_a_direct_shot` |
| Section 5: the cut-time bands per weapon and type | 4 | `_check_each_weapon_cuts_a_column` (extended), `_check_a_shell_meets_its_own_target` |
| Section 3: boxes, crates, collecting | 5 | `_check_a_destroyed_enemy_drops_a_box`, `_check_an_empty_robot_gets_a_box`, `_check_a_box_fits_every_gun`, `_check_a_crate_gives_special_types`, `_check_a_full_stock_leaves_the_box`, `_check_what_is_left_is_lost` |
| Section 7: what is left, which type, running dry, pickups told apart | 6 | `_check_the_counter_reads_the_stock`, `_check_the_counter_warns`, `_check_a_switch_flashes` |
| "Checks for the later plans": the waves can be won on the standard stock | 7 | the scripted run, with the rounds left printed |
| Section 3: the workshop sells special types for metal | not here: step 7 of the code order | |
| W09's scrap slug, W17's rockets, W37 | not here: the weapons batch | |

## Decisions this plan takes

Each is the game designer's call unless it cites the owner. The owner can
overturn any of them at the play test (Task 7).

- **D1. The types.** Two guns are in the data, each with two types. Damage
  shares are of the weapon's own damage (`RobotModule.damage()`, so level and
  bonuses count).

  | Weapon | Slot | Type | Stock | Hit share | Extra |
  |---|---|---|---|---|---|
  | `vehicle_gun` | A | `rounds` | 480 | 1.0 | |
  | `vehicle_gun` | B | `incendiary_rounds` | 60 | 1.0 | lights a flammable piece |
  | `heavy_cannon` | A | `solid_shot` | 60 | 1.0 | |
  | `heavy_cannon` | B | `high_explosive` | 8 | 0.5 | blast: share 0.5, radius 2 m, push 4 m/s |

  All are first values. The shares and the special stocks are the design's
  (section 3). The push is this plan's: half of the 8 m/s the chains plan gives
  a fuel drum.

  **The standard stocks are larger than the design's** 300 and 24. A bot that
  holds FIRE and always aims at the core used up to 302 rounds and 36 solid
  shot in one wave (measured, `ammunition-plan-check-198.md`). With 24, a
  player with a cannon and perfect aim ran dry in two waves of three. With 480
  and 60, that bot ends every wave with over a third of its stock.

  At the weapons' `fire_interval` (data: 0.2 s and 1.5 s) the stocks last 96 s,
  12 s, 90 s and 12 s of continuous fire. Task 7 measures it again on the
  build.
- **D2. The limit belongs to the player's robot, not to the gun.** Enemies
  carry the same `heavy_cannon` (data, `data/robots/tank.tres`) and must not
  run dry. So `RobotBody.ammo` is null by default, and null means no limit and
  the standard type. An `EnemyRobot` does not even ask: it spawns its shots
  itself, not through `fire_weapons_at` (data, `enemy_robot.gd`). The dummy,
  and every test that builds a robot by hand, keep working unchanged.
- **D3. One switch, A or B, for every gun.** The key is **C**, or the mouse
  wheel either way. Neither is bound during a fight (data:
  `scripts/input_actions.gd`; only the workshop reads the wheel).
- **D4. A dry gun falls back by itself.** A gun fires the selected slot's
  type if any is left, otherwise its other type, otherwise nothing. The
  selection does not change, so the gun returns to the selected type as soon
  as it is picked up again. A gun with one type fires it in both slots.
- **D5. Standard types are full at the start of every wave.** The refill
  happens when the workshop closes, where the repaired robot is built
  (`Arena._close_workshop`). The special types keep what is left. A run
  starts with every type full (owner, answer 3). A gun mounted in the workshop
  finds its standard type full too: the stock is per type, for every type in
  the data, whether or not a mounted gun uses it.
- **D6. A destroyed enemy drops one box** where its core was, on the floor
  below, if other enemies of its wave are still to be destroyed. The last one
  of a wave drops none, since the workshop's refill would make it worth
  nothing, and neither does the leader, whose end wins the run. With the
  district's waves (data, `DistrictLevel`: one siege tank, two, then the leader
  and one) that is two boxes a run at most. A box holds standard ammunition: a
  quarter of the full stock of the standard type of each gun the player
  carries, rounded up, and once per type however many guns share it (120
  rounds, 15 solid shot; first values). What it gives is decided when it is
  collected, so it always fits.
- **D7. Crates hold the special types.** A crate gives a quarter of the full
  stock of each special type of the guns carried, rounded up (15 incendiary
  rounds, 2 shells; first values). Each level lists its crate spots in
  `ArenaLayout.crate_spots`, and every spot has one crate at the start of
  each wave. The district gets two spots (first value), placed with the
  `game-level-design` skill and approved by the owner before they are built.
  The M1 arena gets none.
- **D8. Collected by driving over it** (owner, answer 2), within today's
  salvage reach: 2.5 m across the floor and 3 m in height (data,
  `Arena.PICKUP_RADIUS`, `PICKUP_HEIGHT`). A pickup that would add nothing
  stays on the floor. What is left when the workshop opens is lost, as salvage
  is. Boxes and crates have no collider: no shot, blast or machine can hit,
  move or destroy them. When the run ends their markers go, as the salvage's do
  (`Arena._end_run`).
- **D9. Incendiary rounds light what is flammable, and nothing else.** The
  round deals its damage as a standard one, then calls `Reactor.ignite` on the
  piece it hit, if that piece's reaction is flammable. It does not start an
  explosive's fuse: a drum goes off when it is dug into or when a fire
  reaches it, so lighting the shed beside it stays the clever shot.
- **D10. The shell hits first, then blasts.** The hit deals its half as shots
  to the cube it reaches. Then the chains plan's blast runs at the point of
  impact, on what still stands, with its fall-off, its shielding, its impacts
  and its reach over robots. That includes the player's own machine: a shell
  fired into a wall within 2 m of it hurts it. A storage tank or a drum with a
  standing cube within 2 m of the impact starts its fuse (chains plan, D3), so
  one shell is enough to set it off.

  **A robot the shell strikes takes the blast at the point of impact,** the
  whole 22.5, so a shell deals it the 45 solid shot deals, in two hits. The
  chains plan finds a robot's point with a ray from the blast's centre. From a
  centre on the hull that ray enters the cube struck and stops at the face of
  the next one, 0.5 to 1 m further in, where 11 to 17 are left (measured).

  What one shell does, computed from first values by the chains plan's rules,
  for shots at the centre and towards the corner of a cube, against a wall or
  column one cube thick:
  - **brick:** 6 to 9 cubes, a hole of about 1.5 m (measured on the kit's
    `brick_wall`: 7 cubes, 1.5 m each way). The design's figure of 2.6 m leaves
    out shielding: on the wall's own layer, the cubes beside the impact shield
    those beyond them;
  - **a one-cube steel column:** cut. The cube takes 42 at best and just over
    40 when hit at a corner, against its 40, so there is almost no margin;
  - **concrete:** one cube, as solid shot takes. The shell is not the tool for
    concrete, but it is not worse than solid shot either: 3 shells cut the
    concrete pillar and 4 the water tower's leg, as many as solid shot aimed at
    a cube's centre (measured). Solid shot is the better one only because there
    is more of it.

  The hit comes from the game's code and the blast from the chains plan's
  rules, not from a build. Task 4 measures all three. If the steel column is
  not cut, that goes to the owner as a question, not into a quiet change of a
  number.
- **D11. A shell's blast is part of the shot.** In the chains design a direct
  shot is never a link. So the shell's own blast adds no `&"explode"` link, and
  a piece it breaks adds no `&"break"`, nor does a part that breaks again as it
  lands hard (#163). Otherwise shelling plain walls would raise the chain
  count. What it sets off does link as usual: a piece it lights (`&"ignite"`),
  a drum it sets off, a roof that falls. The same holds for an incendiary
  round: the hit is no link, the fire it lights is.
- **D12. Standard types keep today's tracer.** They stay in
  `Arena.projectiles`, which the tests and benches read. Only the special types
  get a colour of their own: violet, for both and for the crate that gives them
  (first value), so that violet means special. Orange and red are taken: orange
  is an enemy's warning and the siege tanks' shells
  (`enemy-core-readout-design.md`; data, `siege_tank.tres`), next to the amber
  of the player's own shots, and red is an enemy type's default. The design
  also wanted rounds and solid shot told apart. They come from different guns,
  so this waits for the play test.
- **D13. The dry click is a flash and a sound.** The counter flashes, and
  `ImpactSounds` plays `&"dry_fire"` at the gun, once for each press of FIRE.
  Sounds are in the game since #100. This one is wired by name in
  `ImpactSounds.LIBRARY`, where a sound without files is silent, as the chains
  plan does for the fuse. Its takes are the audio role's. A gun sounds the same
  with either type.
- **D14. Benches, captures and the debug hangar have no limit.** Benches fire
  for minutes and their numbers must stay comparable. The debug hangar shows
  what a design does. Both still switch type. `Arena.ammo.unlimited` turns
  the limit off, and `--unlimited-ammo` does the same for a normal run.
- **D15. An empty robot is not left without a way out.** In a fight, with every
  type of every gun carried at 0, and nothing on the floor that would add to
  one, a box like D6's appears at the crate spot nearest the player, or at the
  player's start in a level with none. There is one at a time. A tank has no
  ram: dry, against enemies that still stand, it could neither win nor end the
  wave. The bot that does not know where the core is spent up to 88 solid shot
  in a wave it cleared (measured), so some players will run dry whatever the
  stock. The price is the drive to the box under fire.

## Assumptions

Task 0 checks each point against the code as built, and writes under it the
name it has, or "does not hold" with what there is instead.

On the damage kinds plan:

- **A1.** `ProjectileSystem.spawn(from, velocity, mask, damage, kind)` carries
  the weapon's kind to `take_hit`, and `hit_kind` tells it while `hit` is
  emitted, as `hit_damage` does today. `Arena` connects `hit` to the effects
  for each system (`_connect_effects`), so each special type's system goes
  through it too. Every special type keeps its weapon's kind, which is shots
  for both guns.
- **A2.** `_check_each_weapon_cuts_a_column` in `tests/test_cubes_split.gd`
  reads each weapon's kind. The design's section 5 expected that plan to loop
  over the ammunition types as well. It could not, because none existed, so
  Task 4 here adds the loop.

On the chains plan:

- **A3.** `Reactor.ignite(thing)` lights a flammable piece under
  `Chains.current` and links `&"ignite"`. It is safe to call on a piece that
  already burns or is charred.
- **A4.** `ProjectileSystem._apply_hit` runs the hit inside
  `Chains.run(Chains.start(chain_owner), ..., true)`. The special effect runs
  inside the same run, after the hit has settled: its blast is a batch of its
  own (`Building.batch`), and reads the cubes that stand by then.
- **A5. The blast at a point is not public there.** The chains plan runs its
  blast when a fuse ends, with a source piece, and applies it with
  `Chains.direct` false, in five steps: centre, read, apply, set off, source.
  This plan needs its steps 2 to 4 (read, apply, set off) without a source and
  with `direct` true. Task 4 extracts them into `Reactor.blast_at`, and the
  fuse calls it too, so there is one blast.
- **A6.** `Arena.reactor` exists before the player's robot is spawned, and is
  paused while the workshop is open.
- **A7.** Wood and rubber props stand in the district (its Tasks 6 and 7).
- **A8.** `ImpactEffects.blast(at, of_steel)` is in the game with its scene,
  its sound and its shake (#100), and `Blast.start` gains a size, `blast_radius
  / 5`, in the chains plan's Task 2.

**Not merged at `16b466e`, for Task 0:** these change files this plan changes.

- #174, the cannon's shot: `ImpactEffects.on_fired`, wired to `weapon_fired` by
  the weapon's id, so both of the cannon's types get it; other arguments of
  `Blast.start`; the recoil in `camera_rig.gd`.
- #182, the aimed enemy: a ring over its core and a line at the top of the
  screen, in `Arena._build_hud` and `_set_fight_hud`.
- #183, disarmed enemies ram, and #188, buying back wheels: `arena.gd`,
  `robot_body.gd`, `player_robot.gd`, `module_type.gd`.
- #61 and #63, the last of plan 1b: `dev_run_options.gd`, `impact_effects.gd`,
  `player_robot.gd`.

## The boundary with step 7, materials and pickup

| | Built here | Left to step 7 |
|---|---|---|
| Reach | `Arena.in_pickup_reach(point)`, taken out of today's salvage loop and shared by salvage, boxes and crates | the magnet module, which widens that one function |
| Collecting | driving over a box or a crate | rubble: standing still for a second |
| Pickups | `AmmoPickup` | rubble cubes and materials |
| Workshop | the free refill of the standard types | special types sold for metal (design: 1 metal for 5 incendiary rounds, 2 for a shell) |
| Stock | types with a number of their own | W09's slug, which spends material from the hold |

Nothing in this plan needs code from step 7.

## Not in this plan

- Reloading and magazines (design, "Not in this design").
- W09, W17 and W37, and any new weapon.
- Changing a weapon's damage or `fire_interval`, or a band of plan 1b's D11.
- Finished art for the tracers, boxes and crates.
- The chain counter and its multiplier. They are step 7's, and will share the
  space beside the crosshair: the ammunition counter takes the lower right,
  the chain counter another side.

## Global Constraints

The damage kinds plan's Global Constraints apply here as written: engine and
tools, the cel look, deterministic rules, branch, commits, paths, commands,
the whole suite and its known flake, the M2 benches, the pattern of the tests,
and repository content in English. In addition:

- **Frame target:** p95 under 16.7 ms at `--resolution 1600x900` on the
  development machine, rendered, in every M2 bench and in the chains plan's
  `--bench-chain`.
- **Earlier work keeps working.** No existing check is rewritten, except
  `_check_each_weapon_cuts_a_column`, which gains the loop over types. A test
  that fires the arena's own player for longer than the stock lasts may set
  `arena.ammo.unlimited`, and the evidence names it.
- **Evidence** goes in `projects/scrap-arena/evidence/ammunition.md`, one
  section per task. Captures are made with the `gameplay-visual-review` skill
  and saved as `workspace/2026-12-25_scrap-arena/captures/ammunition-*.png`.
  Every task ends with a **Result** line in this plan and a commit.

## Review Focus

These follow from the design, but a test of a single rule could miss them.
Each has its test in the task named.

1. **The stock outlives the robot.** The workshop frees the player's robot and
   builds another. What was left of the special types is still there. Task 2.
2. **A shot not fired is not spent.** When the projectile pool is full, or the
   target is outside the gun's arc, nothing leaves the stock. Task 2.
3. **Two guns, one round left.** Two guns of one type fire in the same tick
   with one round in stock: one shot leaves, and the stock is 0, not −1.
   Task 1.
4. **The piece may be gone.** A shell's hit can destroy the last cube of the
   piece it struck, or split it, before the blast runs. An incendiary round
   can destroy the piece it would light. Neither prints an error. Tasks 3, 4.
5. **A restart leaves nothing.** R in mid-fight: full stocks, slot A, no box
   on the floor. Task 5.

---

### Task 0: Reconcile with the plans before it

**Files:**
- Modify: `docs/scrap-arena/ammunition-plan.md` (this plan)

- [ ] **Step 1:** Check A1 to A8 against the code as built, and write the
  result under each. Update the tasks that use a name that changed.
- [ ] **Step 2:** If the play tests before this one changed a cube health, a
  resistance or the shielding, compute D10's three cases again.
- [ ] **Step 3:** If a test in the coverage table can no longer be written as
  it stands, stop and ask the game designer in the issue.
- [ ] **Step 4:** Commit `Reconcile the Scrap Arena ammunition plan with the chains and damage kinds`.

**Result:**

---

### Task 1: The types and the stock

**Files:**
- Create: `game/scripts/ammo/ammo_type.gd`, `game/scripts/ammo/ammo_stock.gd`
- Create: `game/data/ammo/rounds.tres`, `incendiary_rounds.tres`,
  `solid_shot.tres`, `high_explosive.tres`
- Modify: `game/scripts/robots/module_type.gd` (`ammo_types`, in the "Weapon"
  group)
- Modify: `game/data/modules/vehicle_gun.tres`, `heavy_cannon.tres`
- Test: `game/tests/test_ammo_stock.gd`

**Interfaces:**
- `class_name AmmoType extends Resource`, with exports `id: StringName`,
  `display_name: String`, `stock := 0`, `damage_share := 1.0`,
  `lights := false`, `blast_share := 0.0`, `blast_radius := 0.0`,
  `blast_push := 0.0`, `tracer := Color.WHITE`.
- `ModuleType.ammo_types: Array[AmmoType]`, standard first. Empty means the
  weapon needs none.
- `class_name AmmoStock extends RefCounted`:
  - `enum Slot { A, B }`, `var slot := Slot.A`, `var unlimited := false`
  - `signal changed`, `signal ran_dry(type: AmmoType)`
  - `func fill(standard_only: bool) -> void`: every type in the data
  - `func left(type: AmmoType) -> int`
  - `func type_for(weapon: ModuleType) -> AmmoType`: D4's rule. Null when the
    weapon has types and none is left
  - `func can_fire(weapon: ModuleType) -> bool`: true for a weapon with no
    types
  - `func spend(type: AmmoType) -> void`: one shot. Never below 0
  - `func add(type: AmmoType, amount: int) -> int`: up to the full stock,
    returns what was added
  - `func switch_slot() -> void`

- [ ] **Step 1: Write the failing test** `tests/test_ammo_stock.gd`:

  ```gdscript
  # Every ModuleType in data/modules/ that is a weapon has at least one ammo
  # type, the first with neither blast nor fire; ids are unique; every type's
  # numbers equal D1's table.
  func _check_every_gun_has_its_types() -> void

  # vehicle_ram has no ammo types, and can_fire is true for it when every
  # stock is 0.
  func _check_contact_weapons_have_none() -> void

  # Two vehicle_guns draw on one stock. With one round left, the first spend
  # leaves 0 and type_for then gives the other type.
  func _check_two_guns_share_one_stock() -> void

  # Slot B with incendiary at 0 gives rounds; adding one incendiary gives
  # incendiary again. Slot A with rounds at 0 gives incendiary. Both at 0:
  # null, and ran_dry was emitted once for each type.
  func _check_a_dry_type_falls_back() -> void

  # A weapon with one type gets it in both slots.
  func _check_one_type_serves_both_slots() -> void

  # add never passes the full stock and returns what it added. fill(true)
  # leaves the special types as they are.
  func _check_filling() -> void

  # unlimited: spend changes nothing, and the slot still chooses the type.
  func _check_unlimited() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.** Expected: a parse error on
  `AmmoStock`.
- [ ] **Step 3: Implement** the two scripts, the data and the export.
- [ ] **Step 4: Run the test** (`ammo stock: PASS`), then the whole suite.
- [ ] **Step 5: Evidence and commit.** Section "Types and stock"; Result line;
  commit `Add Scrap Arena's ammunition types and stock (ammunition, task 1)`.

**Result:**

---

### Task 2: Guns spend it

At the end of this task the special types fire, but deal only their hit share.

**Files:**
- Modify: `game/scripts/robots/robot_body.gd` (`ammo`, `fire_weapons_at`)
- Modify: `game/scripts/input_actions.gd` (`SWITCH_AMMO`: C and the wheel)
- Modify: `game/scripts/arena.gd` (`ammo`, given to the player in
  `_spawn_player`; the refill in `_close_workshop`; the switch in
  `_unhandled_input`)
- Modify: `game/scripts/dev_run_options.gd` (`--unlimited-ammo`; benches and
  captures unlimited, D14)
- Modify: `game/scripts/debug_hangar/debug_hangar.gd` (unlimited, D14)
- Test: `game/tests/test_ammo_firing.gd`

**Interfaces:**
- `RobotBody.ammo: AmmoStock` (null: no limit, the standard type, D2).
- `RobotBody.projectiles_for: Callable`, taking an `AmmoType` and returning
  its `ProjectileSystem`. Unset, every type uses `projectiles`.
- `Arena.ammo: AmmoStock`, made in `_ready` with every type full.

In `fire_weapons_at`, for each weapon that is ready and has the point in its
arc: ask `ammo.type_for`; skip the weapon if there is none; spawn with
`module.damage() * type.damage_share`; and call `spend` only when `spawn`
returned true.

- [ ] **Step 1: Write the failing test** `tests/test_ammo_firing.gd`:

  ```gdscript
  # The vehicle fires ten shots: 470 rounds left. With the point outside the
  # arc, or a full projectile pool: none is spent (Review Focus 2).
  func _check_each_shot_spends_one() -> void

  # Every type at 0: holding FIRE for 1 s fires nothing, and its cooldown
  # does not start.
  func _check_an_empty_gun_does_not_fire() -> void

  # With every type at 0, the vehicle rams a brick wall at 12 m/s: cubes are
  # lost as with a full stock.
  func _check_the_ram_needs_no_ammunition() -> void

  # A siege tank and the dummy fire more shots than a full stock holds; the
  # player's stock does not change.
  func _check_enemies_never_run_dry() -> void

  # A robot with a vehicle_gun and a heavy_cannon: one press of C, and both
  # fire their B type; a second press, both A. One wheel step does the same.
  # In the workshop the wheel does not switch.
  func _check_one_key_switches_every_gun() -> void

  # A shell's projectile carries half of the cannon's damage; an incendiary
  # round carries all of its gun's.
  func _check_the_hit_share() -> void

  # Rounds at 10 and incendiary at 10, then the workshop opens and closes:
  # the robot is a new one, rounds 480, incendiary 10 (Review Focus 1).
  func _check_the_workshop_refills_the_standard_types() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the test** (`ammo firing: PASS`), then the whole suite.
  Name in the evidence any test that needed `unlimited`.
- [ ] **Step 5: Evidence and commit.** Section "Firing"; Result line; commit
  `Spend ammunition when Scrap Arena's player fires (ammunition, task 2)`.

**Result:**

---

### Task 3: Incendiary rounds

**Files:**
- Modify: `game/scripts/projectile_system.gd` (`ammo_type`, `reactor`,
  `_apply_hit`)
- Modify: `game/scripts/arena.gd` (`_projectiles_for_ammo`, one system per
  special type, connected as `_projectiles_for` connects an enemy type's, with
  `chain_owner` left at PLAYER)
- Modify: `game/scripts/debug_hangar/debug_hangar.gd` (`_clear_yard` clears the
  special types' systems too; today it clears `arena.projectiles` alone)
- Test: `game/tests/test_ammo_special.gd`

**Interfaces:**
- `ProjectileSystem.ammo_type: AmmoType` and `ProjectileSystem.reactor:
  Reactor`, both null by default: then a hit is today's.
- After `take_hit`, inside the same chain run (A4): if `ammo_type.lights`, and
  the piece hit still stands and is flammable, `reactor.ignite(piece)` (D9).

- [ ] **Step 1: Write the failing test** `tests/test_ammo_special.gd`:

  ```gdscript
  # One incendiary round on a wooden piece: it is BURNING. The piece lost the
  # same cube health as from a standard round. The chain is the player's and
  # its links are exactly [&"ignite"] (D11).
  func _check_an_incendiary_round_lights_wood() -> void

  # On a steel column, a concrete wall, a robot, the ground and a fuel drum:
  # nothing burns and no fuse starts (D9).
  func _check_it_lights_nothing_else() -> void

  # A round that destroys a wooden piece's last cube, and one that hits a
  # charred piece: nothing burns and no error is printed (Review Focus 4).
  func _check_a_piece_that_is_gone_does_not_burn() -> void

  # A standard round on wood lights nothing.
  func _check_standard_rounds_light_nothing() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the test** (`ammo special: PASS`), then the whole suite.
- [ ] **Step 5: Capture** the vehicle lighting the district's wooden shed from
  range: `ammunition-incendiary-shed.png`.
- [ ] **Step 6: Evidence and commit.** Section "Incendiary rounds"; Result
  line; commit `Light Scrap Arena's wood with incendiary rounds (ammunition, task 3)`.

**Result:**

---

### Task 4: The high-explosive shell and the cut times

**Files:**
- Modify: `game/scripts/chains/reactor.gd` (`blast_at`, A5)
- Modify: `game/scripts/projectile_system.gd` (`_apply_hit`)
- Modify: `game/tests/test_ammo_special.gd`
- Modify: `game/tests/test_cubes_split.gd` (`_check_each_weapon_cuts_a_column`)

**Interfaces:**
- `Reactor.blast_at(center: Vector3, reaction: Reaction, direct: bool, source:
  Node3D = null, struck: RobotBody = null) -> void`: the chains plan's blast
  steps 2 to 4. `struck` is the robot the shell hit, whose point is `center`
  itself (D10). The fuse calls it with its source and `direct` false, and
  behaves as before. The chains tests pass untouched. With `direct` true, it
  links no break (D11). The caller links `&"explode"`, so only the fuse does.
- The shell's `Reaction` is made at the hit: explosive, `blast_radius` and
  `blast_push` from the `AmmoType`, and `blast_damage` = the weapon's damage
  × `blast_share`. The projectile's damage already holds the weapon's damage
  × `damage_share`, so the system divides by that share.
- With no `reactor`, the shell only hits.
- The effect is `ImpactEffects.blast(at, false)`, called by `Arena` when the
  system of a type with a blast emits `hit`. `blast` passes on the size (A8):
  0.4 for a shell, and as much of the camera's shake. A cannon fires every 1.5
  s and an explosion is drawn for `Blast.SECONDS`, 3.8 s, so one cannon keeps
  up to three of the `MAX_BLASTS` four. If a drum's explosion is cut short by
  shells, raise the limit, with the frame time measured.

- [ ] **Step 1: Write the failing tests** in `tests/test_ammo_special.gd`:

  ```gdscript
  # A shell on a brick wall with cube health 1000: the cube hit loses
  # 22.5 + 2 x Explosion.damage_at(its distance, 0); every other cube within
  # 2 m loses 2 x damage_at(its distance, cubes crossed), within 0.01.
  func _check_a_shell_hits_and_then_blasts() -> void

  # A shell beside a flammable box and an explosive, both within 2 m: one
  # burns and the other's fuse starts, under the player's chain.
  func _check_a_shell_sets_off_what_it_reaches() -> void

  # A shell that cuts a plain wall through adds no link. One that sets off a
  # drum: the first link is the drum's &"explode" (D11).
  func _check_a_shell_is_a_direct_shot() -> void

  # A shell on a siege tank's hull, from the front, the back and the side: the
  # robot takes 22.5 as shots and 22.5 as impacts, both at the point of impact
  # (D10).
  func _check_a_shell_on_a_robot() -> void

  # Fired into a wall 1 m ahead, the player's own robot loses health; 3 m
  # ahead, none.
  func _check_a_shell_hurts_its_own_side() -> void

  # A shell that destroys a one-cube piece, then blasts: no error, and the
  # pieces around it take the blast (Review Focus 4).
  func _check_the_blast_outlives_the_piece() -> void

  # Kit pieces, shots at a cube's centre and towards its corner. One shell
  # opens a hole through brick_wall and cuts steel_column. Prints the cubes
  # gone and the hole's width, and the shells needed to cut concrete_pillar
  # and water_tower_leg (two cubes thick) beside solid shot's.
  func _check_a_shell_meets_its_own_target() -> void
  ```

  `_check_each_weapon_cuts_a_column` loops over each weapon's types. For
  `rounds`, `incendiary_rounds` and `solid_shot`, the shots and seconds equal
  the ones recorded before this plan (`evidence/cubes-stage-2.md`, "Pieces
  split", and the damage kinds evidence). `high_explosive` is left to
  `_check_a_shell_meets_its_own_target`: it is not a cutting round (design,
  section 5).

- [ ] **Step 2: Run them to verify they fail.**
- [ ] **Step 3: Extract `blast_at`,** then run the chains tests before going
  on.
- [ ] **Step 4: Implement the shell.**
- [ ] **Step 5: Run the tests** (`ammo special: PASS`, `cubes split: PASS`),
  then the whole suite.
- [ ] **Step 6: Compare** the measured holes with D10 and record both. If the
  steel column is not cut, stop: it goes to the owner as a question.
- [ ] **Step 7: Captures** in the district: a shell and a solid shot on the
  same kind of brick wall, `ammunition-shell-brick.png` and
  `ammunition-solid-brick.png`.
- [ ] **Step 8: Evidence and commit.** Section "The shell and the cut times",
  with the table per weapon, type and column; Result line; commit
  `Give Scrap Arena's cannon a high-explosive shell (ammunition, task 4)`.

**Result:**

---

### Task 5: Boxes and crates

**Files:**
- Create: `game/scripts/ammo/ammo_pickup.gd`
- Modify: `game/scripts/arena.gd` (`in_pickup_reach`, the box in
  `_on_enemy_destroyed`, before the body is freed; the crates in `_start_wave`;
  collecting and D15 in `_physics_process`; clearing in `open_workshop` and
  `_end_run`)
- Modify: `game/scripts/levels/arena_layout.gd` (`crate_spots`),
  `game/scripts/levels/district_level.gd`
- Test: `game/tests/test_ammo_pickups.gd`

**Interfaces:**
- `class_name AmmoPickup extends Node3D`: `enum Contents { STANDARD, SPECIAL }`,
  `const SHARE := 0.25`, `var contents: Contents`,
  `func give(stock: AmmoStock, weapons: Array[RobotModule]) -> Dictionary`
  (each type and what it added; empty when nothing fits).
- `Arena.in_pickup_reach(point: Vector3) -> bool`: today's check, which the
  salvage loop now calls too.
- `Arena.ammo_pickups: Array[AmmoPickup]`.
- The box's place: a ray straight down from the enemy's core on
  `Layers.WORLD`. If it meets nothing, the core's own position.

- [ ] **Step 1:** Place the district's crate spots with the `game-level-design`
  skill: out of the player's start, the enemies' spawn spots and the storage
  tanks' blast radius (11 m from a tank's centre, first value of the chains
  plan's D8), with one near something flammable. Get the owner's approval of
  the plan before building it.
- [ ] **Step 2: Write the failing test** `tests/test_ammo_pickups.gd`:

  ```gdscript
  # A siege tank destroyed on the ground and one on a deck, with a third
  # alive: one box each, on the surface below its core. The third, the last of
  # its wave, leaves none; nor do the leader and a destroyed dummy.
  func _check_a_destroyed_enemy_drops_a_box() -> void

  # Every type at 0 and nothing on the floor: one box at the nearest crate
  # spot, and no second one while it lies there. With one shot left of any
  # type, or a crate still down: none (D15).
  func _check_an_empty_robot_gets_a_box() -> void

  # Stocks at 0, the vehicle drives through: 120 rounds, no solid shot. With
  # both guns mounted: 120 and 15. With two vehicle_guns: 120, not 240.
  func _check_a_box_fits_every_gun() -> void

  # A crate gives the vehicle 15 incendiary rounds and nothing standard. It is
  # back at the next wave.
  func _check_a_crate_gives_special_types() -> void

  # At a full stock the box stays; after one shot it is taken.
  func _check_a_full_stock_leaves_the_box() -> void

  # Open the workshop with a box and a crate on the floor: both are gone, the
  # stock is unchanged, and the salvage message still counts salvage only.
  func _check_what_is_left_is_lost() -> void

  # A shot and a blast through a box, and a machine over it: it does not
  # move, stop them or break.
  func _check_nothing_touches_a_box() -> void

  # Restart with a box down, slot B and half a stock: Review Focus 5.
  func _check_a_restart_leaves_nothing() -> void
  ```

- [ ] **Step 3: Run it to verify it fails.**
- [ ] **Step 4: Implement.** Collecting shows the message salvage shows today,
  such as `Collected 120 rounds`.
- [ ] **Step 5: Run the test** (`ammo pickups: PASS`), then the whole suite.
- [ ] **Step 6: Evidence and commit.** Section "Boxes and crates", with the
  approved places; Result line; commit
  `Drop ammunition boxes and place crates in Scrap Arena (ammunition, task 5)`.

**Result:**

---

### Task 6: What the player reads

**Files:**
- Create: `game/scripts/ammo/ammo_counter.gd`
- Modify: `game/scripts/robots/module_type.gd` (`hud_name`), the two guns'
  data (`GUN`, `CANNON`)
- Modify: `game/scripts/arena.gd` (`_build_hud`, `_set_fight_hud`, the status
  line, the hint with C)
- Modify: `game/scripts/ammo/ammo_pickup.gd` (the markers)
- Test: `game/tests/test_ammo_hud.gd`

The need: without looking away from the target, the player knows which type
each gun fires, how much is left, and when that changes. The layout follows
the `game-ui-workflow` skill.

- **The counter**, at the lower right of the crosshair, clear of it and of the
  ring over the aimed enemy's core (#182), which is often near the middle: one
  entry per kind of gun carried, with the slot it is really firing, such as
  `GUN A 214`. White; amber below a quarter of the full stock; red and `EMPTY`
  at none.
- **It flashes** when the player switches, when a gun falls back to its other
  type, and when FIRE is pressed on an empty gun (D13).
- **The status line** lists what is held of every type the guns carried can
  use.
- **The markers:** a spinning box shape over a box and a larger one over a
  crate, both unlike the salvage diamond (green and yellow, data,
  `salvage_marker.gd`). Pale blue for a box, violet for a crate, as its shots
  are (D12; first values).

- [ ] **Step 1: Write the failing test** `tests/test_ammo_hud.gd`, reading the
  counter's entries (text, colour, flashing):

  ```gdscript
  # GUN A 480; after one shot 479; slot B: GUN B 60. A robot with both guns
  # has two entries; one with two vehicle_guns has one.
  func _check_the_counter_reads_the_stock() -> void

  # Rounds 120: white. 119: amber. Both types at 0: red, GUN EMPTY.
  func _check_the_counter_warns() -> void

  # Slot A runs out with incendiary left: the entry reads GUN B and flashes.
  # C flashes it. FIRE pressed when empty flashes it.
  func _check_a_switch_flashes() -> void

  # Hidden in the workshop and on the end screen, as the crosshair is. A
  # robot that has lost its guns shows no entry.
  func _check_when_it_is_hidden() -> void
  ```

- [ ] **Step 2: Run it to verify it fails.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the test** (`ammo hud: PASS`), then the whole suite.
- [ ] **Step 5: Captures** at 1600 x 900 in the district: the counter full,
  amber and empty, over a light and a dark background, and with the aimed
  enemy's ring beside it; a box, a crate and salvage in one view.
  `ammunition-hud-*.png`, `ammunition-pickups.png`.
- [ ] **Step 6: Evidence and commit.** Section "What the player reads"; Result
  line; commit `Show Scrap Arena's ammunition beside the crosshair (ammunition, task 6)`.

**Result:**

---

### Task 7: The gate and the owner's play test

**Files:**
- Modify: `game/scripts/autoplay_waves.gd` (`use_pickups`, on by default; the
  stock printed at each wave's end; `autoplay_run.gd` plays its waves through
  it)
- Modify: `projects/scrap-arena/evidence/ammunition.md`

- [ ] **Step 1: The stock is enough.** Play `--autoplay-session=run` in the
  district three times with each of its player designs, without collecting
  boxes or crates and with slot A only. Print the stock left at each wave's
  end. The gate: no standard type reaches 0, so no gun falls back to its
  special type. If one does, raise that type's stock in D1, say so, and run
  that design again.

  That session always aims at the core. So also play `ammo_bot.gd`
  (`projects/scrap-arena/evidence/ammunition-plan-198/`) with `aim=sweep`, as
  its evidence did, and record how many waves ran dry and how often D15's box
  came. It is no gate: it tells the owner what a player who has not found the
  core meets.
- [ ] **Step 2: Frame time.** The M2 benches, the chains plan's
  `--bench-chain`, and the player holding FIRE with each special type for its
  full stock. The gate is p95 under 16.7 ms in each. Compare with the numbers
  of the chains plan's last task. A rise over 0.5 ms in a p95 is explained
  before the task ends.
- [ ] **Step 3:** The whole suite, green.
- [ ] **Step 4: The play test.** Prepare a build and its command lines, for
  the vehicle and for the tank. The owner judges:
  - whether the stocks are too tight, too loose or about right;
  - whether the type and what is left can be read in a fight;
  - whether switching every gun with one key is right, and C and the wheel;
  - whether the special types are worth switching to, and the shell's hole
    (answer 4);
  - whether the fall-back to the other type helps, or wastes special shots;
  - boxes and crates: how many and where, and the box for an empty robot (D15);
  - whether rounds and solid shot need tracers of their own (D12).
- [ ] **Step 5:** Record the answers word for word, with the date. Apply a
  change of value with its test. Open an issue for anything larger.
- [ ] **Step 6:** Commit `Record the owner's play test of Scrap Arena's ammunition (ammunition, task 7)`.

**Result:**
