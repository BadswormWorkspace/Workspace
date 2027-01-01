# Scrap Arena: what the unmerged Godot pull requests hold

Issue #399, 2027-01-01, by ilan-gameplay-programmer, asked by the producer. Read
from the branches, the issues and the reviews, against `concept/scrap-arena` at
`8152fe9b`. Nothing was run, merged or changed. Brought up to date the same evening at
`6505cf33`, after the owner chose the tank's sounds and #436 was merged.

It says, for each open pull request that touches the Godot game, which rules and
numbers it carries and what closing it would lose. **It does not say which to
close or merge: that is the owner's decision** (`direction.md`, 2027-01-01, "the game moves to Unreal").
What the parent branch already does is in the
[baseline's rules and numbers](baseline-rules.md).

ilan wrote #362 and #377, so those two are not an outside reading.

- **Decided**: the owner's words are recorded. **First value**: chosen by whoever
  built it, for the owner to try. **Measured**: from that branch's own record, not
  taken again here.
- Lengths are in metres, times in seconds, angles in degrees.

## In short

| Pull request | What it is | Decided by the owner | Only on the branch | Merges into the parent |
|---|---|---|---|---|
| [#377](#377-a-dead-side-drags-and-tracks-run) | a dead side drags, tracks run | the rule | how hard it pulls, moving tracks, how enemies cope | no conflict |
| [#364](#364-the-gun-tilts-and-the-crosshair-says-when-it-cannot-reach) | the gun tilts, the crosshair warns | the warning | the whole design, words and numbers | no conflict |
| [#362](#362-the-gunners-seat) | the gunner's seat | the design | the corrected height of the eye, the build | conflict in `arena.gd` |
| [#353](#353-the-tanks-shot-and-blast) | the tank's shot and blast | the four points; shot B, by listening. The blast chosen, E, is not on it | the versions' recipes | no conflict |
| [#361](#361-the-engine-and-the-tracks-heard) | engine and tracks heard | engine B accepted and tracks B chosen, as files | how sound follows driving, the recipes | on top of #353; conflict in `assets.manifest` |
| [#264 and #371](#264-and-371-the-three-proving-city-yards) | three encounter yards, and their measures | the design, and what may stay | the design's text, the playable yards, the measures | no conflict |
| [#369](#369-the-raiders-vehicle) | the raiders' vehicle, a model | the look | the script that builds it, its layout | no conflict |
| [#396](#396-the-unlock-cards-text) | text of the unlock cards | nothing asked | one number and its test | no conflict |

**Three things closing would lose that no other page of the parent branch has:**

1. **The approved design of the three yards.** `direction.md` records the approval;
   the text approved is only on #264 and #371. Rex's engine-independent [sheet](proving-city-yards-sheet.md), merged with #436,
   puts their layout, ways and choices on paper, and links to #371 for the rest.
2. **The design of the gun's reach** (#364). The parent has single lines: the
   gun follows the aim, the crosshair warns.
3. **The recipes** of the raiders' vehicle (#369) and of the tank's sounds (#353,
   #361). Their files are safe (next section); how to make them again is not.

## What closing does, and what it does not

- **Closing deletes nothing.** The branch stays. Even with its branch gone, GitHub
  still serves a closed pull request's commits as `refs/pull/<number>/head`: #190 is
  an example. What is lost in practice is being found: nobody looks for a rule there.
- **The branch of #353 is the base of #361.** Deleting it makes GitHub close #361.
- **The models and sounds stay in the asset store.** All the files that #353, #361
  and #369 add to `assets.manifest` are in the store and in its backup, with the
  right SHA-256 (checked for this page). But the list that says which file goes
  where is in the branch's manifest.

## Decisions recorded only on GitHub or on a branch

These are the owner's answers that `direction.md` does not have yet. They hold
whatever happens to the pull requests, and would be the cheapest thing to save.

| Decision | Where it is |
|---|---|
| When the gun cannot reach, the crosshair changes and says so; the gun keeps its angles («A») | issue #351 |
| One enemy tank in the depot yard instead of two, so that the tower and disarming stay («A»). Not built on any branch; #436 writes it down | issue #218, comment of 2027-01-01 11:36 UTC |
| The first versions A and B of the shot are rejected («non e' realistico»); of the blast, A is to change and B is rejected | issue #347 |
| Engine A and B accepted at idle and under load; tracks B accepted, tracks A rejected. By file, in the audio review | issue #348 |
| The tank's sounds: shot B, shell's blast E, tracks B («Sparo: B · Scoppio: E · Cingoli: B»). By listening to the files, for Unreal and not for the Godot game; not heard in a game | issues #347 and #348, comments of 2027-01-01 20:40 UTC |
| The raiders' vehicle: final look approved, exhaust shortened | pull request #369 |

## #377: a dead side drags, and tracks run

Branch `365-one-track`, issue #365. `qa: approved` at `285d7032`, its head. The
owner was trying it when the move to Unreal was decided; no verdict on how it feels
in Godot is recorded.

**Rules**

- When nothing drives a robot on tracks or wheels on one side any more, lost or
  stopped, that side drags and the robot pulls round towards it. *Decided*; the
  words are in `direction.md`. For enemies too: the producer's reading.
- How hard comes from the robot: a push beside the centre of mass turns it, for each
  metre driven, by `distance × mass / moment of inertia`, times a share that the
  ground lets through. Backing up pulls the other way; standing does not turn.
- One working wheel or track on each side is enough to go straight, whatever their
  quality. What drives within 0.25 of the middle drives both sides.
- A tank told to turn where it stands swings round its dead side.
- An enemy on one track lets itself be pulled, turns back past its way, and weaves.
- Tracks are seen to run, each at the speed of its own side over the ground.

**Numbers**

| Number | Value | Kind |
|---|---|---|
| Share the ground lets through | 0.5 tracks, 0.25 wheels | first values |
| How far off its way an enemy tank is pulled before it turns back | 15° | first value |
| Links of a track drawn lighter, so that the movement shows | one in 6, of 78 | first value |
| Under this speed a track is drawn standing | 0.02 m/s | first value |
| Tank without one track, forward held 2 s | turns 74°, at 4.6 m/s instead of 7 | measured |
| Vehicle without one side's wheels, the same | turns 54°, at 8.1 m/s instead of 14 | measured |
| Enemy tank without a track, in 15 s | covers 27 m, a whole one 65 | measured |
| A piece to collect 20 m away, in eight directions | always reached: at most 26 s the tank, 13 s the vehicle | measured |

**Closing it loses:** the formula and how enemies cope, in Godot; the moving tracks
(mesh, shader and the track's wheel data); the test and the measures.
**What stays anyway:** the rule, in `direction.md`. The two shares and the formula
are also in the rules code of the Unreal trial (#411, #429), which are not merged
either. That trial drives the vehicle only, and by forces adds half of this pull. The
tank on one track, the weaving enemy and the moving tracks are nowhere else.
**It matters most for the move:** the trial's comparison is made on this branch at
`285d7032`, not on the parent. The tank's and the vehicle's
[passports](certification/tank-4f9b6515.md) also name it as what fixes Q01.3 and Q01.6
(the vehicle's, Q01.6 only).

## #364: the gun tilts, and the crosshair says when it cannot reach

Branch `351-gun-reach`, issue #351, by lena. `qa: approved` at `a11cc86c`, its head.
The owner has not tried it.

**Rules**

- When no gun of the player can reach the aim, a struck circle takes the place of the
  crosshair's four arms, with words under it. *Decided* that it warns; shape and words
  are lena's.
- The words: "Too low for your gun", "Too high for your gun", "Your gun cannot turn
  that far". With two guns it warns only when neither would fire. With none left, or
  while the turret is still turning there, it does not warn.
- The reach is read with the arc that firing uses, so the two cannot disagree. No
  firing arc changes.
- The player's gun tilts towards the aim within its limits, and what is hit is what
  is seen: mesh, colliders, damage and muzzle move together. The arc is measured from
  the untilted gun. A stopped gun stays as it was. Enemies' guns do not tilt. The
  owner had complained that the gun does not follow; how it tilts was not asked.

**Numbers**

| Number | Value | Kind |
|---|---|---|
| Speed of the tilt | 90° a second | first value |
| Point it tilts about, ahead of the barrel's back end | 1 the vehicle's gun, 0 the others | first value |
| Size of the words | 16 px at 900 lines, scaled with the window | first value |
| Nearest ground the gun can hit | about 13 from the tank's muzzle, 6 from the vehicle's | worked out, in the design |

**Closing it loses:** `gun-reach-design.md`, the only page with this design; the code,
its two tests and the captures.
**What stays anyway:** the choice «A», on the issue; a line in the
[HUD views](hud-views-design.md) and in the wiki.
**Known defect it records:** at its lowest, the vehicle's gun looks lifted off the turret.

## #362: the gunner's seat

Branch `338-gunner-seat`, issue #338. `qa: approved` at `c5bc9719`, its head. It no
longer merges by itself: one place in `arena.gd`. The producer's word of 2027-01-01 is
to leave the conflict until the owner has tried it and chosen.

**Rules.** The [approved design](first-person-design.md) is on the parent, with most of
the numbers: the eye 1 to the left, shake and kick at half, the chevron past 15°, the
hit's arc for 1 s and three at most, the edges in the outer 15%. The branch adds or
corrects:

| What | On the parent | On the branch |
|---|---|---|
| Height of the eye over the machine | 0.75 | **1**: from 0.75 the tank keeps the 24 px round the crosshair clear down to 23° only, not the 25° asked; from 1, down to 31° (vehicle 26° and 29°) |
| Where the choice of view is kept | with the unlocks | a file of its own, `user://view.cfg` |
| Ceiling and wall | not said | a ceiling brings the eye down, a wall brings it in |
| Steps of the ground | smoothed | the eye lags at most 0.5 |
| Hits from the same side | not said | within 40° they are one arc; the machine's own rams show none |
| Cabin's edges | one model, for the art side | four plain bars that take 3% of the screen on each side |
| Warned attacks | always an arrow | built: in the seat also for an enemy in view |

All the branch's numbers are first values.

**Closing it loses:** the correction to 1, which the design on the parent does not
have; the chevron and the hit's arc, which serve the view from behind too; the camera
code, two test files and the captures.
**What stays anyway:** the design and both of the owner's decisions, the one on the
driver's cabin too.
**Not in it:** the line that names a part stopped or lost (#356).

## #353: the tank's shot and blast

Branch `347-tank-shot-and-blast`, issue #347, by teo-audio-vfx. `qa: approved` at
`ac90a52e`, its head. The owner chose by listening, for Unreal: the shot is version B,
whose three takes are this branch's; the blast is E, made later and not on it.

**Rules.** The four points (in the open, dry, short tail; one weapon; engine and tracks;
chosen in the game) are *decided*, in `direction.md`. The branch adds that **N** changes the
version, every start is on A, a restart keeps the choice, and a shell's blast has
its own sound, apart from a barrel's.

| Version | Shot | Blast | Shot lasts | Blast lasts |
|---|---|---|---|---|
| A | a real 120 mm tank gun, as recorded | a library's explosion | 1.4 | 2.0 |
| B | the same, its low end raised | two explosions behind a real crack, with debris | 1.4 | 2.0 |
| C | a library's light naval cannon, tail cut | the same gun, slower, with debris | 1.3 | 1.6 |

A shot is shorter than the 1.5 between two, so tails do not pile up. That answers the
owner's complaint, and the sounds on the parent do not: they last 3.8 to 5 (issue #347).

**Closing it loses:** the recipe `build_tank.py`, the sources and licences in the audio
README, the list of the files, the switch in the game and its test.
**What stays anyway:** the four points and the choice, on the issue; the sound files, in
the store; the recipe of blast E, merged with #459. #475, open and not merged, lists the chosen
files with their sources, outside the Godot game.
**Still only here:** the recipe of shot B, the one chosen.

## #361: the engine and the tracks, heard

Branch `348-engine-and-tracks`, issue #348, by teo-audio-vfx. `qa: approved` at
`a3006844`, its head. It holds the commits of #353 and goes after it, with its base moved.

**Rules**

- Every machine on tracks, the player's or an enemy's, sounds where it stands: engine
  idling, engine under load, tracks. *Decided.* Machines on wheels have no such
  sound, and a destroyed one falls silent.
- Speed, turning and speeding up move the engine from idle to load and raise its
  pitch; tracks are as loud and high as they run, also turning on the spot.
- **B** changes the version. Every start is on version B, a real Leopard 2A5.

**Numbers,** all first values of `drive_sounds.gd`

| Number | Value |
|---|---|
| Level in the mix | engine −9 dB, tracks −11 dB |
| Full level within, heard up to | 12, 120 |
| Engine's pitch, no load to full | 0.9 to 1.25 |
| Tracks' pitch, slowest to fastest | 0.6 to 1.15 |
| Load rises, falls, a second | 2.5, 1.2 |
| Turning on the spot counts as | 0.6 of full motion |
| Speeding up adds to the load | 0.4 |
| Each machine's own pitch | 0.96 to 1.04, by chance |

**Closing it loses:** the rule of how the sound follows driving, written nowhere else;
the recipe `build_engine.py`; the sound of the source video as a listed asset, from which #353's
recipe can be run again too.
**What stays anyway:** the decision that they are heard; the files, in the store; the
choice of engine B and tracks B, on the issue, and their list once #475 is merged. Their recipe,
`build_engine.py`, is still only here.
**Not checked there:** nobody has heard them in the game.

## #264 and #371: the three Proving City yards

Branches `218-proving-city-encounters` and `218-proving-city-redraw`, issue #218, by rex.
`qa: approved` at `fafa0b53` and `c71cfa9a`, their heads. #371 holds every commit of #264 and
corrects its record: **read #371.** New files only, no game rule.

**The yards.** All are first values, on flat ground, with one wave of siege tanks.

| Yard | Size | What is in it | Ways to win designed |
|---|---|---|---|
| Overpass | 60 × 80 | a slab on four pillars over a street between containers, a side lane | drop the deck; flank; shoot off the cannon |
| Old-town square | 56 × 76 | an 18 × 18 square, a 3.5 alley the tank cannot pass, two breakable walls with openings of 3.75 | the alley; the window; the breach |
| Depot tower | 60 × 60 | a water tower, four container stacks, two tanks | bring the tower down; one at a time; disarm |

**Rules of the design, decided:** each yard has at least three ways that differ in where
one goes or what one destroys, one choice with a cost on both sides, and a part for
destruction. Shooting head-on may stay the quickest way, with no new rule (`direction.md`).

**Measured,** by a scripted player that aims exactly and never dodges, three runs each.
A way "holds" when it wins two of three:

- every way holds but two, both in the depot: the tower and disarming. The owner's
  answer is one tank there, and it is not built;
- head-on is the quickest in all three: 9.8, 41.2 and 20.4 s in the middle run;
- a falling slab takes 4 to 5% of a siege tank; the water tower's tank takes 290 to 1630 of 5280;
- the vehicle passes the alley with 0.25 to spare on each side;
- three ways to make shooting head-on slower were tried and not taken.

**Closing both loses:** the approved design's text, the plan, the yards with their tests, the
scripts of the runs and the record. Four fixes on the parent (#282 to #285) were proved on
these yards, and [the first encounter's proposal](first-encounter-proposal.md) quotes
the tower's figures from here.
**Closing #264 alone loses nothing,** if #371 stays.
**What stays anyway:** the approval and the answer on head-on, in `direction.md`; the
answer of one tank in the depot, on the issue; the layout, ways and choices, in the sheet. Its
links to `c71cfa9a` need that commit to stay reachable.
**Not checked there:** nobody has played the yards.

## #369: the raiders' vehicle

Branch `322-raiders-vehicle-model`, issue #322, by mira-artist. CI green at `94c2220f`, its head;
no QA verdict found on it. The game does not load this model.

**What it carries.** The look of a faction's vehicle, *approved by the owner* on 2027-01-01,
and its division into parts, of 0.5 cubes:

| Part | Cubes | Box, in cubes (wide × high × long) |
|---|---|---|
| `raider_hull` | 129 | 4 × 5 × 12 |
| `raider_cab` | 24 | 4 × 2 × 3 |
| `raider_turret` | 18 | 2 × 2 × 5, turns all the way round |
| `raider_gun` | 4 | 2 × 1 × 2, tilts from −8° to 40° |
| `raider_wheel`, four | 11 each | 2 × 3 × 3 |

The core stands inside the lower cab. There is no mass, health or damage: it has never
been a machine of the game.

**Closing it loses:** the Blender script and the layout, the only way to make the model
again or change it; the wheels' motion check for it; the list of its files.
**What stays anyway:** the chosen picture, in `direction.md`; the model's files, in the
store. Nothing here depends on Godot but the import settings, and the plan of the
move takes the models' shapes from such scripts.

## #396: the unlock cards' text

Branch `392-unlock-card-text`, issue #392. CI green at `801b63a2`, its head; no QA verdict found.

**What it carries.** The line that says what a block is for goes from 14 to 16 px, the
least that [the first ten minutes](first-ten-minutes-design.md) ask for at 900 lines (U7).
A test looks at every module type's card.

**Closing it loses:** the fix and its test; the parent stays at 14 px and breaks its own
rule. **What stays anyway:** the rule, U7.

## The others

- **#426**, a test made steady (#413), was merged while this page was being written.
- **#276**, the trailer's storyboard: text only, no game rule.
- **#403**, a diagnostic for a test of the studio's own tools (#402): not the game.
- **Unreal and the move** (#376, #401, #411, #429, #430, #434), **renders** (#431), **paper on
  the garage, the HUD and the yards** (#435, #436, #437) and **the studio on `main`** (#270, #312): no
  Godot code, outside this page.
- **#190**, the asset gallery, is the only pull request into this branch closed without a merge.
  It holds no game rule.

## If they were merged instead

- **Two conflicts,** both small and seen by simulating the merge, again at `6505cf33`: #362 in `arena.gd`, #361 in
  `assets.manifest`.
- **Between themselves** the branches conflict only where #361 does, in the same file. That says
  nothing about how they behave together: #364 and #377 both change how robots work, and
  have never run in one game.
- **#364 and #377 make the yards' measures old:** they were taken without them.
- CI does not run the Godot tests. A merge would need the suite run again on the result.

## If one is closed: what to save on paper first

| Pull request | The least that keeps its rules |
|---|---|
| #377 | the formula and the two shares, and how an enemy on one track drives |
| #364 | `gun-reach-design.md` |
| #362 | the height of 1 and why, in the design |
| #353, #361 | the audio README and the two recipes, which made the shot, engine and tracks chosen; the table of numbers above |
| #264, #371 | the sheet has the yards; the design and the record, from #371 |
| #369 | `build_raider.py`, `raider_layout.json`, the manifest's lines |
| #396 | nothing: U7 says it |
