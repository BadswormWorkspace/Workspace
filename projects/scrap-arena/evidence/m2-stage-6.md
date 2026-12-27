# M2 stage 6 evidence: ramming

Date: 2026-12-27. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Source revision: `1b4f92b`
plus the changes of this stage, committed as `e724d5f`; then the follow-up on
top of it that the controller's rulings asked for (see "Follow-up after the
rulings"), committed as `a57819e`; then fix round 1 after the task review (see
"Fix round 1"). The results below describe fix round 1's commit, except those
said to be made on an earlier one.

Commands run from `projects/scrap-arena/game/` (the captures from the same
folder, with an absolute path), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a folder outside the
repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not driven the vehicle into a robot, a
wall or a fence, nor felt a ram's shake.

## What the stage adds

Task 6 of `<card>/m2-plan.md`: at speed, the vehicle damages the robots and
building pieces it drives into and knocks light props over; its ram takes less
of the blow than the rest of it, and nothing happens at low speed.

- **`RamRule`** (`scripts/robots/ram_rule.gd`), pure rules:
  - `damage(mass, closing_speed)`: 0 below `MIN_RAM_SPEED` = 4 m/s, otherwise
    mass x closing speed x `DAMAGE_PER_MASS_SPEED` = 0.0125, the same kind of
    rule as a falling piece's crush, without a cap.
  - `SELF_SHARE` = 0.5, the share of a blow the vehicle's cubes where it
    touched take; `RAM_SHARE` = 0.15 where they are a ram's.
  - `COOLDOWN` = 0.5 s per collider struck.
  - Beyond the brief: `LIGHT_SHARE` = 0.25, the share of a ram's blow that
    knocking a light prop over is; `KNOCK_SPEED` = 1.5, how many times the
    vehicle's speed after the blow a knocked prop leaves at; and
    `speed_kept(mass, prop_mass)`, the share of its speed the vehicle keeps
    through a prop.
  - From fix round 1: `side_of(direction)`, the level direction a contact is
    taken along, and `MIN_SIDE` = 0.1 (see the closing speed).
- **`PlayerRobot`** (`scripts/player_robot.gd`), in car handling only:
  `_drive_car` calls `_ram` after `move_with`, before the car's speeds are
  read back from the velocity. `_ram` reads `get_slide_collision`, keeps the
  hardest contact with each collider, and for each one rammed:
  - a robot or a standing building piece takes the blow through `take_hit`;
  - a light prop (`PieceType.light`) is knocked over (`Building.knock_over`),
    thrown the way the vehicle drove at `KNOCK_SPEED` times what is left of
    its speed, and the vehicle drives on through it at `speed_kept` of its
    speed, and through the falling piece it became until that has settled
    clear of the vehicle (`_let_go_of_settled`, see the choices);
  - anything else that stands (the perimeter walls, settled debris) takes
    nothing;
  - the vehicle's own cubes where it touched take `SELF_SHARE` of the blow,
    or `RAM_SHARE` where they are a ram's, through its own `take_hit`.

  It gains the signal `rammed(collider, at, normal, velocity, blow)`, and the
  car (`CarHandling`) is now the public `car`, which the arena and the tests
  set to stage the vehicle.
- **`Building.knock_over(piece, push)`** (`scripts/structures/building.gd`):
  the piece falls whole as a `FallingPiece`, named as it was, at `push`, and
  every piece that rested on it falls too, all in one `pieces_fell`. The fall
  of one piece is now `_fall`, shared with `_collapse`, which takes the pieces
  already falling.
- **`PieceType.light`** (`scripts/structures/piece_type.gd`), set in
  `data/structures/{fence_panel,light_pole,barrier}.tres`.
- **`ImpactEffects.on_rammed`** (`scripts/effects/impact_effects.gd`), beyond
  the brief's file list: what a shot at that point would throw, through
  `on_hit` (which gains `burst_scale := 1.0`), 1 plus the shake's share as
  big, and a shake (see the choices). `on_struck` and `on_rammed` share the
  shake's falloff in `_shake_at`.
- **`Arena`** (`scripts/arena.gd`), beyond the brief's file list: connects the
  player's `rammed` to `on_rammed`, and `teleport_player` now also sets the
  car's forward and lateral speeds to 0 (the minor deferred from Task 2).
- **Dev modes** (`scripts/dev_run_options.gd`): three capture scenarios,
  `ram`, `ram-pole` and `ram-wall`, for the district only, each printing every
  ram with its physics frame. `_run_vehicle_drive_scenario` takes an optional
  start, heading and camera pitch; the earlier scenarios call it as before.

### Choices and additions beyond the brief

