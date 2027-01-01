# Scrap Arena garage: what the player sees and hears (#384)

**Status: a proposal.** Nothing here is built or approved, no sound was made and
nothing was run. It is about the interface of a fantasy video game.

It adds feedback to the flow for mounting and comparing modules that `lena`
wrote on #384. The screens are `lena`'s: this document says, for each thing the
player does, what changes on them and what sound goes with it. The words on
screen and their place are a proposal to agree with `lena`'s storyboard.

**In short.**

- Everything is understood **by looking**. The game starts muted, so a sound only
  repeats what the screen already says.
- A small set of cues, made of workshop sounds: a part seating, a latch, a plate,
  a jammed lever. No bells, no coins, no beeps, no music.
- **One press, one cue.** Pointing at an ordinary part is silent.

## What is already decided

| Decision | Source |
|---|---|
| One press mounts, and Undo reverses it | the owner, #384 |
| A part can be pinned to compare two that are not mounted | the owner, #384 |
| Undo covers every action of the visit, until leaving it | the owner, `direction.md` |
| The machine is changed only between fights | the owner, `direction.md` |
| Reinforcements are designed ones for now, and bring plates | the owner, #378 |
| A run left halfway is saved and resumed, built after the engine choice | the owner, `direction.md` |
| The game starts muted; `M` or the button turns the sound on | the owner, #262 |

## Rules for every cue

- **Screen first.** A result is shown in words, near what changed (the panel or
  the button), not over the machine. Better, worse and more are words, never
  colour alone. Text is English and at least 16 px at 900 lines.
- **No flashing.** What changed gets a steady outline that fades once.
- **On the press.** The cue starts on the same frame as the change on screen.
- **Short and dry**, so that ten actions in a row stay ten. A new cue cuts the
  tail of the one before.
- **Heavy, not bright**, as the owner asked of the game's sound, and metal that
  does not ring: a sound that recalled a bell was rejected (2026-12-30).
- **Under the fight.** Quieter than a hit in combat; the level is set by ear.
- **Muted with the rest.** The cues have a volume group of their own under the
  master one, so that `M` closes them too.

## The events

### Preview of a reinforcement or a plate

| Seen | Heard |
|---|---|
| The structure appears on the frame, see-through. The mount points it would open are outlined. The panel reads, first `Cost: 24 scrap, 30 -> 6`, then `Opens: 1 gun slot`, then mass, top speed, acceleration and centre of mass with `better`, `worse` or `more` | **Offer:** one light, dry touch of a plate against the frame |

- The cue plays when a reinforcement or a plate is first pointed at. It does not
  play again while the pointer stays, or when it comes straight back.
- Pointing at an ordinary part shows its ghost and the comparison, **with no
  sound**: the pointer crosses the list all the time.
- A plate that opens no mount point says what it changes instead. What each one
  opens, costs and weighs is not designed yet (#378).

### Not enough scrap

| Seen | Heard |
|---|---|
| The action looks off **before** it is pressed, and reads `Needs 24 scrap, you have 10: 14 missing`. On a press, the cost line is outlined once. The scrap figure and the machine do not change | **Refused:** two dull knocks of a jammed lever, the same pitch |

- The button looks off but still takes the press, to answer it. Pointing at it is
  silent.
- The same cue answers every refusal (`Does not fit here: …`, highest level).
  The words say why.

### Mounting a part

| Seen | Heard |
|---|---|
| The part is on the machine; the one taken off is back in the list; the button reads `Undo: mount Heavy cannon` | **Seat:** the part lands, then a latch. Two weights: light for a gun, a wheel or a front part; heavy for a turret or a ring, with a lower thud and a two-tooth ratchet |

The weight tells a big part from a small one without a sound for each module.

### Mounting a reinforcement or a plate

| Seen | Heard |
|---|---|
| The structure turns solid; new slots read `NEW`; the scrap figure goes from `30` to `6`; the button reads `Undo: build <name>` | **Plate:** a flat heavy thud, then two bolts driven home |

Paying has no sound of its own: the figure changes, and one press gives one cue.

### Undo

| Seen | Heard |
|---|---|
| The last action is reversed: machine, list and scrap go back together. What came back is outlined once. The button names the action before it, or `Undo: nothing yet` | **Back:** a ratchet let go, then a soft seat |

- The button names the action as a verb: `Undo: mount …`, `Undo: build …`,
  `take off`, `upgrade`, `scrap`, `buy back`.
- Whether Undo only goes one step for each press, or the screen also offers
  `Undo all`, is the owner's choice, asked in `lena`'s storyboard of #384 and
  not repeated here. Either way one press gives one **Back**.
- With nothing to undo the button looks off but still takes the press, which
  gets **Refused**, as for an action that costs too much.
- Leaving the workshop ends what Undo can reach. Starting the next fight stays a
  control apart from the ones above.

### Saving

Where saving sits on screen is **to be drawn**, and it is not decided whether the
player asks for it or the game does it. The feedback fits both:

| Event | Seen | Heard |
|---|---|---|
| Saved, asked by the player | `Saved`, by the control pressed, for a few seconds | **Lid:** one quiet latch closing |
| Saved by the game itself | A small `Saved` that does not move | nothing: it would sound all the time |
| Not saved | `Not saved: <reason>`, which stays until the player closes it | **Refused** |
| A run resumed | A line that says what was restored: machine, inventory, scrap | nothing |

A failed save is the one message that must not go away by itself.

## The sound set

| Cue | Used for | At most |
|---|---|---|
| Offer | a reinforcement or a plate pointed at | 0.2 s |
| Seat, light and heavy | mounting a part | 0.35 s, 0.5 s |
| Plate | mounting a reinforcement or a plate | 0.7 s |
| Off | taking a part off | 0.35 s |
| Refused | any refusal, a failed save | 0.25 s |
| Back | Undo | 0.4 s |
| Lid | a save the player asked for | 0.3 s |

- Buying back and upgrading use **Seat**; scrapping uses **Off**. No other cue.
- The lengths are proposals, to be judged by playing.
- The files would be synthesised in the repository or cut from libraries the
  owner has, kept in the asset store and never in Git, with source and licence in
  `projects/scrap-arena/audio/README.md`. None is made now.

## How to check it

All **not verified**: there is nothing to try yet.

| Id | Pass when | By |
|---|---|---|
| G1 | With the sound off, a person says after each action what happened and what the scrap was before and is now | a person |
| G2 | With the sound off, a refused action is understood: why, and how much scrap is missing | a person |
| G3 | With the sound on and without looking, mounting, a refusal and Undo are told apart | a person |
| G4 | Ten mounts and undos pressed quickly give one cue each, with no pile-up | recording |
| G5 | `M` silences every cue of the garage, and the game starts without them | test |

## What building it needs

After the freeze (#399), in the engine chosen. The workshop today reports a
design that changed and its end; refusals are only a line of text. The cues need
to be told: what was pointed at, mounted, taken off, bought, upgraded, scrapped,
refused and why, undone, saved, not saved. Undo, saving, slots and
reinforcements are themselves still to build.

## Open for the owner

1. Pointing at an ordinary part in the list: **A)** silent (recommended); **B)**
   a very soft tick.
2. The cues of the garage: **A)** workshop sounds, as above (recommended); **B)**
   cleaner interface sounds, less physical.
