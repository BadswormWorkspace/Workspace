# A side without tracks or wheels drags, and tracks move (#365)

Checks: `game/tests/test_one_side.gd`, headless, on a flat floor.

| What | Result |
|---|---|
| A tank without one track, W held for 2 s | turns 74 degrees towards the lost side, at 4.6 m/s instead of 7 |
| A vehicle without the wheels of one side, the same | turns 54 degrees, at 8.1 m/s instead of 14 |
| Backing up | pulls the other way |
| Standing | does not turn |
| A track that has stopped and is still on | drags as a lost one |
| One wheel left on each side; a better track on one side | straight |
| The tank told to turn where it stands | 49 degrees in 1 s either way, round the dead side, which moves 0.26 m; the other moves 2.21 m |
| A piece to collect, 20 m away in eight directions | reached in all: in 26 s at most by the tank and 13 s by the vehicle |
| An enemy tank without a track | goes up to 16 degrees off its way and turns back, and covers 27 m in 15 s, where a whole one covers 65 |
| The tracks | run as far as their own side goes: alike when it drives, opposite when it turns where it stands, not at all when stopped |

**Collecting with one side gone** (asked by vera, for the wheels to buy back): the
vehicle hardly turns away from the side it drags while it goes forwards. Whoever
only steers and accelerates circles a piece on that side. Backing up turns it
that way at once, and the driver of the check does so.

**Where the pull comes from** (`game/scripts/robots/side_pull.gd`): a push beside
the centre of mass turns a body by its distance from it times the mass over the
moment of inertia, for each metre driven. Both are read from the robot's cubes.
What is chosen is the share the ground lets through: 0.5 for tracks and 0.25 for
wheels, first values for the play test.

**The links** run in the shader, by up to half a link each way, and the model is
unchanged (`track_loop.gd`). Working them out takes about 70 ms, once, for the
first track the game builds.

Captures, 1280x720 (`game/tests/capture_one_side.gd`). The green marks are where
the robot was, every quarter of a second, with W held:

![The tank without its left track](../../../workspace/2026-12-25_scrap-arena/captures/one-side-tank.png)
![The vehicle without its left wheels](../../../workspace/2026-12-25_scrap-arena/captures/one-side-vehicle.png)
![A track, with its lighter links](../../../workspace/2026-12-25_scrap-arena/captures/one-side-track.png)

## Still open

- **The owner's trial:** does the pull feel right, and is a tank on one track
  still worth driving?
- A vehicle left with one rear wheel cannot steer, as before, and now goes round
  in a circle instead of straight on.
- The camera behind the player's own tank does not show its tracks. They are seen
  on enemies, or looking round.
- The road wheels do not turn: their discs are plain, so it would not show. Bolts
  or spokes would need a change to the model.
