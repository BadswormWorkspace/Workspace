# Scrap Arena in Unreal: the data of the first scene

Issue #485, by ilan, 2027-01-02. **A proposal, on paper: nothing is built or run.** It lists what the
[first scene](unreal-first-scene.md) has to tell the HUD, the sounds and the ending, so that each can
be built without waiting for the others. It adds no rule of the game, no number and nothing on screen.
The fields for the HUD are agreed with lena, whose mock reads the same ones. A video game only.

## In short

- The scene publishes **one phase, a few values and a few events.** The HUD, the sounds and the effects
  read them and change nothing.
- **A value** is true at any moment and is read at every frame. **An event** happens once.
- The names are for this page. Whoever builds it may choose others, with the same meaning.

Where each thing comes from:

| Mark | Meaning |
|---|---|
| **[D]** | decided by the owner, or a number of the game's data |
| **[P]** | proposed on a page of a colleague, named beside it |
| **[Open]** | nobody has decided it: see [the list](#open) |

"In the trial" says what the Unreal trial's code already has, read at `f1cdfa8b` (#496, not merged).

## The phase

| `phase` | Begins when | On screen | |
|---|---|---|---|
| `cut` | the scene starts, or starts again | `Cut off the tank's turret` | [P] scene's page |
| `collect` | the turret comes off and still works | `Collect the turret`, and the diamond | [P] scene's page |
| `done` | the turret is collected | `Turret recovered`, then `Done · Enter to play again` | [P] scene's page |
| `failed` | one of the two ways below | one of two lines, by `failed_because` | [P] scene's page, #519 |

| `failed_because` | When | The line |
|---|---|---|
| `core_first` | the tank's core goes while the turret is still on | `The tank's core went first · Enter to try again` |
| `turret_broke` | the turret comes off and no longer works, or is destroyed while still on | `The turret broke · Enter to try again` |

If both happen at once it is `turret_broke`. Both come from
[the scene's page](unreal-first-scene.md#when-it-goes-wrong), proposed by dante with lena's words; the outcomes
are for nora to confirm.

- **From `collect` the scene only goes to `done`:** a shell pushes a loose piece and does not break it.
- **A core that goes after the turret changes nothing:** what came off before the core is recovered [D]
  ([salvage](salvage-rule-design.md#what-the-owner-decided)), also when one hit does both, in that order.
- **"Still works"** is 60% of its cubes or more [D]: 40 of the turret's 66.
- **`Enter` works only while `can_restart` is true:** from the start of `failed`, and in `done` from 3 s after
  `turret_collected`, when the HUD puts `Done · Enter to play again` in the place of `Turret recovered`. So
  who presses it by instinct does not miss the good news [P] lena.
- **In `done` and `failed` the player still drives and fires,** and nothing that happens there changes the
  outcome: only `Enter` waits ([P] [dante](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8301302192)).
  So the crosshair stays [P] lena.

In the trial: no phase. Its code knows each of these facts at the moment of the hit.

## Values

| Value | What it is | Read by | | In the trial |
|---|---|---|---|---|
| `core_health`, `core_max` | the player's core: the health of its standing cubes, and of all of them when whole, 80 | HUD: the bar, and `80 / 80` | [D] the game's data | its cubes, not the sum |
| `gun_name` | `Heavy cannon` | HUD, which writes it in capitals | [D] | yes |
| `gun_wait`, `gun_interval` | seconds until it can fire again, and between two shots, 1.5 | HUD: the bar is full, and reads `ready`, when `gun_wait` is 0 | [D] the game's data | yes, but private to the vehicle |
| `gun_reaches` | whether the gun can be brought to bear on the point aimed at | HUD: the crosshair, normal or struck | [P] #364, not merged | [not the same thing](#two-things-to-watch) |
| `gun_reach_why` | when it does not: `low`, `high` or `side`; otherwise nothing | HUD: the words under the struck crosshair. Without a reason it shows the sign alone | [P] lena, from #364's three texts | no |
| `turret_to_collect`, `turret_place` | whether there is a turret to collect, true only while `phase` is `collect`, and where it is | HUD: the diamond | [P] scene's page | the place |
| `can_restart` | whether `Enter` starts the scene again | HUD: in `done`, when it turns true the line becomes `Done · Enter to play again`. In `failed` it is true from the start, and the line already names `Enter` | [P] lena | no |
| `speed`, `throttle` | the vehicle's metres a second over the ground, and how far the player pushes, -1 to 1 | sounds: engine and wheels; effects: dust | [P] scene's page | `speed` yes; `throttle` private |
| `tank_core_stands` | whether the tank still has its core | sounds: its engine idles while it is true, then stops with a short fade | [P] teo | yes |
| `sound_on` | off when the game starts; `M` turns it [D] | HUD, and every sound | [D] `direction.md` | no |

**Nothing in this scene hurts the player:** the tank does not shoot, and in the trial the player's own
shell does not strike the vehicle. So `core_health` stays at its maximum.

## Events

Each carries the place where it happens.

| Event | Happens when | Carries also | Sound and effect, from [the scene's page](unreal-first-scene.md#what-is-heard-and-seen-by-event) [P] | In the trial |
|---|---|---|---|---|
| `shot_fired` | a shell leaves the player's gun | its direction | shot B; flash, smoke, recoil | only a count |
| `shell_landed` | a shell meets something | on what: `tank`, `ground`, `structure` (a pillar, a wall, the building), `loose` (a loose piece of metal) | blast E; with `impact_steel_*` on `tank` and `loose`, `impact_concrete_*` on the other two | a count, and what the last one met |
| `cubes_broken` | a hit breaks one or more of the tank's cubes: one event for each hit | how many | `debris_*`, with the blast | known at the hit, not told |
| `turret_off` | the turret is no longer held to the tank | whether it still works, and whether the tank's core still stood | `steel_bend_*` | the same |
| `turret_landed` | the loose turret first touches the ground, or the tank's hull | on which of the two | `steel_crash_*` on both; a ring of dust on the ground, a few sparks and a thin puff of dust on the hull | no |
| `turret_collected` | the player gets near enough to a turret that works | | the catch, which is missing; `Turret recovered` | as a line of text |
| `tank_core_gone` | the tank's core is destroyed: under a quarter of its cubes left, so 1 of 8 | | none is listed | known at the hit, not told |
| `restarted` | `Enter`, while `can_restart` is true | | every sound of the last try stops | `R`, at any time |

- **Order within one hit:** `shell_landed`, `cubes_broken`, then `turret_off` and `tank_core_gone` in the
  order in which they happened, and the phase last. So the phase is decided once, with all of the hit known.
- **`turret_off` alone does not mean `collect`.** When the core goes, whatever was still on the tank comes off
  too: the turret falls, and may still work, but the phase is `failed`. That is why the event says whether
  the core still stood. In the trial a loose piece knows it (`bCoreGone`).
- **The keys line** fades after the first `shot_fired`, as lena proposes. The HUD sees to it by itself, and
  brings the line back at `restarted`.
- **The 3 s of `Turret recovered`,** from [the scene's page](unreal-first-scene.md#what-is-on-the-screen),
  are counted in one place only, the scene: the HUD follows `can_restart`, so the line and the key change
  together.
- **The wind** needs nothing from the scene.
- **With the sound off** the events happen all the same. Nothing is told by sound alone.

## The ending, and what the garage would receive

The garage is not in this scene, and nothing is kept after it. What follows is only what the decided
rules say of these parts, so that the scene does not contradict them.

| Came off and was collected | By the garage's rules | |
|---|---|---|
| the tank's turret | no place on the vehicle: **33 scrap**; its type is unlocked for the tank | [D] [places](slots-plan.md#the-three-cases-as-the-owner-settled-them), choice 1 |
| the tank's heavy cannon, which comes off with the turret | recovered, if it still works; it fits the gun's place and the extra one | [D] the state decides, and a part fits by its category; places in [the garage's rules](garage-rules-design.md#1-the-places-and-what-fits) |

So an ending holds `phase`, `failed_because` and, for each part collected, its type. Scrap, unlocks and
what is held are the garage's to work out from that.

**Starting again** gives back all the values of the start: a whole tank, a whole vehicle with the cannon,
no loose pieces, no shells in flight, `gun_wait` at 0, `phase` at `cut`. `sound_on` stays as the player
left it [P] lena, teo.

## Two things to watch

Read in the code, not seen in play.

1. **The trial's "can fire" is not `gun_reaches`.** It is also false while the turret is still turning
   towards the aim. The cannon's arc is 16 degrees, so a quick move of the mouse would show the struck
   circle for a moment. In #364 a turret that has still to turn gives no warning.
2. **The turret does not come alone.** The trial collects any loose piece that is worth something, and
   the cannon comes off in one piece with the turret. `turret_collected` has to look for the turret
   among the parts of the piece.

## Open

Nothing here chooses. The last column is who it is for. 6, 7 and 8 were for teo, who
[answered them](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8301228785) on 2027-01-02, with what is seen when the
turret lands on the hull: proposals, now in the tables above. 9 was for dante and is now under the phases.

| | Question | For |
|---|---|---|
| 1 | **`Turret recovered`, or scrap?** By the rule decided for the garage the vehicle turns the turret into 33 scrap, and on the HUD "recovered" means that it goes to the run's inventory. The scene's page asks for `Turret recovered` in this scene | nora and dante, then the owner if the rule is to change |
| 2 | Does the cannon that comes with the turret get a word? lena proposes none in this scene: one notice at a time, and the turret is what it asks for. It hangs on question 1, since by the garage's rules the part really recovered is the cannon | nora, with question 1 |
| 3 | The two ways to fail, and their outcomes. Also: a turret still on the tank with fewer than 40 cubes, but not destroyed, can no longer be recovered. dante [proposes](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8301302192) that the scene says so at once; until nora answers the table above holds, and it says so when the turret comes off | nora |
| 4 | From how near a part is collected. Today within 2.5 m of the vehicle's middle; rex proposes also within 1 m of its body | the owner, from [the scene's page](unreal-first-scene.md#a-turret-that-stays-on-the-hull) |
| 5 | Whether other loose parts of the tank can be collected in this scene, and with what sign | dante, nora |

## How this was made, and what was not checked

Read: the scene's page, lena's [sketch](unreal-first-scene-hud.md), teo's [sounds](unreal-first-scene-sounds.md),
#519 as it stood on 2027-01-02, the garage's rules, and the trial's code at the commit
above. 80 is the core's 8 cubes of 10; 40 is 60% of 66, rounded up; the 1.5 s, the 16 degrees and the
2.5 m are in the trial's `GameData.h`, exported from the game's files.

Not checked: nothing was opened in Unreal or in Godot, and no one has tried to build from this list.
