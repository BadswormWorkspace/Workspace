# Scrap Arena: buying back a lost wheel

Design for issue #164, 2026-12-31, by nora-game-designer. It changes no code:
the build is proposed at the end.

Each number is marked **data** (read from the game, cited), **measured** (with
its evidence file), **worked out** (arithmetic on data), **first value** (the
game designer's call, changed by the play test) or **owner** (decided by the
owner, cited).

## The problem

A wheel that loses one of its five cubes is destroyed (data, `wheel.tres`,
`RobotModule.is_cut`). The workshop repairs only the modules still mounted, and
the enemies of the district are tanks, which have no wheels. So a vehicle that
loses a wheel is slower until the run ends.

| Wheels left | Top speed (worked out) |
|---|---|
| 4 | 14 m/s |
| 3 | 12 m/s |
| 2 | 8 m/s |
| 1 | 4 m/s |
| 0 | it cannot move |

## What the owner decided

On 2026-12-31, in nora-game-designer's chat, the owner chose "Si ricompra coi
rottami" (it is bought back with scrap), and confirmed it to the producer. The
option said that the player pays for a new wheel in the workshop with the scrap
collected, so losing one costs something without spoiling the rest of the run.
The options refused were a free wheel at each workshop, and leaving a lost
wheel lost.

## The price: 12 scrap a wheel

Set as the price of an upgrade to level 2 when both were 12. The upgrades cost 24
and 48 since #257 (data, `DesignRules.UPGRADE_COSTS`), and the wheel stays at 12
(owner, 2026-12-31, as the producer relayed it: asked whether it stays or goes to
24, with the advice to leave 12 and decide again after a trial, the answer was
"sii"). So **a wheel back costs half of making one module stronger**: losing one
sets the player back less than before.

What 12 scrap is worth, by what the workshop gives for a siege tank's modules
(data, `Inventory.SCRAP_PER_CUBE`, 0.5 a cube):

| Module scrapped | Scrap | Wheels it pays |
|---|---|---|
| hull | 56 | 4 |
| turret | 33 | 2 |
| track | 24 | 2 |
| engine deck | 13 | 1 |
| glacis | 8 | none alone |
| turret ring | 6 | none alone |
| cannon | 6 | none alone |

- **A player who collects something can pay.** One track pays two wheels, and
  all four cost less than a hull.
- **Loose scrap alone does not pay.** At the first workshop the bot held
  between 0 and 8 scrap, before scrapping any module (measured,
  `projects/scrap-arena/evidence/workshop-scrap-164.md`). The player has to
  bring a module back.
- **It cannot be farmed.** A wheel scrapped gives 3 (worked out), against the
  12 it costs.

When scrap becomes metal (`chains-and-materials-design.md`), the price is 12
metal.

## How the workshop offers it

- **A see-through wheel stands where one is missing.** The empty place is seen
  before any text is read. It is neither the green nor the red of the mounting
  ghost (data, `workshop.gd`): a plain grey (first value).
- **Pointing at it** shows `Wheel lost | U buy back: 12 scrap`. **U** is
  already the key that spends scrap on what the player points at (data,
  `InputActions.UPGRADE`).
- **U pays and mounts it there,** in the same place and direction, whole.
- **With no wheel mounted** and one offered, the panel says it before the player
  points at anything: `No wheels: point at a see-through wheel, U buys it back`.
  Enter stays free (first value).
- **Without enough scrap** the panel says so, as for an upgrade: `A wheel needs
  12 scrap, you have 4`. X, which turns a module into scrap, is in the same
  panel.
- **It comes back at level 1** (first value). The scrap spent on upgrading the
  lost one is lost with it.

**Which places are offered.** The wheel places of the design the run began
with, where nothing stands now and a wheel would link to the core (data,
`DesignRules.check_place`). There are never more offers than the wheels the run
began with, less those mounted or in the inventory. So a wheel taken off and
moved elsewhere is not sold a second time.

### No wheels and not enough scrap

A vehicle with no wheels cannot drive to the salvage either, so its player may
have nothing to pay with, and would start a wave unable to move. In that one
case **the workshop takes the scrap there is, even none, and gives one wheel**
(owner). It leaves the vehicle at 4 m/s.

It applies only when no wheel is mounted, none is in the inventory, and the
scrap held together with what the modules in the inventory would give is under
12 (first value).

The game designer proposed this exception. The owner accepted it on 2026-12-31,
in otto-producer's chat, asked whether to keep it: "Sì, tienila" (yes, keep it).

## What is left out

- **Tracks.** The siege tank's are the player's tank's own type (data,
  `track.tres`), and a tank shot in the core leaves them as salvage.
- **Other lost parts,** such as the turret or the ram. If the play test shows
  that one of them spoils a run as a wheel does, the same offer can hold it.
- **Buying during a fight.**

## Build

One issue, small: the workshop, its panel and the design rules.

**Accepted when**

- a vehicle that enters the workshop with two wheels missing shows two
  see-through wheels; buying one takes 12 scrap and leaves one offer, and the
  vehicle starts the next wave with three wheels at 12 m/s;
- with 11 scrap nothing is bought and the panel says what is missing;
- a wheel taken off by the player and mounted elsewhere, or kept in the
  inventory, adds no offer;
- a vehicle with no wheels and nothing to scrap gets one wheel and its scrap
  goes to 0; with a track in the inventory it does not;
- the debug hangar's editor, where nothing costs anything, is unchanged;
- a capture shows the see-through wheel readable at the workshop's first view,
  and the headless suite passes.
