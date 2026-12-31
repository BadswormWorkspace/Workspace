# Graphics baseline

- gpu: NVIDIA GeForce RTX 4070, 12282 MiB, 621.47
- cpu: 12th Gen Intel(R) Core(TM) i7-12700K
- ram: 63.8 GB
- windows: 10.0.26300
- processes named claude at the start: 15
- power: GUID combinazione risparmio energia: 381b4222-f694-41f0-9685-ff5bb260df2e  (Bilanciato)
- battery: none
- commit: 0a2c1aa, resolution: 1600x900, started: 2026-12-31T13:47:15

## Probe runs

| run | phase | frame p50 ms | frame p95 ms | frame max ms | render CPU p95 ms | render GPU p95 ms | draw calls p95 | primitives p95 | video MB, peak | static MB, peak |
|---|---|---|---|---|---|---|---|---|---|---|
| drive-probe-1 | fight | 1.39 | 4.00 | 7.19 | 0.64 | 1.13 | 1,121 | 5,230,600 | 248 | 447 |
| drive-probe-2 | fight | 1.49 | 4.24 | 6.95 | 0.68 | 1.12 | 1,104 | 5,221,284 | 248 | 447 |
| drive-probe-3 | fight | 1.39 | 4.04 | 14.73 | 0.62 | 1.13 | 1,118 | 5,224,512 | 248 | 447 |
| fight-probe-1 | fight | 1.51 | 3.85 | 7.33 | 0.75 | 1.13 | 1,002 | 5,333,748 | 248 | 446 |
| fight-probe-2 | fight | 1.51 | 3.81 | 5.55 | 0.77 | 1.13 | 1,004 | 5,333,364 | 248 | 446 |
| fight-probe-3 | fight | 1.52 | 3.83 | 5.92 | 0.75 | 1.13 | 1,001 | 5,333,028 | 248 | 446 |
| scale-probe-1 | drive | 7.27 | 11.64 | 41.08 | 5.58 | 9.11 | 3,752 | 55,371,908 | 232 | 496 |
| scale-probe-1 | collapse | 7.85 | 9.99 | 24.42 | 5.85 | 7.77 | 3,266 | 41,291,416 | 234 | 534 |
| scale-probe-1 | dig | 7.05 | 10.64 | 14.75 | 5.59 | 6.62 | 3,453 | 35,750,666 | 251 | 541 |
| scale-probe-1 | burst | 7.18 | 9.97 | 17.87 | 5.85 | 6.35 | 3,643 | 35,053,618 | 256 | 546 |
| scale-probe-2 | drive | 6.64 | 9.88 | 15.78 | 4.31 | 8.73 | 3,802 | 56,178,276 | 232 | 494 |
| scale-probe-2 | collapse | 7.04 | 8.60 | 26.59 | 3.66 | 6.95 | 3,291 | 41,525,442 | 234 | 533 |
| scale-probe-2 | dig | 5.81 | 7.11 | 11.76 | 3.28 | 5.58 | 3,366 | 35,203,712 | 250 | 539 |
| scale-probe-2 | burst | 5.76 | 6.48 | 14.77 | 3.64 | 5.55 | 3,618 | 35,057,370 | 253 | 543 |
| scale-probe-3 | drive | 6.70 | 10.20 | 88.71 | 4.42 | 8.69 | 3,788 | 55,785,320 | 232 | 495 |
| scale-probe-3 | collapse | 7.01 | 8.64 | 23.74 | 3.55 | 6.98 | 3,260 | 41,295,036 | 234 | 533 |
| scale-probe-3 | dig | 6.14 | 7.14 | 12.56 | 3.56 | 5.79 | 3,428 | 35,665,444 | 250 | 540 |
| scale-probe-3 | burst | 5.74 | 6.39 | 15.27 | 3.58 | 5.54 | 3,611 | 35,056,784 | 254 | 544 |

## GPU

The GPU's memory is the whole machine's; the first sample is before the game starts.

| run | memory first MB | memory peak MB | temperature peak C |
|---|---|---|---|

## The benches' own lines

