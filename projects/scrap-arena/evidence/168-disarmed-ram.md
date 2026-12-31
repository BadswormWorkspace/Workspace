# A disarmed enemy charges and rams (#168)

Date: 2026-12-31, Godot 4.8, headless, on `168-disarmed-ram`. The table and the
first dodges were measured on `7b45ee7`; the rest on the commit that brought
the second charge's rule, the last one to change `ram_attack.gd`. It builds `docs/scrap-arena/disarmed-enemy-design.md`.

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

- Its whole body warns too (nora-game-designer, on the captures): 60% of its
  colour, 0.2 s on and 0.2 s off, then steady from the lock to the charge.
  With the line alone the warning was all but hidden at 12 m, between the
  player's vehicle and the tank's nose, and a second charge starts about there.
- While it warns it turns its hull towards the player, but for the last 0.4 s
  (`lock_seconds`), when its line turns solid.
- A charge is over, and needs a new warning, when the player is behind it, when
  it loses sight of the player, or when it has not come 1 m nearer in 1 s
  (nora-game-designer, after the second charge below was measured). A touch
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

### The second charge

`disarmed-168/second_charge.gd`: a player stands still across its way, is hit,
and drives off 0.5 s after the next warning starts, at which the enemy is 11 m
off. Forwards and in reverse, the enemy starting from 16, 22 and 26 m.

| | Vehicle | Tank |
|---|---|---|
| Over when not 0.1 m nearer in 1 s | no blow | a blow of 32.6 in 4 of 6 |
| The same, backing off 8 m | no blow | a blow in 3 of 6 |
| **Over when not 1 m nearer in 1 s, backing off 6 m (built)** | no blow | no blow |

The tank got out of the way each time. The enemy, as fast as it is, then
followed it for some 20 m, and struck it where a panel at the edge of the yard
stopped it. Now that charge is over after 2.5 s. In reverse, the slower way,
the vehicle is touched without a blow in 2 of 6.

A player who stands still is hit by the first charge from 9 m to 34 m, at 6.8
to 7.0 m/s. **From 7 and 8 m it is not:** the cannon the enemy has just lost
lies wedged between the two, and it takes three to five charges, 10 to 17 s
(7 to 9 s with the 0.1 m). Backing off leaves 11 m, so only a disarming at
close quarters meets this.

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
| circle, tank, sweep, seed 2 | 340 s | 7.6 s |

Of all the runs with the sweeping aim, `circle`, both designs, seeds 1 to 5,
the longest stretch is 86.6 s, with the tank and seed 1. That run reaches the
400 s limit, 146 s of it with only disarmed enemies left; no other does. With
the 0.1 m the longest was 64.6 s, and none reached the limit.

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
- The body's light: two pulses, steady once locked, none for a shot, and out on
  the modules knocked off it.
- The headless suite: every file exits 0, no script error.

## Captures

`168-charge-warning.png`, in the Scrap Arena card's `captures/`: on a pulse
(above) and locked, at 12 m, at the second warning of a charge that struck and
backed off (13 m), and at 20 m. They were taken with #144's build merged in, for
its ring: it still reads over the lit hull.

## Not done yet

- The owner judges the charge in play.
- Frame time not measured. While it looks for a way, a disarmed enemy makes one
  ray and one shape cast a tick.
