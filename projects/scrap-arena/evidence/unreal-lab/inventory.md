# Unreal laboratory: what is installed (issue #370)

Read on the reference PC (RTX 4070, i7-12700K, 63.8 GB of RAM) on 2027-01-01, by
dante. It was written before anything was launched: it says what is present and
what the code reads like, not how it behaves. The rows marked **run** were
corrected afterwards, the same day, by the runs of [gate G1](g1/README.md).

Each finding is marked:

- **file**: read in a descriptor, a configuration file or a folder listing;
- **code**: read in the engine's source; the behavior is not tested;
- **run**: seen in the runs of gate G1;
- **docs**: official documentation;
- **unverified**: a second-hand source, or a deduction.

Paths are relative to `<UE>`, the folder `UE_5.8` of the installation.

## Engine and tools

| What | Found | Where | Mark |
|---|---|---|---|
| Engine version | 5.8.4, changelist 58902052, branch `++UE5+Release-5.8` | `<UE>/Engine/Build/Build.version` | file |
| Kind of build | installed (binary) build, with source and debug symbols | `<UE>/Engine/Build/InstalledBuild.txt` | file |
| Registration | `5.8` under the user's engine builds; the machine-wide keys hold only older ones, 5.4 and, in the 32-bit view, 5.0 | registry, `HKCU\Software\Epic Games\Unreal Engine\Builds`, `HKLM\SOFTWARE\EpicGames\Unreal Engine` and the same under `WOW6432Node` | file |
| Game targets for Win64 | DebugGame, Development, Shipping. **No Test target**. Development is the file without a suffix, `UnrealGame.target` (`"Configuration": "Development"`) | `<UE>/Engine/Binaries/Win64/UnrealGame*.target` | file |
| Compiler | MSVC 14.50, compiler 19.50.35737; also 14.51 | Visual Studio 2026 Community | file |
| Windows SDK | 10.0.22621 (the version the engine names as main) and 10.0.26100 | Windows Kits | file |
| Godot export templates | none installed | Godot's user data folder | file |

**The compiler is accepted.** `<UE>/Engine/Config/Windows/Windows_SDK.json` bans
14.50 up to 14.50.35722, and the toolchain's folder is named `14.50.35717`. The
build tool checks the ban on the version of `cl.exe`, 35737, and uses the
folder's name only to rank it (`MicrosoftPlatformSDK.cs`, `AddVisualCppToolChain`
and `IsValidToolChainDirMSVC`). Code, and run: the editor and both packages were
built.

