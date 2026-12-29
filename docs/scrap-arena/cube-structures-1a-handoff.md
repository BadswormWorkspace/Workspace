# Handoff: Scrap Arena cube structures, plan 1a

Handed over on 2026-12-28 by the agent that ran Task 1, to the staff member who
continues the plan. The owner asked for the work to stop after Task 1, to be
committed on `concept/scrap-arena`, and to pass to staff.

## Where things stand

Update after the plan's run: **Tasks 1 to 6 and task 3a are done** on branch
`8-cube-structures-1a` (issue #8), each reviewed, with a whole-branch review
and its fixes after them, and **the gate passed**: every phase's p95 under
16.7 ms and the load under 20 s in all three runs of the scale bench. The
evidence is `projects/scrap-arena/evidence/cubes-stage-1.md`, section "Scale
bench", and the plan's Result line. The push and pull request question below
(Task 6) was settled by issue #8: the branch went to pull request #16, which
the owner merged into `concept/scrap-arena` on 2026-12-29 (`5bce0ba`). What
follows this paragraph is the note as handed over after Task 1, kept as
history, except the state table, which is kept up to date (its Implemented
row says what it read after Task 1).

- **Done and reviewed: Task 1, the kit cut into cubes.** Every kit piece's
  model is cut into 0.5 m cubes. Each piece type of `data/structures/` with a
  model now carries its `cube_model`, and `PieceType` can read the cubes.
  **Nothing in the game draws the cubes yet**, so the game looks and plays as
  before. The only visible change is the storage tank's model, now hollow (see
  "Open questions").
- **Not started: Tasks 2 to 6.** That is `PieceView`, the district drawn from
  cubes, `GroundGrid`, the scale bench, and the measurement with its gate.
- **Not yet seen by the owner.** No render of any cube-drawn piece exists
  yet. The owner has accepted the design and the plan, not any result.

