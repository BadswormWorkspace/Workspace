# Scrap Arena in Unreal: the yard with the pieces we have, what is seen and what is lost

Issue #485, level and encounter designer (rex), 2027-01-02.
**A proposal on paper: nothing was run, built or rendered.** It takes
[the yard plan](unreal-first-scene-yard.md) with the real sizes of the pieces in
[the list of things](unreal-first-scene-props.md) and does not move anything.

## In short

- **From where the player goes, nothing hides the tank.** On the straight way and
  on the whole firing arc the ring under the turret is in sight and a shell at
  it is not stopped.
- **The weakness met most is the red turret against a dark ground,** which is
  behind it nearly all along. With normal sight it mostly holds; with a
  red-green deficiency it mostly does not, least of all in shade.
- **The lowest pair is the red turret against the building's brick,** seen from
  part of the right half of the yard.
- **No single grey for the ground reads against everything.** A dark one is
  still the better bargain: it keeps the player's main paint and the tank's
  ochre, and it costs on the turret's red and on the player's darker panels.
- **There is no way out,** and the scene asks for none.

## The map

Column 2 m, line 5 m. **Ahead** is up, **right** is right; the tank is at 0, 0.
The far wall, at ahead +80, is off the top; the side walls are the frame. Each
cell is looked at from its middle.

```
  40 |   BBBBBBBBBBB                                     |
  35 |   BBBBBBBBBBB                                     |
  30 |   BBBBBBBBBBB                                     |
  25 |                                                   |
  20 |                                                   |
  15 |                                                   |
  10 |                                                   |
   5 |                                                   |
   0 |                         T                         |
  -5 |  .................             .................  |
 -10 |  ...................         ..... W ss.........  |
 -15 |  ............. P ................. W ssssXXXsss.  |
 -20 |  ...........s..................... W ssssXXXXXXX  |
 -25 |  .......sXs...........................sssXXXXXXX  |
 -30 |  ....sXs...... P ......................bbXXXXXXX  |
 -35 |  ssXss.......s.......................bbbbbbsXXXX  |
 -40 |  ss.........s...... G ..... G .......bbbbbbbbbsX  |
 -45 |  .........ss.. P ....................bbbbbbbbbbb  |
 -50 |  .......sX....s....s.........s........bbbbbbbbbb  |
 -55 |  ......ss....s....ss.........ss.........bbbbbbbb  |
 -60 |  ....sXs....s. P .s...........s..........bbbbbbb  |
 -65 |  ..sss.....s..s..ss...........ss...........bbbbb  |
 -70 |  .sXs.....s......X......V......X............bbbb  |
 -75 |  sss.....X...s..ss.............ss.............bb  |
```

| Mark | Meaning for a player standing there |
|---|---|
| `.` | the ring is in sight and a shell at it is not stopped |
| `s` | a piece stops the shell for part of the ring |
| `X` | a piece hides the whole ring |
| `b` | the building is behind the turret |
| `T` `V` | the tank; the vehicle at the start |
| `G` `P` `W` `B` | gateway, row of pillars, brick wall, building |

The blank middle around `T` is the ground within 14 m, not looked at.

## Footprints and room to move

| Thing | Footprint, right × ahead | High |
|---|---|---|
| Vehicle with the cannon | 3 × 6.5 m | 3.5 m |
| Tank, before its 15° turn | 4 × 7.5 m with the gun | 3 m |
| Pillar (`G`, `P`) | 1 × 1 m | 4.5 m |
| Brick wall (`W`), three pieces | 0.5 × 12 m in all | 4.5 m |
| Building (`B`) | 20 × 10 m | 10.5 m |
| Outer walls | 100 × 160 m inside about | 3 m |

- **Start:** vehicle at ahead -70, facing the tank. Its rear is about 6 m from
  the wall behind, and the camera about 2.7 m from it: nothing pulls it in.
- **Gateway:** 15 m clear. Between the row of pillars and the gateway's left
  pillar, 9 m across.
- **Nearest piece to the tank:** the last pillar of the row, 22.7 m. The turret
  has room on every side.
- **The one tight place** is between the building and the left wall, 4.5 m for a
  3 m vehicle. Nothing takes the player there.

## Way out

