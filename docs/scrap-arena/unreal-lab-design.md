# Scrap Arena: the Unreal comparative laboratory

Issue #370, 2027-01-01, by dante. **Approved by the owner**, 2027-01-01, in the
producer's chat, as otto reported it on #370: asked about approach C, a first
playable version and the gates, "si". Nothing is built yet. What is installed, and where each fact was read:
[inventory](../../projects/scrap-arena/evidence/unreal-lab/inventory.md).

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

- Chaos Modular Vehicle is experimental, covers wheels, and has no tracks or legs;
- Chaos Destruction breaks by strain thresholds, not by cubes with health, so
  letting it decide the damage would change the game.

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
strain for damage, Modular Vehicle for driving. The fastest to look spectacular.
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
                          |
                     ScrapLabModular  (the only part that needs the
                                       experimental plugin; removable)
```

| Module | Holds | Depends on |
|---|---|---|
| `ScrapRules` | every rule, as data in and events out | Core |
| `ScrapLab` | the playable slice and the scenarios | `ScrapRules`, Chaos, cluster union |
| `ScrapLabModular` | wheels through Chaos Modular Vehicle | `ScrapLab`, the plugin |
| `ScrapLabEditor` | rebuilds the content from recipes | editor only |
| `ScrapLabTests` | the rules against the Godot results | `ScrapRules` |

Rules of construction:

- **One way.** Chaos reports a contact (who, where, how fast). `ScrapRules`
  decides the damage. Strain from collisions and breaking by physics are off.
- **One change of a machine's make-up for each frame.** Detachments wait in a
  queue, because adding and removing on the same frame is a known fault of the
  plugin.
- **Data comes from Godot, unchanged.** A script run outside the game exports the
  module, robot and structure resources to JSON. Nobody types a number twice.
- **Content is rebuilt, not stored in Git.** The glTF models come from the asset
  store; a recipe imports them and builds the map. `.uasset` and `.umap` stay out
  of Git, and so do Epic's samples.

### How each thing works

| Thing | Parity | Physical |
|---|---|---|
| Hull | moved by the computed speed | one rigid body; mass, centre and inertia follow the cubes left |
| Wheels | the car formula of `car_handling.gd` | a ray, a spring and grip at each wheel, by the plugin if it passes G1, otherwise by our own forces |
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
| S1 | **Driving.** Vehicle and tank: speed up, turn, stop; whole, then with one wheel lost, then with one side dead | yes, parity | turn for each metre, distance to stop: same rules |
| S2 | **Shots.** 500 projectiles in flight, 12000 frames after 120 of warm-up, no enemies | yes | the cost of many small things |
| S3 | **Collapse.** The arena house cut at its supports until everything is at rest | yes | falling bodies, frame peaks, time to rest |
| S4 | **Dismantling.** The turret ring is destroyed; turret and cannon fall and are collected | yes | detaching, salvage |
| S5 | **Walking.** The strider on flat ground | yes, parity | movement only |
| S6 | **Physical driving.** S1 again with forces | Unreal only | what physics adds, and its cost |
| S7 | **Native collapse.** S3 as a geometry collection | Unreal only | the native way, with its own rules |
| S8 | **Losing a leg** | Unreal only | shown, not compared |

S3 uses the scene of `--bench-collapse`, which has figures on record. They were
taken on older builds, so Godot is measured again beside Unreal.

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
| **G1 Ground** | an empty C++ project packages in Development and Shipping; a cube hull on four plugin wheels drives straight and brakes; 50 removals of a wheel, one for each frame, with no assertion, no crash and no body thrown *(first value)* | dante |
| **G2 Same rules** | the same inputs give the same lost cubes, states, detached groups and fallen pieces as Godot, and decimal values within 0.1% *(first value)* | dante, ilan reads the cases |
| **G3 Sound physics** | no passing through walls at the game's top speed; nothing at rest trembles or is thrown; a fall ends within the game's 10 s | dante, pip |
| **G4 Playable** | wheels, tracks and legs driven for ten minutes with no crash; every goal of the slice reached by hand | pip, quinn |
| **G5 Measured** | S1 to S5 in both engines, three runs, raw files kept; the method read by silas before the runs | silas, quinn |
| **G6 Conclusion** | every claim has its file; what could not be compared is listed | owner |

**If the plugin fails G1,** physical driving uses our own forces and
`ScrapLabModular` is dropped. The slice does not depend on it.

**Frame time.** The project's gate stays p95 under 16.7 ms at 1600 x 900 on the
reference PC. The laptop is measured and reported and does not decide, as the
owner settled for #65. It gets only the packaged build, never the engine.

## Order of work

1. **G1**, a throwaway project: can we build, package and lose a wheel?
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
| The plugin breaks when parts are lost | high | no wheels through the plugin | G1 first; our own forces; the plugin in one removable module |
| The plugin's wheel limits do not fit light machines | medium | sliding or trembling | measured in G1; masses scaled, or our own forces |
| The comparison is unfair without anyone noticing | high | a wrong conclusion | parity driving, G2, the matched look, packaged builds on both sides |
| Physics at a fixed step is experimental in Unreal | medium | different results at different frame rates | S1 and S3 repeated at two frame rates in G3 |
| Legs take all the time | medium | no slice | last in the physical step; walking in parity is enough for G4 |
| Builds and cooks get in others' way | high | disturbed measures and sessions | windows from otto; nothing starts without one |
| The engine is shared with RefactorTactics | low | breaking that project | nothing changes inside the engine's folder or its settings |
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
- **otto:** the window for G1.

## Decisions

1. **Taken, 2027-01-01:** approach C, with the slice and the gates above.
2. **Open, for the owner, before G5:** installing Godot's official export templates for
   4.8-stable, so that both sides are packaged builds.
