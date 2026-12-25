# Stage 3 evidence: a collapsing building

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Base revision: `2090a41` plus
the stage 3 changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

## What was built

- **The arena house** (`scripts/structures/building.gd`), built by the arena
  around the dummy: two bays side by side, 10 m between pillar centres, and two
  storeys, a 5 m ground floor and a 4 m upper floor, under 0.5 m floor and roof
  slabs. Pillars are 1 m square and walls 0.5 m thick. The ground floor is open
  at the front and on the left, so the dummy stands under the left bay's floor.
  The right bay has walls at the back and the right on both floors; the left
  bay has them at the back and the left upstairs. The house has 26 pieces, each
  named after its bay, storey and place, such as `Bay0GroundPillarFrontLeft`.
- **Each bay stands on its own.** On the line the bays share, each bay has its
  own half pillar, 0.5 m wide, so one bay can fall while the other stays. The
  first layout shared those pillars. After two front pillars broke, the
  shared upper pillars stayed wedged between the right bay's floor and roof,
  which still stood, and held up the left bay's roof. The roof and the walls
  under it then propped up the falling floor, which stopped after tilting
  about 4 degrees.
- **Pieces by kind** (`data/structures/pillar.tres`, `floor.tres`, `wall.tres`):
  health and mass grow with a piece's volume. Pillars have 40 health per cubic
  metre, floors and walls 7; all weigh 8 per cubic metre. A ground pillar has
  200 health, a half pillar 100, a floor 404 and weighs 462. A piece is drawn
  and collides 5 cm narrower than its place, so standing neighbours never touch
  sideways: a falling piece stuck by friction to a standing neighbour's face.
- **What stands** (`scripts/structures/support_graph.gd`, pure logic). A piece
  stands on the ground, or rests on standing pieces whose tops meet its bottom,
  with its centre more than 1 cm inside the area those contacts span. A floor
  stands on three of its four corner pillars, or on two at opposite corners,
  whose contact squares still span its centre. It falls on the two pillars of
  one side, or on one. A piece with its centre on the edge of that area, such
  as a pillar half on a floor, does not stand. The pieces are checked from the
  lowest up, so one break finds every piece above it that no longer stands.
- **Breaking.** Shots and falling pieces wear a piece down through the same
  `take_hit` that robots have; it darkens as it loses health. At zero it breaks
  into six chunks of rubble, boxes up to 0.8 m in its colour that fly off like
  robot fragments, and every piece that no longer stands starts to fall.
- **Falling** (`scripts/structures/falling_piece.gd`). A piece that lost its
  support becomes a rigid body on the props layer, keeping its mesh and
  collider. It damages what it strikes, robots and standing pieces alike, by
  0.1 x its mass x the speed of the point that strikes, at most 300, split over
  the points of contact. Impacts slower than 2 m/s do no damage, and the same
  body is struck again only after 0.5 s. Using the speed of the striking point
  rather than of the centre makes a floor swinging down on its back pillars hit
  hardest with its front edge.
- **Settling.** Once its speed and spin stay under 0.2 for 0.5 s, or after 10 s
  at most, a fallen piece freezes as a static body on the world layer, so it
  blocks robots and shots like a wall.
- **Where a new dummy appears.** The arena looked for room for a new dummy
  within 7 m of its spawn. Once the left bay had fallen on the dummy, its
  pieces covered every one of those spots, and no new dummy ever came. Three
  spots outside the house were added, tried last.
- **Dev options.** `--scenario=house` and `--scenario=collapse` capture the
  house; in the collapse the two front pillars of the left bay break. The
  dummy holds its fire in both. `--bench-collapse` breaks the whole ground
  floor and records frame times until every piece is at rest.
