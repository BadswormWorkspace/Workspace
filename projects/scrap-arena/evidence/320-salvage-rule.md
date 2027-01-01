# The salvage rule (#320)

Design: `docs/scrap-arena/salvage-rule-design.md`. Checks:
`game/tests/test_salvage_rule.gd`, headless.

| The design's check | Result |
|---|---|
| A tank killed at its core from intact | no module to collect, 84 scrap, one pick among its seven types, nothing unlocked before it |
| Its ring destroyed first | turret and cannon collected and unlocked, 63 scrap, one pick among the four types left |
| Two cores in one wave | two picks, the second without the first's type |
| A run lost right after a core kill | the end screen asks, and the next run has the type |
| A turret below 60% that comes off | nothing to collect, unlocked |
| A track cut by one slice | 12 scrap, not unlocked |
| A blast and a shot | each block that explosive shells took off gave what its state says |
| No weapons and no mobility | every block that works can be collected and is unlocked; no pick |
| The leader's turret | recovered at level 3, unlocked as a type |
| The same type twice | one "UNLOCKED" line |
| `balance_matrix.gd` run again | 84 scrap from the side and the rear, 80 from the front, where the shots stop the glacis plate; with the cannon, aimed at the core |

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
