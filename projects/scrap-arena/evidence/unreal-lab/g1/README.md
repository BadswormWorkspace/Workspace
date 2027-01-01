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
2. **No.** At 320 kg, the mass of the game's vehicle, the plugin with its own
   wheel settings does not drive, in any of the builds and physics ticks tried.
   Losing wheels works: all fifty leave, one for each frame. Those runs fail our
   limit on thrown bodies too, mostly
   [because of how we measured](#the-wheels-that-leave).

**No counted run passes; the plugin fails `drive` and `remove`.** What holds of the
gate is only that both packages are made, which the plan asks beside the runs: see
[the time each took](#time-taken). `drive-450`, `drive-450-async` and
`remove-450-async` pass, at a mass that is not the game's, and do not count. So the
second row of the plan's table applies, both packages made and the plugin failed.
Physical driving will use our own forces, and the module built on the plugin is
dropped, as the design says.

**The most likely cause.** `WheelModule.cpp` limits each wheel's braking and side
grip to what would stop 200 kg in one step: `MassPerWheel`, 500, times 0.4. The
value is written in the code and the plugin gives no way to set it. A wheel that
carries less than 200 kg is pushed past its stop, and one that carries less than
100 is pushed back faster than it came, more at every step. Ours carries 80: the
machine circles before the throttle is touched. The threshold found below, between
400 and 450 kg for four wheels, is where this reading puts it. Two things are
left open:

- the plugin was not rebuilt with another value to prove it;
- the correction is the same at any step, so this does not explain why the
  threshold moves at 30 steps a second.

Wheel settings that the plugin does expose could hold the push back. They were
not tried: see [the list](#what-was-not-tried).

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

### The wheels that leave

In the `remove` runs all 50 removals happened on consecutive frames and no run
stopped. Development's logs have no assertion; a Shipping program writes no log,
so there it is not known. What failed is the limit on thrown bodies, 25 m/s and
3 m, and the frames kept from the runs say why:

| Run | Wheels over 25 m/s on the frame they leave | Over it on any later frame | Fastest on a later frame |
|---|---|---|---|
| `remove`, `ship-remove` | 18 of 50 | 0 | 10.6 m/s |
| `remove-450` | 17 of 50 | 0 | 11.6 m/s |
| `remove-async` | 0 | 0 | 18.7 m/s |
| `remove-450-async` | 0 | 0 | 14.2 m/s |

With physics on the frame's own tick, a wheel moves about three times as far as
its hull on the frame it leaves, at 320, 450 and 600 kg alike, and then goes on
slowly. It looks like its position catching up as it leaves the cluster, not a
throw; the engine's code was not followed to the cause. The speed was worked out
from positions, so the limit was in effect asking whether the hull goes faster
than about 8 m/s.

`remove-async` fails on height because of one wheel. It leaves beside its own
hull, which has lost all its wheels, sinks under it and is squeezed out upwards
about 1.5 s later. That is ordinary contact, not the removal.

So G1 does not show that the plugin throws the wheels it loses. The runs stay
failed, since the limit was written before them, and `drive` alone is enough for
the verdict. G3 measures thrown bodies in another way.

### Where the plugin starts to work

Tries by hand, outside the gate. Driving:

| Mass, kg | Result |
|---|---|
| 320, 360, 400 | circles (drift 93% at 360, 81% at 400) |
| 450, 500, 600, 800, 1000 | straight, stops, still at rest |

These were played before the last engine setting below, so each one also logged
the error of `AABBTree.h:461`. In Shipping, at 60 steps a second, 450 kg drives
and fails `remove` as in Development, and 600 kg passes both. It passes `remove`
only because that machine is slower: its wheels jump by the same share on the
frame they leave (23.7 m/s), and later go faster than the others (15.5 m/s).

**The threshold depends on the step.** At 30 steps a second, in Shipping, 450 kg
no longer came to rest (2.0 m/s). Why is not known.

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
  second. The Development results are the same as the final series', except that
  the runs with async physics do not repeat exactly: the fastest wheel of
  `remove-async` went at 21.1 m/s there and at 18.7 in the final series.

### Time taken

| Step | First time | Again, after a small change |
|---|---|---|
| editor build | 1.3 min | 0.1 to 0.4 min |
| Development package | 7.7 min | 0.9 to 1.1 min |
| Shipping package | 3.0 min | 1.2 to 1.4 min |

An empty project, on a machine doing nothing else: the laboratory's own will
take longer.

## What was not tried

- **The wheel's own settings**: `CorneringStiffness`, `FrictionMultiplier`,
  `MaxBrakeTorque`, and the suspension's `SuspensionForceEffect`, which multiplies
  the load used for the grip and is 100 by default. Lower values could reduce the
  pushing. The plan let only the torque and the spring be tried. Whether any value
  would stop the circling and still brake at the game's 22 m/s² is not known.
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
