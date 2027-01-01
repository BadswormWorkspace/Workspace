# Scrap Arena: first prey, learning to salvage in play

Design for issue #303, 2026-12-31, by nora-game-designer. **Approved by the
owner** the same day, in nora-game-designer's chat: asked whether to approve
this design and that of weapons and drones (#299), the answer was "si a
entrambi". It changes no code: the build is #304.

Marks: **owner** (decided by the owner, cited), **data** (read from the game),
**measured** (with its evidence), **worked out** (arithmetic on data), **first
value** (the game designer's call, changed by the play test).

It brings together, without redoing them: `first-encounter-proposal.md` (rex),
`onboarding-salvage-audit.md` (lena), `progression-measurement-plan.md` (iris),
`salvage-rule-design.md` (#255, pull request #301). kai's own note on the
proposal is not in the repository yet: this document is to be checked against
it.

## In one paragraph

The first enemy is one siege tank, as today. Brackets on the screen mark its
neck, the ring that holds the turret, and a line says that breaking it drops the
cannon whole. The player breaks it, drives to the turret and has a cannon. The
tank, without weapons, rams; the player kills its core, and sees the rest become
scrap and one block to unlock. In a single fight they have met the three things
an enemy gives: a **part**, some **scrap**, an **unlock**.

## What the owner decided

On 2026-12-31, in nora-game-designer's chat. The words in brackets are the
options the owner chose.

| Question | Answer |
|---|---|
| Which part is the first prey | the cannon with its turret ("Cannone con torretta") |
| How the player learns where to shoot | a mark on the neck and a short line ("Segno sul collo e frase"). The option said that it is one help more than the short lines the owner had chosen before |
| What limits the unlocks | one for each core kill, picked by the player ("Uno scelto per nucleo"). Blocks taken off before all unlock |
| Whether a lost run keeps its unlocks | yes ("Sì, restano") |

The opening stays "1, poi 2, poi il capo" (`opening-waves-design.md`).

**The waves are today's test,** not a decision on the game. The owner told the
partner the same day: "al momento e' test, non sappiamo se il gioco avrà anche
le ondate" (#318). So the lesson belongs to the **first enemy** the player
meets, in whatever frame the game ends up with. Here the waves say only when
things happen in the test: the pick and the panel come at the end of a fight,
the workshop between two fights.

## Why the cannon

- **It is the quickest thing to take.** With the vehicle's gun, from the front
  at 30 m, the neck breaks in 14 shots and the core in 29; shooting the cannon
  itself takes 60 and destroys it (measured, `balance-matrix.md`).
- **It comes off with no harm done to it.** The shots go to the neck, so turret
  and cannon fall as they were.
- **It does something the first gun does not:** its shell explodes and opens a
  hole about 1 to 1.5 m across in a brick wall (measured by the plan's probe,
  `evidence/explosive-shell-235.md`; the code is #243).

**Its weak side.** Against a robot the cannon deals 30 damage a second, the
vehicle's gun 50 (data), and it slows the vehicle from 14 to 11.5 m/s (worked
out, `balance-matrix.md`). As the only gun it is a different tool, not a better
one. So the game shows at once what it is for (the second fight, below), and the
play test asks whether the prize was worth it. The numbers are not touched here:
the cannon's rate of fire is a question the owner left open (P4).

## The flow of a run

### The first enemy: one siege tank (wave 1 of the test)

| Step | What happens | What the player sees |
|---|---|---|
| 1. Meet | the tank appears, and does not fire for the first 2.5 s (data) | lena's lines on driving and firing, one at a time |
| 2. Aim | the crosshair meets the tank | the circle on the core, as today, with the word `CORE`. **New:** brackets around the neck, with the word `NECK`, and the line "Break the neck: the cannon comes off whole" |
| 3. Take | 14 shots on the neck: turret and cannon fall | the brackets close and go. "UNLOCKED: Heavy cannon, Turret. Drive to the ◆ to take them". A green diamond on the turret, with `Heavy cannon` beside it |
| 4. Danger | the tank has no weapons: it rams, after its warning (`disarmed-enemy-design.md`) | `Weapons 0` on its line, the warning on the ground and on the tank |
| 5. Finish | the player kills the core | the wreck burns; yellow diamonds, scrap |
| 6. Collect | they drive to the diamonds, in any order | the collected panel, below |

The turret can be collected in the middle of the fight or after it. Nobody has
to hurry: parts on the ground are lost only when the workshop opens (data).

**The collected panel** (lena's, with these words):

```
  WAVE 1 CLEARED
  PARTS TO USE (also unlocked)   Heavy cannon · Turret
  SCRAP                          63
  1 more part to unlock: choose it in the workshop
                                 Enter: workshop
```

A row `UNLOCKED` appears only for a part that is unlocked and not recovered,
such as one that came off incapacitated. On the screen the game always says
"part", never "block".

### The first workshop

1. **The pick comes first:** "Choose one to unlock", with the types left on the
   wreck that are not unlocked yet. After the first prey they are glacis, track,
   hull and engine deck.
2. Then the cannon, marked NEW, with what changes: damage a second, speed, arc,
   and "explodes: opens walls".
3. 63 scrap pays two upgrades to level 2, at 24 each (data, #257), or lost
   wheels at 12.

### The second fight: two siege tanks (wave 2 of the test)

- **The prize has a use.** With the cannon mounted, the line "Heavy shells
  explode: they open brick walls". For rex: a brick wall between the player and
  one of the tanks, that a shell opens. It helps the player, and is never the
  only way.
- **No brackets,** if the first enemy's neck was broken. Two necks are there to
  be found: this is where the player does it alone.
- Two cores killed, two picks.

### The last fight: the leader and one tank (final wave of the test)

- Nothing new is taught, and there is no mark.
- The leader's core ends the run, so what is taken off it cannot be used in the
  run. It still unlocks.
- The end screen asks the picks of the wave, then lists what this run unlocked,
  after a defeat too, and "Play again" starts from there.

### The next run

The cannon and the turret are unlocked, so the vehicle can start with them. The
brackets do not come back once a part has been taken off an enemy, ever, on this
computer.

## When it does not go that way

Nothing here is a failure, and nothing stops the run.

| The player | What happens |
|---|---|
| kills the core first | scrap and one pick, and the panel adds "Break what holds a part to use it now". The brackets are there again on the next enemy aimed at |
| shoots the cannon until it breaks | the cannon leaves scrap or its unlock, by its state; the turret can still be taken by the neck |
| breaks the neck and is then destroyed | the run is lost, the cannon stays unlocked: the next run can start with it |
| leaves the turret on the ground | Enter asks twice, as approved for the workshop |
| plays the tank | the same, but it already has a cannon: the second one is a weaker prize. The pilot is judged on the vehicle, the default |

## The mark and the words

- **The brackets:** four white corners with a dark edge around the ring, as
  large as it looks from there and never under 24 pixels at 900 lines (first
  value). They are drawn over the tank, like the core's circle, and only on the
  enemy aimed at.
- **Circle and brackets differ by shape and by word,** never by colour alone.
- **They close by a quarter** when the ring loses health (first value), so the
  player sees that shooting there works.
- **They show** while no part has ever been taken off an enemy.
- **"Neck", not "ring":** rex found that "ring" can mean the core's circle or
  the turret ring. The game says "neck" for the part and "circle" for the mark.
- **Where the words sit:** `NECK` above its brackets, `CORE` below its circle,
  so they part even when the marks are close. Neither covers the crosshair, and
  both have a dark outline or backing.
- **One line at a time:** the warning of a shot comes first, and the line on the
  neck waits for it to end.
- Lena's line on the core mark is no longer needed: by the time the brackets are
  gone the player has broken what holds a part, and `CORE` names the circle.

## How long the unlocks last

The first kill used to unlock seven types. Now:

| How the first tank ends | Unlocked after the first enemy |
|---|---|
| Neck first, then the core | 3 of 7: cannon, turret, and one picked |
| Core only | 1 of 7 |

**A run won can still finish them all:** two by the first neck and five picks,
one for each core (worked out). A run lost in the second wave leaves about three
or four. So the limit gives the first evening something to unlock, not the
tenth. To last longer the game needs enemies that carry other blocks, which is
also what the wanted board (#306) needs to have something to hunt.

**A pick must be worth something.** The workshop's slots, once built, may leave
hull and engine deck with no place on any machine
(`first-ten-minutes-design.md`). A type with no place is not offered, and the
seven become five.

**Playing the first wave again and again is allowed, in the test (owner).** iris
pointed out, after the approval, that since a lost run keeps its unlocks, a
player can clear the first wave, restart and pick one part each time. Worked
out: five first waves unlock all seven types, four by the neck and one by the
core, since a broken ring cannot be picked. That is what one won run gives.
Offered to leave it (A), or to give each wave's picks only the first time it is
cleared (B), the owner answered "A" on 2026-12-31, in nora-game-designer's chat.
It holds for the test, and is looked at again when the game has its own frame
for the fights, or enemies that carry other parts: those belong further on, so
that they are reached by playing on.

## What the build needs

| Piece | From | Without it |
|---|---|---|
| The salvage rule: a core kill leaves scrap | #255, code to come | the lesson is false: a core kill still gives every part |
| Incapacitated modules | #289 | the unlock-only outcome does not exist |
| The explosive shell | #243 | the prize has no use of its own |
| Collected panel | `onboarding-salvage-audit.md`, improvement 1 | the reward passes in a three-second line |
| Unlocks and "a part was taken off" kept on disk | new, small | the second run forgets everything |

**#304 in two parts, each playable:** first the brackets, the line, the panel
and the pick, with unlocks that last until the game is closed; then the unlocks
on disk and the start of the next run. The play test of #305 can use the first
part.

## How it is checked

**On the build, without a person**

- The brackets show only on the aimed enemy, only until the first part comes
  off, and never on a tank behind a building.
- A bot that fires at the neck, then at the core: a cannon and a turret
  collected, both unlocked, 63 scrap at most, one pick offered. The same bot
  firing at the core only: 84 scrap, one pick, no part.
- At 10, 25 and 45 m, captures show circle and brackets apart from each other.
- Brackets, words and line meet U6 and U7 (`first-ten-minutes-design.md`).

**With a person who has not seen the game** (#305; first values)

| Question | Passes when |
|---|---|
| Do they take the prey? | they break a neck before a core, on the first enemy or in the second fight, with no help |
| Do they know what they got? | in the first workshop they say which is a part, which is scrap and which is an unlock |
| Do they do it again? | from the second fight on they go for a neck with no brackets on it |
| Was it worth it? | they say what the cannon does that the gun did not, and whether they would keep it |

One tester tells whether something is broken, not how many players will
understand. If the first question fails, the next thing to try is rex's wreck
near the start (`first-encounter-proposal.md`, proposal B). If the last one
fails, it is the cannon that has to change, not the lesson.

## Not in this design

- The wanted board (#306), new enemies and new modules.
- The slots of the workshop, and the changes to the fight HUD (lena).
- What limits the starting configuration: iris's question 2 in
  `progression-measurement-plan.md`. It has to be answered before the second
  part of #304.

## To know at the trial

**The prize is a different gun, not a stronger one.** If it disappoints, the
answer is its rate of fire (P4), which is the owner's.
