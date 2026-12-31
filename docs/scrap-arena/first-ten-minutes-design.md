# Scrap Arena: the first ten minutes

UX design for issue #217, 2026-12-31, by lena. It changes no game code. Screens
and wording are **proposals** until the owner approves them.

- **Observed on** `concept/scrap-arena` at `432c3dd`, Godot 4.8 stable, the
  district, the vehicle, 1600x900.
- **Prototype:** [`first-ten-minutes-prototype.html`](first-ten-minutes-prototype.html).
  Open it in a browser; it compares each screen as it is today with the
  proposal.
- **Captures:** [`projects/scrap-arena/evidence/first-ten-minutes/captures/`](../../projects/scrap-arena/evidence/first-ten-minutes/captures/),
  game captures. `capture_states.gd`, one folder up, writes them as PNG (the
  command is in its header); they were converted to JPEG (quality 82) by hand,
  with a step that is not in the repository.
  The script places the robot and the enemies to reach each state; it is not a
  person playing.

Marks used below: **exists** is in the game today, **proposal** is not.

## The goal

A new player fights, understands why they won or lost, takes a part from the
enemy, mounts it, and sees that their robot changed. Ten minutes hold several
runs: a won run took 137 to 209 s for a bot
([`opening-145.md`](../../projects/scrap-arena/evidence/opening-145.md)), and a
new player is likely to lose before winning. So a defeat must lead into the
next run, and help already seen must not come back.

## The journey today

| Step | What the player gets (exists) | Capture |
|---|---|---|
| Launch | The fight starts at once, the mouse captured. No title, no pause. | `01-start-today.jpg` |
| Wave 1 | One siege tank; an orange line warns of its shot; a ring marks its core when aimed at. Three lines of small text top left. | `02-fight-today.jpg` |
| Wave cleared | A banner: collect the salvage, then press Enter. | `03-cleared-today.jpg` |
| Salvage | A green diamond over the wreck. Driving within 2.5 m takes everything in it. | `04-salvage-today.jpg`, `05-collected-today.jpg` |
| Workshop | A text list and the robot. Q/E choose, F turn, click mount, Enter leaves. | `06-workshop-today.jpg` to `10-track-today.jpg` |
| Wave 2 | The changed robot, two siege tanks. | `11-wave2-today.jpg` |
| Defeat | Counts, "Play again". | `12-defeat-today.jpg` |

The first change of the robot is rich already: a siege tank killed at its core
leaves all its other modules (two tracks, glacis, hull, engine deck, turret
ring, turret and heavy cannon), and each finds a place on the vehicle. That is
today: under the rule for a core kill (below, not built) they would be scrap and
unlocks. The
problem is not what the player can do, it is finding out that they can.

## What gets in the way

Ordered by how much each one hurts the goal.

| # | Finding | Evidence |
|---|---|---|
| F1 | **Mounting one track turns the car into a tank** for steering and halves its top speed (14 to 7 m/s), and the hint still says "W S drive, A D steer". The workshop shows the speed, not the steering. | Printed by `capture_states.gd`; `10-track-today.jpg`, `11-wave2-today.jpg` |
| F2 | **One key press ends or restarts a run.** R, 1 and 2 restart at any moment. Enter after a wave opens the workshop and throws away the salvage still on the floor, and says so only afterwards. | `arena.gd` (`RestartKeys`, `open_workshop`) |
| F3 | **No pause.** Esc frees the mouse and the fight goes on. | `camera_rig.gd`; the arena pauses only when a run ends |
| F4 | **Salvage out of view cannot be found.** The diamond has no arrow at the screen's edge, unlike an enemy, and the wreck can be far: the first enemy appears 56 m from the player's start. | `03-cleared-today.jpg`; `district_level.gd` |
| F5 | **The workshop is hard to read and to start.** Small text on a bright sky with no panel; no order of actions; inventory, messages, stats and keys in one column. | `06-workshop-today.jpg` |
| F6 | **A successful mount looks like an error.** The ghost stays where the part now is, turns red and says "Does not fit here: it overlaps another module". | `09-mounted-today.jpg` |
| F7 | **The fight HUD hides what matters.** Core, the one value that ends the run, is one number in a long line of values; "shielded 1" is not explained. | `02-fight-today.jpg` |
| F8 | **Nothing teaches the controls, the warning line or the core** beyond one line of text. Standing still loses wave 1 in 41.8 s. | `opening-145.md` |
| F9 | **A weapon's arc is not shown in the workshop**, so a weapon can be mounted where it rarely fires. The debug hangar already draws arcs. | `workshop.gd` (markers only in sandbox mode) |
| F10 | **Text does not scale with the window**, so it shrinks on a larger screen. | `project.godot` has no stretch setting |

