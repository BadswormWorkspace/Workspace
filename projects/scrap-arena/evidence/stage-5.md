# Stage 5 evidence: salvage, waves and the workshop

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Base revision: `aed5d05` plus
the stage 5 changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

On 2026-12-25 the owner chose to bring module upgrades and bonus rules into
M1 with this stage. The numbers below are the agent's, for the owner's review
(decision log).

## What was built

- **Salvage** (`scripts/arena.gd`, `scripts/workshop/salvage_marker.gd`).
  - **What counts.** Modules that come off a robot whole are salvage: those
    left when an enemy's core goes, and those cut off from an enemy's or the
    player's core. The last cubes of a destroyed module fall as scrap. The
    dummy's pieces are not salvage, because a new dummy keeps coming.
  - **Markers.** Salvage gets a spinning diamond above the highest point its
    pieces reach: a large green one over modules, a small yellow one over
    scrap.
  - **Collecting.** Driving within 2.5 m of any of its cubes collects it,
    during a fight or after. The modules go to the inventory, each at its
    upgrade level, and the scrap is counted in cubes. A message says what was
    collected. The status line shows how many modules and how much scrap the
    inventory holds, and the bonuses the robot holds.
- **Waves** replace the stage 4 rule that a destroyed enemy comes back after
  6 s.
  - A wave brings one enemy of each type and ends when all three are
    destroyed.
  - "Wave 1 cleared" then tells the player to collect the salvage and press
    Enter for the workshop. Salvage still on the floor when the workshop opens
    is lost, and the workshop says how many pieces.
  - After the workshop, Enter brings the next wave. In this stage the next
    wave is the same three enemies; the larger enemy and the win come in
    stage 6.
- **Where an enemy appears.** At the first spot with room for it: near where
  its type first appeared, then near the other types' spots. When every spot
  is taken it waits and looks again every second. The wave is not cleared
  while one waits.
  This rule came from the agent's session: the siege tank of wave 2 appeared
  inside the wreck of the wave 1 tank and climbed it to 275 m. A robot inside
  a loose body pushes it up, and the two climb together without end (see
  `RobotBody`).
- **The workshop** (`scripts/workshop/workshop.gd`).
  - **Opening.** It opens where the robot stands, with its own orbiting
    camera. The robot stands whole again: every module repaired, the modules
    it lost still missing (`DesignRules.design_of`).
  - **Pointing.** Point at a face of the robot and a ghost of the selected
    module shows where it would go: flush against the face and centred on
    it, green where it fits, red where it does not. The panel says why it
    does not fit.
  - **Editing.** Left click mounts the module from the inventory. Right click
    takes the module pointed at back into the inventory.
  - **Choosing and paying.** Q and E choose a module, F turns it through the
    four horizontal facings. U upgrades the module pointed at with scrap. X
    turns the selected inventory module into scrap, half a scrap per cube.
  - **Moving round the robot.** A and D turn the camera round the robot,
    W and S raise and lower it, the mouse wheel zooms. Enter starts the next
    wave with the robot as built.
- **What may be mounted** (`scripts/workshop/design_rules.gd`).
  - **Mounting.** A module fits where it overlaps nothing and links to the
    core by the same rules the robot uses to hold together. A closed face,
    such as a cannon's front, does not link. A robot has one core.
  - **Joints.** A module set against a module that rides a joint rides that
    joint too; one set on top of a joint rides the joint.
  - **Taking off.** The core cannot come off, and nor can a module whose
    removal would cut others off the core.
- **Upgrades** (`scripts/robots/robot_module.gd`). Levels 1 to 3. Each level
  above the first gives every cube 25% more health and the module's function
  20% more: a weapon's damage, a locomotion's thrust, a joint's turn rate.
  Level 2 costs 12 scrap, level 3 costs 24. A module keeps its level when it
  comes off and is collected.
- **Bonus rules** (`scripts/robots/bonus_rules.gd`), the same for every robot.
  They are recomputed when a robot is built and whenever a module changes
  state or leaves.

  | Rule | Kind | Who gives it | Effect | Needs |
  |---|---|---|---|---|
  | Shielded | neighbour | armour plate, glacis plate | a linked module takes 75% of the damage that reaches it | both give bonuses (intact or working) |
  | Paired | neighbour | a weapon | a linked weapon deals 120% damage | both give bonuses |
  | Fire control | circuit | head | weapons it reaches through intact modules fire with 80% of their interval; an enemy's pause after an attack is 80% too | every module on the way intact |

  What the three designs get from them:
  - **Starter:** its frame, core and both cannons are shielded by the armour,
    the gunner's too.
  - **Humanoid robot:** both cannons are in the head's fire-control circuit,
    so the walker pauses 2.24 s after an attack instead of 2.8 s.
  - **Tank:** the glacis shields the hull and both tracks.
  - No design has paired weapons.
