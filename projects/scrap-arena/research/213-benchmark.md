# Scrap Arena: what makes comparable games worth coming back to

Issue #213, by kai, 2026-12-31. A proposal for the owner and
nora-game-designer to discuss. Nothing here is approved, and no implementation
issue was opened.

**How to read it.** **[E]** is evidence, with a source and its date. **[H]** is
a hypothesis or my own judgment. Sales, reviews and player counts are proxies
of popularity. Retention is not public for any game here, so no claim says why
players stay as if it were measured.

## Summary

The build has the parts of a fight and a rebuild, and little reason to start a
second run. **[H]** In order of expected impact, revised after the owner's answers below:

1. **Make the salvage between fights a choice**, with a carry limit and enemies
   that carry different things.
2. **Let the player pick the next fight** from short contracts with different
   objectives and rewards.
3. **Leave something behind after a run:** parts discovered and records, not
   stat boosts.
4. **Make bringing something down a second way to win**, beside the guns.
5. **Radical: the fight is not the goal.** Demolition and salvage raids, where
   enemies are the pressure and what you drive out with is the score.

## The owner's answers (2026-12-31)

Given in my chat, after the first version of this report. That version put the
collapse first and asked three questions: whether felling buildings is how
fights are won or a bonus, whether progression between runs is still out, and
whether to run a no-code demolition session. The answer, in the owner's words:

> "e' un bonus ma potrebbe essere anche un modo per vincere. dobbiamo ancora
> sistemare i mezzi, ora il carro non lancia un proiettile esplosivo per
> esempio. la progressione fra le partite esiste, mi piace la struttura
> roguelike. la sessione di prova possiamo rimandarla per il momento."

What I take from it **[H]**:

- A collapse is a bonus that can also win. It does not have to be the way.
- The machines need work first; the tank fires no explosive round, for one.
- Progression between runs is part of the game, and so is the roguelike
  structure. The spec still lists progression as out of scope, and the build
  played saves nothing between runs.
- The demolition session is put off.

Asked then what should carry over between runs, with my proposal of
discovered parts and no stat boosts, the owner answered:

> "si, si sbloccano blocchi per la configurazione iniziale del mezzo"

So a run unlocks blocks that the machine can start a later run with. I read
"blocchi" as the modules the machine is built from **[H]**.

The explosive round is planned in the
[ammunition plan](../../../docs/scrap-arena/ammunition-plan.md), and ammunition
comes after the damage kinds and the chains in the code order of
`direction.md`. Changing that order is the owner's call.

## Where the build is

