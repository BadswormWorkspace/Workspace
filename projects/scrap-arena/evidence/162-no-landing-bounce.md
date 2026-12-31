# A landing no longer throws a part up (#162)

Date: 2026-12-31, Godot 4.8, headless, on the commit of
`162-no-landing-bounce` that brings this note. "Before" is `e249eea` of
`concept/scrap-arena`. It builds D9c of
`docs/scrap-arena/landing-damage-design.md`; why parts bounce is in
`93-collapse-bounce.md`.

## What changed

After each physics step a falling part keeps at most 0.3 m/s of upward speed
(`FallingPiece.MAX_REBOUND`), but for what the game gave it:

- **Knocked over by a ram, or struck by a shot:** the upward speed of that push,
  less what gravity has taken since (`FallingPiece.sent_up`). A blast will say
  so the same way; nothing in the game explodes yet.
- **Touched by a robot that moves:** up to the speed the robot moves at there.
- **Touching another part that was sent up:** up to that part's speed, so a
  stack goes up together.
- **Held on a robot:** no limit.

Two choices where the design left room. A part that has lost its push to what
it struck does not get it back. And a part that turns, cut in two while it
falls, gives its rising half no push: that half keeps 0.3 m/s at most too.

## The bounce

`trace_collapse_bounce.gd`, 15 s:

| Highest climb | Before (`93-collapse-bounce.md`) | Now |
| --- | --- | --- |
| Workshop | 0.39 m | 0.07 m |
| Tower | 2.84 m | 0.52 m |

They are the design's values. The tower's last part stops after 3.8 s, the
workshop's after 4.1 s. The tower climbs a little more or less with the order
the engine holds its bodies in: 0.56 m when another scene ran before it in the
same process.

## Measurement 3: the damage of a collapse

`game/tests/measure_collapse_damage.gd` breaks the workshop's ground storey
with a robot standing still by it: both designs, on four sides, 3 m under the
building's edge, at it and 1.5 m off. A run does not repeat exactly, so these
are means of 24 runs of each version. From `projects/scrap-arena/game`:

```
godot --headless --fixed-fps 60 --path . -s res://tests/measure_collapse_damage.gd
```

| What the robot loses | Before | Now | |
| --- | --- | --- | --- |
| Tank at the edge, north | 203 | 201 | 99 % |
| Either robot at the edge elsewhere, or 1.5 m off | 0 | 0 | |
| Tank 3 m under the edge, the four sides summed | 730 | 628 | 86 % |
| of which north | 306 | 201 | 66 % |
| Vehicle 3 m under the edge, the four sides summed | 167 | 134 | 80 % |

**A robot beside the workshop loses what it lost before.** Under the edge it
loses less. The north side is where the tank often took a second blow from a
part that had bounced. The vehicle's blows there are of about 155, taken or
not, so its 80 % is uncertain.

All the parts' damage, to robots and to standing pieces, summed over the
places, goes from 1383 to 1146 (83 %).

The design asks to write to nora-game-designer under 80 %. The one place under
it was written to them on 2026-12-31.

## Checks

- `game/tests/test_landing_rebound.gd`: both collapses against the values
  above; a wall sent up at 6 m/s rises 1.71 m, as before and as a free body
  does; a shot from below; a slab on a wall sent up; a slab a robot throws up.
  It fails without the limit, without its exceptions, and without the one for
  a stack.
- The headless suite: every file exits 0.

## Not done

- Seen by nobody yet: no captures were asked, and the owner judges the bounce
  in play.
- Frame time not measured. The limit adds a few sums a step to each part.
- Once parts break on landing (#163) the stack that lands is another one, and
  the bounce is measured again.
