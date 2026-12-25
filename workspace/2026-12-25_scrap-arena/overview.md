# Scrap Arena

Working title.

**Status:** M1 in progress. Stages 0, 1 and 2 are done and accepted by the
owner: a third-person arena with robots defined by data, and a target dummy
that fires back and loses pieces. Stages 2b, 2c and 2d are built and wait for
the owner's play test, and so does stage 3. Robots are made of modules of
several cubes, damaged cube by cube, each module intact, working, damaged or
destroyed (2b). You can drive a tank whose turret turns to the crosshair, or a
humanoid robot whose waist turns to aim while its legs walk (2c). Cubes are
now 0.5 m, a strong shot digs a hole, destroyed cubes fly off as fragments,
and the tank is a detailed model built in Blender and cut along its cubes
(2d). The dummy stands under a two-storey house: shoot out the pillars and the
floor above falls on it (3).

## Latest captures (stage 3, native, 1600 x 900)

![The starter robot facing a two-storey house of two bays; the dummy stands under the left bay's floor, the ground floor open at the front](captures/stage-3-house.png)

![Two thirds of a second after the left bay's two front pillars break: its floor tilts down at the front with the upper storey on it, rubble flies, and the top of the dummy is dark where the floor struck it; the right bay stands](captures/stage-3-collapse-falling.png)

![Eight seconds later: the left bay's floor lies tilted across the dummy, the roof has slid off forward to the ground, pillars and walls lie around; the right bay still stands](captures/stage-3-collapse-rest.png)

Stage 2d captures: the detailed tank whole (`captures/stage-2d-tank.png`),
hit (`stage-2d-tank-hit.png`), with its turret dropped
(`stage-2d-tank-drop.png`), in the game (`stage-2d-tank-in-game.png`) and from
the rear (`stage-2d-tank-rear.png`), and the dummy with pieces shot off
(`stage-2d-dummy.png`). Evidence, with commands and raw output:
`projects/scrap-arena/evidence/stage-3.md` (earlier stages: `stage-1.md`,
`stage-2.md`, `stage-2b.md`, `stage-2c.md`, `stage-2d.md`; their captures are
in `captures/`).

## Play it

From the repository root, run
`%LOCALAPPDATA%\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64.exe --path projects\scrap-arena\game`,
or import `projects/scrap-arena/game/project.godot` in the Godot editor and press
F5. Controls: WASD to move, mouse to aim, left click to fire, R to restart,
Esc to release the mouse (click to capture it again). Keys 1, 2 and 3 restart
the arena with the starter robot, the humanoid robot or the detailed tank.

The tank steers like one: W and S drive along the hull, A and D turn it on the
spot, and the turret follows the crosshair at its own speed; the heavy cannon
fires only once the turret faces the target. The humanoid robot walks where you
press, facing its walk or walking backwards, while its waist turns the torso
and both arms towards the crosshair, up to 120 degrees each way. Destroy a
turret or a waist and everything on it falls off.

The dummy stands to the front right of the start. It fires red shots at you from
every cannon whose arc covers you, aimed at your core and ahead of you when you
move: what stands in front of your core takes the hits. A shot damages the cube
it hits; what it has left over goes on to the cubes around, so a strong shot
digs a hole, and every cube destroyed flies off as a fragment. A module that
loses some cubes keeps working; with fewer left it is drawn darker and works at
half strength (a cannon fires half as often, a leg pushes half as hard), but it
still holds the modules attached to it. A destroyed module drops what is left
of it, along with everything that hung on it. A cannon you destroy stops
covering its side, and a new dummy comes 3 s after its core goes. Your status
line counts your modules by state. When your core goes, the dummy stops
firing and the game stops 2 s later; press R, or 1, 2 or 3, to play again.

The dummy stands under the left half of a two-storey house. Every piece of the
house takes shots and darkens as it wears; a ground pillar takes 20 cannon
rounds, the half pillars between the two halves 10. A
floor stands on three of its four pillars: break the two at the front of the
left half and that half comes down on the dummy, and whatever it lands on takes
damage. The right half stands on its own. Fallen pieces stay where they land,
as cover.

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

The owner's play tests of stages 2b, 2c, 2d and 3, the owner's review of how
building pieces stand and crush, and a frame-time target for a full collapse.
Then stage 4: two or three enemy types with telegraphed attacks.

Decided direction beyond M1: robot-vehicles with several kinds of locomotion,
melee weapons such as axes and blades, module upgrades, and bonuses from how
modules are arranged.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
