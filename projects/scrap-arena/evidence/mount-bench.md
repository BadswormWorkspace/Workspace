# Mount bench evidence: rigid plate, rotor and hinge

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on, 60 physics steps a second.
Source revision: `fb91f8b` plus the changes of this bench; the commit that
adds this file is the build the results below describe.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for the absolute path of
`workspace/2026-12-25_scrap-arena` (the bench saves a capture only to an
absolute path) and `<scratch>` for a scratch folder outside the repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not used the bench yet. The breaking
threshold above all is the agent's provisional value, not a settled one.

**Since M2 stage 4b** (`evidence/m2-stage-4b.md`) the cannon is no longer in
the game's data: it is a prototype module, kept with the prototype machines
as a test fixture at `tests/fixtures/prototypes/modules/cannon.tres`. The
bench loads that same file, the same type at the same 10 kg, in
`MountBay.register_types`, so the numbers below and the checks of
`tests/test_mount_bench.gd` are unchanged. Where this file says "the game's
cannon" or `data/modules/cannon.tres`, it describes the bench as it was
built. The mount bench is one of the files of the game folder allowed to name
a file under `tests/`.

## What the bench is

A behaviour test, in Godot, of the approved modular mount rules that the
owner's HTML bench (`docs/scrap-arena/mount-bench.html`) shows. It is not a
game feature: nothing in play uses it, and the game behaves as before (see
"The game is unchanged").

### Running it

```text
> godot --path . res://scenes/mount_bench.tscn
> godot --path . res://scenes/mount_bench.tscn -- --break-torque=1000 --impulse=60
```

The second form starts with another breaking threshold (newton metres) and
impact impulse (newton seconds). Both are also exported on the scene's root,
`break_torque` (800) and `impact_impulse` (40), to tune in the inspector. The
remaining options, `--capture=`, `--scenario=` and `--capture-frames=`, are
for the captures below and are listed at the top of
`scripts/mount_bench/mount_bench.gd`.

### The bays

Three bays side by side, in the order of their panels: **Rigid plate**
(grey), **Rotor** (orange, vertical axis) and **Hinge** (teal, horizontal
axis, end stops at ±35°). Each bay is a robot built from boxes on the game's
0.5 m grid:

- a fixed base, the game's `core` (yellow), standing for the robot's core;
- the mount on top of it: `bench_plate` or `bench_rotor`, 1 m x 0.5 m x 1 m,
  or `bench_hinge`, 1 m cubed;
- a grey support arm, `bench_arm`, 1 m x 1 m x 2 m, 4 kg;
- the game's cannon, `data/modules/cannon.tres` itself, at its real mass
  (10 kg), on the arm with its centre of mass 0.5 m or 1.5 m from the mount's
  axis.

The plate and the rotor carry the arm on top, so the rotor swings the cannon
round like a turret. The hinge carries it on its side, so the hinge raises
and lowers it like a gun's trunnion. The cannon moves along the same arm for
the two distances, so the carried mass stays 14 kg and only its distance
changes.

With **Brace** on, a violet rigid block (`ModuleType.braces`) joins the base
to the arm and bridges the mount: for the plate and the rotor, `bench_brace`,
a 1 m x 1.5 m x 0.5 m column behind the base touching the core, the mount
and the back of the arm; for the hinge, `bench_side_brace`, a 1 m x 1 m x
0.5 m block beside the base under the back of the arm.

The bench's module types live in `data/mount_bench/` and are registered for
the bench's run only (`MountBay.register_types`), so the game's catalogue
and workshop never see them.

### What each control shows

| Control | What it does and shows |
|---|---|
| Target angle, -90° to 90°, default 65° | The command for all three bays, drawn in each bay as a white line from the mount (beside the hinge, with black bars at its ±35° stops). |
| Payload distance, 0.5 m or 1.5 m | Moves the cannon along the arm in every bay. Each bay keeps its angle and speed, so a change mid-motion shows the slower response at once. |
| Reverse target | Flips the command's sign. |
| Reset bench | Back to 65° and 0.5 m, braces off, broken mounts mended, every bay at 0°. |
| Impact | Hits every cannon with the impulse at its centre of mass, along its motion and against positive angles: from the cannon's left for the plate and the rotor, from above for the hinge. The bar beside it shows the impulse and the threshold. |
| Break mount (per bay) | The mount gives way. Unbraced, the arm and the cannon come off as one falling body; braced, they stay. |
| Brace (per bay) | Adds or removes the brace. The bay is rebuilt at 0°, since the brace fits only in the design pose. |
| Readout (per bay) | `Actual x° · stop y°`: the mount's angle and where it comes to rest for this command (the command within the hinge's stops, 0° for the plate), with `braced, locked` while braced. After a break: `Support and cannon detached`, or `Mount broken · held by the brace at x°`. |
| Load line (per bay) | The load's moment of inertia about the mount's axis, the last hit's peak load as torque about that axis, and the threshold, marked provisional. |
| `t` (top bar) | Seconds since the scene started, Reset bench or the last distance change, to read the captures by. |

