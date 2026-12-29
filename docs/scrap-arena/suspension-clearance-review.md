# C46 suspension clearance

Revision 2 clears the checked geometry through the full −15° to +15° trailing-arm travel and every wheel orientation. The original C46 blockout had three interfering mesh pairs around the arm pivot. The revised bracket supports the pivot on both sides and leaves a 140 mm opening for the 120 mm arm. The backing plate moves away from the pin and arm, with its forward face at Z = −0.402 m in the existing design frame.

| Check | Original blockout | Revision 2 |
| --- | --- | --- |
| Cross-body pairs with proven separation | 772 of 775 | 804 of 804 |
| Pairs with surface intersections | 3 | 0 |
| Pairs without a disposition | 0 | 0 |
| Arm clearance to each side bearing | Intersecting surfaces | At least 9.99 mm |
| Pivot pin clearance to the backing plate | Intersecting surfaces | At least 11.91 mm |
| Spring clearance to arm, outside its anchor | At least 13.93 mm | At least 13.93 mm |

The original pin intersected the backing plate. The arm intersected both the backing plate and the bearing housing. Each pair showed a surface intersection at all 121 sampled angles, including neutral. The new plate still overlaps each side bearing within the same fixed group. The pivot axis, two spring anchors, wheel center and module interfaces keep their original positions. Revision 2 preserves 284.7 mm of vertical wheel-center travel. The spring anchor distance runs from 319.6 mm at −15° to 532.3 mm at +15°, with 427.2 mm at neutral. These distances describe the animated geometry.

The calculated radial gaps at the named shaft interfaces are at least 5.77 mm for the pivot pin and 9.68 mm for the wheel spindle. The two spring end attachments are intentional connections excluded from the clearance check. All other pairs on different motion groups were checked. The groups are the fixed fixture, the arm and carrier, the rotating wheel, and the deforming spring. The fixed fixture represents the local mount and a stand. An installed vehicle will need a separate check against its hull, neighboring parts and ground.

## How the clearance was bounded

The verifier extracts the vertices from the saved neutral Blender source and evaluates cross-body separation along X and 16 directions in the YZ plane. It checks projections at 0.25° increments. For each half-step it widens the projected bounds by the maximum possible vertex motion derived from that part's rotation radius or spring morph. Positive separation after this widening covers the intervals between samples. A circular envelope covers all wheel spin angles. For pairs near the spindle, disjoint radial bands prove separation where the circular envelope fills the empty hub region. The verifier uses 2 µm of numerical padding and checks the named shaft gaps against the faceted bores.

For the original geometry, Blender BVH surface checks identify the three intersecting pairs where the projection test cannot separate them. Revision 2 has no pairs that require a sampled surface check. The separate kinematic verification checks anchors across 121 frames and compares three poses after GLB reimport. Its maximum world-space vertex error is 7.45 × 10⁻⁹ m against a 10⁻⁵ m tolerance.

The result applies to the experimental blockout. Spring and damper forces, structural load capacity, tolerance under wear, retention, ground contact and gameplay integration are open. A00 and the modeled dimensions remain proposals.

The revised bench loaded at 1440, 768 and 390 CSS pixels. Its arm endpoints reproduce 284.7 mm of vertical wheel-center travel. Changing the wheel spin to 270° leaves the carrier rotation unchanged. [Revision 2 bench capture](../../workspace/2026-12-25_scrap-arena/media/module-review/blockout-c46-r2.png).

## Editable source and receipts

- [Original C46 Blender source](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/models/C46.blend) and [original clearance results](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/evidence/C46-clearance-r1.json).
- [Revision 2 Blender source](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/models/r2/C46.blend), [R2 clearance results](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/evidence/C46-clearance-r2.json) and [R2 kinematic checks](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/models/r2/verification.json).
- [Geometry builder](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/build_suspension.py), [clearance verifier](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/check_clearance.py) and [kinematic verifier](../../projects/scrap-arena/art/studies/module-catalog/suspension-blockout/verify_suspension.py). Run the three in order with Blender `--background --factory-startup --python-exit-code 1 --python <script> -- r2`. The clearance verifier also accepts `-- r1` to reproduce the original diagnosis.
- In Mr. Mak, open **Scrap Arena → Suspension bench** for the revised assembly, separate arm and wheel controls, and source downloads.
