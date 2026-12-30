# Sound and effect for impact, collapse and the barrel (#100)

Date: 2026-12-30. RTX 4070, Godot 4.8, Forward+.

## Captures

`workspace/2026-12-25_scrap-arena/captures/100-collapse-and-blast.jpg`
has frames of the native capture made by
`game/tests/capture_collapse_and_blast.gd`: glass, the workshop, the water
tower and the barrel of `scenes/blast_bench.tscn`. The capture with its sound
is not in Git, since it carries the library sounds; the script makes it again.
Its sound peaks at -0.5 dBFS, the ceiling of the master limiter. The capture of
the hits is `game/tests/capture_impact_sounds.gd`.

The owner listened to both on 2026-12-30: hits approved, the rest "good as a
whole".

## Frame cost of a large collapse

`godot --path . --resolution 1600x900 -- --bench-collapse`, the workshop
brought down, three runs of each, alternating. Before is 468cb2b, the branch's
base; after has every library sound in place. A Blender of another session was
open meanwhile.

| Run | Before: mean, p95, max (ms) | After: mean, p95, max (ms) |
| --- | --- | --- |
| 1 | 1.713, 2.982, 19.095 | 1.614, 2.885, 23.960 |
| 2 | 1.755, 3.231, 19.637 | 1.885, 3.459, 20.878 |
| 3 | 1.819, 3.691, 21.253 | 1.712, 2.967, 18.613 |

The runs of one version differ from each other as much as the versions do. The
slowest frame is the break itself in all six. The cost of a blast was not
measured: nothing in the game explodes yet.
