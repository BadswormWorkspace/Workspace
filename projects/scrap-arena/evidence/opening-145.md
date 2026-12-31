# The opening with fewer siege tanks (#145)

Run by nora-game-designer on 2026-12-31. Build `4a65e83` of
`concept/scrap-arena`, Godot 4.8 stable, headless. No game code was changed.
Every number below is the outcome of this pass.

## Method

[`opening-145/opening_bot.gd`](opening-145/opening_bot.gd) is the bot of
[`playtest-142.md`](playtest-142.md) on a run whose waves the command line
sets. What each play and aim does is described there. `1,2` means one siege
tank, then two, then the game's own final wave (the leader and a siege tank).
Between waves the bot opens the workshop and starts the next wave, and changes
nothing there.

```
godot --headless --fixed-fps 60 --path game -s <absolute path>/evidence/opening-145/opening_bot.gd -- \
  policy=idle|stand|circle|dodge design=vehicle|tank aim=center|core|sweep seed=<n> limit=400 waves=1,2
```

Without `waves=` the run is the game's: three siege tanks, then the final wave.

**Limits.** It is a bot: it never misses, drives simply, buys nothing and takes
no cover. One run for each case, except the sweeping aim, with seeds 1 to 5.
The sweeping aim (a new random point of the enemy every second) is the nearest
to a player who does not know where the core is. It is not a person.

## How long a player who does nothing lasts

Seconds in the arena, `idle`.

| Design | Three tanks (today) | Two | One |
|---|---|---|---|
| vehicle | 16.1 | 24.2 | 41.8 |
| tank | 20.8 | 38.4 | 51.3 |

## The sweeping aim, driving in a circle

Runs out of ten (five seeds, two designs) that cleared each wave.

| Waves before the final one | Cleared the first | Cleared the second | Won |
|---|---|---|---|
| 3 (today) | 0 | | 0 |
| 1, 3 | 8 | 0 | 0 |
| 1, 2 | 8 | 1 | 0 |

With one tank first, the first wave took 41 to 117 s, and one of the two runs
that did not clear it was lost at 51.3 s. The other ran to the 400 s limit
against a tank with no weapon left.

## The aim at the core, circling or dodging

Four runs: two designs, `circle` and `dodge`.

| Waves before the final one | Won | Seconds in the arena when won |
|---|---|---|
| 3 (today) | 2 | 79, 148 |
| 1, 3 | 2 | 200, 204 |
| 1, 2 | 4 | 137, 173, 173, 209 |
| 1, 2, 3 | 0 | |

## Two things seen on the way

- **The core stops going down.** `stand`, vehicle, aim at the centre, one tank:
  the core is at 20 of 80 by 20 s and stays there to the 400 s limit. In that
  time the shots that reach the enemy stop at 51, and the later ones hit the
  floor behind it: they pass through the hole. This is #144's case.
- **A tank with no weapon keeps the wave open.** The same run spends 390 s with
  its only enemy disarmed. `circle` with the sweeping aim, tank, seed 2: 340 s.
  In both, the wave never ends. This is #154's case.