- **The checks of the earlier stages** run without bonuses
  (`BonusRules.enabled = false`), so they still measure what they did. The
  stage 4 check that a destroyed enemy is replaced after 6 s is gone with the
  rule.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage5.gd
PASS  the starter's armour shields the modules it touches, not itself: ["frame", "core", "cannon", "cannon"]
PASS  the starter's cannons do not touch, so they are not paired
PASS  a damaged armour shields nothing
PASS  two cannons side by side are paired and deal 12 each
PASS  a working neighbour still gives its bonus
PASS  a damaged weapon neither gives nor receives the pairing
PASS  the strider's head reaches both cannons through the torso: they fire every 0.16 s
PASS  one cube off the torso breaks the circuit, though the torso still works
PASS  a level 2 cannon deals 12.0 and its cubes hold 3.91
PASS  a level 3 leg pushes 1.4 times as hard, its cubes 1.5 times as strong
PASS  levels stop at 3; level 2 costs 12 scrap, level 3 costs 24
PASS  the inventory lists what it holds: 2 cannon, 1 leg L2 | scrap 3
PASS  a module taken or scrapped is gone; a cannon gives 8 scrap
PASS  a module holding others, and the core, cannot come off; the cannon at the end can
PASS  a module can go only where it overlaps nothing and links to the core: ["", "it overlaps another module", "it does not link to the core", "it does not link to the core"]
PASS  a second core is refused
PASS  a module mounted on a face sits flush on it, centred: (0, 4, 0)
PASS  a hit of 1 takes 0.75 from a shielded cannon and 1.00 from the armour
PASS  the walker's head shortens its pause to 2.24 s; the gunner has none and keeps 2.20 s
PASS  a destroyed robot's upgraded cannons come off still at level 2: [2, 2]
PASS  a destroyed cannon leaves its last cubes as scrap: [3]
PASS  a destroyed gunner leaves the modules it still had as marked salvage: [&"leg", &"frame", &"leg", &"armor", &"cannon"]
PASS  salvage far from the player stays where it lies
PASS  driving over the salvage collects it: 1 armor, 1 cannon, 1 frame, 2 leg | scrap 4
PASS  collecting says what was collected, and the status line shows the salvage
PASS  the tank's wreck is collected from its edge, 6.2 m from its middle
PASS  salvage left on the floor is lost when the workshop opens: 5 pieces of salvage left on the floor were lost
PASS  with every spot taken, no enemy appears and the wave is not cleared
PASS  once the spots are free, all three appear and stand on the floor: [0.0, 0.0, 0.0]
PASS  destroying every enemy clears the wave
PASS  no enemy comes back while the wave is cleared
PASS  Enter opens the workshop, with its own camera
PASS  the robot stands repaired, without the cannon it lost
PASS  it stands where it was
PASS  the mouse over the armour's top finds that face through the workshop camera
PASS  behind the core, a cannon's closed front would face it: the ghost is red
PASS  a refused module stays in the inventory
PASS  on top of the armour it fits: the ghost is green
PASS  left click mounts the collected cannon
PASS  an upgrade without scrap is refused
PASS  U upgrades the mounted cannon to level 2 for 12 scrap
PASS  right click takes the old cannon off, into the inventory
PASS  the core cannot come off
PASS  the cannon taken off can go back on the armour's side
PASS  Enter starts wave 2 with the robot as built
PASS  wave 2 brings three enemies, all after the new robot
PASS  the collected cannon fires in wave 2, at level 2 (2 of 2 weapons fired)
stage 5: PASS
```

Exit code 0.

- **The rules first.** The first checks run on modules alone, without a
  scene. The rest run on a robot or in the arena, with the enemies' attacks
  turned off.
- **The milestone check** is the last group. A cannon collected from the
  gunner is mounted on the armour's top and upgraded; then the old left
  cannon comes off and goes back on the armour's side. In wave 2 the
  collected cannon fires.
- **Enter** reaches the arena and the workshop as an input event pushed into
  the viewport.
- **The mouse.** The workshop's own path is checked once: a screen point
  over the armour's top, through the workshop camera.

The earlier checks pass with exit code 0 after the last change:

- `tests/test_stage4.gd` (31 checks, `stage 4: PASS`; the replacement check
  is gone)
- `tests/test_stage3.gd` (19, `stage 3: PASS`)
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2.gd` (26, `stage 2: PASS`)
- `tests/test_stage1.gd` (10, `stage 1: PASS`)

