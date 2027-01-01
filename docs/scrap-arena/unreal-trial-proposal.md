# Scrap Arena in Unreal: a small complete trial

Proposal for issue #398, 2027-01-01, by dante with vera-partner. **The owner chose
A, the full round, the same day**, as
[reported on #398](https://github.com/BadswormWorkspace/Workspace/issues/398#issuecomment-8280163722).
Each window still needs its own go. The text below is the proposal as it was read.

Video game only. Parts, masses and damage are the game's invented values.

## In one paragraph

One round of a few minutes, in Unreal 5.8, that goes from start to end: drive the
vehicle, cut the cannon off a simple enemy, pick it up, mount it, feel that the
machine drives differently, and bring a large building down with it. The owner
plays it, then plays the same actions in today's Godot game the same day. It is
made to answer one question: **is it worth going further with Unreal?** It does
not move the game, and a good result does not decide that it will.

## The round

| | The player | Underneath |
|---|---|---|
| 1 | Drives the vehicle around a yard | Our own wheel forces on a Chaos body |
| 2 | Shoots the neck of a siege tank; turret and cannon fall whole | Our cube rules decide, Chaos makes them fall |
| 3 | Drives to them and collects them | The salvage rule the game already has |
| 4 | In the workshop, picks the gun slot and mounts the cannon | Slots, as the owner chose in #217 |
| 5 | Drives again: heavier, slower, a narrower aim | Mass and speed come from the parts mounted |
| 6 | Shoots the supports of a large building until it comes down | Chaos breaks and moves it |

Losing the wheels of one side can happen at any time, by a key too, so that it can
be felt without waiting for an enemy to do it.

**Left out:** tracks, legs, waves, an enemy that moves or shoots, progression and
unlocks, upgrades, the reinforcements that add slots to a frame (#378, still being
designed), the full HUD, final sound and art, the laptop. The parts are
plain solids in the game's shapes and colors: this trial is not about looks.

## Three ways to do it

| | What it is | What it tells | Cost |
|---|---|---|---|
| **A. One round** (recommended) | The round above, each step feeding the next | Whether the game holds together in Unreal, and how it feels | 6 windows, 1 spare |
| **B. Four separate rooms** | Driving, mounting, salvage and collapse, each alone | Whether each works. Not whether they work together | about 4 windows |
| **C. The whole laboratory of #370** | Three ways of moving, an enemy that fights, the rules checked against Godot one by one, every measure in both engines | The most, and a fair comparison | many more windows, not estimated before its next plan |

A is recommended because driving, mounting and salvage only make sense together:
a heavier cannon matters when you have to drive with it. B saves about a third and
leaves that out. C is worth its cost only after the owner has felt something worth
comparing.

**What A changes in #370.** The owner accepted the design of #370 (its gate G0) on
2027-01-01, before choosing A in #398. With A, this round comes before its
gates G2 to G6. They are not cancelled. After the round the owner says whether
they are still wanted.

## What is reused and what is added

| From #370 | How |
|---|---|
| The approach: our rules decide, Chaos moves the bodies | as it is, for the machines |
| What G1 taught: building, packaging, the settings Chaos needs, the script that runs and checks | as it is |
| Driving: our own forces, with the game's formula as a fallback | wheels only |
| The falling building written for the demonstration | as the building of step 6. Written, not built yet |
| The inputs of driving and salvage, already on paper | as they are |

**Added:** the workshop with slots, which #370 left out, and the round that joins
the steps.

**Not the game's rule:** in Godot a building is cubes with health. Here Chaos
breaks it in its own way, once its supports are shot through. It shows what Unreal
gives, and it is not a comparison of the same rule.

The game's numbers are read from its data files by a script. The Godot game is not
changed.

## When it has succeeded

Limits marked *first value* are dante's. They are fixed before the first run and do
not move to make a run pass.

| | Criterion | How it is checked |
|---|---|---|
| 1 | The owner finishes the round without help | the owner plays; nobody explains more than the keys |
| 2 | The vehicle accelerates, stops and turns within 10% of the game's numbers *(first value)*: 14 m/s at the top, 2 s to get there, 4.45 m to stop | a scripted run |
| 3 | Left alone it stays still: below 0.05 m/s for 10 s, whole and with wheels missing | a scripted run. This is where the plugin failed in G1 |
| 4 | With the wheels of one side gone it pulls to that side and can still be driven | a scripted run, and the owner feels it |
| 5 | With the cannon mounted, top speed falls to what the game gives for that weight, within 10% | a scripted run, and the owner feels it |
| 6 | Salvage follows the rule in its three cases: a part that works is recovered, a stopped one is not, a destroyed one gives scrap | one automatic test for each |
| 7 | The building comes down three times out of three by the same steps: the same supports shot, the same side falling first, everything at rest within 10 s, nothing through the ground | three runs with the same input; the pieces may end in different places |
| 8 | 95 frames in 100 take less than 16.7 ms, the collapse included, at 1600 x 900 on the reference PC, in a packaged build | the frames written by the trial; the worst frame is reported too |
| 9 | The time from a one-line change to playing again is written down | measured three times; no limit, it is a result |
| 10 | The same actions are played in Godot the same day, with what is there | the owner, with a list of the steps, on the version named below; no change to Godot |

**Which Godot version.** All the actions are played on pull request #377 at
`285d703`, approved by quinn and not merged yet, or on `concept/scrap-arena` once
#377 is in it. There a vehicle without the wheels of one side drags that side and
pulls towards it, as the owner asked. On `concept/scrap-arena` without #377 it only
slows, so comparing the wheels there would be unfair to Godot. The report names the
commit played.

**In both Godot versions** a part is mounted on a free face, not in a slot. The
owner should know this before comparing the two.

Then four questions for the owner, yes or no: was the driving better than in Godot?
Was mounting a part worth the trip? Was the collapse better? Do you want to go on?

## Where it stops

**Driving comes first and gets two windows, a third of the whole.**

- If our forces do not meet criteria 2 to 4 by then, the game's own formula drives
  the rest of the round, and the report says that the physical driving failed.
- If the formula does not hold either, the work stops there and is reported.

After that, each window ends with something that can be shown, and the owner can
stop after any of them.

**Cut first, in this order,** if it runs late:

1. undoing a mount, and the panel that compares two parts;
2. the workshop as a place: the slots open over the yard with a key;
3. driving by forces: the formula stays;
4. never: the round itself, the Godot session and the measures.

## Cost

**Windows,** with the machine free and nobody using it, each agreed with the
producer:

| | For | Minutes, at most |
|---|---|---|
| 1 | the yard, the vehicle on the game's formula, the tests of the rules | 60 |
| 2 | driving by forces, wheels lost. **Stop point** | 60 |
| 3 | the siege tank, cutting, collecting, the slots | 60 |
| 4 | the building | 60 |
| 5 | the packaged build, the scripted runs, the measures, a video | 60 |
| 6 | the owner plays both versions | 30 to 40 |
| | one spare, for what goes wrong | 60 |

That is at most seven hours of the PC. If the demonstration already in the queue
is allowed, window 4 is mostly done by it.

**Work outside the windows.** An estimate: three or four times the code of G1 and
of the demonstration together, which took dante under an hour to write. So two to
four hours of dante's own time, plus the corrections between one window and the
next. The days it takes depend on when the PC is free, not on the writing. quinn
reviews it once; pip plays it once before the owner.

**Disk.** G1 takes 10 GB on D (measured: two packages, build files and cache), and
185 GB are free. The trial should take 10 to 20 GB *(estimate)*. Nothing of it goes
on GitHub but text. Deleting G1's 10 GB is a separate question for the owner, and
the trial does not need it.

**Money:** none. Unreal is already installed, and nothing is bought or downloaded.
Epic's licence and royalties would matter for the choice of the engine, not for
this trial. They are to be read before that choice.

## What can go wrong

| Risk | What is done |
|---|---|
| Our forces tremble or push the light vehicle, as the plugin did | two windows, then the formula |
| The building never falls the same way twice | supports give way by script order; three runs; the report says what changed |
| It looks better than Godot only because it does less | the list of what was left out goes with every video and every number |
| The round pleases and is taken for a decision | the report repeats it: tracks, legs, enemies and the cost of moving the game are still unknown |

## What it will not say

How tracks and legs behave, how the game runs with many enemies, whether the game's
look can be made in Unreal, how it runs on the laptop, and what moving the whole
game would cost.

## The decision

**A, the round with its six windows and one spare; B, the separate rooms; C, go on
with the laboratory as approved; or nothing.** A yes to A allows the work and the
windows above. It does not choose the engine, move the game or approve a merge.
