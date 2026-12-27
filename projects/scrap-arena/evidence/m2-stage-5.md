# M2 stage 5 evidence: impact effects and camera shake

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Source revision: `c153899`
plus the changes of this stage; the commit that adds this file is the build the
results below describe.

Commands run from `projects/scrap-arena/game/` (the captures from the same
folder, with an absolute path), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a folder outside the
repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not shot a wall, broken a window or
watched a building fall with the effects on, nor felt the shake.

## What the stage adds

Task 5 of `<card>/m2-plan.md`: hits, breaks and falls throw effects drawn in the
cel look, and heavy strikes shake the camera without moving the aim.

- **`ImpactEffects`** (`scripts/effects/impact_effects.gd`), one per arena:
  - `on_hit(collider, hit_position, hit_normal, velocity)`, connected to the
    `hit` of every projectile system: the player's, the M1 dummy's and each
    enemy type's, made when the type first fires. Sparks from steel and from a
    robot (any `RobotBody`, and the `Debris` that comes off one), dust and chips
    from brick and concrete, shards from glass, dust from asphalt; anything
    else, such as the M1 arena's graybox, gives dust.
  - `on_piece_broken(piece)` and `on_pieces_fell(pieces)`, connected to every
    building's `piece_broken` and `pieces_fell`: a dust cloud where a piece
    broke, in its colour, with shards from each pane of glass it had; a smaller
    cloud at the foot of each piece that starts to fall. Both connect each
    falling body's `struck` to `on_struck`, fragments included.
  - `on_struck(position, damage)`: from 50 damage, dust at the strike and a
    camera shake (see the choices below).
  - `burst(kind, at, normal, burst_scale := 1.0)` and `active_count()`, as the
    brief says, and `active_count_of(kind)` for the tests.
- **The five effect scenes** (`scenes/effects/{sparks,dust,chips,shards,dust_cloud}.tscn`):
  one-shot `GPUParticles3D`, emitting only when burst.

  | Kind | Particles | Lifetime | Drawn as |
  |---|---|---|---|
  | sparks | 16 | 0.45 s | bright streaks along their paths (0.05 x 0.45 m), white to orange to nothing |
  | dust | 8 | 1.2 s | round puffs that grow and fade |
  | chips | 10 | 1.3 s | small solids that tumble, land on the ground and shrink away |
  | shards | 14 | 1.4 s | thin flat splinters, pale glass colour |
  | dust_cloud | 18 | 3.6 s | large puffs that billow out, rise a little and thin away |

- **Three effect shaders**, beyond the brief's file list:
  - `shaders/effect_puff.gdshader` (dust and dust clouds): the particle's
    colour, see-through by its alpha, lit by `cel_light.gdshaderinc`, so in the
    district a puff has the sun's hard bands (a lit top, a darker underside)
    and in the M1 arena M1's lighting.
  - `shaders/effect_chip.gdshader` (chips and shards): flat colours, lit by the
    same include, with the highlight band as strong as `shine` (0.15 chips, 0.8
    glass).
  - `shaders/effect_spark.gdshader`: unshaded and added to what is behind it,
    at energy 4, so the glow picks it up; the haze does not dim it.
- **`FallingPiece`** (`scripts/structures/falling_piece.gd`) gains the signal
  `struck(position, damage)`: once per body struck, at the middle of the
  contacts, past the same cooldown as damage, on anything it meets, the ground
  and other debris included. Only what has `take_hit` takes damage, as before.
- **`CameraRig`** (`scripts/camera_rig.gd`) gains `shake` and
  `add_shake(strength)`. The shake adds up to at most 1 and dies away to 0 in
  0.5 s from 1. It moves the view through the camera's `h_offset` and
  `v_offset`, by up to 0.22 m times the square of the shake, in a direction
  that wanders. The camera node stays where the spring arm puts it, and
  `get_aim_point` casts from where the view would be unshaken.
- **`Arena`** (`scripts/arena.gd`) makes the effects after the camera rig and
  connects them as above.
- **Dev modes** (`scripts/dev_run_options.gd`): four capture scenarios,
  `effects-wall`, `effects-glass`, `effects-sparks` and
  `effects-telegraph-dust`, for the district only. The benches also print the
  most impact effects alive at once.

### Choices and additions beyond the brief