`tests/check_physics_engine.gd` still prints only the Jolt pin joint warning.
The main scene runs with `godot --headless --path game --quit-after 1800`. It
exits with code 0 and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-5-salvage.png --scenario=salvage
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-5-workshop.png --scenario=workshop
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-5-workshop-refused.png --scenario=workshop-refused
```

`<card>` is `workspace/2026-12-25_scrap-arena`. Each run printed
`capture <scenario>: saved ...` at 1600x900. Seen in the captures:

- **Salvage:** the gunner, alone, lost a cannon cube by cube and then its
  core. Its wreck lies in front of the player's robot under a large green
  diamond. Two small yellow diamonds hang over the scrap of the cannon and of
  the core. The banner says the wave is cleared.
- **Workshop:** the starter stands repaired. A green ghost of a cannon sits on
  top of its armour plate. The panel lists the inventory (an armour plate and
  a cannon), the scrap and the module pointed at, with the cost of its
  upgrade.
- **Workshop, refused:** the mouse is behind the core. The red ghost of a
  cannon would face the core with its closed front, and the panel says it
  does not link to the core.

Two captures come from the agent playthrough below.
`stage-5-wave-cleared.png` is the moment wave 1 is cleared. The siege tank's
wreck stands under a green diamond, and the status line shows the 9 modules
collected during the fight. `stage-5-mounted.png` is the workshop after the
left click: the collected cannon is mounted behind the starter's right
cannon, against the core, and the panel says "Mounted Cannon L1".

## Frame time

The projectile bench of the earlier stages, 500 projectiles and 12,000 frames
after 120 frames of warm-up, run in turn on stage 4 (`aed5d05`, in a separate
worktree) and on stage 5, first without enemies, then with `--enemies`.

```text
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=12000
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
```

| Round | Stage 4 | Stage 5 |
|---|---|---|
| 1 | 0.765 ms (p95 1.443, max 2.847) | 0.754 ms (p95 1.378, max 5.473) |
| 2 | 0.743 ms (p95 1.309, max 6.332) | 0.745 ms (p95 1.208, max 2.599) |
| 3 | 0.759 ms (p95 1.369, max 3.205) | 0.747 ms (p95 1.233, max 3.192) |

With the enemies:

| Round | Stage 4 | Stage 5 |
|---|---|---|
| 1 | 1.272 ms (p95 2.341, max 6.187) | 1.225 ms (p95 2.103, max 4.489) |
| 2 | 1.283 ms (p95 2.215, max 4.961) | 1.539 ms (p95 2.834, max 6.467) |
| 3 | 1.248 ms (p95 2.124, max 4.061) | 1.296 ms (p95 2.120, max 758.258) |
| 4 | 1.169 ms (p95 2.348, max 5.129) | 1.122 ms (p95 1.976, max 4.903) |
| 5 | 1.610 ms (p95 2.107, max 4346.753) | 1.205 ms (p95 2.488, max 5.307) |
| 6 | 1.205 ms (p95 2.371, max 5.169) | 1.214 ms (p95 2.402, max 7.005) |
| 7 | 1.175 ms (p95 2.012, max 6.804) | 1.098 ms (p95 1.928, max 6.131) |

- **Stage 5 costs what stage 4 did,** with and without the enemies.
- **The longest frames.** A 0.76 s frame in stage 5's third round and a
  4.3 s frame in stage 4's fifth came once each, in both versions, so they
  come from the machine and not from the game. More rounds were run with the
  enemies to tell that apart.
- **What the enemies did.** In each run with enemies all three were alive at
  the end. In most runs they made 9 attacks and fired 38 shots. Stage 5's
  second round had 11 attacks and 50 shots over 18.5 s; its fourth and
  seventh had 8 and 32. The bench does not clear a wave, so it does not
  measure the workshop.
- **A discarded first attempt.** It ran two bench loops at once: a loop that
  had timed out kept running in the background. Its frames, about 3 ms, are
  not used.

## Agent playthrough

A session through the input actions, `AutoplayWaves`.

1. The starter fights wave 1 as in the stage 4 session: it fires at the
   nearest enemy, steps sideways when an aim locks, and drives towards an
   enemy that holds back beyond 14 m.
2. Once the wave is cleared, it drives over the salvage, aiming the camera at
   each piece and holding forward.
3. It presses Enter. It points the mouse where the cannon does not fit, then
   where it fits, and clicks to mount the collected cannon.
4. It presses Enter again and fights wave 2, logging whether the collected
   cannon fires.

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder> --autoplay-session=waves
[  2.38 s] Gunner telegraphs at 13.3 m, in view, with 2 weapons
[  4.83 s] Siege tank telegraphs at 21.2 m, out of view, marked at -63 degrees from ahead, with 1 weapons
[  5.55 s] Walker destroyed (6 shots fired, shortest warning 1.02 s, unannounced 0)
[ 19.78 s] Gunner destroyed (9 shots fired, shortest warning 0.82 s, unannounced 0)
[ 29.30 s] Siege tank destroyed (5 shots fired, shortest warning 1.22 s, unannounced 0)
[ 29.32 s] wave 1 cleared after 29 s: Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 4 intact, 3 working, 0 damaged | enemies: none
[ 29.49 s] salvage on the floor: 7 pieces | 2 cannon, 2 frame, 1 head, 2 strider_leg, 1 torso, 1 waist | scrap 0
[ 39.23 s] collected in 10 s: 1 armor, 2 cannon, 1 engine_deck, 3 frame, 1 glacis, 1 head, 1 heavy_cannon, 1 hull, 2 leg, 2 strider_leg, 1 torso, 2 track, 1 turret, 1 turret_ring, 1 waist | scrap 9, 0 pieces left
[ 39.91 s] pointing where it does not fit: it overlaps another module
[ 40.40 s] left click: Mounted Cannon L1
[ 40.82 s] Enter: wave 2, Starter | Core 80/80 | Weapons 3 | Mobility 96% | Modules: 8 intact, 0 working, 0 damaged
[ 41.39 s] the cannon collected in wave 1 fired in wave 2
[ 44.20 s] player cannon at (1, 2, 3) is now working
[ 45.72 s] Walker destroyed (6 shots fired, shortest warning 1.02 s, unannounced 0)
[ 64.02 s] Gunner destroyed (10 shots fired, shortest warning 0.82 s, unannounced 0)
[ 65.75 s] Siege tank destroyed (4 shots fired, shortest warning 1.22 s, unannounced 0)
[ 65.76 s] wave 2 cleared after 24 s: Starter | Core 80/80 | Weapons 3 | Mobility 99% | Modules: 6 intact, 2 working, 0 damaged | enemies: none
[ 65.76 s] the collected cannon fired in wave 2 (working)
[ 65.76 s] autoplay finished
```

