# Scrap Arena: the Unreal comparative laboratory

Issue #370, 2027-01-01, by dante. **Approved by the owner**, 2027-01-01, in the
producer's chat, as otto reported it on #370: asked about approach C, a first
playable version and the gates, "si". What is installed:
[inventory](../../projects/scrap-arena/evidence/unreal-lab/inventory.md).
Added after the approval, at quinn's review of PR #376: the inputs of S1, S2 and
S4, and how G2, G3 and G4 are checked. They put numbers on what was approved.
On 2027-01-01 the descriptions of the engine's own code were taken out of this page, by
the owner's decision ([direction](../../projects/scrap-arena/direction.md), "2027-01-01:
the plan of the move to Unreal is approved", point 2); what is decided here did not change.
One risk was written again and not only cut: "Physics at a fixed step is experimental in
Unreal" rested on a remark in the engine's code, so the row now says what G1 measured.

**G1 ran on 2027-01-01.** The project builds and packages. The plugin for the
wheels fails, so physical driving uses our own forces and the module built on the
plugin is dropped: [results](../../projects/scrap-arena/evidence/unreal-lab/g1/README.md).

Numbers marked *first value* are dante's and change with the first test.

## Intent

The owner wants to judge Scrap Arena in Unreal Engine 5.8 against Scrap Arena in
Godot from evidence: same rules, same reference assets, a slice to play and
measures to compare.

The specification set Unreal aside because it is "oversized for this style and
slower to iterate". The laboratory tests those two reasons as well as the
physics: it measures the size of the build, the memory and the time from an edit
to playing it.

**Goals:** a playable slice with modular machines on wheels, tracks and legs that
get worse as they are damaged, parts that come off, a building that comes down,
and salvage; the same scenarios measured in both engines; a reasoned conclusion.

**Not goals:** a port of the game; the workshop, waves, sound, progression or
overworld; multiplayer; final art.

**What would make it fail even if it runs:** a beautiful Unreal scene with other
rules, compared with a Godot scene that does more work.

## Verdict on feasibility

**Feasible, if our rules stay ours and Chaos only moves bodies.** The two
libraries the issue names are installed and can be packaged, but:

- Chaos Modular Vehicle is experimental, and G1 showed that it cannot drive a machine
  as light as ours. Tracks and legs follow this game's rules, so they would be ours
  in any case;
- Chaos Destruction has its own rules for what breaks, and ours are cubes with
  health, so letting it decide the damage would change the game.

## The difference that matters most

**In Godot the machines are not driven by physics.** They are character bodies
moved by computed speeds; ramming and crushing are formulas; only falling pieces
are rigid bodies. In Unreal the natural way is a rigid body with a force at each
wheel. Comparing the two directly would mix up the engine and the driving model.
So the laboratory has both, behind one switch:

- **parity driving:** the Godot formulas, moved over. This one is compared;
- **physical driving:** forces at each wheel, track section or foot. This one
  shows what Unreal could add, and is reported apart.

## Approaches

**A. Chaos decides everything.** Geometry collections for machines and buildings,
Chaos for the damage, Modular Vehicle for driving. The fastest to look spectacular.
The rules are not ours, the results cannot be compared, and it rests on
experimental parts.

**B. A faithful port.** All the rules and the computed driving, with Chaos only
for falling pieces. The cleanest comparison, but it never asks what Unreal gives
that Godot does not.

**C. Our rules decide, Chaos carries them out (recommended).** The rules are a
plain C++ module that knows nothing of the engine. Chaos moves what the rules
release. Driving has the two modes above, and one scenario repeats the collapse
with a geometry collection, to see the native way. It costs more than B, by the
physical driving, and it can fall back to B if that part fails.

## Architecture (approach C)

```
 input, shots, contacts
        |
        v
  ScrapRules  (plain C++, no engine physics)
  cubes, module states, links, support, ram, crush, one side dragging, salvage
        |
        |  events: cube lost, state changed, group detached, piece unsupported
        v
  ScrapLab  (actors, camera, HUD, scenarios, frame log)
        |                 |                     |
   parity driving    physical driving      falling pieces, debris, salvage
                     (our own forces)
```

