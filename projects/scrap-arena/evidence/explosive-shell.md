# The tank's explosive shell (#243)

2026-12-31, development machine, Windows 11, Godot 4.8
(`4.8.stable.official.6b1d9928d`). Branch `243-explosive-shell`, from `65fe337`
of `concept/scrap-arena`. Plan: `docs/scrap-arena/explosive-shell-plan.md`.
Every number below is the outcome of the pass it stands in.

Headless commands run from `projects/scrap-arena/game/`, with the console
executable of Godot 4.8 as `godot`.

## The blast

`Explosion` is the rule, `Reaction` its numbers, `Reactor.blast_at` what it does
to a level. At the end of this task nothing in the game called it.

```
godot --headless --fixed-fps 60 --path . -s res://tests/test_blast.gd
```

- **`test_blast.gd` passes.** It was written first and failed on the missing
  classes. It counts the cubes a line crosses on its own, by sampling the line,
  and compares every cube's loss with that.
- **The whole suite passes,** 53 files of 53, at a fixed 60 frames a second with
  the runner of #244, which was not on this branch then.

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

## The cannon

Every shot of `heavy_cannon` is a hit of 22.5, then a blast of 22.5 at its
centre over 2 m that pushes loose bodies at 4 m/s. The numbers are the weapon's
data, so the player's tank, the siege tank and the leader fire the same shell.

```
godot --headless --fixed-fps 60 --path . -s res://tests/test_explosive_shell.gd
godot --headless --fixed-fps 60 --path . -s res://tests/test_cubes_split.gd
```

`test_explosive_shell.gd` was written first and failed on the missing members.
It passes, and so does the whole suite, 54 files of 54 at a fixed 60 frames a
second.

### Beside the trial of #235

One shell on a piece, and shells at one place until it is cut:

| | #235's script | In the game |
|---|---|---|
| Brick wall, a cube's centre | 5 cubes, 1.5 m wide and high | the same |
| Brick wall, towards a corner | 4 cubes, 1.0 m wide and high | the same |
| Steel column | cut by 1 | the same |
| Concrete pillar | cut by 3 | the same |
| Water tower leg | cut by 4 | the same |

A direct hit takes from the tank and the vehicle the health and the number of
cubes that one hit of 45 took, from four sides.

### Cut times

`_check_each_weapon_cuts_a_column` aims anew before each shot. Before is commit
`82709d4`, run in the same way:

| Column | Before | Shells |
|---|---|---|
| `concrete_pillar` | 3 | 3 |
| `water_tower_leg` | 4 | 3 |
| `catwalk_leg` | 5 | 5 |
| `steel_column` | 1 | 1 |

The water tower leg now takes one shot fewer than plan 1b's lower bound of 4,
which counted damage on one layer of cubes. The likely reason, not measured, is
that the blast also wears the layers beside it, and the shots that follow find
them worn. It is still within the
cannon's band of 2 to 4 shots. The catwalk leg was over the band already.

### Near misses

- A shell on the ground 1 m from the vehicle's side takes 6.5 from it. The plan
  worked out about 11. The distance counted is along the line to the machine's
  middle (the chains plan's rule), which from the ground is longer than 1 m.
- A tank that fires into a wall 1 m ahead of its muzzle takes 5.7. At 3 m it
  takes nothing.

### Checks rewritten

Both by the plan's Global Constraints, for D2:

- **`test_fire_signal.gd`**: the damage each projectile was made with is its hit
  and its blast. It compared the hit alone with the weapon's damage.
- **`test_cubes_split.gd`**, `_check_each_weapon_cuts_a_column`: each weapon
  fires its hit and its blast. It fired one hit of the whole damage.

### Its look

A blast now has a size: a shell's is drawn 0.4 as big as a barrel's, with the
sound and the shake in proportion. Up to 8 are drawn at once.
