# Scrap Arena: taking Godot out, the inventory and the order

Issue #399, by vera-partner, 2027-01-02. What it answers is in
[`direction.md`](../../projects/scrap-arena/direction.md), "Unreal is final, and Godot leaves the active branch":
**in the end no file of Scrap Arena on the active branch mentions the old engine, by name or otherwise.
The mentions stay in Git's history only, and the decisions about the game stay in neutral words.**

**Steps 0, 1 and 5 are on the parent branch. Nothing is deleted or moved yet.** What is closed is said below.
Read on `concept/scrap-arena` at `cd94a42d` and on the top of the Unreal trial, #552 at `76e065d1`. With lists by
dante and ilan (code), mira and astra (models and art), teo (sounds), pip (issues and pull requests).

## In short

- **The demo that is ready does not need Godot to build or to play.**
- **The folder `game/` cannot go yet.** The Unreal trial still takes models and sounds from it, and its rules
  were generated from an old commit of it, now kept by the tag `scrap-arena/rules-source`.
- **The Unreal code is on the parent branch** since 2027-01-02, and so are the rules that only the old pull requests held.
- What is left: move what is shared, take out the comparison, and only then remove. The moves wait for the end of P0.

## What needs the owner's yes

"Close" and "merge" in the tables below are proposals, but for the numbers named here.

- **Line 1 is done:** the chain of the trial, #376 to #552, is merged on the owner's yes of 2027-01-02.
- **The first closings are done,** on the owner's yes of the same day, by number: the pull requests #264, #353, #361, #362,
  #364, #369, #371, #377, #396 and the issues #206, #268, #337, #392, #418. What had to be saved first was read by
  quinn-qa on the parent branch at `d00d81fa`. Two limits: the measures of #371 were not compared line by line, and
  the numbers of #361 come from `a3006844`, on its own branch, which is not deleted.
- **After saving,** as the partner reads "poi aggiorniamo e salviamo e chiudiuamo quelle": #221, #265, #389 close;
  the issues marked "rewrite" are updated and stay open; #399 closes last.

- **No issue is closed, and no pull request is closed or merged,** without the owner's yes to that exact
  number. A list can be approved in one answer only if it names every number.
- **As the partner reads it, lines 2 to 9 have the owner's yes.** The words, on 2027-01-02, were "si a rimuovere
  godot": they name no line. Each goes in its order, after what it needs, and only when its check by hand has passed.
- **The Unreal code goes in and the assets are moved before anything is removed.** So said the question to which the
  owner chose B, as the coordinator put it, and the conditions in the producer's words.
- Each opening of Unreal or Blender has its own yes.

## What Unreal still takes from it

| What | Where | If it goes too early |
|---|---|---|
| The models of the vehicle and the tank | `game/data/models/vehicle`, `.../tank`, in the main checkout and the asset store | the trial cannot bring them in again, on this PC from zero or on another |
| The hits on steel and concrete | `game/data/audio/impact/impact_steel_*`, `impact_concrete_*`, in the asset store | those hits are silent |
| The source of the rules' data | commit `285d703`, read by `export-rules.mjs` and `export-pieces.mjs` | **every working stage of `run.ps1` stops,** the build and the play included: each one first checks `GameData.h` and `PieceData.h` against that commit |
| The runs of Godot used to compare driving and shots | `.superpowers/trial/reference`, and `.superpowers/trial/played-from.txt`, without which they are not accepted; on one PC only, not in Git | the comparison cannot be made again |
| The building's cube models | `game/data/models/kit/*_cubes.glb` | needed only if those models change |

Nothing here needs Godot to run, but for the stage `reference` of `run.ps1`, which is not used any more, and
`all`, which includes it. Today only the stage `try` takes the old runs by itself. It stops accepting them if
`scenarios.json`, `reference.gd` or `export-rules.mjs` change, so a last comparison, if one is wanted, comes
before step 5.

## The inventory

Numbers change, so here are the commands that give them, from the root of the repository.

