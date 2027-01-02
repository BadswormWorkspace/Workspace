# Proving-city encounters: measures (issue #218)

Level and encounter designer (rex), 2026-12-31 and 2027-01-01. Design:
[three proving-city encounters](proving-city-encounters-design.md); the layout as
built: [the sheet](proving-city-yards-sheet.md).

**This copy** was brought here on 2027-01-02 (#399) from #371, commit `c71cfa9a`.
Names of files and of the old engine's things are taken out; the figures are as
there. They were taken on the old build and on nothing else: they are a
comparison for a rebuild, not a target. The scripts that made them are on the
branch of #371.

## Result

The three yards run. **Every designed way holds but two, both in the depot:
bringing the tower down, and disarm.** The owner's answer (2027-01-01) is one
tank in the depot instead of two; the yard has not been built or measured so.
Head-on is the fastest way in every yard, which the owner accepted on 2027-01-01
("The front rule" below).

**Two of the rows that hold do so only with a correction of the scripted
player,** not with any change to a yard: the window and the alley ("What each
correction moved").

| Yard | Way | Holds (wins at least two seeds) |
|---|---|---|
| Overpass | drop the deck | yes, but the deck is not what wins it |
| Overpass | flank | yes |
| Overpass | duel: shoot off the cannon | yes |
| Square | the alley, out between volleys | yes |
| Square | the window | yes |
| Square | the window's wall, opened | yes |
| Square | the breach, shooting through it or driving through | yes (driving through: measured, not played by the script) |
| Depot | bring the tower down | **no** |
| Depot | one at a time from cover | yes |
| Depot | disarm | **no** |

## How it was measured

- "Runs" and "What each correction moved" were taken on `concept/scrap-arena` at
  `e73e8997` merged into the branch of #371: it has the salvage rule (#320), the stopped
  tracks (#365) and #381, with which an enemy moves when a wreck stops its shells.
- The probes (the front rule, the driver that goes round, the wreck that stops a
  tank, the blows of a falling structure, the time to open a wall and the drive
  through the breach) were taken on the tree before #381 (`495484b3` merged) and
  not run again. None of them decides a row but the drive through the breach,
  measured with no enemy in the yard.
- The tree has the centred camera of #326 and the tank's explosive shell (#243),
  which is the heavy cannon's: the siege tanks fire it, and the player's tank
  (key 2); the vehicle's gun does not explode. Without a window, at a fixed 60
  steps a second.
- A script plays one way with one seed by pressing the game's own controls. The
  seed moves the start by a metre. A run is stopped at 240 s.
- One probe times the gun against a wall of the square, and another stages a
  tank under a structure and brings it down.

**What the scripted player is not.** It aims exactly at the enemy's core, never
dodges, drives crudely and stands still when a step says wait. So it favours
shooting straight and punishes every way that needs waiting or manoeuvring. A
way it fails may still work for a person; only a person's play settles it.

## Runs

Winning times are seconds; "core" is what was left of the player's 80, in the
order of the times.

| Yard | Way | Wins of 3 | Winning times | Core left |
|---|---|---|---|---|
| Overpass | `headon` | 3 | 9.8, 9.8, 10.3 | 80, 80, 80 |
| Overpass | `drop` | 3 | 16.0, 24.9, 25.6 | 77, 43, 40 |
| Overpass | `flank` | 2 | 53.7, 69.3 | 35, 15 |
| Overpass | `duel` | 3 | 19.1, 21.5, 21.9 | 80, 80, 80 |
| Square | `headon` (the alley) | 3 | 30.9, 41.2, 46.7 | 80, 80, 70 |
| Square | `window` | 2 | 62.5, 62.6 | 80, 80 |
| Square | `hole` | 2 | 73.6, 75.0 | 40, 40 |
| Square | `breach` | 3 | 39.2, 41.6, 45.3 | 60, 70, 60 |
| Depot | `headon` | 3 | 18.8, 20.4, 21.8 | 70, 70, 60 |
| Depot | `tower` | 0 | — | — |
| Depot | `cover` | 2 | 41.9, 63.9 | 32, 25 |
| Depot | `disarm` | 1 | 49.0 | 33 |

### How far to trust a row

- The same way and seed can end differently in another process: with an earlier
  version of the script, the square's `headon` with seed 1 gave a win and a
  timeout alternately. The cause was not looked for.
- **"Holds" is a rule of this record, not a finding:** a way holds when it wins at
  least two seeds of three, and one of three fails it. Three seeds cannot tell a
  way that wins one time in three from one that wins two, so every row with one or
  two wins is close to the line, `disarm` among them.
- The script decides much of the result. An earlier version turned the whole
  vehicle towards an enemy behind it, although the turret turns all the way
  round; the branch's review changed only that and `window` won two seeds
  instead of one, `disarm` none instead of one.
- Rows also moved with each merge of the parent, without any change to the yards:
  with the centred camera `cover` went from two wins to one, `hole` from three
  to two and the alley from none to one, then `flank` from three to two, and with
  #320 and #365 `disarm`, with the corrections out, from none to one, and the
  cannon comes off in about half the time. With #381 `cover`, with the
  corrections out, went from one to two. None of these was traced.

### What each correction moved

The script that was approved with #264 has been corrected five times since, each
time after a run showed it doing what a person would not. The corrections can be
taken out, so each can be measured: the table starts with all five out and
puts them back one at a time, in the order they were made. Same tree, seeds 1 to
3, one series of every way per column. Wins of three:

| Way | none | + `window` | + `road` | + `wreck` | + `giveup` | + `alley` |
|---|---|---|---|---|---|---|
| Square `window` | 0 | 2 | 2 | 2 | 2 | 2 |
| Square `headon` (the alley) | 1 | 1 | 1 | 1 | 1 | 3 |
| Depot `cover` | 2 | 2 | 2 | 2 | 2 | 2 |
| Depot `disarm` | 1 | 1 | 1 | 1 | 1 | 1 |

- **`window`: the script stays at the window.** It judged the tank unseen by a
  line from middle to middle, which runs under the sill, and drove away.
- **`road`: a shorter road to the depot's stack.** It needed 18 s to get there,
  steering into the wall. It changes which seeds of `cover` win (2 and 3 without
  it, 1 and 2 with it), not how many, and the one win of `disarm` goes from 59.3
  to 49.0 s.
- **`wreck` and `giveup`** (a wreck between the two hides the enemy for the
  script; a station not reached in 6 s is left) **changed no row on this tree.**
  `wreck` is the script's side of what #381 changed for the enemy: without one the
  script shoots into a wreck, without the other the tank did.
- **`alley`: the script steps back while the tank warns,** as the design says the
  alley is played.

Every other row had the same winners, times and core in all six series.

**The game has since done on its own what two corrections did.** On the tree without
#381 `cover` won one seed until `road` was put in, so this record then counted it
as held by a correction: with the corrections out its seed 2 ran to the 240 s
limit, and with #381, the only game code changed since, it wins at 94.6 s. Before
#320 and #365 `disarm` won none without the corrections and one with `road` and
`wreck` together (run then with throwaway copies of the script).

### Head-on

The design asked that driving up and shooting never be the fastest way. **It is
the fastest in all three yards:** from about 22 m the vehicle gun reaches a siege
tank's core from the front and the tank dies within seconds, and every other way
spends longer than that getting into place. **The owner accepted it**, with no new
rule.

## Why the failing ways fail

**The tower** (`tower`). In all three runs the vehicle dies with both tanks
alive: seed 1 while it waits for a tank to come under the tower, seed 2 as it
reaches the place to cut from, seed 3 just after cutting the second leg. Probes
made before the last merges, in memory and not run again, showed two causes:

- Where the script waits, the tank stops just short of the tower: it stops where
  its range to the player is met, so the player chooses where it stands. From the
  south-east instead (about (11, 21)) the west tank does drive under the tower.
- There nothing covers the player from the second tank. A fifth container stack to
  cover it, in three places, changes the tank's road so that it mostly no longer
  goes under.

And when the blow lands it is usually small (below), with two tanks still to
kill. I stopped moving things about: what the way asks, time spent cutting under
two tanks for a blow that does not kill, is the difficulty.

**Disarm** (`disarm`). The cannon does come off, 30 to 38 s after the start, with
34 to 474 of 3045 cube health lost by then. In two seeds of three the vehicle then
loses all the rest within 13 to 21 s. What takes it was not traced.

**The wreck.** A disarmed tank charges, and its wreck can end between the player
and the other tank. That tank checked its line against standing structures only,
so it kept shooting into the wreck without moving (#372; a probe showed it
at `03ccdc34`). #381 fixed it: the tank moves. By `495484b3`, before the fix,
that probe no longer set it up, as its player was killed at 58 s.

**The window** is glass, 2 m wide from 2 to 3.5 m up, and one hit breaks a cube of
it. With the script standing there it wins two seeds of three, after about a
minute.

## The camera

The first pass found the game's camera rising into the overpass deck and the
west house's roof and staying there, which lost a head-on run. #282 fixed it in
shared code; that run is now won. #326 then put the camera in the middle and
higher. Its record (`evidence/326-centred-camera.md`) says that under a low deck
the robot covers the crosshair when the view looks down. Nobody has looked at
the yards on screen with it.

## The square's walls

The design says an opening is one panel at most. As first built, two
neighbouring panels gone let the tank out (on the east, with the pillar between
them). Solid concrete jambs now stand on the square's
side of the two breakable walls, so each panel opens 3.75 m, and
the yard's test checks that with both sides down a siege tank still has no
way out.

The second wave needs a clear square of nearly 10 m for the tank to appear in.
The spots now lie towards the corners, so a vehicle to one side does not block
them; **a vehicle across the very middle still does**, and the wave waits until
it moves. Since #283 the game says so and marks the spot.

## The design's measures

| To measure | Measured |
|---|---|
| The tank stops under the deck | yes, at z 1.3 (the yard's test) |
| What the slab destroys on a siege tank | 198 to 250 of 5280 (4 to 5 percent) with the tank at (0, 0) yaw 180, (0, 0) yaw 0 and (1, -1) yaw 180; never disarms; the tank drives on (both south pillars) |
| How much sooner the fight ends | not sooner than head-on: `drop` median 24.9 s, `duel` 21.5 s, `headon` 9.8 s. The drop runs are won by the gun |
| What the player loses while cutting the deck | 34, 111 and 122 of 3045 cube health |
| Salvage under the slab | not measured: the script does not collect salvage |
| Sizes | vehicle 3.0 w x 3.5 h x 6.5 l; siege tank 4.0 x 3.0 x 7.5 |
| The vehicle passes the alley, the tank cannot | yes (the yard's test), with 0.25 m to spare on each side of the vehicle |
| Time to open a hole to shoot through | east run panel, 3.2 m lane: 15.3 s. House panel, at or above 1 m: 10.1 s from x = -17, a place inside the back wall, so it times the wall only (from the first merge of the parent, not run again) |
| Whether a breach lets the vehicle through | yes: foot cut and rammed, or shot open wide and high enough (below) |
| Which way the tower falls | towards the cut side, but the water tank comes down nearly where it stood |
| What its water tank destroys on a siege tank | 290 to 1630 of 5280, by where and how the tank stands; in three of five placements the cannon is destroyed |
| Whether an enemy shot finishes a leg | not measured: no run isolates the enemy's fire on a cut leg |
| Time to shoot off the cannon | 7.0 to 7.3 s (overpass `duel`); 13.5 to 13.8 s before #320 and #365 |

### The breach

**The vehicle can drive through.** An earlier version of this record said it
could not, and that a jamb stopped it after a ram. Both were errors of the
measure scripts: the gun stayed on the last cube shot, turned sideways as the
vehicle passed and caught on the sides of the gap. The two probes of the breach
now hold the gun forward while driving.

Both east panels shot open from x = 20 and x = 24, then five seconds of driving
(the same for both panels):

| Lane shot out, up to | Time to open | From x = 20 | From x = 24 |
|---|---|---|---|
| 3.2 m, 3.6 m high | 15.3 to 15.4 s | past | stopped |
| 3.2 m, 4.1 m high | 16.8 to 16.9 s | past | stopped |
| 3.6 m, 3.6 m high | 22.5 s | stopped | stopped |
| 3.6 m, 4.1 m high | a cube or two left after 90 s | past | past |

What stops it is what is left of the panel: a cube at its side, or one over its
roof (the vehicle is 3.5 m high). A hole opened wide and above the roof lets it
through. A panel broken whole does too (the yard's test).

Since #284, a panel with **only its foot** shot away gives way to the vehicle
at 4 m/s or more. It drives through both panels, from inside the square (shot
and rammed from x = -3 and x = 1: nothing holds the panel, it goes over whole)
and from outside (runs from x = 15, 20 and 26: the panel breaks).

So **the third way of the square can be the drive through the breach** that the
design first asked for, besides the shot through it. **That rests on the two
probes alone.** In the three `breach` wins of the runs the tank dies while the
vehicle is still on its way through, so they are wins by shooting; its drive keeps
the gun on the core, not forward, which is the error described above.

## Found in the shared game, and fixed there

A rebuild should keep each of these:

- The camera rising into a slab above the vehicle (#282).
- An enemy waiting for room without a word (#283).
- A wall panel cut along its foot that the vehicle could not move (#284).
- A water tank riding on a siege tank and pressing it down (#285).
- A tank shooting into a wreck that stops its shells (#372, fixed by #381).

## Captures

Each yard standing and after its test's wreck, plus the square's east run, was
captured to a folder outside the repository; no image is committed. Looked at,
before the merge above: the places read from above, the deck lands tilted across
the street, the tower's tank and roof come down between the stacks, the breach
is visible between the pillars, and nothing was seen floating or sunk into
anything. From above the district's haze washes out the far side. These are
views from a camera of their own, not the game's.

## Not checked

- A person has played none of the three yards.
- Key 2 (the tank as the player's machine): only that it starts clear of the
  walls.
- Frame time was not measured.

## The front rule: tried and not taken (2027-01-01)

Asked whether to keep the aim that head-on is not the quickest way, the owner
chose a stronger front, then to redraw the yards around a rule on the tank's
front, and last to accept head-on as the quickest way and add no rule (that last
answer given in vera-creative-director's chat, as relayed to me). The rule is not
in the game: these were measures in memory, with the same seeds. The first two
rows are from throwaway probes, not committed, run on the tree before #320 and
#365 with the script before its last corrections. The last two are from the
script of "Runs" on the tree before #381. None of them decides which ways hold.

| Tried | What the scripted runs did |
|---|---|
| The siege tank's front plate 32 times as strong | Overpass head-on 25.0 s, the duel 24.7 to 28.1 s; `flank` never wins. The gun sits high and shoots over much of the plate |
| A 2 m parapet across the overpass street, at one place only (z = 6) | Head-on still the quickest in the middle run: 14.2, 19.7 and 40.8 s; `drop` 30.1 to 42.9 s, `duel` 38.0 to 40.7 s, `flank` 50.5 to 51.4 s |
| A tenth of the damage from within 60 degrees of the nose | Overpass: head-on, `drop` and `flank` never win, `duel` wins in 75 to 136 s. Depot: no way holds (`cover` wins one seed). Square: `hole` drops to one seed, the other rows win as often as without it |
| That rule, and a driver that goes round the tank | One seed of three gets to the side and wins in 41.8 s; in the other two the tank, as it drives, keeps its nose on the vehicle |

The scripted player does not dodge, and its `flank` does not try to stay
off the tank's nose, so a person would likely do better than these rows say,
above all in flanking.

