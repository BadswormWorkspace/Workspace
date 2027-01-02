# Scrap Arena in Unreal: the first scene to see and hear

**Approved by the owner on paper, 2027-01-01,** with the [three choices](#decided-by-the-owner) below.
Issue [#485](https://github.com/BadswormWorkspace/Workspace/issues/485), by dante, 2027-01-01, brought up to date on 2027-01-02. The owner
asked to see and hear a first playable scene in Unreal. Nothing was run, rendered or built to first write
this, and nothing starts from it: every start of Unreal needs its own yes from the owner and the
producer's go. A video game only.

**What changed after the approval** is a proposal until the owner or the colleague named says yes: the
words of the [two ways it goes wrong](#when-it-goes-wrong), and [the turret that stays on the
hull](#a-turret-that-stays-on-the-hull).

## In short

- **About 60 seconds in the Badlands:** the player drives the grey vehicle with a recovered cannon on
  it, hears it fire, and cuts the turret off a tank that stands still.
- **The play exists already as plain boxes.** What is missing is all that one sees and hears: the real
  shapes, the materials, the place, the sound, the effects and the HUD.
- **Both machines have been drawn in Unreal with their real shapes,** on 2027-01-02, brought in by a
  script ([#496](https://github.com/BadswormWorkspace/Workspace/pull/496)). Three of the four criteria
  hold. The fourth does not: the turret that was cut off moved 85.93 cm, not 1 m, and stayed on the
  tank's hull.
- **The tank's shapes will change.** The owner asked for more detail and a tidier geometry on the tank and
  its turret ([#517](https://github.com/BadswormWorkspace/Workspace/issues/517)).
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

**Two things rex worked out on paper** for the yard
([#498](https://github.com/BadswormWorkspace/Workspace/pull/498)); dante did the sums again on the
trial's rules, and nothing was played:

- **The player has to fire from far enough.** The cannon points down 10 degrees at most. Between the
  middles of the two machines, face to face on flat ground, it takes about **11 m** to aim at the top
  edge of the ring under the turret, and about **14 m** to aim at the whole height of it. rex proposes
  to fire from 14 to 22 m. The out-of-reach crosshair is what tells the player.
  The sum: the muzzle is 3.25 m up and 2.95 m ahead of the vehicle's middle; the ring goes from 1.5 to
  2 m up, and its front is 1 m ahead of the tank's middle. Going down 1.25 m at 10 degrees takes 7.1 m,
  and 1.75 m takes 9.9 m: 11.0 and 13.9 m in all.
- **The minute may be much shorter.** The drive is about 50 m in rex's yard, and may take less than
  10 s: with the cannon the vehicle reached 11.67 m/s in window 2 of the trial, against 11.65 by the rules
  ([#398](https://github.com/BadswormWorkspace/Workspace/issues/398)). The turret comes off when 10 of
  the ring's 12 cubes are gone. Three shells, 1.5 s apart, are the least that can do it, and only if
  none of their damage is wasted: a floor, not a forecast. How many it takes a person is not known.
  Proposed: judge the length when it is played.

**Why the vehicle starts with the cannon.** The sounds the owner chose are the tank's: shot B, blast
E, engine B, tracks B. The vehicle's own gun has no sound yet (#417). With the heavy cannon mounted,
the vehicle fires the gun those sounds were made for. The trial can already start that way. Driving
the tank instead needs tracks, which are not made in Unreal.

### When it goes wrong

Proposed by dante, with lena's words; the outcomes are for nora to confirm. The scene asks for one
thing, a turret that still works. When that can no longer be had it says so at once, in one line that
stays until `Enter`, and starts again. The objective's line and the diamond on the turret go away
meanwhile.

| What happens | What the scene does | Words |
|---|---|---|
| The turret comes off and still works, with at least 40 of its 66 cubes | goes on: it is there to collect | `Collect the turret` |
| The same, and the core goes later | goes on: what came off first stays good | the same |
| The core goes while the turret is still on | starts again with `Enter` | `The tank's core went first · Enter to try again` |
| The turret comes off and no longer works, or is destroyed while still on | starts again with `Enter` | `The turret broke · Enter to try again` |

- **The tank's core,** because the only `CORE` on the screen is the player's own.
- **If both happen at once,** one line only: `The turret broke`.
- **So the scene never ends with scrap,** and `Scrap +N` leaves the screen. By the trial's rules a turret
  broken too far gives a little scrap or nothing at all, and neither is what the scene asks for.
- **Once off and working, it cannot be spoiled:** in the trial a shell only pushes a loose piece.
- The core is not marked, so as not to pull the player there.
- **For the scene to change:** the vehicle has no place for the tank's turret, so today the trial says
  of a whole one `no place for it: scrap`. Here it has to say `Turret recovered`.

The 40 cubes are the rule that a part works from 60% of its cubes up, read in the trial's data.

### A turret that stays on the hull

Seen on 2027-01-02 (#496): with its ring gone the turret rose by at least 70 cm, came down and came to rest
on the tank's own hull, level, 51 cm lower than it was and turned to one side by 25 degrees, the same in
all three runs.
Nothing says that it does so every time. **It is a good end, as good as the ground,** if both of these
hold.

**1. It is drawn right and has really come down.** For the next plan that has a loose turret, in place of
"at least 1 m":

- it has come to rest, and its middle is at least 25 cm lower than when it came off. That is half the height
  of the ring that held it: less means that something still holds it up;
- each of its pieces is on its box, and the boxes move with the loose body, in the frame it comes off,
  every half second after, and at rest. This does not change.

The metre was there so that a turret that never moved could not pass. It was written without working out
that the hull is just below. **The 25 cm are written after seeing that run, so they do not judge it again:**
in #496 the criterion stays as approved and does not hold.

**2. The player can collect it where it lies.** A person who drives straight up to the tank from where they
fired gets it, without being told how and without a second try. **Today that may fail.** A part is
collected within 2.5 m, flat, of the vehicle's middle, and the vehicle's nose is 3.25 m ahead of that.
dante worked it out on paper from where the turret lay in #496, every 15 degrees round the tank:

| The vehicle stops against the tank | It reaches the turret or its cannon from |
|---|---|
| nose first | 2 directions of 24, both a little to one side of the tank's front |
| side on | 8 of 24 |

From straight ahead, nose first, it misses by a few centimetres. It is one resting place out of many, and nobody has
driven it. **The cause is wider,** as rex points out: nose first, only what can be driven over is ever
collected, and the Godot game has the same rule. Three ways out; none is chosen:

- **rex's, and dante's too: collect also within 1 m of the vehicle's body,** besides the 2.5 m of today. At
  the sides nothing changes, ahead it reaches 4.25 m from the middle, and nothing collected today stops
  being so. By the same sum it is then reached nose first from 9 directions of 24, among them all those within
  15 degrees of the tank's front, where the player comes from; at 30 degrees on one side, and farther
  round, it may still fail. **It changes a rule taken from the Godot game, so it is the owner's to
  decide;** nora has not been heard yet.
- Leave it so and watch the first played scene. Then it is written before the run that a player who stops
  against the tank and cannot collect is a failed end.
- Push the turret off with another shell. On paper this does not work: a shell does not break a loose
  piece, and gives one this heavy less than 0.1 m/s.

**Left out:** the falling building, several vehicles, the garage, enemies that move or shoot, tracks,
the laptop.

## What there is, and what is missing

| | There is | Missing | Who |
|---|---|---|---|
| Play | driving, firing, cutting off and collecting, in the trial (#411, #429) | a start and an end for this scene | dante |
| Shapes | both machines in Unreal, each cube with its own piece, which is removed and comes off with it ([#496](https://github.com/BadswormWorkspace/Workspace/pull/496), not merged) | a shape for the core, which is plain boxes; the tank and its turret made again ([#517](https://github.com/BadswormWorkspace/Workspace/issues/517)) and brought in again | dante, mira |
| Materials | the colours by name, below, from the [review](certified-machines-restyle.md) | the materials in Unreal; what an uncovered cube looks like: in #496 the inside reads as dark and empty | mira, silas |
| Place and light | a flat yard, a sun and a sky | the ground and the Badlands' light; a few objects of ours, from the kit of the buildings. On paper there are [the yard](unreal-first-scene-yard.md) and [what to look at](unreal-first-scene-references.md). No Fab pack: none is known to be taken | silas, mira, rex |
| Sound | the tank's four, chosen as files; impacts, debris and steel from the Godot game | playing them in Unreal; the files of the vehicle's engine on the game's branch (only in #361 today); wheels, wind and collecting, which have [candidates](unreal-first-scene-sounds.md) to listen to | teo |
| Effects | Godot's, as a model of what they must do | all of them, made again | teo |
| HUD | rows of text for testing; [a sketch](unreal-first-scene-hud.md) of this minute's | the few things this minute needs, built | lena |
| Keys | driving, aiming, firing; `R` starts again | `M` for the sound and `Enter` to play again: the trial has neither | dante |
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
| The vehicle drives | the truck engine of version C, `tank_c_idle` and `tank_c_load`; the wheels on the ground are **missing** | fourth: dust under the wheels |
| The tank stands there | engine B idling, low | none |
| The turret is collected | **missing**: a short mechanical catch | the HUD's line |
| The place | **missing**: wind | none |

Tracks B are not used: nothing on tracks moves. For the three missing ones teo has listed
[candidates](unreal-first-scene-sounds.md) by their file names. Nobody has listened to them yet, and the
owner chooses.

## What is on the screen

From lena's answer on [#487](https://github.com/BadswormWorkspace/Workspace/pull/487), proposed, and
drawn in [lena's sketch](unreal-first-scene-hud.md).

| In | What it shows |
|---|---|
| Keys, one line | `WASD drive · Mouse aim · Left fire · M sound`. No `Middle look round`: that button is chosen and not built, and the line names only what works |
| Sound, top right | `M  Sound: off / on`: the game starts muted |
| Objective, one line | `Cut off the tank's turret`, then `Collect the turret`. New, for this scene only |
| Crosshair | the normal one, and the out-of-reach shape where the gun cannot reach the point aimed at |
| Machine | the core's bar and its number |
| Weapon | `HEAVY CANNON`, with a bar that fills between shots, then `ready` |
| The part taken | a diamond with its name on the turret, then `Turret recovered` for 3 s |
| End | `Done · Enter to play again`, or one of the two lines of [when it goes wrong](#when-it-goes-wrong) |

Out: everything else of the HUD, the mark on the enemy's core included.

## The two machines and their colours

From mira's answer, proposed, as corrected by mira on 2027-01-02: the tank's files have no `marking` and
no `lamp`. dante read the same in them. **Today's models are used, with the materials given in Unreal and the
files untouched.** The restyled models are not waited for. mira writes that the owner chose variant A of the
restyle on 2027-01-01, in mira's chat: it means building the models again, and this scene does not show
it. That, and metal, roughness and the look of an uncovered cube, are in mira's page on the materials,
in review ([#521](https://github.com/BadswormWorkspace/Workspace/pull/521)).

**After that, on 2027-01-02, the owner asked for the tank and its turret to be made better** (#517, mira): the look
only, with the cubes where they are. Proposed: the work that does not need the new shapes goes on, and the
tank is not shown as finished before them. When they arrive the same command brings them in, and the
checks of #496 for the place of each piece and for the cubes that come off are made again.

| Material in the file | The player's vehicle | The enemy's tank |
|---|---|---|
| `paint` | `#a8abad` | ochre `#cf9432`, the cannon's too; primer red `#a8402b` on the part `turret` only |
| `panel` | `#777a7c` | `#a8402b` |
| `steel` | `#4a4d50` | `#554f4b` |
| `accent` | `#c6c9ca` | `#7d8a86` |
| `marking` | `#8f9294` | not in its files |
| `lamp` | `#f2f4f5`, cold white | not in its files |
| `rubber`, `track`, `glass` | as they are | as they are |

- **The cannon on the vehicle has the enemy's colours, not grey.** It counts as recovered, and the
  owner decided that "a recovered module keeps the colours of its faction"
  ([Art Bible](art-bible.md#the-players-greys)). It is ochre, and its sleeves are `panel`, so
  they are red on the vehicle too.
- **No amber and no orange** on the tank: orange is the warning of a shot. Its stripes, lights and
  latches share `accent` and change together.
- **The enemy's colours are mira's proposal,** the Art Bible's Scavengers, and not an approved choice.
  In realistic light the player's grey comes close to ochre, so the red turret has to stay in view.
- Seen as they are for now: the number 07, in grey, because it shares `marking` with the crosses of
  the mount points; and the hood and the rear box, both pale.

## How a model has to come in

From silas's answer. **Tried on 2027-01-02 with the heavy cannon, and it holds; the wheel came in right
too** ([#492](https://github.com/BadswormWorkspace/Workspace/pull/492)). Before that dante read the same in the two models named here, by
their contents: 12 pieces in `tank/heavy_cannon.glb` and 5 in `vehicle/wheel.glb`, each with its
`cell_x_y_z` name and no place of its own, positions and normals only. The rule of the names is
written at the top of `build_tank.py` and `build_vehicle.py`. **The heavy cannon goes first:** it is
small and the scene needs it. Then a wheel, because it is placed more than once and
has the materials the cannon lacks.

- **Where a piece goes is written only in its name.** Each piece is called `cell_x_y_z` and is drawn
  round its own centre, which is at (x + 0.5, y + 0.5, z + 0.5) times 0.5 m. If bringing it in joins
  the pieces, renames them or places them by what the file says, they all end up on top of each
  other. This is the first thing to look at.
- Metres with Y up and -Z ahead become centimetres with Z up and X ahead, the placements too, and
  nothing may come out mirrored.
- The normals are kept and not made again. There are no texture coordinates.
- Materials go by name and never by number: a piece carries only those it uses. `cut` is the inner
  face that a hit uncovers.
- Cubes, health, weight, muzzle and arc are not in the model. The trial already exports them from the
  game's data.
- The files are only read: exporting one again would end the validity of its passport.

## In which order

Each step ends with something to look at, and the work can stop after any of them.

| | Step | It needs | It is done when |
|---|---|---|---|
| 1 | **Nothing is sent to Epic.** One short start, by itself | #471 | **done in one start**, 2027-01-01: no session of the usage statistics was opened. The line for crash reports is not shown to work, since nothing crashed; the firewall blocks them (#471) |
| 2 | **The heavy cannon, a wheel, then both machines.** Stop point | 1 | **the cannon**, 2027-01-02 (#492), **and both machines**, the same day ([#496](https://github.com/BadswormWorkspace/Workspace/pull/496)): all that is asked here held. The fourth criterion of #496's own plan, on what comes off, does not hold. The owner saw four of the pictures, «si vanno bene», and then asked for #517; neither is a final yes to the look. Done when one command brings them in, with no file on GitHub; each piece is in its place and not mirrored; the materials' names are still there; a hit removes the same cubes as with plain boxes |
| 3 | **Materials, place and light** | 2 | from the player's camera the vehicle, the tank and a recovered part can be told apart |
| 4 | **Sound and effects** | 1 for the sound; 2 for where the effects go | each event of the minute is seen and heard when it happens |
| 5 | **HUD** | 1 | the texts are read at 1600 x 900 and hide nothing |
| 6 | **The packaged scene.** Stop point | 2 to 5 | the checks below pass; then the owner plays it |

**On paper, before any window:** the HUD's drawing and how the place looks. They can go on side by
side.

## When it is right

Written before any run. The limit for the frames is criterion 8 of the trial
([#401](https://github.com/BadswormWorkspace/Workspace/pull/401)), and silas agrees that it holds for
this scene. It is not a graphics budget: that
[does not exist yet](quality-and-budgets.md#graphics-budgets), and will cover the laptop too.

- A person who has not seen it plays it to the end without help, in about a minute.
- That person can say, without being told, which machine is theirs and when the turret came off.
- At least 95 frames in 100 within 16.7 ms on the PC, packaged, at 1600 x 900, without
  waiting for the screen and on a quiet PC, in three runs, with the scene's final materials, effects and
  sound.
- With the sound on, no event of the minute is silent. The game starts muted, as the owner decided, so
  the screen says which key turns the sound on.
- Nothing was sent to Epic.

## Not known yet

- **What the real shapes cost once they can lose cubes.** Two whole machines were drawn and hit in #496,
  each cube with a piece of its own. The frame times noted there are of the editor, with no
  limit to hold to: the cost in the package is still to be measured.
- **Springs and suspension with the real shapes.** In #496 the vehicle drove by the game's formula. The player
  drives by forces, and that has not been looked at.
- **What realistic light and materials cost.** The trial's figures are of plain boxes, with no dust,
  sound or finished materials.
- **Why a building falls differently in the packaged game.** It does so unseen too (#471). This scene has loose pieces too: the
  turret that comes off has to be looked at in the package, not only in the editor.
- **Whether the Badlands are a grey morning or full sun.** The trailer's direction says the first; the
  first look astra advised for the plan (#430) says the second.
- **How long it takes.** Nothing of this kind was measured. What was: a package is made in about two
  minutes, and a changed line can be played after 14.2 to 15.6 seconds.

## Decided by the owner

On 2027-01-01, in the producer's chat, as the producer relayed it: «A, A, A». The questions and
the answers are in [#488](https://github.com/BadswormWorkspace/Workspace/pull/488). **It approves the scene on paper and starts nothing.**

1. **The scene comes before its turn.** The approved plan of the move (#430) has real shapes in stage
   0, but sound and effects in stage 6 and the look in stage 7, after buildings, garage and enemies.
   This scene takes a small part of both earlier. It does not replace those stages.
2. **The player drives the vehicle with the cannon,** not the tank.
3. **The vehicle has a truck's engine:** the one teo made for version C, `tank_c_idle` and
   `tank_c_load` (#361). It comes from a library whose files may be used in the game and not
   published. How it sounds while driving is judged in Unreal.

What the colleagues propose, colours, sounds and HUD, was not asked one by one.

## Who answered what

Each answer is its author's proposal: it says what that part needs, and approves nothing. lena's is on
#487. The others came to dante as messages, which are not on GitHub, so what this page says of them is
dante's summary.

| Who | What is asked | State |
|---|---|---|
| lena | the HUD for this minute only, and what stays out | answered, 2027-01-01, on #487 |
| teo | sounds and effects by event; what is still missing | answered, 2027-01-01, in a message |
| mira | which version of the two machines, and the materials by name | answered, 2027-01-01, in two messages; corrected in a third, 2027-01-02 |
| silas | the way in for the models, the place, and which limit holds | answered, 2027-01-01, in a message |
| quinn | the review of this page | approved as text at `760517c7`; the models' files and the answers sent as messages were not checked |
