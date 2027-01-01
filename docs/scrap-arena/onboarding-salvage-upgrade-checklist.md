# Scrap Arena: play test checklist for onboarding, salvage and upgrade

Issue #294, by pip-playtester, 2026-12-31. A document only. No game, test or
benchmark was run to write it: the behaviour below is read from the code, and
the numbers come from the evidence listed under "What is measured".

- **Build described:** the game folder of `concept/scrap-arena` at `b0a0fe7`,
  rechecked on 2027-01-01 by reading what changed in the code since `d8c7685`.
  The game was not played. On a later build, check the figures again. The times
  measured by the bot come from earlier builds, before the cannon shells
  exploded (#243) and before the camera moved to the middle (#326), and were not
  measured again.
- **Waves are a test.** Asked about them, the owner told the partner on
  2026-12-31, as the producer relayed it: "al momento e' test, non sappiamo se
  il gioco avrà anche le ondate" (for now it is a test; we do not know whether
  the game will have waves). No criterion here depends on waves staying: today's
  waves are only how a scenario reaches a fight, its salvage and the workshop.
  Where `U2` or `U3` name a wave, read the first fight and the end of a fight.
  `direction.md` still records waves for the first version; this answer is newer.
- **Pass criteria:** none are new. `U1` to `U10` are the usability criteria of
  [`first-ten-minutes-design.md`](first-ten-minutes-design.md); `T4` is in the
  test plan of [`balance-matrix.md`](balance-matrix.md). Where neither applies,
  a scenario says "record" and has no pass rule.
- **Not here:** the replays of #221 and #265, which stay in their issues, and
  kai's proposals on the first ten minutes and progression.

## Before a session

From the repository root, in PowerShell. These commands were not run for this
document.

```powershell
git log -1 --format=%h                       # write it on the record sheet
npm run assets -- restore                    # models and sounds are not in Git
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --path projects/scrap-arena/game --import
& $godot --path projects/scrap-arena/game *>&1 | Tee-Object "$env:TEMP\scrap-play.log"
```

