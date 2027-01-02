# Scrap Arena: the gun's reach, on the gun and on the crosshair

Issue #351, 2027-01-01, by lena. Brought here for #399 from the branch of pull request #364.

From the owner's play test of the centred camera, as the producer reported it: "l'arma non segue
verticalmente il mouse e che il mirino arriva in posti dove la mia arma non puo' arrivare". For the second
the owner chose «A» in the producer's chat: when the gun cannot reach, the crosshair changes and says so;
the gun keeps its angles.

**Status.** Built once, on the branch of #364 (reviewed by quinn-qa, `qa: approved` at `a11cc86c`).
**That build is not merged and the owner has not tried it.** *Decided* by the owner: that the crosshair
warns. The shape, the words and how the gun tilts are lena's, and every number is a first value.

## The problem

From the game's data, when this was written:

- A gun fires only inside its arc: the heavy cannon between -10 and +20 degrees and 8 to each side, the
  turret gun between -30 and +85 and 60 to each side. Outside it, nothing happens and nothing says why.
- Turrets turn about the vertical only, so no gun tilted.
- The tank's gun is about 2.25 m up: it cannot hit the ground nearer than about 13 m from its muzzle. The
  vehicle's, about 3.25 m up: about 6 m. Both worked out from the designs' cells.

## The crosshair

| Where the aim is | Crosshair | Words under it |
|---|---|---|
| A shot would go | as today | none |
| The turret has still to turn there | as today | none |
| Below every gun's reach | a circle with one stroke across, in place of the four arms | `Too low for your gun` |
| Above it | the same | `Too high for your gun` |
| To a side it cannot turn to | the same | `Your gun cannot turn that far` |

- The shape changes and there are words: nothing is told by colour alone.
- The words are 16 px at 900 lines, scaled with the window, on the HUD's black backing.
- With two guns, it warns only when neither would fire, and gives the first gun's reason.
- The same on the arrow to a held aim.
- A turret that has stopped and cannot turn there does warn: only a turn that is still coming does not.
- With no gun left the crosshair stays as it is: the HUD says `Weapons 0`.

The reach is read with the same arc test that firing uses, so the crosshair cannot say one thing and the
gun do another. No firing arc changes.

## The gun that tilts

The player's gun turns up and down towards the aim, within its limits, at 90 degrees a second. It tilts
about the back end of its barrel; the vehicle's turret gun about a point 1 m ahead of it, so that its
barrel clears the turret better.

- **What is seen is what is hit:** the tilt is part of the module's place, so what is drawn, what collides,
  where damage is looked up and where the shot leaves from move together.
- The arc is measured from the untilted gun, so tilting does not move it.
- A stopped gun stays as it was.
- Enemies' guns do not tilt: it was not asked for.
- Not measured: what moving the colliders at every step of the simulation costs.
- Known defect of that build: at its lowest, the vehicle's gun looks lifted off the turret.

## How it is checked

- With the tank and with the vehicle, a point too low, too high, level and behind, and behind with the
  turret stopped: where the crosshair warns, no shot goes; the words can be read, and go when the gun
  reaches again.
- The barrel follows the aim within its limits; what is found and hit at the raised barrel is the barrel; a
  stopped gun stays, and no enemy's gun tilts.
- With the owner: they say why the gun did not fire, without asking.

## Where it stands in Unreal

The first scene's build (#548, not merged) warns with the same sign and the same three lines. For its HUD
it is proposed that the words show only while the turret has to be cut off
([HUD states](unreal-first-scene-hud-states.md), #556). That is a choice for that scene, not a change to
this design.
