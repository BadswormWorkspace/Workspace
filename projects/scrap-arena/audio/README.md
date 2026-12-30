# Scrap Arena audio

Which event plays which sound and effect, where each file comes from, and what
the owner has decided about it. Work: issue #100.

The direction, from the owner on 2026-12-30: heavy, not "bullet-hell" style. A
hit must have mass.

## Events

| Event | Signal | Surface | Sound | Effect | State |
| --- | --- | --- | --- | --- | --- |
| Shot hits | `ProjectileSystem.hit` | steel, robots | `impact_steel_*` | `sparks` | wired with a sound the owner has since rejected; a new one is being chosen |
| Shot hits | `ProjectileSystem.hit` | concrete, brick | `impact_concrete_*` | `dust`, `chips` | sound and level approved for concrete, wired; brick borrows it |
| Shot hits | `ProjectileSystem.hit` | asphalt, graybox | `impact_concrete_*` | `dust` | borrows the concrete sound |
| Shot hits | `ProjectileSystem.hit` | glass | none | `shards` | needs a sound |
| Vehicle rams | `PlayerRobot.rammed` | as a shot | as a shot, louder | as a shot, bigger | wired |
| Collapse | `Building.piece_broken`, `pieces_fell`, `FallingPiece.struck` | by material | none | `dust_cloud`, `dust`, `shards` | to do |
| Barrel explodes | none yet: the reactor of `docs/scrap-arena/chains-plan.md` | | none | none | to do, in a test scene |

A face laid open by a cut sounds as the piece it belongs to.

A heavy shell and a light shot sound the same for now: `ProjectileSystem.hit`
does not carry the damage until #102.

## Playback

`game/scripts/effects/impact_sounds.gd` holds the limits: how many players a
sound has, the shortest time between two starts, the reach and the level. All
of it plays on the `Effects` bus, and the master bus ends in a limiter
(`game/default_bus_layout.tres`).

## Files, sources and licences

Every file is a 48 kHz, 16-bit mono WAV in `game/data/audio/`.

| Files | Source | Third-party material | Licence |
| --- | --- | --- | --- |
| `impact/impact_steel_*.wav`, `impact/impact_concrete_*.wav` | synthesised by `build_impacts.py` in this folder, from sines and seeded noise | none | the repository's own (`LICENSE`) |

No generation provider was used.

Make them again from `projects/scrap-arena/`:

```
python audio/build_impacts.py takes game/data/audio/impact
python audio/build_impacts.py candidates audio/candidates/impact
python audio/build_impacts.py steel-round-2 audio/candidates/steel-round-2
```

`candidates/` is not in Git.

## Choices

| Date | Sound | Auditioned | Chosen by the owner |
| --- | --- | --- | --- |
| 2026-12-30 | impact on steel | A mass, B tear, C shell | C shell |
| 2026-12-30 | impact on concrete | A mass, B tear, C shell | A mass |
| 2026-12-30 | impact on steel, heard repeated in the game | C shell | rejected: it recalls a bell |
| 2026-12-30 | level of the hits in the game | `ImpactSounds.HIT_DB` as it is | approved |

**No bells.** The steel of the first round was made of ringing modes. The second
round (`STEEL_ROUND_2`) keeps C's blow and roll with metal that does not ring.
`build_impacts.py` prints how far a tone stands out as `ringing`: the rejected C
has 18.6 dB, the approved concrete 6.8 dB. Keep new hits near the second.

Take 1 of each sound is the auditioned file, unchanged. The other takes are the
same recipe with other noise, so that repeated hits differ; the owner has not
heard them on their own.
