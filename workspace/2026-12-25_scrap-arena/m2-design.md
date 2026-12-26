# M2 design: the look, part 1 — the first slice

**Status:** approved by the owner on 2026-12-26, after a reviewer's questions
were answered: computed ramming, Battlefield as the reference for the look,
and CC0 textures allowed. It comes from
a brainstorm with the owner right after M1 was accepted. Once approved, a plan
with stages and checks follows, as `m2-plan.md`.

## Intent

M1 answered its question: breaking enemies in combat and rebuilding between
fights is fun. The owner also judged it too early to tune the difficulty,
"because the models are basic".

The next objective, in the owner's words, is the game's graphical feel. The
owner wants three things:

- **detailed models:** a robot and a four-wheeled vehicle;
- **a module system** in which the player transforms a vehicle by arranging
  modules on it;
- **fun destruction:** in the instanced arenas, destroying things and
  opponents is fun, in a semi-realistic environment.

## M2 as a whole

The owner agreed to split M2 into projects done one at a time, in this order:

1. **The first slice (this document).** The detailed four-wheeled base vehicle,
   driven like a car, in a piece of semi-realistic arena where destruction
   looks good. It shows early whether the look is right, before the work
   multiplies.
2. **The detailed robot base.**
3. **Modules added to the bases, finishes by level, and a configuration
   screen.** The modules are Robocraft-like but less cubic: they add volume,
   attachment points, armour and weapons. The screen chooses the base, the
   modules and their quality, then starts a test.

Decided by the owner during the brainstorm, for the later parts:

- **There is a base vehicle, very detailed, designed as a whole.** Modules are
  added to it. The owner rejected a vehicle built only from blocks.
- **The finish shows a module's level:**

  | Level | Finish |
  |---|---|
  | L1 | Scrap: faded mismatched paint, rust, chipped edges, grime |
  | L2 | Clean industrial: like the stage 2d tank |
  | L3 | Painted in the colours of whoever built the module |

  Upgrading changes the look. Quality is the existing level, not a new
  property. References, rendered in Blender, not in the game:
  - `references/m2-style-l1-scrap.png`
  - `references/m2-style-l2-clean.png`
  - `references/m2-style-l3-painted.png`
  - `references/m2-style-mixed.png`

  The renders come from `projects/scrap-arena/art/studies/style_study.py`.
- **Enemy module levels** are to be tried with the configuration screen, not
  fixed in advance.
- **Still open, to settle in part 3:** whether the stage 2d tank is remade so
  its pieces fit a module system (its hull, glacis, engine deck, tracks, turret
  and heavy cannon can be salvaged and mounted anywhere today), or kept as it
  is with only its turret and heavy cannon salvageable.

## Part 1 goals

1. **The base vehicle.**
   - **What it is:** a heavy armoured off-road four-wheeler in the clean
     industrial style of the stage 2d tank, very detailed:
     - big wheels that spin and steer;
     - suspension that visibly works;
     - a cabin with glass and a roll cage;
     - a ram at the front, in a Carmageddon spirit;
     - mounting points ready for part 3's modules.
   - **How it is built:** by a Blender script, cut along its cubes, so damage
     works as it does for the tank. Its parts are modules, like the tank's.
2. **Car handling, arcade style.**
   - The front wheels steer, it has momentum and slides a little, and it
     cannot turn on the spot.
   - Weapons fixed to the hull aim by turning the vehicle; a turret turns by
     itself, as today.
   - This is a third way to steer, next to legs (free movement) and tracks
     (tank steering).
3. **A semi-realistic arena: an industrial district at the edge of a town.**
   It replaces the grey square as the arena the game opens on. It holds:
   - a yard of cracked asphalt;
   - a two-storey workshop of brick and concrete, with a steel canopy;
   - an elevated catwalk between two buildings, to drop on an enemy;
   - shipping containers, concrete barriers, tanks, light poles and fences.
4. **A building kit** (approach A below).
   - **The pieces:** detailed, modelled in Blender: walls, walls with windows,
     floor slabs, pillars, beams, stairs, roofs, railings.
   - **Assembly:** the pieces are put together in Godot into several buildings.
   - **Breaking:** each piece is cut in advance into a few fragments.
   - **Collapse rules:** the rules of M1 stay. A piece stands on supports,
     falls without them, and a falling piece damages what it strikes.
   - **Landmarks:** a few are modelled whole, as in approach B, still divided
     into pieces in advance.
5. **Destruction you can see.**
   - **A destroyed piece splits into its fragments.** They fly, then settle as
     static debris.
   - **Hits leave traces:** sparks on metal, dust and chips on brick and
     concrete, shards on glass.
   - **Collapses throw dust.** Heavy impacts shake the camera a little.
   - **Robots spark when hit.**
6. **Light and materials.** Semi-realistic daylight with sun, sky, haze,
   shadows and ambient occlusion. Brick, concrete, asphalt, steel and glass
   are each told apart by their material.
7. **Ramming, computed.** At speed, the vehicle's contact damages what it
   strikes, by speed and mass, at the point of contact:
   - robots' cubes;
   - building pieces;
   - light props (fences, poles, barriers), which go down.

   The ram takes less damage than the rest of the vehicle, and nothing happens
   at low speed. It uses the same kind of rule as the damage dealt by falling
   pieces; it is not simulated physics.

**The look to aim for.** The owner named Battlefield as the reference for
"semi-realistic": materials that read as real, haze and light, dust, and
destruction that leaves chunks and debris. It sets the level of realism to aim
for, at the scale this project can produce; it is not a game to copy, and no
names, assets or recognisable elements are taken from it.

## Non-goals (part 1)

- **What waits for later parts:** the robot base, the modules, the finishes
  by level and the configuration screen.
