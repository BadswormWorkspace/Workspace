# The tank's explosive shell (#243)

2026-12-31, development machine, Windows 11, Godot 4.8
(`4.8.stable.official.6b1d9928d`). Branch `243-explosive-shell`, from `65fe337`
of `concept/scrap-arena`. Plan: `docs/scrap-arena/explosive-shell-plan.md`.
Every number below is the outcome of the pass it stands in.

Headless commands run from `projects/scrap-arena/game/`, with the console
executable of Godot 4.8 as `godot`.

## The blast

`Explosion` is the rule, `Reaction` its numbers, `Reactor.blast_at` what it does
to a level. Nothing in the game calls it yet.

```
godot --headless --fixed-fps 60 --path . -s res://tests/test_blast.gd
```

- **`test_blast.gd` passes.** It was written first and failed on the missing
  classes. It counts the cubes a line crosses on its own, by sampling the line,
  and compares every cube's loss with that.
- **The whole suite passes,** 53 files of 53, at a fixed 60 frames a second with
  the runner of #244, which is not on this branch yet.

Three things the plan left open, as built:

- **A loose body is pushed by where its centre of mass is.** A big slab whose
  edge alone is in the radius is not pushed; its cubes there are damaged.
- **The push is added to the speed the engine has,** not applied as an impulse.
  A part that splits off in the same batch then flies off with it.
- **A line that runs exactly between two cubes crosses neither,** as the plan's
  rule says (a cube only touched does not count). It needs the line within 1 mm
  of the seam all the way, so it takes a robot, the wall and the shell on the
  same line of the grid. The first staging of the check behind a wall was such a
  case, and was moved.
