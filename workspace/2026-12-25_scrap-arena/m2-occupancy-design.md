# Scrap Arena M2: module space, moving parts and module states

Design, 2026-12-27, from a conversation between the owner and the agent.
Status: approved by the owner on 2026-12-27. Choices marked *(agent's call)*
were made by the agent, and the owner can still overturn them. Everything else
the owner decided in the conversation.

This design amends `m2-machines-design.md` (approved 2026-12-27), whose
stages 1 and 7 it changes. It follows the moving-group rules of
`assembly-mechanics.md` ("Clearance, load and destruction acceptance").

## Intent

The owner's words: the starting vehicle is split into modules. A module can be
damaged, disabled or destroyed. Every module has a simple volume describing
the space it occupies, so that other modules know which areas are taken and
which can be used.

What the volume is for, in the owner's words: the interaction between a
modified chassis, the added modules (supports, joints, weapons) and their
movements. When a support extends the chassis, the free space changes. A joint
that turns or a weapon that swings must not pass through the chassis or the
other modules.

Today:
- **Occupancy.** It is the module's 0.5 m cubes. Placement rules check cells.
- **Joints.** A joint turns a fixed `yaw_limit_degrees` each way, whatever
  is mounted next to it.
- **The approved machines design.** It refuses any add-on placed in a moving
  part's sweep. For example, a rotor turning all the way round blocks its
  whole roof.
- **Blender.** Every model script already has simple closed volumes per
  module, the *proxies*, which decide the module's cubes. They do not reach
  the game.

## Goals

1. **Occupancy volumes.** Every module type has a simple volume: a few boxes,
   cylinders or convex shapes that wrap what it really occupies.
   - **The volume must contain the module's geometry,** within a small
     tolerance, and the pipeline checks this. An undersized volume lets parts
     visibly pass through each other; an oversized one shrinks arcs for
     nothing.
   - **Proxies are the starting point.** The Blender proxies that decide the
     cubes are used where they already bound the model. Where they do not,
     separate occupancy shapes are authored. For example, the vehicle gun's
     proxy is narrower than its turntable and shield plates *(agent's call)*.
   - **All the models export them.** The vehicle and tank scripts gain the
     same export *(agent's call)*.
   - **Types with no proxies.** A type with none, such as the M1 test
     fixtures and the cube robots, uses its cubes as boxes *(agent's call)*.
   - **The cubes stay what they are today:** the zones that take damage.
2. **Moving volumes.** Every moving part has its own volume: the part a joint
   carries, an arm that swings, a recoil slide's travel. The assembly check
   sweeps it.
   - **One rule for every movement,** each in its own units *(agent's call)*:
     - a recoil slide keeps a travel in metres, reduced and refused below a
       minimum like an arc;
     - free and spring hinges, and swinging weapons, use their kept arc as
       their end stops.
3. **Reduced arcs (the owner's choice, option 2).** When a module is mounted,
   in the debug hangar or the workshop:
   1. **Overlap.** If its occupancy volume overlaps another module's, the
      mount is refused.
   2. **Free arc.** For every joint, the free arc is computed:
      - its moving volume is swept over its whole range;
      - the angles where it would meet the chassis, the supports, the skin or
        any other module are removed;
      - other moving parts count as obstacles too: another joint's part is
        swept over that joint's kept arc, and the base's locomotion over its
        keep-clear volumes;
      - **mount order decides who adapts.** A newly mounted joint adapts to
        the ones already mounted, which keep their arcs. On any change, every
        arc is recomputed in mount order, so the same design always gives the
        same arcs *(agent's call: simple, and the player sees the cost of the
        piece they are adding)*.
   3. **The joint's range.** The joint keeps the contiguous free interval that
      contains its design pose. The interval may be asymmetric, for example
      −150° to +70°.
   4. **Too small.** If that interval is smaller than a minimum useful arc, or
      the design pose itself collides, the mount is refused.
   5. **Chained joints.** For two joints in a chain, every combination of
      the two angles inside the two kept arcs must be free.
   6. **Shown in the hangar.** The hangar shows each joint's kept arc, as a
      sector drawn around the joint, and what removed the rest.
4. **No collision checks in play.** In a fight, a joint moves only inside its
   kept arc, so no collision checks are needed. Arcs are recomputed only at
   the next workshop or in the hangar. A module destroyed in a fight does not
   widen its neighbours' arcs until then *(agent's call: predictable in a
   fight)*.
5. **Joints that ship with a base keep their authored ranges against that
   base's own parts.** Examples are the tank's turret and cannon and the
   vehicle's gun. Only add-ons can reduce them. The tank stays as it is,
   enemy tanks do not change, and the M1 tests keep passing *(agent's call,
   following the machines design)*.
6. **The base's own movement keeps its full range.** Wheel spin, suspension
   travel and steering, and leg swing are not reduced. An add-on may not
   enter those sweeps, which are the keep-clear volumes of the bases plan
   (`m2-bases-plan.md`) *(agent's call: locomotion belongs to the locked
   base)*.
7. **Module states (the owner confirmed the agent's reading).** The states
   follow the share of cubes left, as today, with a new state between
   damaged and destroyed:
   - **Intact and working:** full function, as today.
   - **Damaged:** reduced function, as today. In addition, a joint turns more
     slowly.
   - **Disabled (new):** stays mounted, occupies its space and holds what it
     carries, but does nothing. A joint locks in the pose it is in. A weapon
     stops firing. A wheel no longer drives.
   - **Destroyed:** comes off and frees its space, and what it carried falls
     with it. That is today's rule: modules no longer linked to the core
     come off.

## Non-goals

- Collision between moving parts during a fight (option 3, not chosen).
- The values of the minimum useful arc, the damaged joint's speed and the new
  state's threshold. They are balance, set by the builder and tuned in play.
- Moving volumes for joint kinds that the machines design leaves out:
  slides, telescopic slides, universal and ball joints.
- The skin's own collision against shots and rams, which the machines design
  already covers.

## Anti-goals

- **A part passing through the machine:** a joint, arm or weapon moving
  through the chassis or another module in play.
- **A refused mount with no reason shown.** The player must see what
  blocks it.
- **Surprises in a fight:** an arc that grows or shrinks during combat.
- **Broken M1:** any M1 test or bench stops passing.

## Constraints

The machines design's constraints hold unchanged:
- the same engine and tools;
- the 0.5 m grid for occupancy cells and the M1 rules;
- the locked base;
- the 30-module cap;
- p95 frame time under 16.7 ms.

Two more apply:
- the arc computation runs only when the design changes, never per frame;
- the M1 arena and its cube robots keep working with cube-box volumes.

## Approaches

The open question was what happens when a moving part would meet something.

1. **Refuse the mount,** as in the approved machines design. It is simple and
   predictable, but it removes many combinations: a full-turn rotor empties
   its roof.
2. **Reduce the arc** *(chosen by the owner)*. The module mounts and the joint
   loses only the angles that would collide. The hangar shows the arc that is
   left. Combinations survive, and the player sees what each choice costs.
   Nothing is checked in play. The cost is a sweep computation at assembly.
3. **Collide in play.** The part moves and strikes, then stops or deals
   damage. It is the most physical, but unpredictable and costly to run, and
   an axe jamming on its own chassis is frustrating.

## What changes in existing work

- **`m2-machines-design.md`, goal 3.** The rule "nothing may be placed in a
  moving part's sweep" now applies only to the base's locomotion (goal 5
  above). For joints, mounting in the sweep reduces the arc instead.
  - **Anti-goal "a machine hitting its own cargo".** It still holds, and
    reduced arcs are now what prevents it.
  - **Stage 1** gains occupancy volumes, the vehicle and tank included.
  - **Stage 7's movement batch** gains moving volumes, arcs and the disabled
    state.
- **`m2-bases-plan.md`.**
  - The shared pipeline exports each type's occupancy volumes, checks that
    they contain the type's geometry, and lets a base script author separate
    occupancy shapes where its proxies do not.
  - This can be a step before the owner's review (Task 5), re-running the
    three builds *(agent's call: the models do not change, only what is
    exported)*.
  - M04's legs need no separate moving volumes. Their occupancy volumes are
    exported like any type's, and the hand-authored keep-clear boxes stay the
    barrier for add-ons *(agent's call)*.
- **The game.**
  - `ModuleType` gains the occupancy and moving volumes.
  - `DesignRules` gains the overlap check and the arc computation.
  - The joint code gains the kept arc in place of the symmetric
    `yaw_limit_degrees`.
  - `RobotModule.State` gains `DISABLED`.
  - `JointMotor`, with its end stops, uses the kept arc.

## Left to the builder

- **The shapes** that represent a volume (boxes, cylinders, convex hulls)
  and how the sweep is sampled. The sampling must be conservative: no
  collision between samples, as `assembly-mechanics.md` asks.
- **The clearance margin** added around volumes.
- **For chained joints,** how the two arcs are chosen when several pairs are
  free.
- **How the hangar draws** an arc and names what removed the rest.
- **The disabled state's cube-share threshold** and the damaged joint's
  speed.
