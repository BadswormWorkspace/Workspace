# M2 part 1 evidence: the final review's fixes

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics. Source revision: the fixes below, committed as
`5c2e2ab` (I1, M2, M1), `b16a9c6` (I2, I3) and `95a986a` (M3) on top of
`0c68304`. They were measured on `cce3440` plus these changes before
committing; `0c68304`, committed meanwhile by another agent, changes nothing
under `projects/scrap-arena/game/`. Every result describes that code, except
the RED runs, made on `cce3440` with only the new tests copied in, and the
scratch probes, named where they are used.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a folder outside the
repository. The final review is `.superpowers/sdd/m2-plan/final-review-report.md`
(I1 to I3 and M1 to M3 below are its findings); its scratch folder is not part
of the repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not rebuilt the tank in the workshop,
watched the workshop fall or met the leader since these changes.

## What changed

| Finding | Cause | Change |
|---|---|---|
| I1 | `Workshop._mount_for_face` gave a module set on a joint's top the joint's design cell as its mount. The tank's turret ring's design cell, `(-2, 3, -2)`, is one its cubes do not fill, and `DesignRules` finds a mount by an occupied cell: "no joint to mount it on". | It returns the cell pointed at, `_beside - _normal`, a cube of the joint (`scripts/workshop/workshop.gd`). |
| I2 | A fragment jammed in debris is flipped between two poses every tick by the solver's overlap correction. Its pose turns 0.1 to 0.65 rad per 0.5 s window, so the one-window rule (`turned < 0.1`) misses it, and its spin hovers about `REST_SPEED`, so the velocity rule's timer resets every few ticks. Only `MAX_FALL_SECONDS` stopped it. | A third rest rule for fragments (`scripts/structures/falling_piece.gd`): in place for `STILL_WINDOWS` = 2 windows in a row, each with moved < `REST_SPEED * REST_SECONDS` (0.1 m), the spin integrated over the window < `JAMMED_SPIN * REST_SECONDS` (0.25 rad/s, so 0.125 rad), and linear speed < `REST_SPEED` at the window's end, whatever the pose turned. |
| I3 | `Building._fall_way` drew the fall way of an unpushed piece with room on both sides from the global RNG (`free.pick_random()`). | Such a piece falls away from the middle of the building as built (`_built_box`, the box round every piece added), +x or +z when it stands within `ON_MIDDLE` = 0.05 m of the middle (`scripts/structures/building.gd`). No RNG. |
| M1 | The scene-reload checks waited 5 physics frames for `reload_current_scene()`, which swaps the scene at the end of an idle frame. | They wait for `process_frame` until `current_scene` is a new `Arena`, at most `RELOAD_FRAMES` = 60 frames (`tests/test_m2_stage1.gd`, `tests/test_m2_stage3c.gd`). |
| M2 | `tank_leader.tres` had `shots_per_weapon = 2` with `shot_spacing = 0.0`: both shells left in one tick, on one line. | `shot_spacing = 0.3`, the Warlord fixture's value. **The owner tunes this value at Task 7.** |
| M3 | The fight bench left the player standing, so it measured no driving and no ramming. | `--bench-drive` (`scripts/dev_run_options.gd`, header documented): `BenchDriver` (`scripts/bench_driver.gd`, from the review's scratch `ram_driver.gd`) drives the player's vehicle at the nearest enemy, backs out when stuck, keeps its cubes alive and counts the rams; the report adds them. Task 7 Step 2 in `<card>/m2-plan.md` now runs it as well. |

Beyond the review's text:

- **I2: the reviewer's candidate was refined, not shipped as is.** The
  candidate (in place two windows in a row with a low end speed, whatever it
  turned) also froze fragments still toppling over: see "I2" below. The spin
  bound is what separates the two.
- **I1's test also puts the heavy cannon back.** The turret cannot come off
  while the cannon is on ("it holds 1 other module"), so the test takes the
  cannon off first and puts both back, the cannon from the turret's front.
- **M3: `--bench-drive` alone, or on a design that is not a car, stops with
  a message** (exit 2), as the other modes do when a need is unmet.

## Tests added or changed

RED ran on a `cce3440` copy (`<scratch>/fix/head`) with the new test files
copied in; GREEN on the fixed code. The tests are agent checks.

```text
> godot --headless --path . -s res://tests/test_m2_stage3c.gd
> godot --headless --path . -s res://tests/test_m2_stage4.gd
> godot --headless --path . -s res://tests/test_m2_stage1.gd
```

| Test (file) | RED on `cce3440` | GREEN |
|---|---|---|
| `_check_the_workshop_puts_a_gun_back_on_its_joint`, tank (`test_m2_stage3c`) | FAIL: "answers: OK, OK, no joint to mount it on, it does not link to the core" (cannon off, turret off, turret refused, so the cannon has nothing to link to) | PASS: "answers: OK, OK, OK, OK", the turret and the cannon back at their cells, both on the turret ring |
| the same, vehicle (`test_m2_stage3c`) | PASS (its turret's origin is one of its cubes, as the review said) | PASS: the gun back on the vehicle turret's top, on the turret |
| `_check_the_leader_is_the_tank_at_level_3`, now with `shot_spacing` (`test_m2_stage3c`) | FAIL: "two shots a weapon 0.00 s apart" | PASS: "0.30 s apart" |
| `_check_the_leader_fires_its_two_shells_apart` (`test_m2_stage3c`): the district's leader, staged, fires; the ticks of its `shot_fired` are recorded | FAIL: "0.00 s apart, its type's shot spacing of 0.00 s (2 shots)" | PASS: "0.30 s apart, its type's shot spacing of 0.30 s (2 shots)" |
| `_check_a_jammed_fragment_comes_to_rest` (`test_m2_stage4`): the workshop's ground floor broken after the bench's warm-up and in its order (from a node's `_physics_process`, the arena's last child), the review's two jamming fall ways forced with pushes; every body rests before the cap | FAIL on the first set: "all at rest 10.00 s later ... the slowest, Bay0GroundPillarBackLeftFragment5, at 10.00 s"; the second set passed | PASS: at rest 8.47 s and 7.00 s after the break; the slowest bodies are roof beams |
| `_check_the_workshop_falls_the_same_way_every_time` (`test_m2_stage4`): two unpushed collapses, each in a new district; the three walls with room both ways fall away from the workshop's middle, the same way both times, and every body rests before the cap | FAIL: first collapse Back0 +z, Back1 -z, Right0 -x; second Back0 +z, Back1 -z, Right0 +x | PASS: both Back0 -z, Back1 -z, Right0 +x; at rest 6.20 s and 4.90 s after the break |
| M1's reload waits (`test_m2_stage1`, `test_m2_stage3c`) | PASS (the flake needs load; no RED to show) | PASS |

What these tests do not pin:

- **The jam test's jammed fragment is not the review's.** In a fresh
  process at the bench's warm-up, the forced fall ways jam
  `Bay0GroundPillarFrontRightFragment4` (masks 1 and 2 below). Inside the
  test process, after the earlier checks, the first set jams
  `Bay0GroundPillarBackLeftFragment5` instead and the second jams nothing:
  something of the earlier districts carries over in the process, most
  likely the physics engine's state. The test still fails on `cce3440` and
  passes on the fix.
- **Two collapses in one process are not frame for frame the same** (6.20 s
  and 4.90 s above), for the same reason, so the I3 test pins the fall ways
  and the rest before the cap, not the rest times. In separate processes the
  unpushed collapse is identical (see I3).

## I2: the rest rule

### The forced outcomes

The workshop has three ground walls whose fall way `_fall_way` chooses
(`Bay1GroundWallBack0`, `Bay1GroundWallBack1`, `Bay1GroundWallRight0`). A
scratch probe forces each of the eight combinations with pushes (bit 0 to 2
of the mask set means -z, -z, -x), breaks the ground floor in the bench's
order after 120 physics frames and records every body's rest
(`<scratch>/fix/xp_fix_collapse.gd`, copies of the game in
`<scratch>/fix/head_i` for `cce3440` and `<scratch>/fix/work_k` for the fix,
both with a print of which rule settled each body):

```text
> godot --headless --path . -s res://tests/xp_fix_collapse.gd -- --mask=<0..7> --bench-order --warmup=120 --out=<scratch>/fix/<copy>_mask<m>.txt
```

| Code | Last rest, masks 0 to 7 (s) | At the 10 s cap | Settled above 0.25 m/s | Spinning above 0.25 rad/s at rest | New rule's rests |
|---|---|---|---|---|---|
| `cce3440` | 7.75 / 10.00 / 10.00 / 5.68 / 6.20 / 5.68 / 6.70 / 5.20 | masks 1 and 2: `Bay0GroundPillarFrontRightFragment4` | 2, 4, 1, 2, 3, 3, 2, 4 (21) | 11, 9, 10, 15, 9, 15, 14, 7 (90) | |
| review's candidate (scratch) | 9.30 / 6.45 / 5.17 / 5.10 / 4.65 / 5.53 / 6.53 / 6.17 | none | 3, 2, 1, 2, 3, 3, 3, 6 (23) | 14, 9, 10, 14, 12, 19, 14, 13 (105) | 5, 5, 5, 5, 8, 11, 3, 4 |
| **fix** | **4.65 / 6.45 / 5.68 / 5.68 / 5.17 / 5.68 / 6.70 / 5.17** | **none** | 2, 3, 1, 2, 3, 3, 2, 8 (24) | 11, 8, 10, 15, 9, 15, 14, 10 (92) | 1, 2, 1, 0, 2, 0, 1, 1 |

The review counted 38 bodies settling above 0.25 m/s on `cce3440` over the
eight runs; recounted from the review's own logs and from these runs, it is
21. The candidate's rest times above are the review's.

**No body comes to rest above 0.25 m/s through the new rule**: it needs the
linear speed under 0.2 m/s at the end of both windows. Every rest above
0.25 m/s, on `cce3440` and on the fix, comes from the one-window rule, which
is unchanged. Mask 7's 8 against 4: the four extra are fragments that moved
0.4 to 1.3 m in their previous window and landed on the window's end
(`Bay1GroundPillarBackRightFragment2` at 0.83 m/s, for example). The fix's
run parts from `cce3440`'s at its first new-rule rest, 1.03 s, so the later
bodies meet different debris.

### Does it freeze a fragment still tumbling?

Each body the new rule settled, compared with the same body's rest pose on
`cce3440`. Up to the new rule's first rest the two runs are the same run, so
the first body of each mask is a true counterfactual; later ones meet
diverged debris (`<scratch>/fix/cmp_k.py`):

| Mask | Body | Fix: rest at | On `cce3440`: rest at, by | Pose difference |
|---|---|---|---|---|
| 0 | Bay1GroundWallBack1Fragment10 | 1.03 s | 2.07 s, window rule | 0.086 m, 12.1° |
| 1 | Bay1GroundWallBack1Fragment4 | 2.07 s | 2.58 s, window rule | 0.018 m, 3.9° |
| 1 | Bay0GroundPillarFrontRightFragment4 | 3.62 s | 10.00 s, **cap** | 0.077 m, 32.5° (a pose it flipped through) |
| 2 | Bay0GroundPillarFrontRightFragment4 | 3.62 s | 10.00 s, **cap** | 0.049 m, 22.0° (the same) |
| 4 | Bay1GroundWallBack0Fragment15 | 1.55 s | 1.98 s, speed rule | 0.048 m, 7.8° |
| 4 | Bay0GroundPillarBackLeftFragment5 | 4.13 s | 6.20 s, window rule | 0.014 m, 11.2° |
| 6 | Bay0GroundPillarBackLeftFragment5 | 4.13 s | 5.17 s, window rule | 0.009 m, 0.9° |
| 7 | Bay1GroundWallBack1Fragment10 | 1.03 s | 1.55 s, window rule | 0.030 m, 3.2° |

The review's candidate, measured the same way, froze fragments that were
still toppling. In masks 4 and 5 the foot fragments of the right walls
(`Bay1GroundWallRight0` and `Right1`, fragments 13, 14, 17 and 18) rested at
1.03 s with 0.34 to 0.56 rad/s of spin; on `cce3440` they went on 0.29 to
0.48 m and 49 to 72° and rested 1.4 to 2.9 s later. Evaluated over the window
logs of the eight `cce3440` runs (`<scratch>/fix/rules.py`), the candidate
would settle 17 bodies early that went on more than 0.15 m or 20°; with the
spin bound at 0.12 to 0.15 rad per window, none, and both jams are still
caught (12 early rests at 0.15, 7 at 0.12; the first body that went on
appears at 0.16). In the two windows before the candidate rests them, the
jammed fragment's spin integral is at most 0.110 rad (mask 1) and 0.117 rad
(mask 2); each of the 17 that went on has a window of 0.155 to 0.266 rad.

**A second sample**, the same eight outcomes broken in one loop instead of
the bench's order (no `--bench-order`):

| Code | Last rest, masks 0 to 7 (s) | At the cap | Settled above 0.25 m/s | New rule's rests |
|---|---|---|---|---|
| `cce3440` | 4.63 / 6.18 / 5.55 / 5.15 / 6.50 / 6.75 / 5.48 / 7.73 | none | 3, 5, 3, 2, 2, 3, 3, 1 (22) | |
| fix | 4.02 / 6.18 / 5.55 / 5.15 / 5.15 / 6.75 / 5.48 / 4.63 | none | 3, 5, 3, 2, 2, 3, 3, 1 (22) | 1, 0, 0, 1, 1, 0, 0, 2 |

Its new-rule rests against `cce3440`: three within 0.06 m and 16.5°, and two
further off, both jammed fragments on `cce3440` (window logs,
`XP_WINLOG=1`):

- **Mask 7, `Bay1GroundPillarBackRightFragment2`**: rests at 4.65 s; on
  `cce3440` it stayed within 0.015 to 0.068 m per window from 4.13 s while
  its pose turned 0.08 to 0.59 rad per window on 0.045 to 0.073 rad of spin,
  until the window rule caught it at 7.75 s, 34.3° from the fix's pose.
- **Mask 4, `Bay0GroundPillarFrontRightFragment4`**: rests at 3.10 s, 1.43 m
  up. On `cce3440` it was jammed the same way from 2.58 s (0.02 to 0.06 m,
  0.13 to 0.36 rad of pose, 0.06 to 0.07 rad of spin per window); then
  from 4.65 s it crept 0.06 to 0.13 m per window and moved 0.6 m in the
  window to 6.2 s, 0.22 m of it down, resting at 6.52 s 0.93 m from the
  fix's pose. A fragment frozen in its jam stays there even when what held
  it moves later, as any settled body does (`settle()` makes it static).

**Why it is not a weaker rule.** Turning by an angle needs at least that
much spin integrated over time, so a body whose spin integral is under
0.125 rad in each of two windows has turned under 0.25 rad by its motion in
that second, whatever the solver did to its pose; it also moved under 0.1 m
in each window and is under 0.2 m/s at the end. The velocity rule asks for
under 0.2 m/s and 0.2 rad/s on every tick of 0.5 s; the new rule asks for
about the same on average over 1 s.

**Rejected on the way:** the same end-speed bound added to the one-window
rule too (it would answer the ledger's "end-of-window low velocity guard" for
that rule) made masks 0, 4, 5 and 7 reach the cap
(`Bay1GroundPillarBackRightFragment5`, `Bay0GroundPillarFrontLeftFragment5`).
The one-window rule is unchanged.

### A native collapse

```text
> godot --path . --resolution 1600x900 -- --bench-collapse            (three times)
> godot --path . --resolution 1600x900 --write-movie <scratch>/fix/collapse-clip.avi --fixed-fps 30 -- --bench-collapse
```

| Run | Frames | Mean | p50 | p95 | Max | Most falling | Effects at most | All at rest after |
|---|---|---|---|---|---|---|---|---|
| 1 | 1243 | 4.592 ms | 3.825 ms | 10.785 ms | 44.590 ms | 170 | 49 of 120 | 5.70 s |
| 2 | 1297 | 4.401 ms | 3.726 ms | 7.837 ms | 30.882 ms | 170 | 49 of 120 | 5.70 s |
| 3 | 1560 | 3.656 ms | 3.226 ms | 7.125 ms | 32.689 ms | 170 | 49 of 120 | 5.70 s |

The three runs come to rest at the same 5.70 s; Task 5's recorded 5.22,
10.02 and 5.70 s. The slowest frames are at the break (0.03 to 0.04 s). The
frame times are higher than stage 5's on the same machine (p95 3.2 to
7.3 ms): Blender, run by another agent, and other Godot processes were
running during these runs (seen with `tasklist`). They are not Task 7's
numbers.

The clip is 1152 x 648 (`--write-movie` keeps the default window size), 30
frames a second; the break comes at 4.0 s, after the 120 warm-up frames, and
the bench reported rest after 172 rendered frames, 5.73 s of game time.
`<card>/captures/m2-final-fixes-collapse.png` crops the workshop out of eight
of its frames:

- **3.9 s**: the workshop stands, two storeys, the ground floor's pillars
  and walls whole.
- **4.2 to 4.5 s**: dust bursts along the ground floor; the upper storey is
  still level.
- **4.9 s**: the upper storey has dropped about a storey and leans, its right
  end higher; a dust cloud over it.
- **5.5 to 6.5 s**: it lies on the ground floor's rubble, leaning; fragments
  at its foot; the dust thins.
- **8.0 and 9.6 s**: the same picture: nothing moves. Frame to frame, the
  crop changes by 0 to 29 of its 33,000 pixels from 7.0 s (the dust fading)
  and by 0 to 2 from 9.0 s: no fragment shakes.

At this distance a single fragment's jitter would be hard to see, so the
frame differences are the better check; a close view is still open.

## I3: the fall way

The unpushed workshop collapse, the same probe without a mask, in separate
processes:

```text
> godot --headless --path . -s res://tests/xp_fix_collapse.gd -- --mask=-1 --bench-order --warmup=<60|120|200> --out=<scratch>/fix/k_unpushed_<run>.txt
```

| Run | Warm-up | Fall ways | Last rest | Output file's MD5 |
|---|---|---|---|---|
| a | 120 | Back0 -z, Back1 -z, Right0 +x | 5.68 s | 3e7ae480a9bdd8b6aa79ef4c1d717110 |
| b | 120 | the same | 5.68 s | the same |
| w60 | 60 | the same | 5.68 s | the same |
| w200 | 200 | the same | 5.68 s | the same |

Every body's rest tick, speed and pose are the same in the four files. That
is mask 3's outcome, which reached no cap on `cce3440` either (5.68 s), and
the native bench's three 5.70 s above.

**The catwalk check** (`tests/test_m2_stage4.gd`,
`_check_the_catwalk_falls_on_an_enemy`) is untouched by the new tie-break: a
probe (`<scratch>/fix/xp_catwalk.gd`) shows each leg has room only towards the
catwalk's middle (`CatwalkLegWest`: +x free, -x not; `CatwalkLegEast` the
reverse), so each falls inwards, as on `cce3440`, and the deck lands on the
siege tank beneath: 4605 to 4504 health, the deck dealt 101, in the probe on
the fix and in the suite's check on both revisions. The check still means what it says; the legs
themselves strike nothing.

