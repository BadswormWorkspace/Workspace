# Skull buggy: model evidence (#76)

**Status:** built, verified and rendered in three finishes; awaiting the
owner's judgement of the model.

## Sketch

The owner chose picture 1 of the night job `sketch-skull-buggy-03` (called L1;
the job folder is not in the repository), with a circular saw on a jointed arm
on the cab roof. Pictures 2, 5, 6 and 8 are vehicles of their own (#202 to
#205).

Two earlier versions were rejected: the first shapes as too boxy, the rounded
ones because the silhouette had not changed.

After the first L1 model the owner asked for a bigger centre and a filled rear:
fatter wheels, a wider cab sloping to the tail, side bins, drums, a deck over
the engine, a spare wheel and a larger head.

The design is original and copies no reference.

## What is built

`art/skull_buggy/build_skull_buggy.py`:

- `buggy_wheel`, drawn four times, the right ones turned half round;
- `buggy_hull` (body): frame, axles and coil springs, horned head with open
  jaws, lower body, bare engine, tail;
- `buggy_cage` (body): the armoured cab, with the `roof` port on a cube face;
- `buggy_saw_boom`, `buggy_saw_fore`, `buggy_saw_disc`: the saw arm, a module
  apart from the hull. It turns at the foot and bends at the elbow; the blade
  spins on its own pivot. The guard is on the elbow's side of the blade.

The arm is a real weapon by design (the designer's comment on #76). What it
does in play is not in this issue.

## Checks run

From `game/`.

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P ../art/skull_buggy/build_skull_buggy.py` | builds |
| `blender -b --factory-startup -P ../art/shared/verify_base.py -- ../art/skull_buggy/skull_buggy_layout.json ../art/skull_buggy/skull_buggy.blend` | PASS, 107702 triangles of 200000, with the wheel motion checks |
| `blender -b --factory-startup -P ../art/skull_buggy/build_skull_buggy.py -- --finishes=<folder>` | front, side and three-quarter views of each finish, `buggy-*` in `workspace/2026-12-25_scrap-arena/captures/` |

The Godot 4.8 headless editor import of the models ran and printed no error
(`godot --headless --path . --editor --quit`, from `game/`).

## Not done

- A render of the arm lowered. Its poses were checked for crossing surfaces
  only (the forearm and blade turned about the elbow, straight ahead and at a
  quarter turn): at the elbow's limit, 215 degrees, the blade's lower edge is
  1.42 m high and it crosses nothing; straight ahead, lower than that it cuts
  into the head. Other turns of the foot were not checked.
- No driver is seen: the cab is closed.
- The game does not load this base.