## How it builds on the rotor and the graph

New rules are opt-in, with defaults that keep today's behaviour.

- **`ModuleType`:** a `JointKind` (`ROTOR` by default, `HINGE`, `PLATE`), a
  `joint_axis` (zero, the default, means vertical), the motor's
  `motor_torque`, `motor_stiffness`, `motor_damping` and `bearing_friction`
  (all 0 by default), and `braces` (false by default). `yaw_limit_degrees`
  stays the joint's limit, now about its axis.
- **`RobotModule`:** `joint_transform` turns about `joint_axis()` instead of
  always the vertical; with the default axis this is the same turn as before.
  A `joint_speed` for the motor.
- **`RobotGraph`:** the joints are the graph's moving edges. `components`
  takes the joints that have given way and cuts their links to what they
  carry; a brace links across a joint (`_same_part`); `is_bridged` tells
  whether a joint's load keeps a path without the joint, which locks the
  joint. With no joint given way and no brace, which is every robot in play,
  the rule is the one before.
- **`RobotBody`:** `give_way(joint)` breaks a joint's hold without destroying
  it, and every module left with no path to the core comes off through the
  existing `_detach_modules`, as the game's `Debris`. `is_joint_locked`
  answers for a plate or a bridged joint. `aim_joints_at` still turns only
  rotors about the vertical, as every joint in play is, at its constant rate.
- **`JointMotor`** (new, pure functions): the motor that the bench drives the
  plate, rotor and hinge with.

### The motor model

- **Load inertia** about the mount's axis: for every cube carried, its mass
  times its distance from the axis squared, plus the cube's own inertia
  (mass x side² / 6).
- **Torque-limited servo with damping:** torque = stiffness x error -
  damping x speed, clipped to the motor's torque, less a viscous bearing
  friction (friction x speed), plus any hit's torque. Integrated each physics step, semi-implicit Euler.
- **Stops:** the hinge stops dead at ±35°; the rigid plate and a braced joint
  never move.
- **Bench values** for the rotor and the hinge: 100 N·m of torque, stiffness
  300 N·m/rad, damping 80 N·m·s/rad, bearing friction 1 N·m·s/rad. Chosen by the agent so
  that the 0.5 m load settles with almost no overshoot and the 1.5 m load
  visibly lags and overshoots. They are not tuned against play.
- **Impact:** the hit's force is its impulse over 0.05 s
  (`JointMotor.IMPACT_SECONDS`), applied over the next three physics steps.
  The load is that force's torque about the mount's axis, (r x F) · axis.
  When it passes the threshold, the mount gives way and what falls keeps the
  rest of the hit; otherwise the hit pushes a moving mount off its angle and
  the motor brings it back.

## Agent checks

**RED.** `tests/test_mount_bench.gd` written first, before any of the code:

```text
> godot --headless --path . -s res://tests/test_mount_bench.gd
SCRIPT ERROR: Parse Error: Identifier "MountBay" not declared in the current scope.
SCRIPT ERROR: Parse Error: Could not find type "MountBay" in the current scope.
SCRIPT ERROR: Parse Error: Static function "is_bridged()" not found in base "RobotGraph".
SCRIPT ERROR: Parse Error: Cannot find member "JointKind" in base "ModuleType".
SCRIPT ERROR: Parse Error: Too many arguments for "components()" call. Expected at most 1 but received 2.
SCRIPT ERROR: Parse Error: Could not find type "MountBench" in the current scope.
   ... (the same for every use of these)
ERROR: Failed to load script "res://tests/test_mount_bench.gd" with error "Parse error".
exit code 1
```

**GREEN.** Exit code 0, no error or warning:

