# M2 stage 2 evidence: the vehicle, driven like a car

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Blender 5.3.1 for the model.
Source revision: `cb39c5e` plus the changes of this stage; the commit that adds
this file is the build the results below describe.

Commands run from `projects/scrap-arena/game/` (the captures from
`projects/scrap-arena/`, as `game`), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `blender` for Blender 5.3's
`blender.exe`, `<card>` for `workspace/2026-12-25_scrap-arena` and `<scratch>`
for a scratch folder outside the repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not driven the vehicle yet.

## What the stage adds

### The vehicle

`data/robots/vehicle.tres`, chosen with key 4: a heavy armoured four-wheeler.
Its cubes make it 6.5 m long with its ram, 3 m wide and 3.5 m tall to the top
of its gun; its model reaches 7.05 m, 3.32 m and 3.58 m (see Findings). It is
built from six new module types and the generic core. Their numbers copy the
tank's, type for type.

| Module | Kind | Cubes | Cube health, mass | Copied from | Triangles |
|---|---|---|---|---|---|
| `vehicle_chassis` | structure | 160 | 6.25, 1.125 | the hull | 40,228 |
| `vehicle_cabin` | structure | 48 | 7.5, 1.25 | the turret | 9,514 |
| `vehicle_ram` | structure, `ram = true`, shields its neighbours | 12 | 8.75, 1.75 | the glacis | 5,160 |
| `wheel` (four of them) | locomotion, handling `CAR`, `wheel_radius` 0.75 | 5 each | 5.625, 0.875 | a track | 7,968 each |
| `vehicle_turret` | joint (the roof ring) | 16 | 11.25, 1.5 | the turret ring | 4,856 |
| `vehicle_gun` | weapon, on the ring | 12 | 3.125, 0.625 | `cannon.tres`, weapon numbers too | 4,458 |
| `core` | core, under the cabin | 8 | 10, 1.25 | - | none (no model) |

Drawn whole, the vehicle is 96,088 triangles by Blender's count and 96,184 by
the index count of the meshes Godot imported (`test_m2_stage2.gd`), against
51,832 for the tank. Its mass is 320; four wheels give 360 thrust (90 each),
so mobility is 1.0 with four and 0.86 with three (a lost wheel takes its own
mass with it). Its top speed is 14 m/s and
its acceleration 7 m/s², against the tank's 7 and 12: faster, with more
momentum.

### The model

`art/vehicle/build_vehicle.py`, on the pattern of `art/tank/build_tank.py`,
builds every part from code with live bevels in the tank's materials plus
glass, white markings and lamp lenses, saves `art/vehicle/vehicle.blend`, finds
each module's cubes from its volume proxy (45% fill, 60% for the wheel so its
corner cells stay free for the arches), cuts the parts into one piece per cube,
and writes one `.glb` per module to `data/models/vehicle/` and
`art/vehicle/vehicle_layout.json`. With `-- --preview=<folder>` it renders the
uncut model from four sides instead and stops. What it models:

- **Silhouette:** a long bonnet over the front axle, the cabin between the
  arches, an armoured box over the rear axle. Four wheel arches cut from the
  side skins with flared, bolted lips.
- **Wheels:** off-road tyres with two staggered rows of lugs and shoulder
  lugs, a dished rim with ribs, a beadlock ring with bolts, a hub with lug nuts
  and an orange cap (so a turn of the wheel shows), and on the inside a brake
  disc and the carrier disc the suspension arms reach into.
- **Suspension:** double wishbones, orange coil springs over dampers and their
  brackets, for each wheel, on the frame.
- **Cabin:** doors with panel gaps, hinges and handles, a glasshouse with
  framed windows, a roof with plates, mirrors, amber beacons, an antenna, and a
  roll cage outside the glass.
- **Front:** a sloped ram with gussets, teeth, a push bar and orange and dark
  hazard stripes; a grille, headlights, indicators, a tube hoop over the bonnet
  with two lamps, a scoop and louvres.
- **Rear:** tail and reverse lights, a step bumper, a tow hitch, a rack of
  jerry cans, lockers on the box sides, twin exhaust stacks.
- **Markings:** the number 07 on the box and the doors and an orange stripe
  along the sides, all as geometry; mounting-point markers (dark plates with an
  orange ring, a white cross and four bolts) on the bonnet, the box top, the
  sides and the back. No rust and no grime: grime is stage 3's.
- **Roof turret:** a square base plate with corner gussets and stripes under a
  drum with stiffeners, vision blocks, an orange band and a bearing race. The
  gun on it: a turntable, a shield, a receiver with an ammunition box, and twin
  barrels with jackets and muzzle brakes.

### Car handling

