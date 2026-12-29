# V01–V06 visual design review

Reviewed on 2026-12-27 using `image-reference-workflow`. Scope: the six Normal-tier vehicle concepts, their chassis silhouettes, equipment identity, visual assembly and presentation. The owner requested a critique and improvements. Mechanical calculations remain deferred.

## Verdict

The original board establishes a coherent family of worn industrial vehicles, but its polished rendering conceals several design ambiguities. V02 communicates its recovery role most clearly. V05 has the strongest character through its asymmetric reclaimed equipment, but its original shovel does not match the catalog. V03 and V04 need stronger differences in equipment silhouette. V06 needs the actual portal-shaped gantry and more room in its panel.

Revision 3 is the agent's recommended comparison board. It retains all six loadout IDs and materially improves equipment recognition, especially V04–V06. It is a proposal awaiting the owner's aesthetic acceptance.

[Original board](../../projects/scrap-arena/art/studies/vehicle-loadouts/v01-v06-normal.png) · [Recommended revision 3](../../projects/scrap-arena/art/studies/vehicle-loadouts/v01-v06-normal-r3.png) · [Intermediate revision 2](../../projects/scrap-arena/art/studies/vehicle-loadouts/v01-v06-normal-r2.png)

## Review criteria

- **Silhouette and hierarchy:** can the chassis and its main attachment be read before small surface details?
- **Role:** does the equipment distinguish scout, salvage, disc, siege, breaching and observation roles?
- **Visible modularity:** are the chassis, support joint and payload visually separate?
- **Catalog fidelity:** do the intended parts retain their defining shapes, with corrected references taking precedence?
- **Finish and presentation:** do materials, palette, lighting and framing help comparison?

These are qualitative art-direction judgments, not measured performance scores. Thumbnail readability was considered visually on the board; actual gameplay-camera readability has not been tested.

## Vehicle-by-vehicle findings

| Vehicle | Original judgment and evidence | Revision 3 result | Remaining limitation |
|---|---|---|---|
| V01 — R03 Scout | Recognizable open buggy, but the tall elbow and prominent weapon make the light scout feel top-heavy. | Lower weapon mount and more compact upper silhouette retain the open cabin, four wheels and side skirts. | The six-barrel silhouette still resembles the rocket-pod family. This similarity is also present in the W01 catalog reference; the render alone does not distinguish firing behavior. |
| V02 — R07 Salvager | Most resolved role: cab, crane, magnet and scrap bin read immediately. The magnet sits visually close to the bin and the crane joints compete. | Stepped boom, clearer pedestal and a visible gap around the hanging magnet improve separation. The recovery-truck identity is preserved. | Boom travel, hidden attachments and service paths remain inferred from a single view. |
| V03 — T01 Disc Runner | The exposed disc is distinctive, but the upper rail assembly makes a compact chassis read as a bulky turret platform. | The disc launcher sits on a simpler central carriage with exposed transverse rails; the tray is unobstructed. | The distinct J03 bracket is still partly hidden, and the launcher remains fairly tall. Its low-profile brief is only partly achieved. |
| V04 — T05 Recoil Battery | The long cannon communicates siege, but its generic barrel departs from W09 and the support reads as one fused assembly. | Short, broad W09-like muzzle and side casing are more faithful. The long hull, guide rails and separate rear coil provide a clear horizontal siege silhouette. | The exact bracket and spring attachment geometry is not established by this illustration. |
| V05 — M06 Breacher | Strong asymmetric character and readable door shield. The toothed blade looks like a digging bucket rather than the W32 snow-shovel axe. | Broad concave ribbed shovel with a continuous cutting strip restores W32 identity. Window grid, handle and reinforcement make the car-door shield closer to W37. Both feet and the blade remain separated. | Forearm couplings and the paired shield hinge are only partially visible. The view is insufficient for a modeling-ready attachment specification. |
| V06 — M10 Watcher | Low insect chassis and elevated sensor communicate observation, but the support is a mast rather than corrected U10, and the outer legs crowd the panel edge. | Two deck-mounted uprights and a horizontal crossbar restore the open portal. The gimbal camera and rear launcher have separate silhouettes. Revision 3 pulls back the vehicle so all six feet fit inside the panel. | J29's inner and outer members remain simplified. The high sensor assembly is a visual proposal whose articulation has not been checked. |

## Shared design assessment

Keep the restrained sand, blue-grey and orange palette, recognizable steel/rubber surfaces, distinct locomotion families and the reclaimed-object idea. Avoid adding small details simply to make the vehicles look more finished. The many bright square socket rims already compete with the main equipment; future close-ups should give occupied mounts more visual clarity while allowing broad armor areas to remain quiet.

The rendering language remains the realistic catalog-study style requested for this design thread. It is not a validation of the separate game's cel-shaded presentation. The original component sheets and intended component chains are preserved; the revision does not approve A00 or introduce a new interface standard.

## Revision history and provenance

- **R1:** original six-panel exploration, retained unchanged.
- **R2:** one built-in ImageGen edit using the original board, weapons W01–W15, weapons W31–W45, corrected Normal-tier mounting sheet and original joints J16–J30 sheet. Corrected joint drawings take precedence. R2 is retained as an intermediate take because V06 still crowds the right edge.
- **R3:** one focused built-in ImageGen edit of R2 to reduce V06's size within its panel. The other five panels remain visually consistent; this is not a pixel-identity claim.
- [Exact R2 prompt and ordered references](../../projects/scrap-arena/art/studies/vehicle-loadouts/v01-v06-r2-prompt.md).
- [Exact R3 prompt and reference](../../projects/scrap-arena/art/studies/vehicle-loadouts/v01-v06-r3-prompt.md).
- [Intended component chains](../../projects/scrap-arena/art/studies/vehicle-loadouts/v01-v06.json).

## Visual checks

Inspected the original chassis sheets, relevant weapon/joint sheets, corrected mounting sheet, and generated R2/R3 at their delivered resolution. Confirmed all six IDs and names, two wheeled vehicles, two tracked vehicles and two walkers. R3 retains the intended families, restored shovel and portal silhouettes, and complete V06 framing. No catalog artwork was overwritten.

The Workspace card uses the Research layout to give the review table room. All three 1536 × 1024 boards loaded at 1440, 768 and 390 CSS pixels with the sidebar collapsed, without page-level horizontal overflow. The R3 preview opened and closed at all three widths and the download completed at 390 pixels. The card passed schema validation, and each Workspace image matched its project copy. [Mobile preview capture](../../projects/scrap-arena/art/studies/vehicle-loadouts/evidence/preview-390-dark.png).

Native gameplay, physical performance, collision sweeps and exact hidden component geometry are outside this review. Aesthetic acceptance remains with the owner.

## Recommended next design pass

Keep V02 as the role-clarity benchmark and V05 as the strongest character concept. For a subsequent individual render, use V05 to expose the forearm and shield mounts, or V06 to resolve the nested gimbal in front and rear views. V03 would benefit most from a further reduction in its upper stack. These are recommendations, not new approvals or pending generation jobs.
