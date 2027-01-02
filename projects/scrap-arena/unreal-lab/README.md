# Scrap Arena in Unreal: the trial

A video game, and a trial of one round of it in Unreal 5.8 (issue #398). What it
is for, its limits and its windows are in the
[proposal](../../../docs/scrap-arena/unreal-trial-proposal.md). The owner has since
chosen Unreal for the game (pull request #423): this stays a trial, and the Godot
game stays the reference. Nothing here changes it.

**State: one round can be played.** Drive, cut the cannon off a tank that stands still,
collect it, mount it, drive heavier, destroy the tank. A script plays it from start to
end; no person has yet. Driving is by forces or by the game's formula; the owner has
driven it and accepted it with one side's wheels lost. Window by window:
[1](../../../docs/scrap-arena/unreal-trial-window-1-plan.md),
[2](../../../docs/scrap-arena/unreal-trial-window-2.md),
[3](../../../docs/scrap-arena/unreal-trial-window-3.md),
[4](../../../docs/scrap-arena/unreal-trial-window-4.md): a building that comes
down when its supports are shot away,
[5](../../../docs/scrap-arena/unreal-trial-window-5.md): the packaged game, smooth with that
building and with 16 vehicles, though neither scene is right yet.

## What is here

- `project/`: the Unreal project, source and settings only. The rules in
  `Source/ScrapTrial/Rules/` are plain C++ and know nothing of Unreal;
  `GameData.h` and `PieceData.h` are exported from the game's files, never edited.
- `rules-test/`: the tests of those rules, small programs of their own: `main.cpp`
  compares with the Godot game, `building.cpp`, `crowd-scene.cpp`, `two-machines.cpp`,
  `first-scene.cpp`, `turret-recovery.cpp` and `gunner-seat.cpp` need nothing else.
- `Rules/FirstScene.h`: what the first playable scene waits for, and what it tells the HUD, the sounds
  and the effects (issue #485).
- `Rules/TurretRecovery.h`: which loose piece that scene asks for, and whether the vehicle is near
  enough to take it (issue #545).
- `Rules/GunnerSeat.h`: where the eye is in the gunner's seat, and how the crosshair stays on its point
  when the view changes (issue #338).
- `ScrapFirstScene.h`: that scene in the world: what happens there is told to those two. `ScrapFirstRun.h`
  plays it by itself, and `ScrapHud.cpp` writes its lines.
- `kit-cubes.json`: which cubes the pieces of a building have. Written by
  `tools/read-kit.mjs` from the game's models, which are not in Git.
- `scenarios.json`: what the scripted runs do. Godot and Unreal play the same, except
  the round, the building that falls, the many vehicles and both machines with their real
  shapes, which are only here and are written in `ScrapRound.cpp`, `ScrapDemolition.cpp`,
  `ScrapCrowd.cpp` and `ScrapMachineScene.cpp`.
- `tools/`: the exporter, the checker, what plays the scenarios in Godot, what records
  the load of the machine and says which timed runs count, what makes the cubes' material
  for the packaged game, and what brings in the real shapes, compares them with their source
  and judges the scene with both machines.
- `run.ps1`: everything above, in order. It explains its stages at the top.
- **Nothing is sent to Epic**: `project/Config/DefaultEditorSettings.ini` switches off crash reports
  and usage statistics, and `tools/check-sending.mjs` stops `run.ps1` if something was sent all the
  same, or if the sending program started and left no log. While packaging this second part cannot be
  told: Epic's tools start the editor, and the step's log does not say it. Seen to work
  for the statistics; not for crash reports, since nothing crashed.

No model, sound, picture or Unreal content is in Git. Everything is built in
`.superpowers/trial-4/`, which Git ignores.

## Commands

    node --test tools/test/*.test.mjs            # the tools, at any time
    node tools/export-rules.mjs                  # after changing scenarios.json
    pwsh run.ps1 -ShowOnly                       # what it would do
    node tools/export-pieces.mjs                 # after changing kit-cubes.json
    pwsh run.ps1                                 # the building; only in an agreed window
    pwsh run.ps1 -Stage quiet                    # is the machine quiet enough to measure?
    pwsh run.ps1 -Stage nudge                    # does a tiny push change the building's fall?
    pwsh run.ps1 -Stage model                    # the real heavy cannon in place of its boxes
    pwsh run.ps1 -Stage machines                 # both whole machines with their real shapes
    pwsh run.ps1 -Stage machines-rules           # only the tests of that scene, without Unreal
    pwsh run.ps1 -Stage first-scene-rules        # only the tests of the first scene's rules
    pwsh run.ps1 -Stage first-scene              # that scene plays itself, lost and then won
    pwsh run.ps1 -Stage play -First -Shapes      # the same by hand, with the real shapes
    pwsh run.ps1 -Stage play -First              # the same by hand
    pwsh run.ps1 -Stage package                  # the packaged game, in .superpowers/trial-4/
    pwsh run.ps1 -Stage crowd -Packaged          # many vehicles at once, timed, in that game
    pwsh run.ps1 -Stage all                      # driving and the round, against Godot
    pwsh run.ps1 -Stage all -Drive forces        # only one way of driving
    pwsh run.ps1 -Stage seen -Only round         # the round in a window, with pictures
    pwsh run.ps1 -Stage play                     # the yard, by hand; F changes the way, -Cannon mounts it

## The first scene

Cut the tank's turret off and collect it, then `Enter` plays again. It fails when the tank's core goes
first or the turret breaks. Keys: `WASD`, the mouse, `Q` for the gunner's seat and back, `M` for the sound, `Enter`, `Esc`; the trial's others
do nothing there. The turret is collected from 2.5 m, as in the game. On 2027-01-02 the script did it with 4 cm
to spare, the turret still on the tank. No person has tried it yet.
Where it cannot be reached there is no way on but `Esc`.

- **Effects:** a flash at the muzzle, dust where a shell meets the ground and where the turret lands,
  and dust, sparks and bits of steel as it comes off. Made
  of plain shapes, with teo's first values (`Rules/Show.h`). Nothing follows a real explosion.
- **Sounds:** off until `M`. They are read as the game starts from the asset store, beside the main checkout
  or in `BADSWORM_ASSETS`, and never come into the project. Without them the scene is silent and has no `M` line.
- **The gunner's seat** (issue #338): the eye is 1 m to the left of the turret's axis and 1 m over the machine,
  by [the approved design](../../../docs/scrap-arena/first-person-design.md). Its edges are four plain bars drawn
  on the screen, until there is a model. Not here: looking round, the mark of where the nose points, the arc of a
  hit, and keeping the choice for the next time the game starts.
- **Real shapes:** `-Shapes` draws both machines with theirs, in mira's colours. The core has none and stays
  cubes. What shots and bodies meet are still the boxes.

## Not like the game yet

- The ground is flat. The body leans only when driven by forces.
- Loose parts do not stop the vehicle, and it does not ram.
- The tank stands still and does not shoot.
- The workshop is a list of text, without undo.
- Parts are plain cubes in the game's colors. `-Stage model` tried a real shape on the tank's
  cannon. `-Stage machines` is written to draw both machines and what comes off them with theirs,
  and has not been played yet. The core has no shape and stays cubes.
