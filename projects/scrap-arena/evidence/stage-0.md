# Stage 0 evidence: project ready

Date: 2026-12-25. Machine: Windows 11 Pro, Intel Core i7-12700K, NVIDIA GeForce
RTX 4070.

## Engine release

Source: GitHub releases API for `godotengine/godot`, latest release.

```text
tag: 4.8-stable | published: 2026-12-10T19:16:23Z | prerelease: false
```

Downloaded `Godot_v4.8-stable_win64.exe.zip` (standard build, GDScript only) and
checked it against the release's `SHA512-SUMS.txt`:

```text
size:     70001334
expected: 77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a
actual:   77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a
HASH MATCH
```

Installed as a portable, self-contained editor (an `_sc_` file next to the
binary keeps editor data in that folder) at
`%LOCALAPPDATA%\Programs\Godot\4.8-stable\`. No installer, PATH change or
system setting was used.

```text
> Godot_v4.8-stable_win64_console.exe --version
4.8.stable.official.6b1d9928d
```

## Jolt status in the official documentation

From "Using Jolt Physics" and the `ProjectSettings` class reference (stable
documentation, read on 2026-12-25):

- Jolt has been built into Godot since 4.4 and is the default for projects
  created starting in Godot 4.6.
- `physics/3d/physics_engine = DEFAULT` is currently equivalent to
  GodotPhysics3D, so the project sets `"Jolt Physics"` explicitly.
- Missing compared to the old extension: some joint soft-limit properties. A
  warning is emitted when they are set to non-default values. M1 does not use
  joints.
- Running physics on a separate thread is described as experimental.

## Project

`projects/scrap-arena/game/` contains `project.godot` (Forward Plus, Jolt
Physics), `.gitignore` (engine cache excluded) and `.gitattributes`.

### Opening the project

```text
> Godot_v4.8-stable_win64_console.exe --headless --path game --editor --quit
[ DONE ] first_scan_filesystem
[ DONE ] loading_editor_layout
exit=0
```

### Correction to the planned check

The plan originally said `godot --headless --quit` should exit with code 0.
An empty project cannot run because it has no main scene:

```text
> Godot_v4.8-stable_win64_console.exe --headless --path game --quit
Error: Can't run project: no main scene defined in the project.
exit=1
```

The stage 0 check is now opening the project in the headless editor. Running
the project becomes a check in stage 1, which adds the arena as the main scene.

### Jolt is the active physics engine

The setting alone does not prove which engine runs, and
`PhysicsServer3D.get_class()` only returns the generic name. The check uses the
documented Jolt-only warning instead: `tests/check_physics_engine.gd` creates a
`PinJoint3D` with a non-default bias.

```text
> Godot_v4.8-stable_win64_console.exe --headless --path game -s res://tests/check_physics_engine.gd
physics_engine setting: Jolt Physics
joint created with non-default bias
WARNING: Pin joint bias is not supported when using Jolt Physics. Any such value will be ignored. ...
   at: set_param (modules/jolt_physics/joints/jolt_pin_joint_3d.cpp:103)
exit=0
```

Control run with the same script on a temporary copy of the project set to
GodotPhysics3D (copy deleted afterwards):

```text
physics_engine setting: GodotPhysics3D
joint created with non-default bias
exit=0
```

The warning comes from the Jolt module and appears only with Jolt selected.

## Result

The agent checks passed. There is no gameplay to accept at this stage.
