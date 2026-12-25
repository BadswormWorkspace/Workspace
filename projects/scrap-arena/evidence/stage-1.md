# Stage 1 evidence: arena and movement

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K, NVIDIA GeForce
RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan Forward+, Jolt
Physics, physics interpolation on. Base revision: `cf22470` plus the stage 1
changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

## What was built

- `scenes/arena.tscn` is the main scene. `scripts/arena.gd` builds the graybox
  in code: a 60 m floor with 5 m grid lines, walls, three cover blocks, a
  2 x 10 x 2 m pillar and six loose crates.
- `scripts/player_robot.gd`: a fixed shape of eight cubes (frame, core, weapon)
  with one box collider. It moves relative to the camera and turns towards the
  view direction.
- `scripts/camera_rig.gd`: a third-person rig (yaw, pitch, `SpringArm3D` with a
  sphere probe, `Camera3D`). Pivot 3.0 m above the robot, shoulder offset 1.8 m,
  arm length 7 m.
- `scripts/projectile_system.gd`: projectiles in packed arrays, drawn by one
  MultiMesh, with one ray cast per projectile per physics tick. Hits push rigid
  bodies and emit a signal for later damage.
- `scripts/crosshair.gd`, a HUD hint line, and keyboard-and-mouse actions
  registered at startup (`scripts/input_actions.gd`).
- `scripts/dev_run_options.gd`: `--bench` and `--capture` modes used below.
- `tests/test_stage1.gd`: headless checks.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage1.gd
PASS  the crosshair control covers the screen, so it draws at the centre ((64.0, 64.0) on (64.0, 64.0))
PASS  the line under the crosshair does not pass through the player's robot
PASS  forward at camera yaw 0.00 moves along (0.0, 0.0, -1.0) (moved (0.0, 0.0, -3.561112))
PASS  forward at camera yaw 1.57 moves along (-1.0, 0.0, 0.0) (moved (-3.561112, 0.0, 0.0))
PASS  holding fire shoots repeatedly (4 shots in 30 ticks)
PASS  a projectile aimed at a crate hits it
PASS  the hit pushes the crate (speed 0.72 m/s, spin 0.00 rad/s)
PASS  in open space the camera stays at full distance (7.00 of 7.00)
PASS  with the pillar behind, the arm shortens (1.29 of 7.00)
PASS  the camera stays outside the pillar (camera at (6.0, 3.336396, -7.350381))
stage 1: PASS
tests exit=0
```

The main scene runs (the check moved here from stage 0):

```text
> godot --headless --path game --quit-after 300
exit=0
no errors or warnings
```

`tests/check_physics_engine.gd` still reports Jolt.

## Native captures

Made in the game window at 1600 x 900 with the production code path; the
capture mode only places the robot, sets the camera and fires.

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-1-overview.png --scenario=overview
capture overview: saved ... (1600x900), spring arm hit length 7.00 of 7.00
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-1-pillar.png --scenario=pillar
capture pillar: saved ... (1600x900), spring arm hit length 1.29 of 7.00
```

Files: `workspace/2026-12-25_scrap-arena/captures/stage-1-overview.png` and
`stage-1-pillar.png`.

Observations:

- Overview: the crosshair is centred on the crate row, projectiles are in
  flight, and one crate is tilted by a hit. The robot sits lower left and does
  not cover the aim line.
- Pillar: with the pillar right behind the robot, the camera moves in to 1.29 m
  and stays outside the pillar. The robot fills the lower left at that distance;
  the view above it stays clear.

## Frame time

Game window 1600 x 900, vsync off, 120 warm-up frames, then 600 measured
frames. Projectiles are spawned at random points and headings and topped up as
they hit walls. "Projectile update" is the projectile system's own physics-tick
time, measured inside `_physics_process`.

```text
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=600
projectiles alive at end: 500
frame time ms (600 frames): mean 1.427 | p50 1.281 | p95 2.825 | max 4.572
projectile update per physics tick ms (51 ticks): mean 0.462 | p50 0.444 | p95 0.620 | max 0.926

> godot --path game --resolution 1600x900 -- --bench=2000 --bench-frames=600
projectiles alive at end: 2000
frame time ms (600 frames): mean 2.262 | p50 1.953 | p95 4.037 | max 4.827
projectile update per physics tick ms (81 ticks): mean 1.529 | p50 1.514 | p95 1.865 | max 2.034
```

At 600 fast frames the run lasts about a second, so the tick samples are few.
Projectile cost grows roughly linearly with the count. Arena combat is planned
with few, heavy shots, so these counts are a stress test, not a target.

## Problems found and fixed during this stage

1. **Crosshair in the top-left corner.** The first captures showed no crosshair
   at the centre. A diagnostic run printed a 0 x 0 control: `set_anchors_preset`
   changes anchors but keeps the current zero-size rect. Fixed with
   `set_anchors_and_offsets_preset`; the first test above now guards it.
2. **Robot covering the aim line.** With a 0.9 m shoulder offset and a 2.4 m
   pivot, the weapon block sat right under the crosshair. Raised the pivot to
   3.0 m and the offset to 1.8 m; the second test above now guards it.
3. **Crate test scenario.** The first version fired at the crate from above.
   The crate was pressed into the floor and friction absorbed the push
   (measured 0.14 m/s against about 0.15 m/s expected from the impulse and
   friction). The physics was right and the scenario was wrong. The test now
   fires level with the crate, as the muzzle does: 0.72 m/s.
4. **Unreliable timing monitor.** The first benchmark reported a mean "process
   time" of 55 ms with 1.8 ms frames, which is impossible. The engine monitor
   was dropped in favour of the projectile system's own timing.

## Owner play test

2026-12-25: the owner played the arena in the game window, launched with
`Godot_v4.8-stable_win64.exe --path game`, and accepted it ("it seems good").
No changes to movement speed, mouse sensitivity or camera were requested.

## Notes on the checks

- The headless test viewport is 64 x 64, so the crosshair check is confirmed
  visually by the captures, not by the test alone.

## Known limits, accepted for stage 1

- The robot has one box collider; stage 2 gives each block its own.
- Input actions are registered in code at startup, so they do not appear in the
  editor's Input Map.
- With a wall right behind the robot, the close camera leaves the robot large on
  screen. Fading or hiding it is a possible later improvement.
