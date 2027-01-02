# Locomotive vehicle: model evidence (#77)

**Status:** cut into cubes, verified and rendered in three finishes; awaiting
QA and the owner's judgement of the model.

## Choices

The owner's, in Mira's chat:

- the shape study was to be cut into cubes;
- the colours are Scavenger ochre and red primer. The issue's title says yellow
  and blue; this choice is later. L1 and L3 carry them; L2 is the clean
  industrial grey the issue asks for.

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
| `blender -b --factory-startup -P art/shared/verify_base.py -- art/locomotive/locomotive_layout.json art/locomotive/locomotive.blend` | PASS, 165254 triangles of 200000, with the wheel motion checks |

Each hub is at the centre of its wheel's cubes: the layout's wheel cells are one
wide, three high and three long, and their centres are the hubs' positions
(x ±1.25, y 0.75, z -2.25, 1.25 and 2.75). The motion check finds each axle end
on the hub's axis.

## Renders

In `art/locomotive/renders/`, from the asset store:
`locomotive-<finish>-<view>.png`, the views `front`, `side` and `rear`. The
machine in them is put together from the cube models by the layout, so they
show what was verified; for the pictures the faces the cut leaves inside it are
removed and the seams welded.

| Finish | Look |
| --- | --- |
| `l1` | scrap: rust, chipped paint, panels recovered from another machine in grey-green |
| `l2` | clean industrial: the preset's greys for a machine kept in order, no rust and no chips |
| `l3` | painted: ochre and red primer, nearly clean |

From `projects/scrap-arena/`:

```
blender -b --factory-startup -P art/locomotive/render_finishes.py -- <preset folder> art/locomotive/renders
```

The preset folder holds the studio's render preset, a draft that is not in the
repository: without it the command does not run. The cel-wasteland renderer of
the earlier vehicles is not used, since cel shading was dropped (#404).

## Surfaces on cube boundaries

A surface lying where two cubes of one type meet is cut into both. The front
buffer beam showed it as dark patches, and its face now stands 1 cm inside its
cubes. Other surfaces are still on such a boundary, among them the cab's lower
walls, the chassis stands, pistons and drum hoops; nothing of it was seen in
these views.

## Not done

- The game does not load this base, and no Godot import was run: Godot is
  frozen (#399).
- The wheels were checked turning and rising; the cannon's turning was not
  checked, and the base declares no joint for it.
- No driver is seen in the cab.
