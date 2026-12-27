# M2 stage 7 evidence: the review with the owner (part 1)

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Source revision: `eb7978b`,
the end of the final review's fixes. Task 7 changes no game code. Other
work landed on the branch while it ran; under `projects/scrap-arena/game` it
added only the R03 and R07 models in `data/models/r03` and `data/models/r07`,
which no script, scene or resource loads (`git diff --name-only eb7978b
<commit> -- projects/scrap-arena/game` lists nothing else), so every result
below describes the game of `eb7978b`.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a folder outside the
repository.

Task 7 of `<card>/m2-plan.md` asks for the design's three results: the
agent's checks pass, the behaviour is visible in the game, and the owner
accepts it after playing. This file holds the first two, Steps 1 to 3. Every
result here is an agent check or an agent's look at a capture. None is the
owner's acceptance: the owner's play test, Step 4, is still to come (see the
last section).

## Acceptance checks

| Design check | Agent check, on `eb7978b` | Visible in the game |
|---|---|---|
| The vehicle cannot turn on the spot and turns at speed | `test_m2_stage2.gd`: a second of full steer from a standstill turns it 0.00 degrees; at 70% of top speed, 44.7 degrees | `m2-stage-7-cornering.png`, `m2-stage-7-drive-clip.mp4` |
| Its wheels spin and steer | `test_m2_stage2.gd`: W spins the rear wheels; A steers the front wheels 9.3 degrees and not the rear ones; each wheel's mesh turns with its motion | `m2-stage-7-cornering.png`: the turned front wheel |
| It takes damage cube by cube like the tank | `test_m2_stage2.gd`: a 10-damage shot at the chassis side takes 1 of its 160 cubes, as for the tank | Not captured; `m2-stage-7-m1-overview.png` shows a wheel lost in play |
| Kit pieces stand and fall by the M1 rule | `test_m2_stage4.gd`: a wall on a slab on two pillars stands, and breaking both pillars drops the slab and the wall | `m2-stage-7-catwalk-falling.png`, `m2-stage-7-collapse-clip.mp4` |
| Ramming at speed damages a robot and knocks light props down; at low speed it does nothing; the ram takes less damage | `test_m2_stage6.gd`: at 2 m/s nothing happens; at 14.0 m/s the tank loses 56.0; a fence panel and a light pole are knocked down whole; the ram takes 0.15 of a blow against 0.50 | `m2-stage-7-ram-fence.png`, `m2-stage-7-ram-enemy.png`, `m2-stage-7-ram-clip.mp4` |
| A destroyed piece splits into its fragments, which come to rest as static debris | `test_m2_stage4.gd`: one body per fragment, all at rest 4.7 s after the breaks, before the 10 s limit | `m2-stage-7-fragments.png`, `m2-stage-7-wall-broken.png`, `m2-stage-7-glass-broken.png` |
| The catwalk dropped on an enemy damages it | `test_m2_stage4.gd`: the deck deals a siege tank 101 | `m2-stage-7-catwalk-falling.png`, `m2-stage-7-catwalk-fallen.png`, `m2-stage-7-catwalk-clip.mp4` |
| A wheel or track keeps working with a few cubes gone, breaks off once a section is cut; no steering without the front wheels | `test_m2_stage3b.gd`: three cubes of a slice leave a track standing and the fourth cuts it; with both front wheels gone, full steer turns the vehicle 0.00 degrees | Not captured again (stage 3b's captures) |
| Effects appear and are cleaned up | `test_m2_stage5.gd`: every kind bursts and all are over 4 s later; a restart leaves none | `m2-stage-7-wall.png`, `m2-stage-7-glass.png`, `m2-stage-7-sparks.png` |
| Every M1 check still passes | `test_stage1.gd` to `test_stage6.gd` with 2b, 2c and 2d, and `check_physics_engine.gd` | `m2-stage-7-m1-overview.png`, `m2-stage-7-m1-aerial.png` |
| Frame time meets its target in a fight and in the largest collapse, p95 under 16.7 ms | The fight, driven and collapse benches below | Measured in the rendered game at 1600 x 900 |
| The owner plays it and accepts it | Not an agent check | Pending (last section) |

## Step 1: every suite

```text
> godot --headless --path . --editor --quit
> godot --headless --path . -s res://tests/<suite>.gd
```

The import first, then each suite in its own process, one at a time, in the
order of the table. Each was run once; none needed a second run.

| Suite | Exit | Result | PASS lines | FAIL lines | Time |
|---|---|---|---|---|---|
| import | 0 | clean | - | - | 5 s |
| `test_stage1` | 0 | `stage 1: PASS` | 10 | 0 | 4 s |
| `test_stage2` | 0 | `stage 2: PASS` | 26 | 0 | 10 s |
| `test_stage2b` | 0 | `stage 2b: PASS` | 16 | 0 | 7 s |
| `test_stage2c` | 0 | `stage 2c: PASS` | 26 | 0 | 32 s |
| `test_stage2d` | 0 | `stage 2d: PASS` | 13 | 0 | 9 s |
| `test_stage3` | 0 | `stage 3: PASS` | 19 | 0 | 26 s |
| `test_stage4` | 0 | `stage 4: PASS` | 31 | 0 | 36 s |
| `test_stage5` | 0 | `stage 5: PASS` | 47 | 0 | 19 s |
| `test_stage6` | 0 | `stage 6: PASS` | 29 | 0 | 10 s |
| `check_physics_engine` | 0 | `physics_engine setting: Jolt Physics` | - | - | 4 s |
| `test_m2_stage1` | 0 | `m2 stage 1: PASS` | 22 | 0 | 7 s |
| `test_m2_stage2` | 0 | `m2 stage 2: PASS` | 24 | 0 | 12 s |
| `test_m2_stage3` | 0 | `m2 stage 3: PASS` | 19 | 0 | 4 s |
| `test_m2_stage3b` | 0 | `m2 stage 3b: PASS` | 20 | 0 | 12 s |
| `test_m2_stage3c` | 0 | `m2 stage 3c: PASS` | 34 | 0 | 16 s |
| `test_m2_stage4` | 0 | `m2 stage 4: PASS` | 28 | 0 | 70 s |
| `test_m2_stage4b` | 0 | `m2 stage 4b: PASS` | 19 | 0 | 14 s |
| `test_m2_stage5` | 0 | `m2 stage 5: PASS` | 18 | 0 | 29 s |
| `test_m2_stage6` | 0 | `m2 stage 6: PASS` | 19 | 0 | 49 s |
| `test_mount_bench` | 0 | `mount bench: PASS` | 16 | 0 | 3 s |

No log has a `FAIL`, `ERROR` or warning line, except the one warning known
since M1 in `check_physics_engine`, which prints `joint created with
non-default bias` and then:

```text
WARNING: Pin joint bias is not supported when using Jolt Physics. Any such value will be ignored. ...
   at: set_param (modules/jolt_physics/joints/jolt_pin_joint_3d.cpp:103)
```

The import picked up no new model: `game/data/models` then held only
`kit/`, `tank/` and `vehicle/`, and `git status` showed `game/` clean. Another
agent's headless Godot tests, in its own worktree, ran on the machine during
the suites; the suites do not measure time, and none failed.

## Step 2: measurements

```text
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --bench-drive
> godot --path . --resolution 1600x900 -- --bench-collapse
```

Native, windowed. Every run exits with code 0, prints `window: (1600.0,
900.0) | vsync: disabled | physics ticks: 60/s` and no error or warning line.

**The machine.** It is shared: other agents ran headless Godot tests and
benches in their worktrees, Blender builds for the bases plan, C# compiles,
and a background sync, through the whole afternoon; Windows Defender took one
to two cores throughout; and from about 17:55 a game of the owner's
(`Megabonk.exe`) was running. Before each run the runner waited until no
Blender and no Godot process but its own was running, as the brief asks,
and then for the whole machine's CPU to fall under 45% over 10 s, for at most
300 s; seven of the ten runs below started at that limit, at 54 to 98%,
and fight-2, drive-2 and fight-3 under 45%. During each run it sampled every
2 s the Godot and Blender processes not its own, and the CPU used by
everything but the run. A run counts as
quiet when no sample saw another Godot or Blender process. No window of the
owner's titled "Scrap Arena (DEBUG)" was seen (every window with that title
belonged to an agent's run, started with a script or bench options). The runner is a scratch script
(`<scratch>/bench_session.py`); its waits and samples are in `<scratch>`.

**The session, 16:54 to 18:34**, one bench after the other in turn until each
had three quiet runs. CPU of others: mean (max) over the run, in percent of
the whole machine. Times in ms.

| Run | Started | Waited | CPU of others | Quiet | Frames | Mean | p50 | p95 | Max | The bench's own lines |
|---|---|---|---|---|---|---|---|---|---|---|
| fight-1 | 16:54:18 | 310 s | 91.7% (95.3%) | yes | 12000 | 7.436 | 5.949 | **11.914** | 348.503 | effects 88/120; projectile tick mean 1.375, p95 2.105; 55 attacks in 89.2 s |
| fight-2 | 17:58:32 | 91 s | 44.6% (47.5%) | yes | 12000 | 3.011 | 2.516 | **5.317** | 23.597 | effects 85/120; projectile tick mean 0.696, p95 1.001; 21 attacks in 36.1 s |
| fight-3 | 18:10:42 | 80 s | 49.6% (57.6%) | yes | 12000 | 3.405 | 3.191 | **5.268** | 19.583 | effects 87/120; projectile tick mean 0.725, p95 1.120; 24 attacks in 40.9 s |
| drive-1 | 17:02:42 | 301 s | 94.7% (99.8%) | yes | 12000 | 4.688 | 3.290 | **10.222** | 811.169 | effects 86/120; projectile tick mean 1.127, p95 1.639; 20 attacks in 56.3 s; rams robot 19, piece 1, knocked 0, other 1; vehicle alive at the end |
| drive-2 | 17:59:28 | 0 s | 46.8% (60.5%) | **no**: Blender | 12000 | 3.231 | 2.576 | 6.443 | 29.898 | effects 85/120; projectile tick mean 0.862, p95 1.328; 14 attacks in 38.8 s; rams robot 10, piece 1, knocked 0, other 1; vehicle alive at the end |
| drive-3 | 18:18:22 | 321 s | 73.8% (95.4%) | yes | 12000 | 3.553 | 2.563 | **7.154** | 749.244 | effects 84/120; projectile tick mean 0.872, p95 1.410; 17 attacks in 42.6 s; rams robot 11, piece 2, knocked 0, other 1; vehicle alive at the end |
| drive-4 | 18:32:11 | 302 s | 88.2% (94.8%) | yes | 12000 | 5.871 | 4.254 | **10.664** | 974.679 | effects 94/120; projectile tick mean 1.168, p95 1.860; 23 attacks in 70.4 s; rams robot 16, piece 5, knocked 1, other 0; vehicle alive at the end |
| collapse-1 | 17:56:05 | 957 s | 51.0% (53.8%) | yes | 3097 | 1.846 | 1.601 | **3.709** | 20.419 | effects 49/120; most falling 170, all settled 5.70 s; slowest 20.4 ms at 0.02 s |
| collapse-2 | 18:08:26 | 373 s | 59.4% (62.0%) | yes | 2374 | 2.403 | 2.035 | **5.700** | 21.449 | effects 49/120; most falling 170, all settled 5.70 s; slowest 21.4 ms at 0.02 s |
| collapse-3 | 18:25:36 | 302 s | 87.5% (87.9%) | yes | 1006 | 5.683 | 4.651 | **11.487** | 36.979 | effects 49/120; most falling 170, all settled 5.70 s; slowest 37.0 ms at 0.03 s |

The owner's game was running through fight-2, drive-2, collapse-2 and
fight-3 and in the first 10 s of drive-3, and was seen just before
collapse-1; it was not running during fight-1, drive-1, collapse-3 or drive-4.

**drive-2 was disturbed and replaced.** A Blender build of the bases plan
(`art/r07/build_r07.py`) started while it ran: the last three of its eleven
samples, from 18:00:05 to its end at 18:00:13, saw it. Its numbers show no
spike (p95 6.443, max 29.898, within the other drive runs), but it does not
count: drive-4 replaces it. The coordinator reported a bench overlapped by an
R07 Blender run some time before 18:17; drive-2 is the only run of this pass
that met one (the second R07 build, at about 18:15, came while the runner
waited before drive-3, which started at 18:18:22 after it ended).

**Result, over the three quiet runs of each bench: p95 5.268 to 11.914 ms in
the fight, 7.154 to 10.664 ms in the driven fight, and 3.709 to 11.487 ms in
the collapse,** all under the 16.7 ms target. Each bench's highest p95 comes
from a run with the rest of the machine near 90% CPU; the runs with it near
45 to 60% give 5.3 ms in the fight and 3.7 to 5.7 ms in the collapse (no
driven run had so quiet a machine). The driven fight rams robots 11 to 19
times per run, as it drives at whichever enemy is nearest for 12000 rendered
frames, so its game time, its path and its rams differ from run to run; the
vehicle is alive at the end of every run. The collapse settles in 5.70 s in
every run, its slowest frame at the break (0.02 to 0.03 s in); none reaches
the 10 s cap, which stage 4 and stage 5 saw now and then.

**Single long frames.** The runs under the heaviest load have one frame far
above the rest: 348, 749, 811 and 975 ms (fight-1, drive-3, drive-1,
drive-4), and 371, 876 and 926 ms in the earlier runs below. The session's
runs with the rest of the machine near 45 to 60% have none above 30 ms. A
frame that long while the CPU is saturated by other processes points at the
machine rather than the game, but this pass cannot prove it; the p95 hides
them.

**Earlier runs, 14:50 to 15:55**, before the runner sampled CPU: a first
runner checked only before and after each run, then a monitor sampled the
Godot and Blender processes every few seconds. Kept as raw results; the
session above replaces them.

| Run | Quiet | Frames | Mean | p50 | p95 | Max | The bench's own lines |
|---|---|---|---|---|---|---|---|
| fight | no: another agent's Godot at its end | 12000 | 5.547 | 4.702 | 10.197 | 371.466 | effects 87/120; 41 attacks in 66.6 s |
| fight | yes | 12000 | 2.640 | 2.242 | 5.419 | 40.099 | effects 84/120; 19 attacks in 31.7 s |
| fight | no: another Godot in 3 of 6 samples | 12000 | 3.204 | 2.689 | 6.169 | 81.555 | effects 88/120; 23 attacks in 38.4 s |
| fight | no: another Godot in 3 of 5 samples | 12000 | 6.724 | 5.415 | 10.962 | 875.690 | effects 89/120; 48 attacks in 80.7 s |
| fight | no: Blender or Godot in 6 of 6 samples | 12000 | 6.290 | 5.391 | 10.294 | 119.369 | effects 88/120; 47 attacks in 75.5 s |
| fight (stopped session, 15:51) | yes, others' CPU 94.6% | 12000 | 7.398 | 4.754 | 10.434 | 925.621 | effects 85/120; 51 attacks in 88.8 s |
| drive | no: another agent's Godot at its end | 12000 | 3.761 | 2.929 | 7.737 | 48.165 | rams robot 15, piece 1, knocked 0, other 1 |
| drive | no: another Godot in 1 of 6 samples | 12000 | 3.003 | 2.522 | 5.795 | 36.980 | rams robot 11, piece 0, knocked 0, other 0 |
| drive | yes | 12000 | 2.861 | 2.410 | 5.544 | 21.972 | rams robot 11, piece 0, knocked 0, other 0 |
| drive | yes (CPU busy: projectile tick mean 1.006 ms against 0.68) | 12000 | 4.377 | 3.642 | 8.747 | 14.680 | rams robot 15, piece 1, knocked 0, other 1 |
| drive | unknown: the sampler hung | 12000 | 4.168 | 2.911 | 9.566 | 63.336 | rams robot 16, piece 0, knocked 0, other 0 |
| collapse | no: another agent's Godot exiting at its start | 2331 | 2.451 | 1.959 | 5.456 | 63.714 | all settled 5.70 s |
| collapse | yes | 2143 | 2.663 | 2.193 | 6.261 | 31.291 | all settled 5.70 s |
| collapse | yes | 3347 | 1.707 | 1.472 | 3.446 | 20.214 | all settled 5.70 s |
| collapse | yes | 1576 | 3.624 | 3.198 | 6.636 | 37.186 | all settled 5.70 s |

Every drive run ended with the vehicle alive. A second session at 15:51 was
stopped during its first driven run, which gave no result, when its runner
showed the CPU near 95% busy with other work; that is why the session above
waits for the CPU. Waits before the earlier runs ranged from none to 330 s,
for other agents' Godot runs and for Blender builds.

## Step 3: native captures

```text
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-vehicle.png --scenario=vehicle-standing
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-cornering.png --scenario=vehicle-cornering
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-wall.png --scenario=effects-wall --capture-frames=22
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-wall-broken.png --scenario=effects-wall --capture-frames=75
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-catwalk-falling.png --scenario=kit-catwalk --capture-frames=24
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-catwalk-fallen.png --scenario=kit-catwalk --capture-frames=150
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-ram-fence.png --scenario=ram --capture-frames=152
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-ram-enemy.png --scenario=ram --capture-frames=183
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-glass.png --scenario=effects-glass --capture-frames=22
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-glass-broken.png --scenario=effects-glass --capture-frames=75
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-sparks.png --scenario=effects-sparks --capture-frames=22
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-fragments.png --scenario=kit-fragments
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --capture=<card>/captures/m2-stage-7-m1-overview.png --design=4
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-district-overview.png
> godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --capture=<card>/captures/m2-stage-7-m1-aerial.png --scenario=aerial --design=4
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-district-aerial.png --scenario=aerial
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-7-look.png --scenario=look
> python <scratch>/side_by_side.py <card>/captures/m2-stage-7-look.png <card>/references/m2-look-wasteland.png <card>/captures/m2-stage-7-look-vs-reference.png
```

Each run exits with code 0 and prints, after the engine's banner, only its
`capture ... saved` line (the ram runs also their rams, the same as in stage
6: `Panel1` 143 frames in at 14.0 m/s, a blow of 14.0, and `Siegetank` 179
frames in at 14.0 m/s, a blow of 56.0). Every capture is 1600 x 900. The M1
captures name `--design=4`, the vehicle, so the same machine stands in both
levels; the district ignores the flag, as the vehicle is its default. Seen in
the captures:

- **`m2-stage-7-vehicle.png`**: the vehicle standing in the yard, from its
  front left: grey paint, the ram's teeth at its front, the gun on its roof
  turret, dirt on the wheels low down. Behind it the yard's storage tanks
  with rust patches, containers, fence panels, light poles and barriers, and
  the perimeter wall in haze under the orange sky; its shadow is purple. The
  HUD reads `Vehicle | Core 80/80 | Weapons 1 | Mobility 100% | Modules: 10
  intact, 0 working, 0 damaged`.
- **`m2-stage-7-cornering.png`**: the vehicle rolling through a left turn,
  from its front left; the front wheel, turned into the turn, shows more of
  its tread than the rear one.
- **`m2-stage-7-wall.png`** (22 frames): beyond the vehicle's turret, the
  workshop's ground-floor brick wall at the crosshair, with puffs of dust in
  flat peach and red-brown tones and chips at the hits.
- **`m2-stage-7-wall-broken.png`** (75 frames): more dust; the wall shows the
  seams of its fragments, and chips lie on the asphalt at its foot.
- **`m2-stage-7-catwalk-falling.png`** (24 frames after the break): the
  catwalk's legs leaning and breaking under dust clouds along the deck, the
  deck still near its height, the siege tank turned along the deck beneath it.
- **`m2-stage-7-catwalk-fallen.png`** (150 frames): the deck lying level on
  the tank's turret, its ends held by nothing, the legs' fragments on the
  asphalt at both ends, dust drifting.
- **`m2-stage-7-ram-fence.png`** (152 frames, 9 after the fence): the vehicle
  through the line of the west fence, the panel it struck dark beside the
  turret, the siege tank side on beyond, by the containers.
- **`m2-stage-7-ram-enemy.png`** (183 frames, 4 after the tank): the vehicle's
  front against the tank's side, a starburst of white sparks where they meet,
  dust where the panel stood, and the next panel standing alone at the gap.
- **`m2-stage-7-glass.png`** (22 frames): the annex's front from the yard,
  pale blue shards with white glints flying off the right window's pane.
- **`m2-stage-7-glass-broken.png`** (75 frames): the right window wall broken
  into tilted fragments in a dust cloud, shards falling and scattered on the
  asphalt.
- **`m2-stage-7-sparks.png`** (22 frames): the siege tank about 22 m off in the
  haze, white streaks at the crosshair on its front and a small yellow dot at
  its left, as in stage 5.
- **`m2-stage-7-fragments.png`**: the annex's window wall broken, its
  fragments at rest before it: one slab still standing with a broken top
  edge, two lying tilted on the asphalt, a thin dust cloud above; the water
  tower to the right.
- **`m2-stage-7-m1-overview.png`** and **`m2-stage-7-district-overview.png`**,
  the same view (the player's spawn, 10 shots fired): in M1 a blue-grey sky, a
  grey grid floor and flat shading, the vehicle from behind, the row of blue
  blocks, the tall pillar and the house with the red dummy. The dummy fires in
  M1, and the HUD shows a wheel lost to it: `Mobility 86% | Modules: 9
  intact`, `Dummy weapons 4`, and `Collected 4 scrap` as the vehicle picks up
  the wheel's other cubes. In the district the orange sky, haze, cel bands and
  brown outlines; containers, a storage tank, fences and barriers near, the
  workshop, catwalk and annex in the haze, the water tower on the right, and
  a puff of dust at the crosshair from the shots.
- **`m2-stage-7-m1-aerial.png`** and **`m2-stage-7-district-aerial.png`**: from
  high up, the M1 arena's grey box, the house and the vehicle in the middle;
  the whole district, washed orange by the haze at that distance.
- **`m2-stage-7-look.png`**: the vehicle in front of the workshop, from low at
  its front right, the catwalk running to the annex on the right, the ram's
  hazard stripes and teeth at the front.

### Clips

```text
> godot --path . --resolution 1600x900 --write-movie <scratch>/drive-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/drive-clip-end.png --scenario=vehicle-drive
> godot --path . --resolution 1600x900 --write-movie <scratch>/wall-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/wall-clip-end.png --scenario=effects-wall --capture-frames=150
> godot --path . --resolution 1600x900 --write-movie <scratch>/glass-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/glass-clip-end.png --scenario=effects-glass --capture-frames=150
> godot --path . --resolution 1600x900 --write-movie <scratch>/sparks-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/sparks-clip-end.png --scenario=effects-sparks --capture-frames=90
> godot --path . --resolution 1600x900 --write-movie <scratch>/catwalk-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/catwalk-clip-end.png --scenario=kit-catwalk --capture-frames=300
> godot --path . --resolution 1600x900 --write-movie <scratch>/ram-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/ram-clip-end.png --scenario=ram --capture-frames=240
> godot --path . --resolution 1600x900 --write-movie <scratch>/fragments-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/fragments-clip-end.png --scenario=kit-fragments
> godot --path . --resolution 1600x900 --write-movie <scratch>/collapse-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --bench-collapse
> ffmpeg [-ss <start>] -i <scratch>/<name>-clip.avi -an -c:v libx264 -pix_fmt yuv420p -crf 26 -preset slow -movflags +faststart <card>/captures/m2-stage-7-<name>-clip.mp4
```

The movie writer keeps its own 1152 x 648 at 30 frames a second, as in
stages 5 and 6. Each run exits with code 0. Only the ram clip is cut, from
1.6 s.

- **`m2-stage-7-drive-clip.mp4`** (5.5 s): the vehicle drives off in the yard,
  turns left, then right, and brakes, followed by the camera from its rear
  left; the storage tanks, fences, water tower and workshop pass in the haze.
- **`m2-stage-7-wall-clip.mp4`** (3.0 s): a puff of dust and chips at each hit
  on the workshop's brick wall; the wall breaks at about 1.9 to 2.1 s, its
  fragments tilt out, and by 2.6 s the wall is open on the room behind, its
  fragments at its foot. The dust stays thick to the end and hides the rest.
- **`m2-stage-7-glass-clip.mp4`** (3.0 s): shards with glints from the right
  window's pane from about 1.0 s; the window wall breaks at about 1.3 to 1.7 s
  in a dust cloud that lasts to the end.
- **`m2-stage-7-sparks-clip.mp4`** (2.0 s): the siege tank in the haze; at this
  size the sparks are small, a yellow dot at each hit.
- **`m2-stage-7-catwalk-clip.mp4`** (5.5 s): the legs break, the deck comes
  down onto the tank's turret by about 2.0 s and stays there to the end.
- **`m2-stage-7-ram-clip.mp4`** (2.4 s): the vehicle through the fence panel,
  dust where it stood, and into the tank's side with streaks of sparks.
- **`m2-stage-7-fragments-clip.mp4`** (2.8 s): the annex's window wall breaks
  at about 0.7 s, its fragments topple out and lie before it by 1.7 s.
- **`m2-stage-7-collapse-clip.mp4`** (9.7 s): the collapse bench from the
  player's spawn: the workshop's ground floor breaks, the upper storey drops
  in dust. The workshop is small at that distance.

### Rest states, and the workshop's collapse seen close

The clips of the wall and the glass end in dust, and the collapse clip sees
the workshop from the spawn, too far to see one fragment (the final review
said so of its own clip). Four stills and one clip add the rest states:

```text
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<scratch>/wall-rest.png --scenario=effects-wall --capture-frames=480
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<scratch>/glass-rest.png --scenario=effects-glass --capture-frames=480
> godot --path . --resolution 1600x900 --write-movie <scratch>/collapse-wide.avi --fixed-fps 30 -s <scratch>/collapse_view.gd -- --bench-collapse --pivot=-23,2,-37 --view=20,-10,20
> godot --path . --resolution 1600x900 --write-movie <scratch>/close-front.avi --fixed-fps 30 -s <scratch>/collapse_view.gd -- --bench-collapse --pivot=-18.4,1.0,-32.8 --view=10,-8,4.5
> ffmpeg -ss 3.5 -i <scratch>/collapse-wide.avi -an -c:v libx264 -pix_fmt yuv420p -crf 26 -preset slow -movflags +faststart <card>/captures/m2-stage-7-collapse-close-clip.mp4
> ffmpeg -sseof -0.1 -i <scratch>/<name>.avi -frames:v 1 -update 1 <card>/captures/m2-stage-7-<still>.png
```

The two rest stills were copied unchanged from `<scratch>`. `collapse_view.gd`
is a scratch probe outside the repository: it opens the district, runs the
collapse bench exactly as `--bench-collapse` does, and only moves the camera
from the player to the point given by `--pivot`, at the yaw, pitch and
distance of `--view`, with the spring arm's collision off; the player's
vehicle is hidden. Its movie frames are 1152 x 648.

- **`m2-stage-7-wall-rest.png`** (480 frames, 1600 x 900): the workshop's
  side from the vehicle, the brick wall gone from the ground floor, its
  fragments lying flat on the ground in the gap, the upper storey standing
  over it, a little dust left.
- **`m2-stage-7-glass-rest.png`** (480 frames, 1600 x 900): the annex's front
  from behind the vehicle. Through the broken window, the room's purple back
  wall and a pale panel standing tilted inside; two brick fragments lean on
  the right pillar, one on the other, their right ends against the pillar's
  face.
- **`m2-stage-7-collapse-close-clip.mp4`** (6.2 s, from just before the break):
  the workshop's front from 20 m. The ground floor breaks under dust in the
  first half second; by 1.5 to 2.0 s the upper storey has come down onto the
  ground floor's rubble; the dust thins by 3.5 s, and nothing moves in the
  last 2 s.
- **`m2-stage-7-collapse-rest.png`** (its last frame): the upper storey
  resting low and tilted on the rubble, the pillars' fragments in heaps at
  its front edge and the brick of the right bay's ground walls under its
  right end. No piece is in the air.
- **`m2-stage-7-collapse-corner.png`** (the last frame of the second run,
  4.5 m from the front right corner of the left bay): the floor slab's edge
  resting on the front right pillar's fragments, one fragment leaning
  between the slab and the upper pillar. The block under the slab's edge
  meets it with no gap, its top hidden by the slab.

### The district next to the reference render

`m2-stage-7-look-vs-reference.png` sets `m2-stage-7-look.png` beside
`<card>/references/m2-look-wasteland.png`, the render the look was matched
to, each scaled to the same height. The same in both: the orange sky, the
cracked and blotchy asphalt, dark brown outlines, hard shadows tinted purple,
and flat blotches of rust on steel. Sampled colours: the game's sky is a
little darker (top 225, 146, 94 against 237, 166, 100; horizon 242, 172, 103
against 250, 183, 107), its lit asphalt the same (69, 60, 54 against 66, 57,
52), and its shadow on the asphalt greyer (47, 40, 38 against the render's
60, 35, 36 by its truck). The differences:

- **The vehicle**: the game's clean grey vehicle with a toothed ram, against
  the render's rusty red truck with spikes and stacks. The game's reads less
  as a war machine.
- **No walker robot** stands in the game's view; the render has one.
- **The building**: the game's workshop of red brick in a concrete frame, its
  ground floor open, with a rusty steel roof and catwalk, against the render's
  plain lilac stucco building with large dark windows. The game's draws many
  more lines.
- **The framing**: in the game the sky fills the upper half with the perimeter
  wall at the horizon and a large cast shadow lies in the foreground; in the
  render the building fills the background. The game's wider camera (70
  degree field of view) makes its vehicle smaller in the frame.

### The collapses, watched for the final review's two cases

The final review asked Task 7 to watch every collapse for a fragment left
hanging in the air after what held it moved, and for a fragment frozen inside
a whole piece. What the captures and clips show, and what scratch probes
measured beside them, on the game of `eb7978b` (GDScript outside the
repository, run with `godot --headless --path . -s <scratch>/<probe>.gd`).

The check, the same in each probe, takes every settled falling body once
all are at rest and asks two things: whether its own collision shapes, moved
0.05 m down, still meet anything (if not, it hangs); and how deep it
overlaps any other body or standing piece (the deepest contact of the pair,
reported above 0.10 m). `check_scenario.gd` runs a capture scenario headless
with `--capture-frames=5000`, so it never captures, and checks at
`--check-at` physics frames:

```text
> godot --headless --path . -s <scratch>/check_scenario.gd -- --capture=<scratch>/never.png --scenario=<scenario> --capture-frames=5000 --check-at=<frames>
> godot --headless --path . -s <scratch>/collapse_check.gd -- --warmup=<120 or 60>
```

| Collapse | Watched in | Hanging | Inside another piece |
|---|---|---|---|
| The workshop's brick wall (`effects-wall`, checked at 600 frames) | `m2-stage-7-wall-broken.png`, `m2-stage-7-wall-clip.mp4`, `m2-stage-7-wall-rest.png` | None seen; measured: none of 19 fragments | None seen; measured: none |
| The annex's window wall shot through (`effects-glass`, 600 frames) | `m2-stage-7-glass-broken.png`, `m2-stage-7-glass-clip.mp4`, `m2-stage-7-glass-rest.png` | None seen; measured: none of 29 fragments | Measured: three fragments in standing walls (below) |
| The annex's window wall broken (`kit-fragments`, 400 frames) | `m2-stage-7-fragments.png`, `m2-stage-7-fragments-clip.mp4` | None seen; measured: none of 15 fragments | Measured: one fragment 0.13 m inside the standing pillar beside it |
| The catwalk on the tank (`kit-catwalk`, 400 frames) | `m2-stage-7-catwalk-fallen.png`, `m2-stage-7-catwalk-clip.mp4` | None seen; measured: none of 19 bodies while the tank stays. Once the tank goes, the deck hangs (below) | None seen; measured: none |
| The workshop's full collapse (the collapse bench) | `m2-stage-7-collapse-clip.mp4`, `m2-stage-7-collapse-close-clip.mp4`, `m2-stage-7-collapse-rest.png`, `m2-stage-7-collapse-corner.png` | None seen; measured: none of 170 | Measured: fragments inside the floors and upper pillars that fell on them (below) |

**Fragments of the annex's window wall rest inside the standing pieces
beside it.** Shot through as in `effects-glass`, the right window wall
(`WallFront1`) leaves `WallFront1Fragment7` 0.44 m and `WallFront1Fragment4`
0.25 m inside the standing `PillarFrontRight`, at its foot, and, behind the
window, `WallBack1Fragment12` 0.21 m inside the standing `WallBack0`. Broken
at once as in `kit-fragments`, the same wall leaves `WallFront1Fragment7`
0.13 m inside the same pillar. In `m2-stage-7-glass-rest.png` two brick
fragments lie against the right pillar, where the probe finds these: from
that angle their ends only look hidden in the pillar's face.

**The catwalk deck hangs once the tank under it goes.** In the catwalk
scenario's staging, with the legs broken, every body is at rest 3.10 s
later. The deck (16 x 0.5 x 3 m), standing at height 4.75 m, is frozen with
its bottom at 2.97 m, on the siege tank's top at 2.98 m: it rests on the
tank. Then:

- the tank moved 12 m away (teleported): 2 s later the deck has moved
  0.000 m, still frozen, and the first thing below its middle is the floor,
  2.97 m down. The deck hangs in the air;
- the tank's core destroyed instead (the tank freed, two salvage pieces
  left): the deck stays frozen where it was, and the first thing below its
  middle is a loose rigid body 0.99 m down;
