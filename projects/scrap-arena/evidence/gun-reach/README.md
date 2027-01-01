# Gun reach and tilt, captures of the build (#351)

Native captures of the game (Godot 4.8), district level, enemies off,
2027-01-01, 1600x900, on the code of branch `351-gun-reach`. Made by
[`capture_reach.gd`](capture_reach.gd), which turns the view and aims the gun
itself to reach each state; no person played.

| Capture | State |
|---|---|
| `01-tank-level` | the aim within reach: the usual crosshair |
| `02-tank-too-low` | the struck circle and "Too low for your gun" |
| `03-tank-too-high` | the struck circle and "Too high for your gun" |
| `04-vehicle-too-low` | the same warning on the vehicle |
| `05-tank-side-up` | the tank's gun at its highest, from the side |
| `06-tank-side-down` | the tank's gun at its lowest |
| `07-vehicle-side-up` | the vehicle's gun aimed high |
| `08-vehicle-side-down` | the vehicle's gun at its lowest |

The side views are from a camera put there for the capture, with the HUD hidden.

Seen in them:

- The mark and the words read over the ground, the sky and the robot.
- The tank's barrel does not enter the turret at either limit. At the lowest, a
  small gap opens between the gun's mantlet and the turret face.
- The vehicle's gun tilts 1 m ahead of its back end: aimed at its lowest, the
  box at the back rises well above the turret and reads as lifted off it.
- From behind the robot the tank's tilt is hardly visible: the turret hides the
  barrel.

Not shown: the gun moving, 1280x720, and nothing here says how it feels to aim.
