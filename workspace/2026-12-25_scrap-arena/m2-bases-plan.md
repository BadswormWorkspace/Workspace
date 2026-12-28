# Scrap Arena M2 bases: Blender models of R03, R07 and M04 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Detailed, script-built Blender models of the three new bases, each
cut into 0.5 m cubes, exported for the game, and carrying its attachment ports,
skin anchors, keep-clear volumes and (for M04) leg pivots as data.

**Architecture:**
- **Shared pipeline.** One shared Python pipeline in `art/shared/` holds the
  work the three bases have in common:
  - claiming cubes from volume proxies, cutting parts into one piece per cube,
    and exporting one glb per module type;
  - writing a layout JSON;
  - generating skin anchors by ray casts from the grid faces;
  - checking the result;
  - rendering previews in the cel look.
- **The vehicle's build is the pattern.** `art/vehicle/build_vehicle.py` is
  copied in shape, not modified.
- **One script per base** builds its parts and declares its ports, hangers,
  keep-clear volumes and pivots; the pipeline does the rest.

**Tech Stack:** Blender 5.3 (Python, bmesh, Eevee and Workbench); Godot 4.8
for the import check only.

**Spec:** `workspace/2026-12-25_scrap-arena/m2-machines-design.md` (approved
2026-12-27). This plan covers the variant of approach A: the Blender models of
the three bases, made before game code. Other plans cover the rest of that
design:
- the debug hangar (`docs/scrap-arena/debug-hangar-plan.md`, stage 0);
- ports, skin and weight in the game (stages 1–2);
- making each base playable (stages 3–5);
- the tank's attachment points (stage 6);
- the module batches (stage 7).

Task 4b also follows `workspace/2026-12-25_scrap-arena/m2-occupancy-design.md`
(approved 2026-12-27) for its art-side part, the occupancy volumes. That
design's game-side parts wait for the stage 1 and stage 7 plans.

Paths below are relative to `projects/scrap-arena/` unless they start with
`workspace/`.

## Global Constraints

- **Engine and tools.** Godot 4.8, GDScript, Jolt; Blender 5.3 driven by
  Python scripts. Editable sources (`.py`, `.blend`) sit next to their
  exported models.
- **Nothing paid or generated.** No paid providers, no image generation, no
  bought assets.
- **The M2 look:** cel shaded, as in
  `workspace/2026-12-25_scrap-arena/references/m2-look-wasteland.png`, with
  wear drawn by the shaders.
  - Geometry is modelled once; the level (L1 scrap, L2 clean, L3 painted) is
    given by material parameters.
  - Materials use the slot names of `art/vehicle/build_vehicle.py`
    `make_materials()`: `paint`, `panel`, `steel`, `track`, `rubber`,
    `accent`, `glass`, `marking`, `lamp`, plus the dark `cut` material on
    cut faces. The game's robot shader then draws them as it draws the
    vehicle.
- **Occupancy stays on the 0.5 m grid.** Ports and anchors sit at grid
  positions for occupancy and for the M1 rules; their own offsets give the
  visual seat.
