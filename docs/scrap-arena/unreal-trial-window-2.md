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

## The limits, and when each was set

Criteria 2, 3 and 5 have their numbers in the proposal. Criterion 4 has none there:
every number for it below is dante's. Git cannot show the order, because the checker
and the first results came in with the same commit, `46a8cddf`.

| Limit in `tools/check.mjs`, by forces | Set |
|---|---|
| whole: top speed, time to it, metres to stop and degrees turned within 10% of Godot's run | proposal (criteria 2 and 5) |
| at rest under 0.05 m/s for 10 s | proposal (criterion 3) |
| one side gone: at least 15 degrees to that side, top speed at least half the game's and at most 10% above it | before the first run in Unreal, but after seeing the small body simulation |
| held the other way: at least 3 degrees that way and 3 m | the same |
| no wheels: at most 0.5 m; whole: height within 5 cm; a wall: at most 15 cm into it | the same |
| metres gone in a turn within 10%; with a side gone, metres forwards and backwards at least half the game's | after the first runs, from the review |
| leaning at most 15 degrees; at most 30 cm lower with a side gone; thrown at most 1 m off a wall | after the first runs, from the review |
| in `wall-away` it may pass beside the wall | after a run failed there |

Dante keeps the later ones. All but the last make the check stricter, and no value of
the driving was changed to meet them. The last one did turn a failure into a pass: that scenario is
there for a fault of the formula, and by forces the vehicle takes another path.
They are not first values, and a later window may not loosen them to pass.

## Result

**Criteria 2, 3 and 5 pass by script. Criterion 4 is open.** Its scripted run passes,
but only a floor: it pulls to the side without wheels by 15 degrees or more,
and can be held. It is not within 10% of the game, nor near it: 39 degrees against 85 passes. So the
pass does not say that the pull is good. The owner decides that by driving, and has
not driven it yet.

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
  correction: below 30 it all went in slow motion, as if no frame counted for more than
  1/30 of a second. That is what our runs showed, not a passage of the engine's code.
- Every key was pressed by a temporary probe inside the game, several at once too:
  losing wheels, changing cannon, starting again and changing the way of driving,
  while moving. No error. The same runs exercise the formula below and above 60
  frames a second. **Not reproducible:** the probe is not in Git, and this and the
  frame rates above were measured once.
- By forces it stops at a wall and does not go through.
- It turns round its rear wheels, as a vehicle on four wheels does; the game's
  formula turns it round its middle. In a turn it therefore ends up to 2 m from
  where the game would put it, though it turns as much and goes as far.

What these figures do not say:

- **The pull is partly a rule.** In the small body simulation, dragging the hull alone
  turns it 13 to 17 degrees, less than the game wants, so half of the game's own
  pull is added to the tyres.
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
can give 0.12 (measured once, by putting the old code back). That is now the scenario `wall-flat`, and the checker refuses such a
gain. The old code fails it and the new one passes. The fault was real and small.

The same search found a second one, in the new code too: turning away from the wall
it just touches, a corner went 6 cm into it: a move that leads away from a wall was not
stopped by it, as our runs showed. Corrected, and now the scenario `wall-away`. By forces the
vehicle passes beside the wall there, for the reason above, and that is accepted.

## For the next window

When shots start to take cubes off the hull, `FitHull` will change the box of a
moving body: it must then use the body's present place, not the last one drawn, and
change `HullOffset` under the lock. Losing wheels never does this.

Nothing here starts window 3, which needs its own go. First someone should drive:

    pwsh projects/scrap-arena/unreal-lab/run.ps1 -Stage play
