# M2 design: the look, part 1 — the first slice

**Status:** approved by the owner on 2026-12-26, after a reviewer's questions
were answered: computed ramming, Battlefield as the reference for the look,
and CC0 textures allowed. It comes from
a brainstorm with the owner right after M1 was accepted. Once approved, a plan
with stages and checks follows, as `m2-plan.md`.

**Revised on 2026-12-26: the look is cel shaded.** While stage 2 was being
built, the owner reopened the look and chose a cel-shaded style, "wasteland",
from three rendered options. Mad Max, Carmageddon and mechs are references
for the kinds of vehicles and robots only: there will be machines in worse and
in better shape, so the finishes by level stay as decided. The sections
changed are marked *(revised)*; what the owner said is in "The look to aim
for".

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
  opponents is fun, in a semi-realistic environment. *(Revised: the
  environment stays believable in what it holds and how it breaks, but it is
  drawn cel shaded.)*

## M2 as a whole

The owner agreed to split M2 into projects done one at a time, in this order:

1. **The first slice (this document).** The detailed four-wheeled base vehicle,
   driven like a car, in a piece of arena where destruction looks good. It shows early whether the look is right, before the work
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
- **The kinds of machines** take after Mad Max, Carmageddon and mechs: rams,
  spikes, welded armour, exhaust stacks, saws, rotary guns (owner,
  2026-12-26). The finish by level still says how well kept a machine is.
- **Next idea, to brainstorm after part 1's design work** (owner,
  2026-12-26): a score for the destruction a player causes, with bonuses for
  chaining destruction and damage together. What the score gives the player
  is still open.
- **Customising like Mothergunship** (owner, 2026-12-26): what the owner likes
  there is "the possibility of having many combinations with different
  effects". Today's workshop combinations change numbers (shielded, paired,
  circuits); part 3 is to explore combinations whose effects show in play.
  The vehicle is to show off how configurable the system is, with "the physics
  of the modules in action". The owner chose, for part 3:
  - **modules that are mechanisms:** hinged parts that swing with their own
    inertia, such as a flail on a chain, a wrecking ball, a catapult arm or a
    piston ram. They hit what they meet, with damage from their speed.
  - **weight felt in the handling, simulated:** the scripted handling reads
    mass and centre of mass. Heavier means slower to accelerate; a high centre
    of mass means more visible roll, and a tip-over when overdone.

  A full rigid-body vehicle with suspension would mean redoing the stage 2
  handling and the enemies' movement. It waits until the simulated version has
  been played and found not physical enough.
- **Protection for wheels and tracks** (owner, 2026-12-26): the player may
  want to mount modules that shield them, such as skirts or guards.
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
3. **An arena: an industrial district at the edge of a town.**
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
6. **The cel look, light and materials** *(revised)*. Everything is drawn cel
   shaded, as in `references/m2-look-wasteland.png`:
   - three hard bands of light, under a warm, low sun, with shadows tinted
     towards purple;
   - dark brown outlines on everything: robots, buildings, fragments and
     debris;
   - dust haze that thickens with distance;
   - wear drawn as flat shapes: rust patches, chipped paint, dirt low down.

   Brick, concrete, asphalt, steel and glass are told apart by colour and by
   their wear shapes. Robots and the vehicle sit in the same light. How much
   wear a machine shows follows its level, so the L2 vehicle gets dirt low
   down but no rust.
7. **Ramming, computed.** At speed, the vehicle's contact damages what it
   strikes, by speed and mass, at the point of contact:
   - robots' cubes;
   - building pieces;
   - light props (fences, poles, barriers), which go down.

   The ram takes less damage than the rest of the vehicle, and nothing happens
   at low speed. It uses the same kind of rule as the damage dealt by falling
   pieces; it is not simulated physics.
8. **Wheels and tracks break by sections** (owner, 2026-12-26).
   - They are tough: losing even one of their cubes takes clearly more fire
     than losing a cube elsewhere.
   - With a few cubes gone they keep working, by the usual states.
   - Once the missing cubes cut a whole section across them, they break at
     once and come off as scrap. For a track, a section is a slice across its
     width and height at one point of its length. For a wheel, it is one
     position around the axle across the wheel's full width.
   - This holds for the vehicle's wheels and for every track, the player's and
     the enemies'.
   - Without its front wheels the vehicle no longer steers.
   - Toughness: 30 per cube (owner, 2026-12-26, after stage 3b). A wheel then
     takes 30 damage to break, against 22.5 before the rule, and a track
     takes at least 120, aimed at one slice.
9. **Only detailed machines in the district** (owner, 2026-12-26). The robots
   built only of plain cubes leave the district: the starter, the strider, the
   Warlord and the target dummy.
   - The player chooses the vehicle (key 1, the default) or the tank (key 2).
   - Every enemy is a siege tank. The final wave's leader is a tank with every
     module at level 3, in the Warlord's colour.
   - There is no target dummy.
   - **They leave the game entirely** (owner, 2026-12-26, after stage 3c).
     They were made to prototype the game; only the realistic machines stay.
     They are kept only as test fixtures, outside the game's data, because
     almost every test builds on the starter to check mechanics that stay:
     legs, the workshop, bonuses, enemy behaviour and collapses. The M1 arena
     becomes a test bench, and nothing the game opens can reach it.
   - The cube robots return as detailed mechs in part 2. Enemy vehicles need
     an AI that drives like a car; they come later, with ramming in mind.

