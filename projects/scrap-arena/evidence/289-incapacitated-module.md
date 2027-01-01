# A module below 60% of its cubes stops (#289)

2027-01-01, development machine, Windows 11, Godot 4.8, headless at a fixed 60
frames a second. Branch `289-incapacitated-module`, with `b0a0fe7` of
`concept/scrap-arena` merged in. Every number below is the outcome of this pass.

## What was built

- **A module works or it does not** (`RobotModule.works`): at 60% of its cubes
  and over it has its whole function, below it none. `damaged_function`, the
  half rate, is gone. The state keeps its name in the code, `DAMAGED`.
- **Weapons:** `get_weapons()` lists only those that work, so a stopped one does
  not fire, and neither the HUD's "Weapons" nor the enemies count it.
- **Joints** that have stopped stay at the angle they had. **Tracks** that have
  stopped give no thrust.
- **The status line** says "stopped" where it said "damaged".
- **An enemy whose turret ring has stopped aims with its hull**, by the rule
  nora-game-designer gave for this issue (`disarmed-enemy-design.md`).

It still holds its neighbours, as before.

## The cases tried

`test_stopped_module.gd`, on the game's machines in the district. On the code
before, its checks on stopped modules fail.

```
godot --headless --fixed-fps 60 --path . -s res://tests/test_stopped_module.gd
```

| What has stopped | The player | An enemy siege tank |
|---|---|---|
| Its only weapon | does not fire; "Weapons 0" | is disarmed: warns, and rams after 3.8 s |
| The same, half a second into the warning of a shot | | does not fire it |
| One track of two | mobility 0.63, from 1.00 | |
| Both tracks | stands still, does not turn, still fires | the same |
| Its weapon and both tracks | alive, and can do nothing | is defeated at once |
| The turret ring | the gun fires only where the turret points | turns its hull to aim, and fires |
| The turret ring and both tracks | | alive, fires only at what crosses its arc |

**A wheel never just stops.** Each of its 5 cubes is a section of its own, so it
comes off with the first one lost. Tracks, guns and turret rings can stop.

**The player's tank can be left alive with nothing that works,** its gun and both
tracks stopped. It then waits for the enemies or for R. Nothing in the rules ends
the run there. That is for the owner and the game designer.

## The enemy that turns its hull

The turret stopped 15, 45, 90 degrees to either side and at 180, a player who
stands still 22 m away:

- It fires in every case, after 4.2 s at most, and no shot comes without its
  whole warning.
- It turns where it stands, at 60 degrees a second, and not once the aim has
  locked.

A wall 8 m wide between the two, at 25 places half a metre apart, 40 s each:

| Turret | Places it never fired from | Latest first shot |
|---|---|---|
| whole | none | 8.0 s |
| 15, 45, -45, 90, -90, 180 degrees | none | 9.2 to 11.1 s |

The first version stood still for good at two of 20 such places. It looked at the
player from the middle of its hull, and that is off the axis it turns about, so
beside a corner one saw the player and the other did not. It now looks from the
axis when its hull aims, and a check has that place.

**A player who drives** past, one minute for each angle: 8 to 10 shots. There is
no target for this yet.

## Checks rewritten

- **`test_stage2b.gd`** measured the half rate: a damaged cannon now does not
  fire, a damaged leg does not drive, and the status line says "stopped".
- **`test_m2_stage3b.gd`:** the check is the same, its text now says that the tank
  drives on the other track.

The whole suite passes, 58 files of 58.

## Not measured

How often the player is left without weapons or unable to move in a run, which
the owner's partner asked to check in the play test. No window was opened: the
look of a stopped module, darker cubes, has not changed.
