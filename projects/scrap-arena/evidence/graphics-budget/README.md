# Scrap Arena graphics baseline (issue #219)

The measurement behind the graphics budget for the reference PC (RTX 4070) and
the laptop (GTX 1650 Ti). This file sets no budget number: none is set before
the baseline exists.

## What is measured

The build is pinned to `0a2c1aa`, the one that passed the scale gate of #65,
at 1600x900 with vsync off. The same series runs on both machines.

| set | scenario | why |
|---|---|---|
| `scale-cold` | scale bench, first run after a restart | cold load time |
| `scale`, `scale-probe` | the city: drive, collapse, dig, burst | the destructible world at full size |
| `fight`, `fight-probe` | district, `--bench=500 --bench-frames=12000 --enemies` | a fight with enemies and effects |
| `drive`, `drive-probe` | district, the same with `--bench-drive` | driving and ramming |

The plain sets give the frame times to read beside earlier evidence. The `probe`
sets run the same scenes through `render_probe.gd`, which adds render CPU and
GPU time, draw calls, primitives and memory per frame; `nvidia-smi` adds the
GPU's memory and temperature. The difference between the two is the probe's own
cost.

## Running it

Once per machine, outside the measuring window (it imports the pinned checkout,
it measures nothing):

From the repository's root, in PowerShell 7:

```powershell
./projects/scrap-arena/evidence/graphics-budget/baseline.ps1 -Setup
```

Godot is taken from `-Godot`, the `GODOT` variable or
`%LOCALAPPDATA%\Programs\Godot\4.8-stable`, in this order.

In the window, after a restart, with no Claude session, desktop app, Godot,
Blender or ComfyUI running, the laptop on mains power:

```powershell
./projects/scrap-arena/evidence/graphics-budget/baseline.ps1
```

It is over when it prints `done:` with the output folder, which holds
`summary.md`. `-ShowOnly` prints the commands and starts nothing.

Time needed: about 25 minutes on the reference PC, estimated from the gate's
run times. About 60 minutes on the laptop, a guess: no run on it has been timed.

## Limits

- The raw logs hold local paths. Commit `summary.md` and `machine.txt` after
  reading them, not the raw files.
- The scale bench's drive covers only part of its loop.
- On a slower machine the scale bench can report a stand-in inside the field's
  radius (#206). It is a finding of the run, not a fault of these tools.

## Tried so far

Headless only, so nothing rendered: the probe wrote its file from a short fight
bench, the scale bench started once under it, the summary was made from that
file, the series script printed its commands and refused to start with sessions
open. GPU times, the adapter check, the `nvidia-smi` sampler and a full series
have not run.