| Module | Holds | Depends on |
|---|---|---|
| `ScrapRules` | every rule, as data in and events out | Core |
| `ScrapLab` | the playable slice and the scenarios | `ScrapRules`, Chaos, cluster union |
| `ScrapLabEditor` | rebuilds the content from recipes | editor only |
| `ScrapLabTests` | the rules against the Godot results | `ScrapRules` |

A fifth module, `ScrapLabModular`, was to hold wheels through Chaos Modular
Vehicle. It is dropped since G1.

Rules of construction:

- **One way.** Chaos reports a contact (who, where, how fast). `ScrapRules`
  decides the damage. Chaos never breaks anything by itself.
- **One change of a machine's make-up for each frame.** Detachments wait in a
  queue. In G1, adding and removing on the same frame ended in an error; the
  rule stays, since it also keeps the order of events the same in every run.
- **Data comes from Godot, unchanged.** A script run outside the game exports the
  module, robot and structure resources to JSON. Nobody types a number twice.
- **Content is rebuilt, not stored in Git.** The glTF models come from the asset
  store; a recipe imports them and builds the map. `.uasset` and `.umap` stay out
  of Git, and so do Epic's samples.

### How each thing works

| Thing | Parity | Physical |
|---|---|---|
| Hull | moved by the computed speed | one rigid body; mass, centre and inertia follow the cubes left |
| Wheels | the car formula of `car_handling.gd` | a ray, a spring and grip at each wheel, by our own forces |
| Tracks | the track formula, and #365's drag on a dead side | a row of contact points for each side, our own forces; a dead side only drags |
| Legs | free movement, as the M1 prototypes | a spring and a push at each foot; bones follow only for the look |
| Getting worse | by module state: full, working to 60%, then stopped | the same states, and a contact point goes when its cubes go |
| Parts coming off | the links to the core decide; the group becomes one body | same |
| Building | cubes, support and splitting from `ScrapRules`; only falling parts are bodies | same; and one collapse as a geometry collection |
| Salvage | the table of `salvage-rule-design.md` | same |

**Legs need a warning.** In the game today legs exist only in the M1 prototypes
(`game/tests/fixtures/prototypes/`), with free movement. What the owner decided
for a machine that loses a leg (#201: physics decides, a two-legged one falls,
drags itself and shoots) is not built in Godot. So walking can be compared, and
losing a leg can only be shown.

The components are fantasy parts with invented values, as in the game. Nothing
models a real weapon.

## The slice

The district's yard, its workshop building and a container stack. Three machines
to drive: the vehicle, the tank and the strider of the M1 prototypes. One siege
tank as opponent, with its telegraph and its shot, and simple driving. Shoot,
cut parts off, bring the building down, collect.

The full enemy behavior is not ported. Scenarios measured against Godot
therefore run **without enemies**, in both engines.

## Scenarios to compare

Same commit of the Godot game, same JSON data, 1600 x 900, no vertical sync, same
camera path, same scripted input. The Godot side runs from a script outside the
game, as `render_probe.gd` does for #219, so no game file changes.

