# Scrap Arena

Working title.

**Status:** M1 in progress. Stages 0, 1 and 2 are done and accepted by the
owner: a third-person arena with robots defined by data, and a target dummy
that fires back and loses pieces. Stage 2b is built and waits for the owner's
play test: robots are now made of modules of several cubes, damaged cube by
cube, each module intact, working, damaged or destroyed.

## Latest captures (stage 2b, native, 1600 x 900)

![The player's robot from behind, built from modules with small gaps between them: dark legs, a grey frame, a yellow core, red cannons on each side and a grey armour plate in front; the status line reads Modules: 7 intact, 0 working, 0 damaged](captures/stage-2b-overview.png)

![The dummy robot ahead of the player's robot: its left cannon lies on the floor, its armour plate misses one cube and its front cannon, without its front cube, is drawn darker; the status line reads Dummy weapons 3](captures/stage-2b-dummy.png)

Evidence, with commands and raw output: `projects/scrap-arena/evidence/stage-2b.md`
(earlier stages: `stage-1.md`, `stage-2.md`; their captures are in `captures/`).

## Play it

From the repository root, run
`%LOCALAPPDATA%\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64.exe --path projects\scrap-arena\game`,
or import `projects/scrap-arena/game/project.godot` in the Godot editor and press
F5. Controls: WASD to move, mouse to aim, left click to fire, R to restart,
Esc to release the mouse (click to capture it again).

The dummy stands to the front right of the start. It fires red shots at you from
every cannon whose arc covers you. Each shot takes one cube. A module that
loses some cubes keeps working; with fewer left it is drawn darker and works at
half strength (a cannon fires half as often, a leg pushes half as hard), but it
still holds the modules attached to it. A destroyed module drops what is left
of it, along with everything that hung on it. A cannon you destroy stops
covering its side, and a new dummy comes 3 s after its core goes. Your status
line counts your modules by state.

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

The owner plays stage 2b and shoots the dummy's modules through their states.
Then stage 3: a building that collapses on a robot under it.

Decided direction beyond M1: robot-vehicles with several kinds of locomotion,
melee weapons such as axes and blades, module upgrades, and bonuses from how
modules are arranged.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
