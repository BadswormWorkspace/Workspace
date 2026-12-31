# An enemy waiting for room (#283)

Date: 2026-12-31. Godot 4.8, headless. Branch `283-waiting-enemy`. Not looked at
on screen: the line's place and the marker's look are still to be judged there.

An enemy that finds no room to appear looks again every second, and the player
was told nothing. Following nora-game-designer's answer on the issue, from its
second look without room:

- a line under the top of the screen says "Siege tank waiting: make room at the
  marker", with the enemy's own display name, and stays;
- a flat blue square with a cross lies on the ground at the spot the enemy looks
  at first, as wide as the room it needs (9.8 m for the siege tank). Salvage has
  floating green and yellow diamonds.

Both go when the enemy appears, or when the run ends. With several waiting, they
are for the first. Where enemies look, how often and how much room they need
does not change.

## Checks

`tests/test_waiting_enemy.gd`, in the district, two enemies in the wave: nothing
shows with room at once, nor after the first look; line and marker within 2 s;
one marker for two waiting; the wave is not cleared meanwhile; both go when the
enemies appear, and when the player is destroyed. Four of its six checks fail
without the change; the other two say that nothing shows.

The whole suite passes, 53 files of 53.

The issue's own case, on the square yard borrowed from PR #264, the vehicle
across the middle as the workshop closes: nothing at 1.0 s, line and marker at
1.5 s. The vehicle leaves: the tank is there within 0.5 s, and line and marker
are gone by 1.0 s.