| | Scenario | Both engines | What it says |
|---|---|---|---|
| S1 | **Driving.** Vehicle and tank: speed up, turn, stop; whole, then with one wheel lost, then with one side dead. [Inputs](#the-inputs-of-s1-s2-and-s4) | yes, parity | turn for each metre, distance to stop: same rules |
| S2 | **Shots.** 500 of the game's bench projectiles in flight, 12000 frames after 120 of warm-up, no enemies. [Inputs](#the-inputs-of-s1-s2-and-s4) | yes | the cost of many small things |
| S3 | **Collapse.** The arena house cut at its supports until everything is at rest | yes | falling bodies, frame peaks, time to rest |
| S4 | **Dismantling.** A siege tank's turret ring is destroyed; turret and cannon fall, come to rest and are collected by the rule below | yes | detaching, salvage |
| S5 | **Walking.** The strider on flat ground | yes, parity | movement only |
| S6 | **Physical driving.** S1 again with forces | Unreal only | what physics adds, and its cost |
| S7 | **Native collapse.** S3 as a geometry collection | Unreal only | the native way, with its own rules |
| S8 | **Losing a leg** | Unreal only | shown, not compared |

S3 uses the scene of `--bench-collapse`, which has figures on record. They were
taken on older builds, so Godot is measured again beside Unreal.

### The inputs of S1, S2 and S4

Read in the game's data on 2027-01-01. They are here so that the comparison can
be checked by eye. The export from Godot is what both engines read, and every
report names its commit: these values change as the game does
(`speeds-design.md`).

**S1, driving.**

| | Vehicle (wheels) | Tank (tracks) | Where |
|---|---|---|---|
| Top speed | 14 m/s | 7 m/s | `wheel.tres`, `track.tres` |
| Acceleration | 7 m/s² | 12 m/s² | same |
| Braking against the motion | 22 m/s² | the acceleration, 12 m/s² | `car_handling.gd`; `robot_body.gd`, `drive` |
| Rolling with no throttle | 2.5 m/s² | the acceleration, 12 m/s² | same |
| Turning | front wheels up to 34° at a standstill and 9° at top speed, reached at 120° a second; sideways grip 6 | 60° a second on the spot or moving | `car_handling.gd`; `module_type.gd`, `turn_rate_degrees` |
| **Distance to stop from top speed**, braking | 4.45 m | 2.04 m | worked out, v² / 2a |
| The same, no throttle | 39.2 m | 2.04 m | worked out |
| **Turn for each metre** at top speed, full steer | tan 9° over the distance between the axles | 8.6° | worked out |

The worked-out figures are for a whole machine at full mobility, without the
rounding of a 60 Hz step. What the two engines must agree on is the run, by G2's
tolerance: position, heading and speed at every step of the same scripted input.
With a wheel lost or a side dead, the values come from the Godot run of the same
input. #365's drag on a dead side is added when it is merged.

**S2, shots.** The projectile is the one of the game's own bench (`--bench`),
not the shell of a weapon: 40 m/s, straight, no gravity, no damage, no blast,
gone after 3 s, drawn as a sphere of 0.12 m radius, one ray along its path at
each physics step. It pushes a loose body it hits, with an impulse of 0.15 times
its velocity at the point hit (`projectile_system.gd`, `impulse_per_speed`); both
engines do it. Each one that hits or expires is replaced at once. In the
bench the starting points and directions are random without a seed, so the
scenario uses one list, written once from a fixed seed and read by both engines.

**S4, dismantling.** One intact siege tank of `siege_tank.tres`, alone, standing
still. The script takes the cubes of the turret ring until the ring is
destroyed, all in one step. Then:

- **which pieces count:** the turret and the heavy cannon, which come off as one
  piece. Cubes and scrap of the ring fall too and are counted apart;
- **at rest:** below 0.2 m/s and 0.2 rad/s for 0.5 s. It is the game's rule for
  the pieces of buildings (`falling_piece.gd`); a robot's turret is a `Debris`,
  which has none, so here it is only how the scenario measures, in both engines;
- **collected:** the scripted machine drives to the piece and the piece is gone
  once its nearest cube is within 2.5 m across the floor and 3 m in height
  (`arena.gd`);
- **expected:** turret and cannon recovered as modules and both unlocked, since
  they came off working before the core went (`salvage-rule-design.md`). The core
  is not destroyed, so there is no pick.

Collecting is a rule, so `ScrapRules` holds it. Until it is built there, S4
measures the fall only, and the report says so.

### Measures

- **For each frame, written by the game itself in both engines:** frame time
  (p50, p95, maximum), processor and GPU time, number of moving bodies.
- **From outside, the same tool for both:** process memory, video memory,
  processor share. This follows silas's method and folder layout of #219.
- **Once:** load time, size of the packaged build, time from a one-line code edit
  to playing again.
- Three runs for each scenario, alternating the engines, every run kept.

**Two looks in Unreal.** *Matched*: no Lumen, no Nanite, no virtual shadow maps,
ordinary shadows, so that the drawing work is close to Godot's. *Native*: what
Unreal offers, chosen with astra. Only *matched* is compared.

**Fair builds.** Godot has been measured so far with the editor's program, since
no export templates are installed. Unreal would be a packaged build. Both should
be packaged: that needs Godot's official templates for the same 4.8-stable, free,
with no change of version. Without them the report says that Godot is at a
disadvantage.

## Gates

A gate that fails stops the work there, and the report says so.

| Gate | Passes when | Who |
|---|---|---|
| **G0 Design** | the owner accepts this document: passed, 2027-01-01 | owner |
| **G1 Ground** | an empty C++ project packages in Development and Shipping; a cube hull on four plugin wheels drives straight and brakes; 50 removals of a wheel, one for each frame, with no assertion, no crash and no body thrown *(first value)*. **2027-01-01: both packages made; no counted run passes, the plugin fails `drive` and `remove`** | dante |
| **G2 Same rules** | the same inputs give the same lost cubes, states, detached groups and fallen pieces as Godot, and decimal values within 0.1%, or within 0.001 of their own unit (m, m/s, degrees) where that is larger *(first values)*. Before that, [Godot repeats itself](#g2-a-godot-run-that-repeats) | dante, ilan reads the cases |
| **G3 Sound physics** | all the measures of [the table below](#g3-what-is-measured) keep their limits, at 30 and at 60 frames a second | dante, pip |
| **G4 Playable** | wheels, tracks and legs driven for ten minutes each with no crash; every goal of [the list below](#g4-the-goals-of-the-slice) reached by hand, and the table filled in | pip, quinn |
| **G5 Measured** | S1 to S5 in both engines, three runs, raw files kept; the method read by silas before the runs | silas, quinn |
| **G6 Conclusion** | every claim has its file; what could not be compared is listed | owner |

**The plugin failed G1,** so physical driving uses our own forces and
`ScrapLabModular` is dropped. The slice never depended on it.

### G2: a Godot run that repeats

- Every case runs twice in Godot, headless, at a fixed step of 1/60 s, from the
  same exported input. The two records must be identical: the same lists of
  cubes, states, groups and pieces, and the same decimals as written in the file.
- The record holds what the rules decide, not where falling bodies end: physics
  engines differ there, and S3 measures it.
- The game draws random numbers without a seed for fragments, rubble and sounds
  (`cube_fragment.gd`, `building.gd`, `impact_sounds.gd`). They are looks, and
  stay out of the record.
- A case that does not repeat is corrected, or listed as not comparable and not
  used. It never gets a wider tolerance.

### G3: what is measured

All *first value*. A body's speed is the one the physics gives it, not its change
of position between two frames. In G1 a wheel's position jumped on the frame it
came off, and read as 30 m/s on wheels that then went on at 10. That first
frame is reported apart, as the distance of the jump. Runs with async physics do
not repeat exactly, so each case is tried at least three times and the worst
counts.

| | How it is tried | Limit |
|---|---|---|
| **Through walls** | each machine against a fixed wall 0.5 m thick, head on and at 45°, at its own top speed and at 38.9 m/s, the highest the game plans (`speeds-design.md`); ten hits each | the centre of its hull never passes the near face of the wall |
| **Trembling** | each machine with no input, whole and with a wheel, track or leg gone: 5 s to settle, then 10 s watched | never above 0.05 m/s, and its centre moves less than 0.02 m |
| **Thrown, machines** | every removal of S1, S4 and S6 | from the second frame after it comes loose, no body faster than the machine's top speed by more than 11 m/s, and none rising more than 3 m: G1's limits, 25 m/s for a machine of 14. On the first frame, no jump of more than 0.1 m beyond the machine's own motion |
| **Thrown, collapses** | every collapse of S3 and S6 | no body faster than a free fall from its starting height, plus 3 m/s, and none rising more than 3 m above it |
| **Falls** | every piece of S3, and the turret of S4 | at rest (below 0.2 m/s and 0.2 rad/s for 0.5 s) within 10 s of coming loose, without being frozen by force |

Godot stops a slow piece of a building by force at 10 s (`falling_piece.gd`,
`MAX_FALL_SECONDS`).
The report says how many pieces ended that way in Godot.

### G4: the goals of the slice

The report carries this table filled in, with one line for each try. A goal not
reached stays in it, with the reason.

| Goal | How it was tried | Reached | Time |
|---|---|---|---|
| Drive the vehicle around the yard and back | | | |
| The same with the tank | | | |
| The same with the strider | | | |
| Shoot a wheel off the vehicle and keep driving, worse | | | |
| Kill one side of the tank and see it drag | | | |
| Drop the siege tank's turret by its ring | | | |
| Collect the turret and the cannon | | | |
| Bring the workshop building down | | | |
| Defeat the siege tank | | | |
| Lose to the siege tank | | | |

**Frame time.** The project's gate stays p95 under 16.7 ms at 1600 x 900 on the
reference PC. The laptop is measured and reported and does not decide, as the
owner settled for #65. It gets only the packaged build, never the engine.

## Order of work

1. **G1**, a throwaway project: can we build, package and lose a wheel? *Done.*
2. Export from Godot, `ScrapRules` and its tests: **G2**.
3. Parity driving, detaching, building, salvage.
4. Physical driving: wheels, tracks, then legs: **G3**.
5. The slice, the opponent, the look with astra: **G4**.
6. Scenarios and measures: **G5**. Screenshots, video, conclusion: **G6**.

Steps 1 and 3 to 6 need the editor, builds or a free machine: each window is
agreed with otto. Step 2 is mostly writing; its builds need a window too.

## Risks

| Risk | Likelihood | What it would do | Answer |
|---|---|---|---|
| The plugin does not fit light machines, or breaks when parts are lost | **happened** | no wheels through the plugin | our own forces, as planned |
| Our own forces take longer than the plugin would have, or tremble as it did | medium | physical driving late or missing | wheels before tracks and legs; G3; parity driving alone is enough for G4 and G5 |
| The comparison is unfair without anyone noticing | high | a wrong conclusion | parity driving, G2, the matched look, packaged builds on both sides |
| Runs with Unreal's physics at its own fixed step do not repeat exactly | medium | different results at different frame rates | S1 and S3 repeated at two frame rates in G3 |
| Legs take all the time | medium | no slice | last in the physical step; walking in parity is enough for G4 |
| Builds and cooks get in others' way | high | disturbed measures and sessions | windows from otto; nothing starts without one |
| The engine is shared with RefactorTactics | low | breaking that project | no source, setting or binary of the engine changes; its build tools leave files of their own there, listed with G1's results |
| The engine is updated during the work | low | figures that do not compare | the exact version goes with every measure; a change repeats the gates |
| Unreal content ends up on GitHub | low | a breach of the asset rule | ignore rules before the first import, and a check of the staged files |
| The laptop cannot run it | medium | no second machine | reported as a result |

The engine's licence and its royalties against Godot's MIT licence are part of
the conclusion. They will be read from the current text then, not from memory.

## Where things go

- Project: `projects/scrap-arena/unreal-lab/`. Source, configuration and recipes
  in Git; content, builds and caches ignored.
- Evidence: `projects/scrap-arena/evidence/unreal-lab/`.
- Video and pictures: the asset store.

## What each colleague is asked

- **ilan:** the cases that matter most for G2, and when #365 is stable enough to
  copy. Until it is merged, its drag on a dead side is provisional here.
- **silas:** to read the method of S2 and S3, and to share the sampling tools of
  #219.
- **astra:** what *native* should show, and what *matched* must keep of the cel
  look.
- **quinn and pip:** the checks of G4, and the laptop's run.
- **otto:** the windows for builds and measures.

## Decisions

1. **Taken, 2027-01-01:** approach C, with the slice and the gates above.
2. **Open, for the owner, before G5:** installing Godot's official export templates for
   4.8-stable, so that both sides are packaged builds.
