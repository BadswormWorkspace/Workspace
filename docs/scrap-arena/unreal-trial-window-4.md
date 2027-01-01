# Unreal trial, window 4: the building falls

Part of the [trial](unreal-trial-proposal.md) the owner chose in #398: at most 60
minutes, and a stop at its end. A video game only.

**State: the rules pass their tests; the Unreal side has not been compiled.** On
2027-01-01 `building-rules` compiled without warnings and passed, without Unreal and
without Godot. By the rules alone, twelve shells bring the whole building down: the left
bay first, while the right one stands. How it falls is not known yet: the engine opens
when the producer says so, and the result goes in this page afterwards.

The first run of those tests had one failure, and the test was wrong: it let a slab fall
at one steady speed, which no body does, so the time for its landing was over too soon.
The rule was the game's already and did not change.

## What it is

The workshop of the district, without its shed: two bays side by side, two storeys,
each bay on its own pillars. It stands in the yard and falls by the rules of the Godot
game, when what holds it is shot away.

| Part | Where it comes from |
|---|---|
| Which cubes each piece has, and of what | the game's models, read once by `tools/read-kit.mjs` into `kit-cubes.json`: letters in a table, no shape and no model |
| Health, blasts, cracks, support, falling: every number | the game's scripts and data at one commit, through `tools/export-pieces.mjs` |
| What breaks, comes apart and no longer stands | `Rules/Structure.*`, `Support.*`, `Pieces.*`: plain C++ that knows nothing of Unreal |
| When a fallen piece has landed hard, may not bounce, is at rest | `Rules/Falling.*` |
| Where a falling piece is | Chaos, and only that |

Unreal's own tools for destruction are not used: the pieces are the game's, so the same
shots cut the same cubes in both.

## The run that plays itself

Shells of the heavy cannon leave from fixed places, one every 1.5 s, at one support
after the other, until the floor above no longer rests on it:

1. the front left pillar of the right bay, then the two front pillars of the left bay:
   the left bay should fall forwards, and the right one still stand;
2. the front right pillar of the right bay and its front brick wall on the right: that
   bay should fall too.

It writes what it saw in `demolition.json`. `tools/check-demolition.mjs` judges it:

| Criterion | Passes when |
|---|---|
| 7, three times out of three | the same supports take the same shells; the same pieces fall at the same moment; each floor leans the same way; all is at rest within 10 s, and none was stopped by the time limit; no cube's middle is lower than 0.2 m |
| 8, frame times | 95 frames in 100 within 16.7 ms, from the first shell to the last piece at rest. The slowest frame and the frames of the falls alone are reported beside it |

Criterion 8 asks for a packaged build, which is window 5's. What this window measures is
the editor's program running the game, so it is a first figure and does not settle it.

## How to run it

Only in the window, after the producer's go:

    pwsh projects/scrap-arena/unreal-lab/run.ps1 -Stage building-rules   # the rules alone, without Unreal
    pwsh projects/scrap-arena/unreal-lab/run.ps1                         # the rules, the build and the five runs
    pwsh projects/scrap-arena/unreal-lab/run.ps1 -Stage play -Cannon     # by hand, with the cannon mounted

It works in `.superpowers/trial-4/`. The build of window 3, in `.superpowers/trial/`, is
the one the owner tries: only its cache is read, and nothing there changes.

**When to stop:** if the building does not fall well, or is too slow, the window ends
there and the results go to the owner. Nothing is tuned to make a run pass.

## What it does not do

- **Falling pieces do not hurt the vehicle or the tank**, and pass through the vehicle
  while they move. Once still, those of 1 m or more stop it.
- So the game's rules for rubble held up by a machine are missing too.
- A blast next to the vehicle or the tank does nothing to them. It strikes the tank it
  lands on, as before.
- A piece that crushes a wall strikes it at one point; in the game its damage is shared
  among all the points where they touch. Holes from a fall may have another shape.
- A shot pushes a loose piece at its middle, without turning it.
- A piece held only by others that are still falling may stop a moment before them. It
  falls again when they move.
- Broken cubes that fly off are drawn and not bodies: they fall through rubble.
- Cubes are plain boxes in the trial's own colors. No crack, dust, sound or shaking
  marks a hit.
- Every piece of this building stands upright. Sloped ones are not supported.

Nothing here starts window 5, which needs its own go.
