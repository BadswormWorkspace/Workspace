# Scrap Arena: playing in first person

Design for issue #327, 2026-12-31, by nora-game-designer. A **proposal**: one
choice is still the owner's (at the end), and the build is a later issue, which
starts only when the owner has approved this.

Marks: **owner** (decided by the owner, cited), **data** (read from the game),
**worked out** (arithmetic on data), **first value** (the game designer's call,
changed by the play test).

## What the owner asked

In lena's chat, on 2026-12-31: "e la possibilità da giocare in prima persona".
In the partner's chat, asked to confirm it "come scelta in più, dopo la
telecamera centrale": "s i" (#329). So the view from behind stays the main one,
and first person is built after the centred camera (#326). Confirmed in the
producer's chat the same day ("si e si"). The other two requests of that
message, a camera in the middle and looking round without moving the aim, are
lena's design (#325, `camera-view-design.md`).

## In one paragraph

In a fight the player presses **V** and looks out from the top of the machine,
beside the gun, instead of from behind it. The same mouse, the same crosshair,
the same shots. They see more precisely where the gun is about to fire, and they
lose the sight of their own machine and of what is behind it. V again goes back.
Third person stays the view the game starts with.

## What changes and what does not

| | Third person | First person |
|---|---|---|
| Damage, speed, arcs, reach | | the same: a view is never an advantage in the numbers |
| Crosshair | the point under it | the same point, before and after V |
| Mouse, view limits | 55° down, 25° up, more under a structure (data) | the same |
| Driving | the keys as today; the view does not turn with the hull | the same |
| Looking round (right button, #325) | the aim stays on its point | the same |
| Own machine | whole | the gun at the right of the view, the nose when looking down |
| Walls behind and beside | the camera has to keep out of them | no problem: the eye is inside the machine's own footprint |

Workshop, debug hangar and the overworld do not have it. When the player's
machine is destroyed, the view goes back behind it, so that the end is seen.

## Where the eye is

**On top of the machine, beside the gun** (recommended; the owner's choice, at
the end). One rule for every machine, whatever it is built from:

- over the axis the gun's turret turns on, or over the core if there is none;
- **1 m to the left** of it as the player looks, and **0.75 m above** the
  machine's highest cube (first values);
- set when the wave starts, and it stays there. If the turret comes off, the
  player sees it go and keeps the same view: losing a part never costs the
  sight.

Why beside and not above the gun (worked out from the modules' cubes, taken as
full boxes: `python projects/scrap-arena/evidence/first-person-327/eye.py`):

| | Eye at | The crosshair is clear of the own machine down to | Nearest ground under the crosshair |
|---|---|---|---|
| Vehicle, above the gun | 4.25 m | 17° | 14 m |
| **Vehicle, beside it** | 4.25 m | 37° (30° with the hull turned) | 5.6 m (7.4 m) |
| Tank, above the gun | 3.75 m | 16° | 13 m |
| **Tank, beside it** | 3.75 m | 27° | 7.4 m |

Above the gun, the barrel would cover any target on the ground nearer than about
14 m. Beside it, the gun is where a shooter's gun usually is on the screen.

- **Nothing of the machine is hidden.** The gun, the ram and the armour in view
  are the real ones: when a cube goes, the player sees the hole.
- Under something low, the eye comes down to stay clear of it, as the camera
  does today.
- Looking further down than the table says, the machine is in the way, as it is
  in third person.

## How it feels

- **The view stays level and does not bob.** It follows the machine's place, not
  its tilt, and small steps are smoothed.
- **Shake and kick at half strength** (first value): the same jolt is stronger
  when the whole view is the machine.
- **V changes at once,** with no flight of the camera through the machine. The
  choice is kept, with the unlocks, for the next time the game starts.
- The width of the view is the same as today, 70° in height (data).

## What the player no longer sees, and what replaces it

| Lost | Replaced by |
|---|---|
| What is behind | the arrows of the threat indicator, as today for everything out of view |
| A warning drawn on the ground close to the machine | the arrow of the threat indicator for every attack that warns, always, with the enemy in view or not |
| Which way the nose points while looking aside | a small open chevron near the crosshair, at the angle of the nose, only when it is more than 15° off the aim |
| Where a hit came from | an arc near the crosshair, on that side, for 1 s; at most three at once |
| Which part was damaged or lost | a line in the fight's HUD panel: `Heavy cannon stopped`, for as long as it is, or `Wheel lost`, for 4 s |

The last three help in third person too, and are drawn there as well: one HUD,
not two. Their look and words are lena's, with sizes and colours in the review
of pull request #330; the numbers are first values. The three differ by shape
from each other and from the threat arrows, never by colour alone.

## What the build needs

- **#326 first:** the free view gives the camera angles of its own, and first
  person uses the same.
- `CameraRig` with a second place for the camera, no spring arm in it; `V` as an
  action, free today (data, `input_actions.gd`).
- The three HUD marks above. `stopped` needs the incapacitated state (#289);
  until then only `lost` is shown.

## How it is checked

**On the build, without a person**

- Pressing V twice at ten places of the district: the point under the crosshair
  moves by less than 0.1 m on what both views can see.
- On every machine the player can choose, with the turret turned any way:
  nothing of the machine within 24 px of the crosshair down to 25° below level.
- Driving along walls, under the bridge and through a gate: the eye is never
  inside a cube or a wall.
- The same bot, with the same shots, does the same damage in both views.
- With the turret off, the eye has not moved.
- From the start of every warned attack its arrow is on the screen, with the
  enemy ahead, beside and behind.

**With a person**

| Question | Passes when |
|---|---|
| Can they fight a whole wave in it? | they finish wave 1 without going back to third person because they are lost |
| Do they know what they have lost? | asked in the fight, they say which part is gone |
| Do they know where the nose points? | they ram on purpose, and hit |
| Is it comfortable? | after ten minutes they report no sickness; if they do, shake and kick go first |
| Is it worth it? | they say when they would use it |

## Not in this design

- A cockpit to look around in, hands, instruments.
- Zoom or a gun sight.
- A view for each gun, or a camera on a drone.

## For the owner: where is the eye?

- **A. On top of the machine, beside the gun (recommended).** The widest view,
  the gun always on the screen. It works on any machine the player builds, with
  no new model.
- **B. Inside the cabin, looking through its windows.** It feels more like
  sitting in the machine. The view is narrower, the gun on the roof is not seen,
  each machine needs a cabin with an inside to be modelled, and a machine
  without a cabin needs another rule. The tank has none.
