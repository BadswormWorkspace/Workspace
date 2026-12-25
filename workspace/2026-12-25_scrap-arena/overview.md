# Scrap Arena

Working title.

**Status:** M1 in progress. Stages 0, 1 and 2 are done and accepted by the
owner: a third-person arena with robots defined by data, and a target dummy
that fires back and loses pieces. Stages 2b and 2c are built and wait for the
owner's play test. Robots are made of modules of several cubes, damaged cube by
cube, each module intact, working, damaged or destroyed (2b). You can now
drive a tank whose turret turns to the crosshair, or a humanoid robot whose
waist turns to aim while its legs walk (2c).

## Latest captures (stage 2c, native, 1600 x 900)

![The tank from behind: dark tracks on each side of an olive hull, the yellow core behind a grey turret with two armour plates and a red heavy cannon turned towards the dummy ahead; the status line starts with Tank](captures/stage-2c-tank.png)

![The humanoid robot from behind: two grey legs, a yellow core at the hips, a wide grey torso with a head and a red cannon on each arm, aimed at the dummy ahead; the status line starts with Strider](captures/stage-2c-strider.png)

![The humanoid robot walking to the right: its legs face the walk while its torso and cannon arms stay turned towards the dummy](captures/stage-2c-strider-walking.png)

Evidence, with commands and raw output: `projects/scrap-arena/evidence/stage-2c.md`
(earlier stages: `stage-1.md`, `stage-2.md`, `stage-2b.md`; their captures are
in `captures/`).

## Play it

From the repository root, run
`%LOCALAPPDATA%\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64.exe --path projects\scrap-arena\game`,
or import `projects/scrap-arena/game/project.godot` in the Godot editor and press
F5. Controls: WASD to move, mouse to aim, left click to fire, R to restart,
Esc to release the mouse (click to capture it again). Keys 1, 2 and 3 restart
the arena with the starter robot, the humanoid robot or the tank.

The tank steers like one: W and S drive along the hull, A and D turn it on the
spot, and the turret follows the crosshair at its own speed; the heavy cannon
fires only once the turret faces the target. The humanoid robot walks where you
press, facing its walk or walking backwards, while its waist turns the torso
and both arms towards the crosshair, up to 120 degrees each way. Destroy a
turret or a waist and everything on it falls off.

The dummy stands to the front right of the start. It fires red shots at you from
every cannon whose arc covers you, aimed at your core and ahead of you when you
move: what stands in front of your core takes the hits. Each shot takes one
cube. A module that
loses some cubes keeps working; with fewer left it is drawn darker and works at
half strength (a cannon fires half as often, a leg pushes half as hard), but it
still holds the modules attached to it. A destroyed module drops what is left
of it, along with everything that hung on it. A cannon you destroy stops
covering its side, and a new dummy comes 3 s after its core goes. Your status
line counts your modules by state. When your core goes, the dummy stops
firing and the game stops 2 s later; press R, or 1, 2 or 3, to play again.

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

The owner's play tests of stages 2b and 2c. Then stage 3: a building that
collapses on a robot under it.

Decided direction beyond M1: robot-vehicles with several kinds of locomotion,
melee weapons such as axes and blades, module upgrades, and bonuses from how
modules are arranged.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
