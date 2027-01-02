# Scrap Arena: the drivable world, a concept

Issue #485, 2027-01-02. rex, level and encounter designer (lead), with astra and mira (look), teo (sound and
effects), lena (camera and HUD) and rook (props).

**A proposal on paper. Nothing was built, rendered, run or heard, and the owner approves the layout before
anything is built.** The first demo (#545) keeps priority. The name stays **The Foundry**: the owner's choice,
relayed, made after being told that *Halo 3* has [a map of that name](https://www.halopedia.org/Foundry).

Art and fiction only: a place to drive in. The collapse is scenery; nothing here is a method of demolition.

## In short

Three zones at the corners of a triangle, open ground between them, free driving. The player's base, The Foundry,
is a small works. Far to the west stands a walled city, the Città Fortezza. To the north-west, nearer, is the camp
of the Recuperatori. On the way to the camp one ruin falls.

**The relayed words** are that the fortress is "at about twice the relative distance". **My reading:** twice as far
from The Foundry as the Recuperatori. Both sizes in the question at the end keep it so.

## The world

Seen from above, to scale. **North is at the bottom.** One column is 10 m, one row 20 m.

```
+---------------+                                             .  .  #
|               |                                             .  .  #
| THE FOUNDRY   |                                             .  .  # CITY
|               |= = = = = = = = = = = = = = = = = = = = = = =.  .  #
| T             |                600 m from the base          .  .  #
|               |                                             .  .  #
+---------------+                                             .  .  #
             \
              \
               \
                \
                 \
                  \
              X    \    (X: the front that falls)
                    +-----+
                    |     |
                    |CAMP | <- 300 m from the base
                    |     |
                    +-----+

|---------| 100 m          sun: from the top right (south-west), 30 degrees high
```

`#` the city's wall and gate, `.` the open apron before it, `=` and `\` the two roads, `T` the water tower, `X` the
ruin.

| Leg | Length | At the vehicle's top speed (11.65 m/s) |
| --- | --- | --- |
| The Foundry to the Recuperatori | about 300 m | about 27 s |
| The Foundry to the Città Fortezza | about 600 m | about 53 s |
| Recuperatori to Città Fortezza | about 520 m | about 45 s |

Seen from The Foundry the two other corners are **60° apart**, so both are in one picture (the view is about 102°
wide). The roads only suggest a way: the ground between is flat and open, and no road runs straight from the camp to
the city. **Not a closed circuit.**

**A first drive of 60 to 90 s:** around The Foundry, then out to the camp, with the collapse on the way. The city
is the longer trip.

## The three zones

| | The Foundry (base) | Città Fortezza | Recuperatori |
| --- | --- | --- | --- |
| **Against the sky** | the water tower, 19 m, and two roofs | one long level wall 9 m high, one gate, towers at even steps, one of 30 m | a broken line with one leaning boom, 15 m |
| **Seen from the base**, pixels high at 900 lines | (at home) | tower about 32, wall about 10 | boom about 31 |
| **Ground** | old asphalt breaking up | swept concrete, straight joints | dust and tyre tracks |
| **Room** | garage, lanes, square | open apron 60 × 60 m before the gate | open ground 60 × 60 m at the entrance |
| **Sound** (teo) | close: tight echoes between containers | echo off the walls, a low steady hum | uneven metal, sheets, a chain |

**How tall a landmark has to be** (astra): at least 30 pixels high to be known, so its height is about its distance
divided by 21: 29 m at 600 m, 15 m at 300 m. From the city the home tower is about 20 pixels: seen, perhaps not known. First to
be tried is a taller one, towards 29 m (lena).

Each zone is heard faintly and muffled from far off, as a second way of knowing where one is; the mix follows the
distance from the three. In the open: dry, wind, the engine. No music.

## The Foundry

The local route asked for at first is kept, made to fit: about 150 × 110 m and a way round of about 400 m, some
40 s.

```
        +----------------------------------------+
        |   (T) water tower        square        |
        |                                        |
        |   [====]  [====]      [====]           ---> to the Città Fortezza
        |   lane, 12 m wide            [====]    |
        |   [====]  [====]                       |
        |   [GARAGE ^  start                     |
        +-------------------|--------------------+
                            v
                    to the Recuperatori
```

- Lanes between containers at least 12 m wide, turns of 20 m radius or more: the vehicle's tightest held turn is
  about 17 m.
- Nothing low over where one drives; gateways well over 5 m. The camera rides about 5 m up.
- The garage's door looks towards the water tower, away from the other two zones, and nothing tall stands on the
  side that looks towards them.
- **The ground stays flat.** Today's driving does not climb a slope, so the ramp first imagined is not here: it
  would be a second step, and dante's.

## The collapse

- **What falls:** an old front of `window_wall` standing alone, three high, already made of cubes, 200 m down the
  road to the camp and 45 m to its right. It falls inside a fenced strip where nobody drives, and changes the
  skyline.
- **The water tower stays up:** it is how one finds home.
- **When:** once, the first time the vehicle is within 135 m and the ruin is in view. Never behind the player's
  back, never the camera taken.
- **In four steps** (teo): a crack and two puffs where it gives, 1 to 1.5 s; the fall, few large pieces; the blow
  on the ground, the loudest sound of the drive, the engine lowered; 2 to 3 s of settling, then near quiet.
- The dust stays low and wide, off the road and the HUD. The shake, if any, follows the one setting, and 0 is
  still.
- **To be tried** (teo), because it may start 135 m away, where a pixel is about 22 cm: today's grains of dust,
  0.2 to 0.3 m, would all but vanish, so the dust needs low volumes some ten metres wide; and the warning needs to be
  a loud, low groan, since a true-to-life crack would not be heard.

## Look (astra, mira)

| Where | Colour |
| --- | --- |
| Ground | `#3c3b39` |
| Concrete: wall, pillars, ruins | `#6e6a62` |
| Brick, ruins | `#74483a` |
| Containers that belong to nobody | olive `#5f624a`, bare steel `#575759` |
| Sheet roofs | `#56616a` |
| Water tower | pale chalk `#c4bca8`, the only large pale thing |

- Faction colours on a quarter of a prop at most; blue only for the fortress. Orange, bright yellow, red and green
  stay free for what they mean. No glowing furnace. No pale wall beside the way.
- Late clear afternoon, the sun about 30° high from the south-west: the fortress shows its shaded face, cool, with
  small amber lamps; the camp is lit from the side, warm. One warm lamp over the garage door. With the view as it
  starts the sun is above the picture.
- Haze grows with distance; none near the player. One fixed exposure everywhere.

**Two framings,** from the player's own camera, 7 m behind:

1. **The panorama, from The Foundry's way out, looking between the other two corners.** The vehicle low in the
   middle. Open country in layers of haze, two thin roads that part. On the left, far, the level line of the
   fortress with its towers and a row of tiny lamps. On the right, nearer, the broken line with the leaning boom.
   The sky takes almost half. *Three places, and I choose where to go.*
2. **Out of the garage.** The dark mouth frames three sides. The vehicle grey on dark; beyond it the bright square,
   the tower ahead, whole, above the containers that lead the eye out. No other zone yet. *This is home.*

## Camera and HUD (lena)

- Today's camera: 7 m behind, about 102° side to side. The owner found it too far on the first demo
  ([#338](https://github.com/BadswormWorkspace/Workspace/issues/338)). Try three views on the same drive and let
  the owner choose: today's; 5 m behind; 7 m with about 90°. Each change of the game's view needs the owner's yes.
- While driving, the view comes back behind the vehicle when the mouse has been still for 1.5 s; it can be turned
  off. Today the view never turns with the hull, so this too needs the owner's yes.
- A calm view: level horizon, no roll, nothing that shakes or widens from speed alone.
- On screen: the drive keys at the start, sound on or off, how to leave, and a way back to The Foundry when stuck.
  No crosshair, no objective, no map, no compass; the gun stays silent here. If the outlines, and a taller tower, do
  not bring people home, a small mark at the edge is proposed then.

## What exists and what is missing

| Zone | From our kit, on paper (mira, rook) | To make |
| --- | --- | --- |
| The Foundry | `steel_column`, `steel_beam`, `corrugated_roof` for the garage; `container`, `barrier`, `light_pole`, `water_tower_*`, `storage_tank` | a garage shutter and tool wall |
| City wall and gate | a wall of `concrete_wall`, two high, about 120 m of front; two piers, `concrete_pillar` at the corners, a `corrugated_roof` sheet on end as the closed gate; the 30 m tower as a pier of `concrete_wall`, seven floors (31.5 m) and 8 m wide, since a 4 m one would read as a pole | nothing new |
| Camp | the 15 m boom as two `water_tower_leg` end to end at about 40°, doubled side by side so that it is about 1.5 m thick or more (a thinner one is 2 pixels at 300 m); a `container` and a heap at its foot, covering no more than a third of it; loose cubes | the scrap heaps |
| Open country | `brick_wall`, `window_wall`, `concrete_pillar`, `catwalk_*`, `fence_panel`, one thing at a time | ground and road surfaces; the fall of the front; what stops one at the edge |

- **Ours:** all rights reserved, files in the asset store, never in Git. None of the kit has been brought into Unreal.
- The twelve rows of [rook's list](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305266681)
  all have a place: E1 and E6 are the far outlines; E7 is the player's garage; E11 and E12 sit on or against a
  neutral piece at their own end.
- **Sounds** (teo): placeholder engine (public domain), our own synthesised hits, two CC0 debris files (Freesound
  560510, 530163). Wind, hum, sheets, chain, tyres and the crack are missing.
- **Sun and sky:** the engine's own, as in the first scene. No bought pack is needed.

**Measures:** the readings already planned for the first scene, frame times and memory on High at 1920 x 1080
([presets](graphics-and-vfx-bible.md#presets-and-the-two-machines)). A world this size was never drawn in the
trial: its cost is not known.

## For the owner

One question. **How large?** The city is twice as far as the camp in both.

- **A, large:** the camp at 300 m and the city at 600 m, about half a minute and a minute of driving. The far
  outlines need a city tower of 30 m and a leaning boom of 15 m, about 1.5 m thick: on paper both can be put
  together from our kit (rook); nobody has seen them, and if they look poor each needs a new model.
- **B, small:** the camp at 140 m and the city at 280 m, about 12 and 24 seconds, with simpler pieces.

**rex and astra advise A:** in B there is almost no open country between the base and the camp.

## Not known

What the tall tower costs to draw (dante). How long the drive feels, whether the far zones are found by their outlines alone, and how the light looks: all to
be seen in an engine, with the owner's yes. Sizes on screen are arithmetic for today's camera. The lengths are
first values.
