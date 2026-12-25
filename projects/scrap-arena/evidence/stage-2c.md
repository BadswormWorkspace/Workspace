# Stage 2c evidence: a robot and a tank

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K, NVIDIA GeForce
RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan Forward+, Jolt
Physics, physics interpolation on. Base revision: `e0229fe` plus the stage 2c
changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

Stage 2c was added when the owner asked for a robot and a tank and accepted four
proposals (specification, decision log of 2026-12-25): both are designs the
player can drive, chosen with keys 1, 2 and 3; the tank steers like a tank; the
turret and the robot's waist are one new module type, the rotating joint; ranged
weapons only for now.

## What was built

- **Rotating joint.** A new kind of module (`ModuleType.Kind.JOINT`) with a turn
  rate and a yaw limit. A design entry can name a `mount`, the cell of a joint
  on the hull; that module then turns with the joint. Every tick the player's
  robot turns its joints towards the crosshair, a step at a time, at the
  joint's rate (half while damaged) and within its limit. A point outside the
  limit sends the joint to the nearer limit; it keeps to its side unless the
  other limit is clearly nearer, so a point straight behind does not make it
  swing. A module on a joint links only to its joint and to other modules on
  that joint (`RobotGraph`), so destroying the joint drops everything it carries
  as one piece, even modules that touched the hull in the design pose.
- **Turned cubes stay true.** Each cube's mesh and collider are placed with its
  module's pose, so shots hit, and debris falls from, the cube where the joint
  has turned it. A shot finds its cube by looking the point up in the hull's
  frame and in each joint's frame. A weapon on a joint fires from its turned
  muzzle, and its firing arc turns with it, so the heavy cannon holds fire until
  the turret faces the target.
- **Locomotion sets the handling.** Locomotion types now carry a top speed, an
  acceleration, a hull turn rate and a handling: free (legs) or tracks. The
  strongest locomotion module on the robot sets them, and they stay when the
  last one is lost. On tracks, W and S drive along the hull, and A and D turn it
  on the spot at 60 degrees a second, scaled by mobility. On legs with a joint,
  the robot faces where it walks, walks backwards when that is nearer the view,
  and turns to the view only when standing still with the crosshair beyond the
  joint's reach.
- **New module types**, in `data/modules/`:

  | Type | Kind | Cubes | Health per cube | Function |
  |---|---|---|---|---|
  | track | locomotion | 10, a 5 by 2 band | 45 | thrust 300, tracks, top speed 7 m/s, acceleration 12 |
  | hull | structure | 15, a 3 by 5 slab | 50 | |
  | turret_ring | joint | 1 | 90 | 90 degrees a second, no limit |
  | waist | joint | 1 | 80 | 160 degrees a second, 120 degrees each way |
  | heavy_cannon | weapon | 3 in a row | 30 | 45 damage, a shell every 1.5 s at 90 m/s, 16 degree arc, pitch -10 to 20 |
  | strider_leg | locomotion | 4, a foot and a shin | 40 | thrust 110 |
  | torso | structure | 6, a 3 by 2 slab | 45 | |
  | head | structure | 1 | 30 | |

- **Two designs**, in `data/robots/`. The tank (`tank.tres`): tracks on each
  side of the hull, frames on the deck, the core behind the turret ring, and on
  the ring the heavy cannon, two armour plates and a roof frame. The robot
  (`strider.tres`): two legs, the core at the hips with two frames behind it,
  the waist on top, and on the waist the torso, a cannon on each arm and a head.
- **Choosing a design.** Keys 1, 2 and 3 restart the arena with the starter,
  the robot or the tank; the choice survives the restart. The HUD line now
  starts with the design's name. The camera's pivot rises to the top of a
  taller robot.
- **The dummy aims at the core** (changed after the owner's play test, see
  below). It shoots at the centre of a robot's core cube, ahead of it when the
  robot moves, so the modules in front of the core take the hits until they are
  gone. Each cannon fires every 0.5 s instead of every 1 s.