- **Which strikes shake, and how much (the builder's call, ruling 1).** A strike
  shakes the camera from `SHAKE_FROM_DAMAGE` = 50 damage, and fully at
  `FULL_SHAKE_DAMAGE` = 300, `FallingPiece.MAX_CRUSH`, the most a strike does.
  The shake is full within 10 m of the camera, weaker
  further off, and none from 45 m. Strikes on anything count, the asphalt
  included: otherwise a building falling onto open ground would not shake at
  all. The values come from the strikes of two headless workshop collapses
  (6 s each, damage in buckets):

  | Run | Bodies | under 10 | 10 to 25 | 25 to 50 | 50 to 100 | 100 to 200 | 200 and more |
  |---|---|---|---|---|---|---|---|
  | 1 | whole pieces | 39 | 64 | 27 | 16 | 7 | 15 |
  | 1 | fragments | 631 | 7 | 0 | 0 | 0 | 0 |
  | 2 | whole pieces | 46 | 62 | 36 | 15 | 10 | 9 |
  | 2 | fragments | 465 | 14 | 0 | 0 | 0 | 0 |

  No fragment struck with even half the threshold, so rubble never shakes the
  camera; whole pieces landing hard do. The strikes of 100 and more clustered
  between 0.28 and 0.87 s after the break, the main fall. A first threshold of
  25 kept the camera shaking for 2.3 s of the first 3 in one test run; at 50,
  the test runs measured 1.1 to 1.3 s.
- **A per-frame bound on top of the per-kind cap.** Within one physics frame
  at most 24 bursts of a kind start, and at most 48 hits
  (`MAX_HITS_PER_FRAME`) are looked at; later hits in the same frame throw
  nothing, as they could only replace bursts the frame itself started. Without
  it, 500 hits in one frame would cost 12 to 25 ms of work for bursts nobody
  would see (headless, measured warm: 25 to 50 µs a hit, of which 17 µs a
  burst).
- **Every burst node is made with the arena** (24 per kind), not on first use:
  making one costs about 0.5 ms headless, so with them made on first use the
  test's first frame of 500 hits took 16 to 20 ms; made up front, 1.0 to 1.4
  ms. What that costs the arena's start is under Findings.
- **What a shot hit is the surface of the mesh under it.** The shot's path is
  cast against the piece's model (a `TriangleMesh` made once per mesh and kept
  on it), from 0.3 m before the hit to 1 m beyond, and the face it meets gives
  the surface by its material. So a shot through a window wall's opening throws
  shards from its pane, and one on the brick beside it dust and chips. A mesh
  of one surface needs no cast. Painted copies (containers, tanks, fences)
  keep their type's surface.
- **Dust draws under telegraphs.** The first `effects-telegraph-dust` capture
  showed the dust clouds hiding the siege tank's telegraph line, the design's
  anti-goal ("dust that hides the enemies' telegraphs"). The puff, chip and
  shard materials now have render priority -1. In Godot's transparent pass a
  higher priority draws on top, so telegraphs and sparks (priority 0) draw
  over the dust; the dust still hides the tank's body. Shots are solid, drawn
  before anything see-through, so a puff in front of a shot veils it as it
  veils a robot.
- **Chips and shards have no outline.** At their size the outline pass left
  only dark specks (first wall capture). They draw among the see-through
  materials, after the outline pass, in flat colours, and write depth so they
  hide each other as solids do. Chips are their surface's colour made 30%
  lighter, as a broken face is, so they show against the wall they came from.
