# Scrap Arena: the gun's reach, on the gun and on the crosshair

Issue #351, 2027-01-01, by lena. From the owner's play test of the centred
camera, as the producer reported it: "l'arma non segue verticalmente il mouse e
che il mirino arriva in posti dove la mia arma non puo' arrivare". For the
second the owner chose «A» in the producer's chat: when the gun cannot reach,
the crosshair changes and says so; the gun keeps its angles. Not built.

## Today, from the code and the data

- A gun fires only inside its arc (`weapon_arc.gd`): the heavy cannon between
  -10 and +20 degrees and 8 to each side, the turret gun between -30 and +85 and
  60 to each side. Outside it, nothing happens and nothing says why.
- Turrets turn about the vertical only, so no gun tilts.
- The tank's gun is about 2.25 m up: it cannot hit the ground nearer than about
  13 m from its muzzle. The vehicle's, about 3.25 m up: about 6 m. Both worked
  out from the designs' cells.

## The crosshair

| Where the aim is | Crosshair | Words under it |
|---|---|---|
| A shot would go | as today | none |
| The turret has still to turn there | as today | none |
| Below every gun's reach | a circle with one stroke across, in place of the four arms | "Too low for your gun" |
| Above it | the same | "Too high for your gun" |
| To a side it cannot turn to | the same | "Your gun cannot turn that far" |

- The shape changes and there are words: no colour alone.
- The words are 16 px at 900 lines, scaled with the window, on the HUD's black
  backing.
- With two guns, it warns only when none would fire.
- The same on the arrow to a held aim.
- With no gun left it stays as today: the HUD says "Weapons 0".

The reach is read with the same arc test the fire code uses, so the crosshair
cannot say one thing and the gun do another. It changes no rule.

## The gun that tilts

The gun turns up and down about the back of its barrel towards the aim, within
its limits, at 90 degrees a second (first value). Open, with the gameplay
programmer:

- **What you see should be what you hit.** If the barrel tilts on screen and its
  cubes do not, shots pass through the barrel the player sees. So the tilt has
  to move the module's pose: mesh, colliders, damage lookup and muzzle, as a
  turret's turn does. That is gameplay code.
- The arc stays measured from the untilted gun, so what can fire does not
  change.
- The player's gun first; whether enemies' guns tilt too is not asked for.

## How it is checked

- `test_gun_reach.gd`: the tank and the vehicle, a point too low, too high,
  level, and behind; where it warns, no shot goes; the words read, and go when
  the gun reaches again.
- The tilt: the muzzle's direction follows the aim within the limits, and a
  shot at the raised barrel damages it.
- With the owner: they say why the gun did not fire, without asking.