## M2: the leader's shells

The new check stages the district's leader alone, lets it fire, and records
the physics tick of each `shot_fired`: two heavy cannon shells 18 ticks
(0.30 s) apart, against 0 on `cce3440`. Every leader check of
`test_m2_stage3c` passes.

## M3: the driven fight bench

```text
> godot --headless --path . -- --bench=500 --bench-frames=900 --bench-drive
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --bench-drive
> godot --headless --path . -- --bench-drive
> godot --headless --path . res://scenes/arena.tscn -- --bench=10 --bench-drive
```

| Run | Frames | Frame time mean / p50 / **p95** / max | Rams (robot, piece, knocked, other) | Effects at most | Projectile update p95 | Enemies |
|---|---|---|---|---|---|---|
| headless (dry run) | 900 | 8.491 / 5.496 / 26.763 / 94.531 ms | 4, 0, 0, 0 | 83 of 120 | 4.077 ms | 3 alive, 2 shots |
| **native 1600 x 900**, vsync off | 12000 | 5.672 / 4.277 / **11.302** / 205.774 ms | **21, 0, 0, 0** | 87 of 120 | 1.771 ms | 3 alive at the end, 28 attacks and 28 shots over 68.1 s |

The player's vehicle was alive at the end of both. p95 is under the
16.7 ms target. The review's scratch driver measured 6.970 ms and 13 robot
rams natively on the same machine; this run had Blender and other Godot
processes beside it, as the collapse runs did. The vehicle rammed robots
only: no building piece and no prop in this run. The last two commands stop
with exit 2: "--bench-drive drives the fight bench: give
--bench=<projectiles> too" and "--bench-drive needs a design on wheels: the
district's first, or --design=4 in res://scenes/arena.tscn". The native run
was made before `--bench-drive` counted as a mode on its own (the change that
lets the first of those messages show); with `--bench` given, the run's path
is the same.