```text
> godot --headless --path . -s res://tests/test_mount_bench.gd
PASS  every game module type is a rotor about the vertical with no motor and none is a brace, so the new rules are off in play (odd: [])
PASS  each bay carries the game's cannon at its real mass on its own mount: a plate, a rotor and a hinge ([["Rigid plate", 2, 1, 10.0], ["Rotor", 0, 1, 10.0], ["Hinge", 1, 1, 10.0]])
PASS  the cannon's centre of mass is 0.5 m or 1.5 m from the mount's axis, plate, rotor and hinge ([0.5, 0.5, 0.5, 1.5, 1.5, 1.5])
PASS  at equal carried mass, the cannon 1.5 m out gives the load more than twice the inertia it has at 0.5 m (Rotor 9.33 and 29.33 kg m^2, carried mass 14.00 and 14.00 kg, Hinge 9.33 and 29.33 kg m^2, carried mass 14.00 and 14.00 kg)
PASS  the same cannon responds more slowly at 1.5 m than at 0.5 m: Rotor, a 65 degree step: 90% in 0.600 s at 0.5 m and 0.850 s at 1.5 m (ratio 1.42), overshoot 1.0 and 12.2 degrees, within 2% after 0.72 and 2.77 s (ratio 3.86); Hinge, a 35 degree step: 90% in 0.533 s at 0.5 m and 0.683 s at 1.5 m (ratio 1.28), overshoot 0.0 and 0.0 degrees, within 2% after 0.63 and 0.73 s (ratio 1.16)
PASS  the hinge reaches its stops and never passes them, commanded to +-65 and +-90 degrees and hit, at both distances (worst 35.000 degrees)
PASS  the rigid plate stays at 0 degrees, commanded to 65, -90 and 90 degrees and hit (worst 0.000 degrees)
PASS  a brace bridging a rotor or a hinge locks it: the graph finds it bridged, and it holds 0 degrees for 3 s of a 65 degree command (Rotor braced 0.0 degrees, unbraced 64.7, Hinge braced 0.0 degrees, unbraced 35.0)
PASS  breaking an unbraced mount detaches its support and cannon as one piece, and leaves the base and the mount (Rigid plate: off [&"bench_arm", &"cannon"], left [&"core", &"bench_plate"]; Rotor: off [&"bench_arm", &"cannon"], left [&"core", &"bench_rotor"]; Hinge: off [&"bench_arm", &"cannon"], left [&"core", &"bench_hinge"])
PASS  the detached support and cannon fall as one rigid body, the game's Debris, keeping their types (fell 1.45 m in 1.5 s, [&"bench_arm", &"cannon"])
PASS  breaking a braced mount detaches nothing: the support and cannon stay, held by the brace, at 0 degrees (Rigid plate: 0 pieces off, held [&"bench_arm", &"cannon"]; Rotor: 0 pieces off, held [&"bench_arm", &"cannon"]; Hinge: 0 pieces off, held [&"bench_arm", &"cannon"])
PASS  the graph keeps a branch with another path to the core when its joint gives way ([[&"core", &"test_block", &"bench_rotor", &"bench_side_brace", &"bench_arm", &"cannon"]]), drops it when the brace leads nowhere ([[&"core", &"bench_rotor"], [&"bench_arm", &"bench_side_brace", &"cannon"]]), and drops an unbraced branch ([[&"core", &"bench_rotor"], [&"bench_arm", &"cannon"]])
PASS  a 40 N s hit breaks a mount whose peak load passes the 800 N m threshold, and not one it stays under or only reaches (Rigid plate 400 N m held, 1200 N m broke, 400 N m at a threshold of as much held; Rotor 400 N m held, 1200 N m broke, 400 N m at a threshold of as much held; Hinge 400 N m held, 1200 N m broke, 400 N m at a threshold of as much held)
PASS  the same impulse breaks a mount at 1.5 m before it does at 0.5 m: the smallest that breaks it at 800 N m (Rigid plate 27 N s at 1.5 m, 81 at 0.5 m; Rotor 27 N s at 1.5 m, 81 at 0.5 m; Hinge 27 N s at 1.5 m, 81 at 0.5 m)
PASS  the bench has three bays (["Rigid plate", "Rotor", "Hinge"]), a target slider from -90 to 90 at 65 degrees, payload 0.5 or 1.5 m (["0.5 m", "1.5 m"]), Reverse, Reset and Impact, and per bay Break mount, Brace and a readout (["Actual 0.0° · stop 0°", "Actual 0.2° · stop 65°", "Actual 0.2° · stop 35°"])
PASS  Reverse target flips the command ([-65.0, -65.0, -65.0]); Reset bench brings back 65 degrees and 0.5 m, takes the braces off and mends a broken mount (it read "Support and cannon detached")
mount bench: PASS
```

