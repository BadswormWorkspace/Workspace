# The centred camera, and looking round (#326)

Designed in `docs/scrap-arena/camera-view-design.md` (#325, pull request #328).
The owner approved it in ilan-gameplay-programmer's chat on 2027-01-01:
«telecamera centrale (#328= facciamola».

The checks were run headless, at a fixed 60 frames a second; the captures are of
the game in a window, 1280 x 720. **Still open:** the owner's trial.

## The camera in the middle

- It sat 1.8 m to the right; it sits at 0 now, and its pivot stands 1.4 m over
  the robot's top, at least 3 m over the ground. The design's first value, 1 m,
  was too little: the tank's cubes came within 12 px of the crosshair.
- Nearest cube to the crosshair at the starting 15 deg down, at 720 lines, over
  twelve headings of the hull and twelve of the turret (the design asks 24 px):
  the tank 29 px, the vehicle 37, the starter 56, the strider 76. These are
  the cubes. In the captures of all four, with the hull ahead and turned, the
  models stay below the crosshair too: the height stays.
- **Under a ceiling the pivot comes down,** as far as the robot's top. The
  design does not say so, but the vehicle's pivot is now at 4.9 m and the
  workshop's deck at 4.5 m: without it, #282 would be back. The view under a
  deck is then as near to the robot as it was.
- **Up under a structure the view stops at 60 deg,** not 65. From the higher
  pivot, at 65 deg the vehicle's gun refused the shot at the water tower's tank;
  at 60 it fires from every place tried.

| | |
|---|---|
| ![The tank at the starting pitch](../../../workspace/2026-12-25_scrap-arena/captures/centred-camera-tank-ahead.png) | ![The vehicle at the starting pitch](../../../workspace/2026-12-25_scrap-arena/captures/centred-camera-vehicle-ahead.png) |
| ![Looking 25 degrees to the side, the crosshair on its point](../../../workspace/2026-12-25_scrap-arena/captures/centred-camera-vehicle-looking-round.png) | ![Looking back, the arrow to the point at the left edge](../../../workspace/2026-12-25_scrap-arena/captures/centred-camera-vehicle-point-behind.png) |

## Looking round

Holding the right mouse button, in `test_centred_camera.gd`:

- the view turns half round, the aim point stays within 0.001 m, the yaw that
  the robot drives and aims by does not change, and the gun fires at the point;
- a walker with W held goes on the same way, without turning;
- the crosshair is drawn on the point, or as a crosshair with an open arrowhead
  32 px from the edge when the point is out of view: off the lines of text at
  the top, and off any control put in `keep_off`;
- released, the view is back behind the aim in 0.15 s, with the crosshair on the
  same point, also after driving on meanwhile (4.9 m: 4.5 px off while the
  vehicle was still moving);
- a new robot, as after the workshop, starts with the view behind it.

What the mouse does during those 0.15 s counts once they are over. While the
aim is held it is on a place, not on an enemy, so the line and the ring of the
aimed enemy go out after their usual 2 s.

## What changes for the player

- **Under a low deck the robot covers the crosshair when the view looks down:**
  in the workshop, 4.5 m high, from about 4 deg down with the vehicle and 8 deg
  with the tank (in the open, from between 20 and 30 deg). Looking level it is
  clear. The camera has no room to go higher there, and from the side, as it was,
  it saw past the robot. The shots go where the crosshair is all the same.

  ![The vehicle under the workshop's deck, 15 degrees down](../../../workspace/2026-12-25_scrap-arena/captures/centred-camera-vehicle-under-deck.png)
- **Above about 40 deg up the robot covers the crosshair.** The camera is behind
  it and lower than it, and in the middle that cannot be helped. The view goes
  there only under a structure.
- **By a deck's edge the camera can still jump** when the arm meets the slab. It
  did before as well. With the vehicle just past a deck 4.5 m up and the view
  going up and down, the largest drop in one step was 3.1 m before and is 4.0 m
  now, in other places. Not touched here.
- **Looking level with a deck behind,** the camera stands 2.2 to 3 m from the
  robot, where it stood at 4 m: the higher pivot has the slab in its way.

## Checks

- `test_centred_camera.gd` is new. On the code before, 18 of its checks failed.
- `test_camera_near_walls.gd` passes. Its check at a deck's edge rested on the
  camera being to the side; it now uses a deck 5.5 m up, where the drop in a step
  is 0.06 m, and 0.29 m without the protection it checks.
- `test_stage2c.gd` has the new heights, and the two tests of the hint its new
  words.
- The whole suite passes, 56 files of 56.
