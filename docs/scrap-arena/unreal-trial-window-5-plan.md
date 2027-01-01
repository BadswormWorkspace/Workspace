# Unreal trial, window 5: the plan

Part of the [trial](unreal-trial-proposal.md) of #398, by dante, 2027-01-01. A video game only.
**A proposal. Window 5 has no go yet,** and the laptop needs one of its own.

**What it answers:** does the game stay smooth as a packaged game, with a building that falls
and with many vehicles, on the PC and on the laptop?

Window 4 gave the reason for it and its limit: the building comes down, and its frame times
were taken in the editor's program on a machine that was not quiet
([window 4](unreal-trial-window-4.md)). As vera-partner relayed it through the producer on
2027-01-01, the owner finds that result enough to go on with Unreal. The piece that still moves
after 10 s is a defect to correct in the stage of the buildings, and criterion 7 stays "not
passed in full". Window 5 does not work on it.

## 1. The slow run and its frame of 20 s

**Known, from the logs:** the machine was slow, not the building. The same build and the same
shooting took 6 ms a frame a minute later, and the run before it was slow only in starting. The
frame of 20 s is most likely the one that saves the first picture.

**Not known, and not to be found any more:** which program did it. Nobody recorded the load.

**So that it cannot happen again without a name**, `run.ps1` now follows four rules when it
measures. They are written and tried without Unreal, with a stand-in program.

| Rule | How |
|---|---|
| **Nobody else works** | The producer stops the other sessions, their helpers and their timed scripts. Then half a minute of looking: it does not start while another program uses more than one core, all of them more than 30 % of the processor, more than 50 MB a second are read and written, or the graphics card is over 15 % |
| **The load is recorded** | `tools/record-load.ps1` writes about every two seconds what each program does, and the graphics card and the disks. It costs about a quarter of a core |
| **No pictures while measuring** | They are taken in a run of their own. A run that saved one does not count |
| **A disturbed run is played again** | The first only warms up. Then three must count, in six runs at most. A run does not count if the machine was not quiet, if it started in more than 1.5 times the fastest start, or if it did not end |

`tools/check-load.mjs` decides which runs count **without looking at their frame times**, and
the report shows the times of the others too. Otherwise one could throw away the bad ones.

30 % is the owner's limit for the Godot gate (`cube-structures-plan-1c.md`, D9a). The other
numbers are dante's first values. They are fixed before the window.

**The check on the cause:** the last run of the window saves pictures, on a quiet and recorded
machine. If a frame of many seconds comes back, the fault is in how we save pictures. If not,
it was the machine.

## 2. What is done, in this order

One hour at most on the PC, closing included. Times are estimates, and the source is beside
them.

| Minute | What | Source of the time |
|---|---|---|
| 0 to 5 | Is the machine quiet? Compile | the build of window 4: 17 s |
| 5 to 17 | **Make the packaged game** | the first package of G1: 7.7 min |
| 17 to 27 | **The building, in the packaged game**: four to six runs | the timed run of window 4: 75 s |
| 27 to 42 | **Many vehicles**: 8 first, four to six runs; then 16, 32 and 3, one run each | a minute of play for each |
| 42 to 47 | The round and the drives of windows 2 and 3, once, in the packaged game | not measured |
| 47 to 52 | The run with pictures, and a short video | the pictures of window 4 |
| 52 to 60 | Close, copy the packaged game for the laptop, write down what came out | |

**Many vehicles** means: the trial's vehicle, driven by our wheel forces, each on its own
circle, shooting at the next with the heavy cannon, so that cubes and parts come off. The same
orders in every run. **They do not think**: how an enemy chooses where to go is stage 5 of the
move, and it will cost more. So this can say that it is too slow, and not that the real enemies
will be fast enough.

Why 8: no wave of the Godot game brings more than 3 enemies, and those of the district that is
played bring 2 at most (`district_level.gd` and `m1_level.gd`, at `285d703`). 8 leaves room to
grow.

### The limits, written before

