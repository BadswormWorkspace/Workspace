# Enemies that stopped acting behind cover (#143)

Date: 2026-12-30. Godot 4.8, headless at a fixed 60 steps a second, on
`8a93eac` of `concept/scrap-arena` (before) and on this branch (after).

## Causes

The play test's run (`policy=dodge design=vehicle aim=center`) was repeated
with a log of what each enemy waits for. Three causes, all with the line to the
player blocked:

1. **In its range, it does not move.** A siege tank moves only when it is
   farther from the player than it likes, or nearer. The line does not count.
2. **Pressed against a fence, it finds no way.** It tries up to 110 degrees to
   each side of the way to the player, never straight back.
3. **It turns left and right for ever.** Two detours, one a little under the
   angle at which tracks reverse and one a little over, undo each other's turn.

A fourth, found while testing: **with its cannon behind something its middle
sees past**, it announced attacks that were always called off. It also held the
wave's only turn to attack meanwhile.

The other run of the issue (`design=tank`) has another cause: see the end.

## Change

An enemy with a weapon that cannot fire for 2 seconds searches outwards from
where it is, on a 2 m grid, for the nearest place in range with a clear line,
and drives there. With no such place it comes as near as it can. It no longer
announces an attack no weapon has a line for.

`workspace/2026-12-25_scrap-arena/captures/143-tank-finds-a-line.png`: the same
start before and after, seen from above. The player is beside the container.

## Whole runs

The bot of the play test (`playtest-142/bot.gd`, on the branch of #142), one
run each, up to 300 s. "Pause" is the longest time without an attack while an
enemy still had a weapon.

| Bot | Before | After |
| --- | --- | --- |
| vehicle, dodge, centre | pause without end (141 s when stopped at 200 s) | pause 9.4 s; two enemies destroyed, the last one disarmed |
| vehicle, dodge, core | won, 93.1 s | **lost, 139.0 s**, in the final wave; pause 12.7 s |
| vehicle, circle, core | won, 78.0 s | won, 79.4 s |
| vehicle, circle, sweep | lost, 30.0 s | lost, 78.3 s |
| tank, dodge, centre | no end, enemies disarmed | the same |
| tank, dodge, core | lost, 63.4 s | the same |
| tank, circle, core | won, 147.7 s | the same |
| tank, circle, sweep | lost, 87.0 s | the same |

One run each says that the fight goes on, not how hard it is: cover protects
the player less than before, and nobody has played it yet.

The pauses that are left are enemies on their way to the place they found.

## Cost

The search looks at 4 cells a step. Measured headless on this PC, which was
not kept quiet: median 0.30 ms a step and at most 0.67 ms, over 36
steps, for the case in the picture; median 0.05 ms and at most 0.37 ms, over
346 steps, when nowhere has a line. Frame time in the game was not measured.

## Not solved here

**An enemy that lost all its weapons does nothing**, and the wave does not end
until the player destroys it. That is why `design=tank` ran to the limit. What
such an enemy should do is a design choice.

## Checks

- `game/tests/test_enemy_firing_spot.gd`: the places of the play test, the
  cannon behind a beam, a player walled in. Every one of them fails without
  the change.
- `game/tests/test_stage4.gd` expected a tank to stay behind the pillar for 3 s.
  It now checks that it does not attack through the pillar while it waits, and
  that it then goes round it and attacks with a clear line.
- The headless suite: every file passed except `test_stage4.gd`, which failed on
  the expectation above and passes since it was corrected.
