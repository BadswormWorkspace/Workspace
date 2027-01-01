# Moving Scrap Arena to Unreal: the plan

> **Draft of 2027-01-01, by dante, on paper only.** The owner chose Unreal and asked
> for this plan the same day (#399, #398, pull request #423). vera-partner reads it
> again, then the owner approves it or not. Until then nothing of the move starts.
> What silas and astra say here is their opinion, given on paper on 2027-01-01.
> **nora-game-designer has not seen it yet:** what waits for nora is marked **[Nora]**.

Video game only. Parts, weights and damage are the game's invented values.

## In short

- **The rules, the numbers, the shapes of the models and the sounds are carried over.
  The code around them is written again.** The workshop and the look are new, because
  the owner has already changed them.
- **The falling buildings come first after the base**, because they are the biggest doubt.
  If they do not hold, we stop with little spent, and the Godot game is still there.
- **It costs about 22 to 29 windows of one hour on the owner's PC**, a rough estimate.
  No money to start. Epic asks 5% of what the game earns after its first million dollars.
- **Two things for the owner before any more work in Unreal:** read and accept Epic's current
  licence ([why](#epics-licence)), and say yes or no to the changes to the
  [trial's last windows](#what-changes-in-the-trials-windows).

## What the trial has shown so far

| Shown | Not known yet |
|---|---|
| The game's rules run in Unreal as plain C++ and give the same results as Godot: driving by the formula, lost cubes, salvage | **Buildings that fall**, with the game's own rule |
| Driving by forces works; the owner drove it and accepted it with one side's wheels lost | **Many enemies** at once, and any that move and shoot |
| A cannon cut off, collected and mounted, played from start to end by a script (#429) | **The laptop** |
| The project builds and makes a package on the PC (#376) | The real models and the new look; tracks and legs |

The plugin for vehicles that comes with Unreal failed and is not used: the driving is
our own code.

## What is carried, and what is made again

| | What | Why |
|---|---|---|
| **Carried as it is** | all numbers: parts, machines, buildings, enemies, waves. A script reads them from the game's files | the trial does it already for two machines |
| | the sounds | plain files; they do not depend on the engine |
| | the shapes of the models: vehicle, tank, the pieces of the district | Blender scripts make them, and give them again in the format Unreal reads |
| **Translated to C++, with the same tests** | hits and holes, parts that stop, loose pieces, salvage, bonuses, upgrades, ramming, blasts, what holds a building up | these rules are the game. Godot's results are the expected ones |
| **Written again for Unreal** | camera, driving, shots, falling pieces, enemies' movement, waves, levels, HUD, effects | they lean on the engine. Godot says what they must do, not how |
| **New, not copied** | the workshop: fixed frame and slots (#395), instead of placing parts anywhere | the owner's choice of 2027-01-01 |
| | the look: realistic light and materials | the cel shading was dropped on 2027-01-01 |
| **Left behind** | the cel shaders, the measuring benches, the scripts that play by themselves, the old workshop | rewritten small only where a check needs them |

Left behind does not mean deleted. **Godot stays, whole, as the reference.**

World map, generated worlds, towns and several players are not built in Godot either.
They are not part of this move.

## In which order

Each stage ends with something to play or to see, and the owner can stop after any.
Windows are of 60 minutes at most, one at a time, each with its own go. All figures are
estimates.

| | Stage | It is done when | Windows |
|---|---|---|---|
| 0 | **The ground.** Licence, engine version, where the project lives, how models get in without being on GitHub | vehicle and tank appear with their real shapes, made by one command | 1 to 2 |
| 1 | **The rules.** Everything in "translated" above, and all the game's machines | the same inputs give the same results in both engines | 1 |
| 2 | **Buildings and ground.** Cubes that break, floors that fall and crush, rubble. **Stop point** | the district's buildings fall by the game's rule, at the trial's speed limit on the PC; the laptop is measured | 4 to 6 |
| 3 | **Machines.** Wheels, tracks, legs; the joints; third person and the gunner's seat | the owner drives each kind and accepts it | 3 to 4 |
| 4 | **Enemies and waves.** Aim, warnings, ramming, the first prey, the whole fight in the district. **Stop point** | a run is won and lost, as in Godot | 3 to 4 |
| 5 | **The garage.** [Below](#the-garage) | a part is collected, compared, mounted, undone, saved | 3 |
| 6 | **Screen, sound, effects** | the HUD, sounds and warnings of today's game are there | 3 |
| 7 | **The look**, beginning [earlier](#models-and-look) with one test scene | the owner accepts the look in the game, and its cost is measured | 3 to 4 |
| 8 | **The comparison.** quinn and pip check the list of what Godot does today | the owner says that the Unreal game takes its place | 1 to 2 |

Stage 2 comes before the machines on purpose: driving has been tried, buildings have
not. Art and design can go on beside the code, on paper and in Blender, in their own time.

**If stage 2 or 4 fails,** the owner chooses: fewer and simpler falling pieces, another
way to do them, or back to Godot, which is where it was left.

## The garage

From the slots plan (#395), the owner's answers on #217, #384 and #414, the
storyboard (#422) and Q05 of the Certification Lab's review (#373). The plan of #395 is merged as
a document, and says that as a whole it is not approved yet.

**Already decided by the owner:** fixed frame and fixed places, with extra ones for weapons;
changed only between fights; one press mounts; undo step by step, for the whole visit;
two parts that are not mounted can be compared; lost starting parts bought back with
scrap; frame and battered parts come back whole, free; a run left halfway is saved.

**What the trial has:** three places on the vehicle, one press to mount, weight and speed
before and after. No undo, comparison, prices or saving.

**[Nora] to say before stage 5:**

- how many extra weapon places, where on each machine, and whether they start empty;
- the prices to buy back each part, and what happens to who cannot pay;
- whether a part fits by its kind on any machine, and the rest becomes scrap. Only the
  tank's turret is decided: 33 scrap on the vehicle;
- how much the cannon should slow the vehicle: today from 14 to 11.65 m/s;
- what a saved run keeps.

lena draws the screens and ilan reads the rules against Godot's.

## Models and look

**Models (silas).** Their shapes need no work by hand. Each part is already cut into one piece for
each cube, which the damage needs. They have flat colors and no textures: dirt, wear
and outlines were drawn by Godot's shaders, and those are made again.

| | How | Size |
|---|---|---|
| **A. Materials made in Unreal (recommended by silas)** | one material for each kind of surface, with wear calculated, no textures to draw | small for each machine, after the first |
| B. Textures drawn for each part | a new step in every model's script | large; never done here |

**First machine: the vehicle.** It uses almost every material and is the heaviest of the two
in the game, so what works there works on the tank.

**First look at it (astra):** one small scene with the grey vehicle carrying a part in an enemy's
colors, the tank and a corner of a building, in full sun and in shade. It passes when quinn
and pip, without being told, recognise faction, weapon, damage and a stopped part, and
silas has measured what it costs. Then the owner decides. The owner's render preset is
the goal, not a requirement: it was written for still pictures, not for a running game.

**To decide before the first fight (stage 4),** on pictures, because without outlines they are hard
to read: **how a stopped part looks**, and **how an attack is announced**. Astra proposes,
with lena, **[Nora]** and teo; the owner chooses.

**What worries them most:** the surface uncovered by a hit is a flat brown and needs a material
of its own; seams between cubes may show under soft light; large smooth faces look like
plastic; on the laptop the realistic light may cost too much. None of this has been
tried.

**No models on GitHub, as today.** Unreal keeps its content in files that are not text.
So they are not committed either: models come from the asset store and a script brings them
in, as scripts already build the trial's yard. It has the advantage that every change can be reviewed.
The price is that levels are written, not drawn by hand in the editor. Bringing a model in
this way is the first thing to try in stage 0.

## Cost

| | |
|---|---|
| **The PC** | 22 to 29 windows of 60 minutes at most, **a rough estimate**, after the trial's own. The trial's first three windows, with the writing between them, fit in one day and covered driving, one enemy standing still, salvage and a simple garage. Most of the code to translate is still to do, and buildings are harder |
| **The calendar** | depends on when the PC is free: writing the code is the short part, a few hours of dante's own time in all *(estimate)*. At two windows a day, two to three weeks; at two a week, about three months |
| **The owner** | accepting driving, fight, garage and look: about six short sessions |
| **Money** | nothing to buy for now. The engine is installed and free until the game earns |
| **Disk** | on D the first gate takes 10 GB and the trial 3, with 174 free on 2027-01-01. Real models and packages need more: 30 to 50 GB *(estimate)*. Deleting the first gate's files is a separate question |
| **Speed of work** | most changes to the trial's code rebuilt in 6 to 30 seconds (the trial's build logs). Changes to materials and models are not measured |
| **What is lost** | until stage 4 there is no new game to play, only pieces of it |

## Epic's licence

**Read this as a summary to check, not as legal advice.** Epic's pages refuse to be read by a
program, so the points below come from a web search of 2027-01-01 that quotes them.
The owner should open the two pages before approving the move.

| | What the search reports |
|---|---|
| **Share of sales** | 5% of what the game takes, but nothing on its first million dollars in total. A game that takes 1.5 million would owe 25,000. Godot asks nothing |
| | nothing for a quarter under 10,000 dollars; a lower rate is offered to games that are also on Epic's own store from the start |
| **Use of the engine** | no fee for each person for a company that takes less than 10 million dollars a year, in the text that came with Unreal 5.9, in force since 2026-12-10 |
| **Work done with AI** | older texts forbade giving the engine's material to AI programs. That ban was removed on 2026-10-30, **but only for who accepts the new text**. The text of 2026-12-10 also allows the engine to be used through AI agents, and whoever holds the licence answers for what they do |
| **Our code** | the engine's own code stays under Epic's licence and cannot be put under a free one such as the GPL. Ours is ours *(dante's reading, to check)* |

**The point on AI matters now.** All the work in Unreal is done by AI, and which text the
owner has accepted is not known. **dante asks the owner to read and accept the current one
before window 4.** Until the owner has checked it, as the producer asked on 2027-01-01,
dante reads and copies no more of the engine's code or material, and puts none in
documents or messages. So the code of window 4 is not written either.

**What dante, an AI, and its helper agents have already read** (2027-01-01, all in the
engine installed on this PC, parts of files and not whole ones; the list comes from the
record of the commands given):

- the experimental plugin for vehicles and the vehicle code it rests on;
- the physics: bodies, groups of bodies, contacts, settings;
- the code for things that break, and the plugins that cut them;
- the code for actors, cameras, input, lights, fog, meshes and the screen, mostly the
  files that declare what a program may call;
- parts of the build tools, the version files and the default settings.

Nothing was changed in the engine, and no engine file is in our repository. But the
laboratory's report and inventory (#376, also in the branches of #401 and #429) **describe** in
words how some of that code behaves, with names of files, line numbers, one name and its values.
They stay as they are until the owner has checked the licence; dante can take them out if
it is needed.

Not found: which credits or logo a published game must show, when a release must be
announced to Epic, and whether the new text also covers 5.8.4, the version installed.
They are to be found before anything is published or sold.

Sources: [what changes with 5.9](https://www.unrealengine.com/news/whats-changing-in-the-unreal-engine-eula-with-5-9),
[Epic's list of changes](https://www.unrealengine.com/eula-change-log/unreal),
[licence options](https://www.unrealengine.com/license).

**Engine version.** 5.9 is out; the trial uses 5.8.4, shared with another project on this PC.
Recommended: finish the trial on 5.8.4, then choose in stage 0, when changing costs
least.

## Open risks

| Risk | How bad | When we know | What we do |
|---|---|---|---|
| **Buildings** do not fall well or are too slow with the game's rule | could stop the move | window 4, then stage 2 | try it first; fewer pieces moving at once; the stop point |
| **Many enemies** slow the game | high | window 5, then stage 4 | measure a crowd before writing how it thinks |
| **The laptop** (GTX 1650 Ti) does not hold it. It has no hardware for ray tracing, and there is no measure there in Godot either | high for the laptop, none for the PC | window 5 | simple light on the laptop; the owner says how much the laptop counts |
| The new look costs too much or hides damage and warnings | medium | the test scene | materials before textures; readability checked by who does not know the answers |
| The workshop changes while it is built | medium | before stage 5 | nora's answers first |
| The estimate is wrong | likely | after stage 2 | a new estimate there, with what was measured |
| The two games drift apart | low while Godot is frozen | always | one commit of Godot is the reference; a change to it is a decision |

## What changes in the trial's windows

The trial was made to choose the engine. Now it has to remove the doubts of the move. Window 3
is done. **No change starts without the owner's yes**, and the number of windows stays the
one approved: six and one spare.

| | As approved | Proposed | Why |
|---|---|---|---|
| **4** | a building that Unreal breaks in its own way | **a building that breaks and falls by the game's rule**, cube by cube | the first would be a good show, and would not say whether the game can move |
| **5** | package and measures on the PC | the same, and **a crowd of tanks, and a run on the laptop** | they are the other two doubts. The laptop needs its own go |
| **6** | the owner plays both versions | the owner plays the Unreal one. The same day in Godot only if wanted | the engine is chosen; what counts is whether it is good to play |
| **spare** | for what goes wrong | if still free, **astra's test scene with the vehicle** | the owner has asked about the plain cubes already |

## What the owner is asked

vera puts these to the owner, with the recommended answer first.

1. Read and accept Epic's current licence before window 4.
2. Window 4: by the game's rule (recommended), or as it was approved.
3. Window 5 with the crowd and the laptop: yes (recommended) or no.
4. The plan: approved as it is, with changes, or not.

Later, each at its time: how much the laptop counts (before stage 2), how a stopped part
and a warning look (before stage 4), and what happens to the Godot pull requests that are ready and not
merged. dante's advice for these: they are the reference too, so none is closed before its
rules have been copied.

**What a yes to the plan does not allow:** purchases, deletions, merges, a new engine
version, or a window without its own go.
