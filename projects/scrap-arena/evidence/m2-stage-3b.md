# M2 stage 3b evidence: wheels and tracks that break by sections

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on.
Source revision: `5c2e4a7` plus the changes of this stage; the commit that adds
this file is the build the results below describe. The toughness follow-up (its
own section below) was made on `fb91f8b`, with Task 3c's `018298d` already in;
the commit that records it is the build its results describe, and the results
in the other sections were re-run on that build where they print the number.

Commands run from `projects/scrap-arena/game/` (the captures from
`projects/scrap-arena/`, as `game`), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena`.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not shot a wheel or a track in the game
yet.

## What the stage adds

Design goal 8 (`<card>/m2-design.md`): wheels and tracks are tough, keep
working by the usual states with a few cubes gone, and break at once, whole,
when the missing cubes cut a section across them.

- **`ModuleType.section_axes`** (`Vector3i`, Locomotion group, in module
  space). Each 1 marks an axis whose coordinate identifies a section: the
  cubes that share it form one. Zero, the default, leaves a type to its states
  alone. `track.tres` is `(0, 0, 1)`: the four cubes at one point of its length
  are a slice. `wheel.tres` is `(0, 1, 1)`: it is one cube wide, so each of
  its five cubes is a section. Only these two types set it (a check lists
  every type in the catalogue).
- **`RobotModule.is_cut()`.** True when `section_axes` is not zero and every
  cube of the type that falls in some section is gone. A section is found from
  `Cube.offset`, the cube's cell in module space, so a module that faces
  another way is cut by the same cubes.
- **`RobotBody.damage_cube`.** After a cube breaks off, a module that
  `is_cut()` counts as `DESTROYED` whatever share of its cubes is left: it
  emits `module_state_changed(module, DESTROYED)` and goes through
  `_destroy_module` like a module that fell below its damaged threshold, so
  its remaining cubes come off as one piece of scrap (`scrap_detached`), loose
  modules come off as debris and mobility is worked out again. Nothing else in
  that path changed.
- **`WheelMotion.has_steering_wheels(robot)`.** True while a wheel ahead of the
  centre of mass is left: the same test `update` uses to pick the wheels it
  steers. `PlayerRobot._drive_car` steers only when it is true. When it is
  false it passes steer input 0 and also sets the steering angle to 0 at once,
  so a vehicle that loses its front wheels in the middle of a turn goes
  straight from the next tick, instead of easing the angle out at 120 degrees
  a second (which, measured, turned it a further 1.3 degrees).
- **Toughness.** `cube_health` of `track.tres` and `wheel.tres` goes from
  5.625 to **30.0**. Stage 3b first set 15.0; the owner raised it to 30 after
  the review (see "Follow-up: toughness 30").
  - It is 4.8 times the chassis's 6.25 (the brief asks for at least twice, and
    at least 11.25), 3.4 times the armour, glacis and ram's 8.75, and above the
    turret ring's 11.25 and the generic core's 10.
  - The cannons deal 10: where a chassis cube goes with one hit, a wheel's or a
    track's takes three on the same cube (the first leaves it at 20; the check
    for it prints `20.00 of 30.00 health left`). The siege tank's shell does
    45: one cube and 15 more into the next nearest.
  - It is a number to try by playing; see Open.
- **Dev run scenarios** for the captures (`scripts/dev_run_options.gd`):
  `vehicle-wheel-off` and `enemy-track-cut`.

### Not changed

- **The enemies' and the player's tank use the same rule** with no code of
  their own: it is in `RobotBody`. Enemy vehicles do not exist yet (design goal
  9: they come with an AI that drives like a car), so the steering rule has
  only the player's vehicle to act on.
- **No M1 check needed changing,** at 15 or at 30. None pins a track's health
  or how a track breaks: `test_stage2c` and `test_stage2d` mention the track in
  their lists of the tank's modules and check its drive speed and model, and
  the M1 suites that fight the siege tank (`test_stage4` to `test_stage6`) pass
  unchanged. There is nothing to record as the owner's decision under goal 8
  beyond the rule and the number themselves, which change the M1 siege tank's
  tracks as the owner asked.

## Agent checks

**RED.** `tests/test_m2_stage3b.gd` written first, before any of the code:

```text
> godot --headless --path . -s res://tests/test_m2_stage3b.gd
SCRIPT ERROR: Parse Error: Cannot infer the type of "three_lost_survives" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/test_m2_stage3b.gd:168)
SCRIPT ERROR: Parse Error: Static function "has_steering_wheels()" not found in base "WheelMotion".
   at: GDScript::reload (res://tests/test_m2_stage3b.gd:222)
   ... (the same at lines 223, 229, 231 and 233)
ERROR: Failed to load script "res://tests/test_m2_stage3b.gd" with error "Parse error".
exit code 1
```

The first error is the missing `is_cut()` (it leaves a value untyped); the
engine stops at the first few errors, `section_axes` among the ones it did not
print.

**GREEN.** Exit code 0, no error or warning:

```text
> godot --headless --path . -s res://tests/test_m2_stage3b.gd
PASS  only the track (a slice across its length) and the wheel (a row across its width) break by sections ({ &"track": (0, 0, 1), &"wheel": (0, 1, 1) })
PASS  a wheel is cut by the loss of any one of its 5 cubes, whichever way it faces (20 of 20)
PASS  a track is cut by the loss of the four cubes of any one of its 12 slices, and not by three of them (48 of 48 cut)
PASS  a module with no section axes is never cut, however few cubes it has left (1 of 160, 1 of 32)
PASS  a wheel's and a track's cubes have at least twice the chassis's health and at least 11.25 (wheel 30.000, track 30.000, chassis 6.250)
PASS  a track that loses one cube in each of four slices is working, not cut and not destroyed, and the tank still moves (44 of 48 cubes, mobility 1.00 of 1.00)
PASS  most of a track's cubes gone but none of its slices, it is damaged by the usual states and still drives (23 of 48 cubes, mobility 1.00)
PASS  three cubes of a slice leave the track standing, the fourth destroys it at once (states ["WORKING", "DESTROYED"])
PASS  the 44 cubes it had left come off as one piece of scrap (1 pieces, 44 cubes)
PASS  the tank's mobility drops, and it still has its other track (0.86 of 1.00)
PASS  a cannon shot of 10 only dents a wheel's cube, where it would take a chassis cube (20.00 of 30.00 health left)
PASS  a wheel that loses one cube is destroyed at once and its other 4 cubes come off as scrap, for each of the 4 wheels (4 did)
PASS  with every wheel off the vehicle's mobility is 0 (1.00 before)
PASS  a robot has steering wheels while a wheel ahead of its centre of mass is left, and the tank has none ({ "whole": true, "tank": false, "rear off": true, "one front off": true, "both fronts off": false })
PASS  with both front wheels destroyed, a second of full steer at 7.0 m/s turns the vehicle 0.00 degrees
PASS  with both front wheels lost in the middle of a turn, it goes straight at once: a second more of full steer at 8.7 m/s turns it 0.00 degrees
PASS  with one front wheel left it still steers: a second of full steer at 7.0 m/s turns it 27.1 degrees
PASS  the player's vehicle loses a wheel with the cube at its hub and collects its other 4 cubes as scrap (0 to 4)
PASS  an enemy siege tank whose track is shot through one slice loses that track, as scrap to salvage, and drives on its other (mobility 0.87 of 1.00)
PASS  and with a slice of the other track gone too it has no drive left, still alive (mobility 0.00)
m2 stage 3b: PASS
```

What the checks do, where it is not in their names:

- **The rule alone** (checks 2 to 4) runs on `RobotModule` objects with no
  scene, facing each of the four horizontal ways.
- **Not cut / damaged** (6 and 7): the tank in a test world loses one cube in
  each of four slices, then three of the four cubes in seven more slices:
  with every slice standing, 23 of 48 cubes left puts it in `DAMAGED` by the
  usual share rule, not cut. Mobility stays 1.00 there: with both tracks the
  tank's drive is above what it needs, so the share is clamped at 1.00 (with
  one track gone it is 0.86).
- **Cut** (8 to 10): three cubes of one slice leave the track standing with
  no scrap; the fourth destroys it. The states emitted are `WORKING` for the
  first cube and `DESTROYED` for the last. One `Debris` is made, of 44 cubes
  and no module type, and the tank's mobility goes from 1.00 to 0.86.
- **Steering** (14 to 17) runs in the district on the real `PlayerRobot`: W
  for a second, then A held for a second, with the wheels lost before, or 15
  ticks into the turn. Yaw is measured from the moment of the last loss.
- **The enemy** (19 and 20), in the M1 arena: the siege tank is staged as
  `test_stage4` stages it, with its attacks off. A real projectile of 300
  damage is fired from 6 m to the tank's left, across the centre of one slice
  of its left track at the height of its lower row of cubes. A shot's damage
  that is left after its first cube goes on to the nearest cubes (`take_hit`),
  so 300 is ten cubes at 30 health. The track is gone, one piece of scrap is
  added to the arena's salvage, mobility goes from 1.00 to 0.87 and the tank is
  alive. Then the four cubes of one slice of the other
  track are removed with `damage_cube`, and mobility is 0.

**The checks can fail.** Each of these breaks one change on purpose, runs the
final test and puts the change back:

- **`damage_cube` without the `is_cut()` test:** 8 checks fail: the 44-cube
  scrap never appears (`0 pieces`), the wheels stay (`0 did`), the player's
  scrap stays at `0 to 0`, and the tank's and the enemy's mobility stay 1.00.
- **No snap of the steering angle to 0** (the steer input is still 0):
  one check fails, `with both front wheels lost in the middle of a turn ... turns
  it 1.34 degrees`.
- **`has_steering_wheels` replaced by `true`:** two checks fail, the vehicle
  turning 16.5 degrees with both front wheels destroyed and 16.6 degrees when
  they were lost in the middle of a turn.

**Every earlier suite, exit code 0 each, no error or warning, run on the final
tree** (the import first: `godot --headless --path . --editor --quit`, exit
0, no warning):

- `tests/test_m2_stage1.gd` (22 checks, `m2 stage 1: PASS`)
- `tests/test_m2_stage2.gd` (24, `m2 stage 2: PASS`), with its
  `with its front left wheel destroyed, it still drives ... and steers on the
  other` check passing as before: one front wheel is enough to steer
- `tests/test_m2_stage3.gd` (19, `m2 stage 3: PASS`)
- `tests/test_stage1.gd` (10), `test_stage2.gd` (26), `test_stage2b.gd` (16),
  `test_stage2c.gd` (26), `test_stage2d.gd` (13), `test_stage3.gd` (19),
  `test_stage4.gd` (31), `test_stage5.gd` (47), `test_stage6.gd` (29), each
  ending `stage N: PASS`
- `tests/check_physics_engine.gd`, exit 0. Its output is the one warning it
  exists to provoke (`Pin joint bias is not supported when using Jolt
  Physics`, the same line as in `stage-0.md`).

No M1 suite and no earlier M2 suite changed.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/m2-stage-3b-wheel-off.png --design=4 --scenario=vehicle-wheel-off
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/m2-stage-3b-track-cut.png --scenario=enemy-track-cut
```

The district is the project's main scene. Each run exits with code 0 and
prints no error. Run again on the final tree, each image came out nearly the
same: the wheel-off one differs from the saved one only inside a 58 by 133
pixel box (where the scrap lies), the track-cut one across the frame by a
small shift (I did not look into why). Seen in the captures:

- **`m2-stage-3b-wheel-off.png`:** the vehicle standing in the yard, seen from
  its front left, 14 physics frames after its front left wheel lost the cube at
  its hub. The arch of the near front wheel is empty and dark; the wheel at the
  rear of that side is on. The middle of the screen says
  `Collected 4 scrap`, and the status line reads `Mobility 86%` and `Modules: 9
  intact`: the vehicle picked up the wheel's other four cubes as scrap, as it
  does with anything within 2.5 m, which is the next tick for its own wheel.
- **`m2-stage-3b-track-cut.png`:** the siege tank on the left of the picture,
  driving away to the left, 100 physics frames after four lost cubes cut one
  slice of its left track. Its left side shows the plain hull and its skirts
  with no track under them. To the right the track lies on the road where it
  came off, a whole track with a one-slice gap in the middle, a few small
  fragments in the gap, and the yellow salvage marker above it. The scenario
  hides the robot and sends it far ahead so the tank has somewhere to drive;
  the camera stands on the tank's left, looking at the scrap and at the tank.
  This one is in the district, with the starter as the player's robot.

A first attempt at the second capture froze the tank beside its scrap: the
track lying 0.35 m outward of the hull read as a track with a gap in it, still
fitted (see Findings), so the scenario lets the tank drive on and leave it
behind. The status line in that capture is the hidden robot's (starter, core
80/80).