- **The game starts muted** (#262). `M`, or the button at the top right, turns
  the sound on; `-- --sound` at the end of the last command starts with it on.
  Whoever asks for the session says which one it is, and it goes on the record
  sheet.

- Import after every update of the checkout.
- Read the log after the session, not only the screen: the workshop once looked
  right and printed errors every frame (#208).
- Keys: `1` vehicle, `2` tank, `R` restart, `M` sound. In a fight, holding the
  right button looks round without moving the aim. In the workshop `Q`/`E`
  choose, `F` turn, click mount, right click take off, `U` upgrade or buy back,
  `X` scrap, `Enter` next wave.
- `U1` to `U4`, `U9` and `U10` need a **person who has not seen the game**, with
  no help. Do not explain the core, the ring or the salvage before the scenario
  that tests it.

## Onboarding

| ID | Set up and do | What the build does (from the code and earlier runs) | Judge with |
|---|---|---|---|
| ON-1 | Launch. Give no instruction. Time the first move, aim and shot. | The fight starts at once with the mouse captured; no title, no pause. The sound is off, and the button at the top right says so. | U1 |
| ON-2 | Vehicle, wave 1: do nothing. Repeat with the tank (`2`). | Defeat. A bot lasted 41.8 s in the vehicle and 51.3 s in the tank. | record the time |
| ON-3 | Wave 1: watch for the orange line on the ground. | It warns of the enemy's shot; with the enemy out of view, an arrow round the middle of the screen points to it. | U2 |
| ON-4 | Wave 1: let the tester aim where they like. Say nothing about the core. | A hollow white ring shows over the core of the enemy aimed at, with its name, core and weapons. The core's own cubes are yellow and show once the armour in front is gone. | T4 (what they aimed at, did they see the ring) |
| ON-5 | Lose a wave. Ask why they lost, then time the next run. | End screen; `Enter` or `R` plays again. | U9 |
| ON-6 | Press `R`, `1` and `2` during a fight; `Esc` during a fight. | Each of `R`, `1`, `2` restarts at once. `Esc` frees the mouse and the fight goes on. The key line names the right button for looking round. | U5 |
| ON-7 | Read every text at 900 lines and in a larger window. | Text does not scale with the window (lena, F10); the sound button does. | U6, U7 |

## Salvage

Start each from a cleared wave 1. A core kill of the siege tank is the shortest
way there. Cannon shells now explode and push loose pieces, salvage included
(read from the code): note on the record sheet when a piece is shot away before
it is collected.

| ID | Set up and do | What the build does | Judge with |
|---|---|---|---|
| SA-1 | Clear wave 1. Say nothing. Time until the salvage is taken. | A banner says to collect, then press `Enter`. A green diamond marks modules, a small yellow one scrap. A wreck out of view has no arrow. | U3, U8 |
| SA-2 | Drive to the wreck. | Within 2.5 m of any of its cubes, all of that piece is taken; the message is "Collected …". | record what the tester thinks they got |
| SA-3 | Leave a piece on the floor and press `Enter`. | The workshop opens and the piece is gone; only then does a message say it was lost. | U5 |
| SA-4 | Take a hit in wave 1 and watch the messages. | The vehicle's own lost cubes are salvage too, and can be collected as they fall. | record whether it reads as a reward for being hit |
| SA-5 | One run: destroy the core at once. Another: shoot the turret off at its ring first. Ask how to get a part to use. | Today both give parts: a core kill leaves all the tank's modules but the core. | U10, T4 |
| SA-6 | Collect a battered module and look at it in the workshop. | It comes back whole, at its level. | record |

**SA-5 and SA-6 change when #255 is built:** the owner decided that a core kill
leaves scrap (and unlocks), and that what a block gives depends on its state
(`projects/scrap-arena/direction.md`). Neither is in the game.

## Upgrade and workshop

| ID | Set up and do | What the build does | Judge with |
|---|---|---|---|
| UP-1 | First workshop after SA-2. Ask the tester to mount a part and say what changed. | A green ghost where it fits, red where it does not; the panel shows stats "now → with it". After mounting, the ghost stays and turns red (lena, F6). | U4, T4 |
| UP-2 | Before scrapping anything, point at a mounted module and press `U`. | With less than 24 scrap: "Upgrading … needs 24 scrap, you have …". | record |
| UP-3 | `X` on modules in the inventory until there is scrap; `U` on one mounted module, three times. | Level 2 costs 24, level 3 costs 48, then "… is at the highest level". Each level gives 25% more cube health and 20% more function. | record whether the tester can tell what got better |
| UP-4 | Mount a track on the vehicle, start wave 2, read the key line. | The vehicle steers as a tank and its top speed halves; lena saw the key line still name car steering (F1, at `432c3dd`). | U6, T4 (did a mount cost something you wanted) |
| UP-5 | With a wheel lost: point at the see-through wheel and press `U`. | 12 scrap buys it back; with no wheel at all and too little scrap, it takes what there is. | record |
| UP-6 | Finish wave 2 or restart, then open the workshop again. | Parts, levels and scrap last one run. A restart clears them. | record what the tester expected |

**The wheel price (UP-5) stayed at 12** when #257 doubled the upgrades: the
owner kept it, to be decided again after a play test. Record on UP-5 whether
the tester finds it cheap or dear beside an upgrade.

**UP-5 has no repeatable setup in a real window.** Losing a wheel in a fight is
chance. `tests/test_buy_wheel.gd` covers the rule headless, and the laptop run
of #197 set the state with a script that is not in the repository.

## Record sheet

One per session, posted on the issue that asked for it.

```
Date / commit / machine:
Tester:                      Has seen the game before (yes/no):
Robot (vehicle/tank):        Input (person / scripted / bot):
Sound (off / on):
ID | what happened | time | the tester's words | capture
T4: did a mount cost you something you wanted?
T4: did you aim at anything but the core? did you find the turret ring?
T4: vehicle or tank, and why?
```

## What is measured

Methods: **bot** (plays the game's actions headless, never misses, knows where
the core is), **scripted** (real window, input sent by a script), **person**.
None of the bot or scripted rows says how the game feels.

| Topic | Finding | Method | Where |
|---|---|---|---|
| Onboarding | Doing nothing in wave 1 lasts 41.8 s (vehicle) and 51.3 s (tank) | bot | [`playtest-172.md`](../../projects/scrap-arena/evidence/playtest-172.md), [`145-opening-waves.md`](../../projects/scrap-arena/evidence/145-opening-waves.md) |
| Onboarding | Standing still: defeat at 0:41. Trigger held on the turret: 0:44, no enemy destroyed | scripted, laptop | report on #197, item 1 |
| Onboarding | Firing at the middle of a siege tank stops at 20 of the core's 80 | bot | [`opening-145.md`](../../projects/scrap-arena/evidence/opening-145.md) |
| Onboarding | The launch-to-defeat journey and what gets in the way (F1 to F10) | states set by a script | [`first-ten-minutes-design.md`](first-ten-minutes-design.md) |
| Onboarding | The ring is found in captures at 10, 25 and 45 m | captures; no untold person | [`144-enemy-core-readout.md`](../../projects/scrap-arena/evidence/144-enemy-core-readout.md) |
| Salvage | Loose scrap at the first workshop: 0 to 8 in runs that cleared wave 1, before scrapping any module | bot | [`workshop-scrap-164.md`](../../projects/scrap-arena/evidence/workshop-scrap-164.md) |
| Salvage | Scrapping a whole siege tank gives 170; up to 510 before the last wave | measured, then worked out | [`balance-matrix.md`](balance-matrix.md) |
| Salvage | Being hit can show "Collected 4 scrap" at once | scripted | [`playtest-142.md`](../../projects/scrap-arena/evidence/playtest-142.md) |
| Upgrade | Raising every module to level 3: 720 (vehicle), 648 (tank) | measured | [`balance-matrix.md`](balance-matrix.md) |
| Upgrade | Salvage by driving over it, levels kept by a part that comes off (the costs it records are the old ones) | headless tests | [`stage-5.md`](../../projects/scrap-arena/evidence/stage-5.md) |
| Upgrade | A lost wheel bought back: scrap 15 to 3, top speed 8.1 to 12.0 m/s | state set by a script, then scripted | report on #197, item 2 |
| All | Rebuilding between fights is fun: "yes"; upgrades and bonus rules: "don't know" | person (the owner), M1 build `e732bd3` | [`stage-7.md`](../../projects/scrap-arena/evidence/stage-7.md) |

**The owner on 2026-12-31**, asked in pip-playtester's chat whether it was clear
where to hit a tank that would not fall, answered that it was not; they had seen
the yellow cubes of the core and no ring. Which build they played is not
confirmed, and the checkout they use had no ring until that afternoon. So this
is not yet a finding about the ring.

## What is assumed

- The `U` numbers are first values; lena states that no person was measured.
- Ten minutes hold several runs: taken from bot times, not from a player.
- A new player does roughly what a bot does. Nothing supports this.
- That upgrading changes how a fight goes enough to be noticed. No run has
  compared a level 1 and a level 3 robot in play.

## What needs the owner

1. **A person who has not seen the game**, for `U1` to `U4`, `U9` and `U10`.
   The owner has seen it, and was told about the core on 2026-12-31, so their
   runs cannot answer ON-4 as an untold player.
2. **A replay on a build with the ring** (ON-4): did they see it, and did they
   read it as the place to shoot?
3. **A judgement on upgrades** (UP-3): the last answer was "don't know".

Asked for these three in pip-playtester's chat on 2026-12-31, the owner answered:
"accettiamo lo stato attuale" (we accept the current state). pip reads it as:
nothing is asked of the owner now, and the three stay **not verified**. It is not
a judgement on the ring, on upgrades or on closing #144.
