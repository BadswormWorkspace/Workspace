# Scrap Arena: the rules and numbers the Godot baseline implements

Issue #406, 2027-01-01, by ilan-gameplay-programmer. A document only: it changes
no code, and no game was run to write it. Everything below is read from the code
of `concept/scrap-arena` at `b085191f`.

It is the reference for the Unreal trial (#398): what the game does today, rule
by rule, with its numbers, so that the same rule can be built elsewhere and
compared. How to start the game, its keys and its tests are in the
[manual](baseline-manual.md).

- **What is approved** is in the [rules wiki](wiki/README.md) and its sources. This
  page does not say whether a rule is approved; where the code and an approved
  decision differ, it says so at the end, without choosing.
- **Paths** are under `projects/scrap-arena/game/`. A number has the file it comes
  from beside it, or at the head of its section.
- **Worked out** marks arithmetic done here on those numbers. What was measured by
  running the game is in the [balance matrix](balance-matrix.md).
- **Not in the baseline** marks what exists only on a branch that is not merged.

Lengths are in metres, times in seconds, speeds in m/s. Mass, health and damage
have no unit. Physics runs at 60 steps a second.

## What a robot is made of

A robot is a set of **modules**, each made of cubes of 0.5 m. A module has one
function; damage is counted cube by cube.

### The modules

Source: `data/modules/<id>.tres`, with the defaults of
`scripts/robots/module_type.gd`. Health and mass of the whole module are worked out.
What each is worth in a fight is in the [balance matrix](balance-matrix.md), "The
modules".

| Module | Cubes | Health of a cube | Mass of a cube | Whole health | Whole mass | What it is |
|---|---|---|---|---|---|---|
| `core` | 8 | 10 | 1.25 | 80 | 10 | losing it destroys the robot |
| `vehicle_chassis` | 160 | 6.25 | 1.125 | 1000 | 180 | structure, base part |
| `vehicle_cabin` | 48 | 7.5 | 1.25 | 360 | 60 | structure, base part |
| `vehicle_ram` | 12 | 8.75 | 1.75 | 105 | 21 | ram; shields its neighbours |
| `vehicle_turret` | 16 | 11.25 | 1.5 | 180 | 24 | rotating joint |
| `vehicle_gun` | 12 | 60 | 0.625 | 720 | 7.5 | weapon, "Turret gun" on screen |
| `wheel` | 5 | 30 | 0.875 | 150 | 4.375 | locomotion, base part |
| `hull` | 112 | 6.25 | 1.125 | 700 | 126 | structure, base part |
| `engine_deck` | 26 | 5 | 1 | 130 | 26 | structure, base part |
| `glacis` | 16 | 8.75 | 1.75 | 140 | 28 | armour; shields its neighbours |
| `turret_ring` | 12 | 11.25 | 1.5 | 135 | 18 | rotating joint |
| `turret` | 66 | 7.5 | 1.25 | 495 | 82.5 | structure, carried by the ring |
| `heavy_cannon` | 12 | 60 | 10 | 720 | 120 | weapon |
| `track` | 48 | 30 | 0.875 | 1440 | 42 | locomotion, base part |

"Base part" matters only in the debug hangar, where those cannot be mounted or
taken off.

### The machines

Source: `data/robots/`. Totals worked out.

| Design | Modules | Mass | Thrust | Who has it |
|---|---|---|---|---|
| `vehicle` | chassis, cabin, core, ram, four wheels, turret, turret gun | 320 | 360 | the player, key 1, the default |
| `tank` | hull, core, glacis, engine deck, two tracks, turret ring, turret, heavy cannon | 494.5 | 600 | the player, key 2; the siege tank |
| `tank_leader` | the tank with every module at level 3 | 494.5 | 840 | the leader |

### The states of a module

Source: `scripts/robots/robot_module.gd`; thresholds in
`scripts/robots/module_type.gd`.

| State in the code | Cubes standing | Works | Gives and receives bonuses | Holds its neighbours |
|---|---|---|---|---|
| `INTACT` | all | yes | yes, circuits too | yes |
| `WORKING` | 60% or more | yes | yes, no circuits | yes |
| `DAMAGED` (the design's "incapacitated") | 25% or more; 30% for the glacis and the ram | no | no | yes |
| `DESTROYED` | fewer | no | no | no: the cubes left fall as scrap |

- **A module that stops does nothing at all:** it does not fire, drive or turn. The
  rule is the same for the player and the enemies.
- **Tracks and wheels also break by section** (`is_cut`, `section_axes` in their
  data). A track is destroyed when one slice across its length has no cube left.
  Its thinnest slice has 4 cubes, so 120 health, or 160 damage while the glacis
  shields it (worked out). A wheel is destroyed with the first cube it loses.
- **Levels** go from 1 to 3. Each level over the first adds 25% of the health of
  every cube and 20% of the function: a weapon's damage, a locomotion module's
  thrust, a joint's turning speed.

### How modules hold together

Source: `scripts/robots/robot_graph.gd`.

- Two modules are linked when they share an open cube face. A face listed in
  `blocked_faces`, such as a gun's muzzle, links nothing.
- A module mounted on a joint is linked only to that joint and to the modules
  mounted on the same joint.
- A link, once there, lasts while both modules stand, whatever cubes they lose.
- When a module is destroyed, every module with no path of links to the core comes
  off, whole, as one loose body for each group.
- When the core is destroyed, the robot is destroyed.

### Bonuses

Source: `scripts/robots/bonus_rules.gd`.

| Bonus | When | Effect |
|---|---|---|
| Shielded | linked to a working module that shields its neighbours | takes 0.75 of the damage |
| Paired | a weapon linked to another weapon | its shots deal 1.2 times the damage |
| Fire control | reached through intact modules from one that leads fire control | fires every 0.8 of its interval |

In the two machines, the ram shields the vehicle's chassis, and the glacis shields
the tank's hull and tracks. No module of the game leads fire control.

## Weapons and shots

Sources: `data/modules/heavy_cannon.tres`, `data/modules/vehicle_gun.tres`,
`scripts/robots/module_type.gd`, `scripts/projectile_system.gd`.

| | Turret gun | Heavy cannon |
|---|---|---|
| Time between shots | 0.2 | 1.5 |
| Shot speed | 70 | 90 |
| Damage of a shot | 10 | 45: 22.5 as a hit and 22.5 as a blast |
| Damage a second (worked out) | 50 | 30 |
| Arc across, in all | 120° | 16° |
| Lowest and highest angle | -30° and 85° | -10° and 20° |
| Blast | none | radius 2, push 4 |

- **Ammunition is unlimited.** There is none in the code.
- **Every weapon fires with one button.** Each one that is ready, works and has the
  point aimed at inside its arc fires at it (`fire_weapons_at` in
  `scripts/robots/robot_body.gd`).
- **The arc is centred on the way the weapon is mounted**, and a joint that carries
  it turns the arc with it (`scripts/robots/weapon_arc.gd`).
- **Joints turn about the vertical only**, towards the point aimed at: 90° a second
  for both, with no limit to either side (`aim_joints_at`). No barrel tilts: the
  gun stays level, and the shot leaves its muzzle straight for the point aimed at.
  *The tilting gun is not in the baseline: #364.*
- **A shot flies straight**, with no drop, for 3 seconds at most. Its whole path in
  a step is checked, so it cannot pass through something thin.
- **Shots do not hit their own side** (`scripts/layers.gd`): the player's pass
  through the player, and the enemies' pass through enemies. A blast reaches both.
- A shot that hits a loose body pushes it, with an impulse of 0.15 for each m/s of
  its speed.
- At most 4096 shots fly at once.

## Damage by cube

### A hit

Sources: `scripts/robots/hole_rule.gd`, `take_hit` in `scripts/robots/robot_body.gd`,
`scripts/structures/cube_hits.gd`. The rule is the same for robots and buildings.

1. The hit goes to the cube that holds the point 0.05 m inside the surface, along
   the shot.
2. Damage left over, once that cube is destroyed, goes to the standing cube nearest
   the point of entry, then to the next, until it runs out.
3. "Nearest" counts a distance along the shot as half of one to the side, so a hole
   is about twice as deep as it is wide. Nothing behind the surface is touched, and
   nothing beyond 1.5 m, measured that way.
4. On a robot it goes on from one module to the next. A shielded module uses up
   more damage for the same health lost.

A destroyed cube flies off along the shot at 3 m/s, with a little scatter, and
disappears after 4 seconds. At most 160 of those fragments live at once
(`scripts/robots/cube_fragment.gd`). They touch only the ground and the buildings, do
no damage, and cannot be shot or collected.

### A blast

Sources: `scripts/chains/explosion.gd`, `scripts/chains/reactor.gd`. Only the heavy
cannon's shell explodes, whoever fires it. It goes off where it lands, after its
hit.

- **By distance:** full at the centre, falling in a straight line to nothing at the
  radius.
- **By what stands between:** each cube of a building on the line lets half of it
  through. A brick cube lets 0.9 through to the cubes of buildings behind it, and
  half to a robot.
- **Buildings:** every standing cube in the radius takes its own share, by the
  distance to its centre, times 2 if it is brick.
- **Robots:** each takes one hit, at the point of it nearest the blast. The one the
  shell struck takes the whole blast where it was struck. The player's own shell
  hurts the player too.
- **Loose bodies** are pushed away, at 4 m/s in the centre and less further out.
  Nothing shields from the push.

Everything is read before anything is damaged, so the result does not depend on the
order.

### What buildings are made of

Source: `scripts/structures/piece_type.gd`. A cube is of the material that covers most
of its faces in the model (`data/models/kit/<id>_cubes.glb`), so a piece can be of more
than one. Steel counts as sheet metal in the pieces whose `data/structures/<id>.tres`
says so.

| Material | Health of a cube | Pieces |
|---|---|---|
| glass | 1 | `window_wall`, its panes |
| wood | 10 | none today |
| brick | 15, and blasts and landings count double | `brick_wall`, `window_wall` |
| sheet metal | 16 | `container`, `storage_tank`, `fence_panel`, `corrugated_roof`, `water_tower_tank`, `water_tower_roof` |
| asphalt | 20 | none today |
| concrete | 25 | `concrete_wall`, `concrete_pillar`, `floor_slab`, `barrier`; some cubes of `brick_wall`, `window_wall`, `storage_tank`, `fence_panel`, `light_pole`, `water_tower_leg` |
| steel | 40 | `steel_beam`, `steel_column`, `catwalk_deck`, `catwalk_leg`, `railing`, `stairs`, `light_pole`, `water_tower_leg` |

The size and density of each piece are in its file; the density is 8 where the file
gives none. A piece weighs its box's volume times its density, and a part of it the
share of its cubes still standing.

The ground and the wall round the district are solid boxes, not cubes: nothing
damages them (`scripts/levels/district_level.gd`).

### When a building falls

- **What stands** (`scripts/structures/support_graph.gd`). A piece stands with a
  cube on the ground, or with its centre of mass inside the area its contacts with
  standing pieces span. Nothing hangs from its side.
- **A piece cut in two** (`scripts/structures/building.gd`). Cubes that no longer
  touch become a part of their own, which stands or falls by the same rule. A group
  of 2 cubes or fewer crumbles instead.
- **What it strikes** (`scripts/structures/falling_piece.gd`). A falling part deals
  0.1 × its mass × the speed they meet at, 300 at most, to a robot or a standing
  piece. Below 2 m/s it deals nothing. The same thing is struck again only after
  0.5 seconds.
- **A hard landing** (the same file). A part that loses 5 m/s or more within 0.1
  seconds takes 0.25 × its mass × the speed lost, once a fall. All its glass breaks.
  The damage opens cracks: layers one cube thick across its longest side, in the
  middle third, three at most, none in a part shorter than 3 m (`_find_cracks` in
  `scripts/structures/piece_view.gd`).
- **Limits on the cost** (`scripts/structures/building.gd`): one part breaks on
  landing in each physics step, the heaviest first. With 300 parts falling at once,
  a landing breaks the glass only.
- **No bounce:** a part keeps at most 0.3 m/s upwards after a step.
- **At rest:** slower than 0.2 m/s for 0.5 seconds, a part freezes and is cover
  from then on. It can be shot apart. Most are frozen within 10 seconds. One that
  lies on something that can move, such as a robot, stays loose.
- **Small debris**, under 1 m in its longest side, does not stop robots or shots
  once it is at rest.

Where these rules come from: [cube structures](cube-structures-plan-1b.md),
[landing damage](landing-damage-design.md),
[brick and sheet metal](brick-and-sheet-metal-design.md).

## Movement and lost parts

### How fast

Source: `locomotion_of` in `scripts/robots/robot_body.gd`.

- **Mobility** is the thrust of the locomotion modules that work, divided by the
  robot's mass, and 1 at most.
- **Top speed** is that of the strongest locomotion module times the mobility. The
  strongest also decides how the robot steers.
- The mass is that of the cubes still standing, so losing parts makes a robot
  lighter.
- With no working locomotion the mobility is 0: the robot cannot drive or turn.

| | Wheel | Track |
|---|---|---|
| Thrust | 90 | 300 |
| Top speed | 14 | 7 |
| Acceleration | 7 | 12 |
| Steers like | a car | a tank |

What is left after a loss, with everything else whole (worked out):

| Lost | Top speed |
|---|---|
| one wheel of four | 12.0 |
| two wheels | 8.1 |
| three wheels | 4.1 |
| one track of two | 4.6 |
| all wheels, or both tracks | 0 |

**The side does not matter.** A tank without one track, or a vehicle without the
wheels of one side, still drives straight, only slower. *The drag and the pull
towards the dead side, and tracks seen to run, are not in the baseline: #377.*

### Steering

- **Tracks** (`scripts/player_robot.gd`): W and S drive along the hull. A and D turn
  it, also where it stands, by 60° a second times the mobility.
- **Wheels** (`scripts/robots/car_handling.gd`): like a car, with no turning on the
  spot.

| Wheels | Value |
|---|---|
| Steering angle, standing and at top speed | 34° and 9° |
| How fast the wheels steer | 120° a second |
| Top speed backwards | 0.4 of the forward one |
| Braking | 22 m/s² |
| Slowing with no key held | 2.5 m/s² |
| Grip | sideways speed falls by exp(-6) a second |
| Shortest wheelbase counted | 1 m |

With no wheel ahead of its centre of mass, the vehicle cannot steer.

### Ramming

Source: `scripts/robots/ram_rule.gd`. The player rams only on wheels. An enemy
with no weapon left rams too, by the same rule, its target alone.

- **The blow** is mass × closing speed × 0.0125, from 4 m/s up. A whole vehicle at
  14 m/s strikes for 56 (worked out).
- **The one who rams** takes half of it in the cubes that touched, or 0.15 where
  they are the ram's.
- **Light props** (`barrier`, `fence_panel`, `light_pole`) are knocked over whole.
  The blow counts a quarter, so the vehicle's own share does too. It drives on and
  keeps mass ÷ (mass + 1.5 × the prop's mass) of its speed.
- **Loose upright parts** of a building give way in the same way, if they weigh a
  quarter of the vehicle or less and are more than twice as high as they are thick.
  One held up by something behind it breaks where the vehicle meets it.
- The same thing is rammed again only after 0.5 seconds.

## The camera and the aim

Source: `scripts/camera_rig.gd`. Design:
[camera view](camera-view-design.md).

| | Value |
|---|---|
| Distance behind the robot | 7 |
| Height of the point it turns about | 1.4 over the robot's top, and 3 at least |
| Field of view | 70° |
| Lowest and highest view | -55° and 25°; 60° with a structure overhead |
| How far the aim reaches | 300 |

The point aimed at is the first thing under the crosshair, or the point 300 m away.
Looking round with the right button leaves the aim where it is, and the view comes
back in 0.15 seconds. *The view from the gunner's seat is not in the baseline:
#362. Nor is the crosshair that says a gun cannot reach: #364.*

## Salvage, workshop and unlocks

The rule and its reasons: [what an enemy's blocks give](salvage-rule-design.md).

### What a part gives

Sources: `_settle` in `scripts/arena.gd`, `scripts/workshop/inventory.gd`.

| An enemy's part | It came off before the core went | It was still on when the core went |
|---|---|---|
| works | recovered whole, and its type unlocked | scrap; its type can be picked |
| stopped | its type unlocked | its type can be picked |
| destroyed | scrap | scrap |

- **The pick:** for each enemy killed at its core, the player unlocks one of the
  types left on the wrecks that are still locked. The game asks at the workshop, or
  on the end screen. If one is left, it unlocks by itself. The question cannot be
  skipped.
- **Scrap in the field** is half a scrap for each cube still standing, rounded down,
  and never more than half of what the workshop pays for the whole part. A core
  gives none.
- **The player's own parts** that come off can be picked up again as they are.
- **Collecting:** drive within 2.5 m of any of its cubes, no more than 3 m above or
  below (`PICKUP_RADIUS` and `PICKUP_HEIGHT` in `scripts/arena.gd`).
- What is still on the ground when the workshop opens is lost. Enter says so once
  before it opens (`scripts/wave_panel.gd`).

### The workshop

Sources: `scripts/workshop/workshop.gd`, `scripts/workshop/design_rules.gd`. It opens
between two waves.

- **Repairs are free.** Every module still on the robot is whole again. Those lost
  stay lost.
- **Mounting is free placing:** a part goes on any open face, turned in quarter
  steps, as long as it overlaps nothing and is linked to the core. One core only,
  which cannot come off, and no joint on a joint. A part that holds others cannot
  come off.

| | Scrap |
|---|---|
| A part turned into scrap | half a scrap for each of its cubes |
| Upgrade to level 2 | costs 24 |
| Upgrade to level 3 | costs 48 |
| A lost wheel bought back | costs 12 |

With no wheel left and less than 12 scrap, one wheel costs whatever there is
([design](buy-back-wheels-design.md)). Nothing else that was lost can be bought.

### What stays between runs

Source: `scripts/workshop/unlocks.gd`. The unlocked types are kept in
`user://unlocks.cfg`, after a win or a loss, and only when the game is played:
tests, benches and captures write nothing. **They change nothing yet:** the machine a
run starts with is always the one chosen with the key.

## Enemies

Sources: `data/enemies/siege_tank.tres`, `data/enemies/tank_leader.tres`,
`scripts/enemies/enemy_robot.gd`.

| | Siege tank | Leader tank |
|---|---|---|
| Machine | `tank` | `tank_leader` |
| Distance it keeps | 22, give or take 4 | the same |
| Speed | 0.8 of its top speed | the same |
| Warning before a shot | 1.2 | 1.2 |
| Aim locked, at the end of the warning | 0.4 | 0.4 |
| Shots in an attack | 1 | 2, 0.3 apart |
| Pause after an attack | 3.5 | 3.5 |
| Longest range | 45 | 45 |
| Spread | 0° | 0° |
| Moves while it attacks | no | no |

- **The warning** is a line from the gun. Until the aim locks it follows the
  player's core, ahead of it by the shell's flight; then it stays still, and the
  shell goes there.
- **One enemy attacks at a time** (`MAX_ATTACKING_ENEMIES` in `scripts/arena.gd`);
  the others try again every 0.3 seconds.
- **The first attack** comes 2.5 seconds after the enemy appears, and 0.7 later for
  each place in the wave.
- **No clear shot:** after 2 seconds it looks for a place to fire from, on a 2 m
  grid (`scripts/enemies/firing_spot_search.gd`). A wreck in the way counts as a
  wall.
- **Its joint stopped:** it aims by turning the whole hull.
- **No weapon left** (`scripts/enemies/ram_attack.gd`,
  [design](disarmed-enemy-design.md)): it stands still and warns for 1.2 seconds,
  charges at full speed, then backs off 6 m, or for 3 seconds. This takes no turn to
  attack.
- **No weapon and no way to move:** it is defeated. Its parts count as taken off
  before the core went.

## A run

Sources: `scripts/levels/district_level.gd`, `scripts/arena.gd`. Design:
[opening waves](opening-waves-design.md).

| Wave | Enemies |
|---|---|
| 1 | one siege tank |
| 2 | two siege tanks |
| 3, the last | the leader and a siege tank |

- **The place** is the industrial district, 100 by 90 m, with an open yard of 44 m in
  the middle. The player starts at the south, the enemies at the north.
- A wave ends when all its enemies are destroyed or defeated. Then the player
  collects, presses Enter for the workshop, and Enter again for the next wave.
- **Win:** the leader is destroyed, whoever else is left. **Loss:** the player's core
  is destroyed. The end screen comes 2 seconds later.
- A player's robot that can neither fire nor move stays alive: the match goes on.
- An enemy with no room to appear waits, and tries again every second.

Until the player has taken a working part off an enemy once, the enemy aimed at has
the neck of its turret marked on the screen, with one line of help. The leader is
never marked ([design](first-prey-design.md), `scripts/prey_mark.gd`).

## Where the code and an approved decision differ

Listed, not resolved: which one changes is not decided here.

### Decided, and not in the baseline

| Decision | The code today | Where it stands |
|---|---|---|
| Ammunition is limited, and refilled in the workshop, from enemies and from crates (`direction.md`, 2026-12-28, the parts of 2026-12-29 and 2026-12-30) | unlimited, no crates | [plan](ammunition-plan.md), not built |
| Damage has kinds, energy included, for robots and structures (`direction.md`, 2026-12-28 and 2026-12-31) | one kind. The only trace is brick taking blasts and landings twice; a shot at brick counts once, and so does a ram | [plan](damage-kinds-plan.md), not built |
| The gun follows the aim up and down, and the crosshair says when it cannot reach (#351) | level guns, one crosshair | #364, open |
| A machine that loses one side's tracks or wheels drags that side and pulls round (`direction.md`, 2027-01-01) | it drives straight, slower | #377, open |
| First person from the gunner's seat (`direction.md`, 2026-12-31) | one view | #362, open |
| Blocks unlocked go into the starting configuration (`direction.md`, 2026-12-31) | the unlocks are kept and change nothing | #368, suspended by #399 |
| Rubble stays, gets in the way and is collected by standing still; robots and vehicles leave material (`direction.md`, 2026-12-29) | a destroyed cube disappears after 4 seconds and gives nothing; fallen parts stay, and cannot be collected | not built |
| Chains, their bounty, bonuses in the city and a score (`direction.md`, 2026-12-29 and 2026-12-30) | blasts only: no fuse, no fire, no score | [plan](chains-plan.md), not built |
| The saw, limbs that are cut off, mechs, drones (`direction.md`, 2026-12-31 and 2027-01-01) | none | designs only |
| The tank's shot and blast, and the engine and tracks, made again in versions to choose from (`direction.md`, 2027-01-01) | the earlier shot and blast; no engine, no tracks | #353 and #361, open |
| Parts go in fixed places, with extra places for weapons on the base, and every starting part can be bought back | free placing on any linked face; only wheels are bought back | the owner's answers are in #395, open; the plan as a whole is not approved |

### The specification says it, and the code does not

- **"The ground is cubes too"** ([README](../../projects/scrap-arena/README.md),
  "Decided technical rules"). The ground of cubes exists
  (`scripts/ground/ground_grid.gd`) and only the scale bench uses it. In the
  district the ground is one solid box.
- **The circuit bonus.** The code has one circuit, fire control, and no module of the
  game can start it: only a test fixture can.
- **"Incapacitated".** The code still calls that state `DAMAGED`. The README says so.
- **Legs.** The README describes how a robot on legs moves. The code can do it, and
  only the prototypes of the M1 bench have legs.

### The documents are behind the code

- The [wiki](wiki/README.md) has as APPROVED, and not IMPLEMENTED, rules that are
  merged: what a block gives by its state, the pick after a core kill, a lost run
  keeping its unlocks (#320), and the first prey (#390).
- The [balance matrix](balance-matrix.md) is measured at an earlier commit, and calls
  the salvage rule "not built".
- The README's contents of M1 describe the first bench, with its three designs and
  its enemies. The game that starts today is the district above.
