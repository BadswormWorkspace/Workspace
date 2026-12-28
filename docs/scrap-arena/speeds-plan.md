# Scrap Arena realistic top speeds Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The vehicle reaches 105 km/h, the tank 70 km/h and the siege tank 50
km/h, faster than real vehicles get there. The game stays controllable at those
speeds: no tunnelling, stable steering, a camera and enemies that keep up.

**Architecture:**
- **Data.** Top speeds and accelerations live in the module data
  (`data/modules/wheel.tres`, `track.tres`) and the enemy type's `speed_scale`.
- **One speed curve.** Acceleration fades with speed through a single function
  in `CarHandling`, used by cars and by `RobotBody.drive` (tracks, legs).
- **Steering at speed.** `CarHandling` caps the steering lock by lateral
  acceleration.
- **Measured, not assumed.** A test drives the shipped designs on flat ground
  and checks the speeds they actually reach.

**Tech Stack:** Godot 4.8, GDScript, Jolt Physics.

**Spec:** `docs/scrap-arena/speeds-design.md` (approved on 2026-12-28).

**Execution:** subagent-driven, chosen by the owner on 2026-12-28 ("Sì, va
bene"). It starts only after the chains plan (`docs/scrap-arena/chains-plan.md`)
is done, from `concept/scrap-arena` as it then stands.

## Global Constraints

- **Game top speeds, as reached by the shipped designs at full health on flat
  ground:**
  - vehicle (`data/robots/vehicle.tres`): 29.2 m/s (105 km/h);
  - tank (`data/robots/tank.tres`): 19.4 m/s (70 km/h); reverse 9.7 m/s
    (35 km/h);
  - siege tank enemy (`data/enemies/siege_tank.tres`): 13.9 m/s (50 km/h).
- **R03, R07 and M04 values are recorded only, not built:** 38.9, 27.8 and
  8.3 m/s.
- **Acceleration faster than real:** wheels reach top speed in about 6 s,
  tracks in about 8 s.
- **Projectile speeds unchanged** (70 and 90 m/s).
- **Ramming retuned in nothing:** `RamRule` and its constants stay as they
  are.
- **Engine.** Godot 4.8, GDScript, Jolt.
- **Tests.** Tests that assume today's speeds or timings are updated to the
  new values; none is disabled or skipped.
- **Frame time.** Every bench's p95 stays under 16.7 ms.
- **Repository and process.**
  - Repository content in English, with no volatile totals.
  - Commit only the files you changed, by exact path:
    `git add -- <files>`, then `git commit -F - -- <files>`.
  - `git diff --cached --name-only | wc -l` is the same before and after.
  - Never commit `workspace/workspace.json` or `THIRD_PARTY_NOTICES.md`.
  - Never add, move or delete untracked files you did not make.
  - End each commit message with your model's `Co-Authored-By` line.
- **Shared machine.** Never kill Godot or Blender by image name. Before a
  bench or an import, check that no other Godot `--bench` or `--editor`
  process runs.
- **Running tests.** From `projects/scrap-arena/game`:
  `"$LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe" --headless --path . -s res://tests/<file>.gd`.
  Each test prints one `PASS`/`FAIL` line per check and exits 0 only when all
  pass, as `tests/test_m2_stage7_hold_fire.gd` does.

## Before Task 1: re-check after the chains plan

The chains plan changes code this plan touches. At the start, read the
current state of these files and adjust the line anchors below. The intent of
each task does not change.

- `scripts/robots/robot_body.gd`: `drive()` (today about line 430), the
  locomotion summary (`locomotion_of`, about line 655). The chains plan adds
  reactive-module watching here.
- `scripts/player_robot.gd`: `_drive_tracks`, `_drive_car` (about lines
  125–150). The chains plan changes `_ram` in the same file; this plan does
  not touch `_ram`.
- `scripts/robots/module_type.gd`: the chains plan adds `reaction`. This plan
  only reads `top_speed` and `acceleration`.
- `scripts/enemies/enemy_robot.gd`: `LOOK_AHEAD` and its `test_move` use
  (about lines 27 and 301).
- The district's layout. The chains plan's Task 7 moves spots. Task 5's ram
  and drive scenarios use whatever spots the district then has.

## Review Focus

1. **Full lock at top speed.** A player holding A or D at 105 km/h expects a
   wide, controlled turn, not a spin or a flip. Owned by Task 1
   (lateral-acceleration test).
2. **A damaged vehicle.** When mobility drops, the vehicle is slower and
   still accelerates by the same curve. It never exceeds its reduced top
   speed. Owned by Task 2 (test with a wheel shot off).
3. **A head-on ram at full speed into a wall, a light prop or another robot.**
   The robot stops or rams; it never comes out the other side. Owned by
   Task 3.
4. **Reversing the tank.** S backs it at 35 km/h, not at 70. Owned by Task 2.
5. **An enemy at its new speed heading for a wall.** It turns or stops before
   contact, as today. Owned by Task 4.

---

### Task 1: The speed curve and steering at speed

**Files:**
- Modify: `projects/scrap-arena/game/scripts/robots/car_handling.gd`
- Modify: `projects/scrap-arena/game/scripts/robots/robot_body.gd` (`drive`)
- Test: `projects/scrap-arena/game/tests/test_speeds_handling.gd`

**Interfaces:**
- Produces:
  - `const ACCEL_FADE := 0.75` in `CarHandling`;
  - `static func accel_rate(acceleration: float, speed_share: float) -> float`
    in `CarHandling`. It returns `acceleration * (1.0 - ACCEL_FADE * clampf(speed_share, 0.0, 1.0))`.
    Use it only when speeding up towards the target; braking and drag keep
    their constants;
  - `const MAX_LATERAL_ACCEL := 10.0` (m/s²) in `CarHandling`. This is about
    the lateral acceleration today's vehicle reaches at its old top speed
    with `MIN_STEER`.
- The steering lock in `step()` becomes
  `minf(lerpf(MAX_STEER, MIN_STEER, share), atan(MAX_LATERAL_ACCEL * wheelbase / maxf(forward_speed * forward_speed, 0.01)))`,
  with `wheelbase` clamped by `MIN_WHEELBASE` as today.
- `RobotBody.drive()` speeds up with `CarHandling.accel_rate(_acceleration, share)`,
  where `share` is the current horizontal speed over `_top_speed * _mobility`.

- [ ] **Step 1: Write the failing tests** in `test_speeds_handling.gd`. They
  drive a bare `CarHandling` with `delta = 1.0 / 60.0`.

```gdscript
# 1. From rest, top_speed 29.2, acceleration 9.0, throttle 1:
#    time to reach 13.9 m/s is 1.9 ± 0.2 s; time to reach 29.2 m/s is 6.0 ± 0.3 s.
# 2. Same with top_speed 19.4, acceleration 4.48: time to 19.4 m/s is 8.0 ± 0.4 s.
# 3. At forward_speed 29.2, wheelbase 3.0, steer 1 held for 2 s, throttle 1:
#    every frame, absf(forward_speed * yaw / delta) <= MAX_LATERAL_ACCEL + 0.05.
# 4. At forward_speed 0.0, throttle 0, steer 1 held for 1 s: steer_angle reaches
#    MAX_STEER within 0.01 rad (turning from rest unchanged).
# 5. accel_rate(9.0, 0.0) == 9.0; accel_rate(9.0, 1.0) == 2.25; accel_rate(9.0, 2.0) == 2.25.
```

- [ ] **Step 2: Run** `test_speeds_handling.gd`. Expected: checks 1, 2, 3 and
  5 FAIL, check 4 PASSes.
- [ ] **Step 3: Implement** the interfaces above in `car_handling.gd` and
  `robot_body.gd`.
- [ ] **Step 4: Run** `test_speeds_handling.gd`. Expected: all PASS. Then run
  every `tests/test_*.gd`. A test that fails only because it assumed instant
  acceleration is retimed (more frames or a later sample). Say each retime in
  the report, with the old and new numbers. A test that fails for any other
  reason is a defect to fix.
- [ ] **Step 5: Commit:** "Give Scrap Arena's machines a speed curve and steering
  bounded by grip (speeds 1)".

### Task 2: The new top speeds

**Files:**
- Modify: `projects/scrap-arena/game/data/modules/wheel.tres` (`top_speed`, `acceleration`)
- Modify: `projects/scrap-arena/game/data/modules/track.tres` (`top_speed`, `acceleration`)
- Modify: `projects/scrap-arena/game/data/enemies/siege_tank.tres` (`speed_scale`)
- Modify: `projects/scrap-arena/game/scripts/player_robot.gd` (`_drive_tracks`: reverse share)
- Test: `projects/scrap-arena/game/tests/test_speeds_designs.gd`

**Interfaces:**
- Consumes: Task 1's `CarHandling.accel_rate`.
- Produces:
  - `const TRACK_REVERSE_SHARE := 0.5` in `PlayerRobot`; tracks back up at
    this share of top speed;
  - starting values, to be adjusted until the test passes:
    - `wheel.tres`: `top_speed = 29.2`, `acceleration = 9.0`;
    - `track.tres`: `top_speed = 19.4`, `acceleration = 4.48`;
    - `siege_tank.tres`: `speed_scale = 0.716`.

  If a design's mobility at full health is under 1, its effective top speed
  is `top_speed * mobility`. Then raise the locomotion module's `thrust` until
  mobility is 1, rather than inflating `top_speed`, and say so in the report.
  `tank_leader.tres` keeps its `speed_scale`.

- [ ] **Step 1: Write the failing tests** in `test_speeds_designs.gd`. Each
  check spawns the design on a flat floor scene with nothing ahead, drives
  full throttle straight and samples horizontal speed every physics frame.

```gdscript
# 1. vehicle.tres: max speed over 8 s is 29.2 ± 0.3; reaches 28.3 (0.97 x) within 6.5 s.
# 2. tank.tres: max over 10 s is 19.4 ± 0.3; reaches 18.8 within 8.5 s.
# 3. tank.tres, full reverse: max backwards speed over 6 s is 9.7 ± 0.3.
# 4. siege tank enemy (EnemyType siege_tank, driven straight by its own drive()):
#    max over 10 s is 13.9 ± 0.3.
# 5. vehicle.tres with one rear wheel module destroyed before the run: its max speed
#    stays <= 29.2 * get_mobility() + 0.1, and it still reaches 0.9 x that.
# 6. Projectile speeds unchanged: vehicle_gun 70.0, heavy_cannon 90.0.
```

- [ ] **Step 2: Run** `test_speeds_designs.gd`. Expected: 1–4 FAIL (today
  14, 7 and 5.6 m/s, and the tank reverses at full speed); 5 and 6 PASS.
- [ ] **Step 3: Set the values and the reverse share** above. Adjust the
  module values or `thrust` until the test passes.
- [ ] **Step 4: Run** `test_speeds_designs.gd`, then every `tests/test_*.gd`.
  Retime tests that assumed the old speeds, as in Task 1, and say each one in
  the report.
- [ ] **Step 5: Commit:** "Raise Scrap Arena's top speeds to real ones (speeds 2)".

### Task 3: No tunnelling at speed

**Files:**
- Modify, only where the test shows a need: `projects/scrap-arena/game/scripts/robots/robot_body.gd`,
  `scripts/structures/falling_piece.gd` (continuous collision on knocked
  props and falling pieces)
- Test: `projects/scrap-arena/game/tests/test_speeds_collisions.gd`

**Interfaces:**
- Consumes: Task 2's speeds.
- Produces: no new names. If a body gets continuous collision, the property is
  set where that body is made, with a comment that says why.

- [ ] **Step 1: Write the tests** in `test_speeds_collisions.gd`. Use a floor
  and one obstacle per check, 40 m ahead of the robot. For the 38.9 m/s cases,
  the vehicle design gets a test-only copy of `wheel.tres` with
  `top_speed = 38.9`, built in the test and never saved.

```gdscript
# For each speed in [29.2, 38.9] and each obstacle:
#   a. a kit concrete_wall piece standing in a Building;
#   b. a kit fence_panel (light: it is knocked over);
#   c. a kit light_pole (light);
#   d. a siege tank enemy, holding fire, standing still;
# drive at that speed straight at the obstacle for 3 s and check every frame:
#   while the obstacle stands (a, d) or before it is knocked (b, c),
#   the robot's centre never passes the obstacle's far face;
#   after a light prop is knocked, the prop's centre is ahead of the robot or beside it,
#   never behind it with the robot having passed through its box.
```

- [ ] **Step 2: Run** `test_speeds_collisions.gd`. Record which cases FAIL
  on Task 2's code. If none fails, say so: the test then stands as a guard,
  and nothing is changed.
- [ ] **Step 3: Fix only the failing cases,** with continuous collision or a
  swept check where the test shows the pass-through. Do not change ram
  damage.
- [ ] **Step 4: Run** `test_speeds_collisions.gd`, then every `tests/test_*.gd`.
  Expected: all PASS.
- [ ] **Step 5: Commit:** "Keep Scrap Arena's fast machines from passing through
  things (speeds 3)".

### Task 4: Camera and enemies at speed

**Files:**
- Modify: `projects/scrap-arena/game/scripts/camera_rig.gd` (field of view with speed)
- Modify: `projects/scrap-arena/game/scripts/enemies/enemy_robot.gd` (`LOOK_AHEAD`)
- Test: `projects/scrap-arena/game/tests/test_speeds_camera_enemies.gd`

**Interfaces:**
- Consumes: Task 2's speeds.
- Produces:
  - `const BASE_FOV := 70.0`, `const SPEED_FOV := 78.0` and
    `const SPEED_FOV_AT := 40.0` (m/s) in `CameraRig`. The field of view
    moves towards `lerpf(BASE_FOV, SPEED_FOV, clampf(speed / SPEED_FOV_AT, 0.0, 1.0))`
    at no more than 20 degrees per second, so it never jumps. `speed` is the
    target's horizontal speed;
  - `const LOOK_AHEAD_SECONDS := 0.4` and
    `static func look_ahead_distance(speed: float) -> float` in `EnemyRobot`,
    returning `maxf(LOOK_AHEAD, speed * LOOK_AHEAD_SECONDS)`. The `test_move`
    look-ahead uses it with the robot's current horizontal speed.

- [ ] **Step 1: Write the failing tests** in `test_speeds_camera_enemies.gd`.

```gdscript
# 1. The district, vehicle driven at full throttle down its longest clear line for 4 s:
#    the camera's distance to the robot stays within 0.5 m of its distance at rest,
#    and camera.fov rises above 74.0 by the end; at rest it is 70.0 ± 0.1.
# 2. A siege tank on a floor, driven by its AI towards a concrete wall 30 m ahead
#    at its new top speed: over 6 s it never touches the wall
#    (no contact between its body and the wall piece).
# 3. EnemyRobot.look_ahead_distance(0.0) == 2.0 and look_ahead_distance(13.9) == 5.56 (± 0.001).
```

- [ ] **Step 2: Run** the test. Expected: check 1 FAILs on the field of view,
  and check 3 fails because the function does not exist yet. Check 2 FAILs if
  the old 2 m look-ahead is too short at the new speed. Record what it does:
  if it passes on the old code, say so, and it stands as a guard.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run** the test, then every `tests/test_*.gd`. Expected: all
  PASS.
- [ ] **Step 5: Commit:** "Let Scrap Arena's camera and enemies keep up with
  the new speeds (speeds 4)".

### Task 5: Benches, captures and the owner's drive

**Files:**
- Create: `projects/scrap-arena/evidence/speeds.md`
- Create: `workspace/2026-12-25_scrap-arena/captures/speeds-*.png` and
  `speeds-*.mp4`
- Modify: `docs/scrap-arena/speeds-plan.md` (ticks and Result)

- [ ] **Step 1: Benches.** Behind the gate, run the driven fight bench
  (`-- --bench=500 --bench-drive`) three times. Run the collapse bench
  (`--bench-collapse`) once. Expected: every p95 under 16.7 ms. Paste the
  raw lines.
- [ ] **Step 2: Captures.** Record the vehicle at full speed through the
  district, a full-lock turn at speed and a full-speed ram into a wall
  (`--capture … --scenario=vehicle-drive`, `ram-wall`, with `--write-movie`
  for the clips). Label them "native gameplay". Look at each one: no spin,
  no flip, no pass-through, and the camera keeps up.
- [ ] **Step 3: The owner drives it** and judges whether the speeds and
  acceleration feel right, the steering at speed is controllable, and
  ramming at speed is fun. Record their words. Retune only what the owner
  asks for, and re-run the affected tests.
- [ ] **Step 4: Close out.** Write `evidence/speeds.md`: commands, raw output,
  captures, the owner's words. Tick this plan and fill its Result. Add a
  line to the README decision log. Commit: "Close Scrap Arena's realistic
  speeds with the owner's drive (speeds 5)".

**Result:** _pending._
