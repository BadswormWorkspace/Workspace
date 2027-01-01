# Certification passport: Vehicle

Defined by sections 3 to 5 of the [review](../certification-lab-review.md)
(#373, #415). Outcomes are pass, fail, not verified and not applicable; "not
verified" never counts as a pass.

| Field | Value |
|---|---|
| Id | `vehicle` (`game/data/robots/vehicle.tres`), the player's machine on wheels |
| Version | sha256 of its `.tres`: `a3015afd1a480f760ed5a1124477c9f08841b5756b95b4838b1ebe01e2cdeea0` |
| Build | `concept/scrap-arena` at `b085191` |
| Engine | Godot 4.8 stable |
| Rule | [wiki](../wiki/README.md), Mechanics, Progression and Vehicles |

Its modules. A change to one of these files expires the results too.

| Module | sha256 of its `.tres` | sha256 of its model in `assets.manifest` |
|---|---|---|
| `core` | `17132e63ab2424e7e0bbf745f52cf4358a5c9446d26031e448eb5dec09f78495` | no model |
| `vehicle_chassis` | `435a97619798bf7e43e24b7acad8ba6843aa8cbfc886003c320466692e9b822c` | `863cee41a040f22594e09d9ee94917e839e1494dd51c4a8e30bb1f4c77e4274f` |
| `vehicle_cabin` | `d68054d2ad8cd85185509139f48a4b0b60b0b5cac6e6eb226d83b377f8b71bfc` | `e7785b211bae6cdc6b7ff7abdb1967d7a54bca84555c282a6b15b6b00901da55` |
| `vehicle_ram` | `3393338023c5d48fb15be5ab2e454b4b07452ce5ae367748f668d4a87378c6dd` | `599e68d57fb8d5af61367eb3196828fbdd9036ba1723ab4460f1d6fd9ed48b94` |
| `vehicle_turret` | `8c1c1f4884a174c96a400621f526002cd998f49043811161b2a17001518492ab` | `bc4aec392b18764c8dd9370f47e5fcc44d9592ad1ff77cc67c2c4421eb0a1eb1` |
| `vehicle_gun` | `4a171d8be83794e44bfc73c851b351658cd15e8303f40d69b91b0b7789786949` | `269607c2b6c1bcf974b9ea236939c77beab2a819b928cf3714e272c2959b2d07` |
| `wheel` | `750b4cbedfbee2f65e223eec4367b0f7cd62745675f4e160f0187d611cd1547f` | `bf9ea027dea0a7330320cd1cd68444901fb31ed7a03a54db56d77e8a2197cefd` |

## Mandatory checks

Every row was filled in by `ilan-gameplay-programmer` on 2027-01-01. The codes
are the lines of the
[evidence](../../../projects/scrap-arena/evidence/415-certification-b085191.md).

A row says pass only where an assertion is about this machine. Where a test
proves the rule on another one, the row says so and stays not verified.

| Id | Expected | Observed | Outcome | Evidence |
|---|---|---|---|---|
| Q01.1 | The wheels steer, and it cannot turn on the spot | front wheels turn, rear ones do not, and it turns left; standing still, a second of full steer turns it 0.00 degrees | pass | S1, S2, S3 |
| Q01.2 | Wheels break by sections; with no front wheel there is no steering; it leans where wheels are missing | each wheel goes with any one of its cubes; without front wheels it goes straight, with one it still steers; it leans to the lost corner for every set of wheels lost but all four | pass | P1 to P8 |
| Q02.1 | A module goes only where it touches, overlaps nothing and links to the core; a base part stays on where the base is locked | its gun comes off and goes back; a second gun is refused over another module and in thin air (the test asserts that nothing changes, its line shows the reasons); every base part is refused with the lock on | pass | M2 to M5, M7 |
| Q02.2 | Below 60 per cent of its cubes a module stops | the gun stops firing and the roof turret stops turning; a wheel comes off before it can stop. The ram stops shielding the chassis, but with 7 of 12 cubes the vehicle still takes the reduced share of a blow it gives with it: 3 of 20, not 10 (#418) | fail | T1, T2, T8, C8 to C11, C14 to C16 |
| Q02.3 | Salvage follows the salvage rule | a lost wheel gives its 1 scrap; its own gun, stopped, is collected again and unlocks nothing. The vehicle is never an enemy, so the rest of the rule does not meet it | pass | R9, C17, C18 |
| Q02.4 | A collected module, mounted in the workshop, works in the next wave | it picks up a siege tank's heavy cannon, mounts it in place of its gun and fires it in wave 2: the leader loses 45 | pass | C19 |
| Q03.1 | Every heavy cannon shot hits and then explodes | it carries no heavy cannon; its own gun has no blast, as designed | not applicable | B2 |
| Q03.2 | A shot is shown and sounded on the call that fires it | its gun makes no muzzle blast (tested) and plays no sound (read in `ImpactEffects.on_fired`, which answers only heavy guns). #103 left the other weapons out on purpose | fail | F3 |

Checks of the whole game, which certify no single asset:

| Id | Expected | Observed | Outcome | Evidence |
|---|---|---|---|---|
| Q07.1 | The fight HUD's texts are readable on their backing and scale with the window | so, at 1600 x 900 and at twice that; the unlock cards' text is not part of it (#396) | pass | G1 |
| Q07.2 | The game starts muted and the switch works | so | pass | G2 |

## Other checks

Recorded, not part of the first gate.

| Id | Outcome | Why |
|---|---|---|
| Q01.3 wheels at the ground's speed, Q01.4 reading distances, Q01.5 no floating or crossing parts, Q02.5 states told apart by looking | not verified | no capture judged against them |
| Q01.6 pulls to the side that lost its wheels | fail | it does not on this build (#365); it does on the unmerged #377 |
| Q07.3 a person who has not seen the game | not verified | no external tester in the first pilot (decided) |
| Q07.4 frame time | not verified | no budget, and no measure of this machine alone |

## Result

**Gate of section 5:** **not passed.** Q02.2 (#418) and Q03.2 (#417) fail. Both are for after the Godot freeze (#399).

| Field | Value |
|---|---|
| Defects | #365, losing a side's wheels barely matters (fixed on the unmerged #377); #417, its gun fires without sound or muzzle effect: the owner answered «tutte A» on Discord on 2027-01-01, so Q03.2 is for every weapon; #418, a stopped ram still works as a ram |
| Open blockers | #417 (Q03.2) and #418 (Q02.2): each fails a mandatory check. #365 is behind Q01.6, which the mandatory list leaves out |
| QA verdict | approved (`quinn-qa`, 2027-01-01, on #416 at `e60a3294`): the record is right; the approval of the asset is the owner's |
| Owner's decision | **stays blocked** by #417 and #418 (2027-01-01). The owner's words, in the producer's chat: «Il terzo veicolo rimane bloccato (#417 e #418).» |
