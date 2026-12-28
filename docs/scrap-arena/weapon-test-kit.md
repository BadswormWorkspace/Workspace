# Six weapons for the module test bench

The requested set covers missiles, mortar, bullets, laser and flying discs. The sixth choice is a shovel axe, which adds a melee module with a different silhouette and a longer reach from the mount. The six props share the rear keyed input used by the utility kit.

[Editable Blender library](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/Weapon_Test_Kit.blend) · [Six-model board](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/weapon-kit.png) · [Port manifest](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/weapon-kit-manifest.json)

| Module | Visual design review | Model and detail |
| --- | --- | --- |
| W17 Missile pod | Large 3×3 face and orange side covers. The bigger square package distinguishes it from the narrow W01. | [GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/W17.glb) · [Preview](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/W17.png) |
| W05 Cluster mortar | Four upward-facing cells on a raised body give it a distinct vertical silhouette. | [GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/W05.glb) · [Preview](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/W05.png) |
| W01 Rivet repeater | Compact receiver, small face details in one shroud and an offset side cover. It fills the conventional projectile role. | [GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/W01.glb) · [Preview](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/W01.png) |
| W25 Cutting laser | A single amber rectangular optic and two side accents make the beam emitter readable in its neutral pose. | [GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/W25.glb) · [Preview](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/W25.png) |
| W04 Disc launcher | Low tray with an orange-ringed disc and a partly exposed stack. The open leading edge makes the disc the first detail to read. | [GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/W04.glb) · [Preview](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/W04.png) |
| W32 Shovel axe | Concave ribbed snow shovel, visible handle and one continuous bolted edge. It retains the broad silhouette from the revised Breacher render. | [GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/W32.glb) · [Preview](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/W32.png) |

## Attachment tests

- The Blender library keeps each module in its own named collection. The separate **Test stands** collection shows all six installed on identical seats. Each GLB exports its module at its local origin with the rear input at the origin.
- All six props fit the proposed keyed connector on the test stand. The static fit check found zero unexpected surface contacts. Each GLB reimport retained the module's origin, port and mesh count.
- [W01 on the C01 elevation rig](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/C01-W01-test.blend) passed 12 combined yaw and elevation poses. [W04 on the C04 carriage](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/C04-W04-test.blend) passed all 121 sampled timeline frames. Open **Layout** and play or scrub the timeline to see each mount move with its new payload.

The verification covers the modeled connector, fixture and sampled rig motion. Game attacks, hit volumes and balance remain open. The A00 coupling dimensions remain a proposal.

[Verification receipt](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/weapon-kit-verification.json) · [Blender builder](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/build_weapons.py) · [Verification script](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/verify_weapons.py)

## Installed vehicle trials

The editable Blender file opens on V01 Scout with W01. Use the scene selector for the other five loadouts. Scrub the marked timeline to inspect the demonstrated range. Numpad 0 switches between the review camera and the orbit view.

[Six Blender scenes](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/Vehicle_Weapon_Trials.blend) · [Vehicle verification](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/models/vehicle-trial-verification.json) · [Build script](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/build_vehicle_trials.py)

| Loadout | What the trial showed | Previews |
| --- | --- | --- |
| W01 on V01 Scout, C01 | The editable R03 body and wheels carry the existing C01 rig on a proposed roof adapter. The compact receiver reads from the front quarter, where its six face details can still resemble a small pod. The rig stands higher than the low mount depicted on the board. The available R03 has an armored helm and does not include the board's open roll cage or U04 skirts. The trial sampled frames 1–151 and 12 combined limit poses. | [Vehicle](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V01-W01.png) · [Mount at frame 31](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V01-W01-mount.png) |
| W04 on V03 Disc Runner, C04 | A labeled T01 proxy carries the existing C04 rails and a proposed side outrigger. All 121 frames cover the full ±0.25 m slide. The orange-ringed disc stays visible. The bracket and fixture stack are still tall relative to the low wedge. | [Vehicle](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V03-W04.png) · [Carriage at +0.25 m](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V03-W04-offset.png) |
| W17 on V06 Watcher | The catalog pod has a square 3×3 face. The lower-right panel of the revision 3 board shows a wider 3×2 face. The nine-cell model is readable beside the proxy portal in neutral, with all nine straight paths clear. During the 55-frame sweep, the upright and crossbar obstruct some paths on frames 29–50 as the pod turns inward. This placement needs another pass before it can represent Watcher's intended aim range. | [Vehicle](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V06-W17.png) · [Installed 3×3 face](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V06-W17-face.png) · [Revision 3 board](../../projects/scrap-arena/art/studies/vehicle-loadouts/v01-v06-normal-r3.png) |
| W32 on V05 Breacher | The concave blade and its continuous edge remain readable across the three poses. On the fixed M06 proxy, the shovel stays clear of the legs and shield envelope over 79 sampled frames. Its lowest point is about 124 mm above the ground datum at frame 55. | [Vehicle](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V05-W32.png) · [Low pose](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V05-W32-low.png) |
| W05 on V04 Recoil Battery, alternate | The long T05 deck is a plausible carrier for a raised, upward-facing mortar. Its four cell axes clear the fixed proxy at the sampled pose. The standard V04 board shows a different payload. | [Vehicle](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V04-W05.png) · [Cell close-up](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V04-W05-cells.png) |
| W25 on V01 Scout, C01 swap | The same Scout and C01 adapter give the cutting laser a direct comparison with W01. Its single rectangular optic reads clearly at close range. The centerline stayed clear across 151 frames and 12 additional limit poses. | [Vehicle](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V01-W25.png) · [Mount at frame 31](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/evidence/V01-W25-mount.png) |

