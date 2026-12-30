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

#### The other wheeled vehicles

The axle check needs a base to declare its axle parts (`axles` in `WHEELED`);
only the truck does. The others were compared by hand. Wheel z is the middle of
the wheel's cubes, from each `art/<base>/<base>_layout.json`; axle z is read in
the build script.

| Vehicle | Axle z, and where | Wheel z | Axle check |
| --- | --- | --- | --- |
| `spiked_coupe` | -2.0 and +2.0: `FRONT_Z`, `REAR_Z`, `build_spiked_coupe.py` lines 54 and 152-153 | -2.0, +2.0 | Not declared; cannot pass as modelled, see below |
| `r03` | -1.5 and +1.5: the hubs the links are built on, `build_r03.py` lines 102-103, 761 and 1197 | -1.5, +1.5 | Does not run: no axle parts declared |
| `r07` | -2.25, +0.75 and +2.25: `HUB`, `MIDDLE_Z`, `REAR_Z`, `build_r07.py` lines 88-92 | -2.25, +0.75, +2.25 | Does not run: no axle parts declared |
| First vehicle (`vehicle`) | -1.75 and +1.75: `WHEEL_CENTRE`, `WHEELBASE`, `build_vehicle.py` lines 68-72 and 470-472 | -1.75, +1.75 | Does not run: no axle parts declared, and the base is not in `WHEELED` |

`spiked_coupe` draws each axle as one cylinder across the car. With its axles
declared as the truck's (in memory only, nothing committed), `verify` passes the
right wheels, 0.000 m from the hub's axis, and fails the left ones with "0 axle
ends near it": the check finds one end per piece of a part, the one farthest
from the middle, so a one-piece axle has only one. That is a limit of how the
check reads the part, not a misplaced axle: the source sets the same z for axle
and wheels. Running the check there needs two half shafts, as on the truck.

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
