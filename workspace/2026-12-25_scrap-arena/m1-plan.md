# M1 plan: one arena

**Outcome:** a playable Godot 4 arena where you strip enemy robots and buildings
apart in combat, rebuild your robot from the salvage between waves, and win or
lose. It answers one question: is breaking enemies in combat and rebuilding
between fights fun?

**Status:** M1 done. The owner played it on 2026-12-26, found it fun and
accepted it (stage 7). Every stage, 0 to 7, is done.

**Exists:** the game specification (`projects/scrap-arena/README.md`), this
card, Godot 4.8 installed on the development machine, and a project in
`projects/scrap-arena/game/` with Jolt active, the stage 1 arena, and robots
built from modules of several cubes with a target dummy (stages 2 and 2b), and
three designs to drive: the starter, a humanoid robot and a tank (stage 2c),
0.5 m cubes and a detailed tank (stage 2d), a house that collapses on the
dummy (stage 3), three enemy types with telegraphed attacks and a marker
for threats out of view (stage 4), waves, salvage collected by driving
over it and a workshop with upgrades and bonus rules (stage 5), and a run that
ends in a final wave against the Warlord, with a win, a loss and an end screen
(stage 6).
**Missing:** nothing for M1. What is open after it is listed under stage 7.

## Stages

### 0. Project ready

- **Output:** the current stable Godot 4 release and the status of its
  integrated Jolt physics, checked in the official documentation and recorded in
  the specification. Godot is installed with an install method the owner has
  approved. An empty project in `projects/scrap-arena/game/` with Jolt enabled
  and the engine cache excluded from Git.
- **Check:** `godot --headless --path game --editor --quit` opens the project
  and exits with code 0, and `tests/check_physics_engine.gd` shows that Jolt is
  the active physics engine. The original check, `godot --headless --quit`,
  cannot pass on an empty project because there is no main scene yet; it moves
  to stage 1.
- **Result (2026-12-25):** done. Godot 4.8.stable.official.6b1d9928d, standard
  build with GDScript, installed as a portable self-contained editor after a
  SHA-512 check. Both checks passed. The raw output is in
  `projects/scrap-arena/evidence/stage-0.md`.

### 1. Arena and movement

- **Output:** a graybox arena (a floor with walls and a tall block to test
  camera collision) and a player robot with a fixed shape. A third-person camera
  behind the robot on a `SpringArm3D`, so it does not pass through walls.
  Keyboard movement, mouse aiming with a crosshair, and projectiles that fly in
  3D toward the crosshair.
- **Check:** the arena is the main scene, so `godot --headless --path game
  --quit-after <frames>` runs the project and exits with code 0. The owner can
  move, aim and shoot. Next to the tall block, the camera stays out of the
  geometry. A native capture, and frame time measured with a projectile count
  fixed in the test.
- **Result (2026-12-25):** agent checks passed. The headless tests pass
  (movement, firing, hits, camera collision, crosshair placement, aim line clear
  of the robot), and the main scene runs with no errors. Native captures are in
  `captures/`. Frame time at 1600 x 900: mean 1.43 ms with 500 projectiles and
  2.26 ms with 2000. Four problems were found and fixed on the way, two of them
  only visible in the captures. Details and raw output are in
  `projects/scrap-arena/evidence/stage-1.md`. **Owner play test
  (2026-12-25):** accepted ("it seems good"), with no changes requested.

### 2. Block robots

- **Output:** a robot made of blocks on a 3D grid around a core. Every block has
  its own durability and function. A weapon has a firing arc set by its
  mounting position and fires at the crosshair only when the target is inside
  that arc. Propulsion provides movement. Anything no longer connected to the
  core detaches. A dummy robot serves as a target. Each block type is defined by
  data (type, size, function, attachment points), so a cube can later become a
  realistic technological or biological module without changing the system.
- **Check:** an automated test destroys a block and confirms that exactly the
  expected blocks detach. Another test confirms that a weapon fires inside its
  arc and holds fire outside it. In the game, a dummy that loses a weapon stops
  firing into that weapon's arc.