- **`CarHandling`** (`scripts/robots/car_handling.gd`), pure state that a check
  drives without a scene. The front wheels steer up to 34 degrees at a
  standstill and 9 at top speed, turning at 120 degrees a second. It turns
  along the arc they set, `speed * tan(steer) / wheelbase`, so it cannot turn
  on the spot; that is a 5.2 m radius at full lock and about 22 m at top speed.
  Its velocity keeps its direction while the body turns, so it slides out of a
  turn; the tyres take out the slide at `exp(-6 t)`. S brakes at 22 m/s², then
  backs it up at up to 40% of top speed. With the throttle off it rolls on,
  slowing at 2.5 m/s². With nothing to drive it (top speed 0: no turning
  wheels left) it scrapes to a stop at the braking rate.
- **`WheelMotion`** (`scripts/robots/wheel_motion.gd`) moves each wheel's mesh
  each physics step. It spins the wheel by its speed over its radius and steers
  the wheels ahead of the centre of mass. It sets the suspension from a ray
  down from each hub, within 0.15 m up or down. The load moves the wheels too:
  the outer wheels rise in a turn and the rear ones as it speeds up.
- **`ModuleView.motion`**: `place()` draws the mesh at `pose * motion`, and
  the colliders stay at the pose. **`RobotModule.spin`** and **`steer`** hold
  each wheel's state and stay 0 for anything else.
- **`RobotBody.move_with`** sets the horizontal velocity, falls while off the
  floor and slides; `drive()` now calls it, with the same behaviour as before.
  **`RobotBody.get_acceleration()`** is new.
- **`PlayerRobot._drive_car`** for handling `CAR`: W is throttle, S brake and
  reverse, A and D steer. After the slide it takes its speeds back from the
  body's velocity, so a wall or a push changes how it moves on.
- **Key 4** (`InputActions.CHOOSE_DESIGN`, `Arena.PLAYER_DESIGNS`, the hint
  line and `--design=4`).
- **Dev run options:** `--scenario=vehicle-standing`, `vehicle-cornering` and
  `vehicle-drive`, for the captures and the clip below.

## Agent checks

**RED.** The new test written first, before any of the code:

```text
> godot --headless --path . -s res://tests/test_m2_stage2.gd
SCRIPT ERROR: Parse Error: Could not find type "CarHandling" in the current scope.
SCRIPT ERROR: Parse Error: Cannot find member "CAR" in base "ModuleType.Handling".
SCRIPT ERROR: Parse Error: Identifier "WheelMotion" not declared in the current scope.
SCRIPT ERROR: Parse Error: Cannot get index "3" from "["res://data/robots/player_starter.tres", "res://data/robots/strider.tres", "res://data/robots/tank.tres"]".
   ... (the same for every use of these)
ERROR: Failed to load script "res://tests/test_m2_stage2.gd" with error "Parse error".
exit code 1
```

**The checks can fail.** The first run after the implementation printed
`m2 stage 2: FAIL (3 failed)` and a warning:

- `FAIL with all four wheels destroyed its mobility is 0 and it no longer moves
  (2.15 m)`: with no wheels it still rolled on at the coasting rate. It now
  scrapes to a stop.
- `WARNING: WorkshopRobot: module 'vehicle_gun' at (-1, 6, -5) has no joint at
  (-2, 5, -2) to mount on`: the workshop names a joint by the cell it is
  placed by, and the round ring did not fill that corner cell, so a rebuilt
  vehicle lost its gun. The ring now has a square base plate that fills its
  square of cells (see Findings).
- `FAIL rebuilt in the workshop ... (3.6 m in 1 s, wheel levels [1, 1, 1, 1])`
  and `FAIL rebuilt with no wheels ... (0.90 m)`: the check pointed the
  workshop at a wheel's placing cell, an empty corner of its cross of cubes,
  so the upgrade and the scrapping missed the wheel. It now points at a cell
  the wheel fills.

**GREEN.** Exit code 0, no error or warning:

