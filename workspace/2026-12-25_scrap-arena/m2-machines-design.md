# Scrap Arena M2: attachments, skin, new bases and modules

Design, 2026-12-27, from a brainstorm between the owner and the agent. Status:
proposed, awaiting the owner's approval. Choices marked *(agent's call)* were
made by the agent and the owner can still overturn them; everything else the
owner decided in the conversation.

It covers parts 2 and 3 of M2 as `m2-design.md` lists them ("M2 as a whole"):
the detailed robot base, and modules added to the bases. It works next to two
documents from the owner's other conversation:

- `assembly-mechanics.md` (in this card): the attachment-port contract, with
  ports, quarter-turn orientations and the A00 coupling;
- `docs/scrap-arena/debug-hangar-design.md`: the configuration screen of
  part 3, as a development tool players normally cannot reach. It offers every
  add-on module at every level, outside a run. Accepted there: the base is
  locked, and only add-on modules are mounted and removed. Its plan is
  `docs/scrap-arena/debug-hangar-plan.md`.

## Intent

The player should enjoy building a working machine out of what they find, and
see each combination act in play ("many combinations with different effects",
the owner on Mothergunship). Today a machine is a base plus a few modules
placed on 0.5 m cube faces, and the bases look like boxes.

The owner asked for four things:

- **Bases.** More bases to choose from, selectable in the game now.
- **Modules.** About ten modules per type, to see and choose which to mount.
- **Structural modules.** Modules that change what the base can do: they add
  attachment slots or a new freedom of movement.
- **Skin.** Material added to the base's skin piece by piece, like Lego:
  plates, planks and other found objects, so the machine grows in shape and
  stops looking cubic.

## What the player gets

- **New bases.** Three are selectable by key in the district, next to the
  vehicle (1) and the tank (2):
  - **R03** (3): a compact dune buggy with an exposed roll cage; light and fast.
    *Amended on 2026-12-28, when the owner approved the rebuilt R03 (see
    `docs/scrap-arena/m2-bases-handoff.md`): the owner rejected the jeep and
    the buggy, and R03 is a light four-wheel wasteland raider, between
    Carmageddon and Mad Max, with no exposed roll cage. Its module types and
    measures are in `docs/scrap-arena/m2-bases-layout.md`.*
  - **R07** (4): a six-wheeled compact flatbed truck, with a lot of deck for
    modules.
  - **M04** (5): a reverse-knee biped with a headless cockpit torso and no
    arms. This is the robot base of part 2.

  The IDs and concepts come from `docs/scrap-arena/chassis-candidates.md`.
  Those sheets are visual studies; the bases are rebuilt as detailed models.
- **Attachment points instead of cube faces.** Every base and every module
  offers ports where add-ons attach, in four quarter-turn orientations.
- **Structural modules,** in two families:
  - **Slots.** They take one port and offer more: plates, brackets, tees, hubs,
    beams, crossbars, gantries, outriggers. In the catalogue: J01–J07 and
    U06–U11.
  - **Movement.** Whatever is mounted on them moves with them. The catalogue
    lists them as J08–J30: rotary tables, rotors, hinges, slides, suspension
    arms, universal and ball joints, gimbals. This project builds only the
    ones that have something to drive them (goal 4).
- **Skin.** The player adds plates, wedges, planks and found objects to the
  base's faces, edges and roof, and skirts that hang over the wheels. The
  pieces have real volume: they change the outline, they are hit, they protect
  what is behind them and they break off.
- **Materials with character.** Each skin material has a weight, a toughness
  and what it resists best (shots, blades or impacts). For example:
  - sheet metal is light and holed easily;
  - steel plate is heavy and stops bullets;
  - planks are light and splinter;
  - tyres soak up rams;
  - concrete resists almost everything but slows the machine down.
