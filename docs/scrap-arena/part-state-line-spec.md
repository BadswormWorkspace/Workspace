# Scrap Arena: the HUD line for a stopped or lost part

Issue #356, by lena, 2027-01-01. A specification on paper, to build in Unreal.
Nothing here is built, and no Godot feature, engine run or picture was made.

**[Approved]** points at where the owner approved it. Everything else is
**[Proposed]**, and every number is a first value.

## What it is for

The player's gun falls silent, or the machine turns badly. Without looking for it
on the machine, the player reads which part, whether it is still there, and what
can be done.

## What is approved

| What | Source |
|---|---|
| A line in the fight's HUD panel names the part: `Heavy cannon stopped` for as long as it is, `Wheel lost` for 4 s. In first person, and in third person too: «one HUD, not two» | [first person design](first-person-design.md), approved with #327 |
| The panel, and in it a line of 20 px at 900 lines, on a 60% black backing | [combat HUD](combat-hud-handoff.md), the owner's "si" |
| Under 60% of its cubes a part stops: it does nothing and stays on the machine | `direction.md`, «The level of damage decides a block's state»: the owner answered "B", whose words are «Sotto il 60% il pezzo si ferma del tutto» (#289) |
| The text on screen is in English only, for now | `direction.md`, #391 |

## The two states

| State | When | What the line means |
|---|---|---|
| **Stopped** | under 60% of the cubes, and not yet lost | it is there and does nothing; it can work again |
| **Lost** | under 25% (30% for the ram and the glacis), a section cut through, or no path left to the core | it has come off; not back in this fight |

The thresholds are the Godot game's ([rules and numbers](baseline-rules.md)) and
are carried over as they are. A wheel never stops: it is lost with the first cube.
The core has no line, since losing it ends the run. Hull and cabin have no
function that stops, so only `lost` can be said of them.

The `stopped` line needs that state in the build (#289, the
[first person design](first-person-design.md)); until a build has it, only `lost`
is shown.

## The line [Proposed]

The lines sit at the top of the machine panel and **grow upwards**, so that the
core bar never moves.

```
 +--------------------------------------------------+
 | [ ] Wheel lost                                   |
 | × Heavy cannon stopped · repaired at the workshop|
 | CORE ██████████████░░░░  64 / 80                 |
 | Weapons 1 · Mobility 78% · Car                   |
 | Parts 8 · Scrap 12                               |
 +--------------------------------------------------+
```

- **Words and a mark, no colour needed:** `×` before a stopped part, a dashed box
  (`[ ]` in the sketch) before a lost one, as on the silhouette of the
  [HUD design](hud-views-design.md).
- **The name is the part's own.** With the turret ring stopped and the gun on it
  working, the line says `Turret ring stopped`, never the gun
  ([look of a stopped part](stopped-part-and-warning-look.md)).
- **When:** within 1 s of the change, at the same moment as the signs on the
  machine. `Weapons` and `Mobility` change with it.
- **No blinking.** The line appears once, with a short fade.
- **Sound** is teo's. The game starts muted, so the line alone is enough.

### Several at once

| Rule | |
|---|---|
| Lost parts | one line for what fell in the last 4 s: `Wheel lost`, `2 wheels lost`, or `Turret lost +1` |
| Stopped parts | at most two lines: weapons first, then what moves the machine, then the rest; `+2 stopped` ends the second |
| A stopped part is then lost | its stopped line goes, and it is counted in the lost line |

Never more than three lines. `×` is not used to count: it means stopped.

### What can be done

One hint, after the first stopped line only.

| The build has | Hint |
|---|---|
| no repair in the field | `repaired at the workshop` |
| repair in the field, and material is held | `hold R while still` |
| repair in the field, and no material | `repaired at the workshop` |

Repair in the field is approved
([chains and materials](chains-and-materials-design.md)); that the owner's `R` is
its key is lena's reading of the answer on #468, which nora is to confirm. It
works on parts still mounted, so on stopped ones and never on lost ones.

A lost part gets no hint: in a fight there is nothing to do.

### Going away

| Change | On screen |
|---|---|
| A stopped part works again | its line goes within 1 s; the notice line says `Heavy cannon working again` for 3 s |
| The wave ends | all the lines go |
| The run ends | all the lines go |

## On an enemy

No line. The signs on the machine say that a part has stopped. The only words are
those of the analysis on `Tab`, proposed in #469.

## What the HUD needs from the game

One message at each change of state of a part of the player's machine: which part,
its name for the screen, the new state, and why it was lost if it came off with
another. The HUD keeps the timers and reads no cubes. How it is sent in Unreal is
ilan's.

## How it is checked

None has been run: there is no Unreal build of the HUD.

| Check | Passes when |
|---|---|
| A gun taken under 60% | within 1 s its line shows with `×` and `Weapons` goes down by one |
| The same gun repaired over 60% | the line goes, and the notice says it works again |
| A wheel hit | `Wheel lost` for 4 s, never `stopped` |
| A turret destroyed with its gun on it | one line counts both |
| Three parts stopped and one lost | three lines, the weapon first among the stopped |
| The ring stopped, the gun working | the line names the ring |
| A picture without colour, sound off | stopped and lost are told apart |
| 900 lines | nothing under 20 px; the core bar has not moved |
| With a person | after the gun stops, they say within 10 s why it no longer fires |