- **Parameter names.** The brief's `on_hit(collider, position, normal,
  velocity)` and `burst(kind, position, normal, scale)` would shadow
  `Node3D.position` and `Node3D.scale`; they are `hit_position`, `hit_normal`,
  `at` and `burst_scale`. Calls by position are unchanged.
- **The ground chips and shards land on** is one `GPUParticlesCollisionBox3D`
  with its top at height 0, where both levels' floors are; they pass through
  walls.
- **The capture scenarios live in `DevRunOptions`**, as every earlier stage's
  do; it is not in the brief's file list.

## Agent checks

**RED.** `tests/test_m2_stage5.gd` written first, before any effect code:

```text
> godot --headless --path . -s res://tests/test_m2_stage5.gd
SCRIPT ERROR: Parse Error: Could not find type "ImpactEffects" in the current scope.
   at: GDScript::reload (res://tests/test_m2_stage5.gd:384)
...
ERROR: Failed to load script "res://tests/test_m2_stage5.gd" with error "Parse error".
```

Exit code 1 and 26 `SCRIPT ERROR` lines, all parse errors from the missing
`ImpactEffects` and the variables typed from it. The line numbers are those of
that first draft.

**GREEN.** On the final tree, from the full run below: exit code 0, no error
or warning.

```text
> godot --headless --path . -s res://tests/test_m2_stage5.gd
PASS  each kind is a one-shot GPUParticles3D scene in scenes/effects, idle until burst, its particles living no longer than its burst may (1.5 s for a hit, 4 s for a dust cloud); sparks draw unshaded, the others in the cel bands of cel_light.gdshaderinc (sparks 16 for 0.45 s, dust 8 for 1.20 s, chips 10 for 1.30 s, shards 14 for 1.40 s, dust_cloud 18 for 3.60 s; wrong: none)
PASS  in the district a shot's hit on a container's side, of steel, raises the count of live effects from 0
PASS  a hit throws what its surface gives: sparks from steel and from a robot, dust and chips from brick and concrete, shards from a window's glass and dust from the asphalt (a container's side (steel), a brick wall, a concrete pillar, a window wall's brick, a window wall's glass, the asphalt, the vehicle; wrong: none)
PASS  the 10 bursts of those hits are all over 2 s later (0 alive)
PASS  a burst of each kind: 5 alive, the hits' over by 1.5 s while the dust cloud lasts (0 and 1 left), and all over by 4 s, none of them still drawn (0 alive, 0 drawn)
PASS  breaking a brick wall of the workshop throws a dust cloud ([&"dust_cloud"])
PASS  breaking a window wall of the annex throws a dust cloud and its glass as shards ([&"shards", &"dust_cloud"])
PASS  every fragment of the two walls reports its strikes to the effects (0 of 34 do not)
PASS  add_shake(1.0) sets the shake at once (1.00) and it is 0 a second later (0.000), the view back in place
PASS  while it shakes the view moves 0.205 m but the camera node does not, and get_aim_point gives the same point as without shake (0.0000 m apart)
PASS  a strike under 50 damage 6 m from the camera leaves it still (0.00), so does one ten times as heavy 55 m off (0.00), and one of 150 6 m off shakes it (0.50)
PASS  in the workshop's collapse all 170 falling bodies report their strikes (0 do not): 619 in 3 s, the heaviest 300, and the camera, 19 m from the nearest, shakes up to 0.97, for 1.3 s of the 3
PASS  500 hits in one frame and 100 dust clouds leave at most 24 bursts of each kind alive ({ &"sparks": 13, &"dust": 24, &"chips": 21, &"shards": 7, &"dust_cloud": 24 }); the calls took 1.0 ms
PASS  10 frames of them fill every kind to 24 ({ &"sparks": 24, &"dust": 24, &"chips": 24, &"shards": 24, &"dust_cloud": 24 }, 120 in all), reusing the oldest, in at most 24 nodes of a kind; a frame's calls took at most 2.0 ms
PASS  all of them are over 4 s later (0 alive)
PASS  0.5 s into the workshop's collapse 170 bodies fall, 42 effects play and 1 cube fragments fly
PASS  after a restart then, the new arena has 0 effects alive, 0 falling pieces unsettled and 0 cube fragments, and the old one is gone
PASS  in the M1 arena (cel_look 0) a hit on a house pillar or the tall pillar throws dust, one on the dummy sparks, and the broken pillar a dust cloud (wrong: none; the break: [&"dust_cloud"])
m2 stage 5: PASS
```

The number of strikes, the shake's peak and how long it lasts, the effects
playing 0.5 s into the collapse and the time the calls took change from run to
run with the collapse's fall and the machine's load: other runs of the same
checks measured 729 strikes and a peak of 1.00 for 1.1 s, 40 effects, and up
to 1.4 ms and 2.7 ms for the calls. What the checks cover:

- **The scenes:** each kind loads as a one-shot `GPUParticles3D`, not emitting,
  its particles' lifetime within its burst's limit; sparks are unshaded, the
  others include the cel light.
- **Hits (brief: hits):** in the district, one hit on each surface, cast as a
  shot would come; the count back to 0 two seconds later.
- **Lifetimes:** a burst of each kind; at 1.5 s and 3 ticks the hit kinds are
  over and the dust cloud is not; at 4 s nothing is alive and no node is still
  drawn or emitting.
- **Breaks (brief: breaks):** a workshop brick wall and an annex window wall.
- **Shake (brief: shake):** with the rig no longer following the robot, so
  only the shake could move the view: the shake at once and after 1 s; the
  view moves, the camera node does not, and `get_aim_point` is the same.
- **The threshold:** a light strike near, a heavy one far, a heavy one near;
  then the workshop's collapse with the robot nearby.
- **Caps under load (Review Focus 3):** 500 `on_hit` calls in one frame over
  the surfaces above, and 100 dust clouds, for 10 frames.
- **Restart mid-collapse (Review Focus 4):** the workshop's ground pieces
  broken and a cube knocked off the vehicle; 0.5 s later the arena restarts
  through `Arena.restart`, as R does, and the test counts what is there in the
  new arena, not how the collapse fell.
- **The M1 arena:** graybox hits and a break, in M1's look.

**The checks can fail.** Each of these breaks one change on purpose, runs the
test on the final tree and puts the change back (`<scratch>/mutate.py`, the
files' checksums the same afterwards); each exits with code 1:

- **`get_aim_point` without taking the shake off:** 1 fails, `0.5161 m apart`.
- **`MAX_PER_KIND` 30:** 2 fail, `dust: 30 ... dust_cloud: 30` and `150 in all`.
- **No cast against the mesh** (every hit takes its piece type's surface): 2
  fail, `a window wall's glass gave [&"dust", &"chips"]` and `shards: 0`.
