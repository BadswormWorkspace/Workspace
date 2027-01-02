# Scrap Arena: the values that stood only in the scripts

Issue #399, 2027-01-02, by ilan-gameplay-programmer, asked by the producer. A document only: nothing was run.

The first version of the game keeps part of its numbers in data files, and part inside its scripts, as constants or
as defaults that a data file does not change. This page holds the second part, so that nobody needs the old files to
know a rule. It goes with [which rules the move copies, and what checks them](unreal-move-rules.md), which says what
would notice a wrong copy, and with the [rules and numbers](baseline-rules.md), which say how each rule works.

**Nothing here is a new decision.** These are the values the game has, whether or not the owner has approved each.

- **Read from** the tags `scrap-arena/rules-source` (`285d703`) and `scrap-arena/before-cleanup-2027-01-02`
  (`8f761fe6`). Every value in the tables is the same in both.
- **Name** is the constant's name, in the file named above its table, under `projects/scrap-arena/game/scripts/`.
  Where a table has more than one file, a name is in one of them only, or the first file counts.
- **In Unreal** is its name in `Rules/GameData.h` or `Rules/PieceData.h`, at `76e065d1` (#552). "By part" and "by
  piece" mean that each part or piece has its own there. **"No" means: not in those two files.** Other code may hold it,
  written by hand.
- Lengths are in metres, times in seconds, angles in degrees. Mass, health, damage and scrap have no unit. A step
  is 1/60 of a second.

## What stands out

- **How fast tracks turn the hull, 60° a second, is in neither of Unreal's data files.** The `TurnRate` of a part
  there is the joint's, 90.
- **No value of those two files differs** from the scripts, among those on this page.
- **One value written by hand does:** the aim reaches 300 m in the scripts and 200 m in Unreal (`AimDistance` in
  `ScrapVehicle.cpp`, at `76e065d1`). Reported, not changed.
- **Ramming, upgrades, prices, the enemies' choices and the limits on effects and sounds** are in neither file.

## The ram that has stopped (#418)

**The rule:** a part that has stopped does nothing. So a vehicle whose ram has stopped takes the share of a blow that
any other part takes, 0.5. **The scripts break it:** they look at whether the part struck is a ram, and not at whether
it still works, so the vehicle goes on taking 0.15. The defect is not to be copied.

| Cubes left of the ram's 12 | The ram | Share by the rule | Share in the scripts |
|---|---|---|---|
| 12 to 8 | works | 0.15 | 0.15 |
| **7 to 4** | has stopped, and stays on | **0.5** | **0.15, wrong** |
| 3 or fewer | is destroyed, and comes off | 0.5, in the part behind it | 0.5 |

The limits come from 60% and 30% of 12 cubes: 7.2 and 3.6.

**The check to write,** with its numbers by hand: a blow of 20 with 12 cubes takes 3 from the vehicle; the same blow
with 7 cubes takes 10. The old test measured 3 in the second case too, and marks it as a known failure
(`tests/test_certification.gd`). A check with the ram whole, or gone, sees nothing.

## The values

### A part, where its own file says nothing

Source: `robots/module_type`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Health of a cube | 30 | `cube_health` | by part |
| Mass of a cube | 6 | `cube_mass` | by part |
| Share of its cubes from which it works | 0.6 | `working_threshold` | by part |
| Share of its cubes under which it is destroyed | 0.25 | `damaged_threshold` | by part |
| Thrust | 0 | `thrust` | by part |
| Top speed | 9 m/s | `top_speed` | by part |
| Acceleration | 40 m/s² | `acceleration` | by part |
| Tracks turn the hull | 60° a second | `turn_rate_degrees` | no |
| A joint turns what it carries | 90° a second | `joint_turn_rate_degrees` | by part |
| How far a joint turns each way; 180 is all round | 180° | `yaw_limit_degrees` | no |
| Time between shots | 0.5 s | `fire_interval` | by part |
| Speed of a shot | 50 m/s | `projectile_speed` | by part |
| Damage of a shot | 10 | `damage` | by part |
| Share of the damage dealt as a blast | 0 | `blast_share` | by part |
| Radius of the blast | 0 m | `blast_radius` | by part |
| Push of the blast | 0 m/s | `blast_push` | by part |
| Arc across, in all | 150° | `arc_degrees` | by part |
| Lowest angle | -30° | `min_pitch_degrees` | by part |
| Highest angle | 45° | `max_pitch_degrees` | by part |

The parts of the game that count on one of these:

| Value | Parts that take it |
|---|---|
| Works from 0.6 | every part |
| Destroyed under 0.25 | every part but the glacis and the ram, whose files say 0.3 |
| The hull turns by 60° a second | the track. Neither data file of Unreal holds it |
| A joint turns by 90° a second, with no limit | the tank's turret ring and the vehicle's turret |
| 10 damage, lowest angle -30° | the vehicle's gun |

### Levels, and the grid

Source: `robots/robot_module`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Side of a cube | 0.5 m | `CELL_SIZE` | `CellSize` |
| Highest level | 3 | `MAX_LEVEL` | no |
| Health added by each level over the first, as a share | 0.25 | `HEALTH_PER_LEVEL` | no |
| Function added by each level over the first, as a share | 0.2 | `FUNCTION_PER_LEVEL` | no |
| How far past its cube a muzzle is; shots start there | 0.45 m | `MUZZLE_REACH` | `MuzzleReach` |

### Bonuses

Source: `robots/bonus_rules`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Damage a shielded part takes, as a share | 0.75 | `SHIELDED_DAMAGE` | `ShieldedDamage` |
| Damage of a weapon linked to another, as a share | 1.2 | `PAIRED_DAMAGE` | no |
| Time between shots under fire control, as a share | 0.8 | `FIRE_CONTROL_INTERVAL` | no |

### A machine

Source: `robots/robot_body`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Top speed before it has had any wheel or track | 9 m/s | `DEFAULT_TOP_SPEED` | no |
| Acceleration, the same | 40 m/s² | `DEFAULT_ACCELERATION` | no |
| Turn of the hull, the same | 60° a second | `DEFAULT_TURN_RATE_DEGREES` | no |
| A destroyed cube leaves along the shot at | 3 m/s | `FRAGMENT_SPEED` | `FragmentSpeed` |
| A stopped part is darkened to this share of its light | 0.55 | `DAMAGED_BRIGHTNESS` | no |

Written inside the functions, with no name:

- **A part that comes off** leaves with the machine's speed, plus 2 m/s away from a point
  1 m over the machine's origin, plus 2 m/s up. It weighs 1 at least.
- **A joint with a limit** changes side only if the other limit is nearer by more than 10°. No
  joint of the game has a limit.

### Flying cubes

Source: `robots/cube_fragment`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| A fragment lasts | 4 s | `LIFETIME` | no |
| of which it shrinks for the last | 0.6 s | `SHRINK_SECONDS` | no |
| At most this many at once; the oldest goes first | 160 | `MAX_ALIVE` | `MaxAlive` |

Inside the functions: a random push of up to 1 m/s each way across, 1.5 to 3 m/s up, and up to 6 radians a
second of spin about each axis. It collides as a box of 0.8 of a cube, and weighs 0.2 at least.

### The hole of a hit

Source: `robots/hole_rule`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| How far inside the surface the cube struck is looked for | 0.05 m | `PROBE` | `Probe` |
| How much a distance along the shot counts, against one across | 0.5 | `DEPTH_WEIGHT` | `DepthWeight` |
| How far the damage left over can go, so measured | 1.5 m | `REACH` | `Reach` |

### Shots

Source: `projectile_system`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| A shot lasts | 3 s | `LIFETIME` | `Lifetime` |
| Most shots at once | 4096 | `max_projectiles` | no |
| Push on a loose body, for each m/s of the shot | 0.15 | `impulse_per_speed` | `ImpulsePerSpeed` |
| Radius of the player's shot, as drawn | 0.12 m | `radius` | no |

The enemies' shots are 0.28 m in radius: that is in their data files (`projectile_radius`).

### Blasts

Source: `chains/explosion`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| What each cube on the line lets through | 0.5 | `SHIELD_SHARE` | `ShieldShare` |
| What a brick cube lets through to the cubes of buildings behind it | 0.9 | `BRICK_SHARE` | `BrickShare` |
| A line this near to a box's faces only touches it | 0.001 m | `TOUCH` | `Touch` |

The radius, the damage and the push of a blast are the weapon's. `chains/reaction` has defaults too
(6 m, 45, 8 m/s), and no weapon of the game uses them.

### Driving on wheels

Source: `robots/car_handling`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Steering angle, standing | 34° | `MAX_STEER` | `MaxSteer` |
| Steering angle, at top speed | 9° | `MIN_STEER` | `MinSteer` |
| How fast the wheels steer | 120° a second | `STEER_RATE` | `SteerRate` |
| Top speed backwards, as a share | 0.4 | `REVERSE_SHARE` | `ReverseShare` |
| Braking | 22 m/s² | `BRAKE` | `Brake` |
| Slowing with no key held | 2.5 m/s² | `DRAG` | `Drag` |
| Sideways speed falls by exp(-this) a second | 6 | `GRIP` | `Grip` |
| Shortest wheelbase counted | 1 m | `MIN_WHEELBASE` | `MinWheelbase` |

Unreal has the angles in radians. Inside `robots/wheel_motion`: with no wheel left at one end, the wheelbase is
0.6 of the machine's length.

### Wheels and body, as they are seen

Source: `robots/wheel_motion`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| How far a wheel rides up or down | 0.15 m | `TRAVEL` | no |
| How fast it follows the ground, a second | 12 | `FOLLOW` | no |
| How far the load moves a wheel, for each m/s² across | 0.008 m | `ROLL_PER_ACCELERATION` | no |
| The same, for each m/s² along | 0.005 m | `PITCH_PER_ACCELERATION` | no |
| How far the body drops at a corner with no wheel, at most | 0.25 m | `LOST_DROP` | no |
| A wheel this near to the middle holds up both sides | 0.25 m | `MIDDLE` | no |

Only what is seen moves: colliders, aim and hits stay. Unreal's `Middle` belongs to another rule with the same
name and value, a side that drags (#377).

### Ramming

Source: `robots/ram_rule`, `player_robot`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Slower than this, no ram | 4 m/s | `MIN_RAM_SPEED` | no |
| Damage for each unit of mass and m/s | 0.0125 | `DAMAGE_PER_MASS_SPEED` | no |
| Share of the blow that the one who rams takes | 0.5 | `SELF_SHARE` | no |
| The same, where its ram touched | 0.15 | `RAM_SHARE` | no |
| Share of the blow on a light prop | 0.25 | `LIGHT_SHARE` | no |
| A loose part gives way up to this share of the vehicle's mass | 0.25 | `LOOSE_SHARE` | no |
| and if it is more than this many times as high as thick | 2 | `UPRIGHT` | no |
| What stands this near ahead of it holds it up | 0.5 m | `HOLD_REACH` | no |
| What is knocked over leaves at this many times the vehicle's speed after the blow | 1.5 | `KNOCK_SPEED` | no |
| The same thing is rammed again after | 0.5 s | `COOLDOWN` | no |
| A direction this near to straight up or down has no side, as a sine | 0.1 | `MIN_SIDE` | no |
| A part broken through is met again once this far | 1 m | `LET_GO` | no |
| Inside something by less than this, it only touches it | 0.03 m | `TOUCH` | no |

The smaller share is for a ram that works: see [the ram that has stopped](#the-ram-that-has-stopped-418).

### A loose part on a machine

Source: `robots/debris`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| It lies on the machine when the push points up by this much, out of 1 | 0.5 | `LIES_ON` | no |
| Its friction meanwhile, against 1 | 0.05 | `RIDING_FRICTION` | no |
| It meets machines again after this long without touching one | 0.25 s | `LEFT_SECONDS` | no |

### Materials of the buildings

Source: `structures/piece_type`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Side of a cube | 0.5 m | `CELL` | no |
| Mass of a cubic metre, where the piece's file gives none | 8 | `density` | by piece |
| Health of a cube | glass 1, wood 10, brick 15, sheet metal 16, asphalt 20, concrete 25, steel 40 | `CUBE_HEALTH` | `Materials` |
| How much harder a blast or a landing strikes | brick 2, the others 1 | `IMPACT_MULTIPLIER` | `Materials` |

The density of 8 is that of `barrier`, `brick_wall`, `window_wall`, `concrete_wall`, `concrete_pillar`,
`floor_slab` and `catwalk_deck`.

### What stands, and how it comes apart

Source: `structures/support_graph`, `structures/cube_hits`, `structures/building`, `structures/building_piece`, `structures/piece_view`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Two faces this near meet | 0.01 m | `EPSILON` | `Epsilon` |
| Two distances this near are equal: the first cube in order goes | 0.0001 m | `TIE` | `Tie` |
| A group of this many cubes or fewer crumbles | 2 | `CRUMBLE_CUBES` | `CrumbleCubes` |
| Parts that may break on landing in a step | 1 | `BREAKS_PER_STEP` | `BreaksPerStep` |
| With this many falling, a landing breaks glass only | 300 | `MAX_BROKEN_FALLING` | `MaxBrokenFalling` |
| A piece collides this much narrower than its place | 0.05 m | `JOINT` | `Joint` |
| Shortest long side a landing can crack | 3 m | `CRACK_MIN_SIDE` | `CrackMinSide` |
| Most cracks from a landing | 3 | `MAX_CRACKS` | `MaxCracks` |

### Falling

Source: `structures/falling_piece`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Damage for each unit of mass and m/s | 0.1 | `CRUSH_PER_MASS_SPEED` | `CrushPerMassSpeed` |
| Nothing below | 2 m/s | `MIN_CRUSH_SPEED` | `MinCrushSpeed` |
| Most damage of a strike | 300 | `MAX_CRUSH` | `MaxCrush` |
| The same thing is struck again after | 0.5 s | `STRIKE_COOLDOWN` | `StrikeCooldown` |
| At rest below this speed | 0.2 m/s | `REST_SPEED` | `RestSpeed` |
| for this long | 0.5 s | `REST_SECONDS` | `RestSeconds` |
| Frozen after | 10 s | `MAX_FALL_SECONDS` | `MaxFallSeconds` |
| but not if faster than | 0.5 m/s | `MAX_FREEZE_SPEED` | `MaxFreezeSpeed` |
| What holds it is looked for this far down | 0.05 m | `REST_PROBE` | `RestProbe` |
| It wakes if what holds it has moved by this, or turned by as many radians | 0.02 m | `SUPPORT_SHIFT` | no |
| Most pieces looked through for something that moves | 16 | `HEAP_WALK` | no |
| Small debris is shorter than | 1 m | `SMALL_DEBRIS` | `SmallDebris` |
| A hard landing takes at least | 5 m/s | `LANDING_MIN_SPEED` | `LandingMinSpeed` |
| within | 0.1 s | `LANDING_WINDOW` | `LandingWindow` |
| Its damage for each unit of mass and m/s lost | 0.25 | `LANDING_PER_MASS_SPEED` | `LandingPerMassSpeed` |
| Most speed upwards after a step | 0.3 m/s | `MAX_REBOUND` | `MaxRebound` |

Inside the functions: one faster than the limit when it should freeze has as long again, so 20 s in all.

### Salvage and workshop

Source: `arena`, `workshop/inventory`, `workshop/design_rules`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Picked up within, across | 2.5 m | `PICKUP_RADIUS` | `PickupRadius` |
| and within, up or down | 3 m | `PICKUP_HEIGHT` | `PickupHeight` |
| Scrap for a cube | 0.5 | `SCRAP_PER_CUBE` | `ScrapPerCube` |
| Scrap for a level | 24 for level 2, 48 for level 3 | `UPGRADE_COSTS` | no |
| Scrap for a lost wheel | 12 | `WHEEL_PRICE` | no |

A whole part pays half a scrap for each of its cubes, rounded to the nearest (a half goes up). In the field it is
half for each cube still standing, rounded down, and at most half of that price, rounded down.

### The enemies' choices

Source: `enemies/enemy_robot`, `arena`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| First attack, after it appears | 2.5 s | `FIRST_ATTACK_DELAY` | no |
| and this much later for each place in the wave | 0.7 s | `ENEMY_ATTACK_STAGGER` | no |
| Enemies that attack at a time | 1 | `MAX_ATTACKING_ENEMIES` | no |
| When it cannot attack, it tries again after | 0.3 s | `RETRY_SECONDS` | no |
| It picks its way again every | 0.25 s | `STEER_INTERVAL` | no |
| It goes round what is within | 2 m | `LOOK_AHEAD` | no |
| Ways it tries, in this order | 0°, 35°, -35°, 70°, -70°, 110°, -110° | `DETOURS` | no |
| It drives when the hull is within this of the way | 45° | `TRACK_ALIGN_DEGREES` | no |
| It reverses when the way is beyond | 110° | `TRACK_REVERSE_DEGREES` | no |
| It looks for another place after this long without a shot | 2 s | `PATIENCE` | no |
| Cells looked at in a step | 4 | `SEARCH_CELLS` | no |
| It has arrived when nearer than | 1 m | `ARRIVED` | no |
| A place it comes no nearer to is dropped after | 3 s | `GIVE_UP` | no |

Inside the functions: "nearer" means by more than 0.1 m, and an enemy out of range counts as held there when
slower than 0.3 m/s. The aim ahead of the player is worked out in two rounds, each with the time the shell needs to
reach the place found before.

Distance, pause, range, warning and lock are in the enemies' data files, and both enemies of the game set them all.

### Looking for a place to fire from

Source: `enemies/firing_spot_search`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Side of a cell | 2 m | `CELL` | no |
| Most cells in a search | 2500 | `MAX_CELLS` | no |
| Room kept at each side of the hull | 0.5 m | `MARGIN` | no |
| None is kept this near to the start | 4 m | `WAY_OUT` | no |
| It looks for obstacles from this high | 0.3 m | `LIFT` | no |

### An enemy without weapons

Source: `enemies/ram_attack`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| It backs off | 6 m | `BACK_OFF` | no |
| for this long at most | 3 s | `BACK_OFF_SECONDS` | no |
| A charge is over after this long | 1 s | `NO_NEARER_SECONDS` | no |
| without coming nearer by | 1 m | `NEARER` | no |
| Slower than this, it does not yet pass anything | 1 m/s | `PASSING_SPEED` | no |
| It stands still, and may warn, below | 0.1 m/s | `STANDING_SPEED` | no |

### A run

Source: `arena`, `levels/district_level`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| An enemy with no room tries again every | 1 s | `SPOT_RETRY_SECONDS` | no |
| The end screen comes after | 2 s | `END_PAUSE_SECONDS` | no |
| A message stays for | 3 s | `MESSAGE_SECONDS` | no |
| Places tried round a point | the point, then 6 m east, west, south and north | `ENEMY_SPOT_OFFSETS` | no |
| The wall round the district, high | 4 m | `WALL_HEIGHT` | no |
| and thick | 1 m | `WALL_THICKNESS` | no |
| The district | 100 m west to east, 90 m north to south | `SIZE` | no |
| The open yard, square | 44 m | `YARD_SIZE` | no |

The waves: one siege tank; two siege tanks; the leader, which is the tank at level 3,
and a siege tank. Where everything stands is in
[the district](#the-district).

### Camera and aim

Source: `camera_rig`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Distance | 7 m | `spring_length` | no |
| Field of view, top to bottom | 70° | `FOV` | no |
| Lowest view | -55° | `min_pitch_degrees` | no |
| Highest view | 25° | `max_pitch_degrees` | no |
| Highest view under a roof | 60° | `max_pitch_under_cover_degrees` | no |
| A roof is within | 20 m | `cover_height` | no |
| Out of it, the view comes down by | 120° a second | `COVER_RELEASE_DEGREES_PER_SECOND` | no |
| The pivot is over the machine's top by | 1.4 m | `OVER_TOP` | no |
| and over the ground by at least | 3 m | `LEAST_PIVOT` | no |
| The view comes back in | 0.15 s | `LOOK_BACK_SECONDS` | no |
| The aim reaches | 300 m | `aim_distance` | no |
| Turn for each pixel of the mouse | 0.0025 radians | `mouse_sensitivity` | no |
| The camera keeps off walls by a ball of | 0.35 m | `PROBE_RADIUS` | no |
| and a gap of | 0.1 m | `PROBE_GAP` | no |
| No ceiling comes nearer to the lens than | 0.3 m | `LENS_RADIUS` | no |
| Pushed this near to the machine, it rises | 2 m | `RISE_WITHIN` | no |
| by this much at most | 3 m | `RISE` | no |
| How fast it rises, a second | 12 | `RISE_FOLLOW` | no |

Inside the functions: the view starts at -15°, and the arm stops 0.2 m before what it meets.

### Shake, kick and recoil

Source: `camera_rig`, `effects/shot_recoil`, `effects/impact_effects`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| The strongest shake moves the view by; it goes as the square | 0.22 m | `SHAKE_OFFSET` | no |
| It dies away in | 0.5 s | `SHAKE_SECONDS` | no |
| It changes direction, times a second | 9 | `SHAKE_RATE` | no |
| A full kick widens the view by | 8° | `KICK_FOV_DEGREES` | no |
| and lifts it by | 0.24 m | `KICK_LIFT` | no |
| It comes on in | 0.03 s | `KICK_IN_SECONDS` | no |
| and is over after | 0.5 s | `KICK_SECONDS` | no |
| The gun slides back by | 0.65 m | `SLIDE` | no |
| in | 0.05 s | `SLIDE_SECONDS` | no |
| and returns in | 0.7 s | `RETURN_SECONDS` | no |
| The machine is shoved back by | 0.16 m | `SHOVE` | no |
| and tipped by | 3.4° | `TIP_DEGREES` | no |
| in | 0.06 s | `ROCK_IN_SECONDS` | no |
| It swings, times a second | 1.5 | `ROCK_RATE` | no |
| Its damping | 3.5 | `ROCK_DAMPING` | no |
| It is still after | 1.1 s | `ROCK_SECONDS` | no |
| Shake of the player's cannon, with a full kick | 0.45 | `OWN_SHOT_SHAKE` | no |
| Shake of another's, beside the camera | 0.55 | `OTHER_SHOT_SHAKE` | no |
| A blow shakes fully up to | 10 m | `SHAKE_NEAR` | no |
| and not at all from | 45 m | `SHAKE_FAR` | no |
| A falling part shakes from this damage; fully at 300 | 50 | `SHAKE_FROM_DAMAGE` | no |
| A ram shakes fully at | 60 | `RAM_FULL_SHAKE_DAMAGE` | no |

Only what is seen moves: the shot, the aim and the machine's motion are as without it.

### Limits and sizes of the effects

Source: `effects/impact_effects`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Bursts of a kind at once; the oldest starts over | 24 | `MAX_PER_KIND` | no |
| Blasts at once | 8 | `MAX_BLASTS` | no |
| Muzzle blasts at once | 4 | `MAX_MUZZLE_BLASTS` | no |
| A hit's burst lasts at most | 1.5 s | `MAX_HIT_SECONDS` | no |
| A cloud of dust, at most | 4 s | `MAX_CLOUD_SECONDS` | no |
| A shell's blast, at most | 1.2 s | `SHELL_SECONDS` | no |
| A blast drawn at its own size reaches | 5 m | `BLAST_REACH` | no |
| A muzzle lifts dust off the ground up to this high | 4.5 m | `MUZZLE_DUST_HEIGHT` | no |
| A cloud is drawn at its own size for a piece this long | 4 m | `CLOUD_SPAN` | no |
| and its size changes between | 0.5 and 2.5 times | `CLOUD_SCALES` | no |
| A piece that starts to fall throws this share of it | 0.6 | `FALL_CLOUD_SHARE` | no |

What a hit throws: steel and machines, sparks; brick and concrete, dust and chips; glass, shards; asphalt and the
rest, dust. In a step at most twice the bursts of a kind are looked at, so 48 hits.

### What a collapse sounds like

Source: `effects/impact_effects`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Pieces falling together rumble from this mass | 300 | `RUMBLE_FROM_MASS` | no |
| at full level from | 900 | `RUMBLE_FULL_MASS` | no |
| Steel is heard bending from this mass of it | 25 | `BEND_FROM_MASS` | no |
| A strike sounds as debris from this damage | 8 | `DEBRIS_FROM_DAMAGE` | no |
| and as a crash from | 100 | `CRASH_FROM_DAMAGE` | no |
| or, for steel, from | 40 | `STEEL_CRASH_FROM_DAMAGE` | no |

### Limits and levels of the sounds

Source: `effects/impact_sounds`.

| What | Value | Name | In Unreal |
|---|---|---|---|
| Voices of a sound | 6 | `VOICES` | no |
| Least time between two starts | 0.05 s | `MIN_GAP` | no |
| Level | -6 dB | `HIT_DB` | no |
| Full level within | 14 m | `UNIT_SIZE` | no |
| Heard within | 140 m | `MAX_DISTANCE` | no |
| Pitch changes by chance, either way, by this share | 0.04 | `PITCH_SPREAD` | no |

These sounds differ (`SETTINGS`). An empty cell takes the value above.

| Sound | Voices | Least time, s | Level, dB | Full within, m | Heard within, m |
|---|---|---|---|---|---|
| rumble | 2 | 3 | -9 | 25 | 220 |
| collapse | 4 | 0.2 | -3 | 22 | 220 |
| steel bend | 2 | 1.2 | -9 | 18 | 160 |
| steel crash | 3 | 0.25 | -5 | 20 | 200 |
| debris | 8 | 0.07 | -8 |  |  |
| glass |  |  | -9 |  |  |
| glass burst | 2 | 0.2 | -8 |  |  |
| blast | 4 | 0.08 | 0 | 30 | 300 |
| blast metal | 4 | 0.08 | -7 | 20 | 200 |
| cannon | 6 | 0.08 | 0 | 30 | 300 |

## The district

Sources: `levels/district_level` and `levels/district_buildings`. Metres, from the middle of the floor: x to the east, z to
the south, at the foot of each thing. The player starts at (0, 30), the enemies at (-16, -24), (16, -24) and (0, -24).

| What | Where (x, z) | How it lies |
|---|---|---|
| Containers | (-44.25, -28); (-44.25, -14), two high; (-44.25, 0); (44.25, 22), two high; (44.25, 36) | along z |
| Containers | (-36, 18.25), two high; (-30, 38.25); (30, 38.25) | along x |
| Storage tanks | (-34, -8); (38, -12) and (38, 6) | the last two turned half round |
| Fences, 4 panels each | (-27, -16); (-27, 16); (27, -16); (27, 16) | along z, centred there |
| Fences, 4 panels each | (-20, 41); (20, 41) | along x, centred there |
| Barriers | (-14, 23); (-8, 24.5); (8, 24.5); (14, 23); (-31, -27); (31, -27) | along x |
| Light poles | (±26, ±26); (-12, 34); (12, 34) | lamp towards x 0 |
| Workshop | north-west corner (-28, -42), 20 by 10 | two bays of 10 by 10, side by side |
| Annex | north-west corner (8, -42), 10 by 10 | one storey |
| Catwalk | from x -8 to 8, on z -35 | its deck level with the workshop's upper floor |
| Water tower | middle (38, -34), legs 3 m from it each way | |

- **The workshop.** Each bay has a pillar at each corner on both storeys, a floor slab between them, and two roof
  beams along z with two roof panels across. **The walls,** two to a side, west to east or north to south:

  | Bay and storey | Back (north) | Front (south) | West | East |
  |---|---|---|---|---|
  | West bay, ground | open | open | open | open |
  | West bay, upper | window, window | open | brick, brick | open |
  | East bay, ground | brick, window | open | open | brick, brick |
  | East bay, upper | window, window | window, window | open | brick, then open |

- **The shed** stands against the workshop's west end, at the back: four steel columns, two beams along x, and one roof
  panel, 10 by 5.
- **The annex:** four pillars under a floor slab. Back and east walls of concrete; front of windows; west a window,
  then concrete. The stairs are against the east wall, from 1 m south of its north end.
- **The catwalk:** a leg at each end, one deck, four railings on each side.
- **The water tower:** four legs, the tank, the roof.

## What is left out

- **The old test arena** and its machines: the house, the crates, the practice dummy, and the health of pieces without cubes.
- **What no machine of the game uses:** legs, hinges, plates, the motors of the joints, fans of shots, the energy circuit's
  leader. Their code is at the tags.
- **The look and the screen:** colours, light, haze, outlines, and the sizes of the texts and marks on the screen.
- **The workshop's camera and lists,** the debug hangar, the benches and the options for development.
- **What is not merged,** such as a side that drags (#377) and the engine and the tracks heard (#361).

## How it was checked

A script read every constant and exported default of the scripts at both tags. It wrote the tables above, compared the
two tags with each other, and compared each value with the one of the same name in Unreal's two files. The numbers
inside the functions were looked for as text at both tags. The district and the table of #418 were written by hand from
the code.
