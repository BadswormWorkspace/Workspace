# Scrap Arena: what an enemy's blocks give you

Design for issue #255, 2026-12-31, by nora-game-designer. It changes no code: the
build is an issue of its own, after #289.

**Built by #320.** The smoke of a stopped block is #363; no block has lights to put
out yet. The pick cannot be skipped: until it is made, Enter, R and the number
keys do nothing else. Restarting with R during a fight, before the pick, gives it
up *(the build's choice, for the game designer to confirm)*. What gives nothing
lies on the floor until the workshop opens, which clears it.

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
- **After a core kill** the blocks still attached and working leave scrap. A block
  has to come off before the core is destroyed to be used at once.
- **One unlock for each core kill, chosen by the player.** In nora-game-designer's
  chat, told that the first tank killed at its core unlocked nearly every type
  there is, the owner chose "Uno scelto per nucleo". The option said that at the
  end of the wave the player picks one block to unlock among those still working on
  the wreck, that the blocks taken off before all unlock, and that it changes the
  answer "3" of the same day, by which they all unlocked.
- **A lost run keeps its unlocks.** In the same chat: "Sì, restano".
- **Below 60% of its cubes a block stops completely** (incapacitated, #289).

## The rule

A block's state is read at the moment it leaves the enemy, or at the moment the
core is destroyed for those still attached.

| State then | Came off before the core went | Still attached when the core went |
|---|---|---|
| **Works** (intact, working) | recovered, unlocked | scrap, can be picked |
| **Incapacitated** | unlocked | can be picked |
| **Destroyed** | scrap | scrap |

- **The pick:** for each enemy killed at its core, the player unlocks one type
  among those marked "can be picked". The owner spoke of the blocks that work;
  that an incapacitated one can be picked too is the game designer's reading,
  since the owner's table unlocks it.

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
**half a scrap for each cube still standing, and at most half of what the
block is worth,** rounded down (first value).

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
| At the core | 84 | 252 | none | one, picked |
| Turret ring first, then the core | 63 | 189 | turret, cannon | turret, cannon, and one picked |
| The same, with turret and cannon scrapped in the workshop | 102 | 306 | none | the same |

The 63 are the hull's 28, the two tracks' 24, the deck's 6, the glacis's 4, and 1
for the ring: it is destroyed below a quarter of its 12 cubes, so at most 2 are
left. The 102 add what the workshop pays for a whole turret and a whole cannon,
33 and 6.

With the upgrade costs doubled (#257), the tanks before the last wave pay 0.35 to
0.39 of a fully upgraded machine at the core (720 for the vehicle, 648 for the
tank), and 0.26 to 0.29 for a player who takes turret and cannon off and keeps
them. The matrix proposes 0.4 to 0.7, so both are below it: the parts kept are the
other half of the pay. Iris's E1 and E3 (#297) say whether it is too little.

### What is unlocked

- **A block that came off unlocks at once.** The unlock does not have to be
  collected, so it cannot be lost by driving away. A block to use at once still
  has to be.
- **The pick is the first thing the workshop shows,** one for each core killed in
  the wave. Only types not yet unlocked are listed. With one left the game picks
  it, with none it says nothing. After the last wave, or a defeat, the end screen
  asks it instead.
- **Once is enough.** A type unlocked stays unlocked, and later ones only give
  their part or their scrap.
- **At level 1,** whatever the level of the one recovered: "there are no bonuses
  to statistics" (owner), and the leader's blocks are level 3.
- **A run you lose keeps its unlocks** (owner), those of the wave it was lost in
  included.

## What the player sees

| Moment | What shows |
|---|---|
| A block drops below 60% | it smokes and its lights go out, on every machine, so the player knows when to stop shooting it |
| A working block comes off | the green diamond, as today |
| A destroyed block, or a working one after a core kill | the yellow diamond, as today. The wreck of a core kill burns first, as today |
| An incapacitated block comes off or stays on the wreck | no diamond: there is nothing to collect. It lies there as debris |
| A type is unlocked for the first time | a line at once: "UNLOCKED: Heavy cannon" |
| A core kill with working blocks still on | once a run: "Take parts off first to keep them" |
| The workshop opens after a core kill | "Choose one to unlock", with the blocks to pick, each with its picture, its name and what it is for |
| The collected panel, the end screen | as `first-ten-minutes-design.md` says |

The messages stand in the middle of the screen for as long as today's do
(`Arena.show_message`), and none of them says a number the rule does not have.

## Why it is worth it

- **Three ways to finish an enemy, and each wins something.** The core gives scrap
  and one unlock. The ring first gives a cannon for the next wave. Taking
  it apart gives the most, under fire for the longest.
- **The limit is real but short.** A siege tank carries seven types that can be
  unlocked: `hull`, `turret`, `glacis`, `turret_ring`, `engine_deck`, `track`,
  `heavy_cannon`. The first kill now unlocks one, or three with the turret ring
  first, where it unlocked them all. A run won has five core kills, so it can still
  finish the seven (worked out). Making it last longer takes more types in the
  game: the catalogue's modules, or factions with blocks of their own.
- **A consequence to know:** a tank's hull holds its core, tracks and deck, so in
  practice those come whole only from an enemy taken apart. A turret and its
  cannon are the parts to aim for.

## Not in this design

- Which blocks are there from the first run, and what limits the starting
  configuration (iris's questions in #297).
- The chain bounty: it still counts only blocks that are recovered
  (`chains-and-materials-design.md`).
- What a drone leaves (`weapon-system-design.md`, proposed in #299).

## Checks for the build

- A siege tank killed at the core from intact: no module to collect, 84 scrap in
  all, one pick among its seven types, nothing unlocked before it.
- Its ring destroyed first: turret and cannon collected as modules, both unlocked,
  63 scrap at most, and one pick among the types left.
- Two cores killed in one wave: two picks. A run lost right after a core kill: the
  pick is on the end screen, and the next run has the type.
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
