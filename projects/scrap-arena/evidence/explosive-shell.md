# The tank's explosive shell (#243)

2026-12-31, development machine, Windows 11, Godot 4.8
(`4.8.stable.official.6b1d9928d`). Branch `243-explosive-shell`, from `65fe337`
of `concept/scrap-arena`. Plan: `docs/scrap-arena/explosive-shell-plan.md`.
Every number below is the outcome of the pass it stands in.

Headless commands run from `projects/scrap-arena/game/`, with the console
executable of Godot 4.8 as `godot`.

## The blast

`Explosion` is the rule, `Reaction` its numbers, `Reactor.blast_at` what it does
to a level. At the end of this task nothing in the game called it.

```
godot --headless --fixed-fps 60 --path . -s res://tests/test_blast.gd
```

- **`test_blast.gd` passes.** It was written first and failed on the missing
  classes. It counts the cubes a line crosses on its own, by sampling the line,
  and compares every cube's loss with that.
- **The whole suite passes,** 53 files of 53, at a fixed 60 frames a second with
  the runner of #244, which was not on this branch then.

Three things the plan left open, as built:

- **A loose body is pushed by where its centre of mass is.** A big slab whose
  edge alone is in the radius is not pushed; its cubes there are damaged.
- **The push is added to the speed the engine has,** not applied as an impulse.
  A part that splits off in the same batch then flies off with it.
- **A line that runs exactly between two cubes crosses neither,** as the plan's
  rule says (a cube only touched does not count). It needs the line within 1 mm
  of the seam all the way, so it takes a robot, the wall and the shell on the
  same line of the grid. The first staging of the check behind a wall was such a
  case, and was moved.

## The cannon

Every shot of `heavy_cannon` is a hit of 22.5, then a blast of 22.5 at its
centre over 2 m that pushes loose bodies at 4 m/s. The numbers are the weapon's
data, so the player's tank, the siege tank and the leader fire the same shell.

```
godot --headless --fixed-fps 60 --path . -s res://tests/test_explosive_shell.gd
godot --headless --fixed-fps 60 --path . -s res://tests/test_cubes_split.gd
```

`test_explosive_shell.gd` was written first and failed on the missing members.
It passes, and so does the whole suite, 54 files of 54 at a fixed 60 frames a
second.

### Beside the trial of #235

One shell on a piece, and shells at one place until it is cut:

| | #235's script | In the game |
|---|---|---|
| Brick wall, a cube's centre | 5 cubes, 1.5 m wide and high | the same |
| Brick wall, towards a corner | 4 cubes, 1.0 m wide and high | the same |
| Steel column | cut by 1 | the same |
| Concrete pillar | cut by 3 | the same |
| Water tower leg | cut by 4 | the same |

A direct hit takes from the tank and the vehicle the health and the number of
cubes that one hit of 45 took, from four sides.

### Cut times

`_check_each_weapon_cuts_a_column` aims anew before each shot. Before is commit
`82709d4`, run in the same way:

| Column | Before | Shells |
|---|---|---|
| `concrete_pillar` | 3 | 3 |
| `water_tower_leg` | 4 | 3 |
| `catwalk_leg` | 5 | 5 |
| `steel_column` | 1 | 1 |

The water tower leg now takes one shot fewer than plan 1b's lower bound of 4,
which counted damage on one layer of cubes. The likely reason, not measured, is
that the blast also wears the layers beside it, and the shots that follow find
them worn. It is still within the
cannon's band of 2 to 4 shots. The catwalk leg was over the band already.

### Near misses

