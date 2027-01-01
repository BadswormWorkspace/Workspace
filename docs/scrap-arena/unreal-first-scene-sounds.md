# Scrap Arena: candidates for the three missing sounds of the first scene

Issue #485, teo-audio-vfx, 2027-01-02. The first scene in Unreal (#487) has no wind, no wheels on
the ground and no sound for the turret being collected. These are candidates from the libraries
the owner already has. **Nothing was listened to and nothing was tried in Unreal:** they are picked
by their file names. The owner chooses by listening.

To hear them: `ascolta.html` in the folder `scene-485/` of the shared audio sources, outside the
repository. Wind and wheels repeat until stopped. No sound file is in the repository.

## Candidates

| Code | What it should be | File | Pack |
| --- | --- | --- | --- |
| W1 | light desert wind | `DesertWind2SoftBu SIG020201.wav` | `podcastcreatorsfx` |
| W2 | open air in a desert | `Desert-Background-Open-Air-Occasi_B08-01172.wav` | `questsandopenworlds` |
| W3 | stronger wind | `Wind 6070_41.wav` | `naturaldisasters` |
| W4 | mountain wind | `Mountain Wind.wav` | Cinematic Elements SFX Bundle |
| R1 | driving on dirt | `Dirt Drift Hum - Driving on Dirt or Grass Drifting Noises Loop - 01.wav` | `sportssoundeffectsbundle` |
| R2 | driving on dirt | `Dirt Drift Hum - Driving on Dirt or Grass Drifting Noises Loop - 03.wav` | `sportssoundeffectsbundle` |
| R3 | tyre on a mud road | `Mud Road Car Tyre.wav` | Cinematic Elements SFX Bundle |
| S1 | door latch | `LatchDoor 9006_42_1.wav` | `household` |
| S2 | workshop clunk, tyre change | `MECHANICS HANDLING - Metal Wheel Turning or Racecar Tire Replacement 'Chunk' Noise.wav` | `sportssoundeffectsbundle` |
| S3 | metal box closing | `Toolbox Metal Hinge Lock Open 1.wav` | `industrialsoundeffectsbundle` |
| S4 | car lock | `Car Lock.wav` | Cinematic Elements SFX Bundle |
| S5 | heavy metal knock with chain | `Jet Ski or Boat Drop - Big Large Metal Clanking Chain Mechanical from Dock Clunking - 01.wav` | `sportssoundeffectsbundle` |

Audition cuts: 14 s loops of wind, loops of a few seconds for the wheels, at most 0.8 s for the
latch; within a group they are brought towards the same loudness. The wheels' sound would follow
the vehicle's speed and stop with it. R1 and R2 are named «drifting noises» and may hold squeals.

## Where they come from and under what licence

Where a row quotes terms, they are the maker's published ones as
[the audio notes](../../projects/scrap-arena/audio/README.md#licences-of-the-library-sounds) record
them, read on 2026-12-31; that the owner's copies were sold under them is not established. In no
case may the files be published.

| Pack | Maker | Use in a game |
| --- | --- | --- |
| `naturaldisasters` | Audio Hero | computer games are listed in the EULA, which asks for a valid subscription or bundle |
| `podcastcreatorsfx`, `questsandopenworlds`, `household` | Audio Hero, by the name of the folder the archive is in | terms not read for these archives, which the audio notes do not list |
| `sportssoundeffectsbundle` | Fusehive | yes, «unlimited projects, worldwide, and forever» |
| `industrialsoundeffectsbundle` | Stormwave Audio | no published terms found |
| Cinematic Elements SFX Bundle | OverlayFX, by the folder's name | no licence found; terms not searched |

The owner's words of 2026-12-31 about the library sounds, «non posso pubblicarli ma posso usarli»,
name no pack. That they cover these files too is teo-audio-vfx's reading, to be confirmed with the
choice.

## If none is right

All three could also be synthesised by a recipe of ours, as the [impacts](../../projects/scrap-arena/audio/README.md)
are, under the repository's own licence. No such recipe is written for them. Sonniss was not
searched for these.

## After the choice

The chosen files are cut again by a recipe in `projects/scrap-arena/audio/`, go into the asset
store and are recorded in `assets.manifest` with their source and licence.