- **Losing stops the game** (also after the owner's play test). When the
  player's core is destroyed, the dummy stops firing, a message in the middle of
  the screen says the robot is destroyed and how to restart, the mouse is
  released, and 2 s later, once the pieces have fallen, the game stops. R and
  keys 1, 2 and 3 still work while it is stopped.
- `scripts/dev_run_options.gd`: `--design=<1|2|3>`, a `joint` capture scenario,
  and `--autoplay-session=vehicles`, which runs `scripts/autoplay_vehicles.gd`.
- `tests/test_stage2c.gd`: the new checks. `tests/test_stage2.gd` now checks
  that the catalog holds the stage 2 types, not that it holds only them.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage2c.gd
PASS  the catalog loads the new module types from data (missing [])
PASS  Strider builds all 10 modules around a core, with 4 mounted on its waist
PASS  Tank builds all 13 modules around a core, with 4 mounted on its turret_ring
PASS  the turret turns at 90 degrees a second and stops on the target (-45.0 after 0.5 s, -90.0 after 2 s)
PASS  the waist stops at its 120 degree limit for a point behind, then turns back to one in reach (120.0, then 30.0)
PASS  the heavy cannon holds fire until the turret faces the target (0 shots, then 1)
PASS  and fires from where the turret has turned it (muzzle at (2.95, 2.5, 0.0))
PASS  the turret's cubes move with it (muzzle collider at (2.0, 2.5, 0.0))
PASS  a shot hits the cube where the turret has turned it, and only that cube (23.0 of 30.0)
PASS  destroying the Tank's joint drops what it carries as one piece (["armor", "armor", "frame", "heavy_cannon"]), the hull stays (8 modules)
PASS  on the tank the turret touches the hull on 6 faces in the design pose, and still comes off
PASS  destroying the Strider's joint drops what it carries as one piece (["cannon", "cannon", "head", "torso"]), the hull stays (5 modules)
PASS  the dummy aims at the core: a starter standing in front of it loses the armour plate first, then its core (11.5 s, 22 of 22 shots hit, first on the armor)
PASS  and leads a robot strafing at full speed: 17 of 20 shots hit, 1 on the core
PASS  D turns the tank right on the spot at 60 degrees a second (-60.0 degrees, moved 0.00 m)
PASS  W drives along the hull, not where the camera looks
PASS  its tracks reach 7 m/s, slower than legs, and take time to get there (2.00 m/s after 1/6 s, 7.00 after 1 s)
PASS  walking right, the strider faces right (-89.8) while its torso stays on the crosshair (-4.1 for -4.6)
PASS  walking back, it walks backwards facing the view (-0.2 degrees) instead of turning round
PASS  keys 1, 2 and 3 are bound to the three designs
PASS  choosing the third design restarts the arena with the tank (Tank | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 13 intact, 0 working, 0 damaged)
PASS  the camera rises to see over taller robots ({ "Starter": 3.0, "Strider": 6.0, "Tank": 4.0 })
PASS  once the player's core is destroyed the dummy stops firing (2 shots in 1 s before, 0 in 2.3 s after)
PASS  a message in the middle of the screen says so (Your robot is destroyed / R to restart, 1 2 3 to choose a robot)
PASS  the pieces fall for 2 s, then the game stops
PASS  R works while the game is stopped: it runs again with a new robot
stage 2c: PASS
```

Exit code 0. The torso's -4.1 degrees is the crosshair point seen from the
waist: the camera sits to one side of the robot, so the crosshair is not
straight ahead of it. The earlier checks still pass, each with exit code 0:
`tests/test_stage2b.gd` (`stage 2b: PASS`), `tests/test_stage2.gd`
(`stage 2: PASS`) and `tests/test_stage1.gd` (`stage 1: PASS`).
`tests/check_physics_engine.gd` still prints the Jolt-only pin joint warning.
Running the main scene, `godot --path game --quit-after 300`, exits with code 0
and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-2c-tank.png --scenario=joint --design=3
capture joint: saved ... (1600x900), spring arm hit length 7.00 of 7.00
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-2c-strider.png --scenario=joint --design=2
capture joint: saved ... (1600x900), spring arm hit length 7.00 of 7.00
```

`<card>` is `workspace/2026-12-25_scrap-arena`. In the `joint` scenario the
robot faces ahead while the camera looks at the dummy off to its right, and the
robot fires twice. `stage-2c-strider-walking.png` is the agent playthrough's
capture after 2 s walking right. Seen in the captures:

- **Tank:** from behind, the tracks on each side of the olive hull, the yellow
  core behind the turret, and the turret with its armour plates and the red
  heavy cannon turned towards the dummy. The HUD reads
  `Tank | Core 80/80 | Weapons 1 | ...`.
- **Robot:** from behind, two legs, the yellow core at the hips, the wide torso
  with its head and a cannon on each arm, turned towards the dummy. The HUD
  reads `Strider | Core 80/80 | Weapons 2 | ...`.
- **Robot walking:** the legs face right, the way it walks, while the torso and
  both arms stay turned towards the dummy.

## Frame time

```text
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=600 --design=1
frame time ms (600 frames): mean 0.756 | p50 0.692 | p95 1.349 | max 2.066
projectile update per physics tick ms (28 ticks): mean 0.258 | p50 0.257 | p95 0.288 | max 0.316
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=600 --design=3
frame time ms (600 frames): mean 0.781 | p50 0.694 | p95 1.473 | max 2.487
projectile update per physics tick ms (28 ticks): mean 0.254 | p50 0.250 | p95 0.285 | max 0.404
```

The tank has the most cubes of the three designs; its frame time is in line
with the starter's and with stage 2b (mean 0.921 ms). The difference is within
the noise of a desktop machine.

## Agent playthrough

A scripted session through the input actions (`scripts/autoplay_vehicles.gd`).
It drives the tank: A to turn, W with the camera turned away, then fire at the
dummy while the turret turns. It presses 2 and walks the robot right and back
while firing at the dummy, then stands in the dummy's fire. Then it presses 1.

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder> --autoplay-session=vehicles --design=3
[  0.01 s] tank: Tank | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 13 intact, 0 working, 0 damaged | dummy 10 modules, 4 weapons
[  1.40 s] 1 s of A: hull turned +59 degrees, moved 0.00 m
[  2.90 s] 1.5 s of W with the camera turned away: moved 8.5 m, 100% of it along the hull, at 7.0 m/s
[  4.47 s] turret -114 degrees from the hull, the hull at 110 degrees from the view
[  4.65 s] dummy cannon at (0, 1, -1) is now damaged (1 of 2 cubes)
[  7.59 s] dummy core at (0, 1, 0) is now destroyed (0 of 1 cubes)
[  7.60 s] dummy modules came off: ["leg at (-1, 0, 0)", "frame at (0, 0, 0)", ... "armor at (0, 2, 0)"]
[  7.62 s] dummy destroyed
[ 10.99 s] 8 s of fire at the dummy: 5 heavy shells | dummy 10 modules, 4 weapons
[ 11.16 s] pressing 2
[  0.00 s] strider: Strider | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 10 intact, 0 working, 0 damaged | dummy 10 modules, 4 weapons
[  2.52 s] 2 s walking right, aiming at the dummy: legs -93 degrees from the view, torso +88 from the legs
[  3.12 s] dummy frame at (-1, 1, 0) is now working (2 of 3 cubes)
[  3.60 s] dummy frame at (-1, 1, 0) is now damaged (1 of 3 cubes)
[  4.56 s] 2 s walking back and firing: 20 shots, legs -0 degrees from the view at 9.0 m/s | dummy 10 modules, 4 weapons
[  4.79 s] dummy core at (0, 1, 0) is now destroyed (0 of 1 cubes)
[  4.82 s] dummy destroyed
[ 14.67 s] 10 s in the dummy's fire: Core destroyed - press R to restart
[ 14.88 s] pressing 1
[  0.46 s] after pressing 1: Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 7 intact, 0 working, 0 damaged
[  0.62 s] autoplay finished
```

This is the run after the dummy's change; the run before it differs only in
the last step with the strider. Lines are shortened and capture lines left
out. Exit code 0. Each `pressing` line restarts the arena, so the clock starts
again. Seen in the run and its captures:

- The tank turned on the spot and drove only along its hull, wherever the
  camera looked.
- With the hull turned 110 degrees away from the view, the turret turned 114
  degrees to bring the heavy cannon onto the dummy.
- The robot walked right with its legs facing the walk and its torso turned 88
  degrees back to the crosshair, then walked backwards facing the view at full
  speed.
- Standing in the new dummy's fire, the robot lost its core within 10 s.
  Before the dummy's change it lost no module in those 10 s.

Observation for later stages, not a defect of stage 2c: the heavy cannon
destroyed the dummy's core in about 3 s from its first hit. Enemy design and
weapon balance in stage 4 should take that into account.

## Owner play test

First feedback (2026-12-25): the dummy "fires and does damage, but seems to
miss the core", so it never destroys the player's robot. It aimed at the middle
of the robot, with no lead, once a second.

The owner accepted the proposed fix: the dummy aims at the core, leads moving
targets and fires twice as often, so a robot standing still falls in about ten
seconds. Measured with a temporary script before and after the change: each
design stands 12 m in front of the dummy, or strafes back and forth across 12 m
at full speed, for at most 20 s.

| Design | Before: standing | Before: strafing | After: standing | After: strafing |
|---|---|---|---|---|
| Starter | 20 of 20 hit, 6 on the core, alive | 17 of 20 hit, 0 on the core, alive | core destroyed after 11.5 s | 34 of 38 hit, core destroyed after 19.8 s |
| Strider | 20 of 20 hit, 8 on the core, alive | 12 of 20 hit, 0 on the core, alive | core destroyed after 6.3 s | 18 of 18 hit, core destroyed after 9.4 s |
| Tank | 20 of 20 hit, 0 on the core, alive | 20 of 20 hit, 0 on the core, alive | core destroyed after 13.0 s | 39 of 39 hit, 0 on the core, alive |

The strider falls first: only one frame cube stands between the dummy and its
core. Most misses against the strafing starter come when it reverses, as the
lead assumes it keeps its speed. The script drove the tank sideways, which the
player's tank cannot do; its lead missed the core at every change of direction.

The same script found that the tank's heavy cannon (pitch -10 to 20 degrees)
cannot fire at the dummy from closer than about 8 m, nor the strider's arm
cannons (-30 to 45 degrees, mounted 4.5 m up) from closer than about 6 m. The
owner did not report that; it stays as it is until the owner decides.

Second feedback (2026-12-25), once the dummy could destroy the player's robot:
"the game does not stop". Only the status line changed: the dummy kept firing
at the spot where the robot had been, 19 shots in the 10 s after the loss
(measured with a temporary script), and everything went on. The fix is the
loss behaviour described under "What was built".

The rest of the play test is pending.

## Known limits, accepted for stage 2c

- Joints turn only in yaw. Weapons on a joint still use their own pitch limits,
  so the heavy cannon covers -10 to 20 degrees up and down.
- A joint cannot carry another joint, and the core belongs on the hull; the
  builder warns about either.
- The robot's legs and the tank's tracks do not animate. The robot glides, as
  the starter does.
- Wheels and melee weapons stay outside M1 unless the owner moves them in.