### check-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
enemies: 3 alive at end, the current ones made 0 attacks and fired 0 shots, over 0.4 s measured
```

### drive-1-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
driven: rams robot 7, piece 0, knocked 0, other 0 | the player's vehicle alive at the end
enemies: 3 alive at end, the current ones made 8 attacks and fired 8 shots, over 21.8 s measured
```

### drive-2-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
driven: rams robot 8, piece 0, knocked 0, other 0 | the player's vehicle alive at the end
enemies: 3 alive at end, the current ones made 8 attacks and fired 8 shots, over 20.9 s measured
```

### drive-3-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
driven: rams robot 7, piece 0, knocked 0, other 0 | the player's vehicle alive at the end
enemies: 3 alive at end, the current ones made 8 attacks and fired 8 shots, over 20.4 s measured
```

### drive-probe-1-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
driven: rams robot 7, piece 0, knocked 0, other 0 | the player's vehicle alive at the end
enemies: 3 alive at end, the current ones made 8 attacks and fired 8 shots, over 20.4 s measured
```

### drive-probe-2-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
driven: rams robot 7, piece 0, knocked 0, other 0 | the player's vehicle alive at the end
enemies: 3 alive at end, the current ones made 8 attacks and fired 8 shots, over 21.7 s measured
```

### drive-probe-3-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
driven: rams robot 8, piece 0, knocked 0, other 0 | the player's vehicle alive at the end
enemies: 3 alive at end, the current ones made 8 attacks and fired 8 shots, over 20.3 s measured
```

### fight-1-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
enemies: 3 alive at end, the current ones made 12 attacks and fired 12 shots, over 21.3 s measured
```

### fight-2-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
enemies: 3 alive at end, the current ones made 12 attacks and fired 12 shots, over 21.1 s measured
```

### fight-3-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
enemies: 3 alive at end, the current ones made 12 attacks and fired 12 shots, over 21.7 s measured
```

### fight-probe-1-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
enemies: 3 alive at end, the current ones made 13 attacks and fired 13 shots, over 22.1 s measured
```

### fight-probe-2-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
enemies: 3 alive at end, the current ones made 13 attacks and fired 13 shots, over 22.1 s measured
```

### fight-probe-3-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
enemies: 3 alive at end, the current ones made 13 attacks and fired 13 shots, over 22.1 s measured
```

### scale-1-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
load: 8.22 s from start to the first frame drawn (before the build 1.56 s, build 6.35 s, first frame 0.30 s) | build: look 0.00 s, placements 0.01 s, types 1.24 s (meshes 0.62 s, cube arrays 0.62 s), ground 2.47 s, stand-ins 0.06 s, buildings 2.56 s (contacts 1.87 s: between pieces 1.39 s, on the ground 0.48 s)
drive: frame ms (1200 frames) mean 7.030 | p50 6.631 | p95 10.094 | max 77.353 (frame 2) | draw calls p95 3730 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 128 (0 made real) | real 238 | made real 81 | field us mean 1130 | p95 4657 | max 9660 | stand-in within 325.5 m in 0 frames, nearest 422.3 m
collapse: frame ms (1200 frames) mean 7.080 | p50 7.004 | p95 8.651 | max 26.508 (frame 1) | draw calls p95 3263 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 14147 (240 cubes of 8 pieces, in one batch) | jump us 1185587 (78 made real) | real 316 | made real 0 | field us mean 63 | p95 77 | max 104
dig: frame ms (1200 frames) mean 6.074 | p50 5.898 | p95 7.254 | max 11.098 (frame 1) | draw calls p95 3428 | falling parts at most 16 | piece rebuild us mean 1360 | max 3474 (219) | chunk rebuild us mean 1056 | max 2431 (218) | dig expected 437.3 cubes (60 a second over 7.29 s), removed 219 cubes of pieces and 218 cells of the ground | support pass us mean 135 | max 294 (191) | jump us 106 (0 made real) | real 316 | made real 0 | field us mean 65 | p95 82 | max 128
burst: frame ms (1200 frames) mean 5.804 | p50 5.733 | p95 6.406 | max 15.830 (frame 1) | draw calls p95 3614 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2426 | max 4220 (14) | support pass us mean 180 | max 221 (15) | jump us 48821 (4 made real) | real 320 | made real 0 | field us mean 62 | p95 75 | max 158
```