- the tank given a target 65 m off: it drives 0.3 m in 5 s under the settled
  deck, against 22.2 m in 5 s with the legs standing. The deck, static,
  pins it in place.

This is stage 4's open item "settled debris stays where it settled even if
what it rests on breaks later", met with a robot as the support: debris
neither takes hits nor moves once frozen, so only a robot can leave or die
under it. Nothing in the captures shows it, since the tank in them neither
moves nor dies under the deck.

**In the workshop's collapse, nothing hangs, and some fragments rest inside
whole pieces.** `collapse_check.gd` breaks the workshop's ground pieces in
the district, unpushed, as the bench does, but from a physics step after
120 warm-up frames (and once after 60) rather than from a rendered frame, so
its collapse need not match a bench run's body for body. It waits until
every body is at rest and checks each of the 170 settled bodies as above.
Both runs gave the same result, at rest 6.18 s after the break, none frozen
by the 10 s cap:

- **hanging**: none of the 170;
- **overlapping by more than 0.10 m**, 10 pairs. Seven pair a fragment of a
  ground pillar or column with a whole piece that came down on it:
  `Bay0Floor` with `ShedColumnFrontRightFragment1` (0.43 m) and with
  `Bay0GroundPillarFrontRightFragment4` (0.39 m);
  `Bay0GroundPillarBackLeftFragment5` with `Bay0UpperPillarBackLeft`
  (0.39 m) and `Bay0Floor` (0.28 m); `Bay1GroundPillarBackLeftFragment5`
  with `Bay1Floor` (0.36 m) and `Bay1UpperPillarBackLeft` (0.13 m); and the
  column's fragment again with the wall `Bay0UpperWallLeft1` (0.12 m). The
  other three pair two fragments: `Bay0GroundPillarFrontRightFragment0` with
  `Bay0GroundPillarFrontRightFragment4` (0.65 m),
  `Bay0GroundPillarFrontRightFragment4` with
  `Bay1GroundPillarFrontLeftFragment0` (0.13 m), and
  `Bay1GroundPillarBackRightFragment1` with
  `Bay1GroundPillarBackRightFragment2` (0.12 m).

