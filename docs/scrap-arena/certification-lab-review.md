# Scrap Arena Certification Lab: consolidated review and proposal (#373)

**Status: a proposal, with five documentary criteria approved by the owner**
(section 8, 2027-01-01). Everything else is still a proposal, and nothing here
is built. It covers abstract rules of a video game, visual and interface
compatibility, and software QA. Nothing concerns real weapons.

Sources: the reviews on #373 by `quinn-qa`, `pip-playtester`,
`ilan-gameplay-programmer`, `lena`, `astra` and `silas`, and `vera-partner` on
the roadmap. `nora-game-designer` (rules, garage) and `iris` (balance) were
asked again on 2027-01-01 and had still not answered when the owner's
decisions were recorded.

No engine, test or render was run for this document.

## 1. Frame

- **Priority** (the owner, coordination message of 2027-01-01 13:20): first the
  vehicles and modules that exist; then the garage milestone, then the next two.
- **Godot is frozen** (#399). Whatever needs code waits for the freeze to end
  and for the engine choice that follows the Unreal trial (#398).
- **Names.** The README already calls earlier stages M1 and M2, so the Lab's
  stages are **Lab-M1** (garage), **Lab-M2** (range) and **Lab-M3** (full loop).
  The review areas are **Q01 to Q07**; C01 to C50 stay the ids of
  `module-combinations.md`.

## 2. Pilot

The two machines the player has on `concept/scrap-arena` at `b085191`, as the
game loads them.

| Machine | Locomotion | Module types |
|---|---|---|
| Vehicle | wheels | `core`, `vehicle_chassis`, `vehicle_cabin`, `vehicle_ram`, `vehicle_turret`, `vehicle_gun`, `wheel` |
| Tank | tracks | `core`, `hull`, `engine_deck`, `glacis`, `turret_ring`, `turret`, `heavy_cannon`, `track` |

Legs are **not in the pilot**: there is no leg module and no machine walks.

## 3. Passport

One file per asset id and version, in `docs/scrap-arena/certification/`.

| Field | Content |
|---|---|
| Id and version | module or machine id; sha256 of its `.tres` and the sha256 of its model in `assets.manifest`, where it has one |
| Build and engine | commit, engine and version |
| Rule | link to the wiki or design rule |
| Checks | criterion id, expected, observed, outcome, evidence, who, date |
| Defects | issues |
| QA verdict | `approved` or `changes requested` |
| Owner's decision | approve, change or reject, kept apart from QA; reject is a reversible archive, never a deletion |

Outcomes are **pass**, **fail**, **not verified** and **not applicable**. "Not
verified" never counts as a pass.

A change to the asset's own files expires all its results. A change to shared
code (damage, handling) changes every module without touching its files: the
automatic checks run again, and results from a person or a performance run stay
labelled with the build they were taken on.

## 4. Criteria

**Today** is read on `b085191`, where the full Godot suite passed (`quinn-qa`,
on #399). The link from a criterion to a test is read from the test's header:
QA confirms it check by check before any passport says "pass".

Status: **verified** (a passing test checks it), **partly**, **not verified**
(it exists, no evidence), **to build**.

### Q01 Vehicle

| Id | Pass when | Checked by | Today |
|---|---|---|---|
| Q01.1 | Wheels steer and cannot turn on the spot; tracks turn by their rule | `test_m2_stage2`, `test_stage2c` | verified |
| Q01.2 | Wheels and tracks break by sections; with no front wheel there is no steering; a vehicle that lost wheels leans as drawn | `test_m2_stage3b`, `test_lost_wheels` | verified |
| Q01.3 | Wheels and tracks move at the speed of the ground | capture | wheels not verified; moving tracks exist only on the unmerged #377 |
| Q01.4 | Facing, locomotion and main weapon are told at the Art Bible's distances | captures against its reading table | not verified; the table is proposed and #405 revises it |
| Q01.5 | No floating part and no crossing parts through the range of each joint | captures | not verified |
| Q01.6 | With the wheels or the track of one side lost, the machine pulls to that side (#365, decided) | automatic test | to build on the baseline: it exists only on the unmerged #377 |

### Q02 Modules

| Id | Pass when | Checked by | Today |
|---|---|---|---|
| Q02.1 | A module goes only where it touches, overlaps nothing and links to the core; a base part cannot be removed where the base is locked | `test_stage5` (overlap and link to the core), `test_debug_hangar_rules` (base lock) | verified; named mount points and forbidden pairs are to build |
| Q02.2 | Below 60 per cent of its cubes a module stops | `test_stopped_module` | verified |
| Q02.3 | Salvage follows the salvage rule | `test_salvage_rule` | verified |
| Q02.4 | A collected module, mounted in the workshop, works in the next wave | `test_stage5` | verified |
| Q02.5 | Whole, damaged and lost are told apart by looking | captures, then a person | not verified |

### Q03 Weapons (fictional)

| Id | Pass when | Checked by | Today |
|---|---|---|---|
| Q03.1 | Every heavy cannon shot hits and then explodes where it lands, by the blast rule | `test_explosive_shell`, `test_blast` | verified |
| Q03.2 | A shot is shown and sounded on the call that fires it | `test_cannon_shot`, `test_fire_signal` | verified in code; by eye and ear not verified |

`teo-audio-vfx` proposes further checks by eye and ear for shots, impacts,
blasts and collapses (Q03.3 to Q03.10, on #373). They are proposals with their
own thresholds, none verified and none mandatory.

### Q04 Virtual ammunition

**To build, all of it:** there is no type, stock or selection, and
`direction.md` puts ammunition after the chains. Left out of the pilot. The
criteria to keep: every allowed and forbidden pair by id, refusal without
consumption, selection, running out, cost, persistence.

### Q05 Garage (Lab-M1)

| Id | Pass when | Today |
|---|---|---|
| Q05.1 | Every action shows its price or its return before it is taken | partly: upgrade and buy-back show a price, scrapping shows nothing |
| Q05.2 | Every action previews mass, top speed, acceleration and height of the centre of mass | partly: only for a module about to be mounted (`test_debug_hangar_stats` checks the figures against the built body); a stability figure is to build and to define |
| Q05.3 | No workshop action, save or reload loses or doubles a part or scrap | partly: `test_stage5` and `test_buy_wheel` cover some actions; save and reload are to build |
| Q05.4 | Undo reverses every action of the garage visit, until leaving it, and gives back design, inventory and scrap together (decided) | to build (on paper in #384) |
| Q05.5 | Each machine has its fixed frame, its slots and the extra weapon slots | to build (#217, PR #395) |
| Q05.6 | Extending the structure: a reinforcement opens mount points chosen among designed ones | to build (#378) |
| Q05.7 | A machine, its inventory and its scrap are saved and read back, with a file version | to build; today only unlocked types are kept between games, and the debug hangar saves one design |
| Q05.8 | A run left halfway is saved and can be resumed (decided; built after the engine choice) | to build |

### Q06 Configurations

| Id | Pass when | Today |
|---|---|---|
| Q06.1 | Every pair of choices is accepted, or refused with its reason | to build: a generator over the design rules, which already run without a scene |
| Q06.2 | The extreme designs (heaviest, lightest, a locomotion part missing) follow the same rules | not verified |
| Q06.3 | No combination dominates | to define: no measure yet. Recorded, never pass or fail |

### Q07 Readability, human trial, performance

| Id | Pass when | Today |
|---|---|---|
| Q07.1 | The fight HUD's texts are readable on their backing and scale with the window | verified (`test_combat_hud`); the card text size is still open (#396) |
| Q07.2 | The game starts muted and the switch works | verified (`test_sound_mute`) |
| Q07.3 | A person who has not seen the game, without help, tells what they are looking at and what to do | not verified: no such tester is on record. The first pilot has no external tester and this blocks nothing (decided) |
| Q07.4 | Frame time within a budget on both reference machines | not verified: see below |

**Performance evidence that exists, not rerun.** The RTX 4070 baseline of #219
(branch `219-graphics-budget`, not merged): build `0a2c1aa`, 1600x900, vsync
off; the highest frame p95 of its probe runs was 11.64 ms, in the scale bench.
It measures scenes, not one vehicle or module, on a build older than the pilot.
There is no GTX 1650 Ti baseline and no budget. #236 (merged) keeps distant
buildings correct on slow machines, checked with slowed frames without a
window; its laptop run was not done. Until #219 has both baselines and a budget,
performance is written on the passport and is **never a gate**.

## 5. Gate

A pilot asset passes when every mandatory check passes, no blocker is open and
its passport is complete. **Approved by the owner for the pilot.**

**Mandatory in the first pass:** Q01.1, Q01.2, Q02.1 to Q02.4, Q03.1, Q03.2 (in
code), Q07.1, Q07.2, and a complete passport. This certifies **behaviour, not
look**: the art checks (Q01.3 to Q01.5, Q02.5) are recorded, and become
mandatory once the Art Bible is approved in its new style (#405). That later step
is a proposal, outside the approval above.

Three repetitions apply to automatic and scripted checks whose outcome can vary.
A person is untold only once.

## 6. Order

**Now, documents only:** QA confirms the criterion-to-test links; then the
passports of the two machines and of one module as a sample, from existing
evidence (S). The other modules get theirs after the engine choice (decided).
Captures need the engine and wait.

**After the freeze, on the engine chosen:**

1. **Lab-M1, garage:** price and preview on every action (S), undo (S within one
   visit), save and reload (M), slots and reinforcements (L).
   `vera-partner`'s advice: keep beside it a thin piece of Lab-M3 (take off,
   mount, go back to a fight), because a garage alone does not show whether the
   game is fun.
2. **Lab-M2, range:** large structures and chains, the same steps in three tries
   rather than identical debris, the crane last.
3. **Lab-M3, full loop:** garage, challenge, salvage, return, with onboarding.
   What the player carries from one challenge to the next is not decided: the
   owner decides it before this stage, and `vera-partner` asks then.

**Exit criteria of the stages** (proposed by `vera-partner`). Each stage closes
with one trial by the owner.

| Stage | Done when |
|---|---|
| Lab-M1 | Every action shows its price and its effects before it is confirmed; after a series of actions, undo and reload, no part or scrap is lost or doubled |
| Lab-M2 | The same steps work in three tries; everything is at rest within a set time; frame p95 under 16.7 ms on the reference PC. First measure how much two equal runs differ. The time is still to set |
| Lab-M3 | A person who does not know the game completes garage, challenge, salvage and return without help (#305 as the base). Without a tester it stays "not verified" |

The 16.7 ms of Lab-M2 is the gate earlier plans used, for the stage as a whole.
It does not make performance a gate for a single asset's passport.

Legs (L) and ammunition (L) come after their own designs. Costs are the
reviewers' estimates, not measurements.

## 7. Gaps

- Garage rules (`nora-game-designer`) and the balance measure (`iris`) are
  missing: Q05 and Q06.3 are the weakest parts.
- No untold tester, no laptop baseline, no graphics budget.
- One test fails now and then, `test_m2_stage7_support` (#413). No criterion
  rests on it.
- CI does not run Godot: "the tests pass" means somebody ran them and said so.
- The tank, the siege tank and its leader are one shape in three tints: a known
  defect for any faction or role check.
- A passport belongs to one engine. Behaviour verified in Godot is not verified
  in Unreal.

## 8. Decisions of the owner

The owner answered on 2027-01-01 at 15:44, pasted into the producer's chat:
«Sì, approva tutti e cinque». These are approvals of documentary criteria only:
no merge, implementation, heavy test or migration is approved with them.

| # | Question | Decision |
|---|---|---|
| 1 | Is the mandatory list of section 5 the gate of the first pass? | **Yes**, for the pilot, with a complete passport |
| 2 | Human trial | **B**: the first pilot has no external tester; Q07.3 stays "not verified" and blocks nothing |
| 3 | Undo in the garage | **A**: every action of the visit |
| 4 | A run left halfway | **B**: saved and resumed, built after the engine choice |
| 5 | Passports before the engine choice | **A**: now the two machines and one module as a sample, the others after the choice |

A later answer, to a roadmap question of `vera-partner` and not one of the five:
the machine is changed **only between fights**, not during one (the owner,
2027-01-01, as `vera-partner` reports it from its chat; recorded in #414).
