# Scrap Arena: how a stopped part and a warning look

Issue #215, astra, 2027-01-01. It goes with the [Art Bible](art-bible.md#damage) and with the
plan of the move to Unreal (#430), which wants both settled before its stage 5, the enemies.
**All of it is [Proposed]**, on paper: no picture was made, and the owner chooses on pictures. It
changes no rule, no threshold and no timing. lena's and teo-audio-vfx's remarks on #440 are in it.
A fictional game: parts are blocks on a grid.

## The problem

Without the cel shading, two things the player must read at once have lost their sign.

- **A stopped part.** Under 60% of its cubes a part stops: it does nothing, but it is still
  there (#289). Under 25% it is lost and falls off. In the Godot game a stopped part only gets
  darker, to a bit more than half its brightness. In realistic light that looks like shade.
- **A warning.** An enemy about to fire shows an orange line that starts almost clear and
  becomes solid and wider when its aim is locked, 1.2 s in all. In full sun an almost clear
  line on a pale ground is not seen.

## What must be told apart

| State | What the player asks | Said by |
| --- | --- | --- |
| Whole | | nothing added |
| Hit, still works | how much is left? | missing cubes, pale broken faces |
| **Stopped** | **must I still fear it, or still count on it?** | **the signs below** |
| Lost | what fell? | the part is not there |
| About to attack | where, and when? | the line |

A part that is badly hit and works, and one that has stopped, can be one cube apart. Missing
cubes alone cannot tell them: a stopped part needs a sign of its own.

## A stopped part

Three signs together, so that one is always seen. None is a colour.

| Sign | What is seen | Best at |
| --- | --- | --- |
| **1. Smoke** | one thin, steady, dark thread that rises from the part | 25 and 54 m |
| **2. Something hangs** | a cover, a hose or a strap hangs open from the skin of the part | 10 m, and for the outline |
| **3. Its lamp is out** | every part that does something has one small steady lamp; on a stopped part the glass is dark | 10 m |

- **No flames and no sparks on a stopped part.** Fire is orange, like the warning, and a stopped
  gun is no longer a danger. The Art Bible proposes an open flame for a damaged Scavenger: it would
  stay for a machine that is dead, and its table changes if this page is accepted.
- **The part stays where it is.** See [the pose](#the-pose-and-why-not-yet).
- **The thread is thin** and starts at the part, so that one sees which. First values by teo: at
  least 0.25 m wide where it leaves the part, opening to 0.5 m, 1.5 m high, a few puffs that climb
  slowly. Thinner, it is under two pixels at 54 m. At most two on one machine, on the parts that
  matter most: weapon, then what moves it. silas's budget (#219) decides whether even that can be
  afforded.
- **Dark smoke is lost on a dark ground** or in the shade: there signs 2 and 3 are left, and the
  test looks at it.
- **Not a fire, and not a wreck.** A part that burns has flames and thin, low smoke
  ([chains](chains-and-materials-design.md)); a stopped one has no flame. A dead machine does not
  smoke today; if it will, one broad column from the whole body.
- **The player's own smoke,** from the gunner's seat, stays at least 24 pixels from the crosshair,
  as everything of the machine does there, and does not cover the arc of a hit.
- **By faction,** only in the hanging piece and the smoke, as the Art Bible has for damage: a
  plate on a chain and black smoke; a square hatch and grey smoke; a shell segment hanging from
  one end, dark inside, and hardly any smoke. For the Martians, then, signs 2 and 3 must be enough.
- **A Martian shell that opens evenly announces an attack** (Art Bible, "Effects"). A stopped part
  must not look like that: one segment only, crooked, with no violet in it.

| Part | What hangs or stands still |
| --- | --- |
| Gun | the cover of its side hangs open |
| Turret ring | its collar is open; **the gun on it still works and has no sign** |
| Track | slack between the wheels, and it does not run |
| Wheel | torn tyre, and it does not turn |
| Plate | nothing: it has no function to lose |

### The pose, and why not yet

The idea I gave first, and that the plan of #430 reports, was a gun that drops to its lowest
angle. I expect it to read best from far away. But in this game **one hits what one sees**: each cube is a place to
shoot at, to cut and to salvage. If the gun drops only in the picture, shots pass through what is
seen. If its cubes drop too, it is a change of the rules.

So: first the three signs, which touch only the skin. If they fail the test below, the pose is put
to nora-game-designer and ilan-gameplay-programmer as a rule, and then to the owner.

### On the screen

lena's, and already drawn in `hud-views-design.md` (#437): the cross `×`, on the silhouette and
before the name, "× Gun stopped". The machine and the HUD say the same thing at the same moment.
The name is that of the part that stopped: with the ring stopped and the gun working, "× Turret
ring stopped", never the gun. The cross is itself a proposal: if it changes there, it changes here.

On an **enemy** there is no name: the three signs must be enough by themselves. lena agrees. Words
beside the mark of its core would be a new piece of the HUD, to propose to the owner only if the
signs fail.

### The sound

teo's proposal: one short sound at the part, once, a dull knock and a mechanism that runs down; no
loop while the part stays stopped. The game has none today and none is made now. It starts muted,
so the picture must be enough by itself.

## A warning

What exists stays: the line, its orange, its length in time, the one attacker at a time. What
changes is how it is drawn.

| Moment | Today | Proposed |
| --- | --- | --- |
| It aims | line almost clear, getting stronger | **dashed** line, at full strength from the start |
| It is locked | solid and wider | **unbroken** and wider, as today |
| Everywhere | no edge | a thin dark rim on both sides, so that it is seen on pale ground and against the sky |
| Far away | as wide as it is | never thinner than two pixels |

- **Dashed, then unbroken** says the same as clear, then solid, and survives full sun and a
  picture without colour.
- **The dashes are straight, even and still.** The energy arc of the
  [supplement](art-bible-modules-and-effects.md#four-kinds-of-light) is a broken line too, but jagged
  and changing path: the warning never moves like it.
- **The line is drawn over dust and smoke.**
- **Seen almost end on,** when it points at the player, the gaps close and dashes can look unbroken.
  There the width of the line and the turret that stops must say it: the test has that picture.
- **The machine helps:** the turret stops when the aim is locked, as in the game today.
- **The charge of a disarmed enemy** keeps its line on the ground, drawn in the same way. Today the
  whole body pulses in its colour. In realistic light that would hide faction and damage:
  proposed, only its lamps and its light edges pulse, at the same pace, under three times a
  second.
- **Nothing blinks faster than that** (#389).
- **Orange is for warnings.** Lamps, fire and paint keep away from it near a gun.

## The test

One scene: the enemy tank, the grey vehicle, pale ground and, beside it, dark ruins. In dante's test scene in Unreal if it
comes first, otherwise renders in a window of their own.

- The tank whole; hit but working; with the gun stopped; with the ring stopped and the gun
  working; with the gun lost; aiming; locked.
- At 10, 25 and 54 m, in full sun and in shade, from the game's camera.
- The line seen from the side, and with the enemy aiming at the camera.
- From the gunner's seat, with the player's own gun stopped.
- Two people who have not read this page answer, for each picture: **can it still fire? is it
  about to? which part is broken?**

It passes if:

- [ ] both answer right at 10 and 25 m, in sun and in shade;
- [ ] at 54 m both say whether it is about to fire;
- [ ] the answers are the same on a copy without colour;
- [ ] "hit but working" and "stopped" are never exchanged;
- [ ] a stopped part is not taken for a dead machine, for a fire, or for a warning;
- [ ] with the enemy aiming at the camera, both say when the aim is locked;
- [ ] from the gunner's seat the smoke stays 24 pixels from the crosshair and off the arc;
- [ ] silas has measured what the smoke and the line cost.

If the gun's state is not read at 54 m, that is noted and not a failure: there the line says
what matters.

## Who decides

| What | Who | When |
| --- | --- | --- |
| The signs agree with the HUD | lena | answered on #440: they do |
| Nothing here touches a rule; the lamp on every part | nora-game-designer, ilan-gameplay-programmer | now, on this page |
| Smoke, and the sound that goes with a part that stops | teo-audio-vfx | answered on #440 |
| Cost | silas | with the test scene |
| **The look** | **the owner, on the pictures** | before stage 5 of the move |
