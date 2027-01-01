# Unreal trial, window 1: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the vehicle of Scrap Arena drives around a yard in Unreal by the
game's own formula, and a script proves that it drives as it does in Godot.

**Architecture:** the game's rules are rewritten once in plain C++ that knows
nothing of Unreal. Their numbers are exported from the game's files, never typed.
A small Unreal module shows the vehicle, moves it and plays scripted scenarios.
The Godot game plays the same scenarios without a window, and one checker
measures both.

**Tech stack:** Unreal Engine 5.8.4, C++20, MSVC; Node 22 for the exporter and
the checker; Godot 4.8 without a window for the reference; PowerShell 7.

**Spec:** [unreal-trial-proposal.md](unreal-trial-proposal.md), window 1 and
criteria 2 to 5. The owner chose option A on 2027-01-01 (issue #398).

## Global constraints

- Nothing is compiled or started before otto says go. Window: 60 minutes at most.
- Everything is built in `.superpowers/trial/`, which Git ignores. No `.uasset`,
  `.umap`, build or cache in Git. Nothing is written by hand in the engine.
- The Godot game is read at commit `285d703` and not changed: it is copied first.
- The runner stops only the processes it started.
- Limits, fixed before the first run: 10% of Godot's figure, or 1 degree, 0.1 m
  or 0.05 s where that is larger; still means under 0.05 m/s for 10 s.
- **Code that cannot be compiled yet cannot be seen to fail first.** The
  JavaScript is written test first. The C++ has its tests written with it, and
  they run first thing in the window.

## Review focus

- A wheel lost while driving, not only at rest: the vehicle pulls from that frame.
- All four wheels lost: it drops on its hull and stops, without an error.
- A machine slower than 60 frames a second: the vehicle covers the same ground.
- Driving into a wall: it slides along it and is not pushed through.
- A run that stops half way is a failure, never a pass.

## Files

All under `projects/scrap-arena/unreal-lab/`:

| File | For |
|---|---|
| `scenarios.json` | the inputs, frame by frame, played by both games |
| `tools/export-rules.mjs` | the game's data and constants to `GameData.h` |
| `tools/check.mjs` | measures a run, compares it with Godot's |
| `tools/reference.gd` | plays the scenarios in the copy of the Godot game |
| `tools/test/*.test.mjs` | tests of the two Node tools |
| `project/Source/ScrapTrial/Rules/` | the rules, plain C++: `Types.h`, `GameData.h` (exported), `Robot`, `Driving` |
| `rules-test/main.cpp` | the tests of the rules, a program of its own |
| `project/Source/ScrapTrial/` | the Unreal side: vehicle, debris, yard, screen text, game mode |
| `run.ps1` | `rules`, `reference`, `build`, `try`, `play` |

## Tasks

A ticked step has been run. Tasks 3 and 4 are written and wait for the window.

### Task 1: the numbers

- [x] Test `parseValue` on every kind of value the game's files hold, and
  `parseConstants` on `deg_to_rad(34.0)` and plain numbers; see them fail.
- [x] `exportHeader(read: (path) => string, scenarios): string`. An unknown value
  or a missing constant stops the export.
- [x] `node tools/export-rules.mjs` writes `GameData.h` from commit `285d703`;
  `--check` fails when the file in Git is not what the game gives.

### Task 2: the measure

- [x] Test `figures(frames)` and `compare(run, reference)` on made-up drives with
  a known answer: 14 m/s in 2 s, 4.45 m to stop, a left turn is positive, a run
  cut short fails, a drift of 0.06 m/s is not still.
- [x] `node tools/check.mjs <run folder> <reference folder> <scenario>` prints
  `{passed, failures, figures, reference}`.

### Task 3: the rules

- [ ] `Robot(const std::vector<Placement>&)`, `Damage(part, cell, amount)`,
  `Destroy(part)`, `LoseSide(side)`, `Motion()`: as `robot_module.gd`,
  `robot_graph.gd`, `robot_body.gd`, `side_pull.gd` and `wheel_motion.gd`.
- [ ] `CarHandling::Step` as `car_handling.gd`; `Driving` joins the two.
- [ ] Tests: 320 kg and 14 m/s whole; a wheel breaks at its first cube and the
  rest falls; nothing pulls with a wheel left on each side; the pull is equal and
  opposite on the two sides; 11.65 m/s with the heavy cannon; a part under 60%
  stops, under 25% goes, and takes down what stood on it; then every scenario
  within 5 cm and half a degree of Godot's own run.

### Task 4: the Unreal side

- [ ] The vehicle steps at 60 Hz whatever the frame rate, and is drawn between two
  steps. It sweeps its box and slides along walls.
- [ ] What comes off becomes a Chaos body with the speed the game gives it.
- [ ] Keys: W A S D and the mouse as in the game; 1 and 2 lose the wheels of the
  left and right side; 3 puts the heavy cannon on or off; R starts again.
- [ ] `-TrialScenario= -TrialOut=` plays one scenario, writes `frames.csv` and
  `result.json` and quits with code 0; code 2 for a wrong option.

### Task 5: the runner

- [x] `run.ps1 -ShowOnly` prints every command and starts nothing.

## The window

| | Minutes, at most |
|---|---|
| tests of the rules, reference from Godot | 5 |
| build, with the corrections it asks for | 30 |
| scripted runs and their check | 10 |
| a screenshot, a short drive, notes | 15 |

**It has succeeded** when every scenario passes the checker and the vehicle can be
driven by hand. If the build does not pass in its time, the window ends and the
errors are reported.

**Not in this window:** our own wheel forces and the suspension (window 2); aiming,
shooting, the siege tank, collecting, slots (window 3). Loose parts do not stop
the vehicle yet, and the yard is flat.
