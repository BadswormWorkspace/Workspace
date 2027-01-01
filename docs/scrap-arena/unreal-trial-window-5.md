# Unreal trial, window 5: the packaged game under load

Part of the [trial](unreal-trial-proposal.md) of #398, by dante. A video game only. What was to be
done, and every limit, was written before in the [plan](unreal-trial-window-5-plan.md).

It took place on 2027-01-01 from 22:11 to 22:41, on the PC, after the owner's yes and the producer's
go. Every run is of commit `1df8963e`. No fault was corrected and no value tuned during it. One
line was changed on purpose, three times, to time criterion 9: a position on the screen, from 24 to
25, 26 and 27, in the working copy on the PC and not in Git. It was done at 22:30, and every packaged
run uses the package made at 22:14, without it.

The raw results stay on the PC, in `.superpowers/trial-4/results/`. The folder names below are there.

## Result: fast enough, but two scenes are not right

**The packaged game is smooth in every run that counts**: at least 99.89 frames in 100 within
16.7 ms, where 95 were asked for. **The 16 vehicles do not pass all the same**, because one of them
went farther away than the plan allows, and **the building does not come down as it did in window 4**.

| What | Result | |
|---|---|---|
| The package | passes | made in two minutes, and it starts. 984 MiB: `du -sm` on `.superpowers/trial-4/packaged`, measured by hand, not in the stage's summary |
| The building, frame times (criterion 8) | **passes** | three runs of three |
| The building, how it falls | **not right** in any run | see below |
| 16 vehicles, frame times | within the limit | three runs of three |
| **16 vehicles, the whole row of the plan** | **does not pass** | vehicle 8 was 89.6, 81.8 and 80.1 m from the camera; 80 at most |
| 8 vehicles, played because 16 did not pass | **does not pass** | frame times within the limit; the scene is wrong in two runs of three |
| 32 vehicles | **not played** | the plan allows it only if 16 pass |
| 3 vehicles, one run | the scene is right | no limit for its frames |
| The round and the drives, both ways of driving | pass | every one |
| One line changed (criterion 9) | measured | 14.2 to 15.6 s until one can play again |

## Frame times

At 1600 x 900, a Development package, without waiting for the screen. The first run only warms up.

| Run | Counts | Within 16.7 ms | Half within | 95 in 100 within | Slowest |
|---|---|---|---|---|---|
| Building 1 | no, warms up | 99.85 % | 8.18 ms | 11.02 ms | 55.4 ms |
| Building 2 | yes | 99.90 % | 8.57 ms | 11.33 ms | 50.6 ms |
| Building 3 | yes | 99.92 % | 5.39 ms | 9.45 ms | 37.4 ms |
| Building 4 | yes | 99.98 % | 5.52 ms | 6.74 ms | 34.9 ms |
| 16 vehicles 1 | no, warms up | 99.92 % | 7.04 ms | 8.39 ms | 35.1 ms |
| 16 vehicles 2 | yes | 99.94 % | 7.02 ms | 8.29 ms | 23.4 ms |
| 16 vehicles 3 | yes | 99.89 % | 7.07 ms | 8.47 ms | 26.7 ms |
| 16 vehicles 4 | yes | 99.92 % | 6.91 ms | 8.19 ms | 33.8 ms |
| 8 vehicles 1 | no, warms up | 99.92 % | 5.83 ms | 7.01 ms | 34.8 ms |
| 8 vehicles 2 | no: another program used 2.9 cores, and 175 MB a second were read and written | 99.92 % | 5.91 ms | 7.00 ms | 34.5 ms |
| 8 vehicles 3 | yes | 99.92 % | 5.88 ms | 7.06 ms | 35.3 ms |
| 8 vehicles 4 | yes | 99.92 % | 5.94 ms | 7.20 ms | 36.5 ms |
| 8 vehicles 5 | yes | 99.89 % | 5.80 ms | 6.96 ms | 34.7 ms |
| 3 vehicles | one run | 99.92 % | 5.42 ms | 6.52 ms | 34.2 ms |

While pieces of the building fall, 99.92 to 100 % in the runs that count.

**What this does not say.** These are plain boxes in an empty yard, with no dust, sound or finished
materials. It is the PC and not the laptop. The building and the vehicles were never in one scene.

## The building does not come down as in window 4

