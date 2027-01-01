# Evidence for the first certification passports (#415)

What the passports in `docs/scrap-arena/certification/` cite by id. Nothing was
run for them: the lines are copied from the log of a suite run that already
existed.

- **Build:** `concept/scrap-arena` at `b085191`. The run was made on a branch
  that adds only documents to it (#410), so the game folder is the same.
- **Engine:** Godot 4.8 stable, without a window, 2027-01-01, by
  `ilan-gameplay-programmer`, with `tests/run_tests.mjs` and the asset store's
  files restored.
- **The whole suite in that run:** every file passed but
  `test_m2_stage7_support`, which fails now and then (#413). No passport cites
  it.
- **A second run on the same build:** `quinn-qa`'s, recorded in a
  [comment on #399](https://github.com/BadswormWorkspace/Workspace/issues/399#issuecomment-8279901317):
  every file passed. The comment gives the outcome, not the lines, so the
  numbers below come from the first run only.
- **Repetitions:** two runs, not the three that the review asks for checks whose
  outcome can vary. Every test cited here passed in both.

"Every line is PASS" stands for a whole file, where the criterion is about the
whole game.

| Id | Test | Line |
|---|---|---|
| S1 | `test_m2_stage2` | `from a standstill, a second of full steer without throttle turns it 0.00 degrees, not on the spot` |
| S2 | `test_m2_stage2` | `at 70% of top speed, a second of full steer turns it 44.7 degrees` |
| S3 | `test_m2_stage2` | `A steers its front wheels left (9.3, 9.3 degrees) and not the rear ones (0.0, 0.0), and it turns left (9.0 degrees)` |
| S4 | `test_stage2c` | `D turns the tank right on the spot at 60 degrees a second (-60.0 degrees, moved 0.00 m)` |
| S5 | `test_stage2c` | `W drives along the hull, not where the camera looks` |
| P1 | `test_m2_stage3b` | `only the track (a slice across its length) and the wheel (a row across its width) break by sections ({ &"track": (0, 0, 1), &"wheel": (0, 1, 1) })` |
| P2 | `test_m2_stage3b` | `a wheel is cut by the loss of any one of its 5 cubes, whichever way it faces (20 of 20)` |
| P3 | `test_m2_stage3b` | `a wheel that loses one cube is destroyed at once and its other 4 cubes come off as scrap, for each of the 4 wheels (4 did)` |
| P4 | `test_m2_stage3b` | `with both front wheels destroyed, a second of full steer at 7.0 m/s turns the vehicle 0.00 degrees` |
| P5 | `test_m2_stage3b` | `with both front wheels lost in the middle of a turn, it goes straight at once: a second more of full steer at 8.7 m/s turns it 0.00 degrees` |
| P6 | `test_m2_stage3b` | `with one front wheel left it still steers: a second of full steer at 7.0 m/s turns it 27.1 degrees` |
| P7 | `test_lost_wheels` | `without its front left wheel it drops 0.24 m there, 0.12 and 0.13 at the corners beside it and 0.00 at the far one` |
| P8 | `test_lost_wheels` | `whichever wheels it lost, no corner drops more than 0.251 m, none rises (-0.000 m), and it always shows (0 do not)` |
| P9 | `test_m2_stage3b` | `a track is cut by the loss of the four cubes of any one of its 12 slices, and not by three of them (48 of 48 cut)` |
| P10 | `test_m2_stage3b` | `a track that loses one cube in each of four slices is working, not cut and not destroyed, and the tank still moves (44 of 48 cubes, mobility 1.00 of 1.00)` |
| P11 | `test_m2_stage3b` | `three cubes of a slice leave the track standing, the fourth destroys it at once (states ["WORKING", "DESTROYED"])` |
| M1 | `test_stage5` | `a module can go only where it overlaps nothing and links to the core: ["", "it overlaps another module", "it does not link to the core", "it does not link to the core"]` |
| M2 | `test_debug_hangar_rules` | `the turret gun mounts back on the turret with the lock on and off` |
| M3 | `test_debug_hangar_rules` | `each base module of the vehicle is refused with the lock on (not refused: [])` |
| M4 | `test_debug_hangar_rules` | `the turret gun comes off with the lock on` |
| M5 | `test_debug_hangar_editor` | `design_changed does not fire for a wheel kept on (it is part of the base), a module mounted where one already is (Cannot mount it here: it overlaps another module), one in thin air (Cannot mount it here: it does not link to the core), nothing to take off, nothing to level or X (0 more)` |
| M6 | `test_m2_stage3c` | `the workshop takes the tank's heavy cannon and turret off and puts them back where they were, on the turret ring (answers: OK, OK, OK, OK)` |
| M7 | `test_m2_stage3c` | `the workshop takes the vehicle's gun off its turret and puts it back on the turret's top, on the turret (took off: OK, put back: OK)` |
| M8 | `test_debug_hangar_rules` | `exactly the core, wheel, chassis, cabin, hull, track and engine deck are base parts (wrong: [], missing: [])` |
| M9 | `test_debug_hangar_stats` | `a track comes off the tank, leaving every other module linked to the core` |
| M10 | `test_debug_hangar_stats` | `adding the cannon to a tank on one track makes it heavier, deadlier and slower (332.500 to 452.500 kg, 0.000 to 30.000 damage per second, 6.316 to 4.641 m/s)` |
| T1 | `test_stopped_module` | `the vehicle's gun with 8 of 12 cubes fires, every 0.20 s as whole` |
| T2 | `test_stopped_module` | `with 7 it does not fire (0 shots), stays on, and counts as no weapon (Vehicle \| Core 80/80 \| Weapons 0 \| Mobility 100% \| Modules: 9 intact, 0 working, 1 stopped)` |
| T3 | `test_stopped_module` | `the tank's gun with 8 of 12 cubes fires, every 1.50 s as whole` |
| T4 | `test_stopped_module` | `with 7 it does not fire (0 shots), stays on, and counts as no weapon (Tank \| Core 80/80 \| Weapons 0 \| Mobility 100% \| Modules: 8 intact, 0 working, 1 stopped)` |
| T5 | `test_stopped_module` | `a stopped turret ring stays where it was, -45 deg aside, and its gun still fires that way` |
| T6 | `test_stopped_module` | `with one track stopped the tank drives on the other's thrust alone: mobility 0.63, 1.00 whole` |
| T7 | `test_stopped_module` | `with both stopped it neither drives nor turns (0.000 m in 1 s)` |
| T8 | `test_stopped_module` | `a wheel comes off with the first of its 5 cubes, so it is never stopped and on` |
| R1 | `test_salvage_rule` | `a whole block left in the field gives half of what it is worth: { &"hull": 28, &"turret": 16, &"track": 12, &"engine_deck": 6, &"glacis": 4, &"turret_ring": 3, &"heavy_cannon": 3 }` |
| R2 | `test_salvage_rule` | `a whole tank killed at its core leaves no block to collect and 84 scrap ([], 84)` |
| R3 | `test_salvage_rule` | `with the ring gone first, turret and cannon can be collected and are unlocked at once ([&"heavy_cannon", &"turret"], [&"heavy_cannon", &"turret"])` |
| R4 | `test_salvage_rule` | `collected, they are in the inventory: 1 heavy_cannon, 1 turret \| scrap 63` |
| R5 | `test_salvage_rule` | `a turret that falls with a stopped cannon gives the turret and only unlocks the cannon ([&"turret"], [&"heavy_cannon", &"turret"])` |
| R6 | `test_salvage_rule` | `a track cut by one slice leaves 12 scrap and unlocks nothing (12, [])` |
| R7 | `test_salvage_rule` | `a tank that can neither shoot nor move gives every block that works, unlocked ([&"engine_deck", &"glacis", &"hull", &"turret", &"turret_ring"])` |
| R8 | `test_salvage_rule` | `the player's own blocks, stopped ones too, can be collected again and unlock nothing ([&"heavy_cannon", &"turret"], [])` |
| R9 | `test_m2_stage3b` | `the player's vehicle loses a wheel with the cube at its hub and collects the 1 scrap its other 4 cubes give (0 to 1)` |
| W1 | `test_stage5` | `the collected cannon fires in wave 2, at level 2 (2 of 2 weapons fired)` |
| W2 | `test_m2_stage2` | `rebuilt in the workshop (a wheel upgraded, the gun off, a cannon on turned left) it still drives as a car (3.6 m in 1 s, wheel levels [2, 1, 1, 1])` |
| B1 | `test_explosive_shell` | `the cannon's shot of 45.0 is a hit of 22.5 and a blast of 22.5 over 2.0 m that pushes at 4.0 m/s` |
| B2 | `test_explosive_shell` | `the vehicle's gun hits with its whole 10.0 and has no blast` |
| B3 | `test_explosive_shell` | `the cube a shell hits loses its hit and its share of the blast, 61.52 (61.52), and the 47 others in reach their shares (0 wrong)` |
| B4 | `test_explosive_shell` | `the player's tank fires at the ground 1 m from a machine, which loses 6.5` |
| B5 | `test_explosive_shell` | `a siege tank fires at the ground 1 m from a machine, which loses 6.5` |
| B6 | `test_explosive_shell` | `the leader fires at the ground 1 m from a machine, which loses 9.2` |
| B7 | `test_explosive_shell` | `in the district the player's shots and each enemy's go off in the one reactor` |
| F1 | `test_cannon_shot` | `a shot of the heavy cannon throws one blast (1), at its muzzle and along its barrel` |
| F2 | `test_cannon_shot` | `and sounds once if its files are here (1 of 1)` |
| F3 | `test_cannon_shot` | `the vehicle's own gun does none of it (1 shots)` |
| F4 | `test_cannon_shot` | `an enemy's cannon does it too, and shakes the camera (0.29) without a kick` |
| G1 | `test_combat_hud` | every line of the file is PASS |
| G2 | `test_sound_mute` | every line of the file is PASS |
