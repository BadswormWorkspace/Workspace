# Wrecks of destroyed robots look burnt (#146)

Date: 2026-12-31, Godot 4.8, on `4a65e83` of `concept/scrap-arena`.

## What was wrong

When a robot's core is destroyed, the modules still joined together come off as
one body, with their colours. A tank killed through its core stays a whole
tank, and nothing in its shape says it is dead.

## What changed

- The modules of a robot whose core is destroyed are drawn covered in soot, the
  player's too. How much is one number, `ModuleView.BURNT` (0.93), a first
  value. At 0.8 the tank's orange stripe still stood out.
- What a live robot loses keeps its colours.
- Only the drawing changes: salvage, its marker, colliders and the way the
  wreck falls are as before. A module collected from a wreck is mounted with
  its own colours.

The wreck keeps the shape of a whole tank. If playing shows that colour is not
enough, breaking the shape is the next step, and changes how wrecks fall.

## Checks

- `game/tests/test_wrecks_look_burnt.gd`: tank and vehicle; it fails on the base.
- The headless suite: every file exits 0.
- Captures looked at, from 14, 30 and 50 m: a live tank between two wrecks. Two
  of them are in `146-burnt-wrecks.png`, in
  `workspace/2026-12-25_scrap-arena/captures/`.
- Frame time not measured; the shader gains two mixes.