| | Passes when | If not |
|---|---|---|
| **The package** | it is made and starts on the PC | stop, and say why. The times taken in the editor's program stay an indication |
| **The building** | in each of the three runs that count, 95 frames in 100 within 16.7 ms, at 1600 x 900: criterion 8 | say by how much, and in which moments |
| **8 vehicles** | the same limit, in each of three runs. And all still in the yard, none under the ground or higher than 3 m, each that still has its wheels at least 30 m from where its run began, measured along its way | say at how many it holds. Nothing is tuned in the window |
| **3, 16 and 32** | no limit: they show where it stops holding. It goes no higher after the first that does not hold | |
| **The round and the drives** | the same checks as in windows 2 and 3 | say which one |
| **The laptop** | no limit, see below | |

The slowest frame is always written beside them. No limit changes after the first run, and
nothing is corrected to make a run pass.

**It stops early** if the package is not made by minute 25, or if the machine is not quiet by
minute 10.

## 3. The laptop

**A session of its own, 30 minutes, on any day after the window.** The PC is not needed. It uses
the packaged game, so Unreal is not installed there.

What is known of it: Ryzen 7 4800H, GTX 1650 Ti. In Godot, 95 frames in 100 were within about 35
to 41 ms in the bench's drive and collapse (#197). That is another scene, much larger: it is
no comparison, only a warning not to expect 16.7.

**What is played:** the building, and 8 vehicles, each with one run to warm up and three that
count. Then both once more with the simple light: no bounced light, no live reflections, plain
shadows.

**No limit:** the owner said that the laptop's numbers do not count for the Godot gate, and the
graphics budget (#219) asks for a first measure before any limit. To read the result, decided
now: within 16.7 ms it holds like the PC; within 33.3 ms it can be played at 30 frames a second;
over that it needs simpler light or fewer vehicles. **How much the laptop counts stays the
owner's choice**, before stage 2 of the move.

| Needed | Who |
|---|---|
| The yes to use it, and when. Mains power, other programs closed | the owner |
| The password, if Windows asks for it: the packaged game may need Microsoft's C++ files, which come with it | the owner |
| About 1 GB free, and a way to bring it over: a USB stick or the home network. **Not GitHub** | the owner chooses, pip-playtester copies |
| The packaged game, one script that plays and records everything, a page of instructions | dante |
| Start the script and bring the results back. Check that the game uses the GTX and not the chip inside the processor, as in #197 | pip-playtester |
| Read the numbers for the graphics budget | silas, with dante |

Nothing is downloaded and no account is needed. If the game does not start there, that is the
result: no driver is changed without the owner.

## 4. What is cut if 60 minutes are not enough

In this order:

1. the video; the run with pictures stays until last, because it checks the cause;
2. 32 vehicles, then 16, then 3;
3. the round and the drives: they passed in the editor's program;
4. the run with pictures.

**Never cut:** the package, the building, 8 vehicles, and the quiet machine. Without the last
one the other numbers say nothing. What is not done goes to the spare window or is left out, and
the report says so. The window does not get longer.

## Before the go

| | State |
|---|---|
| The four rules in `run.ps1`, the recorder, the judge and its tests | written. Tried with a stand-in program, not with the game |
| The scene with many vehicles | to write. It compiles for the first time in the window |
| The stage that makes the packaged game, as G1 did, and the measures on it | to write |
| The simple light, the laptop's script and its page | to write |

None of it needs Unreal open. quinn reviews it before the window.

**To check in the window:** whether the packaged game says in its log how long it took to start,
as the editor's program does. Without that no run counts, so dante writes the time in the game
itself, as a second source.

## What is asked

| | Question | dante's advice |
|---|---|---|
| 1 | Is 8 vehicles the right number? | yes, 8 |
| 2 | May a disturbed run be played again? For the Godot gate the owner had said no: a run that turns busy counts | yes, with every discarded run shown. In window 4 a busy machine made the frames three times as long: that number would judge the machine |
| 3 | The laptop: a separate go, and how the game gets there | after the window on the PC, on a day the owner chooses |

## What it will not say

How enemies that think behave, how it runs with the real models and the new look, and how the
whole district runs. The vehicles and the building are never measured together.