- **Result (2026-12-25):** agent checks passed. Five block types and two robot
  designs are data files. The stage 2 tests pass (exactly the cut-off blocks
  detach, arcs hold fire outside, the dummy stops firing on the side of a lost
  cannon, lost wheels slow the robot), the stage 1 tests still pass, and the
  main scene runs without errors. Captures and frame time are in
  `projects/scrap-arena/evidence/stage-2.md`. **Owner play test
  (2026-12-25):** accepted ("it seemed fine to me"). At the owner's request the
  agent also played it, through a scripted session in the game window
  (`--autoplay`). That session found a respawned dummy climbing into the sky
  inside the last dummy's debris; the dummy now appears on a clear spot, with a
  regression test.

### 2b. Modules

Added after the stage 2 play test: the owner decided that robots are built from
modules made of several cubes (specification, decision log).

- **Output:** module types defined by data: their cubes, function, faces that
  cannot attach and state thresholds. Robot designs place whole modules. A hit
  damages the cube it strikes. Each module is intact, working, damaged or
  destroyed according to its cubes left: full function while intact or working,
  reduced function while damaged, and a damaged module still links its
  neighbours. A destroyed module's remaining cubes fall as debris, and whatever
  loses its link to the core detaches. The starter robot walks on legs, and the
  dummy is rebuilt from modules. The HUD shows the state of your modules.
  Bonuses and upgrades only get the state they depend on here; their rules come
  with the workshop.
- **Check:** automated tests confirm that a hit removes only the cube it
  strikes; that each state starts at its threshold; that a damaged module keeps
  linking its neighbours; that a destroyed module drops its remaining cubes and
  cuts off exactly the modules beyond it; that a damaged cannon fires more
  slowly and damaged legs walk more slowly; and that every stage 2 behaviour
  still holds with modules. In the game, the owner shoots modules down through
  their states.
- **Result:** built. The new checks pass, and so do the stage 2 checks ported
  to modules; captures, frame time and an agent playthrough are in
  `projects/scrap-arena/evidence/stage-2b.md`. **Accepted by the owner with M1 on 2026-12-26.**

### 2c. A robot and a tank

Added at the owner's request (specification, decision log).

- **Output:** a rotating joint module that carries the modules mounted on it
  and turns them towards the crosshair at its own speed and within its limits;
  weapons on it aim with it, and destroying it drops what it carries. Tracks
  with tank steering. Two new designs made of cubes: a tank (tracks, hull,
  turret on a joint, heavy cannon) and a humanoid robot (two legs, torso on a
  waist joint, two cannon arms, head) that faces where it walks, or walks
  backwards, while its waist aims. Keys 1, 2 and 3 choose the starter, the
  robot or the tank, and restart the arena with it. The camera rises for taller
  robots, and the dummy aims at a robot's middle.
- **Check:** automated tests confirm that both designs build; that a joint
  turns at its rate and stops at its limits; that weapons on a joint fire only
  once it has turned towards the target; that a shot hits the cube where the
  joint has turned it; that destroying a joint drops exactly what it carries,
  even pieces resting on the hull; that the tank turns on the spot and drives
  along its hull; that the robot walking sideways keeps its torso on the
  crosshair; and that the earlier checks still pass. In the game, the owner
  drives both.
- **Result:** built. The new checks pass, and so do the checks of stages 1, 2
  and 2b; captures, frame time and an agent playthrough are in
  `projects/scrap-arena/evidence/stage-2c.md`. After the owner's first play
  feedback, the dummy aims at the core, leads moving targets and fires twice as
  often, and losing your core stops the game until you restart.
  **Accepted by the owner with M1 on 2026-12-26.**

### 2d. Smaller cubes and a detailed tank

Added at the owner's request (specification, decision log).

- **Output:** cubes of 0.5 m. The starter, the dummy and the humanoid robot are
  converted with the same shapes; damage left over once a cube is destroyed
  carries on along the shot's path, and a destroyed cube's piece flies off as a
  fragment that disappears after a few seconds. A tank of nine modules built in
  Blender by script, in a clean industrial style: an editable `.blend` source,
  one model per module cut into one piece per cube, and module types whose
  cubes follow the model. Modules with a model draw it instead of boxes.
- **Check:** automated tests confirm that the converted robots have the same
  shape, eight cubes for each old one; that destroying a module takes about as
  many shots as before; that leftover damage reaches the next cube along the
  path and stops when it runs out; that every tank cube has its piece of model
  and every piece its cube; that the tank still turns its turret, steers and
  drops its turret with the ring; and that the earlier checks still pass, with
  their numbers updated for the new cube. Frame time with the tank and the
  dummy is measured; if moving robots with hundreds of colliders costs too
  much, robots get a simple body for moving and keep the cubes for hits. Native
  captures show the tank whole and damaged. In the game, the owner drives the
  tank and shoots pieces off the dummy.