### scale-2-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
load: 8.28 s from start to the first frame drawn (before the build 1.54 s, build 6.42 s, first frame 0.32 s) | build: look 0.00 s, placements 0.01 s, types 1.30 s (meshes 0.63 s, cube arrays 0.67 s), ground 2.57 s, stand-ins 0.06 s, buildings 2.48 s (contacts 1.82 s: between pieces 1.35 s, on the ground 0.47 s)
drive: frame ms (1200 frames) mean 6.897 | p50 6.621 | p95 10.118 | max 17.621 (frame 75) | draw calls p95 3813 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 133 (0 made real) | real 236 | made real 79 | field us mean 1079 | p95 4537 | max 9765 | stand-in within 325.5 m in 0 frames, nearest 422.0 m
collapse: frame ms (1200 frames) mean 7.110 | p50 7.035 | p95 8.673 | max 24.215 (frame 1) | draw calls p95 3282 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12592 (240 cubes of 8 pieces, in one batch) | jump us 1187228 (79 made real) | real 315 | made real 0 | field us mean 65 | p95 77 | max 133
dig: frame ms (1200 frames) mean 6.015 | p50 5.889 | p95 6.806 | max 13.525 (frame 1) | draw calls p95 3366 | falling parts at most 22 | piece rebuild us mean 1300 | max 3508 (217) | chunk rebuild us mean 1026 | max 2296 (216) | dig expected 433.1 cubes (60 a second over 7.22 s), removed 217 cubes of pieces and 216 cells of the ground | support pass us mean 135 | max 270 (189) | jump us 67 (0 made real) | real 315 | made real 0 | field us mean 64 | p95 81 | max 191
burst: frame ms (1200 frames) mean 5.835 | p50 5.752 | p95 6.433 | max 27.088 (frame 1089) | draw calls p95 3611 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2324 | max 4112 (15) | support pass us mean 182 | max 273 (16) | jump us 47381 (4 made real) | real 319 | made real 0 | field us mean 63 | p95 75 | max 142
```

### scale-3-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
load: 8.50 s from start to the first frame drawn (before the build 1.61 s, build 6.58 s, first frame 0.31 s) | build: look 0.01 s, placements 0.01 s, types 1.45 s (meshes 0.72 s, cube arrays 0.73 s), ground 2.55 s, stand-ins 0.06 s, buildings 2.50 s (contacts 1.84 s: between pieces 1.37 s, on the ground 0.48 s)
drive: frame ms (1200 frames) mean 7.028 | p50 6.696 | p95 10.801 | max 73.129 (frame 2) | draw calls p95 3766 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 158 (0 made real) | real 238 | made real 81 | field us mean 1135 | p95 4654 | max 10045 | stand-in within 325.5 m in 0 frames, nearest 420.9 m
collapse: frame ms (1200 frames) mean 7.099 | p50 7.023 | p95 8.698 | max 23.618 (frame 1) | draw calls p95 3267 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12382 (240 cubes of 8 pieces, in one batch) | jump us 1172568 (78 made real) | real 316 | made real 0 | field us mean 63 | p95 81 | max 152
dig: frame ms (1200 frames) mean 6.095 | p50 6.146 | p95 7.313 | max 13.173 (frame 1) | draw calls p95 3425 | falling parts at most 16 | piece rebuild us mean 1358 | max 3429 (219) | chunk rebuild us mean 1062 | max 2651 (219) | dig expected 438.8 cubes (60 a second over 7.31 s), removed 219 cubes of pieces and 219 cells of the ground | support pass us mean 139 | max 271 (191) | jump us 65 (0 made real) | real 316 | made real 0 | field us mean 67 | p95 82 | max 155
burst: frame ms (1200 frames) mean 5.846 | p50 5.748 | p95 6.523 | max 17.214 (frame 1) | draw calls p95 3616 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2413 | max 3975 (15) | support pass us mean 182 | max 247 (16) | jump us 49285 (4 made real) | real 320 | made real 0 | field us mean 64 | p95 77 | max 158
```

