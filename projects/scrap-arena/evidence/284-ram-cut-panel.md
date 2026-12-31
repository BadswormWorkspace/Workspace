# Ramming a wall cut along its foot (#284)

Date: 2026-12-31. Godot 4.8, headless. Branch `284-ram-cut-panel`. Not looked at
on screen.

A brick panel whose foot was shot away settles upright, loose, and a ram only
dug it. Following nora-game-designer's two answers on the issue:

- **A loose part gives way** when it weighs at most a quarter of the vehicle and
  stands more than twice as high as its thinner side. In the open it goes over
  whole, as a light prop does.
- **One that something standing holds up breaks where the vehicle meets it.**
  Something counts as holding it within 0.5 m ahead: a wall, a pillar, a settled
  part or a robot. The part is not thrown. The cubes the vehicle would meet go
  just before it moves, and the rest stays or falls by the rules the game has.
- **The price is a light prop's, paid once,** on the mass of the whole part.

## The square yard's east run

The panel of the issue, cut along its foot, on the yard borrowed from PR #264,
W held:

| Ram | Vehicle | Panel's cubes left |
|---|---|---|
| 3.0 m/s at the start | stopped, no ram | 64 of 64 |
| 5.0 m/s | past it after 1.0 s | 32 of 64 |
| 6.1 m/s | past it after 0.9 s | 32 of 64 |
| 12.5 m/s | past it after 0.6 s | 32 of 64 |

At no step was the vehicle inside a cube of the panel, by more than 0.05 m. Each
run has one ram, and no other piece of the run lost health.

## Checks

`tests/test_cubes_falling.gd`:

- in the open: over and whole at 4.5 m/s; not at 3.5; not just over the quarter;
  not when it lies flat;
- held by two concrete pillars, at 4.4, 5.6 and 12.3 m/s: past it, never inside a
  cube, one ram, 0.72 to 0.73 of the speed kept (0.74 worked out), pillars whole,
  half the wall left. Without the rule for a held part the vehicle was inside up
  to 30 cubes, and the pillars lost some of theirs;
- the same at 3.5 m/s: it stops, and nothing breaks.

The whole suite passes, 53 files of 53.

## To know

- The engine takes boxes 0.02 m apart as meeting. Counting those, the hole grew by
  a cube all round and the top of the wall came down on the vehicle; cubes only
  touched are now left alone.
- A light prop held up by a wall still lets the vehicle through it, as before:
  the rule here is for parts of buildings.
