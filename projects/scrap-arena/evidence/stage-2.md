# Stage 2 evidence: block robots

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K, NVIDIA GeForce
RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan Forward+, Jolt
Physics, physics interpolation on. Base revision: `cd39b0f` plus the stage 2
changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

## What was built

- **Block types as data.** `data/blocks/*.tres` holds one `BlockType` resource
  per type: id, kind (structure, core, propulsion, weapon), size in cells,
  health, mass, colour, the faces that cannot attach, and the function's
  numbers (thrust; fire interval, shot speed, damage, firing arc and pitch
  limits). `BlockCatalog` loads every file in that folder, so a new type is a
  new file. The five types are frame, armor, core, wheel and cannon.
- **Robot designs as data.** `data/robots/*.tres` holds `RobotDesign`
  resources: a list of blocks, each with a type, a cell and a facing. The
  player starts with `player_starter` (4 wheels, 2 forward cannons, a core and
  frames). The target is `target_dummy` (a core, armor, and a cannon facing
  each of the four sides, the left one at the end of a two-frame arm).
- `scripts/robots/robot_body.gd`: builds a robot from a design, with one mesh
  and one box collider per block. Damage goes to the block that was hit. A
  block at zero health disappears; every group no longer linked to the core
  comes off as one `Debris` rigid body that keeps the block types for stage 5.
  Losing the core destroys the robot, and all its pieces come off.
- `scripts/robots/robot_graph.gd`: blocks are linked when they share a face and
  neither has that face blocked. Blocked faces turn with the block's facing.
- `scripts/robots/weapon_arc.gd`: a weapon fires only at a direction inside its
  horizontal arc, centred on the way it faces, and inside its pitch limits. A
  weapon facing up covers every horizontal direction (no such block yet).
- **Propulsion.** Mobility is total thrust over total mass, capped at 1, and
  scales the robot's top speed. Losing wheels lowers it; losing other blocks
  makes the robot lighter and can raise it again.
- `scripts/robots/dummy_robot.gd`: a stationary robot that fires a volley each
  second from every weapon whose arc covers the player.
- `scripts/player_robot.gd` now builds from `player_starter` and fires every
  weapon whose arc covers the crosshair.
- The projectile system carries damage and calls `take_hit` on what it hits.
  The arena has a second projectile system for enemy shots, drawn in red.
- HUD status line (core health, weapons, mobility, dummy weapons). R restarts
  the arena. The dummy comes back 3 s after it is destroyed, on a clear spot
  near its spawn.
- `tests/test_stage2.gd`: headless checks.
- `scripts/autoplay.gd`: a scripted play session for the `--autoplay` mode.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage2.gd
PASS  the catalog loads every block type from data (["armor", "cannon", "core", "frame", "wheel"])
PASS  player_starter.tres builds all 12 blocks around a core
PASS  target_dummy.tres builds all 10 blocks around a core
PASS  a cannon's muzzle face does not link to the block in front of it (groups [[0, 1], [2]])
PASS  a cannon facing +X blocks its +X face, not its front (groups [[0, 1], [2]])
PASS  a wheel does not link through its bottom face
PASS  destroying the arm's link detaches exactly the two blocks beyond it ([(-3, 1, 0), (-2, 1, 0)])
PASS  the robot keeps the other 7 blocks and stays alive
PASS  the detached blocks come off as one piece of debris that remembers both types
PASS  the debris is a physics body that moves on its own (0.96 m in 30 ticks)
PASS  destroying an end block detaches nothing else
PASS  damage below a block's health keeps it, with the health reduced
PASS  a projectile damages only the block it hits (front cannon 33.0 of 40.0)
PASS  arc geometry matches 9 hand-checked directions (wrong: [])
PASS  a cannon fires at targets inside its 120 degree arc (0, 50, -50 degrees: { 0.0: 1, 50.0: 1, -50.0: 1, 70.0: 0, 180.0: 0 })
PASS  a cannon holds fire at targets outside its arc (70, 180 degrees: 0, 0 shots)
PASS  the dummy fires at a target in front of it (2 shots)
PASS  with its front cannon gone it holds fire at the target in front (0 shots)
PASS  it still fires at a target on its left, covered by the left cannon (3 shots)
PASS  losing two of four wheels lowers mobility (1.00 to 0.59)
PASS  and the robot drives slower (9.00 to 5.35 m/s)
PASS  destroying the core destroys the robot
PASS  every other block comes off as debris (9 of 9)
PASS  the arena spawns a dummy with four weapons
PASS  the player's starter robot has two cannons and full mobility
PASS  a new dummy appears and stands on the floor (height 0.00 m)
PASS  it appears clear of the last dummy's debris (0 pieces within 3 m)
stage 2: PASS
```

The last two checks were added after the agent playthrough below. With the
arena's search for a clear spot taken out, they fail (`height 24.10 m`,
`5 pieces within 3 m`); with it, they pass.

Exit code 0. The stage 1 checks still pass with the new robot
(`tests/test_stage1.gd`, `stage 1: PASS`, exit code 0; holding fire now gives 6
shots in 30 ticks, two cannons at 0.2 s each). The dummy's fire is turned off
in that test so it cannot hit the robot while movement is measured.
`tests/check_physics_engine.gd` still prints the Jolt-only pin joint warning.

Running the main scene, `godot --path game --quit-after 300`, exits with code 0
and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-2-overview.png --scenario=overview
capture overview: saved ... (1600x900), spring arm hit length 7.00 of 7.00
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-2-dummy.png --scenario=dummy
capture dummy: saved ... (1600x900), spring arm hit length 7.00 of 7.00
```

`<card>` is `workspace/2026-12-25_scrap-arena`. Seen in the captures:

