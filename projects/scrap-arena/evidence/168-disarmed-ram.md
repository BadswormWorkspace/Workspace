# A disarmed enemy charges and rams (#168)

Date: 2026-12-31, Godot 4.8, headless, on `7b45ee7` of `168-disarmed-ram`. It
builds `docs/scrap-arena/disarmed-enemy-design.md`.

## What changed

- An enemy with no weapon left finds a straight way to the player as wide as
  its hull, warns for its type's telegraph time, charges at its full speed,
  backs off 6 m and warns again (`game/scripts/enemies/ram_attack.gd`). Its
  blow is the vehicle's rule, `RamRule`.
- One that cannot move either is defeated in the same step, as if shot in the
  core. That holds for the leader.
- **No robot is carried by a loose piece any more** (`RobotBody._ready`). A
  tank that drove over the cannon it had lost dragged it along, was carried by
  it, and went faster at each step: 58 m/s measured, at a top speed of 7. It
  held for every robot, the player's too.

Where the design left room:

- While it warns it turns its hull towards the player, but for the last 0.4 s
  (`lock_seconds`), when its line turns solid.
- A charge is over, and needs a new warning, when the player is behind it, when
  it loses sight of the player, or when it comes no nearer for 1 s. A touch
  slower than 4 m/s gives no blow, and it backs off all the same.
- It rams the player only. Fences, props and other enemies are in its way, as
  they are for an armed enemy.
- With `--hold-fire` it does not charge.

## Measured

| | |
|---|---|
| Mass without its cannon | 374.5 |
| Blow at 7 m/s on a player who stands still | 32.8 |
| Its own share | 16.4 |
| Head-on, the vehicle at speed: the vehicle's blow, the tank's | 74.2, 32.4 |

A player who stands still and drives off across its way is hit when it is 11 m
off, touched without a blow at 13 m, and gets away from 15 m on with the
vehicle. With the tank it is the same but for one run, from 19 m, which ended
in a blow later in the same charge.

## Played by a bot

`disarmed-168/disarmed_bot.gd` is the bot of `opening-145.md`, and counts how
long only disarmed enemies are left. From `projects/scrap-arena`:

```
godot --headless --fixed-fps 60 --path game -s <absolute path>/evidence/disarmed-168/disarmed_bot.gd -- \
  policy=<policy> design=<design> aim=<aim> seed=<seed> limit=400
```

| Run | Before (`opening-145.md`) | Now, longest stretch |
|---|---|---|
| stand, vehicle, center, seed 1 | 390 s | 12.6 s |
| circle, tank, sweep, seed 2 | 340 s | 64.6 s |

Of all the runs with the sweeping aim, `circle`, both designs, seeds 1 to 5,
the longest stretch is that one. None reached the 400 s limit.

With the aim at the core, `circle` and `dodge`, both designs, three runs of
four are won. `circle` with the tank was won before, with 8 of its core left,
and is now lost in the final wave. No enemy is disarmed in that run: with loose
pieces carrying robots again, and nothing else changed, it is won as before.

## Checks

- `game/tests/test_disarmed_enemy.gd`: the warning before each blow, the speed,
  the blow, the backing off, a dodge, the way round buildings, a player walled
  in, the turn to attack, hold fire, and the defeat in both orders.
- `game/tests/test_stage4.gd`: a disarmed enemy on legs charges too. Until now
  the test asked that it did nothing.
- The headless suite: every file exits 0.

## Not done yet

- The line of the warning has not been seen drawn: captures after 07:00.
- The owner judges the charge in play.
- Frame time not measured. While it looks for a way, a disarmed enemy makes one
  ray and one shape cast a tick.
