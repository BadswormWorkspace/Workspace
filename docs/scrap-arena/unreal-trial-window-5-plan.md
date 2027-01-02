# Unreal trial, window 5: the plan

Part of the [trial](unreal-trial-proposal.md) of #398, by dante, 2027-01-01. A video game only.
**It was done that evening: the [results](unreal-trial-window-5.md).** This page stays as it was before it.

**The owner said yes to window 5 on 2027-01-01,** as vera-partner relayed it: the words are in
[a section below](#what-the-owner-decided). The 60 minutes at most are this plan's and the
partner's, kept as a ceiling. That it starts only when the producer opens it is how the partner and
the producer work, not a word of the owner.

**What it answers:** does the game stay smooth as a packaged game, with a building that falls
and with many vehicles nearby? On the PC; the laptop comes later.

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

**The check on the cause:** a run that saves pictures is the first thing played, on a quiet
machine. If a frame of many seconds comes back, the run is played once more: twice means that
the fault is in how we save pictures. If none comes, it was the machine.

## 2. What is done, in this order

One hour at most on the PC, closing included. Times are estimates, and the source is beside
them.

| Minute | What | Source of the time |
|---|---|---|
| 0 to 4 | Is the machine quiet? Compile | the build of window 4: 17 s |
| 4 to 16 | **Make the packaged game** | the first package of G1: 7.7 min |
| 16 to 19 | The building with pictures, in the packaged game: are the colours right, and is there a frame of many seconds? | the timed run of window 4: 75 s |
| 19 to 28 | **The building, timed**: four to six runs | 75 s each, and half a minute of looking before |
| 28 to 39 | **16 vehicles, timed**: four to six runs. If they do not hold, 8 after them, and then what follows is cut | a minute of play each, and the start. Never played |
| 39 to 45 | The round and the drives of windows 2 and 3, once | the same in the editor's program in window 3: 5.3 min, all of them both ways |
| 45 to 50 | From changing one line to playing again, three times | criterion 9. A build took 17 s |
| 50 to 53 | 32 and 3 vehicles, one run each | a minute of play each |
| 53 to 60 | Close, and write down what came out. A short video if there is time | |

Six runs of everything, and 8 vehicles too, do not fit together: then the cuts of section 4
apply, in their order.

**Many vehicles** means: the trial's vehicle, driven by our wheel forces, two on each circle of
8 m, at 4 m/s, each shooting at the next with the heavy cannon for a minute, so that cubes and
parts come off. The same orders in every run. One that is destroyed comes back whole at once, so
that there are always as many. One that is close behind the other of its circle waits: a damaged
one is slower, and would be run into.

**Nearby.** The owner's words are «almeno 16 se parliamo delle vicinanze». The owner
then chose «tra 32 e 74 metri, tutti in vista». So all 16 stay in sight of the camera for the whole
minute, between about 32 and 74 m from it, and the rows are 20 m apart. The numbers that check it,
80 m at most and in sight for 95% of the time, are dante's and not the owner's. The camera is fixed, with the angle of the game's own. In the game an enemy shoots from
45 m at most (`tank_leader.tres`, at `285d703`), so some of these are farther than a real fight. Within
45 m there is room for 8 on these circles, or for about 16 on two rings, one inside the other,
seen almost from above: worked out, not tried. The forces, the shots and the pieces cost the same
at any distance; what is drawn costs more when it is near.

**They do not think**: how an enemy chooses where to go is stage 5 of the move, and it will cost
more. So this can say that it is too slow, and not that the real enemies will be fast enough.

For comparison: no wave of the Godot game brings more than 3 enemies, and those of the district
that is played bring 2 at most (`district_level.gd` and `m1_level.gd`, at `285d703`).

**The packaged game** is the Development kind: it keeps the log that the measures need. The kind
for players is not slower, as far as dante knows, but that is not measured here.

### The limits, written before

| | Passes when | If not |
|---|---|---|
| **The package** | it is made and starts on the PC | stop, and say why. The times taken in the editor's program stay an indication |
| **The building** | in each of the three runs that count, 95 frames in 100 within 16.7 ms, at 1600 x 900: criterion 8 | say by how much, and in which moments |
| **16 vehicles** | the same limit, in each of three runs. And in every run each was in sight 95% of the time and within 80 m, was hit at least once, drove 30 m or more, and never went half a metre into the ground or higher than 3 m | 8 are played in the same way, to find where it holds. Nothing is tuned in the window |
| **3 and 32** | no limit for the frames: they show how it grows. The scene must still be right: each hit, 30 m driven, the ground and the 3 m; with 3 also in sight and within 80 m. 32 only if 16 held | that number is not used |
| **One line changed** | no limit: criterion 9 asks for the time | |
| **The round and the drives** | the same checks as in windows 2 and 3 | say which one |

The slowest frame is always written beside them. No limit changes after the first run, and
nothing is corrected to make a run pass.

**It stops early** if the code does not compile or the machine is not quiet by minute 10, or if
the package is not made by minute 25.

## 3. The laptop: later

The owner wants it over the home network, and in the future. **Nothing is prepared for it now**:
no script, no copy, no shared folder. What stays true for then:

- Ryzen 7 4800H, GTX 1650 Ti. In Godot, 95 frames in 100 were within about 35 to 41 ms in the
  bench's drive and collapse (#197). That is another scene, much larger: only a warning not to
  expect 16.7.
- Unreal is not installed there: it plays the packaged game, once as on the PC and once with
  simpler light. It may ask for Microsoft's C++ files, and then for the password.
- No limit: the graphics budget (#219) asks for a first measure before any limit. How much the
  laptop counts stays the owner's choice, before stage 2 of the move.
- Check that the game uses the GTX and not the chip inside the processor, as in #197.

## 4. What is cut if 60 minutes are not enough

In this order:

1. the video;
2. 32 vehicles, then 3;
3. how long a changed line takes;
4. the round and the drives: they passed in the editor's program.

**Never cut:** the package, the building, 16 vehicles, and the quiet machine. Without the last
one the other numbers say nothing. What is not done goes to the spare window or is left out, and
the report says so. The window does not get longer.

## Before the go

| | State |
|---|---|
| The four rules in `run.ps1`, the recorder, the judge and its tests | written. Tried with a stand-in program, not with the game |
| The scene with many vehicles (`-Stage crowd`) | written. Its rules are tested without Unreal: a minute of 3, 8, 16 and 32. The part inside Unreal compiles, and was never run |
| The packaged game (`-Stage package`) and the measures on it (`-Packaged`) | written. Never run |
| The time to change one line (`-Stage change`) | written. Never run |

quinn reviews it before the window.

**New in the code of the game.** Until now no shot did anything to the trial's vehicles. In this
scene a shell takes cubes and parts from the one it meets, by the rules that the tank already
followed. The other scenes do not change: there no shot looks for a vehicle, and the keys that
take the wheels of one side off do the same as before.

**The risks, and what is done about them:**

- **The colours.** The cubes use a plain material of the engine, which a packaged game may refuse
  to draw on many cubes at once. So `-Stage package` first makes a copy of it that is allowed to
  (`tools/cube-material.py`). The copy stays on the PC. The pictures at minute 16 show whether it
  worked. If not, the window goes on, since the cubes are drawn all the same, and the report says
  so.
- **The first compile** was done before the window, as the owner allowed, with the compiler only:
  at `311f40ea`, without a correction, 21.8 s for the editor and 65 s for the game. That it compiles
  does not say that it works: nothing of it was played.
- **The drives are compared with what window 3 took from Godot.** Godot is frozen and is not
  played. Since then only how far a blast reaches was added to what is exported, and no scripted
  drive has one.

The commands, in order:

    pwsh run.ps1 -Stage package
    pwsh run.ps1 -Stage falls -Packaged -Only pictures
    pwsh run.ps1 -Stage falls -Packaged -Only timed
    pwsh run.ps1 -Stage crowd -Packaged
    pwsh run.ps1 -Stage try -Packaged
    pwsh run.ps1 -Stage change
    pwsh run.ps1 -Stage crowd -Packaged -Only 32,3

## What the owner decided

On 2027-01-01, to vera-partner: «1. almeno 16 se parliamo delle vicinanze / 2. A / 3. B.. ma in
futuro».

| | Question | Answer |
|---|---|---|
| 1 | How many vehicles must hold? dante had proposed 8 | at least 16, nearby. vera-partner and dante read it as: all near the camera and in sight, not scattered |
| 2 | May a disturbed run be played again? | yes, with every discarded run shown, and chosen without looking at the times |
| 3 | The laptop | over the home network, but in the future |

Later the same evening the partner put five questions, and the owner answered «sì a tutto»
(`direction.md`, pull request #481). As the partner reads it, that takes choice A of each:

| | Question | Choice A |
|---|---|---|
| 1 | Window 5 | «sì, stasera» |
| 2 | Compiling before it, without opening the editor or the game | «sì» |
| 3 | How far the 16 vehicles are | «tra 32 e 74 metri, tutti in vista» |
| 4 | The laptop out of this window | «sì, più avanti» |
| 5 | Turning BadSwormStudio3D off for that hour | «sì». The partner narrowed it to the part that updates the staff's activity |

Why the fifth: dante looked for half a minute at 22:01 that evening, with the sessions stopped
(`run.ps1 -Stage quiet`). git used 2.1 cores on average, 1 at most is allowed. The processes that
dante listed just after were started by that program, in the worktrees. Whether the machine is quiet
without it is not known yet.

## What it will not say

How enemies that think behave, how it runs with the real models and the new look, and how the
whole district runs. The vehicles and the building are never measured together.
