# Scrap Arena: art inventory and references for the garage storyboard

For the garage storyboard of [#384](https://github.com/BadswormWorkspace/Workspace/issues/384)
(astra and lena). By mira-artist, 2027-01-01. Reading only: nothing was rendered,
generated or built for it. Everything in the fiction of the game.

**Where a file is.** "Git" is in the repository. "Store" is in the asset store,
listed in `assets.manifest`: `npm run assets -- restore` brings it into the
checkout, and it does not show on GitHub.

## The two machines

| Faction | Machine to draw | Why this one | The design still to be built |
| --- | --- | --- | --- |
| Scavengers (Recuperatori) | R03, the fast car | Approved, has named mount points and has modules tried on it | The raiders truck of [#322](https://github.com/BadswormWorkspace/Workspace/issues/322) (picture 5): its model is in [PR #369](https://github.com/BadswormWorkspace/Workspace/pull/369), not merged, with no mount points |
| Fortress cities (Città-fortezza) | The Vehicle | It is what the game's workshop edits, and its shape reads as fortress ([art audit](art-audit.md)) | Picture 2 of the fortress board, [#323](https://github.com/BadswormWorkspace/Workspace/issues/323): not modelled |

**Colour in the garage.** The player belongs to no faction. Decided 2026-12-31
([Art Bible](art-bible.md), decision 1): the player's machine is grey in several
shades and unmarked, and recovered modules keep their faction's colours. So the
Vehicle in the garage is drawn in greys. Whether an R03 the player drives keeps
the Scavenger paint or turns grey is not decided.

## What exists

### Scavengers: R03

| Item | State | Where |
| --- | --- | --- |
| Model | Look approved 2026-12-30 (`projects/scrap-arena/evidence/r03-detail.md`) | Source `projects/scrap-arena/art/r03/r03.blend` (store); layout `r03_layout.json` (Git); GLB in `game/data/models/r03/` (store). No robot design in the game |
| Mount points | `front`, `top`, `left`, `right`, `rear`, with positions | [Machine variants](machine-variants.md), "R03, the fast car" |
| Views of the bare machine | Front, side, three quarter, top | `workspace/2026-12-25_scrap-arena/captures/r03-after-*.png` (store) |
| Views with modules | R03-A1 … R03-A5: gun, rocket pod, shovel, mortar, impact cannon | `projects/scrap-arena/evidence/variants-a/` and `lineup-R03.jpg` (store); what each check found, `evidence/variants-batch-a.md` (Git) |
| Chosen study | Study C | `workspace/2026-12-25_scrap-arena/captures/m2-bases-5-r03-study-c.png` (store) |

### Fortress cities: the Vehicle

| Item | State | Where |
| --- | --- | --- |
| Model | In the game, accepted 2026-12-28 | Source `projects/scrap-arena/art/vehicle/vehicle.blend` (store); layout `vehicle_layout.json` (Git) |
| Modules it is made of | Wheel, chassis, ram, cabin, core, roof turret, turret gun | `game/data/robots/vehicle.tres`, `game/data/modules/` (Git); GLB in `game/data/models/vehicle/` (store), none for the core |
| Module to compare with the turret gun | Heavy cannon, the pair of lena's flow | `game/data/modules/heavy_cannon.tres` (Git); its model is the tank's, `game/data/models/tank/heavy_cannon.glb` (store) |
| Views | Game captures only, no turnaround | `workspace/2026-12-25_scrap-arena/captures/m2-stage-7-vehicle.png`, `debug-hangar-stage-4-editor.png`, `debug-hangar-stage-5-back.png` (Git) |

### The place: the debug hangar

The game already has a room where modules go on and off the Vehicle, with the
numbers beside it: `game/scenes/debug_hangar.tscn`, a walled bay with a pad and an
open door onto a yard where the machine is test driven
([design](debug-hangar-design.md), built and accepted 2026-12-27). It is a
development tool that the player does not reach, and how a player edits in a run
was left for later. Captures, in Git:
`workspace/2026-12-25_scrap-arena/captures/debug-hangar-stage-5-door.png` (the
bay from inside), `…-editor.png` and `…-test-drive.png`. Use it for the layout of
the scene, not for the finish.

### Modules and plates

| Item | State | Where |
| --- | --- | --- |
| Module names and functions | Weapons W, joints J, utility U | [Module catalog](module-catalog.md) |
| Concept sheets, each part alone | Plain, scrap and industrial finish. The art audit proposes scrap as the Scavenger reference and industrial as the fortress one | `projects/scrap-arena/art/studies/module-catalog/`, `weapons-*`, `joints-*`, `utility-*` (store) |
| Plate in the game | Glacis plate, sloped front armour in three levels, mounted from the debug hangar's catalogue | `game/data/modules/glacis.tres` (Git); its model is the tank's, `game/data/models/tank/glacis.glb` (store) |
| Plates as catalog parts | U01 armor tile, U02 wedge, U03 spaced cage, U04 skirt, U05 shield panel: drawn on `utility-01*.png` | Store |
| Catalog plates in 3D | None of U01 to U05 is a finished part. U01 appears only as a stand-in on a trial chassis; the U04 skirts of R03-A1 are not modelled; R03's welded scrap plates belong to its body and do not come off | [Weapon test kit](weapon-test-kit.md), `evidence/variants-batch-a.md` |
| Weapons and mounts in 3D | Blockouts and trial rigs that proved size and mount, not final shapes | `weapon-test-kit/`, `*-blockouts*` under the same catalog folder |

### Boards

| Board | Use | Where |
| --- | --- | --- |
| Outside the cities, picture 5 chosen, 2, 3 and 4 kept | Scavenger shapes: asymmetry, one oversized part, bare pipes and tanks | `projects/scrap-arena/evidence/faction-boards/board-raiders.jpg` (store) |
| Fortress cities, picture 2 chosen | Fortress shapes: chamfered boxes, equal wheels, full arches, plain panels | `projects/scrap-arena/evidence/faction-boards/board-fortress.jpg` (store) |

## What is missing for the storyboard

- **A garage of a faction, for the player.** No model, picture or board of a
  workshop with tools, hoists or shelves: the debug hangar is bare walls and a
  pad. [fab-packs.md](fab-packs.md) lists a factory pack as a candidate for a
  fortress workshop; it is not in the repository.
- **A turnaround of the Vehicle** without the game around it: front, side, top.
- **Plates made for these machines.** The glacis plate is the tank's part; R03 has
  none.
- **Mount points on the Vehicle.** Today a module goes on any free face; the
  fixed base with slots ([#217](https://github.com/BadswormWorkspace/Workspace/issues/217)) is planned.
- **Reinforced structures** ([#378](https://github.com/BadswormWorkspace/Workspace/issues/378)): the owner asked for designed
  reinforcements with plates; the design is not written. A first concept by
  mira-artist waits for the owner and is not a reference yet.
- **Module pictures in the photorealistic finish.** None.

## References to use

- **Shape** from the boards and models above. Draw new silhouettes; copy no
  vehicle from a film, series or miniature game.
- **Finish: not from these files.** The boards, the renders and the game are cel
  shaded, and the owner dropped cel shading on 2027-01-01. The rules for the new
  renders are open in [PR #405](https://github.com/BadswormWorkspace/Workspace/pull/405) and
  [PR #408](https://github.com/BadswormWorkspace/Workspace/pull/408). The game keeps its look while Godot is frozen.
- **The place, Scavengers** (proposed): a yard workshop made of what was found,
  with a chain hoist, jacks, a welding bench, parts hung by type, warm low sun.
- **The place, fortress cities** (proposed): a depot bay in series, with an
  overhead gantry, numbered bays, floor lines, cool shade and small steady amber
  lamps ([Art Bible](art-bible.md), "Environments").
- **Leave out** the word "police" and the other lettering on the fortress board:
  the Art Bible rules out the marks of a real force or of an existing series.
