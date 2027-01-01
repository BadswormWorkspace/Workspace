# Scrap Arena

> Working title. It has not been checked for existing use; choose a final name
> before any public material.

Workspace card: `workspace/2026-12-25_scrap-arena/overview.md`.
The asset gallery in the card, and how to build it: [gallery](gallery/README.md).

## Pitch

A 3D game about block-built robots, played in runs. Each run generates a new
world. You travel the overworld, fight, salvage random parts and bolt them onto
your robot. Towns and enemies open instanced arenas played from behind the robot
or in first person, where the environment is a weapon: knock out the pillars and
the bridge lands on your opponent. Reach the final objective to win; lose your
robot's core and the run ends.

The genre is still open, and so is how the overworld is fought (open questions;
decision log, 2026-12-31).

**Hook:** building and destroying are the same action. Robots and buildings are
made of the same kind of pieces, and what you shoot off an enemy you can mount
on yourself.

## Player experience

The target feeling is satisfaction: you built something functional out of
whatever you found, and it carried you to your goal. The same feeling came up in
every idea explored during the brainstorm: preparing something and watching it
work under pressure.

## Core loop

1. Start a run. A new world is generated.
2. Travel the overworld and fight the enemies on it. How those fights play is
   open.
3. Salvage parts from what you destroy during fights, and mount them on your
   robot between fights.
4. Enter an instanced area (a town or an enemy) for a fight against the AI or a
   challenge, seen from behind the robot or in first person. Use the destructible
   environment against your opponents.
5. Repeat until you reach the final objective (win) or your robot's core is
   destroyed (loss).
6. Start the next run, won or lost, with more to choose from: the parts you took
   off the enemies, and one for each core you destroyed, are unlocked for your
   vehicle's starting configuration.

## Pillars

- **Make it work with what you found.** Parts are random; the merit lies in
  turning them into a functional robot. Placement on the frame matters: each
  weapon covers a firing arc that depends on where it is mounted, modules give
  and receive bonuses from their neighbours, and some arrangements ("circuits")
  give set bonuses. The same placement decides what is armoured and what breaks
  off first, so a module goes either where it earns a bonus or where it is safe.
- **One destruction rule for robots and buildings.** Everything is made of
  pieces with their own durability. A destroyed piece disappears. A building
  piece that no longer rests on something connected to the ground falls. A robot
  piece that is no longer connected to the core detaches.
- **The arena is a weapon.** Falling pieces damage whatever is below them. A
  bridge dropping on a robot is a consequence of the system, not a scripted
  event.
- **Aimed destruction in the arena.** You aim freely in 3D: at a pillar, an upper
  floor or the gun on an enemy's back. Enemy attacks are few, slow and heavy, and
  they are telegraphed so they can be read from behind the robot and in first
  person.

## Between runs

- **Blocks are unlocked, and nothing else stays.** An unlocked block can go into
  the vehicle's starting configuration. There are no bonuses to statistics.
