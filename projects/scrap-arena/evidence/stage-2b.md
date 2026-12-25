# Stage 2b evidence: modules

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K, NVIDIA GeForce
RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan Forward+, Jolt
Physics, physics interpolation on. Base revision: `b6be375` plus the stage 2b
changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

Stage 2b was added after the stage 2 play test, when the owner decided that
robots are built from modules made of several cubes (specification, decision
log of 2026-12-25).

## What was built

- **Module types as data.** `data/modules/*.tres` holds one `ModuleType`
  resource per type: its cubes in module space, health and mass per cube,
  colour, the faces that cannot attach, the two state thresholds, the share of
  function a damaged module keeps, and the function's numbers (thrust; muzzle
  cube, fire interval, shot speed, damage, arc and pitch limits).
  `ModuleCatalog` loads every file in that folder. The types:

  | Type | Cubes | Health per cube | Function |
  |---|---|---|---|
  | core | 1 | 80 | losing it destroys the robot |
  | frame | 3 in a row | 40 | structure |
  | armor (plate) | 4, two by two | 70 | structure; destroyed with one cube of four left (its threshold is 30%) |
  | leg | 3 in a row | 35 | locomotion, thrust 75 |
  | cannon | 2 | 25 | weapon, shots from the front cube |

- **Designs place modules.** `RobotDesign` lists modules with a type, the cell
  of the module's first cube and a facing; the cubes turn with the facing. The
  starter robot walks on two legs, with a frame between them, two cannons, an
  armour plate in front and the core behind it. The dummy keeps its stage 2
  layout: a cannon on each side, the left one held by a frame rail, an armour
  plate on top.
- `scripts/robots/robot_module.gd` (was `robot_block.gd`): a placed module with
  its standing cubes and its state. Intact with every cube; working down to the
  working threshold (60% by default) with full function; damaged down to the
  damaged threshold (25% by default) with the type's reduced function (half);
  destroyed below that. It also answers whether the module gives and receives
  bonuses (intact and working) and counts for circuit bonuses (intact only),
  for the workshop to use; no bonus rules exist yet.
- `scripts/robots/robot_body.gd`: one mesh and one collider per cube. A hit
  damages the cube it enters. When a module is destroyed its remaining cubes
  fall as scrap debris, and every module no longer linked to the core comes off
  whole, as debris that remembers its type. Links run through a module's whole
  footprint, lost cubes included, so a damaged module still holds its
  neighbours. A damaged cannon waits twice as long between shots; a damaged leg
  gives half its thrust. Cubes of one module are drawn touching, with a small
  gap to other modules; a damaged module is drawn darker.
- `scripts/robots/dummy_robot.gd`: each weapon fires once per volley interval,
  scaled by its state, so a damaged cannon also fires more slowly here.
- HUD: the player's line now counts modules by state, for example
  `Modules: 5 intact, 1 working, 1 damaged`.
- `tests/test_stage2b.gd`: the new checks. `tests/test_stage2.gd`: the stage 2
  checks, ported to modules.