## Findings

Seen while making the captures and the checks, with scratch scripts outside the
repository that are gone now. None is fixed here.

- **Scrap that comes off a vehicle at rest stays in its arch.** A wheel
  that breaks at a standstill leaves its other four cubes as a ring round the
  empty hub. Measured in the district with the arena's pickup switched off,
  the piece's centre stayed within 0.04 m of the hub for the 316 physics
  frames I watched (a little over 5 s), at speeds of 0.05 m/s or less: it does
  not fall or roll away. The vehicle's own pickup takes it the next tick in
  the game, so it never shows there, and an early capture attempt that held
  the scrap showed the ring still in its arch. Scrap that
  nothing picks up, such as an enemy vehicle's, would stay in the arch the
  same way. A track's scrap is freer: it came to rest about 0.35 m outward of
  where the track was and stayed put while the tank drove on at 4.8 m/s (the
  capture shows it).
- **A wheel's scrap keeps the wheel's motion.** The Task 2 note, that a
  wheel's mesh is drawn off its collision boxes by the wheel's motion, does
  affect how a wheel comes off, now that it always comes off whole. The mesh
  follows the wheel's spin and steer; the colliders do not, and the debris
  keeps both. Measured at the moment the front left wheel broke at 8.4 m/s,
  12 ticks into a left turn: the debris's mesh was turned 30.3 degrees about
  the axle and 13.6 degrees about the vertical from its boxes (the boxes are
  unturned). At a standstill the motion is the rest pose and nothing shows,
  which is the case in the capture; I made no capture of a wheel lost at
  speed, and did not measure the 0.15 m offset the note gives.