**The look to aim for** *(revised)*. First the owner named Battlefield as the
reference for "semi-realistic". Then, on 2026-12-26, the owner asked for "uno
stile mad-max/mech/carmageddon, con cell shading", saw three cel-shaded
renders of the same scene, and chose "wasteland":
`references/m2-look-wasteland.png`, rendered by
`projects/scrap-arena/art/studies/cel_study.py`.
- **Battlefield no longer sets the look.** What stays from it is destruction
  that leaves chunks and debris.
- **Mad Max, Carmageddon and mechs** were named for the kinds of machines,
  not for the world: "poi ci saranno mezzi messi peggio e messi meglio".
- **The render is a target for light and drawing,** not for the models. Its
  vehicle and mech are quick sketches, and its heavy rust is one machine's
  condition, not the world's.

None of these is a game to copy: no names, assets or recognisable elements
are taken from them.

## Non-goals (part 1)

- **What waits for later parts:** the robot base, the modules, the finishes
  by level and the configuration screen.
- **The enemies keep their current models.** They get the cel shading and the
  new effects; detailed enemies come with the modules.
- **Audio,** even though it matters a lot to destruction.
- **The look of the interface and the HUD.**
- **Physics left out:** fracture computed at run time, Jolt vehicles, ramming
  simulated by physics (ramming is computed, goal 7).
- **New gameplay rules other than ramming and the breaking of wheels and
  tracks** (goal 8). No balance changes beyond the vehicle's handling, its
  ramming numbers, the toughness of wheels and tracks, and the arena's
  layout.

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
  bought assets. Free textures under CC0 are allowed (owner, 2026-12-26), but
  the cel look needs none *(revised)*: wear is drawn by the shaders. A texture
  used after all has its licence read and recorded in
  `THIRD_PARTY_NOTICES.md`, and stays small, since the repository has no
  large-file storage.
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

For the cel look *(revised)*, the agent's call, as the owner described the
outcome and left the how:

- **Band lighting in every material, outlines from one screen pass (chosen).**
  The shaders quantise the light into bands. One full-screen pass finds edges
  from depth and normals and draws them.
  - Trade-offs: it covers everything the camera sees, including fragments,
    debris and robots whose cubes disappear, at the cost of one pass per
    frame. Line thickness is the same everywhere, rather than set per object.
- **Outlines as a shell around each object.** It gives control per object,
  but it doubles what is drawn. It also has to follow the cubes the module
  shader hides, and every fragment would need its own shell.
- **Textures painted by hand.** This gives the most artistic control, but it is
  a great deal of work and weight for the repository. Wear drawn by the
  shaders follows a module's level for free.

## The agent's calls (the owner can correct any of them)

- **The place:** an industrial district on the edge of a town. It is full of
  things to break that read as real; brick, concrete, steel and glass break
  differently; and the catwalk dropped on an enemy is the idea the game
  started from.
- **The vehicle:** a heavy armoured off-roader, as described above.
- **No textures from outside** *(revised)*: the shaders draw the wear.
- **Cracks before a piece breaks.** A damaged building piece shows cracks, so
  you can see what is about to give way.
- **The landmarks made whole:** the catwalk and a water tower.
- **The vehicle's finish:** clean industrial in part 1, with panel relief,
  dirt towards the ground and small markings. It gets no rust and no chipped
  paint, which stay the sign of L1, so part 3's ladder still reads. Finishes
  by level arrive with the modules. If the vehicle lacks the character of a
  war machine in the new look (spikes, stacks), that is judged with the owner
  on the stage 3 captures.
- **The M1 arena keeps its old look,** so the same view in both arenas shows
  the change, and M1's evidence still matches what M1 shows.
- **Rubble never traps the vehicle.** Small fragments do not block it, so a car
  that cannot turn on the spot does not get boxed in by its own destruction.
- **Keys.** In the district, key 1 starts a new run with the vehicle and key 2
  with the tank (goal 9). The M1 arena keeps keys 1 to 4, the vehicle on 4. The
  vehicle must work through a whole run, workshop included.
- **The camera shakes** a little on heavy impacts.
- **The M1 arena stays** as a test bench for the M1 tests and benches, with
  the prototype machines as fixtures (goal 9). The game opens on the district,
  and nothing it opens reaches a prototype machine.

- **Key order and the leader (goal 9).** The vehicle is key 1 because the owner
  asked for one detailed base machine. The leader is the tank's own model at
  level 3: a bigger leader needs a model of its own, which waits for the
  machines' later parts.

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
- **The look settings:** the bands, colours, line thickness, light, sky,
  haze and tonemapping, matched to the reference render.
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
   - a wheel or track keeps working with a few cubes gone, breaks off once a
     section is cut, and the vehicle stops steering without its front wheels;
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
   - the same view in the M1 arena and in the new one;
   - the district next to the reference render, with the differences named.
3. **The owner plays it and accepts it:** the game has its look, and
   destroying things is fun. The look is judged in the game, not in the
   render.
