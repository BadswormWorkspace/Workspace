# Scrap Arena graphics baseline (issue #219)

The measurement behind the graphics budget for the reference PC (RTX 4070) and
the laptop (GTX 1650 Ti). This file sets no budget number: none is set before
the baseline exists.

The scenarios in detail and the provisional work list are in
[preparation.md](preparation.md).

## What is measured

The build is pinned to `0a2c1aa`, the one that passed the scale gate of #65,
at 1600x900 with vsync off. The same series runs on both machines.

`-Commit <hash>` measures another build, with its own checkout: to compare a
fix, run the series once on the commit before it and once on the fix, with the
same `-Commit` given to `-Setup` and to the series. A commit with an asset
manifest takes its models from the asset store
([docs/asset-store](../../../../docs/asset-store/README.md)): `-Setup` restores
them and stops if one is missing. The baseline's own commit holds its models in
Git and needs no store.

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

In the window, with the video queue stopped, no Godot, Blender or ComfyUI
running and the laptop on mains power. Claude sessions may stay open but idle,
and nobody sends them a message until the series is over. The programmer starts
it, after telling the producer (the owner, 2026-12-31). `scale-cold` is a cold
load only as the first run after a restart:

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

## Reference PC, 2026-12-31

`pc-rtx-4070/` holds the summary and the machine of the first full series, made
with Claude sessions open and idle and the video queue stopped. No run logged an
`ERROR` or a `WARNING`.

- The GPU table is empty: the sampler asked `nvidia-smi` for a field that does
  not exist, so the whole machine's video memory and the temperature were not
  recorded. The game's own video memory was. The sampler is fixed, its field
  and a lost output buffer, and tried alone; no run was made again.
- `scale-cold` was the first run of the series, not of a restart: its load is
  not a cold one.
- The power plan was the balanced one.
- Other processes used about 10 to 18 % of the CPU on average in each run.
  `scale-probe-1`, the highest, is slower than its two repeats.

The laptop has not been measured.