| Group | How to list it | Proposed |
|---|---|---|
| Code, scenes, shaders, tests, tools | `git ls-files projects/scrap-arena/game ':!projects/scrap-arena/game/data'` | remove |
| Data: machines, modules, pieces, materials | `git ls-files projects/scrap-arena/game/data` | keep the numbers and the layouts in a neutral form, then remove |
| Models and sounds | `grep scrap-arena/game/data assets.manifest` | **move, never delete** |
| Recipes that write into `game/` | `git grep -l game/data -- projects/scrap-arena/art projects/scrap-arena/audio` | keep, with the new path. `art/shared/cel_preview.py` stays too: in spite of its name, `base_pipeline.py` uses it |
| Checks of the old light and haze: `check_palette.py`, `check_places.py`, `check_effects.py` | `git ls-files 'projects/scrap-arena/art/bible/check_*.py'` | remove after the first pictures from Unreal have answered the same questions |
| Evidence of the Godot game | `git grep -l -i godot -- projects/scrap-arena/evidence` | remove what only proves Godot; keep what supports an approval of the look or of a sound, and all of `evidence/unreal-lab`, which proves the choice of Unreal. What is kept is reworded so that it stands without the old engine |
| Design pages | `git grep -l -i godot -- docs/scrap-arena` | keep the rules, take out the engine; the pages `unreal-lab-*` and `unreal-trial-*` keep the results of Unreal; the comparisons go |
| Names and comments in the Unreal code | `git grep -n -i -E 'godot\|\.gd\b' -- projects/scrap-arena/unreal-lab`, once it is on the branch | rename, with the same numbers |
| Pages that are only about Godot | `baseline-manual.md`, `unmerged-godot-census.md`, the old code plans | remove, once their rules are written elsewhere |
| `baseline-rules.md` | | keep until Unreal has its own page of rules and numbers |
| The balance numbers, `balance-matrix.md` | `evidence/balance-220/balance_matrix.gd` makes them, and needs `game/` | say that they cannot be made again, and measure in Unreal (#290) |
| Old cards | `git grep -l -i godot -- workspace/2026-12-25_scrap-arena` | archive |
| `direction.md` | `git grep -n -i godot -- projects/scrap-arena/direction.md` | last of all: keep every decision about the game, in neutral words; take out the sections only about Godot, and the quotes that name it. Before the pull request, a list of the decisions shows that none was lost |

**Not touched:** the Tenmark project and the card of the hand-tracking game, which use Godot; the Workspace
app's own Godot adapter and its tests; third-party skills; the history of Git.

## Where the models and the sounds go

From the lists of mira-artist (models) and teo-audio-vfx (sounds), 2027-01-02, read only. Paths are under
`projects/scrap-arena/`. **Every model and sound that `assets.manifest` names is in the store and in its external
backup.** The models, and the sounds that are the studio's own or in the public domain, were compared by SHA-256
and are equal. The library sounds were compared by name and size only, because of the hold on them.
The shared sources of the sounds were added to the external backup the same day and compared by hash, as the
producer reports.

| Group | Today | Proposed |
|---|---|---|
| Vehicle, tank, building kit, the other machines | `game/data/models/<name>` | `models/<name>`, the same folder names |
| Locomotive, tank detail, sources, studies | `art/` | stay |
| The raiders' vehicle | only on the branch of #369, with no line in the parent's manifest | `models/raider`, once its recipe is saved |
| Hits on steel and concrete, cannon | `game/data/audio/impact`, `.../cannon` | `audio/impact`, `audio/cannon` |
| Fuses made by the studio, `fuse_1` to `fuse_3` | `game/data/audio/library` | `audio/fuse`, apart from the library |
| The tank's chosen sounds, the vehicle's engine | `audio/tank`, `audio/library` | stay |
| The rest of the library | `game/data/audio/library` | `audio/library`, **held**: see below |

- **The library sounds wait.** Moving them copies files whose licences the owner has still to confirm. Until then
  no AI session moves them: a person does it, or it is done after the answer. Unreal uses none of them.
- **A move adds the new path and leaves the old one in the store** until the trial reads the new one. The store's
  tool has no "move" or "remove": the old lines leave `assets.manifest` by hand, in the same pull request.
- **What changes with the paths:** the build scripts and the `*_layout.json` files under `art/`, the gallery,
  `check_cubes.py`, `scripts/asset-store/rules.mjs` (its extra folder), the headers of the sound recipes, the
  README of the sounds; in Unreal `run.ps1`, `check-machines.mjs` and `ScrapShow.cpp`.
- **The art recipes read `game/data/modules/core.tres`** through `base_pipeline.py`. Its numbers need a neutral home
  in step 2, or no machine can be built again.
- **After the merge, each checkout that builds runs `npm run assets -- restore`,** the main one first.

## The pull requests

pip-playtester read in full those that could close. "Save first" is a condition: without it the number is not
put to the owner.

| Number | Proposed | Save first |
|---|---|---|
| #264 | close | nothing: all of it is in #371 |
| #353 | close, after #361 | nothing: the recipes and the chosen sounds are on the parent branch |
| #361 | close | how the sound follows the driving: when it rises, volumes, pitch, distances |
| #362 | close | the eye at 1 m and the free aim, into `first-person-design.md`, which still says 0.75 m |
| #364 | close | `gun-reach-design.md`, which exists only there |
| #369 | close: recovered with #569. It was not to be closed as it was | the raiders' vehicle has a look the owner approved and is not code of the old engine. A new pull request without `game/`: its script, layout and evidence, the change to `motion_checks.py`, its manifest lines at the new paths |
| #371 | close | the approved text of the three encounters, `proving-city-encounters-design.md`, and its measures |
| #377 | close | the tag on `285d703` (done); how hard a dead side pulls, how enemies cope, the tracks that move |
| #396 | close | nothing |
| #376, #401, #411, #429, #451, #471, #490, #492, #496, #543, #546, #548, #551, #552 | keep: the Unreal trial, each built on the one before | |
| #519, #549 | keep: corrections to the pages of the first scene | |
| #430 | update: the approved plan, without the comparison | its section on Epic's licence |
| #444 | update, and merge **in step 5, before `game/` goes**: it is the list of rules and numbers to copy | the defaults written in the scripts, and gravity and damping, which are in no data file |

**The [census](unmerged-godot-census.md) is emptied before it goes:** on the parent branch it is the only copy of
several numbers of #364 and #377.

## The issues

Read in full by pip-playtester, with their comments. Every issue that closes gets a comment with the reason.

| Number | Proposed | Save first |
|---|---|---|
| #206, #268, #392 | close: about the old build only | nothing |
| #221 | close | its table of criteria, which are requests of the player; #145 is not closed with it |
| #265 | close | the questions for the trial by hand |
| #337 | close: built and merged (#345) | nothing: the values are in `brick-and-sheet-metal-design.md` |
| #389 | close | "at most three flashes a second" without a link to the old code; the choice between a slower flash and none, never made, goes where the warning is drawn |
| #418 | close: a defect not to be copied | the case that shows it, into #444 |
| #399 | close last | the decisions written only in its comments |
| #218 | rewrite | the approved design, from #371 |
| #290 | rewrite: in Unreal the values are measured from the start | ilan's two comments and `evidence/320-salvage-rule.md` |
| #338 | rewrite | as #362 |
| #348 | rewrite | as #361 |
| #351 | rewrite | as #364 |
| #365 | rewrite | as #377 |
| #305, #347, #356, #363, #417 | rewrite | nothing |
| #368, #216, #383, #386, #400, #450 | keep, and correct a line | |
| #339, #370, #398 | keep. The last two are the laboratory's open work, until the owner has chosen | |
| #281 | **to choose:** the trial of the faction colours, made again in Unreal or dropped | the way of reading it blind, and of counting its cost |
| The rest, `gh issue list --state open` | keep | |

Closed issues stay as they are: they are history. No new issue repeats one of these: the work is tracked in #399.

## The order

What has a yes, and what still waits for one, is [above](#what-needs-the-owners-yes). Each line from 1 to 9 is a pull request,
or a few small ones, that can be reverted, with quinn-qa's review.

**A green CI proves nothing here.** ilan-gameplay-programmer reports having tried the steps on a copy outside the
repository: with `game/` gone, the fast checks of the CI still pass. The [report][ilan] says what was run and what was
only read; nobody has repeated it. No workflow starts Unreal, the gallery's tests or the trial's.
So each line has a check made by hand, and its result is written in the pull request.

| | Step | Check by hand |
|---|---|---|
| 0 | **Make it safe. Done on 2027-01-02, with the owner's yes to this step only,** but for the contents of the library sounds, which wait for the licences. Tags: `scrap-arena/rules-source` on `285d703`, and `scrap-arena/before-cleanup-2027-01-02` on `8f761fe6`. `.superpowers/trial/reference` and `played-from.txt` are copied to the external disk, equal by hash. If `game/` changes before line 8, one more tag is needed | `git fetch --tags` in each checkout, then both exporters with `--check` |
| 1 | **Bring Unreal in:** the chain of the trial, each number with its yes. By ordinary merges, or all at once from the top: squashing them one by one can give false conflicts | the stages `first-scene-rules`, `building-rules`, `machines-rules`, and one build of Unreal |
| 2 | **The core's numbers** get a home outside `game/`, and `base_pipeline.py` reads them there | its own test, in Blender |
| 3 | **The sounds** Unreal uses and the other free ones: manifest, recipes' instructions, `audit.tsv`, gallery, `ScrapShow.cpp`. The library follows after the licences | `test:assets`, the gallery's tests, a play with sound |
| 4 | **The models:** manifest, recipes, layouts, gallery, `run.ps1`, `check-machines.mjs` | the gallery's tests, the stage `machines` |
| 5 | **Save the rules:** #444, with the constants written in the scripts; the design pages of #362, #364 and #371; the numbers of #361 and #377; the raiders' vehicle from #369 | read against the tag: each "save first" above is on the parent branch |
| 6 | **Split the tests of the rules:** in `rules-test/main.cpp` the plain tests of driving, shots and salvage stand together with the comparison, and the stage `rules` stops before them without the old runs | the plain tests pass with no old runs there |
| 7 | **Take out the comparison:** `reference.gd`, its stage and its option. `GameData.h` and `PieceData.h` become ordinary sources, and the exporters go | the trial's own tests, and the stages of line 1 |
| 8 | **Remove `game/`** and the pages and probes only about it | the gallery's and the trial's tests, one build of Unreal, a play |
| 9 | **The name leaves the pages that stay,** then `direction.md`, then this page | `git grep -i godot -- projects/scrap-arena docs/scrap-arena workspace/2026-12-25_scrap-arena` finds nothing |
| 10 | **Issues and pull requests,** closed or rewritten as above, as soon as what each must save is safe | each has its reason written |
| 11 | **The PC:** old worktrees and local copies, one by one, each with its owner's word that nothing is unsaved. None that holds untracked files is deleted | |

Lines 2, 3 and 4 do not depend on one another, and 5 and 6 can go beside them. 7 needs 5 and 6. 8 needs all of them,
the library's sounds included.

- **Nothing is removed until two things are safe:** the Unreal pull requests (1), and what Unreal takes from
  `game/` (2 to 7).
- **The demo comes first** (#545). Lines 1 to 9 wait for a moment when nobody is building or trying it, and each
  opening of Unreal or Blender has its own yes.
- **The gallery must never list the library.** What it leaves out is one fixed path in `build.mjs`. If the library
  moves and that line does not, every bought sound is listed while its tests pass. They change together, with a
  test on the manifest's real paths. Two sounds in `audio/library` are already missed today: that is mended first.
- **The data files are not enough.** The exporters also read constants inside the scripts, and the workshop, the
  unlocks, the waves, the enemies' choices, the reactor's chain and the gun's arc have no twin in Unreal yet.
- **Nothing is taken out of Git's history,** so every step can be undone, and the tags keep the old numbers.
- **The Godot program on the PC stays:** Tenmark uses it. So does the Workspace app's adapter: taking it out breaks
  `npm test`.
- **Two texts outside the project name the engine too:** `context/goals.md`, where only Scrap Arena's lines change,
  and `studio/roles/gameplay-programmer.md`, which the producer changes.
- **Files outside Git are the real risk.** Models and sounds are not in Git, so a folder deleted by hand does
  not come back with a revert. Their paths change through the asset store, and nothing is deleted by hand.

## Not checked

The pull requests to keep were not read again. On the parent branch, with the chain merged, the trial's own tests
pass; at `d00d81fa` Unreal builds
([report](https://github.com/BadswormWorkspace/Workspace/issues/545#issuecomment-8304304032)) and the demo was played to
its end by hand ([report](https://github.com/BadswormWorkspace/Workspace/issues/545#issuecomment-8304341027)). Godot,
Blender, the full `npm test` and the checks of the app's interface were not run without `game/`. Which of the
Python evidence still matters was not asked to its authors.

[ilan]: https://github.com/BadswormWorkspace/Workspace/pull/554#issuecomment-8302869792
