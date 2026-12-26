# Scrap Arena

Working title.

**Status:** M1 in progress. Stages 0, 1 and 2 are done and accepted by the
owner: a third-person arena with robots defined by data, and a target dummy
that fires back and loses pieces. Stages 2b, 2c and 2d are built and wait for
the owner's play test, and so do stages 3, 4 and 5. Robots are made of modules of
several cubes, damaged cube by cube, each module intact, working, damaged or
destroyed (2b). You can drive a tank whose turret turns to the crosshair, or a
humanoid robot whose waist turns to aim while its legs walk (2c). Cubes are
now 0.5 m, a strong shot digs a hole, destroyed cubes fly off as fragments,
and the tank is a detailed model built in Blender and cut along its cubes
(2d). The dummy stands under a two-storey house: shoot out the pillars and the
floor above falls on it (3). Three enemy robots fight you in the arena, each
announcing its attack in its own way, with an arrow at the crosshair for one
attacking from out of view (4). They come in waves; what comes off them is
salvage you collect by driving over it, and between waves a workshop
repairs your robot and lets you mount, upgrade and scrap modules, with three
bonus rules for how they sit (5).

## Latest captures (stage 5, native, 1600 x 900)

![Wave 1 cleared: the gunner's wreck lies in front of the player's robot under a large green diamond, two small yellow diamonds hang over scrap, and a green banner says to collect the salvage and press Enter for the workshop](captures/stage-5-salvage.png)

![The workshop: the starter robot stands repaired, a green see-through ghost of a cannon sits on top of its armour plate, and the panel on the left lists the inventory, the scrap and the module pointed at](captures/stage-5-workshop.png)

