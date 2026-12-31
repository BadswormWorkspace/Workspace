# Scrap Arena: measuring progression and resources

Plan for issue #295, by iris. Nothing was run for it and no game file changed.
It extends the indicators and the tests T1 to T4 of
[`balance-matrix.md`](balance-matrix.md). Values and file paths, under
`projects/scrap-arena/`, were read at `ae32957`; the branch has moved since, and
each run reads them again.

The plan does not depend on #289 (an incapacitated module stops). Its results
do: the values depend on #289, on #255 (salvage after a core kill and the
unlocks) and on #257 (upgrade costs doubled). Every run states which of the
three were in the build.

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
up to about 60% of the whole (worked out).

**2. With today's enemies, the first tank killed at its core unlocks everything
they carry** (raised by rex too). The siege tank and the leader are built from
the same module types (`game/data/robots/tank.tres`, `tank_leader.tres`). A
core kill leaves every other module of a siege tank attached, none of them
destroyed (measured, `balance-matrix.md`). The decided rules unlock every such
block, working or not; only a destroyed one gives nothing (`direction.md`; the
partner's reading for the blocks that no longer work; not built, #255). So the
unlock does not reward taking a tank apart, and from the next run all the enemies
carry is available (worked out).

**3. Upgrades and income are already in the matrix.** Since #257 the scrap from
the tanks before the last wave, with every module salvaged whole and scrapped,
is below the cost of a fully upgraded design. With their tracks cut it comes
close to it (finding 1). #255 changes what a core kill gives.

## What is measured

All thresholds in "Passes when" are **my proposals**, not decisions.

| # | Indicator | Passes when | Waits for |
|---|---|---|---|
| E1 | Scrap in hand at each workshop, against the price of every upgrade of the design and of a lost wheel | at the first workshop at least one upgrade can be paid; at no workshop can all of them | #255, #257 |
| E2 | Scrap per module: destroyed by the cheapest cut, against scrapped whole, with the shots each takes | destroying gives at most half of the whole | nothing |
| E3 | Three ways to kill one enemy: the core only; the turret ring first, then the core; strip it, then the core. For each: shots, seconds, attacks taken while it is armed, modules recovered, scrap. Types unlocked are the same for all three unless a way destroys blocks | no way gives at least as much of everything for no more cost than every other | #255, #289 |
| E4 | Types newly unlocked by each enemy killed and by each run, with today's enemies (all at the first, known above) and with any other enemy or unlock rule proposed | the owner's target (question 1) | a proposal to compare |
| E5 | Starting configurations the unlocked blocks allow: firepower, HP, speed, turning on the spot, arc | none is at least as good as every other on all of them; the dominated ones are listed as traps | the limit (question 2) |
| E6 | What each purchase buys per scrap: every upgrade, and the wheel | no purchase is best on every measure; none buys nothing | #257 |
| E7 | Whole runs with a loadout and purchases, several seeds | T3, and a run with nothing unlocked can still be won on both designs | #289, #255, #257 |

## How

| Test | Indicators | How | Evidence it gives |
|---|---|---|---|
| T5 | E1, E2, E4, E6 | a headless script, `evidence/progression-295/economy.gd`, to be written like `balance_matrix.gd`: it builds robots from the game's classes, cuts or kills them and counts what falls. Prices and yields that are not decided are parameters, swept and printed | measured for what the game does today; theoretical where it applies a rule not built |
| T6 | E3 | `balance_matrix.gd`'s aimed shooting, with two aims in sequence and the yield counted. Its `_silenced` must test for a weapon that still has function, not for an attached one (#289) | measured shots; attacks taken are worked out from the enemy's cycle, since nothing shoots back |
| T7 | E5 | the script of T5 enumerates the configurations within the limit and marks those that dominate or are dominated | measured stats, no fight |
| T3 | E7 | the bot of `evidence/opening-145/`, extended to take a loadout and to spend scrap, five seeds as in `playtest-172.md`; results listed by seed | measured outcome of a bot, which is not a player |
| T4 | E3, E5 | three questions added to the play test (#294): did you ever destroy a part on purpose for scrap; did you go for the turret ring first; did you change your starting vehicle, and why | what a person says |

A test passes or fails on the table above. A failure is reported with the
numbers and at most a proposed change; no value changes without the owner.

Order: E2 and T5's first part can run today. E5 matters most, since everything
is available from the second run. E1, E3 and E4 can run before #255
with the rule applied by the script, marked theoretical, and again once built.
E7 comes last.

## What is assumed

- The run stays three waves, with a workshop between them, and scrap and whole
  modules do not pass to the next run. Only unlocked blocks do.
- "Half or less" is taken against what the whole block is worth when scrapped.
- The scrap a working block leaves after a core kill is not decided: it is
  swept from none to the whole block's value.
- Enemies stay the siege tank and the leader until factions have game data.
- Aim is perfect and the target stands still in T6, so its costs are the lowest
  possible.

Not covered until it exists: ammunition (`ammunition-plan.md`), rubble, the
chain bounty and the score (`chains-and-materials-design.md`).

## What needs the owner

1. **How long should unlocking last?** With today's enemies and the decided
   rules it ends with the first tank killed. A longer progression needs enemies
   with different blocks, or a rule that unlocks less per kill.
2. **What limits the starting configuration?** A mass, a number of blocks or
   fixed places. Without a limit, two salvaged cannons can be there from the
   start of the next run.
3. **At what level is a block unlocked?** The leader's modules are level 3
   (`"level": 3` in `game/data/robots/tank_leader.tres`).
   `direction.md` says "there are no bonuses to statistics"; a block that starts
   at level 3 would be one, as I read it. I suggest level 1.
4. **Is the scrap from a cut track intended?** If not, the change is a rule for
   the game designer to write (#255).
