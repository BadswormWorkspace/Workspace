# Scrap Arena audio

Which event plays which sound and effect, where each file comes from, and what
the owner has decided about it. Work: issues #100, #103 and #181.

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
| A cannon's shell explodes | `ProjectileSystem.blasted` | any | `blast_*`, quieter by its reach | `blast.tscn` at 0.4 of its size, shake | wired, library |
| Heavy cannon fires | `RobotBody.weapon_fired` | | `cannon_*` | `muzzle_blast.tscn`, recoil of barrel, hull and camera | wired; sounds chosen by the owner |
| A fuse runs | none yet: `ImpactEffects.on_fuse_started` of `docs/scrap-arena/chains-plan.md` | | `fuse_*` | none yet | sounds chosen by the owner, not wired; takes 4 and 5 library |
| A piece burns | none yet: `ImpactEffects.on_ignited` of the same plan | | `fire_*`, a loop | none yet | sounds chosen by the owner, not wired, library |

No sound file is in the repository, and "library" ones may not be published:
see below. The thresholds are in `impact_effects.gd`.

A face laid open by a cut sounds as the piece it belongs to.

**For the chains.** A fuse take lasts 1.0 s, the plan's `fuse_seconds`, and
grows towards the blast: `ImpactSounds` shifts the pitch of every take a little,
which would also move the fuse's end, so play it at its own pitch. A fire take
repeats by itself, as its file holds its loop points and Godot's default import
reads them: it has to be stopped. All of them are in
`library/`: add `fuse` and `fire` to `ImpactSounds.FILES`.

A heavy shell and a light shot sound the same for now: nothing reads
`ProjectileSystem.hit_damage`, the damage of a hit, yet.

## Playback

`game/scripts/effects/impact_sounds.gd` holds the limits: how many players a
sound has, the shortest time between two starts, the reach and the level. A
sound whose files are missing is silent, and so the game and its tests run
without any of them. All of it plays on the `Effects` bus, and the master bus ends in a limiter
(`game/default_bus_layout.tres`).

## Mute

