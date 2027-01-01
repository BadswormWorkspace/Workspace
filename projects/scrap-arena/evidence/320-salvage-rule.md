# The salvage rule (#320)

Design: `docs/scrap-arena/salvage-rule-design.md`. Checks:
`game/tests/test_salvage_rule.gd`, headless.

| The design's check | Result |
|---|---|
| A tank killed at its core from intact | no module to collect, 84 scrap, one pick among its seven types, nothing unlocked before it |
| Its ring destroyed first | turret and cannon collected and unlocked, 63 scrap (the check takes 62 or 63, as the ring may leave one cube or two), one pick among the four types left |
| Two cores in one wave | two picks, the second without the first's type |
| A run lost right after a core kill | the end screen asks, and the next run has the type |
| A turret below 60% that comes off | nothing to collect, unlocked |
| A track cut by one slice | 12 scrap, not unlocked |
| A blast and a shot | each block that explosive shells took off gave what its state says |
| No weapons and no mobility | every block that works can be collected and is unlocked; no pick |
| The leader's turret | recovered at level 3, unlocked as a type |
| The same type twice | one "UNLOCKED" line |
| `balance_matrix.gd` run again | 84 scrap from the side and the rear, 80 from the front, where the shots stop the glacis plate; with the cannon, aimed at the core |

## Iris's indicators E1 to E3

What `progression-measurement-plan.md` asks, read from `balance_matrix.gd`: a
siege tank that stands still, shot with a level 1 cannon. The thresholds are
iris's proposals. Attacks are worked out from the tank's cycle, its first
warning at the first shot.

| Way | Side | Shots | Seconds | Attacks | Recovered | Unlocked | Scrap | Scrap, the recovered scrapped too |
|---|---|---|---|---|---|---|---|---|
| The core only | front | 9 | 12.0 | 3 | none | one picked | 80 | 80 |
| | side | 8 | 10.5 | 2 | none | one picked | 84 | 84 |
| | rear | 6 | 7.5 | 2 | none | one picked | 84 | 84 |
| The ring, then the core | front | 11 | 15.0 | 2 | turret, cannon | 2, one picked | 59 | 98 |
| | side | 10 | 13.5 | 1 | turret, cannon | 2, one picked | 63 | 102 |
| | rear | 11 | 15.0 | 2 | turret, cannon | 2, one picked | 57 | 96 |
| The ring, then the tracks | front | 13 | 18.0 | 2 | turret, cannon, hull, glacis, deck | 5 | 25 | 141 |
| | side | 37 | 54.0 | 1 | turret, cannon; the core goes first | 2, one picked | 63 | 102 |
| | rear | 14 | 19.5 | 2 | turret, cannon, hull, glacis | 5 | 25 | 128 |

The third way is E3's "strip it". It needs no shot at the core: a tank with no
weapon and no mobility is defeated, and its blocks that work are recovered.

- **E1: half passes.** The first tank pays for the cheapest upgrade (24) and for a
  lost wheel (12), whichever way it ends. Every upgrade of a design should take
  five to seven tanks. At the core it takes 9 for the vehicle and 8 or 9 for the
  tank; with the ring first and everything scrapped, 8 and 7; with the tracks
  too, from the front or the rear, 6 and 5 or 6.
- **E2: passes.** No block destroyed pays more than half of it whole: track 12 of
  24, hull 13 of 56, glacis 2 of 8, deck 3 of 13, ring 1 of 6, turret 8 of 33,
  cannon 1 of 6. The track takes 4 shots.
- **E3: passes.** No way gives as much of everything for no more cost: the core is
  the quickest and gives no part; the ring costs more shots, fewer attacks from
  the front and the side, and less scrap; the tracks too give the most and take
  the longest.

Whether the prices or the yields change for E1 is for iris and
nora-game-designer.

Also checked: the player's own blocks unlock nothing; with one type left the game
picks it, with none it says nothing; Enter and R wait for the pick; the unlocks
are kept in a file and read back, and no headless run or script writes it.

The rule was broken on purpose in twelve ways, one at a time, and the checks
caught each.

**Found on the way:** pieces that give nothing stayed on the floor after the
workshop and took the next wave's places. The workshop clears them now, with a
check.

Captures, 1280x720 (`game/tests/capture_salvage_rule.gd`):

![A turret off the tank, and the line that names what is unlocked](../../../workspace/2026-12-25_scrap-arena/captures/salvage-unlocked-line.png)
![The pick in the workshop](../../../workspace/2026-12-25_scrap-arena/captures/salvage-pick-seven.png)
![The pick on the end screen](../../../workspace/2026-12-25_scrap-arena/captures/salvage-end-screen-pick.png)

## Still open

- The play test: did the player ever hold fire to save a part? Could they say why
  a wreck left parts, scrap or nothing?
- The smoke of a stopped block is #363.
- The other numbers of `evidence/balance-220/results.md` have changed since #289
  and are not updated here (#290).