- **A track reaches `DAMAGED` only by damage spread over its whole length.**
  Twelve slices need at least 12 of its 48 cubes, which is the damaged share
  (a quarter) exactly, so whichever way the cubes are lost, a slice goes empty
  at or before the share where the usual states would destroy the track. The
  states still decide `WORKING` and `DAMAGED`; the cut decides when it is
  destroyed, never later than the share rule would.
- **One shell does not cut a track.** Measured in the M1 arena at 15 per cube
  (stage 3b as first committed), one siege tank shell (45) across the centre
  of a slice of the left track took 3 of its 48 cubes and left the track
  standing and `WORKING`. Repeated shots along that same line did nothing: the
  line passes through the gap into the hull. Cannon shots of 10 on the same
  line took cubes in their first three shots only (one dent, then two cubes
  gone, 48 to 46), then nothing, for the same reason. The shots of the
  follow-up measurement are re-aimed at a standing cube of the slice each time
  (see the follow-up). The check's 300-damage shot is a test device, not a
  weapon that exists.
- **The enemy siege tank backs away from a robot that gets within 18 m,** and
  approaches one farther than 26 m; this is its existing behaviour
  (`preferred_range` 22, `range_slack` 4 in `siege_tank.tres`). The capture
  scenario therefore sends the hidden robot far ahead, so the tank drives on
  with its other track.

