# Unreal laboratory: what is installed (issue #370)

Read on the reference PC (RTX 4070, i7-12700K, 63.8 GB of RAM) on 2027-01-01, by
dante. It was written before anything was launched: it says what is present,
not how it behaves. The rows marked **run** were
corrected afterwards, the same day, by the runs of [gate G1](g1/README.md).

> Passages about the engine's own code and files were taken out of this page on 2027-01-01, by the
> owner's decision ([direction](../../direction.md), "2027-01-01: the plan of the move to Unreal is
> approved", point 2). What was found by running our project is unchanged. The mark "code" went with
> the rows that rested on the code alone. A row that was "code, run" is now "run", and says only what
> the runs of G1 show: on 2027-01-02 those rows were checked against the gate's page.

Each finding is marked:

- **file**: read in a descriptor, a configuration file or a folder listing;
- **run**: seen in the runs of gate G1;
- **docs**: official documentation;
- **design**: follows from this game's own rules;
- **unverified**: a second-hand source, or a deduction.

## Engine and tools

| What | Found | Mark |
|---|---|---|
| Engine version | 5.8.4, changelist 58902052 | file |
| Kind of build | installed (binary) build | file |
| Registration | `5.8` is registered for the user; the machine-wide entries hold only older versions, 5.4 and 5.0 | file |
| Game targets for Win64 | DebugGame, Development, Shipping. **No Test target** | file |
| Compiler | MSVC 14.50, compiler 19.50.35737; also 14.51. Visual Studio 2026 Community | file |
| Windows SDK | 10.0.22621 and 10.0.26100 | file |
| Godot export templates | none installed | file |

**The compiler is accepted:** the editor and both packages were built with it. Run.

RefactorTactics' card names 5.8.1; this installation is 5.8.4. The engine is
shared with that project, so the laboratory changes no source, setting or binary
inside its folder. Its build tools do leave files of their own there; the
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

Mark: file, each plugin's descriptor.

**Physics at a fixed step.** Godot's game runs its physics at a fixed 60 Hz. In G1 the
runs with Unreal's physics at its own fixed step did not repeat exactly. Run.

## Chaos Modular Vehicle: what it does and does not do

| Finding | Mark |
|---|---|
| **Parts can leave while it drives.** Fifty wheels on consecutive frames left. On the frame it leaves, a wheel's position jumps about three times as far as its hull moves, with physics on the frame's own tick | run |
| **Adding and removing a part on the same frame** ends in a handled error | run |
| **It does not drive a machine as light as ours.** With its own wheel settings, at 320 kg it circles and does not stop; the same machine drives straight from 450 kg up | run |
| **Tracks and legs** would be our own work in any case: a track that drags when its side is dead and a leg that is lost are this game's rules | design |
| Static meshes need settings and calls that no message asks for: [the list](g1/README.md#what-the-plugin-needs-and-does-not-say) | run |
| The plugin is experimental, and its [official page](https://dev.epicgames.com/documentation/unreal-engine/API/PluginIndex/ChaosModularVehicle?lang=en-US), which now opens on the 5.9 documentation, advises caution before shipping with it | file, docs |

**Reading:** not for this game. It cannot drive a machine as light as ours, and
tracks and legs would be ours anyway. Physical driving uses our own forces.

## Chaos Destruction: what it does and does not do

| Finding | Mark |
|---|---|
| Our rules for what breaks are a health for each cube, damage left over that digs on, and support from the centre of mass inside the area of the contacts. So they decide, and Chaos must never break anything by itself | design |
| A geometry collection inside a cluster union became harder to break for one user: [forum](https://forums.unrealengine.com/t/cluster-union-makes-fracturing-geometry-collections-more-difficult/2703806), through a search engine's summary | unverified |

Nothing of it was run.

**Reading:** strong as a way to make pieces fall and look broken. As the thing
that decides damage, it would be a different game from ours.

## Not read

- The 5.8 release notes, the destruction overview and Epic's page on Chaos
  performance: the site draws them in the browser, and both a plain fetch and a
  headless browser failed on 2027-01-01. Known issues listed there are missing
  from this inventory.
- How any of it performs, and how anything behaves that gate G1 did not run.
- The laptop (GTX 1650 Ti): nothing was checked there.
