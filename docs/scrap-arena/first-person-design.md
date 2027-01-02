# Scrap Arena: playing in first person

Design for issue #327, 2026-12-31, by nora-game-designer. **Approved by the
owner** on 2027-01-01, with one change: the gunner's seat is built, and whether
to build the driver's cabin is decided after trying it. The build of the
gunner's seat is #338.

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

This is the whole design, both seats. The first build has the gunner's seat only.

In a fight the player presses **V** and sits in the gunner's seat: the gun at
the right, the edges of a small cabin around the view, both turning with the
aim. V again, and they are in the driver's cabin, looking through its windows. V
once more goes back behind the machine, the view the game starts with. The
mouse, the crosshair and the shots are the same in all three. From the gunner's
seat they see more precisely where the gun is about to fire; from both they lose
the sight of their own machine and of what is behind it.

## What changes and what does not

| | Third person | First person |
|---|---|---|
| Damage, speed, arcs, reach | | the same: a view is never an advantage in the numbers |
| Crosshair | the point under it | the same point, before and after V |
| Mouse, view limits | 55° down, 25° up, more under a structure (data) | the same |
| Driving | the keys as today; the view does not turn with the hull | the same |
| Looking round (right button, #325) | the aim stays on its point | the same |
| Own machine | whole | from the gunner's seat the gun and the nose; from the cabin its inside and the bonnet |
| Walls behind and beside | the camera has to keep out of them | no problem: the eye is inside the machine's own footprint |

Workshop, debug hangar and the overworld do not have it. When the player's
machine is destroyed, the view goes back behind it, so that the end is seen.

## Two seats

**The owner's choice.** Offered the eye on top of the machine beside the gun (A)
or inside the cabin (B), the owner first answered the producer "dentro la
cabina, accanto al cannone". On today's machines the two are apart: the
vehicle's gun is on the roof, above the cabin, and the tank has a turret and no
cabin. Told so in nora-game-designer's chat, on 2026-12-31, the owner chose
"Posto del cannoniere", in the turret with the gun at the right and the edges of
a small cabin around the view; and then wrote "A e B, si puo' cambiare". Read
as: both places are there, and the player changes between them.

**V goes round:** behind the machine, gunner's seat, driver's cabin, behind. A
machine without a cabin skips it: the tank has only the gunner's seat. Until the
owner decides on the cabin, no machine has one.

### The gunner's seat

One rule for every machine, whatever it is built from:

- over the axis the gun's turret turns on, or over the core if there is none;
- **1 m to the left** of it as the player looks, and **1 m above** the machine's
  highest cube (first values; 0.75 m until the build of #338, see below);
- set when the wave starts, and it stays there. If the turret comes off, the
  player sees it go, the cabin's edges go with it, and the view stays: losing a
  part never costs the sight.

**The cabin's edges** are one new model, the same for every machine, in the
machine's colour:

- two posts, a lower edge and a roof edge, all within the outer 15% of the
  screen (first value). Nothing crosses the middle, and nothing covers the gun
  or the HUD;
- they turn with the aim. Looking round with the right button, the head turns
  and they stay, so the player always knows where the gun is;
- they are drawn in first person only. They are no module: they take no hits,
  weigh nothing, and nobody else sees them.

**Why beside and not above the gun** (worked out from the modules' cubes, taken
as full boxes: `python projects/scrap-arena/evidence/first-person-327/eye.py`):

| | Eye at | The crosshair is clear of the own machine down to | Nearest ground under the crosshair |
|---|---|---|---|
| Vehicle, above the gun | 4.5 m | 22° | 11 m |
| **Vehicle, beside it** | 4.5 m | 40° (33° with the hull turned) | 5.4 m (6.9 m) |
| Tank, above the gun | 4 m | 19° | 12 m |
| **Tank, beside it** | 4 m | 34° | 5.9 m |

Above the gun, the barrel would cover any target on the ground nearer than about
12 m. Beside it, the gun is where a shooter's gun usually is on the screen.

**Why 1 m and not 0.75 m** (#338, ilan-gameplay-programmer). The table is about
the middle of the crosshair; the check below asks for 24 px round it, down to
25°. From 0.75 m the tank keeps them clear to 23° only, from 1 m to 31° (vehicle:
26° and 29°, with the hull turned any way). While the turret is still on its way
to the aim, its barrel can pass in front of the crosshair from either height.

- **Nothing of the machine is hidden** but what the edges cover. The gun, the
  ram and the armour in view are the real ones: when a cube goes, the player
  sees the hole.
- Under something low, the eye comes down to stay clear of it, as the camera
  does today.
- Looking further down than the table says, the machine is in the way, as it is
  in third person.

### The driver's cabin

- **The eye** is where a driver sits: 0.6 m left of the middle and 2.25 m from
  the ground in the vehicle (first values), looking through the windows.
- **The cabin does not turn with the aim.** The view does, as everywhere, so to
  aim aside is to look out of the side window. The gun on the roof is hardly
  seen.
- **It sees less, and that is its price.** Straight ahead the bonnet hides what
  is more than 5° below level, so the ground nearer than about 26 m; and the
  roof hides what is more than 14° above it (worked out, same script). A pillar,
  a tank from 20 m on: yes. An upper floor or a target under the nose: from the
  other seat. The aim still passes through the cabin, so shooting blind is
  possible.
- **It needs an inside.** The vehicle's cabin gets a second model, cut into the
  same cubes as the outside, so that a hole shot in it lets the light in. It is
  drawn in this view only, in place of the outside.
- **If the cabin comes off or is destroyed,** the view goes to the gunner's
  seat.

**It is not built yet.** The gunner's seat needs one simple model and works on
every machine; the cabin needs its inside and shows less. The owner decides on it
after trying the gunner's seat. Until then no machine has a cabin to sit in, so V
goes between two views: behind the machine and the gunner's seat.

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
- The model of the gunner's edges, for the art side; the inside of the vehicle's
  cabin only if the owner wants the cabin. The view can be built and tried
  without either.
- `CameraRig` with one more place for the camera, no spring arm in it; `V` as
  an action, free today (data, `input_actions.gd`).
- The three HUD marks above. `stopped` needs the incapacitated state (#289);
  until then only `lost` is shown.

## How it is checked

**On the build, without a person**

- Going round with V at ten places of the district: the point under the
  crosshair moves by less than 0.1 m on what all the views can see.
- From the gunner's seat of every machine the player can choose, with the turret
  on the aim and the hull turned any way: nothing of the machine within 24 px of the crosshair down to
  25° below level.
- Driving along walls, under the bridge and through a gate: the eye is never
  inside a cube or a wall.
- The same bot, with the same shots, does the same damage in both views.
- With the turret off, the gunner's eye has not moved and the edges are gone.
  With the cabin off, V skips it, and a player who was in it is in the gunner's
  seat.
- In the cabin, a cube shot off it leaves a hole seen from inside.
- In captures at 16:9 and 21:9 the edges stay in the outer 15% and cover no part
  of the HUD.
- From the start of every warned attack its arrow is on the screen, with the
  enemy ahead, beside and behind.

**With a person**

| Question | Passes when |
|---|---|
| Can they fight a whole wave in it? | they finish wave 1 without going back to third person because they are lost |
| Do they know what they have lost? | asked in the fight, they say which part is gone |
| Do they know where the nose points? | they ram on purpose, and hit |
| Is it comfortable? | after ten minutes they report no sickness; if they do, shake and kick go first |
| Is it worth it? | they say when they would use each seat, and nobody is stuck in the cabin without knowing how to leave |

## Not in this design

- Hands, instruments, a driver who is seen.
- Glass that cracks, or gunner's edges that take damage.
- A driver's place on the tank.
- Zoom or a gun sight.
- A view for each gun, or a camera on a drone.

## From the first build

The gunner's seat was built once, on the branch of pull request #362 (#338, ilan-gameplay-programmer).
**That build is not merged and the owner has not tried it.** The corrected height of the eye and the rule
for the clear aim are above. The rest of what the build settled, or did differently, is here, so that
whoever builds it again does not have to find it again. Every number is a first value.

| What | The design above | The first build |
|---|---|---|
| Where the choice of view is kept | with the unlocks | in a settings file of its own |
| Under something low, beside a wall | the eye comes down | a ceiling brings the eye down, a wall brings it in |
| Steps of the ground | smoothed | the eye lags by 0.5 m at most |
| Hits from the same side | not said | within 40° they are one arc; the machine's own rams show none |
| The cabin's edges | one model | four plain bars made in code, 3% of the screen on each side, until there is a model |
| A warned attack in the gunner's seat | always an arrow | the arrow also for an enemy in view |

Not in that build: the line that names a part stopped or lost (#356), and the driver's cabin.

## In Unreal

The gunner's seat is written again for the Unreal demo (#338, dante), not played yet. The demo offers
the player the vehicle only, **not the tank**. The key is `Q`, which the owner chose later in place of the
`V` above (#468, `input-and-hud-design.md`).

**Open: the tank is clear down to 17° only, not 31°.** The check above asks for 25° on every machine the
player can choose. The 31° were measured with the turret facing the way the player looks. In the game it
turns to the point under the crosshair, and on near ground that brings its long barrel across, towards the
eye's side. Measured both ways by `projects/scrap-arena/unreal-lab/rules-test/gunner-seat.cpp`: 31° and
17°. The vehicle has 29° both ways. That test holds the tank to 17° for as long as nobody can choose it.
Before the player is offered a tank, the owner decides: another place for the eye, or a lower figure for
that machine.

## The owner's approval

On 2027-01-01, in the partner's chat, after a summary of this design in four
points (the words are in #329). Asked "Approvi la prima persona?", the owner
chose "A: sì, e la cabina si decide dopo aver provato il posto del cannoniere",
which the partner had advised.

Still to ask, once the gunner's seat has been tried: is the driver's cabin worth
building? The checks above that name the cabin wait for that answer.
