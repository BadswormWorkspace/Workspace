# Scrap Arena in Unreal: the trial

A video game, and a trial of one round of it in Unreal 5.8 (issue #398). What it
is for, its limits and its windows are in the
[proposal](../../../docs/scrap-arena/unreal-trial-proposal.md). It does not choose
the game's engine: the game is the Godot one, and nothing here changes it.

**State: the vehicle drives in Unreal in two ways, both checked by script:** by the
game's formula ([window 1](../../../docs/scrap-arena/unreal-trial-window-1-plan.md)) and
by forces on a Chaos body ([window 2](../../../docs/scrap-arena/unreal-trial-window-2.md)).
Nobody has driven it by hand yet.

## What is here

- `project/`: the Unreal project, source and settings only. The rules in
  `Source/ScrapTrial/Rules/` are plain C++ and know nothing of Unreal;
  `GameData.h` is exported from the game's files, never edited.
- `rules-test/`: the tests of those rules, a small program of its own.
- `scenarios.json`: what the scripted runs do. Godot and Unreal play the same.
- `tools/`: the exporter, the checker and what plays the scenarios in Godot.
- `run.ps1`: everything above, in order. It explains its stages at the top.

No model, sound, picture or Unreal content is in Git. Everything is built in
`.superpowers/trial/`, which Git ignores.

## Commands

    node --test tools/test/*.test.mjs            # the tools, at any time
    node tools/export-rules.mjs                  # after changing scenarios.json
    pwsh run.ps1 -ShowOnly                       # what it would do
    pwsh run.ps1                                 # only in an agreed window
    pwsh run.ps1 -Drive forces                   # only one way of driving
    pwsh run.ps1 -Stage play                     # the yard, by hand; F changes the way

## Not like the game yet

- The ground is flat. The body leans only when driven by forces.
- Loose parts do not stop the vehicle, and it does not ram.
- The turret does not aim and nothing shoots.
- Parts are plain cubes in the game's colors.