Its frame times pass, and its fall was checked beside them. Floors should come down by 3 m.

| Run | Shells | Left floor | Right floor | What else is wrong |
|---|---|---|---|---|
| Window 4, three unseen runs, the editor's program | 64 to 66 | 3.64 m | 3.74 to 3.78 m | one piece stopped by the time limit |
| Pictures 1 | 93 | 3.73 m | **2.40 m** | two pieces stopped by the time limit; one wall still up after 25 shells |
| Pictures 2 | 77 | 3.01 m | **2.76 m** | a cube's middle 0.13 m under the ground; one wall still up after 25 shells |
| Building 1 | 98 | **0.77 m** | **2.35 m** | a cube's middle at 0.09 m, 0.2 at least; a pillar and a wall still up after 25 shells each |
| Building 2 | 50 | **2.80 m** | 3.59 m | one piece stopped by the time limit; **a cube 1,117 m under the ground** |
| Building 3 | 56 | **1.49 m** | 3.70 m | |
| Building 4 | 68 | **1.73 m** | 3.55 m | one piece stopped by the time limit |

Three more runs only served to look at the window, and are not measures. Their floors came down as
much as building 4's (`drops`, `floor_drop_m`, in each folder's `demolition.json`):

| Folder | Shells | Left floor | Right floor |
|---|---|---|---|
| `20270101-222847-look-demolition-0` | 68 | 1.73 m | 3.55 m |
| `20270101-223944-look-demolition-1` | 68 | 1.73 m | 3.55 m |
| `20270101-224025-look-demolition-2` | 66 | 1.73 m | 3.55 m |

