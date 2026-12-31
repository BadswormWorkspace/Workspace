# Scrap Arena: the first encounter and the pacing of a run

Proposal for issue #293, 2026-12-31, by rex (level and encounter designer). It
changes no code and no level. **Nothing was run for it**: no game and no build.

Marks used below: **data** is read from the game's files, **measured** cites a
record, **worked out** is arithmetic on data, **assumption** and **proposal**
are mine.

## Already decided

Not reopened here.

- A run is one siege tank, then two, then the leader with one (owner,
  `opening-waves-design.md`).
- The game teaches with one short line at the moment it is needed, and has no
  guided tutorial (owner, `first-ten-minutes-design.md`). So **the tutorial is
  the first wave**: its place, its distances and its cover.
- After a core kill the blocks still attached and working leave scrap. To use
  one at once it has to come off before (owner, `direction.md`).
- **One unlock for each core kill, picked by the player**: «Uno scelto per
  nucleo» (owner, `salvage-rule-design.md`, #255). Blocks taken off before all
  unlock.
- Both rules are **designed, not built**: today a core kill still leaves every
  module to take.

## The knot

Once that rule is built, a player who kills the first tank at its core reaches
the workshop with scrap and one unlock, and nothing to mount. They can still buy
upgrades, but the robot does not change shape. **The first enemy has to show
that a part can be taken off first.**

## What the first tank offers

Heights above the siege tank's floor (**worked out** from `data/robots/tank.tres`
and the module cells, 0.5 m each):

| Part of the siege tank | Height |
|---|---|
| Core | 0.5 to 1.5 m |
| Turret ring, the tank's neck | 1.5 to 2.0 m |
| Turret | 2.0 to 3.0 m |
| Cannon | 2.0 to 2.5 m |
| Where the tank looks for the player from (its middle) | 1.5 m |

The vehicle's gun sits about 3.25 m up.

Shots of the vehicle's gun from the front at 30 m, robot standing still
(**measured**, `balance-matrix.md`):

| Aim | Shots | What comes of it, under the decided rule |
|---|---|---|
| Neck | 14 | turret and cannon fall whole |
| Core | 29 | the tank is dead, its blocks are scrap |
| Cannon | 60 | the cannon is destroyed |

The neck is already the better shot. The player does not know it is there, and
two things pull the eye elsewhere: the cannon, which is the worst target, and the
mark on the core. The planned line "The ring is the core. Shoot a part off first
to take it." also calls the core mark a ring, while the neck is the *turret
ring*: a wording to settle with lena.

## Why a wall cannot force the shot

The obvious place is a low wall that hides the core and leaves the neck in view.
It does not work today. The tank looks for the player from its middle, at the
height of the core's top (`_clear_line`, **data**). A wall near the tank that
hides the whole core from the vehicle's gun therefore also hides the player from
the tank, which then never fires (**worked out**). Wave 1 is where the warning
line is learnt, so a silent tank loses the lesson. Putting the tank on a raised
floor does not help: its eyes rise with its core.

## Proposal B, first: show the neck before the fight

A knocked-out siege tank in the district, its turret off and lying beside it,
next to the way the player drives from the start.

- **What the player sees:** a turret comes off, and where it came from, before
  meeting a live one. Then wave 1 as it is today, with the planned lines.
- **Place:** ahead of the player's start at (0, 30), beside the drive towards
  the first tank. The exact spot is fixed in a graybox, clear of the places
  where enemies appear and of both robots' way.
- **It is scenery:** nothing to collect, no rule, no shared code. It costs a
  change to the district and a burnt look from the artist.
- **Verified by:** a person who has not seen the game, against lena's criterion
  U10 ("After the first enemy, can say how to take a part to use at once"), and
  by whether they shoot at the neck unprompted.
