# Scrap Arena: quality checklists and budgets, as they stand

Issue #219, silas, 2027-01-01. A collection of the checklists and limits that
already exist, each with its source. **It decides nothing** and sets no new
number. Where a measure is missing, it says so. The source wins over this page.

Read on `concept/scrap-arena` at `8bff5031`, plus the unmerged work listed under
[Not merged yet](#not-merged-yet). No measure, engine, Blender or render was run
to write it.

## How to read the status

| Status | Meaning |
|---|---|
| **Owner** | The owner decided it, as the source records |
| **In force** | A gate or a check that plans or tests apply |
| **Proposed** | Written down, not approved |
| **Code** | A limit the game or a tool carries; no source here presents it as a budget of the machine |
| **Missing** | Nobody has measured or set it |

**Godot is frozen** (#399). The Godot gates and limits below describe the
baseline. A figure measured in Godot says nothing about another engine.

## Performance gates

| Gate | Where it applies | Status | Source |
|---|---|---|---|
| Frame time p95 under 16.7 ms on the development machine | a full building collapse of the arena house | Owner, 2026-12-25 | [README](../../projects/scrap-arena/README.md) |
| Every phase's p95 under 16.7 ms at 1600 x 900, load under 20 s, no error line | the scale bench, in three runs and one cold run | In force | [plan 1c](cube-structures-plan-1c.md), D9 |
| Every bench's p95 under 16.7 ms; in the damage kinds and ammunition plans a rise over 0.5 ms is also explained in the evidence | the later code plans | In force | [damage kinds](damage-kinds-plan.md), [ammunition](ammunition-plan.md), [speeds](speeds-plan.md) |
| The laptop's runs do not count for the scale gate (#65); the graphics budget still covers the laptop | #65, #219 | Owner | issue #219 |
| No threshold before a baseline exists; before and after on the same scenario and configuration | the graphics budget | In force | issue #219 |
| Frame time is written on a certification passport and does not gate an asset until #219 has both baselines and a budget | certification | Proposed; the mandatory list the owner approved leaves frame time out | [lab review](certification-lab-review.md), sections 4 and 5 |

### How a measure is taken

| Rule | Status | Source |
|---|---|---|
| Runs start on a quiet machine: other processes under 30 % of the threads, no other studio session working | Owner, for the scale gate | [plan 1c](cube-structures-plan-1c.md), D9a |
| For the #219 series: Claude sessions may stay open but idle, the video queue stopped, the producer told first | Owner | issue #219, [baseline tools](#not-merged-yet) |
| No measurement or heavy process while another is being measured | In force | `studio/roles/technical-artist.md`, on `main` |
| Local generation runs only in the night window, with no paid provider | In force | [night shift](../../studio/night-shift.md) |

## Graphics budgets

**There is no graphics budget yet.** No limit is set for frame time on the
laptop, draw calls, primitives, video memory or system memory.

### Triangle limits on models

| Limit | Applies to | Status | Checked by |
|---|---|---|---|
| 200,000 triangles, drawn whole | each base built by the base pipeline | Owner, on trial, to revisit | `verify_base.py` (`TRIANGLE_BUDGET`); [detail target](detail-target.md) |
| 120,000 triangles, drawn whole | the player's vehicle | In force | `game/tests/test_m2_stage2.gd` |
| At most 1 % of a type's cut triangles dropped | each type of a base | In force | `verify_base.py` (`MAX_DROPPED`) |
| A Martian shell stays inside the base limit; wheels and tracks are the first place to save | new Martian models | Proposed | [Art Bible](art-bible.md#what-the-graphics-card-allows) |

The two limits differ, and the header of `verify_base.py` still calls its figure
the vehicle's budget. No triangle limit was found for the tank or for the
building kit (searched for a named budget in `art/` and `game/tests/`).

### Runtime caps in the Godot code

| Cap | Value | Source, under `projects/scrap-arena/game/scripts/` |
|---|---|---|
| Cube fragments alive, and spawned in one physics frame | 160 | `robots/cube_fragment.gd`, `structures/cube_hits.gd` |
| Parts broken by landings in one physics step; parts falling at once before a landing only breaks glass | 1; 300 | `structures/building.gd` |
| Shots in flight | 4096 | [baseline rules](baseline-rules.md) |
| Blasts, muzzle blasts, effects of one kind | 8, 4, 24 | `effects/impact_effects.gd` |
| Time to build a stand-in into a real building, each frame | 3 ms, more on a long frame | `structures/stand_in_field.gd` (`REAL_BUDGET_MS`) |

### Order of preference when something must give

Proposed, not a budget.

- **Looks:** identity from shape and main colour; one main material with
  parameters; few shared textures; lamps as bright colour with no new shadowed
  light; a plain version of every new vehicle for distance
  ([Art Bible](art-bible.md#what-the-graphics-card-allows)).
- **Suspects to test first** in the Godot baseline: faces hidden between cubes,
  the full cube mesh of far buildings, the repeated passes of shadows and
  outline, per-pixel surface wear, one mesh instance for each piece. A list of
  suspects read from the code, not of priorities
  ([preparation](#not-merged-yet)).

## What has been measured

The only series made for this budget: reference PC (RTX 4070), build `0a2c1aa`,
1600 x 900, vsync off, 2026-12-31. **These are readings, not limits.**

| Reading | Value |
|---|---|
| Highest frame p95 of the probe runs | 11.64 ms (scale bench, drive) |
| Draw calls, p95, in the city | about 3,800 at most |
| Primitives, p95, in the city | about 56 million at most |
| Video memory of the game, peak | 256 MB |

Limits of that series: its first run was not a cold load; the whole machine's
video memory and temperature were not recorded; the scenarios leave out the
first-person cameras, the explosive shell, the workshop, the debug hangar and
every model added after that build. Source: the summary on branch
`219-graphics-budget`.

## Quality checklists

### Certification, by asset

[Lab review](certification-lab-review.md), sections 4 and 5; results in
[`certification/`](certification/). A pilot asset passes when every mandatory
check passes, no blocker is open and its passport is complete (**Owner**).

| Mandatory in the first pass | What it checks |
|---|---|
| Q01.1, Q01.2 | steering; wheels and tracks break by sections |
| Q02.1 to Q02.4 | mounting rules; a module stops below 60 % of its cubes; salvage; a collected module works |
| Q03.1, Q03.2 | heavy cannon shots explode; a shot is shown and sounded |
| Q07.1, Q07.2 | combat HUD texts readable and scaling; the game starts muted |

The other criteria (look, garage, configurations, human trial, frame time) are
recorded and gate nothing yet. This certifies behaviour, not look. The owner
approved the tank's and the heavy cannon's passports for in-game behaviour only.
The vehicle's reads **not passed** (#417, #418), and the owner keeps it blocked.

### Model files

`projects/scrap-arena/art/shared/verify_base.py` (**In force** for bases): one
piece for each cube; no cube in two types; core cells free; dropped triangles
within the limit; ports and anchors seated on solid surface; nothing inside a
keep-clear volume; pivot chains without loops; occupancy hulls present and
containing the parts; the triangle limit. Overlaps between a base's own types'
occupancy shapes are not checked.

### Art and look

| Checklist | Status | Source |
|---|---|---|
| The owner's render preset and workflow: approved coherent 3D geometry first, distinct materials, local wear, scale and coherence across views, independent visual checks | Owner, 2027-01-01 | [direction](../../projects/scrap-arena/direction.md) |
| Approval steps for a thing: sketch, model, in game, cost, look (the owner's) | Proposed | [Art Bible](art-bible.md#when-a-thing-is-approved) |
| Reading at 10, 25 and 54 m and from above | Proposed | [Art Bible](art-bible.md#reading-it-from-the-games-cameras) |
| Originality: references set a mood, never a shape; names and emblems searched before they are public | Proposed, partly restating studio rules | [Art Bible](art-bible.md#originality) |
| What a base's detail must show; before and after renders beside each other | Owner, for bases; the cel shading it mentions is since dropped | [detail target](detail-target.md) |
| Native captures with a fair before and after; appearance and behaviour checked apart | In force (project skill) | [gameplay visual review](../../.agents/skills/gameplay-visual-review/SKILL.md) |

Cel shading was dropped on 2027-01-01, in the game too
([direction](../../projects/scrap-arena/direction.md)). The parts of the Art
Bible and of other documents on `concept/scrap-arena` that assume it are being
revised in #404.

### Usability and play

| Checklist | Status | Source |
|---|---|---|
| U1 to U10: first minute, controls shown, text at least 16 px at 900 lines with 4.5:1 contrast, states read without colour | Proposed criteria; QA checks the build, a person the rest | [first ten minutes](first-ten-minutes-design.md) |
| Play test scenarios for onboarding, salvage and upgrade | A script for a session, with no new pass rule | [checklist](onboarding-salvage-upgrade-checklist.md) |
| Balance indicators and tests T1 to T4 | Proposed | [balance matrix](balance-matrix.md) |
| Progression indicators E1 to E7 | Proposed thresholds | [progression measurement](progression-measurement-plan.md) |

### Done, by role

Each role's definition of done is in `studio/roles/`, read on `main`. For the
technical artist, each gain is shown by a before and after measurement with the
command that made it; QA comments on the pull request and the owner merges.

## Not merged yet

Nothing here is in force on `concept/scrap-arena` until its pull request merges.

| What | Where | Holds |
|---|---|---|
| Baseline tools, the PC's summary, the preparation and the suspect list | branch `219-graphics-budget` (`9c99424d`), no pull request | the measures above |
| Art Bible without cel shading | #405 | a proposed order of what the laptop gives up first: live reflections, bounced light and soft shadows go first; contact shadow, light edges, gloss differences and sky reflection last |
| Supplement on modules and effects | #388 | reading distances; a line never thinner than 2 px at 900 lines; no large flicker above three times a second; order of preference for effects, stacked transparent smoke last and costliest |
| Guide to photorealistic renders | #408 | a yes or no list for one render, approval steps, a receipt to repeat it, material and light starting values |
| Unreal laboratory and trial | #376, #401 | the owner accepted both; gates G1 to G6 and the trial's success criteria, among them p95 under 16.7 ms at 1600 x 900 on the reference PC in a packaged build |

## Missing

| Missing | Why it matters |
|---|---|
| Laptop baseline (GTX 1650 Ti) | no budget can be set without it |
| The graphics budget itself: frame time, draw calls, primitives, memory | the definition of done of #219 |
| Effect of the 200,000 triangle limit on frame time | the limit is on trial |
| Cost of the photorealistic look on the laptop | the direction changed after the baseline |
| Cost of stacked transparent smoke and of many effects at once | the order for effects rests on it |
| Frame time of one vehicle or module | Q07.4 stays "not verified" |
| How much two equal runs differ | asked before Lab-M2 judges a difference |
| Cold load on the reference PC; the whole machine's video memory | not recorded in the series |
| A balance measure (Q06.3) and the garage rules | the weakest parts of the certification lab |
| An untold person to try the game | Q07.3 stays "not verified" (owner: it blocks nothing in the first pilot) |
| Any measure in Unreal of the trial's criteria | the trial is not run |

The list of work by priority that #219 asks for is not here: it waits for both
baselines.
