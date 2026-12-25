# Scrap Arena

Working title.

**Status:** concept approved and M1 planned. Stage 0 is done: Godot 4.8 is
installed and the empty project in `projects/scrap-arena/game/` opens with Jolt
physics active. There is no gameplay yet.

## Pitch

A top-down roguelike about block-built robots. Travel a generated world in
bullet-hell combat, salvage random parts and mount them on your robot. Towns and
enemies open arenas where buildings and robots break apart piece by piece: knock
out the pillars and the bridge lands on your opponent.

**Hook:** building and destroying are the same action.

## First playable milestone (M1)

One arena with a top-down camera:

- a robot built in a minimal editor;
- two or three enemy types with their own fire patterns;
- a building that collapses partly or fully;
- enemy pieces you collect in combat and mount in a workshop between waves;
- a win and a loss condition.

The robot is never edited during arena combat. The stages and checks are in the
**M1 plan** tab.

## Next step

Stage 1 of the M1 plan: a graybox arena as the main scene, a top-down camera,
and a fixed-shape player robot that moves, aims and shoots with keyboard and
mouse.

## Specification

The full game sheet, with pillars, technical rules, engine choice, open questions
and decision log, is in `projects/scrap-arena/README.md`.