Build played and code read: `concept/scrap-arena` at `16b466e`. The branch moved
on while this was written, with the enemy core readout (PR #182), buying back a
wheel (PR #188) and a new cannon shot (PR #174). The run below was not repeated.

**My run [E]** (2026-12-31, RTX 4070, i7-12700K, 1600x900), with the bot of
[`playtest-142.md`](../evidence/playtest-142.md), which is not a person: it
drives in a circle and aims at the enemy core, which that build did not show.

```
godot --path projects/scrap-arena/game --resolution 1600x900 -s <abs>/projects/scrap-arena/evidence/playtest-142/bot.gd -- policy=circle design=vehicle aim=core seed=1 limit=300 shots=<dir>
```

- Won, 163.2 s in the arena. The bot fires only at enemies, so the rules do not
  require breaking the district to win.
- After wave 1 the floor offered one tank's modules (tracks, glacis, hull,
  engine deck, turret ring, turret, heavy cannon). After wave 2 it offered the
  same set twice.
- The bot mounted nothing in either workshop and still won.

![Six captures of the run](213-benchmark/build-run.jpg)

1: the fight in wave 2. 2: a hit. 3: wave 2 cleared, salvage markers. 4: the
workshop. 5: the leader. 6: the end screen, whose only offer is "Play again".

**In the code [E]** (read at `16b466e`): the enemy data are a siege tank and a
leader tank. I found no chain reactions, score, multiplier, rubble collection,
ammunition or saved progress. Several of these are decided or designed
([`direction.md`](../direction.md),
[chains and materials](../../../docs/scrap-arena/chains-and-materials-design.md))
and are not proposed again here.

**From other playtests [E]:**

- A building could not be collapsed by hand in about two minutes of tank fire
  ([cubes gate](../evidence/cubes-gate-playtest.md), 2026-12-29, an earlier
  build).
- The owner found that some buildings do not break easily with the current guns
  (`README.md`, decision log, 2026-12-28).
- Waves fell only to core shots while the core was hidden
  ([`playtest-142.md`](../evidence/playtest-142.md), 2026-12-30). The readout
  that shows it was merged after my run.
- With the new opening, a sweeping aim clears the first wave far more often, and
  no such run wins
  ([`playtest-172.md`](../evidence/playtest-172.md), 2026-12-31).

**Starting point from the owner.** The decisions of 2026-12-31 are in PR #194,
not merged when this was written: three enemy factions, no bullet hell for now,
the genre still open, and a liking for the roguelike structure.

## Benchmark

### Numbers

Snapshot of 2026-12-31 from
[`steam_numbers.py`](213-benchmark/steam_numbers.py), which writes
[`steam_numbers.csv`](213-benchmark/steam_numbers.csv). Steam only: consoles,
other stores and sales are not in them. "Peak" is steamcharts' highest
concurrent players; "30 days" is the highest in the last 30.

| Game | Released | Reviews | Positive | Peak (month) | 30 days |
|---|---|---|---|---|---|
| Crossout | 2017-07 | 71111 | 74% | 12115 (2023-01) | 2055 |
| TerraTech | 2018-08 | 20769 | 92% | 5714 (2020-04) | 452 |
| TerraTech Worlds | 2024-03 | 2058 | 62% | 2492 (2024-03) | 38 |
| TerraTech Legion | 2026-04 | 2405 | 82% | 4181 (2026-05) | 453 |
| Robocraft | 2017-08 | 117219 | 73% | 26598 (2014-08) | 15 |
| Besiege | 2015-01 | 48327 | 95% | 11120 (2020-02) | 745 |
| Carmageddon: Rogue Shift | 2026-02 | 795 | 63% | 311 (2026-02) | 23 |
| Pacific Drive | 2024-02 | 22204 | 83% | 18428 (2024-02) | 558 |
| Nimbatus | 2018-10 | 1766 | 78% | 1310 (2020-05) | 14 |
| Teardown | 2020-10 | 130521 | 95% | 14994 (2026-03) | 4609 |
| Red Faction Guerrilla Re-Mars-tered | 2018-07 | 3446 | 79% | 1506 (2018-07) | 61 |
| Red Faction: Armageddon | 2011-06 | 2649 | 70% | 1827 (2012-12) | 17 |
| Brigador | 2016-06 | 4617 | 93% | 594 (2020-06) | 27 |
| Risk of Rain 2 | 2019-03 | 244061 | 93% | 74945 (2024-08) | 10019 |
| Brotato | 2022-09 | 117013 | 95% | 38761 (2024-11) | 19373 |
| Vampire Survivors | 2021-12 | 255014 | 98% | 77061 (2022-02) | 5544 |
| Backpack Battles | 2024-03 | 19327 | 91% | 36348 (2024-03) | 1700 |

A game with few concurrent players today is not a failed one: a finished
single-player game empties out. **[H]**

### Block builders and vehicles

**Crossout** (free, online vehicle combat). Praised for vehicle building;
criticised for monetisation, grind and matchmaking **[E]**
([VaporLens](https://vaporlens.app/app/386180/crossout), an automatic summary
of Steam reviews, updated 2026-01-17). Damaging an enemy part changes its
vehicle at once **[E]**
([store](https://store.steampowered.com/app/386180/), read 2026-12-31). For
us: building and dismantling is the strong part; a paid or grinding wall around
it is what people name against it.

**TerraTech.** The player fights rivals and takes their blocks **[E]**
([Wikipedia](https://en.wikipedia.org/wiki/TerraTech), edited 2026-11-10). For
us: salvage from enemies is not new by itself.

**TerraTech Worlds** (the successor, early access). Recent reviews complain of
abandonment and bugs, and one of paying a licence to use parts shot off an
enemy **[E]**
([Steam reviews](https://steamcommunity.com/app/2313330/reviews/), 24 to 30
December, year not printed). For us: do not put a lock between what the player shoots off and what they may
mount.

**TerraTech Legion** (block vehicles in a survivors roguelite). The closest new
neighbour. Building is praised by both reviews cited; one finds content and
replay thin, with four characters and four planets **[E]**
([3rd-strike](https://3rd-strike.com/terratech-legion-review/), 2026-05-03;
[PlayDay.One](https://playday.one/2026/04/30/terratech-legion-review/),
2026-04-30). Negative reviews say unlocks dilute the random pool until a build
is hard to make, and that stat meta-progression is bland **[E]**
([Steam](https://steamcommunity.com/app/3596700/negativereviews/?browsefilter=toprated),
May and June, year not printed). For us: "block vehicle plus roguelite" alone
no longer sets a game apart. **[H]**

**Robocraft and Robocraft 2.** Robocraft 2 was delisted and the studio closed,
citing market conditions and server costs **[E]**
([Game Developer](https://www.gamedeveloper.com/business/robocraft-2-developer-freejam-shuts-down),
2025-01-09). Robocraft had stayed under 1,000 concurrent players since mid-2020
**[E]**
([GamingOnLinux](https://www.gamingonlinux.com/2025/01/freejam-studio-closing-with-robocraft-and-robocraft-2-shutting-down/),
2025-01-09). For us: an online game carries costs a single-player one does not.
No design cause is claimed.

**Besiege** (build a siege machine, solve a level). Praised for its building
tools and puzzles **[E]**
([PC Gamer](https://www.pcgamer.com/besiege-review/), 2020-02-25). Criticised
for little guidance **[E]**
([Wikipedia](https://en.wikipedia.org/wiki/Besiege_(video_game)), read
2026-12-31, citing RPS). For us: a clear objective and several ways to meet it.
**[H]**

**Carmageddon: Rogue Shift** (roguelite car combat, routes on a random graph,
[store](https://store.steampowered.com/app/1712100/), read 2026-12-31).
Criticised for two main event types, track fatigue, handling at launch, and
nothing gained for beating a run **[E]**
([DarkZero](https://darkzero.co.uk/game-reviews/carmageddon-rogue-shift-pc-review/),
2026-02-17;
[Nintendo Life](https://www.nintendolife.com/reviews/nintendo-switch-2/carmageddon-rogue-shift),
2026-02-09). For us: a route map does not make variety if the stops are alike.
**[H]**

**Pacific Drive** (scavenge, repair the car, drive out). Sold one million units
**[E]**
([Push Square](https://www.pushsquare.com/news/2025/02/ironwood-studios-pacific-drive-cruises-past-1-million-copies-sold),
2025-02-20). For us: a car that is damaged, repaired and brought home can carry
a run. **[H]**

**Nimbatus** (build a drone, roguelike campaign). The roguelike mode is called
repetitive, with little variety of missions, enemies and places, and it limits
the parts **[E]** ([3rd-strike](https://3rd-strike.com/?p=112390),
2020-05-20). For us: a run structure over a builder fails if it only takes away
building. **[H]**

### Destruction

**Teardown.** Full destruction gave players too much freedom for the early
prototypes to work. The answer was a calm phase to plan and prepare, then a
timed run **[E]**
([Game Developer](https://www.gamedeveloper.com/design/combining-bombastic-heists-with-a-fully-destructible-voxel-world-in-i-teardown-i-),
2021-07-21). For us: destruction needs an objective that asks for it. **[H]**

**Red Faction: Guerrilla and Armageddon.** Guerrilla sells destruction as
tactics: ambushes and chain explosions
([store](https://store.steampowered.com/app/667720/), read 2026-12-31).
Armageddon kept the destruction but became a linear shooter, which critics
questioned; it sold poorly and the publisher dropped the series **[E]**
([Wikipedia](https://en.wikipedia.org/wiki/Red_Faction:_Armageddon), read
2026-12-31;
[Shacknews](https://www.shacknews.com/article/69464/red-faction-armageddon-sales-below-expectations-thq-disappointed),
2011-07-27). That the change caused the sales is not shown.

**Brigador** (isometric mech and tank shooter). Everything destroyed pays
money, which unlocks vehicles and guns **[E]**
([store](https://store.steampowered.com/app/274500/), read 2026-12-31).
Controls and difficulty are called daunting **[E]**
([PC Gamer](https://www.pcgamer.com/brigador-review/), 2016-06-29).

### Run structure

**Risk of Rain 2.** Looting longer raises the difficulty; leaving early risks
being too weak **[E]**
([Game Developer](https://www.gamedeveloper.com/design/risk-of-rain-interview),
2024-04-11, about the series). The designers try to weave choice into items
**[E]**
([Game Developer](https://www.gamedeveloper.com/design/how-moving-from-2d-to-3d-shaped-the-design-of-i-risk-of-rain-2-i-),
2019-08-14).

**Brotato.** Waves of 20 to 90 seconds, a shop between them, runs under 30
minutes **[E]** ([store](https://store.steampowered.com/app/1942280/), read
2026-12-31).

**Vampire Survivors.** Gold from a run unlocks characters and lasting
power-ups; challenges unlock stages and weapons **[E]**
([Wikipedia](https://en.wikipedia.org/wiki/Vampire_Survivors), read
2026-12-31).

**Backpack Battles.** Buy items and arrange them in a backpack **[E]**
([store](https://store.steampowered.com/app/2427700/), read 2026-12-31). For
us: where a thing goes can be the decision, which our mounting already allows.
**[H]**

### What they have in common [H]

- A decision every minute or two that changes the next one (shop, level-up,
  route, what to take).
- A risk the player chooses to take, such as staying longer for more.
- Something new to see in the next run, more than a bigger number.
- Destruction holds attention when an objective asks for it and rewards it.

The already designed chain bounty, banked only by stopping to collect, is a
chosen risk of this kind. It is a strength to keep.

## Five proposals

The order is my judgment **[H]**. Costs are guesses in the studio's sizes; the
producer sizes.

### 1. Salvage is a choice

- **Problem.** The floor offers the same tank parts, and taking or mounting
  them asks no question.
- **Evidence.** My run **[E]**. Brotato puts a shop between short waves; Risk
  of Rain 2 designs items around choice; TerraTech Legion is criticised for a
  pool that unlocks dilute **[E]**.
- **Mechanic.** A flatbed holds only a few modules out of each fight. Each
  enemy type carries one thing the others do not (a ram plate, a saw, a rocket
  rack). The workshop shows what the next wave carries.
- **Example.** Two slots, three things on the floor: a track to replace a lost
  wheel, a turret, a saw arm. The next enemy rams. The player leaves the
  turret and takes the saw.
- **What is ours.** Taking enemy blocks is TerraTech's ground. Ours joins a
  carry limit to "how you killed it decides what survived".
- **Compatibility.** Keeps the decided salvage rules. The carry limit is new and
  needs the owner. New enemies need art and design; the faction boards can
  steer them.
- **Cost.** L with new enemy types; M for the limit alone.
- **Risks.** A limit feels like punishment; a small pool repeats, a large one
  dilutes.
- **Smallest prototype.** A limit of two, and two variants of the existing tank
  that differ in one visible module.
- **Validation.** Over five runs, the final machines differ, and the owner can
  name a module they were sorry to leave.

### 2. The player picks the next fight

- **Problem.** A run is one district and a fixed order of waves.
- **Evidence.** Nimbatus and Legion are criticised for samey missions or thin
  content; Rogue Shift has a route map and still tires with two event types
  **[E]**.
- **Mechanic.** After a fight, two contract cards, each with a faction, a place,
  an objective and a visible reward. Objectives differ: fell a structure, steal
  a load, hold out.
- **Example.** "Fuel depot, outsiders: blow the tanks, win explosive rounds"
  against "Radio mast, fortress: fell the mast before the reply, win a turret".
  The machine is short of a turret and takes the mast.
- **What is ours.** The reward is a thing on the map that you can bring down.
- **Compatibility.** A card screen over hand-built arenas is not the isometric
  overworld, which is out of scope. The genre is still the owner's call, and
  "waves" in the spec would become one objective among others.
- **Cost.** L.
- **Risks.** Arenas cost more than cards; two look-alike contracts are worse
  than none.
- **Smallest prototype.** Two cards on the same district: clear the waves, or
  fell the workshop, each with its reward.
- **Validation.** Over five runs both cards get picked, and the player can say
  why.

### 3. Something stays after the run

- **Problem.** The end screen offers only "Play again".
- **Evidence.** Vampire Survivors carries unlocks between runs; a Rogue Shift
  review faults nothing gained for a full run; Legion's stat boosts are called
  bland **[E]**.
- **Mechanic.** A module brought home for the first time joins a yard. Before a
  run the player sets up the starting machine with what the yard holds (the
  owner's answer), within a load limit **[H]**. No stat boosts. The end screen
  shows what was unlocked, the score and the longest chain against the best so
  far.
- **Example.** "New in the yard: saw arm. Longest chain 14, best 17." The next
  run, the player trades a cannon for the saw before driving out. Today a run
  starts from a fixed design, the vehicle or the tank.
- **What is ours.** The yard fills with what you physically saved from a wreck.
- **Compatibility.** The owner says progression between runs is part of the
  game and unlocks blocks for the starting machine; the spec still puts
  progression out of scope and needs updating. Uses the decided score. How a
  block is unlocked (brought home once, here) is my proposal, not decided.
- **Cost.** M, after the score exists.
- **Risks.** Without a load limit, every unlock makes the start stronger;
  unlocks dilute the pool; a record means little before chains are in.
- **Smallest prototype.** A local file of discovered modules and the best run
  time, shown on the end screen, and one swap allowed before a run.
- **Validation.** In five sessions, note whether the player starts another run
  unasked. This is a small sign, not retention.

### 4. Bringing something down is a second way to win

- **Problem.** The hook is that the arena is a weapon. In the build, shooting
  the enemy is enough, and a building is hard to fell by hand.
- **Evidence.** My run and the playtests above **[E]**; Teardown needed an
  objective for its destruction, Brigador pays for it **[E]**.
- **Mechanic.** Each building shows a few supports, painted apart, that the
  starting weapon cuts quickly. Enemies take firing positions under a floor,
  the catwalk or the tower. The guns still win; a well placed collapse is
  faster.
- **Example.** The leader parks under the water tower and starts its aim line.
  The player can shoot it out, or circle, cut the two marked legs on the far
  side and bring the tank down on it. What the fall tears off is salvage, not
  metal, as the design of "How a machine dies" has it.
- **What is ours.** Felling things on enemies is Red Faction's ground. Ours
  would be that how you kill decides what you may bolt on, which is already
  designed.
- **Compatibility.** Serves the README's pillar, the chains design's district
  setups and the owner's answer. The code order does not change. The machines'
  weapons, the explosive round among them, decide how easily a support is cut,
  so judge it once they are in.
- **Cost.** M.
- **Risks.** A bonus nobody bothers with; enemies that look stupid for standing
  there; frame time of collapses.
- **Smallest prototype.** One setup in today's district: the leader holds under
  the water tower, and two of its legs are marked and weak.
- **Validation.** The owner plays three runs without being told. It passes if
  they use the collapse in at least one and the guns still feel like a fair way
  to win.

### 5. Radical: the raid, where the fight is not the goal

- **Problem.** An arena shooter with block vehicles is a crowded place
  (README, "Originality and neighbors"), and our rarest system, a world of
  cubes that falls, is backdrop to it.
- **Evidence.** Teardown's plan-then-run structure **[E]**. Instruments of
  Destruction already demolishes with built vehicles, as a physics game
  ([Wikipedia](https://en.wikipedia.org/wiki/Instruments_of_Destruction),
  edited 2026-10-22) **[E]**.
- **Mechanic.** Each arena is a raid. First a quiet phase: drive round, read
  what holds what, choose where to spend limited ammunition. The first charge
  raises the alarm. Then the faction arrives while you stop to collect rubble
  and modules, and you leave when you dare. The score is what you drive out.
- **Example.** Two column cuts drop the depot roof on the fuel tanks. The chain
  banks only if you stop in the rubble. The second patrol is eight seconds
  away: stay for the turret, or go.
- **What is ours.** Demolition with a machine made of what you salvaged, under
  pursuit.
- **Compatibility.** **Questions the concept.** It changes the core loop and the
  role of combat, and the owner accepted M1 as fun for breaking enemies and
  rebuilding (2026-12-26). It also goes further than the owner's answer, where
  a collapse is a bonus that can win. It keeps the rebuild, the chains, the
  bounty and stopping to collect. It is here as the radical option the issue
  asks for.
- **Cost.** L, several issues, and it leans on chains and materials.
- **Risks.** A puzzle that is solved once; a quiet phase that bores; the fight
  the owner liked gets weaker.
- **Smallest prototype.** No code. The owner plays today's build with
  `-- --hold-fire` and tries to fell the workshop as fast as they can, then
  again another way. It tests only whether demolition alone is enjoyable, and
  chains are not in yet. The owner put this session off on 2026-12-31.
- **Validation.** It goes on if the owner asks for a third try to beat their
  time. It stops if the first is a chore.

## Limits

- I played one bot run. Feel, sound and how long it stays fun need a person.
- Several sources are short reviews or user reviews, read on the day; some
  print no year, as noted.
- Only English sources. No paid service or source was used.
- Sales are known to me only for Pacific Drive.