## Agent checks: the full suite

Import, then each suite in its own process (`<scratch>/fix/run_suite.sh`):

```text
> godot --headless --path . --editor --quit
> godot --headless --path . -s res://tests/<suite>.gd
```

| Suite | Exit | Result | Warning or error lines |
|---|---|---|---|
| import | 0 | | 0 |
| `test_stage1`, `test_stage2`, `test_stage2b`, `test_stage2c`, `test_stage2d`, `test_stage3`, `test_stage4`, `test_stage5`, `test_stage6` | 0 each | PASS each | 0 each |
| `check_physics_engine` | 0 | "physics_engine setting: Jolt Physics", "joint created with non-default bias" | 1: the known Jolt pin-joint bias warning |
| `test_m2_stage1`, `test_m2_stage2`, `test_m2_stage3`, `test_m2_stage3b`, `test_m2_stage3c`, `test_m2_stage4`, `test_m2_stage4b`, `test_m2_stage5`, `test_m2_stage6` | 0 each | PASS each | 0 each |
| `test_mount_bench` | 0 | PASS | 0 |

No FAIL line in any log, and no flake to re-run. `test_m2_stage3c` was run
once more after a doc comment was added to it during the run: exit 0, PASS,
no warning.

## Open

- **The leader's `shot_spacing` = 0.3 is a start, not a tuned value**: the
  owner tunes it at Task 7.
