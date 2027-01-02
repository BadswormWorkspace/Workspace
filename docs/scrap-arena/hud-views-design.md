# Scrap Arena: the HUD in three views

By lena, 2027-01-01. **A proposal: as a whole not approved, and not built.** The owner answered the
four questions at the end. The
owner asked for it the same day, in lena's chat, with priority, and chose the
second of the HUD concept pictures as its direction. The picture is a concept,
not a capture of the game, and is not in this repository.

**Engine.** Later on 2027-01-01 the owner chose Unreal (#399,
`projects/scrap-arena/direction.md`). Here "built" means built in Godot, now the
reference for rules and numbers. What waited for features to resume, the driver's
cabin included, now waits for the plan of the move, which the owner has to
approve; what happens to the Godot pull requests not merged is the owner's
decision. The layout drawn here does not depend on the engine.

It builds on the fight HUD ([`combat-hud-handoff.md`](combat-hud-handoff.md)),
the camera ([`camera-view-design.md`](camera-view-design.md)), first person
([`first-person-design.md`](first-person-design.md)) and the
[rules wiki](wiki/README.md). Mounting and comparing modules is the workshop's
and stays in its own reviews (#373, #384): in a fight the HUD only shows state.
It changes no number and no rule of the game.

**Keys.** Later on 2027-01-01 the owner chose the keys of a fight (#468,
`projects/scrap-arena/direction.md`, "The keys of a fight"); they are not built.
This page draws them as [the controls](input-and-hud-design.md) set them out.

## Where it departs from the concept

The concept shows things the game does not have, or has decided otherwise.

| In the concept | In the game | Proposed here |
|---|---|---|
| Drones "explore / recover / follow" | The approved drone design has **Attack, Suicide and Repair**, chosen in the workshop and not changed in a fight; not built | The drone panel shows what the mounted bay does. The owner wants explore, follow and recover too; which ones a bay has may depend on the module (question 1, answered) |
| Four numbered slots, one "ready", one "6s" | No module is activated by a number, none has a cooldown; `1` and `2` already choose vehicle and tank | Both, as the owner asked, not overlapping: a strip of the weapons with their state and numbered slots with keys (question 2, answered) |
| Labels in Italian | The game's text is English | English only, for now: labels and text, as the owner chose (question 3, answered) |
| A minimap | Not designed | In the overworld; in the arena only if wanted later |
| "Chain x3 +120" | A chain multiplier and a score are approved; neither is built, the score not designed | A passing notice, when they exist |
| A bar on the enemy's core | Built: a mark and a line on the enemy aimed at (#182) | Keep what is built |

## Common to every view

Each thing has one place in all views. What does not apply is not drawn: no
empty slot, no "reserved".

```
 +----------------------------------------------------------------+
 | CONTEXT                    (view name, 2 s)         [sound] M  |
 |                                                      [map]     |
 | chain notice                                                   |
 |                                                                |
 |               CENTRE: crosshair and its marks only             |
 |                                                                |
 |                        short notice                            |
 | +-- MACHINE ---+   [weapons]  [1][2][3]        +-- DRONES --+  |
 +----------------------------------------------------------------+
```

- **Core and armour are told apart.** The core is the one bar with a number: at
  zero the run ends. Armour has no bar, being modules: it shows on the
  silhouette, as a plate that is whole, damaged, stopped or gone. A stopped
  plate no longer shields the blocks beside it.
- **Silhouette:** the player's own machine from above, drawn from its modules.
  Whole: plain. Damaged: hatched. Stopped: a cross. Lost: a dashed outline. The
  worst state is also written ("Gun stopped"), so no colour is needed.
- **Recovered and unlocked are different words** and never one count: recovered
  goes on this run's inventory, unlocked stays for the next runs.
- **[Proposed] One sign, one meaning:** `▲` is a threat out of view and nothing
  else; `×` a stopped part, as on the silhouette; a diamond only something to
  collect. On the map `➢`, an open dart, is the player, `○` the goal and `□` a
  town.
- **Crosshair:** game feedback on the screen. Normal, and out of reach (#351).
  The ammunition counter, approved and not built, goes beside it.
- **Weapons and keys are two blocks** at the bottom, side by side. A module
  shows in one only: a weapon that fires with the mouse in the strip, with its
  state; something used with its own key in a numbered slot. This is lena's
  reading of the owner's "not overlapping". The slots are keys `1` to `4`
  (proposed); which part takes which number needs nora's rules.
- **Notices:** one line, 3 s, one at a time. No panel or notice lies in the
  middle 40% of the screen.
- **Marks at the crosshair,** approved with the first person design
  (`projects/scrap-arena/direction.md`, "The first person design is approved"),
  built on #362 and not merged, and drawn in third person too: a small open
  chevron at the angle of the machine's nose, only when it is more than 15° off
  the aim, and an arc for 1 s on the side a hit came from, at most three at once.
  They are the exception to the empty middle, and differ by shape from each other
  and from the threat arrows, never by colour alone.
- **Reading:** at 900 lines nothing under 16 px, on a 60% black backing, scaling
  with the window. No more than three changes of brightness a second, checked
  too on the core bar under fast fire.
- **Sound:** muted by default (built). Nothing is told by sound alone.
- **World warnings:** the HUD's rule does not cover what blinks in the world;
  one such warning is already reported (#389).

### The numbered slots and the drone panel

```
 WEAPONS (mouse)     KEYS                          DRONES
 [TURRET GUN ]       [1 SAW    ] [2 JAMMER ]       Attack · 2 in flight · 7 left
 [ready HE 12]       [ready    ] [ready    ]       Order: Follow
```

- The number in a slot is its key. The slots hold what a mounted part does on a
  key of its own. In the approved designs that is the saw (#342), the jammer and
  the drone mark (#299); none is built. The ammunition is not a slot: `T` and the
  wheel change its type, and its amount is on the weapon.
- The drone panel names the bay's programme, the drones in flight and those
  left, and the order in force among explore, follow and recover. Only what the
  mounted bay has is listed. How an order is given, and whether in a fight, is
  not designed.

## 1. Overworld, isometric

**State: new.** Nothing of it is built or designed.

The overworld is not built. The owner keeps the isometric view for moving on the
map (#468); how its camera behaves, and how it is fought, are open: this only
reserves places.

```
 +----------------------------------------------------------------+
 | Wastes · day 2                                       [sound]   |
 |                                                  +-- MAP ---+  |
 |                                                  | you  ➢   |  |
 |           ◇ recovery                             | goal ○   |  |
 |                    [ your machine ]              +----------+  |
 |                          . . . route . . >   □ Town            |
 |                                                                |
 | +-------------------------+          +----------------------+  |
 | | [sil] CORE ████░ 64/80  |          | OBJECTIVE            |  |
 | |       Mobility 78%      |          | Reach the town       |  |
 | |  Parts 3 · Scrap 18     |          | Unlocked this run: 2 |  |
 | +-------------------------+          +----------------------+  |
 +----------------------------------------------------------------+
```

No equipment strip while travelling. The objective and the run's progress wait
for a design of the run.

## 2. Third person, centred (the main view)

**State:** the camera and the panel are built; the framing by machine, the
silhouette and the strip are proposed.

Built: the camera in the middle, its height following the top of the machine;
its distance is 7 m for every machine.

```
 +----------------------------------------------------------------+
 | Test ground · wave 2                                [sound]    |
 | CHAIN x3  (2 s)                                                |
 |                           ▲ threat arrow                       |
 |                     hit arc ) +  ^ nose chevron                |
 |                                                                |
 |                        [ your machine ]                        |
 |                    ◆ Component recovered                       |
 | +-------------------------+ [TURRET GUN] [1 SAW   ] +-------+  |
 | | [sil] CORE ████░ 64/80  | [ready     ] [stopped ] |DRONES |  |
 | |       Mobility 78% Car  |                         |Attack |  |
 | |  × Track stopped        |                         | 2 · 7 |  |
 | |  Parts 3 · Scrap 18     |                         +-------+  |
 | +-------------------------+                                    |
 +----------------------------------------------------------------+
```

- **Framing by machine:** the distance also follows the machine's size, so that
  a larger one is not cut and a smaller one is not lost. First value: at the
  starting pitch the machine takes at most a third of the screen's height, and
  the crosshair stays 24 px clear of it, as the camera design asks. The aim does
  not change.
- The wave line is there only while waves are.
- The saw and the drones appear only when the game has them and the machine
  carries them.

## 3. From the seat

**State:** the gunner's seat is built in Godot and in review; the cabin is
designed and not built; this HUD for them is proposed.

Two seats, already designed. The **gunner's seat** is approved and in review
(#362). The **pilot's seat** asked now is the **driver's cabin** of the same
design. The owner had chosen to decide on it after trying the gunner's seat, and
on 2027-01-01 chose to have it built (question 4); the option chosen said "as
soon as features resume", which now means after the plan of the move.

### Gunner's seat

```
 +----------------------------------------------------------------+
 | Test ground · wave 2                                   [sound] |
 |  ============================================================  |
 |  |                       ▲ threat arrow                     |  |
 |  |                                                          |  |
 |  |             hit arc )     +     ^ nose chevron           |  |
 |  |                                               ________   |  |
 |  |                      short notice       =====|  gun   |  |  |
 |  ==============================================|________|====  |
 | +-------------------------+ [TURRET GUN]             +-------+ |
 | | [sil] CORE ████░ 64/80  | [ready     ]             |DRONES | |
 | |  × Heavy cannon stopped |                          | 2 · 7 | |
 | |  Parts 3 · Scrap 18     |                          +-------+ |
 | +-------------------------+                                    |
 +----------------------------------------------------------------+
```

- The same HUD as in third person, with no machine in the middle: the gun is
  seen at the right, and the strip stays against the machine panel, clear of it.
- The edges of the small cabin turn with the aim, not with the head when looking
  round (the right button in #362; the middle one is chosen, #468), and go when
  the turret does. The view stays.
- The edges, the chevron and the arc are built in #362. The line that names a
  part stopped or lost is in the approved first person design
  ([`first-person-design.md`](first-person-design.md)) and is not built (#356).
- To check on a capture, once one may be made: that the gun covers neither the
  drone panel nor the crosshair.

### Driver's cabin

```
 +----------------------------------------------------------------+
 |╲ roof edge                                          [sound] ╱  |
 | ╲                          ▲ threat arrow                  ╱   |
 | |                             +                            |   |
 | |                                                          |   |
 | |                       short notice                       |   |
 | |====================== bonnet ============================|   |
 | | +-------------------------+ [TURRET GUN]    +----------+ |   |
 | | | [SIL, larger] CORE 64/80| [ready     ]    | DRONES   | |   |
 | | |  × Track stopped        |                 | 2 · 7    | |   |
 | +-+-------------------------+-----------------+----------+-+   |
 +----------------------------------------------------------------+
```

- The machine is out of sight, so the **silhouette is larger** (first value: a
  half more) and shows where the last hit came from.
- The HUD stays flat on the screen. Instruments drawn inside the cabin would be
  too small to read.
- The cabin's posts stay in the outer 15% of the width and cross nothing of the
  HUD.

## What exists, what is planned, what to decide

| Feature | State | Source |
|---|---|---|
| Core bar and number, red on a hit | Built | #331 |
| Mobility and steering, parts and scrap | Built | #331 |
| Sound button, muted by default | Built | #266 |
| Wave line | Built; waves are a test | #331 |
| Arrows to enemies out of view | Built | `threat_indicator.gd` |
| Mark and line on the enemy's core | Built | #182 |
| Crosshair out of reach, gun that tilts | Built, not merged: waiting for the owner's trial | #351, #364, [`gun-reach-design.md`](gun-reach-design.md) |
| Marker over what can be collected; pickup message | Built | `salvage_marker.gd`, `arena.gd` |
| Centred camera, look round | Built on the right button; the middle one chosen, not built | #341, #468 |
| Stopped or lost part, in words | Approved, not built | #356 |
| "Wave cleared" panel: parts, unlocked, scrap | Built | #390 (#304) |
| Gunner's seat | In review | #338, #362 |
| Nose chevron and hit arc, in both views | Approved; built, in review | #362, [`first-person-design.md`](first-person-design.md) |
| Driver's cabin | Designed; the owner wants it built; waits for the plan of the move | #327, question 4 |
| Ammunition counter | Approved, not built | [`ammunition-plan.md`](ammunition-plan.md) |
| Chain multiplier | Approved, not built | wiki |
| Saw on its own key | Approved, not built | #342 |
| Drones: attack, suicide, repair | Approved, not built, after ammunition | #299 |
| Score | Approved, not designed | wiki |
| Silhouette with module states | Proposed here | |
| Strip of weapons and their state | Wanted by the owner; not built | question 2 |
| Numbered slots with keys | Wanted by the owner; keys `1`-`4` proposed, which part takes which is open | question 2, #468 |
| Framing by the machine's size | Proposed here | |
| Overworld HUD | Places only; the overworld is not built | |
| Minimap, objective, run progress | Not designed | |
| Drone orders explore, follow, recover | Wanted by the owner, not designed; may depend on the module | question 1 |

## Order of building

Each step is small, has its captures and is tried by the owner before the next.
When a step starts, and in which engine, is for the plan of the move.

1. The stopped or lost line (#356). S.
2. The concept's look on the panel that exists: shapes, icons, type. S.
3. The silhouette with module states. M.
4. The strip of weapons and their state. S. The numbered slots come with the
   rules of what they use.
5. Framing by the machine's size (camera). S.
6. The same HUD checked from the gunner's seat, once #362 is in. S.
7. With their systems, not before: ammunition, chains, saw, drones, cabin,
   overworld, map.

## Review with the owner

On Discord and in lena's chat, one question at a time, A or B.

1. Drones: **A)** the approved attack, suicide and repair; **B)** also orders
   explore, follow and recover, which nora would design (A proposed).
   **Answered** by the owner on the department's Discord, 2027-01-01: «b ma
   potrebbe dipendere dal modulo». Open for the design of the orders: which bay
   has which, and whether they are given during a fight, which the approved
   rule (one programme a bay, not changed in a fight) does not allow today.
2. Bottom of the screen: **A)** the mounted weapons and their state, with no new
   keys; **B)** numbered slots with keys, as in the concept, which needs new
   game rules (A proposed). **Answered** by the owner on the department's
   Discord, 2027-01-01: «A e B, non sovrapposti».
3. Text on screen: **A)** English, as today; **B)** Italian, as in the concept.
   **Answered** by the owner on the department's Discord, 2027-01-01:
   «inglese», and then, in lena's chat: «Solo inglese per ora».
4. Driver's cabin: **A)** still decided after trying the gunner's seat; **B)**
   build it, as soon as features resume (A proposed). **Answered** by the owner
   in lena's chat, 2027-01-01: «B».
