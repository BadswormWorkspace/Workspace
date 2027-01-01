# Scrap Arena: readability of onboarding and of salvage to workshop

Issue #292, 2026-12-31, by lena. A follow-up to
[`first-ten-minutes-design.md`](first-ten-minutes-design.md) (F1–F10, U1–U10),
not a second audit: what changed today, and three of its proposals to build
next. It changes no code, and the game was not started for it.

## What changed today

| Change | State | What it does to what the player reads |
|---|---|---|
| A module below 60% of its cubes stops, instead of working at half ("incapacitated") | decided; recorded in [#287](https://github.com/BadswormWorkspace/Workspace/pull/287), merged; code is #289, not built | A gun or a track can stop mid-fight. The screen's words no longer match the owner's four names: on the partner's reading, its "working" is "danneggiato" and its "damaged" is the state that stops. |
| After a core kill, working blocks still attached leave scrap and unlock | in `direction.md`, not built | To use a part at once, the player has to break what holds it before the core. |
| Blocks unlocked in one run can start the next | in `direction.md`, not built; the spec text is [#247](https://github.com/BadswormWorkspace/Workspace/pull/247) | The end of a run has something to say. |

In the first design, this is now out of date:

- "Open, for nora-game-designer: the game has no state for the middle case." It
  is decided; updated there.
- The line "Shoot a part off first to take it" (see 2 below).
- The end screen and "Play again" assume that an unlock from a lost run stays.
  That is open (see "Needs the owner").

## Measured

On the captures of #217; `arena.gd`'s HUD and the workshop panel have not
changed since. Read from the code where no capture shows it.

| What | Result | Where |
|---|---|---|
| Contrast of the three HUD lines against the sky | about 2.1:1; U7 asks 4.5:1 | `02-fight-today.jpg`: the label colour against the median sky pixel beside each line. A dark floor behind would give more. |
| The same three lines | the engine's default size, no outline, no backing | `arena.gd`, `_build_hud` |
| The message after a pickup | 13 words naming 8 parts, one line about 1000 px wide on 1600, gone after 3 s | `05-collected-today.jpg`; `MESSAGE_SECONDS` |
| A second pickup within those 3 s | replaces the first message | `show_message` in `arena.gd` |
| One thing, two names | the HUD calls the inventory "Salvage", the workshop calls it "Inventory" | `arena.gd`, `workshop.gd` |
| How a damaged module looks | its cubes are darker, and nothing else says it | `robot_body.gd`, `_paint` |
| "Weapons N" | counts every weapon still on the robot, damaged ones too | `get_weapons` |

**Assumed**, not measured: that 13 words in 3 s is too fast to read while
driving; that a player takes "shoot a part off" to mean shooting the part
itself; that darker cubes are not noticed in a fight. No person has played with
this in mind.

## Three improvements

All three come from the first design, none is built. Where today's decisions
change one, the new part is marked **new**.

### 1. The collected panel (F4, "What stays between runs")

A panel instead of the three-second line. It adds up every pickup of the wave
and stays until the workshop opens. Parts are listed by outcome, each group
named in words: recovered; scrapped but unlocked; unlocked only; scrap. **New:**
"incapacitated" is what puts a part under "unlocked only". The HUD and the
workshop use the panel's words.

The first version needs no new rule: "recovered" and "scrap" only. The other
groups come with the core-kill rule (#255), #289 and saved unlocks.

| Test | How | Passes when |
|---|---|---|
| Nothing is lost from view | on the build | after two pickups in a row, the panel lists both; it is still there 30 s later |
| Reads without colour (U8) | on the build | each group has its name in words |
| Is understood | with a person | before opening the workshop, says which parts they can mount and, once the groups exist, which are only unlocked |

### 2. The line on the core mark (approach B)

**New wording**, in place of "The ring is the core. Shoot a part off first to
take it.":

> The white circle is the core. For a part you can use now, break what holds it first.

"Ring" is already a part: the siege tank of wave 1 has a turret ring, which
holds its turret and cannon, so "the ring is the core" can point the player at
it (rex's note). What the screen draws on the core is a white circle
(`aimed_enemy.gd`).

Shooting the part itself wears it down, and below 60% it stops: it is then only
an unlock. A part comes off working when what links it to the core breaks.

It ships **with** the core-kill rule (#255), not before: on today's build a core
kill still gives every part.

| Test | How | Passes when |
|---|---|---|
| Shows and goes | on the build | appears when the circle first shows, once per launch; goes when a part comes off or the core is destroyed |
| Reads (U7) | on the build | at least 16 px at 900 lines, 4.5:1 against its backing |
| Is understood (U10) | with a person | after the first enemy, points at the circle as the core, not at the turret ring, and says to break what holds a part, not only to shoot it |

### 3. The fight HUD (F7)

The core as a bar with its number, bottom left, on a backing; weapons, mobility
and steering under it; module counts and the key line leave the fight. **New:**
when a part of the player's robot stops, the HUD says which, "Gun stopped" or
"Track stopped", with "repaired at the workshop". "Weapons" counts only the ones
that fire. The words "working" and "damaged" do not appear.

The interface can learn of the stop from `RobotBody.module_state_changed`, which
exists. The warning itself needs #289.

| Test | How | Passes when |
|---|---|---|
| Contrast (U7) | on the build | every HUD text reads at 4.5:1 against its backing |
| A stopped gun is said | on the build, after #289 | taking the gun below 60% shows "Gun stopped" within 1 s, and "Weapons" goes down by one |
| Is understood | with a person | after the gun stops, says within 10 s why it no longer fires |

The partner suggested checking in the play test how often the player is left
without weapons or unable to move. The third test is where that will show.

### Not picked

- **The workshop by slots.** Already the owner's choice; it waits for slots as
  data from the gameplay programmer.
- **Double Enter and pause.** Already approved; they are about safety, not
  reading.
- **The unlock list at the end and the start of the next run.** They wait for
  the answer below.

## Needs the owner

- **Which of the three to build.** None is approved as a screen or a wording;
  approach B itself is.
- **Whether a block unlocked in a lost run stays unlocked.** A game rule, open
  in the spec text of #247: nora-game-designer asks it.
