# Scrap Arena in Unreal: the first scene's HUD, state by state, with contrast and colour

Issue #485, by lena, 2027-01-02. **A proposal, on paper: nothing is built or run in the game.** It puts
in words the eight states of lena's local mock, which is not in this repository, and checks the mock's
colours. It adds nothing on screen and no rule. The drawings are in
[the HUD sketch](unreal-first-scene-hud.md); the words for the two wrong endings and for `Enter` are
completed in [#519](https://github.com/BadswormWorkspace/Workspace/pull/519); the data is proposed in
[#533](https://github.com/BadswormWorkspace/Workspace/pull/533).

## In short

- Every state is told apart by **words or shapes**; nothing is told by colour alone, nor by sound.
- **The backing of the panels should be at least 72% black.** At the 60% of the
  [HUD design](hud-views-design.md), also a proposal, three of the four text colours are too faint over a
  bright picture. The mock uses 74%.
- **The crosshair and the diamond need their dark outline:** over a sunny ground their own colour
  almost vanishes.

## The eight states

On screen in every state: `M  Sound: off` (or `on`) at the top right; at the bottom left the `MACHINE`
panel with the core's bar and `80 / 80`, and beside it the `HEAVY CANNON` panel with its bar and `ready`
when it can fire. The keys line and the objective are at the top left. The notice is one line in the
lower part of the screen, outside the middle 40%.

| | State | Top left | At the aim and in the world | Notice | `Enter` |
|---|---|---|---|---|---|
| 1 | Start | the keys line, then `Cut off the tank's turret` | crosshair | none | nothing |
| 2 | Firing | `Cut off the tank's turret`; the keys line is gone | crosshair | none | nothing |
| 3 | Out of reach | `Cut off the tank's turret` | a struck circle in place of the crosshair, with `Too low for your gun` under it | none | nothing |
| 4 | The turret is off | `Collect the turret` | crosshair; a diamond with `Turret` over the loose turret | none | nothing |
| 5 | Collected | nothing | crosshair | `Turret recovered`, 3 s | nothing |
| 6 | Done | nothing | crosshair | `Done · Enter to play again` | starts again |
| 7 | The tank's core went first | nothing | crosshair | `The tank's core went first · Enter to try again` | starts again |
| 8 | The turret broke | nothing | crosshair | `The turret broke · Enter to try again` | starts again |

- In 2 the cannon's bar fills in the 1.5 s between two shots, and `ready` is gone until it is full.
- In 3 the other two lines of #364, `Too high for your gun` and `Your gun cannot turn that far`, take the
  same place. Without a reason the sign is shown alone.
- **Proposed rule, already in the code:** the words show in state 3 only, that is while the phase is
  `cut`. In states 4 to 8 a point the cannon cannot reach shows the struck circle alone. At the first
  opening of #545, on the build of `0fa2f688`, `Too low for your gun` stayed on the screen over
  `Turret recovered`; close to the loose turret it would say so all the time. The later code of #545
  already keeps the words to `cut` (`ScrapHud.cpp` at `76e065d1`); it is not merged, and has not been
  seen on screen.
- `Enter` leads back to 1, the keys line included: it goes again at the first shot.
- In 7 and 8 the diamond is gone. If both happen at once, 8 is shown.
- In 5 to 8, the phases `done` and `failed`, the crosshair stays: [dante proposes](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8301302192)
  that the player still drives and fires in both, and that only `Enter` waits. `done` begins when the
  turret is collected, so 5 is in it.

## Colour blindness

| What must be told apart | By colour | Also by |
|---|---|---|
| Core and cannon | cyan bar, amber bar | their names, their places, `80 / 80` against `ready` |
| Crosshair and out of reach | both white | the shape, and in `cut` the words |
| The turret to collect | a green diamond | the diamond's shape and the word `Turret` |
| Success and failure | a green or a pink edge on the notice | the words of the line |
| Cannon ready | amber | the full bar and the word `ready` |

Simulated, cyan and amber have nearly the same lightness with deuteranopia (1.0:1) and still differ in
hue; the green and pink edges both turn brownish (1.9:1). In both cases the words carry the meaning.

## Contrast

Text over a panel, against whatever is behind it. The aim is **4.5:1**, the WCAG figure for text of
normal size. "White" is the worst that a picture can put behind a panel.

| Text | 60% over a sunny sky | 60% over white | 74% over a sunny sky | 74% over white |
|---|---|---|---|---|
| White `#f4f1ea` | 5.8 | 4.6 | 9.1 | 7.7 |
| Light grey `#c9c5bc`, the keys line | **3.8** | **3.0** | 6.0 | 5.1 |
| Cyan `#2ee6d0`, the core's number | **4.2** | **3.3** | 6.5 | 5.5 |
| Amber `#ffb52e`, `ready` | **3.7** | **2.9** | 5.8 | 4.9 |

Over the grey morning's sky and ground every text is above 8:1 with either backing. From 72% all four
reach 4.5:1 over white.

Marks and bars, where the aim is **3:1**:

| | Figure | Result |
|---|---|---|
| Crosshair, white, over a sunny sky or ground | 1.4 and 2.0 | its black outline (21:1 with the white) must stay |
| Diamond, green `#6dff8a`, over a sunny sky or ground | 1.1 and 1.6 | the same: it needs its dark outline |
| A bar's fill against its empty track, normal and simulated | 5.3 to 7.4 | good |
| The empty track against the panel | 1.7 | faint: the bar's full length is hard to see. The number and `ready` say the same, so a thin light edge would be a help, not a need |

## For others

Not HUD, seen with the same sums: in the mock's plain shapes the player's grey vehicle and the ochre tank
have nearly the same lightness (1.1:1), so without hue only their shapes tell them apart. The tank and its
turret differ more (2.2 to 2.6:1). The colours are those of [the scene's page](unreal-first-scene.md); the
real materials and light are mira's and silas's.

## Still open

- `Turret recovered` against the 33 scrap of the garage's rules, and a word for the cannon: for nora and
  dante (the data page, #533).

## How it was checked, and what was not

- Contrast by the WCAG 2 formula for relative luminance, from the mock's colour values given above, with
  the backing `#0a0c0e` laid over each ground: sunny sky `#cfd8e6`, sunny ground `#c9b48e`, grey sky
  `#4a5058`, grey ground `#3d3a36`. The backing is laid over in sRGB, as a browser does it, and the
  luminance is taken from the result.
- Colour blindness by the model of Machado, Oliveira and Fernandes (2009) at full severity: protanopia,
  deuteranopia and tritanopia, its matrices applied in linear RGB.
- **Not checked:** no picture of the game exists yet, the grounds are flat placeholders, no person with
  colour blindness has looked, and Unreal may draw colours differently. To be measured again on the
  first captures.
