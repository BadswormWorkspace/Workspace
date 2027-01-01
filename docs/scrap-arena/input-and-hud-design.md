# Scrap Arena: actions, controls and the HUD for slots and ammunition

Issue #468, by lena, 2027-01-01. **All of it is [Proposed] unless marked as
answered by the owner, and every value is a first one.** Paper only: nothing here is built. "Built" below means in the Godot
game, the reference while the move to Unreal is prepared. The list of controls it
starts from was asked by the owner the same day, as preliminary and remappable.
A fictional game: no real weapon or targeting.

It builds on [`hud-views-design.md`](hud-views-design.md),
[`camera-view-design.md`](camera-view-design.md),
[`first-person-design.md`](first-person-design.md),
[`ammunition-plan.md`](ammunition-plan.md),
[`chains-and-materials-design.md`](chains-and-materials-design.md) and the
[manual of the baseline](baseline-manual.md).

## One key, one meaning in each place

A fight, the workshop and a panel that asks a choice are three places. A key may
mean one thing in each, and only what the place in use needs is read. So `E`, `F`
and `Q` keep their workshop jobs (next part, turn part, previous part), and the
numbers keep choosing a card on the unlock panel. None of this needs a decision.

## The controls in a fight

A number is the question, below, that settled the row.

| Input | Action | State |
|---|---|---|
| `W` `A` `S` `D` | drive | built |
| Mouse, left button | aim; fire every weapon that reaches | built |
| Right button, held | close-up view: nearer the crosshair, nothing else changes | the button: answered, 1; the view itself proposed; not built |
| Middle button, held | free view: only the camera moves round; the aim and the vehicle's heading stay; release brings the view back | the button: answered, 3; held or pressed once is open, held is lena's reading; built on the right button, not yet moved |
| `T` | next ammunition type; the wheel does the same, either way | the keys: answered, 2; not built |
| `1` `2` `3` `4` | the function of the mounted part with that number | proposed |
| `Space` | the movement function of a mounted part | proposed; no such part yet |
| `Q` | next view: behind, gunner's seat, cabin | answered, 4; not built |
| `Tab`, held | analysis of what is under the crosshair: a machine's parts, or a level piece's links | the owner answered «A e B dipende da cosa si sta mirando» (7); which of the two for what is lena's reading; held and how it looks proposed; not built |
| `F` | the deconstructing module | the key: answered, 5; the module is to be defined |
| `R`, held while standing still | repair in the field: material closes the holes of modules still mounted | the key: answered, 6; that it is the repair approved before is lena's reading; not built |
| `E` | interact | reserved: nothing to interact with yet |
| `G` | order to support robots | reserved: orders during a fight are not decided |
| `M`, `Esc`, `Enter` | sound; free the mouse; go on after a wave | built |

A reserved key does nothing and is not written on the screen.