F1 is also a question of rules, for the game designer: should one track change
how a wheeled vehicle steers? With the slots below, where wheels take only
wheels, it cannot.

## Approaches to teaching

`opening-waves-design.md` says "No tutorial text. The first wave does the
teaching." The first wave gives the time to learn; it does not say what the
orange line or the core ring are.

| Approach | What it gives | What it costs |
|---|---|---|
| A. Better signals only, no text | Keeps the rule as written. | Controls, the core and mounting stay guesses. |
| **B. One short line at the moment it is needed (recommended)** | Teaches without stopping the fight; gone once the player does it. | Changes "No tutorial text": the owner's call. |
| C. A guided tutorial before wave 1 | The most certain. | Delays the fight, needs a scripted level, is replayed by those who know. |

**The owner chose B**, 2026-12-31, in lena's chat.

The design below follows B. Without its lines it is A: the signals, the panels
and the safety rules stand on their own, so the owner can take them and refuse
the text. The prototype has a switch for it.

## The proposed flow

```
Launch
  └─> [Ready card*]  click ──> Wave 1 ──> Wave cleared ──> Take the salvage
                                 │                              │
                                 │            Enter (asks again if salvage is left*)
                                 │                              v
                                 │                        Workshop: slot > part
                                 │                              │ Enter
                                 │                              v
                                 │                     Wave 2 > Workshop > Final wave
                                 │                              │
                                 └───────> Defeat / Victory <───┘
                                                │ Play again
                                                └──> Wave 1 (no ready card, no seen lines)
  Esc, in any fight ──> [Pause*]: resume, controls, restart, change robot, hints on/off
* a new screen or a new step, not in the game
```

## Screens

All wording is English, as the game's is. Sizes are at 900 lines and scale
with the window.

### Ready card (approved, not built)

The ready card and the pause screen are **approved by the owner**, 2026-12-31,
in lena's chat (asked "Le approvi tutte e due?", the owner answered "si").

The level behind it, the fight not yet started, one card.

```
+--------------------------------------------------+
|                  SCRAP ARENA                     |
|   Destroy the enemies. Take their parts.         |
|                                                  |
|   W S drive   A D steer   Mouse aim   Click fire |
|                                                  |
|              [ Click to start ]                  |
|            Change robot: 1 vehicle  2 tank       |
+--------------------------------------------------+
```

Shown once per launch.

### Fight

```
  [WAVE 1 · 1 enemy]            [SIEGE TANK  core ▮▮▮▮▮▮▱▱]

                              (+)
                     hint line, one at a time

  CORE ▮▮▮▮▮▮▮▮▱▱ 64/80
  Weapons 1 · Mobility 100% · Car steering          Esc  Pause
```

- Core is a bar, bottom left, with its number. It flashes when it loses health.
- Weapons, mobility and the steering kind sit under it.
- Module counts and bonuses move to the pause screen and the workshop.
- The key line goes to the pause screen.

### Wave cleared

```
                    WAVE 1 CLEARED
           Drive to the ◆ to take its parts
                                                  
        ◄ ◆ 34 m        (arrow at the edge when the wreck is out of view)

  after driving close:            [Enter]  Workshop
  +------------------------------+
  | + 8 parts                    |
  | Heavy cannon    Turret       |
  | Track x2        Hull  ...    |
  +------------------------------+
```

Enter with salvage still on the floor asks once: "Parts are still on the floor.
Press Enter again to leave them."

**Approved by the owner**, 2026-12-31, in lena's chat, not built: the double
press is asked "solo quando ci sono pezzi ancora sul terreno; un solo Invio se
non rimane nulla" (only while pieces are still on the floor; one Enter when
nothing is left). The approval covers the interface only: it decides nothing
about what a core kill gives.

lena's detail, not said by the owner: a piece that holds only scrap counts too,
and taking the last piece after the first press removes the warning.

### Workshop

**The owner's choice**, 2026-12-31, in lena's chat: the base is fixed, and the
machine's modules can be changed. In the owner's words: "1. ma si puo'
modificare la parte modulare del mezzo. per esempio la torretta di un carro.
l'arto di un mecH ETc".

