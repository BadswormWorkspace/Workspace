# Scrap Arena: R03, R07 and M04 in the game, Implementation Plan

> **Status: written, not started** (issue #15). The art tasks (0 to 3) start
> once the bases fix round (issue #11) is merged. The game tasks (4 and 5)
> start once the art tasks they consume are merged; plan 1a's gate (#8) is
> already passed (A1).

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The player can choose R03 (key 3), R07 (key 4) and M04 (key 5) in
the district and fight with them, so the proving city is played with the
approved bases instead of stand-ins. R03 and R07 drive like the vehicle. M04
walks with its feet planted. Each base carries the starting weapon, the
vehicle's turret gun.

**Architecture:** the game already plays a base built from a Blender layout:
the vehicle's module types (`game/data/modules/vehicle_*.tres`) name a model
cut into `cell_x_y_z` pieces, and its design (`game/data/robots/vehicle.tres`)
places them. The new bases come in the same way. An exporter in the shared
art pipeline writes each base's module types and design from its layout and
a table of first values, so the art track produces the game data with no
game code (Tasks 1 to 3). The game then needs only what it lacks: a key and
a label for each base (Task 4), and legs that move (Task 5). Ports, skin and
weight in the handling stay out (see "Which stages this plan contains").

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics), Blender 5.3 driven by
Python scripts.

**Execution:** subagent-driven, as the owner chose for the plans before it.
Each task, or each run of tasks by one person, is a studio issue.

**Who does what** (the owner's decision, issue #15):
- **mira-artist**, Tasks 0 to 3, after the bases fix round (#11). These tasks
  change no GDScript. They write Python in `art/`, the bases' Blender files,
  and generated data in `game/data/`.
- **ilan-gameplay-programmer**, Tasks 4 and 5, the game side. Task 4 is the
  small hook-up. Task 5, M04's walking, is more than a hook-up; D2 says why it
  is its own task, as the owner chose.
- **The owner**, Task 6, and the look reviews at the end of Tasks 2 and 3.

**Spec:**
- `workspace/2026-12-25_scrap-arena/m2-machines-design.md` (approved
  2026-12-27): goal 5 and stages 3 to 5.
- `workspace/2026-12-25_scrap-arena/m2-occupancy-design.md` (approved
  2026-12-27): goals 5 and 6, on the base's own moving parts.
- `docs/scrap-arena/m2-bases-handoff.md`: "Carries for later plans" and
  "Rulings made during the plan" bind this plan. Each one is answered under
  "The handoff's carries and rulings".
- The layout contract, `docs/scrap-arena/m2-bases-layout.md`, is written by
  issue #11 and not yet merged. What this plan assumes of it is listed once,
  under "Assumptions", and Task 0 checks it.

## Which stages this plan contains

The machines design's stages, and what each is to this plan:

| Stage | In this plan | Why |
|---|---|---|
| 0, the debug hangar | already built | It exists on today's cells (`scripts/debug_hangar/`). This plan does not change it, and its design list stays the vehicle alone (D8). |
| 1, ports and skin on the vehicle | **no** | A base is playable without them. Its weapon goes on cells, as the vehicle's does (D3), and the base itself is locked. The bases' layouts already hold their ports and anchors, so leaving stage 1 for later redoes nothing: that was approach B's flaw, and it does not apply here (D1). |
| 2, weight in the handling | **no** | It changes `CarHandling` and the walker's handling for every machine, and nothing about a base needs it to drive. Each base's mass already sets its mobility, as the vehicle's does (D4). |
| 3, R03 | **yes**, without its ports and skin | Its model, cube damage zones and `CarHandling`: Tasks 1, 2 and 4. |
| 4, R07 | **yes**, without its ports and skin | The same, with its six wheels: Tasks 1, 2 and 4. |
| 5, M04, with walking | **yes**, without its ports and skin | Goal 5 asks that its feet plant without sliding, so walking is part of being playable: Tasks 3 and 5. |
| 6, the tank's attachment points | **no** | No base needs it. |
| 7, module batches | **no** | No base needs it. The starting weapon is the vehicle's turret gun, which exists (D3). |

When stage 1 is planned, it adds the bases' ports and anchors to the game.
Each base's turret then moves from its cells to its top port, which changes
only its design entries (D3).

## Coverage of the spec

| Statement | Task | Tests |
|---|---|---|
| R03, R07 and M04 are selectable by keys 3, 4 and 5 in the district, next to the vehicle (1) and the tank (2) | 4 | `_check_keys_3_to_5_choose_the_bases`, `_check_the_hint_names_every_design` |
| Each is built with cube damage zones as today | 1, 4 | `check_every_type_is_written`, `_check_each_base_builds_whole`, `_check_a_base_loses_cubes_where_it_is_hit` |
| In the cel look | 1, 4 | `check_every_type_is_written` (the type's model is the approved glb), the captures of Task 4 |
| R03 and R07 drive with `CarHandling` | 1, 4 | `check_the_wheels_carry_car_handling`, `_check_the_wheeled_bases_drive_like_cars` |
| M04 walks: its feet plant without sliding at normal speed, on the ground and on ramps | 3, 5 | `check_the_planted_foot_does_not_slide`, `_check_a_planted_foot_stays_put`, `_check_it_walks_up_a_ramp` |
| M04 may turn on the spot | 5 | `_check_it_turns_on_the_spot_stepping` |
| The base's own movement keeps its full range (wheel spin, travel, steering, leg swing) | 3, 4, 5 | `_check_the_wheeled_bases_drive_like_cars`, `check_the_gait_stays_in_the_pivot_ranges`, `_check_the_legs_follow_the_gait` |
| Nothing enters the base's locomotion sweeps | 2, 3 | `check_the_turret_clears_the_base`, `check_the_gait_stays_in_keep_clear` |
| The base is locked | 1 | `check_base_parts_are_locked` |
| Selectable in the district only; the M1 arena's design list and `test_stage2c` do not change | 4 | `_check_the_m1_arena_is_unchanged`, the whole suite |
| Frame time: p95 under 16.7 ms at 1600 x 900 during a fight | 4, 5 | the fight benches of Task 4 Step 6 and Task 5 Step 6 |
| M1 keeps working | 4, 5 | the whole suite |
| The owner judges the bases in play | 6 | the owner's play test |

## Decisions this plan takes

The spec leaves these to the builder. The owner can overturn any of them at
the look reviews or the play test.

- **D1. The game does not read ports, anchors, occupancy or keep-clear
  volumes.** These belong to stage 1 (ports, anchors, occupancy) and stage 7
  (the keep-clear check in the game). This plan uses them only on the art
  side: occupancy and keep-clear volumes to check where the turret goes
  (Task 2), and keep-clear volumes to check the gait (Task 3). The layouts
  keep them for stage 1 unchanged.
- **D2. M04's walking is its own task, Task 5.** Goal 5 makes walking part of
  being playable, and no code moves legs today: the M1 robots with free
  handling glide. It is more than a small hook-up, so it is kept apart from
  Task 4. The gait is authored in Blender by the artist (Task 3), so the game
  only plays it back. The spec allows this choice ("procedural foot placement
  or authored clips"). **The owner's choice, 2026-12-29** (in chat with the
  producer): Task 5 stays its own task, with ilan, and M04 comes into the
  game walking, not gliding. M04 glides only between Task 4 and Task 5, on
  the branch, and the play test judges it walking. **Rejected:** letting M04
  come in with Task 4 gliding on still legs and walk later, because that
  breaks goal 5 until Task 5 runs, and the play test would judge a machine
  that slides.
- **D3. Each base carries the vehicle's turret and gun on cells.** The types
  are `vehicle_turret` and `vehicle_gun`, unchanged. The turret goes on the
  cells above the base's highest top port:
  - R03's helm `top`;
  - R07's cab `roof`;
  - M04's torso `top`.

  The turret's square footprint is centred on the robot's centre line,
  x = 0 in robot space, where the centre-line ports' `p` lies. A layout gives
  `p` in the type's module space instead: in metres from the corner of the
  type's cube (0, 0, 0), as the anchors show (`face_0_1_4_-x` of
  `r03_chassis` has `p` x = 0 on its cell's -x face). So at `5bce0ba` the
  three top ports read x = 1 m in their layouts:
  - `r03_helm` `top`, `p` (1, 1.38, 1.11);
  - `r07_cab` `roof`, `p` (1, 1.55, 0.75);
  - `m04_torso` `top`, `p` (1, 1.85, 0.75).

  Each type's `origin`, its design cell, has x = -2, which is -1 m. Adding it
  gives robot space, where each of these ports is at x = 1 - 1 = 0. That is
  the frame of the handoff's ruling 8. Its "quarter cell to the side" is the
  port's cell, x = 2, whose face centre is at 1.25 m in module space, against
  `p`'s 1 m. The vehicle's turret, four cells wide and placed at x = -2, is
  centred on x = 0 the same way, so it keeps that cell (Task 2's sweep
  checks it there). The gun sits on the turret as on the vehicle, one cell
  up and offset by (1, 1, -3) from the turret's cell, mounted on it. If the
  turret's full turn meets the base (Task 2's sweep), or its footprint
  overhangs the roof so that it would float, the artist tries the next
  highest top port. If no top port works, the gun goes alone on the hull,
  fixed, with its 120° arc. That change goes to the owner at the look review.
  Turret and gun are add-ons, not base parts.
- **D4. First values, by the vehicle's roles.** The spec leaves balance to
  the builder. Each base type takes the values of the vehicle type with the
  same role, all from `game/data/modules/`:

  | Role | Base types | From | `cube_health` | `cube_mass` |
  |---|---|---|---|---|
  | Chassis | `r03_chassis`, `r03_engine`, `r07_chassis`, `r07_bed` | `vehicle_chassis` | 6.25 | 1.125 |
  | Cabin | `r03_helm`, `r07_cab`, `m04_torso` | `vehicle_cabin` | 7.5 | 1.25 |
  | Wheel | `r03_wheel_front`, `r03_wheel_rear`, `r07_wheel` | `wheel` | 30 | 0.875 |
  | Leg | `m04_thigh_*`, `m04_shin_*`, `m04_foot_*` | `wheel`, the locomotion role | 30 | 0.875 |

  Speeds, against the vehicle's 14 m/s and 7 m/s² (`wheel.tres`):
  - R03, "light and fast": top speed 17, acceleration 9;
  - R07, the flatbed: top speed 11, acceleration 5;
  - M04, the walker: top speed 6, acceleration 20.

  Thrust is set so that each base starts at full mobility with its turret and
  gun, as the vehicle does: its locomotion types' thrust totals its built
  mass. The exporter computes it (Task 1). Every other field keeps the
  vehicle's value (`grime` 0.55, the states' thresholds). These values are
  judged at the play test (Task 6).
- **D5. Each wheel's radius is measured from its model.** `wheel_radius` is
  the distance from the axle to the lowest point of the tyre's mesh. The axle
  runs along x through the middle of the wheel's cubes, as `ModuleType`
  defines it. The tyres stand 0.05 m off the floor as modelled, so the
  measured radius is 0.05 m less than the cubes' half-height. WheelMotion's
  ground offset then lowers each tyre onto the ground (`radius - depth`,
  `wheel_motion.gd`). The handoff's radii are R03's 0.45 m front and 0.70 m
  rear; Task 2 measures R07's. `section_axes` is (0, 1, 1), as on the
  vehicle's wheel.
- **D6. M04's locomotion is its feet.** The feet are locomotion with free
  handling and carry the thrust. The thighs and shins are structure. A leg
  cut at the thigh loses its shin and foot by today's rule, since they are no
  longer linked to the core, and M04 slows down with the lost thrust.
- **D7. The gait is played from distance.** Each cycle covers a stride
  length set in the gait file. The phase advances by the distance the robot
  covers along its heading, or by its turn times half its track width when
  it turns on the spot. Planted feet therefore move with the ground at any
  speed. At rest the legs ease back to their rest pose. On a slope the
  planted foot pitches to the ground within its pivot's range (±25°), and the
  leg is lowered or raised by the ground offset under the foot, within
  `WheelMotion.TRAVEL`. Only the leg meshes move; their colliders stay as
  built, as with the wheels (`ModuleView.motion`).
- **D8. The debug hangar stays as it is.** Its design list is the vehicle
  alone (`debug_hangar_level.gd`). Offering the bases there needs their ports
  (stage 1).

## The handoff's carries and rulings

| Carry or ruling (`m2-bases-handoff.md`) | What this plan does |
|---|---|
| Skirts must hang outboard of R07's steering reach | Nothing here: no skin (stage 1). It stays a carry for stage 1. |
| Skin: anchor bands, whole-face footprints, R03's 24° roof, edge anchors beside dropped faces, R03's six chassis anchors | Nothing here: no skin (stage 1). They stay carries for stage 1. |
| Ports: centre-line ports keep `p` on x = 0, a quarter cell to the side of their cell's face centre | D3 centres the turret on x = 0 in robot space, where `p` is. The layouts give `p` in module space, where the three top ports read x = 1 m; their types' origin, x = -1 m, brings each to x = 0 (D3, L6). The game reads no port (D1). |
| Keep-clear: the front ball joints sit inside the carrier's keep-clear, so the game-side check needs a linkage exception | The game gets no keep-clear check here (D1). Task 2's turret sweep tests the turret against the bases' keep-clear volumes and never one wheel part against another, so the exception does not arise. It stays a carry for stages 1 and 7. |
| Wheels: tyres stand 0.05 m off the floor; R03's radii are 0.45 m and 0.70 m; R03 measures 4.76 × 2.60 m | D5, `_check_each_tyre_touches_the_ground`. The size is checked by the turret sweep and by Task 4's spawn check. |
| Steering: R07 steers only its front axle, and the game steers the wheels ahead of the centre of mass | `_check_r07_steers_only_its_front_axle`. With D4's masses, a uniform estimate puts the centre of mass well ahead of the middle axle; the test measures it with the real masses. If it fails, Task 2 changes a mass, as the carry says. |
| Occupancy: cavities are not seen, M04's tub encloses the core, R03's wing band must be re-cut on any `WING_*` change | The game reads no occupancy (D1), and this plan changes no model. If a fix does change a model, its build, `verify <base>` and the face check run again (Global Constraints). |
| The owner's limits on R03 (window above the rear tyres, large rear guards, no hub spikes) | Accepted with the approval. They are not reopened. |
| Ruling 8 (centre-line ports) | As the ports row above. |
| Ruling 9 (front axle only) | As the steering row above. |
| Ruling 19 (R03's type ids) | This plan uses them as they are. |
| Ruling 23 (ball joints inside the carrier's keep-clear) | As the keep-clear row above. |

## Assumptions

### On plan 1a's gate (#8)

- **A1. The gate is passed.** Plan 1a is merged (PR #16, `5bce0ba`), with its
  scale gate met: p95 under 16.7 ms at 1600 x 900 and load under 20 s
  (`projects/scrap-arena/evidence/cubes-stage-1.md`, "Scale bench"). So the
  owner's condition for ilan ("after 1a's gate") holds when Task 4 starts.
- **A2. The fight benches of plan 1a are the baseline.** Fight p95 5.461 and
  5.626 ms, driven fight 6.142 and 6.463 ms, both with the vehicle (the same
  evidence, "The M2 benches"). Task 4 and Task 5 run the same benches with
  each base and compare against these.
- **A3. Plan 1b may run at the same time.** Its tasks also change
  `scripts/levels/district_level.gd`, `scripts/player_robot.gd` and
  `scripts/robots/robot_body.gd` (`cube-structures-plan-1b.md`, Tasks 1, 3
  and 4). Task 4 and Task 5 merge `concept/scrap-arena` into their branch
  before their pull request and run the whole suite after the merge.

### On #11's layout contract

What this plan reads in each `art/<base>/<base>_layout.json`, as the layouts
stand at `5bce0ba`. Task 0 checks each point against
`docs/scrap-arena/m2-bases-layout.md` once #11 is merged.

- **L1. The keys:** `name`, `cell_size` (0.5), `types` and `design`. Each
  type has `model`, `cubes`, `origin`, `ports`, `anchors`, `keep_clear`,
  `occupancy`, and on M04's legs `pivot`. The fix round changes no layout,
  except that M04's pivots may gain `"parent"` (#11's acceptance).
- **L2. Cubes and the design read as the game's.** A type's `cubes` are in
  module space, where the module faces -Z, and the cube at (0, 0, 0) is where
  the design places it. Each design entry's `type`, `cell` and `facing` mean
  what `RobotDesign.add_module(type_id, cell, facing)` means. The bases face
  (0, 0, -1) or (0, 0, 1) only.
- **L3. The models are the game's.** `model` is a `res://` path to
  `game/data/models/<base>/<type>.glb`, with one mesh per cube named
  `cell_x_y_z` and centred on it, as `ModuleType.model` requires. The fix
  round leaves the glbs byte-identical (#11's acceptance).
- **L4. `core` is the game's own type** (`game/data/modules/core.tres`). It
  is placed by the design and is not in `types`.
- **L5. Pivots.** `pivot.p` is in module space, `axis` is the turning axis,
  `min_deg` and `max_deg` are the range, and 0° is the rest pose. M04's chain
  is thigh, then shin, then foot. If #11 adds `"parent"`, Tasks 3 and 5 read
  the chain from it. If not, they take it from `PARENT` in `build_m04.py`.
- **L6. Ports:** `id`, `cell`, `p`, `n` and `u`. Here only the top ports'
  `cell` and `n`, and `p`'s x, are used (D3). `p` is in the type's module
  space, in metres from the corner of its cube (0, 0, 0). The handoff's
  "keep `p` on x = 0" holds only in robot space, once the type's origin is
  added. The values are in D3.
- **L7. Occupancy** is given as hull corners (`points`), in module space.
  Only Task 2's turret sweep uses it.
- **L8. Keep-clear volumes** are in the type's rest frame. R03's front
  steering volumes sit on the wheel type itself. Task 2 uses them as
  obstacles for the turret. Task 3 uses M04's torso boxes as the space the
  legs swing in. If #11 adds a foot box (rider M6), Task 3 uses it too. If
  not, the foot is checked against the floor and the other leg only (Task 3).

If the contract says otherwise on any point, Task 0 changes this plan
before any other task runs.

## Not in this plan

- Ports, anchors, skin and the automatic supports (stage 1).
- Weight felt in the handling (stage 2).
- The tank's attachment points (stage 6) and the module batches (stage 7).
- The game-side keep-clear check and its linkage exception (stages 1 and 7).
- Enemies on the new bases (a non-goal of the machines design).
- The bases in the debug hangar (D8) and in the M1 arena.
- Audio, gamepad controls and the final interface.

## Global Constraints

- **Engine and tools.** Godot 4.8, GDScript, Jolt; Blender 5.3 driven by
  Python scripts. Editable sources (`.py`, `.blend`) sit next to their
  exported models. Nothing paid or generated.
- **The models do not change.** R03, R07 and M04 are approved as built. Tasks
  1 to 3 add data and checks; the only `.blend` change is M04's gait action
  (Task 3). After every art task,
  `git diff --stat <task start> -- projects/scrap-arena/game/data/models/r03 projects/scrap-arena/game/data/models/r07 projects/scrap-arena/game/data/models/m04`
  shows only the new `m04_gait.json`. If a fix needs a model change, it goes
  back to the owner first, and then its build, `verify <base>` and the face check run
  again.
- **The art tasks change no GDScript.** Their files are under `art/`,
  `game/data/modules/`, `game/data/robots/` and `game/data/models/m04/`.
- **Robots stay character bodies** (`RobotBody` extends `CharacterBody3D`),
  and handling stays computed.
- **Frame time:** p95 under 16.7 ms at 1600 x 900 on the development machine
  during a fight with each base.
- **Earlier work keeps working.** Every M1, M2 and cube structures test and
  bench keeps passing; `test_stage2c` does not change.
- **Repository content in English.** No volatile totals in prose.
- **Branch.** Each task, or each run of tasks by one person, is a studio
  issue. Its branch is `<issue-number>-<slug>` from `concept/scrap-arena`,
  with `git config branch.<branch>.parent concept/scrap-arena`, in the
  implementer's own worktree (`studio/README.md`). The pull request goes to
  `concept/scrap-arena`; quinn-qa reviews; the owner merges.
- **Commits.** Only these paths, with
  `git add -- projects/scrap-arena docs/scrap-arena workspace/2026-12-25_scrap-arena`
  and then `git commit -- projects/scrap-arena docs/scrap-arena workspace/2026-12-25_scrap-arena`.
  A plain `git commit` is never used. `workspace/workspace.json` is never
  committed. Every new script's `.uid` file, made by the import, is committed
  with the script.
- **Paths** in the Files sections that start with `game/` or `art/` are
  relative to `projects/scrap-arena/`; paths that start with `docs/` are
  relative to the repository root.
- **Commands** run from `projects/scrap-arena/game/`. `godot` stands for
  `<godot-4.8-console-exe>`, the Godot 4.8 console executable on the machine,
  and `blender` for `<blender-5.3-exe>`, the Blender 5.3 executable.
  - A Blender check runs as
    `blender -b --factory-startup --python-exit-code 1 -P ../art/<path>.py`.
    It prints `<name>: PASS` as its last line and exits 1 on any failure.
  - **`verify <base>`** stands for
    `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/<base>/<base>_layout.json ../art/<base>/<base>.blend`
    (`m2-bases-handoff.md`, "Checks"). It passes when its last line is
    `verify <base>: PASS`. Until #11's fix I1 is merged, judge it by that
    line, not by its exit status.
  - A Godot test runs as `godot --headless --path . -s res://tests/<test>.gd`
    and exits 0 only when every check passes.
  - **The whole suite** (Git Bash):
    `for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > /dev/null || echo "FAIL $t"; done`.
    It prints nothing when all pass. `tests/test_stage6.gd` is a known flake
    on the development machine (`cube-structures-1a-handoff.md`, "Checks"):
    count the suite green when that is its only FAIL, and say so in the
    evidence.
  - **The import:** `godot --headless --path . --editor --quit`, with a clean
    log. Before a Blender build or a Godot import, check that no Godot bench,
    editor or import is running; never kill Godot or Blender by image name.
- **Tests follow the repository's patterns.** A Godot test follows
  `tests/test_m2_stage7_support.gd`: `extends SceneTree`, a deferred `_run`,
  `_expect(ok, message)` printing `PASS`/`FAIL` lines, a final
  `print("bases in game stage <n>: PASS")`, and `quit(0 or 1)`. A Blender
  check follows `art/shared/tests/test_base_pipeline.py`: each `check_*`
  prints its line, the traceback is printed and the exit is 1 on an error,
  and each check has a fixture variant that makes it fail.
- **Every task closes the same way:**
  - an evidence file `projects/scrap-arena/evidence/bases-in-game-<n>.md` on
    the pattern of `evidence/m2-stage-4.md`: date, machine, engine, source
    revision, commands, raw results, and captures. Game captures are native
    and made with the `gameplay-visual-review` skill; Blender captures are cel
    renders made with `art/shared/cel_preview.py`. They are saved as
    `workspace/2026-12-25_scrap-arena/captures/bases-in-game-<n>-*.png`;
  - a **Result** line under the task in this plan;
  - a commit.

## Review Focus

These conditions are implied by the spec, but no test of a single rule
would catch them. Each has its test in the task named.

1. **The generated data is the layout's.** Every type, cube, cell and facing
   written to `.tres` is the layout's, and running the exporter again writes
   the same bytes, so a hand edit to a generated file cannot pass unnoticed.
   Test in Task 1.
2. **The bases stay locked.** Every base type is a base part, as the
   vehicle's are, so whatever locks the vehicle's base
   (`DesignRules.check_remove` with `lock_base`) locks theirs, while the
   turret and gun stay add-ons, as on the vehicle. Test in Tasks 1 and 4.
3. **A wheel's spin turns about its real axle.** If the axle through the
   middle of a wheel's cubes is not the model's hub, the tyre wobbles as it
   rolls. Test in Task 2, against the tyre's mesh.
4. **A restart, or a design key in the middle of a step,** leaves no leg
   posed and no gait phase from the robot before. Test in Task 5.
5. **A leg that loses a segment.** The rest of the leg keeps following the
   gait, and a segment that falls off stops moving with it. Test in Task 5.
6. **The keys of the M1 arena.** Keys 3 and 4 still choose the M1 arena's
   designs there, and key 5 does nothing in the M1 arena. Test in Task 4.

---

### Task 0: Reconcile with the layout contract (mira-artist)

Issue #11 writes `docs/scrap-arena/m2-bases-layout.md` in the bases fix round.
Before any other task, this plan is checked against it, so no task reads a
layout the wrong way.

**Files:**
- Modify: `docs/scrap-arena/bases-into-game-plan.md` (this plan)

- [ ] **Step 1:** Read the merged layout contract and #11's pull request. For
  each of L1 to L8, write under it "holds", with the contract's section, or
  what the contract says instead. For L6, check which frame the contract
  gives `p` in. The handoff's ruling 8 says centre-line ports keep `p` on
  x = 0, yet at `5bce0ba` the three top ports read x = 1 m in their layouts
  (`r03_helm` `top` (1, 1.38, 1.11), `r07_cab` `roof` (1, 1.55, 0.75),
  `m04_torso` `top` (1, 1.85, 0.75)). This plan reads them in module space,
  where they are at x = 0 once the origin, x = -1 m, is added (D3). If the
  contract gives `p` in another frame, D3's turret cell and Task 2's sweep
  follow it.
- [ ] **Step 2:** Where a point does not hold, change the tasks that read it,
  as long as no test of the coverage table loses what it checks. If a
  coverage test can no longer be written as it stands, stop and ask the game
  designer in the issue.
- [ ] **Step 3:** Note whether #11 added `"parent"` to M04's pivots (L5) and
  a foot keep-clear box (L8), and which chain and boxes Tasks 3 and 5 use.
- [ ] **Step 4:** Commit `Reconcile the Scrap Arena bases-into-game plan with the layout contract`.
  This task has no evidence file. Its Result line names the L points that
  changed.

---

### Task 1: The game data exporter (mira-artist)

A script in the shared pipeline writes each base's module types and design,
as `.tres`, from its layout and a table of first values. The art track then
delivers game data without writing game code, and a re-run proves the files
are the layout's.

**Files:**
- Create: `art/shared/export_game_data.py`
- Create: `art/shared/base_stats.json` (D4's values, by type)
- Create: `art/shared/tests/test_export_game_data.py`
- Create: `art/shared/tests/fixtures/export/` (a two-type layout and its
  expected `.tres`)

**Interfaces:**
- Consumes: L1 to L4; `game/data/modules/vehicle_chassis.tres`,
  `vehicle_cabin.tres` and `wheel.tres` as the format to follow.
- Produces:
  - `export_game_data.py <layout.json> <stats.json> <game dir>`, which writes
    `game/data/modules/<type>.tres` for each of the layout's types and
    `game/data/robots/<name>.tres` for its design. It overwrites only files
    that carry its header comment, and refuses any other file of the same
    name.
  - Each module type gets: `id`, `display_name`, `kind`, `cubes`,
    `cube_health`, `cube_mass`, `model`, `base_part = true`, `grime`; a wheel
    also gets `thrust`, `handling = CAR`, `top_speed`, `acceleration`,
    `wheel_radius` and `section_axes = (0, 1, 1)`; a foot gets `thrust`,
    `handling = FREE`, `top_speed` and `acceleration`.
  - The design gets the layout's entries in order, then the turret and gun
    entries given in the stats table (D3), the gun with its `mount`.
  - Any other key in a type's stats entry is written as that field, as it
    is, so a later task adds a field through the table alone (Task 5's
    `gait`).
  - The thrust of each locomotion type is the design's built mass, turret
    and gun included, divided among its locomotion modules and rounded up to
    the next whole number (D4).
  - `base_stats.json` holds, for each type: role, `display_name`, and any
    value that differs from its role's (D4); for each base: its turret cell
    and the measured wheel radii (Tasks 2 and 3 fill these in).

**Tests** (`blender -b --factory-startup --python-exit-code 1 -P ../art/shared/tests/test_export_game_data.py`,
last line `export game data: PASS`):

```python
# The fixture layout's types are all written, each with the layout's cubes
# and model and its role's values. The design names each type at its cell
# and facing, with the core.
def check_every_type_is_written(): ...

# A cell or facing changed in the fixture layout changes the written design.
# The fixture written by hand with one cube moved does not equal the export.
def check_facing_and_cells_match_the_layout(): ...

# Two runs write the same bytes. A generated file edited by hand is reported
# as different by --check, which re-exports to a scratch folder and compares.
def check_a_rerun_writes_the_same_bytes(): ...

# A file of the same name without the exporter's header is not overwritten;
# the run fails and names the file.
def check_a_foreign_file_is_refused(): ...

# Every base type is base_part = true; the turret and gun entries name the
# existing vehicle_turret and vehicle_gun and add no type.
def check_base_parts_are_locked(): ...

# A wheel type carries handling CAR, its measured radius and section axes
# (0, 1, 1); a stats table without a wheel's radius fails the run.
def check_the_wheels_carry_car_handling(): ...

# A key the exporter does not know, in a type's stats entry, is written as
# that field with its value.
def check_extra_fields_pass_through(): ...

# The locomotion types' thrust totals at least the design's built mass, and
# less than that mass plus one per locomotion module.
def check_thrust_covers_the_built_mass(): ...
```

- [ ] **Step 1: Write the tests** with the fixture.
- [ ] **Step 2: Run them to verify they fail.** Expected: an import error on
  `export_game_data`.
- [ ] **Step 3: Implement** the exporter and an empty-valued
  `base_stats.json` with D4's roles.
- [ ] **Step 4: Run the tests** (`export game data: PASS`), then the pipeline
  test (`base pipeline: PASS`).
- [ ] **Step 5: Evidence and commit.** `evidence/bases-in-game-1.md` with the
  raw output; commit "Export Scrap Arena base layouts as game data (bases in
  game, task 1)".

---

### Task 2: R03 and R07 as game data (mira-artist)

The wheeled bases get their measured wheels, their turret placed where it
turns clear, and their exported data, then the owner looks at both with
their turret and gun.

**Files:**
- Create: `art/shared/turret_sweep.py`
- Create: `art/shared/wheel_measure.py`
- Create: `art/shared/tests/test_turret_and_wheels.py`
- Modify: `art/shared/base_stats.json` (R03's and R07's radii and turret
  cells)
- Create (generated): `game/data/modules/r03_*.tres`, `r07_*.tres`,
  `game/data/robots/r03.tres`, `r07.tres`

**Interfaces:**
- Consumes: Task 1; L6 to L8; the vehicle's turret and gun glbs
  (`game/data/models/vehicle/`).
- Produces:
  - `wheel_measure.py <layout> <type>`, which prints the wheel's axle (the
    middle of its cubes), the hub centre of its tyre mesh and the radius from
    the axle to the tyre's lowest vertex (D5);
  - `turret_sweep.py <layout> <turret cell>`, which places the turret and gun
    meshes at the cell as D3 says, turns them through a full turn in 5° steps,
    and reports every step where their mesh enters one of the base's
    occupancy hulls or keep-clear volumes. It also reports each turret cube
    with no base cube or turret cube below it.

**Tests** (`blender -b --factory-startup --python-exit-code 1 -P ../art/shared/tests/test_turret_and_wheels.py`,
last line `turret and wheels: PASS`):

```python
# R03's and R07's wheels: the hub centre of each tyre mesh lies within
# 0.01 m of the axle through the middle of its cubes (Review Focus 3), and
# the measured radius is 0.05 m under the cubes' half-height, within 0.01 m.
def check_each_wheel_turns_about_its_axle(): ...

# At each base's chosen turret cell, no step of the full turn enters the
# base's occupancy or keep-clear, and no turret cube floats. The fixture with
# a box in the sweep reports the step where the box is met.
def check_the_turret_clears_the_base(): ...
```

- [ ] **Step 1: Write the tests**, with the fixture box.
- [ ] **Step 2: Run them to verify they fail.** Expected: an import error on
  `wheel_measure`.
- [ ] **Step 3: Implement** both scripts. Measure the wheels and fill in the
  radii. Choose each turret cell as D3 says, starting from the top port named
  there, and fill it in.
- [ ] **Step 4: Run the tests**, then export both bases
  (`blender -b --factory-startup --python-exit-code 1 -P ../art/shared/export_game_data.py -- ../art/r03/r03_layout.json ../art/shared/base_stats.json .`,
  the same for r07), then `verify r03` and `verify r07` (both PASS), then the
  import (a clean log).
- [ ] **Step 5: Captures and the owner's look.** Cel renders of R03 and R07
  with the turret and gun: front three-quarter, side, and the turret turned
  90°: `bases-in-game-2-r03-*.png`, `bases-in-game-2-r07-*.png`. The owner
  says whether the turret sits right on each. A change of place goes back to
  Step 3.
- [ ] **Step 6: Evidence and commit.** `evidence/bases-in-game-2.md`: the
  measured axles and radii, the sweep's report for each chosen cell and for
  each cell tried before it, the owner's words; commit "Bring Scrap Arena's R03
  and R07 into the game data (bases in game, task 2)".

---

### Task 3: M04 as game data, and its gait (mira-artist)

M04 gets its turret, its exported data, and a walk cycle authored in Blender
and exported for the game to play back (D2, D7).

**Files:**
- Modify: `art/m04/m04.blend` (a `gait` action on the leg pivots, nothing
  else)
- Create: `art/m04/export_gait.py`
- Create: `art/m04/check_gait.py`
- Create: `art/shared/tests/fixtures/gait/` (a sliding variant)
- Modify: `art/shared/base_stats.json` (M04's turret cell)
- Create (generated): `game/data/modules/m04_*.tres`,
  `game/data/robots/m04.tres`, `game/data/models/m04/m04_gait.json`

**Interfaces:**
- Consumes: Tasks 1 and 2 (`turret_sweep.py`); L5 and L8.
- Produces `m04_gait.json`:
  - `stride`: metres covered by one cycle;
  - `keys`: a list of `{"t": 0..1, "<type>": degrees, ...}`, one entry for
    each of the six leg types at each key, linearly interpolated;
  - `stance`: for each foot type, the `[t_start, t_end]` of its planted part
    of the cycle;
  - `rest`: the angles at rest, all 0;
  - `chain`: each leg type's parent (L5).

**Tests** (`blender -b --factory-startup --python-exit-code 1 -P ../art/m04/check_gait.py`,
last line `gait m04: PASS`):

```python
# Over each foot's stance, moving the body forward by stride x the elapsed
# share of the cycle, the foot sole's lowest point moves less than 0.02 m
# in the world. The fixture with a shortened stride fails.
def check_the_planted_foot_does_not_slide(): ...

# Every key's angle lies within its pivot's min_deg and max_deg.
def check_the_gait_stays_in_the_pivot_ranges(): ...

# Through the cycle, in 2 % steps, no leg mesh enters the torso's occupancy
# or the other leg's, the thigh and shin stay inside the torso's keep-clear
# boxes (and the foot inside its box if #11 added one, L8), and no foot goes
# below the floor by more than 0.01 m.
def check_the_gait_stays_in_keep_clear(): ...

# The turret at M04's chosen cell clears its full turn (Task 2's check).
def check_the_turret_clears_m04(): ...
```

- [ ] **Step 1: Write the checks**, with the sliding fixture.
- [ ] **Step 2: Run them to verify they fail.** Expected: no `gait` action.
- [ ] **Step 3: Author the gait** in `m04.blend`: one cycle, the two legs half
  a cycle apart, each foot flat on the ground through its stance. Export it.
  Choose the turret cell as D3 says.
- [ ] **Step 4: Run the checks**, then export M04's data, `verify m04` (PASS),
  and the import (a clean log).
- [ ] **Step 5: Captures and the owner's look.** Cel renders of M04 with the
  turret and gun, and of the gait at t = 0, 0.25, 0.5 and 0.75 from the side:
  `bases-in-game-3-m04-*.png`. The owner says whether the turret sits right
  and whether the step reads as a walk.
- [ ] **Step 6: Evidence and commit.** `evidence/bases-in-game-3.md`: the
  stride, the largest slide measured over each stance, the sweep's report,
  the owner's words; commit "Bring Scrap Arena's M04 and its gait into the
  game data (bases in game, task 3)".

---

### Task 4: The hook-up: keys 3 to 5 in the district (ilan-gameplay-programmer)

The small game change: the district offers the bases, a fifth design key
exists, and the dev options can start a run with any of the level's designs.
R03 and R07 then play with no other code; M04 plays gliding until Task 5.

**Files:**
- Modify: `game/scripts/levels/district_level.gd` (`PLAYER_DESIGNS`,
  `DESIGN_LABELS`)
- Modify: `game/scripts/input_actions.gd` (`CHOOSE_DESIGN` gains a fifth
  action, on key 5)
- Modify: `game/scripts/dev_run_options.gd` (`--design` is clamped to the
  running level's list, not the M1 arena's; its help text)
- Test: `game/tests/test_bases_in_game.gd`

**Interfaces:**
- Consumes: Tasks 1 and 2 (and 3 for M04's data), A1 to A3.
- Produces: `DistrictLevel.PLAYER_DESIGNS` with
  `res://data/robots/r03.tres`, `r07.tres` and `m04.tres` after the vehicle
  and the tank, labelled "r03", "r07" and "m04";
  `InputActions.CHOOSE_DESIGN[4]` on `KEY_5`.

**Tests** (`godot --headless --path . -s res://tests/test_bases_in_game.gd`,
last line `bases in game stage 4: PASS`):

```gdscript
# In the district, keys 3, 4 and 5 restart the run with R03, R07 and M04;
# keys 1 and 2 still choose the vehicle and the tank.
func _check_keys_3_to_5_choose_the_bases() -> void

# The hint on the screen lists every design of the district with its key.
func _check_the_hint_names_every_design() -> void

# Each base builds with every module of its design, a core, its turret and
# gun, mobility 1 at rest and no module that is not a base part except the
# turret and gun (Review Focus 2).
func _check_each_base_builds_whole() -> void

# A shot at a base's chassis loses that chassis's cubes, not another
# module's, and the module goes damaged and destroyed by its thresholds.
func _check_a_base_loses_cubes_where_it_is_hit() -> void

# R03 and R07, given full throttle for 3 s on the bare floor, reach at least
# 80 % of their top speed, turn while moving and not at a standstill.
func _check_the_wheeled_bases_drive_like_cars() -> void

# Exactly R07's front wheels steer: WheelMotion's steering wheels are the
# two at the front axle.
func _check_r07_steers_only_its_front_axle() -> void

# At rest on the bare floor, each tyre's lowest mesh point is within 0.02 m
# of the floor, for R03's and R07's wheels.
func _check_each_tyre_touches_the_ground() -> void

# Each base's gun fires at the crosshair, and its turret turns through its
# full range without its mesh passing through the base (the turret's colliders
# never overlap the base's while it turns).
func _check_each_gun_fires_and_turns() -> void

# Each base spawns at the district's player spawn with room around it.
func _check_each_base_has_room_at_the_spawn() -> void

# The M1 arena keeps its designs and keys; key 5 does nothing there
# (Review Focus 6).
func _check_the_m1_arena_is_unchanged() -> void
```

- [ ] **Step 1: Write the tests.**
- [ ] **Step 2: Run them to verify they fail.** Expected: FAIL on key 3.
- [ ] **Step 3: Implement** the changes above. `Arena.choose_design`
  already ignores a key past the level's list, so the M1 arena needs no change.
- [ ] **Step 4: Run the test**, then merge `concept/scrap-arena` into the
  branch (A3), then the whole suite.
- [ ] **Step 5: The gameplay-speed check.** The implementer plays the district
  windowed at 1600 x 900 with each base, at normal speed, for one wave each:
  drives R03 and R07 at full speed through the yard, rams a barrier and a
  wall, fires at an enemy, and walks M04 (gliding) round the yard. Native
  captures with the `gameplay-visual-review` skill:
  `bases-in-game-4-<base>-*.png`, in motion and in a fight.
- [ ] **Step 6: The fight benches**, three runs each, against A2's baseline:
  - `godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --bench-drive --design=3`, the
    same with `--design=4`;
  - `godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies --design=5`.

  Each p95 under 16.7 ms. A run over it stops the task; the evidence names
  its slowest frames.
- [ ] **Step 7: Evidence and commit.** `evidence/bases-in-game-4.md`, with
  the benches beside A2's numbers; commit "Let the Scrap Arena player choose
  R03, R07 and M04 in the district (bases in game, task 4)".

---

### Task 5: M04 walks (ilan-gameplay-programmer)

M04's legs play the gait from the distance walked, so its feet stay planted,
on flat ground and on ramps, and it steps when it turns on the spot (D2, D7).

**Files:**
- Create: `game/scripts/robots/leg_motion.gd`
- Modify: `game/scripts/robots/module_type.gd` (`@export var gait := ""`,
  the path of a gait file on a locomotion type, read by `LegMotion`)
- Modify: `art/shared/base_stats.json` (`gait` on the feet), and the
  generated `game/data/modules/m04_foot_*.tres` by re-running the exporter,
  which writes the field as it is (Task 1)
- Modify: `game/scripts/player_robot.gd` (`_drive_free` steps `LegMotion`, as
  `_drive_car` steps `WheelMotion`)
- Modify: `game/scripts/robots/robot_body.gd` (a `LegMotion` per robot with
  a gait; cleared on restart)
- Test: `game/tests/test_bases_walk.gd`

**Interfaces:**
- Consumes: Task 3's `m04_gait.json`; `ModuleView.motion`; `WheelMotion`'s
  `_ground_offset` and `TRAVEL`.
- Produces, in `leg_motion.gd`:
  - `class_name LegMotion extends RefCounted`
  - `static func load_gait(path: String) -> Dictionary`
  - `func update(robot: RobotBody, forward_distance: float, turn: float, delta: float) -> void`:
    advances the phase by D7's rule, sets each leg module's
    `ModuleView.motion` from the chain of pivot turns, pitches and lifts the
    planted foot to the ground within its range and `TRAVEL`, and eases to
    rest when the robot stops.
  - `var phase: float` (0 to 1)

**Tests** (`godot --headless --path . -s res://tests/test_bases_walk.gd`,
last line `bases in game stage 5: PASS`):

```gdscript
# Walking M04 at a constant speed on the bare floor, each leg module's mesh
# matches the gait's angles at the phase reached, within 0.5°.
func _check_the_legs_follow_the_gait() -> void

# At a third, two thirds and all of its top speed, each foot's mesh moves
# less than 0.03 m in the world through each of its stances.
func _check_a_planted_foot_stays_put() -> void

# On a 15° ramp in the bare world, walking up and down it, each planted foot
# stays within 0.03 m of the ground and within 0.03 m of where it planted.
func _check_it_walks_up_a_ramp() -> void

# Turning on the spot, the phase advances and the feet step; standing still,
# the legs come back to rest within 0.5 s.
func _check_it_turns_on_the_spot_stepping() -> void

# R mid-step, and a design key mid-step, leave the next robot's legs at rest
# with phase 0 (Review Focus 4).
func _check_a_restart_leaves_no_step() -> void

# A shin destroyed mid-walk: the foot below it falls off as today, the thigh
# keeps following the gait, and the other leg is unaffected (Review Focus 5).
func _check_a_leg_that_loses_a_segment() -> void

# The vehicle, the tank and the M1 robots get no LegMotion.
func _check_only_a_gait_makes_legs_move() -> void
```

- [ ] **Step 1: Write the tests.**
- [ ] **Step 2: Run them to verify they fail.** Expected: a parse error on
  `LegMotion`.
- [ ] **Step 3: Implement** `LegMotion` and its hook-up. Set `gait` on the
  feet through the exporter, not by hand (Review Focus 1).
- [ ] **Step 4: Run the test**, then merge `concept/scrap-arena` into the
  branch (A3), then the whole suite.
- [ ] **Step 5: The gameplay-speed check.** The implementer plays M04 in the
  district windowed at 1600 x 900 for one wave: walks it across the yard at
  full speed and slowly, turns it on the spot, walks it up onto anything the
  district has to climb, and fights. Native captures with the
  `gameplay-visual-review` skill: `bases-in-game-5-m04-*.png`, a step from
  the side and a turn on the spot, with a short capture sequence of a full
  stride.
- [ ] **Step 6: The fight bench**, three runs:
  `godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies --design=5`,
  p95 under 16.7 ms, beside Task 4's M04 runs.
- [ ] **Step 7: Evidence and commit.** `evidence/bases-in-game-5.md`; commit
  "Let Scrap Arena's M04 walk with its feet planted (bases in game, task 5)".

---

### Task 6: The owner's play test

- [ ] **Step 1: Play.** The build is the commit of Task 5, with M04
  walking (D2). The owner plays a run in the
  district with each base, at gameplay speed. Ask, in the owner's words in
  the evidence:
  - does each base feel like what it is: R03 light and fast, R07 heavy with a
    lot of deck, M04 a walker;
  - are D4's speeds and healths right, against the vehicle;
  - does each turret sit right, and does its gun reach what it should (D3);
  - does M04's step read as a walk, with its feet planted (D7);
  - can the camera follow R07's length and M04's height in a fight.

  Record every number the owner changes and whether each of D1 to D8 stands.
- [ ] **Step 2:** Apply the changes the owner asks for that are numbers in
  `base_stats.json`, re-export, and run the whole suite. A change to a rule
  goes back to the game designer.
- [ ] **Step 3:** Record in `projects/scrap-arena/README.md`'s decision log
  (the owner's verdict, the numbers changed, the D decisions kept or
  overturned) and in `evidence/bases-in-game-6.md`. Mark stages 3 to 5 played
  in the status of `workspace/2026-12-25_scrap-arena/m2-machines-design.md`,
  without their ports and skin, which stay with stage 1.
- [ ] **Step 4:** Commit, push the issue branch and open the pull request to
  `concept/scrap-arena`.
