# Scrap Arena: what an enemy's blocks give you

Design for issue #255, 2026-12-31, by nora-game-designer. It changes no code: the
build is an issue of its own, after #289.

Each number is marked **data** (read from the game, cited), **worked out**
(arithmetic on data), **first value** (the game designer's call, changed by the
play test) or **owner** (decided by the owner). In this document a block is a
module, and *worth* is what the workshop pays to scrap a whole one: half a scrap
per cube (data, `Inventory.scrap_value`).

## What the owner decided

On 2026-12-31 (`projects/scrap-arena/direction.md`, "demolition, progression
between runs, and the explosive shell"):

- **The state decides.** A block that still works is recovered and unlocked. One
  that no longer works but is not destroyed is only unlocked. A destroyed one
  leaves "meta o meno dei materiali".
- **After a core kill** the blocks still attached and working leave scrap, and
  are unlocked. A block has to come off before the core is destroyed to be used
  at once.
- **Below 60% of its cubes a block stops completely** (incapacitated, #289).

## The rule

A block's state is read at the moment it leaves the enemy, or at the moment the
core is destroyed for those still attached.

| State then | Came off before the core went | Still attached when the core went |
|---|---|---|
| **Works** (intact, working) | recovered, unlocked | scrap, unlocked |
| **Incapacitated** | unlocked | unlocked |
| **Destroyed** | scrap | scrap |

- **Whatever tears it off, the rule is the same:** shot, blade, ram, collapse,
  blast or fire. An explosion costs you a block by breaking it, not by being an
  explosion.
- **Blocks that come off together** are read one by one. A turret that falls with
  a broken cannon gives the turret, and only unlocks the cannon.
- **In one hit that takes a block off and then destroys the core,** the block is
  recovered: it came off first.
- **An enemy that can neither shoot nor move** counts as defeated
  (`disarmed-enemy-design.md`). Its core was never destroyed, so its blocks count
  as come off before. Taking an enemy apart to the end is the way to get
  everything it still has.
- **The core** is never recovered and never unlocked.
- **The player's own blocks** do not unlock anything. One that comes off can be
  collected again in any state but destroyed, as today.

### How much scrap

One rule wherever a block becomes scrap in the field, for enemies and player:
**half a scrap for each cube still standing, and at most half of what the block is
worth,** rounded down (first value).

| Block of a siege tank | Worth (data) | At most, as scrap in the field |
|---|---|---|
| `hull` | 56 | 28 |
| `turret` | 33 | 16 |
| `track`, each of two | 24 | 12 |
| `engine_deck` | 13 | 6 |
| `glacis` | 8 | 4 |
| `turret_ring` | 6 | 3 |
| `heavy_cannon` | 6 | 3 |

- **It closes the track's loophole.** Cutting one slice off a track leaves 44
  scrap today, against 24 for a whole one (iris, #255). It will leave 12.
- **Taking a block off is worth twice as much** as leaving it on the wreck, even
  for a player who only wants scrap.

What one siege tank gives, everything scrapped (worked out from the table):

| How | Scrap | Three tanks | Parts to use at once | Unlocked |
|---|---|---|---|---|
| Today, at the core | 170 | 510 | all | none, the rule is not built |
| At the core | 84 | 252 | none | all but the core |
| Turret ring first, then the core | about 102 | about 306 | turret, cannon | all but the core and the ring |

With the upgrade costs doubled (#257), the tanks before the last wave pay between
0.35 and 0.47 of a fully upgraded machine (720 for the vehicle, 648 for the tank).
The matrix proposes 0.4 to 0.7: a player who takes parts off is inside it, one who
only shoots cores is just below.

### What is unlocked

- **The unlock is immediate.** It does not have to be collected, so a block
  cannot be lost by driving away. A block to use at once still has to be.
- **Once is enough.** A type unlocked stays unlocked, and later ones only give
  their part or their scrap.
- **At level 1,** whatever the level of the one recovered: "there are no bonuses
  to statistics" (owner), and the leader's blocks are level 3.
- **A run you lose keeps its unlocks** (proposed; question 1).

## What the player sees

| Moment | What shows |
|---|---|
| A block drops below 60% | it smokes and its lights go out, on every machine, so the player knows when to stop shooting it |
| A working block comes off | the green diamond, as today |
| A destroyed block, or a working one after a core kill | the yellow diamond, as today. The wreck of a core kill burns first, as today |
| An incapacitated block comes off or stays on the wreck | no diamond: there is nothing to collect. It lies there as debris |
| A type is unlocked for the first time | a line at once: "UNLOCKED: Heavy cannon". After a core kill, one line for all of them |
| A core kill with working blocks still on | once a run, under that line: "Take parts off first to keep them" |
| The collected panel, the end screen | as `first-ten-minutes-design.md` says |

The messages stand in the middle of the screen for as long as today's do
(`Arena.show_message`), and none of them says a number the rule does not have.

## Why it is worth it

- **Three ways to finish an enemy, and each wins something.** The core is quick
  and safe, and unlocks. The ring first gives a cannon for the next wave. Taking
  it apart gives the most, under fire for the longest.
- **The risk:** a core kill unlocks nearly every type an enemy carries, so with
  today's two enemies, built from the same types, the first kill can finish the
  unlocking (iris, #297; rex, #300). That follows from the owner's answer and is
  not changed here: question 2 asks.
- **A consequence to know:** a tank's hull holds its core, tracks and deck, so in
  practice those come whole only from an enemy taken apart. A turret and its
  cannon are the parts to aim for.

## Not in this design

- Which blocks are there from the first run, and what limits the starting
  configuration (iris's questions in #297).
- The chain bounty: it still counts only blocks that are recovered
  (`chains-and-materials-design.md`).
- What a drone leaves (`weapon-system-design.md`, proposed in #299).

## Questions for the owner

1. **Do the blocks unlocked in a run you lose stay unlocked?** Recommended: yes.
   A lost run then still leaves something, which is the reason to start another.
2. **Is it fine that the first tank killed unlocks nearly everything?**
   - **A. Yes, as decided.** Unlocking lasts only when there are enemies with
     different blocks, such as the three factions.
   - **B. One block for each core kill** (recommended). When the wave ends, the
     player picks which of the wreck's working blocks to unlock. Blocks taken off
     before still all unlock. Taking an enemy apart then pays in unlocks too, and
     there is a choice to make after each wave. It changes the owner's answer on
     the core kill, so nothing of it is in the rule above.

## Checks for the build

- A siege tank killed at the core from intact: no module to collect, 84 scrap in
  all, every type but the core unlocked.
- Its ring destroyed first: turret and cannon collected as modules, both unlocked.
- A turret below 60% of its cubes that comes off: nothing to collect, unlocked.
- A track cut by one slice: 12 scrap, not unlocked.
- A blast and a shot that leave a block in the same state give the same.
- An enemy without weapons and without mobility: its working blocks can be
  collected as modules.
- The leader's turret, level 3: unlocked at level 1; if it was recovered, it is
  level 3 for the rest of that run, as today.
- The same type twice: one "UNLOCKED" line.
- `balance_matrix.gd` is run again, and iris's indicators E1 to E3 (#297) read
  its result.
- **Play test:** did the player ever hold fire to save a part? Could they say why
  a wreck left parts, scrap or nothing?