- **Expired bursts left drawn:** 1 fails, `0 alive, 5 drawn`.
- **Fragments of a broken piece not watched:** 2 fail, `34 of 34 do not` and
  `140 do not`.

**Other suites.** On the final tree, each run as
`godot --headless --path . -s res://tests/<suite>.gd`, one after the other:

| Suite | Checks passed |
|---|---|
| `test_m2_stage1` | 22 |
| `test_m2_stage2` | 24 |
| `test_m2_stage3` | 19 |
| `test_m2_stage3b` | 20 |
| `test_m2_stage3c` | 31 |
| `test_m2_stage4` | 24 |
| `test_m2_stage4b` | 19 |
| `test_mount_bench` | 16 |
| `test_stage1` | 10 |
| `test_stage2` | 26 |
| `test_stage2b` | 16 |
| `test_stage2c` | 26 |
| `test_stage2d` | 13 |
| `test_stage3` | 19 |
| `test_stage4` | 31 |
| `test_stage5` | 47 |
| `test_stage6` | 29 |

Each exits with code 0, ends with its `PASS` line and prints no failure, error
or warning; no test of the stages before was changed.
`check_physics_engine` exits with code 0 and prints only the Jolt pin-joint
warning it printed before. The import,
`godot --headless --path . --editor --quit`, exits with code 0 and prints no
error or warning. After this full run only a comment of `impact_effects.gd`
changed; the new test (18 passed) and the import ran again after it, as
clean. Runs of `test_m2_stage3c` outside this full run failed now and then, on
the code before this stage too (see Findings).

## Benches

Run in the rendered game at 1600 x 900, vsync off. Other programs kept the
machine busy while they ran (a browser, WSL, an editor and others: 47% of the
CPU, in a 5 s sample before the paired runs), so the frame times are higher
and vary more than stage 4's. To tell the load from this stage's cost, a copy
of the game at `c153899`, without this stage's changes, ran in turns with this
stage's code under the same load: "before" and "after" below. The "final" runs
ran on this stage's code before one last change, which moved the making of a
burst node into a function of its own, the same nodes made at the same moment.

**The workshop**, `godot --path . --resolution 1600x900 -- --bench-collapse`
(170 falling at most in every run):

