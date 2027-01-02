# Locomotive vehicle: model evidence (#77)

**Status:** cut into cubes, verified and rendered in three finishes; awaiting
QA and the owner's judgement of the model.

## Choices

The owner's, in Mira's chat:

- the shape study was to be cut into cubes;
- the colours are Scavenger ochre and red primer. The issue's title says yellow
  and blue; this choice is later.

Cutting it changed the shape study: the front wheels sit 50 cm further back,
the boards are 18 cm and the boiler 5 cm higher, and the drums are smaller.

The design is original and copies no reference.

## What is built

`art/locomotive/build_locomotive.py`:

- `loco_wheel`, drawn six times, the right ones turned half round;
- `loco_chassis` (body): frame, axles, wedge pilot, boards and pistons, with
  the `rear` port;
- `loco_boiler` (body): boiler, smokebox, chimney, domes and pipes, round the
  core cubes;
- `loco_cab` (body): arched cab and coal bunker, with the `roof` port;
- `loco_gun`: the turret and cannon on the cab's roof.

The models and the `.blend` are outside Git, in the
[asset store](../../../docs/asset-store/README.md). Nothing is put in the
game's folders while Godot is frozen.

## Checks run

From `projects/scrap-arena/`, Blender 5.3.

| Command | Result |
| --- | --- |
| `blender -b --factory-startup -P art/locomotive/build_locomotive.py` | builds; one anchor of `loco_chassis` is left out where it falls in a keep-clear volume (`roof_0_3_5_+y`) |
| `blender -b --factory-startup -P art/shared/verify_base.py -- art/locomotive/locomotive_layout.json art/locomotive/locomotive.blend` | PASS, 165434 triangles of 200000, with the wheel motion checks |

Each hub is at the centre of its wheel's cubes: the layout's wheel cells are one
wide, three high and three long, and their centres are the hubs' positions
(x ±1.25, y 0.75, z -2.25, 1.25 and 2.75). The motion check finds each axle end
on the hub's axis.

## Renders

In `art/locomotive/renders/`, from the asset store:
`locomotive-<finish>-<view>.png`, the views `front`, `side` and `rear`. They
show the model before the cut.

| Finish | Look |
| --- | --- |
| `l1` | scrap: rust, chipped paint, panels recovered from another machine in grey-green |
| `l2` | lightly worn: chips, some rust and dust (the issue calls L2 clean industrial) |
| `l3` | painted, nearly clean |

They were made with a render script and a draft render preset that are not in
the repository, so the command runs only where both are:

```
blender -b --factory-startup -P render.py -- <l1|scav|l3> front,side,rear 96 100
```

`scav` is the `l2` finish. The cel-wasteland renderer of the earlier vehicles is
not used: cel shading was dropped (#404).

## Not done

- The game does not load this base, and no Godot import was run: Godot is
  frozen (#399).
- The wheels were checked turning and rising; the cannon's turning was not
  checked, and the base declares no joint for it.
- No driver is seen in the cab.
