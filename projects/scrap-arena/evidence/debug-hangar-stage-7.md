# Debug hangar stage 7: review with the owner

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K, NVIDIA
GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d.

## Test suite

Run from `projects/scrap-arena/game/` on the branch before its merge into
`concept/scrap-arena` (merge commit `ea1f342`), every `tests/test_*.gd`
headless, one after the other:

- every file exited 0 except `tests/test_stage2c.gd`, which failed one check
  in that run, a different check in a second run, and passed in a third;
- `test_stage2c` repeated eight times on the merged branch: 2 runs failed;
  eight times on `concept/scrap-arena` at `d3f1d44`, without the debug
  hangar: 1 run failed. Each failure is a check made a fixed number of
  frames after a scene reload. The fault predates the debug hangar; these
  short samples cannot rule out that the branch makes it a little more
  frequent.

After the final merge (`ea1f342`) the debug hangar tests, `test_stage5`,
`test_m2_stage2` and `test_m2_stage6` were run again: all exited 0 with no
FAIL line.

## The owner's review

The owner launched `res://scenes/debug_hangar.tscn` in a window and was asked
about the three points left open: the hitch when editing (45 to 145 ms on an
edit frame, `debug-hangar-stage-6.md`), the turret gun's full-circle arc disc
seen from above, and Enter leading to the district with its waves. Verdict:
"si va bene". The owner accepted the debug hangar as built and overturned
none of the agent's calls.