## Follow-up: toughness 30

**Why it changed.** The review of stage 3b pointed out that at 15 per cube a
whole wheel broke with less damage than before the section rule, and a track
slice with far less than a track used to take. The owner decided on 30 per
cube for both (design goal 8, commit `fb91f8b`). Only the number and the test's
shell strength changed: `cube_health` in `data/modules/wheel.tres` and
`track.tres` (15.0 to 30.0), and in `tests/test_m2_stage3b.gd` the strength of
the slice-cutting test shell (`SLICE_SHOT_DAMAGE` 150 to 300, to stay ten cubes
at the new health). The toughness check needed no change: 30 is at least twice
the chassis's 6.25 and at least 11.25.

**Damage to break one, least possible, before and after.** Before the rule a
module was destroyed once under a quarter of its cubes was left; with the rule
one cube of a wheel, or the four cubes of a slice of a track, is enough.

| | Before the rule (5.625 per cube) | Stage 3b as first committed (15.0) | Now (30.0) |
|---|---|---|---|
| A whole wheel | 22.5 (4 of 5 cubes; 1 left is 0.2 of the wheel) | 15 (one cube) | 30 (one cube) |
| A track | 208.1 (37 of 48 cubes; 11 left is 0.23 of the track) | 60 (a slice of 4) | 120 (a slice of 4) |