- **Ports follow `workspace/2026-12-25_scrap-arena/assembly-mechanics.md`:**
  - each port has an owner body, an origin `p`, an outward unit normal `n` and
    a perpendicular unit reference `u`;
  - it mounts in four quarter-turn orientations;
  - axes are +X right, +Y up, −Z forward, in metres (Godot's).
- **Skin rules:**
  - a piece rests only on a solid surface, never on tubes, lamps or hoops;
  - pieces may overhang the grid by up to 0.5 m;
  - nothing may be placed in a moving part's sweep;
  - skirts leave room for wheel travel.
- **The base is locked.** Base parts are not removed or added; only add-ons
  are.
- **This plan writes no game code.** In the game folder it adds only model
  assets: `data/models/<base>/*.glb` and their `.import` files. M1 and M2
  part 1 keep passing because nothing they run changes.
- **Repository content in English.** No volatile totals in prose.
- **Commits:**
  - commit only the files you made or changed, by exact path:
    `git add -- <files>`, then `git commit -F - -- <files>`;
  - the owner keeps unrelated entries staged, so
    `git diff --cached --name-only | wc -l` must be the same before and after
    each commit;
  - never commit `workspace/workspace.json` or `THIRD_PARTY_NOTICES.md`;
  - untracked files you did not make belong to the owner's parallel work:
    never add, move or delete them. These include the images in
    `art/studies/`, `docs/scrap-arena/` and
    `workspace/2026-12-25_scrap-arena/{media/,module-review.card.json,carriage-bench/}`.
    You may read them as references.
  - end the message with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Shared machine:**
  - another plan may be running Godot tests at the same time, so never kill
    Godot by image name;
  - run one Blender process at a time, and keep renders modest (Eevee, low
    samples).
- **Every task closes the same way:**
  - an evidence file `evidence/m2-bases-<n>.md`, with commands, raw check
    output and renders, the renders labelled "Blender render, not the game";
  - renders saved as `workspace/2026-12-25_scrap-arena/captures/m2-bases-<n>-*.png`;
  - a **Result** line in this plan;
  - a commit.

## Review Focus

1. **Skin on a tube or lamp.** A face whose ray first meets a tube, lamp or
   hoop must get no anchor; a piece there would float. Test in Task 1.
2. **Skin in a wheel's way.** An anchor or hanger inside a wheel's travel or
   steering sweep must be reported. Test in Task 1, then checked for every
   base by `verify_base`.
3. **A port off the surface.** A port floating off its body, or with a normal
   that is not one of ±X, ±Y, ±Z, must be reported. Test in Task 1.
4. **A right leg that is a turned-around left leg.** Turning a reverse-knee leg
   around points its knee the wrong way, so the right legs must bend the same
   way as the left. Test in Task 4.
5. **Geometry lost in the cut.** A cube with no piece, a piece with no cube, or
   triangles dropped silently. Each type reports pieces, cubes and dropped
   triangles. Test in Task 1, checked for every base.

---

### Task 1: The shared base pipeline

**Output:** the shared code the three bases use, proved on a small fixture.

**Files:**
- Create:
  - `art/shared/base_pipeline.py`
  - `art/shared/attachments.py`
  - `art/shared/verify_base.py`
  - `art/shared/cel_preview.py`
  - `art/shared/tests/test_base_pipeline.py`
- Do not modify `art/vehicle/build_vehicle.py`. It stays the source of the
  vehicle. Its cube claiming, cutting, export and layout code is the model to
  adapt.
- Reuse the shape helpers in `art/shared/modelling.py` (`bm_box`,
  `bm_cylinder`, `bm_tube`, `bm_prism`, `bolts`, `make_material`, …) rather
  than copying them. Add to that file only shapes the vehicle file has and it
  lacks.

**Interfaces:**
- Produces, in `base_pipeline.py`:
  - **`class BaseBuild`:** `BaseBuild(name: str, models_dir: Path, models_res: str, layout_path: Path, blend_path: Path)`.
  - **`part(module: str, name: str, bm, slot: str, bevel: float = 0.0, solid: bool = True) -> bpy.types.Object`.**
    `solid=False` marks tubes, lamps, hoops, mirrors and antennas; anchors
    never rest on them.
  - **`proxy(module: str, bm) -> None`:** a closed volume that claims cubes,
    as the vehicle's proxies do.
  - **`port(module: str, id: str, cell: tuple, p: tuple, n: tuple, u: tuple) -> None`:**
    records the port and draws the vehicle's `mount_marker` at `p`. The
    marker's parts are `solid=False`, so checks measure the surface under
    them.
  - **`hanger(module: str, id: str, cell: tuple, p: tuple, n: tuple, u: tuple) -> None`:**
    a skin anchor for a skirt.
  - **`keep_clear_box(module: str, id: str, center: tuple, size: tuple) -> None`**
    and **`keep_clear_cylinder(module: str, id: str, center: tuple, axis: tuple, radius: float, half_length: float) -> None`.**
  - **`pivot(module: str, p: tuple, axis: tuple, min_deg: float, max_deg: float) -> None`.**
  - **`place(type_id: str, cell: tuple, facing: tuple, mount: tuple | None = None) -> None`:**
    a module in the design, as in `vehicle_layout.json`.
  - **`finish(build_order: list[str], body_types: list[str], core_cells: list[tuple], thresholds: dict, default_threshold: float = 0.45) -> dict`.**
    It does the following, in order:
    1. claims cubes (first type in `build_order` wins; core cells stay free);
    2. generates the skin anchors on `body_types`;
    3. cuts each type into one piece per cube named `cell_x_y_z` (cut faces
       get `cut`);
    4. exports `<models_dir>/<type>.glb`;
    5. writes the layout JSON and saves the `.blend`.

    It returns `{type: {"cubes": int, "pieces": int, "triangles": int, "dropped_triangles": int}}`.
- Produces, in `attachments.py`:
  - **`generate_face_anchors(...)`.** For each exterior face of a body type's
    cube (a face whose neighbour cell is no cube of the base), it casts a ray
    from the grid face's centre plus `n * 0.30` towards `−n`, for at most
    0.75 m.
    - It records a `face` anchor (`roof` when `n` is +Y) only when the first
      hit is a `solid` part of one of the body types, with a hit normal within
      30° of `n`.
    - The anchor's `offset` is `0.30 − hit distance`: positive means the
      surface stands outside the grid face.
  - **`generate_edge_anchors(...)`.** One `edge` anchor for each pair of face
    anchors on two perpendicular exterior faces of the same cube that share an
    edge, with `faces: [n1, n2]`. One `corner` anchor for each three face
    anchors on mutually perpendicular exterior faces of the same cube, with
    `faces: [n1, n2, n3]`.
- **Layout JSON**, written by `finish`. It keeps the keys of
  `art/vehicle/vehicle_layout.json` (`cell_size`, `types` with `model`,
  `cubes`, `origin`, and `design`). It adds a top-level `"name"`, and per
  type:
  - `"ports": [{"id", "cell", "p", "n", "u"}]`
  - `"anchors": [{"id", "kind": "face"|"roof"|"edge"|"corner"|"hanger", "cell", "faces": [[nx,ny,nz], ...], "offset", "p", "n", "u"}]`.
    For `edge` and `corner`, `n` is the normalised sum of the faces'
    normals.
  - `"keep_clear": [{"id", "shape": "box", "center", "size"} | {"id", "shape": "cylinder", "center", "axis", "radius", "half_length"}]`
  - `"pivot": {"p", "axis", "min_deg", "max_deg"}`, only on pivoting types.

  Every position is in the type's module space, in metres.
- **`verify_base.py`.** Run as
  `blender -b --factory-startup -P art/shared/verify_base.py -- <layout.json> <blend>`.
  It prints one `PASS …` or `FAIL …` line per check, then
  `verify <name>: PASS` with exit 0, or exit 1. The checks:
  - every glb has exactly one piece per cube;
  - no cube belongs to two types, and the core cells are free;
  - each type's dropped triangles are at most 1% of its triangles;
  - each port lies within 0.02 m of a solid part's surface, with `n` one of
    ±X, ±Y, ±Z and `u` perpendicular to it (unit vectors);
  - each anchor's offset, measured again, is within 0.01 m;
  - no port or anchor lies inside any keep-clear volume;
  - the whole base, drawn, has at most 120,000 triangles (the vehicle's
    budget in `evidence/m2-stage-2.md`).
- **`cel_preview.py`:**
  `render_views(blend: Path, out_dir: Path, prefix: str, overlay: bool = False) -> list[Path]`.
  - It renders `front`, `side`, `top` and `three_quarter` at 1600x900 in the
    cel-wasteland look, adapted from `art/studies/cel_study.py` (toon
    material, hard-edged wear, outlines, world).
  - With `overlay`, it also draws ports (orange), anchors (cyan) and
    keep-clear volumes (red wire) on a fifth view.

- [x] **Step 1: Write `art/shared/tests/test_base_pipeline.py`.** It builds a
  fixture with `BaseBuild` into a scratch folder outside the repository: a
  2 x 1 x 1 m body type `box` with one face's panel inset by 0.10 m, a
  `solid=False` tube in front of another face, and a second type `lump` that
  reaches into one of `box`'s cubes. It asserts:
  - `box` claims the expected cells, `lump` keeps its own, and the overlap
    goes to the first type in `build_order`;
  - the inset face's anchors have `offset == -0.10 ± 0.01`;
  - the face behind the tube has no anchor;
  - every convex edge of `box` between two anchored faces has an `edge`
    anchor with two faces, and a corner with three anchored faces has a
    `corner` anchor;
  - each type's report has `pieces == cubes`, and `dropped_triangles` counts
    `lump`'s piece inside `box`;
  - `verify_base`:
    - passes a port placed on the surface;
    - fails a port 0.10 m off the surface;
    - fails a port with normal (0.7, 0, 0.7);
    - fails a hanger inside a `keep_clear_cylinder`;
  - the layout JSON has every key listed in the Interfaces.
- [x] **Step 2:** run
  `"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup -P ../art/shared/tests/test_base_pipeline.py`
  from `game/`. Expected: it fails with a missing module.
- [x] **Step 3:** implement the four shared modules.
- [x] **Step 4:** run the test again. Expected: one `PASS` line per check,
  `base pipeline: PASS` and exit 0. Then deliberately break the code three
  ways and confirm the test fails each time:
  - the solid filter;
  - the offset sign;
  - the keep-clear check.
- [x] **Step 5:** write `evidence/m2-bases-1.md` (commands, raw output, the
  breaks) and commit: "Add the shared Scrap Arena base pipeline with ports,
  skin anchors and checks (M2 bases 1)".

**Result:** done on 2026-12-27, by agent checks only; the owner has not seen
a base. `art/shared/base_pipeline.py` builds a base with `BaseBuild`: parts,
proxies, ports drawn with the vehicle's mount marker, hangers, keep-clear boxes
and cylinders, a pivot and placements, a type placed more than once being
modelled once and copied. `finish` places the core in the design on the core
cells (the game's 2 x 2 x 2 core type), claims the cubes, generates face, edge
and corner skin anchors on the body types (`art/shared/attachments.py`: five
rays a face, one ray of its own for each edge and corner) and leaves out those
in keep-clear volumes, cuts and exports the pieces, counting dropped
triangles, and writes the layout and the .blend. `art/shared/verify_base.py`
measures the saved base again; besides the listed checks it checks the core's
placement, finds each face, roof and hanger anchor's seat on a solid surface
and casts the anchors' rays by rules of its own, apart from the ray code.
`art/shared/cel_preview.py` renders the four views and the overlay in the
cel-wasteland look. `modelling.py` gains the vehicle's lathe, sweep and arch
helpers for the wheeled bases. A cell that is no cube of a type is now cut a
hair smaller where it meets the type's cubes, so a surface on the grid is not
cut twice as the vehicle's cut would. The test also covers a turned copy, a
flipped offset, a lamp on a corner, tubes along an edge and across a face off
its centre, a keep-clear box over a face and the five renders, and fails on
each of the task's three breaks and the three of its review's fix round. The
game does not read the new layout keys yet.
Evidence: `projects/scrap-arena/evidence/m2-bases-1.md`.

### Task 2: R03, the dune buggy

**Output:** R03 from `docs/scrap-arena/chassis-candidates.md` ("Four-wheel
compact dune buggy with exposed roll cage"), modelled in detail by script.
- **Character:** light and fast, the opposite of the heavy vehicle. It has an
  exposed tube cage over an open cockpit, few panels, big tyres, and a rear
  engine with exhausts.
- **Size:**
  - about 3.6–4.2 m long and 2.0–2.4 m wide;
  - wheel radius 0.45–0.55 m.
- **Reference:**
  `art/studies/chassis-candidates/wheels-01.png`, which is the owner's file:
  read it, do not add it.

**Files:**
- Create:
  - `art/r03/build_r03.py`, `art/r03/r03.blend`, `art/r03/r03_layout.json`
  - `game/data/models/r03/*.glb` and their `.import` files

**Interfaces:**
- Consumes: Task 1's `BaseBuild`, `verify_base.py` and `cel_preview.py`.
- Produces:
  - **Module types:** `r03_chassis`, `r03_cage`, `r03_engine` and
    `r03_wheel`.
    - Only the front-left wheel is modelled. The other three are placements of
      `r03_wheel`, the right ones turned around, as with the vehicle.
    - The cage's tubes are `solid=False`.
  - **Core:** 2 x 2 x 2 cells inside the chassis, kept free.
  - **Ports:** at least one on top, able to carry a weapon; at least one at
    the front; at least one on each side; and at least one at the rear.
  - **Skin:**
    - anchors are generated on `r03_chassis` and `r03_engine`;
    - at least one `roof` anchor, from a solid panel on the cage top;
    - a `hanger` above each wheel, outside its keep-clear volume.
  - **Keep-clear:** one per wheel, covering its spin, ±0.15 m of suspension
    travel and, for the front wheels, ±34° of steering.

- [x] **Step 1:** write `build_r03.py` with a `--preview=<folder>` option
  that renders the uncut model and stops, as `build_vehicle.py` does.
- [x] **Step 2:** from `game/`, run the full build, then
  `"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup -P ../art/shared/verify_base.py -- ../art/r03/r03_layout.json ../art/r03/r03.blend`.
  Expected: `verify r03: PASS`, exit 0.
- [x] **Step 3:** from `game/`, run the import:
  `"$LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe" --headless --path . --editor --quit`.
  If another plan's agent is running Godot in the same project, wait for it
  to finish first: two imports at once can corrupt the import cache.
  Expected: exit 0, with no error or warning about `data/models/r03`. Each
  `.import` file uses the same settings as
  `data/models/vehicle/*.glb.import`.
- [x] **Step 4:** render `render_views(..., overlay=True)` into
  `workspace/2026-12-25_scrap-arena/captures/m2-bases-2-*.png`. Look at each
  render, and note in the evidence anything that floats, reads as a box, or
  clutters.
- [x] **Step 5:** write `evidence/m2-bases-2.md` and commit: "Model the
  Scrap Arena R03 dune buggy base with its attachments (M2 bases 2)".

**Result:** done. R03 is a narrow-nosed dune buggy, 4.17 m long and 2.28 m
wide on 0.50 m wheels: arched fenders, side pods, an open beige tube cage
with a roof plate and a raised mount box for the top port, and a flat-four
engine under a rack deck level with the cage top. `verify r03: PASS`; the
agent's own checks pass for port normals, port and hanger cells, links to the
core and the models folder; the Godot import is clean. The roof anchors come
from the engine's solid deck, not the cage, which is not a body type. The
keep-clear volumes are the wheels' spin and travel and the front wheels'
steering. In a pre-review correction the turret sweep over the top port was
removed, per `m2-occupancy-design.md`. No anchor came back, and the glbs did
not change. In fix round 1 the suspension was made to hold together under
the game's wheel motion. The wheel now carries a round carrier, with no
upright or steering arm. Every link ends in a ball joint on it, within
0.015 m of it at any steer and travel, and nothing enters the tyre (least
clearance 0.040 m). The owner has not seen R03.
Evidence: `projects/scrap-arena/evidence/m2-bases-2.md`.

**Rework, after the owner's review (Task 5):** the dune buggy was rejected and
R03 was rebuilt from the owner's chosen study C:
- a long low hood, big rear wheels (0.45 m front, 0.70 m rear radius) and a
  low raked helm with lancet slits;
- module types `r03_chassis`, `r03_helm`, `r03_engine`, `r03_wheel_front` and
  `r03_wheel_rear`.

Fix rounds put the arches right, moved the helm and core back one cell for a
longer hood, and added a face-interior occupancy check. A last round at the
owner's request made it a wasteland raider: low cycle wings, slim rear
guards, low side exhausts, a spiked ram and bull bar. Every check passes on
the final build (`180125a`), and the owner approved it on 2026-12-28.
Evidence: `m2-bases-2.md`, "Rework" to "Rework round 3", and
`m2-bases-5.md`.

### Task 3: R07, the six-wheeled flatbed truck

**Output:** R07 ("Six-wheel compact flatbed truck"), modelled in detail by
script.
- **Character:** a cab at the front and a long flat bed with a lot of deck
  for modules.
- **Size:**
  - about 6.0–7.0 m long and 2.4–2.8 m wide;
  - wheel radius 0.55–0.70 m;
  - three axles, of which only the front one steers.
- **Reference:** the same sheet as R03.

**Files:**
- Create:
  - `art/r07/build_r07.py`, `art/r07/r07.blend`, `art/r07/r07_layout.json`
  - `game/data/models/r07/*.glb` and their `.import` files

**Interfaces:**
- Consumes: Task 1, as Task 2 does.
- Produces:
  - **Module types:** `r07_chassis`, `r07_cab`, `r07_bed` and `r07_wheel`.
    One wheel is modelled and placed six times.
  - **Core:** 2 x 2 x 2 cells inside the chassis, kept free.
  - **Ports:**
    - the deck carries a grid of ports, never more than 1.0 m apart along
      either axis;
    - plus at least one at the front, one on the cab roof, one on each side
      and one at the rear.
  - **Skin:**
    - anchors are generated on `r07_chassis`, `r07_cab` and `r07_bed`;
    - `roof` anchors on the cab roof;
    - a `hanger` above each wheel, outside its keep-clear volume.
  - **Keep-clear:** one per wheel, as in Task 2, with steering on the front
    axle only.

- [x] **Step 1:** write `build_r07.py`, with `--preview` as in Task 2.
- [x] **Step 2:** run the build and `verify_base`. Expected:
  `verify r07: PASS`.
- [x] **Step 3:** run the Godot import, as in Task 2. Expected: clean.
- [x] **Step 4:** render `captures/m2-bases-3-*.png` with the overlay, and
  look at each render as in Task 2.
- [x] **Step 5:** write `evidence/m2-bases-3.md` and commit: "Model the
  Scrap Arena R07 six-wheeled flatbed base with its attachments (M2 bases 3)".

**Result:** done. R07 is a cab-over flatbed truck, 6.88 m long and 2.66 m
wide over its mirrors, on six 0.70 m wheels: a tan cab with a raked
windscreen, a hazard panel and fender flares over the steered front axle, a
ladder frame with bumpers, a grille and a tool box each side, and a striped
flat bed over a driven tandem. The deck carries a grid of ports 0.75 m by
1.0 m apart; the cab roof, the front, the rear and each tool box carry one.
`verify r07: PASS`; the agent's own checks pass for port normals, port and
hanger cells, links to the core, the models folder and contact between parts;
the Godot import is clean. With equal cube masses only the front axle is
ahead of the centre of mass, the middle axle over a metre behind it. Under
the game's wheel motion every link ends on the wheel's round carrier, within
0.015 m of it at any steer and travel, and nothing enters a tyre (least
clearance 0.031 m, at the tandem's rails). The R03 helpers R07 shares moved
unchanged to `art/shared/modelling.py`; R03's glbs are byte-identical and
`verify r03: PASS`. The owner has not seen R07.
Evidence: `projects/scrap-arena/evidence/m2-bases-3.md`.

### Task 4: M04, the reverse-knee biped

**Output:** M04 ("Reverse-knee biped with headless cockpit torso and no
arms"), modelled in detail by script. It is the robot base of part 2.
- **Shape:** a cockpit torso on two digitigrade legs with feet.
- **Size:**
  - top of the torso at about 4.0–5.0 m;
  - stance 1.6–2.4 m wide;
  - each foot at least 0.8 m long.
- **Reference:** `art/studies/chassis-candidates/mechs-01.png`, which is the
  owner's file.

**Files:**
- Create:
  - `art/m04/build_m04.py`, `art/m04/m04.blend`, `art/m04/m04_layout.json`
  - `game/data/models/m04/*.glb` and their `.import` files

**Interfaces:**
- Consumes: Task 1, as Task 2 does.
- Produces:
  - **Module types:**
    - `m04_torso`, which includes the pelvis;
    - `m04_thigh_l`, `m04_shin_l` and `m04_foot_l`;
    - `m04_thigh_r`, `m04_shin_r` and `m04_foot_r`.
    - The right types are the left ones **mirrored** across X, not turned
      around (Review Focus 4).
  - **Pivots:** each leg type has a `pivot` with axis ±X:
    - **hip** on the thigh, at least −35° to +35°;
    - **knee** on the shin, bending backwards, a range of at least 60°;
    - **ankle** on the foot, a range of at least 40°.

    The neutral pose stands with the soles at y = 0.
  - **Core:** 2 x 2 x 2 cells inside the torso, kept free.
  - **Ports:**
    - two shoulder ports, normals −X and +X, for arm add-ons;
    - at least one on the back and one on the chest;
    - at least one on top;
    - at least one on each side of the hips.
  - **Skin:** anchors are generated on `m04_torso` only.
  - **Keep-clear:** a box per leg that covers the thigh and shin swept through
    their pivot ranges. Nothing may be mounted into it.

- [x] **Step 1:** write `build_m04.py`, with `--preview` as in Task 2. Add
  these checks to its own run, printed as `PASS`/`FAIL` lines:
  - **Soles:** in the neutral pose they lie within 0.02 m of y = 0.
  - **Same bend:** at a positive knee angle, both knees move backwards (+Z),
    and both feet's toes point −Z (Review Focus 4).
  - **Clearance:** each joint is set to its minimum and then its maximum, one
    joint at a time with the others neutral, and the segment's pieces stay
    out of the torso's cubes.
- [x] **Step 2:** run the build and `verify_base`. Expected:
  `verify m04: PASS`, with the build's own checks passing.
- [x] **Step 3:** run the Godot import. Expected: clean.
- [x] **Step 4:** render `captures/m2-bases-4-*.png` with the overlay, plus
  one view with each leg at the ends of its range. Look at each render.
- [x] **Step 5:** write `evidence/m2-bases-4.md` and commit: "Model the
  Scrap Arena M04 reverse-knee biped base with its attachments (M2 bases 4)".

**Result:** done. M04 is a headless cockpit tub on two reverse-knee legs,
4.5 m to the top of its rim (4.6 m over the exhausts), on feet 1.48 m long
whose centres are 1.76 m apart. The tub has a visor, a chest plate, shoulder
blocks, red side panels and hip plates, and a back pack with two exhausts;
under it is the pelvis. Each leg is a thigh, a shin and a long two-toed foot,
joined by pinned hinges: the hip turns ±35°, the knee -15° to +45° bending
back, the ankle ±25°. The right leg's types are the left's mirrored. The
torso carries the chest, back and top ports, two shoulder ports and two hip
ports, and the skin anchors; one keep-clear box per leg holds the thigh's and
shin's sweep. `verify m04: PASS`. The build's own leg checks pass: soles at
y 0, the same bend on both legs, clearance from the torso's cubes, joints
seated with nothing passing through at every joint's ends, and the keep-clear
boxes. So do the agent's checks for ports, links to the core, the models
folder, contact between parts, the mirrored glbs (surfaces within 0.0002 m)
and all three joints' ends in combination. The Godot import is clean.
`art/shared/cel_preview.py` gained a pose and a choice of views for the range
renders; R03's and R07's outputs are unchanged. The owner has not seen M04.
Evidence: `projects/scrap-arena/evidence/m2-bases-4.md`.

### Task 4b: Occupancy volumes for the three bases

**Output:** every module type of R03, R07 and M04 carries an occupancy volume
in its layout: a few convex shapes that contain the type's whole model. These
are the "simple volumes" of `m2-occupancy-design.md` goal 1. From them, the
game will later refuse overlapping mounts and reduce joint arcs.

**Files:**
- Modify:
  - `art/shared/base_pipeline.py`
  - `art/shared/verify_base.py`
  - `art/shared/cel_preview.py`
  - `art/shared/tests/test_base_pipeline.py`
- Modify, only where a type's proxies do not contain its model:
  `art/r03/build_r03.py`, `art/r07/build_r07.py`, `art/m04/build_m04.py`.
- Re-export: the three bases' layouts, blends and glbs. Only the layouts
  should change; if a glb changes, the evidence says why.

**Interfaces:**
- Consumes: Task 1's `BaseBuild`, `proxy()`, `finish()` and `verify_base`;
  the build scripts of Tasks 2–4.
- Produces:
  - **`BaseBuild.occupancy(module: str, bm) -> None`:** an authored convex
    shape for the type's occupancy.
    - When a type has any authored shapes, they are its occupancy, and its
      proxies still claim its cubes.
    - When it has none, each of its proxies becomes one shape.
  - **Layout key, per type:** `"occupancy": [{"id": str, "points": [[x, y, z], ...]}]`.
    - Each entry is the convex hull of one shape, in the type's module space,
      in metres, with at most 64 points.
    - A copy placement reads its type's shapes through the placement's
      facing, as ports do.
  - **`verify_base` checks, two new ones:**
    - **`occupancy present`:** every type has at least one shape.
    - **`occupancy contains`:** every vertex of every part of the type, solid
      or not, lies inside at least one of its hulls within
      `OCCUPANCY_TOLERANCE = 0.02` m. A failure names the type, the farthest
      vertex outside and its distance.
  - **`render_views(..., overlay=True)`:** also draws the occupancy hulls, as
    green wireframes, in the overlay view.
  - **What is not checked:** overlaps between a base's own types. Base parts
    touch by design (`m2-occupancy-design.md` goal 5).

- [x] **Step 1: Extend `art/shared/tests/test_base_pipeline.py`.**
  - **Fixture:** the fixture's `box` keeps its proxies as occupancy; the
    fixture's `lump` gets an authored `occupancy` box.
  - **Assert:**
    - The layout has `occupancy` for every type: `box` has one shape per
      proxy, and `lump` has its authored shape only.
    - Every hull has at most 64 points, and its points lie in module space: a
      copy placement's hull, once placed, matches the drawn copy.
    - `verify_base` passes `occupancy contains` on the clean fixture.
    - It fails a variant where a part reaches 0.10 m outside every hull,
      naming that type and a distance of 0.10 ± 0.01.
    - It fails a variant whose type has no shape (`occupancy present`).
    - It fails `occupancy contains` when a `solid=False` tube lies outside the
      hulls. Tubes occupy space, even though nothing rests on them.
    - The overlay render still writes its five PNGs.
- [x] **Step 2:** run the test from `game/`. Expected: the new checks fail
  and the old ones pass.
- [x] **Step 3:** implement the method, the layout key, the two checks and the
  overlay wireframes.
- [x] **Step 4:** run the test. Expected: `base pipeline: PASS`, exit 0. Then
  break the containment check, and separately the copy-placement transform,
  and confirm the test fails each time.
- [x] **Step 5:** re-run each base's build and `verify_base`.
  - Wherever `occupancy contains` fails, author `occupancy` shapes in that
    base's script until it passes. Do not grow proxies, which would change
    the cubes.
  - Expected: `verify r03: PASS`, `verify r07: PASS` and `verify m04: PASS`.
  - Record each type's shape count, and which types needed authored shapes
    and why.
- [x] **Step 6:** re-render each base's overlay view into
  `captures/m2-bases-4b-<base>-overlay.png`. Look at each one: the green hulls
  must wrap the model closely, without large empty volumes. Name any hull
  much bigger than its part, since an oversized hull shrinks arcs for
  nothing.
- [x] **Step 7:** run the Godot import. Expected: clean.
- [x] **Step 8:** write `evidence/m2-bases-4b.md` and commit: "Give the
  Scrap Arena R03, R07 and M04 module types occupancy volumes (M2 bases 4b)".

**Result:** done. Every module type of R03, R07 and M04 carries occupancy
in its layout: convex shapes of at most 64 corners in its module space,
which a copy reads through its facing. Every type had parts outside its
cubes, so every type has authored shapes; the evidence lists them and why
each was needed. `verify_base` gained `occupancy present`,
`occupancy contains` (within 0.02 m) and `anchor seats on own type`, and
`verify r03`, `verify r07` and `verify m04` pass. The pipeline test passes,
and fails when the containment check or a copy's facing is broken. R07's
four rear face anchors of the cab, which seated on the bed's headboard, are
no longer generated. R03's hub has a flange over the dish's hole on a barrel
to the brake disc, so the wheel is one connected piece; contact and the
linkage motion check pass. M04's shoulder blocks and hip plates are trimmed
with the look kept, and its leg checks and contact pass. Only
`r03_wheel.glb` and `m04_torso.glb` changed, for those two fixes. The
overlays draw the hulls as green wireframes; the hulls bigger than their
parts are named in the evidence. The Godot import is clean. The owner has
not seen the overlays.
Evidence: `projects/scrap-arena/evidence/m2-bases-4b.md`.

### Task 5: The owner's review of the three bases

**Output:** the owner's verdict on R03, R07 and M04, recorded.

**Files:**
- Create:
  - `workspace/2026-12-25_scrap-arena/captures/m2-bases-5-lineup.png`;
  - `evidence/m2-bases-5.md`.

- [x] **Step 1:** render a lineup at the same scale and in the cel look, from
  the front three-quarter and from the side. It shows the vehicle and the
  tank (from their `.blend` files or their glbs) next to R03, R07 and M04.
  The owner also sees each base's overlay from Task 4b, with the occupancy
  hulls.
- [x] **Step 2:** the controller shows the owner the lineup and each base's
  renders, in Italian, and asks for approval or changes. Requested changes go
  back to Tasks 2–4 as fix rounds.
- [x] **Step 3:** record the owner's words and decisions in
  `evidence/m2-bases-5.md`, fill the Result lines, and commit: "Record the
  owner's review of the Scrap Arena R03, R07 and M04 bases (M2 bases 5)".

**Result:** done on 2026-12-28. R07 and M04 were approved as built
("Va bene così"). R03 was rebuilt from the owner's chosen study C, its hood
lengthened, and reworked as a wasteland raider at the owner's request; that
build was approved ("Approvato"). The words, steps and limits are in
`evidence/m2-bases-5.md`.

## Final whole-branch review

Done on 2026-12-28, over `fd05782..6aa4e5a`. Verdict: "With fixes". It found
no defect in the delivered models or layouts. Its findings are about the
checks: a crash in a Blender script exits 0; occupancy is checked at vertices
only; some checks live in agent scripts outside `art/shared`; and the layout
contract and the carries for later plans are not written down. The fix round
was handed to staff on 2026-12-28, not run. The findings, the carries and
the rulings are in `docs/scrap-arena/m2-bases-handoff.md`.