```text
> godot --headless --path . -s res://tests/test_m2_stage2.gd
PASS  the vehicle's design loads
PASS  it builds all 10 modules around a core, steers like a car and has four wheels (4)
PASS  it has a chassis, a cabin, a ram, wheels and a gun on a roof turret (missing [])
PASS  its ram leads at the front and is marked as a ram, at full mobility (1.00)
PASS  every cube of the vehicle's modules has its piece of the model, and every piece its cube (wrong: [])
PASS  the vehicle is drawn with more triangles than the tank, within a game's budget (96184, the tank 51832, budget 120000)
PASS  while the vehicle turns 90 degrees, its turret keeps the gun on a fixed point (off by 0.00 degrees at worst, turret at -90.0)
PASS  a gun fixed to the hull fires ahead, not once the vehicle turns 90 degrees away, and again when it turns back ([1, 0, 1])
PASS  from a standstill, a second of full steer without throttle turns it 0.00 degrees, not on the spot
PASS  at 70% of top speed, a second of full steer turns it 44.7 degrees
PASS  it slides out of the turn (1.28 m/s sideways), and the slide fades a second after straightening (0.00 m/s)
PASS  two seconds of reverse with full steer turn it -67.5 degrees
PASS  a 10-damage shot at the chassis side takes 1 of its 160 cubes, as for the tank
PASS  a wheel over a 0.1 m step rises 0.100 m, over a 0.4 m one 0.150 m (its travel), the others 0.000 m at most
PASS  two seconds of W drive it 14.1 m forward, its rear wheels spinning
PASS  A steers its front wheels left (9.3, 9.3 degrees) and not the rear ones (0.0, 0.0), and it turns left (9.0 degrees)
PASS  each wheel's mesh is drawn turned by its motion, its colliders left where they were
PASS  with its front left wheel destroyed, it still drives (3.6 m in 1 s) and steers on the other (27.1 degrees)
PASS  with all four wheels destroyed its mobility is 0 and it no longer moves (0.00 m)
PASS  key 4 is bound to the fourth design, the vehicle
PASS  choosing the fourth design starts a run with the vehicle (Vehicle | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 10 intact, 0 working, 0 damaged)
PASS  the design the workshop takes from it keeps its 10 modules
PASS  rebuilt in the workshop (a wheel upgraded, the gun off, a cannon on turned left) it still drives as a car (3.6 m in 1 s, wheel levels [2, 1, 1, 1])
PASS  rebuilt with no wheels, it falls back to the existing rule: mobility 0, and it stays put (0.00 m)
m2 stage 2: PASS
```

The reverse turn is negative: backing up with the wheels steered left swings
the nose right, as a car does. The check takes its size.

**Every earlier suite, exit code 0 each, no error or warning:**

- `tests/test_stage1.gd` (10 checks, `stage 1: PASS`)
- `tests/test_stage2.gd` (26, `stage 2: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`), with two expectations
  changed, as below
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage3.gd` (19, `stage 3: PASS`)
- `tests/test_stage4.gd` (31, `stage 4: PASS`)
- `tests/test_stage5.gd` (47, `stage 5: PASS`)
- `tests/test_stage6.gd` (29, `stage 6: PASS`)
- `tests/test_m2_stage1.gd` (22, `m2 stage 1: PASS`)

`test_stage2c.gd` checked that the design keys are exactly 1, 2 and 3, and the
camera height for each design in `PLAYER_DESIGNS`. Adding key 4 and the vehicle
to that list, as this stage asks, breaks both by construction; run unchanged,
they failed (`FAIL keys 1, 2 and 3 are bound to the three designs` and `FAIL
the camera rises to see over taller robots ({ "Starter": 3.0, "Strider": 6.0,
"Tank": 3.0, "Vehicle": 3.5 })`). They now expect keys 1 to 4 and the vehicle's
height, 3.5. Nothing else in the earlier suites changed.

`tests/check_physics_engine.gd` prints only the Jolt pin joint warning, as in
stage 7. Three headless boots each exit with code 0 and print nothing but the
engine banner: `godot --headless --path . --quit-after 1800` (the district),
the same with `res://scenes/arena.tscn` (M1), and the district with
`-- --design=4` (the vehicle).

## Building the model

```text
> blender -b --factory-startup -P ../art/vehicle/build_vehicle.py
vehicle_turret: 16 cubes
vehicle_gun: 12 cubes
wheel: 5 cubes
vehicle_ram: 12 cubes
vehicle_cabin: 48 cubes
vehicle_chassis: 160 cubes
vehicle_turret: 16 pieces for 16 cubes, 4856 triangles, 0 stray bits dropped
vehicle_gun: 12 pieces for 12 cubes, 4458 triangles, 0 stray bits dropped
wheel: 5 pieces for 5 cubes, 7968 triangles, 0 stray bits dropped
vehicle_ram: 12 pieces for 12 cubes, 5160 triangles, 0 stray bits dropped
vehicle_cabin: 48 pieces for 48 cubes, 9514 triangles, 0 stray bits dropped
vehicle_chassis: 160 pieces for 160 cubes, 40228 triangles, 0 stray bits dropped
vehicle: 96088 triangles drawn, the wheel counted four times
> godot --headless --path . --editor --quit
> godot --headless --path . -s res://tools/apply_model_layout.gd -- ../art/vehicle/vehicle_layout.json res://data/robots/vehicle.tres
res://data/robots/vehicle.tres: 10 modules
```