### scale-cold-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
load: 9.69 s from start to the first frame drawn (before the build 2.43 s, build 7.05 s, first frame 0.22 s) | build: look 0.00 s, placements 0.01 s, types 1.47 s (meshes 0.72 s, cube arrays 0.74 s), ground 2.59 s, stand-ins 0.06 s, buildings 2.90 s (contacts 1.98 s: between pieces 1.48 s, on the ground 0.50 s)
drive: frame ms (1200 frames) mean 7.279 | p50 6.997 | p95 11.527 | max 60.608 (frame 2) | draw calls p95 3791 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 159 (0 made real) | real 239 | made real 82 | field us mean 1229 | p95 4873 | max 12103 | stand-in within 325.5 m in 0 frames, nearest 415.7 m
collapse: frame ms (1200 frames) mean 7.301 | p50 7.063 | p95 8.871 | max 27.328 (frame 1) | draw calls p95 3266 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 13569 (240 cubes of 8 pieces, in one batch) | jump us 1314574 (78 made real) | real 317 | made real 0 | field us mean 71 | p95 88 | max 151
dig: frame ms (1200 frames) mean 6.145 | p50 6.207 | p95 7.167 | max 16.458 (frame 1) | draw calls p95 3440 | falling parts at most 16 | piece rebuild us mean 1365 | max 4182 (221) | chunk rebuild us mean 1065 | max 2503 (221) | dig expected 442.4 cubes (60 a second over 7.37 s), removed 221 cubes of pieces and 221 cells of the ground | support pass us mean 138 | max 252 (193) | jump us 73 (0 made real) | real 317 | made real 0 | field us mean 65 | p95 82 | max 152
burst: frame ms (1200 frames) mean 5.853 | p50 5.738 | p95 6.543 | max 15.398 (frame 1) | draw calls p95 3612 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2357 | max 3970 (15) | support pass us mean 176 | max 208 (16) | jump us 40217 (3 made real) | real 320 | made real 0 | field us mean 62 | p95 78 | max 155
```

### scale-probe-1-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
load: 8.06 s from start to the first frame drawn (before the build 1.55 s, build 6.35 s, first frame 0.16 s) | build: look 0.00 s, placements 0.01 s, types 1.23 s (meshes 0.60 s, cube arrays 0.63 s), ground 2.49 s, stand-ins 0.07 s, buildings 2.56 s (contacts 1.86 s: between pieces 1.38 s, on the ground 0.48 s)
drive: frame ms (1200 frames) mean 7.413 | p50 7.276 | p95 11.641 | max 41.078 (frame 1) | draw calls p95 3753 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 165 (0 made real) | real 239 | made real 82 | field us mean 1201 | p95 4809 | max 10193 | stand-in within 325.5 m in 0 frames, nearest 419.4 m
collapse: frame ms (1200 frames) mean 7.913 | p50 7.858 | p95 9.989 | max 24.385 (frame 209) | draw calls p95 3266 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12627 (240 cubes of 8 pieces, in one batch) | jump us 1235313 (78 made real) | real 317 | made real 0 | field us mean 77 | p95 118 | max 223
dig: frame ms (1200 frames) mean 7.280 | p50 7.046 | p95 10.655 | max 14.701 (frame 486) | draw calls p95 3453 | falling parts at most 16 | piece rebuild us mean 1616 | max 4519 (262) | chunk rebuild us mean 1262 | max 3195 (262) | dig expected 524.2 cubes (60 a second over 8.74 s), removed 262 cubes of pieces and 262 cells of the ground | support pass us mean 151 | max 375 (230) | jump us 66 (0 made real) | real 317 | made real 0 | field us mean 74 | p95 106 | max 159
burst: frame ms (1200 frames) mean 7.360 | p50 7.178 | p95 9.959 | max 17.871 (frame 1) | draw calls p95 3643 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2924 | max 4811 (18) | support pass us mean 213 | max 319 (20) | jump us 42018 (3 made real) | real 320 | made real 0 | field us mean 80 | p95 110 | max 207
```

