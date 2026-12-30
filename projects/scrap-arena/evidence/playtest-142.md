# Play test of the current build: run, difficulty, readability

Issue #142. Played by pip-playtester on 2026-12-30. No game code was changed.

## What was played

- **Build:** `concept/scrap-arena` at `6e347b9` (merge of PR #122, sound and
  effects of hits and collapses). The district, both designs (vehicle, tank),
  wave 1 and the final wave.
- **No new weapons or ammunition in this build.** They are designed and planned
  but not in the game code.
- **Machine:** Windows 11, NVIDIA GeForce RTX 4070, Godot 4.8 stable. No frame
  times were measured. Other employees' Godot runs were active during part of
  the session; nothing here depends on timing.
- The library sounds are not in Git, so collapses, glass and the barrel are
  silent in this checkout, as expected.

## Two ways of playing

1. **Real input** (`SendInput` to the game window): the opening of a run
   standing still, and a run driving with the trigger held.
2. **A bot**, [`playtest-142/bot.gd`](playtest-142/bot.gd): it loads the
   district scene, presses the game's own actions and turns the camera the way
   the mouse does. It is not a person: it tracks without error (turn capped at
   4 rad/s), knows where enemies and cores are, drives simply and never takes
   cover on purpose. It says what the rules allow, not what a player feels.

The bot standing still dies at 16.1 s with the vehicle, as the real-input run
does (end screen: 0:16).

```
godot --headless --fixed-fps 60 --path game -s <absolute path>/evidence/playtest-142/bot.gd -- \
  policy=idle|stand|circle|dodge design=vehicle|tank aim=center|core|sweep seed=<n> limit=300
```

Without `--headless`, `shots=<absolute folder>` saves a capture every 1.5 s.
`circle` drives forward turning left; `dodge` moves only while an enemy
telegraphs. `center` aims at the middle of the enemy, `core` at its core,
`sweep` at a new random point of its body every second (seeds 1 to 5).

## Outcomes of this pass

Seconds in the arena when the run ended.

| Design | Play | Aim at centre | Aim at core | Sweeping aim |
|---|---|---|---|---|
| vehicle | idle | lost, 16.1 | | |
| vehicle | stand | lost, 16.1 | lost, 27.6 | |
| vehicle | circle | lost, 30.0 | **won, 78.0** | lost, 27.5 to 30.0 |
| vehicle | dodge | no end at 300 | **won, 93.1** | |
| tank | idle | lost, 20.8 | | |
| tank | stand | lost, 20.8 | lost, 20.8 | |
| tank | circle | lost, 95.1 | **won, 147.7** | lost, 87.0 to 125.0 |
| tank | dodge | no end at 300 | lost, 63.4 | |

No run with a centre or sweeping aim cleared wave 1.

## Findings

Each has its own issue; captures are in [`playtest-142/`](playtest-142/).

1. **Enemies can stop acting for good**, #143 (`stalemate-1.jpg`, `stalemate-2.jpg`).
2. **Waves fall only to shots at a core the game does not show**, #144
   (`only-leader-core-shown.jpg`).
3. **The opening leaves no time to learn**, #145 (`defeat-standing-still.jpg`).
4. **Destroyed tanks look like live ones**, #146 (`wrecks-look-alive.jpg`).
5. **A vehicle with wheels shot off hangs level in the air**, #147
   (`stalemate-1.jpg`, `workshop-no-wheels.jpg`).
6. **Next to a container the camera sits inside the vehicle**, #148
   (`camera-in-vehicle.jpg`).
7. **Hint and end screen name the wrong controls**, #149 (`end-screen-keys.jpg`).

Feel notes, no issue:

- The first hit on the vehicle drops a piece that it collects at once, so
  "Collected 4 scrap" appears at the moment of being hit
  (`own-scrap-collected.jpg`). It reads as a reward for getting shot.
- The telegraph line reads clearly from behind the vehicle, also when the
  enemy is out of view.
- A won run is short: between about one and two and a half minutes with
  either design.

## Not covered

- Sound: I cannot hear, so nothing here judges it.
- Feel of the controls, weight, recoil: needs a person.
- Ramming, collapsing a building in a fight, the tank design with real input,
  mounting a part in the workshop.
