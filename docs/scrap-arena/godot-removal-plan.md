# Scrap Arena: taking Godot out, the inventory and the order

Issue #399, by vera-partner, 2027-01-02. What it answers is in
[`direction.md`](../../projects/scrap-arena/direction.md), "Unreal is final, and Godot leaves the active branch":
**in the end no file of Scrap Arena on the active branch mentions the old engine, by name or otherwise.
The mentions stay in Git's history only, and the decisions about the game stay in neutral words.** **This page is a proposal. Nothing was deleted, moved, closed or merged to write it,** and no engine was
opened. Read on `concept/scrap-arena` at `cd94a42d`; what the Unreal trial uses was listed by dante from its
code at `76e065d1` (#552).

## In short

- **The demo that is ready does not need Godot to build or to play.**
- **The folder `game/` cannot go yet.** The Unreal trial still takes models and sounds from it, and its rules
  were generated from an old commit of it that only the branch of #377 holds.
- **All the Unreal code is on branches that are not merged.** If `game/` went first, `concept/scrap-arena`
  would hold no game at all.
- So: make it safe, bring Unreal in, move what is shared, and only then remove.

## What needs the owner's yes

"Close", "remove" and "merge" in the tables below are proposals, never permissions.

- **No issue is closed, and no pull request is closed or merged,** without the owner's yes to that exact
  number. A list can be approved in one answer only if it names every number.
- **No tag is pushed, and nothing is moved or removed,** without the owner's yes to that exact step.
- A yes to this plan is a yes to its order. It covers none of the above, unless the question said so.

## What Unreal still takes from it

| What | Where | If it goes too early |
|---|---|---|
| The models of the vehicle and the tank | `game/data/models/vehicle`, `.../tank`, in the main checkout and the asset store | the trial cannot bring them in again, on this PC from zero or on another |
| The hits on steel and concrete | `game/data/audio/impact/impact_steel_*`, `impact_concrete_*`, in the asset store | those hits are silent |
| The source of the rules' data | commit `285d703`, read by `export-rules.mjs` and `export-pieces.mjs` | `GameData.h` and `PieceData.h` are in Git and still build, but cannot be generated again |
| The runs of Godot used to compare driving and shots | `.superpowers/trial/reference`, and `.superpowers/trial/played-from.txt`, without which they are not accepted; on one PC only, not in Git | the comparison cannot be made again |
| The building's cube models | `game/data/models/kit/*_cubes.glb` | needed only if those models change |

Nothing here needs Godot to run, but for the stage `reference` of `run.ps1`, which is not used any more, and
`all`, which includes it. Today only the stage `try` takes the old runs by itself. It stops accepting them if
`scenarios.json`, `reference.gd` or `export-rules.mjs` change, so a last comparison, if one is wanted, comes
before steps 3 and 4.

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
| Old cards | `git grep -l -i godot -- workspace/2026-12-25_scrap-arena` | archive |
| `direction.md` | `git grep -n -i godot -- projects/scrap-arena/direction.md` | last of all: keep every decision about the game, in neutral words; take out the sections only about Godot, and the quotes that name it. Before the pull request, a list of the decisions shows that none was lost |

**Not touched:** the Tenmark project and the card of the hand-tracking game, which use Godot; the Workspace
app's own Godot adapter and its tests; third-party skills; the history of Git.

## Where the models and the sounds go

From the lists of mira-artist (models) and teo-audio-vfx (sounds), 2027-01-02, read only. Paths are under
`projects/scrap-arena/`. **Every model and sound that `assets.manifest` names is in the store and in its external
backup.** The models, and the sounds that are the studio's own or in the public domain, were compared by SHA-256
and are equal. The library sounds were compared by name and size only, because of the hold on them.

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
  in step 3, or no machine can be built again.
- **After the merge, each checkout that builds runs `npm run assets -- restore`,** the main one first.

## The pull requests

| Which | What they are | Proposed |
|---|---|---|
| #264, #353, #361, #362, #364, #369, #371, #377, #396 | they change `game/` | propose to close, each by its number, after saving what only they hold |
| #376, #401, #411, #429, #451, #471, #490, #492, #496, #543, #546, #548, #551, #552 | the Unreal trial, each built on the one before | keep: they are the game now |
| #519, #549 | corrections to the pages of the first Unreal scene, straight on the parent branch | keep |
| #430, #444 | the plan of the move, and the rules it copies | bring up to date: no more comparing |

What closing would lose is in the [census](unmerged-godot-census.md): the approved design of the three yards
(#264, #371), the design of the gun's reach (#364), and the recipe of the raiders' vehicle (#369).
The recipes of the tank's sounds are no longer only there: the parent branch has them whole. What #353 and #361
still hold alone is how the sound follows the driving: volumes, pitch and distances, to be written on paper. #377 also holds the commit `285d703`.

## The issues

By title and by part of the texts: each one is read in full before it is touched. Every issue that closes gets
a comment with the reason.

| Group | Issues | Proposed |
|---|---|---|
| Only about the Godot build | #206, #221, #265, #268, #389, #392, #399 | propose to close, each by its number: #399 last, when the clean-up is done |
| A rule or a wish that holds in Unreal | #218, #281, #290, #305, #337, #338, #339, #347, #348, #351, #356, #363, #365, #368, #417, #418 | keep, and rewrite for Unreal |
| The evaluation of Unreal | #370, #398 | keep: it is the laboratory's open work. They close only when the owner has chosen |
| Names Godot only in passing | #216, #383, #386, #400, #450 | keep, and correct the line |
| The rest | `gh issue list --state open` | keep |

Closed issues stay as they are: they are history.

## The order

Each step waits for its own yes, as [above](#what-needs-the-owners-yes). A step that changes files is a pull
request of its own that can be reverted, with quinn-qa's review.

| | Step | It is done when |
|---|---|---|
| 0 | **Make it safe.** A Git tag on `285d703` and one on the last `concept/scrap-arena` that holds Godot; a copy of `.superpowers/trial/reference` and `played-from.txt`; the asset store checked against the manifest and its backup | both tags are on GitHub, and every file is found. Done for the models and the free sounds; the library's contents are still to be compared |
| 1 | **Bring Unreal in.** The chain of the trial's pull requests goes into `concept/scrap-arena`, each number with its yes. By ordinary merges, or all at once from the top: squashing them one by one can give false conflicts | the game that is played is on the parent branch |
| 2 | **Move the shared models and sounds** out of `game/`, with the manifest, the recipes and the trial's paths in the same pull request | the trial builds, and its checks of the files pass |
| 3 | **Save the rules.** What only the Godot pull requests hold goes on paper; the data of the rules gets its home in Unreal | nobody needs `game/` to know a rule |
| 4 | **Take out the comparison:** the stage `reference` and its script, keeping the tests that do not depend on it | the remaining tests pass |
| 5 | **Remove `game/`** and the pages only about it, then the name from the pages that stay, `direction.md` and this page last | `git grep -i godot -- projects/scrap-arena docs/scrap-arena workspace/2026-12-25_scrap-arena` finds nothing |
| 6 | **Issues and pull requests,** closed or rewritten as above | each has its reason written |
| 7 | **The PC:** old worktrees and local copies, one by one, each with its owner's word that nothing is unsaved. None that holds untracked files is deleted | |

- **Nothing is removed until two things are safe:** what Unreal takes from `game/` (step 2) and the Unreal pull
  requests (step 1).
- **The demo comes first** (#545). Steps 1 to 5 wait for a moment when nobody is building or trying it.
- **Nothing is taken out of Git's history,** so every step can be undone.
- **The Godot program on the PC stays:** Tenmark uses it.
- **Files outside Git are the real risk.** Models and sounds are not in Git, so a folder deleted by hand does
  not come back with a revert. They are moved by the asset store's own tool and never deleted by hand.

## Not checked

The issues were not all read in full. What the other departments use from `game/` was read from the recipes, not
asked. The top of the Unreal chain (#552, `76e065d1`) merges into the parent branch without text conflicts, tried
without changing any branch; the result was not built.