- **The numbers (the builder's, a balance matter).** The vehicle weighs 320
  (the sum of its modules' masses), so at its top speed of 14 m/s it strikes
  for 56: about two thirds of a kit brick wall (90 health), so one ram
  damages it and a second at full speed breaks it. At 4 m/s the blow
  is 16. A siege tank shell does 45, so a full-speed ram is about one shell.
  The vehicle's share of a head-on ram, 56 x 0.15 = 8.4, is a little less
  than one ram cube (8.75 health); its side takes 28 (see the cost below).
- **The closing speed** is the speed at which the two meet along the side of
  the contact: the vehicle's wanted velocity this tick (`car.velocity`) less
  the other's horizontal velocity when it is a robot, zero for anything
  else, along the normal's horizontal part made of length 1
  (`RamRule.side_of`), since both move level; that side is also the normal
  the blow and the `rammed` signal carry. Contacts whose normal is within
  the floor angle (45 degrees) of up are never rams: otherwise driving up a
  ramp would ram it. A normal leaning less than `MIN_SIDE` (0.1, as a sine,
  about 6 degrees) from straight down, a face above the vehicle, has no
  side: with a robot the contact is taken along the level line from the
  robot's middle to the vehicle's, and with anything else it is neither a
  ram nor in the way. Before fix round 1 the closing speed was taken along
  the raw normal, and such a contact was no ram (see Findings).
  A robot's velocity is that of its last move. The arena adds the player
  before each wave's enemies, so in a tick the vehicle moves first and reads
  an enemy driving at it at the velocity it drove with. A probe run of the
  check with the tank moved before the vehicle in the tick instead (the
  test's driver first among the arena's children) gave the same closing
  speed, 19.6 m/s, at the test's start (on `a57819e`).
- **What is not rammed:** loose rigid bodies (salvage, crates, pieces still
  falling): none has health to take a blow, and a loose crate costing the
  vehicle cubes would make salvage a hazard. A frozen one, such as a settled
  piece, counts as standing. A contact that is no ram (too slow, in the
  cooldown, or loose) stops the vehicle as before.
- **Light props give way.** Knocking one over is a blow of `LIGHT_SHARE` of a
  ram's: that is what the vehicle's cubes take a share of, and what the
  effects and shake are scaled by (14 at full speed: 2.1 to a ram, 7 to a
  side). The prop takes no damage; it falls whole. The vehicle keeps
  `speed_kept` = 320 / (320 + prop mass x 1.5) of its speed: 0.95 for a fence
  panel (12) and 0.94 for a light pole (13.5). Its velocity after the move is
  set back to that share of the wanted velocity when nothing else stopped it
  in the same tick.
- **A knocked prop lets the vehicle that knocked it over through until it
  has settled clear of it** (the controller's ruling after `e724d5f`, which
  kept the exception for the prop's life). While it falls, a collision
  exception both ways keeps it from stopping the vehicle or crushing it:
  thrown ahead from the vehicle's nose, it would otherwise meet the vehicle
  again in the next ticks. Each tick, `PlayerRobot._let_go_of_settled` ends
  the exception with each piece the vehicle knocked over that has settled
  and no longer overlaps it (a shape query of the piece's collider against
  the player's layer). A piece that settled with the vehicle inside it keeps
  the exception until the vehicle has driven out of it, so the vehicle is
  never trapped inside. From then on the vehicle meets the piece as it meets
  any settled debris: driven into at speed, it rams it, taking its share,
  the piece nothing. A piece that settles as small debris (its largest
  extent under `FallingPiece.SMALL_DEBRIS`, 1 m) rests on DEBRIS, which the
  vehicle's mask leaves out, so it is let go at once, the vehicle inside it
  or not. No light prop of the kit settles as small debris: the fence panel
  and the barrier are 3 m long and the pole 9 m, so all settle on WORLD; the
  check stages the small case by setting a knocked panel's extent.
- **Which cube a blow strikes on the vehicle**, for the ram's share: the cube
  at the contact point moved 0.05 m inward (`RobotBody.HIT_PROBE`, as
  `take_hit` finds it), or the nearest standing cube when the point is on an
  edge between cells, as `take_hit` then gives the damage to the nearest.
- **The shake (in the spirit of Task 5's ruling 1).** Every ram shakes the
  camera, the threshold being the rule's own `MIN_RAM_SPEED`, fully at a blow
  of `RAM_FULL_SHAKE_DAMAGE` = 60, a little above the vehicle's 56 at top
  speed, with the same falloff as a strike's: full within 10 m of the camera,
  none from 45 m. With strikes' scale (from 50, full at 300) a full-speed ram
  would shake 0.19, a view moving 0.008 m, which no one would feel in the
  vehicle that rammed. A light prop at full speed (14) shakes 0.23, a bump.
  The bursts are 1 plus that share as big as a shot's.
- **Only the player's robot on wheels rams.** `_ram` runs in `_drive_car`
  only, so on tracks or legs it never runs (the tracks are checked below).
  Enemies do not ram.
- **`knock_over` returns nothing, as the brief gives it.** `_ram` finds the
  falling body by the piece's name under its parent, which `FallingPiece.replace`
  gives it.
- **The capture scenarios live in `DevRunOptions`**, as every earlier stage's
  do; it is not in the brief's file list.

### What a typical ram costs the vehicle

From the test's runs, with the bonuses off as every test has them:

| Ram | Closing speed | Blow | Vehicle loses | Cubes lost |
|---|---|---|---|---|
| head on into a wall, ram first | 14.0 m/s | 56 | 8.4, all of it the ram's | 0 |
| side on into a wall | 14.0 m/s | 56 | 27.7: 21.5 of a wheel, 6.3 of the chassis | 1, of the chassis |
| head on into a siege tank | 14.0 m/s | 56 | 8.4 | 0 |
| a light prop, head on | 14.0 m/s | 14 | 2.1 (computed, not printed by the test) | 0 |
| head on into a siege tank driving at it at 5.6 m/s | 19.6 m/s | 78.4 | not printed by the test; 11.8 if the ram takes it all, as head on into the standing tank | not printed |

A ram cube has 8.75 health, so two full-speed rams on the same cube break it;
the ram has 12. A wheel cube has 30, and any lost cube destroys its wheel
(Task 3b). In the side ram above, the blow broke the chassis cube it struck
(6.25 health) and the rest, 21.5, went to the nearest cube, a wheel's, leaving
it 8.5 short of breaking: a second side ram there breaks the wheel. Where the
contact falls on the side, a wheel or the chassis, changes with how the
vehicle meets the wall.

## Follow-up after the rulings

On top of `e724d5f`, the controller ruled on two of its open points:

1. **The exception between a knocked prop and the vehicle must not last for
   life:** it ends once the prop has settled and no longer overlaps the
   vehicle, and stays while the vehicle is still inside it, so the vehicle
   is never trapped. Done in `PlayerRobot._let_go_of_settled` (see the
   choices); `RamRule`'s description says so.
2. **A ram on a moving robot gets a check:** the same vehicle speed into an
   enemy driving towards it does more damage than into a standing one. The
   code already took the robot's velocity; the check is new.

The test gains `_check_robot_coming`, run in `_check_robots` on its tank, and
`_check_knocked_props_settle`, with their helpers (`_knock`,
`_settle_through`, `_drive_into`, `_passes`, `_overlap_depth` and the
`Driver` node); `_wait_for_ram` takes the index of the first ram to count.

## Fix round 1

The task review's important finding: a full-speed ram on an oncoming robot
depended on where the vehicle started, and the checks passed from starts
that happened to work. A contact whose normal points down, as when the
vehicle's top meets the underside of the siege tank's cannon, gave a closing
speed of about 0, counted as in the way, and the vehicle was stopped with no
ram (see Findings).

- **`RamRule.side_of`** and `PlayerRobot._ram`: a contact is taken along its
  side, the level part of its normal made of length 1; one with no side
  (within `MIN_SIDE` of straight up or down) is taken, with a robot, along the
  level line from the robot's middle to the vehicle's, and with anything
  else is skipped, neither a ram nor in the way (see the closing speed). The
  side is the normal stored with the strike, used for the blow, the
  vehicle's own share and the `rammed` signal.
- **The test** gains `_check_rams_from_any_gap`, with `_ram_from_gap`: in the
  yard, a new vehicle (in place of the player, through `Arena._spawn_player`)
  and a new siege tank each run, at rest, nose to nose, the vehicle from
  start gaps 0.03 m apart from 6.00 m over one tick's travel of the two (8
  for the tank standing, 11 for it driving at the vehicle at 5.6 m/s); from
  every gap the tank must be rammed at no less than 0.97 of the speed the
  two meet at. What a run adds to the arena but the vehicle is freed after
  it: in a draft without that, the ram from 6.09 m with the tank driving at
  the vehicle broke a module off it (8 of its 9 left), and the runs after
  it missed or read odd closing speeds (none, 6.5, 24.7); freeing what each
  run added ended that. `_check_the_rule` checks `side_of`.

## Agent checks

**RED.** `tests/test_m2_stage6.gd` written first, before any of the stage's
code:

```text
> godot --headless --path . -s res://tests/test_m2_stage6.gd
SCRIPT ERROR: Parse Error: Identifier "RamRule" not declared in the current scope.
   at: GDScript::reload (res://tests/test_m2_stage6.gd:82)
...
ERROR: Failed to load script "res://tests/test_m2_stage6.gd" with error "Parse error".
```

Exit code 1 and 31 `SCRIPT ERROR` lines, all parse errors from the missing
`RamRule` and the variables typed from it. Then `RamRule`, `PieceType.light`,
the three data files, `Building.knock_over`, the public `car`, the `rammed`
signal and the `teleport_player` fix went in, but not the ram itself
(`_ram`); after the import registered the new class, the test ran and failed
as expected, exit code 1:

```text
> godot --headless --path . -s res://tests/test_m2_stage6.gd
PASS  RamRule.damage is 0 below 4.0 m/s (0.0 at 3.99 m/s, 0.0 at 2 m/s) and grows with speed and mass from there: for 320 kg 16.0 at 4.0, 32.0 at 8 and 56.0 at 14 m/s; for twice the mass 64.0 at 8
PASS  the ram takes a smaller share of a blow than the rest of the vehicle (0.15 against 0.50), and a thing struck is rammed again after 0.5 s
PASS  the fence panel, the light pole and the barrier are light, the walls, pillars, containers and tanks are not (wrong: none)
PASS  driven into the siege tank at 2 m/s (2.12 at most, W held), the vehicle touches it (yes) and nothing happens: the tank's health 4605.0 to 4605.0, the vehicle's 2362.5 to 2362.5, 0 rams, 0 effects, shake 0.00
FAIL  driven into it at full speed (14.0 m/s, 0.0 closing), the tank loses 0.0 health of 4605.0 (a blow of 0.0), sparks fly (0 bursts) and the camera shakes (0.00); the vehicle loses 0.0
FAIL  the vehicle loses less health ramming a wall with its ram (0.0, 0 cubes, the blow struck none at 0.0 m/s) than with its side (0.0, 0 cubes, the blow struck none at 0.0 m/s)
FAIL  driven into the wall again at full speed within 0.5 s of the ram, it is not rammed again (0); after that it is (0)
FAIL  rammed at full speed (14.0 m/s), the fence panel becomes a falling piece, whole (no), and goes the way the vehicle drove (0.0 m in 0.5 s) while the rest of its building stands (yes); the vehicle keeps at least -0.0 m/s of its speed meanwhile
FAIL  rammed at full speed (14.0 m/s), the light pole becomes a falling piece, whole (no), and goes the way the vehicle drove (0.0 m in 0.5 s) while the rest of its building stands (yes); the vehicle keeps at least -0.0 m/s of its speed meanwhile
FAIL  rammed at full speed (14.0 m/s), a brick wall takes the blow, once (0), its health 90.0 to 90.0, and stands, not knocked over (yes); the vehicle, W held, is stopped (-0.00 m/s)
PASS  the catwalk's west leg knocked over falls whole at (3.0, 0.0, 1.0) ((3.0, 0.0, 1.0)), and the 9 pieces that rested on it fall too (10 fell in all); the east leg stands (yes)
PASS  the tank, on tracks, driven into the south wall at its full speed (7.0 m/s) touches it (yes) and does not ram it: 0 rams, health 4605.0 to 4605.0
m2 stage 6: FAIL (6 failed)
```

The six failures are the ramming checks; the checks that passed at that point
are those of the rule, the data, `knock_over` and what must not happen. The
line numbers and the wording of the ram-against-side check are those of that
draft: the check's text then named the module struck, which the final one
replaced with the health each module type lost.

**RED for the follow-up.** The two new checks written first, on `e724d5f`'s
code. The moving-robot check passed at once, since the closing speed already
took the robot's velocity (its break below shows it can fail). The three
settling checks failed, exit code 1, the exception never ending; the other 13
lines passed and are not repeated:

```text
> godot --headless --path . -s res://tests/test_m2_stage6.gd
FAIL  the fence panel knocked over settles (yes, 1.7 s after the ram) clear of the vehicle (0.00 m inside it) and no longer lets it through (no); driven into, W held, it meets the vehicle (no), which goes 0.000 m into it at most and ends at -0.0 m/s
FAIL  a panel settled through the vehicle (0.98 m inside it) still lets it through (yes), and it drives out, W held (23.2 m), until clear after -0.02 s, when they collide again: it never goes more than 0.000 m into the panel then, and driven back into it, it meets it (no), 0.000 m in at most
FAIL  one settled through the vehicle as small debris (its extent set to 0.5 m) rests on DEBRIS (yes), which the vehicle never meets, and is let go at once (no) though the vehicle is 0.98 m inside it
m2 stage 6: FAIL (3 failed)
```

In the first line the vehicle drove through the panel without touching it
and was stopped further on by something else. After this run the drive
became 4 s instead of 3 (the panel lay 18.6 m from where the vehicle stopped,
which it reached in about 2.3 s), and the first check gained its clause on
the fall. Before it, a first draft laid the staged panel flat on the floor
under the vehicle and measured it 0.00 m inside: the chassis clears the floor
between the wheels (see Findings).

**RED for fix round 1.** The sweep written first, on `a57819e`'s code: exit
code 1, the two sweep lines failing, both from the start the probe found,
6.09 m; the other 16 lines passed and are not repeated:

```text
> godot --headless --path . -s res://tests/test_m2_stage6.gd
FAIL  driven at full speed into a siege tank standing, nose to nose, from 8 start gaps 0.03 m apart over one tick's travel, the vehicle rams it from every one at the 14.0 m/s they meet at (1 short): 6.00: 14.0, 6.03: 14.0, 6.06: 14.0, 6.09: none, 6.12: 14.0, 6.15: 14.0, 6.18: 14.0, 6.21: 14.0
FAIL  driven at full speed into a siege tank driving at it at 5.6 m/s, nose to nose, from 11 start gaps 0.03 m apart over one tick's travel, the vehicle rams it from every one at the 19.6 m/s they meet at (1 short): 6.00: 19.6, 6.03: 19.6, 6.06: 19.6, 6.09: none, 6.12: 19.6, 6.15: 19.6, 6.18: 19.6, 6.21: 19.6, 6.24: 19.6, 6.27: 19.6, 6.30: 19.6
m2 stage 6: FAIL (2 failed)
```

That draft did not yet free what each run added, nor check `side_of`, which
did not exist yet; the break "closing speed along the raw normal" below
gives the same two failures with the final test. An earlier draft swept on a
bare floor of its own, with a new vehicle and tank each run, and passed on
`a57819e`'s code from every gap: there the first contacts were level, and
why the yard differs was not found; the sweep runs in the yard, where the
probe found the miss.

**GREEN.** On fix round 1's tree, from the full run below: exit code 0, no
error or warning.

```text
> godot --headless --path . -s res://tests/test_m2_stage6.gd
PASS  RamRule.damage is 0 below 4.0 m/s (0.0 at 3.99 m/s, 0.0 at 2 m/s) and grows with speed and mass from there: for 320 kg 16.0 at 4.0, 32.0 at 8 and 56.0 at 14 m/s; for twice the mass 64.0 at 8
PASS  the ram takes a smaller share of a blow than the rest of the vehicle (0.15 against 0.50), and a thing struck is rammed again after 0.5 s
PASS  a contact is taken along its side: none for a face straight below ((0.0, 0.0, 0.0)) or nearly above ((0.0, 0.0, 0.0)), the level part, of length 1, of a slanted one ((1.0, 0.0, 0.0)) and of a level one ((0.0, 0.0, -1.0))
PASS  the fence panel, the light pole and the barrier are light, the walls, pillars, containers and tanks are not (wrong: none)
PASS  driven into the siege tank at 2 m/s (2.12 at most, W held), the vehicle touches it (yes) and nothing happens: the tank's health 4605.0 to 4605.0, the vehicle's 2362.5 to 2362.5, 0 rams, 0 effects, shake 0.00
PASS  driven into it at full speed (14.0 m/s, 14.0 closing), the tank loses 56.0 health of 4605.0 (a blow of 56.0), sparks fly (1 bursts) and the camera shakes (0.87); the vehicle loses 8.4
PASS  driven at the same speed (14.0 m/s) into the tank coming at 5.6 m/s, the vehicle closes at 19.6 m/s (14.0 into it standing), strikes a blow of 78.4 (56.0) and the tank loses 78.4 health (56.0)
PASS  driven at full speed into a siege tank standing, nose to nose, from 8 start gaps 0.03 m apart over one tick's travel, the vehicle rams it from every one at the 14.0 m/s they meet at (0 short): 6.00: 14.0, 6.03: 14.0, 6.06: 14.0, 6.09: 14.0, 6.12: 14.0, 6.15: 14.0, 6.18: 14.0, 6.21: 14.0
PASS  driven at full speed into a siege tank driving at it at 5.6 m/s, nose to nose, from 11 start gaps 0.03 m apart over one tick's travel, the vehicle rams it from every one at the 19.6 m/s they meet at (0 short): 6.00: 19.6, 6.03: 19.6, 6.06: 19.6, 6.09: 19.6, 6.12: 19.6, 6.15: 19.6, 6.18: 19.6, 6.21: 19.6, 6.24: 19.6, 6.27: 19.6, 6.30: 19.6
PASS  the vehicle loses less health ramming a wall with its ram at 14.0 m/s (8.4: vehicle_ram 8.4; 0 cubes) than with its side at 14.0 m/s (27.7: wheel 21.5, vehicle_chassis 6.3; 1 cubes)
PASS  driven into the wall again at full speed within 0.5 s of the ram, it is not rammed again (0); after that it is (1)
PASS  rammed at full speed (14.0 m/s), the fence panel becomes a falling piece, whole (yes), and goes the way the vehicle drove (9.4 m in 0.5 s) while the rest of its building stands (yes); the vehicle keeps at least 13.3 m/s of its speed meanwhile
PASS  rammed at full speed (14.0 m/s), the light pole becomes a falling piece, whole (yes), and goes the way the vehicle drove (9.1 m in 0.5 s) while the rest of its building stands (yes); the vehicle keeps at least 13.2 m/s of its speed meanwhile
PASS  the fence panel knocked over lets the vehicle through while it falls (yes), settles (yes, 1.7 s after the ram) clear of the vehicle (0.00 m inside it) and no longer lets it through (yes); driven into, W held, it meets the vehicle (yes), which goes 0.000 m into it at most and ends at -0.0 m/s
PASS  a panel settled through the vehicle (0.98 m inside it) still lets it through (yes), and it drives out, W held (4.4 m), until clear after 1.00 s, when they collide again: it never goes more than 0.000 m into the panel then, and driven back into it, it meets it (yes), 0.000 m in at most
PASS  one settled through the vehicle as small debris (its extent set to 0.5 m) rests on DEBRIS (yes), which the vehicle never meets, and is let go at once (yes) though the vehicle is 0.98 m inside it
PASS  rammed at full speed (14.0 m/s), a brick wall takes the blow, once (1), its health 90.0 to 34.0, and stands, not knocked over (yes); the vehicle, W held, is stopped (-0.00 m/s)
PASS  the catwalk's west leg knocked over falls whole at (3.0, 0.0, 1.0) ((3.0, 0.0, 1.0)), and the 9 pieces that rested on it fall too (10 fell in all); the east leg stands (yes)
PASS  the tank, on tracks, driven into the south wall at its full speed (7.0 m/s) touches it (yes) and does not ram it: 0 rams, health 4605.0 to 4605.0
m2 stage 6: PASS
```

The camera's shake after the tank changes a little from run to run with
where the camera is: 0.85 to 0.87 in this stage's runs. Nothing changed
after the full run of fix round 1. What the checks cover, all in the
district:

- **The rule (brief: the rule):** `damage` at and below `MIN_RAM_SPEED`, at 2
  m/s, and growing with speed and mass; `RAM_SHARE` below `SELF_SHARE`;
  `COOLDOWN` 0.5; the kit's light props marked light and its heavy types not;
  from fix round 1, `side_of`: none for a direction straight down or nearly
  up, the level part made of length 1 of a slanted or level one.
- **Robots (brief: robots):** a siege tank staged in the yard, not attacking,
  driven into from behind. Held at 2 m/s (the speed set each tick, W held)
  the vehicle touches it and nothing happens: no health lost on either side,
  no ram, no effect, no shake. At full speed the tank loses health, sparks
  fly and the camera shakes. The closing speed comes from the `rammed` signal.
- **A robot driving at the vehicle (the ruling's check):** after the standing
  ram and past its cooldown, the tank, its own processing off, is moved by a
  `Driver` node at its full speed, 5.6 m/s (top speed x mobility x the siege
  tank's `speed_scale`), north towards the vehicle coming south at 14 m/s,
  nose to nose. The closing speed must beat the standing one by more than
  half the tank's speed, and the blow and the tank's loss must beat the
  standing ones. Added last among the arena's children, the driver moves the
  tank after the vehicle in each tick, as the tank's own processing would.
- **A ram from any start (fix round 1, the review's check):** the sweep of
  "Fix round 1", for the tank standing and driving at the vehicle: from
  every start gap 0.03 m apart over one tick's travel, the first ram on the
  tank closes at no less than 0.97 of the speed the two meet at, 14.0 or
  19.6 m/s. Each run's vehicle and tank are new, so no run's damage changes
  the next one.
- **The ram (brief: the ram):** the south perimeter wall, head on with the
  ram the gap short of it, then side on, sliding sideways at the same closing
  speed (the side speed set so that one tick's grip leaves 14 m/s). The
  closing speeds must agree within 0.2 m/s.
- **The cooldown:** pressed against the wall and given full speed again
  within 0.5 s, the wall is not rammed again; after it, it is, once.
- **Light props (brief: light props):** a panel of the west fence and the
  yard's south west light pole, each driven into at full speed, W held: it
  becomes a falling piece, whole, the rest of its building stands, and it
  moves the way the vehicle drove. "Keeps more than half its speed" is
  measured as `car.forward_speed` (`CarHandling.forward_speed`), its lowest
  over the 0.5 s after the prop became a falling piece, against half of 14.
- **Knocked props settle and collide again (the ruling's check):** the west
  fence's panel, rammed at full speed and left to fall, lets the vehicle
  through on every tick of its fall, settles clear of the vehicle, and the
  exception has ended; the vehicle, turned towards it where it stopped and
  driven at it for 4 s, W held, touches it, ends stopped, and never goes more
  than `OVERLAP_TOLERANCE` = 0.02 m into it. A panel of the east fence,
  knocked over and staged to settle standing across the vehicle's middle,
  still lets the vehicle through; the vehicle drives out, and from the tick
  the exception ends it is never inside the panel; driven back into it, it
  meets it. A third, staged the same way with its extent set under
  `SMALL_DEBRIS`, settles on DEBRIS and is let go at once, the vehicle inside
  it. The test measures how deep the vehicle is with its own query, the
  deepest contact of the piece's collider with the vehicle's
  (`collide_shape`), not the code's (`intersect_shape`, any contact).
- **Heavy pieces (brief: heavy pieces):** a brick wall of the workshop's
  side, driven into at full speed, W held: it takes the blow once, stands as
  the same `BuildingPiece`, and the vehicle is stopped.
- **`knock_over` with something on it:** the catwalk's west leg, knocked
  over directly: it falls whole at the velocity given, the deck and the
  eight railings fall with it in the same `pieces_fell`, and the east leg
  stands. No check depends on where a falling piece lands; the settling
  check turns the vehicle towards wherever the panel came to rest.
- **Only wheels ram:** the tank, on tracks, driven into the south wall at
  its top speed of 7 m/s, touches it and rams nothing.

**The checks can fail.** Each of these breaks one change on purpose, runs the
test and puts the change back (`<scratch>/mutate.py` on `e724d5f`, then
`<scratch>/mutate_fix.py` on the follow-up's tree and `<scratch>/mutate_round1.py`
on fix round 1's, the files' checksums the same afterwards); each exits with
code 1. On `e724d5f`:

- **`RAM_SHARE` as large as `SELF_SHARE`:** 2 fail, `0.50 against 0.50` and
  the head-on ram costing more than the side (`27.9` against `27.5`).
- **No cooldown:** 1 fails, `it is not rammed again (1)`.
- **The speed through a prop not kept:** 2 fail, `keeps at least -0.0 m/s`
  for the fence panel and for the light pole.
- **Light props treated as heavy pieces:** 2 fail, the panel and the pole
  not falling whole (`whole (no)`).
- **`knock_over` without letting fall what rested on the piece:** 1 fails,
  `the 0 pieces that rested on it fall too`.

On the follow-up's tree:

- **Never let go (`_let_go_of_settled` not called):** 3 fail, the three of
  the follow-up's RED run.
- **Let go while the vehicle is inside:** 1 fails: the panel settled
  through the vehicle no longer lets it through (`still lets it through
  (no)`), and the vehicle, 0.52 m inside it, drives out `0.0 m`, W held: it
  is trapped.
- **Let go before the piece settles:** 2 fail: the falling light pole stops
  the vehicle (`keeps at least -0.0 m/s`), and the fence panel no longer lets
  it through while it falls (`(no)`).
- **Small debris kept while the vehicle is inside:** 1 fails, `let go at
  once (no)`.
- **The closing speed without the robot's velocity:** 1 fails, `closes at
  14.0 m/s (14.0 into it standing)`, a blow of 56.0 against 56.0.

A probe, not a break: with the test's driver moved first among the arena's
children, so that the tank moves before the vehicle in each tick, the test
exits with code 0 and the vehicle closes at the same 19.6 m/s.

On fix round 1's tree:

- **The closing speed along the raw normal (the side and its fallback
  removed):** 2 fail, the two sweep lines, each with `6.09: none` (`1
  short`), as in the RED run.
- **No fallback for a robot (a contact with no side skipped, robot or
  not):** 2 fail, the same two lines: skipped, the contact under the
  cannon is still no ram, and no later contact rams the tank either.
- **`side_of` not made of length 1:** 1 fails, the rule's line, the slanted
  side `(0.6, 0.0, 0.0)` and the level one `(0.0, 0.0, -2.0)`.

**Other suites.** On fix round 1's tree, each run as
`godot --headless --path . -s res://tests/<suite>.gd`, one after the other,
`test_m2_stage6` first:

| Suite | Checks passed |
|---|---|
| `test_m2_stage6` | 19 |
| `test_m2_stage1` | 22 |
| `test_m2_stage2` | 24 |
| `test_m2_stage3` | 19 |
| `test_m2_stage3b` | 20 |
| `test_m2_stage3c` | 31 |
| `test_m2_stage4` | 24 |
| `test_m2_stage4b` | 19 |
| `test_m2_stage5` | 18 |
| `test_mount_bench` | 16 |
| `test_stage1` | 10 |
| `test_stage2` | 26 |
| `test_stage2b` | 16 |
| `test_stage2c` | 26 |
| `test_stage2d` | 13 |
| `test_stage3` | 19 |
| `test_stage4` | 31 |
| `test_stage5` | 47 |
| `test_stage6` | 29 |

Each exits with code 0, ends with its `PASS` line and prints no failure, error
or warning; no test of the stages before was changed, and each passes as many
checks as in stage 5's evidence. `check_physics_engine` exits with code 0 and
prints only the Jolt pin-joint warning it printed before. The import,
`godot --headless --path . --editor --quit`, exits with code 0 and prints no
error or warning. On `e724d5f` the same suites passed the same checks, in two
full runs, `test_m2_stage6` with its 12 checks of then, and on `a57819e` in
one, with its 16.

No frame-time bench was run: the brief asks for none, and the ram reads the
contacts of the move the vehicle already made, once a tick.

## Native captures

```text
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-6-fence.png --scenario=ram --capture-frames=152
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-6-enemy.png --scenario=ram --capture-frames=183
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-6-pole.png --scenario=ram-pole --capture-frames=150
> godot --path . --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-6-wall.png --scenario=ram-wall --capture-frames=160
```

Made on `e724d5f`, as the clips below. The follow-up changes nothing they
show: a knocked prop in them is still falling, when it lets the vehicle
through as before. Each run exits with code 0 and prints, after the
engine's banner, only its rams and its `capture ... saved` line (no shader,
script or engine error). The rams, the same in every run: in `ram`, the
fence's `Panel1` 143 frames in at 14.0 m/s (a blow of 14.0) and the siege tank
179 frames in at 14.0 m/s (56.0); in `ram-pole`, the `LightPole` 130 frames in
at 14.0 m/s (14.0), and, in a first run of 300 frames, the perimeter's
`WallWest` 235 frames in; in `ram-wall`, the annex's `WallFront0` 123 frames
in at 14.0 m/s (56.0). Seen in the captures, from a camera behind
and to the left of the vehicle, looking down:

- **`m2-stage-6-fence.png`** (9 frames after the fence): the vehicle's front
  through the line of the west fence, the fence's other panels standing in
  the foreground. The panel it struck tips ahead of it, a dark panel beside
  the turret, with a spark streak; the siege tank stands side on beyond, by
  the containers.
- **`m2-stage-6-enemy.png`** (4 frames after the tank): the vehicle's front
  against the siege tank's right side, a starburst of white sparks where they
  meet. Behind the vehicle, a dust cloud rises where the panel stood, and the
  next panel of the fence stands alone at the gap.
- **`m2-stage-6-pole.png`** (20 frames after the pole): the light pole tipping
  away over the vehicle's front, its lamp high to the left, while the vehicle
  drives on; the cloud at the pole's foot and a few orange spark streaks
  behind and right of the vehicle.
- **`m2-stage-6-wall.png`** (37 frames after the wall): the vehicle stopped
  against the brick below a window of the annex's front, seen from its left.
  Its nose meets the wall with no gap: the ram's teeth, which reach about
  0.35 m past its cubes, are inside the wall and do not show, so the vehicle
  looks pressed into the brick. The dust and chips of the hit are between
  the vehicle and the wall and do not show either.

### Clips

```text
> godot --path . --resolution 1600x900 --write-movie <scratch>/ram-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/ram-clip-end.png --scenario=ram --capture-frames=240
> godot --path . --resolution 1600x900 --write-movie <scratch>/pole-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/pole-clip-end.png --scenario=ram-pole --capture-frames=200
> godot --path . --resolution 1600x900 --write-movie <scratch>/wall-clip.avi --fixed-fps 30 res://scenes/district.tscn -- --capture=<scratch>/wall-clip-end.png --scenario=ram-wall --capture-frames=170
> ffmpeg -ss <start> -i <scratch>/<name>.avi -an -c:v libx264 -pix_fmt yuv420p -crf 26 -preset slow -movflags +faststart <card>/captures/m2-stage-6-<name>.mp4
```

Each Godot run exits with code 0 and no error, with the same rams as above.
The movie writer keeps its default size, so the clips are 1152 x 648 at 30
frames a second. Each is cut to start late in the run-up (`<start>` 1.6 s,
1.5 s and 1.4 s), since the vehicle needs 2 s to reach its top speed.

- **`m2-stage-6-ram-clip.mp4`** (2.4 s): the clip the brief asks for. The
  vehicle drives at the west fence and through it without slowing: the panel
  it strikes tips over and is thrown ahead, low, towards the siege tank,
  with a few sparks; a moment later the vehicle's front strikes the tank's
  side in a burst of sparks, the view jolts, and the vehicle stays against
  the tank, which does not move. A dust cloud rises at the fence's gap
  behind it.
- **`m2-stage-6-pole-clip.mp4`** (1.9 s): the vehicle drives into the light
  pole; the pole tips away over its front and goes on falling ahead of it
  while the vehicle drives on beneath it, its foot passing through the
  vehicle's nose (the collision exception), dust rising where it stood.
- **`m2-stage-6-wall-clip.mp4`** (1.5 s): seen from the vehicle's left, it
  drives at the annex's front and stops dead against it, the view jolting.

The jolt, measured between frames of the clips by phase correlation of a band
of the view near the top: in the ram clip the view moved 0 pixels a frame
before the tank, then 1 to 4 pixels a frame, back and forth, for the 7 frames
(0.23 s) after; in the wall clip it panned a steady 6 pixels a frame after
the vehicle, then moved 1 to 2 pixels a frame, back and forth, for 6 frames.

## Findings

- **From behind, a ram's effects are often hidden by the vehicle itself**:
  the contact is at its front, where the gameplay camera does not see.
  Sparks showed in the fence and tank rams; against the annex's front, met
  square, the dust and chips stay between the vehicle and the wall, and only
  the stop and the shake show.
- **A knocked prop flies.** At 1.5 times the vehicle's speed after the blow
  it leaves at about 20 m/s: in the test's runs the fence panel moved 9.4 m
  and the pole 9.1 m in 0.5 s. In the `ram` scenario the panel is thrown
  towards the tank beyond, and as a falling piece its crush rule can strike
  what it meets (12 x 20 x 0.1 = 24 for a panel at that speed).
- **The vehicle overtakes a falling pole's foot**: the pole's top falls
  ahead of the vehicle while its foot ends up inside the vehicle's nose,
  which it passes through.
- **Before fix round 1, a full-speed ram on a tank could do nothing,
  depending on where the vehicle started.** On `a57819e`, a probe staged the
  moving-robot check from twelve start gaps 0.03 m apart (the two close 0.33
  m a tick) on one tank: the vehicle closed at 19.6 m/s from nine, at 18.4
  from the last two, 6.30 and 6.33 m, on the tank the runs before had struck
  (with a new tank each run, as in the fix round's sweep, 6.30 m gave 19.6),
  and from one, 6.09 m, did not ram at all. The cause, from the contact: the
  siege tank's heavy cannon reaches about 0.87 m past its hull, its
  underside 2.0 m up, the height of the vehicle's chassis top. Met there, a
  hair below, the vehicle's first contact with the tank had a normal
  pointing straight down, along which the closing speed was 0: no ram, and
  the contact stopped the vehicle, which then pressed on below 1 m/s, too
  slow to ram. The fix round's sweep, with a new vehicle and a new tank each
  run, found the same start missing for the standing tank too.
- **A robot driving into the vehicle standing still is not rammed.** A probe:
  the tank driven at 5.6 m/s into the vehicle, which stood still, touched it
  on 51 of 90 ticks with no ram; the tank's own move stops it against the
  vehicle, so the vehicle reads it standing.
- **Settled rubble stops the vehicle dead, however low.** The fence panel the
  check knocked over lay flat on the floor, about 0.45 m high (its centre
  0.225 m up), 18.6 m from where the vehicle stopped; driven at it, W held,
  the vehicle met it at 14 m/s, rammed it (a probe: 14.0 m/s closing, a blow
  of 56, the vehicle taking its share) and stopped, as against a wall (the
  test's line ends at -0.0 m/s).
- **The exception must last the fall.** Ended as soon as a falling prop no
  longer overlapped the vehicle, the light pole it knocked over stopped it
  (the break above).
- **And it must last while the vehicle is inside.** Ended at once when the
  piece settled, the panel staged through the vehicle trapped it: W held, it
  moved 0.0 m.
- **The vehicle's chassis clears the floor between its wheels.** A panel
  laid flat on the floor under its middle met none of its colliders, so the
  check stands the panel across the vehicle instead.
- **A first test draft staged the heavy-piece check off the wall's middle**
  (at z -41, with half the vehicle's width past the wall's end): the vehicle
  stopped against something else there and recorded no ram of the wall. At
  z -39 it meets that wall alone.

## Open after this stage

- **Not seen by the owner.** To try in the game: whether ramming feels right
  (the blow against robots and walls, the cost to the vehicle, the speed
  kept through props) and whether the shake of a ram is too strong or too
  weak. The numbers are a first balance. Also whether rubble the vehicle
  knocked over should stop it dead once settled, low as it lies (see
  Findings).
- **How fast a knocked prop flies** (about 20 m/s, see Findings): for the
  owner at Task 7, by the controller's ruling.
- **A ram hidden from the camera** shows only through the stop and the shake
  (see Findings): for the owner at Task 7, by the controller's ruling.
- **Enemies do not ram,** and a robot driving into the vehicle standing
  still does it no harm (see Findings); the brief asks only for the
  vehicle.
- **A contact with no side on anything but a robot,** such as a building's
  overhang met at the vehicle's top, is no ram and does not count as in the
  way. Whether one can stop the vehicle, as the cannon's underside did
  before fix round 1, was not measured.
- **`test_m2_stage3c`'s wait for a reloaded scene,** unreliable under load
  before this stage (see stage 5's evidence); it passed in every full run of
  this stage.