- **Limits:** it shows that turrets come off, not how to aim there. A prop that
  does not break may feel wrong in a world that does. A wreck must read as dead
  (#146 was about that).

## Proposal A, only if B fails: the loading dock

The first tank stands on a floor 1.5 m above the street, behind a parapet 1.5 m
high.

```
   street                 parapet          dock floor (+1.5 m)
   vehicle gun 3.25 m ---------------------> neck at 3.0 to 3.5 m
                               |  ###  turret
   ____________________________|__[=====]________
```

- **Geometry (worked out):** the neck is level with the vehicle's gun at any
  distance; the parapet hides the core but for a thin strip at range, and lets
  it show to a player who drives up close.
- **The choice:** the neck is free from the street; the core costs a wall.
- **Destruction:** a disarmed tank cannot get down, so the player breaks the
  parapet and kills the core. Ending the wave at the disarm instead would be a
  rule change.
- **Size:** about 12 by 10.5 m, because a siege tank needs a clear box of nearly
  10 m to appear.
- **It needs**, before anything is built: the tank to look for the player from
  its cannon instead of its middle (from that height it sees over the parapet a
  vehicle down to about 15 m away, **worked out**); places for enemies that differ from wave to wave
  (today every wave uses the same list, **data**); and #255.
- **Unknown:** how a confined tank and a disarmed one behave, and whether the
  crosshair, seen from the camera above, promises shots the lower gun cannot
  make.

**Not proposed:** a low wall in the open yard (it blinds the tank, above); a
silent tank behind a wall as a firing range (it loses the warning); a practice
yard before wave 1 (a guided tutorial, which the owner did not choose).

## Pacing: one new thing per encounter

Waves are a test: the owner said on 2026-12-31, in vera-partner's chat, «al
momento e' test, non sappiamo se il gioco avrà anche le ondate». So this is a
sequence of encounters, however the game ends up joining them. Waves 1, 2 and
the final one are where today's build can try them, and wherever this document
says "wave 1" it means the first encounter.

| Encounter | The new thing | What the place does (proposal) | What we know, from today's waves |
|---|---|---|---|
| First | the warning, and the neck | the wreck; open ground, as the district's yard is today | a vehicle standing still lasts 41.8 s against one siege tank (**measured**, `opening-145.md`) |
| Second | two lines of fire | cover that lets the player face one tank at a time; needs its own places for enemies | of the eight sweeping-aim runs that got past one tank, one cleared the two that followed (**measured**, `opening-145.md`) |
| Closing | bringing something down, as a bonus | the strongest enemy near a structure | see below |

**The closing encounter's choice (assumption).** A collapse can cost loot. In the
#218 depot yard, a tower brought down on a siege tank destroyed 290 to 1630 of
its 5280 cube health, and its cannon in three placements of five (**measured**,
the record on PR #264, not merged). A destroyed block unlocks nothing. So the
player would weigh a quicker end against the parts. Today's leader was not
measured.

The yards of #218 are candidates for later places once their open problems are
decided, not before.

## The limit no place can lift

**Unlocks run out.** A siege tank carries seven types that can be unlocked, and
the leader is the same design (`salvage-rule-design.md`). A player who takes a
tank apart unlocks more of them at once; one who kills at the core gets one
pick each time. Either way a few kills finish the list (**worked out**, there
and here). After that, no place offers anything new to unlock: pacing across
runs needs new enemies or new parts. kai's benchmark (`research/213-benchmark.md`)
proposes that each enemy type carry something the others do not.

The first prize is weak too: swapping the turret gun for the tank's cannon
lowers damage a second and narrows the arc (**data**,
`first-ten-minutes-design.md`), until the explosive shell (#243) changes what
the cannon does.

## Needs the owner

- Whether to add the wreck of proposal B to the district.
- Whether unlocks running out after a few kills is wanted, or new things to
  unlock go into the plan.
- Only if B fails: whether to change how the tank sees, and whether wave 1 may
  require breaking a wall to finish.

## Not checked

- Nothing was run or built; heights and lines of sight are arithmetic on the
  game's data.
- No person has tried either proposal.
- kai's three proposals on the first ten minutes and the progression were not
  read, so they may overlap with the pacing here.