- The capture scenario and `scripts/autoplay.gd` now work with modules.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage2b.gd
PASS  five cubes: intact at 5, working down to 60% (3), damaged down to 25% (2), destroyed below (states ["intact", "working", "working", "damaged", "destroyed", "destroyed"])
PASS  the armour plate's data sets its own threshold: one cube of four left is destroyed (states ["intact", "working", "damaged", "destroyed"])
PASS  function, bonuses and circuit bonuses by state: intact all, working no circuits, damaged half function, destroyed nothing ([[1.0, true, true], [1.0, true, false], [0.5, false, false], [0.0, false, false]])
PASS  a hit removes only the cube it strikes: the plate keeps its other three cubes at full health
PASS  the rest of the robot is untouched, and the plate is now working
PASS  the plate goes working, damaged and destroyed as its cubes go, and leaves the robot (["working", "damaged", "destroyed"])
PASS  a damaged rail still holds the left cannon, even with the cube it touches gone
PASS  once the rail is destroyed the left cannon comes off
PASS  the destroyed plate's last cube falls as scrap (1 scrap pieces)
PASS  the cannon it held comes off whole, and the robot keeps only its core
PASS  a damaged cannon fires at half the rate (10 shots in 2 s intact, 5 damaged)
PASS  a working leg keeps full mobility; a damaged one lowers it (1.00, then 0.84)
PASS  and the robot walks more slowly (9.00 to 7.56 m/s)
PASS  the HUD line counts modules by state (Core 80/80 | Weapons 2 | Mobility 100% | Modules: 6 intact, 0 working, 1 damaged)
PASS  a damaged module is drawn darker (brightness 0.37 to 0.20)
PASS  a module reads as one piece, separate from its neighbours (middle frame cube (0.92, 0.92, 1.0))
stage 2b: PASS
```

Exit code 0. The stage 2 behaviours still hold with modules:

```text
> godot --headless --path game -s res://tests/test_stage2.gd
PASS  the catalog loads every module type from data (["armor", "cannon", "core", "frame", "leg"])
PASS  player_starter.tres builds all 7 modules around a core
PASS  target_dummy.tres builds all 10 modules around a core
PASS  a cannon's muzzle face does not link to the module in front of it (groups [[0, 1], [2]])
PASS  a cannon facing +X blocks its +X face, not its front (groups [[0, 1, 3], [2]])
PASS  destroying the left rail detaches exactly the cannon it holds ([(-2, 1, 0)])
PASS  the robot keeps the other 8 modules and stays alive
PASS  the cannon comes off as one piece of debris that remembers its type
PASS  the debris is a physics body that moves on its own (0.96 m in 30 ticks)
PASS  destroying an end module detaches nothing else
PASS  damage below a cube's health keeps it, with the health reduced
PASS  a projectile damages only the cube it hits (front cannon muzzle 18.0 of 25.0)
PASS  arc geometry matches 9 hand-checked directions (wrong: [])
PASS  a cannon fires at targets inside its 120 degree arc (0, 50, -50 degrees: { 0.0: 1, 50.0: 1, -50.0: 1, 70.0: 0, 180.0: 0 })
PASS  a cannon holds fire at targets outside its arc (70, 180 degrees: 0, 0 shots)
PASS  the dummy fires at a target in front of it (2 shots)
PASS  with its front cannon gone it holds fire at the target in front (0 shots)
PASS  it still fires at a target on its left, covered by the left cannon (3 shots)
PASS  losing one of two legs lowers mobility (1.00 to 0.59)
PASS  and the robot drives slower (9.00 to 5.27 m/s)
PASS  destroying the core destroys the robot
PASS  every other module comes off as debris (9 of 9)
PASS  the arena spawns a dummy with four weapons
PASS  the player's starter robot has two cannons and full mobility
PASS  a new dummy appears and stands on the floor (height 0.00 m)
PASS  it appears clear of the last dummy's debris (0 pieces within 3 m)
stage 2: PASS
```

Exit code 0. The stage 2 check that a wheel does not link through its bottom
face is gone with the wheels; the sideways cannon check now also shows that a
module placed in front of the cannon's side still links. `tests/test_stage1.gd`
still passes (`stage 1: PASS`, exit code 0), and
`tests/check_physics_engine.gd` still prints the Jolt-only pin joint warning.
Running the main scene, `godot --path game --quit-after 300`, exits with code 0
and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-2b-overview.png --scenario=overview
capture overview: saved ... (1600x900), spring arm hit length 7.00 of 7.00
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-2b-dummy.png --scenario=dummy
capture dummy: saved ... (1600x900), spring arm hit length 7.00 of 7.00
```

`<card>` is `workspace/2026-12-25_scrap-arena`. Seen in the captures:

- **Overview:** the starter robot from behind: legs below, the core in yellow,
  the cannons on each side and the armour plate in front. The gaps show where
  one module ends and the next begins. The HUD reads
  `Modules: 7 intact, 0 working, 0 damaged`.
- **Dummy:** the left cannon lies on the floor; its rail was destroyed by
  direct calls, not by shots, so the capture is repeatable. The armour plate on
  top misses one cube (working), and the front cannon, without its front cube,
  is drawn darker (damaged). The HUD reads `Dummy weapons 3`.