The numbered keys and `Space` work parts mounted on the machine, never powers
apart from it: this is not a game of repeatable magic powers, as the owner's
direction says (issue #468, comment 8289721476).

**The middle button is the wheel.** Proposed: while it is held, turning the wheel
does not change the ammunition, so that looking round cannot change it by
accident. A mouse or a touchpad without a middle button needs the key remapped.

## Conflicts with what is approved or built

| Input | In the list | Approved or built | Here |
|---|---|---|---|
| Right button | close-up view | looks round, approved (#325) and built | the owner chose the close-up (question 1) |
| `Alt` | free view | the same thing is on the right button | the owner chose the middle mouse button (question 3) |
| `Alt` with `Tab` | free view and analysis | `Alt`+`Tab` is Windows' own: it leaves the game | gone: `Alt` is not used |
| `Q` | cycle isometric, third person, cockpit | `V` goes round: behind, gunner's seat, cabin (#327, approved; the seat in review, #362). The isometric camera is the overworld's | the owner chose `Q` and the three views; the isometric one is for moving on the map (question 4) |
| `T` | ammunition | planned on `C` and the wheel, not built: neither is bound in a fight, and only the workshop reads the wheel (`ammunition-plan.md`, D3) | the owner chose `T` (question 2); the wheel is kept |
| Loading in the garage | choose among the types pre-loaded | no loading: a stock for each type, special ones from crates | left to nora |
| `F` | salvage Scrap | salvage and ammunition boxes are collected by driving over them; rubble cubes by standing still (approved, not built) | the owner gave `F` to a deconstructing module, to be defined (question 5); that collecting stays as it is is lena's reading, the answer does not mention it |
| `R` | reload or recharge | restarts the run. Repair in the field is approved, its key not chosen (`chains-and-materials-design.md`, where `G` is the designer's call) | the owner gave `R` to repair (question 6) |
| `1`-`4` | functions of mounted parts | `1` `2` restart with the vehicle or the tank | proposed below |
| `Space` | a movement function | nora's first value for the saw (the owner chose "a key of its own", not which) | the saw takes a numbered slot, which is a key of its own; nora to confirm |
| `G` | orders to support robots | one programme for each drone bay, not changed in a fight | left to nora |

**The restart keys.** `R`, `1` and `2` start the run again: a player who reaches
for a part's function must not lose the run. Proposed: they leave the fight, and `Esc`
opens a small menu with "Restart" and the choice of machine.

## HUD: the numbered slots and the ammunition

The two blocks of the HUD design stay side by side and do not overlap: what fires
with the mouse on the left, what has its own key on the right.

```
 +----------------------------------------------------------------------+
 |                                                              [sound] |
 |                                                                      |
 |                                  +                                   |
 |                                     (a) GUN 214                      |
 |                                                                      |
 | +-- MACHINE ---+  WEAPONS (mouse)           KEYS                     |
 | | [sil]  CORE  |  [GUN      ] [CANNON   ]   [1 SAW  ] [3 JAMMER ]    |
 | |  64/80       |  [(a) 214  ] [(b) LOW 9]   [ready  ] [stopped  ]    |
 | +--------------+               T next type                           |
 +----------------------------------------------------------------------+
```

`(a)` and `(b)` stand for the icon of a type.

**Slots**

- A slot shows its number, the module's name and its state in words: `ready`,
  `on`, `stopped`. A module that is lost leaves its slot, crossed, until the wave
  ends.
- A module keeps its number from the garage to the fight. Without a module the
  number is not drawn, so the others do not move: `1` and `3` above.
- No timer and no charge: no mounted part has one today.
- A press that cannot act says why on the notice line: `Saw stopped`.
- Proposed: the deconstructing module, once defined, has a slot of the same kind
  marked `F` in place of a number.

**Ammunition**

- The counter stays beside the crosshair, as the ammunition plan places it: one
  line for each kind of gun carried, with the icon of the type, and the amount.
- In the strip each weapon shows the same icon and amount.
- A change of type flashes the counter once and writes the name for 2 s:
  `GUN: incendiary`. So does a gun that falls back to its other type.
- Low and empty are words, `LOW` and `EMPTY`, as well as colours.
- `T` is a tap. A wheel of types held open has nothing to show while a gun has two;
  it is worth drawing when one has three.

## HUD: repair in the field

lena's reading is that `R` works the rule already approved. What follows on the
screen is proposed.

- The line of the materials held, by kind, is the one the design already asks for.
- While `R` works, the notice line says `Repairing`, the module that gets cubes
  back is marked on the silhouette, and the count of its material goes down.
- A press that cannot act says why: `Stop to repair`, `No material`,
  `Nothing to repair`.

## HUD: the analysis

«A e B dipende da cosa si sta mirando», the owner answered (question 7). lena's
reading: `Tab` shows the parts of a machine when a machine is aimed at, and the
links of a piece of the level when such a piece is. How it looks is proposed.

**On a machine:**

- Its parts are outlined on it, and a list at the side of the screen names each
  one with its state in words, as the silhouette does for the player's own:
  whole, damaged, stopped or lost.

**On a piece of the level:**

- The piece draws its links: a line with an arrowhead to each piece it may set
  off, as the overlay of the Lab draws them
  (`chain-lab-overlay.md`, not merged yet: #452).
- The words say `may set off`. The chains come from rules and from what falls, so
  only what is within reach can be told ahead, not how it will end.

**Both:**

- While `Tab` is held, each piece that can set something off has a mark, with one
  shape for explosive and one for flammable, so colour is not needed.
- On nothing, only those marks show.
- The game goes on. Releasing `Tab` removes everything.

## Questions for the owner

Asked one at a time. All are answered.

1. **Right button in a fight.** A) a close-up view, and looking round moves to
   another key, as in the new list. B) it keeps looking round, and there is no
   close-up. **A recommended.** **Answered** by the owner on the department's
   Discord, 2027-01-01: «A ovvio» (issue #468, comment 8289750776).
2. **Ammunition key**, not built yet. A) `T` in place of the planned `C`, the
   wheel as planned. B) `C`, as planned. **A recommended:** it is the newer list.
   **Answered** by the owner on the department's Discord, 2027-01-01: «A ok»
   (issue #468, comment 8289985018).
3. **Free view key**, now that the right button is the close-up. A) `Alt`, as
   in the list. B) `C`, held. **B was recommended:** with `Alt` held, `Tab`
   switches window. **Answered** by the owner on the department's Discord,
   2027-01-01, with neither: «usiamo tasto centrale del mouse» (issue #468,
   comment 8290011343). The
   words do not say whether it is held or pressed once to switch the view on
   and off: held is lena's reading, as both choices were, and it stays open.
