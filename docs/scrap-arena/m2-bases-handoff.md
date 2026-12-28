# Handoff: Scrap Arena M2 bases, and this session's other plans

Handed over on 2026-12-28 by the agent that ran the M2 bases plan as
controller, to the staff member who continues. The owner asked to finish the
step in progress, commit on `concept/scrap-arena`, write this note and stop.

## Result

- **Three robot bases are built and approved by the owner.** Each is
  modelled by script on a shared Blender pipeline and cut into module types
  on the game's 0.5 m cube grid, with ports, skin anchors, keep-clear volumes
  for moving parts, and occupancy volumes:
  - R03, a light four-wheel wasteland raider;
  - R07, a six-wheeled flatbed truck;
  - M04, a reverse-knee biped.
- **R07 and M04** were approved as built on 2026-12-27 ("Va bene così").
- **R03** was approved on 2026-12-28 ("Approvato"). The owner's changes came
  first: "la jeep non mi piace", then study C, then a longer hood, then "qualcosa
  tra carmageddon e mad-max".
- **The game does not read the bases yet.** No game code changed, so there is
  nothing to check at gameplay speed. Bringing them in belongs to the
  machines design's stage plans, which have not been written.
- **The plan's final whole-branch review says "With fixes".** It found no
  defect in the delivered models or layouts: the reviewer re-measured them
  independently. Its findings concern how strong the checks are, whether they
  can be reproduced, and what the later plans need to know. That fix round
  is the work handed over (see "What remains").

| Layer | State |
|---|---|
| Spec | `workspace/2026-12-25_scrap-arena/m2-machines-design.md`, approved on 2026-12-27 (`c1ea633`); occupancy rules in `docs/scrap-arena/m2-occupancy-design.md` |
| Plan | `workspace/2026-12-25_scrap-arena/m2-bases-plan.md`, run subagent-driven. Tasks 1–4, 4b and 5 are done, and each has its Result line |
| Implemented | `fd05782..6aa4e5a` on the bases plan's paths; the approved R03 is `180125a` |
| Agent verification | for each task: `verify_base` PASS on r03, r07 and m04, the pipeline test PASS, linkage motion, contact, a clean import, and a clean task review. The raw output is in `projects/scrap-arena/evidence/m2-bases-{1,2,3,4,4b}.md` |
| Final review | "With fixes": no Critical, four Important, minors. Not fixed yet |
| Owner acceptance | the look of all three bases, judged from Blender cel renders (`evidence/m2-bases-5.md`). Nothing has been judged in the game |

## Where it is

Every path below is under `projects/scrap-arena/` unless it starts at the
repository root.

- **Branch:** `concept/scrap-arena`, local only. The base for the next
  work is this note's commit, which sits on `3088035`. Nothing is pushed: the
  owner said "per il momento niente push, solo locale".
  **Superseded on 2026-12-28:** the owner lifted this rule; push the branch and
  open a pull request against `concept/scrap-arena`, see "Publishing" in
  `projects/scrap-arena/direction.md`.
- **The shared pipeline** is in `art/shared/`:
  - `base_pipeline.py` holds `BaseBuild`, the claiming and cutting, the
    proxies, occupancy and `finish()`;
  - `verify_base.py`;
  - `attachments.py` casts the anchor rays;
  - `cel_preview.py` renders;
  - `modelling.py` holds the shapes;
  - `wheel_linkage.py` holds the wheel-joint convention;
  - `tests/test_base_pipeline.py` is the test.
- **The bases** are in `art/r03/`, `art/r07/` and `art/m04/`, each with
  `build_<base>.py`, `<base>.blend` and `<base>_layout.json`. Their glbs
  and `.import` files are in `game/data/models/<base>/`.
- **Module types**, the stable ids and glb names:
  - R03: `r03_chassis`, `r03_helm`, `r03_engine`, `r03_wheel_front`,
    `r03_wheel_rear`;
  - R07: `r07_chassis`, `r07_cab`, `r07_bed`, `r07_wheel`;
  - M04: `m04_torso`, then `m04_thigh_l`/`_r`, `m04_shin_l`/`_r` and
    `m04_foot_l`/`_r`.
- **Evidence:** `evidence/m2-bases-1.md` to `m2-bases-5.md` (with
  `m2-bases-4b.md`).
