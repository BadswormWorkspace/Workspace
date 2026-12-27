# Scrap Arena: the debug hangar

Design, 2026-12-27, from a brainstorm between the owner and the agent. Status:
built and accepted by the owner on 2026-12-27. Marked *(agent's call)* are choices
the agent made and the owner can still overturn; everything else the owner
decided in the conversation.

## Intent

Between fights the player edits their vehicle in 3D: the vehicle stands in
front of them, they turn around it, mount or take off modules, and see at once
what each change does, both as numbers and **live**, with the vehicle actually
moving. M2 part 3 makes weight felt in the handling (mass and centre of mass
change acceleration, roll and tip-over) and adds mechanism modules that swing
with their own inertia (flail, wrecking ball, piston ram). Those effects are
read by watching and driving, not from a table, so the preview has to be the
machine in motion.

The editor lives in a place in the game: the **debug hangar**. You enter it,
edit, try, and leave. It is a development tool: **the player normally has no
access to it** (owner, 2026-12-27). It is reached only by developers, by
running its scene or with a command-line option. How players edit their
vehicle in a run, in an in-game hangar or otherwise, is decided later.

This is the "configuration screen" of M2 part 3
(`workspace/2026-12-25_scrap-arena/m2-design.md`, "M2 as a whole", point 3),
given a place and a form.

## What the player sees and does

```
 ┌──────────── hangar ─────────────┬───── open door ──── yard ─────────┐
 │                                 │                                   │
 │   [vehicle on the platform]     │   preview copy drives a loop:     │
 │   ghost of the module to mount  │   sprint, tight turn, brake,      │
 │   (green fits / red does not)   │   fire at targets, ramp           │
 │                                 │                                   │
 │  ┌ catalogue ┐   ┌ stats: before → after ┐                          │
 │  │ modules   │   │ mass, CoM, speed, ... │      [T] drive it yourself │
 └──┴───────────┴───┴───────────────────────┴───────────────────────────┘
```

1. **Edit.** The vehicle stands on a platform inside the hangar; an orbit
   camera turns around it, as the M1 workshop's does. The player picks a
   module from the catalogue, points at a free attachment point, sees a ghost
   of it (green where it fits, red with the reason where it does not), turns
   it in quarter steps, mounts it, takes modules off, changes their level.
2. **Stats, before and after** *(agent's call)*. Next to the vehicle, the
   numbers that change with the edit in progress, shown as current → with this
   module: mass, top speed and acceleration (from thrust against mass), height
   of the centre of mass, firepower. On the model itself: a marker for the
   centre of mass and the firing arcs of the weapons. These complement the
   live preview; they do not replace it.
3. **Continuous preview** (owner's choice of a live preview; the form is the
   *agent's call*). Through the open hangar door the player sees the yard,
   where a copy of the current design drives a short fixed loop by itself:
   accelerates, makes a tight turn, brakes, fires and swings its mechanisms at
   targets, takes a ramp. When the design changes, the loop restarts with the
   new design. Weight, roll, tip-over and swinging parts show here.
4. **Driven test.** One key puts the player behind the wheel of that copy in
   the yard; one key brings them back to the editor, where they left it.
   Damage taken in the test does not stay on the design *(agent's call)*.

## Goals

- Edit a vehicle in 3D inside a hangar scene: mount, remove, turn, change
  level, with the M1 rules for what fits.
- See every edit's effect three ways: before/after numbers, markers on the
  model, and the vehicle moving in the yard.
- Drive the current design in the yard and come back to the editor with no
  scene load in between.
- Reach the debug hangar outside a run, for development only (its scene or a
  command-line option, nothing in normal play), as M2 part 3's
  configuration screen, with every add-on module at every level (the run's limits are decided later, see
  Non-goals).

## Decided after the builder check

Proposed by the agent and accepted by the owner on 2026-12-27:

- **The base is locked.** Its parts (chassis, cabin, wheels, core) cannot be
  taken off, and base parts such as a second chassis or the tank's tracks
  cannot be mounted. Only add-on modules are mounted and removed. This needs a
  base/add-on split in the catalogue or in `DesignRules`. Until part 3 brings
  its modules, the add-ons are the few that exist (weapons, turret, ram).
- **One base for now: the four-wheeled vehicle.** The base is not chosen in
  the hangar yet. The robot base joins when part 2 has built it, with a
  preview loop of its own, since the loop's sprint, tight turn and ramp suit
  car handling only.
- **The design leaving the hangar** becomes the player's vehicle for the next
  test match outside a run, kept in one save slot between sessions. It does
  not enter a real run until the run's rules are decided: with every module
  free it would skip the scrap and upgrade economy.

## Non-goals

- **Access for players.** The debug hangar is not reachable in normal play.
- **How a hangar works inside a run:** whether it is reached from the
  overworld or between waves, whether only salvaged modules and scrap are
  available, whether tests cost anything. The owner: "durante la partita
  vedremo come gestirla". The M1 workshop keeps working between waves until
  then.
- The final look of the interface and the HUD (M2 part 1 left it out, and it
  stays out here).
- New modules, new bonus rules, balance changes. The editor shows what the
  module system has; the weight handling and the mechanisms come with part 3.
- Audio.
- Gamepad controls (an open question in the project README).

## Anti-goals

These would make it a failure even if it works:

- **Trying a change costs a load or a long wait.** The point of option 1 is
  that the yard is a step from the editor.
- **The preview lies.** The copy in the yard must use the same handling,
  weapons and damage as play, not a mock-up of them.
- **The live preview makes editing stutter.** Editing must stay responsive
  while the copy drives.
- **Numbers that disagree with what the player sees in the yard.**

## Constraints

- Godot 4.8, GDScript, Jolt, the project as it is (`projects/scrap-arena/game`).
- Reuse the design and rules that exist: `RobotDesign` for the design,
  `DesignRules` for what fits and links to the core, `ModuleCatalog` for the
  modules, `RobotBody`/`PlayerRobot` for handling and damage, `CarHandling`
  for wheels.
- The scripted loop drives the copy with the same throttle, steering and fire
  values a player's input gives, through the same handling, so the preview
  runs the real handling. It does not press the global input actions, as
  `AutoplayVehicles` does: the editor's camera keys would steer the copy and
  the loop would turn the camera. The copy reads its controls from an input
  source of its own, the player's keys or the loop *(agent's call)*.
- Mounting is moving from cube faces to **attachment ports** with
  quarter-turn orientations (`workspace/2026-12-25_scrap-arena/assembly-mechanics.md`).
  The editor's interaction is "choose a free attachment point" from the
  start; underneath, it may still use today's cell grid until ports exist in
  the game *(agent's call)*.
- Weight felt in the handling (centre of mass, roll, tip-over) and mechanism
  modules are part 3 work, not yet in the game. Today mass only lowers
  mobility (`RobotBody`: thrust against mass). The stats and the preview show
  whatever the game computes; they grow as part 3 adds to it.
- The cel-shaded look of M2 applies to the hangar and the yard.

## Approaches

Considered, in the conversation of 2026-12-27:

1. **The hangar as a 3D scene with the yard outside; preview and test share
   the space.** The copy drives the loop in the yard, seen through the door;
   the test hands the player that copy. One space, no load between editor
   and test, and the hangar is a real place. Costs: the scene must be built,
   and the copy uses physics while the player edits.
2. **Editor in front, preview in a separate viewport, test in a separate
   scene.** Clean editor and a framed preview, but every test loads another
   scene and back: the cost the owner wants to avoid.
3. **Extend the M1 workshop in place** with stats, preview and a test key.
   Quickest, but the hangar would not exist as a place and the workshop lives
   in the combat arena; it would have to move later.

**Chosen by the owner: 1.** Of the preview forms (A: driven test only; B:
automatic loop only; C: both), **the owner chose C**. Build order *(agent's
call)*: the driven test first, then the automatic loop, because the driven
test reuses handling and arena that exist and tells whether a design works;
the loop is newer and its manoeuvres are better chosen once the test has been
played.

## Left to the builder

- The hangar and yard layout (size, door, ramp, targets), within the
  district's building kit and look.
- The exact steps of the loop, its length, and how it restarts.
- How the copy is kept light while the player edits (for example: the loop
  pauses while a ghost is shown, or runs at full rate only when idle).
- Key bindings, starting from the M1 workshop's (Q/E choose, F turn, left
  click mount, right click take off, U upgrade) where they fit.
- Where the stats and the catalogue sit on screen.
- Checks and captures, following the project's stage evidence.

## Owner's review, 2026-12-27

The owner played the debug hangar and accepted it as built: the hitch of
45 to 145 ms on an edit frame, the turret gun's arc drawn as a full disc,
and Enter leading to the district with its waves as the test match. No
agent's call was overturned (`projects/scrap-arena/evidence/debug-hangar-stage-7.md`).
