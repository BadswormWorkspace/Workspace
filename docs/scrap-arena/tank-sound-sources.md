# Scrap Arena: sources for the next versions of the tank's shot, blast and tracks

Issues #347 and #348, by teo-audio-vfx, 2027-01-01. **A list and a first choice.
No sound has been downloaded.** What was read: web pages, the public file lists
of Sonniss and the indexes of its archives (the names and sizes of the files
inside, not the files).

The sounds are for a fictional video game.

## What was asked

The owner, as relayed by vera-partner and the producer: «Usare Freesound e
Sonniss insieme. Non abbiamo problema di spazio, se non viene duplicato l'asset
nel worktree del dipendente».

New versions of the **shot**, the **blast** and the **tracks**, heard as files.
No new engine. Taken as caution, and proposed by vera rather than said by the
owner: from Freesound only CC0, and the final choice made in Unreal. vera also
advises building each shot from three layers: a crack, a low thump and a tail in
the open.

Accepted in the audio review on 2027-01-01, as the decisions reached
teo-audio-vfx's chat from Discord: the three takes of shot A, second version
(the real Leopard 2 of `projects/scrap-arena/audio/README.md`, on the branch of
#353), which the new shots are heard against, and take 3 of shot B, second
version. The codes of the takes are in
[the comment on #347](https://github.com/BadswormWorkspace/Workspace/issues/347#issuecomment-8288853549).
That the outcome may be written here, as text, is the owner's answer «A» in
vera-partner's chat, relayed by vera-partner and the producer.

## Licences

Checked on 2027-01-01.

**Sonniss, GameAudioGDC bundles.**
[Version 2.0 of the licence](https://sonniss.com/gdc-bundle-license/), effective
27 August 2026, governs what is downloaded from that date.

- Use in games and commercial projects, with changes, without attribution.
- The files are not supplied to others "as sound effects", also after changes.
  **They never go into the repository, a pull request or a published page.**
- "NO AI TRAINING OR USAGE": not to be used for "developing, training, or
  enhancing artificial intelligence technologies". The owner, on 2027-01-01 in
  teo-audio-vfx's chat: «e' sul training della IA, noi non la usiamo cosi». The
  files are cut and mixed by scripts of the repository, and never given to a
  generative model or to a tool that learns from them.

**Freesound.** Each sound has its own licence. Every one listed below is
[CC0](https://creativecommons.org/publicdomain/zero/1.0/), read on its own page.
CC0 files may be published, so a version made only of them can be heard in the
private gallery.

## Where the files go

- One folder for what is downloaded, **outside every worktree**, beside the
  shared asset store: `badsworm-audio-sources`. The recipes get its path as an
  argument; nothing is copied into a worktree.
- Only the cuts that are chosen go into the asset store, and into
  `assets.manifest`.
- **From Sonniss, single files rather than whole parts.** The archives can be
  read in ranges, so one file can be taken out of a part of several gigabytes.
  The files below are a few hundred megabytes; the tracks are most of it.

## Sonniss

Sizes are as packed in the archive.

| For | Library | File | Bundle and part | MB |
|---|---|---|---|---|
| crack | Airborne Sound, Battlefield Howitzers | `Howitzer,M101,C3,105 mm,Distant,Right Side,Shot,Explode,Crack,Sweetener.wav` | 2019, 1 of 8 | 1.4 |
| crack, body | Airborne Sound, Battlefield Howitzers | `Howitzer,M101,C3,105 mm,Medium Distant,Right Side,Shot,Firm,Heavy,EQ Version,Soft Attack.wav` | 2019, 1 of 8 | 1.7 |
| thump | Airborne Sound, Battlefield Howitzers | `Howitzer,M101,C1,105 mm,Distant,Right Side,Shot,Pound,Thick.wav` | 2019, 1 of 8 | 2.1 |
| shot | Pole Position, The Warfare 2 Library | `Haubits FH77 Howitzer - FIRING - Multiple Shots 2 - FRONT - MKH8060.wav` | 2024, 6 of 9 | 18.1 |
| tail | Pole Position, The Warfare Library | `warfare_t1b_cannon_firing_forest_distant_MKH8060_2.wav` | 2017, 6 of 9 | 10.7 |
| shot | Double Trouble Audio, Tanks and Jet | `TAJ - Tank Battle Cannon Fire [XY Stereo]-001.wav` | 2017, 3 of 9 | 5.3 |
| tail | Lukas Tvrdon, Distant Blast | `Distant Blast 05.wav`, `17`, `26`, `38` | 2018, 4 of 8 | 10.6 |
| blast | Bluezone, Tank Explosion | `Bluezone_BC0271_explosion_outdoors_large_005.wav` | 2020, 2 of 14 | 1.9 |
| debris | Bluezone, Tank Explosion | `Bluezone_BC0271_debris_falling_rock_dust_002.wav` | 2020, 2 of 14 | 1.2 |
| blast | Bluezone, Detonation | `Bluezone_BC0277_explosion_mortar_002_01.wav`, `Bluezone_BC0277_explosion_urban_004_02.wav` | 2021 to 2023, 2 of 14 | 3.5 |
| blast | Gamemaster Audio, Explosion Sound Pack | `explosion_large_08.wav`, `explosion_large_no_tail_03.wav` | 2017, 4 of 9 | 2.6 |
| tracks | Pole Position, Comet A34 | `Comet_Tank_t5_Onbrd_Fast_Drive_Stop_Tracks_Right_PZM.wav` | 2020, 6 of 14 | 42.3 |
| tracks | Pole Position, M10 Tank Destroyer | `M10, Tank, t5, Onbrd, Start, Fast, Drive, Stop, Off, Tracks, 1, Right, E935.wav` | 2020, 7 of 14 | 27.1 |
| tracks | FLYSOUND, Tank T-44 | `TFF0905 TANK T-44 Track Medium Revs Accelerated Fast Drive Away Drive By with Stopping Approach Stop.wav` | 2020, 4 of 14 | 46.0 |
| tracks | Pole Position, Sherman M4A3 | `sherman_m4a3_t4_onbrd_medium_drive_steady_slow_short_tracks_right_RE50.wav` | 2018, 5 of 8 | 67.0 |

The bundles and their parts are linked from
<https://sonniss.com/gameaudiogdc/> and, for 2026, <https://gdc.sonniss.com/>.

## Freesound, for the owner to download

A download of the original file needs an account: the owner downloads them with
the owner's own, and vera-partner only carries the list and the answer. **The
first five are those of version F**; the others are spares.
Each page is `https://freesound.org/s/<number>/`.

| Number | For | By | Uploaded | Format | What the page says |
|---|---|---|---|---|---|
| 187767 | crack, tail | qubodup | 2013-05-07 | FLAC 48 kHz 16 bit, 12 s | a cannon shot, taken from a video of a US government agency |
| 853281 | thump | el_boss | 2026-05-09 | WAV 44.1 kHz 16 bit, 2 s | a deep boom trimmed for a game; how it was made is not said |
| 530163 | blast | wyskoj | 2020-08-09 | FLAC 192 kHz 16 bit, 13 s | a real explosion in a dead tree in woods, with the fall |
| 560510 | debris | Nox_Sound | 2021-02-25 | WAV 96 kHz 24 bit, 14 s | explosions and debris, edited from the author's own library |
| 329800 | tracks | greatmganga | 2015-11-29 | WAV 44.1 kHz 16 bit, 14 s | a moving T-26, tracks and engine, recorded in Finland |
| 239137 | crack | qubodup | 2014-05-30 | FLAC 48 kHz 16 bit, 7 s | artillery shooting, from an Army video |
| 184365 | crack, tail | qubodup | 2013-04-09 | FLAC 48 kHz 16 bit, 20 s | South Korean artillery firing, from a video |
| 168707 | crack | qubodup | 2012-10-29 | FLAC 44.1 kHz 24 bit, 1 s | a tank firing, from a video of a US government agency |
| 849062 | tracks | christerljung | 2026-03-25 | FLAC 44.1 kHz 16 bit, 4 s | a machine that sounds like a bulldozer or tank |
| 121531 | tracks | cognito perceptu | 2011-05-30 | WAV 44.1 kHz 16 bit, 9 s | a tracked construction vehicle |

Left out though CC0: 187676 (mostly engine), 231765 (synthesised, as its page
says), 268084 (made from samples), 441373 (half a second, origin not said),
397691 (mono, enhanced).

**Better by description, but not CC0. Not to be downloaded without a yes.**

| Number | For | Licence | What it would cost |
|---|---|---|---|
| 541240 | tracks, 96 kHz 24 bit | CC BY 4.0 | a credit to the author |
| 386661 | tracks | CC BY 4.0 | a credit to the author |
| 800710 | distant shell tail | CC BY-NC 4.0 | not usable in a game that is sold |

## First choice: three versions to hear

Named D, E and F, after the A, B and C that exist.

| Version | Shot: crack, thump, tail | Blast | Tracks |
|---|---|---|---|
| **D**, howitzer | M101 "Crack", M101 "Pound", Warfare forest shot | Tank Explosion outdoors, with its debris | Comet |
| **E**, heavy | FH77, Distant Blast behind it | Detonation mortar, Explosion Sound Pack large, Distant Blast | M10 |
| **F**, CC0 only | 187767, 853281, the tail of 187767 | 530163 with 560510 | 329800 |

Order of work, once the producer says the computer is free:

1. Take the files above from Sonniss; the owner downloads the Freesound ones.
2. Cut and mix D, E and F by script, as loud for the ear as A.
3. A local page to hear them beside A, with a rapid fire of one shot each 1.5 s.
4. The owner chooses; only the chosen cuts go into the asset store.

## Not checked

- **Nothing was heard.** The choice rests on file names, libraries and the
  uploaders' descriptions.
- The onboard recordings of tracks are very likely to hold engine too. How much
  can be taken away is to be heard.
- "Distant" in the howitzer files may make them better tails than cracks.
- Some searches of Freesound were not run, and one was refused for too many
  requests.
- The origin of qubodup's extracts is as the uploader states it; the videos were
  not identified.
- That 329800 was recorded in Finland is the uploader's statement too, not
  checked.
