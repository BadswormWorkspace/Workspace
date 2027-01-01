# Certification passport: Heavy cannon

Defined by sections 3 to 5 of the [review](../certification-lab-review.md)
(#373, #415). Outcomes are pass, fail, not verified and not applicable; "not
verified" never counts as a pass.

| Field | Value |
|---|---|
| Id | `heavy_cannon` (`game/data/modules/heavy_cannon.tres`), the sample module |
| Version | sha256 of its `.tres`: `09835bf56bac0f274acaaf2fd95ac972b3a4a7051231caf2977853033fbe6e12` |
| Model | sha256 in `assets.manifest`: `2a154c682c643eb72a5671e1670a4a9ae2a72c09e7e126e416100a0a6de2355b` |
| Build | `concept/scrap-arena` at `b085191` |
| Engine | Godot 4.8 stable |
| Rule | [wiki](../wiki/README.md), Mechanics and Progression; [salvage rule](../salvage-rule-design.md); [explosive shell](../explosive-shell-plan.md) |

## Mandatory checks

Every row was filled in by `ilan-gameplay-programmer` on 2027-01-01. The codes
are the lines of the
[evidence](../../../projects/scrap-arena/evidence/415-certification-b085191.md).

A row says pass only where an assertion is about this module. Where a test
proves the rule on another one, the row says so and stays not verified.

| Id | Expected | Observed | Outcome | Evidence |
|---|---|---|---|---|
| Q01.1, Q01.2 | Steering and broken wheels or tracks | it is not locomotion | not applicable | |
| Q02.1 | It goes only where it touches, overlaps nothing and links to the core | on the tank it is refused wherever it overlaps, where it touches only with a closed face and where it touches nothing, and goes back on the turret's front. It is not a base part, and comes off with the base locked | pass | C1 to C5, C7, M6, M8 |
| Q02.2 | Below 60 per cent of its cubes it stops | mounted on the tank, whose gun it is in those lines: with 8 of 12 cubes it fires as often as whole; with 7 it does not fire and stays on | pass | T3, T4 |
| Q02.3 | Salvage follows the salvage rule | come off working it is collected and unlocked; stopped, only unlocked; left on a wreck it is worth 3 scrap | pass | R1, R3 to R5 |
| Q02.4 | Collected and mounted in the workshop, it works in the next wave | picked up from a siege tank, mounted on the vehicle and on the tank, it is fired in wave 2 and the leader loses 45 | pass | C19, C20 |
| Q03.1 | Every shot hits and then explodes where it lands, by the blast rule | 45 is a hit of 22.5 and a blast of 22.5 over 2 m; the cube it hits loses both, those in reach their share; the same whoever fires it | pass | B1, B3 to B7 |
| Q03.2, shown | The shot is shown on the call that fires it | one blast at its muzzle, along the barrel; an enemy's too | pass | F1, F4 |
| Q03.2, sounded | The shot is sounded on the call that fires it | one sound, with the sound files present (1 of 1). Without them the test passes with 0 of 0, which would not count | pass | F2 |

Checks of the whole game, which certify no single asset:

| Id | Expected | Observed | Outcome | Evidence |
|---|---|---|---|---|
| Q07.1 | The fight HUD's texts are readable on their backing and scale with the window | so, at 1600 x 900 and at twice that; the unlock cards' text is not part of it (#396) | pass | G1 |
| Q07.2 | The game starts muted and the switch works | so | pass | G2 |

## Other checks

Recorded, not part of the first gate.

| Id | Outcome | Why |
|---|---|---|
| Q02.5 states told apart by looking | not verified | no capture judged against it |
| Q03.2 by eye and ear | not verified | the owner looked and listened for #103; on 2027-01-01 the owner no longer found the sound right (#347) |
| Q07.4 frame time | not verified | no budget, and no measure of this module alone |

## Result

**Gate of section 5:** **every mandatory check that applies passes, in the code.** Each rests on three runs. The owner decides the approval. How the cannon looks and sounds is not part of it.

| Field | Value |
|---|---|
| Defects | #347, the owner does not find the shot's sound right |
| Open blockers | none. #347 is about how the shot sounds, which the mandatory list leaves out |
| QA verdict | approved (`quinn-qa`, 2027-01-01, on #416 at `e60a3294`): the record is right; the approval of the asset is the owner's |
| Owner's decision | **approved on 2027-01-01, for the in-game behaviour only**, as this passport checks it. Not an approval of the look, of a merge or of new features. The owner's words, in the producer's chat: «sì, approva entrambi, carro e modulo campione cannone pesante, per il SOLO comportamento in-game verificato dai passaporti QA. […] Non è approvazione estetica, né merge, né nuove feature.» |
