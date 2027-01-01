# Graphics budget: preparation (issue #219)

Scenarios, commands and a provisional work list, written from the code while no
run is allowed. Nothing here sets a budget: none is set before the baseline
exists on both machines. The work list is a list of suspects, not of priorities.

## Scenarios

From `scripts/bench/scale_bench.gd` and `scripts/dev_run_options.gd` at
`0a2c1aa`, the measured build.

| set | what happens | what it loads |
|---|---|---|
| `scale`: drive | a camera 2 m up goes along the streets of a 1000 m city at 38.9 m/s | many buildings in view, stand-ins turning real |
| `scale`: collapse | a ten-storey tower is cut through its ground storey, seen from 60 m | falling pieces |
| `scale`: dig | 60 cubes a second leave the ground and pieces within 40 m | mesh rebuilds |
| `scale`: burst | 20 cubes leave one piece every half second | break effects, mesh rebuilds |
| `fight` | district, 500 projectiles kept in flight, enemies, 12000 frames after 120 of warm-up; shots pass through the player | projectiles, impact effects, robots |
| `drive` | the same, with the player's vehicle driven into the nearest enemy | ramming, driving |

Not in any scenario, so the baseline says nothing about them: the first-person
and cabin cameras, the explosive shell, the cracks of a hard landing, the
workshop, the debug hangar, the M1 arena, and any model added after `0a2c1aa`.

## Commands

As in [README.md](README.md), from the repository's root in PowerShell 7:

```powershell
# once per machine, outside the measuring window
./projects/scrap-arena/evidence/graphics-budget/baseline.ps1 -Setup
# prints the command of each run and starts nothing
./projects/scrap-arena/evidence/graphics-budget/baseline.ps1 -ShowOnly
# the series, only after the producer's go
./projects/scrap-arena/evidence/graphics-budget/baseline.ps1
```

From the laptop come back `summary.md` and `machine.txt`.

Before and after a fix: the series on the commit before it and on the fix, each
named with `-Commit` (written, not yet run). A commit after the models left Git
takes them from the asset store, which `-Setup` restores; the laptop needs a
copy of the store first. The baseline's own commit needs none.

## What the reference PC already says

From [pc-rtx-4070/summary.md](pc-rtx-4070/summary.md): the city's drive is the
heaviest scene, the district's fights are much lighter, and the game's video
memory peaks at 256 MB. The laptop has not been measured, and may order these
differently.

## Provisional work list

Kit models, their merging into pieces and the look are the same on
`concept/scrap-arena` (`78b2da9`) as on the measured build. The order below is a
guess from the code.

### 1. Faces hidden between cubes are drawn

A piece's mesh is its cubes merged by material, every face of every cube. Where
two cubes touch, both draw the face between them. Counted with
`python -I kit_faces.py <game folder>` over the kit at `0a2c1aa`: of the sum of
all types' cube-mesh triangles, about 42 % are cut faces on a plane shared by
two cubes, from 18 % to 51 % by type. The sum is not weighted by how often a
type is placed.

- Possible change: leave those faces out while both cubes stand; the mesh is
  already rebuilt when a cube goes.
- To watch: the rebuild time on a hit, and the surface lookup that shots cast
  against, which comes from the same faces.

### 2. Far buildings draw the whole cube mesh

A stand-in draws each piece with the shared cube mesh. The mesh is built in
code, so it has no level of detail, and nothing sets a visibility range. The
uncut model of the same types has about 8 times fewer triangles in sum.

- Possible change: a lighter mesh for stand-ins.
- To watch: the switch to the real building must not be seen (the scale bench
  captures that pair), and the wear must stay put. A change of what is seen
  needs the owner.

### 3. Every triangle is submitted several times

The sun casts shadows with the engine's defaults, which split the view into
cascades, and the outline pass reads the normal buffer, which adds a pass over
the opaque geometry before the colour one. This multiplies items 1 and 2.

- Possible change: shadow splits, distance and resolution set by quality level.
- To watch: the look of the shadows, which is the owner's.

### 4. Surface wear is computed for every pixel

`surface.gdshader` draws wear from noise octaves, each eight hashes, however far
the surface is. Steel adds rust, chips and dirt; asphalt patches and cracks;
brick and concrete patches and dirt. It costs by the pixel, so it matters more
on the weaker GPU.

- Possible change: drop the octaves finer than a pixel, or bake the noise.
- To watch: the shapes must stay where they are.

### 5. One mesh instance for each piece

Each piece is its own `MeshInstance3D`, with a surface for each material. On the
PC the city's drive has about 3,700 draw calls. The laptop's processor may feel
this more than the reference one.

- Possible change: one mesh for a far building, with each piece's rest frame in
  the vertex data instead of instance uniforms. Goes with item 2.

### 6. Robots and effects: cannot be ranked yet

Each module makes its own material for each of its surfaces, so robots do not
share draws: few robots today. Particles, and the light of a blast, are in no
scenario that shows them at their heaviest; the explosive shell is in none.

- Needed before ranking: a scenario with more robots and blasts.

### Not graphics work

Video memory is far under the laptop's, so textures are no reason for work now.
Loading takes seconds of processor time building the ground and the buildings:
a matter for programming, not for the graphics budget.

## Checks that need the runs allowed

- The laptop series.
- With the probe, primitives and frame time with shadows off and on, and with
  the outline off, to size item 3.
- A static count weighted by the city's placements, to size items 1 and 2.
