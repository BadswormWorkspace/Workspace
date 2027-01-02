# Scrap Arena in Unreal: a sketch of the first scene's HUD

Issue #485, by lena, 2027-01-02. **A proposal, on paper: not built, and not approved element by
element.** It draws what [the scene's page](unreal-first-scene.md#what-is-on-the-screen) lists, taken
from lena's answer on #487, and adds no element. The places follow the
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

`n` stands for the core's number.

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

Too near the tank for the cannon to reach, the crosshair's four arms give way to a struck circle with
its words, as designed and built in #364, which is not merged and which the owner has not tried:

```
                                   ⊘
                          Too low for your gun
```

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
 |                            [ your vehicle ]                            |
 |                            Turret recovered                            |
 |                                                                        |
 | +-- MACHINE ------+  +-- HEAVY CANNON --+                              |
 | | CORE ████████ n |  | ready            |                              |
 | +-----------------+  +------------------+                              |
 +------------------------------------------------------------------------+
```

`Turret recovered` stays 3 s. Then the same line reads
`Done · Enter to play again`: one notice at a time, as in the HUD design.

## To hold to

- No panel or line lies in the middle 40% of the screen; the crosshair and the marks of the world do.
- At 1600 × 900 no text under 16 px, on a 60% black backing.
- The keys line names only what works in the packaged scene.

## Not drawn, and open for the scene

- `Middle look round`, which the scene's page lists in its keys line. The middle button is chosen and
  [not built](hud-views-design.md), so the words are left out here; they go back when it works. The
  page's line wants the same correction.
- The scene's page says that if the tank's core goes first the scene says so and starts again with
  `Enter`. Its words are not written.
- `Scrap +N` takes the place of `Turret recovered` if the part breaks. The page does not say whether
  this scene can end that way, nor what the objective then reads.
