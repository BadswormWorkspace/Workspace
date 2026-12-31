# Scrap Arena audio

Which event plays which sound and effect, where each file comes from, and what
the owner has decided about it. Work: issues #100 and #103.

The direction, from the owner on 2026-12-30: heavy, not "bullet-hell" style. A
hit must have mass.

## Events

| Event | Signal | Surface | Sound | Effect | State |
| --- | --- | --- | --- | --- | --- |
| Shot hits | `ProjectileSystem.hit` | steel, robots | `impact_steel_*` | `sparks` | sound and level approved, wired |
| Shot hits | `ProjectileSystem.hit` | concrete, brick | `impact_concrete_*` | `dust`, `chips` | sound and level approved for concrete, wired; brick borrows it |
| Shot hits | `ProjectileSystem.hit` | asphalt, graybox | `impact_concrete_*` | `dust` | borrows the concrete sound |
| Shot hits | `ProjectileSystem.hit` | glass | `glass_*` | `shards` | wired, library |
| Vehicle rams | `PlayerRobot.rammed` | as a shot | as a shot, louder | as a shot, bigger | wired |
| Pieces start to fall | `Building.pieces_fell` | any, by their mass together | `rumble_*` | `dust_cloud` | wired, library |
| Pieces start to fall | `Building.pieces_fell` | steel, by its mass | `steel_bend_*` | `dust_cloud` | wired, library |
| A falling piece lands hard | `FallingPiece.struck` | all but steel | `collapse_*` | `dust`, shake | wired, library |
| A falling piece lands hard | `FallingPiece.struck` | steel | `steel_crash_*` | `dust`, shake | wired, library |
| A falling piece lands | `FallingPiece.struck` | any | `debris_*` | none | wired, library |
| A piece breaks | `Building.piece_broken` | any | `debris_*` | `dust_cloud` | wired, library |
| A window breaks | `Building.piece_broken` | glass | `glass_burst_*` | `shards` | wired, library |
| Barrel explodes | none yet: the reactor of `docs/scrap-arena/chains-plan.md` calls `ImpactEffects.blast` | | `blast_*` with `blast_metal_*` | `blast.tscn`, shake | in `scenes/blast_bench.tscn`, library |
| Heavy cannon fires | `RobotBody.weapon_fired` | | `cannon_*` | `muzzle_blast.tscn`, recoil of barrel, hull and camera | wired; sounds chosen by the owner |

"Library" sounds are not in the repository: see below. The thresholds are in
`impact_effects.gd`.

A face laid open by a cut sounds as the piece it belongs to.

A heavy shell and a light shot sound the same for now: nothing reads
`ProjectileSystem.hit_damage`, the damage of a hit, yet.

## Playback

`game/scripts/effects/impact_sounds.gd` holds the limits: how many players a
sound has, the shortest time between two starts, the reach and the level. A
sound whose files are missing is silent. All
of it plays on the `Effects` bus, and the master bus ends in a limiter
(`game/default_bus_layout.tres`).

## Files, sources and licences

Every file is a 48 kHz, 16-bit mono WAV in `game/data/audio/`.

**The library sounds are not in Git.** They are cut from commercial sound
libraries the owner has. No licence text was found in the packs, and this
repository is public, so the owner chose on 2026-12-30 to keep them out of it:
`game/data/audio/library/` is ignored. Before a build that contains them is
given to anyone, their licences must be found and allow it. A clone without them plays the synthesised
hits and the heavy cannon only. `library_sounds.json` says which file each one is cut from.

The files' own metadata names these makers: The Hollywood Edge (`explosionzone`,
`crashsmashbreak`, `miningcoloniesonplanets`), Audiohero (`naturaldisasters`,
`crashsmashbreak`), SwishSwoosh, Ercument Subasi (`fistandfury`), and Stormwave
Audio (`industrialsoundeffectsbundle`, `scifigamesoundeffectsbundle`).
`battleinventorysfx`, `stealthassassinsounds`, `sportssoundeffectsbundle` and
`bulletsoundfxcollection` name none.

