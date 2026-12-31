# Scrap Arena

Working title.

## Vehicle designs in review

Revision 3 shows six Normal-tier loadouts across wheeled, tracked and walking chassis. V02 Salvager has the clearest role. V05 Breacher and V06 Watcher show the largest improvements, with a curved shovel and door shield on V05 and an open sensor gantry on V06. V03 Disc Runner still needs a lower mount. The designs are open for visual review.

![V01–V06 revision 3 with six modular vehicles, including the recovery truck, shovel-and-door-shield loader, and six-legged sensor carrier](media/vehicle-loadouts/v01-v06-normal-r3.png)

Compare the original and revised boards in [Vehicle renders](#/scrap-arena/6). Browse the component catalog and assembly studies in [Module review](#/scrap-arena/2).

**Status:** M1 done. The owner played it on 2026-12-26, found breaking
enemies in combat and rebuilding between fights fun, and accepted it. It is a
third-person arena with robots defined by data, and a target dummy that fires
back and loses pieces (stages 1 and 2). Robots are made of modules of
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
bonus rules for how they sit (5). A run ends in a final wave led by the
Warlord, a large strider with a heavy core: destroy it to win, lose your core
and you lose, and an end screen offers to play again (6).

## Latest captures (stage 7 review, native, 1600 x 900)

![The gunner, a blue starter robot 16 m ahead, aims at the player's robot with a red line from each of its two cannons](captures/stage-7-gunner.png)

![The same staging with one of the gunner's cannons shot off: a single red line remains, and the lost cannon's last cubes lie on the floor to the right under a yellow diamond](captures/stage-7-gunner-one-cannon.png)

![The house's left half coming down: its floor tilts onto the dummy beneath, with rubble from the broken front pillars, while the right half stands](captures/stage-7-collapse.png)

![The workshop: a green see-through ghost of a cannon on top of the starter's armour plate, and the panel naming the final wave led by the Warlord and pointing at the armour plate](captures/stage-7-workshop.png)

## Stage 6 captures

![The final wave: the Warlord, a tall rust-red strider 24 m away beside the house, aims at the player's robot with three thick cyan lines, one from each of its weapons; the label at the top reads WARLORD, Core 800/800, Weapons 3, and the message below says Final wave: destroy the Warlord](captures/stage-6-warlord.png)

![The end screen after the agent's winning run: Victory in green, The Warlord is destroyed, waves cleared 2 of 2, enemies destroyed 5, modules collected 20, time in the arena 1:14, a Play again button and the hint Enter or R to play again, over the dimmed arena with the Warlord's wreck behind](captures/stage-6-victory.png)

![The end screen after the agent's losing run: Defeat in red, Your robot is destroyed in wave 2, waves cleared 1 of 2, enemies destroyed 3, modules collected 13, time 1:14, and the Play again button, with the broken starter in front of the camera](captures/stage-6-defeat.png)

The review, with the owner's verdict, commands and raw output:
`projects/scrap-arena/evidence/stage-7.md`. Stage 5 captures: salvage under
its markers (`captures/stage-5-salvage.png`), the workshop's green and red
ghosts (`stage-5-workshop.png`, `stage-5-workshop-refused.png`), and from the
agent's session the cleared wave (`stage-5-wave-cleared.png`) and a mounted
cannon (`stage-5-mounted.png`). Stage 4 captures: the gunner
(`captures/stage-4-gunner.png`), the walker (`stage-4-walker.png`) and the
siege tank (`stage-4-siege-tank.png`) telegraphing, the gunner attacking from
behind (`stage-4-threat-behind.png`) and the threat markers in a fight
(`stage-4-fight-markers.png`). Stage 3 captures: the house (`captures/stage-3-house.png`), its left half
falling on the dummy (`stage-3-collapse-falling.png`) and at rest
(`stage-3-collapse-rest.png`). Stage 2d captures: the detailed tank whole (`captures/stage-2d-tank.png`),
hit (`stage-2d-tank-hit.png`), with its turret dropped
(`stage-2d-tank-drop.png`), in the game (`stage-2d-tank-in-game.png`) and from
the rear (`stage-2d-tank-rear.png`), and the dummy with pieces shot off
(`stage-2d-dummy.png`). Earlier evidence: `stage-1.md`, `stage-2.md`,
`stage-2b.md`, `stage-2c.md`, `stage-2d.md`, `stage-3.md`, `stage-4.md`,
`stage-5.md` and `stage-6.md` in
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
raise it, the wheel zooms. Enter brings the final wave.

The **final wave** is the Warlord and a gunner. The Warlord is a rust-red
strider, 7 m tall, with a heavy core that holds ten times what yours does.
It keeps about 24 m away, slow, and stands still to attack: a thick cyan
line runs from each weapon that covers you for 1.3 s, then each fires two
shots. Its heavy cannon reaches you from afar but not up close. A label at
the top of the screen shows its core and weapons. Destroy its core and you
win; the gunner does not count.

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
enemies alive. When your core goes, you lose. Win or lose, an end screen says
how the run ended, with the waves cleared, the enemies destroyed, the modules
collected and the time; the enemies stop, and the game stops 2 s later.
Press Enter or R, click Play again, or press 1, 2 or 3 to play again.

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

A 3D game about block-built robots, played in runs. Travel a generated world,
fight, salvage random parts and mount them on your robot. The enemies' parts you
do not destroy are unlocked for the start of the next runs. Towns and enemies
open third-person arenas where buildings and robots break apart piece by piece:
knock out the pillars and the bridge lands on your opponent.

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

M2, the look. Part 1 is done: the owner played it on 2026-12-28 and accepted
it, a detailed four-wheeled vehicle driven like a car in an industrial
district where destruction is visible (`m2-plan.md`, Task 7). The owner's
one finding is that some buildings and materials do not break easily with
the current guns. Next comes a destructible world of cubes
(`docs/scrap-arena/destructible-world-design.md`, approved on 2026-12-28):
building pieces cut into cubes and damaged cube by cube, then chain
reactions on cubes, the speeds, and the proving city built in cubes with
destructible ground, tunnels and networks (power, gas, oil). Each play test
asks again whether buildings break easily enough. To play without the enemies firing, start the game with
`-- --hold-fire`. Open from M1: the difficulty, which the owner found hard but too early to judge with
graybox models; the agent's numbers, which the owner has not reviewed
(enemies, one attacker at a time, the silent dummy, salvage, upgrades, bonus
rules, the Warlord, the end screen); and the known limits recorded for each
stage.

Decided direction beyond M1: robot-vehicles with several kinds of locomotion,
melee weapons such as axes and blades, and fuller module upgrades and
arrangement bonuses than the simple ones M1 tries.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
