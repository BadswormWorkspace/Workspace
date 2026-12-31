# The district's three waves (#145)

Date: 2026-12-31, Godot 4.8, headless. It builds
`docs/scrap-arena/opening-waves-design.md`. The bot's runs and the bench are
from `dcffee6` of `145-opening-waves-build`, the suite from `8155ed6`; between
the two only the scripted run (`autoplay_run.gd`) changes.

## What changed

- A run in the district is one siege tank, then two, then the leader with one
  siege tank. The workshop opens after each of the first two waves.
- The M1 test bench keeps its waves.
- **The benches keep fighting three siege tanks** (`DistrictLevel.BENCH_WAVE`).
  The design did not say so. `--bench ... --enemies` and `--bench-drive` fight
  the first wave, and with one tank they would measure a lighter fight than the
  frame times on record.
- The scripted run (`--autoplay-session=run`) plays as many waves as the level
  has.

The single tank of wave 1 appears at the first of the district's places, to
the left of the middle, as the first of the three did.

## Played by a bot

`opening-145/opening_bot.gd`, without `waves=`, so with the game's own waves,
one run each, with the row's values in this command:

```
godot --headless --fixed-fps 60 --path game -s <absolute path>/evidence/opening-145/opening_bot.gd -- \
  policy=<policy> design=<design> aim=<aim> seed=1 limit=400
```

| `policy` | `aim` | `design` | Outcome | Seconds in the arena |
|---|---|---|---|---|
| circle | core | vehicle | won, 3 waves | 206.1 |
| circle | core | tank | won, 3 waves | 176.9 |
| dodge | core | vehicle | won, 3 waves | 149.1 |
| dodge | core | tank | won, 3 waves | 205.4 |
| idle | center | vehicle | lost in wave 1 | 41.8 |
| idle | center | tank | lost in wave 1 | 51.3 |

`idle` stands still and does not fire. It is a bot that never misses. Whether the first wave is too easy, and whether
the run is fun, a person has to say.

## Checks

- `game/tests/test_m2_stage3c.gd` goes through a run in the district: the size
  of each wave, the two workshops, the win and the end screen's count.
- `game/tests/test_m2_stage4b.gd` goes through every wave of the main scene.
- The headless suite: every file exits 0.
- `--bench=100 --bench-frames=120 --enemies`, headless: three enemies.
- No captures: nothing is drawn differently. `--autoplay-session=run`, which
  takes captures, was changed and not run.