- **It shows only in the packaged game, and the new code is not the cause**, as two short tries
  afterwards showed: see
  below, in the [editor's program](#the-try-after-it-the-same-fall-in-the-editors-program) and in
  the [packaged game](#the-second-try-the-packaged-game-seen-and-unseen). What in it does this is not
  known.
- The same shooting gives a different fall from one run to the next, much more than in window 4.
- So criterion 7 stays "not passed in full", and is further from passing than window 4 said.

## The try after it: the same fall in the editor's program

On the same evening, 22:55 to 23:03, after the owner's «si ora» to at most 15 minutes, relayed by
vera-partner, and the producer's go. Only to find the cause: nothing was corrected, no limit changed,
and the frame times are no measure of speed. What each outcome would mean was written down before the
first run (`20270101-2255-cause/BEFORE.md`).

| Runs, with today's code in the editor's program | Frames of about | Shells on the twelve supports | Left and right floor |
|---|---|---|---|
| three unseen (`20270101-225528-falls`) | 0.4 ms | 4 13 6 4 9 5 4 3 6 4 3 3, every run | 3.64 and 3.78 m, every run |
| `short-3`, with the window | 6 ms | the same | 3.64 and 3.78 m |
| `short-2`, with the window | 6 ms | the same, but 2 on the last | 3.55 and 3.55 m |
| `long-1` and `long-2`, waiting for the screen | 17 ms | the same | 3.64 and 3.78 m, both |
| `short-1`, with the window | | none: the graphics card crashed at the start | |

- **These are window 4's own figures.** So neither the code of window 5 nor the new material of the
  cubes changed the fall. The one known defect is there too: a piece of the left bay stopped by the
  time limit, in every run.
- **How long a frame takes does not change it here.** That was vera-partner's guess. The physics is set to
  steps of one length, 1/120 s (`project/Config/DefaultEngine.ini`, `bTickPhysicsAsync` and
  `AsyncFixedTimeStepSize`). In the packaged game the guess stays open: there the runs differ among
  themselves.
- **Where the two part.** Up to the fall of the left floor they agree: the same shells on the first
  support, the same moment, 12.30 s, and the same lean, 3.2 degrees. They differ from the second
  support on, once pieces move. That points at how pieces move, or at when the game learns of it, and
  not at the rules. Reading the rules again showed nothing that depends on the program, and the
  two logs list the same engine settings but for four, none of them about physics: the lines
  `Set CVar` in the `game.log` of `short-3` and of `20270101-221731-falls/timed-4`, one only in the
  first and three only in the second.
- **The crash** happened once, before the first shell: the log of `short-1` says `Current frame ID: 4`,
  and the script waits for a while before it shoots (`StandsFor` in `ScrapDemolition.cpp`). The four runs with the window after it ended
  well. Its cause is not known.

**A crash report went to Epic, and nobody had allowed it.** `run.ps1` and the script of this try start
Unreal with `-unattended`, and with it Epic's own program sends a crash report without asking. It did
at 22:57: the log of the run, a memory dump, a dump of the graphics card, and the description of the
machine, with folder names and the identifiers of the PC and of the Epic account. dante had not
checked what that option does. It cannot be taken back. Nothing is started again until it is switched
off, or the owner accepts it. Looked up afterwards, in files and in Epic's pages only:

- **No other report was found.** Unreal keeps each one in a folder `Saved/Crashes` of the project. Of
  the projects under `.superpowers/`, `trial/p` (windows 1 to 3) and `trial-4/packaged` (window 5)
  have none, and `trial-4/p` (windows 4 and 5) has only this one. The first laboratory has reports
  of faults in `g1/a/Development/Windows/LabG1/Saved/Crashes`, all from a packaged game. No file of the program that sends them,
  `CrashReportClient`, is in any of the packaged games, and
  [Epic's page](https://dev.epicgames.com/documentation/unreal-engine/crash-reporting-in-unreal-engine),
  read on 2027-01-01 in its version 5.9, says: "As of UE 5.4, Epic Games does not receive reports
  from packaged builds, regardless of whether they're development or shipping builds [...]". That program's own logs go back only to 19:05 of that day, so for the hours
  before the folders are the only trace.
- **Each start of the editor also opens a session with Epic's usage statistics**, from that same
  program: every one of its logs that is left has it. What it sends is not in the logs. Whether the
  editor itself sends more is not known.
- **Both kinds of sending are now switched off in the trial's own project**, by two lines in
  `project/Config/DefaultEditorSettings.ini`. They are Epic's documented settings for
  [crash reports](https://dev.epicgames.com/documentation/unreal-engine/API/Editor/UnrealEd/UCrashReportsPrivacySettings)
  and for [usage statistics](https://dev.epicgames.com/documentation/unreal-engine/API/Editor/UnrealEd/UAnalyticsPrivacySettings);
  vera-partner found that a project may set them. Nothing on the PC outside the trial was changed.
- **That it works** was seen for the statistics, in one start, in the [second try](#the-second-try-the-packaged-game-seen-and-unseen),
  and not for crash reports. From now on `run.ps1` looks
  after every step, with `tools/check-sending.mjs`, and starts nothing more if a session was opened
  or a report sent, or if that program started and left no log to read. It can only tell after the
  step, so the next start has to be a short one. On the logs of this evening the check fails, as it
  should. **Its limit:** while packaging, Epic's tools start the editor themselves, and the step's log
  does not say that the sending program started. There a missing log is not noticed, and only what is
  found in the folder counts.

## The second try: the packaged game, seen and unseen

On the same evening, 23:26 to 23:33, after the owner's «Sì, ora» to at most 15 minutes, relayed by
vera-partner, and the producer's go. The conclusions were written before the first run
(`20270101-package-cause/BEFORE.md`). The package is the one made at 22:14. Nothing was corrected.

**Nothing went to Epic.** One short start of the editor (`20270101-232719-try`) came first.
By dante's reading, the sending program started, and its log has no session and no attempt, not even
one stopped by the firewall. That log is Epic's program's own, on the PC and not in the results,
because it holds identifiers: `nothing-sent.txt`, in the folder of that start, has its name, its
SHA-256 and how many lines of each kind it has, none of a session. Every log left from the starts
before had one. The firewall had meanwhile been closed to that program: by the owner,
as vera-partner wrote, and dante then read the rules on the PC. So the line for the usage statistics
worked in this one start. The line for crash reports is not shown to work, because nothing crashed: there the firewall
counts.

| Runs of the packaged game | Frames of about | Shells on the twelve supports | Left and right floor |
|---|---|---|---|
| `unseen-1`, `unseen-2`, `unseen-3` | 0.2 to 0.4 ms | 4 7 4 4 11 5 4 8 5 6 6 4, every run | 1.73 and 3.55 m, every run |
| `free-2`, with the window | 6 ms | the same | 1.73 and 3.55 m |
| `free-1`, with the window | 6 ms | 4 7 4 4 11 5 4 6 7 4 5 4 | 1.73 and 3.57 m |
| `waiting-2`, waiting for the screen | 17 ms | the same as unseen | 1.73 and 3.55 m |
| `waiting-1`, waiting for the screen | 17 ms | the same, but 2 on the last | 1.73 and 3.45 m |

- "Unseen" is `-nullrhi`, which draws nothing. The others had a window on the screen, and no picture
  was saved: the command line of each run is in its `game.log`.
- **The fall is wrong unseen too. So it is neither the drawing nor how long a frame takes.** This also
  answers vera-partner's guess: no.
- **The cause is not known.** It shows only in the packaged program, and it may be something in that
  program or a fall that changes at the least difference: see dante's reading below.
- **The packaged game mostly repeats one fall of its own.** Five of these runs are the same as the last
  one of window 5, `timed-4`. Why the other runs of window 5 differed from it is not known.
- **dante's reading, not shown:** a falling building is sensitive. The two programs are compiled
  differently, and a very small difference in the numbers may be enough to lay the first pieces
  otherwise and leave the left floor resting on them. If so, the editor's good fall is a lucky one
  too, and what needs work is the building's rules or its limits, not the packaging. It can be tried
  in the editor: change the start by a hair and see whether the fall stays the same.

## The vehicles that go too far

- **With 16**, it was vehicle 8 in every run, also in those that do not count. It starts in the
  farthest row, whose circle reaches 74 m. The other limits of the row held: each in sight all the
  time, hit 6 times or more, 57 m driven or more. The lowest point was 0.50 m under the ground,
  right at the limit.
- **With 8**, once vehicle 3 was in sight for 93.2 % of the time, 95 wanted, and once vehicle 5 was
  92.4 m away.
- Vehicles leave their circle. That damage from the shells does it is likely, and not checked.
- The limit is not moved afterwards. The vehicle stayed in sight and was drawn, so its frame times
  say something about 16 vehicles; the scene is still not the one the plan asked for.

How 8 were played: `run.ps1` plays them by itself only when the frame times of 16 are over the limit,
and those were not. The plan asks for them whenever the row does not pass. So `-Only 8` was played
five times, each after its own half minute of looking, and `check-load.mjs --runs` judged the five
together.

## Two things that went wrong on the way

- **The first try at 16 vehicles was stopped from outside** at about 22:22, a few seconds after the
  game started: the computer was nearly out of memory. Free memory went from 19 to 38 GB in the half
  minute after it. What had taken it is not known. In two runs watched for this, with 3 and with 16
  vehicles, the game stayed at about 3.6 GB. That try gave no figures, and the stage was played again
  from its start.
- **The building appeared late in the first two starts of the building scene.** In the first run with
  pictures the yard and the building are missing for about a minute, in the second for a few seconds.
  In the three later starts that were looked at it was there from the first picture of the scene. The
  likely cause is work that the graphics card does once for a new package; it is not verified. In
  every timed run the log shows that work at the start, so they most likely drew everything, but no
  picture was taken in them, as the plan wants.

**The frame of 20 s of window 4 did not come back.** In the two runs with pictures the slowest was
0.49 s (`20270101-221413-falls`) and 0.25 s (`20270101-221558-falls`). By the plan's own rule, it was the machine and not how pictures are saved.

**The colours are drawn in the packaged game.** In `look-shot-1-whole.png` the bricks are red, the
concrete grey and the windows blue. In window 4's picture of the same view
(`20270101-205502-falls/pictures/seen-whole.png`, 2027-01-01 20:56, its second try) the whole building is dark grey. dante looked at
the two; nobody compared the colours with the values in the code, and the owner has not seen them.

## Not done

- 32 vehicles, for the reason above.
- The short video. There was time for it; it was left out.
- The laptop, which the owner wants later.
- Playing by hand: no person has played the packaged game.

## What should follow, before the buildings are moved

1. Change the start of the fall by a hair in the editor, a few times, and see whether the building still
   comes down as in window 4. That tells whether the packaged game is at fault or the fall is too
   sensitive. It needs a new yes and a go.
2. Find how a cube gets through the ground.
3. Keep the vehicles on their circles, or set the limit again **before** a new run, and then play 16
   again, and 32 if they pass.

Nothing here starts any of them.
