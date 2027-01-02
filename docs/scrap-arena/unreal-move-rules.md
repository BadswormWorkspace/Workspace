# Moving Scrap Arena to Unreal: which rules to copy, and what checks them

> **A proposal**, on paper (#399), 2027-01-01, by dante, asked by the producer. It
> belongs to stage 1 of the plan of the move (#430). Everything is read from our own
> files at commit `8152fe9b` of `concept/scrap-arena`. Nothing was run, in Godot or in
> Unreal, and nothing of Unreal was read for it.

Video game only. Parts, weights and damage are the game's invented values.

- **How each rule works** is in the [baseline's rules and numbers](baseline-rules.md)
  (ilan, #406). It was read at `b085191f`; between that commit and `8152fe9b` only tests
  changed in the game's folder, so its numbers hold here. This page does not repeat it: it
  adds **which test would notice a wrong copy**.
- **Rules on branches not merged** are in ilan's census (#438), not here.
- **Paths** are under `projects/scrap-arena/game/`. A file `robots/x.gd` is in `scripts/`.
  A test `blast` is `tests/test_blast.gd`.

## In short

- **Most numbers are not protected by the tests.** Many tests read the same constant as the
  code they check: if a number is copied wrong, rule and test are wrong together and the
  test passes. The same tests in C++ are needed, but they are not enough.
- **So the numbers should be read by a script, not typed,** and compared once with
  Godot's own files. The trial does it already for two machines.
- **Before its rule is translated, each number marked "none" below needs a check** with the
  number written in it. The baseline gives the expected value.
- **A script that reads only the `.tres` files is not enough.** Many values are the default in a
  script, and some are the engine's own ([below](#where-the-numbers-are)).
- **Some data is not in the `.tres` files:** the cubes and materials of the buildings come from
  the models, which are not in Git.
- **One check is a known failure** (#418). It must not be copied as if it were the rule.

## How to read the marks

| Mark | What it means | If the number is copied wrong |
|---|---|---|
| **pinned** | a test holds the number, or a result that only that number gives | a test fails |
| **behaviour** | a test sees the rule work, but takes the number from the code or the data, or accepts a wide range | the test may pass all the same |
| **none** | no test found that names it or depends on it clearly | nothing notices |

The marks come from looking for each constant's name in the tests and from reading the
tests' checks. "None" therefore means **not found**: a test may still fail by chance.

## Parts and machines

| Rule or number | File | Test | Mark |
|---|---|---|---|
| A cube is 0.5 m | `robots/robot_module.gd`, `structures/piece_type.gd` | `debug_hangar_stats` and others, by the constant | behaviour |
| Cubes of hull, turret, track, engine deck, glacis, ring, cannon | `data/modules/*.tres` | `salvage_rule`, by the scrap each gives | pinned, within rounding |
| Cubes and mass of the core and the ram | the same | `debug_hangar_stats` (8 × 1.25 and 12 × 1.75) | pinned |
| The vehicle weighs 320 | `data/robots/vehicle.tres` and its modules | `debug_hangar_stats` | pinned |
| Mass of a cube of the vehicle's chassis, cabin, turret and gun | `data/modules/*.tres` | only through that total: two errors that cancel out would pass | none of their own |
| The tank weighs 494.5 | `data/robots/tank.tres` and its modules | `disarmed_enemy`, only through a blow of about 33 | behaviour |
| Health of a cube, part by part | `data/modules/*.tres` | `m2_stage3b`: wheel and track at least 11.25 and twice the chassis | behaviour; none for the others |
| A part works with 60% of its cubes, and is lost under 25% | `robots/module_type.gd` | `stage2b` | pinned |
| 30% instead of 25% for the glacis and the vehicle's ram | `glacis.tres`, `vehicle_ram.tres` | | none |
| A stopped part does not fire, turn or drive | `robots/robot_module.gd`, `robots/robot_body.gd` | `stopped_module`, `certification` | behaviour |
| A wheel goes with its first cube, a track with one whole slice | `section_axes` in `wheel.tres`, `track.tres` | `m2_stage3b`, `stopped_module` | pinned |
| Each level adds 25% of health and 20% of function, up to level 3 | `robots/robot_module.gd` | `stage5` (12 damage, × 1.25, × 1.4, × 1.5) | pinned |
| Links by open faces; what is cut off from the core comes off | `robots/robot_graph.gd` | `stage2`, `stage2c` | behaviour |
| A shielded part takes 0.75 of the damage | `robots/bonus_rules.gd` | `certification` (7.5 of 10) | pinned |
| Two linked weapons deal × 1.2; fire control fires every 0.8 | the same | `stage5`, `debug_hangar_stats` | behaviour |

## Weapons, hits and holes

| Rule or number | File | Test | Mark |
|---|---|---|---|
| Cannon: 45 = 22.5 and 22.5, radius 2, push 4 | `data/modules/heavy_cannon.tres` | `explosive_shell` | pinned |
| Highest angle: gun 85°, cannon 20° | `vehicle_gun.tres`, `heavy_cannon.tres` | `aim_and_recapture` | pinned |
| Lowest angle: -30° and -10° | `robots/module_type.gd`, `heavy_cannon.tres` | | none |
| Arc across, the gun's 120° | `vehicle_gun.tres` | `m2_stage2`: it fires at 30° and not at 90° | behaviour, very wide |
| Arc across, the cannon's 16° | `heavy_cannon.tres` | `stage2` checks the shape of an arc with its own numbers | none |
| Gun: 10 damage | `robots/module_type.gd` | `blast_holes` (two rounds through a brick wall) | behaviour |
| Time between shots, 0.2 and 1.5; speed of a shot, 70 and 90 | the two files of the weapons | | none |
| A shot lives 3 s; 4096 at most; it pushes by 0.15 for each m/s | `projectile_system.gd` | `cubes_damage`, `fire_signal`, `landing_rebound` | behaviour |
| Shots pass through their own side | `layers.gd` | | none |
| A robot takes a blast as one hit, at its point nearest to it; the one the shell struck takes it all there | `chains/reactor.gd` | `explosive_shell` | behaviour |
| A blast hurts its own side too | `chains/reactor.gd` | `explosive_shell` | behaviour |
| A hit starts 0.05 m in, depth counts half, reach 1.5 m | `robots/hole_rule.gd` | `cubes_damage`, `cubes_falling` | behaviour |
| What is left of a hit goes to the next cube | `robots/robot_body.gd`, `structures/cube_hits.gd` | `stage2d`, `cubes_damage` | behaviour |
| Cube fragments: 160 at most, gone after 4 s and 0.6 s of shrinking | `robots/cube_fragment.gd` | `cubes_damage`, `m2_stage4` | behaviour |
| A fragment leaves at 3 m/s | `robots/robot_body.gd` | | none |

## Blasts

| Rule or number | File | Test | Mark |
|---|---|---|---|
| Full at the centre, nothing at the radius, in a straight line | `chains/explosion.gd` | `blast` | pinned |
| Each cube between lets half through | the same | `blast` (22.5 and 11.25) | pinned |
| A brick cube lets 0.9 through to the cubes behind it | the same | `blast` (40.5 and 20.25) | pinned |
| Brick takes a blast twice | `structures/piece_type.gd` | `blast` | pinned |
| Width of the holes in brick, sheet metal and concrete | result of the rules above | `blast_holes` | pinned |
| Push, less with distance, not shielded | `chains/explosion.gd`, `chains/reactor.gd` | `blast` (4 at half the radius of a push of 8) | pinned |
| All is read before anything is damaged | the same | `blast` | behaviour |

## Buildings

| Rule or number | File | Test | Mark |
|---|---|---|---|
| Glass 1, sheet metal 16, steel 40 | `structures/piece_type.gd` | `cubes_damage` (glass), `blast_holes` | pinned |
| Brick 15, concrete 25 | the same | `cubes_damage`, by the same table; `blast_holes` holds them in part, by the holes it wants | behaviour |
| Wood 10, asphalt 20: no piece uses them | the same | `cubes_damage`, by the same table | behaviour |
| Which cube is of which material | the kit's models, by **the name of the material** | `cubes_damage`: each name is in the table | behaviour |
| Which pieces are sheet metal and which steel | `data/structures/*.tres` | `blast_holes`, all the metal ones | pinned |
| Size × density = mass | `data/structures/*.tres` | `landing_break`, with its table | pinned for the pieces in the table |
| A piece stands on the ground, or with its centre of mass inside its contacts | `structures/support_graph.gd`, `structures/cube_contacts.gd` | `cubes_support`, `stage3` | behaviour |
| Cubes cut off become a part; 2 or fewer crumble | `structures/building.gd` | `cubes_split` | behaviour |
| The district stands when nobody touches it | `levels/district_buildings.gd` | `cubes_support`, `cubes_district` | behaviour |

### Falling

| Rule or number | File | Test | Mark |
|---|---|---|---|
| Crushing: 0.1 × mass × speed | `structures/falling_piece.gd` | `m2_stage7_support` | behaviour |
| Nothing below 2 m/s, 300 at most | the same | | none |
| The same thing is struck again after 0.5 s | the same | `landing_break`, `m2_stage7_support` | behaviour |
| A hard landing: from 5 m/s lost | the same | `landing_break` | behaviour |
| The loss counts within 0.1 s; the damage is 0.25 × mass × speed | the same | the falls of `landing_break` go through them; its table **gives** the damage and does not check it | none |
| Which cracks a given damage opens: three at most, none under 3 m | `structures/piece_view.gd` | `landing_break`, [every fall of its table](../../projects/scrap-arena/evidence/landing-break-check.md) | pinned |
| One break a step; with 300 parts falling, glass only | `structures/building.gd` | `landing_break` | behaviour |
| No bounce over 0.3 m/s | `structures/falling_piece.gd` | `landing_rebound` | behaviour |
| At rest below 0.2 m/s for 0.5 s; not frozen if faster than 0.5 | the same | | none |
| Frozen after 10 s, but never in the air | the same | `landing_break` and others | behaviour |
| Small debris, under 1 m, stops nobody | the same | `m2_stage6`, `m2_stage7_support` | behaviour |
| What lies on a machine is held, and falls when it goes | the same | `m2_stage7_support` | behaviour |
| How it looks for what holds it: 0.05 m down, 0.02 of movement, 16 pieces | the same | | none |
| A loose part slides off a standing machine: friction 0.05, from a slope of 0.5 | `robots/debris.gd` | `m2_stage7_support` sees it leave | none for the two numbers |
| It meets robots again 0.25 s after it has left | the same | `m2_stage7_support` | behaviour |

## Movement

| Rule or number | File | Test | Mark |
|---|---|---|---|
| Top speed: vehicle 14, tank 7 | `wheel.tres`, `track.tres`, `robots/robot_body.gd` | `debug_hangar_stats` | pinned |
| With a wheel lost, 12 | the same | `buy_wheel` | pinned |
| With one track lost it slows down | the same | `stopped_module`, `m2_stage3b` | behaviour |
| With all the wheels or both tracks lost it stands still | the same | `m2_stage2`, `m2_stage3b`, `stopped_module` | pinned |
| With two or three wheels lost, 8.1 and 4.1 | the same | | none |
| Mobility is thrust ÷ mass, 1 at most | `robots/robot_body.gd` | `stopped_module` | behaviour |
| Acceleration, 7 and 12 | `wheel.tres`, `track.tres` | `debug_hangar_stats`, from the data | behaviour |
| The tank turns by 60° a second, a joint by 90° | `robots/module_type.gd` | `stage2c` | pinned |
| The vehicle steers, backs up, and does not turn on the spot | `robots/car_handling.gd` | `m2_stage2` | behaviour, wide limits |
| Steering 34° to 9°, 120° a second; backwards 0.4; braking 22; slowing 2.5; grip 6; shortest wheelbase 1 | the same | | **none for any of them** |
| With no wheel in front it cannot steer | `robots/wheel_motion.gd`, `player_robot.gd` | `m2_stage3b` | pinned |
| The body leans to a lost wheel | `robots/wheel_motion.gd` | `lost_wheels` | behaviour |

The trial has already compared its driving with Godot's own runs (#411). That comparison is the best
protection for the steering numbers, and it should be kept as a test.

### Ramming

| Rule or number | File | Test | Mark |
|---|---|---|---|
| mass × speed × 0.0125 | `robots/ram_rule.gd` | `cubes_split` (the vehicle at 14 m/s strikes for 56) | pinned |
| From 4 m/s | the same | `m2_stage6` | behaviour |
| The same thing again after 0.5 s | the same | `m2_stage6` | pinned |
| Who rams takes 0.5, or 0.15 in the ram | the same | `m2_stage6`, `certification` | behaviour |
| A light prop takes a quarter of the blow | the same | `m2_stage6` sees it thrown | none |
| and is thrown at 1.5 times the speed | the same | `cubes_falling`, by the speed the vehicle keeps | behaviour |
| A loose part gives way up to a quarter of the vehicle's weight | the same | `cubes_falling` | behaviour |
| More than twice as high as thick; held by what is within 0.5 m | the same | `cubes_falling` sees both cases | none for the two numbers |
| The player rams only on wheels, and only from the side | the same, `player_robot.gd` | `m2_stage6` | behaviour |
| An enemy left without weapons rams on its tracks too, and only its target | `enemies/ram_attack.gd` | `disarmed_enemy` | behaviour |

## Camera and aim

| Rule or number | File | Test | Mark |
|---|---|---|---|
| Distance 7, field of view 70° | `camera_rig.gd` | `stage1`, `cannon_shot` | behaviour |
| Highest view 25°, 60° under a roof | the same | `aim_and_recapture` | behaviour |
| Lowest view -55° | the same | | none |
| The pivot is 1.4 over the top, 3 at least | the same | | none |
| The view comes back in 0.15 s; the aim reaches 300 m | the same | `centred_camera` waits for the first | none |
| The camera does not go through walls and roofs | the same | `camera_near_walls`, `stage1` | behaviour |
| The machine does not cover the crosshair | the same | `centred_camera` | behaviour |

## Salvage and workshop

| Rule or number | File | Test | Mark |
|---|---|---|---|
| The three cases: works, stopped, destroyed | `arena.gd` | `salvage_rule` | pinned |
| Half a scrap for each cube, and at most half of the whole price in the field | `workshop/inventory.gd` | `salvage_rule`; 84 for a whole tank | pinned |
| The pick after a kill, kept between runs | `arena.gd`, `workshop/unlocks.gd` | `salvage_rule` | pinned |
| Picking up within 2.5 m | `arena.gd` | `stage5` | behaviour |
| and within 3 m of height | the same | | none |
| Upgrades cost 24 and 48 | `workshop/design_rules.gd` | `stage5` | pinned |
| A wheel costs 12, or what is left | the same | `buy_wheel`, by the constant | behaviour |
| What can be mounted and taken off | the same | `certification`, `debug_hangar_rules` | behaviour |
| Repairs are free | `workshop/workshop.gd` | `stage5` | behaviour |

The workshop is made new (#395, #430): of these, the prices, the salvage and the pick are
carried, and mounting on any face is not.

## Enemies

| Rule or number | File | Test | Mark |
|---|---|---|---|
| Warning 1.2, aim locked for the last 0.4 | `data/enemies/*.tres` | `stage4`, `disarmed_enemy` | behaviour |
| No shot without a whole warning | `enemies/enemy_robot.gd` | `stage4`, `stopped_module` | behaviour |
| One attacks at a time | `arena.gd` | `stage4` | pinned |
| First attack after 2.5 s, 0.7 more for each place | `enemies/enemy_robot.gd`, `arena.gd` | `m2_stage7_hold_fire` | behaviour |
| The leader: level 3, two shots in an attack | `data/enemies/tank_leader.tres` | `m2_stage3c` | pinned |
| 0.3 between the leader's shots | the same | `m2_stage3c` | behaviour |
| Distance 22 ± 4, pause 3.5, range 45, speed 0.8 | `data/enemies/*.tres` | | **none for any of them** |
| It looks for another place after 2 s without a shot | `enemies/enemy_robot.gd` | `stage4`, `enemy_firing_spot` | behaviour |
| The search: cells of 2 m, 2500 at most, 0.5 m of margin | `enemies/firing_spot_search.gd` | `enemy_firing_spot` sees it arrive | none for the numbers |
| With the ring stopped it aims with the hull | `enemies/enemy_robot.gd` | `stopped_module` | behaviour |
| Disarmed, it warns, charges and backs off 6 m | `enemies/ram_attack.gd` | `disarmed_enemy` | behaviour |
| A charge ends after 1 s without coming nearer | the same | `disarmed_enemy`: over in under 3 s when the player drives off | behaviour |
| Backing off lasts 3 s at most | the same | | none |
| A charge takes no turn: another enemy may attack meanwhile | the same | `disarmed_enemy` | behaviour |
| An enemy does not move while it attacks | `enemies/enemy_robot.gd` | `stage4` | behaviour |
| One that cannot attack tries again every 0.3 s | the same | | none |
| With no weapon and no movement it is defeated | `enemies/enemy_robot.gd` | `stopped_module`, `disarmed_enemy` | pinned |

## The run

| Rule or number | File | Test | Mark |
|---|---|---|---|
| The three waves | `levels/district_level.gd` | `m2_stage3c` | pinned |
| The player starts at least 40 m from the enemies, and the middle is open | the same | `m2_stage1` | pinned |
| District 100 × 90 m | the same | | none |
| Won with the leader destroyed, lost with the player's core | `arena.gd` | `stage6`, `salvage_rule` | pinned |
| The end screen comes 2 s later | the same | `stage2c`, `stage6` | behaviour |
| An enemy with no room waits, and tries every second | the same | `waiting_enemy`, `stage5` | behaviour |
| A machine that can neither fire nor move stays alive | `arena.gd`, `player_robot.gd` | `stopped_module` checks the two halves apart | behaviour |
| The neck of the first prey is marked until a part is taken | `prey_mark.gd`, `arena.gd` | `first_prey` | behaviour |

## In the code, and not in the baseline page

They are rules too, and a translation from the baseline page alone would lose them.

| Rule | File | Test |
|---|---|---|
| **The order of a step of the vehicle:** steer, break through held parts, move, ram, keep the speed that is left, then aim and fire, so that a shot leaves from the new place | `player_robot.gd` | none for the order |
| A hit on a cooling or slow contact still stops the vehicle. A light prop does not, from 4 m/s up and if nothing else blocks in the same step | the same | `m2_stage6` |
| What it knocked over lets it through until it has settled clear of it; a part it broke through, until the vehicle is 1 m away | the same | `m2_stage6` for the first, none for the 1 m |
| **An attack whose weapon has no clear line when the warning ends is called off:** the line is seen and no shot follows | `enemies/enemy_robot.gd` | `enemy_firing_spot` |
| A charge never drives backwards | `enemies/ram_attack.gd` | none |
| A part that comes off leaves with the robot's speed, 2 m/s outwards and 2 m/s up | `robots/robot_body.gd` | none |
| The view starts at -15° | `camera_rig.gd` | `centred_camera`, pinned |
| "Under a roof" is something within 20 m above; out of it the view comes down by 120° a second | the same | `aim_and_recapture` sees it, not the numbers |
| The enemy aims where the core will be (the baseline says it leads the player): two rounds of correction, from its own centre | `enemies/enemy_robot.gd` | none for the two |
| It goes round what is within 2 m, trying ± 35°, 70° and 110°, every 0.25 s | the same | `enemy_firing_spot` sees it arrive |
| Its tracks drive within 45° of the way, and reverse beyond 110° | the same | none |
| A place it does not come nearer to for 3 s is dropped | the same | none |
| A wreck stops its line of fire, but not if it lies on a robot | the same | `enemy_firing_spot`, in part |
| An enemy that cannot appear at its point tries four others, 6 m around, then the same five places at each of the level's other points, and only then waits | `arena.gd` | none for the distance |
| Fans of shots, legs, circuits, motors of the joints | `enemies/enemy_robot.gd`, `robots/joint_motor.gd` | only with test fixtures: **nothing in the game uses them** |

**Presentation** is rebuilt and not translated, but it has numbers too: shake, kick and recoil
(`camera_rig.gd`, `effects/shot_recoil.gd`), how many effects at once (`effects/impact_effects.gd`),
voices, pitch and distance of the sounds (`effects/impact_sounds.gd`), sizes of the HUD
(`combat_hud.gd`, `aimed_enemy.gd`), the burnt look of wrecks (`robots/module_view.gd`). Its tests read the
constants: `cannon_shot`, `m2_stage5`, `impact_sounds`, `combat_hud`, `wrecks_look_burnt`. The keys are in
`input_actions.gd`, and the limits on cost in [quality and budgets](quality-and-budgets.md).

## What must travel with the rules

1. **The names of the materials in the buildings' models.** A cube takes the material that covers
   most of it, and its health comes from that name (silas, #432). A model brought in with other names,
   or with its materials merged, changes the health of walls without any error.
2. **The models themselves,** `data/models/kit/<id>_cubes.glb`. They are in the asset store and not
   in Git. Which cubes a piece has, and of what, should be written by a script into a text
   file made of data only, so that the rules can be tested without the models.
3. **The fixtures.** Many tests do not use the game's machines but those in
   `tests/fixtures/prototypes/`, or the old arena `scenes/arena.tscn`. Translating a test means
   bringing its fixture too, or writing it again on a machine of the game.
4. **The steps of time.** The physics runs at 60 steps a second and the tests count steps. A
   rule that counts "within 0.1 s" gives another result with other steps.

### Where the numbers are

- **In the data files,** `data/**/*.tres`.
- **In the scripts, as the default a file does not change.** Among them the gun's 10 damage and
  -30°, the joints' 90° a second, the tracks' 60°, the 60% and 25% of a part, and the density of
  8 of barrier, walls, pillar, slab and catwalk deck. A script that reads only the data would
  leave them out or write 0. **They are in [the values that stood only in the scripts](script-values.md)**,
  with their names and with which ones Unreal's data files hold.
- **In no file of ours: the engine's own defaults.** They decide how long a fall lasts, and so how hard
  it lands. Godot's documentation for 4.8 gives, for loose bodies,
  [gravity 9.8 and damping 0.1, in a line and turning](https://docs.godotengine.org/en/4.8/classes/class_projectsettings.html), and
  [friction 1 and bounce 0](https://docs.godotengine.org/en/4.8/classes/class_physicsmaterial.html). Unreal needs them written.

## What is not copied

- **The known failure, #418:** a vehicle whose ram has stopped still takes the ram's small share,
  while a stopped part should do nothing. `certification` marks it as a known failure. In the new
  tests the expected result should be the rule, 0.5 **written by hand**, as a difference from
  Godot: today's check reads both shares from the code. The defect shows only with 4 to 7 of the
  ram's 12 cubes left, so the test has to stop there. The case with its numbers, and the check to
  write, are in [the ram that has stopped](script-values.md#the-ram-that-has-stopped-418).
- **Tests of what is left behind:** the debug hangar's screens and controls, `mount_bench`, `scale_bench`,
  `switch_pair`, `stand_ins`, the cel look in `m2_stage3`, and `ground_grid`, which only the
  scale bench uses. `debug_hangar_stats` stays: it pins the machines' figures.
- **Decided, and not in Godot:** the list is at the end of the
  [baseline page](baseline-rules.md#where-the-code-and-an-approved-decision-differ). No test of Godot can check
  those: their results are written from the rules.

## The order proposed

1. A script reads **every** number of the tables from Godot's files at one fixed commit, and writes
   them with the file each comes from.
2. A test compares them with the values written by hand in the baseline page. It is the
   only step that catches a wrong number everywhere.
3. The rules marked "pinned" are translated first, with their tests.
4. For those marked "behaviour" and "none", one check with the number written in it comes before the
   translation. First, because they decide how the game feels: steering, the enemies' distance and
   pause, time between shots, crushing and landing.
5. What moves bodies, such as falls and slides, cannot give the same figures in another engine. There
   the test checks the result: what breaks, what stays up, and that nothing hangs in the air.

## Limits of this page

- No test was run: that they pass is taken from the reviews of the pull requests that merged them.
- "Behaviour" and "none" are a reader's judgement. ilan has checked the page against the code
  and its corrections are in; not every "behaviour" row was opened again.
- The marks go by rule, not by test: a test named here may check more than is said.
- The look, the sounds and the texts of the screen are only pointed at.
