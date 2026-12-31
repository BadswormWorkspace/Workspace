# The heavy cannon's shot (#103)

Date: 2026-12-31. RTX 4070, Godot 4.8, Forward+.

## Capture

`workspace/2026-12-25_scrap-arena/captures/103-cannon-shot.mp4` is the native
capture, with its sound: the player's tank from the game's own camera, the same
tank from the side, then the leader tank, an enemy, firing at the player. It
was recorded from a clean checkout, without the commercial library sounds, so
the falling debris of the annex is silent in it. From
`projects/scrap-arena/game/`, this makes it again:

```
godot --path . --fixed-fps 60 --write-movie shot.avi -s res://tests/capture_cannon_shot.gd
ffmpeg -i shot.avi -c:v libx264 -crf 24 -pix_fmt yuv420p -c:a aac 103-cannon-shot.mp4
```

It is 1152 x 648, the movie writer's size. Its sound peaks at -0.72 dBFS, under
the ceiling of the master limiter, with no sample at full scale. The sound
starts 0 to 35 ms after the shot in the movie's own clock.

**What the owner approved.** Not this file, but a second recording of the same
scene. Both were made on 2026-12-31 at cafbaa8 with the command above, a minute
apart. The owner's was made in a checkout that has the library sounds, so the
debris is heard in it too. It is not in the repository, as it contains those
sounds; to make it again, put them in place first (`audio/cut_library.py`). The
cannon's sounds, flash, smoke and recoil come from the same code and files in
both.

The owner's answers, in teo-audio-vfx's chat on 2026-12-31: the five sounds
("R1, R3, R7, V5, V9"), then, on that recording, "tutto ok" to its level, flash,
smoke and recoil.

Both recordings are older than the merge of #157 (a vehicle leans where it lost
wheels) and #161 (the camera keeps off walls). The recoil goes on over the lean,
as `tests/test_cannon_shot.gd` checks and the next section shows.

## On a machine that leans

`workspace/2026-12-25_scrap-arena/captures/103-recoil-leaning.jpg` has six frames
of one shot, from 4 frames before it to 210 after, at 60 a second.

**The machine is made up for this.** No design in `data/robots/` has both wheels
and the heavy cannon: the tanks have tracks. This is the game's vehicle with the
heavy cannon in place of its gun, in a place `DesignRules.check_place` accepts,
and its front left wheel destroyed. It was filmed at a42cdec from the left, from
the front left and from behind, by a temporary script that is not in the
repository.

teo-audio-vfx looked at frames of the three views: cannon, turret and hull tip
back together, the wheels stay on the ground, and the machine comes back to its
lean. In the drawn meshes, over two shots in each view:

| Part | Most it moved | Most it turned | From its lean at the end |
| --- | --- | --- | --- |
| heavy cannon | 0.721 m | 3.11° | 0.0000 m, 0.000° |
| roof turret, chassis | 0.078 m | 3.11° | 0.0000 m, 0.000° |
| a wheel left on | 0.000 m | 0.00° | 0.0000 m, 0.000° |

The owner has not seen this one.

## Seen only

`tests/test_cannon_shot.gd` checks that the colliders, the muzzle and the
machine stay where they are while the barrel slides and the hull tips, that the
point under the crosshair stays the same through the camera's kick, and that
all is back in place after. The whole suite passes: `tests/test_*.gd` and
`tests/check_physics_engine.gd`.

## Frame cost

`godot --path . --resolution 1600x900 -s res://tests/bench_cannon_shot.gd`:
four tanks in view fire ten volleys on the same tick, the most muzzle blasts
the game plays at once. Before is 8a93eac, the branch's base, with the bench
copied in. After is 44b3cd0: the runs were made on its files before they were
committed, and the game's files did not change in between. The later commits
are not measured: cafbaa8 changes the cannon's sounds, and the merges bring in
other work. Two series on 2026-12-30, each of three runs of both versions,
alternating; no other Godot or Blender ran, but the desktop was in use. The
sounds were still the library's. Mean and p95 in ms:

| Series, run | Before, whole run | After, whole run | Before, 0.5 s after a volley | After, 0.5 s after a volley |
| --- | --- | --- | --- | --- |
| 1, 1 | 3.040, 5.693 | 2.407, 4.333 | 3.001, 5.926 | 2.435, 4.464 |
| 1, 2 | 1.918, 3.398 | 1.466, 2.060 | 1.949, 3.398 | 1.527, 2.103 |
| 1, 3 | 1.349, 1.988 | 1.472, 2.168 | 1.380, 1.991 | 1.526, 2.215 |
| 2, 1 | 2.064, 3.891 (a) | 1.968, 3.623 | 2.161, 3.974 (a) | 2.086, 3.992 |
| 2, 2 | 1.466, 2.641 (a) | 3.018, 5.370 | 1.532, 2.571 (a) | 3.045, 5.440 |
| 2, 3 | 1.365, 1.859 | 1.544, 2.216 | 1.393, 1.868 | 1.615, 2.416 |

(a) Only three of the four tanks fired in most volleys of this run.

The runs of one version differ more than the versions do. The third pair of
each series is the quietest: there the effect adds 0.12 and 0.18 ms to the mean
frame, 0.15 and 0.22 ms in the half second after a volley. The slowest frame of
those runs is 17 to 18 ms in both versions.
