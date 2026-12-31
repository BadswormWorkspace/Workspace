# The explosive shell tried before it is built (issue #235)

2026-12-31, development machine, Windows 11, Godot 4.8, headless. Source:
`cfe6bea` of `concept/scrap-arena`. No file of the game was changed. Every
number below is the outcome of this pass.

The question: can the explosion of `docs/scrap-arena/chains-plan.md` be built
alone, for the cannon's shell, before the damage kinds and the chains?

`explosive-shell-235/probe.gd` deals the shell's hit with the game's own
`take_hit` and its blast by the chains plan's rules (its D1 and D2) with
`damage_cell` inside `Building.batch`, on the kit's pieces. It runs from
`projects/scrap-arena/game/`:

```
<godot-4.8-console-exe> --headless --path . \
  -s <absolute path>/evidence/explosive-shell-235/probe.gd -- kinds=no|yes
```

`kinds=no` is the game as it is. `kinds=yes` doubles the blast on brick, as the
damage kinds will.

## What it needs

- **The chains: no.** The blast reads standing cubes and deals damage. Fuses,
  fires and links use it, not the other way round.
- **The damage kinds: no.** Only brick changes with them.

## One shell on the kit

At a cube's centre, and 0.2 m from it both ways ("corner").

| Piece | Without the kinds | With the kinds |
|---|---|---|
| `brick_wall`, centre | 5 cubes gone, 1.5 m wide and high | 7 cubes, 1.5 m |
| `brick_wall`, corner | 4 cubes gone, 1.0 m wide and high | 7 cubes, 1.5 m |
| `concrete_wall`, both | 1 cube | 1 cube |
| `steel_column`, both | cut | cut |
| `concrete_pillar`, both | 1 cube | 1 cube |
| `water_tower_leg`, both | 1 cube | 1 cube |

Shells needed to cut a column, beside today's shot of 45. The kinds change
none of them:

| Column | Shells, centre / corner | Today's shot, centre / corner |
|---|---|---|
| `steel_column` | 1 / 1 | 1 / 1 |
| `concrete_pillar` | 3 / 3 | 3 / 4 |
| `water_tower_leg` | 4 / 4 | 4 / 4 |

## A direct hit on a machine

One hit of 45, and the shell's two of 22.5 at the same point, on `tank.tres`
and `vehicle.tres`, from four sides at 1 m and 1.75 m of height. In all 16
cases the health lost and the number of cubes gone were the same. In 5 of them
some of the damage left over went to another cube at the same distance.

**Limits.** The blast is the plan's rule in a script, not the game's code. It
does not cover near misses, thrown parts, the look, the sound or frame time:
the plan's tasks do.
