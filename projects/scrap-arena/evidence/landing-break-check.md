# Which kit pieces break on landing

The output of `landing_break_check.py`, run on 2026-12-30 for issue #87 on the
piece data and cube models of `concept/scrap-arena`, and again on 2027-01-01 for
issue #337, which makes the container and the corrugated roof sheet metal and
adds the storage tank. It is arithmetic on the rule of
`docs/scrap-arena/landing-damage-design.md`: no physics, no Godot. The numbers
after "parts" are the cubes in each part left.

```
python projects/scrap-arena/evidence/landing_break_check.py
```

```text
damage = mass x speed x 0.25, from 5.0 m/s, at most 3 cracks, none in a part under 3.0 m

window_wall: mass 72, 72 cubes, brick
  1.3 m       5.05 m/s  damage    90.9  panes 12  cracks 2  parts 3: [24, 16, 12]
  one storey  9.04 m/s  damage   162.7  panes 12  cracks 3  parts 4: [16, 12, 12, 10]
  9 m        13.28 m/s  damage   239.1  panes 12  cracks 3  parts 4: [16, 12, 12, 10]
  18 m       18.78 m/s  damage   338.1  panes 12  cracks 3  parts 4: [16, 12, 12, 10]

brick_wall: mass 72, 72 cubes, brick
  1.3 m       5.05 m/s  damage    90.9  panes  0  cracks 1  parts 2: [32, 32]
  one storey  9.04 m/s  damage   162.7  panes  0  cracks 3  parts 4: [16, 16, 12, 12]
  9 m        13.28 m/s  damage   239.1  panes  0  cracks 3  parts 4: [16, 16, 12, 12]
  18 m       18.78 m/s  damage   338.1  panes  0  cracks 3  parts 4: [16, 16, 12, 12]

floor_slab: mass 400, 400 cubes, concrete
  1.3 m       5.05 m/s  damage   504.8  panes  0  cracks 1  parts 2: [200, 180]
  one storey  9.04 m/s  damage   904.0  panes  0  cracks 2  parts 3: [180, 100, 90]
  9 m        13.28 m/s  damage  1328.2  panes  0  cracks 3  parts 4: [100, 90, 90, 81]
  18 m       18.78 m/s  damage  1878.3  panes  0  cracks 3  parts 4: [100, 90, 90, 81]

concrete_wall: mass 72, 72 cubes, concrete
  1.3 m       5.05 m/s  damage    90.9  panes  0  cracks 0  parts 1: [72]
  one storey  9.04 m/s  damage   162.7  panes  0  cracks 0  parts 1: [72]
  9 m        13.28 m/s  damage   239.1  panes  0  cracks 1  parts 2: [32, 32]
  18 m       18.78 m/s  damage   338.1  panes  0  cracks 2  parts 3: [32, 16, 12]

concrete_pillar: mass 36, 36 cubes, concrete
  1.3 m       5.05 m/s  damage    45.4  panes  0  cracks 0  parts 1: [36]
  one storey  9.04 m/s  damage    81.4  panes  0  cracks 0  parts 1: [36]
  9 m        13.28 m/s  damage   119.5  panes  0  cracks 1  parts 2: [16, 16]
  18 m       18.78 m/s  damage   169.0  panes  0  cracks 1  parts 2: [16, 16]

steel_beam: mass 15, 20 cubes, steel
  1.3 m       5.05 m/s  damage    18.9  panes  0  cracks 0  parts 1: [20]
  one storey  9.04 m/s  damage    33.9  panes  0  cracks 0  parts 1: [20]
  9 m        13.28 m/s  damage    49.8  panes  0  cracks 1  parts 2: [10, 9]
  18 m       18.78 m/s  damage    70.4  panes  0  cracks 1  parts 2: [10, 9]

steel_column: mass 6.75, 9 cubes, steel
  1.3 m       5.05 m/s  damage     8.5  panes  0  cracks 0  parts 1: [9]
  one storey  9.04 m/s  damage    15.3  panes  0  cracks 0  parts 1: [9]
  9 m        13.28 m/s  damage    22.4  panes  0  cracks 0  parts 1: [9]
  18 m       18.78 m/s  damage    31.7  panes  0  cracks 0  parts 1: [9]

corrugated_roof: mass 50, 200 cubes, steel
  1.3 m       5.05 m/s  damage    63.1  panes  0  cracks 0  parts 1: [200]
  one storey  9.04 m/s  damage   113.0  panes  0  cracks 0  parts 1: [200]
  9 m        13.28 m/s  damage   166.0  panes  0  cracks 1  parts 2: [100, 90]
  18 m       18.78 m/s  damage   234.8  panes  0  cracks 1  parts 2: [100, 90]

catwalk_deck: mass 192, 192 cubes, steel
  1.3 m       5.05 m/s  damage   242.3  panes  0  cracks 1  parts 2: [96, 90]
  one storey  9.04 m/s  damage   433.9  panes  0  cracks 1  parts 2: [96, 90]
  9 m        13.28 m/s  damage   637.5  panes  0  cracks 2  parts 3: [90, 48, 42]
  18 m       18.78 m/s  damage   901.6  panes  0  cracks 3  parts 4: [48, 42, 42, 42]

container: mass 225, 402 cubes, steel
  1.3 m       5.05 m/s  damage   283.9  panes  0  cracks 1  parts 2: [201, 185]
  one storey  9.04 m/s  damage   508.5  panes  0  cracks 1  parts 2: [201, 185]
  9 m        13.28 m/s  damage   747.1  panes  0  cracks 2  parts 3: [185, 105, 80]
  18 m       18.78 m/s  damage  1056.5  panes  0  cracks 3  parts 4: [105, 89, 80, 80]

storage_tank: mass 432, 840 cubes, steel
  1.3 m       5.05 m/s  damage   545.2  panes  0  cracks 0  parts 1: [840]
  one storey  9.04 m/s  damage   976.3  panes  0  cracks 1  parts 2: [400, 396]
  9 m        13.28 m/s  damage  1434.4  panes  0  cracks 2  parts 3: [396, 200, 172]
  18 m       18.78 m/s  damage  2028.6  panes  0  cracks 3  parts 4: [200, 198, 174, 172]

tower at 9.04 m/s: 94 parts fall, 247 after the landing, 207 drawn anew

lowest free fall that breaks a piece in two, in steps of 0.1 m
  window_wall      1.3 m
  brick_wall       1.3 m
  floor_slab       1.3 m
  concrete_wall    6.3 m
  concrete_pillar  6.3 m
  steel_beam       5.9 m
  steel_column     28.7 m
  corrugated_roof  8.4 m; as steel, before #337: not up to 40 m
  catwalk_deck     1.3 m
  container        1.3 m; as steel, before #337: 6.7 m
  storage_tank     2.2 m; as steel, before #337: 13.6 m
```