- A shell on the ground 1 m from the vehicle's side takes 6.5 from it. The plan
  worked out about 11. The distance counted is along the line to the machine's
  middle (the chains plan's rule), which from the ground is longer than 1 m.
- A tank that fires into a wall 1 m ahead of its muzzle takes 5.7. At 3 m it
  takes nothing.

### Checks rewritten

Both by the plan's Global Constraints, for D2:

- **`test_fire_signal.gd`**: the damage each projectile was made with is its hit
  and its blast. It compared the hit alone with the weapon's damage.
- **`test_cubes_split.gd`**, `_check_each_weapon_cuts_a_column`: each weapon
  fires its hit and its blast. It fired one hit of the whole damage.

### Its look

A blast now has a size: a shell's is drawn 0.4 as big as a barrel's, with the
sound and the shake in proportion. Up to 8 are drawn at once.

## The gate

### Captures

`tests/capture_explosive_shell.gd`, native at 1600 x 900, the same script on
`65fe337` (before) and on this branch. In
`workspace/2026-12-25_scrap-arena/captures/`:

- `explosive-shell-wall-0.15s.png`: a shell of the player's tank on a brick wall
  of the workshop.
- `explosive-shell-wall-3s-near.png`: its hole 3 s after, five cubes in a cross.
- `explosive-shell-barrel-0.15s.png`: a barrel's blast at the same place, for the
  size. The shell's reads clearly smaller.
- `explosive-shell-under-fire.png`: the vehicle under fire from two siege tanks,
  before on the left and now on the right, at the same four moments.

They showed two defects, corrected with a check each:

- **The smoke stayed over the enemies for 3.6 s,** where the dust of a hit is
  gone in 1.2 s. A shell's blast now lasts 1.2 s at most
  (`ImpactEffects.SHELL_SECONDS`), and the last pair of the capture is clear on
  both sides.
- **The hole was full of its own fragments.** The chains plan sends them away
  from the centre, which for the cubes beside the point struck is into the wall:
  1 s after eight shells, 32 of 40 were still there. A shell's now fly along the
  shot, as those of a hit do, and 4 of 40 are.

### The waves

`ammo_bot.gd` (#198) on `65fe337` and on `5f9234a`, headless. "2" is a run lost
in the third wave after clearing two; the time is the first wave's end.

| Design, aim, policy, seed | Before | With the shell |
|---|---|---|
| vehicle, core, circle | won | won |
| vehicle, core, dodge | 1 | 1 |
| vehicle, sweep, circle 1, 2, 3 | 1, 1, 1 (40.8, 40.6, 44.8 s) | 1, 1, 1 (40.1, 40.6, 46.9 s) |
| vehicle, sweep, dodge 1, 2, 3 | 1, 1, 0 (54.1, 157.6 s, not cleared) | 1, 1, 0 (44.8, 144.6 s, not cleared) |
| tank, core, circle | won | won |
| tank, core, dodge | won | **2** |
| tank, sweep, circle 1, 2, 3 | 1, 2, 2 (71.2, 97.6, 66.3 s) | 2, 2, 2 (64.0, 79.3, 65.6 s) |
| tank, sweep, dodge 1, 2, 3 | 2, 2, 2 (68.6, 92.8, 54.4 s) | 2, 2, 2 (67.1, 73.0, 54.4 s) |

A bot that aims at the core plays the same run with any seed, so the tank's one
loss was tried again with the player's start moved to the side, eight places
from 1 m left to 1 m right:

| Won, of 8 starts | Before | With the shell |
|---|---|---|
| tank, circle | 7 | 6 |
| tank, dodge | 7 | 6 |
| vehicle, circle | 6 | 5 |
| vehicle, dodge | 0 | 2 |

One run turns on small things in both versions. These are too few to tell a
small change of difficulty from chance; they show no large one. For a player who
sweeps, the tank's first wave ends as soon or up to 20 s sooner.

### Frame time

RTX 4070, i7-12700K, 1600 x 900, no vsync, the machine quiet as
`cubes-stage-2/gate_runs.ps1` asks. Three runs each on **`251067f`**, the code
that merges; the rows "before" are on `65fe337`.

| Run | p95 of each, ms | Longest frame of each, ms |
|---|---|---|
| Fight: `--bench=500 --bench-frames=12000 --enemies` | 4.7, 4.0, 4.8 | 28.9, 7.5, 64.3 |
| Fight, before | 4.8, 4.9, 4.6 | 33.2, 9.8, 14.4 |
| Drive: `--bench=500 --bench-frames=12000 --bench-drive` | 4.8, 4.9, 5.0 | 11.5, 43.1, 61.4 |
| Collapse: `--bench-collapse` | 3.5, 3.7, 3.2 | 20.9, 19.4, 19.4 |
| Shells: `bench_explosive_shell.gd` | 2.8, 2.4, 2.9 | 31.5, 19.9, 20.6 |
| Shells, before, two runs | 2.3, 2.3 | 16.2, 15.5 |

Every p95 is under 16.7 ms. `bench_explosive_shell.gd` keeps the player's tank
off its layer, so blasts on the player are not in its times.

**The single long frames.** An earlier run of the fight, on `5a296fe`, had one
of 52.6 ms, and some runs above have one too. To see whether a blast makes them,
the fight was run again with each frame measured from outside:

- Eight runs on `251067f` and eight on `65fe337`, in turn: 113 blasts in all, and
  no frame over 12.8 ms on `251067f`. On `65fe337`, without blasts, one run had
  one of 30.6 ms and another one of 19.5 ms.
- Two earlier runs on each, with `SlowFrameLog`: one run on `251067f` reached
  62.0 ms. Its two logged frames, of 47.0 and 38.4 ms, had no shot, blast, broken
  cube or fall in them, and no pipeline compiled.

So a blast does not cost a long frame by itself, and long frames come without
the shell too. Counting every fight run, a frame over 25 ms came in 4 of 14 with
the shell and in 2 of 13 before: too few to say that they are as rare with it.
**What causes them is not found.**

One `blast_at` with the cannon's numbers, at 150 places of the district, headless
and with the cubes it destroys: 1.7 ms in the middle, 4.0 ms at the 95th
percentile, 5.5 ms at most. Most of it is reading the cubes in reach; if a slower
machine needs it, that is where to look.

### Review

A fresh review of the branch found one defect in play: the debug hangar builds
its targets and walls again, and the reactor did not know the new ones, so a
shell there did half its damage. It does now, with a check. It also found that
the ring of dust was drawn too wide for the blast; it is in proportion.

The whole suite passes on `1a1be85`, 54 files of 54, with the code of every
correction.

**Brought up to date for the trial** (2026-12-31): `38a69d5` merges
`concept/scrap-arena` at `792d723`, so that one trial also shows #282, #284 and
#285. No conflicts; the whole suite passes on it, 55 files of 55. The frame
times and captures above are of the code before this merge.

**Still open:** the owner's trial (step 4).