Each exits with code 0 and prints no error. A second run of the build gave the
same layout and byte-identical `.glb` files.

## In the real game

**Frame time.** The projectile bench, 500 projectiles and 1200 frames, run in
turn with the tank and with the vehicle as the player's robot
(`godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=1200 --design=3`
or `--design=4`):

| Run | Tank (design 3) | Vehicle (design 4) |
|---|---|---|
| 1 | mean 1.243 ms, p95 2.193 | mean 1.528 ms, p95 2.711 |
| 2 | mean 1.500 ms, p95 2.784 | mean 1.246 ms, p95 2.354 |

The two overlap; on this machine the vehicle's extra triangles do not show in
frame time. Single runs on a machine in ordinary use, not a comparison.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/m2-stage-2-standing.png --design=4 --scenario=vehicle-standing
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/m2-stage-2-cornering.png --design=4 --scenario=vehicle-cornering
> godot --path game --resolution 1280x720 --write-movie <scratch>/drive.avi --fixed-fps 30 -- --capture=<scratch>/drive-end.png --design=4 --scenario=vehicle-drive
> ffmpeg -i <scratch>/drive.avi -an -c:v libx264 -pix_fmt yuv420p -crf 26 -preset slow -movflags +faststart <card>/captures/m2-stage-2-cornering.mp4
```

Each run exits with code 0 and prints no error. Seen in the captures:

- **`m2-stage-2-standing.png`:** the vehicle standing in the yard, seen from
  its front left, with the buildings, containers, barriers and light poles
  behind. The ram with its hazard stripes and teeth leads, the hoop and its
  two lamps over the bonnet, the cabin's glass inside the black roll cage, the
  roof turret with its twin barrels forward, the 07 and the mounting markers
  on the side, and the off-road wheels deep in their arches. The HUD reads
  `Vehicle | Core 80/80 | Weapons 1 | Mobility 100%`.
- **`m2-stage-2-cornering.png`:** the vehicle rolling through a left turn at
  the edge of the yard, seen from its front left. The front left wheel is
  turned left against the body, while the rear wheel stays square to it.
- **`m2-stage-2-cornering.mp4`:** 5.5 s, 30 frames a second, 1152 x 648 (the
  movie writer kept Godot's default window size, not the size asked for). The
  vehicle starts at the spawn and drives north into the yard, seen from its
  rear left by a camera that turns after it. It turns left, then right, so the
  body swings across the view and the turns show against the floor grid, then
  brakes to a stop.

The agent also looked at the uncut model rendered from four sides with
`--preview`, outside the repository, while building it.

## Findings

- **A joint must fill the cell it is placed by.** `DesignRules.entry_of` names
  a module's joint by the joint's `origin`, the cell the design places it by,
  and `modules_of` and `RobotBody.build` find the joint from that cell. A round
  ring whose corner cell is empty loses its gun when the workshop rebuilds the
  robot. The tank's ring happened to fill its origin cell. The vehicle's ring
  now fills its whole square, with a base plate in the corners; the rule is not
  written down anywhere, and the M1 code was left as it is.
- **The suspension arms do not pivot.** Each module is one mesh with one
  transform, so the arms, springs and dampers are part of the chassis and stay
  still. The wheel, its brake disc and the carrier disc the arms reach into
  move against them, up and down within 0.15 m and when steering. On flat
  ground the travel is a few centimetres from the load, so the joint between
  the arm ends and the carrier stays hidden behind the tyre, but over a step it
  can open up to the full travel.
- **Only the meshes move.** A wheel's colliders stay as built, so the vehicle
  stands on the boxes of its wheels' lowest cubes and is hit where the wheels
  were built, whatever their steer or travel.
- **Some of the model reaches past its cubes.** Measured from the imported
  meshes: the ram's teeth and push bar 0.35 m ahead of its cubes, the rear step
  and hitch 0.2 m behind, the arch lips and mirrors up to 0.16 m out to each
  side, and the gun's top 0.08 m above. Shots and walls meet the cubes, so they
  pass through those parts. Stage 6 should strike with the ram's cubes, not
  its teeth.

## Open after this stage

- **Not driven by the owner.** The handling numbers (steering lock, grip,
  braking, top speed and acceleration) and the look are the agent's.
- **The cel-shaded look** is stage 3's: the bands of light, the outlines and
  the vehicle's dirt low down. The owner chose it while this stage was being
  built, after the model's detail was settled, so the vehicle still has flat
  colours under the M1 sky, like everything else in the district. Whether its
  small parts (bolts, louvres, lugs) read well or crowd under the outline
  pass is for stage 3 to look at.
- **The ram** is marked (`ram = true`) and does nothing yet; ramming is
  stage 6's.
- **Enemies** do not drive cars; a vehicle is the player's only.
