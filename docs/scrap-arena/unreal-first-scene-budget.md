# The first scene in Unreal: a budget, proposed

**A proposal, not approved as a rule.** Issue
[#485](https://github.com/BadswormWorkspace/Workspace/issues/485), by silas, 2027-01-02. It is for one
scene only, the one described in
[the first scene to see and hear](unreal-first-scene.md). Nothing was run, measured or opened
to write it. It is not the graphics budget of
[#219](https://github.com/BadswormWorkspace/Workspace/issues/219), which needs both baselines and
covers the laptop too: see [what is missing](quality-and-budgets.md#missing).

## In short

- **One limit can fail the scene:** the frame time its page already asks for.
- **Everything else is written down and fails nothing.** There is no measure of this scene in Unreal,
  and #219 asks for a baseline before a threshold.
- **Cost is held down by what goes in.** If the frames miss, things are taken away in a fixed order.

## The limit

At least 95 frames in 100 within 16.7 ms on the PC: packaged, at 1600 x 900, without waiting for the
screen, on a quiet PC, with the final materials, effects and sound, in three runs. It is criterion 8
of the trial ([#401](https://github.com/BadswormWorkspace/Workspace/pull/401)). Proposed here: each
of the three runs passes by itself.

**This limit can hide a stutter.** It leaves one frame in twenty free, and over a minute that is
enough to hide a hitch when the turret comes off, which is the moment the scene is for. So the frames
around the shot and the turret are also written down apart, with the worst one. Nobody has a figure
for them yet.

## What goes into the scene

| Part | Proposed bound |
|---|---|
| Models | The two machines as they are, no file changed or exported again, and a few objects from the kit of the buildings |
| Materials | One main material for opaque surfaces, told apart by its parameters. No textures made for one model |
| Light | One sun that casts shadows, and the sky. No other light that casts shadows |
| Effects | In this order of preference: parts that move, flat bright shapes, a few sparks, smoke last and as few large puffs |
| Cube fragments | Start with at most 160 alive, the figure the Godot code uses. A starting value, not a limit of Unreal |
| Left out | A falling building, moving enemies and the rest the scene's page already leaves out |

The material and light rows follow the [Art Bible](art-bible.md#what-the-graphics-card-allows), and
the effects row its [supplement](art-bible-modules-and-effects.md). Both are proposals.

## What is written down at each run

- The build and the graphics settings.
- Frame time: median, 95th and 99th percentile, and the worst; the same around the shot and the turret.
- Time on the game thread, the render thread and the graphics card.
- Draw calls and triangles drawn.
- Video memory, process memory, load time, size of the package.
- Cube pieces drawn, and fragments alive.

How each one is read in Unreal is dante's to say. The figures of the Godot game are not compared with
these.

## When to read

The first suspect is not the look: it is one piece drawn for each cube. So a reading is proposed at
each stop point of the scene's order, from the same view, in windows the owner grants. This page asks
for none.

1. The two machines as plain boxes, then with their real pieces: what the shapes cost.
2. With materials, place and light: what the look costs.
3. With sound and effects, packaged: the limit above.

## If the frames miss

First find what costs. Then take away one thing at a time, with a reading before and after.

1. Reflections of the scene, bounced light worked out live, soft shadows.
2. Smoke.
3. Objects of the place.

Kept to the end: the shadow under a machine, the light edges, the difference of gloss between
materials with the reflection of the sky, and what shows the shot, the hit and the turret coming off.
The resolution is not lowered, since it is part of the limit. A cost that comes from the pieces
themselves is not solved by this order: it goes back to dante and to the owner.

## Not covered

The laptop, memory limits, any figure for the whole game.

## Whose call

The owner's: any figure that would fail the scene, and what the look gives up first. mira and astra
judge the look, dante says how the counters are read, quinn checks the page.