| Run | Frames | Mean | p50 | p95 | Max | Effects alive at most | All at rest after |
|---|---|---|---|---|---|---|---|
| final 1 | 2409 | 2.170 ms | 1.853 ms | 4.793 ms | 20.510 ms | 49 of 120 | 5.22 s |
| final 2 | 4890 | 2.052 ms | 1.777 ms | 4.102 ms | 25.321 ms | 49 of 120 | 10.02 s |
| final 3 | 1944 | 2.939 ms | 2.308 ms | 7.265 ms | 40.096 ms | 49 of 120 | 5.70 s |
| before 1 | 2953 | 1.934 ms | 1.651 ms | 3.884 ms | 37.708 ms | | 5.70 s |
| after 1 | 5580 | 1.796 ms | 1.458 ms | 3.683 ms | 28.869 ms | 49 of 120 | 10.01 s |
| before 2 | 3541 | 1.614 ms | 1.367 ms | 3.172 ms | 21.236 ms | | 5.70 s |
| after 2 | 3274 | 1.903 ms | 1.201 ms | 4.916 ms | 100.864 ms | 49 of 120 | 6.22 s |
| before 3 | 3190 | 1.791 ms | 1.525 ms | 3.732 ms | 14.614 ms | | 5.70 s |
| after 3 | 3509 | 1.776 ms | 1.495 ms | 3.656 ms | 19.666 ms | 49 of 120 | 6.22 s |

The slowest frame of most runs, with the effects and without, is at the
break (0.01 to 0.04 s after it): 14.6 to 23.0 ms before, 19.7 to 40.1 ms with
the effects. In "after 2", three frames of 48.4 to 100.9 ms came 0.69 to 0.84
s after the break, during the main fall; "before 1" had one of 37.7 ms at
0.85 s. Two of the six runs on this stage's code reached the 10 s freeze of
stage 4 ("final 2" and "after 1"), and none of the three before; so did the
"after" run with 500 shots below. The earlier runs this session (see the end
of this section) reached it in two of three, stage 4's in one of three (see
Open).

**A fight in the district**, `godot --path . --resolution 1600x900 --
--bench=500 --bench-frames=12000 --enemies`: 500 shots on the player's layer
kept in flight, each new one from a random point in a random direction, so
they hit walls, the ground and the enemies many times a second, with wave 1's
three siege tanks attacking:

| Run | Mean | p50 | p95 | Max | Effects alive at most | Enemy shots, over |
|---|---|---|---|---|---|---|
| final 1 | 3.473 ms | 3.103 ms | 5.694 ms | 13.954 ms | 84 of 120 | 25, 41.7 s |
| final 2 | 4.039 ms | 3.357 ms | 8.368 ms | 16.808 ms | 87 of 120 | 30, 48.5 s |
| final 3 | 4.031 ms | 2.917 ms | 9.675 ms | 92.566 ms | 89 of 120 | 23, 48.4 s |
| before 1 | 2.624 ms | 2.324 ms | 4.526 ms | 18.675 ms | | 19, 31.5 s |
| after 1 | 5.164 ms | 4.585 ms | 10.052 ms | 40.045 ms | 89 of 120 | 38, 62.0 s |
| before 2 | 2.649 ms | 2.160 ms | 5.459 ms | 92.049 ms | | 19, 31.8 s |
| after 2 | 3.051 ms | 2.679 ms | 5.266 ms | 22.571 ms | 86 of 120 | 11, 36.6 s |

12000 frames each. This is where the effects cost most, as every hit makes
bursts: the mean is 0.4 to 2.5 ms higher than before.

**The workshop with 500 shots in flight**, `godot --path . --resolution
1600x900 -- --bench-collapse --bench=500`:

| Run | Frames | Mean | p50 | p95 | Max | Effects alive at most | All at rest after |
|---|---|---|---|---|---|---|---|
| final 1 | 926 | 5.959 ms | 4.513 ms | 12.426 ms | 33.457 ms | 105 of 120 | 5.50 s |
| before 1 | 4306 | 1.564 ms | 1.211 ms | 3.896 ms | 13.935 ms | | 6.72 s |
| after 1 | 4469 | 2.245 ms | 1.842 ms | 4.665 ms | 21.792 ms | 105 of 120 | 10.02 s |

**The M1 house**, `godot --path . --resolution 1600x900 res://scenes/arena.tscn
-- --bench-collapse` (16 falling at most in every run):

| Run | Frames | Mean | p50 | p95 | Max | Effects alive at most | All at rest after |
|---|---|---|---|---|---|---|---|
| final 1 | 1587 | 3.012 ms | 2.773 ms | 5.360 ms | 45.624 ms | 49 of 120 | 4.77 s |
| before 1 | 4091 | 1.166 ms | 1.013 ms | 2.159 ms | 13.052 ms | | 4.77 s |
| after 1 | 3629 | 1.317 ms | 1.189 ms | 2.467 ms | 9.376 ms | 49 of 120 | 4.77 s |
| before 2 | 6274 | 1.164 ms | 1.003 ms | 2.319 ms | 6.526 ms | | 7.28 s |
| after 2 | 1867 | 2.556 ms | 2.345 ms | 4.425 ms | 14.753 ms | 49 of 120 | 4.77 s |

