# C46 suspension blockout

The [revision 2 clearance review](suspension-clearance-review.md) records three original pivot interferences and the revised bracket that resolves them. The Suspension bench now displays revision 2. The notes below record the original kinematic study.

Experimental design study, 2026-12-27. The fixed bracket now provides a continuous
structural path from the trailing-arm pivot to the upper spring anchor. The wheel
carrier follows the arm; the tire and rim rotate independently on the carrier.

The editable source, neutral GLB, numeric port manifest and verification receipt
are in `projects/scrap-arena/art/studies/module-catalog/suspension-blockout/`.
The registered **Suspension bench** tab offers separate arm and wheel controls,
orbit views, named-part selection, port normals and source downloads.

## Proposed geometry and motion

- Right-handed frame: +X right, +Y up, -Z forward, meters; display grid 0.5 m.
- Arm pivot: (0, 0.50, -0.35), with rotation about X limited to -15 to +15 degrees.
- Wheel center in arm coordinates: (0.45, 0, 0.55). Wheel spin is about its own X axis.
- Upper spring anchor: (0, 1.00, -0.10), owned by the fixed bracket.
- Lower anchor in arm coordinates: (0, 0.10, 0.40).
- Two A00 connections use the previous blockout's 104 mm bore, 100 mm insert,
  70 mm engagement per end and 40 mm shoulder gap. Retention remains unmodeled.

Positive arm angle lowers the wheel. The lower spring anchor follows the actual
arm rotation. Two shape keys encode sine and cosine displacement; the cosine
weight is scaled by 100 to avoid small-value driver precision loss near neutral.
The viewer applies `SinTravel = sin(angle)` and `CosTravel = 100*(1-cos(angle))`.
Blender reimports must permit negative SinTravel weights and CosTravel up to 4.

The source timeline spans frames 1–121 at 30 fps. It is a four-second prescribed
motion demonstration. The GLB contains neutral geometry and morph targets;
the browser controls its named rigid bodies directly. No dynamics are simulated.

## Verification scope

`verify_suspension.py` reopens the saved Blender source and checks all 121 frames:
arm limits, mating-face gaps, the fixed upper anchor and the rotating lower anchor.
It copies the GLB to a temporary directory, reimports into an empty scene and
compares world-space vertices in neutral and both extreme poses, with independent
wheel rotations. It also checks that spinning the wheel leaves the carrier's
local transform unchanged. The acceptance tolerance is 0.00001 m; results are
recorded in `verification.json`.

This does not validate continuous collision clearance, bearing loads, spring
forces, damping, tire deformation, contact with terrain, retention or destruction.
The fixture dimensions and A00 remain proposals for owner review. Existing
concept sheets and game implementation remain unchanged.

## Rebuild

Run the local Blender executable with `--background --factory-startup --python`
and `build_suspension.py`, then `verify_suspension.py`. For revision 2, pass
`-- r2` to both scripts and run `check_clearance.py -- r2` with Blender. From the
repository root, run `node projects/scrap-arena/art/studies/module-catalog/suspension-blockout/publish.mjs`
to bundle the revised bench. Publishing checks both R2 receipts.

C01 and C50 remain at the parametric-contract stage. Coordinate with the
**New game idea** chat before integrating any of these studies into game code.

## Recorded outcome

Source and copied-GLB checks passed: 121 source frames, three reimported poses, maximum world-vertex error 7.45e-9 m against a 1e-5 m tolerance. Browser controls and reset passed; the carrier stayed unrotated locally when wheel spin changed. The page was checked at 1440, 768 and 390 px after correcting a narrow-layout overflow. Front and rear screenshots were inspected. No physical or collision validation is claimed.