The game starts muted, in every scene and every test run (#262):
`game/scripts/sound_mute.gd`, an autoload, closes the `Master` bus, which every
other bus sends to. The player opens and closes it with `M`, or with the button
at the top right, which says which it is; a click on the button does not fire,
and neither Space nor Enter presses it. Nothing is saved: the next start is muted again.

**For audio tests, start with the sound on** with `--sound` after `--`:

```
godot --path . -- --sound
godot --path . --fixed-fps 60 --write-movie <file.avi> -s res://tests/capture_cannon_shot.gd -- --sound
```

The scripts that record sound stop with an error without it, rather than record
silence. The button is left out of measuring and capture runs (`--bench…`,
`--capture…`, `--autoplay…`, the `bench_` and `capture_` scripts and the scale
bench), so their frames compare with those already recorded; `M` still works.
Checked by `game/tests/test_sound_mute.gd`.

## Files, sources and licences

Every file is a 48 kHz, 16-bit mono WAV in `game/data/audio/`, but for the
tank's chosen sounds, kept in `audio/tank/b/` and `audio/tank/e/`, and the
vehicle's engine, in `audio/library/`. The owner moved the game to
Unreal on 2027-01-01 ([direction](../direction.md#2027-01-01-the-game-moves-to-unreal)),
so these files are not put among the Godot game's sounds; the folder is
teo-audio-vfx's choice.

**None of them is in Git.** The owner's rule of 2026-12-31: written in
teo-audio-vfx's chat ("non mettiamo nessun asset su github") and confirmed in
the producer's chat, with the removal of the assets already there
(«Sì, confermo la 2», #230).
They are in the shared store, and `npm run assets -- restore` puts them in
place ([how](../../../docs/asset-store/README.md)). The impact and cannon files
of before stay in Git's history. A clone without the store is silent, unless it
makes the synthesised sounds and the cannon again with the commands below.

**The library sounds may not be published at all.** They are cut from
commercial sound libraries the owner has. The owner chose on 2026-12-30 to keep
them out of this public repository, and the published terms found since say the
same (see [Licences of the library sounds](#licences-of-the-library-sounds)).
`library_sounds.json` says which file each one is cut from.

| Files | Source | Third-party material | Licence |
| --- | --- | --- | --- |
| `impact/impact_steel_*.wav`, `impact/impact_concrete_*.wav` | synthesised by `build_impacts.py` in this folder, from sines and seeded noise | none | the repository's own (`LICENSE`) |
| `cannon/cannon_*.wav` | cut by `build_cannon.py` from the three videos below; takes 1 to 3 have a low end synthesised by it | yes: the sound of the videos | public domain, works of the U.S. Government |
| `library/fuse_1.wav` to `fuse_3.wav` | synthesised by `build_fuses.py` in this folder, from seeded noise | none | the repository's own (`LICENSE`) |
| the other `library/*.wav` | cut by `cut_library.py` from the packs named in `library_sounds.json` | yes: Audiohero Game Audio Collection and the packs of a "Game Audio Collection" | use in the game allowed, publishing the files not allowed: stated by the owner, terms of sale not seen, see [below](#licences-of-the-library-sounds) |
| `audio/tank/b/shot_1.wav` to `shot_3.wav`, `idle.wav`, `load.wav`, `tracks.wav` | cut by `build_tank.py` and `build_engine.py` from a U.S. Army video, see [below](#the-tanks-chosen-sounds) | yes: the sound of the video | public domain, works of the U.S. Government |
| `audio/tank/e/blast_1.wav`, `blast_2.wav` | cut by `build_tank_def.py` (#459) from single files of the Sonniss GameAudioGDC bundles, see [below](#the-tanks-chosen-sounds) | yes: BluezoneCorp (2023), Gamemaster Audio (2017), Lukas Tvrdon (2018) | use in the game allowed, publishing the files not allowed: [GameAudioGDC licence](https://sonniss.com/gdc-bundle-license/) 2.0 |
| `audio/library/tank_c_idle.wav`, `tank_c_load.wav` | cut by `build_engine.py` from `sportssoundeffectsbundle` (Fusehive), see [below](#the-vehicles-engine) | yes | use in the game, publishing the files not allowed: see [below](#the-vehicles-engine) for what this rests on |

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
python audio/build_fuses.py game/data/audio/library
python audio/cut_library.py <folder of the libraries> game/data/audio/library
```

After the last one, open the project in Godot once to import the files. A new
or changed sound goes to the store with `npm run assets -- add <path>`, which
also records it in `assets.manifest`.
`candidates/` is not in Git.

## The tank's chosen sounds

The owner chose shot B, shell blast E and tracks B by listening to the files on
2027-01-01, the tracks over engine B, accepted before. None is heard yet in the
new game.

Take 3 of shot B was also accepted on its own, in the Discord audio review
([#347](https://github.com/BadswormWorkspace/Workspace/issues/347#issuecomment-8288853549)).
Takes 1 and 2 have no decision of their own: what covers them is the later
choice of the version, «Sparo: B», and that it means all three takes is
vera-partner's reading
([#347](https://github.com/BadswormWorkspace/Workspace/issues/347#issuecomment-8290445351)).

| Files | What they are |
| --- | --- |
| `tank/b/shot_1.wav` to `shot_3.wav` | a real Leopard 2's 120 mm gun, [with more body](#the-shots-adjustment) |
| `tank/b/idle.wav`, `load.wav` | the same tank's engine, its low end raised; loops |
| `tank/b/tracks.wav` | the same tank driving, above 600 Hz; a loop |

They are cut from a video by Matthew Oldham, U.S. Army, [DVIDS
525613](https://www.dvidshub.net/video/525613/strong-europe-tank-challenge-2017-poland),
marked a work of the U.S. Government in the public domain on [Wikimedia
Commons](https://commons.wikimedia.org/wiki/File:Strong_Europe_Tank_Challenge_2017_Poland.ogv)
(`PD-USGov-Military-Army`), where it was downloaded on 2027-01-01. The use of it
implies no endorsement by the U.S. Department of Defense. Its sound is in the
asset store as `audio/sources/dvids_525613.wav`. Make the files again from
`projects/scrap-arena/`, with the folder of the libraries (the recipes write
their other versions too):

```
python audio/build_tank.py <folder of the libraries> audio/sources audio
python audio/build_engine.py <folder of the libraries> audio/sources audio
```

### The shot's adjustment

On 2027-01-02 the owner wrote in teo-audio-vfx's chat, not on GitHub: «voglio
suoni di armi vere, forse l'audio ha bisogno di una aggiustatina» (real weapons'
sounds, perhaps with a small adjustment). Offered the chosen shot as it was and
four adjusted versions of it to listen to, the owner answered «B», «Più corpo»:
the low end raised further, with its harmonics, which small speakers can play.
The three takes are now as loud for the ear as each other; before, the second
was about 2.7 dB under the first. The owner was told that the takes would be
evened out before answering, and has not heard them evened.

The shots alone come from the video and no library:

```
python audio/build_tank.py --shots audio/sources audio
```

**Do not run `build_tank.py` without `--shots` while the hold on Audio Hero files stands**
([Audio Hero and AI](#audio-hero-and-ai)): the same run also reads
`explosionzone.zip`, for the blasts of versions A and B. Nor `build_engine.py`,
which cuts the vehicle's engine from Fusehive files.

### The shell's blast E

Each take is a blast with a second explosion and a far one behind it:

| Take | Files it is cut from |
| --- | --- |
| `blast_1.wav` | `Bluezone_BC0277_explosion_mortar_002_01.wav`, `explosion_large_08.wav`, `Distant Blast 05.wav` |
| `blast_2.wav` | `Bluezone_BC0277_explosion_urban_004_02.wav`, `explosion_large_no_tail_03.wav`, `Distant Blast 05.wav` |

The licence allows use and changes in games. The files may not be published or
given to others, also after changes, and may not be used to train or develop AI.

## The vehicle's engine

For the vehicle with the cannon in the first scene in Unreal (#485) the owner
chose the heavy truck's engine, version C of the tank's engine, as the producer
relayed it on 2027-01-01. The tank keeps engine B.

| File | Cut from, in `sportssoundeffectsbundle` |
| --- | --- |
| `library/tank_c_idle.wav` | `MONSTER TRUCK - Lorry Heavy Vehicle Idle Engine - Loop.wav` |
| `library/tank_c_load.wav` | `MONSTER TRUCK - Lorry Heavy Vehicle Engine Movement - Loop.wav` |

Both are loops, their middle raised. `build_engine.py` makes them with the
command [above](#the-tanks-chosen-sounds).

**What the licence rests on.** Fusehive's
[terms](https://www.fusehive.com/terms/), read on 2026-12-31, allow use in
«unlimited projects, worldwide, and forever» and forbid sharing the files on
their own; that the owner's copy was sold under them is
[not established](#licences-of-the-library-sounds). The owner's words of
2026-12-31, in teo-audio-vfx's chat, not on GitHub, were «non posso pubblicarli
ma posso usarli. non ho la possibilita' di darti la ricevuta». They are about
the library sounds in general and name no pack. That they cover these two files,
chosen the next day, rests on the owner's answer in the producer's chat on
2027-01-01, as the producer reports it. The question ended: «La unisco? Sì o
no, confermando così che la tua frase del 31/12 («non posso pubblicarli ma posso
usarli…») vale anche per i due suoni del motore da camion.» The answer: «si». The producer reports having asked
the same just before, naming the Fusehive pack and saying that the coverage was
teo-audio-vfx's reading. The producer's chat is not on GitHub; the yes is also
[recorded at the merge](https://github.com/BadswormWorkspace/Workspace/pull/489#issuecomment-8293388917).

## Licences of the library sounds

Searched on 2026-12-31, in the packs and on their makers' public pages. This is
a reading of the terms, not legal advice.

**The owner's statement**, given on 2026-12-31 in teo-audio-vfx's chat: these
sounds may be used, and may not be published. No proof of purchase will be
added. The library sounds are used in the game on this statement, and stay out
of this repository. The rest of this section is what was found besides it.

**In the packs: no licence.** None of the archives the game's sounds come from
holds a licence text. The only documents in them are a product sheet in
`bulletsoundfxcollection`, and a sound list, a guide and a promotion sheet in
`fistandfury`; none states terms. Some files of `crashsmashbreak` carry
"Licensing by: Audio Hero" and a contact, with no terms either.

**On the makers' pages:** the terms each maker publishes. That they are the
terms the owner's copies were sold under is **not established**: it depends on
where the packs were bought.

| Archive | Maker, and how it is known | In a game | As files anyone can take |
| --- | --- | --- | --- |
| `explosionzone`, `crashsmashbreak`, `naturaldisasters`, `miningcoloniesonplanets` | Audio Hero: the folder's name, and the metadata of some files (others name The Hollywood Edge) | yes: "computer games" are listed ([EULA](https://www.audiohero.com/end-user-license-agreement/)); needs "a valid and active subscription or bundle" | no: not to "copy, duplicate, provide access to" unsynchronised sounds |
| `fistandfuryultimatefightpack` | SwishSwoosh: metadata | yes: "video game", with no limit on the number of products ([licence](https://www.swish-swoosh.com/pages/license-agreement)) | no: not to "upload to a server or make copies available to other un-licensed users" |
| `sportssoundeffectsbundle` | Fusehive: the folder in the archive | yes: "unlimited projects, worldwide, and forever" ([terms](https://www.fusehive.com/terms/)) | no: "sharing our audio as standalone files is prohibited" |
| `bulletsoundfxcollection` | Tom Winandy: the product sheet; sold by High Impact Media | yes: "unlimited commercial and non-commercial projects" ([agreement](https://docs.google.com/document/d/1LPXeZS7uFktK4ZbK96Tqgs-u7SlJfR_kE8AFIHi2HtM/edit), linked from the [store page](https://high-impact-media.itch.io/bullet-sound-fx-basic-collection)) | no: nor "in an open-source project" from which the raw files are easily extracted |
| `magicsoundeffectsmastercollection` | Tom Winandy, High Impact Media: metadata | not established: the terms above are by the same maker, and its [store](https://high-impact-media.itch.io) sells packs named as this archive's folders, but no terms were found for this collection | not established |
| `industrialsoundeffectsbundle`, `scifigamesoundeffectsbundle` | Stormwave Audio: metadata | not found: the [store page](https://stormwave-audio.itch.io/industrial-sound-effects-bundle) of the first says "Royalty Free"; its licence is a PDF given to buyers | not found |
| `battleinventorysfx`, `stealthassassinsounds` | SHASHIRAJproductions: the packs sold under the names of the folders in the archives, on [Unity's](https://assetstore.unity.com/packages/slug/298643) and [GameDev Market's](https://www.gamedevmarket.net/asset/battle-inventory-sfx-pack1) stores | not found: it depends on the store they were bought from | not found |

Audio Hero's EULA allows changes "in length, pitch and/or format", while its
[FAQ](https://audiohero.com/?p=1754) answers "No" on changing its music.
`cut_library.py` also fades and sets the level. On sounds bought in a bundle,
the FAQ says the licence is perpetual, and the company has
[answered the same](https://ca.trustpilot.com/review/audiohero.com) for those
bought through Humble Bundle.

What this leaves:

- The terms of sale of the owner's copies were not seen. For Stormwave Audio,
  SHASHIRAJproductions and the magic sounds of High Impact Media no published
  terms were found either, so for these the owner's statement is the only basis.
- A build given to anyone must hold the sounds inside the game's package, not as
  loose files: that is what the terms found allow.

The Humble Bundle and GameDev Market pages could not be read by the tools used.

### Audio Hero and AI

Read on 2027-01-02, and not recorded before: among what the
[EULA](https://www.audiohero.com/end-user-license-agreement/) does not allow is
to, word for word, «Use AudioHero royalty free producto in an AI (Artificial
Intelligence), Machine Learning or Neural Network system, app or program for any
purpose including but not limited to the purpose of creating similar or unique
sounds». It is wider than a ban on training.

The Audio Hero files here were cut, and some measured, by scripts that
teo-audio-vfx, an AI agent, wrote and ran. teo-audio-vfx states that no audio
was given to a model: the scripts are signal processing and call none. Whether
that is a use the clause forbids is not established. **No Audio Hero file is cut,
converted, copied or measured again** (the producer's instruction, 2027-01-02),
so `cut_library.py` and `build_tank.py` are not run on those archives.

**The producer's working rule** for what may be listened to, 2027-01-02. It is not
a decision of the owner's. In the producer's words: «ascolti solo di candidati
con licenza documentata che permette di condividerli in privato per la
revisione; niente file senza diritti o con restrizioni sull'IA (quindi niente
Audio Hero), niente caricamento di file grezzi dove la licenza non lo consente
(Sonniss compreso)». teo-audio-vfx's note: the rule does not say what happens to
the takes already in the game, and the hold stays.

What it touches:

- in `library_sounds.json`, the takes from Audio Hero archives among `rumble`,
  `collapse`, `steel_crash`, `steel_bend`, `glass_burst` and `blast`; the first
  Unreal scene (#485) plans `steel_bend_*` and `steel_crash_*` for the turret;
- the versions A and B of the tank's blast, which the owner did not choose;
- candidates for the scene's wind and latch in
  [the candidates' page](../../../docs/scrap-arena/unreal-first-scene-sounds.md),
  from `podcastcreatorsfx` (Audio Hero by the folder's name),
  `questsandopenworlds`, `naturaldisasters` and `household`; and one added later,
  from `cozyandsafe`, on `scene-485/ritirate/confronto.html` of the shared audio
  sources, a withdrawn page outside this repository.

The tank's chosen shot, blast, engine and tracks, and the vehicle's engine, are
not cut from Audio Hero files.

Fusehive has its own, narrower. Its
[Basic EULA](http://fusehive.com/documents/Fusehive_Basic_License_EULA.pdf),
read on 2027-01-02 over plain HTTP, so the transfer was not authenticated (the
HTTPS address failed its certificate check, and the reviewer could not open the
file), does not allow to «Use the audio in any machine learning, AI training,
or generative audio models», nor to «redistribute, or share the Licensed Products
as stand-alone files», and is «valid for a single user». The vehicle's engine is
cut from Fusehive files. The copy read is
`licences/fusehive-basic-eula-2027-01-02.pdf` in the shared audio sources, not in
Git. Its SHA-256, as teo-audio-vfx states it and no reviewer has checked:
`8415bc437492daba18a70fd7c40029a69a19c95c8dbfef93957bf86439594ba4`.
The maker's [terms page](https://www.fusehive.com/terms/), over HTTPS, also
prohibits sharing the audio «as standalone files» and offers AI and machine
learning use under a separate licence. Sonniss, where the tank's blast E comes
from, forbids training AI.

**The owner's answer** about Audio Hero and the choice by letter, 2027-01-02, are
recorded by #530, not merged when this was written (read at `fd923c15`), in the
section of `direction.md` on the first scene's wind, wheels and catch, and only
there.

**The producer's rule after it**, again not the owner's, in the producer's words:
«niente AI che riceve o elabora campioni con clausole sull'IA, niente raw su
Discord o librerie se non esplicitamente lecito; se la licenza vieta qualunque
uso IA (Audio Hero) o il diritto sulla nostra copia non è accertato, il file resta
sospeso». teo-audio-vfx's reading, 2027-01-02: the hold stays in its general form.
Both makers' licences have a clause on AI, and the right to the owner's copies is
not established. No Audio Hero file and no Fusehive file is processed,
`cut_library.py`, `build_tank.py` and `build_engine.py` are not run, and no file
has been cut for the scene. By the rule's first words the Sonniss files
are reached too. For the wheels and the catch it is known which files were chosen
(Fusehive); which wind «A» named is not known, as the listening page changed
between two messages (Audio Hero, from `cozyandsafe` or from `naturaldisasters`).
None of this establishes a right to use any of them.

## Choices

The owner gave these answers in teo-audio-vfx's chat, on the date of each row.

| Date | Sound | Auditioned | Chosen by the owner |
| --- | --- | --- | --- |
| 2026-12-30 | impact on steel | A mass, B tear, C shell | C shell |
| 2026-12-30 | impact on concrete | A mass, B tear, C shell | A mass |
| 2026-12-30 | impact on steel, heard repeated in the game | C shell | rejected: it recalls a bell |
| 2026-12-30 | impact on steel, second round | D plate, E armour, F tear | E armour |
| 2026-12-30 | level of the hits in the game | `ImpactSounds.HIT_DB` as it is | approved |
| 2026-12-30 | collapse, falling pieces, steel giving way, barrel, glass, heavy cannon | the short list in `library_sounds.json` | all of it; its Audio Hero takes are [on hold](#audio-hero-and-ai) |
| 2026-12-30 | the same, heard in the game (`capture_collapse_and_blast.gd`) | levels as they are | good as a whole |
| 2026-12-31 | heavy cannon, real guns against the library's | R1 to R7 with added low end, V1 to V10 as recorded, two of the libraries, K1 to K8 of the first list | R1, R3, R7, V5, V9: takes 1 to 5, in this order; the library's are dropped |
| 2026-12-31 | the same, heard and seen in the game (`capture_cannon_shot.gd`, recorded with the library sounds in place) | level, flash, smoke and recoil as they are | approved |
| 2026-12-31 | fuse | M1 to M5 synthesised, one of them with a public domain fire; four of the libraries | M1, M2, M3, and the libraries' ML1 and ML4: takes 1 to 5, in this order |
| 2026-12-31 | fire | F1 to F5 from free recordings and synthesis, four of the libraries | the libraries' FL1 to FL4: takes 1 to 4 |

The fuse and the fire were auditioned on a page, not yet in the game. The
synthesised fuses are not in Git either, by the owner's rule on assets (see
[Files, sources and licences](#files-sources-and-licences)).

**No bells.** The steel of the first round was made of ringing modes. The second
round (`STEEL_ROUND_2`) keeps C's blow and roll with metal that does not ring.
`build_impacts.py` prints how far a tone stands out as `ringing`: the rejected C
has 18.6 dB, the approved concrete 6.8 dB. Keep new hits near the second.

Take 1 of each sound is the auditioned file, unchanged. The other takes are the
same recipe with other noise, so that repeated hits differ.