- **What an enemy's block gives depends on its state** when it comes off
  *(when it is read: the game designer's reading)*:

  | The block | Recovered, to use at once | Unlocked for the next runs | Scrap |
  |---|---|---|---|
  | still works, even battered | yes | yes | no |
  | no longer works, not destroyed | no | yes | no |
  | destroyed | no | no | half of its materials, or less |

- **After a core kill** the blocks still attached and working leave scrap, and
  the player picks **one** block of that enemy to unlock. To use a block at once,
  take it off before the core is destroyed. An incapacitated block still attached
  can be picked too, and a destroyed one leaves scrap *(the game designer's
  reading)*.
- **A lost run keeps its unlocks.**
- In the rules below a block is a module *(the game designer's reading)*. It
  still works when it is Intact or Working, and no longer works when it is
  Incapacitated. One stopped only for a moment, such as overheated, counts as
  working.

What a block gives, the pick and the kept unlocks are built (#320); choosing the
starting configuration is not. What is open is under "Open questions". The whole
rule, with the scrap it pays: `docs/scrap-arena/salvage-rule-design.md`.

## Decided technical rules

- 3D with large blocks.
- Two cameras sharing one robot, one damage system and one set of weapons; only
  camera and aiming change.
  - Overworld: isometric camera, aiming on the ground. Whether it keeps this
    camera is open (open questions).
  - Arenas and towns: third-person camera behind the robot, with free 3D aiming
    through a crosshair. Camera collision with buildings uses Godot's
    `SpringArm3D`. This is the main view. The camera stands in the middle, over
    the robot; holding the right mouse button looks round without moving the
    aim. Design: `docs/scrap-arena/camera-view-design.md`. First person is one
    more way to play, chosen at any time in a fight, with the same aim, shots
    and controls *(not built yet)*. Design:
    `docs/scrap-arena/first-person-design.md`.
- Firing arcs: a weapon fires at the crosshair only when the target lies within
  the arc given by its mounting position.
- Threats outside the view get an on-screen indicator, in both arena views.
- Building pieces are cut into the robots' 0.5 m cubes and damaged cube by
  cube. A piece whose cubes come apart splits into parts, each standing or
  falling by the support rule. Physics bodies are only the parts that fall.
  *(Replaces, on 2026-12-28, "pieces larger than robot blocks" and
  "pre-divided pieces, no fine fracture"; see the decision log.)*
- The ground is cubes too, over a bed that cannot be destroyed.
- A falling piece is a physics body only while it falls; once at rest it becomes
  static debris.
- A building piece stands on the ground, or rests on standing pieces whose tops
  meet its bottom, with its centre inside the area those contacts span: a floor
  stands on three of its four corner pillars and falls on the two of one side.
  A falling piece damages what it strikes by its mass and the speed of the
  point that strikes.
- Robots are built from **modules**. A module is several cubes, has one
  function and can be upgraded. Building and editing work on whole modules;
  damage works on cubes. The cubes are 0.5 m. Module types are data, and a
  module can carry a detailed model cut into one piece per cube: the cubes stay
  as its damage zones.
- A shot damages the cube it enters. Damage left over once that cube is
  destroyed goes to the standing cubes nearest the hit, deeper along the shot
  sooner than to the sides, so a strong shot digs a hole about twice as deep as
  wide, possibly into the module behind. A destroyed cube's piece flies off
  as a fragment and disappears after a few seconds.
- A module's state follows the share of its cubes still standing. The
  thresholds are set per module type; 60% and 25% are the defaults.

  | State | Cubes left | Function | Bonuses | Structure |
  |---|---|---|---|---|
  | Intact | all | full | gives and receives all, circuit bonuses included | links its neighbours |
  | Working | down to 60% | full | its own and neighbour bonuses, no circuit bonuses | links its neighbours |
  | Incapacitated | down to 25% | none | none | links its neighbours |
  | Destroyed | below 25% | none | none | its remaining cubes fall as debris |

  An incapacitated module does not fire, drive or turn (#289). The code still
  names that state `DAMAGED`. A wheel never reaches it: it comes off with the
  first cube it loses.

  A circuit bonus needs every module in the circuit intact, so the first hit on
  a key module breaks an enemy's circuit while its weapons keep firing.
- Robot connectivity works on modules: after a module is destroyed, everything
  no longer connected to the core detaches.
- How a robot moves depends on its locomotion modules. Legs move freely in any
  direction relative to the camera. Tracks steer like a tank: forward and back
  along the hull, turning on the spot.
- **With nothing left to drive it on one side,** lost or stopped, a robot on
  tracks or wheels drags that side and pulls round towards it, enemies too
  (#365). How hard comes from where the push is and how the mass lies; how much
  of it the ground lets through has a first value. A tank told to turn where it
  stands swings round the dead side. One wheel left on each side still holds a
  vehicle straight.
- A **rotating joint** is a module that carries the modules mounted on it and
  turns them towards the crosshair at its own speed, within its limits: a tank's
  turret, a robot's waist. Weapons on it aim with it. Destroying the joint drops
  everything it carries. A robot on legs with a joint faces where it walks, or
  walks backwards, while the joint keeps aiming.
- The robot is edited in 3D between fights, never during arena combat. Pieces
  lost in a fight stay lost until the next edit. The first milestone uses a
  minimal editor in a workshop phase.
- Single player first. Multiplayer is a later goal.

## Out of scope for now

- Overworld map, its isometric camera and towns. M1 does not test the switch
  between the two cameras.
- Procedural world generation.
- Multiplayer, local or online.
- Story.
- Final art direction and audio.

## First playable milestone: M1, one arena

Goal: find out whether stripping robots apart in a destructible arena and
rebuilding between fights is fun, before building the world around it.

Plan, with stages and checks: `workspace/2026-12-25_scrap-arena/m1-plan.md`.

Status: done. The owner played it and accepted it on 2026-12-26
(`evidence/stage-7.md`).

Contents:

- One instanced arena with a third-person camera behind the robot.
- Keyboard-and-mouse controls: move with the keyboard, aim with the mouse and a
  crosshair.
- A player robot assembled in a minimal editor from a few module types: core,
  armor, legs, tracks, rotating joint and weapon. Modules are made of several
  cubes and pass through the four states. Weapons have firing arcs.
- Three starting designs to choose from in the arena: the starter robot, a
  humanoid robot and a tank. They are also the designs of the enemy types
  built in stage 4.
- Two or three enemy types, each with its own telegraphed attack.
- At least one building that breaks piece by piece and can collapse partly or
  fully.
- Robots, the player's and the enemies', lose pieces and functions when hit.
  Pieces detached from enemies are collected during the fight and mounted in a
  workshop between waves.
- Simple module upgrades and three bonus rules, two between neighbours and one
  circuit, in the workshop: enough to tell whether they make rebuilding more
  fun (owner's choice, 2026-12-25).
- A run made of an enemy wave, a workshop and a wave with a larger enemy.
- Win: destroy the larger enemy. Loss: your core is destroyed.

Acceptance checks:

- Shooting off an enemy's weapon stops that enemy firing into that weapon's arc.
- A weapon on the player's robot fires only at targets within its arc.
- Destroying a building's supports makes the unsupported part fall, and a robot
  under it takes damage.
- A piece collected from an enemy during a fight, mounted in the workshop, works
  in the next wave.
- A run can end in a win and in a loss.
- Frame time during a full building collapse is measured and recorded with the
  machine and the scene. Target, set by the owner on 2026-12-25 for the arena
  house: p95 under 16.7 ms on the development machine.
- Human check: the owner plays the arena and decides whether stripping enemies
  in combat and rebuilding between fights is fun. Passing agent checks does not
  settle this.

## Engine: Godot 4

Pinned version: Godot 4.8-stable (`4.8.stable.official.6b1d9928d`), standard
build with GDScript. The project lives in `game/` and sets
`physics/3d/physics_engine` to `"Jolt Physics"`. Physics interpolation is on, so
the camera follows the robot smoothly above the 60 Hz physics rate. The
evidence is in `evidence/`. Models are built by Python scripts in Blender; the
scripts and their editable `.blend` scenes are in `art/`.

`node projects/scrap-arena/game/tests/run_tests.mjs`, from the repository root,
runs the headless tests, with `GODOT` naming the Godot executable. A file fails
on its exit code and on any `SCRIPT ERROR` in its output: Godot goes on after
one, so a test can print `PASS` and exit 0 all the same. It runs them at a fixed
60 frames a second (`--fixed-fps 60`), so a busy PC does not make one fail; to run
one by hand, pass the option too, except to `test_scale_bench.gd`. CI does not run
Godot.

Why:

- MIT license, with no royalties or revenue share, which suits a commercial
  release.
- A style built from large blocks does not need a heavyweight renderer, and a
  light engine reaches the first playable sooner.
- Godot 4 integrates Jolt as its 3D physics engine, which matters for falling
  pieces. According to the official documentation read on 2026-12-25, Jolt has
  been built in since 4.4 and is the default for projects created from 4.6. Only
  some joint soft-limit properties are missing.
- Large numbers of projectiles, should the design ask for them, can be handled
  with engine-native tools (MultiMesh, direct physics server access) instead of
  one node per projectile.
- `SpringArm3D` gives the third-person camera collision with buildings out of the
  box.
- Scenes and scripts are text files, so agent-written code can be reviewed in
  Git. [Library integration](../../processes/library-integration.md) already
  covers the Godot 4 routes, and Blender models import through glTF.

Risks:

- Console releases go through third-party porting companies.
- Collapse performance with many pieces must be measured on a concrete scene.
  Stage 3 measured the full collapse of the arena house
  (`evidence/stage-3.md`).
- There is no ready-made solution for online play of this kind of game.

Alternative: Unity, if consoles become a priority or the physics measurements
fall short. Unreal was set aside because it is oversized for this style and
slower to iterate.

Third-party libraries: none are planned for M1. Integrate any later library
through [library integration](../../processes/library-integration.md).

## Originality and neighbors

Notes from the brainstorm. This is not market research, and the titles were not
re-verified.

- Top-down roguelike shooters and bullet-hell roguelites are crowded, for
  example Enter the Gungeon and Nuclear Throne. The note dates from when the
  overworld was to be one; it is not, for now (decision log, 2026-12-31).
- Block-built vehicles are an established mechanic (Robocraft, Besiege,
  Crossout). This game uses the mechanic, not any game's look, block set,
  interface or name.
- The third-person arena on its own sits in the same genre as Robocraft: a
  third-person shooter with block-built vehicles. The distinction has to come
  from the rest of the design.
- Destructible environments exist: Noita simulates every pixel and Teardown uses
  voxels. This game uses large pieces instead.
- Vehicles built from scavenged parts, with wheels, tracks or legs and melee
  weapons such as saws and blades, are Crossout's ground, and car mayhem is
  Carmageddon's. Robot-vehicles with axes and blades bring the arena closer to
  both; the run structure, the overworld and the destructible arena have to keep
  it apart.
- Bonuses from neighbouring items and set bonuses are common in inventory
  roguelikes, for example Backpack Battles and Luck be a Landlord. Here the
  arrangement is also physical: it decides armour, firing arcs and what comes
  off, and a hit can break a circuit during a fight.
- The combination seemed less common, but this was not verified. It joins block
  robots, one destruction rule shared with buildings, salvage from enemies, an
  overworld and runs that lead into third-person arenas.

## Open questions

- The genre. The owner likes the roguelike structure and has not decided the
  rest (decision log, 2026-12-31).
- How the overworld is fought, and whether it keeps its isometric camera.
- Platforms: PC only, or consoles too?
- Art direction: cel shaded, "wasteland" (decision log, 2026-12-26); the final
  look is still to be accepted.
- The final objective of a run.
- How parts are found on the overworld.
- How the switch between the isometric overworld and the third-person arena
  looks and feels.
- Multiplayer form: cooperative or competitive. A related question is whether to
  keep the simulation deterministic from the start, so that online play stays
  possible.
- Controls: mouse and keyboard, gamepad, or both.
- Evolution of robot parts: from abstract cubes towards more realistic
  installable modules, both technological and biological. This would raise art
  production a lot: each module needs its own model, and organic modules may
  need animation.
- Progression between runs: which blocks are there from the first run, how much
  of the starting configuration the player chooses, and when it is built. How
  much scrap a block leaves in the field has a first value, at most half of its
  worth, for the play test to judge.
- Final name.
- Handling for wheels. Agent proposal: they steer like a car, with momentum,
  and weapons fixed to the hull are aimed with it. Real ramming would need
  robots driven by physics rather than the current character body, and how Jolt
  handles vehicles is still to be checked in the documentation.
- Melee weapons (axes, blades): how a hit is detected and how much it costs to
  make it feel right.
- The upgrade system and the bonus rules themselves, beyond the simple ones
  M1 tries.

## Decision log

**2026-12-25, brainstorm (owner and agent)**

- Explored and set aside: a competitive falling-block puzzle with a roguelike map
  and deckbuilding, freeflow melee combat and survival crafting. All of them
  aimed at the same target feeling, which carried over to this game.
- Chosen: block-built robots, single-player runs that can be won, an overworld
  with bullet-hell combat, and instanced arenas with a destructible environment.
  The bullet hell was taken out on 2026-12-31, for now; see below.
- Chosen over a 2D top-down version: 3D with large blocks and a top-down camera,
  because Robocraft-like building and falling structures need height. The camera
  part was superseded later the same day; see below.
- Chosen: one destruction rule for buildings and robots.
- Engine: Godot 4, for the reasons above.
- The robot is edited only between fights, never during arena combat. M1 tests
  this with a workshop between waves.
- Language: GDScript, with the standard engine build. C# would also need the
  .NET SDK and is reconsidered only if a measured hotspot calls for it.
- Cameras: isometric on the overworld (bullet hell, taken out on 2026-12-31),
  third person behind the robot in arenas and towns. This replaces the single
  top-down camera. Accepted costs: two cameras and two aiming schemes to tune,
  and an arena that on its own is closer to existing block-vehicle shooters.
  Robot, damage and weapons stay shared, so only camera and aiming differ.
- Weapons get firing arcs set by their mounting position. This replaces "a gun
  fires from the side where it is mounted", which does not fit crosshair aiming.
- Arena enemy attacks: fewer, slower, heavier and telegraphed than on the
  overworld.
- Robots start as abstract cubes. Unlike Robocraft, they may later evolve into
  more realistic installable modules, technological and biological. To keep that
  change cheap, blocks are defined by data (type, size, function, attachment
  points) rather than hard-coded cubes.

**2026-12-25, after the stage 2 play test (owner and agent)**

- Owner's direction: robot-vehicles in the spirit of Carmageddon, with several
  kinds of locomotion, and medieval melee weapons such as axes and blades of
  every kind. Robots can also walk on legs and fight. The handling of wheels and
  tracks, and melee in general, stay open (see the open questions); they are not
  part of M1 unless the owner moves them in.
- Owner: a module is made of several cubes. A hit damages part of its cubes;
  building and editing work on modules. Each module has one function, can be
  upgraded, gives and receives bonuses, and arrangements of modules give set
  bonuses.
- Owner: a module is intact, working, damaged or destroyed, depending on its
  cubes. A damaged module loses its bonuses but keeps linking the modules around
  it. The rest of the state table (thresholds, reduced function, circuit
  bonuses needing intact modules, the remaining cubes falling as debris) was
  proposed by the agent and accepted by the owner.
- Modules replace single blocks before stage 3, because they change the unit of
  damage and of editing, and that costs more the later it changes. The stage 2
  code carries over: cubes already have their own health.
- In M1 the robot walks on legs, which keeps the free movement the owner
  accepted in stages 1 and 2. Agent's choice for M1, reversible.

**2026-12-25, robot and tank (owner and agent)**

- The owner asked for a robot and a tank and accepted the agent's four
  proposals: both are designs the player can drive first, chosen with keys 1,
  2 and 3 in the arena, and become enemies in stage 4; the tank steers like a
  tank (W and S along the hull, A and D turn it on the spot, the turret follows
  the crosshair at its own speed); the robot is a humanoid of cubes (two legs,
  torso, two armed arms, head) that walks freely while its waist turns to aim;
  ranged weapons only for now, a heavy cannon on the tank and the current
  cannons on the robot's arms.
- The turret and the waist are one new module, the rotating joint. This moves
  tracks into M1; wheels and melee stay out.
- Built as stage 2c, before the collapsing building, because the joint and the
  tank steering change the module system.

**2026-12-25, smaller cubes and a detailed tank (owner and agent)**

- Owner: try a detailed model, built in Blender, and a smaller base cube.
- Accepted proposals of the agent: the base cube becomes 0.5 m, so robots keep
  their size and every 1 m cube becomes eight; damage left over once a cube is
  destroyed carries on along the shot's path, so destroying a module takes
  about as many shots as before; the existing robots are converted
  automatically, with the same shapes.
- The tank is rebuilt as nine modules: hull, core, two tracks, front glacis,
  engine deck, turret ring, turret and heavy cannon, about 450 cubes, the exact
  count set by the model. The core sits inside the hull.
- Owner's choices on the model: the agent builds it with Python scripts in
  Blender, in a clean industrial style, and the model is cut along the cubes so
  that a destroyed cube's piece flies off.
- Built as stage 2d, before the collapsing building, because it changes the
  unit of damage again.

**2026-12-25, leftover damage digs a hole (agent, accepted by the owner)**

- While building stage 2d the agent changed where leftover damage goes: to the
  standing cubes nearest the hit, distance along the shot counting half,
  instead of along the shot's line. Along the line, leftover damage was lost
  whenever the line left the robot, and repeated shots dug tunnels one cube
  wide that later shots passed through. Destroying a module still takes about
  as many shots as with 1 m cubes. The owner accepted the change.
- The model set the tank's size at 348 cubes, not the estimated 450.

**2026-12-25, how building pieces stand and crush (agent, accepted by the owner)**

- A building piece stands on the ground, or rests on standing pieces whose tops
  meet its bottom, with its centre inside the area those contacts span. A floor
  stands on three of its four corner pillars, or on two at opposite corners,
  and falls on the two of one side. The destruction rule among the pillars of
  this sheet asks only that a piece rest on something connected to the
  ground, which would keep a floor up on a single pillar.
- A falling piece damages what it strikes, robots and standing pieces, through
  the same hit as a shot: 0.1 x its mass x the speed of the point that strikes,
  at most 300, nothing below 2 m/s. A floor swinging down on its back pillars
  hits hardest with its front edge.
- The arena house's two bays stand independently: on the line they share,
  each has its own half pillar. With shared pillars, pieces that had lost their
  support stayed wedged between pieces still standing.
- Built in stage 3. The owner accepted the rule and the crush damage, and set
  the frame-time target for a full collapse of the arena house: p95 under
  16.7 ms on the development machine. Stage 3 measured under 5 ms.

**2026-12-25, the arena's enemies (owner and agent, numbers for the owner's review)**

- The owner accepted the agent's three enemy types, one per design, each with
  an attack of its own: a gunner (starter) that keeps its distance and circles,
  showing a red aim line for 0.8 s before a burst; a walker (humanoid) that
  closes in, its muzzles glowing for 1 s before a heavy volley; a siege tank
  that holds back, stops its turret and shows its line of fire for 1.2 s before
  one heavy shell. Enemies aiming from out of view get an indicator, and an
  enemy that loses a weapon stops firing into that weapon's arc.
- The agent's choices, for the owner's review: the walker's volley is a fan of
  three shots from each cannon, 24 degrees wide; in the last 0.3 s of a
  telegraph (0.4 s for the tank) the aim locks and the enemy holds still, so a
  change of course then avoids the shots; an enemy attacks only with a clear
  line and only from weapons whose arc covers the player; the indicator is an
  arrow on a ring round the crosshair, large and in the enemy's colour while it
  telegraphs; a destroyed enemy is replaced after 6 s (replaced by waves in
  stage 5, see below).
- Two rules the agent added after a scripted fight, for the owner's review:
  only one enemy attacks at a time, and with enemies in the arena the dummy
  stands as a target and does not fire. With all three attacking at once and
  the dummy firing, the starter was destroyed 11.6 s in, without destroying
  any; with the rules it lasted the 60 s and destroyed five.
- Built in stage 4 (`evidence/stage-4.md`).

**2026-12-26, salvage, waves and the workshop (owner and agent, numbers for the owner's review)**

- On 2026-12-25 the owner chose to bring module upgrades and bonus rules into
  M1 with stage 5.
- The agent's choices, for the owner's review:
  - **Salvage.** Modules that come off a robot whole, the enemies' or the
    player's, are salvage under a green diamond; the last cubes of a
    destroyed module are scrap under a yellow one. Driving within 2.5 m of
    any of their cubes collects them, during a fight or after. The dummy's
    pieces are not salvage. Since #320 what an enemy's module gives depends on
    its state and on the core ("Between runs" above), and scrap is no longer one
    for each cube.
  - **Waves.** A wave is one enemy of each type and ends when all three are
    destroyed; this replaces the stage 4 rule that a destroyed enemy comes
    back after 6 s. Enter opens the workshop, and salvage still on the floor
    then is lost. An enemy appears only where there is room for it, and
    waits while there is none.
  - **Workshop.** The robot stands repaired, without the modules it lost. A
    module may go only where it overlaps nothing and links to the core; a
    green or red ghost shows where it would go. Left click mounts, right
    click takes off, Q and E choose, F turns, U upgrades, X scraps (half a
    scrap per cube), Enter starts the next wave. A lost wheel stands
    see-through in its place, and U buys it back for 12 scrap.
  - **Upgrades.** Levels 1 to 3; each level above the first gives 25% more
    cube health and 20% more function (damage, thrust or turn rate). Level 2
    costs 24 scrap, level 3 costs 48.
  - **Bonus rules,** the same for every robot. Shielded: a module linked to
    an armour or glacis plate takes 75% of the damage. Paired: a weapon
    linked to another weapon deals 120%. Fire control: weapons a head
    reaches through intact modules fire with 80% of their interval, and an
    enemy's pause after an attack is 80% as long.
- In the agent's sessions the starter cleared both waves with its core
  untouched. Whether the fight has become too easy is for the owner's play
  test.
- Built in stage 5 (`evidence/stage-5.md`).

**2026-12-26, the complete run (agent, for the owner's review)**

- The owner gave the go-ahead for stage 6 and left the agent to build it
  overnight. The agent's choices, for the owner's review:
  - **The run.** Wave 1 (gunner, walker, siege tank), the workshop, then a
    final wave of the Warlord and a gunner. Destroying the Warlord's core
    wins; destroying the gunner does not. Losing the player's core loses, and
    whichever comes first counts.
  - **The Warlord.** A rust-red strider of 15 modules, 5 x 7 x 4.5 m, most
    at level 2 or 3, around a new heavy core of 32 cubes that holds 800
    against the others' 80. It carries a heavy cannon at chest height and two
    paired cannons, all three under the head's fire control. It holds about 24 m, slow, and stands
    still to attack: a cyan line from each weapon for 1.3 s, then two shots
    from each. A label at the top of the screen shows its core and weapons.
  - **The end screen.** Victory or defeat, how the run ended, waves cleared,
    enemies destroyed, modules collected and time, and a Play again button.
    The pieces fall for 2 s, then the game stops. Enter, R, the button and
    keys 1 to 3 start a new run.
- A robot no longer rides another robot it stands on: a Warlord standing for
  a frame on the player's body was flung 20 m with it.
- In the agent's runs the starter destroyed the Warlord in 9 s and 13 s of
  the final wave, aiming perfectly at its core. Whether it should be tougher
  is for the owner's play test.
- Built in stage 6 (`evidence/stage-6.md`).

**2026-12-26, M1 accepted (owner)**

- The owner played the stage 6 build and answered the M1 question: breaking
  enemies in combat and rebuilding between fights is fun. No faults seen.
- The owner found it hard and reached only defeats, but judged it too early
  to tune difficulty while the models are graybox.
- On the agent's numbers (enemies, one attacker at a time, the silent dummy,
  salvage, upgrades, bonus rules, the Warlord, the end screen) the owner had
  no opinion yet. They stand as built, open for review after M1.
- The owner accepted M1 (`evidence/stage-7.md`).

**2026-12-26, direction for M2: the look (owner)**

- The next milestone gives the game its graphical feel. Destroying things and
  opponents in the instanced arenas must be fun, in a semi-realistic
  environment; the owner named Battlefield as the level of realism to aim
  for.
- Vehicles start from a detailed base designed as a whole, a robot and a
  four-wheeled vehicle. Modules are added to the base to transform it:
  Robocraft-like, less cubic, adding volume, attachment points, armour and
  weapons. A vehicle built only from blocks was rejected.
- A module's finish shows its level: L1 scrap, L2 clean industrial, L3
  painted in the colours of whoever built it. Quality is the existing level,
  not a new property.
- The four-wheeled vehicle drives like a car, arcade style, and rams: damage
  at speed is computed, not simulated.
- M2 is done in parts: first the vehicle in a piece of semi-realistic arena
  with visible destruction, then the robot base, then the modules, the
  finishes and a configuration screen to try them. Design:
  `workspace/2026-12-25_scrap-arena/m2-design.md`.

**2026-12-26, the look is cel shaded (owner)**

- Shown three cel-shaded renders of the same scene, the owner chose
  "wasteland": three hard bands of light, a warm, low sun, shadows tinted
  towards purple, dark brown outlines, dust haze with distance, and wear drawn
  as flat shapes. Reference: `workspace/2026-12-25_scrap-arena/references/m2-look-wasteland.png`.
  It replaces Battlefield as the reference for the look; destruction stays as
  designed.
- Mad Max, Carmageddon and mechs are references for the kinds of machines
  only. There will be machines in worse and in better shape, so the finishes by
  level stay: L1 scrap, L2 clean industrial, L3 painted.
- Next idea, to brainstorm: a score for the destruction a player causes, with
  bonuses for chaining destruction and damage. What the score gives the player
  is still open. *(Settled on 2026-12-27, below.)*

**2026-12-27, chain reactions and materials from destruction (owner and agent)**

- Owner: destroying buildings and infrastructure leaves resources that the
  player collects and uses. The raw material repairs the machine and changes
  its shape.
- Owner: destruction at the level of Just Cause 3, for its chains: explosions
  that spread and set off other buildings, and many ways and chains of events
  to set off ("a cade su b che fa esplodere c che fa prendere fuoco D").
  Just Cause 3 names the kind of destruction, not anything to copy.
- The owner's choices among the agent's options:
  - repair in the field, holding a key and standing still; the machine's shape
    changes only in the workshop, as M1 decided;
  - a chain multiplier on the material that drops, which answers what the
    destruction score gives the player;
  - chains built as reactions in data (inert, explosive, flammable) with
    computed effects, not physics-driven explosions or a heat grid;
  - built after M2 part 1 is closed, before the game code of
    `m2-machines-design.md`.
- The rest are the agent's calls, accepted with the design: the fuse, fire
  spread and charring, reactive pieces staying live when they fall, materials
  by surface, scrap becoming metal, one multiplier per player, and the repair
  rules.
- Design: `docs/scrap-arena/chains-and-materials-design.md`.

**2026-12-28, M2 part 1 accepted (owner)**

- The owner played the district. The look is accepted as seen in the
  game. Destruction is accepted with one finding: some buildings
  and materials do not break easily with the current guns. Explosions were
  not tried: the game has none until the chains.
- The owner could not test with three tanks firing at once. For play tests,
  `-- --hold-fire` brings the waves with every enemy holding its fire.
- During the play test the owner ruled the guns too fragile. A gun cube now
  holds 60, more than a siege tank's shell.
- Nothing else was retuned. The detailed items left for the owner (handling,
  haze and wear, effects and shake, ramming, the wave and the leader) stand
  as built, open. Whether buildings break easily enough is asked again in
  the chains plan's play test. Evidence: `evidence/m2-stage-7.md`.

**2026-12-28, a destructible world of cubes (owner and agent)**

- Owner: buildings too are made of cubes, as a feature of the game; the
  ground is destructible; hitting one point of steel cuts a section that
  holds a structure up; gas pipes tied to it can set something off; what is
  destroyed can be collected.
- Owner: the infrastructure is power lines, gas lines, underground tunnels
  and oil transport, with huge tanks and pipes through the city, at the level
  of destruction of Just Cause 3. Just Cause 3 names the scale, not anything
  to copy.
- The owner's choices among the agent's options:
  - detailed models cut into cubes, as the tank is, not a world of visible
    blocks;
  - the agent's four networks (power, gas, tunnels, oil), with tunnels the
    player can drive through;
  - pieces as cube grids, as robot modules are, with the ground as a grid of
    its own;
  - the order: cube structures, chains on cubes, speeds, the proving city
    built in cubes (with the ground, tunnels and networks), then materials
    and pickup with the technological and electrical materials.
- Two decided technical rules are replaced (above, "Decided technical
  rules"). The chains plan is rewritten for cubes before it runs. The proving
  city is built in cubes.
- The rest are the agent's calls, accepted with the design: the first cube
  health of each material, pieces keeping their own grid, crumbling ground,
  the tunnel lining, enemies in holes, pickup by driving over with a magnet
  module. Design: `docs/scrap-arena/destructible-world-design.md`.

**2026-12-31, no bullet hell for now (owner)**

- The partner asked, in the partner's chat, whether to drop the bullet hell
  altogether or leave it to one faction. The owner: "Togliamo per il momento il
  bullet hell". It is out of the pitch, the core loop and the pillars above.
  Nothing takes its place yet.
- What went with it: the rule that every projectile on the overworld travels on
  one horizontal plane. The arena's attacks, few, slow, heavy and telegraphed,
  stay as they are.
- Left open by the owner: the genre ("Survival? Action? Non e' il momento per
  decidere, anche se mi piace la struttura roguelike"), and whether the
  overworld keeps its isometric camera.
- Source: `direction.md`, "2026-12-31: three enemy factions; no bullet hell for
  now".

**2026-12-31, progression between runs (owner)**

- It exists: "la progressione fra le partite esiste, mi piace la struttura
  roguelike" (in kai's chat). What stays is blocks for the vehicle's starting
  configuration, without bonuses to statistics: "si, si sbloccano blocchi per la
  configurazione iniziale del mezzo".
- What a block gives follows its state, in lena's chat: "se non si distrugge o
  danneggia fino al farlo smettere di funzionare, si recupera. se non funziona
  ma non e' distrutto, solo si sblocca. altrimenti se distrutto, si recupera
  meta o meno dei materiali." That a block that still works unlocks too was
  lena's and the partner's reading, confirmed in the partner's chat ("si
  confermo"). This replaces an earlier answer of the same day, that only a whole
  block unlocks.
- After a core kill, in the partner's chat: the blocks still attached and
  working leave scrap, but unlock ("3", which was "Rottami, ma si sbloccano").
- "Between runs" above has the rules. Progression leaves "Out of scope for now".
- Source: `direction.md`, "2026-12-31: demolition, progression between runs, and
  the explosive shell".

**2026-12-31, an incapacitated module stops (owner)**

- In the partner's chat: the states are "nuovo, danneggiato, incapacitato,
  distrutto", and "incapacitato" takes the place of the state called Damaged
  until then ("B"). Below 60% of its cubes a module stops completely, the
  player's and the enemies'. The state table above says so.
- The partner had warned that this is harder on the player. The partner's
  suggestion for the play test: check how often the player is left without
  weapons or unable to move, and if it is too often, change the threshold, which
  holds for both sides.
- Built by issue #289. An incapacitated module keeps linking its neighbours, as a Damaged one did, until
  someone decides otherwise.
- Source: pull request #287, for `direction.md`.

**2026-12-31, one unlock for each core kill (owner)**

- In nora-game-designer's chat, told that the first tank killed at its core would
  unlock nearly every type there is, the owner chose "Uno scelto per nucleo": for
  each enemy killed at its core the player picks one block to unlock, and the
  blocks taken off before all unlock. This replaces the "3" recorded above, by
  which all the working ones unlocked.
- In the same chat, asked whether what was unlocked stays after a defeat: "Sì,
  restano".
- "Between runs" above has the rules. Design:
  `docs/scrap-arena/salvage-rule-design.md`.

**2026-12-31, first person as one more way to play (owner)**

- In lena's chat the owner asked for "la possibilità da giocare in prima
  persona", with a centred camera and one that turns without moving the aim. The
  partner asked to confirm it "come scelta in più, dopo la telecamera centrale";
  the owner answered "s i" (pull request #329, for `direction.md`).
- The view from behind the robot stays the main one.
- In nora-game-designer's chat the owner chose where the player sits: "Posto del
  cannoniere", in the turret with the gun at the right and the edges of a small
  cabin around the view; and then "A e B, si puo' cambiare", read as the driver's
  cabin too, with a key that changes between them (#327).
- On 2027-01-01, in the partner's chat, the owner approved the design, and the
  driver's cabin is decided after trying the gunner's seat ("A"; the words are in
  pull request #329).

**2027-01-01, a side without tracks or wheels drags (owner)**

- In the producer's chat the owner reported that tracks do not move, and that a
  robot that lost them drives on. Asked what one lost track does: "Si comporta
  come se avesse un solo cingolo. quindi il lato senza cingolo fa resistenza e
  l'altro si muove".
- On wheels: "ho visto mezzi senza le ruote sul lato sx e cmq muoversi
  agilmente, solo piu' lentamente", and, asked whether a side without wheels
  drags in the same way, "si la fisica e meccanica centrano".
- That it holds for enemies too is the producer's reading.
- "Decided technical rules" above has the rule. Source: issue #365, and the
  producer's messages of that day for the last quote.

**2027-01-01, a wreck stops an enemy's shells, so it moves (owner)**

- Asked, on the departments' Discord, whether an enemy tank with a wreck between
  it and the player moves to find a line of fire or shoots until the wreck is
  gone, the owner answered "A i bot non sono stupidi": it moves, and the wreck
  stays cover for the player (#372).
- So loose pieces block an enemy's weapons as walls do, those lying on a robot
  aside.