A falling whole piece passes through fragments (they fall on `FRAGMENTS`),
so a floor or upper pillar that comes down on a pillar's fragment still
falling settles around it, and both freeze there: the review's second case.
On screen it hardly shows: in `m2-stage-7-collapse-corner.png`, at
`Bay0GroundPillarFrontRightFragment4`'s corner, the slab seems to rest on
the rubble, and the 0.39 m of the fragment inside it is hidden in the slab.

## Open after part 1

- **The owner's play test and the close-out**, Steps 4 and 5: the questions
  are in the next section. The plan's Result line, `overview.md` and the
  README's decision log wait for them.
- **A settled catwalk deck hangs when the tank under it dies, and pins a
  live tank** (the review's first case, met through stage 4's open item on
  settled debris). Not fixed here: Task 7 changes no code. Whether it matters
  in play, where a tank pinned under the deck stays there until it dies, is
  for the owner and the controller.
- **Fragments rest inside other pieces** (the review's second case): in the
  workshop's collapse, fragments of the ground pillars inside the floor slabs
  and upper pillars that fell on them, by up to 0.43 m; at the annex, a
  window wall's fragments inside the standing pillar and back wall beside
  them, by up to 0.44 m. On screen the overlap stays hidden inside the
  bigger piece in the views taken. Not fixed here; for the controller.
- **The benches ran on a shared, loaded machine.** No other Godot or
  Blender process ran during the three counted runs of each bench, but the
  rest of the machine used 45 to 95% of its CPU, and the owner's game ran
  through some of them. Every p95 is under the target; a run on an idle
  machine would likely be lower, and would show whether the single long
  frames (up to 975 ms) come from the load.
- **The driven bench varies by design**: it renders a fixed number of
  frames, so its game time, its path and its rams differ with the frame
  time (rams of robots 11 to 19 in the counted runs).
- **The probes are scratch code**, outside the repository: their results
  are agent measurements on `eb7978b`, not suite checks, and no suite guards
  either case.
- **The sparks on a robot are small at range**: in the 1152 x 648 clip a hit
  on the tank 22 m off shows as a yellow dot.

## Owner's play test

*Pending.* Step 4 of the plan: the owner plays the district and answers two
questions.

1. **Does the game have its look,** judged in the game rather than in the
   render?
2. **Is destroying things fun?**

The earlier stages left these for the owner to look at in the same session
(see each stage's evidence, "Open after this stage"):

- **The look** (stage 3): whether the vehicle reads as a war machine in the
  cel look; the haze distances; the amount of rust on steel and dirt on the
  vehicle; whether the brightest band on robot slopes is enough of a third
  band. The differences from the reference render are named under Step 3.
- **The kit** (stage 4): whether the buildings read as the district of the
  reference, whether walls falling into their fragments look right, and
  whether the cracks read as damage.
- **The effects** (stage 5): their sizes and colours, the shake (how strong,
  how long, from which falls), and whether a telegraph seen through dust is
  clear enough in play.
- **Ramming** (stage 6): the blow against robots and walls, the cost to the
  vehicle, the speed kept through props, the shake of a ram; whether rubble
  the vehicle knocked over should stop it dead once settled; how fast a
  knocked prop flies (about 20 m/s); a ram hidden behind the vehicle, which
  shows only through the stop and the shake.
- **The wave and the vehicle** (stages 2, 3b and 3c): the handling numbers;
  whether a wheel breaking whole on one lost cube feels fair against a track
  needing a whole slice; whether wave 1 of three siege tanks feels like a run,
  the vehicle as the default with the tank on key 2, and the HUD hint;
  whether the leader is enough of a final enemy, with its orange label and
  telegraph; whether the core may stay a plain gold cube.
- **The leader's `shot_spacing`** (final review): 0.3 is a start, for the
  owner to tune.
- **Stage 4b's three changes to the M1 tests beyond ruling 4**, ratified by
  the controller and to be told to the owner (see `m2-stage-4b.md`, "The M1
  tests"): the M1 tests that build a prototype register the prototypes' module
  types themselves, as those are no longer in the game's catalog;
  `test_stage2b` gives its robot the starter's design itself, as the default
  design is now the vehicle; and `test_stage6` sorts its wave's type ids as
  `String`, as Godot orders `StringName`s by pointer and so by load order.
  None changes what a check checks.
- **The collapses** (Step 3 above): a settled catwalk deck stays where it
  settled when the tank under it dies, and pins a tank under it in place;
  some fragments come to rest partly inside other pieces, hidden there in
  the views taken.

## Owner ruling: gun cube health 60

Date: 2026-12-27. The owner found the guns too fragile ("il
cannone e' troppo fragile, si distrugge subito"). Source revision: this
change on top of `5530a88`. It changes two data files and no script and no
test.

**The cause.** A gun's health is its cube count times `cube_health`, and a
siege tank's shell deals 45 (`damage` of `heavy_cannon`). In
`robot_body.gd`, `take_hit` damages the cube the shell enters and spreads
what is left to the cubes within `HOLE_REACH` (1.5 m). Both guns were
thinner than one shell:

| Module | Cubes | `cube_health` before | Gun health before | `cube_health` after | Gun health after |
|---|---|---|---|---|---|
| `vehicle_gun` | 12 | 3.125 | 12 x 3.125 = 37.5 | 60.0 | 12 x 60 = 720 |
| `heavy_cannon` | 12 | 3.75 | 12 x 3.75 = 45 | 60.0 | 12 x 60 = 720 |

A shell of 45 equals the whole health of `heavy_cannon` and exceeds that of
`vehicle_gun`, so one shell that reached its cubes could take both guns. A
cube now holds 60, more than one shell, so a shell damages one cube and has
nothing left to spread; taking every cube of a gun needs at least 720 / 45 =
16 shells' worth of damage. Nothing else in `vehicle_gun.tres` or
`heavy_cannon.tres` changed (`git diff` shows the one `cube_health` line in
each), and the owner knows that the enemy siege tanks, which mount
`heavy_cannon`, get tougher guns as well. A probe outside the repository
(`godot --headless --path . -s <scratch>/probe_health.gd`) loaded both
resources and printed `vehicle_gun: 12 cubes x 60.0 = 720.0` and
`heavy_cannon: 12 cubes x 60.0 = 720.0`.

**The suites.** The same suites as Step 1 above, in its order, one process at
a time, each run once, on the changed data. The import was not run: a `.tres`
change needs none. No benchmark was run and no capture retaken, so Steps 2
and 3 above still describe the game before this change.

```text
> godot --headless --path . -s res://tests/<suite>.gd
```

| Suite | Exit | Final line of the log | PASS lines | FAIL lines |
|---|---|---|---|---|
| `test_stage1` | 0 | `stage 1: PASS` | 10 | 0 |
| `test_stage2` | 0 | `stage 2: PASS` | 26 | 0 |
| `test_stage2b` | 0 | `stage 2b: PASS` | 16 | 0 |
| `test_stage2c` | 0 | `stage 2c: PASS` | 26 | 0 |
| `test_stage2d` | 0 | `stage 2d: PASS` | 13 | 0 |
| `test_stage3` | 0 | `stage 3: PASS` | 19 | 0 |
| `test_stage4` | 0 | `stage 4: PASS` | 31 | 0 |
| `test_stage5` | 0 | `stage 5: PASS` | 47 | 0 |
| `test_stage6` | 0 | `stage 6: PASS` | 29 | 0 |
| `check_physics_engine` | 0 | `physics_engine setting: Jolt Physics`, then the known warning (below) | - | - |
| `test_m2_stage1` | 0 | `m2 stage 1: PASS` | 22 | 0 |
| `test_m2_stage2` | 0 | `m2 stage 2: PASS` | 24 | 0 |
| `test_m2_stage3` | 0 | `m2 stage 3: PASS` | 19 | 0 |
| `test_m2_stage3b` | 0 | `m2 stage 3b: PASS` | 20 | 0 |
| `test_m2_stage3c` | 0 | `m2 stage 3c: PASS` | 34 | 0 |
| `test_m2_stage4` | 0 | `m2 stage 4: PASS` | 28 | 0 |
| `test_m2_stage4b` | 0 | `m2 stage 4b: PASS` | 19 | 0 |
| `test_m2_stage5` | 0 | `m2 stage 5: PASS` | 18 | 0 |
| `test_m2_stage6` | 0 | `m2 stage 6: PASS` | 19 | 0 |
| `test_mount_bench` | 0 | `mount bench: PASS` | 16 | 0 |

`PASS lines` counts the lines that begin with `PASS ` (the checks), and
`FAIL lines` those that begin with `FAIL`. Each suite's counts equal its
counts in Step 1's table. No log has an `ERROR` line, and none has a warning
but the one known since M1, in `check_physics_engine`, whose log ends:

```text
physics_engine setting: Jolt Physics
joint created with non-default bias
WARNING: Pin joint bias is not supported when using Jolt Physics. Any such value will be ignored. ...
   at: set_param (modules/jolt_physics/joints/jolt_pin_joint_3d.cpp:103)
```

**Test expectations changed: none.** No suite failed, so no expectation was
touched. The six suites that name a gun (`test_m2_stage2`, `test_m2_stage3`,
`test_m2_stage3c`, `test_stage2c`, `test_stage2d` and `test_stage4`) and the
fixture `tests/fixtures/prototypes/robots/warlord.tres`, which mounts
`heavy_cannon`, passed unchanged.
