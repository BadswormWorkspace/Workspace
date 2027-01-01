# Proving City yards: engine-independent sheet

Issue #218, level and encounter designer (rex), 2027-01-01. A document only: no
game was run to write it, and no scene or test changed.

It is what has to be carried when the three yards are rebuilt in another engine
(`projects/scrap-arena/direction.md`, "the game moves to Unreal"): their layout,
the ways to win they are meant to offer, what each way needs from the game, and
what is and is not verified. It approves nothing and starts no build.

The rules and numbers of the game (robots, weapons, damage, falling parts,
movement, the enemy's behaviour) are in [the baseline](baseline-rules.md) and are
not repeated here.

## Sources

The yards are **not on `concept/scrap-arena`**: they are on the branch of pull
requests #264 and #371, both `qa: approved` and not merged. This sheet reads them
at commit `c71cfa9a`.

- [Design, with the owner's approval][design]: why each yard is the way it is.
- [Record of the measures][record]: every run, probe and correction.
- [Yards' code][yards] and tests (`game/tests/test_yard_*.gd` at the same commit).

[design]: https://github.com/BadswormWorkspace/Workspace/blob/c71cfa9ae70b93b7a3717f5c95d00257321697d6/docs/scrap-arena/proving-city-encounters-design.md
[record]: https://github.com/BadswormWorkspace/Workspace/blob/c71cfa9ae70b93b7a3717f5c95d00257321697d6/projects/scrap-arena/evidence/encounters-218.md
[yards]: https://github.com/BadswormWorkspace/Workspace/tree/c71cfa9ae70b93b7a3717f5c95d00257321697d6/projects/scrap-arena/game/scripts/levels/yards

## What must survive the move

Approved by the owner on 2026-12-31 (the approach and the written design) and
2027-01-01:

- Three yards, each with at least three ways to win that differ in where the
  player goes or what they destroy.
- One choice with a cost on both sides in each.
- Destruction does something different in each: it leaves an obstacle
  (overpass), makes lines of fire and ways in (square), is a single heavy blow
  (depot).
- No new rule, piece or enemy for a yard.
- Shooting head-on may be the quickest way; the other ways must still work.
- The depot has **one** siege tank, the west one. Decided, not built: the yard at
  `c71cfa9a` has two.

## How to read the layout

- Metres. The origin is the middle of the yard, on the floor. `x` grows to the
  east, `z` to the **south**. A place is `(x, z)`; a range is `a..b`. Convert axes
  and units when importing.
- Each yard is a flat floor inside a wall 4 m high and 1 m thick that nothing
  breaks. "Solid" below means the same. "Breakable" is a piece of the kit, which
  takes damage cube by cube and falls by the support rule.
- The player starts facing north with the vehicle, and can take the tank instead.
- One wave, no leader. Destroying the enemies ends it; there is no victory screen.

| Kit piece used | Size, x by height by z | Density | Made of |
|---|---|---|---|
| concrete pillar | 1 x 4.5 x 1 | 8 | concrete |
| floor slab | 10 x 0.5 x 10 | 8 | concrete |
| brick wall, window wall | 4 x 4.5 x 0.5 | 8 | brick; the window is 2 m wide, glass, from 2 to 3.5 m up |
| container | 2.5 x 2.5 x 12 | 3 | sheet metal |
| water tower leg | 1 x 12 x 1 | 6 | steel and concrete |
| water tower tank | 7 x 5 x 7 | 2 | sheet metal |
| water tower roof | 7 x 2 x 7 | 1.5 | sheet metal |

Which cube is where inside a piece is in the kit's models
(`game/data/models/kit/<id>_cubes.glb`); health and how pieces stand and fall are
in the baseline.

| Robot, whole | Width x height x length |
|---|---|
| vehicle | 3.0 x 3.5 x 6.5 |
| siege tank, and the player's tank | 4.0 x 3.0 x 7.5 |

The siege tank's core is from 0.5 to 1.5 m up, and shots at it are aimed at
0.75 m (`get_core_global` in `game/scripts/robots/robot_body.gd`); the vehicle's
gun is at 3.25 m. The vehicle shoots over the front and into the core, which is
why head-on is quick. A rebuild that changes either height changes every yard's
balance.

## 1. The overpass

A street runs north between stacked containers; a slab on four pillars crosses
it. A side lane goes round to the west.

| Element | Layout |
|---|---|
| Yard | 60 wide (`x` -30..30), 80 deep (`z` -40..40) |
| Deck | one floor slab centred on (0, 0), top 5 m up; breakable |
| Pillars | four, at `x` ±4.5, `z` ±4.5; breakable |
| Street walls | both sides: `x` from 6.5 to 9 away from the middle, three container lengths from `z` -14 to 22, two high (5 m) |
| Side lane | west of the street; the way (0, 30), (-14, 26), (-14, -18), (-6, -18) is open to the vehicle |
| Player | (0, 30) |
| Enemy | one siege tank, (0, -28) |

| Way | What the player does | Needs from the game |
|---|---|---|
| Drop the deck | waits about 26 m south while the tank stops under the deck, cuts the two south pillars | the tank stops where its range is met; a slab falls on two pillars; a falling part damages a robot |
| Flank | goes round by the west lane and comes out beside the tank | the containers hide the lane; the turret takes time to come round (90° a second) |
| Duel | fights from among the pillars and shoots off the cannon | damage by module; a tank with no weapon rams |

**Choice:** dropping the deck hits hard but closes the street and may bury the
salvage; keeping it leaves the whole fight to the gun.

## 2. The old-town square

An 18 x 18 square the tank cannot leave, reached by a narrow alley, a house's
window or a breach.

| Element | Layout (solid walls are 4.5 high) |
|---|---|
| Yard | 56 wide (`x` -28..28), 76 deep (`z` -38..38) |
| Square | `x` -9..9, `z` -19..-1 |
| North side | solid, `x` -10..10, `z` -19.5..-19 |
| South side | solid, `z` -1..-0.5, `x` -10..-2.25 and 2.25..10 |
| Alley | 3.5 wide, `x` -1.75..1.75, from `z` -1 to 12; its walls are solid, 0.5 thick |
| Screen before the alley | solid, `x` -5..5, `z` 20.75..21.25 |
| West side | solid, `x` -10..-9, `z` -19..-15 and -5..-1; between them the west house |
| East side | solid, `x` 9..10, `z` -19..-15.5 and -4.5..-1; between them the east run |
| West house | 10 x 10 from (-19, -15) to (-9, -5): four breakable pillars, a floor slab roof at 5 m, brick walls on the north and west, open to the south; to the square, a window wall (centred `z` -12) and a brick wall (`z` -8), at `x` -9.5 |
| East run | at `x` 9.5: breakable pillars at `z` -15, -10, -5 and a brick wall in each gap (`z` -12.5 and -7.5) |
| Jambs | solid, 0.5 into the square against both breakable sides, so that each panel opens 3.75 m: east `x` 8.5..9, `z` -15.5..-14.375, -10.625..-9.375, -5.625..-4.5; west `x` -9..-8.5, `z` -15..-13.875, -10.125..-9.875, -6.125..-5 |
| Player | (0, 30) |
| Enemy | one siege tank, at whichever has room of (-3.5, -14), (3.5, -6), (3.5, -14), (-3.5, -6); a vehicle across the very middle of the square leaves room at none |

| Way | What the player does | Needs from the game |
|---|---|---|
| The alley | comes out at its mouth, shoots, backs in while the tank warns | the warning before a shot; vehicle narrower than the alley, tank wider |
| The window | enters the house from the south and shoots through the window | glass breaks at one hit; a level shot from the vehicle reaches through the window |
| An opening | opens the house's brick wall and shoots through | brick damaged cube by cube; the shot passes where cubes are gone |
| The breach | goes round east, opens a panel of the east run, shoots through or drives in | the same; a vehicle gets through a hole wide and high enough (3.6 by 4.1 m did in every try), or, at 4 m/s or more, knocks over a panel cut along its foot |

**Choice:** the alley needs nothing opened and is watched; a new opening gives a
side shot but takes time, and lets the tank shoot back.

**A constraint to keep:** nothing the player can bring down may let the tank out.

## 3. The depot tower

A water tower in the middle of an open yard, four container stacks for cover.

| Element | Layout |
|---|---|
| Yard | 60 x 60 (`x` and `z` -30..30) |
| Tower | four breakable legs at (±3, ±3), 12 high; tank on them from 12 to 17 up, roof from 17 to 19 |
| Cover, south of the tower | two stacks of two containers lying east-west, centred on (-12, 10.25) and (12, 10.25) |
| Cover, beside it | two stacks of two lying north-south, centred on (-18.25, -6) and (18.25, -6) |
| Player | (0, 26) |
| Enemies | siege tanks at (-12, -24) and (12, -24); by the decision above, only the first |

| Way | What the player does | Needs from the game |
|---|---|---|
| Bring the tower down | cuts the two legs of one side while a tank is under it | a structure falls to the cut side; a hard landing damages |
| From cover | breaks the tank's line behind a stack and shoots the core | an enemy with no line looks for a new place after 2 s |
| Disarm | shoots off the cannon and meets the charge | a tank with no weapon rams |

**Choice:** the tower falls once, so the player chooses when; a leg left cut into
is easier for enemy fire to bring down (a design intent, not measured).

The water tank comes down nearly where it stood, so the blow is for a tank
**under** the tower, not beside it.

## What is verified, in Godot

Nothing here is verified in Unreal.

### Geometry and destruction: the yard tests

Reusable as acceptance checks of a rebuild. They passed on the yards' branch with
the parent at `e73e8997`; they have not run on a later parent.

| Yard | Check |
|---|---|
| All | nothing falls in the first 3 s; the enemies appear; the tank starts clear of the walls; the vehicle has room to turn away at the start |
| Overpass | with the player at (0, 26) the tank stops under the deck; the two south pillars cut, the deck falls and strikes a tank at (0, 0); the west lane is open and hidden |
| Square | the vehicle gets into the square and the house; no 4 m body gets out, also with both breakable sides down; a shot from the house hits through the window; a panel broken whole lets the vehicle in; with the vehicle in the square the next wave still has room |
| Depot | the two east legs cut, the tower falls, the tank comes down to the cut side and strikes a siege tank at (2, 0); a stack breaks the enemy's line; the way from the start north past the tower is 4 m wide or more |

### The ways: scripted runs

Three seeds a way. The script aims exactly at the core, never dodges and drives
crudely. "Holds" means at least two wins of three, a rule of the record and not a
finding.

| Yard | Way | Wins of 3 | Seconds to win | Note |
|---|---|---|---|---|
| Overpass | head-on | 3 | 9.8 to 10.3 | |
| Overpass | drop the deck | 3 | 16 to 26 | holds, but the gun wins it: the slab takes 4 to 5 percent of a tank |
| Overpass | flank | 2 | 54 to 69 | |
| Overpass | duel | 3 | 19 to 22 | |
| Square | the alley | 3 | 31 to 47 | holds only with a correction of the script (steps back while the tank warns) |
| Square | window | 2 | 63 | holds only with a correction of the script (stays at the window) |
| Square | opening in the house | 2 | 74 to 75 | |
| Square | breach | 3 | 39 to 45 | won by shooting; driving through is measured apart, with no enemy |
| Depot | head-on | 3 | 19 to 22 | |
| Depot | bring the tower down | **0** | | does not hold with two tanks |
| Depot | from cover | 2 | 42 to 64 | |
| Depot | disarm | **1** | 49 | does not hold with two tanks |

With one tank in the depot, a probe in memory (seeds 1 to 3, reported on #218,
not in the record) won head-on, cover, disarm and the tower three times out of
three with the west tank. The yard has to be measured again once it is built so.

### Not verified

- **No person has played a yard.** Whether the ways are found, and the choice
  felt, is unknown.
- The tank as the player's machine: only that it starts clear of the walls.
- Salvage under the fallen deck; whether enemy fire can finish a tower leg.
- Frame time, on any machine.
- The look: the yards are gray shapes under the district's old cel style, which
  is dropped.

## For the rebuild

- Rebuild the layout and run the checks of "Geometry and destruction" first; they
  do not depend on balance.
- Take the measures of the ways again: wins and times depend on the engine's
  physics, driving and aiming, so the table above is a comparison and not a
  target.
- The baseline is read from an earlier commit than some changes of the parent
  (its header says which), and it lists rules that are approved and not built
  there, such as the tilting gun (#351) and one side's lost tracks dragging.
  Either would change these measures.
- The plan of the move, its order and its costs are not decided here.
