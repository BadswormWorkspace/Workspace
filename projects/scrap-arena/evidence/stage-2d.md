# Stage 2d evidence: smaller cubes and a detailed tank

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K, NVIDIA GeForce
RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan Forward+, Jolt
Physics, physics interpolation on. Blender 5.3.1 for the model. Base revision:
`dc8690a` plus the stage 2d changes in `game/` and `art/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe` and `blender` for `blender.exe`.

Stage 2d was added when the owner asked to try a detailed model built in
Blender, with a smaller base cube, and accepted the agent's proposals
(specification, decision log of 2026-12-25): 0.5 m cubes, so every 1 m cube
becomes eight; leftover damage carries on; the existing robots converted with
the same shapes; a tank of nine modules modelled by script in a clean
industrial style, cut along the cubes so that a destroyed cube's piece flies
off.

## What was built

- **0.5 m cubes.** `RobotModule.CELL_SIZE` is 0.5. Cells are counted from a
  corner: a robot's origin sits on the floor where four cells meet. Every
  module type was converted from 1 m cubes to eight 0.5 m cubes in the same
  place, with health and mass per cube divided by eight, so a module keeps its
  total health and mass. The starter, the dummy and the humanoid robot keep
  their shapes. The earlier tests count in metres through
  `tests/metre_grid.gd`, so their checks did not change meaning.
- **Leftover damage digs a hole.** A shot damages the cube it enters. Once that
  cube is destroyed, what is left of the damage goes to the standing cubes
  nearest the hit, one after another until it runs out. Distance along the shot
  counts half, so the hole is about twice as deep as wide; nothing behind the
  surface is reached, nor anything further than 1.5 m so measured. The hole can
  cross into the module behind. This differs from the first accepted proposal,
  which carried the damage along the shot's line. With that rule, leftover
  damage was lost whenever the line left the robot, and repeated shots along
  one line dug a tunnel one cube wide that later shots passed through (seen in
  the dummy's aim check, 6 of 38 hits, until its aim point moved off the cube
  seams). The owner accepted the change.
- **Fragments.** A destroyed cube flies off as a small rigid body
  (`scripts/robots/cube_fragment.gd`) drawn with its piece of the model, or as a
  box in its colour. It collides only with the world, shrinks over its last
  0.6 s and is gone after 4 s; at most 160 are alive, the oldest going first.
- **One mesh per module.** With eight times the cubes, one mesh and one collider
  per cube cost too much: the converted tank took 10.1 ms a frame on average,
  with 2482 draw calls, and `move_and_slide` handled 504 shapes. Each module is
  now one mesh (`scripts/robots/module_view.gd`, drawn by
  `shaders/module.gdshader`): every vertex knows its cube, and a small texture
  holds each cube's colour and whether it still stands, so losing a cube is a
  texture update. Colliders are a cover of the standing cubes with as few boxes
  as a greedy pass finds, rebuilt when a cube goes. After the change the
  converted tank took 0.78 ms a frame (p95 1.47), with 13 shapes.
- **Status line.** The core's health is the sum over its cubes, for example
  `Core 80/80`.
- **The detailed tank**, built by `art/tank/build_tank.py`. In one Blender run
  (26 s) the script:
  - builds every part from code, with live bevels, in seven materials: light
    grey paint, darker grey panels, steel, track, rubber, orange accents and
    glass; and saves the editable scene to `art/tank/tank.blend`;
  - gives each module a volume proxy, a few simple closed shapes, and makes its
    cubes the cells the proxy fills by at least 45% (50% for the turret ring);
    a cell goes to the first module that claims it, with the core's cells kept
    free;
  - cuts each module's parts into one piece per cube with an exact boolean
    intersection, the cut faces in a dark eighth material, and exports
    the pieces, named after their cell, to `game/data/models/tank/<type>.glb`;
  - writes `art/tank/tank_layout.json`, the cubes of each type and the place of
    each module.

  `godot --headless --path game -s res://tools/apply_model_layout.gd -- ../art/tank/tank_layout.json res://data/robots/tank.tres`
  then sets the cubes, the model and the muzzle of each type and writes the
  design. The plan estimated about 450 cubes; the model gives 348:

  | Module | Type | Cubes | Pieces | Triangles | Health per cube |
  |---|---|---|---|---|---|
  | Left and right track | track | 48 each | 48 | 15502 | 5.625 |
  | Hull | hull | 112 | 112 | 7570 | 6.25 |
  | Core, inside the hull | core | 8 | none, drawn as boxes | | 10 |
  | Front glacis and fenders | glacis (new) | 16 | 16 | 1460 | 8.75 |
  | Engine deck and rear plate | engine_deck (new) | 26 | 26 | 3252 | 5 |
  | Turret ring | turret_ring | 12 | 12 | 1744 | 11.25 |
  | Turret | turret (new) | 66 | 66 | 4562 | 7.5 |
  | Heavy cannon | heavy_cannon | 12 | 12 | 2144 | 3.75 |

  The turret and the heavy cannon ride on the ring. The cannon fires from its
  front cube, offset to the barrel's axis. Modules with a model draw their
  pieces instead of boxes; a cube with no piece would draw nothing and leave no
  fragment, though every tank cube has one.
