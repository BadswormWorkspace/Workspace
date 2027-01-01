# Scrap Arena: garage and progression balance sheet

Issue #439, 2027-01-01, by iris (balance and systems designer), with points from
nora-game-designer (comment on #430) and kai (#383).

**Status: a proposal, on paper, except what is marked decided.** Nothing is
built and no engine was run. Every number is a parameter of an invented video
game. On the evening of 2027-01-01 the owner approved nora's six garage values as
a base for play test, and no surcharge on the extra weapon for now. They are
starting values, not the final balance.

Each number is marked **data** (read from the game's files at `2c25bd7`),
**decided** (the owner: `projects/scrap-arena/direction.md`, and for that evening
pull request #446 and issue #439), **worked out** (arithmetic on data) or
**proposal**.

## In short

1. **A second turret gun cannot be had today,** so what an extra weapon place can
   take is a heavy cannon.
2. **On the vehicle that is a real choice:** 2.55 m/s of speed for 50 → 80 fire.
   **On the tank it is nearly free:** 0.17 m/s for 30 → 60. Decided: no
   surcharge for now, judged in play.
3. **On the vehicle, the cannon beside the turret gun beats the cannon on the
   turret** in every number; only the aiming differs.
4. **A tank that lost much cannot pay to buy it back** with what one tank leaves.
   A vehicle can.
5. **With slots, the tank's parts are all unlocked after three to five tanks.**
6. **The free part for who cannot pay needs a rule against abuse.** Letting
   scrap pay only for what is missing closes it (section 7, decided).

## 1. What the owner has decided

| Topic | Rule |
|---|---|
| Places | every part has a fixed place; one extra weapon place on each machine, empty at the start |
| Fit | a part fits by its category on any machine; one that cannot be used becomes scrap |
| When | the machine changes only between fights; one press mounts; Undo covers the visit, but not the unlock choice |
| Comparing | any two parts can be compared, mounted or not |
| Tank turret on the vehicle | scrap; it stays unlocked for the tank |
| A destroyed starting part | bought back for 12 scrap; 36 for the tank's turret or one of its tracks |
| Who cannot pay | gets the least to start again, free, with no endless gain: scrap pays only for what is missing |
| A battered part, and the frame | come back whole, free |
| A game closed during a fight | reopens at the start of that fight |
| Unlocks | one type picked for each core kill, permanent once chosen as the garage opens; parts taken off before the core all unlock; a lost run keeps them |
| Extra weapon | no surcharge beyond the game's normal rules for now; judged in play, then the balance is looked at again |

The slots are not built (`slots-plan.md`, #217), and new Godot features are
frozen (#399).

## 2. The abstract units

| Unit | What it is | Rule |
|---|---|---|
| Weight | the part's mass in the data | the machine's is the sum |
| Capacity | the thrust of wheels or tracks: vehicle 360, tank 600 | data |
| Speed | top speed × the smaller of 1 and capacity ÷ weight | worked out |
| Toughness | the part's health | data |
| Fire | damage a second, standing still | data |
| Reach | the arc the weapon covers | data |

A level adds a quarter of the toughness and a fifth of the function (damage,
thrust). Level 2 costs 24 scrap and level 3 costs 48 (data).

## 3. The parts

Speed: vehicle 14, tank 7. "Worth" is the scrap the workshop pays for a whole
part. "Buy back" is decided as a starting value.

| Part | Place | Weight | Toughness | Fire, reach | Worth | Buy back | Benefit | Risk |
|---|---|---|---|---|---|---|---|---|
| Turret gun | gun; only one exists | 7.5 | 720 | 50, 120° | 6 | 12 | steady fire, wide arc | no blast |
| Heavy cannon | gun, extra | 120 | 720 | 30, 16° + blast | 6 | 12 | 45 a shot, hurts what stands beside | slower vehicle, narrow arc |
| Vehicle turret | vehicle, joint | 24 | 180 | turns the gun | 8 | 12 | tougher | none worth noting |
| Turret ring | tank, joint | 18 | 135 | turns what it carries | 6 | 12 | lighter | breaking it drops all it carries |
| Tank turret | tank | 82.5 | 495 | carries the cannon | 33 | 36 | thick | scrap on the vehicle |
| Ram | front | 21 | 105 | hits what is driven into | 6 | 12 | less damage to oneself when ramming | less toughness |
| Glacis | front | 28 | 140 | none | 8 | 12 | tougher, shields neighbours | no ram |
| Wheel, each | vehicle | 4.4 | 150 | capacity 90 | 3 | 12 (data) | fast | fragile beside a track |
| Track, each | tank | 42 | 1440 | capacity 300 | 24 | 36 | very tough, turns on the spot | half the top speed of wheels |

Nora's rule is the next multiple of 12 above the worth, so buying to scrap always
loses. The interval that makes no profit starts at the worth: tank turret 33 to
36, track 24 to 36.

### Buying back against one tank's scrap

Nora's question. One siege tank killed at its core leaves 84. Worked out with her
prices, for destroyed parts only:

| | Vehicle | Tank |
|---|---|---|
| Everything but the frame | 84 | 144 |
| The least to move and fire | 24: a wheel and the gun | 48: a track and the cannon |
| Against 84 | pays everything | pays the least, not everything |

- With 84 in hand the tank is short when it lost both tracks and two of ring,
  cannon and glacis (96), both tracks and the turret (108), or a track, the
  turret and two of those three (96).
- After one upgrade (60 left), the vehicle is short from six parts lost.
- The least counts on the extra place: the free gun goes in its own place if
  that can still hold it, otherwise there (nora's rule, corrected).

**How often a player is short cannot be worked out.** It needs which parts a
fight destroys, which only runs or play can say (M13).

## 4. What each choice gives and risks

| Choice | Benefit | Risk |
|---|---|---|
| Break the neck before the core | turret and cannon at once; the first time, three unlocks instead of one; 96 scrap and the cannon for a vehicle | longer under fire; a tank that keeps both gets 63 scrap instead of 84 |
| Go for the core | quick; 84 scrap and one unlock | no part to use |
| Scrap a part | scrap now | the part is gone; Undo only until leaving |
| Level a part up | toughness, and function where it has one | on wheels or tracks the extra capacity does nothing while the machine is under it |
| Take the extra weapon | fire, blast and toughness | speed: 2.55 m/s on the vehicle, 0.17 on the tank |
| Cannon on the turret instead of the turret gun | the blast, aimed by the turret | fire, reach and, on the vehicle, speed |

The scrap from one tank (84 at the core, 63 or 102 by the neck) is from
`salvage-rule-design.md`, and is an upper bound. A vehicle cannot use the tank's
turret, which turns into its 33 of scrap: 63 + 33 = 96, and the cannon is kept.
**For a vehicle the neck is then better on every count but the time under fire**
(M3).

## 5. Unlock progression

The siege tank carries seven types. With slots, hull and engine deck have no
place on either machine and are not offered (`slots-plan.md`, not built), which
leaves five: turret, cannon, ring, glacis, track (worked out). Of these the
vehicle can mount three, cannon, ring and glacis; turret and tracks are for the
tank. Today unlocks are saved and change nothing, until the starting choice is
designed (#368; both points raised by kai, #383).

| Way of killing | First tank | All five after |
|---|---|---|
| Neck first once, then the core | turret, cannon, one pick | 3 tanks |
| Core only | one pick | 5 tanks |

That is short: it can end in the first run. **Proposal,** as a longer curve, with
nothing new to unlock by grinding:

| Step | Opens | State |
|---|---|---|
| 0 | the starting parts of the chosen machine | as today |
| 1 | the five tank types | decided |
| 2 | the designed frame reinforcements of #378, each a new slot | proposal |
| 3 | parts of other enemies, hunted from the wanted board (#306) | decided in part |

## 6. Example builds

**The extra places:** one on each machine, empty at the start (decided). Nora
proposes the vehicle's bonnet and the tank's hull beside the ring. A weapon there
has no joint, so the whole machine points it.

A second turret gun has no source: it is only on the starting vehicle (data,
`vehicle.tres`), and both enemies are tanks. A second cannon comes from each tank
whose neck is broken.

### Vehicle

Level 1, vehicle turret on the joint. Ram or glacis is a separate choice on any
of these.

| Build | On the turret | Extra | Front | Weight | Speed | Toughness | Fire | Only it wins |
|---|---|---|---|---|---|---|---|---|
| Courier | turret gun | empty | ram | 320 | 14.0 | 3045 | 50 | speed |
| Broadside | turret gun | cannon | ram | 440 | 11.45 | 3765 | 80 | fire, with the blast |
| Siege | cannon | empty | glacis | 439.5 | 11.47 | 3080 | 30 | a cannon the turret aims |
| Two cannons | cannon | cannon | ram | 552.5 | 9.1 | 3765 | 60 | two blasts |

**Courier against Broadside is a real choice.** Siege holds almost only by its
aiming: Broadside is as fast, tougher and fires more. The wider hole in brick
(#337) is what can give the cannon on the turret its job.

### Tank

| Build | On the turret | Extra | Weight | Speed | Toughness | Fire | Only it wins |
|---|---|---|---|---|---|---|---|
| Fortress | cannon | empty | 494.5 | 7.0 | 5280 | 30 | 0.17 m/s |
| Two cannons | cannon | cannon | 614.5 | 6.83 | 6000 | 60 | fire, two blasts, toughness |

**Here the numbers leave no choice.** What holds the second cannon back is aim:
it fires only where the hull points, in 16°. Only play can say if that is enough.

### No surcharge for now

Decided: the extra weapon costs its own weight and nothing more. It is judged in
play (M1, M2) and the balance is looked at again.

One candidate for that review, not in force (proposal): the weapon weighs a
quarter of the machine's level 1 capacity on top, 90 on the vehicle and 150 on
the tank. Broadside would go at 9.5 m/s and the two-cannon tank at 5.5 (6.6 with
level 2 tracks). Both choices would be real, but the vehicle would lose a third
of its speed. It is worth looking at if every tank mounts the second cannon, or
if a second turret gun becomes obtainable (#368, other enemies): that gun would
cost almost nothing, 327.5 weight, 14 m/s, 100 fire.

**A trap to watch (#368).** A turret gun in the tank's own gun slot gives 50 fire
and 120° for 112.5 less weight. If the starting configuration lets parts cross
between machines, only the blast is left to the tank's cannon.

## 7. What must always hold

To become checks when the slots are built (nora's acceptance criteria, on #430,
cover them):

1. No sequence of buying, mounting, scrapping, upgrading and Undo ends with more
   in scrap, parts and levels together than it began with, beyond the part given
   free to who cannot pay.
2. The free part cannot be turned into value (below).
3. Undo gives back machine, stock and scrap together.
4. After any losses, with no scrap and nothing held, the machine leaves able to
   move and fire.

### The free part: two abuses, and the rule that closes them

- **A loop.** A tank with no track and no scrap gets a track free, scraps it (24)
  and upgrades a part (24). It is back where it was, until every part is at the
  top.
- **Spending first** (nora). A tank with no track and 84 scrap puts 72 into
  upgrades, and then cannot pay and gets the track free.

**Nora's rule** (#430, decided as a starting value): while the machine cannot move or has no gun,
mounted or held, scrap pays only for that, with no upgrade and no other
buy-back. The garage need not remember which part was free.

Every sequence within one visit was tried on a model of the tank's garage, from
816 start states (`projects/scrap-arena/evidence/439/`). The table counts the
start states where each thing can happen.

| | Loop | Spending first | Stuck until a part is moved by hand |
|---|---|---|---|
| Without the rule | 713 | 169 | 0 |
| With it | 0 | 0 | 0 |

A second rule, that the last wheel, track or gun cannot be scrapped, was tried
and dropped: it closed nothing more and could leave a machine stuck.

A free part can still be taken, scrapped and taken again. The garage takes the
scrap back, so nothing is gained: a check must count what is owned, not how often
the part was given.

**What the rule does not stop:** a player who spends all scrap before every fight is
given the free part, and one who saves pays for it. Spending first is never
worse. It is worth at most the least (48) a time; M4 and M13 show whether players
find it.

## 8. Playtest metrics

Observed by pip-playtester or the owner, with the runs listed one by one. The
thresholds are proposals, for a first handful of runs, not statistics.

| # | Metric | How it is seen | Passes when |
|---|---|---|---|
| M1 | Whether a second cannon is mounted in the extra place | the machine at each fight | empty and filled both happen, on each machine |
| M2 | Where the vehicle's cannon goes: extra place, turret, or left out | the same | no one answer is everyone's, and the player can say why |
| M3 | Neck first or core | watched | both happen after the first tank |
| M4 | Scrap left unspent at the end of a run | read from the workshop | not more than one upgrade's worth, run after run |
| M5 | First upgrade bought | the workshop visit | by the second visit |
| M6 | Time in the garage | timed | under a minute after the first visit |
| M7 | Enemies killed until nothing is left to unlock | counted | not before the second run |
| M8 | Undo used, and what for | watched | no use to repair a press the player did not mean, twice |
| M9 | After a defeat, would change something in the build | asked | names a part and a reason |
| M13 | A buy-back wanted and not affordable, and for which part | each visit | not more than one visit in five |

Three follow the signs of nora's `garage-rules-design.md` (section 7):

| # | Metric | How it is seen | Passes when |
|---|---|---|---|
| M14 | The free least is given | each visit | in fewer than half of the visits |
| M15 | A fight closed on purpose | watched | no player closes the game to escape a defeat |
| M16 | An unlock chosen by mistake | watched, and asked | no player asks to take one back |

Three more are kai's (#383), with kai's thresholds:

| # | Metric | How it is seen | Passes when |
|---|---|---|---|
| M10 | The player knows what the cannon cost where they put it | asked after the second fight | 4 of 5 name the speed lost beside the turret gun; in its place, the speed and the fire or arc lost |
| M11 | The player knows which types the vehicle can mount | on paper, the five types, with and without the line "Mounts on" | fewer than 3 of 5 right without it, 4 with it |
| M12 | A second run starts differently | watched, once the starting choice is built | 3 of 5 start one unasked, with a changed start and a reason |

M10 asks whether the cost is understood and M2 whether the choice is real. M12
looks at one sitting. It is not retention, and nothing here aims at making a
player return.

## 9. Still open

- **Reinforcements (#378):** A) there from the start; B) opened after the five
  tank types (recommended).
- **The starting configuration (#368)** is nora's to design, and has no proposal
  for its limit yet. Kai's page (#383) puts it as a choice: A) one place takes
  one unlocked part; B) any places, within a weight limit. From the balance side
  A is the easier to check: on the vehicle it is one of three parts.
- **The driver's cabin** is approved and in no stage of the move; this sheet
  gives it no numbers.

The garage rules are written out by nora-game-designer in
`garage-rules-design.md` (#445, pull request #449). This sheet holds the numbers behind them and the metrics to judge them by.

## 10. What is not covered

Aim, movement and the blast on a miss are not in these numbers, and no one has
driven these builds. Nora's extra places are checked on the grid only, and no
bonus between neighbouring guns is counted, as they do not touch there. The duels
of `balance-matrix.md` are at `229573b`, before incapacitated modules stop (#289)
and the salvage rule (#320) were built; their
recheck is #290. The garage search covers one visit of the tank, without turret,
ring or the price of the second upgrade.