- **Result:** built. The new checks pass, and so do the checks of stages 1, 2,
  2b and 2c; the tank is 348 cubes in nine modules, each cube with its piece of
  the model. Leftover damage digs a hole around the hit rather than following
  the shot's line, a change the owner accepted. A rendering rework, one mesh
  per module and box colliders, keeps the frame time at that of stage 2c,
  measured side by side on the same machine; robots needed no separate body
  for moving. Captures,
  frame time and an agent playthrough are in
  `projects/scrap-arena/evidence/stage-2d.md`. **Accepted by the owner with M1 on 2026-12-26.**

### 3. Collapsing building

- **Output:** a building made of pillars, floors and walls. Each piece knows what
  it rests on, back to the ground. Pieces with no support fall as physics bodies,
  damage whatever is below them, and settle as static debris.
- **Check:** destroying the pillars makes the floor above fall, and a dummy
  underneath takes damage. An automated test covers the support logic. Frame time
  during a full collapse is measured and recorded with the machine and the scene.
- **Decision point:** if the collapse is too slow, simplify it before moving on.
- **Result:** built. A two-storey house of 26 pieces stands over the dummy, in
  two bays that stand independently. Breaking the two front pillars of the left
  bay drops that bay, and only it, on the dummy, which took 184 damage; every
  fallen piece comes to rest as static debris. The new checks pass, the support
  logic among them, and so do the checks of the earlier stages. A full
  collapse, 16 pieces falling at once, averaged under 3 ms a frame with p95
  under 5 ms on a heavily loaded machine, with two recurring frames of 11 to
  13 ms, so no simplification was needed. The owner accepted the rule for
  what stands and the crush damage, and set the frame-time target at p95 under
  16.7 ms. Captures, frame time and an agent playthrough are in
  `projects/scrap-arena/evidence/stage-3.md`. **Accepted by the owner with M1 on 2026-12-26.**

### 4. Enemies

- **Output:** two or three enemy types built from blocks, each with a
  recognizable attack and simple behavior: approach or keep distance, aim, fire.
  Arena attacks are fewer, slower and heavier than overworld bullet hell. Each
  one is telegraphed before it fires, and a threat outside the view gets an
  on-screen indicator. Enemies use the same damage system as the player.
- **Check:** each type is recognizable by its attack. Every attack is visibly
  announced before it hits, including attacks from behind the camera. An enemy
  that loses a weapon stops firing into that weapon's arc.
- **Result:** built. Three enemies made from the three designs: a gunner that
  circles at 16 m and fires a burst after a red aim line, a walker that closes
  in and fires a fan after its muzzles glow, and a siege tank that holds 22 m,
  stops its turret and fires one heavy shell after a thick orange line. No
  shot leaves before its telegraph is over. An enemy out of view gets an arrow
  on a ring round the crosshair, large and in its colour while it telegraphs.
  An enemy attacks only with weapons whose arc covers the player; with one
  gone, the checks see it hold fire on that side. Only one enemy attacks at a
  time, and with enemies the dummy no longer fires: two rules the agent added
  after the starter, attacked by all three at once, was destroyed in 12 s.
  The new checks pass, and so do those of the earlier stages. The enemies add
  about 0.45 ms a frame. Captures, frame time and an agent playthrough are in
  `projects/scrap-arena/evidence/stage-4.md`. **Accepted by the owner with M1 on 2026-12-26.**

### 5. Salvage and workshop

- **Output:** during a fight, the player collects detached enemy pieces by
  driving over them, and they go to an inventory. Between waves, a workshop
  phase without enemies lets the player mount them with a minimal editor, only
  in positions connected to the core. Pieces lost in a fight stay lost until the
  next workshop.
- **Check:** a piece collected from an enemy during a fight, mounted in the
  workshop, works in the next wave.
- **Confirmed by the owner on 2026-12-25:** module upgrades and bonus rules
  come into M1 here.
