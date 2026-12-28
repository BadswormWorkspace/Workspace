# C01 Scout mount and C49 Salvager boom

The [utility payload kit](payload-test-kit.md) adds two interchangeable C01 heads and an animated C49 pickup and deposit test.

Two editable Blender studies for the V01 Scout and V02 Salvager. Each scene has named rigid groups, visible connections and a 151-frame motion demonstration. The neutral GLBs carry the assembled geometry and hierarchy. In Blender, scrub the timeline in **Layout** to inspect the articulated poses. The holder named `C01_Controls` or `C49_Controls` contains the driver inputs.

| Assembly | Proposed motion | Sampled result |
| --- | --- | --- |
| C01 · Scout mount | J08 yaw from −135° to +135°, J16 elevation from −10° to +60° | 12 combined poses, zero intersecting surface pairs among 1,292 checked cross-body mesh pairs |
| C49 · Salvager boom | J09 yaw from −110° to +110°, J16 elevation from 0° to +55°, J21 extension from 0 to 420 mm | 27 combined poses, zero intersecting surface pairs among 2,249 checked cross-body mesh pairs |

## C01 · Scout mount

The J08 platter carries both J16 side supports. The elbow pivots around its horizontal pin and carries the stylized W01 shell through its front-facing square mount. The pod geometry is a sealed visual prop for the game. The rear seat, elevation axis and separate yaw platter are visible in the Blender model.

[Editable Blender scene](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/models/C01.blend) · [Neutral GLB](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/models/C01.glb) · [Neutral view](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/evidence/C01-neutral.png) · [Raised view](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/evidence/C01-raised.png)

## C49 · Salvager boom

The rotary pedestal carries an elevation joint and a square sleeve. The inner stage extends out of the sleeve and retains at least **145 mm** of axial overlap at full extension. Its modeled lateral gap is **15 mm per side**. At the tip, two fork cheeks support the magnet pivot. The underside stays level through prescribed counter-rotation in Blender. The working face, pole and sleeve can be selected separately.

The first sampled check found intersections near the fork and between the magnet and sleeve when the boom was raised. The revised fork separates its side blocks from the pendulum's path and gives the magnet a longer hanger. The repeat check found no intersecting surface pairs at the sampled poses. Frame 1 shows the retracted stage. Frame 61 shows full extension at 35° elevation.

[Editable Blender scene](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/models/C49.blend) · [Neutral GLB](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/models/C49.glb) · [Retracted view](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/evidence/C49-retracted.png) · [Extended view](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/evidence/C49-extended.png)

## Verification and scope

The checker evaluated all 151 timeline frames per scene for joint motion and occupied-port alignment. It compared each exported GLB with the saved Blender source at neutral and verified that the driven bodies remain in their intended hierarchy. The sampled surface checks use evaluated Blender meshes. The named coaxial fits use separate radial gap checks. Loads, cable routing, retention, continuous collision clearance and fit on the actual R03 and R07 chassis remain open. The C49 pendant motion is a geometry demonstration with no suspended-load dynamics. The coupling geometry follows the current A00 proposal.

[Builder and render script](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/build_assemblies.py) · [Verification script](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/verify_assemblies.py) · [C01 check results](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/models/C01-verification.json) · [C49 check results](../../projects/scrap-arena/art/studies/module-catalog/vehicle-assembly-blockouts/models/C49-verification.json)

The two studies are also in **Scrap Arena → Module review** in Mr. Mak.