| Layer | State |
|---|---|
| Spec | `docs/scrap-arena/destructible-world-design.md`, part 1, approved by the owner on 2026-12-28 |
| Plan | `docs/scrap-arena/cube-structures-plan-1a.md`, subagent-driven, chosen by the owner |
| Implemented | Tasks 1 to 6 and task 3a, on branch `8-cube-structures-1a` (issue #8); after Task 1 this row read Task 1 only |
| Agent verification | each task's tests and the full suite; each task reviewed, then the whole branch, its findings fixed; the gate passed (evidence, "Scale bench") |
| Owner acceptance | Tasks 1 to 6 and task 3a: pull request #16, `qa: approved`, merged into `concept/scrap-arena` on 2026-12-29 (`5bce0ba`) |

## Where it is

- **Branch:** `cube-structures-1a`, rebased onto `concept/scrap-arena` at
  `6aa4e5a` and fast-forwarded into it. Its recorded parent is
  `concept/scrap-arena` (`git config branch.cube-structures-1a.parent`).
- **Worktree:** `.claude/worktrees/cube-structures-1a` is left in place for
  whoever continues; it is imported. Continue there or from a fresh branch off
  `concept/scrap-arena`.
- **Task 1's files** are listed below; every path is under `projects/scrap-arena/`.
  - `art/kit/build_kit.py` holds the cube pass: `cubes_of`, `export_cubes`,
    `Island`, `islands_of` and `cut_cell`. `Cutter.cut(cell, material=0)` now
    takes the slot its cut faces use.
  - `art/kit/kit.blend` is in the commit; the storage tank's shell is its
    only change.
  - `game/data/models/kit/<piece>_cubes.glb`, one per piece, holds meshes
    named `cell_i_j_k` in Godot's axes, each centred on its cell.
  - `game/scripts/structures/piece_type.gd` adds `CELL`, `cube_model`,
    `cube_cells()`, `cube_pieces()` and `cell_center()`.
  - `game/scripts/levels/look.gd` adds `&"cut"` to `MATERIALS`, drawn by
    `game/data/materials/cut.tres`.
  - `game/tools/apply_kit_cubes.gd` sets `cube_model` on the kit's `.tres`
    files.
  - `game/tests/test_cubes_kit.gd` is the new test.
  - `evidence/cubes-stage-1.md`, section "Kit cut into cubes", records the
    cut, each piece's cubes and triangles, the cut time, the hollow tank and
    the checks.
- **The run's ledger** sits at
  `.claude/worktrees/cube-structures-1a/.superpowers/sdd/cube-structures-plan-1a/`,
  git-ignored, together with the Task 1 brief, report and review package. What
  matters from it is copied into this note.

## What remains

Follow the plan from Task 2. Each task names its files, interfaces, tests and
commit. Read the plan's Global Constraints and Review Focus first. They
include working in a worktree, committing by exact path, the suite after
every task, 0.5 m cubes, p95 under 16.7 ms at 1600x900 and loading under 20 s.

Decisions taken during the run that the plan does not spell out. Each binds
the task named.

- **Task 2, `PieceView`.** Build the merged cube mesh and its cover boxes
  once per `PieceType`, and share them between every intact piece of that
  type. A piece gets its own mesh copy at its first `hide_cell`. Task 5 builds
  tens of thousands of pieces, and the spec allows one mesh per piece but no
  per-cube meshes.
- **Task 3, evidence.** Append a section "District drawn from cubes" to
  `evidence/cubes-stage-1.md`. It holds the before and after captures, every
  difference left, and the M2 benches against stage 7.
- **Task 4, `GroundGrid`.**
  - `remove_cell` rebuilds its chunk, and the neighbouring chunk on a border,
    synchronously, so the bench can time the call.
  - Derive the test's cells from `GroundGrid.CHUNK`: a grid of `2*CHUNK`
    columns, concrete where `x < CHUNK`, the border cell at `x = CHUNK - 1`,
    and chunks (0, 0) and (1, 0).
  - A chunk never dug builds no per-cell geometry. Its top is merged into
    rectangles of one material, its sides are built only on the grid's outer
    edge, and it collides as one box.
- **Task 5, the bench.** The ground node sits at
  `(-city_size/2, 0, -city_size/2)`, so the city is centred on the origin with
  north at −Z. Lots start one `STREET` in from the ground's corner. The tower
  takes the lot nearest the origin, the lowest index on ties. The bench times
  piece rebuilds around `hide_cell` plus `rebuild_colliders`.
- **Task 6, push and pull request.** Push nothing and open no pull request
  without asking the owner, because they said "per il momento niente push,
  solo locale". Ask whether to push and open a PR or merge locally into
  `concept/scrap-arena`. *Settled since by issue #8: a pull request to
  `concept/scrap-arena`.*
  **Superseded on 2026-12-28:** the owner lifted this rule; push the branch and
  open a pull request against `concept/scrap-arena`, see "Publishing" in
  `projects/scrap-arena/direction.md`.

Task 1's review findings, all minor, left for whoever continues:

1. `build_kit.py`, `Cutter.cut`: the loop `for material in self.slots`
   shadows the new `material` parameter. Rename it `slot`.
2. `test_cubes_kit.gd`: the bounds check covers only the union of the cubes.
   Add a per-cube check that each mesh, placed at `cell_center`, meets its own
   cell.
3. `test_cubes_kit.gd`: the material check is loose. A `cut` surface should
   draw with `Look.material(&"cut")` and the main surface with
   `type.material`. Nothing checks that `cube_cells()` returns a copy.
4. `piece_type.gd`: `cube_pieces()` returns its live cache while
   `cube_cells()` returns a copy. Document the difference or make them the
   same.
5. `build_kit.py`: `Island.add_to` skips faces that raise `ValueError`
   without a trace. `min(cubes, ...)` and `objects[0]` fail bare on a piece
   with no cube.
6. `ResourceSaver` dropped the properties at their default value from the
   kit's `.tres` files, for example `density = 8.0`. Behaviour is unchanged.
7. A full kit build now takes 6 to 8 more minutes for the cube pass, and the
   cube GLBs add about 16 MB. Use `-- --only=<id,...>` to iterate.

## Open questions for the owner

- **The storage tank is now hollow.** The plan's check wants the tank's
  middle cell empty. Its shell was a solid cylinder, so the Task 1 implementer
  made it a 0.03 m plate. The sides keep the same 32 facets and radius, and
  the foundation and roof cover the rims. It should look the same from
  outside, but no render has checked it. The change touches
  `storage_tank.glb`, `storage_tank_fragments.glb` and `kit.blend`. The
  evidence says how to revert it.
- **The water tower's tank and its roof cone are still solid.** That makes
  them mostly hidden interior cubes, and a hole would show a dark core.
  Hollowing them is the same change as the storage tank's, but it is the
  owner's or the designer's call. Settle it before Task 3's captures and
  Task 6's measurement.

## Watch in Task 3

- A cube-drawn piece must look the same as the whole piece. The reviewer
  named one risk: where the boolean cuts a smooth curved surface (the tank
  shells, the light pole), the new vertices next to a flat cut face may take
  flat normals. That could draw a shading seam every 0.5 m across the cel
  bands. The before and after captures of Task 3 must show it absent.
- A hit on a `cut` face falls back to `ImpactEffects`' `OTHER_KINDS`, because
  `KINDS_BY_SURFACE` has no `cut`. It raises no error. Map it when cut faces
  start to show.

## Checks

From `projects/scrap-arena/game`:

- `godot --headless --path . -s res://tests/test_cubes_kit.gd` must print
  `cubes kit: PASS`. It passed after the rebase onto `6aa4e5a`.
- The full suite:
  `for t in tests/test_*.gd tests/check_physics_engine.gd; do godot --headless --path . -s res://$t > /dev/null || echo "FAIL $t"; done`
  prints nothing.
  - It takes about 10 minutes, so run it in two halves or in the background.
  - `tests/test_stage6.gd` is a known flake on this machine, unrelated to
    the cubes. It fails on "the fight's HUD is hidden behind it" in most runs:
    the Warlord's label updates in `_process`, and the test waits only two
    physics frames. Count the suite green when that is its only FAIL.
- `godot` stands for `<godot-4.8-console-exe>`, the Godot 4.8 console
  executable on the machine, and `blender` for `<blender-5.3-exe>`, the
  Blender 5.3 executable.
- Paths that start with `game/` or `art/` are relative to
  `projects/scrap-arena/`; paths that start with `docs/` are relative to the
  repository root.
- Rebuild the cubes with
  `blender -b --factory-startup -P ../art/kit/build_kit.py -- --only=<id,...>`
  and then `godot --headless --path . --import`.

## Who owns what

- **The main checkout holds uncommitted files whose owner is unknown.** They
  include the suspension, module-catalog, vehicle-loadout, weapon and payload
  test kit and gimbal studies, and `.serena/`. The session that ran the M2
  bases plan says they are not its own and asks the owner about them (see
  `docs/scrap-arena/m2-bases-handoff.md`). Never stage, restore or overwrite
  them. Commit by exact path, and never commit `workspace/workspace.json`.
- The M2 bases session holds off this plan, by the owner's choice, and has
  stopped. It marked `docs/scrap-arena/proving-city-1-plan.md` as superseded
  by the cube design.
- **Skills:** `superpowers:subagent-driven-development` runs the plan, from
  the Claude plugin cache. Project skills live in `.claude/skills/`, synced
  from `.agents/skills/`. This note follows `.claude/skills/feature-handoff`.
- **Nothing of this plan is running.** No subagent, Blender build or game
  window of this plan is left open. Two Blender windows are open on the
  weapon test kit's `.blend` files; they belong to neither this plan nor the
  M2 bases plan.
