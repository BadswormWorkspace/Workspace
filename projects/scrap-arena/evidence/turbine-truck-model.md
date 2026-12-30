# Turbine truck: model evidence (#114)

**Status:** model built and verified; the owner approved the look ("si mi piace", in mira's chat, 2026-12-30).

The design is original. It starts from the owner's reference picture of a tall
war truck with a turbine on its roof and copies none of it; the picture is not
in the repository.

## What is built

`art/turbine_truck/build_turbine_truck.py`, types `turbine_chassis`,
`turbine_cab`, `turbine_hold`, `turbine_wheel` (drawn four times) and
`turbine_battery` (two cannons and a radial turbine on the cab's roof).

## Wheels

The game turns a wheel about the middle of its cubes
(`RobotModule.footprint_center`), which falls on multiples of 0.25 m. The hub
stands there, at 0.75 m, and the tyre's radius is 0.75 m. The look approved
above had a radius of 0.85 m; the owner accepted the smaller wheel ("si", in
mira's chat, 2026-12-30).

The wheel checks pass with parts of the chassis (axles, lockers, bumper, tail
chains) inside the wheels' keep-clear cylinders, listed and not failed; none of
them crosses a moving tyre.

### Rear axle (#130)

The merged model drew the rear axle, springs and mudguards at z +1.75 while the
rear wheels stood at +2.0, their cubes' middle. They are at +2.0 now. The axle
is two half shafts, listed as linkage, and `art/shared/motion_checks.py` fails
a wheel whose axle end stands more than 0.01 m off the hub's axis: with the old
value it reports 0.250 m on both rear wheels. The linkage-gap check alone did
not catch it, because a misplaced end still lies inside the wheel.

The check needs a base to name its axle parts (`axles` in `WHEELED`); only the
truck does. R03, R07 and the first vehicle were read for the same defect in
their sources and layouts: their hubs stand at their wheels' cubes' middle.

The owner approved the truck with the moved mudguards ("si al camion", in mira's
chat, 2026-12-30).

## The middle

The owner saw through the truck between cab and boiler body and under both.
Lockers and a drum behind the cab, boxes under the boiler body and the engine's
lower block now close it, outside the core's cells; the owner approved the
result ("si la versione dopo va bene", in mira's chat, 2026-12-30).

## Checks run

| Command | Result |
| --- | --- |
| `art/shared/verify_base.py` on the layout | PASS, 157712 triangles of 200000; the base is listed in `WHEELED`, so it includes steering to 34 degrees and 0.15 m of travel |
| Headless Godot editor import of `game/` | exit 0, no line with "error" |
| `blender -b --factory-startup -P ../art/turbine_truck/build_turbine_truck.py -- --finishes=<folder>`, from `game/` | captures `turbine-{l1-scrap,l2-war,l3-painted}-*`, copied to `workspace/2026-12-25_scrap-arena/captures/` |

## Not checked

- The battery's traverse: it is fixed, with no pivot.
- How it drives: the game does not load this base.
