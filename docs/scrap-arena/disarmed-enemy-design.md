# Scrap Arena: what a disarmed enemy does

Design for issue #154, 2026-12-31, by nora-game-designer. It changes no code:
the build is proposed at the end.

Each number is marked **data** (read from the game, cited), **measured**
(`projects/scrap-arena/evidence/opening-145.md`, PR #158), **worked out**
(arithmetic on data), **first value** (the game designer's call, changed by the
play test) or **owner** (decided by the owner, cited).

## The problem

An enemy that has lost every weapon keeps its distance, does nothing, and the
wave waits until the player destroys it. A bot that fires at random points of
the enemy spent 340 s against one harmless tank, to the time limit (measured).
There is no danger in it and nothing to decide.

## What the owner decided

On 2026-12-31, in nora-game-designer's chat, asked what an enemy without
weapons should do, the owner chose "Ti viene addosso" (it comes at you). The
question said that it charges and rams, that a blow at full speed is about 33
against the cannon's 45, that the vehicle can outrun it, and that **an enemy
that can no longer move counts as defeated**. The options refused were that
every disarmed enemy counts as defeated, and that it withdraws.

## The rule

An enemy is **disarmed** when no working weapon is left on it (data,
`get_weapons()` is empty): one below 60% of its cubes has stopped and is no
weapon (#289). An enemy whose weapon only has no line, or no arc, is not: it
looks for a place to fire from, as since #143.

### It can still move: it rams

1. **It warns.** It stops and shows its line along the ground towards the
   player for its type's telegraph time, 1.2 s for the siege tank (data,
   `telegraph_seconds`; first value to reuse it). Its body pulses in its colour
   too, and stays lit once the line locks, because from close the line is
   hidden (first value). The threat arrow shows too
   when it is out of view. No attack in this game comes unannounced.
2. **It charges.** It drives at the player at its full speed: 7 m/s for the
   siege tank (data, `track.tres`), and not the 80% it uses to hold its
   distance (first value). It goes on turning towards the player, at the 60
   degrees a second of its tracks (data, `module_type.gd`), so a sharp turn
   close to it dodges it.
3. **It hits by the rule the vehicle has** (data, `RamRule`): mass × closing
   speed × 0.0125, nothing below 4 m/s, and half the blow on its own cubes
   where it touched.
4. **It gives up a charge that is not working.** When the player is behind it
   or out of its sight, or when it has not come at least 1 m nearer in 1 s
   (first value), the charge is over, and the next one needs a new warning.
5. **It backs off 6 m, then warns again** (first value). Tracks reach 7 m/s in
   2 m (worked out from their 12 m/s², data), so 6 m is room for a full blow.

| Siege tank without its cannon | |
|---|---|
| Mass | 374.5 (worked out from the modules' cubes) |
| Blow at 7 m/s on a player who stands still | 33 (worked out) |
| The same, on its own front | 16 (worked out) |
| Blow of its cannon, for comparison | 45 (data, `heavy_cannon.tres`) |
| The vehicle's top speed | 14 m/s (data, `wheel.tres`) |

- **A charge takes no turn to attack** (first value). Only one enemy at a time
  fires (data, `Arena.MAX_ATTACKING_ENEMIES`), and a disarmed one must not
  silence the others.
- **It goes round buildings,** with the steering and the path search enemies
  have. A wall it touches takes no blow (first value).
- **The player's tank is as fast as it is,** 7 m/s, so it cannot run away. It
  has the cannon, and an enemy that comes close is the easier target.
- **The new speeds change this.** At the 13.9 m/s that `speeds-design.md` gives
  the siege tank, the same blow is 65 (worked out), more than its cannon. The
  speeds' build measures it again and asks for a new number.

### It cannot move: it is defeated

A disarmed enemy whose mobility is 0 (data, `get_mobility()`), such as a tank
without both tracks, counts as defeated at once (owner). Its core shuts down
and it comes apart as if shot in the core, so all the modules still mounted are
salvage ("How a machine dies" in `chains-and-materials-design.md`).

It holds for the leader too (first value): a leader with no weapon and no
tracks ends the run with a victory. The order does not matter, tracks first or
cannon first.

## A weapon that cannot turn is not disarmed

Added for #289 by nora-game-designer, 2027-01-01. An enemy whose turret ring has
stopped keeps a weapon that works, stuck at the angle it had. Its hull aims
instead. All of it is first values.

- **When:** it has a working weapon, the joint that carries it has stopped, and
  it can still move.
- **Where it could fire from** (in range, with a clear line), it stops and turns
  on the spot until the weapon points at its aim. The line is judged from the
  axis it turns about, not from the middle of its hull: beside a corner it would
  otherwise lose the line as it turns.
- **Anywhere else** it drives as any other does, hull first, and aims there.
- **During the warning** the hull follows the player until the aim locks, as the
  turret does, and then stands still. The warning keeps its length.
- **How fast:** its tracks' own rate, 60 degrees a second by the mobility left,
  against the ring's 90.
- **If it cannot move either,** it stays alive, fires at what crosses its
  weapon's arc, and is a still target. It does not count as defeated: that rule
  is the owner's for enemies without weapons.

## What it gives the player

- Taking the cannon off is a choice with a price. The danger gets smaller,
  comes closer, and can be dodged.
- There is a second way to finish an enemy, cannon and tracks, which leaves
  its core out of it. It is slower than the core for who knows where the core
  is, and open to who does not.
- A wave always moves towards its end.

## Build

One issue, medium: `RamRule` is applied by `PlayerRobot` alone today, and
enemies need it too.

**Accepted when**

- a disarmed siege tank warns, charges, hits, backs off and warns again, and no
  blow comes without a full warning before it;
- a disarmed one without mobility is defeated in the same step, its modules
  are salvage, and the wave clears if it was the last;
- the runs of `opening-145.md` that spent over 100 s with only disarmed enemies
  left no longer do. If one still does, because the tank cannot reach the
  player, it comes back to the game designer with the place where it happened;
- the headless suite passes, and the owner judges the charge in play.
