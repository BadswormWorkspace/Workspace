# Utility payload kit and attachment tests

Four utility models make the Scout mount and Salvager boom testable with visible payloads. The kit includes a Blender library with one named collection per module and individual GLBs at their local origins.

| Module | Use in the test | Standalone model |
| --- | --- | --- |
| U29 Searchlight | Round guarded lamp on the C01 elevation joint | [U29.glb](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/U29.glb) |
| U27 Range sensor | Compact paired optics and mast on the same C01 joint | [U27.glb](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/U27.glb) |
| U18 Spare-parts crate | Loose cargo with a steel pickup plate | [U18.glb](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/U18.glb) |
| U20 Salvage bin | Open receiving bin with separate floor and walls | [U20.glb](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/U20.glb) |

[Editable Blender library](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/Utility_Test_Kit.blend) · [Utility kit overview](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/evidence/utility-kit.png) · [Module manifest](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/kit-manifest.json)

## C01 · Try the same mount with two payloads

Open either test and scrub the C01 timeline from frame 1 through 151. Each payload has a rear-facing square input at its origin and mounts to the existing C01 elbow at the proposed 40 mm seating gap. The tests use the same host frame and coupling geometry. U29 and U27 are visual utility heads. Their light and sensing behavior belong to game integration.

The first check found the coupling insert cutting into the solid backing of each new head. The socket walls now retain the full depth of the rear input before the backing starts. The revised scenes verify alignment and exclude unexpected surface contacts at 12 combined yaw and elevation poses per head. The tests use local fixtures. The Scout chassis and its equipment are outside their scope.

[C01 with searchlight](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/C01-U29-test.blend) · [C01 with range sensor](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/C01-U27-test.blend)

## C49 · Try pickup, transport and release

Open [C49-pick-and-place.blend](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/C49-pick-and-place.blend) and play the timeline in **Layout**. The U19 magnet lowers onto the crate's steel plate, lifts it, swings it into the U20 bin and leaves it there.

| Frame | Event |
| --- | --- |
| 1 | The crate rests on the blue pickup stand and the magnet approaches. |
| 26 | The magnet meets the plate and captures the crate. |
| 57–88 | The boom lifts and transfers the crate over the bin. |
| 116 | The crate seats on the bin floor. |
| 123 | The magnet releases the crate. |
| 151 | The magnet clears the bin, with the crate stationary inside. |

The scripted transfer moves the crate about **2.00 m** between the stations and raises it about **0.79 m** above its initial support. The verification checks all 151 frames for the intended attachment state, crate seating and unexpected mesh surface contacts between the moving assembly, crate and stations. The final crate stays in place after release. Pickup and release are keyed transforms. The test covers placement and visibility of the motion. Loads, magnetic forces, continuous collision clearance and vehicle installation remain open.

[Carrying state](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/evidence/C49-carry-test.png) · [Released state](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/evidence/C49-release-test.png) · [Verification receipt](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/models/kit-verification.json)

The editable scenes are also available in **Scrap Arena → Module review** in Mr. Mak. To reproduce them, run [build_kit.py](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/build_kit.py) and then [verify_kit.py](../../projects/scrap-arena/art/studies/module-catalog/payload-test-kit/verify_kit.py) with Blender `--background --factory-startup --python-exit-code 1 --python <script>`.