The slowest frames are 0.47 to 0.75 s after the break, when the floors strike,
as in stage 4. "before 2", on the code before this stage, took 7.28 s to come
to rest, where every other run here and stage 4's three took 4.77 s.

The target, p95 under 16.7 ms in the workshop's collapse and in the fight, is
met in every run; the highest p95 is 12.4 ms (the workshop with 500 shots,
"final 1"). Earlier runs this session, on the code before the last changes to
the effects' look (larger sparks, lighter chips) and with the machine less
busy, measured p95 2.17 to 2.35 ms for the workshop, 4.06 to 4.47 ms for the
fight, 3.20 ms for the workshop with 500 shots and 1.69 ms for the house.

## Native captures

```text
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-5-wall.png --scenario=effects-wall --capture-frames=22
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-5-wall-broken.png --scenario=effects-wall --capture-frames=75
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-5-glass.png --scenario=effects-glass --capture-frames=22
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-5-glass-broken.png --scenario=effects-glass --capture-frames=75
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-5-sparks.png --scenario=effects-sparks --capture-frames=22
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-5-telegraph-dust.png --scenario=effects-telegraph-dust
```

Made on the code of the "final" bench runs. Each run exits with code 0 and
prints only its `capture ... saved` line (no shader, script or engine error).
In the shooting scenarios the robot fires every 6 physics frames after 30
frames of aiming, so a capture at 22 frames follows 4 shots and one at 75
follows 13, after the target has broken (90 health, 10 a shot). Seen in the
captures, from the gameplay camera behind the vehicle:

- **`m2-stage-5-wall.png`:** a ground-floor side wall of the workshop
  (`Bay1GroundWallRight0`, brick, in the sun) in front of the vehicle. At the
  crosshair, a cluster of round dust puffs, peach on their sunlit tops
  and darker red-brown below, in two flat tones with no soft gradient; through
  them a few small pale orange chips, lighter than the brick.
- **`m2-stage-5-wall-broken.png`:** the same view after the wall broke: a wider
  cloud of large puffs where the wall's middle was, and pale chips scattered on
  the asphalt at the vehicle's front right.
- **`m2-stage-5-glass.png`:** the annex's front from the yard, close to its
  window wall `WallFront1`. On the window's pane, a spray of thin
  flat pale blue shards with white highlights, and no dust: the shots hit the
  glass, not the brick around it.
- **`m2-stage-5-glass-broken.png`:** the window wall broken into tilted
  fragments, a dust cloud where it stood, and pale blue shards falling from the
  pane and scattered on the asphalt below it.
- **`m2-stage-5-sparks.png`:** the siege tank alone, not attacking, about 22 m
  away in the haze. On its front, at the crosshair, a starburst of short white
  streaks. A small yellow dot at the tank's left is there in every frame of
  the matching clip.
- **`m2-stage-5-telegraph-dust.png`:** the siege tank attacking, caught as its
  aim locks, two dust clouds risen between it and the vehicle as its telegraph
  started. The clouds hide most of the tank's body; its orange telegraph line,
  from its gun to the vehicle, draws over the dust in full and reads as clearly
  as without it. In the first capture of this scenario, before the dust's
  render priority was lowered, the clouds covered the line and only a small
  orange blob showed above them.

### Clips

```text
> godot --path . --resolution 1600x900 --write-movie <scratch>/wall-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/wall-clip-end.png --scenario=effects-wall --capture-frames=150
> godot --path . --resolution 1600x900 --write-movie <scratch>/glass-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/glass-clip-end.png --scenario=effects-glass --capture-frames=150
> godot --path . --resolution 1600x900 --write-movie <scratch>/sparks-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/sparks-clip-end.png --scenario=effects-sparks --capture-frames=90
> godot --path . --resolution 1600x900 --write-movie <scratch>/telegraph-dust-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/telegraph-dust-clip-end.png --scenario=effects-telegraph-dust
> ffmpeg -i <scratch>/<name>.avi -an -c:v libx264 -pix_fmt yuv420p -crf 26 -preset slow -movflags +faststart <card>/captures/m2-stage-5-<name>.mp4
```

