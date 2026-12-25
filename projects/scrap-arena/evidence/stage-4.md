# Stage 4 evidence: enemies

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Base revision: `8484869` plus
the stage 4 changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

## What was built

- **Three enemy types**, as data (`data/enemies/*.tres`, read by
  `scripts/enemies/enemy_type.gd`). Each is one of the three robot designs of
  the earlier stages, in a tint of its own. How far it stays, how it moves,
  its telegraph and its pattern come from the type. Damage and shot speed come
  from its weapon modules, as for the player.

  | Type | Design | Moves | Telegraph | Attack |
  |---|---|---|---|---|
  | Gunner | starter, blue tint | holds 16 m and circles, changing way every 3 s | a red line from each cannon to its aim, 0.8 s | a burst of 3 rounds from each cannon, 0.12 s apart |
  | Walker | strider, violet tint | closes in to 7 m; its waist turns to aim | a violet glow growing at each muzzle, 1 s, flashing at the end | a fan of 3 shots from each cannon at once, 24 degrees wide |
  | Siege tank | tank, sand tint | holds 22 m on its tracks; its turret follows | a thick orange line from the heavy cannon, 1.2 s | one 45-damage shell, larger than the other shots |

- **The enemy** (`scripts/enemies/enemy_robot.gd`) is a robot of the same kind
  as the player's, on the enemy layer, taking damage the same way.
  - **Moving.** It moves to hold its range, steering round what stands in its
    way. A robot on legs turns to face the player. The tank turns its hull
    towards where it is going, as the player's tank does.
  - **Attacking.** It attacks in three steps: a telegraph, its shots, a pause.
    In the last part of the telegraph its aim stops following the player and
    it holds still: 0.3 s for the gunner and the walker, 0.4 s for the tank.
    The siege tank stops for its whole telegraph.
    It aims where the player's core will be when its shots arrive.
  - **When it holds fire.** It attacks only with a clear line to the player,
    and only with the weapons whose arc covers the player. A weapon whose line
    to the aim is blocked when the telegraph ends does not fire; if none can,
    the attack is called off.
- **What is shown.** The telegraph (`scripts/enemies/telegraph_view.gd`) shows
  one mark per weapon that will fire, so an enemy that lost a weapon shows one
  mark fewer. Each type's shots have its own colour.
- **The threat marker** (`scripts/threat_indicator.gd`, in the HUD) is an
  arrow on a ring round the crosshair for every enemy out of view, pointing
  where it is: up is ahead, down is behind.
  - An idle enemy gets a small grey arrow.
  - An enemy that telegraphs gets a large arrow in its colour, with a ring
    that fills as the attack nears.
  - An enemy in view gets none; its telegraph shows in the world.
- **The arena** brings one enemy of each type, the walker and the siege tank
  behind the player at the start.
  - Their first attacks come no sooner than 2.5 s, 3.2 s and 3.9 s after
    they appear.
  - A destroyed enemy is replaced 6 s later, at the first free spot near where
    its type first appeared.
  - The status line counts the enemies alive.
- **Two rules the agent added while playing the session** (decision log):
  - Only one enemy attacks at a time. With three at once, the starter, dodging,
    was destroyed 11.6 s into the session.
  - With enemies in the arena the dummy stands as a target and does not fire.
    In that same session the dummy's fire had broken the player's armour
    before any enemy attacked.
- **The checks of the earlier stages** run the arena without enemies
  (`Arena.enemies_enabled = false`). The benches and the earlier captures and
  sessions bring them only with `--enemies`, so they still measure and show
  what they did.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage4.gd
