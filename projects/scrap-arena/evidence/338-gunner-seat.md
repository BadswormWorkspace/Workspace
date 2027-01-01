# The gunner's seat (#338)

Designed in `docs/scrap-arena/first-person-design.md` (#327, pull request #330),
approved by the owner on 2027-01-01. The driver's cabin is not part of it.

The checks were run headless, at a fixed 60 frames a second; the captures are of
the game in a window, 1280 x 720 (`tests/capture_gunner_seat.gd`). **Still open:**
the owner's trial. No frame times were taken.

**V** goes to the seat and back. What the seat is like:

| | |
|---|---|
| ![From the vehicle's seat: an enemy warning, its arrow above, an arc for a hit from the right](../../../workspace/2026-12-25_scrap-arena/captures/gunner-vehicle-seat-enemy.png) | ![From the tank's seat, the hull turned to the left: the chevron shows the nose](../../../workspace/2026-12-25_scrap-arena/captures/gunner-tank-seat-hull-turned.png) |
| ![Looking 25 degrees down from the tank, the gun beside the crosshair](../../../workspace/2026-12-25_scrap-arena/captures/gunner-tank-seat-down.png) | ![Looking round: the head turns, the cabin's edges stay with the gun](../../../workspace/2026-12-25_scrap-arena/captures/gunner-vehicle-seat-looking-round.png) |

## The design's checks

In `tests/test_gunner_seat.gd`, but for the nose and the hits, which are in
`tests/test_fight_marks.gd`.

| The design asks | Result |
|---|---|
| At ten places of the district V moves the crosshair's point by less than 0.1 m | holds both ways, looking eight ways and at 0, 8 and 16 deg down, on every point both views see |
| Nothing of the machine within 24 px of the crosshair down to 25 deg | holds for the vehicle, the tank, and the M1 arena's starter and strider, **from 1 m over the machine, not 0.75 m** (below) |
| The eye is never in a cube or a wall | holds driving along the western containers, under a deck half a metre over the machine and through a gate, for the vehicle and the tank; and for a narrow machine beside a wall, where the eye comes in |
| The same shots do the same damage in both views | one shot of the vehicle's gun at the M1 arena's dummy, same point: 10 and 10 |
| With the turret off the eye has not moved and the edges are gone | holds, also after going behind and back |
| The edges stay in the outer 15% at 16:9 and 21:9 and cover no part of the HUD | holds, also during a kick and a shake; the HUD is drawn over them |
| Every warned attack has its arrow, the enemy ahead, beside or behind | holds from the warning's first frame |

The bridge and the gate of the design's driving check are boxes put in the
district for the check.

To see that the checks can fail, the code was broken in thirteen ways, one at a
time (no new aim on V, walls ignored, edges left without the turret, full shake,
and so on). Eleven were caught at once. Two were not, because the check looked in
the wrong place: V was pressed in the debug hangar's editor and not in its test
drive, and the camera's distance was read a step late. Both checks were corrected
and now catch them.

## What differs from the design, or was left to the build

- **The eye is 1 m over the machine, not 0.75 m.** From 0.75 m the tank keeps the
  24 px clear to 23 deg only; from 1 m to 31 (vehicle: 26 and 29), with the turret
  on the aim and the hull turned any way.
- **While the turret is still turning to the aim its barrel can cross the
  crosshair**, from either height. The shots go where the crosshair is all the
  same.
- **The cabin's edges are four plain bars** made in code, in the colour of the
  turret, until the art side has a model. They take 3% of the screen on each side:
  at 6 to 7% the lower one covered part of the gun.
- **A machine too narrow for the eye to be 1 m aside** has it nearer when a wall is
  there.
- **The choice is kept in a file of its own**, `user://view.cfg`. The design says
  "with the unlocks", which are not kept in a file yet. Checks, benches and
  captures neither read nor write it.
- **The machine's own rams show no arc.** Its own shell does, when the blast
  reaches it.
- **The line that names a part stopped or lost** is not here: lena builds it in the
  fight's HUD panel (#331).
- The keys' line says `V view`. Longer, it went under the sound button at 1280
  pixels.

## For the owner's trial

The design's questions: can you fight a whole wave in it; do you know which part
you have lost (not before the line above is there); do you know where the nose
points; is it comfortable after ten minutes; when would you use it. And then: is
the driver's cabin worth building?