- **Medieval weapons that fight as such.**
  - Blades, spikes, saws and lances do damage on contact, from the relative
    speed, as the ram does.
  - Weapons on a motorised hinge, such as the axe or the halberd, swing on the
    fire key.
  - Shields stop shots on their face and shoulder-charge on contact.
  - Siege weapons, such as trebuchets and catapults, throw heavy projectiles
    in an arc, and their throwing arm is a mechanism. The catalogue has none
    yet, so they get new IDs continuing it, from W46 onward, recorded here
    until the catalogue adds them *(agent's call)*.
- **Three kinds of damage:** shots, blades and impacts. They are what the skin
  materials resist. Rams, crushing, blunt weapons and heavy thrown stones deal
  impacts *(agent's call for which weapon deals which)*.
- **Mechanisms and weight felt in the handling,** the two part 3 choices from
  `m2-design.md`, are part of this project:
  - parts that swing with their own inertia (flail, wrecking ball, piston
    ram, catapult arm) hit what they meet, with damage from their speed;
  - mass and centre of mass change acceleration, roll and tip-over, so heavy
    skin is felt.
- **The tank (key 2) stays as it is.** It is not remodelled, but it gets
  attachment points for breaching and protection add-ons, such as a dozer
  blade or ram at the front and skirts or plates on the sides. The exact set
  is the agent's call. The enemy siege tanks do not change.
- **About ten modules per type,** chosen from the catalogue
  (`docs/scrap-arena/module-catalog.md`), keeping its IDs. The types are:
  - weapons: firearms, the medieval ones (W31–W45) and the siege ones;
  - structural slots;
  - structural movement;
  - utility;
  - skin materials.

## Goals

1. **Ports.** Ports replace cube faces as the place where add-ons attach,
   following the contract in `assembly-mechanics.md`: owner body, origin,
   outward normal, reference direction, quarter-turn orientation, and the
   seating gap of the A00 coupling.
2. **Skin anchors.** They are a second kind of attachment point:
   - **face anchors,** each storing how far the real surface sits from the
     grid face (the spike measured −0.37 m to +0.16 m on the vehicle);
   - **edge and corner anchors** spanning two faces;
   - **roof mounts** for racks;
   - **hangers** for skirts.
3. **Skin rules:**
   - a piece rests only on a solid surface, never on tubes, lamps or hoops;
   - where a piece stands off by more than about 5 cm, a visible support (a
     plank, bracket or standoff) is added automatically;
   - pieces may overhang the grid by up to 0.5 m;
   - collision follows the skin, so shots and rams cannot pass through visible
     pieces;
   - nothing may be placed in a moving part's sweep, such as the turret and its
     barrel or a joint's range. *Amended by `m2-occupancy-design.md`
     (approved 2026-12-27): for joints, a piece mounted in the sweep reduces
     the joint's arc instead, and the rule stays as written for the base's
     locomotion;*
   - skirts leave room for wheel travel.
4. **Structural modules** of both families mount on ports, and offer ports
   themselves. Each movement module must have something that drives it
   *(agent's call)*:
   - Motorised rotors, elbows and the gimbal aim what they carry at the aim
     point, as the mount bench does (`scripts/robots/joint_motor.gd`).
   - Free and spring hinges and struts swing with inertia.
   - The recoil slide is driven by its weapon's recoil.
   - Joints may be chained two deep, as a yaw joint carrying a pitch joint.
   - Left out for now: slides, telescopic slides, the ratchet, the breakaway
     coupling, and the universal and ball joints, since nothing drives them
     yet. Suspension and added wheels are left out too, because locomotion
     belongs to the locked base.
5. **The three bases are playable and selectable** in the district.
   - Each is built from the start with its ports and skin anchors, in the cel
     look, with cube damage zones as today.
   - R03 and R07 drive with `CarHandling`.
   - M04 walks: its feet plant without sliding at normal speed on the ground
     and on ramps, and it may turn on the spot *(agent's call)*.
6. **About ten modules per type** are modelled and mountable. Before
   modelling each batch, the agent proposes ten catalogue IDs and the owner
   approves them *(agent's call)*.
   - **Skin and the armour modules.** The armour tile, armour wedge, skirt
     plate and shield panel (U01, U02, U04, U05) become skin pieces on
     anchors. The spaced armour cage and the roof rack (U03, U09) become skin
     supports that other pieces rest on. None of them counts towards the
     module cap *(agent's call)*.
   - **The skin batch** is about ten piece kinds, each in its natural material
     (for example a steel plate, a plank, a tyre, a car door, a concrete
     slab). Materials are property sets that pieces carry. The owner approves
     the list before stage 1 *(agent's call)*.
   - **Utility.** Utility modules act only through systems the game already
     has: mass, armour, repair, salvage, the existing bonuses and light. No
     power, heat or sensing system is added. Modules that need one wait
     *(agent's call)*.
7. **The owner sees and mounts the new modules in the debug hangar.** It is a
   development tool with every add-on module at every level, using the ports,
   anchors and rules of this design. Runs keep their salvage and their
   workshop between waves unchanged until the run's rules are decided
   *(agent's call, following the owner's decision in the debug hangar
   design)*.

## Non-goals

- How modules are found and paid for in a run (the scrap economy); balance
  numbers. The builder sets the values, and the tests are qualitative.
- The hangar editor itself, which has its own design.
- Enemies built on the new bases.
- A full rigid-body vehicle with suspension, which `m2-design.md` defers.
- Audio, gamepad controls and the final interface look.

## Anti-goals

These would make it a failure even if it works:

- **Cubic machines.** A dressed base still reads as a box, in its outline as
  well as its surface.
- **Pieces that float,** or rest on a lamp or a tube.
- **Shots or rams that pass through skin** the player can see.
- **A machine hitting its own cargo:** the turret's barrel striking the junk
  on the roof.
- **Broken M1:** any M1 test or bench stops passing.
- **Too much clutter:** the base can no longer be recognised under its skin,
  as in the spike's heavy variant, where the skirts hid every wheel.

## Constraints

- **Engine and tools.** Godot 4.8, GDScript, Jolt; Blender 5.3 driven by
  Python scripts. Editable sources (`.py`, `.blend`) sit next to their
  exported models.
- **Nothing paid or generated.** No bought assets.
- **The M2 look:** cel shaded, as in `references/m2-look-wasteland.png`, with
  wear drawn by the shaders. Finishes by level (L1 scrap, L2 clean, L3
  painted) stay the part 3 decision in `m2-design.md`. Geometry is modelled
  once, and the level is given by material parameters *(agent's call)*.
- **Robots stay character bodies** (`RobotBody` extends `CharacterBody3D`),
  and car handling stays computed.
- **Existing code is reused:**
  - `ModuleType`: cubes, kind, `ram`, `braces`, `blocked_faces`;
  - `RobotDesign.add_module(type_id, cell, facing)`;
  - `DesignRules`: what fits, and links to the core;
  - `ModuleCatalog`;
  - the mount bench's joints.
- **Occupancy stays on the 0.5 m grid.** Ports and anchors sit at grid
  positions for occupancy and for the M1 rules. Their own offsets give the
  visual seat *(agent's call)*.
- **The 30-module cap stays.** Skin pieces do not count towards it; their
  weight limits them instead. Mobility stays thrust against mass, and this
  project adds weight felt in the handling (stage 2).
- **Handling stays computed.** Weight felt in the handling changes
  `CarHandling` and the tank's and walker's handling from mass and centre of
  mass. It does not turn them into rigid bodies. The enemies' handling follows
  the same rule, since they use the same code.
- **The base is locked.** Base parts are not removed or added; only add-ons
  are (as accepted in the hangar design).
- **The new bases are selectable in the district only.** The M1 arena's
  design list stays as it is, so `test_stage2c` does not change. The M1 arena
  and its workshop tests keep mounting on cube faces *(agent's call)*.
- **Frame time:** p95 under 16.7 ms at 1600 x 900 during a fight, with a fully
  skinned machine.
- **M1 keeps working.**
- **Repository content in English;** no volatile totals in prose.

## Approaches

The agent offered three, and the owner chose **A**:

- **A — Attachments first.**
  - **Order:**
    - ports and skin anchors first, on today's vehicle;
    - then the bases, one at a time: R03, R07, M04;
    - then the modules, in batches of about ten per type.
  - **Variant:** the Blender models of the three bases start straight away,
    since they do not touch game code.
  - **Pro:** nothing is redone, because every base and module is born with its
    attachments.
  - **Con:** the first novelty in the game is the system on the old vehicle.
- **B — Bases first.**
  - **Order:** the three bases enter at once on today's cube faces, and ports,
    skin and modules come later.
  - **Rejected because** the mounting points of five bases would have to be
    redone.
- **C — Catalogue first.**
  - **Order:** every model is built in Blender and shown in a viewer for
    choosing, then integrated later.
  - **Rejected because** nothing would be selectable in the game for a long
    time, against what the owner asked.

## Stages

The stages follow approach A. Each ends playable, with its evidence.

0. **The debug hangar,** built from its own plan on today's cells, before
   stage 1 *(agent's call)*.
1. **Ports and skin on the vehicle,** with the skin batch and the automatic
   supports. The debug hangar moves from cells to ports and anchors.
2. **Weight felt in the handling:** centre of mass, roll and tip-over.
3. **R03.**
4. **R07.**
5. **M04,** with walking.
6. **The tank's breaching and protection attachment points.**
7. **Module batches,** each about ten, with the IDs approved by the owner per
   batch:
   - structural slots;
   - structural movement, with the mechanisms;
   - weapons (firearms, medieval and siege), with the three kinds of damage
     and contact attacks;
   - utility.

*(agent's call for the order of stages 2 and 6)*

Game code starts after M2 part 1 is closed: stage 6, the owner's review in
stage 7, and the final review. The Blender work on the bases may start before.

## Evidence: the skin spike

There were two rounds of a throwaway Blender spike, on today's vehicle in the
chosen look. The renders are kept as references:

- `references/m2-skin-spike-comparison.png`
- `references/m2-skin-spike-silhouettes.png`

- **Round 1: flat face plates.** They change the surface but not the outline.
- **Round 2:** corner pieces, roof racks, skirts and overhang of up to 0.5 m.
  - The outline grows by 14–24% in area and by about 0.7 m in width, and the
    base is still recognisable.
  - With a solid-surface rule and visible supports, nothing floats.
  - Concrete and galvanised sheet needed stronger cues: chipped edges,
    aggregate and rebar, and a bright surface.
  - Without collision that follows the skin, shots would pass through the
    skirts.

## Left to the builder

- Port and anchor positions on each base; module dimensions; how the A00 seat
  is drawn.
- Balance values: material weights, toughness and what each resists, module
  stats, base stats.
- How collision follows the skin: one shape per piece, or cells grown into.
- How M04's legs are driven (procedural foot placement or authored clips),
  within the walking requirement.
- Which ten IDs to propose for each batch.
