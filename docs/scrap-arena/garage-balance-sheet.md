# Scrap Arena: garage and progression balance sheet

Issue #439, 2027-01-01, by iris (balance and systems designer).

**Status: a proposal, on paper.** Nothing here is a rule until the owner says so,
nothing is built, and no engine was run. Every number is a parameter of an
invented video game.

Each number is marked **data** (read from the game's files at `2c25bd7`),
**decided** (the owner, `projects/scrap-arena/direction.md`), **worked out**
(arithmetic on data) or **proposal**.

## In short

1. **An extra weapon slot is not a choice yet.** A second turret gun adds 720
   toughness and doubles the fire for 7.5 weight, so every build would take it.
   The proposal is to make it cost speed (section 6).
2. **Two parts on the joint are one choice too many.** The vehicle's own turret
   is tougher than a tank's ring and costs no speed worth noting.
3. **The heavy cannon builds stay worth taking mostly for the blast.** On fire
   and reach the turret gun is ahead.
4. **With slots, the tank's parts are all unlocked after three to five tanks.**

## 1. What the owner has decided

| Topic | Rule |
|---|---|
| Places | every part has a fixed place; the base also has slots for extra weapons. How many and where is open |
| When | the machine changes only between fights; one press mounts; Undo covers the whole visit |
| Comparing | any two parts can be compared, mounted or not |
| Tank turret on the vehicle | scrap; it stays unlocked for the tank |
| A destroyed starting part | can be bought back with scrap. The price is open |
| A battered part, and the frame | come back whole, free |
| Unlocks | one type picked for each core kill; parts taken off before the core all unlock; a lost run keeps them |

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
part. "Buy back" is a proposal.

| Part | Place | Weight | Toughness | Fire, reach | Worth | Buy back | Benefit | Risk |
|---|---|---|---|---|---|---|---|---|
| Turret gun | vehicle, gun | 7.5 | 720 | 50, 120° | 6 | 12 | steady fire, wide arc | no blast |
| Heavy cannon | gun | 120 | 720 | 30, 16° + blast | 6 | 12 | 45 a shot, hurts what stands beside | slower vehicle, narrow arc |
| Vehicle turret | vehicle, joint | 24 | 180 | turns the gun | 8 | 12 | tougher | none worth noting |
| Turret ring | tank, joint | 18 | 135 | turns what it carries | 6 | 12 | lighter | breaking it drops all it carries |
| Tank turret | tank | 82.5 | 495 | carries the cannon | 33 | 33 | thick | scrap on the vehicle |
| Ram | front | 21 | 105 | hits what is driven into | 6 | 12 | less damage to oneself when ramming | less toughness |
| Glacis | front | 28 | 140 | none | 8 | 12 | tougher, shields neighbours | no ram |
| Wheel, each | vehicle | 4.4 | 150 | capacity 90 | 3 | 12 (data) | fast | fragile beside a track |
| Track, each | tank | 42 | 1440 | capacity 300 | 24 | 24 | very tough, turns on the spot | half the top speed of wheels |

**Buy back (proposal): the larger of 12 and the part's worth.** It keeps the
wheel's 12, and no part can be bought and scrapped for a gain.

## 4. What each choice gives and risks

| Choice | Benefit | Risk |
|---|---|---|
| Break the neck before the core | turret and cannon at once; the first time, three unlocks instead of one | longer under fire; 63 scrap instead of 84 from that tank |
| Go for the core | quick; 84 scrap and one unlock | no part to use |
| Scrap a part | scrap now | the part is gone; Undo only until leaving |
| Level a part up | toughness, and function where it has one | on wheels or tracks the extra capacity does nothing while the machine is under it |
| Take the extra weapon | more fire and toughness | speed, if the proposal of section 6 is taken |
| Mount the heavy cannon | the blast | fire, reach and, on the vehicle, speed |

The scrap from one tank (84 at the core, 63 or 102 by the neck) is from
`salvage-rule-design.md`, and is an upper bound.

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

### The price of an extra weapon (proposal, a new rule)

**A weapon in an extra slot weighs a quarter of the machine's level 1 capacity
on top of its own weight:** 90 on the vehicle, 150 on the tank. It uses the weight rule the
game already has. With a second turret gun the vehicle goes from 14 to 12.1 and
the tank from 7 to 6.4. Level 2 wheels or tracks win the speed back, for 96
scrap on the vehicle's four and 48 on the tank's two, so that upgrade finally
buys something.

The same number on both machines would not work: the tank has 105.5 of capacity
to spare and would not feel it.

### Vehicle

Level 1, vehicle turret on the joint. No build here is at least as good as
another on everything (worked out over speed, toughness, fire, blast and ram).

| Build | Gun | Front | Extra | Weight | Speed | Toughness | Fire | Only it wins | Weak to |
|---|---|---|---|---|---|---|---|---|---|
| Courier | turret gun | ram | empty | 320 | 14.0 | 3045 | 50 | speed | a long exchange |
| Twin | turret gun | ram | turret gun | 417.5 | 12.1 | 3765 | 100 | fire | being outrun |
| Siege | heavy cannon | glacis | empty | 439.5 | 11.5 | 3080 | 30 | the blast | anything that moves fast and close |

**The Siege build holds mostly by its blast:** against the Twin it is slower,
less tough and has less fire; over the Courier it adds 35 toughness. The wider hole in brick (#337) is what can give
the blast its job.

### Tank

| Build | Gun | Front | Extra | Weight | Speed | Toughness | Fire | Only it wins |
|---|---|---|---|---|---|---|---|---|
| Fortress | heavy cannon | glacis | empty | 494.5 | 7.0 | 5280 | 30 | the blast |
| Double | heavy cannon | glacis | turret gun | 652 | 6.4 | 6000 | 80 | fire and toughness |

**A trap to watch (#368).** A turret gun in the tank's own gun slot gives 50 fire
and 120° for 112.5 less weight. If the starting configuration lets parts cross
between machines, only the blast is left to the tank's cannon.

## 7. What must always hold

To become checks when the slots are built:

1. No sequence of buying, mounting, scrapping and Undo ends with more scrap or
   more parts than it began with.
2. A part given free, to who cannot pay, scraps for nothing. `slots-plan.md`
   proposes the free part; without this rule it could be scrapped and offered
   again without end.
3. Undo gives back machine, stock and scrap together.

## 8. Playtest metrics

Observed by pip-playtester or the owner, with the runs listed one by one. The
thresholds are proposals, for a first handful of runs, not statistics.

| # | Metric | How it is seen | Passes when |
|---|---|---|---|
| M1 | Which extra weapon, if any, is mounted | the machine at each fight | empty and filled both happen |
| M2 | Which gun is kept after both were tried | the same | each is kept at least once, and the player can say why |
| M3 | Neck first or core | watched | both happen after the first tank |
| M4 | Scrap left unspent at the end of a run | read from the workshop | not more than one upgrade's worth, run after run |
| M5 | First upgrade bought | the workshop visit | by the second visit |
| M6 | Time in the garage | timed | under a minute after the first visit |
| M7 | Enemies killed until nothing is left to unlock | counted | not before the second run |
| M8 | Undo used, and what for | watched | no use to repair a press the player did not mean, twice |
| M9 | After a defeat, would change something in the build | asked | names a part and a reason |

Three more are kai's (#383), with kai's thresholds:

| # | Metric | How it is seen | Passes when |
|---|---|---|---|
| M10 | The player knows what the cannon cost | asked after the second fight | 4 of 5 name the lost speed and still keep it |
| M11 | The player knows where a picked part mounts | on paper, with and without the line "Mounts on" | fewer than 3 of 5 right without it, 4 with it |
| M12 | A second run starts differently | watched, once the starting choice is built | 3 of 5 start one unasked, with a changed start and a reason |

M10 asks whether the cost is understood and M2 whether the choice is real: five
players of five keeping the cannon would pass M10 and fail M2. M12 looks at one
sitting. It is not retention, and nothing here aims at making a player return.

## 9. Open choices for the owner

1. **Extra weapon slot:** A) it costs speed, as in section 6 (recommended); B) it
   is free, as the weights stand today.
2. **Buying back a destroyed part:** A) the larger of 12 and its worth
   (recommended); B) 12 for every part.
3. **Reinforcements (#378):** A) there from the start; B) opened after the five
   tank types (recommended).

The number and place of the extra slots, and the design of the starting choice
(#368), are nora-game-designer's. What limits the start is already choice 3 of
kai's page (#383): A) one place takes one unlocked part; B) any places, within a
weight limit. From the balance side A is the easier to check: on the vehicle it
is one of three parts.

## 10. What is not covered

Aim, movement and the blast on a miss are not in these numbers, and no one has
driven these builds. The duels of `balance-matrix.md` are at `229573b`, before
incapacitated modules stop (#289) and the salvage rule (#320) were built; their
recheck is #290.
