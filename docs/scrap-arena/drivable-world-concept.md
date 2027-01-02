# Scrap Arena: the drivable world, a concept

Issue #485, 2027-01-02. rex, level and encounter designer (lead), with astra and mira (look), teo (sound and
effects), lena (camera and HUD), rook (props) and silas (budget).

**A proposal on paper. Nothing was built, rendered, run or heard.** What the owner has said, as relayed on #485:

- The map of three zones is **approved, with changes**
  ([12:03](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305360749)): a dry desert, a dry
  river bed, no lush green, water only seen inside the fortress walls with none flowing out, barrels, containers,
  sealed tanks, disused mining machines and wells, a quarry, a cave entrance, and a Mad Max tone (a tone only:
  nothing is copied).
- The first sizes, a few hundred metres, were **too small**: driving time decides the size
  ([12:05](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305399301)).
- **As an experiment: 5 x 5 km at an indicative 80 km/h**
  ([12:08](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305482928)). It is not the final
  map, **the speed changes no vehicle rule**, and **no metre is fixed before a playtest of the driving**.

The first demo (#545) keeps priority. The name stays **The Foundry**.

Art and fiction only: a place to drive in. The collapse is scenery; nothing here is a method of demolition.

## In short

Three zones at the corners of a triangle: The Foundry, the player's small base; 4 km to the west, the walled Città
Fortezza; 2 km to the north-west, the camp of the Recuperatori. The fortress is about twice as far as the camp (my
reading of the relayed words). Between them, open desert with places that stand
apart, and much room to run.

## The world

Seen from above, to scale; the lengths are the example to try. **North is at the bottom.** One column is 100 m, one row 200 m.

```
+--------------------------------------------------+
|                                                  |
|                                                  |
|                                                  |
|                                                  |
|                                                  |
|                                                  |
|                           Q                      |
|                                    V         ^   |
|              T                               ^   |
|                                              ^   |
|  ^                                           ^   |
|     F=======================================C  ^ |
|      \                               :::::   ^   |
|       \                         ::::::       ^   |
|         \                  ::::::            ^   |
|          \               :::                     |
|           x             ::      W                |
|            \           ::                        |
|             \         ::                         |
|               R      ::                          |
|                     ::                           |
|              ^^ ^^^::                            |
|                    :                             |
|                                                  |
|                                                  |
+--------------------------------------------------+
|---------| 1 km
```

`F` The Foundry, `C` the city, `R` the camp, `=` and `\` the two roads, `:` the dry river bed, `x` the ruin that
falls, `Q` quarry, `V` cave, `^` the three rocks, `T` tank field, `W` wells and pumps. Sun from the top right (south-west).

**Estimated driving times**, nobody has driven them: distance divided by speed, without bends or stops.

| | Length | At 80 km/h (the trial) | At today's 11.65 m/s |
| --- | --- | --- | --- |
| The Foundry to the camp | 2 km | 1 min 30 s | 2 min 52 s |
| The Foundry to the city | 4 km | 3 min | 5 min 43 s |
| Camp to city | 3.46 km | 2 min 36 s | 4 min 57 s |
| Across the region, side to side | 5 km | 3 min 45 s | 7 min 9 s |
| Corner to corner | 7.07 km | 5 min 18 s | 10 min 7 s |

- 11.65 m/s, about 42 km/h, is the vehicle of today's Unreal scene, with the heavy cannon
  (`VehicleDesign(true)`; 11.67 measured in the trial). Without the cannon the rules give 14 m/s.
- 80 km/h is faster than either. Changing what the vehicles do is a separate decision of the owner: it touches
  driving and physics already tried.
- Seen from The Foundry the two other corners are **60 degrees apart**, so both are in one picture.
- **3 x 3 against 5 x 5 km** was compared before the choice
  ([astra](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305476816), with rex and silas):
  all three advised 3 x 3 at today's speed. At 80 km/h
  [astra's objection mostly falls](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305498216).

## What one sees from far

To be known, a thing must be about 30 pixels high on 900 lines: its height is the distance divided by 21. At 4 km
that is 190 m, far more than anything built here. So **the land says from afar what the buildings say from near**
(astra): each zone has one large shape of rock, outside the ground one drives on.

| Zone | Far: the rock, high x wide | Near: what is built |
| --- | --- | --- |
| Città Fortezza | a table with a **level** top, 125 m x 1.5 km: about 20 x 240 pixels from the base | the 18 m wall, known from about 390 m, 17 s before; the 31.5 m tower from 670 m; the wall closes a notch in the rock's face |
| Recuperatori | a **broken** ridge with a gap, 90 m x 600 m: about 25 x 145 pixels from the base, some 60 pixels wide from the city | the 15 m leaning boom, from about 320 m, 14 s before |
| The Foundry | **one rock standing alone**, 90 m, some 300 m behind the base: about 25 pixels from the camp, 14 from the city | the 19 m water tower, from about 400 m |

The table and the ridge are lower than the rule asks and count on their width: **the blockout has to say whether that is
enough.** The city stands **inside a notch** in the table's face: rock on both sides of the wall, the city rising in
layers behind it, so that 120 m of wall do not look like a small fort before a mountain. The ridge's long side runs
along the line from The Foundry to the city, so that the city does not see it end-on.
From the city, home is not known by its rock: the road leads back, and the rock shows half way. Rock first, then
wall or boom, and only within 100 m the doors and lamps, where detail is spent.

## What makes it feel large (astra, rex)

- **A rhythm:** open, one thing, open. About one thing every 550 m, 25 s at 80 km/h: some 17 on the three legs. The
  rest stays open. One long empty stretch, before the city.
- **Poles along the roads every 50 m,** without wires: two `concrete_pillar` on top of each other, 9 m tall and 1 m
  thick, seen out to about 300 m. They give the speed. The kit's `light_pole` is only 0.22 m thick above its footing:
  it stays inside the zones. Both sizes are read in [the kit's script](../../projects/scrap-arena/art/kit/build_kit.py),
  not measured on a model.
- **Stones and tracks beside the wheels,** low and without shadows. Dry thorns are few and the first to go.
- **Nothing low and solid on or near the road:** at 80 km/h it is seen too late. Solid things there are at least
  2 m high; barrels stand in groups, off the road.
- **The vehicle's dust stays low and goes to the sides,** or it covers the view from behind.
- Things of known size beside large ones, and three depths of haze.

## Places, for a blockout

In metres from the middle of The Foundry: **x** towards the city, **y** up the drawing.

| What | x, y | Size |
| --- | --- | --- |
| The Foundry | 0, 0 | 150 x 110; its rock 300 m behind, away from the other two zones |
| City gate, middle of the wall | 4000, 0 | wall front 120, open apron 60 x 60 before it |
| Camp, middle of its entrance | 1000, -1730 | open ground 60 x 60 |
| The front that falls | 630, -1180 | in a fenced strip |
| The table behind the city | front at x 4000 | 125 high, 1500 wide; the wall closes a notch in it, about 300 deep (to try) |
| The broken ridge behind the camp | 1150, -2000 | 90 high, 600 wide, long side along x |
| The lone rock behind The Foundry | -260, 150 | 90 high |
| Tank field | 900, 500 | fat drums in a group, doing nothing |
| Quarry | 2200, 850 | floor about 60 x 50, open towards the road |
| Cave | 3150, 750 | mouth and one shallow hall, 45 wide, 25 deep, roof at 10 |
| Wells and pumps | 2800, -1000 | nothing above 6 m |
| Dry river bed | from 4000, -60 by 3200, -500 and 2350, -750 and 1850, -1500 to 1500, -2300 | 15 wide, flat |

**A first blockout covers one zone only, The Foundry,** with open ground before it, the two far rocks as plain
shapes at their true size and distance, and poles along one road (astra). With generic driving it asks: are the two
rocks told apart, does the drive feel long or dull, does one find home. It waits for the demo's measures; opening
Unreal needs the owner's yes and the producer's window.

## A dry land

A desert with a wasteland tone; nothing is copied from any film or game.

- **No water outside.** The river bed is dry. Water is only **seen inside the city's walls**, a still basin behind
  the bars of the gate, and none flows out. No green. Where the river bed meets the city there is sand and whole wall:
  no pipe, no opening.
- **The tower at The Foundry is empty.** It holds no water, so the rule holds: it is a landmark left standing.
- **Barrels, containers, sealed tanks** that do nothing, disused machines, and salvage vehicles left as scenery.
- **Taking from the ground, as scenery:** disused wells, pumps and digging machines, and a **quarry** with straight
  steps in the rock round a flat floor.
- **The cave** is at first its mouth and one shallow hall lit from outside, wide enough to curve through; deeper in
  would be black (astra).
- Gathering and digging as something the player **does** is not here: it is proposed apart, on #383.
- The ground one drives on stays flat: today's driving does not climb a slope.

## The three zones

| | The Foundry (base) | Città Fortezza | Recuperatori |
| --- | --- | --- | --- |
| **Ground** | old asphalt under sand | swept concrete, straight joints | dust and tyre tracks |
| **Room** | garage, lanes, square | open apron before the gate | open ground at the entrance |
| **Sound** (teo) | close: tight echoes between containers | echo off the walls, a low steady hum | uneven metal, sheets, a chain |

A zone is heard as one comes near it; in the open: dry, wind, the engine. No music.

## The Foundry

The local route asked for at first is kept: about 150 x 110 m and a way round of about 400 m.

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

- Lanes between containers at least 12 m wide, turns of 20 m radius or more: today's tightest held turn is about
  17 m.
- Nothing low over where one drives; gateways well over 5 m. The camera rides about 5 m up.
- The garage's door looks towards the water tower, away from the other two zones, and nothing tall stands on the
  side that looks towards them.

## The collapse

- **What falls:** an old front of `window_wall` standing alone, three high, already made of cubes, two thirds of the
  way to the camp and 45 m to the right of the road. It falls inside a fenced strip where nobody drives.
- **The water tower stays up:** it marks home.
- **When:** once, the first time the vehicle is within **250 m** and the ruin is in view. From nearer, at 80 km/h,
  one would be past it before it lands. Never behind the player's back, never the camera taken.
- **In four steps** (teo): a sign and two puffs where it gives, 1 to 1.5 s; the fall, few large pieces; the blow on
  the ground, the loudest sound of the drive, the engine lowered; 2 to 3 s of settling, then near quiet.
- The dust stays low and wide, off the road and the HUD. The shake, if any, follows the one setting, and 0 is
  still.
- **To be tried** (teo): at 250 m a pixel is about 40 cm, so today's grains of dust, 0.2 to 0.3 m, would vanish: the
  dust needs low volumes some ten metres wide, and the warning a loud, low groan, since a true-to-life crack would
  not be heard.

## Look (astra, mira)

| Where | Colour |
| --- | --- |
| Ground: brown-grey earth, not red | `#62523f` |
| Rock | `#6b5a49` |
| Dry river bed: pale stones on the banks, darker where one drives | `#8c8172` |
| Concrete: wall, pillars, ruins | `#6e6a62` |
| Containers that belong to nobody; barrels also faded cream | olive `#5f624a`, bare steel `#575759` |
| Sheet roofs | `#56616a` |
| Water tower | pale chalk `#c4bca8`, the only large pale thing |

- Brick and red primer vanish on this earth: ruins are painted as concrete.
- Faction colours on a quarter of a prop at most; blue only for the fortress. Orange, bright yellow, red and green
  stay free for what they mean: no barrel is red or orange. No glowing furnace. No pale wall beside the way.
- Late clear afternoon, the sun about 30° high from the south-west: the fortress shows its shaded face, cool, with
  small amber lamps; the camp is lit from the side, warm. One warm lamp over the garage door. One fixed exposure.

**Two framings,** from the player's own camera, 7 m behind:

1. **The panorama, from The Foundry's way out, looking between the other two corners.** The vehicle low in the
   middle, open desert in layers of haze, two thin roads that part. On the left, far, the table rock; on the right,
   nearer, the broken ridge. *Out there are two places, and they are far.*
2. **Out of the garage.** The dark mouth frames three sides. The vehicle grey on dark; beyond it the bright square,
   the tower ahead, whole, above the containers that lead the eye out. No other zone yet. *This is home.*

## Camera and HUD (lena)

- Today's camera: 7 m behind, about 102° side to side. The owner found it too far on the first demo
  ([#338](https://github.com/BadswormWorkspace/Workspace/issues/338)). Try three views on the same drive and let
  the owner choose: today's; 5 m behind; 7 m with about 90°. Each change of the game's view needs the owner's yes.
- The view comes back behind the vehicle **only when a key is pressed** (the owner's choice,
  [relayed on #485](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8313142878)). Until then it
  stays where the mouse put it: the mouse also aims, and a view that turned by itself could move the crosshair. So it
  does not follow when the vehicle turns; if that annoys in play, the next thing to try is the view coming back by
  itself while one only drives, and by the key in a fight. Which key is not decided; not `V`, the first person's.
- A calm view: level horizon, no roll, nothing that shakes or widens from speed alone.
- On screen: the drive keys and the view key at the start, sound on or off, how to leave, and a way back to The
  Foundry when stuck. No crosshair, no objective, no map, no compass; the gun stays silent here. If the three rocks
  do not bring people home, a small mark at the edge is proposed then.

## What exists and what is missing

| Zone | From our kit, on paper (mira, rook) | To make |
| --- | --- | --- |
| The Foundry | `steel_column`, `steel_beam`, `corrugated_roof` for the garage; `container`, `barrier`, `light_pole`, `water_tower_*`, `storage_tank` | a garage shutter and tool wall |
| City wall and gate | a wall of `concrete_wall`, four high (18 m), about 120 m of front; two piers, `concrete_pillar` at the corners, a barred gate of `steel_column`; the tower as a pier of `concrete_wall`, seven floors (31.5 m) and 8 m wide | the water of the basin |
| Camp | the boom as a bundle of `steel_beam`, three stacked and two end to end, at about 50°, a solid 1.5 m thick; a `container` and a heap at its foot, covering no more than a third of it; loose cubes | the scrap heaps |
| Open country | `brick_wall`, `window_wall`, `concrete_pillar`, `catwalk_*`, `fence_panel`, `storage_tank` | the three rocks; ground, road and river bed surfaces; stones and thorn; the fall of the front; barrels; the quarry and the cave; wells and pumps; the edge of the region |

- **Ours:** all rights reserved, files in the asset store, never in Git. None of the kit has been brought into Unreal.
- The rows of [rook's list](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305266681) have
  their places here.
- **Sounds** (teo): placeholder engine (public domain), our own synthesised hits, two CC0 debris files (Freesound
  560510, 530163). Wind, hum, sheets, chain, tyres and the warning are missing.
- **Sun and sky:** the engine's own, as in the first scene. No bought pack is needed; for the rock,
  [the cliff listings](fab-packs.md) are candidates, none taken.

## Cost and risks (silas, on paper)

Ground heights at one point a metre are about 50 MB, about four times that with normals and layers; about 18 MB
for 3 x 3 km. Frames are estimated to be much as on a smaller map **if the world loads by areas and the view distance is the same**:
the project has neither a landscape nor that loading yet. Rocks, wall and tower need simpler versions for the
distance.

To measure in the blockout, at 1920 x 1080 on High:

1. Hitches while new ground loads at 22 m/s: the worst frame, and how many are over 33 ms.
2. Ground and objects solid before the vehicle reaches them.
3. Things appearing or changing shape in sight: scrub, stones, poles, far rocks and walls.
4. Memory and video memory at their peak from corner to corner, and whether they come back on the way home.
5. p95 in the open view with the far zones in it.
6. Time to start.

## For the owner

Nothing on this page waits for an answer now. Two things will, later: opening Unreal for the blockout, and whether
the vehicles' own speed changes.

## Not known

Whether the drive feels long or empty, what a region this size costs to draw (dante, silas), whether the zones are
found by their rocks, how the haze treats them and how the light looks: all to be seen in an engine, with the
owner's yes. Times, sizes on screen and memory are arithmetic and estimates.
