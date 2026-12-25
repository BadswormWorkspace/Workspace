# M1 plan: one arena

**Outcome:** a playable Godot 4 arena where you strip enemy robots and buildings
apart in combat, rebuild your robot from the salvage between waves, and win or
lose. It answers one question: is breaking enemies in combat and rebuilding
between fights fun?

**Status:** stage 0 done (agent checks passed). Stage 1 is next.

**Exists:** the game specification (`projects/scrap-arena/README.md`), this
card, Godot 4.8 installed on the development machine and an empty project in
`projects/scrap-arena/game/` with Jolt active. **Missing:** all gameplay.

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

- **Output:** a graybox arena (a floor with walls), a top-down camera and a
  player robot with a fixed shape. Keyboard-and-mouse movement and aiming.
  Projectiles on one horizontal plane, handled in bulk rather than as one node
  each.
- **Check:** the arena is the main scene, so `godot --headless --path game
  --quit-after <frames>` runs the project and exits with code 0. The owner can
  move and shoot. A native capture, and frame time measured with a projectile
  count fixed in the test.

### 2. Block robots

- **Output:** a robot made of blocks on a 3D grid around a core. Every block has
  its own durability and function: a weapon fires from its side, propulsion
  provides movement. Anything no longer connected to the core detaches. A dummy
  robot serves as a target.
- **Check:** an automated test destroys a block and confirms that exactly the
  expected blocks detach. In the game, a dummy with its weapon shot off on one
  side stops firing from that side.

### 3. Collapsing building

- **Output:** a building made of pillars, floors and walls. Each piece knows what
  it rests on, back to the ground. Pieces with no support fall as physics bodies,
  damage whatever is below them, and settle as static debris.
- **Check:** destroying the pillars makes the floor above fall, and a dummy
  underneath takes damage. An automated test covers the support logic. Frame time
  during a full collapse is measured and recorded with the machine and the scene.
- **Decision point:** if the collapse is too slow, simplify it before moving on.

### 4. Enemies

- **Output:** two or three enemy types built from blocks, each with a
  recognizable fire pattern and simple behavior: approach or keep distance, aim,
  fire. They use the same damage system as the player.
- **Check:** each type is recognizable by its pattern. An enemy that loses its
  weapon on one side stops firing from that side.

### 5. Salvage and workshop

- **Output:** during a fight, the player collects detached enemy pieces by
  driving over them, and they go to an inventory. Between waves, a workshop
  phase without enemies lets the player mount them with a minimal editor, only
  in positions connected to the core. Pieces lost in a fight stay lost until the
  next workshop.
- **Check:** a piece collected from an enemy during a fight, mounted in the
  workshop, works in the next wave.

### 6. Complete run

- **Output:** a run made of an enemy wave, a workshop and a wave with a larger
  enemy. Destroying the larger enemy wins; losing the core loses. An end screen
  offers a restart.
- **Check:** played runs reach both a win and a loss.

### 7. Review

- **Output:** native captures made with `gameplay-visual-review`, the collected
  measurements, and this card updated with the evidence.
- **Check:** three separate results. The agent's checks passed, the behavior
  is visible in the game, and the owner accepts it after playing.

## Dependencies

0 → 1 → 2. Stages 3 and 4 both need stage 2 and are independent of each other.
Stage 5 needs 2 and 4, stage 6 needs 4 and 5, and stage 7 comes last. The
collapse comes early on purpose, because it is the largest technical risk.

## Decisions for M1

- The robot is never edited during arena combat; editing happens in the
  workshop between waves.
- Default controls for M1 are keyboard and mouse. The specification still lists
  controls as an open question.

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
