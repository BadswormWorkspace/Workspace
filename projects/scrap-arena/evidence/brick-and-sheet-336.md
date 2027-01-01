# Brick and sheet metal under a shell, tried before the build (issue #336)

2027-01-01, development machine, Windows 11, Godot 4.8, headless. Source:
`9487c9f` of `concept/scrap-arena`. No file of the game was changed. Every
number below is the outcome of this pass.

The shells are the game's own: `ProjectileSystem`, the cannon's data and
`Reactor`, in `brick-and-sheet-336/trial_reactor.gd` with two numbers for brick.
The sheet pieces are copies whose steel cubes have the trial's health
(`trial_type.gd`). `probe.gd` runs from `projects/scrap-arena/game/`:

```
<godot-4.8-console-exe> --headless --fixed-fps 60 --path . \
  -s <absolute path>/evidence/brick-and-sheet-336/probe.gd -- \
  part=holes|use|cubes|chain brick=2 pass=0.9 sheet=16
```

`brick=1 pass=0.5 sheet=40` is the game as it is.

## The hole of one shell

25 places over a cube's face, from its centre to 0.2 m from it both ways. Mean
width x mean height in metres, and the mean of the cubes gone.

Brick wall, 1.75 m up, by the two numbers of brick:

| Times the blast | Lets through | Hole | Cubes |
|---|---|---|---|
| 1 | 0.5 (today) | 1.22 x 1.22 | 4.2 |
| 2 | 0.5 | 1.50 x 1.50 | 6.4 |
| 3 | 0.5 | 2.10 x 2.10 | 11.7 |
| 2 | 0.75 | 2.10 x 2.10 | 11.7 |
| 2 | 0.85 | 2.30 x 2.30 | 14.9 |
| **2** | **0.9** | **2.50 x 2.50** | **17.6** |
| 2 | 1 | 2.62 x 2.56 | 21.7 |
| 2.5 | 1 | 2.90 x 2.70 | 25.8 |

Container, by the health of a cube:

| Health | Hole | Cubes |
|---|---|---|
| 40 (today) | 0.50 x 0.50 | 1.0 |
| 20 | 0.66 x 0.66 | 1.6 |
| 17 | 0.82 x 0.84 | 2.5 |
| **16** | **1.02 x 1.02** | **3.2** |
| 15 | 1.22 x 1.22 | 4.2 |
| 12 | 1.50 x 1.50 | 5.6 |
| 10 | 1.74 x 1.76 | 8.7 |

Round the value chosen, how many of the 25 shells opened each width, and how many
cubes went:

| Health | Width | Cubes gone |
|---|---|---|
| 17 | 0.5 m: 9, 1.0 m: 16 | 2: 17, 3: 4, 4: 4 |
| **16** | 0.5 m: 2, 1.0 m: 20, 1.5 m: 3 | 2: 4, 3: 12, 4: 8, 5: 1 |
| 15 | 1.0 m: 14, 1.5 m: 11 | 3: 8, 4: 8, 5: 5, 6: 4 |

The other pieces with the values chosen (2, 0.9 and 16):

| Piece | Today | Chosen |
|---|---|---|
| `brick_wall`, 0.75 m up | 1.22 x 0.96 | 2.50 x 1.60 |
| `window_wall`, 0.75 m up | 1.22 x 1.80 | 2.50 x 2.10 |
| `concrete_wall` | 0.50 x 0.50 | 0.50 x 0.50 |
| `storage_tank` | 0.50 x 0.50 | 1.02 x 1.02 |
| `water_tower_tank` | 0.50 x 0.50 | 1.00 x 1.06 |
| `water_tower_roof` | 0.50 x 0.50 | 1.00 x 0.74 |
| `fence_panel` | 0.50 x 0.50 | 1.02 x 1.02 |
| `corrugated_roof`, from above | 0.50 x 0.50 | 1.02 x 1.02 |
| `steel_column` | cut, 25 of 25 | cut, 25 of 25 |

With a better cannon, chosen values:

| Damage | `brick_wall` | `container` |
|---|---|---|
| x1.25 (level 2) | 2.70 x 2.60 | 1.50 x 1.50 |
| x1.5 (level 3) | 2.90 x 2.70 | 1.74 x 1.76 |

## What else moves

One trial each, today and with the chosen values.

| | Today | Chosen |
|---|---|---|
| Rounds of the gun (10) through `brick_wall` | 2 | 2 |
| ... `container`, both sides | 8 | 4 |
| ... `storage_tank`, both sides | 8 | 4 |
| ... `fence_panel` | 4 | 2 |
| Shells through `container` or `storage_tank`, both sides | 2 | 2 |
| Ram of 56 on `brick_wall`, cubes gone | 3 | 3 |
| ... `container` | 1 | 3 |
| ... `storage_tank` | 1 | 2 |
| A blow of 100 from above on `container`, cubes gone | 2 | 6 |
| A blow of 300 from above on `container`, cubes gone | 7 | 18 |
| ... both blows on `brick_wall` | 4, 16 | 4, 16 |
| `container` dropped from 2.5, 4.5 and 9 m, parts | 1, 1, 2 | 2, 2, 3 |
| `storage_tank`, the same | 1, 1, 1 | 2, 2, 3 |
| `water_tower_tank`, the same | 1, 1, 1 | 2, 2, 5 |
| `corrugated_roof`, the same | 1, 1, 1 | 1, 1, 1 |
| Shells at two places side by side until the top of `brick_wall` falls | 3 | 2 |
| ... `concrete_wall` | 6 | 6 |
| Vehicle 0.5 m behind a struck `brick_wall`, health lost | 6.5 | 6.5 |

**The explosions of the chains plan** (45 over 6 m, on the ground 1, 2 and 3 m
before a brick wall): 1, 1 and 8 of 72 cubes left, with 0.5 and with 0.9 alike.
Its tanks do not change what they do to a wall they stand before.

## Limits

- The values stand in a script, not in the game's code.
- The second table is one trial for each case, not a spread.
- Not covered: whole buildings in the district, fights, the count of fragments,
  frame time, the look.
