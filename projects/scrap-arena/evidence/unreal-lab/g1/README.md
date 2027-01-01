# Gate G1 of the Unreal laboratory

The first gate of the [laboratory's design](../../../../../docs/scrap-arena/unreal-lab-design.md),
issue #370. It answers two questions before anything is built on them:

1. Does a C++ project of Unreal 5.8.4 build and package on this machine?
2. Does Chaos Modular Vehicle, which is experimental, drive a machine as light as
   Scrap Arena's, and stand fifty wheels leaving, one for each frame?

The limits a run must keep, and why, are in the
[plan](../../../../../docs/scrap-arena/unreal-lab-g1-plan.md).

**State: not run yet.** The project has never been compiled. The results will be
written here after the window on the machine.

## What is here

| File | What it is |
|---|---|
| `project/` | The throwaway project, text only: a hull, four wheels, a floor. Nothing of it goes into the laboratory |
| `run.ps1` | Builds, packages, plays every run and checks it |
| `check.mjs` | Says whether one run passed; `check.test.mjs` are its tests |

## Running it

It loads the processor and the disk fully, so only in a window agreed with the
producer. It refuses to start when Godot, Blender or Unreal is running, when the
engine is not 5.8.4, or with less than 30 GB free on C or D.

```powershell
./projects/scrap-arena/evidence/unreal-lab/g1/run.ps1 -ShowOnly   # prints the commands, starts nothing
./projects/scrap-arena/evidence/unreal-lab/g1/run.ps1             # everything, 60 minutes at most
./projects/scrap-arena/evidence/unreal-lab/g1/run.ps1 -Stage play -Only drive,remove
```

Everything it writes stays in `.superpowers/g1/`, which Git ignores: delete that
folder to remove every trace. It writes nothing in the engine's folder, and at
the time limit it stops only what it started.

The tests of the checker need neither Unreal nor a window:

```powershell
node --test "projects/scrap-arena/evidence/unreal-lab/g1/*.test.mjs"
```

## What it does not say

- The machine has the game's mass, wheel radius and top speed, not its driving:
  it is no comparison with Godot.
- It measures no frame time.
- No run steers.