- `tests/test_stage3.gd`: the new checks.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage3.gd
PASS  a floor on all four pillars stands (fell: [])
PASS  a floor on three pillars stands (fell: [])
PASS  a floor on two pillars at opposite corners stands (fell: [])
PASS  a floor on the two pillars of one side falls (fell: [10])
PASS  a floor on one pillar falls (fell: [10])
PASS  a two-storey bay stands, its roof resting on its four upper pillars
PASS  losing the two pillars of one side drops the floor and everything above it, lowest first: [10, 20, 21, 22, 23, 30]
PASS  on a pillar, a piece 5 cm above it, one beside it and one half on it fall; one three quarters on it stands (fell: [1, 2, 4])
PASS  the house stands: 26 pieces, every one above the ground rests on another, none fell in a second
PASS  the left bay's floor rests on its four ground pillars: ["Bay0GroundPillarBackLeft", "Bay0GroundPillarBackRight", "Bay0GroundPillarFrontLeft", "Bay0GroundPillarFrontRight"]
PASS  the dummy stands under the left bay's floor
PASS  a 200-health pillar takes 20 rounds of 10, darkens on the way and breaks into 6 chunks of rubble
PASS  the left bay's floor stands on its other three pillars
PASS  breaking the two front pillars of the left bay drops everything above them, and the right bay stands: ["Bay0Floor", "Bay0Roof", "Bay0UpperPillarBackLeft", "Bay0UpperPillarBackRight", "Bay0UpperPillarFrontLeft", "Bay0UpperPillarFrontRight", "Bay0UpperWallBack", "Bay0UpperWallLeft"]
PASS  the dummy underneath takes 184 damage (health 1010 to 826); the floor dealt 184
PASS  all 8 fallen pieces are at rest 6.4 s after the break, frozen static on the world layer
PASS  every fallen piece came down, the roof by more than 4 m: { "Bay0Floor": 1.0, "Bay0UpperPillarBackLeft": 7.0, "Bay0UpperPillarFrontLeft": 7.0, "Bay0UpperPillarBackRight": 0.7, "Bay0UpperWallLeft": 7.3, "Bay0UpperWallBack": 2.0, "Bay0UpperPillarFrontRight": 7.0, "Bay0Roof": 6.7 }
PASS  breaking the 10 ground-floor pieces brings down the other 16, all at rest 5.3 s later
PASS  after the whole house fell, a new dummy stands on the floor clear of the fallen pieces, at (12.0, 0.0, -6.0)
stage 3: PASS
```

Exit code 0. The first eight checks drive the support logic without physics;
the others run in the arena. The left bay's floor drops only 1 m because it
comes to rest on the dummy, tilted on its back pillars; the back right upper
pillar, near that hinge, drops least. The time to rest varies between runs:
4.8 to 6.4 s for the left bay, 4.1 to 5.3 s for the whole house.

The earlier checks pass with exit code 0, after the last change:
`tests/test_stage2d.gd` (13 checks, `stage 2d: PASS`), `tests/test_stage2c.gd`
(26, `stage 2c: PASS`), `tests/test_stage2b.gd` (16, `stage 2b: PASS`),
`tests/test_stage2.gd` (`stage 2: PASS`, its new dummy still clear of the
last one's debris) and `tests/test_stage1.gd` (10, `stage 1: PASS`).
`tests/check_physics_engine.gd` still prints only the Jolt pin joint warning.
Running the main scene, `godot --headless --path game --quit-after 600`, exits
with code 0 and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-3-house.png --scenario=house
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-3-collapse-falling.png --scenario=collapse --capture-frames=40
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-3-collapse-rest.png --scenario=collapse --capture-frames=480
```

The captures and the frame times below were taken before the spawn spots
outside the house were added; that change touches only where a new dummy
appears. `<card>` is `workspace/2026-12-25_scrap-arena`. Each run printed
`capture house: saved ...` or `capture collapse: saved ...` at 1600x900, with
the spring arm at its full 7.00 m. Seen in the captures, from the starter
robot in front of the house, right of the tall pillar:

- **The house:** two bays and two storeys, the seam between the bays visible
  on the middle pillars and slabs. The dummy stands under the left bay, its
  red cannons and grey armour clear of the floor above.
- **0.67 s after the break:** the left bay's floor tilts down towards the
  front, on its back pillars, with the upper storey on it; rubble flies from
  the broken pillars, and the top of the dummy has turned dark where the floor
  struck it. The right bay stands untouched.
- **8 s after the break:** the left bay's floor lies tilted across the dummy,
  the roof has slid off forward to the ground, and pillars and walls lie
  around it. The right bay stands.

## Frame time

The machine was busy for every run: Docker containers of another project were
running, and with none of the agent's runs going the CPU stood at 73 to 77%
(`Win32_Processor.LoadPercentage`), mostly the antivirus, WSL and editors.
Absolute numbers are indicative only. Under that load the same projectile bench
measured about 2.8 ms a frame, against 0.78 ms when stage 2d was recorded. The
numbers below were all taken in one sitting.

**The house in normal play.** Stage 2d (`2090a41`, checked out in a temporary
worktree) and stage 3 were run alternately, three rounds, with
`--bench=500 --bench-frames=600 --design=1`: the starter, the dummy firing, 500
projectiles.

| Round | Stage 2d | Stage 3 |
|---|---|---|
| 1 | 2.987 ms (p95 5.035) | 3.115 ms (p95 4.941) |
| 2 | 2.844 ms (p95 4.725) | 2.499 ms (p95 5.144) |
| 3 | 2.710 ms (p95 4.924) | 2.540 ms (p95 4.290) |
| Mean | 2.847 ms | 2.718 ms |

The house's 26 pieces cost nothing measurable; the difference is within the
spread between rounds. One stage 2d frame took 135 ms, from the machine.

