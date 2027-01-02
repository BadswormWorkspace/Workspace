# Scrap Arena: how the engine and the tracks sound, the rule and its numbers

Issues #348 and #399, 2027-01-02, by ilan-gameplay-programmer, asked by the producer. A document only: nothing was run
or listened to for it.

The sound of a tank's engine and tracks was built by teo-audio-vfx on a branch that is not merged (pull request #361).
This page keeps how the sound follows the driving, and how the chosen loops are made, so that nobody needs that branch to
know them. Everything is read at its head, `a3006844`. Names are constants of
`projects/scrap-arena/game/scripts/effects/drive_sounds.gd` there.

No sound file is here or in the repository: they are in the asset store.

## What is decided

| What | Who and where |
|---|---|
| The engine and the tracks are heard, for the enemies' tanks too | the owner, 2027-01-01: issue #348 and the [direction](../../projects/scrap-arena/direction.md) |
| Tracks B are chosen; engine B is accepted, idling and under load, as engine A is. All as files | the owner, 2027-01-01: the direction, "The first versions, heard one file at a time" and "The versions chosen for the tank" |
| Every number below | first values, by teo-audio-vfx. **Nobody has recorded hearing them in the game** |

The vehicle has no such sound here. That it has a truck's engine in the first scene is a later answer, in the direction
too (issue #485), and it has no numbers on this page.

## The rule

- **Every machine on tracks has three loops where it stands:** the engine idling, the engine under load, the tracks. A
  machine on wheels has none.
- **Motion,** from 0 to 1, is how fast the tracks go. It is the greater of:
  - the speed over the ground ÷ the top speed of its tracks, which is not lowered by damage;
  - 0.6 × how fast the hull turns ÷ how fast it can turn. So a tank that turns where it stands is heard.
- **Load,** from 0 to 1, is how hard the engine works: motion + 0.4 × the acceleration ÷ the full acceleration. Slowing
  down adds nothing.
- **Neither jumps.** Load rises by up to 2.5 a second and falls by up to 1.2: an engine takes its revs up faster than it
  lets them go. Motion changes by up to 5 a second, either way.
- **The engine goes from one loop to the other at equal power:** idle × cos(load × 90°), load × sin(load × 90°), so the two are
  never both full or both low. Both loops have the same pitch, which rises with the load.
- **The tracks** are as loud as 3 × motion, 1 at most: they are at full level from a third of full motion. Their pitch
  goes on rising with it.
- **A destroyed machine falls silent at once,** and for good.
- Each loop starts at a point chosen by chance, and each machine has its own pitch, a little off, so that two do not beat
  as one.

## The numbers

| What | Value | Name |
|---|---|---|
| Level of the engine | -9 dB | `ENGINE_DB` |
| Level of the tracks | -11 dB | `TRACKS_DB` |
| Full level within | 12 m | `UNIT_SIZE` |
| Heard up to | 120 m | `MAX_DISTANCE` |
| Pitch of the engine, no load to full | 0.9 to 1.25 | `ENGINE_PITCH` |
| Pitch of the tracks, slowest to fastest | 0.6 to 1.15 | `TRACKS_PITCH` |
| Load rises, a second | 2.5 | `LOAD_RISE` |
| Load falls, a second | 1.2 | `LOAD_FALL` |
| Motion changes, a second | 5 | `MOTION_CHANGE` |
| Turning on the spot as fast as it can, as a share of full motion | 0.6 | `TURN_MOTION` |
| What full acceleration adds to the load | 0.4 | `PULL` |
| Tracks reach full level at | a third of full motion | `motion * 3.0`, inside `_drive` |
| Each machine's own pitch, by chance | 0.96 to 1.04 | inside `follow` |

The levels are of loops already made [as loud for the ear](#how-the-chosen-loops-are-made) as written below. Other loops,
or the same ones brought to another level, need other numbers.

**What it gives** (worked out): with the tank at top speed and not speeding up, motion and load are both 1. Only the load's
loop is heard, at 1.25 of its pitch, with the tracks at 1.15. Turning on the spot at the full rate, motion and load are
0.6: the idle is at 0.59 of its gain, the load at 0.81, the engine's pitch is 1.11 and the tracks' 0.93, at full level.

**To choose between versions** the old game had a key, **B**, that changed version, and a label with its name. Every start
was on version B, and a restart kept the choice. With the version chosen, neither is needed.

## How the chosen loops are made

From `audio/build_engine.py` at `a3006844`. Version B is a real tank, a Leopard 2A5, from a video of the U.S. Army in
the public domain, `dvids_525613`. Its address and licence are in `audio/README.md` on the same branch. The file
downloaded has the sha256 `bd2df10ddd2444f281424e63a7e7dadb7a9e471adcfa1185df0b3304903004a0`. Only its sound is used, at
48 kHz on one channel.

| Loop | Starts at | Lasts | Filter | Level for the ear |
|---|---|---|---|---|
| idle | 29.2 s | 3.8 s | the low end raised: + 1.5 × what is between 40 and 160 Hz | -24 dB |
| load | 41.6 s | 4.2 s | the same | -20 dB |
| tracks | 34.0 s | 6.0 s | only what is above 600 Hz | -22 dB |

In this order:

1. **Steadied:** divided by its own level over half a second, and by no less than a fifth of the middle value of that level.
   A recorded vehicle comes and goes; a loop must not.
2. **Cut and closed:** the last 0.4 s blend, at equal power, into the 0.4 s that come before the start.
3. **Filtered** as it plays, round and round, so that the ends still meet.
4. **Levelled** by its loudest 0.4 s, measured above 150 Hz, and marked as a loop from its first sample to its last.

The recipes of versions A (computed) and C (a truck and a chain, from libraries whose files may not be published)
were not chosen for the tank, and are not copied here.

## Still open

- **The owner has not chosen by playing,** which the definition of done of #348 asks for. The choice recorded is of files.
- Whether these levels sit well under the guns, in Unreal: never heard there.
- How many machines may sound at once: there is no limit here.
