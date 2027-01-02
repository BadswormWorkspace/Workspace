# Scrap Arena: three proving-city encounters

Design for issue #218, level and encounter designer (rex), 2026-12-31.

Status: the owner approved the approach and the three encounters ("A approvo"),
then this written text ("ok"), in the designer's chat on 2026-12-31.

**This copy** was brought here on 2027-01-02 (#399) from #371, commit `c71cfa9a`.
Names of files and of the old engine's things are taken out, and the table of
scene files with them; the encounters, the rules and the numbers are as there.

**Since it was approved:**

- Head-on as the quickest way is accepted (below, "Anti-goals").
- The depot has **one** siege tank, not two: the owner's choice
  (`projects/scrap-arena/direction.md`, 2027-01-01). Keeping the west one is the
  designer's advice, not the owner's answer. Not built: the text below and the
  measures have two.
- The cel look is dropped (#404).
- The game moves to Unreal. The yards were built on the old build and are not
  merged; their layout as built is in
  [the sheet](proving-city-yards-sheet.md), their measures in
  [the record](proving-city-encounters-measures.md).

Each number is marked **data** (read from the game of that day), **first value** (the
designer's call, changed by tests and play) or **to measure** (the design
depends on it and nobody has measured it).

## Intent

The owner asked for three Proving City encounters that can be solved in
different ways, each with its route, an interesting choice, the part destruction
plays and how it is verified. The city is not in the game: it comes after the
chains, the ammunition and the speeds (`projects/scrap-arena/direction.md`,
"The code order"). So each encounter is built now as a small playable graybox
yard, from today's kit pieces and rules, to be placed on a lot of the city
later.

## Goals

- Each encounter has at least three ways to win that differ in where the player
  goes or what they destroy. A way is a route to victory in which the place
  gives a decisive advantage: a collapse need not kill, and the gun may finish
  the work.
- Each has one choice with a cost on both sides.
- Destruction does something different in each: a weapon that leaves an
  obstacle, a new line of fire, a one-time blow.
- Each is playable by itself and checked by an automatic test.

## Non-goals

- No city, no streets between the yards, no generator.
- No new game rule, no new kit piece, no new enemy, no change to shared code.
- No final look or sound.
- No waves beyond the one of each encounter, no score, no rewards placed by
  hand: the only reward today is the salvage of what is destroyed.

## Anti-goals

- A "way to win" that exists on paper and does not work in the game. One that
  fails its measure is changed or removed, and the change goes to the owner.
- Driving up and shooting head-on being the fastest way to win. The scripted
  runs compare; a yard where it is the fastest is re-tuned.
  **Dropped on 2027-01-01:** the owner accepted head-on as the quickest way, with
  no new rule (answer given in vera-creative-director's chat, as relayed). The
  measures that led there are in the evidence record, "The front rule".

## Approaches

- **A. Playable graybox now, three yards** with today's pieces and rules. It can
  be tried and tested. Distances are re-tuned when the speeds and the chains
  arrive. **Chosen by the owner.**
- **B. Paper only,** on the city's own situations (fuel depot, canal bridge, car
  park). Less rework, but nothing to try, and the issue's graybox stays open.

## What the encounters rest on

All data, from `concept/scrap-arena` at `ae52226`.

- **The siege tank** keeps
  22 m from the player, with 4 m of slack: farther than 26 m it comes closer,
  nearer than 18 m it backs away. It stands still while it warns (1.2 s) and
  fires. It shoots up to 45 m. After 2 s without a clear line it drives to the
  nearest place from which it has one. One enemy
  attacks at a time.
- **Its cannon** sits on a turret that turns all the way round at 90 degrees a
  second, and the aim stops following for the
  last 0.4 s of the warning. The hull does not have to turn to aim. A vehicle at
  14 m/s circles faster than the turret only within about 9 m (arithmetic), and
  the tank backs away inside 18 m when it has room.
- **The support rule:** a slab stands on three of its four
  corner pillars and falls on the two of one side.
- **A falling part** damages a robot by its mass and the speed of the point
  that strikes, at most 300 a strike. At rest it blocks
  robots and shots. The blow lands on the turret, above the core, so one
  collapse will probably not destroy a siege tank (to measure).
- **A disarmed tank** charges to ram (issue #168). One that
  cannot move either is defeated.
- **A part that lands hard breaks** (issue #163), all its
  glass included.
- **The explosive shell** of the cannons is decided and not built yet
  (`direction.md`). When it is, the measures are taken again.
- **Cutting times** with the vehicle gun, lower bounds from
  `docs/scrap-arena/cube-structures-plan-1b.md` (D11): concrete pillar 1.8 s,
  water-tower leg 3.0 s.
- **Sizes.** A siege tank is about 4 m wide, the vehicle about 3 m (first
  value, from the designs' cells; to measure).

## Common to the three yards

- Flat floor, concrete perimeter walls, the district's sky, light and cel look.
- North is -Z. The player starts in the south facing north, with the vehicle;
  key 2 gives the tank, as in the district.
- One wave per yard, no leader, no dummy. A wave with no leader ends with the
  "Wave 1 cleared" banner and no victory screen; restarting is enough for a
  graybox.
- Positions below are first values, in metres, `(x, z)` from the yard's centre.

## 1. The overpass

**Situation.** A street runs north, closed at the sides by containers. A slab on
four pillars crosses it. A siege tank comes down the street from the far side.

| Element | Place |
|---|---|
| Yard | 60 x 80 |
| Main street | x from -6 to 6 |
| Overpass | one `floor_slab` (10 x 10) on four `concrete_pillar`s, centred on (0, 0), top at 5 m |
| Street walls | container stacks along x = -7.5 and x = 7.5, with a gap at each end |
| Side lane | west of the street, from behind the player to 14 m north of the overpass |
| Player start | (0, 30) |
| Enemy | (0, -28) |

**Route.** Straight up the street, or round by the side lane.

**Ways to win.**

1. **Drop the deck.** Stand about 26 m south of the overpass: the tank stops
   where its range is met, under the deck, and stays while the player keeps 18
   to 26 m from it. Cut the two south pillars under its fire, then finish it.
2. **Flank** by the side lane: the containers hide the approach, and the player
   comes out close beside it, shooting the core from the side before the turret
   has come round.
3. **Duel among the pillars,** using them as cover, and shoot off the cannon.

**The choice.** Dropping the deck does much damage at once, but the fallen slab
closes the street, and the tank's salvage may be under it. Keeping the deck up
keeps the street and the salvage, and leaves the whole fight to the gun.

**Destruction's part.** It is the weapon, and what it leaves is a wall.

**To measure.** That the tank stops under the deck; what the slab destroys on a
siege tank and how much sooner the fight ends; what the player loses to its fire
while cutting; whether salvage under the slab can be reached.

## 2. The old-town square

**Situation.** A small square among brick houses, reached by a narrow alley. A
siege tank is in the square. The siege tank follows any player farther than
26 m, so the geometry keeps it in: no way out of the square is wide enough for
it. An opening in a wall is one panel (4 m) at most.

| Element | Place |
|---|---|
| Yard | 56 x 60 |
| Square | 18 x 18, centred on (0, -10) |
| Alley | 3.5 m wide, from the square south to (0, 16); the vehicle passes, a tank does not |
| West house | 10 x 10, one storey under a slab, against the square's west side; open to the south, a `window_wall` and a `brick_wall` facing the square |
| East lane | behind the square's east side, closed from it by a `brick_wall` run |
| Player start | (0, 24), behind a wall that hides the alley's mouth |
| Enemy | (0, -12) |

**Route.** The alley, the back way through the west house, or the east lane.

**Ways to win.**

1. **The alley.** Short and straight down the cannon's line: fight from its
   mouth, stepping out between volleys.
2. **The window.** Enter the west house from the back and shoot through the
   window, or open a hole, at the tank's side.
3. **The breach.** Go round the east lane, bring down part of the brick wall,
   and close in with the vehicle within 9 m, circling faster than the turret and
   moving once its aim is locked.

**The choice.** The alley costs nothing to open and is watched. A new opening
gives a side shot but takes time, the tank moves meanwhile, and a hole made to
shoot through also lets it shoot back.

**Destruction's part.** It makes new lines of fire and new ways in.

With key 2 the player's tank does not fit the alley either: it fights from the
alley's mouth or through the window.

**To measure.** That the vehicle passes the alley and the tank cannot; how long the gun takes to open a hole to shoot through; whether a
breach lets the vehicle through or the rubble blocks it. If it blocks, the third
way becomes a shot through the breach, and the owner is told.

## 3. The depot tower

**Situation.** A depot yard with container stacks and, in the middle, a water
tower. Two siege tanks come in from the north.

| Element | Place |
|---|---|
| Yard | 60 x 60 |
| Water tower | legs, tank and roof as in the district, centred on (0, 0) |
| Cover | container stacks at (-12, 10), (12, 10), (-18, -6), (18, -6) |
| Player start | (0, 26) |
| Enemies | (-12, -24) and (12, -24) |

**Route.** Free movement round the tower; the containers give four places to
break the tanks' line.

**Ways to win.**

1. **Bring the tower down** on one tank, by cutting two legs of one side as it
   passes near them.
2. **One at a time,** from behind the containers, shooting at the core.
3. **Disarm** a tank by shooting off its cannon: it then charges to ram, and
   can be drawn under the tower or shot in the core as it comes. The cannon
   takes about 14 s of hits from the vehicle gun (arithmetic, lower bound).

**The choice.** The tower falls once. Use it on the first tank that comes near,
or hold it until both are close, while the legs you have already cut into make
it easier for their shots to bring it down.

**Destruction's part.** It is one heavy blow, and the player decides when.

**To measure.** Which way the tower falls with two legs of one side cut; what
its tank destroys on a siege tank; whether an enemy shot can finish a leg.

## How each is verified

1. **Automatic test.** Each yard loads, its structures stand on their own, the
   enemies appear with room, and each way's key step works: the structure falls
   when its supports are cut and strikes a tank staged there; the side route is
   open to a robot of the enemy's size.
2. **Scripted runs,** one per way, pressing the game's own actions, as the play
   test of #142 did, recording whether it wins and how long it takes, beside a
   run that drives up and shoots head-on.
3. **Captures from the game** of each yard and of each destruction, judged by
   eye.
4. **A person's play,** by pip-playtester and then the owner: whether the ways
   are found without being told and whether the choice is felt.

## Handoff and prerequisites

- **Code.** Each yard is a level of its own, so no shared code changes. A
  victory screen for a wave with no leader, or a key or flag to open a yard, is
  an issue for ilan-gameplay-programmer.
- **Later.** With the speeds, distances grow with the vehicle. With the chains,
  the depot gains explosive props. A slab that lands hard breaks, which may
  change what the overpass leaves on the street (to measure).
- **In the city.** The overpass is one of its bridges, the square belongs to the
  old town, the depot tower to the industrial zone.

## Built

The three yards were built as playable levels, each with its own test, on the
branch of #371, which is not merged.

Changed from the first values above:

- **Square.** The yard is 56 x 76 and the player starts at (0, 30), with the
  screen before the alley at z 21: from the designed start a vehicle had no
  room to turn.
- **Square.** Solid jambs on the square's side of the two breakable walls make
  each panel's opening 3.75 m: with plain kit pillars, two neighbouring panels
  gone let the tank out. The tank can appear towards the square's corners, so
  that a vehicle to one side does not block the second wave.
- **Depot.** The water tank comes down nearly where it stood, so the blow is for
  a tank under the tower, not beside it.

The measures, the ways that did not hold in the scripted runs and what they ask
of the owner are in [the record](proving-city-encounters-measures.md). The
encounters above are left as approved; two of the depot's ways did not hold with
two tanks, and the owner's answer was one tank (above).

## Left to the builder

Exact places within each yard, the number of containers in a stack, the files'
names, and how the scripted runs steer.