4. **Views in a fight.** A) `Q` takes the place of `V`, with the approved views:
   behind, gunner's seat, cabin. B) an isometric view is added to them.
   **A recommended:** an isometric fight needs its own rules for aiming.
   **Answered in part** by the owner on the department's Discord, 2027-01-01:
   «Q ok» (issue #468, comment 8290033264). `Q` is the key. Asked again about the
   views, the same day: «A, la visuale isometrica la lasciamo per il roaming
   sulla mappa» (comment 8290050285).
5. **`F`.** A) things are still collected by driving over them, and `F` does
   nothing in a fight. B) `F` collects or breaks down what is near: a new rule.
   **A was recommended. Answered** by the owner on the department's Discord,
   2027-01-01, with neither: «F verrà usato per il modulo che decostruisce , TBD»
   (issue #468, comment 8290107071). The
   answer does not mention collecting: that it stays as it is is lena's
   reading. The question said "driving over": that holds for salvage and
   ammunition boxes. Rubble cubes are collected by standing still, as approved.
6. **`R`.** A) nothing reloads or recharges by a key. B) something does: nora
   designs what. **A was recommended. Answered** by the owner on the department's
   Discord, 2027-01-01: «B , stando fermi con R si usano macerie-ferro-altro per
   ripararsi» (issue #468, comment 8290313397). **lena's reading:**
   the words describe the Repair in the field already approved, so the answer
   gives that rule its key. In lena's judgement the question should have named
   it. The B that was offered says nora designs what recharges: nora is asked to
   confirm that the approved rule is all of it.
7. **`Tab`, the analysis.** A) the parts of the machine under the crosshair, each
   with its state. B) the links of the level: what would set off what. **A was
   recommended. Answered** by the owner in lena's chat, 2027-01-01: «B» (issue
   #468, comment 8290332615). Then, on
   the department's Discord, the same day: «A e B dipende da cosa si sta
   mirando» (comment 8290351828). lena's reading: the later answer takes the place of
   «B».

## Left to the others

| What | Who |
|---|---|
| How a part gets its number; which parts have a function of their own; the movement one | nora |
| Loading ammunition in the garage; orders to support robots in a fight | nora, and the owner |
| Whether four slots give each kind of module a fair place | iris |
| What the game can tell ahead about a chain, and what it costs | ilan |
| Whether the approved repair is all that `R` does | nora |
| The deconstructing module of `F`: an idea still to define, to be proposed in the module catalogue (#460) | nora |
| The isometric view for moving on the map: not described anywhere yet | nora |