### scale-probe-2-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
load: 8.16 s from start to the first frame drawn (before the build 1.53 s, build 6.30 s, first frame 0.32 s) | build: look 0.00 s, placements 0.01 s, types 1.18 s (meshes 0.58 s, cube arrays 0.60 s), ground 2.48 s, stand-ins 0.06 s, buildings 2.56 s (contacts 1.86 s: between pieces 1.38 s, on the ground 0.48 s)
drive: frame ms (1200 frames) mean 6.844 | p50 6.635 | p95 9.877 | max 15.770 (frame 26) | draw calls p95 3813 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 145 (0 made real) | real 235 | made real 78 | field us mean 1056 | p95 4334 | max 9575 | stand-in within 325.5 m in 0 frames, nearest 422.1 m
collapse: frame ms (1200 frames) mean 7.097 | p50 7.038 | p95 8.595 | max 26.586 (frame 1) | draw calls p95 3291 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12977 (240 cubes of 8 pieces, in one batch) | jump us 1164932 (80 made real) | real 315 | made real 0 | field us mean 66 | p95 77 | max 126
dig: frame ms (1200 frames) mean 5.894 | p50 5.811 | p95 7.105 | max 11.758 (frame 1) | draw calls p95 3366 | falling parts at most 22 | piece rebuild us mean 1283 | max 3275 (212) | chunk rebuild us mean 1018 | max 2374 (212) | dig expected 424.4 cubes (60 a second over 7.07 s), removed 212 cubes of pieces and 212 cells of the ground | support pass us mean 132 | max 219 (185) | jump us 55 (0 made real) | real 315 | made real 0 | field us mean 58 | p95 70 | max 102
burst: frame ms (1200 frames) mean 5.838 | p50 5.759 | p95 6.470 | max 14.773 (frame 1) | draw calls p95 3618 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2362 | max 4229 (15) | support pass us mean 177 | max 212 (16) | jump us 46499 (4 made real) | real 319 | made real 0 | field us mean 63 | p95 76 | max 123
```

### scale-probe-3-1

```
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
load: 8.07 s from start to the first frame drawn (before the build 1.53 s, build 6.24 s, first frame 0.30 s) | build: look 0.00 s, placements 0.01 s, types 1.20 s (meshes 0.59 s, cube arrays 0.61 s), ground 2.49 s, stand-ins 0.06 s, buildings 2.48 s (contacts 1.83 s: between pieces 1.36 s, on the ground 0.47 s)
drive: frame ms (1200 frames) mean 6.999 | p50 6.692 | p95 10.206 | max 88.722 (frame 2) | draw calls p95 3788 | falling parts at most 0 | piece rebuild us none | chunk rebuild us none | jump us 126 (0 made real) | real 238 | made real 81 | field us mean 1130 | p95 4522 | max 9613 | stand-in within 325.5 m in 0 frames, nearest 421.3 m
collapse: frame ms (1200 frames) mean 7.096 | p50 7.014 | p95 8.638 | max 23.739 (frame 1) | draw calls p95 3260 | falling parts at most 102 | piece rebuild us none | chunk rebuild us none | cut us 12181 (240 cubes of 8 pieces, in one batch) | jump us 1191087 (78 made real) | real 316 | made real 0 | field us mean 59 | p95 77 | max 163
dig: frame ms (1200 frames) mean 6.107 | p50 6.132 | p95 7.145 | max 12.562 (frame 1) | draw calls p95 3428 | falling parts at most 16 | piece rebuild us mean 1344 | max 3457 (220) | chunk rebuild us mean 1064 | max 2449 (219) | dig expected 439.7 cubes (60 a second over 7.33 s), removed 220 cubes of pieces and 219 cells of the ground | support pass us mean 138 | max 299 (192) | jump us 71 (0 made real) | real 316 | made real 0 | field us mean 66 | p95 78 | max 170
burst: frame ms (1200 frames) mean 5.807 | p50 5.739 | p95 6.385 | max 15.273 (frame 1) | draw calls p95 3611 | falling parts at most 5 | piece rebuild us none | chunk rebuild us none | bursts us mean 2248 | max 3811 (14) | support pass us mean 174 | max 199 (15) | jump us 46866 (4 made real) | real 320 | made real 0 | field us mean 58 | p95 71 | max 132
```