PASS  the arena brings a gunner, a walker and a siege tank: ["gunner with [&\"cannon\", &\"cannon\"]", "walker with [&\"cannon\", &\"cannon\"]", "siege_tank with [&\"heavy_cannon\"]"]
PASS  each type has its own telegraph, colour and shots
PASS  enemies are on the enemy layer, in their own tint
PASS  all three attack in turn, never two at once (3 types in 7.0 s, when the player, standing still, was destroyed, at most 1 at once)
PASS  with enemies in the arena the dummy stands as a target and does not fire
PASS  gunner: its telegraph shows a mark at each of its 2 weapons for all 0.80 s before it fires
PASS  gunner: no shot leaves before its telegraph is over (the first after 0.82 s)
PASS  gunner: its aim stays put in the last 0.3 s
PASS  gunner: a burst of 3 rounds from each cannon, 0.12 s apart
PASS  gunner: a player who stands still is hit (6 of 6 shots)
PASS  walker: its telegraph shows a mark at each of its 2 weapons for all 1.00 s before it fires
PASS  walker: no shot leaves before its telegraph is over (the first after 1.02 s)
PASS  walker: its aim stays put in the last 0.3 s
PASS  walker: a fan of 3 shots from each cannon at once, 24 degrees wide
PASS  walker: a player who stands still is hit (6 of 6 shots)
PASS  siege_tank: its telegraph shows a mark at each of its 1 weapons for all 1.20 s before it fires
PASS  siege_tank: no shot leaves before its telegraph is over (the first after 1.22 s)
PASS  siege_tank: its aim stays put in the last 0.4 s
PASS  siege tank: one heavy shell, of 45 damage, larger than the other shots
PASS  siege tank: it stops and its turret holds still while it telegraphs
PASS  siege_tank: a player who stands still is hit (1 of 1 shots)
PASS  an enemy behind the camera gets a small marker pointing straight down, behind
PASS  while it telegraphs, its marker is a threat that fills as the attack nears
PASS  an enemy in view gets no marker
PASS  it attacks a target to the east with its east cannon only
PASS  with that cannon gone, it neither telegraphs nor fires to the east
PASS  it still attacks to the north, with its north cannon
PASS  a gunner that lost both cannons keeps moving but never telegraphs or fires
PASS  it does not attack through the pillar
PASS  it attacks once the player steps out from behind it
PASS  stepping sideways when the gunner's aim locks avoids its burst: 6 hits standing, 0 dodging
PASS  a destroyed gunner is replaced by a new one after 6.0 s
stage 4: PASS
```

Exit code 0. Except for the first two, every check runs in the arena.

- **One enemy at a time.** The checks of each type, of the markers and of
  dodging keep one enemy, placed by `Arena.stage_enemy` on open floor at its
  range, a little right of straight ahead, or straight behind.
- **The arc check.** It uses an enemy built from the target dummy's design,
  with a cannon on each side, and destroys its legs first. Without working
  locomotion an enemy does not turn, so each cannon covers only its own side.
- **The telegraph.** Its marks are counted every tick of the telegraph after
  the view is updated as a frame would update it.
- **The first shot.** It leaves one tick after the telegraph's full time.

The earlier checks pass with exit code 0 after the last change:

- `tests/test_stage3.gd` (19 checks, `stage 3: PASS`)
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2.gd` (`stage 2: PASS`)
- `tests/test_stage1.gd` (10, `stage 1: PASS`)

