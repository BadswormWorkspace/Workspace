# Proving-city encounters: measures (issue #218)

Level and encounter designer (rex), 2026-12-31. Design:
`docs/scrap-arena/proving-city-encounters-design.md`.

## Result

The three yards are playable. **Not every approved way holds, and head-on is the
fastest way in two yards.** Both ask for the owner's decision; nothing in the
approved design was removed or changed to fit these numbers.

| Yard | Way | Holds (wins at least two seeds) |
|---|---|---|
| Overpass | drop the deck | yes, but the deck is not what wins it |
| Overpass | flank | yes |
| Overpass | duel: shoot off the cannon | yes |
| Square | the alley | **not clear**: see "Runs do not always repeat" |
| Square | the window, as it stands | **no** |
| Square | the window's wall, opened | yes |
| Square | the breach, shooting through it | yes; driving through it is unreliable |
| Depot | bring the tower down | **no** |
| Depot | one at a time from cover | yes |
| Depot | disarm | **no** |

## How it was measured

- Yards as of commit `adb6cad`, scripts as of `9b6fd11`; Godot 4.8, headless,
  fixed 60 fps. Run from `projects/scrap-arena/game/`.
- `evidence/encounters-218/runs.gd` plays one way with one seed by pressing the
  game's own actions; its header lists the arguments. The seed moves the start
  by a metre. A run is stopped at 240 s.
- `evidence/encounters-218/open.gd` times the gun against a wall of the square,
  and `evidence/encounters-218/blow.gd` stages a tank under a structure and
  brings it down.

**What the scripted player is not.** It aims exactly at the enemy's core, never
dodges, drives crudely and stands still when a step says wait. So it favours
shooting straight and punishes every way that needs waiting or manoeuvring. A
way it fails may still work for a person; only a person's play settles it.

## Runs

Winning times are seconds; "core" is what was left of the player's 80.

| Yard | Way (`way=`) | Wins of 3 | Winning times | Core left |
|---|---|---|---|---|
| Overpass | `headon` | 2 | 7.7, 8.1 | 80, 80 |
| Overpass | `drop` | 2 | 17.3, 19.3 | 43, 40 |
| Overpass | `flank` | 3 | 78.7, 97.8, 98.3 | 44, 43, 43 |
| Overpass | `duel` | 3 | 30.4, 31.4, 32.1 | 80, 80, 70 |
| Square | `headon` (the alley) | 1 | 74.6 | 80 |
| Square | `window` | 1 | 87.8 | 80 |
| Square | `hole` | 2 | 67.6, 79.8 | 70, 40 |
| Square | `breach` | 3 | 34.9, 44.1, 44.9 | 70, 60, 70 |
| Depot | `headon` | 3 | 13.9, 20.7, 25.9 | 80, 80, 40 |
| Depot | `tower` | 0 | — | — |
| Depot | `cover` | 2 | 56.5, 65.0 | 40, 25 |
| Depot | `disarm` | 1 | 84.9 | 25 |

### Runs do not always repeat

The same way and seed can end differently in another process: the square's
`headon` with seed 1 gave a win at 78.1 s and a timeout, alternately, and won
two seeds in an earlier pass against one in the table. The overpass's `headon`
with seed 1 repeated three times over. The cause was not looked for. A way
between one and two wins of three is therefore within the noise.

### Head-on

The design asks that driving up and shooting never be the fastest way.

- **Square: met.** The breach is faster.
- **Overpass and depot: not met.** From about 22 m the vehicle gun reaches a
  siege tank's core from the front, and the tank dies within seconds. Every
  other way spends longer than that getting into place.

The yards were not re-tuned: I see no change of distances that adds the missing
time without redrawing them, and I did not try one. The choices are the owner's:
judge it after a person has played (the scripted aim is exact), redraw the two
yards so the start gives no quick line to the tank, or ask the gameplay
programmer for a core harder to reach from the front.

## Why the failing ways fail

**The window** (`window`). The vehicle's gun sits about 3.3 m up, above the
opening: the line from it to the tank's core meets the house's wall at about
2.2 m. From inside the house, aiming down, the camera also rises into the roof
slab and the aim point falls on the camera itself. Both were read from the log
of a scripted run; no person has tried. Opening the brick panel beside the
window (`hole`) wins, though the vehicle is too long for the house to stand far
enough back: at x = -15 the gun cannot pitch down to the panel.

**The tower** (`tower`). Two tanks shoot while the player waits, and in two
seeds the script died before the legs were cut. When the blow lands it is
usually small (below).

**Disarm** (`disarm`). The cannon takes too long to shoot off with the second
tank firing, for a player that does not dodge.

## The design's measures

| To measure | Measured |
|---|---|
| The tank stops under the deck | yes, at z 1.3 (`test_yard_overpass.gd`) |
| What the slab destroys on a siege tank | 192 to 250 of 5280 (4 to 5 percent) in three placements; never disarms; the tank drives on (`blow.gd`) |
| How much sooner the fight ends | not sooner than head-on: `drop` median 18.3 s, `duel` 31.4 s, `headon` 7.9 s. The drop runs are won by the gun |
| What the player loses while cutting the deck | 34, 68 and 197 of 3045 cube health |
| Salvage under the slab | not measured: the script does not collect salvage |
| Sizes | vehicle 3.0 w x 3.5 h x 6.5 l; siege tank 4.0 x 3.0 x 7.5 |
| The vehicle passes the alley, the tank cannot | yes (`test_yard_square.gd`), with 0.25 m to spare on each side of the vehicle |
| Time to open a hole to shoot through | east run panel, 3.2 m lane: 15.3 s. House panel, at or above 1 m: 10.1 s from x = -17, a place inside the back wall, so it times the wall only |
| Whether a breach lets the vehicle through | not reliably, see below |
| Which way the tower falls | towards the cut side, but the water tank comes down nearly where it stood |
| What its water tank destroys on a siege tank | 290 to 1441 of 5280, by where and how the tank stands; in three of five placements the cannon is destroyed (`blow.gd`) |
| Whether an enemy shot finishes a leg | not measured |
| Time to shoot off the cannon | 13.6 to 13.8 s (overpass `duel`) |

### The breach

`open.gd` from x = 20 and x = 24, then five seconds of driving at the gap:

| Lane shot out | Time | Vehicle gets past |
|---|---|---|
| 3.2 m (`half` 1.6) | 15.3 s | neither: the end columns left standing are 3.0 m apart, the vehicle's width |
| 3.6 m (`half` 1.8) | 22.5 s | from x = 24, not from x = 20 |

Shooting across the whole foot of a panel also drops what is above it: it comes
loose after about 5 s, stands half a metre lower as a body the vehicle cannot
push, and has to be shot away too. As the design says for this case, the third
way of the square is **a shot through the breach**; the scripted wins were all
won that way.

## Captures

`tests/capture_yards.gd` writes each yard standing and after its test's wreck,
plus the square's east run, to a folder outside the repository; no image is
committed. Looked at: the places read from above, the deck lands tilted across
the street, the tower's tank and roof come down between the stacks, the breach
is visible between the pillars, and nothing was seen floating or sunk into
anything. From above the district's haze washes out the far side. These are
views from a camera of their own, not the game's.

## Not checked

- A person has played none of the three yards.
- Key 2 (the tank as the player's machine): only that it starts clear of the
  walls.
- Frame time was not measured.