The yard is closed on four sides. The scene ends when the turret is collected
and `Enter` starts it again, so no exit is proposed: a gate would be a new thing
for the scene. The way back to the start is clear.

How the turret is collected when it stays on the tank's hull is still the
owner's to decide ([the scene](unreal-first-scene.md#a-turret-that-stays-on-the-hull)).

## Where the contrast is weak

Distance between two colours as `check_places.py` of the
[Art Bible](art-bible.md#colour) estimates it: in sun or shade, whichever is
worse, over three kinds of sight. **Under 8, the floor the Art Bible proposes, a
pair reads badly.** Below, an overcast day at 10 m; the script also gives full
sun (`clear day` there) and low sun, mostly lower, and 54 m, where all are
lower.

| Behind the machine | Player's `paint` | Player's `panel` | Tank's ochre | Turret's red |
|---|---|---|---|---|
| pale concrete `#b5b0a6` | **1.3** | 9.6 | **6.8** | 13.1 |
| the kit's concrete `#948f85` | **5.0** | **3.7** | **6.0** | **7.4** |
| dark concrete `#6a675f` | 11.7 | **3.1** | 9.9 | **3.1** |
| old asphalt `#3c3b39` | 17.8 | 9.2 | 15.4 | **3.6** |
| the kit's brick `#8c452e` | 13.6 | **5.5** | 12.4 | **0.6** |

What is behind what, from the camera:

- **Behind both machines it is mostly the ground,** on the straight way and the
  whole firing arc too. The camera looks down from 6.7 m. There, on an overcast day, the turret's
  red reads from 6 to 13 with normal sight on the two dark grounds, and much
  lower with a red-green deficiency, worst in shade. The outer walls are never behind the turret.
- **The building is behind the turret** from the places marked `b`, never from
  the straight way or the firing arc. Its walls are brick, whole or with a
  window: **red on brick nearly disappears.**
- **A pillar or the brick wall is behind the player's own vehicle** in few places
  (41 of the 6,599 looked at).
- **The ring under the turret is not seen against the ground at all:** it sits
  between the hull and the turret. Whether it reads depends on the machine's own
  colours and on the dark inside, which is on
  [the materials page](unreal-first-scene-materials.md#an-uncovered-cube).

## Proposed

1. **Ground: dark, old asphalt `#3c3b39` or close to it,** never pale under the
   vehicle. By these figures it does better than dark concrete `#6a675f`.
2. **Pillars in the kit's concrete,** lighter than the ground, so that their foot
   reads.
3. **No brick behind the turret.** A duller brick does not do it: a brown
   `#6b5a4c` gives 1.8 against the red and a greyish `#7d7264` 3.2. Either the
   walls seen from the player's half in the kit's concrete, which still gives
   only 7.4, or the building left out, which the yard plan allows.
4. **A light edge along the top of the turret,** in the tank's own accent
   `#7d8a86`: 11.4 against the asphalt, 5.3 against `#6a675f`. It is the Art
   Bible session's proposal, for mira, who decides the scene's materials; not
   tried. No new colour and no change to the model's files: by that session,
   Unreal's material would colour the top 10 cm of the turret's sides. It needs
   the material to know where its cube sits in the module, which is dante's and
   silas's and was never tried. mira is to write it on
   [the materials page](unreal-first-scene-materials.md).
5. **In the first capture,** look from the game's camera at 50, 25 and 15 m,
   also in grey: does the turret still stand off the ground?

The session that looks after the Art Bible (#215), asked by the producer, read
this page on 2027-01-02. It withdrew its reservation about asphalt round the
tank, which was for the ring's sake, and proposes the asphalt there too, with
the edge of point 4. It also advises: no near-black patches or puddles round
the tank, cracks and rubble kept thin near it, pale dust only in wakes and at
the walls.

## How this was worked out, and not checked

`python projects/scrap-arena/evidence/485-yard-sight/yard_sight.py` gives the
map and the colours. It treats pieces as solid boxes and the camera as fixed in
height, looking at the tank.

Not checked: the camera's arm pulling in near a piece, looking elsewhere than at
the tank, what the building shows through its open ground floor, pieces once
broken, shadows of one thing on another, and everything Unreal does to colour.
The lights of the colour check are the art director's estimates, not measures,
and its colours are flat.
