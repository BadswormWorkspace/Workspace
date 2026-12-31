# Scrap Arena: measuring progression and resources

Plan for issue #295, by iris. Nothing was run for it and no game file changed.
It extends the indicators and the tests T1 to T4 of
[`balance-matrix.md`](balance-matrix.md). Values were read at `ae32957`.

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
scrap at one scrap each. A whole module scrapped in the workshop gives half a
scrap per cube.

| Module | Scrapped whole | Cut | Cost of the cut | Kind |
|---|---|---|---|---|
| `track` | 24 | 44 | one slice of 4 cubes | the cut is asserted by `test_m2_stage3b.gd`; the whole is worked out |

The owner's rule for a destroyed block is "si recupera meta o meno dei
materiali" (`direction.md`, 2026-12-31). Read as half of what the whole block
is worth, which is my reading, a cut track gives nearly twice the whole and
nearly four times the most the rule allows. A wheel breaks the same way (4 for
one cube, against 3 whole), but the enemies carry none. `glacis` is destroyed
below 30% of its cubes, so it can give up to about 60% of the whole (worked
out).

**2. With today's enemies, one kill can unlock everything they carry.** The
siege tank and the leader are built from the same module types. A core kill
leaves every other module of a siege tank attached (measured,
`balance-matrix.md`), and the rule decided for a core kill unlocks the ones that
still work (`direction.md`; not built, #255). If nearly all of them do,
unlocking would be complete after the first enemy.

**3. Upgrades and income are already in the matrix.** At today's costs the
scrap from the tanks before the last wave exceeds the cost of a fully upgraded
design; #257 puts it below. That figure counts every module salvaged whole and
scrapped; #255 changes what a core kill gives.

## What is measured

All thresholds in "Passes when" are **my proposals**, not decisions.

| # | Indicator | Passes when | Waits for |
|---|---|---|---|
| E1 | Scrap in hand at each workshop, against the price of every upgrade of the design and of a lost wheel | at the first workshop at least one upgrade can be paid; at no workshop can all of them | #255, #257 |
| E2 | Scrap per module: destroyed by the cheapest cut, against scrapped whole, with the shots each takes | destroying gives at most half of the whole | nothing |
| E3 | Three ways to kill one enemy: the core only; the turret ring first, then the core; strip it, then the core. For each: shots, seconds, attacks taken while it is armed, modules recovered, types unlocked, scrap | no way gives at least as much of everything for no more cost than every other | #255, #289 |
| E4 | Kills and runs until every unlockable type is unlocked, for each way in E3 | the owner's target (question 1) | #255 |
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

Order: E2 and T5's first part can run today. E1, E3 and E4 can run before #255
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

1. **How long should unlocking last?** Today's data allow one kill. A longer
   progression needs enemies with different blocks, or a rule that unlocks less
   per kill.
2. **What limits the starting configuration?** A mass, a number of blocks or
   fixed places. Without a limit, two salvaged cannons can be there from the
   start of the next run.
3. **At what level is a block unlocked?** The leader's modules are level 3.
   `direction.md` says "there are no bonuses to statistics"; a block that starts
   at level 3 would be one, as I read it. I suggest level 1.
4. **Is the scrap from a cut track intended?** If not, the change is a rule for
   the game designer to write (#255).
