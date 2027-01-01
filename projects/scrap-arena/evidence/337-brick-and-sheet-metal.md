# A shell opens brick and sheet metal (#337)

2027-01-01, development machine, Windows 11, Godot 4.8. Branch
`337-brick-and-sheet-metal`, from `dbf9749` of `concept/scrap-arena`. Design:
`docs/scrap-arena/brick-and-sheet-metal-design.md`. Every number below is the
outcome of this pass. **Still open:** the owner's trial.

## What was built

- **Sheet metal.** `PieceType.sheet_metal` is set in the data of `container`,
  `storage_tank`, `water_tower_tank`, `water_tower_roof`, `corrugated_roof` and
  `fence_panel`. Their steel cubes are then `sheet_metal`, of health 16. Their
  look and sound still go by `steel`.
- **Brick.** A blast's damage to a cube is multiplied by its material's
  `IMPACT_MULTIPLIER`, and a brick cube lets 0.9 of it through
  (`Explosion.BRICK_SHARE`) to the cubes of buildings behind. Robots still get
  half behind any cube.

## The holes

`test_blast_holes.gd`, one shell at each of 25 places over a cube's face. The
same checks on the code before give the column "Before".

| Piece | Aim | Before | Now | Cubes now |
|---|---|---|---|---|
| `brick_wall`, 1.75 m up | 2.5 m | 1.22 m | 2.50 m | 17.6 |
| `brick_wall`, 0.75 m up | 2.5 m | 1.22 m | 2.50 m | 11.5 |
| `window_wall`, 0.75 m up | 2.5 m | 1.22 m | 2.50 m | 15.1 |
| `container` | 1.0 m | 0.50 m | 1.02 m | 3.2 |
| `storage_tank` | 1.0 m | 0.50 m | 1.02 m | 3.2 |
| `water_tower_tank` | 1.0 m | 0.50 m | 1.00 m | 3.1 |
| `water_tower_roof` | 1.0 m | 0.50 m | 1.00 m | 3.4 |
| `fence_panel` | 1.0 m | 0.50 m | 1.02 m | 3.2 |
| `corrugated_roof`, from above | 1.0 m | 0.50 m | 1.02 m | 3.2 |
| `concrete_wall` | one cube | one cube | one cube | 1 |

A ram at 56 takes 3 cubes of a brick wall, as before, and 3 of a container,
where it took 1. Two rounds of the turret gun go through a brick wall, as
before, and two through a fence, where it took 4.

```
godot --headless --fixed-fps 60 --path . -s res://tests/test_blast_holes.gd
```

## Checks rewritten

All measure what the design changes:

- **`test_blast.gd`:** the share each cube is due counts its material and the
  brick crossed. A new check has a wall and a vehicle behind brick.
- **`test_explosive_shell.gd`:** the struck brick cube takes its blast twice,
  and a shell at a cube's middle half way up takes 21 cubes, not 5. The check
  that the hole is clear fires at 5 walls, not 8: 8 would throw more fragments
  than the game keeps (`CubeFragment.MAX_ALIVE`, 160). None is left in the
  walls after 1 s.
- **`landing-break-check.md`,** which `test_landing_break.gd` reads, was worked
  out again by its script with the health of sheet metal. Only the container
  and the corrugated roof change; the storage tank is new in it. The design's
  trial had the roof whole at 9 m, which is near its edge, 160 to pay out of 166.

The free fall from which a piece of sheet metal breaks in two, by the same rule
in steps of 0.1 m, from the last lines of `landing-break-check.md`. "Before" is
the same cubes with the health of steel, which they had; the script run on the
data of `concept/scrap-arena` gives the same. These are first values, for the
owner's trial to judge:

| Piece | Before | Now |
|---|---|---|
| `container` | 6.7 m | 1.3 m |
| `storage_tank` | 13.6 m | 2.2 m |
| `corrugated_roof` | not up to 40 m | 8.4 m |

1.3 m is the lowest fall at which anything breaks (5 m/s). So a container that
falls off another one, 2.5 m up, now breaks in two.

The whole suite passes, 56 files of 56, and 57 of 57 with the centred camera of
#326 merged in.

## The cost of a blast

One `blast_at` with the cannon's numbers on the 127 pieces of the district that
have cubes, headless, the code before and this in turn. The machine was not
kept quiet, and the two runs of the same code differ as much as the two codes:

| | Middle, ms | 95th percentile, ms | Longest, ms | Most fragments at once |
|---|---|---|---|---|
| Before | 2.46, 1.62 | 6.65, 3.33 | 19.38, 4.34 | 44 |
| Now | 2.46, 2.03 | 5.58, 4.30 | 7.36, 6.98 | 56 |

So no large change shows here; the rendered runs below decide.

## Frame time

RTX 4070, i7-12700K, 1600 x 900, no vsync, started when the machine was quiet, as
`cubes-stage-2/gate_runs.ps1` asks. Three runs each on **`af04bdd`**, which has
the centred camera of #326. No run printed an error.

| Run | p95 of each, ms | Longest frame of each, ms |
|---|---|---|
| Shells: `bench_explosive_shell.gd` | 2.5, 2.9, 3.1 | 36.4, 26.4, 21.5 |
| Fight: `--bench=500 --bench-frames=12000 --enemies` | 6.0, 4.3, 4.7 | 32.5, 29.7, 27.4 |
| Drive: `--bench=500 --bench-frames=12000 --bench-drive` | 5.3, 5.0, 5.0 | 11.0, 11.0, 8.9 |
| Collapse: `--bench-collapse` | 3.5, 3.3, 3.2 | 20.4, 19.2, 19.2 |

Every p95 is under 16.7 ms. The code before was not run again beside it;
`explosive-shell.md` has the same runs of an earlier commit, with p95 from 2.4
to 5.0 ms and single long frames up to 64.3 ms. The single long frames are still
there, and their cause is still not known.

## Captures

From `capture_explosive_shell.gd`, 3 s after one shell of the player's tank.

| From the tank | From near |
|---|---|
| ![The hole in the workshop's brick wall, from the tank](../../../workspace/2026-12-25_scrap-arena/captures/brick-hole-from-the-tank.png) | ![The same hole from near, the inside of the workshop in view](../../../workspace/2026-12-25_scrap-arena/captures/brick-hole-near.png) |

![The hole in a container, one cube deep](../../../workspace/2026-12-25_scrap-arena/captures/sheet-metal-hole-near.png)

A container is solid cubes, so its hole shows more of the same paint, not an
empty inside. On a side in the shade, such as that of `ContainerS1`, the hole is
hard to make out. This change does not touch that.