`tests/check_physics_engine.gd` still prints only the Jolt pin joint warning.
The main scene, now with the enemies, runs with
`godot --headless --path game --quit-after 1800`. It exits with code 0 and
prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-4-gunner.png --scenario=enemy-gunner
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-4-walker.png --scenario=enemy-walker
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-4-siege-tank.png --scenario=enemy-tank
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-4-threat-behind.png --scenario=threat-behind
```

`<card>` is `workspace/2026-12-25_scrap-arena`. Each run printed
`capture <scenario>: saved ...` at 1600x900, with the spring arm at its full
7.00 m. Each capture is taken on the first frame of the enemy's lock, and
for the walker on a bright flash of its glow. Seen in the captures:

- **Gunner:** the blue starter at 16 m, two red lines from its cannons to
  the player's robot.
- **Walker:** the violet strider close in, a bright violet ball at each
  arm's cannon.
- **Siege tank:** the sand tank at 22 m, a thick orange line from its heavy
  cannon to the player's robot.
- **Threat behind:** the gunner stands behind the camera, out of view. Its
  two red lines come past the camera into the player's robot, and a red
  arrow with a filling ring sits on the ring round the crosshair, pointing
  down and right, towards where the gunner has circled.

`stage-4-fight-markers.png` comes from the agent playthrough below, 5.7 s
in. The siege tank telegraphs from behind and to the right: an orange line
comes into the player's robot, and an orange arrow with its ring points to
the tank. Two small grey arrows, up and to the left, mark the gunner and the
walker, out of view and not attacking.

## Frame time

The projectile bench of the earlier stages, 500 projectiles and 12,000 frames
after 120 frames of warm-up, run in turn on stage 3 (`8484869`, in a separate
worktree), on stage 4 as it runs that bench, and on stage 4 with the enemies.
With `--enemies` the bench takes the player's robot off its layer, so enemy
shots pass through it and the bench runs to the end. The enemies attack as
in play, and the bench projectiles still hit them.

```text
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=12000
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
```

| Round | Stage 3 | Stage 4 | Stage 4 with enemies |
|---|---|---|---|
| 1 | 0.730 ms (p95 1.157, max 2.698) | 0.745 ms (p95 1.344, max 12.085) | 1.175 ms (p95 1.962, max 3.859) |
| 2 | 0.739 ms (p95 1.247, max 3.174) | 0.747 ms (p95 1.396, max 3.124) | 1.225 ms (p95 2.026, max 4.031) |
| 3 | 0.727 ms (p95 1.186, max 2.722) | 0.743 ms (p95 1.234, max 3.983) | 1.161 ms (p95 1.967, max 5.671) |

- **Without enemies,** stage 4 costs what stage 3 did.
- **With the three enemies,** a frame costs about 0.45 ms more. Each run with
  enemies measured about 14 s, in which the enemies made 9 attacks and fired
  38 shots, and all three were alive at the end.
- **The 12 ms frame** of stage 4's first round came once, in a run without
  enemies.
- **The load.** The machine was much less loaded than when stage 3 was
  recorded; the A/B runs alternate, so the comparison holds. Absolute numbers
  are indicative.

## Agent playthrough

A session through the input actions, with the three enemies and the starter.

- **What the robot does.** It lets them come for 6 s without firing, then
  fights the nearest for 60 s. Each time an enemy's aim locks it steps
  sideways, the other way each time.
- **What the log records.** Every telegraph: the distance, whether the enemy
  was in view or where its marker pointed, and how many weapons it attacked
  with.

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder> --autoplay-session=enemies
[  2.38 s] Gunner telegraphs at 18.2 m, out of view, marked at -83 degrees from ahead, with 2 weapons
[  3.72 s] Walker telegraphs at 8.2 m, out of view, marked at -100 degrees from ahead, with 2 weapons
[  4.73 s] Siege tank telegraphs at 23.2 m, out of view, marked at 113 degrees from ahead, with 1 weapons
[  9.08 s] Walker destroyed (6 shots fired, shortest warning 1.02 s, unannounced 0)
[ 10.75 s] Gunner lost its cannon
[ 12.50 s] Gunner telegraphs at 11.7 m, in view, with 1 weapons
[ 15.08 s] a new Walker came in at (-22, 20)
[ 15.96 s] Gunner destroyed (18 shots fired, shortest warning 0.82 s, unannounced 0)
[ 55.42 s] Walker destroyed (24 shots fired, shortest warning 1.02 s, unannounced 0)
[ 66.37 s] fight over after 60 s: player alive, 5 enemies destroyed | Starter | Core 37/80 | Weapons 0 | Mobility 100% | Modules: 1 intact, 2 working, 2 damaged | enemies: Gunner 5 modules at 14 m, Walker 10 modules at 10 m, Siege tank 9 modules at 21 m
[ 66.38 s] gunner: 11 attacks, 39 shots, 6 hits
[ 66.39 s] walker: 7 attacks, 36 shots, 9 hits
[ 66.41 s] siege_tank: 12 attacks, 12 shots, 3 hits
[  0.37 s] after restart: player complete | enemies: Gunner 7 modules at 19 m, Walker 10 modules at 27 m, Siege tank 9 modules at 27 m
[  0.50 s] autoplay finished
```

Lines are shortened and most are left out. The run exits with code 0.

- **The first attacks** came from out of view, each marked on its side.
- **Losing weapons.** After losing a cannon, the gunner attacked with one.
  The walker was destroyed once in the middle of its telegraph, before its
  shots.
- **No unannounced shots.** Each destroyed enemy reported `unannounced 0`.
  Its shortest warning from telegraph to shot was its type's full telegraph
  plus one tick.
- **The end of the fight.** The starter, dodging, took 18 hits out of 87
  shots. It ended with its core at 37 of 80 and both cannons lost.

The run before the two rules were added is the measurement behind them:

- the dummy's fire damaged the player's cannon and armour in the first
  1.2 s, before any enemy attacked;
- all three enemies attacked together;
- the starter was destroyed 11.6 s in, 5 s into its fight, having destroyed
  none.

## Owner play test

Pending. The owner fights the three enemies in the arena, and judges:

- whether each one is recognizable by its attack;
- whether the telegraphs give time to react;
- whether one attacker at a time is the right pace, and the arrows readable.

The enemy types, their numbers and the two rules above are the agent's, for
the owner's review (decision log).

## Known limits, accepted for stage 4

- An enemy does not look for cover, flank on purpose or use the house. It
  steers round obstacles only by trying a few directions ahead of it.
- Enemies aim at the player's core with a perfect lead until the lock. A
  player who moves the same way through the lock is hit; dodging means
  changing course after it.
- The walker's fan is horizontal, so its pitch narrows how wide the fan looks
  from above.
- An enemy that lost its locomotion stands and turns no more, but it keeps
  attacking within its weapons' arcs.
- The enemies are not part of a run yet: they come back forever, and there
  are no waves, salvage or win (stages 5 and 6).
- The threat marker shows direction, not distance.
