# Scrap Arena

Working title.

**Status:** M1 in progress. Stages 0, 1 and 2 are done: a third-person arena
with robots made of blocks defined by data, and a target dummy that fires back
and loses pieces. Accepted by the owner after a play test.

## Latest captures (stage 2, native, 1600 x 900)

![The player's block robot from behind, with dark wheels, a yellow core and red cannons, firing yellow shots at blue crates; a red shot from the dummy robot on the right flies past the brown pillar](captures/stage-2-overview.png)

![The player's robot facing the dummy robot, whose left arm, a frame and a red cannon, lies on the floor beside it as debris; the status line reads Dummy weapons 3](captures/stage-2-dummy.png)

Evidence, with commands and raw output: `projects/scrap-arena/evidence/stage-2.md`
(stage 1: `stage-1.md`, captures in `captures/`).

## Play it

From the repository root, run
`%LOCALAPPDATA%\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64.exe --path projects\scrap-arena\game`,
or import `projects/scrap-arena/game/project.godot` in the Godot editor and press
F5. Controls: WASD to move, mouse to aim, left click to fire, R to restart,
Esc to release the mouse (click to capture it again).

The dummy stands to the front right of the start. It fires red shots at you from
every cannon whose arc covers you. Shoot pieces off it: a cannon you destroy
stops covering its side, and a new one comes 3 s after its core goes.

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

Stage 3: a building that breaks piece by piece and collapses partly or fully,
falling on a robot under it. Open with the owner: robot-vehicles with several
kinds of locomotion and melee weapons (axes, blades), which may change how
robots move in the arena.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