## Frame time

```text
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=600
frame time ms (600 frames): mean 0.921 | p50 0.775 | p95 1.670 | max 2.877
projectile update per physics tick ms (33 ticks): mean 0.302 | p50 0.280 | p95 0.464 | max 0.512
```

The two robots now have more colliders (one per cube). The numbers are in line
with stage 2 (mean 0.987 ms); the difference is within the noise of a desktop
machine.

## Agent playthrough

The same scripted session as in stage 2 (`scripts/autoplay.gd`), now aimed at
modules: it shoots the dummy's armour plate until it is working, its left rail,
its front cannon and its core, stands in its fire, and presses R.

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder>
[  1.97 s] approach done at 10.9 m from the dummy
[  3.27 s] dummy armor at (0, 2, 0) is now working (3 of 4 cubes)
[  4.24 s] dummy frame at (-1, 1, 0) is now working (2 of 3 cubes)
[  4.44 s] dummy cannon at (0, 1, -1) is now damaged (1 of 2 cubes)
[  4.89 s] dummy frame at (-1, 1, 0) is now damaged (1 of 3 cubes)
[  5.52 s] dummy cannon at (0, 1, -1) is now destroyed (0 of 2 cubes)
[  5.56 s] dummy frame at (-1, 1, 0) is now destroyed (0 of 3 cubes)
[  5.57 s] dummy modules came off: ["cannon at (-2, 1, 0)"]
[  6.41 s] no module at (0, 1, -1) to shoot
[ 10.59 s] 4 s in front of the dummy with its front cannon gone: 0 dummy shots
[ 13.54 s] player cannon at (1, 1, 0) is now damaged | ... | Modules: 6 intact, 0 working, 1 damaged
[ 15.57 s] 5 s circling to its side: 5 dummy shots, player at -161 degrees from its front
[ 16.56 s] dummy cannon at (0, 1, 1) is now destroyed (0 of 2 cubes)
[ 17.42 s] dummy core at (0, 1, 0) is now destroyed (0 of 1 cubes)
[ 17.43 s] dummy modules came off: ["leg at (-1, 0, 0)", "frame at (0, 0, 0)", "leg at (1, 0, 0)", "cannon at (1, 1, 0)"]
[ 17.44 s] dummy modules came off: ["armor at (0, 2, 0)"]
[ 20.76 s] new dummy: true | dummy 10 modules, 4 weapons
[ 35.76 s] after standing in its fire: 7 of 7 modules left | Core 80/80 | ... | Modules: 4 intact, 0 working, 3 damaged
[  0.48 s] after restart: player complete, dummy present | ... | Modules: 7 intact, 0 working, 0 damaged | dummy 10 modules, 4 weapons
```

Lines are shortened and capture lines left out. Exit code 0. Seen in the run
and its captures:

- Between 4.89 s and 5.56 s the rail is damaged, with its middle cube gone, and
  still holds the left cannon; the cannon comes off only when the rail is
  destroyed.
- Shots at the rail's front cube also hit the front cannon beside it, which
  went first; the step that meant to shoot it found nothing left.
- When the core went, the armour plate came off as its own piece: with the
  front cannon gone, the core was its last link.
- Standing 15 s in the new dummy's fire, the player lost no module: the armour
  plate and the frame took the hits and went damaged, and the core was never
  hit.

Observation for later stages, not a defect of stage 2b: a module can only be
hurt through the cubes a shot can reach, so the plate in front of the core now
decides much of a fight. Enemy design in stage 4 should keep that in mind.

## Owner play test

Pending.

## Known limits, accepted for stage 2b

- A damaged module keeps linking through the cells of its lost cubes, as the
  owner asked. A module can therefore hang on a damaged neighbour by a cell that
  is now empty.
- When a cannon's front cube is gone, it fires from its furthest standing cube.
- Bonuses and upgrades have only the state they depend on; their rules come
  with the workshop (stage 5).
- Scrap cubes stay in the arena with the other debris.