- **Overview:** the block robot (wheels below, core in yellow, cannons at the
  front corners), player shots in yellow towards the crates, one red dummy shot
  on its way, and the dummy on the right with its four cannons.
- **Dummy:** the dummy's left arm (a frame and a cannon) lies on the floor
  beside it as debris, and the HUD reads `Dummy weapons 3`. In this scenario
  the arm's link block is destroyed by a direct `damage_block` call, not by a
  shot, so the capture is repeatable. The path from shot to damage to
  detachment is covered by the automated checks above.

## Frame time

```text
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=600
frame time ms (600 frames): mean 0.987 | p50 0.849 | p95 1.732 | max 3.054
projectile update per physics tick ms (35 ticks): mean 0.334 | p50 0.305 | p95 0.499 | max 0.607
```

The arena now also holds the dummy and the second projectile system. The
numbers are in line with stage 1 (mean 1.427 ms with 500 projectiles); the
difference between runs is within the noise of a desktop machine and is not
read as an improvement.

## Problems found and fixed during this stage

1. **Hits found by shape index could land on the wrong block.** Removing a
   block's collider renumbers the remaining shapes, so two hits in one tick
   could disagree. The hit block is now found from the point where the shot
   entered, in robot space.
2. **A destroyed robot fell through the floor.** With no colliders left, the
   body kept applying gravity. A destroyed robot no longer moves.
3. **Two test measurements were wrong, not the code.** `StringName` arrays do
   not sort alphabetically, so the catalog check now sorts strings. The debris
   check measured height after 30 ticks, the moment the piece passes its
   starting height on the way down (-0.09 m); it now measures total travel.
   A diagnostic run showed the debris rising and falling as expected.
4. **A respawned dummy climbed into the sky.** Found by the agent playthrough
   below. The new dummy appeared on the spawn, inside the last dummy's debris.
   While it stepped out of a piece caught inside it, its lower blocks pushed
   that piece up, and the two climbed together at about 3 m/s without end. A
   first fix, carrying robots only on the static world
   (`platform_floor_layers`), changed nothing and was taken out: a test that
   reproduces the sequence rose 19 m in 2 s with and without it. The fix is to
   never place a robot where something overlaps it: the arena now looks for a
   spot with room for the dummy (walls, robots and loose bodies counted, the
   floor not) around its spawn, and waits when every spot is taken. A new
   dummy faces the player. The test helper's robots now collide with loose
   bodies like the game's robots; before, that missing mask hid the problem.

## Agent playthrough

The owner asked the agent to play the stage itself. The agent cannot use the
keyboard and mouse on the owner's desktop, so `scripts/autoplay.gd` plays a
scripted session in the real game window through the same input actions a
player uses: it turns the camera to aim, holds the movement and fire actions,
and presses R at the end. It judges behaviour and visuals, not how the controls
feel.

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder>
[  1.99 s] approach done at 10.9 m from the dummy
[  3.09 s] dummy lost frame at (-1, 1, 0)
[  3.10 s] dummy pieces came off: [(-2, 1, 0), (-3, 1, 0)]
[  3.12 s] shooting frame at (-1, 1, 0): destroyed after 0.8 s and 8 player shots
[  4.10 s] dummy lost cannon at (0, 1, -1)
[  4.12 s] shooting cannon at (0, 1, -1): destroyed after 0.3 s and 4 player shots
[  8.49 s] 4 s in front of the dummy with its front cannon gone: 0 dummy shots
[ 13.02 s] player lost cannon at (1, 1, -1) | Core 80/80 | Weapons 1 | Mobility 100%
[ 13.47 s] 5 s circling to its side: 4 dummy shots, player at -162 degrees from its front
[ 14.24 s] dummy lost cannon at (0, 1, 1)
[ 15.99 s] dummy lost core at (0, 1, 0)
[ 16.04 s] dummy destroyed
[ 16.06 s] shooting core at (0, 1, 0): destroyed after 2.5 s and 12 player shots
[ 19.36 s] new dummy: true | dummy 10 blocks, 4 weapons
[ 20.19 s] player lost frame at (0, 1, -1) | Core 80/80 | Weapons 1 | Mobility 100%
[ 28.21 s] player lost core at (0, 1, 0) | Core 0/80 | Weapons 1 | Mobility 100%
[ 28.22 s] after standing in its fire: 0 of 11 blocks left | Core destroyed - press R to restart
[ 28.40 s] pressing R
[  0.48 s] after restart: player complete, dummy present | Core 80/80 | Weapons 2 | Mobility 100% | dummy 10 blocks, 4 weapons
[  0.63 s] autoplay finished
```

Capture lines are left out. Exit code 0. The captures, reviewed one by one,
show the arm and the front cannon on the floor, the new dummy standing on the
floor beside the old debris, and the player's robot in pieces with the restart
message. The first run of this session, before fix 4, is where the climbing
dummy showed up.

Observations for later stages, not defects of stage 2:

- The dummy aims where the player is, not where it will be, so it misses a
  robot that keeps moving. Enemies in stage 4 need a decision on leading.
- The starter robot's core sits behind a single frame block. Standing still in
  the dummy's fire, the core went about 8 s after that frame.

## Owner play test

2026-12-25: the owner played stage 2 and accepted it ("it seemed fine to me"),
then asked the agent to play it too (above).

## Known limits, accepted for stage 2

- Block sizes do not turn with the facing. All current blocks are 1 x 1 x 1.
- Debris stays in the arena; stage 5 turns it into salvage.
- Weapons fire straight shots only. Other kinds (melee, parabolic) need their
  own firing code.
- The robot's colliders are boxes the size of a cell, so neighbouring blocks
  touch exactly; debris can nudge the robot as it separates.