- **Captures:** `workspace/2026-12-25_scrap-arena/captures/m2-bases-*.png`.
  R03's are the `m2-bases-2r-*` files and the Task 5 lineup; the older
  `m2-bases-2-*` files show the first R03, which was rejected.
- **The agents' check scripts:** `evidence/m2-bases-checks/`, new in this
  commit. They were copied unchanged from the scratch folder the evidence ran
  them from, because that folder is temporary. They are unreviewed; their
  README says how to run each one.
- **The run's ledger:** `.superpowers/sdd/m2-bases-plan/` at the repository
  root. It is git-ignored and holds the briefs, reports, review packages and
  `final-review-fd05782..6aa4e5a.diff`. What matters from it is copied into
  this note. Delete the folder once the fix round is merged.

## What remains: one fix round on `art/shared`

The final review asks for one round on the shared pipeline. No model
changes. The findings follow, as given.

- **I1. A crash exits 0.**
  - Blender's `-P` exits 0 after an uncaught exception. A wrong layout path,
    a missing `.blend` or a `ValueError` from `finish()` therefore leaves
    only a missing `verify … PASS` line, and a `build && verify && import`
    chain carries on.
  - Where: `verify_base.py` and the `main` of `build_r03.py`,
    `build_r07.py` and `build_m04.py`.
  - Fix: wrap each `main` the way `tests/test_base_pipeline.py` does (print
    the traceback, exit 1), or add `--python-exit-code 1` to every documented
    command. Also test verify's CLI on both its pass and its fail path.
- **I2. `occupancy contains` checks vertices only, and accepts flat shapes.**
  - The vertex gap is real: on `8bc5290`, a face between two hulls stood
    0.192 m outside both, and verify passed it. `r03f1/face_occupancy.py`
    caught it.
  - `hull_planes` has no guard against a flat shape, so a coplanar shape
    passes as an infinite slab, or crashes verify.
  - Fix:
    - move the face sampling into `check_occupancy_contains`;
    - refuse shapes of rank below 3 (or with fewer than 4 planes), both in
      `finish()` and in verify;
    - add two fixture variants: a face whose vertices sit in two hulls but
      whose middle sits in neither, and a flat shape.
- **I3. The checks the evidence relies on live outside the shared code.**
  - Only the linkage-motion scripts prove that a moving wheel stays inside
    its keep-clear volumes. `wheel_linkage.py` is shared, so one change to its
    constants can break both R03's and R07's suspension while
    `verify_base` passes.
  - Two port checks exist only in the `check_*.py` scripts: that a port's
    normal points outward, and that its `cell` is one of the type's cubes.
  - Fix:
    - fold the wheel-motion and keep-clear check (generalised over both
      wheeled bases) and the contact check into `art/shared/`, from
      `evidence/m2-bases-checks/`;
    - add three checks to `verify_base`: the `cell` is a cube of the type;
      the cell along `n` is not a cube of the type; `p` lies within about a
      cell of `cell`. The reviewer measured that the current bases pass all
      three.
- **I4. Nothing committed tells the stage plans how to read a layout.**
  - Fix: write `docs/scrap-arena/m2-bases-layout.md` with the layout's
    contract and the carries below. The contract covers:
    - a seat is `p + Σ faces·offset`, and an edge takes the offset of its
      outermost face;
    - a hanger's `p` lies on the surface with an offset near 0, while a
      generated anchor's `p` lies on the grid face;
    - keep-clear volumes are in the type's rest frame. R03's front steering
      volumes sit on the wheel type itself, so the game must not steer them
      with the wheel;
    - occupancy is given as hull corners.
  - M04's leg chain (thigh → shin → foot) exists only in `build_m04.py`
    (`PARENT`). The pivots in `m04_layout.json` have no parent. Optionally
    add `"parent"` to the pivot entry; that changes only the layout.

The riders, cheap enough for the same round:
- **M1.** `Cutter.cut` drops faces it cannot rebuild without counting them.
- **M2.** `render_views` does not resolve `out_dir`; a relative path once
  created a stray folder at the drive root.
- **M3.** `finish()`:
  - removes a stale glb but not its `.glb.import`;
  - its docstring promises a failed export leaves the folder as it was,
    which is untrue once earlier types are rewritten.
- **M4.** Bad inputs pass:
  - a hanger whose probe misses is written with `offset: null`; raise
    instead;
  - a placement of a type missing from `build_order` passes both `finish()`
    and verify.
