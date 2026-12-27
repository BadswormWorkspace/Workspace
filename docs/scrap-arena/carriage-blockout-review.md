# C04 and C09 carriage blockouts

2026-12-27. Two editable mechanical studies are available in **Scrap Arena →
Carriage bench**. C04 translates sideways; C09 recoils longitudinally and has
an external spring with a fixed rear anchor. These are experimental geometric
blockouts, not approved equipment assets or a force simulation.

## Deliverables

- [Interactive bench](../../workspace/2026-12-25_scrap-arena/carriage-bench/index.html)
  with orbit, front/rear/side/top views, position control, playback, port normals,
  a conservative swept-volume display and clickable part ownership.
- [C04 Blender source](../../projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/models/C04.blend)
  and [C09 Blender source](../../projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/models/C09.blend).
- [C04 neutral GLB](../../projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/models/C04.glb)
  and [C09 neutral GLB](../../projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/models/C09.glb).
- Numeric ports, owners, motion axes and checks:
  [C04 manifest](../../projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/models/C04.json),
  [C09 manifest](../../projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/models/C09.json).
- [Source/reimport verification](../../projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/verification.json).

The original C01–C50 concept sheets remain unchanged. The new blockouts have
their own sources, manifests and review images. No game implementation was edited.

## Proposed dimensions

The working frame is +X right, +Y up, -Z forward, in meters. The display grid
pitch remains 0.5 m. These values make the isolated fixtures inspectable; they
are neither measurements from the illustrations nor manufacturing specifications.

| Item | C04 | C09 |
| --- | --- | --- |
| Joint | J22 transverse carriage | J23 longitudinal recoil carriage |
| Axis / limits | X, -0.25 to +0.25 m | Z, 0 to +0.15 m |
| Rail radius / bearing bore radius | 0.035 / 0.041 m | 0.035 / 0.041 m |
| Minimum rail-end margin beyond bearing | 0.19 m | 0.19 m |
| External spring | None | 0.27 m at rest; 0.12 m compressed |
| Spring anchors at neutral | — | Moving: (0,0.32,0.22); fixed: (0,0.32,0.49) |
| Named mesh objects | 51 | 55 |

Both assemblies use a nominal 104 mm square socket and a 100 mm male insert,
with 70 mm insertion per end and a 40 mm central shoulder gap. Socket depth is
80 mm. A00 retention hardware, tolerances and assembly access are still open.
The shape is a fit proposal, not owner approval of A00.

## Ownership and motion

Each fixture has three occupied A00 pairs: chassis-to-fixed-guide,
carriage-to-J03, and J03-to-payload. The carriage, bracket, couplings above it
and weapon frame translate together. The guide and its end supports remain
fixed to the fixture. The input/output sockets are real hollow rings with
explicit owner-local frames; their positions are recorded in the manifests.

C09's spring spans the fixed guide and moving carriage. Its moving end travels
from Z=0.22 to Z=0.37 m while its fixed end stays at Z=0.49 m. A shape key changes
the coil geometry. This is prescribed motion, not simulated compression under
load. The blockout does not add a damper or assume the spring inside the concept
weapon serves as J23's external return mechanism.

The Blender sources have a four-second timeline, frames 1–121 at 30 fps. Object
and shape-key animation show the travel extremes and return. The GLBs deliberately
contain neutral geometry, body hierarchy and C09's compression morph, without
animation clips. The browser drives that exported hierarchy directly. No skin,
runtime skeleton or engine integration is claimed.

## Geometric evidence

Each rigid moving mesh is enclosed by an axis-aligned box and swept over the
entire permitted translation. Comparison with fixed-part boxes is conservative:
it can reject empty space inside those boxes, but separated boxes establish
separation for their enclosed geometry in these translation-only fixtures.

| Check | C04 | C09 |
| --- | --- | --- |
| Rigid swept-box pairs | 618 | 702 |
| Required separating margin | 10 mm | 10 mm |
| Minimum separating margin found | 25 mm | 25 mm |
| Conflicts under that check | 0 | 0 |
| Coaxial bearing/rail pairs checked separately | 2 | 2 |
| Bearing radial gap | 6 mm | 6 mm |

Only each bearing and its matching coaxial rail are excluded from the solid-box
comparison. Their bore clearance and full-length engagement at both limits are
checked analytically. The deforming spring is excluded from that rigid sweep.
Its six turns and 16 mm nominal wire diameter give a 96 mm simple axial packing
estimate against a 120 mm minimum length. That estimate does not validate
spring ends, stress, fatigue, buckling or dynamic coil contact.

The two saved Blender files were reopened and evaluated at all 121 frames.
Every coupled face pair retained its 40 mm gap and opposed normals; all payload
ports followed carriage displacement, and each fixed input stayed stationary.
Both motion limits were reached without crossing them at those evaluated frames.
This verifies the saved timeline by evaluation, not manual native-editor Play.

GLBs copied to a fresh temporary directory were reimported into empty Blender
scenes. Neutral and extreme poses were compared bidirectionally by nearest
world-space vertex, accommodating glTF seam duplication. C04 used three poses;
C09 used two, including its compression morph. Maximum position error was
0 m in this run, within the 0.00001 m acceptance tolerance. This checks exported
geometry and the prescribed controls; it does not establish physical behavior.

Five browser viewpoints per assembly are saved under the source folder's
`evidence/`. The inspected rear and side views show J03's continuous support
path and C09's spring attachment. The top view distinguishes the transverse
C04 rails from the longitudinal C09 rails.

## Reproduce

Source folder:
`projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/`.

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/build_blockouts.py
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/verify_blockouts.py
node projects/scrap-arena/art/studies/module-catalog/carriage-blockouts/publish_viewer.mjs
```

Used the installed Blender 5.3.1, Three.js 0.185.1 and Vite 8.3.8. The publisher
bundles the local viewer and copies model sources to the existing Workspace
entity. It does not update the game or make network generation requests.

## Presentation verification

The registered bench was opened inside the Workspace report viewer at 1440,
768 and 390 px in light and dark themes. No page overflow was observed, with
the Workspace navigation collapsed. Both carriage limits, the midpoint,
play/pause, reset, port normals, swept-volume display and named part selection
were exercised. C09's compression morph read 0, 0.5 and 1 at 0, 0.075 and
0.15 m respectively. A real `C09.blend` download completed successfully.

The reference image preview opened at full size and closed correctly. All ten
Module review images loaded, including the two new blockout previews, and the
updated gallery was checked at the same three widths. The card validates with
the shared schema. All 24 local links checked across this review, the assembly
contract source and its published copy resolve. No console errors or warnings
were observed during the final browser checks.

## Remaining work

Owner evaluation of A00 and these dimensions; retention and insertion access;
service cables; internal weapon motion and discharge envelopes; strength,
mass, inertia, drive response and spring/damper tuning; physical detachment;
native-editor usability review and actual engine verification. The surrounding
chassis and other nearby modules are not included in the clearance result.

C01, C46 and C50 remain at the [parametric contract](representative-assembly-contracts.md)
stage. C46 is the next useful modeling case because it adds a rotating trailing
arm, a fixed spring-support path and a wheel carrier that must not spin with
the tire. Coordinate with **New game idea** before changing game code.
