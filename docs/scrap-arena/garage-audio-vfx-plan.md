# Scrap Arena garage: the plan for its sound and effects (#384)

**Status: a proposal, on paper.** No sound or effect was made, nothing was
downloaded, no licence was accepted and no engine was run. It is a fictional
game.

It joins what the player hears, in
[`garage-feedback-cues.md`](garage-feedback-cues.md) (#421), to what the machine
shows, in [`garage-storyboard.md`](garage-storyboard.md) (#422), and says how
both would be made. The screens are the storyboard's.

The game moves to Unreal
([`projects/scrap-arena/direction.md`](../../projects/scrap-arena/direction.md),
2027-01-01). The owner then approved the plan of that move (#430) except for
Epic's licence, still to be accepted, and nothing new is done in Unreal until it
is (recorded in #434, not merged yet). That approval does not cover this plan.
**The sounds can be made and chosen before then; the effects and the wiring
cannot.**

**In short.**

- Seven sound cues and three effects, all on the machine or its screens. No
  music.
- The change is on screen at the press; sound and effect only follow it.
- Sounds come first from recordings in the libraries the owner already has, or
  are synthesised in the repository. Nothing new has to be bought.

## Moment by moment

| Moment | Sound | On the machine |
|---|---|---|
| A reinforcement or plate is pointed at (the preview) | **Offer** | The clear shape appears, with its mount points |
| A part is pointed at | none | The part shows clear |
| A part is mounted | **Seat**, light or heavy | The part is solid at once; a little dust lifts where it sits |
| A reinforcement or plate is mounted | **Plate**: a thud, two bolts | Solid at once; dust at the joints, then two small puffs with the two bolts |
| A part is taken off or scrapped | **Off** | It turns clear and is gone |
| Undo | **Back** | What was added turns clear and is gone; what comes back is solid at once |
| Refused | **Refused** | nothing |
| Saved, when the player asked for it | **Lid** | nothing |

## The effects

| Effect | How it looks | Length |
|---|---|---|
| **Clear shape** (preview) | Like thin smoked glass, the cold white of the player's lamps, pale dashed edges, **no shadow**, and the machine does not move on its suspension | while pointed at |
| **Dust** (mounting) | A few small flat puffs at the joint, dull as the floor, no higher than the part | at most 0.4 s |
| **Going** (Off, Undo) | The part turns clear and fades | under 0.5 s |

- The first and the third are the storyboard's, and so is the dust that has
  settled on a solid part. The puffs that lift when mounting are the addition of
  this plan.
- **No sparks, welding flash, smoke, falling pieces or soot:** nothing here may
  look like damage.
- No flashing, no new shadowed light, nothing over the whole screen. One preview
  at a time.
- The puffs never cover the part just mounted.
- One particle effect with a few settings serves every joint, and one material
  every clear shape.

## The sounds

| Cue | Takes | First source | If it does not convince |
|---|---|---|---|
| Offer | 2 | library: a light metal plate (`Light Metal Tank Impact`) | synthesis |
| Seat, light | 3 | library: a latch (`LatchDoor`, `Large Rusty Barrel Bolt Door Lock`) | synthesis |
| Seat, heavy | 3 | library: a thud and a ratchet (`Ratchet Mechanism`, `MechanicalRatchets`) | synthesis |
| Plate | 3 | synthesis for the thud, as the impacts; library for the two bolts (`Bolt`) | library for both |
| Off | 3 | library: a latch opening and a short drag (`Old Industrial Door Slide Latch`) | synthesis |
| Refused | 1 | synthesis: two dull knocks | library: a jammed lever |
| Back | 3 | library: a ratchet let go (`Ratchets-ChainHoist`) | synthesis |
| Lid | 1 | library: a toolbox closing (`TOOLBOX`) | synthesis |

- The names in brackets are of files found by listing what the owner's archives
  hold. **None was opened or heard**, and a name does not say that the sound
  fits.
- Recordings come first because the owner has found synthesised gun sounds not
  realistic; short knocks and thuds that were synthesised have been accepted
  (impacts and fuses, "Choices" in `projects/scrap-arena/audio/README.md`).
- 48 kHz, 16-bit mono WAV, not placed in space. Repeated cues change take and
  pitch a little; Refused and Lid stay the same.
- One cue at a time: a new one cuts the tail of the one before.
- Quieter than a hit in combat; the level is set by ear.
- The files go to the asset store, never to Git; the cut list and the recipes
  stay in `projects/scrap-arena/audio/`.
- **Mute.** The game starts muted and `M` turns the sound on. In Unreal both have
  to be built again, with the garage's cues under the same switch.

## Sources and licences

Proposals. **None is accepted or bought by this document.**

For the library sounds the question of use is settled: the owner stated on
2026-12-31 that they **may be used and may not be published**, and that no proof
of purchase will be added (`projects/scrap-arena/audio/README.md`, "Licences of
the library sounds"). The terms of sale of the owner's copies were not seen. A
build given to anyone holds the sounds inside the game's package, not as loose
files.

| Source | What it would be used for | Licence, as the README records it | What is needed |
|---|---|---|---|
| Synthesis in the repository | fallbacks, Refused, the thud of Plate | the repository's own | nothing |
| `industrialsoundeffectsbundle` (Stormwave Audio), in the README | latches, plates, ratchets | no published terms found: the owner's statement is the only basis | nothing |
| `mechanical` and `darkwaveandindustrialpulse`, in the owner's Audio Hero folder, **not yet recorded in the repository** | ratchets, toolbox, bolts | Audio Hero by the folder's name; the [EULA](https://www.audiohero.com/end-user-license-agreement/) the README cites for its other packs | record them in the README and in `library_sounds.json` with the first cut |
| `household`, **not yet recorded in the repository** | a latch | maker not checked: the archive is in the Audio Hero folder and in another collection | check the maker and record it before a cut is used; otherwise another latch |
| Free recordings under [CC0](https://creativecommons.org/publicdomain/zero/1.0/) | only if the above do not serve | CC0, checked file by file | a separate yes before any download |
| Fab's factory pack, its sounds | **not used** | they come from another site, for the demonstration only ([`fab-packs.md`](fab-packs.md)) | nothing |
| Third-party effect packs | **none** | | nothing |

## Order of work

| Step | What | Waits for | Size |
|---|---|---|---|
| 1 | Cut and synthesise the takes, on the computer, without an engine | the owner's yes to this plan | M |
| 2 | A listening page; the owner chooses, take by take | step 1 | S |
| 3 | The clear material and the dust, with a capture to judge them | the plan of the move, and a window on the computer | S |
| 4 | Wiring to the garage's events, and mute | the Unreal garage, with its slots, undo and saving | M |
| 5 | The checks below, then the owner's trial | steps 2 to 4 | S |

The move plan (#430) has the garage in its stage 4 and sound and effects in its
stage 6; steps 3 and 4 fit there, and the move plan decides when.

Sizes compare the steps with each other; they are not times. Sounds and effects
are `teo`'s, screens `lena`'s, the events the Unreal programmer's.

## Checks

G1 to G5 are in [`garage-feedback-cues.md`](garage-feedback-cues.md#how-to-check-it).
These add the effects. All **not verified**.

| Id | Pass when | By |
|---|---|---|
| G6 | The part just mounted is seen whole while the dust is there | capture |
| G7 | Undo is not taken for damage | a person |
| G8 | A clear shape is not taken for a mounted part, without colour | a person |
| G9 | Sound and screen change together: in a recording, at most 3 frames apart | recording |

The 3 frames are a proposal, as in the criteria proposed on #373.

## What was not checked

- No library file was opened or heard.
- Nothing was tried in Unreal, and its cost on either computer is not measured:
  there is no graphics budget yet ([`quality-and-budgets.md`](quality-and-budgets.md)).

## Open for the owner

The two questions in [`garage-feedback-cues.md`](garage-feedback-cues.md#open-for-the-owner)
stay open and are not repeated. Two more:

1. When a part is mounted: **A)** a little dust at the joint (recommended);
   **B)** nothing, the part just appears.
2. A background sound for the garage: **A)** none in the first version
   (recommended); **B)** a quiet one for each place, yard workshop and depot bay.