Each Godot run exits with code 0 and no error. The movie writer keeps its
default size, so the clips are 1152 x 648 at 30 frames a second; each starts
with one frame at the spawn, before the scenario moves the robot.

- **`m2-stage-5-wall-clip.mp4`** (3.0 s): the camera settles on the wall, then
  a shot every 0.1 s: each hit puffs dust and throws chips, the puffs grow and
  fade, and after the wall breaks a larger cloud billows where it was.
- **`m2-stage-5-glass-clip.mp4`** (3.0 s): the same against the annex's
  window: shards spray from the pane at each hit, then the window wall breaks,
  a dust cloud rises and the pane's shards fall to the asphalt.
- **`m2-stage-5-sparks-clip.mp4`** (2.0 s): the camera settles on the siege
  tank, about 22 m off, and short white streaks fly from its front at each
  hit; at the clip's size they are small. A yellow dot at the tank's left
  stays in the same place in every frame.
- **`m2-stage-5-telegraph-dust-clip.mp4`** (1.9 s): the tank's orange
  telegraph line reaches from its gun to the vehicle; the two dust clouds
  billow up across it within a few frames, and the line stays drawn over them
  to the end, brightest in the last frames as the aim locks.

## Findings

- **Dust over a telegraph hid it** until the dust drew under the telegraphs
  (see the choices above). Godot draws see-through materials in order of
  distance, so without the render priority whatever was nearer the camera, a
  cloud or the line, won.
- **A building's collapse strikes hard many times over:** in the test's runs,
  619 to 729 strikes in its first 3 s, the heaviest at the cap of 300. Shaking
  at every strike from 25 damage kept the camera shaking most of the time;
  from 50, about a third of it, in the main fall.
- **Making a burst node the first time it is needed is slow** (about 0.5 ms
  each, headless), so the nodes are made with the arena. Doing so costs the
  district's start 13 to 14 ms in the rendered game (45 ms the first time,
  when nothing is cached yet), against 380 to 400 ms for the whole arena (800
  ms the first time); measured with a scratch script, three arenas in a row.
- **`test_m2_stage3c` is unreliable while the machine is busy, on the code
  before this stage too.** With other programs keeping the machine about half
  busy, three runs on this stage's tree gave a crash (signal 11) with 4
  failures, a pass with 3 errors, and a failure; three runs on a copy of the
  game at `c153899`, without this stage's changes, gave a crash with 2
  failures, a pass with 4 errors, and a clean pass. The errors are the same
  in both: `current_scene` is null after the key press that reloads the
  scene (`Parameter "current_scene" is null`, then `Invalid access to
  property or key 'player' on a base object of type 'Nil'` at the test's line
  119 or 262). The test waits 5 physics frames for the reload; under load the
  new scene is sometimes not there yet. It passed cleanly in the earlier full
  run of this stage (31 checks) and is not changed here.

## Open after this stage

- **Not seen by the owner.** To look at in the game: whether the effects'
  sizes and colours suit the cel look, whether the shake feels right (how
  strong, how long, from which falls), and whether a telegraph seen through
  dust is clear enough in play.
- **Chips are hard to see at range against the wall they came from,** though
  lighter than it; dust carries the hit there.
- **Dust hides an enemy's body, and veils its shots,** while its telegraphs
  draw over the dust. Whether a shot seen through dust is clear enough in
  play was not looked at.
- **Hits past 48 in one physics frame throw nothing**, and a kind's bursts
  past 24 in one frame are dropped. How often play comes to that was not
  measured; the fight bench, with 500 shots in flight, had at most 89 of the
  120 bursts alive at once.
- **Chips and shards pass through walls** and stop only on the ground; the
  ground is one box at height 0, so on a roof or a raised floor they fall
  through to the street.
- **The 10 s freeze** of stage 4 still stops a moving body now and then in the
  full workshop collapse: in two of the six bench runs on this stage's code
  and none of the three on the code before it (see the benches). This stage
  changes no force, contact or rest rule of the falling pieces; so few runs
  cannot tell chance from a cause.
- **`test_m2_stage3c`'s wait for a reloaded scene** (see Findings).