The before column is worked out from the share rule in `RobotModule.state()`
(destroyed below `damaged_threshold` 0.25) and the old cube health. The figures
for the rule are the least damage that breaks one, with every point of it going
into the cubes of one section; damage that spreads over other cubes takes more
before it empties a slice.

**Siege shells to cut a track.** The shells (45 each) are real projectiles in
the M1 arena at a staged siege tank with its attacks and movement off, each
aimed from 6 m at the centre of a standing cube of one slice of its left track
(the first in cell order, so a cube that is still there), with the track's
`cube_health` set for the run. The count is shells until the track comes off:

```text
cube health 15.0, slice 6: track gone after 2 shells
cube health 15.0, slice 0: track gone after 2 shells
cube health 30.0, slice 6: track gone after 4 shells
cube health 30.0, slice 0: track gone after 4 shells
```

(A scratch script outside the repository, not kept. Shells fired along one
fixed line cut nothing after the first: see Findings.) At 30 a wheel's cube
takes one shell (45 is more than 30) and three cannon hits of 10.

**Checks, re-run on the follow-up tree**, each exit code 0, no error or
warning, no check failing:

```text
> godot --headless --path . --editor --quit
> godot --headless --path . -s res://tests/<suite>.gd
```

for `test_m2_stage3b` (`m2 stage 3b: PASS`, with `wheel 30.000, track 30.000,
chassis 6.250`, `20.00 of 30.00 health left` and the enemy check's `mobility
0.87 of 1.00` as before), `test_m2_stage1`, `test_m2_stage2`, `test_m2_stage3`,
`test_m2_stage3c` (Task 3c's, landed in `018298d`), every M1 suite
(`test_stage1`, `test_stage2`, `test_stage2b`, `test_stage2c`, `test_stage2d`,
`test_stage3`, `test_stage4`, `test_stage5`, `test_stage6`) and
`tests/check_physics_engine.gd`, which prints only its known `Pin joint bias is
not supported when using Jolt Physics` warning.

**M1 tests changed: none.** No M1 check depends on a track's or a wheel's
health, so none needed the owner's-decision note under goal 8.

## Choices made in this stage

- **30.0 for both types,** the owner's number (15.0 in the first commit of the
  stage), as above and in the follow-up.
- **A cut is checked in `damage_cube`, not in `RobotModule.state()`.** `state()`
  runs often (bonuses, the HUD, every module each tick) and stays a function of
  the share of cubes; the cut is found once, when a cube is lost, and routed
  through the existing destroy path, as the brief says.
- **The steering angle goes to 0 at once** when the last front wheel goes,
  rather than easing out at `CarHandling.STEER_RATE` (120 degrees a second).
  The brief says the vehicle with no front wheel left goes straight; easing
  would not, and the in-turn check shows the difference (1.34 degrees with the
  snap removed, 0.00 with it).
- **The capture scenarios** hide the robot for the track-cut one, and leave the
  vehicle's pickup alone in the wheel-off one, as the game has it.

## Open after this stage

- **Not seen by the owner.** For the owner to look at:
  - whether 30 is the right toughness: how many cannon shots a wheel or a
    track takes in play (3 hits of 10 on one cube of a wheel; 4 aimed siege
    shells for a track, see the follow-up), and whether a wheel breaking whole
    on one lost cube feels fair against a track needing a whole slice;
  - whether the vehicle without its front wheels, going straight, reads as
    intended;
  - how a lost wheel looks when the vehicle is moving fast (the mesh keeps its
    spin and steer for as long as it takes to be picked up or to settle).
- **The two findings above** (scrap wedged in an arch when nothing picks it up,
  and the debris mesh off its boxes by the wheel's motion) are left for a later
  task: they matter for enemy vehicles, whose scrap the player does not pick up
  at once, and for any look at a wheel lost at speed.
- **Enemy vehicles** do not exist yet (design goal 9), so the no-steering rule
  has been checked on the player's vehicle only.