- **The enemies keep their current look.** They get the new effects; detailed
  enemies come with the modules.
- **Audio,** even though it matters a lot to destruction.
- **The look of the interface and the HUD.**
- **Physics left out:** fracture computed at run time, Jolt vehicles, ramming
  simulated by physics (ramming is computed, goal 7).
- **New gameplay rules other than ramming.** No balance changes beyond the
  vehicle's handling, its ramming numbers and the arena's layout.

## Anti-goals

These would make part 1 a failure even if it technically works:

- A look that exists only in Blender renders.
- Destruction that is pretty but unreadable: dust that hides the enemies'
  telegraphs, or no way to tell what is about to fall.
- Frame rate lost to the detail and the effects.
- Debris that keeps costing physics after it has settled.
- An M1 behaviour broken on the way.

## Constraints

- **Tools.** Godot 4.8 with GDScript and Jolt; Blender 5.3 driven by Python
  scripts. Editable sources (`.py`, `.blend`) are kept next to their exported
  models.
- **Nothing paid or generated.** No paid providers, no image generation, no
  bought assets. Free textures under CC0 are allowed (owner, 2026-12-26).
  Each licence is read and recorded in `THIRD_PARTY_NOTICES.md`. The
  repository has no large-file storage, so the textures are few and of
  modest resolution.
- **Structures follow the specification.** They are divided into pieces in
  advance. A piece is a physics body only while it falls, and building pieces
  are larger than robot cubes.
- **Robots stay character bodies** (`RobotBody` extends `CharacterBody3D`). The
  car handling is computed, not simulated.
- **Frame time.** p95 under 16.7 ms at 1600 x 900 on the development machine,
  measured twice: during a fight, and during the full collapse of the largest
  building with every effect on.
- **Tests.** The tests and benches of M1 keep passing. The M1 arena stays
  available for them.
- **Repository content in English.**

## Approaches considered

For the vehicle and the modules, during the brainstorm:

- **A vehicle built only from blocks,** Robocraft style. The owner rejected
  it: there must be a detailed base.
- **A kit of generic modules with no base.** The owner chose it first, then
  replaced it with a detailed base plus modules.

For the destructible environment:

- **A. A building kit (chosen).** Detailed pieces modelled in Blender, assembled
  into buildings in Godot, each piece breaking into its own fragments.
  - Trade-offs: one kit makes the workshop, the catwalk's buildings and
    variants, and it uses the collapse engine of M1 unchanged. Buildings look
    somewhat alike.
- **B. Whole buildings modelled and cut into pieces,** like the tank. Each
  building is more unique, but each is made from scratch, with fixed break
  lines. The owner chose A, with a few landmarks made as in B.
- **C. Fracture computed at run time.** Excluded by the specification: too
  costly for the physics.

## The agent's calls (the owner can correct any of them)

- **The place:** an industrial district on the edge of a town. It is full of
  things to break that read as real; brick, concrete, steel and glass break
  differently; and the catwalk dropped on an enemy is the idea the game
  started from.
- **The vehicle:** a heavy armoured off-roader, as described above.
- **Where textures come from:** CC0 libraries such as Poly Haven or ambientCG.
- **Cracks before a piece breaks.** A damaged building piece shows cracks, so
  you can see what is about to give way.
- **The landmarks made whole:** the catwalk and a water tower.
- **The vehicle's finish:** clean industrial in part 1. To sit in a textured
  world, it gets surface detail: panel relief, grime towards the ground and
  small markings. It gets no rust and no chipped paint, which stay the sign of
  L1, so part 3's ladder still reads. Finishes by level arrive with the
  modules.
- **Rubble never traps the vehicle.** Small fragments do not block it, so a car
  that cannot turn on the spot does not get boxed in by its own destruction.
- **Keys.** Since stage 6, keys 1 to 3 start a new run with a design. Key 4
  starts one with the vehicle, so it must work through a whole run, workshop
  included.
- **The camera shakes** a little on heavy impacts.
- **The M1 arena stays** as a scenario for the M1 tests and benches. The game
  opens on the new district.

## Left to the builder

- **The arena:** the district's layout and size.
- **The kit:** the exact pieces, their sizes and how each is cut into
  fragments.
- **The vehicle:** its exact design and how its parts divide into modules and
  cubes.
- **Car handling numbers:** top speed, acceleration, grip, slide, and steering
  angle by speed.
- **Moving parts:** how the wheels and the suspension move.
- **The effects:** their technique and their limits.
- **The look settings:** the light, sky, haze and tonemapping, and which
  textures to use.
- **The plan:** the stage breakdown, and what each stage shows.

## Acceptance

As in M1, there are three separate results:

1. **The agent's checks pass:**
   - the vehicle cannot turn on the spot and turns at speed;
   - its wheels spin and steer;
   - it takes damage cube by cube like the tank;
   - kit pieces stand and fall by the M1 rule;
   - ramming at speed damages a robot and knocks light props down; at low
     speed it does nothing, and the ram takes less damage than the rest;
   - a destroyed piece splits into its fragments, which come to rest as
     static debris;
   - the catwalk dropped on an enemy damages it;
   - effects appear and are cleaned up;
   - every M1 check still passes;
   - frame time meets its target in a fight and in the largest collapse.
2. **The behaviour is visible in the game,** in native captures at 1600 x 900
   and short clips:
   - the vehicle in the district, and cornering;
   - a wall shot through, with dust and chunks;
   - the catwalk falling on an enemy;
   - the vehicle ramming through a fence and into an enemy;
   - glass breaking;
   - sparks on a robot;
   - the same view in the M1 arena and in the new one.
3. **The owner plays it and accepts it:** the game has its look, and
   destroying things is fun.
