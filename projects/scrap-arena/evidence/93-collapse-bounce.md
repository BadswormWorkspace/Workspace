# Why falling parts bounce on each other in a collapse (#93)

Date: 2026-12-30. Godot 4.8, Jolt, 60 physics steps a second. Build `6e347b9`
of `concept/scrap-arena`; also `7fad0e0` of `31-final-fixes` (PR #63).

## Answer

The parts do bounce, and no elasticity is involved. It is an error of the
physics solver on a stack. That it needs something the engine keeps from the
landing step, and shrinks with more solver iterations, is measured; that this
something is the contact impulses is my reading, since I did not read Jolt's
source.

A building whose ground storey goes falls as a stack of separate parts that
touch. When the lowest part lands, the solver has one step to stop all of
them, and its iterations (10, the default) are too few for the stop to reach
the top. The next step starts from the contact impulses of the step before.
Those were huge, the solver does not take them back in time, and the parts are
thrown up. The taller the stack, the stronger the throw:

| | Workshop (two storeys) | Tower of the scale bench (ten storeys) |
| --- | --- | --- |
| Parts that fell | 30 | 94 |
| Fastest a part goes up | 2.68 m/s, one step after the landing step | 7.01 m/s, nine steps after |
| Highest climb from its lowest point | 0.39 m | 2.84 m |

The roof of the workshop, step by step: -9.04 m/s falling (step 58), -2.81
as the floor lands (59), +2.68 (60). In the tower the stop climbs through the
storeys: the roof slows from step 60, goes up from 64 and is fastest at 68.

Captures: chosen physics steps, numbered in each picture (58, 63, 70, 80, 95,
112, 140 and 170 for the tower; 58, 60, 64, 70, 76 and 90 for the workshop).
The red line is the roof at its lowest:

- `workspace/2026-12-25_scrap-arena/captures/93-bounce-tower.png`
- `workspace/2026-12-25_scrap-arena/captures/93-bounce-workshop.png`

## How it was measured

`game/tests/trace_collapse_bounce.gd` breaks the ground storey as
`--bench-collapse` does (workshop) or as the scale bench's collapse phase does
(tower, in a city with only its lot). It follows each part's speed, height and
contacts at every step. A run repeats exactly: a second run moves every part
the same. The runs with rendering move them the same as the headless ones.

From `projects/scrap-arena/game/`:

```
godot --headless --path . -s res://tests/trace_collapse_bounce.gd -- --of=tower --seconds=15 --csv=tower.csv
godot --path . --fixed-fps 60 --resolution 1280x720 -s res://tests/trace_collapse_bounce.gd -- --of=tower --seconds=4 --capture-dir=<folder> --capture-at=58,63,70,80,95,112,140,170
```

Each cell below gives the fastest a part goes up in the two seconds from the
landing, then the highest climb of the whole run.

| Run | Workshop | Tower |
| --- | --- | --- |
| As it is | 2.68 m/s, 0.39 m | 7.01 m/s, 2.84 m |
| Engine's memory of the contacts cleared after each landing step (`--forget=landing`) | 0.26 m/s, 0.04 m | 1.06 m/s, 2.42 m (see below) |
| The same, cleared after every other step instead (`--forget=falling`) | 2.45 m/s, 0.32 m | 7.59 m/s, 3.18 m |
| 20 solver iterations | 0.85 m/s, 0.05 m | 5.92 m/s, 2.00 m |
| 40 solver iterations | 0.14 m/s, 0.01 m | 4.42 m/s, 1.11 m |
| A `PhysicsMaterial` with bounce 0 on every part | same motion | same motion |

- **Clearing** takes the parts out of the physics space and puts them back,
  moving as they were.
- **The tower's 2.42 m without that memory** is one pillar, squeezed out from
  under a floor some three seconds after the landing, as the tower topples.
  The throw of the whole stack is gone.
- **Iterations** are a project setting, which the script does not change. For
  those rows only, a file `projects/scrap-arena/game/override.cfg`, next to
  `project.godot`, held this (40 for the other row). Git does not ignore it:
  delete it after the runs.

  ```
  [physics]

  jolt_physics_3d/simulation/velocity_steps=20
  ```

## The three hypotheses

**(a) Contacts between stacked parts without a `PhysicsMaterial`: half right.**
The bounce is born in those contacts, but the missing material is not the
cause: with a material of bounce 0 every part moves exactly the same.

**(b) Settled debris taking the support away: ruled out.** In neither collapse
does a part settle on `Layers.DEBRIS`. With every settled part put there on
purpose (`--all-debris`), every part moves exactly the same. A falling part
meets that layer too (`FallingPiece._fall_on_layers`).

**(c) `wake_what_rests_on` waking the parts above: ruled out.** It is not in
`concept/scrap-arena`, only in PR #63. On that build both collapses move every
part exactly the same, and nothing wakes. With half of the settled parts
destroyed (`--dig-at`), 8 parts of the workshop and 46 of the tower wake; none
goes up in the four steps from waking. They fall, and can then bounce as they
land, for the cause above.

## A fix that leaves D9 as it is: proposal

**Take from a falling part the upward speed over a small limit, after each
step.** Tried with 0.3 m/s (`--cap-up=0.3`):

| | As it is | With the limit |
| --- | --- | --- |
| Workshop, highest climb | 0.39 m | 0.07 m |
| Tower, highest climb | 2.84 m | 0.52 m |
| Tower, last part moving | 9.1 s | 3.8 s |

The rule of D9 stays: a falling part takes no damage from its own landing. But
a part that does not bounce does not fall and strike a second time, so what a
collapse does to robots and standing pieces can change.

Not tried: a part that a robot lifts or rams, which the limit must leave
alone; the damage dealt; the frame time.

Not proposed:

- **More iterations.** 40 still leave a climb of 1.11 m on the tower, and the
  setting is for the whole game. Its cost was not measured.
- **Clearing the contacts.** The tower sinks into itself, then topples.

If #87 lets parts break on landing, the stack that lands is another one, and
this has to be measured again.

## Limits

- Both collapses remove the whole ground storey at once. A building cut on one
  side by shots was not traced.
- The owner has not said in which scene the bounce was seen.