![The workshop: a red see-through ghost of a cannon sticks out behind the robot's core, and the panel says it does not fit because it does not link to the core](captures/stage-5-workshop-refused.png)

![In the agent's session, the moment wave 1 is cleared: the siege tank's wreck stands under a green diamond, and the status line counts 9 modules already collected](captures/stage-5-wave-cleared.png)

![The workshop in the agent's session after the left click: the collected cannon sits behind the starter's right cannon, against the core, and the panel says Mounted Cannon L1](captures/stage-5-mounted.png)

## Stage 4 captures

![The gunner, a blue starter robot 16 m away, aims at the player's robot: a red line runs from each of its two cannons to the player's robot](captures/stage-4-gunner.png)

![The walker, a violet humanoid robot, close in front of the player's robot, a bright violet ball glowing at the cannon on each arm](captures/stage-4-walker.png)

![The siege tank, sand coloured, 22 m away beside the house, a thick orange line running from its heavy cannon to the player's robot](captures/stage-4-siege-tank.png)

![The gunner attacks from behind the camera: its two red lines come past the camera into the player's robot, and a red arrow with a filling ring sits on the ring round the crosshair, pointing down and right](captures/stage-4-threat-behind.png)

![In the agent's fight: the siege tank telegraphs from behind on the right, its orange line coming into the player's robot and an orange arrow pointing to it; two small grey arrows up and to the left mark the other two enemies, out of view and not attacking](captures/stage-4-fight-markers.png)

Stage 5 evidence, with commands and raw output:
`projects/scrap-arena/evidence/stage-5.md`. Stage 3 captures: the house (`captures/stage-3-house.png`), its left half
falling on the dummy (`stage-3-collapse-falling.png`) and at rest
(`stage-3-collapse-rest.png`). Stage 2d captures: the detailed tank whole (`captures/stage-2d-tank.png`),
hit (`stage-2d-tank-hit.png`), with its turret dropped
(`stage-2d-tank-drop.png`), in the game (`stage-2d-tank-in-game.png`) and from
the rear (`stage-2d-tank-rear.png`), and the dummy with pieces shot off
(`stage-2d-dummy.png`). Earlier evidence: `stage-1.md`, `stage-2.md`,
`stage-2b.md`, `stage-2c.md`, `stage-2d.md`, `stage-3.md` and `stage-4.md` in
`projects/scrap-arena/evidence/`; their captures are in `captures/`.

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

Three enemies come for you, built like your robots, each in a tint of its own.
The walker and the siege tank start behind you. Only one attacks at a time,
and each one shows its attack before it fires:

- the **gunner**, a blue starter, keeps about 16 m away and circles you; a red
  line runs from each cannon to where it aims for 0.8 s, then it fires a burst
  of three rounds from each;
- the **walker**, a violet humanoid, closes in to about 7 m; its muzzles glow
  for 1 s, flashing at the end, then it fires a fan of three shots from each
  arm;
- the **siege tank**, sand coloured, holds about 22 m; it stops, its turret
  holds still and a thick orange line shows the shot for 1.2 s, then one heavy
  shell comes.

They aim at your core and ahead of you when you move, until the last 0.3 to
0.4 s of the telegraph, when the aim locks and the enemy holds still: change
course then and the shots miss. An enemy out of view gets an arrow on a ring
round the crosshair, pointing where it is (up ahead, down behind): small and
grey while it waits, large and in its colour while it telegraphs, with a ring
that fills as the shot nears. An enemy fires only from weapons whose arc
covers you, so shooting off its cannons leaves it harmless on that side, and
it needs a clear line, so cover works.

They come in waves of three, one of each type. A destroyed enemy leaves the
modules it still had on the floor under a green diamond; the last cubes of a
destroyed module lie under a yellow one, as scrap. Drive close to them to
collect them, during the fight or after: your status line counts the modules
and the scrap. When all three are destroyed, a banner says the wave is
cleared: collect what is left and press Enter. Whatever is still on the
floor then is lost.

The **workshop** opens where you stand. Your robot is whole again, but the
modules you lost are still missing. Point at a face of the robot and a ghost
of the selected module shows where it would go: green where it fits, red
where it does not, and the panel says why. A module must link to the core,
and a cannon's front does not link. Left click mounts it, right click takes
the module you point at back into the inventory (not the core, and not one
that holds others). Q and E choose a module, F turns it, U upgrades the
module you point at with scrap (level 2 for 12, level 3 for 24), X turns the
selected module into scrap. A and D turn the camera round the robot, W and S
raise it, the wheel zooms. Enter brings the next wave, for now the same three
enemies.

Three bonuses follow how modules sit, on every robot: a module touching an
armour or glacis plate takes a quarter less damage, a weapon touching another
weapon deals a fifth more, and weapons linked to a head through intact
modules fire faster. A damaged module gives and gets no bonus, and the first
hit on a module of the head's circuit breaks it. The status line lists the
bonuses your robot holds.

Their shots hit you as the dummy's did before: what stands in front of your
core takes the hits. A shot damages the cube it hits; what it has left over goes on to the cubes around, so a strong shot
digs a hole, and every cube destroyed flies off as a fragment. A module that
loses some cubes keeps working; with fewer left it is drawn darker and works at
half strength (a cannon fires half as often, a leg pushes half as hard), but it
still holds the modules attached to it. A destroyed module drops what is left
of it, along with everything that hung on it. A cannon you destroy stops
covering its side. Your status line counts your modules by state and the
enemies alive. When your core goes, the enemies stop and the game stops 2 s
later; press R, or 1, 2 or 3, to play again.

The dummy, to the front right of the start, now stands as a target and does
not fire; a new one comes 3 s after its core goes. It stands under the left
half of a two-storey house. Every piece of the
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

The owner's play tests of stages 2b, 2c, 2d, 3, 4 and 5. The owner's review of
the enemies (their numbers, one attacker at a time, the dummy standing
silent) and of stage 5's numbers: upgrades, bonus rules, salvage and waves.
In the agent's sessions the starter cleared both waves with its core
untouched, so the fight may now be too easy. Then, with the owner's go-ahead,
stage 6: the complete run, with a larger enemy and the win.

Decided direction beyond M1: robot-vehicles with several kinds of locomotion,
melee weapons such as axes and blades, and fuller module upgrades and
arrangement bonuses than the simple ones M1 tries.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
