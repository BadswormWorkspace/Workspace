# Scrap Arena in Unreal: both machines with their real shapes, the plan

**A plan on paper. Nothing starts from it.** Issue
[#495](https://github.com/BadswormWorkspace/Workspace/issues/495), by dante, 2027-01-02. It is the second half of step 2 of the
[first scene](https://github.com/BadswormWorkspace/Workspace/pull/487), after the
[heavy cannon](https://github.com/BadswormWorkspace/Workspace/pull/492). The code is written only after the
owner's yes. Unreal is opened only after quinn's review and the producer's go. A video game only.

## In short

- **What:** the enemy's tank and the player's vehicle, with the heavy cannon mounted on it, drawn
  with their real shapes in place of plain boxes. They stand, the vehicle drives, both are hit, and
  the tank's turret is cut off.
- **How long:** one opening, 30 minutes at most. That is a limit, not an estimate.
- **It is right** when the four criteria below all hold.
- **Not in it:** the chosen colours, light, sound, effects, the HUD, the packaged game.

## The four criteria

Written before any code. In the opening the code may be corrected, these may not. All four have to
hold for both machines; each is also reported by itself.

| | What | It holds when |
|---|---|---|
| 1 | **Every piece is in its place** | each piece of each part is within 0.05 cm of the place worked out from its name and its part's place and facing; it is not mirrored; its materials have the names they have in the source |
| 2 | **A hit takes the same cubes** | the same shells, at the same cubes and in the same order, leave the same cubes standing in every part of the machine as with plain boxes. Looked at after each shell |
| 3 | **The wheels turn and steer with their real shape** | while the vehicle drives and steers, at each moment noted every piece of every wheel is within 0.05 cm and 0.05 degrees of where its own plain box is, unseen. Between the first moment and the last all four have rolled, and the front two have steered |
| 4 | **What comes off keeps its shape** | the turret that is cut off is drawn with the real pieces of the cubes it still has, each within 0.05 cm of its own plain box, as it comes off, as it falls and at rest. The same for a single cube that breaks off |

**One exception, known now:** the core has no model, and stays plain boxes. It sits inside both
machines. Any other part seen as boxes means that criterion 1 does not hold.

**Not compared between the two runs:** where the vehicle drives to and how the turret falls. Loose
bodies do not repeat exactly from one run to the next
([#490](https://github.com/BadswormWorkspace/Workspace/pull/490)). Shells are aimed at a cube and not
at a place, so criterion 2 does not depend on it.

## What is played

The same scene twice: once with the real shapes, once with plain boxes.

| | What happens | Noted |
|---|---|---|
| 1 | Both machines stand, 3 s | every piece drawn, and where; pictures |
| 2 | The vehicle sets off and steers to one side, then to the other | the wheels' pieces, at four moments; a picture while it steers |
| 3 | It stops. Shells at the vehicle: a wheel, the cabin, the chassis | the cubes left, after each shell; a picture |
| 4 | Shells at the tank: the glacis, a track, then the ring under the turret until it comes off | the same; pictures before, close to the ring once a cube of it is gone, while the turret falls, and at rest |

The scene fires the shells from places of its own, not from the vehicle's gun. That gun points down 10
degrees at most, so closer than about 12 m it cannot aim at the ring
([#498](https://github.com/BadswormWorkspace/Workspace/pull/498)). It changes nothing here, and is for the
playable scene.

A target that needs more than 30 shells ends the scene, which then has not been played to its end.

**Frame times are noted, with no limit to pass.** Every cube becomes a piece drawn by itself:
608 for the two machines, from the exported rules. Nobody has tried that many. The time of every
frame of rows 1 and 2 is noted in both runs, with the same camera, at 1600 x 900 and without waiting
for the screen. It is a first reading, in the editor's program and on a PC where others may be at
work: it says whether joining the pieces has to come next, and nothing about the finished scene.

## When it stops

- Anything tries to send something to Epic, or that cannot be told.
- Unreal crashes.
- 30 minutes have passed. After minute 25 no new run is started.

If it stops, or a criterion does not hold, that is the result: it is written down, and another
opening needs another yes.

## What has to be written first, with Unreal closed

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