- **M5.** Copies that belong in `art/shared`:
  - R03's `preview()` repeats `render_preview`'s copy loop;
  - the wheel-occupancy formula, with its literal 0.5 seam, is in both
    wheeled scripts;
  - `turned()`, `FORWARD`, `CELL` and `SIDES` are redefined in each script;
  - R03's occupancy helpers (`occupy`, `seam_points`, `prism_points`,
    `dop`) are the general tool the next artist will need.
- **M6.** M04's keep-clear box covers the thigh and shin, not the foot. The
  hip ports sit 0.26 m above the box. Add a foot box (a layout-only change)
  or carry it in the layout doc.
- **M7.** The spec still calls R03 "a compact dune buggy with an exposed roll
  cage" (`m2-machines-design.md`, line 41). Add an amendment line.
- **M8.** `check_ports` measures to the nearest surface, not to the surface
  under `p` along −n, so a port beside an edge passes.
- **Also:** no check that occupancy ids are unique within a type. None is
  duplicated today.

Acceptance for the round:
- `verify r03`, `verify r07` and `verify m04` print PASS;
- `base pipeline: PASS`;
- each new check has a fixture variant that makes it fail;
- `git diff --stat <this note's commit> -- projects/scrap-arena/game/data/models/r03 projects/scrap-arena/game/data/models/r07 projects/scrap-arena/game/data/models/m04`
  is empty;
- the layouts are unchanged unless `"parent"` is added.

Then one scoped re-review of the fix range: the superpowers
subagent-driven-development skill's `re-review-prompt.md`, with a package from
its `scripts/review-package`. Then finish with
`superpowers:finishing-a-development-branch`. Ask the owner before any push or
pull request.

The reviewer set aside, and the owner may rule on:
- whether R03's six chassis face anchors are enough skin;
- how the game will consume the layouts;
- the run times;
- whether the edge-contact slivers look wrong.

The owner approved the look of all three bases.

## Carries for later plans

These come from the ledger, which is not committed.

- **Skirts.** R07's front hangers, at |x| 1.24 and y 1.715, sit above the
  steering sweep (whose top is 1.62) but inside its reach (|x| ≤ 1.581), so
  skirts must hang outboard.
- **Skin.**
  - The anchor probe covers only a ±0.15 m cross on each face. R07 has parts
    in the bands it does not probe:
    - the headboard, in the deck's first-row roof anchor cells;
    - the grab handles, in the cab's side anchor cells;
    - the tool-box latches, in the chassis's anchor cells.
  - A skin piece's footprint must be checked against the whole face.
  - R03's helm roof anchors seat on a 24° slope. Whether a piece really rests
    there is unverified.
  - An edge or corner anchor next to a face dropped for keep-clear keeps that
    face in its `faces` list.
  - R03's chassis face anchors are down to six, and the pair at z −0.25 sits
    on the raised "03" digits.
- **Ports.** Centre-line ports (top, front, rear) keep `p` on x = 0, a
  quarter cell to the side of their cell's face centre. If that is wrong,
  stage 1 shifts the guest by 0.25 m or moves the ports.
- **Keep-clear.** The front ball joints of R03 and R07 sit up to 0.10 m inside
  the front carrier's keep-clear volume: a joint meets the carrier it moves.
  The game-side keep-clear check needs a linkage exception for this (stages
  1 and 7).
- **Wheels.** The tyres stand 0.05 m off the floor as modelled, as on R07. The
  game's wheel motion settles them.
  - R03's radii are 0.45 m at the front and 0.70 m at the rear.
  - R03 measures 4.76 × 2.60 m.
- **Steering.** R07 steers only its front axle. The game steers the wheels
  ahead of the centre of mass. If that disagrees, stage 3 sets the masses or
  the axles.
- **Occupancy.**
  - The slack metric cannot see enclosed cavities. M04's tub hull encloses
    the core's cells.
  - R03's front wing band dips a few millimetres under the front wheel
    cube's top. Re-run the cut, and the face check, on any `WING_*` change.
- **The owner's limits on R03, accepted with the approval.**
  - A small window shows through above each rear tyre. The core's back half
    has no side plates there, because the rear wheel owns those cubes.
  - The rear guards stay large, because the 0.70 m tyre sets their size.
  - There are no hub spikes.

## Rulings made during the plan

