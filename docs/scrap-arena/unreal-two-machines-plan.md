# Scrap Arena in Unreal: both machines with their real shapes, the plan

**Nothing has been played yet.** Issue
[#495](https://github.com/BadswormWorkspace/Workspace/issues/495), by dante, 2027-01-02. It is the second half of step 2 of the
[first scene](https://github.com/BadswormWorkspace/Workspace/pull/487), after the
[heavy cannon](https://github.com/BadswormWorkspace/Workspace/pull/492). The owner has said yes to both
machines and to one opening ([#509](https://github.com/BadswormWorkspace/Workspace/issues/509)). Unreal is
opened only after quinn's review of the code and the producer's go. A video game only.

## In short

- **What:** the enemy's tank and the player's vehicle, with the heavy cannon mounted on it, drawn
  with their real shapes in place of plain boxes. They stand, the vehicle drives, both are hit, and
  the tank's turret is cut off.
- **How long:** one opening, 30 minutes at most. That is a limit, not an estimate.
- **It is right** when the four criteria below all hold.
- **Not in it:** the chosen colours, light, sound, effects, the HUD, the packaged game.

## The four criteria

Written before any code, and made exact after quinn's review. In the opening the code may be
corrected, these may not. Each is reported by itself as **holds**, **does not hold** or **not
concluded**. The try succeeds only if all four hold, for both machines.

**Words used below.** A *piece* is the real shape of one cube. Its *box* is the plain box the trial
draws for the same cube today; it stays there, unseen. The *middle* of a piece is the point its file is
drawn round, and the middle of a box is its centre. A piece is *on its box* when the two middles are
within 0.05 cm in the world, and the piece is turned as the box is, within 0.05 degrees, once the turn
measured at the import and the part's facing are taken off.

| | What | It holds when |
|---|---|---|
| 1 | **Every piece is in its place** | while the machines stand, the middle of each piece is within 0.05 cm of the place worked out from its name and its part's place and facing, without reading the boxes. Every point of it is where the source has it, so it is not mirrored. Its materials have the source's **names**; how they look is measured by no criterion |
| 2 | **A hit takes the same cubes** | every target named below loses at least one cube, in every run and at the same shell of its own; and after each shell the same cubes stand, in every part of both machines, with real shapes and with plain boxes. The pieces drawn are those of the cubes that stand |
| 3 | **The wheels turn and steer with their real shape** | at every moment noted, each piece of each wheel is on its box. The boxes of a wheel turn together about its axle, and that is the roll: since the moment before, each wheel has rolled by the **vehicle's** metres divided by its radius of 0.75 m, within 1 degree and leaving out whole turns; by the same metres, at least 90 degrees in all. The front two are turned at least 5 degrees to one side at one moment and to the other at another, and the back two never more than 0.05 |
| 4 | **What comes off keeps its shape** | the piece of the tank that holds the turret is drawn with the real shapes of all the cubes it has, and no others: each is on its box, and the boxes are those that move with the loose body. Noted in the frame it comes off, every half second after, and at rest. Between the first and the last it has moved at least 1 m. Single cubes that break off: the same, in the frame after |

**The vehicle's metres, in criterion 3,** are those the trial counts for the whole vehicle along its own
heading, backwards taken off, at the frame that is drawn. They are not a wheel's own way: the trial turns
all four wheels by the same metres, also in a bend, and draws no slip. So a wheel that slides on the
ground is no reason to fail or to be not concluded; a wheel drawn more than 1 degree away from those
metres does not hold.

**One exception, known now:** the core has no model, and stays plain boxes. It sits inside both
machines. Any other part seen as boxes means that criterion 1 does not hold.

**When criterion 2 is not concluded.** The scene is played with boxes, with real shapes, and with boxes
again. If the two runs with boxes do not agree with each other, the difference is not the shapes': not
concluded, with the first shell where they part. The same if in any run a shell meets something else
than the machine it is fired at, such as a loose piece.

Added on 2027-01-02, after the code and before any run, for what the lines above leave open. The same if
one of the three runs left nothing to read, because it was not started or broke off, or if no shell was
fired in any of them. A run that ended by itself before a target lost a cube is not such a case: the
criterion asks every target to lose one, so it does not hold.

**When the other three are not concluded:** the moment to be noted never came, because the scene did
not get that far or the wheels did not roll or steer as much as asked. Made exact on the same day, for
criterion 4: also if no single cube that broke off was noted, if the turret never came off or never came
to rest, or if one of its half seconds is missing. A turret at rest less than 1 m from where it came off
does not hold. In all four, something seen wrong comes first: it does not hold, also when a moment is
missing. Only in criterion 2 is it asked first whether the runs can be compared.

**Not compared between the runs:** where the vehicle drives to and how the turret falls. Loose
bodies need not repeat from one run to the next: a falling building did not
([#490](https://github.com/BadswormWorkspace/Workspace/pull/490)). Shells are aimed at a cube and not
at a place, so that criterion 2 does not depend on it.

## What is played

**The vehicle drives by the game's formula, not by forces.** By forces a spring under each wheel moves
it a little, also at rest, and criterion 1 wants the place the rules give. So springs and suspension are
**not tried** with the real shapes, and a good result says nothing about them. The player drives by
forces: that has to be looked at later, in the playable scene.

The same scene three times: with plain boxes, with the real shapes, with plain boxes again.

| | What happens | Noted |
|---|---|---|
| 1 | Both machines stand, 3 s | every piece drawn, and where; pictures |
| 2 | The vehicle sets off and steers to one side, then to the other | the wheels' pieces, every half second; a picture while it steers |
| 3 | It stops. Shells at the vehicle, until each target has lost a cube: a wheel, the cabin, the chassis | the cubes left, after each shell; a picture |
| 4 | Shells at the tank: the glacis and a track, until each has lost a cube, then the ring until the turret comes off | the same; pictures before, close to the ring once a cube of it is gone, while the turret falls, and at rest |

The scene fires the shells from places of its own, not from the vehicle's gun. That gun points down 10
degrees at most: with less than about 11 m between the middles of the two machines it cannot aim at the
ring at all, and from about 14 m it can aim at the whole height of it
([#498](https://github.com/BadswormWorkspace/Workspace/pull/498)). It changes nothing here, and is for
the playable scene.

A target that needs more than 30 shells ends the scene, which then has not been played to its end.

**Frame times are noted, with no limit to pass.** Every cube becomes a piece drawn by itself:
608 for the two machines, from the exported rules. Nobody has tried that many. The time of every
frame of rows 1 and 2 is noted in every run, with the same camera, at 1600 x 900 and without waiting
for the screen. It is a first reading, in the editor's program and on a PC where others may be at
work: it says whether joining the pieces has to come next, and nothing about the finished scene.

## When it stops

- Anything tries to send something to Epic, or that cannot be told.
- Unreal crashes.
- 30 minutes have passed. After minute 25 no new run is started.

If it stops, or a criterion does not hold, that is the result: it is written down, and another
opening needs another yes.

## What has to be written first, with Unreal closed

Written since, in this pull request. "Today" is how it was before.

| | Work | Today |
|---|---|---|
| 1 | Bring in all the parts in one start of Unreal | one part for each start |
| 2 | Work out the place of a piece in a part that faces backwards: two wheels and one track | the checker knows only parts that face ahead |
| 3 | Draw what comes off with the real shapes | always cubes, in `ScrapDebris.cpp` |
| 4 | The scene above, which notes and judges nothing | there is one for the cannon only |
| 5 | The checker for the four criteria, its tests seen failing first | there for 1 and 2, on the cannon |
| 6 | One stage of `run.ps1` that does it all | there for the cannon |

The plain boxes stay, unseen, as what shells and bodies meet. So the rules do not change, and without
the option the trial draws what it draws today.

## Known before starting

Read on 2027-01-02 from the source files and the exported rules, with Unreal closed:

- **Every part of the two machines but the core has a model,** and its pieces are exactly the cubes
  the rules give it: `track`, `hull`, `glacis`, `engine_deck`, `turret_ring`, `turret`,
  `heavy_cannon`, `wheel`, `vehicle_chassis`, `vehicle_ram`, `vehicle_cabin`, `vehicle_turret` and
  `vehicle_gun`. The last is brought in and checked, and not seen: the cannon takes its place.
- **The checker can tell each of them from its mirror image,** and finds one turn only that fits.
  Tried on the files' own points, with a made-up import.
- **The heavy cannon and the wheel did come in right,** both with the same turn of 90 degrees.

## Not known

- Whether so many pieces are drawn fast enough.
- How the cannon looks on the vehicle: it is a part of the tank, and was seen there only as boxes.
- Whether the real pieces leave holes or overlap where two parts meet. No criterion measures it: the
  pictures are looked at, and what is seen is written down.
- Whether the hole left by a cube can be seen. mira works out a contrast of about 2 to 1 on the ring,
  which is mostly `steel`, and about 1.1 to 1 on `track` and `rubber`, from the plain colours before any
  light. The ring is what the player fires at, so its picture is looked at first. No criterion
  measures it.
- Whether the turret's fall in the packaged game is right. This is the editor only.

## If the owner prefers less

**The tank alone:** rows 1 and 4 of the scene, and criteria 1, 2 and 4. Criterion 3 and the
vehicle wait for another opening, with its own yes. The limit stays 30 minutes.

## What the owner gets

Pictures of both machines, whole and hit, with the real shapes and with the boxes, on the PC and
never on GitHub. Also the result of each criterion, in a few words.
