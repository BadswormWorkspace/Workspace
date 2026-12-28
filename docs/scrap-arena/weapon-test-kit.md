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

**Status — awaiting designer approval.** The owner designated the **mira - designer** chat to receive the work. The next Blender modeling pass starts after the design decision on which concepts can proceed.

| Candidate | Proposed scope | Decision requested |
| --- | --- | --- |
| W09 Impact cannon | Make a weapon mesh for the existing C09 carriage on V04 Recoil Battery. The revision 3 board shows a short, broad muzzle and exposed support. [C09 blockout](carriage-blockout-review.md) · [Vehicle references](vehicle-loadout-renders.md) | Confirm the W09 silhouette and role on V04, or specify changes before modeling. |
| W37 Door bash shield | Refine the exploratory car-door concept for V05 Breacher and check its placement on the J15 hinge alongside the W32 shovel. [Exploratory W37](../../projects/scrap-arena/art/studies/module-catalog/weapon-test-kit/alternate-concepts/W37.png) · [C37 assembly](module-combinations.md) | Confirm the shield's role and silhouette on V05, or specify changes before modeling. |
| W17 on V06 Watcher | The catalog has nine cells and the revision 3 board shows six. The portal intercepts some straight paths during the inward part of the current yaw study. [Installed trial](#installed-vehicle-trials) | Choose the face to carry forward and confirm whether Watcher needs an inward aiming range past the portal before its mount is revised. |

Please mark each item approved, revise, or defer. The proposed next batch is W09 and W37. W17 is a decision on an existing model.
