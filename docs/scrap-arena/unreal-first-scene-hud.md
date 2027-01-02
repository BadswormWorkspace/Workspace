# Scrap Arena in Unreal: a sketch of the first scene's HUD

Issue #485, by lena, 2027-01-02. **A proposal, on paper: not built, and not approved element by
element.** It draws what [the scene's page](unreal-first-scene.md#what-is-on-the-screen) lists, taken
from lena's answer on #487, and adds no element. The two ways the scene goes wrong are proposed by dante,
with lena's words, in [the scene's page](unreal-first-scene.md#when-it-goes-wrong). The places follow the
[HUD design](hud-views-design.md); the two lines that are new for this scene, keys and objective, are
put at the top left here. Words on screen are in English.

## 1. At the start (0 to 25 s)

```
 +------------------------------------------------------------------------+
 | WASD drive · Mouse aim · Left fire · M sound                           |
 | Cut off the tank's turret                              M  Sound: off   |
 |                                                                        |
 |                                                                        |
 |                                   +                                    |
 |                                                                        |
 |                            [ your vehicle ]                            |
 |                                                                        |
 | +-- MACHINE ------+  +-- HEAVY CANNON --+                              |
 | | CORE ████████ n |  | ready            |                              |
 | +-----------------+  +------------------+                              |
 +------------------------------------------------------------------------+
```

`n` stands for the core's number, written as in the HUD design: `80 / 80`.

## 2. Firing (25 to 45 s)

Here the keys line has faded after the first shot. That is a proposal, from lena's answer on #487; the
scene's page does not say it.

```
 +------------------------------------------------------------------------+
 | Cut off the tank's turret                              M  Sound: off   |
 |                                                                        |
 |                                   +                                    |
 |                            [ your vehicle ]                            |
 | +-- MACHINE ------+  +-- HEAVY CANNON --+                              |
 | | CORE ████████ n |  | ▓▓▓▓▓░░░░░       |                              |
 | +-----------------+  +------------------+                              |
 +------------------------------------------------------------------------+
```

The bar fills between two shots, then reads `ready`. Nothing is reloaded.

Where the cannon cannot reach the point aimed at, as when too near the tank, the crosshair's four arms
give way to a struck circle with its words, as designed and built in #364, which is not merged and which
the owner has not tried:

```
                                   ⊘
                          Too low for your gun
```

#364 has two more lines for the same shape: `Too high for your gun` and `Your gun cannot turn that far`.
The words are shown only while the turret has to be cut off, the phase `cut`. Once the turret is off, and
when the scene is over, the struck circle stands alone. The rule is a proposal, after the first opening of
#545 on the build of `0fa2f688`; the later code of #545 already does this (`ScrapHud.cpp` at `76e065d1`),
is not merged and has not been seen on screen.

## 3. The turret is off (45 to 60 s)

```
 +------------------------------------------------------------------------+
 | Collect the turret                                     M  Sound: off   |
 |                                                                        |
 |                                   +          ◇ Turret                  |
 |                                             [ turret on the ground ]   |
 |                            [ your vehicle ]                            |
 | +-- MACHINE ------+  +-- HEAVY CANNON --+                              |
 | | CORE ████████ n |  | ready            |                              |
 | +-----------------+  +------------------+                              |
 +------------------------------------------------------------------------+
```

## 4. Collected

```
 +------------------------------------------------------------------------+
 |                                                        M  Sound: off   |
 |                                                                        |
 |                                   +                                    |
 |                            [ your vehicle ]                            |
 |                            Turret recovered                            |
 |                                                                        |
 | +-- MACHINE ------+  +-- HEAVY CANNON --+                              |
 | | CORE ████████ n |  | ready            |                              |
 | +-----------------+  +------------------+                              |
 +------------------------------------------------------------------------+
```

`Turret recovered` stays 3 s. Then the same line reads
`Done · Enter to play again`: one notice at a time, as in the HUD design. `Enter` does nothing during
those 3 s: it works from when the line asks for it.

The crosshair stays here as in 5: [dante proposes](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8301302192)
that the player still drives and fires once the scene is over, and a crosshair gone while the gun still
fires would look like a fault.

## 5. It goes wrong

```
 +------------------------------------------------------------------------+
 |                                                        M  Sound: off   |
 |                                                                        |
 |                                   +                                    |
 |                            [ your vehicle ]                            |
 |              The tank's core went first · Enter to try again           |
 |                                                                        |
 | +-- MACHINE ------+  +-- HEAVY CANNON --+                              |
 | | CORE ████████ n |  | ready            |                              |
 | +-----------------+  +------------------+                              |
 +------------------------------------------------------------------------+
```

| What happened | The line |
|---|---|
| The tank's core goes while the turret is still on | `The tank's core went first · Enter to try again` |
| The turret comes off and no longer works, or is destroyed while still on | `The turret broke · Enter to try again` |

- The line takes the place of the short notice and stays until `Enter`. The objective's line goes away
  meanwhile, and so does the diamond: there is nothing left to collect.
- It says **the tank's** core because the only `CORE` on the screen is the player's own.
- If both happen at once, one line only: `The turret broke`, since the turret is what the scene asks for.
- `Scrap +N` is not shown: as the scene's page proposes, the scene never ends with scrap.

## To hold to

- No panel or line lies in the middle 40% of the screen; the crosshair and the marks of the world do.
- At 1600 × 900 no text under 16 px, on a 60% black backing.
- The keys line names only what works in the packaged scene.

## Not drawn

- `Middle look round`: the middle button is chosen and [not built](hud-views-design.md), so the words
  are left out; they go back when it works.
