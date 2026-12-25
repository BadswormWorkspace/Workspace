# Scrap Arena

Working title.

**Status:** M1 in progress. Stage 0 is done. Stage 1, a graybox arena with a
robot you drive, aim and fire in third person, has passed the agent checks and is
waiting for the owner's play test.

## Latest captures (stage 1, native, 1600 x 900)

![Third-person view of the graybox arena: the player's cube robot at lower left, the crosshair on a row of blue crates with one tilted by a hit, and a tall brown pillar on the right](captures/stage-1-overview.png)

![The camera pulled in behind the robot by the pillar at its back: the robot's yellow core and red weapon at lower left and a clear view above the crosshair](captures/stage-1-pillar.png)

Evidence, with commands and raw output: `projects/scrap-arena/evidence/stage-1.md`.

## Play it

From the repository root, run
`%LOCALAPPDATA%\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64.exe --path projects\scrap-arena\game`,
or import `projects/scrap-arena/game/project.godot` in the Godot editor and press
F5. Controls: WASD to move, mouse to aim, left click to fire, Esc to
release the mouse (click to capture it again).

## Pitch

A 3D roguelike about block-built robots. Travel a generated world under an
isometric camera in bullet-hell combat, salvage random parts and mount them on
your robot. Towns and enemies open third-person arenas where buildings and
robots break apart piece by piece: knock out the pillars and the bridge lands on
your opponent.

**Hook:** building and destroying are the same action.

## First playable milestone (M1)

One arena with a third-person camera behind the robot:

- a robot built in a minimal editor, with weapons whose firing arcs depend on
  where they are mounted;
- two or three enemy types with their own telegraphed attacks;
- a building that collapses partly or fully;
- enemy pieces you collect in combat and mount in a workshop between waves;
- a win and a loss condition.

The robot is never edited during arena combat. The stages and checks are in the
**M1 plan** tab.

## Next step

The owner plays the stage 1 arena and reports how movement, mouse sensitivity and
the camera feel. Then comes stage 2: robots made of blocks defined by data, each
with its own durability and function, weapons with firing arcs, and detachment
of whatever loses its link to the core.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