So a machine has a fixed frame and **slots**, each taking one kind of part. The
player picks the slot first, then the part. This replaces placing a part on any
cube face.

| Machine | Fixed | Slots |
|---|---|---|
| Vehicle | chassis, cabin, core | turret, gun, front, wheels; armour points to define |
| Tank | hull, engine deck, core | turret, gun, front; tracks *(see below)* |
| Mech (M04, not in the game yet) | torso, core | limbs: legs, and arms where it has them |

**Also the owner's**, the same day: wheels, tracks and legs are slots too and
take only their own kind (asked "Va bene la regola «stesso tipo» per ruote,
cingoli e gambe?", the owner answered "si."). The steering then never changes
under the player, and F1 goes.

**Proposals, not yet confirmed:**

- A part fits by its kind, whichever machine it came from: the tank's cannon
  goes on the vehicle's turret.
- A salvaged part with no slot on the current machine (from the first wreck,
  its tracks, hull and engine deck on the vehicle) becomes scrap.

```
 WORKSHOP · next: wave 2, two siege tanks              [Enter] Start wave 2
 +----------------------+                       +------------------------+
 | GUN slot         Q/E |       ◇ NEW           | TURRET GUN → CANNON    |
 |   Turret gun  mounted|    ◇      ◇           | Damage a shot 10 -> 45 |
 | > Heavy cannon   NEW |        (robot)        | A shot every .2 -> 1.5 |
 |                      |   ◇      ◇     ◇      | Damage a second 50 -> 30|
 +----------------------+                       | Arc 120° -> 16°        |
      Click a slot, click a part · U upgrade · X scrap · A/D W/S view
```

- Slots are marked on the robot; one with a new part for it says NEW, and the
  first of them is selected.
- A click on a part swaps it in. The part taken out stays in the list, so the
  change can be undone.
- Nothing is placed and refused: only parts that fit a slot are listed. The
  ghost, F6 and most of F5 go.
- The panel says what is gained **and lost**. The first swap the wreck offers,
  the turret gun for the heavy cannon, lowers damage a second and narrows the
  arc (data, `vehicle_gun.tres` and `heavy_cannon.tres`).
- A weapon shows its arc on the robot, as in the debug hangar.
- A lost wheel is an empty slot with its price, as the buy-back does today.

### What stays between runs

**The owner's rule**, 2026-12-31, in lena's chat, not built yet: "funzionerà
cosi. se non si distrugge o danneggia fino al farlo smettere di funzionare, si
recupera. se non funziona ma non e' distrutto, solo si sblocca. altrimenti se
distrutto, si recupera meta o meno dei materiali."

| The enemy's module | The player gets |
|---|---|
| still works | the part |
| does not work, not destroyed | the unlock only, not the part |
| destroyed | half of its materials, or less |

An unlocked part can be chosen for the machine's starting configuration, with no
bonuses to statistics (`direction.md`).

**After a core kill**, settled by the owner: the blocks still attached and
working leave scrap, and unlock. To use a block at once it has to come off
before the core is destroyed. Asked in the partner's chat, 2026-12-31, the owner
answered "3", which was "Rottami, ma si sbloccano". It is P1 (#255,
[`balance-matrix.md`](balance-matrix.md)) with the unlock added, and it replaces
the answers of that day that disagreed, the one given in lena's chat included.
The owner also confirmed there ("si confermo") that a block that still works
unlocks too.

**`direction.md` is not updated yet** on `concept/scrap-arena`: pull request
#259 records both answers. Until it is merged, this document follows them.

**Open, for nora-game-designer:** the game has no state for the middle case. A
damaged module still works, at half (`damaged_function`), and one that stops
working is destroyed (`robot_module.gd`, `robot_body.gd`). Also how much "half
or less" is, and how much scrap a working block leaves after a core kill.

The unlock is the reason to start the next run, so the first ten minutes show
it (**proposal**):

- The collected panel lists the outcomes apart: recovered, scrapped but
  unlocked (left on the wreck by a core kill), unlocked only, and scrap.
  "UNLOCKED" marks the first time.
- A first workshop with nothing to mount says why, and shows what was unlocked.
- The end screen lists what this run unlocked, after a defeat too.
- "Play again" opens the start of the next run when something was unlocked: the
  same slots as the workshop, each with its unlocked parts. With nothing
  unlocked it goes straight to wave 1.

Also decided that day and not built: the tank's cannon fires explosive shots,
whoever uses it. The workshop's comparison says so for the swap, and the line
on the new gun warns of the blast.

### Pause (approved, not built)

Resume; controls for the current robot; restart and change robot, each asking
once; hints on or off; the module states and bonuses with a line on what each
means.

### End of run

The screen that exists, plus one line on what the player changed ("You mounted:
Heavy cannon") and one tip picked from what happened: never aimed at the core,
no part shot off before the core, salvage left behind, nothing mounted. "Play again" stays the default. Changing
robot becomes a button.

## The lines of approach B

Each shows once per launch, one at a time, and goes when its condition is met.

| When | Line | Goes when |
|---|---|---|
| Wave 1 starts | "W S drive, A D steer" (the current robot's) | the robot has moved |
| Then | "Mouse aims, hold left click to fire" | the player has fired |
| First warning line | "Orange line: a shot is coming. Drive out of it." | the shot is fired |
| First core ring | "The ring is the core. Shoot a part off first to take it." | a part comes off, or the core is destroyed |
| Wave cleared | "Drive to the ◆ to take its parts" | parts are taken |
| First workshop | "A new part fits the marked slot. Click it." | a slot is chosen |
| Then | "Click the new part to swap it in" | a part is swapped |
| Next wave after a gun swap | the new gun in a few words, such as "Heavy shots, narrow arc" | the player has fired |

## Usability criteria

For a player who has not seen the game, with no help from anyone. The numbers
are first values: no person has been measured. The owner's play test judges
them.

| # | Criterion |
|---|---|
| U1 | Moves, aims and fires within 30 s of starting. |
| U2 | Drives out of at least one warned shot in wave 1. |
| U3 | Takes the salvage within 30 s of the wave being cleared. |
| U4 | Mounts a part within 60 s of the first workshop, and can say what it changed. |
| U5 | No single key press ends a run, restarts it or throws salvage away. |
| U6 | The controls on screen match how the robot steers, always. |
| U7 | Every text is at least 16 px at 900 lines, scales with the window, and reads at 4.5:1 against its backing. |
| U8 | A slot with a new part, and parts against scrap, read without colour. |
| U9 | After a defeat, starts the next run within 10 s, and can say why they lost. |
| U10 | After the first enemy, can say how to take a part to use at once. |

Checked on the build: U5 to U8, by QA. With a person: U1 to U4, U9 and U10. U4
counts only when a part was shot off.

## Handoff

**Interface code, mine once a screen is approved** (no rule changes):

| Piece | Where |
|---|---|
| Fight HUD, key line, text scale | `arena.gd` (`_build_hud`), `project.godot` |
| Salvage arrow | a new control beside `threat_indicator.gd` |
| Lines of approach B | a new control that reads `arena.phase`, the player's input, `EnemyRobot.is_telegraphing()`, `AimedEnemy.enemy` |
| Workshop: slot markers, part list, comparison, arcs | `workshop.gd` |
| Unlocked marks, the list at the end, the start of a run | `workshop.gd`, `end_screen.gd` |
| End screen | `end_screen.gd` |

**Asked of ilan-gameplay-programmer:**

- Slots as data: which slots each machine has and which parts each takes, with
  a check in `DesignRules`. The workshop screen waits for this; the interface
  adds no rule of its own.
- What is unlocked, kept between runs, readable by the interface.

- A signal when salvage is collected, with the module types and the scrap: the
  arena only shows a sentence today.
- Ready card and pause stop the game, and the confirmations change when the
  arena restarts or opens the workshop. They are menus, but they live in
  `arena.gd`: to agree before building.
- `arena.gd` also changes in open pull requests of the chains and the disarmed
  enemy; the HUD should be built after them.

**For nora-game-designer**, to take into the design: the slot list of each
machine, which parts fit which slot across machines, and what becomes of a part
with no slot; and the state of a module that does not work but is not
destroyed.

**Proposed build order**, one issue each: safety (U5, F3); salvage arrow and
collected panel (F4); slots, rules then workshop screen; fight HUD; lines of
approach B.

## Not covered

Gamepad, rebinding keys, mouse sensitivity, sound settings, a main menu, the
tank's own first run beyond its key hint. Nothing was tested with a person.
