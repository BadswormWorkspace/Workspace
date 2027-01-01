# Unreal trial, window 2: driving by forces

Part of the [trial](unreal-trial-proposal.md) the owner chose in #398: at most 60
minutes, and a stop at its end. A video game only. It took place on 2027-01-01,
after the producer's go, and began by proving the corrections to
[window 1](unreal-trial-window-1-plan.md).

## How it drives

The hull is one loose Chaos body. Our own code pushes it, 120 times a second,
whatever the frame rate:

- **Springs.** Each wheel stands on the ground under it with a spring and a damper.
  Where wheels are missing the machine leans until its hull touches the ground.
- **Tyres.** Together the working wheels give the acceleration the game's rule asks
  for, each by the load on it, and hold the machine from sliding sideways. The
  steering angle and its limits are the game's.
- **The hull drags** where it touches, with Chaos's own friction.

The forces are in `Rules/WheelForces.cpp`, plain C++ without Unreal, tested in
seconds with a small body simulation. The formula of window 1 is still there: F
changes between the two while playing, and `run.ps1 -Drive` chooses for scripts.

Limits of `tools/check.mjs` (`byForces`), fixed before the first run in Unreal:
criteria 2 and 5 within 10% of the game's figures; at rest under 0.05 m/s; with one
side gone at least 15 degrees to that side in the run, with at least half the
game's speed; held the other way, at least 3 degrees that way.

A review during the window showed broken vehicles that would still pass. Added then,
after the first runs: how far it goes in a turn (10%), after losing a side and
backwards (half the game's), its lean (15 degrees), its height without wheels, and
how far a wall may throw it (1 m).

## Result

**Criteria 2 to 5 pass by script. The owner has not driven it yet**, and criterion 4
asks for that too.

| Criterion | Godot | By forces in Unreal |
|---|---|---|
| top speed | 14.0 m/s | 14.0 m/s |
| seconds to 95% of it | 1.92 | 1.92 |
| metres to stop | 4.34 | 4.36 |
| two seconds to the left, then to the right | 63.9° and 60.4° | 61.5° and 56.2° |
| still for 10 s, whole or without wheels | 0 | 0 m/s |
| left side gone, full throttle | 54° to the left | 38° to the left |
| the same, steering right | 9.5° to the right | 9.7° to the right |
| left side lost at full speed | 85° to the left | 39° to the left |
| top speed with the heavy cannon | 11.65 m/s | 11.67 m/s |

Also seen or measured:

- At 12, 25 and about 145 frames a second it speeds up the same. This needed a
  correction: Unreal gives the physics at most 1/30 of a second a frame, so below
  30 it all went in slow motion.
- Every key was pressed by a temporary probe inside the game, several at once too:
  losing wheels, changing cannon, starting again and changing the way of driving,
  while moving. No error. The same runs exercise the formula below and above 60
  frames a second. The probe is not in Git: these were single measurements.
- By forces it stops at a wall and does not go through.
- It turns round its rear wheels, as a vehicle on four wheels does; the game's
  formula turns it round its middle. In a turn it therefore ends up to 2 m from
  where the game would put it, though it turns as much and goes as far.

What these figures do not say:

- **The pull is partly a rule.** In the small body simulation, dragging the
  hull alone turns it 13 to 17 degrees, less than the game wants, so half of the game's own pull is added to the tyres.
  It still pulls less than in Godot. The owner's hands decide whether it is enough.
- **It is not a real car.** The game brakes at 22 m/s², more than real tyres hold.
  Ours hold three times their load, and push near the height of the centre of mass,
  or it would fall on its nose.
- The ground is flat. Slopes, steps, ramming and falling over are not tried.
- Some runs repeat to the last digit written and some differ by micrometres.
- At rest only movement over the ground is measured, not rocking on the spot.
- Frame times are not measured.

## The corrections to window 1

All scenarios by the formula pass again with the corrected code. The old code for
walls **also passed** the scenarios written to catch it, `wall` and `wall-turn`: they
proved nothing about the fault. Looking further, a turn into the wall while still
speeding up shows it: the old code gains 0.32 m/s in one frame, where the engine
can give 0.12. That is now the scenario `wall-flat`, and the checker refuses such a
gain. The old code fails it and the new one passes. The fault was real and small.

The same search found a second one, in the new code too: turning away from the wall
it just touches, a corner went 6 cm into it. Unreal overlooks an overlap when the
move leads out of it. Corrected, and now the scenario `wall-away`. By forces the
vehicle passes beside the wall there, for the reason above, and that is accepted.

## For the next window

When shots start to take cubes off the hull, `FitHull` will change the box of a
moving body: it must then use the body's present place, not the last one drawn, and
change `HullOffset` under the lock. Losing wheels never does this.

Nothing here starts window 3, which needs its own go. First someone should drive:

    pwsh projects/scrap-arena/unreal-lab/run.ps1 -Stage play