Lines are shortened and most are left out. The run exits with code 0 and
prints no errors.

- **Collecting during the fight.** The line "salvage on the floor" gives
  the pieces on the floor, then what the inventory already holds. By the end
  of wave 1 the starter had already collected the walker's 9 modules,
  including its two cannons, by driving over them while dodging. The 7
  pieces left on the floor were the gunner's and the siege tank's.
- **The workshop.** The robot came back repaired. The collected cannon went
  behind the starter's right cannon, against the core
  (`stage-5-mounted.png`).
- **Wave 2.** The robot started with three cannons. The collected cannon
  fired at once, and ended the wave hit but still working.
- **The milestone check.** This is the check in play: a piece collected from
  an enemy during a fight, mounted in the workshop, works in the next wave.
- **A second run** gave the same result: both waves cleared, the collected
  cannon fired in wave 2.

The session found five faults, all fixed before the runs above:

- **The tank climbing its wreck.** The wave 2 tank appeared inside the wave 1
  wreck and climbed it (see "Where an enemy appears").
- **Large wrecks out of reach.** Salvage was first collected within 2.5 m of
  its middle, so the tank's wreck could never be reached. It is now 2.5 m
  from any of its cubes.
- **A renderer error.** The ghost reallocated its buffer every frame while
  the mouse pointed at nothing; the renderer reported "Buffer argument is not
  a valid buffer". The ghost now only grows its buffer and hides when empty.
- **The stage 4 session.** Enemies are now freed as soon as they are
  destroyed, and the stage 4 session read a freed one. It now checks first;
  `--autoplay-session=enemies` runs to its end again without errors.
- **The robot that would not close in.** Without driving towards a far enemy,
  one run did not clear wave 1 in 90 s: the siege tank held back. Closing in
  was added to the script.

**For the owner's review.** In every session of this stage the starter
cleared both waves with its core untouched (80 of 80). In the sessions
before closing in was added, the walker was destroyed before its first shot
in each wave. The starter's armour now shields its core and cannons. The
numbers may make the fight too easy; the owner's play test decides.

## Known limits

- **The next wave.** Wave 2 is the same three enemies; the larger enemy and
  the win come in stage 6.
- **Facings.** The workshop turns modules only through the four horizontal
  facings. The ghost is the module's cubes, not its model.
- **The camera after the workshop.** The robot comes back facing as it did,
  and the camera keeps the pitch it had.
- **A late enemy.** One that waited for a spot appears as soon as one is
  free, which can be close to the player.
- **Salvage reach.** It is collected from 2.5 m across the floor and 3 m in
  height of a piece, so a piece resting on top of a tall robot can be out of
  reach.
- **The status line** shows how many modules the inventory holds; the list
  is in the workshop.
- **Owner play test pending.**