RefactorTactics' card names 5.8.1; this installation is 5.8.4. The engine is
shared with that project, so the laboratory changes no source, setting or binary
inside `<UE>`. Its build tools do leave files of their own there; the
[gate's page](g1/README.md) lists them.

## Plugins

"Experimental" and "beta" are the descriptor's own flags. "Binaries" means the
editor libraries are there; for the first three, compiled Development and
Shipping folders for games are there too.

| Plugin | Version | Flag | On by default | Binaries | Use here |
|---|---|---|---|---|---|
| ChaosModularVehicle | 0.1 | **experimental** | no | yes | wheels, candidate |
| ChaosVehiclesPlugin | 1.0 | **experimental** | no | yes | not used |
| GeometryCollectionPlugin | 0.1 | beta | no | yes | destruction, native lane |
| ChaosModularVehicleExamples | 1.0 | beta | no | content only | reference, never copied to Git |
| Fracture, PlanarCut | 0.1 | beta | no | yes | needed by GeometryCollectionPlugin |
| ChaosEditor, ChaosSolverPlugin, ChaosNiagara | 0.1 to 1.0 | beta | yes | yes | tools, effects |
| FieldSystemPlugin | 0.1 | beta | no | yes | not planned |
| Dataflow | 0.1 | none | yes | yes | needed by GeometryCollectionPlugin |
| ChaosVD, ChaosInsights | 0.1, 1.0 | beta | yes | yes | debugging physics |
| Mover, ChaosMover | 1.0 | **experimental** | no | yes | needed by the examples only |
| ControlRigPhysics | 1.0 | beta | yes | yes | not planned |
| FullBodyIK | 1.0 | none | no | yes | legs, appearance only |
| PhysicsControl | 1.0 | none | no | yes | not planned |
| Interchange | 1.0 | none | yes | yes | importing the glTF models |
| GeometryScripting | 0.1 | none | no | yes | building meshes, if needed |
| PythonScriptPlugin | 1.0 | beta | no | yes | rebuilding content from recipes |

Mark: file, each plugin's `.uplugin`.

Chaos itself, the cluster union and the geometry collection component are engine
modules, not plugins (`<UE>/Engine/Source/Runtime/Experimental/Chaos`,
`.../GeometryCollectionEngine`, `.../Engine/Classes/PhysicsEngine/ClusterUnionComponent.h`).
They need no plugin at run time; the plugin above brings the editor and the
Dataflow nodes.

**Ticking physics at a fixed step is marked experimental too.** The comments on
`bTickPhysicsAsync`, `bSubsteppingAsync` and `bSubstepping` in
`PhysicsSettings.h` all say "This feature is still experimental". Godot's game
runs its physics at a fixed 60 Hz. File.

## Chaos Modular Vehicle: what it does and does not do

The modules it knows (`VehicleSimBaseComponent.h`): chassis, thruster, aerofoil,
wheel, suspension, axle, transmission, engine, motor, clutch, wing, rudder,
elevator, propeller, balloon.

| Finding | Where | Mark |
|---|---|---|
| **Modules are removed at run time.** When a component leaves the cluster union its simulation modules are disabled and an event says so. This is the feature the laboratory wants. Fifty on consecutive frames worked. On the frame it leaves, a wheel's position jumps about three times as far as its hull moves, with physics on the frame's own tick | `ModularVehicleBaseComponent.cpp`, `RemoveComponentFromSimulationImpl` | code, run |
| **No tracks.** No module type, and no track or tread in the code. A track would be a row of wheels | the list above, a search of the sources | code |
| **No legs.** Same | same | code |
| Adding and removing on the same frame is a known fault: the code stops with "likely due to adding and removing components on same frame", and the comment says "possibly not an easy fix" | `ModularVehicleBaseComponent.cpp`, `CreateAssociatedSimComponents` | code, run |
| With a transmission, every wheel is attached to it: "temporarily [...] assuming only 1 transmission & all wheels are powered". Left and right cannot then be driven apart | `ModularVehicleBuilder.cpp`, `FixupTreeLinks` | code |
| Torque is split equally among the children | `TorqueSimModule.cpp`, `TransmitTorque` | code |
| The motor exists in the core but no component of the plugin creates it, and as written its torque at a standstill has the opposite sign to the throttle | `MotorModule.cpp`, `Simulate` | code, **to be tested** |
| Each wheel's braking and side grip are limited to what would stop a fixed 200 kg (500 x 0.4); nothing in the module sets another value. Our whole vehicle weighs 320 in the game's units. With the default wheel settings it circles and does not stop; the same machine drives straight from 450 kg up. This is the most likely cause, not a proven one | `WheelModule.cpp`, `MassPerWheel` | code, run |
| Keeping the vehicle awake: "this doesn't appear to be working" | `ModularVehicleBaseComponent.cpp`, `OnCreatePhysicsState` | code |
| Static meshes need settings and calls that no message asks for: [the list](g1/README.md#what-the-plugin-needs-and-does-not-say) | our project | run |
| "Learn to use this Experimental feature, but use caution when shipping with it" | the plugin's [official page](https://dev.epicgames.com/documentation/unreal-engine/API/PluginIndex/ChaosModularVehicle?lang=en-US), which now opens on the 5.9 documentation | docs |
| Vehicles from static meshes only, without cluster unions, are new in 5.8 | `AddSimulationComponentsFromOwnedActor` in the code; the [release notes](https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-engine-5-8-release-notes) through a search engine's summary | code; notes unverified |

**Reading:** not for this game. It cannot drive a machine as light as ours, it
has no tracks, and it is no help with legs. Physical driving uses our own forces.

## Chaos Destruction: what it does and does not do

| Finding | Where | Mark |
|---|---|---|
| The component can be driven from code: apply strain, crumble a cluster, anchor or release pieces, set thresholds | `GeometryCollectionComponent.h` | code |
| It breaks by **thresholds of strain on a tree of clusters**: set by level or by size, or worked out from the material and how connected the cluster is | `GeometryCollectionObject.h`, and `EDamageModelTypeEnum` in `GeometryCollectionSimulationTypes.h` | code |
| It has no health for each cube, no leftover damage that digs on, and none of our support rule (the centre of mass inside the area of the contacts). Anchors and connections are its own idea of support | same | code |
| It supports Nanite, and a fallback mesh | `GeometryCollectionObject.h` | code |
| The cluster union says that physics can break it on its own, and that collisions can strain it. Both must be turned off if the rules are to decide | `ClusterUnionComponent.h` | code |
| A geometry collection inside a cluster union became harder to break for one user | [forum](https://forums.unrealengine.com/t/cluster-union-makes-fracturing-geometry-collections-more-difficult/2703806), through a search engine's summary | unverified |

**Reading:** strong as a way to make pieces fall and look broken. As the thing
that decides damage, it would be a different game from ours.

## Not read

- The 5.8 release notes, the destruction overview and Epic's page on Chaos
  performance: the site draws them in the browser, and both a plain fetch and a
  headless browser failed on 2027-01-01. Known issues listed there are missing
  from this inventory.
- How any of it performs, and how anything behaves that gate G1 did not run.
- The laptop (GTX 1650 Ti): nothing was checked there.