**The checks can fail.** Each rule was broken on purpose, one at a time, and
the file restored byte for byte afterwards:

- With no brace link across a joint (`_same_part` without its brace clause):
  `mount bench: FAIL (3 failed)`, the brace-locks, braced-break and graph
  checks (`Rotor braced 77...`, `Rigid plate: 1 pieces off, held []`).
- With the inertia ignoring distance (`load_inertia` counting only each
  cube's own inertia): `FAIL (2 failed)`, the inertia check (`Rotor 0.58 and
  0.58 kg m^2`) and the response check (`0.533 s at 0.5 m and 0.533 s at
  1.5 m (ratio 1.00)`).
- With no end stops: `FAIL (1 failed)`, `the hinge ... (worst 60.900
  degrees)`.
- With a hit that never breaks: `FAIL (2 failed)`, the threshold check and
  the 1.5-before-0.5 check (`400 N s at 1.5 m, 400 at 0.5 m`, the bisection's
  ceiling).

**One bug found by the threshold sweep.** At a threshold equal to a hit's
load, 400 N·m, the hinge broke and the plate and the rotor held: the
hinge's load came out a hair over 400 N·m in floating point. The load is
now rounded to 0.01 N·m before it is compared (`MountBay.LOAD_RESOLUTION`),
so a load that only reaches the threshold holds on every mount, and the
threshold check covers that case.

### The game is unchanged

Every existing suite, run on the final state of the code; each exits with
code 0 and ends in its PASS line, and none prints an error or a warning but
`check_physics_engine`, which prints the Jolt pin-joint bias warning it
exists to show, as in earlier stages:

```text
> godot --headless --path . -s res://tests/<suite>.gd
test_stage1           exit 0  stage 1: PASS
test_stage2           exit 0  stage 2: PASS
test_stage2b          exit 0  stage 2b: PASS
test_stage2c          exit 0  stage 2c: PASS
test_stage2d          exit 0  stage 2d: PASS
test_stage3           exit 0  stage 3: PASS
test_stage4           exit 0  stage 4: PASS
test_stage5           exit 0  stage 5: PASS
test_stage6           exit 0  stage 6: PASS
check_physics_engine  exit 0  WARNING: Pin joint bias is not supported when using Jolt Physics. [...]
test_m2_stage1        exit 0  m2 stage 1: PASS
test_m2_stage2        exit 0  m2 stage 2: PASS
test_m2_stage3        exit 0  m2 stage 3: PASS
test_m2_stage3b       exit 0  m2 stage 3b: PASS
test_m2_stage3c       exit 0  m2 stage 3c: PASS
test_mount_bench      exit 0  mount bench: PASS
```

One earlier full run of the same code had `test_m2_stage1` fail two checks,
`choosing a design in the district keeps the district` and `restarting a run
in the m1 starts it again in the m1`, while the machine was busy with other
work: that suite took 33 s, against 5 s on its own. Both checks give a scene
reload 5 physics frames. Run on its own three times, and in the full run
above, it passed; nothing the bench changes touches the arena or scene
reloading. It looks like a timing flake in that suite under load, left as it
is.

## Measurements

### Response to a step

A step from 0° to the 65° command, at 60 physics steps a second, measured by
`test_mount_bench.gd`:

| Mount | Payload | 90% of the step | Overshoot | Within 2% |
|---|---|---|---|---|
| Rotor, 65° | 0.5 m (9.33 kg·m²) | 0.600 s | 1.0° | 0.72 s |
| Rotor, 65° | 1.5 m (29.33 kg·m²) | 0.850 s | 12.2° | 2.77 s |
| Hinge, 35° (65° within its stops) | 0.5 m | 0.533 s | 0.0° (the stop) | 0.63 s |
| Hinge, 35° | 1.5 m | 0.683 s | 0.0° (the stop) | 0.73 s |
| Rigid plate | both | never moves (0.000°) | - | - |

Ratio, 1.5 m over 0.5 m: **1.42** for the rotor's time to 90% (3.86 for its
settling), 1.28 for the hinge's (1.16 for its settling). The hinge's step is
35°, not 65°: the 65° command lies past its stop, so it is measured to the
stop, where it stops dead with no overshoot. The rotor's load inertia grows
×3.14 while its time to 90% grows ×1.42: with this servo the larger
difference is in the overshoot (1.0° against 12.2°) and the settling (×3.86).

### The impact threshold (provisional)

Hit at the cannon's centre of mass along its motion, the load is
impulse / 0.05 s x distance: **10 x J** N·m at 0.5 m and **30 x J** at
1.5 m. The same load for the plate, the rotor and the hinge, since the hit
always meets the cannon along the mount's motion. The smallest impulse that
breaks a mount is threshold x 0.05 / distance.

A sweep over the real bays (a scratch script driving `MountBay`, settled at
65° before the hit; not part of the commit):

| Threshold | 20 N·s hit, 0.5 / 1.5 m | 40 N·s hit, 0.5 / 1.5 m | 60 N·s hit, 0.5 / 1.5 m |
|---|---|---|---|
| 300 N·m | held / broke | broke / broke | broke / broke |
| 400 N·m | held / broke | held / broke | broke / broke |
| 600 N·m | held / held | held / broke | held / broke |
| 800 N·m | held / held | held / broke | held / broke |
| 1000 N·m | held / held | held / broke | held / broke |
| 1200 N·m | held / held | held / held | held / broke |
| 1600 N·m | held / held | held / held | held / broke |

What the agent found sensible, at the default 40 N·s hit:

- **From 400 N·m up to just under 1200 N·m** the hit breaks the mount at
  1.5 m (1200 N·m) and not at 0.5 m (400 N·m), which is the behaviour the bench is meant to
  show. **600 to 1000 N·m** leaves a margin both ways; **800 N·m**, the
  bench's default, sits in the middle. At 800 N·m it takes 27 N·s to break a
  mount at 1.5 m and 81 N·s at 0.5 m.
- Below 400 N·m the default hit breaks every mount at 0.5 m too; at
  1200 N·m or above it breaks none at 1.5 m (checked in the scene with
  `--break-torque=1300`: `last hit 1200 N·m`, all three held).
- A hit that holds knocks a moving mount off its angle and the motor brings
  it back: at 0.5 m, 20 N·s knocks the rotor and the hinge 4.8° (back within
  1° in 0.62 s), 40 N·s 12.0° (0.75 s), 60 N·s 25.9° (0.92 s); at 1.5 m,
  20 N·s knocks them 10.7° (1.03 s) and 40 N·s, where it holds, 34.4° (1.35 s).
  The plate is never knocked.
- 800 N·m is eight times the bench motor's 100 N·m torque: a mount that
  holds far more than its motor can push. Whether that ratio is right is
  part of the open question below.

## Native captures

```text
> godot --path . --resolution 1600x900 res://scenes/mount_bench.tscn -- --capture=<card>/captures/mount-bench-motion-0.5.png --scenario=motion-0.5
> godot --path . --resolution 1600x900 res://scenes/mount_bench.tscn -- --capture=<card>/captures/mount-bench-motion-1.5.png --scenario=motion-1.5
> godot --path . --resolution 1600x900 res://scenes/mount_bench.tscn -- --capture=<card>/captures/mount-bench-break.png --scenario=break
> godot --path . --resolution 1600x900 res://scenes/mount_bench.tscn -- --capture=<card>/captures/mount-bench-braced-break.png --scenario=braced-break
> godot --path . --resolution 1600x900 res://scenes/mount_bench.tscn -- --capture=<card>/captures/mount-bench-impact-0.5.png --scenario=impact-0.5
> godot --path . --resolution 1600x900 res://scenes/mount_bench.tscn -- --capture=<card>/captures/mount-bench-impact-1.5.png --scenario=impact-1.5
> godot --path . --resolution 1280x720 --write-movie <scratch>/step.avi --fixed-fps 30 res://scenes/mount_bench.tscn -- --capture=<scratch>/step-end.png --scenario=clip
> ffmpeg -i <scratch>/step.avi -an -c:v libx264 -pix_fmt yuv420p -crf 26 -preset slow -movflags +faststart <card>/captures/mount-bench-step.mp4
```

Each run exits with code 0 and prints no error or warning. The agent looked
at every capture, and at frames sampled from the clip. Seen in them:

- **`mount-bench-motion-0.5.png`:** 0.40 s into the step at 0.5 m. The plate
  holds its cannon at 0.0°, the rotor has swung its cannon to
  43.4° and the hinge has raised its own to 27.3°, the white command lines
  ahead of both. Readouts `Actual 43.4° · stop 65°` and `Actual 27.3° · stop
  35°`, load inertia 9.3 kg·m².
- **`mount-bench-motion-1.5.png`:** the same moment at 1.5 m: the rotor at
  20.4° and the hinge at 18.4°, well behind, with the cannon visibly farther
  out on the arm. Load inertia 29.3 kg·m².
- **`mount-bench-break.png`:** 1.25 s after the rotor's Break mount. Its arm
  and cannon lie on the floor beside the base as one tumbled body; the rotor
  is dimmed to brown on the base. Readout `Support and cannon detached`, its
  Break mount button greyed. The plate and the hinge carry on (0.0°, 35.0°).
- **`mount-bench-braced-break.png`:** the same with the rotor braced: the
  violet brace column stands behind the base, the arm and cannon stay up at
  0°, the rotor is dimmed under them. Readout `Mount broken · held by the
  brace at 0.0°`, Brace on.
- **`mount-bench-impact-0.5.png`:** 20 steps after a 40 N·s hit at 0.5 m.
  All three held: `last hit 400 N·m`; the rotor has been knocked back to
  55.4° from 65°, the hinge to 25.4° from 35°, the plate is still at 0.0°.
- **`mount-bench-impact-1.5.png`:** the same hit at 1.5 m: `last hit 1200
  N·m` and all three read `Support and cannon detached`. The three arms and
  cannons are in the air, tumbling, over their dimmed mounts.
- **`mount-bench-step.mp4`:** 7.1 s, 30 frames a second, 1152 x 648 (the
  movie writer kept Godot's default window size, as in M2 stage 2). The step
  at 0.5 m: the rotor and the hinge swing up and settle, the rotor at 65.1°
  by 1.5 s. Then the bench resets to 0° with the cannon at 1.5 m and steps
  again: at 0.43 s the rotor is at 19.0° against 45.3° before, it is past
  the command at 74.6° at 1.53 s and is back at 65.4° by 3.70 s.

## Decisions taken while building it

- **The hinge carries its arm on its side**, at its own height, so it
  pitches the cannon up and down like a gun's trunnion, beside the base and
  clear of it through ±35°.
- **One arm for both distances**, with the cannon moved along it, so the
  carried mass is the same at 0.5 m and 1.5 m and only the distance changes.
  Its cubes weigh 0.25 kg each to keep the cannon the main load.
- **One Impact button hits all three bays** with the same impulse, so the
  three mounts compare side by side.
- **A brace is bench-made.** It fits only in the design pose, so toggling it
  rebuilds the bay at 0°; and it cannot break.
- **The bench's types stay out of `data/modules/`**, registered for the
  bench's run only, so the game's catalogue does not list them.

## Open after this bench

- **The impact threshold is provisional.** 800 N·m, and the 0.05 s contact
  time that turns an impulse into a force, are the agent's model values. The
  sweep above shows where the bench behaves sensibly, not what the game
  needs: what a hit in play delivers (a rocket, a ram, a fall), how strong a
  mount should be against its motor, and whether a plate, a rotor and a hinge
  should differ are all unmeasured.
- **Only the torque about the mount's axis is a load.** A hit across the
  axis, a pull along it, or a bending moment on a plate does not count, and a
  free mount does not yield along its axis.
- **No gravity on the hinge.** The cannon's weight does not pull the hinge
  down or load it; the motor holds any angle for free. With gravity, the arm
  and the cannon would load the hinge with about 167 N·m with the cannon at
  1.5 m and about 69 N·m at 0.5 m, against the motor's 100 N·m: more than the
  motor at 1.5 m.
- **The brace cannot break, and fits only at 0°.**
- **The game does not use any of it.** `aim_joints_at` still turns rotors at
  a constant rate with no inertia, and does not honour a brace lock; no
  module in play is a hinge, a plate or a brace.
- **The motor's numbers are the agent's.** 100 N·m, 300 N·m/rad, 80 N·m·s/rad
  and 1 N·m·s/rad were chosen for a readable difference between the distances, not
  measured against play.
- **The hinge's layout is the agent's.** It carries the arm on its side, as
  an elevation trunnion; a hinge that carries its load on top and nods it
  forward would load differently.
- **Not the owner's acceptance.** The owner has not used the bench.