The controller made these on the owner's behalf; each one says what it costs
if wrong.

1. Work in place on `concept/scrap-arena`, with no worktree. Cost if wrong:
   none to the code.
2. Run alongside the close of the M2 plan, on disjoint files. Blender and
   Godot imports wait while a Godot bench runs. Cost if wrong: a skewed
   bench, re-run.
3. R1: the Task 1 test also renders the fixture's five views. Cost if wrong:
   one extra render.
4. R2: M04's posed-legs view renders a scratch copy of `m04.blend` at the
   range ends. Cost if wrong: none.
5. R3: "one keep-clear per wheel" means at least one, so a cylinder can cover
   spin and travel and another shape the steering. Cost if wrong: slightly
   larger layouts.
6. R4: M04's hip ports sit on the pelvis, outside the leg boxes. Cost if
   wrong: hip ports a little off the hip.
7. The skin rule outranks the plan's mechanism. Edge and corner anchors cast
   their own ray. Face anchors cast five rays, and every one must hit a
   solid part within 30°. Cost if wrong: fewer anchors near detail, which is
   the intent.
8. Centre-line ports keep `p` on x = 0 (see "Carries"). Cost if wrong: stage
   1 shifts the guest by 0.25 m or moves the ports.
9. R07 steers only its front axle (see "Carries"). Cost if wrong: stage 3
   sets the masses or the axles.
10. Task 3 may move the generic helpers into `modelling.py` if R03 rebuilds
    byte-identical. Cost if wrong: a small R03 diff.
11. `link` stayed duplicated until Task 4 could move it with its parameter.
    Cost if wrong: one more copy to fold.
12. The preview renderer, the stale-glb clean-up and the wheel-joint
    convention moved to `art/shared/`, with R03 and R07 proved byte-identical.
    Cost if wrong: a wider R03 diff.
13. Anchors must seat on a part of their own type, so verify checks it and
    R07's cab anchors on the headboard were fixed. Cost if wrong: one more
    check.
14. R03's floating wheel hub was fixed in 4b, as R07's was. Cost if wrong: an
    R03 glb diff in 4b.
15. M04's shoulder blocks and hip plates were trimmed at the source. Cost if
    wrong: two small M04 glb diffs.
16. R03's rejection went back to Task 2, preceded by a throwaway study of
    three directions. Cost if wrong: one extra owner round.
17. R03 was rebuilt as direction C, at C's measures. Cost if wrong: one more
    round.
18. The core sits in a helm grown just enough to hold it, not under the hood.
    Cost if wrong: the helm reshaped.
19. R03's module types are `r03_chassis`, `r03_helm`, `r03_engine`,
    `r03_wheel_front` and `r03_wheel_rear`. Cost if wrong: renames in the
    game-side plan.
20. The rework's captures are named `m2-bases-2r-*` and its evidence is a new
    section of `m2-bases-2.md`. Cost if wrong: renames.
21. R03's wheel radii are 0.45 m and 0.70 m, with hubs of 0.5 m and 0.75 m.
    Cost if wrong: the wheel types rebuilt.
22. The implementer's calls were accepted:
    - the core sits just ahead of the rear wheel cells;
    - the rear keep-clear is split into a tyre and a carrier cylinder;
    - `r03_helm` is a body type;
    - the rear wheel is two cells long.

    Cost if wrong: a rework round.
23. The front ball joints may sit inside the carrier's keep-clear volume (see
    "Carries"). Cost if wrong: a linkage exception in the game.
24. R03's size of 4.76 × 2.60 m was accepted, as a result of the 0.70 m rear
    wheels. Cost if wrong: smaller wheels in a later round.
25. The pods' flat fronts were folded into fix round 1. Cost if wrong: one
    extra modelling change.
26. The hood-length trade-off went to the owner, not to a blind round. Cost
    if wrong: a round delayed until the owner answered.
27. Round 3 read the owner's "carmageddon e mad-max" as low tight guards,
    slim rear guards and low side exhausts, with strict originality. Cost if
    wrong: one more round.
28. No fix wave in this session: the owner asked to hand off and stop, so the
    scripts are copied into the repository and the findings come here. Cost
    if wrong: the staff member runs the round instead of this session.

## This session's other plans

The order of work in `docs/scrap-arena/destructible-world-design.md` is:
1. cube structures;
2. chains on cubes;
3. speeds;
4. the proving city in cubes;
5. materials.

