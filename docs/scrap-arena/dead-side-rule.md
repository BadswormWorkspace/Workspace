# Scrap Arena: a side that drags, the rule and its numbers

Issues #365 and #399, 2027-01-02, by ilan-gameplay-programmer, asked by the producer. A document only: nothing was run
for it.

The rule is decided, and it was built only on a branch that is not merged (pull request #377). This page keeps it, so that
nobody needs that branch to know it. Everything is read at the tag `scrap-arena/rules-source` (`285d703`), which
is also the head of #377. Names are constants in `projects/scrap-arena/game/scripts/`.

Lengths are in metres, times in seconds, angles in degrees where the sign ° is written and in radians elsewhere.

## The rule

**With nothing left that drives it on one side, a machine on tracks or wheels drags that side, and pulls round towards
it.** The owner's words, on 2027-01-01, are in the [direction](../../projects/scrap-arena/direction.md), at "A machine that
loses one side's tracks or wheels". Of the tank: «Si comporta come se avesse un solo cingolo. quindi il lato senza
cingolo fa resistenza e l'altro si muove». Of the vehicle: «si la fisica e meccanica centrano».

| Decided by the owner | Read so by the producer | First values, by ilan, to be tried |
|---|---|---|
| a dead side drags and the other pushes; the same for tracks and wheels | it holds for the enemies too | every number in [the numbers](#the-numbers), and how an enemy copes |

- **A track that has stopped drags like one that is lost.** A wheel never stops: it is lost with its first cube.
- **One thing that works on each side is enough to go straight,** whatever its level. Grip takes up the difference.
- **With nothing that works on either side** there is no pull: the machine does not move at all.
- **Standing, it does not turn.** Backing up, it pulls the other way.
- It is worked out again each time the machine's cubes change.

## How hard it pulls

For each metre driven forwards, the machine turns by

> turn per metre = (push − centre) ÷ spread × share

| Term | What it is |
|---|---|
| push | where the push is across the machine: the mean of the middles of the parts that drive and work, weighed by thrust × level |
| centre | the centre of mass across the machine, from every cube still standing |
| spread | the moment of inertia about the vertical through the centre of mass, divided by the mass. Each cube counts for its mass × (distance² + 0.5² ÷ 6) |
| share | how much of the turn the ground lets through: see below |

Across is measured to the right, and the turn is positive to the left. A machine with any track takes the tracks' share.

**A part is on a side** if its middle is further than 0.25 from the middle of the core. One nearer drives both sides.

## The numbers

| What | Value | Name | In Unreal's `GameData.h` |
|---|---|---|---|
| Share for tracks: they skid round | 0.5 | `side_pull` `TRACKS_SHARE` | `TracksShare` |
| Share for wheels: they grip across | 0.25 | `side_pull` `WHEELS_SHARE` | `WheelsShare` |
| How near to the middle drives both sides | 0.25 m | `side_pull` `MIDDLE` | `Middle` |
| How far off its way an enemy tank lets itself be pulled | 15° | `enemy_robot` `SWAY_DEGREES` | no |
| It stops turning back when this near to where it aims | 2° | inside `_is_pulled_off` | no |
| Slower than this, a track is drawn standing | 0.02 m/s | `track_motion` `STANDING` | no |
| One link in this many is drawn lighter | 6 | `track_loop` `MARK_EVERY` | no |

## What each machine does with it

- **The vehicle** adds the turn to that of its steering: speed × (tan(steering angle) ÷ wheelbase + turn per metre). The
  script's note says that it can be held straight up to about 70% of the speed it has left.
- **The tank, driving,** turns by its speed along the hull × turn per metre, on the ground only.
- **The tank told to turn where it stands** swings round its dead side. Turning at ω radians a second, its middle also
  moves along the hull at ω × the distance to the dead side, never faster than its top speed times its mobility. The dead
  side is taken to be as far out as the push is, on the other side of the core.
- **An enemy tank** cannot hold its way, so it weaves:
  1. it drives, and lets itself be pulled;
  2. once 15° past its way on the side of the pull, or 45° off it on either side, it stops driving and turns to 15°
     on the **other** side of its way;
  3. within 2° of that, it drives again.

  It still reverses when the way to go is more than 110° behind it, and then the sides change over.

## Numbers to check a copy with

**Worked out** here from the parts' data, everything else whole. The two sides mirror each other.

| Machine, without its left side | Mass | Push | Centre | Spread | Turn per metre | Top speed |
|---|---|---|---|---|---|---|
| Tank, one track | 452.5 | 1.5 | 0.1392 | 4.4184 | 0.15399, or 8.82° | 4.64 |
| Vehicle, two wheels | 311.25 | 1.25 | 0.0351 | 3.7204 | 0.08164, or 4.68° | 8.10 |

**Measured** in the old game on a flat floor, in the evidence of #377 (`evidence/365-one-side.md` at the tag). Not
measured again.

| What | Result |
|---|---|
| Tank without a track, forward held for 2 s | turns 74° towards the lost side, at 4.6 m/s instead of 7 |
| Vehicle without one side's wheels, the same | turns 54°, at 8.1 m/s instead of 14 |
| Tank told to turn where it stands, 1 s | 49° either way; the dead side moves 0.26 m, the other 2.21 m |
| A piece to collect 20 m away, in eight directions | always reached: in 26 s at most by the tank, 13 s by the vehicle |
| Enemy tank without a track, in 15 s | goes up to 16° off its way, and covers 27 m; a whole one covers 65 |

The first two agree with the table above: speeding up at 12 and 7 m/s², the two machines drive 8.4 m and 11.5 m in the 2
seconds, which gives 74° and 54°.

## Tracks seen to run

The movement is part of the owner's report in #365; how it is drawn is ilan's.

- Each track runs at the speed of **its own side** over the ground: opposite ways when the tank turns where it stands. One
  that has stopped stands still and is dragged.
- The links run round four wheels, in the track's own space, as height, place along the track and radius:
  (0.56, 5.55, 0.37), (0.56, 0.45, 0.37), (0.3, 1.3, 0.26), (0.3, 4.7, 0.26). The radius goes to the middle of the
  links. From one link to the next there are 0.1609 m, and a track has 78.
- Links all alike hardly show that they move, and seem to run backwards when they pass fast. That is why one in six is
  lighter. The number has to divide the links of the track.

## Still open

- **The owner's trial:** does the pull feel right, and is a tank on one track still worth driving? No answer is recorded.
- A vehicle left with one rear wheel cannot steer, and goes round in a circle.
- The side away from the pull is hard to reach going forwards: whoever only steers and accelerates circles round a
  piece there. Backing up gets there.
