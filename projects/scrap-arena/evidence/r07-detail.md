# R07: the detail pass, the checks and the renders

Issue #57. R07, the six-wheel salvage truck, revised to the owner's detail
target (`docs/scrap-arena/detail-target.md`). The ports, hangers, anchors,
keep-clear volumes and cubes did not move. The pass starts from commit
`0691dfb`.

Run from `projects/scrap-arena/game/`, with `blender` for Blender 5.3's
`blender.exe` and `godot` for Godot 4.8's console build. Neither runs while
another Blender or Godot is running.

| Step | Command | Result |
| --- | --- | --- |
| Build | `blender -b --factory-startup -P ../art/r07/build_r07.py` | exit 0 |
| Verify | `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r07/r07_layout.json ../art/r07/r07.blend` | `verify r07: PASS`, 136300 triangles (budget 200000) |
| Pipeline test | `blender -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py` | `base pipeline: PASS` |
| Layout | `python projects/scrap-arena/evidence/r07_layout_diff.py 0691dfb`, from the repository root | every entry the same |
| Other models | `git diff --stat` on the R03, M04 and T05 art and model folders | empty |
| Import | `godot --headless --path . --editor --quit` | exit 0; no error in the log |
| Renders | `blender -b --factory-startup -P ../art/shared/cel_preview.py -- ../art/r07/r07.blend ../../../workspace/2026-12-25_scrap-arena/captures r07-after` | four images |

## The triangle budget

`TRIANGLE_BUDGET` goes from 120000 to 200000 on the owner's decision of
2026-12-30, on trial. The owner's words, with their source:

- "200000 e vediamo , forse siamo stati conservativi" (200000 and let us see, we
  may have been conservative): chat with the producer, who had asked about
  135000 and relayed the answer to mira-artist the same day;
- "alziamolo ancora, poniamolo a 200000 e vediamo come va" (raise it further,
  set it to 200000 and let us see how it goes): chat with mira-artist.

It is a figure to revisit, not one to fill. Counts from each base's `verify`
`triangles:` line on that day:

| Base | Triangles | Left under 200000 |
| --- | --- | --- |
| R03 | 102860 | 97140 |
| R07, after this pass (104844 before) | 136300 | 63700 |
| M04, after #56 | 45340 | 154660 |
| T05 | 102966 | 97034 |

**The effect on the scale gate is not measured.** Plan 1b's gate is its Task 6
scale bench (`godot --path . --resolution 1600x900
res://scenes/scale_bench.tscn`), and no game script or scene loads a base's
model yet, so that bench cannot show what the bases' triangles cost. The first
runs that draw them are the fight benches of `bases-into-game-plan.md`, Task 4,
Step 6 (`--design=3` and `--design=5`), against that plan's baseline A2; the
figure is to be revisited with their results.

## What changed

All of it is not solid; each feature has its own occupancy shape.

- Cab: a brush guard with spikes, bars over the windscreen and side windows, a
  light bar on the visor, a rack along the roof's edges, an antenna with a
  pennant, bands on the exhaust stack, bolted plates on the doors.
- Bed: stakes and two rails on each side, a bar through the stake pockets, a
  rack with spikes and floodlights over the headboard, cages on the clearance
  lamps.
- Chassis: armoured wedges with spikes on both bumpers, cages over the head and
  tail lamps, straps on the tool boxes.

A second round, at the owner's request to push further, added the large volumes:
overlapping plates on the bed's stakes, with a spare wheel outside the left ones
and two jerrycans outside the right ones; armour and spikes over the fender
flares; a plate on each rear corner of the cab; a sun shade over the windscreen;
a tall exhaust tip; a two-blade plough with teeth under the front bumper. The
thin tubes of the first round were made thicker, to read from far off.

The bed's side anchors' rays end below y 1.9, so the plates, the wheel and the
cans stand above the rails without taking an anchor away.

The wheels did not change.

## What the checks found on the way

The headboard rack first reached above y 3.0, farther from the bed's cubes than
the cut joins, and the bed dropped 4.91% of its cut triangles (limit 1%). The
rack now stays under 3.0 and `verify` passes.

## Renders

`workspace/2026-12-25_scrap-arena/captures/r07-before-*.png` and
`r07-after-*.png`: front, side, three-quarter and from above.