| Files | Source | Third-party material | Licence |
| --- | --- | --- | --- |
| `impact/impact_steel_*.wav`, `impact/impact_concrete_*.wav` | synthesised by `build_impacts.py` in this folder, from sines and seeded noise | none | the repository's own (`LICENSE`) |
| `cannon/cannon_*.wav` | cut by `build_cannon.py` from the three videos below; takes 1 to 3 have a low end synthesised by it | yes: the sound of the videos | public domain, works of the U.S. Government |
| `library/*.wav` (not in Git) | cut by `cut_library.py` from the packs named in `library_sounds.json` | yes: Audiohero Game Audio Collection and the packs of a "Game Audio Collection" | **not established** |

No generation provider was used.

The cannon's recordings are videos by U.S. service members, published by DVIDS
and marked public domain on Wikimedia Commons, where they were downloaded on
2026-12-30. The use of them implies no endorsement by the U.S. Department of
Defense.

| Name in `build_cannon.py` | Guns | Author | Commons file (licence tag) | DVIDS |
| --- | --- | --- | --- | --- |
| `dvids_913363` | 130 mm 53 TK coastal gun | Lance Cpl. Christian Salazar | [913363-U.S. Marines From 2nd ANGLICO …](https://commons.wikimedia.org/wiki/File:913363-U.S._Marines_From_2nd_ANGLICO_and_the_Coastal_Brigade,_Finnish_Navy_Conduct_Series_Fires_Using_130mm_53_TK_Cannon.webm) (PD-USGov-Military-Army) | [913363](https://www.dvidshub.net/video/913363) |
| `dvids_944473` | 155 mm Archer and K9 | Senior Airman Joshua Fontenot | [BROLL STINGER - ARCHER (UK) and K9 Moukari …](https://commons.wikimedia.org/wiki/File:BROLL_STINGER_-_ARCHER_(UK)_and_K9_Moukari_(Finnish)_firing_rounds.webm) (PD-USGov-Military-Air Force) | [944473](https://www.dvidshub.net/video/944473) |
| `dvids_944056` | 155 mm Archer and K9 | Pfc. Jolene Cintron | [Dynamic Front 25 - Finnish and British Artillery Fires](https://commons.wikimedia.org/wiki/File:Dynamic_Front_25_-_Finnish_and_British_Artillery_Fires.webm) (PD-USGov-Military-Army) | [944056](https://www.dvidshub.net/video/944056) |

Make them again from `projects/scrap-arena/`:

```
python audio/build_impacts.py takes game/data/audio/impact
python audio/build_impacts.py candidates audio/candidates/impact
python audio/build_impacts.py steel-round-2 audio/candidates/steel-round-2
python audio/build_cannon.py <folder of the videos> game/data/audio/cannon
python audio/cut_library.py <folder of the libraries> game/data/audio/library
```

After the last one, open the project in Godot once to import the files.
`candidates/` is not in Git.

## Choices

The owner gave these answers in teo-audio-vfx's chat, on the date of each row.

| Date | Sound | Auditioned | Chosen by the owner |
| --- | --- | --- | --- |
| 2026-12-30 | impact on steel | A mass, B tear, C shell | C shell |
| 2026-12-30 | impact on concrete | A mass, B tear, C shell | A mass |
| 2026-12-30 | impact on steel, heard repeated in the game | C shell | rejected: it recalls a bell |
| 2026-12-30 | impact on steel, second round | D plate, E armour, F tear | E armour |
| 2026-12-30 | level of the hits in the game | `ImpactSounds.HIT_DB` as it is | approved |
| 2026-12-30 | collapse, falling pieces, steel giving way, barrel, glass, heavy cannon | the short list in `library_sounds.json` | all of it |
| 2026-12-30 | the same, heard in the game (`capture_collapse_and_blast.gd`) | levels as they are | good as a whole |
| 2026-12-31 | heavy cannon, real guns against the library's | R1 to R7 with added low end, V1 to V10 as recorded, two of the libraries, K1 to K8 of the first list | R1, R3, R7, V5, V9: takes 1 to 5, in this order; the library's are dropped |
| 2026-12-31 | the same, heard and seen in the game (`capture_cannon_shot.gd`, recorded with the library sounds in place) | level, flash, smoke and recoil as they are | approved |

**No bells.** The steel of the first round was made of ringing modes. The second
round (`STEEL_ROUND_2`) keeps C's blow and roll with metal that does not ring.
`build_impacts.py` prints how far a tone stands out as `ringing`: the rejected C
has 18.6 dB, the approved concrete 6.8 dB. Keep new hits near the second.

Take 1 of each sound is the auditioned file, unchanged. The other takes are the
same recipe with other noise, so that repeated hits differ.
