# Scrap Arena: measuring progression and resources

Plan for issue #295, by iris. Nothing was run for it and no game file changed.
It extends the indicators and the tests T1 to T4 of
[`balance-matrix.md`](balance-matrix.md). Values and file paths, under
`projects/scrap-arena/`, were read at `ae32957`; the branch has moved since, and
each run reads them again.

The plan does not depend on #289 (an incapacitated module stops). Its results
do: the values depend on #289, on #320 (the salvage rule designed in #255: scrap
by state, one unlock for each core kill) and on #257 (upgrade costs doubled, in
the game). Every run states which of the three were in the build.

Aligned in #319 to one unlock for each core kill, and to counts per enemy: the
waves are today's test, and the game may not have them (owner,
`projects/scrap-arena/direction.md`, 2026-12-31).

## Scope

In: scrap earned and spent, modules salvaged, blocks unlocked for later runs,
and whether any of these has one choice that beats the others.

Out: what the player reads and understands (#292), places and pacing (#293),
the hand-run checklist and scenarios (#294), and the proposals on the first ten
minutes and the progression that kai is writing. How often a player comes back
is not measured, and nothing here aims at it.

## What is already known

These come from the data and the tests, before any new measurement. They say
where to look first.

**1. Cutting a track gives more scrap than salvaging it whole.** A track is
destroyed as soon as one slice is gone, and every cube still standing falls as
scrap. The working:

- A `track` has 48 cubes in 12 slices of 4 (`game/data/modules/track.tres`:
  `cubes`, `section_axes`).
- Whole: scrapped in the workshop at half a scrap per cube, 48 × 0.5 = 24
  (`SCRAP_PER_CUBE` and `scrap_value` in `game/scripts/workshop/inventory.gd`;
  worked out).
- Cut: one slice gone, 48 − 4 = 44 cubes fall as scrap
  (`game/tests/test_m2_stage3b.gd` asserts the 44), and collecting them adds one
  scrap per cube (`_collect` in `game/scripts/arena.gd`; read in the code).

The owner's rule for a destroyed block is "si recupera meta o meno dei
materiali" (`direction.md`, 2026-12-31). Read as half of what the whole block
is worth, which is my reading, the rule allows 12 and a cut track gives 44. A
wheel breaks the same way (4 for one cube, against 3 whole), but the enemies
carry none. `glacis` is destroyed below 30% of its cubes
(`damaged_threshold = 0.3` in `game/data/modules/glacis.tres`), so it can give
up to about 60% of the whole (worked out). The salvage rule designed in #255
closes this: at most half of what the block is worth, so a cut track leaves 12
(`salvage-rule-design.md`; not built, #320).

**2. With today's enemies there are seven types to unlock.** `hull`, `turret`,
`glacis`, `turret_ring`, `engine_deck`, `track`, `heavy_cannon`; the leader is
built from the same module types (`game/data/robots/tank.tres`,
`tank_leader.tres`). The rule decided (`direction.md`, 2026-12-31; not built,
#320): each core kill unlocks one type, picked among the blocks left on the
wreck, incapacitated ones included; blocks taken off before the core all unlock;
a lost run keeps its unlocks. So unlocking all seven takes (worked out):

| How the tanks are killed | Siege tanks |
|---|---|
| Always at the core | 7 |
| Turret ring first once (turret, cannon and a pick), then at the core | 5 |

The last pick of the second row has to come from a tank whose ring is not broken.
A type with no place on any machine is not to be offered
(`first-prey-design.md`), which can leave fewer than seven. Taking a tank wholly
apart is not worked out here: E3.

**3. Upgrades and income are already in the matrix.** Since #257 a fully
upgraded design takes five siege tanks (vehicle) or four (tank), all salvage
scrapped, and four with their tracks cut (finding 1). The salvage rule of #255
raises that to between seven and twelve (`balance-matrix.md`).

## What is measured

All thresholds in "Passes when" are **my proposals**, not decisions.

| # | Indicator | Passes when | Waits for |
|---|---|---|---|
| E1 | Enemies salvaged and scrapped to pay for the cheapest upgrade, every upgrade of a design, and a lost wheel | the first enemy defeated pays for at least one upgrade; every upgrade of a design takes five to seven siege tanks | #320 |
| E2 | Scrap per module: destroyed by the cheapest cut, against scrapped whole, with the shots each takes | destroying gives at most half of the whole | nothing |
| E3 | Three ways to kill one enemy: the core only; the turret ring first, then the core; strip it, then the core. For each: shots, seconds, attacks taken while it is armed, modules recovered, scrap, types unlocked | no way gives at least as much of everything for no more cost than every other | #289, #320 |
| E4 | Types newly unlocked by each enemy, and enemies defeated to unlock every type, for each way of killing; with today's enemies and with any other enemy or rule proposed | the build gives the counts of finding 2; a proposal is compared on the same counts | #320 |
| E5 | Starting configurations the unlocked blocks allow: firepower, HP, speed, turning on the spot, arc | none is at least as good as every other on all of them; the dominated ones are listed as traps | the limit (question 2) |
| E6 | What each purchase buys per scrap: every upgrade, and the wheel | no purchase is best on every measure; none buys nothing | nothing |
| E7 | Fights with a loadout and purchases, several seeds | T3, and a machine with nothing unlocked still beats a lone siege tank and the leader, on both designs | #289, #320 |

## How

| Test | Indicators | How | Evidence it gives |
|---|---|---|---|
| T5 | E1, E2, E4, E6 | a headless script, `evidence/progression-295/economy.gd`, to be written like `balance_matrix.gd`: it builds robots from the game's classes, cuts or kills them and counts what falls. Prices and yields that are not decided are parameters, swept and printed | measured for what the game does today; theoretical where it applies a rule not built |
| T6 | E3 | `balance_matrix.gd`'s aimed shooting, with two aims in sequence and the yield counted. Its `_silenced` must test for a weapon that still has function, not for an attached one (#289) | measured shots; attacks taken are worked out from the enemy's cycle, since nothing shoots back |
| T7 | E5 | the script of T5 enumerates the configurations within the limit and marks those that dominate or are dominated | measured stats, no fight |
| T3 | E7 | the bot of `evidence/opening-145/`, extended to take a loadout, to spend scrap and to face the enemies the test names, five seeds as in `playtest-172.md`; results listed by seed | measured outcome of a bot, which is not a player |
| T4 | E3, E5 | three questions added to the play test (#294): did you ever destroy a part on purpose for scrap; did you go for the turret ring first; did you change your starting vehicle, and why | what a person says |

A test passes or fails on the table above. A failure is reported with the
numbers and at most a proposed change; no value changes without the owner.

Order: E2 and T5's first part can run today. E1, E3 and E4 can run before #320
with the rule applied by the script, marked theoretical, and again once built.
E5 needs the limit of question 2. E7 comes last.

## What is assumed

- Counts are per enemy defeated, so they hold with or without waves. Scrap and
  whole modules do not pass to the next run. Unlocked blocks do, a lost run's
  too (owner).
- "Half or less" is taken against what the whole block is worth when scrapped.
- The scrap of a block left after a core kill is the design's first value (half a
  scrap for each cube standing, at most half of the worth); the owner gave no
  figure, so it is also swept from none to the whole block's value.
- Enemies stay the siege tank and the leader until factions have game data.
- Aim is perfect and the target stands still in T6, so its costs are the lowest
  possible.

Not covered until it exists: ammunition (`ammunition-plan.md`), rubble, the
chain bounty and the score (`chains-and-materials-design.md`).

## The questions of #295

1. **How long should unlocking last?** Answered by the owner on 2026-12-31: one
   unlock for each core kill (finding 2). Making it last longer takes enemies
   with other blocks.
2. **What limits the starting configuration?** **Open.** A mass, a number of
   blocks or fixed places. Without a limit, two salvaged cannons can be there
   from the start of the next run.
3. **At what level is a block unlocked?** At level 1, says the design of #255:
   "there are no bonuses to statistics" (owner), and the leader's blocks are
   level 3.
4. **Is the scrap from a cut track intended?** No, by the design of #255: its
   cap of half the worth closes it (finding 1).
