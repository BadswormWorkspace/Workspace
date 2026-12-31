# Difficulty after the cover fix, and after the new opening

Issue #172. Run by pip-playtester on 2026-12-31. No game code was changed.
Headless only: nothing was rendered, and nothing here judges how the game feels.

## What was run

| Label | Commit | What it is | Waves |
|---|---|---|---|
| Before | `8a93eac` | the last build without the cover fix (#143) | 3 tanks, final |
| Cover fix | `4a65e83` | merge of #153; the game folder differs from "Before" only by the fix and its tests | 3 tanks, final |
| Today, old waves | `16b466e` | current `concept/scrap-arena`, with `waves=3` | 3 tanks, final |
| Today | `16b466e` | current `concept/scrap-arena`, the game's own waves (#145) | 1, 2, final |

Also in `16b466e`: lost wheels, camera near walls, burnt wrecks, key hints and
falling parts that no longer bounce. The core readout (#144) and the disarmed
enemy (#154) are merged **as design documents only**: the build of neither is in
the code.

**Machine:** the owner's laptop, Windows 11, Ryzen 7 4800H, 8 GB, Godot 4.8
stable. Every number here comes from it. The seconds are seconds of the game at
a fixed 60 steps a second, not frame times.

## Method

The bot of [`playtest-142.md`](playtest-142.md), through
[`playtest-172/probe.gd`](playtest-172/probe.gd), which extends it and only adds
measures: attacks, the longest pause without one while an enemy has a weapon,
and the time with only disarmed enemies.
[`playtest-172/run.py`](playtest-172/run.py) runs the 24 cases of each column.
All 96 rows are in [`playtest-172/results.csv`](playtest-172/results.csv); none
has a `SCRIPT ERROR`.

```
git archive 8a93eac projects/scrap-arena/game | tar -x -C <folder>   # same for 4a65e83
<godot console exe> --headless --path <game folder> --import
python projects/scrap-arena/evidence/playtest-172/run.py <godot console exe> <game folder> <label> <out.csv>
python .../run.py <godot console exe> <game folder of 16b466e> 16b466e <out.csv> --waves 3
```

## Results

Outcome and seconds in the arena. "No end" is the 400 s limit.

| Design | Play | Aim | Before | Cover fix | Today, old waves | Today |
|---|---|---|---|---|---|---|
| vehicle | idle | centre | lost, 16.1 | lost, 16.1 | lost, 16.1 | lost, 41.8 |
| vehicle | stand | centre | lost, 16.1 | lost, 16.1 | lost, 16.1 | lost, 76.1 |
| vehicle | stand | core | lost, 27.6 | lost, 27.6 | lost, 27.6 | **won, 121.5** |
| vehicle | circle | centre | lost, 30.0 | lost, 38.1 | lost, 38.1 | lost, 99.0 |
| vehicle | circle | core | won, 78.0 | won, 79.4 | won, 79.4 | won, 206.1 |
| vehicle | dodge | centre | no end | no end | no end | no end |
| vehicle | dodge | core | won, 93.1 | lost, 139.0 | won, 145.5 | won, 149.1 |
| tank | idle | centre | lost, 20.8 | lost, 20.8 | lost, 20.8 | lost, 51.3 |
| tank | stand | centre | lost, 20.8 | lost, 20.8 | lost, 20.8 | lost, 51.3 |
| tank | stand | core | lost, 20.8 | lost, 20.8 | lost, 20.8 | lost, 51.3 |
| tank | circle | centre | lost, 95.1 | lost, 95.1 | lost, 95.1 | lost, 154.4 |
| tank | circle | core | won, 147.7 | won, 147.7 | won, 147.7 | won, 176.9 |
| tank | dodge | centre | no end | no end | lost, 145.9 | lost, 371.3 |
| tank | dodge | core | lost, 63.4 | lost, 63.4 | lost, 63.4 | won, 205.4 |

The sweeping aim, driving in a circle, five seeds for each design. "Waves
cleared" lists seeds 1 to 5. No run won.

| Design | Measure | Before | Cover fix | Today, old waves | Today |
|---|---|---|---|---|---|
| vehicle | waves cleared | 0,0,0,0,0 | 0,0,0,0,0 | 0,0,0,0,0 | 1,1,1,0,1 |
| vehicle | median seconds | 30.0 | 40.8 | 40.8 | 128.2 |
| tank | waves cleared | 0,0,0,0,0 | 0,0,0,0,0 | 0,0,0,0,0 | 2,1,1,2,1 |
| tank | median seconds | 95.1 | 95.1 | 95.1 | 356.3 |

## What the cover fix changed

- **The enemies that stopped acting are back in the fight.** In the case that
  showed it (vehicle, dodge, centre) the longest pause goes from 337.5 s to
  8.2 s. In today's build no case has a pause over 6.3 s.
- **With the tank design, nothing changed**: all 12 cases give the same outcome,
  time and attacks. That the enemies never needed a new place to fire from in
  those runs is an inference, not something logged.
- **With the vehicle, 9 of 12 cases differ, in both directions.** Sweeping aim:
  four runs last longer and one a little shorter. Dodge and core: a win becomes
  a loss. That loss is a win again with later changes that are not about
  enemies ("Today, old waves"), so it is one fragile case and no trend.
- **These runs do not show that the game got harder.** See the limits: the bot
  never takes cover, so it cannot say what cover is worth to a player who does.

## What the new opening changed

This compares "Today, old waves" with "Today": the same build, other waves.

- A player who does nothing lasts 41.8 s instead of 16.1 (vehicle) and 51.3
  instead of 20.8 (tank).
- With the sweeping aim, the first wave is cleared in 9 runs of 10 (0 before),
  the second in 2, and no run wins.
- With the aim at the core, circling and dodging win 4 of 4 (3 before). A
  vehicle that **never moves** and shoots the core now wins too, with 30 of its
  core left. The game does not show the core yet, so this is what the rules
  allow and not what a player does. Worth running again when the core readout
  (PR #182) is merged.
- **Many of today's times are padded by disarmed enemies**, which wait and do
  nothing: 13 of 24 runs have some such time, up to 386.2 s of 400. The longer
  seconds in the table are therefore not all longer fights. The charge of a
  disarmed enemy (#168, PR #183) is the answer under way.

No new defect came out of these runs, so no new issue was filed.

## Limits

- The bot is not a person: it never misses, tracks without error, knows where
  the core is, drives simply, never takes cover on purpose and buys nothing.
- One run for each case; the sweeping aim has five seeds. A single flipped
  outcome says little (see the dodge and core case above).
- No real-input run was made to check the bot against this build. The check of
  #142 (idle death at 16.1 s) was on the old waves.
- On this laptop the bot gave the same outcomes and seconds as
  `playtest-142.md` (column "Before"), and the same figures for core aim and
  idle as `145-opening-waves.md` (column "Today"). Those were run elsewhere.