**A full collapse.** `godot --path game --resolution 1600x900 -- --bench-collapse`:
the arena with the starter at its spawn and the dummy firing at it. After 120
warm-up frames every ground-floor piece breaks at once, four full and four
half pillars and the right bay's two ground walls, and the other 16 pieces
fall at once. Frame times are recorded from the break until every piece is at
rest.

| Run | Frames | Mean | p50 | p95 | Max | All at rest after |
|---|---|---|---|---|---|---|
| 1 | 2877 | 2.534 ms | 2.285 ms | 4.455 ms | 17.649 ms | 7.29 s |
| 2 | 1671 | 2.858 ms | 2.653 ms | 4.576 ms | 20.778 ms | 4.76 s |
| 3 | 1683 | 2.839 ms | 2.523 ms | 4.879 ms | 16.369 ms | 4.77 s |

The slowest frames, with the time after the break:

```text
run 1: 17.6 ms at 2.91 s, 13.1 ms at 0.48 s, 11.2 ms at 0.01 s, 8.7 ms at 2.47 s, 8.4 ms at 4.11 s
run 2: 20.8 ms at 4.44 s, 18.2 ms at 1.62 s, 14.9 ms at 2.60 s, 14.6 ms at 2.92 s, 12.5 ms at 0.48 s
run 3: 16.4 ms at 1.30 s, 15.3 ms at 3.42 s, 13.4 ms at 0.48 s, 12.5 ms at 2.60 s, 12.4 ms at 3.68 s
```

Two slow frames recur in every run: the break itself, at 0.01 s, and the
moment the floors strike the dummy, at 0.48 s, after falling 1 m. The others
come at different times in each run, the machine's load, like the stage 2d
frame of 135 ms. Measured headless, breaking the ten pieces takes 6 ms, most
of it the 60 chunks of rubble (0.07 ms each), and a crush of 184 on the dummy
takes about 10 ms. That crush destroys 27 cubes in one tick, and each cube
costs about 0.1 ms to rebuild its module's colliders and 0.07 ms for its
fragment, plus 0.25 ms per point of contact to find the cubes near it. One
pillar breaking in play costs about 0.6 ms.

Decision point of the plan: the collapse is not too slow. The mean stays under
3 ms and p95 under 5 ms, under heavy load, with two frames of 11 to 13 ms. No
simplification was needed. The specification sets the frame-time target for a
full collapse once the test scene exists; this is that scene. The owner then
set the target at p95 under 16.7 ms, which these runs meet.

## Agent playthrough

Both sessions of the earlier stages still run to the end with the house in the
arena:

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder>
[  1.97 s] approach done at 10.9 m from the dummy
[  5.54 s] shooting frame at (-2, 2, 0) until destroyed: done after 2.5 s and 24 player shots, 0 of 24 cubes left
[ 16.51 s] 5 s circling to its side: 10 dummy shots, player at -165 degrees from its front
[ 19.25 s] dummy destroyed
[ 22.57 s] new dummy: true | dummy 10 modules, 4 weapons
[ 23.49 s] after standing in its fire: 0 of 7 modules left | Core destroyed - press R to restart
[  0.57 s] autoplay finished
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder> --autoplay-session=vehicles --design=3
[  2.90 s] 1.5 s of W with the camera turned away: moved 8.5 m, 100% of it along the hull, at 7.0 m/s
[  7.57 s] dummy destroyed
[ 11.02 s] 8 s of fire at the dummy: 5 heavy shells | dummy 10 modules, 4 weapons
[  0.58 s] autoplay finished
```

Lines are shortened and most left out. Both exit with code 0. In the first
session the starter circles the dummy under the house and shoots it apart from
the side. In this run the tank's heavy cannon destroyed the dummy within its
8 s of fire, which it did not do when stage 2d was recorded.

## Owner play test

Pending: the owner shoots the pillars over the dummy and sees the bay fall on
it. The owner accepted the rule for what stands and the crush damage, both
chosen by the agent, and set the frame-time target for a full collapse: p95
under 16.7 ms on the development machine (specification, decision log).

## Known limits, accepted for stage 3

- Pieces are boxes aligned with the world axes, and a building cannot be
  turned.
- A piece is held up only from below; nothing hangs from the side.
- A fallen piece that comes to rest on a robot freezes there, and stays in the
  air if the robot moves away or is destroyed.
- Whether a piece falls is decided by the support rule; how it lands is up to
  the physics. A piece that the rule lets fall but the physics holds up, as with
  the shared pillars, freezes where it is after 10 s at most.
- Falling pieces do not damage each other. They do damage standing pieces, so
  a falling piece can break another and bring down more.
- Rubble collides only with the world, as a box, like robot fragments.
- The break of many pieces at once and a heavy crush on a robot each cost one
  frame of 11 to 13 ms on this machine under load. If that matters later, a
  module's colliders can be rebuilt once per tick instead of once per cube.
