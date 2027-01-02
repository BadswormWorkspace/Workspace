# Unreal trial, window 3: cut, collect, mount

Part of the [trial](unreal-trial-proposal.md) the owner chose in #398: at most 60
minutes, and a stop at its end. A video game only. It took place on 2027-01-01,
from 18:45 to 19:10, after the owner's yes to this window and the producer's go.

## The round, as it is now

1. Drive to the siege tank. It stands still and does not shoot.
2. Shoot the ring under its turret. Turret and cannon come off in one piece, slide
   off the hull and end on the ground, with a green mark over them.
3. Drive close: they are collected. The cannon is kept. The turret has no place on
   the vehicle and gives 33 scrap, as the owner chose on 2027-01-01.
4. Stop on the blue ground and press E. Choose the gun's place, press 1: the cannon
   is mounted and the light gun goes back to the store. The list shows weight and
   speed now and with each part.
5. Drive again: 432.5 kg for 320, 11.65 m/s for 14, and a gun that fires only 8
   degrees to a side and 10 down.
6. Shoot the tank's core. Its parts fall apart and leave scrap, marked in yellow.

To play it, in a window agreed with the producer:

    pwsh projects/scrap-arena/unreal-lab/run.ps1 -Stage play

## Result

| What | How it was checked | |
|---|---|---|
| Criterion 6, salvage in its three cases: a working part is recovered, a stopped one is not, a destroyed one gives scrap | one test for each, with the numbers of the game's own test | passes |
| Shots take off what they take off in Godot | five series of shots on tank and vehicle, played in both; the cubes left in each part are compared after every shot | the same |
| The places on the vehicle | tests: cannon, glacis plate and ring fit and weigh what the slots plan (#395) says | passes |
| The whole round above | played by a script with the vehicle's own wheels and gun, by forces and by the formula; `tools/check-round.mjs` reads what it wrote | passes in both |
| Windows 1 and 2 | every scenario again, both ways | pass |
| Criterion 5, top speed with the cannon | the `cannon` scenario, and the figures after mounting it | passes |

**When Godot's side of the comparison was made:** on 2027-01-01 at 18:45, at the start of
this window, by playing a copy of the Godot game with no screen. New features in Godot were
already frozen, since 12:06; running it was not. The owner ended the work on Godot's tests
later that evening, and it has not been played again for this.

**No person has played the round.** Whether mounting the cannon is worth the trip is
for the owner's hands. Criterion 1, finishing it without help, waits for that too.

Every key was pressed once by a temporary probe inside the game, among them the
workshop's with two wheels missing. It is not in Git, so that is not reproducible.

## Found and corrected in the window

- **Broken cubes stopped two shots in three.** In the game nothing meets them but the
  ground. Now the same here: the ring goes with 33 shots, where it took 120 to 133.
- **The turret stayed on the hull, out of reach.** The game makes what lies on a
  standing machine slide off. That rule was missing.
- **dante's first limit for the fall was wrong.** It wanted the turret on the ground,
  and was written before the first run. It was replaced, after that run, by one from
  the tank's shape: at least 0.4 m of the ring's 0.5 m lower than it hung. In the last
  runs it is on the ground anyway.
- **A leftover of the ring can slide into the hole being dug and stop every shot at
  the core.** Kept: loose parts stop shots in Godot too. The script goes round to another side, as a
  player would.
- `run.ps1` called a passed run failed, because it met the word `failed` among the
  figures.

## Battered parts come back whole

Mounting a part builds the vehicle again from its list of parts, so those that had lost
cubes are whole. This is meant, and it is the game's rule: in the workshop every part still
on the machine is repaired for free, and one that was lost stays lost
(`docs/scrap-arena/baseline-rules.md`, on `concept/scrap-arena`; the owner confirmed it on 2027-01-01, in "fixed places on the
machine" of the [direction](../../projects/scrap-arena/direction.md)). In this window it
cannot be seen, since nothing takes cubes off the vehicle.

## What it does not do

- The tank does not move, aim or shoot, so nothing takes cubes off the vehicle. When
  something does, the correction of `FitHull` that window 2 asks for comes first.
- The workshop is a list of text over the yard: no undo, no comparison of two parts,
  no buying back of lost wheels, no unlocking.
- It opens whenever the vehicle stands on its ground. The owner's rule, only between
  one fight and the next (#414), needs fights.
- A shell's blast strikes the tank it lands on and nothing near it.
- Loose parts do not stop the vehicle, and no sound or effect marks a hit.
- The light gun and the cannon have almost the same shape and color, being plain
  cubes: on the vehicle only the figures tell them apart.
- Only the vehicle and only its gun, turret and front have places. The extra places
  for weapons wait for the design.
- Frame times are not measured.

The places come from the slots plan, which the owner has not approved as a whole yet.

Nothing here starts window 4, which needs its own go.