- `tools/capture_design.gd` renders one design on its own, whole, after a
  volley of shots, or with its joint destroyed, to review a model in the game's
  renderer.
- `tests/test_stage2d.gd`: the new checks. `tests/test_stage2c.gd` follows the
  new tank: two riders on the ring, the muzzle where the turret turns it, and
  the camera pivot at 3 m.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage2d.gd
PASS  Starter keeps its shape: 144 cubes in whole 1 m blocks, [P: (-1.5, 0.0, -1.5), S: (3.0, 3.0, 3.0)]
PASS  Strider keeps its shape: 216 cubes in whole 1 m blocks, [P: (-2.5, 0.0, -1.5), S: (5.0, 6.0, 2.0)]
PASS  Target dummy keeps its shape: 200 cubes in whole 1 m blocks, [P: (-3.5, 0.0, -2.5), S: (6.0, 4.0, 5.0)]
PASS  the dummy's armour plate falls after about as many 10-damage shots as before (23, 21 with 1 m cubes)
PASS  a shot weaker than the cube it hits only dents that cube
PASS  a 45-damage shot spends all of it and destroys 7 cubes, starting with the dented one (armour cubes 8.75)
PASS  and digs a hole deeper than wide along the shot (3 cubes deep, 2 wide)
PASS  a destroyed cube flies off as a fragment of its own
PASS  and disappears after 4 s
PASS  Target dummy: one mesh per module (10) and 10 box colliders for 200 cubes
PASS  Tank: one mesh per module (9) and 22 box colliders for 348 cubes
PASS  every cube of the tank's modules has its piece of the model, and every piece its cube (wrong: [])
PASS  the tank is 9 modules and 348 cubes, its core covered on every side but the bottom, at full mobility
stage 2d: PASS
```

Exit code 0. The expected sizes are those of the 1 m designs of stage 2c. The
armour is destroyed below 30% of its cubes: 3 of its 4 cubes at 70 each with
1 m cubes, 21 shots; 23 of its 32 at 8.75 each now, at least 21 shots. The
45-damage shot also destroyed two cubes of the cannon below the armour.

The earlier checks pass with exit code 0: `tests/test_stage2c.gd` (26 checks,
`stage 2c: PASS`), `tests/test_stage2b.gd` (16, `stage 2b: PASS`),
`tests/test_stage2.gd` (26, `stage 2: PASS`) and `tests/test_stage1.gd` (10,
`stage 1: PASS`). `tests/check_physics_engine.gd` still prints the Jolt-only pin
joint warning. Running the main scene, `godot --path game --quit-after 300`,
exits with code 0 and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -s res://tools/capture_design.gd -- res://data/robots/tank.tres <card>/captures/stage-2d-tank.png
> godot --path game --resolution 1600x900 -s res://tools/capture_design.gd -- res://data/robots/tank.tres <card>/captures/stage-2d-tank-rear.png --yaw=180
> godot --path game --resolution 1600x900 -s res://tools/capture_design.gd -- res://data/robots/tank.tres <card>/captures/stage-2d-tank-hit.png --shots=6 --wait=100
> godot --path game --resolution 1600x900 -s res://tools/capture_design.gd -- res://data/robots/tank.tres <card>/captures/stage-2d-tank-drop.png --drop-joint --wait=90
```

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-2d-dummy.png --scenario=dummy
capture dummy: saved ... (1600x900), spring arm hit length 7.00 of 7.00
```

`<card>` is `workspace/2026-12-25_scrap-arena`. Each `capture_design.gd` run
prints `<path>: saved`. `stage-2d-tank-in-game.png` is the agent playthrough's
capture with the turret turned. Seen in the captures:

- **Tank, front left:** light grey hull and turret with orange stripes, the
  sloped glacis with tow hooks, the long barrel with its fume extractor and
  muzzle brake, the driver's hatch and periscopes, storage bins on the
  fenders, five road wheels behind the side skirt, the cupola, the antenna and
  the smoke dischargers.
- **Tank, rear right:** the engine grille, the rear plate with two exhausts and
  orange lights, the turret's bustle rack.
- **After six 45-damage shots:** holes in the glacis, the hull front and the
  turret's front left, their insides in the dark cut colour; part of the left
  skirt gone, showing the wheels; the heavy cannon shot off, lying on the floor.
- **Turret ring destroyed:** the turret and the cannon dropped onto the deck as
  one piece, tilted forward.
- **Dummy:** the starter in front, the dummy beyond with the top front quarter
  of its armour gone, its front cannon shortened, its left cannon fallen to the
  floor with the frame that held it, and fragments around its feet. The status
  line reads `Starter | Core 80/80 | ...`, the core's health summed over its
  cubes.
- **In the game:** the turret turned to the dummy while the hull points away;
  fragments lie on the floor around it; the status line reads
  `Tank | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 7 intact, 2 working, 0 damaged`.

## Frame time

The machine was not idle for any of the runs: Docker containers of another
project were running, and earlier in the stage the CPU stood at 99 to 100%,
mostly from the antivirus, WSL and other development tools, with runs taking up
to three times as long. Absolute numbers are therefore indicative only. To
compare fairly, stage 2c (`dc8690a`, checked out in a temporary worktree) and
stage 2d were run alternately, three rounds, under the same conditions, with
`--bench=500 --bench-frames=600`. The CPU stood at 10 to 31% before each run
(`Win32_Processor.LoadPercentage`).

| Round | Starter, 2c | Starter, 2d | Tank, 2c (1 m cubes) | Tank, 2d (detailed) |
|---|---|---|---|---|
| 1 | 0.766 ms (p95 1.347) | 0.768 ms (p95 1.421) | 0.898 ms (p95 1.574) | 0.932 ms (p95 2.021) |
| 2 | 0.779 ms (p95 1.414) | 0.811 ms (p95 1.499) | 0.974 ms (p95 1.719) | 0.801 ms (p95 1.426) |
| 3 | 0.726 ms (p95 1.143) | 0.756 ms (p95 1.338) | 0.842 ms (p95 1.735) | 0.778 ms (p95 1.391) |
| Mean | 0.757 ms | 0.778 ms | 0.905 ms | 0.837 ms |

The two stages are within the spread between rounds: the starter about 0.02
ms slower, the detailed tank about 0.07 ms faster than the 1 m tank. The tank's
348 cubes in nine modules draw as nine meshes and collide as 22 boxes, where
the 1 m tank had a mesh and a box per cube. The strider, run on its own,
measured 0.743 ms. Robots need no separate body for moving.

## Agent playthrough

The vehicles session of stage 2c (`scripts/autoplay_vehicles.gd`), now with the
detailed tank:

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder> --autoplay-session=vehicles --design=3
[  0.01 s] tank: Tank | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 9 intact, 0 working, 0 damaged | dummy 10 modules, 4 weapons
[  1.44 s] 1 s of A: hull turned +59 degrees, moved 0.00 m
[  2.94 s] 1.5 s of W with the camera turned away: moved 8.5 m, 100% of it along the hull, at 7.0 m/s
[  4.50 s] dummy cannon at (-1, 2, -3) is now damaged (9 of 16 cubes)
[  4.51 s] turret -114 degrees from the hull, the hull at 110 degrees from the view
[  6.11 s] dummy core at (-1, 2, -1) is now damaged (4 of 8 cubes)
[ 11.08 s] 8 s of fire at the dummy: 5 heavy shells | dummy 10 modules, 4 weapons
[ 11.29 s] pressing 2
[  2.47 s] 2 s walking right, aiming at the dummy: legs -93 degrees from the view, torso +88 from the legs
[  4.50 s] 2 s walking back and firing: 20 shots, legs -0 degrees from the view at 9.0 m/s | dummy 10 modules, 4 weapons
[  4.75 s] dummy destroyed
[ 14.61 s] 10 s in the dummy's fire: Core destroyed - press R to restart
[  0.44 s] after pressing 1: Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 7 intact, 0 working, 0 damaged
[  0.61 s] autoplay finished
```

Lines are shortened and capture and state lines left out. Exit code 0. The
modules session of stage 2b (`--autoplay=<scratch folder>`) also runs to
`autoplay finished` with exit code 0: the dummy's armour, frame, cannon and core
come off in turn, a new dummy arrives, and the starter's core falls in the
dummy's fire.

Observations for later stages, not defects of stage 2d:

- The heavy cannon no longer destroys the dummy's core within the 8 s of fire,
  as it did in stage 2c after about 3 s, most likely because each shell now
  spends its damage on the cubes around the hit, some of them in other modules.
  Weapon balance in stage 4 should take that into account.
- The tank's core sits inside the hull, yet the dummy, aiming at it, took it to
  `Core 45/80` within the 8 s of fire: leftover damage reaches it through the
  hull and the ring.

## Owner play test

The owner accepted the hole that leftover damage digs (see "What was built").
Pending: the owner drives the tank and shoots pieces off the dummy.

## Known limits, accepted for stage 2d

- Only the tank has a detailed model. The other robots stay boxes.
- A fragment collides as a box of 0.8 cube whatever its piece's shape.
- The cut faces all share one dark material.
- A module dropped whole, such as the turret on its ring, falls in place; no
  force throws it off.
