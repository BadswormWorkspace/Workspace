# Scrap Arena: showing an enemy's core

Design for issue #144, 2026-12-31, by nora-game-designer. It changes no code:
the build is proposed at the end.

Each number is marked **data** (read from the game, cited), **measured** (with
its evidence file), **first value** (the game designer's call, changed by the
play test) or **owner** (decided by the owner, cited).

## The problem

An enemy dies when its core does, and the core is closed inside the hull. The
game shows neither where it is nor how much of it is left, except for the
leader (data, `Arena._update_leader_label`).

A vehicle that fires at the middle of a siege tank digs down to 20 of the
core's 80, and stops there: from then on its shots pass through the hole it
made and hit the floor behind (measured,
`projects/scrap-arena/evidence/opening-145.md`, PR #158). The player sees hits,
then nothing, and is never told to aim lower. In the play test of #142, no run
that did not aim at the core cleared wave 1 (measured,
`projects/scrap-arena/evidence/playtest-142.md`).

## What the owner decided

On 2026-12-31, in nora-game-designer's chat, asked how to make the player
understand it, the owner chose "Segno e scritta" (a mark and a line of text):
on the enemy the player is aiming at, a small mark where the core is, and a
line with how much of it is left, as the leader has. The options refused were
the line alone, and a light on the machine with nothing on the screen.

## The rule

**The aimed enemy** is the living enemy that the crosshair's ray meets first,
with nothing before it. It stays the aimed one for 2 s after the crosshair
leaves it (first value), or until another takes its place. There is one at
most.

### The mark

- **Where:** on the screen, over the standing core cube nearest the middle of
  the core (data, `RobotBody.get_core_global`). As cubes go, the mark moves to
  one that still stands. That is what tells the player to change aim.
- **It is seen through the hull,** and it is the one thing that is.
- **What it looks like:** a small hollow white ring with a dark edge. Diamonds,
  green and yellow, mean something to collect, and orange is an enemy's warning
  (data, `salvage_marker.gd`, `siege_tank.tres`), so it uses none of them.
- **How big:** as large as a core cube looks from there, and never under 10
  pixels at 720 lines (first value). It is hollow, so it does not hide what it
  marks.
- **It fills in for 0.1 s** when the core loses health (first value).
  Hits on armour do not fill it.

### The line

- The text the leader has: `SIEGE TANK   |   Core 60/80   |   Weapons 1`. It is
  in the leader's place at the top of the screen, in a smaller size.
- While the leader lives its own line stays, and the aimed enemy's goes under
  it. Aiming at the leader adds the mark and no second line.
- `Weapons 0` tells the player that the enemy will now ram (#154).

### What does not change

- Health, armour, and what a shot digs. The core must still be reached through
  the hull, and the player still chooses between it, the cannon and the tracks.
- Nothing is shown for an enemy the player does not aim at, one behind a
  building, or a wreck. The arrows for enemies out of view stay as they are.

## Build

One issue, small. It touches the HUD only, and the look is a plain one: the
interface's final look stays out, as in M2.

**Accepted when**

- captures at 10, 25 and 45 m show the mark on the core and readable, in the
  district's light, from the front and from the side of a siege tank;
- a test shows that the mark moves when the cube under it is destroyed, that it
  goes out 2 s after the crosshair leaves, and that it never shows on an enemy
  behind a building;
- the line reads the enemy's own core and weapons, with and without the leader;
- a person who was not told about the core clears the first wave. The owner or
  pip judges this: a bot cannot, because it knows where the core is.

**If the mark makes it too easy,** the first thing to try is showing it only
after the first hit on that enemy. The play test says.