- **Result:** built. Modules that come off a robot whole are salvage under a
  green diamond, the last cubes of a destroyed module scrap under a yellow
  one; driving close collects them, during a fight or after. The arena runs
  in waves of one enemy of each type, with no replacements; once a wave is
  cleared, Enter opens the workshop. There the robot stands repaired without
  the modules it lost. A ghost, green or red, shows where the selected
  module would go: only where it overlaps nothing and links to the core.
  Modules upgrade to level 3 with scrap, and three bonus rules apply to every
  robot: shielded and paired between neighbours, fire control as a circuit.
  The new checks pass, and so do those of the earlier stages; the frame time
  is unchanged. In the agent's session a cannon collected from an enemy,
  mounted in the workshop, fired in wave 2. The session also found a wave 2
  tank climbing the wreck of the first, now fixed. Captures, frame time and
  the session are in `projects/scrap-arena/evidence/stage-5.md`.
  **Accepted by the owner with M1 on 2026-12-26.**

### 6. Complete run

- **Output:** a run made of an enemy wave, a workshop and a wave with a larger
  enemy. Destroying the larger enemy wins; losing the core loses. An end screen
  offers a restart.
- **Check:** played runs reach both a win and a loss.
- **Result:** built. A run is wave 1, the workshop, then a final wave of the
  Warlord and a gunner; the workshop names the final wave and a label shows
  the Warlord's core. The Warlord is a rust-red strider of 15 modules, nearly
  twice the volume of the siege tank, around a new heavy core that holds 800
  against the others' 80. Destroying its core wins; losing the player's core
  loses. The end screen shows how the run ended and what it came to, the game
  stops 2 s later, and Enter, R or the Play again button start a new run. In
  the agent's sessions two runs were won, destroying the Warlord in 9 s and
  13 s of the final wave. One run was lost in wave 1 in play, and one in the
  final wave with the robot scripted to stop fighting back. The sessions also
  found a robot being flung 20 m by one it stood on, now fixed. The new
  checks pass, and so do those of the earlier stages. Captures and the
  sessions are in `projects/scrap-arena/evidence/stage-6.md`.
  **Accepted by the owner with M1 on 2026-12-26.**

### 7. Review

- **Output:** native captures made with `gameplay-visual-review`, the collected
  measurements, and this card updated with the evidence.
- **Check:** three separate results. The agent's checks passed, the behavior
  is visible in the game, and the owner accepts it after playing.
- **Result:** done on 2026-12-26 with build `e732bd3`. Every agent check
  passes. Each M1 check has a native capture or a log from the game: an
  enemy's aim lines before and after losing a cannon, the house coming down on
  the dummy, a collected cannon's ghost in the workshop, and the end screens
  of a won and a lost run. A full collapse has p95 under 4.4 ms against the
  owner's 16.7 ms target, and stages 6 and 7 cost nothing measurable over
  stage 5. The owner played it: it is fun, no faults seen, hard but too early
  to judge with graybox models; the owner reached only defeats. **The owner
  accepted M1.** The review fixed two faults in the evidence tools: a bench
  that never ended after a loss, and a workshop capture that followed the
  real mouse. Details in `projects/scrap-arena/evidence/stage-7.md`.
- **Open after M1:** the difficulty, once the models are past graybox; the
  agent's numbers, which the owner has not reviewed (enemies, one attacker at
  a time, the silent dummy, salvage, upgrades, bonus rules, the Warlord, the
  end screen); the known limits recorded for each stage.

## Dependencies

0 → 1 → 2 → 2b → 2c → 2d. Stages 3 and 4 both need stage 2d and are
independent of each other. Stage 5 needs 2d and 4, stage 6 needs 4 and 5, and stage 7 comes
last. The
collapse comes early on purpose, because it is the largest technical risk.

## Decisions for M1

- The robot is never edited during arena combat; editing happens in the
  workshop between waves.
- Default controls for M1 are keyboard and mouse. The specification still lists
  controls as an open question.
- The arena uses a third-person camera behind the robot. The isometric overworld
  camera and the switch between the two cameras are not part of M1.
- Robots walk on legs or run on tracks in M1 (the owner moved tracks in with
  the tank). Wheels and melee weapons are not part of M1 unless the owner moves
  them in.

## Outside this plan (optional extensions)

Gamepad support, audio, effects beyond the minimum, art beyond graybox cubes,
saved robot designs and more enemy types.

## Constraints

- No paid providers and no image generation. The art stays as graybox cubes.
- Installing Godot needs the owner's approval of the method.
- Tests are scripts run by Godot in headless mode, without third-party
  libraries. A test framework such as GUT or gdUnit4 would go through
  `processes/library-integration.md`.
- Measurements name the machine they were taken on.
