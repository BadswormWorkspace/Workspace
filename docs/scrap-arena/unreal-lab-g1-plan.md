# Unreal laboratory, gate G1: implementation plan

> **Status: carried out, 2027-01-01** (issue #370). The result, and what went
> differently from this text, is in the
> [README of G1](../../projects/scrap-arena/evidence/unreal-lab/g1/README.md).
> One line below proved wrong: the engine's own build tools do write some files
> in the engine's folder. The text below is the plan as it was approved.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** know, from a throwaway project, whether this PC builds and packages
Unreal 5.8.4 in C++, and whether Chaos Modular Vehicle drives a light machine
and survives losing its wheels.

**Architecture:** a small C++ project with no content of its own spawns a floor
and machines from the engine's basic shapes, plays one scripted scenario, writes
what every body did and quits. A checker that needs no Unreal reads those files
and says passed or failed. A script runs everything and never touches the
engine's folder.

**Tech stack:** Unreal Engine 5.8.4, C++, the ChaosModularVehicle plugin; Node 22
for the checker; PowerShell 7 for the runner.

**Spec:** [unreal-lab-design.md](unreal-lab-design.md), gate G1, and the
[inventory](../../projects/scrap-arena/evidence/unreal-lab/inventory.md).

**Why only G1:** its result decides whether physical driving uses the plugin or
our own forces, so the plans after it would be guesses. G2 (our rules) gets its
own plan next.

## Global constraints

- No build, cook, editor or packaged run outside a window agreed with otto.
- Nothing is written inside the engine's folder, and no engine setting changes:
  RefactorTactics uses the same installation.
- No `.uasset`, `.umap`, build or cache in Git. The project has no content, and
  it is built in `.superpowers/g1/`, which is ignored.
- The Godot game is not touched.
- The runner stops only the processes it started.
- Gate values (spec, *first values*): 50 removals of a wheel, one for each frame,
  no assertion, no crash, no body thrown.
- Our machine: 320 in mass, wheel radius 0.75 m, top speed 14 m/s, acceleration
  7 m/s² (`vehicle.tres`, `wheel.tres`).

## Review focus

Ways this could mislead us, each with the test that pins it:

1. A run that crashes early leaves half a file, and the checker reads it as a
   short, good run: `unfinished run fails` (Task 1).
2. A position becomes NaN, and every comparison with it is quietly false:
   `non-finite value fails` (Task 1).
3. The removals happen on fewer frames than asked, so the hard case is never
   tried: `removals not on consecutive frames fail` (Task 1).
4. The wheel leaves but its modules stay, and keep pushing the hull:
   `modules left behind fail` (Task 1).
5. The machine stops but trembles, because the plugin limits each wheel as if it
   carried 500 kg: `trembling at rest fails` (Task 1).

## Files

All under `projects/scrap-arena/evidence/unreal-lab/g1/`:

| File | Does |
|---|---|
| `check.mjs` | reads the folder of one run, says passed or why not |
| `check.test.mjs` | its tests, on files made in a temporary folder |
| `project/LabG1.uproject`, `project/Config/*.ini`, `project/Source/**` | the throwaway project |
| `run.ps1` | copies the project, builds, packages, runs, checks |
| `README.md` | how to run it; then the results |

---

### Task 1: The checker

**Files:** create `g1/check.mjs`; test `g1/check.test.mjs`.

**Interfaces, produced:**

- `checkRun(folder: string): { passed: boolean, failures: string[], figures: object }`
- Command: `node check.mjs <folder>` prints the failures and figures; exit code
  0 passed, 1 failed.
- It reads three files, all required:
  - `result.json`: `{ scenario: "drive"|"remove"|"burst", mass_kg, finished: true,
    removed_components, removed_modules, removal_frames: number[] }`
  - `frames.csv`, header
    `frame,time_s,phase,body,x_m,y_m,z_m,speed_mps`; `phase` is `settle`, `go`,
    `brake`, `limp`; `body` is `v0` for a hull, `v0.w2` for a wheel
  - `game.log` (an empty file for Shipping, which writes none)

**Limits, as named constants at the top of the file (first values):**

| Constant | Value | Applies to |
|---|---|---|
| `MIN_DISTANCE_M` | 10 | `drive`, x covered in `go` |
| `MAX_DRIFT_SHARE` | 0.05 | `drive`, largest y from the start over the x covered |
| `STOP_SPEED`, `STOP_SECONDS` | 0.1 m/s, 5 s | `drive`, from the first `brake` frame |
| `REST_SPEED` | 0.05 m/s | `drive`, largest speed in the last second |
| `REMOVALS`, `MODULES_PER_WHEEL` | 50, 2 | `remove` (a wheel and its suspension) |
| `THROWN_SPEED`, `THROWN_HEIGHT_M` | 25 m/s, 3 m | every body of `remove`; height above its own first frame |

- [ ] **Step 1: Write the failing tests.** A helper `writeRun({ result, frames, log })`
  writes a good run with the overrides given, in `fs.mkdtempSync`. Each test
  asserts `passed` and, when false, that one failure matches:

| Test | Change to a good run | Failure matches |
|---|---|---|
| `good drive passes` | none | |
| `good removal passes` | none, `remove` | |
| `missing file fails` | no `game.log` | `/game\.log/` |
| `unfinished run fails` | `finished: false`; and again with the field absent | `/finish/` |
| `non-finite value fails` | one `x_m` is `nan`; and again `-nan(ind)` | `/not a number/` |
| `assertion in the log fails` | each of `Ensure condition failed`, `Assertion failed`, `Fatal error`, `Unhandled Exception` | `/log/` |
| `drifting fails` | y reaches 6% of x | `/drift/` |
| `standing still fails` | x covers 1 m | `/distance/` |
| `not stopping fails` | 0.5 m/s through `brake` | `/stop/` |
| `trembling at rest fails` | stops, then 0.08 m/s on alternate frames in the last second | `/rest/` |
| `too few removals fail` | 49 | `/removals/` |
| `removals not on consecutive frames fail` | two removals share a frame | `/consecutive/` |
| `modules left behind fail` | `removed_modules: 99` | `/modules/` |
| `thrown body fails` | one wheel at 26 m/s; and again one 3.1 m higher | `/thrown/` |
| `burst reports only` | `burst` with a fast body passes; with an assertion in the log it fails | `/log/` |

- [ ] **Step 2:** run `node --test "projects/scrap-arena/evidence/unreal-lab/g1/*.test.mjs"`.
  Expected: it fails, `check.mjs` is not found.
- [ ] **Step 3:** write `check.mjs`. `figures` holds the distance, drift share,
  seconds to stop, rest speed, top speed, and the fastest and highest body, so a
  failed run is still worth reading.
- [ ] **Step 4:** run the same command. Expected: every test passes.
- [ ] **Step 5:** commit, `Check a run of the Unreal laboratory's first gate (#370)`.

### Task 2: The throwaway project

**Files:** create `g1/project/`:
`LabG1.uproject`, `Config/DefaultEngine.ini`, `Config/DefaultGame.ini`,
`Source/LabG1.Target.cs`, `Source/LabG1Editor.Target.cs`,
`Source/LabG1/LabG1.Build.cs`, `LabG1.cpp`, `LabG1Vehicle.h/.cpp`,
`LabG1GameMode.h/.cpp`.

**Interfaces:**

- Consumes: the file formats of Task 1.
- Produces: a program that takes
  `-G1Scenario=drive|remove|burst -G1Out=<absolute folder> -G1Mass=<kg>`
  and optionally `-G1Torque=`, `-G1Spring=`, `-G1Shot=<png>`. It writes
  `result.json` and `frames.csv` and ends with exit code 0; 2 on a wrong option.

**Settings that are decided:**

- `.uproject`: engine association `5.8`; plugin `ChaosModularVehicle` on.
- Targets: `BuildSettingsVersion.V7`, `EngineIncludeOrderVersion.Unreal5_8`, as in
  the engine's `TP_Blank` template.
- Modules: Core, CoreUObject, Engine, Chaos, PhysicsCore, ChaosVehiclesCore,
  ChaosModularVehicle, ChaosModularVehicleEngine, Json.
- Map `/Engine/Maps/Entry`, game mode `ALabG1GameMode`; `/Engine/BasicShapes` in
  the folders always cooked. Lumen, Nanite and virtual shadow maps off.
- `[/Script/Engine.PhysicsSettings]`: `bTickPhysicsAsync=False`,
  `AsyncFixedTimeStepSize=0.016667`. The runner turns the first on for the second
  series.

**`ALabG1Vehicle : public AModularVehicleClusterPawn`**

- Hull: a cube mesh, 6 x 3 x 1 m, attached to the cluster union. Wheels:
  cylinders of radius 0.75 m, attached to the hull at x ±2.25 m, y ±1.5 m. Each
  wheel mesh carries a `UVehicleSimSuspensionComponent`, and that one a
  `UVehicleSimWheelComponent` (`WheelRadius` 75, `AxisType` X, steering on the
  front pair). The plugin removes the modules *under* a detached mesh, so this
  order matters.
- On the hull: one `UVehicleSimEngineComponent` and one
  `UVehicleSimTransmissionComponent`, plugin defaults except `-G1Torque`.
- Mass: each wheel 4.375, the hull the rest of `-G1Mass` (320 by default), set on
  each mesh's body.
- `bRequiresControllerForInputs = false`; inputs by `SetInput` with `Throttle`,
  `Brake`, `Steering`.
- `void Drive(double Throttle, double Brake)`
- `bool DetachWheel(int32 Index)`: `RemoveComponentFromCluster` on that mesh, then
  it is detached from the hull and simulates on its own. False when already gone.
- `int32 RemovedModules`: counted from `OnModuleRemovedNativeEvent`.

**`ALabG1GameMode`** spawns a floor of 400 x 400 m and plays, at 60 frames a
second:

| Scenario | What happens |
|---|---|
| `drive` | one machine: settle 2 s, full throttle 5 s, full brake 6 s |
| `remove` | 13 machines, 12 m apart: settle 2 s, go 3 s, then one wheel lost for each frame for 50 frames, machine after machine, then `limp` 5 s with the throttle on |
| `burst` | one machine loses its four wheels on one frame; a second loses one and gets a new one on the same frame; `limp` 5 s. Informative |

It writes `finished: true` last, after `frames.csv` is closed.

- [ ] **Step 1:** write the files. There is no local test before the window; the
  checker of Task 1 is this task's test, and it runs in Task 4.
- [ ] **Step 2:** check every plugin name used against the headers in
  `<UE>/Engine/Plugins/Experimental/ChaosModularVehicle/Source`, by searching for
  each one. Expected: every name is found.
- [ ] **Step 3:** `git status --short` shows only text files. Commit,
  `Add the throwaway project of the Unreal laboratory's first gate (#370)`.

### Task 3: The runner

**Files:** create `g1/run.ps1`, `g1/README.md`.

**Interfaces:**

- Consumes: `check.mjs` (Task 1), the options of the program (Task 2).
- Produces: `run.ps1 [-Engine <folder of UE_5.8>] [-Stage all|build|package|play]
  [-ShowOnly] [-CapMinutes 60]`; results in
  `.superpowers/g1/results/<date-time>/<run>/`, and a `summary.md` there.

**What it does, in order:**

1. Refuses to start when the engine is not 5.8.4 (`Build.version`), when Godot,
   Blender or Unreal is running, or when the C and D drives have less than 30 GB
   free each.
2. Copies `project/` to `.superpowers/g1/p/`, a short path, since Windows limits
   the length of paths. Makes `.superpowers/.gitignore` with `*` when missing.
3. Sets `UE-LocalDataCachePath` to `.superpowers/g1/ddc`, for its own processes.
4. Build: `Build.bat LabG1Editor Win64 Development -Project=<p>/LabG1.uproject`.
5. Package, twice, with `-clientconfig=Development` and `=Shipping`:
   `RunUAT.bat BuildCookRun -project=... -platform=Win64 -build -cook -stage -pak
   -archive -archivedirectory=<a>/<config> -nocompileeditor -unattended -utf8output`.
6. Play. Every physics run has `-nullrhi -unattended -UseFixedTimeStep -FPS=60`:

| Run | Build | Scenario | Mass | Physics tick | Counts for the gate |
|---|---|---|---|---|---|
| `drive`, `remove` | Development | same | 320 | with the frame | yes |
| `drive-async`, `remove-async` | Development | same | 320 | async, fixed step | yes, as the alternative |
| `drive-heavy` | Development | `drive` | 2000 | with the frame | no: shows the 500 kg limit |
| `burst` | Development | `burst` | 320 | with the frame | no |
| `ship-drive`, `ship-remove` | Shipping | same | 320 | with the frame | yes |
| `seen` | Development, drawn at 1600 x 900 | `drive` | 320 | with the frame | no: one picture |

7. Runs the checker on each, writes `summary.md` with the exit codes, the figures
   and the minutes taken by build, each package and the runs.

At the time cap it stops its own process tree, and says what is missing.

- [ ] **Step 1:** write both files.
- [ ] **Step 2:** run `./projects/scrap-arena/evidence/unreal-lab/g1/run.ps1 -ShowOnly`.
  Expected: every command is printed, none points inside the engine's folder as
  an output, and no process starts.
- [ ] **Step 3:** commit, `Add the runner of the Unreal laboratory's first gate (#370)`.

### Task 4: The window

- [ ] **Step 1:** ask otto for a window: at most 60 minutes, processor and disk
  fully used, about 30 GB, no one else measuring.
- [ ] **Step 2:** on the go, `run.ps1 -Stage build`. A compile error in our code is
  fixed and built again. An error from the engine or the compiler stops the
  window: it is a finding.
- [ ] **Step 3:** `run.ps1 -Stage package`, then `-Stage play`.
- [ ] **Step 4:** when `drive` fails only for lack of power or for the springs, at
  most three more tries with `-G1Torque` and `-G1Spring`, each one kept. Nothing
  else is tuned, and the limits of Task 1 do not move.
- [ ] **Step 5:** tell otto the machine is free, whatever the result.

### Task 5: The verdict

- [ ] **Step 1:** write the results in `g1/README.md`: every run with its figures,
  the minutes taken, the log lines of every assertion, and what was not tried.
- [ ] **Step 2:** decide by this table, and write which row applied:

| What happened | G1 | What follows |
|---|---|---|
| Both packages made; `drive` and `remove` pass, in either physics tick; both Shipping runs pass | passed | physical wheels use the plugin |
| Both packages made; the plugin fails `drive` or `remove` | passed for the ground, failed for the plugin | physical driving uses our own forces; `ScrapLabModular` is dropped, as the design says |
| A package cannot be made | failed | the work stops; report to the owner |

- [ ] **Step 3:** correct the inventory where the runs prove it wrong, above all the
  two rows marked "to be tested". The motor module is not used here, so its row
  stays as it is.
- [ ] **Step 4:** put the picture in the asset store, commit the text, tell the
  owner, and write the plan for G2.