- **Speeds:** `docs/scrap-arena/speeds-plan.md` (`e3d4c79`). The owner
  approved it ("Sì, va bene") with subagent-driven execution. It has not
  started.
  - It runs after chains on cubes.
  - Read its section "Before Task 1: re-check after the chains plan" first.
    The chains plan it names was replaced by chains on cubes.
- **Proving city:** the design `docs/scrap-arena/proving-city-design.md` was
  approved ("Approvato", `48bdeba`).
  - Its status paragraph says the city is built in cubes, after the three
    steps before it.
  - The part 1 plan, `docs/scrap-arena/proving-city-1-plan.md` (`aac7bce`),
    is marked "Not run as written" (`44e4b77`). Its support rule and its
    measure-first step move into cubes part 1. The generator and the commands
    carry over.
  - Rewrite the plan for cubes when the city's turn comes.
- **Cube structures 1a** was run by another session. It is handed over
  separately in `docs/scrap-arena/cube-structures-1a-handoff.md`. Read that
  note for it.
- **Not scheduled:** the stage plans that bring R03, R07 and M04 into the
  game. They come from the machines design and are not in the order above.
  Where they go is the owner's call.

## Open questions for the owner

- **Push and pull requests.** The studio flow
  (`workspace/2026-12-28_studio/overview.md`) uses GitHub issues and pull
  requests to the game's parent branch, which needs a push. The standing
  rule is still "niente push". Ask before pushing or opening anything.
  **Superseded on 2026-12-28:** the owner lifted this rule; push the branch and
  open a pull request against `concept/scrap-arena`, see "Publishing" in
  `projects/scrap-arena/direction.md`.

## Who owns what

- **Uncommitted files in the main checkout are not this session's.** They
  include:
  - `docs/scrap-arena/module-catalog.md`, `module-combinations.md`,
    `representative-assembly-contracts.md`, `suspension-*`,
    `vehicle-loadout-*`, `weapon-test-kit.md`, `payload-test-kit.md`,
    `gimbal-blockout-review.md` and `vehicle-assembly-blockouts.md`;
  - `art/studies/module-catalog/` and `art/studies/vehicle-loadouts/`;
  - `workspace/2026-12-25_scrap-arena/suspension-bench/`, `media/` and
    `*.card.json`, and the changes to `overview.md` and
    `assembly-mechanics.md`;
  - `.serena/`.

  The cube session's note attributes some of them to this session, which is
  not the case, and this session does not know who owns them. Never stage,
  restore or overwrite them. Ask the owner who owns them.
- **Commit by exact path:** `git add -- <files>`, then
  `git commit -F - -- <files>`. The staged count is 0 before and after.
  Never commit `workspace/workspace.json` or `THIRD_PARTY_NOTICES.md`.
- **Blender and Godot.**
  - Two Blender windows are open on `weapon-test-kit` `.blend` files. They
    are another session's viewers; leave them open.
  - Before a Blender build or a Godot import, check that no Godot `--bench`,
    `--editor` or `--import` is running.
  - Never kill Godot or Blender by image name.
- **Nothing of this session is running.** No subagent, no Blender build and
  no game window.

## Checks

From `projects/scrap-arena/game/`, with `blender` for Blender 5.3's
`blender.exe` and `godot` for Godot 4.8's
`Godot_v4.8-stable_win64_console.exe`:

| Check | Command | Expected |
|---|---|---|
| Pipeline test | `blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py` | `base pipeline: PASS` |
| Verify a base | `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend`, the same for r07 and m04 | `verify r03: PASS` |
| Build a base | `blender -b --factory-startup -P ../art/r03/build_r03.py`; `-- --preview=<folder>` renders the uncut model and stops | — |
| Import | `godot --headless --path . --editor --quit` | a clean log |
| The agents' checks | `evidence/m2-bases-checks/README.md` | — |

Until I1 is fixed, judge each check by its last line, not by its exit status.

**Skills:**
- `superpowers:subagent-driven-development` (from the Claude plugin cache):
  `references/final-review.md`, `references/fix-loop.md`,
  `re-review-prompt.md` and `scripts/review-package`;
- `superpowers:requesting-code-review`;
- `superpowers:finishing-a-development-branch`;
- the project's `.claude/skills/feature-handoff`, which this note follows;
- `.claude/skills/3d-production-routing`, if the art changes.
