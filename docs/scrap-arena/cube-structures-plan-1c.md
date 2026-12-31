# Scrap Arena cube structures, plan 1c: distant stand-ins and the scale gate again

> **Status: done, the gate holds on a last set the owner allowed** (2026-12-31; written in issue #66, carried
> out in issue #65, branch `65-stand-ins`). Still to come: the owner's look at
> the switch pair (Task 5, Step 4). It is to be merged after plan 1b's Task 6
> and final fixes (pull requests #61 and #63), whose own scale gate failed as
> written: this plan replaces that gate.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The scale bench's city loads in under 20 s on every run, the first
one after a cold start included, and every phase keeps its p95 under 16.7 ms.
A building far from the player is a stand-in: drawn, with no pieces and no
physics. It becomes a real `Building` before anything that can damage it can
reach it. The switch cannot be seen.

**Why:** plan 1b's gate (Task 6, Step 6) failed on the load. In quinn-qa's
runs on PR #63 (head `7fad0e0`; the QA comment,
https://github.com/BadswormWorkspace/Workspace/pull/63#issuecomment-8203080020),
run 1 loaded in 22.11 s, with a build of 19.77 s against 13.11 and 13.19 s in
runs 2 and 3. Every p95 was under 16.7 ms, the highest 12.743 ms. It was
the second first run of a set over 20 s: one logged run of Task 6's round 0
loaded in 21.98 s. Step 6 sent it to the owner. The owner's answers, as the
producer quotes them in issue #66: "Ilan indaga il caricamento
(Recommended)", then "Sì, segnaposto lontani". That is the design's first
technique: `docs/scrap-arena/proving-city-design.md`, "When the city is too
heavy: stand-ins". Task 6's evidence puts about 6.2 s
of the build in the contacts read at build. A stand-in does not read them.

**Architecture:** a `StandIn` is the description of a building (the
placements `Building.build_from` takes) plus a node that draws every piece of
it as an undamaged piece of its type draws, with no `BuildingPiece`, no
collider and no support graph. A `StandInField` holds a level's stand-ins and
its real buildings. Every frame it watches the player's position (the
camera's in the bench). A stand-in whose box comes within the start radius
is queued, nearest first. A queued stand-in is built as a real `Building`,
hidden, a few pieces a frame within a time budget. When the building is
complete, it is shown and its stand-in is freed in the same frame. A real
building never goes back to a stand-in. How `building.gd` builds is not
changed, since the chains plan changes it next: Task 1 only added timers to
it, off unless the bench asks.

**Tech Stack:** Godot 4.8 (GDScript, Jolt Physics).

**Execution:** subagent-driven (`superpowers:subagent-driven-development`), as
plans 1a and 1b, unless the owner chooses otherwise.

**Spec:**
- `docs/scrap-arena/proving-city-design.md`, "When the city is too heavy:
  stand-ins": what a stand-in is, when it becomes real, it never undoes
  damage, and the next fallbacks.
- `docs/scrap-arena/destructible-world-design.md`, "Scale comes first": the
  stand-ins apply to cube buildings as to pieces, and the bench settles the
  city's architecture on one set of numbers.
- `docs/scrap-arena/cube-structures-plan-1b.md`, Task 6: the bench, its
  phases and the gate this plan runs again.

## Conventions

Numbers in this plan are of three kinds, and each says which it is:
- **data**: read from the game's data or a design, cited, and computed from
  that source at run time when the code can read it;
- **measured**: from an evidence file, cited;
- **first value**: the agent's call, set in this plan so the build can
  start, and changed by the measurement the task names. Each says how it
  changes.

## Decisions this plan takes

- **D1. Game code, used by the bench first.** `StandIn` and `StandInField`
  are game scripts in `scripts/structures/`, for any level. In this plan only
  `ScaleBench` uses them. The district does not, and its benches must not
  change. The proving city uses them when its plan is rewritten for cubes
  (the code order's sixth step, `projects/scrap-arena/direction.md`). That
  rewrite takes the radius and the switch from this plan.
- **D2. The real radius is computed from data.**
  `StandInField.real_radius()` returns the farthest a damaging thing can
  reach from the player. It is the sum of three terms:
  - **the longest shot**: the highest `projectile_speed` of every type in
    `ModuleCatalog.all_types()`, times the projectiles' lifetime. Today that
    is the heavy cannon's 90 m/s (`data/modules/heavy_cannon.tres`) for 3.0 s
    (`ProjectileSystem.lifetime`'s default), 270 m. The default becomes a
    constant, `ProjectileSystem.LIFETIME`, so the field can read it without
    a node;
  - **the farthest an enemy attacks from**: the highest `max_attack_range`
    of every `EnemyType` in `res://data/enemies/`, read as `ModuleCatalog`
    reads its folder (`.remap` included). Today that is 45 m for both
    enemies. An enemy's shot starts up to there from the player and flies
    toward and past them;
  - **blast and fire**: `BLAST_AND_FIRE_MARGIN := 10.5`, a first value,
    declared with its source in its comment: 8 + 2.5 m. It is the largest
    blast radius in the chains plan's first values (the storage tank's 8 m,
    `chains-plan.md`) plus the largest spread radius there (rubber's
    2.5 m). No blast or fire exists in the game yet. The chains plan on cubes
    replaces the constant with the largest radius in its reaction data.

  With today's data the sum is 325.5 m. The test computes the sum
  independently from the same files, so a change of range in the data
  changes the radius with no code change.
- **D3. Two radii.** A stand-in is queued when its box comes within
  `real_radius() + LEAD` of the player, in plan view. **No stand-in may have
  its box within `real_radius()` at any frame**, and the test checks this on
  every frame of the drive. `LEAD := 52.0` is a first value: one lot and one
  street of the bench (`LOT + STREET`). If a run breaks the rule, `LEAD`
  grows by 52 m and the runs are made again (in the gate, as D9c says); the
  evidence names each step.
  `LEAD` never shrinks below what a run needed.
- **D4. Drawn as the real building is, undamaged.** Each piece of a stand-in
  is a `MeshInstance3D`. It has the mesh that `PieceView` shares across an
  undamaged piece's type, the piece's transform, and the surface shader's
  instance uniforms an undamaged real piece has: `rest_x`, `rest_y`, `rest_z`
  and `rest_origin` from its rest frame, `crack = 0`. It has no collider, no
  physics body and no script on the piece. Not a `MultiMesh`: the surface
  shader's `rest_*` are instance uniforms, which a `MultiMesh` instance does
  not carry, so its textures would jump at the switch. A stand-in takes no
  damage, because nothing that damages reaches it (D2, D3).
- **D5. Made real over frames, shown in one.** The field works through its
  queue, nearest first. For the building at the head of the queue it calls
  `Building.add_piece` with the next placement, and it goes on, piece after
  piece and building after building, while the frame's work is under
  `REAL_BUDGET_MS := 3.0`. That is a first value. Its source, not an
  evidence file: the highest p95 of quinn-qa's runs on PR #63, 12.743 ms
  (the drive, run 1; the QA comment linked under "Why"), leaves 3.96 ms under
  16.7 ms, and the budget takes part of that. At least one piece is
  added in each frame that has a queue, so the queue always moves. The
  building is hidden (`visible = false`) while it is built. In the frame
  its last piece is added, it is shown and its stand-in is freed. Its pieces
  collide while it is hidden. That is harmless: nothing reaches them (D3).
  It also keeps `add_piece`'s ground query as `build_from` has it. If the
  drive's p95 passes 16.7 ms because of this work, the budget goes down and
  `LEAD` goes up, by D3's rule.
  - **D5a, amendment of 2026-12-30: contacts skip faces that only touch.**
    The budget cannot split one `add_piece`, and `water_tower_roof` alone
    takes 13.3 to 17.9 ms, about 88 % of it in the contacts with the tank
    under it (ilan-gameplay-programmer's Task 4 runs, headless). A smaller
    budget or a longer `LEAD` does not help there.
    `CubeContacts.between` works out the full contact of each face with every
    face whose box in plan view it touches, its neighbours included, and then
    drops the neighbours. It now skips a pair first when their boxes in plan
    view overlap by less than half of `SupportGraph.EPSILON` on either axis.
    The overlap of the faces lies inside the overlap of the boxes, so such a
    pair is never a contact.
    In a script outside the game, two aligned layers of 14 by 14 cells went
    from 1600 full contacts to 196, and from 9.4 to 3.5 ms, with the same
    contacts (nora-game-designer, 2026-12-30; not in an evidence file, Task
    4a measures it in the game).
    The same script found a fault: when two turned faces meet at one corner,
    their overlap is a point, `_width` returns `INF` for it, and the point
    passes as a contact. `_width` returns 0 for it instead. Pieces that are
    not turned were not affected in the script.
    Keeping the contacts of a pair of types and using them again stays out:
    it needs a store and a key for the relative position, and this may be
    enough without it.
  - **D5b, amendment of 2026-12-31 (issue #206): the budget follows the
    frame.** A fixed 3 ms a frame gives a slow machine less time for each metre
    driven, and there a stand-in came within the radius. `REAL_BUDGET_MS` is
    the budget of a frame of 1/60 s or less. A longer frame has as many times
    more as it is longer, up to four times. Within half of `LEAD` the budget
    also grows as the building nears the radius, and at the radius it has no
    end, so D3 holds however slow the machine is, at the price of a long frame.
- **D6. A real building stays real.** It never goes back to a stand-in, so
  no damage can be undone. Memory grows as the player covers the city. The
  bench records it after each phase, with the count of real buildings.
  Going back to a stand-in with its state kept is left out (see "Not in this
  plan").
- **D7. A jump makes real at once.** When the player is moved rather than
  driven (a respawn in the game, a phase's new camera in the bench), the
  level calls `StandInField.make_real_within(point, radius)`. It builds
  every stand-in whose box lies within `radius` of `point`, at once and
  shown. The bench calls it with `real_radius() + LEAD` before each phase's
  first frame, outside the phase's frames, and reports its time as the
  phase's `jump`. The same call is the hook the chains plan uses for a chain
  that reaches a stand-in (see "What this plan leaves for the chains plan").
- **D8. The drive is at the fastest machine's speed.** For a stand-in, the
  worst case is the fastest the player closes in. `DRIVE_SPEED` becomes
  38.9 m/s, R03's 140 km/h, the highest game top speed in
  `docs/scrap-arena/speeds-design.md` (data). No R03 machine is built in
  the game yet: its models are in `game/data/models/r03/`, but no module
  data or machine uses them. The drive's frame times are no longer
  comparable to plan 1b's at 29.2 m/s, and the evidence's table says so.
- **D9. The gate keeps its targets, and adds a cold run.** In each run,
  every phase's p95 is under 16.7 ms, the load is under 20 s and no line
  reports an error. The runs are:
  - three rendered runs, one after the other. The first of the set counts,
    with no warm-up run before it and none made again. The capture run of
    D9b is the one exception to the first, and D9c says when a set is made
    again;
  - **one cold run**: the first Godot run after the machine has restarted,
    with nothing started before it but what starts with Windows. The agent
    cannot restart the owner's machine. The owner restarts it when the
    build is ready, and the producer reminds them. Not before 2026-12-31:
    the owner, on 2026-12-30, "la macchina prima di domani non la posso
    riavviare" ("I cannot restart the machine before tomorrow"). The agent
    records the time of the restart and of the run. Without it the gate is
    not closed: it waits, it does not pass. A second cold run, after another
    restart, is made only on the owner's word.
  - **D9a, amendment of 2026-12-30: every run on a quiet machine.** The
    owner chose in the producer's chat, 2026-12-30: "Sì, gate a macchina
    quieta (Recommended)". Asked there on the same day what quiet means, since
    other programs can fill the CPU too, the owner answered: "Anche soglia
    CPU" (a CPU threshold too). So each run (the three, the cold run and the
    five logged runs) starts only when both hold:
    - **no other studio session is working:** every peer in `ListAgents`
      shows idle, and the producer holds the rest until the run ends;
    - **the other processes use under 30 % of the machine's threads,** the
      mean of 15 samples one second apart, taken just before the run
      (first value, `QUIET_SHARE`). Why 30: in Task 1's runs the build took
      12.65 to 12.88 s with others at 21 to 28 %, 14.47 s at 44 % and 18.83 s
      at 82 % (measured, `evidence/cubes-stage-2.md`, "Plan 1c: the load by
      parts", on branch `65-stand-ins`). It changes if a run started under it
      is still slowed by others, or if the machine at rest does not get under
      it: with no session's job running it was 20 to 40 % busy (same section).

    If the share is over the threshold, wait and sample again: nothing has
    run yet, so nothing is repeated. If it does not get under it in 30
    minutes (first value), stop and tell the producer which processes hold
    it. The threshold is not raised without the owner.

    Over the run the same command records the share again. **A run that
    starts quiet and turns busy counts,** with its share beside it. The
    targets do not change, the first run still counts, and no run is made
    again because the machine was busy or a number came out high. The only
    reruns the gate allows are D9c's, since there the build has changed.
  - **D9b, amendment of 2026-12-30: the captures come before the three
    runs.** Until then the city on stand-ins has only been run headless, so
    nobody has seen it drawn. A visual fault found after the gate would mean
    the gate measured a build that is not kept. The owner chose in
    nora-game-designer's chat, 2026-12-30: "Sì, prima le immagini
    (Recommended)", with the first of the three still counted. So:
    - the capture run is made first. It is not one of the gate's runs, and its
      load and frame times are not used to decide anything about them;
    - if it shows a visual fault, the fault is fixed and the captures are made
      again. The three runs wait until the captures show the build they will
      measure;
    - after the last capture run, no Godot runs for at least ten minutes
      (first value). Then the three runs are made on that same build, the
      first one counted;
    - **what this costs:** the first run may find files and shaders already in
      a cache. The pause does not undo that. Task 1 found that neither the
      file cache nor the driver explained the slow loads
      (`evidence/cubes-stage-2.md`, "Plan 1c: the load by parts", on branch
      `65-stand-ins`), but it did not measure the frames for this. The
      evidence says that a capture run came before, and when. The cold run
      still has nothing before it.
  - **D9c, amendment of 2026-12-30: when a set is made again.** Only when the
    build had to change for one of two reasons: a Jolt limit was raised (Task
    5, Step 6), or a stand-in broke D3's rule and `LEAD` grew by 52 m. Then:
    - all three runs are made again on the new build, under D9a, and the
      evidence keeps the earlier set in full and says why it was replaced;
    - **a longer `LEAD` does not buy another try.** If any run of that set
      also has a p95 or a load over its target, the gate has failed: stop, as
      Step 6 says. D5's own step, a smaller budget and a longer `LEAD` for a
      slow drive, is not taken inside the gate either. The rule for a Jolt
      limit stays as it was;
    - a cold run already made on the old build does not count for the new
      one. Another needs another restart, so the owner's word (above).

  The targets are not changed. If a target can only be met by changing one,
  that goes to the owner as a question.
- **D10. The load is reported by parts.** The bench's load line divides the
  build into:
  - the piece types, their meshes and cube arrays loaded;
  - the ground;
  - the real buildings built, with the time of their contacts (`CubeContacts`)
    beside it;
  - the stand-ins built.

  So a first run that is slower shows where its time goes. This answers the
  owner's "Ilan indaga il caricamento" before the stand-ins are built
  (Task 1): plan 1b's runs do not say why run 1's build took 19.77 s against
  13.1 s.

## Global Constraints

- Every existing suite passes unchanged, except the scale bench's checks
  that this plan names as rewritten.
- `building.gd`, `building_piece.gd`, `piece_view.gd` and `support_graph.gd`
  keep their behaviour. A real building built by the field is the same as one
  built by `build_from` from the same placements: same pieces, same centres
  and boxes, same `rests_on` for every piece, same `ground_pieces()`.
- The district (`scenes/district.tscn`) and `--bench-collapse` are not
  changed. Their numbers are run once at the end to show it.
- No visibility ranges and no levels of detail (plan 1b's D13 stands).
- Commit by exact path; never commit `workspace/workspace.json`.
- English, no volatile totals: counts come from the bench's own lines.

## Not in this plan

- A real building that goes back to a stand-in with its damage kept (the
  design allows it; D6 leaves it out).
- Stand-ins in the district or in the proving city (D1).
- Lower density, a smaller fully built area or a looser target: the design's
  next fallbacks, each the owner's choice, only if this plan's gate fails.

## What this plan leaves for the chains plan

- A blast or a fire whose chain reaches a stand-in's box calls
  `make_real_within` for that box before the damage is dealt (D7). Chains can
  cross streets where something stands within a blast's radius of the far
  side, so D2's margin cannot bound every chain. Until chains exist, nothing
  calls it there.
- `BLAST_AND_FIRE_MARGIN` is replaced by the largest blast and spread radius
  of the reaction data (D2).

## What this plan leaves for the proving city

Both were found by ilan-gameplay-programmer at `c5d3c57`, and neither touches
this plan's gate. The plan that puts stand-ins in the proving city must answer
them:

- **Stand-ins do not stop anything.** They have no colliders (D4), so an enemy
  or a vehicle beyond the real radius passes through them. The bench has
  neither.
- **A jump of the player stops the game while the buildings round the new
  place are built.** The bench's jump before the collapse makes 76 to 78
  buildings real in one call, and took 1.29, 1.33 and 1.83 s in the three
  counted runs (`projects/scrap-arena/evidence/cubes-stage-2.md`, "Plan 1c:
  the gate on stand-ins", on branch `65-stand-ins`).
  In the city a respawn at the garage is such a jump
  (`proving-city-design.md`, "A destroyed core").

## Order

The owner's play test (plan 1b, Task 7) waits for this plan's gate. The
owner decided it on 2026-12-30, answering the producer's question in chat:
"aspettiamo" ("we wait").

---

### Task 1: The load, by parts, and why a first run is slower

The load line is divided, and the slow first run is looked for before
anything changes the build.

**Files:**
- Modify: `game/scripts/bench/scale_bench.gd` (the load line, D10)
- Modify: `game/scripts/bench/scale_bench_report.gd` (the line's format, if
  it moves there)
- Modify: `game/tests/test_scale_bench.gd`
- Modify: `projects/scrap-arena/evidence/cubes-stage-2.md`

- [x] **Step 1: Extend the test.** The bench's result for the load has a time
  for each part of D10. The parts and what runs before the build add up to
  the build's time, within 1 %.
- [x] **Step 2: Run it to verify it fails**, then implement, then run it
  (`scale bench: PASS`) and the whole suite.
- [x] **Step 3: Measure.** Two sets of three rendered runs, at least ten
  minutes apart, nothing else running (record what runs, overlays included):
  `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`. If
  the owner restarts the machine in this task's time, add a cold run (D9).
- [x] **Step 4: Name the cause** of a first run's longer build, by the part
  that grows. If it is a defect (work done twice, a cache built at the wrong
  time), fix it, test it, and run Step 3 again. If it is the disk or the
  driver, say so with the parts' numbers. In either case it goes to the
  evidence, and to the owner through the issue, before Task 2.
- [x] **Step 5: Evidence and commit.** Section "Plan 1c: the load by parts".
  Commit "Report the Scrap Arena scale bench's load by parts (cube
  structures 1c, task 1)".

**Result:** done. The load line gives the build by its parts
(`ScaleBenchReport.load_line`, `ScaleBench.load_us`, `Building.timing_contacts`).
On a quiet machine the build is 12.65 to 12.88 s: contacts 7.7 s (between
pieces 5.7 s, on the ground 2.0 s), ground 2.6 s, types 1.4 to 1.6 s, the rest
of the buildings 0.9 s. A slower run grows every part, by 14 to 99 %: the cause
is outside the game, not a defect, the disk, the file cache or the driver, and
a quiet first run is not slower. The slowdown correlates with the share of the
CPU other processes take (set 2's run 1: build 18.83 s, load 23.25 s, 82 % of
the threads taken by others), not proven: in one diagnostic run a fixed piece of
work was slower than the share of others (40 %) accounts for, unexplained, and
Windows putting the main thread on a slow core (E-core) is not excluded. No fix; no cold run (no restart in the task's time). Evidence:
`projects/scrap-arena/evidence/cubes-stage-2.md`, "Plan 1c: the load by parts".

---

### Task 2: The real radius and the stand-in

**Files:**
- Create: `game/scripts/structures/stand_in.gd` (`StandIn`)
- Create: `game/scripts/structures/stand_in_field.gd` (`StandInField`,
  `real_radius()` only in this task)
- Modify: `game/scripts/projectile_system.gd` (`const LIFETIME := 3.0`, the
  export's default)
- Create: `game/tests/test_stand_ins.gd`

**Interfaces:**
- `StandIn.new(placements: Array[Dictionary])`, the placements
  `Building.build_from` takes; a `Node3D` that draws each piece by D4 when it
  enters the tree; `box()`, the box round its pieces' boxes; `placements`.
- `StandInField.real_radius() -> float` (static), D2;
  `StandInField.BLAST_AND_FIRE_MARGIN`.

- [x] **Step 1: Write the test** (`stand ins: PASS`):
  - `real_radius()` equals the sum computed in the test from
    `ModuleCatalog.all_types()`, the files of `res://data/enemies/`,
    `ProjectileSystem.LIFETIME` and the margin;
  - a type registered with a faster `projectile_speed` raises it
    (`ModuleCatalog.register`);
  - a stand-in of the workshop's placements (`DistrictBuildings.workshop()`)
    has a `MeshInstance3D` for each placement, with the type's shared mesh,
    the piece's transform and the `rest_*` and `crack` values that a real
    piece built from the same placement has. It has no `CollisionObject3D`
    and no `CollisionShape3D` under it;
  - its `box()` equals `ScaleBench.box_of` of a `Building` built from the
    same placements.
- [x] **Step 2: Run it to verify it fails**, then implement, then run it and
  the whole suite.
- [x] **Step 3: Commit** "Add the Scrap Arena stand-in and its real radius
  (cube structures 1c, task 2)".

**Result:** done. `real_radius()` is 325.5 m with today's data (90 m/s for
3.0 s, plus 45 m, plus 10.5 m), computed at each call; a stand-in draws each
piece with `PieceView.shared_mesh`, the real piece's transform and `rest_*`,
`crack = 0`, no collider. Test: `tests/test_stand_ins.gd`.

---

### Task 3: The field: made real over frames, shown in one

**Files:**
- Modify: `game/scripts/structures/stand_in_field.gd`
- Modify: `game/tests/test_stand_ins.gd`

**Interfaces:**
- `StandInField` (`Node3D`): `add_stand_in(stand_in)`; `buildings`, the real
  ones, in the order they became real; `stand_ins`, those left;
  `player: Node3D`; `real_radius_override := -1.0` (a test's smaller city
  sets it; below 0 the field uses `real_radius()`); `LEAD`,
  `REAL_BUDGET_MS`; `make_real_within(point, radius)`; signal
  `became_real(building: Building)`. Each frame (`_process`) it queues, works
  and swaps by D3 and D5, and notes the frame's time spent in
  `last_frame_us`.

- [x] **Step 1: Extend the test**, in a city of the bench's lots at
  `city_size = 120.0`, `real_radius_override = 30.0`:
  - a building made real through the field is the same as one built by
    `build_from` from the same placements (Global Constraints: pieces,
    centres, boxes, `rests_on`, `ground_pieces()`);
  - while it is built, the building is hidden and its stand-in is drawn. In
    the frame it is shown, its stand-in is gone, and never one frame with
    both or neither;
  - no frame's work passes `REAL_BUDGET_MS` by more than one `add_piece`'s
    time, and a frame with a queue adds at least one piece;
  - the queue is nearest first;
  - moving `player` across the city at 38.9 m/s, frame by frame, no stand-in
    has its box within the radius at any frame;
  - `make_real_within` leaves no stand-in within its radius, in one call;
  - a building that became real is not made a stand-in again when the player
    moves away.
- [x] **Step 2: Run it to verify it fails**, then implement, then run it and
  the whole suite.
- [x] **Step 3: Commit** "Make Scrap Arena's stand-ins real over frames
  before anything can reach them (cube structures 1c, task 3)".

**Result:** done. The field queues, builds hidden, nearest first, and swaps in
one frame; its buildings are the ones `build_from` makes. The enemy types stay
loaded, so `real_radius()` costs about 6 us a call. In the 120 m city no
stand-in comes within the radius at 38.9 m/s. A throwaway headless run of the
full city, at a fixed 1/60 s a frame, does break D3's rule with `LEAD` 52 m
(nearest 280.0 m, radius 325.5 m) and holds it with 104 m (384.5 m); `LEAD` is
unchanged here, for Task 4's runs to settle. Test: `tests/test_stand_ins.gd`.

---

### Task 4: The bench on stand-ins

**Files:**
- Modify: `game/scripts/bench/scale_bench.gd`
- Modify: `game/scripts/bench/scale_bench_report.gd`
- Modify: `game/tests/test_scale_bench.gd`

**Interfaces:**
- `ScaleBench.build()` builds the ground, then a `StandInField` with
  `player = camera` and a stand-in for each lot. Before the first frame it
  calls `make_real_within` at the drive's first camera position with
  `real_radius() + LEAD`. The tower is a stand-in like any lot until then.
  `buildings` is the field's real buildings, and `tower` is set when the tower
  becomes real.
- `DRIVE_SPEED := 38.9` (D8).
- Before each phase's first frame, the bench places the camera and calls
  `make_real_within` (D7). The phase's line adds:
  - `jump us`, that call's time;
  - `real` (the real buildings at the phase's end) and `made real`, those
    that became real during it;
  - the field's work per frame, mean and slowest, in µs.
- The load line is D10's, with the stand-ins' part.

- [x] **Step 1: Extend the test** (`city_size = 120.0`, the field's
  `real_radius_override` set so some lots start as stand-ins):
  - the city has stand-ins and real buildings after `build()`;
  - every phase's checks of plan 1b hold;
  - in every frame of `drive`, no stand-in's box is within the field's radius
    of the camera;
  - each phase reports `jump us`, `real`, `made real` and the field's work;
  - the tower is real at the collapse's first frame.
- [x] **Step 2: Run it to verify it fails**, then implement, then run it
  (`scale bench: PASS`) and the whole suite.
- [x] **Step 3: Commit** "Run the Scrap Arena scale bench on distant
  stand-ins (cube structures 1c, task 4)".

**Result:** done. The bench builds a stand-in for each lot and makes real
those near each phase's camera before its first frame. `LEAD` grows from 52 m
to 104 m, by D3's rule: in Task 3's headless drive over the full city, at 38.9
m/s and 1/60 s a frame, a stand-in was within the 325.5 m radius in 570 of
2399 frames with 52 m (nearest 280.0 m) and in none with 104 m (384.5 m). With
it the bench's own headless drives broke the rule in no frame (nearest
414.1 m); the bench reports a break as an error. The field has a
`lead_override` beside `real_radius_override`: with a 104 m lead no lot of the
test's 120 m city would start as a stand-in. Evidence:
`projects/scrap-arena/evidence/cubes-stage-2.md`, "Plan 1c: the lead grows to
104 m". Test: `tests/test_scale_bench.gd`.

---

### Task 4a: Contacts skip faces that only touch (D5a)

Before Task 5, so its counted runs measure the build that is kept.

**Files:**
- Modify: `game/scripts/structures/cube_contacts.gd` (`between`, `_width`)
- Modify: `game/tests/test_cubes_support.gd`

- [x] **Step 1: Write the tests.**
  - Two level cell faces turned by 45 degrees that meet at one corner give no
    contact. Take the place from a pair that fails today: the fault depends
    on rounding, so not every place shows it.
  - For every type pair that rests on another in the kit's layouts,
    `between` returns the contacts it returned before, in the same order,
    except those that are a single point. Compare with a copy of the old loop
    kept in the test.
- [x] **Step 2: Run them to verify the first fails**, then implement, then
  run them and the whole suite. If a recorded collapse of the district
  changes, stop: name the piece and the contact that went, and report it
  before changing any expected number.
- [x] **Step 3: Measure** Task 4's headless drive again, before and after on
  the same machine state: the slowest `add_piece` by type, the frames over 3,
  8 and 16.7 ms of field work, and the load's contacts. Record them in
  `cubes-stage-2.md`. If one `add_piece` still takes over 8 ms (first value,
  about half a frame), report it to nora-game-designer before Task 5.
- [x] **Step 4: Commit** "Skip faces that only touch in Scrap Arena's cube
  contacts (cube structures 1c, task 4a)".

**Result:** done. The contacts are the same in the bench's full city and in
the district; only single points go, and only from layouts turned off the
grid. No recorded collapse changed. In the headless drive, quiet machine, three
runs each, `water_tower_roof` goes from a median of 13.5 to 15.3 ms to one of
6.8 to 7.5 ms, and its slowest from 14.8 to 22.1 ms to 8.4 to 12.1 ms: **a few
still pass 8 ms**, for nora-game-designer before Task 5. No frame's field work
passes 16.7 ms (3 to 11 before). The load's contacts go from 2.9 to 3.4 s to
2.1 to 2.7 s. Evidence: `projects/scrap-arena/evidence/cubes-stage-2.md`,
"Plan 1c: contacts skip faces that only touch". Test:
`tests/test_cubes_support.gd`.

Decision (nora-game-designer, 2026-12-30): on to the gate without a further
cut. 8 ms was a value to stop and look at, not a target. The roofs still over
it are 2, 5 and 1 of the 14 each of the three runs built. A skip of pairs far
apart in height follows only if a frame over 25 ms of the drive, in Task 5's
five logged runs, holds a slow `add_piece`; the gate's runs stay valid then.

The pair D5a's script found, two layers of 14 by 14 cells turned by 0.4 rad
at (300, 5, 300), cell (1, 0, 0) on (2, 0, 1), does not fail in the game's
code. The test uses places that failed there before the change: two floor
slabs, one on the other over the origin. Turned by 45 degrees, cells
(0, 0, 6) on (1, 0, 7) and (14, 0, 8) on (15, 0, 9); by 0.4 rad, (18, 0, 5) on
(19, 0, 6), (2, 0, 15) on (3, 0, 16) and (1, 0, 16) on (2, 0, 17).

`--bench-collapse` is still to run (Task 5, Step 5).

---

### Task 5: The gate

**Files:**
- Modify: `projects/scrap-arena/evidence/cubes-stage-2.md`
- Modify: `game/project.godot` (Jolt's limits, only if a run reports them)
- Create: `workspace/2026-12-25_scrap-arena/captures/cubes-stage-2c-*.png`
- Modify: this plan (ticks, Result lines and Status)

**The order.** The steps keep their numbers, which other documents cite, but
they are made in this order:

1. **Step 4, the captures,** until they show no visual fault (D9b).
2. **The pause** of D9b.
3. **Step 1, the three runs.** No other run of the bench comes between the
   last captures and these. If the machine restarts in between, nothing
   changes: the captures are not made again, and that restart is not the cold
   run's.
4. **Step 3, the logged runs, and Step 5, the district,** on the same build.
   They may also come after the cold run, but never between its restart and
   it.
5. **Step 2, the cold run.** The owner is asked to restart the machine only
   once Step 1's set has held, so that the restart is not spent on a build
   that D9c would still change. After the restart no session starts Godot, the
   editor included, until the cold run has been made.
6. **Step 6, the gate, and Step 7, the evidence.**

If D9c changes the build, the order starts again from Step 1. The captures are
not made again: neither a longer `LEAD` nor a higher Jolt limit changes how
anything is drawn.

- [x] **Step 1: The three runs**, rendered, one after the other, the first
  counted (D9), on a quiet machine (D9a):
  `godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn`.
  Before them, record what else runs on the machine, overlays included, and
  check in `ListAgents` that every other session is idle; ask the producer
  to hold them until the set ends. Before **each** run, take 15 samples of the
  others' share and start only if their mean is under 30 % (D9a). Take one
  sample a second over the run too, and record the mean and the highest, over
  the load and over the whole run. One sample, in PowerShell, with
  `$run` the run's own Godot process id (0 before the run):

  ```powershell
  $busy = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process |
    Where-Object { $_.IDProcess -notin 0, $run }
  ($busy | Measure-Object PercentProcessorTime -Sum).Sum / [Environment]::ProcessorCount
  ```

  It leaves out Idle and the total, which have process id 0. It reads the
  same counter as `Get-Counter '\Process(*)\% Processor Time'`, whose name is
  translated by Windows: on the development machine, in Italian, the English
  name fails.
- [x] **Step 2: The cold run** (D9), when the owner has restarted the
  machine, not before 2026-12-31: the same command, first thing, on a quiet
  machine (D9a): what starts with Windows may need some minutes to settle
  under the threshold. Record the times of the restart and of the run, and
  the other processes' CPU share as in Step 1.
- [x] **Step 3: Five logged runs** with `-- --log-slow-frames`, on a quiet
  machine with the CPU share recorded (D9a). Name every
  frame over 25 ms with its counters, and say whether the field's work was in
  it.
- [ ] **Step 4: Captures**, before Step 1 (D9b), a separate run with
  `-- --capture-dir=<captures>`:
  `cubes-stage-2c-scale-<phase>.png` for each phase. Also a pair of one
  building, from the drive's camera, in the frame before it becomes real and
  in the frame it does: `cubes-stage-2c-switch-before.png` and
  `-after.png`. Record how many pixels differ and by how much at most, and
  name what differs. The owner looks at the pair.
- [x] **Step 5: The district unchanged.** `--bench-collapse` once, and the
  district's own suite, against their last numbers in `cubes-stage-2.md`.
- [x] **Step 6: The gate.**
  - It holds when, in each of the three runs and in the cold run, every
    phase's p95 is under 16.7 ms, the load is under 20 s, and no line reports
    an error (no Jolt limit, no `Too many instances using shader instance
    variables`). A run that started quiet counts as made, even if the machine
    turned busy during it, and its CPU share is reported beside it (D9a).
  - If Jolt reports a limit, raise it in `project.godot`, name it, and run
    the set again.
  - If a stand-in broke D3's rule and no target was missed, raise `LEAD` by
    52 m, name the step, and run the set again (D9c).
  - If a target fails, stop. Write what fails, by how much and in which
    phase or part of the load, and the design's next fallback: lower
    density. It goes to the owner.
- [x] **Step 7: Evidence and commit.** Section "Plan 1c: the gate on
  stand-ins": the runs in full, each with the other processes' CPU share
  (D9a), a table against plan 1b's Task 6 and #63 runs (load by part where
  they have it), `LEAD` and `REAL_BUDGET_MS` as run and every step they took
  (D3, D5), memory and real buildings after each phase,
  the slow frames, the switch pair, and the gate's outcome. Mark this plan
  done in its Status line. Commit "Measure the Scrap Arena city on distant
  stand-ins: the scale gate again (cube structures 1c, task 5)".

**Result:** done but for the owner's look at the switch pair (Step 4, made, so
its box stays open). **The gate holds on a last set the owner allowed, not by
this plan's own rule.** On `0a2c1aa`, 2026-12-31, the cold run
and the three counted runs after it meet every target: the highest p95 is
10.102 ms (the drive), the longest load the cold run's 9.55 s, no line reports
an error, and no stand-in came within the 325.5 m radius (nearest 423.2 m).
`LEAD` is 104 m and `REAL_BUDGET_MS` 3.0; no Jolt limit was raised.

- **It took four sets.** The first, on `c5d3c57`, held without a cold run. The
  build then took in `concept/scrap-arena`, so it was measured again on
  `0a2c1aa`. Two sets there missed the frame time, in one run and in two, each
  time beside a studio session that had ended a turn. The set that settles it
  was made with no such session open.
- **By the plan as written, the first of those two sets had already failed
  the gate** (D9a, Step 6). It holds on the last set the owner allowed.
- **Three departures from the steps above.** Two are the owner's word
  (2026-12-31, quoted in the evidence): a set was made again, twice, on an unchanged build, which
  D9c does not allow, and the restart came before a set had held. The third is
  the implementer's: Steps 3 to 5, made on `c5d3c57`, were not made again on
  `0a2c1aa`, though the order asks for the same build. In the scripts of the
  bench and the structures the two differ only by the limit on a falling part's
  rebound.
- **What the gate does not show.** The rendered drive covers some 320 m of the
  loop's 1872 m; the whole loop was driven headless only, on `c5d3c57`. On a
  slower machine a stand-in does come within the radius, so D3 is not met there
  yet: issue #206 corrects it in a pull request of its own, right after this.

Evidence: `projects/scrap-arena/evidence/cubes-stage-2.md`, "Plan 1c: the gate
on stand-ins".
