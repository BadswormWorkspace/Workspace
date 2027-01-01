# Scrap Arena in Unreal: the first scene to see and hear

**A proposal on paper, not approved.** Issue
[#485](https://github.com/BadswormWorkspace/Workspace/issues/485), by dante, 2027-01-01. The owner
asked to see and hear a first playable scene in Unreal. Nothing was run, rendered or built to write
this, and nothing starts from it: every start of Unreal needs its own yes from the owner and the
producer's go. A video game only.

## In short

- **About 60 seconds in the Badlands:** the player drives the grey vehicle with a recovered cannon on
  it, hears it fire, and cuts the turret off a tank that stands still.
- **The play exists already as plain boxes.** What is missing is all that one sees and hears: the real
  shapes, the materials, the place, the sound, the effects and the HUD.
- **The first thing to try is one real part brought into Unreal by a script.** It has never been done,
  and most of the rest waits for it.
- **No building falls in it, and no enemy drives.** Neither is right in the packaged game yet
  ([#471](https://github.com/BadswormWorkspace/Workspace/pull/471)).

## The minute

Times are what the scene aims at, not measures.

| Seconds | The player | Sees | Hears |
|---|---|---|---|
| 0 to 10 | looks round, sets off | the vehicle from behind, the place, its light | wind, the engine |
| 10 to 25 | drives to the tank | ground and dust under the wheels | the engine under load |
| 25 to 45 | fires at the ring under the turret | flash, smoke, broken cubes, the turret coming off | the shot, the blast, metal |
| 45 to 60 | drives close and collects it | the part taken, the HUD saying so | the scene going quiet |

**Why the vehicle starts with the cannon.** The sounds the owner chose are the tank's: shot B, blast
E, engine B, tracks B. The vehicle's own gun has no sound yet (#417). With the heavy cannon mounted,
the vehicle fires the gun those sounds were made for. The trial can already start that way. Driving
the tank instead needs tracks, which are not made in Unreal.

**If the tank's core goes first,** the turret can no longer be cut off: the scene says so and starts
again with `Enter`. To avoid pulling the player there, the core is not marked.

**Left out:** the falling building, several vehicles, the garage, enemies that move or shoot, tracks,
the laptop.

## What there is, and what is missing

| | There is | Missing | Who |
|---|---|---|---|
| Play | driving, firing, cutting off and collecting, in the trial (#411, #429) | a start and an end for this scene | dante |
| Shapes | both machines, cut into one piece for each cube, in the asset store | bringing them into Unreal; drawing and removing their cubes one by one | dante, with silas and mira |
| Materials | the greys by slot and no amber, recommended in the [review](certified-machines-restyle.md) | the materials in Unreal; what an uncovered cube looks like | mira, silas |
| Place and light | a flat yard, a sun and a sky | the ground, a few rocks or wrecks, the Badlands' light | silas, mira |
| Sound | the tank's four, chosen as files; impacts, debris and steel from the Godot game | playing them in Unreal; the vehicle's engine, wheels, wind, collecting | teo |
| Effects | Godot's, as a model of what they must do | all of them, made again | teo |
| HUD | rows of text for testing | the few things this minute needs | lena |
| Budget | readings of the Godot game on the PC | any limit for Unreal | silas |

## What is heard and seen, by event

From teo's answer. All proposed: the files were chosen by listening to them, never inside a game, so
their level and distance are judged in Unreal. The files are in the asset store, never on GitHub.

| Event | Sound | Effect, in the order they are made |
|---|---|---|
| The cannon fires | shot B, its three takes in turn | first: flash and smoke that do not hide the target, and the recoil of barrel, hull and camera, which is part of the shot |
| The shell lands on the tank | blast E, two takes; `impact_steel_*` | second: the blast, sparks, the cubes that fly off |
| It lands on the ground | blast E; `impact_concrete_*` | the same, with dust |
| Cubes break | `debris_*` | with the blast |
| The turret comes off, then lands | `steel_bend_*`, then `steel_crash_*`; picked for the steel of buildings, to be heard again here | third: dust where it falls |
| The vehicle drives | **to decide**, see below; the wheels on the ground are **missing** | fourth: dust under the wheels |
| The tank stands there | engine B idling, low | none |
| The turret is collected | **missing**: a short mechanical catch | the HUD's line |
| The place | **missing**: wind | none |

Tracks B are not used: nothing on tracks moves. Nobody has looked for the missing ones yet.

## What is on the screen

From lena's answer on [#487](https://github.com/BadswormWorkspace/Workspace/pull/487), proposed.

| In | What it shows |
|---|---|
| Keys, one line | `WASD drive · Mouse aim · Left fire · Middle look round · M sound` |
| Sound, top right | `M  Sound: off / on`: the game starts muted |
| Objective, one line | `Cut off the tank's turret`, then `Collect the turret`. New, for this scene only |
| Crosshair | the normal one, and the out-of-reach shape where the gun cannot reach the tank |
| Machine | the core's bar and its number |
| Weapon | `HEAVY CANNON`, with a bar that fills between shots, then `ready` |
| The part taken | a diamond with its name on the turret, then `Turret recovered` for 3 s; `Scrap +N` if it broke |
| End | `Done · Enter to play again` |

Out: everything else of the HUD, the mark on the enemy's core included.

## In which order

Each step ends with something to look at, and the work can stop after any of them.

| | Step | It needs | It is done when |
|---|---|---|---|
| 1 | **Nothing is sent to Epic.** One short start, by itself | #471, a go | the check in `run.ps1` finds nothing sent |
| 2 | **One real part, then both machines.** Stop point | 1 | one command brings them in, with no file on GitHub; the slot names are still there; a hit removes the same cubes as with plain boxes |
| 3 | **Materials, place and light** | 2 | from the player's camera the vehicle, the tank and a recovered part can be told apart |
| 4 | **Sound and effects** | 1 for the sound; 2 for where the effects go | each event of the minute is seen and heard when it happens |
| 5 | **HUD** | 1 | the texts are read at 1600 x 900 and hide nothing |
| 6 | **The packaged scene.** Stop point | 2 to 5 | the checks below pass; then the owner plays it |

**On paper, before any window:** the list of materials by slot, the list of sounds by event, the HUD's
drawing and the limits. They can go on side by side.

## When it is right

Written before any run. The limit for the frames is the trial's own; whether it holds for this scene
is silas's to confirm.

- A person who has not seen it plays it to the end without help, in about a minute.
- That person can say, without being told, which machine is theirs and when the turret came off.
- At least 95 frames in 100 within 16.7 ms on the PC, packaged, at 1600 x 900, in three runs.
- With the sound on, no event of the minute is silent. The game starts muted, as the owner decided, so
  the screen says which key turns the sound on.
- Nothing was sent to Epic.

## Not known yet

- **Whether the real shapes come in well,** and what they cost once they can lose cubes. Files read in
  Godot were never opened in Unreal. If each cube's piece has to be drawn by itself it may be too
  slow: nobody has tried.
- **What realistic light and materials cost.** The trial's figures are of plain boxes, with no dust,
  sound or finished materials.
- **Why a building falls wrongly only in the packaged game.** This scene has loose pieces too: the
  turret that comes off has to be looked at in the package, not only in the editor.
- **Whether the two lines that stop sending to Epic work.** Step 1 tells.
- **The two restyled variants do not exist.** The scene can put the greys on the models as they are,
  but on the tank the stripes share a material with lights and latches, so the amber may not come off
  by itself.
- **How long it takes.** Nothing of this kind was measured. What was: a package is made in about two
  minutes, and a changed line can be played after 14.2 to 15.6 seconds.

## To decide

For the owner, after the parts below are confirmed.

1. **It comes before its turn.** The approved plan of the move (#430) has real shapes in stage 0, but
   sound and effects in stage 6 and the look in stage 7, after buildings, garage and enemies. This
   scene takes a small part of both earlier. dante's advice is yes: the owner sees and hears the game
   sooner, and the biggest doubt about the models is met first. It does not replace those stages.
2. **The vehicle with the cannon, or the tank.** dante advises the vehicle, for the reason above.

3. **The vehicle's engine.** Engine B is a heavy tank's, and on a vehicle with four wheels it would say
   "tank" (teo). teo advises the truck engine made for version C, `tank_c_idle` and `tank_c_load`
   (#361), from a library whose files may be used in the game and not published. The owner did not
   choose it for the tank, and has not been asked about the vehicle. Until then, engine B, and said
   to be provisional.

## Who confirms what

| Who | What is asked | Answer |
|---|---|---|
| lena | the HUD for this minute only, and what stays out | **confirmed**, 2027-01-01, on #487 |
| teo | sounds and effects by event; what is still missing | **confirmed**, 2027-01-01, in a message to dante |
| mira | which version of the two machines, and the materials by slot | waiting |
| silas | the way in for the models, the place and light, and which limits hold | waiting |
| quinn | the checks above, and how they are measured | waiting |