- **Ledger line 163 is answered for the new rule only.** The one-window rule
  still compares the window's ends; guarding it the same way brought back
  the cap in four outcomes. Its fast rests stay at `cce3440`'s level (21 and
  24 in the bench-order sample, 22 and 22 in the other).
- **A jammed fragment rests in its jam pose**, which may be a tilted one
  (the solver flips it between two), and stays there if the debris round it
  moves later.
- **The spin bound's margin**: the jammed fragments measured reached 0.117 rad
  per window against the bound's 0.125; the first fragment that would be
  frozen while still moving on appears at 0.16. Two samples of eight
  outcomes, one building.
- **One quirk of the one-window rule, left as it is**: `Quaternion.get_angle()`
  returns 0 to 2π, so a small turn whose quaternion product has a negative w
  reads as nearly 2π (seen once, 5.893 rad) and fails `turned < 0.1`.
- **Not looked at closely**: a jammed fragment on screen, before or after.
  The clip shows the workshop from the spawn, too far to see one fragment.
- **The same 5-physics-frame reload wait is in `tests/test_m2_stage2.gd`**
  (around line 316); not in the review's list, not changed.
- **`_scatter_rubble`** (the M1 house's graybox rubble) still uses the
  global RNG for its scatter; the house breaks into rubble, not fragments, and
  is outside the review's finding.
- **Task 7 Step 2's numbers are still to be taken** on a quiet machine,
  three runs each, with the driven bench among them.
