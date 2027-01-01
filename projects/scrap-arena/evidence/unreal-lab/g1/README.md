# Gate G1 of the Unreal laboratory

The first gate of the [laboratory's design](../../../../../docs/scrap-arena/unreal-lab-design.md),
issue #370. It answers two questions before anything is built on them:

1. Does a C++ project of Unreal 5.8.4 build and package on this machine?
2. Does Chaos Modular Vehicle, which is experimental, drive a machine as light as
   Scrap Arena's, and stand fifty wheels leaving, one for each frame?

The limits a run must keep, and why, are in the
[plan](../../../../../docs/scrap-arena/unreal-lab-g1-plan.md). They were written
before the first run and did not move.

## Result, 2027-01-01

1. **Yes.** The editor build, the Development package and the Shipping package
   were all made.
2. **No.** At 320 kg, the mass of the game's vehicle, the plugin passes neither
   driving nor losing wheels, in any of the builds and physics ticks tried.

The plan's row that applies: *passed for the ground, failed for the plugin*.
Physical driving will use our own forces, and the module built on the plugin is
dropped, as the design says.

**Why it cannot drive our machine.** `WheelModule.cpp` corrects each wheel's
braking and side grip as if it carried 500 kg (`MassPerWheel`). The value is
written in the code and the plugin gives no way to set it. Under about 100 kg for each
wheel the correction is larger than the wheel's own motion, so the machine
pushes itself around. Ours puts 80 kg on each wheel: it circles before the
throttle is touched. That the threshold found below agrees with this reading is
evidence for it; the plugin was not rebuilt with another value to prove it.

### The final series

Commit `80f57fcf`, engine 5.8.4 (changelist 58902052), steps of 1/60 s. "Async"
means physics at its own fixed step, apart from the frame.

| Run | Build | Mass | Counts | Result | Figures |
|---|---|---|---|---|---|
| `drive` | Development | 320 | yes | **failed** | ends 21.42 m behind the start, never stops, 0.740 m/s at rest |
| `remove` | Development | 320 | yes | **failed** | a wheel at 30.7 m/s on frame 347 (limit 25); highest rise 2.08 m |
| `drive-async` | Development | 320 | yes | **failed** | ends 20.09 m behind, 0.685 m/s at rest |
| `remove-async` | Development | 320 | yes | **failed** | a wheel rises 4.1 m (limit 3); fastest 18.7 m/s |
| `ship-drive` | Shipping | 320 | yes | **failed** | as `drive` |
| `ship-remove` | Shipping | 320 | yes | **failed** | as `remove` |
| `drive-450` | Development | 450 | no | passed | 29.48 m, drift 0.01%, stops in 1.02 s, still at rest |
| `remove-450` | Development | 450 | no | failed | a wheel at 29.7 m/s on frame 346 |
| `drive-450-async` | Development | 450 | no | passed | as `drive-450` |
| `remove-450-async` | Development | 450 | no | passed | fastest 14.2 m/s, highest rise 0.84 m |
| `drive-heavy` | Development | 2000 | no | failed | 6.76 m (at least 10), drift 0.006%: too little torque for that mass |
| `burst` | Development | 320 | no | failed | a handled error, `ModularVehicleBaseComponent.cpp:308`, when a part is added and another removed on the same frame |
| `seen` | Development, drawn | 320 | no | failed | as `drive`; `drive-320.png` shows the machine turned sideways |

In the `remove` runs all 50 removals happened on consecutive frames, with no
crash and no assertion. What failed is the limit on thrown bodies. The fastest
wheel covers about 0.45 m in the single frame it leaves, then goes on at 6 to
7 m/s, so the 30 m/s may be a correction of its position and not a real speed.
The limit counts it all the same.

### Where the plugin starts to work

Tries by hand, outside the gate. Driving:

| Mass, kg | Result |
|---|---|
| 320, 360, 400 | circles (drift 93% at 360, 81% at 400) |
| 450, 500, 600, 800, 1000 | straight, stops, still at rest |

These were played before the last engine setting below, so each one also logged
the error of `AABBTree.h:461`. In Shipping, at 60 steps a second, 450 kg drives
and fails `remove` as in Development, and 600 kg passes both (fastest wheel
23.7 m/s).

**The threshold depends on the step.** At 30 steps a second, in Shipping, 450 kg
no longer came to rest (2.0 m/s).

Making our machines heavier would pass the gate and lose the game's masses. It
would also leave the M1 and M2 machines at the mercy of a threshold that moves
with the frame rate. So it was not chosen.

### What the plugin needs and does not say

Each of these fails without a clear message. They are fixed in `project/`.

| Needed | Without it | Where |
|---|---|---|
| `p.Chaos.EnableOverrideSingleParticleTypeToCluster=1` | the cluster drops static meshes: the machine falls apart | `ClusterUnionManager.cpp`, `PBDRigidsSolver.cpp` |
| a number for each body (`FPhysicsObjectInterface::SetId`) | the same | `ClusterUnionComponent.cpp:218` |
| simple collision only on the parts | the program stops | `CastingUtilities.h:122` |
| physics prediction switched on | springs, motor and brakes never run | `NetworkPhysicsComponent.cpp:747`, `ChaosSimModuleManager.cpp` |
| `SetLocallyControlled(true)` on a machine nobody possesses | throttle and brake are ignored | the plugin's input code |
| `ClusterUnion.UseAccelerationStructure=0` | a handled error, `AABBTree.h:461`; its cause was not found | the cluster's own search structure |

Also: `-FPS` is ignored in Shipping, so the program sets its own step and the
checker refuses a run at any other.

### Series that do not count

- **First series** (commit `b1d7ad3d`): every run that counts failed, 0 m driven
  and no part removed, because of the first two rows above. Its `burst` passed
  only because nothing was attached.
- **Second series** (commit `cdddaeff`): the Shipping runs went at 30 steps a
  second. The Development results are those of the final series.

### Time taken

| Step | First time | Again, after a small change |
|---|---|---|
| editor build | 1.3 min | 0.1 to 0.4 min |
| Development package | 7.7 min | 0.9 to 1.1 min |
| Shipping package | 3.0 min | 1.2 to 1.4 min |

An empty project, on a machine doing nothing else: the laboratory's own will
take longer.

## What was not tried

- Steering: no run steers.
- A wheel module of our own inside the plugin, or a changed copy of the plugin.
- Other torque and spring values: the plan allowed three tries if they were the
  cause, and they were not.
- Wheels torn off by a knock: damage from collisions is off, or it could take a
  wheel by itself and spoil the count.
- Frame time: nothing here says how fast Unreal runs.
- The laptop.

The machine has the game's mass, wheel radius and top speed, not its driving, so
none of this is a comparison with Godot.

## What is here

| File | What it is |
|---|---|
| `project/` | The throwaway project, text only: a hull, four wheels, a floor. Nothing of it goes into the laboratory |
| `run.ps1` | Builds, packages, plays every run and checks it |
| `check.mjs` | Says whether one run passed; `check.test.mjs` are its tests |

The picture of `seen`, `drive-320.png`, is in the
[asset store](../../../../../docs/asset-store/README.md). The logs and the frames of
every run stay on the reference PC.

## Running it

It loads the processor and the disk fully, so only in a window agreed with the
producer. It refuses to start when Godot, Blender or Unreal is running, when the
engine is not 5.8.4, or with less than 30 GB free on C or D.

```powershell
./projects/scrap-arena/evidence/unreal-lab/g1/run.ps1 -ShowOnly   # prints the commands, starts nothing
./projects/scrap-arena/evidence/unreal-lab/g1/run.ps1             # everything, 60 minutes at most
./projects/scrap-arena/evidence/unreal-lab/g1/run.ps1 -Stage play -Only drive,remove
```

The project, the packages, the cache of the content and the results go in
`.superpowers/g1/`, which Git ignores. **The engine's own tools also write inside
the shared engine folder**, and the script does not stop them:

- `Engine/Intermediate/Build/BuildCookRun/StagedBuild_LabG1.ini`, ours by name;
- `Engine/Saved/UnrealBuildTool/Cache/`, shared by every project;
- `Engine/Programs/AutomationTool/Saved/ResponseFiles/`.

No source, setting or binary of the engine was changed. These files are left
where they are. At the time limit the script stops only what it started.

The tests of the checker need neither Unreal nor a window:

```powershell
node --test "projects/scrap-arena/evidence/unreal-lab/g1/*.test.mjs"
```
