# R03, T05 and M04 variants: what reads at a distance

Play test note, pip-playtester, issue #85. A readability check of the batch A
renders (`variants-batch-a.md`), made without the game: no Godot, no Blender,
no GPU. It says nothing about handling.

## Method

`python evidence/variants_readability.py evidence/variants-readability`, from
`projects/scrap-arena/`, prints every number below and draws the sheets.

- **Silhouettes** come from the orthographic L2 `side` and `front` renders:
  black where the pixel differs from the sky. The side view's 1 m bar gives the
  scale; the front view takes the scale that gives it the same height.
- **The bar** is read as twice its dark half, from its left end: `build_variants.py`
  draws it as two halves of 0.5 m, and a foot can touch or cover part of it (on
  M04, reading the whole run of pixels counted the foot too).
- **Pairs:** the script prints, for every two variants of a machine, the pixels
  where their silhouettes differ.
- **Today's vehicle** has no render of that kind. Its silhouette is drawn from
  the game's glbs, placed as `art/vehicle/vehicle_layout.json` places them.
- **Size in the game:** the camera's vertical field of view is 70 degrees
  (`camera_rig.gd`); on a 1080 pixel high window a metre at distance d covers
  771/d pixels. At 900 pixels high everything is a sixth smaller.
- **Distances:** 54 m is the distance from the player's spawn to the first wave.
  10 m and 25 m are my choice, for close and mid range.
- **Payload** is what a variant's silhouette has beyond the part that its
  machine's variants share (all of them, or all but one).
- **Sheets:** `variants-readability/silhouettes-<view>-<distance>m.png`, each
  game pixel enlarged to a square of four.

## Sizes

Overall boxes in metres, flags and antennas included.

| Machine | Length | Width | Height |
| --- | --- | --- | --- |
| Today's vehicle | 7.05 | 3.32 | 3.58 |
| R03 (bare, R03-A1) | 4.81 | 2.58 | 2.60 |
| T05 (T05-A2 to A4) | 6.07 | 3.12 | 2.94 |
| M04 (M04-A4) | 2.83 | 2.63 | 5.78 |

R03 agrees with its declared 4.76 x 2.60 m. Today's vehicle is longer, wider
and taller than R03 and than T05; M04 is much the tallest and the shortest.

## The machines against each other

Judged by eye on the sheets.

- **Side view: they read apart at every distance.** M04 stands on two thin
  legs. T05 is one long solid block with no gap under it. R03 is low, with a
  small front wheel, a large rear one and a hump. Today's vehicle has two equal
  wheels and a tall turret with a long barrel.
- **Front view: R03 and T05 are the weak pair.** Both are a wide box on two
  short feet with something small on top; T05 is larger. At 54 m I tell them
  apart by size, which needs a reference in the same view. Today's vehicle
  stands out by its broad turret, M04 by its legs.

## The variants of one machine

Payload in pixels at 54 m (side / front), from the script.

| Variant | Side | Front | By eye at 54 m |
| --- | --- | --- | --- |
| R03-A1 | 43 | 21 | a small stem on top; not told from A2 or A4 |
| R03-A2 | 24 | 21 | as A1 |
| R03-A3 | 41 | 0 | reads from the side (the blade sticks out); from the front it is the bare base |
| R03-A4 | 53 | 39 | as A1 |
| R03-A5 | 161 | 84 | **reads**, both views |
| T05-A1 | 139 | 72 | **reads**, both views |
| T05-A2 | 46 | 12 | hardly |
| T05-A3 | 42 | 4 | from the side only, by the second pod at the back |
| T05-A4 | 4 | 0 | **does not read**: it looks like the empty ring with a stub |
| M04-A1 | 0 | 91 | from the front only (two pods out to the sides) |
| M04-A2 | 86 | 0 | from the side only (the chin gun) |
| M04-A3 | 1 | 164 | **reads from the front** (two unlike arms); not from the side |
| M04-A4 | 30 | 35 | hardly |
| M04-A5 | 143 | 92 | **reads**, both views |
| M04-A6 | 85 | 270 | **reads**, both views (the gantry) |

- **R03:** only A5 is its own shape at 54 m. A1, A2 and A4 differ, by pairs, in
  these pixels at 54 m (side / front): A1-A4 16 / 19, A1-A2 65 / 34, A2-A4
  79 / 49. By eye I do not tell them apart there, although A2 is further from
  the other two than they are from each other. At 25 m their tips differ, but I
  would not name them in a fight.
- **T05:** only A1 changes the silhouette. From the front at 54 m the others
  differ, by pairs, in: A3-A4 11 px, A2-A3 14 px, A2-A4 19 px.
- **M04:** the best of the three, because arms and shoulder pods leave the
  body's outline. Which variant reads depends on the side you look from: A1 and
  A3 differ by 1 px from the side at 54 m.
- The modules are small on these bases, as `variants-batch-a.md` already says.
  On T05 above all, the payload covers a small part of the machine.

## For the owner's choice

- The variants that keep a shape of their own at the distance of the first wave:
  R03-A5, T05-A1, M04-A5, M04-A6, and M04-A3 seen from the front.
- A variant that does not read by shape could still read by colour, movement or
  its shots. This check does not cover those.

## Not covered

- **The game's camera angle.** The player sees their own machine from behind
  and above; these are level side and front views. No rear or top view was
  measured.
- **Colour, contrast, light and the background.** Silhouettes only.
- **Motion and the poses at the joints' limits.** Neutral pose only.
- **Handling.** Nothing here says how any machine drives.
- The limits of the renders themselves (mounts that fail, modules crossing the
  body in M04-A2 and M04-A6, skin pieces not modelled) are in
  `variants-batch-a.md`; a fixed mount may change a payload's shape.
- The vehicle's silhouette comes from another path than the variants' (glbs,
  not a render); compare it by shape and size, not to the pixel.