The original C01 and C04 fixture animations also ran through all 151 and 121 frames, respectively, with zero unexpected payload contacts. All six installed trials had zero unexpected surface contacts. The checks use evaluated Blender surfaces and, where listed, straight visual paths. The four chassis proxies approximate the reference bodies. Full motion with suspension or gait, continuous clearance, enclosed volumes, retention, and gameplay await verification.

## Next weapon models · Designer review

**Status — revised after owner feedback, ready for visual review.** On 2026-12-28,
the owner requested a visual comparison (“fammeli vedere con le tue
modifiche”), confirmed the preview (“ok”), assigned Mira the design decision
(“sei tu il designer”), and authorized the Blender pass (“procedi”). The owner
asked for a second pass with more realistic models and clearer construction.

| Candidate | Decision | Blender review poses |
| --- | --- | --- |
| W09 Impact cannon on V04 Recoil Battery | **Approved design.** Larger cast housing with a short recessed face, separate bolted covers and a braced bracket on the existing [C09 carriage](carriage-blockout-review.md). The T05 presentation shows how the track shoes wrap the wheels and how the deck supports the carriage. | [Neutral](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V04-W09-neutral.png) · [Rear limit at 0.15 m](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V04-W09-limit.png) |
| W37 Door bash shield on V05 Breacher | **Approved design.** The larger reclaimed door retains its window grid and handle. The rear frame and folded lower edge show how the door is reinforced. The J15 hinge connects it to the arm beside W32. | [Neutral](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V05-W37-neutral.png) · [Shield open and shovel low](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V05-W37-limit.png) · [J15 detail](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V05-W37-hinge.png) |
| W17 Missile pod on V06 Watcher | **Approved design.** The lower **3×2** face has a separate fastened plate and side covers. The J09 pedestal shows its anchored base and drive casing. Its review arc runs from forward to **30° outward** beside the U10 portal. | [Neutral](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V06-W17-neutral.png) · [Outward limit](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V06-W17-limit.png) · [Six-cell face](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/V06-W17-face.png) |

Open the [editable Blender review](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/Weapon_Model_Review.blend)
and choose any of the three vehicle scenes or the shared fit bench. Each
vehicle's markers identify neutral and limit poses at 30 fps. The neutral
GLBs use the original module IDs and keyed rear input at the local origin.
The Blender review uses Cycles lighting and procedural surface wear. The
neutral GLBs carry the base PBR materials for engine import.
[W09 GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/W09.glb) ·
[W37 GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/W37.glb) ·
[W17 3×2 GLB](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/W17.glb)

The [verification record](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/review-pass/weapon-model-review-verification.json)
covers fitted port alignment, clean GLB reimports, all 121 V04, 79 V05 and
55 V06 sampled frames, and six additional W37/W32 pose combinations. The
six W17 probe paths clear the U10 portal throughout the sampled outward arc.
Final chassis, continuous sweep, gameplay and A00 retention still need
validation.

To reproduce from the repository root, run these Blender commands.

```powershell
blender -b --factory-startup --python-exit-code 1 --python projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/build_weapon_review.py
blender -b --factory-startup --python-exit-code 1 --python projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/verify_weapons.py -- --review-pass
```
